#[compute]
#version 450
// Fuego volumétrico V4. Simulación de lejrimostfa/force-field-vfx-threejs (MIT).
// El gas determina la superficie. La envolvente se abre y se afina hacia la punta.
// El pigmento depende de la profundidad y de dos trazos en coordenadas del dominio.
// Se conserva la interfaz compartida de HazGasRaymarch y su salida premultiplicada.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
#include "gas_comun.glslinc"
// 29/12/2026 (unión de ramas): en gas_comun.glslinc REAC_OBJ pasa a k5.w y TAPA se queda en k5.z. Esta línea está para que Godot reimporte el archivo.
#include "vista_comun.glslinc"

layout(set = 0, binding = 0) uniform sampler3D gas;
layout(set = 0, binding = 1) uniform sampler3D vel;
layout(set = 0, binding = 2) uniform sampler2D profundidad;
layout(set = 0, binding = 3) uniform sampler2D lenguas;
layout(set = 0, binding = 4) uniform sampler2D ruido_a;
layout(set = 0, binding = 5) uniform sampler2D ruido_fino;
layout(set = 0, binding = 6) uniform sampler2D rampa;
layout(set = 0, binding = 7, rgba16f) uniform restrict writeonly image2D crudo;

#define UMBRAL V.toon0.x
#define BLANDURA V.toon0.y
#define CONTRASTE V.toon0.z
#define TOPE V.toon0.w
#define K_T V.toon1.x
#define K_C V.toon1.y
#define AMP V.toon1.z
#define ESC V.toon1.w
#define UMBRAL_HUMO V.toon2.x
#define OPAC_HUMO V.toon2.y
#define ESC_RAMPA V.toon2.z
#define T_TOON V.toon2.w
#define SUBE V.toon3.x
#define CHISPORROTEO V.toon3.y
#define PROF_COLOR V.toon3.z

// La rampa es una GradientTexture1D de Godot: en el material se lee con source_color (sRGB -> lineal). Aqui llega cruda: se convierte.
vec3 srgb_a_lineal(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }

// Ruido de lenguas en un punto del dominio, desplazado por el gas: dos fases de un mapa de flujo (cada una arrastra las texturas con la velocidad local
// durante medio ciclo y se funde con la otra), mas la subida constante de las lenguas (como en fuego_lelu: suben con el tiempo).
vec3 g_rd = vec3(0.0, 0.0, -1.0);      // el rayo de este pixel: pesa las tres proyecciones (la que se ve de frente manda; nada de vetas estiradas)

// Ruido de un plano: lenguas (verticales en los planos verticales), ruido_a y ruido_fino, como fuego_lelu (l + (r2 - 0,5) * peso - fino * chisporroteo).
float ruido_plano(vec2 a, float sube, float vertical, float semilla) {
	vec2 b = a + vec2(semilla, 0.0);
	float l = vertical > 0.5 ? textureLod(lenguas, vec2(b.x * 0.5, b.y + sube), 0.0).r : textureLod(ruido_a, b * 0.45 + vec2(0.0, sube * 0.2), 0.0).r;
	float r = textureLod(ruido_a, b * 0.8 + vec2(0.13, sube * 0.3), 0.0).r;
	float fi = textureLod(ruido_fino, b * 2.6 + vec2(0.0, sube * 1.8), 0.0).r;
	return 0.6 * l + 0.4 * r - (fi - 0.4) * 0.5 * CHISPORROTEO;
}

float lenguas_en(vec3 p, vec3 u) {
	vec3 uv = clamp(u, vec3(-6.0), vec3(6.0));
	vec3 w = abs(g_rd);
	w = max(w - 0.15, 0.0);
	w /= max(w.x + w.y + w.z, 1e-4);
	float n = 0.0;
	for (int k = 0; k < 2; k++) {
		float fase = fract(T_TOON * 0.6 + float(k) * 0.5);
		float peso = 1.0 - abs(fase * 2.0 - 1.0);
		vec3 q = (p - uv * fase * 0.55) * ESC;
		float sube = T_TOON * SUBE;
		float m = 0.0;
		// planos verticales x-y (se ve mirando por z) y z-y (mirando por x): lenguas que suben; plano x-z (mirando desde arriba): ruido sin dirección
		if (w.z > 0.0) m += w.z * ruido_plano(vec2(q.x, -q.y * 0.55), sube, 1.0, 0.0);
		if (w.x > 0.0) m += w.x * ruido_plano(vec2(q.z, -q.y * 0.55), sube * 1.07, 1.0, 0.37);
		if (w.y > 0.0) m += w.y * ruido_plano(q.xz * 0.8, sube * 0.4, 0.0, 0.71);
		n += peso * m;
	}
	return n;
}

struct Campo { float fuego; float humo; float T; };

// 27/12/2026 GOLPE DIBUJADO (solo dibujo): el fuego no se corta en un enemigo (la lógica daña a toda la fila) y el gas lo rodea sin que se note. Aquí se pinta,
// con el mismo trazo que la llama, una LLAMARADA que ENVUELVE el cuerpo que cruza: más ancha que el chorro, alargada a sotavento y hacia arriba, con el
// borde en lenguas que giran (y roto por el mismo ruido que la llama). `cb` = centro y radio del cuerpo en el dominio (look0 / look1: HazGas.rayo_cuerpos; este dibujo no usa el aspecto del realista).
#define GOLPE V.ident.y
float golpe_cuerpo(vec3 pos, vec4 cb) {
	if (cb.w <= 0.0) return 0.0;
	vec3 ab = P.target.xyz - P.nozzle.xyz;
	float L = length(ab);
	vec3 d = ab / L;
	float tc = dot(cb.xyz - P.nozzle.xyz, d);
	if (tc < 0.0 || tc > L) return 0.0;
	vec3 c = vec3(cb.x, P.nozzle.y + d.y * tc, cb.z);      // a la altura del chorro, en la vertical del cuerpo
	float rb = mix(BEAM_R0, BEAM_R1, tc / L);
	vec3 q = pos - c;
	float R = cb.w * 1.3 + rb * 1.15;
	if (dot(q, q) > R * R * 9.0) return 0.0;
	float ax = dot(q, d);
	vec3 lat = q - d * ax;
	float phi = atan(lat.y, dot(lat, cross(d, vec3(0.0, 1.0, 0.0))));
	// tres o cuatro lenguas que giran y laten: la llama ENVUELVE el cuerpo (más ancha que el chorro), se alarga a sotavento y lame hacia arriba
	float lengua = 0.76 + 0.26 * sin(phi * 3.0 + T_TOON * 6.0 + ax / R * 1.7) + 0.16 * sin(phi * 4.0 - T_TOON * 9.5);
	float late = 1.0 + 0.07 * sin(T_TOON * 13.0);
	float e_ax = ax / (R * (ax < 0.0 ? 0.95 : 2.3));
	float e_y = lat.y / (R * (lat.y > 0.0 ? 1.7 : 1.0) * lengua);
	float e_z = length(lat - vec3(0.0, lat.y, 0.0)) / (R * 1.3 * lengua);
	float e = length(vec3(e_ax, e_y, e_z)) / late;
	return (1.0 - smoothstep(0.35, 1.0, e)) * BEAM_ON;
}

Campo campo(vec3 pos) {
	// 25/11/2026 (SALIDA que viaja, Laser01 de Effekseer): más allá de V.look2.w (x del dominio; el chorro va hacia -x desde la boquilla) aún no hay nada que dibujar
	if (pos.x < V.look2.w) { Campo z; z.fuego = -1.0; z.humo = -1.0; z.T = 0.0; return z; }
	vec3 uvw = (pos - WLO) / WTAM;
	vec4 s = textureLod(gas, uvw, 0.0);
	Campo c;
	c.T = s.x;
	float f = s.x * K_T + s.w * K_C;
	// solo hollin: el polvo de la demo es una capa de 1-3 celdas a ras de suelo y en toon deja ver la rejilla en bloques (queda en el dibujo realista)
	float h = s.y * 1.9;
	if (GOLPE > 0.0) {
		float gp = max(golpe_cuerpo(pos, V.look0), golpe_cuerpo(pos, V.look1)) * GOLPE;
		if (gp > 0.0) f = max(f, UMBRAL + (gp * 1.25 - 0.25) / max(ESC_RAMPA, 0.2));
	}
	c.fuego = f;
	c.humo = h;
	// solo en la franja del borde se gasta en ruido: el interior ya es solido y lo vacio, vacio
	if (abs(f - UMBRAL) < AMP || abs(h - UMBRAL_HUMO) < AMP) {
		float n = lenguas_en(pos, textureLod(vel, uvw, 0.0).xyz) - 0.5;
		// 26/12/2026 IDENTIDAD (solo dibujo): el borde de ARRIBA se rompe más (lenguas que lamen hacia arriba); el de abajo queda casi liso. Mismo gas.
		float lame = 1.0;
		if (IDENT) {
			vec3 ab_l = P.target.xyz - P.nozzle.xyz;
			float t_l = clamp(dot(pos - P.nozzle.xyz, ab_l) / dot(ab_l, ab_l), 0.0, 1.0);
			lame = mix(0.8, 1.9, smoothstep(-0.3, 0.9, (pos.y - (P.nozzle.y + ab_l.y * t_l)) / ESC_M));
		}
		c.fuego = f + n * AMP * 0.43 * lame;
		c.humo = h + n * AMP * 0.45;         // el humo, menos roto que la llama (bocanadas planas, como humo_toon)
	}
	// Surcos en el volumen, en coordenadas del dominio. Dos escalas de
	// curva avanzan hacia -X. Se protege el eje y el campo de gas no cambia.
	if (f > 0.035) {
		vec3 a = (pos-P.nozzle.xyz) / ESC_M;
		float avance = max(0.,-pos.x)/max(1.,abs(P.target.x));
		float pluma = smoothstep(.34,.98,avance);
		vec2 yz = (pos.yz-mix(P.nozzle.yz,P.target.yz,clamp(avance,0.,1.)))/ESC_M;
		float fase = .99*a.x + T_TOON*5.2 + .38*sin(.49*a.x+T_TOON*2.7);
		float rot = .52*sin(fase*.68)+.23*sin(fase*1.25);
		vec2 u = mat2(cos(rot),sin(rot),-sin(rot),cos(rot))*yz;
		u += vec2(.29*sin(fase+u.y*.9),.24*cos(fase*.88+u.x*.82))*pluma;
		float hueco = .53*sin(u.x*3.1+.75*sin(u.y*1.55+fase))+
					  .47*cos(u.y*3.35+.91*sin(fase*.63+u.x*1.30));
		float exterior = smoothstep(.28,1.52,length(yz));
		float erosion = smoothstep(-.19,.67,hueco);
		// Conservar la raiz y dejar que el gas abra dos puntas de distinta longitud.
		float d = (P.target.x-pos.x)/ESC_M;
		float apertura = smoothstep(.40,1.10,avance);
		float ala = smoothstep(-1.3,1.65,d);
		vec2 lateral = yz;
		lateral.x -= max(d,0.)*.29;
		float latido = sin(fase*.68+.21*yz.y);
		float lado = sin(.71*d-2.7*T_TOON);
		vec2 alto = lateral - vec2(.60+.44*latido,.78+.43*lado)*ala;
		vec2 bajo = lateral + vec2(.34-.18*lado,.95+.36*latido)*ala;
		float env = mix(.62,1.52,apertura) + .13*latido*apertura;
		float rA = length(alto*vec2(.90,1.06))/(env*(1.-.72*smoothstep(.70,4.7,d)));
		float rB = length(bajo*vec2(1.05,.94))/(env*(1.-.78*smoothstep(.05,3.55,d)));
		float borde = min(rA,rB+.09*ala);
		float cola = smoothstep(2.40,5.25,d+.53*hueco+.34*lado);
		float perfil = (1.-smoothstep(.76,1.54,borde+.12*hueco))*(1.-cola);
		float factor = mix(1.,perfil,smoothstep(.34,.88,avance));
		float peso = pluma*(.16+.84*exterior);
		float llama = max(0.,c.fuego*(1.-peso*(.15+.58*erosion))-.11*peso*erosion);
		c.fuego = llama*factor;
	}
	// El humo se dispersa al rebasar la punta. Mantener el color del humo original.
	float salida = (P.target.x-pos.x)/ESC_M;
	float desvanece = smoothstep(-1.4,5.5,salida);
	c.humo *= 1.-.83*desvanece;
	return c;
}

void main() {
	ivec2 gid = ivec2(gl_GlobalInvocationID.xy);
	if (gid.x >= int(V.tam.x) || gid.y >= int(V.tam.y)) return;
	vec2 uv = (vec2(gid) + 0.5) / V.tam.xy;
	vec2 ndc = vec2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
	vec4 a4 = V.inv_vp * vec4(ndc, -1.0, 1.0);
	vec4 b4 = V.inv_vp * vec4(ndc, 1.0, 1.0);
	vec3 ro = a4.xyz / a4.w;
	vec3 rd = normalize(b4.xyz / b4.w - ro);
	g_rd = rd;
	vec3 lo = WLO, hi = WLO + WTAM;
	vec3 inv = vec3(1.0) / (rd + vec3(0.00001));
	vec3 t0 = (lo - ro) * inv, t1 = (hi - ro) * inv;
	vec3 mn = min(t0, t1), mx = max(t0, t1);
	float tNear = max(max(max(mn.x, mn.y), mn.z), 0.0);
	float tFar = min(min(mx.x, mx.y), mx.z);
	if (V.marcha.z > 0.5) {
		ivec2 pz = clamp(ivec2(uv * V.tam.zw), ivec2(0), ivec2(V.tam.zw) - 1);
		float d = texelFetch(profundidad, pz, 0).r;
		if (d > 0.0) {
			vec4 h4 = V.inv_vp * vec4(ndc, 1.0 - 2.0 * d, 1.0);
			tFar = min(tFar, dot(h4.xyz / h4.w - ro, rd));
		}
	}
	vec3 color = vec3(0.0);
	float trans = 1.0;
	if (tFar > tNear) {
		// el paso no puede ser más grueso que el chorro: como mucho 1,2 celdas de gas (toon3.w = celda), con tope; si no, los chorros finos salen a trozos
		int pasos = int(V.marcha.x);
		if (V.toon3.w > 0.0) pasos = clamp(int(ceil((tFar - tNear) / (1.2 * V.toon3.w))), pasos, 320);
		float dl = (tFar - tNear) / float(pasos);
		float f_max = -1.0, h_max = -1.0;
		float t_fuego = 1e9, t_humo = 1e9;
		float f_prev = -1.0, t_prev = tNear;
		float f_dentro = -1.0;            // f máximo en los PROF_COLOR m que siguen a la superficie (el color)
		float h_tono = 0.0;
		float t = tNear + dl * 0.5;
		for (int k = 0; k < pasos; k++) {
			vec3 pos = ro + rd * t;
			Campo c = campo(pos);
			if (c.humo > h_max) {
				h_max = c.humo;
			}
			if (t_humo > 1e8 && c.humo > UMBRAL_HUMO && t < t_fuego) {
				t_humo = t;
				// dos tonos planos: el claro arriba (si encima hay menos humo), el oscuro abajo
				h_tono = step(campo(pos + vec3(0.0, 0.35, 0.0)).humo, c.humo - 0.05);
			}
			f_max = max(f_max, c.fuego);
			if (t_fuego > 1e8 && c.fuego > UMBRAL) {
				// biseccion entre el paso anterior y este: la superficie f = umbral
				float a = t_prev, b = t;
				for (int j = 0; j < 5; j++) {
					float m = 0.5 * (a + b);
					if (campo(ro + rd * m).fuego > UMBRAL) b = m; else a = m;
				}
				t_fuego = b;
			}
			if (t_fuego < 1e8 && t <= t_fuego + PROF_COLOR) {
				f_dentro = max(f_dentro, c.fuego);
			}
			if (t_fuego < 1e8 && t > t_fuego + PROF_COLOR) break;     // ya se tiene el color: lo de detrás no se ve (las llamas son opacas)
			f_prev = c.fuego;
			t_prev = t;
			t += dl;
		}
		// FUEGO: el borde de las lenguas de fuego_lelu
		float a_f = smoothstep(UMBRAL - BLANDURA * 0.5, UMBRAL + BLANDURA * 0.5, f_max) * 0.95;
		float fi = max(f_dentro, f_max * step(1e8, t_fuego));
		// Pinceladas orientadas en el dominio del gas. La superficie y su profundidad
		// siguen procediendo de la marcha por la textura 3D del juego.
		vec3 c_f = vec3(0.55,0.055,0.009);
		if (a_f > 0.001) {
			vec3 hit = ro + rd * min(t_fuego,tFar);
			vec3 q = (hit-P.nozzle.xyz)/ESC_M;
			float phase = q.x*.94+T_TOON*5.2;
			float sweep = .33*sin(phase+.85*q.z)+.16*sin(.59*phase+q.y*1.9);
			vec2 arc = vec2(q.y+sweep, q.z+.36*cos(phase*.74+.8*q.y));
			float curl = sin(arc.x*3.6+1.6*sin(arc.y*2.+phase*.63));
			float ribbon = 1.-smoothstep(.10,.64,abs(curl+.25*cos(phase+arc.y)));
			float wash = textureLod(ruido_a,vec2(q.x*.096+T_TOON*.54,arc.x*.56+arc.y*.39),0.).r;
			float bristle = textureLod(ruido_fino,vec2(q.x*.17+T_TOON*.77,arc.y*1.07+arc.x*.68),0.).r;
			float mass = clamp((fi-UMBRAL)*ESC_RAMPA,0.,1.);
			float v = .90*pow(mass,max(.01,CONTRASTE/1.5))*(TOPE/.62) + .23*(wash-.5)+.038*(bristle-.5)
					+ .24*ribbon*smoothstep(.04,.44,mass)+.07*curl;
			if (IDENT) {
				// 26/12/2026 IDENTIDAD (solo dibujo; gusto de Pablo: rojos y naranjas con contraste, el claro solo en el corazón): orilla de BRASA más oscura
				// y más ancha, cuerpo naranja saturado, y el tono claro (ahora naranja claro, no amarillo pálido) reservado a lo más caliente.
				c_f = mix(vec3(0.36,0.022,0.006),vec3(0.98,.105,.010),smoothstep(.05,.36,v));
				c_f = mix(c_f,vec3(1.34,.29,.024),smoothstep(.38,.82,v));
				c_f = mix(c_f,vec3(1.50,.52,.07),smoothstep(.93,1.22,v));
			} else {
			c_f = mix(c_f,vec3(1.04,.185,.014),smoothstep(.0,.32,v));
			c_f = mix(c_f,vec3(1.36,.51,.048),smoothstep(.31,.74,v));
			c_f = mix(c_f,vec3(1.48,1.02,.37),smoothstep(.76,1.10,v));
			}
			c_f *= .98+.04*bristle;
		}
		// HUMO: franja parda plana de dos tonos (humo del FuegoToy 0,20 0,10 0,06 y el del haz 0,30 0,15 0,09, en sRGB), borde recortado igual
		float a_h = smoothstep(UMBRAL_HUMO - BLANDURA * 0.5, UMBRAL_HUMO + BLANDURA * 0.5, h_max) * OPAC_HUMO * .52;
		// tonos en sRGB (como los Color() del humo de FuegoToy y del haz) pasados a lineal
		vec3 c_h = srgb_a_lineal(mix(vec3(0.20, 0.10, 0.06), vec3(0.30, 0.15, 0.09), h_tono));
		if (t_humo < t_fuego) {
			// humo delante del fuego: solo tapa la llama donde el hollín MANDA claramente (si no salen manchas de suciedad sobre la llama, que el fuego
			// del juego no tiene); donde la llama es fuerte el humo de delante se queda en un velo
			if (a_f > 0.01) a_h *= mix(0.25, 1.0, smoothstep(0.0, 0.5, (h_max - UMBRAL_HUMO) - (fi - UMBRAL) * 2.0));
			color = c_h * a_h + c_f * a_f * (1.0 - a_h);
		} else {
			color = c_f * a_f + c_h * a_h * (1.0 - a_f);
		}
		trans = (1.0 - a_f) * (1.0 - a_h);
	}
	imageStore(crudo, gid, vec4(color, trans));
}

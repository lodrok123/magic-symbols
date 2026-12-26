// 26/12/2026 · LA TIERRA QUE REMUEVE LA VÍBORA (pt_vibora_tierra.gd). Es LA MISMA tierra que pinta la maqueta: misma textura, escala, tinte, manchas,
// brillo y rampa de luz (CODIGO_SUELO), y encima lo de estar recién removida (algo más oscura y saturada; el fondo del surco, oscuro).
// `tipo`: 0 = terrones (MultiMesh) · 1 = caballones y fondo (malla del rastro) · 2 = lomo bajo el cuerno (disco que pasa) · 3 = boca del agujero.
shader_type spatial;
render_mode cull_back;          // con las dos caras, los terrones se rayaban con su propia sombra

uniform sampler2D t_tierra : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mapa : filter_nearest, repeat_disable;     // tipos de suelo de la maqueta: azul = tierra
uniform sampler2D campo : filter_linear, repeat_enable;
uniform float celda = 2.3;
uniform float lado = 20.0;
uniform float tam_tex = 4.6;
uniform float esc_tierra = 1.0;
uniform vec3 tinte_tierra = vec3(1.0);
uniform float macro_tierra = 0.0;
uniform vec3 macro_tierra_oscuro = vec3(0.80, 0.78, 0.76);
uniform vec3 macro_tierra_claro = vec3(1.12, 1.08, 1.0);
uniform vec2 alb_tierra = vec2(1.0);
uniform float alb_mip = 12.0;
uniform float brillo = 1.0;
uniform float variacion = 0.07;
uniform float contraste = 2.5;
global uniform vec4 amb_sombra;

uniform int tipo = 0;
uniform float ahora = 0.0;        // reloj propio de la víbora (s)
uniform float vida = 4.5;         // s que tarda la tierra en volver a ras
// tipo 2: el lomo
uniform vec3 centro;
uniform vec2 adelante = vec2(0.0, 1.0);
uniform float radio = 0.6;
uniform float alto = 0.26;
// tipo 3: el agujero
uniform float colapso = 0.0;      // 1 = la tierra ya se ha cerrado

varying vec3 pm;
varying float osc;                // 0..1: fondo oscuro
varying float fresco;             // 0..1: recién removida (0 = el color del suelo, sin borde)
varying float fundido;
varying vec3 tono;
varying float orla;               // 1 dentro, 0 en la orilla: la orilla se rompe en migas (opaca, sin velos)

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

// En tres dimensiones: en las caras empinadas el grano plano salía a rayas.
float grano3(vec3 p) {
	float h = floor(p.y);
	float f = smoothstep(0.0, 1.0, fract(p.y));
	return mix(ruido(p.xz + h * 17.31), ruido(p.xz + (h + 1.0) * 17.31), f);
}

void vertex() {
	osc = 0.0;
	fresco = 1.0;
	fundido = 0.0;
	tono = vec3(1.0);
	orla = 1.0;
	if (tipo == 0) {
		// Se hunde en el suelo al envejecer (sin transparencia): INSTANCE_CUSTOM = (cuándo se posó, altura sobre el suelo en tamaños, tono).
		float k = smoothstep(vida * 0.30, vida, ahora - INSTANCE_CUSTOM.x);
		VERTEX.xz *= 1.0 - 0.30 * k;
		VERTEX.y = VERTEX.y * (1.0 - 0.45 * k) - k * (INSTANCE_CUSTOM.y + 0.75);
		fresco = 1.0 - 0.6 * k;
		tono = COLOR.rgb * INSTANCE_CUSTOM.z;
	} else if (tipo == 1) {
		// UV = (oscuro, removido) · UV2 = (cuándo se abrió, altura del suelo)
		float edad = ahora - UV2.x;
		float k = smoothstep(vida * 0.30, vida * 0.95, edad);
		VERTEX.y = mix(VERTEX.y, UV2.y + 0.008, k);
		osc = UV.x * (1.0 - k);
		orla = UV.y;
		fresco = 1.0 - k;
		fundido = smoothstep(vida - 0.45, vida, edad);
		tono = COLOR.rgb;
	} else if (tipo == 2) {
		// Disco de radio 1: se coloca en el mundo alrededor de `centro`, más largo por detrás. El grano del relieve va con el MUNDO, no con el bulto.
		float r = length(VERTEX.xz);
		vec2 d = r > 0.0001 ? VERTEX.xz / r : vec2(0.0, 1.0);
		vec2 lat = vec2(-adelante.y, adelante.x);
		vec2 dm = lat * d.x + adelante * d.y;
		float largo = d.y > 0.0 ? 0.90 : 1.0 + 0.55 * d.y * d.y;
		vec2 q = centro.xz + dm * radio * largo;
		float borde = 0.72 + 0.56 * ruido(q * 5.3);
		vec2 p = centro.xz + dm * radio * largo * borde * r;
		float e = pow(clamp(1.0 - r * r, 0.0, 1.0), 1.2);
		float grano = 0.45 + 1.00 * ruido(p * 8.0) + 0.60 * (ruido(p * 19.0) - 0.5);
		// Junto al cuerno nunca baja del todo: taparía mal su raíz.
		grano = mix(grano, max(grano, 1.25), smoothstep(0.55, 0.2, r));
		VERTEX = vec3(p.x, centro.y + 0.008 + alto * 0.85 * e * grano, p.y);
		orla = smoothstep(0.0, 0.40, e);
		fresco = 1.0;
		osc = smoothstep(0.05, -0.55, d.y * r) * (1.0 - smoothstep(0.05, 0.55, abs(d.x * r))) * smoothstep(0.0, 0.5, e) * 0.35;
	} else {
		// UV = (oscuro, removido) · UV2.y = altura del suelo
		VERTEX.y = mix(VERTEX.y, UV2.y + 0.008, colapso);
		osc = UV.x * (1.0 - colapso);
		orla = UV.y;
		fresco = 1.0 - 0.7 * colapso;
		fundido = smoothstep(0.75, 1.0, colapso);
		tono = COLOR.rgb;
	}
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 tierra_del_suelo(vec2 xz, vec3 nm_mundo) {
	vec2 c = xz / celda;
	vec4 r = texture(campo, c / lado);
	vec2 t = xz / tam_tex * esc_tierra;
	float m = smoothstep(0.3, 0.7, r.b);
	vec2 q2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * t * 0.73 + vec2(0.37, 0.11);
	vec3 col = mix(texture(t_tierra, t).rgb, texture(t_tierra, q2).rgb, m);
	// Las caras empinadas se proyectan de lado: si no, la textura sale estirada en rayas. En lo llano manda la de arriba (la del suelo).
	vec3 w = pow(abs(nm_mundo), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	float k = esc_tierra / tam_tex;
	col = col * w.y + texture(t_tierra, pm.zy * k).rgb * w.x + texture(t_tierra, pm.xy * k).rgb * w.z;
	vec3 med = textureLod(t_tierra, vec2(0.5), alb_mip).rgb;
	col = (med + (col - med) * alb_tierra.x) * alb_tierra.y * tinte_tierra;
	if (macro_tierra > 0.0) {
		vec2 u = c / lado;
		vec2 e1 = vec2(0.5) / vec2(textureSize(campo, 0));
		vec2 a = mix(e1, 1.0 - e1, abs(fract((u * 2.6 + vec2(0.43, 0.09)) * 0.5) * 2.0 - 1.0));
		vec2 b = mix(e1, 1.0 - e1, abs(fract((u * 6.7 + vec2(0.91, 0.47)) * 0.5) * 2.0 - 1.0));
		float nm = texture(campo, a).a * 0.6 + texture(campo, b).b * 0.4;
		col *= mix(vec3(1.0), mix(macro_tierra_oscuro, macro_tierra_claro, smoothstep(0.3, 0.7, nm)), macro_tierra);
	}
	return col * brillo * (1.0 + (r.a - 0.5) * 2.0 * variacion);
}

void fragment() {
	if (tipo != 0) {
		// Nunca sobre losa: solo en las casillas que la maqueta pinta de tierra.
		ivec2 cel = ivec2(floor(pm.xz / celda));
		if (texelFetch(mapa, cel, 0).b < 0.5) {
			discard;
		}
	}
	if (orla < 0.999 && orla < 0.08 + 0.80 * ruido(pm.xz * 17.0)) {
		discard;
	}
	if (fundido > 0.0 && azar(floor(FRAGCOORD.xy)) < fundido) {
		discard;
	}
	// Caras planas (tierra en terrones, no en goma); en los terrones, a medias con la normal redonda: aristas romas, no un dado.
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	if (tipo == 0) {
		n = normalize(mix(n, normalize(NORMAL), 0.32));
	}
	if (osc < 0.0) {
		n = normalize(mix(n, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.6));      // migas: que no salgan como puntos negros
	}
	NORMAL = n;
	vec3 nm_mundo = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float arriba = nm_mundo.y;
	vec3 col = tierra_del_suelo(pm.xz, nm_mundo);
	float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
	// Removida: el mismo pardo, menos saturado y un punto más oscuro. Ni ocre ni naranja.
	vec3 viva = mix(vec3(lum), col, 1.04) * vec3(1.04, 0.92, 0.84);
	col = mix(col, viva, fresco);
	if (tipo == 0) {
		// Arriba algo más secos, los lados y el pie más oscuros: con suavidad, que no parezcan piedras.
		col *= mix(1.0, mix(0.76, 1.16, smoothstep(0.1, 0.95, arriba)), fresco);
		col *= 1.0 + (grano3(pm * 31.0) - 0.5) * 0.30 * fresco;
	} else {
		col *= mix(1.0, mix(0.80, 1.10, smoothstep(0.5, 0.98, arriba)), fresco);
		// Migas pintadas entre los terrones: motas claras y huecos oscuros, para que no se lea como goma lisa.
		col *= 1.0 + (grano3(pm * 23.0) - 0.5) * 0.36 * fresco;
		col *= 1.0 - smoothstep(0.62, 0.80, grano3(pm * 12.0 + vec3(3.1, 0.0, 7.7))) * 0.24 * fresco;
	}
	col *= mix(1.0, 0.36, osc);
	ALBEDO = col * tono;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float luz = smoothstep(0.0, 1.0, clamp(dot(NORMAL, LIGHT) * contraste, 0.0, 1.0));
		if (tipo != 2) {
			luz *= ATTENUATION;       // el lomo no recibe sombra: con todo clavado en él salía un rayado
		}
		DIFFUSE_LIGHT += mix(amb_sombra.rgb, vec3(1.0), luz) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
}

shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix, fog_disabled;

// LLAMAS BAJAS DE LA CASILLA (versión D). Es el fuego del muro del juego (presentacion/vfx/toy/muro_llamas.gdshader: misma deformación,
// mismos umbrales, ruidos y fragmentos que se sueltan) con tres cambios: la paleta se queda en rojos y naranjas (sin el tramo amarillo),
// nace / mengua / se estira con `nace`, `vida` y `disparo`, y agacha las lenguas que taparían a quien esté encima.

uniform sampler2D ruido_a : repeat_enable, filter_linear;
uniform sampler2D ruido_fino : repeat_enable, filter_linear;
uniform float nace = 1.0;
uniform float vida = 1.0;
uniform float disparo = -1.0;
uniform float desfase_t = 0.0;
uniform float blandura = 0.22;
uniform float columnas = 4.0;
uniform vec3 origen;                 // donde está la trampa (mundo)
uniform float escala_nodo = 1.0;
uniform vec4 cuerpos[6];             // xyz = pies (mundo), w = radio (0 = hueco libre)
varying vec3 local;
varying vec2 muro;
varying float brasa;

void vertex() {
	float y = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	vec2 radial = VERTEX.xz;
	float fase = fract(INSTANCE_CUSTOM.x - (INSTANCE_CUSTOM.z > 1.5 ? 0.031 : 0.0)) * TAU;
	float x = INSTANCE_CUSTOM.y - 0.5;
	float t = TIME + desfase_t;
	float entra = smoothstep(0.0, 1.0, nace);
	float fuerza = entra * smoothstep(0.30, 1.0, vida);
	float altura = 0.90 + 0.20 * fract(sin(fase * 12.9 + desfase_t * 4.1) * 437.5);
	if (disparo >= 0.0) {
		altura *= 1.0 + 1.35 * sin(PI * clamp(disparo / 0.65, 0.0, 1.0));      // el estirón
		fuerza = 1.0 - smoothstep(0.40, 0.90, disparo);                        // y se consumen
	}
	vec3 pie_mundo = origen + vec3(COLOR.r, 0.0, COLOR.g) * escala_nodo;
	float tapa = 0.0;
	for (int i = 0; i < 6; i++) {
		if (cuerpos[i].w > 0.0) {
			vec2 d = pie_mundo.xz - cuerpos[i].xz;
			tapa = max(tapa, (1.0 - smoothstep(0.34, 0.56, abs(d.x))) * smoothstep(-0.50, -0.28, d.y) * (1.0 - smoothstep(0.62, 0.88, d.y)));
		}
	}
	altura *= 1.0 - 0.78 * tapa;
	float onda = 6.7*y - 3.8*t + fase;
	float pulso = 1.0 + 0.094*sin(4.8*t+fase) + 0.04*sin(7.7*t-fase);
	float r = (1.0-smoothstep(0.06,1.12,y)) * (1.0-y*y*y*y);
	r *= 1.0 + 0.15*sin(onda)*y + 0.095*sin(15.0*y - 5.2*t + fase)*y;
	float u = y*(1.34-0.34*y);
	float deriva = sin(1.7*t + 1.8*x*columnas);
	float curva = (INSTANCE_CUSTOM.z == 1.0 ? 0.53 : 1.0)*y*(0.59*sin(8.4*u-3.45*t+fase) + 0.56*deriva + 0.24*sin(fase));
	vec2 centro = vec2(curva, 0.36*y*cos(onda*0.81 + fase)) * 0.6;
	local = vec3(radial.x, y, radial.y);
	VERTEX.xz = (radial*r + centro) * sqrt(max(fuerza, 0.0)) * (1.0 - 0.3 * tapa);
	float pliegue = 0.13*sin(4.0*radial.x + 3.0*radial.y + onda) * sin(PI*y);
	VERTEX.y = y * altura * fuerza * pulso * (1.0+pliegue);
	brasa = -1.0;
	if (INSTANCE_CUSTOM.z > 1.5) {
		float ciclo = 1.14 + 0.22*sin(fase);
		float edad = fract(t/ciclo + fase/TAU);
		float inicio = t - edad*ciclo;
		float latido = 1.0 + 0.094*sin(4.8*inicio+fase) + 0.04*sin(7.7*inicio-fase);
		float viento = sin(1.7*inicio + 1.8*x*columnas);
		float origen_b = (0.59*sin(8.4-3.45*inicio+fase) + 0.56*viento + 0.24*sin(fase))*0.6;
		float tam = smoothstep(0.0,0.12,edad)*(1.0-smoothstep(0.29,0.77,edad));
		float radio = tam*0.22*pow(max(0.0, sin(PI*y)),0.68)*(1.35-y);
		float vuelo = edad*(0.57-0.15*edad);
		vec2 deriva_brasa = vec2(origen_b + edad*(0.48*sin(fase)+0.23) + 0.12*sin(edad*9.0), 0.23*cos(fase)+edad*0.21);
		VERTEX.xz = (deriva_brasa + vec2(0.13*y*y*tam,0.0) + radial*radio)*sqrt(max(fuerza, 0.0));
		VERTEX.y = (0.91*latido + vuelo + y*tam*0.108)*altura*fuerza*0.94;
		brasa = edad;
	}
	muro = vec2(x*columnas + VERTEX.x*mix(0.88,0.72,INSTANCE_CUSTOM.z), y*pulso*INSTANCE_CUSTOM.w*(1.0+pliegue));
}

// La paleta del muro sin su último tramo (amarillo): lo más claro es naranja (matiz < 34°).
vec3 paleta(float v, float fibra) {
	vec3 c = vec3(0.34,0.018,0.004);
	c = mix(c,vec3(0.80,0.070,0.006),smoothstep(0.02,0.36,v));
	c = mix(c,vec3(1.00,0.165,0.006),smoothstep(0.34,0.68,v));
	c = mix(c,vec3(1.05,0.225,0.010),smoothstep(0.74,1.05,v));
	return c*(0.97+0.04*fibra);
}

void fragment() {
	float t = TIME + desfase_t;
	float y = muro.y;
	float u = local.y;
	vec3 q = vec3(-4.6*y, muro.x*1.38, local.z*0.68);
	float fase_gas = q.x*0.94+t*5.2;
	float barrido = 0.33*sin(fase_gas+0.85*q.z)+0.16*sin(0.59*fase_gas+q.y*1.9);
	vec2 arco = vec2(q.y+barrido,q.z+0.36*cos(fase_gas*0.74+0.8*q.y));
	float rizo = sin(arco.x*3.6+1.6*sin(arco.y*2.0+fase_gas*0.63));
	float cinta = 1.0-smoothstep(0.10,0.64,abs(rizo+0.25*cos(fase_gas+arco.y)));
	float mancha = texture(ruido_a,vec2(q.x*0.096+t*0.54,arco.x*0.56+arco.y*0.39)).r;
	float fibra = texture(ruido_fino,vec2(q.x*0.17+t*0.77,arco.y*1.07+arco.x*0.68)).r;
	float veta = 0.6*(mancha-0.5)+0.25*(fibra-0.5)+0.14*rizo;
	float borde = abs(dot(normalize(cross(dFdx(VERTEX),dFdy(VERTEX))), VIEW));
	float masa = clamp(0.70-0.57*y-0.23*u+0.53*veta+0.18*(borde-0.5),0.0,1.0);
	float calor = 0.90*masa + 0.23*(mancha-0.5)+0.038*(fibra-0.5)
		+ 0.24*cinta*smoothstep(0.04,0.44,masa)+0.07*rizo;
	float velo = 1.0-smoothstep(0.32,1.09,u+0.08*y-veta*1.17);
	float opacidad = (0.10+0.82*velo)*smoothstep(0.0,0.40+blandura,borde+0.08) * smoothstep(-0.02,0.12,u);
	opacidad *= 1.0-smoothstep(0.86,1.04,u-0.23*veta);
	opacidad *= smoothstep(-0.49,0.12,veta+0.26-0.34*u);
	float rescoldo = sin(11.0*muro.x+2.7*local.z)+0.56*sin(21.3*muro.x+1.6*t);
	float pie = 0.13+0.09*rescoldo+0.12*(mancha-0.5);
	opacidad *= smoothstep(pie-0.16,pie+0.14,u);
	calor -= (1.0-smoothstep(0.0,0.44,u))*(0.18+0.12*rescoldo);
	if (brasa>=0.0) {
		calor = 0.94 - 0.51*u - 0.38*brasa;
		opacidad = 0.9*smoothstep(0.0,0.45,borde)*(1.0-smoothstep(0.32,0.76,brasa));
	}
	ALBEDO = paleta(calor, fibra);
	ALPHA = opacidad * smoothstep(0.0, 0.2, nace);
}

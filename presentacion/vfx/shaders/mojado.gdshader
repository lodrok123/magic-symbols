shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled;

// La dirección vertical se mide en metros desde el pivote de la pieza.
// Los regueros siguen la superficie y desaparecen al quitar la capa mojada.
varying vec3 pos;
uniform float entrada = 1.0;
void vertex() {
	pos = mat3(MODEL_MATRIX) * VERTEX;
}

float azar(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

void fragment() {
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	float borde = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float cielo = smoothstep(0.05, 0.96, n.y);
	float reflejo = smoothstep(0.53, 0.97, reflect(-VIEW,NORMAL).y);
	vec2 agua = vec2(pos.x + 0.58 * pos.z, pos.y + 0.32 * pos.z - 0.19 * pos.x);
	vec2 uv = agua * vec2(3.55, 1.68);
	vec2 celda = floor(uv);
	float semilla = azar(celda);
	float fase = fract(TIME * (0.50 + 0.34 * semilla) + semilla * 12.0);
	vec2 p = fract(uv);
	p.x -= 0.21 + 0.58 * azar(celda+7.0) + 0.04 * sin(p.y*6.28 + semilla*25.0);
	p.y -= 0.84 - 0.70 * fase * fase;
	float vivo = smoothstep(0.0,0.12,fase) * (1.0-smoothstep(0.78,1.0,fase));
	float gota = 1.0 - smoothstep(0.078,0.134,length(p*vec2(1.0,1.5)));
	float hilo = (1.0-smoothstep(0.005,0.05,abs(p.x))) * smoothstep(0.0,0.05,p.y) * (1.0-smoothstep(0.06,0.35,p.y));
	float brillo = (gota + hilo * 0.6) * vivo * (1.0-cielo*0.68);
	float pelicula = clamp(0.13*cielo + 0.49*borde*borde + 0.38*reflejo,0.0,1.0);
	float golpe = 1.0 - smoothstep(0.1,1.0,entrada);
	vec3 fondo = mix(vec3(0.012,0.056,0.11),vec3(0.17,0.70,0.95),pelicula);
	ALBEDO = mix(fondo,vec3(0.53,1.18,1.53),brillo) + vec3(0.08,0.30,0.39)*golpe;
	ALPHA = clamp(0.40 + 0.3*pelicula + 0.56*brillo + 0.14*golpe,0.0,1.0);
}

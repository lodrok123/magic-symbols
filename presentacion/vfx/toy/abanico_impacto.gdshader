shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

// El eje Y de Plano es la normal de impacto. Las cinco lenguas se abren en
// su hemisferio y ascienden en mundo aunque el proyectil golpee una pared.
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform sampler2D rampa : source_color, filter_linear, repeat_disable;
uniform float progreso = 0.0;
uniform float escala = 1.0;
uniform float giro = 0.0;
uniform float ultimo = 14.0;
varying float edad;
varying float opacidad;

void vertex() {
	float id = float(INSTANCE_ID);
	bool centro = INSTANCE_ID == 0;
	float azar = fract(id * 0.618034);
	float t = clamp((progreso - azar * 0.10) / (centro ? 0.65 : 0.72 + azar * 0.18), 0.0, 1.0);
	float abre = 1.0 - pow(1.0 - t, 3.0);
	float nace = smoothstep(0.0, 0.15, t);
	float ang = giro + id * 1.256637 + 0.35 * azar;
	vec3 normal = normalize(MODEL_MATRIX[1].xyz);
	vec3 lado = vec3(cos(ang), 0.0, sin(ang));
	vec3 dir = normalize(mat3(MODEL_MATRIX) * (lado + vec3(0.0, 0.36 + 0.55 * azar, 0.0)));
	vec3 avance = centro ? normal : dir;
	float viaje = centro ? 0.42 * abre : (0.95 + 0.72 * azar) * abre;
	vec3 offset = (normal * 0.11 + avance * viaje + vec3(0.0, t*t*0.58, 0.0)) * escala;
	offset += normal * max(0.0, 0.06 * escala - dot(offset, normal));
	vec3 base = MODELVIEW_MATRIX[3].xyz + mat3(VIEW_MATRIX) * offset;
	vec2 eje = (mat3(VIEW_MATRIX) * avance).xy;
	float largo = length(eje);
	eje = largo > 0.001 ? eje / largo : vec2(0.0, 1.0);
	float tam = escala * (0.52 + 0.48*nace) * (1.0 - 0.58 * smoothstep(0.36, 1.0, t));
	float ancho = centro ? 3.25 : 0.92 + 0.46 * azar;
	float alto = centro ? mix(ancho, 1.65 + 1.15 * abre, largo) : mix(ancho, 2.75 - t, largo);
	vec2 q = vec2(-eje.y, eje.x) * VERTEX.x * ancho + eje * VERTEX.y * alto;
	POSITION = PROJECTION_MATRIX * vec4(base + vec3(q * tam, 0.0), 1.0);
	edad = t;
	opacidad = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.47, 1.0, t));
}

vec4 celda(vec2 uv, float f) {
	vec2 origen = vec2(mod(f, 5.0), floor(f / 5.0));
	return texture(atlas, (origen + clamp(uv, vec2(0.025), vec2(0.975))) / 5.0);
}

void fragment() {
	// Solo el tramo de fuego del atlas de Le Lu, con interpolación entre fotogramas.
	float f = mix(1.0, ultimo, edad);
	vec2 uv = UV;
	uv.x += (uv.x - 0.5) * 1.65 * pow(1.0 - uv.y, 3.0);
	vec4 llama = mix(celda(uv, floor(f)), celda(uv, min(ultimo, floor(f)+1.0)), fract(f));
	float calor = dot(llama.rgb, vec3(0.299, 0.587, 0.114));
	float k = clamp(1.48 * calor + 0.64 * uv.y - 0.16 - 0.79 * edad, 0.04, 1.0);
	ALBEDO = texture(rampa, vec2(k, 0.5)).rgb * (1.73 - 0.64 * edad);
	ALPHA = smoothstep(0.18, 0.73, llama.a) * opacidad;
}

shader_type spatial;
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool usa_normal = false;
uniform float musgo = 0.6;
uniform float musgo_pintado = 0.0;
uniform sampler2D textura_musgo : source_color, filter_linear_mipmap_anisotropic;
uniform float labio = 0.0;
varying vec3 mundo;
varying float arriba;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	arriba = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
}
void fragment() {
	vec3 t = texture(textura, UV).rgb;
	float v = dot(t, vec3(0.25, 0.60, 0.15));
	float mancha = sin(mundo.x * 3.2 + sin(mundo.z * 2.4)) * sin(mundo.z * 2.2 + mundo.y * 3.0) * 0.5 + 0.5;
	vec3 piedra = mix(vec3(0.10, 0.135, 0.13), vec3(0.25, 0.275, 0.235), smoothstep(0.02, 0.60, v));
	float pintado = smoothstep(0.015, 0.10, t.g - t.r) * musgo_pintado;
	float cubre = max(pintado, smoothstep(0.16, 0.55, arriba + (mancha - 0.5) * 0.45) * musgo);
	cubre = max(cubre, smoothstep(2.77, 3.09, mundo.y + (mancha - 0.5) * 0.22) * labio);
	vec3 tm = texture(textura_musgo, mundo.xz * 0.7).rgb;
	vec3 verde = mix(vec3(0.025, 0.07, 0.012), mix(vec3(dot(tm, vec3(0.25, 0.60, 0.15))), tm, 0.60) * vec3(0.60, 0.54, 0.60), 0.8);
	ALBEDO = mix(piedra, verde, cubre);
	ROUGHNESS = 0.94;
	SPECULAR = 0.10;
	if (usa_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 0.65;
	}
}

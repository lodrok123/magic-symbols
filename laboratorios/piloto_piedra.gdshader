shader_type spatial;
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool usa_normal = false;
uniform float musgo_labio = 0.0;
varying float arriba;
varying float altura;
void vertex() {
	arriba = (MODEL_NORMAL_MATRIX * NORMAL).y;
	altura = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	vec3 detalle = texture(textura, UV).rgb;
	vec3 piedra = mix(detalle * 0.45, vec3(0.14, 0.165, 0.13), 0.80);
	ALBEDO = mix(piedra, piedra * vec3(0.77, 0.94, 0.60), smoothstep(0.25, 0.82, arriba) * 0.42);
	ALBEDO = mix(ALBEDO, vec3(0.11, 0.18, 0.07), smoothstep(2.78, 3.08, altura) * musgo_labio * 0.85);
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	if (usa_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 0.32;
	}
}

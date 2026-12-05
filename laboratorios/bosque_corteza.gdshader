shader_type spatial;
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool usa_normal = false;
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 t = texture(textura, UV).rgb;
	float v = dot(t, vec3(0.3, 0.6, 0.1));
	vec3 col = mix(vec3(0.045, 0.027, 0.012), vec3(0.26, 0.15, 0.065), smoothstep(0.015, 0.55, v));
	float mancha = sin(mundo.x * 5.0 + mundo.z * 3.0) * 0.5 + 0.5;
	float humedo = (1.0 - smoothstep(1.0, 2.1, mundo.y)) * mancha;
	ALBEDO = mix(col, col * vec3(0.62, 0.92, 0.48), humedo * 0.7);
	ROUGHNESS = 1.0;
	SPECULAR = 0.08;
	if (usa_normal) { NORMAL_MAP = texture(normal_tex, UV).rgb; NORMAL_MAP_DEPTH = 0.65; }
}

shader_type spatial;
render_mode cull_back;
// 25/12/2026 · El Canouro de la cabaña: casi negro, pero CON luz (la del combate es sin luz): lo dibujan el fuego por un lado y la noche por el otro. Los ojos se encienden solos.
uniform sampler2D piel : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 ojo_a = vec3(0.0);
uniform vec3 ojo_b = vec3(0.0);
uniform float radio_ojo = 0.06;
uniform float ojos : hint_range(0.0, 1.0) = 1.0;
uniform float claridad = 0.42;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = texture(piel, UV).rgb;
	float gris = dot(base, vec3(0.3, 0.59, 0.11));
	float ojo = (1.0 - smoothstep(radio_ojo * 0.85, radio_ojo, min(distance(mundo, ojo_a), distance(mundo, ojo_b)))) * smoothstep(0.30, 0.55, min(min(base.r, base.g), base.b));
	ALBEDO = mix(vec3(gris), base, 0.62) * claridad * (1.0 - ojo);
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
	EMISSION = ojo * ojos * vec3(0.62, 0.86, 1.0) * 3.0;
}
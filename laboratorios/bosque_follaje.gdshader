shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 verde_bajo = vec3(0.018, 0.052, 0.012);
uniform vec3 verde_alto = vec3(0.075, 0.145, 0.030);
uniform float movimiento = 0.025;
uniform float normal_suave = 0.40;
global uniform vec4 oc_jugador;
varying vec3 mundo;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 0.8 + mundo.x * 0.55 + mundo.z * 0.4) * movimiento * UV.y;
}
void fragment() {
	vec4 t = texture(textura, UV);
	float opacidad = 1.0;
	if (oc_jugador.w > 0.0 && !IN_SHADOW_PASS) {
		vec3 pv = (VIEW_MATRIX * vec4(oc_jugador.xyz, 1.0)).xyz;
		vec2 f = VERTEX.xy;
		if (PROJECTION_MATRIX[3][3] < 0.5) { f *= pv.z / min(VERTEX.z, -0.001); }
		if (-VERTEX.z < -pv.z - 0.35 && mundo.y > oc_jugador.y + 0.1) {
			opacidad = smoothstep(2.4, 4.2, length(f - pv.xy));
		}
	}
	float valor = dot(t.rgb, vec3(0.24, 0.64, 0.12));
	float masa = sin(mundo.x * 0.9 + sin(mundo.z * 0.8)) * sin(mundo.z * 0.7 + mundo.y * 0.5) * 0.5 + 0.5;
	vec3 color = mix(verde_bajo, verde_alto, smoothstep(0.03, 0.70, valor) * 0.68 + masa * 0.25);
	float distancia = length(VERTEX);
	ALBEDO = mix(color, vec3(0.13, 0.21, 0.18), smoothstep(30.0, 75.0, distancia) * 0.25);
	EMISSION = ALBEDO * 0.28;
	ALPHA = t.a * opacidad;
	ALPHA_SCISSOR_THRESHOLD = 0.48;
	vec3 vertical = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, vertical, normal_suave));
	ROUGHNESS = 0.95;
	SPECULAR = 0.08;
	BACKLIGHT = ALBEDO * 0.04;
}

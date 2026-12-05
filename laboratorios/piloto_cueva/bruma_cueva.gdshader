shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Bruma baja sobre el agua de la cueva (piloto de cueva V1). La opacidad de cada vértice (COLOR.a) dice cuánta agua tiene alrededor.

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 color = vec3(0.3, 0.78, 0.82);
uniform float fuerza = 0.16;

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(ruido, mundo.xz * 0.045 + vec2(TIME * 0.006, TIME * 0.004)).r;
	float b = texture(ruido, mundo.xz * 0.11 - vec2(TIME * 0.009, -TIME * 0.005)).r;
	float jirones = smoothstep(0.30, 0.75, a * 0.65 + b * 0.35);
	ALBEDO = color;
	ALPHA = clamp(fuerza * jirones * smoothstep(0.0, 0.6, COLOR.a), 0.0, 1.0);
}

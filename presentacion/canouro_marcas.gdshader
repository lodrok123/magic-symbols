shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform sampler2D piel : source_color;
uniform vec2 eje;
uniform float restante = 0.0;
varying float longitud;

void vertex() {
	longitud = (VERTEX.z - eje.x) / eje.y;
}

void fragment() {
	vec3 tono = texture(piel, UV).rgb;
	float azul = smoothstep(0.06, 0.2, tono.b - tono.r) * smoothstep(0.12, 0.38, tono.g);
	float frente = smoothstep(0.0, 0.14, restante - (1.0 - clamp(longitud, 0.0, 1.0)) * 0.86);
	ALBEDO = vec3(0.24, 0.55, 0.95);
	ALPHA = azul * frente;
}

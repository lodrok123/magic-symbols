shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

// RESPLANDOR EN EL SUELO: luz verde suave, con el borde algo irregular. Sin disco duro.
uniform vec3 color : source_color = vec3(0.16, 0.78, 0.26);
uniform float alfa = 0.3;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float a = atan(p.y, p.x);
	float r = length(p) * (1.0 + 0.07 * sin(a * 5.0 + TIME * 0.8) + 0.04 * sin(a * 11.0 - TIME));
	float v = pow(clamp(1.0 - r, 0.0, 1.0), 1.8);
	ALBEDO = color;
	ALPHA = v * alfa;
}

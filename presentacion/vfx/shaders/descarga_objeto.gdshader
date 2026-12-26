shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;

uniform vec3 color_arco : source_color;
uniform float intensidad = 1.0;

void fragment() {
	float x = abs(UV.x*2.0-1.0);
	float centro = 1.0-smoothstep(0.06,0.31,x);
	float halo = 1.0-smoothstep(0.10,1.0,x);
	float punta = smoothstep(0.0,0.09,UV.y)*(1.0-smoothstep(0.85,1.0,UV.y));
	ALBEDO = vec3(1.7,1.48,0.9)*centro + color_arco*halo*1.35;
	ALPHA = intensidad*(0.62+0.38*punta)*(0.48*halo+0.52*centro);
}

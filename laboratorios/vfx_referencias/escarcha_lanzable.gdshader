shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float presencia=1.0;
uniform sampler2D ruido : repeat_enable;
void fragment(){
	vec2 p=(UV-0.5)*2.0;
	float r=length(p);
	float a=atan(p.y,p.x);
	float borde=0.9+0.035*sin(a*19.0)+0.03*sin(a*33.0);
	float grano=texture(ruido,UV*3.8).r;
	float detalle=texture(ruido,UV*11.0+vec2(0.31,0.13)).r;
	float escarcha=smoothstep(0.3,0.72,grano*0.65+detalle*0.35);
	float radial=pow(max(0.0,1.0-abs(sin(a*16.0+r*8.0))),5.0);
	ALBEDO=mix(vec3(0.48,0.67,0.8),vec3(0.87,0.95,0.98),escarcha);
	ALPHA=(1.0-smoothstep(borde-0.18,borde,r))*(0.28+escarcha*0.48+radial*0.17)*presencia;
}

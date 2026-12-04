shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix;
uniform sampler2D ruido : repeat_enable;
void fragment(){
	float n=texture(ruido,UV*vec2(0.7,0.9)+vec2(0.0,-TIME*0.35)).r;
	if(n<0.15){discard;}
	ALBEDO=mix(vec3(0.85,0.14,0.015),vec3(1.0,0.62,0.09),smoothstep(0.2,0.8,n));
	EMISSION=ALBEDO*0.06;
	ALPHA=1.0;
}

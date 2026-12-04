shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform vec4 color_luz : source_color = vec4(1.0,0.8,0.4,1.0);
void vertex(){
	vec3 sc=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	mat4 bb=mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	MODELVIEW_MATRIX=VIEW_MATRIX*bb;
	VERTEX=vec3((UV.x-0.5)*2.0*sc.x,(UV.y-0.5)*2.0*sc.z,0.0);
}
void fragment(){
	vec2 p=(UV-0.5)*2.0;
	float r=length(p);
	float halo=exp(-r*r*9.0)*0.36;
	float centro=exp(-r*r*95.0)*0.65;
	ALBEDO=mix(color_luz.rgb,vec3(1.0,0.96,0.8),centro);
	ALPHA=(halo+centro)*smoothstep(1.0,0.65,r);
}

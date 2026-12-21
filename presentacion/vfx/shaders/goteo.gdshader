shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

varying float vida;
varying float largo;
void vertex() {
	float id = float(INSTANCE_ID);
	float k = fract(0.618034*id + 0.24);
	float u = fract(TIME * (0.50 + 0.44*k) + id * 0.386);
	float cae = clamp((u-0.26)/0.38,0.0,1.0);
	float h = INSTANCE_CUSTOM.r;
	vec3 centro = MODELVIEW_MATRIX[3].xyz;
	centro += mat3(VIEW_MATRIX)*vec3(0.,-h*cae*cae,0.);
	vida = smoothstep(0.0,0.20,u) * (1.-smoothstep(0.51,0.64,u));
	largo = 1.0+1.85*cae;
	vec2 q = VERTEX.xy * (0.050+0.030*k) * vec2(1.,largo) * (0.5+0.5*vida);
	POSITION = PROJECTION_MATRIX*vec4(centro+vec3(q,0.),1.);
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	p.x *= 1.0 + 0.72*max(0.,-p.y);
	float d = length(p);
	float luz = 1.0-smoothstep(0.12,0.61,length(p+vec2(0.24,0.22)));
	ALBEDO = mix(vec3(0.05,0.60,1.12),vec3(1.6,1.95,2.1),luz+0.20*smoothstep(0.55,0.9,d));
	ALPHA = (1.0-smoothstep(0.68,1.0,d))*vida;
}

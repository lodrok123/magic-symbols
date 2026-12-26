shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
varying float seed;
void vertex(){
	seed = dot(MODEL_MATRIX[3].xz,vec2(4.12,2.38));
	vec3 up = vec3(0.,1.,0.);
	vec3 right = normalize(cross(up,INV_VIEW_MATRIX[2].xyz));
	vec3 p = MODEL_MATRIX[3].xyz + right*VERTEX.x*length(MODEL_MATRIX[0].xyz) + up*(VERTEX.y+0.5)*length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
	float y = 1.-UV.y;
	float t = TIME*8.+seed;
	float x = (UV.x-.5)*2.+y*(.26*sin(t-y*7.)+.12*sin(2.4*t-y*15.));
	float h = y*(1.17+.16*sin(t)+.09*sin(2.3*t-4.*x));
	float d = abs(x)+pow(h,1.35)+.12*sin(11.*x+t-y*8.)+.06*sin(21.*x+y*17.-t);
	vec3 col = mix(vec3(2.,.105,.004),vec3(2.4,.51,.025),1.-smoothstep(.42,.85,d));
	ALBEDO = mix(col,vec3(2.8,1.75,.52),1.-smoothstep(.13,.41,d));
	ALPHA = (1.-smoothstep(.78,1.,d))*smoothstep(0.,.24,y+.13*sin(x*3.+seed))*(1.-smoothstep(.78,1.,y))*.96;
}

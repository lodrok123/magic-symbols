shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec3 tinte : source_color;
uniform float fase;
uniform int tipo;
void fragment(){
	vec2 p=(UV-0.5)*2.08;
	float r=length(p);
	float a=atan(p.y,p.x+0.00001);
	float radio=mix(0.16,1.,1.-pow(1.-min(fase*1.65,1.),2.));
	float d=radio-r;
	float borde=1.-smoothstep(0.,0.013,abs(d));
	float forma=0.;
	if(tipo==1){
		float puntas=pow(abs(sin(a*23.+0.7*sin(a*11.))),5.);
		forma=smoothstep(0.,0.02,d)*(1.-smoothstep(0.,0.06+0.16*puntas,d));
	}else if(tipo==2){
		float b=sin(a*16.)*0.024+cos(a*9.)*0.031;
		forma=1.-smoothstep(0.01,0.046,abs(d-0.08-b));
	}else if(tipo==3){
		float espiral=sin(26.*d+4.*a+sin(a*5.)-fase*8.);
		forma=0.55*(0.5+0.5*espiral)*smoothstep(0.,0.06,d)*(1.-smoothstep(0.04,0.29,d));
	}else{
		forma=0.7*(1.-smoothstep(0.,0.016,abs(d-0.06)))+0.38*(1.-smoothstep(0.,0.012,abs(d-0.128)));
	}
	float k=1.-smoothstep(0.46,1.,fase);
	ALBEDO=tinte*1.75+vec3(0.4*borde);
	ALPHA=k*smoothstep(0.,0.1,fase)*(0.64*borde+0.40*forma);
}

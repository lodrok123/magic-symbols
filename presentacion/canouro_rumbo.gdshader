shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float largo;
uniform float progreso;
uniform bool fija;
uniform float final_carga;
void fragment(){
	float x = abs(UV.x*2.-1.);
	float z = (1.-UV.y)*largo;
	float f = smoothstep(0.0,0.65,z)*smoothstep(0.,0.35,largo-z);
	float paso = fract((z+x*0.52-TIME*(fija?2.45:1.6))/1.85);
	float punta = (1.-smoothstep(0.03,0.085,abs(paso-0.5)))*(1.-smoothstep(0.52,0.68,x));
	float borde = smoothstep(0.92,0.97,x);
	float raya = (1.-smoothstep(0.015,0.055,x))*step(0.42,fract(z*1.35));
	float avance = smoothstep(0.,0.035,progreso-z/max(largo,0.01));
	if(fija){
		ALBEDO = mix(vec3(1.7,0.73,0.20), vec3(2.,1.65,0.88),max(avance,final_carga));
		ALPHA = f*min(1.,punta*(0.62+final_carga*0.38)+borde*avance);
	}else{
		ALBEDO = vec3(0.29,0.76,1.28);
		ALPHA = f*min(1.,punta*0.67+raya*0.75+borde*0.30+0.065);
	}
}

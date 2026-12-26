shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
#include "res://presentacion/vfx/toy/agua_toy.gdshaderinc"
uniform sampler2D liquido : filter_linear_mipmap, repeat_enable;
uniform float edad;
uniform float radio;
uniform float altura;
uniform float fase;
varying float ola;
varying float frente;
void vertex(){
	float a=UV.x*6.2831853;
	float s=UV.y;
	vec2 eje=vec2(cos(a),sin(a));
	float d=sin(a*7.0-edad*5.0+fase);
	float sal=sin(a*13.0+edad*8.0);
	float cae=smoothstep(0.25,0.65,edad+0.052*d);
	float h=altura*(1.0+0.21*d+0.115*sal);
	float r=radio+0.034*d+0.016*sal;
	// Espalda, vuelta de la cresta y cara cóncava.
	float y;
	if(s<0.44){
		float u=s/0.44;
		r-=min(r*0.78,0.44)*(1.0-u);
		y=1.0-pow(1.0-u,1.65);
	}else if(s<0.67){
		float ang=(s-0.44)/0.23*(1.85+0.72*cae);
		r+=0.24*h*sin(ang);
		y=0.76+0.24*cos(ang);
	}else{
		float u=(s-0.67)/0.33;
		float ang=1.85+0.72*cae;
		r+=0.24*h*sin(ang)-0.115*sin(u*3.14159)+0.085*u;
		y=(0.76+0.24*cos(ang))*(1.0-u);
	}
	r+=cae*0.13*y;
	ola=y;
	frente=smoothstep(-0.2,0.86,(mat3(MODELVIEW_MATRIX)*vec3(eje.x,0.0,eje.y)).z);
	VERTEX=vec3(eje.x*r,0.036+h*y*(1.0-0.42*frente),eje.y*r);
}
void fragment(){
	float s=UV.y;
	vec2 uv=vec2(UV.x*6.0+edad*0.15,s*0.85-edad*1.12);
	float ruido=texture(flujo,uv*vec2(0.5,0.8)).r;
	float veta=texture(liquido,uv+vec2(ruido*0.09,0.0)).r;
	float luz=agua_cau(vec2(UV.x*5.0,s-edad*0.7),edad*2.0);
	float espuma=1.0-smoothstep(0.045,0.129,abs(s-0.54+0.06*(ruido-0.5))+0.084*(0.43-veta)-0.047*luz);
	espuma=max(espuma,smoothstep(0.88,0.99,s+0.10*ruido));
	vec3 c=agua_tonos(0.17+0.26*veta+0.21*luz+0.34*ola,0.43,0.84,0.08);
	c=agua_cau_color(c,luz,0.36);
	ALBEDO=mix(c,tono_c,espuma)*brillo;
	ALPHA=vida*(0.68+0.26*espuma)*(1.0-0.18*frente)*smoothstep(0.0,0.12,s);
}

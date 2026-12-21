shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform int tipo;
uniform vec3 tono : source_color;
uniform bool estela;
uniform float fase;
uniform float diametro;
uniform float largo;
void vertex(){
	vec4 vista=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
	if(estela){
		vec3 eje=(MODELVIEW_MATRIX*vec4(0.,0.,1.,0.)).xyz;
		vec2 n=normalize(eje.xy+vec2(0.00001));
		vista.xyz+=eje*(UV.x*largo-0.18);
		vista.xy+=vec2(-n.y,n.x)*VERTEX.y*0.78;
	}else{
		vista.xy+=VERTEX.xy*diametro;
	}
	POSITION=PROJECTION_MATRIX*vista;
}
float linea(float x,float w){
	return 1.-smoothstep(w*0.28,w,abs(x));
}
void fragment(){
	float a=0.;
	float luz=0.;
	float t=fase;
	if(estela){
		float x=UV.x;
		float y=UV.y*2.-1.;
		float onda=sin(14.*x-t*9.);
		float fino=linea(y,0.135)*(1.-x);
		if(tipo==1){
			float lengua=0.48+0.15*sin(32.*x-t*19.)+0.11*cos(55.*x+t*17.);
			a=linea(y-onda*0.12,lengua)*(1.-x)+0.6*linea(abs(y)-0.58,0.12)*pow(max(0.,onda),4.);
		}else if(tipo==2){
			vec2 bur=vec2(fract(5.*x-t*1.3)-0.5,y-0.28*onda);
			a=1.-smoothstep(0.19,0.35,length(bur));
			a+=linea(y-0.28*onda,0.14);
		}else if(tipo==3){
			a=0.78*linea(y-0.42*onda,0.46)+0.7*linea(y+0.35*onda,0.38);
		}else{
			a=linea(abs(y)-0.28-0.17*onda,0.16)+0.42*linea(y,0.23);
		}
		a=(a+fino)*(1.-smoothstep(0.64,1.,x));
		luz=fino+linea(length(vec2(5.*(x-0.065),y)),0.34);
	}else{
		vec2 p=2.*UV-1.;
		float r=length(p);
		float ang=atan(p.y,p.x+0.00001);
		float f=1.-pow(1.-t,3.);
		float radio=0.12+0.58*f;
		float anillo=linea(r-radio,0.037);
		if(tipo==1){
			// Corona de puntas que se encienden hacia fuera.
			float punta=pow(0.5+0.5*cos(12.*ang+0.9*sin(ang*3.+t*7.)),3.);
			float frente=radio+0.26*punta;
			a=anillo+linea(r-frente,0.06)+0.72*smoothstep(radio-0.2,radio,r)*(1.-smoothstep(frente-0.04,frente,r));
			luz=anillo*0.65;
		}else if(tipo==2){
			float n=round((ang-t*0.52)*8./TAU);
			float b=n*TAU/8.+t*0.52;
			vec2 bur=p-vec2(cos(b),sin(b))*radio;
			float tam=0.115+0.038*sin(n*TAU*0.375+t*8.);
			a=linea(r-radio*0.72-0.06*cos(8.*ang-t*4.16),0.065)+linea(length(bur)-tam,0.042)+0.43*(1.-smoothstep(0.,tam,length(bur)));
			luz=linea(length(bur+vec2(0.035,0.05)),0.044);
		}else if(tipo==3){
			float espiral=sin(ang*3.-r*8.-t*9.);
			a=(0.2+0.82*pow(0.5+0.5*espiral,2.))*linea(r-radio*0.68,0.41)+0.63*linea(r-radio-0.065*espiral,0.052);
			luz=0.5*linea(espiral-0.84,0.12)*linea(r-radio*0.68,0.36);
		}else{
			float onda=0.04*sin(ang*5.+t*8.);
			a=anillo+0.83*linea(r-radio*0.68-onda,0.034)+0.7*linea(r-radio*0.41+onda,0.024);
			luz=linea(r-radio-0.13,0.055)*pow(max(0.,cos(ang*10.)),5.);
		}
		luz+=exp(-10.*r)*(1.-t)*3.;
		a=(a+luz)*(1.-smoothstep(0.36,1.,t));
	}
	ALBEDO=tono*(1.55+0.55*a)+vec3(luz*1.4);
	ALPHA=clamp(a,0.,1.);
}

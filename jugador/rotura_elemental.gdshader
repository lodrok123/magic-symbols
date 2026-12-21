shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform int tipo;
uniform float segundos;
uniform vec3 radios;
varying vec4 datos;
varying float vuelo;
varying float vida;

float hash21(vec2 p){
	vec3 p3=fract(vec3(p.xyx)*0.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float ruido(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
	           mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);
}
void vertex(){
	// Ángulo, altura inicial, variación individual y altura del terreno.
	datos=INSTANCE_CUSTOM;
	float a=datos.x;
	float h=datos.y;
	float k=datos.z;
	float r=fract(k*79.17);
	float t=max(0.,segundos-0.09*r);
	vec3 dir=vec3(cos(a),0.,sin(a));
	vec3 lado=vec3(-dir.z,0.,dir.x);
	vec3 p=dir*sqrt(1.-h*h)*radios+vec3(0.,h*radios.y,0.);
	vec2 tam=vec2(1.);
	vec3 velocidad=vec3(0.,1.,0.);
	float estira=1.;
	float plano=0.;
	vida=smoothstep(0.,0.035,t);
	vuelo=-1.;
	if(tipo==1){
		float empuje=1.-exp(-3.1*t);
		float deriva=sin(5.*t+a*6.)*0.14*t;
		p+=dir*(0.38+1.9*k)*empuje+lado*deriva;
		p.y+=(0.28+0.97*r)*t+0.52*empuje;
		velocidad=dir*4.5*(1.-empuje)+vec3(0.,0.6+r,0.);
		tam=vec2(0.13+0.14*k);
		estira=1.05+1.4*exp(-2.2*t);
		vida*=1.-smoothstep(0.43+0.7*k,1.05+1.07*k,t);
	}else if(tipo==3){
		float empuje=1.-exp(-1.85*t);
		p+=dir*(0.60+1.20*k)*empuje+vec3(0.51,0.28+0.28*r,-0.13)*t;
		p+=lado*0.32*sin(a+1.8*t)*empuje;
		tam=vec2((0.55+0.53*r+1.32*empuje)*(0.85+0.28*k));
		vida*=1.-smoothstep(0.31+0.43*k,1.72+0.68*r,t);
	}else{
		bool agua=tipo==4;
		float suelo=datos.w+0.034;
		float vy=(agua?1.15:0.72)+2.35*r;
		float g=agua?12.5:14.;
		float cae=(vy+sqrt(vy*vy+2.*g*max(0.,p.y-suelo)))/g;
		float u=min(t,cae);
		float alcance=0.56+1.64*k;
		p+=dir*alcance*(u/cae);
		p.y+=u*(vy-0.5*g*u);
		vuelo=t-cae;
		velocidad=dir*alcance/cae+vec3(0.,vy-g*u,0.);
		float diam=agua?0.065+0.099*r:0.13+0.27*r*r;
		tam=vec2(diam);
		estira=1.+min(1.1,length(velocidad)*0.17);
		if(vuelo>=0.){
			p.y=suelo;
			plano=1.;
			estira=1.;
			float expansion=1.-exp(-vuelo*15.);
			tam*=agua?1.65+2.7*expansion:0.94+0.93*expansion;
			vida*=1.-smoothstep(agua?0.85+0.67*k:0.67+0.36*k,agua?2.45+0.46*k:1.55+0.46*k,vuelo);
		}
	}
	vec2 q=VERTEX.xy*tam;
	vec4 vista=MODELVIEW_MATRIX*vec4(p,1.);
	if(plano>0.5){
		vista+=MODELVIEW_MATRIX*vec4(q.x,0.,q.y,0.);
	}else{
		vec2 eje=normalize((MODELVIEW_MATRIX*vec4(velocidad,0.)).xy+vec2(0.0001));
		vista.xy+=vec2(eje.y,-eje.x)*q.x+eje*q.y*estira;
	}
	POSITION=PROJECTION_MATRIX*vista;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float d=length(p);
	float k=datos.z;
	float r=fract(k*79.17);
	float a=0.;
	vec3 col=vec3(0.);
	if(tipo==1){
		float nucleo=1.-smoothstep(0.055,0.26,d);
		float halo=pow(max(0.,1.-d),2.);
		float pulso=0.78+0.22*sin(segundos*19.+k*66.);
		col=mix(vec3(2.4,0.14,0.008),vec3(4.,2.15,0.36),nucleo)*pulso;
		a=(0.76*halo+nucleo)*pulso;
	}else if(tipo==3){
		vec2 uv=p*2.35+vec2(k*45.,r*43.-segundos*0.65);
		float n=ruido(uv)*0.59+ruido(uv*2.3+segundos*0.4)*0.29+ruido(uv*5.4)*0.12;
		float nube=1.-smoothstep(0.08,0.93,d+0.72*(n-0.5));
		col=mix(vec3(0.075,0.053,0.12),vec3(0.58,0.49,0.73),clamp(n-0.22*p.y,0.,1.));
		a=nube*(0.46+0.29*r)*(1.-smoothstep(0.80,1.,d));
	}else{
		bool agua=tipo==4;
		float onda=0.;
		if(vuelo>=0.){
			if(agua){
				onda=(1.-smoothstep(0.015,0.066,abs(d-0.88*(1.-exp(-7.*vuelo)))))*(1.-smoothstep(0.12,0.62,vuelo));
				p*=3.65;
			}else{
				float ang=atan(p.y,p.x+0.0001);
				p*=1.43+0.22*sin(ang*5.+k*14.)+0.18*cos(ang*7.+r*21.);
			}
		}else{
			p.x*=1.+p.y*0.26;
		}
		d=length(p);
		float brillo=1.-smoothstep(0.075,0.255,length(p-vec2(-0.31,-0.34)));
		float borde=smoothstep(0.41,0.88,d);
		float lente=1.-smoothstep(0.79,0.98,d);
		if(agua){
			col=mix(vec3(0.03,0.50,0.85),vec3(0.49,1.42,1.68),borde)+brillo*2.1;
			a=lente*(0.56+0.34*borde+brillo)+0.78*onda;
		}else{
			col=mix(vec3(0.42,1.28,0.047),vec3(0.055,0.29,0.012),borde)+brillo*vec3(0.93,1.,0.44);
			a=lente*(vuelo<0.?0.98:0.83);
			if(tipo==5){
				col=mix(vec3(0.46,0.25,0.12),vec3(0.18,0.09,0.04),borde)+0.26*brillo;
				a*=1.-smoothstep(0.01,0.29,vuelo);
			}
		}
	}
	ALBEDO=col;
	ALPHA=clamp(a,0.,1.)*vida;
}

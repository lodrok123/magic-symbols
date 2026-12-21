shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform int elemento;
uniform float reloj;
uniform float entrada;
uniform float pulso;
varying vec2 cristal;
void vertex(){
	// Ejes del cabujón en el espacio local del GLB, de muñeca a codo.
	cristal=(vec2(dot(VERTEX,vec3(-0.95597,0.09073,0.2791)),dot(VERTEX,vec3(0.15606,-0.64824,0.74527)))-vec2(0.00290,0.00490))/vec2(0.0161,0.0256);
}
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float ruido(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
mat2 giro(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float veta(vec2 p){
	return 0.57*ruido(p)+0.29*ruido(giro(0.86)*p*2.15)+0.14*ruido(p*4.7);
}
float disco(vec2 p,float r){return 1.-smoothstep(r-0.017,r+0.017,length(p));}
vec3 llama(vec2 p,float t){
	vec2 q=vec2(3.2*p.x,1.8*p.y-1.42*t);
	q.x+=0.68*sin(4.2*p.y-3.1*t)+1.4*(veta(q*0.84)-0.5);
	float humo=veta(q);
	float f=humo+0.21-0.36*p.y-0.22*abs(p.x);
	vec3 c=mix(vec3(0.105,0.003,0.003),vec3(0.88,0.045,0.002),smoothstep(0.18,0.55,f));
	c=mix(c,vec3(1.7,0.32,0.002),smoothstep(0.55,0.73,f));
	c+=vec3(0.92,0.77,0.17)*smoothstep(0.74,0.97,f);
	c+=vec3(0.85,0.34,0.03)*exp(-45.*abs(f-0.62));
	for(int i=0;i<8;i++){
		float k=float(i);
		float a=fract(t*0.55+k*0.384);
		vec2 s=p-vec2(0.72*sin(45.2*k)+0.10*sin(t*4.+k),2.*a-1.);
		c+=vec3(1.8,1.1,0.35)*disco(s*vec2(1.,0.55),0.019)*sin(3.14*a);
	}
	return c;
}
vec3 ola(vec2 p,float t){
	// Cresta que se curva sobre sí misma. La espuma avanza a lo largo de la ola.
	vec2 q=p-vec2(0.12+0.13*sin(t*1.6),0.055+0.10*cos(t*2.1));
	q.y*=1.24;
	float radio=length(q);
	q=giro(3.85*exp(-2.2*radio)+0.18*sin(2.*t))*q;
	float espuma=veta(q*7.+vec2(-t*1.65,t*0.58));
	float y=q.y+0.12*sin(4.*q.x-2.*t)+0.19*(espuma-0.5);
	vec3 c=mix(vec3(0.005,0.038,0.17),vec3(0.008,0.58,0.88),0.5+0.5*cos(5.3*y-1.));
	if(y<0.){
		float luz=veta(vec2(q.x*3.-t*1.65,y*12.));
		c=mix(vec3(0.002,0.045,0.22),vec3(0.006,0.78,0.83),smoothstep(0.2,0.81,luz+0.35*y));
		c+=vec3(0.19,0.52,0.79)*pow(max(0.,cos(20.*y+4.*luz)),5.);
	}
	c+=vec3(0.74,1.28,1.36)*(1.-smoothstep(0.012,0.05+0.16*espuma,abs(y)))*(0.55+espuma);
	for(int i=0;i<12;i++){
		float k=float(i),a=fract(0.32*t+0.176*k);
		vec2 s=p-vec2(0.79*sin(k*27.)+0.07*cos(t*2.+k),a*2.-1.);
		s.y*=1.49;
		c+=vec3(0.54,0.93,1.)*exp(-105.*abs(length(s)-0.018-0.023*fract(k*0.73)))*sin(3.14*a);
	}
	return c;
}
vec3 roca(vec2 p,float t){
	vec3 c=vec3(0.078,0.027,0.012)+vec3(0.37,0.17,0.031)*veta(5.*p-vec2(0.,0.48*t));
	for(int j=0;j<10;j++){
		float i=float(j);
		float a=i*2.4+t*0.54;
		float r=j==0 ? 0. : 0.6+0.15*sin(i*7.+t);
		vec2 q=p-vec2(r*cos(a),r*sin(a)+0.064*sin(t*1.7+i));
		q=giro(i*9.3+t*(0.37+0.22*sin(i)))*q;
		q/=j==0 ? 0.40 : 0.12+0.15*fract(i*0.618);
		float b=abs(q.x+0.21*q.y),h=abs(q.y-0.19*q.x)*1.28;
		float d=max(max(b,h),0.66*(b+h)+0.12*q.x);
		c+=vec3(0.78,0.37,0.057)*exp(-6.*abs(d-1.));
		if(d<1.){
			float plano=b>h ? (q.x>0.?0.28:0.72) : (q.y>0.?1.:0.13);
			if(d<0.58+0.18*q.x) plano=0.48;
			c=vec3(0.95,0.62,0.31)*plano*(0.7+0.46*ruido(q*6.))+vec3(0.046,0.026,0.015);
			c+=vec3(1.4,0.88,0.22)*smoothstep(0.85,1.,d);
		}
	}
	return c;
}
void fragment(){
	vec2 p=cristal;
	float r=length(p);
	vec2 q=p*(0.82+0.18*r*r)+0.065*NORMAL.xy;
	vec3 c;
	if(elemento==0){c=llama(q,reloj);}
	else if(elemento==3){c=ola(q,reloj);}
	else{c=roca(q,reloj);}
	float brillo=pow(max(0.,dot(NORMAL,normalize(vec3(-0.38,0.54,0.77)))),32.);
	float bisel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	c*=1.-0.68*smoothstep(0.72,1.04,r);
	c+=vec3(0.42,0.38,0.31)*bisel+vec3(0.95,0.98,1.)*brillo*0.86;
	c+=vec3(0.53,0.49,0.39)*exp(-45.*abs(r-0.91));
	ALBEDO=c*(1.+0.34*pulso);
	ALPHA=entrada;
}

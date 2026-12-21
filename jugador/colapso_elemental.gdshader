shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float segundos;
uniform vec3 radios;
uniform int tipo;
varying float fase;
varying float semilla;
varying float visibilidad;

float azar(vec2 p){
	vec3 q=fract(p.xyx*vec3(0.1031,0.103,0.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float ruido(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(azar(i),azar(i+vec2(1.,0.)),f.x),mix(azar(i+vec2(0.,1.)),azar(i+1.),f.x),f.y);
}
void vertex(){
	float a=INSTANCE_CUSTOM.x;
	float h=INSTANCE_CUSTOM.y;
	float k=INSTANCE_CUSTOM.z;
	float r=INSTANCE_CUSTOM.w;
	semilla=k;
	float edad=segundos-0.048*r;
	float t=max(0.,edad);
	vec3 dir=vec3(cos(a),0.,sin(a));
	vec3 p=dir*sqrt(1.-h*h)*radios+vec3(0.,(0.15+h)*radios.y,0.);
	vec4 vista;
	if(tipo==2){
		// El gel se despega, flota y se abre en una película fina.
		fase=clamp(t/(0.34+0.30*r),0.,1.);
		p+=dir*(0.37+0.84*r)*(1.-exp(-5.*t));
		p+=vec3(-dir.z,0.,dir.x)*0.065*sin(t*12.+a);
		p.y+=t*(0.63+0.67*k);
		vista=MODELVIEW_MATRIX*vec4(p,1.);
		float tam=(0.07+0.14*k*k)*(0.58+0.42*smoothstep(0.,0.26,fase)+0.29*smoothstep(0.78,1.,fase));
		float balance=0.052*sin(a+18.*t);
		vista.xy+=VERTEX.xy*tam*vec2(1.+balance,1.-balance);
		visibilidad=smoothstep(0.,0.035,t)*(1.-smoothstep(0.82,1.,fase));
	}else if(tipo==3){
		// Volutas frente al cuerpo, sin ocultar el entorno ni modificar la IA.
		fase=clamp(t/0.85,0.,1.);
		float avance=1.-exp(-5.3*t);
		float giro=a+avance*(0.55+k);
		vista=MODELVIEW_MATRIX*vec4(0.,0.23*radios.y,0.,1.);
		vista.xy+=vec2(cos(giro),sin(giro)*0.77)*(0.09+0.64*k)*avance;
		vista.y+=0.19*t;
		vista.z+=0.58+0.14*r;
		vista.xy+=VERTEX.xy*(0.61+0.45*r+0.37*avance);
		visibilidad=smoothstep(0.,0.085,t)*(1.-smoothstep(0.24+0.16*r,0.84,t));
	}else{
		// Arco balístico y disolución antes del contacto con el suelo.
		vec3 v=dir*(1.15+2.55*k)+vec3(0.,0.48+2.*r,0.);
		p+=v*t-vec3(0.,5.5*t*t,0.);
		vec2 rapidez=(MODELVIEW_MATRIX*vec4(v-vec3(0.,11.*t,0.),0.)).xy;
		vec2 eje=normalize(rapidez+vec2(0.0001));
		fase=clamp(t/(0.29+0.26*r),0.,1.);
		float ancho=(0.046+0.051*r)*(1.-0.5*fase);
		vista=MODELVIEW_MATRIX*vec4(p,1.);
		vista.xy+=ancho*(vec2(eje.y,-eje.x)*VERTEX.x+eje*VERTEX.y*(1.12+0.27*length(rapidez)));
		visibilidad=smoothstep(0.,0.024,t)*(1.-smoothstep(0.55,1.,fase))*smoothstep(-0.19,0.01,p.y);
	}
	POSITION=PROJECTION_MATRIX*vista;
}
void fragment(){
	vec2 p=2.*UV-1.;
	float d=length(p);
	float alpha=0.;
	vec3 color=vec3(0.);
	if(tipo==2){
		float borde=1.-smoothstep(0.024,0.14+0.3*fwidth(d),abs(d-0.81));
		float luz=1.-smoothstep(0.055,0.25,length(p+vec2(0.36,0.43)));
		float piel=1.-smoothstep(0.64,0.88,d);
		color=mix(vec3(0.046,0.39,0.012),vec3(0.74,1.52,0.14),borde)+luz*vec3(1.7,1.8,1.2);
		alpha=0.21*piel+0.84*borde+luz;
	}else if(tipo==3){
		float a=d*2.7+semilla*6.-fase*2.;
		vec2 q=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p*2.1+semilla*36.;
		float n=ruido(q)*0.55+ruido(q*2.4+fase)*0.31+ruido(q*5.2)*0.14;
		float forma=d+0.59*(n-0.5);
		float borde=1.-smoothstep(0.08,0.42,abs(forma-0.62));
		color=mix(vec3(0.037,0.019,0.071),vec3(0.34,0.19,0.51),smoothstep(0.22,0.84,n))+borde*vec3(0.09,0.041,0.142);
		alpha=0.63*(1.-smoothstep(0.19,0.94,forma))*(1.-smoothstep(0.72,1.,d));
	}else{
		p.x*=1.24-0.53*p.y;
		d=length(p);
		float reflejo=1.-smoothstep(0.08,0.36,length(p-vec2(-0.18,0.13)));
		color=mix(vec3(0.025,0.47,0.81),vec3(0.23,1.36,1.87),smoothstep(0.28,0.85,d))+reflejo*1.35;
		alpha=(1.-smoothstep(0.69,0.97,d))*(0.74+0.2*reflejo);
	}
	ALBEDO=color;
	ALPHA=clamp(alpha,0.,1.)*visibilidad;
}

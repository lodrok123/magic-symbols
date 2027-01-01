shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float tiempo;
uniform float apertura;
uniform float rotura = 0.;
uniform float edad = 2.;
uniform vec3 golpe;
uniform int elemento;
varying float sem;
varying float energia;
varying vec3 punto;
void vertex(){
	float a=INSTANCE_CUSTOM.x;
	float h=INSTANCE_CUSTOM.y;
	sem=INSTANCE_CUSTOM.z;
	float r=INSTANCE_CUSTOM.w;
	float t=tiempo;
	float k=smoothstep(0.,1.,apertura);
	float col=smoothstep(0.,1.,rotura);
	float f=fract(t*(0.68+0.32*r)+sem);
	bool roca=elemento==5;
	bool fuego=elemento==1;
	a+=sin(t*0.84+sem*6.)*0.055;
	h+=0.038*sin(t*1.65+a*2.);
	if(!roca){
		h=mix(-0.45,0.94,f);
		a+=0.62*f;
	}
	vec3 n=vec3(sin(a)*sqrt(1.-h*h),h,cos(a)*sqrt(1.-h*h));
	float d=distance(n,golpe);
	float pulso=smoothstep(0.,0.07,edad)*(1.-smoothstep(0.10,0.53,edad));
	energia=pulso*(1.-smoothstep(0.08,1.15,d));
	if(roca){
		n=normalize(mix(n,golpe,energia*0.49));
	}
	vec3 u=normalize(cross(vec3(0.,1.,0.),n));
	vec3 v=cross(n,u);
	vec3 centro=n*(1.015+0.035*r);
	centro.y=centro.y*0.81+0.19;
	vec3 escala;
	if(roca){
		escala=vec3(0.20,0.145,0.073)*(0.42+0.85*sem)*(1.+0.34*energia);
		float cara=abs(normalize((MODELVIEW_MATRIX*vec4(n,0.)).xyz).z);
		escala*=1.-0.87*smoothstep(0.67,0.96,cara)*(1.-energia);
		centro+=n*0.065*energia;
		centro+=col*vec3(n.x*0.2,-0.28-r*0.3,n.z*0.2);
	}else{
		float vida=sin(PI*f);
		escala=(fuego ? vec3(0.015,0.048,0.012) : vec3(0.021,0.027,0.021))*vida*(0.32+r);
		centro+=n*(0.06*r+0.18*energia);
	}
	float giro=roca ? 6.28*r+0.12*sin(t+sem*6.) : 0.32*sin(a+t*3.);
	vec3 p=VERTEX;
	p.xy=mat2(vec2(cos(giro),sin(giro)),vec2(-sin(giro),cos(giro)))*(p.xy*escala.xy);
	VERTEX=centro+mat3(u,v,n)*vec3(p.xy,p.z*escala.z)*k*(1.-col);
	punto=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 normal=normalize(cross(dFdx(punto),dFdy(punto)));
	if(dot(normal,VIEW)<0.) normal=-normal;
	float luz=max(0.,dot(normal,normalize(vec3(-0.4,0.8,0.45))));
	float filo=pow(1.-abs(dot(normal,VIEW)),3.);
	if(elemento==5){
		vec3 base=mix(vec3(0.13,0.074,0.045),vec3(0.54,0.36,0.225),sem);
		ALBEDO=base*(0.48+1.18*luz)+vec3(1.,0.64,0.21)*(0.38*filo+0.42*energia)+vec3(0.13,0.11,0.09)*luz;
	}else if(elemento==1){
		ALBEDO=vec3(2.4,0.43+0.8*luz,0.06);
	}else{
		ALBEDO=mix(vec3(0.035,0.52,0.92),vec3(1.3,1.8,2.),max(filo,luz*luz));
	}
}

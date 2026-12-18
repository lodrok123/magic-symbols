shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec2 radio;
uniform float vida=1.0;
uniform float cierre=1.0;
uniform float retira=0.0;
uniform float velocidad=1.0;
uniform float tono=0.0;
uniform float brillo=1.0;
varying vec2 p;
vec2 semilla(vec2 v){
	return fract(sin(vec2(dot(v,vec2(17.3,84.6)),dot(v,vec2(93.7,32.1))))*4375.3);
}
void vertex(){
	p=VERTEX.xz;
	VERTEX.y=0.012+0.115*semilla(floor(p*22.0)).x*(1.0-smoothstep(radio.y,radio.y+0.31,abs(p.y)));
}
void fragment(){
	float t=TIME * velocidad;
	float d=clamp(abs(p.x)/radio.x,0.0,1.0);
	float encendido=smoothstep(0.52*d,0.52*d+0.48,cierre)*(1.0-smoothstep(0.64*(1.0-d),0.64*(1.0-d)+0.36,retira));
	vec2 q=p*vec2(8.7,11.3)+0.14*sin(p.yx*28.0)+0.055*sin(p.xy*81.0);
	vec2 celda=floor(q);
	vec2 f=fract(q);
	vec2 dist=vec2(6.0);
	float roca=0.0;
	for(int i=-1;i<=1;i++){
		for(int j=-1;j<=1;j++){
			vec2 b=vec2(float(i),float(j));
			vec2 s=semilla(celda+b);
			vec2 delta=b+0.15+0.7*s-f;
			float k=dot(delta,delta);
			if(k<dist.x){dist=vec2(k,dist.x);roca=s.x;}
			else {dist.y=min(dist.y,k);}
		}
	}
	float ondula = 0.047*sin(12.0*p.x)+0.029*cos(19.0*p.x+3.0*p.y);
	float borde=max(abs(p.x)-radio.x,abs(p.y+ondula)-radio.y);
	float mascara=1.0-smoothstep(-0.09,0.26,borde+0.21*(roca-0.5)+0.052*sin(13.0*p.x));
	float grieta=exp(-13.0*(dist.y-dist.x));
	float pulso=0.54+0.27*sin(4.0*t+8.0*p.x+roca)+0.13*sin(7.0*t+11.0*p.y);
	vec3 c=vec3(0.055,0.012,0.004)*(0.4+roca)+vec3(1.45,0.23,0.008)*pulso*(grieta+0.23*dist.x);
	c+=vec3(1.0,0.48,0.045)*pow(grieta*pulso,3.0);
	// Los surcos rojos permanecen en el suelo. El calor recorre el lecho en grupos.
	float foco=0.5+0.5*sin(9.0*p.x-2.7*t+2.2*sin(12.0*p.y+1.6*t));
	float centro=1.0-smoothstep(-0.15,0.16,borde);
	float chispas=smoothstep(0.78,1.0,roca)*smoothstep(0.27,0.43,dist.x);
	c*=0.32+0.91*foco;
	c+=vec3(1.4,0.245,0.008)*(0.12+0.7*foco)*(centro*(0.15+grieta)+chispas);
	float halo=0.24*(1.0-smoothstep(-0.08,0.46,borde))*(0.62+0.38*foco);
	c=mix(vec3(0.58,0.085,0.006),c,mascara);
	mascara=max(mascara,halo);
	ALBEDO=mix(c,c.bgr,tono)*brillo;
	ALPHA=mascara*vida*encendido;
}




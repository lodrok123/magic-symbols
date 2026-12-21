shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D fondo : hint_screen_texture, repeat_disable, filter_linear;
uniform float segundos = -1.;
uniform vec3 tinte : source_color;
uniform vec3 radios;
uniform float tiempo;
uniform float desgaste;
uniform vec4 marcas[16];
uniform int total_marcas;
uniform float apertura;
varying vec3 aristas;
varying flat int ocultos;
varying vec3 punto;
varying float reflejo;
varying float vida;
varying float posado;

void vertex(){
	aristas=COLOR.rgb;
	ocultos=int(round(COLOR.a*255.));
	punto=VERTEX;
	vida=1.;
	posado=0.;
	reflejo=0.;
	if(segundos>=0.){
		float r=UV.x;
		float k=UV.y;
		float t=max(0.,segundos-0.032*k);
		vec3 centro=NORMAL*UV2.x;
		vec3 origen=centro*radios;
		vec3 p=(VERTEX-centro)*radios;
		vec3 exterior=normalize(vec3(centro.x,0.,centro.z));
		vec3 lateral=cross(exterior,vec3(0.,1.,0.));
		vec3 eje=normalize(lateral+(r-0.5)*2.0*exterior+vec3(0.,k,0.));
		float vy=0.75+2.35*k;
		float suelo=UV2.y+0.026+0.012*r;
		float cae=(vy+sqrt(vy*vy+22.*max(0.,origen.y-suelo)))/11.;
		float rebote=max(0.,t-cae);
		float salto=(11.*cae-vy)*0.23;
		float fin=cae+2.*salto/11.;
		float altura=t<cae ? origen.y+vy*t-5.5*t*t : suelo+max(0.,salto*rebote-5.5*rebote*rebote);
		float a=min(t,fin)*(6.+r*14.)*(k<0.5?-1.:1.);
		vec3 giro=p*cos(a)+cross(eje,p)*sin(a)+eje*dot(eje,p)*(1.-cos(a));
		// Apoyar la cara en el plano horizontal y frenar al acabar el rebote.
		vec3 plano=vec3(dot(p,lateral),0.,dot(p,cross(lateral,NORMAL)));
		vec3 apoyado=lateral*plano.x+exterior*plano.z;
		posado=smoothstep(cae-0.04,fin,t);
		vec3 rumbo=exterior*(0.62+1.25*r)+lateral*(k-0.5)*0.94;
		vec3 destino=origen+rumbo*(0.88*min(t/cae,1.)+0.12*smoothstep(cae,fin,t));
		destino.y=altura;
		float tam=mix(1.,0.35+0.58*k*k,smoothstep(0.,0.38,t));
		vida=1.-smoothstep(fin+2.8+0.38*r,fin+3.45+0.38*r,t);
		VERTEX=destino+mix(giro,apoyado,posado)*tam;
		reflejo=pow(abs(cos(a+5.*r)),9.)*(1.-posado)+posado*0.12*pow(max(0.,sin(4.*t+20.*k)),6.);
	}
}
void fragment(){
	vec3 pix=aristas/max(fwidth(aristas),vec3(0.0001));
	if((ocultos & 1)!=0) pix.x=100.;
	if((ocultos & 2)!=0) pix.y=100.;
	if((ocultos & 4)!=0) pix.z=100.;
	float d=min(pix.x,min(pix.y,pix.z));
	if(segundos<0.){
		vec3 u=normalize(punto);
		float intensidad=0.;
		for(int i=0;i<total_marcas;i++){
			float edad=max(0.,tiempo-marcas[i].w);
			float radio=(0.38+0.62*desgaste)*(1.-exp(-edad*4.4));
			intensidad=max(intensidad,1.-smoothstep(radio,radio+0.035,distance(u,marcas[i].xyz)));
		}
		float ancho=0.75+0.48*desgaste;
		ALBEDO=mix(tinte*0.08,tinte*2.55+vec3(0.17),1.-smoothstep(0.12,ancho,d));
		ALPHA=intensidad*(1.-smoothstep(ancho,ancho+0.72,d))*apertura;
	}else{
		float canto=1.-smoothstep(0.,0.94,d);
		vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		if(dot(n,VIEW)<0.) n=-n;
		float fresnel=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
		vec2 offset=n.xy*vec2(0.003,-0.005)*(1.-0.5*posado);
		vec3 base=textureLod(fondo,SCREEN_UV+offset,0.).rgb;
		float destello=pow(max(0.,dot(reflect(-VIEW,n),normalize(vec3(-0.46,0.72,0.52)))),32.);
		float luz=reflejo*0.68+destello*0.9+fresnel*0.42;
		vec3 plata=mix(tinte,vec3(1.),0.16);
		vec3 cristal=base*(0.55+0.45*tinte)+tinte*(0.32-0.12*posado);
		ALBEDO=cristal+plata*(canto*(0.63+0.47*UV.x)+luz*1.6)+tinte*canto*0.81;
		ALPHA=vida*min(0.96,0.37-0.10*posado+luz*0.56+canto*0.33);
	}
}

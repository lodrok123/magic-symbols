shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float segundos;
uniform vec3 radios;
uniform vec3 color_chispa : source_color;
varying float intensidad;

void vertex(){
	// La posición inicial sigue el cascarón. El trazo se orienta con la
	// velocidad proyectada para conservar un filo fino desde cualquier cámara.
	float a=INSTANCE_CUSTOM.x;
	float h=INSTANCE_CUSTOM.y;
	float k=INSTANCE_CUSTOM.z;
	float r=INSTANCE_CUSTOM.w;
	vec3 normal=vec3(cos(a)*sqrt(1.-h*h),h,sin(a)*sqrt(1.-h*h));
	float edad=segundos-0.048*r;
	float t=max(0.,edad);
	float vida=0.19+0.29*k;
	float avance=1.-exp(-3.75*t);
	vec3 dir=normalize(normal+vec3(0.,0.26+0.19*r,0.));
	vec3 p=normal*radios*0.88+vec3(0.,0.15*radios.y,0.);
	p+=dir*(0.78+1.53*k)*avance;
	p.y-=1.55*t*t;
	vec3 velocidad=dir*(0.78+1.53*k)*3.75*(1.-avance)-vec3(0.,3.1*t,0.);
	vec4 vista=MODELVIEW_MATRIX*vec4(p,1.);
	vec2 proyectada=(MODELVIEW_MATRIX*vec4(velocidad,0.)).xy;
	vec2 eje=normalize(proyectada+vec2(0.0001));
	float largo=0.038+min(0.38,0.055*length(proyectada))*(0.51+0.65*r);
	float ancho=(0.046+0.072*r*r)*(1.-0.64*smoothstep(0.,vida,t));
	vista.xy+=vec2(eje.y,-eje.x)*VERTEX.x*ancho+eje*VERTEX.y*largo;
	POSITION=PROJECTION_MATRIX*vista;
	intensidad=smoothstep(0.,0.019,edad)*(1.-smoothstep(0.20*vida,vida,t));
}
void fragment(){
	vec2 p=abs(UV*2.-1.);
	float perfil=max(0.,1.-p.y*p.y);
	float linea=1.-smoothstep(0.018,0.25*perfil+0.019,p.x);
	float halo=pow(max(0.,1.-length(p)),2.);
	ALBEDO=color_chispa*(1.6+1.9*linea)+vec3(1.,0.88,0.70)*linea*0.75;
	ALPHA=intensidad*(0.76*linea*perfil+0.49*halo);
}

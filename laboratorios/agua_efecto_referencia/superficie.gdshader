shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D profundidad : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D micro_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D micro_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ondas : filter_linear, repeat_disable;
uniform sampler2D espuma_campo : filter_linear, repeat_disable;
uniform sampler2D datos_agua : filter_linear, repeat_disable;
uniform vec4 zona_ondas = vec4(0.0,0.0,12.0,12.0);
uniform float reloj = 0.0;
uniform vec4 olas[3]; // dirección normalizada, amplitud y longitud
uniform vec3 velocidades = vec3(1.25,1.7,2.1);
uniform float olas_fuerza = 1.0;
uniform float micro_fuerza = 0.18;
uniform float micro_escala = 2.1;
uniform vec3 absorcion = vec3(0.42,0.075,0.035);
uniform vec3 tinte : source_color = vec3(0.025,0.17,0.25);
uniform float turbidez = 0.0;
uniform float rugosidad = 0.055;
uniform float refraccion = 0.018;
uniform float reflejo = 1.0;
uniform float causticas = 0.16;
uniform float espuma_fuerza = 0.55;
uniform float nivel = 0.0;
uniform vec2 mundo_tam = vec2(8.0);
uniform vec4 limites = vec4(0.8,0.8,7.2,7.2);
varying vec3 punto;
varying vec2 grad_ola;
varying float ondulacion;

vec3 ola(vec2 p) {
	vec3 r = vec3(0.0);
	for(int i=0;i<3;i++) {
		float k = 6.28318530718 / olas[i].w;
		float f = k * dot(olas[i].xy,p) - reloj * velocidades[i];
		r += vec3(olas[i].z*sin(f), olas[i].xy * (olas[i].z*k*cos(f)));
	}
	return r * olas_fuerza;
}
vec2 uv_onda(vec2 p) { return (p-zona_ondas.xy)/zona_ondas.zw; }
float altura_onda(vec2 p) {
	vec2 uv=uv_onda(p);
	if(any(lessThan(uv,vec2(0.0)))||any(greaterThan(uv,vec2(1.0)))) return 0.0;
	return clamp(texture(ondas,uv).r,-0.16,0.16);
}
void vertex() {
	vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	vec3 o=ola(wp.xz);
	// La cantidad sigue siendo la de AguaSim3D. Las olas son perturbaciones
	// pequeñas de dibujo que también leen las sondas del laboratorio.
	VERTEX.y=nivel+o.x+altura_onda(wp.xz)*0.45;
	punto=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	grad_ola=o.yz;
	ondulacion=altura_onda(wp.xz);
}
vec3 desde_profundidad(vec2 uv, mat4 proyeccion_inversa, mat4 vista_inversa) {
	float d=texture(profundidad,uv).r;
	vec3 ndc=vec3(uv*2.0-1.0,d);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z=d*2.0-1.0;
	#endif
	vec4 v=proyeccion_inversa*vec4(ndc,1.0);
	v/=v.w;
	return (vista_inversa*vec4(v.xyz,1.0)).xyz;
}
vec2 azar2(vec2 p) {
	return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5453);
}
float luz_caustica(vec2 p) {
	vec2 celda=floor(p),f=fract(p);
	float d1=9.0,d2=9.0;
	for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++) {
		vec2 s=vec2(float(x),float(y));
		vec2 a=azar2(celda+s);
		vec2 centro=s+0.5+0.32*sin(a*6.283+reloj*vec2(0.23,-0.19));
		float d=length(centro-f);
		if(d<d1){d2=d1;d1=d;}else if(d<d2){d2=d;}
	}
	return 1.0-smoothstep(0.015,0.075,d2-d1);
}
void fragment() {
	vec2 uv=uv_onda(punto.xz);
	vec2 px=zona_ondas.zw/vec2(textureSize(ondas,0));
	vec2 g=grad_ola;
	g+=vec2(altura_onda(punto.xz+vec2(px.x,0.0))-altura_onda(punto.xz-vec2(px.x,0.0)),altura_onda(punto.xz+vec2(0.0,px.y))-altura_onda(punto.xz-vec2(0.0,px.y)))/(2.0*px)*0.45;
	vec3 n1=texture(micro_a,punto.xz/micro_escala+reloj*vec2(0.009,0.006)).xyz*2.0-1.0;
	vec3 n2=texture(micro_b,punto.xz/(micro_escala*0.61)+reloj*vec2(-0.007,0.011)+vec2(0.31,0.57)).xyz*2.0-1.0;
	// Componer pendientes, sin añadir manchas claras al albedo. La luz
	// fragmentada sale del material y sus normales, no de pintar estrellas.
	vec2 micro=(n1.xy/max(n1.z,0.25)+n2.xy/max(n2.z,0.25))*micro_fuerza;
	vec3 normal_mundo=normalize(vec3(-g.x+micro.x,1.0,-g.y+micro.y));
	vec3 normal_vista=normalize((VIEW_MATRIX*vec4(normal_mundo,0.0)).xyz);
	NORMAL=normal_vista;
	vec3 geo=desde_profundidad(SCREEN_UV,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX);
	float columna=max(0.0,punto.y-geo.y);
	vec3 vista=normalize(CAMERA_POSITION_WORLD-punto);
	float recorrido=min(columna/max(abs(vista.y),0.18),12.0);
	// La textura fina rompe el reflejo, no convierte cada losa del fondo en
	// una lente. Sólo la perturbación de la lámina desvía la refracción.
	vec2 desvio=(VIEW_MATRIX*vec4(vec3(-g.x,0.0,-g.y),0.0)).xy;
	vec2 uv_r=clamp(SCREEN_UV+desvio*refraccion*clamp(recorrido,0.0,1.0),vec2(0.002),vec2(0.998));
	vec3 geo_r=desde_profundidad(uv_r,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX);
	if(geo_r.y>punto.y+0.03 || distance(CAMERA_POSITION_WORLD,geo_r)<distance(CAMERA_POSITION_WORLD,punto)) uv_r=SCREEN_UV;
	vec3 fondo=textureLod(pantalla,uv_r,turbidez*2.0).rgb;
	if(causticas>0.001 && columna>0.02) {
		float trama=luz_caustica(geo.xz*1.6+normal_mundo.xz*0.5);
		float claridad=smoothstep(0.025,0.18,dot(fondo,vec3(0.2126,0.7152,0.0722)));
		fondo*=1.0+trama*causticas*claridad*exp(-columna*0.6);
	}
	vec3 transmision=exp(-absorcion*recorrido*(1.0+turbidez*3.0));
	vec3 filtrado=fondo*transmision+tinte*(vec3(1.0)-transmision)*(0.65+turbidez);
	float coseno=clamp(dot(vista,normal_mundo),0.0,1.0);
	float fresnel=0.0204+0.9796*pow(1.0-coseno,5.0);
	float borde=min(min(punto.x-limites.x,limites.z-punto.x),min(punto.z-limites.y,limites.w-punto.z));
	float espuma=texture(espuma_campo,punto.xz/mundo_tam).r;
	espuma=max(espuma,(1.0-smoothstep(0.015,0.08,borde))*0.09);
	espuma=clamp(espuma*espuma_fuerza,0.0,0.65);
	ALBEDO=vec3(0.65,0.7,0.69)*espuma;
	EMISSION=mix(filtrado*(1.0-fresnel),vec3(0.64,0.7,0.69),espuma);
	ROUGHNESS=mix(rugosidad,0.8,espuma);
	SPECULAR=0.255*reflejo;
	METALLIC=0.0;
	ALPHA=1.0;
}

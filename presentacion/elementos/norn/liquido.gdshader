shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Adaptación de ElementWater.shader + ElementWaterCore.hlsl, Norn e057f26.
// Ruido/gradientes/profundidad/Fresnel/espuma originales; iluminación PBR Godot.
uniform vec3 somero : source_color = vec3(.35,.85,.88);
uniform vec3 hondo : source_color = vec3(0,.5417775,.8392157);
uniform vec3 borde : source_color = vec3(.72,1,.96);
uniform vec3 espuma : source_color = vec3(.85,1,1);
uniform float alfa_somero = .5;
uniform float alfa_hondo = .65;
uniform float alfa_borde = .15;
uniform float alfa_global = 1.0;
uniform float frecuencia_a = 15.0;
uniform float frecuencia_b = 12.0;
uniform vec2 velocidad_a = vec2(.05,.02);
uniform vec2 velocidad_b = vec2(-.03,.04);
uniform float fuerza_normal = .07;
uniform float escala_mundial = .59;
uniform float nitidez = 2.73;
uniform float distancia_profundidad = 1.5;
uniform float ruido_profundidad = .12;
uniform float potencia_borde = 4.0;
uniform float suavidad = .73;
uniform float distancia_espuma = .25;
uniform float fuerza_espuma = .8;
uniform float alfa_espuma = .2;
uniform sampler2D profundidad : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 mundo;
varying vec3 normal_mundo;
float azar(vec2 p) {p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float ruido(vec2 p,out vec2 gradiente) {
 vec2 c=floor(p),f=fract(p),s=f*f*(3.0-2.0*f),ds=6.0*f*(1.0-f);
 float a=azar(c),b=azar(c+vec2(1,0)),d=azar(c+vec2(0,1)),e=azar(c+vec2(1));
 gradiente=vec2(mix(b-a,e-d,s.y)*ds.x,mix(d-a,e-b,s.x)*ds.y);
 return mix(mix(a,b,s.x),mix(d,e,s.x),s.y);
}
float triplanar(vec3 p,vec3 n,float frecuencia,vec2 desplazamiento,out vec3 gradiente) {
 vec3 pesos=pow(abs(n),vec3(max(nitidez,1.0)));pesos/=max(.00001,pesos.x+pesos.y+pesos.z);
 float escala=max(.0001,escala_mundial)*max(.0001,frecuencia);
 p*=escala;desplazamiento*=escala;
 vec2 gx,gy,gz;
 float x=ruido(p.zy+desplazamiento,gx),y=ruido(p.xz+desplazamiento,gy),z=ruido(p.xy+desplazamiento,gz);
 gradiente=(vec3(0,gx.y,gx.x)*pesos.x+vec3(gy.x,0,gy.y)*pesos.y+vec3(gz.x,gz.y,0)*pesos.z)*escala;
 return dot(vec3(x,y,z),pesos);
}
void vertex(){mundo=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;normal_mundo=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec3 n=normalize(normal_mundo),ga,gb;
 float a=triplanar(mundo,n,frecuencia_a,velocidad_a*TIME,ga);
 float b=triplanar(mundo,n,frecuencia_b,velocidad_b*TIME,gb);
 // El gradiente tangencial evita inventar ondas en la normal geométrica.
 vec3 na=normalize(n-fuerza_normal*(ga-n*dot(ga,n)));
 vec3 nb=normalize(n-fuerza_normal*(gb-n*dot(gb,n)));
 float za=dot(na,n),zb=dot(nb,n);
 n=normalize((na-n*za)+(nb-n*zb)+n*za*zb);
 NORMAL=normalize(mat3(VIEW_MATRIX)*n);
 float d=textureLod(profundidad,SCREEN_UV,0.0).r;
 vec3 ndc=vec3(SCREEN_UV*2.0-1.0,d);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ndc.z=d*2.0-1.0;
#endif
 vec4 fondo=INV_PROJECTION_MATRIX*vec4(ndc,1);
 float espesor=max(-fondo.z/fondo.w+VERTEX.z,0.0);
 float combinado=clamp((a+b)*.5,0.0,1.0);
 float mascara=clamp(espesor/max(.0001,distancia_profundidad)+(combinado-.5)*ruido_profundidad,0.0,1.0);
 float fres=pow(clamp(1.0-dot(NORMAL,VIEW),0.0,1.0),max(.0001,potencia_borde));
 float contacto=1.0-clamp(espesor/max(.0001,distancia_espuma),0.0,1.0);
 float capa=clamp(contacto*smoothstep(.35,.70,combinado)*fuerza_espuma,0.0,1.0);
 ALBEDO=mix(mix(mix(somero,hondo,mascara),borde,fres),espuma,capa);
 METALLIC=0.0;ROUGHNESS=1.0-suavidad;SPECULAR=.5;
 ALPHA=clamp((mix(alfa_somero,alfa_hondo,mascara)+fres*alfa_borde+capa*alfa_espuma)*alfa_global,0.0,1.0);
}

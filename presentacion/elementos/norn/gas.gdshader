shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, blend_mix;
// RealGasVolume.shader: 16 pasos, ruido mundial, extinción y corte por profundidad.
// Adaptación de caja [0,1] a BoxMesh centrado y cámaras ortográficas Godot.
uniform sampler3D densidad : filter_linear, repeat_disable;
uniform sampler2D profundidad : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 vapor : source_color = vec3(.78,.88,.94);
uniform vec3 toxico : source_color = vec3(.34,.75,.12);
uniform float extincion = 1.6;
uniform float movimiento = .08;
uniform float mezcla = 1.0;
uniform float reloj = 0.0;
uniform float visibilidad = 1.0;
uniform float fraccion_toxica = 0.0;
uniform bool dos_especies = false;
uniform bool ortografica = true;
uniform int muestras = 16;
varying vec3 local;
void vertex(){local=VERTEX;}
float azar(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.x+p.y)*p.z);}
float ruido(vec3 p){
 p=p*2.1+vec3(-.48,.36,-.16)*reloj;
 vec3 c=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 float a=mix(azar(c),azar(c+vec3(1,0,0)),f.x),b=mix(azar(c+vec3(0,1,0)),azar(c+vec3(1,1,0)),f.x);
 float d=mix(azar(c+vec3(0,0,1)),azar(c+vec3(1,0,1)),f.x),e=mix(azar(c+vec3(0,1,1)),azar(c+vec3(1,1,1)),f.x);
 return mix(mix(a,b,f.y),mix(d,e,f.y),f.z);
}
void fragment(){
 mat4 inv_modelo=inverse(MODEL_MATRIX);
 vec3 origen=(inv_modelo*vec4(INV_VIEW_MATRIX[3].xyz,1)).xyz;
 vec3 rayo=normalize(local-origen);
 if(ortografica){rayo=normalize((inv_modelo*vec4(-INV_VIEW_MATRIX[2].xyz,0)).xyz);origen=local-rayo*4.0;}
 vec3 seguro=sign(rayo+vec3(.00000001))*max(abs(rayo),vec3(.00001));
 vec3 t0=(vec3(-.5)-origen)/seguro,t1=(vec3(.5)-origen)/seguro;
 vec3 cerca=min(t0,t1),lejos=max(t0,t1);
 float comienzo=max(0.0,max(cerca.x,max(cerca.y,cerca.z))),fin=min(lejos.x,min(lejos.y,lejos.z));
 float paso=max(0.0,fin-comienzo)/float(clamp(muestras,1,32));
 float paso_mundo=length((MODEL_MATRIX*vec4(rayo*paso,0)).xyz);
 vec3 dimensiones=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 float d=textureLod(profundidad,SCREEN_UV,0).r;
 vec3 ndc=vec3(SCREEN_UV*2.0-1.0,d);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ndc.z=d*2.0-1.0;
#endif
 vec4 fondo=INV_PROJECTION_MATRIX*vec4(ndc,1);
 float limite=-fondo.z/fondo.w;
 vec4 suma=vec4(0);
 for(int i=0;i<32;i++){
  if(i>=muestras||fin<=comienzo){break;}
  vec3 p=origen+rayo*(comienzo+(float(i)+.5)*paso);
  vec3 mundo=(MODEL_MATRIX*vec4(p,1)).xyz;
  if(-(VIEW_MATRIX*vec4(mundo,1)).z>limite){break;}
  vec3 uv=p+vec3(.5)+sin(mundo.yzx*3.1+reloj*vec3(.9,-.7,.8))*movimiento/max(dimensiones,vec3(.00001));
  if(any(lessThan(uv,vec3(0)))||any(greaterThan(uv,vec3(1)))){continue;}
  vec4 campo=textureLod(densidad,uv,0);
  vec2 cantidades=dos_especies?mix(campo.rg,campo.ba,mezcla):mix(vec2(1.0-fraccion_toxica,fraccion_toxica)*campo.r,vec2(1.0-fraccion_toxica,fraccion_toxica)*campo.g,mezcla);
  float cantidad=cantidades.x+cantidades.y;
  float variacion=mix(.3,1.25,smoothstep(.18,.85,ruido(mundo)));
  float alfa=(1.0-exp(-extincion*cantidad*paso_mundo*variacion))*visibilidad;
  vec3 color=mix(vapor,toxico,cantidades.y/max(cantidad,.00001));
  suma.rgb+=(1.0-suma.a)*color*alfa;suma.a+=(1.0-suma.a)*alfa;
  if(suma.a>.97){break;}
 }
 // Unity devuelve RGB premultiplicado. blend_mix requiere desmultiplicar una vez.
 ALBEDO=suma.rgb/max(suma.a,.00001);ALPHA=suma.a;
}

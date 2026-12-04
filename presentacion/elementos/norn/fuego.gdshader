shader_type spatial;
render_mode unshaded, blend_mix, depth_prepass_alpha, cull_back;
// FireParcelAppearance.hlsl + ElementFireParcelSurface.shader.
// El ArrayMesh reemplaza el StructuredBuffer; no porta su solver GPU/LOD.
uniform vec3 nucleo = vec3(4,1.2,.05);
uniform vec3 borde = vec3(1.2,.04,.01);
uniform float alfa = 1.0;
varying vec3 mundo;
varying vec3 normal_mundo;
void vertex(){
 mundo=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;normal_mundo=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 float punta=clamp(normal_mundo.y*2.0,0.0,1.0),fase=mundo.x*4.7+mundo.z*3.3;
 mundo.x+=sin(fase+TIME*5.8)*.06*punta;mundo.y+=sin(fase*.73-TIME*5.1)*.09*punta;
 VERTEX=(inverse(MODEL_MATRIX)*vec4(mundo,1)).xyz;
}
void fragment(){
 vec3 n=normalize(mat3(VIEW_MATRIX)*normal_mundo);
 float frente=clamp(dot(n,VIEW),0.0,1.0);
 float centro=frente*frente*frente*(1.0-clamp(normal_mundo.y,0.0,1.0)*.45);
 float onda=sin(mundo.y*5.5-TIME*5.0+sin(mundo.x*3.1+mundo.z*2.7)*.8);
 float calor=clamp(.18+centro*.74+onda*.08,0.0,1.0);
 ALBEDO=mix(borde,nucleo,calor);ALPHA=alfa;
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Equivalente Godot de partícula unlit con atlas y soft particles.
// Textura original enlazada por Norn; shader de partículas Unity no distribuido.
uniform sampler2D imagen : source_color, filter_linear, repeat_disable;
uniform vec2 cuadricula = vec2(3,3);
uniform int fotograma = 0;
uniform vec4 tinte : source_color = vec4(1);
#include "res://presentacion/elementos/contacto.gdshaderinc"
void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz+INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y;
 VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1)).xyz;
}
void fragment(){
 vec2 celda=vec2(mod(float(fotograma),cuadricula.x),floor(float(fotograma)/cuadricula.x));
 vec2 margen=.5/vec2(textureSize(imagen,0));
 vec2 uv=clamp((celda+UV)/cuadricula,celda/cuadricula+margen,(celda+vec2(1))/cuadricula-margen);
 vec4 c=texture(imagen,uv)*tinte;
 ALBEDO=c.rgb;ALPHA=c.a*contacto_suave(SCREEN_UV,VERTEX.z,INV_PROJECTION_MATRIX);
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
#include "res://presentacion/vfx/toy/agua_toy.gdshaderinc"
#include "res://presentacion/elementos/contacto.gdshaderinc"
varying vec3 posicion;
varying vec3 normal_objeto;
// Referencia conceptual Norn: proyección mundial y espuma por contacto,
// conservando la paleta y las texturas aprobadas de Magic Symbols.
uniform float espuma_contacto : hint_range(0.0,1.0) = 0.28;

void vertex() {
	posicion=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	normal_objeto=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	vec3 n=normalize(NORMAL);
	if (!FRONT_FACING) {n=-n;}
	float fres=pow(1.0-clamp(dot(n,VIEW),0.0,1.0),2.1);
	float cau=agua_cau3(posicion*0.7,normalize(normal_objeto),TIME*velocidad);
	vec3 color=agua_tonos(0.26+0.24*cau+0.48*fres,0.40,0.88,0.07);
	float profundidad=contacto_suave(SCREEN_UV,VERTEX.z,INV_PROJECTION_MATRIX);
	float espuma=(1.0-profundidad)*smoothstep(0.2,0.8,cau)*espuma_contacto;
	ALBEDO=mix(agua_borde(agua_cau_color(color,cau,0.30),fres,0.55),tono_c,espuma);
	ALPHA=clamp(0.52+0.38*fres,0.0,0.94)*profundidad;
}

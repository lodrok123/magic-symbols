shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
#include "res://presentacion/vfx/toy/agua_toy.gdshaderinc"
varying vec3 posicion;
varying vec3 normal_objeto;

void vertex() {
	posicion=VERTEX;
	normal_objeto=NORMAL;
}

void fragment() {
	vec3 n=normalize(NORMAL);
	if (!FRONT_FACING) {n=-n;}
	float fres=pow(1.0-clamp(dot(n,VIEW),0.0,1.0),2.1);
	float cau=agua_cau3(posicion*0.7,normalize(normal_objeto),TIME*velocidad);
	vec3 color=agua_tonos(0.26+0.24*cau+0.48*fres,0.40,0.88,0.07);
	ALBEDO=agua_borde(agua_cau_color(color,cau,0.30),fres,0.55);
	ALPHA=clamp(0.52+0.38*fres,0.0,0.94)*agua_prof(SCREEN_UV,VERTEX.z,0.25,INV_PROJECTION_MATRIX);
}

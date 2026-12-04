shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
uniform sampler2D hoja : source_color, filter_linear_mipmap, repeat_disable;
uniform float opacidad = 1.0;
#include "res://presentacion/elementos/contacto.gdshaderinc"
varying vec4 tinte;
varying float fotograma;

void vertex() {
	vec3 escala = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * escala.x, INV_VIEW_MATRIX[1] * escala.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	tinte = COLOR;
	fotograma = floor(fract(INSTANCE_CUSTOM.z) * 24.0);
}

void fragment() {
	vec2 celda = vec2(mod(fotograma, 6.0), floor(fotograma / 6.0));
	// Medio texel dentro de cada fotograma evita filtrar el vecino del atlas.
	vec2 margen=vec2(0.5)/(vec2(textureSize(hoja,0))/vec2(6.0,4.0));
	vec2 uv_local=clamp(UV,margen,vec2(1.0)-margen);
	vec4 c = texture(hoja, (uv_local + celda) / vec2(6.0, 4.0));
	ALBEDO = c.rgb * tinte.rgb;
	ALPHA = c.a * tinte.a * opacidad * contacto_suave(SCREEN_UV, VERTEX.z, INV_PROJECTION_MATRIX);
}

// SOMBRA AL PIE de una pared de altura (8/12/2026, ver docs/CONCEPTO_ALTURAS_2026-12-08.md, 3.3 capa 3).
// Franja sobre el suelo bajo, pegada a la pared, que oscurece por multiplicación: así se lee qué está arriba aunque la pared se vea de canto.
// COLOR.r = distancia relativa a la pared (0 pegado, 1 en el borde de la franja); COLOR.g = desvanecido en los extremos del tramo.
shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color_sombra : source_color = vec3(0.45, 0.47, 0.55);
uniform float fuerza = 0.75;

void fragment() {
	float k = pow(1.0 - clamp(COLOR.r, 0.0, 1.0), 1.6) * COLOR.g * fuerza;
	ALBEDO = mix(vec3(1.0), color_sombra, k);
}

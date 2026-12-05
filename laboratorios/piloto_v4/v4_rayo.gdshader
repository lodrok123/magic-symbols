shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// PILOTO V4 · rayos de sol entre las copas: láminas aditivas a lo largo de la dirección del sol, con vetas que derivan despacio.
// Se funden con lo que tienen detrás (profundidad), al acercarse a la cámara y cuando la lámina se ve de canto.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D profundidad : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 color : source_color = vec3(1.0, 0.78, 0.46);
uniform float fuerza = 0.055;

void fragment() {
	float a_lo_ancho = 1.0 - abs(UV.x * 2.0 - 1.0);
	float a_lo_largo = smoothstep(0.0, 0.30, UV.y) * (1.0 - smoothstep(0.72, 1.0, UV.y));
	float semilla = COLOR.r * 7.0;
	float vetas = texture(ruido, vec2(UV.x * 1.3 + semilla, TIME * 0.008 + semilla * 0.37)).g;
	vetas = smoothstep(0.30, 0.75, vetas) * 0.75 + 0.25;
	float polvo = texture(ruido, vec2(UV.x * 3.0 + semilla, UV.y * 1.5 - TIME * 0.02)).b;
	float z = texture(profundidad, SCREEN_UV).x;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float detras = -v.z / v.w;
	float suave = clamp((detras + VERTEX.z) / 1.6, 0.0, 1.0);
	float cerca = smoothstep(2.0, 6.5, -VERTEX.z);
	float canto = smoothstep(0.05, 0.45, abs(dot(normalize(NORMAL), normalize(VIEW))));
	ALBEDO = color;
	ALPHA = smoothstep(0.0, 0.85, a_lo_ancho) * a_lo_largo * vetas * (0.75 + 0.5 * polvo) * suave * cerca * canto * fuerza * COLOR.g;
}

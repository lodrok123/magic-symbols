// Chorro de la boca de Giamonios (7/12/2026, Pablo: «el agua no parece agua corriendo»). Con el material de superficie del agua aprobada
// (pensado para charcos y pilas) el chorro era un tubo liso que brillaba. Este va como la CORTINA de las cascadas del juego
// (presentacion/agua_capa_3d.gd, CODIGO_CORTINA): hebras de ruido estiradas que bajan deprisa, transparente, espuma al pie; y además,
// por ser un tubo, borde más opaco que el centro (Fresnel) y un temblor que baja por el chorro. Sin luz (unshaded), como la cortina.
// Colores: los del agua aprobada (somero y espuma), no un azul propio.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;   // sin luz, como la cortina: la luz granate de la savia lo teñía de rosa

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 color_agua : source_color = vec3(0.52, 0.84, 0.86);
uniform vec3 color_espuma : source_color = vec3(0.96, 0.99, 1.0);
uniform float largo = 1.5;           // largo del chorro (u): las hebras miden lo mismo en todo él
uniform float velocidad = 2.2;        // vueltas de ruido por segundo hacia abajo
uniform float temblor = 0.012;        // u de ondulación de la superficie

void vertex() {
	float u = UV.y * largo;
	VERTEX += NORMAL * temblor * (sin(u * 13.0 - TIME * 15.0) * 0.6 + sin(u * 29.0 - TIME * 23.0 + UV.x * 6.2832) * 0.4);
}

void fragment() {
	float u = UV.y * largo;
	float n1 = texture(ruido, vec2(UV.x * 1.0, u * 0.35 - TIME * velocidad)).r;
	float n2 = texture(ruido, vec2(UV.x * 2.0 + 0.37, u * 0.22 - TIME * velocidad * 1.45)).r;
	float hebra = smoothstep(0.50, 0.60, n1 * 0.55 + n2 * 0.45);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float pie = smoothstep(0.7, 1.0, UV.y);           // abajo el agua llega aireada
	float boca = smoothstep(0.0, 0.08, UV.y);         // arranca sin corte duro
	vec3 col = mix(color_agua, color_espuma, clamp(hebra * 0.75 + pie * 0.5 + fres * 0.25, 0.0, 1.0));
	col *= 0.78 + 0.22 * fres + 0.25 * hebra;           // sin luz: el relieve del tubo lo da el borde (Fresnel) y las hebras
	ALBEDO = col;
	ALPHA = clamp(0.42 + 0.4 * fres + 0.35 * hebra + 0.25 * pie, 0.0, 0.9) * boca;
}

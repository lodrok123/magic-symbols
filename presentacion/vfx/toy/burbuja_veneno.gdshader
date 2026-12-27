shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never, shadows_disabled;

// BURBUJA / GOTA BRILLANTE de veneno (27/12/2026, lámina del druida, viñeta 3): cuerpo lima algo transparente, canto encendido y un punto de luz arriba. COLOR.a = opacidad.
// Las gotas de agua de la seta (viñeta 5) usan el mismo, con el canto y el punto en azules.
uniform vec3 canto : source_color = vec3(0.75, 0.95, 0.10);
uniform vec3 punto_col : source_color = vec3(0.95, 1.0, 0.75);
uniform float centro = 0.62;       // opacidad en el centro
void fragment() {
	float frente = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 col = mix(canto, COLOR.rgb, smoothstep(0.15, 0.85, frente));
	float punto = smoothstep(0.90, 0.96, dot(normalize(NORMAL), normalize(vec3(-0.35, 0.55, 0.76))));
	ALBEDO = mix(col, punto_col, punto);
	ALPHA = clamp(COLOR.a * max(mix(0.95, centro, frente), punto), 0.0, 1.0);
}

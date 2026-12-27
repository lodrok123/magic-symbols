shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never, shadows_disabled;

// CHORRO DE GAS de la seta (27/12/2026, lámina viñeta 3): cono de canto blando (se apaga donde la superficie se ve de perfil) con vetas que corren hacia la punta. COLOR.a = opacidad a lo largo.
uniform float alfa = 0.3;

void fragment() {
	float frente = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float veta = 0.82 + 0.18 * sin(UV.x * 37.7 + sin(UV.y * 9.0 - TIME * 14.0) * 1.5);
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(alfa * COLOR.a * pow(frente, 0.9) * veta, 0.0, 1.0);
}

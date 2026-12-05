// Aperturas de dosel en unidades de mundo; la misma composición para suelo y piezas.
// Los recursos del agua no incluyen estas funciones.
float v7_claro(vec2 p) {
	float entrada = exp(-1.5 * dot((p - vec2(20.8, 54.0)) / vec2(4.4, 6.5), (p - vec2(20.8, 54.0)) / vec2(4.4, 6.5)));
	float puente = exp(-1.3 * dot((p - vec2(29.3, 36.0)) / vec2(5.2, 5.0), (p - vec2(29.3, 36.0)) / vec2(5.2, 5.0)));
	float altar = exp(-1.2 * dot((p - vec2(34.5, 15.2)) / vec2(4.4, 4.6), (p - vec2(34.5, 15.2)) / vec2(4.4, 4.6)));
	float subida = exp(-1.5 * dot((p - vec2(34.0, 25.0)) / vec2(3.0, 3.2), (p - vec2(34.0, 25.0)) / vec2(3.0, 3.2)));
	return max(max(entrada, puente), max(altar, subida * 0.65));
}
float v7_dosel(vec2 p) {
	// Transición ancha, sin manchas de foco de borde visible.
	return mix(0.57, 1.12, smoothstep(0.02, 0.80, v7_claro(p)));
}
vec3 v7_tinte(vec2 p) {
	return mix(vec3(0.82, 0.91, 1.0), vec3(1.06, 1.01, 0.90), smoothstep(0.08, 0.85, v7_claro(p)));
}

// 12/12/2026 · Revisión de la torre, B4: el haz de luz que sube por el hueco central de la Torre Verde («el ojo de la torre»).
// Cilindro abierto, sin luz propia y sumado al fondo: más claro en el eje, se apaga abajo y arriba, con ondas lentas que suben.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.55, 0.95, 0.75, 1.0);
uniform float intensidad = 0.35;
// Alto del cilindro en su espacio local (de y_min a y_max): el haz nace y se desvanece dentro de esos límites.
uniform float y_min = -0.5;
uniform float y_max = 0.5;
uniform float nace = 0.12;
uniform float muere = 0.45;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float h = clamp((local.y - y_min) / max(y_max - y_min, 0.001), 0.0, 1.0);
	float vida = smoothstep(0.0, nace, h) * (1.0 - smoothstep(1.0 - muere, 1.0, h));
	float eje = pow(abs(dot(NORMAL, VIEW)), 2.0);
	float giro = atan(local.x, local.z);
	float ondas = 0.72 + 0.28 * sin(local.y * 5.0 - TIME * 1.3 + giro * 2.0);
	ALBEDO = color.rgb * intensidad * vida * eje * ondas;
}

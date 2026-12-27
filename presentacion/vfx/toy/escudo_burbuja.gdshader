shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// BURBUJA DEL ESCUDO (27/12/2026, lámina del chamán, viñeta 4 derecha): esfera casi transparente en el centro, canto marcado, brillo de cristal arriba a un lado y vetas suaves.
uniform vec3 color : source_color = vec3(0.20, 0.70, 0.22);
uniform vec3 color_hondo : source_color = vec3(0.015, 0.14, 0.05);
uniform vec3 color_claro : source_color = vec3(0.82, 1.0, 0.82);
uniform float alfa = 1.0;
uniform float destello = 0.0;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(abs(dot(n, v)), 0.0, 1.0);      // (en las caras de atrás la normal ya llega girada)
	float canto = pow(1.0 - ndv, 2.2);
	float filo = smoothstep(0.32, 0.12, ndv);
	vec3 col = mix(color_hondo, color, canto);
	col = mix(col, color_claro, filo * filo * 0.45);
	float al = 0.20 + 0.42 * canto + 0.36 * filo;
	// reflejos de cristal: dos arcos finos pegados al canto (arriba a la izquierda y, más tenue, abajo a la derecha), que se afinan en las puntas
	float aro = smoothstep(0.030, 0.006, abs(length(n.xy) - 0.83));
	float hacia = dot(normalize(n.xy + vec2(0.0001)), normalize(vec2(-0.62, 0.78)));
	float brillo = aro * smoothstep(0.80, 0.99, hacia) * 0.75;
	float brillo2 = aro * smoothstep(0.88, 0.99, -hacia) * 0.35;
	col = mix(col, color_claro, max(brillo, brillo2));
	al += brillo * 0.45 + brillo2 * 0.3;
	if (!FRONT_FACING) {
		al *= 0.45;
		brillo = 0.0;
		col = mix(color_hondo, color, canto);
	}
	col = mix(col, color_claro, destello * 0.8);
	ALBEDO = col;
	ALPHA = clamp(al * alfa + destello * 0.25, 0.0, 1.0);
}

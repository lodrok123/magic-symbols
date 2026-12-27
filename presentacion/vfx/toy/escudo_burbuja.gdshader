shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// BURBUJA DEL ESCUDO (27/12/2026, lámina del chamán, viñeta 4 derecha): contorno fino y limpio, dos brillos pintados suaves y casi nada en el centro, para que se vea al de dentro.
uniform vec3 color : source_color = vec3(0.30, 0.85, 0.28);
uniform vec3 color_hondo : source_color = vec3(0.03, 0.30, 0.22);
uniform vec3 color_claro : source_color = vec3(0.90, 0.99, 0.70);
uniform vec3 color_brillo : source_color = vec3(0.66, 1.0, 0.66);
uniform float alfa = 1.0;
uniform float destello = 0.0;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(abs(dot(n, v)), 0.0, 1.0);
	float velo = pow(1.0 - ndv, 2.6);
	float filo = 1.0 - smoothstep(0.13, 0.30, ndv);
	vec3 col = mix(color_hondo, color, smoothstep(0.15, 0.75, velo));
	col = mix(col, mix(color, color_claro, 0.45), filo);
	float al = 0.03 + 0.40 * velo + 0.42 * filo;
	// brillos pintados: una media luna arriba a la izquierda y otra, pequeña y tenue, abajo a la derecha
	vec2 q = n.xy;
	float largo = smoothstep(0.82, 1.0, dot(normalize(q + vec2(0.0001)), normalize(vec2(-0.62, 0.78))));   // 0 en las puntas, 1 en medio
	float media = (1.0 - smoothstep(0.004 + 0.016 * largo, 0.012 + 0.030 * largo, abs(length(q) - 0.80))) * smoothstep(0.0, 0.25, largo);
	float punto = 1.0 - smoothstep(0.018, 0.045, length(q - vec2(-0.34, 0.62)));
	float corto = smoothstep(0.88, 1.0, dot(normalize(q + vec2(0.0001)), normalize(vec2(0.66, -0.75))));
	float abajo = (1.0 - smoothstep(0.003 + 0.010 * corto, 0.010 + 0.022 * corto, abs(length(q) - 0.83))) * smoothstep(0.0, 0.3, corto);
	float brillo = max(media * 0.75, max(punto * 0.45, abajo * 0.45));
	if (!FRONT_FACING) {
		al *= 0.30;
		brillo = 0.0;
		col = color_hondo;
	}
	col = mix(col, color_brillo, brillo);
	al += brillo * 0.28;
	col = mix(col, color_claro, destello * 0.8);
	ALBEDO = col * 1.1;
	ALPHA = clamp(al * alfa + destello * 0.22, 0.0, 1.0);
}

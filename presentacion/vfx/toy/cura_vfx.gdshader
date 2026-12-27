shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// CURA (27/12/2026, lámina del chamán, viñeta 4): forma 0 = cruz «+» con borde claro y halo · forma 1 = raya de luz vertical. Color y opacidad por instancia (COLOR).
uniform int forma = 0;
uniform vec3 color_claro : source_color = vec3(0.56, 1.0, 0.36);
varying vec4 tinte;

void vertex() {
	tinte = COLOR;
	vec3 esc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * esc.x, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * esc.y, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * esc.z, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float al;
	vec3 col = tinte.rgb;
	if (forma == 0) {
		vec2 q = abs(p);
		float d = min(max(q.x - 0.21, q.y - 0.70), max(q.x - 0.70, q.y - 0.21));
		float cuerpo = smoothstep(0.02, -0.02, d);
		float halo = pow(clamp(1.0 - d / 0.30, 0.0, 1.0), 2.0) * 0.45;
		col = mix(col, color_claro, smoothstep(0.0, -0.10, d) * 0.65);
		al = max(cuerpo, halo);
	} else {
		al = smoothstep(1.0, 0.0, abs(p.x)) * smoothstep(1.0, 0.35, abs(p.y)) * smoothstep(-1.0, 0.6, p.y);
		col = mix(col, color_claro, smoothstep(0.45, 0.0, abs(p.x)) * 0.6);
	}
	if (al * tinte.a <= 0.01) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(al * tinte.a, 0.0, 1.0);
}

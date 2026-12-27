shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// HOJA DE CARTEL (27/12/2026, lámina del chamán, viñeta 4 derecha): hoja apuntada con nervio central y nervios laterales, una mitad más clara que la otra y el canto algo más oscuro.
// El quad mide 1x1: el pecíolo abajo, la punta arriba. Color y opacidad por instancia (COLOR).
varying vec4 tinte;

void vertex() {
	tinte = COLOR;
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float v = 1.0 - UV.y;                 // 0 pecíolo, 1 punta
	float t = clamp((v - 0.08) / 0.92, 0.0, 1.0);
	float curva = 0.14 * sin(t * 3.14159);                   // la hoja va un poco curvada
	float ancho = pow(sin(3.14159 * pow(t, 0.78)), 0.95) * 0.86;
	float d = abs(x - curva) - ancho;
	float hoja = smoothstep(0.03, -0.03, d) * step(0.08, v);
	float rabo = smoothstep(0.09, 0.05, abs(x)) * step(v, 0.14);
	float al = max(hoja, rabo);
	if (al * tinte.a <= 0.02) {
		discard;
	}
	float lado = x - curva;
	vec3 col = tinte.rgb * (lado < 0.0 ? 1.12 : 0.72);
	float nervio = smoothstep(0.075, 0.02, abs(lado)) * step(t, 0.92);
	float venas = smoothstep(0.16, 0.04, abs(fract((t - abs(lado) * 0.38) * 5.0) - 0.5) * 2.0) * step(0.08, abs(lado)) * smoothstep(0.0, -0.18, d);
	col = mix(col, tinte.rgb * 1.55, max(nervio, venas * 0.45));
	col = mix(col, tinte.rgb * 0.50, smoothstep(-0.14, -0.01, d) * 0.8);
	ALBEDO = col;
	ALPHA = clamp(al * tinte.a, 0.0, 1.0);
}

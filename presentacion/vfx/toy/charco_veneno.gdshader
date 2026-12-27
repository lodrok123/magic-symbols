shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// COSAS DE SUELO de la seta, el impacto y el aviso (27/12/2026). Quad tumbado. modo: 0 charco de líquido (borde irregular, canto claro y brillos) · 1 resplandor blando ·
// 2 charco de agua con ondas · 3 tres anillos concéntricos con resplandor (el aviso de la lámina del druida, viñeta 2).
uniform int modo = 0;
uniform vec3 color : source_color = vec3(0.45, 0.80, 0.27);
uniform vec3 color_claro : source_color = vec3(0.86, 1.0, 0.68);
uniform vec3 color_borde : source_color = vec3(0.62, 0.92, 0.34);
uniform float alfa = 1.0;
uniform float abre = 1.0;        // radio abierto, 0..1 del quad
uniform float semilla = 0.0;
uniform float tiempo = 0.0;
uniform float relleno = 1.0;     // modo 3: progreso del aviso 0..1
uniform float dureza = 1.4;      // modo 1: cuanto mayor, antes se apaga el resplandor hacia el borde

float h2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + semilla) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec3 col = color;
	float al = 0.0;
	if (modo == 0) {
		float borde = abre * (0.74 + 0.10 * sin(5.0 * a + semilla) + 0.07 * sin(11.0 * a + semilla * 2.7) + 0.14 * (ruido(vec2(a * 3.5, semilla)) - 0.5));
		float dentro = smoothstep(borde, borde - 0.03, r);
		// goterones sueltos alrededor
		vec2 q = p * 6.0 / max(abre, 0.05);
		vec2 cel = floor(q);
		float got = step(0.80, h2(cel)) * smoothstep(0.30, 0.18, length(fract(q) - 0.5)) * step(borde, r) * step(r, borde + 0.24 * abre);
		float canto = smoothstep(borde - 0.14 * abre, borde - 0.03, r) * dentro;
		float brillo = smoothstep(0.70, 0.78, ruido(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 4.0 + vec2(tiempo * 0.3, semilla * 0.31))) * dentro;
		col = mix(color, color_borde, canto);
		col = mix(col, color_claro, brillo * 0.45);
		// gotas de luz sueltas y anillos de salpicadura: que se lea líquido
		vec2 q2 = p * 9.0;
		float chispa = step(0.86, h2(floor(q2) + 31.0)) * smoothstep(0.22, 0.10, length(fract(q2) - 0.5)) * dentro;
		col = mix(col, vec3(0.95, 1.0, 0.75), chispa);
		col = mix(col, color * 0.55, smoothstep(0.06, 0.0, abs(r - borde * 0.45 - 0.03 * sin(7.0 * a))) * dentro * 0.7);
		col = mix(col, color_claro, smoothstep(borde - 0.10, borde - 0.075, r) * smoothstep(borde - 0.05, borde - 0.07, r) * dentro * 0.55);
		col = mix(col, color * 0.40, smoothstep(borde - 0.050, borde - 0.028, r) * dentro);      // canto oscuro: volumen de líquido espeso
		al = max(dentro * 0.92, got);
		col = mix(col, color_borde, got);
	} else if (modo == 1) {
		al = pow(max(1.0 - r / max(abre, 0.01), 0.0), dureza);
		col = mix(color, color_claro, smoothstep(0.55, 0.1, r));
	} else if (modo == 2) {
		float borde = abre * (0.80 + 0.07 * sin(4.0 * a + semilla) + 0.05 * sin(9.0 * a + semilla * 3.1));
		float dentro = smoothstep(borde, borde - 0.04, r);
		// suelo mojado: oscuro y con brillo, con dos ondas finas y tenues
		float onda = 0.0;
		for (int i = 0; i < 2; i++) {
			float f = fract(tiempo * 0.6 + float(i) * 0.5);
			float rr = mix(0.30, 0.90, f) * abre;
			onda = max(onda, smoothstep(0.014, 0.0, abs(r - rr)) * (1.0 - f) * 0.35);
		}
		// brillos del mojado: trozos de arco cortos pegados a la orilla, que se afinan en las puntas (no manchas ni rayas rectas)
		float brillo = 0.0;
		vec3 trazo[3] = {vec3(2.45, 0.66, 0.42), vec3(-0.75, 0.70, 0.30), vec3(0.95, 0.56, 0.22)};   // ángulo, radio, medio arco
		for (int i = 0; i < 3; i++) {
			float da = abs(mod(a - trazo[i].x + PI, TAU) - PI) / trazo[i].z;
			float g = 0.022 * max(1.0 - da * da, 0.0);
			brillo = max(brillo, smoothstep(g, g * 0.3, abs(r - trazo[i].y * abre)) * step(da, 1.0) * dentro);
		}
		col = mix(color, color_borde, smoothstep(borde - 0.14, borde - 0.02, r));
		col = mix(col, color_claro, max(onda, brillo * 0.55));
		al = max(dentro * 0.66, onda);
	} else {
		float lin = 0.0;
		float halo = 0.0;
		float rad[3] = {0.93, 0.66, 0.38};
		for (int i = 0; i < 3; i++) {
			float d = abs(r - rad[i] * abre);
			float g = step(0.10, abs(fract((a + tiempo * (i == 1 ? -0.5 : 0.35) + float(i)) * 3.0 / TAU) - 0.5));
			lin = max(lin, smoothstep(0.030, 0.012, d) * g);
			halo = max(halo, smoothstep(0.13, 0.0, d));
		}
		float centro = smoothstep(0.07, 0.04, r);
		float disco = smoothstep(relleno, relleno - 0.06, r) * 0.16;
		col = mix(color, color_claro, max(lin, centro));
		al = clamp(max(max(lin, centro) + halo * 0.35, disco), 0.0, 1.0);
	}
	if (al * alfa <= (modo == 1 ? 0.0015 : 0.01)) {      // el resplandor no puede tener un canto: 0,01 en lineal ya se ve sobre suelo oscuro
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(al * alfa, 0.0, 1.0);
}

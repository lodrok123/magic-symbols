shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_always, shadows_disabled;

// LÍQUIDO DE VENENO (corona, gotas y charco modelados; 27/12/2026): tres tonos blandos, brillo mojado y canto encendido. Color de vértice: R = altura (charco: del centro 0 al borde 1),
// G = oclusión, B = azar. `es_charco` = 1 para la mancha tumbada; `seco` (0..1) se lo come desde fuera al desaparecer.
uniform vec3 luz : source_color;
uniform vec3 medio : source_color;
uniform vec3 sombra : source_color;
uniform vec3 hondo : source_color;
uniform vec3 claro : source_color;
uniform float alfa = 1.0;
uniform float seco = 0.0;
uniform float es_charco = 0.0;
uniform float viscoso = 0.0;      // 1 = el brote: lima más oscuro y espeso

varying vec3 pw;
varying vec3 nw;
varying vec3 pm;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	pm = VERTEX;
	pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (seco > 0.0 && ruido(pm.xz * 7.0) * 0.55 + COLOR.r * 0.6 > 1.15 - seco * 1.2) {
		discard;
	}
	vec3 n = normalize(nw);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 l = normalize(vec3(-0.45, 0.72, 0.52));
	// Líquido con fondo: oliva hondo donde es grueso (centro), lima en los cantos finos, y un brillo estrecho pintado.
	float esp = pow(max(dot(n, normalize(l + v)), 0.0), es_charco > 0.5 ? 140.0 : 60.0);
	vec3 col;
	float a_extra = 1.0;
	if (es_charco > 0.5) {
		// Charco oscuro y brillante: interior oliva hondo translúcido (se adivina la piedra), borde lima de GROSOR VARIABLE (en tramos casi desaparece)
		// y reflejos anchos que se lean desde la cámara del juego.
		float remolino = ruido(pm.xz * 3.1 + vec2(TIME * 0.18, 0.0));
		float r = COLOR.r;
		col = mix(mix(hondo, medio, 0.24), medio * 0.34, smoothstep(0.30, 0.90, r + 0.35 * (remolino - 0.5)));
		vec2 rumbo = normalize(pm.xz + vec2(0.0001));
		float gordo = smoothstep(0.34, 0.68, ruido(rumbo * 2.6 + vec2(3.7, 1.3)));
		float ancho = mix(0.004, 0.078, gordo * gordo);
		float canto = smoothstep(1.0 - ancho - 0.025, 1.0 - ancho + 0.012, r) * mix(0.35, 1.0, smoothstep(0.02, 0.35, gordo));
		col = mix(col, mix(medio, luz, 0.58), canto);
		col = mix(col, claro, canto * clamp(dot(rumbo, vec2(-0.6, -0.8)), 0.0, 1.0) * 0.45);
		vec2 p = pm.xz;
		float brillo = 0.0;
		vec2 d1 = p - vec2(-0.12, -0.05);
		brillo += smoothstep(0.034, 0.016, abs(length(d1) - 0.52)) * smoothstep(0.80, 0.97, dot(normalize(d1), vec2(-0.75, -0.66)));
		vec2 d2 = p - vec2(0.06, -0.02);
		brillo += smoothstep(0.027, 0.012, abs(length(d2) - 0.62)) * smoothstep(0.90, 0.99, dot(normalize(d2), vec2(0.55, 0.83)));
		brillo += smoothstep(0.055, 0.030, length((p - vec2(0.50, -0.20)) * vec2(1.0, 1.9)));
		brillo += smoothstep(0.034, 0.016, length((p - vec2(-0.56, 0.36)) * vec2(1.0, 1.6)));
		brillo = clamp(brillo, 0.0, 1.0);
		col = mix(col, claro, brillo * 0.65);
		a_extra = mix(0.74, 0.97, max(canto, brillo));	} else {
		float frente = clamp(dot(n, v), 0.0, 1.0);
		float k = (dot(n, l) * 0.5 + 0.5) * 0.7 + COLOR.r * 0.3;
		col = mix(mix(hondo, medio, 0.6), medio, smoothstep(0.20, 0.55, k));
		col = mix(col, luz * mix(1.0, 0.78, viscoso), pow(1.0 - frente, 1.4) * 0.95);
		col = mix(col, luz * mix(1.0, 0.78, viscoso), smoothstep(0.72, 0.95, k) * 0.6);
		col *= mix(0.55, 1.0, COLOR.g);
		col = mix(col, claro, smoothstep(0.35, 0.65, esp));
		a_extra = mix(0.90, 1.0, max(1.0 - frente, smoothstep(0.35, 0.65, esp)));
	}
	ALBEDO = col;
	ALPHA = clamp(alfa * a_extra, 0.0, 1.0);
}

shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// BOCANADA DE HUMO (27/12/2026): un cartel achatado, con el núcleo denso y el borde comido por ruido animado, con la cara de arriba clara y la de abajo en sombra hacia el morado (lámina del druida, viñeta 3). El color y la opacidad,
// por instancia (COLOR). Sin contorno duro.
uniform vec3 color_sombra : source_color = vec3(0.19, 0.36, 0.18);
uniform vec3 color_luz : source_color = vec3(0.86, 1.0, 0.68);
uniform float blandura = 0.28;
uniform float bultitos = 1.0;      // cuánto ondea el contorno
varying vec4 tinte;
varying float fase;

#include "res://presentacion/vfx/toy/nucleo_toy.gdshaderinc"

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
	tinte = COLOR;
	fase = fract(float(INSTANCE_ID) * 0.618) * 40.0;
	vec3 esc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = nucleo_billboard(vec3(esc.x, esc.x * 0.70, esc.x), VIEW_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	vec2 g = p * 2.3 + vec2(fase, fase * 0.37 + TIME * 0.7);
	float humo = ruido(g) * 0.55 + ruido(g * 2.13 + 5.0) * 0.30 + ruido(g * 4.31 + 11.0) * 0.15;
	float r = length(p);
	// núcleo denso y borde deshilachado; el último 1 - smoothstep impide que se vea el canto del cartel
	float forma = (1.0 - smoothstep(0.20, 1.0, r + (humo - 0.5) * bultitos * 1.3)) * (1.0 - smoothstep(0.80, 1.0, r));
	float al = clamp(forma * tinte.a * min(0.72 + 0.50 * humo, 1.0), 0.0, 1.0);      // nunca más que tinte.a: el tope de opacidad se calcula con él
	if (al <= 0.008) {
		discard;
	}
	float arriba = clamp(-p.y * 0.62 - p.x * 0.10 + 0.50 + (humo - 0.5) * 0.35, 0.0, 1.0);
	vec3 col = mix(color_sombra, tinte.rgb, smoothstep(0.0, 0.62, arriba));
	col = mix(col, color_luz, smoothstep(0.50, 1.0, arriba) * 0.70);
	ALBEDO = col;
	ALPHA = al;
}

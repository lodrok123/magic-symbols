shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_always, shadows_disabled;

// PIEZAS PINTADAS DE VENENO (vaina, espina, llama y jirones; 27/12/2026). El color va en el vértice (sRGB; A = oclusión); aquí se le da la luz de tres tonos, la emisión
// y, en los jirones (`erosion` > 0, UV.x = a lo largo), se rasgan por ruido que corre. `ondea` mueve la llama con la altura (UV.y).
uniform vec3 luz : source_color;
uniform vec3 medio : source_color;
uniform vec3 sombra : source_color;
uniform vec3 hondo : source_color;
uniform vec3 claro : source_color;
uniform float emision = 0.25;    // cuánto brilla solo (energía)
uniform float erosion = 0.0;
uniform float ondea = 0.0;
uniform float alfa = 1.0;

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
	if (ondea > 0.0) {
		float k = max(VERTEX.y - 0.2, 0.0);
		VERTEX.x += ondea * k * (0.11 * sin(TIME * 9.0 - VERTEX.y * 3.6) + 0.05 * sin(TIME * 15.0 - VERTEX.y * 7.0 + VERTEX.x * 4.0));
		VERTEX.y += ondea * k * 0.07 * sin(TIME * 11.0 + VERTEX.x * 5.0);
	}
	nw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (erosion > 0.0) {
		float r = ruido(vec2(UV.x * 11.0 - TIME * 7.0, UV.y * 4.0));
		if (r + (1.0 - UV.x) * 0.85 < 0.30 + erosion * 0.75) {
			discard;
		}
	}
	vec3 n = normalize(nw);
	if (!FRONT_FACING) {
		n = -n;
	}
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec3 l = normalize(vec3(-0.40, 0.78, 0.48));
	float d = dot(n, l);
	vec3 col = mix(mix(base, sombra, 0.55) * 0.75, base, smoothstep(-0.45, 0.20, d));
	col = mix(col, mix(base * 1.35, claro, 0.18), smoothstep(0.55, 0.88, d));
	col *= mix(0.62, 1.0, COLOR.a);
	col += base * emision;
	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ALPHA = alfa;
}

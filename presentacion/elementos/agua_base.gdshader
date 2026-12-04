
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://presentacion/elementos/agua_declaraciones.gdshaderinc"
void vertex() {
	ivec2 s = textureSize(datos_a, 0);
	Troc t;
	// Los vértices de trocito caen en el centro de su texel (fract = 0,5); los de centro de cuadrito, en la esquina entre cuatro (fract ≈ 0 o ≈ 1).
	bool centro = abs(fract(UV.x * float(s.x)) - 0.5) > 0.25;
	vec2 pend_y;           // 24/10: pendiente de la altura (dy/dx, dy/dz) en este vértice por diferencias centradas: la normal suave del fragmento (`v_grad`)
	if (centro) {
		ivec2 p0 = ivec2(floor(UV * vec2(s) - 0.5));
		Troc c00 = troc(p0);
		Troc c10 = troc(p0 + ivec2(1, 0));
		Troc c01 = troc(p0 + ivec2(0, 1));
		Troc c11 = troc(p0 + ivec2(1, 1));
		t = combina_centro(c00, c10, c01, c11);
		pend_y = vec2((c10.y + c11.y) - (c00.y + c01.y), (c01.y + c11.y) - (c00.y + c10.y)) / (2.0 * lado_trocito);
	} else {
		ivec2 p1 = ivec2(floor(UV * vec2(s)));
		t = troc(p1);
		pend_y = vec2(troc(p1 + ivec2(1, 0)).y - troc(p1 - ivec2(1, 0)).y, troc(p1 + ivec2(0, 1)).y - troc(p1 - ivec2(0, 1)).y) / (2.0 * lado_trocito);
	}
	v_grad = pend_y;
	// 20/10 (b): vaivén tenue de la orilla. Dos senos de periodos distintos (3,7 s y 2,3 s) desfasados por posición, para que la orilla no respire
	// entera a la vez. Amplitud total ≤ `orilla_mov`. Es un movimiento de la superficie, no de la simulación: no cambia profundidad ni corriente.
	vec2 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float oleaje = 0.55 * sin(TIME * 1.698 + dot(wp, vec2(1.3, 0.9))) + 0.45 * sin(TIME * 2.732 + dot(wp, vec2(-0.7, 1.6)));
	oleaje *= t.orilla * (hielo_activo > 0.5 ? 1.0 - t.hielo : 1.0);        // el hielo no se mece
	VERTEX.y = t.y + orilla_mov * oleaje;
	v_oleaje = oleaje;
	v_caida = t.caida;
	v_prof = t.prof;
	v_pend = t.pend;
	v_corr = t.corr;
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
#include "res://presentacion/elementos/agua_fragmento.gdshaderinc"

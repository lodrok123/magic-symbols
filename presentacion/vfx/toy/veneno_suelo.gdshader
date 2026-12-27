shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// COSAS MODELADAS DE SUELO (27/12/2026). modo 0: la mancha de la nube (color de vértice: R = veta, G = filo del borde, B = grumo, A = opacidad; el centro casi transparente).
// modo 1: los trazos de los anillos del aviso (R = corazón del trazo 1 / canto 0).
uniform vec3 luz : source_color;
uniform vec3 medio : source_color;
uniform vec3 sombra : source_color;
uniform vec3 hondo : source_color;
uniform vec3 claro : source_color;
uniform int modo = 0;
uniform float alfa = 1.0;
uniform float tiempo = 0.0;
uniform float quema = 0.0;      // la nube que arde se aclara y se vuelve parda

void fragment() {
	vec3 col;
	float al;
	if (modo == 0) {
		float onda = 0.5 + 0.5 * sin(COLOR.b * 9.0 - tiempo * 2.0 + COLOR.r * 4.0);
		col = mix(medio * 0.55, hondo, COLOR.b * 0.75);
		col = mix(col, medio, smoothstep(0.55, 0.9, COLOR.b) * 0.6);
		col = mix(col, mix(medio, luz, 0.55 + 0.45 * onda), smoothstep(0.15, 0.75, COLOR.r));     // vetas
		col = mix(col, luz, smoothstep(0.35, 0.9, COLOR.g));                                        // el borde dice dónde acaba
		col = mix(col, vec3(0.40, 0.26, 0.05), quema * 0.7);
		al = COLOR.a;
	} else {
		col = mix(medio, mix(luz, claro, smoothstep(0.6, 1.0, COLOR.r)), smoothstep(0.0, 0.55, COLOR.r));
		al = smoothstep(0.0, 0.25, COLOR.r + 0.12);
	}
	ALBEDO = col;
	ALPHA = clamp(al * alfa, 0.0, 1.0);
}

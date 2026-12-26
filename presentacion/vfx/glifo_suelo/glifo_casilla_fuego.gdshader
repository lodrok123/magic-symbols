shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix, fog_disabled;

// LECHO DE ASCUAS DE LA CASILLA (versión D, fuego). Las brasas del muro del juego (presentacion/vfx/toy/muro_ascuas.gdshader: las mismas
// piedras y grietas) proyectadas sobre el suelo, con la silueta blanda de una casilla y sin contorno dibujado. El centro queda liso: es el
// pie de la columna que nazca de la casilla.
#include "res://presentacion/vfx/glifo_suelo/glifo_comun.gdshaderinc"

vec2 semilla_v(vec2 v) {
	return fract(sin(vec2(dot(v, vec2(17.3, 84.6)), dot(v, vec2(93.7, 32.1)))) * 4375.3);
}

void fragment() {
	bool activa = disparo >= 0.0;
	vec2 q;
	float peso = punto(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX, CAMERA_POSITION_WORLD, PROJECTION_MATRIX[3][3] > 0.5, 0.66, q);
	if (peso <= 0.001) {
		discard;
	}
	float t = TIME + semilla * 9.0;
	// Silueta de casilla: cuadrado de esquinas blandas, mordido por ruido.
	vec2 a = abs(q) / 0.535;
	float forma = pow(pow(a.x, 4.0) + pow(a.y, 4.0), 0.25);
	forma += (ruido(q * 9.0 + semilla * 7.0) - 0.5) * 0.20 + (ruido(q * 23.0 + 3.0) - 0.5) * 0.09;
	forma /= mix(0.55, 1.0, smoothstep(0.0, 1.0, nace));

	vec2 p = q * lado;
	vec2 g = p * vec2(5.6, 6.6) + (vec2(ruido(p * 6.0 + 1.7), ruido(p * 6.0 + 9.2)) - 0.5) * 1.5 + 0.055 * sin(p.xy * 81.0) + semilla * 17.0;
	vec2 celda = floor(g);
	vec2 f = fract(g);
	vec2 dist = vec2(6.0);
	float roca = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 b = vec2(float(i), float(j));
			vec2 s = semilla_v(celda + b);
			vec2 delta = b + 0.15 + 0.7 * s - f;
			float k = dot(delta, delta);
			if (k < dist.x) { dist = vec2(k, dist.x); roca = s.x; }
			else { dist.y = min(dist.y, k); }
		}
	}
	float grieta = exp(-11.0 * (dist.y - dist.x));
	float pulso = 0.58 + 0.25 * sin(4.0 * t + 6.0 * p.x + roca * 6.0) + 0.13 * sin(7.0 * t + 9.0 * p.y);
	float foco = 0.5 + 0.5 * sin(5.0 * p.x - 2.7 * t + 2.2 * sin(7.0 * p.y + 1.6 * t));
	float centro = 1.0 - smoothstep(0.45, 1.0, forma);
	float brasero = smoothstep(0.34, 0.72, ruido(p * 2.6 + semilla * 13.0 + vec2(0.0, -t * 0.25)));   // manchas vivas y manchas apagadas
	float cuerpo = 1.0 - smoothstep(0.88, 1.06, forma);

	vec4 c = vec4(0.0);
	c = encima(c, vec3(0.020, 0.006, 0.003), 0.55 * (1.0 - smoothstep(0.92, 1.16, forma)));      // tizne que lo recorta
	c = encima(c, vec3(0.050, 0.010, 0.003) * (0.5 + roca), 0.95 * cuerpo);                       // piedras oscuras
	c = encima(c, vec3(0.34, 0.022, 0.003), cuerpo * centro * brasero * (0.25 + 0.45 * foco));             // calor que corre
	float viva = clamp(grieta * (0.55 + 0.75 * foco) * pulso * 1.6, 0.0, 1.0);
	c = encima(c, mix(vec3(0.55, 0.045, 0.004), vec3(1.00, 0.20, 0.006), smoothstep(0.35, 0.9, viva)), cuerpo * viva * (0.55 + 0.45 * centro) * (0.12 + 0.88 * brasero));
	float chispas = smoothstep(0.90, 1.0, roca) * brasero * (1.0 - smoothstep(0.10, 0.24, dist.x));
	c = encima(c, vec3(0.85, 0.12, 0.005), cuerpo * chispas * (0.35 + 0.65 * foco));
	if (activa) {
		// Un frente irregular que corre del centro a la orilla, roto en lenguas: nada de losa naranja plana.
		float av = clamp(disparo / 0.7, 0.0, 1.0);
		float lengua = smoothstep(0.34, 0.72, ruido(p * 5.0 + vec2(semilla * 9.0, -disparo * 3.0)));
		float banda = exp(-pow((forma - mix(0.15, 1.05, av)) * 4.0, 2.0));
		c.rgb = mix(c.rgb, mix(vec3(0.62, 0.050, 0.004), vec3(1.0, 0.21, 0.008), lengua), sin(PI * av) * cuerpo * (banda * (0.20 + 0.55 * lengua) + 0.30 * viva));
	}
	if (c.a <= 0.002) {
		discard;
	}
	float fuera = activa ? vida : smoothstep(0.0, 0.45, vida);       // al caducar las ascuas son lo último
	ALBEDO = c.rgb;
	ALPHA = c.a * peso * fuera * smoothstep(0.0, 0.45, nace);
}

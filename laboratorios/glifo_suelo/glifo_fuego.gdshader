shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix, fog_disabled;

// FUEGO. Rojos y naranjas de la rampa de FuegoToy, recorrida solo hasta `TOPE`: nunca amarillo ni blanco. Lo que no es brasa es carbón o tierra tostada.
#include "res://presentacion/vfx/glifo_suelo/glifo_comun.gdshaderinc"

uniform sampler2D rampa : source_color, filter_linear, repeat_disable;

const float TOPE = 0.50;
// En lineal (ALBEDO): muy oscuros en pantalla.
const vec3 CARBON = vec3(0.012, 0.004, 0.003);
const vec3 TIERRA = vec3(0.050, 0.021, 0.011);
const vec3 SOMBRA = vec3(0.022, 0.009, 0.005);

vec3 brasa(float k) {
	return texture(rampa, vec2(clamp(k, 0.0, 1.0) * TOPE, 0.5)).rgb;
}

// Borde entre celdas de Voronoi (0 en la grieta).
float grieta(vec2 p) {
	vec2 c = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(azar(c + g + semilla), azar(c + g + 17.3 + semilla));
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

float tramo(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float k = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * k);
}

void fragment() {
	bool activa = disparo >= 0.0;
	float golpe = activa ? 1.0 - (1.0 - min(disparo * 3.0, 1.0)) * (1.0 - min(disparo * 3.0, 1.0)) : 0.0;
	float limite = !activa ? 0.56 : (version == 2 ? 0.80 : 0.64);
	vec2 q;
	float peso = punto(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX, CAMERA_POSITION_WORLD, PROJECTION_MATRIX[3][3] > 0.5, limite, q);
	if (peso <= 0.001) {
		discard;
	}
	float entra = smoothstep(0.0, 1.0, nace);
	vec2 p = q / (mix(0.6, 1.0, entra) * (1.0 + (version == 0 ? 0.20 : (version == 1 ? 0.10 : 0.05)) * golpe));
	float borde_vivo = (ruido(p * 17.0 + semilla * 9.0) - 0.5) * 0.016;
	float sd = runa(p) + borde_vivo;
	float respira = 0.5 + 0.5 * sin(TIME * 2.3 + semilla * 6.28 + p.y * 5.0);
	vec4 c = vec4(0.0);

	if (version == 0) {
		// RUNA VIVA: sombra tostada que la recorta, costra de carbón y brasa dentro de los trazos.
		c = encima(c, SOMBRA, 0.82 * (1.0 - smoothstep(0.030, 0.150, sd + (ruido(p * 9.0) - 0.5) * 0.07)));
		// Al dispararse, un resplandor rojo alrededor de los trazos.
		c = encima(c, brasa(0.22), golpe * 0.85 * (1.0 - smoothstep(0.02, 0.15, sd)));
		float gordo = sd - 0.022 + (ruido(p * 24.0 + 5.0) - 0.5) * 0.020;
		c = encima(c, CARBON, relleno(gordo - 0.016, 0.006));
		float dentro = smoothstep(0.006, -0.022, gordo);
		float manchas = smoothstep(0.30, 0.72, ruido(p * 10.0 + vec2(0.0, TIME * 0.45) + semilla * 3.0));
		float calor = dentro * (0.10 + 0.92 * manchas) * (0.76 + 0.24 * respira) + 0.10 * dentro;
		// Carbón en los cantos y en las costras; rojo y naranja vivos por dentro.
		vec3 materia = mix(CARBON, brasa(calor), smoothstep(0.04, 0.42, calor));
		c = encima(c, mix(materia, brasa(1.0), golpe), relleno(gordo, 0.005));
	} else if (version == 1) {
		// SUELO ABIERTO: casilla de tierra tostada con su contorno cerrado, grietas gruesas que salen de la runa y la runa como la más ancha y brillante.
		vec2 a = abs(p) / 0.485;
		float forma = pow(pow(a.x, 3.4) + pow(a.y, 3.4), 1.0 / 3.4) + (ruido(p * 6.5 + semilla * 5.0) - 0.5) * 0.15 + (ruido(p * 17.0 + 9.0) - 0.5) * 0.05;
		c = encima(c, mix(SOMBRA, TIERRA, smoothstep(0.25, 0.9, forma) * (0.6 + 0.4 * ruido(p * 7.0))), 0.90 * (1.0 - smoothstep(0.99, 1.03, forma)));
		// Contorno propio y cerrado: labio de carbón y, por dentro, un rescoldo rojo apagado que se aviva a trozos.
		c = encima(c, CARBON, smoothstep(0.80, 0.87, forma) * (1.0 - smoothstep(1.0, 1.05, forma)));
		float rescoldo = smoothstep(0.30, 0.75, ruido(p * 9.0 + vec2(TIME * 0.2, 0.0) + 21.0));
		c = encima(c, brasa(0.02 + 0.22 * rescoldo + 0.6 * golpe), smoothstep(0.845, 0.885, forma) * (1.0 - smoothstep(0.915, 0.955, forma)) * clamp(0.22 + 0.78 * rescoldo + golpe, 0.0, 1.0));
		// Cuatro grietas gruesas, quebradas, de la runa al contorno.
		vec2 w = p + (vec2(ruido(p * 8.0 + 3.0), ruido(p * 8.0 + 11.0)) - 0.5) * 0.055;
		float g = tramo(w, vec2(0.10, -0.17), vec2(0.27, -0.23));
		g = min(g, tramo(w, vec2(0.27, -0.23), vec2(0.39, -0.39)));
		g = min(g, tramo(w, vec2(0.11, 0.18), vec2(0.30, 0.22)));
		g = min(g, tramo(w, vec2(0.30, 0.22), vec2(0.38, 0.39)));
		g = min(g, tramo(w, vec2(-0.13, -0.01), vec2(-0.29, -0.09)));
		g = min(g, tramo(w, vec2(-0.29, -0.09), vec2(-0.43, -0.02)));
		g = min(g, tramo(w, vec2(-0.13, 0.24), vec2(-0.37, 0.37)));
		float fuera = smoothstep(0.02, 0.11, sd);
		float punta = 1.0 - smoothstep(0.35, 0.95, forma);
		float ancho = 0.008 + 0.017 * punta;
		c = encima(c, CARBON, (1.0 - smoothstep(ancho + 0.012, ancho + 0.022, g)) * (1.0 - smoothstep(0.84, 0.9, forma)));
		c = encima(c, brasa(0.06 + 0.42 * punta + 0.08 * respira + 0.5 * golpe), (1.0 - smoothstep(ancho - 0.004, ancho + 0.004, g)) * fuera * (1.0 - smoothstep(0.84, 0.9, forma)));
		c = encima(c, brasa(0.22), golpe * 0.85 * (1.0 - smoothstep(0.02, 0.15, sd)));
		// La runa: cerco negro y brasa viva.
		float gordo = sd - 0.022;
		c = encima(c, CARBON, relleno(gordo - 0.040, 0.008));
		float vetas = ruido(p * 13.0 + vec2(0.0, TIME * 0.4));
		c = encima(c, brasa(0.34 + 0.62 * smoothstep(0.008, -0.026, gordo) * smoothstep(0.20, 0.70, vetas) + 0.10 * respira + 0.5 * golpe), relleno(gordo, 0.005));
	} else {
		// ONDA: runa nítida y rellena sobre un disco oscuro, aro fino y una onda de brasa cada 2,2 s.
		float r = length(p);
		c = encima(c, SOMBRA, 0.74 * (1.0 - smoothstep(0.36, 0.475, r)));
		float aro = abs(r - 0.463) - 0.011;
		c = encima(c, CARBON, relleno(aro - 0.014, 0.005) * 0.9);
		c = encima(c, brasa(0.34 + 0.14 * respira + 0.6 * golpe), relleno(aro, 0.004));
		float f = fract(TIME / 2.2 + semilla);
		float frente = mix(0.06, 0.47, smoothstep(0.0, 0.62, f));
		float fuerza = (1.0 - smoothstep(0.40, 0.66, f)) * (activa ? 0.0 : 1.0);
		float cola = smoothstep(frente - 0.12, frente - 0.008, r) * (1.0 - smoothstep(frente - 0.008, frente + 0.008, r));
		c = encima(c, brasa(0.12 + 0.75 * cola * cola), cola * fuerza * 0.95);
		float gordo = sd - 0.016;
		c = encima(c, CARBON, relleno(gordo - 0.030, 0.006));
		c = encima(c, brasa(0.52 + 0.40 * smoothstep(0.0, -0.022, gordo) + 0.08 * respira + 0.3 * golpe), relleno(gordo, 0.004));
		if (activa) {
			float gran = mix(0.08, 0.80, 1.0 - pow(1.0 - clamp(disparo * 1.6, 0.0, 1.0), 2.0));
			float rq = length(q);
			float ola = smoothstep(gran - 0.17, gran - 0.012, rq) * (1.0 - smoothstep(gran - 0.012, gran + 0.012, rq));
			c = encima(c, brasa(0.2 + 0.8 * ola), ola);
		}
	}
	if (c.a <= 0.002) {
		discard;
	}
	ALBEDO = c.rgb;
	ALPHA = c.a * peso * vida * smoothstep(0.0, 0.45, nace);
}

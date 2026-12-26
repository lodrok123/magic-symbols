shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix, fog_disabled;

// AGUA. Solo la paleta del agua del mundo (AguaPaleta: los uniforms llegan de ahí), sin emisión: se apaga con la luz que hay debajo.
#include "res://presentacion/vfx/glifo_suelo/glifo_comun.gdshaderinc"

uniform vec3 tono_a : source_color = vec3(0.12, 0.46, 0.50);
uniform vec3 tono_b : source_color = vec3(0.34, 0.74, 0.72);
uniform vec3 tono_c : source_color = vec3(0.96, 0.99, 1.0);
uniform vec3 color_causticas : source_color = vec3(0.66, 0.95, 0.92);
uniform vec3 color_lecho : source_color = vec3(0.07, 0.34, 0.38);

// Red de luz: dos ruidos que se cruzan.
float causticas(vec2 p, float t) {
	float a = ruido(p + vec2(t * 0.35, t * 0.2));
	float b = ruido(p * 1.27 - vec2(t * 0.28, -t * 0.31) + 7.3);
	return 1.0 - smoothstep(0.015, 0.085, abs(a - b));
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
	float t = TIME;
	float entra = smoothstep(0.0, 1.0, nace);
	vec2 p = q / (mix(0.6, 1.0, entra) * (1.0 + (version == 0 ? 0.20 : (version == 1 ? 0.10 : 0.05)) * golpe));
	vec2 onda = vec2(ruido(p * 7.0 + vec2(t * 0.5, 0.0)), ruido(p * 7.0 + vec2(5.0, -t * 0.45))) - 0.5;
	float sd = runa(p) + (ruido(p * 13.0 + vec2(0.0, -t * 0.8)) - 0.5) * 0.012;
	vec4 c = vec4(0.0);
	float brilla = 0.0;    // cuánto de este píxel es espuma o luz (se atenúa menos con la sombra)

	if (version == 0) {
		// RUNA VIVA: surcos con agua que corre y filo de espuma, sobre el suelo mojado que los recorta.
		c = encima(c, color_lecho * 0.30, 0.78 * (1.0 - smoothstep(0.03, 0.13, sd + (ruido(p * 9.0) - 0.5) * 0.06)));
		c = encima(c, tono_b, golpe * 0.85 * (1.0 - smoothstep(0.02, 0.15, sd)));
		float gordo = sd - 0.026;
		c = encima(c, color_lecho * 0.45, relleno(gordo - 0.022, 0.006));
		float corre = ruido(vec2(p.x * 22.0, p.y * 9.0 - t * 2.4) + semilla);
		vec3 agua = mix(tono_a, tono_b, smoothstep(0.30, 0.62, corre));
		agua = mix(agua, color_causticas, smoothstep(0.66, 0.80, corre));
		agua = mix(agua, color_causticas, golpe);
		c = encima(c, agua, relleno(gordo, 0.005));
		float filo = 1.0 - smoothstep(0.005, 0.014, abs(gordo + 0.008));
		float rota = smoothstep(0.30, 0.55, ruido(p * 15.0 + vec2(t * 0.3, -t * 1.3)));
		c = encima(c, tono_c, filo * (0.45 + 0.55 * rota));
		brilla = filo;
	} else if (version == 1) {
		// SUELO ABIERTO: charco hundido de una casilla, hondo en el centro, espuma fina en un contorno cerrado y la runa clara bajo la superficie.
		vec2 a = abs(p) / 0.485;
		float forma = pow(pow(a.x, 3.4) + pow(a.y, 3.4), 1.0 / 3.4) + (ruido(p * 5.5 + semilla * 5.0 + vec2(t * 0.15, 0.0)) - 0.5) * 0.15;
		float hondo = 1.0 - smoothstep(0.30, 0.92, forma);
		vec3 fondo = mix(tono_b, tono_a, smoothstep(0.08, 0.45, hondo));
		fondo = mix(fondo, color_lecho * 0.55, smoothstep(0.55, 0.95, hondo));
		// Pared del hueco: sombra en el borde del fondo, que lo hunde.
		fondo = mix(fondo, color_lecho * 0.6, smoothstep(0.10, 0.0, p.y + 0.36) * 0.75);
		fondo = mix(fondo, color_lecho, 0.22);     // discreto en reposo
		c = encima(c, color_lecho * 0.30, 0.75 * (1.0 - smoothstep(1.02, 1.10, forma)));
		c = encima(c, fondo, 0.92 * (1.0 - smoothstep(0.97, 1.0, forma)));
		float cau = causticas(p * 7.0 + onda * 0.5, t);
		c = encima(c, color_causticas, cau * 0.20 * (1.0 - smoothstep(0.8, 0.95, forma)) * smoothstep(0.03, 0.09, sd));
		vec2 pr = p + onda * 0.018;
		float sr = runa(pr) - 0.018;
		c = encima(c, color_lecho * 0.35, relleno(runa(pr - vec2(0.022, 0.030)) - 0.030, 0.012) * 0.85);
		c = encima(c, tono_b, golpe * 0.8 * (1.0 - smoothstep(0.02, 0.15, sd)));
		vec3 clara = mix(color_causticas, tono_c, 0.35 + 0.5 * golpe + 0.25 * causticas(p * 9.0 - onda, t));
		c = encima(c, clara, relleno(sr, 0.006));
		float grosor = 0.045 * smoothstep(0.35, 0.8, ruido(p * 11.0 + vec2(t * 0.35, -t * 0.2)));
		float espuma = smoothstep(0.962 - grosor, 0.978 - grosor, forma) * (1.0 - smoothstep(0.992, 1.008, forma));
		c = encima(c, mix(color_causticas, tono_c, 0.6), espuma * (0.60 + 0.30 * ruido(p * 24.0 + t * 0.7)));
		brilla = max(espuma, relleno(sr, 0.006));
	} else {
		// ONDA: runa rellena sobre un disco de agua honda, aro fino de espuma y un anillo que recorre la casilla cada 2,2 s.
		float r = length(p);
		c = encima(c, color_lecho * 0.55, 0.78 * (1.0 - smoothstep(0.40, 0.475, r)));
		float aro = abs(r - 0.463) - 0.010;
		c = encima(c, color_lecho * 0.4, relleno(aro - 0.015, 0.005) * 0.9);
		c = encima(c, mix(color_causticas, tono_c, 0.4 + 0.6 * golpe), relleno(aro, 0.004));
		float f = fract(t / 2.2 + semilla);
		float frente = mix(0.06, 0.47, smoothstep(0.0, 0.62, f));
		float fuerza = (1.0 - smoothstep(0.40, 0.66, f)) * (activa ? 0.0 : 1.0);
		float cola = smoothstep(frente - 0.11, frente - 0.02, r) * (1.0 - smoothstep(frente, frente + 0.008, r));
		float cresta = 1.0 - smoothstep(0.006, 0.016, abs(r - frente + 0.010));
		c = encima(c, tono_b, cola * fuerza * 0.85);
		c = encima(c, tono_c, cresta * fuerza);
		float gordo = sd - 0.016;
		c = encima(c, color_lecho * 0.35, relleno(gordo - 0.030, 0.006));
		c = encima(c, tono_c, relleno(gordo, 0.004));
		c = encima(c, mix(tono_b, color_causticas, 0.4 + 0.6 * golpe), relleno(gordo + 0.012, 0.004));
		brilla = max(cresta * fuerza, relleno(gordo, 0.004));
		if (activa) {
			float gran = mix(0.08, 0.80, 1.0 - pow(1.0 - clamp(disparo * 1.6, 0.0, 1.0), 2.0));
			float rq = length(q);
			float ola = smoothstep(gran - 0.16, gran - 0.03, rq) * (1.0 - smoothstep(gran, gran + 0.012, rq));
			c = encima(c, tono_b, ola * 0.9);
			c = encima(c, tono_c, 1.0 - smoothstep(0.010, 0.026, abs(rq - gran + 0.016)));
		}
	}
	if (c.a <= 0.002) {
		discard;
	}
	float luz = luz_debajo(SCREEN_UV);
	ALBEDO = c.rgb * mix(luz, min(luz + 0.18, 1.05), brilla);
	ALPHA = c.a * peso * vida * smoothstep(0.0, 0.45, nace);
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

// CASILLA MOJADA (versión D, agua). El charco de la flecha de agua ya aprobado (frente de lóbulos, islotes sueltos, retirada en islotes, tres
// tonos y cáusticas, sin borde blanco) con la silueta blanda de una casilla. Es una LÁMINA de verdad a ~9 cm del suelo, con prueba de
// profundidad: la hierba y las piedras la atraviesan y asoman con su color (nada se tiñe de turquesa; lo sumergido se ve a través, mojado),
// y donde algo la corta lleva un filo de luz. Paleta y texturas: AguaMallas.material(). El centro queda liso: es el pie de la columna.
#include "res://presentacion/vfx/glifo_suelo/glifo_comun.gdshaderinc"

uniform sampler2D tex_red : filter_linear_mipmap, repeat_enable;
uniform sampler2D flujo : filter_linear_mipmap, repeat_enable;
uniform vec3 tono_a : source_color = vec3(0.12, 0.46, 0.50);
uniform vec3 tono_b : source_color = vec3(0.34, 0.74, 0.72);
uniform vec3 tono_c : source_color = vec3(0.96, 0.99, 1.0);
uniform vec3 color_causticas : source_color = vec3(0.66, 0.95, 0.92);
uniform vec3 color_lecho : source_color = vec3(0.07, 0.34, 0.38);

// La red de `agua_cau` (agua_toy.gdshaderinc).
float red(vec2 uv, float t) {
	vec2 f = (textureLod(flujo, uv * 0.35 + vec2(t * 0.03, -t * 0.022), 1.0).rg - 0.5) * 0.24;
	float a = textureLod(tex_red, uv + f + vec2(t * 0.05, t * 0.032), 1.0).r;
	float b = textureLod(tex_red, uv * 1.37 - f + vec2(-t * 0.038, t * 0.052) + 0.41, 1.0).r;
	return smoothstep(0.10, 0.5, sqrt(a * b));
}

varying vec2 suelo;       // metros desde el centro, en la trampa (-z hacia el fondo)
varying vec3 en_mundo;

void vertex() {
	suelo = VERTEX.xz;
	en_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	bool activa = disparo >= 0.0;
	vec2 q = suelo / lado;
	float t = TIME + semilla * 11.0;
	float recoge = activa ? 1.0 - pow(1.0 - clamp(disparo * 1.9, 0.0, 1.0), 2.0) : 0.0;
	float ang = atan(q.y, q.x);
	vec2 a = abs(q) / 0.52;
	float forma = pow(pow(a.x, 3.6) + pow(a.y, 3.6), 1.0 / 3.6);
	float rn1 = textureLod(flujo, q * 1.1 + semilla, 0.0).r;
	float rn2 = textureLod(flujo, q * 2.6 + vec2(0.37, 0.61) + semilla, 0.0).r;
	float borde = 0.95 + 0.050 * sin(ang * 5.0 + 1.0 + semilla * 6.0) + 0.030 * sin(ang * 9.0 + semilla * 3.0) + (rn1 - 0.5) * 0.30 + (rn2 - 0.5) * 0.08;
	// Frente de lóbulos al plantarse.
	float ritmo = 1.0 + 0.9 * (0.5 + 0.5 * sin(ang * 4.0 + 2.0 + 1.3 * sin(ang * 2.0)));
	float ex = pow(clamp(nace, 0.0, 1.0), ritmo);
	float frente = borde * ex * (1.0 - 0.80 * recoge);
	float mascara = 1.0 - smoothstep(frente - 0.045, frente, forma);
	// Retirada en islotes (al caducar; al dispararse manda la recogida).
	float retiro = activa ? 0.0 : 1.0 - vida;
	float gr = forma / max(borde, 0.001);
	float ruido_i = rn1 * 0.65 + rn2 * 0.35;
	float campo = 1.15 - gr * 0.95 + (ruido_i - 0.5) * (0.5 + 2.4 * smoothstep(0.0, 0.6, retiro));
	float umbral = retiro * 1.35 - 0.12;
	mascara *= smoothstep(umbral - 0.05, umbral + 0.05, campo);
	// Islotes sueltos delante del borde.
	float suelto = smoothstep(0.64, 0.70, rn2) * smoothstep(0.90, 0.98, gr) * (1.0 - smoothstep(1.12, 1.22, gr))
		* smoothstep(0.30, 0.75, nace) * (1.0 - smoothstep(0.05, 0.45, retiro)) * (1.0 - recoge);
	mascara = max(mascara, suelto * 0.9);

	vec2 p = q * lado;                                   // metros
	float cau = red(p * 0.95 + semilla * 3.0, t);
	// Ondas suaves de vez en cuando: dos gotas con su propio ritmo, cada vez en otro sitio (alrededor del centro, nunca en él).
	float onda = 0.0;
	for (int i = 0; i < 2; i++) {
		float ciclo = 2.3 + float(i) * 0.8;
		float n = floor(t / ciclo + float(i) * 0.5);
		float edad = fract(t / ciclo + float(i) * 0.5) * ciclo;
		float giro = azar(vec2(n, float(i))) * TAU;
		vec2 c = vec2(cos(giro), sin(giro)) * (0.45 + 0.20 * azar(vec2(float(i) + 7.0, n)));
		float r = length(p - c);
		float frente_o = edad * 0.42;
		onda += (1.0 - smoothstep(0.012, 0.040, abs(r - frente_o))) * (1.0 - smoothstep(0.35, 1.0, edad)) * smoothstep(0.02, 0.10, edad);
		onda += 0.6 * (1.0 - smoothstep(0.012, 0.035, abs(r - frente_o + 0.13))) * (1.0 - smoothstep(0.25, 0.85, edad)) * smoothstep(0.30, 0.45, edad);
	}
	onda = clamp(onda, 0.0, 1.0) * (activa ? 0.0 : 1.0);

	// Tres tonos como el agua del mundo: hondo y somero en bandas.
	float charca = smoothstep(0.30, 0.70, textureLod(flujo, p * 0.33 + semilla * 5.0 + vec2(t * 0.008, 0.0), 2.0).r);   // zonas lisas y zonas con red
	// Reflejo del cielo en franjas que corren: es lo que dice «superficie» entre las matas.
	float franja = smoothstep(0.57, 0.80, ruido(p * vec2(1.7, 6.5) + vec2(t * 0.35, t * 0.22) + semilla * 4.0)) * smoothstep(0.30, 0.62, ruido(p * 1.9 - vec2(t * 0.14, 0.0)));
	float v = 0.20 + 0.30 * cau * charca + 0.45 * onda + (rn1 - 0.5) * 0.40 + 0.34 * franja;
	float k = clamp((v - 0.22) / 0.48, 0.0, 1.0) * 3.0;
	k = (floor(k) + smoothstep(0.40, 0.60, fract(k))) / 3.0;
	vec3 col = mix(tono_a, tono_b, k);
	col = mix(col, color_causticas, clamp(smoothstep(0.60, 0.98, cau) * 0.38 * charca + onda * 0.70, 0.0, 1.0));
	col = mix(color_lecho, col, 0.74);
	float dentro = 1.0 - smoothstep(0.0, 0.16, forma - frente + 0.16);    // 0 en la orilla → 1 hacia dentro
	col = mix(col * 0.62, col, dentro);                                   // orilla mojada, más oscura: nada de filo blanco
	col = mix(col, color_causticas, franja * 0.45 * dentro);
	float alfa = mix(0.54, 0.68, dentro) + 0.07 * cau * charca + 0.28 * onda + 0.14 * franja;
	// Destellos cortos: puntos de luz que se encienden y se apagan.
	vec2 cg = floor(p * 7.0);
	float fase = azar(cg + 3.1);
	float enciende = step(0.86, azar(cg)) * pow(max(0.0, sin(t * (1.1 + fase) + fase * 6.28)), 24.0);
	vec2 dg = fract(p * 7.0) - 0.5;
	float destello = enciende * (1.0 - smoothstep(0.08, 0.20, length(dg * vec2(1.0, 2.2)))) * dentro * (1.0 - retiro)
		* smoothstep(0.40, 0.60, length(p));

	vec4 c = vec4(0.0);
	c = encima(c, color_lecho * 0.30, 0.34 * (1.0 - smoothstep(frente - 0.02, frente + 0.09, forma)) * (1.0 - retiro) * (1.0 - recoge) * step(0.001, ex));   // tierra húmeda
	c = encima(c, col, alfa * mascara);
	c = encima(c, mix(color_causticas, tono_c, 0.6), destello * mascara);
	// Donde algo corta la lámina (una mata, una piedra): lo que se ve justo bajo la superficie lleva un filo de luz que respira.
	float prof_d = texture(prof, SCREEN_UV).r;
	vec4 vista = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, prof_d, 1.0);
	float bajo = (INV_VIEW_MATRIX * vec4(vista.xyz / vista.w, 1.0)).y - en_mundo.y;
	float corta = smoothstep(-0.050 - 0.008 * sin(t * 2.6 + p.x * 9.0 + p.y * 7.0), -0.016, bajo) * (1.0 - smoothstep(0.0, 0.012, bajo));
	c = encima(c, mix(color_causticas, tono_c, 0.45), corta * (0.45 + 0.30 * ruido(p * 14.0 + vec2(t * 0.9, 0.0))) * mascara);
	float brilla = max(destello, corta * 0.5);
	if (activa) {
		// Un anillo de gota, redondo y roto (no el contorno de la casilla: se leería como un marco).
		float gran = mix(0.08, 0.60, 1.0 - pow(1.0 - clamp(disparo * 1.5, 0.0, 1.0), 2.0));
		float rq = length(q) + (ruido(q * 9.0 + semilla * 3.0) - 0.5) * 0.07;
		float ola = smoothstep(gran - 0.15, gran - 0.02, rq) * (1.0 - smoothstep(gran, gran + 0.015, rq));
		c = encima(c, tono_b, ola * 0.75);
		float rota = smoothstep(0.30, 0.62, ruido(q * 13.0 + vec2(7.0, semilla)));
		float cresta = 1.0 - smoothstep(0.006, 0.024, abs(rq - gran + 0.012));
		c = encima(c, mix(color_causticas, tono_c, 0.3), cresta * (0.30 + 0.65 * rota));
		brilla = max(brilla, cresta * rota);
	}
	if (c.a <= 0.002) {
		discard;
	}
	float luz = luz_debajo(SCREEN_UV);
	ALBEDO = c.rgb * mix(luz, min(luz + 0.20, 1.05), brilla);
	ALPHA = c.a * (activa ? vida : smoothstep(0.0, 0.25, vida)) * smoothstep(0.0, 0.3, nace);
}

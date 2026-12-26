// FUEGO POR TEXTURAS, ronda 3 de la prueba 3 de VFX (método del tutorial de Le Lu «GODOT - Tutorial Fuego (shader) VFX»). Cuerpo común de las variantes:
// fuego_lelu (cilindros, mezcla), fuego_lelu_add (aditivo), fuego_lelu_atras / fuego_lelu_delante (la esfera de la barrera, dos pasadas).
// Pasos: (1) malla abierta con V = 0 abajo y 1 arriba y U alrededor; (2) la textura de lenguas sube con el tiempo y gira un poco en U; (3) un segundo ruido
// con otra velocidad y escala, sumado; (4) se resta un gradiente vertical que erosiona hacia arriba; (5) ALPHA = smoothstep(umbral, umbral + blandura, f);
// (6) color por una rampa 1D indexada por f; (7) los vértices se desplazan con un ruido que sube, más cuanto más arriba; (8) fundido arriba.
// Texturas: pack gratuito de Le Lu (assets/vfx/lelu_noise/, uso libre sin acreditar según su readme.txt).

group_uniforms mandos;
uniform float altura : hint_range(0.3, 3.0) = 1.0;            // estira la malla hacia arriba
uniform float ancho : hint_range(0.3, 2.0) = 1.0;
uniform float blandura : hint_range(0.05, 1.0) = 0.22;        // anchura del smoothstep del borde (0,22: lenguas con punta, ni duro ni borroso)
uniform float ondulacion : hint_range(0.0, 1.5) = 0.6;        // desplazamiento de vértices y deformación del ruido
uniform float velocidad : hint_range(0.1, 4.0) = 1.0;
uniform float brillo : hint_range(0.3, 3.0) = 1.0;
uniform float tono : hint_range(0.0, 1.0) = 0.0;              // 0 fuego, 1 azul
uniform float transparencia : hint_range(0.2, 1.0) = 0.95;
uniform float chisporroteo : hint_range(0.0, 1.0) = 0.6;      // ruido fino y rápido que rompe las puntas + titileo
group_uniforms;

group_uniforms texturas;
uniform sampler2D lenguas : hint_default_white, filter_linear, repeat_enable;
uniform sampler2D ruido_a : hint_default_white, filter_linear, repeat_enable;
uniform sampler2D ruido_v : hint_default_white, filter_linear, repeat_enable;
uniform sampler2D ruido_fino : hint_default_white, filter_linear, repeat_enable;
uniform sampler2D rampa : source_color, filter_linear, repeat_disable;
uniform sampler2D rampa_azul : source_color, filter_linear, repeat_disable;
group_uniforms;

group_uniforms forma;
uniform vec2 repeticion = vec2(2.0, 1.0);        // veces que se repite la textura de lenguas (alrededor, en altura)
uniform float giro : hint_range(-1.0, 1.0) = 0.04;
uniform vec2 rep_ruido = vec2(3.0, 1.5);
uniform float vel_ruido = 0.55;
uniform float peso_ruido : hint_range(0.0, 1.5) = 0.5;
uniform float pot_grad = 1.3;                    // potencia del gradiente vertical (1 - V)
uniform float fuerza_grad = 1.1;
uniform float desfase = 0.3;                     // se suma a f para que la base no se erosione
uniform float umbral : hint_range(0.0, 1.0) = 0.3;
uniform float escala_rampa = 1.0;
uniform float contraste = 1.1;                   // pow de la rampa: baja el amarillo, sube el salto núcleo-cuerpo
uniform float calor_extra = 0.0;                 // sube la rampa (el cilindro de dentro es más caliente)
uniform float amplitud_vert = 0.16;
uniform float semilla = 0.0;
uniform float v_base : hint_range(0.0, 0.9) = 0.0;   // V a la que empieza el fuego (la esfera de la barrera: donde toca el suelo)
uniform float resplandor_borde : hint_range(0.0, 1.0) = 0.0;
uniform float vida : hint_range(0.0, 1.0) = 1.0;
uniform float vert_polo : hint_range(0.0, 1.0) = 0.0;     // 1 = el desplazamiento de vértices se apaga en la punta (silueta redonda en el polo)
uniform float base_irreg : hint_range(0.0, 0.5) = 0.0;   // > 0 (V): la base deja de ser un borde uniforme: el contacto con el suelo sube a alturas distintas según el ruido (lenguas de distinta altura y grosor)
uniform float vaiven = 0.0;                      // > 0 (m): TODA la malla se ladea a la vez con una onda que sube (el pilar de una lengua); no depende de `semilla`: las capas van juntas
// INICIO Y FINAL (17/11, Pablo: «quiero un inicio y un final en los hechizos»; primero el pilar). Los dos neutros por defecto: nada más cambia.
uniform float brote : hint_range(0.0, 1.0) = 1.0;    // 0 → 1 al nacer: primero SUBE un chorro fino (alto) y luego ENGORDA (ancho)
uniform float suelta : hint_range(0.0, 1.0) = 0.0;   // 0 → 1 al morir: un corte roído sube desde la base (la raíz se estrecha y se suelta; lo de arriba se va el último)
uniform float apaga : hint_range(0.0, 1.0) = 0.0;    // 0 → 1 al morir: el color se va del fuego al pardo oscuro del humo (caliente → frío → humo)
// MURO, inicio y final (17/11): con `semilargo` > 0 la altura depende de la distancia al centro a lo largo de X (0 centro, 1 extremos): `cierre` 0 → 1 lo SUBE como una cremallera
// del centro a los extremos; `retira` 0 → 1 lo BAJA de los extremos al centro. Neutros por defecto.
uniform bool llamas_muro = false;
uniform float alto_ascuas = 0.0;
uniform float aviso_muro = 0.0;
uniform float semilargo = 0.0;
uniform float cierre = 1.0;
uniform float retira : hint_range(0.0, 1.0) = 0.0;
uniform float fade_base : hint_range(0.0, 0.5) = 0.0;     // fundido de la base (V de 0 a este valor) para que no se vea el pellizco de la UV en el polo
group_uniforms;

// SUAVIZADO (revisión de Pablo, 2/11/2026): «las láminas se notan muy 2D» y «se ve el corte recto con el suelo». Ambos APAGADOS por defecto (0), así que las escenas validadas se ven igual;
// FuegoToy los enciende en sus propios materiales.
group_uniforms suavizado;
uniform float fade_canto : hint_range(0.0, 1.0) = 0.0;        // > 0: la lámina se desvanece cuando se ve de canto (|normal · vista| por debajo de este valor)
uniform float suave_prof : hint_range(0.0, 3.0) = 0.0;        // > 0: fundido contra la geometría opaca de detrás (partículas blandas), en metros
uniform sampler2D tex_prof : hint_depth_texture, repeat_disable, filter_nearest;
group_uniforms;

float brote_alto() { return smoothstep(0.0, 0.65, brote); }
float brote_ancho() { return mix(0.2, 1.0, smoothstep(0.4, 1.0, brote)); }

float suavizado(vec2 suv, vec3 vert, vec3 nrm, vec3 vista, mat4 inv_proj) {
	float s = 1.0;
	if (fade_canto > 0.0) {
		s *= smoothstep(0.0, fade_canto, abs(dot(normalize(nrm), normalize(vista))));
	}
	if (suave_prof > 0.0) {
		float d = texture(tex_prof, suv).r;
		if (d > 0.00001) {
			vec4 w = inv_proj * vec4(suv * 2.0 - 1.0, d, 1.0);
			s *= clamp((-w.z / w.w + vert.z) / suave_prof, 0.0, 1.0);
		}
	}
	return s;
}

#ifndef VBB
varying float v_alto_l;
varying float v_ascua;
void vertex() {
	vec2 uvn = vec2(UV.x * 3.0 + semilla * 1.7, (1.0 - UV.y) * 1.5 + TIME * velocidad * 0.5);
	float n = textureLod(ruido_v, uvn, 0.0).r;
	float sube = smoothstep(0.0, 0.8, UV.y) * (1.0 - vert_polo * smoothstep(0.8, 1.0, UV.y));
	VERTEX += NORMAL * (n - 0.5) * 2.0 * amplitud_vert * ondulacion * sube;
	if (vaiven > 0.0) {
		vec2 q = vec2(0.13, UV.y * 0.55 - TIME * 0.45);
		vec2 lado = vec2(textureLod(ruido_v, q, 0.0).r, textureLod(ruido_v, q + vec2(0.51, 0.27), 0.0).r) - 0.5;
		VERTEX.xz += lado * 2.0 * vaiven * smoothstep(0.05, 0.9, UV.y);
	}
	float raiz_suelta = (1.0 - smoothstep(0.0, 0.3, UV.y - suelta)) * min(suelta * 6.0, 1.0);
	v_alto_l = 1.0;
	v_ascua = 0.0;
	if (semilargo > 0.0) {
		float dl = abs(VERTEX.x) / semilargo;
		v_alto_l = smoothstep(0.0, 0.35, cierre * 1.35 - dl) * (1.0 - smoothstep(0.0, 0.35, dl - (1.0 - retira * 1.35)));
	}
	// La misma banda interior pasa de focos bajos a llama plena al llegar el frente.
	if (aviso_muro > 0.0 && alto_ascuas > 0.0) {
		float x = abs(VERTEX.x) / max(0.01, semilargo);
		float prende = smoothstep(0.03, 0.31, aviso_muro - 0.54 * x);
		float fase = VERTEX.x * 10.4 + 1.15 * sin(VERTEX.x * 4.5 + TIME * 6.0) + 0.55 * UV.y * sin(TIME * 13.0 + VERTEX.x * 6.0);
		float foco = smoothstep(-0.65, 0.78, sin(fase) + 0.42 * sin(1.7 * fase - TIME * 12.0));
		float brasa = prende * (0.18 + 0.82 * foco) * (0.46 + 0.54 * aviso_muro);
		v_ascua = prende * (1.0 - smoothstep(0.01, 0.40, v_alto_l));
		v_alto_l = max(v_alto_l, alto_ascuas * brasa);
	}
	VERTEX.y *= altura * brote_alto() * v_alto_l;
	VERTEX.xz *= ancho * brote_ancho() * mix(1.0, 0.4, raiz_suelta);
}
#endif

void fragment() {
#ifdef VBB
	if (vbb_factor(UV) < 0.004) {
		ALPHA = 0.0;                                      // lámina invisible desde esta cámara (cámara alta): no gasta las lecturas de textura (el resto del fragment va en el else)
	} else {
	float sm = semilla + sem_i;                      // lámina billboard de eje vertical: cada una con su semilla y su fase de tiempo (varyings de fuego_lelu_vbb.gdshader)
	float t = (TIME + fase_i) * velocidad;
#else
	float sm = semilla;
	float t = TIME * velocidad;
#endif
	float vg = clamp((UV.y - v_base) / max(1.0 - v_base, 0.01), 0.0, 1.0);
	float v_inv = 1.0 - vg;
#ifdef VBB
	float ux = UV.x * w_i;                              // repeticiones POR METRO (la lámina mide w_i × h_i m): la densidad de lenguas no depende del tamaño de cada una
	float vs = h_i;
	const float FX = 0.5;
#else
	float ux = UV.x;
	float vs = 1.0;
	const float FX = 6.0;
#endif
	// (2) lenguas que suben y giran un poco
	vec2 uvt = vec2(ux * repeticion.x + giro * t + sm, v_inv * vs * repeticion.y + t * 0.35);
	float r2 = texture(ruido_a, vec2(ux * rep_ruido.x - giro * t * 1.7 + 0.37 + sm * 0.5, v_inv * vs * rep_ruido.y * (llamas_muro ? 0.62 * 0.38 : 1.0) + t * vel_ruido * (llamas_muro ? 0.42 : 1.0))).r;
	// Las vetas del muro se curvan al subir. La base queda anclada al suelo.
	if (llamas_muro) {
		uvt.x += (r2 - 0.5) * (0.012 + 0.087 * vg);
		uvt.y += (r2 - 0.5) * 0.035;
	}
	float l = texture(lenguas, uvt).r;
	// (4) gradiente vertical que erosiona
	float grad = pow(vg, pot_grad) * fuerza_grad;
	float f;
	float fino;
	// puntas rotas: ruido fino y rápido solo arriba
	if (llamas_muro) {
		// El coste de muestreo se mantiene: las puntas y el calor usan los dos ruidos anteriores.
		fino = texture(ruido_fino, vec2(ux * rep_ruido.x * 2.0 + sm + (r2 - 0.5) * 0.055, v_inv * (0.62 * rep_ruido.y) * 0.35 + t * 0.19)).r;
		float lengua = 1.15 * chisporroteo * (fino - 0.5) + peso_ruido * (0.7 + ondulacion) * (r2 - 0.5);
		f = 0.74 * l + 0.10 + lengua * (0.48 + vg) - grad * 0.91 + desfase;
		f += 0.09 * (1.0 - smoothstep(0.0, 0.46, vg));
	} else {
		fino = texture(ruido_fino, vec2(ux * FX + sm * 3.0, v_inv * 3.5 + t * 2.4)).r;
		f = l + (r2 - 0.5) * peso_ruido * (0.5 + ondulacion) - grad + desfase;
		f -= (fino - 0.4) * 1.1 * chisporroteo * smoothstep(0.3, 0.85, vg);
	}
	// (5) transparencia
	float a = smoothstep(umbral, umbral + blandura, f);
	a *= (fade_base > 0.0 ? smoothstep(0.0, fade_base, UV.y) : 1.0);
	a *= step(v_base, UV.y) * (1.0 - smoothstep(0.88, 1.0, vg));          // (8) fundido arriba
#ifndef VBB
	a *= smoothstep(0.0, 0.12, v_alto_l);
	if (v_ascua > 0.0) {
		a *= mix(1.0, 0.88 * (1.0 - smoothstep(0.29, 0.94, vg + 0.32 * (fino - 0.5))), v_ascua);
		f -= 0.08 * v_ascua;
	}
#endif
	if (suelta > 0.0) {
		float corte_s = suelta * 1.15 + (fino - 0.5) * 0.14 * min(suelta * 6.0, 1.0);
		a *= smoothstep(corte_s - 0.03, corte_s + 0.1, UV.y);
	}
#ifndef VBB
	if (base_irreg > 0.0) {
		float nb = texture(ruido_a, vec2(UV.x * rep_ruido.x * 2.5 + sm * 3.0, 0.31)).r * 0.65 + texture(ruido_fino, vec2(UV.x * rep_ruido.x * 6.1 + 0.4, 0.7)).r * 0.35;
		float hb = base_irreg * smoothstep(0.25, 0.8, nb);
		a *= smoothstep(hb, hb + 0.04, UV.y);
	}
#endif
	// (6) color por rampa
	float calor = calor_extra;
#ifdef VBB
	calor += hot_i * 0.3;
#endif
	float idx = clamp((f - umbral) * escala_rampa + calor, 0.0, 1.0);
	idx = pow(idx, contraste);
	vec3 col = mix(texture(rampa, vec2(idx, 0.5)).rgb, texture(rampa_azul, vec2(idx, 0.5)).rgb, tono);
	float titila = 1.0 + 0.14 * chisporroteo * (sin(TIME * 9.3 + sm * 31.0) * 0.6 + sin(TIME * 14.1 + sm * 17.0) * 0.4);
	float alfa = a * transparencia;
#ifdef VBB
	alfa *= vbb_factor(UV);
#endif
	if (resplandor_borde > 0.0) {
		float fres = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.4) * resplandor_borde * step(v_base, UV.y);
		col = mix(col, texture(rampa, vec2(0.3, 0.5)).rgb, clamp(fres * 2.0, 0.0, 1.0) * (1.0 - a));
		alfa = max(alfa, fres * 0.35);
	}
	col = mix(col, vec3(0.2, 0.1, 0.06), apaga * 0.85);
	ALBEDO = col * brillo * titila;
	ALPHA = clamp(alfa * vida * suavizado(SCREEN_UV, VERTEX, NORMAL, VIEW, INV_PROJECTION_MATRIX), 0.0, 1.0);
#ifdef VBB
	}
#endif
}

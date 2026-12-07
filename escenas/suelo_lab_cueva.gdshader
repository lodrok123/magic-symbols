// SUELO DE LABORATORIO de la Cueva de Terra Fina (4/12/2026, las 40 pruebas de suelo de Pablo). Sustituye al material del suelo de la maqueta
// SOLO en escenas/PruebaCuevaTerrafinaLuz.tscn (escenas/cueva_suelo_lab.gd lo pone y lo quita). Cada uniforme es un mando de una prueba; con los
// valores por defecto reproduce el suelo de la segunda tanda (roca del pack en «.» y tierra del pack en «g»).
// Coordenadas: UV de mundo (x, z) / `escala`. El suelo es horizontal: el mapa de normales se pasa a mundo con T = +X, B = +Z, N = +Y.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// --- texturas ---
uniform sampler2D t_roca : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_roca : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_tierra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_tierra : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_alt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;     // textura en grises de las pruebas 10-12 (se tiñe con color_alt)
uniform sampler2D n_alt : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_grava : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_grava : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;                               // ruido suave sin costura (0-1)
// R = distancia a la pared (0-1 = 0-4 casillas) · G = distancia al agua (0-1 = 0-4 casillas) · B = 1 en tierra pisada «g»
uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec4 mascara_rect = vec4(0.0, 0.0, 161.0, 92.0);       // x0, z0, ancho, alto (u) que cubre la máscara

// --- base ---
uniform int base = 0;                    // 0 = roca del pack en «.» y tierra en «g» (como ahora) · 1 = solo roca · 2 = solo tierra · 3 = textura alternativa (t_alt)
uniform float escala = 4.6;              // u de mundo por repetición de la textura (4,6 = la de ahora, 2 casillas)
uniform float escala_alt = 6.9;          // la de t_alt
uniform vec3 color_alt : source_color = vec3(0.42, 0.42, 0.44);
uniform float contraste_tex = 1.0;       // 1 = la textura tal cual · 0 = su color medio (liso)
uniform float plano = 0.0;               // 1 = color uniforme `color_plano` (con el relieve que diga normal_fuerza)
uniform vec3 color_plano : source_color = vec3(0.30, 0.30, 0.31);
uniform float normal_fuerza = 1.0;       // 0 = sin relieve
uniform float saturacion = 1.0;
uniform vec3 tinte = vec3(1.0);          // multiplica el color
uniform float brillo = 1.0;
uniform float quitar_naranja = 0.0;      // 1 = las manchas anaranjadas de la roca pasan a gris
uniform float grietas = 0.0;             // oscurece solo las depresiones GRANDES (0-1)
uniform float posterizar = 0.0;          // nº de tonos de la luminancia (0 = sin posterizar)
uniform float rugosidad = 0.85;
uniform float especular = 0.5;

// --- dónde va cada material (máscaras) ---
uniform float tierra_pared = 0.0;        // 19: tierra acumulada junto a las paredes (casillas de ancho)
uniform float roca_aflora = 0.0;         // 20: con base de tierra, cuánta roca aflora en manchas grandes (0-1)
uniform float paso_liso = 0.0;           // 21: lo lejos de las paredes es más liso (0-1)
uniform float grava_pared = 0.0;         // 22: grava al pie de las paredes (casillas de ancho)
uniform float musgo = 0.0;               // 23: islas de musgo junto a las paredes (0-1)
uniform vec3 color_musgo : source_color = vec3(0.16, 0.26, 0.10);
uniform float humedad_agua = 0.0;        // 24: oscuro y brillante alrededor del agua (casillas de ancho)
uniform float charcos = 0.0;             // 24/32: parches húmedos sueltos (goteos) (0-1)
uniform float arena_borde = 0.0;         // 36: arena en los bordes (casillas de ancho)
uniform vec3 color_arena : source_color = vec3(0.55, 0.47, 0.36);
uniform float polvo_juntas = 0.0;        // 38: polvo claro acumulado entre lajas (0-1)
// --- 4/12, segunda ronda sobre la 43 ---
// A de la máscara = densidad de pared alrededor (0-1): alta en rincones y entre rocas, baja en zonas abiertas.
uniform float pie_pared = 0.0;           // 1: ancho base (casillas) de la tierra acumulada al pie de las paredes
uniform float pie_rincon = 1.2;          //    casillas de más en los rincones (según la densidad de pared)
uniform vec3 color_pie : source_color = vec3(0.30, 0.24, 0.18);
uniform float zona_paso = 0.0;           // 3: lo más alejado de las paredes, algo más claro y liso
uniform float zona_humeda = 0.0;         // 3: rincones junto al agua, más oscuros
uniform float zona_calida = 0.0;         // 3: depósitos amplios de tierra más cálida (manchas grandes, pocas)
uniform vec3 color_calido : source_color = vec3(0.50, 0.36, 0.22);
uniform float orilla = 0.0;              // 4: ancho (casillas) de la franja húmeda estrecha e irregular junto al agua
uniform sampler2D mascara_veg : hint_default_black, filter_linear, repeat_disable;   // 5: dónde hay plantas (manchas alrededor de cada grupo)
uniform float veg_suelo = 0.0;           // 5: fuerza del musgo / tierra húmeda bajo las plantas
uniform vec3 color_veg : source_color = vec3(0.17, 0.21, 0.10);
// --- 4/12, tercera ronda (comparaciones 52-55) ---
uniform float pie_tramos = 0.0;          // 0 = la tierra al pie va en todos los muros · 0,5 = solo en la mitad de los tramos (manchas grandes de ruido)
uniform sampler2D mascara_humeda : hint_default_black, filter_linear, repeat_disable;   // zonas húmedas puestas a mano (rincón, orilla, grieta)
uniform float humedas = 0.0;             // fuerza de esas zonas (tierra húmeda; musgo a parches dentro, con tierra visible)
uniform float orilla_suave = 0.0;        // 56: ancho (casillas) de la orilla húmeda continua y suave (sustituye a orilla/orilla_tramos)
uniform float orilla_tramos = 0.0;      // 0 = franja de orilla continua · 0,5 = interrumpida en la mitad de su recorrido
uniform sampler2D mascara_paso : hint_default_black, filter_linear, repeat_disable;   // piloto V5: R = centro del recorrido, G = depósitos a los lados
uniform float recorrido = 0.0;          // piloto V5: fuerza de las bandas de desgaste del recorrido (0 = nada)
uniform float recorrido_claro = 0.30;   // piloto V5: cuánto más claro es el centro del paso
uniform float recorrido_liso = 0.6;     // piloto V5: desgaste del centro (textura hacia su color medio, menos relieve)
uniform float recorrido_deposito = 0.6; // piloto V5: fuerza de los depósitos de los lados
uniform vec3 color_deposito : source_color = vec3(0.30, 0.25, 0.19);
uniform float ondulacion = 0.0;          // 29: amplitud (u) de ondulaciones amplias del terreno
uniform float onda_escala = 30.0;        // u por repetición del ruido de la ondulación

varying vec3 v_mundo;

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (ondulacion > 0.0 && NORMAL.y > 0.7) {
		vec2 p = w.xz / onda_escala;
		float h = textureLod(ruido, p, 0.0).r - 0.5;
		float hx = textureLod(ruido, p + vec2(0.02, 0.0), 0.0).r - 0.5;
		float hz = textureLod(ruido, p + vec2(0.0, 0.02), 0.0).r - 0.5;
		VERTEX.y += h * ondulacion * 2.0;
		float d = 0.02 * onda_escala;
		NORMAL = normalize(vec3(-(hx - h) * ondulacion * 2.0 / d, 1.0, -(hz - h) * ondulacion * 2.0 / d));
		w.y += h * ondulacion * 2.0;
	}
	v_mundo = w;
}

vec3 normal_ts(sampler2D n, vec2 uv) {
	vec3 t = texture(n, uv).rgb * 2.0 - 1.0;
	return vec3(t.xy, t.z);
}

void fragment() {
	vec2 uv = v_mundo.xz / escala;
	vec2 mk_uv = (v_mundo.xz - mascara_rect.xy) / mascara_rect.zw;
	vec4 mk = texture(mascara, mk_uv);
	float rn = texture(ruido, v_mundo.xz / 9.0).r;
	float rn2 = texture(ruido, v_mundo.xz / 3.1 + vec2(0.37, 0.71)).r;
	float d_pared = mk.r * 4.0;     // casillas
	float d_agua = mk.g * 4.0;

	// --- textura base y su color medio ---
	vec3 roca = texture(t_roca, uv).rgb;
	vec3 roca_m = textureLod(t_roca, uv, 11.0).rgb;
	vec3 roca_g = textureLod(t_roca, uv, 5.5).rgb;      // tono a escala de mancha grande (para las grietas)
	vec3 tierra = texture(t_tierra, uv).rgb;
	vec3 tierra_m = textureLod(t_tierra, uv, 11.0).rgb;
	vec3 tierra_g = textureLod(t_tierra, uv, 5.5).rgb;
	vec2 uva = v_mundo.xz / escala_alt;
	vec3 alt = texture(t_alt, uva).rgb * color_alt * 2.0;
	vec3 alt_m = textureLod(t_alt, uva, 11.0).rgb * color_alt * 2.0;
	vec3 alt_g = textureLod(t_alt, uva, 5.5).rgb * color_alt * 2.0;
	vec3 nr = normal_ts(n_roca, uv);
	vec3 nt = normal_ts(n_tierra, uv);
	vec3 na = normal_ts(n_alt, uva);

	// quitar manchas naranjas (antes de mezclar): lo que es más rojo que azul se lleva a su gris
	if (quitar_naranja > 0.0) {
		float nar = clamp((roca.r - roca.b) * 6.0 - 0.15, 0.0, 1.0) * quitar_naranja;
		roca = mix(roca, vec3(lum(roca)) * vec3(0.98, 0.98, 1.0), nar);
		float narm = clamp((roca_m.r - roca_m.b) * 6.0 - 0.15, 0.0, 1.0) * quitar_naranja;
		roca_m = mix(roca_m, vec3(lum(roca_m)), narm);
		roca_g = mix(roca_g, vec3(lum(roca_g)), clamp((roca_g.r - roca_g.b) * 6.0 - 0.15, 0.0, 1.0) * quitar_naranja);
	}

	// cuánto de tierra lleva este punto
	float k_tierra = 0.0;
	if (base == 0) k_tierra = smoothstep(0.35, 0.65, mk.b + (rn - 0.5) * 0.35);
	else if (base == 2) k_tierra = 1.0;
	if (tierra_pared > 0.0) k_tierra = max(k_tierra, 1.0 - smoothstep(tierra_pared * 0.55, tierra_pared, d_pared + (rn - 0.5) * 1.2));
	if (roca_aflora > 0.0) k_tierra = min(k_tierra, 1.0 - smoothstep(0.68 - roca_aflora * 0.25, 0.74 - roca_aflora * 0.25, rn));

	vec3 col = mix(roca, tierra, k_tierra);
	vec3 col_m = mix(roca_m, tierra_m, k_tierra);
	vec3 col_g = mix(roca_g, tierra_g, k_tierra);
	vec3 nn = mix(nr, nt, k_tierra);
	if (base == 3) { col = alt; col_m = alt_m; col_g = alt_g; nn = na; }

	// contraste de la textura (hacia su color medio), y más liso en el paso (21)
	float c_tex = contraste_tex * mix(1.0, 0.35, paso_liso * smoothstep(1.5, 3.0, d_pared + (rn2 - 0.5)));
	col = mix(col_m, col, c_tex);
	nn.xy *= mix(1.0, 0.3, paso_liso * smoothstep(1.5, 3.0, d_pared));

	// grietas grandes: lo que está bastante más oscuro que su entorno a escala de mancha
	if (grietas > 0.0) {
		float cav = clamp((lum(col_g) - lum(col)) * 5.0, 0.0, 1.0);
		col *= 1.0 - grietas * cav * 0.6;
	}
	// polvo claro entre lajas (lo contrario: rellena lo hondo con un tono claro)
	if (polvo_juntas > 0.0) {
		float cav2 = clamp((lum(col_g) - lum(col)) * 6.0, 0.0, 1.0);
		col = mix(col, color_arena * 0.9, cav2 * polvo_juntas);
	}

	if (plano > 0.0) col = mix(col, color_plano, plano);

	// grava al pie de las paredes
	if (grava_pared > 0.0) {
		vec2 uvg = v_mundo.xz / 1.6;
		float kg = 1.0 - smoothstep(grava_pared * 0.45, grava_pared, d_pared + (rn2 - 0.5) * 0.8);
		vec3 gr = mix(col_m, texture(t_grava, uvg).rgb * col_m * 1.5, 0.55);     // grava del mismo tono que el suelo, algo más rota
		col = mix(col, gr, kg);
		nn = mix(nn, normal_ts(n_grava, uvg), kg);
	}
	// arena en los bordes
	if (arena_borde > 0.0) {
		float ka = 1.0 - smoothstep(arena_borde * 0.5, arena_borde, d_pared + (rn - 0.5) * 1.4);
		col = mix(col, color_arena * (0.92 + rn2 * 0.16), ka);
		nn.xy *= 1.0 - ka * 0.8;
	}
	// musgo en islas junto a las paredes
	float k_musgo = 0.0;
	if (musgo > 0.0) {
		k_musgo = smoothstep(0.52, 0.60, rn * 0.75 + rn2 * 0.25 + (1.0 - smoothstep(0.5, 2.5, d_pared)) * 0.25 * musgo - 0.15 * (1.0 - musgo));
		k_musgo *= 1.0 - smoothstep(2.0, 3.5, d_pared);
		col = mix(col, color_musgo * (0.8 + rn2 * 0.4), k_musgo);
		nn.xy *= 1.0 - k_musgo * 0.7;
	}

	// 1 · tierra y fragmentos acumulados al pie de las paredes: ancho irregular, más en rincones (densidad de pared)
	float k_pie = 0.0;
	if (pie_pared > 0.0) {
		float ancho_pie = pie_pared * (0.45 + 0.35 * rn) + pie_rincon * smoothstep(0.25, 0.65, mk.a);
		k_pie = 1.0 - smoothstep(ancho_pie * 0.5, ancho_pie, d_pared + (rn2 - 0.5) * 0.5);
		if (pie_tramos > 0.0) k_pie *= smoothstep(pie_tramos - 0.06, pie_tramos + 0.06, texture(ruido, v_mundo.xz / 16.0 + vec2(0.41, 0.13)).r);
		vec3 frag = texture(t_grava, v_mundo.xz / 1.3).rgb;
		vec3 pie = color_pie * (0.85 + rn2 * 0.3) * mix(vec3(1.0), frag * 1.4, 0.35 * smoothstep(0.3, 1.0, k_pie));
		col = mix(col, pie, k_pie * 0.9);
		nn = mix(nn, normal_ts(n_grava, v_mundo.xz / 1.3), k_pie * 0.5);
	}
	// 3 · zonas amplias con causa: el paso (lejos de las paredes) más claro y liso; rincones junto al agua más oscuros; depósitos cálidos
	if (zona_paso > 0.0) {
		float kp = smoothstep(1.4, 3.0, d_pared + (rn - 0.5) * 1.2) * zona_paso;
		col = mix(col, col_m, kp * 0.5);
		col *= 1.0 + kp * 0.4;
		nn.xy *= 1.0 - kp * 0.6;
	}
	// piloto V5 · recorrido: banda de desgaste (más clara y lisa) entre accesos y objetivos, con depósitos de tierra y grava a los lados
	if (recorrido > 0.0) {
		vec2 mp = texture(mascara_paso, mk_uv).rg;
		float kc = smoothstep(0.12, 0.8, mp.r + (rn2 - 0.5) * 0.45 + (rn - 0.5) * 0.25) * recorrido;
		col = mix(col, col_m, kc * recorrido_liso);
		col *= 1.0 + kc * recorrido_claro;
		nn.xy *= 1.0 - kc * min(recorrido_liso * 1.2, 1.0);
		float tramo = smoothstep(0.42, 0.62, texture(ruido, v_mundo.xz / 7.0 + vec2(0.61, 0.19)).r);   // los depósitos van a tramos, no en hilera
		float kd = smoothstep(0.3, 0.8, mp.g + (rn2 - 0.5) * 0.6 + (rn - 0.5) * 0.4) * recorrido * (1.0 - kc) * tramo;
		vec3 frag2 = texture(t_grava, v_mundo.xz / 1.3).rgb;
		vec3 dep = color_deposito * (0.85 + rn2 * 0.3) * mix(vec3(1.0), frag2 * 1.4, 0.4);
		col = mix(col, dep * (lum(col) / max(lum(dep), 0.01)) * 0.82, kd * recorrido_deposito);     // del valor del suelo, algo más oscuro y cálido
		nn = mix(nn, normal_ts(n_grava, v_mundo.xz / 1.3), kd * recorrido_deposito * 0.8);
	}
	if (zona_humeda > 0.0) {
		float kh = (1.0 - smoothstep(1.0, 3.2, d_agua + (rn - 0.5))) * smoothstep(0.15, 0.5, mk.a) * zona_humeda;
		col *= 1.0 - kh * 0.45;
		col = mix(col, col * vec3(0.85, 0.95, 1.0), kh * 0.5);
	}
	if (zona_calida > 0.0) {
		float rg = texture(ruido, v_mundo.xz / 34.0 + vec2(0.13, 0.57)).r;
		float kc = smoothstep(0.52, 0.64, rg) * zona_calida * (1.0 - k_pie);
		col = mix(col, color_calido * (0.9 + rn2 * 0.2) * (lum(col) / max(lum(color_calido), 0.01)) * 1.1, kc * 0.8);
	}
	// 5 · bajo las plantas, musgo y tierra húmeda que se extiende un poco alrededor
	if (veg_suelo > 0.0) {
		float kv = texture(mascara_veg, mk_uv).r;
		kv = smoothstep(0.25, 0.65, kv + (rn2 - 0.5) * 0.6 + (rn - 0.5) * 0.3) * veg_suelo;
		col = mix(col, col * 0.55, kv * 0.8);                                   // tierra húmeda (más oscura)
		col = mix(col, color_veg * (0.8 + rn * 0.4) * (lum(col) / max(lum(color_veg), 0.01)) * 0.9, smoothstep(0.5, 0.85, kv) * 0.75);   // musgo en el centro de la mancha
		nn.xy *= 1.0 - kv * 0.5;
	}
	// zonas húmedas concretas (rincón, orilla, grieta): tierra más oscura y fría; musgo a parches dentro (deja tierra a la vista), sin silueta cerrada
	float k_zh = 0.0;
	if (humedas > 0.0) {
		k_zh = smoothstep(0.2, 0.6, texture(mascara_humeda, mk_uv).r + (rn2 - 0.5) * 0.5) * humedas;
		col = mix(col, col * vec3(0.62, 0.66, 0.66), k_zh * 0.85);
		float parche = smoothstep(0.55, 0.68, texture(ruido, v_mundo.xz / 2.2 + vec2(0.7, 0.2)).r * 0.7 + rn2 * 0.3);
		col = mix(col, color_veg * (0.85 + rn * 0.3) * (lum(col) / max(lum(color_veg), 0.01)) * 1.05, smoothstep(0.45, 0.85, k_zh) * parche * 0.8);
		nn.xy *= 1.0 - k_zh * 0.4;
	}

	// color: saturación, tinte, brillo, posterizado
	float l = lum(col);
	col = mix(vec3(l), col, saturacion) * tinte * brillo;
	if (posterizar > 0.0) {
		float lp = lum(col);
		float q = floor(lp / max(lum(col_m * tinte * brillo), 0.01) * posterizar * 0.5 + 0.5) / (posterizar * 0.5);
		col = col_m * tinte * brillo * mix(vec3(lum(col_m)), col_m, saturacion) / max(col_m, vec3(0.001)) * clamp(q, 0.55, 1.45);
	}

	// humedad: alrededor del agua y en parches sueltos
	float k_hum = 0.0;
	if (humedad_agua > 0.0) k_hum = max(k_hum, 1.0 - smoothstep(humedad_agua * 0.4, humedad_agua, d_agua + (rn2 - 0.5) * 0.7));
	if (charcos > 0.0) k_hum = max(k_hum, smoothstep(0.70, 0.74, rn2 * 0.8 + rn * 0.2 + charcos * 0.12) * (1.0 - k_musgo));
	// 4 · orilla: franja húmeda estrecha e irregular, más oscura y algo brillante
	if (orilla > 0.0) {
		float w = orilla * (0.6 + 0.8 * rn);
		float ko = 1.0 - smoothstep(w * 0.35, w, d_agua + (rn2 - 0.5) * 0.25);
		if (orilla_tramos > 0.0) ko *= smoothstep(orilla_tramos - 0.08, orilla_tramos + 0.08, texture(ruido, v_mundo.xz / 7.0 + vec2(0.29, 0.83)).r);
		k_hum = max(k_hum, ko);
		col *= 1.0 - ko * 0.25;      // además del oscurecido de la humedad
	}
	col *= 1.0 - k_hum * 0.35;
	k_hum = max(k_hum, k_zh * 0.5);      // las zonas húmedas concretas brillan un poco (sin oscurecerse más)

	// 56 · orilla SUAVE: oscurecimiento continuo que se desvanece desde el agua, de ancho variable (nunca se corta: no deja islas sueltas),
	// moderado (se sigue viendo la textura) y poco brillante (el brillo fuerte reflejaba el entorno oscuro y salía casi negro).
	float k_os = 0.0;
	if (orilla_suave > 0.0) {
		float w2 = orilla_suave * (0.45 + 1.1 * texture(ruido, v_mundo.xz / 9.0 + vec2(0.29, 0.83)).r);
		k_os = 1.0 - smoothstep(0.0, w2, d_agua + (rn2 - 0.5) * 0.3);
		k_os = k_os * k_os;                  // caída suave hacia fuera
		col *= 1.0 - k_os * 0.3;
		col = mix(col, col * vec3(0.92, 0.97, 1.0), k_os * 0.5);
	}

	ALBEDO = col;
	ROUGHNESS = mix(mix(rugosidad, 0.12, k_hum), 0.45, k_os);
	SPECULAR = mix(mix(especular, 0.7, k_hum), 0.5, k_os);
	vec3 arriba = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);      // la del vértice (con la ondulación, si la hay)
	vec3 n_mundo = normalize(arriba * max(nn.z, 0.2) + vec3(nn.x * normal_fuerza, 0.0, nn.y * normal_fuerza));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);
}

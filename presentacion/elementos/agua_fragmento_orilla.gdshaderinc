uniform sampler2D regiones_listas : filter_nearest, repeat_disable;
uniform bool descartar_regiones = false;
uniform vec2 tam_regiones = vec2(1.0);
uniform vec2 celdas_sim = vec2(1.0);


float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
#include "res://presentacion/elementos/agua_mosaico.gdshaderinc"      // 3/12: espuma y rizado sin mosaico (usa ruido)

// 24/10 · normalize que no revienta: con un vector casi nulo o no finito devuelve «arriba». Una normal NaN en el agua daba UVs de refracción NaN y el fondo salía del
// píxel de una esquina de la pantalla (menta uniforme al llenarse el cauce, parches marrón claro del tamaño de un trocito en el río).
vec3 norm_seguro(vec3 v) {
	float l2 = dot(v, v);
	return l2 > 1.0e-12 ? v * inversesqrt(l2) : vec3(0.0, 1.0, 0.0);
}

float ola_est_recta(vec2 p, float t) {
	float h = sin(p.x * 1.9 + t * 1.1) * 0.5 + sin(p.y * 2.3 - t * 0.9) * 0.35 + sin((p.x + p.y) * 1.3 + t * 0.7) * 0.25;
	// Tercera escala (agua EoW): dos ondas largas que se cruzan, con su rumbo, velocidad y amplitud. Con ola3_altura = 0 no suma nada.
	h += ola3_altura * (0.6 * sin(dot(p, ola3_dir) * ola3_k - t * ola3_vel) + 0.4 * sin(dot(p, ola3_dir2) * ola3_k * 0.8 - t * ola3_vel * 0.7 + 1.7));
	return h;
}
// 3/12/2026 (sin mosaico): las olas son senos fijos y el brillo del sol se repetía en manchas regulares (cada ~3,3 u en x). Se mezcla la ola
// recta con la misma girada 60° según el campo lento de agua_mosaico.gdshaderinc: en cada sitio manda una orientación y la cuadrícula de brillos se rompe.
float ola_est(vec2 p, float t) {
	float peso = mosaico_peso(p);
	float a = ola_est_recta(p, t);
	if (peso <= 0.001) {
		return a;
	}
	return mix(a, ola_est_recta(MOSAICO_GIRO * p + vec2(3.17, 1.29), t), peso);
}

// Normal plana del triángulo de la rejilla de olas en el que cae `p` (la misma rejilla girada y sesgada del agua estilizada
// de antes: triángulos casi equiláteros, sin cuadros alineados con las casillas).
const mat2 GIRO_FACETA = mat2(vec2(0.90, 0.43), vec2(-0.43, 0.90));
const mat2 SESGO_FACETA = mat2(vec2(1.0, 0.0), vec2(-0.577, 1.155));
vec3 normal_faceta(vec2 p, float t) {
	vec2 g = SESGO_FACETA * (GIRO_FACETA * p) / faceta;
	vec2 b = floor(g);
	vec2 f = fract(g);
	vec2 a1 = f.x > f.y ? b + vec2(1.0, 0.0) : b + vec2(1.0, 1.0);
	vec2 a2 = f.x > f.y ? b + vec2(1.0, 1.0) : b + vec2(0.0, 1.0);
	vec3 v0 = vec3(b.x, ola_est(b * faceta, t) * altura_ola / faceta, b.y);
	vec3 v1 = vec3(a1.x, ola_est(a1 * faceta, t) * altura_ola / faceta, a1.y);
	vec3 v2 = vec3(a2.x, ola_est(a2 * faceta, t) * altura_ola / faceta, a2.y);
	vec3 n = norm_seguro(cross(v2 - v0, v1 - v0));
	return n.y < 0.0 ? -n : n;
}

// Celdas de Voronoi: x = distancia al centro de la celda más cercana, y = distancia a la arista (F2 - F1), z = número al azar de la celda.
vec3 celdas(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	// 27/10: 5 × 5 celdas (con 3 × 3 el segundo centro a veces quedaba fuera y la red se cortaba en rectas en los bordes de celda).
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash(i + g), hash(i + g + 17.3));
			float d = length(g + o * 0.85 + 0.075 - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = hash(i + g + 5.7);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(d1, d2 - d1, id);
}

// Normal SUAVE de las olas en `p` (agua filtro): gradiente de `ola_est` por diferencias finitas, a la misma escala que las facetas (altura_ola por u).
vec3 normal_suave(vec2 p, float t) {
	float e = 0.12;
	float h0 = ola_est(p, t);
	float gx = (ola_est(p + vec2(e, 0.0), t) - h0) / e;
	float gz = (ola_est(p + vec2(0.0, e), t) - h0) / e;
	return norm_seguro(vec3(-gx * altura_ola, 1.0, -gz * altura_ola));
}

// Franjas alargadas en el sentido de la corriente: ruido estirado a lo largo de `dir`.
float franja_eje(vec2 uv, vec2 dir) {
	vec2 per = vec2(-dir.y, dir.x);
	float a = dot(uv, dir);
	float b = dot(uv, per);
	return ruido(vec2(a * 0.45, b * 3.2));
}

// 24/10 (cortes por trocito) · El ruido se gira hacia `dir` respecto al ORIGEN del mundo: un cambio de 1° en la dirección mueve el patrón (distancia al origen / tam_franja) × 3,2 × 0,017
// celdas, decenas de metros más allá, y entre un trocito y otro la veta cortaba en seco. Ahora el ruido se calcula en FRANJA_EJES orientaciones fijas y se mezcla entre las dos más
// cercanas a la dirección (con una rampa que deja un ángulo casi puro): el patrón cambia de forma continua con la corriente y no se amplifica con la distancia.
const float FRANJA_EJES = 16.0;
const vec2 FRANJA_MEZCLA = vec2(0.3, 0.7);
float franja(vec2 uv, vec2 dir) {
	float k = atan(dir.y, dir.x) * (FRANJA_EJES / TAU);
	float k0 = floor(k);
	float t = smoothstep(FRANJA_MEZCLA.x, FRANJA_MEZCLA.y, k - k0);
	float a0 = k0 * (TAU / FRANJA_EJES);
	float a1 = a0 + TAU / FRANJA_EJES;
	return mix(franja_eje(uv, vec2(cos(a0), sin(a0))), franja_eje(uv, vec2(cos(a1), sin(a1))), t);
}

// 24/10 (cascada EoW) · Efectos del PIE de las caídas en un punto del mundo: x = espuma por celdas redondeadas que respira (anillo blanco de manchas), y = ondas concéntricas que
// se abren desde el pie y se desvanecen. Solo hacia el agua de la charca (la espuma sube un poco por la parte baja de la cortina; las ondas no). Sin pies no cuesta nada.
const float CAIDA_DESCARTE = 0.45;  // caída (0-1) a partir de la cual no se dibuja la superficie inclinada si hay lámina de cortina
const int ONDAS_PIE_N = 3;         // crestas a la vez por pie, escalonadas en fase (ver ONDAS_PIE_N en GDScript)
vec2 efectos_pie(vec2 xz) {
	float espuma_m = 0.0;
	float ondas_m = 0.0;
	for (int i = 0; i < pies_n; i++) {
		vec4 p = pies[i];
		vec4 pd = pies_dir[i];
		vec2 d = xz - p.xy;
		float r = length(d);
		if (r > onda_pie_rmax + 0.6) {
			continue;
		}
		float lado = dot(d, pd.xy);                                   // > 0: hacia el agua de la charca
		float r_ir = r + (ruido(xz * 3.3 + vec2(TIME * 0.15, 0.0)) - 0.5) * 0.30;     // borde de la espuma irregular
		float m = (1.0 - smoothstep(pie_espuma_radio * 0.45, pie_espuma_radio, r_ir)) * smoothstep(-0.55, -0.1, lado) * pd.z;
		m *= 0.88 + 0.12 * sin(TIME * pie_espuma_resp + pd.w * 6.2832);   // respira, cada pie con su fase
		espuma_m = max(espuma_m, m);
		float hacia = smoothstep(-0.15, 0.25, lado / max(r, 0.001));
		for (int k = 0; k < ONDAS_PIE_N; k++) {
			float f = fract(TIME * onda_pie_vel + float(k) / float(ONDAS_PIE_N) + pd.w);
			float rad = mix(0.25, onda_pie_rmax, f);
			float ancho = onda_pie_ancho * (0.7 + 0.8 * f);
			float q = (r_ir - rad) / ancho;
			ondas_m = max(ondas_m, exp(-q * q) * (1.0 - f) * (1.0 - f) * smoothstep(0.0, 0.08, f) * pd.z * hacia);
		}
	}
	float espuma = 0.0;
	if (espuma_m > 0.01) {
		// Celdas (Voronoi) que se mueven: cerca del pie todo es espuma; hacia fuera solo quedan manchas redondeadas, cada una con su pulso.
		vec3 c = celdas(xz / pie_espuma_celda + vec2(TIME * 0.10, -TIME * 0.06));
		float puntaje = espuma_m * 1.25 + (0.5 - c.x) * 1.1 + sin(TIME * pie_espuma_resp + c.z * 6.2832) * 0.10 - 0.62;
		espuma = smoothstep(0.0, 0.18, puntaje);
	}
	return vec2(espuma, ondas_m);
}

void fragment() {
	vec2 region_uv = (floor(UV * celdas_sim / 3.0) + vec2(0.5)) / tam_regiones;
	if (descartar_regiones && texture(regiones_listas, region_uv).r > 0.5) { discard; }
	// ORILLA POR SHADER (4/12/2026): copia de agua_fragmento.gdshaderinc con este bloque. En la banda del borde el campo de cobertura se recalcula por fragmento (misma
	// `campo_orilla` que el vértice): el corte, el perfil de altura y su normal salen de ahí, no de la interpolación lineal entre vértices de la rejilla. v_prof y v_grad
	// (sus usos de más abajo pasan a vprof_f / vgrad_f) son de solo lectura en el fragmento, por eso hizo falta copiar el include en lugar de usarlo tal cual.
	float vprof_f = v_prof;
	vec2 vgrad_f = v_grad;
	float y_f = v_pos.y;
	if (v_c <= -orilla_banda_fuera) {
		discard;
	} else if (v_c < orilla_banda) {
		vec3 cg = campo_orilla(v_xz);
		// 3/12 (orilla contra pared, agua_orilla_pared.gdshaderinc): contra una pared el agua llega PLANA hasta la piedra. Sin el bisel redondeado
		// (su franja inclinada reflejaba el sol y hacía un filo lechoso que cambiaba con la luz) y sin recortar las esquinas redondas (el foso es cuadrado).
		float jp_o = junto_a_pared(v_xz, lado_trocito);
		if (cg.x < 0.0 && jp_o < 0.5) {
			discard;
		}
		// 15/12 (canal de piedra de la tinaja): junto a una pared el agua no se recorta (llega plana hasta la piedra) y lo que sobra lo tapa la pared, que es más alta. En un canal
		// de piedra el suelo de al lado queda MÁS BAJO que el agua y el sobrante asomaba por fuera del cajón: en las casillas con tope (los canales), el agua no entra en un trocito cerrado.
		if (topes_activos > 0.5) {
			ivec2 tr_o = ivec2(floor(v_xz / lado_trocito));
			if (es_cerrado(tr_o) && texelFetch(topes, clamp(tr_o, ivec2(0), textureSize(topes, 0) - 1), 0).r > 0.0) {
				discard;
			}
		}
		vec2 gg = cg.yz;
		float glen = max(length(gg), 0.0001);
		float tt = cg.x / glen / (lado_trocito * PERFIL_ANCHO);
		float tcc = clamp(tt, 0.0, 1.0);
		float alt_p = sqrt(max(0.0, tcc * (2.0 - tcc)));
		float der = tcc < 1.0 ? min(8.0, (1.0 - tcc) / max(0.05, alt_p) / (lado_trocito * PERFIL_ANCHO)) : 0.0;
		alt_p = mix(alt_p, 1.0, jp_o);
		der *= 1.0 - jp_o;
		vec2 pend_f = (gg / glen) * der;
		vec3 nrm = normalize(vec3(-pend_f.x, 1.0, -pend_f.y));
		vprof_f = max(0.001, v_pf * alt_p);
		vgrad_f = v_grad0 - nrm.xz / max(nrm.y, 0.05) * v_pf;
		y_f = v_alt - v_pf * (1.0 - alt_p) + orilla_mov * v_oleaje;
	}
	vec3 pm = vec3(v_pos.x, y_f, v_pos.z);
	// 22/10 (agua blanca al llenarse): DISTANCIA (u) de este píxel al contorno del agua, ≈ profundidad / pendiente de la profundidad. La profundidad es lineal
	// en cada triángulo. Una lámina somera y llana (que se llena) tiene gradiente casi 0 → distancia enorme → ni espuma ni menisco ni ruido de borde: eso solo va pegado al contorno real.
	// 23/10: la pendiente sale de los VÉRTICES (`v_pend`, continua entre triángulos). Antes salía de las derivadas de pantalla, que son constantes por triángulo: el frente de una lámina que
	// se llena (escalones de profundidad entre trocitos) daba un menisco y una espuma distintos en cada triángulo, y se veían parches rectangulares pálidos con el borde del trocito.
	float dist_orilla = max(vprof_f, 0.0) / max(v_pend, orilla_grad_min);
	float cerca_orilla = 1.0 - smoothstep(orilla_dist_0, orilla_dist_1, dist_orilla);          // 1 junto al contorno, 0 a más de `orilla_dist_1`
	float cerca_menisco = 1.0 - smoothstep(orilla_dist_0 * 1.5, orilla_dist_1 * 1.5, dist_orilla);
	// 16/10 (Pablo: «ruido entre la textura de la orilla y el agua»): la profundidad se interpola entre vértices de 0,77 u y su línea de cero sale
	// recta y en diagonales; se le suma un ruido de dos escalas (quieto, casi sin deriva: no debe parpadear) para que el borde sea irregular.
	// El mismo `prof_e` rige el corte, la línea de espuma y el menisco, así que espuma y arena siguen el mismo contorno. 22/10: solo cerca del contorno.
	float ruido_borde = ruido(pm.xz * 2.7 + vec2(TIME * 0.02, 0.0)) * 0.65 + ruido(pm.xz * 6.3 - 4.1) * 0.35;
	float prof_e = vprof_f + (ruido_borde - 0.5) * ruido_orilla * 2.0 * cerca_orilla;
	if (prof_e < 0.0) {
		discard;                       // fuera del agua: el borde sigue la orilla de la simulación (con ruido)
	}
	vec2 corr = corriente_suave(pm.xz, v_corr);
	float vel = length(corr);
	// Flow map de dos fases (franjas, facetas y espuma): desfasadas medio ciclo y mezcladas, así nada «salta» al reiniciarse.
	vec2 dir = vel > 0.001 ? corr / vel : vec2(1.0, 0.0);
	float fase0 = fract(TIME * vel_franja);
	float fase1 = fract(TIME * vel_franja + 0.5);
	float peso0 = 1.0 - abs(2.0 * fase0 - 1.0);
	float avance = clamp(vel, 0.0, 2.5) * avance_flujo;

	// Hielo (11.14): cuánto hay aquí y cuánto avisa de que se rompe. El borde es irregular (ruido) y suave (smoothstep).
	float hielo = 0.0;
	float aviso = 0.0;
	if (hielo_activo > 0.5) {
		vec2 ha = hielo_ab(pm.xz);
		hielo = smoothstep(0.36, 0.64, ha.x + (ruido(pm.xz * 2.6) - 0.5) * 0.32);
		aviso = ha.y;
	}

	// Inclinación real de la superficie (una caída o una pendiente) + olas en facetas planas.
	vec3 gn = norm_seguro(cross(dFdx(pm), dFdy(pm)));
	if (gn.y < 0.0) {
		gn = -gn;
	}
	vec3 nm = norm_seguro(mix(normal_faceta(pm.xz - dir * avance * fase1 * adveccion_olas, TIME),
			normal_faceta(pm.xz - dir * avance * fase0 * adveccion_olas, TIME), peso0));     // las olas viajan con la corriente
	if (filtro > 0.5) {
		// Agua filtro: la normal es casi toda la suave (sin aristas de faceta en el fondo refractado ni en el brillo).
		vec3 ns = norm_seguro(mix(normal_suave(pm.xz - dir * avance * fase1 * adveccion_olas, TIME),
				normal_suave(pm.xz - dir * avance * fase0 * adveccion_olas, TIME), peso0));
		nm = norm_seguro(mix(nm, ns, filtro_suavidad));
	}
	// 24/10: lo que inclina la normal de las olas es la pendiente SUAVE de los vértices, no la `gn` de derivadas de pantalla (plana por triángulo): con las alturas de la lámina
	// escalonadas al llenarse, cada triángulo salía con su fresnel, su refracción y su brillo y se veían rectángulos y diagonales pálidos. `gn` se queda para la cascada y el hielo.
	vec2 g_lim = vgrad_f * inversesqrt(1.0 + dot(vgrad_f, vgrad_f) / (PEND_NORMAL_MAX * PEND_NORMAL_MAX));     // sin tope, el frente de una lámina que se llena (escalones de 0,3-1 u entre trocitos) inclina la normal casi a 45° y sale blanco por fresnel y refracción
	vec3 gn_suave = norm_seguro(vec3(-g_lim.x, 1.0, -g_lim.y));
	nm = norm_seguro(nm + (gn_suave - vec3(0.0, 1.0, 0.0)) * 2.0);
	// Ondas que reaccionan: su pendiente se suma a la normal.
	float cresta = 0.0;
	if (ondas_fuerza > 0.0) {
		vec2 uvo = (pm.xz - ondas_rect.xy) / ondas_rect.z;
		if (uvo.x > 0.0 && uvo.y > 0.0 && uvo.x < 1.0 && uvo.y < 1.0) {
			// La textura guarda solo la altura (R); la pendiente sale de las diferencias con los vecinos (texel = lado / tamaño).
			vec2 px = 1.0 / vec2(textureSize(ondas, 0));
			float h0 = texture(ondas, uvo).r;
			float dx = texture(ondas, uvo + vec2(px.x, 0.0)).r - texture(ondas, uvo - vec2(px.x, 0.0)).r;
			float dz = texture(ondas, uvo + vec2(0.0, px.y)).r - texture(ondas, uvo - vec2(0.0, px.y)).r;
			vec2 pend = vec2(dx, dz) / (2.0 * ondas_rect.z * px.x);
			nm = norm_seguro(nm + vec3(-pend.x, 0.0, -pend.y) * ondas_fuerza * (1.0 - hielo));   // el hielo no se ondula
			cresta = clamp(abs(h0) * ondas_fuerza * 3.0 - 0.3, 0.0, 1.0) * (1.0 - hielo);
		}
	}

	// Color: somero -> hondo por la profundidad, en bandas.
	float hondo = smoothstep(prof_clara, prof_rio, vprof_f);        // 13.9 (b): la opacidad
	float hondo_b = floor(smoothstep(prof_clara, prof_color, vprof_f) * bandas + 0.5) / bandas;   // y el color, con su propia rampa
	vec3 ce = mix(color_somero_est, color_hondo_est, hondo_b);
	float lf = clamp(dot(nm, normalize(vec3(0.45, 1.0, 0.3))), 0.0, 1.0);
	float cfa = filtro > 0.5 ? filtro_contraste_faceta : contraste_faceta;
	ce *= 1.0 - cfa + cfa * 1.3 * smoothstep(0.7, 1.0, lf);
	if (filtro > 0.5) {
		ce = color_espuma;         // agua filtro: el color del agua lo pone el filtro; aquí solo queda la base de la espuma y del hielo
	}

	// Franjas que corren con la corriente (flow map de dos fases desfasadas medio ciclo y mezcladas).
	vec2 uv = pm.xz / tam_franja;
	// 23/10: con el agua filtro las vetas piden una corriente de verdad (FILTRO_FLUJO_*): la que deja una simulación que se llena o se agita (0,1-0,5 u/s, a trompicones de un
	// trocito a otro) ya no las enciende, y salían parches pálidos con el borde del trocito. El río (0,9 u/s propios) las lleva enteras como antes.
	// Solo el agua de un cauce hondo lleno (textura `cauce`, 1 en sus trocitos) usa las vetas nuevas; el río, el estanque, el lab y la Cueva conservan las de siempre.
	float cauce_f = texture(cauce, pm.xz / (lado_trocito * vec2(textureSize(cauce, 0)))).r;
	float efecto_flujo = filtro > 0.5 ? smoothstep(filtro_flujo_0, filtro_flujo_1, vel) : smoothstep(0.04, 0.3, vel);     // 24/10: la misma corriente de verdad en todo el agua filtro (el río incluido)
	float fr = franja(uv - dir * avance * fase0 / tam_franja, dir) * peso0
			+ franja(uv + 0.37 - dir * avance * fase1 / tam_franja, dir) * (1.0 - peso0);
	// 22/10: el cruce de las dos fases promedia dos ruidos y casi nunca pasa de 0,62; con el filtro el umbral baja (FILTRO_FRANJAS_UMBRAL) para que haya vetas.
	float um_franja = filtro > 0.5 ? filtro_franjas_umbral : 0.62;
	float franjas = smoothstep(um_franja, um_franja + (filtro > 0.5 ? filtro_franjas_banda : 0.08), fr) * efecto_flujo;
	ce = mix(ce, color_espuma, franjas * 0.32);

	// LECHO (16/10, Pablo: «es translúcida y está bien, pero no hay sensación de profundidad»). No hay un fondo real bajo el agua (la
	// superficie es lo único que se dibuja), así que se finge: el punto del lecho que se ve a través de este píxel está desplazado
	// en la dirección contraria a la mirada tanto más cuanto más profundo es el agua (paralaje). Sobre ese punto se pinta un fondo oscuro
	// y la red de cáusticas (celdas de Voronoi); al mover la cámara el lecho se desliza respecto a la superficie y se lee como profundidad.
	// Pesa más donde el agua es somera/translúcida (ahí se ve el fondo) y casi nada donde ya es opaca; el hielo no lo lleva.
	if (lecho > 0.0 && hielo < 0.5 && filtro < 0.5) {
		vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec2 pl = pm.xz - vw.xz / max(vw.y, 0.35) * vprof_f * prof_lecho;
		vec3 cl = celdas(pl / 0.9 + vec2(TIME * 0.03, -TIME * 0.02));
		float red = 1.0 - smoothstep(0.0, 0.16, cl.y);
		vec3 fondo = mix(color_lecho, color_causticas, red * 0.45);
		float prof_k = smoothstep(0.1, 0.7, vprof_f);                 // sin profundidad no hay lecho que ver (la orilla)
		ce = mix(ce, fondo, lecho * prof_k * (0.45 - 0.25 * hondo));
	}

	// Espuma: manchas de dos ruidos que corren en sentidos opuestos, más abundantes donde la corriente es fuerte.
	vec2 pf0 = pm.xz - dir * avance * fase0 * adveccion_olas;      // la espuma también va con la corriente (dos fases)
	vec2 pf1 = pm.xz - dir * avance * fase1 * adveccion_olas;
	float pmos = mosaico_peso(pm.xz);      // 3/12: espuma sin cuadrícula (agua_mosaico.gdshaderinc)
	float s1 = mix(ruido_sm(pf1 * 0.95 + TIME * vec2(0.09, 0.05), pmos), ruido_sm(pf0 * 0.95 + TIME * vec2(0.09, 0.05), pmos), peso0);
	float s2 = mix(ruido_sm(pf1 * 1.35 - TIME * vec2(0.06, 0.08) + 7.3, pmos), ruido_sm(pf0 * 1.35 - TIME * vec2(0.06, 0.08) + 7.3, pmos), peso0);
	float suma = s1 + s2 - 1.0;
	float rompe = smoothstep(vel_espuma, vel_espuma + 0.9, vel);
	// 16/10 (Pablo): las manchas salían con picos y también en agua quieta. Ahora el borde es un smoothstep (blando, redondeado) y las manchas
	// solo existen donde el agua «lleva algo»: corriente (`rompe`) u ondas (`cresta`). Sin eso el agua queda limpia. Se quita el anillo fino de
	// antes (era un segundo escalón de 0,08 de ancho que dibujaba contornos duros).
	float umbral_m = espuma_manchas - rompe * 0.3;
	float cr_f = filtro > 0.5 ? filtro_crestas : 1.0;     // agua filtro: las crestas de un impacto se ven, pero menos
	float manchas = smoothstep(umbral_m - 0.02, umbral_m + 0.10, suma) * clamp(rompe * 1.6 + cresta * cr_f, 0.0, 1.0);
	manchas *= smoothstep(0.06, 0.2, vprof_f);
	if (filtro > 0.5) {
		manchas *= filtro_manchas;     // agua filtro: sin manchas en el centro salvo donde la corriente rompe fuerte, y discretas
	}
	// Orilla: espuma nítida donde la profundidad (interpolada hasta el borde) es casi cero; se funde con el agua hacia dentro.
	// 13.9 (d): el ruido del borde lo arrastra la corriente (el mismo flow map), y por dentro de la orilla va el menisco: una franja ancha y tenue.
	float borde = ruido_sm(pm.xz * 2.2 - dir * TIME * clamp(vel, 0.0, 2.0) * 0.5 + TIME * 0.2, pmos);
	// 20/10 (b): la franja de espuma respira con el vaivén (±30 % de su ancho a la amplitud por defecto); proporcional a `orilla_mov`.
	float trans = transicion_orilla * (1.0 + 0.3 * v_oleaje * clamp(orilla_mov / 0.02, 0.0, 2.0));
	// 24/10 (bordes EoW) · la línea clara de la orilla ondula despacio (ruido de baja frecuencia en el valor de la profundidad): sigue el contorno pero no es una recta de regla.
	float ondula_linea = (ruido(pm.xz * orilla_linea_escala + vec2(TIME * 0.03, -TIME * 0.02)) - 0.5) * orilla_linea_ruido;
	float linea = 1.0 - smoothstep(0.0, trans, prof_e + (borde - 0.5) * 0.04 + ondula_linea);
	linea *= linea * cerca_orilla * filo_ribera;      // 22/10: la espuma de orilla solo junto al contorno (una lámina somera lejos de él no es espuma)
	float men = (1.0 - smoothstep(trans, trans * 3.5, prof_e)) * menisco * (0.55 + 0.45 * borde) * cerca_menisco;
	// 3/12 (agua_orilla_pared.gdshaderinc): contra una pared vertical no hay menisco ni franja de espuma (salía un marco lechoso); solo una línea de contacto fina.
	float jp = junto_a_pared(pm.xz, lado_trocito);
	linea *= 1.0 - jp;
	men *= 1.0 - jp;
	linea = max(linea, (1.0 - smoothstep(0.0, trans * contacto_ancho, prof_e)) * jp * contacto_luz);
	float espuma = clamp(max(linea, max(manchas * 0.85, cresta * 0.8 * cr_f)), 0.0, 1.0);
	espuma = max(espuma, estela_v(pm.xz) * smoothstep(0.03, 0.12, v_prof) * (1.0 - hielo));     // 3/12: estela en V al vadear (agua_estela.gdshaderinc)
	// CAÍDAS (15/10): donde la superficie se inclina de verdad es una cascada: vetas blancas que bajan por ella; en la BASE (el trocito que
	// tiene un vecino mucho más alto) niebla de espuma que se agita; en el LABIO (el que tiene uno mucho más bajo) un filo de agua rápida.
	float pend_s = 1.0 - clamp(gn.y, 0.0, 1.0);
	// 22/10: y solo si el LECHO baja de verdad ahí (v_caida es pendiente del lecho): el frente de una lámina que se llena inclina la superficie sin ser una cascada.
	float lecho_cae = smoothstep(caida_lecho_min, caida_lecho_min + 0.2, max(v_caida.x, v_caida.y));
	float caida = smoothstep(caida_pend_min, caida_pend_min + 0.3, pend_s) * lecho_cae * caida_fuerza * (1.0 - hielo);
	if (filtro > 0.5 && cortina_geom > 0.5 && caida > caida_descarte) {
		discard;       // 24/10: con lámina vertical de cortina (CODIGO_CORTINA) la superficie muy inclinada de la caída no se dibuja: salía como un cristal pálido delante de la cortina
	}
	vec2 dd = normalize(gn.xz + vec2(0.0001, 0.0));
	float a_traves = dot(pm.xz, vec2(-dd.y, dd.x));       // coordenada a lo ancho de la cortina (las vetas son verticales: corren por pm.y)
	float veta = ruido(vec2(a_traves * 4.0, pm.y * 1.4 + TIME * vel_caida));
	// 22/10 (movimiento): una segunda capa de vetas, más fina y más rápida, que baja desfasada: la cortina se lee como agua que cae y no como un patrón que parpadea.
	float veta2 = ruido(vec2(a_traves * 7.0 + 3.7, pm.y * 2.0 + TIME * vel_caida * caida_veta2_vel));
	float cortina = max(smoothstep(0.50, 0.70, veta), smoothstep(0.56, 0.72, veta2) * caida_veta2) * caida;
	float base_f = smoothstep(0.10, 0.50, v_caida.x) * caida_fuerza * (1.0 - hielo);
	float labio_f = smoothstep(0.10, 0.50, v_caida.y) * caida_fuerza * (1.0 - hielo);
	float niebla = base_f * (0.45 + 0.55 * ruido(pm.xz * 2.4 + vec2(0.0, -TIME * 1.1)));
	vec3 luz_fx = vec3(0.0);        // 24/10: luz que se SUMA a la emisión del agua filtro (cortina, labio, ondas del pie); `(1 - a_x)` la apaga bajo la espuma opaca
	float ondas_pie = 0.0;
	if (filtro > 0.5) {
		// CASCADA EoW (24/10): una cortina translúcida azul con vetas verticales brillantes en TRES capas que bajan a velocidades distintas (la ancha y lenta, la de siempre y la fina y
		// rápida), un labio superior más claro y el agua de detrás visible. Las vetas SUMAN luz (`cortina_luz`); solo una parte es espuma opaca (`cortina_opacidad`).
		float veta3 = ruido(vec2(a_traves * 2.4 + 11.3, pm.y * 0.8 + TIME * vel_caida * caida_veta3_vel));
		float v1 = smoothstep(0.50, 0.70, veta);
		float v2 = smoothstep(0.56, 0.72, veta2) * caida_veta2;
		float v3 = smoothstep(0.50, 0.74, veta3) * caida_veta3;
		// Con lámina de cortina (`cortina_geom`, ver CODIGO_CORTINA) la cortina de la superficie inclinada se apaga: la lámina vertical es la que se ve.
		float caida_s = caida * (1.0 - cortina_geom);
		float vetas = clamp(max(v1, max(v2, v3)) * 0.75 + (v1 + v2 + v3) * 0.15, 0.0, 1.0) * caida_s;
		luz_fx += vec3(0.80, 0.95, 1.0) * vetas * cortina_luz + vec3(0.22, 0.55, 0.85) * caida_s * cortina_velo + vec3(0.88, 0.97, 1.0) * labio_f * cortina_labio;
		// La espuma del PIE (celdas redondeadas que respiran) y las ondas concéntricas; en la cortina misma no hay ondas.
		vec2 fx_pie = efectos_pie(pm.xz);
		ondas_pie = fx_pie.y * (1.0 - caida) * (1.0 - hielo);
		luz_fx += vec3(0.85, 0.97, 1.0) * ondas_pie * onda_pie_luz;
		espuma = clamp(max(max(espuma, vetas * cortina_opacidad), max(max(niebla * 0.35, labio_f * 0.25) * (1.0 - cortina_geom), fx_pie.x * pie_espuma_fuerza * (1.0 - hielo))), 0.0, 1.0);
	} else {
		espuma = clamp(max(espuma, max(cortina * 0.85, max(niebla * 0.9, labio_f * 0.45))), 0.0, 1.0);
	}
	ce = mix(ce, color_espuma, espuma);
	ce = mix(ce, color_espuma, men * 0.45);

	float alfa_agua = mix(alfa_clara, alfa_rio, sqrt(hondo)) + espuma + men * 0.25;   // raíz: una lámina de 0,3 u ya se lee como agua
	float rugosidad = 0.18;
	if (normal_detalle_fuerza > 0.0) {
		// 2/12/2026 (ruinas): RIZADO FINO de la superficie con un mapa de normales de agua (el del pack Lost Cave), dos capas que se cruzan despacio.
		// Inclina la normal (brillo y reflejo) y da un claroscuro suave al color: la lámina deja de ser un cristal plano.
		vec2 d1 = detalle_sm(normal_detalle, pm.xz / normal_detalle_tam + TIME * vec2(0.021, 0.013), pmos);     // 3/12: sin mosaico
		vec2 d2 = detalle_sm(normal_detalle, pm.xz / (normal_detalle_tam * 0.61) + vec2(0.37, 0.11) - TIME * vec2(0.017, -0.011), pmos);
		vec2 dd = (d1 + d2) * normal_detalle_fuerza * (1.0 - hielo);
		nm = normalize(nm + vec3(dd.x, 0.0, dd.y));
		float lz = dot(normalize(vec3(dd.x, 1.0, dd.y)), normalize(vec3(0.45, 1.0, 0.3))) - 0.8743;
		ce += vec3(0.75, 0.90, 1.0) * lz * normal_detalle_luz;
	}
	if (hielo > 0.0) {
		// Facetas: celdas grandes, cada una con su tono y su inclinación (se ve tallado, no liso).
		vec3 fa = celdas(pm.xz / tam_faceta_hielo);
		vec2 incl = vec2(hash(vec2(fa.z * 17.1, 3.3)), hash(vec2(fa.z * 9.7, 5.1))) - 0.5;
		vec3 ni = normalize(vec3(incl.x * 0.9, 1.0, incl.y * 0.9));
		ni = normalize(ni + (gn - vec3(0.0, 1.0, 0.0)) * 2.0);
		float li = clamp(dot(ni, normalize(vec3(0.45, 1.0, 0.3))), 0.0, 1.0);
		vec3 ci = mix(color_hielo_hondo, color_hielo_claro, 0.35 + 0.65 * fa.z);
		ci *= 0.70 + 0.26 * smoothstep(0.5, 1.0, li);
		// Grietas: las finas de siempre (otra malla de celdas, girada, y cortadas por ruido para que no sean una cuadrícula);
		// con el aviso se abren más, se juntan con las aristas de las facetas y todo el hielo se oscurece.
		float pulso = 0.85 + 0.15 * sin(TIME * 13.0);
		vec3 gr = celdas((GIRO_FACETA * pm.xz) / (tam_faceta_hielo * 0.62) + 3.1);
		float corta = smoothstep(0.30 - aviso * 0.25, 0.55 - aviso * 0.25, ruido(pm.xz * 1.4 + 9.0));
		float ancho = 0.035 + aviso * 0.07 * pulso;
		float grieta = (1.0 - smoothstep(ancho, ancho + 0.03, gr.y)) * corta;
		float arista = (1.0 - smoothstep(0.02, 0.05 + aviso * 0.05, fa.y)) * aviso * 0.8;
		ci = mix(ci, color_grieta * (1.0 - 0.2 * aviso), clamp(grieta * 0.75 + arista, 0.0, 1.0));
		ci *= 1.0 - 0.28 * aviso;
		ce = mix(ce, ci, hielo);
		nm = normalize(mix(nm, ni, hielo));
		alfa_agua = mix(alfa_agua, 1.0, hielo);
		rugosidad = mix(rugosidad, 0.12, hielo);
	}

	NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 4.0);
	ce = mix(ce, vec3(0.88, 0.94, 1.0), fres * 0.25);
	float alfa_f = clamp(alfa_agua, 0.0, 1.0);
	v_spec = 1.0;
	if (refraccion > 0.5 || filtro > 0.5) {
		// REFRACCIÓN (agua EoW). Cuánto se deforma el fondo: la INCLINACIÓN de la superficie respecto a la plana (en el espacio de la cámara), por la profundidad (con tope),
		// y nada en la orilla (sin agua que doble) ni en el hielo (es sólido). El desplazamiento está en u de mundo y se pasa a pantalla con la proyección (ortogonal o no).
		float amp = min(max(vprof_f, 0.0), refr_prof_tope) * smoothstep(0.0, refr_orilla, prof_e) * (1.0 - hielo);
		vec2 inc = (VIEW_MATRIX * vec4(nm, 0.0)).xy - (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy;
		vec2 esc = vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]) * 0.5;
		if (PROJECTION_MATRIX[3][3] < 0.5) {
			esc /= max(-VERTEX.z, 0.1);                      // en perspectiva el tamaño en pantalla baja con la distancia
		}
		vec2 uv_r = SCREEN_UV + vec2(inc.x, -inc.y) * refr_fuerza * amp * esc;
		// Fantasmas: lo que hay en el punto desplazado solo se refracta si está DETRÁS del agua (más lejos que ella en la vista) y BAJO su lámina (Y de mundo menor). Si no
		// (un árbol, la chibi, el bloque de la orilla, que quedan por encima o delante) se usa el píxel de siempre. Todo con rampa suave, sin saltos.
		float borde_p = min(min(uv_r.x, 1.0 - uv_r.x), min(uv_r.y, 1.0 - uv_r.y));
		float d_esc = texture(prof_escena, clamp(uv_r, vec2(0.0), vec2(1.0))).r;
		vec4 vp = INV_PROJECTION_MATRIX * vec4(uv_r * 2.0 - 1.0, d_esc, 1.0);
		vp.xyz /= vp.w;
		float detras = (-vp.z) - (-VERTEX.z);                 // > 0: lo del punto desplazado está más lejos que esta superficie de agua
		float bajo = pm.y - (INV_VIEW_MATRIX * vec4(vp.xyz, 1.0)).y;     // > 0: y bajo la lámina
		float bueno = smoothstep(0.0, refr_margen, detras) * smoothstep(0.0, refr_margen, bajo) * smoothstep(0.0, refr_borde, borde_p);
		vec2 uv_f = mix(SCREEN_UV, uv_r, bueno);
		vec3 fondo_r = texture(pantalla, uv_f).rgb;
		if (caus_proy > 0.0) {
			// 3/12: CÁUSTICAS sobre lo que se ve bajo el agua (agua_causticas.gdshaderinc): el punto visto se reconstruye con la profundidad de la escena.
			// La normal sale del punto SIN refractar (la profundidad ahí es continua): con el refractado, los saltos de la refracción entre triángulos
			// daban normales falsas y columnas con la red proyectada de lado (cortes verticales).
			vec4 v0 = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(prof_escena, SCREEN_UV).r, 1.0);
			v0.xyz /= v0.w;
			vec3 geo0 = (INV_VIEW_MATRIX * vec4(v0.xyz, 1.0)).xyz;
			vec3 geo_n = norm_seguro(cross(dFdy(geo0), dFdx(geo0)));
			float delante = smoothstep(0.0, refr_margen, (-v0.z) - (-VERTEX.z));      // solo lo que está detrás de la lámina
			// La red va sobre el punto SIN refractar (geo0): la refracción salta de un trocito a otro y, sobre el refractado, la red salía cortada en columnas.
			// Es LUZ: multiplica el fondo (lo aclara con su propio color) y solo donde lo visto está al sol (luminancia: lo oscuro es sombra).
			float c_luz = causticas_luz(geo0, geo_n, pm.y - geo0.y, nm.xz, TIME) * delante * (1.0 - hielo);
			float c_sol = smoothstep(caus_proy_luz.x, caus_proy_luz.y, dot(fondo_r, vec3(0.299, 0.587, 0.114)));
			vec3 c_sum = caus_proy_color * (c_luz * caus_proy * c_sol);
			fondo_r = fondo_r * (vec3(1.0) + c_sum) + c_sum * caus_proy_suma;      // sobre todo multiplica; un poco de luz sumada para que se lea sobre piedra oscura
		}
		if (filtro > 0.5) {
			// AGUA FILTRO: lo que se ve es el fondo refractado × la transmitancia de Beer de la columna de agua (por canal: el rojo se absorbe antes → turquesa),
			// y solo en lo hondo un poco de color propio (dispersión). La espuma, el menisco y el hielo van encima con su propia opacidad.
			float pf = max(vprof_f, 0.0);
			pf = mix(pf, min(pf, max(bajo, 0.0)), bueno * filtro_tinte_visto);     // banda oscura: la columna es la de lo que se ve (la pared de la orilla queda poco bajo la lámina)
			pf *= mix(1.0, cauce_dens, cauce_f);          // 29/11: más columna aparente en el cauce hondo (1 = nada)
				vec3 trans = exp(-filtro_k * filtro_dens * pf);
			float scat = (1.0 - exp(-pf / filtro_prof_max)) * filtro_opacidad;
			// 22/10 (movimiento): las franjas del flow map también se ven con el filtro (antes solo teñían `ce`, que aquí no se ve): vetas claras y suaves que corren con la corriente.
			// 23/10: la veta ya no mezcla el ALBEDO hacia el blanco (iluminado por el sol y el ambiente salía blanco opaco con solo un 0,4 y tapaba el fondo en parches con borde de
			// trocito); ahora SUMA luz a la emisión (el fondo se sigue viendo debajo) y no pasa del tope `filtro_franjas`.
			float a_franja = franjas * filtro_franjas * smoothstep(0.0, refr_orilla, prof_e) * (1.0 - hielo);
			float a_x = clamp(max(max(max(espuma, men * 0.45), 0.0), hielo), 0.0, 1.0);      // 24/10: la veta ya no mezcla el albedo en ningún agua filtro (en el río salía en manchas blancas opacas): solo suma luz
			vec3 alb_f = filtro_hondo * scat + vec3(0.88, 0.94, 1.0) * fres * filtro_fresnel;
			ALBEDO = mix(alb_f, ce * brillo, a_x);
			// 23/10 (cauce hondo lleno): un lecho de losas oscuras bajo 0,6-1 u de agua salía pizarra apagada (Beer sobre un fondo casi negro); fuera del río se aclara lo que se ve
			// (`filtro_realce`) y se le suma un velo turquesa que crece con la profundidad (`filtro_velo`). Solo en el cauce hondo (cauce_f = 1): el resto queda como estaba.
			vec3 visto = fondo_r * trans * mix(1.0, filtro_realce, cauce_f) + filtro_hondo * filtro_velo * cauce_f * (1.0 - exp(-pf / filtro_prof_max));
			// 24/10 (bordes EoW) · manchas oscuras ORGÁNICAS y redondeadas que se mueven despacio por el fondo que se ve (como sombras de ondas sobre el lecho): dos ruidos de escala
			// distinta con el dominio deformado por otro, para que no sigan las casillas. Más marcadas con algo de agua; la espuma y la cortina (a_x) las tapan.
			vec2 qo = pm.xz * sombra_org_escala;
			vec2 deforma = vec2(ruido(qo * 1.7 + TIME * vec2(0.05, 0.03)), ruido(qo * 1.7 + 7.7 - TIME * vec2(0.04, 0.06))) - 0.5;
			float of1 = ruido(qo + deforma * 1.6 + TIME * vec2(sombra_org_vel, -sombra_org_vel * 0.7));
			float of2 = ruido(qo * 2.3 + deforma * 2.0 + 3.1 - TIME * vec2(sombra_org_vel * 0.8, sombra_org_vel));
			float mancha_o = smoothstep(0.45, 0.56, of1 * 0.7 + of2 * 0.3) * smoothstep(0.08, 0.45, vprof_f) * (1.0 - hielo);
			visto = mix(visto, visto * vec3(0.22, 0.46, 0.58), mancha_o * sombra_org_fuerza);
			// 29/11: profundidad del cauce hondo: oscurecer lo que se ve y una banda de oclusión junto a las paredes (la textura `cauce` vale 0 fuera del foso: 4 muestras a `cauce_borde_ancho` u)
			if (cauce_f > 0.01 && (cauce_oscuro < 0.999 || cauce_borde > 0.001)) {
				vec2 tamc = lado_trocito * vec2(textureSize(cauce, 0));
				float dentro = smoothstep(0.0, 0.2, texture(cauce, (pm.xz + vec2(cauce_borde_ancho, 0.0)) / tamc).r) * smoothstep(0.0, 0.2, texture(cauce, (pm.xz - vec2(cauce_borde_ancho, 0.0)) / tamc).r) * smoothstep(0.0, 0.2, texture(cauce, (pm.xz + vec2(0.0, cauce_borde_ancho)) / tamc).r) * smoothstep(0.0, 0.2, texture(cauce, (pm.xz - vec2(0.0, cauce_borde_ancho)) / tamc).r);
				visto *= mix(1.0, cauce_oscuro, cauce_f) * (1.0 - cauce_borde * cauce_f * (1.0 - dentro)) * mix(1.0, cauce_centro, cauce_f * dentro);
			}
			// 3/12 (modo C, agua_acabado_c.gdshaderinc): lecho teñido, agua somera visible y chispas con sol virtual. c_activo = 0: como siempre.
			vec3 c_fx = vec3(0.0);
			if (c_activo > 0.5) {
				visto = c_visto(visto, pf);
				c_fx = c_chispa_color * c_chispas(pm, nm, pf, TIME) * (1.0 - hielo);
			}
			EMISSION = visto * (1.0 - scat) * (1.0 - a_x) + vec3(0.80, 0.95, 1.0) * a_franja * (1.0 - a_x) + luz_fx * (1.0 - a_x) + c_fx * (1.0 - a_x);
			ALPHA = 1.0;
			v_spec = mix(filtro_espec, 1.0, hielo);
		} else {
		ALBEDO = ce * brillo * alfa_f;
		EMISSION = fondo_r * (1.0 - alfa_f);
		ALPHA = 1.0;
		v_spec = alfa_f;
		}
	} else {
		ALBEDO = ce * brillo;
		ALPHA = alfa_f;
	}
	if (electricidad_activa) {
		vec2 uv_carga = pm.xz / electricidad_extension;
		ivec2 tam_carga = textureSize(electricidad_mapa, 0);
		ivec2 celda_carga = clamp(ivec2(floor(uv_carga * vec2(tam_carga))), ivec2(0), tam_carga - ivec2(1));
		float carga = texelFetch(electricidad_mapa, celda_carga, 0).b;
		if (carga > 0.0) {
			// La celda delimita el peligro. El filtrado redondea el borde por dentro.
			float huella = min(carga, texture(electricidad_mapa, uv_carga).b) * (1.0 - hielo);
			vec2 traza = pm.xz * vec2(2.4, 4.2);
			float pliegue = ruido(pm.xz * 4.3 + vec2(TIME * 1.8, 0.0));
			float veta = abs(ruido(traza + vec2(pliegue, -TIME * 2.2)) - 0.5);
			float hilo = 1.0 - smoothstep(0.018, 0.11, veta);
			ALBEDO *= mix(vec3(1.0), vec3(0.60, 0.65, 0.92), huella);
			EMISSION *= mix(vec3(1.0), vec3(0.52, 0.57, 0.84), huella);
			EMISSION += vec3(0.34, 0.45, 1.0) * huella * (0.13 + 0.48 * hilo);
		}
	}
	ROUGHNESS = rugosidad;
	SPECULAR = 0.5 * v_spec;
	vec4 d_dest = destello_fragmento(pm, nm, prof_e, hielo, espuma, TIME);     // 3/12: destellos de sol (agua_destellos.gdshaderinc)
	v_dest_n = normalize((VIEW_MATRIX * vec4(d_dest.xyz, 0.0)).xyz);
	v_dest = d_dest.w;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float luz = smoothstep(0.0, 1.0, clamp(dot(NORMAL, LIGHT) * contraste, 0.0, 1.0)) * ATTENUATION;
		DIFFUSE_LIGHT += mix(amb_sombra.rgb, vec3(1.0), luz) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), 60.0) * 0.5 * LIGHT_COLOR * ATTENUATION * v_spec;
	SPECULAR_LIGHT += destello_luz(v_dest_n, v_dest, VIEW, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

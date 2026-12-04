

uniform sampler2D datos_a : filter_nearest, repeat_disable;     // lectura anterior de la simulación (R altura, G prof, BA corriente)
uniform sampler2D datos_b : filter_nearest, repeat_disable;     // lectura última
uniform float mezcla = 1.0;                                     // 0 = a, 1 = b (interpola entre dos lecturas)
uniform float minima = 0.05;

uniform vec3 color_somero_est : source_color = vec3(0.44, 0.80, 0.91);
uniform vec3 color_hondo_est : source_color = vec3(0.20, 0.52, 0.80);
uniform vec3 color_espuma : source_color = vec3(0.96, 0.99, 1.0);
uniform float hondura = 1.5;                  // (sin uso desde 13.9: el color y la opacidad salen de prof_clara / prof_rio)
uniform float prof_clara = 0.1;               // 13.9: a esta profundidad (u) el agua es somera: color claro y casi transparente
uniform float prof_rio = 1.4;                 // y a esta, la OPACIDAD llega al río. 16/10 (14.2 d): 0,9 → 1,4 para que el lecho (0,9 u en el río) se vea: con 0,9 la parte honda era opaca (alfa 0,95) y tapaba el fondo
uniform float prof_color = 0.9;               // el COLOR somero→hondo sigue su rampa de siempre (0,9): separado de la opacidad para que ver el fondo no lave el azul
uniform float alfa_clara = 0.2;
uniform float alfa_rio = 0.95;
uniform float menisco = 0.55;                 // fuerza de la franja clara de la orilla
// 15/10 (DIARIO 95) · CORRIENTE DEL RÍO Y CAÍDAS.
uniform sampler2D flujo : filter_nearest, hint_default_black, repeat_disable;   // RG = dirección × tamaño (0-1) de la corriente propia del río, por trocito (`proveedor_flujo`)
uniform float flujo_activo = 0.0;
uniform float vel_rio = 0.9;                  // u/s que se suman a la corriente de la simulación en la dirección del flujo (0 = el río no corre solo)
uniform float avance_flujo = 2.0;             // cuánto avanzan franjas, olas y espuma por ciclo y por u/s de corriente (0,9 → 1,5 → 2,0 el 22/10: con 1,5 iban al 82 % de la corriente; ver AVANCE_FLUJO)
uniform float adveccion_olas = 1.0;           // 0 = las facetas y la espuma no viajan con la corriente
uniform float caida_fuerza = 1.0;             // 0 = sin efecto de cascada
uniform float caida_descarte = 0.45;          // 24/10: caída (0-1) a partir de la cual no se dibuja la superficie inclinada si hay lámina de cortina; la Cueva (Puzle3D, terraza) lo baja para no dejar la «pastilla» clara del borde
uniform float caida_pend_min = 0.12;        // inclinación (1 − normal.y) a partir de la cual la superficie es una caída
uniform float caida_veta2 = 0.7;              // 22/10: fuerza (0-1) de la segunda capa de vetas de la cortina (CAIDA_VETA2)
uniform float caida_veta2_vel = 1.5;          // y su velocidad respecto a la primera (CAIDA_VETA2_VEL)
uniform float caida_lecho_min = 0.08;        // 22/10: y pendiente del LECHO (u/u entre trocitos) a partir de la cual hay caída de verdad (si no, es el frente de una lámina que se llena)
uniform float vel_caida = 2.4;                // velocidad (u/s) de las vetas de la cortina (1,6 → 2,4 el 22/10; ver VEL_CAIDA)
// 24/10 (cascada y bordes estilo Echoes of Wisdom). Constantes con su explicación en GDScript (CAIDA_VETA3…, CORTINA_*, PIE_*, ONDA_PIE_*, ORILLA_LINEA_*, SOMBRA_ORG_*).
uniform float caida_veta3 = 0.55;             // fuerza de la tercera capa de vetas (ancha y lenta) de la cortina
uniform float caida_veta3_vel = 0.8;          // y su velocidad respecto a vel_caida
uniform float cortina_opacidad = 0.38;        // espuma blanca OPACA máxima de las vetas de la cortina con el agua filtro (el resto es luz que deja ver lo de detrás)
uniform float cortina_luz = 0.60;             // luz que SUMAN las vetas de la cortina
uniform float cortina_velo = 0.30;            // velo azul translúcido de la cortina
uniform float cortina_labio = 0.55;           // luz del labio superior de la caída
uniform float cortina_geom = 0.0;             // 1 = hay láminas verticales de cortina (CODIGO_CORTINA): la superficie inclinada no dibuja las suyas
uniform int pies_n = 0;                       // pies de caída detectados (ver `_buscar_caidas`)
uniform vec4 pies[16];                        // por pie: x, z (mundo), y de la charca, salto (u)
uniform vec4 pies_dir[16];                    // por pie: dirección (xz) hacia el agua de la charca (alejándose de la caída), fuerza 0-1, fase 0-1
uniform float pie_espuma_radio = 0.65;        // radio (u) del anillo de espuma alrededor de un pie
uniform float pie_espuma_celda = 0.40;        // tamaño (u) de las celdas de esa espuma
uniform float pie_espuma_resp = 1.6;          // rad/s a los que respira la espuma
uniform float pie_espuma_fuerza = 0.85;       // opacidad máxima de la espuma del pie
uniform float onda_pie_vel = 0.45;            // ciclos por segundo de las ondas concéntricas
uniform float onda_pie_rmax = 1.8;            // radio (u) al que se desvanecen
uniform float onda_pie_ancho = 0.10;          // ancho (u) de una cresta al nacer (crece con el radio)
uniform float onda_pie_luz = 0.9;            // luz que suma una cresta
uniform float orilla_linea_ruido = 0.06;      // irregularidad (profundidad, u) de la línea clara de la orilla; 0 = recta
uniform float orilla_linea_escala = 1.7;      // y su escala (ciclos por u)
uniform float sombra_org_fuerza = 0.85;       // cuánto oscurecen las manchas orgánicas el fondo que se ve a través del agua (0 = nada)
uniform float sombra_org_escala = 0.75;       // su escala (ciclos por u)
uniform float sombra_org_vel = 0.05;          // y lo despacio que se mueven (ciclos por segundo)
uniform sampler2D topes : filter_nearest, hint_default_black, repeat_disable;   // 13.9 (c): Y máxima a la que se dibuja cada trocito (0 = sin tope)
uniform float topes_activos = 0.0;
uniform float bandas = 3.0;                   // escalones entre somero y hondo
uniform float faceta = 0.75;                  // lado de los triángulos de las olas (u)
uniform float altura_ola = 0.32;
uniform float contraste_faceta = 0.2;
uniform float espuma_manchas = 0.5;
uniform float ruido_orilla = 0.11;            // 16/10: cuánto desordena el ruido el contorno del agua (u de profundidad; ~0,3 u de orilla). 0 = recto, como antes
uniform float lecho = 0.5;                    // 16/10: fuerza del LECHO falso (la profundidad que se ve a través del agua); 0 = sin lecho
uniform float prof_lecho = 0.9;               // cuánto se desplaza el lecho por unidad de profundidad (paralaje)
uniform vec3 color_lecho : source_color = vec3(0.16, 0.38, 0.55);     // el fondo visto a través: más oscuro y frío que la arena
uniform vec3 color_causticas : source_color = vec3(0.72, 0.93, 1.0);  // las redes de luz que dibuja el agua sobre el lecho
uniform float filo_ribera = 1.0;
uniform sampler2D electricidad_mapa : hint_default_black, filter_linear, repeat_disable;
uniform float electricidad_extension = 1.0;
uniform bool electricidad_activa = false;
uniform float transicion_orilla = 0.08;       // profundidad (u) en la que la espuma de la orilla se funde con el agua
uniform float orilla_dist_0 = 0.30;           // 22/10: a menos de esta distancia (u) del contorno del agua la espuma y el ruido de borde valen entero…
uniform float orilla_dist_1 = 0.70;           // …y a más de esta, nada (ver ORILLA_DIST_* en GDScript); el menisco usa 1,5 veces estas distancias
uniform float orilla_grad_min = 0.05;         // gradiente mínimo de la profundidad (u/u) al calcular esa distancia: tope de la distancia en agua llana
uniform float vel_espuma = 1.1;               // desde esta corriente (u/s) rompe en espuma
uniform float tam_franja = 0.8;               // tamaño de las franjas de la corriente (u)
uniform float vel_franja = 0.55;              // ciclos por segundo del flow map
uniform float brillo = 1.0;
uniform float contraste = 1.2;
global uniform vec4 amb_sombra;     // lo que llega a la sombra (rgb) y contraste base (a): Ambiente3D

// 22/10 (agua EoW) · REFRACCIÓN. Con `refraccion` = 1 el fondo que se ve a través del agua es la pantalla ya dibujada (lo opaco: el lecho de verdad y los
// bloques bajo la lámina), desplazada por la inclinación de las olas. Para eso el agua pasa a ser «opaca» (ALPHA = 1) y su mezcla por alfa la hace ella misma:
// ALBEDO = color × alfa y EMISSION = fondo × (1 − alfa). Con 0 es el agua de antes, sin leer la pantalla.
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D prof_escena : hint_depth_texture, repeat_disable, filter_nearest;
uniform float refraccion = 0.0;
uniform float refr_fuerza = 0.8;
uniform float refr_prof_tope = 0.6;
uniform float refr_orilla = 0.3;
uniform float refr_margen = 0.05;
uniform float refr_borde = 0.04;
// 22/10 (agua filtro) · ver FILTRO_* en GDScript. filtro = 0: nada de esto se usa.
uniform float filtro = 0.0;
uniform vec3 filtro_k = vec3(1.9, 0.45, 0.30);
uniform float filtro_dens = 1.0;
uniform vec3 filtro_hondo : source_color = vec3(0.06, 0.33, 0.38);
uniform float filtro_prof_max = 1.8;
uniform float filtro_opacidad = 0.45;
uniform float filtro_contraste_faceta = 0.0;
uniform float filtro_suavidad = 0.9;
uniform float filtro_manchas = 0.3;
uniform float filtro_crestas = 0.6;
uniform float filtro_espec = 0.55;
uniform float filtro_fresnel = 0.10;
uniform float filtro_tinte_visto = 1.0;
uniform float filtro_franjas_banda = 0.20;    // 24/10: ancho (valor de ruido) del borde de la veta con el agua filtro (FILTRO_FRANJAS_BANDA)
uniform float filtro_franjas_umbral = 0.62;  // 22/10: valor del ruido de franjas a partir del cual hay veta con el agua filtro (FILTRO_FRANJAS_UMBRAL)
uniform float filtro_franjas = 0.20;       // 22/10: opacidad máxima (0-1) de las franjas de la corriente en el agua filtro (FILTRO_FRANJAS); 23/10: ahora es la luz que suma una veta (emisión)
uniform sampler2D cauce : filter_linear, hint_default_black, repeat_disable;   // 23/10: R = 1 en los trocitos de un cauce hondo abierto/lleno (`_montar_cauce`); 0 en el resto
uniform float filtro_realce = 1.0;          // 23/10: cuánto se aclara el fondo que se ve a través del agua fuera del río (FILTRO_REALCE; 1 = nada)
// 29/11 (PROFUNDIDAD DEL CAUCE HONDO; solo donde `cauce` = 1, por defecto todo igual): `cauce_dens` multiplica la absorción de Beer (más = más oscuro y más azul), `cauce_oscuro` multiplica lo que se ve (1 = nada)
// y `cauce_borde` oscurece una banda pegada a las paredes (oclusión; 0 = nada) de `cauce_borde_ancho` u.
uniform float cauce_dens = 1.0;
uniform float cauce_oscuro = 1.0;
uniform float cauce_borde = 0.0;
uniform float cauce_centro = 1.0;           // 30/11: multiplicador extra de lo que se ve en el CENTRO del foso (< 1 = más oscuro al centro, más claro y transparente junto a las paredes)
uniform float cauce_borde_ancho = 0.55;
uniform float filtro_velo = 0.0;            // y el velo turquesa que se le suma, por profundidad (FILTRO_VELO)
uniform float filtro_flujo_0 = 0.12;        // 23/10: corriente (u/s) a la que empiezan las vetas con el agua filtro (FILTRO_FLUJO_0)…
uniform float filtro_flujo_1 = 0.70;       // …y a la que llevan toda su fuerza (FILTRO_FLUJO_1)
// 22/10 (agua EoW) · TERCERA ESCALA DE OLAS (ver OLA3_* en GDScript). ola3_altura = 0 la apaga.
uniform float ola3_altura = 0.0;
uniform float ola3_k = 1.14;                  // 2π / longitud
uniform float ola3_vel = 0.55;
uniform vec2 ola3_dir = vec2(-0.94, -0.34);
uniform vec2 ola3_dir2 = vec2(0.1, -0.99);
varying float v_spec;                         // cuánto del brillo especular se ve: el alfa del agua con refracción (sin ella el alfa ya lo atenúa al mezclar), 1 sin ella
// 2/12/2026: rizado fino con un mapa de normales de agua (ver el fragment). 0 = apagado (de serie: nada cambia). Lo enciende la maqueta con `ajustar`.
uniform sampler2D normal_detalle : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_detalle_fuerza = 0.0;       // cuánto inclina la normal
uniform float normal_detalle_tam = 2.3;          // u de mundo por repetición del mapa
uniform float normal_detalle_luz = 0.35;         // cuánto claroscuro da al color

// Ondas que reaccionan (11.8): textura de AguaOndas3D, R = altura (u). La pendiente y las crestas salen de ella. Sin ella, quedan a cero.
uniform sampler2D ondas : filter_linear, hint_default_black, repeat_disable;
uniform vec3 ondas_rect = vec3(0.0, 0.0, 1.0);   // x0, z0 y lado (u) de la zona que cubre la textura
uniform float ondas_fuerza = 0.0;                // 0 = sin ondas

// Hielo (11.14): hielo_t por trocito, RGF: R = segundo en que empezó a helarse, G = segundo en que empezó a soltarse (solo cambia al helar o soltar).
// hielo_g es la textura_hielo() tal cual (RG8): su G = lo que le queda al hielo (0-1), que baja sola con el tiempo.
uniform sampler2D hielo_t : filter_nearest, hint_default_black, repeat_disable;
uniform sampler2D hielo_g : filter_nearest, hint_default_white, repeat_disable;
uniform float hielo_activo = 0.0;
uniform float reloj = 0.0;                    // segundos propios del dibujo (los de hielo_t van con este reloj)
uniform float lado_trocito = 0.7667;
uniform float alto_hielo = 0.07;              // cuánto sobresale el hielo del agua (u)
// 20/10 (DIARIO 211) · DOS RETOQUES. Los valores reales los manda GDScript (`BAJADA_LAMINA`, `ORILLA_MOV`); estos son solo por defecto.
uniform float bajada_lamina = 0.08;           // cuánto se baja toda la lámina (u) respecto a lo que dice la simulación, para que los bloques de al lado la sobresalgan
uniform float orilla_mov = 0.02;              // amplitud (u) del vaivén vertical de las casillas de agua que tocan tierra; 0 = quieta
uniform float crece_s = 0.1;                  // lo que tarda un trocito en pasar de agua a hielo una vez le toca
uniform float funde_s = 0.2;                  // y en deshacerse una vez le toca (cada trocito con un retraso al azar de hasta 0,12 s)
uniform float aviso_umbral = 0.15;            // por debajo de este G aparecen las grietas grandes
uniform vec3 color_hielo_claro : source_color = vec3(0.70, 0.84, 0.96);
uniform vec3 color_hielo_hondo : source_color = vec3(0.46, 0.66, 0.88);
uniform vec3 color_grieta : source_color = vec3(0.30, 0.50, 0.76);
uniform float tam_faceta_hielo = 1.3;         // tamaño de las facetas del hielo (u)

varying float v_prof;
varying vec2 v_corr;
varying vec3 v_pos;
varying float v_oleaje;                // -1..1: el vaivén de orilla de este vértice (0 lejos de tierra); el fragmento lo usa para ensanchar la espuma
varying float v_pend;                  // 23/10: pendiente de la profundidad (u/u) de este vértice, suave entre vértices (antes salía de las derivadas de pantalla, constantes por triángulo: parches rectangulares)
const float PEND_NORMAL_MAX = 0.30;       // 24/10: pendiente (u/u) a la que la normal suave de la lámina satura (por debajo se queda igual; ver `g_lim` en el fragmento)
varying vec2 v_grad;                 // 24/10: pendiente de la altura de la superficie (dy/dx, dy/dz) de este vértice; continua entre triángulos (la normal por derivadas de pantalla es plana por triángulo)
varying vec2 v_caida;                // x = cuánto sube el vecino más alto (base de una caída), y = cuánto baja el más bajo (labio); en pendiente (u de altura / u de trocito)
#include "res://presentacion/elementos/agua_destellos.gdshaderinc"     // 3/12: destellos de sol (uniformes destello_*, varyings v_dest y v_dest_n)
#include "res://presentacion/elementos/agua_causticas.gdshaderinc"     // 3/12: cáusticas sobre todo lo sumergido (caus_proy_*)
#include "res://presentacion/elementos/agua_estela.gdshaderinc"        // 3/12: estela en V al vadear (estela_*)
#include "res://presentacion/elementos/agua_acabado_c.gdshaderinc"     // 3/12: acabado C (c_*), apagado por defecto
#include "res://presentacion/elementos/agua_orilla_pared.gdshaderinc"     // 3/12: orilla contra pared (pared_mapa), apagado por defecto

// 24/10 (cortes rectos en las vetas) · El hash de antes (fract(p·(123,34; 456,21)), p += dot(p, p+45,32), fract(p.x·p.y)) amplifica cualquier error de redondeo de 1e-4 en un valor
// del todo distinto, y el mismo vértice de la rejilla del ruido salía distinto según el trozo de código que lo evaluaba (la GPU reordena las sumas y multiplicaciones): el ruido
// tenía saltos de hasta 0,5 en líneas rectas de la rejilla (hasta `ruido(pm.xz * 0,5)` pelado los tenía), que eran los «cortes rectos» de las vetas. Ahora el hash es entero: la
// posición se cuantiza a 1/HASH_CUANTO (a prueba de errores de un ulp) y se mezcla con multiplicaciones y xor desplazados. Mismo rango (0-1) y mismo uso.
const float HASH_CUANTO = 256.0;
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p * HASH_CUANTO + 0.5)));
	uint h = q.x * 1597334673u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h = (h ^ (h >> 13u)) * 3266489917u;
	h = h ^ (h >> 16u);
	return float(h >> 8u) * (1.0 / 16777216.0);
}

// Cuánto hielo hay en un trocito ahora (0-1): crece desde su segundo de inicio y se deshace desde el de fin, cada uno con un retraso propio.
float hielo_f(ivec2 p) {
	ivec2 s = textureSize(hielo_t, 0);
	p = clamp(p, ivec2(0), s - 1);
	vec4 h = texelFetch(hielo_t, p, 0);
	float crece = clamp((reloj - h.r) / crece_s, 0.0, 1.0);
	float funde = clamp((reloj - h.g - hash(vec2(p) * 0.37) * 0.12) / funde_s, 0.0, 1.0);
	return crece * (1.0 - funde);
}

// (hielo, aviso) en un punto del mundo: bilineal entre los cuatro trocitos de alrededor.
vec2 hielo_ab(vec2 xz) {
	vec2 tp = xz / lado_trocito - 0.5;
	ivec2 i0 = ivec2(floor(tp));
	vec2 f = fract(tp);
	ivec2 s = textureSize(hielo_t, 0);
	float h00 = hielo_f(i0);
	float h10 = hielo_f(i0 + ivec2(1, 0));
	float h01 = hielo_f(i0 + ivec2(0, 1));
	float h11 = hielo_f(i0 + ivec2(1, 1));
	float a00 = texelFetch(hielo_g, clamp(i0, ivec2(0), s - 1), 0).g;
	float a10 = texelFetch(hielo_g, clamp(i0 + ivec2(1, 0), ivec2(0), s - 1), 0).g;
	float a01 = texelFetch(hielo_g, clamp(i0 + ivec2(0, 1), ivec2(0), s - 1), 0).g;
	float a11 = texelFetch(hielo_g, clamp(i0 + ivec2(1, 1), ivec2(0), s - 1), 0).g;
	// El aviso se pondera por cuánto hielo hay en cada trocito (un trocito sin hielo no debe contagiar su G).
	float w00 = (1.0 - f.x) * (1.0 - f.y) * h00;
	float w10 = f.x * (1.0 - f.y) * h10;
	float w01 = (1.0 - f.x) * f.y * h01;
	float w11 = f.x * f.y * h11;
	float sw = w00 + w10 + w01 + w11;
	float hielo = sw;
	float g = sw > 0.0001 ? (w00 * a00 + w10 * a10 + w01 * a01 + w11 * a11) / sw : 1.0;
	return vec2(hielo, 1.0 - smoothstep(0.0, aviso_umbral, g));
}

vec4 dato(ivec2 p) {
	ivec2 s = textureSize(datos_a, 0);
	p = clamp(p, ivec2(0), s - 1);
	return mix(texelFetch(datos_a, p, 0), texelFetch(datos_b, p, 0), mezcla);
}

// 22/10 (esquinas) · Lo que el dibujo sabe de UN trocito de simulación. La malla del agua tiene un vértice por trocito Y UNO EXTRA en el centro de cada cuadrito
// (abanico de 4 triángulos, ver `_construir_malla`): el de centro combina los cuatro trocitos de su alrededor con `combina_centro`.
const float MEDIA_DIAGONAL = 0.7071;      // media diagonal de un cuadrito en lados de trocito: lo que hay de un vértice mojado al centro de un cuadrito mixto (donde la profundidad es 0)

struct Troc {
	float y;           // altura de la superficie en el vértice (con hielo, topes y la bajada de la lámina)
	float prof;        // profundidad con signo: negativa en un trocito seco que adopta la de su vecino mojado (la orilla cae entre ambos)
	vec2 corr;         // corriente (simulación + flow map del río)
	float orilla;      // 1 = toca tierra (franja de orilla)
	vec2 caida;        // (base, labio) de una caída, en pendiente del LECHO
	float hielo;       // 0-1
	float mojado;      // 1 = el trocito tiene agua de verdad (g >= minima), 0 = seco
	float pend;        // 23/10: pendiente de la profundidad con signo (u/u) hacia el vecino más distinto; un vecino seco cuenta como −prof (el contorno cae entre ambos)
};

Troc troc(ivec2 p) {
	ivec2 s = textureSize(datos_a, 0);
	vec4 d = dato(p);
	float y = d.r;
	float prof = d.g;
	vec2 corr = d.ba;
	float orilla = 0.0;                              // 1 = casilla de agua con algún vecino seco/tierra (la franja de orilla de 125)
	float pend = 0.0;                                // 23/10: pendiente de la profundidad en este trocito (ver `Troc.pend`)
	if (d.g < minima) {
		// Trocito seco: baja el vértice a la altura del agua vecina (si no, la orilla de tierra más alta lo levantaría y
		// el borde saldría torcido) y su profundidad pasa a NEGATIVA: así el borde del agua cae en medio, entre el último
		// trocito mojado y el primero seco, en vez de pegarse al centro del seco.
		float mejor = -1.0;
		float hs = 0.0;
		vec2 cs = vec2(0.0);
		ivec2 dirs[4] = ivec2[4](ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1));
		for (int k = 0; k < 4; k++) {
			vec4 n = dato(p + dirs[k]);
			if (n.g >= minima && n.g > mejor) {
				mejor = n.g;
				hs = n.r;
				cs = n.ba;
			}
		}
		if (mejor > 0.0) {
			orilla = 1.0;              // 20/10: este vértice seco que adopta el agua vecina ES la orilla
			y = hs;                    // 13.9: a ras del agua vecina (la pared vertical baja desde aquí; ver `_reconstruir_paredes`)
			prof = -mejor;
			pend = mejor / (MEDIA_DIAGONAL * lado_trocito);
			corr = cs;
		} else {
			prof = -1.0;
		}
	}
	if (flujo_activo > 0.5 && prof > 0.0) {
		corr += texelFetch(flujo, clamp(p, ivec2(0), s - 1), 0).rg * vel_rio;     // la corriente propia del río (cae a cero hacia las orillas)
	}
	if (d.g >= minima) {
		// 23/10: pendiente de la profundidad hacia el vecino más distinto. Un vecino seco cuenta como el contorno a una media diagonal (el centro del cuadrito mixto tiene profundidad 0);
		// así sale lo mismo que daba el gradiente del triángulo junto a una orilla recta, pero continuo entre triángulos.
		ivec2 dir3[4] = ivec2[4](ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1));
		for (int k = 0; k < 4; k++) {
			vec4 n3 = dato(p + dir3[k]);
			pend = max(pend, n3.g >= minima ? abs(n3.g - d.g) / lado_trocito : d.g / (MEDIA_DIAGONAL * lado_trocito));
		}
	}
	float base_c = 0.0;
	float labio_c = 0.0;
	if ((caida_fuerza > 0.0 || orilla_mov > 0.0) && d.g >= minima) {
		ivec2 dir2[4] = ivec2[4](ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1));
		for (int k = 0; k < 4; k++) {
			vec4 n2 = dato(p + dir2[k]);
			if (n2.g >= minima) {
				// 22/10: desnivel del LECHO (R - G = altura − profundidad), no de la superficie. Una lámina que se llena tiene escalones de superficie
				// entre trocitos llenos y vacíos sobre un lecho llano, y eso no es una cascada (antes salía niebla blanca de base en todo el frente).
				float dy = ((n2.r - n2.g) - (d.r - d.g)) / lado_trocito;
				base_c = max(base_c, dy);
				labio_c = max(labio_c, -dy);
			} else {
				orilla = 1.0;
			}
		}
	}
	float hf = 0.0;
	if (hielo_activo > 0.5) {
		hf = hielo_f(p);
		y += alto_hielo * hf;                          // el hielo sobresale un poco: se ve una losa, no una mancha
	}
	if (topes_activos > 0.5) {
		float tp = texelFetch(topes, clamp(p, ivec2(0), s - 1), 0).r;
		if (tp > 0.0) {
			y = min(y, tp);
		}
	}
	// 20/10 (a): la lámina baja un margen fijo. Se limita a la mitad de la profundidad para que una lámina fina no atraviese su lecho;
	// con el agua llena (prof > 2·bajada) la bajada es siempre `bajada_lamina`, igual en pozo, canal y estanque. Va al final, después
	// de los topes y del hielo, para que todo lo que se dibuja baje a la vez. `_reconstruir_paredes` aplica la misma cuenta a la cima de la pared.
	y -= min(bajada_lamina, 0.5 * abs(prof));
	return Troc(y, prof, corr, orilla, vec2(base_c, labio_c), hf, d.g >= minima ? 1.0 : 0.0, pend);
}

// Vértice de CENTRO de un cuadrito: combina sus cuatro trocitos. Si el cuadrito mezcla agua y seco, su profundidad es 0 (el contorno del agua pasa por el
// centro: las esquinas, convexas o cóncavas, quedan cuadradas y sin el chaflán que dejaba un triángulo vacío según la diagonal); altura, corriente, orilla,
// caída y hielo salen de los trocitos mojados. Si los cuatro son iguales (todos mojados o todos secos), es la media de los cuatro.
Troc combina_centro(Troc a, Troc b, Troc c, Troc d) {
	float n = a.mojado + b.mojado + c.mojado + d.mojado;
	float w_a = n > 0.5 && n < 3.5 ? a.mojado : 1.0;           // en un cuadrito mixto solo cuentan los mojados; si no, los cuatro
	float w_b = n > 0.5 && n < 3.5 ? b.mojado : 1.0;
	float w_c = n > 0.5 && n < 3.5 ? c.mojado : 1.0;
	float w_d = n > 0.5 && n < 3.5 ? d.mojado : 1.0;
	float k = 1.0 / (w_a + w_b + w_c + w_d);
	Troc r;
	r.y = (a.y * w_a + b.y * w_b + c.y * w_c + d.y * w_d) * k;
	r.corr = (a.corr * w_a + b.corr * w_b + c.corr * w_c + d.corr * w_d) * k;
	r.caida = (a.caida * w_a + b.caida * w_b + c.caida * w_c + d.caida * w_d) * k;
	r.hielo = (a.hielo * w_a + b.hielo * w_b + c.hielo * w_c + d.hielo * w_d) * k;
	r.orilla = (a.orilla + b.orilla + c.orilla + d.orilla) * 0.25;     // la media de los cuatro: el vaivén del centro sigue al de sus esquinas (con el máximo salían facetas brillantes)
	r.prof = (a.prof * w_a + b.prof * w_b + c.prof * w_c + d.prof * w_d) * k;
	r.pend = (a.pend * w_a + b.pend * w_b + c.pend * w_c + d.pend * w_d) * k;
	if (n > 0.5 && n < 3.5) {
		r.prof = 0.0;
		r.orilla = 1.0;
	}
	r.mojado = n > 0.5 ? 1.0 : 0.0;
	return r;
}

// 24/10 (cortes por trocito) · Corriente (simulación + flow map del río) en un punto del mundo, CONTINUA: bilineal entre los cuatro trocitos de alrededor con pesos suavizados
// (3t²−2t³, pendiente cero en cada centro: sin quiebros al cruzar de un trocito a otro). Solo cuentan los trocitos con agua (un seco no arrastra la corriente a cero);
// si ninguno de los cuatro tiene, se usa la de los vértices (`respaldo`). Antes la corriente del fragmento era la interpolada entre vértices, lineal por triángulo: con la
// dirección de un trocito a otro distinta, las vetas y la espuma cambiaban de golpe en el borde del trocito.
vec2 corriente_suave(vec2 xz, vec2 respaldo) {
	vec2 tp = xz / lado_trocito - 0.5;
	ivec2 i0 = ivec2(floor(tp));
	vec2 f = fract(tp);
	f = f * f * (3.0 - 2.0 * f);
	ivec2 s = textureSize(datos_a, 0);
	vec2 suma = vec2(0.0);
	float peso = 0.0;
	for (int k = 0; k < 4; k++) {
		ivec2 o = ivec2(k % 2, k / 2);
		ivec2 p = i0 + o;
		float w = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
		vec4 d = dato(p);
		if (d.g >= minima) {
			vec2 c = d.ba;
			if (flujo_activo > 0.5) {
				c += texelFetch(flujo, clamp(p, ivec2(0), s - 1), 0).rg * vel_rio;
			}
			suma += c * w;
			peso += w;
		}
	}
	return peso > 0.0001 ? suma / peso : respaldo;
}


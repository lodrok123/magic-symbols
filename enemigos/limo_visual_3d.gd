class_name LimoVisual3D
extends Node3D
## ASPECTO del limo elemental (E1, prototipo hecho por código, 27/10). Solo se ve y se anima: sin IA ni combate.
##
## LIMO DE TINTA VIVA (rediseño decidido por Pablo el 8/12/2026; el prototipo anterior era una gelatina con un núcleo oscuro).
## Una gota de gelatina clara, casi transparente y blanco lechosa, más ancha que alta, con la base aplastada e irregular. Dentro
## lleva un TRAZO DE PINCEL de tinta (nodo «Trazo»): una pincelada gruesa en espiral, ~1,2 vueltas que se abren desde el centro,
## con cerdas de pincel seco y el final que se afina, que se ve a través de la gelatina. En el centro del remolino, el NÚCLEO
## («Nucleo»): una gota de tinta más densa que late y destella. Dos ojos ovalados con un brillo y una boquita fruncida en la cara
## delantera (+Z, la que mira a la cámara del juego); burbujitas que suben.
##
## El color vive en el trazo: `cargar("fuego")` cambia su COLOR y su DIBUJO (fuego: lenguas de llama rojas y naranjas; agua: ola
## de borde festoneado y espuma, con la paleta del agua del mundo `agua_paleta.gd`; tierra: trazo roto en manchas con grano y
## grietas; hielo: ramitas de escarcha; rayo: zigzag; viento: cintas dobles; tiempo: solo el color), con un fundido de ~0,35 s
## como `_carga`. La gelatina solo toma un poco del color (`TINTE_CUERPO`). `congelar(true)` la vuelve un cubo de hielo y la
## tinta se queda quieta y apagada; `dividir()` la parte en dos limos pequeños; el GRANDE espesa y satura el trazo.
##
## Dibujo: el cuerpo es un shader TRANSLÚCIDO sin escribir profundidad (`depth_draw_never`); trazo y núcleo van antes
## (`render_priority` 3 y 4) POR ENCIMA del velo de gelatina (para que no lo blanquee) y de las burbujas (2); ojos y boca (5) van encima de todo,
## ENCIMA del velo, y se leen. Origen del nodo: el suelo, en el centro de la base.

signal salto_terminado
signal dividido(hijos: Array)
signal crecio(tamano: float)

const TAMANO_PEQUENO: float = 0.6
const TAMANO_NORMAL: float = 1.0
const TAMANO_GRANDE: float = 1.6                 ## un limo que recibe OTRA VEZ su elemento absorbe y crece (pequeño → normal → grande)
const T_CRECER: float = 0.7

const ALTO: float = 0.6                          ## alto total en reposo (u)
const ANCHO: float = 1.0
const PROFUNDO: float = 0.9
const ESCALA_CUERPO: Vector3 = Vector3(ANCHO, 0.72, PROFUNDO)   ## sobre una esfera de radio 0,5: 1,0 × 0,72 × 0,9 con la base recortada (≈0,6 de alto)
const PLANO_BASE: float = -0.34                  ## y local (esfera de radio 0,5) donde se aplasta la base
const CASILLA: float = 2.3
const ALTO_SALTO: float = 0.9
const T_PREPARA: float = 0.18
const T_AIRE: float = 0.5
const T_CAE: float = 0.24
const T_DIVIDE: float = 0.32
## Cara: tamaño de los ojos (multiplica 0,10 × 0,15 u) y altura sobre la esfera (y local, radio 0,5). Pablo la quiere más grande y alta que en el concepto.
const ESCALA_OJOS: float = 1.3
const ALTO_CARA: float = 0.32
const SEPARACION_OJOS: float = 0.165
const ALTO_BOCA: float = 0.25
const N_BURBUJAS: int = 5
const RADIO_NUCLEO: float = 0.06                 ## radio de la gota de tinta (u de esfera)
const RADIO_NUCLEO_GRANDE: float = 0.08           ## ≈ 26 % del ancho en el grande
const DETRAS_NUCLEO: float = 0.03                ## cuánto queda el núcleo por detrás del plano del trazo (u locales; más = más hondo en la gelatina)

# --- AJUSTES DEL LIMO DE TINTA VIVA (Pablo puede tocarlos) ---------------------------------------------------------------
## Color de la tinta neutra. Parte de la tinta del juego (pigmento «azul arcano», `nucleo/tinta.gd`, el color de la barra de tinta) y lo
## acerca al añil/violeta del concepto para que no se confunda con el agua (turquesa).
const COLOR_TINTA_JUEGO: Color = Color(0.30, 0.55, 1.0)
const COLOR_ANIL: Color = Color(0.30, 0.25, 0.62)
const ANIL_MEZCLA: float = 0.6                   ## 0 = azul de la tinta del juego, 1 = añil puro
const OSCURECER_NUCLEO: float = 0.7             ## 0..1: cuánto más oscura que la tinta es la gota del núcleo (neutro)
const TINTE_CUERPO: float = 0.3                  ## 0..1: cuánto color de elemento toma la gelatina (el color vive en el trazo)
const TINTE_CUERPO_MUERTE: float = 0.85          ## ídem tras `tenir_muerte` (el carbón o el hielo sí tiñen el cuerpo entero)
const TRAZO_ANCHO: float = 0.2                   ## grosor de la pincelada en u de esfera (en el grande se multiplica por 1 + TRAZO_ESPESOR_GRANDE)
const TRAZO_ESPESOR_GRANDE: float = 0.3          ## cuánto más ancho es el trazo del limo grande (0,3 = +30 %)
const TRAZO_VUELTAS: float = 1.2                 ## vueltas del remolino (1,0 = una «C» casi cerrada)
const TRAZO_CENTRO: Vector2 = Vector2(0.0, 0.03) ## centro del remolino (x, y locales de la esfera de radio 0,5; los ojos están por encima de y = 0,2)
const TRAZO_RADIOS: Vector2 = Vector2(0.41, 0.34) ## radio exterior del remolino en x e y (elipse: la gelatina es más ancha que alta)
const TRAZO_RADIO_INI: float = 0.3              ## fracción del radio exterior donde arranca el trazo (cerca del núcleo)
const TRAZO_ANGULO_INI: float = 3.49             ## ángulo (rad) donde arranca; 3,49 ≈ 200° = a la izquierda y algo abajo. El trazo gira en sentido horario
const TRAZO_PROFUNDIDAD: float = 0.8            ## 0..1: cuánto de hondo (respecto a la superficie de la esfera) va el trazo; 1 = pegado a la piel
const TRAZO_MARGEN: float = 2.2                  ## la cinta es MARGEN × el ancho: el hueco para el grande, las lenguas de llama y la espuma
const TRAZO_SEGMENTOS: int = 72
const TRAZO_FLUJO: float = 0.45                  ## velocidad a la que fluye la tinta por el trazo (u de recorrido por segundo)
const TRAZO_VAIVEN: float = 0.012                ## amplitud (u locales) del leve vaivén del trazo dentro de la gelatina
const TRAZO_CERDAS: float = 1.0                  ## 0..1,5: lo marcadas que son las cerdas del pincel seco en los bordes
const TRAZO_OPACIDAD: float = 1.0
const T_FUNDIDO_TRAZO: float = 0.35              ## s del fundido entre el dibujo viejo y el nuevo al teñirse (igual que `_carga`)
## Patrón de dibujo del trazo por elemento (0 = neutro/solo color). La demo usa fuego, agua y tierra.
const PATRONES: Dictionary = {"": 0, "fuego": 1, "agua": 2, "tierra": 3, "hielo": 4, "rayo": 5, "viento": 6, "tiempo": 0}
const PALETA_AGUA = preload("res://presentacion/vfx/toy/agua_paleta.gd")   ## la paleta del agua del mundo (turquesa)

const CODIGO_TRAZO: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;
uniform float patron_ant = 0.0;     // dibujo que se va (0 neutro, 1 fuego, 2 agua, 3 tierra, 4 hielo, 5 rayo, 6 viento)
uniform float patron_nue = 0.0;     // dibujo que llega
uniform float fundido = 1.0;        // 0 = todo el dibujo viejo ... 1 = todo el nuevo
uniform vec4 color_ant : source_color = vec4(0.3, 0.4, 0.8, 1.0);
uniform vec4 color2_ant : source_color = vec4(0.5, 0.6, 0.95, 1.0);
uniform vec4 color_nue : source_color = vec4(0.3, 0.4, 0.8, 1.0);
uniform vec4 color2_nue : source_color = vec4(0.5, 0.6, 0.95, 1.0);
uniform float tt = 0.0;             // reloj propio: se para al congelarse
uniform float fase = 0.0;           // cuánto ha fluido la tinta a lo largo del trazo
uniform float longitud = 2.0;       // largo de la cinta en u (para que las cerdas no se estiren)
uniform float grande = 0.0;         // 0..1: el limo grande espesa y satura el trazo
uniform float espesor_grande = 0.45;
uniform float congelado = 0.0;
uniform float cerdas = 1.0;
uniform float opacidad = 0.95;
uniform float vaiven = 0.012;
uniform float destello = 0.0;       // 0..1: el trazo brilla al absorber
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
varying float lim;
void vertex() {
	lim = length(VERTEX.xy) / 0.5;                       // 0 en el centro de la cara, 1 en el contorno de la esfera
	float w = sin(tt * 1.5 + UV.x * 6.0);
	VERTEX.y += w * vaiven;
	VERTEX.x += cos(tt * 1.2 + UV.x * 5.0) * vaiven * 0.6;
}
// Un dibujo del trazo: devuelve color y alfa. s = a lo largo (0..1), d = a lo ancho (-1..1, 0 = eje).
vec4 pinta(float p, float s, float d, vec3 c1, vec3 c2) {
	float sf = s * longitud - fase;
	float taper = (0.5 + 0.5 * smoothstep(0.0, 0.22, s)) * (1.0 - 0.9 * pow(smoothstep(0.55, 1.0, s), 1.3));
	float hw = 0.45 * taper * (1.0 + espesor_grande * grande);
	float a = 0.0;
	vec3 col = c1;
	if (p < 0.5) {
		// NEUTRO: pincelada de tinta con cerdas de pincel seco en el borde y el final que se afina.
		float bris = vn(vec2(sf * 2.0, d * 14.0));
		float borde = hw + (bris - 0.5) * 0.4 * cerdas * (0.45 + 0.55 * smoothstep(0.25, 1.0, s));
		a = smoothstep(borde, borde - 0.14, abs(d));
		float seco = smoothstep(0.5, 1.0, s) * cerdas;
		float hueco = vn(vec2(sf * 1.4, d * 34.0));
		a *= smoothstep(seco * 0.8, seco * 0.8 + 0.2, hueco + 0.2);
		float dens = vn(vec2(sf * 3.0, d * 9.0));
		col = mix(c1, c2, clamp(smoothstep(0.0, 1.0, abs(d) / max(hw, 0.05)) * 0.3 + (1.0 - dens) * 0.3, 0.0, 1.0));
	} else if (p < 1.5) {
		// FUEGO: el borde del trazo son lenguas de llama que suben y parpadean; rojos y naranjas, nunca amarillo.
		// Pocas lenguas, grandes y puntiagudas: una por tramo, con altura propia que parpadea; rojo en la base, naranja en la punta.
		float k = sf * 2.2 + 0.35 * sin(tt * 2.0 + sf);
		float idx = floor(k);
		float tri = 1.0 - abs(fract(k) * 2.0 - 1.0);
		float alto = 0.4 + 0.6 * vn(vec2(idx * 3.7, tt * 3.2));
		float lengua = pow(tri, 1.4) * alto;
		float borde = hw * 0.55 + lengua * 1.0 * mix(0.35, 1.0, smoothstep(0.0, 0.2, s)) * (1.0 - 0.7 * smoothstep(0.85, 1.0, s));
		a = smoothstep(borde, borde - 0.07, abs(d));
		float punta = clamp((abs(d) - hw * 0.25) / max(borde - hw * 0.25, 0.05), 0.0, 1.0);
		col = mix(c2, c1, smoothstep(0.0, 0.7, punta));
		col *= 1.0 + 0.15 * vn(vec2(sf * 5.0, tt * 3.0));
	} else if (p < 2.5) {
		// AGUA: el trazo se curva como una ola; borde festoneado con espuma y nubecillas.
		float dd = d - 0.28 * sin(sf * 4.0 + tt * 1.6);
		float fest = pow(abs(sin(sf * 8.0 + tt * 0.8)), 0.6);
		float borde = hw * 0.85 + 0.17 * fest;
		a = smoothstep(borde, borde - 0.12, abs(dd));
		float espuma = smoothstep(borde - 0.24, borde - 0.02, abs(dd));
		float burbuja = step(0.78, vn(vec2(sf * 16.0, dd * 14.0 + tt * 0.8)));
		col = mix(c1, c2, 0.35 + 0.4 * (1.0 - abs(dd) / max(borde, 0.05)));
		col = mix(col, vec3(0.96, 0.99, 1.0), clamp(espuma * 0.85 + burbuja * 0.5 * a, 0.0, 1.0));
	} else if (p < 3.5) {
		// TIERRA: trazo roto en manchas, con grano de pincel seco y grietas.
		float m = vn(vec2(sf * 3.2, d * 3.0 + 7.0));
		float tramo = smoothstep(0.26, 0.34, m);
		float borde = hw + (vn(vec2(sf * 8.0, d * 8.0)) - 0.5) * 0.34;
		a = smoothstep(borde, borde - 0.08, abs(d)) * tramo;
		float g = vn(vec2(sf * 46.0, d * 18.0));                                 // grano suave: ruido interpolado, sin cuadritos
		a *= 1.0 - 0.45 * smoothstep(0.55, 0.8, vn(vec2(sf * 30.0 + 9.0, d * 12.0)));
		float cr = vn(vec2(sf * 6.0, d * 6.0));
		float grieta = 1.0 - smoothstep(0.0, 0.05, abs(cr - 0.5));
		col = mix(c1, c2, clamp(g * 0.5 + 0.25 + (1.0 - abs(d) / max(hw, 0.05)) * 0.2, 0.0, 1.0));
		col = mix(col, c1 * 0.45, grieta * 0.85);
	} else if (p < 4.5) {
		// HIELO: tronco fino con ramitas de escarcha.
		float nucleo = smoothstep(hw * 0.5, hw * 0.5 - 0.1, abs(d));
		float x = fract(sf * 4.0);
		float dist = abs(abs(d) - (0.12 + x * 0.8));
		float ramita = smoothstep(0.1, 0.03, dist) * (1.0 - x) * step(0.1, taper);
		a = max(nucleo, ramita * 0.95);
		col = mix(c1, c2, clamp(ramita + 0.3, 0.0, 1.0));
	} else if (p < 5.5) {
		// RAYO: el trazo hace zigzag, con un halo.
		float tri = abs(fract(sf * 3.0) - 0.5) * 4.0 - 1.0;
		float jit = (h21(vec2(floor(sf * 3.0), floor(tt * 10.0))) - 0.5) * 0.2;
		float dz = d - tri * 0.35 - jit;
		float nucleo = smoothstep(hw * 0.42, hw * 0.42 - 0.1, abs(dz));
		float halo = smoothstep(hw * 1.1, 0.0, abs(dz)) * 0.35;
		a = max(nucleo, halo);
		col = mix(c1, c2, nucleo);
	} else {
		// VIENTO: dos cintas finas que se enroscan.
		float o = sin(sf * 3.0 + tt * 1.2) * 0.12;
		float a1 = smoothstep(0.2, 0.09, abs(d - 0.38 - o));
		float a2 = smoothstep(0.2, 0.09, abs(d + 0.38 - o * 0.7));
		a = max(a1, a2) * step(0.12, taper);
		col = mix(c1, c2, 0.5 * a2);
	}
	// extremos: arranca y acaba suave
	a *= smoothstep(0.0, 0.04, s) * (1.0 - smoothstep(0.94, 1.0, s));
	return vec4(col, clamp(a, 0.0, 1.0));
}
void fragment() {
	float s = UV.x;
	float d = (UV.y - 0.5) * 2.0;
	vec4 A = pinta(patron_ant, s, d, color_ant.rgb, color2_ant.rgb);
	vec4 B = pinta(patron_nue, s, d, color_nue.rgb, color2_nue.rgb);
	float alfa = mix(A.a, B.a, fundido);
	vec3 col = mix(A.rgb * A.a, B.rgb * B.a, fundido) / max(alfa, 0.001);
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(lum), col, 1.0 + 0.2 * grande);                       // el grande, más saturado
	col = mix(col, vec3(lum) * 0.8 + vec3(0.12, 0.17, 0.26), 0.65 * congelado);   // en el hielo, apagado y desaturado
	col += vec3(0.5) * destello;
	// Va POR ENCIMA del velo pero «dentro»: se atenúa y oscurece hacia el contorno de la esfera.
	float fr = clamp(lim, 0.0, 1.2);
	col *= 1.0 - 0.15 * fr;
	ALBEDO = clamp(col, 0.0, 1.0);
	ALPHA = alfa * opacidad * (1.0 - 0.4 * congelado) * (1.0 - 0.6 * smoothstep(0.8, 1.15, fr));
}
"""

const CODIGO_NUCLEO: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded;
uniform vec4 color : source_color = vec4(0.2, 0.24, 0.32, 1.0);
uniform float emision = 0.0;
void fragment() {
	vec3 n = normalize(NORMAL);
	float f = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.2);
	float luz = smoothstep(0.86, 0.96, dot(n, normalize(vec3(-0.45, 0.55, 0.7))));   // punto de luz propio: la gota brilla
	ALBEDO = color.rgb * (0.85 + 0.15 * n.y) + color.rgb * emision + vec3(0.85) * luz;
	ALPHA = mix(1.0, 0.0, f);                                           // borde suave: más transparente en el contorno
}
"""

const CODIGO_GELATINA: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform vec4 color_elemento : source_color = vec4(0.6, 0.8, 1.0, 1.0);
uniform float carga = 0.0;        // 0 blanco lechoso ... 1 teñido del elemento
uniform float aplastar = 0.0;     // 0..1: temblor de gelatina (golpe)
uniform float congelado = 0.0;    // 0 gelatina ... 1 cubo de hielo
uniform float intensidad = 0.0;   // 0..1: el limo GRANDE tiñe más fuerte
uniform float tinte_cuerpo = 0.3; // 0..1: cuánto de `carga` llega a la gelatina (el color vive en el trazo)
uniform float plano = -0.34;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);   // tarea H: color del destello de un golpe (el del elemento aclarado)
uniform float flash_fuerza = 0.0;                                      // 0..1: cuánto se tiñe y brilla; baja sola a 0 en T_FLASH
varying vec3 pos_c;
varying vec3 pos_l;
void vertex() {
	vec3 v = VERTEX;
	vec3 a = abs(v);
	float m = max(max(a.x, a.y), a.z);
	vec3 cubo = v / max(m, 0.0001) * 0.5;
	vec3 ncubo = vec3(0.0, 0.0, sign(v.z));
	if (a.x >= a.y && a.x >= a.z) { ncubo = vec3(sign(v.x), 0.0, 0.0); }
	else if (a.y >= a.z) { ncubo = vec3(0.0, sign(v.y), 0.0); }
	// gelatina: base aplastada, algo más ancha y con un ruido muy suave para que no sea perfecta
	float f = smoothstep(plano + 0.2, plano, v.y);
	float r = sin(v.x * 9.0 + 1.3) * sin(v.z * 8.0 + 0.4) * 0.03 + sin(v.x * 3.0 - v.z * 4.0) * 0.02;
	vec3 g = v;
	g.xz *= 1.0 + 0.12 * f + r * f * 2.5;
	vec3 ng = NORMAL;
	if (v.y <= plano) { ng = vec3(0.0, -1.0, 0.0); }
	g.y = max(g.y, plano);
	g.xz += aplastar * 0.045 * sin(TIME * 38.0 + v.y * 14.0 + v.x * 6.0) * vec2(1.0, 0.8);
	pos_c = cubo;
	pos_l = v;
	VERTEX = mix(g, cubo, congelado);
	NORMAL = normalize(mix(ng, ncubo, congelado));
}
void fragment() {
	vec3 n = normalize(NORMAL);
	float fres = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.2);
	float grosor = 1.0 - fres;                                     // más grueso hacia el centro
	vec3 leche_borde = vec3(0.97, 0.98, 1.0);
	vec3 leche_hondo = vec3(0.84, 0.89, 0.96);                      // gelatina clara: que se lea el trazo de dentro
	vec3 el = color_elemento.rgb * (1.0 + 0.18 * intensidad);
	float cg = carga * tinte_cuerpo;
	vec3 borde = mix(leche_borde, mix(el, vec3(1.0), 0.35 - 0.15 * intensidad), cg * (0.8 + 0.15 * intensidad));
	vec3 hondo = mix(leche_hondo, el, cg * (0.9 + 0.1 * intensidad));                  // dispersión: más color donde hay más gelatina
	vec3 col = mix(borde, hondo, pow(grosor, 1.3));
	float alfa = mix(0.12, 0.85, fres);
	// hielo: azul pálido, más opaco, aristas claras y grietas
	vec3 hielo_h = mix(vec3(0.62, 0.86, 0.98), el, carga * 0.35);
	vec3 hielo_b = vec3(0.90, 0.98, 1.0);
	vec3 chielo = mix(hielo_h, hielo_b, fres);
	float e = smoothstep(0.43, 0.49, abs(pos_c.x)) + smoothstep(0.43, 0.49, abs(pos_c.y)) + smoothstep(0.43, 0.49, abs(pos_c.z));
	float arista = clamp(e - 1.0, 0.0, 1.0);
	float grieta = smoothstep(0.93, 1.0, abs(sin(pos_l.x * 17.0 + pos_l.y * 11.0) * sin(pos_l.z * 14.0 - pos_l.y * 9.0)));
	chielo = mix(chielo, vec3(1.0), arista * 0.8 + grieta * 0.25);
	col = mix(col, chielo, congelado);
	alfa = mix(alfa, mix(0.62, 0.95, max(fres, arista)), congelado);
	col = mix(col, flash_color.rgb, 0.85 * flash_fuerza);
	alfa = mix(alfa, 0.95, flash_fuerza);
	ALBEDO = col;
	ALPHA = alfa;
	ROUGHNESS = mix(0.14, 0.05, congelado);
	SPECULAR = 0.9;
	vec3 L = normalize(vec3(-0.35, 0.65, 0.7));                     // brillo pequeño de ventana, en el espacio de la cámara
	float h = pow(max(dot(n, normalize(L + normalize(VIEW))), 0.0), 90.0);
	EMISSION = col * 0.15 + vec3(h) * 0.85 + vec3(arista * 0.25 * congelado) + flash_color.rgb * flash_fuerza * 1.2;
}
"""

## Elemento con el que está teñido («» = neutro). `tamano`: 1,0 normal, 0,6 pequeño.
var elemento: String = ""
var tamano: float = 1.0:
	set(v):
		tamano = v
		_tam_mostrado = v
		if _escala != null:
			_escala.scale = Vector3.ONE * v
## 0 = gelatina, 1 = bloque de hielo (animado).
var congelado: float = 0.0
var hijos: Array = []                            ## los limos pequeños de la última `dividir()`
var material_cuerpo: ShaderMaterial = null
var en_salto: bool = false

var _escala: Node3D = null                       ## aplica `tamano`
var _squash: Node3D = null                       ## aplasta y estira desde el suelo
var _cuerpo: MeshInstance3D = null
var _nucleo: MeshInstance3D = null
var _mat_nucleo: ShaderMaterial = null
var material_trazo: ShaderMaterial = null         ## shader de la pincelada de tinta (uniforms `patron_nue`, `color_nue`, `grande`…; lo leen las pruebas)
var _trazo: MeshInstance3D = null
var _trz_patron_ant: int = 0
var _trz_patron_nue: int = 0
var _trz_c_ant: Array = [Color.WHITE, Color.WHITE]   ## [principal, secundario] del dibujo que se va
var _trz_c_nue: Array = [Color.WHITE, Color.WHITE]   ## ídem del que llega
var _trz_fund: float = 1.0                        ## 0..1: fundido entre el dibujo viejo y el nuevo
var _trz_tiempo: float = 0.0                      ## reloj del trazo: se detiene al congelarse
var _trz_longitud: float = 2.0
var _muerte: float = 0.0                          ## 1 tras `tenir_muerte`: el cuerpo entero toma el color
var _cara: Node3D = null
var _ojos: Array[Node3D] = []
var _boca: MeshInstance3D = null
var _burbujas: Array[MeshInstance3D] = []
var _datos_burbuja: Array[Vector4] = []          ## x, z, velocidad, fase
var _t: float = 0.0
var _cong_obj: float = 0.0
var _carga: float = 0.0
var _carga_obj: float = 0.0
var _estado: String = "reposo"
var _te: float = 0.0
var _origen: Vector3 = Vector3.ZERO
var _dir: Vector3 = Vector3.ZERO
var _sq: float = 1.0
var _sx: float = 1.0
var _sz: float = 1.0
var _temblor: float = 0.0
var _lado: Vector3 = Vector3.ZERO
var _desde: Vector3 = Vector3.ZERO
var _tam_mostrado: float = 1.0                  ## tamaño que se ve (anima el crecimiento hacia `tamano`)
var _tam_ini: float = 1.0
var _crec_te: float = -1.0                       ## <0 = no está creciendo
var _pulso_te: float = -1.0                      ## pulso de absorción del grande
var _destello: float = 0.0                       ## el núcleo destella al absorber
const T_FLASH: float = 0.25                      ## s que tarda el destello del cuerpo (golpe) en bajar de 1 a 0
var _flash_color: Color = Color.WHITE            ## color del destello del cuerpo
var _flash_fuerza: float = 0.0                   ## 1 al golpear, baja a 0 en T_FLASH
var _g: float = 0.0                              ## 0..1: cuánto «grande» se ve (cejas, ojos, núcleo, respiración)
var _cejas: Array[MeshInstance3D] = []
var _sep_hijos: float = 0.9
var _salto_dist: float = CASILLA                 ## E1 (28/10): u que avanza el salto en curso (el limo de combate la recorta contra las paredes)
var _salto_alto: float = 1.0                     ## × ALTO_SALTO
var _salto_prep: float = T_PREPARA               ## s agachado antes de saltar (la acometida se agacha más: es su aviso)
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2710
	_construir()
	tamano = tamano
	if elemento != "":
		cargar(elemento)
	_aplicar_forma()


# ---------------------------------------------------------------------------------------------------------------------
#  Construcción
# ---------------------------------------------------------------------------------------------------------------------

func _construir() -> void:
	_escala = Node3D.new()
	_escala.name = "Escala"
	add_child(_escala)
	_squash = Node3D.new()
	_squash.name = "Aplaste"
	_escala.add_child(_squash)

	var sh := Shader.new()
	sh.code = CODIGO_GELATINA
	material_cuerpo = ShaderMaterial.new()
	material_cuerpo.shader = sh
	material_cuerpo.set_shader_parameter("color_elemento", Pulso3D.COLOR_BASE)
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 56
	esf.rings = 28
	_cuerpo = MeshInstance3D.new()
	_cuerpo.name = "Cuerpo"
	_cuerpo.mesh = esf
	_cuerpo.material_override = material_cuerpo
	_cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_squash.add_child(_cuerpo)

	_construir_trazo()

	# Núcleo: gota de tinta densa en el centro del remolino (se dibuja antes que el velo de gelatina, encima del trazo).
	var en := SphereMesh.new()
	en.radius = 0.5
	en.height = 1.0
	en.radial_segments = 32
	en.rings = 16
	var shn := Shader.new()
	shn.code = CODIGO_NUCLEO
	_mat_nucleo = ShaderMaterial.new()
	_mat_nucleo.shader = shn
	_mat_nucleo.render_priority = 4                               # por ENCIMA del velo (cuerpo 0, burbujas 2, trazo 3) y por debajo de ojos y boca (5)
	_nucleo = MeshInstance3D.new()
	_nucleo.name = "Nucleo"
	_nucleo.mesh = en
	_nucleo.material_override = _mat_nucleo
	_nucleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cuerpo.add_child(_nucleo)

	_construir_cara()
	_construir_burbujas()


## Profundidad (z local de la esfera de radio 0,5) del plano del trazo en (x, y): sigue la curvatura de la gelatina, metido hacia dentro.
func _z_trazo(x: float, y: float) -> float:
	return sqrt(maxf(0.25 - x * x - y * y, 0.01)) * TRAZO_PROFUNDIDAD


## Tinta neutra: la de la barra de tinta del juego, acercada al añil.
func _tinta_neutra() -> Color:
	return COLOR_TINTA_JUEGO.lerp(COLOR_ANIL, ANIL_MEZCLA)


## Colores [principal, secundario] del trazo de un elemento. Fuego: rojos y naranjas (nunca amarillo); agua: la paleta del agua del mundo;
## el resto, el color de su runa (`Pulso3D.COLORES`).
func _colores_trazo(p_elem: String) -> Array:
	match p_elem:
		"fuego":
			return [Color(0.98, 0.40, 0.07), Color(0.70, 0.07, 0.06)]
		"agua":
			return [PALETA_AGUA.HONDO, PALETA_AGUA.SOMERO]
		"tierra":
			var t: Color = Pulso3D.color_de("tierra")
			return [t.darkened(0.45), t.lightened(0.05)]
		"":
			var n: Color = _tinta_neutra()
			return [Color.from_hsv(n.h, 0.95, 0.34), Color.from_hsv(n.h + 0.02, 0.85, 0.52)]   # añil saturado y oscuro, como tinta
		_:
			var c: Color = Pulso3D.color_de(p_elem)
			return [c, c.lightened(0.4)]


## Cinta de la pincelada: sigue una espiral elíptica de ~1,2 vueltas desde el centro hacia fuera, metida en la esfera y más hacia +Z;
## UV: x a lo largo (0 = arranque junto al núcleo, 1 = el final que se afina), y a lo ancho (0,5 = el eje). El ancho de la pincelada y
## el dibujo los pone el shader; la malla solo da el hueco (`TRAZO_MARGEN`).
func _construir_trazo() -> void:
	var pts: Array[Vector3] = []
	var n: int = TRAZO_SEGMENTOS
	for i in n + 1:
		var t: float = float(i) / n
		var ang: float = TRAZO_ANGULO_INI - t * TRAZO_VUELTAS * TAU
		var r: float = lerpf(TRAZO_RADIO_INI, 1.0, pow(t, 0.85))
		var x: float = TRAZO_CENTRO.x + cos(ang) * r * TRAZO_RADIOS.x
		var y: float = TRAZO_CENTRO.y + sin(ang) * r * TRAZO_RADIOS.y
		pts.append(Vector3(x, y, _z_trazo(x, y)))
	var medio: float = TRAZO_ANCHO * TRAZO_MARGEN * 0.5
	var vs := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ns := PackedVector3Array()
	var idx := PackedInt32Array()
	_trz_longitud = 0.0
	for i in n + 1:
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, n)]
		var tg: Vector3 = (b - a).normalized()
		var nor: Vector3 = Vector3(pts[i].x, pts[i].y, pts[i].z / TRAZO_PROFUNDIDAD).normalized()
		var lado: Vector3 = tg.cross(nor).normalized()
		var rloc: float = Vector2(pts[i].x - TRAZO_CENTRO.x, pts[i].y - TRAZO_CENTRO.y).length()
		var med_i: float = minf(medio, rloc * 0.7)   # junto al núcleo la cinta nace estrecha: más ancha que el radio del giro se pliega y dibuja rayos
		vs.append(pts[i] - lado * med_i)
		vs.append(pts[i] + lado * med_i)
		ns.append(nor)
		ns.append(nor)
		var u: float = float(i) / n
		uvs.append(Vector2(u, 0.0))
		uvs.append(Vector2(u, 1.0))
		if i < n:
			_trz_longitud += pts[i].distance_to(pts[i + 1])
			var k: int = i * 2
			idx.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sh := Shader.new()
	sh.code = CODIGO_TRAZO
	material_trazo = ShaderMaterial.new()
	material_trazo.shader = sh
	material_trazo.render_priority = 3                              # por ENCIMA del velo de gelatina y de las burbujas (2); ojos y boca (5) quedan encima
	material_trazo.set_shader_parameter("longitud", _trz_longitud)
	material_trazo.set_shader_parameter("espesor_grande", TRAZO_ESPESOR_GRANDE)
	material_trazo.set_shader_parameter("cerdas", TRAZO_CERDAS)
	material_trazo.set_shader_parameter("opacidad", TRAZO_OPACIDAD)
	material_trazo.set_shader_parameter("vaiven", TRAZO_VAIVEN)
	var cn: Array = _colores_trazo("")
	_trz_c_ant = cn.duplicate()
	_trz_c_nue = cn.duplicate()
	_trazo = MeshInstance3D.new()
	_trazo.name = "Trazo"
	_trazo.mesh = malla
	_trazo.material_override = material_trazo
	_trazo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cuerpo.add_child(_trazo)
	_trazo_subir_uniforms()


## Pasa al shader el estado del dibujo (patrones, colores y fundido).
func _trazo_subir_uniforms() -> void:
	material_trazo.set_shader_parameter("patron_ant", float(_trz_patron_ant))
	material_trazo.set_shader_parameter("patron_nue", float(_trz_patron_nue))
	material_trazo.set_shader_parameter("color_ant", _trz_c_ant[0])
	material_trazo.set_shader_parameter("color2_ant", _trz_c_ant[1])
	material_trazo.set_shader_parameter("color_nue", _trz_c_nue[0])
	material_trazo.set_shader_parameter("color2_nue", _trz_c_nue[1])
	material_trazo.set_shader_parameter("fundido", _trz_fund)


## Empieza el fundido hacia el dibujo de `p_elem` (si ya es ese, no hace nada: repetir el elemento no reinicia el dibujo).
func _trazo_tenir(p_elem: String) -> void:
	var p: int = int(PATRONES.get(p_elem, 0))
	var c: Array = _colores_trazo(p_elem)
	if p == _trz_patron_nue and c[0].is_equal_approx(_trz_c_nue[0]) and c[1].is_equal_approx(_trz_c_nue[1]):
		return
	_trz_patron_ant = _trz_patron_nue
	_trz_c_ant = _trz_c_nue.duplicate()
	_trz_patron_nue = p
	_trz_c_nue = c
	_trz_fund = 0.0


## Salta el fundido (un hijo de `dividir` nace ya con el dibujo del padre).
func _trazo_fijar() -> void:
	_trz_patron_ant = _trz_patron_nue
	_trz_c_ant = _trz_c_nue.duplicate()
	_trz_fund = 1.0


func _comp() -> Vector3:
	return Vector3(1.0 / ESCALA_CUERPO.x, 1.0 / ESCALA_CUERPO.y, 1.0 / ESCALA_CUERPO.z)


## Pega algo a la superficie de la esfera (radio 0,5) en (x, y) locales, mirando hacia fuera.
func _sobre_superficie(x: float, y: float, fuera: float) -> Transform3D:
	var z: float = sqrt(maxf(0.25 - x * x - y * y, 0.01))
	var n := Vector3(x, y, z).normalized()
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z) + n * fuera)   # sin girar: el cuerpo es anisótropo y un giro sesgaría los ojos


func _construir_cara() -> void:
	_cara = Node3D.new()
	_cara.name = "Cara"
	_cuerpo.add_child(_cara)
	var comp := _comp()
	var mat_ojo := StandardMaterial3D.new()
	mat_ojo.albedo_color = Color(0.03, 0.04, 0.08, 1.0)
	mat_ojo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_ojo.roughness = 0.2
	mat_ojo.render_priority = 5
	var mat_brillo := StandardMaterial3D.new()
	mat_brillo.albedo_color = Color(1, 1, 1, 1)
	mat_brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_brillo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_brillo.render_priority = 6
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 20
	esf.rings = 10
	for lado in [-1.0, 1.0]:
		var raiz := Node3D.new()
		raiz.name = "Ojo"
		raiz.transform = _sobre_superficie(lado * SEPARACION_OJOS, ALTO_CARA, -0.012)
		_cara.add_child(raiz)
		var o := MeshInstance3D.new()
		o.mesh = esf
		o.material_override = mat_ojo
		o.scale = Vector3(0.10, 0.15, 0.06) * ESCALA_OJOS * comp
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(o)
		var b := MeshInstance3D.new()
		b.mesh = esf
		b.material_override = mat_brillo
		b.scale = Vector3(0.030, 0.034, 0.02) * ESCALA_OJOS * comp
		b.position = Vector3(-0.02 * ESCALA_OJOS, 0.045 * ESCALA_OJOS, 0.03) * comp
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(b)
		_ojos.append(raiz)
	# Cejas (solo el grande): trazos oscuros inclinados hacia dentro, ceño enfadado.
	var caja := BoxMesh.new()
	for lado in [-1.0, 1.0]:
		var c := MeshInstance3D.new()
		c.name = "Ceja"
		c.mesh = caja
		c.material_override = mat_ojo
		var tf := _sobre_superficie(lado * (SEPARACION_OJOS - 0.005), ALTO_CARA + 0.085, 0.004)
		tf.basis = Basis(Vector3.BACK, lado * 0.42)      # el extremo de dentro más bajo
		c.transform = tf
		c.scale = Vector3(0.0, 0.0, 0.0)
		c.visible = false
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cara.add_child(c)
		_cejas.append(c)
	# Boca: textura pintada en un quad pegado a la superficie.
	var mb := StandardMaterial3D.new()
	mb.albedo_texture = _textura_boca()
	mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mb.render_priority = 5
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.5)
	_boca = MeshInstance3D.new()
	_boca.name = "Boca"
	_boca.mesh = q
	_boca.material_override = mb
	_boca.transform = _sobre_superficie(0.0, ALTO_BOCA, 0.004)
	_boca.scale = Vector3(0.20, 0.10, 1.0) * ESCALA_OJOS * comp
	_boca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cara.add_child(_boca)


## Boquita fruncida: un óvalo pequeño y oscuro, como una «o» (legible a la distancia de la cámara del juego).
func _textura_boca() -> ImageTexture:
	var w: int = 128
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for py in range(h):
		for px in range(w):
			var x: float = (float(px) / (w - 1) - 0.5) / 0.17
			var y: float = (float(py) / (h - 1) - 0.5) / 0.36
			var r: float = sqrt(x * x + y * y)                     # óvalo pequeño: boquita fruncida en «o»
			var aro: float = clampf(1.0 - absf(r - 0.85) / 0.35, 0.0, 1.0)
			var dentro: float = clampf((0.85 - r) / 0.1, 0.0, 1.0) * 0.85
			var a: float = maxf(aro, dentro)
			if a > 0.0:
				img.set_pixel(px, py, Color(0.16, 0.06, 0.12, clampf(a * 1.6, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _construir_burbujas() -> void:
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 12
	esf.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.95, 1.0, 0.28)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.95, 1.0)
	mat.emission_energy_multiplier = 0.12
	mat.render_priority = 2
	var comp := _comp()
	for i in N_BURBUJAS:
		var m := MeshInstance3D.new()
		m.mesh = esf
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var r: float = _rng.randf_range(0.02, 0.038)
		m.scale = Vector3.ONE * r * 2.0 * comp
		_cuerpo.add_child(m)
		_burbujas.append(m)
		var d := Vector4(_rng.randf_range(-0.28, 0.28), _rng.randf_range(-0.22, 0.22), _rng.randf_range(0.05, 0.11), _rng.randf() * TAU)
		_datos_burbuja.append(d)
		m.position = Vector3(d.x, _rng.randf_range(-0.18, 0.28), d.y)


# ---------------------------------------------------------------------------------------------------------------------
#  Órdenes
# ---------------------------------------------------------------------------------------------------------------------

## Tiñe hacia el color del elemento («» = neutro, blanco lechoso).
func cargar(p_elemento: String) -> void:
	var nuevo: String = p_elemento if Pulso3D.COLORES.has(p_elemento) else ""
	# El MISMO elemento otra vez: absorbe y crece (el grande solo palpita).
	var repite: bool = nuevo != "" and nuevo == elemento and _carga_obj > 0.5
	elemento = nuevo
	_carga_obj = 1.0 if elemento != "" else 0.0
	if elemento != "" and material_cuerpo != null:
		material_cuerpo.set_shader_parameter("color_elemento", Pulso3D.color_de(elemento))
	_muerte = 0.0
	if material_trazo != null:
		_trazo_tenir(elemento)
	if repite and _squash != null:
		if tamano < TAMANO_GRANDE - 0.01:
			crecer()
		else:
			_pulso_te = 0.0
			_destello = 1.0


## Absorbe y crece un escalón (pequeño 0,6 → normal 1,0 → grande 1,6). Se encoge un instante, se infla con rebote elástico y se asienta.
func crecer() -> void:
	if tamano >= TAMANO_GRANDE - 0.01:
		_pulso_te = 0.0
		_destello = 1.0
		return
	_tam_ini = _tam_mostrado
	tamano = TAMANO_NORMAL if tamano < 0.8 else TAMANO_GRANDE   # fija el tamaño final y reinicia lo mostrado
	_tam_mostrado = _tam_ini
	_crec_te = 0.0
	_destello = 1.0
	crecio.emit(tamano)


func esta_grande() -> bool:
	return tamano >= 1.5


## Cuánto color de elemento lleva ahora (0..1).
func carga_actual() -> float:
	return _carga


func congelar(b: bool = true) -> void:
	_cong_obj = 1.0 if b else 0.0


func esta_congelado() -> bool:
	return _cong_obj > 0.5


## Salto de una casilla (2,3 u) hacia `dir` (en el plano horizontal): se aplasta, se estira en el aire y se aplasta al caer.
## E1 (28/10): `distancia` (u), `alto` (× ALTO_SALTO) y `prepara` (s agachado) para el limo de combate: el grande salta un 30 % más y la acometida se agacha más rato.
func saltar(dir: Vector3, distancia: float = CASILLA, alto: float = 1.0, prepara: float = T_PREPARA) -> void:
	if _estado == "salto":
		return
	dir.y = 0.0
	_dir = dir.normalized() if dir.length() > 0.001 else Vector3.FORWARD
	_origen = position
	_salto_dist = maxf(distancia, 0.0)
	_salto_alto = alto
	_salto_prep = maxf(prepara, 0.01)
	_estado = "salto"
	_te = 0.0
	en_salto = true



## E1: corta el salto donde esté (lo han golpeado, congelado o empujado): vuelve al suelo en su sitio, sin la caída.
func cancelar_salto() -> void:
	if _estado != "salto":
		return
	position.y = _origen.y
	_estado = "golpe"
	_te = 0.0
	en_salto = false


## Tarea H: `color` y `fuerza` son el destello del cuerpo (el color del elemento que lo golpea; `fuerza` 0 = sin destello). Sin argumentos: destello blanco.
func golpe(color: Color = Color.WHITE, fuerza: float = 1.0) -> void:
	_flash_color = color
	_flash_fuerza = clampf(fuerza, 0.0, 1.0)
	if material_cuerpo != null:
		material_cuerpo.set_shader_parameter("flash_color", _flash_color)
		material_cuerpo.set_shader_parameter("flash_fuerza", _flash_fuerza)
	if _estado == "salto" or _estado == "dividir":
		return
	_estado = "golpe"
	_te = 0.0


## Tarea E3 (1/11): la muerte por elemento tiñe el cuerpo de `color` (carbón del fuego, azul claro del hielo): el tinte del elemento (`color_elemento`) pasa a ser éste y la carga sube a 1.
func tenir_muerte(color: Color) -> void:
	if material_cuerpo != null:
		material_cuerpo.set_shader_parameter("color_elemento", color)
	_muerte = 1.0
	if material_trazo != null:                            # la tinta también se vuelve del color de la muerte (mismo dibujo, otro color)
		_trz_patron_ant = _trz_patron_nue
		_trz_c_ant = _trz_c_nue.duplicate()
		_trz_c_nue = [color.darkened(0.15), color.lightened(0.2)]
		_trz_fund = 0.0
	_carga_obj = 1.0


## Se estira en horizontal y se parte en dos limos un escalón más pequeños (grande → 2 normales, normal → 2 pequeños de 0,6; un pequeño no se divide) que salen a los lados. Los hijos son hermanos (hijos del
## mismo padre); nacen ocultos y aparecen cuando el original acaba de estirarse. Devuelve los hijos.
func dividir() -> Array:
	if _estado == "dividir" or _estado == "dividido":
		return hijos
	if tamano < 0.8:                                 # un pequeño ya no se divide: solo encaja el golpe
		golpe()
		return []
	var tam_hijo: float = TAMANO_NORMAL if esta_grande() else TAMANO_PEQUENO
	_estado = "dividir"
	_te = 0.0
	_lado = global_transform.basis.x.normalized() if is_inside_tree() else Vector3.RIGHT
	hijos = []
	var padre: Node = get_parent()
	for s in [-1.0, 1.0]:
		var h := LimoVisual3D.new()
		h.tamano = tam_hijo
		h.elemento = elemento
		if padre != null:
			padre.add_child(h)
		else:
			add_child(h)
		h.position = position + _lado * s * 0.2 if padre != null else _lado * s * 0.2
		h.visible = false
		h._estado = "oculto"
		h._desde = h.position
		h._lado = _lado * s
		h._sep_hijos = 0.9 * maxf(1.0, tamano)
		h._carga = _carga
		h._carga_obj = _carga_obj
		h._trazo_fijar()                                 # nace con el mismo dibujo, sin fundido
		hijos.append(h)
	return hijos


## Vuelve a la forma normal tras una división (el original reaparece, por si se quiere reutilizar).
func reunir() -> void:
	for h in hijos:
		if is_instance_valid(h):
			(h as Node).queue_free()
	hijos = []
	_squash.visible = true
	_estado = "reposo"


# ---------------------------------------------------------------------------------------------------------------------
#  Animación
# ---------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _squash == null:
		return
	_t += delta
	_te += delta
	_g = move_toward(_g, 1.0 if esta_grande() else 0.0, delta / 0.3)
	_destello = move_toward(_destello, 0.0, delta / 0.5)
	_flash_fuerza = move_toward(_flash_fuerza, 0.0, delta / T_FLASH)
	_animar_tamano(delta)
	congelado = move_toward(congelado, _cong_obj, delta / 0.45)
	_carga = move_toward(_carga, _carga_obj, delta / 0.35)
	_temblor = 0.0
	_sx = 1.0
	_sz = 1.0
	var desplaza_x: float = 0.0
	match _estado:
		"reposo":
			_sq = 1.0 + lerpf(0.04, 0.05, _g) * sin(_t * TAU * lerpf(0.8, 0.6, _g)) * (1.0 - congelado)   # el grande respira más lento y más hondo
			_sx = 1.0 / sqrt(_sq)
			_sz = _sx
		"salto":
			_animar_salto()
		"golpe":
			var k: float = _te
			_sq = 1.0 - 0.45 * exp(-5.0 * k) * cos(k * 22.0)
			_sx = 1.0 / sqrt(_sq)
			_sz = _sx
			_temblor = exp(-4.0 * k)
			desplaza_x = sin(k * 70.0) * 0.03 * exp(-5.0 * k)
			if k > 0.7:
				_estado = "reposo"
		"dividir":
			_animar_dividir()
		"sale":
			var k2: float = clampf(_te / 0.42, 0.0, 1.0)
			var e: float = 1.0 - pow(1.0 - k2, 3.0)
			position = _desde + _lado * _sep_hijos * e
			_sq = 0.75 + 0.25 * e + 0.12 * sin(k2 * PI * 2.0) * (1.0 - k2)
			_sx = 1.0 / sqrt(_sq)
			_sz = _sx
			if k2 >= 1.0:
				_estado = "reposo"
		_:
			pass
	_squash.scale = Vector3(_sx, _sq, _sz)
	_squash.position.x = desplaza_x
	_aplicar_forma()
	_animar_burbujas(delta)
	_animar_nucleo()
	material_cuerpo.set_shader_parameter("carga", _carga)
	material_cuerpo.set_shader_parameter("congelado", congelado)
	material_cuerpo.set_shader_parameter("aplastar", _temblor)
	material_cuerpo.set_shader_parameter("flash_color", _flash_color)
	material_cuerpo.set_shader_parameter("flash_fuerza", _flash_fuerza)
	material_cuerpo.set_shader_parameter("tinte_cuerpo", lerpf(TINTE_CUERPO, TINTE_CUERPO_MUERTE, _muerte))
	_animar_trazo(delta)


## La tinta fluye por el trazo (se para al congelarse), el dibujo se funde con el nuevo y el trazo espesa y satura si el limo es grande.
func _animar_trazo(delta: float) -> void:
	_trz_fund = move_toward(_trz_fund, 1.0, delta / T_FUNDIDO_TRAZO)
	_trz_tiempo += delta * (1.0 - congelado)
	material_trazo.set_shader_parameter("tt", _trz_tiempo)
	material_trazo.set_shader_parameter("fase", _trz_tiempo * TRAZO_FLUJO)
	material_trazo.set_shader_parameter("grande", _g)
	material_trazo.set_shader_parameter("congelado", congelado)
	material_trazo.set_shader_parameter("destello", 0.35 * _destello)
	_trazo_subir_uniforms()


## Tamaño que se ve: crecimiento elástico (se encoge ~0,1 s, se infla pasándose un ~12 % y se asienta) y pulso de absorción del grande.
func _animar_tamano(delta: float) -> void:
	var factor: float = 1.0
	if _crec_te >= 0.0:
		_crec_te += delta
		var s0: float = _tam_ini * 0.9
		if _crec_te < 0.1:
			_tam_mostrado = lerpf(_tam_ini, s0, _crec_te / 0.1)
		elif _crec_te < T_CRECER:
			var u: float = (_crec_te - 0.1) / (T_CRECER - 0.1)
			var p: float = 1.0 - exp(-3.27 * u) * cos(2.5 * PI * u)      # pico ~+27 % del salto = ~+12 % sobre el tamaño final
			_tam_mostrado = s0 + (tamano - s0) * p
		else:
			_tam_mostrado = tamano
			_crec_te = -1.0
	if _pulso_te >= 0.0:
		_pulso_te += delta
		factor += 0.08 * sin(PI * clampf(_pulso_te / 0.4, 0.0, 1.0))
		if _pulso_te >= 0.4:
			_pulso_te = -1.0
	_escala.scale = Vector3.ONE * _tam_mostrado * factor


func _animar_salto() -> void:
	if _te < _salto_prep:
		var k: float = _te / _salto_prep
		_sq = lerpf(1.0, lerpf(0.62, 0.55, _g), k * k)
		_temblor = 0.35 * k if _salto_prep > T_PREPARA * 1.5 else 0.0          # la acometida tiembla mientras se agacha: va a saltar fuerte
	elif _te < _salto_prep + T_AIRE:
		var u: float = (_te - _salto_prep) / T_AIRE
		var h: float = ALTO_SALTO * _salto_alto * lerpf(1.0, 0.6, _g) * 4.0 * u * (1.0 - u)
		position = _origen + _dir * _salto_dist * u + Vector3(0.0, h, 0.0)
		_sq = lerpf(0.62, 1.32, u / 0.25) if u < 0.25 else lerpf(1.32, 0.92, (u - 0.25) / 0.75)
	elif _te < _salto_prep + T_AIRE + T_CAE:
		var k2: float = (_te - _salto_prep - T_AIRE) / T_CAE
		position = _origen + _dir * _salto_dist
		_sq = 1.0 - lerpf(0.4, 0.55, _g) * exp(-4.0 * k2) * cos(k2 * TAU * 0.9)
		_temblor = lerpf(0.25, 0.6, _g) * (1.0 - k2)
	else:
		position = _origen + _dir * _salto_dist
		_sq = 1.0
		_estado = "reposo"
		en_salto = false
		salto_terminado.emit()
	_sx = 1.0 / sqrt(_sq)
	_sz = _sx


func _animar_dividir() -> void:
	var k: float = clampf(_te / T_DIVIDE, 0.0, 1.0)
	var e: float = k * k
	_sx = lerpf(1.0, 1.75, e)
	_sq = lerpf(1.0, 0.62, e)
	_sz = lerpf(1.0, 0.8, e)
	_temblor = e * 0.6
	if _te >= T_DIVIDE and not hijos.is_empty() and not (hijos[0] as Node3D).visible:
		for h in hijos:                                      # los hijos aparecen y salen a los lados mientras el original se deshace
			if is_instance_valid(h):
				var hv: LimoVisual3D = h
				hv.visible = true
				hv._estado = "sale"
				hv._te = 0.0
		dividido.emit(hijos)
	if _te >= T_DIVIDE:
		var f: float = clampf((_te - T_DIVIDE) / 0.16, 0.0, 1.0)
		_sx *= lerpf(1.0, 0.3, f)
		_sq *= lerpf(1.0, 0.2, f)
		_sz *= lerpf(1.0, 0.3, f)
		if f >= 1.0:
			_squash.visible = false
			_estado = "dividido"


## Forma del cuerpo y de lo que lleva dentro según `congelado` (el cubo es más alto y se apoya en y = −0,5 local).
func _aplicar_forma() -> void:
	var c: float = congelado
	var s: Vector3 = ESCALA_CUERPO.lerp(Vector3(0.9, 0.95, 0.9), c)
	_cuerpo.scale = s
	var fondo: float = lerpf(PLANO_BASE, -0.5, c)
	_cuerpo.position = Vector3(0.0, -fondo * s.y, 0.0)
	# La cara avanza hasta la cara del cubo y los ojos se abren («sorprendidos»).
	_cara.position = Vector3(0.0, 0.0, 0.06 * c)
	for o in _ojos:
		o.scale = Vector3.ONE * (1.0 + 0.18 * c) * (1.0 - 0.1 * _g)      # el grande, con los ojos algo más pequeños, se ve más masivo
	var comp := Vector3(1.0 / s.x, 1.0 / s.y, 1.0 / s.z)
	for ce in _cejas:
		ce.visible = _g > 0.02
		ce.scale = Vector3(0.15, 0.034, 0.03) * ESCALA_OJOS * comp * _g


func _animar_burbujas(delta: float) -> void:
	var v: float = 1.0 - congelado
	for i in _burbujas.size():
		var d: Vector4 = _datos_burbuja[i]
		var p: Vector3 = _burbujas[i].position
		p.y += d.z * delta * v * (1.0 + (5.0 if _crec_te >= 0.0 else 0.0))      # al crecer suben rápido
		if p.y > 0.3:
			p.y = -0.2
			d.x = _rng.randf_range(-0.28, 0.28)
			d.y = _rng.randf_range(-0.22, 0.22)
			_datos_burbuja[i] = d
		p.x = d.x + sin(_t * 1.3 + d.w) * 0.02
		p.z = d.y
		_burbujas[i].position = p


## El núcleo late a ~1 Hz y toma el color del elemento, más saturado que el cuerpo.
func _animar_nucleo() -> void:
	var late: float = 0.5 + 0.5 * sin(_t * TAU * 1.0)
	var neutro: Color = Color.from_hsv(_tinta_neutra().h, 0.95, 1.0 - OSCURECER_NUCLEO + 0.1)     # la gota de tinta densa, saturada y oscura
	var base: Color = neutro
	if elemento != "":
		var ce: Color = (_trz_c_nue[0] as Color) if _muerte < 0.5 else Pulso3D.color_de(elemento)   # el núcleo toma el color del trazo (el del agua, el turquesa del mundo)
		var vivo := Color.from_hsv(ce.h, minf(ce.s * 1.05 + 0.08, 1.0), clampf(ce.v * (0.78 + 0.1 * _g), 0.0, 1.0))
		base = neutro.lerp(vivo, _carga)
	_mat_nucleo.set_shader_parameter("color", base)
	_mat_nucleo.set_shader_parameter("emision", (0.22 + (0.3 + 0.25 * _g) * late * _carga + 1.4 * _destello) * (1.0 - 0.6 * congelado))
	material_cuerpo.set_shader_parameter("intensidad", _g)
	var comp := Vector3(1.0 / _cuerpo.scale.x, 1.0 / _cuerpo.scale.y, 1.0 / _cuerpo.scale.z)
	var r: float = lerpf(RADIO_NUCLEO, RADIO_NUCLEO_GRANDE, _g) * 2.0 * (1.0 + 0.04 * late * (0.4 + 0.6 * _carga) + 0.35 * _destello)
	_nucleo.scale = Vector3.ONE * r * comp
	_nucleo.position = Vector3(TRAZO_CENTRO.x, TRAZO_CENTRO.y, _z_trazo(TRAZO_CENTRO.x, TRAZO_CENTRO.y) - DETRAS_NUCLEO)   # en el centro del remolino, también en el bloque de hielo

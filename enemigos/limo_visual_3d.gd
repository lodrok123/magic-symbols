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
const ESCALA_CUERPO: Vector3 = Vector3(1.06, 0.62, 0.94)   ## sobre una esfera de radio 0,5: 1,0 × 0,72 × 0,9 con la base recortada (≈0,6 de alto)
const PLANO_BASE: float = -0.34                  ## y local (esfera de radio 0,5) donde se aplasta la base
const CASILLA: float = 2.3
const ALTO_SALTO: float = 0.9
const T_PREPARA: float = 0.18
const T_AIRE: float = 0.5
const T_CAE: float = 0.24
const T_DIVIDE: float = 0.32
## Cara: tamaño de los ojos (multiplica 0,10 × 0,15 u) y altura sobre la esfera (y local, radio 0,5). Pablo la quiere más grande y alta que en el concepto.
const ESCALA_OJOS: float = 1.3
const ALTO_CARA: float = 0.37
const SEPARACION_OJOS: float = 0.165
const ALTO_BOCA: float = 0.29
const N_BURBUJAS: int = 5
const RADIO_NUCLEO: float = 0.045                ## radio de la gota de tinta (u de esfera)
const RADIO_NUCLEO_GRANDE: float = 0.06          ## ≈ 26 % del ancho en el grande
const DETRAS_NUCLEO: float = 0.03                ## cuánto queda el núcleo por detrás del plano del trazo (u locales; más = más hondo en la gelatina)

# --- AJUSTES DEL LIMO DE TINTA VIVA (Pablo puede tocarlos) ---------------------------------------------------------------
## Color de la tinta neutra. Parte de la tinta del juego (pigmento «azul arcano», `nucleo/tinta.gd`, el color de la barra de tinta) y lo
## acerca al añil/violeta del concepto para que no se confunda con el agua (turquesa).
const COLOR_TINTA_JUEGO: Color = Color(0.30, 0.55, 1.0)
const COLOR_ANIL: Color = Color(0.30, 0.25, 0.62)
const ANIL_MEZCLA: float = 0.6                   ## 0 = azul de la tinta del juego, 1 = añil puro
const OSCURECER_NUCLEO: float = 0.7             ## 0..1: cuánto más oscura que la tinta es la gota del núcleo (neutro)
const TINTE_CUERPO: float = 0.64                 ## 0..1: cuánto color de elemento toma la gelatina (como en los slimes de Genshin: todo el cuerpo; la pincelada va más oscura encima)
const RIM_FUERZA: float = 0.95                   ## 0..1: cuánto se tiñe el contorno (fresnel) del tono claro del elemento al teñirse
const RIM_EMISION: float = 0.6                  ## brillo propio del contorno teñido
const INTERIOR_OSCURO: float = 0.35              ## 0..1: cuánto se oscurece y satura el interior hacia la base
const SOMBRA_TOON: float = 0.4                   ## 0..1: profundidad de la sombra suave del cuerpo teñido
## Color del contorno por elemento (franja clara del mismo tono); el resto, el color de su runa aclarado.
const RIMS: Dictionary = {"fuego": Color(1.0, 0.46, 0.12), "agua": Color(0.36, 0.82, 1.0), "tierra": Color(0.80, 0.46, 0.18), "hielo": Color(0.50, 0.68, 1.0), "rayo": Color(1.0, 0.72, 0.16), "viento": Color(0.55, 0.92, 0.90)}
const RIM_NEUTRO: Color = Color(0.97, 0.98, 1.0)
const TINTE_CUERPO_MUERTE: float = 0.95          ## ídem tras `tenir_muerte` (el carbón o el hielo sí tiñen el cuerpo entero)
const TRAZO_ANCHO: float = 0.34                  ## grosor de la pincelada en u de esfera (en el grande se multiplica por 1 + TRAZO_ESPESOR_GRANDE)
const TRAZO_ESPESOR_GRANDE: float = 0.3          ## cuánto más ancho es el trazo del limo grande (0,3 = +30 %)
## La PINCELADA es un arco abierto que recorre el cuerpo por dentro: arranca gruesa abajo a la izquierda y por delante, sube por el lado
## izquierdo, pasa por DETRÁS de la cara (rodeando los ojos) y acaba fina hacia la punta posterior. La abertura queda abajo a la derecha.
const TRAZO_VISTA: Vector3 = Vector3(0.0, 0.66, 0.75)         ## hacia la cámara del juego, en el espacio del cuerpo (aplastado): el trazo se dibuja en el plano de la pantalla
const TRAZO_VISTA_ARRIBA: Vector3 = Vector3(0.0, 0.75, -0.66) ## «arriba» de la pantalla en ese mismo espacio
const TRAZO_ARCO: float = 165.0                 ## grados que recorre el arco (negativo = sentido horario visto de frente; 360 sería un aro cerrado)
const TRAZO_ANGULO_INI: float = 156.0            ## grados donde arranca (270 = abajo, 180 = izquierda, 90 = arriba)
const TRAZO_CENTRO: Vector2 = Vector2(-0.05, 0.0)  ## centro del arco (x, y locales de la esfera de radio 0,5)
const TRAZO_RADIOS: Vector2 = Vector2(0.37, 0.31) ## radio del arco en x e y (elipse: la gelatina es más ancha que alta)
const TRAZO_RADIO_FIN: float = 0.4              ## fracción del radio con la que acaba el arco (se cierra hacia dentro)
const TRAZO_PROFUNDIDAD: float = 1.0            ## 0..1: cuánto de hondo (respecto a la superficie de la esfera) arranca el trazo; 1 = pegado a la piel
const TRAZO_PROF_FIN: float = -0.75              ## ídem al acabar: negativo = pasa a la parte de atrás de la gelatina
const TRAZO_RAIZ_PUNTA: Vector3 = Vector3(0.04, 0.26, -0.34)   ## hacia dónde se dirige el final del trazo (la raíz de la punta posterior)
const TRAZO_VOLUMEN: float = 0.022               ## abombado de la cinta a lo ancho (u locales) y separación de su segunda capa (el «grosor»)
const TRAZO_MARGEN: float = 2.2                  ## la cinta es MARGEN × el ancho: el hueco para el grande, las lenguas de llama y la espuma
const TRAZO_SEGMENTOS: int = 80
const TRAZO_REZAGO: float = 0.085                ## cuánto se queda atrás la tinta al moverse el cuerpo (u por u/s de velocidad)
const TRAZO_MUELLE: float = 90.0                 ## rigidez del muelle del rezago (más = vuelve antes);
const TRAZO_AMORTIGUA: float = 7.0               ## amortiguación del muelle (menos = rebota más al aterrizar)
const TRAZO_RESPIRA: float = 0.8                 ## 0..1: cuánto se contrae y se abre la cinta en reposo (como si se dibujara)
const TRAZO_T_RESPIRA: float = 5.0               ## s que dura un ciclo de respiración del trazo
## SILUETA (vertex de la gelatina): lóbulos en la base y punta posterior curvada. Cada elemento mezcla su propio juego de parámetros.
const PUNTA_ANILLOS: int = 44                    ## anillos del tubo de la punta (a lo largo)
const PUNTA_LADOS: int = 12                      ## lados del tubo (la sección pentagonal del hielo sale de aquí)
const PUNTA_ALFA_CENTRO: float = 0.72               ## opacidad del centro del tubo (el cuerpo tiene 0,07: la punta es más densa para que se lea con volumen)
const PUNTA_GROSOR: float = 0.14                ## radio del tubo en la raíz (u del cuerpo)
const PUNTA_RAIZ: Vector3 = Vector3(0.10, 0.24, -0.40)   ## dónde nace la punta (en el nodo Aplaste)
const PUNTA_DIR: Vector3 = Vector3(-0.92, 0.0, -0.12)    ## hacia dónde se enrosca (visible de frente: el rizo vive en el plano XY)
## Tono vivo del cuerpo por elemento (más saturado que el color de la runa): lo que de verdad se ve en la gelatina.
const CENTROS: Dictionary = {   ## crema del centro de la gelatina por elemento (el centro claro de la lámina, nunca rosado)
	"fuego": Color(1.0, 0.82, 0.52, 0.85), "agua": Color(0.80, 0.93, 1.0, 0.7), "tierra": Color(0.90, 0.60, 0.30, 0.8),
	"hielo": Color(0.86, 0.93, 1.0, 0.7), "rayo": Color(1.0, 0.93, 0.66, 0.85), "viento": Color(0.88, 1.0, 0.98, 0.7),
}
const TONOS_CUERPO: Dictionary = {
	"fuego": Color(1.0, 0.34, 0.02), "agua": Color(0.16, 0.45, 0.95), "tierra": Color(0.78, 0.34, 0.06),
	"hielo": Color(0.58, 0.72, 1.0), "rayo": Color(0.98, 0.64, 0.10), "viento": Color(0.62, 0.92, 0.88),
}
# ---- VFX vivo alrededor del limo teñido (quinta pasada). Neutro: nada. Pequeños, baratos y blandos; se apagan al congelar. ----
const VFX_ACTIVO: bool = true
const VFX_CANTIDAD: float = 1.0                  ## × la cantidad de partículas de cada emisor (0 = sin VFX; 0,5 = la mitad)
const VFX_TAMANO: float = 1.0                    ## × el tamaño de las partículas (el limo grande ya las trae × su tamaño)
const VFX_VELOCIDAD: float = 1.0                 ## × la velocidad y la vida (más = más rápido)
const VFX_CENTRO: Vector3 = Vector3(0.0, 0.22, 0.0)         ## desde dónde nacen (sobre el cuerpo, en el nodo Escala)
const VFX_FORMA_EMISION: Vector3 = Vector3(0.6, 0.34, 0.5)  ## semiejes de la superficie desde la que nacen (la piel del cuerpo)
const VFX_TOLERANCIA_CONGELADO: float = 0.35     ## por encima de este `congelado` se apaga todo
## Un emisor: n partículas, vida (s), forma (0 disco blando, 1 lengua, 2 gota, 3 chispa, 4 granito, 5 cristal, 6 arco de rayo), tam (min, max u),
## vel (min, max u/s), dir, spread (°), grav, colores = [[desplazamiento, Color], …] (el alfa es la opacidad en esa edad), esc = [inicio, medio, fin]
## del tamaño relativo, atras (true = se pinta detrás del cuerpo: solo asoma por la silueta y no tapa la cara), expl (explosividad: 0 continuo, 1 todo a la vez), giro (° máx. de rotación al nacer), emision: «piel» o «dentro».
const VFX: Dictionary = {
	"fuego": [
		{"n": 16, "vida": 0.85, "forma": 1, "tam": Vector2(0.24, 0.42), "vel": Vector2(0.15, 0.42), "dir": Vector3(0, 1, 0), "spread": 50.0, "grav": Vector3(0, 0.55, 0), "giro": 12.0, "expl": 0.0, "atras": true, "esc": Vector3(0.55, 1.0, 0.25),
			"colores": [[0.0, Color(1.0, 0.58, 0.24, 0.0)], [0.12, Color(1.0, 0.46, 0.12, 0.92)], [0.6, Color(0.92, 0.22, 0.05, 0.75)], [1.0, Color(0.50, 0.05, 0.03, 0.0)]]},
		{"n": 8, "vida": 1.3, "forma": 0, "tam": Vector2(0.03, 0.055), "vel": Vector2(0.25, 0.6), "dir": Vector3(0, 1, 0), "spread": 70.0, "grav": Vector3(0, 0.15, 0), "giro": 0.0, "expl": 0.0, "esc": Vector3(1.0, 1.0, 0.4),
			"colores": [[0.0, Color(1.0, 0.7, 0.35, 0.0)], [0.15, Color(1.0, 0.48, 0.14, 1.0)], [1.0, Color(0.9, 0.18, 0.05, 0.0)]]},
	],
	"agua": [
		{"n": 9, "vida": 1.0, "forma": 2, "tam": Vector2(0.06, 0.1), "vel": Vector2(0.35, 0.7), "dir": Vector3(0, 1, 0), "spread": 60.0, "grav": Vector3(0, -2.0, 0), "giro": 0.0, "expl": 0.0, "esc": Vector3(0.6, 1.0, 0.8),
			"colores": [[0.0, Color(0.66, 0.95, 0.92, 0.0)], [0.1, Color(0.34, 0.74, 0.72, 0.95)], [0.8, Color(0.20, 0.60, 0.90, 0.8)], [1.0, Color(0.12, 0.46, 0.50, 0.0)]]},
		{"n": 6, "vida": 1.8, "forma": 0, "atras": true, "tam": Vector2(0.16, 0.26), "vel": Vector2(0.05, 0.15), "dir": Vector3(0, 1, 0), "spread": 90.0, "grav": Vector3(0, 0.08, 0), "giro": 0.0, "expl": 0.0, "esc": Vector3(0.7, 1.0, 1.2),
			"colores": [[0.0, Color(0.70, 0.92, 1.0, 0.0)], [0.35, Color(0.62, 0.88, 1.0, 0.22)], [1.0, Color(0.62, 0.88, 1.0, 0.0)]]},
	],
	"tierra": [
		{"n": 9, "vida": 0.9, "forma": 4, "tam": Vector2(0.04, 0.07), "vel": Vector2(0.15, 0.4), "dir": Vector3(0, 1, 0), "spread": 80.0, "grav": Vector3(0, -2.4, 0), "giro": 180.0, "expl": 0.0, "esc": Vector3(1.0, 1.0, 0.8),
			"colores": [[0.0, Color(0.62, 0.45, 0.26, 0.0)], [0.1, Color(0.55, 0.38, 0.20, 1.0)], [0.85, Color(0.45, 0.31, 0.17, 0.9)], [1.0, Color(0.40, 0.28, 0.16, 0.0)]]},
		{"n": 6, "vida": 1.8, "forma": 0, "atras": true, "tam": Vector2(0.2, 0.32), "vel": Vector2(0.03, 0.1), "dir": Vector3(0, 1, 0), "spread": 100.0, "grav": Vector3(0, 0.05, 0), "giro": 0.0, "expl": 0.0, "esc": Vector3(0.7, 1.0, 1.2),
			"colores": [[0.0, Color(0.50, 0.34, 0.20, 0.0)], [0.3, Color(0.50, 0.34, 0.20, 0.3)], [1.0, Color(0.42, 0.30, 0.20, 0.0)]]},
	],
	"hielo": [
		{"n": 8, "vida": 1.6, "forma": 5, "tam": Vector2(0.05, 0.09), "vel": Vector2(0.05, 0.2), "dir": Vector3(0, 1, 0), "spread": 180.0, "grav": Vector3(0, -0.18, 0), "giro": 180.0, "expl": 0.0, "esc": Vector3(0.6, 1.0, 0.7),
			"colores": [[0.0, Color(0.90, 0.97, 1.0, 0.0)], [0.15, Color(0.82, 0.94, 1.0, 0.95)], [0.8, Color(0.62, 0.80, 1.0, 0.7)], [1.0, Color(0.55, 0.75, 1.0, 0.0)]]},
		{"n": 6, "vida": 2.0, "forma": 0, "atras": true, "tam": Vector2(0.22, 0.34), "vel": Vector2(0.02, 0.08), "dir": Vector3(0, -1, 0), "spread": 90.0, "grav": Vector3(0, -0.1, 0), "giro": 0.0, "expl": 0.0, "esc": Vector3(0.8, 1.0, 1.2),
			"colores": [[0.0, Color(0.80, 0.92, 1.0, 0.0)], [0.35, Color(0.78, 0.90, 1.0, 0.2)], [1.0, Color(0.70, 0.85, 1.0, 0.0)]]},
	],
	"rayo": [
		{"n": 8, "vida": 0.35, "forma": 3, "tam": Vector2(0.22, 0.38), "vel": Vector2(0.5, 1.2), "dir": Vector3(0, 1, 0), "spread": 180.0, "grav": Vector3(0, 0, 0), "giro": 180.0, "expl": 0.0, "esc": Vector3(1.0, 1.0, 0.4),
			"colores": [[0.0, Color(1.0, 0.95, 0.70, 0.0)], [0.1, Color(1.0, 0.88, 0.42, 1.0)], [1.0, Color(1.0, 0.72, 0.18, 0.0)]]},
		{"n": 3, "vida": 0.5, "forma": 6, "tam": Vector2(0.55, 0.8), "vel": Vector2(0.0, 0.0), "dir": Vector3(0, 1, 0), "spread": 0.0, "grav": Vector3(0, 0, 0), "giro": 180.0, "expl": 0.0, "esc": Vector3(1.0, 1.0, 1.0),
			"colores": [[0.0, Color(1.0, 0.85, 0.30, 0.0)], [0.05, Color(1.0, 0.88, 0.40, 1.0)], [0.3, Color(1.0, 0.80, 0.25, 0.8)], [0.55, Color(1.0, 0.70, 0.20, 0.0)], [1.0, Color(1.0, 0.70, 0.20, 0.0)]]},
	],
}
## Cintas de aire del viento (mallas propias, sin partículas): radio (u), ancho (u), arco (°), velocidad de giro (°/s), inclinación (°), altura (u).
const VFX_CINTAS: Array = [
	{"radio": 0.62, "ancho": 0.07, "arco": 230.0, "vel": 85.0, "incl": 12.0, "alto": 0.28},
	{"radio": 0.66, "ancho": 0.13, "arco": 330.0, "vel": 38.0, "incl": 4.0, "alto": 0.12},   # el anillo translúcido que rodea el cuerpo
	{"radio": 0.70, "ancho": 0.06, "arco": 150.0, "vel": 65.0, "incl": 22.0, "alto": 0.38},
]
const VFX_COLOR_CINTA: Color = Color(0.74, 0.95, 0.92, 0.6)

const CODIGO_VFX: String = """
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled;
uniform int forma = 0;
varying vec4 vcol;
void vertex() {
	vcol = COLOR;
	float ang = INSTANCE_CUSTOM.x;
	mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	mv = mv * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	float c = cos(ang);
	float s = sin(ang);
	VERTEX.xy = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy;
	MODELVIEW_MATRIX = mv;
	MODELVIEW_NORMAL_MATRIX = mat3(mv);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = vec2(p.x, -p.y);                               // q.y hacia arriba
	float a = 0.0;
	vec3 col = vcol.rgb;
	if (forma == 0) {
		a = smoothstep(1.0, 0.15, length(p));
	} else if (forma == 1) {                                // lengua: gota de pico arriba, blanda
		float t = (q.y + 1.0) * 0.5;
		float xq = q.x + 0.22 * sin(t * 7.0 + float(1)) * t;       // la lengua ondula
		float hw = t < 0.32 ? 0.66 * sqrt(max(1.0 - pow((0.32 - t) / 0.32, 2.0), 0.0)) : 0.66 * pow(max(1.0 - (t - 0.32) / 0.68, 0.0), 1.35);   // base redonda, punta que se afila
		a = smoothstep(hw, hw * 0.05, abs(xq)) * step(0.001, t) * (1.0 - smoothstep(0.94, 1.0, t));
		col = mix(col, vec3(1.0, 0.86, 0.66), 0.4 * smoothstep(0.5, 0.0, length(vec2(q.x * 1.8, q.y + 0.6))));   // núcleo claro y pequeño, abajo
	} else if (forma == 2) {                                // gota: redonda abajo, pico arriba
		float t = (q.y + 1.0) * 0.5;
		float hw = t < 0.38 ? 0.62 * sqrt(max(1.0 - pow((0.38 - t) / 0.38, 2.0), 0.0)) : 0.62 * (1.0 - (t - 0.38) / 0.62);
		a = smoothstep(hw, hw * 0.45, abs(q.x)) * step(0.001, t);
		col += vec3(0.25) * smoothstep(0.3, 0.0, length(q - vec2(-0.2, 0.0)));     // brillo de la gota
	} else if (forma == 3) {                                // chispa: raya fina
		float hw = 0.1 * (1.0 - abs(q.y));
		a = smoothstep(hw, hw * 0.3, abs(q.x)) * (1.0 - smoothstep(0.7, 1.0, abs(q.y)));
	} else if (forma == 4) {                                // granito: cuadradito blando
		a = smoothstep(1.0, 0.45, max(abs(p.x), abs(p.y)));
	} else if (forma == 5) {                                // cristalito: rombo estrecho blando
		a = smoothstep(1.0, 0.4, abs(p.x) * 1.7 + abs(p.y) * 0.75);
	} else {                                                // arco de rayo: zigzag corto
		float x = p.x * 3.0;
		float zz = (abs(fract(x * 0.5 + 0.25) - 0.5) * 2.0 - 0.5) * 0.7;
		float d = abs(p.y - zz * (1.0 - abs(p.x) * 0.5));
		a = smoothstep(0.2, 0.0, d) * (1.0 - smoothstep(0.75, 1.0, abs(p.x)));
		col = mix(col, vec3(1.0, 0.97, 0.85), 0.55 * smoothstep(0.08, 0.0, d));
	}
	ALBEDO = col;
	ALPHA = a * vcol.a;
}
"""
const CODIGO_CINTA: String = """
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled;
uniform vec4 color : source_color = vec4(0.74, 0.95, 0.92, 0.6);
void fragment() {
	float a = sin(UV.x * 3.14159265);
	a = a * a * smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.65, 1.0, UV.y));
	ALBEDO = color.rgb;
	ALPHA = color.a * a * (0.7 + 0.3 * sin(TIME * 2.0 + UV.x * 6.0));
}
"""

const T_FORMA: float = 0.45                      ## s que tarda la silueta en pasar a la de un elemento (y en volver al neutro)
const FORMA_NEUTRA: Dictionary = {
	"lobulos": 0.10,      # amplitud de los 3-4 lóbulos suaves de la base
	"punta": 0.42,        # largo de la punta posterior (u locales)
	"curl": 0.24,         # cuánto se riza hacia arriba la punta
	"llama": 0.0,         # fuego: lenguas en el borde de arriba
	"ola": 0.0,           # agua: cresta que rompe hacia delante y borde que gotea
	"bajo": 0.0,          # + achaparrado y ancho, − más alto y ligero
	"roca": 0.0,          # tierra: terrones en la base y punta roma
	"faceta": 0.0,        # hielo: facetas y punta de carámbano
	"zig": 0.0,           # rayo: bordes quebrados y punta en zigzag
	"remolino": 0.0,      # viento: cuerpo retorcido y punta en espiral
}
## Diferencias respecto a FORMA_NEUTRA por elemento (lo que no se nombra se queda como el neutro).
const FORMAS: Dictionary = {
	"fuego": {"lobulos": 0.05, "punta": 0.55, "curl": 0.08, "llama": 1.0, "bajo": -0.04},
	"agua": {"lobulos": 0.05, "punta": 0.50, "curl": 0.36, "ola": 1.0, "bajo": 0.12},
	"tierra": {"lobulos": 0.04, "punta": 0.40, "curl": 0.20, "roca": 1.0, "bajo": 0.16},
	"hielo": {"lobulos": 0.03, "punta": 0.52, "curl": 0.0, "faceta": 1.0},
	"rayo": {"lobulos": 0.04, "punta": 0.50, "curl": 0.0, "zig": 1.0},
	"viento": {"lobulos": 0.06, "punta": 0.50, "curl": 0.50, "remolino": 1.0, "bajo": -0.02},
}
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
uniform vec3 rezago = vec3(0.0);    // la tinta se queda atrás al moverse el cuerpo (u locales)
uniform float fin = 1.0;            // 0,8..1: hasta dónde llega la pincelada (respira: se contrae y se abre)
uniform float f_llama = 0.0;        // forma del teñido: fuego levanta los extremos
uniform float f_zig = 0.0;          // rayo: quiebros angulares
uniform float f_ola = 0.0;          // agua: bordes difuminados (acuarela)
uniform float f_roca = 0.0;         // tierra: pigmento pesado, acumulado abajo
uniform float f_faceta = 0.0;       // hielo: ramas de escarcha
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
varying float lim;
varying float capa;
varying float ypos;
void vertex() {
	lim = length(vec2(VERTEX.x, dot(VERTEX, vec3(0.0, 0.75, -0.66)))) / 0.5;                       // 0 en el centro de la cara, 1 en el contorno de la esfera
	capa = COLOR.r;                                      // 1 = segunda capa (el grosor de la pincelada, por debajo y más oscura)
	ypos = VERTEX.y;
	float w = sin(tt * 1.5 + UV.x * 6.0);
	VERTEX.y += w * vaiven;
	VERTEX.x += cos(tt * 1.2 + UV.x * 5.0) * vaiven * 0.6;
	VERTEX += rezago * (0.3 + 0.7 * UV.x);                // el final de la pincelada es lo que más se retrasa
	float ext = max(1.0 - smoothstep(0.0, 0.12, UV.x), smoothstep(0.7, 1.0, UV.x));
	VERTEX.y += f_llama * ext * 0.1 * (0.6 + 0.4 * sin(tt * 6.0 + UV.x * 9.0));   // fuego: los extremos se levantan en llama
	float zz = abs(fract(UV.x * 7.0) - 0.5) * 2.0 - 0.5;
	VERTEX.xy += f_zig * 0.05 * vec2(zz, -zz * 0.6);                              // rayo: quiebros
}
// Un dibujo del trazo: devuelve color y alfa. s = a lo largo (0..1), d = a lo ancho (-1..1, 0 = eje).
vec4 pinta(float p, float s, float d, vec3 c1, vec3 c2) {
	float sf = s * longitud - fase;
	float taper = (0.82 + 0.18 * smoothstep(0.0, 0.15, s)) * (1.0 - 0.9 * pow(smoothstep(0.78, 1.0, s), 1.2));   // gruesa al arrancar, fina al acabar
	float hw = 0.45 * taper * (1.0 + espesor_grande * grande) * (0.9 + 0.1 * fin);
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
		// FUEGO: pincelada rojo oscuro con cerdas que se abre por fuera en lenguas de llama blandas (naranja hacia la punta), nunca amarillo.
		float bris = vn(vec2(sf * 2.0, d * 12.0));
		float bb = hw * 0.62 + (bris - 0.5) * 0.3 * cerdas;
		float banda = smoothstep(bb, bb - 0.12, abs(d));
		float k = sf * 2.6 + 0.3 * sin(tt * 1.7 + sf);
		float idx = floor(k);
		float dd = max(d - hw * 0.25, 0.0);                                   // las lenguas salen por el lado de fuera (d > 0: el arco gira en sentido antihorario)
		float H = 0.35 + 0.65 * vn(vec2(idx * 3.7, tt * 1.4));
		H *= 0.9 * smoothstep(0.0, 0.2, s) * (1.0 - 0.6 * smoothstep(0.8, 1.0, s));
		float x = fract(k) - 0.5 + 0.28 * dd * sin(tt * 3.0 + idx * 2.0);
		float half_w = 0.44 * pow(max(1.0 - dd / max(H, 0.05), 0.0), 0.8);
		float leng = smoothstep(half_w, half_w * 0.3, abs(x)) * step(dd, H) * step(0.0, d);
		a = max(banda, leng);
		float alt = clamp(dd / max(H, 0.05), 0.0, 1.0);
		col = mix(c1, c2, smoothstep(0.0, 0.5, abs(d) / max(hw, 0.05) + 0.2 * bris));
		col = mix(col, vec3(1.0, 0.50, 0.10), leng * smoothstep(0.15, 0.85, alt) * (1.0 - banda * 0.5));
	} else if (p < 2.5) {
		// AGUA: ola de acuarela azul profundo con 2-3 nubecillas claras de borde festoneado.
		float dd = d - 0.2 * sin(sf * 3.2 + tt * 1.4);
		float bb = hw * 0.78 + 0.08 * pow(abs(sin(sf * 6.0 + tt * 0.7)), 0.6);
		float banda = smoothstep(bb, bb - 0.1, abs(dd));
		float nb = vn(vec2(sf * 2.6 + tt * 0.1, dd * 2.4 + 2.0)) + 0.12 * sin(atan(dd, 0.3) * 9.0 + sf * 5.0);
		float nube = smoothstep(0.55, 0.58, nb) * smoothstep(1.15, 0.7, abs(dd));
		a = max(banda, nube);
		vec3 profundo = mix(vec3(0.05, 0.20, 0.68), c1, 0.3);
		vec3 claro = vec3(0.50, 0.78, 1.0);
		col = mix(profundo, mix(profundo, c2, 0.5), smoothstep(0.0, 1.0, abs(dd) / max(bb, 0.05)));
		col = mix(col, claro, nube * (1.0 - banda * 0.75));
	} else if (p < 3.5) {
		// TIERRA: trazo terroso, ancho, roto en manchas y con salpicaduras de pigmento a los lados.
		float m = vn(vec2(sf * 3.2, d * 3.0 + 7.0));
		float tramo = smoothstep(0.1, 0.18, m);
		float borde = hw * 1.05 + (vn(vec2(sf * 8.0, d * 8.0)) - 0.5) * 0.45;
		float banda = smoothstep(borde, borde - 0.1, abs(d)) * tramo;
		float mancha = smoothstep(0.6, 0.7, vn(vec2(sf * 7.0 + 3.0, d * 5.0 + 1.0))) * smoothstep(1.05, 0.5, abs(d));
		a = max(banda, mancha * 0.9);
		float g = vn(vec2(sf * 40.0, d * 16.0));
		a *= 1.0 - 0.4 * smoothstep(0.58, 0.8, vn(vec2(sf * 26.0 + 9.0, d * 11.0)));
		float cr = vn(vec2(sf * 6.0, d * 6.0));
		float grieta = 1.0 - smoothstep(0.0, 0.05, abs(cr - 0.5));
		col = mix(c1, c2, clamp(g * 0.6 + 0.2 + mancha * 0.3, 0.0, 1.0));
		col = mix(col, c1 * 0.5, grieta * 0.7);
	} else if (p < 4.5) {
		// HIELO: tronco añil con ramitas de escarcha a los dos lados.
		float nucleo = smoothstep(hw * 0.42, hw * 0.42 - 0.08, abs(d));
		float x = fract(sf * 4.5);
		float dist = abs(abs(d) - (0.1 + x * 0.85));
		float ramita = smoothstep(0.075, 0.02, dist) * (1.0 - x) * step(0.1, taper);
		float x2 = fract(sf * 4.5 + 0.5);
		float dist2 = abs(abs(d) - (0.1 + x2 * 0.6));
		float ramita2 = smoothstep(0.06, 0.015, dist2) * (1.0 - x2) * step(0.1, taper) * 0.8;
		a = max(nucleo, max(ramita, ramita2) * 0.95);
		col = mix(c1, c2, clamp(max(ramita, ramita2) + 0.3, 0.0, 1.0));
	} else if (p < 5.5) {
		// RAYO: rayo dorado quebrado, grueso, con ramas y halo.
		float tri = abs(fract(sf * 2.2) - 0.5) * 4.0 - 1.0;
		float jit = (h21(vec2(floor(sf * 2.2), floor(tt * 8.0))) - 0.5) * 0.18;
		float dz = d - tri * 0.4 - jit;
		float nucleo = smoothstep(hw * 0.85, hw * 0.85 - 0.08, abs(dz));
		a = nucleo;
		col = mix(c1, c2, nucleo);
	} else {
		// VIENTO: tres cintas finas que se enroscan en espiral.
		float o = sin(sf * 2.6 + tt * 1.2) * 0.16;
		float a1 = smoothstep(0.16, 0.06, abs(d - 0.5 - o));
		float a2 = smoothstep(0.16, 0.06, abs(d + 0.5 - o * 0.7));
		float a3 = smoothstep(0.13, 0.05, abs(d - o * 1.3 * sin(sf * 1.7 + 1.0)));
		a = max(max(a1, a2), a3) * step(0.12, taper);
		col = mix(c1, c2, 0.5 * a2 + 0.3 * a3);
	}
	// zonas con poco pigmento (pincel seco): manchas claras a lo largo del trazo
	a *= mix(1.0, 0.35 + 0.65 * smoothstep(0.2, 0.5, vn(vec2(sf * 0.9 + 3.0, d * 1.5 + 1.7))), smoothstep(0.12, 0.4, s));
	// tierra: el pigmento pesado se acumula abajo (más denso) y arriba queda ralo
	float pesado = mix(1.0, mix(0.4, 1.15, smoothstep(0.3, -0.25, ypos)), f_roca);
	a *= pesado;
	col *= mix(1.0, 0.8 + 0.2 * pesado, f_roca);
	// extremos: arranca y acaba suave
	a *= smoothstep(0.0, 0.04, s) * (1.0 - smoothstep(0.94, 1.0, s));
	return vec4(col, clamp(a, 0.0, 1.0));
}
void fragment() {
	float s = UV.x / fin;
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
	col *= 1.0 - 0.28 * smoothstep(0.35, 1.0, abs(d));                        // sombreado más oscuro hacia el pliegue de los bordes
	float capa_a = 1.0;
	if (capa > 0.5) { col *= 0.5; capa_a = 0.7; }                             // segunda capa: más oscura, da grosor
	ALBEDO = clamp(col, 0.0, 1.0);
	ALPHA = alfa * capa_a * opacidad * (1.0 - 0.4 * congelado) * (1.0 - 0.6 * smoothstep(0.8, 1.15, fr));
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
	float luz = smoothstep(0.9, 0.99, dot(n, normalize(vec3(-0.45, 0.55, 0.7))));   // brillo leve propio: gota húmeda, no canica
	ALBEDO = color.rgb * (0.85 + 0.15 * n.y) + color.rgb * emision + vec3(0.35) * luz;
	ALPHA = pow(1.0 - f, 1.6) * 0.8;                                    // gota difusa: se funde con la gelatina y con el arranque del trazo
}
"""

const CODIGO_GELATINA: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform vec4 color_elemento : source_color = vec4(0.6, 0.8, 1.0, 1.0);
uniform vec4 tono_cuerpo : source_color = vec4(0.0);   // si alfa > 0, es el tono vivo del cuerpo (más saturado que el de la runa); si no, color_elemento
uniform float carga = 0.0;        // 0 blanco lechoso ... 1 teñido del elemento
uniform float aplastar = 0.0;     // 0..1: temblor de gelatina (golpe)
uniform float congelado = 0.0;    // 0 gelatina ... 1 cubo de hielo
uniform float intensidad = 0.0;   // 0..1: el limo GRANDE tiñe más fuerte
uniform float tinte_cuerpo = 0.3; // 0..1: cuánto de `carga` llega a la gelatina (el color vive en el trazo)
uniform float plano = -0.34;
uniform vec4 rim_color : source_color = vec4(0.97, 0.98, 1.0, 1.0);   // color del contorno: blanco nacarado en neutro, tono claro del elemento al teñirse
uniform float rim_fuerza = 0.85;    // cuánto se tiñe el contorno de rim_color
uniform float rim_emision = 0.45;   // cuánto brilla el contorno
uniform float interior = 0.35;      // cuánto se oscurece el interior hacia la base (dispersión)
uniform float sombra_toon = 0.4;    // profundidad de la sombra suave (tono oscuro del elemento)
// Silueta paramétrica (se mezcla por elemento desde GDScript; ver FORMA_NEUTRA)
uniform float fo_lobulos = 0.1;
uniform float fo_punta = 0.3;
uniform float fo_curl = 0.22;
uniform float fo_llama = 0.0;
uniform float fo_ola = 0.0;
uniform float fo_bajo = 0.0;
uniform float fo_roca = 0.0;
uniform float fo_faceta = 0.0;
uniform float fo_zig = 0.0;
uniform float fo_remolino = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);   // tarea H: color del destello de un golpe (el del elemento aclarado)
uniform float flash_fuerza = 0.0;                                      // 0..1: cuánto se tiñe y brilla; baja sola a 0 en T_FLASH
varying vec3 pos_c;
varying vec3 pos_l;
varying vec3 nobj;
uniform vec4 centro_color : source_color = vec4(0.0);   // crema del centro por elemento (alfa 0 = blanco lechoso)
float poli(vec3 n) {                 // radio de un poliedro de 13 pares de caras (cristal) en la dirección n
	vec3 a = abs(n);
	float m = max(max(a.x, a.y), a.z) / 0.43;
	m = max(m, 0.7071 * (a.x + a.y) / 0.45);
	m = max(m, 0.7071 * abs(n.x - n.y) / 0.45);
	m = max(m, 0.7071 * (a.x + a.z) / 0.45);
	m = max(m, 0.7071 * abs(n.x - n.z) / 0.45);
	m = max(m, 0.7071 * (a.y + a.z) / 0.45);
	m = max(m, 0.7071 * abs(n.y - n.z) / 0.45);
	m = max(m, 0.5774 * (a.x + a.y + a.z) / 0.47);
	m = max(m, 0.5774 * abs(n.x + n.y - n.z) / 0.47);
	m = max(m, 0.5774 * abs(n.x - n.y + n.z) / 0.47);
	m = max(m, 0.5774 * abs(-n.x + n.y + n.z) / 0.47);
	return 1.0 / m;
}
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
	vec3 n0 = normalize(v);
	float ang = atan(v.z, v.x);
	float alto = smoothstep(plano, 0.5, v.y);                     // 0 en la base, 1 arriba
	float libre = 1.0 - smoothstep(0.2, 0.5, n0.z) * smoothstep(-0.1, 0.2, v.y);   // 0 en la cara (ojos y boca van pegados ahí), 1 en el resto
	// achaparrado (+) o más ligero (-)
	g.y = plano + (g.y - plano) * (1.0 - fo_bajo);
	g.xz *= 1.0 + fo_bajo * 0.18;
	// viento: el cuerpo se retuerce en remolino
	float giro = fo_remolino * (0.5 * alto + 0.12 * sin(TIME * 1.5)) ;
	g.xz = mat2(vec2(cos(giro), sin(giro)), vec2(-sin(giro), cos(giro))) * g.xz;
	// base: 3-4 lóbulos suaves de distinta altura (en la base plana) + terrones (tierra)
	float lob = fo_lobulos * (0.6 * sin(3.0 * ang + 0.7) + 0.4 * sin(4.0 * ang + 2.1));
	lob += fo_roca * 0.1 * (sign(sin(2.5 * ang + 1.0)) * 0.6 + sin(5.0 * ang));
	g.xz *= 1.0 + 0.12 * f + (r * 2.5 + lob * 2.0) * f;
	g.y += lob * 0.35 * smoothstep(plano + 0.3, plano + 0.02, v.y) * 0.5;
	float terr = sin(ang * 6.0) * sin(v.y * 13.0 + ang * 2.0);
	g += n0 * fo_roca * 0.065 * smoothstep(-0.3, 0.5, terr) * libre;   // terrones   // alturas distintas en los lóbulos
	// agua: el borde de abajo gotea en ondas
	g.xz *= 1.0 + fo_ola * 0.05 * sin(ang * 7.0 + TIME * 2.0) * f;
	float atras_ola = smoothstep(0.1, -0.7, n0.z) * smoothstep(-0.1, 0.4, v.y);   // cresta de ola por detrás que rompe hacia delante
	g.y += fo_ola * 0.2 * atras_ola;
	g.z += fo_ola * 0.1 * atras_ola * (0.5 + 0.5 * sin(TIME * 1.3));
	// fuego: lenguas de llama en el borde de arriba, con parpadeo lento
	float lenguas = pow(max(sin(ang * 4.0 + 0.6 + sin(TIME * 1.3) * 0.25), 0.0), 0.8) * smoothstep(0.0, 0.4, v.y);
	g.y += fo_llama * 0.30 * lenguas * (0.4 + 0.6 * libre);
	g.x += fo_llama * 0.09 * lenguas * sin(TIME * 1.8 + ang * 3.0);          // la punta de cada llama se curva y se mece
	g.xz *= 1.0 - fo_llama * 0.14 * lenguas * libre;
	// rayo: bordes quebrados en zigzag
	g.xz *= 1.0 + fo_zig * 0.14 * sign(sin(ang * 6.0 + v.y * 9.0)) * (0.3 + alto) * libre;
	g.y += fo_zig * 0.1 * max(sign(sin(ang * 6.0 + 1.0)), 0.0) * smoothstep(0.1, 0.45, v.y);
	// hielo: facetado cristalino (la posición se acerca a una rejilla gruesa)
	float rp = poli(n0);
	g = mix(g, g * (rp / 0.5), 0.9 * fo_faceta * libre);
	// PUNTA POSTERIOR: una pincelada que se riza hacia arriba y atrás (cola de la lámina)
	vec3 eje = normalize(vec3(0.0, 0.12, -0.99));
	float em = pow(max(dot(n0, eje), 0.0), mix(10.0, 4.0, fo_roca) + 8.0 * fo_faceta);
	vec3 cola = eje * fo_punta * em + vec3(0.0, 1.0, 0.0) * fo_curl * em * em;
	cola.x += 0.16 * em * em * (1.0 - fo_roca);                              // la punta se curva hacia un lado, como el final de una pincelada
	cola += vec3(0.0, 0.2, 0.5) * fo_ola * em * em;                         // agua: cresta que rompe hacia delante
	cola.x += fo_llama * 0.1 * sin(TIME * 2.6 + v.y * 6.0) * em;            // fuego: la punta se riza y parpadea
	cola.x += fo_zig * 0.12 * sign(sin(v.y * 18.0)) * em;                   // rayo: punta en zigzag
	cola.xz += fo_remolino * 0.14 * vec2(cos(TIME * 2.0 + v.y * 9.0), sin(TIME * 2.0 + v.y * 9.0)) * em;   // viento: espiral abierta
	// (la punta posterior es ahora una malla propia con volumen: nodo «Punta»)
	vec3 ng = NORMAL;
	if (v.y <= plano) { ng = vec3(0.0, -1.0, 0.0); }
	g.y = max(g.y, plano);
	g.xz += aplastar * 0.045 * sin(TIME * 38.0 + v.y * 14.0 + v.x * 6.0) * vec2(1.0, 0.8);
	pos_c = cubo;
	pos_l = v;
	nobj = n0;
	VERTEX = mix(g, cubo, congelado);
	NORMAL = normalize(mix(ng, ncubo, congelado));
}
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 nq = normalize(floor(nobj * 1.5 + 0.5));                   // hielo: sombreado por caras planas (la dirección se cuantiza)
	vec3 nqv = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * nq, 0.0)).xyz);
	n = normalize(mix(n, nqv, 0.85 * fo_faceta));
	vec3 fq = fract(nobj * 1.5 + 0.5);
	float arista_f = (1.0 - smoothstep(0.0, 0.07, min(min(min(fq.x, 1.0 - fq.x), min(fq.y, 1.0 - fq.y)), min(fq.z, 1.0 - fq.z)))) * fo_faceta;
	float fres = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.2);
	float grosor = 1.0 - fres;                                     // más grueso hacia el centro
	vec3 leche_borde = mix(vec3(0.97, 0.98, 1.0), centro_color.rgb, centro_color.a * carga * 0.5);
	vec3 leche_hondo = mix(vec3(0.84, 0.89, 0.96), centro_color.rgb, centro_color.a * carga);                      // gelatina clara: que se lea el trazo de dentro
	vec3 el = mix(color_elemento.rgb, tono_cuerpo.rgb, tono_cuerpo.a) * (1.0 + 0.18 * intensidad);
	float cg = carga * tinte_cuerpo;
	vec3 borde = mix(leche_borde, mix(el, vec3(1.0), 0.35 - 0.15 * intensidad), cg * (0.8 + 0.15 * intensidad));
	vec3 hondo = mix(leche_hondo, el, cg * (0.9 + 0.1 * intensidad));                  // dispersión: más color donde hay más gelatina
	vec3 col = mix(borde, hondo, pow(grosor, 1.3));
	// Teñido a lo Genshin: el cuerpo entero del color del elemento, más oscuro y saturado hacia la base, con sombra suave tipo toon
	vec3 prof = el * (1.0 - interior * (1.0 - smoothstep(plano, 0.4, pos_l.y)));
	prof = mix(vec3(dot(prof, vec3(0.333))), prof, 1.6);
	float luz_t = smoothstep(0.05, 0.4, dot(n, normalize(vec3(-0.35, 0.65, 0.7))));
	vec3 tono = mix(prof * (1.0 - sombra_toon), prof, luz_t);
	float aro = smoothstep(0.05, 0.65, fres);                     // 0 en el centro, 1 hacia el contorno
	col = mix(col, tono, cg * mix(0.88, 1.0, aro));
	// contorno: franja clara y brillante del mismo tono
	float anillo = smoothstep(0.2, 0.8, fres);
	col = mix(col, rim_color.rgb, anillo * rim_fuerza * carga);
	float alfa = mix(0.07, 0.85, pow(fres, 0.9)) + cg * mix(0.85, 0.95, aro);       // centro más translúcido (se lee el trazo); el contorno, casi opaco
	alfa = min(alfa, 0.97);                      // centro más transparente
	// nacarado: reflejos blancos suaves en el contorno y una iridiscencia discreta
	float nacar = 0.5 + 0.5 * sin(fres * 8.0 + pos_l.y * 5.0 + pos_l.x * 3.0);
	col += (vec3(0.96, 0.98, 1.0) * 0.16 + 0.07 * vec3(sin(fres * 7.0 + pos_l.y * 4.0), sin(fres * 7.0 + 2.1 + pos_l.x * 4.0), sin(fres * 7.0 + 4.2))) * fres * (0.5 + 0.5 * nacar) * (1.0 - cg);
	// hielo: azul pálido, más opaco, aristas claras y grietas
	vec3 hielo_h = mix(vec3(0.62, 0.86, 0.98), el, carga * 0.35);
	vec3 hielo_b = vec3(0.90, 0.98, 1.0);
	vec3 chielo = mix(hielo_h, hielo_b, fres);
	float e = smoothstep(0.43, 0.49, abs(pos_c.x)) + smoothstep(0.43, 0.49, abs(pos_c.y)) + smoothstep(0.43, 0.49, abs(pos_c.z));
	float arista = clamp(e - 1.0, 0.0, 1.0);
	float grieta = smoothstep(0.93, 1.0, abs(sin(pos_l.x * 17.0 + pos_l.y * 11.0) * sin(pos_l.z * 14.0 - pos_l.y * 9.0)));
	chielo = mix(chielo, vec3(1.0), arista * 0.8 + grieta * 0.25);
	col = mix(col, vec3(1.0), arista_f * 0.55 * carga);
	float grieta_r = smoothstep(0.94, 1.0, abs(sin(pos_l.x * 13.0 + pos_l.y * 9.0 + sin(pos_l.z * 7.0) * 2.0) * sin(pos_l.z * 11.0 - pos_l.y * 8.0)));   // rayo: grietas de luz
	col = mix(col, vec3(1.0, 0.93, 0.58), grieta_r * fo_zig * 0.9 * carga);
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
	EMISSION = col * 0.15 + rim_color.rgb * anillo * rim_emision * carga * (1.0 - congelado) + vec3(h) * 0.85 + vec3(arista * 0.25 * congelado) + vec3(1.0, 0.85, 0.45) * grieta_r * fo_zig * carga * 0.9 + vec3(0.9, 0.97, 1.0) * arista_f * 0.25 * carga + flash_color.rgb * flash_fuerza * 1.2;
}
"""

## PUNTA POSTERIOR: un rizo grueso de la misma gelatina (tubo con volumen real). La malla solo da (u, ángulo) en el UV; el centro, el radio y el
## marco del tubo se calculan aquí, así cada elemento cambia su camino y su sección: fuego = lengua que parpadea, agua = cresta plana que rompe,
## tierra = rizo romo y rugoso, hielo = carámbano de tramos rectos y sección pentagonal, rayo = punta quebrada, viento = cinta retorcida.
## El fragmento es el de la gelatina (se le pega a la cabecera de CODIGO_GELATINA, que ya declara los uniforms y los varyings).
const CODIGO_PUNTA_VERTEX: String = """
uniform vec3 raiz = vec3(0.10, 0.24, -0.40);       // dónde nace la punta (coordenadas del cuerpo ya escalado, en el nodo Aplaste)
uniform vec3 dir_u = vec3(-0.92, 0.0, -0.12);      // hacia dónde se enrosca (en el plano del rizo)
uniform float grosor_punta = 0.115;                // radio del tubo en la raíz
uniform float corte = 1.0;                         // 0 = sin punta (bloque de hielo), 1 = entera
vec3 camino(float u) {
	float R = fo_punta * 0.46;
	float th = (3.2 + 6.0 * fo_curl) * u;
	float r = R * mix(1.0, 0.36, u);
	vec3 U = normalize(dir_u);
	vec3 V = vec3(0.0, 1.0, 0.0);
	vec3 cc = raiz + U * R;
	vec3 p = cc + r * (-U * cos(th) + V * sin(th)) + V * (fo_punta * 0.62 * u);
	float tri = abs(fract(u * 3.0) - 0.5) * 2.0;                                    // rayo: tres tramos en zigzag
	vec3 pz = raiz + V * (fo_punta * 1.55 * u) + U * ((tri - 0.5) * 0.26 * smoothstep(0.0, 0.25, u));
	p = mix(p, pz, fo_zig);
	p += U * fo_llama * 0.08 * sin(TIME * 3.2 + u * 7.0) * u * u;                      // fuego: la lengua se mece
	p += U * fo_llama * 0.05 * sin(TIME * 5.1 + u * 11.0) * u;
	return p;
}
vec3 camino_q(float u) {
	float q = u * 4.0;                                                                // hielo: cuatro tramos rectos
	float i = floor(min(q, 3.999));
	vec3 pq = mix(camino(i / 4.0), camino((i + 1.0) / 4.0), q - i);
	return mix(camino(u), pq, fo_faceta);
}
void vertex() {
	float u = clamp(UV.x, 0.0, 1.0);
	float a = UV.y * 6.2831853;
	vec3 V = vec3(0.0, 1.0, 0.0);
	vec3 U = normalize(dir_u);
	vec3 W = normalize(cross(U, V));
	vec3 c = camino_q(u);
	vec3 T = normalize(camino_q(min(u + 0.02, 1.0)) - camino_q(max(u - 0.02, 0.0)));
	vec3 N1 = normalize(cross(W, T));
	// radio: grueso en la raíz (se funde con el cuerpo) y se cierra en la punta, redondeado
	float expo = mix(0.78, 0.45, fo_roca);
	expo = mix(expo, 1.3, fo_llama);
	expo = mix(expo, 1.0, fo_zig);
	float rr = grosor_punta * pow(max(1.0 - u, 0.0), expo) * (1.0 + 0.7 * (1.0 - smoothstep(0.0, 0.2, u)));
	rr *= 1.0 + fo_llama * 0.25 * sin(u * 9.0 - TIME * 4.0);
	rr *= 1.0 + fo_roca * 0.1 * sin(u * 9.0 + a * 2.0);                        // tierra: rugosa, a bultos
	rr *= mix(1.0, 0.75, fo_zig);
	float pent = cos(3.14159265 / 5.0) / cos(mod(a, 6.2831853 / 5.0) - 3.14159265 / 5.0);   // hielo: sección pentagonal
	rr *= mix(1.0, pent * 1.1, fo_faceta);
	float tw = a + u * 4.7 * fo_remolino;                                              // viento: la cinta se retuerce
	float ex = mix(1.0, 0.5, fo_ola);                                                  // agua: sección plana y ancha (cresta)
	float ey = mix(1.0, 2.3, fo_ola);
	ex = mix(ex, 0.22, fo_remolino);
	ey = mix(ey, 3.1, fo_remolino);
	vec3 d = N1 * cos(tw) * ex + W * sin(tw) * ey;
	vec3 g = c + d * rr * corte;
	g = raiz + (g - raiz) * corte;
	vec3 ng = normalize(N1 * cos(tw) / max(ex, 0.05) + W * sin(tw) / max(ey, 0.05));
	pos_c = vec3(u, sin(a), 0.0);
	pos_l = g - vec3(0.0, 0.5, 0.0);
	nobj = ng;
	VERTEX = g;
	NORMAL = ng;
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
var material_punta: ShaderMaterial = null         ## gelatina de la punta posterior (comparte uniforms con `material_cuerpo`)
var _punta: MeshInstance3D = null
var _vfx: Array[GPUParticles3D] = []              ## emisores de partículas (se crean la primera vez que el limo se tiñe; neutro no cuesta nada)
var _vfx_cintas: Array[MeshInstance3D] = []       ## cintas de aire del viento
var _vfx_elem: String = "#"                       ## elemento para el que están configurados («#» = ninguno todavía)
var _vfx_nodo: Node3D = null                      ## contenedor «Vfx» bajo Escala (crece con el limo grande)
static var _sh_vfx: Shader = null
static var _sh_cinta: Shader = null
var _trz_patron_ant: int = 0
var _trz_patron_nue: int = 0
var _trz_c_ant: Array = [Color.WHITE, Color.WHITE]   ## [principal, secundario] del dibujo que se va
var _trz_c_nue: Array = [Color.WHITE, Color.WHITE]   ## ídem del que llega
var _trz_fund: float = 1.0                        ## 0..1: fundido entre el dibujo viejo y el nuevo
var _trz_tiempo: float = 0.0                      ## reloj del trazo: se detiene al congelarse
var _trz_longitud: float = 2.0
var _forma: Dictionary = FORMA_NEUTRA.duplicate()   ## silueta actual (parámetros de FORMA_NEUTRA, animados hacia la del elemento)
var _forma_obj: Dictionary = FORMA_NEUTRA.duplicate()
var _rez: Vector3 = Vector3.ZERO                  ## cuánto se ha quedado atrás la tinta (u locales del cuerpo)
var _rez_v: Vector3 = Vector3.ZERO
var _pos_prev: Vector3 = Vector3.ZERO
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
	_param("color_elemento", Pulso3D.COLOR_BASE)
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

	_construir_punta()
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


## Tubo de la punta posterior: solo da (u, ángulo) en el UV; el shader pone el camino, el radio y la sección de cada elemento.
func _construir_punta() -> void:
	var sh := Shader.new()
	var i: int = CODIGO_GELATINA.find("void vertex()")
	var j: int = CODIGO_GELATINA.find("void fragment()")
	var frag: String = CODIGO_GELATINA.substr(j).replace("float alfa = mix(0.07, 0.85, pow(fres, 0.9))", "float alfa = mix(PUNTA_ALFA_CENTRO, 0.92, pow(fres, 0.9))").replace("float cg = carga * tinte_cuerpo;", "float cg = carga * min(1.0, tinte_cuerpo + 0.15);").replace("	ALBEDO = col;", "	float gr = 1.0 - pos_c.x;\n	col = mix(col, mix(vec3(dot(el, vec3(0.333))), el, 1.3), cg * 0.7);\n	col = mix(col, el * vec3(0.55, 0.68, 0.9), cg * 0.5 * gr);\n	col += vec3(0.14) * (1.0 - gr) * (1.0 - gr);\n	ALBEDO = col;")   # la punta es más densa: un tubo, no una lámina
	sh.code = CODIGO_GELATINA.substr(0, i) + CODIGO_PUNTA_VERTEX.replace("PUNTA_ALFA_CENTRO", str(PUNTA_ALFA_CENTRO)) + frag.replace("PUNTA_ALFA_CENTRO", str(PUNTA_ALFA_CENTRO))
	material_punta = ShaderMaterial.new()
	material_punta.shader = sh
	material_punta.render_priority = -1                              # antes que el velo del cuerpo: el cuerpo se superpone a su raíz
	material_punta.set_shader_parameter("raiz", PUNTA_RAIZ)
	material_punta.set_shader_parameter("dir_u", PUNTA_DIR)
	material_punta.set_shader_parameter("grosor_punta", PUNTA_GROSOR)
	material_punta.set_shader_parameter("color_elemento", Pulso3D.COLOR_BASE)
	var vs := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for a in PUNTA_ANILLOS + 1:
		for k in PUNTA_LADOS + 1:
			vs.append(Vector3.ZERO)
			uvs.append(Vector2(float(a) / PUNTA_ANILLOS, float(k) / PUNTA_LADOS))
	for a in PUNTA_ANILLOS:
		for k in PUNTA_LADOS:
			var c0: int = a * (PUNTA_LADOS + 1) + k
			idx.append_array(PackedInt32Array([c0, c0 + 1, c0 + PUNTA_LADOS + 1, c0 + 1, c0 + PUNTA_LADOS + 2, c0 + PUNTA_LADOS + 1]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	malla.custom_aabb = AABB(Vector3(-1.2, -0.2, -1.6), Vector3(2.4, 2.4, 2.4))
	_punta = MeshInstance3D.new()
	_punta.name = "Punta"
	_punta.mesh = malla
	_punta.material_override = material_punta
	_punta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_punta.extra_cull_margin = 2.0
	_squash.add_child(_punta)


## Pasa un uniform a la gelatina del cuerpo Y a la de la punta (comparten aspecto).
func _param(nombre: String, valor: Variant) -> void:
	if material_cuerpo != null:
		material_cuerpo.set_shader_parameter(nombre, valor)
	if material_punta != null:
		material_punta.set_shader_parameter(nombre, valor)


## Tinta neutra: la de la barra de tinta del juego, acercada al añil.
func _tinta_neutra() -> Color:
	return COLOR_TINTA_JUEGO.lerp(COLOR_ANIL, ANIL_MEZCLA)


## Colores [principal, secundario] del trazo de un elemento. Fuego: rojos y naranjas (nunca amarillo); agua: la paleta del agua del mundo;
## el resto, el color de su runa (`Pulso3D.COLORES`).
func _colores_trazo(p_elem: String) -> Array:
	match p_elem:
		"fuego":
			return [Color(0.64, 0.06, 0.03), Color(0.82, 0.14, 0.03)]
		"agua":
			return [PALETA_AGUA.HONDO, PALETA_AGUA.SOMERO]
		"tierra":
			var t: Color = Pulso3D.color_de("tierra")
			return [t.darkened(0.6), Color(0.80, 0.50, 0.14)]
		"":
			var n: Color = _tinta_neutra()
			return [Color.from_hsv(n.h, 0.95, 0.34), Color.from_hsv(n.h + 0.02, 0.85, 0.52)]   # añil saturado y oscuro, como tinta
		"hielo":
			return [Color(0.13, 0.15, 0.52), Color(0.30, 0.38, 0.80)]                # añil de escarcha
		"rayo":
			return [Color(0.50, 0.28, 0.01), Color(0.78, 0.50, 0.02)]                # ámbar oscuro sobre el dorado
		"viento":
			return [Color(0.10, 0.45, 0.50), Color(0.30, 0.68, 0.70)]
		_:
			var c: Color = Pulso3D.color_de(p_elem)
			return [c.darkened(0.45), c.darkened(0.15)]


## Punto de la línea central de la pincelada (t de 0 a 1), en coordenadas locales de la esfera de radio 0,5. Un arco abierto de ARCO grados que
## baja de radio y se va hacia atrás (z negativa) y hacia la raíz de la punta posterior. La profundidad sigue la curvatura de la gelatina.
func _punto_trazo(t: float) -> Vector3:
	var ang: float = deg_to_rad(TRAZO_ANGULO_INI + t * TRAZO_ARCO)
	var r: float = lerpf(1.0, TRAZO_RADIO_FIN, t)
	var x: float = TRAZO_CENTRO.x + cos(ang) * r * TRAZO_RADIOS.x + 0.03 * sin(t * 9.0)
	var y: float = TRAZO_CENTRO.y + sin(ang) * r * TRAZO_RADIOS.y + 0.02 * sin(t * 7.0 + 1.0)
	var zf: float = sqrt(maxf(0.25 - x * x - y * y, 0.01))
	var prof: float = lerpf(TRAZO_PROFUNDIDAD, TRAZO_PROF_FIN, smoothstep(0.62, 1.0, t))
	var p: Vector3 = Vector3(x, 0.0, 0.0) + TRAZO_VISTA_ARRIBA * y + TRAZO_VISTA * (zf * prof)   # x, y = coordenadas EN PANTALLA: la «C» se dibuja de cara a la cámara del juego
	return p


## Cinta de la pincelada: sigue `_punto_trazo` por dentro de la gelatina; 5 vértices a lo ancho (abombada, con el centro hacia fuera) y una
## segunda capa más oscura por debajo y algo más ancha que le da grosor. UV: x a lo largo (0 = arranque grueso junto al núcleo, 1 = final fino),
## y a lo ancho (0,5 = el eje). El ancho de la pincelada y el dibujo los pone el shader; la malla solo da el hueco (`TRAZO_MARGEN`).
func _construir_trazo() -> void:
	var n: int = TRAZO_SEGMENTOS
	var pts: Array[Vector3] = []
	for i in n + 1:
		pts.append(_punto_trazo(float(i) / n))
	var medio: float = TRAZO_ANCHO * TRAZO_MARGEN * 0.5
	var vs := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ns := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	_trz_longitud = 0.0
	const ANCHO_V: int = 5
	for capa in 2:
		var base: int = vs.size()
		for i in n + 1:
			var a: Vector3 = pts[maxi(i - 1, 0)]
			var b: Vector3 = pts[mini(i + 1, n)]
			var tg: Vector3 = (b - a).normalized()
			var nor: Vector3 = pts[i].normalized()   # normal de la esfera (hacia fuera)
			var lado: Vector3 = tg.cross(nor).normalized()
			var u: float = float(i) / n
			for k in ANCHO_V:
				var off: float = (float(k) / (ANCHO_V - 1) - 0.5) * 2.0
				var q: Vector3 = pts[i] + lado * off * medio * (1.12 if capa == 1 else 1.0)
				q += nor * (-TRAZO_VOLUMEN * off * off * 3.0 + (TRAZO_VOLUMEN * (-1.2 if capa == 1 else 0.6)))
				vs.append(q)
				ns.append(nor)
				uvs.append(Vector2(u, float(k) / (ANCHO_V - 1)))
				cols.append(Color(float(capa), 0.0, 0.0, 1.0))
			if capa == 0 and i < n:
				_trz_longitud += pts[i].distance_to(pts[i + 1])
			if i < n:
				for k in ANCHO_V - 1:
					var c0: int = base + i * ANCHO_V + k
					idx.append_array(PackedInt32Array([c0, c0 + 1, c0 + ANCHO_V, c0 + 1, c0 + ANCHO_V + 1, c0 + ANCHO_V]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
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
	_trazo.extra_cull_margin = 1.0
	_cuerpo.add_child(_trazo)
	_trazo_subir_uniforms()

## Color claro del contorno del elemento actual (o de la muerte); neutro = blanco nacarado.
func _rim_elemento() -> Color:
	if _muerte > 0.5 and material_cuerpo != null:
		return (material_cuerpo.get_shader_parameter("color_elemento") as Color).lightened(0.4)
	if elemento == "":
		return RIM_NEUTRO
	return RIMS.get(elemento, Pulso3D.color_de(elemento).lightened(0.45))


## Parámetros de silueta de un elemento (los de FORMA_NEUTRA con las diferencias de FORMAS).
func _forma_de(p_elem: String) -> Dictionary:
	var f: Dictionary = FORMA_NEUTRA.duplicate()
	f.merge(FORMAS.get(p_elem, {}), true)
	return f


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
		var d := Vector4(_rng.randf_range(0.2, 0.34) * (1.0 if _rng.randf() < 0.5 else -1.0), _rng.randf_range(-0.34, -0.12), _rng.randf_range(0.05, 0.11), _rng.randf() * TAU)
		_datos_burbuja.append(d)
		m.position = Vector3(d.x, _rng.randf_range(-0.22, 0.08), d.y)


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
		_param("color_elemento", Pulso3D.color_de(elemento))
		_param("tono_cuerpo", TONOS_CUERPO.get(elemento, Color(0, 0, 0, 0)))
		_param("centro_color", CENTROS.get(elemento, Color(0, 0, 0, 0)))
	_muerte = 0.0
	_forma_obj = _forma_de(elemento)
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
		_param("flash_color", _flash_color)
		_param("flash_fuerza", _flash_fuerza)
	if _estado == "salto" or _estado == "dividir":
		return
	_estado = "golpe"
	_te = 0.0


## Tarea E3 (1/11): la muerte por elemento tiñe el cuerpo de `color` (carbón del fuego, azul claro del hielo): el tinte del elemento (`color_elemento`) pasa a ser éste y la carga sube a 1.
func tenir_muerte(color: Color) -> void:
	if material_cuerpo != null:
		_param("color_elemento", color)
		_param("tono_cuerpo", Color(0, 0, 0, 0))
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
		h._forma = _forma.duplicate()                    # y con la misma silueta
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
#  VFX alrededor del limo teñido
# ---------------------------------------------------------------------------------------------------------------------

func _gradiente(paradas: Array) -> GradientTexture1D:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for s in paradas:
		offs.append(float(s[0]))
		cols.append(s[1] as Color)
	g.offsets = offs
	g.colors = cols
	var gt := GradientTexture1D.new()
	gt.gradient = g
	gt.width = 64
	return gt


func _curva(e: Vector3) -> CurveTexture:
	var c := Curve.new()
	c.add_point(Vector2(0.0, e.x))
	c.add_point(Vector2(0.4, e.y))
	c.add_point(Vector2(1.0, e.z))
	var ct := CurveTexture.new()
	ct.curve = c
	ct.width = 32
	return ct


## Configura (o crea) los emisores del elemento. Neutro, muerte y VFX_ACTIVO = false: no se crea nada.
func _vfx_configurar(p_elem: String) -> void:
	if p_elem == _vfx_elem:
		return
	_vfx_elem = p_elem
	var lista: Array = VFX.get(p_elem, []) if VFX_ACTIVO else []
	if lista.is_empty() and p_elem != "viento":
		for v in _vfx:
			v.emitting = false
		for c in _vfx_cintas:
			c.visible = false
		return
	if _vfx_nodo == null:
		_vfx_nodo = Node3D.new()
		_vfx_nodo.name = "Vfx"
		_escala.add_child(_vfx_nodo)
	if _sh_vfx == null:
		_sh_vfx = Shader.new()
		_sh_vfx.code = CODIGO_VFX
	for i in lista.size():
		if i >= _vfx.size():
			var np := GPUParticles3D.new()
			np.name = "Particulas" + str(i + 1)
			np.local_coords = true
			np.visibility_aabb = AABB(Vector3(-1.6, -0.8, -1.6), Vector3(3.2, 3.2, 3.2))
			np.draw_order = GPUParticles3D.DRAW_ORDER_INDEX
			np.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var q := QuadMesh.new()
			q.size = Vector2.ONE
			np.draw_pass_1 = q
			_vfx_nodo.add_child(np)
			_vfx.append(np)
		var d: Dictionary = lista[i]
		var gp: GPUParticles3D = _vfx[i]
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
		pm.emission_sphere_radius = 1.0
		pm.emission_shape_scale = VFX_FORMA_EMISION
		pm.emission_shape_offset = VFX_CENTRO
		pm.direction = d["dir"]
		pm.spread = d["spread"]
		pm.initial_velocity_min = float(d["vel"].x) * VFX_VELOCIDAD
		pm.initial_velocity_max = float(d["vel"].y) * VFX_VELOCIDAD
		pm.gravity = (d["grav"] as Vector3) * VFX_VELOCIDAD
		pm.scale_min = float(d["tam"].x) * VFX_TAMANO
		pm.scale_max = float(d["tam"].y) * VFX_TAMANO
		pm.scale_curve = _curva(d["esc"])
		pm.color_ramp = _gradiente(d["colores"])
		pm.angle_min = -float(d["giro"])
		pm.angle_max = float(d["giro"])
		gp.process_material = pm
		gp.amount = maxi(1, roundi(float(d["n"]) * VFX_CANTIDAD))
		gp.lifetime = float(d["vida"]) / VFX_VELOCIDAD
		gp.explosiveness = float(d["expl"])
		gp.randomness = 0.5
		gp.preprocess = float(d["vida"]) * 0.6                    # nace ya con partículas en vuelo
		var m := ShaderMaterial.new()
		m.shader = _sh_vfx
		m.render_priority = -2 if bool(d.get("atras", false)) else 6      # «atrás»: se pinta ANTES que el cuerpo y solo asoma por la silueta (no tapa la cara)
		m.set_shader_parameter("forma", int(d["forma"]))
		(gp.draw_pass_1 as QuadMesh).material = m
		gp.visible = true
	for i in range(lista.size(), _vfx.size()):
		_vfx[i].emitting = false
	if p_elem == "viento":
		_vfx_construir_cintas()
	for c in _vfx_cintas:
		c.visible = p_elem == "viento"


func _vfx_construir_cintas() -> void:
	if not _vfx_cintas.is_empty():
		return
	if _sh_cinta == null:
		_sh_cinta = Shader.new()
		_sh_cinta.code = CODIGO_CINTA
	for d in VFX_CINTAS:
		var n: int = 28
		var vs := PackedVector3Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		var arco: float = deg_to_rad(float(d["arco"]))
		var w: float = float(d["ancho"])
		for i in n + 1:
			var u: float = float(i) / n
			var a: float = u * arco
			var r: float = float(d["radio"]) * (1.0 - 0.18 * u)
			var y: float = 0.1 * sin(u * PI * 1.5)
			for k in 2:
				var rr: float = r + (w if k == 1 else -w) * (0.4 + 0.6 * sin(u * PI))
				vs.append(Vector3(cos(a) * rr, y, sin(a) * rr))
				uvs.append(Vector2(u, float(k)))
		for i in n:
			var c0: int = i * 2
			idx.append_array(PackedInt32Array([c0, c0 + 1, c0 + 2, c0 + 1, c0 + 3, c0 + 2]))
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = idx
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = "Cinta" + str(_vfx_cintas.size() + 1)
		mi.mesh = malla
		var m := ShaderMaterial.new()
		m.shader = _sh_cinta
		m.render_priority = 6
		m.set_shader_parameter("color", VFX_COLOR_CINTA)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 1.0
		mi.position = VFX_CENTRO + Vector3(0.0, float(d["alto"]) - 0.1, 0.0)
		mi.rotation_degrees = Vector3(float(d["incl"]), 0.0, -float(d["incl"]) * 0.6)
		_vfx_nodo.add_child(mi)
		_vfx_cintas.append(mi)


## Cada fotograma: configura el elemento si cambió, apaga todo al congelar o tras la muerte, y gira las cintas del viento.
func _animar_vfx(delta: float) -> void:
	var quiere: String = elemento if (elemento != "" and _muerte < 0.5) else ""
	if quiere != _vfx_elem:
		_vfx_configurar(quiere)
	if _vfx_nodo == null:
		return
	var activo: bool = quiere != "" and congelado < VFX_TOLERANCIA_CONGELADO and _carga > 0.3 and _squash.visible
	var n_emisores: int = (VFX.get(_vfx_elem, []) as Array).size()
	for i in _vfx.size():
		_vfx[i].emitting = activo and i < n_emisores
		_vfx[i].visible = activo and i < n_emisores
	for i in _vfx_cintas.size():
		var c: MeshInstance3D = _vfx_cintas[i]
		c.visible = activo and _vfx_elem == "viento"
		c.rotation.y += deg_to_rad(float(VFX_CINTAS[i]["vel"])) * delta * VFX_VELOCIDAD


## Cuántos nodos y partículas añade este limo ahora mismo (para medir el coste): [nodos, partículas vivas posibles].
func vfx_coste() -> Array:
	var nodos: int = 0
	var parts: int = 0
	if _vfx_nodo != null:
		nodos = 1
		for v in _vfx:
			if v.emitting:
				nodos += 1
				parts += v.amount
		for c in _vfx_cintas:
			if c.visible:
				nodos += 1
	return [nodos, parts]


## Hay VFX encendido (emisores emitiendo o cintas visibles).
func vfx_activo() -> bool:
	for v in _vfx:
		if v.emitting:
			return true
	for c in _vfx_cintas:
		if c.visible:
			return true
	return false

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
	_animar_vfx(delta)
	_param("carga", _carga)
	material_punta.set_shader_parameter("corte", 1.0 - smoothstep(0.0, 1.0, congelado))
	_param("congelado", congelado)
	_param("aplastar", _temblor)
	_param("flash_color", _flash_color)
	_param("flash_fuerza", _flash_fuerza)
	_param("tinte_cuerpo", lerpf(TINTE_CUERPO, TINTE_CUERPO_MUERTE, _muerte))
	_param("rim_color", RIM_NEUTRO.lerp(_rim_elemento(), _carga))
	_param("rim_fuerza", RIM_FUERZA)
	_param("rim_emision", RIM_EMISION * (0.45 if (elemento == "tierra" or elemento == "rayo") else 1.0))
	_param("interior", INTERIOR_OSCURO)
	_param("sombra_toon", SOMBRA_TOON)
	_animar_trazo(delta)


## La tinta fluye por el trazo (se para al congelarse), el dibujo se funde con el nuevo y el trazo espesa y satura si el limo es grande.
func _animar_trazo(delta: float) -> void:
	_animar_forma(delta)
	_animar_rezago(delta)
	_trz_fin()
	_trz_fund = move_toward(_trz_fund, 1.0, delta / T_FUNDIDO_TRAZO)
	_trz_tiempo += delta * (1.0 - congelado)
	material_trazo.set_shader_parameter("tt", _trz_tiempo)
	material_trazo.set_shader_parameter("fase", _trz_tiempo * TRAZO_FLUJO)
	material_trazo.set_shader_parameter("grande", _g)
	material_trazo.set_shader_parameter("congelado", congelado)
	material_trazo.set_shader_parameter("destello", 0.35 * _destello)
	_trazo_subir_uniforms()


## La silueta pasa suavemente (T_FORMA) a la del elemento y vuelve al neutro con `cargar("")`; el trazo recibe las mismas formas.
func _animar_forma(delta: float) -> void:
	for k in _forma:
		_forma[k] = move_toward(float(_forma[k]), float(_forma_obj[k]), delta / T_FORMA)
	for k in _forma:
		_param("fo_" + String(k), float(_forma[k]))
	material_trazo.set_shader_parameter("f_llama", float(_forma["llama"]))
	material_trazo.set_shader_parameter("f_zig", float(_forma["zig"]))
	material_trazo.set_shader_parameter("f_ola", float(_forma["ola"]))
	material_trazo.set_shader_parameter("f_roca", float(_forma["roca"]))
	material_trazo.set_shader_parameter("f_faceta", float(_forma["faceta"]))


## La tinta se queda rezagada respecto al cuerpo: va por un muelle hacia «lo contrario de la velocidad» (y de cuánto se estira el cuerpo).
## Al saltar queda atrás; al aterrizar el cuerpo se frena y la tinta sigue un instante, rebota y se asienta.
func _animar_rezago(delta: float) -> void:
	var dt: float = maxf(delta, 0.0001)
	var vel: Vector3 = (position - _pos_prev) / dt
	_pos_prev = position
	if vel.length() > 30.0:                                   # un teletransporte (colocar el limo) no es movimiento
		vel = Vector3.ZERO
	var tgt: Vector3 = -vel * TRAZO_REZAGO
	tgt.y += -(_sq - 1.0) * 0.25
	tgt.x += -(_sx - 1.0) * 0.0
	tgt = tgt.limit_length(0.3) * (1.0 - congelado)
	var esc: float = maxf(_escala.scale.x, 0.01)
	tgt = Vector3(tgt.x / esc / _cuerpo.scale.x, tgt.y / esc / _cuerpo.scale.y, tgt.z / esc / _cuerpo.scale.z)
	var pasos: int = maxi(1, ceili(dt / 0.01))
	var h: float = dt / pasos
	for _i in pasos:
		_rez_v += ((tgt - _rez) * TRAZO_MUELLE - _rez_v * TRAZO_AMORTIGUA) * h
		_rez += _rez_v * h
	material_trazo.set_shader_parameter("rezago", _rez)


## Respiración de la pincelada: se contrae y se abre despacio, como si se estuviera dibujando.
func _trz_fin() -> void:
	var c: float = 0.5 + 0.5 * sin(_trz_tiempo * TAU / TRAZO_T_RESPIRA)
	material_trazo.set_shader_parameter("fin", 1.0 - 0.2 * TRAZO_RESPIRA * c)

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
	_cara.position = Vector3(0.0, -0.64 * float(_forma["bajo"]) * (1.0 - c), 0.06 * c)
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
		if p.y > 0.1:
			p.y = -0.2
			d.x = _rng.randf_range(0.2, 0.34) * (1.0 if _rng.randf() < 0.5 else -1.0)
			d.y = _rng.randf_range(-0.34, -0.12)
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
	_param("intensidad", _g)
	var comp := Vector3(1.0 / _cuerpo.scale.x, 1.0 / _cuerpo.scale.y, 1.0 / _cuerpo.scale.z)
	var r: float = lerpf(RADIO_NUCLEO, RADIO_NUCLEO_GRANDE, _g) * 2.0 * (1.0 + 0.04 * late * (0.4 + 0.6 * _carga) + 0.35 * _destello)
	_nucleo.scale = Vector3.ONE * r * comp
	var ini: Vector3 = _punto_trazo(0.0)
	_nucleo.position = ini - Vector3(0.0, 0.0, DETRAS_NUCLEO)   # fundido con el arranque grueso de la pincelada, también en el bloque de hielo

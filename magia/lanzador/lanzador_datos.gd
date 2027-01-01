# Lanzador3D, capa 1 de 10: datos: constantes, señales, variables y static vars del Lanzador.
extends Grimorio

## --- Capas de física del Test 3 ---
const CAPA_REACTIVO: int = 1 << 8    ## capa 9: lo que implementa on_spell_hit

## 19/11: los hechizos de haz se lanzan con el gesto de la mano extendida, sostenido lo que dura el haz. A false, el gesto de siempre (el del proyectil).
const GESTO_HAZ: bool = true

const CAPA_BLOQUEO: int = 1 << 9     ## capa 10: zonas que paran proyectiles

const CAPA_SOLIDO: int = Terreno3D.CAPA_SOLIDO     ## capa 11: colisión REAL de las piezas del nivel .tscn (6.10); el valor vive en Terreno3D (M1)

## --- Modo lanzar (§0b) ---
const TIEMPO_LANZAR: float = 0.3           ## Engine.time_scale mientras se apunta (5.2; Pablo lo confirmó el 6/10)

const TIEMPO_LIBRO: float = 0.3             ## Engine.time_scale con el libro abierto: ya no pausa, los goblins siguen (5.2)

const RALENTIZADO: float = TIEMPO_LANZAR

const ALCANCE_ORIGEN: float = 3.0           ## casillas: radio del anillo que se dibuja al apuntar (el hechizo NO nace ahí: 5.1)

const RADIO_MIN_POSICION: float = 1.0       ## casillas libres alrededor de la jugadora al usar el glifo Posición (solo con POSICION_BAJO_PIES apagado)

## 24/12/2026 (Pablo: «Bajo los pies», variante B): con Posición la propia casilla también vale y no hay distancia mínima. false = la regla anterior.
static var POSICION_BAJO_PIES: bool = true

## 27/12/2026 (MS-1044, Pablo): con el glifo Posición la casilla apuntada puede ser una CORNISA (muro de agua o de tierra y bloque de tierra se ponen arriba: el bloque se apoya en la cornisa, `construir_tierra`), y al muro
## de agua, que no levanta terreno, Posición deja de aplicarle las reglas del bloque de tierra. false = la regla anterior.
static var POSICION_SOBRE_CORNISA: bool = true

const TOLERANCIA_ALCANCE_U: float = 0.05    ## u: holgura al comparar el origen con el borde del anillo (el origen vivo se recorta justo en el borde)

const ARRASTRE_MINIMO: float = 0.45        ## casillas: menos que esto es un clic, no un arrastre

const TIEMPO_MAX_MODO: float = 12.0         ## segundos de reloj: pasado esto se cancela solo

const PREVER_REACCIONES: bool = true         ## 28/10 · A3: pintar en el indicador lo que el hechizo haría al soltar (PrevisionReaccion3D, con PrevisionHechizo.prever_rapido)

const TIEMPO_PAGINA: float = 0.7            ## 27/10 · A1: Engine.time_scale en el lanzamiento RÁPIDO (mantener 1/2/3). Más suave que el 0,3 del libro porque aquí te mueves; Pablo lo afina en el playtest

## 6/11/2026 · C1 SOBRECARGA DE PÁGINA (PROPUESTAS_COMBATE bloque C; Hades II, Omega): mantener 1/2/3 más de `T_SOBRECARGA` s (reloj real) antes de soltar lanza el hechizo sobrecargado: `Hechizo.potencia`
## (la G de `Dano`, que `Combate3D.decidir_golpe` ya multiplica) pasa a `G_SOBRECARGA` y la tinta cuesta ×`TINTA_SOBRECARGA`. Solo en el lanzamiento RÁPIDO; el libro abierto no cambia. Sin tinta para el doble
## sale normal, con aviso. Fallo que evita: sin esto el golpe fuerte de una página no tenía ningún precio que decidir y G seguía siendo un campo que nadie ponía.
const T_SOBRECARGA: float = 0.8

const G_SOBRECARGA: float = 1.5

const TINTA_SOBRECARGA: float = 2.0

const TEMBLOR_SOBRECARGA: float = 0.05        ## Vfx3D.temblor al completarse el anillo

const AVISO_SIN_TINTA_SOBRECARGA: String = "Sin tinta para sobrecargar"

const ROTULO_SOBRECARGA: String = "¡Sobrecarga!"

## 10/12/2026 · HAZ SOSTENIDO (Pablo: «con haz podrás sostener el hechizo para extenderlo»; los números, en `Hechizo.HAZ_SOSTENIDO_*`). Lanzamiento RÁPIDO (el ámbito de la sobrecarga): el haz sale como siempre
## (mantener la tecla de la página para apuntar, soltar para lanzar). Si, MIENTRAS el haz se ve (`HAZ_DURA_S` + permanencia), se vuelve a pulsar y MANTENER esa misma tecla, el haz sigue saliendo en la misma
## dirección y se alarga hasta `HAZ_SOSTENIDO_MAX` casillas; soltar lo corta. Cuesta `HAZ_SOSTENIDO_TINTA_S` × el coste de la página por segundo, dura como mucho `HAZ_SOSTENIDO_MAX_S` s y la jugadora
## se queda quieta con la mano al frente (golpe, libro abierto o cualquier bloqueo lo cortan). Las casillas nuevas reciben el golpe del elemento UNA vez; las ya cubiertas no se repiten. La sobrecarga no cambia.
## 18/12/2026 (Pablo: «la flecha golpea, el haz calienta»): con `HAZ_SOSTENIDO_CRECE` = 0 ya no se alarga; CALIENTA durante el contacto pagado (`_calentar_tocados`).
const AVISO_HAZ_SIN_TINTA: String = "Sin tinta: el haz se corta"

const MARGEN_PASO_HAZ_S: float = 0.15          ## s extra que se ve un paso intermedio del haz sostenido por encima de `HAZ_SOSTENIDO_PASO_S` (que no parpadee entre uno y el siguiente)

const COLOR_ROTULO_SOBRECARGA: Color = Color(1.0, 0.82, 0.25)

## C4 (6/11/2026): como mucho `MAX_BARRERAS_VIVAS` barreras de la jugadora a la vez (Echoes of Wisdom, la energía de Tri): al lanzar la siguiente, la más antigua se disuelve. Fallo que evita: apilar
## barreras sin límite trivializaba el puzle y los combates (un muro por cada recarga de 3 s).
const MAX_BARRERAS_VIVAS: int = 3

const ROTULO_DISUELVE: String = "Se disuelve"

const ALTO_ROTULO_DISUELVE: float = 1.2        ## u sobre el punto donde nació la barrera

const COLOR_ROTULO_DISUELVE: Color = Color(0.8, 0.85, 0.95)

## --- Lo que sale ---
const ALCANCE_FLECHA: float = 3.0           ## casillas (6.5: bola pequeña, alcance corto)

const RADIO_BOLA: float = 0.25               ## metros (≈ media casilla de diámetro)

const FUERZA_EMPUJE: float = 2600.0         ## la del 2D; Combate3D la reduce a su escala

## --- Tierra e hielo con duración (§0b) ---
## --- Barrera-burbuja (Fase 12, 16/10; referencia: la burbuja de agua de Sidon en TotK, vídeo de Pablo 15/10) ---
## Una esfera que envuelve al jugador, le sigue, para el PRIMER impacto que la toque y revienta. Sustituye a la cúpula con escudo de vida
## (VIDA_ESCUDO y la resistencia ×1,5 por barrera repetida se retiran: repetir la barrera es una burbuja nueva, no una más dura).
const RADIO_BURBUJA: float = 1.3             ## u de mundo: radio de la esfera que para golpes, flechas y elementos

const ALTO_BURBUJA: float = 0.9              ## u: el centro de la esfera sobre los pies del jugador

## Qué le pasa al mundo cuando la burbuja `barrera` revienta con el elemento `recibido`: [nombre de la reacción, elemento de la
## AccionElemental que se aplica en el punto]. Lo que no está aquí no reacciona (la salpicadura del elemento de la burbuja sí sale
## siempre) y la TIERRA absorbe cualquier cosa sin más.
const REACCIONES_BURBUJA: Dictionary = {
	"agua": {"fuego": ["vapor", "fuego"]},       # el fuego evapora la burbuja: vapor (y se quita el agua que hubiera en el punto)
	"fuego": {"agua": ["vapor", "fuego"]},       # y al revés: el agua apaga la burbuja de fuego
	"hielo": {"fuego": ["charco", "agua"]},      # el hielo se funde: un charco donde estalla
}

## --- Barrera que protege (6.3) ---
const MULT_VIDA_BARRERA: float = 2.0        ## la barrera quieta dura el doble que antes...

const VIDA_MIN_BARRERA: float = 6.0         ## ...y como poco esto (s)

const MAX_TIERRA_APILADA: int = 1           ## bloques de tierra uno encima de otro

const MAX_NIVELES_TIERRA: int = 8           ## tope de bloques vivos a la vez (FIFO)

const DURACION_TIERRA: float = 25.0         ## segundos

## (C2, 3/11: aquí estaba `DURACION_HIELO`, el segundo reloj de 20 s del hielo. La duración es `EstadosSuelo3D.DURA["helada"]` y nadie más la cuenta; `hielo_permanente` sigue valiendo.)
const AVISO_CADUCA: float = 3.0             ## segundos finales en que parpadea

## --- El repertorio del Test 3: los seis elementos, nueve sellos (sin `pilar` ni `retardo`) ---
## LIBRO (12/11, Pablo: «el libro de los dos círculos abajo como libro oficial en todos los mapas»): TODAS las progresiones usan `LIBROS["avanzado"]`
## (spellbook.gd): el círculo mágico arriba (dos medallones de sello y una corona de 6 huecos de glifo) y DOS CÍRCULOS DE DIBUJO abajo (sellos a la izquierda,
## glifos a la derecha). Los huecos de la corona se abren por orden según `glifos_por_pagina` (los demás salen tapados, diario 463); los engarces de glifo fijan el
## total (diario 458). Dos sellos por página desde el principio: la tabla de parejas (`CombosSellos`) ya vale en el Bosque. Antes (16/10–12/11) era «bosque»
## (grimorio_bosque.png, tres huecos abajo), que sigue en `LIBROS` para las pruebas que lo piden a mano; `Repertoire.cambiar_libro` y `libro_conseguido` quedan
## para un libro futuro que dé la aventura.
## --- Progresión en 3D: qué tienes en cada nivel (vocabulario del diseño: SELLO = elemento, GLIFO = forma) ---
## `Repertoire` ya hace que el libro solo enseñe lo activo; aquí se decide QUÉ está activo, y cuántas páginas (libros) hay y
## cuántos glifos caben en una. «todo» es el banco de pruebas de siempre (Test 3). La clave se elige con el nombre del nivel
## (`mundo.nivel`); si no hay una con ese nombre vale «todo». Para probar un nivel concreto sin tocar el mundo: PROGRESION_FORZADA.
## `capacidad` = [elementos, glifos] que caben en la página derecha del libro (Repertoire.max_elementos / max_glifos); sin ella, sin límite.
## El primer libro de la historia (27/10, Pablo): 4 elementos y 6 glifos, que se van ganando jugando. Un libro posterior traerá más.
const CAPACIDAD_PRIMER_LIBRO: Array = [4, 6]

const PROGRESIONES: Dictionary = {
	"todo": {"sellos": ["fuego", "agua", "viento", "tierra", "rayo", "hielo"],
		"glifos": ["flecha", "barrera", "haz", "muro", "altura", "levitacion", "repeticion", "rebote", "pulso", "perforar", "retorno", "buscar", "retardo", "suelo"],
		"paginas": 3, "glifos_por_pagina": 6, "libro": "avanzado"},
	# Primer nivel (Pablo, 8/10): UN sello y DOS glifos, una sola página, y como mucho dos glifos en ella.
	"nivel1": {"sellos": ["fuego"], "glifos": ["flecha", "barrera"], "paginas": 1, "glifos_por_pagina": 2, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO},
	# Bosque 1 (Fase 9, 9.9, Pablo 10/10): se empieza con FUEGO + FLECHA y una página (un hueco de sello, dos de glifo). El
	# sello de AGUA se recoge detrás de la telaraña (Bosque3D, zona `a`) y la BARRERA se compra al guardabosques por 20 de oro.
	"bosque": {"sellos": ["fuego"], "glifos": ["flecha"], "paginas": 1, "glifos_por_pagina": 2, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO},
	# Kit de pruebas (11.15, Pablo 12/10): el Bosque como laboratorio, con TODO el repertorio desde el principio, hielo incluido.
	# Se elige con `mundo.kit = "pruebas"`; el Bosque3D no quita ni bloquea nada de esto (solo desbloquea, y es idempotente).
	# 8/12/2026: + ᚱ raido (el pulso de la demo; antes solo llegaba por cofre y un nivel de pruebas no podía tener a la vez repetición, perforar y pulso: láminas de fuego del bosque, puzle 20).
	"pruebas": {"sellos": ["fuego", "agua", "viento", "tierra", "rayo", "hielo"],
		"glifos": ["flecha", "barrera", "haz", "muro", "altura", "levitacion", "repeticion", "rebote", "pulso", "perforar", "retorno", "buscar", "retardo", "suelo", "raido", "posicion"],      # 26/12/2026: + posicion, que ya se dibuja (el rombo ᛜ); la barrera sigue para los laboratorios, sin trazo
		"paginas": 3, "glifos_por_pagina": 6, "libro": "avanzado"},
	# 27/10: la Gruta Batida (docs/GRUTA_BATIDA.md), el nivel de la BARRERA: tres elementos (fuego, tierra, hielo) y solo flecha, barrera y línea, para que cada puzle se lea como «¿dónde y de qué levanto la barrera?».
	# El cofre del final da ᛉ permanencia (la barrera que dura).
	"barrera": {"sellos": ["fuego", "tierra", "hielo"], "glifos": ["flecha", "barrera", "haz", "muro"],
		"paginas": 3, "glifos_por_pagina": 4, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO},
	# 28/10 (Pablo: «la barrera como concepto, sin más elementos que el fuego»): la Gruta Batida nueva. FUEGO + FLECHA y nada más: los tótems enseñan la barrera
	# y el cofre del santuario da ᛜ (Puzle3D, `glifo=barrera`). La versión de tres elementos queda con el kit «barrera».
	"gruta": {"sellos": ["fuego"], "glifos": ["flecha"], "paginas": 1, "glifos_por_pagina": 2, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO},
	# 18/11 (Pablo): kit de la demo: solo fuego, agua y tierra (sin viento, hielo, rayo ni reacciones). Es el repertorio COMPLETO de la demo (el techo), no el de arranque:
	# cuando existan los cofres que dan cada sello y glifo, el arranque será fuego + flecha, como en «bosque».
	# 30/11 (Pablo: «mete en el kit el grimorio nv 1»): `grimorio` = nivel del libro con el que arranca el kit (`Equipo3D.nivel_grimorio`: 1 verde de aprendiz, un sello por página · 2 azul · 3 rojo).
	# Los tres kits de demo llevan el 1; un kit sin la clave lleva el de partida de siempre (`GRIMORIO_POR_DEFECTO`).
	"demo": {"sellos": ["fuego", "agua", "tierra"], "glifos": ["flecha", "haz", "muro", "barrera", "altura", "raido", "suelo"],
		"paginas": 3, "glifos_por_pagina": 6, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO, "grimorio": 1, "libro_ui": "verde"},
	# 22/11: el ARRANQUE de la demo, el kit de todas las escenas de la ruta (Bosque 01 v01, Bosque 02, Cueva, Cueva Resonante,
	# Monte Sumicio). Lo demás se gana: cofres `glifo=` / `sello=` (flags global.glifo.* / global.sello.*, que Puzle3D._restaurar_glifos rearma en cada nivel),
	# el agua de Marimanta y las hojas de grimorio (mejora `paginas`, que suma encima de estas 2). La barrera y la segunda página son las del TUTORIAL
	# (una minimazmorra-cueva que aún no existe, Pablo 22/11): mientras no exista, este kit las da; cuando exista, salen de aquí y las dan sus cofres.
	# 28/11 (ronda 6, Pablo): kit de los niveles PROTO de Bosque 01 y 02 (`BosqueProto01/02`): es para PROBAR puzles, así que se puede resolver TODO desde que se entra: fuego y agua + flecha, línea, rebote y buscar.
	# Sin barrera ni altura (es kit de demo: `Repertoire.KITS_DE_DEMO` filtra `GLIFOS_FUERA_DE_DEMO`) y sin cofres de glifo: las recompensas van después.
	"proto_bosques": {"sellos": ["fuego", "agua"], "glifos": ["flecha", "haz", "muro", "rebote", "buscar"],
		"paginas": 3, "glifos_por_pagina": 6, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO, "grimorio": 1, "libro_ui": "verde"},
	# 17/12/2026 (Pablo: «plantea una sala prototipo con bosque 01 con lo que habíamos comentado»): el kit con el que se ENTRA al Bosque 01 según el kit del 17/12
	# (lo ganado en la cueva: fuego, flecha y haz, y el tercer hueco del Xigantón). El muro y el rebote los dan sus cofres legendarios dentro del nivel. Nivel: Bosque01Prototipo01.
	"bosque01": {"sellos": ["fuego"], "glifos": ["flecha", "haz"],
		"paginas": 3, "glifos_por_pagina": 3, "libro": "avanzado", "capacidad": [4, 0], "grimorio": 1, "libro_ui": "verde"},      # 22/12/2026: [4, 0] como la ruta (sin tope de glifos conocidos)
	# 19/12/2026 (prototipo del Bosque 02, docs/CONCEPTO_BOSQUE02_2026-12-18.md): se llega con lo del Bosque 01 (muro y rebote); buscar se gana en el apostadero.
	"bosque02": {"sellos": ["fuego"], "glifos": ["flecha", "haz", "muro", "rebote"],
		"paginas": 3, "glifos_por_pagina": 3, "libro": "avanzado", "capacidad": [4, 0], "grimorio": 1, "libro_ui": "verde"},
	"canouro_fuego": {"sellos": ["fuego"], "glifos": ["flecha", "haz", "muro", "rebote", "buscar"],
		"paginas": 3, "glifos_por_pagina": 6, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO, "grimorio": 1, "libro_ui": "verde"},
	"demo_inicio": {"sellos": ["fuego"], "glifos": ["flecha", "barrera"],
		"paginas": 2, "glifos_por_pagina": 2, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO, "grimorio": 1, "libro_ui": "verde"},
	# 6/12/2026 (Pablo: concepto del pasadizo de Terra Fina, «una sala con un glifo legendario que dé la barrera antes del jefe… otra recompensa será la línea legendaria»): FUEGO + FLECHA y dos páginas;
	# la LÍNEA y la BARRERA las dan sus cofres legendarios (`glifo=`). NO es un kit de demo (`Repertoire.KITS_DE_DEMO`): aquí el cofre de la barrera sí la entrega. Nivel: PasadizoTerraFina.
	"pasadizo": {"sellos": ["fuego"], "glifos": ["flecha"],
		"paginas": 2, "glifos_por_pagina": 3, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO, "grimorio": 1, "libro_ui": "verde"},
}

## 30/11 (Pablo: «el libro rojo en los niveles demo, debería ser el verde»): `libro_ui` = estilo del libro NUEVO (`LibroRojo`: «rojo» o «verde») que sustituye al de siempre
## (`spellbook.gd`, que sigue montado en `libro` pero ya no se abre) en los niveles con ese kit. Sin la clave, el libro de siempre. Lo fija `aplicar_progresion`;
## `construir_interfaz` lo monta. Los tres kits de demo llevan «verde» (el color del grimorio de nivel 1).
static var libro_ui_del_kit: String = ""

var libro_rojo: LibroRojo = null              ## el libro nuevo de este nivel (null = el nivel usa el de siempre)

## Nivel del libro de los kits que no dicen `grimorio`. Era 2 (el azul, de partida desde el 12/11); 10/12/2026 (Pablo: «siempre usa el libro más reciente, en este caso
## el verde»): el 1, el verde. Y el libro que se abre, el nuevo en verde (LIBRO_UI_POR_DEFECTO). Si sale un libro más nuevo, se cambia aquí.
const GRIMORIO_POR_DEFECTO: int = 1

const LIBRO_UI_POR_DEFECTO: String = "verde"

const PROGRESION_FORZADA: String = ""          ## «nivel1», «todo»…: manda sobre el nombre del nivel (para probar)

## 22/11: SOLO PARA LAS PRUEBAS. {kit de la escena: kit que se usa en su lugar}. `escenario_base.cargar` pone {"demo_inicio": "pruebas"} para que los escenarios escritos con el
## kit de pruebas sigan como estaban. En el juego está siempre vacío.
static var sustituir_kit: Dictionary = {}

const PALETA_RUNAS: bool = true               ## paleta F1 de pruebas (rune_palette.gd), como en Blockout y TestJugabilidad; arranca oculta y F1 la muestra
## 8/10 (8.1c): amplificar, retardo, atracción y espejo quedan fuera del 3D (siguen en el 2D). R3 (17/10): `tamano` y `pilar` se retiran
## (cada eje tiene su glifo) y `levitacion` (ᛏ) vale SOLO como `altura`.

## DÓNDE golpeó el último hechizo (mundo) y a qué nivel; on_spell_hit no lleva posición. Vector3.INF = ninguna.
static var ultimo_impacto: Vector3 = Vector3.INF

static var ultimo_nivel: int = 0

## Casillas cuyo hielo no caduca (el nivel lo marca): Vector2i -> true.
static var hielo_permanente: Dictionary = {}

## --- Lo que Lanzador3D necesita saber del resto (lo pone Jugador3D.montar) ---
var mundo: Node3D = null

var fx: Vfx3D = null

var jugador: Node3D = null              ## Jugador3D

var tinta: Tinta = null                  ## la tinta del jugador (15/10). null = los hechizos no cuestan nada (pruebas y laboratorios)

var desplaza_mano: Vector3 = Vector3.ZERO   ## 24/10: mientras se dispara, de la casilla de origen a la mano (x, z); el proyectil nace ahí (`_salida_de_mano`)

var camara: Camera3D = null

var altura: int = 0                     ## nivel del hechizo que pregunta a una barrera (bloquea_proyectiles lo lee)

var capa_ui: CanvasLayer = null

var pausa: MenuPausa = null             ## el menú de pausa (Escape con nada abierto; gamefeel Pa)

var menu: MenuPestanas = null          ## el menú con pestañas (I Inventario, J Misiones): en 3D lo monta el lanzador, como el libro

var mochila: BolsaUI = null             ## (heredado) la bolsa antigua: ya no se monta, queda null (la sustituye `menu`)

var diario: DiarioMisiones = null       ## (heredado) el diario suelto: ya no se monta, queda null (vive dentro de `menu`)

var libro: Control = null

var _libro_lento: bool = false

## 5/12/2026 · ATRIL DE PRÉSTAMO (objetos/atril_prestamo_3d.gd). `prestamo_indice` = la página (0-2) que es la prestada (-1 = ninguna); `prestamo_permite` = los únicos sellos que se pueden
## lanzar mientras dura (vacío = todos). Los pone y los quita el atril; `_preparar_pagina` solo los lee.
var prestamo_indice: int = -1

var prestamo_permite: PackedStringArray = PackedStringArray()

var _ts_libro: float = 1.0

var _aviso: Label = null

var _tw_aviso: Tween = null

const AVISO_BORDE: Color = Color(0, 0, 0, 0.9)    ## contorno de siempre del aviso

const AVISO_DURA: float = 1.4                     ## s que se queda el aviso antes de apagarse

## 7/12 (gamefeel tanda 2, 3.1): colores del aviso de un rechazo. Cada motivo se lee de un vistazo; la tinta va en azul (el del frasco), distinta de la recarga.
static var COLOR_AVISO_NO: Color = Color(1.0, 0.55, 0.45)         ## ## 7/12: rechazo genérico (ahora no, construcción, combinación, atril…)

static var COLOR_AVISO_RECARGA: Color = Color(1.0, 0.78, 0.4)     ## ## 7/12: página recargando (ámbar)

static var COLOR_AVISO_TINTA: Color = Color(0.5, 0.75, 1.0)       ## ## 7/12: sin tinta suficiente (azul tinta)

static var COLOR_BORDE_TINTA: Color = Color(0.03, 0.08, 0.25, 0.95)   ## ## 7/12: contorno del aviso de tinta

var _guia: Label = null

## --- Modo lanzar ---
var modo_lanzar: bool = false

var _preparado: Dictionary = {}

var _ms_modo: int = 0

var _fijado: bool = false

var _origen_fijo: Vector3 = Vector3.ZERO

var _origen_vivo: Vector3 = Vector3.ZERO

var _punto_vivo: Vector3 = Vector3.ZERO

var _marca_origen: MeshInstance3D = null

var _marca_flecha: MeshInstance3D = null

var _marca_alcance: MeshInstance3D = null

var _marca_radio_minimo: MeshInstance3D = null

var _prev_casillas: Array = []                 ## 8.8: una caja por casilla que ocupará el hechizo (previsualización al apuntar)

var _prev_color: Color = Color.WHITE

## 26/12/2026: al apuntar un hechizo con `en_punto`, todas las casillas al alcance marcadas en el suelo, valgan o no (presentacion/casillas_posicion_3d.gd). Solo dibujo.
## false = como antes (solo el anillo y la casilla apuntada).
static var CASILLAS_POSICION: bool = true

const CASILLAS_POSICION_3D = preload("res://presentacion/casillas_posicion_3d.gd")

var _marca_casillas: Node3D = null

## Preparación por función: solo dibujo, no cambia el cast point ni la física.
const PREVISION_CASTEO = preload("res://magia/prevision_casteo_3d.gd")

static var PREVISION_CASTEO_ACTIVA: bool = true

var _prevision_casteo: Node = null

var _apuntado: Apuntado3D = null              ## 28/10: el recorrido real, las retículas y el motivo de «no se puede» del indicador (vive lo que el modo de lanzar)

var t_mantener: float = 0.0                     ## C1: s reales que lleva pulsada la tecla de la página en el lanzamiento rápido (las pruebas lo leen)

var barreras_vivas: Array = []                  ## C4: [{linaje, pos, vivo (WeakRef)}], de la más antigua a la más reciente; se limpia de las que ya murieron al lanzar

var cursor_puesto: String = ""                 ## 28/10: el cursor de apuntar que está puesto («color|cruz»; vacío = el del sistema). Se cambia solo cuando cambia

var _vista_reaccion: PrevisionReaccion3D = null   ## A3: los rótulos, anillos y cuadros de la reacción prevista (vive lo que el modo de lanzar)

var _ts_antes: float = 1.0

## Gamefeel (28/10): la tecla de página pulsada cuando aún no se puede (rodando, golpeando) se guarda este rato y entra al poder.
const BUFFER_PULSACION: float = 0.15

var _buffer_pagina: int = -1

var _buffer_t: float = 0.0

var _buffer_soltada: bool = false

## 6/12 (auditoría de gamefeel, tanda 1): una página a la que le quedan ≤ BUFFER_RECARGA s de recarga también GUARDA la pulsación y entra al acabar (en las partidas, 30
## pulsaciones negadas con 0,35 s de mediana por recargar). 0 = se niega como antes. `_buffer_t0` es la ventana con que se guardó (para anotar la espera).
static var BUFFER_RECARGA: float = 0.35

var _buffer_t0: float = BUFFER_PULSACION

var _rapido: bool = false                      ## A1: el modo de apuntar actual es el de mantener 1/2/3 (no bloquea a la jugadora, se lanza al soltar la tecla)

## 10/12 · HAZ SOSTENIDO: el haz lanzado en rápido que aún se ve. {pagina, hechizo (copia base), datos, origen, dir, vivo (el primero), ventana (s que le quedan), activo (se está sosteniendo),
## estado (lo ya golpeado y cubierto, compartido con los pasos), pedido (largo pedido en casillas), largo (el que mide de verdad), t (s sostenidos), t_paso, coste_s (tinta/s), linaje}. Vacío = no hay.
var _haz_sost: Dictionary = {}

var _haz_vivo_n: int = 0                       ## 30/12/2026 (`Hechizo.HAZ_GIRA`): número del último chorro marcado para que su dibujo gire (`_marcar_haz_vivo`)

## 28/12/2026 · HAZ MANTENIDO (`Hechizo.HAZ_MANTENIDO`): índice de la página de chorro cuya tecla sigue SUJETA (−1 = ninguna). Se pone al pulsar y se quita al soltar, cancelar, morir o si el
## lanzamiento no sale. Con ella el chorro sale solo y, si sigue puesta cuando nace, se sostiene. `_tecla_vista`: la acción se ha visto pulsada (si luego no lo está y no llegó el evento de
## soltar, se suelta aquí: la guardia o la bolsa se lo quedan).
var _tecla_sujeta: int = -1

var _tecla_vista: bool = false

const DIBUJO_FINAL_MANTENIDO_S: float = 0.3     ## s que se ve el último dibujo al soltar (ya no calienta)

var _vivo_reciente: HechizoVivo = null          ## 10/12: el último HechizoVivo que creó `lanzar_hechizo` (lo recoge `_disparar` para el haz sostenido)

var _pagina_rapida: int = -1                   ## A1: índice de la página (0–2) cuya tecla se mantiene

## A1: «lanzamiento inteligente» (ajuste del jugador): pulsar 1/2/3 lanza al instante hacia el ratón, sin indicador. Vive con las demás opciones del jugador en `Estado`
## (`asistencia`, `trazo_recto`); aún no hay pantalla de ajustes ni guardado, así que se cambia desde la paleta F1 o por código. El día que haya menú de opciones, engancharlo ahí.
var lanzamiento_inteligente: bool:
	get:
		return Estado.i().lanzamiento_inteligente
	set(v):
		Estado.i().lanzamiento_inteligente = v

## Fichas temporales de una sala de prueba. Solo las consulta el lanzamiento rápido.
var fichas_combate: Array[Dictionary] = []

## Tope opcional para el agua física de un muro quieto, en casillas cúbicas.
var limite_agua_muro: float = INF

## --- Lo vivo ---
var _bloques: Array = []                ## tierra construida: {celda, niveles, nodos, resta, v2}

var _zonas_v2: Array = []               ## zonas V2 vivas (plasma, gas, campo): ZonaV2

var zonas_cruce: Array = []             ## 6/11 (B5): zonas SIN pulso que otro hechizo reconoce al cruzarlas (el charco del agua): ZonaV2. Aparte de `_zonas_v2` a propósito: el limo y las pruebas cuentan esas como zonas de pulso

var _solideces_v2: Array = []           ## SolidezV2 vivas: lo que bloquea proyectiles y aguanta golpes (propiedad `solidez`)

var _plataformas_tierra: Array[Dictionary] = []

var _piedra_tierra: PiedraTierra = null  ## 7/12/2026 (Pablo): la piedra escudo de la tierra sola (una sola LEVITANDO a la vez)

var _piedras_cayendo: Array[PiedraTierra] = []   ## las que ya no levitan (las sustituyó otra o se les acabó el tiempo) y siguen cayendo hasta romperse

var _suelos: Array = []                 ## ᛒ suelo (18/11): lo plantado en una casilla que sigue vivo (GlifoSuelo: placa de hielo, capas de escarcha y de tierra, trampas). El más antiguo se retira al pasar de GlifoSuelo.MAX_VIVOS

## 11/12/2026 (MS-360): 0,45 → 0,52, medio nivel (ALTO_NIVEL = 1,035): ahora que a +1 no se sube saltando, el escalón de suelo + tierra hace de peldaño
## (0 → 0,52 → 1,035, cada paso por debajo de `Jugador3D.TOLERANCIA_SUELO` = 0,55).
const ALTO_PLATAFORMA_TIERRA: float = 0.52

## Ronda 5 (Pablo, probando el tramo: «están un poco altas»): lo que sobresale la losa que pone el glifo SUELO (el tramo con flecha, la losa suelta y la tapa de poza: las que pasan `emerge_s`) sobre la cota del borde.
## La plataforma de tierra sola (el escalón) y el puente antiguo de barrera siguen con `ALTO_PLATAFORMA_TIERRA`. Una cota menor solo facilita andar (`Jugador3D.TOLERANCIA_SUELO` = 0,55 de escalón sin saltar).
const ALTO_LOSA_SUELO: float = 0.20

var _columnas: Array = []               ## alturas temporales de columnas: {celda, niveles, resta, nodo}

var _hielo: Dictionary = {}             ## Vector2i -> {agua}: casillas heladas por un hechizo, para soltar el vapor al acabar (SIN contador: C2, 3/11)

var _t_hielo: float = 0.0

var manifestaciones_vivas: int = 0

signal lanzado(elemento: String, forma: String, manifestaciones: int)

## 23/11 (sesión HECHIZOS): se acaba de crear un HechizoVivo (`lanzar_hechizo`). Lo escucha el PROTOTIPO de anidación del lab del libro rojo
## (`laboratorios/prototipo_anidado.gd`) para lanzar el segundo círculo cuando toca. Nadie más lo usa.
signal hechizo_vivo_creado(vivo: HechizoVivo)

## H6 (23/11): lo que lleva el hechizo que ACABA de salir (los nombres de sus glifos, como en la página: linea_x, altura…). Lo oye `PistaGlifo` para saber que la jugadora ya usó la runa nueva.
signal glifos_lanzados(glifos: Array)

signal modo_cambiado(activo: bool)

## --- CONJURO (Fase 14.5 · A3, 16/10, Juego): del libro a la mano, y dispara ---
## Al SOLTAR el botón ya no sale el hechizo al instante: primero se «conjura» en tres tiempos (total ~0,45 s de anticipación):
##   1. RUNA   (~0,10 s)  la runa brilla en la página (el HUD de páginas la destella).
##   2. VOLUTA (~0,25 s)  una voluta del elemento (HiloLuz3D) viaja del libro a la mano del jugador.
##   3. FORMA  (~0,10 s)  en la mano se forma la bola del elemento, que crece hasta el disparo.
##   4. DISPARO           `_disparar`: sale el hechizo, con lo mismo que salía antes (receta, tinta y recarga ya cobradas al soltar).
## Por qué el coste y la recarga se cobran AL SOLTAR y no al disparar: si no, se podría lanzar dos veces en la ventana de 0,45 s.
## PARA QUE PABLO LO AFINE: todo está aquí, en `RETARDO_CONJURO` (segundos [runa, voluta, forma] por elemento), `conjuro_escala` (un
## multiplicador de todos: 0 = sin anticipación, 1 = lo previsto, 2 = el doble) y `conjuro_activo` (apagarlo vuelve al disparo
## instantáneo de antes). PlayLog anota cada conjuro (`conjuro`) con el retardo medido, para ver si molesta.
## Qué espera el Pipeline (VFX/pose): la señal `conjuro_fase(fase, elemento, posicion)` sale al empezar cada tiempo ("runa", "voluta",
## "forma", "disparo"); `posicion` es la de la mano (la del libro en "voluta" para el arranque). Lo que se ve hoy es un sustituto
## (hilo de luz y una esfera brillante) que ellos cambiarán por el VFX de verdad sin tocar los tiempos.
## 9/12 (cast fase A, concepto del cast de la jugadora): el camino SIN cast point baja a ~0,25 s de anticipación total (antes ~0,45 s).
const RETARDO_CONJURO: Dictionary = {
	"defecto": [0.06, 0.09, 0.10],
	"fuego": [0.06, 0.09, 0.10],
	"agua": [0.06, 0.10, 0.11],
	"viento": [0.05, 0.08, 0.08],
	"rayo": [0.04, 0.06, 0.06],      ## el rayo es instantáneo por naturaleza: la anticipación más corta
	"hielo": [0.06, 0.10, 0.11],
	"tierra": [0.08, 0.12, 0.15],    ## la tierra es lenta y pesada
}

## 9/12 (cast fase A): los tres tiempos REALES [runa, voluta, forma] del conjuro en curso (con cast point no son los de `tiempos_conjuro`: se reparten el tiempo del clip hasta
## el instante). `ConjuroVfx3D` los usa si no está vacío. Se vacía al disparar.
var tiempos_fase_actual: Array = []

var conjuro_activo: bool = true

var conjuro_escala: float = 1.0

## T-CP1: el cast point del lanzamiento en curso ({} = ninguno): id, origen (CastPoints), dir, origen_mundo, elemento. Lo borra cada `lanzar_ahora`.
var _cast_point: Dictionary = {}

var sonidos_fase: Array = []             ## [{fase, pedido, suena, elemento}] de cada sonido pedido a Sfx por fase (para las pruebas; ver `_sonar_fase_v2`)

var ultimo_castpoint: Dictionary = {}    ## la última medida al disparar con cast point (ver `_medir_cast_point`)

var ultimo_disparo: Dictionary = {}       ## el último hechizo que salió: {pagina, origen, dir} (donde nace y hacia dónde; lo leen las pruebas del lanzamiento rápido, A1)

var conjurando: bool = false             ## hay un conjuro en marcha (entre soltar y disparar)

## 6/12 (auditoría de gamefeel, tanda 1; decisión de Pablo del 6/12): la VOLTERETA cancela el conjuro antes de que salga el hechizo y DEVUELVE la tinta y la recarga
## (`cancelar_conjuro`, lo llama `Jugador3D._iniciar_voltereta`). `_conjuro_serie` invalida la corrutina del conjuro en marcha; `_conjuro_pago` es lo cobrado al soltar.
static var CANCELA_CONJURO: bool = true

var _conjuro_serie: int = 0

var _conjuro_pago: Dictionary = {}

## 22/10 (Pablo: «la bola de la carga es toda roja»): true cuando `ConjuroVfx3D` dibuja la forma en la mano; entonces no se pone la esfera lisa de
## prueba (`_forma_en_mano`), que desde que el proyectil mide la mitad (21/10) envolvía la bola de fuego y la del agua y las tapaba de un solo color.
var forma_externa: bool = false

var _t_conjuro: float = 0.0              ## segundos DE JUEGO (con time_scale y pausa) desde que se soltó: es lo que se anota como retardo

var _page_hud: Control = null

## HC4: un hechizo pide un efecto visual por su NOMBRE (acción `vfx`, `estela` y `efecto_impacto`). Lo resuelve el Pipeline (VfxEstado3D / Vfx3D): mientras nadie escuche, no se ve nada.
signal vfx_hechizo(nombre: String, posicion: Vector3, elemento: String)

signal conjuro_fase(fase: String, elemento: String, posicion: Vector3)

var conjuro_actual: Dictionary = {}     ## A1: {hechizo: Hechizo, carga: float} del conjuro en curso (se rellena en `lanzar_ahora`; solo lo lee el VFX)

## Receta V2: sale UNA vez por hechizo, antes de materializarlo. Para el VFX del Pipeline: un dibujo por ESTADO escalado a (x, y, z).
## `g` = {x, y, z (semiejes en casillas), celdas: Array[Vector2i], niveles: int}; `props` = lo de `Hechizo.geo()["props"]` (viaja, solidez…).
signal hechizo_v2(estado: String, elemento: String, g: Dictionary, origen: Vector3, dir: Vector3, props: Dictionary)

## 6/11 (entrada 422): un bloque de tierra de la casilla se deshace (caducó, o lo echó el tope FIFO). Solo para el dibujo: el TierraToy que lo representa se hunde en ese momento.
signal tierra_deshecha(celda: Vector2i)

signal plataforma_tierra_lanzada


## =====================================================================================================
##  Configuración y utilidades de casilla (estáticas: las usan también Jugador3D y Combate3D)
## =====================================================================================================

## Atrapa lo que esté dentro del hielo recién hecho: los troncos (Flotador3D se congela hasta que el hielo se suelta) y los goblins
## (su estado «congelado» durante `segundos`). «Dentro» = su posición cae sobre un trocito helado. El jugador NO queda preso:
## Jugador3D sale del nado solo y se sube a la cara del hielo.
const AVISO_HIELO: float = 0.15        ## fracción de tiempo que le queda al hielo para que la costra abra grietas

static var _presos: Array = []         ## goblins presos en hielo ahora mismo (para avisarles y soltarles la costra)

## =====================================================================================================
##  REENVÍOS M1 (13/10): el terreno ya vive en Terreno3D (mundo/terreno_3d.gd). Estas funciones solo reenvían, para que
##  nada se rompa mientras los demás archivos pasan a llamar a Terreno3D directamente. Cuando nadie las use, se borran.
## =====================================================================================================
## Espejos: SOLO los leen (por Script.get o directamente) archivos que no son del Juego (prueba_test2.gd). El dueño real es
## Terreno3D; configurar() y montar_agua_sim() los mantienen al día. No escribir aquí desde fuera.
static var mundo_s: Node3D = null                 ## ESPEJO M1 de Terreno3D.mundo_s

static var agua_sim: AguaSim3D = null             ## ESPEJO M1 de Terreno3D.agua_sim

const LECHO_AGUA: float = Terreno3D.LECHO_AGUA    ## REENVÍO M1

const FONDO_CANAL: float = Terreno3D.FONDO_CANAL  ## REENVÍO M1

## 8/12/2026 (Pablo: «con posición el agua nace al otro lado de un muro bajo»): cuántas casillas BLOQUEADAS seguidas, a nivel del suelo, puede cruzar la línea de la POSICIÓN (un tabique o muro bajo de grosor 1).
## Un muro más grueso o un bloque alto (altura mayor que la de quien mira) sigue tapando el punto. 0 = como antes (cualquier casilla bloqueada tapa).
const MURO_BAJO_MAX_CAS: int = 1

## --- Agua con física (Fase 11.3, 12/10) ---
## Si es false, todo sigue como antes (el agua es la letra «~»). Se puede apagar sin tocar nada más.
static var agua_con_fisica: bool = true

## Agua echada por un hechizo (11.4), en u³. Un impacto de agua es un charco; cada casilla marcada por un muro o un corro, otro.
## 12/10 (Pablo): un 80 % menos (1,2 → 0,24): el agua convocada debe ser sutil; ya se escalará en hechizos grandes.
const VOL_AGUA_IMPACTO: float = ReaccionesAgua3D.VOL_AGUA_IMPACTO    ## REENVÍO M3

## Lo que se evapora por un impacto de fuego (u³): un charco desaparece, un río apenas nota un bocado.
## (Un 80 % menos, como el agua que se echa: 1,5 → 0,3.)
const VOL_EVAPORA: float = ReaccionesAgua3D.VOL_EVAPORA    ## REENVÍO M3

## --- Hielo de verdad (11.13) ---
## Radio (en casillas) del círculo que hiela o funde un impacto. 0,6 casillas = una casilla casi entera, pero sigue la forma del agua.
const RADIO_HIELO: float = ReaccionesAgua3D.RADIO_HIELO    ## REENVÍO M3

## Qué progresión toca (11.15): PROGRESION_FORZADA si no está vacía; si no, el `kit` del mundo (si lo tiene y no está vacío); si no,
## el nombre del nivel como hasta ahora; y «todo» si no hay mundo. El kit existe para que un mismo nivel (el Bosque) pueda
## montarse con otro repertorio sin cambiar su nombre ni su progresión de juego.
## 16/12/2026 (Pablo: «un solo lote que crezca a lo largo de la ruta»): un nivel de la ruta de la demo (`Niveles.RUTA_DEMO`) no usa el `kit` de su escena sino
## `PREFIJO_RUTA + <nivel>`, que es lo que da `Niveles.hechizos_ruta`. Las pruebas que sustituyen el kit de la escena (`sustituir_kit`) siguen mandando.
const PREFIJO_RUTA: String = "ruta_demo:"

## El primer libro admitía 6 glifos (27/10), cuando la línea era UN glifo; desde el 10/12 son dos (haz y muro) y la ruta suma 7 (flecha, haz, muro, raido, suelo,
## rebote, buscar). Con 6, `buscar` no entraba y el puzle del farol de BosqueProto02 se quedaba sin él. 17/12 (Pablo: «No hay problema entre los distintos glifos
## que hay y los huecos disponibles»): capacidad 4 sellos y 7 glifos, ya no provisional.
## 22/12/2026 (Pablo: «los glifos conocidos no tienen tope: Carga entra sin quitar otro»): 0 = sin tope de glifos conocidos (el 7 de antes echaba a Carga). Lo que sigue
## acotado es lo que lleva UN hechizo: `Hechizo.MAX_GLIFOS` (6) y los huecos de la página (`max_sigils_per_page`, que `Grimorio.add_sigil` respeta).
const CAPACIDAD_RUTA_DEMO: Array = [4, 0]

## 17/12/2026 (Pablo, kit del Bosque 01): la ruta empieza con 2 huecos de glifo por página y cada engarce abre uno más (el elemental de la cueva da el primero:
## `jefe_da` del lote de la cueva). Fuera de la ruta sigue la regla del 10/11 (los engarces fijan el total: máx(base, 1 + engarces)); ver `Mejoras._fijar_huecos`.
const HUECOS_RUTA_DEMO: int = 2

## EL LIBRO ES PARA PREPARAR, NO PARA COMBATIR (5/11, Pablo). Con enemigos persiguiendo a la jugadora (`Sensacion3D.enemigos_en_combate`) el libro no
## se abre (sonido de rechazo y un aviso en pantalla, que se ve sin el libro) y, si ya estaba abierto cuando empieza el combate, se cierra SIN lanzar
## la página. En combate se lanza con 1/2/3 (lanzamiento rápido, sin cambios). Con `LIBRO_EN_COMBATE = true` todo vuelve a ser como antes.
## 4/12/2026 (decisión de Pablo, tras probar la cámara A: «habilita el crear hechizos con la H en combate… también el juego»): el libro SÍ se abre en
## combate (true) y la H lo abre como la T (acción «libro» en project.godot). En combate sigue sin cintas: solo glifos y chuletas (LibroRojo._con_cintas).
static var LIBRO_EN_COMBATE: bool = true

const AVISO_LIBRO_EN_COMBATE: String = "En combate: lanza tus páginas con 1/2/3"

## Lee el ratón AHORA y recalcula origen y puntero. En el modo rápido se hace cada fotograma: la jugadora se mueve aunque el ratón esté quieto.
## 5/12 (playtest de la V8, Pablo: «el haz va al revés y encima me daña»): `puntero_externo` deja que una cámara que apunta con retícula (el modo A de
## `lab_camara_perspectiva_3d.gd`, con el ratón CAPTURADO) diga dónde está el puntero. Sin él, al soltar la tecla se leía aquí el ratón real, que capturado
## se queda donde estaba al capturarlo: el hechizo salía hacia ese punto (a veces detrás de la jugadora, o encima de ella).
var puntero_externo: Callable = Callable()      ## () -> Vector2 (px de pantalla) o null para usar el ratón

var _periodo_imagen := 0.0

const HAZ_PUAS_EMPUJE_PASO: float = 0.5   ## fracción de la `fuerza_golpe` de la tierra con que empuja cada paso de las púas sostenidas (sin daño)

const HAZ_AGUA_HONDO_U: float = 0.2     ## u: una casilla del recorrido es «honda» (recibe el agua del haz) si su suelo está al menos esto por debajo del de la jugadora

var vertido_haz: float = 0.0             ## u³ que ha echado el haz de agua sostenido en la simulación (las pruebas)

## CONJURO UAL (25/11, Pablo: «para la flecha + fuego (hechizos de movimiento) usa en bucle el conjunto UAL conjuro 1, 2, 3 y 4»): elementos con los que un hechizo con
## FLECHA se apunta y se lanza con las cuatro fases del conjuro de Quaternius (Pj3D.apuntar_conjuro / lanzar_conjuro) en vez de readandwrite + el clip de la forma.
## Para dárselo a otro elemento basta añadirlo aquí.
## 9/12 (Pablo): flecha + fuego pasa al gesto Empuje; el conjuro UAL queda sin uso (el código se conserva: basta volver a poner "fuego").
const CONJURO_UAL_ELEMENTOS: PackedStringArray = []

const ANCHO_VOLUTA: float = 0.18

## HC5: sobrescrituras en vivo del laboratorio ({campo: valor}, ver Hechizo.EDITABLES). Vacío en el juego: el siguiente hechizo sale tal cual lo construyó `Hechizo.construir`.
## Si no está vacío, se aplican al hechizo ANTES de crearlo (también por el camino completo del conjuro: `_disparar` pasa por aquí).
var cambios_hechizo: Dictionary = {}

## 26/12 (Fase 5): el objeto acusa un golpe que no le hace nada, con un temblor leve (el destello y el sonido del choque ya los pone `Sensacion3D.impacto_mundo`).
## Lo pide a quien tenga `contacto_sin_efecto`; con veda por objeto, para que un haz sostenido no lo tenga temblando.
const VEDA_SIN_EFECTO_MS: int = 420

## 21/12: la FORMA del golpe que está recibiendo un objeto (`Materia.gesto`). Con el Hechizo delante manda él (la previsión pregunta sin golpear); sin él, la del golpe en curso.
static var ultimo_gesto: String = ""

## H6: ¿declara el método `metodo` de `obj` un tercer argumento (el `hechizo`)? Se mira UNA vez por script y método (la lista de métodos es cara); un objeto sin script no lo admite.
static var _admite_hechizo_cache: Dictionary = {}

## 27/11 (decisión de Pablo): la tierra puede levantarse sobre agua SOLO en las POZAS de la Coca (casilla → true). Las registra `Coca3D` (`registrar_poza`) y las olvida al salir del árbol.
var pozas_tapables: Dictionary = {}

## 28/11 (Pablo: «tiene que salir con suelo + tierra, no con línea. Línea I es un muro, la línea horizontal púas que salen»): las pozas se tapan SOLO con la losa de tierra + suelo + flecha
## (`GlifoSuelo.plan_tramo`). El muro (ᛁ vertical o barrera) ya no levanta su bloque sobre una poza: para él es agua, como cualquier otra. `true` devuelve lo del 27/11 (el bloque del muro tapa la poza).
static var POZAS_CON_MURO: bool = false

## Tramos de tierra + suelo + flecha que están CRECIENDO (ronda 4): {h, pasos, i, t, base, dura, grupo, paso, dir3, polvo, c0}. La casilla `i` sale cuando `t` llega a `i × GlifoSuelo.TRAMO_PASO_S`.
var _tramos: Array[Dictionary] = []

## 31/12/2026 · lo lanzado con Suelo + Flecha que está AVANZANDO (`SueloAvanza`, con `GlifoSuelo.SUELO_AVANZA`).
var _avances: Array = []

## 20/12/2026 · LA LOSA QUE TE LLEVA (tierra_identidad, lámina 7, F5; ver `LosaMontada`): lanzado el tramo (tierra + suelo + flecha), volver a pulsar su página antes de
## VENTANA_LOSA_S monta a la jugadora en una losa que nace bajo sus pies y cruza el vacío. El resto del tramo que aún no ha salido se cancela.
const VENTANA_LOSA_S: float = 0.8

var _losa_ventana: Dictionary = {}           ## {"pagina", "t", "h", "dir"} mientras se puede montar

var losa_montada: LosaMontada = null

## 6/12/2026 (Pablo, tras el playtest de «Pila y placa»: «haz que la tierra lleve peso; por tanto toda tierra que esté en esa casilla hará de peso»).
## ¿Hay TIERRA de un hechizo en la casilla `c`? Cualquiera de sus formas: la losa o el tramo de suelo ya asentado (`Terreno3D.plataformas_tierra`), el bloque
## (barrera), la capa de tierra + suelo plantada a los pies y el muro o volumen sólido de tierra (línea). Lo pregunta la placa (`Pulsador3D.peso_en_casilla`).
## La pedrada (tierra + flecha) no cuenta: pasa, no se queda en la casilla.
## 6/12/2026 (Pablo: «sí, que pese»): el haz de púas (tierra + ᛁ horizontal) no deja tierra, pero mientras las púas están fuera pesan en sus casillas.
## casilla → fotograma de física hasta el que pesa (así vale igual en las pruebas a fps fijos).
var _puas_tierra: Dictionary = {}

const PUAS_PESAN_MIN_S: float = 0.8      ## como poco esto, para que la placa (que lee cada cierto tiempo) llegue a verlas

## =====================================================================================================
##  RECETA V2: el volumen es un ELIPSOIDE (docs/GLIFOS_RECETA.md §2.1)
## =====================================================================================================
##
## Sin nombres de forma: lo que antes eran siete ramas escritas a mano (chorro, muro, arco, corro, columna…) aquí es SOLO el tamaño de
## tres semiejes. «Muro» es X grande, «pilar» es Y grande, «haz» es Z grande. El nombre se DERIVA al final, y solo para elegir la animación
## de lanzar, el cast point y el VFX (`nombre_derivado`).
##
## `g` es lo que devuelve `Hechizo.geo()` ({x, y, z: semiejes en casillas, props, …}). Marco local, orientado a la mirada:
## Z = hacia delante, X = de lado, Y = arriba. NACE EN LA MANO y QUIETO: el elipsoide se estira hacia delante manteniendo su
## extremo de atrás a RADIO_BASE_V2 de la mano, es decir, su centro se adelanta (z − radio base) casillas. Con los tres ejes en el radio
## base (sin glifos) es una esfera de una casilla de diámetro centrada en la mano.
const GeometriaV2 = preload("res://magia/geometria_hechizo.gd")


## =====================================================================================================
##  Receta en 3D: contadores + calidad → Hechizo
## =====================================================================================================

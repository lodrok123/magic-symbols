extends RefCounted
## GENERADOR DE MAZMORRAS Y CUEVAS (17/11/2026). Datos puros, sin nodos: de unos parámetros y una semilla saca un plano de letras como los de
## `mundo/datos_nivel/mapas/*.txt` y las líneas `; pieza` / `; puzle` que lee `Puzle3D`. Lo usa la herramienta visual
## `herramientas/generador_mapas/GeneradorMapas.tscn` y lo comprueba `herramientas/prueba_generador_mapas.gd`.
## Sin `class_name` a propósito: se carga con `preload` y no obliga a reimportar el proyecto.
##
## TRES ALGORITMOS (`algoritmo`), escritos desde cero a partir de cómo trabajan tres generadores conocidos (no se copia código de ninguno):
##   «salas»   Salas y pasillos al estilo de donjon (donjon.bin.sh). Rejilla lógica donde las posiciones impares son huecos y las pares muros: se
##             reparten salas, se les abren puertas, se rellena lo demás con un laberinto (con querencia a seguir recto) y se podan los callejones.
##             Aquí, además, cada hueco lógico se pinta con `ancho_pasillo` casillas, para que los pasillos no sean de una sola casilla.
##   «cueva»   Cueva orgánica por autómata celular (la familia del Cave Generator de watabou): ruido, suavizado, se unen las regiones sueltas y se
##             inunda lo más bajo de un mapa de ruido (`agua`).
##   «pagina»  Mazmorra de «una página» (la idea del One Page Dungeon de watabou): crece desde una sala raíz pegando salas y pasillos a las que ya
##             hay, con grupos simétricos respecto al eje de la entrada, y luego se añaden bucles para que no sea un árbol puro.
##   «bosque»  (24/11) ESPACIO ABIERTO, no mazmorra: claros unidos por CAMINOS SINUOSOS de tierra (`g`) entre masas de árboles, con hierba
##             corta y alta alrededor, un RÍO que cruza el mapa con vados de piedra donde lo pisa un camino, SALIDAS EN EL BORDE que se pidan
##             (`lados_salida`) y, si se quiere, un PASO DE TIERRA: muros agrietados en el camino de una salida, que se rompen con tierra.
##             Sin puertas ni cerrojos; la cámara se frena solo en el borde del mapa. Ver `_gen_bosque`.
##
## DESPUÉS, IGUAL PARA LOS TRES (`_poblar`): inicio (S) en la sala más al sur, sala del tesoro en la más lejana (tras una puerta con llave si se
## puede), cofre de la llave en otra sala lejana, goblins (W / A) según el tamaño y la distancia, salas que se cierran hasta limpiarlas (cerrojo +
## vigía), charcas, braseros (T) y jarrones. Nada de lo que bloquea una casilla puede cortar el paso: se comprueba con un relleno cada vez.
##
## Uso:   var gen = preload("res://herramientas/generador_mapas/generador_mazmorra.gd").new()
##        var mapa: Dictionary = gen.generar({"algoritmo": "salas", "semilla": 7})
## `retoques` (casilla → "#", "." o "~") son los cambios pintados a mano en la herramienta: se aplican al plano antes de poblarlo.
## 2/12: `gen.generar(par, …, plano)` con `plano = gen.foto_plano()` de otra vez = el mismo plano sin recalcularlo (PLANO CONGELADO); `v` = 2 en los
## parámetros = un dado por etapa y por sala. Ver la sección «Fase 1» al final y las claves junto a `generar`.

const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")

const MURO: int = 0
const SUELO: int = 1
const AGUA: int = 2
const LETRA: Array[String] = ["#", ".", "~"]
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]      ## N, E, S, O
const ALGORITMOS: Array[String] = ["salas", "cueva", "pagina", "bosque"]
const ANCHO_MAX: int = 120
const ALTO_MAX: int = 120
const CASILLAS_POR_ENEMIGO: float = 22.0     ## con `enemigos` = 1: un goblin por cada tantas casillas libres de la sala (más en las lejanas), 5 como mucho

# Banderas de la rejilla lógica de «salas».
const _B: int = 1       ## bloqueada por la forma del mapa
const _R: int = 2       ## sala
const _C: int = 4       ## pasillo
const _P: int = 8       ## perímetro de una sala (donde puede ir una puerta)
const _D: int = 16      ## puerta

var p: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var w: int = 0
var h: int = 0
var g: PackedByteArray = PackedByteArray()
var salas: Array = []                 ## {id, rect: Rect2i, rol, eje, gemela, viva, enemigos, dist}
var puertas: Array = []               ## {c: Vector2i, salas: Array[int], tipo: "paso" | "llave" | "cerrojo"}
var letras: Dictionary = {}           ## casilla → letra del plano (S, W, A, T)
var objetos: Array = []               ## {c, tipo, id}: lo que la vista dibuja encima
var lineas: PackedStringArray = PackedStringArray()
var avisos: PackedStringArray = PackedStringArray()
var inicio: Vector2i = Vector2i(-1, -1)

var _ocupada: Dictionary = {}
var _bloqueos: Dictionary = {}
var _cont: Dictionary = {}
var _L: PackedInt32Array = PackedInt32Array()
var _Lid: PackedInt32Array = PackedInt32Array()
var _lw: int = 0
var _lh: int = 0
var _lsalas: Array = []
var _eje: int = 0
var _retoques: Dictionary = {}


static func parametros_defecto() -> Dictionary:
	return {
		"algoritmo": "salas", "semilla": 1, "ancho": 40, "alto": 34,
		# «salas» (tamaños en huecos lógicos: una sala de 3 con pasillo de 2 mide 8 casillas)
		"sala_min": 2, "sala_max": 4, "reparto": "dispersas", "densidad_salas": 1.0, "puertas": 50,
		"recto": 60, "callejones": 100, "ancho_pasillo": 2, "forma": "rectangulo",
		# «cueva»
		"relleno": 56, "suavizados": 2, "region_min": 12, "agua": 8, "silueta": 60, "metodo": "fractal", "octavas": 4, "tamano_sala": 10.0,
		# «pagina» (tamaños en casillas)
		"n_salas": 9, "lado_min": 4, "lado_max": 8, "simetria": true, "pasillos": 30, "bucles": 30,
		# «bosque» (24/11, Pablo: «primera pasada de los bosques con el generador, como espacio abierto»).
		"claros": 6, "tamano_claro": 5, "ancho_camino": 2, "sinuosidad": 50, "bucles_claros": 30, "apertura": 55, "rio": "ns", "ancho_rio": 2,
		"hierba_alta": 15, "lados_salida": "", "paso_tierra": 0, "ancho_precipicio": 2,
		# contenido
		"enemigos": 1.0, "arqueros": 30, "jarrones": 1.0, "braseros": 1.0, "charcas": 20,
		"tesoro": true, "llave": true, "salas_cerradas": 40,
		# 22/11 (Pablo: «sala campamento»): cuántas salas grandes se vuelven CAMPAMENTO GOBLIN (ver `_poner_campamentos`). 0 = ninguno (como antes).
		"campamentos": 0,
		"puzles": 0, "barreras": 2, "b_braseros": true, "b_placa": true, "b_puente": true, "b_precipicio": true,
		# nivel
		"nombre": "MazmorraGen", "estilo": "cueva", "luz": "cueva", "salida_a": "", "rotulo": true,
		# 24/11: con estilo cueva, de qué se hacen las paredes: «kit» (el de Tripo, como siempre) o «lostcave» (las rocas del pack Stylized Lost Cave,
		# presentacion/paredes_lostcave.gd). Solo cambia la escena exportada (`paredes_cueva`), no el plano.
		"paredes": "kit",
		# terreno: `terreno` pinta tierra en los pasillos y losas en la sala del tesoro (para que haya juntas entre suelos distintos);
		# `acabado` = el acabado de serie de la maqueta (orillas y juntas); con false la escena se exporta con él apagado.
		"terreno": true, "acabado": true,
		# 26/11: `decorado` = la variedad de decorado por bioma (pack Pure Nature en árboles, arbustos y rocas) y la capa de riqueza del suelo de hierba
		# (hierba corta, flores, trébol, restos de ruina). Solo cambia la escena exportada (`decorado_bioma`, `riqueza_suelo`), no el plano.
		"decorado": true,
		# (27/11: el parámetro OPCIONAL `ruinas_completas` —con estilo «ruinas», el suelo de losas rotas y el vestido de piedra de presentacion/ruinas_completas_3d.gd— NO está aquí a
		# propósito: como `titulo_nivel` o `salas_grandes`, solo existe en los mapas que lo piden, y así la línea `; generador {…}` de todos los .txt que ya existen no cambia.
		# El exportador lo lee con `p.get("ruinas_completas", false)`: solo cambia la escena exportada, no el plano.)
		# `camara_sala`: la cámara se frena en el borde de cada sala y se acerca poco a poco en las pequeñas (CamaraSalas).
		"camara_sala": true,
		# 24/11 (Pablo: «filtrar por las runas de la jugadora»): `kit` = el de Lanzador3D.PROGRESIONES que lleva la escena exportada; `runas` = los sellos y
		# glifos que tiene la jugadora, separados por comas ("" = los del kit). Solo se reparten solos los puzles que se pueden resolver con ellas.
		"kit": "pruebas", "runas": "",
		# 24/11 (Pablo: «una vez aceptados los usaremos en mapas oficiales»): con esto solo se reparten solos los puzles con `; validacion aceptado`.
		"solo_aceptados": false,
		# 24/11 (Pablo: «salas de jefe para los enemigos grandes»): "no" | "auto" (cueva: gólem · bosque: elemental) | "jefe_golem" | "jefe_elemental".
		"sala_jefe": "no",
		# 26/11 (Pablo: «niveles medio grandes de bosque: 01, 02 y la cabaña del guardabosques»), solo algoritmo «bosque»:
		#   `cabana` = la pieza de casa (de CABANAS) que se levanta en el claro más grande sin papel ("" = ninguna): casilla de huella bloqueada, atrezo alrededor, la
		#   guardabosques delante (letra `m`) y SIN enemigos ni jarrones en ese claro. `cabana_en` = «x,y»: el centro de la casa, si no se quiere el sitio automático.
		#   `rotulos_claros` = una zona con rótulo por cada claro con papel (la entrada, cada puzle, el campamento…); `titulos_claros` = «id=Título;id=Título» para
		#   ponerles nombre a mano (el id de sala sale en la pestaña de salas; las palabras se unen solas).
		"cabana": "", "cabana_en": "", "rotulos_claros": false, "titulos_claros": "",
		# (30/11, Pablo: «mete el inventario de objetos proceduralmente en el generador, como recolectables o como recompensas de cofres». Los tres parámetros de objetos son OPCIONALES y
		# están APAGADOS: como `ruinas_completas`, no están aquí a propósito para que la línea `; generador {…}` de los mapas que ya existen no cambie; el código los lee con `p.get(…)`.)
		#   `recolectables` (float, 0 = ninguno): densidad de recolectables DEL BIOMA (1.0 = ~2 plantas por sala). 1/12: el mapa lleva solo los SITIOS CANDIDATOS (una pieza `rec_zona_<sala> zona_recolectables` por sala
		#   con `sitios=`, `min=` y `max=`); el juego sortea al cargar cuáles se ocupan y con qué planta (mundo/recolectables_azar.gd). Sitios sobre suelo libre, preferentemente en el borde de la sala, sin
		#   tocar inicio, entradas, salidas, puertas, piezas ni salas de puzle/campamento/cabaña/jefe; los mismos con la misma semilla.
		#   `jarrones_zona` (bool): los jarrones llevan `botin=zona` (en vez de oro / poción) y las zonas del mapa llevan `botin=<bioma>`: se tira `jarron_bosque|ruinas|cueva` de botin_tablas.tsv.
		#   `fuentes_reactivas` (float, 0 = ninguna; 1/12): grupos de FUENTES de ingredientes por sala (`FUENTES_REACTIVAS_POR_BIOMA`: árbol, colmena y nido en el bosque; veta con mineral y cristal resonante en la cueva;
		#   1.0 = una por sala), con un dado propio de la semilla. Cada una es una pieza de mapa de las de siempre (`; pieza fte_N arbol x y modelo=…`). Los árboles y cristales bloquean su casilla: solo en el borde y
		#   donde no parten el mapa. Con un kit de demo no sale ninguna que pida hielo, rayo, viento o pulso (así que en la demo: árboles y, en la cueva, vetas).
		#   `cofres_variados` (bool): los cofres comunes sorteados y el del tesoro eligen de `COFRES_VARIADOS_*` (siempre con oro; sin hielo/rayo/viento/pulso ni lanzables pendientes) sin repetir
		#   premio dos veces seguidas; y, con un kit de demo, el cofre épico del campamento no da la capa de escarcha. No toca épicos ni legendarios por lo demás.
	}


## Barreras (17/11, ver _poblar 4c): pasos obligados cerrados por una PUERTA o un PUENTE plegado, que abre un ACTIVADOR (braseros + contador,
## o placa de peso + bloque empujable) colocado donde se llega sin cruzar la barrera. `enlaces_mano` (id de barrera → id de activador, o "")
## cambia a mano qué abre qué; una barrera sin enlace, o un enlace que deja el mapa sin solución, va a `errores` y el mapa no se exporta.
var errores: PackedStringArray = PackedStringArray()
var enlaces: Array = []                ## {de: Vector2i, a: Vector2i, de_id, a_id, fijo}: lo que la vista dibuja como vínculo
var _puentes: Dictionary = {}          ## casillas de agua con puente: cuentan como tierra (se cruzan cuando el puente está tendido)
var _barreras: Array = []              ## {id, tipo: "puerta" | "puente", celdas, pos, act}
var _activadores: Dictionary = {}      ## id → {id, tipo, celdas (a las que hay que llegar), pos, senal}
var _enlaces_mano: Dictionary = {}
var _llave_barrera: Dictionary = {}    ## la puerta con llave como barrera: {celdas, act_celdas}


var puzles_puestos: Dictionary = {}     ## sala -> puzle del catalogo que lleva
var _puzles_mano: Dictionary = {}       ## sala -> puzle del catalogo pedido a mano
var _n_cat: int = 0
## Elementos movidos a mano (18/11): casilla donde el generador lo puso → casilla donde se quiere. Ver `_aplicar_movidos`.
var _movidos_pedidos: Dictionary = {}
var movidos_hechos: Dictionary = {}     ## lo que de verdad se movió: casilla de origen → casilla donde ha quedado (puede no ser la pedida)
## Lo que se puede mover a mano. Las puertas, los puentes y los cerrojos no (son la forma del mapa); las piezas de un puzle del catálogo
## tampoco: el puzle entero se mueve de sala en la pestaña «Puzles».
const MOVIBLES: Array[String] = ["guerrero", "arquero", "brasero", "jarron", "cofre_tesoro", "cofre_llave", "salida", "entrada", "inicio",
	"limo", "golem", "chaman", "mouro", "elemental", "cofre_comun", "cofre_epico", "cofre_legendario", "gatopedro", "barril", "verraco", "asesino",
	"goblin_escudo", "goblin_coraza", "dragon_jefe", "loberno"]       # 3/12: la Compaña (su camino), la Coca (sus pozas) y las trampas (su muro) no: se quitan y se vuelven a poner

## ENEMIGOS que se pueden añadir a mano (18/11, pestaña «Enemigos»). Son los que el juego sabe montar desde un mapa de letras sin guion
## de nivel: los goblins y el elemental van por LETRA; limo, gólem, chamán, mouro, gatopedro, jabalí (verraco) y goblin asesino, por línea `; pieza` (escenas/puzle.gd).
## No está el canouro (desde 5/12 el loberno SÍ: pieza `loberno`): ese lo crea el guion de cada nivel hecho a mano leyendo `; marcador`, y un
## mapa generado no lleva guion (el goblin asesino también salía de un `; marcador`; desde 1/12 tiene su pieza `asesino`). `icono` = el tipo con que se dibuja.
## 3/12 (Pablo: «que estén todos los enemigos nuevos»): se añaden al final TODOS los demás que `escenas/puzle.gd` sabe montar desde una línea `; pieza` (tabla CLAVES): el goblin con
## escudo y con coraza (barro y brasa), los limos con costra, la Santa Compaña (con un camino corto dentro de la sala, `_camino_compana`), el elemental como pieza de jefe,
## el dragón jefe, la Coca (solo en agua honda con orilla, `_pozas_coca`) y las dos trampas de pared (van METIDAS en el muro más cercano y miran a la sala, `_pared_trampa`).
## Se añaden al final y no se reordena: la lista guarda claves, pero así ningún índice de la pestaña cambia. `pared` = va en una casilla de muro.
## Sigue fuera el canouro: solo lo crea el guion de su nivel leyendo `; marcador` (escenas/bosque_02_3d.gd), no hay pieza. El loberno (5/12) sí tiene pieza, al final de la lista.
const ORDEN_ENEMIGOS: Array[String] = ["guerrero", "arquero", "limo", "limo_fuego", "limo_agua", "limo_tierra", "limo_grande", "golem", "chaman", "asesino", "mouro", "gatopedro", "verraco_piedra", "verraco_madera", "elemental",
	"goblin_escudo", "goblin_coraza_barro", "goblin_coraza_brasa", "limo_brasa", "limo_barro", "compana", "elemental_jefe", "dragon_jefe", "coca", "trampa_flechas", "trampa_dragon", "loberno"]
const GATOPEDRO_SUELO_MIN: int = 30     ## 24/11: casillas de suelo a 4 o menos que pide un gatopedro para huir sin atascarse (el círculo de radio 4 tiene 49)
## 30/11 (Pablo: «un enemigo jabalí con 2 variantes»): el VERRACO a mano. No huye: acecha, se planta y EMBISTE en línea recta (VISTA 7 casillas, pasada de 2), así que pide
## sitio para coger carrera, no un círculo ancho. Se avisa (no se descarta) si a su alrededor hay menos de VERRACO_SUELO_MIN casillas de suelo a 3 o menos (el círculo
## de radio 3 tiene 29) o si no tiene en ninguna de las cuatro direcciones VERRACO_CARRIL_MIN casillas de suelo libres seguidas (sin carril no hay embestida, y es lo que le
## arranca la barda al chocar). Una pared o una columna cerca es buena: es contra lo que se estrella.
const VERRACO_SUELO_MIN: int = 20
const VERRACO_CARRIL_MIN: int = 4
var _n_barriles: int = 0
const ENEMIGOS: Dictionary = {
	"guerrero": {"titulo": "Goblin guerrero", "letra": "W", "icono": "guerrero"},
	"arquero": {"titulo": "Goblin arquero", "letra": "A", "icono": "arquero"},
	"limo": {"titulo": "Limo", "pieza": "limo", "icono": "limo"},
	"limo_fuego": {"titulo": "Limo de fuego", "pieza": "limo", "extra": " elemento=fuego", "icono": "limo"},
	"limo_agua": {"titulo": "Limo de agua", "pieza": "limo", "extra": " elemento=agua", "icono": "limo"},
	"limo_tierra": {"titulo": "Limo de tierra", "pieza": "limo", "extra": " elemento=tierra", "icono": "limo"},
	"limo_grande": {"titulo": "Limo grande", "pieza": "limo", "extra": " grande=si", "icono": "limo"},
	"golem": {"titulo": "Gólem de piedra", "pieza": "golem", "icono": "golem"},
	"chaman": {"titulo": "Chamán goblin", "pieza": "chaman", "icono": "chaman"},
	"mouro": {"titulo": "Mouro (espectro)", "pieza": "mouro", "icono": "mouro"},
	# 1/12 (Pablo): el goblin asesino. Es un Combate3D (el vigía lo cuenta). Lleva «sigilo»: casi invisible, lo revelan el fuego y la luz (braseros, bulbo de luz).
	"asesino": {"titulo": "Goblin asesino (casi invisible; lo revela el fuego)", "pieza": "asesino", "icono": "asesino"},
	# 24/11 (Pablo): el lince cornudo de Terra Fina. No ataca: huye a tramos y cae con 2 flechas de fuego. Blanco del tutorial (disparar desde las páginas).
	"gatopedro": {"titulo": "Gatopedro (huye; 2 flechas de fuego)", "pieza": "gatopedro", "icono": "gatopedro"},
	# 30/11 (Pablo): el jabalí con barda (enemigos/verraco_3d.gd, 2 variantes). Con la barda puesta no le hace daño nada salvo su debilidad (2 golpes la tiran); los choques contra paredes también se la arrancan.
	# OJO: no es un Combate3D, así que un VIGÍA no lo cuenta: el cofre enlazado a él aparece por su señal `derrotado` (ver `_aplicar_apariciones`).
	"verraco_piedra": {"titulo": "Jabalí con barda de piedra (débil a tierra)", "pieza": "verraco", "extra": " barda=piedra", "icono": "verraco"},
	"verraco_madera": {"titulo": "Jabalí con barda de madera (débil a fuego)", "pieza": "verraco", "extra": " barda=madera", "icono": "verraco"},
	"elemental": {"titulo": "Elemental del bosque (jefe)", "letra": "G", "icono": "elemental"},
	# 3/12: los que faltaban (ver ORDEN_ENEMIGOS). Todos son piezas de `escenas/puzle.gd` con claves de su tabla CLAVES.
	"goblin_escudo": {"titulo": "Goblin con escudo (el fuego lo prende)", "pieza": "goblin_escudo", "icono": "goblin_escudo"},
	"goblin_coraza_barro": {"titulo": "Goblin con coraza de barro (la rompe la tierra)", "pieza": "goblin_coraza", "extra": " coraza=barro", "icono": "goblin_coraza"},
	"goblin_coraza_brasa": {"titulo": "Goblin con costra de brasa (la rompe el agua)", "pieza": "goblin_coraza", "extra": " coraza=brasa", "icono": "goblin_coraza"},
	"limo_brasa": {"titulo": "Limo de fuego con costra de brasa (la rompe el agua)", "pieza": "limo", "extra": " elemento=fuego coraza=brasa", "icono": "limo"},
	"limo_barro": {"titulo": "Limo de tierra con coraza de barro (la rompe la tierra)", "pieza": "limo", "extra": " elemento=tierra coraza=barro", "icono": "limo"},
	# La procesión de ánimas: cada ánima es un Combate3D (el vigía las cuenta), pero se reponen si no caen todas en 2,5 s: su sala no se cierra sola (`sin_cerrar`).
	"compana": {"titulo": "Santa Compaña (procesión de ánimas; camino corto por la sala)", "pieza": "compana", "extra": " animas=3", "icono": "compana"},
	"elemental_jefe": {"titulo": "Elemental del bosque como pieza de jefe (rótulo y tres fases)", "pieza": "elemental_jefe", "icono": "elemental"},
	# El dragón y la Coca no son Combate3D (como el jabalí): un cofre enlazado a ellos aparece por su señal (`derrotado` / `calmada`), ver SENAL_ENEMIGO.
	"dragon_jefe": {"titulo": "Dragón jefe (aliento que barre; no es de vigía)", "pieza": "dragon_jefe", "extra": " mira=s", "icono": "dragon_jefe"},
	"coca": {"titulo": "Coca (jefe del agua: en agua honda con orilla)", "pieza": "coca", "icono": "coca"},
	"trampa_flechas": {"titulo": "Trampa de flechas (en la pared, mira a la sala)", "pieza": "trampa_flechas", "extra": " elemento=ninguno", "icono": "trampa_flechas", "pared": true},
	"trampa_dragon": {"titulo": "Cabeza de dragón (en la pared, escupe fuego)", "pieza": "trampa_dragon", "icono": "trampa_dragon", "pared": true},
	# 5/12 (Pablo): el loberno que SALTA (enemigos/loberno_salto.gd): se agazapa con aviso rojo y cae sobre ella desde 2,5-6 u. Es un Combate3D (el vigía lo cuenta).
	"loberno": {"titulo": "Loberno (salta desde 2,5-6 u; aviso rojo)", "pieza": "loberno", "icono": "loberno"},
}
## 3/12: los enemigos que NO son Combate3D (un vigía no los ve): el cofre enlazado a uno aparece por su señal, con una regla (`_aplicar_apariciones`). Pieza → señal.
const SENAL_ENEMIGO: Dictionary = {"verraco": "derrotado", "dragon_jefe": "derrotado", "coca": "calmada"}
## 3/12: los que SÍ cuenta un vigía (Combate3D, o sus ánimas): no pueden salir de una sala con vigía al moverlos (`_aplicar_movidos`).
const TIPOS_DE_VIGIA: Array[String] = ["guerrero", "arquero", "limo", "golem", "chaman", "mouro", "elemental", "gatopedro", "asesino", "goblin_escudo", "goblin_coraza", "compana", "loberno"]
## 3/12: piezas de enemigo cuya línea `; pieza` se lleva con el dibujo al moverlas (solo con v2; ver `_trasladar`).
const PIEZAS_ENEMIGO_MOVIBLES: Array[String] = ["limo", "golem", "chaman", "mouro", "gatopedro", "verraco", "asesino", "goblin_escudo", "goblin_coraza", "dragon_jefe", "elemental_jefe", "loberno"]

## COFRES que se pueden añadir a mano (pestaña «Cofres»), por CALIDAD (Pablo, 18/11: «pedir calidad; recompensa aleatoria para los
## comunes y recompensas específicas para épico y legendario»).
##   · común: la recompensa se SORTEA entre `premios` (con la semilla del mapa y el número del cofre: sale siempre la misma para el mismo mapa).
##   · épico (`modelo=epico`): una recompensa concreta, a elegir de `premios` (texto de `da=` → cómo se dice).
##   · legendario (`modelo=legendario`): un GLIFO del libro (`glifo=`, con su secuencia de cofre legendario) y un botín fijo; o sin glifo.
const ORDEN_COFRES: Array[String] = ["comun", "epico", "legendario"]
const COFRES: Dictionary = {
	"comun": {"titulo": "Común", "modelo": "", "premios": ["oro:20", "oro:30", "oro:45", "oro:25+pocion:1", "pocion:2", "oro:15+tonico_tinta:1",
		"oro:20+antidoto:1", "oro:20+esquirla_cristal:2", "tabla:cofre_pequeno"]},
	"epico": {"titulo": "Épico", "modelo": "epico", "premios": {
		"tunica_salamandra:1": "Túnica de salamandra", "capa_escarcha:1": "Capa de escarcha", "capucha_musgo:1": "Capucha de musgo",
		"nucleo_eco:1": "Núcleo de eco", "fragmento_savia:1+oro:60": "Fragmento de savia y 60 de oro", "frasco_vacio:1+oro:40": "Frasco de reserva y 40 de oro",
		"engarce_glifo:1": "Engarce de glifo", "hoja_grimorio:1+oro:50": "Hoja de grimorio y 50 de oro",
		"fragmento_tintero:1+oro:40": "Fragmento de tintero y 40 de oro"}},       # 24/11: para cofres de secreto y de puzle (la savia, en los de combate)
	"legendario": {"titulo": "Legendario", "modelo": "legendario", "da": "oro:150+pocion_grande:2", "premios": {
		"glifo:barrera": "Glifo «barrera»", "glifo:haz": "Glifo «haz» (línea horizontal)", "glifo:muro": "Glifo «muro» (línea vertical)", "glifo:linea": "Glifo «línea» (antiguo: haz y muro a la vez)", "glifo:raido": "Glifo «raido» (pulso)",
		"glifo:permanencia": "Glifo «permanencia»", "fragmento_savia:1": "Sin glifo: un fragmento de savia más",
		"fragmento_tintero:1": "Sin glifo: un fragmento de tintero más"}},
}
## 30/11 · OBJETOS PROCEDURALES (inventario docs/INVENTARIO_OBJETOS_2026-11-30.html). Tres parámetros opcionales y apagados: `recolectables`, `jarrones_zona`, `cofres_variados`.
## Bioma (para las tablas de abajo y el `botin=` de las zonas): `bioma_de(p)`: estilo «cueva» → cueva, «ruinas» → ruinas, cualquier otro (bosque, pantano) → bosque.
## 1/12 · RECOLECTABLES AL AZAR (Pablo: «que cada vez que cargues el mapa meta los objetos aleatoriamente en ciertos lugares»): el generador ya NO escribe cada planta, sino los SITIOS CANDIDATOS en una
## pieza POR SALA `; pieza rec_zona_<sala> zona_recolectables x y bioma=… min=… max=… rebrota=90 sitios=x,y+x,y+…`; el juego sortea cuáles se ocupan y con qué planta al cargar el nivel (mundo/recolectables_azar.gd).
## La tabla de plantas por bioma (pieza de mapa, peso) vive en `RecolectablesAzar`, no aquí. 10/12 (commit «Loot por bioma»): bosque y ruinas la construyen desde
## `nucleo/datos/loot_biomas_prototipo.tsv` con `RecolectablesAzar.tabla(bioma)` (incluida la pieza nueva `rebusca`); `POR_BIOMA` queda solo para cueva/pantano y de respaldo.
const RecAzar = preload("res://mundo/recolectables_azar.gd")
const RECOLECTABLES_POR_BIOMA: Dictionary = RecAzar.POR_BIOMA
const RECOLECTABLE_REBROTA: int = RecAzar.REBROTA
const RECOLECTABLE_GRUPO_MAX: int = RecAzar.GRUPO_MAX
const VARIANTE_SETA: String = RecAzar.VARIANTE_SETA
const RECOLECTABLE_DIST_INICIO: int = 4        ## casillas (manhattan, y radio) que se dejan libres alrededor del inicio, las entradas y las salidas
## Sitios candidatos: por sala elegible, `recolectables × 2 × FACTOR` (el doble de plantas por grupo que salían antes × FACTOR veces más sitios que plantas), separados por 2 casillas o más (Chebyshev).
## Plantas por carga y sala: entre `MIN_PCT` y `MAX_PCT` de `recolectables × 2` (mínimo 1), acotado al número de sitios de la sala.
const RECOLECTABLE_SITIOS_FACTOR: float = 2.7
const RECOLECTABLE_MIN_PCT: float = 0.7
const RECOLECTABLE_MAX_PCT: float = 1.3
## 1/12 · FUENTES REACTIVAS (inventario visual docs/INVENTARIO_VISUAL_INGREDIENTES_2026-12-01.html: la FUENTE de cada ingrediente en el mundo). Parámetro opcional y apagado `fuentes_reactivas`.
## FUENTES_REACTIVAS_POR_BIOMA: [pieza de mapa (`escenas/puzle.gd`), extra de la línea, peso, elemento que pide ("" = ninguno), ¿bloquea su casilla?]. Solo piezas que funcionan SUELTAS en un mapa generado:
##   · `arbol` (bosque): un golpe F suelta la tabla `tronco_golpe` (resina, corteza). Bloquea: solo en casillas de borde y donde `_puede_bloquear` (no parte el mapa ni tapa puertas).
##   · `colmena` y `nido` (bosque; el nido también en ruinas): cuelgan a 1,4 u de su casilla (no bloquean); el viento suelta panal / pluma. Solo en casilla de borde (junto a una pared o un árbol).
##   · `veta` con `mineral=si` (cueva y ruinas): una casilla suelta; un hechizo de tierra suelta `mineral_veta`. Lejos de cualquier otra pieza (conduce el pulso).
##   · `cristal` con `cada=0` (cueva): `cristal_resonante`, dos golpes suelta `esquirla_cristal`; al golpearlo late un pulso. Bloquea (mismas reglas que el árbol).
## Quedan FUERA (sin pieza suelta o sin montaje): `piedra` (`rocas_pequenas` es decorado, no hay pieza recolectable), `telarana` (no hay pieza de mapa; es del decorado de Bosque_01/02), `alga` (pide casilla
## helada), `basalto` (pide lava enfriada), `geoda` (solo explota con un pulso que le llegue por una veta: pide montaje con cristal y veta).
## Con un kit de demo (solo fuego, agua y tierra, sin pulso) no sale ninguna que pida `FUENTES_FUERA_DE_DEMO`.
const FUENTES_REACTIVAS_POR_BIOMA: Dictionary = {
	"bosque": [["arbol", "modelo=arbol_redondo", 2, "", true], ["arbol", "modelo=pino", 2, "", true], ["colmena", "", 1, "viento", false], ["nido", "", 1, "viento", false]],
	"ruinas": [["veta", "mineral=si", 2, "tierra", false], ["nido", "", 1, "viento", false]],     # 7/12 (Pablo, MS-253, opción B): nido y veta; en demo, solo veta (el nido pide viento)
	"cueva": [["veta", "mineral=si", 3, "tierra", false], ["cristal", "cada=0", 1, "pulso", true]],
}
const FUENTES_FUERA_DE_DEMO: Array[String] = ["hielo", "rayo", "viento", "pulso"]
const FUENTE_DIST_PIEZAS: int = 4              ## la veta y el cristal: a esta distancia (Chebyshev) como mínimo de cualquier otra pieza escrita y entre sí
## Premios de los cofres COMUNES con `cofres_variados` (siempre con oro: «un cofre siempre vale la pena»). Cada id está validado contra el catálogo en `prueba_generador_objetos.gd`: nada de
## hielo, rayo, viento ni pulso (la demo solo tiene fuego, agua y tierra), ni lanzables con `lanzamiento_pendiente` (odre_rocio, piedra_repique, ovillo_raices, saquito_vendaval, semilla_imantada), ni
## bola_helada, fruto_chispa, abrigo, savia_aislante, elixir_filtro ni elixir_templado. Son los de siempre (menos `pocion:2` sin oro y la esquirla, que es de cueva) más los nuevos.
const COFRES_VARIADOS_TODOS: Array[String] = [
	"oro:20", "oro:30", "oro:45", "oro:25+pocion:1", "oro:15+pocion:2", "oro:15+tonico_tinta:1", "oro:20+antidoto:1", "tabla:cofre_pequeno",
	"oro:25+pigmento_carmesi:1", "oro:25+pigmento_rocio:1", "oro:25+pigmento_ocre:1", "oro:20+bulbo_luz:2", "oro:20+bomba_resina:2", "oro:20+bomba_humo:2",
	"oro:20+tarro_baba:2", "oro:20+cebo_miel:1", "oro:25+balsamo_protector:1", "oro:25+infusion_brezo:1", "oro:20+frescor:1", "oro:20+seta_asada:2", "oro:20+resina:2",
	"oro:20+piedra:2", "oro:20+carbon:2", "oro:20+seta_humeda:2",          # 1/12: del inventario visual: comunes de «todas las zonas» que se obtienen con fuego, agua o tierra
]
## Los ingredientes que se suman según el bioma (los de sus plantas y su botín de jarrón).
const COFRES_VARIADOS_BIOMA: Dictionary = {
	"bosque": ["oro:20+baya:3", "oro:20+lavanda:2", "oro:20+flor_luna:2", "oro:20+raiz:2", "oro:20+helecho:2", "oro:20+flor_silvestre:2",
		"oro:20+corteza:2", "oro:20+cristal_tierra:1", "oro:20+flor_ardiente:1", "oro:20+flor_rocio:1", "oro:20+raiz_cenizas:1", "oro:20+raiz_hinchada:1"],     # 1/12: corteza (árbol), cristal de tierra y reacciones de fuego/agua
	"ruinas": ["oro:20+flor_luna:2", "oro:20+esquirla_cristal:2"],
	"cueva": ["oro:20+esquirla_cristal:2", "oro:20+musgo_cueva:2", "oro:20+helecho_cueva:2", "oro:20+seta_palida:2", "oro:20+mineral_veta:2"],
}
const ORO_TESORO: int = 60                      ## el oro del cofre del tesoro con `cofres_variados` (el de siempre: `oro:60+pocion:1`)
const EPICO_FUERA_DE_DEMO: Array[String] = ["capa_escarcha"]     ## el cofre épico del campamento, con un kit de demo y `cofres_variados`: no da esto (inmune al frío: no hay hielo en la demo)
var focos_hierba: Array = []                    ## 31/12: Vector3(x, y, radio) en casillas: los focos de hierba que `_poner_focos_hierba` dejó (parámetro `hierba_focos`)
var recolectables_hechos: Array = []            ## {c, sala}: los SITIOS candidatos que `_poner_recolectables` dejó (el juego sortea cuáles se ocupan al cargar)
var zonas_recolectables: Array = []             ## una por sala elegible con sitios: {id, sala, bioma, min, max, rebrota, sitios}: las piezas `rec_zona_<sala>` ([] = ninguna)
var fuentes_hechas: Array = []                  ## {c, id, pieza, sala}: lo que `_poner_fuentes_reactivas` puso
var _ultimo_premio: String = ""                 ## el último premio común sorteado con `cofres_variados` (para no repetirlo dos veces seguidas)

## Lo añadido a mano que se pide: [{que: "enemigo" | "cofre", tipo, premio (cofres), c: Vector2i}]. Ver `_aplicar_anadidos`.
var _anadidos_pedidos: Array = []
var anadidos_hechos: Array = []         ## lo que de verdad se puso, con su casilla final (la pedida o la válida más cercana)
var _indice_hecho: Array = []           ## por cada añadido pedido, su sitio en `anadidos_hechos` (-1 si no se pudo poner)
## COFRES QUE APARECEN AL CAER ENEMIGOS (18/11, Pablo: «enlazar que un enemigo muerto haga aparecer un cofre»): [{cofre, enemigos: []}].
## Cada extremo se nombra de forma que sobreviva a mover cosas: `a<n>` = el añadido a mano número n; `x,y` = la casilla donde el
## generador puso el elemento (aunque después se haya movido). Ver `_aplicar_apariciones`.
var _apariciones_pedidas: Array = []
var apariciones_hechas: Array = []
const TIPOS_ENEMIGO: Array[String] = ["guerrero", "arquero", "limo", "golem", "chaman", "mouro", "elemental", "gatopedro", "verraco", "asesino",
	"goblin_escudo", "goblin_coraza", "compana", "coca", "dragon_jefe", "loberno"]       # 3/12: los nuevos de la pestaña «Enemigos» (las trampas no son enemigos)
const COFRES_ENLAZABLES: Array[String] = ["cofre_tesoro", "cofre_comun", "cofre_epico", "cofre_legendario"]
var _arqueros_cat: bool = false         ## 30/11: alguna plantilla del catálogo trae goblins arqueros (letra A) en su plano
var _ultimo_act: String = ""            ## el activador que dejó la última plantilla `salida` estampada
var _nv: String = ""                    ## el nombre del nivel en minúsculas (para las flags)
var _letras_extra: String = ""
# «bosque» (24/11): lo que deja `_gen_bosque` para `_poblar` y `_pintar_terreno`.
var _b_salas: Array = []                ## por cada destino de `salida_a`, el id de su claro (-1 = que lo elija `_poblar` como siempre); [0] es el del inicio
var _b_lados: Array = []                ## por cada destino, el lado del borde donde va su salida: "n" | "s" | "e" | "o" | ""
var _suelo_bosque: Dictionary = {}      ## casilla → letra de suelo del bosque (g camino, . claro, , hierba, v hierba alta, R vado)
var precipicio: Array = []              ## las casillas de VACÍO del paso de tierra (letra « »: sin suelo; se cruzan con el puente de tierra tendido desde el borde). Para el resto del generador son suelo ocupado
var barreras_precipicio: Array = []     ## 24/11: las barreras que son precipicio {id, celdas, hondo, pos} (sus casillas también están en `precipicio`)

## 2/12 · FASE 1 DEL GENERADOR (docs/ANALISIS_GENERADOR_2026-12-02.md, «que retocar sea barato»). Todo se enciende con claves NUEVAS de los parámetros, leídas con
## `p.get(…)` y que NO están en `parametros_defecto()`: así la línea `; generador {…}` de los mapas que ya existen no cambia y salen igual, bit a bit
## (lo vigila herramientas/prueba_generador_regresion.gd). Ver la sección «Fase 1» al final del archivo.
##   `v` (int; 1 si falta): con 2 o más, UN DADO POR ETAPA y por sala (orden y dependencias en el comentario de `_poblar`). Con 1, el dado único de siempre, en fila.
##   `semillas` ({grupo: int}): otra tirada de un grupo de etapas: puzles, barreras, campamentos, cofres, enemigos, charcas, decorado (ver ETAPAS_V2).
##   `tiradas` ({"id de sala": int}): otra tirada de UNA sala: otro puzle si es de puzle; si no, otros enemigos, cerrojo, charca, braseros y jarrones.
##   `salas_fijas` ({"id de sala": int | {paso: semilla, …, "puzle": id de plantilla}}): la sala usa esas semillas y no las de su etapa: ninguna tirada global la
##             cambia. Para fijarla tal como está, guardar lo que devuelve `fijar_sala(id)`. Con un int, cada paso deriva su semilla de él (y la sala no recibe puzle
##             automático: solo el de `puzle` o el de `puzles_mano`).
##   `salas_vacias` ([id, …]): sin puzle automático, enemigos, charca, braseros ni jarrones (ni campamento, sala del jefe o activador de barrera automáticos).
## Y el PLANO CONGELADO: `foto_plano()` y el último parámetro de `generar`.
## Paso del contenido → grupo de `semillas` del que sale su dado.
const ETAPAS_V2: Dictionary = {"puzles": "puzles", "combate": "puzles", "barreras": "barreras", "campamentos": "campamentos", "jefes": "campamentos",
	"cofres": "cofres", "enemigos": "enemigos", "cerrojos": "enemigos", "charcas": "charcas", "braseros": "decorado", "jarrones": "decorado",
	"recolectables": "decorado"}          # 3/12: los recolectables, con v2 un dado por sala (y `fijar_sala` los congela)
## Lo que NO entra en la foto del plano: lo que llega por los argumentos de `generar` (se aplica después), el dado (se guarda su estado aparte) y lo de esta fase.
const _FUERA_DEL_PLANO: Array[String] = ["p", "rng", "_retoques", "_enlaces_mano", "_puzles_mano", "_movidos_pedidos", "_anadidos_pedidos", "_apariciones_pedidas",
	"huerfanos", "_foto_plano", "_plano_dado", "_foto_catalogo", "_rec", "lugares_puestos", "_lugares_cache",       # 3/12: lo de la fase 2 se recalcula de la receta en cada `generar`
	"_usadas_barrera", "_charcas_hechas",                                                                           # 3/12: y lo de la fase 3 (se llena después del plano)
	"_ocupado_bioma",                                                                                               # 3/12: y lo del reparto por bioma
	"piezas_hechas", "quitados_hechos", "premios_hechos", "pincel_hecho"]                                          # 3/12: y lo de la fase 4 (se aplica al final de `_poblar`)
## Los retoques que ya no encajan (2/12): en vez de perderse con un aviso de texto, quedan aquí para que la interfaz los enseñe y se puedan recolocar.
## [{tipo: "movido" | "puzle" | "aparicion", clave: String (la casilla «x,y» de origen, el id de sala o el cofre), motivo: String}]
var huerfanos: Array = []
var _foto_plano: Dictionary = {}        ## el estado que dejó `_gen_*` en la última llamada (crudo; `foto_plano()` lo pasa a JSON)
var _plano_dado: Dictionary = {}        ## el plano congelado con que se llamó a `generar` ({} = se generó desde la semilla)
var _foto_catalogo: Dictionary = {}     ## el estado justo antes de poner los puzles del catálogo (para `alternativas_para`)

## 3/12 · FASE 2 DEL GENERADOR («el recorrido lo dibuja Pablo»): la RECETA del nivel y el algoritmo «recorrido». Ver la sección «Fase 2» al final del archivo.
##   `receta` ({nodos, uniones}; NO está en `parametros_defecto()`, como todo lo nuevo): el recorrido. Solo manda con `algoritmo` = "recorrido" (que no está en
##             ALGORITMOS a propósito: las pruebas de siempre recorren esa lista y sin receta no tiene sentido). Con receta se fuerza `v` = 2.
##   `tamano_auto` (bool) o `ancho`/`alto` = 0: el mapa mide lo que ocupe el recorrido más MARGEN_RECORRIDO de roca por lado.
const ALGORITMO_RECORRIDO: String = "recorrido"
var _rec: Dictionary = {}               ## la receta analizada en este `generar` ({} = sin receta); ver `analizar_receta`
var lugares_puestos: Array = []         ## {plantilla, sala, inst, rect, marco, desplaza}: los lugares únicos estampados en este mapa
var _lugares_cache: Dictionary = {}     ## id de plantilla lugar → `Catalogo.resolver_lugar` (se lee el mapa de origen una vez por `generar`)

## 3/12 · FASE 3 DEL GENERADOR («plantillas que rinden más»). Ver la sección «Fase 3» al final del archivo. Claves NUEVAS de los parámetros (no están en
## `parametros_defecto()`, como todo lo nuevo), y todas solo actúan con `v` >= 2:
##   `espejos` ({"id de sala": bool}): fuerza que la plantilla de esa sala vaya reflejada este-oeste (true) o no (false). Sin la sala, decide el generador.
##   `dificultad` (int o [min, max]): el reparto automático solo usa plantillas de esa dificultad (las que no la declaran pasan, salvo `solo_con_dificultad`).
##   `solo_con_dificultad` (bool): con `dificultad`, deja fuera las plantillas que no la declaran.
var _usadas_barrera: Dictionary = {}    ## 3/12: plantillas ya estampadas como activador de una barrera (con v2 no se repiten en el nivel)
var _charcas_hechas: Array = []         ## 3/12: casillas de agua de las charcas (su plan; ver `_poner_charcas`)
var _pasos_barrera: Dictionary = {}     ## 3/12: id de barrera → {tipo, celdas, tapiar} (el paso que cerró; `fijar_sala` lo congela si toca la sala)
var _barrera_de_fija: bool = false      ## 3/12: se está rehaciendo la barrera congelada de una sala fijada (no cuenta `_toca_fija`)
## 3/12: `inicio_en` ([x, y], opcional, cualquier `v`): la S en esa casilla si es suelo libre, sin cambiar nada más (`_mover_inicio`). «Jugar desde esta sala».


func generar(parametros: Dictionary = {}, retoques: Dictionary = {}, enlaces_mano: Dictionary = {}, puzles_mano: Dictionary = {}, movidos: Dictionary = {},
		anadidos: Array = [], apariciones: Array = [], plano: Dictionary = {}) -> Dictionary:
	huerfanos = []
	_reiniciar_fase4()
	_plano_dado = {}
	_foto_catalogo = {}
	_apariciones_pedidas = apariciones.duplicate(true)
	apariciones_hechas = []
	_indice_hecho = []
	_movidos_pedidos = movidos.duplicate()
	movidos_hechos = {}
	_anadidos_pedidos = anadidos.duplicate(true)
	anadidos_hechos = []
	_n_barriles = 0
	_cabana_hecha = {}
	recolectables_hechos = []
	zonas_recolectables = []
	fuentes_hechas = []
	_ultimo_premio = ""
	puzles_puestos = {}
	_puzles_mano = puzles_mano.duplicate()
	_n_cat = 0
	_letras_extra = ""
	errores = PackedStringArray()
	enlaces = []
	_puentes = {}
	_barreras = []
	_activadores = {}
	_enlaces_mano = enlaces_mano.duplicate()
	_llave_barrera = {}
	p = parametros_defecto()
	p.merge(parametros, true)
	rng = RandomNumberGenerator.new()
	rng.seed = int(p["semilla"])
	salas = []
	puertas = []
	letras = {}
	objetos = []
	lineas = PackedStringArray()
	avisos = PackedStringArray()
	inicio = Vector2i(-1, -1)
	_ocupada = {}
	_bloqueos = {}
	_cont = {}
	_b_salas = []
	_b_lados = []
	_suelo_bosque = {}
	precipicio = []
	barreras_precipicio = []
	_tierra_puntos = []
	tiro_stats = {}
	# 3/12 (fase 2): la RECETA del recorrido, comprobada sobre el grafo antes de nada (sus errores impiden exportar). Con receta, un dado por etapa.
	_rec = {}
	lugares_puestos = []
	_lugares_cache = {}
	_usadas_barrera = {}
	_charcas_hechas = []
	_ocupado_bioma = {}
	_pasos_barrera = {}
	_barrera_de_fija = false
	var con_receta: bool = p.get("receta") is Dictionary and not (p["receta"] as Dictionary).is_empty()
	if String(p["algoritmo"]) == ALGORITMO_RECORRIDO:
		if con_receta:
			p["v"] = 2
			_rec = analizar_receta(p["receta"], p)
			errores.append_array(_rec["errores"])
			for av in _rec["avisos"]:
				avisos.append(String(av))
		else:
			errores.append("El algoritmo «recorrido» necesita una receta (parámetro `receta`): se ha generado un plano de reserva.")
	elif con_receta:
		avisos.append("La receta solo se usa con el algoritmo «recorrido»: este mapa la ignora.")
	# 2/12: con un PLANO CONGELADO (`foto_plano()` de otra vez, o las líneas `; plano` del .txt) no se llama a `_gen_*`: se carga su estado y se sigue igual
	# desde aquí. Si no cuadra con los parámetros (otro tamaño u otro algoritmo), se dice en `errores` y el plano sale de la semilla como siempre.
	var fallo_plano: String = _cargar_plano(plano) if not plano.is_empty() else "-"
	if fallo_plano == "":
		_plano_dado = plano.duplicate(true)
	else:
		match String(p["algoritmo"]):
			"cueva":
				_gen_cueva()
			"pagina":
				_gen_pagina()
			"bosque":
				_gen_bosque()
			ALGORITMO_RECORRIDO:
				_gen_recorrido()                    # 3/12: una sala por nodo de la receta
			_:
				p["algoritmo"] = "salas"
				_gen_salas()
		_foto_plano = {"vars": _foto_cruda(_FUERA_DEL_PLANO), "algoritmo": String(p["algoritmo"]), "ancho": int(p["ancho"]), "alto": int(p["alto"]), "rng": rng.state}
		if not plano.is_empty():
			errores.append(fallo_plano)
	if not _rec.is_empty():
		_rec["activa"] = bool(_rec["valida"]) and _salas_de_receta()     # 3/12: el contenido sigue la receta solo si el plano es el suyo (sala i = nodo i)
	_tallar_salas_grandes()                 # 27/11: las salas grandes que se piden aparte (los muestrarios de piezas), si el parámetro `salas_grandes` está
	_retoques = retoques.duplicate()
	_aplicar_retoques(retoques)
	_cerrar_borde()
	_quitar_inalcanzable()
	_asegurar_tierra_conectada()
	# Red de seguridad: si un retoque o el tapado de zonas sueltas pisó alguna casilla del precipicio, se quita el paso entero y se avisa.
	var hueco_perdido: bool = false
	for c in precipicio:
		hueco_perdido = hueco_perdido or _tipo(c) != SUELO
	if hueco_perdido:
		for c in precipicio:
			_ocupada.erase(c)
		precipicio = []
		avisos.append("El paso de tierra se ha quitado: alguna casilla del precipicio quedó tapada (por un retoque o una zona suelta). Ponlo a mano.")
	if not _tierra_cierra():
		avisos.append("El paso de tierra se puede rodear: otro camino (o un vado del río) llega a esa salida sin cruzar el precipicio. Retócalo a mano pintando árboles alrededor.")
	_revisar_salas_y_puertas()
	_poblar()
	return _resultado()


# =====================================================================================================================
#  Utilidades
# =====================================================================================================================

func _dentro(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func _tipo(c: Vector2i) -> int:
	return g[c.y * w + c.x] if _dentro(c) else MURO


func _poner(c: Vector2i, t: int) -> void:
	if c.x >= 1 and c.y >= 1 and c.x < w - 1 and c.y < h - 1:
		g[c.y * w + c.x] = t


func _azar(a: int, b: int) -> int:
	return rng.randi_range(a, b) if b > a else a


func _pct(x: float) -> bool:
	return rng.randf() * 100.0 < x


## Baraja con el generador de la semilla (Array.shuffle usa el global y no sería reproducible).
func _barajar(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


func _id(base: String) -> String:
	var n: int = int(_cont.get(base, 0)) + 1
	_cont[base] = n
	return "%s_%d" % [base, n]


func _vale(i: int, solo_tierra: bool, bloqueadas: Dictionary) -> bool:
	var t: int = g[i]
	if t == MURO or (solo_tierra and t == AGUA and not _puentes.has(Vector2i(i % w, i / w))):
		return false
	return bloqueadas.is_empty() or not bloqueadas.has(Vector2i(i % w, i / w))


## Componentes conexas (a cuatro vecinas) de lo que se pisa. Devuelve [componente por casilla (-1 = no cuenta), tamaños].
func _componentes(solo_tierra: bool = false, bloqueadas: Dictionary = {}) -> Array:
	var comp: PackedInt32Array = PackedInt32Array()
	comp.resize(w * h)
	comp.fill(-1)
	var tams: Array = []
	for i0 in range(w * h):
		if comp[i0] >= 0 or not _vale(i0, solo_tierra, bloqueadas):
			continue
		var id: int = tams.size()
		var n: int = 0
		var pila: PackedInt32Array = PackedInt32Array([i0])
		comp[i0] = id
		while not pila.is_empty():
			var i: int = pila[pila.size() - 1]
			pila.remove_at(pila.size() - 1)
			n += 1
			var x: int = i % w
			var y: int = i / w
			for d in DIRS:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var j: int = ny * w + nx
				if comp[j] < 0 and _vale(j, solo_tierra, bloqueadas):
					comp[j] = id
					pila.append(j)
		tams.append(n)
	return [comp, tams]


## Distancia en pasos desde `desde` por lo que se pisa (-1 = no se llega). `bloqueadas`: casillas que no se cruzan.
func _distancias(desde: Vector2i, bloqueadas: Dictionary = {}) -> PackedInt32Array:
	var dist: PackedInt32Array = PackedInt32Array()
	dist.resize(w * h)
	dist.fill(-1)
	if not _dentro(desde) or _tipo(desde) == MURO:
		return dist
	var cola: PackedInt32Array = PackedInt32Array([desde.y * w + desde.x])
	dist[cola[0]] = 0
	var k: int = 0
	while k < cola.size():
		var i: int = cola[k]
		k += 1
		var x: int = i % w
		var y: int = i / w
		for d in DIRS:
			var c: Vector2i = Vector2i(x + d.x, y + d.y)
			if not _dentro(c):
				continue
			var j: int = c.y * w + c.x
			# El agua honda es pared para quien anda (el nado está desactivado en el juego): solo se cruza por un puente tendido.
			if dist[j] >= 0 or g[j] == MURO or bloqueadas.has(c) or (g[j] == AGUA and not _puentes.has(c)):
				continue
			dist[j] = dist[i] + 1
			cola.append(j)
	return dist


# =====================================================================================================================
#  «salas»: salas y pasillos sobre una rejilla lógica (impares = huecos, pares = muros)
# =====================================================================================================================

func _gen_salas() -> void:
	var a: int = clampi(int(p["ancho_pasillo"]), 1, 3)
	var nj: int = maxi(4, (clampi(int(p["ancho"]), 12, ANCHO_MAX) - 1) / (a + 1))
	var ni: int = maxi(4, (clampi(int(p["alto"]), 12, ALTO_MAX) - 1) / (a + 1))
	_lw = 2 * nj + 1
	_lh = 2 * ni + 1
	_L = PackedInt32Array()
	_L.resize(_lw * _lh)
	_L.fill(0)
	_Lid = PackedInt32Array()
	_Lid.resize(_lw * _lh)
	_Lid.fill(-1)
	_lsalas = []
	# 1 · La forma del mapa bloquea parte de la rejilla.
	var forma: String = String(p["forma"])
	for r in range(_lh):
		for c in range(_lw):
			var fr: float = (r + 0.5) / float(_lh)
			var fc: float = (c + 0.5) / float(_lw)
			var bloq: bool = false
			match forma:
				"caja":
					bloq = fr > 0.36 and fr < 0.64 and fc > 0.36 and fc < 0.64
				"cruz":
					bloq = (fr < 0.3 or fr > 0.7) and (fc < 0.3 or fc > 0.7)
				"redonda":
					bloq = Vector2(fc - 0.5, fr - 0.5).length() > 0.5
			if bloq:
				_L[r * _lw + c] |= _B
	# 2 · Salas.
	var smin: int = clampi(int(p["sala_min"]), 1, 8)
	var smax: int = clampi(int(p["sala_max"]), smin, 10)
	var dens: float = clampf(float(p["densidad_salas"]), 0.1, 3.0)
	if String(p["reparto"]) == "densas":
		for i in range(ni):
			for j in range(nj):
				if _L[(2 * i + 1) * _lw + 2 * j + 1] & (_B | _R):
					continue
				if not _pct(45.0 * dens):
					continue
				var hu: int = _azar(smin, smax)
				var wu: int = _azar(smin, smax)
				while not _l_sala(i, j, hu, wu) and (hu > smin or wu > smin):
					hu = maxi(smin, hu - 1)
					wu = maxi(smin, wu - 1)
	else:
		var quiero: int = maxi(2, int(ceil(ni * nj / float(smax * smax) * 1.6 * dens)))
		var intentos: int = quiero * 4
		while _lsalas.size() < quiero and intentos > 0:
			intentos -= 1
			var hu2: int = _azar(smin, smax)
			var wu2: int = _azar(smin, smax)
			_l_sala(_azar(0, ni - hu2), _azar(0, nj - wu2), hu2, wu2)
	var red: int = 300
	while _lsalas.size() < 2 and red > 0:          # con formas raras o salas enormes puede no caber casi nada: al menos dos, pequeñas
		red -= 1
		_l_sala(_azar(0, ni - 1), _azar(0, nj - 1), mini(smin, 2), mini(smin, 2))
	# 3 · Puertas: en cada sala, f + azar(f) huecos del perímetro (f = raíz del área), sin repetir pareja de salas.
	var pares: Dictionary = {}
	for id in range(_lsalas.size()):
		var s: Array = _lsalas[id]
		var r1: int = 2 * int(s[0]) + 1
		var c1: int = 2 * int(s[1]) + 1
		var r2: int = 2 * (int(s[0]) + int(s[2]) - 1) + 1
		var c2: int = 2 * (int(s[1]) + int(s[3]) - 1) + 1
		var cand: Array = []                       # [fila puerta, columna puerta, fila de fuera, columna de fuera]
		for c in range(c1, c2 + 1, 2):
			cand.append([r1 - 1, c, r1 - 2, c])
			cand.append([r2 + 1, c, r2 + 2, c])
		for r in range(r1, r2 + 1, 2):
			cand.append([r, c1 - 1, r, c1 - 2])
			cand.append([r, c2 + 1, r, c2 + 2])
		_barajar(cand)
		var f: int = int(sqrt(float(int(s[2]) * int(s[3]))))
		var n: int = f + _azar(0, maxi(f - 1, 0))
		n = maxi(1, int(round(n * clampf(float(p["puertas"]), 0.0, 200.0) / 50.0)))
		var puestas: int = 0
		for k in cand:
			if puestas >= n:
				break
			var rf: int = int(k[2])
			var cf: int = int(k[3])
			if rf < 1 or cf < 1 or rf > _lh - 2 or cf > _lw - 2:
				continue
			var ip: int = int(k[0]) * _lw + int(k[1])
			var ifu: int = rf * _lw + cf
			if (_L[ifu] & _B) or (_L[ip] & (_B | _D)):
				continue
			var otro: int = _Lid[ifu]
			if otro >= 0:
				var clave: Vector2i = Vector2i(mini(id, otro), maxi(id, otro))
				if pares.has(clave):
					continue
				pares[clave] = true
			_L[ip] |= _D
			puestas += 1
	# 4 · Laberinto en todo hueco libre: recorrido en profundidad con querencia a seguir recto (`recto` %).
	var recto: float = clampf(float(p["recto"]), 0.0, 100.0)
	for i in range(ni):
		for j in range(nj):
			var r0: int = 2 * i + 1
			var c0: int = 2 * j + 1
			if _L[r0 * _lw + c0] & (_B | _R | _C):
				continue
			_L[r0 * _lw + c0] |= _C
			var pila: Array = [[r0, c0, -1]]
			while not pila.is_empty():
				var t: Array = pila[pila.size() - 1]
				var orden: Array = [0, 1, 2, 3]
				_barajar(orden)
				if int(t[2]) >= 0 and _pct(recto):
					orden.erase(int(t[2]))
					orden.push_front(int(t[2]))
				var hecho: bool = false
				for d in orden:
					var dv: Vector2i = DIRS[int(d)]
					var nr: int = int(t[0]) + 2 * dv.y
					var nc: int = int(t[1]) + 2 * dv.x
					if nr < 1 or nc < 1 or nr > _lh - 2 or nc > _lw - 2:
						continue
					var im: int = (int(t[0]) + dv.y) * _lw + int(t[1]) + dv.x
					var inx: int = nr * _lw + nc
					if (_L[im] & (_B | _P | _C | _R | _D)) or (_L[inx] & (_B | _P | _C | _R)):
						continue
					_L[im] |= _C
					_L[inx] |= _C
					pila.append([nr, nc, int(d)])
					hecho = true
					break
				if not hecho:
					pila.pop_back()
	# 5 · Podar callejones (`callejones` % de los que hay) y quitar las puertas que ya no dan a nada.
	var poda: float = clampf(float(p["callejones"]), 0.0, 100.0)
	for i in range(ni):
		for j in range(nj):
			var r: int = 2 * i + 1
			var c: int = 2 * j + 1
			if (_L[r * _lw + c] & _C) and not (_L[r * _lw + c] & _R) and _l_abiertos(r, c).size() <= 1 and _pct(poda):
				_l_colapsar(r, c)
	_l_revisar_puertas()
	# 6 · Que todo quede unido: lo suelto se une por el camino más corto de huecos (abriendo puerta si cruza la pared de una sala).
	_l_conectar()
	_l_revisar_puertas()
	# 7 · A casillas: cada hueco lógico son `a` casillas y cada muro, una.
	w = nj * (a + 1) + 1
	h = ni * (a + 1) + 1
	g = PackedByteArray()
	g.resize(w * h)
	g.fill(MURO)
	for r in range(_lh):
		for c in range(_lw):
			var v: int = _L[r * _lw + c]
			if v & _D:
				g[_l_celda_puerta(r, c, a).y * w + _l_celda_puerta(r, c, a).x] = SUELO
			elif v & (_R | _C):
				for y in range(_l_ini(r, a), _l_ini(r, a) + _l_tam(r, a)):
					for x in range(_l_ini(c, a), _l_ini(c, a) + _l_tam(c, a)):
						g[y * w + x] = SUELO
	var nuevo_id: Dictionary = {}
	for id in range(_lsalas.size()):
		var s2: Array = _lsalas[id]
		var rr1: int = 2 * int(s2[0]) + 1
		var cc1: int = 2 * int(s2[1]) + 1
		if not (_L[rr1 * _lw + cc1] & _R):
			continue                               # sala retirada al no poder unirla
		var rr2: int = 2 * (int(s2[0]) + int(s2[2]) - 1) + 1
		var cc2: int = 2 * (int(s2[1]) + int(s2[3]) - 1) + 1
		var rect: Rect2i = Rect2i(_l_ini(cc1, a), _l_ini(rr1, a), _l_ini(cc2, a) + a - _l_ini(cc1, a), _l_ini(rr2, a) + a - _l_ini(rr1, a))
		nuevo_id[id] = salas.size()
		_nueva_sala(rect)
	for r in range(_lh):
		for c in range(_lw):
			if not (_L[r * _lw + c] & _D):
				continue
			var lados: Array = [[r - 1, c], [r + 1, c]] if r % 2 == 0 else [[r, c - 1], [r, c + 1]]
			var de: Array = []
			for l in lados:
				var sid: int = _Lid[int(l[0]) * _lw + int(l[1])]
				if sid >= 0 and nuevo_id.has(sid) and not de.has(int(nuevo_id[sid])):
					de.append(int(nuevo_id[sid]))
			puertas.append({"c": _l_celda_puerta(r, c, a), "salas": de, "tipo": "paso"})


func _l_ini(k: int, a: int) -> int:
	return (k / 2) * (a + 1) + (1 if k % 2 == 1 else 0)


func _l_tam(k: int, a: int) -> int:
	return a if k % 2 == 1 else 1


## La casilla que se abre de una puerta lógica: la del centro del tramo (la puerta siempre es de una casilla, aunque el pasillo sea ancho).
func _l_celda_puerta(r: int, c: int, a: int) -> Vector2i:
	if r % 2 == 0:
		return Vector2i(_l_ini(c, a) + a / 2, _l_ini(r, a))
	return Vector2i(_l_ini(c, a), _l_ini(r, a) + a / 2)


func _l_sala(i: int, j: int, hu: int, wu: int) -> bool:
	var r1: int = 2 * i + 1
	var c1: int = 2 * j + 1
	var r2: int = 2 * (i + hu - 1) + 1
	var c2: int = 2 * (j + wu - 1) + 1
	if i < 0 or j < 0 or r2 > _lh - 2 or c2 > _lw - 2:
		return false
	for r in range(r1, r2 + 1):
		for c in range(c1, c2 + 1):
			if _L[r * _lw + c] & (_B | _R):
				return false
	var id: int = _lsalas.size()
	for r in range(r1, r2 + 1):
		for c in range(c1, c2 + 1):
			_L[r * _lw + c] |= _R
			_Lid[r * _lw + c] = id
	for r in range(r1 - 1, r2 + 2):
		for c in range(c1 - 1, c2 + 2):
			if not (_L[r * _lw + c] & _R):
				_L[r * _lw + c] |= _P
	_lsalas.append([i, j, hu, wu])
	return true


## Direcciones (índice de DIRS) por las que un hueco de pasillo sigue abierto: pasillo o puerta.
func _l_abiertos(r: int, c: int) -> Array:
	var res: Array = []
	for d in range(4):
		if _L[(r + DIRS[d].y) * _lw + c + DIRS[d].x] & (_C | _D):
			res.append(d)
	return res


## Cierra un callejón desde su punta hasta el primer cruce (o hasta la puerta a la que no llevaba nadie, que se quita).
func _l_colapsar(r: int, c: int) -> void:
	while true:
		var i: int = r * _lw + c
		if not (_L[i] & _C) or (_L[i] & _R):
			return
		var v: Array = _l_abiertos(r, c)
		if v.size() > 1:
			return
		_L[i] &= ~_C
		if v.is_empty():
			return
		var d: Vector2i = DIRS[int(v[0])]
		var m: int = (r + d.y) * _lw + c + d.x
		if _L[m] & _D:
			_L[m] &= ~_D
			return
		_L[m] &= ~_C
		r += 2 * d.y
		c += 2 * d.x


## Una puerta vale si a sus dos lados hay sala o pasillo.
func _l_revisar_puertas() -> void:
	for r in range(1, _lh - 1):
		for c in range(1, _lw - 1):
			if not (_L[r * _lw + c] & _D):
				continue
			var a1: int = _L[(r - 1) * _lw + c] if r % 2 == 0 else _L[r * _lw + c - 1]
			var a2: int = _L[(r + 1) * _lw + c] if r % 2 == 0 else _L[r * _lw + c + 1]
			if not (a1 & (_R | _C)) or not (a2 & (_R | _C)):
				_L[r * _lw + c] &= ~_D


func _l_conectar() -> void:
	var abierto: int = _R | _C | _D
	for _vuelta in range(80):
		var comp: PackedInt32Array = PackedInt32Array()
		comp.resize(_lw * _lh)
		comp.fill(-1)
		var tams: Array = []
		for i0 in range(_lw * _lh):
			if comp[i0] >= 0 or not (_L[i0] & abierto):
				continue
			var n: int = 0
			var pila: PackedInt32Array = PackedInt32Array([i0])
			comp[i0] = tams.size()
			while not pila.is_empty():
				var i: int = pila[pila.size() - 1]
				pila.remove_at(pila.size() - 1)
				n += 1
				for d in DIRS:
					var j: int = i + d.y * _lw + d.x          # el borde lógico nunca está abierto: no se sale de la rejilla
					if comp[j] < 0 and (_L[j] & abierto):
						comp[j] = tams.size()
						pila.append(j)
			tams.append(n)
		if tams.size() <= 1:
			return
		var k: int = 0
		for t in range(tams.size()):
			if int(tams[t]) < int(tams[k]):
				k = t
		# Búsqueda en anchura por huecos (impar, impar) desde la componente pequeña hasta tocar otra.
		var prev: Dictionary = {}
		var cola: PackedInt32Array = PackedInt32Array()
		for r in range(1, _lh - 1, 2):
			for c in range(1, _lw - 1, 2):
				if comp[r * _lw + c] == k:
					cola.append(r * _lw + c)
					prev[r * _lw + c] = -1
		var meta: int = -1
		var q: int = 0
		while q < cola.size() and meta < 0:
			var u: int = cola[q]
			q += 1
			var ur: int = u / _lw
			var uc: int = u % _lw
			for d in DIRS:
				var nr: int = ur + 2 * d.y
				var nc: int = uc + 2 * d.x
				if nr < 1 or nc < 1 or nr > _lh - 2 or nc > _lw - 2:
					continue
				var v: int = nr * _lw + nc
				var m: int = (ur + d.y) * _lw + uc + d.x
				if prev.has(v) or (_L[v] & _B) or (_L[m] & _B):
					continue
				prev[v] = u
				if (_L[v] & (_R | _C)) and comp[v] != k:
					meta = v
					break
				cola.append(v)
		if meta < 0:
			# Aislada por la forma del mapa: se retira.
			for i in range(_lw * _lh):
				if comp[i] == k:
					_L[i] &= ~abierto
			continue
		var cur: int = meta
		while int(prev[cur]) >= 0:
			var u2: int = int(prev[cur])
			var m2: int = (cur + u2) / 2
			if not (_L[m2] & abierto):
				_L[m2] |= _D if (_L[m2] & _P) else _C
			if not (_L[cur] & (_R | _C)):
				_L[cur] |= _C
			cur = u2


# =====================================================================================================================
#  «cueva»: autómata celular
# =====================================================================================================================

func _gen_cueva() -> void:
	w = clampi(int(p["ancho"]), 12, ANCHO_MAX)
	h = clampi(int(p["alto"]), 12, ALTO_MAX)
	g = PackedByteArray()
	g.resize(w * h)
	g.fill(MURO)
	var relleno: float = clampf(float(p["relleno"]), 30.0, 75.0)
	# Silueta: con 0 la cueva llena el rectángulo; cuanto más, más roca hacia los bordes (con ruido), y sale una mancha irregular
	# con entrantes y brazos, como las del Cave Generator, en vez de un rectángulo de roca.
	var silueta: float = clampf(float(p["silueta"]), 0.0, 100.0)
	var contorno: FastNoiseLite = FastNoiseLite.new()
	contorno.seed = int(p["semilla"]) + 7919
	contorno.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	contorno.frequency = 0.07
	# «fractal»: el suelo es lo más alto de un ruido fractal (varias octavas sumadas: la misma forma se repite en grande y en pequeño,
	# y de ahí salen las salas anchas unidas por gargantas y los bordes recortados). «automata»: ruido casilla a casilla, que luego se suaviza.
	var fractal: bool = String(p["metodo"]) != "automata"
	var campo: FastNoiseLite = FastNoiseLite.new()
	campo.seed = int(p["semilla"])
	campo.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	campo.fractal_type = FastNoiseLite.FRACTAL_FBM
	campo.fractal_octaves = clampi(int(p["octavas"]), 1, 6)
	campo.fractal_lacunarity = 2.0
	campo.fractal_gain = 0.55
	campo.frequency = 1.0 / clampf(float(p["tamano_sala"]), 4.0, 40.0)
	var alturas: PackedFloat32Array = PackedFloat32Array()
	alturas.resize(w * h)
	var orden: Array = []
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var dx: float = (x - (w - 1) * 0.5) / ((w - 2) * 0.5)
			var dy: float = (y - (h - 1) * 0.5) / ((h - 2) * 0.5)
			var lejos: float = sqrt(dx * dx + dy * dy) + 0.4 * contorno.get_noise_2d(float(x), float(y))
			var borde: float = silueta * smoothstep(0.5, 1.0, lejos)
			if fractal:
				alturas[y * w + x] = campo.get_noise_2d(float(x), float(y)) - borde * 0.007
				orden.append(alturas[y * w + x])
			elif not _pct(relleno + borde):
				g[y * w + x] = SUELO
	if fractal and not orden.is_empty():
		# El corte se pone donde deja de suelo justo la parte pedida (100 − roca).
		orden.sort()
		var corte: float = float(orden[clampi(int(orden.size() * relleno / 100.0), 0, orden.size() - 1)])
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				if alturas[y * w + x] > corte:
					g[y * w + x] = SUELO
	# Suavizado: una casilla es roca si lo son 5 o más de las 9 de su entorno.
	for _k in range(clampi(int(p["suavizados"]), 0, 12)):
		var n: PackedByteArray = g.duplicate()
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				var m: int = 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if g[(y + dy) * w + x + dx] == MURO:
							m += 1
				n[y * w + x] = MURO if m >= 5 else SUELO
		g = n
	# Regiones sueltas: las pequeñas se tapan y las demás se unen con un túnel de dos casillas por el camino más corto.
	var region_min: int = maxi(1, int(p["region_min"]))
	for _v in range(60):
		var res: Array = _componentes()
		var comp: PackedInt32Array = res[0]
		var tams: Array = res[1]
		if tams.size() <= 1:
			break
		var k: int = 0
		for t in range(tams.size()):
			if int(tams[t]) < int(tams[k]):
				k = t
		if int(tams[k]) < region_min:
			for i in range(w * h):
				if comp[i] == k:
					g[i] = MURO
			continue
		var prev: PackedInt32Array = PackedInt32Array()
		prev.resize(w * h)
		prev.fill(-2)
		var cola: PackedInt32Array = PackedInt32Array()
		for i in range(w * h):
			if comp[i] == k:
				cola.append(i)
				prev[i] = -1
		var meta: int = -1
		var q: int = 0
		while q < cola.size() and meta < 0:
			var i2: int = cola[q]
			q += 1
			for d in DIRS:
				var x2: int = i2 % w + d.x
				var y2: int = i2 / w + d.y
				if x2 < 1 or y2 < 1 or x2 > w - 2 or y2 > h - 2:
					continue
				var j: int = y2 * w + x2
				if prev[j] != -2:
					continue
				prev[j] = i2
				if g[j] != MURO:
					meta = j
					break
				cola.append(j)
		if meta < 0:
			for i in range(w * h):
				if comp[i] == k:
					g[i] = MURO
			continue
		var cur: int = prev[meta]
		while cur >= 0 and comp[cur] != k:
			var cc: Vector2i = Vector2i(cur % w, cur / w)
			_poner(cc, SUELO)
			if _tipo(cc + Vector2i(1, 0)) == MURO:
				_poner(cc + Vector2i(1, 0), SUELO)
			if _tipo(cc + Vector2i(0, 1)) == MURO:
				_poner(cc + Vector2i(0, 1), SUELO)
			cur = prev[cur]
	var suelo: int = g.count(SUELO)
	if suelo < 30:
		avisos.append("La cueva salió casi toda roca (relleno muy alto): se abre una sala central.")
		for y in range(h / 2 - 3, h / 2 + 4):
			for x in range(w / 2 - 4, w / 2 + 5):
				_poner(Vector2i(x, y), SUELO)
	# Agua: se inunda lo más bajo de un mapa de ruido (`agua` % del suelo).
	var pct: float = clampf(float(p["agua"]), 0.0, 40.0)
	if pct > 0.0:
		var ruido: FastNoiseLite = FastNoiseLite.new()
		ruido.seed = int(p["semilla"])
		ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		ruido.frequency = 0.09
		var vals: Array = []
		for i in range(w * h):
			if g[i] == SUELO:
				vals.append(ruido.get_noise_2d(float(i % w), float(i / w)))
		if not vals.is_empty():
			vals.sort()
			var umbral: float = float(vals[clampi(int(vals.size() * pct / 100.0), 0, vals.size() - 1)])
			for i in range(w * h):
				if g[i] == SUELO and ruido.get_noise_2d(float(i % w), float(i / w)) < umbral:
					g[i] = AGUA
	_cueva_claros()


## La cueva no tiene salas: se eligen «claros» (los puntos más anchos, lo más separados posible) para repartir el contenido como si lo fueran.
func _cueva_claros() -> void:
	var dist: PackedInt32Array = PackedInt32Array()
	dist.resize(w * h)
	dist.fill(-1)
	var cola: PackedInt32Array = PackedInt32Array()
	for i in range(w * h):
		if g[i] == MURO:
			dist[i] = 0
			cola.append(i)
	var q: int = 0
	while q < cola.size():
		var i: int = cola[q]
		q += 1
		for d in DIRS:
			var x: int = i % w + d.x
			var y: int = i / w + d.y
			if x < 0 or y < 0 or x >= w or y >= h:
				continue
			if dist[y * w + x] < 0:
				dist[y * w + x] = dist[i] + 1
				cola.append(y * w + x)
	var cand: Array = []
	for corte in [3, 2, 1]:
		cand = []
		for i in range(w * h):
			if g[i] == SUELO and dist[i] >= int(corte):
				cand.append(i)
		if cand.size() >= 12:
			break
	if cand.is_empty():
		return
	var quiero: int = clampi(g.count(SUELO) / 70, 3, 12)
	var elegidos: Array = []
	var primero: int = int(cand[0])
	for i in cand:
		if int(i) / w > primero / w:
			primero = int(i)                       # el más al sur: ahí irá la entrada
	elegidos.append(primero)
	while elegidos.size() < quiero:
		var mejor: int = -1
		var mejor_d: int = -1
		for i in cand:
			var dmin: int = 1 << 30
			for e in elegidos:
				var dx: int = int(i) % w - int(e) % w
				var dy: int = int(i) / w - int(e) / w
				dmin = mini(dmin, dx * dx + dy * dy)
			if dmin > mejor_d:
				mejor_d = dmin
				mejor = int(i)
		if mejor < 0 or mejor_d < 36:
			break
		elegidos.append(mejor)
	for e in elegidos:
		var c: Vector2i = Vector2i(int(e) % w, int(e) / w)
		var radio: int = clampi(dist[int(e)], 1, 3)
		_nueva_sala(Rect2i(c - Vector2i(radio, radio), Vector2i(2 * radio + 1, 2 * radio + 1)))


# =====================================================================================================================
#  «bosque»: claros unidos por caminos sinuosos, hierba, río, salidas en el borde y paso de tierra (24/11)
# =====================================================================================================================

var _camino_b: Dictionary = {}          ## casillas de camino del bosque (para los vados del río)
var _tierra_puntos: Array = []            ## [suelo del claro de dentro, suelo del claro de la salida] del paso de tierra

## Los destinos de `salida_a` (sin el nombre de la llegada), en el mismo orden en que los lee `_poblar`.
func _destinos() -> PackedStringArray:
	var res: PackedStringArray = PackedStringArray()
	for d in String(p["salida_a"]).replace(";", ",").replace(" ", ",").split(",", false):
		res.append(d.split("=", true, 1)[0])
	return res


## Los lados pedidos en `lados_salida` (uno por destino, separados por comas; vacío o «-» = dentro del bosque). `w` vale como `o`.
func _lados_pedidos(n: int) -> Array:
	var trozos: PackedStringArray = String(p["lados_salida"]).to_lower().replace(";", ",").split(",")
	var res: Array = []
	for k in range(n):
		var l: String = trozos[k].strip_edges() if k < trozos.size() else ""
		if l == "w":
			l = "o"
		res.append(l if ["n", "s", "e", "o"].has(l) else "")
	return res


func _gen_bosque() -> void:
	w = clampi(int(p["ancho"]), 16, ANCHO_MAX)
	h = clampi(int(p["alto"]), 16, ALTO_MAX)
	g = PackedByteArray()
	g.resize(w * h)
	g.fill(MURO)
	_camino_b = {}
	var r: int = clampi(int(p["tamano_claro"]), 2, 8)
	var semilla: int = int(p["semilla"])
	var ruido: FastNoiseLite = FastNoiseLite.new()
	ruido.seed = semilla + 104729
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.11
	# 1 · Los claros. Primero el del inicio y los de las salidas (cada uno pegado a su lado del borde si lo pide), después los de dentro,
	#     cada uno en el sitio más alejado de los que ya hay.
	var destinos: PackedStringArray = _destinos()
	var n_dest: int = maxi(destinos.size(), 1)           # sin salidas también hay claro de inicio
	_b_lados = _lados_pedidos(n_dest)
	var centros: Array = []
	var es_salida: Array = []
	for k in range(n_dest):
		centros.append(_sitio_claro(centros, r, String(_b_lados[k]), k == 0))
		es_salida.append(k > 0)
	var separacion: float = 2.2 * r + 2.0
	for _i in range(clampi(int(p["claros"]), 0, 30)):
		var c: Vector2i = _sitio_claro(centros, r, "", false)
		if _lejania(c, centros) < separacion:
			avisos.append("Solo caben %d claros de los %d pedidos: agranda el mapa o achica los claros." % [_i, int(p["claros"])])
			break
		centros.append(c)
		es_salida.append(false)
	# 2 · Se abren los claros: un círculo de radio `tamano_claro` con el borde movido por un ruido, para que no salgan redondos.
	var sala_de: Array = []
	for c0 in centros:
		var c: Vector2i = c0
		var caja: Rect2i = Rect2i(c, Vector2i.ZERO)
		for dy in range(-r - 3, r + 4):
			for dx in range(-r - 3, r + 4):
				var q: Vector2i = c + Vector2i(dx, dy)
				if q.x < 1 or q.y < 1 or q.x > w - 2 or q.y > h - 2:
					continue
				var rr: float = float(r) * (1.0 + 0.3 * ruido.get_noise_2d(q.x * 1.7, q.y * 1.7))
				if dx == 0 and dy == 0 or Vector2(dx, dy).length() <= rr:
					_poner(q, SUELO)
					_suelo_bosque[q] = "."
					caja = caja.expand(q)
		caja.size += Vector2i.ONE
		sala_de.append(_nueva_sala(caja))
	_b_salas = sala_de.slice(0, n_dest)
	# Los claros pegados a un lado llegan SIEMPRE hasta el borde (el ruido podría dejarlos a una casilla): un tramo de camino del
	# centro al borde, que es por donde se sale.
	for k in range(n_dest):
		var lado_k: String = String(_b_lados[k])
		if LADO_VEC.has(lado_k):
			var cen: Vector2i = centros[k]
			var hacia: Vector2i = LADO_VEC[lado_k]
			var borde: Vector2i = Vector2i(1 if hacia.x < 0 else (w - 2 if hacia.x > 0 else cen.x), 1 if hacia.y < 0 else (h - 2 if hacia.y > 0 else cen.y))
			_camino_entre(cen, borde, clampi(int(p["ancho_camino"]), 1, 4), 0.0, ruido)
	# 3 · Qué claro se une con cuál: un árbol de mínima distancia entre los de dentro (el del inicio incluido), unos BUCLES de más entre
	#     vecinos cercanos, y cada claro de salida colgado del claro de dentro más cercano (es una hoja: solo se llega por su camino).
	var nucleo: Array = []
	for i in range(centros.size()):
		if not bool(es_salida[i]):
			nucleo.append(i)
	var aristas: Array = []
	var en_arbol: Dictionary = {int(nucleo[0]): true}
	while en_arbol.size() < nucleo.size():
		var mejor: Array = []
		var md: float = INF
		for a in en_arbol:
			for b in nucleo:
				if en_arbol.has(b):
					continue
				var d: float = Vector2(centros[a]).distance_to(Vector2(centros[b]))
				if d < md:
					md = d
					mejor = [int(a), int(b)]
		aristas.append(mejor)
		en_arbol[mejor[1]] = true
	var media: float = 0.0
	for e in aristas:
		media += Vector2(centros[e[0]]).distance_to(Vector2(centros[e[1]]))
	media = media / aristas.size() if not aristas.is_empty() else 4.0 * r
	for ia in range(nucleo.size()):
		for ib in range(ia + 1, nucleo.size()):
			var a2: int = int(nucleo[ia])
			var b2: int = int(nucleo[ib])
			if aristas.has([a2, b2]) or aristas.has([b2, a2]):
				continue
			if Vector2(centros[a2]).distance_to(Vector2(centros[b2])) < 1.6 * media and _pct(float(p["bucles_claros"])):
				aristas.append([a2, b2])
	for i in range(centros.size()):
		if not bool(es_salida[i]):
			continue
		var cerca: int = int(nucleo[0])
		for n in nucleo:
			if Vector2(centros[n]).distance_to(Vector2(centros[i])) < Vector2(centros[cerca]).distance_to(Vector2(centros[i])):
				cerca = int(n)
		aristas.append([cerca, i])
	# 4 · Los caminos: una curva entre los dos centros, combada hacia un lado al azar y con un serpenteo fino (`sinuosidad`).
	var ancho: int = clampi(int(p["ancho_camino"]), 1, 4)
	var serp: float = clampf(float(p["sinuosidad"]), 0.0, 100.0) / 100.0
	var rutas: Dictionary = {}                          # claro de salida → casillas de su camino, del claro de dentro hacia la salida
	for e in aristas:
		var celdas: Array = _camino_entre(centros[e[0]], centros[e[1]], ancho, serp, ruido)
		if bool(es_salida[e[1]]):
			rutas[int(e[1])] = celdas
	# El paso de tierra: en el camino de qué salida (1 = la del inicio, que no vale: tiene que ser una de las otras).
	var k_tierra: int = int(p["paso_tierra"]) - 1
	if int(p["paso_tierra"]) != 0 and (k_tierra < 1 or k_tierra >= destinos.size()):
		avisos.append("El paso de tierra pide la salida número %d y las salidas que lo pueden llevar son de la 2 a la %d: no se pone." % [int(p["paso_tierra"]), destinos.size()])
		k_tierra = -1
	# Alrededor del camino de esa salida y de su claro no se abre hierba: si no, los muros se podrían rodear.
	var protegidas: Dictionary = {}
	var holgura: int = clampi(1 + int(float(p["apertura"]) / 25.0), 1, 5)
	if k_tierra >= 1 and rutas.has(k_tierra):
		var base: Array = []
		var arranque: Vector2i = rutas[k_tierra][0]          # el centro del claro de dentro del que sale ese camino: ahí sí puede haber hierba
		for c in rutas[k_tierra]:
			if Vector2(c).distance_to(Vector2(arranque)) > r + 1:
				base.append(c)
		for dy in range(-r - 1, r + 2):
			for dx in range(-r - 1, r + 2):
				base.append(centros[k_tierra] + Vector2i(dx, dy))
		for c in base:
			for dy in range(-holgura - 1, holgura + 2):
				for dx in range(-holgura - 1, holgura + 2):
					protegidas[(c as Vector2i) + Vector2i(dx, dy)] = true
	# 5 · La hierba: se abren casillas de árbol pegadas a lo abierto (hasta `holgura` casillas), a manchas, según `apertura`.
	var apert: float = clampf(float(p["apertura"]), 0.0, 100.0) / 100.0
	if apert > 0.0:
		var manchas: FastNoiseLite = FastNoiseLite.new()
		manchas.seed = semilla + 7
		manchas.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		manchas.frequency = 0.09
		var dist: PackedInt32Array = PackedInt32Array()
		dist.resize(w * h)
		dist.fill(-1)
		var cola: PackedInt32Array = PackedInt32Array()
		for i in range(w * h):
			if g[i] == SUELO:
				dist[i] = 0
				cola.append(i)
		var q0: int = 0
		while q0 < cola.size():
			var i: int = cola[q0]
			q0 += 1
			if dist[i] >= holgura:
				continue
			for d in DIRS:
				var x: int = i % w + d.x
				var y: int = i / w + d.y
				if x < 1 or y < 1 or x > w - 2 or y > h - 2 or dist[y * w + x] >= 0:
					continue
				dist[y * w + x] = dist[i] + 1
				cola.append(y * w + x)
		for i in range(w * h):
			var c: Vector2i = Vector2i(i % w, i / w)
			if dist[i] < 1 or protegidas.has(c):
				continue
			var v: float = (manchas.get_noise_2d(float(c.x), float(c.y)) + 1.0) * 0.5
			if v + apert * 0.6 - (dist[i] - 1) * 0.12 > 0.85:
				g[i] = SUELO
				_suelo_bosque[c] = ","
		# Los árboles sueltos que quedan con tres lados abiertos se quitan (dientes de sierra).
		var quitar: Array = []
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				var c: Vector2i = Vector2i(x, y)
				if g[y * w + x] != MURO or protegidas.has(c):
					continue
				var abiertos: int = 0
				for d in DIRS:
					abiertos += 1 if _tipo(c + d) == SUELO else 0
				if abiertos >= 3:
					quitar.append(c)
		for c in quitar:
			_poner(c, SUELO)
			_suelo_bosque[c] = ","
	# 6 · El río: de borde a borde («ns» de norte a sur, «eo» de este a oeste), serpenteando. Donde lo pisa un camino queda un VADO de piedras.
	var rio: String = String(p["rio"]).to_lower()
	if ["ns", "sn", "eo", "oe", "ew", "we"].has(rio):
		var vertical: bool = rio == "ns" or rio == "sn"
		var largo_eje: int = h if vertical else w
		var ancho_eje: int = w if vertical else h
		var base_r: float = rng.randf_range(0.3, 0.7) * ancho_eje
		var anch: int = clampi(int(p["ancho_rio"]), 1, 4)
		var fase: float = rng.randf() * 100.0
		var rio_celdas: Array = []
		var prev_lo: int = -1
		var prev_hi: int = -1
		# 29/11 (Pablo: «la orilla es demasiado recta»; ver `docs/capturas/orilla_rio_2026-11-29`): `rio_sinuoso` (0-100, NO está en `parametros_defecto`: de serie 0 = el río de siempre, idéntico
		# casilla a casilla) añade meandros cortos (un segundo ruido, más rápido) y un ancho que respira entre `ancho_rio - 1` y `ancho_rio + 1`. Los ruidos solo se LEEN: no tocan `rng`.
		var sinuoso: float = clampf(float(p.get("rio_sinuoso", 0)), 0.0, 100.0) / 100.0
		for t in range(1, largo_eje - 1):
			var desp: float = ruido.get_noise_1d(fase + t * 0.6) * ancho_eje * 0.18
			var anch_t: int = anch
			if sinuoso > 0.0:
				desp += ruido.get_noise_1d(fase + 311.0 + t * 1.9) * ancho_eje * 0.08 * sinuoso
				var resp: float = ruido.get_noise_1d(fase + 677.0 + t * 0.9)
				if resp > 0.30 - 0.25 * sinuoso:
					anch_t = mini(anch + 1, 4)
				elif resp < -0.30 + 0.25 * sinuoso:
					anch_t = maxi(anch - 1, 1)
			var lo: int = roundi(base_r + desp - (anch_t - 1) * 0.5)
			var hi: int = lo + anch_t - 1
			if prev_lo >= 0:                             # que cada fila toque la anterior por un lado (sin saltos en diagonal)
				lo = mini(lo, prev_hi)
				hi = maxi(hi, prev_lo)
			prev_lo = lo
			prev_hi = hi
			for a in range(lo, hi + 1):
				var c: Vector2i = Vector2i(a, t) if vertical else Vector2i(t, a)
				if c.x < 1 or c.y < 1 or c.x > w - 2 or c.y > h - 2:
					continue
				if _camino_b.has(c):
					_suelo_bosque[c] = "R"
				else:
					g[c.y * w + c.x] = AGUA
					_suelo_bosque.erase(c)
					rio_celdas.append(c)
		# Las ORILLAS: una casilla de hierba a cada lado del agua, de punta a punta (si no, los tramos que pasan entre árboles quedarían
		# sueltos y se taparían). Cerca del paso de tierra no: serían un camino para rodear los muros.
		for c in rio_celdas:
			for d in DIRS:
				var q: Vector2i = (c as Vector2i) + d
				if q.x >= 1 and q.y >= 1 and q.x <= w - 2 and q.y <= h - 2 and _tipo(q) == MURO and not protegidas.has(q):
					_poner(q, SUELO)
					_suelo_bosque[q] = ","
	# 7 · La hierba alta (`v`, arde): las manchas más altas de otro ruido, `hierba_alta` % de la hierba y los claros (no el camino).
	var pct_alta: float = clampf(float(p["hierba_alta"]), 0.0, 100.0)
	if pct_alta > 0.0:
		var alta: FastNoiseLite = FastNoiseLite.new()
		alta.seed = semilla + 31
		alta.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		alta.frequency = 0.15
		var vals: Array = []
		for c in _suelo_bosque:
			if String(_suelo_bosque[c]) == "," or String(_suelo_bosque[c]) == ".":
				vals.append(alta.get_noise_2d(float(c.x), float(c.y)))
		if not vals.is_empty():
			vals.sort()
			var umbral: float = float(vals[clampi(int(vals.size() * (1.0 - pct_alta / 100.0)), 0, vals.size() - 1)])
			for c in _suelo_bosque.keys():
				var l: String = String(_suelo_bosque[c])
				if (l == "," or l == ".") and alta.get_noise_2d(float(c.x), float(c.y)) >= umbral:
					_suelo_bosque[c] = "v"
	# 8 · El paso de tierra, al final (que nada lo vuelva a abrir).
	if k_tierra >= 1 and rutas.has(k_tierra):
		_poner_precipicio(rutas[k_tierra], centros[k_tierra], r)
		_avisar_si_falta_puente()


## 28/11 (Pablo): el puente de tierra es TIERRA + SUELO + FLECHA (la barrera sale de la demo). Un precipicio solo se puede cruzar si la jugadora tiene esas tres runas: se avisa (una vez) si el kit o las runas elegidas no las tienen.
const RUNAS_PUENTE: Array = ["tierra", "suelo", "flecha"]
func _avisar_si_falta_puente() -> void:
	var tengo: Array = runas()
	for r in RUNAS_PUENTE:
		if not tengo.has(r):
			var msg: String = "Hay un precipicio y se cruza con tierra + suelo + flecha (+1 casilla por línea), pero las runas elegidas no tienen «%s»." % r
			if not avisos.has(msg):
				avisos.append(msg)
			return


## La menor distancia de `c` a los centros que ya hay (INF si no hay ninguno).
func _lejania(c: Vector2i, centros: Array) -> float:
	var dm: float = INF
	for o in centros:
		dm = minf(dm, Vector2(c).distance_to(Vector2(o)))
	return dm


## Dónde poner un claro: de 40 sitios al azar, el más alejado de los que ya hay. Con `lado`, pegado a ese borde (el claro toca la
## fila o columna 1); sin lado, el del inicio va al sur (la cámara mira al norte: se entra desde abajo) y los demás, en cualquier sitio.
func _sitio_claro(centros: Array, r: int, lado: String, es_inicio: bool) -> Vector2i:
	var mejor: Vector2i = Vector2i(w / 2, h / 2)
	var mejor_d: float = -1.0
	for _i in range(40):
		var c: Vector2i
		match lado:
			"o":
				c = Vector2i(r, _azar(r + 2, h - r - 3))
			"e":
				c = Vector2i(w - 1 - r, _azar(r + 2, h - r - 3))
			"n":
				c = Vector2i(_azar(r + 2, w - r - 3), r)
			"s":
				c = Vector2i(_azar(r + 2, w - r - 3), h - 1 - r)
			_:
				if es_inicio:
					c = Vector2i(_azar(r + 2, w - r - 3), _azar(int(h * 0.68), h - r - 2))
				else:
					c = Vector2i(_azar(r + 2, w - r - 3), _azar(r + 2, h - r - 3))
		c = Vector2i(clampi(c.x, 1, w - 2), clampi(c.y, 1, h - 2))
		var d: float = _lejania(c, centros)
		if d > mejor_d:
			mejor_d = d
			mejor = c
	return mejor


## Abre un camino de `ancho` casillas entre dos puntos y devuelve sus casillas en orden (de `a` a `b`). Una curva cuadrática con el punto de
## control apartado del medio hacia un lado al azar (`serp` × la distancia) y un serpenteo fino encima; los pasos son de una casilla en
## cruz (nunca en diagonal: la jugadora y los enemigos andan a cuatro vecinas).
func _camino_entre(a: Vector2i, b: Vector2i, ancho: int, serp: float, ruido: FastNoiseLite) -> Array:
	var va: Vector2 = Vector2(a)
	var vb: Vector2 = Vector2(b)
	var largo: float = va.distance_to(vb)
	var perp: Vector2 = (vb - va).orthogonal().normalized() if largo > 0.0 else Vector2.ZERO
	var ctrl: Vector2 = (va + vb) * 0.5 + perp * largo * serp * rng.randf_range(-0.55, 0.55)
	var fase: float = rng.randf() * 100.0
	var pasos: int = maxi(2, int(largo * 3.0))
	var res: Array = []
	var prev: Vector2i = Vector2i(-1, -1)
	for i in range(pasos + 1):
		var t: float = float(i) / pasos
		var pt: Vector2 = va.lerp(ctrl, t).lerp(ctrl.lerp(vb, t), t)
		pt += perp * ruido.get_noise_1d(fase + t * largo * 0.35) * 2.5 * serp * sin(PI * t)
		var c: Vector2i = Vector2i(clampi(roundi(pt.x), 1, w - 2), clampi(roundi(pt.y), 1, h - 2))
		if prev.x < 0:
			_brocha(c, ancho)
			res.append(c)
		else:
			var q: Vector2i = prev
			while q != c:
				if q.x != c.x:
					q.x += signi(c.x - q.x)
				else:
					q.y += signi(c.y - q.y)
				_brocha(q, ancho)
				res.append(q)
		prev = c
	return res


func _brocha(c: Vector2i, ancho: int) -> void:
	for dy in range(ancho):
		for dx in range(ancho):
			var q: Vector2i = c + Vector2i(dx - (ancho - 1) / 2, dy - (ancho - 1) / 2)
			if q.x < 1 or q.y < 1 or q.x > w - 2 or q.y > h - 2:
				continue
			_poner(q, SUELO)
			_suelo_bosque[q] = "g"
			_camino_b[q] = true


## La casilla de suelo más cercana a `c` (en un radio de 6), o (-1, -1).
func _suelo_cerca(c: Vector2i) -> Vector2i:
	var mejor: Vector2i = Vector2i(-1, -1)
	for dy in range(-6, 7):
		for dx in range(-6, 7):
			var q: Vector2i = c + Vector2i(dx, dy)
			if _tipo(q) == SUELO and (mejor.x < 0 or (q - c).length_squared() < (mejor - c).length_squared()):
				mejor = q
	return mejor


## EL PASO DE TIERRA (24/11, Pablo: «el agua es un muro natural; que sea un PRECIPICIO lo que te permita hacer un puente, y el puente se crea
## DESDE la tierra que existe, no de la nada»): en el último tramo del camino de esa salida que ya está fuera de los dos claros, una franja de
## VACÍO (letra « », sin suelo) de `ancho_precipicio` casillas de hondo que corta el camino de lado a lado. Se cruza con el puente de tierra
## (tierra + suelo + flecha, +1 casilla por línea; 28/11, antes barrera + líneas) lanzado desde la casilla del borde: nace sobre ese suelo y se tiende sobre el vacío (eso último es trabajo de HECHIZOS).
## Si aún se puede rodear, la grieta se alarga a los lados (solo por suelo: los árboles la frenan) hasta que, sin cruzarla, desde el claro de
## dentro no se llega al de la salida. Para el resto del generador las casillas del precipicio son suelo ocupado (nada se pone encima) y al
## escribir el plano salen como « ».
func _poner_precipicio(ruta: Array, centro_fin: Vector2i, r: int) -> void:
	var origen: Vector2i = ruta[0]
	# Los sitios donde probar, del más cercano a la salida hacia dentro: los que ya están fuera de los dos claros y, si no hay, la mitad del camino.
	var candidatos: Array = []
	for i in range(ruta.size() - 1, 1, -1):
		var c: Vector2i = ruta[i]
		if Vector2(c).distance_to(Vector2(centro_fin)) > r + 1 and Vector2(c).distance_to(Vector2(origen)) > r + 1:
			candidatos.append(i)
	if candidatos.is_empty() and ruta.size() >= 6:
		candidatos.append(ruta.size() / 2)              # claros muy juntos: a mitad de camino
	if candidatos.is_empty():
		avisos.append("El camino de la salida del paso de tierra es demasiado corto para el precipicio: aleja su claro o agranda el mapa.")
		return
	var ancho: int = clampi(int(p["ancho_camino"]), 1, 4)
	var s_min: int = -(ancho - 1) / 2                  # lo que ocupa el camino de lado a lado (como `_brocha`)
	var s_max: int = ancho / 2
	var hondo: int = clampi(int(p.get("ancho_precipicio", 2)), 1, 5)
	_tierra_puntos = [_suelo_cerca(origen), _suelo_cerca(centro_fin)]
	var bien: bool = false
	var c0: Vector2i = ruta[int(candidatos[0])]
	for k in range(0, mini(candidatos.size(), 24), 2):            # cada 2 casillas, como mucho 12 sitios
		bien = _cortar_con_precipicio(ruta, int(candidatos[k]), s_min, s_max, hondo)
		if bien:
			break
	if not bien:
		avisos.append("No se ha podido cortar con un precipicio el camino de la salida del paso de tierra cerca de (%d, %d): ponlo a mano (letra espacio)." % [c0.x, c0.y])


## Prueba a cortar el camino en `ruta[i0]` con una franja de vacío de `hondo` casillas (a lo largo del camino) en el eje por el que avanza y,
## si no sale, en el otro. Deja todo como estaba si no lo consigue.
func _cortar_con_precipicio(ruta: Array, i0: int, _s_min: int, s_max: int, hondo: int) -> bool:
	var d: Vector2i = (ruta[mini(i0 + 3, ruta.size() - 1)] as Vector2i) - (ruta[maxi(i0 - 3, 0)] as Vector2i)
	var ejes: Array = [Vector2i(1, 0), Vector2i(0, 1)] if absi(d.x) >= absi(d.y) else [Vector2i(0, 1), Vector2i(1, 0)]
	var c0: Vector2i = ruta[i0]
	var bien: bool = false
	for e in ejes:
		var eje: Vector2i = e
		var trav: Vector2i = Vector2i(eje.y, eje.x)
		var foto: Array = [_suelo_bosque.duplicate(), _ocupada.duplicate()]
		precipicio = []
		var hay: Dictionary = {}
		for lado in range(s_max + 1, 14):
			for s in range(-lado, lado + 1):
				for j in range(hondo):
					var c: Vector2i = c0 + trav * s + eje * j
					if c.x < 1 or c.y < 1 or c.x > w - 2 or c.y > h - 2 or _tipo(c) != SUELO or hay.has(c):
						continue
					hay[c] = true
					precipicio.append(c)
					_ocupar(c)
					_suelo_bosque.erase(c)
			if _tierra_cierra():
				break
		# Bien cortado: no se rodea y hay al menos un sitio donde el hueco mide justo `hondo` en línea recta con suelo firme a los dos lados
		# (desde donde nace el puente y donde llega). En un camino que baja en escalera no todo su ancho cruza recto: basta con uno.
		var cruce: bool = false
		for s in range(-14, 15):
			var base: Vector2i = c0 + trav * s
			var antes: Vector2i = base - eje
			var despues: Vector2i = base + eje * hondo
			var ok: bool = _tipo(antes) == SUELO and not hay.has(antes) and _tipo(despues) == SUELO and not hay.has(despues)
			for j in range(hondo):
				ok = ok and hay.has(base + eje * j)
			cruce = cruce or ok
		bien = not precipicio.is_empty() and _tierra_cierra() and cruce
		if bien:
			break
		_suelo_bosque = foto[0]
		_ocupada = foto[1]
		precipicio = []
	return bien


## ¿El precipicio corta de verdad? Sin cruzarlo, desde el claro de dentro no se llega al de la salida.
func _tierra_cierra() -> bool:
	if precipicio.is_empty() or _tierra_puntos.size() < 2:
		return true
	var desde: Vector2i = _tierra_puntos[0]
	var hasta: Vector2i = _tierra_puntos[1]
	if desde.x < 0 or hasta.x < 0:
		return true
	var bloq: Dictionary = {}
	for c in precipicio:
		bloq[c] = true
	return _distancias(desde, bloq)[hasta.y * w + hasta.x] < 0


# =====================================================================================================================
#  «pagina»: crece desde una sala raíz, con grupos simétricos y bucles
# =====================================================================================================================

func _gen_pagina() -> void:
	w = clampi(int(p["ancho"]), 15, ANCHO_MAX)
	h = clampi(int(p["alto"]), 15, ALTO_MAX)
	g = PackedByteArray()
	g.resize(w * h)
	g.fill(MURO)
	if String(p.get("muros_interiores", "")) == "finos":
		_gen_pagina_finos()
		return
	var lmin: int = clampi(int(p["lado_min"]), 2, 12)
	var lmax: int = clampi(int(p["lado_max"]), lmin, 16)
	var quiero: int = clampi(int(p["n_salas"]), 2, 40)
	var sim: bool = bool(p["simetria"])
	var pasillos: float = clampf(float(p["pasillos"]), 0.0, 90.0)
	var rw: int = _azar(maxi(lmin, 3), maxi(lmax, 3))
	if rw % 2 == 0:
		rw += 1
	var rh: int = _azar(maxi(lmin, 3), maxi(lmax, 3))
	rw = mini(rw, w - 4 - (w % 2))
	rh = mini(rh, h - 4)
	var raiz: Rect2i = Rect2i((w - rw) / 2, h - 1 - rh, rw, rh)
	_eje = raiz.position.x + rw / 2
	_nueva_sala(raiz)
	salas[0]["eje"] = true
	var intentos: int = quiero * 80
	while salas.size() < quiero and intentos > 0:
		intentos -= 1
		var ip: int = clampi(salas.size() - 1 - int(absf(rng.randfn(0.0, salas.size() * 0.45))), 0, salas.size() - 1)
		var padre: Dictionary = salas[ip]
		var pr: Rect2i = padre["rect"]
		var lado: int = int([0, 0, 0, 0, 1, 1, 1, 3, 3, 3, 2][_azar(0, 10)])
		var ww: int = _azar(lmin, lmax)
		var hh: int = _azar(lmin, lmax)
		if _pct(pasillos):
			var largo: int = _azar(4, 8)
			var grueso: int = _azar(1, 2)
			ww = grueso if lado % 2 == 0 else largo
			hh = largo if lado % 2 == 0 else grueso
		var centrada: bool = sim and bool(padre["eje"]) and lado % 2 == 0
		if centrada and ww % 2 == 0:
			ww += 1
		var x: int = 0
		var y: int = 0
		match lado:
			0:
				y = pr.position.y - 1 - hh
				x = _eje - ww / 2 if centrada else _alinear(pr.position.x, pr.size.x, ww)
			2:
				y = pr.end.y + 1
				x = _eje - ww / 2 if centrada else _alinear(pr.position.x, pr.size.x, ww)
			1:
				x = pr.end.x + 1
				y = _alinear(pr.position.y, pr.size.y, hh)
			_:
				x = pr.position.x - 1 - ww
				y = _alinear(pr.position.y, pr.size.y, hh)
		var rect: Rect2i = Rect2i(x, y, ww, hh)
		if not _pagina_cabe(rect):
			continue
		var pc: Vector2i = _puerta_entre(pr, rect)
		if pc.x < 0:
			continue
		var nueva: int = _nueva_sala(rect)
		salas[nueva]["eje"] = centrada
		puertas.append({"c": pc, "salas": [ip, nueva], "tipo": "paso"})
		if sim and not centrada:
			var pm: int = ip if bool(padre["eje"]) else int(padre["gemela"])
			if pm >= 0:
				var rm: Rect2i = Rect2i(2 * _eje - (x + ww - 1), y, ww, hh)
				if rm != rect and _pagina_cabe(rm):
					var gm: int = _nueva_sala(rm)
					salas[nueva]["gemela"] = gm
					salas[gm]["gemela"] = nueva
					puertas.append({"c": Vector2i(2 * _eje - pc.x, pc.y), "salas": [pm, gm], "tipo": "paso"})
	# Bucles: entre salas que comparten pared y no tienen puerta.
	var unidas: Dictionary = {}
	for pu in puertas:
		var de: Array = pu["salas"]
		unidas[Vector2i(mini(int(de[0]), int(de[1])), maxi(int(de[0]), int(de[1])))] = true
	var bucles: float = clampf(float(p["bucles"]), 0.0, 100.0)
	for i in range(salas.size()):
		for j in range(i + 1, salas.size()):
			if unidas.has(Vector2i(i, j)):
				continue
			var pc2: Vector2i = _puerta_entre(salas[i]["rect"], salas[j]["rect"])
			if pc2.x >= 0 and _pct(bucles):
				puertas.append({"c": pc2, "salas": [i, j], "tipo": "paso"})
	for s in salas:
		var r: Rect2i = s["rect"]
		for yy in range(r.position.y, r.end.y):
			for xx in range(r.position.x, r.end.x):
				g[yy * w + xx] = SUELO
	for pu in puertas:
		g[int(pu["c"].y) * w + int(pu["c"].x)] = SUELO
	if salas.size() < quiero:
		avisos.append("Solo caben %d salas de las %d pedidas en %d × %d: agranda el mapa o achica las salas." % [salas.size(), quiero, w, h])


## 28/11 (idea de Pablo: «muros gruesos para el límite del mapa y finos para el entrenivel»; la masa de muro no es terreno útil): `muros_interiores` = "finos" (NO está en `parametros_defecto`
## a propósito, como `salas_grandes`: así la línea `; generador` de los mapas que ya existen no cambia; apagado = el «pagina» de siempre). Las salas se reparten en el mapa por PARTICIÓN
## BINARIA (se corta el rectángulo útil con un muro de UNA casilla, y cada mitad con otro, hasta tener `n_salas`), así que no queda roca maciza entre ellas: cada pareja de salas vecinas
## comparte un tabique de una casilla. Alrededor, un borde de roca de `MARGEN_FINOS` casillas. Las puertas son huecos en el tabique: un árbol que une todas las salas (bucles % de las demás parejas).
## Usa `ancho`, `alto`, `n_salas`, `lado_min` y `bucles`; ignora `lado_max`, `pasillos` y `simetria`. Para que las salas midan lo que se quiere, el mapa tiene que ser del tamaño justo
## (≈ n_salas × lado² + muros): el reparto llena SIEMPRE el rectángulo útil entero.
const MARGEN_FINOS: int = 3

## 28/11 (segunda tanda): ancho × alto del mapa para `muros_interiores` a partir del nº de salas y de los planos (ancho, alto) de los puzles pedidos: cada sala de puzle, su plano + 1 casilla de
## margen por lado; las demás, `lado_min`². Como el reparto da salas de área parecida (no por plano), se pide por sala lo mayor entre la media con un 25 % de holgura y el 85 % de la mayor
## plantilla; proporción 4:3, más los muros de 1 casilla y el borde de `MARGEN_FINOS`. No se puede hacer DENTRO de `generar`: `parametros_defecto` ya trae `ancho`/`alto` y los puzles se asignan a las
## salas DESPUÉS de trazarlas (`_colocar_catalogo`), así que quien conoce la lista (p. ej. `generar_playtest_puzles.gd`, con `"tamano": "auto"`) llama a esta función y pasa el resultado.
static func tamano_para(n_salas: int, planos: Array, lado_min: int = 7) -> Vector2i:
	var suma: int = 0
	var mayor: int = 0
	for pl in planos:
		var a: int = ((pl as Vector2i).x + 2) * ((pl as Vector2i).y + 2)
		suma += a
		mayor = maxi(mayor, a)
	suma += maxi(0, n_salas - planos.size()) * lado_min * lado_min
	var por_sala: float = maxf(float(suma) / maxf(1.0, float(n_salas)) * 1.25, float(mayor) * 0.85) * 1.2      # (el 1,2: holgura para que los cortes puedan escalonarse y no salgan cruces en +)
	var util: float = por_sala * float(n_salas)
	var alto_u: float = sqrt(util * 0.75)
	var ancho_u: float = util / alto_u
	var lado: float = sqrt(por_sala)
	var cols: int = maxi(1, int(round(ancho_u / lado)))
	var fils: int = maxi(1, int(round(alto_u / lado)))
	return Vector2i(int(ceil(ancho_u)) + cols - 1 + 2 * MARGEN_FINOS, int(ceil(alto_u)) + fils - 1 + 2 * MARGEN_FINOS)


func _gen_pagina_finos() -> void:
	var lmin: int = clampi(int(p["lado_min"]), 3, 12)
	var quiero: int = clampi(int(p["n_salas"]), 2, 40)
	var hojas: Array = []
	_cortes_finos = []
	_finos_partir(Rect2i(MARGEN_FINOS, MARGEN_FINOS, w - 2 * MARGEN_FINOS, h - 2 * MARGEN_FINOS), quiero, lmin, hojas)
	# La raíz (salas[0], la del inicio) es la más al sur; a igualdad, la más ancha.
	hojas.sort_custom(func(a: Rect2i, b: Rect2i) -> bool:
		return a.end.y > b.end.y or (a.end.y == b.end.y and a.size.x > b.size.x))
	for r in hojas:
		_nueva_sala(r)
		for yy in range(r.position.y, r.end.y):
			for xx in range(r.position.x, r.end.x):
				g[yy * w + xx] = SUELO
	salas[0]["eje"] = true
	# Parejas de salas vecinas (con tabique de una casilla y solape): un árbol (Kruskal al azar) y, de las demás, los bucles.
	var pares: Array = []
	for i in range(salas.size()):
		for j in range(i + 1, salas.size()):
			var pc: Vector2i = _puerta_entre(salas[i]["rect"], salas[j]["rect"])
			if pc.x >= 0:
				pares.append([i, j, pc])
	_barajar(pares)
	var padre: Array = range(salas.size())
	var bucles: float = clampf(float(p["bucles"]), 0.0, 100.0)
	for par in pares:
		var a: int = int(par[0])
		var b: int = int(par[1])
		while padre[a] != a:
			a = padre[a]
		while padre[b] != b:
			b = padre[b]
		if a != b:
			padre[a] = b
		elif not _pct(bucles):
			continue
		puertas.append({"c": par[2], "salas": [par[0], par[1]], "tipo": "paso"})
		g[int((par[2] as Vector2i).y) * w + int((par[2] as Vector2i).x)] = SUELO
	if salas.size() < quiero:
		avisos.append("Solo caben %d salas de las %d pedidas en %d × %d con salas de al menos %d: agranda el mapa o achica las salas." % [salas.size(), quiero, w, h, lmin])


## 28/11 (segunda tanda): `muros_irregulares` (0-100, de serie 100; SOLO con `muros_interiores`): con 0 es la partición recta de la primera prueba. Con más, (1) los cortes se reparten
## con más desigualdad (salas de tamaños más distintos, alguna grande), (2) un corte nunca queda alineado (±1) con otro cortándose en cruz (+): `_corte_choca`, y (3) con ese % de
## probabilidad un rectángulo de 5 salas o más se parte en MOLINETE (4 salas alrededor de una central: cada muro llega solo hasta el siguiente) en vez de con un muro de punta a punta.
var _cortes_finos: Array = []         ## {v: bool, pos: int, lo: int, hi: int}: los muros ya trazados (v = columna), para no alinear los siguientes con ellos

func _corte_choca(v: bool, pos: int, lo: int, hi: int) -> bool:
	for c in _cortes_finos:
		if bool(c["v"]) == v and absi(int(c["pos"]) - pos) <= 1 and int(c["lo"]) <= hi + 1 and int(c["hi"]) >= lo - 1:
			return true
	return false


## Parte `r` en `n` salas con muros de una casilla (ver `_gen_pagina_finos`): el eje largo manda, la proporción de la mitad sigue a la de salas que lleva, con algo de azar.
func _finos_partir(r: Rect2i, n: int, lmin: int, hojas: Array) -> void:
	if n <= 1:
		hojas.append(r)
		return
	var irr: float = clampf(float(p.get("muros_irregulares", 100)), 0.0, 100.0)
	if n >= 5 and irr > 0.0 and _pct(irr) and _finos_molinete(r, n, lmin, hojas):
		return
	var vertical: bool = r.size.x > r.size.y * 1.25 or (r.size.y <= r.size.x * 1.25 and _pct(50.0))   # vertical = el muro es una columna
	for _intento in range(2):
		var largo: int = r.size.x if vertical else r.size.y
		if largo - 1 >= 2 * lmin:
			var k: int = clampi(int(round(n * rng.randf_range(0.35, 0.65))), 1, n - 1)
			var holgura: float = 0.06 + 0.12 * irr / 100.0
			var ideal: int = int(round((largo - 1) * (float(k) / n + rng.randf_range(-holgura, holgura))))
			var corte: int = clampi(ideal, lmin, largo - 1 - lmin)
			var ini: int = r.position.x if vertical else r.position.y
			var lo: int = r.position.y if vertical else r.position.x
			var hi: int = r.end.y - 1 if vertical else r.end.x - 1
			if irr > 0.0:
				for d in [0, 1, -1, 2, -2, 3, -3]:
					var q: int = clampi(ideal + d, lmin, largo - 1 - lmin)
					if not _corte_choca(vertical, ini + q, lo, hi):
						corte = q
						break
			_cortes_finos.append({"v": vertical, "pos": ini + corte, "lo": lo, "hi": hi})
			if vertical:
				_finos_partir(Rect2i(r.position, Vector2i(corte, r.size.y)), k, lmin, hojas)
				_finos_partir(Rect2i(r.position.x + corte + 1, r.position.y, largo - 1 - corte, r.size.y), n - k, lmin, hojas)
			else:
				_finos_partir(Rect2i(r.position, Vector2i(r.size.x, corte)), k, lmin, hojas)
				_finos_partir(Rect2i(r.position.x, r.position.y + corte + 1, r.size.x, largo - 1 - corte), n - k, lmin, hojas)
			return
		vertical = not vertical
	hojas.append(r)          # no se puede partir más sin bajar de `lado_min`: queda una sala grande


## Molinete: 4 salas en aspa y una central (muros en X1, Y1, X2, Y2; ninguno cruza el rectángulo entero). Las `n - 5` salas que sobran se reparten entre las cinco, a la más grande por sala.
## false (sin tocar nada) si el rectángulo no da para cinco salas de `lmin`.
func _finos_molinete(r: Rect2i, n: int, lmin: int, hojas: Array) -> bool:
	var x0: int = r.position.x
	var y0: int = r.position.y
	var x1: int = r.end.x
	var y1: int = r.end.y
	if r.size.x < 3 * lmin + 2 or r.size.y < 3 * lmin + 2:
		return false
	var cx1: int = clampi(x0 + int(round(r.size.x * rng.randf_range(0.28, 0.42))), x0 + lmin, x1 - 2 * lmin - 2)
	var cx2: int = clampi(x0 + int(round(r.size.x * rng.randf_range(0.58, 0.72))), cx1 + lmin + 1, x1 - 1 - lmin)
	var cy1: int = clampi(y0 + int(round(r.size.y * rng.randf_range(0.28, 0.42))), y0 + lmin, y1 - 2 * lmin - 2)
	var cy2: int = clampi(y0 + int(round(r.size.y * rng.randf_range(0.58, 0.72))), cy1 + lmin + 1, y1 - 1 - lmin)
	var piezas: Array = [
		Rect2i(x0, y0, cx1 - x0, cy2 - y0),                       # arriba a la izquierda (alta)
		Rect2i(cx1 + 1, y0, x1 - cx1 - 1, cy1 - y0),              # arriba a la derecha (ancha)
		Rect2i(cx2 + 1, cy1 + 1, x1 - cx2 - 1, y1 - cy1 - 1),     # abajo a la derecha (alta)
		Rect2i(x0, cy2 + 1, cx2 - x0, y1 - cy2 - 1),              # abajo a la izquierda (ancha)
		Rect2i(cx1 + 1, cy1 + 1, cx2 - cx1 - 1, cy2 - cy1 - 1)]   # la central
	var espejo: bool = _pct(50.0)
	if espejo:
		for i in range(piezas.size()):
			var q: Rect2i = piezas[i]
			piezas[i] = Rect2i(x0 + x1 - q.end.x, q.position.y, q.size.x, q.size.y)
	var reparto: Array = [1, 1, 1, 1, 1]
	for _i in range(n - 5):
		var mejor: int = 0
		var ma: float = -1.0
		for i in range(5):
			var a: float = float((piezas[i] as Rect2i).get_area()) / float(reparto[i])
			if a > ma:
				ma = a
				mejor = i
		reparto[mejor] += 1
	# los cuatro muros (en coordenadas ya espejadas) para que los siguientes cortes no se alineen con ellos
	var mx1: int = x0 + x1 - 1 - cx1 if espejo else cx1
	var mx2: int = x0 + x1 - 1 - cx2 if espejo else cx2
	_cortes_finos.append({"v": true, "pos": mx1, "lo": y0, "hi": cy2})
	_cortes_finos.append({"v": true, "pos": mx2, "lo": cy1 + 1, "hi": y1 - 1})
	_cortes_finos.append({"v": false, "pos": cy1, "lo": mini(mx1, mx2) , "hi": x1 - 1})
	_cortes_finos.append({"v": false, "pos": cy2, "lo": x0, "hi": maxi(mx1, mx2)})
	for i in range(5):
		_finos_partir(piezas[i], int(reparto[i]), lmin, hojas)
	return true


## 28/11 (segunda tanda, SOLO con `muros_interiores`): ninguna puerta de un tabique en línea recta (misma fila o columna, sin pared en medio, a `TIRO_ALCANCE` casillas o menos) con una pieza
## que reacciona a un hechizo ni con la boca de una trampa de pared: si no, una flecha desde la sala de al lado enciende el brasero o prende el barril por el hueco y se salta el puzle.
## Se aplica justo después de estampar las plantillas (las puertas se pusieron antes, en el centro del solape). Si en el tabique hay otro sitio sin tiro, la puerta se mueve allí (la más
## cercana a su sitio); si no, se queda donde menos piezas ve y se emite un AVISO. `puertas_sin_tiro: false` lo apaga (para medir el «antes»).
const DISPARABLES: Array[String] = ["brasero", "barril", "seto", "cristal", "receptor", "geoda", "prisma", "mural", "muro", "trampa_dragon", "trampa_flechas"]
const TIRO_ALCANCE: int = 7
var tiro_stats: Dictionary = {}         ## {antes, despues, movidas, sin_sitio}: puertas en línea de tiro antes y después de la regla (solo con `muros_interiores`)

func _disparables() -> Dictionary:
	var res: Dictionary = {}
	for l in lineas:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			if DISPARABLES.has(t[2]) or (t[2] == "pulsador" and String(l).contains("modo=magia")):
				res[Vector2i(t[3].to_int(), t[4].to_int())] = t[2]
	for c in letras:
		if String(letras[c]) == "T" or String(letras[c]) == "z":
			res[c] = "brasero" if String(letras[c]) == "T" else "seto"
	return res


## Cuántas piezas disparables hay en línea recta con la puerta `c` (eje `d`), hasta `TIRO_ALCANCE` casillas por cada lado y sin atravesar pared (una trampa de pared cuenta: es la que corta).
func _tiros_en(c: Vector2i, d: Vector2i, dis: Dictionary) -> int:
	var n: int = 0
	for sg in [-1, 1]:
		for k in range(1, TIRO_ALCANCE + 1):
			var q: Vector2i = c + d * sg * k
			if not _dentro(q):
				break
			if dis.has(q):
				n += 1
			if _tipo(q) == MURO:
				break
	return n


func _puertas_sin_tiro() -> void:
	tiro_stats = {}
	if String(p.get("muros_interiores", "")) != "finos":
		return
	var dis: Dictionary = _disparables()
	var ocupadas: Dictionary = {}
	for o in objetos:
		ocupadas[o["c"]] = true
	for c in letras:
		ocupadas[c] = true
	for c in _bloqueos:
		ocupadas[c] = true
	var antes: int = 0
	var despues: int = 0
	var movidas: int = 0
	var sin_sitio: int = 0
	var encendida: bool = bool(p.get("puertas_sin_tiro", true))
	for pu in puertas:
		var c0: Vector2i = pu["c"]
		var d: Vector2i = Vector2i(0, 1) if (_tipo(c0 + Vector2i(-1, 0)) == MURO and _tipo(c0 + Vector2i(1, 0)) == MURO) else Vector2i(1, 0)
		var perp: Vector2i = Vector2i(d.y, d.x)
		var n0: int = _tiros_en(c0, d, dis)
		antes += 1 if n0 > 0 else 0
		if n0 == 0 or not encendida:
			despues += 1 if n0 > 0 else 0
			continue
		var mejor: Vector2i = c0
		var mejor_n: int = n0
		for sg in [1, -1]:
			var q: Vector2i = c0
			while true:
				q += perp * sg
				if _tipo(q) != MURO or _tipo(q - d) != SUELO or _tipo(q + d) != SUELO or ocupadas.has(q) or ocupadas.has(q - d) or ocupadas.has(q + d):
					break
				var junto: bool = false
				for otra in puertas:
					if otra != pu and absi((otra["c"] as Vector2i).x - q.x) <= 1 and absi((otra["c"] as Vector2i).y - q.y) <= 1:
						junto = true
				if junto:
					continue
				var nq: int = _tiros_en(q, d, dis)
				if nq < mejor_n or (nq == mejor_n and mejor != c0 and (q - c0).length_squared() < (mejor - c0).length_squared()):
					mejor = q
					mejor_n = nq
		if mejor != c0:
			g[c0.y * w + c0.x] = MURO
			g[mejor.y * w + mejor.x] = SUELO
			pu["c"] = mejor
			movidas += 1
		if mejor_n > 0:
			despues += 1
			sin_sitio += 1
			avisos.append("Puerta en %d,%d (salas %s): queda en línea de tiro con %d pieza(s) que reaccionan a hechizos y el tabique no deja otro sitio." % [mejor.x, mejor.y, str(pu["salas"]), mejor_n])
	tiro_stats = {"puertas": puertas.size(), "antes": antes, "despues": despues, "movidas": movidas, "sin_sitio": sin_sitio}


## Dónde empieza un tramo de largo `l` pegado a otro que va de `p0` con largo `pl`: centrado la mitad de las veces; si no, donde caiga con solape.
func _alinear(p0: int, pl: int, l: int) -> int:
	if _pct(50.0):
		return p0 + (pl - l) / 2
	return _azar(p0 - l + 1, p0 + pl - 1)


func _pagina_cabe(rect: Rect2i) -> bool:
	if not Rect2i(1, 1, w - 2, h - 2).encloses(rect):
		return false
	var gorda: Rect2i = rect.grow(1)
	for s in salas:
		if gorda.intersects(s["rect"]):
			return false
	return true


## La casilla de pared entre dos salas separadas por una sola pared y con solape; (-1, -1) si no son vecinas.
func _puerta_entre(a: Rect2i, b: Rect2i) -> Vector2i:
	var x0: int = maxi(a.position.x, b.position.x)
	var x1: int = mini(a.end.x, b.end.x) - 1
	var y0: int = maxi(a.position.y, b.position.y)
	var y1: int = mini(a.end.y, b.end.y) - 1
	if x1 >= x0:
		if b.end.y + 1 == a.position.y:
			return Vector2i((x0 + x1) / 2, a.position.y - 1)
		if a.end.y + 1 == b.position.y:
			return Vector2i((x0 + x1) / 2, a.end.y)
	if y1 >= y0:
		if a.end.x + 1 == b.position.x:
			return Vector2i(a.end.x, (y0 + y1) / 2)
		if b.end.x + 1 == a.position.x:
			return Vector2i(a.position.x - 1, (y0 + y1) / 2)
	return Vector2i(-1, -1)


# =====================================================================================================================
#  Común: retoques, borde, conexión
# =====================================================================================================================

func _nueva_sala(rect: Rect2i) -> int:
	salas.append({"id": salas.size(), "rect": rect, "rol": "", "eje": false, "gemela": -1, "viva": true, "enemigos": 0, "dist": 0})
	return salas.size() - 1


## 27/11 (salas muestrario de piezas, `docs/REVISION_ASSETS_CUEVA_RUINAS_2026-11-27.md`): `salas_grandes` = «32x22;32x23» (ancho × alto en casillas, separadas por «;»; NO está en `parametros_defecto`
## a propósito: si estuviera, todos los `; generador` de los mapas ya exportados cambiarían). Talla, DESPUÉS del algoritmo, una sala vacía de ese tamaño en un sitio que no pise ninguna otra sala (el laberinto de pasillos sí
## se pisa: la sala grande queda unida a los pasillos que la tocan, y de entre los sitios válidos se elige el que menos pasillos estropea). La sala nace con `rol = "grande"`: no es el inicio ni lleva enemigos, jarrones ni tesoro, y solo se llena si se le pide
## una plantilla del catálogo a mano (`; puzles`), que cabe justa. Una sala grande sin hueco avisa y no se talla (el resto del mapa queda como si no se hubiera pedido).
func _tallar_salas_grandes() -> void:
	var texto: String = String(p.get("salas_grandes", ""))
	if texto.strip_edges() == "":
		return
	for par in texto.split(";", false):
		var dim: PackedStringArray = par.strip_edges().split("x")
		if dim.size() != 2 or not dim[0].is_valid_int() or not dim[1].is_valid_int():
			avisos.append("salas_grandes: «%s» no es <ancho>x<alto>." % par)
			continue
		var tw: int = dim[0].to_int()
		var th: int = dim[1].to_int()
		if tw + 4 > w or th + 4 > h:
			avisos.append("La sala grande de %dx%d no cabe en un mapa de %d x %d." % [tw, th, w, h])
			continue
		# Dos sumas acumuladas: las casillas que ocupan las salas (con una de margen) y las que ya se pisan (pasillos del laberinto, agua…).
		var en_sala: PackedInt32Array = PackedInt32Array()
		en_sala.resize(w * h)
		for s in salas:
			var rs: Rect2i = (s["rect"] as Rect2i).grow(1)
			for y in range(maxi(0, rs.position.y), mini(h, rs.end.y)):
				for x in range(maxi(0, rs.position.x), mini(w, rs.end.x)):
					en_sala[y * w + x] = 1
		var suma_sala: PackedInt32Array = PackedInt32Array()
		var suma_piso: PackedInt32Array = PackedInt32Array()
		suma_sala.resize((w + 1) * (h + 1))
		suma_piso.resize((w + 1) * (h + 1))
		for y in range(h):
			for x in range(w):
				var k: int = (y + 1) * (w + 1) + x + 1
				suma_sala[k] = suma_sala[y * (w + 1) + x + 1] + suma_sala[(y + 1) * (w + 1) + x] - suma_sala[y * (w + 1) + x] + en_sala[y * w + x]
				suma_piso[k] = suma_piso[y * (w + 1) + x + 1] + suma_piso[(y + 1) * (w + 1) + x] - suma_piso[y * (w + 1) + x] + (1 if g[y * w + x] != MURO else 0)
		# Entre los sitios que no pisan ninguna sala (el laberinto de pasillos sí se puede pisar), el que toca más pasillos: así queda unida, y la que menos estropea entre las que sí.
		var mejor: Rect2i = Rect2i()
		var mejor_piso: int = -1
		for y0 in range(2, h - th - 2):
			for x0 in range(2, w - tw - 2):
				var x1: int = x0 - 1
				var y1: int = y0 - 1
				var x2: int = x0 + tw + 1
				var y2: int = y0 + th + 1
				if suma_sala[y2 * (w + 1) + x2] - suma_sala[y1 * (w + 1) + x2] - suma_sala[y2 * (w + 1) + x1] + suma_sala[y1 * (w + 1) + x1] != 0:
					continue
				var piso: int = suma_piso[y2 * (w + 1) + x2] - suma_piso[y1 * (w + 1) + x2] - suma_piso[y2 * (w + 1) + x1] + suma_piso[y1 * (w + 1) + x1]
				if piso < 6:
					continue                                  # toca tan poco lo ya pisable que quedaría suelta
				if mejor_piso < 0 or piso < mejor_piso:
					mejor_piso = piso
					mejor = Rect2i(x0, y0, tw, th)
		var union: Vector2i = Vector2i(-1, -1)          # solo si no toca ningún pasillo: dónde empieza el pasillo que la une
		var fuente: Vector2i = Vector2i(-1, -1)
		if mejor_piso < 0:
			# Ningún sitio toca lo ya pisable (mapas con pocos pasillos, «pagina»): el más cercano a ello, unido con un pasillo de dos casillas.
			var dist: PackedInt32Array = PackedInt32Array()
			dist.resize(w * h)
			dist.fill(-1)
			var origen: PackedInt32Array = PackedInt32Array()
			origen.resize(w * h)
			var cola: PackedInt32Array = PackedInt32Array()
			for i in range(w * h):
				if g[i] != MURO:
					dist[i] = 0
					origen[i] = i
					cola.append(i)
			var q: int = 0
			while q < cola.size():
				var i2: int = cola[q]
				q += 1
				for d in DIRS:
					var x: int = i2 % w + d.x
					var y: int = i2 / w + d.y
					if x < 1 or y < 1 or x >= w - 1 or y >= h - 1 or dist[y * w + x] >= 0:
						continue
					dist[y * w + x] = dist[i2] + 1
					origen[y * w + x] = origen[i2]
					cola.append(y * w + x)
			var mejor_d: int = 1 << 30
			for y0 in range(2, h - th - 2):
				for x0 in range(2, w - tw - 2):
					var x1: int = x0 - 1
					var y1: int = y0 - 1
					var x2: int = x0 + tw + 1
					var y2: int = y0 + th + 1
					if suma_sala[y2 * (w + 1) + x2] - suma_sala[y1 * (w + 1) + x2] - suma_sala[y2 * (w + 1) + x1] + suma_sala[y1 * (w + 1) + x1] != 0:
						continue
					var cx: int = x0 + tw / 2
					var cy: int = y0 + th / 2
					for pt in [Vector2i(cx, y0 - 2), Vector2i(x0 + tw + 1, cy), Vector2i(cx, y0 + th + 1), Vector2i(x0 - 2, cy)]:
						if pt.x < 1 or pt.y < 1 or pt.x >= w - 1 or pt.y >= h - 1:
							continue
						var dd: int = dist[pt.y * w + pt.x]
						if dd >= 0 and dd < mejor_d:
							mejor_d = dd
							mejor = Rect2i(x0, y0, tw, th)
							union = pt
							fuente = Vector2i(origen[pt.y * w + pt.x] % w, origen[pt.y * w + pt.x] / w)
			if union.x < 0:
				avisos.append("No hay hueco sin salas para la sala grande de %dx%d (se queda sin tallar)." % [tw, th])
				continue
		for y in range(mejor.position.y, mejor.end.y):
			for x in range(mejor.position.x, mejor.end.x):
				g[y * w + x] = SUELO
		if union.x >= 0:
			# Del punto de unión recto hasta la sala y, desde él, en L hasta la casilla pisable más cercana.
			var borde: Vector2i = Vector2i(clampi(union.x, mejor.position.x, mejor.end.x - 1), clampi(union.y, mejor.position.y, mejor.end.y - 1))
			_tallar_tramo(union, borde, false)
			_tallar_tramo(union, fuente, true)
		_nueva_sala(mejor)
		salas.back()["rol"] = "grande"


## Talla (SUELO) un tramo de dos casillas de ancho de `a` a `b`: primero en vertical y luego en horizontal (`en_ele` falso) o al revés.
func _tallar_tramo(a: Vector2i, b: Vector2i, en_ele: bool) -> void:
	var c: Vector2i = a
	var paso_x: int = signi(b.x - a.x)
	var paso_y: int = signi(b.y - a.y)
	while c.x != b.x or c.y != b.y:
		if en_ele and c.x != b.x:
			c.x += paso_x
		elif c.y != b.y:
			c.y += paso_y
		else:
			c.x += paso_x
		for dx in range(2):
			for dy in range(2):
				var q: Vector2i = c + Vector2i(dx, dy)
				if q.x >= 1 and q.y >= 1 and q.x < w - 1 and q.y < h - 1 and g[q.y * w + q.x] == MURO:
					g[q.y * w + q.x] = SUELO


func _aplicar_retoques(retoques: Dictionary) -> void:
	for c in retoques:
		var t: int = LETRA.find(String(retoques[c]))
		if t < 0 and String(retoques[c]).length() == 1 and LETRAS_TERRENO_MANO.contains(String(retoques[c])):
			t = SUELO                               # 3/12: el pincel de terreno (g R , v) es suelo; su letra se pone al final de `_poblar` (`_pintar_a_mano`)
		if t >= 0 and c is Vector2i:
			_poner(c, t)


func _cerrar_borde() -> void:
	for x in range(w):
		g[x] = MURO
		g[(h - 1) * w + x] = MURO
	for y in range(h):
		g[y * w] = MURO
		g[y * w + w - 1] = MURO


## Se queda con la mayor zona conexa; lo demás se tapa (puede pasar al pintar muros a mano o con formas de mapa raras).
func _quitar_inalcanzable() -> void:
	var res: Array = _componentes()
	var comp: PackedInt32Array = res[0]
	var tams: Array = res[1]
	if tams.size() <= 1:
		return
	var k: int = 0
	for t in range(tams.size()):
		if int(tams[t]) > int(tams[k]):
			k = t
	var quitadas: int = 0
	for i in range(w * h):
		if comp[i] >= 0 and comp[i] != k:
			g[i] = MURO
			quitadas += 1
	avisos.append("%d casillas quedaban aisladas del resto y se han tapado." % quitadas)


## El agua honda se nada, pero los enemigos no: si parte la tierra en trozos, se abre un vado (agua → suelo) por el camino más corto.
func _asegurar_tierra_conectada() -> void:
	for _v in range(80):
		var res: Array = _componentes(true)
		var comp: PackedInt32Array = res[0]
		var tams: Array = res[1]
		if tams.size() <= 1:
			return
		var k: int = 0
		for t in range(tams.size()):
			if int(tams[t]) < int(tams[k]):
				k = t
		var prev: PackedInt32Array = PackedInt32Array()
		prev.resize(w * h)
		prev.fill(-2)
		var cola: PackedInt32Array = PackedInt32Array()
		for i in range(w * h):
			if comp[i] == k:
				cola.append(i)
				prev[i] = -1
		var meta: int = -1
		var q: int = 0
		while q < cola.size() and meta < 0:
			var i2: int = cola[q]
			q += 1
			for d in DIRS:
				var x: int = i2 % w + d.x
				var y: int = i2 / w + d.y
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var j: int = y * w + x
				if prev[j] != -2 or g[j] == MURO:
					continue
				prev[j] = i2
				if g[j] == SUELO:
					meta = j
					break
				cola.append(j)
		if meta < 0:
			return
		var cur: int = prev[meta]
		while cur >= 0 and comp[cur] != k:
			g[cur] = SUELO
			cur = prev[cur]


func _revisar_salas_y_puertas() -> void:
	for s in salas:
		var r: Rect2i = s["rect"]
		var n: int = 0
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if _tipo(Vector2i(x, y)) == SUELO:
					n += 1
		if n * 2 < r.get_area() or n == 0:
			s["viva"] = false
	var buenas: Array = []
	for pu in puertas:
		var c: Vector2i = pu["c"]
		if _tipo(c) == MURO:
			continue
		var de: Array = []
		for sid in pu["salas"]:
			if bool(salas[int(sid)]["viva"]):
				de.append(int(sid))
		pu["salas"] = de
		buenas.append(pu)
	puertas = buenas


# =====================================================================================================================
#  Contenido
# =====================================================================================================================

func _vivas() -> Array:
	var res: Array = []
	for s in salas:
		if bool(s["viva"]):
			res.append(s)
	return res


## Casillas de suelo de una sala (sin agua).
func _celdas_sala(s: Dictionary) -> Array:
	var res: Array = []
	var r: Rect2i = s["rect"]
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if _tipo(Vector2i(x, y)) == SUELO:
				res.append(Vector2i(x, y))
	return res


func _puertas_de(id: int) -> Array:
	var res: Array = []
	for pu in puertas:
		if (pu["salas"] as Array).has(id):
			res.append(pu)
	return res


func _cerca_de_puerta(c: Vector2i, radio: int = 1) -> bool:
	for pu in puertas:
		var d: Vector2i = (pu["c"] as Vector2i) - c
		if absi(d.x) <= radio and absi(d.y) <= radio:
			return true
	return false


func _libre(c: Vector2i) -> bool:
	return _tipo(c) == SUELO and not _ocupada.has(c)


## La casilla de suelo libre más cercana al centro de la sala.
func _centro_libre(s: Dictionary) -> Vector2i:
	var r: Rect2i = s["rect"]
	var centro: Vector2 = Vector2(r.position) + Vector2(r.size - Vector2i.ONE) * 0.5
	var mejor: Vector2i = Vector2i(-1, -1)
	var md: float = INF
	for c in _celdas_sala(s):
		if _ocupada.has(c):
			continue
		var d: float = Vector2(c).distance_squared_to(centro)
		if d < md:
			md = d
			mejor = c
	return mejor


## ¿Se puede bloquear esta casilla (un cofre, un jarrón, un brasero) sin partir el mapa? La tierra que queda tiene que seguir siendo una sola pieza.
func _puede_bloquear(c: Vector2i) -> bool:
	if not _libre(c) or _cerca_de_puerta(c):
		return false
	var prueba: Dictionary = _bloqueos.duplicate()
	prueba[c] = true
	# Lo que ya bloquea y hay que TOCAR (cofres, braseros, bloques) tiene que conservar al menos una casilla libre al lado.
	for d in DIRS:
		var v: Vector2i = c + d
		if not _bloqueos.has(v):
			continue
		var libres: int = 0
		for d2 in DIRS:
			var u: Vector2i = v + d2
			if (_tipo(u) == SUELO or _puentes.has(u)) and not prueba.has(u):
				libres += 1
		if libres == 0:
			return false
	return (_componentes(true, prueba)[1] as Array).size() <= 1


func _ocupar(c: Vector2i, bloquea: bool = false) -> void:
	_ocupada[c] = true
	if bloquea:
		_bloqueos[c] = true


func _objeto(c: Vector2i, tipo: String, id: String = "") -> void:
	objetos.append({"c": c, "tipo": tipo, "id": id})


## Una salida en la sala `s`, lejos de `ref` (donde aparece la jugadora): la casilla libre más al sur y, a igualdad, la más alineada con `ref`.
func _poner_salida(s: Dictionary, destino: String, n: int, ref: Vector2i) -> bool:
	var mejor: Vector2i = Vector2i(-1, -1)
	for c in _celdas_sala(s):
		if _ocupada.has(c) or _cerca_de_puerta(c) or absi(c.x - ref.x) + absi(c.y - ref.y) < 2:
			continue
		if mejor.x < 0 or c.y > mejor.y or (c.y == mejor.y and absi(c.x - ref.x) < absi(mejor.x - ref.x)):
			mejor = c
	if mejor.x < 0:
		return false
	_ocupar(mejor)
	_objeto(mejor, "salida", "a_salida_%d" % n)
	lineas.append("; pieza a_salida_%d salida %d %d a=%s" % [n, mejor.x, mejor.y, destino])
	return true


## Como `_poner_salida`, pero pegada al LADO del borde pedido ("n", "s", "e", "o"): la casilla libre de la sala que más se acerca a ese
## borde y, a igualdad, la más alineada con `ref`. Sin lado, la de siempre.
func _poner_salida_lado(s: Dictionary, destino: String, n: int, ref: Vector2i, lado: String) -> bool:
	if not LADO_VEC.has(lado):
		return _poner_salida(s, destino, n, ref)
	var hacia: Vector2i = LADO_VEC[lado]
	var mejor: Vector2i = Vector2i(-1, -1)
	for c in _celdas_sala(s):
		if _ocupada.has(c) or _cerca_de_puerta(c) or absi(c.x - ref.x) + absi(c.y - ref.y) < 2:
			continue
		var a: int = c.x * hacia.x + c.y * hacia.y
		var am: int = mejor.x * hacia.x + mejor.y * hacia.y
		var lat: int = absi((c - ref).x * hacia.y) + absi((c - ref).y * hacia.x)
		var latm: int = absi((mejor - ref).x * hacia.y) + absi((mejor - ref).y * hacia.x)
		if mejor.x < 0 or a > am or (a == am and lat < latm):
			mejor = c
	if mejor.x < 0:
		return false
	_ocupar(mejor)
	_objeto(mejor, "salida", "a_salida_%d" % n)
	lineas.append("; pieza a_salida_%d salida %d %d a=%s" % [n, mejor.x, mejor.y, destino])
	return true


## 24/11 (Pablo: «que la entrada sea acorde a desde donde haya entrado»): dónde aparece la jugadora al llegar por la salida `sal`: a dos
## casillas de ella hacia dentro (una de hueco, para no volver a pisarla nada más llegar). Hacia dentro = lo contrario del lado pedido o,
## sin lado, hacia donde estaba la llegada de antes (`vieja`, el centro de la sala). Si no hay sitio libre cerca, se queda `vieja`.
func _llegada_junto_a(sal: Vector2i, vieja: Vector2i, s: Dictionary, lado: String) -> Vector2i:
	var dentro: Vector2 = Vector2(vieja - sal)
	if LADO_VEC.has(lado):
		dentro = -Vector2(LADO_VEC[lado])
	elif absf(dentro.x) >= absf(dentro.y):
		dentro = Vector2(signf(dentro.x), 0.0)
	else:
		dentro = Vector2(0.0, signf(dentro.y))
	if dentro == Vector2.ZERO:
		return vieja
	var meta: Vector2 = Vector2(sal) + dentro * 2.0
	var mejor: Vector2i = vieja
	var mejor_d: float = INF
	for c in _celdas_sala(s):
		var m: int = absi(c.x - sal.x) + absi(c.y - sal.y)
		if m < 2 or m > 4 or (_ocupada.has(c) and c != vieja) or _tipo(c) != SUELO:
			continue
		var dd: float = Vector2(c).distance_squared_to(meta)
		if dd < mejor_d:
			mejor_d = dd
			mejor = c
	return mejor


const LADO_VEC: Dictionary = {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "o": Vector2i(-1, 0)}

## El lado pedido para la salida `k` en el bosque ("" en los demás algoritmos o sin lado).
func _lado_b(k: int) -> String:
	if String(p["algoritmo"]) != "bosque" or k >= _b_lados.size():
		return ""
	return String(_b_lados[k])


## El claro que el bosque reservó para la salida `k`, si sigue vivo y libre ({} si no).
func _sala_b(k: int) -> Dictionary:
	if k <= 0 or k >= _b_salas.size():
		return {}
	var s: Dictionary = salas[int(_b_salas[k])]
	if bool(s["viva"]) and (String(s["rol"]) == "" or String(s["rol"]) == "salida"):
		return s
	return {}


func _rect_txt(r: Rect2i) -> String:
	return "%d,%d..%d,%d" % [r.position.x, r.position.y, r.end.x - 1, r.end.y - 1]


# =====================================================================================================================
#  Campamentos goblin (22/11, Pablo: «sala campamento»)
# =====================================================================================================================

## LA SALA CAMPAMENTO. Una sala grande (al menos CAMP_LADO_MIN), sin papel y no pegada al inicio, se vuelve un campamento goblin con las mismas
## piezas que el de Bosque 02 (letras del plano que monta `presentacion/prueba_test2.gd`):
##   · EMPALIZADA `x` en el anillo de dentro de la sala, con una PUERTA GOBLIN `y` (arde: se quema para entrar) delante de cada entrada;
##   · dentro: la FOGATA `T` en el centro, una TORRE `o` (arde) en un rincón del fondo, TIENDAS `t` contra el fondo y un ESTANDARTE `V` junto a la entrada;
##   · su gente: guardias `W` / `A` según el tamaño y el parámetro `enemigos`, y un CHAMÁN si es grande;
##   · un VIGÍA que cuenta a todos y un COFRE ÉPICO que aparece al limpiarlo, y una ZONA con la luz de fuego y el botín de campamento.
## No se cierra con cerrojo (Pablo, 5/11: en zona abierta no hay cerrojo que encierre): la barrera es la puerta que arde. Si la empalizada deja el mapa
## partido o sin solución, se deshace y se prueba la siguiente sala. Las puertas goblin no cuentan como bloqueo: el fuego siempre está en el kit.
const CAMP_LADO_MIN: Vector2i = Vector2i(7, 6)    ## casillas de la sala (con la empalizada dentro quedan 5 × 4 de patio)
const CAMP_CASILLAS_POR_GUARDIA: float = 12.0     ## con `enemigos` = 1: un guardia por cada tantas casillas de patio (2 como poco, 5 como mucho)
const CAMP_PATIO_CHAMAN: int = 30                 ## casillas de patio a partir de las que hay chamán
const CAMP_DIST_MIN: float = 0.3                  ## fracción de la distancia máxima al inicio por debajo de la que no se pone (no a la entrada)

## 24/11: el campamento también se pide a mano en una sala, como un puzle más (pestaña «Puzles»). Va aparte de los de «Campamentos goblin».
const CAMPAMENTO: String = "campamento"
const CAMPAMENTO_TITULO: String = "Campamento goblin (sala de enemigos)"

## 24/11: ¿puede el generador repartir SOLA esta plantilla? Se resuelve con las runas elegidas y, si el mapa pide «solo aceptados», está aceptada en playtest.
func _vale_plantilla(e: Dictionary, runas_nodo: Variant = null) -> bool:
	# 27/11: las plantillas con `; bioma` (ruinas, cueva) solo se reparten solas en mapas de ese estilo; las `; solo_mano si` (muestrarios) nunca.
	# 3/12: un LUGAR único no se reparte solo nunca (y, al quedar fuera aquí, tampoco cambia el barajado de los repartos de los mapas que ya existen).
	# 3/12 (fase 3): con v2, también el filtro global de dificultad (`dificultad`, `solo_con_dificultad`; sin ellos pasan todas).
	# 11/12: `runas_nodo` (receta con `da`): las runas con que se llega a ESE nodo, en vez de las del mapa entero.
	return not Catalogo.es_lugar(e) and Catalogo.se_puede(e, runas() if runas_nodo == null else runas_nodo) and (not bool(p.get("solo_aceptados", false)) or Catalogo.aceptado(e)) and Catalogo.vale_en_estilo(e, String(p.get("estilo", ""))) \
		and (not _v2() or pasa_dificultad(e, p.get("dificultad", []), bool(p.get("solo_con_dificultad", false))))


## 24/11: las runas (sellos y glifos) que tiene la jugadora en este mapa: las del parámetro `runas` si las hay; si no, las del `kit`.
func runas() -> Array:
	return runas_de(p)


static func runas_de(par: Dictionary) -> Array:
	var txt: String = String(par.get("runas", "")).strip_edges()
	if txt != "":
		var r: Array = []
		for t in txt.split(",", false):
			if String(t).strip_edges() != "":
				r.append(String(t).strip_edges())
		return r
	var nombre_kit: String = String(par.get("kit", "pruebas"))
	var kit: Dictionary = Lanzador3D.PROGRESIONES.get(nombre_kit, {})
	# 28/11: sin la barrera ni la altura en los kits de demo (`Repertoire.DEMO_SIN_BARRERA_NI_ALTURA`): un puzle que las pida ya no se reparte con ese kit
	return (kit.get("sellos", []) as Array) + (Lanzador3D.glifos_del_kit(nombre_kit) if not kit.is_empty() else [])


# =====================================================================================================================
#  Salas del jefe (24/11, Pablo: «salas de jefe para los enemigos grandes: al menos el elemental en el bosque y el gólem en la cueva»)
# =====================================================================================================================

## LA SALA DEL JEFE. La sala grande más lejana del inicio (al menos JEFE_LADO_MIN, sin otro papel) se vuelve la arena de un enemigo grande:
##   · GÓLEM (cueva): el gólem en el centro y dos limos a los lados; la sala se CIERRA con cerrojo en sus bocas hasta vencerlos (en un mapa de
##     salas, sus puertas; en una cueva orgánica, las casillas de suelo de su borde, si son JEFE_BOCAS_MAX o menos).
##   · ELEMENTAL DEL BOSQUE (bosque): el elemental (letra G) en el centro del claro. Sin cerrojo (Pablo, 5/11: en zona abierta no hay cerrojo).
##   · En los dos, un VIGÍA y un COFRE LEGENDARIO que aparece al vencer al jefe.
## Se pide en la pestaña Mapa («Sala del jefe») o a mano en una sala, como un puzle más (pestaña «Puzles»).
const JEFES: Dictionary = {
	"jefe_golem": {"titulo": "Sala del jefe: gólem (cueva)", "cerrojo": true, "lado_min": Vector2i(6, 6)},
	# 10/12: el Gigantón (~4,25 u de alto) pide la arena de 10 casillas de PtJefeElemental (docs/ESCALA_MAPAS_Y_ARENAS_2026-12-07.md: 10–12).
	"jefe_elemental": {"titulo": "Sala del jefe: elemental del bosque", "cerrojo": false, "lado_min": Vector2i(10, 10)},
}
## Mínimo general (por defecto) de una sala de jefe; cada jefe de `JEFES` fija el suyo en `lado_min` (10/12).
const JEFE_LADO_MIN: Vector2i = Vector2i(6, 6)
const JEFE_BOCAS_MAX: int = 6
## 17/12 (Pablo, playtest de Terra Fina: «el fragmento de savia cuando derrotas al elemental tiene que aparecer en el botín, no el oro»): la savia va PRIMERO,
## porque la ceremonia del cofre presenta lo primero que da.
const JEFE_DA: String = "fragmento_savia:1+oro:150+pocion_grande:2"
## 17/12/2026 (Pablo, kit del Bosque 01: «empezar en la cueva con 2 huecos y el elemental da otro hueco más»): un nivel puede cambiar el botín del jefe con el
## parámetro `jefe_da` (la Cueva de Terra Fina prototipo añade el `engarce_glifo`). Sin él, JEFE_DA.
func jefe_da() -> String:
	var propio: String = String(p.get("jefe_da", "")).strip_edges()
	return propio if propio != "" else JEFE_DA


func _poner_jefes(vivas: Array, dmax: int, nv: String) -> void:
	var n: int = 0
	for s in vivas:
		if not s.has("jefe_mano"):
			continue
		s["rol"] = ""
		n += 1
		if not _jefe_en(s, String(s["jefe_mano"]), n, nv):
			avisos.append("La sala del jefe pedida en la sala %d no cabe (hace falta suelo libre en el centro y sitio para el cofre)." % int(s["id"]))
			puzles_puestos.erase(int(s["id"]))
			s["rol"] = "puzle"
			n -= 1


## La sala del jefe pedida en la pestaña Mapa («Sala del jefe»): se RESERVA pronto (justo después de los puzles puestos a mano, antes de repartir
## los automáticos, las barreras y el tesoro), la sala grande más lejana del inicio, para que nada se la quite. Se monta luego en `_poner_jefes`.
func _reservar_jefe(vivas: Array) -> void:
	var pedido: String = String(p.get("sala_jefe", "no"))
	if pedido == "no":
		return
	for s in vivas:
		if s.has("jefe_mano"):
			return                                       # ya hay una a mano
	var cid: String = pedido
	if pedido == "auto":
		cid = "jefe_elemental" if (String(p["algoritmo"]) == "bosque" or String(p["estilo"]) in ["bosque", "ruinas"]) else "jefe_golem"     # 25/11: las ruinas son bosque
	if not JEFES.has(cid):
		return
	var dist: PackedInt32Array = _distancias(inicio)
	var lado_min: Vector2i = (JEFES[cid] as Dictionary).get("lado_min", JEFE_LADO_MIN)     # 10/12: mínimo propio de cada jefe
	var orden: Array = vivas.filter(func(s: Dictionary) -> bool:
		var r: Rect2i = s["rect"]
		return String(s["rol"]) == "" and not s.has("activador") and r.size.x >= lado_min.x and r.size.y >= lado_min.y and not _reservada(int(s["id"])))
	var lejos: Callable = func(s: Dictionary) -> int:
		var c: Vector2i = _centro_libre(s)
		return dist[c.y * w + c.x] if c.x >= 0 else -1
	orden = orden.filter(func(s: Dictionary) -> bool: return int(lejos.call(s)) >= 0)
	orden.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da: int = lejos.call(a)
		var db: int = lejos.call(b)
		return da > db or (da == db and (a["rect"] as Rect2i).get_area() > (b["rect"] as Rect2i).get_area()))
	if orden.is_empty():
		avisos.append("No cabe la sala del jefe: hace falta una sala de %d × %d o más, sin otro papel." % [lado_min.x, lado_min.y])
		return
	var s0: Dictionary = orden[0]
	s0["rol"] = "puzle"
	s0["jefe_mano"] = cid
	puzles_puestos[int(s0["id"])] = cid


## Monta el jefe `cid` número `n` en la sala `s`. false (sin tocar nada) si no hay sitio.
func _jefe_en(s: Dictionary, cid: String, n: int, nv: String) -> bool:
	var r: Rect2i = s["rect"]
	var libres: Array = _celdas_sala(s).filter(func(c: Vector2i) -> bool: return _tipo(c) == SUELO and not _ocupada.has(c) and not letras.has(c))
	if libres.size() < 12:
		return false
	var centro: Vector2 = Vector2(r.position) + Vector2(r.size) * 0.5 - Vector2(0.5, 0.5)
	libres.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_squared_to(centro) < Vector2(b).distance_squared_to(centro))
	var cj: Vector2i = libres[0]
	var pre: String = "jefe%d" % n
	var flag: String = "%s.%s.limpio" % [nv, pre]
	var guardado: Array = [letras.duplicate(), _ocupada.duplicate(), _bloqueos.duplicate(), objetos.duplicate(true), lineas.duplicate()]
	# El cofre legendario, que aparece al vencer (bloquea su casilla: lejos del centro).
	_ocupar(cj)
	var cc: Vector2i = _sitio_bloqueo(s, true)
	if cc.x < 0:
		letras = guardado[0]
		_ocupada = guardado[1]
		_bloqueos = guardado[2]
		objetos = guardado[3]
		lineas = guardado[4]
		return false
	_ocupar(cc, true)
	_objeto(cc, "cofre_legendario", pre + "_cofre")
	lineas.append("; pieza %s_cofre cofre %d %d modelo=legendario aparece_si=flag.%s abierto=%s.%s.cofre da=%s" % [pre, cc.x, cc.y, flag, nv, pre, jefe_da()])
	# El jefe (y su escolta).
	if cid == "jefe_elemental":
		letras[cj] = "G"
		if not _letras_extra.contains("G"):
			_letras_extra += "G"
		_objeto(cj, "elemental", pre)
	else:
		lineas.append("; pieza %s_golem golem %d %d" % [pre, cj.x, cj.y])
		_objeto(cj, "golem", pre)
		var k: int = 0
		for d in [Vector2i(-2, 1), Vector2i(2, 1), Vector2i(-2, -1), Vector2i(2, -1), Vector2i(0, 2)]:
			if k >= 2:
				break
			var cl: Vector2i = cj + d
			if r.has_point(cl) and _libre(cl) and not letras.has(cl):
				k += 1
				_ocupar(cl)
				_objeto(cl, "limo", "%s_limo_%d" % [pre, k])
				lineas.append("; pieza %s_limo_%d limo %d %d" % [pre, k, cl.x, cl.y])
	var cv: Vector2i = r.position
	if _tipo(cv) == MURO:
		cv = libres[libres.size() - 1]
	lineas.append("; pieza %s_vigia vigia %d %d de=%s flag=%s" % [pre, cv.x, cv.y, _rect_txt(r), flag])
	# El cerrojo (solo el gólem): las puertas de la sala o, sin puertas (cueva), las casillas de suelo pegadas a su borde por fuera.
	if bool(JEFES[cid]["cerrojo"]):
		var bocas: Array = []
		for pu in _puertas_de(int(s["id"])):
			if String(pu["tipo"]) == "paso":
				bocas.append(pu["c"])
		if bocas.is_empty():
			for y in range(r.position.y - 1, r.end.y + 1):
				for x in range(r.position.x - 1, r.end.x + 1):
					var c: Vector2i = Vector2i(x, y)
					if r.has_point(c) or not _dentro(c) or _tipo(c) != SUELO:
						continue
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if r.has_point(c + d) and _tipo(c + d) == SUELO:
							bocas.append(c)
							break
		if bocas.is_empty() or bocas.size() > JEFE_BOCAS_MAX:
			avisos.append("La sala del jefe (sala %d) no se cierra: tiene %d casillas de boca (como mucho %d). Se pelea igual, sin cerrojo." % [int(s["id"]), bocas.size(), JEFE_BOCAS_MAX])
		else:
			var txt: PackedStringArray = PackedStringArray()
			for b in bocas:
				txt.append("%d,%d" % [int(b.x), int(b.y)])
				_ocupar(b)
				_objeto(b, "cerrojo", pre + "_cerrojo")
			for pu in _puertas_de(int(s["id"])):
				if bocas.has(pu["c"]):
					pu["tipo"] = "cerrojo"
			lineas.append("; pieza %s_cerrojo cerrojo %d %d celdas=%s sala=%s hasta=%s" % [pre, bocas[0].x, bocas[0].y, "+".join(txt), _rect_txt(r), flag])
			lineas.append("; puzle %s_abre cuando=%s_vigia.todos_derrotados hace=%s_cerrojo.abrir" % [pre, pre, pre])
	s["rol"] = "jefe"
	s["vigia"] = true
	puzles_puestos[int(s["id"])] = cid
	return true


func _poner_campamentos(vivas: Array, dmax: int, nv: String) -> void:
	# Primero los pedidos a mano: en su sala, aunque sea más pequeña o esté cerca del inicio (lo dice si no cabe).
	var hechos: int = 0
	for s in vivas:
		if not bool(s.get("camp_mano", false)):
			continue
		var r0: Rect2i = s["rect"]
		s["rol"] = ""
		_dado_sala("campamentos", int(s["id"]))
		if r0.size.x < CAMP_LADO_MIN.x or r0.size.y < CAMP_LADO_MIN.y or not _campamento_en(s, hechos + 1, nv):
			avisos.append("El campamento pedido en la sala %d no cabe (hace falta una sala de %d × %d o más que no parta el mapa)." % [int(s["id"]), CAMP_LADO_MIN.x, CAMP_LADO_MIN.y])
			puzles_puestos.erase(int(s["id"]))
			s["rol"] = "puzle"
			continue
		hechos += 1
		s["camp_n"] = hechos
	var quiero: int = clampi(int(p.get("campamentos", 0)), 0, 4)
	if quiero <= 0:
		return
	quiero += hechos
	var orden: Array = vivas.filter(func(s: Dictionary) -> bool:
		var r: Rect2i = s["rect"]
		# 24/11: ni en una sala con el activador de una barrera (sus braseros o su placa le quitaban sitio al cofre del campamento).
		return String(s["rol"]) == "" and not s.has("activador") and r.size.x >= CAMP_LADO_MIN.x and r.size.y >= CAMP_LADO_MIN.y and float(s["dist"]) >= CAMP_DIST_MIN * dmax and not _reservada(int(s["id"])))
	orden.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var aa: int = (a["rect"] as Rect2i).get_area()
		var ab: int = (b["rect"] as Rect2i).get_area()
		return aa > ab or (aa == ab and int(a["id"]) < int(b["id"])))
	var a_mano: int = hechos
	for s in orden:
		if hechos >= quiero:
			break
		_dado_sala("campamentos", int(s["id"]))
		if _campamento_en(s, hechos + 1, nv):
			hechos += 1
			s["camp_n"] = hechos
	if hechos < quiero:
		avisos.append("Solo caben %d campamentos de los %d pedidos (hacen falta salas de %d × %d o más, lejos del inicio y sin otro papel)." % [hechos - a_mano, quiero - a_mano, CAMP_LADO_MIN.x, CAMP_LADO_MIN.y])


## Campamento en espacio abierto: [rectángulo de la empalizada, casilla de la puerta goblin], o [] si no cabe. El rectángulo, de CAMP_LADO_MIN,
## dentro de la sala, todo de suelo libre; de los que caben, el más centrado. La puerta, en el centro del lado más cercano al inicio
## y con suelo libre delante (fuera de la cerca).
func _campamento_abierto(s: Dictionary) -> Array:
	var sr: Rect2i = s["rect"]
	var centro: Vector2 = Vector2(sr.position) + Vector2(sr.size) * 0.5
	var mejor: Rect2i = Rect2i()
	var mejor_d: float = INF
	for y in range(sr.position.y, sr.end.y - CAMP_LADO_MIN.y + 1):
		for x in range(sr.position.x, sr.end.x - CAMP_LADO_MIN.x + 1):
			var rr: Rect2i = Rect2i(x, y, CAMP_LADO_MIN.x, CAMP_LADO_MIN.y)
			var bien: bool = true
			for yy in range(rr.position.y, rr.end.y):
				for xx in range(rr.position.x, rr.end.x):
					var q: Vector2i = Vector2i(xx, yy)
					if _tipo(q) != SUELO or _ocupada.has(q):
						bien = false
						break
				if not bien:
					break
			var d: float = (Vector2(rr.position) + Vector2(rr.size) * 0.5).distance_squared_to(centro)
			if bien and d < mejor_d:
				mejor_d = d
				mejor = rr
	if mejor_d == INF:
		return []
	# La puerta: el centro de cada lado; se queda la que tiene suelo libre delante y está más cerca del inicio.
	var lados: Array = [
		[Vector2i(mejor.position.x + mejor.size.x / 2, mejor.position.y), Vector2i(0, -1)],
		[Vector2i(mejor.position.x + mejor.size.x / 2, mejor.end.y - 1), Vector2i(0, 1)],
		[Vector2i(mejor.position.x, mejor.position.y + mejor.size.y / 2), Vector2i(-1, 0)],
		[Vector2i(mejor.end.x - 1, mejor.position.y + mejor.size.y / 2), Vector2i(1, 0)]]
	var puerta: Vector2i = Vector2i(-1, -1)
	var pd: float = INF
	for l in lados:
		var fuera: Vector2i = (l[0] as Vector2i) + (l[1] as Vector2i)
		if _tipo(fuera) != SUELO or _ocupada.has(fuera):
			continue
		var dd: float = Vector2(l[0]).distance_squared_to(Vector2(inicio))
		if dd < pd:
			pd = dd
			puerta = l[0]
	if puerta.x < 0:
		return []
	return [mejor, puerta]


## Monta el campamento `n` en la sala `s`. Devuelve false (y lo deja todo como estaba) si no cabe sin partir el mapa.
func _campamento_en(s: Dictionary, n: int, nv: String) -> bool:
	var r: Rect2i = s["rect"]
	var guardado: Array = [letras.duplicate(), _ocupada.duplicate(), _bloqueos.duplicate(), objetos.duplicate(true), lineas.duplicate(), g.duplicate()]
	var anillo: Dictionary = {}
	var puertas_g: Dictionary = {}
	# 24/11 · ESPACIO ABIERTO (bosque, cueva: sin puertas de sala). La empalizada va en un rectángulo de CAMP_LADO_MIN todo de suelo libre
	# dentro del claro, con UNA puerta goblin en el lado que mira hacia el inicio. Antes no se ponía nunca en estos mapas.
	if _puertas_de(int(s["id"])).is_empty():
		var abierto: Array = _campamento_abierto(s)
		if abierto.is_empty():
			return false
		r = abierto[0]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if x == r.position.x or x == r.end.x - 1 or y == r.position.y or y == r.end.y - 1:
					anillo[Vector2i(x, y)] = true
		puertas_g[abierto[1]] = true
	else:
		for c in _celdas_sala(s):
			if c.x == r.position.x or c.x == r.end.x - 1 or c.y == r.position.y or c.y == r.end.y - 1:
				anillo[c] = true
	# Las puertas goblin: delante de cada entrada (la casilla del anillo pegada a la puerta, o la puerta misma si cae en el anillo).
	for pu in _puertas_de(int(s["id"])):
		var dc: Vector2i = pu["c"]
		var cg: Vector2i = Vector2i(-1, -1)
		if anillo.has(dc):
			cg = dc
		else:
			for d in DIRS:
				if anillo.has(dc + d):
					cg = dc + d
					break
		if cg.x >= 0 and not _ocupada.has(cg):
			puertas_g[cg] = true
	if puertas_g.is_empty():
		return false
	# Empalizada: el resto del anillo que esté libre (lo ya puesto, como un activador o una pieza de puzle, se queda: hueco en la cerca).
	# Para el generador es PARED (MURO con la letra `x` encima): así ni parte el mapa sin que se note ni impide poner tiendas o la torre pegadas a ella
	# (lo que bloquea como un cofre necesita una casilla libre al lado; una pared, no).
	for c in anillo:
		if puertas_g.has(c) or _ocupada.has(c) or _tipo(c) != SUELO:
			continue
		letras[c] = "x"
		_poner(c, MURO)
	for c in puertas_g:
		letras[c] = "y"
		_ocupar(c)
		_objeto(c, "puerta_goblin", "camp%d_puerta" % n)
	if (_componentes(true, _bloqueos)[1] as Array).size() > 1 or not _resoluble():
		_deshacer_campamento(guardado)
		return false
	var patio: Rect2i = r.grow(-1)
	var centro: Vector2 = Vector2(patio.position) + Vector2(patio.size - Vector2i.ONE) * 0.5
	# Fogata en el centro (la casilla bloqueable más cercana).
	var por_centro: Array = _celdas_sala(s).filter(func(c: Vector2i) -> bool: return patio.has_point(c))
	por_centro.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_squared_to(centro) < Vector2(b).distance_squared_to(centro))
	for c in por_centro:
		if _puede_bloquear(c):
			letras[c] = "T"
			_ocupar(c, true)
			_objeto(c, "brasero", "camp%d_fogata" % n)
			break
	# Torre en un rincón del fondo (los de arriba primero: la cámara mira al norte y se ve entera).
	for c in [patio.position, Vector2i(patio.end.x - 1, patio.position.y), Vector2i(patio.position.x, patio.end.y - 1), patio.end - Vector2i.ONE]:
		if _puede_bloquear(c):
			letras[c] = "o"
			_ocupar(c, true)
			_objeto(c, "torre_goblin", "camp%d_torre" % n)
			break
	# Tiendas contra el fondo del patio, una sí y otra no.
	var quiero_t: int = clampi(patio.size.x / 3, 1, 3)
	for x in range(patio.position.x + 1, patio.end.x - 1, 2):
		if quiero_t <= 0:
			break
		var c: Vector2i = Vector2i(x, patio.position.y)
		if _puede_bloquear(c):
			letras[c] = "t"
			_ocupar(c, true)
			_objeto(c, "tienda_goblin", "camp%d_tienda" % n)
			quiero_t -= 1
	# Estandarte junto a la primera entrada, por dentro y a un lado (sin tapar el paso).
	var cg0: Vector2i = puertas_g.keys()[0]
	var dentro: Vector2i = cg0
	for d in DIRS:
		if patio.has_point(cg0 + d):
			dentro = cg0 + d
			break
	if dentro != cg0:
		var lado: Vector2i = Vector2i(dentro.y - cg0.y, dentro.x - cg0.x)       # perpendicular a la entrada
		for c in [dentro + lado, dentro - lado]:
			if patio.has_point(c) and _puede_bloquear(c):
				letras[c] = "V"
				_ocupar(c, true)
				_objeto(c, "estandarte_goblin", "camp%d_estandarte" % n)
				break
	# Su gente: guardias (y chamán si es grande), lejos de las puertas goblin para que no se peguen a la cerca.
	var fuerza: float = clampf(float(p["enemigos"]), 0.0, 4.0)
	var libres: Array = _celdas_sala(s).filter(func(c: Vector2i) -> bool:
		if not patio.has_point(c) or _ocupada.has(c):
			return false
		for cg in puertas_g:
			if absi((cg as Vector2i).x - c.x) + absi((cg as Vector2i).y - c.y) <= 1:
				return false
		return true)
	_barajar(libres)
	var n_g: int = 0
	if fuerza > 0.0:
		n_g = clampi(int(round(libres.size() / CAMP_CASILLAS_POR_GUARDIA * fuerza)), 2, 5)
	var k: int = 0
	while k < mini(n_g, libres.size()):
		var c: Vector2i = libres[k]
		var arquero: bool = _pct(float(p["arqueros"]))
		letras[c] = "A" if arquero else "W"
		if arquero:
			p["_arqueros"] = true
		_ocupar(c)
		_objeto(c, "arquero" if arquero else "guerrero")
		k += 1
	s["enemigos"] = n_g
	if fuerza > 0.0 and patio.get_area() >= CAMP_PATIO_CHAMAN and k < libres.size():
		var cc: Vector2i = libres[k]
		_ocupar(cc)
		_objeto(cc, "chaman", "camp%d_chaman" % n)
		lineas.append("; pieza camp%d_chaman chaman %d %d" % [n, cc.x, cc.y])
		s["enemigos"] = int(s["enemigos"]) + 1
	# Vigía y cofre épico que aparece al limpiarlo; zona con la luz de fuego y el botín de campamento.
	var flag: String = "%s.campamento_%d.limpio" % [nv, n]
	var cv: Vector2i = patio.position
	lineas.append("; pieza camp%d_vigia vigia %d %d de=%s flag=%s" % [n, cv.x, cv.y, _rect_txt(r), flag])
	s["vigia"] = true
	# El tintero no sale de un campamento: es de cofres de secreto y de puzle (la savia es la de combate). Pablo, 24/11.
	var premios: Array = (COFRES["epico"]["premios"] as Dictionary).keys().filter(func(k) -> bool: return not String(k).contains("tintero"))
	if bool(p.get("cofres_variados", false)) and Repertoire.KITS_DE_DEMO.has(String(p.get("kit", ""))):
		premios = premios.filter(func(k) -> bool: return not EPICO_FUERA_DE_DEMO.has(String(k).get_slice(":", 0)))      # 30/11: sin la capa de escarcha en la demo (no hay hielo)
	var premio: String = String(premios[_azar(0, premios.size() - 1)])
	var cc2: Vector2i = _sitio_bloqueo({"rect": patio}, true)       # dentro de la cerca (en un claro, la sala es más grande que el campamento)
	if cc2.x >= 0:
		_ocupar(cc2, true)
		_objeto(cc2, "cofre_epico", "camp%d_cofre" % n)
		lineas.append("; pieza camp%d_cofre cofre %d %d modelo=epico aparece_si=flag.%s abierto=%s.campamento_%d.cofre da=%s" % [n, cc2.x, cc2.y, flag, nv, n, premio])
	else:
		avisos.append("El campamento %d no tiene sitio para su cofre." % n)
	lineas.append("; zona %s fuego mezcla=1 id=campamento_%d titulo=El_campamento_goblin botin=campamento" % [_rect_txt(r), n])
	for l in ["x", "y", "o", "t", "V"]:
		if not _letras_extra.contains(l):
			_letras_extra += l
	s["rol"] = "campamento"
	return true


func _deshacer_campamento(guardado: Array) -> void:
	letras = guardado[0]
	_ocupada = guardado[1]
	_bloqueos = guardado[2]
	objetos = guardado[3]
	lineas = guardado[4]
	g = guardado[5]


## ORDEN DE LAS ETAPAS Y QUÉ DEPENDE DE QUÉ (2/12, para el dado por etapa con `v` >= 2; con v1 el orden es el mismo salvo las charcas, que van en 5, y un solo dado en fila):
##   1  inicio y salidas ........ sin dado (reglas fijas sobre el plano)
##   2  distancias al inicio .... v2: medidas sobre el plano, ANTES de los puzles (v1: después, con sus paredes)
##   1b puzles del catálogo ..... dado «puzles»/«combate»; la plantilla, por sala (`_repartir_v2`). Cambian el suelo y el `rect` de su sala.
##   3-4 tesoro, llave .......... sin dado; dependen de los papeles (las salas de puzle no valen) y de las distancias.
##   4c barreras ................ dado «barreras». DEPENDEN de los puzles: los activadores son plantillas en salas sin papel y el corte se mide con sus paredes.
##   4d campamentos, 4e jefe .... dado «campamentos» por sala / «jefes». Dependen de los papeles y de las distancias.
##   6  cofre del tesoro ........ dado «cofres» (hoy sin azar: el premio variado lleva su propio dado).
##   7  enemigos ................ dado «enemigos» POR SALA. Cuántos: por el suelo libre de la sala y su distancia (por eso, en v2, antes que las charcas).
##   8  vigías y cerrojos ....... dado «cerrojos» POR SALA. Una puerta compartida solo lleva un cerrojo: la sala de id menor decide antes que su vecina.
##   5  charcas (v2: aquí) ...... dado «charcas» POR SALA. Evitan lo ya colocado (enemigos incluidos): cambian si cambian los enemigos, no al revés.
##   9  braseros, jarrones ...... dados «braseros» y «jarrones» POR SALA. `_puede_bloquear` mira el mapa entero: muy de vez en cuando lo de una sala veta un rincón de otra.
##   después: movidos, añadidos, apariciones, reglas de barreras, recolectables y fuentes (con su propio dado de la semilla), terreno y rótulos.
func _poblar() -> void:
	var vivas: Array = _vivas()
	if vivas.is_empty():
		# Sin salas (un mapa retocado hasta dejarlo sin ninguna): todo lo que se pisa hace de sala única.
		var caja: Rect2i = Rect2i()
		var hay: bool = false
		for i in range(w * h):
			if g[i] == SUELO:
				var c: Vector2i = Vector2i(i % w, i / w)
				caja = caja.expand(c) if hay else Rect2i(c, Vector2i.ONE)
				hay = true
		if not hay:
			avisos.append("El mapa no tiene suelo.")
			return
		caja.size += Vector2i.ONE
		_nueva_sala(caja)
		vivas = _vivas()
	var nv: String = String(p["nombre"]).to_lower()
	_nv = nv
	var cueva: bool = String(p["estilo"]) == "cueva"
	# 1 · Inicio: la sala más al sur (la cámara mira al norte: se entra desde abajo). En «pagina», la raíz.
	var s_ini: Dictionary = vivas[0]
	var bosque: bool = String(p["algoritmo"]) == "bosque"
	if _receta_activa():
		s_ini = salas[int(_rec["inicio"])]               # 3/12: con receta, la sala del nodo `inicio`
	elif bosque and not _b_salas.is_empty() and bool(salas[int(_b_salas[0])]["viva"]):
		s_ini = salas[int(_b_salas[0])]                 # el bosque ya eligió el claro del inicio (pegado a su lado, si lo pidió)
	elif String(p["algoritmo"]) != "pagina" or not bool(salas[0]["viva"]):
		for s in vivas:
			if (s["rect"] as Rect2i).end.y > (s_ini["rect"] as Rect2i).end.y and String(s["rol"]) != "grande":       # 27/11: una sala grande tallada aparte nunca es la del inicio
				s_ini = s
	else:
		s_ini = salas[0]
	s_ini["rol"] = "inicio"
	inicio = _centro_libre(s_ini)
	letras[inicio] = "S"
	_ocupar(inicio)
	_objeto(inicio, "inicio")
	var i_linea_inicio: int = lineas.size()
	lineas.append("; pieza inicio entrada %d %d" % [inicio.x, inicio.y])
	# Salidas: varias, separadas por comas. La primera va en la sala de inicio; las demás, cada una en una sala lejana (más abajo).
	# 18/11: `Nivel:entrada=llegada` da NOMBRE a la llegada que acompaña a esa salida (por donde se entra a este nivel viniendo de aquel).
	# Hace falta para sustituir un nivel al que ya viajan otros: las cuevas salen a `Bosque_02:boca_cueva`, así que el Bosque 02 nuevo
	# necesita una llegada que se llame `boca_cueva`. Sin `=`, las de siempre: `inicio` la primera y `entrada_2`, `entrada_3`… las demás.
	var destinos: PackedStringArray = PackedStringArray()
	var llegadas: PackedStringArray = PackedStringArray()
	for d in String(p["salida_a"]).replace(";", ",").replace(" ", ",").split(",", false):
		var trozos_d: PackedStringArray = d.split("=", true, 1)
		destinos.append(trozos_d[0])
		llegadas.append(trozos_d[1] if trozos_d.size() > 1 else "")
	if _receta_activa():
		# 3/12: con receta, las salidas son los nodos `salida` (`_salidas_receta`, en 4b); `a` en el nodo `inicio` = la salida de vuelta en la sala del inicio.
		destinos = PackedStringArray()
		llegadas = PackedStringArray()
		var nd_ini: Dictionary = _rec["nodos"][int(_rec["inicio"])]
		if String(nd_ini["a"]) != "":
			destinos.append(String(nd_ini["a"]))
			llegadas.append(String(nd_ini["llegada"]))
	# 12/12: un LUGAR único pedido a mano para la sala de inicio (la boca de los túneles) se estampa ya: él dice dónde se llega y dónde va la salida de vuelta.
	var lugar_ini: bool = _poner_lugar_de_inicio(s_ini, nv)
	if lugar_ini and destinos.size() > 0:
		var sal_ini: Vector2i = s_ini.get("lugar_salida", Vector2i(-1, -1))
		if sal_ini.x >= 0:
			_poner_salida_en(sal_ini, destinos[0], 1, String(s_ini.get("lugar_salida_extra", "")))
		elif not _poner_salida_lado(s_ini, destinos[0], 1, inicio, _lado_b(0)):
			avisos.append("El lugar de la sala de inicio no dice dónde va la salida a %s (`; salida_en x y` en su plantilla) y no queda sitio libre para ponerla." % destinos[0])
	elif destinos.size() > 0:
		if _poner_salida_lado(s_ini, destinos[0], 1, inicio, _lado_b(0)):
			# 24/11 (Pablo: «que la entrada sea acorde a desde donde haya entrado»): el inicio es por donde se entra viniendo del primer
			# destino, así que se arrima a su salida (a dos casillas, hacia dentro), en vez de quedarse en el centro de la sala.
			var nuevo: Vector2i = _llegada_junto_a(objetos.back()["c"], inicio, s_ini, _lado_b(0))
			if nuevo != inicio:
				letras.erase(inicio)
				_ocupada.erase(inicio)
				inicio = nuevo
				letras[inicio] = "S"
				_ocupar(inicio)
				for o in objetos:
					if String(o["tipo"]) == "inicio":
						o["c"] = inicio
				lineas[i_linea_inicio] = "; pieza inicio entrada %d %d" % [inicio.x, inicio.y]
		else:
			avisos.append("No cabe la salida en la sala de inicio (demasiado pequeña).")
	if llegadas.size() > 0 and llegadas[0] != "" and llegadas[0] != "inicio":
		lineas.append("; pieza %s entrada %d %d" % [llegadas[0], inicio.x, inicio.y])       # la sala de inicio, también con ese nombre
	# El bosque reserva ya los claros de sus salidas (si no, el tesoro o la llave podrían quedarse con uno).
	if bosque:
		for k in range(1, destinos.size()):
			var sb: Dictionary = _sala_b(k)
			if not sb.is_empty() and String(sb["rol"]) == "":
				sb["rol"] = "salida"
	# 2/12 (v2): las distancias, ANTES de estampar los puzles (sobre el plano): otra plantilla en una sala no cambia cuántos goblins lleva el resto.
	var dist: PackedInt32Array = PackedInt32Array()
	var dmax: int = 1
	if _v2():
		dist = _distancias(inicio)
		dmax = _medir_distancias(vivas, dist)
	# 1b · Puzles del catalogo: antes de repartir papeles, porque cambian el suelo de su sala.
	_dado("puzles")
	_colocar_catalogo(vivas, nv)
	_puertas_sin_tiro()                                 # 28/11: con `muros_interiores`, las puertas de los tabiques fuera de la línea de tiro de las piezas (no hace nada sin esa opción)
	_poner_cabana(vivas)                               # 26/11: la cabaña del guardabosques (bosque): reserva su claro antes de repartir enemigos y jarrones
	# 2 · Distancia de cada sala al inicio.
	if not _v2():
		dist = _distancias(inicio)
		dmax = _medir_distancias(vivas, dist)
	# 3 · Sala del tesoro: la más lejana; mejor una con una sola puerta, que se cierra con llave.
	var s_tes: Dictionary = {}
	var puerta_llave: Dictionary = {}
	if _receta_activa():
		# 3/12: con receta, el tesoro es el nodo `tesoro` y la puerta con llave la de la unión `cierre: llave` (su cofre, en el nodo `abre`: paso 4).
		for nd in _rec["nodos"]:
			if String(nd["tipo"]) == "tesoro" and s_tes.is_empty():
				s_tes = _sala_por_id(int(nd["i"]))
		var u_llave: Dictionary = _rec_union_de("llave")
		if not u_llave.is_empty():
			puerta_llave = _puerta_de_union(int(u_llave["k"]))
			if puerta_llave.is_empty():
				errores.append("La unión con llave «%s»–«%s» no tiene puerta en el plano." % [String(u_llave["de"]), String(u_llave["a"])])
	elif bool(p["tesoro"]) and vivas.size() >= 2:
		var orden: Array = vivas.filter(func(s: Dictionary) -> bool: return String(s["rol"]) == "")
		orden.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["dist"]) > int(b["dist"]) or (int(a["dist"]) == int(b["dist"]) and int(a["id"]) < int(b["id"])))
		for s in orden:
			if _puertas_de(int(s["id"])).size() == 1:
				s_tes = s
				break
		if s_tes.is_empty() and bool(p["llave"]):
			# Ninguna sala de una sola puerta: se intenta tapiar las puertas de más de la más lejana (si el resto sigue unido).
			for s in orden.slice(0, 4):
				var ps: Array = _puertas_de(int(s["id"]))
				if ps.size() < 2:
					continue
				ps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return dist[int(a["c"].y) * w + int(a["c"].x)] < dist[int(b["c"].y) * w + int(b["c"].x)])
				var copia: PackedByteArray = g.duplicate()
				for k in range(1, ps.size()):
					g[int(ps[k]["c"].y) * w + int(ps[k]["c"].x)] = MURO
				# 23/11: también contando lo que bloquea (los braseros de una plantilla del catálogo): tapiar una puerta no puede dejar encerrada una sala
				# cuya otra salida tapa un brasero (semilla 707 con 4 puzles: braseros_premio quedaba aislada).
				if (_componentes()[1] as Array).size() <= 1 and (_componentes(true, _bloqueos)[1] as Array).size() <= 1:
					for k in range(1, ps.size()):
						puertas.erase(ps[k])
					s_tes = s
					break
				g = copia
		if s_tes.is_empty() and not orden.is_empty():
			s_tes = orden[0]
		if not s_tes.is_empty():
			s_tes["rol"] = "tesoro"
			var pt: Array = _puertas_de(int(s_tes["id"]))
			if bool(p["llave"]) and pt.size() == 1 and vivas.size() >= 3:
				puerta_llave = pt[0]
	# 4 · La llave: en la sala más lejana a la que se llega SIN cruzar la puerta del tesoro.
	var s_llave: Dictionary = {}
	var sitio_llave: Vector2i = Vector2i(-1, -1)
	if not puerta_llave.is_empty():
		var sin: PackedInt32Array = _distancias(inicio, {puerta_llave["c"]: true})
		var md: int = -1
		for s in vivas:
			if String(s["rol"]) != "":
				continue
			var c: Vector2i = _centro_libre(s)
			if c.x >= 0 and sin[c.y * w + c.x] > md:
				md = sin[c.y * w + c.x]
				s_llave = s
		if _receta_activa():
			s_llave = _sala_por_id(int(_rec_union_de("llave")["i_abre"]))        # 3/12: con receta, el nodo `abre` de la unión con llave
		# El cofre de la llave se reserva YA: si no cabe, no hay puerta con llave (una puerta sin llave dejaría el tesoro sin salida).
		if not s_llave.is_empty():
			sitio_llave = _sitio_bloqueo(s_llave, true)
			if sitio_llave.x < 0:
				s_llave = {}
		if s_llave.is_empty():
			if _receta_activa():
				errores.append("No cabe el cofre de la llave en el nodo «%s» (hace falta una casilla libre que no corte el paso)." % String(_rec_union_de("llave")["abre"]))
			puerta_llave = {}
		else:
			_ocupar(sitio_llave, true)
			s_llave["rol"] = "llave"
			puerta_llave["tipo"] = "llave"
			_llave_barrera = {"celdas": [puerta_llave["c"]], "act_celdas": [sitio_llave]}
			var pc: Vector2i = puerta_llave["c"]
			_ocupar(pc)
			_objeto(pc, "puerta_llave", "puerta_tesoro")
			lineas.append("; pieza puerta_tesoro puerta %d %d modelo=llave llave=%s.tesoro.llave gasta=no abierto=%s.tesoro.puerta" % [pc.x, pc.y, nv, nv])
	# 4b · Las demás salidas: cada una en la sala sin papel más alejada de las salidas ya puestas, con su propia entrada (`entrada_<n>`)
	# para que el otro nivel pueda traer a la jugadora justo ahí.
	var con_salida: Array = [s_ini]
	for k in range(1, destinos.size()):
		var sala_k: Dictionary = _sala_b(k) if bosque else {}
		var lejania: float = INF if not sala_k.is_empty() else -1.0          # con claro reservado no se busca otro
		for s in vivas:
			if String(s["rol"]) != "" or lejania == INF:
				continue
			var dm: float = INF
			for u in con_salida:
				dm = minf(dm, Vector2((s["rect"] as Rect2i).get_center()).distance_to(Vector2((u["rect"] as Rect2i).get_center())))
			if dm > lejania:
				lejania = dm
				sala_k = s
		var puesta: bool = false
		if not sala_k.is_empty() and (sala_k.get("lugar_salida", Vector2i(-1, -1)) as Vector2i).x >= 0:
			# 12/12: el claro de esta salida lleva un LUGAR único (el portón de leño) que dice dónde va la salida y por dónde se llega.
			var sal_k: Vector2i = sala_k["lugar_salida"]
			var lleg_k: Vector2i = sala_k.get("lugar_llegada", Vector2i(-1, -1))
			_poner_salida_en(sal_k, destinos[k], k + 1, String(sala_k.get("lugar_salida_extra", "")))
			if lleg_k.x < 0:
				lleg_k = _llegada_junto_a(sal_k, sal_k, sala_k, _lado_b(k))
			_ocupar(lleg_k)
			var id_lleg_k: String = llegadas[k] if llegadas[k] != "" else "entrada_%d" % (k + 1)
			_objeto(lleg_k, "entrada", id_lleg_k)
			lineas.append("; pieza %s entrada %d %d" % [id_lleg_k, lleg_k.x, lleg_k.y])
			con_salida.append(sala_k)
			puesta = true
		elif not sala_k.is_empty():
			var llegada: Vector2i = _centro_libre(sala_k)
			if llegada.x >= 0:
				_ocupar(llegada)
				if _poner_salida_lado(sala_k, destinos[k], k + 1, llegada, _lado_b(k)):
					sala_k["rol"] = "salida"
					con_salida.append(sala_k)
					# 24/11: la llegada, junto a su salida (por ahí se entra viniendo de ese nivel), no en el centro de la sala.
					var junto: Vector2i = _llegada_junto_a(objetos.back()["c"], llegada, sala_k, _lado_b(k))
					if junto != llegada:
						_ocupada.erase(llegada)
						llegada = junto
						_ocupar(llegada)
					var id_llegada: String = llegadas[k] if llegadas[k] != "" else "entrada_%d" % (k + 1)
					_objeto(llegada, "entrada", id_llegada)
					lineas.append("; pieza %s entrada %d %d" % [id_llegada, llegada.x, llegada.y])
					puesta = true
				else:
					_ocupada.erase(llegada)
		if not puesta:
			avisos.append("No queda sala libre para la salida a %s: añade salas o quita salidas." % destinos[k])
	if _receta_activa():
		_salidas_receta(destinos.size())                # 3/12: las salidas de los nodos `salida`
	# 4c · Barreras: pasos obligados que se cierran con una puerta o un puente y se abren con un activador puesto ANTES de la barrera.
	_dado("barreras")
	var quiero_barreras: int = clampi(int(p["barreras"]), 0, 8)
	if _receta_activa():
		quiero_barreras = 0                             # 3/12: con receta, solo las barreras y los precipicios de sus uniones
		_barreras_receta()
	if quiero_barreras > 0:
		# 24/11: el PRECIPICIO es una barrera más (`b_precipicio`) que no necesita activador: la abre el puente de tierra de la jugadora.
		if not bool(p["b_braseros"]) and not bool(p["b_placa"]) and not bool(p.get("b_precipicio", false)):
			avisos.append("Hay barreras pedidas pero ningún activador permitido (braseros o placa) ni precipicios: no se pone ninguna.")
		else:
			if _v2() and p.get("salas_fijas") is Dictionary and not (p["salas_fijas"] as Dictionary).is_empty():
				_barreras_de_fijas(vivas, cueva)            # 3/12: primero las congeladas con las salas fijadas; luego el dado de barreras, desde el principio
				_dado("barreras")
			for paso in _pasos_candidatos():
				if _barreras.size() + barreras_precipicio.size() >= quiero_barreras:
					break
				_intentar_barrera(paso, _barreras.size() + barreras_precipicio.size() + 1, vivas, cueva)
			if _barreras.size() + barreras_precipicio.size() < quiero_barreras:
				avisos.append("Solo caben %d barreras de las %d pedidas (hacen falta pasos obligados y salas libres para sus activadores)." % [_barreras.size() + barreras_precipicio.size(), quiero_barreras])
	# 4d · Campamentos goblin (22/11): antes de las charcas y los enemigos, porque ponen su empalizada, su gente y su cofre.
	_dado("campamentos")
	_poner_campamentos(vivas, dmax, nv)
	# 4e · Salas del jefe (24/11): gólem en la cueva, elemental en el bosque.
	_dado("jefes")
	_poner_jefes(vivas, dmax, nv)
	# 5 · Charcas dentro de las salas grandes (dejando libre el anillo de las paredes: no cortan el paso). 2/12: con v2, después de los enemigos (ver arriba).
	if not _v2():
		_poner_charcas(vivas, bosque)
	# 6 · Cofres (bloquean su casilla).
	_dado("cofres")
	if not s_tes.is_empty():
		_dado_sala("cofres", int(s_tes["id"]))             # 3/12 (v2): el cofre del tesoro con el dado de SU sala (así `fijar_sala` lo congela)
		var ct: Vector2i = _sitio_bloqueo(s_tes, true)
		if ct.x >= 0:
			_ocupar(ct, true)
			_objeto(ct, "cofre_tesoro", "tesoro")
			# 30/11: con `cofres_variados` el tesoro lleva 60 de oro y un premio de la lista ampliada (el de siempre sin el parámetro: `oro:60+pocion:1`).
			var da_tesoro: String = _premio_variado("tesoro", true) if bool(p.get("cofres_variados", false)) else "oro:60+pocion:1"
			lineas.append("; pieza tesoro cofre %d %d abierto=%s.tesoro.cofre da=%s" % [ct.x, ct.y, nv, da_tesoro])
		else:
			avisos.append("No cabe el cofre en la sala del tesoro.")
	# 7 · Enemigos: más cuanto mayor es la sala y más lejos está. La sala del tesoro con llave es premio: sin guardia.
	var ocupada_pre: Dictionary = _ocupada.duplicate() if _v2() else {}       # 3/12 (v2): lo ocupado ANTES de los enemigos, para las charcas (no dependen de ellos)
	_dado("enemigos")
	var fuerza: float = clampf(float(p["enemigos"]), 0.0, 4.0)
	var hay_arquero: bool = false
	for s in vivas:
		var rol: String = String(s["rol"])
		if rol == "inicio" or rol == "salida" or rol == "puzle" or rol == "campamento" or rol == "jefe" or rol == "cabana" or (rol == "tesoro" and not puerta_llave.is_empty()):
			continue                               # donde se llega de otro nivel no espera nadie (el campamento ya trae su gente)
		if _vacia(int(s["id"])):
			continue                               # 2/12: `salas_vacias`
		_dado_sala("enemigos", int(s["id"]))
		var celdas: Array = _celdas_sala(s).filter(func(c: Vector2i) -> bool: return not _ocupada.has(c) and not _cerca_de_puerta(c) and absi(c.x - inicio.x) + absi(c.y - inicio.y) >= 5)
		var n: int = clampi(int(round(celdas.size() / CASILLAS_POR_ENEMIGO * fuerza * (0.6 + 0.8 * int(s["dist"]) / float(dmax)))), 0, 5)
		if int(p.get("enemigo_minimo", 0)) > 0 and not celdas.is_empty():
			n = maxi(n, clampi(int(p["enemigo_minimo"]), 0, 5))      # 7/12 (mapas nuevos): ninguna sala corriente sin enemigos; solo cambia las que salían a 0 (el dado de las demás no se toca)
		if rol == "llave" and fuerza > 0.0:
			n = maxi(n, 1)
		if bool(s.get("rec_cerrar", false)):
			# 3/12: un nodo `combate` (o la sala de un `cerrojo`) de la receta: siempre hay pelea, aunque «Enemigos» esté a 0 (antes, con 0, la sala
			# quedaba vacía y el cerrojo pedido no se ponía, sin avisar).
			n = maxi(n, 2)
		_barajar(celdas)
		if _v2() and bool(p.get("enemigos_bioma", false)):
			# 3/12 (`enemigos_bioma`, solo v2): la mezcla del bioma con `n` como presupuesto de coste (ver ENEMIGOS_POR_BIOMA). Mismo dado de la sala.
			hay_arquero = _enemigos_de_bioma(s, celdas, n, float(int(s["dist"])) / float(dmax)) or hay_arquero
			if _ventaja_activa() and int(s["enemigos"]) > 0:
				_poner_ventaja(s, celdas)             # 5/12 (R1): una sala con enemigos y sin plantilla lleva también algo que usar a su favor
			continue
		for k in range(mini(n, celdas.size())):
			var c: Vector2i = celdas[k]
			var arquero: bool = _pct(float(p["arqueros"]))
			letras[c] = "A" if arquero else "W"
			hay_arquero = hay_arquero or arquero
			_ocupar(c)
			_objeto(c, "arquero" if arquero else "guerrero")
			s["enemigos"] = int(s["enemigos"]) + 1
	# 8 · Vigías y cerrojos: la sala de la llave siempre lleva vigía (el cofre aparece al limpiarla); otras se cierran hasta vencer.
	for s in vivas:
		if int(s["enemigos"]) == 0 or String(s["rol"]) == "campamento" or String(s["rol"]) == "jefe":
			continue                               # el campamento pone su propio vigía y no se cierra (Pablo, 5/11: en zona abierta no hay cerrojo)
		var rol: String = String(s["rol"])
		var r: Rect2i = s["rect"]
		var celdas_puerta: Array = []
		var compartida: bool = false               # una puerta que ya es el cerrojo de la sala vecina: dos cerrojos no caben en la misma casilla
		for pu in _puertas_de(int(s["id"])):
			if _v2():
				# 3/12 (v2): una puerta de paso compartida es de UNA sala (`_duena_puerta`, con su propio dado): si no es de esta, esta no se cierra.
				if (String(pu["tipo"]) == "paso" or String(pu["tipo"]) == "cerrojo") and _duena_puerta(pu) != int(s["id"]):     # (ya cerrojo de la dueña, que va antes: igual)
					compartida = true
				elif String(pu["tipo"]) == "paso":
					celdas_puerta.append(pu)
				continue
			if String(pu["tipo"]) == "paso":
				celdas_puerta.append(pu)
			elif String(pu["tipo"]) == "cerrojo":
				compartida = true
		_dado_sala("cerrojos", int(s["id"]))
		var cierra: bool = rol != "tesoro" and not compartida and not celdas_puerta.is_empty() and r.get_area() >= 12 and _pct(float(p["salas_cerradas"]))
		if bool(s.get("rec_cerrar", false)) and not compartida and not celdas_puerta.is_empty():
			cierra = true                          # 3/12: la receta pide que esta sala se cierre (nodo `combate` o unión `cerrojo`)
		if bool(s.get("sin_cerrar", false)):
			cierra = false                         # 3/12: con jabalí (el vigía no lo ve) o Santa Compaña (se repone): cerrada, se podría quedar sin abrir. Solo pasa con v2 (dado por sala): las demás no cambian
		if not cierra and rol != "llave":
			continue
		var n: int = int(s["id"])
		var flag: String = "%s.sala_%d.limpia" % [nv, n]
		var cv: Vector2i = r.position                # la esquina de la sala, o su primera casilla de suelo si la esquina es pared
		if _tipo(cv) == MURO:                        # (una plantilla del catálogo pone paredes dentro o agranda la sala)
			for c in _celdas_sala(s):
				if _tipo(c) == SUELO:
					cv = c
					break
		lineas.append("; pieza vigia_%d vigia %d %d de=%s flag=%s" % [n, cv.x, cv.y, _rect_txt(r), flag])
		s["vigia"] = true
		if cierra:
			var txt: PackedStringArray = PackedStringArray()
			for pu in celdas_puerta:
				pu["tipo"] = "cerrojo"
				txt.append("%d,%d" % [int(pu["c"].x), int(pu["c"].y)])
				_ocupar(pu["c"])
				_objeto(pu["c"], "cerrojo", "cerrojo_%d" % n)
			var c0: Vector2i = celdas_puerta[0]["c"]
			lineas.append("; pieza cerrojo_%d cerrojo %d %d celdas=%s sala=%s hasta=%s" % [n, c0.x, c0.y, "+".join(txt), _rect_txt(r), flag])
			lineas.append("; puzle abre_%d cuando=vigia_%d.todos_derrotados hace=cerrojo_%d.abrir" % [n, n, n])
			if rol == "":
				s["rol"] = "combate"
	if not s_llave.is_empty():
		_objeto(sitio_llave, "cofre_llave", "cofre_llave")
		var extra: String = " aparece_si=flag.%s.sala_%d.limpia" % [nv, int(s_llave["id"])] if s_llave.has("vigia") else ""
		lineas.append("; pieza cofre_llave cofre %d %d%s abierto=%s.tesoro.llave" % [sitio_llave.x, sitio_llave.y, extra, nv])
	# 5 (v2) · Las charcas, después de los enemigos: así subir o bajar `charcas` no los recoloca.
	if _v2():
		var ocup_ch: Dictionary = ocupada_pre
		if not _ocupado_bioma.is_empty():
			ocup_ch = ocupada_pre.merged(_ocupado_bioma)       # 3/12: y esquivan las piezas del reparto por bioma (ver `_ocupado_bioma`)
		_poner_charcas(vivas, bosque, ocup_ch)
	# 9 · Braseros (letra T) en los rincones y jarrones contra la pared del fondo.
	var n_bras: float = clampf(float(p["braseros"]), 0.0, 4.0)
	var n_jar: float = clampf(float(p["jarrones"]), 0.0, 6.0)
	for s in vivas:
		var r: Rect2i = s["rect"]
		if r.size.x < 3 or r.size.y < 3 or String(s["rol"]) == "puzle" or String(s["rol"]) == "campamento" or String(s["rol"]) == "cabana":
			continue
		if _vacia(int(s["id"])):
			continue                               # 2/12: `salas_vacias`
		# 2/12: con v2, los ids llevan la sala (jarron_s4_1): un jarrón de más en una sala no renombra los de las demás.
		var sufijo: String = "_s%d" % int(s["id"]) if _v2() else ""
		_dado_sala("braseros", int(s["id"]))
		var quiero_b: int = int(n_bras) + (1 if _pct(fmod(n_bras, 1.0) * 100.0) else 0)
		var rincones: Array = [r.position, Vector2i(r.end.x - 1, r.position.y), Vector2i(r.position.x, r.end.y - 1), r.end - Vector2i.ONE]
		_barajar(rincones)
		for c in rincones:
			if quiero_b <= 0:
				break
			if _puede_bloquear(c):
				letras[c] = "T"
				_ocupar(c, true)
				_objeto(c, "brasero")
				if cueva:
					lineas.append("; pieza %s brasero %d %d luz=2.4 modelo=cueva" % [_id("brasero" + sufijo), c.x, c.y])
				quiero_b -= 1
		_dado_sala("jarrones", int(s["id"]))
		var quiero_j: int = int(n_jar) + (1 if _pct(fmod(n_jar, 1.0) * 100.0) else 0)
		var fondo: Array = _celdas_sala(s).filter(func(c: Vector2i) -> bool: return _tipo(c + Vector2i(0, -1)) == MURO)
		_barajar(fondo)
		for c in fondo:
			if quiero_j <= 0:
				break
			if _puede_bloquear(c):
				_ocupar(c, true)
				var jid: String = _id("jarron" + sufijo)
				_objeto(c, "jarron", jid)
				var botin_j: String = "pocion" if _pct(20.0) else "oro"       # (la tirada se hace siempre: el resto del mapa no cambia con `jarrones_zona`)
				if bool(p.get("jarrones_zona", false)):
					botin_j = "zona"                       # 30/11: ingrediente de la zona en vez de la poción (tabla `jarron_<bioma>`)
				lineas.append("; pieza %s jarron %d %d botin=%s" % [jid, c.x, c.y, botin_j])
				quiero_j -= 1
	_poner_guardias_de_puzle(vivas, dmax)              # 7/12 (salas mixtas): guardia ligera en parte de las salas de puzle (`guardia_puzles`; sin el parámetro, nada)
	p["_arqueros"] = hay_arquero
	_aplicar_movidos()
	_aplicar_anadidos(nv)
	_aplicar_apariciones(nv)
	_emitir_barreras(nv)
	_poner_recolectables()                             # 30/11: los recolectables del bioma (parámetro `recolectables`; apagado = no hace nada)
	_poner_fuentes_reactivas()                         # 1/12: árboles, colmenas, nidos, vetas y cristales (parámetro `fuentes_reactivas`; apagado = no hace nada)
	_pintar_terreno()
	_rotulos_de_claros()
	_mover_inicio()                                    # 3/12: `inicio_en` (opcional): la S donde se pide, con todo lo demás ya puesto
	_aplicar_retoques_finos()                          # 3/12 (fase 4): quitados, premios, piezas retocadas y pincel de terreno (sin las claves, nada)
	_vestir_ruinas()                                   # 7/12: el vestido de las ruinas según la Ciudadela de Gondemunde (parámetro `vestido`; apagado = no hace nada)
	_vestir_cueva()                                    # 11/12: el vestido de la Cueva de Terra Fina (parámetro `aspecto_piloto` con estilo cueva; apagado = no hace nada)
	_poner_focos_hierba()                              # 31/12: la hierba, en pequeños focos (parámetro `hierba_focos`; apagado = no hace nada)


## 7/12 (Pablo: «salas mixtas», ESCALA_MAPAS_Y_ARENAS §6.3) · GUARDIA LIGERA DE LOS PUZLES. Con `guardia_puzles` (0..1; de serie 0 = nada, así que los mapas que ya existen salen igual; 0,7 en los
## mapas nuevos, `DENSIDAD_MAPA_NUEVO`) esa fracción de las salas de puzle CORRIENTES que se pueden guardar lleva 1 o 2 enemigos cuerpo a cuerpo (2 si quedan 30 casillas libres o más).
## Con v2 (dado propio por sala: `_dado_sala("guardia", id)`, y el dado de los demás pasos se deja como estaba). Una sala de puzle es ELEGIBLE salvo que:
##   · su plantilla diga `; mixta no`, o lleve (sin `; mixta si`) un barril explosivo, una trampa (`trampa_*`), una vagoneta, una cuerda, una tinaja frágil, un mecanismo (prensa, mazo) o algo con
##     tiempo (`dura=`, `fuga`, un id con «reloj»): un enemigo en medio las estropearía o las dispararía. Los PULSADORES no cuentan: ningún enemigo pisa una placa (`Pulsador3D` solo mira a la jugadora y al grupo `peso`);
##   · sea campamento, jefe, lugar, combate (ya es mixta) o activador de una barrera (esa sala no es «puzle»), o esté en `salas_vacias`;
##   · tras los márgenes queden menos de GUARDIA_CELDAS_MIN casillas libres (a 1 de una puerta, a 2 de toda pieza o casilla que nombre la plantilla, y sin agua).
## `; mixta si` salta las exclusiones de la plantilla y el mínimo de casillas (basta con que haya sitio). La mezcla sale de la tabla del bioma, solo con GUARDIA_ENEMIGOS (los goblins, siempre
## guerreros: sin arqueros que disparen a las piezas). El puzle NUNCA se abre al vencerlos: sin vigía ni cerrojo. La sala queda marcada con `mixta = true`.
const GUARDIA_CELDAS_MIN: int = 8
const GUARDIA_MARGEN: int = 1
const GUARDIA_ENEMIGOS: Array[String] = ["goblin", "limo", "limo_tierra"]
const GUARDIA_PIEZAS_VETADAS: Array[String] = ["barril", "trampa_dragon", "trampa_flechas", "vagoneta", "cuerda", "tinaja_fragil", "mecanismo"]


func _poner_guardias_de_puzle(vivas: Array, dmax: int) -> void:
	var fraccion: float = clampf(float(p.get("guardia_puzles", 0.0)), 0.0, 1.0)
	if fraccion <= 0.0:
		return
	var estado: int = rng.state                       # el dado de los pasos siguientes (si alguno sigue la tirada de aquí) no se mueve
	var cat: Dictionary = Catalogo.todos()
	for s in vivas:
		var sid: int = int(s["id"])
		if String(s["rol"]) != "puzle" or _vacia(sid) or not puzles_puestos.has(sid) or bool(s.get("camp_mano", false)) or s.has("jefe_mano"):
			continue
		var cid: String = String(puzles_puestos[sid])
		if not cat.has(cid) or cid == CAMPAMENTO or JEFES.has(cid):
			continue
		var e: Dictionary = cat[cid]
		if Catalogo.es_combate(e) or Catalogo.es_lugar(e) or String(e.get("mixta", "auto")) == "no":
			continue
		var forzada: bool = String(e.get("mixta", "auto")) == "si"
		if not forzada and _plantilla_sin_guardia(e):
			continue
		var celdas: Array = _celdas_de_guardia(s, sid)
		if celdas.size() < (1 if forzada else GUARDIA_CELDAS_MIN):
			continue
		_dado_sala("guardia", sid)
		if not _pct(fraccion * 100.0):
			continue
		var n: int = 2 if celdas.size() >= 30 else 1
		_barajar(celdas)
		var antes: int = int(s["enemigos"])
		if _v2() and bool(p.get("enemigos_bioma", false)):
			_enemigos_de_bioma(s, celdas, n, float(int(s["dist"])) / float(maxi(1, dmax)), GUARDIA_ENEMIGOS)
		else:
			for k in range(mini(n, celdas.size())):
				letras[celdas[k]] = "W"
				_ocupar(celdas[k])
				_objeto(celdas[k], "guerrero")
				s["enemigos"] = int(s["enemigos"]) + 1
		if int(s["enemigos"]) > antes:
			s["mixta"] = true
	rng.state = estado


## ¿Lleva la plantilla algo que un enemigo estropearía o que corre contra el reloj? (ver `_poner_guardias_de_puzle`)
func _plantilla_sin_guardia(e: Dictionary) -> bool:
	if String(e.get("id", "")).contains("reloj"):
		return true
	for l in (e["lineas"] as Array) + (e.get("lineas_cueva", []) as Array):
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 3 and t[0] == "pieza" and GUARDIA_PIEZAS_VETADAS.has(t[2]):
			return true
		if String(l).contains(" dura=") or String(l).contains(" fuga") or String(l).contains("=fuga"):
			return true
	return false


## Las casillas de la sala `sid` donde cabe un guardia: suelo libre (sin agua), a más de una de una puerta y a más de GUARDIA_MARGEN (1 = no pegado: distancia 2 o más) de toda casilla ocupada (piezas y plano de la plantilla) y de toda casilla
## que nombren sus líneas `; pieza` / `; puzle` ya trasladadas (celdas, rutas, bloques… = donde va la solución), dentro de la sala.
func _celdas_de_guardia(s: Dictionary, sid: int) -> Array:
	var r: Rect2i = s["rect"]
	var cerca: Dictionary = {}
	var marca: Callable = func(c: Vector2i) -> void:
		for dy in range(-GUARDIA_MARGEN, GUARDIA_MARGEN + 1):
			for dx in range(-GUARDIA_MARGEN, GUARDIA_MARGEN + 1):
				cerca[c + Vector2i(dx, dy)] = true
	var rx_sala: RegEx = RegEx.new()
	rx_sala.compile("cats%d[a-z]?_" % sid)                # las piezas de esta sala (`cats4_…`, `cats4b_…`; no `cats40_…`)
	var rx: RegEx = RegEx.new()
	rx.compile("(\\d+),(\\d+)")
	for c in _ocupada:
		if r.grow(GUARDIA_MARGEN).has_point(c):
			marca.call(c)
	for l in lineas:
		var txt: String = String(l)
		if rx_sala.search(txt) == null:
			continue
		var t: PackedStringArray = txt.substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			marca.call(Vector2i(t[3].to_int(), t[4].to_int()))
		for m in rx.search_all(txt):
			marca.call(Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int()))
	var res: Array = []
	for c in _celdas_sala(s):
		if _libre(c) and not cerca.has(c) and not _cerca_de_puerta(c):
			res.append(c)
	return res


## Las charcas de `_poblar` (paso 5), sacadas aquí el 2/12 para poder ponerlas después de los enemigos con v2 (con v1, en su sitio de siempre y sin cambios).
## 3/12 (v2): `ocupada_pre` = lo ocupado antes de los enemigos. Con v2 la charca se traza contra ESO (no contra los goblins): subir `semillas.enemigos` no mueve
## el agua, y los enemigos siguen sin depender de las charcas (van antes). Un goblin que caiga dentro se queda de pie en su casilla (isla de una casilla). Con v1,
## como siempre.
func _poner_charcas(vivas: Array, bosque: bool, ocupada_pre: Dictionary = {}) -> void:
	var v2: bool = _v2() and not ocupada_pre.is_empty()
	var ocup: Dictionary = ocupada_pre if v2 else _ocupada
	for s in vivas:
		var r: Rect2i = s["rect"]
		if String(s["rol"]) == "inicio" or String(s["rol"]) == "puzle" or String(s["rol"]) == "campamento" or String(s["rol"]) == "jefe" or r.size.x < 5 or r.size.y < 5 or String(p["algoritmo"]) == "cueva" or bosque:
			continue
		if _vacia(int(s["id"])):
			continue
		_dado_sala("charcas", int(s["id"]))
		if not _pct(float(p["charcas"])):
			continue
		var cw: int = _azar(2, maxi(2, r.size.x - 3))
		var ch: int = _azar(2, maxi(2, r.size.y - 3))
		var cx: int = _azar(r.position.x + 1, r.end.x - 1 - cw)
		var cy: int = _azar(r.position.y + 1, r.end.y - 1 - ch)
		var sin_charca: PackedByteArray = g.duplicate()
		var puestas: Array = []
		for y in range(cy, cy + ch):
			for x in range(cx, cx + cw):
				var esquina: bool = (x == cx or x == cx + cw - 1) and (y == cy or y == cy + ch - 1)
				if esquina and cw >= 3 and ch >= 3:
					continue
				# Ni encima ni pegada a nada ya colocado (un cofre, un activador, la línea del bloque): el agua es pared y lo dejaría aislado.
				var pegada: bool = false
				for oy in range(-1, 2):
					for ox in range(-1, 2):
						pegada = pegada or ocup.has(Vector2i(x + ox, y + oy))
				if pegada:
					continue
				g[y * w + x] = AGUA
				puestas.append(Vector2i(x, y))
		# Los huecos que deja la regla anterior pueden quedar como una isla dentro de la charca: si la tierra se parte o el mapa
		# deja de poder completarse, esta sala se queda sin charca.
		if (_componentes(true, _bloqueos)[1] as Array).size() > 1 or not _resoluble():
			g = sin_charca
		elif v2:
			# 3/12: un goblin que ya estaba en una de estas casillas se queda: su letra (W / A) manda en el plano exportado, así que en el juego esa casilla es
			# suelo con él encima. En la rejilla del generador se deja como agua para que nada cuente esa isla de una casilla como tierra suelta.
			_charcas_hechas.append_array(puestas)


# =====================================================================================================================
#  La cabaña del guardabosques y los rótulos de los claros (26/11)
# =====================================================================================================================

## Las casas que se pueden levantar con el parámetro `cabana` (`arte/piezas/<modelo>.tscn`: piezas del pack Fantasy Provencal que ya bloquean su huella solas,
## metadato `bloquea`, ver `Puzle3D._bloquear_huella`). La puerta de todas mira al sur (a la cámara).
##   `ancho` × `alto`: casillas que ocupa su colisión, centradas en la casilla de la casa (se mide con herramientas/_medir_casas… en la verificación del nivel).
##   `guarda`: la casilla de la guardabosques respecto al centro (delante de la puerta y algo a un lado: no tapa el paso a la puerta). Si no vale, se prueban `guarda_alt`.
##   `atrezo`: [pieza de arte/piezas, dx, dy, giro en grados]: el entorno (leñera, barriles, carreta, huerto, valla, farol…) como `decorado` sin mecánica.
##             Cada una se pone solo si su casilla es suelo libre; las que no tienen sitio se saltan sin aviso.
const CABANAS: Dictionary = {
	"prov_house_02": {"ancho": 3, "alto": 3, "guarda": Vector2i(1, 3), "guarda_alt": [Vector2i(-1, 3), Vector2i(2, 3), Vector2i(-2, 3)],
		"atrezo": [
			["prov_barrel", 2, 1, 0], ["prov_barrel_open", 2, 0, 40], ["prov_crate_01", 3, 1, 15], ["prov_cart", -3, 0, 90],
			["tronco_sin_resina", 2, -1, 90], ["tocon_alto", 3, -1, 0], ["cartel", -1, 4, 0],
			["prov_fence_01", -2, -2, 0], ["prov_fence_01", -3, -2, 0], ["prov_fence_01", -4, -2, 0],
			["prov_flower_01_c", -2, -1, 0], ["prov_flower_02_c", -3, -1, 0], ["prov_flower_pot", -2, 1, 0],
			["prov_bush_01", 3, -2, 0], ["prov_bush_02", -4, 1, 0],
			["prov_jar_01", -2, 2, 0], ["prov_bench", -1, 2, 0], ["prov_stool", 2, 2, 0],
		]},
}
var _cabana_hecha: Dictionary = {}       ## la cabaña que se montó: {c, modelo, guarda, sala, huella}; {} si no hay


## Levanta la cabaña en el claro más grande sin papel (o donde diga `cabana_en`). Reserva el claro (rol «cabana»: sin enemigos, jarrones ni braseros), bloquea la huella
## de la casa, pone el atrezo, la guardabosques (letra `m`) delante y un poco de tierra pisada ante la puerta. Con «cabana» vacío no hace nada.
func _poner_cabana(vivas: Array) -> void:
	_cabana_hecha = {}
	var modelo: String = String(p.get("cabana", "")).strip_edges()
	if modelo == "" or modelo == "no":
		# 12/12 (Pablo: la cabaña es «una sala única del bosque del guardabosques»): sin `cabana`, un LUGAR único que trae a la guardabosques en su plano
		# (letra `m`) cuenta como la cabaña del nivel: el exportador pone el nodo de su diálogo y la interfaz la dibuja.
		for lp in lugares_puestos:
			var zl: Rect2i = lp["rect"]
			for cl in letras:
				if String(letras[cl]) == "m" and zl.has_point(cl) and _cabana_hecha.is_empty():
					_cabana_hecha = {"c": zl.get_center(), "modelo": String(lp["plantilla"]), "guarda": cl, "sala": int(lp["sala"]), "huella": []}
		return
	if String(p["algoritmo"]) != "bosque":
		avisos.append("La cabaña solo se levanta con el algoritmo «bosque»: no se pone.")
		return
	if not CABANAS.has(modelo):
		avisos.append("La cabaña «%s» no existe (valen: %s): no se pone." % [modelo, ", ".join(CABANAS.keys())])
		return
	var def: Dictionary = CABANAS[modelo]
	var intentos: Array = []                         # [sala, centro]
	var pedido: String = String(p.get("cabana_en", "")).replace(" ", "")
	if pedido != "":
		var xy: PackedStringArray = pedido.split(",")
		if xy.size() == 2 and xy[0].is_valid_int() and xy[1].is_valid_int():
			var cp: Vector2i = Vector2i(xy[0].to_int(), xy[1].to_int())
			for s in vivas:
				if (s["rect"] as Rect2i).has_point(cp) and String(s["rol"]) == "":
					intentos.append([s, cp])
			if intentos.is_empty():
				avisos.append("`cabana_en` = (%d, %d) no cae en un claro libre: la cabaña se pone donde el generador elige." % [cp.x, cp.y])
		else:
			avisos.append("`cabana_en` tiene que ser «x,y» («%s»): la cabaña se pone donde el generador elige." % pedido)
	if intentos.is_empty():
		var libres: Array = vivas.filter(func(s: Dictionary) -> bool: return String(s["rol"]) == "")
		libres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var aa: int = (a["rect"] as Rect2i).get_area()
			var ab: int = (b["rect"] as Rect2i).get_area()
			return aa > ab or (aa == ab and int(a["id"]) < int(b["id"])))
		for s in libres:
			var r: Rect2i = s["rect"]
			var meta: Vector2 = Vector2(r.position) + Vector2(r.size) * Vector2(0.5, 0.36)       # algo al norte del centro: delante queda sitio para el patio y la gente
			var celdas: Array = _celdas_sala(s)
			celdas.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
				var da: float = Vector2(a).distance_squared_to(meta)
				var db: float = Vector2(b).distance_squared_to(meta)
				return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
			for c in celdas.slice(0, 120):
				intentos.append([s, c])
	for it in intentos:
		if _cabana_en(it[0] as Dictionary, it[1] as Vector2i, modelo, def):
			return
	avisos.append("No hay sitio para la cabaña «%s» (hace falta un claro libre con %d × %d de huella y patio delante): agranda los claros o pide `cabana_en`." % [modelo, int(def["ancho"]), int(def["alto"])])


## ¿Cabe la casa con su patio centrada en `c`? Si sí, la monta y devuelve true.
func _cabana_en(s: Dictionary, c: Vector2i, modelo: String, def: Dictionary) -> bool:
	var an: int = int(def["ancho"])
	var al: int = int(def["alto"])
	var origen: Vector2i = c - Vector2i(an / 2, al / 2)
	var huella: Array = []
	for y in range(al):
		for x in range(an):
			huella.append(origen + Vector2i(x, y))
	# La casa y su patio (un anillo de una casilla a los lados y detrás, y cuatro filas delante): suelo libre, sin agua, vado, precipicio ni puerta cerca.
	var patio: Array = []
	for y in range(origen.y - 1, origen.y + al + 4):
		for x in range(origen.x - 1, origen.x + an + 1):
			patio.append(Vector2i(x, y))
	for q in patio:
		if not _libre(q) or letras.has(q) or _cerca_de_puerta(q) or String(_suelo_bosque.get(q, ".")) == "R":
			return false
	for q in huella:
		_ocupar(q, true)
	if (_componentes(true, _bloqueos)[1] as Array).size() > 1 or not _resoluble():
		for q in huella:
			_ocupada.erase(q)
			_bloqueos.erase(q)
		return false
	s["rol"] = "cabana"
	s["titulo"] = "La cabaña del guardabosques"
	lineas.append("; pieza cabana_casa decorado %d %d modelo=%s" % [c.x, c.y, modelo])
	_objeto(c, "cabana", "cabana_casa")
	# El atrezo: lo que no tiene suelo libre se salta. No bloquea para el generador (lo que tiene colisión bloquea solo al montarse).
	var n_a: int = 0
	var fuera_del_paso: Dictionary = {}
	for k in range(1, 5):
		fuera_del_paso[c + Vector2i(0, al / 2 + k)] = true             # el paso de la puerta al patio se deja siempre libre
	for a in def["atrezo"]:
		var cc: Vector2i = c + Vector2i(int(a[1]), int(a[2]))
		if fuera_del_paso.has(cc) or not _libre(cc) or letras.has(cc) or String(_suelo_bosque.get(cc, ".")) == "R" or _cerca_de_puerta(cc):
			continue
		n_a += 1
		_ocupar(cc)
		lineas.append("; pieza cabana_a%d decorado %d %d modelo=%s%s" % [n_a, cc.x, cc.y, String(a[0]), (" giro=%d" % int(a[3])) if int(a[3]) != 0 else ""])
		_objeto(cc, "cabana", "cabana_a%d" % n_a)
	# La guardabosques: delante, a un lado de la puerta.
	var guarda: Vector2i = Vector2i(-1, -1)
	for off in [def["guarda"]] + (def["guarda_alt"] as Array):
		var cg: Vector2i = c + (off as Vector2i)
		if _libre(cg) and not letras.has(cg):
			_ocupar(cg, true)
			if (_componentes(true, _bloqueos)[1] as Array).size() <= 1 and _resoluble():
				guarda = cg
				break
			_ocupada.erase(cg)
			_bloqueos.erase(cg)
	if guarda.x >= 0:
		letras[guarda] = "m"
		if not _letras_extra.contains("m"):
			_letras_extra += "m"
		_objeto(guarda, "cabana", "guardabosques_cabana")
	else:
		avisos.append("La cabaña no tiene sitio libre delante para la guardabosques: queda sin ella.")
	# Tierra pisada ante la puerta (dos filas) y el resto del patio, ocupado (nada se pone encima).
	for x in range(c.x - 1, c.x + 2):
		for y in range(c.y + al / 2 + 1, c.y + al / 2 + 3):
			var q: Vector2i = Vector2i(x, y)
			if _tipo(q) == SUELO and not letras.has(q):
				letras[q] = "g"
				if not _letras_extra.contains("g"):
					_letras_extra += "g"
	for q in patio:
		_ocupar(q)
	_cabana_hecha = {"c": c, "modelo": modelo, "guarda": guarda, "sala": int(s["id"]), "huella": huella}
	return true


## Una zona con rótulo por cada claro con papel (`rotulos_claros`): la entrada, cada puzle (con su título), el campamento, la cabaña… Con `titulos_claros` («id=Título;id=Título»)
## se les pone nombre a mano, también a los claros sin papel. Cada zona lleva `nombre=` (sale en el diario de partida: PlayLog.zona).
## 3/12 (fase 4): `nombres_salas` ({"id": «Título»}, cualquier algoritmo) se suma a `titulos_claros` y manda sobre él (`nombres_de_salas`). Sin `rotulos_claros`,
## pero con rótulo en el mapa (`rotulo`), las salas de `nombres_salas` llevan su zona con rótulo y las demás no (los mapas de antes no tienen la clave: igual que siempre).
## 11/12/2026 (revisión de niveles, Pablo: «Sí, arregla 1 y 2»): con `rotulos_limpios` (fuera de `parametros_defecto`: los mapas que ya existen no cambian; los
## de revisión Pt* quieren seguir enseñando el título de la plantilla) las salas de puzle no llevan rótulo, salvo el que se les ponga a mano, y el de la
## salida usa el nombre del lugar, no el del archivo. Los lugares únicos conservan su título, que es un nombre de sitio.
const NOMBRES_DESTINO: Dictionary = {"MonteSumicio": "Monte Sumicio", "TerraFina": "Terra Fina", "Cueva_Terrafina": "la Cueva de Terra Fina", "BosqueCabana": "el Bosque del Guardabosques"}

func _rotulos_de_claros() -> void:
	var limpios: bool = bool(p.get("rotulos_limpios", false))
	var todas: bool = bool(p.get("rotulos_claros", false))
	var nuevos: Dictionary = _nombres_nuevos()
	if not todas and (nuevos.is_empty() or not bool(p["rotulo"])):
		return
	var manual: Dictionary = nombres_de_salas()
	for s in _vivas():
		var id: int = int(s["id"])
		if not todas and not nuevos.has(id):
			continue
		var rol: String = String(s["rol"])
		var titulo: String = String(manual.get(id, ""))
		var nombre: String = "claro_%d" % id
		if titulo == "":
			match rol:
				"inicio":
					titulo = "La entrada"
				"salida":
					titulo = "El paso a otro bosque"
					for l in lineas:
						var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
						if t.size() >= 6 and t[0] == "pieza" and t[2] == "salida" and (s["rect"] as Rect2i).has_point(Vector2i(t[3].to_int(), t[4].to_int())):
							var destino: String = t[5].substr(2).split(":")[0]
							if limpios:
								# El jugador lee este rótulo: nunca el nombre interno del nivel («El paso a BosqueProto02»).
								titulo = ("El paso a " + String(NOMBRES_DESTINO[destino])) if NOMBRES_DESTINO.has(destino) else ("El paso a otro bosque" if String(p["estilo"]) == "bosque" else "La salida")
							else:
								titulo = "El paso a " + destino.replace("_", " ")
				"puzle":
					titulo = String(s.get("titulo", "Un puzle"))
					if s.has("catalogo"):
						nombre = "pz_" + String(s["catalogo"])
						if limpios and not s.has("lugar"):
							titulo = ""                            # el título de la plantilla cuenta la solución («Voladura: barril contra el muro»): la zona se escribe sin rótulo
					elif JEFES.has(String(puzles_puestos.get(id, ""))):
						titulo = String(JEFES[String(puzles_puestos[id])]["titulo"])
						nombre = "jefe_%d" % id
					elif String(puzles_puestos.get(id, "")) == CAMPAMENTO:
						titulo = "El campamento goblin"
						nombre = "campamento_%d" % id
				"campamento":
					titulo = "El campamento goblin"
					nombre = "campamento_%d" % id
				"jefe":
					titulo = "La guarida del jefe"
				"cabana":
					titulo = "La cabaña del guardabosques"
					nombre = "cabana"
				"tesoro":
					titulo = "El claro del tesoro"
		if titulo == "" and not (limpios and nombre.begins_with("pz_")):
			continue
		var txt: String = titulo.replace(":", "").replace("(", "").replace(")", "").replace(",", "").replace("«", "").replace("»", "").strip_edges().replace(" ", "_")
		var r: Rect2i = s["rect"]
		# 30/11 (`jarrones_zona`): la zona declara el botín de su bioma (el campamento, el suyo: esta zona, declarada después, pisaría la del campamento).
		var botin_z: String = "" if botin_zona() == "" else " botin=" + ("campamento" if rol == "campamento" else botin_zona())
		lineas.append("; zona %d,%d..%d,%d %s mezcla=0.5 nombre=%s%s%s" % [r.position.x, r.position.y, r.end.x - 1, r.end.y - 1, String(p["luz"]), nombre, "" if txt == "" else " rotulo=" + txt, botin_z])


# =====================================================================================================================
#  Vestido de las ruinas (7/12/2026): la Ciudadela de Gondemunde
# =====================================================================================================================
## Pablo (7/12): «revisa las ruinas, mete elementos acorde al pptx. Quiero que no sean salas vacías, mete densidad en la generación». El PPTX es
## C:\Users\pablo\Downloads\Ciudadela-de-Gondemunde.pptx: la cárcel sumicia (corredores con losas levantadas por raíces, soportes de antorcha, grilletes en
## las paredes, celdas con lecho, cuencos, letrina, cepos y pintadas, zona administrativa con mesas, estantes y ganchos de llaves, patio con pozo, losas
## grabadas y un árbol joven). Con estilo «ruinas» y `vestido` > 0, cada sala recibe un TEMA según su papel y su tamaño y se escriben líneas `; atrezo`:
##   · FRANJA: los muebles van en la media casilla `#` que el muro fino deja libre entre su cara y el suelo, pegados al muro y con huella propia
##     (`bloquea=si r= ancho=`, ver `_atrezo_del_mapa` en presentacion/prueba_test2.gd): no quitan ninguna casilla al juego.
##   · MURO: lo que cuelga (soporte de antorcha, grilletes, estandarte) y las pintadas, solo en muros altos (el muro norte de una sala que no tiene otra sala justo detrás).
##   · ISLA: una pieza grande en medio de la sala (mesa de la guardia, pila de cajas, pozo, árbol joven) que bloquea su casilla, solo si `_puede_bloquear`.
##   · SUELO: cosas bajas que se pisan sin estorbo (escombro, raíces, losas levantadas, cuencos, velas, hierba del patio), sin sombra.
## Las salas de puzle llevan MURO, FRANJA y un poco de escombro gris lejos de toda pieza. Va al final de `_poblar`, con su propio dado por sala (no toca `rng`): apagado, el mapa sale igual.
## `vestido` = densidad: 1,0 de serie en un mapa nuevo (`extras_mapa_nuevo`), 0 en los que ya existían. Piezas medidas el 7/12 (escalas: los muebles del pack
## sh_ vienen a 2,5 veces su tamaño; los de Lost Cave ya van a la escala de la jugadora).
const VESTIDO_MEDIO_MURO: float = 0.145        ## u: medio grueso del muro fino (PAREDES_SS.MEDIO_GRUESO)
const VESTIDO_FRANJA: float = 0.95             ## u: fondo máximo de una pieza de franja (entre la cara del muro y la casilla de suelo hay 1,0)
## id -> [ancho, alto, fondo] ya ESCALADOS (u), y la escala (uniforme) con que se pone. Medidas: caja de la pieza × escala.
const VESTIDO_PIEZAS: Dictionary = {
	"lost_table": [1.44, 0.60, 0.94, 1.0], "lost_toolshelf": [1.20, 0.71, 0.95, 0.8], "lost_bench": [1.08, 0.52, 0.58, 1.0], "prov_bench": [1.47, 0.37, 0.35, 1.0],
	"lost_chair": [0.51, 0.36, 0.44, 1.0], "prov_stool": [0.40, 0.35, 0.39, 1.0],
	"lost_box_a": [0.53, 0.54, 0.53, 1.0], "lost_box_c": [0.53, 0.52, 0.53, 1.0], "lost_barrel_a": [0.43, 0.62, 0.43, 1.0], "lost_bag_a": [0.53, 0.52, 0.31, 1.0],
	"lost_bag_c": [0.39, 0.48, 0.41, 1.0], "sh_barril": [0.50, 0.61, 0.49, 0.42], "sh_caja_cerrada": [0.55, 0.58, 0.52, 0.38], "sh_arcon": [0.95, 0.46, 0.51, 0.36],
	"sh_tinaja_a": [0.64, 0.45, 0.64, 0.45], "tinaja_ruina": [0.61, 0.75, 0.58, 0.5], "paja": [0.64, 0.58, 0.49, 1.3], "sh_arbusto_1": [0.98, 0.68, 0.91, 0.35],
	"fe_chest01": [0.55, 0.34, 0.38, 1.0], "lost_brokenbox_a": [0.45, 0.43, 0.43, 1.0],
	"pila_ofrenda": [1.20, 0.51, 1.15, 1.0], "shd_maple_01": [0.72, 1.29, 0.46, 1.0],
	"sh_farol_pared": [1.17, 1.37, 0.52, 1.0], "sh_cadena": [0.06, 0.58, 0.06, 1.0], "estandarte_trisquel": [0.93, 1.19, 0.15, 1.0],
	"cuenco_piedra": [0.36, 0.06, 0.25, 0.45], "sh_cuenco_d2": [0.19, 0.18, 0.14, 0.3], "lost_rope_a": [0.41, 0.11, 0.43, 1.0], "lost_candle_a": [0.12, 0.15, 0.10, 1.0],
	"lost_candle_c": [0.17, 0.20, 0.14, 1.0], "lost_book_a": [0.23, 0.06, 0.18, 1.0], "lost_book_c": [0.24, 0.06, 0.17, 1.0], "ss_rubble_01": [0.68, 0.40, 0.52, 1.0],
	"ss_rubble_02": [0.68, 0.40, 0.52, 1.0], "ss_stone_02": [0.36, 0.16, 0.18, 1.0], "sh_piedra_rota_1": [0.54, 0.19, 0.54, 0.6], "raices_musgo": [0.98, 0.36, 0.62, 0.7],
	"raices_secas": [1.12, 0.30, 0.73, 0.7], "hojas_caidas": [0.65, 0.23, 0.29, 1.0], "ss_floor_ceiling_2x2_03_tilt": [1.15, 0.15, 1.15, 1.0],
	"shd_animalskull_01": [0.23, 0.14, 0.33, 1.0], "fe_coin02": [0.14, 0.03, 0.14, 1.0], "jarron_roto": [0.40, 0.35, 0.41, 1.0],
	"ss_pillar_01": [1.04, 1.73, 1.04, 1.0], "ss_pillar_01_dmg": [1.04, 1.73, 1.04, 1.0], "ss_pillar_02": [0.86, 1.78, 0.86, 1.0], "ss_pillar_03": [0.77, 0.86, 0.76, 1.0],
	"ss_pillar_04": [0.61, 1.78, 0.59, 1.0], "ss_pillar_05": [0.54, 1.75, 0.50, 1.0], "ss_wall_thick_dmg_01_half_01": [0.76, 0.86, 0.58, 1.0], "ss_wall_thick_dmg_03_half_02": [0.91, 0.86, 0.61, 1.0],
	"shd_mossy_grass_01": [0.54, 0.22, 0.66, 2.0], "shd_grass_02": [0.59, 0.30, 0.77, 1.6], "shd_clover_01": [0.66, 0.11, 0.68, 1.5], "shd_fern_01": [0.90, 0.34, 1.01, 0.8],
}
## Pintadas de las celdas (PPTX, diapositivas 51-62): calcas de Lost Cave teñidas con los pigmentos del texto (rojo de óxido, amarillo de los cepos,
## negro de carbón, blanco de las juntas) y las tallas propias.
const VESTIDO_PINTADAS: Array = [["lost_calca_symbol_a", "a03020"], ["lost_calca_symbol_b", "1a1a1a"], ["lost_calca_symbol_c", "c08a2a"], ["lost_calca_symbol_d", "d8d0c0"],
	["lost_calca_symbol_a", "1a1a1a"], ["lost_calca_symbol_c", "a03020"], ["calca_petroglifo_muro", ""], ["calca_espiral_muro", ""],
	# 7/12 (Pablo, MS-231: «valen las seis»): las otras cuatro tallas propias en el muro
	["calca_trisquel_muro", ""], ["calca_hexapetala_muro", ""], ["calca_triquetra_muro", ""], ["calca_rueda_muro", ""]]
## 7/12 (MS-231): las seis tallas de suelo; las losas grabadas del pozo del patio salen de aquí (por la casilla, sin gastar el dado).
const VESTIDO_TALLAS_SUELO: Array = ["calca_trisquel_suelo", "calca_hexapetala_suelo", "calca_espiral_suelo", "calca_petroglifo_suelo", "calca_triquetra_suelo", "calca_rueda_suelo"]
## Grupos para las islas de más de las salas grandes: [id, dx, dz, dy, giro]; la primera pieza bloquea la casilla.
const VI_CAJAS: Array = [["lost_box_a", -0.3, 0.0, 0.0, 10.0], ["lost_box_c", 0.32, 0.05, 0.0, -15.0], ["lost_box_a", 0.0, 0.0, 0.54, 40.0]]
const VI_BARRILES: Array = [["lost_barrel_a", 0.0, 0.0, 0.0, 0.0], ["lost_barrel_a", 0.45, 0.1, 0.0, 0.0], ["sh_barril", -0.1, 0.48, 0.0, 30.0]]
const VI_SACOS: Array = [["lost_bag_a", 0.0, 0.0, 0.0, 0.0], ["lost_bag_c", 0.4, 0.15, 0.0, 40.0], ["lost_box_c", -0.45, -0.1, 0.0, 12.0]]
const VI_ESCOMBRO: Array = [["ss_rubble_01", 0.0, 0.0, 0.0, 0.0], ["ss_rubble_02", 0.38, 0.28, 0.0, 120.0], ["ss_stone_02", -0.42, 0.3, 0.0, 30.0], ["ss_rubble_02", -0.2, -0.45, 0.0, 15.0]]
const VI_ARBUSTO: Array = [["sh_arbusto_1", 0.0, 0.0, 0.0, 0.0], ["shd_fern_01", 0.5, 0.3, 0.0, 0.0], ["shd_grass_02", -0.45, -0.2, 0.0, 0.0]]
## 7/12 (propuesta 4): un MUÑÓN de muro caído en medio de la sala (dos medios muros rotos del pack seguidos, 1,7 u) con su escombro.
const VI_MUNON: Array = [["ss_wall_thick_dmg_01_half_01", -0.40, 0.0, 0.0, 0.0], ["ss_wall_thick_dmg_03_half_02", 0.44, 0.0, 0.0, 0.0], ["ss_rubble_01", 0.1, 0.62, 0.0, 30.0]]
const VI_TINAJAS: Array = [["tinaja_ruina", 0.0, 0.0, 0.0, 0.0], ["sh_tinaja_a", 0.45, 0.15, 0.0, 0.0], ["jarron_roto", -0.32, 0.4, 0.0, 0.0]]
## Temas. Cada uno: `isla_extra` (grupos para las islas de más de las salas grandes), `franja` (muebles contra el muro, por turno), `muro` (lo que cuelga), `isla` (pieza central y sus acompañantes [id, dx, dz, dy, giro]),
## `suelo` (cosas bajas), y cuántas de cada por casilla de muro o de suelo (`p_franja`, `p_muro`, `p_suelo`) antes de multiplicar por `vestido`.
const VESTIDO_TEMAS: Dictionary = {
	# diapositivas 50-52 y 57-62: lecho de paja en el suelo, letrina, cuencos de gachas, cepos de tronco y cuerdas, grilletes y pintadas
	"celda": {"franja": ["paja", "sh_tinaja_a", "lost_bench", "paja", "lost_bag_c"], "muro": ["grilletes", "pintada", "pintada", "grilletes"],
		"isla": [], "suelo": ["cuenco_piedra", "sh_cuenco_d2", "lost_rope_a", "ss_stone_02", "lost_candle_a", "hojas_caidas", "shd_mossy_grass_01"], "isla_extra": [VI_ESCOMBRO, VI_MUNON],
		"p_franja": 0.75, "p_muro": 0.45, "p_suelo": 0.5},
	# diapositiva 64: el puesto de vigilancia: mesas de madera podrida, estantes con tablillas, ganchos oxidados de las llaves
	"guardia": {"franja": ["lost_toolshelf", "lost_barrel_a", "lost_box_a", "prov_bench", "lost_box_c", "sh_barril"], "muro": ["ganchos", "farol", "ganchos", "estandarte"],
		"isla": [["lost_table", 0.0, 0.0, 0.0, 0.0], ["lost_chair", -0.55, 0.62, 0.0, 190.0], ["prov_stool", 0.55, 0.6, 0.0, 0.0], ["lost_book_a", -0.3, -0.1, 0.6, 20.0],
			["lost_candle_c", 0.45, -0.15, 0.6, 0.0], ["lost_book_c", 0.05, 0.12, 0.6, -35.0]],
		"suelo": ["ss_rubble_01", "lost_candle_a", "ss_stone_02", "hojas_caidas", "lost_book_c", "shd_mossy_grass_01"], "isla_extra": [VI_CAJAS, VI_BARRILES, VI_ESCOMBRO, VI_MUNON], "p_franja": 0.7, "p_muro": 0.3, "p_suelo": 0.45},
	# almacén de la cárcel: cajas, barriles y sacos (sin texto propio en el PPTX; da masa a las salas de relleno grandes)
	"almacen": {"franja": ["lost_box_a", "lost_barrel_a", "sh_caja_cerrada", "lost_bag_a", "sh_barril", "lost_box_c", "tinaja_ruina", "lost_bag_c"], "muro": ["farol", "ganchos"],
		"isla": [["lost_box_a", -0.3, 0.0, 0.0, 10.0], ["lost_box_c", 0.32, 0.05, 0.0, -15.0], ["lost_box_a", 0.0, 0.0, 0.54, 40.0], ["lost_barrel_a", 0.05, 0.6, 0.0, 0.0]],
		"suelo": ["lost_brokenbox_a", "jarron_roto", "ss_rubble_02", "ss_stone_02", "hojas_caidas"], "isla_extra": [VI_CAJAS, VI_BARRILES, VI_SACOS, VI_TINAJAS], "p_franja": 0.8, "p_muro": 0.2, "p_suelo": 0.45},
	# diapositivas 68-70: hierba alta, musgo y arbustos, un pozo de piedra rodeado de losas con espirales y un árbol joven de Giamonios
	"patio": {"franja": ["sh_arbusto_1", "sh_arbusto_1", "tinaja_ruina"], "muro": ["estandarte", "farol"],
		"isla": [["pila_ofrenda", 0.0, 0.0, 0.0, 0.0]], "suelo": ["shd_mossy_grass_01", "shd_grass_02", "shd_clover_01", "shd_fern_01", "shd_grass_02", "raices_musgo"], "isla_extra": [VI_ARBUSTO, VI_ARBUSTO, VI_ESCOMBRO, VI_MUNON],
		"p_franja": 0.5, "p_muro": 0.2, "p_suelo": 0.8},
	# la sala del tesoro: arcón, cofrecillo, velas y monedas
	"tesoro": {"franja": ["sh_arcon", "fe_chest01", "lost_box_c"], "muro": ["estandarte", "farol", "estandarte"], "isla": [],
		"suelo": ["lost_candle_c", "lost_candle_a", "fe_coin02", "lost_candle_c", "fe_coin02"], "isla_extra": [VI_TINAJAS], "p_franja": 0.7, "p_muro": 0.4, "p_suelo": 0.35},
	# diapositivas 17-18 y 41: el umbral, con los pendones de Gondemunde
	"umbral": {"franja": ["lost_barrel_a", "lost_box_a"], "muro": ["estandarte", "farol", "estandarte"], "isla": [],
		"suelo": ["ss_rubble_01", "raices_musgo", "ss_rubble_02", "hojas_caidas", "shd_mossy_grass_01", "shd_clover_01"], "isla_extra": [VI_ESCOMBRO, VI_BARRILES, VI_MUNON], "p_franja": 0.4, "p_muro": 0.45, "p_suelo": 0.35},
	# diapositivas 43-47: corredores largos, losas levantadas por raíces, soportes de antorcha y grilletes en las paredes
	"corredor": {"franja": ["lost_barrel_a", "lost_bag_c"], "muro": ["farol", "grilletes", "farol", "pintada"], "isla": [],
		"suelo": ["ss_rubble_02", "raices_musgo", "shd_mossy_grass_01", "ss_rubble_02", "hojas_caidas", "ss_stone_02", "shd_clover_01"], "p_franja": 0.12, "p_muro": 0.2, "p_suelo": 0.4},
	# sala de puzle: las paredes y, en el suelo, escombro, hojas y cacharros rotos a dos casillas o más de cualquier pieza (que no se confunda con el puzle).
	# 7/12, Pablo: «mete más densidad en las salas de puzle también»: franja 0,35 → 0,65, muro 0,3 → 0,5, suelo 0,2 → 0,5.
	# 7/12, Pablo: «más variedad de suelo»: matas de musgo (y trébol en corredores y umbral) entre lo del suelo de casi todas las salas.
	"puzle": {"franja": ["lost_barrel_a", "lost_box_a", "lost_bag_a", "sh_tinaja_a"], "muro": ["farol", "grilletes", "estandarte", "pintada"], "isla": [],
		"suelo": ["hojas_caidas", "ss_stone_02", "raices_musgo", "ss_rubble_02", "shd_mossy_grass_01", "raices_musgo", "ss_rubble_01", "lost_brokenbox_a", "jarron_roto", "shd_mossy_grass_01"],
		"p_franja": 0.65, "p_muro": 0.5, "p_suelo": 0.5},
}
## Lo que cuelga: [id, dy (u sobre el suelo), separación a lo largo del muro (para el par de grilletes y la fila de ganchos)].
const VESTIDO_COLGADOS: Dictionary = {"farol": ["sh_farol_pared", 0.45, 0.0], "estandarte": ["estandarte_trisquel", 0.0, 0.0],
	"grilletes": ["sh_cadena", 0.75, 0.32], "ganchos": ["sh_cadena", 0.9, 0.28]}

var _vest_lineas: Array = []
var _vest_usadas: Dictionary = {}         ## casillas `#` que ya llevan algo del vestido (o una pieza del mapa)
var _vest_vedada_baja: Dictionary = {}    ## casillas donde no va ni lo bajo del suelo (los objetos y el entorno de la entrada y la salida)
const VESTIDO_LETRAS_TERRENO: String = "gR"   ## letras de suelo pintado (pasillo, losas del tesoro): no son objetos, se puede vestir encima


## ¿Lleva la casilla una letra de OBJETO (no de suelo pintado)?
func _letra_objeto(c: Vector2i) -> bool:
	return letras.has(c) and not VESTIDO_LETRAS_TERRENO.contains(String(letras[c]))


func _vestir_ruinas() -> void:
	var dens: float = clampf(float(p.get("vestido", 0.0)), 0.0, 3.0)
	if dens <= 0.0 or String(p.get("estilo", "")) != "ruinas":
		return
	_vest_lineas = []
	_vest_usadas = {}
	_vest_faroles = 0
	# Casillas que ya tienen una pieza del mapa (trampas de pared, plantillas con `; ss` / `; atrezo`): ni franja ni muro ahí.
	for l in lineas:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			_vest_usadas[Vector2i(t[3].to_int(), t[4].to_int())] = true
		elif t.size() >= 4 and (t[0] == "ss" or t[0] == "atrezo") and t[2].is_valid_int() and t[3].is_valid_int():
			_vest_usadas[Vector2i(t[2].to_int(), t[3].to_int())] = true
	var vedada: Dictionary = _casillas_vedadas()
	# Para lo BAJO del suelo (se pisa, no tapa nada) basta con no ponerlo encima de un objeto ni junto a la entrada o la salida.
	_vest_vedada_baja = {}
	for o in objetos:
		_vedar(_vest_vedada_baja, o["c"], 1 if ["inicio", "entrada", "salida"].has(String(o["tipo"])) else 0)
	for l in lineas:
		var t2: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t2.size() >= 5 and t2[0] == "pieza" and t2[2] != "zona_recolectables" and t2[3].is_valid_int() and t2[4].is_valid_int():
			_vedar(_vest_vedada_baja, Vector2i(t2[3].to_int(), t2[4].to_int()), 1 if t2[2] == "entrada" or t2[2] == "salida" else 0)
	var dado := RandomNumberGenerator.new()
	var semilla: int = int(p.get("semilla", 0))
	var vivas: Array = _vivas()
	# El patio: la sala corriente más grande (de 5 × 5 o más), una por mapa.
	var patio_id: int = -1
	var mejor_area: int = 29
	for s in vivas:
		var r: Rect2i = s["rect"]
		if ["", "grande", "salida", "combate"].has(String(s["rol"])) and r.size.x >= 5 and r.size.y >= 5 and r.get_area() > mejor_area and not _vacia(int(s["id"])):
			mejor_area = r.get_area()
			patio_id = int(s["id"])
	var en_sala: Dictionary = {}
	_vest_faroles_acceso()          # 7/12: con `luz_objetivo`, un farol con luz junto a cada puerta (antes que los colgados de las salas)
	for s in vivas:
		var tema: String = _tema_vestido(s, patio_id, semilla)
		dado.seed = _h("vestido %d sala %d" % [semilla, int(s["id"])])
		var celdas: Array = _celdas_sala(s)
		for c in celdas:
			en_sala[c] = true
		_vest_columnas(s, tema == "puzle", dado, vedada)
		_vestir_zona(VESTIDO_TEMAS[tema], celdas, dens, dado, vedada, tema != "puzle" and tema != "corredor", tema == "puzle")
	# Los pasillos: el suelo que no es de ninguna sala.
	var pasillo: Array = []
	for i in range(w * h):
		var c := Vector2i(i % w, i / w)
		if g[i] == SUELO and not en_sala.has(c):
			pasillo.append(c)
	dado.seed = _h("vestido %d pasillos" % semilla)
	_vestir_zona(VESTIDO_TEMAS["corredor"], pasillo, dens, dado, vedada, false, false)
	lineas.append("; --- vestido de ruinas (Ciudadela de Gondemunde, 7/12): %d piezas" % _vest_lineas.size())
	lineas.append_array(_vest_lineas)


# =====================================================================================================================
#  Vestido de la cueva (11/12/2026): el aspecto de la Cueva de Terra Fina SIN coordenadas fijas
# =====================================================================================================================
## Pablo (11/12: «Sí, sigue», a la tarjeta «Generador: aspecto de cueva … atado a las salas con nombre»). Con `aspecto_piloto: true` y estilo «cueva» (parámetro
## que NO está en `parametros_defecto()`: los mapas que ya existen salen igual):
##   1 · cada sala recibe un TEMA (`tema=<boca|mina|santuario|cristales|este|setas|charca|galeria>`) en su línea `; zona … nombre=…` (las salas sin zona con nombre,
##       como la galería de una receta, reciben una zona sin rótulo `nombre=sala_<id>`). Regla: inicio y salida → boca; puzle → santuario, salvo cristal/receptor →
##       cristales y vagoneta/mina/barril → mina; tesoro → setas; combate, campamento y jefe → mina; sala libre de CUEVA_MINA_AREA casillas o más → mina; lo demás → galeria.
##       Un nodo de la receta puede forzarlo con `"tema": "…"`.
##   2 · el vestido base de la escena (plantas, piedras, antorchas de pared y de pie, techo de sombra) con las líneas `; atrezo`, `; antorcha` y `; techo` en el propio mapa.
##       Es el port de `tools/vestido_cueva_terra_fina.py` + `vestir()` de `tools/mapa_cueva_terrafina_luz.py` (mismas paletas, grupos y reglas), con el tema de cada casilla
##       sacado del paso 1. Azar con la semilla del mapa (misma semilla = mismo vestido). El guion `laboratorios/piloto_gen/piloto_cueva_gen.gd` lee el tema para sus focos e hitos.
## No se viste: el suelo de un pasillo de una casilla, ni a una casilla de ninguna pieza (puzles, cofres, braseros, salidas…), ni las letras T y S. Las piezas con cuerpo
## grande que atascarían un paso (CUEVA_BLOQUEANTES) solo van en sitios anchos (5 × 5 con 16 casillas de suelo o más).
## 11/12 (recorrido nuevo de Terra Fina): + `obra` = la obra moura enterrada del camino principal (docs/IDENTIDAD_CUEVA_TERRAFINA_2026-12-07.md: «camino = obra, ramal = roca»). Solo se
## pone forzado con `"tema": "obra"` en un nodo de la receta (ninguna regla automática lo elige: los mapas que ya existen no cambian).
const CUEVA_TEMAS: Array[String] = ["boca", "mina", "santuario", "cristales", "este", "setas", "charca", "galeria", "obra"]
const CUEVA_MINA_AREA: int = 64
const CUEVA_U: float = 2.3                 ## lado de la casilla en u
const CUEVA_SEP_ANTORCHA: float = 6.0      ## casillas mínimas entre dos fuegos
const CUEVA_BORDE_ARRIMO: float = 0.18
const CUEVA_GRUPO_ABIERTO: float = 0.35
const CUEVA_ANTORCHA_DESP: float = 0.42
const CUEVA_DIRS: Array = [[0, -1, 0.0], [-1, 0, 90.0], [0, 1, 180.0], [1, 0, 270.0]]     ## pared al N, O, S, E → giro que hace mirar la pieza al lado contrario
const CUEVA_BLOQUEANTES: Array = ["lost_wallgrassclump_a", "lost_wallgrassclump_b", "lost_wallgrassclump_c", "lost_glowingplant_a", "lost_singlecrystal_blue_a"]
## Paletas por tema (las de tools/mapa_cueva_terrafina_luz.py). «id*2» = peso 2. borde = pegado a una pared; borde_bajo = contra la pared SUR (solo cosas bajas);
## centro = piezas grandes donde la sala es ancha; suelo = menudo esparcido; grupos = familias de CUEVA_GRUPOS con su probabilidad.
## 12/12 (Pablo: «intégralo para el bioma cueva y sus niveles»): las seis piezas de Meshy de arte/meshy/pasadizo_cueva (herramientas/separar_pasadizo_cueva.py) entran SUSTITUYENDO una a una
## piezas de pack (así los dados no se mueven y cada mapa conserva su reparto): raices_colgantes por lost_root_c, berrocal_musgo por roca_musgosa, carro_fardos por el tocón de la boca y
## el barril fe de la mina, losas_musgo por lost_flatstone_a y arco_moura_ladrillo (arco ciego contra la pared) por un escombro de la obra.
const CUEVA_PALETAS: Dictionary = {
	"galeria": {
		"borde": ["lost_smallroot_a*2", "lost_smallroot_b*2", "lost_smallroot_c*2", "lost_smallroot_e*2", "raices_colgantes*2", "raices_musgo*2", "musgo_colgante*2",
			"lost_wallgrassclump_a", "lost_wallgrassclump_b", "berrocal_musgo", "pn_fantasyforest_mossyrock_1", "lost_stonearray_c", "estalagmitas_a", "estalagmitas_b",
			"shd_forestrock_01", "shd_forestrock_03", "pn_fantasyforest_tinderfungus_1", "roca_est_1"],
		"borde_bajo": ["piedras", "pn_mountains_pebble1", "lost_groundcover_a", "piedra_est_0", "shd_forestrock_scatter_01", "pn_fantasyforest_smallroot1"],
		"centro": ["lost_stonecolumn_a", "lost_stalagmite_a", "lost_stalagmite_b", "estalagmitas_b", "lost_totemrock_a", "shd_rock_04"],
		"suelo": ["piedra_est_0", "piedra_est_1", "pn_fantasyforest_grassmoss", "lost_groundcover_a", "lost_groundcover_b", "pn_fantasyforest_smallroot1",
			"lost_smallgroundcover", "shd_forestrock_scatter_01"],
		"p_borde": 0.45, "p_centro": 0.10, "p_suelo": 0.16, "grupos": ["raices", "matas", "setas", "helechos"], "p_grupo": 0.30},
	"mina": {
		"borde": ["lost_barrel_a", "lost_barrel_c", "lost_barrel_e", "lost_box_a", "lost_box_c", "lost_box_e", "lost_brokenbox_a", "lost_bag_a", "lost_bag_c",
			"lost_woodsupport", "lost_sidesupport_a", "lost_toolbox", "lost_toolshelf", "lost_pickaxe", "lost_shovel", "lost_dynamite_b", "lost_barrier",
			"lost_ledder", "fe_woodenplanks01", "carro_fardos|escala=0.85"],
		"borde_bajo": ["lost_woodenplank", "lost_rope_a", "lost_brokenparts", "lost_pickaxe", "piedras", "lost_dynamite_a"],
		"centro": ["lost_trolley_c", "lost_brokenrail_a", "lost_brokenrail_b"],
		"suelo": ["lost_brokenparts", "piedra_est_0", "lost_dynamite_a", "pn_mountains_pebble1", "lost_rope_b"],
		"p_borde": 0.55, "p_centro": 0.15, "p_suelo": 0.12, "grupos": ["matas"], "p_grupo": 0.08},
	"charca": {
		"borde": ["lost_crystal_blue_b", "lost_crystal_blue_c", "lost_singlecrystal_blue_a", "lost_singlecrystal_blue_b", "rocas_salpicadura", "alga_cueva",
			"lost_glowingplant_a", "lost_glowingplant_b", "lost_glowingplant_c", "lost_wallgrassclump_c", "lost_hex_f", "roca_cristal", "pn_islands_boulder_8"],
		"borde_bajo": ["lost_smallcrystals", "lost_singlecrystal_blue_d", "lost_hex_f", "rocas_pequenas"],
		"centro": ["lost_hex_e", "lost_hex_c", "roca_cristal"],
		"suelo": ["lost_smallcrystals", "esquirla_cristal", "lost_singlecrystal_blue_c", "piedra_est_1"],
		"p_borde": 0.45, "p_centro": 0.12, "p_suelo": 0.14, "grupos": ["brillantes", "matas"], "p_grupo": 0.30},
	"setas": {
		"borde": ["setas_azules", "setas_rojas", "setas_marrones", "lost_largemushrooms_a", "lost_largemushrooms_c", "lost_middlemushrooms_a",
			"lost_middlemushrooms_b", "pn_fantasyforest_tinderfungus_1", "pn_fantasyforest_tinderfungus_2", "pn_fantasyforest_mushroomsstack_1",
			"pn_fantasyforest_mushroomsstack_3", "lost_smallmushrooms_a", "pn_fantasyforest_ivyheart01", "pn_fantasyforest_ivyheart05", "musgo_colgante",
			"lost_glowingplant_b"],
		"borde_bajo": ["lost_groundmushrooms_a", "lost_groundmushrooms_b", "lost_smallmushrooms_a", "lost_smallmushrooms_c", "pn_fantasyforest_smallmushroom_1",
			"lost_spiral_plant"],
		"centro": ["lost_largemushrooms_b", "lost_largemushrooms_a", "setas_rojas", "pn_fantasyforest_mossyrock_3"],
		"suelo": ["lost_groundmushrooms_b", "lost_smallmushrooms_c", "pn_fantasyforest_grassmoss", "lost_violetflowercluster", "lost_smallmushrooms_b"],
		"p_borde": 0.55, "p_centro": 0.15, "p_suelo": 0.22, "grupos": ["setas", "setas_azules", "brillantes"], "p_grupo": 0.40},
	"santuario": {
		"borde": ["lost_totemrock_a", "lost_totemrock_b", "lost_totemrock_c", "lost_stonearray_c", "lost_totemstone_b", "shd_animalskull_02",
			"lost_wallgrassclump_b", "pn_fantasyforest_ivyheart01", "lost_calca_symbol_a*2", "lost_calca_symbol_b*2", "lost_calca_symbol_c*2", "lost_calca_symbol_d*2"],
		"borde_bajo": ["shd_animalskull_01", "piedras", "lost_groundcover_b"],
		"centro": ["lost_totemrock_b", "lost_stonecolumn_a"],
		"suelo": ["piedra_est_0", "shd_forestrock_scatter_01", "lost_groundcover_b"],
		"p_borde": 0.5, "p_centro": 0.10, "p_suelo": 0.10, "grupos": ["matas"], "p_grupo": 0.15},
	"este": {
		"borde": ["raices_colgantes", "lost_root_d", "lost_smallroot_a", "lost_smallroot_d", "raices_musgo", "berrocal_musgo", "pn_fantasyforest_mossyrock_2",
			"lost_stonearray_c", "lost_crystal_red_a", "lost_crystal_red_c", "lost_singlecrystal_red_a", "shd_forestrock_03", "estalagmitas_a"],
		"borde_bajo": ["piedras", "lost_singlecrystal_red_b", "pn_fantasyforest_smallroot1", "shd_forestrock_scatter_01"],
		"centro": ["lost_stalagmite_b", "lost_stonearray_b", "pn_fantasyforest_mossyrock_4", "roca_est_0"],
		"suelo": ["piedra_est_1", "lost_groundcover_a", "lost_singlecrystal_red_b"],
		"p_borde": 0.45, "p_centro": 0.10, "p_suelo": 0.14, "grupos": ["raices", "matas", "setas"], "p_grupo": 0.30},
	"cristales": {
		"borde": ["lost_hex_c", "lost_hex_d", "lost_crystal_blue_b", "lost_crystal_red_a", "lost_singlecrystal_blue_a", "lost_singlecrystal_red_a", "lost_hex_b"],
		"borde_bajo": ["lost_hex_f", "lost_smallcrystals"],
		"centro": ["lost_hex_e", "lost_hex_a"],
		"suelo": ["lost_smallcrystals", "esquirla_cristal", "lost_singlecrystal_blue_d"],
		"p_borde": 0.5, "p_centro": 0.12, "p_suelo": 0.15, "grupos": ["brillantes"], "p_grupo": 0.20},
	"boca": {
		"borde": ["lost_fern_a", "shd_fern_01", "pn_fantasyforest_largefern1", "pn_fantasyforest_largefern3", "helechos_cueva", "lost_wallgrassclump_a",
			"lost_bush", "carro_fardos|escala=0.85", "lost_smallroot_b", "pn_fantasyforest_ivyheart05", "tronco_musgoso", "berrocal_musgo"],
		"borde_bajo": ["shd_mossy_grass_01", "lost_clover_cluster", "pn_fantasyforest_deadleaves1", "lost_roundleaf_cluster", "shd_branches_01"],
		"centro": ["pn_fantasyforest_mossyrock_2"],
		"suelo": ["shd_mossy_grass_01", "pn_fantasyforest_deadleaves1", "lost_clover_cluster", "pn_fantasyforest_grassmoss", "lost_flowers_a"],
		"p_borde": 0.6, "p_centro": 0.1, "p_suelo": 0.3, "grupos": ["helechos", "matas", "helechos"], "p_grupo": 0.45},
	# 11/12: la OBRA MOURA enterrada (camino principal del recorrido de Terra Fina). Una entrada puede llevar opciones de la línea `; atrezo` tras una «|»
	# (`id|escala=0.35 dy=-0.40 sin_cuerpo=si`; el peso, tras el «*»). Todo `sin_cuerpo=si` (solo aspecto: no cambia por dónde se pasa) salvo la columna de `centro`, que solo va en
	# sitios anchos (como el resto de piezas con cuerpo). Escalas UNIFORMES (las de la sala del rostro: losas 0,35 hundidas, piedras 0,13-0,16, hiedra y pilares a 1).
	# Losas = el «suelo de ruina» del camino (el suelo base no cambia por zona: el enlosado es atrezo hundido); con raíces y matas de la cueva mezcladas.
	"obra": {
		"borde": ["ss_pillar_01_dmg|escala=1.0 sin_cuerpo=si*2", "ss_pillar_02|escala=1.0 sin_cuerpo=si*2", "ss_rubble_01|escala=1.5 sin_cuerpo=si*2", "arco_moura_ladrillo|escala=0.8 sin_cuerpo=si",
			"lost_stonearray_c|escala=0.16 dy=-0.03 sin_cuerpo=si*2", "lost_calca_symbol_a*2", "lost_calca_symbol_b*2", "lost_calca_symbol_c*2", "lost_calca_symbol_d*2",
			"lost_smallroot_a", "lost_smallroot_c", "raices_musgo", "lost_wallgrassclump_b"],
		"borde_bajo": ["ss_rubble_01|escala=1.3 sin_cuerpo=si*2", "lost_stonearray_c|escala=0.13 dy=-0.03 sin_cuerpo=si*2", "piedras", "lost_groundcover_b"],
		"centro": ["lost_stonecolumn_a", "ss_pillar_01_dmg|escala=1.1 sin_cuerpo=si", "ss_pillar_02|escala=1.1 sin_cuerpo=si"],
		"suelo": ["losas_musgo|dy=-0.05 sin_cuerpo=si*3", "lost_flatstone_b|escala=0.35 dy=-0.60 sin_cuerpo=si*3", "lost_stonearray_c|escala=0.13 dy=-0.03 sin_cuerpo=si",
			"ss_rubble_01|escala=1.2 sin_cuerpo=si", "lost_groundcover_b", "pn_fantasyforest_grassmoss"],
		"p_borde": 0.5, "p_centro": 0.12, "p_suelo": 0.35, "grupos": ["matas", "raices"], "p_grupo": 0.12},
}
## Familias de plantas para los GRUPOS (cada grupo usa una sola).
const CUEVA_GRUPOS: Dictionary = {
	"helechos": ["lost_fern_a", "helechos_cueva", "shd_fern_01", "pn_fantasyforest_largefern1", "pn_fantasyforest_largefern3"],
	"setas": ["lost_largemushrooms_a", "lost_largemushrooms_c", "lost_middlemushrooms_a", "lost_middlemushrooms_b", "lost_smallmushrooms_a",
		"lost_smallmushrooms_b", "lost_smallmushrooms_c", "lost_groundmushrooms_a", "setas_marrones", "pn_fantasyforest_mushroomsstack_1"],
	"setas_azules": ["setas_azules", "lost_smallmushrooms_a", "lost_smallmushrooms_b", "lost_groundmushrooms_b", "pn_fantasyforest_tinderfungus_1"],
	"matas": ["lost_wallgrassclump_a", "lost_wallgrassclump_b", "lost_wallgrassclump_c", "lost_roundleaf_cluster", "lost_clover_cluster",
		"shd_mossy_grass_01", "pn_fantasyforest_grassmoss"],
	"brillantes": ["lost_glowingplant_a", "lost_glowingplant_b", "lost_glowingplant_c", "lost_spiral_plant", "lost_violetflowercluster"],
	"raices": ["lost_smallroot_a", "lost_smallroot_b", "lost_smallroot_c", "lost_smallroot_e", "raices_musgo", "pn_fantasyforest_smallroot1"],
}

var cueva_cuenta: Dictionary = {}          ## tema → casillas, y piezas por id, del último `_vestir_cueva` (para las pruebas y el informe)
## 11/12 · RETOQUES DEL VESTIDO (Pablo: «Sí, sigue», tarjeta «Generador: ver y retocar el vestido (atrezo y antorchas) desde la herramienta»). Claves de los
## parámetros que NO están en `parametros_defecto()` (sin ellas el vestido sale igual, y los mapas que ya existen no cambian):
##   `vestido_quitado` ([id, …]): piezas del vestido que no se ponen.
##   `vestido_movido` ({id: [x, y]}): piezas llevadas a otra casilla de suelo libre (con el mismo giro y desplazamiento). Una antorcha de pared no se mueve.
##   `sin_vestir` (["x,y", …]): casillas sin vestido: se quita lo que el generador ponga en ellas (atrezo y antorchas), aunque cambie la tirada. No gasta dados.
## El id de una pieza es «x,y:pieza» (la casilla donde la puso el generador; «#k» si hay varias iguales en la casilla): con un dado por casilla para el relleno
## y por sala para las antorchas, no cambia mientras no cambie lo que la rodea. Lo que no se puede aplicar va a `huerfanos` con tipo «vestido» (clave = id, `que` = quitar o mover, `a` = la casilla pedida).
## La interfaz lee `vestido` del resultado de `generar`: [{id, pid, c, de, antorcha ("", "pared" o "pie"), quitado}].
const VESTIDO_RETOQUES: Array[String] = ["vestido_quitado", "vestido_movido", "sin_vestir"]
var vestido_hecho: Array = []


## Una clave de los parámetros que es una lista (vacía si no está o no es una lista).
func _lista_p(k: String) -> Array:
	var v: Variant = p.get(k, [])
	return v if v is Array else []


## «x,y» → casilla ((-1, -1) si no se entiende).
static func _casilla_txt(t: String) -> Vector2i:
	var xy: PackedStringArray = t.split(",")
	if xy.size() != 2 or not xy[0].strip_edges().is_valid_int() or not xy[1].strip_edges().is_valid_int():
		return Vector2i(-1, -1)
	return Vector2i(xy[0].strip_edges().to_int(), xy[1].strip_edges().to_int())


func _aspecto_cueva() -> bool:
	return bool(p.get("aspecto_piloto", false)) and String(p.get("estilo", "")) == "cueva"


## El tema de una sala (ver la cabecera de esta sección).
func _tema_cueva(s: Dictionary) -> String:
	var nodo_id: String = String(s.get("nodo", ""))
	if nodo_id != "" and not _rec.is_empty():
		for nd in _rec.get("nodos", []):
			if String(nd["id"]) == nodo_id:
				var forzado: String = String(nd.get("tema", "")).strip_edges()
				if CUEVA_TEMAS.has(forzado):
					return forzado
				# 11/12: el camino principal de la receta es de obra (menos la boca, la salida y el jefe, que tienen el suyo); los ramales, el tema de siempre
				if String(nd.get("camino", "")) == "principal" and not ["inicio", "salida", "jefe", "pasillo"].has(String(nd["tipo"])):
					return "obra"
				break
	var rol: String = String(s.get("rol", ""))
	if rol == "inicio" or rol == "salida":
		return "boca"
	if rol == "tesoro":
		return "setas"
	var cat: String = String(s.get("catalogo", "")).to_lower()
	if rol == "puzle" or cat != "":
		if cat.contains("cristal") or cat.contains("receptor"):
			return "cristales"
		if cat.contains("vagoneta") or cat.contains("mina") or cat.contains("barril"):
			return "mina"
		return "santuario"
	if rol == "combate" or rol == "campamento" or rol == "jefe":
		return "mina"
	return "mina" if (s["rect"] as Rect2i).get_area() >= CUEVA_MINA_AREA else "galeria"


func _cv_elegir(lista: Array, dado: RandomNumberGenerator) -> String:
	var total: float = 0.0
	for e in lista:
		total += float(String(e).get_slice("*", 1)) if String(e).contains("*") else 1.0
	var r: float = dado.randf() * total
	for e in lista:
		r -= float(String(e).get_slice("*", 1)) if String(e).contains("*") else 1.0
		if r <= 0.0:
			return String(e).get_slice("*", 0)
	return String(lista[lista.size() - 1]).get_slice("*", 0)


func _vestir_cueva() -> void:
	cueva_cuenta = {}
	vestido_hecho = []
	if not _aspecto_cueva():
		return
	var semilla: int = int(p.get("semilla", 0))
	# --- 1 · El tema de cada sala, en su línea `; zona` (o en una zona nueva sin rótulo) ---
	var vivas: Array = _vivas().filter(func(s: Dictionary) -> bool: return not bool(s.get("pasillo", false)))
	var existentes: Dictionary = {}                   # «x0,y0..x1,y1» → índice de su línea `; zona … nombre=`
	for i in range(lineas.size()):
		var lz: String = lineas[i]
		if lz.begins_with("; zona ") and lz.contains(" nombre="):
			existentes[lz.split(" ", false)[2]] = i
	var nuevas: PackedStringArray = PackedStringArray()
	var tema_de: Dictionary = {}                      # casilla → tema (la última declarada manda, como en Zonas3D)
	var grupo_de: Dictionary = {}                     # 11/12: casilla → clave de su dado (el rectángulo de su sala; ver `dado_de` más abajo)
	var orden_grupos: Array = []
	for s in vivas:
		var r: Rect2i = s["rect"]
		var tema: String = _tema_cueva(s)
		var clave: String = "%d,%d..%d,%d" % [r.position.x, r.position.y, r.end.x - 1, r.end.y - 1]
		if existentes.has(clave):
			var k: int = int(existentes[clave])
			if not String(lineas[k]).contains(" tema="):
				lineas[k] = String(lineas[k]) + " tema=" + tema
		else:
			nuevas.append("; zona %s %s mezcla=0.5 nombre=sala_%d tema=%s" % [clave, String(p["luz"]), int(s["id"]), tema])
		orden_grupos.append(clave)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				tema_de[Vector2i(x, y)] = tema
				grupo_de[Vector2i(x, y)] = clave
	lineas.append_array(nuevas)
	# --- 2 · El vestido ---
	var rej: Array = []                               # filas del plano
	var hueco: Dictionary = {}
	for c in precipicio:
		hueco[c] = true
	for y in range(h):
		var fila: String = ""
		for x in range(w):
			fila += " " if hueco.has(Vector2i(x, y)) else String(letras.get(Vector2i(x, y), LETRA[g[y * w + x]]))
		rej.append(fila)
	var L: Callable = func(x: int, y: int) -> String: return String(rej[y])[x] if x >= 0 and y >= 0 and x < w and y < h else "#"
	var suelo: Callable = func(x: int, y: int) -> bool: return ".gTSWAGR".contains(L.call(x, y))
	var libre: Callable = func(x: int, y: int) -> bool: return ".g".contains(L.call(x, y))
	var ocup0: Dictionary = {}                        # casillas de piezas y letras
	var braseros: Array = []
	for o in objetos:
		ocup0[o["c"]] = true
	for l in lineas:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] != "zona_recolectables" and t[3].is_valid_int() and t[4].is_valid_int():
			var cp := Vector2i(t[3].to_int(), t[4].to_int())
			ocup0[cp] = true
			if t[2] == "brasero":
				braseros.append(cp)
			for kk in range(5, t.size()):
				if String(t[kk]).begins_with("celdas="):
					for par in String(t[kk]).substr(7).split(" ", false)[0].split(";", false):
						var xy: PackedStringArray = String(par).split(",", false)
						if xy.size() == 2 and xy[0].is_valid_int() and xy[1].is_valid_int():
							ocup0[Vector2i(xy[0].to_int(), xy[1].to_int())] = true
		elif t.size() >= 4 and (t[0] == "atrezo" or t[0] == "ss") and t[2].is_valid_int() and t[3].is_valid_int():
			ocup0[Vector2i(t[2].to_int(), t[3].to_int())] = true
		elif t.size() >= 4 and t[0] == "antorcha" and t[2].is_valid_int() and t[3].is_valid_int():
			ocup0[Vector2i(t[2].to_int(), t[3].to_int())] = true
	var fuegos: Array = []
	for y in range(h):
		for x in range(w):
			var ch: String = L.call(x, y)
			if ch == "T" or ch == "S":
				ocup0[Vector2i(x, y)] = true
				if ch == "T":
					fuegos.append(Vector2i(x, y))
			elif bool(suelo.call(x, y)) and ((not bool(suelo.call(x - 1, y)) and not bool(suelo.call(x + 1, y))) or (not bool(suelo.call(x, y - 1)) and not bool(suelo.call(x, y + 1)))):
				ocup0[Vector2i(x, y)] = true                                  # pasillo de una casilla: no se viste
	fuegos.append_array(braseros)
	var ocupadas: Dictionary = {}
	for c in ocup0:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				ocupadas[(c as Vector2i) + Vector2i(dx, dy)] = true
	# 11/12 (recorrido nuevo de Terra Fina): dentro de un LUGAR ÚNICO no se viste: su atrezo (`; atrezo`, farol, losas) ya viene compuesto a mano en su plantilla.
	# Su marco entero (el recorte más el anillo de pared) queda fuera del relleno y de las antorchas. Sin lugares no hace nada.
	for lp in lugares_puestos:
		var marco: Rect2i = lp["marco"]
		for y in range(marco.position.y, marco.end.y):
			for x in range(marco.position.x, marco.end.x):
				ocupadas[Vector2i(x, y)] = true
	var paletas: Dictionary = {}
	for k in CUEVA_PALETAS:
		var pal: Dictionary = (CUEVA_PALETAS[k] as Dictionary).duplicate()
		pal["p_borde"] = minf(0.85, float(pal["p_borde"]) + 0.2)            # más densidad junto a las paredes
		pal["p_suelo"] = float(pal["p_suelo"]) + 0.1
		paletas[k] = pal
	# 11/12 (Pablo: «Sí, empieza», tarjeta «Generador: el vestido de cueva se rebaraja entero con cualquier retoque»): UN DADO POR SALA, como el resto de etapas
	# con v2. Antes un solo dado recorría el mapa entero: pintar un muro o mover una pieza cambiaba TODO el atrezo y las antorchas que venían detrás. Ahora cada
	# sala (clave = su rectángulo, que no depende del orden de las salas) tiene un dado para las antorchas y otro para el relleno; lo que no es de ninguna sala
	# (pasillos anchos, recodos) va por bloques de 8 × 8. Un retoque solo cambia su sala; como mucho, una antorcha o una pieza grande pegada al borde de la
	# sala vecina (la separación entre fuegos y el hueco de las piezas de centro cruzan el borde).
	# 11/12, después (retoques del vestido): el RELLENO va con un dado por CASILLA (las antorchas siguen por sala, porque se reparten barajando la sala). Así,
	# mover una pieza o pintar un muro solo cambia el relleno de las casillas que la rodean, no el de toda la sala.
	var dados: Dictionary = {}
	var clave_de: Callable = func(c: Vector2i) -> String:
		return String(grupo_de[c]) if grupo_de.has(c) else "b%d,%d" % [floori(c.x / 8.0), floori(c.y / 8.0)]
	var dado_de: Callable = func(c: Vector2i, etapa: String) -> RandomNumberGenerator:
		var k: String = etapa + " " + (("%d,%d" % [c.x, c.y]) if etapa == "relleno" else String(clave_de.call(c)))
		if not dados.has(k):
			var nd := RandomNumberGenerator.new()
			nd.seed = _h("vestido cueva %d %s" % [semilla, k])
			dados[k] = nd
		return dados[k]
	var out: Array = []
	var cuenta: Dictionary = {}
	# 11/12: cada pieza del vestido con su ID ESTABLE («x,y:pieza», «#k» si se repite en la casilla) y su línea por partes, para poder quitarla o moverla
	# después (`VESTIDO_RETOQUES`) sin cambiar nada más.
	var piezas_v: Array = []
	var n_id: Dictionary = {}
	var anotar: Callable = func(pid: String, c: Vector2i, pre: String, suf: String, antorcha: String) -> void:
		var base: String = "%d,%d:%s" % [c.x, c.y, pid]
		var k: int = int(n_id.get(base, 0))
		n_id[base] = k + 1
		piezas_v.append({"id": base + ("" if k == 0 else "#%d" % k), "pid": pid, "c": c, "de": c, "pre": pre, "suf": suf, "i": out.size(), "antorcha": antorcha})
		out.append("%s%d %d%s" % [pre, c.x, c.y, suf])
	var anch: Callable = func(x: int, y: int) -> int:
		var n: int = 0
		for j in range(-2, 3):
			for i in range(-2, 3):
				if bool(suelo.call(x + i, y + j)):
					n += 1
		return n
	var poner: Callable = func(pid: String, x: int, y: int, giro: float, dx: float, dz: float, con_desp: bool) -> void:
		var opciones: String = ""
		if pid.contains("|"):                                                # 11/12: opciones de la línea `; atrezo` (solo el tema `obra`)
			opciones = " " + pid.get_slice("|", 1)
			pid = pid.get_slice("|", 0)
		if CUEVA_BLOQUEANTES.has(pid) and int(anch.call(x, y)) < 16:
			return                                                           # con cuerpo grande: solo en sitios anchos
		# 16/12 (Pablo, playtest de Terra Fina: «no se puede acceder al cofre, las colisiones están por grid»): una roca de borde (lost_stonearray_c)
		# metía su cuerpo convexo en un pasillo de una casilla. Las paredes ya son sólidas por casillas: el vestido es solo aspecto salvo los bloqueantes.
		if not CUEVA_BLOQUEANTES.has(pid) and not opciones.contains("sin_cuerpo"):
			opciones += " sin_cuerpo=si"
		var extra: String = (" giro=%.2f dx=%.2f dz=%.2f" % [giro, dx, dz]) if con_desp else (" giro=%.2f" % giro)
		anotar.call(pid, Vector2i(x, y), "; atrezo %s " % pid, extra + opciones, "")
		cuenta[pid] = int(cuenta.get(pid, 0)) + 1
	var tabique: Callable = func(x: int, y: int) -> bool:
		return (bool(suelo.call(x + 1, y)) and bool(suelo.call(x - 1, y))) or (bool(suelo.call(x, y + 1)) and bool(suelo.call(x, y - 1)))
	# 12/12 (piezas de Meshy del pasadizo): cada SALIDA lleva su arco contra la pared que tiene al lado. La que va a un bosque, el arco de peñas con musgo; las demás
	# (el pueblo, otro tramo de túnel), el arco de ladrillo de los Mouros. Solo aspecto (`sin_cuerpo=si`) y sin dados: el resto del vestido no cambia.
	for l_sal in lineas:
		var ts: PackedStringArray = String(l_sal).substr(1).strip_edges().split(" ", false)
		if ts.size() >= 5 and ts[0] == "pieza" and ts[2] == "salida" and ts[3].is_valid_int() and ts[4].is_valid_int():
			var cs := Vector2i(ts[3].to_int(), ts[4].to_int())
			for d_sal in CUEVA_DIRS:
				if not bool(suelo.call(cs.x + int(d_sal[0]), cs.y + int(d_sal[1]))):
					var arco: String = "arco_penas_musgo" if String(l_sal).to_lower().contains("bosque") else "arco_moura_ladrillo"
					anotar.call(arco, cs, "; atrezo %s " % arco, " giro=%.2f dx=%.2f dz=%.2f sin_cuerpo=si" % [float(d_sal[2]), float(d_sal[0]) * 0.9, float(d_sal[1]) * 0.9], "")
					cuenta[arco] = int(cuenta.get(arco, 0)) + 1
					break
	# Antorchas: primero de pared (pared norte, este u oeste GRUESA: la sur queda de espaldas a la cámara y los tabiques son finos), luego de pie donde aún falte luz.
	out.append("; -- antorchas (las monta escenas/cueva_terrafina_luz.gd con PiezaFuego3D: antorcha_pared / antorcha_pie)")
	var celdas_por: Dictionary = {}                   # clave del dado → sus casillas candidatas
	for y in range(h):
		for x in range(w):
			if bool(libre.call(x, y)) and not ocupadas.has(Vector2i(x, y)):
				var kc: String = clave_de.call(Vector2i(x, y))
				if not celdas_por.has(kc):
					celdas_por[kc] = []
					if not orden_grupos.has(kc):
						orden_grupos.append(kc)           # los bloques sueltos, detrás de las salas, en orden de lectura
				(celdas_por[kc] as Array).append(Vector2i(x, y))
	var celdas: Array = []                            # sala a sala (cada una barajada con su dado), en el orden de las salas
	for kc in orden_grupos:
		if celdas_por.has(kc):
			var lc: Array = celdas_por[kc]
			_barajar_con(lc, dado_de.call(lc[0], "antorchas"))
			celdas.append_array(lc)
	var n_ant: Dictionary = {"pared": 0, "pie": 0}
	for pasada in ["pared", "pie"]:
		for c in celdas:
			var x: int = c.x
			var y: int = c.y
			if ocupadas.has(c):
				continue
			var cerca: bool = false
			for f in fuegos:
				if float((x - f.x) * (x - f.x) + (y - f.y) * (y - f.y)) < CUEVA_SEP_ANTORCHA * CUEVA_SEP_ANTORCHA:
					cerca = true
					break
			if cerca:
				continue
			if pasada == "pared":
				var elegida: Array = []
				for d in CUEVA_DIRS:
					if int(d[1]) != 1 and L.call(x + int(d[0]), y + int(d[1])) == "#" and not bool(tabique.call(x + int(d[0]), y + int(d[1]))):
						elegida = d
						break
				if elegida.is_empty():
					continue
				anotar.call("antorcha_pared", c, "; antorcha pared ", " giro=%.0f dx=%.2f dz=%.2f" % [float(elegida[2]), float(elegida[0]) * CUEVA_ANTORCHA_DESP * CUEVA_U, float(elegida[1]) * CUEVA_ANTORCHA_DESP * CUEVA_U], "pared")
			else:
				var llenas: int = 0
				for j in range(-1, 2):
					for i in range(-1, 2):
						if bool(suelo.call(x + i, y + j)):
							llenas += 1
				if llenas < 9:
					continue
				anotar.call("antorcha_pie", c, "; antorcha pie ", " giro=%.0f" % (dado_de.call(c, "antorchas") as RandomNumberGenerator).randf_range(0.0, 360.0), "pie")
			fuegos.append(c)
			n_ant[pasada] = int(n_ant[pasada]) + 1
			for j in range(-1, 2):
				for i in range(-1, 2):
					ocupadas[Vector2i(x + i, y + j)] = true
	out.append("; -- relleno por reglas (grupos de plantas, borde, centro, suelo)")
	for y in range(h):
		for x in range(w):
			var c2 := Vector2i(x, y)
			if not bool(libre.call(x, y)) or ocupadas.has(c2):
				continue
			var dado: RandomNumberGenerator = dado_de.call(c2, "relleno")      # 11/12: el dado de la sala de esta casilla
			var tema2: String = String(tema_de.get(c2, "galeria"))
			var pal2: Dictionary = paletas[tema2]
			var paredes: Array = []
			for d in CUEVA_DIRS:
				if not bool(suelo.call(x + int(d[0]), y + int(d[1]))) and L.call(x + int(d[0]), y + int(d[1])) == "#":
					paredes.append(d)
			var anchura: int = int(anch.call(x, y))
			# Grupo de plantas de una misma familia, pegado a la pared: 3-6 piezas repartidas por la casilla y las vecinas de suelo.
			if not paredes.is_empty() and dado.randf() < float(pal2["p_grupo"]):
				var fam: Array = CUEVA_GRUPOS[(pal2["grupos"] as Array)[dado.randi() % (pal2["grupos"] as Array).size()]]
				var dp: Array = paredes[0]
				for _k in range(dado.randi_range(3, 6)):
					var ox: float = dado.randf_range(-1.3, 1.3) + float(dp[0]) * CUEVA_BORDE_ARRIMO * CUEVA_U
					var oz: float = dado.randf_range(-1.3, 1.3) + float(dp[1]) * CUEVA_BORDE_ARRIMO * CUEVA_U
					var cx: int = x + int(round(ox / CUEVA_U))
					var cy: int = y + int(round(oz / CUEVA_U))
					if not bool(suelo.call(cx, cy)) and not (cx == x + int(dp[0]) and cy == y + int(dp[1])):
						continue
					poner.call(String(fam[dado.randi() % fam.size()]), x, y, dado.randf_range(0.0, 360.0), ox, oz, true)
				ocupadas[c2] = true
				continue
			if not paredes.is_empty() and dado.randf() < float(pal2["p_borde"]):
				var dq: Array = paredes[0]
				var lista: Array = pal2["borde_bajo"] if int(dq[1]) == 1 else pal2["borde"]     # contra la pared sur, solo cosas bajas (no tapan a la jugadora)
				var hondo: float = CUEVA_BORDE_ARRIMO + (0.35 if bool(tabique.call(x + int(dq[0]), y + int(dq[1]))) else 0.0)
				var pid: String = _cv_elegir(lista, dado)
				poner.call(pid, x, y, float(dq[2]) + dado.randf_range(-25.0, 25.0), float(dq[0]) * hondo * CUEVA_U + dado.randf_range(-0.3, 0.3), float(dq[1]) * hondo * CUEVA_U + dado.randf_range(-0.3, 0.3), true)
				continue
			# Grupo de plantas en suelo abierto (más densidad sin tapar el paso: son plantas bajas, sin cuerpo).
			if paredes.is_empty() and anchura >= 18 and dado.randf() < float(pal2["p_grupo"]) * CUEVA_GRUPO_ABIERTO:
				var fam2: Array = CUEVA_GRUPOS[(pal2["grupos"] as Array)[dado.randi() % (pal2["grupos"] as Array).size()]]
				for _k2 in range(dado.randi_range(3, 5)):
					poner.call(String(fam2[dado.randi() % fam2.size()]), x, y, dado.randf_range(0.0, 360.0), dado.randf_range(-1.0, 1.0), dado.randf_range(-1.0, 1.0), true)
				ocupadas[c2] = true
				continue
			if paredes.is_empty() and anchura >= 23 and dado.randf() < float(pal2["p_centro"]):
				poner.call(_cv_elegir(pal2["centro"], dado), x, y, dado.randf_range(0.0, 360.0), 0.0, 0.0, false)
				for j in range(-1, 2):
					for i in range(-1, 2):
						ocupadas[Vector2i(x + i, y + j)] = true
				continue
			if dado.randf() < float(pal2["p_suelo"]):
				poner.call(_cv_elegir(pal2["suelo"], dado), x, y, dado.randf_range(0.0, 360.0), dado.randf_range(-0.7, 0.7), dado.randf_range(-0.7, 0.7), true)
	# --- 3 · Los retoques del vestido (`VESTIDO_RETOQUES`): quitar y mover piezas por su id. Lo que no se puede aplicar va a `huerfanos` (tipo «vestido»). ---
	var por_id: Dictionary = {}
	for pv in piezas_v:
		por_id[String(pv["id"])] = pv
	# Casillas «sin vestir»: se quita lo que el generador puso en ellas (no gasta dados: no cambia nada más). Esas piezas no salen ni en la capa de la herramienta.
	var sin_v: Dictionary = {}
	for cv in _lista_p("sin_vestir"):
		var cs: Vector2i = _casilla_txt(String(cv))
		if cs.x >= 0:
			sin_v[cs] = true
	var quitar_pieza: Callable = func(pq: Dictionary) -> void:
		out[int(pq["i"])] = ""
		if String(pq["antorcha"]) != "":
			n_ant[String(pq["antorcha"])] = int(n_ant[String(pq["antorcha"])]) - 1
		else:
			cuenta[String(pq["pid"])] = int(cuenta[String(pq["pid"])]) - 1
			if int(cuenta[String(pq["pid"])]) <= 0:
				cuenta.erase(String(pq["pid"]))
	for pv in piezas_v:
		if sin_v.has(pv["de"]):
			pv["sin_vestir"] = true
			quitar_pieza.call(pv)
	for idq in _lista_p("vestido_quitado"):
		var pq: Dictionary = por_id.get(String(idq), {})
		if pq.is_empty():
			huerfanos.append({"tipo": "vestido", "clave": String(idq), "que": "quitar", "motivo": "esa pieza del vestido ya no está (lo de su alrededor ha cambiado)"})
			continue
		if bool(pq.get("sin_vestir", false)) or bool(pq.get("quitado", false)):
			continue
		pq["quitado"] = true
		quitar_pieza.call(pq)
	var movs: Variant = p.get("vestido_movido", {})
	if movs is Dictionary:
		for idm in movs:
			var a_v: Variant = movs[idm]
			var a: Vector2i = Vector2i(int(a_v[0]), int(a_v[1])) if a_v is Array and (a_v as Array).size() >= 2 else Vector2i(-1, -1)
			var pm: Dictionary = por_id.get(String(idm), {})
			var motivo: String = ""
			if pm.is_empty():
				motivo = "esa pieza del vestido ya no está (lo de su alrededor ha cambiado)"
			elif bool(pm.get("quitado", false)) or bool(pm.get("sin_vestir", false)):
				continue
			elif String(pm["antorcha"]) == "pared":
				motivo = "una antorcha de pared va pegada a su pared: no se mueve (se puede quitar)"
			elif not bool(libre.call(a.x, a.y)) or ocup0.has(a):
				motivo = "ahí no se puede poner: no es suelo libre o es la casilla de una pieza"
			if motivo != "":
				huerfanos.append({"tipo": "vestido", "clave": String(idm), "que": "mover", "a": a, "motivo": motivo})
				continue
			pm["c"] = a
			out[int(pm["i"])] = "%s%d %d%s" % [String(pm["pre"]), a.x, a.y, String(pm["suf"])]
	vestido_hecho = []
	for pv in piezas_v:
		if bool(pv.get("sin_vestir", false)):
			continue
		vestido_hecho.append({"id": String(pv["id"]), "pid": String(pv["pid"]), "c": pv["c"], "de": pv["de"], "antorcha": String(pv["antorcha"]), "quitado": bool(pv.get("quitado", false))})
	out = out.filter(func(l: String) -> bool: return l != "")
	var piezas: int = 0
	for k in cuenta:
		piezas += int(cuenta[k])
	var porte: PackedStringArray = PackedStringArray()
	porte.append("; --- vestido de cueva (aspecto piloto, 11/12): %d piezas de atrezo, %d antorchas de pared y %d de pie. Port de tools/vestido_cueva_terra_fina.py" % [piezas, int(n_ant["pared"]), int(n_ant["pie"])])
	porte.append("; techo -12 -12 %d %d alto=9 bruma=0.08 polvo=d8c8a8" % [w + 11, h + 11])
	lineas.append_array(porte)
	lineas.append_array(PackedStringArray(out))
	var claves: Array = cuenta.keys()
	claves.sort()
	var resumen: Array = []
	for k in claves:
		resumen.append("%s %d" % [k, int(cuenta[k])])
	lineas.append("; -- recuento: " + ", ".join(PackedStringArray(resumen)))
	var por_tema: Dictionary = {}
	for c in tema_de:
		if bool(suelo.call(c.x, c.y)):
			por_tema[tema_de[c]] = int(por_tema.get(tema_de[c], 0)) + 1
	cueva_cuenta = {"piezas": piezas, "distintas": cuenta.size(), "antorchas_pared": int(n_ant["pared"]), "antorchas_pie": int(n_ant["pie"]), "por_id": cuenta, "casillas_por_tema": por_tema}


## El tema de una sala según su papel y su tamaño (estable por sala: no gasta el dado).
func _tema_vestido(s: Dictionary, patio_id: int, semilla: int) -> String:
	var rol: String = String(s["rol"])
	var r: Rect2i = s["rect"]
	if ["puzle", "jefe", "campamento", "cabana"].has(rol) or s.has("activador") or _vacia(int(s["id"])):
		return "puzle"
	if int(s["id"]) == patio_id:
		return "patio"
	match rol:
		"inicio":
			return "umbral"
		"tesoro":
			return "tesoro"
		"combate":
			return "guardia"
	if r.get_area() <= 20 or mini(r.size.x, r.size.y) <= 3:
		return "celda"
	return ["guardia", "almacen", "celda"][_h("tema %d %d" % [semilla, int(s["id"])]) % 3]


## Viste un conjunto de casillas de suelo (una sala o los pasillos) con un tema.
func _vestir_zona(tema: Dictionary, celdas: Array, dens: float, dado: RandomNumberGenerator, vedada: Dictionary, con_isla: bool, estricto: bool) -> void:
	var en_zona: Dictionary = {}
	for c in celdas:
		en_zona[c] = true
	# --- FRANJA y MURO: las casillas `#` que tocan la zona por el norte, el oeste o el este (el sur es la pared que mira a la cámara: se deja)
	var bordes: Array = []           # [casilla #, lado (de la # hacia el suelo)]
	for c in celdas:
		for lado in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var wc: Vector2i = c - lado
			if _tipo(wc) != MURO or _vest_usadas.has(wc) or _cerca_de_puerta(wc, 1) or not _dentro(wc):
				continue
			# tramo recto: la # tiene muro a los dos lados a lo largo del tramo (si no, ahí hay un poste o una esquina)
			var a: Vector2i = Vector2i(absi(lado.y), absi(lado.x))
			if _tipo(wc + a) != MURO or _tipo(wc - a) != MURO:
				continue
			bordes.append([wc, lado])
	_barajar_con(bordes, dado)
	var franja: Array = tema["franja"]
	var colgados: Array = tema["muro"]
	var i_f: int = 0
	var i_m: int = 0
	for b in bordes:
		var wc: Vector2i = b[0]
		var lado: Vector2i = b[1]
		if _vest_usadas.has(wc):
			continue
		# muro ALTO: el norte de la sala sin otra sala justo detrás (la pared sur de la de arriba va baja o cortada), o un muro lateral
		var alto: bool = lado != Vector2i(0, 1) or _tipo(wc + Vector2i(0, -1)) == MURO
		if alto and not colgados.is_empty() and dado.randf() < float(tema["p_muro"]) * dens:
			_vest_colgado(String(colgados[i_m % colgados.size()]), wc, lado, dado)
			i_m += 1
			_vest_usadas[wc] = true
			continue
		if not franja.is_empty() and dado.randf() < float(tema["p_franja"]) * dens:
			_vest_franja(String(franja[i_f % franja.size()]), wc, lado, dado)
			i_f += 1
			_vest_usadas[wc] = true
	# --- ISLA: la pieza grande en medio
	var isla: Array = tema["isla"]
	var islas_puestas: Array = []
	if con_isla and not isla.is_empty() and celdas.size() >= 12:
		var centro := Vector2.ZERO
		for c in celdas:
			centro += Vector2(c)
		centro /= float(celdas.size())
		var orden: Array = celdas.duplicate()
		orden.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return Vector2(x).distance_squared_to(centro) < Vector2(y).distance_squared_to(centro))
		for c in orden.slice(0, 6):
			if vedada.has(c) or _letra_objeto(c) or _cerca_de_puerta(c, 2) or not _puede_bloquear(c):
				continue
			_ocupar(c, true)
			vedada[c] = true
			_vest_vedada_baja[c] = true
			for k in range(isla.size()):
				var e: Array = isla[k]
				var id: String = String(e[0])
				var extra: String = " bloquea=si" if k == 0 else ""
				_vest_linea(id, c, float(e[1]), float(e[2]), float(e[3]), float(e[4]), extra + ("" if k == 0 else " sombra=no"))
			if String(isla[0][0]) == "pila_ofrenda":
				_vest_patio(c, dado, vedada)
			islas_puestas.append(c)
			break
	# --- ISLAS DE MÁS en las salas grandes (una cada 20 casillas pasadas las 12, hasta 3): grupos de `isla_extra`, a 3 casillas o más
	# de las otras islas, con suelo a los cuatro lados (no tapan un paso pegado al muro) y solo si `_puede_bloquear`.
	var extras: Array = tema.get("isla_extra", [])
	if con_isla and not extras.is_empty() and celdas.size() >= 24:
		var n_extra: int = mini(3, int(round(float(celdas.size() - 12) / 20.0 * dens)))
		var cand: Array = celdas.duplicate()
		_barajar_con(cand, dado)
		for c in cand:
			if n_extra <= 0:
				break
			var lejos: bool = true
			for o in islas_puestas:
				lejos = lejos and maxi(absi(c.x - (o as Vector2i).x), absi(c.y - (o as Vector2i).y)) >= 3
			if not lejos or vedada.has(c) or _letra_objeto(c) or _cerca_de_puerta(c, 2):
				continue
			var rodeada: bool = true
			for d in DIRS:
				rodeada = rodeada and en_zona.has(c + d) and _tipo(c + d) == SUELO
			if not rodeada or not _puede_bloquear(c):
				continue
			_ocupar(c, true)
			vedada[c] = true
			_vest_vedada_baja[c] = true
			islas_puestas.append(c)
			var grupo: Array = extras[dado.randi() % extras.size()]
			var giro0: float = float(dado.randi() % 4) * 90.0 + dado.randf_range(-12.0, 12.0)
			for k in range(grupo.size()):
				var e2: Array = grupo[k]
				var v := Vector2(float(e2[1]), float(e2[2])).rotated(deg_to_rad(-giro0))
				_vest_linea(String(e2[0]), c, v.x, v.y, float(e2[3]), float(e2[4]) + giro0, " bloquea=si" if k == 0 else " sombra=no")
			n_extra -= 1
	# --- SUELO: cosas bajas que se pisan
	var suelo: Array = tema["suelo"]
	if suelo.is_empty():
		return
	# `estricto` (salas de puzle): lejos de todo objeto (la vedada de radio 1) y de cualquier letra
	var veda: Dictionary = vedada if estricto else _vest_vedada_baja
	var libres: Array = celdas.filter(func(c: Vector2i) -> bool: return not veda.has(c) and not (letras.has(c) if estricto else _letra_objeto(c)) and not _ocupada.has(c) and not _cerca_de_puerta(c, 1))
	_barajar_con(libres, dado)
	var n: int = int(round(float(libres.size()) * float(tema["p_suelo"]) * dens))
	for k in range(mini(n, libres.size())):
		var c: Vector2i = libres[k]
		# a veces un corrillo de dos (escombro con una piedra suelta, dos matas de hierba, un cuenco junto a la vela)
		for _j in range(1 + int(dado.randf() < 0.4)):
			var id: String = String(suelo[dado.randi() % suelo.size()])
			_vest_linea(id, c, dado.randf_range(-0.6, 0.6), dado.randf_range(-0.6, 0.6), 0.0, float(dado.randi() % 360), " sombra=no")


## 7/12/2026 (Pablo: «1 a 6»; propuesta 4, masa de arquitectura): COLUMNAS del pack en las salas de 5 × 5 o más, a una casilla de las esquinas (queda paso entre la
## columna y el muro) y, si la sala es larga, también a media pared. La fila de abajo (la que tapa a la jugadora ante la cámara) lleva el pilar bajo.
## Cada columna bloquea su casilla: solo donde `_puede_bloquear`, fuera de la vedada, sin objeto y lejos de las puertas. En las salas de PUZLE, además, ninguna
## letra (pieza, bloque, marcador) en la misma fila ni en la misma columna de la sala: así no corta la línea de una flecha, un haz o un empuje.
const VEST_COLUMNAS_ALTAS: Array = ["ss_pillar_01", "ss_pillar_02", "ss_pillar_04", "ss_pillar_05", "ss_pillar_01_dmg"]
const VEST_COLUMNA_BAJA: String = "ss_pillar_03"
func _vest_columnas(s: Dictionary, estricto: bool, dado: RandomNumberGenerator, vedada: Dictionary) -> void:
	var r: Rect2i = s["rect"]
	if r.size.x < 5 or r.size.y < 5:
		return
	var xs: Array = [r.position.x + 1, r.end.x - 2]
	var ys: Array = [r.position.y + 1, r.end.y - 2]
	if r.size.x >= 9:
		xs.insert(1, r.position.x + r.size.x / 2)
	if r.size.y >= 9:
		ys.insert(1, r.position.y + r.size.y / 2)
	var puestas: int = 0
	var tope: int = 2 if estricto else 6
	for y in ys:
		for x in xs:
			if puestas >= tope:
				return
			var c := Vector2i(int(x), int(y))
			# solo el contorno de la rejilla (no en medio de la sala)
			if x != xs[0] and x != xs[xs.size() - 1] and y != ys[0] and y != ys[ys.size() - 1]:
				continue
			if _tipo(c) != SUELO or vedada.has(c) or _letra_objeto(c) or _ocupada.has(c) or _cerca_de_puerta(c, 2):
				continue
			if estricto:
				var limpia: bool = true
				for k in range(r.position.x, r.end.x):
					limpia = limpia and not letras.has(Vector2i(k, c.y))
				for k in range(r.position.y, r.end.y):
					limpia = limpia and not letras.has(Vector2i(c.x, k))
				if not limpia:
					continue
			if not _puede_bloquear(c):
				continue
			_ocupar(c, true)
			vedada[c] = true
			_vest_vedada_baja[c] = true
			var abajo: bool = int(y) == int(ys[ys.size() - 1])
			var id: String = VEST_COLUMNA_BAJA if abajo else String(VEST_COLUMNAS_ALTAS[dado.randi() % VEST_COLUMNAS_ALTAS.size()])
			_vest_linea(id, c, 0.0, 0.0, 0.0, float(dado.randi() % 4) * 90.0, " bloquea=si")
			# escombro caído al pie de alguna
			if dado.randf() < 0.5:
				_vest_linea("ss_rubble_02", c, dado.randf_range(-0.5, 0.5), 0.62, 0.0, float(dado.randi() % 360), " sombra=no")
			puestas += 1


## El pozo del patio: cuatro losas grabadas alrededor y el árbol joven con sus raíces en una casilla cercana (diapositivas 69-70).
func _vest_patio(c: Vector2i, dado: RandomNumberGenerator, vedada: Dictionary) -> void:
	var grabadas: Array = VESTIDO_TALLAS_SUELO          # 7/12 (MS-231): las seis, empezando en una que depende de la casilla del pozo
	var k: int = posmod(c.x * 7 + c.y * 13, grabadas.size())
	for d in DIRS:
		var q: Vector2i = c + d
		if _tipo(q) == SUELO and not _letra_objeto(q):
			_vest_linea(String(grabadas[k % grabadas.size()]), q, 0.0, 0.0, 0.0, float(k * 90), "")
			vedada[q] = true
			_vest_vedada_baja[q] = true
			k += 1
	for r in [Vector2i(2, -1), Vector2i(-2, -1), Vector2i(2, 1), Vector2i(-2, 1), Vector2i(0, -2), Vector2i(0, 2)]:
		var q: Vector2i = c + r
		if _tipo(q) != SUELO or vedada.has(q) or _letra_objeto(q) or _cerca_de_puerta(q, 2) or not _puede_bloquear(q):
			continue
		_ocupar(q, true)
		vedada[q] = true
		_vest_vedada_baja[q] = true
		_vest_linea("shd_maple_01", q, 0.0, 0.0, 0.0, float(dado.randi() % 360), " bloquea=si")
		_vest_linea("raices_musgo", q, 0.35, 0.3, 0.0, float(dado.randi() % 360), " sombra=no")
		_vest_linea("raices_musgo", q, -0.4, -0.2, 0.0, float(dado.randi() % 360), " sombra=no")
		break


## Un mueble en la franja de la casilla `#` `wc`, pegado a la cara del muro que mira a `lado`, con su huella.
func _vest_franja(id: String, wc: Vector2i, lado: Vector2i, dado: RandomNumberGenerator) -> void:
	var m: Array = VESTIDO_PIEZAS.get(id, [0.5, 0.5, 0.5, 1.0])
	var ancho: float = float(m[0])
	var fondo: float = minf(float(m[2]), VESTIDO_FRANJA)
	var a: Vector2i = Vector2i(absi(lado.y), absi(lado.x))
	var off: float = VESTIDO_MEDIO_MURO + fondo * 0.5 + 0.03
	var corre: float = dado.randf_range(-0.25, 0.25)
	var giro: float = _giro_lado(lado) + dado.randf_range(-6.0, 6.0)
	_vest_linea(id, wc, float(lado.x) * off + float(a.x) * corre, float(lado.y) * off + float(a.y) * corre, 0.0, giro,
		" bloquea=si r=%.2f ancho=%.2f" % [fondo * 0.5, ancho])
	# el lecho de paja es de dos haces
	if id == "paja":
		_vest_linea(id, wc, float(lado.x) * off + float(a.x) * (corre + 0.62), float(lado.y) * off + float(a.y) * (corre + 0.62), 0.0, giro + 8.0, " sombra=no")


const VEST_LUZ_CADA: int = 2
const VEST_LUZ_TOPE: int = 14
var _vest_faroles: int = 0
var _vest_luz_acceso: bool = false      ## 7/12: el farol que se cuelga ahora es de acceso (`_vest_faroles_acceso`): da luz siempre (hasta el tope)
var _vest_luces: int = 0


## 7/12 (tarjeta «la luz marca el objetivo del puzle y los faroles los accesos»), con `luz_objetivo`: un farol CON LUZ en el muro de cada puerta,
## a dos casillas de ella por un lado (la casilla de al lado es el poste del marco), en un tramo recto y alto; los demás faroles del vestido, sin luz.
## Hasta VEST_LUZ_TOPE luces por mapa. No gasta el dado (el orden es fijo: este, oeste, norte, sur).
func _vest_faroles_acceso() -> void:
	_vest_luces = 0
	if not bool(p.get("luz_objetivo", false)):
		return
	for pu in puertas:
		if _vest_luces >= VEST_LUZ_TOPE:
			return
		var c: Vector2i = pu["c"]
		var horiz: bool = _tipo(c + Vector2i(1, 0)) == MURO and _tipo(c + Vector2i(-1, 0)) == MURO
		var vert: bool = _tipo(c + Vector2i(0, 1)) == MURO and _tipo(c + Vector2i(0, -1)) == MURO
		if horiz == vert:
			continue                                       # ni muro este-oeste ni norte-sur claro: esquina o boca abierta
		var a: Vector2i = Vector2i(1, 0) if horiz else Vector2i(0, 1)
		var lados: Array = [Vector2i(0, 1)] if horiz else [Vector2i(1, 0), Vector2i(-1, 0)]      # el muro que mira a la cámara (lado norte) no lleva nada
		var puesto: bool = false
		for sentido in [1, -1]:
			if puesto:
				break
			var wc: Vector2i = c + a * (2 * sentido)
			if _tipo(wc) != MURO or _tipo(wc + a) != MURO or _vest_usadas.has(wc) or not _dentro(wc):
				continue
			for lado in lados:
				var ld: Vector2i = lado
				if _tipo(wc + ld) != SUELO or (ld == Vector2i(0, 1) and _tipo(wc + Vector2i(0, -1)) != MURO):
					continue                                   # delante, suelo; y si es un muro norte, que sea alto (con muro detrás)
				_vest_luz_acceso = true
				_vest_colgado("farol", wc, ld, null)
				_vest_luz_acceso = false
				_vest_usadas[wc] = true
				puesto = true
				break


## Lo que cuelga del muro alto de `wc` (o una pintada en la casilla de suelo de delante).
func _vest_colgado(que: String, wc: Vector2i, lado: Vector2i, dado: RandomNumberGenerator) -> void:
	var a: Vector2i = Vector2i(absi(lado.y), absi(lado.x))
	var giro: float = _giro_lado(lado)
	if que == "pintada":
		var pt: Array = VESTIDO_PINTADAS[dado.randi() % VESTIDO_PINTADAS.size()]
		var c: Vector2i = wc + lado
		# como las de la cárcel (`; atrezo lost_calca_symbol_a x y dz=-1.0 dy=-0.3`): la calca proyecta hacia -Z desde la casilla de suelo
		var col: String = (" color=%s" % String(pt[1])) if String(pt[1]) != "" else ""
		_vest_linea(String(pt[0]), c, -float(lado.x) * 1.0, -float(lado.y) * 1.0, -0.3 if String(pt[0]).begins_with("lost_") else 0.0, giro, col)
		return
	var cg: Array = VESTIDO_COLGADOS[que]
	# 7/12 (propuesta 6): uno de cada `VEST_LUZ_CADA` faroles da luz de verdad (`luz=si`: una OmniLight sin sombra en la maqueta), hasta `VEST_LUZ_TOPE` por mapa
	var luz: String = ""
	if que == "farol" and bool(p.get("luz_objetivo", false)):
		# 7/12: con `luz_objetivo` solo dan luz los faroles de acceso (`_vest_faroles_acceso`), hasta el tope
		if _vest_luz_acceso and _vest_luces < VEST_LUZ_TOPE:
			_vest_luces += 1
			luz = " luz=si"
	elif que == "farol":
		_vest_faroles += 1
		if _vest_faroles % VEST_LUZ_CADA == 1 and (_vest_faroles - 1) / VEST_LUZ_CADA < VEST_LUZ_TOPE:
			luz = " luz=si"
	var id: String = String(cg[0])
	var m: Array = VESTIDO_PIEZAS[id]
	var off: float = VESTIDO_MEDIO_MURO + float(m[2]) * 0.5 + 0.02
	var sep: float = float(cg[2])
	var n: int = 1 if sep <= 0.0 else (2 if que == "grilletes" else 3)
	for k in range(n):
		var t: float = (float(k) - float(n - 1) * 0.5) * sep
		_vest_linea(id, wc, float(lado.x) * off + float(a.x) * t, float(lado.y) * off + float(a.y) * t, float(cg[1]) + (0.12 * float(k % 2) if que == "ganchos" else 0.0), giro,
			(" sombra=no" if id == "sh_cadena" else "") + luz)


func _giro_lado(lado: Vector2i) -> float:
	if lado == Vector2i(1, 0):
		return 90.0
	if lado == Vector2i(-1, 0):
		return -90.0
	return 0.0


func _vest_linea(id: String, c: Vector2i, dx: float, dz: float, dy: float, giro: float, extra: String) -> void:
	var m: Array = VESTIDO_PIEZAS.get(id, [0, 0, 0, 1.0])
	var esc: float = float(m[3]) if m.size() > 3 else 1.0
	var t: String = "; atrezo %s %d %d" % [id, c.x, c.y]
	if absf(dx) > 0.004:
		t += " dx=%.2f" % dx
	if absf(dz) > 0.004:
		t += " dz=%.2f" % dz
	if absf(dy) > 0.004:
		t += " dy=%.2f" % dy
	if absf(giro) > 0.5:
		t += " giro=%d" % int(round(giro))
	if absf(esc - 1.0) > 0.001:
		t += " escala=%.2f" % esc
	_vest_lineas.append(t + extra)


func _barajar_con(a: Array, dado: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j: int = dado.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


# =====================================================================================================================
#  Objetos procedurales (30/11): recolectables del bioma, jarrones de zona y cofres variados
# =====================================================================================================================

## El bioma del mapa para las tablas de recolectables y de botín: «cueva» y «ruinas» tal cual; el bosque y el pantano, «bosque» (no hay tabla de jarrón del pantano).
static func bioma_de(par: Dictionary) -> String:
	match String(par.get("estilo", "bosque")):
		"cueva":
			return "cueva"
		"ruinas":
			return "ruinas"
		"pantano":
			return "pantano"        # 3/12: el pantano tiene ya su tabla de recolectables (espadaña y nenúfar, RecolectablesAzar.POR_BIOMA)
	return "bosque"


## 5/12: el bioma de `par` para una TABLA que puede no tener fila de ese bioma. El pantano solo tiene tabla propia de recolectables (3/12); para fuentes de
## ingredientes, cofres variados y botín de jarrones usa la del bosque, como antes del 3/12 (sin esto un pantano nuevo salía sin ninguna fuente).
static func bioma_con_tabla(par: Dictionary, tabla: Dictionary) -> String:
	var b: String = bioma_de(par)
	return b if tabla.has(b) else "bosque"


## 3/12 (Pablo: «que los mapas NUEVOS lleven de forma procedural los recogibles y objetos que dan densidad, y todos los enemigos nuevos en el reparto»): lo que la
## herramienta mete en los parámetros de un mapa NUEVO, encima de `parametros_defecto()`. Ninguna de estas claves está en los de serie (los mapas que ya existen salen
## igual) y todas se ven y se apagan en la pestaña «Avanzado». Los valores son los de los bosques del 30/11 (lotes/bosque.json, BosqueGen01…): recolectables 3,0
## (≈ 6 plantas por sala, de 4 a 8 cada vez que se carga), una fuente por sala, jarrones y cofres del bioma. Y el reparto de enemigos por bioma (ENEMIGOS_POR_BIOMA).
static func extras_mapa_nuevo() -> Dictionary:
	# 7/12: `vestido` (el atrezo de las ruinas, `_vestir_ruinas`): solo actúa con estilo «ruinas»
	var extras: Dictionary = {"v": 2, "recolectables": 3.0, "fuentes_reactivas": 1.0, "jarrones_zona": true, "cofres_variados": true, "enemigos_bioma": true, "ventaja_escenario": true,
		"vestido": 1.0, "luz_objetivo": true, "hierba_focos": 1.0}      # 7/12: el sol sobre el objetivo de cada puzle y faroles con luz en las puertas (ruinas con techo)
	extras.merge(DENSIDAD_MAPA_NUEVO, true)
	return extras


## 7/12 (Pablo: «densidad de ESCALA_MAPAS_Y_ARENAS §6.3 por defecto en un nivel nuevo»): tamaño y contenido de serie de un mapa NUEVO, para un nivel de 60-90 s de ruta (10-14 salas,
## 6-8 puzles, 2-4 enemigos por sala, 5-7 cofres, 2-4 rompibles por sala). A diferencia del resto de `extras_mapa_nuevo`, estas claves SÍ existen en `parametros_defecto()` (con su
## valor de siempre: así los mapas que ya existen, los lotes y las pruebas salen idénticos); solo la herramienta las pisa al crear un mapa nuevo (`_ready`). Las que no son de
## ese algoritmo no se ven en el panel y no hacen nada (OJO: `guardia_puzles` es la excepción, no está en `parametros_defecto()`: sin él vale 0) (`n_salas`/`lado_*`: página; `tamano_sala`: cueva; `claros`/`tamano_claro`: bosque).
const DENSIDAD_MAPA_NUEVO: Dictionary = {
	"ancho": 48, "alto": 44,                                       # mapa de ~40-55 casillas de lado (antes 40 × 34)
	"sala_min": 3, "sala_max": 4, "reparto": "densas",             # salas: salas de 8-11 casillas (antes 5-11) y pasillos cortos
	"n_salas": 13, "lado_min": 6, "lado_max": 9,                   # página (antes 9 salas de 4-8)
	"tamano_sala": 5.0, "relleno": 50,                             # cueva (antes 10 y 56): con 7 y 56 salían 9-10 claros; los claros son suelo / 70 (tope 12), así que lo que los sube es el suelo (`relleno`): ahora 11-12
	"claros": 12, "tamano_claro": 3,                               # bosque (antes 6 claros de radio 5); con radio 4 solo caben 7-9 salas y los puzles se las llevan todas
	"puzles": 6, "puzles_combate": 3,                              # 6 puzles y 3 salas de combate de plantilla (antes 0 y 0): con las de guardia son las salas mixtas del nivel
	"combates_primero": true, "enemigo_minimo": 1,                 # 7/12 (2.ª pasada de salas mixtas): combates de plantilla antes que los puzles (en salas de 9 × 8 o más) y al menos 1 enemigo en toda sala corriente; no están en `parametros_defecto()`: sin ellos, nada
	"guardia_puzles": 0.7,                                         # 7/12: el 70 % de los puzles corrientes que se pueden guardar lleva 1-2 enemigos cuerpo a cuerpo (`_poner_guardias_de_puzle`); no está en `parametros_defecto()`: sin él, 0
	"enemigos": 1.3, "jarrones": 4.0,                              # 2-4 enemigos por sala de combate y 2-4 rompibles por sala (antes 1,0 y 1,0)
}


## 5/12 (regla R1 de Pablo): ¿lleva el mapa la ventaja de escenario de relleno? Parámetro `ventaja_escenario` (encendido de serie solo en los mapas NUEVOS, `extras_mapa_nuevo`; los
## que ya existen no lo guardan y salen igual). Una receta puede apagarlo con la clave `"ventaja_escenario": false` en su raíz (junto a `nodos` y `uniones`) y manda sobre el parámetro.
func _ventaja_activa() -> bool:
	if p.get("receta") is Dictionary and (p["receta"] as Dictionary).has("ventaja_escenario"):
		return bool((p["receta"] as Dictionary)["ventaja_escenario"])
	return bool(p.get("ventaja_escenario", false))


## 5/12 (R1): pone UNA ventaja de escenario de la tabla `Catalogo.VENTAJAS_DE_ESCENARIO` (`colocar` del bioma: barril o jarrón) en una casilla de la sala `s` donde no
## corte el paso (`_puede_bloquear`: la tierra que queda sigue siendo una sola pieza, y no junto a una puerta). Si la sala ya lleva un barril, un jarrón o un brasero, no pone otra.
## Va con el dado de la sala (la misma tirada que sus enemigos: otra tirada de una sala solo cambia esa sala). Devuelve si ha puesto algo.
func _poner_ventaja(s: Dictionary, celdas: Array) -> bool:
	var r: Rect2i = s["rect"]
	for o in objetos:
		if r.has_point(o["c"]) and ["barril", "jarron", "brasero"].has(String(o["tipo"])):
			return false
	var colocables: Array = Catalogo.VENTAJAS_DE_ESCENARIO[bioma_enemigos(p)]["colocar"]
	if colocables.is_empty():
		return false
	var tipo: String = String(colocables[_azar(0, colocables.size() - 1)])
	var sid: int = int(s["id"])
	# Junto a los enemigos de la sala (a 2 o 3 casillas de alguno): es donde sirve (el barril revienta entre ellos) y donde ya no caben otras cosas (los sitios de las fuentes de
	# ingredientes y de los recolectables se apartan de toda pieza): así la ventaja no les quita el sitio que les quedaba lejos de los enemigos.
	var enem: Array = []
	for o in objetos:
		if r.has_point(o["c"]) and TIPOS_ENEMIGO.has(String(o["tipo"])):
			enem.append(o["c"])
	var cand: Array = []
	for k in range(celdas.size()):
		var c: Vector2i = celdas[k]
		if not _libre(c) or _ocupado_bioma.has(c):
			continue
		var d: int = 99
		for e in enem:
			d = mini(d, absi(e.x - c.x) + absi(e.y - c.y))
		cand.append([0 if d >= 2 and d <= 3 else 1, k, c])         # 0 = a 2 o 3 casillas de un enemigo; 1 = el resto (por el orden del barajado)
	cand.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) < int(b[1])))
	for x in cand:
		var c: Vector2i = x[2]
		if not _puede_bloquear(c):
			continue
		_ocupar(c, true)
		_ocupado_bioma[c] = true                    # 7/12: las charcas (que van después, con lo ocupado ANTES de los enemigos) esquivan también la ventaja: antes podían inundarla («cae en el agua»)
		var id_v: String = _id("ventaja_%s_s%d" % [tipo, sid])
		_objeto(c, tipo, id_v)
		if tipo == "jarron":
			lineas.append("; pieza %s jarron %d %d botin=%s" % [id_v, c.x, c.y, "zona" if bool(p.get("jarrones_zona", false)) else "oro"])
		else:
			lineas.append("; pieza %s %s %d %d" % [id_v, tipo, c.x, c.y])
		return true
	return false


## 3/12 · El bioma del mapa para el reparto de enemigos: el del estilo tal cual (el pantano tiene el suyo, a diferencia de `bioma_de`); cualquier otro, bosque.
static func bioma_enemigos(par: Dictionary) -> String:
	var e: String = String(par.get("estilo", "bosque"))
	return e if ENEMIGOS_POR_BIOMA.has(e) else "bosque"


## 3/12 · ENEMIGOS POR BIOMA (Pablo, 18/11, para la demo; parámetro `enemigos_bioma`, solo con v2 y encendido de serie en los mapas nuevos de la herramienta).
## Cada sala que antes recibía goblins recibe una MEZCLA del bioma. `enemigos` sigue diciendo CUÁNTO: los goblins que le tocaban a la sala (por su suelo libre y su
## distancia; 5 como mucho) son ahora un PRESUPUESTO de coste, y cada enemigo gasta el suyo (un gólem vale por tres goblins y un jabalí por cuatro). Fila:
##   [clave de ENEMIGOS («goblin» = guerrero o arquero según `arqueros`), peso, coste, lejanía mínima (0..1: distancia de la sala / la mayor del mapa), casillas libres mínimas]
## Los duros, más lejos del inicio. La demo solo tiene fuego, agua y tierra: los limos con elemento, solo de esos tres. Fuera del reparto (Pablo): el gatopedro, el elemental,
## el dragón y la Coca (puzle o jefe) y las trampas. El chamán solo en las ruinas y solo donde ya hay algún goblin (escuda a los de alrededor; es de campamento).
const ENEMIGOS_POR_BIOMA: Dictionary = {
	"bosque": [["goblin", 10, 1, 0.0, 0], ["goblin_escudo", 2, 2, 0.25, 0], ["goblin_coraza_barro", 1, 2, 0.4, 0], ["limo", 3, 1, 0.0, 0], ["limo_tierra", 2, 1, 0.0, 0],
		["limo_fuego", 1, 1, 0.2, 0], ["golem", 1, 3, 0.5, 30], ["verraco_madera", 1, 4, 0.5, 40], ["verraco_piedra", 1, 4, 0.6, 40], ["compana", 1, 3, 0.5, 30],
		# 5/12 (encuentros, MS-49): los que piden OTRA PÁGINA (agua o tierra), lejos del inicio: limo de agua (moja el suelo), costra de brasa (la rompe el agua) y chamán (escuda a los goblins de su sala).
		["limo_agua", 2, 1, 0.2, 0], ["limo_brasa", 1, 1, 0.5, 0], ["chaman", 1, 2, 0.5, 0]],
		# 5/12: el loberno que salta NO entra aún en el relleno de serie: cambiaba el reparto de BosquePiloto01 (nivel real). Llega por la plantilla `manada_al_salto`.
		# Para meterlo: añadir ["loberno", 1, 2, 0.3, 0] a esta fila y regenerar los niveles de bosque que usen `enemigos_bioma`.
	"cueva": [["goblin", 5, 1, 0.0, 0], ["limo_fuego", 3, 1, 0.0, 0], ["limo_agua", 3, 1, 0.0, 0], ["limo_tierra", 3, 1, 0.0, 0], ["limo_grande", 1, 2, 0.4, 0],
		["golem", 3, 3, 0.3, 20],
		# 5/12 (MS-49): escudo (lo quema el fuego), coraza de barro (la rompe la tierra), costra de brasa (la rompe el agua), limo de tierra con coraza, chamán y jabalí de piedra (débil a tierra; con sitio para embestir).
		["goblin_escudo", 2, 2, 0.25, 0], ["goblin_coraza_barro", 2, 2, 0.4, 0], ["limo_brasa", 2, 1, 0.4, 0], ["limo_barro", 1, 1, 0.5, 0], ["chaman", 1, 2, 0.5, 0], ["verraco_piedra", 1, 4, 0.6, 40]],
	"pantano": [["goblin", 6, 1, 0.0, 0], ["limo_agua", 5, 1, 0.0, 0], ["limo", 1, 1, 0.0, 0], ["mouro", 3, 3, 0.25, 12],
		# 5/12 (MS-49): el barro del pantano pide tierra (coraza de barro, limo de barro), la brasa pide agua; escudo (fuego), gólem, chamán y jabalí de piedra, todos lejos del inicio.
		["goblin_escudo", 1, 2, 0.25, 0], ["goblin_coraza_barro", 2, 2, 0.4, 0], ["limo_brasa", 1, 1, 0.5, 0], ["limo_barro", 1, 1, 0.5, 0], ["golem", 1, 3, 0.5, 30],
		["chaman", 1, 2, 0.5, 0], ["verraco_piedra", 1, 4, 0.6, 40]],
	"ruinas": [["goblin", 8, 1, 0.0, 0], ["asesino", 3, 2, 0.2, 0], ["goblin_escudo", 2, 2, 0.25, 0], ["chaman", 3, 2, 0.4, 0], ["golem", 2, 3, 0.4, 20]],
}
## Los que dejan su sala sin cerrojo (`sin_cerrar`) y no van a la sala de la llave ni a la que la receta obliga a cerrar: el jabalí no lo ve el vigía y la Compaña se repone.
const ENEMIGOS_SIN_CERRAR: Array[String] = ["verraco_madera", "verraco_piedra", "compana"]
## Las casillas (y su anillo) que el reparto por bioma ha dado a una PIEZA (no a un goblin de letra): enemigo, mámoa y camino de la Compaña. Las charcas de v2 las
## esquivan: un goblin que cae en una charca se queda de pie en su isla (su letra manda en el plano), pero una pieza en el agua no se monta y la validación la rechaza.
## Así las charcas dependen de dónde caen esas piezas (solo en los mapas con `enemigos_bioma`); las de los demás mapas, como antes.
var _ocupado_bioma: Dictionary = {}


## 3/12 · Reparte el presupuesto `n` de la sala `s` entre los enemigos de su bioma. `celdas` = sus casillas libres, ya barajadas con el dado de la sala; `lejania` = su
## distancia / la mayor. Usa el dado de la sala (v2): otra tirada de una sala solo cambia esa sala. Cada uno va en la primera casilla libre que le vale (el jabalí, con
## sitio para embestir; el mouro, con su mámoa al lado dentro de la sala; la Compaña, con su camino dentro de la sala); si no hay ninguna, ese tipo no sale en esta sala.
## Devuelve si ha puesto algún arquero.
func _enemigos_de_bioma(s: Dictionary, celdas: Array, n: int, lejania: float, solo: Array = []) -> bool:
	# 7/12 (salas mixtas): `solo` (vacío = toda la tabla, como siempre) limita la mezcla a esas claves y el goblin sale siempre guerrero (guardia ligera de un puzle: `_poner_guardias_de_puzle`).
	var tabla: Array = ENEMIGOS_POR_BIOMA[bioma_enemigos(p)]
	var sid: int = int(s["id"])
	var r: Rect2i = s["rect"]
	var solo_vigia: bool = String(s["rol"]) == "llave" or bool(s.get("rec_cerrar", false))
	var vetados: Dictionary = {}
	var hay_arquero: bool = false
	var goblins: int = 0
	var presupuesto: int = n
	var i: int = 0
	while presupuesto > 0:
		while i < celdas.size() and not _libre(celdas[i]):
			i += 1                                     # (un camino o una mámoa puestos antes pueden haber ocupado alguna)
		if i >= celdas.size():
			break
		var opciones: Array = []
		var peso_total: int = 0
		for fila in tabla:
			var clave: String = String(fila[0])
			if vetados.has(clave) or int(fila[2]) > presupuesto or lejania < float(fila[3]) or celdas.size() < int(fila[4]):
				continue
			if not solo.is_empty() and not solo.has(clave):
				continue
			if (solo_vigia and ENEMIGOS_SIN_CERRAR.has(clave)) or (clave == "chaman" and goblins < 1):
				continue
			opciones.append(fila)
			peso_total += int(fila[1])
		if opciones.is_empty():
			break
		var tiro: int = _azar(0, peso_total - 1)
		var elegida: Array = opciones[0]
		for o in opciones:
			tiro -= int(o[1])
			if tiro < 0:
				elegida = o
				break
		var clave_e: String = String(elegida[0])
		if clave_e == "goblin":
			var cg: Vector2i = celdas[i]
			i += 1
			var arquero: bool = false if not solo.is_empty() else _pct(float(p["arqueros"]))
			letras[cg] = "A" if arquero else "W"
			hay_arquero = hay_arquero or arquero
			_ocupar(cg)
			_objeto(cg, "arquero" if arquero else "guerrero")
			s["enemigos"] = int(s["enemigos"]) + 1
			goblins += 1
			presupuesto -= 1
			continue
		var def_e: Dictionary = ENEMIGOS[clave_e]
		var extra_e: String = String(def_e.get("extra", ""))
		var mamoa: Vector2i = Vector2i(-1, -1)
		var camino: Array = []
		var k_sitio: int = -1
		for k in range(i, celdas.size()):
			var c: Vector2i = celdas[k]
			if not _libre(c):
				continue
			if clave_e.begins_with("verraco"):
				var esp: Vector2i = _espacio_verraco(c)
				if esp.x < VERRACO_SUELO_MIN or esp.y < VERRACO_CARRIL_MIN:
					continue
			elif clave_e == "mouro":
				mamoa = _sitio_mamoa(c, r)
				if mamoa.x < 0:
					continue
			elif clave_e == "compana":
				camino = _camino_compana(c, r)
				if camino.is_empty():
					continue
			k_sitio = k
			break
		if k_sitio < 0:
			vetados[clave_e] = true                    # no cabe en esta sala: se vuelve a elegir entre los demás
			continue
		var ce: Vector2i = celdas[k_sitio]
		celdas[k_sitio] = celdas[i]
		celdas[i] = ce
		i += 1
		var id_e: String = _id("enem_s%d" % sid)
		if clave_e == "mouro":
			var mid: String = _id("mamoa_s%d" % sid)
			_ocupar(mamoa)
			_ocupado_bioma[mamoa] = true
			lineas.append("; pieza %s mamoa %d %d" % [mid, mamoa.x, mamoa.y])
			_objeto(mamoa, "mamoa", mid)
			extra_e += " mamoa=" + mid
		elif clave_e == "compana":
			_ocupar(ce)
			_ocupar_camino(camino, _ocupado_bioma)
			extra_e += " camino=" + "+".join(PackedStringArray(_celdas_texto(camino)))
		if ENEMIGOS_SIN_CERRAR.has(clave_e):
			s["sin_cerrar"] = true
		_ocupar(ce)
		_ocupado_bioma[ce] = true
		lineas.append("; pieza %s %s %d %d%s" % [id_e, String(def_e["pieza"]), ce.x, ce.y, extra_e])
		_objeto(ce, String(def_e["icono"]), id_e)
		s["enemigos"] = int(s["enemigos"]) + 1
		presupuesto -= int(elegida[2])
	s["coste"] = n - presupuesto                       # lo gastado (lo mira herramientas/prueba_generador_densidad.gd: tiene que seguir a `enemigos`)
	return hay_arquero


## El `botin=` que llevan las zonas del mapa ("" = ninguno): solo con `jarrones_zona`.
func botin_zona() -> String:
	if not bool(p.get("jarrones_zona", false)):
		return ""
	var b: String = bioma_de(p)
	return b if Botin.existe("jarron_" + b) else "bosque"      # 5/12: el pantano no tiene tabla `jarron_pantano`: la del bosque


## Los premios que puede dar un cofre común con `cofres_variados`: los de todos los biomas más los ingredientes del suyo.
func premios_variados() -> Array:
	var res: Array = COFRES_VARIADOS_TODOS.duplicate()
	for q in (COFRES_VARIADOS_BIOMA.get(bioma_con_tabla(p, COFRES_VARIADOS_BIOMA), []) as Array):
		if not res.has(q):
			res.append(q)
	return res


## Sortea el premio de un cofre (`clave` = «cofre 3», «tesoro»): con la semilla del mapa y la clave, así que sale siempre el mismo; si coincide con el del cofre anterior,
## pasa al siguiente de la lista. El tesoro solo sortea entre los que llevan algo más que oro y siempre lleva `ORO_TESORO`.
func _premio_variado(clave: String, tesoro: bool) -> String:
	var lista: Array = premios_variados()
	if tesoro:
		lista = lista.filter(func(q: Variant) -> bool: return String(q).contains("+") or String(q).begins_with("tabla:"))
	var dado: RandomNumberGenerator = RandomNumberGenerator.new()
	dado.seed = hash("premio variado de %s en la semilla %d" % [clave, int(p["semilla"])])
	var i: int = int(dado.randi() % lista.size())
	if lista.size() > 1 and String(lista[i]) == _ultimo_premio:
		i = (i + 1) % lista.size()
	var premio: String = String(lista[i])
	_ultimo_premio = premio
	if not tesoro:
		return premio
	var partes: PackedStringArray = PackedStringArray()
	var con_oro: bool = false
	for t in premio.split("+"):
		if t.begins_with("oro:"):
			partes.append("oro:%d" % ORO_TESORO)
			con_oro = true
		else:
			partes.append(t)
	if not con_oro:
		partes.insert(0, "oro:%d" % ORO_TESORO)
	return "+".join(partes)


## Deja los SITIOS CANDIDATOS de los recolectables del bioma (parámetro `recolectables`, ver `parametros_defecto`) y UNA pieza `rec_zona_<sala>` por sala elegible que los lleva (así ningún claro queda sin plantas); el juego sortea cuáles se ocupan y con qué
## planta cada vez que carga el nivel (mundo/recolectables_azar.gd). Va casi al final de `_poblar` (nada que ya estuviera colocado se mueve) y usa su propio dado, sembrado con la semilla del mapa:
## no gasta del generador general, así que el resto del mapa es el mismo con o sin recolectables, y los sitios salen siempre iguales con la misma semilla.
## Sitios: las mismas casillas válidas de siempre (suelo libre, sin puertas, camino `g` ni vado `R`, lejos de inicio, entradas, salidas y piezas; ni salas de puzle, campamento, cabaña o jefe),
## con preferencia de borde, separados por una casilla como mínimo. `min`/`max` de cada sala: 70 % y 130 % de `recolectables × 2` (mín. 1), acotados a sus sitios.
func _poner_recolectables() -> void:
	recolectables_hechos = []
	zonas_recolectables = []
	var dens: float = clampf(float(p.get("recolectables", 0.0)), 0.0, 6.0)
	if dens <= 0.0:
		return
	var dado: RandomNumberGenerator = RandomNumberGenerator.new()
	dado.seed = hash("recolectables de la semilla %d" % int(p["semilla"]))
	# Casillas vedadas: a una de cualquier pieza ya escrita y a RECOLECTABLE_DIST_INICIO - 1 del inicio, las entradas y las salidas (que no tapen por dónde se llega ni por dónde se va).
	var vedada: Dictionary = _casillas_vedadas()
	var por_sala: int = int(ceil(dens * 2.0 * RECOLECTABLE_SITIOS_FACTOR))
	var zonas: Array = []                                 # una por sala elegible con algún sitio: {sala, sitios}
	var sitios: Array = []
	for s in _vivas():
		var rol: String = String(s["rol"])
		if rol == "puzle" or rol == "campamento" or rol == "cabana" or rol == "jefe" or s.has("activador"):
			continue                                  # donde hay un puzle (o su gente) nada estorba: lo mismo que hacen los jarrones y los enemigos
		if _v2():
			dado.seed = _semilla_sala("recolectables", int(s["id"]))      # 3/12 (v2): un dado por sala (antes uno para todo el mapa, en fila: una sala cambiaba las siguientes)
		var sitios_sala: Array = []
		var validas: Dictionary = {}
		var orden: Array = []
		for c in _celdas_sala(s):
			if not _libre(c) or letras.has(c) or vedada.has(c) or _cerca_de_puerta(c, 2) or _puentes.has(c):
				continue
			var suelo: String = String(_suelo_bosque.get(c, ""))
			if suelo == "g" or suelo == "R":
				continue                              # ni en el camino ni en el vado
			validas[c] = true
			orden.append(c)
		for _k in range(por_sala):
			var urnas: Array = []                     # cada casilla vale una papeleta, tres si es de borde (toca pared o árbol)
			for c in orden:
				if not validas.has(c):
					continue
				var borde: bool = false
				for d in DIRS:
					borde = borde or _tipo(c + d) == MURO
				for _r in range(3 if borde else 1):
					urnas.append(c)
			if urnas.is_empty():
				break
			var sitio: Vector2i = urnas[int(dado.randi() % urnas.size())]
			sitios.append(sitio)
			sitios_sala.append(sitio)
			_ocupar(sitio)
			_objeto(sitio, "recolectable")
			(objetos.back() as Dictionary)["sitio"] = true       # la vista lo dibuja tenue: es un sitio posible, no una planta
			recolectables_hechos.append({"c": sitio, "sala": int(s["id"])})
			_vedar(validas, sitio, 1, true)           # el siguiente sitio, a una casilla como mínimo de este
		if not sitios_sala.is_empty():
			zonas.append({"sala": int(s["id"]), "sitios": sitios_sala})
	if sitios.is_empty():
		return
	# Una pieza por sala: min/max propios (70 % y 130 % de `recolectables × 2`), acotados a los sitios de la sala; min nunca 0 (ningún claro queda vacío).
	var base: float = dens * 2.0
	var bioma: String = bioma_de(p)
	for z in zonas:
		var sala_sitios: Array = (z as Dictionary)["sitios"]
		var minimo: int = clampi(int(round(base * RECOLECTABLE_MIN_PCT)), 1, sala_sitios.size())
		var maximo: int = clampi(int(round(base * RECOLECTABLE_MAX_PCT)), minimo, sala_sitios.size())
		var trozos: PackedStringArray = PackedStringArray()
		for c in sala_sitios:
			trozos.append("%d,%d" % [(c as Vector2i).x, (c as Vector2i).y])
		var primero: Vector2i = sala_sitios[0]
		var id_zona: String = "%s_%d" % [RecAzar.ID_ZONA, int((z as Dictionary)["sala"])]
		lineas.append("; pieza %s zona_recolectables %d %d bioma=%s min=%d max=%d rebrota=%d sitios=%s" % [id_zona, primero.x, primero.y, bioma, minimo, maximo, RECOLECTABLE_REBROTA, "+".join(trozos)])
		zonas_recolectables.append({"id": id_zona, "sala": int((z as Dictionary)["sala"]), "bioma": bioma, "min": minimo, "max": maximo, "rebrota": RECOLECTABLE_REBROTA, "sitios": sala_sitios.duplicate()})


## Casillas vedadas para lo que se reparte suelto (recolectables y fuentes): a una de cualquier objeto o pieza ya escritos y a `RECOLECTABLE_DIST_INICIO - 1` del inicio, las entradas y las salidas
## (a 3 de las entradas y salidas escritas como pieza): que no tapen por dónde se llega ni por dónde se va.
func _casillas_vedadas() -> Dictionary:
	var vedada: Dictionary = {}
	for o in objetos:
		var radio: int = RECOLECTABLE_DIST_INICIO - 1 if ["inicio", "entrada", "salida"].has(String(o["tipo"])) else 1
		if bool(o.get("sitio", false)):
			radio = 0                                 # un SITIO candidato de recolectable solo ocupa su casilla (si vedara una más, no cabría ninguna fuente entre tantos sitios)
		_vedar(vedada, o["c"], radio)
	for l in lineas:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] != "zona_recolectables" and t[3].is_valid_int() and t[4].is_valid_int():
			_vedar(vedada, Vector2i(t[3].to_int(), t[4].to_int()), 3 if t[2] == "entrada" or t[2] == "salida" else 1)
	return vedada


## 31/12/2026 (Pablo: «que en la generación de niveles no se distribuya la hierba en todo el nivel desperdigada sino por pequeños focos, así no saturamos visualmente la escena»).
## FOCOS DE HIERBA (parámetro opcional `hierba_focos`: densidad; 0 o sin él = como siempre, hierba por todo el suelo; 1,0 en los mapas nuevos, `extras_mapa_nuevo`). Escribe UNA línea
##   ; focos_hierba x,y,radio x,y,radio …        (en casillas, con decimales; x,y = el centro del foco)
## y la maqueta (`_leer_focos_hierba` en presentacion/prueba_test2.gd) solo siembra hierba, matas, flores y helechos ahí. Se puede retocar a mano en el .txt. Solo aspecto: la hierba alta que
## arde (`v`) no cambia. De 1 a FOCO_MAX_SALA focos por sala según su suelo, con preferencia por los bordes (menos el sur, que lo tapan los árboles), lejos de puertas, caminos y piezas (que se lean), y separados entre sí. Dado propio
## por sala: el resto del mapa es el mismo con o sin focos.
const FOCO_ESTILOS: Array[String] = ["bosque", "pantano"]
const FOCO_CASILLAS: float = 30.0            ## un foco por cada tantas casillas de suelo de la sala (con densidad 1)
const FOCO_MAX_SALA: int = 3
const FOCO_RADIO: Vector2 = Vector2(0.9, 1.5)     ## casillas
const FOCO_SEPARA: float = 3.5               ## casillas entre centros


func _poner_focos_hierba() -> void:
	focos_hierba = []
	var dens: float = clampf(float(p.get("hierba_focos", 0.0)), 0.0, 3.0)
	if dens <= 0.0 or not FOCO_ESTILOS.has(String(p["estilo"])):
		return
	var dado: RandomNumberGenerator = RandomNumberGenerator.new()
	var vedada: Dictionary = _casillas_vedadas()
	for s in _vivas():
		if bool(s.get("pasillo", false)):
			continue
		dado.seed = _semilla_sala("focos_hierba", int(s["id"]))
		var suelo: Array = _celdas_sala(s)
		var urnas: Array = []                         # una papeleta por casilla, cuatro si toca pared o árboles
		for c in suelo:
			if not _libre(c) or letras.has(c) or vedada.has(c) or _cerca_de_puerta(c, 1) or _puentes.has(c):
				continue
			if _tipo(c + Vector2i(0, 1)) == MURO or _tipo(c + Vector2i(0, 2)) == MURO:
				continue                              # el borde sur no: la cámara mira al norte y las copas de los árboles de delante lo tapan
			var borde: bool = false
			for d in DIRS:
				borde = borde or _tipo(c + d) == MURO
			for _r in range(4 if borde else 1):
				urnas.append(c)
		var quiero: int = clampi(roundi(float(suelo.size()) / FOCO_CASILLAS * dens), 1, maxi(1, roundi(FOCO_MAX_SALA * maxf(1.0, dens))))
		for _k in range(quiero):
			if urnas.is_empty():
				break
			var c0: Vector2i = urnas[int(dado.randi() % urnas.size())]
			var foco := Vector3(float(c0.x) + dado.randf_range(0.3, 0.7), float(c0.y) + dado.randf_range(0.3, 0.7), dado.randf_range(FOCO_RADIO.x, FOCO_RADIO.y))
			focos_hierba.append(foco)
			urnas = urnas.filter(func(u: Vector2i) -> bool: return Vector2(u).distance_to(Vector2(c0)) >= FOCO_SEPARA)
	var trozos: PackedStringArray = PackedStringArray()
	for f in focos_hierba:
		trozos.append("%.1f,%.1f,%.1f" % [(f as Vector3).x, (f as Vector3).y, (f as Vector3).z])
	lineas.append("; focos_hierba " + " ".join(trozos))      # aunque no quepa ninguno: la línea vacía también dice «aquí no hay hierba por todas partes»


## 1/12 · Reparte las FUENTES de ingredientes del bioma (parámetro `fuentes_reactivas`, ver `parametros_defecto` y `FUENTES_REACTIVAS_POR_BIOMA`). Va después de los recolectables, con su propio dado
## sembrado con la semilla del mapa: lo que ya estaba colocado no se mueve y, apagado, el mapa es el mismo.
func _poner_fuentes_reactivas() -> void:
	fuentes_hechas = []
	var dens: float = clampf(float(p.get("fuentes_reactivas", 0.0)), 0.0, 6.0)
	if dens <= 0.0:
		return
	var en_demo: bool = Repertoire.KITS_DE_DEMO.has(String(p.get("kit", "")))
	var tabla: Array = []
	for t in (FUENTES_REACTIVAS_POR_BIOMA.get(bioma_con_tabla(p, FUENTES_REACTIVAS_POR_BIOMA), []) as Array):
		if en_demo and FUENTES_FUERA_DE_DEMO.has(String((t as Array)[3])):
			continue                                  # la demo no tiene hielo, rayo, viento ni pulso
		tabla.append(t)
	if tabla.is_empty():
		return
	var peso_total: int = 0
	for t in tabla:
		peso_total += int((t as Array)[2])
	var dado: RandomNumberGenerator = RandomNumberGenerator.new()
	dado.seed = hash("fuentes reactivas de la semilla %d" % int(p["semilla"]))
	var vedada: Dictionary = _casillas_vedadas()
	# Las piezas ya escritas (menos los recolectables): la veta y el cristal van lejos de ellas, y entre sí.
	var piezas: Array = []
	for l in lineas:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int() and not t[1].begins_with("rec_"):
			piezas.append(Vector2i(t[3].to_int(), t[4].to_int()))
	for s in _vivas():
		var rol: String = String(s["rol"])
		if rol == "puzle" or rol == "campamento" or rol == "cabana" or rol == "jefe" or s.has("activador"):
			continue
		var validas: Dictionary = {}
		var orden: Array = []
		for c in _celdas_sala(s):
			if not _libre(c) or letras.has(c) or vedada.has(c) or _cerca_de_puerta(c, 2) or _puentes.has(c):
				continue
			var suelo: String = String(_suelo_bosque.get(c, ""))
			if suelo == "g" or suelo == "R":
				continue
			validas[c] = true
			orden.append(c)
		var quiero: int = int(dens) + (1 if dado.randf() < fmod(dens, 1.0) else 0)
		for _k in range(quiero):
			var r: int = int(dado.randi() % maxi(1, peso_total))
			var fila: Array = tabla[0]
			for t in tabla:
				r -= int((t as Array)[2])
				if r < 0:
					fila = t
					break
			var pieza: String = String(fila[0])
			var bloquea: bool = bool(fila[4])
			var lejos: bool = pieza == "veta" or pieza == "cristal"
			var borde_obligado: bool = bloquea or pieza == "colmena" or pieza == "nido"
			var cand: Array = []
			for c in orden:
				if not validas.has(c):
					continue
				if borde_obligado:
					var borde: bool = false
					for d in DIRS:
						borde = borde or _tipo(c + d) == MURO
					if not borde:
						continue
				if lejos:
					var cerca: bool = false
					for q in piezas:
						cerca = cerca or maxi(absi(c.x - (q as Vector2i).x), absi(c.y - (q as Vector2i).y)) < FUENTE_DIST_PIEZAS
					if cerca:
						continue
				cand.append(c)
			var elegida: Vector2i = Vector2i(-1, -1)
			var intentos: int = 0
			while not cand.is_empty() and intentos < 14:
				var i: int = int(dado.randi() % cand.size())
				var c: Vector2i = cand[i]
				cand.remove_at(i)
				intentos += 1
				if bloquea and not _puede_bloquear(c):
					continue
				elegida = c
				break
			if elegida.x < 0:
				continue
			var id: String = _id("fte")
			var extra: String = String(fila[1])
			lineas.append("; pieza %s %s %d %d%s" % [id, pieza, elegida.x, elegida.y, "" if extra == "" else " " + extra])
			_ocupar(elegida, bloquea)
			_objeto(elegida, "fuente", id)
			(objetos.back() as Dictionary)["pieza"] = pieza
			fuentes_hechas.append({"c": elegida, "id": id, "pieza": pieza, "sala": int(s["id"]), "pide": String(fila[3]), "bloquea": bloquea})
			if lejos:
				piezas.append(elegida)
			_vedar(validas, elegida, 2, true)


## Marca (o, con `quitar`, desmarca) el cuadrado de radio `radio` alrededor de `c` en `d`.
func _vedar(d: Dictionary, c: Vector2i, radio: int, quitar: bool = false) -> void:
	for dy in range(-radio, radio + 1):
		for dx in range(-radio, radio + 1):
			if quitar:
				d.erase(c + Vector2i(dx, dy))
			else:
				d[c + Vector2i(dx, dy)] = true


# =====================================================================================================================
#  Enemigos y cofres añadidos a mano
# =====================================================================================================================

## Pone los enemigos y cofres que se han añadido a mano (pestañas «Enemigos» y «Cofres»: se elige y se hace clic en el mapa). Va después
## de mover y con el mismo cuidado: se prueba la casilla pedida y, si no vale, las más cercanas; se queda con la primera que sea suelo
## libre y, para un cofre (que bloquea su casilla), que no parta el mapa ni lo deje sin solución. Si no hay sitio, no se pone y lo dice.
func _aplicar_anadidos(nv: String) -> void:
	var n_enem: int = 0
	var n_cofre: int = 0
	for pedido_v in _anadidos_pedidos:
		var ped: Dictionary = pedido_v
		var que: String = String(ped.get("que", ""))
		var tipo: String = String(ped.get("tipo", ""))
		var pedido: Vector2i = ped.get("c", Vector2i(-1, -1))
		var es_cofre: bool = que == "cofre"
		_indice_hecho.append(-1)
		if que == "salida":
			_anadir_salida(ped)
			continue
		if que == "objeto":
			_anadir_objeto(ped)
			continue
		if (es_cofre and not COFRES.has(tipo)) or (not es_cofre and not ENEMIGOS.has(tipo)):
			avisos.append("Lo añadido a mano en (%d, %d) no se reconoce («%s»): se descarta." % [pedido.x, pedido.y, tipo])
			continue
		if not es_cofre and (bool((ENEMIGOS[tipo] as Dictionary).get("pared", false)) or tipo == "coca"):
			# 3/12: las trampas van METIDAS en un muro y la Coca en el agua: no buscan suelo libre como los demás (ver `_anadir_enemigo_especial`).
			if _anadir_enemigo_especial(tipo, pedido, n_enem + 1, String(ped.get("mira", ""))):
				n_enem += 1
			continue
		var candidatos: Array = []
		# 24/11 `forzar` (solo cofres, lo pide generar_playtest_puzles con `; cofre_salida` de la plantilla): la casilla pedida vale aunque sea
		# suelo reservado de un puzle con paredes; quien la pide ya ha elegido una que no estorba. Sin letra encima y sin otro objeto.
		var forzado: bool = es_cofre and bool(ped.get("forzar", false)) and _dentro(pedido) and _tipo(pedido) == SUELO and not letras.has(pedido) \
			and _objeto_en(pedido, ["cofre", "barril", "catalogo", "brasero"]).is_empty()
		for dy in range(-6, 7):
			for dx in range(-6, 7):
				var c: Vector2i = pedido + Vector2i(dx, dy)
				if not forzado and _dentro(c) and _tipo(c) == SUELO and not _ocupada.has(c) and not letras.has(c):
					candidatos.append(c)
		candidatos.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da: int = (a - pedido).length_squared()
			var db: int = (b - pedido).length_squared()
			return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
		var puesto: Vector2i = pedido if forzado else Vector2i(-1, -1)
		if forzado:
			_ocupar(pedido, true)
		var camino_compana: Array = []
		for c in candidatos.slice(0, 40):
			if not es_cofre:
				if tipo == "compana":
					camino_compana = _camino_compana(c, _zona_de(c))       # 3/12: la Santa Compaña necesita su camino de ida y vuelta: la primera casilla donde cabe
					if camino_compana.is_empty():
						continue
				puesto = c                               # un enemigo no bloquea: cualquier suelo libre vale
				break
			if not _puede_bloquear(c):
				continue
			_ocupar(c, true)
			if (_componentes(true, _bloqueos)[1] as Array).size() <= 1 and _resoluble():
				puesto = c
				break
			_ocupada.erase(c)
			_bloqueos.erase(c)
		var nombre: String = ("un cofre %s" % String(COFRES[tipo]["titulo"]).to_lower()) if es_cofre else String(ENEMIGOS[tipo]["titulo"])
		if puesto.x < 0:
			avisos.append("No se ha podido poner %s cerca de (%d, %d): no hay suelo libre%s. No se añade." % [nombre, pedido.x, pedido.y,
				" donde no corte el paso" if es_cofre else ""])
			continue
		if puesto != pedido:
			avisos.append("%s que ponías en (%d, %d) ha quedado en (%d, %d): era el sitio válido más cercano." % [(nombre.substr(0, 1).to_upper() + nombre.substr(1)) if not es_cofre else "El cofre",
				pedido.x, pedido.y, puesto.x, puesto.y])
		var hecho: Dictionary = {"que": que, "tipo": tipo, "c": puesto}
		if es_cofre:
			n_cofre += 1
			var def: Dictionary = COFRES[tipo]
			var da: String = String(def.get("da", ""))
			var premio: String = String(ped.get("premio", ""))
			var extra: String = ""
			if tipo == "comun":
				# Sorteada, pero siempre la misma para este mapa y este cofre.
				var dado: RandomNumberGenerator = RandomNumberGenerator.new()
				dado.seed = hash("cofre %d de la semilla %d" % [n_cofre, int(p["semilla"])])
				var bolsa: Array = def["premios"]
				premio = String(bolsa[dado.randi() % bolsa.size()])
				if bool(p.get("cofres_variados", false)):
					premio = _premio_variado("cofre %d" % n_cofre, false)         # 30/11: la lista ampliada, sin repetir el anterior
				da = premio
			else:
				if not (def["premios"] as Dictionary).has(premio):
					premio = String((def["premios"] as Dictionary).keys()[0])
				if premio.begins_with("glifo:"):
					extra = " glifo=" + premio.substr(6)
				else:
					da = premio if da == "" else da + "+" + premio
			hecho["premio"] = premio
			hecho["da"] = da
			var cid: String = "cofre_m%d" % n_cofre
			_objeto(puesto, "cofre_" + tipo, cid)
			lineas.append("; pieza %s cofre %d %d%s%s abierto=%s.%s.abierto da=%s" % [cid, puesto.x, puesto.y,
				(" modelo=" + String(def["modelo"])) if String(def["modelo"]) != "" else "", extra, nv, cid, da])
		else:
			n_enem += 1
			var def_e: Dictionary = ENEMIGOS[tipo]
			var eid: String = "enemigo_m%d" % n_enem
			_ocupar(puesto)
			_objeto(puesto, String(def_e["icono"]), eid)
			if def_e.has("letra"):
				letras[puesto] = String(def_e["letra"])
				if not _letras_extra.contains(String(def_e["letra"])) and not "#.~SWAT".contains(String(def_e["letra"])):
					_letras_extra += String(def_e["letra"])
				if tipo == "arquero":
					p["_arqueros"] = true
			else:
				var extra_e: String = String(def_e.get("extra", ""))
				if tipo == "mouro":
					# 21/11 (Pablo: el mouro «puede ponerse como generable»; resucita mientras su tumba no se tape): sin mámoa sería un enemigo normal, así que
					# se le pone su MÁMOA en una casilla libre a dos pasos (no pegada: que dé tiempo a verla) y se enlaza.
					var cm: Vector2i = _sitio_mamoa(puesto)
					if cm.x >= 0:
						var mid: String = "mamoa_m%d" % n_enem
						_ocupar(cm)
						lineas.append("; pieza %s mamoa %d %d" % [mid, cm.x, cm.y])
						extra_e += " mamoa=" + mid
						objetos.insert(objetos.size() - 1, {"c": cm, "tipo": "mamoa", "id": mid})      # 3/12: la vista la dibuja (antes del mouro: el último objeto es el añadido)
					else:
						avisos.append("El mouro de (%d, %d) no tiene sitio para su mámoa al lado: sale sin tumba (muere a la primera). Muévelo a un sitio con más suelo." % [puesto.x, puesto.y])
				elif tipo == "compana":
					extra_e += " camino=" + "+".join(PackedStringArray(_celdas_texto(camino_compana)))       # 3/12: su camino, ya comprobado casilla a casilla
					_ocupar_camino(camino_compana)
				lineas.append("; pieza %s %s %d %d%s" % [eid, String(def_e["pieza"]), puesto.x, puesto.y, extra_e])
			if tipo == "dragon_jefe":
				_avisar_si_vigia(tipo, puesto)
			if tipo == "gatopedro":
				# Su mecánica: huye a tramos sin alejarse más de 9 u (unas 4 casillas) de su casilla. En un rincón estrecho se queda atascado y
				# deja de ser un blanco que se mueve: se avisa si alrededor hay poco suelo.
				var suelo_cerca: int = 0
				for dy in range(-4, 5):
					for dx in range(-4, 5):
						if Vector2(dx, dy).length() <= 4.0 and _dentro(puesto + Vector2i(dx, dy)) and _tipo(puesto + Vector2i(dx, dy)) == SUELO:
							suelo_cerca += 1
				if suelo_cerca < GATOPEDRO_SUELO_MIN:
					avisos.append("El gatopedro de (%d, %d) tiene poco sitio para huir (%d casillas de suelo a 4 o menos; pide %d): ponlo en una sala más abierta." % [puesto.x, puesto.y, suelo_cerca, GATOPEDRO_SUELO_MIN])
			if tipo.begins_with("verraco"):
				# Su mecánica es la embestida en línea recta: pide un carril libre y algo de sitio alrededor (no se descarta: solo se avisa).
				_avisar_si_vigia(tipo, puesto)
				var esp_v: Vector2i = _espacio_verraco(puesto)
				var suelo_v: int = esp_v.x
				var carril_max: int = esp_v.y
				if suelo_v < VERRACO_SUELO_MIN or carril_max < VERRACO_CARRIL_MIN:
					avisos.append("El jabalí de (%d, %d) tiene poco sitio para embestir (%d casillas de suelo a 3 o menos, pide %d; carril libre más largo %d, pide %d): ponlo en una sala más abierta." % [
						puesto.x, puesto.y, suelo_v, VERRACO_SUELO_MIN, carril_max, VERRACO_CARRIL_MIN])
		objetos[objetos.size() - 1]["anadido"] = anadidos_hechos.size()       # para que la herramienta sepa cuál de la lista es
		_indice_hecho[_indice_hecho.size() - 1] = anadidos_hechos.size()
		anadidos_hechos.append(hecho)


## 3/12 · Un enemigo añadido a mano que no va en suelo libre: las TRAMPAS de pared (en la casilla de muro más cercana a la pedida que tenga suelo delante; `mira`
## apunta a ese suelo, como pide `Puzle3D._casilla_valida`) y la COCA (en agua honda «~» con orilla: sus `pozas` y su `bajio` salen de `_pozas_coca`; sin agua
## así cerca no se pone y se dice por qué). `n` = su número (`enemigo_m<n>`). false si no se ha puesto.
## 7/12: `mira_pedida` = hacia dónde miraba la trampa al guardarse (el `.txt` la guarda): sin ella, al regenerar desde el archivo la trampa metida en un muro con suelo a los dos lados
## elegía otra mira (la primera en empate) y el texto no salía igual.
func _anadir_enemigo_especial(tipo: String, pedido: Vector2i, n: int, mira_pedida: String = "") -> bool:
	var def_e: Dictionary = ENEMIGOS[tipo]
	var eid: String = "enemigo_m%d" % n
	var puesto: Vector2i = Vector2i(-1, -1)
	var extra: String = String(def_e.get("extra", ""))
	if tipo == "coca":
		var cands: Array = []
		for dy in range(-6, 7):
			for dx in range(-6, 7):
				var c: Vector2i = pedido + Vector2i(dx, dy)
				if _tipo(c) == AGUA and not _puentes.has(c) and _objeto_en(c, ["coca"]).is_empty():
					cands.append(c)
		cands.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da: int = (a - pedido).length_squared()
			var db: int = (b - pedido).length_squared()
			return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
		for c in cands:
			var pz: Dictionary = _pozas_coca(c)
			if pz.is_empty():
				continue
			puesto = c
			extra += " pozas=%s bajio=%d,%d" % ["+".join(PackedStringArray(_celdas_texto(pz["pozas"]))), (pz["bajio"] as Vector2i).x, (pz["bajio"] as Vector2i).y]
			break
		if puesto.x < 0:
			avisos.append("La Coca que ponías en (%d, %d) necesita AGUA HONDA («~») con orilla: una casilla de agua con al menos %d casillas de agua pegadas a tierra a %d o menos (sus pozas y su bajío). Aquí no la hay: no se añade. Ponla en un lago o un río ancho." % [
				pedido.x, pedido.y, COCA_POZAS_MIN + 1, COCA_RADIO])
			return false
	else:
		var pt: Array = _pared_trampa(pedido, mira_pedida)
		if pt.is_empty():
			avisos.append("No se ha podido poner %s cerca de (%d, %d): no hay ningún muro con suelo libre delante a 6 casillas o menos. No se añade." % [String(def_e["titulo"]).to_lower(), pedido.x, pedido.y])
			return false
		puesto = pt[0]
		extra += " mira=" + String(pt[1])
	if puesto != pedido:
		avisos.append("%s que ponías en (%d, %d) ha quedado en (%d, %d): %s." % [String(def_e["titulo"]), pedido.x, pedido.y, puesto.x, puesto.y,
			"es el agua honda con orilla más cercana" if tipo == "coca" else "va metida en el muro más cercano, mirando al suelo de delante"])
	lineas.append("; pieza %s %s %d %d%s" % [eid, String(def_e["pieza"]), puesto.x, puesto.y, extra])
	if tipo == "coca":
		_avisar_si_vigia(tipo, puesto)
	_objeto(puesto, String(def_e["icono"]), eid)
	objetos[objetos.size() - 1]["anadido"] = anadidos_hechos.size()
	_indice_hecho[_indice_hecho.size() - 1] = anadidos_hechos.size()
	var hecho_e: Dictionary = {"que": "enemigo", "tipo": tipo, "c": puesto}
	if tipo != "coca":
		hecho_e["mira"] = String(extra.get_slice("mira=", 1).get_slice(" ", 0))       # (para guardarla en el .txt)
	anadidos_hechos.append(hecho_e)
	return true


## 3/12 · La casilla de MURO más cercana a `pedido` (a 6 o menos, sin tocar el borde del mapa ni la empalizada de un campamento) con suelo pisable delante: [casilla,
## mira («n» | «e» | «s» | «o»)], o [] si no hay. A igual distancia manda el orden de la rejilla (arriba primero) y, en la casilla, la dirección cuyo suelo queda más cerca
## de lo pedido.
const MIRAS_DIRS: Array[String] = ["n", "e", "s", "o"]          ## la `mira` de una pieza para cada una de DIRS, en su orden
func _pared_trampa(pedido: Vector2i, mira_pedida: String = "") -> Array:
	var mejor: Array = []
	var md: int = 1 << 30
	for dy in range(-6, 7):
		for dx in range(-6, 7):
			var c: Vector2i = pedido + Vector2i(dx, dy)
			if c.x < 1 or c.y < 1 or c.x > w - 2 or c.y > h - 2 or _tipo(c) != MURO or letras.has(c) or not _objeto_en(c, ["trampa_flechas", "trampa_dragon"]).is_empty():
				continue
			var dir_k: int = -1
			var dd: int = 1 << 30
			for k in range(4):
				var v: Vector2i = c + DIRS[k]
				if _tipo(v) != SUELO or precipicio.has(v) or _bloqueos.has(v):
					continue
				if (v - pedido).length_squared() < dd:
					dd = (v - pedido).length_squared()
					dir_k = k
			if dir_k >= 0 and c == pedido and mira_pedida != "" and MIRAS_DIRS.has(mira_pedida):
				var k_p: int = MIRAS_DIRS.find(mira_pedida)
				var v_p: Vector2i = c + DIRS[k_p]
				if _tipo(v_p) == SUELO and not precipicio.has(v_p) and not _bloqueos.has(v_p):
					dir_k = k_p                    # la que ya tenía (mismo muro, mismo suelo delante)
			if dir_k < 0:
				continue
			var dist: int = (c - pedido).length_squared() * 8 + dd
			if dist < md:
				md = dist
				mejor = [c, MIRAS_DIRS[dir_k]]
	return mejor


## 3/12 · Agua para la COCA: desde `c` (agua honda «~», sin puente), las casillas de agua a COCA_RADIO o menos (Chebyshev) que tocan tierra pisable por un lado: de ellas,
## hasta 3 POZAS separadas (dos casillas o más entre sí; por ellas emerge) y un BAJÍO (otra de la orilla: la poza poco profunda). {} si no llegan a COCA_POZAS_MIN + 1.
const COCA_RADIO: int = 4
const COCA_POZAS_MIN: int = 3
func _pozas_coca(c: Vector2i) -> Dictionary:
	if _tipo(c) != AGUA or _puentes.has(c):
		return {}
	var orilla: Array = []
	for dy in range(-COCA_RADIO, COCA_RADIO + 1):
		for dx in range(-COCA_RADIO, COCA_RADIO + 1):
			var v: Vector2i = c + Vector2i(dx, dy)
			if _tipo(v) != AGUA or _puentes.has(v):
				continue
			for d in DIRS:
				if _tipo(v + d) == SUELO and not precipicio.has(v + d):
					orilla.append(v)
					break
	if orilla.size() < COCA_POZAS_MIN + 1:
		return {}
	orilla.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = (a - c).length_squared()
		var db: int = (b - c).length_squared()
		return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	var pozas: Array = []
	for v in orilla:
		var lejos: bool = true
		for q in pozas:
			lejos = lejos and maxi(absi((v as Vector2i).x - (q as Vector2i).x), absi((v as Vector2i).y - (q as Vector2i).y)) >= 2
		if lejos:
			pozas.append(v)
		if pozas.size() >= 3:
			break
	if pozas.size() < COCA_POZAS_MIN:
		return {}
	for v in orilla:
		if not pozas.has(v):
			return {"pozas": pozas, "bajio": v}
	return {}


## 3/12 · La MÁMOA de un mouro: una casilla libre a dos pasos (no pegada: que dé tiempo a verla) o, si no, al lado; lejos de las puertas. Con `zona` (no vacía), dentro de
## ella. (-1, -1) si no hay. Es la búsqueda que hacía el mouro añadido a mano el 21/11, sacada aquí para el reparto por bioma.
func _sitio_mamoa(c: Vector2i, zona: Rect2i = Rect2i()) -> Vector2i:
	for d in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if _libre(c + d) and not _cerca_de_puerta(c + d) and (zona.size == Vector2i.ZERO or zona.has_point(c + d)):
			return c + d
	return Vector2i(-1, -1)


## 3/12 · El sitio del jabalí en `c`: Vector2i(casillas de suelo a 3 o menos, carril libre más largo en las cuatro direcciones, hasta 8). Lo que pedía el aviso del 30/11.
func _espacio_verraco(c: Vector2i) -> Vector2i:
	var suelo_v: int = 0
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if Vector2(dx, dy).length() <= 3.0 and _dentro(c + Vector2i(dx, dy)) and _tipo(c + Vector2i(dx, dy)) == SUELO:
				suelo_v += 1
	var carril_max: int = 0
	for dir_v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var largo: int = 0
		while largo < 8 and _dentro(c + dir_v * (largo + 1)) and _libre(c + dir_v * (largo + 1)) and not letras.has(c + dir_v * (largo + 1)):
			largo += 1
		carril_max = maxi(carril_max, largo)
	return Vector2i(suelo_v, carril_max)


## 3/12 · El CAMINO de la Santa Compaña que sale de `c` (su pieza): las esquinas de un rectángulo de 3 a 5 casillas de lado (la primera, `c`) o, si no cabe ninguno,
## un ir y volver recto de 3 a 5. Todas las casillas de cada tramo, de suelo pisable (ni muro, ni agua, ni precipicio, ni nada que bloquee) y dentro de `zona`: la procesión
## va en línea recta de esquina a esquina. [] si no cabe nada (sin camino, la pieza usa uno de serie que puede meterse en un muro: por eso no se pone).
func _camino_compana(c: Vector2i, zona: Rect2i) -> Array:
	for lados in [Vector2i(5, 4), Vector2i(4, 4), Vector2i(4, 3), Vector2i(3, 3), Vector2i(5, 2), Vector2i(3, 2)]:
		for sx in [1, -1]:
			for sy in [1, -1]:
				var a: Vector2i = c + Vector2i(lados.x * sx, 0)
				var b: Vector2i = c + Vector2i(lados.x * sx, lados.y * sy)
				var d: Vector2i = c + Vector2i(0, lados.y * sy)
				if _tramo_libre(c, a, zona) and _tramo_libre(a, b, zona) and _tramo_libre(b, d, zona) and _tramo_libre(d, c, zona):
					return [c, a, b, d]
	for largo in [5, 4, 3]:
		for dir_c in DIRS:
			if _tramo_libre(c, c + dir_c * largo, zona):
				return [c, c + dir_c * largo]
	return []


## ¿Se pisa todo el tramo recto de `a` a `b` (mismo x o mismo y) dentro de `zona`? (Para el camino de la Compaña.)
func _tramo_libre(a: Vector2i, b: Vector2i, zona: Rect2i) -> bool:
	var paso: Vector2i = Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var c: Vector2i = a
	for _k in range(absi(b.x - a.x) + absi(b.y - a.y) + 1):
		if not zona.has_point(c) or _tipo(c) != SUELO or precipicio.has(c) or _bloqueos.has(c) or _puentes.has(c):
			return false
		c += paso
	return true


## Las casillas de los tramos de un camino de la Compaña (ida y vuelta por sus esquinas), marcadas como ocupadas sin bloquear: que nada que se ponga después
## (jarrones, braseros, recolectables) se le cruce.
## `marca` (opcional): también se apuntan ahí (el reparto por bioma, para que las charcas las esquiven).
func _ocupar_camino(camino: Array, marca: Dictionary = {}) -> void:
	for i in range(camino.size()):
		var a: Vector2i = camino[i]
		var b: Vector2i = camino[(i + 1) % camino.size()]
		var paso: Vector2i = Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var c: Vector2i = a
		while c != b:
			_ocupar(c)
			marca[c] = true
			c += paso
		_ocupar(b)
		marca[b] = true


## 3/12 (punto 4 del encargo: «que vigía y cerrojo cuenten bien a los enemigos nuevos»): un enemigo que NO es Combate3D (SENAL_ENEMIGO: jabalí, dragón, Coca)
## añadido a mano en una sala con vigía no lo ve el vigía: la sala se da por limpia (y su cerrojo se abre) sin vencerlo. No se impide; se dice.
func _avisar_si_vigia(tipo: String, c: Vector2i) -> void:
	var pieza: String = String((ENEMIGOS.get(tipo, {}) as Dictionary).get("pieza", tipo))
	if not SENAL_ENEMIGO.has(pieza):
		return
	for s in _vivas():
		if (s["rect"] as Rect2i).has_point(c) and s.has("vigia"):
			avisos.append("%s de (%d, %d) está en una sala con vigía (la %d): el vigía no lo cuenta (no es un Combate3D), así que esa sala se da por limpia sin vencerlo. Si quieres un cofre al vencerlo, enlázalo con «aparece al caer»." % [
				String(ENEMIGOS[tipo]["titulo"]), c.x, c.y, int(s["id"])])
			return


## La sala (su `rect`) en que cae `c` o, fuera de las salas, un cuadrado de 13 × 13 a su alrededor.
func _zona_de(c: Vector2i) -> Rect2i:
	for s in _vivas():
		if (s["rect"] as Rect2i).has_point(c):
			return s["rect"]
	return Rect2i(c - Vector2i(6, 6), Vector2i(13, 13))


## 24/11 (Pablo: «¿cómo añado un barril aquí?»): un OBJETO añadido a mano. Hoy solo el barril de pólvora (`; pieza barril`), que ocupa su casilla.
## A diferencia de un cofre, no hace falta llegar a tocarlo (se prende de lejos con fuego) y NUNCA cierra para siempre: al explotar deja libre su
## casilla, y el fuego es el primer sello. Por eso puede ir pegado a un muro agrietado, en la boca de su nicho, aunque así corte el paso al nicho;
## si corta algún paso, solo se avisa. Se exige suelo libre (no encima de otra pieza ni junto a una puerta). Primero la casilla pedida; si no, la más cercana.
func _anadir_objeto(ped: Dictionary) -> void:
	var tipo: String = String(ped.get("tipo", ""))
	var pedido: Vector2i = ped.get("c", Vector2i(-1, -1))
	if tipo != "barril":
		avisos.append("El objeto añadido en (%d, %d) no se reconoce («%s»): se descarta." % [pedido.x, pedido.y, tipo])
		return
	var candidatos: Array = []
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var c: Vector2i = pedido + Vector2i(dx, dy)
			if _dentro(c) and _libre(c) and not letras.has(c) and not _cerca_de_puerta(c):
				candidatos.append(c)
	candidatos.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = (a - pedido).length_squared()
		var db: int = (b - pedido).length_squared()
		return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	if candidatos.is_empty():
		avisos.append("No se ha podido poner el barril cerca de (%d, %d): no hay suelo libre. No se añade." % [pedido.x, pedido.y])
		return
	var puesto: Vector2i = candidatos[0]
	if puesto != pedido:
		avisos.append("El barril que ponías en (%d, %d) ha quedado en (%d, %d): era el sitio válido más cercano." % [pedido.x, pedido.y, puesto.x, puesto.y])
	var prueba: Dictionary = _bloqueos.duplicate()
	prueba[puesto] = true
	if (_componentes(true, prueba)[1] as Array).size() > (_componentes(true, _bloqueos)[1] as Array).size():
		avisos.append("El barril de (%d, %d) corta el paso hasta que se haga explotar (con fuego)." % [puesto.x, puesto.y])
	_n_barriles += 1
	var bid: String = "barril_m%d" % _n_barriles
	_ocupar(puesto)                  # ocupada (nada más encima) pero no «bloqueo»: no es un cierre permanente para la validación del mapa
	_objeto(puesto, "barril", bid)
	lineas.append("; pieza %s barril %d %d" % [bid, puesto.x, puesto.y])
	objetos[objetos.size() - 1]["anadido"] = anadidos_hechos.size()
	_indice_hecho[_indice_hecho.size() - 1] = anadidos_hechos.size()
	anadidos_hechos.append({"que": "objeto", "tipo": tipo, "c": puesto})


## Una SALIDA añadida a mano (18/11, pestaña «Salidas»): `tipo` = el destino `Nivel:entrada`; `modo` pisar | usar; `ancho` = casillas
## seguidas que ocupa (una puerta ancha); `marca` = se dibuja la marca en el suelo; `llegada` = cómo se llama el punto por el que se
## entra AQUÍ viniendo de allí (vacío = `llegada_m<n>`). Se pone en la casilla pedida o en la válida más cercana: hace falta sitio para
## todas sus casillas (en fila, de lado a lado o, si no, de arriba abajo) y una casilla libre pegada para la llegada. No bloquea.
func _anadir_salida(ped: Dictionary) -> void:
	var destino: String = String(ped.get("tipo", ""))
	var pedido: Vector2i = ped.get("c", Vector2i(-1, -1))
	var partes: PackedStringArray = destino.split(":")
	if partes.size() != 2 or partes[0] == "" or partes[1] == "":
		avisos.append("La salida de (%d, %d) no dice a dónde va («%s» no es Nivel:entrada): se descarta." % [pedido.x, pedido.y, destino])
		return
	var modo: String = "usar" if String(ped.get("modo", "pisar")) == "usar" else "pisar"
	var ancho: int = clampi(int(ped.get("ancho", 1)), 1, 4)
	var marca: bool = bool(ped.get("marca", true))
	var acceso: String = String(ped.get("acceso", ""))
	if not ["", "sendero", "boca"].has(acceso):
		acceso = ""
	var n_sal: int = 1
	for a in anadidos_hechos:
		n_sal += 1 if String(a["que"]) == "salida" else 0
	var sid: String = "salida_m%d" % n_sal
	# El nombre de la llegada: el pedido si es un nombre limpio que no esté ya cogido; si no, uno propio.
	var llegada: String = String(ped.get("llegada", "")).strip_edges()
	var cogidos: Dictionary = {}
	for l in lineas:
		var tl: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
		if tl.size() >= 3 and tl[0] == "pieza":
			cogidos[tl[1]] = true
	var limpio: bool = llegada != ""
	for i in range(llegada.length()):
		var ch: String = llegada[i]
		limpio = limpio and ((ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_")
	if llegada != "" and (not limpio or cogidos.has(llegada)):
		avisos.append("La llegada «%s» de la salida a %s no vale (%s): se llama «llegada_m%d»." % [llegada, destino, "ese nombre ya lo usa otra pieza" if limpio else "solo letras sin acento, cifras y «_»", n_sal])
		llegada = ""
	if llegada == "":
		llegada = "llegada_m%d" % n_sal
	var candidatos: Array = []
	for dy in range(-6, 7):
		for dx in range(-6, 7):
			var c: Vector2i = pedido + Vector2i(dx, dy)
			if _dentro(c) and _libre(c) and not letras.has(c):
				candidatos.append(c)
	candidatos.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = (a - pedido).length_squared()
		var db: int = (b - pedido).length_squared()
		return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	var celdas: Array = []
	var entra: Vector2i = Vector2i(-1, -1)
	var ancla: Vector2i = Vector2i(-1, -1)          # lo que se guarda como «c» (en una boca, la casilla de la sala que tiene delante)
	if acceso == "boca":
		# BOCA EN LA PARED: se excava un hueco de dos casillas HACIA ARRIBA en la pared de una sala; la salida va al fondo y la llegada, en
		# la casilla de en medio. Solo hacia arriba: con la cámara del juego un pasillo de una casilla que va de lado a lado queda tapado
		# por la pared de delante, y uno hacia abajo queda detrás de ella. Tiene que ser roca por los dos lados y seguir siéndolo detrás.
		# Si la pared da para dos casillas, la llegada va en la de en medio; si solo da para una (lo normal en «salas», donde detrás de la
		# pared suele haber un pasillo), queda un NICHO de una casilla con la salida dentro y la llegada delante, en la sala.
		var cerca: Array = []
		for dy in range(-10, 11):
			for dx in range(-10, 11):
				var cb: Vector2i = pedido + Vector2i(dx, dy)
				if _dentro(cb) and _libre(cb) and not letras.has(cb):
					cerca.append(cb)
		cerca.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da: int = (a - pedido).length_squared()
			var db: int = (b - pedido).length_squared()
			return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
		for f in cerca:
			var n1: Vector2i = (f as Vector2i) + Vector2i(0, -1)
			var n2: Vector2i = (f as Vector2i) + Vector2i(0, -2)
			var una: bool = n1.y >= 1
			for q in [n1, n2, n1 + Vector2i(-1, 0), n1 + Vector2i(1, 0), n2 + Vector2i(-1, 0), n2 + Vector2i(1, 0)]:
				una = una and _dentro(q) and _tipo(q) == MURO and not _retoques.has(q)
			if not una:
				continue
			var dos: bool = n2.y >= 1
			for q in [n2 + Vector2i(0, -1), n2 + Vector2i(-1, -1), n2 + Vector2i(1, -1)]:
				dos = dos and _dentro(q) and _tipo(q) == MURO and not _retoques.has(q)
			g[n1.y * w + n1.x] = SUELO
			if dos:
				g[n2.y * w + n2.x] = SUELO
			celdas = [n2] if dos else [n1]
			entra = n1 if dos else (f as Vector2i)
			ancla = f
			ancho = 1
			break
		if celdas.is_empty():
			avisos.append("Cerca de (%d, %d) no hay una pared de arriba con roca detrás donde abrir la boca de la salida a %s: se pone en el suelo, con sendero." % [pedido.x, pedido.y, destino])
			acceso = "sendero"
	for c in candidatos.slice(0, 60) if celdas.is_empty() else []:
		for paso in [Vector2i(1, 0), Vector2i(0, 1)]:
			var fila: Array = []
			for k in range(ancho):
				var q: Vector2i = (c as Vector2i) + (paso as Vector2i) * k
				if _dentro(q) and _libre(q) and not letras.has(q):
					fila.append(q)
			if fila.size() != ancho:
				continue
			# La llegada: una casilla libre pegada a la salida (no encima: al llegar no hay que estar pisándola).
			var e: Vector2i = Vector2i(-1, -1)
			for q in fila:
				for d in DIRS:
					var v: Vector2i = (q as Vector2i) + d
					if e.x < 0 and not fila.has(v) and _dentro(v) and _libre(v) and not letras.has(v):
						e = v
			if e.x >= 0:
				celdas = fila
				entra = e
				break
		if not celdas.is_empty():
			break
	if celdas.is_empty():
		avisos.append("No se ha podido poner la salida a %s cerca de (%d, %d): no hay %d casillas libres seguidas con otra al lado para la llegada. No se añade." % [destino, pedido.x, pedido.y, ancho])
		return
	var c0: Vector2i = celdas[0]
	if ancla.x < 0:
		ancla = c0
	if ancla != pedido:
		avisos.append("La salida a %s que ponías en (%d, %d) ha quedado en (%d, %d): era el sitio válido más cercano." % [destino, pedido.x, pedido.y, c0.x, c0.y])
	var txt: PackedStringArray = PackedStringArray()
	for q in celdas:
		_ocupar(q)
		_objeto(q, "salida", sid)
		objetos[objetos.size() - 1]["anadido"] = anadidos_hechos.size()
		txt.append("%d,%d" % [int(q.x), int(q.y)])
	_ocupar(entra)
	_objeto(entra, "entrada", llegada)
	objetos[objetos.size() - 1]["de_salida"] = true          # se mueve con su salida, no suelta
	lineas.append("; pieza %s salida %d %d a=%s%s%s%s" % [sid, c0.x, c0.y, destino, (" celdas=" + "+".join(txt)) if ancho > 1 else "",
		" modo=usar" if modo == "usar" else "", "" if marca else " marca=no"])
	lineas.append("; pieza %s entrada %d %d" % [llegada, entra.x, entra.y])
	# EL ACCESO, para que se intuya que por ahí se sale: un SENDERO de losas (`R`: losas en el bosque, basalto en la cueva; la tierra `g`
	# no valdría, que es la de los pasillos) que llega a la salida siguiendo el camino más corto desde el inicio. Con sendero, 8 casillas;
	# una boca lleva las suyas y 3 más dentro de la sala. No pisa casillas con algo encima ni con letra propia.
	var losas: Array = []
	if acceso == "sendero" or acceso == "boca":
		var dist: PackedInt32Array = _distancias(inicio)
		var paso_s: Vector2i = entra
		var largo: int = 8 if acceso == "sendero" else 4
		var visto: Dictionary = {}
		for _k in range(largo):
			if not _dentro(paso_s) or dist[paso_s.y * w + paso_s.x] < 0:
				break
			visto[paso_s] = true
			if _tipo(paso_s) == SUELO and not letras.has(paso_s) and (paso_s == entra or not _ocupada.has(paso_s)):
				letras[paso_s] = "R"
				losas.append(paso_s)
			var mejor: Vector2i = paso_s
			for d in DIRS:
				var v: Vector2i = paso_s + d
				if _dentro(v) and not visto.has(v) and dist[v.y * w + v.x] >= 0 and dist[v.y * w + v.x] < dist[mejor.y * w + mejor.x]:
					mejor = v
			if mejor == paso_s:
				break
			paso_s = mejor
		if acceso == "sendero":
			for q in celdas:
				if not letras.has(q):
					letras[q] = "R"
		if not _letras_extra.contains("R"):
			_letras_extra += "R"
	_indice_hecho[_indice_hecho.size() - 1] = anadidos_hechos.size()
	anadidos_hechos.append({"que": "salida", "tipo": destino, "c": ancla, "modo": modo, "ancho": ancho, "marca": marca, "llegada": llegada, "acceso": acceso,
		"celdas": celdas, "entrada": entra, "losas": losas, "premio": "%s;%d;%s;%s;%s" % [modo, ancho, "si" if marca else "no", llegada, acceso]})


## Dónde está ahora lo que nombra un extremo (`a<n>` o `x,y`), y cómo se nombra tras recolocar los añadidos. [casilla, nombre]; casilla (-1, -1) si ya no existe.
func _extremo(e: String) -> Array:
	if e.begins_with("a") and e.substr(1).is_valid_int():
		var i: int = e.substr(1).to_int()
		if i < 0 or i >= _indice_hecho.size() or int(_indice_hecho[i]) < 0:
			return [Vector2i(-1, -1), e]
		return [anadidos_hechos[int(_indice_hecho[i])]["c"], "a%d" % int(_indice_hecho[i])]
	var xy: PackedStringArray = e.split(",")
	if xy.size() != 2 or not xy[0].is_valid_int() or not xy[1].is_valid_int():
		return [Vector2i(-1, -1), e]
	var origen: Vector2i = Vector2i(xy[0].to_int(), xy[1].to_int())
	return [movidos_hechos.get(origen, origen), e]


## El objeto de uno de esos tipos que hay en la casilla ({} si ninguno).
func _objeto_en(c: Vector2i, tipos: Array) -> Dictionary:
	for o in objetos:
		if (o["c"] as Vector2i) == c and tipos.has(String(o["tipo"])):
			return o
	return {}


## Cofres que aparecen cuando caen sus enemigos y/o cuando se RESUELVE un puzle (24/11). Usa lo que el juego ya tiene: un VIGÍA que vigila a los
## enemigos que nacen en unas casillas y pone una flag cuando han caído todos; una regla `; puzle` que pone otra flag cuando el puzle da su
## señal de «resuelto» (`; resuelto` de la plantilla; en un campamento, la flag de su vigía); y `aparece_si=flag.…+flag.…` en el cofre (todas
## a la vez). Va al final, con todo movido y añadido. Los extremos son los de siempre (`a<n>`, `x,y`) para los enemigos y `pz<sala>` para
## el puzle o el campamento de esa sala. Un extremo que ya no existe se descarta con aviso; el cofre de la llave no se enlaza (ya aparece al
## limpiar su sala).
func _aplicar_apariciones(nv: String) -> void:
	var n: int = 0
	for ap_v in _apariciones_pedidas:
		var ap: Dictionary = ap_v
		var ec: Array = _extremo(String(ap.get("cofre", "")))
		var cofre: Dictionary = _objeto_en(ec[0], COFRES_ENLAZABLES) if (ec[0] as Vector2i).x >= 0 else {}
		if cofre.is_empty():
			avisos.append("Un cofre que aparecía al caer enemigos o al resolver un puzle ya no está en el mapa: ese enlace se descarta.")
			huerfanos.append({"tipo": "aparicion", "clave": String(ap.get("cofre", "")), "motivo": "el cofre ya no está en el mapa"})
			continue
		var cc: Vector2i = ec[0]
		var celdas: Array = []
		var nombres: Array = []
		var puzles_ap: Array = []                     # [{nombre, flag_o_senal, celda}]
		for en in ap.get("enemigos", []):
			var e_txt: String = String(en)
			if e_txt.begins_with("pz"):
				var pzd: Dictionary = _puzle_de_sala(e_txt.substr(2).to_int(), nv)
				if pzd.is_empty():
					avisos.append("El puzle de la sala %s, enlazado al cofre de (%d, %d), ya no está o no tiene señal de resuelto: se quita de ese enlace." % [e_txt.substr(2), cc.x, cc.y])
					huerfanos.append({"tipo": "aparicion", "clave": String(ap.get("cofre", "")), "extremo": e_txt, "motivo": "el puzle de esa sala ya no está o no tiene señal de resuelto"})
					continue
				pzd["nombre"] = e_txt
				puzles_ap.append(pzd)
				nombres.append(e_txt)
				continue
			var ee: Array = _extremo(e_txt)
			# 30/11: el jabalí (Verraco3D) NO es un Combate3D: el vigía no lo ve. Cuenta como un puzle más: una regla pone la flag cuando da su señal `derrotado`.
			# 3/12: lo mismo el dragón jefe (`derrotado`) y la Coca (`calmada`): SENAL_ENEMIGO. El nombre del jabalí no cambia (los mapas que ya lo enlazan salen igual).
			var o_verraco: Dictionary = _objeto_en(ee[0], SENAL_ENEMIGO.keys()) if (ee[0] as Vector2i).x >= 0 else {}
			if not o_verraco.is_empty():
				var ya: bool = false
				for pa in puzles_ap:
					ya = ya or (pa["celda"] as Vector2i) == (ee[0] as Vector2i)
				if not ya:
					var tipo_s: String = String(o_verraco["tipo"])
					var nom_s: String = "jabali" if tipo_s == "verraco" else tipo_s
					puzles_ap.append({"nombre": "%s%d" % [nom_s, puzles_ap.size()], "senal": String(o_verraco["id"]) + "." + String(SENAL_ENEMIGO[tipo_s]), "flag": "", "celda": ee[0]})
					nombres.append(e_txt)
				continue
			if (ee[0] as Vector2i).x >= 0 and not _objeto_en(ee[0], TIPOS_ENEMIGO).is_empty() and not celdas.has(ee[0]):
				celdas.append(ee[0])
				nombres.append(ee[1])
			else:
				avisos.append("Un enemigo enlazado al cofre de (%d, %d) ya no está en el mapa: se quita de ese enlace." % [cc.x, cc.y])
				huerfanos.append({"tipo": "aparicion", "clave": String(ap.get("cofre", "")), "extremo": e_txt, "motivo": "el enemigo ya no está en el mapa"})
		if celdas.is_empty() and puzles_ap.is_empty():
			avisos.append("El cofre de (%d, %d) se ha quedado sin nada enlazado: vuelve a aparecer desde el principio." % [cc.x, cc.y])
			continue
		# La línea del cofre: se le añade la condición de aparecer.
		var i_linea: int = -1
		var cid: String = ""
		for i in range(lineas.size()):
			var t: PackedStringArray = lineas[i].substr(1).strip_edges().split(" ", false)
			if t.size() >= 5 and t[0] == "pieza" and t[2] == "cofre" and t[3].to_int() == cc.x and t[4].to_int() == cc.y and not lineas[i].contains(" aparece_si="):
				cid = t[1]
				i_linea = i
				break
		if i_linea < 0:
			avisos.append("El cofre de (%d, %d) ya tiene su propia condición para aparecer: no se le añade otra." % [cc.x, cc.y])
			continue
		n += 1
		var conds: PackedStringArray = PackedStringArray()
		if not celdas.is_empty():
			var txt: PackedStringArray = PackedStringArray()
			for c in celdas:
				txt.append("%d,%d" % [int(c.x), int(c.y)])
			lineas.append("; pieza vigia_ap%d vigia %d %d de=%s flag=%s.%s.aparece" % [n, int(celdas[0].x), int(celdas[0].y), "+".join(txt), nv, cid])
			conds.append("flag.%s.%s.aparece" % [nv, cid])
			for c in celdas:
				enlaces.append({"de": c, "a": cc, "de_id": "", "a_id": cid, "fijo": true, "aparece": true})
		for pzd in puzles_ap:
			var flag_pz: String = String(pzd["flag"])
			if String(pzd["senal"]) != "":
				# Un puzle del catálogo: la regla pone la flag cuando da su señal (y la flag lo recuerda al volver al nivel).
				flag_pz = "%s.%s.%s" % [nv, cid, String(pzd["nombre"])]
				lineas.append("; puzle apa_%s_%s cuando=%s hace=flag.poner(%s)" % [cid, String(pzd["nombre"]), String(pzd["senal"]), flag_pz])
			conds.append("flag." + flag_pz)
			enlaces.append({"de": pzd["celda"], "a": cc, "de_id": "", "a_id": cid, "fijo": true, "aparece": true, "puzle": true})
		lineas[i_linea] = lineas[i_linea] + " aparece_si=" + "+".join(conds)
		apariciones_hechas.append({"cofre": ec[1], "enemigos": nombres, "c": cc, "de": celdas})


## El puzle (o el campamento) de la sala `sid`, para enlazarle un cofre: {senal: «<pieza>.<señal>» del puzle ya con su prefijo, o "" si es
## un campamento; flag: la flag que pone el campamento al limpiarlo; celda: dónde empieza la flecha en la vista}. {} si no hay o no se puede.
func _puzle_de_sala(sid: int, nv: String) -> Dictionary:
	for s in _vivas():
		if int(s["id"]) != sid:
			continue
		if String(s["rol"]) == "campamento" and s.has("camp_n"):
			var n_c: int = int(s["camp_n"])
			return {"senal": "", "flag": "%s.campamento_%d.limpio" % [nv, n_c], "celda": _centro_libre_o_rect(s)}
		if not s.has("inst") or not puzles_puestos.has(sid):
			return {}
		var e: Dictionary = Catalogo.todos().get(String(puzles_puestos[sid]), {})
		var res: String = String(e.get("resuelto", ""))
		if not res.contains("."):
			return {}
		var pieza: String = String(s["inst"]) + "_" + res.split(".")[0]
		var celda: Vector2i = (s["rect"] as Rect2i).get_center()
		for o in objetos:
			if String(o["id"]) == pieza:
				celda = o["c"]
				break
		return {"senal": pieza + "." + res.split(".")[1], "flag": "", "celda": celda}
	return {}


func _centro_libre_o_rect(s: Dictionary) -> Vector2i:
	return (s["rect"] as Rect2i).get_center()


## Para el pincel «enlazar» de la herramienta: prefijo de las piezas de cada puzle o campamento enlazable → su sala
## ({"cat3": 5, "camp1": 7}). Solo los que tienen señal de resuelto.
func _salas_enlazables() -> Dictionary:
	var res: Dictionary = {}
	for s in _vivas():
		if String(s["rol"]) == "campamento" and s.has("camp_n"):
			res["camp%d" % int(s["camp_n"])] = int(s["id"])
		elif s.has("inst") and puzles_puestos.has(int(s["id"])) and String((Catalogo.todos().get(String(puzles_puestos[int(s["id"])]), {}) as Dictionary).get("resuelto", "")).contains("."):
			res[String(s["inst"])] = int(s["id"])
	return res


# =====================================================================================================================
#  Elementos movidos a mano
# =====================================================================================================================

## Lleva cada elemento movido a mano a su sitio nuevo (18/11, Pablo: «que pueda seleccionar un elemento y moverlo de lugar; la
## autorresolución debe seguir funcionando para eliminar errores»). Va al final, con todo ya colocado: no cambia nada de lo que el
## generador decide, solo traslada. Y NO se fía del sitio pedido: prueba primero ese y luego los más cercanos, y se queda con el primero
## en el que el mapa sigue siendo jugable. Si no hay ninguno, el elemento se queda donde estaba y lo dice.
##   · La casilla tiene que ser suelo libre (ni pared, ni agua, ni otra cosa encima).
##   · Lo que bloquea (cofre, jarrón, brasero) no puede partir el mapa ni tapar algo que hay que tocar.
##   · El cofre del tesoro, el de la llave y el inicio no salen de su sala (su papel es de esa sala), y un enemigo no sale de una sala
##     con vigía (el vigía cuenta los de dentro: fuera, la sala quedaría sin nadie a quien vencer).
##   · Después de mover, el mapa entero se tiene que seguir pudiendo completar (`_resoluble`) y la tierra, seguir unida.
func _aplicar_movidos() -> void:
	var origenes: Array = _movidos_pedidos.keys()
	origenes.sort()
	for de in origenes:
		var pedido: Vector2i = _movidos_pedidos[de]
		var movidos_aqui: Array = objetos.filter(func(o: Dictionary) -> bool:
			return (o["c"] as Vector2i) == (de as Vector2i) and MOVIBLES.has(String(o["tipo"])) and not String(o["id"]).begins_with("cat"))
		if movidos_aqui.is_empty():
			avisos.append("En (%d, %d) ya no hay nada que se pueda mover (el mapa ha cambiado): ese movimiento se descarta." % [(de as Vector2i).x, (de as Vector2i).y])
			huerfanos.append({"tipo": "movido", "clave": "%d,%d" % [(de as Vector2i).x, (de as Vector2i).y], "a": pedido, "motivo": "ya no hay nada que mover en esa casilla"})
			continue
		var tipo: String = String(movidos_aqui[0]["tipo"])
		var bloquea: bool = _bloqueos.has(de)
		# ¿De qué sala no puede salir?
		var sala_de: Dictionary = {}
		for s in _vivas():
			if (s["rect"] as Rect2i).has_point(de):
				sala_de = s
		# 3/12: atado a su sala con vigía, TODO lo que el vigía cuenta (TIPOS_DE_VIGIA: antes solo el guerrero y el arquero; un limo o un gólem del reparto por
		# bioma sacado de su sala dejaría al vigía sin él y la sala se abriría antes de tiempo).
		var atado: bool = not sala_de.is_empty() and (tipo == "cofre_tesoro" or tipo == "cofre_llave" or tipo == "inicio"
			or (TIPOS_DE_VIGIA.has(tipo) and sala_de.has("vigia")))
		# Candidatos: el sitio pedido y, si no vale, los de alrededor, de cerca a lejos.
		# Lo que no puede salir de su sala se prueba en TODA su sala (soltarlo lejos lo lleva al borde más cercano de la sala).
		var candidatos: Array = []
		var zona: Rect2i = (sala_de["rect"] as Rect2i) if atado else Rect2i(pedido - Vector2i(6, 6), Vector2i(13, 13))
		for y in range(zona.position.y, zona.end.y):
			for x in range(zona.position.x, zona.end.x):
				var c: Vector2i = Vector2i(x, y)
				if c != (de as Vector2i) and _dentro(c) and _tipo(c) == SUELO and not _ocupada.has(c) and not letras.has(c):
					candidatos.append(c)
		candidatos.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da: int = (a - pedido).length_squared()
			var db: int = (b - pedido).length_squared()
			return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
		var puesto: Vector2i = Vector2i(-1, -1)
		for c in candidatos.slice(0, 40):
			var foto: Array = [lineas.duplicate(), objetos.duplicate(true), _ocupada.duplicate(), _bloqueos.duplicate(), letras.duplicate(), inicio, _llave_barrera.duplicate(true)]
			_ocupada.erase(de)
			_bloqueos.erase(de)
			var vale: bool = _puede_bloquear(c) if bloquea else true
			if vale:
				_trasladar(de, c, bloquea)
				vale = (_componentes(true, _bloqueos)[1] as Array).size() <= 1 and _resoluble()
			if vale:
				puesto = c
				break
			lineas = foto[0]
			objetos = foto[1]
			_ocupada = foto[2]
			_bloqueos = foto[3]
			letras = foto[4]
			inicio = foto[5]
			_llave_barrera = foto[6]
		if puesto.x < 0:
			avisos.append("No se ha podido mover lo de (%d, %d) cerca de (%d, %d): cortaría el paso, dejaría el mapa sin solución o no hay sitio%s. Se queda donde estaba." % [
				(de as Vector2i).x, (de as Vector2i).y, pedido.x, pedido.y, " dentro de su sala" if atado else ""])
			huerfanos.append({"tipo": "movido", "clave": "%d,%d" % [(de as Vector2i).x, (de as Vector2i).y], "a": pedido, "motivo": "no hay sitio válido cerca del pedido"})
			continue
		movidos_hechos[de] = puesto
		if puesto != pedido:
			avisos.append("Lo que movías a (%d, %d) ha quedado en (%d, %d): era el sitio válido más cercano%s." % [pedido.x, pedido.y, puesto.x, puesto.y,
				" (no puede salir de su sala)" if atado else ""])


## Traslada de `de` a `a` todo lo movible que hay en la casilla: el dibujo, la letra del plano, las líneas `; pieza` y lo que el generador
## recuerda de esa casilla (ocupada, bloqueo, inicio, cofre de la llave).
func _trasladar(de: Vector2i, a: Vector2i, bloquea: bool) -> void:
	for o in objetos:
		if (o["c"] as Vector2i) == de and MOVIBLES.has(String(o["tipo"])) and not String(o["id"]).begins_with("cat"):
			o["c"] = a
	if letras.has(de):
		letras[a] = letras[de]
		letras.erase(de)
	# 3/12 (v2): también la línea de un enemigo que es pieza (el reparto por bioma los escribe así: limo, gólem, mouro…). Antes solo se movía su dibujo y la pieza se
	# quedaba donde estaba. Con v1 como siempre, para que los mapas que ya existen salgan igual.
	var piezas_que_siguen: Array = ["jarron", "cofre", "salida", "entrada"]
	if _v2():
		piezas_que_siguen.append_array(PIEZAS_ENEMIGO_MOVIBLES)
	for i in range(lineas.size()):
		var t: PackedStringArray = lineas[i].substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and piezas_que_siguen.has(t[2]) and t[3].to_int() == de.x and t[4].to_int() == de.y and not t[1].begins_with("cat"):
			t[3] = str(a.x)
			t[4] = str(a.y)
			lineas[i] = "; " + " ".join(t)
	_ocupada.erase(de)
	_bloqueos.erase(de)
	_ocupar(a, bloquea)
	if inicio == de:
		inicio = a
	if not _llave_barrera.is_empty():
		var ac: Array = _llave_barrera["act_celdas"]
		for i in range(ac.size()):
			if (ac[i] as Vector2i) == de:
				ac[i] = a


## Con qué suelo se pinta lo que se pisa (17/11). El generador solo escribía suelo `.`, y las juntas del juego salen ENTRE suelos distintos:
## sin esto un mapa generado no tiene ninguna que enseñar. Lo que queda fuera de las salas (pasillos, umbrales) es TIERRA pisada (`g`) y la
## sala del tesoro va enlosada (`R`). En estilo «cueva» no se enlosa: allí `R` es el basalto de la lava. Va lo último y solo toca casillas de
## suelo sin letra propia (un goblin, un brasero o la S mandan sobre el suelo de su casilla).
func _pintar_terreno() -> void:
	if not bool(p["terreno"]):
		return
	if String(p["algoritmo"]) == "bosque":
		# El bosque trae su propio suelo: camino de tierra, claro, hierba corta, hierba alta y vados de piedra. Solo donde sigue habiendo
		# suelo y no hay ya otra letra (inicio, goblins, braseros…); lo que se retocó a mano a pared o agua se queda como está.
		# Tampoco en las salas con un puzle del catálogo (de sala o de barrera): sus pistas tienen que quedar de suelo liso.
		var con_puzle: Array = []
		for s in _vivas():
			if String(s["rol"]) == "puzle" or s.has("activador"):
				con_puzle.append(s["rect"])
		for c in _suelo_bosque:
			var en_puzle: bool = false
			for rp in con_puzle:
				en_puzle = en_puzle or (rp as Rect2i).has_point(c)
			if en_puzle:
				continue
			var l: String = String(_suelo_bosque[c])
			if _tipo(c) != SUELO or letras.has(c) or l == ".":
				continue
			letras[c] = l
			if not _letras_extra.contains(l):
				_letras_extra += l
		return
	var en_sala: Dictionary = {}
	for s in _vivas():
		var r: Rect2i = s["rect"]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				en_sala[Vector2i(x, y)] = String(s["rol"])
	var losas: bool = String(p["estilo"]) != "cueva"
	for y in range(h):
		for x in range(w):
			var c: Vector2i = Vector2i(x, y)
			if g[y * w + x] != SUELO or letras.has(c):
				continue
			var ch: String = ""
			if not en_sala.has(c):
				ch = "g"
			elif losas and String(en_sala[c]) == "tesoro":
				ch = "R"
			if ch != "":
				letras[c] = ch
				if not _letras_extra.contains(ch):
					_letras_extra += ch


# =====================================================================================================================
#  Barreras: puerta o puente + activador, y el vínculo entre los dos
# =====================================================================================================================

## Dónde puede ir una barrera. Con puertas (salas, pagina): cada puerta abierta. Sin ellas (cueva): cada estrechamiento de una o dos casillas
## entre dos paredes. Que de verdad corte el mapa lo comprueba `_intentar_barrera`.
func _pasos_candidatos() -> Array:
	var res: Array = []
	for pu in puertas:
		if String(pu["tipo"]) == "paso" and not _ocupada.has(pu["c"]):
			res.append({"celdas": [pu["c"]], "puerta": pu})
	if res.is_empty():
		for y in range(1, h - 1):
			var x: int = 1
			while x < w - 1:
				if g[y * w + x] != SUELO:
					x += 1
					continue
				var x0: int = x
				while g[y * w + x] == SUELO:
					x += 1
				if x - x0 <= 2 and g[y * w + x0 - 1] == MURO and g[y * w + x] == MURO:
					var tramo: Array = []
					for xx in range(x0, x):
						tramo.append(Vector2i(xx, y))
					res.append({"celdas": tramo, "puerta": null})
		for x in range(1, w - 1):
			var y: int = 1
			while y < h - 1:
				if g[y * w + x] != SUELO:
					y += 1
					continue
				var y0: int = y
				while g[y * w + x] == SUELO:
					y += 1
				if y - y0 <= 2 and g[(y0 - 1) * w + x] == MURO and g[y * w + x] == MURO:
					var tramo2: Array = []
					for yy in range(y0, y):
						tramo2.append(Vector2i(x, yy))
					res.append({"celdas": tramo2, "puerta": null})
	_barajar(res)
	res = res.slice(0, 22)
	# Salas de 2 a 4 puertas: se puede cerrar una y tapiar las demás (la sala entera queda detrás de la barrera).
	var de_sala: Array = []
	for s in _vivas():
		var ps: Array = _puertas_de(int(s["id"]))
		var todas_paso: bool = String(s["rol"]) == "" and ps.size() >= 2 and ps.size() <= 4
		for pu in ps:
			todas_paso = todas_paso and String(pu["tipo"]) == "paso" and not _ocupada.has(pu["c"])
		if todas_paso:
			var k: int = _azar(0, ps.size() - 1)
			var otras: Array = ps.duplicate()
			otras.remove_at(k)
			de_sala.append({"celdas": [ps[k]["c"]], "puerta": ps[k], "tapiar": otras})
	_barajar(de_sala)
	res.append_array(de_sala.slice(0, 12))
	return res


## 24/11 (Pablo: «mételo como un puente más»): la barrera PRECIPICIO. Las casillas del paso pasan a ser vacío (letra « ») y se cruzan con el
## puente de tierra (tierra + suelo + flecha, +1 casilla por línea) lanzado desde el suelo de un lado: no hay activador ni reglas, lo abre el hechizo. Se ahonda a lo largo
## del paso hasta `ancho_precipicio` casillas mientras siga siendo un pasillo (pared a los dos lados), así en una puerta de sala queda de 1 y en
## un pasillo de cueva o de bosque, del hondo pedido. Tiene que quedar suelo libre delante y detrás (de donde nace el puente y donde llega).
func _barrera_precipicio(celdas: Array, n: int) -> bool:
	var c0: Vector2i = celdas[0]
	var eje: Vector2i = Vector2i.ZERO
	for e in [Vector2i(1, 0), Vector2i(0, 1)]:
		var ok: bool = true
		for c in celdas:
			ok = ok and _tipo((c as Vector2i) - e) == SUELO and _tipo((c as Vector2i) + e) == SUELO
		if ok:
			eje = e
			break
	if eje == Vector2i.ZERO:
		return false
	var trav: Vector2i = Vector2i(eje.y, eje.x)
	# Las celdas del tramo, ordenadas a lo ancho: sus dos extremos tienen que dar a pared en cada capa.
	var ancho: Array = celdas.duplicate()
	ancho.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x + a.y < b.x + b.y)
	var capas: Array = [0]
	var hondo: int = clampi(int(p.get("ancho_precipicio", 2)), 1, 5)
	while capas.size() < hondo:
		var puesta: bool = false
		for j in [int(capas.max()) + 1, int(capas.min()) - 1]:
			if _capa_pasillo(ancho, eje * j, trav):
				capas.append(j)
				puesta = true
				break
		if not puesta:
			break
	var jmin: int = int(capas.min())
	var jmax: int = int(capas.max())
	var todas: Array = []
	for j in capas:
		for c in ancho:
			todas.append((c as Vector2i) + eje * int(j))
	for c in todas:
		if _ocupada.has(c) or (c as Vector2i).distance_squared_to(inicio) < 9 or (_toca_fija(c) and not _receta_activa()):     # 3/12 (v2): tampoco ahondado dentro de una sala fijada (salvo el de una unión de la receta)
			return false
	for c in ancho:
		var antes: Vector2i = (c as Vector2i) + eje * (jmin - 1)
		var despues: Vector2i = (c as Vector2i) + eje * (jmax + 1)
		if _tipo(antes) != SUELO or _tipo(despues) != SUELO or _ocupada.has(antes) or _ocupada.has(despues):
			return false
	var bid: String = "precipicio_%d" % n
	for c in todas:
		_ocupar(c)
		precipicio.append(c)
		_suelo_bosque.erase(c)
	barreras_precipicio.append({"id": bid, "celdas": todas, "hondo": capas.size(), "pos": c0})
	_avisar_si_falta_puente()
	return true


## ¿La capa `ancho` + `desplaza` es pasillo? Todo suelo libre y, a los dos lados, pared.
func _capa_pasillo(ancho: Array, desplaza: Vector2i, trav: Vector2i) -> bool:
	for c in ancho:
		var q: Vector2i = (c as Vector2i) + desplaza
		if _tipo(q) != SUELO or _ocupada.has(q):
			return false
	var a: Vector2i = (ancho[0] as Vector2i) + desplaza - trav
	var b: Vector2i = (ancho.back() as Vector2i) + desplaza + trav
	return _tipo(a) == MURO and _tipo(b) == MURO


## Con `tapiar` (una sala de varias puertas): primero se tapian las otras puertas, si el resto del mapa sigue unido; así la que queda es paso obligado.
func _intentar_barrera(paso: Dictionary, n: int, vivas: Array, cueva: bool) -> bool:
	var g0: PackedByteArray = g.duplicate()
	var tap: Array = paso.get("tapiar", [])
	# 3/12 (v2): ni el paso ni las puertas que se tapian pueden tocar una sala fijada (una tirada de barreras no cambia nada dentro de ella).
	for c in paso["celdas"]:
		if _toca_fija(c):
			return false
	for pu in tap:
		if _toca_fija(pu["c"]):
			return false
	for pu in tap:
		g[int(pu["c"].y) * w + int(pu["c"].x)] = MURO
	if not tap.is_empty() and (_componentes()[1] as Array).size() > 1:
		g = g0
		return false
	var n_b: int = _barreras.size()
	var n_bp: int = barreras_precipicio.size()
	if _intentar_barrera_b(paso, n, vivas, cueva):
		for pu in tap:
			puertas.erase(pu)
		# 3/12: el paso que cierra cada barrera, para que `fijar_sala` pueda congelar las que tocan la sala.
		var nueva: Dictionary = _barreras.back() if _barreras.size() > n_b else (barreras_precipicio.back() if barreras_precipicio.size() > n_bp else {})
		if not nueva.is_empty():
			_pasos_barrera[String(nueva["id"])] = {"tipo": String(nueva.get("tipo", "precipicio")), "celdas": _celdas_texto(paso["celdas"]),
				"tapiar": _celdas_texto(tap.map(func(pu: Dictionary) -> Vector2i: return pu["c"]))}
		return true
	g = g0
	return false


## 3/12: casillas ↔ texto «x,y» (lo que `fijar_sala` guarda: cabe en el JSON de la línea `; generador`).
static func _celdas_texto(celdas: Array) -> Array:
	var res: Array = []
	for c in celdas:
		res.append("%d,%d" % [int(c.x), int(c.y)])
	return res


static func _celdas_de_texto(textos: Variant) -> Array:
	var res: Array = []
	if textos is Array:
		for t in textos:
			var xy: PackedStringArray = String(t).split(",")
			if xy.size() == 2:
				res.append(Vector2i(int(xy[0]), int(xy[1])))
	return res


## 3/12 (v2): las barreras CONGELADAS con las salas fijadas (`salas_fijas[id].barreras`), antes que las de la tirada: una barrera que tocaba la sala al
## fijarla se rehace en el mismo paso y del mismo tipo (su activador sí puede ir a otra sala libre). Sin esto, fijar una sala le quitaba la barrera (las de
## la tirada no pueden tocar una sala fijada) y la sala cambiaba al fijarla. Lo que no se puede rehacer se avisa.
func _barreras_de_fijas(vivas: Array, cueva: bool) -> void:
	var f: Variant = p.get("salas_fijas", {})
	if not _v2() or not f is Dictionary:
		return
	var ids: Array = (f as Dictionary).keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	for k in ids:
		var fija: Variant = f[k]
		if not fija is Dictionary or not (fija as Dictionary).get("barreras") is Array:
			continue
		for bz in fija["barreras"]:
			if not bz is Dictionary:
				continue
			var celdas: Array = _celdas_de_texto(bz.get("celdas"))
			if celdas.is_empty():
				continue
			var paso: Dictionary = {"celdas": celdas, "puerta": null, "tipo": String(bz.get("tipo", ""))}
			var tap_c: Array = _celdas_de_texto(bz.get("tapiar"))
			var tap: Array = []
			for pu in puertas:
				if (pu["c"] as Vector2i) == celdas[0] and String(pu["tipo"]) == "paso":
					paso["puerta"] = pu
				elif tap_c.has(pu["c"]):
					tap.append(pu)
			if not tap.is_empty():
				paso["tapiar"] = tap
			_barrera_de_fija = true
			var hecha: bool = _intentar_barrera(paso, _barreras.size() + barreras_precipicio.size() + 1, vivas, cueva)
			_barrera_de_fija = false
			if not hecha:
				avisos.append("La barrera (%s) de la sala fijada %d en (%d, %d) no se ha podido rehacer: suelta la sala y vuelve a fijarla." % [String(bz.get("tipo", "")), int(k), celdas[0].x, celdas[0].y])


func _intentar_barrera_b(paso: Dictionary, n: int, vivas: Array, cueva: bool) -> bool:
	var celdas: Array = paso["celdas"]
	var solo_llave: Dictionary = {}
	if not _llave_barrera.is_empty():
		for c in _llave_barrera["celdas"]:
			solo_llave[c] = true
	var bloq: Dictionary = solo_llave.duplicate()
	for c in celdas:
		if _ocupada.has(c) or (c as Vector2i).distance_squared_to(inicio) < 9:
			return false
		for b in _barreras:                          # ni pegada a otra barrera: dos puentes juntos se leen como uno
			for cb0 in b["celdas"]:
				if (c as Vector2i).distance_squared_to(cb0) <= 8:
					return false
		for cp in precipicio:                        # 24/11: ni junto al precipicio del paso de tierra (su agua dejaría el puente sin orilla donde llegar)
			if (c as Vector2i).distance_squared_to(cp) <= 16:
				return false
		bloq[c] = true
	# ¿Corta de verdad? Tiene que dejar bastante mapa a cada lado.
	var base: PackedInt32Array = _distancias(inicio, solo_llave)
	var antes: PackedInt32Array = _distancias(inicio, bloq)
	var n_antes: int = 0
	var n_despues: int = 0
	for i in range(w * h):
		if antes[i] >= 0:
			n_antes += 1
		elif base[i] >= 0 and not bloq.has(Vector2i(i % w, i / w)):
			n_despues += 1
	if n_antes < 12 or n_despues < 12:
		return false
	# El tipo, al azar entre los permitidos: puerta (solo en una puerta de sala), puente plegado y precipicio (24/11).
	var tipos: Array = []
	if paso["puerta"] != null and (bool(p["b_braseros"]) or bool(p["b_placa"])):
		tipos.append("puerta")
	if bool(p["b_puente"]) and (bool(p["b_braseros"]) or bool(p["b_placa"])):
		tipos.append("puente")
	if bool(p.get("b_precipicio", false)):
		tipos.append("precipicio")
	if String(paso.get("tipo", "")) != "":
		tipos = [String(paso["tipo"])] if tipos.has(String(paso["tipo"])) else []     # 3/12: la barrera congelada de una sala fijada, del mismo tipo
	if tipos.is_empty():
		return false
	var tipo: String = String(tipos[_azar(0, tipos.size() - 1)])
	if tipo == "precipicio":
		if not _barrera_precipicio(celdas, n):
			return false
		if paso["puerta"] != null:
			paso["puerta"]["tipo"] = "barrera"         # que ningún cerrojo ni otra barrera vuelva a usar esa puerta
		return true
	var puente: bool = tipo == "puente"
	# El activador: en una sala a la que se llega sin cruzar esta barrera, cuanto más lejos del inicio mejor.
	var salas_antes: Array = []
	for s in vivas:
		var cs: Vector2i = _centro_libre(s)
		if cs.x >= 0 and antes[cs.y * w + cs.x] >= 0 and not s.has("activador") and not _reservada(int(s["id"])):
			s["_d"] = antes[cs.y * w + cs.x]
			salas_antes.append(s)
	salas_antes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["_d"]) > int(b["_d"]) or (int(a["_d"]) == int(b["_d"]) and int(a["id"]) < int(b["id"])))
	# Las plantillas del catálogo que valen de activador (`; tipo salida` + `; barrera si`), según lo que se permita en el panel:
	# «braseros» = las que acaban en un contador (señal `todos`); «placa» = las que acaban en una placa (señal `pulsado`).
	var cat: Dictionary = Catalogo.todos()
	var plantillas: Array = []
	var ids: Array = cat.keys()
	ids.sort()
	for cid in ids:
		var e: Dictionary = cat[cid]
		if String(e["tipo"]) != "salida" or not bool(e["barrera"]) or not String(e["activa"]).contains("."):
			continue
		var senal: String = String(e["activa"]).split(".")[1]
		if (senal == "todos" and not bool(p["b_braseros"])) or (senal == "pulsado" and not bool(p["b_placa"])):
			continue
		if not _vale_plantilla(e):
			continue                                     # 24/11: un activador que la jugadora no puede resolver cerraría el mapa para siempre (o uno sin aceptar, en un mapa oficial)
		plantillas.append(cid)
	_barajar(plantillas)
	var bid: String = ("puente_%d" if puente else "puerta_%d") % n
	var c0: Vector2i = celdas[0]
	# Se estampa el activador, se pone la barrera y se comprueba que el mapa entero se sigue pudiendo completar; si no, se deshace
	# y se prueba con la siguiente sala o la siguiente plantilla.
	for cid in plantillas:                           # primero la plantilla (al azar) y luego dónde cabe: así salen repartidas
		# 3/12 (fase 3): con v2 una plantilla no se repite en el nivel: ni la de un puzle ya puesto ni la de otro activador.
		if _v2() and (_usadas_barrera.has(cid) or puzles_puestos.values().has(cid)):
			continue
		for s in salas_antes.slice(0, 6):
			if not _entrada_vale(s, cat[cid]):
				continue
			var foto: Array = [g.duplicate(), lineas.duplicate(), objetos.duplicate(), _ocupada.duplicate(), _bloqueos.duplicate(), letras.duplicate(),
				_puentes.duplicate(), _activadores.duplicate(), _barreras.duplicate(), _letras_extra, _n_cat, s["rect"]]
			if _poner_puzle(s, String(cid), _nv, true) != "":
				continue
			var aid: String = _ultimo_act
			var bien: bool = aid != ""
			for c in celdas:                             # la plantilla no puede haber tocado el paso que se va a cerrar
				bien = bien and _tipo(c) == SUELO and not _ocupada.has(c)
			if bien:
				if puente:
					var txt: PackedStringArray = PackedStringArray()
					for c in celdas:
						g[int(c.y) * w + int(c.x)] = AGUA
						_puentes[c] = true
						txt.append("%d,%d" % [int(c.x), int(c.y)])
					lineas.append("; pieza %s puente %d %d celdas=%s" % [bid, c0.x, c0.y, "+".join(txt)])
				else:
					lineas.append("; pieza %s puerta %d %d" % [bid, c0.x, c0.y])
				for c in celdas:
					_ocupar(c)
					_objeto(c, "puente" if puente else "puerta", bid)
				_barreras.append({"id": bid, "tipo": "puente" if puente else "puerta", "celdas": celdas, "pos": c0, "act": aid})
				if _resoluble():
					if paso["puerta"] != null:
						paso["puerta"]["tipo"] = "barrera"
					_usadas_barrera[cid] = true                 # 3/12: (con v2 no se repite; con v1 no se mira)
					return true
			g = foto[0]
			lineas = foto[1]
			objetos = foto[2]
			_ocupada = foto[3]
			_bloqueos = foto[4]
			letras = foto[5]
			_puentes = foto[6]
			_activadores = foto[7]
			_barreras = foto[8]
			_letras_extra = foto[9]
			_n_cat = foto[10]
			s["rect"] = foto[11]
			s.erase("activador")
	return false


## ¿Se llega a todas estas casillas? Una que bloquea (brasero, bloque, cofre) vale si se llega a una de sus vecinas.
func _alcanza(alc: PackedInt32Array, celdas: Array) -> bool:
	for c in celdas:
		var si: bool = alc[int(c.y) * w + int(c.x)] >= 0
		for d in DIRS:
			var v: Vector2i = (c as Vector2i) + d
			si = si or (_dentro(v) and alc[v.y * w + v.x] >= 0)
		if not si:
			return false
	return true


## Juega el mapa en abstracto: con todo cerrado, abre cada barrera cuyo activador se alcanza y repite. ¿Acaban todas abiertas?
func _resoluble() -> bool:
	var abiertas: Dictionary = {}
	var total: int = _barreras.size() + (0 if _llave_barrera.is_empty() else 1)
	for _v in range(total + 1):
		var bloq: Dictionary = {}
		for b in _barreras:
			if not abiertas.has(b["id"]):
				for c in b["celdas"]:
					bloq[c] = true
		if not _llave_barrera.is_empty() and not abiertas.has("_llave"):
			for c in _llave_barrera["celdas"]:
				bloq[c] = true
		var alc: PackedInt32Array = _distancias(inicio, bloq)
		var cambio: bool = false
		for b in _barreras:
			var a: String = String(b["act"])
			if not abiertas.has(b["id"]) and _activadores.has(a) and _alcanza(alc, _activadores[a]["celdas"]):
				abiertas[b["id"]] = true
				cambio = true
		if not _llave_barrera.is_empty() and not abiertas.has("_llave") and _alcanza(alc, _llave_barrera["act_celdas"]):
			abiertas["_llave"] = true
			cambio = true
		if not cambio:
			break
	return abiertas.size() == total


## Aplica los enlaces a mano, escribe las reglas (activador → flag → barrera, para que lo abierto siga abierto al volver de otro nivel)
## y deja en `enlaces` lo que la vista dibuja. Lo que no cuadra va a `errores`.
func _emitir_barreras(nv: String) -> void:
	for b in _barreras:
		if _enlaces_mano.has(b["id"]):
			var a: String = String(_enlaces_mano[b["id"]])
			if a == "" or _activadores.has(a):
				b["act"] = a
	for b in _barreras:
		var nombre: String = "El puente" if String(b["tipo"]) == "puente" else "La puerta"
		var pos: Vector2i = b["pos"]
		if String(b["act"]) == "":
			errores.append("%s «%s» de (%d, %d) no está enlazada a nada que la abra." % [nombre, String(b["id"]), pos.x, pos.y])
			enlaces.append({"de": Vector2i(-1, -1), "a": pos, "de_id": "", "a_id": b["id"], "fijo": false})
			continue
		var act: Dictionary = _activadores[String(b["act"])]
		var flag: String = "%s.%s.abierta" % [nv, String(b["id"])]
		lineas.append("; puzle resuelve_%s cuando=%s.%s hace=flag.poner(%s)" % [String(b["id"]), String(act["id"]), String(act["senal"]), flag])
		lineas.append("; puzle abre_%s cuando=flag.%s hace=%s.%s" % [String(b["id"]), flag, String(b["id"]), "tender" if String(b["tipo"]) == "puente" else "abrir"])
		enlaces.append({"de": act["pos"], "a": pos, "de_id": act["id"], "a_id": b["id"], "fijo": false})
	if not _llave_barrera.is_empty():
		enlaces.append({"de": _llave_barrera["act_celdas"][0], "a": _llave_barrera["celdas"][0], "de_id": "cofre_llave", "a_id": "puerta_tesoro", "fijo": true})
	if errores.is_empty() and not _resoluble():
		errores.append("Con estos enlaces el mapa no se puede completar: algún activador queda detrás de la barrera que abre.")


## Un sitio para algo que bloquea su casilla: lo más cerca posible del centro de la sala; mejor si la casilla de debajo no es pared
## (la pared del sur tapa a la cámara lo que tiene justo encima).
func _sitio_bloqueo(s: Dictionary, evitar_sur: bool) -> Vector2i:
	var r: Rect2i = s["rect"]
	var centro: Vector2 = Vector2(r.position) + Vector2(r.size - Vector2i.ONE) * 0.5
	var celdas: Array = _celdas_sala(s)
	celdas.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: float = Vector2(a).distance_squared_to(centro)
		var db: float = Vector2(b).distance_squared_to(centro)
		return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	for pasada in range(2 if evitar_sur else 1):
		for c in celdas:
			if evitar_sur and pasada == 0 and _tipo(c + Vector2i(0, 1)) == MURO:
				continue
			if _puede_bloquear(c):
				return c
	return Vector2i(-1, -1)


## 20/11 · Las salas de cámara (CamaraSalas): la caja del suelo de cada sala viva, pistas incluidas (el estampado de un puzle
## ya agranda su `rect`). Con el algoritmo «cueva» no hay: sus «claros» no son salas cerradas y la cámara se confina solo al mapa.
## Avisa de las salas que obligan a acercar mucho la cámara (en 16:9, por debajo de ZOOM_AVISO).
const ZOOM_AVISO: float = 4.0
const CamaraSalas = preload("res://presentacion/camara_salas.gd")
const LADO_CASILLA: float = 2.3      ## S de la maqueta

func _salas_camara() -> Array:
	var r: Array = []
	if ["cueva", "bosque"].has(String(p.get("algoritmo", "salas"))) or not bool(p.get("camara_sala", true)):
		return r                       # el bosque es espacio abierto: la cámara solo se frena en el borde del mapa
	for s in _vivas():
		var caja: Rect2i = Rect2i()
		var hay: bool = false
		var rs: Rect2i = (s["rect"] as Rect2i).intersection(Rect2i(0, 0, w, h))
		for i in range(rs.size.x * rs.size.y):
			var c: Vector2i = rs.position + Vector2i(i % rs.size.x, i / rs.size.x)
			if _tipo(c) == MURO:
				continue      # el agua y lo que se cruza también es de la sala
			caja = caja.expand(c) if hay else Rect2i(c, Vector2i.ZERO)
			hay = true
		if not hay:
			continue
		caja.size += Vector2i.ONE
		r.append(caja)
		var z: float = CamaraSalas.zoom_que_cabe_en(caja.size, LADO_CASILLA)
		if z < ZOOM_AVISO:
			var cuanto: String = "hasta %.1f (de serie 6)" % z if z >= CamaraSalas.ZOOM_MINIMO_SALA else "al máximo (%.1f) y aun así no cabe: se verá algo de fuera" % CamaraSalas.ZOOM_MINIMO_SALA
			avisos.append("Sala de %d×%d en %d,%d: la cámara tendrá que acercarse %s. Agrándala o júntala con otra." % [caja.size.x, caja.size.y, caja.position.x, caja.position.y, cuanto])
	return r


func _resultado() -> Dictionary:
	var filas: PackedStringArray = PackedStringArray()
	var hueco: Dictionary = {}
	for c in precipicio:
		hueco[c] = true
	if not hueco.is_empty() and not _letras_extra.contains(" "):
		_letras_extra += " "                       # el precipicio del paso de tierra: casillas sin suelo
	for y in range(h):
		var fila: String = ""
		for x in range(w):
			fila += " " if hueco.has(Vector2i(x, y)) else String(letras.get(Vector2i(x, y), LETRA[g[y * w + x]]))
		filas.append(fila)
	var n_enem: int = 0
	var n_cofres: int = 0
	var n_jarrones: int = 0
	for o in objetos:
		match String(o["tipo"]):
			"guerrero", "arquero", "limo", "golem", "chaman", "mouro", "elemental", "gatopedro", "verraco", "asesino", "goblin_escudo", "goblin_coraza", "compana", "coca", "dragon_jefe", "loberno":
				n_enem += 1
			"cofre_tesoro", "cofre_llave", "cofre_comun", "cofre_epico", "cofre_legendario":
				n_cofres += 1
			"jarron":
				n_jarrones += 1
	var pisable: int = w * h - g.count(MURO)
	# 30/11: cuántas salas lleva el mapa de cada tipo (puzle · combate del catálogo · campamento · jefe), para contar y repartir combate y puzle por separado.
	var tipos_sala: Dictionary = Catalogo.contar_tipos(puzles_puestos, CAMPAMENTO, JEFES.keys())
	tipos_sala["campamento"] = 0
	tipos_sala["jefe"] = 0
	for sv in _vivas():
		if String(sv["rol"]) == "campamento":
			tipos_sala["campamento"] = int(tipos_sala["campamento"]) + 1
		elif String(sv["rol"]) == "jefe":
			tipos_sala["jefe"] = int(tipos_sala["jefe"]) + 1
	var cam: Array = _salas_camara()
	# 3/12 (fase 3): qué salas con plantilla van reflejadas (sala → bool; solo las que llevan una plantilla del catálogo como puzle; con v1, todas false).
	var espejos: Dictionary = {}
	for sv in _vivas():
		if puzles_puestos.has(int(sv["id"])) and Catalogo.todos().has(String(puzles_puestos[int(sv["id"])])):
			espejos[int(sv["id"])] = bool(sv.get("espejo", false))
	return {
		"espejos": espejos,
		"salas_camara": cam, "tiro": tiro_stats,
		"parametros": p.duplicate(), "ancho": w, "alto": h, "filas": filas, "inicio": inicio,
		"salas": _vivas(), "puertas": puertas, "objetos": objetos, "lineas": lineas, "avisos": avisos,
		"arqueros": bool(p.get("_arqueros", false)) or _arqueros_cat, "retoques": _retoques,
		"errores": errores, "enlaces": enlaces, "enlaces_mano": _enlaces_mano, "activadores": _activadores.keys(), "barreras": _barreras.size(),
		"puzles": puzles_puestos, "puzles_mano": _puzles_mano, "cruzables": _puentes.keys(), "letras_extra": _letras_extra, "precipicio": precipicio, "barreras_precipicio": barreras_precipicio,
		"recolectables": recolectables_hechos, "zonas_recolectables": zonas_recolectables, "fuentes": fuentes_hechas, "botin_zona": botin_zona(),
		"cabana": _cabana_hecha, "movidos": movidos_hechos, "movidos_pedidos": _movidos_pedidos, "anadidos": anadidos_hechos, "apariciones": apariciones_hechas, "salas_enlazables": _salas_enlazables(),
		"plano": _plano_dado, "huerfanos": huerfanos,       # 2/12: el plano congelado con que se generó ({} = desde la semilla; el exportador lo guarda en `; plano`) y los retoques que no encajan
		"lugares": lugares_puestos,                         # 3/12: los lugares únicos estampados ({plantilla, sala, inst, rect, marco, desplaza}; el exportador pone su `; pide_escena`)
		# 3/12 (fase 4): lo que se ha aplicado de cada retoque nuevo (lo que no, está en `huerfanos`) y los nombres de las salas (de `titulos_claros` y `nombres_salas`).
		"piezas_hechas": piezas_hechas, "quitados_hechos": quitados_hechos, "premios_hechos": premios_hechos, "pincel_hecho": pincel_hecho, "nombres_salas": nombres_de_salas(),
		"vestido": vestido_hecho,                            # 11/12: las piezas del vestido de cueva con su id, para verlas y retocarlas (ver VESTIDO_RETOQUES)

		"stats": {"salas": _vivas().size(), "puertas": puertas.size(), "enemigos": n_enem, "cofres": n_cofres, "jarrones": n_jarrones,
			"suelo": pisable, "agua": g.count(AGUA), "ocupacion": pisable / float(maxi(1, w * h)), "tipos_sala": tipos_sala},
	}


# =====================================================================================================================
#  Catálogo de puzles: una plantilla estampada en una sala (catalogo_puzles.gd)
# =====================================================================================================================

## Los puzles pedidos a mano (sala → puzle) y después los automáticos (`puzles`), en salas que aún no tienen papel.
func _colocar_catalogo(vivas: Array, nv: String) -> void:
	var cat: Dictionary = Catalogo.todos()
	if _receta_activa():
		_poner_receta(nv)                               # 3/12: con receta, sus papeles y sus plantillas antes que nada (los lugares, los primeros)
	# 2/12: el estado de justo antes de poner puzles, para probar plantillas sobre una copia (`alternativas_para`).
	_foto_catalogo = _foto_cruda(["rng", "_foto_plano", "_plano_dado", "_foto_catalogo"])
	_poner_a_mano(vivas, nv)
	_reservar_jefe(vivas)                               # 24/11: la sala del jefe, antes de los automáticos (que se quedaban con las salas grandes)
	if cat.is_empty():
		return
	var quiero: int = clampi(int(p["puzles"]), 0, 12)
	# 30/11 (Pablo: «generar salas de combate como un puzzle más»): las plantillas `; tipo combate` se reparten aparte, con `puzles_combate` (parámetro opcional: no está en los de serie, así que la línea
	# `; generador {…}` de los mapas que ya existen no cambia). `puzles` NUNCA las reparte: los mapas de siempre salen igual. A mano (pestaña «Puzles», `; puzles` de las tablas) valen como cualquier id.
	var quiero_c: int = clampi(int(p.get("puzles_combate", 0)), 0, 12)
	if _v2():
		_repartir_v2(vivas, nv, cat, quiero, quiero_c)      # 2/12: reparto estable (ver `_repartir_v2`)
		return
	if quiero > 0:
		_repartir_catalogo(vivas, nv, cat, quiero, false)
	if quiero_c > 0:
		_repartir_catalogo(vivas, nv, cat, quiero_c, true)


## Los puzles pedidos a mano (`puzles_mano`), por orden de sala. `hasta` >= 0: solo los de salas de id menor (lo que va antes de esa sala; `alternativas_para`).
func _poner_a_mano(vivas: Array, nv: String, hasta: int = -1) -> void:
	var cat: Dictionary = Catalogo.todos()
	var a_mano: Array = _puzles_mano.keys()
	a_mano.sort()
	# 3/12: los LUGARES únicos primero (reservan su sitio antes que ningún puzle). Sin lugares, el orden de siempre.
	var lugares_m: Array = a_mano.filter(func(k: Variant) -> bool: return Catalogo.es_lugar(cat.get(String(_puzles_mano[k]), {})))
	if not lugares_m.is_empty():
		a_mano = lugares_m + a_mano.filter(func(k: Variant) -> bool: return not lugares_m.has(k))
	for sid in a_mano:
		if hasta >= 0 and int(sid) >= hasta:
			continue
		var cid: String = String(_puzles_mano[sid])
		var s: Dictionary = {}
		for v in vivas:
			if int(v["id"]) == int(sid):
				s = v
		if s.is_empty():
			avisos.append("El puzle «%s» estaba puesto en la sala %d, que ya no existe." % [cid, int(sid)])
			huerfanos.append({"tipo": "puzle", "clave": str(int(sid)), "puzle": cid, "motivo": "la sala ya no existe"})
		elif _lugar_con_papel(s, cid) and String(s["rol"]) == "inicio":
			pass                                           # 12/12: el lugar del claro de inicio ya se puso (o se avisó) en el paso 1 de `_poblar`
		elif String(s["rol"]) != "" and String(s["rol"]) != "grande" and not _lugar_con_papel(s, cid):
			avisos.append("El puzle «%s» no se pone en la sala %d: es la sala de %s." % [cid, int(sid), String(s["rol"])])
			huerfanos.append({"tipo": "puzle", "clave": str(int(sid)), "puzle": cid, "motivo": "es la sala de %s" % String(s["rol"])})
		elif cid == CAMPAMENTO:
			# 24/11 (Pablo: «los campamentos como "puzzles", para meter salas de enemigos temáticas»): la sala queda reservada y el
			# campamento se monta en su paso (4d, `_poner_campamentos`), que pone su empalizada, su gente, su vigía y su cofre.
			s["rol"] = "puzle"
			s["camp_mano"] = true
			puzles_puestos[int(s["id"])] = CAMPAMENTO
		elif JEFES.has(cid):
			# 24/11 (Pablo: «salas de jefe para los enemigos grandes»): como el campamento, la sala queda reservada y el jefe se monta en `_poner_jefes`.
			s["rol"] = "puzle"
			s["jefe_mano"] = cid
			puzles_puestos[int(s["id"])] = cid
		else:
			var motivo: String = _poner_puzle(s, cid, nv)
			if motivo != "":
				avisos.append("El puzle «%s» no se ha podido poner en la sala %d: %s" % [cid, int(sid), motivo])
				huerfanos.append({"tipo": "puzle", "clave": str(int(sid)), "puzle": cid, "motivo": motivo})
			elif cat.has(cid) and not Catalogo.se_puede(cat[cid], runas()):
				# Puesto a mano aunque no se pueda resolver con las runas elegidas (la «búsqueda a mano» del panel lo permite): se dice.
				avisos.append("El puzle «%s» de la sala %d NO se puede resolver con las runas elegidas: pide %s." % [cid, int(sid), Catalogo.necesita_dicho(cat[cid])])
			elif cat.has(cid) and bool(p.get("solo_aceptados", false)) and not Catalogo.aceptado(cat[cid]):
				avisos.append("El puzle «%s» de la sala %d aún no está ACEPTADO en playtest (está «%s»): este mapa pide solo aceptados." % [cid, int(sid), String(cat[cid]["validacion"])])


## 12/12 (Pablo: «adaptar el generador para admitir entradas y salidas únicas»): ¿puede ir la plantilla `cid` en la sala `s` AUNQUE tenga papel? Solo un LUGAR
## único en la sala de inicio o en la de una salida, y sin receta (con receta, las salidas son nodos). La sala conserva su papel: el lugar es la llegada o la
## salida del nivel (la boca de los túneles, el portón de leño) y dice en qué casillas van (`; llegada`, `; salida_en` de su plantilla).
func _lugar_con_papel(s: Dictionary, cid: String) -> bool:
	var rol: String = String(s.get("rol", ""))
	var cat: Dictionary = Catalogo.todos()
	if _receta_activa():
		return rol == "inicio" and cid == _rec_lugar_inicio()      # 31/12: con receta, el lugar que pida el nodo `inicio`
	if rol != "inicio" and rol != "salida":
		return false
	return cat.has(cid) and Catalogo.es_lugar(cat[cid])


## 12/12: el lugar único pedido a mano para la sala de INICIO, estampado ya (paso 1 de `_poblar`, antes de poner la salida de vuelta): la `S` pasa a su
## `; llegada` (o a la `S` del lugar). true si se puso. Si no cabe, se avisa y la sala se queda como siempre.
func _poner_lugar_de_inicio(s: Dictionary, nv: String) -> bool:
	var cid: String = _rec_lugar_inicio() if _receta_activa() else ""
	for k in _puzles_mano:
		if int(k) == int(s["id"]) and cid == "":
			cid = String(_puzles_mano[k])
	if cid == "" or not _lugar_con_papel(s, cid):
		return false
	var vieja: Vector2i = inicio
	letras.erase(vieja)                                # la casilla del inicio queda libre: el lugar la puede pisar (`_estampar` mueve la S)
	_ocupada.erase(vieja)
	var motivo: String = _poner_puzle(s, cid, nv)
	if motivo == "":
		return true
	letras[vieja] = "S"
	_ocupar(vieja)
	avisos.append("El lugar «%s» no se ha podido poner en la sala de inicio (%d): %s" % [cid, int(s["id"]), motivo])
	huerfanos.append({"tipo": "puzle", "clave": str(int(s["id"])), "puzle": cid, "motivo": motivo})
	return false


## 12/12: la S del mapa, a la casilla `c` (la llegada de un lugar puesto en la sala de inicio). No toca la casilla vieja (ya está libre o es del lugar) y cambia
## el objeto y la línea por copias, para que la foto de `_estampar` los pueda deshacer.
func _inicio_a(c: Vector2i) -> void:
	inicio = c
	letras[c] = "S"
	_ocupar(c)
	for i in range(objetos.size()):
		if String(objetos[i]["tipo"]) == "inicio":
			var o2: Dictionary = (objetos[i] as Dictionary).duplicate()
			o2["c"] = c
			objetos[i] = o2
	for i in range(lineas.size()):
		if String(lineas[i]).begins_with("; pieza inicio entrada "):
			lineas[i] = "; pieza inicio entrada %d %d" % [c.x, c.y]


## 12/12: la salida `n` en la casilla `c` que dice el lugar (`; salida_en`), con sus claves de más.
func _poner_salida_en(c: Vector2i, destino: String, n: int, extra: String) -> void:
	_ocupar(c)
	_objeto(c, "salida", "a_salida_%d" % n)
	lineas.append(("; pieza a_salida_%d salida %d %d a=%s %s" % [n, c.x, c.y, destino, extra]).strip_edges())


## El reparto automático de plantillas en salas libres: `combate` = las de `; tipo combate`; si no, todas las demás (los puzles de siempre).
func _repartir_catalogo(vivas: Array, nv: String, cat: Dictionary, quiero: int, combate: bool) -> void:
	var ids: Array = cat.keys().filter(func(cid) -> bool: return Catalogo.es_combate(cat[cid]) == combate and _vale_plantilla(cat[cid]))     # 24/11: solo las que se resuelven con las runas elegidas (y aceptadas, si se pide)
	ids.sort()
	if ids.is_empty():
		if combate:
			avisos.append("Ninguna sala de combate del catálogo se puede resolver con las runas elegidas%s: no se reparte ninguna." % (" y está aceptada" if bool(p.get("solo_aceptados", false)) else ""))
		else:
			avisos.append("Ningún puzle del catálogo se puede resolver con las runas elegidas%s: no se reparte ninguno." % (" y está aceptado" if bool(p.get("solo_aceptados", false)) else ""))
		return
	_barajar(ids)
	var libres: Array = vivas.filter(func(s: Dictionary) -> bool: return String(s["rol"]) == "")
	_barajar(libres)
	var puestos: int = 0
	var turno: int = 0
	for s in libres:
		if puestos >= quiero:
			break
		for k in range(ids.size()):
			if _poner_puzle(s, String(ids[(turno + k) % ids.size()]), nv) == "":
				puestos += 1
				turno += k + 1
				break
	if puestos < quiero:
		avisos.append("Solo caben %d %s del catálogo de los %d pedidos." % [puestos, "salas de combate" if combate else "puzles", quiero])


## Pone el puzle `cid` en la sala `s`. Devuelve "" si se pudo; si no, por qué.
func _poner_puzle(s: Dictionary, cid: String, nv: String, de_barrera: bool = false) -> String:
	var cat: Dictionary = Catalogo.todos()
	if not cat.has(cid):
		return "no está en el catálogo."
	var e: Dictionary = cat[cid]
	if Catalogo.es_lugar(e):
		# 3/12: un LUGAR único no se repite en un nivel, y su plano (con `; desde_mapa`, el del mapa de origen tal como está hoy) sale de `_lugar`.
		for lp in lugares_puestos:
			if String(lp["plantilla"]) == cid:
				return "el lugar ya está puesto en este nivel (sala %d): un lugar no se repite." % int(lp["sala"])
		e = _lugar(cid)
		if String(e.get("error", "")) != "":
			return String(e["error"])
	var r: Rect2i = s["rect"]
	for c in precipicio:                               # bosque: una plantilla podría tapar el precipicio del paso de tierra
		if r.grow(2).has_point(c):
			return "la sala toca el paso de tierra."
	var filas: Array = (e["filas"] as Array).duplicate()
	var tw: int = int(e["ancho"])
	var th: int = int(e["alto"])
	var sitios: Array = []
	if String(e["estira"]) == "x":
		# Una franja: cada fila se repite hasta el ancho de la sala y se prueba en cada altura, la del centro primero.
		tw = r.size.x
		# 26/11: `ancho_puzle` (parámetro del mapa, 0 = el de la sala) fuerza el ancho de la franja: lo usa el comprobador de puzles de agua para probar una plantilla a varios anchos.
		# Más ancha que la sala se autoajusta (excava la roca de alrededor, como siempre); más estrecha deja el resto de la sala como suelo.
		if int(p.get("ancho_puzle", 0)) > 0:
			tw = int(p["ancho_puzle"])
		# 23/11: cada fila pierde los espacios del final (`leer_texto` la rellena hasta el ancho). Una letra = se repite entera; n >= 2 = las n-1 primeras
		# son la CABEZA fija (a la izquierda) y la última se repite hasta el ancho de la sala. Una sala más estrecha que la fila (o que `ancho_min`) no vale.
		var minimo: int = int(e.get("ancho_min", 0))
		var rectas: Array = []
		for i in range(filas.size()):
			var fila_i: String = String(filas[i]).rstrip(" ")
			rectas.append(fila_i if fila_i != "" else " ")
			minimo = maxi(minimo, fila_i.length())
		if tw < minimo:
			return "no cabe (la plantilla pide una sala de al menos %d de ancho y esta mide %d)." % [minimo, r.size.x]
		for i in range(filas.size()):
			var fi: String = rectas[i]
			filas[i] = fi.substr(0, fi.length() - 1) + fi.substr(fi.length() - 1, 1).repeat(tw - fi.length() + 1)
		for y in range(r.position.y, r.end.y - th + 1):
			sitios.append(Vector2i(r.position.x, y))
	else:
		for y in range(r.position.y, r.end.y - th + 1):
			for x in range(r.position.x, r.end.x - tw + 1):
				sitios.append(Vector2i(x, y))
	var centro: Vector2 = Vector2(r.position) + Vector2(r.size - Vector2i(tw, th)) * 0.5
	sitios.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: float = Vector2(a).distance_squared_to(centro)
		var db: float = Vector2(b).distance_squared_to(centro)
		return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	if sitios.is_empty():
		# No cabe dentro: AUTOAJUSTE DEL SUELO. Se centra sobre la sala y se excava en la roca de alrededor lo que falte.
		# En el eje en que no cabe, la plantilla cubre la sala y puede crecer hacia un lado, hacia el otro o a los dos; se prueba todo,
		# lo mas centrado primero.
		var xs: Array = range(r.end.x - tw, r.position.x + 1) if tw > r.size.x else range(r.position.x, r.end.x - tw + 1)
		var ys: Array = range(r.end.y - th, r.position.y + 1) if th > r.size.y else range(r.position.y, r.end.y - th + 1)
		for y in ys:
			for x in xs:
				sitios.append(Vector2i(x, y))
		sitios.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da: float = Vector2(a).distance_squared_to(centro)
			var db: float = Vector2(b).distance_squared_to(centro)
			return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	# 3/12 (fase 3): con v2 la plantilla puede ir REFLEJADA este-oeste (`_espejo_para`): las filas, al revés; las líneas, en `_linea_de_catalogo`.
	var espejo: bool = _espejo_para(s, e)
	if espejo:
		for i in range(filas.size()):
			var fr: String = ""
			for k in range(String(filas[i]).length() - 1, -1, -1):
				fr += String(filas[i])[k]
			filas[i] = fr
	for sitio in sitios.slice(0, 24):
		if _estampar(s, e, filas, tw, th, sitio, nv, de_barrera, espejo):
			return ""
	return "no cabe (la plantilla mide %d × %d y la sala %d × %d; al agrandarla tropieza con otra sala o con el borde, o corta el paso)." % [tw, th, r.size.x, r.size.y]


## `de_barrera`: la plantilla es el activador de una barrera automática. La sala conserva su papel (no pasa a ser «sala de puzle») y el
## activador que deja queda en `_ultimo_act`.
func _estampar(s: Dictionary, e: Dictionary, filas: Array, tw: int, th: int, sitio: Vector2i, nv: String, de_barrera: bool = false, espejo: bool = false) -> bool:
	_ultimo_act = ""
	var papel: String = String(s["rol"])               # 12/12: un lugar en la sala de inicio o de una salida la deja con su papel (`_lugar_con_papel`)
	var inicio_antes: Vector2i = inicio
	var r: Rect2i = s["rect"]
	var zona: Rect2i = Rect2i(sitio, Vector2i(tw, th))
	if not Rect2i(1, 1, w - 2, h - 2).encloses(zona):
		return false
	if not r.encloses(zona):
		# Lo que se sale de la sala tiene que ser roca, y quedar con una pared de roca alrededor (no se abre a otra sala ni a un pasillo).
		for y in range(zona.position.y - 1, zona.end.y + 1):
			for x in range(zona.position.x - 1, zona.end.x + 1):
				var c: Vector2i = Vector2i(x, y)
				if not r.grow(1).has_point(c) and _tipo(c) != MURO:
					return false
	for y in range(th):
		for x in range(tw):
			if String(filas[y])[x] != " " and (_ocupada.has(sitio + Vector2i(x, y)) or _retoques.has(sitio + Vector2i(x, y))):
				return false                             # ni encima de otra cosa ni de un retoque pintado a mano
	if String(p.get("muros_interiores", "")) == "finos":
		# 28/11: con salas adosadas la plantilla suele llenar la sala de lado a lado, y una pared suya junto a una puerta del tabique la dejaría CIEGA (un hueco que da a un muro).
		for pu in puertas:
			for d in DIRS:
				var q: Vector2i = (pu["c"] as Vector2i) + d - sitio
				if q.x >= 0 and q.y >= 0 and q.x < tw and q.y < th and String(filas[q.y])[q.x] == "#":
					return false
	var foto: Array = [g.duplicate(), lineas.duplicate(), objetos.duplicate(), _ocupada.duplicate(), _bloqueos.duplicate(), letras.duplicate(),
		_puentes.duplicate(), _activadores.duplicate(), _letras_extra]
	_n_cat += 1
	var inst: String = "cat%d" % _n_cat
	if _v2():
		# 2/12: con v2 el prefijo sale de la sala (cats4, cats4b…) y no del orden de estampado: poner o quitar un puzle en otra sala no renombra las piezas de esta.
		var n_inst: int = int(s.get("n_inst", 0))
		inst = "cats%d%s" % [int(s["id"]), "" if n_inst == 0 else char(97 + n_inst)]
	var paso: bool = String(e["tipo"]) == "paso"
	var es_lugar: bool = Catalogo.es_lugar(e)            # 3/12: un lugar único (sus letras de suelo, como `g`, no son piezas; sus líneas se trasladan con `_linea_de_lugar`)
	var con_paredes: bool = "".join(filas).contains("#")
	for y in range(th):
		for x in range(tw):
			var ch: String = String(filas[y])[x]
			var c: Vector2i = sitio + Vector2i(x, y)
			match ch:
				" ":
					pass
				"_":
					# 16/12 (el cubo al vacío): una SIMA de la plantilla. Es vacío en el mapa (letra « », como el precipicio del paso de tierra).
					g[c.y * w + c.x] = SUELO
					_ocupar(c)
					if not precipicio.has(c):
						precipicio.append(c)
				"#":
					g[c.y * w + c.x] = MURO
				".":
					g[c.y * w + c.x] = SUELO
					if con_paredes:
						_ocupar(c)                       # el suelo de una pista es del puzle: ni enemigos ni jarrones dentro
				"~":
					g[c.y * w + c.x] = AGUA
					_ocupar(c)
					if paso:
						_puentes[c] = true           # se cruza al resolver el puzle (helada): cuenta como paso
				"c":
					# 23/11: el cauce del juego (letra `c`): suelo ocupado (ni enemigos ni jarrones) que el puzle llena o vacía con sus piezas `cuenca`.
					# No añade objeto «catalogo»: un cauce de 20 casillas llenaría la vista de interrogaciones (la vista lo pinta azul por su letra).
					g[c.y * w + c.x] = SUELO
					letras[c] = ch
					_ocupar(c)
					if not _letras_extra.contains(ch):
						_letras_extra += ch
				_:
					g[c.y * w + c.x] = SUELO
					letras[c] = ch
					if es_lugar and ",bgvR".contains(ch):
						# 3/12: en un lugar, la tierra pisada, las losas o la hierba son suelo con su letra, no una pieza con icono.
						_ocupar(c)
						if not _letras_extra.contains(ch):
							_letras_extra += ch
						continue
					# 10/12: en un LUGAR único el seto `z` no cuenta como bloqueo de plano: es el tapón que se QUEMA (la fila de raíces de la sala de la vena recta cierra la boca norte) y el plano a mano
					# ya está pensado para que se resuelva; tratarlo como muro partía el nivel en dos y el lugar «no cabía». Fuera de los lugares no cambia nada.
					# 16/12 (prototipo de Terra Fina, raíces dormidas): en un PASO el seto tampoco cuenta como muro: es lo que se quema para pasar, como el agua `~` de un paso
					# (que va a `_puentes`). Antes la plantilla «cortaba el paso» y no cabía en ninguna semilla.
					_ocupar(c, ch == "T" or (ch == "z" and not es_lugar and not paso))   # un brasero bloquea su casilla; un seto seco (contrafuego) también
					# 30/11 (salas de combate como plantillas): una `W` / `A` del plano es un goblin guerrero / arquero de verdad (cuenta como enemigo y se dibuja como tal); el resto, como siempre.
					var tipo_letra: String = "brasero" if ch == "T" else ("guerrero" if ch == "W" else ("arquero" if ch == "A" else "catalogo"))
					objetos.append({"c": c, "tipo": tipo_letra, "id": inst, "txt": ch})
					if not _letras_extra.contains(ch) and not "#.~SWAT".contains(ch):
						_letras_extra += ch
	var mal: bool = false
	var todas: Array = (e["lineas"] as Array).duplicate()
	if String(p["estilo"]) == "cueva":
		todas.append_array(e["lineas_cueva"])
	var de_contador: Dictionary = {}                 # id del contador → las casillas de sus braseros (a las que hay que llegar)
	for l in todas:
		var l2: String = _linea_de_lugar(String(l), e, sitio, inst, nv) if es_lugar else _linea_de_catalogo(String(l), e, sitio, inst, nv, tw, th, espejo)
		var t: PackedStringArray = l2.substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza":
			var cp: Vector2i = Vector2i(t[3].to_int(), t[4].to_int())
			# 26/11: las trampas de pared (cabeza de dragón, mascarón) van METIDAS en un muro `#` de la plantilla (las demás piezas, en suelo); `exenta=si` es un tótem de suelo.
			var en_muro_vale: bool = (t[2] == "trampa_dragon" or t[2] == "trampa_flechas") and not " ".join(t).contains("exenta=si") and _dentro(cp) and _tipo(cp) == MURO
			if not _dentro(cp) or (_tipo(cp) == MURO and not en_muro_vale):
				mal = true
			_ocupar(cp)
			# Un brasero con línea propia ya está dibujado por su letra T. Lo demás, con el icono de su tipo si lo tiene.
			if t[2] != "brasero":
				# 30/11: los enemigos por pieza (limo, chamán…) y el cerrojo de una sala de combate se dibujan (y cuentan) como lo que son.
				var icono: String = String({"bloque": "bloque", "pulsador": "placa", "contador": "contador", "limo": "limo", "chaman": "chaman", "gatopedro": "gatopedro", "mouro": "mouro",
					"golem": "golem", "verraco": "verraco", "asesino": "asesino", "loberno": "loberno", "cerrojo": "cerrojo"}.get(t[2], "catalogo"))
				objetos.append({"c": cp, "tipo": icono, "id": t[1], "txt": t[2].substr(0, 1).to_upper()})
			for k in range(5, t.size()):
				if es_lugar and t[2] == "puente" and t[k].begins_with("celdas="):
					# 13/12 (el muíño, con el río como agua `~`): el puente de un LUGAR sobre agua cuenta como paso (lo tiende su puzle), igual que los puentes que pone el generador.
					# Sin esto la otra orilla queda como isla y el lugar «no cabe». Sobre cauce `c` (suelo para el generador) no cambia nada.
					for par in t[k].substr(7).split("+", false):
						var xy_p: PackedStringArray = par.split(",")
						if xy_p.size() == 2 and _tipo(Vector2i(xy_p[0].to_int(), xy_p[1].to_int())) == AGUA:
							_puentes[Vector2i(xy_p[0].to_int(), xy_p[1].to_int())] = true
				if t[2] == "contador" and t[k].begins_with("de="):
					var cs: Array = []
					for par in t[k].substr(3).split("+", false):
						var xy: PackedStringArray = par.split(",")
						if xy.size() == 2:
							cs.append(Vector2i(xy[0].to_int(), xy[1].to_int()))
					de_contador[t[1]] = cs
		lineas.append(l2)
	if not es_lugar:
		for mr in e.get("muros_ruina", []):
			# 17/12/2026: el rectángulo de muros de ruina de una plantilla de puzle, trasladado (y reflejado este-oeste si la plantilla va en espejo).
			var x0: int = int(mr[0])
			var x1: int = int(mr[2])
			if espejo:
				x0 = tw - 1 - int(mr[2])
				x1 = tw - 1 - int(mr[0])
			lineas.append("; muros_ruina %d %d %d %d" % [x0 + sitio.x, int(mr[1]) + sitio.y, x1 + sitio.x, int(mr[3]) + sitio.y])
	if String(e["tipo"]) == "salida" and String(e["activa"]).contains("."):
		var act: PackedStringArray = String(e["activa"]).split(".")
		var aid: String = inst + "_" + act[0]
		for o in objetos:
			if String(o["id"]) == aid:
				_activadores[aid] = {"id": aid, "tipo": "catalogo", "celdas": de_contador.get(aid, [o["c"]]), "pos": o["c"], "senal": act[1]}
		mal = mal or not _activadores.has(aid)
	# 12/12: un lugar en la sala de inicio se lleva la S a su llegada (`; llegada`; si no, su propia `S`) ANTES de comprobar que el mapa se resuelve desde ahí.
	var de_papel: bool = es_lugar and not de_barrera and (papel == "inicio" or papel == "salida")
	var llegada_l: Vector2i = Vector2i(-1, -1)
	var salida_l: Vector2i = Vector2i(-1, -1)
	if de_papel:
		for par in [e.get("llegada_c", Vector2i(-1, -1)), e.get("entrada_c", Vector2i(-1, -1))]:
			if llegada_l.x < 0 and (par as Vector2i).x >= 0:
				llegada_l = sitio + (par as Vector2i)
		if (e.get("salida_c", Vector2i(-1, -1)) as Vector2i).x >= 0:
			salida_l = sitio + (e["salida_c"] as Vector2i)
		if papel == "inicio":
			if llegada_l.x < 0:
				mal = true                                 # sin `; llegada` ni `S`, no hay dónde aparecer
			else:
				_inicio_a(llegada_l)
	# Todo lo que se pisa sigue unido, la tierra también (contando lo cruzable) y el mapa se puede completar. Si no, se deshace.
	if mal or (_componentes()[1] as Array).size() > 1 or (_componentes(true, _bloqueos)[1] as Array).size() > 1 or not _resoluble():
		g = foto[0]
		lineas = foto[1]
		objetos = foto[2]
		_ocupada = foto[3]
		_bloqueos = foto[4]
		letras = foto[5]
		_puentes = foto[6]
		_activadores = foto[7]
		_letras_extra = foto[8]
		_n_cat -= 1
		inicio = inicio_antes
		return false
	if String(e["tipo"]) == "salida" and String(e["activa"]).contains("."):
		_ultimo_act = inst + "_" + String(e["activa"]).split(".")[0]
	s["activador"] = true
	if _v2():
		s["n_inst"] = int(s.get("n_inst", 0)) + 1
		# 3/12 (fase 3): dónde cayó la plantilla y si va reflejada (`cofre_de_plantilla`, el resultado `espejos` y la prueba de reflejo).
		if not de_barrera:
			s["zona_cat"] = zona
			s["espejo"] = espejo
	s["rect"] = r.merge(zona)
	if "\n".join(PackedStringArray(todas)).contains(" vigia "):
		s["vigia"] = true                           # 30/11: una sala de combate lleva su vigía: un enemigo suyo no sale de ella al moverlo a mano (`_aplicar_movidos`)
	if "".join(PackedStringArray(filas)).contains("A"):
		_arqueros_cat = true                        # 30/11: una `A` en el plano de la plantilla = arquero: la escena exportada pide los arqueros (aparte de `p["_arqueros"]`, que `_poblar` recalcula después)
	if es_lugar:
		# 3/12: dónde ha caído el lugar (la prueba comprueba con esto que lo trasladado cae dentro; la interfaz lo puede dibujar).
		var marco_l: Rect2i = e["marco"]
		marco_l.position += sitio - (e["origen"] as Vector2i)
		lugares_puestos.append({"plantilla": String(e["id"]), "sala": int(s["id"]), "inst": inst, "rect": zona, "marco": marco_l, "desplaza": sitio - (e["origen"] as Vector2i)})
		s["lugar"] = String(e["id"])
	if not de_barrera:
		s["rol"] = "puzle"
		s["inst"] = inst                            # 24/11: para enlazar un cofre a este puzle (`_aplicar_apariciones`, extremo `pz<sala>`)
		s["catalogo"] = String(e["id"])
		s["titulo"] = String(e["titulo"])
		puzles_puestos[int(s["id"])] = String(e["id"])
	if de_papel:
		s["rol"] = papel                                # sigue siendo la sala de inicio o la de su salida
		s["lugar_llegada"] = llegada_l                  # dónde van la llegada y la salida del nivel ((-1, -1): las elige `_poblar` como siempre)
		s["lugar_salida"] = salida_l
		s["lugar_salida_extra"] = String(e.get("salida_extra", ""))
	return true


## Una línea `; pieza` / `; puzle` de la plantilla, llevada al mapa: comodines, casillas trasladadas e ids con el prefijo de la instancia.
func _linea_de_catalogo(l: String, e: Dictionary, sitio: Vector2i, inst: String, nv: String, tw: int, th: int, espejo: bool = false) -> String:
	var xc: int = int((tw - 1) * 0.5)
	# 16/12: `$XC-1` y `$XC+1` (las dos casillas a los lados del centro: las anillas del puente levadizo centrado).
	var t: String = l.substr(1).strip_edges().replace("$NIVEL", nv).replace("$ID", inst).replace("$XC-1", str(xc - 1)).replace("$XC+1", str(xc + 1)).replace("$XC", str(xc)).replace("$X1", str(tw - 1)).replace("$Y1", str(th - 1))
	t = t.replace("$MODELO", "modelo=cueva" if String(p["estilo"]) == "cueva" else "")
	if espejo:
		t = Catalogo.reflejar_linea("; " + t, tw).substr(2)          # 3/12: reflejada en coordenadas de la plantilla, ya con los comodines puestos (ver la tabla en catalogo_puzles.gd)
	var partes: PackedStringArray = t.split(" ", false)
	var locales: Array = []
	for otra in (e["lineas"] as Array) + (e["lineas_cueva"] as Array):
		var po: PackedStringArray = String(otra).substr(1).strip_edges().split(" ", false)
		if po.size() >= 2:
			locales.append(po[1])
	var es_pieza: bool = partes[0] == "pieza" and partes.size() >= 5
	if es_pieza:
		partes[3] = str(partes[3].to_int() + sitio.x)
		partes[4] = str(partes[4].to_int() + sitio.y)
	var pares: RegEx = RegEx.create_from_string("(\\d+),(\\d+)")
	for i in range(5 if es_pieza else 2, partes.size()):
		var kv: PackedStringArray = partes[i].split("=", true, 1)
		if kv.size() != 2:
			continue
		var valor: String = kv[1]
		if ["celdas", "de", "sala", "en", "camino", "canal", "bloque", "rieles", "ruta", "enlaces", "figuras", "molde"].has(kv[0]) or valor.contains("casilla("):
			var res: String = ""
			var desde: int = 0
			for m in pares.search_all(valor):
				res += valor.substr(desde, m.get_start() - desde) + "%d,%d" % [m.get_string(1).to_int() + sitio.x, m.get_string(2).to_int() + sitio.y]
				desde = m.get_end()
			valor = res + valor.substr(desde)
		for id in locales:
			var er: RegEx = RegEx.create_from_string("(?<![A-Za-z0-9_.])" + String(id) + "(?![A-Za-z0-9_])")
			valor = er.sub(valor, inst + "_" + String(id), true)
		partes[i] = kv[0] + "=" + valor
	partes[1] = inst + "_" + partes[1]
	return "; " + " ".join(partes)


# =====================================================================================================================
#  Fase 1 (2/12, docs/ANALISIS_GENERADOR_2026-12-02.md): un dado por etapa, plano congelado, identidad de las salas y consultas para la interfaz.
#  Las claves de parámetros, al lado de `generar`. Pruebas: herramientas/prueba_generador_fases.gd y prueba_generador_regresion.gd.
# =====================================================================================================================

func _v2() -> bool:
	return int(p.get("v", 1)) >= 2


## Un entero estable a partir de un texto: md5, igual en todas las máquinas y versiones (el `hash` de Godot no lo promete). 48 bits, positivo: cabe sin
## perder nada en un número de JSON (la línea `; generador` guarda `salas_fijas` así).
static func _h(texto: String) -> int:
	return texto.md5_text().substr(0, 12).hex_to_int()


## La semilla de un paso del contenido para todo el mapa: la del mapa, el nombre del paso y la tirada de su grupo (`semillas`).
func _semilla_paso(paso: String) -> int:
	var tir: Variant = p.get("semillas", {})
	var extra: int = int((tir as Dictionary).get(String(ETAPAS_V2.get(paso, paso)), 0)) if tir is Dictionary else 0
	return _h("%d|%s|%d" % [int(p["semilla"]), paso, extra])


## La sala `id` en `salas_fijas` (lo guardado: un int o un diccionario), o null si no está fijada. Las claves pueden venir en texto (JSON) o en número.
func _fija(id: int) -> Variant:
	var f: Variant = p.get("salas_fijas", {})
	if not f is Dictionary:
		return null
	if (f as Dictionary).has(str(id)):
		return f[str(id)]
	if (f as Dictionary).has(id):
		return f[id]
	return null


## La semilla de un paso en UNA sala: la del paso, el id de la sala y su tirada (`tiradas`); o la congelada, si la sala está en `salas_fijas`.
func _semilla_sala(paso: String, id: int) -> int:
	var fija: Variant = _fija(id)
	if fija is Dictionary:
		if (fija as Dictionary).has(paso):
			return int(fija[paso])
		return _h("%d|%s|%d" % [int((fija as Dictionary).get("semilla", 0)), paso, id])
	if fija != null:
		return _h("%d|%s|%d" % [int(fija), paso, id])
	var tir: Variant = p.get("tiradas", {})
	var n: int = 0
	if tir is Dictionary:
		n = int((tir as Dictionary).get(str(id), (tir as Dictionary).get(id, 0)))
	return _h("%d|%d|%d" % [_semilla_paso(paso), id, n])


## Con v2, el dado vuelve a empezar al principio de cada paso (y, en los que van sala a sala, en cada sala). Con v1 no hace nada: el dado sigue en fila.
func _dado(paso: String) -> void:
	if _v2():
		rng.seed = _semilla_paso(paso)


func _dado_sala(paso: String, id: int) -> void:
	if _v2():
		rng.seed = _semilla_sala(paso, id)


## ¿Está la sala en `salas_vacias`? (Vale también sin v2: solo existe en los mapas que la piden.)
func _vacia(id: int) -> bool:
	var l: Variant = p.get("salas_vacias", [])
	if not l is Array:
		return false
	for x in l:
		if int(x) == id:
			return true
	return false


## Salas que los repartos automáticos de papeles (activador de barrera, campamento, sala del jefe) no pueden tomar: las vacías y las fijadas (si no, una
## tirada de puzles que mueve una barrera podría plantar su activador en una sala fijada). Fijar una sala que YA lleva uno de esos papeles lo manda a otra.
func _reservada(id: int) -> bool:
	return _vacia(id) or _fija(id) != null


## Las semillas que usa ahora cada paso en la sala `id` (las de v2; con v1 no se usan).
func semillas_de_sala(id: int) -> Dictionary:
	var res: Dictionary = {}
	for paso in ETAPAS_V2:
		res[paso] = _semilla_sala(String(paso), id)
	return res


## Lo que hay que guardar en `salas_fijas[str(id)]` para FIJAR la sala tal como está ahora (llamar después de `generar`, con v2): sus semillas y, si lleva una
## plantilla del catálogo repartida sola, cuál ("puzle"). Una sala fijada se resuelve antes que las demás y ninguna tirada global la cambia.
func fijar_sala(id: int) -> Dictionary:
	var res: Dictionary = semillas_de_sala(id)
	if puzles_puestos.has(id) and not _puzles_mano.has(id) and not _puzles_mano.has(str(id)) and Catalogo.todos().has(String(puzles_puestos[id])):
		res["puzle"] = String(puzles_puestos[id])
	# 3/12: las barreras que tocan la sala (su rectángulo o su anillo de puertas) se congelan con ella: si no, al fijarla desaparecerían (ver `_barreras_de_fijas`).
	var s: Dictionary = _sala_por_id(id)
	if _v2() and not s.is_empty():
		var r: Rect2i = (s["rect"] as Rect2i).grow(1)
		var bzs: Array = []
		for b in _barreras + barreras_precipicio:
			if not _pasos_barrera.has(String(b["id"])):
				continue
			for c in b["celdas"]:
				if r.has_point(c):
					bzs.append((_pasos_barrera[String(b["id"])] as Dictionary).duplicate(true))
					break
		if not bzs.is_empty():
			res["barreras"] = bzs
	return res


func _sala_por_id(id: int) -> Dictionary:
	for s in salas:
		if int(s["id"]) == id and bool(s["viva"]):
			return s
	return {}


## Reparto automático del catálogo con v2 (2/12): ESTABLE («rendezvous hashing»). Cada sala libre tiene una prioridad (hash de la semilla del paso y su id) y
## cada plantilla, una puntuación en cada sala (hash de la semilla de esa sala y el id de la plantilla). Por orden de prioridad, cada sala se queda con la
## plantilla de más puntuación que cabe y pasa los filtros, sin repetir plantilla en el nivel. Así:
##   · añadir una plantilla al catálogo solo cambia las salas donde gana (y, de rebote, la que se quedara con la plantilla que esa sala suelta);
##   · otra tirada de una sala (`tiradas`) solo cambia su plantilla (salvo que se quede con la de otra sala de menos prioridad);
##   · las salas fijadas con "puzle" se ponen antes que nadie y cuentan para el número pedido; las fijadas sin él y las `salas_vacias` no reciben ninguna.
func _repartir_v2(vivas: Array, nv: String, cat: Dictionary, quiero: int, quiero_c: int) -> void:
	var usadas: Dictionary = {}
	for sid in puzles_puestos:
		usadas[String(puzles_puestos[sid])] = true
	var faltan: Array = [quiero, quiero_c]           # [puzles, combate]
	for s in vivas:
		var fija: Variant = _fija(int(s["id"]))
		if not fija is Dictionary or String((fija as Dictionary).get("puzle", "")) == "" or String(s["rol"]) != "":
			continue
		var cid: String = String(fija["puzle"])
		var motivo: String = _poner_puzle(s, cid, nv) if cat.has(cid) else "no está en el catálogo."
		if motivo == "":
			usadas[cid] = true
			var k: int = 1 if Catalogo.es_combate(cat[cid]) else 0
			faltan[k] = int(faltan[k]) - 1
		else:
			avisos.append("La plantilla «%s» de la sala fijada %d no se ha podido poner: %s" % [cid, int(s["id"]), motivo])
			huerfanos.append({"tipo": "puzle", "clave": str(int(s["id"])), "puzle": cid, "motivo": motivo})
	# 7/12 (`combates_primero`, solo mapas nuevos): las salas de combate, ANTES que los puzles y solo en salas que las alojan sin excavar (COMBATE_SALA_MIN); las que no caben ahí se reparten al final como siempre.
	var primero: bool = bool(p.get("combates_primero", false)) and quiero_c > 0
	var pasadas: Array = [true, false, true] if primero else [false, true]
	for k_pasada in range(pasadas.size()):
		var combate: bool = pasadas[k_pasada]
		var solo_grandes: bool = primero and k_pasada == 0
		var pedido: int = quiero_c if combate else quiero
		if pedido <= 0:
			continue
		var ids: Array = cat.keys().filter(func(cid) -> bool: return Catalogo.es_combate(cat[cid]) == combate and _vale_plantilla(cat[cid]))
		if ids.is_empty():
			if combate:
				avisos.append("Ninguna sala de combate del catálogo se puede resolver con las runas elegidas%s: no se reparte ninguna." % (" y está aceptada" if bool(p.get("solo_aceptados", false)) else ""))
			else:
				avisos.append("Ningún puzle del catálogo se puede resolver con las runas elegidas%s: no se reparte ninguno." % (" y está aceptado" if bool(p.get("solo_aceptados", false)) else ""))
			continue
		var falta: int = int(faltan[1 if combate else 0])
		if falta <= 0:
			continue
		var paso: String = "combate" if combate else "puzles"
		var sp: int = _semilla_paso(paso)
		var libres: Array = vivas.filter(func(s: Dictionary) -> bool: return String(s["rol"]) == "" and not _vacia(int(s["id"])) and _fija(int(s["id"])) == null)
		if solo_grandes:
			libres = libres.filter(func(s: Dictionary) -> bool: return (s["rect"] as Rect2i).size.x >= COMBATE_SALA_MIN.x and (s["rect"] as Rect2i).size.y >= COMBATE_SALA_MIN.y)
		var prio: Dictionary = {}
		for s in libres:
			prio[int(s["id"])] = _h("%d|sala|%d" % [sp, int(s["id"])])
		libres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var pa: int = prio[int(a["id"])]
			var pb: int = prio[int(b["id"])]
			return pa > pb or (pa == pb and int(a["id"]) < int(b["id"])))
		var puestos: int = 0
		for s in libres:
			if puestos >= falta:
				break
			for cid in _plantillas_por_puntuacion(ids, _semilla_sala(paso, int(s["id"]))):
				if usadas.has(cid) or not _entrada_vale(s, cat[cid]):         # 3/12: `; entrada` (fase 3): solo en una sala con puerta por ese lado
					continue
				if _poner_puzle(s, String(cid), nv) == "":
					usadas[cid] = true
					puestos += 1
					break
		if solo_grandes:
			faltan[1] = int(faltan[1]) - puestos
			continue
		if puestos < falta:
			avisos.append("Solo caben %d %s del catálogo de los %d pedidos." % [puestos + pedido - falta, "salas de combate" if combate else "puzles", pedido])


## Tamaño mínimo de sala para las plantillas de combate de `combates_primero` (las de 9 × 8 de ancho × alto; las de 11 × 8, 13 × 11… se prueban y, si no caben, se pasa a otra sala).
const COMBATE_SALA_MIN: Vector2i = Vector2i(9, 8)


## Los ids de plantilla ordenados por su puntuación con esa semilla de sala (la mayor primero).
## 3/12 (fase 3) · `; peso`: RENDEZVOUS PONDERADO. Con u = (h + 1) / (2^48 + 1), en (0, 1), la puntuación es -peso / ln(u). Así la plantilla X gana en una sala
## con probabilidad peso_X / suma de pesos (peso 2 sale el doble de veces a la larga), y cambiar el peso de X solo cambia la puntuación de X: las salas cuya
## primera opción no es X ni pasa a serlo no cambian. Con todos los pesos a 1, -1/ln(u) crece con h, así que el orden es el de antes: entonces se compara h
## tal cual (enteros, sin redondeos), y los mapas de v2 de antes salen igual.
static func _plantillas_por_puntuacion(ids: Array, semilla: int) -> Array:
	var cat: Dictionary = Catalogo.todos()
	var punt: Dictionary = {}
	var con_peso: bool = false
	for cid in ids:
		punt[cid] = _h("%d|%s" % [semilla, String(cid)])
		con_peso = con_peso or not is_equal_approx(float(cat.get(cid, {}).get("peso", 1.0)), 1.0)
	if con_peso:
		for cid in ids:
			var u: float = (float(punt[cid]) + 1.0) / (float(1 << 48) + 1.0)
			punt[cid] = -float(cat.get(cid, {}).get("peso", 1.0)) / log(u)
	var orden: Array = ids.duplicate()
	orden.sort_custom(func(a: Variant, b: Variant) -> bool:
		var pa: Variant = punt[a]                    # int sin pesos, float con pesos (todas del mismo tipo)
		var pb: Variant = punt[b]
		return pa > pb or (pa == pb and String(a) < String(b)))
	return orden


func _medir_distancias(vivas: Array, dist: PackedInt32Array) -> int:
	var dmax: int = 1
	for s in vivas:
		var c: Vector2i = _centro_libre(s)
		s["dist"] = dist[c.y * w + c.x] if c.x >= 0 else 0
		dmax = maxi(dmax, int(s["dist"]))
	return dmax


# --- Plano congelado ---------------------------------------------------------------------------------------------------

static func _copia(v: Variant) -> Variant:
	if typeof(v) == TYPE_ARRAY or typeof(v) == TYPE_DICTIONARY:
		return v.duplicate(true)
	if typeof(v) >= TYPE_PACKED_BYTE_ARRAY and typeof(v) < TYPE_MAX:
		return v.duplicate()              # los Packed*Array se comparten por referencia: sin copia, el generador los cambiaría después
	return v


## Copia de TODAS las variables del generador (menos `fuera` y los objetos). No es una lista escrita a mano a propósito: lo que escriba un `_gen_*`
## de hoy o de mañana entra solo.
func _foto_cruda(fuera: Array) -> Dictionary:
	var res: Dictionary = {}
	for prop in get_property_list():
		if not (int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var k: String = String(prop["name"])
		if fuera.has(k):
			continue
		var v: Variant = get(k)
		if typeof(v) == TYPE_OBJECT or typeof(v) == TYPE_CALLABLE:
			continue
		res[k] = _copia(v)
	return res


func _poner_cruda(foto: Dictionary) -> void:
	for k in foto:
		set(k, _copia(foto[k]))


## Un valor de Godot en algo que JSON guarda sin perder nada (ver `foto_plano`).
static func _a_json(v: Variant) -> Variant:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			return v
		TYPE_INT:
			return v if absi(v) < (1 << 52) else {"i": str(v)}
		TYPE_FLOAT:
			return {"f": v} if is_finite(v) else {"var": var_to_str(v)}
		TYPE_STRING_NAME:
			return {"sn": String(v)}
		TYPE_VECTOR2I:
			return {"v": [v.x, v.y]}
		TYPE_RECT2I:
			return {"r": [v.position.x, v.position.y, v.size.x, v.size.y]}
		TYPE_PACKED_BYTE_ARRAY:
			return {"pb": Marshalls.raw_to_base64(v) if not (v as PackedByteArray).is_empty() else ""}       # (vacío, raw_to_base64 da error)
		TYPE_PACKED_INT32_ARRAY:
			return {"pi": Marshalls.raw_to_base64((v as PackedInt32Array).to_byte_array()) if not (v as PackedInt32Array).is_empty() else ""}
		TYPE_PACKED_STRING_ARRAY:
			return {"ps": Array(v)}
		TYPE_ARRAY:
			var a: Array = []
			for x in v:
				a.append(_a_json(x))
			if (v as Array).is_typed():
				if (v as Array).get_typed_builtin() == TYPE_OBJECT:
					return {"var": var_to_str(v)}
				return {"ta": a, "t": (v as Array).get_typed_builtin()}
			return a
		TYPE_DICTIONARY:
			var pares: Array = []
			for k in v:
				pares.append([_a_json(k), _a_json(v[k])])
			return {"d": pares}
	return {"var": var_to_str(v)}


## Lo contrario de `_a_json`. Un número suelto es un entero (JSON los devuelve como decimales).
static func _de_json(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v)
		TYPE_ARRAY:
			var a: Array = []
			for x in v:
				a.append(_de_json(x))
			return a
		TYPE_DICTIONARY:
			var d: Dictionary = v
			if d.has("f"):
				return float(d["f"])
			if d.has("i"):
				return String(d["i"]).to_int()
			if d.has("sn"):
				return StringName(String(d["sn"]))
			if d.has("v"):
				return Vector2i(int(d["v"][0]), int(d["v"][1]))
			if d.has("r"):
				return Rect2i(int(d["r"][0]), int(d["r"][1]), int(d["r"][2]), int(d["r"][3]))
			if d.has("pb"):
				return Marshalls.base64_to_raw(String(d["pb"])) if String(d["pb"]) != "" else PackedByteArray()
			if d.has("pi"):
				return Marshalls.base64_to_raw(String(d["pi"])).to_int32_array() if String(d["pi"]) != "" else PackedInt32Array()
			if d.has("ps"):
				return PackedStringArray(d["ps"])
			if d.has("ta"):
				return Array(_de_json(d["ta"]) as Array, int(d["t"]), &"", null)
			if d.has("d"):
				var res: Dictionary = {}
				for par in d["d"]:
					res[_de_json(par[0])] = _de_json(par[1])
				return res
			if d.has("var"):
				return str_to_var(String(d["var"]))
			return {}
	return v


## EL PLANO CONGELADO (2/12): todo el estado que dejó la función de plano (`_gen_salas`, `_gen_cueva`, `_gen_pagina`, `_gen_bosque`) en la última llamada a
## `generar`, ANTES del pos-proceso común (salas grandes, retoques, borde, zonas sueltas…), listo para pasar a JSON. Devuelto en el último parámetro de
## `generar`, salta la función de plano: la semilla y los parámetros de forma dejan de mover muros, y una versión nueva del código del plano tampoco los mueve.
## El contenido (puzles, enemigos…) sigue saliendo de la semilla; con el dado de entonces (se guarda su estado), así que el mapa sale idéntico.
## Se guardan TODAS las variables del generador en ese momento (no una lista a mano: así no se olvida nada de lo que escribe un `_gen_*`), menos lo que
## llega por los argumentos de `generar` (`_FUERA_DEL_PLANO`).
## Formato: {version: 1, algoritmo, ancho, alto (los de los parámetros), rng: estado del dado (texto), vars: {variable: valor}}. Cada valor, en JSON con
## etiquetas para lo que JSON no tiene: {"v": [x, y]} Vector2i · {"r": [x, y, ancho, alto]} Rect2i · {"f": n} decimal (un número suelto es entero) ·
## {"pb": base64} PackedByteArray (la rejilla `g`: una casilla por byte, 0 pared, 1 suelo, 2 agua; fila a fila, `w` × `h`) · {"pi": base64} PackedInt32Array ·
## {"ps": […]} PackedStringArray · {"d": [[clave, valor], …]} diccionario (en orden) · {"ta": […], "t": tipo} array con tipo · {"var": var_to_str} lo demás.
## Las salas están en vars.salas ({"ta"/lista de {"d": …}} con id, rect, viva…) y las puertas en vars.puertas. {} si aún no se ha generado nada.
func foto_plano() -> Dictionary:
	if not _plano_dado.is_empty():
		return _plano_dado.duplicate(true)
	if _foto_plano.is_empty():
		return {}
	var vars: Dictionary = {}
	var crudo: Dictionary = _foto_plano["vars"]
	for k in crudo:
		vars[k] = _a_json(crudo[k])
	return {"version": 1, "algoritmo": String(_foto_plano["algoritmo"]), "ancho": int(_foto_plano["ancho"]), "alto": int(_foto_plano["alto"]),
		"rng": str(int(_foto_plano["rng"])), "vars": vars}


## Carga un plano congelado en lugar de llamar a `_gen_*`. "" si se cargó; si no, por qué (y no ha tocado nada).
func _cargar_plano(plano: Dictionary) -> String:
	var alg: String = String(p["algoritmo"]) if ALGORITMOS.has(String(p["algoritmo"])) or String(p["algoritmo"]) == ALGORITMO_RECORRIDO else "salas"
	if int(plano.get("version", 0)) != 1:
		return "El plano congelado no es de una versión que este generador sepa leer: el plano se ha generado desde la semilla."
	if String(plano.get("algoritmo", "")) != alg:
		return "El plano congelado es del algoritmo «%s» y los parámetros piden «%s»: el plano se ha generado desde la semilla (descongélalo o vuelve a «%s»)." % [
			String(plano.get("algoritmo", "")), alg, String(plano.get("algoritmo", ""))]
	if int(plano.get("ancho", -1)) != int(p["ancho"]) or int(plano.get("alto", -1)) != int(p["alto"]):
		return "El plano congelado mide %d × %d y los parámetros piden %d × %d: el plano se ha generado desde la semilla (descongélalo o vuelve a %d × %d)." % [
			int(plano.get("ancho", -1)), int(plano.get("alto", -1)), int(p["ancho"]), int(p["alto"]), int(plano.get("ancho", -1)), int(plano.get("alto", -1))]
	if not plano.get("vars") is Dictionary:
		return "El plano congelado está roto (no trae sus variables): el plano se ha generado desde la semilla."
	var dec: Dictionary = {}
	var vars: Dictionary = plano["vars"]
	for k in vars:
		if not _FUERA_DEL_PLANO.has(String(k)):
			dec[String(k)] = _de_json(vars[k])
	var gg: Variant = dec.get("g")
	if not gg is PackedByteArray or (gg as PackedByteArray).is_empty() or (gg as PackedByteArray).size() != int(dec.get("w", 0)) * int(dec.get("h", 0)):
		return "El plano congelado está roto (la rejilla no cuadra con su tamaño): el plano se ha generado desde la semilla."
	p["algoritmo"] = alg
	for k in dec:
		set(k, dec[k])
	rng.state = String(plano.get("rng", "0")).to_int()
	return ""


# --- Identidad de las salas -------------------------------------------------------------------------------------------

const UMBRAL_REANCLA: float = 0.35      ## fracción de la sala más pequeña de las dos que tiene que solaparse para emparejarlas sin contener el centro

## IDENTIDAD DE LAS SALAS (2/12). Con el plano congelado los ids no cambian. Al DEScongelarlo y regenerar, las salas salen en otro orden: esto empareja cada sala
## vieja con una nueva por POSICIÓN, para llevarle sus retoques (puzles a mano, títulos, salas fijas o vacías, tiradas…):
##   · mejor la sala nueva que contiene el centro de la vieja (si hay varias, la de más solape);
##   · si ninguna, la de más solape, si cubre al menos UMBRAL_REANCLA de la más pequeña de las dos;
##   · si no, sin pareja: la vieja va a «huerfanos».
## Cada sala nueva se empareja con una sola vieja (gana la de más solape). Acepta `rect` como Rect2i, [x, y, ancho, alto] o {"r": […]} (el del plano) y se salta
## las que traen `viva` = false. Devuelve {"pares": {id_viejo: id_nuevo}, "huerfanos": [id_viejo, …]}.
static func reanclar(salas_viejas: Array, salas_nuevas: Array) -> Dictionary:
	var cand: Array = []
	var viejas: Array = []
	for sv in salas_viejas:
		if not sv is Dictionary or not bool((sv as Dictionary).get("viva", true)):
			continue
		var rv: Rect2i = _rect_de(sv.get("rect"))
		viejas.append(int(sv["id"]))
		for sn in salas_nuevas:
			if not sn is Dictionary or not bool((sn as Dictionary).get("viva", true)):
				continue
			var rn: Rect2i = _rect_de(sn.get("rect"))
			var solape: int = rv.intersection(rn).get_area()
			var frac: float = solape / float(maxi(1, mini(rv.get_area(), rn.get_area())))
			var dentro: bool = rn.has_point(rv.get_center())
			if dentro or frac >= UMBRAL_REANCLA:
				cand.append([(2.0 if dentro else 0.0) + frac, int(sv["id"]), int(sn["id"])])
	cand.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[0]) > float(b[0]) or (float(a[0]) == float(b[0]) and (int(a[1]) < int(b[1]) or (int(a[1]) == int(b[1]) and int(a[2]) < int(b[2])))))
	var pares: Dictionary = {}
	var usadas: Dictionary = {}
	for c in cand:
		if pares.has(int(c[1])) or usadas.has(int(c[2])):
			continue
		pares[int(c[1])] = int(c[2])
		usadas[int(c[2])] = true
	var huerf: Array = []
	for id in viejas:
		if not pares.has(id):
			huerf.append(id)
	return {"pares": pares, "huerfanos": huerf}


## 11/12 (Pablo: «revisa que se genere con los ajustes que se hacen en los mapas»): TODO lo que va por SALA, llevado a la sala nueva del mismo sitio con las
## parejas de `reanclar`. Antes había dos copias que no cuadraban: la herramienta no llevaba «Reflejar» (`espejos`) y los lotes no llevaban los nombres de
## sala, los títulos de los claros ni los cofres que aparecen al resolver el puzle de una sala. Lo que no se llevaba se quedaba con su número viejo y caía,
## sin avisar, en la sala que ahora tiene ese número. Ahora lo usan los dos (generador_mapas_ui.gd `_llevar_retoques_con` y lotes.gd `_fusionar`).
## `par` (se cambia una copia): tiradas, salas_fijas, espejos (id → valor), salas_vacias ([id]), titulos_claros («id=Título;…») y nombres_salas (id → nombre).
## `puzles`: sala → plantilla. `apariciones`: [{cofre, enemigos}], donde «pz<sala>» es el puzle de una sala.
## Devuelve {par, puzles, apariciones, sin: [{tipo, sala, valor, motivo}]}; `tipo` es el de «Retoques sin sitio» de la herramienta:
## puzle · tirada · fija · espejo · vacia · titulo · nombre · aparicion (esta con valor {cofre, extremo}).
const CLAVES_POR_SALA: Array[String] = ["tiradas", "salas_fijas", "espejos", "salas_vacias", "titulos_claros", "nombres_salas"]


static func llevar_por_sala(par: Dictionary, puzles: Dictionary, apariciones: Array, pares: Dictionary) -> Dictionary:
	var p: Dictionary = par.duplicate(true)
	var sin: Array = []
	var motivo: String = "en el plano nuevo no hay ninguna sala donde estaba la sala %d"
	var pz: Dictionary = {}
	for sid in puzles:
		if pares.has(int(sid)):
			pz[int(pares[int(sid)])] = puzles[sid]
		else:
			sin.append({"tipo": "puzle", "sala": int(sid), "valor": String(puzles[sid]), "motivo": motivo % int(sid)})
	for par_t in [["tiradas", "tirada"], ["salas_fijas", "fija"], ["espejos", "espejo"], ["nombres_salas", "nombre"]]:
		var d: Variant = p.get(String(par_t[0]), {})
		if not d is Dictionary or (d as Dictionary).is_empty():
			continue
		var nuevo: Dictionary = {}
		for k in d:
			if String(k).is_valid_int() and pares.has(String(k).to_int()):
				nuevo[str(int(pares[String(k).to_int()]))] = d[k]
			elif not (String(par_t[0]) == "nombres_salas" and String(d[k]) == ""):
				sin.append({"tipo": String(par_t[1]), "sala": String(k).to_int(), "valor": d[k], "motivo": motivo % String(k).to_int()})
		if nuevo.is_empty():
			p.erase(String(par_t[0]))
		else:
			p[String(par_t[0])] = nuevo
	var vac: Variant = p.get("salas_vacias", [])
	if vac is Array and not (vac as Array).is_empty():
		var nv: Array = []
		for x in vac:
			if pares.has(int(x)):
				nv.append(int(pares[int(x)]))
			else:
				sin.append({"tipo": "vacia", "sala": int(x), "valor": true, "motivo": motivo % int(x)})
		if nv.is_empty():
			p.erase("salas_vacias")
		else:
			p["salas_vacias"] = nv
	var tit: String = String(p.get("titulos_claros", ""))
	if tit.strip_edges() != "":
		var partes: PackedStringArray = PackedStringArray()
		for trozo in tit.split(";", false):
			var kv: PackedStringArray = trozo.split("=", true, 1)
			if kv.size() == 2 and kv[0].strip_edges().is_valid_int():
				var id_t: int = kv[0].strip_edges().to_int()
				if pares.has(id_t):
					partes.append("%d=%s" % [int(pares[id_t]), kv[1].strip_edges()])
				else:
					sin.append({"tipo": "titulo", "sala": id_t, "valor": kv[1].strip_edges(), "motivo": motivo % id_t})
			else:
				partes.append(trozo)
		p["titulos_claros"] = ";".join(partes)
	var aps: Array = []
	for ap in apariciones:
		var quedan: Array = []
		for e in ap["enemigos"]:
			var t: String = String(e)
			if not t.begins_with("pz"):
				quedan.append(t)
			elif pares.has(t.substr(2).to_int()):
				quedan.append("pz%d" % int(pares[t.substr(2).to_int()]))
			else:
				sin.append({"tipo": "aparicion", "valor": {"cofre": String(ap["cofre"]), "extremo": t}, "motivo": motivo % t.substr(2).to_int()})
		if not quedan.is_empty():
			aps.append({"cofre": String(ap["cofre"]), "enemigos": quedan})
	return {"par": p, "puzles": pz, "apariciones": aps, "sin": sin}


static func _rect_de(r: Variant) -> Rect2i:
	if r is Rect2i:
		return r
	if r is Array and (r as Array).size() >= 4:
		return Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))
	if r is Dictionary and (r as Dictionary).has("r"):
		return _de_json(r)
	return Rect2i()


# --- Consultas para la interfaz ----------------------------------------------------------------------------------------

## La sala viva que contiene la casilla `c` (-1 si ninguna). Si se solapan dos (una plantilla agranda su sala), la más pequeña.
func sala_en(c: Vector2i) -> int:
	var mejor: int = -1
	var area: int = 0
	for s in _vivas():
		var r: Rect2i = s["rect"]
		if r.has_point(c) and (mejor < 0 or r.get_area() < area):
			mejor = int(s["id"])
			area = r.get_area()
	return mejor


## «Jugar desde esta sala» (2/12): una casilla de suelo libre (sin nada encima) de la sala `id_sala`, alcanzable desde el inicio con todo abierto y lo más
## cerca posible de su puerta más cercana al inicio (sin puertas —cueva, bosque—, la casilla de la sala que antes se alcanza). Llamar después de `generar`.
## Vector2i(-1, -1) si la sala no existe o no tiene ninguna.
func casilla_de_entrada(id_sala: int) -> Vector2i:
	var s: Dictionary = _sala_por_id(id_sala)
	if s.is_empty() or inicio.x < 0:
		return Vector2i(-1, -1)
	var dist: PackedInt32Array = _distancias(inicio)
	var meta: Vector2i = Vector2i(-1, -1)
	var dm: int = 1 << 30
	for pu in _puertas_de(id_sala):
		var pc: Vector2i = pu["c"]
		var d: int = dist[pc.y * w + pc.x]
		if d >= 0 and d < dm:
			dm = d
			meta = pc
	var libres: Array = []
	for c in _celdas_sala(s):
		if not _ocupada.has(c) and not _bloqueos.has(c) and dist[c.y * w + c.x] >= 0:
			libres.append(c)
	if libres.is_empty():
		# 12/12 (MS-541): una plantilla de puzle puede ocupar TODO el interior, puerta incluida (página, semilla 9, sala 2: el agua de la plantilla llega a la
		# puerta). Entonces se empieza DELANTE de una de sus puertas: una casilla de suelo libre y alcanzable pegada a la puerta, fuera de la sala.
		for pu in _puertas_de(id_sala):
			var pc: Vector2i = pu["c"]
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var c: Vector2i = pc + o
				if c.x >= 0 and c.y >= 0 and c.x < w and c.y < h and _tipo(c) == SUELO and not _ocupada.has(c) and not _bloqueos.has(c) and dist[c.y * w + c.x] >= 0 and not libres.has(c):
					libres.append(c)
	if libres.is_empty():
		return Vector2i(-1, -1)
	libres.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = (a - meta).length_squared() if meta.x >= 0 else dist[a.y * w + a.x]
		var db: int = (b - meta).length_squared() if meta.x >= 0 else dist[b.y * w + b.x]
		return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	return libres[0]


## «Otras plantillas para esta sala» (2/12): ids de las plantillas del catálogo que se pueden poner A MANO (`puzles_mano`) en la sala `id_sala` sin que
## salga «no cabe», que pasan los filtros del mapa (runas o kit, bioma, solo aceptados) y ordenadas por la puntuación estable del reparto con v2 (la primera
## es la que esa sala prefiere). Se prueba de verdad, estampando cada una en una COPIA del generador con el estado de justo antes de poner los puzles (y los
## puestos a mano en salas de id menor, que van antes): este mapa no se toca. Llamar después de `generar`. Sala con papel propio (inicio, salida…): [].
## 3/12 (fase 3): QUITA las plantillas que ya usa otra sala del mapa y aplica los mismos filtros que `alternativas_detalle` (dificultad, `; entrada`): es la
## lista de esa función sin las marcadas con `usada_en`.
func alternativas_para(id_sala: int) -> Array:
	var res: Array = []
	for d in alternativas_detalle(id_sala):
		if int(d["usada_en"]) < 0:
			res.append(String(d["id"]))
	return res


# =====================================================================================================================
#  Fase 2 (3/12, docs/ANALISIS_GENERADOR_2026-12-02.md): EL RECORRIDO LO DIBUJA PABLO. Receta del nivel (nodos y uniones), algoritmo de plano
#  «recorrido» que pone una sala por nodo siguiendo las uniones, contenido que sigue la receta y lugares únicos como plantillas `; tipo lugar`.
#  Prueba: herramientas/prueba_generador_recorrido.gd.
#
#  FORMATO DE LA RECETA (parámetro `receta`, o un archivo herramientas/generador_mapas/recetas/<nombre>.json: ExportadorMapa.leer_receta / escribir_receta):
#    {"nodos": [{"id": "carcel", "tipo": "lugar", "plantilla": "lugar_carcel_sumicia", "tam": [ancho, alto], "titulo": "…"}, …],
#     "uniones": [{"de": "p1", "a": "carcel", "cierre": "barrera", "abre": "p1"}, …]}
#    · El id de SALA de cada nodo es su POSICIÓN en la lista `nodos` (0, 1, 2…): no cambia con la semilla, así que todo lo que se guarda por sala
#      (`puzles_mano`, `tiradas`, `salas_fijas`, `salas_vacias`…) sobrevive. Los pasillos que añade el plano van detrás (ids n, n+1…).
#    · tipo: inicio (uno y solo uno) · lugar (`plantilla` de tipo lugar, obligatoria) · puzle (`plantilla` concreta, o `filtro`
#      {"necesita": "fuego" | "fuego+flecha" | ["fuego", …] (runas que tiene que pedir la plantilla), "tipo": premio|paso|salida|combate}; sin nada = cualquiera
#      que valga en este mapa; nunca repite plantilla) · combate (sala que se cierra con cerrojo hasta vencer, 2 goblins como poco) · tesoro (cofre del tesoro)
#      · jefe (`plantilla` jefe_golem | jefe_elemental; sin ella, según el estilo) · campamento · salida (`a` = «Nivel:entrada», como `salida_a`; `llegada` =
#      nombre de la entrada que la acompaña) · libre (sala corriente: enemigos, jarrones, puzles automáticos si `puzles` > 0) · pasillo (un pasillo de 2 de ancho).
#      `a` en el nodo inicio: la salida de vuelta que va en la sala del inicio; `plantilla` en el inicio (31/12): un LUGAR único como llegada (`lugar_boca_tuneles`). `tam`: tamaño fijo (en un nodo con plantilla, el mínimo).
#    · 11/12 (docs/INVESTIGACION_GENERACION_COHERENTE_2026-12-11.md, pasos 1 y 2): campos opcionales de cualquier nodo para que el GLIFO viaje por la receta:
#      `da`: "haz" | "haz+muro" | ["haz"]  lo que la jugadora consigue en ese nodo (una plantilla con `; da` lo trae de serie; fija o lugar). Cada sala cuenta con las runas del mapa
#      (parámetro `runas`, o las del kit) MÁS lo que dan los nodos por los que HAY QUE PASAR para llegar a ella (los que la dominan: `analizar_receta` → `runas_en`). Un nodo de filtro solo
#      coge plantillas que se resuelvan con eso; una plantilla fija que pida algo que aún no se tiene da un aviso (no bloquea). Sin ningún `da` en la receta, todo sigue como antes.
#      `papel`: ensena | practica | combina | examen | respiro [glifo]  (el glifo, si no se dice, es el último `da` que domina al nodo; en un nodo de filtro, solo coge plantillas con ese
#      `; papel` y ese glifo) · `glifo`: el glifo del papel, aparte · `camino`: principal | ramal (en una cueva con aspecto piloto, un nodo principal sin `tema` es de obra, salvo inicio, salida y jefe).
#    · cierre: "" (sin cierre) | llave (puerta con llave; el cofre de la llave en el nodo `abre`; una sola por receta) | barrera (puerta que abre el activador
#      de la plantilla del nodo `abre`, que tiene que ser un puzle `; tipo salida`) | cerrojo (la sala `abre`, o la que se alcanza después, se cierra hasta
#      limpiarla) | precipicio (vacío que se cruza con el puente de tierra; sin `abre`). Sin `abre` en una llave o una barrera, se elige el nodo más lejano
#      alcanzable sin cruzar esa unión (en una barrera, uno que sea puzle de tipo salida).
#  TAMAÑOS: lugar = su plano recortado; puzle = su plantilla + 1 casilla de suelo por lado (o `tam`, si es mayor); los demás = `tam` o un lado al azar entre
#  `lado_min` y `lado_max` (con mínimos: campamento 8 × 7, jefe 6 × 6, combate, inicio y salida 4 × 4). El mapa: `ancho` × `alto`, o con `tamano_auto` (o
#  ancho/alto 0) lo que ocupe el recorrido más MARGEN_RECORRIDO de roca por lado.
# =====================================================================================================================

const MARGEN_RECORRIDO: int = 2
const TIPOS_NODO: Array[String] = ["inicio", "lugar", "puzle", "combate", "tesoro", "jefe", "campamento", "salida", "libre", "pasillo"]
const CIERRES: Array[String] = ["", "llave", "barrera", "cerrojo", "precipicio"]
const LADOS: Array[String] = ["n", "e", "s", "o"]          ## mismo orden que DIRS
const REC_INTENTOS: int = 400                              ## veces que se rehace la colocación entera antes de rendirse (16/12: 40 → 400 para recetas con muchas salas de lados fijos, como el prototipo de Terra Fina; un mapa que ya salía usa el mismo intento que antes)
const REC_CANDIDATOS: int = 90                             ## sitios que se prueban para cada sala


## La receta, comprobada SOBRE EL GRAFO (sin generar nada): la interfaz puede llamarla en cada cambio. Devuelve
## {valida, errores, avisos, nodos: [{id, tipo, i, plantilla, filtro, tam, titulo, a, llegada}], uniones: [{k, de, a, i_de, i_a, cierre, abre, i_abre,
## abre_auto, ok, motivo}], indice: {id: i}, inicio: i, orden: [i, …] (en el orden en que la jugadora los alcanza, abriendo cada cierre cuando llega a
## lo que lo abre), runas_en: {id: PackedStringArray} (11/12: las runas con que se llega a cada nodo; ver `_analizar_glifos`), usa_da: bool}.
## `par_mapa` (opcional): los parámetros del mapa (de ahí salen las runas de partida, como `runas_de`). Sin él no se sabe con qué runas empieza la jugadora: `runas_en` solo lleva lo que dan los nodos
## y no se avisa de plantillas fijas que piden runas que faltan (el editor de recetas no tiene los parámetros).
static func analizar_receta(receta: Variant, par_mapa: Variant = null) -> Dictionary:
	var res: Dictionary = {"valida": false, "errores": PackedStringArray(), "avisos": [], "nodos": [], "uniones": [], "indice": {}, "inicio": -1, "orden": [], "runas_en": {}, "usa_da": false}
	var err: PackedStringArray = res["errores"]
	if not receta is Dictionary:
		err.append("La receta no es un diccionario {nodos, uniones}.")
		res["errores"] = err
		return res
	var nodos_in: Variant = (receta as Dictionary).get("nodos", [])
	var uniones_in: Variant = (receta as Dictionary).get("uniones", [])
	if not nodos_in is Array or (nodos_in as Array).is_empty():
		err.append("La receta no tiene nodos.")
		res["errores"] = err
		return res
	if not uniones_in is Array:
		uniones_in = []
		err.append("Las uniones de la receta no son una lista.")
	var cat: Dictionary = Catalogo.todos()
	var indice: Dictionary = {}
	var nodos: Array = []
	var lugares: Dictionary = {}
	var inicios: Array = []
	for i in range((nodos_in as Array).size()):
		var x: Variant = nodos_in[i]
		var d: Dictionary = x if x is Dictionary else {}
		if not x is Dictionary:
			err.append("El nodo %d no es un diccionario." % i)
		var id: String = String(d.get("id", "")).strip_edges()
		if id == "":
			id = "nodo%d" % i
			err.append("El nodo %d no tiene id." % i)
		if indice.has(id):
			err.append("Hay dos nodos con el id «%s»." % id)
		else:
			indice[id] = i
		var tipo: String = String(d.get("tipo", "libre"))
		if not TIPOS_NODO.has(tipo):
			err.append("El nodo «%s» es de un tipo desconocido («%s»): %s." % [id, tipo, ", ".join(PackedStringArray(TIPOS_NODO))])
			tipo = "libre"
		var pl: String = String(d.get("plantilla", "")).strip_edges()
		var filtro: Dictionary = d.get("filtro", {}) if d.get("filtro", {}) is Dictionary else {}
		var tam: Vector2i = Vector2i.ZERO
		if d.get("tam") is Array and (d["tam"] as Array).size() >= 2:
			tam = Vector2i(maxi(1, int(d["tam"][0])), maxi(1, int(d["tam"][1])))
		match tipo:
			"inicio":
				inicios.append(id)
			"lugar":
				if pl == "":
					err.append("El nodo «%s» es un lugar y no dice qué plantilla lleva." % id)
				elif not cat.has(pl):
					err.append("El nodo «%s» pide la plantilla «%s», que no está en el catálogo." % [id, pl])
				elif not Catalogo.es_lugar(cat[pl]):
					err.append("La plantilla «%s» del nodo «%s» no es de tipo lugar (`; tipo lugar`)." % [pl, id])
				elif lugares.has(pl):
					err.append("El lugar «%s» está dos veces (nodos «%s» y «%s»): un lugar no se repite en un nivel." % [pl, String(lugares[pl]), id])
				else:
					lugares[pl] = id
			"puzle":
				if pl != "" and not cat.has(pl):
					err.append("El nodo «%s» pide la plantilla «%s», que no está en el catálogo." % [id, pl])
				elif pl != "" and Catalogo.es_lugar(cat[pl]):
					err.append("La plantilla «%s» del nodo «%s» es un lugar: ponle tipo «lugar»." % [pl, id])
				# 3/12 (fase 3): la dificultad ya se filtra (`; dificultad` de las plantillas): 3, [3] o [2, 4]; `solo_con_dificultad` deja fuera las que no la declaran.
				if pl == "" and filtro.has("dificultad") and rango_dificultad(filtro["dificultad"]).x < 0:
					err.append("El filtro del nodo «%s» pide la dificultad %s: tiene que ser un número (3) o un rango ([2, 4])." % [id, JSON.stringify(filtro["dificultad"])])
				if pl == "" and filtro.has("tipo") and not Catalogo.TIPOS.has(String(filtro["tipo"])):
					err.append("El filtro del nodo «%s» pide el tipo «%s», que no existe (premio, paso, salida o combate)." % [id, String(filtro["tipo"])])
			"jefe":
				if pl != "" and not JEFES.has(pl):
					err.append("El nodo «%s» pide el jefe «%s»: los que hay son %s." % [id, pl, ", ".join(PackedStringArray(JEFES.keys()))])
			"salida":
				if String(d.get("a", "")).strip_edges() == "":
					err.append("La salida «%s» no dice a dónde lleva (`a`: «Nivel:entrada»)." % id)
		# 11/12: `da`, `papel` (con su glifo) y `camino`
		var da_nodo: Array = []
		var da_in: Variant = d.get("da", "")
		var da_lista: Array = []
		if da_in is Array:
			da_lista = da_in
		else:
			for g0 in String(da_in).replace("+", " ").replace(",", " ").split(" ", false):
				da_lista.append(g0)
		for g in da_lista:
			var gs: String = String(g).strip_edges()
			if gs == "" or da_nodo.has(gs):
				continue
			if not Catalogo.es_runa(gs):
				err.append("El nodo «%s» da «%s», que no es una runa del libro." % [id, gs])
			da_nodo.append(gs)
		var papel_p: PackedStringArray = String(d.get("papel", "")).strip_edges().split(" ", false)
		var papel_n: String = papel_p[0] if papel_p.size() > 0 else ""
		if papel_n != "" and not Catalogo.PAPELES.has(papel_n):
			err.append("El nodo «%s» tiene el papel «%s», que no existe (%s)." % [id, papel_n, ", ".join(PackedStringArray(Catalogo.PAPELES))])
			papel_n = ""
		var glifo_n: String = papel_p[1] if papel_p.size() > 1 else String(d.get("glifo", "")).strip_edges()
		var camino_n: String = String(d.get("camino", "")).strip_edges()
		if not ["", "principal", "ramal"].has(camino_n):
			err.append("El nodo «%s» tiene el camino «%s»: tiene que ser principal o ramal." % [id, camino_n])
			camino_n = ""
		nodos.append({"id": id, "tipo": tipo, "i": i, "plantilla": pl, "filtro": filtro, "tam": tam, "titulo": String(d.get("titulo", "")), "tema": String(d.get("tema", "")),
			"a": String(d.get("a", "")).strip_edges(), "llegada": String(d.get("llegada", "")).strip_edges(),
			"da": da_nodo, "papel": papel_n, "papel_propio": papel_n != "", "glifo_papel": glifo_n, "camino": camino_n})
	res["nodos"] = nodos
	res["indice"] = indice
	if inicios.is_empty():
		err.append("La receta no tiene nodo de inicio.")
	elif inicios.size() > 1:
		err.append("Hay %d nodos de inicio (%s): solo puede haber uno." % [inicios.size(), ", ".join(PackedStringArray(inicios))])
	else:
		res["inicio"] = int(indice[inicios[0]])
	var uniones: Array = []
	var pares: Dictionary = {}
	var n_llaves: int = 0
	for k in range((uniones_in as Array).size()):
		var y: Variant = uniones_in[k]
		var u: Dictionary = y if y is Dictionary else {}
		var de: String = String(u.get("de", ""))
		var a: String = String(u.get("a", ""))
		var cierre: String = String(u.get("cierre", "")).strip_edges()
		if cierre in ["sin cierre", "no", "ninguno", "-"]:
			cierre = ""
		var abre: String = String(u.get("abre", "")).strip_edges()
		var un: Dictionary = {"k": k, "de": de, "a": a, "i_de": int(indice.get(de, -1)), "i_a": int(indice.get(a, -1)), "cierre": cierre, "abre": abre,
			"i_abre": int(indice.get(abre, -1)), "abre_auto": false, "ok": true, "motivo": ""}
		uniones.append(un)
		if not indice.has(de) or not indice.has(a):
			err.append("La unión %d va de «%s» a «%s», y «%s» no es ningún nodo." % [k, de, a, de if not indice.has(de) else a])
			un["ok"] = false
			continue
		if de == a:
			err.append("La unión %d une «%s» consigo mismo." % [k, de])
			un["ok"] = false
		var par: String = "%s|%s" % [mini(int(un["i_de"]), int(un["i_a"])), maxi(int(un["i_de"]), int(un["i_a"]))]
		if pares.has(par):
			err.append("Hay dos uniones entre «%s» y «%s»." % [de, a])
		pares[par] = true
		if not CIERRES.has(cierre):
			err.append("La unión «%s»–«%s» tiene un cierre desconocido («%s»): llave, barrera, cerrojo, precipicio o nada." % [de, a, cierre])
			un["cierre"] = ""
		if abre != "" and not indice.has(abre):
			err.append("La unión «%s»–«%s» se abre desde «%s», que no es ningún nodo." % [de, a, abre])
			un["ok"] = false
		if (cierre == "" or cierre == "precipicio") and abre != "":
			(res["avisos"] as Array).append("La unión «%s»–«%s» %s: su `abre` se ignora." % [de, a, "no tiene cierre" if cierre == "" else "es un precipicio (lo abre el puente de tierra)"])
		if cierre == "llave":
			n_llaves += 1
	res["uniones"] = uniones
	if n_llaves > 1:
		err.append("La receta tiene %d uniones con llave: por ahora el generador sabe hacer una sola puerta con llave por nivel." % n_llaves)
	if not err.is_empty() or int(res["inicio"]) < 0:
		res["errores"] = err
		return res
	var n: int = nodos.size()
	var ini: int = int(res["inicio"])
	# Todos unidos al inicio (sin mirar los cierres).
	var todo_abierto: Dictionary = _rec_alcance(n, uniones, ini, -1, true)
	for nd in nodos:
		if not (todo_abierto["prof"] as Dictionary).has(int(nd["i"])):
			err.append("El nodo «%s» no está unido al inicio." % String(nd["id"]))
	# `abre` que falta: el nodo más lejano que se alcanza sin cruzar esa unión (en una barrera, un puzle que acabe en activador).
	for u in uniones:
		var cierre: String = String(u["cierre"])
		if (cierre != "llave" and cierre != "barrera") or int(u["i_abre"]) >= 0:
			continue
		var sin: Dictionary = _rec_alcance(n, uniones, ini, int(u["k"]), false)
		var mejor: int = -1
		var prof_m: int = -1
		for j in (sin["orden"] as Array):
			var nd: Dictionary = nodos[int(j)]
			var vale: bool = _nodo_activador(nd, cat) if cierre == "barrera" else not ["lugar", "salida", "inicio"].has(String(nd["tipo"]))
			if vale and int(sin["prof"][int(j)]) > prof_m:
				prof_m = int(sin["prof"][int(j)])
				mejor = int(j)
		if mejor < 0:
			u["ok"] = false
			u["motivo"] = "no hay ningún nodo antes de la unión que pueda abrirla"
			err.append("La %s de la unión «%s»–«%s» no tiene quien la abra: %s." % ["llave" if cierre == "llave" else "barrera", String(u["de"]), String(u["a"]),
				"no hay sala antes de esa puerta donde poner el cofre de la llave" if cierre == "llave" else "pon antes un puzle de tipo salida (que acabe en activador) y dilo con `abre`"])
			continue
		u["i_abre"] = mejor
		u["abre"] = String(nodos[mejor]["id"])
		u["abre_auto"] = true
	# Qué puede abrir cada cierre.
	for u in uniones:
		var cierre2: String = String(u["cierre"])
		var ia: int = int(u["i_abre"])
		if ia < 0:
			continue
		var nd_a: Dictionary = nodos[ia]
		if cierre2 == "barrera" and not _nodo_activador(nd_a, cat):
			u["ok"] = false
			u["motivo"] = "«%s» no es un puzle que acabe en activador" % String(nd_a["id"])
			err.append("La barrera de la unión «%s»–«%s» se abre desde «%s», pero ese nodo no es un puzle cuya plantilla acabe en activador (`; tipo salida` con `; activa`)." % [String(u["de"]), String(u["a"]), String(nd_a["id"])])
		elif cierre2 == "llave" and ["lugar", "puzle"].has(String(nd_a["tipo"])):
			u["ok"] = false
			u["motivo"] = "«%s» es un %s: no queda sitio para el cofre de la llave" % [String(nd_a["id"]), String(nd_a["tipo"])]
			err.append("La llave de la unión «%s»–«%s» va en «%s», que es un %s: su sala es de la plantilla y no tiene sitio para el cofre. Ponla en una sala libre, de combate o de tesoro." % [String(u["de"]), String(u["a"]), String(nd_a["id"]), String(nd_a["tipo"])])
		elif cierre2 == "cerrojo" and ["lugar", "puzle", "inicio"].has(String(nd_a["tipo"])):
			u["ok"] = false
			u["motivo"] = "«%s» no puede cerrarse con cerrojo" % String(nd_a["id"])
			err.append("El cerrojo de la unión «%s»–«%s» cierra «%s», que es un %s: el cerrojo es para salas de pelea (combate, libre o tesoro)." % [String(u["de"]), String(u["a"]), String(nd_a["id"]), String(nd_a["tipo"])])
	# Nada detrás de su propia puerta: se juega en abstracto abriendo cada cierre cuando se llega a lo que lo abre.
	var juego: Dictionary = _rec_alcance(n, uniones, ini, -1, false)
	for u in uniones:
		var cierre3: String = String(u["cierre"])
		if (cierre3 == "llave" or cierre3 == "barrera") and int(u["i_abre"]) >= 0 and not (juego["abiertas"] as Dictionary).has(int(u["k"])):
			u["ok"] = false
			u["motivo"] = "lo que la abre queda detrás de ella"
			err.append("%s de la unión «%s»–«%s» (en «%s») queda DETRÁS de esa misma puerta, o de otra que depende de ella: no se puede abrir." % [
				"La llave" if cierre3 == "llave" else "El activador", String(u["de"]), String(u["a"]), String(u["abre"])])
	res["orden"] = juego["orden"]
	if err.is_empty():
		_analizar_glifos(res, cat, par_mapa)
	res["errores"] = err
	res["valida"] = err.is_empty()
	return res


## 11/12 (pasos 1 y 2 de docs/INVESTIGACION_GENERACION_COHERENTE_2026-12-11.md): el glifo viaja por la receta. Rellena en `res`: en cada nodo `da` (el suyo más el de su plantilla fija o lugar),
## `runas_en` (las runas con que se llega: las de partida de `par`, si se dan, más el `da` de cada nodo que lo DOMINA), `papel` y `glifo_papel` (ya resueltos); y `res.runas_en`
## {id: PackedStringArray}, `res.dominadores` {id: [ids, del más antiguo al más reciente]} y `res.usa_da`. Añade avisos (no errores).
## DOMINAR: «D domina a N» si TODO camino del inicio a N pasa por D. Se calcula jugando en abstracto con D vedado (`_rec_alcance` con `vetado`): lo que no se alcanza sin entrar en D está
## detrás de D. Como ese juego abre cada llave o barrera solo cuando se llega al nodo `abre`, los cierres cuentan: una unión cerrada con `abre = A` solo se cruza si A se alcanza SIN pasar
## por D. (Un cerrojo, un precipicio o la ausencia de cierre no obligan a nada: se pasa siempre.) Limitación: los nodos que abren un cierre se dan por alcanzados en cuanto se pisan;
## no se mira si el `da` de la sala que abre hace falta para resolver el puzle que abre (eso lo diría una plantilla fija con el aviso de runas).
static func _analizar_glifos(res: Dictionary, cat: Dictionary, par_mapa: Variant) -> void:
	var nodos: Array = res["nodos"]
	var uniones: Array = res["uniones"]
	var avisos: Array = res["avisos"]
	var n: int = nodos.size()
	var ini: int = int(res["inicio"])
	var orden: Array = res["orden"]
	var usa_da: bool = false
	var hay_camino: bool = false
	# --- 1 · lo que da cada nodo (el suyo y el de su plantilla), y su papel si la plantilla fija lo trae
	for nd in nodos:
		var da: Array = (nd["da"] as Array).duplicate()
		var pl: String = String(nd["plantilla"])
		if pl != "" and cat.has(pl) and ["lugar", "puzle"].has(String(nd["tipo"])):
			for g in (cat[pl].get("da", []) as Array):
				if not da.has(String(g)):
					da.append(String(g))
		nd["da"] = da
		usa_da = usa_da or not da.is_empty()
		hay_camino = hay_camino or String(nd["camino"]) == "principal"
	res["usa_da"] = usa_da
	# --- 2 · quién domina a quién
	var dominadores: Array = []
	for i in range(n):
		dominadores.append([])
	for d in range(n):
		if d == ini:
			for j in range(n):
				if j != ini:
					(dominadores[j] as Array).append(d)
			continue
		var alc: Dictionary = _rec_alcance(n, uniones, ini, -1, false, d)
		for j in range(n):
			if j != d and not (alc["prof"] as Dictionary).has(j):
				(dominadores[j] as Array).append(d)
	for i in range(n):
		(dominadores[i] as Array).sort_custom(func(a: int, b: int) -> bool: return orden.find(a) < orden.find(b))
	# --- 3 · las runas con que se llega a cada nodo
	var runas0: Variant = null
	if par_mapa is Dictionary:
		runas0 = runas_de(par_mapa)
	var runas_en: Dictionary = {}
	var dom_ids: Dictionary = {}
	for nd in nodos:
		var i: int = int(nd["i"])
		var tiene: Array = (runas0 as Array).duplicate() if runas0 != null else []
		var ids: Array = []
		for d2 in (dominadores[i] as Array):
			ids.append(String(nodos[int(d2)]["id"]))
			for g in (nodos[int(d2)]["da"] as Array):
				if not tiene.has(String(g)):
					tiene.append(String(g))
		nd["runas_en"] = tiene
		runas_en[String(nd["id"])] = PackedStringArray(tiene)
		dom_ids[String(nd["id"])] = ids
	res["runas_en"] = runas_en
	res["dominadores"] = dom_ids
	# --- 4 · papel y glifo de cada nodo (el papel del nodo manda; si no lo dice, el de su plantilla fija)
	for nd in nodos:
		var i2: int = int(nd["i"])
		var pl2: String = String(nd["plantilla"])
		var ep: Dictionary = cat[pl2] if pl2 != "" and cat.has(pl2) and ["lugar", "puzle"].has(String(nd["tipo"])) else {}
		if not ep.is_empty() and String(ep.get("papel", "")) != "":
			if String(nd["papel"]) == "":
				nd["papel"] = String(ep["papel"])
				if String(nd["glifo_papel"]) == "":
					nd["glifo_papel"] = Catalogo.glifo_de_papel(ep)
			elif String(nd["papel"]) != String(ep["papel"]):
				avisos.append("«%s»: pide el papel «%s» pero su plantilla «%s» es «%s»." % [String(nd["id"]), String(nd["papel"]), pl2, String(ep["papel"])])
		if String(nd["papel"]) == "respiro":
			nd["glifo_papel"] = ""
		elif String(nd["papel"]) != "" and String(nd["glifo_papel"]) == "":
			# sin glifo explícito: el último `da` que llega a este nodo (el suyo, o el del último nodo que lo domina que dé algo)
			if not (nd["da"] as Array).is_empty():
				nd["glifo_papel"] = String((nd["da"] as Array).back())
			else:
				for k in range((dominadores[i2] as Array).size() - 1, -1, -1):
					var dd: Array = nodos[int(dominadores[i2][k])]["da"]
					if not dd.is_empty():
						nd["glifo_papel"] = String(dd.back())
						break
	# --- 5 · las plantillas fijas que piden runas que aún no se tienen (solo si la receta usa `da` y se sabe con qué runas se parte)
	if usa_da and runas0 != null:
		for nd in nodos:
			var pl3: String = String(nd["plantilla"])
			if pl3 == "" or not cat.has(pl3) or not ["lugar", "puzle"].has(String(nd["tipo"])):
				continue
			var tiene2: Array = (nd["runas_en"] as Array).duplicate()
			for g in (nd["da"] as Array):
				if not tiene2.has(String(g)):
					tiene2.append(String(g))                   # lo que da el propio nodo vale para resolverlo (el tintero da el haz y el primer uso lo pide)
			if Catalogo.se_puede(cat[pl3], tiene2):
				continue
			for r in _runas_que_faltan(cat[pl3], tiene2):
				var donde: PackedStringArray = PackedStringArray()
				for otro in nodos:
					if (otro["da"] as Array).has(r) and String(otro["id"]) != String(nd["id"]):
						donde.append("«%s»" % String(otro["id"]))
				avisos.append("«%s»: la plantilla «%s» pide %s, que aquí aún no se tiene (%s)." % [String(nd["id"]), pl3, r,
					"se consigue en " + ", ".join(donde) if not donde.is_empty() else "no se consigue"])
	# --- 6 · la regla de Zelda: tras el glifo, una sala que lo ENSEÑE antes del primer examen, y tres salas principales que lo pidan
	if not hay_camino:
		return
	for g_nd in nodos:
		if String(g_nd["camino"]) != "principal" or (g_nd["da"] as Array).is_empty():
			continue
		var pos_g: int = orden.find(int(g_nd["i"]))
		for x in (g_nd["da"] as Array):
			var x_s: String = String(x)
			var primer_ensena: int = -1
			var primer_examen: int = -1
			var n_pide: int = 0
			var quien_ensena: String = ""
			var quien_examen: String = ""
			for idx in range(pos_g + 1, orden.size()):
				var nd2: Dictionary = nodos[int(orden[idx])]
				if String(nd2["camino"]) != "principal":
					continue
				if String(nd2["papel"]) == "ensena" and String(nd2["glifo_papel"]) == x_s and primer_ensena < 0:
					primer_ensena = idx
					quien_ensena = String(nd2["id"])
				if String(nd2["papel"]) == "examen" and String(nd2["glifo_papel"]) == x_s and primer_examen < 0:
					primer_examen = idx
					quien_examen = String(nd2["id"])
				if _nodo_pide_glifo(nd2, cat, x_s):
					n_pide += 1
			if primer_ensena < 0:
				avisos.append("«%s»: tras darte %s no hay en el camino principal ninguna sala que lo ENSEÑE (`papel` ensena %s: el glifo solo, sin peligro)." % [String(g_nd["id"]), x_s, x_s])
			if primer_examen >= 0 and (primer_ensena < 0 or primer_examen < primer_ensena):
				avisos.append("«%s»: el primer examen de %s («%s») llega antes de que se enseñe%s." % [String(g_nd["id"]), x_s, quien_examen, "" if primer_ensena < 0 else " («%s»)" % quien_ensena])
			if n_pide < 3:
				avisos.append("«%s»: tras darte %s solo hay %d salas de puzle en el camino principal que lo pidan (hacen falta 3 por lo menos: enseñar, practicar y examinar)." % [String(g_nd["id"]), x_s, n_pide])


## ¿Pide el nodo `nd` (un puzle) el glifo `x`? Una plantilla fija, si su papel tiene ese glifo o si TODAS sus maneras de resolverse lo piden; un nodo de filtro, si su papel tiene ese glifo o su filtro lo pide.
static func _nodo_pide_glifo(nd: Dictionary, cat: Dictionary, x: String) -> bool:
	if String(nd["tipo"]) != "puzle":
		return false
	var pl: String = String(nd["plantilla"])
	if pl != "":
		if not cat.has(pl):
			return false
		var e: Dictionary = cat[pl]
		if String(e.get("papel", "")) != "" and Catalogo.glifo_de_papel(e) == x:
			return true
		var nec: Array = e.get("necesita", [])
		if nec.is_empty():
			return false
		for alt in nec:
			if not (alt as Array).has(x):
				return false
		return true
	if String(nd["papel"]) != "" and String(nd["glifo_papel"]) == x:
		return true
	var f: Variant = (nd["filtro"] as Dictionary).get("necesita", "")
	if f is Array:
		return (f as Array).has(x)
	return String(f).replace(",", "+").split("+", false).has(x)


## Las runas que faltan de la manera de resolver `e` a la que menos le faltan (para decir qué falta).
static func _runas_que_faltan(e: Dictionary, tiene: Array) -> Array:
	var mejor: Array = []
	var primero: bool = true
	var tengo: Array = tiene + ["haz", "muro"] if tiene.has("linea") else tiene
	for alt in (e.get("necesita", []) as Array):
		var falta: Array = []
		for r in (alt as Array):
			var rr: String = String(r)
			if (rr == "linea" and not (tengo.has("haz") and tengo.has("muro"))) or (rr != "linea" and not tengo.has(rr)):
				falta.append(rr)
		if primero or falta.size() < mejor.size():
			mejor = falta
			primero = false
	return mejor


## Lo que la jugadora alcanza desde `ini`: los cierres sin llave (nada, precipicio, cerrojo) están abiertos; una llave o una barrera se abre en cuanto se
## llega a su nodo `abre`. `excluida` (>= 0): esa unión no se cruza nunca. `todo`: todas abiertas (para ver si el grafo está unido). `vetado` (>= 0, 11/12): ese NODO no se pisa nunca
## (para saber qué queda detrás de él: ver `_analizar_glifos`).
## {orden: [i…] en el orden en que se alcanzan, prof: {i: pasos}, abiertas: {k: true}}.
static func _rec_alcance(_n: int, uniones: Array, ini: int, excluida: int, todo: bool, vetado: int = -1) -> Dictionary:
	var abiertas: Dictionary = {}
	for u in uniones:
		if not bool(u["ok"]) and not todo:
			continue
		if int(u["i_de"]) < 0 or int(u["i_a"]) < 0 or int(u["k"]) == excluida:
			continue
		if todo or not ["llave", "barrera"].has(String(u["cierre"])):
			abiertas[int(u["k"])] = true
	var prof: Dictionary = {ini: 0}
	var orden: Array = [ini]
	var cola: Array = [ini]
	var q: int = 0
	while true:
		while q < cola.size():
			var x: int = int(cola[q])
			q += 1
			for u in uniones:
				if not abiertas.has(int(u["k"])):
					continue
				var y: int = -1
				if int(u["i_de"]) == x:
					y = int(u["i_a"])
				elif int(u["i_a"]) == x:
					y = int(u["i_de"])
				if y >= 0 and y != vetado and not prof.has(y):
					prof[y] = int(prof[x]) + 1
					orden.append(y)
					cola.append(y)
		var cambio: bool = false
		for u in uniones:
			var k: int = int(u["k"])
			if abiertas.has(k) or k == excluida or int(u["i_abre"]) < 0 or int(u["i_de"]) < 0 or int(u["i_a"]) < 0 or not prof.has(int(u["i_abre"])):
				continue
			abiertas[k] = true
			cambio = true
			# lo que había al otro lado de la puerta recién abierta entra en la cola
			for par in [[int(u["i_de"]), int(u["i_a"])], [int(u["i_a"]), int(u["i_de"])]]:
				if prof.has(int(par[0])) and not prof.has(int(par[1])) and int(par[1]) != vetado:
					prof[int(par[1])] = int(prof[int(par[0])]) + 1
					orden.append(int(par[1]))
					cola.append(int(par[1]))
		if not cambio:
			break
	return {"orden": orden, "prof": prof, "abiertas": abiertas}


## ¿Puede el nodo `nd` abrir una barrera? Un puzle cuya plantilla acaba en activador (`; tipo salida` con `; activa pieza.señal`), o uno de filtro que pide ese tipo.
static func _nodo_activador(nd: Dictionary, cat: Dictionary) -> bool:
	if String(nd["tipo"]) != "puzle":
		return false
	var pl: String = String(nd["plantilla"])
	if pl != "":
		return cat.has(pl) and String(cat[pl]["tipo"]) == "salida" and String(cat[pl]["activa"]).contains(".")
	return String((nd["filtro"] as Dictionary).get("tipo", "")) == "salida"


func _receta_activa() -> bool:
	return bool(_rec.get("activa", false))


## 31/12: el LUGAR único que pide el nodo `inicio` de la receta en su `plantilla` ("" si ninguno): la sala de inicio mide lo que su plano y se llega y se vuelve por donde él dice.
func _rec_lugar_inicio() -> String:
	var nodos: Array = _rec.get("nodos", [])
	var i: int = int(_rec.get("inicio", -1))
	if i < 0 or i >= nodos.size():
		return ""
	var pl: String = String(nodos[i]["plantilla"])
	return pl if pl != "" and Catalogo.todos().has(pl) and Catalogo.es_lugar(Catalogo.todos()[pl]) else ""


## ¿Las salas del plano son las de la receta? (sala i = nodo i). No lo son si el plano salió de reserva o si un plano congelado es de otra receta.
func _salas_de_receta() -> bool:
	var nodos: Array = _rec.get("nodos", [])
	if salas.size() < nodos.size():
		return false
	for i in range(nodos.size()):
		if String(salas[i].get("nodo", "")) != String(nodos[i]["id"]):
			return false
	return true


func _rec_union_de(cierre: String) -> Dictionary:
	for u in _rec.get("uniones", []):
		if String(u["cierre"]) == cierre:
			return u
	return {}


## La puerta donde va el cierre de la unión `k` (la que toca el nodo que se alcanza más tarde). {} si no hay.
func _puerta_de_union(k: int) -> Dictionary:
	var otra: Dictionary = {}
	for pu in puertas:
		if int(pu.get("u", -1)) != k:
			continue
		if bool(pu.get("uc", false)):
			return pu
		if otra.is_empty():
			otra = pu
	return otra


## El nodo que se alcanza más tarde de los dos de una unión (el que queda «detrás»).
func _rec_tarde(u: Dictionary) -> int:
	var orden: Array = _rec.get("orden", [])
	var a: int = orden.find(int(u["i_a"]))
	var d: int = orden.find(int(u["i_de"]))
	return int(u["i_de"]) if d > a else int(u["i_a"])


## La plantilla lugar `cid`, resuelta (con `desde_mapa`, el mapa de origen se lee una vez por `generar`).
func _lugar(cid: String) -> Dictionary:
	if not _lugares_cache.has(cid):
		var cat: Dictionary = Catalogo.todos()
		_lugares_cache[cid] = Catalogo.resolver_lugar(cat[cid]) if cat.has(cid) else {"error": "no está en el catálogo."}
	return _lugares_cache[cid]


## Las plantillas que valen para un nodo `puzle` de filtro, por la puntuación estable de v2 en su sala (la primera es la que prefiere). Sin repetir las de
## `usadas`, sin lugares ni franjas (`estira`) y con los filtros del mapa (runas o kit, solo aceptados, estilo).
func _rec_candidatas_filtro(nd: Dictionary, usadas: Dictionary) -> Array:
	var cat: Dictionary = Catalogo.todos()
	var f: Dictionary = nd["filtro"]
	var tipo_f: String = String(f.get("tipo", ""))
	var pide: Array = []
	var nec: Variant = f.get("necesita", "")
	if nec is Array:
		for r in nec:
			pide.append(String(r).strip_edges())
	else:
		for r in String(nec).replace(",", "+").split("+", false):
			if String(r).strip_edges() != "":
				pide.append(String(r).strip_edges())
	var ids: Array = []
	# 11/12: con `da` en la receta, las runas son las de ese nodo (`runas_en`); sin él, las del mapa de siempre. Y el `papel` del nodo (con su glifo) filtra por el papel de la plantilla.
	var runas_nodo: Variant = nd["runas_en"] if bool(_rec.get("usa_da", false)) and nd.has("runas_en") else null
	var papel_f: String = String(nd.get("papel", ""))
	var glifo_f: String = String(nd.get("glifo_papel", ""))
	for cid in cat:
		var e: Dictionary = cat[cid]
		if usadas.has(cid) or String(e["estira"]) != "" or not _vale_plantilla(e, runas_nodo):
			continue
		if papel_f != "":
			if String(e.get("papel", "")) != papel_f or (glifo_f != "" and Catalogo.glifo_de_papel(e) != glifo_f):
				continue
		if not pasa_dificultad(e, f.get("dificultad", []), bool(f.get("solo_con_dificultad", false))):
			continue                                     # 3/12 (fase 3): el filtro de dificultad del nodo
		if tipo_f != "":
			if String(e["tipo"]) != tipo_f:
				continue
		elif Catalogo.es_combate(e) and papel_f == "":
			continue                                     # 11/12: con `papel` (p. ej. de guardia) también valen las salas de combate
		if bool(f.get("sin_papel", false)) and String(e.get("papel", "")) != "":
			continue                                     # 11/12: el relleno de un esqueleto no se come las plantillas que otro nodo pide por papel
		var cumple: bool = true
		for r in pide:
			var en_alguna: bool = false
			for alt in e["necesita"]:
				en_alguna = en_alguna or (alt as Array).has(r) or (r == "linea" and ((alt as Array).has("haz") or (alt as Array).has("muro")))       # 10/12: `linea` (antiguo) vale por haz o muro
			cumple = cumple and en_alguna
		if cumple:
			ids.append(cid)
	# 3/12 (Pablo: en ruinas, salas de puzle de 3 × 3 como mucho, para verlas de un vistazo): si alguna de las que valen cabe en
	# PUZLE_RUINAS_MAX × PUZLE_RUINAS_MAX, solo esas. Si ninguna cabe (otro tipo, otras runas), las de siempre.
	if String(p.get("estilo", "")) == "ruinas":
		var chicas: Array = ids.filter(func(c: String) -> bool: return int(cat[c]["ancho"]) <= PUZLE_RUINAS_MAX and int(cat[c]["alto"]) <= PUZLE_RUINAS_MAX)
		if not chicas.is_empty():
			ids = chicas
	return _plantillas_por_puntuacion(ids, _semilla_sala("puzles", int(nd["i"])))


const PUZLE_RUINAS_MAX: int = 3


## Lo que el plano necesita saber de un nodo: {tam, largo (pasillo; 0 si no), entradas: [lados], plantilla; y en los lugares, ent_ofs / bocas:
## {lado: [desplazamientos a lo largo de ese lado donde puede ir la puerta]} (sin la clave = cualquiera)}.
func _rec_info_nodo(nd: Dictionary, usadas: Dictionary) -> Dictionary:
	var inf: Dictionary = {"tam": Vector2i(4, 4), "largo": 0, "entradas": [0, 1, 2, 3], "plantilla": ""}
	var tam_pedido: Vector2i = nd["tam"]
	var lmin: int = clampi(int(p["lado_min"]), 3, 12)
	var lmax: int = clampi(int(p["lado_max"]), lmin, 16)
	var tipo_i: String = String(nd["tipo"])
	if tipo_i == "inicio" and _rec_lugar_inicio() != "":
		tipo_i = "lugar"                                # 31/12: el inicio con `plantilla` de lugar (la boca de los túneles)
	match tipo_i:
		"lugar":
			var e: Dictionary = _lugar(String(nd["plantilla"]))
			if String(e.get("error", "")) != "":
				errores.append("El lugar «%s» del nodo «%s» no se puede usar: %s" % [String(nd["plantilla"]), String(nd["id"]), String(e["error"])])
				return inf
			var tw: int = int(e["ancho"])
			var th: int = int(e["alto"])
			var filas: Array = e["filas"]
			inf["tam"] = Vector2i(tw, th)
			inf["plantilla"] = String(nd["plantilla"])
			if tam_pedido != Vector2i.ZERO:
				avisos.append("El nodo «%s» es un lugar: mide lo que su plano (%d × %d) y su `tam` se ignora." % [String(nd["id"]), tw, th])
			var ec: Vector2i = e["entrada_c"]
			var ent: Array = []
			var ent_ofs: Dictionary = {}
			for l in Catalogo.entradas(e):
				var lado: int = LADOS.find(String(l))
				var ofs: Array = []
				if ec.x >= 0:
					if (lado == 0 and ec.y == 0) or (lado == 2 and ec.y == th - 1):
						ofs = [ec.x]
					elif (lado == 3 and ec.x == 0) or (lado == 1 and ec.x == tw - 1):
						ofs = [ec.y]
				else:
					ofs = _rec_bordes_suelo(filas, lado, tw, th)
				if not ofs.is_empty():
					ent.append(lado)
					ent_ofs[lado] = ofs
			if ent.is_empty():
				errores.append("El lugar «%s» no tiene por dónde entrar: su `S` tiene que estar en el borde del lado de `; entrada` (%s)." % [String(nd["plantilla"]), " ".join(PackedStringArray(Catalogo.entradas(e)))])
				return inf
			inf["entradas"] = ent
			inf["ent_ofs"] = ent_ofs
			var bocas: Dictionary = {}
			var lados_b: Array = e.get("bocas", [])
			for lado2 in range(4):
				if lados_b.is_empty() or lados_b.has(LADOS[lado2]):
					bocas[lado2] = _rec_bordes_suelo(filas, lado2, tw, th)
			inf["bocas"] = bocas
		"puzle":
			var cid: String = String(nd["plantilla"])
			if cid == "":
				var cands: Array = _rec_candidatas_filtro(nd, usadas)
				if cands.is_empty():
					errores.append("Ninguna plantilla del catálogo cumple el filtro del nodo «%s» (%s) con las runas y opciones de este mapa." % [String(nd["id"]), JSON.stringify(nd["filtro"])])
					return inf
				cid = String(cands[0])
				usadas[cid] = true
			var e2: Dictionary = Catalogo.todos()[cid]
			var tw2: int = int(e2["ancho"])
			if String(e2["estira"]) == "x":
				tw2 = int(e2.get("ancho_min", 0))
				for f in e2["filas"]:
					tw2 = maxi(tw2, String(f).rstrip(" ").length())
			inf["tam"] = Vector2i(maxi(tw2 + 2, tam_pedido.x), maxi(int(e2["alto"]) + 2, tam_pedido.y))
			inf["plantilla"] = cid
			# 3/12 (Pablo: «que las salas con puzle sean más pequeñas en ruinas, como mucho 3 × 3, para verlas de un vistazo; más densas, y que las trampas
			# y puzles bloqueen el avance»): una plantilla de puzle con `; bocas` va A RAS: la sala mide justo su plano (sin la casilla de margen) y, como en
			# los lugares, se entra solo por los bordes de suelo de su `; entrada` y se sale solo por los de sus `; bocas`. Así la salida queda al otro lado de
			# la trampa y no se puede rodear. No se refleja (los lados de entrada y salida son fijos).
			if not (e2.get("bocas", []) as Array).is_empty() and String(e2["estira"]) != "x":
				var th2: int = int(e2["alto"])
				inf["tam"] = Vector2i(tw2, th2)
				if tam_pedido != Vector2i.ZERO:
					avisos.append("El nodo «%s» lleva una plantilla a ras («%s», con `; bocas`): mide lo que su plano (%d × %d) y su `tam` se ignora." % [String(nd["id"]), cid, tw2, th2])
				var filas_r: Array = e2["filas"]
				var ent_r: Array = []
				var ofs_r: Dictionary = {}
				for l_r in Catalogo.entradas(e2):
					var lado_r: int = LADOS.find(String(l_r))
					var o_r: Array = _rec_bordes_suelo(filas_r, lado_r, tw2, th2)
					if not o_r.is_empty():
						ent_r.append(lado_r)
						ofs_r[lado_r] = o_r
				var bocas_r: Dictionary = {}
				for l_b in e2["bocas"]:
					var lado_b: int = LADOS.find(String(l_b))
					if lado_b >= 0:
						bocas_r[lado_b] = _rec_bordes_suelo(filas_r, lado_b, tw2, th2)
				inf["entradas"] = ent_r
				inf["ent_ofs"] = ofs_r
				inf["bocas"] = bocas_r
				return inf
			var ent2: Array = []
			# 3/12 (fase 3): si se puede reflejar, también sus lados de entrada reflejados (al estamparla, `_espejo_para` elige la orientación que da a la puerta).
			var lados_e: Array = Catalogo.entradas(e2)
			var forz_e: Variant = _espejo_forzado(int(nd["i"]))
			if Catalogo.se_puede_reflejar(e2):
				if not forz_e is bool:
					lados_e = lados_e + Catalogo.lados_reflejados(lados_e)
				elif bool(forz_e):
					lados_e = Catalogo.lados_reflejados(lados_e)
			for l2 in lados_e:
				if not ent2.has(LADOS.find(String(l2))):
					ent2.append(LADOS.find(String(l2)))
			inf["entradas"] = ent2
		"pasillo":
			inf["largo"] = maxi(tam_pedido.x, tam_pedido.y) if tam_pedido != Vector2i.ZERO else _azar(3, 6)
		_:
			var minimo: Vector2i = {"campamento": Vector2i(8, 7), "jefe": JEFE_LADO_MIN, "combate": Vector2i(4, 4), "inicio": Vector2i(4, 4), "salida": Vector2i(4, 4)}.get(String(nd["tipo"]), Vector2i(3, 3))
			var t: Vector2i = Vector2i(_azar(lmin, lmax), _azar(lmin, lmax))
			if tam_pedido != Vector2i.ZERO:
				t = tam_pedido
			inf["tam"] = Vector2i(maxi(t.x, minimo.x), maxi(t.y, minimo.y))
	return inf


## Desplazamientos a lo largo del lado `lado` de un plano de `tw` × `th` cuya casilla del borde es suelo (ni `#` ni vacío): donde puede abrirse una puerta.
static func _rec_bordes_suelo(filas: Array, lado: int, tw: int, th: int) -> Array:
	var res: Array = []
	var largo: int = tw if lado % 2 == 0 else th
	for o in range(largo):
		var c: Vector2i
		match lado:
			0:
				c = Vector2i(o, 0)
			1:
				c = Vector2i(tw - 1, o)
			2:
				c = Vector2i(o, th - 1)
			_:
				c = Vector2i(0, o)
		var ch: String = String(filas[c.y])[c.x] if c.y < filas.size() and c.x < String(filas[c.y]).length() else "#"
		if ch != "#" and ch != " ":
			res.append(o)
	return res


static func _rec_celda_puerta(r: Rect2i, lado: int, o: int) -> Vector2i:
	match lado:
		0:
			return Vector2i(r.position.x + o, r.position.y - 1)
		1:
			return Vector2i(r.end.x, r.position.y + o)
		2:
			return Vector2i(r.position.x + o, r.end.y)
	return Vector2i(r.position.x - 1, r.position.y + o)


## La sala de tamaño `t` que tiene la puerta `d` en su lado `lx`, en el desplazamiento `ox` de ese lado.
static func _rec_rect_junto(d: Vector2i, lx: int, ox: int, t: Vector2i) -> Rect2i:
	match lx:
		0:
			return Rect2i(d.x - ox, d.y + 1, t.x, t.y)
		1:
			return Rect2i(d.x - t.x, d.y - ox, t.x, t.y)
		2:
			return Rect2i(d.x - ox, d.y - t.y, t.x, t.y)
	return Rect2i(d.x + 1, d.y - ox, t.x, t.y)


func _rec_tam(info: Array, i: int, lado_q: int) -> Vector2i:
	var inf: Dictionary = info[i]
	if int(inf["largo"]) > 0:
		return Vector2i(2, int(inf["largo"])) if lado_q % 2 == 0 else Vector2i(int(inf["largo"]), 2)
	return inf["tam"]


func _rec_bocas(inf: Dictionary, lado: int, tam: Vector2i, entrada: bool) -> Array:
	var clave: String = "ent_ofs" if entrada else "bocas"
	if not inf.has(clave):
		return range(tam.x if lado % 2 == 0 else tam.y)
	return (inf[clave] as Dictionary).get(lado, [])


## ¿Caben estos rectángulos sin tocar (con una casilla de pared en medio) ninguno de los ya puestos?
static func _rec_libre(ocupadas: Array, rs: Array) -> bool:
	for r in rs:
		var gorda: Rect2i = (r as Rect2i).grow(1)
		for o in ocupadas:
			if gorda.intersects(o):
				return false
	return true


## Un sitio para el nodo `x` pegado al nodo ya puesto `q`: {rect, pasillo (Rect2i o null), puertas: [casillas]} o {} si la tirada no vale.
## `entrada`: es la unión por la que se llega a `x` (se respeta su `; entrada`).
func _rec_candidato(info: Array, pos: Dictionary, x: int, q: int, entrada: bool) -> Dictionary:
	var inf_x: Dictionary = info[x]
	var ents: Array = inf_x["entradas"] if entrada else [0, 1, 2, 3]
	if ents.is_empty():
		return {}
	var lx: int = int(ents[_azar(0, ents.size() - 1)])
	var lq: int = (lx + 2) % 4
	var rq: Rect2i = pos[q]
	var oq_l: Array = _rec_bocas(info[q], lq, rq.size, false)
	var t: Vector2i = _rec_tam(info, x, lq)
	var ox_l: Array = _rec_bocas(inf_x, lx, t, entrada)
	if oq_l.is_empty() or ox_l.is_empty():
		return {}
	var d: Vector2i = _rec_celda_puerta(rq, lq, int(oq_l[_azar(0, oq_l.size() - 1)]))
	var ox: int = int(ox_l[_azar(0, ox_l.size() - 1)])
	var res: Dictionary = {"puertas": [d], "pasillo": null}
	if int(inf_x["largo"]) == 0 and int((info[q] as Dictionary)["largo"]) == 0 and _pct(clampf(float(p["pasillos"]), 0.0, 90.0)):
		var largo: int = _azar(2, 4)
		var v: Vector2i = DIRS[lq]
		var c1: Vector2i = d + v
		var c2: Vector2i = d + v * largo
		res["pasillo"] = Rect2i(mini(c1.x, c2.x), mini(c1.y, c2.y), absi(c2.x - c1.x) + 1, absi(c2.y - c1.y) + 1)
		d = d + v * (largo + 1)
		(res["puertas"] as Array).append(d)
	res["rect"] = _rec_rect_junto(d, lx, ox, t)
	return res


## La casilla de pared por donde se pueden unir dos salas ya puestas que comparten pared (en un sitio que admiten las dos). [] si no.
func _rec_puerta_comun(info: Array, a: int, ra: Rect2i, b: int, rb: Rect2i) -> Array:
	var lado_a: int = -1
	if rb.end.y + 1 == ra.position.y:
		lado_a = 0
	elif ra.end.y + 1 == rb.position.y:
		lado_a = 2
	elif rb.end.x + 1 == ra.position.x:
		lado_a = 3
	elif ra.end.x + 1 == rb.position.x:
		lado_a = 1
	if lado_a < 0:
		return []
	var ob: Array = _rec_bocas(info[b], (lado_a + 2) % 4, rb.size, false)
	var cands: Array = []
	for o in _rec_bocas(info[a], lado_a, ra.size, false):
		var c: Vector2i = _rec_celda_puerta(ra, lado_a, int(o))
		if ob.has(c.x - rb.position.x if lado_a % 2 == 0 else c.y - rb.position.y):
			cands.append(c)
	if cands.is_empty():
		return []
	return [cands[cands.size() / 2]]


## Un pasillo recto (una casilla de ancho) entre dos salas ya puestas, por sitios que admiten las dos y sin tocar nada más. {} si no hay.
func _rec_pasillo_recto(info: Array, a: int, ra: Rect2i, b: int, rb: Rect2i, ocupadas: Array) -> Dictionary:
	for lado_a in range(4):
		var v: Vector2i = DIRS[lado_a]
		var lado_b: int = (lado_a + 2) % 4
		var ob: Array = _rec_bocas(info[b], lado_b, rb.size, false)
		for o in _rec_bocas(info[a], lado_a, ra.size, false):
			var d1: Vector2i = _rec_celda_puerta(ra, lado_a, int(o))
			for largo in range(1, 16):
				var d2: Vector2i = d1 + v * (largo + 1)
				if not rb.has_point(d2 + v):
					continue
				if ob.has(d2.x - rb.position.x if lado_a % 2 == 0 else d2.y - rb.position.y):
					var c1: Vector2i = d1 + v
					var c2: Vector2i = d1 + v * largo
					var pas: Rect2i = Rect2i(mini(c1.x, c2.x), mini(c1.y, c2.y), absi(c2.x - c1.x) + 1, absi(c2.y - c1.y) + 1)
					if _rec_libre(ocupadas, [pas]):
						return {"pasillo": pas, "puertas": [d1, d2]}
				break
	return {}


## Una colocación entera, en coordenadas libres (el inicio en 0,0). {pos: {nodo: Rect2i}, pasillos: [Rect2i], puertas: [{c, a, b, u}]} (a y b: índice de
## nodo, o n + k para el pasillo k); o {fallo: nodo, junto: nodo} / {fallo_union: k}.
func _rec_colocar(info: Array, orden: Array, padre: Dictionary) -> Dictionary:
	var uniones: Array = _rec["uniones"]
	var n: int = info.size()
	var ini: int = int(orden[0])
	var pos: Dictionary = {ini: Rect2i(Vector2i.ZERO, _rec_tam(info, ini, 0))}
	var ocupadas: Array = [pos[ini]]
	var pasillos: Array = []
	var pls: Array = []
	var hechas: Dictionary = {}
	for x0 in orden.slice(1):
		var x: int = int(x0)
		var vecinos: Array = []
		for u in uniones:
			if int(u["i_de"]) == x and pos.has(int(u["i_a"])):
				vecinos.append([int(u["k"]), int(u["i_a"])])
			elif int(u["i_a"]) == x and pos.has(int(u["i_de"])):
				vecinos.append([int(u["k"]), int(u["i_de"])])
		var pu: Array = padre[x]
		var mejor: Dictionary = {}
		var punt_m: int = -1
		for t in range(REC_CANDIDATOS):
			var anc: Array = pu if (t % 3 != 2 or vecinos.size() <= 1) else vecinos[_azar(0, vecinos.size() - 1)]
			var c: Dictionary = _rec_candidato(info, pos, x, int(anc[1]), int(anc[0]) == int(pu[0]))
			if c.is_empty():
				continue
			var rs: Array = [c["rect"]]
			if c["pasillo"] != null:
				rs.append(c["pasillo"])
			if not _rec_libre(ocupadas, rs):
				continue
			var extra: Array = []
			for v in vecinos:
				if int(v[0]) == int(anc[0]):
					continue
				var dc: Array = _rec_puerta_comun(info, x, c["rect"], int(v[1]), pos[int(v[1])])
				if not dc.is_empty():
					extra.append([int(v[0]), int(v[1]), dc[0]])
			c["anc"] = anc
			c["extra"] = extra
			if extra.size() > punt_m:
				mejor = c
				punt_m = extra.size()
			if punt_m >= vecinos.size() - 1:
				break
		if mejor.is_empty():
			return {"fallo": x, "junto": int(pu[1])}
		pos[x] = mejor["rect"]
		ocupadas.append(mejor["rect"])
		var k: int = int(mejor["anc"][0])
		var q: int = int(mejor["anc"][1])
		if mejor["pasillo"] != null:
			var ip: int = n + pasillos.size()
			pasillos.append(mejor["pasillo"])
			ocupadas.append(mejor["pasillo"])
			pls.append({"c": mejor["puertas"][0], "a": q, "b": ip, "u": k})
			pls.append({"c": mejor["puertas"][1], "a": ip, "b": x, "u": k})
		else:
			pls.append({"c": mejor["puertas"][0], "a": q, "b": x, "u": k})
		hechas[k] = true
		for ex in mejor["extra"]:
			pls.append({"c": ex[2], "a": int(ex[1]), "b": x, "u": int(ex[0])})
			hechas[int(ex[0])] = true
	# Las uniones que cierran un bucle y aún no tienen puerta: pared compartida o pasillo recto.
	for u in uniones:
		var k2: int = int(u["k"])
		if hechas.has(k2):
			continue
		var a: int = int(u["i_de"])
		var b: int = int(u["i_a"])
		var dc2: Array = _rec_puerta_comun(info, a, pos[a], b, pos[b])
		if not dc2.is_empty():
			pls.append({"c": dc2[0], "a": a, "b": b, "u": k2})
			continue
		var pr: Dictionary = _rec_pasillo_recto(info, a, pos[a], b, pos[b], ocupadas)
		if pr.is_empty():
			return {"fallo_union": k2}
		var ip2: int = n + pasillos.size()
		pasillos.append(pr["pasillo"])
		ocupadas.append(pr["pasillo"])
		pls.append({"c": pr["puertas"][0], "a": a, "b": ip2, "u": k2})
		pls.append({"c": pr["puertas"][1], "a": ip2, "b": b, "u": k2})
	return {"pos": pos, "pasillos": pasillos, "puertas": pls}


## EL ALGORITMO «recorrido»: una sala por nodo de la receta (sala i = nodo i), en anchura desde el inicio, cada una pegada a un lado libre de su vecina ya
## puesta con una puerta en la pared común o un pasillo corto (`pasillos` %). Las uniones de más cierran bucles si las salas quedan vecinas o se unen con un
## pasillo recto; si no, error. La semilla cambia lados, desplazamientos, pasillos y tamaños sin `tam`; nunca el grafo ni la plantilla de un nodo fijado.
## Se rehace hasta REC_INTENTOS veces; si no cabe, error con el nodo que no cupo. Las salas comparten tabiques de una casilla (como los muros finos de
## «pagina»): no hay roca entre ellas, solo el margen de alrededor.
func _gen_recorrido() -> void:
	if not bool(_rec.get("valida", false)):
		_recorrido_de_reserva()
		return
	var nodos: Array = _rec["nodos"]
	var uniones: Array = _rec["uniones"]
	var n: int = nodos.size()
	var usadas: Dictionary = {}
	for nd in nodos:
		if ["lugar", "puzle"].has(String(nd["tipo"])) and String(nd["plantilla"]) != "":
			usadas[String(nd["plantilla"])] = true
	var n_err: int = errores.size()
	var info: Array = []
	for nd in nodos:
		info.append(_rec_info_nodo(nd, usadas))
	if errores.size() > n_err:
		_recorrido_de_reserva()
		return
	# Orden en anchura desde el inicio (sin mirar cierres: es la forma, no el juego) y la unión por la que se llega a cada nodo.
	var ini: int = int(_rec["inicio"])
	var orden: Array = [ini]
	var padre: Dictionary = {}
	var q: int = 0
	while q < orden.size():
		var x: int = int(orden[q])
		q += 1
		for u in uniones:
			var y: int = int(u["i_a"]) if int(u["i_de"]) == x else (int(u["i_de"]) if int(u["i_a"]) == x else -1)
			if y >= 0 and y != ini and not padre.has(y):
				padre[y] = [int(u["k"]), x]
				orden.append(y)
	var auto: bool = bool(p.get("tamano_auto", false)) or int(p["ancho"]) <= 0 or int(p["alto"]) <= 0
	var aw: int = clampi(int(p["ancho"]), 15, ANCHO_MAX)
	var ah: int = clampi(int(p["alto"]), 15, ALTO_MAX)
	var res: Dictionary = {}
	var fallos: Dictionary = {}
	var motivo: String = ""
	var caja: Rect2i = Rect2i()
	for _intento in range(REC_INTENTOS):
		var r: Dictionary = _rec_colocar(info, orden, padre)
		if r.has("fallo"):
			var clave: String = "El nodo «%s» no cabe junto a «%s» (se ha probado %d veces): dale otro tamaño, quita uniones que lo aprieten o cambia la semilla." % [
				String(nodos[int(r["fallo"])]["id"]), String(nodos[int(r["junto"])]["id"]), REC_INTENTOS]
			fallos[clave] = int(fallos.get(clave, 0)) + 1
			continue
		if r.has("fallo_union"):
			var un: Dictionary = uniones[int(r["fallo_union"])]
			var clave2: String = "La unión «%s»–«%s» cierra un bucle, pero sus salas no han quedado vecinas ni se pueden unir con un pasillo recto: quítala o cambia la semilla." % [String(un["de"]), String(un["a"])]
			fallos[clave2] = int(fallos.get(clave2, 0)) + 1
			continue
		caja = Rect2i()
		var primera: bool = true
		for rr in (r["pos"] as Dictionary).values() + (r["pasillos"] as Array):
			caja = rr if primera else caja.merge(rr)
			primera = false
		if auto and (caja.size.x + 2 * MARGEN_RECORRIDO > ANCHO_MAX or caja.size.y + 2 * MARGEN_RECORRIDO > ALTO_MAX):
			var clave3: String = "El recorrido ocupa %d × %d casillas: más de lo que cabe en un mapa (%d × %d)." % [caja.size.x, caja.size.y, ANCHO_MAX, ALTO_MAX]
			fallos[clave3] = int(fallos.get(clave3, 0)) + 1
			continue
		if not auto and (caja.size.x > aw - 2 or caja.size.y > ah - 2):
			var clave4: String = "El recorrido no cabe en %d × %d (ha ocupado %d × %d más el borde): agranda el mapa o pon ancho y alto a 0 (tamaño automático)." % [aw, ah, caja.size.x, caja.size.y]
			fallos[clave4] = int(fallos.get(clave4, 0)) + 1
			continue
		res = r
		break
	if res.is_empty():
		var peor: int = -1
		for f in fallos:
			if int(fallos[f]) > peor:
				peor = int(fallos[f])
				motivo = String(f)
		errores.append(motivo)
		if OS.has_environment("MS_DEPURA_RECORRIDO"):
			print("DEPURA fallos: ", fallos)
		_recorrido_de_reserva()
		return
	var off: Vector2i
	if auto:
		w = caja.size.x + 2 * MARGEN_RECORRIDO
		h = caja.size.y + 2 * MARGEN_RECORRIDO
		off = Vector2i(MARGEN_RECORRIDO, MARGEN_RECORRIDO) - caja.position
	else:
		w = aw
		h = ah
		off = Vector2i((w - caja.size.x) / 2, (h - caja.size.y) / 2) - caja.position
	g = PackedByteArray()
	g.resize(w * h)
	g.fill(MURO)
	for i in range(n):
		var rect: Rect2i = res["pos"][i]
		rect.position += off
		var sid: int = _nueva_sala(rect)
		salas[sid]["nodo"] = String(nodos[i]["id"])
		if String(nodos[i]["titulo"]) != "":
			salas[sid]["titulo_nodo"] = String(nodos[i]["titulo"])
	for rp in res["pasillos"]:
		var rect2: Rect2i = rp
		rect2.position += off
		var sid2: int = _nueva_sala(rect2)
		salas[sid2]["pasillo"] = true
	salas[ini]["eje"] = true
	for s in salas:
		var rs: Rect2i = s["rect"]
		for yy in range(rs.position.y, rs.end.y):
			for xx in range(rs.position.x, rs.end.x):
				g[yy * w + xx] = SUELO
	for d in res["puertas"]:
		var c: Vector2i = (d["c"] as Vector2i) + off
		puertas.append({"c": c, "salas": [int(d["a"]), int(d["b"])], "tipo": "paso", "u": int(d["u"])})
		g[c.y * w + c.x] = SUELO
	# El cierre de cada unión va en la puerta que toca el nodo que se alcanza más tarde.
	for u in uniones:
		var tarde: int = _rec_tarde(u)
		for pu in puertas:
			if int(pu["u"]) == int(u["k"]) and (pu["salas"] as Array).has(tarde):
				pu["uc"] = true
				break


## Si la receta no vale o no cabe: un plano de «pagina» para que la herramienta tenga algo que enseñar. Los errores ya están en `errores` (no se exporta).
func _recorrido_de_reserva() -> void:
	salas = []
	puertas = []
	_gen_pagina()


## Con receta (dentro de `_colocar_catalogo`, antes que nada): los papeles de cada sala y sus plantillas. Los lugares primero (reservan su sitio), después
## los puzles con plantilla fija y por último los de filtro; los campamentos y los jefes, por el mismo camino que los puestos a mano.
func _poner_receta(nv: String) -> void:
	var nodos: Array = _rec["nodos"]
	var usadas: Dictionary = {}
	for nd in nodos:
		if ["lugar", "puzle"].has(String(nd["tipo"])) and String(nd["plantilla"]) != "":
			usadas[String(nd["plantilla"])] = true
	for nd in nodos:
		var s: Dictionary = _sala_por_id(int(nd["i"]))
		if s.is_empty():
			errores.append("La sala del nodo «%s» (sala %d) ha desaparecido del plano (¿un retoque la ha tapado?)." % [String(nd["id"]), int(nd["i"])])
			continue
		match String(nd["tipo"]):
			"tesoro":
				s["rol"] = "tesoro"
			"salida":
				s["rol"] = "salida"
			"combate":
				s["rol"] = "combate"
				s["rec_cerrar"] = true
	for u in _rec["uniones"]:
		match String(u["cierre"]):
			"llave":
				var sl: Dictionary = _sala_por_id(int(u["i_abre"]))
				if not sl.is_empty() and String(sl["rol"]) == "":
					sl["rol"] = "llave"                  # que ningún puzle automático se quede con la sala del cofre de la llave
			"cerrojo":
				var sc: Dictionary = _sala_por_id(int(u["i_abre"]) if int(u["i_abre"]) >= 0 else _rec_tarde(u))
				if not sc.is_empty():
					sc["rec_cerrar"] = true
					if String(sc["rol"]) == "":
						sc["rol"] = "combate"
	for pase in range(3):
		for nd in nodos:
			var tipo: String = String(nd["tipo"])
			var pl: String = String(nd["plantilla"])
			if not ((pase == 0 and tipo == "lugar") or (pase == 1 and tipo == "puzle" and pl != "") or (pase == 2 and tipo == "puzle" and pl == "")):
				continue
			var s2: Dictionary = _sala_por_id(int(nd["i"]))
			if s2.is_empty():
				continue
			if pl != "":
				var motivo: String = _poner_puzle(s2, pl, nv)
				if motivo != "":
					errores.append("El nodo «%s» (sala %d): la plantilla «%s» no se ha podido poner: %s" % [String(nd["id"]), int(nd["i"]), pl, motivo])
				else:
					s2["act_id"] = _ultimo_act
				continue
			var puesto: String = ""
			var cat_f: Dictionary = Catalogo.todos()
			var r2: Rect2i = s2["rect"]
			for cid in _rec_candidatas_filtro(nd, usadas):
				# Solo las que caben DENTRO de la sala: con un plano congelado y otra tirada, otra plantilla no puede excavar la roca y mover el borde de la sala.
				if int(cat_f[cid]["ancho"]) > r2.size.x or int(cat_f[cid]["alto"]) > r2.size.y:
					continue
				if not _entrada_vale(s2, cat_f[cid]):
					continue                                 # 3/12 (fase 3): su `; entrada` tiene que dar a una puerta de la sala
				if _poner_puzle(s2, String(cid), nv) == "":
					puesto = String(cid)
					break
			if puesto == "":
				errores.append("El nodo «%s» (sala %d): ninguna plantilla que cumpla su filtro cabe en la sala." % [String(nd["id"]), int(nd["i"])])
			else:
				usadas[puesto] = true
				s2["act_id"] = _ultimo_act
	for nd in nodos:
		var s3: Dictionary = _sala_por_id(int(nd["i"]))
		if s3.is_empty():
			continue
		if String(nd["tipo"]) == "campamento":
			s3["rol"] = "puzle"
			s3["camp_mano"] = true
			puzles_puestos[int(nd["i"])] = CAMPAMENTO
		elif String(nd["tipo"]) == "jefe":
			var cid2: String = String(nd["plantilla"])
			if cid2 == "":
				cid2 = "jefe_elemental" if (String(p["estilo"]) in ["bosque", "ruinas"]) else "jefe_golem"
			s3["rol"] = "puzle"
			s3["jefe_mano"] = cid2
			puzles_puestos[int(nd["i"])] = cid2


## Con receta (paso 4c de `_poblar`): las barreras y los precipicios de las uniones, en su puerta. Una barrera es una puerta que abre el activador de la
## plantilla del nodo `abre`; un precipicio, vacío que se cruza con el puente de tierra.
func _barreras_receta() -> void:
	var n_b: int = 0
	for u in _rec["uniones"]:
		var cierre: String = String(u["cierre"])
		if cierre != "barrera" and cierre != "precipicio":
			continue
		var pu: Dictionary = _puerta_de_union(int(u["k"]))
		if pu.is_empty():
			errores.append("La unión «%s»–«%s» no tiene puerta en el plano: no se puede cerrar." % [String(u["de"]), String(u["a"])])
			continue
		var c0: Vector2i = pu["c"]
		n_b += 1
		if _ocupada.has(c0):
			errores.append("La puerta de la unión «%s»–«%s» (%d, %d) ya tiene algo encima: no se puede cerrar con %s." % [String(u["de"]), String(u["a"]), c0.x, c0.y, cierre])
			continue
		if cierre == "precipicio":
			if _barrera_precipicio([c0], n_b):
				pu["tipo"] = "barrera"
			else:
				errores.append("No cabe el precipicio de la unión «%s»–«%s»: hace falta suelo libre a los dos lados de la puerta y lejos del inicio." % [String(u["de"]), String(u["a"])])
			continue
		var s_act: Dictionary = _sala_por_id(int(u["i_abre"]))
		var aid: String = String(s_act.get("act_id", ""))
		if aid == "" or not _activadores.has(aid):
			errores.append("La barrera de la unión «%s»–«%s» no tiene activador: el nodo «%s» no lleva una plantilla puesta que acabe en activador." % [String(u["de"]), String(u["a"]), String(u["abre"])])
			continue
		var bid: String = "puerta_%d" % n_b
		lineas.append("; pieza %s puerta %d %d" % [bid, c0.x, c0.y])
		_ocupar(c0)
		_objeto(c0, "puerta", bid)
		_barreras.append({"id": bid, "tipo": "puerta", "celdas": [c0], "pos": c0, "act": aid})
		pu["tipo"] = "barrera"


## Con receta (paso 4b de `_poblar`): una salida en la sala de cada nodo `salida`, con su entrada al lado (por ahí se llega viniendo de ese nivel).
func _salidas_receta(k0: int) -> void:
	var k: int = k0
	for nd in _rec["nodos"]:
		if String(nd["tipo"]) != "salida":
			continue
		var s: Dictionary = _sala_por_id(int(nd["i"]))
		if s.is_empty():
			continue
		k += 1
		var llegada: Vector2i = _centro_libre(s)
		if llegada.x < 0:
			errores.append("No cabe la salida del nodo «%s»: su sala no tiene suelo libre." % String(nd["id"]))
			continue
		_ocupar(llegada)
		if not _poner_salida(s, String(nd["a"]), k, llegada):
			_ocupada.erase(llegada)
			errores.append("No cabe la salida del nodo «%s» en su sala (demasiado pequeña)." % String(nd["id"]))
			continue
		s["rol"] = "salida"
		var junto: Vector2i = _llegada_junto_a(objetos.back()["c"], llegada, s, "")
		if junto != llegada:
			_ocupada.erase(llegada)
			llegada = junto
			_ocupar(llegada)
		var id_llegada: String = String(nd["llegada"]) if String(nd["llegada"]) != "" else "entrada_%d" % k
		_objeto(llegada, "entrada", id_llegada)
		lineas.append("; pieza %s entrada %d %d" % [id_llegada, llegada.x, llegada.y])


## PARA LA INTERFAZ (vista de dependencias). Después de `generar`: {valida, errores (los de la receta), nodos: [{id, tipo, sala, papel, plantilla, titulo,
## rect}], uniones: [{de, a, cierre, abre (id del nodo que la abre, "" si no hace falta), abre_auto (lo eligió el generador), comprobacion (el grafo está
## bien: nada detrás de su propia puerta), puesta (el mapa la lleva de verdad: puerta y cierre), ok (las dos), motivo, puertas: [casillas]}], orden}.
## Sin receta: {valida: false, …} con listas vacías. Para comprobar una receta SIN generar, `analizar_receta(receta)`.
func dependencias() -> Dictionary:
	var res: Dictionary = {"valida": bool(_rec.get("valida", false)), "errores": _rec.get("errores", PackedStringArray()), "nodos": [], "uniones": [], "orden": orden_recorrido()}
	if _rec.is_empty():
		return res
	var activa: bool = _receta_activa()
	for nd in _rec["nodos"]:
		var i: int = int(nd["i"])
		var s: Dictionary = _sala_por_id(i) if activa else {}
		res["nodos"].append({"id": String(nd["id"]), "tipo": String(nd["tipo"]), "sala": i, "papel": String(s.get("rol", "")),
			"plantilla": String(puzles_puestos.get(i, nd["plantilla"])) if activa else String(nd["plantilla"]), "titulo": String(nd["titulo"]),
			"rect": s.get("rect", Rect2i())})
	for u in _rec["uniones"]:
		var k: int = int(u["k"])
		var celdas: Array = []
		var tipos: Array = []
		for pu in puertas:
			if int(pu.get("u", -1)) == k:
				celdas.append(pu["c"])
				tipos.append(String(pu["tipo"]))
		var cierre: String = String(u["cierre"])
		var puesta: bool = activa and not celdas.is_empty()
		match cierre:
			"llave":
				puesta = puesta and tipos.has("llave")
			"barrera", "precipicio":
				puesta = puesta and tipos.has("barrera")
			"cerrojo":
				puesta = puesta and tipos.has("cerrojo")
		res["uniones"].append({"de": String(u["de"]), "a": String(u["a"]), "cierre": cierre, "abre": String(u["abre"]) if cierre in ["llave", "barrera", "cerrojo"] else "",
			"abre_auto": bool(u["abre_auto"]), "comprobacion": bool(u["ok"]), "puesta": puesta, "ok": bool(u["ok"]) and puesta, "motivo": String(u["motivo"]), "puertas": celdas})
	return res


## PARA LA INTERFAZ: los ids de los nodos en el orden en que la jugadora puede alcanzarlos (abriendo cada cierre al llegar a lo que lo abre). [] sin receta.
func orden_recorrido() -> Array:
	var res: Array = []
	for i in _rec.get("orden", []):
		res.append(String(_rec["nodos"][int(i)]["id"]))
	return res


## Una línea `;` de un LUGAR llevada al mapa (ver `Catalogo.resolver_lugar`): sus casillas, del mapa de origen a donde ha caído el lugar (`sitio - origen`); los ids
## de pieza y de regla con el prefijo de la instancia (también dentro de los valores: `cuando=`, `hace=`…); las flags del nivel de origen, al nivel nuevo; y un
## `; techo` recortado al marco del lugar (en el mapa de origen solía pasarse del borde y aquí taparía las salas vecinas).
func _linea_de_lugar(l: String, e: Dictionary, sitio: Vector2i, inst: String, nv: String) -> String:
	var d: Vector2i = sitio - (e["origen"] as Vector2i)
	var marco: Rect2i = e["marco"]
	marco.position += d
	var t: PackedStringArray = l.substr(1).strip_edges().replace("$NIVEL", nv).replace("$ID", inst).split(" ", false)
	var pares: RegEx = RegEx.create_from_string("(-?\\d+),(-?\\d+)")
	var mover_pares: Callable = func(valor: String) -> String:
		var res: String = ""
		var desde: int = 0
		for m in pares.search_all(valor):
			res += valor.substr(desde, m.get_start() - desde) + "%d,%d" % [m.get_string(1).to_int() + d.x, m.get_string(2).to_int() + d.y]
			desde = m.get_end()
		return res + valor.substr(desde)
	match t[0]:
		"pieza", "puzle":
			if t[0] == "pieza":
				t = _rec_mover(t, 3, 4, d)
			var locales: Array = []
			for otra in e["lineas"]:
				var po: PackedStringArray = String(otra).substr(1).strip_edges().split(" ", false)
				if po.size() >= 2 and (po[0] == "pieza" or po[0] == "puzle"):
					locales.append(po[1])
			var fuente: String = String(e.get("fuente", ""))
			var er_fuente: RegEx = RegEx.create_from_string("(?<![A-Za-z0-9_])" + fuente + "\\.") if fuente != "" else null
			for i in range(5 if t[0] == "pieza" else 2, t.size()):
				var kv: PackedStringArray = t[i].split("=", true, 1)
				if kv.size() != 2:
					continue
				var valor: String = kv[1]
				if ["celdas", "de", "sala", "en", "camino", "canal", "bloque", "rieles", "ruta", "enlaces", "figuras", "molde"].has(kv[0]) or valor.contains("casilla("):
					valor = mover_pares.call(valor)
				for id in locales:
					var er: RegEx = RegEx.create_from_string("(?<![A-Za-z0-9_.])" + String(id) + "(?![A-Za-z0-9_])")
					valor = er.sub(valor, inst + "_" + String(id), true)
				if er_fuente != null:
					valor = er_fuente.sub(valor, "%s.%s." % [nv, inst], true)
				t[i] = kv[0] + "=" + valor
			t[1] = inst + "_" + t[1]
		"zona", "camara":
			if t.size() > 1:
				t[1] = mover_pares.call(t[1])
		"techo", "muros_ruina":      # 12/12: `; muros_ruina x0 y0 x1 y1` (los `#` de ese rectángulo, con muros rectos de ruina) se traslada como el techo
			if t.size() >= 5:
				var x0: int = clampi(t[1].to_int() + d.x, marco.position.x, marco.end.x - 1)
				var y0: int = clampi(t[2].to_int() + d.y, marco.position.y, marco.end.y - 1)
				var x1: int = clampi(t[3].to_int() + d.x, marco.position.x, marco.end.x - 1)
				var y1: int = clampi(t[4].to_int() + d.y, marco.position.y, marco.end.y - 1)
				t[1] = str(x0)
				t[2] = str(y0)
				t[3] = str(x1)
				t[4] = str(y1)
		"boquete":
			if t.size() >= 3:
				t[1] = str(snappedf(t[1].to_float() + d.x, 0.001))
				t[2] = str(snappedf(t[2].to_float() + d.y, 0.001))
		"ss", "atrezo", "decorado":
			t = _rec_mover(t, 2, 3, d)
		"muestrario_ss":
			t = _rec_mover(_rec_mover(t, 1, 2, d), 3, 4, d)
		"giro", "nombre":
			t = _rec_mover(t, 1, 2, d)
		"marcador":
			t = _rec_mover(t, 3, 4, d)
	return "; " + " ".join(t)


## Las palabras `ix` e `iy` de la línea (una casilla x y), desplazadas `d` (si son números enteros).
static func _rec_mover(t: PackedStringArray, ix: int, iy: int, d: Vector2i) -> PackedStringArray:
	if t.size() > iy and t[ix].is_valid_int() and t[iy].is_valid_int():
		t[ix] = str(t[ix].to_int() + d.x)
		t[iy] = str(t[iy].to_int() + d.y)
	return t


# =====================================================================================================================
#  Fase 3 (3/12, docs/ANALISIS_GENERADOR_2026-12-02.md): PLANTILLAS QUE RINDEN MÁS. Espejo este-oeste, `; entrada` fuera de «recorrido», `; peso` y
#  `; dificultad` en el reparto, alternativas con detalle y una plantilla sola como mapa. Todo con `v` >= 2 (los mapas de v1 no cambian); las claves de
#  parámetros, junto a `generar`; las directivas y la tabla de reflejo, en catalogo_puzles.gd. Prueba: herramientas/prueba_generador_plantillas.gd.
#
#  CUÁNDO SE REFLEJA UNA PLANTILLA (`_espejo_para`), con v2, al estamparla en una sala (a mano, por el reparto, por la receta o como activador de barrera):
#    1. `espejos[sala]` (true/false) manda, salvo que la plantilla no se pueda reflejar (`; espejo no`, o `auto` con algo «no se sabe»): entonces no, con aviso.
#    2. Si la plantilla no se puede reflejar: no.
#    3. Si declara `; entrada` y solo una de las dos orientaciones tiene una puerta de la sala por uno de sus lados de entrada: esa.
#    4. Si no, el 50 %, estable: hash(semilla de puzles de la sala, «espejo», id de la plantilla). Otra tirada de la sala puede cambiarlo; una sala fijada, no.
#  Al reflejar (en la plantilla, antes de trasladarla): cada fila del plano al revés; en cada línea, la x de la pieza y cada clave según la tabla
#  (`Catalogo.reflejar_linea`), después de sustituir los comodines; `; cofre_salida`, `; entrada` y `; bocas` (e ↔ o) donde se usan. Los ids no cambian.
# =====================================================================================================================

const RUTA_GENERADOR: String = "res://herramientas/generador_mapas/generador_mazmorra.gd"


## El espejo pedido a mano para la sala `id` (`espejos`), o null si no lo hay. Las claves pueden venir en texto (JSON) o en número.
func _espejo_forzado(id: int) -> Variant:
	var f: Variant = p.get("espejos", {})
	if not f is Dictionary:
		return null
	if (f as Dictionary).has(str(id)):
		return bool(f[str(id)])
	if (f as Dictionary).has(id):
		return bool(f[id])
	return null


## Los lados (n, e, s, o) por los que se entra a la sala `s`: los de sus puertas (dónde cae la casilla de la puerta respecto al rectángulo de la sala). Sin
## puertas (cueva, bosque): los lados con alguna casilla pisable justo fuera del rectángulo (sin contar las esquinas).
func lados_de_sala(s: Dictionary) -> Array:
	var r: Rect2i = s["rect"]
	var res: Array = []
	var pus: Array = _puertas_de(int(s["id"]))
	if not pus.is_empty():
		for pu in pus:
			var l: String = _lado_de_casilla(r, pu["c"])
			if l != "" and not res.has(l):
				res.append(l)
		return res
	for k in range(4):
		var largo: int = r.size.x if k % 2 == 0 else r.size.y
		for o in range(largo):
			var c: Vector2i = _rec_celda_puerta(r, k, o)
			if _dentro(c) and _tipo(c) != MURO:
				res.append(LADOS[k])
				break
	return res


static func _lado_de_casilla(r: Rect2i, c: Vector2i) -> String:
	if c.y < r.position.y:
		return "n"
	if c.y >= r.end.y:
		return "s"
	if c.x < r.position.x:
		return "o"
	if c.x >= r.end.x:
		return "e"
	# Dentro del rectángulo (una puerta en el borde de la sala): el borde más cercano.
	var d: Dictionary = {"n": c.y - r.position.y, "s": r.end.y - 1 - c.y, "o": c.x - r.position.x, "e": r.end.x - 1 - c.x}
	var mejor: String = "s"
	for l in ["s", "n", "e", "o"]:
		if int(d[l]) < int(d[mejor]):
			mejor = l
	return mejor


static func _se_cruzan(a: Array, b: Array) -> bool:
	for x in a:
		if b.has(x):
			return true
	return false


## Con `; entrada`: 0 si solo la orientación normal tiene puerta por un lado de entrada, 1 si solo la reflejada, -1 si las dos o ninguna (o sin `; entrada`).
func _orientacion_por_entrada(s: Dictionary, e: Dictionary) -> int:
	var ent: Array = e.get("entrada", [])
	if ent.is_empty():
		return -1
	var lados: Array = lados_de_sala(s)
	var normal: bool = _se_cruzan(ent, lados)
	var refl: bool = Catalogo.se_puede_reflejar(e) and _se_cruzan(Catalogo.lados_reflejados(ent), lados)
	if normal and not refl:
		return 0
	if refl and not normal:
		return 1
	return -1


## ¿Puede ir SOLA la plantilla `e` en la sala `s`? Con v2, una plantilla que declara `; entrada` necesita una puerta de la sala por uno de esos lados (o, si se
## puede reflejar y no se ha prohibido en `espejos`, por uno de los reflejados). Sin la directiva, o con v1, siempre.
func _entrada_vale(s: Dictionary, e: Dictionary) -> bool:
	var ent: Array = e.get("entrada", [])
	if ent.is_empty() or not _v2() or Catalogo.es_lugar(e):
		return true
	var lados: Array = lados_de_sala(s)
	var forz: Variant = _espejo_forzado(int(s["id"]))
	var solo_refl: bool = forz is bool and bool(forz)
	var nunca_refl: bool = forz is bool and not bool(forz)
	if not solo_refl and _se_cruzan(ent, lados):
		return true
	return not nunca_refl and Catalogo.se_puede_reflejar(e) and _se_cruzan(Catalogo.lados_reflejados(ent), lados)


## ¿Va reflejada la plantilla `e` en la sala `s`? (Ver el orden de las reglas en la cabecera de esta sección.) Con v1, nunca.
func _espejo_para(s: Dictionary, e: Dictionary) -> bool:
	if not _v2() or Catalogo.es_lugar(e):
		return false
	var id: int = int(s["id"])
	var puede: bool = Catalogo.se_puede_reflejar(e)
	var forz: Variant = _espejo_forzado(id)
	if forz is bool:
		if bool(forz) and not puede:
			var motivos: Array = e.get("espejo_motivos", [])
			avisos.append("La plantilla «%s» de la sala %d no se refleja aunque se pide: %s." % [String(e["id"]), id, "lleva `; espejo no`" if String(e.get("espejo", "auto")) == "no" else "; ".join(PackedStringArray(motivos))])
			return false
		return bool(forz)
	if not puede:
		return false
	var o: int = _orientacion_por_entrada(s, e)
	if o >= 0:
		return o == 1
	return _h("%d|espejo|%s" % [_semilla_sala("puzles", id), String(e["id"])]) % 2 == 1


## PARA LA INTERFAZ: ¿iría reflejada la plantilla `cid` en la sala `id_sala`? (La misma decisión que al estamparla; llamar después de `generar`.)
func espejo_de(id_sala: int, cid: String) -> bool:
	var s: Dictionary = _sala_por_id(id_sala)
	var e: Dictionary = Catalogo.todos().get(cid, {})
	return false if s.is_empty() or e.is_empty() else _espejo_para(s, e)


## La dificultad pedida (`dificultad` de los parámetros o del filtro de un nodo): un número, [n], [min, max] o un texto con un entero → Vector2i(min, max);
## Vector2i(-1, -1) si no se pide ninguna o no se entiende.
static func rango_dificultad(f: Variant) -> Vector2i:
	if f is int or f is float:
		return Vector2i(int(f), int(f))
	if f is String and (f as String).strip_edges().is_valid_int():
		return Vector2i((f as String).to_int(), (f as String).to_int())
	if f is Array:
		var a: Array = f
		if a.size() == 1 and (a[0] is int or a[0] is float):
			return Vector2i(int(a[0]), int(a[0]))
		if a.size() == 2 and (a[0] is int or a[0] is float) and (a[1] is int or a[1] is float):
			return Vector2i(mini(int(a[0]), int(a[1])), maxi(int(a[0]), int(a[1])))
	return Vector2i(-1, -1)


## ¿Pasa la plantilla `e` un filtro de dificultad? Sin filtro, sí (con `solo_con`, solo si declara dificultad). Una plantilla sin `; dificultad` pasa cualquier
## filtro salvo que se pida `solo_con`.
static func pasa_dificultad(e: Dictionary, filtro: Variant, solo_con: bool = false) -> bool:
	var d: int = int(e.get("dificultad", 0))
	if d <= 0:
		return not solo_con
	var r: Vector2i = rango_dificultad(filtro)
	return r.x < 0 or (d >= r.x and d <= r.y)


## ALTERNATIVAS CON DETALLE (3/12) para la sala `id_sala`: todas las plantillas que se pueden poner en ella (caben de verdad, probadas en una copia del
## generador como `alternativas_para`) y pasan los filtros del reparto automático (runas o kit, bioma, solo aceptados, dificultad, `; entrada`), ordenadas por la
## puntuación estable de v2 (la primera es la que la sala prefiere). Cada una: {id, titulo, validacion, tipo, dificultad (0 = sin), tam: [ancho, alto],
## espejo (si iría reflejada en esta sala), necesita (las maneras de resolverla: [[runa, …], …]), necesita_dicho (texto), usada_en (sala que ya la lleva, o -1)}.
## Las que usa OTRA sala se marcan con `usada_en`, no se quitan. Sala con papel propio (inicio, salida…), sala que no existe o antes de `generar`: [].
func alternativas_detalle(id_sala: int) -> Array:
	if _foto_catalogo.is_empty():
		return []
	var cat: Dictionary = Catalogo.todos()
	var ids: Array = cat.keys().filter(func(cid) -> bool: return _vale_plantilla(cat[cid]))
	var orden: Array = _plantillas_por_puntuacion(ids, _semilla_sala("puzles", id_sala))
	var otro: RefCounted = get_script().new()
	otro._poner_cruda(_foto_catalogo)
	otro._poner_a_mano(otro._vivas(), otro._nv, id_sala)
	var s: Dictionary = otro._sala_por_id(id_sala)
	if s.is_empty() or (String(s["rol"]) != "" and String(s["rol"]) != "grande"):
		return []
	var base: Dictionary = otro._foto_cruda(["rng", "_foto_plano", "_plano_dado", "_foto_catalogo"])
	var usada: Dictionary = {}
	for sid in puzles_puestos:
		if int(sid) != id_sala and not usada.has(String(puzles_puestos[sid])):
			usada[String(puzles_puestos[sid])] = int(sid)
	var res: Array = []
	for cid in orden:
		var e: Dictionary = cat[cid]
		var s2: Dictionary = otro._sala_por_id(id_sala)
		if not otro._entrada_vale(s2, e):
			continue
		var espejo: bool = otro._espejo_para(s2, e)
		if otro._poner_puzle(s2, String(cid), otro._nv) != "":
			continue
		otro._poner_cruda(base)
		res.append({"id": String(cid), "titulo": String(e["titulo"]), "validacion": String(e["validacion"]), "tipo": String(e["tipo"]),
			"dificultad": int(e.get("dificultad", 0)), "tam": [int(e["ancho"]), int(e["alto"])], "espejo": espejo, "necesita": (e["necesita"] as Array).duplicate(true),
			"necesita_dicho": Catalogo.necesita_dicho(e), "usada_en": int(usada.get(String(cid), -1))})
	return res


# --- Una plantilla sola como mapa ------------------------------------------------------------------------------------

## LO COMÚN con herramientas/generar_playtest_puzles.gd (3/12: sacado de allí sin cambiar nada, para que `mapa_de_plantilla` monte su mapa igual que los
## niveles de playtest): los parámetros de un mapa «página» sin enemigos, jarrones, braseros ni barreras para probar `n_puzles` plantillas, con `extra` encima.
## Con `"tamano": "auto"` en `extra`, ancho × alto salen de los planos de `plantillas` (`tamano_para`).
static func parametros_prueba(nombre: String, kit: String, n_puzles: int, extra: Dictionary = {}, plantillas: Array = []) -> Dictionary:
	var par: Dictionary = {"algoritmo": "pagina", "semilla": 1, "nombre": nombre, "kit": kit, "estilo": "cueva", "luz": "cueva", "paredes": "kit",
		"ancho": 56, "alto": 46, "n_salas": n_puzles + 3, "lado_min": 7, "lado_max": 11, "simetria": false, "pasillos": 20, "bucles": 10,
		"enemigos": 0.0, "arqueros": 0, "jarrones": 0.0, "braseros": 0.0, "charcas": 0, "tesoro": false, "llave": false, "salas_cerradas": 0,
		"puzles": 0, "barreras": 0, "campamentos": 0, "sala_jefe": "no", "rotulo": true}
	par.merge(extra, true)
	# 28/11: "tamano": "auto" = ancho × alto salen de las salas pedidas y los planos de sus puzles (`tamano_para`), sin afinarlos a mano.
	if String(par.get("tamano", "")) == "auto":
		var planos: Array = []
		for cid in plantillas:
			var e: Dictionary = Catalogo.todos().get(cid, {})
			if not e.is_empty():
				planos.append(Vector2i(int(e["ancho"]), int(e["alto"])))
		var t: Vector2i = tamano_para(int(par["n_salas"]), planos, int(par["lado_min"]))
		par["ancho"] = t.x
		par["alto"] = t.y
	return par


## LO COMÚN con generar_playtest_puzles.gd: pone las plantillas de `lista` en salas libres, una por sala y en orden de cercanía al inicio (a mano, `puzles_mano`), y
## a cada una de tipo «salida» le enlaza un cofre común en su sala (no tiene premio propio). Devuelve [sala → plantilla, mapa final] o [] si no caben todas.
static func colocar_en_orden(par: Dictionary, lista: Array) -> Array:
	var Gen: GDScript = load(RUTA_GENERADOR)
	var base: Dictionary = Gen.new().generar(par)
	if not (base["errores"] as Array).is_empty():
		return []
	var libres: Array = (base["salas"] as Array).filter(func(s: Dictionary) -> bool: return String(s["rol"]) == "")
	libres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["dist"]) < int(b["dist"]))
	var asign: Dictionary = {}
	for cid in lista:
		var puesto: bool = false
		for s in libres:
			var sid: int = int(s["id"])
			if asign.has(sid):
				continue
			var prueba: Dictionary = asign.duplicate()
			prueba[sid] = cid
			var m: Dictionary = Gen.new().generar(par, {}, {}, prueba)
			var todos: bool = true
			for k in prueba:
				todos = todos and String((m["puzles"] as Dictionary).get(k, "")) == String(prueba[k])
			if todos:
				asign = prueba
				puesto = true
				break
		if not puesto:
			return []
	# Un cofre común enlazado a cada puzle de tipo «salida» (no tiene premio propio).
	var anadidos: Array = []
	var apariciones: Array = []
	var m0: Dictionary = Gen.new().generar(par, {}, {}, asign)
	var salas_m: Dictionary = {}
	for s in m0["salas"]:
		salas_m[int(s["id"])] = s
	for sid in asign:
		if String(Catalogo.todos()[asign[sid]]["tipo"]) == "salida":
			var r: Rect2i = salas_m[sid]["rect"]
			apariciones.append({"cofre": "a%d" % anadidos.size(), "enemigos": ["pz%d" % int(sid)]})
			var dentro: Vector2i = cofre_de_plantilla(m0, salas_m[sid], String(asign[sid]))
			if dentro.x >= 0:
				anadidos.append({"que": "cofre", "tipo": "comun", "premio": "", "c": dentro, "forzar": true})
			else:
				anadidos.append({"que": "cofre", "tipo": "comun", "premio": "", "c": junto_al_activador(m0, salas_m[sid], String(asign[sid]), r)})
	var m2: Dictionary = Gen.new().generar(par, {}, {}, asign, {}, anadidos, apariciones)
	for k in asign:
		if String((m2["puzles"] as Dictionary).get(k, "")) != String(asign[k]):
			return []
	if (m2["anadidos"] as Array).size() != anadidos.size() or (m2["apariciones"] as Array).size() != apariciones.size() or not (m2["errores"] as Array).is_empty():
		return []
	return [asign, m2]


## Dónde se pide el cofre común de un puzle «salida»: en la casilla de la pieza que da la señal (el receptor, el tótem…); el generador lo deja en el suelo libre
## más cercano que no corte el paso. Sin pieza conocida, la esquina de abajo a la izquierda de la sala. (De generar_playtest_puzles.gd, 24/11.)
static func junto_al_activador(m: Dictionary, sala: Dictionary, cid: String, r: Rect2i) -> Vector2i:
	var res: String = String(Catalogo.todos().get(cid, {}).get("resuelto", ""))
	if sala.has("inst") and res.contains("."):
		var pieza: String = String(sala["inst"]) + "_" + res.split(".")[0]
		for o in m["objetos"]:
			if String(o.get("id", "")) == pieza:
				return o["c"]
	return Vector2i(r.position.x + 1, r.end.y - 2)


## La casilla `; cofre_salida x y` de la plantilla, ya en el mapa. Con v2 la sala sabe dónde cayó la plantilla y si va reflejada (`zona_cat`, `espejo`): se
## refleja la x. Con v1, como siempre: el origen de la plantilla sale de la pieza que da la señal (su casilla en el mapa menos la suya en la plantilla).
## (-1, -1) si la plantilla no la tiene o no se encuentra la pieza.
static func cofre_de_plantilla(m: Dictionary, sala: Dictionary, cid: String) -> Vector2i:
	var e: Dictionary = Catalogo.todos().get(cid, {})
	var hueco: Vector2i = e.get("cofre_salida", Vector2i(-1, -1))
	if hueco.x < 0:
		return Vector2i(-1, -1)
	if sala.get("zona_cat") is Rect2i:
		var z: Rect2i = sala["zona_cat"]
		return z.position + (Vector2i(z.size.x - 1 - hueco.x, hueco.y) if bool(sala.get("espejo", false)) else hueco)
	var res: String = String(e.get("resuelto", ""))
	if not sala.has("inst") or not res.contains("."):
		return Vector2i(-1, -1)
	var local_id: String = res.split(".")[0]
	var local: Vector2i = Vector2i(-1, -1)
	for l in e["lineas"]:
		var pl: PackedStringArray = String(l).split(" ", false)
		if pl.size() >= 5 and pl[1] == "pieza" and pl[2] == local_id:
			local = Vector2i(pl[4].to_int(), pl[5].to_int()) if pl.size() >= 6 else Vector2i(-1, -1)
	var pieza: String = String(sala["inst"]) + "_" + local_id
	for l in m["lineas"]:
		var q: PackedStringArray = String(l).split(" ", false)
		if q.size() >= 6 and q[1] == "pieza" and q[2] == pieza and local.x >= 0:
			return Vector2i(q[4].to_int(), q[5].to_int()) - local + hueco
	return Vector2i(-1, -1)


# --- Independencia del contenido con v2 (3/12, fallos que encontró la interfaz de la fase 1; prueba: prueba_generador_fases.gd, sección E) ----------------

## ¿Toca la casilla `c` una sala FIJADA (su rectángulo o su anillo de puertas)? Con v2 una barrera no se pone ahí: una tirada de barreras no puede cambiar nada
## dentro de una sala fijada (ni tapiar sus puertas ni ahondar un precipicio en ella). Con v1, nunca.
func _toca_fija(c: Vector2i) -> bool:
	if not _v2() or _barrera_de_fija:                # 3/12: la barrera congelada de una sala fijada sí va en ella (es suya: ver `_barreras_de_fijas`)
		return false
	for s in _vivas():
		if _fija(int(s["id"])) != null and (s["rect"] as Rect2i).grow(1).has_point(c):
			return true
	return false


## LA DUEÑA DE UNA PUERTA para los cerrojos (v2): la única sala que puede poner su cerrojo en ella. Una puerta de una sola sala, de esa. Compartida: primero la
## sala que la receta pide cerrar (`rec_cerrar`), después la fijada, y entre las que queden, un DADO PROPIO DE LA PUERTA (hash de la semilla de los cerrojos y su
## casilla), no el de una de las salas: así otra tirada de una sala no decide los cerrojos de su vecina. Una sala solo se cierra si es la dueña de todas sus
## puertas de paso (antes: si la vecina no había puesto ya su cerrojo en una, que dependía del dado de la vecina).
func _duena_puerta(pu: Dictionary) -> int:
	var ss: Array = []
	for x in pu["salas"]:
		if not _sala_por_id(int(x)).is_empty() and not ss.has(int(x)):
			ss.append(int(x))
	ss.sort()
	if ss.size() <= 1:
		return int(ss[0]) if ss.size() == 1 else -1
	var cand: Array = ss.filter(func(i: int) -> bool: return bool(_sala_por_id(i).get("rec_cerrar", false)))
	if cand.is_empty():
		cand = ss.filter(func(i: int) -> bool: return _fija(i) != null)
	if cand.is_empty():
		cand = ss
	if cand.size() == 1:
		return int(cand[0])
	var c: Vector2i = pu["c"]
	# Entre salas FIJADAS, el dado sale de sus semillas congeladas (no de la tirada global de la etapa): ninguna tirada cambia a quién es la puerta.
	var base: String = str(_semilla_paso("cerrojos"))
	if cand.all(func(i: int) -> bool: return _fija(i) != null):
		var ss2: PackedStringArray = PackedStringArray()
		for i in cand:
			ss2.append(str(_semilla_sala("cerrojos", int(i))))
		base = "|".join(ss2)
	return int(cand[_h("%s|puerta|%d,%d" % [base, c.x, c.y]) % cand.size()])


## Las casillas de agua que han puesto las charcas (v2: las de su plan, que solo depende de su dado; un goblin que haya quedado dentro se queda en su casilla de
## suelo). Para la prueba de independencia.
func _agua_charcas() -> Array:
	var res: Array = _charcas_hechas.duplicate()
	res.sort()
	return res


## `inicio_en` ([x, y], opcional): la S en esa casilla si es suelo libre, aunque esté fuera de la sala del inicio, SIN cambiar nada más (se hace al final, con
## todo ya puesto según el inicio de siempre). Sirve para «jugar desde esta sala». Si la casilla no vale, la S se queda y se avisa.
func _mover_inicio() -> void:
	var q: Variant = p.get("inicio_en", [])
	if not q is Array or (q as Array).size() < 2:
		return
	var c: Vector2i = Vector2i(int(q[0]), int(q[1]))
	if c == inicio:
		return
	var letra: String = String(letras.get(c, ""))
	if not _dentro(c) or _tipo(c) != SUELO or _ocupada.has(c) or _bloqueos.has(c) or precipicio.has(c) or (letra != "" and not ",gvbR.".contains(letra)):
		avisos.append("`inicio_en` (%d, %d) no es una casilla de suelo libre: la S se queda en (%d, %d)." % [c.x, c.y, inicio.x, inicio.y])
		return
	letras.erase(inicio)
	_ocupada.erase(inicio)
	letras[c] = "S"
	_ocupar(c)
	for o in objetos:
		if String(o["tipo"]) == "inicio":
			o["c"] = c
	for i in range(lineas.size()):
		if lineas[i].begins_with("; pieza inicio entrada "):
			lineas[i] = "; pieza inicio entrada %d %d" % [c.x, c.y]
	inicio = c


## UNA PLANTILLA SOLA COMO MAPA (3/12): un mapa «página» mínimo (la antesala con el inicio y la sala de la plantilla, puesta a mano; si no cabe, con una sala
## más) con los parámetros de los niveles de playtest (`parametros_prueba`, `colocar_en_orden`: sin enemigos ni nada más, y su cofre común si es de tipo
## «salida»), listo para verse en la herramienta o exportarse. `opciones`:
##   espejo (bool, false): reflejada este-oeste (si la plantilla se puede reflejar; si no, sale sin reflejar y con un aviso)
##   estilo ("cueva" | "bosque" | "pantano" | "ruinas"; "cueva"): estilo y luz del mapa · kit ("pruebas"): el kit de la escena exportada
##   texto (String): el texto de una plantilla AÚN SIN GUARDAR, para previsualizarla con el id `id` (no se escribe nada; el catálogo queda como estaba)
##   semillas (int, 60): cuántas semillas probar como mucho
## Devuelve el mapa de `generar` con una clave más, `plantilla`: {id, sala (-1 si no se pudo), espejo, semilla, error ("" si bien)}. Si la plantilla no cabe
## o su texto tiene errores, el mapa es la antesala sola y lleva el motivo en `errores` (no se exporta).
func mapa_de_plantilla(id: String, opciones: Dictionary = {}) -> Dictionary:
	var texto: String = String(opciones.get("texto", ""))
	var cat: Dictionary = Catalogo.todos()
	var antes: Variant = cat.get(id)
	var error_txt: String = ""
	if texto != "":
		var a: Dictionary = Catalogo.analizar_texto(texto)
		if not (a["errores"] as PackedStringArray).is_empty():
			error_txt = "La plantilla tiene errores: %s" % String(a["errores"][0])
		else:
			a["id"] = id
			cat[id] = a                                  # de prestado mientras se genera (se devuelve el catálogo como estaba al acabar)
	var res: Dictionary = _mapa_de_plantilla(id, opciones, error_txt)
	if texto != "":
		if antes == null:
			cat.erase(id)
		else:
			cat[id] = antes
	return res


func _mapa_de_plantilla(id: String, opciones: Dictionary, error_txt: String) -> Dictionary:
	var estilo: String = String(opciones.get("estilo", "cueva"))
	var espejo: bool = bool(opciones.get("espejo", false))
	var e: Dictionary = Catalogo.todos().get(id, {})
	if error_txt == "" and e.is_empty():
		error_txt = "La plantilla «%s» no está en el catálogo." % id
	if error_txt == "" and Catalogo.es_lugar(e):
		error_txt = "«%s» es un lugar: se prueba en su propio mapa (`; desde_mapa`) o con un nodo `lugar` de la receta." % id
	var tw: int = int(e.get("ancho", 0))
	var th: int = int(e.get("alto", 0))
	var extra: Dictionary = {"estilo": estilo, "luz": estilo, "v": 2, "n_salas": 2, "ancho": maxi(36, tw * 2 + 14), "alto": maxi(30, th * 2 + 14)}
	var info: Dictionary = {"id": id, "sala": -1, "espejo": false, "semilla": -1, "error": error_txt}
	if error_txt == "":
		for n_salas in [2, 3]:
			extra["n_salas"] = n_salas
			var par: Dictionary = parametros_prueba("PruebaPlantilla", String(opciones.get("kit", "pruebas")), 1, extra)
			var esp: Dictionary = {}
			for i in range(n_salas + 4):
				esp[str(i)] = espejo
			par["espejos"] = esp
			for semilla in range(1, int(opciones.get("semillas", 60)) + 1):
				par["semilla"] = semilla
				var r: Array = colocar_en_orden(par, [id])
				if r.is_empty():
					continue
				var m: Dictionary = r[1]
				var sid: int = int((r[0] as Dictionary).keys()[0])
				info["sala"] = sid
				info["semilla"] = semilla
				info["espejo"] = bool((m.get("espejos", {}) as Dictionary).get(sid, false))
				m["plantilla"] = info
				# (Lo genera otra instancia: este generador NO queda con el estado de ese mapa. Para consultarlo —`sala_en`, `alternativas_para`…—, generar con
				# m["parametros"] y m["puzles_mano"].)
				return m
		info["error"] = "La plantilla «%s» no cabe en un mapa de prueba (se han probado %d semillas con 2 y 3 salas)." % [id, int(opciones.get("semillas", 60))]
	var par0: Dictionary = parametros_prueba("PruebaPlantilla", String(opciones.get("kit", "pruebas")), 1, extra)
	var m0: Dictionary = generar(par0)
	var er: PackedStringArray = m0["errores"]           # (un PackedStringArray se copia: se añade y se vuelve a guardar)
	er.append(String(info["error"]))
	m0["errores"] = er
	errores = er
	m0["plantilla"] = info
	return m0


# =====================================================================================================================
#  Fase 4 (3/12, docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md, paso 4): RETOQUES MENORES DESDE EL GENERADOR, sin abrir el texto ni hornear.
#  Prueba: herramientas/prueba_generador_retoques.gd.
#
#  Todo va en claves NUEVAS de los parámetros (no están en `parametros_defecto()`; se leen con `p.get`): viajan en la línea `; generador {…}` del .txt como lo de
#  las fases 1-3, así que sobreviven a guardar, exportar, volver a abrir y regenerar con el plano fijado. Se aplican AL FINAL de `_poblar` (con todo ya puesto,
#  movido y añadido) y sin tocar el dado: un mapa sin estas claves sale igual, bit a bit. Lo que deja de encajar va a `huerfanos` con su motivo (nunca se tira).
#
#  IDS ESTABLES (`id_estable(objeto)` los da para cualquier objeto de la vista):
#    · pieza de un puzle o de un lugar: su id de pieza con el prefijo de la sala, `cats<sala>[b…]_<id local>` con v2. (Con v1 es `cat<n>_…` y depende del orden
#      en que se estamparon los puzles: con v1 un retoque de pieza puede quedarse huérfano si cambia el reparto.)
#    · lo que puso el generador (enemigos, jarrones, braseros, recolectables, fuentes, cofres): `x,y:tipo` = la casilla donde lo PUSO el generador (antes de
#      moverlo a mano: la misma clave que usan `movidos` y `apariciones`) y el tipo de objeto de la vista (guerrero, jarron, recolectable, fuente…).
#    · lo añadido a mano: `a<n>` (su número en `anadidos`, como en `apariciones`).
#    · un cofre, para `premios`: su id de pieza (`objeto["id"]`: `tesoro`, `cofre_llave`, `camp1_cofre`, `jefe1_cofre`…).
#    · una sala: `sala:<id>` (para `origen_de` y `enlaces_de`).
#
#  CLAVES NUEVAS:
#    `piezas_mano` ({id_pieza: {"en": [x, y]?, "claves": {clave: valor}?}}): mover una pieza de puzle a otra casilla DENTRO de su sala y/o cambiar sus claves
#        (valor "" = quitar la clave: la pieza usa su valor de serie). Las claves se validan con la tabla CLAVES de escenas/puzle.gd, leída de allí (ver
#        `esquema_claves`), y con su mismo lector de valores. Lo que otras líneas de la misma plantilla citan de la casilla de la pieza en `de=` y `enlaces=` (listas
#        de casillas de piezas) o en `casilla(x,y)` se lleva con ella; si la casilla forma parte de un área o un recorrido (`celdas=`, `camino=`, `rieles=`, `sala=`,
#        `ruta=`, un rango `x0,y0..x1,y1` del que saldría…), se rechaza con el motivo: eso no se sabe rehacer sin tocar la plantilla.
#    `quitados` ([id, …] con ids `x,y:tipo`): quitar enemigos, jarrones, braseros, recolectables (un sitio de su zona), fuentes y cofres comunes que puso el
#        generador. NO piezas de puzle, cierres (puertas, cerrojos, barreras), inicio ni salidas, ni lo de un campamento o una sala del jefe; ni el último enemigo
#        de una sala con vigía, ni algo enlazado a un cofre que aparece (primero se quita el enlace).
#    `premios` ({id_cofre: premio}): el premio del cofre del tesoro, el de la llave y los repartidos (campamento, jefe…), uno de `premios_posibles(id)` (el mismo
#        catálogo que los cofres añadidos: COFRES y, para los comunes, también los de `cofres_variados`). No los de una plantilla (eso es `piezas_mano` con `da=`)
#        ni los añadidos a mano (su premio va en `anadidos`).
#    `nombres_salas` ({"id de sala": "Título"}): el nombre de una sala, con cualquier algoritmo. Sustituye a `titulos_claros` («id=Título;…», que se sigue
#        leyendo en los mapas viejos; si los dos nombran la misma sala, manda `nombres_salas`; "" le quita el nombre). Sale como rótulo al entrar en la sala si el
#        mapa lleva `rotulos_claros` (como siempre) o, sin él, si el mapa lleva rótulo (`rotulo`): entonces solo las salas con nombre.
#  Y en los retoques de siempre (`retoques`, la línea `; retoques`), además de `#`, `.` y `~`, el PINCEL DE TERRENO: `g` camino, `R` losa, `,` hierba y `v` hierba
#  alta. La casilla pasa a suelo antes de poblar y su letra se pone al final, ENCIMA de la que puso `_pintar_terreno` o el suelo del bosque (que van antes y la
#  pisarían: comprobado, `_pintar_terreno` escribe en `letras` toda casilla de suelo sin letra). Si al final hay algo encima (la S, un goblin, un brasero…) o ya
#  no es suelo, va a `huerfanos`. (Un `.` pintado a mano sigue como siempre: el terreno automático puede volver a pintarlo.)
#
#  CONSULTAS para la interfaz (después de `generar`): `id_estable(objeto)`, `claves_de_pieza(id)`, `premios_posibles(id_cofre)`, `origen_de(id o casilla)`,
#  `enlaces_de(id)`, `nombres_de_salas()`, y las estáticas `esquema_claves(tipo)` y `validar_clave(tipo, clave, valor)`.
# =====================================================================================================================

const LETRAS_TERRENO_MANO: String = "gR,v"      ## 3/12: las letras del pincel de terreno: camino, losa, hierba, hierba alta
## 3/12: lo que se puede quitar, por tipo de objeto de la vista: los enemigos, jarrones, braseros, recolectables, fuentes y cofres comunes.
const QUITABLES: Array[String] = ["guerrero", "arquero", "limo", "golem", "chaman", "mouro", "elemental", "gatopedro", "verraco", "asesino", "goblin_escudo",
	"goblin_coraza", "compana", "coca", "dragon_jefe", "loberno", "jarron", "brasero", "recolectable", "fuente", "cofre_comun"]
## 3/12: claves de pieza cuyas casillas son las de OTRAS piezas (contador de braseros, enlaces de vetas…): si una cita la casilla de la pieza movida, la cita la sigue.
## Las demás claves de casillas (celdas, sala, camino, rieles, ruta, canal, bloque, en, pozas…) son áreas o recorridos: si citan la casilla, se rechaza el movimiento.
const CLAVES_QUE_SIGUEN: Array[String] = ["de", "enlaces"]
## 3/12: las letras de suelo que una pieza movida o el pincel pueden pisar (las demás letras son cosas: la S, goblins, braseros, el cauce…).
const LETRAS_SUELO: String = "gR,vb"

var piezas_hechas: Dictionary = {}      ## 3/12: id de pieza → {de: Vector2i, en: Vector2i, claves: {}}: lo de `piezas_mano` que se ha aplicado
var quitados_hechos: Array = []         ## 3/12: los ids de `quitados` que se han quitado de verdad
var premios_hechos: Dictionary = {}     ## 3/12: id de cofre → premio que se le ha puesto
var pincel_hecho: Dictionary = {}       ## 3/12: casilla → letra del pincel de terreno que ha quedado puesta
static var _puzle_gd: Script = null     ## 3/12: escenas/puzle.gd, cargado la primera vez que hace falta (su tabla CLAVES y su lector de valores)


func _reiniciar_fase4() -> void:
	piezas_hechas = {}
	quitados_hechos = []
	premios_hechos = {}
	pincel_hecho = {}


## escenas/puzle.gd: se carga en tiempo de ejecución (no con preload) para no atar la compilación del generador a la del juego.
static func _script_puzle() -> Script:
	if _puzle_gd == null:
		_puzle_gd = load("res://escenas/puzle.gd")
	return _puzle_gd


static func _tabla_claves() -> Dictionary:
	return _script_puzle().get_script_constant_map().get("CLAVES", {})


## Las claves que admite un tipo de pieza y su clase («f», «b», «celdas», «s:a|b», «id», «flag», «da»…), tal como las lee el juego (Puzle3D.CLAVES, con sus
## alias de tipo). {} si el tipo no existe.
static func esquema_claves(tipo: String) -> Dictionary:
	var alias: Dictionary = _script_puzle().get_script_constant_map().get("ALIAS_TIPO", {})
	return (_tabla_claves().get(String(alias.get(tipo, tipo)), {}) as Dictionary).duplicate()


## "" si `clave=valor` vale para una pieza de ese tipo (la clave existe y el valor es de su clase, con el mismo lector que el juego: `Puzle3D._valor`); si no, por qué.
static func validar_clave(tipo: String, clave: String, valor: String) -> String:
	var alias: Dictionary = _script_puzle().get_script_constant_map().get("ALIAS_TIPO", {})
	var tabla: Dictionary = _tabla_claves()
	var tipo_n: String = String(alias.get(tipo, tipo))
	if not tabla.has(tipo_n):
		return "el tipo de pieza «%s» no está en escenas/puzle.gd." % tipo
	var esquema: Dictionary = tabla[tipo_n]
	if not esquema.has(clave):
		return "la pieza «%s» no tiene la clave «%s» (valen: %s)." % [tipo, clave, ", ".join(PackedStringArray(esquema.keys())) if not esquema.is_empty() else "ninguna"]
	var r: Variant = _script_puzle().call("_valor", String(esquema[clave]), valor)
	if r is Array and (r as Array).size() >= 3 and not bool(r[0]):
		return "%s=%s: %s." % [clave, valor, String(r[2])]
	return ""


static func _tokens(l: String) -> PackedStringArray:
	return l.substr(1).strip_edges().split(" ", false)


## El valor de `clave=` en una línea partida ("" si no la lleva).
static func _valor_en(t: PackedStringArray, clave: String) -> String:
	for k in range(2, t.size()):
		if t[k].begins_with(clave + "="):
			return t[k].substr(clave.length() + 1)
	return ""


static func _con_clave(t: PackedStringArray, clave: String, valor: String) -> PackedStringArray:
	for k in range(5, t.size()):
		if t[k].begins_with(clave + "="):
			t[k] = clave + "=" + valor
			return t
	t.append(clave + "=" + valor)
	return t


static func _sin_clave(t: PackedStringArray, clave: String) -> PackedStringArray:
	for k in range(t.size() - 1, 4, -1):
		if t[k].begins_with(clave + "="):
			t.remove_at(k)
	return t


## «x,y+x0,y0..x1,y1» → todas sus casillas.
static func _celdas_txt(v: String) -> Array:
	var res: Array = []
	for trozo in v.split("+", false):
		var ext: PackedStringArray = String(trozo).split("..")
		var a: PackedStringArray = ext[0].split(",")
		if a.size() != 2 or not a[0].is_valid_int() or not a[1].is_valid_int():
			continue
		var c0: Vector2i = Vector2i(a[0].to_int(), a[1].to_int())
		var c1: Vector2i = c0
		if ext.size() == 2:
			var b: PackedStringArray = ext[1].split(",")
			if b.size() == 2 and b[0].is_valid_int() and b[1].is_valid_int():
				c1 = Vector2i(b[0].to_int(), b[1].to_int())
		for y in range(mini(c0.y, c1.y), maxi(c0.y, c1.y) + 1):
			for x in range(mini(c0.x, c1.x), maxi(c0.x, c1.x) + 1):
				res.append(Vector2i(x, y))
	return res


## Un valor de clave dado por la interfaz o por el JSON del .txt, como texto de línea `; pieza` (3.0 → «3», true → «si»).
static func _valor_txt(v: Variant) -> String:
	if v is bool:
		return "si" if v else "no"
	if v is float and v == floorf(v) and absf(v) < 1.0e9:
		return str(int(v))
	return str(v)


## «x,y:tipo» → [Vector2i(x, y), tipo]; [] si no tiene esa forma.
static func _partir_id_generador(id: String) -> Array:
	var dos: PackedStringArray = id.split(":", true, 1)
	if dos.size() != 2:
		return []
	var xy: PackedStringArray = dos[0].split(",")
	if xy.size() != 2 or not xy[0].is_valid_int() or not xy[1].is_valid_int() or dos[1] == "":
		return []
	return [Vector2i(xy[0].to_int(), xy[1].to_int()), dos[1]]


## El sitio en `lineas` de la pieza con ese id (-1 si no está).
func _linea_de_pieza(id: String) -> int:
	for i in range(lineas.size()):
		var t: PackedStringArray = _tokens(lineas[i])
		if t.size() >= 5 and t[0] == "pieza" and t[1] == id:
			return i
	return -1


func _casilla_de_pieza(id: String) -> Vector2i:
	var i: int = _linea_de_pieza(id)
	if i < 0:
		return Vector2i(-1, -1)
	var t: PackedStringArray = _tokens(lineas[i])
	return Vector2i(t[3].to_int(), t[4].to_int())


## El prefijo de la instancia de plantilla de una pieza (`cats4_luces` → `cats4`, `cats4b_x` → `cats4b`, `cat3_x` → `cat3`); "" si no es de plantilla.
static func _instancia(id: String) -> String:
	var m: RegExMatch = RegEx.create_from_string("^(cats\\d+[a-z]?|cat\\d+)_").search(id)
	return m.get_string(1) if m != null else ""


## Lo de la fase 4 que traen los parámetros, con tipos limpios (el JSON del .txt trae los números como decimales; la interfaz puede pasar Vector2i). Normaliza
## `p` en su sitio (solo las claves que existen) para que la línea `; generador` lo guarde igual: listas [x, y], textos.
func _leer_fase4() -> Dictionary:
	var res: Dictionary = {"piezas": {}, "quitados": [], "premios": {}, "nombres": {}}
	var pm: Variant = p.get("piezas_mano")
	if pm is Dictionary:
		for id in pm:
			var d: Variant = pm[id]
			if not d is Dictionary:
				continue
			var ent: Dictionary = {}
			var en: Variant = (d as Dictionary).get("en")
			if en is Vector2i:
				en = [(en as Vector2i).x, (en as Vector2i).y]
			if en is Array and (en as Array).size() >= 2:
				ent["en"] = [int(en[0]), int(en[1])]
			var cl: Variant = (d as Dictionary).get("claves", {})
			if cl is Dictionary and not (cl as Dictionary).is_empty():
				var cl2: Dictionary = {}
				for k in cl:
					cl2[String(k)] = _valor_txt(cl[k])
				ent["claves"] = cl2
			res["piezas"][String(id)] = ent
		p["piezas_mano"] = (res["piezas"] as Dictionary).duplicate(true)
	var qu: Variant = p.get("quitados")
	if qu is Array:
		for x in qu:
			if not (res["quitados"] as Array).has(String(x)):
				res["quitados"].append(String(x))
		p["quitados"] = (res["quitados"] as Array).duplicate()
	var pr: Variant = p.get("premios")
	if pr is Dictionary:
		for k in pr:
			res["premios"][String(k)] = String(pr[k])
		p["premios"] = (res["premios"] as Dictionary).duplicate()
	var ns: Variant = p.get("nombres_salas")
	if ns is Dictionary:
		for k in ns:
			res["nombres"][str(int(String(k).to_int())) if String(k).is_valid_int() else String(k)] = String(ns[k]).strip_edges()
		p["nombres_salas"] = (res["nombres"] as Dictionary).duplicate()
	return res


## Lo último de `_poblar`: quitar, premios, piezas retocadas, pincel de terreno y los nombres que ya no tienen sala. Sin las claves, no hace nada.
func _aplicar_retoques_finos() -> void:
	var f4: Dictionary = _leer_fase4()
	for id in f4["quitados"]:
		var motivo: String = _quitar(String(id))
		if motivo == "":
			quitados_hechos.append(String(id))
		else:
			avisos.append("No se quita «%s»: %s" % [String(id), motivo])
			huerfanos.append({"tipo": "quitado", "clave": String(id), "motivo": motivo})
	var ids_premio: Array = (f4["premios"] as Dictionary).keys()
	ids_premio.sort()
	for id in ids_premio:
		var motivo_p: String = _poner_premio(String(id), String(f4["premios"][id]))
		if motivo_p != "":
			avisos.append("El premio del cofre «%s» no se cambia: %s" % [String(id), motivo_p])
			huerfanos.append({"tipo": "premio", "clave": String(id), "premio": String(f4["premios"][id]), "motivo": motivo_p})
	var ids_pieza: Array = (f4["piezas"] as Dictionary).keys()
	ids_pieza.sort()
	for id in ids_pieza:
		var motivo_z: String = _retocar_pieza(String(id), f4["piezas"][id])
		if motivo_z != "":
			avisos.append("La pieza «%s» no se retoca: %s" % [String(id), motivo_z])
			huerfanos.append({"tipo": "pieza", "clave": String(id), "pedido": (f4["piezas"][id] as Dictionary).duplicate(true), "motivo": motivo_z})
	_pintar_a_mano()
	for k in f4["nombres"]:
		if String(k).is_valid_int() and _sala_por_id(String(k).to_int()).is_empty():
			huerfanos.append({"tipo": "nombre", "clave": String(k), "nombre": String(f4["nombres"][k]), "motivo": "la sala ya no existe"})


# --- Quitar lo que puso el generador -------------------------------------------------------------------------------------

func _hay_objeto_en(c: Vector2i) -> bool:
	for o in objetos:
		if (o["c"] as Vector2i) == c:
			return true
	return false


## Quita lo que nombra `id` («x,y:tipo»). "" si se ha quitado; si no, por qué (y no ha tocado nada).
func _quitar(id: String) -> String:
	var dt: Array = _partir_id_generador(id)
	if dt.is_empty():
		return "no es un id de algo que pone el generador («x,y:tipo»)."
	var tipo: String = dt[1]
	if not QUITABLES.has(tipo):
		return "«%s» no se puede quitar (solo enemigos, jarrones, braseros, recolectables, fuentes y cofres comunes que puso el generador)." % tipo
	var c: Vector2i = movidos_hechos.get(dt[0], dt[0])
	var o: Dictionary = {}
	for x in objetos:
		if (x["c"] as Vector2i) == c and String(x["tipo"]) == tipo and not (x as Dictionary).has("anadido") and not String(x["id"]).begins_with("cat"):
			o = x
			break
	if o.is_empty():
		return "ya no hay %s en (%d, %d) (el mapa ha cambiado)." % [tipo, c.x, c.y]
	var s: Dictionary = _sala_por_id(sala_en(c))
	if String(o["id"]).begins_with("camp") or String(o["id"]).begins_with("jefe") or (not s.is_empty() and (String(s["rol"]) == "campamento" or String(s["rol"]) == "jefe")):
		return "es parte de un campamento o de la sala del jefe: esas salas van enteras (se vacía la sala o se cambia su papel)."
	for ap in apariciones_hechas:
		if (ap.get("de", []) as Array).has(c) or (ap.get("c", Vector2i(-1, -1)) as Vector2i) == c:
			return "está enlazado a un cofre que aparece (pincel «enlazar»): quita antes ese enlace."
	for en in enlaces:
		if bool(en.get("aparece", false)) and ((en["de"] as Vector2i) == c or (en["a"] as Vector2i) == c):
			return "está enlazado a un cofre que aparece (pincel «enlazar»): quita antes ese enlace."
	if TIPOS_DE_VIGIA.has(tipo):
		for l in lineas:
			var t: PackedStringArray = _tokens(l)
			if t.size() < 5 or t[0] != "pieza" or t[2] != "vigia":
				continue
			var area: Array = _celdas_txt(_valor_en(t, "de"))
			if not area.has(c):
				continue
			var quedan: int = 0
			for x in objetos:
				if x != o and TIPOS_DE_VIGIA.has(String(x["tipo"])) and area.has(x["c"]):
					quedan += 1
			if quedan == 0:
				return "es el último enemigo que cuenta el vigía «%s»: su sala no se abriría nunca (deja al menos uno o vacía la sala)." % t[1]
	objetos.erase(o)
	var letra_de: Dictionary = {"guerrero": "W", "arquero": "A", "brasero": "T", "elemental": "G"}
	if String(letras.get(c, "")) == String(letra_de.get(tipo, "-")):
		letras.erase(c)
	if tipo == "recolectable":
		_quitar_sitio(c)
	else:
		var piezas_tipo: Array = [tipo]
		if tipo == "fuente":
			piezas_tipo = [String(o.get("pieza", ""))]
		elif tipo == "cofre_comun":
			piezas_tipo = ["cofre"]
		elif tipo == "elemental":
			piezas_tipo = ["elemental_jefe"]
		for i in range(lineas.size() - 1, -1, -1):
			var t2: PackedStringArray = _tokens(lineas[i])
			if t2.size() >= 5 and t2[0] == "pieza" and piezas_tipo.has(t2[2]) and t2[3].to_int() == c.x and t2[4].to_int() == c.y and not t2[1].begins_with("cat"):
				lineas.remove_at(i)
		for i in range(fuentes_hechas.size() - 1, -1, -1):
			if (fuentes_hechas[i]["c"] as Vector2i) == c:
				fuentes_hechas.remove_at(i)
	if not _hay_objeto_en(c):
		_ocupada.erase(c)
		_bloqueos.erase(c)
	if not s.is_empty() and TIPOS_ENEMIGO.has(tipo):
		s["enemigos"] = maxi(0, int(s["enemigos"]) - 1)
	return ""


## Quita un sitio candidato de recolectable de la pieza `rec_zona_<sala>` que lo lleva (si la zona se queda sin sitios, la pieza se va; su `min`/`max` se acotan).
func _quitar_sitio(c: Vector2i) -> void:
	var txt: String = "%d,%d" % [c.x, c.y]
	for i in range(lineas.size()):
		var t: PackedStringArray = _tokens(lineas[i])
		if t.size() < 5 or t[0] != "pieza" or t[2] != "zona_recolectables":
			continue
		var sitios: PackedStringArray = _valor_en(t, "sitios").split("+", false)
		if not sitios.has(txt):
			continue
		sitios.remove_at(sitios.find(txt))
		for z in zonas_recolectables:
			if String(z["id"]) == t[1]:
				(z["sitios"] as Array).erase(c)
				z["max"] = mini(int(z["max"]), sitios.size())
				z["min"] = mini(int(z["min"]), int(z["max"]))
		if sitios.is_empty():
			lineas.remove_at(i)
			zonas_recolectables = zonas_recolectables.filter(func(z: Dictionary) -> bool: return String(z["id"]) != t[1])
		else:
			var xy: PackedStringArray = sitios[0].split(",")
			t[3] = xy[0]
			t[4] = xy[1]
			t = _con_clave(t, "sitios", "+".join(sitios))
			var maximo: int = mini(_valor_en(t, "max").to_int(), sitios.size())
			t = _con_clave(t, "max", str(maximo))
			t = _con_clave(t, "min", str(mini(_valor_en(t, "min").to_int(), maximo)))
			lineas[i] = "; " + " ".join(t)
		break
	recolectables_hechos = recolectables_hechos.filter(func(r: Dictionary) -> bool: return (r["c"] as Vector2i) != c)


# --- Premios -------------------------------------------------------------------------------------------------------------

## Los premios que se le pueden poner al cofre `id_cofre` (su id de pieza): [{premio, titulo}]. Según su modelo: épico y legendario, los de COFRES; los demás
## (tesoro, llave, comunes), los comunes de COFRES más los de `cofres_variados` del bioma del mapa, sin repetir. [] si no es un cofre que se pueda cambiar
## (de plantilla, añadido a mano o que no está). Llamar después de `generar`.
func premios_posibles(id_cofre: String) -> Array:
	var res: Array = []
	if id_cofre.begins_with("cat") or id_cofre.begins_with("cofre_m"):
		return res
	var i: int = _linea_de_pieza(id_cofre)
	if i < 0:
		return res
	var t: PackedStringArray = _tokens(lineas[i])
	if t[2] != "cofre":
		return res
	var modelo: String = _valor_en(t, "modelo")
	if modelo == "epico" or modelo == "legendario":
		var dic: Dictionary = COFRES[modelo]["premios"]
		for k in dic:
			res.append({"premio": String(k), "titulo": String(dic[k])})
		return res
	var vistos: Dictionary = {}
	for q in (COFRES["comun"]["premios"] as Array) + premios_variados():
		if not vistos.has(String(q)):
			vistos[String(q)] = true
			res.append({"premio": String(q), "titulo": String(q).replace("+", " y ").replace(":", " ×")})
	return res


func _poner_premio(id: String, premio: String) -> String:
	if id.begins_with("cat"):
		return "es un cofre de una plantilla: su premio se cambia en la pieza (retoque de pieza, clave da=)."
	if id.begins_with("cofre_m"):
		return "es un cofre añadido a mano: su premio va con él."
	var i: int = _linea_de_pieza(id)
	if i < 0:
		return "ese cofre ya no está en el mapa."
	var t: PackedStringArray = _tokens(lineas[i])
	if t[2] != "cofre":
		return "«%s» no es un cofre." % id
	var vale: bool = false
	for d in premios_posibles(id):
		vale = vale or String(d["premio"]) == premio
	if not vale:
		return "«%s» no es un premio de este cofre (ver `premios_posibles`)." % premio
	if _valor_en(t, "modelo") == "legendario":
		if premio.begins_with("glifo:"):
			t = _con_clave(t, "glifo", premio.substr(6))
		else:
			t = _sin_clave(t, "glifo")
			t = _con_clave(t, "da", (jefe_da() if id.begins_with("jefe") else String(COFRES["legendario"]["da"])) + "+" + premio)
	else:
		t = _con_clave(t, "da", premio)
	lineas[i] = "; " + " ".join(t)
	premios_hechos[id] = premio
	return ""


# --- Piezas de un puzle --------------------------------------------------------------------------------------------------

## Lo que la interfaz necesita para el formulario de una pieza: {id, tipo, en: Vector2i, sala, claves: {clave: texto} (las de ahora), esquema: {clave: clase}
## (lo que admite, de escenas/puzle.gd), retocable (es de una plantilla), retocada (lleva retoque), en_muro}. {} si no hay pieza con ese id. Después de `generar`.
func claves_de_pieza(id: String) -> Dictionary:
	var i: int = _linea_de_pieza(id)
	if i < 0:
		return {}
	var t: PackedStringArray = _tokens(lineas[i])
	var claves: Dictionary = {}
	for k in range(5, t.size()):
		var kv: PackedStringArray = t[k].split("=", true, 1)
		if kv.size() == 2:
			claves[kv[0]] = kv[1]
	var c: Vector2i = Vector2i(t[3].to_int(), t[4].to_int())
	return {"id": id, "tipo": t[2], "en": c, "sala": sala_en(c), "claves": claves, "esquema": esquema_claves(t[2]), "retocable": _instancia(id) != "",
		"retocada": piezas_hechas.has(id), "en_muro": _tipo(c) == MURO}


## Aplica el retoque de una pieza (mover y/o claves) y lo valida como un estampado: conexión, tierra y `_resoluble`. "" si queda; si no, deshace y dice por qué.
func _retocar_pieza(id: String, pedido: Dictionary) -> String:
	if _instancia(id) == "":
		return "no es una pieza de un puzle ni de un lugar (lo demás se mueve con «mover» o se quita)."
	var i: int = _linea_de_pieza(id)
	if i < 0:
		return "la pieza ya no está en el mapa (su puzle ya no está en esa sala o ha cambiado de plantilla)."
	var foto: Array = [lineas.duplicate(), objetos.duplicate(true), _ocupada.duplicate(), _activadores.duplicate(true), enlaces.duplicate(true), letras.duplicate(), _bloqueos.duplicate()]
	var t: PackedStringArray = _tokens(lineas[i])
	var de: Vector2i = Vector2i(t[3].to_int(), t[4].to_int())
	var hecho: Dictionary = {"de": de, "en": de, "claves": {}}
	var motivo: String = ""
	if pedido.has("en"):
		var a: Vector2i = Vector2i(int(pedido["en"][0]), int(pedido["en"][1]))
		if a != de:
			motivo = _mover_pieza(id, de, a)
			hecho["en"] = a
	if motivo == "" and pedido.has("claves"):
		motivo = _cambiar_claves(id, pedido["claves"])
		hecho["claves"] = (pedido["claves"] as Dictionary).duplicate()
	if motivo == "" and ((_componentes()[1] as Array).size() > 1 or (_componentes(true, _bloqueos)[1] as Array).size() > 1 or not _resoluble()):
		motivo = "dejaría el mapa partido o sin solución (algo que hay que tocar quedaría donde no se llega)."
	if motivo != "":
		lineas = foto[0]
		objetos = foto[1]
		_ocupada = foto[2]
		_activadores = foto[3]
		enlaces = foto[4]
		letras = foto[5]
		_bloqueos = foto[6]
		return motivo
	piezas_hechas[id] = hecho
	return ""


func _mover_pieza(id: String, de: Vector2i, a: Vector2i) -> String:
	var s: Dictionary = _sala_por_id(sala_en(de))
	if s.is_empty():
		return "la pieza no está en ninguna sala."
	if not (s["rect"] as Rect2i).has_point(a):
		return "(%d, %d) está fuera de su sala: una pieza solo se mueve dentro de la suya." % [a.x, a.y]
	var en_muro: bool = _tipo(de) == MURO                  # las trampas de pared van metidas en el muro: se mueven a otro muro
	if _tipo(a) != (MURO if en_muro else SUELO) or precipicio.has(a):
		return "(%d, %d) no es %s." % [a.x, a.y, "muro (la pieza va metida en la pared)" if en_muro else "suelo"]
	if a == inicio or (letras.has(a) and not LETRAS_SUELO.contains(String(letras[a]))):
		return "en (%d, %d) ya hay otra cosa (letra «%s»)." % [a.x, a.y, String(letras.get(a, "S"))]
	if _bloqueos.has(a) or _hay_objeto_en(a) or _casilla_con_pieza(a):
		return "en (%d, %d) ya hay otra cosa." % [a.x, a.y]
	# Las citas de la casilla en las líneas: las de la misma plantilla en `de=`/`enlaces=`/`casilla()` la siguen; un área o un recorrido que la pierde, no se sabe rehacer.
	var inst: String = _instancia(id)
	var nuevas: PackedStringArray = lineas.duplicate()
	for j in range(nuevas.size()):
		var tj: PackedStringArray = _tokens(nuevas[j])
		if tj.size() < 2 or (tj[0] != "pieza" and tj[0] != "puzle"):
			continue
		var r: Array = _rehacer_citas(tj, de, a, tj[1].begins_with(inst + "_"))
		if not bool(r[0]):
			return String(r[1])
		nuevas[j] = "; " + " ".join(r[1] as PackedStringArray)
	var i: int = -1
	for j in range(nuevas.size()):
		var tj2: PackedStringArray = _tokens(nuevas[j])
		if tj2.size() >= 5 and tj2[0] == "pieza" and tj2[1] == id:
			i = j
	var t: PackedStringArray = _tokens(nuevas[i])
	t[3] = str(a.x)
	t[4] = str(a.y)
	nuevas[i] = "; " + " ".join(t)
	lineas = nuevas
	for o in objetos:
		if String(o["id"]) == id:
			o["c"] = a
	# Una pieza sobre una letra de la plantilla (el brasero `a` del relé está en una `T`): la letra, su dibujo y su bloqueo van con ella; si no, quedarían dos braseros.
	var letra_vieja: String = String(letras.get(de, ""))
	if letra_vieja != "" and not LETRAS_SUELO.contains(letra_vieja):
		letras[a] = letra_vieja
		letras.erase(de)
		for o in objetos:
			if (o["c"] as Vector2i) == de and String(o["id"]) == inst:
				o["c"] = a
		if _bloqueos.has(de):
			_bloqueos.erase(de)
			_bloqueos[a] = true
	_ocupar(a)
	for k in _activadores:
		var act: Dictionary = _activadores[k]
		if (act["pos"] as Vector2i) == de:
			act["pos"] = a
		var cs: Array = act["celdas"]
		for n in range(cs.size()):
			if (cs[n] as Vector2i) == de:
				cs[n] = a
	for en in enlaces:
		if (en["de"] as Vector2i) == de:
			en["de"] = a
	return ""


func _casilla_con_pieza(c: Vector2i) -> bool:
	for l in lineas:
		var t: PackedStringArray = _tokens(l)
		if t.size() >= 5 and t[0] == "pieza" and t[3].to_int() == c.x and t[4].to_int() == c.y and t[3].is_valid_int():
			return true
	return false


## Las casillas que una línea cita de `de` (la casilla de la pieza que se mueve a `a`). Devuelve [true, línea rehecha] o [false, motivo].
func _rehacer_citas(t: PackedStringArray, de: Vector2i, a: Vector2i, misma: bool) -> Array:
	var es_pieza: bool = t[0] == "pieza" and t.size() >= 5
	var esquema: Dictionary = esquema_claves(t[2]) if es_pieza else {}
	var casilla: RegEx = RegEx.create_from_string("casilla\\(\\s*(\\d+)\\s*,\\s*(\\d+)\\s*\\)")
	for k in range(5 if es_pieza else 2, t.size()):
		var kv: PackedStringArray = t[k].split("=", true, 1)
		if kv.size() != 2:
			continue
		var valor: String = kv[1]
		if valor.contains("casilla("):
			var res: String = ""
			var desde: int = 0
			for m in casilla.search_all(valor):
				var c: Vector2i = Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int())
				var trozo: String = m.get_string()
				if c == de:
					if not misma:
						return [false, "«%s» (otra parte del mapa) mira la casilla (%d, %d): no se sabe rehacer." % [t[1], de.x, de.y]]
					trozo = "casilla(%d,%d)" % [a.x, a.y]
				res += valor.substr(desde, m.get_start() - desde) + trozo
				desde = m.get_end()
			t[k] = kv[0] + "=" + res + valor.substr(desde)
			continue
		if not es_pieza or String(esquema.get(kv[0], "")) != "celdas":
			continue
		var trozos: PackedStringArray = valor.split("+", false)
		var cambia: bool = false
		for n in range(trozos.size()):
			var tr: String = trozos[n]
			if tr.contains(".."):
				var area: Array = _celdas_txt(tr)
				if area.has(de) and not area.has(a):
					return [false, "la casilla (%d, %d) está dentro de «%s=» de «%s» (un área) y (%d, %d) no: la pieza no puede salir de ella." % [de.x, de.y, kv[0], t[1], a.x, a.y]]
				continue
			var xy: PackedStringArray = tr.split(",")
			if xy.size() == 2 and xy[0].to_int() == de.x and xy[1].to_int() == de.y:
				if misma and CLAVES_QUE_SIGUEN.has(kv[0]):
					trozos[n] = "%d,%d" % [a.x, a.y]
					cambia = true
				else:
					return [false, "«%s=» de «%s» cita la casilla (%d, %d) como parte de un área o un recorrido: no se sabe rehacer sin tocar la plantilla." % [kv[0], t[1], de.x, de.y]]
		if cambia:
			t[k] = kv[0] + "=" + "+".join(trozos)
	return [true, t]


func _cambiar_claves(id: String, claves: Dictionary) -> String:
	var i: int = _linea_de_pieza(id)
	var t: PackedStringArray = _tokens(lineas[i])
	var esquema: Dictionary = esquema_claves(t[2])
	var ks: Array = claves.keys()
	ks.sort()
	for k in ks:
		var v: String = String(claves[k])
		if v == "":
			t = _sin_clave(t, String(k))
			continue
		var mal: String = validar_clave(t[2], String(k), v)
		if mal != "":
			return mal
		match String(esquema[k]):
			"celdas":
				for c in _celdas_txt(v):
					if not _dentro(c):
						return "%s=%s: (%d, %d) está fuera del mapa." % [String(k), v, (c as Vector2i).x, (c as Vector2i).y]
			"id":
				if _linea_de_pieza(v) < 0:
					return "%s=%s: no hay ninguna pieza «%s» en el mapa." % [String(k), v, v]
		t = _con_clave(t, String(k), v)
	lineas[i] = "; " + " ".join(t)
	return ""


# --- Pincel de terreno -----------------------------------------------------------------------------------------------------

func _pintar_a_mano() -> void:
	var cs: Array = _retoques.keys()
	cs.sort()
	for c in cs:
		var l: String = String(_retoques[c])
		if l.length() != 1 or not LETRAS_TERRENO_MANO.contains(l) or not c is Vector2i:
			continue
		var motivo: String = ""
		if _tipo(c) != SUELO or precipicio.has(c):
			motivo = "ya no es suelo."
		elif letras.has(c) and not LETRAS_SUELO.contains(String(letras[c])):
			motivo = "hay algo encima (letra «%s»)." % String(letras[c])
		if motivo != "":
			huerfanos.append({"tipo": "pincel", "clave": "%d,%d" % [(c as Vector2i).x, (c as Vector2i).y], "letra": l, "motivo": motivo})
			continue
		letras[c] = l
		pincel_hecho[c] = l
		if not _letras_extra.contains(l):
			_letras_extra += l


# --- Nombres de las salas --------------------------------------------------------------------------------------------------

## Los nombres de sala puestos a mano: {id (int): «Título»}, de `titulos_claros` (mapas viejos) y `nombres_salas` (manda; "" quita el nombre).
func nombres_de_salas() -> Dictionary:
	var res: Dictionary = {}
	for par in String(p.get("titulos_claros", "")).split(";", false):
		var kv: PackedStringArray = par.split("=", true, 1)
		if kv.size() == 2 and kv[0].strip_edges().is_valid_int():
			res[kv[0].strip_edges().to_int()] = kv[1].strip_edges()
	var ns: Variant = p.get("nombres_salas", {})
	if ns is Dictionary:
		for k in ns:
			if not String(k).is_valid_int():
				continue
			var titulo: String = String(ns[k]).strip_edges()
			if titulo == "":
				res.erase(String(k).to_int())
			else:
				res[String(k).to_int()] = titulo
	return res


## Solo los de `nombres_salas` (los que piden rótulo aunque el mapa no lleve `rotulos_claros`).
func _nombres_nuevos() -> Dictionary:
	var res: Dictionary = {}
	var ns: Variant = p.get("nombres_salas", {})
	if ns is Dictionary:
		for k in ns:
			if String(k).is_valid_int() and String(ns[k]).strip_edges() != "":
				res[String(k).to_int()] = String(ns[k]).strip_edges()
	return res


# --- Origen y enlaces (para la ficha del ratón y el inspector) ---------------------------------------------------------------

## El id estable de un objeto de la vista (`objetos` del resultado). Ver la cabecera de esta sección.
func id_estable(o: Dictionary) -> String:
	if o.has("anadido"):
		return "a%d" % int(o["anadido"])
	var id: String = String(o.get("id", ""))
	var c: Vector2i = o["c"]
	if id.begins_with("cat"):
		return id if _linea_de_pieza(id) >= 0 else "%s@%d,%d" % [id, c.x, c.y]       # una letra de la plantilla (brasero T, goblin W…): su instancia y su casilla
	var origen: Vector2i = c
	for de in movidos_hechos:
		if (movidos_hechos[de] as Vector2i) == c:
			origen = de
	return "%d,%d:%s" % [origen.x, origen.y, String(o["tipo"])]


## ¿La sala `sid` tiene un papel puesto por la receta (un nodo que no es `libre` ni `pasillo`)?
func _de_receta(sid: int) -> bool:
	if not _receta_activa() or sid < 0:
		return false
	for nd in _rec["nodos"]:
		if int(nd["i"]) == sid:
			return not ["libre", "pasillo"].has(String(nd["tipo"]))
	return false


## Quién ha puesto una cosa: «automático», «receta» o «a mano: …» (añadido, movido, quitado, pincel, pieza retocada, premio, sala fijada, sala vacía, sala
## (puzle puesto a mano), nombre). `x` es un id estable (String) o una casilla (Vector2i: lo que hay encima; si no hay nada, su terreno). Después de `generar`.
func origen_de(x: Variant) -> String:
	if x is Vector2i:
		var c: Vector2i = x
		for o in objetos:
			if (o["c"] as Vector2i) == c:
				return origen_de(id_estable(o))
		if pincel_hecho.has(c) or _retoques.has(c):
			return "a mano: pincel"
		return "receta" if _receta_activa() else "automático"
	var id: String = String(x)
	if quitados_hechos.has(id):
		return "a mano: quitado"
	if id.begins_with("sala:"):
		var sid: int = id.substr(5).to_int()
		if _puzles_mano.has(sid) or _puzles_mano.has(str(sid)):
			return "a mano: sala (puzle puesto a mano)"
		if _fija(sid) != null:
			return "a mano: sala fijada"
		if _vacia(sid):
			return "a mano: sala vacía"
		if _de_receta(sid):
			return "receta"
		if _nombres_nuevos().has(sid) or nombres_de_salas().has(sid):
			return "a mano: nombre"
		return "automático"
	if id.begins_with("a") and id.substr(1).is_valid_int():
		return "a mano: añadido"
	if piezas_hechas.has(id):
		return "a mano: pieza retocada"
	if premios_hechos.has(id):
		return "a mano: premio"
	var dt: Array = _partir_id_generador(id)
	if not dt.is_empty():
		if movidos_hechos.has(dt[0]):
			return "a mano: movido"
		return _origen_por_sala(sala_en(movidos_hechos.get(dt[0], dt[0])))
	if id.contains("@"):
		var xy: PackedStringArray = id.get_slice("@", 1).split(",")
		return _origen_por_sala(sala_en(Vector2i(xy[0].to_int(), xy[1].to_int()))) if xy.size() == 2 else "automático"
	for o in objetos:
		if String(o["id"]) == id and (o as Dictionary).has("anadido"):
			return "a mano: añadido"
	var cp: Vector2i = _casilla_de_pieza(id)
	return _origen_por_sala(sala_en(cp)) if cp.x >= 0 else "automático"


## El origen de lo que el generador puso en una sala: el de la sala si es a mano o de la receta; si no, automático.
func _origen_por_sala(sid: int) -> String:
	if sid < 0:
		return "automático"
	var o: String = origen_de("sala:%d" % sid)
	return "automático" if o == "a mano: nombre" else o


## Lo que une una cosa con otras: [{sentido: "sale" | "entra", otro: id, tipo: "abre" | "aparece" | "cuenta", texto}]. «sale» = esto actúa sobre `otro`
## (lo abre, lo hace aparecer, lo vigila); «entra» = `otro` actúa sobre esto. Reúne lo que ya está disperso en el mapa: las reglas `; puzle` (cuando → hace,
## también a través de flags), las condiciones de las piezas (`aparece_si`, `abre_si`, `tendido_si`, `hasta`, `llave`…, contra quien pone esa flag: un vigía,
## una regla, un cofre al abrirse) y los vigías (los enemigos que nacen en su `de=`). `id` es un id estable o un id de pieza. Después de `generar`.
func enlaces_de(id: String) -> Array:
	var ids: Array = [id]
	var dt: Array = _partir_id_generador(id)
	var c: Vector2i = Vector2i(-1, -1)
	if not dt.is_empty():
		c = movidos_hechos.get(dt[0], dt[0])
	elif id.begins_with("a") and id.substr(1).is_valid_int():
		for o in objetos:
			if int(o.get("anadido", -1)) == id.substr(1).to_int():
				c = o["c"]
	if c.x >= 0:
		for o in objetos:
			if (o["c"] as Vector2i) == c and String(o["id"]) != "":
				ids.append(String(o["id"]))         # un enemigo o un cofre que también es pieza (limo, jabalí, cofre…): sus reglas van por el id de pieza
	var res: Array = []
	for r in _relaciones():
		if ids.has(r["de"]):
			res.append({"sentido": "sale", "otro": r["a"], "tipo": r["tipo"], "texto": "%s: %s" % [{"abre": "abre", "aparece": "hace aparecer", "cuenta": "lo vigila"}[r["tipo"]], r["a"]]})
		if ids.has(r["a"]):
			res.append({"sentido": "entra", "otro": r["de"], "tipo": r["tipo"], "texto": "%s: %s" % [{"abre": "la abre", "aparece": "aparece al resolver o vencer", "cuenta": "cuenta a"}[r["tipo"]], r["de"]]})
	return res


## Todas las relaciones del mapa: [{de, a, tipo}] con ids de pieza (y `x,y:tipo` / `a<n>` para los enemigos que cuenta un vigía).
func _relaciones() -> Array:
	var piezas: Dictionary = {}
	for l in lineas:
		var t: PackedStringArray = _tokens(l)
		if t.size() >= 5 and t[0] == "pieza":
			piezas[t[1]] = t
	var re_pieza: RegEx = RegEx.create_from_string("([A-Za-z0-9_]+)\\.[A-Za-z_]")
	var re_flag: RegEx = RegEx.create_from_string("flag\\.([A-Za-z0-9_.]+)")
	var re_poner: RegEx = RegEx.create_from_string("flag\\.poner\\(([^)]+)\\)")
	var en_expr: Callable = func(v: String) -> Array:
		var r: Array = []
		for m in re_pieza.search_all(v):
			if piezas.has(m.get_string(1)) and not r.has(m.get_string(1)):
				r.append(m.get_string(1))
		return r
	var flags_en: Callable = func(v: String) -> Array:
		var r: Array = []
		for m in re_flag.search_all(v.replace("flag.poner(", "(")):
			r.append(m.get_string(1).trim_suffix("."))
		return r
	# Quién pone cada flag: un vigía (`flag=`), un cofre al abrirse (`abierto=`) y las reglas (`hace=flag.poner(…)`, con lo que diga su `cuando=`).
	var pone: Dictionary = {}
	for pid in piezas:
		var t2: PackedStringArray = piezas[pid]
		for k in ["flag", "abierto"]:
			var f: String = _valor_en(t2, k)
			if f != "":
				if not pone.has(f):
					pone[f] = []
				pone[f].append(pid)
	var reglas: Array = []
	for l in lineas:
		var t3: PackedStringArray = _tokens(l)
		if t3.size() >= 2 and t3[0] == "puzle":
			reglas.append([_valor_en(t3, "cuando"), _valor_en(t3, "hace")])
	for _vuelta in range(2):                       # dos vueltas: una regla puede ponerse en marcha con la flag que pone otra
		for rg in reglas:
			var origenes: Array = en_expr.call(String(rg[0]))
			for f in flags_en.call(String(rg[0])):
				for q in pone.get(f, []):
					if not origenes.has(q):
						origenes.append(q)
			for m in re_poner.search_all(String(rg[1])):
				var f2: String = m.get_string(1)
				if not pone.has(f2):
					pone[f2] = []
				for q in origenes:
					if not (pone[f2] as Array).has(q):
						pone[f2].append(q)
	var res: Array = []
	var anadir: Callable = func(de: String, a: String, tipo: String) -> void:
		if de == a:
			return
		for r in res:
			if r["de"] == de and r["a"] == a and r["tipo"] == tipo:
				return
		res.append({"de": de, "a": a, "tipo": tipo})
	for rg in reglas:
		var origenes2: Array = en_expr.call(String(rg[0]))
		for f in flags_en.call(String(rg[0])):
			origenes2.append_array(pone.get(f, []))
		for dest in en_expr.call(String(rg[1])):
			for q in origenes2:
				anadir.call(String(q), String(dest), "abre")
	for pid in piezas:
		var t4: PackedStringArray = piezas[pid]
		for k in ["aparece_si", "abre_si", "tendido_si", "hasta", "llave", "coge_si"]:
			var v: String = _valor_en(t4, k)
			if v == "":
				continue
			var fl: Array = flags_en.call(v) if v.contains("flag.") else [v]        # `hasta=` y `llave=` llevan el nombre de la flag sin «flag.»
			for f in fl:
				for q in pone.get(f, []):
					anadir.call(String(q), String(pid), "aparece" if k == "aparece_si" else "abre")
			for q in en_expr.call(v):
				anadir.call(String(q), String(pid), "aparece" if k == "aparece_si" else "abre")
		if t4[2] == "vigia":
			var area: Array = _celdas_txt(_valor_en(t4, "de"))
			for o in objetos:
				if TIPOS_DE_VIGIA.has(String(o["tipo"])) and area.has(o["c"]):
					anadir.call(id_estable(o), String(pid), "cuenta")
	return res

extends Node
## MUROS DE LA CUEVA DE TERRA FINA CON LAS PIEZAS DE MESHY (31/12/2026). Nodo «MurosPiezas» de la escena de la ruta.
##
## REGLA DURA: solo cambia lo VISIBLE. Las rocas de antes se esconden pero conservan su cuerpo y sus casillas; las piezas nuevas no tienen cuerpo.
## Con `activo = false` no se hace nada y la cueva queda como antes.
##
## Las piezas se colocan por REGLA a partir del mapa (ver `_plan`): se recorre el contorno entre `#` y lo que no es `#`, se sacan tramos rectos
## y cada tramo, esquina, punta e islote recibe su pieza. Todo es determinista (la «variación» sale de la posición). La galería de los gatopedros
## y unos pocos sitios señalados van a mano (`TABLA_GALERIA`, `TABLA_SALAS`).
##
## cv_roca_zarpazo (la del Canouro) y cv_techo_estalactitas (sin techo encima queda colgando) no se ponen.

const SHADER := preload("res://presentacion/pieza_cueva.gdshader")
const MAPA: String = "res://mundo/datos_nivel/mapas/Cueva_Terrafina.txt"
const ANCHO: int = 83
const ALTO: int = 55
const GALERIA := Rect2i(20, 34, 12, 9)         ## suelo de la galería (vestida a mano): x 20..31, y 34..42
const ARENA := Rect2i(71, 3, 10, 10)           ## arena del Xigantón: solo pared, rincones y pilares
const SOBRIAS: Array = [Rect2i(30, 29, 9, 4), Rect2i(61, 7, 8, 6)]      ## salas del haz y del muro: sin adornos que compitan con el puzle
const ANILLO: int = 2                          ## casillas `#` desde el suelo en las que se esconde lo de antes
const FONDO: int = 4                           ## hasta dónde llega la roca de fondo (lejos del suelo, con menos detalle)
const CAPA_MUROS: int = 5
const TROZO: int = 8                           ## la roca de fondo va en trozos de 8 × 8 casillas
const IDS: Array = ["cv_pared_recta", "cv_pilar_roca", "cv_rincon", "cv_talud", "cv_repisa_musgo", "cv_colada", "cv_portico_mina", "cv_pilar_trisquel", "cv_vagoneta"]

## [pieza, x (casillas), z (casillas), y (u sobre el suelo; negativo = hundida), giro (grados), alto (u)]. Escala siempre uniforme.
## La casilla (x, z) va de x a x+1: en la galería el borde norte del suelo está en z = 34 y el sur en z = 43; el oeste en x = 20 y el este en x = 32.
const TABLA_GALERIA: Array = [
	# Norte, de oeste a este.
	["cv_pilar_roca", 21.55, 33.55, -0.05, 0.0, 3.3],
	["cv_pared_recta", 22.78, 33.60, -0.10, 0.0, 3.0],
	["cv_colada", 24.15, 33.30, -0.05, 0.0, 3.2],
	["cv_pared_recta", 25.50, 33.58, -0.22, 0.0, 3.0],
	["cv_pared_recta", 26.90, 33.58, -0.02, 180.0, 3.0],
	["cv_pared_recta", 28.30, 33.60, -0.33, 0.0, 3.0],
	["cv_pilar_roca", 29.25, 33.50, -0.15, 0.0, 3.3],
	["cv_repisa_musgo", 27.75, 33.83, 1.45, 0.0, 1.7],
	["cv_talud", 22.20, 33.88, -0.12, 8.0, 0.8],
	["cv_talud", 27.60, 33.90, -0.10, -12.0, 0.9],
	["cv_portico_mina", 30.50, 33.97, 0.0, 0.0, 3.4],
	# Jambas de los dos pasos del norte.
	["cv_pared_recta", 19.60, 33.20, -0.30, 90.0, 3.0],
	["cv_pared_recta", 21.40, 32.30, -0.40, -90.0, 3.0],
	["cv_pared_recta", 29.60, 32.25, -0.45, 90.0, 3.0],
	# Esquina noreste y este.
	["cv_rincon", 32.12, 33.95, -0.05, 0.0, 3.0],
	["cv_pared_recta", 32.38, 35.05, -0.12, -90.0, 3.0],
	["cv_pared_recta", 32.40, 36.65, -0.30, 90.0, 3.0],
	["cv_pared_recta", 32.38, 38.10, -0.05, -90.0, 3.0],
	["cv_pilar_roca", 32.40, 39.30, -0.10, -90.0, 3.3],
	["cv_pared_recta", 32.38, 40.65, -0.20, 90.0, 3.0],
	["cv_pared_recta", 32.38, 42.00, -0.06, -90.0, 3.0],
	["cv_talud", 32.05, 37.40, -0.15, -85.0, 0.8],
	# Oeste, hasta la boca (19, 41).
	["cv_pared_recta", 19.60, 34.75, -0.15, 90.0, 3.0],
	["cv_pared_recta", 19.58, 36.25, -0.02, -90.0, 3.0],
	["cv_pared_recta", 19.60, 37.75, -0.28, 90.0, 3.0],
	["cv_pared_recta", 19.58, 39.35, -0.12, -90.0, 3.0],
	# Jambas de la boca.
	["cv_pilar_roca", 19.22, 40.22, -0.25, 90.0, 3.3],
	["cv_pilar_roca", 19.22, 42.80, -1.20, 90.0, 3.3],
	["cv_pilar_trisquel", 19.85, 40.72, 0.0, 90.0, 2.2],
	["cv_pilar_trisquel", 19.85, 42.28, 0.0, 90.0, 2.2],
	# Sur: muro completo, mirando a la galería.
	["cv_rincon", 19.88, 43.10, -0.10, 180.0, 3.0],
	["cv_pared_recta", 21.15, 43.42, -0.10, 180.0, 3.0],
	["cv_pared_recta", 22.50, 43.42, -0.28, 0.0, 3.0],
	["cv_pared_recta", 23.90, 43.42, -0.04, 180.0, 3.0],
	["cv_pilar_roca", 25.08, 43.50, -0.20, 180.0, 3.3],
	["cv_pared_recta", 26.32, 43.42, -0.32, 0.0, 3.0],
	["cv_pared_recta", 27.72, 43.42, -0.12, 180.0, 3.0],
	["cv_pared_recta", 29.10, 43.42, -0.24, 0.0, 3.0],
	["cv_pilar_roca", 30.20, 43.50, -0.08, 180.0, 3.3],
	["cv_pared_recta", 31.05, 43.42, -0.18, 180.0, 3.0],
	["cv_rincon", 32.12, 43.08, -0.12, -90.0, 3.0],
	["cv_talud", 22.05, 43.20, -0.22, 188.0, 1.0],
	["cv_talud", 27.00, 43.18, -0.30, 170.0, 0.9],
]
## Los sitios señalados de las otras salas (mismo formato). La regla no tapa estos huecos con otra pieza.
const TABLA_SALAS: Array = [
	# La entrada: un pilar con trisquel a cada lado de la salida este (13, 46) y una repisa con musgo en el muro norte.
	["cv_pilar_trisquel", 12.04, 45.70, 0.0, -90.0, 2.2],
	["cv_pilar_trisquel", 12.04, 47.30, 0.0, -90.0, 2.2],
	["cv_repisa_musgo", 9.50, 45.78, 1.45, 0.0, 1.7],
	# El claro del tesoro: la colada en el muro norte (es un tabique de una casilla: por eso va más pequeña que la de la galería) y los trisqueles a los lados de la entrada oeste (60, 16).
	["cv_colada", 64.60, 13.60, -0.05, 0.0, 2.4],
	["cv_pilar_trisquel", 60.96, 15.70, 0.0, 90.0, 2.2],
	["cv_pilar_trisquel", 60.96, 17.30, 0.0, 90.0, 2.2],
]

## Retoques a mano sobre lo que saca la regla, donde quedaba una junta abierta (medidas de herramientas/medir_dientes_muros.gd):
## [pieza, x y z donde la deja la regla, x y z donde va]. Casillas. Si la regla deja de poner esa pieza ahí, el retoque no hace nada.
const AJUSTES: Array = [
	["cv_pared_recta", 17.74, 40.65, 17.87, 40.65],       # las dos jambas del paso de la puerta (18, 41), cortas
	["cv_pared_recta", 17.74, 42.40, 18.00, 42.40],
	["cv_pared_recta", 68.98, 6.63, 69.08, 6.63],         # junta entre las dos paredes al norte de (69, 7)
	["cv_pared_recta", 60.50, 15.01, 60.75, 15.01],       # la pared baja junto a los trisqueles del claro, metida de más
]
## Y juntas que solo se cierran con una pieza más (mismo formato que las tablas): se ponen al final, sin cambiar lo que decide la regla.
const AÑADIDAS: Array = [
	["cv_pared_recta", 21.40, 31.30, -0.35, -90.0, 2.9],      # las jambas de los dos pasos del norte de la galería
	["cv_pared_recta", 29.60, 31.30, -0.35, 90.0, 2.9],
	["cv_pared_recta", 65.50, 13.50, -0.30, 0.0, 2.4],        # entre la colada del claro del tesoro y el pilar
	["cv_pared_recta", 6.42, 37.90, -0.20, 90.0, 2.9],        # detrás del pilar del paso de la vagoneta: bajado a 2 u dejaba un hueco
]
const SIN_SOMBRA: Array = ["cv_talud", "cv_repisa_musgo"]
const VIEJA_VAGONETA: String = "res://arte/lostcave/piezas/lost_trolley_d.tscn"
const VIEJO_ARCO: String = "res://arte/lostcave/piezas/lost_minearch.tscn"
## De lo que hay en las casillas de muro se esconde lo que es roca o mata suelta; setas, cristales, raíces, hitos y agua se quedan.
const SE_ESCONDE: Array = ["stonearray", "totemrock", "piedra", "rocas", "rock", "boulder", "pebble", "flatstone", "stair", "laja", "berrocal",
	"brokenparts", "fern", "helecho", "grass", "clover", "groundcover", "leaf", "cuenco"]
## Lotes del piloto que se quedan aunque su instancia caiga en una casilla de muro (por su textura).
const LOTE_SE_QUEDA: Array = ["Mushrooms", "Crystals", "Roots"]
## Rocas azules que siguen a la vista (sueltas en el suelo o lejos, detrás de los muros): llevan una COPIA de su material con el gris cálido.
const ROCAS_AZULES: Array = ["StoneArray", "TotemRock", "RockArray", "LargeWall", "Stalagmite"]     ## por el nombre de su textura
const TINTE_CALIDO: float = 0.95
const TINTE_CLARIDAD: float = 1.15
const TINTE_RAMPA: float = 0.1                  ## cuánto queda del tinte frío de sombra de la cueva (1 = todo)
const MARCA_TINTE: String = "tinte_galeria"
## La línea del CORTE de laboratorios/pasadizo_natural.gd que aplasta las rocas según la cámara.
const MARCA_APLASTA: String = "-.84*bajar_tf"

## Los enemigos del mapa se mueven (o desaparecen): no cuentan como objeto fijo al repartir taludes, repisas ni límites. Tipos de pieza de
## `PuzleDatos` que crean un combatiente (la lista del generador, herramientas/generador_mazmorra.gd, no está completa ni es del juego).
const ENEMIGOS: Array = ["limo", "golem", "gatopedro", "goblin", "goblin_escudo", "goblin_coraza", "hondero", "chaman", "druida", "asesino",
	"loberno", "mouro", "compana", "verraco", "jabali_madera", "jabali_piedra", "coca", "dragon_jefe", "elemental_jefe"]
## HUNDIR. Con el picado de la cámara A (36°), una roca de alto h tapa h / tan 36° de suelo por detrás: para tapar como mucho TAPA u, su
## alto sobre el suelo no pasa de (distancia al suelo + TAPA) × PICADO. Lo que sobra es lo que se hunde la pieza entera.
const PICADO := 0.727
const TAPA := 0.55
const MIRAR := 3                               ## casillas: más lejos de un suelo que esto, no se hunde
const CALZO_FONDO := 0.3                       ## casillas: las paredes de detrás de los rincones, metidas en el muro como las de al lado
const CALZO_PILAR := -0.25                        ## casillas: lo mismo para la de detrás de cada pilar (0,5 - esto desde el borde)
const CALZO_LARGO := 0.75
const CALZO_ALTO := 2.9
const ADELANTA_DESDE := 0.3                     ## u bajadas a partir de las que la pieza se adelanta
const PIE_VISTO := 0.5                          ## u sobre el suelo que cuentan como su pie
const AVANCE_MAX := 1.0
const TRAMO_PERFIL := 0.01                      ## alto de cada tramo del perfil, en medidas del modelo
const EXENTAS: Array = ["cv_portico_mina", "cv_pilar_trisquel", "cv_vagoneta"]
## Los muros de lado de un pasillo (solo dan a suelo de una casilla de ancho) se quedan SIEMPRE a esta altura a la vista: a 3 u llenaban media
## pantalla. Es un hundido fijo del nodo, igual se mire desde donde se mire.
const ALTO_PASILLO := 2.0
## Un tabique (muro de una casilla, con suelo a los dos lados) hace de pared de fondo de la sala de delante: se le deja tapar algo más.
const TAPA_TABIQUE := 1.05
## El paso de entrada a la arena y la sala del muro (casillas): la pared de la arena no puede taparlos.
const PASOS_ARENA: Array = [Rect2i(61, 7, 11, 2), Rect2i(61, 7, 7, 6)]
## Las rocas viejas sueltas en suelo más altas que esto se cambian por un pilar bajo (se abrían y se veían huecas).
const ROCA_ALTA := 1.5
## El orden de `hundir` en el shader: dónde queda el suelo que se taparía (norte, sur, este, oeste).
const DIRS_HUNDIR: Array = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]

## Parámetros del material (ver presentacion/pieza_cueva.gdshader).
const MAT_PIEZAS: Dictionary = {"gris_calido": Color(0.51, 0.525, 0.53), "calido": 0.92, "claridad": 0.72, "relleno": 0.0, "pie": 0.6, "relieve": 1.0}
## Las caras que miran al norte (muros del sur) no reciben las luces de la sala: con la cámara girada quedaban casi negras.
const RELLENO_SUR: float = 0.26
const CLARIDAD_SUR: float = 0.88

const DIRS: Array = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]      ## hacia dónde mira la cara: sur, norte, este, oeste
const PASO_HUELLA: float = 0.14
## El plan, la roca de fondo y las matas ya calculados (rehacerlo en cada carga cuesta más de un segundo). Se guarda con la firma del mapa; si
## no coincide se calcula todo como siempre. La prueba avisa si lo guardado ya no es lo que sale de las reglas: entonces,
## herramientas/generar_huellas_muros.gd.
const CACHE: String = "res://presentacion/muros_piezas_cache.res"
static var sin_cache: bool = false
## Huellas ya calculadas (leerlas de los modelos cuesta casi medio segundo). La prueba compara con los modelos; se rehacen con
## herramientas/generar_huellas_muros.gd.
const HUELLAS: String = "res://presentacion/muros_piezas_huellas.res"

@export var activo: bool = true

# Los muros que se rompen (01/01): su modelo crece a la altura de la roca de al lado, se vuelve del gris de las piezas y lleva una jamba a cada
# lado. Solo se toca lo que se ve: ni la casilla, ni la caja de golpe, ni los golpes que aguanta.
const ROMPIBLE := "muro_agrietado"             ## el modelo de sillares (objetos/muro_agrietado_3d.gd)
const JAMBA_ASOMA := 0.15                      ## u que la jamba pasa de la cara de la roca, montada sobre el muro
const JAMBA_SOBRE := 0.12                      ## u que la jamba pasa de la altura del muro
const CIERRE_DESDE := 1.1                       ## u desde el centro del paso donde arranca la roca que cierra por dentro
const CARA_ROCA := 0.02                        ## casillas que las caras de la roca de un paso quedan dentro de la casilla
const ALTO_MURO_MIN := 1.85
const ALTO_MURO_MAX := 2.15
const MURO_TINTE := Color(0.9, 0.935, 0.975)  ## multiplica su textura ya sin color: el gris y la claridad de la roca (medido en la captura)
## El de la vagoneta recibe de cara la luz de la sala y salía más claro y pardo que su roca: el suyo, más oscuro y frío (medido en la captura).
const MURO_TINTE_DE: Dictionary = {Vector2i(5, 25): Color(0.645, 0.735, 0.775)}
const MURO_BORDE := Color(0.55, 0.57, 0.6)   ## el filo de las celdas al deshacerse
const MURO_COLOR := 0.08                      ## cuánto del color pardo de su textura se queda (como el "calido" de las piezas)

var rompibles: Array[Vector2i] = []             ## casillas con muro que se rompe
var muros_vestidos: Array = []                  ## [muro, alto a la vista, escala]
# Las puertas y la reja (01/01): roca a los lados, desde la pared hasta el canto del marco (o de la hoja si no tiene marco), y sólida para la
# jugadora. Su modelo no se toca. La del norte de la arena (jefe1) también: de la arena, solo las casillas a los lados de su puerta.
const PUERTA_METE := 0.045                     ## u que la jamba se mete detrás del canto
const PUERTA_CIERRE_HONDO := 0.1               ## u de grueso de la roca que cierra por dentro (cabe en el grueso de la hoja)
const PUERTA_CIERRE_RETIRA := 0.15             ## u que ese relleno queda retirado del canto del paso
const PUERTA_CIERRE_BAJA := 0.2                ## u que queda por debajo de la hoja
const PUERTA_CARA := 0.14                      ## u desde el centro hasta la cara de las jambas de una puerta con marco
const PUERTA_CORRE := 0.5                       ## u que se corre hacia la puerta el recorte de roca de las esquinas del arco
const PUERTA_RELIEVE := 0.07                   ## u desde el centro del grueso hasta lo que más asoma ese recorte
const PUERTA_SOMBRA := 0.2                    ## claridad de la roca del fondo de sus rendijas
const PUERTA_PASO_MIN := 0.9                   ## u: las basas de un arco de piedra (la del jefe) no estrechan el paso andando más que esto
const PUERTA_BOLA := 0.1                       ## radio de los círculos de su cuerpo (`Terreno3D.jambas`)

var puertas: Array[Vector2i] = []              ## casillas con una pieza `puerta` del mapa
var _mat_hueco: ShaderMaterial = null
var jambas_puertas: Array = []                 ## {puerta, celda, lado, eje, borde, alto, nodos, circulos, arco, y0}
var _circulos_puestos: bool = false

var _negro: ImageTexture = null
var _grises: Dictionary = {}                    ## textura de los sillares -> su copia gris

var listo: bool = false
var nuevos: bool = false
var raiz: Node3D = null                        ## todo lo nuevo cuelga de aquí
## Cada pieza puesta: {id, x, z, y, giro (grados), alto, mira (Vector2i), mano (bool), nodo}
var puestas: Array = []
var sueltas: Array = []                         ## los pilares que van en el sitio de una roca vieja en mitad del suelo (no son muro)
var cambios: Array = []                        ## [objeto, propiedad, valor de antes, valor nuevo]
var mapa := PackedStringArray()
var objetos: Dictionary = {}                   ## casilla con un objeto del mapa -> nombre
var salas: Array = []                          ## Rect2i de cada `; camara`
var antorchas: Array = []                      ## [posición en u (Vector2), hacia dónde mira (Vector2)]
var ms_montaje: int = 0

var _muros := PackedByteArray()
var _anillo: Dictionary = {}                   ## casilla `#` a ANILLO o menos del suelo
var _fondo: Dictionary = {}                    ## casilla `#` a FONDO o menos -> a cuántas casillas está
var _huellas: Dictionary = {}                  ## id -> PackedVector2Array (contorno en planta del modelo, sin escala)
var _ocupado: Dictionary = {}                  ## cubo de CUBO u -> PackedVector2Array con los puntos de huella que caen en él
var _tocado: Dictionary = {}                   ## rejilla de 0,2 u con huella: para saber deprisa si algo se apoya en la roca
var de_cache: bool = false
var fondo_mallas: Array = []                   ## ArrayMesh de la roca de fondo, por trozos
var matas_mallas: Array = []                   ## ArrayMesh de las matas bajadas, en el orden en que se visitan los bancos
var matas_quedan: Array = []                   ## de cada malla de los bancos que no son hojas: ¿se queda?
var _mata: int = 0
var _piedra: int = 0
var _sin_apuntar: int = 0
var _perfiles: Dictionary = {}                 ## [id, dirección] -> perfil del modelo (ver _perfil)
var _materiales: Dictionary = {}
var _tintados: Dictionary = {}                 ## material de antes -> su copia gris
var _codigos: Dictionary = {}                  ## shader de antes -> shader con el tinte


func _ready() -> void:
	if not activo:
		listo = true
		return
	var lugar: Node = get_parent()
	var pas: Node = lugar.get_node_or_null("Pasadizo")
	var t0: int = Time.get_ticks_msec()
	while pas != null and not pas.lab_listo:
		if Time.get_ticks_msec() - t0 > 240000:
			push_warning("MurosPiezas: la cueva no está lista; no se montan los muros")
			return
		await get_tree().process_frame
	await get_tree().process_frame
	var t1: int = Time.get_ticks_msec()
	for id in IDS:
		huella(id)
	cargar_mapa()
	_apuntar_antorchas(lugar)
	raiz = Node3D.new()
	raiz.name = "PiezasNuevas"
	add_child(raiz)
	var guardado: Resource = _leer_cache()
	if guardado != null:
		de_cache = true
		for p in guardado.get_meta("puestas"):
			puestas.append((p as Dictionary).duplicate())
		_sin_apuntar = puestas.size()                  # las huellas en planta, solo si alguien pregunta por ellas
		fondo_mallas = guardado.get_meta("fondo")
		matas_mallas = guardado.get_meta("matas")
		matas_quedan = guardado.get_meta("quedan")
	else:
		_plan(lugar)
	for p in puestas:
		_montar_pieza(p)
	_relleno_de_roca()
	_apuntar_lo_de_antes(lugar, pas)
	_tintar_rocas(lugar)
	_vestir_rompibles(lugar)
	_vestir_puertas(lugar)
	poner(true)
	ms_montaje = Time.get_ticks_msec() - t1
	listo = true


## Solo lo que usa el plan (filas del plano, salas y objetos que cuentan): mover un enemigo o tocar un comentario no obliga a recalcular.
## Hace falta haber llamado antes a `cargar_mapa`.
func firma() -> String:
	var fijos: Array = objetos.keys()
	fijos.sort()
	return var_to_str([mapa, salas, fijos.map(func(c): return [c, objetos[c]])]).md5_text()


func _leer_cache() -> Resource:
	if sin_cache or not ResourceLoader.exists(CACHE):
		return null
	var r: Resource = load(CACHE)
	return r if r != null and r.get_meta("firma", "") == firma() else null


func guardar_cache() -> int:
	var r := Resource.new()
	var lista: Array = []
	for p in puestas:
		var q: Dictionary = (p as Dictionary).duplicate()
		q.nodo = null
		lista.append(q)
	r.set_meta("firma", firma())
	r.set_meta("puestas", lista)
	r.set_meta("fondo", fondo_mallas)
	r.set_meta("matas", matas_mallas)
	r.set_meta("quedan", matas_quedan)
	return ResourceSaver.save(r, CACHE, ResourceSaver.FLAG_COMPRESS)


func poner(v: bool) -> void:
	if raiz == null:
		return
	nuevos = v
	for c in cambios:
		if is_instance_valid(c[0]):
			c[0].set(c[1], c[3] if v else c[2])
	raiz.visible = v
	_poner_cuerpos(v)


# ---------------------------------------------------------------------------------------------------------------------
#  El mapa
# ---------------------------------------------------------------------------------------------------------------------

## 	exto: otro contenido en vez del archivo del mapa (lo usa la prueba).
func cargar_mapa(texto: String = "") -> void:
	mapa = PackedStringArray()
	objetos.clear()
	salas.clear()
	rompibles.clear()
	puertas.clear()
	_anillo.clear()
	_fondo.clear()
	for linea in (texto if not texto.is_empty() else FileAccess.get_file_as_string(MAPA)).split("\n"):
		if not linea.begins_with(";"):
			if mapa.size() < ALTO and linea.length() >= ANCHO:
				mapa.append(linea)
			continue
		var t: PackedStringArray = linea.trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 2 and t[0] == "camara":
			var e: PackedStringArray = t[1].split("..")
			if e.size() == 2:
				var a: PackedStringArray = e[0].split(",")
				var b: PackedStringArray = e[1].split(",")
				salas.append(Rect2i(int(a[0]), int(a[1]), int(b[0]) - int(a[0]) + 1, int(b[1]) - int(a[1]) + 1))
		elif t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int() and not ENEMIGOS.has(t[2]):
			var c := Vector2i(int(t[3]), int(t[4]))
			objetos[c] = t[1]
			if t[2] == "muro":
				rompibles.append(c)
			elif t[2] == "puerta":
				puertas.append(c)
			for extra in t.slice(5):
				if extra.begins_with("rieles="):
					var e: PackedStringArray = extra.trim_prefix("rieles=").split("..")
					var a: PackedStringArray = e[0].split(",")
					var b: PackedStringArray = e[-1].split(",")
					var p := Vector2i(int(a[0]), int(a[1]))
					var q := Vector2i(int(b[0]), int(b[1]))
					while true:
						objetos[p] = t[1]
						if p == q:
							break
						p += (q - p).sign()
	_muros.resize(ANCHO * ALTO)
	for y in ALTO:
		for x in ANCHO:
			_muros[y * ANCHO + x] = int(y >= mapa.size() or mapa[y][x] == "#")
	for y in ALTO:
		for x in ANCHO:
			var c := Vector2i(x, y)
			if not es_muro(c):
				continue
			var cerca: int = FONDO + 1
			for j in range(-FONDO, FONDO + 1):
				for i in range(-FONDO, FONDO + 1):
					if not es_muro(c + Vector2i(i, j)):
						cerca = mini(cerca, maxi(absi(i), absi(j)))
			if cerca <= FONDO:
				_fondo[c] = cerca
			if cerca <= ANILLO:
				_anillo[c] = true


func es_muro(c: Vector2i) -> bool:
	if c.y < 0 or c.x < 0 or c.y >= ALTO or c.x >= ANCHO:
		return true
	return _muros[c.y * ANCHO + c.x] == 1


## Paso de una casilla: suelo con muro a los dos lados (norte y sur, o este y oeste).
func es_paso(c: Vector2i) -> bool:
	return not es_muro(c) and ((es_muro(c + Vector2i(0, 1)) and es_muro(c + Vector2i(0, -1))) or (es_muro(c + Vector2i(1, 0)) and es_muro(c + Vector2i(-1, 0))))


func _en_sala(c: Vector2i) -> bool:
	for r in salas:
		if (r as Rect2i).has_point(c) and r.size.x >= 4 and r.size.y >= 4:
			return true
	return false


func _sobria(c: Vector2i) -> bool:
	if ARENA.has_point(c):
		return true
	return SOBRIAS.any(func(r): return (r as Rect2i).has_point(c))


## «Azar» fijo por posición, de 0 a 1.
func _azar(a: float, b: float, sal: int = 0) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233 + sal * 37.719) * 43758.5453, 1.0)


func _apuntar_antorchas(lugar: Node) -> void:
	antorchas.clear()
	for h in lugar.find_children("Antorcha_*", "Node3D", true, false):
		var n := h as Node3D
		var t: PackedStringArray = String(n.name).split("_")
		if t.size() < 3 or not t[1].is_valid_int() or not t[2].is_valid_int():
			continue
		var p := Vector2(n.global_position.x, n.global_position.z)
		var c := Vector2i(int(t[1]), int(t[2]))
		var fuera := p - (Vector2(c) + Vector2(0.5, 0.5)) * Terreno3D.casilla
		var mira := Vector2(-signf(fuera.x), 0) if absf(fuera.x) > absf(fuera.y) else Vector2(0, -signf(fuera.y))
		antorchas.append([p, mira])


# ---------------------------------------------------------------------------------------------------------------------
#  Huellas: el contorno en planta de cada modelo (a la altura del cuerpo), para no comerse el suelo ni dejar huecos
# ---------------------------------------------------------------------------------------------------------------------

func huella(id: String) -> PackedVector2Array:
	if _huellas.is_empty() and ResourceLoader.exists(HUELLAS):
		_huellas = (load(HUELLAS).get_meta("huellas", {}) as Dictionary).duplicate()
	if _huellas.has(id):
		return _huellas[id]
	var vis: Node3D = Pieza3D.crear_visual(id)
	var lleno: Dictionary = {}                     ## Vector2i de la rejilla -> punto extremo que hay en ella
	if vis != null:
		for h in vis.find_children("*", "MeshInstance3D", true, false):
			var rel := Transform3D.IDENTITY
			var n: Node = h
			while n != null and n != vis.get_parent():
				if n is Node3D:
					rel = (n as Node3D).transform * rel
				n = n.get_parent()
			var mesh: Mesh = (h as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				var verts: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				var paso: int = maxi(1, verts.size() / 6000)
				for i in range(0, verts.size(), paso):
					var w: Vector3 = rel * verts[i]
					if w.y < 0.1 or w.y > 1.7:
						continue
					var q := Vector2i(floori(w.x / PASO_HUELLA), floori(w.z / PASO_HUELLA))
					var p := Vector2(w.x, w.z)
					if not lleno.has(q) or p.length_squared() > (lleno[q] as Vector2).length_squared():
						lleno[q] = p
		vis.free()
	var borde := PackedVector2Array()
	for q in lleno:
		if not (lleno.has(q + Vector2i(1, 0)) and lleno.has(q + Vector2i(-1, 0)) and lleno.has(q + Vector2i(0, 1)) and lleno.has(q + Vector2i(0, -1))):
			borde.append(lleno[q])
	_huellas[id] = borde
	return borde


## Vuelve a sacar las huellas de los modelos, sin mirar lo guardado.
func huellas_de_los_modelos() -> Dictionary:
	_huellas.clear()
	var guardadas: Dictionary = {}
	for id in IDS:
		_huellas["_"] = PackedVector2Array()       # con algo dentro no se lee el recurso
		guardadas[id] = huella(id)
	_huellas.erase("_")
	return guardadas


## Los puntos de la huella de una pieza en el mundo (u, plano XZ).
func puntos(p: Dictionary) -> PackedVector2Array:
	var k: float = float(p.alto) / float(Pieza3D.MEDIDA[p.id])
	var giro: float = deg_to_rad(float(p.giro))
	var centro := Vector2(float(p.x), float(p.z)) * Terreno3D.casilla
	var r := PackedVector2Array()
	var c := cos(giro)
	var s := sin(giro)
	for q in huella(p.id):
		r.append(centro + Vector2(q.x * c + q.y * s, -q.x * s + q.y * c) * k)
	return r


## Cuánto (u) se pasa la pieza de lo que puede meterse en el suelo: 0,45 en salas, 0,25 en pasos de una casilla y nada donde hay un objeto.
func _sobra(p: Dictionary) -> float:
	var S: float = Terreno3D.casilla
	var peor := 0.0
	for w in puntos(p):
		var c := Vector2i((w / S).floor())
		if es_muro(c):
			continue
		var limite: float = 0.02 if objetos.has(c) else (0.2 if es_paso(c) else 0.4)
		var d := 9.0
		var q := w / S
		for z in range(c.y - 1, c.y + 2):
			for x in range(c.x - 1, c.x + 2):
				if es_muro(Vector2i(x, z)):
					d = minf(d, (q - Vector2(x + 0.5, z + 0.5)).abs().max(Vector2(0.5, 0.5)).distance_to(Vector2(0.5, 0.5)))
		peor = maxf(peor, d * S - limite)
	return peor


const CUBO := 1.2

func _apuntar_huella(i: int) -> void:
	for w in puntos(puestas[i]):
		var c := Vector2i((w / CUBO).floor())
		if not _ocupado.has(c):
			_ocupado[c] = []
		_ocupado[c].append(w)
		_tocado[Vector2i((w / 0.2).floor())] = true


## Distancia (u) del punto `q` (u) a la huella más cercana entre las piezas puestas. Solo es exacta hasta CUBO; más allá devuelve algo mayor.
func distancia_a_pieza(q: Vector2) -> float:
	_apuntar_lo_pendiente()
	var c := Vector2i((q / CUBO).floor())
	var d2 := 1.0e9
	for z in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			for w in _ocupado.get(Vector2i(x, z), []):
				d2 = minf(d2, q.distance_squared_to(w))
	return sqrt(d2)


## ¿Hay huella de alguna pieza a unas dos décimas de `q` (u)?
func _apoyada(q: Vector2) -> bool:
	_apuntar_lo_pendiente()
	var c := Vector2i((q / 0.2).floor())
	for z in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			if _tocado.has(Vector2i(x, z)):
				return true
	return false


## ¿Cae este punto (u) dentro de la planta de una pared, un pilar, un rincón o la colada puestos a mano?
func _tapado_a_mano(q: Vector2) -> bool:
	var S: float = Terreno3D.casilla
	for p in puestas:
		if not p.mano or not p.id in ["cv_pared_recta", "cv_pilar_roca", "cv_colada", "cv_rincon"]:
			continue
		var d: Vector2 = q - Vector2(p.x, p.z) * S
		if d.length_squared() > 9.0:
			continue
		var giro: float = deg_to_rad(float(p.giro))
		var local := Vector2(d.x * cos(giro) - d.y * sin(giro), d.x * sin(giro) + d.y * cos(giro)) / (float(p.alto) / float(Pieza3D.MEDIDA[p.id]))
		if _planta(p.id).grow(-0.2).has_point(local):
			return true
	return false


## Rectángulo en planta de un modelo (sin escala).
func _planta(id: String) -> Rect2:
	var pts: PackedVector2Array = huella(id)
	var r := Rect2(pts[0] if not pts.is_empty() else Vector2.ZERO, Vector2.ZERO)
	for q in pts:
		r = r.expand(q)
	return r


## Mete la pieza en la lista si respeta el suelo: si se pasa, se hunde hacia el muro y después se encoge. Devuelve si ha quedado puesta.
func _poner(p: Dictionary, hundir := Vector2.ZERO) -> bool:
	if p.id == "cv_pilar_roca":
		# Dos pilares cercanos no enseñan la misma cara con el mismo giro.
		for otro in puestas:
			if otro.id == "cv_pilar_roca" and Vector2(otro.x - p.x, otro.z - p.z).length() < 3.0 and absf(angle_difference(deg_to_rad(otro.giro), deg_to_rad(p.giro))) < 0.4:
				p.giro = float(p.giro) + 180.0
				break
	for intento in 6:
		var sobra: float = _sobra(p)
		if sobra <= 0.0:
			puestas.append(p)
			_apuntar_huella(puestas.size() - 1)
			return true
		if intento < 3 and hundir != Vector2.ZERO:
			p.x = float(p.x) - hundir.x * (sobra + 0.03) / Terreno3D.casilla
			p.z = float(p.z) - hundir.y * (sobra + 0.03) / Terreno3D.casilla
		else:
			p.alto = float(p.alto) * 0.9
	return false


func _pieza(id: String, centro: Vector2, mira: Vector2i, alto: float, y := 0.0, giro_extra := 0.0) -> Dictionary:
	var S: float = Terreno3D.casilla
	return {"id": id, "x": centro.x / S, "z": centro.y / S, "y": y, "giro": rad_to_deg(atan2(float(mira.x), float(mira.y))) + giro_extra,
		"alto": alto, "mira": mira, "mano": false, "nodo": null}


# ---------------------------------------------------------------------------------------------------------------------
#  El plan: qué pieza va en cada sitio
# ---------------------------------------------------------------------------------------------------------------------

func _plan(lugar: Node) -> void:
	puestas.clear()
	_ocupado.clear()
	_tocado.clear()
	_a_mano(lugar)
	var tramos: Array = _tramos()
	var rincones: Dictionary = _rincones()
	var juntas: Array = []                       ## [punto (u) del pie de la junta, hacia dónde mira]
	var pilares: Array = []                      ## [centro (u), mira] de los pilares de adorno
	for t in tramos:
		_vestir_tramo(t, rincones, juntas, pilares)
	_esquinas_salientes()
	_cerrar_huecos()
	_fondo_de_arena()
	_pie_de_muro(juntas)
	_ajustar_antorchas()
	_retocar()
	_calzar_hundidos()
	_jambas()


## Lo que se estrecha arriba, hundido, deja huecos. El rincón se queda sin brazos: su parte alta no llega hasta las paredes vecinas. Detrás de cada uno van dos paredes, una por cara,
## que se hunden por la misma regla que las demás y cierran la esquina.
func _calzar_hundidos() -> void:
	var S: float = Terreno3D.casilla
	for i in puestas.size():
		var r: Dictionary = puestas[i]
		var pos := Vector2(r.x, r.z)
		if r.id == "cv_pilar_roca" and r.mira != Vector2i(0, 1):
			# El pilar se estrecha arriba: hundido, deja la junta abierta a los lados. Una pared detrás, a la hondura de las demás.
			var q := pos
			if r.mira.x != 0:
				q.x = floorf(pos.x) + 0.5 - r.mira.x * CALZO_PILAR
			else:
				q.y = floorf(pos.y) + 0.5 - r.mira.y * CALZO_PILAR
			if es_muro(Vector2i(q.floor())):
				_calzar(q, r.mira)
		if r.id != "cv_rincon":
			continue
		var k: Vector2 = pos.round()
		var hacia: Vector2 = (pos - k).sign()
		for cara in [[Vector2(0.0, hacia.y), Vector2(hacia.x, 0.0)], [Vector2(hacia.x, 0.0), Vector2(0.0, hacia.y)]]:
			var centro: Vector2 = k - (cara[0] as Vector2) * CALZO_FONDO + (cara[1] as Vector2) * CALZO_LARGO
			_calzar(centro, Vector2i(cara[0]))


## Una pared de calzo en `centro` (casillas): solo si cae en muro y respeta el suelo como cualquier otra.
func _calzar(centro: Vector2, mira: Vector2i) -> void:
	var p := _pieza("cv_pared_recta", centro * Terreno3D.casilla, mira, CALZO_ALTO, -0.1 - 0.15 * _azar(centro.x, centro.y, 5))
	if es_muro(Vector2i(centro.floor())):
		_poner(p, Vector2(mira))          # si se pasa, se mete hacia el muro o se encoge, como cualquier otra


func _retocar() -> void:
	for a in AJUSTES:
		for p in puestas:
			if p.id == a[0] and not p.mano and absf(float(p.x) - a[1]) < 0.06 and absf(float(p.z) - a[2]) < 0.06:
				p.x = a[3]
				p.z = a[4]
	_ocupado.clear()
	_tocado.clear()
	_sin_apuntar = puestas.size()
	_apuntar_lo_pendiente()
	for fila in AÑADIDAS:
		var S: float = Terreno3D.casilla
		var mira := Vector2(sin(deg_to_rad(float(fila[4]))), cos(deg_to_rad(float(fila[4])))).round()
		var p := _pieza(fila[0], Vector2(fila[1], fila[2]) * S, Vector2i(mira), fila[5], fila[3])
		_poner(p, mira)


func _a_mano(lugar: Node) -> void:
	var lotes: Dictionary = lugar.get("_v4_lotes") if lugar != null and lugar.get("_v4_lotes") != null else {}
	for fila in TABLA_GALERIA + TABLA_SALAS:
		var mira := Vector2(sin(deg_to_rad(float(fila[4]))), cos(deg_to_rad(float(fila[4])))).round()
		puestas.append({"id": fila[0], "x": float(fila[1]), "z": float(fila[2]), "y": float(fila[3]), "giro": float(fila[4]), "alto": float(fila[5]),
			"mira": Vector2i(mira), "mano": true, "nodo": null})
		_apuntar_huella(puestas.size() - 1)
	# Las vagonetas de adorno de antes (no las de los puzles, que son objetos del mapa).
	for xf in lotes.get(VIEJA_VAGONETA, [[]])[0]:
		var o: Vector3 = (xf as Transform3D).origin
		puestas.append({"id": "cv_vagoneta", "x": o.x / Terreno3D.casilla, "z": o.z / Terreno3D.casilla, "y": 0.1,
			"giro": rad_to_deg((xf as Transform3D).basis.get_euler().y), "alto": 1.15, "mira": Vector2i(0, 1), "mano": true, "nodo": null})


## Los tramos rectos del contorno. Un tramo: {mira, fino (tabique de una casilla), ini (primera casilla de muro), n (casillas), paso (a lo largo)}.
## Un tabique se recorre una sola vez (por su cara sur o este): su fila de piezas vale por las dos caras.
func _tramos() -> Array:
	var r: Array = []
	for mira in DIRS:
		var a_lo_largo := Vector2i(1, 0) if mira.x == 0 else Vector2i(0, 1)
		var usadas: Dictionary = {}
		for y in ALTO:
			for x in ANCHO:
				var c := Vector2i(x, y)
				if usadas.has(c) or not _cara(c, mira):
					continue
				var fino: bool = not es_muro(c - mira)
				if fino and (mira.x < 0 or mira.y < 0):
					continue
				var n: int = 0
				var q := c
				while _cara(q, mira) and (not es_muro(q - mira)) == fino and not usadas.has(q):
					usadas[q] = true
					q += a_lo_largo
					n += 1
				r.append({"mira": mira, "fino": fino, "ini": c, "n": n, "paso": a_lo_largo})
	return r


## ¿Es `c` un muro cuya cara `mira` da a suelo, y no la de la galería (que va a mano)?
func _cara(c: Vector2i, mira: Vector2i) -> bool:
	if not es_muro(c) or es_muro(c + mira) or GALERIA.has_point(c + mira):
		return false
	return not (not es_muro(c - mira) and GALERIA.has_point(c - mira))


## Rincones de sala: casilla de suelo con muro grueso en dos lados en ángulo. Devuelve {[casilla, hacia un muro, hacia el otro]: true}.
func _rincones() -> Dictionary:
	var r: Dictionary = {}
	for y in ALTO:
		for x in ANCHO:
			var c := Vector2i(x, y)
			if es_muro(c) or GALERIA.has_point(c) or es_paso(c):
				continue
			for par in [[Vector2i(0, -1), Vector2i(1, 0)], [Vector2i(0, -1), Vector2i(-1, 0)], [Vector2i(0, 1), Vector2i(-1, 0)], [Vector2i(0, 1), Vector2i(1, 0)]]:
				var a: Vector2i = par[0]
				var b: Vector2i = par[1]
				if not es_muro(c + a) or not es_muro(c + b):
					continue
				if not es_muro(c + a * 2) or not es_muro(c + b * 2) or objetos.has(c):
					continue
				var S: float = Terreno3D.casilla
				var esquina := (Vector2(c) + Vector2(0.5, 0.5) + Vector2(a + b) * 0.5) * S
				var centro := esquina - Vector2(a + b) * 0.4
				# Giro 0 = muros al norte y al este (mira al sur y al oeste).
				var giro: float = 0.0
				if a.y < 0 and b.x < 0:
					giro = 90.0
				elif a.y > 0 and b.x < 0:
					giro = 180.0
				elif a.y > 0 and b.x > 0:
					giro = -90.0
				if distancia_a_pieza(esquina + Vector2(a + b) * 0.3) < 0.5:
					r[[c, a]] = true
					r[[c, b]] = true
					continue
				var p := _pieza("cv_rincon", centro, -a, 3.0)
				p.giro = giro
				if _poner(p, -Vector2(a + b).normalized()):
					r[[c, a]] = true
					r[[c, b]] = true
	return r


func _vestir_tramo(t: Dictionary, rincones: Dictionary, juntas: Array, pilares: Array) -> void:
	var S: float = Terreno3D.casilla
	var mira: Vector2i = t.mira
	var paso: Vector2i = t.paso
	var fino: bool = t.fino
	var ini: Vector2i = t.ini
	var fin: Vector2i = ini + paso * (int(t.n) - 1)
	var f := Vector2(mira)
	var u := Vector2(paso)
	# Punto del borde donde empieza el tramo (en u).
	var origen := (Vector2(ini) + Vector2(0.5, 0.5) - u * 0.5 + f * 0.5) * S
	var largo: float = int(t.n) * S
	var eje: Vector2 = origen - f * (S * 0.5)     ## línea media del tabique
	# Los extremos: punta (el muro acaba y el suelo lo rodea), rincón (con pieza de rincón) o nada especial.
	var punta_a: bool = not es_muro(ini - paso)
	var punta_b: bool = not es_muro(fin + paso)
	var a: float = 0.0
	var b: float = largo
	if rincones.has([ini + mira, -paso]) and rincones.has([ini + mira, -mira]):
		a = 1.65
	elif not punta_a:
		a = -0.35
	if rincones.has([fin + mira, paso]) and rincones.has([fin + mira, -mira]):
		b = largo - 1.65
	elif not punta_b:
		b = largo + 0.35
	if fino:
		# Puntas e islotes de tabique: un pilar en la casilla del extremo y la fila se queda por detrás.
		if punta_a and punta_b and int(t.n) <= 2:
			for i in int(t.n):
				var centro := (Vector2(ini + paso * i) + Vector2(0.5, 0.5)) * S
				if distancia_a_pieza(centro) > 0.6:
					var giro: float = float(int(_azar(centro.x, centro.y) * 4.0) % 4) * 90.0
					var p := _pieza("cv_pilar_roca", centro, mira, 2.6)
					p.giro = giro
					_poner(p)
			return
		for extremo in [[punta_a, ini, -paso], [punta_b, fin, paso]]:
			if not extremo[0]:
				continue
			var casilla: Vector2i = extremo[1]
			var centro := (Vector2(casilla) + Vector2(0.5, 0.5)) * S
			if es_paso(casilla + mira) and es_paso(casilla - mira) and int(t.n) > 2:
				continue
			if distancia_a_pieza(centro) > 0.6:
				_poner(_pieza("cv_pilar_roca", centro, extremo[2], 2.6), Vector2(extremo[2]))
		if punta_a and not (es_paso(ini + mira) and es_paso(ini - mira) and int(t.n) > 2):
			a = 1.9
		elif punta_a:
			a = 0.0
		if punta_b and not (es_paso(fin + mira) and es_paso(fin - mira) and int(t.n) > 2):
			b = largo - 1.9
		elif punta_b:
			b = largo
	var m: float = b - a
	if m <= 0.5:
		return
	if int(t.n) == 1 and punta_a and punta_b and not fino:
		var p := _pieza("cv_pilar_roca", origen + u * (largo * 0.5) - f * 0.85, mira, 2.7)
		_poner(p, f)
		return
	# Cuántas paredes y de qué tamaño: repartidas por igual, solapando unas 0,25 u y con la escala lo más cerca posible de 1.
	const ANCHO_PARED := 3.5
	const SOLAPE := 0.25
	var n: int = maxi(1, int(round((m - SOLAPE) / (ANCHO_PARED - SOLAPE))))
	var mejor_n: int = n
	var mejor: float = 1.0e9
	for k in [n - 1, n, n + 1]:
		if k < 1:
			continue
		var e: float = (m + (k - 1) * SOLAPE) / k / ANCHO_PARED
		var coste: float = absf(e - 1.0) + (0.3 if e > 1.12 else 0.0)
		if coste < mejor:
			mejor = coste
			mejor_n = k
	n = mejor_n
	var escala: float = clampf((m + (n - 1) * SOLAPE) / n / ANCHO_PARED, 0.72, 1.1)
	var w: float = ANCHO_PARED * escala
	var centros: Array = []
	for i in n:
		var s: float = (a + b) * 0.5 if n == 1 else lerpf(a + w * 0.5, b - w * 0.5, float(i) / (n - 1))
		centros.append(s)
	var cada: int = 0
	for i in n:
		var s: float = centros[i]
		var en_borde: Vector2 = origen + u * s
		var casilla := Vector2i(((en_borde + f * 0.3) / S).floor())
		var azar: float = _azar(en_borde.x, en_borde.y, mira.x * 3 + mira.y)
		var alto: float = 3.0 * escala
		var centro: Vector2 = eje + u * s if fino else en_borde - f * (0.74 * escala + 0.22 * azar)
		var medio: Vector2 = eje + u * s if fino else en_borde - f * 0.6
		if _tapado_a_mano(medio):
			continue                                 # ya lo tapa una pieza puesta a mano
		# Cada 5 a 7 casillas, un pilar en vez de un tramo, nunca enfrente de otro.
		cada += 1
		var es_pilar: bool = false
		if int(t.n) >= 5 and i > 0 and i < n - 1 and cada >= 2 + int(azar * 2.0) and not es_paso(casilla) and not (_sobria(casilla) and not ARENA.has_point(casilla)):
			es_pilar = true
			for otro in pilares:
				if Vector2(otro[1]).dot(f) < -0.5 and absf((centro - otro[0]).dot(u)) < 2.0 * S and (otro[0] - centro).dot(f) > 0.0 and (otro[0] - centro).dot(f) < 8.0 * S:
					es_pilar = false
		var p: Dictionary
		if es_pilar:
			cada = 0
			p = _pieza("cv_pilar_roca", centro - (Vector2.ZERO if fino else f * 0.15), mira, 3.3 * escala, -0.05)
			if _poner(p, Vector2.ZERO if fino else f):
				pilares.append([centro, mira])
		else:
			# Cara delantera o trasera, alternando: las dos valen.
			p = _pieza("cv_pared_recta", centro, mira, alto, -0.3 * _azar(en_borde.y, en_borde.x, 5), 180.0 if i % 2 == 1 else 0.0)
			if not _poner(p, Vector2.ZERO if fino else f):
				p = _pieza("cv_pared_recta", centro - f * (0.0 if fino else 0.35), mira, alto * 0.75, -0.2, 180.0 if i % 2 == 1 else 0.0)
				_poner(p, Vector2.ZERO if fino else f)
		if i > 0 and not fino:
			juntas.append([origen + u * ((centros[i - 1] + s) * 0.5), mira])


## Esquinas salientes: donde da a un paso de una casilla, un pilar hace de jamba; en las demás basta el solape de los dos tramos.
func _esquinas_salientes() -> void:
	var S: float = Terreno3D.casilla
	for y in ALTO:
		for x in ANCHO:
			var w := Vector2i(x, y)
			if not es_muro(w):
				continue
			for par in [[Vector2i(0, -1), Vector2i(1, 0)], [Vector2i(0, -1), Vector2i(-1, 0)], [Vector2i(0, 1), Vector2i(-1, 0)], [Vector2i(0, 1), Vector2i(1, 0)]]:
				var a: Vector2i = par[0]
				var b: Vector2i = par[1]
				if es_muro(w + a) or es_muro(w + b) or es_muro(w + a + b):
					continue
				if GALERIA.has_point(w + a) or GALERIA.has_point(w + b) or not es_muro(w - a) or not es_muro(w - b):
					continue                  # galería (a mano) y puntas de tabique (ya tienen su pilar)
				var boca_a: bool = es_paso(w + a)
				var boca_b: bool = es_paso(w + b)
				if boca_a == boca_b:
					continue                  # no es una boca: ni sala ni paso, o los dos pasos
				var esquina := (Vector2(w) + Vector2(0.5, 0.5) + Vector2(a + b) * 0.5) * S
				var centro := esquina - Vector2(a + b) * 0.75
				if distancia_a_pieza(esquina) < 0.15:
					var cerca := false
					for p in puestas:
						if p.id == "cv_pilar_roca" or p.id == "cv_pilar_trisquel":
							cerca = cerca or centro.distance_to(Vector2(p.x, p.z) * S) < 1.9
					if cerca:
						continue
				var sala: Vector2i = b if boca_a else a
				_poner(_pieza("cv_pilar_roca", centro, sala, 2.9, -0.08), Vector2(a + b).normalized())


## Ninguna casilla de borde sin piedra: si no hay pieza a menos de 1,15 u de su centro, se pone una.
func _cerrar_huecos() -> void:
	var S: float = Terreno3D.casilla
	for y in ALTO:
		for x in ANCHO:
			var w := Vector2i(x, y)
			if not es_muro(w):
				continue
			var caras: Array = DIRS.filter(func(d): return not es_muro(w + d))
			if caras.is_empty():
				continue
			var centro := (Vector2(w) + Vector2(0.5, 0.5)) * S
			if distancia_a_pieza(centro) < 1.15:
				continue
			var mira: Vector2i = caras[0]
			var f := Vector2(mira)
			var fino: bool = not es_muro(w - mira)
			var c: Vector2 = centro if fino else centro + f * (S * 0.5 - 0.6)
			var puesto: bool = _poner(_pieza("cv_pilar_roca", c, mira, 2.5, -0.1), Vector2.ZERO if fino else f)
			if not puesto or distancia_a_pieza(centro) >= 1.15:
				_poner(_pieza("cv_pared_recta", centro, mira, 1.9, -0.1), Vector2.ZERO if fino else f)


## Una segunda fila, alta y por detrás, en el norte y los lados de la arena: la presentación del jefe se recorta contra piedra, no contra el negro.
func _fondo_de_arena() -> void:
	var S: float = Terreno3D.casilla
	var r := Rect2(ARENA)
	# [desde, paso, cuántas, hacia dónde mira]: en casillas, 1,25 por fuera del borde.
	var filas: Array = [
		[Vector2(r.position.x - 0.5, r.position.y - 1.25), Vector2(1.7, 0), 7, Vector2i(0, 1)],
		[Vector2(r.position.x - 1.25, r.position.y - 0.3), Vector2(0, 1.7), 5, Vector2i(1, 0)],
		[Vector2(r.end.x + 1.25, r.position.y - 0.3), Vector2(0, 1.7), 6, Vector2i(-1, 0)],
	]
	for fila in filas:
		for i in fila[2]:
			var q: Vector2 = fila[0] + fila[1] * i
			var w := Vector2i(q.floor())
			var solida: bool = true
			for d in DIRS:
				solida = solida and es_muro(w + d)
			if not solida:
				continue
			var azar: float = _azar(q.x, q.y)
			_poner(_pieza("cv_pared_recta", q * S, fila[3], 3.9 + 0.5 * azar, 0.5, 180.0 if i % 2 == 1 else 0.0))


## Taludes (una de cada 4 o 5 juntas) y repisas con musgo (una de cada 9 o 10): solo en salas, nunca en pasillos ni cerca de un objeto.
func _pie_de_muro(juntas: Array) -> void:
	var S: float = Terreno3D.casilla
	var n: int = 0
	var toca_talud: int = 3
	var toca_repisa: int = 6
	for j in juntas:
		var pie: Vector2 = j[0]
		var f := Vector2(j[1])
		var c := Vector2i(((pie + f * 0.3) / S).floor())
		if not _en_sala(c) or _sobria(c) or es_paso(c) or GALERIA.has_point(c):
			continue
		var libre := true
		for o in objetos:
			if (Vector2(o) - Vector2(c)).length() < 2.0:
				libre = false
		for t in antorchas:
			if pie.distance_to(t[0]) < 2.4:
				libre = false
		for p in puestas:
			if p.mano and pie.distance_to(Vector2(p.x, p.z) * S) < 2.2:
				libre = false
		if not libre:
			continue
		n += 1
		var azar: float = _azar(pie.x, pie.y, 9)
		if n >= toca_repisa and j[1] != Vector2i(0, -1):
			toca_repisa = n + 9 + int(azar * 2.0)
			_poner(_pieza("cv_repisa_musgo", pie - f * 0.2, j[1], 1.6 + 0.2 * azar, 1.4 + 0.25 * azar), f)
		elif n >= toca_talud:
			toca_talud = n + 4 + int(azar * 2.0)
			_poner(_pieza("cv_talud", pie - f * 0.15, j[1], 0.8 + 0.3 * azar, -0.14, lerpf(-14.0, 14.0, azar)), f)


## Las antorchas de pared quedan pegadas a la piedra: la pieza que tienen detrás se adelanta o se mete hasta que su cara llega a ellas.
func _ajustar_antorchas() -> void:
	var S: float = Terreno3D.casilla
	for t in antorchas:
		var pos: Vector2 = t[0]
		var f: Vector2 = t[1]
		var lado := Vector2(-f.y, f.x)
		var mejor: int = -1
		var cara := -1.0e9
		for i in puestas.size():
			var p: Dictionary = puestas[i]
			if p.id == "cv_talud" or p.id == "cv_repisa_musgo":
				continue
			if pos.distance_to(Vector2(p.x, p.z) * S) > 4.0:
				continue
			for w in puntos(p):
				if absf((w - pos).dot(lado)) < 0.3 and absf((w - pos).dot(f)) < 1.6 and (w - pos).dot(f) > cara:
					cara = (w - pos).dot(f)
					mejor = i
		if mejor < 0:
			continue
		# La trasera de la antorcha está unas 0,15 u por detrás de su centro.
		var mover: float = -0.1 - cara
		if absf(mover) > 0.08:
			var p: Dictionary = puestas[mejor]
			p.x = float(p.x) + f.x * mover / S
			p.z = float(p.z) + f.y * mover / S


# ---------------------------------------------------------------------------------------------------------------------
#  Montar
# ---------------------------------------------------------------------------------------------------------------------

func _montar_pieza(p: Dictionary) -> void:
	if _nodo_de_pieza(p):
		_asentar(p)

func _nodo_de_pieza(p: Dictionary) -> bool:
	var id: String = p.id
	var vis: Node3D = Pieza3D.crear_visual(id)
	if vis == null:
		push_warning("MurosPiezas: falta el modelo de %s" % id)
		return false
	var S: float = Terreno3D.casilla
	var nodo := Node3D.new()
	nodo.name = "%s_%d" % [id, raiz.get_child_count()]
	raiz.add_child(nodo)
	nodo.add_child(vis)
	nodo.position = Vector3(float(p.x) * S, Terreno3D.alto_suelo + float(p.y), float(p.z) * S)
	nodo.rotation.y = deg_to_rad(float(p.giro))
	nodo.scale = Vector3.ONE * (float(p.alto) / float(Pieza3D.MEDIDA[id]))
	var sur: bool = p.mira == Vector2i(0, -1) and id != "cv_vagoneta"
	for h in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		var m: Material = _material_de(mi, id)
		if m != null:
			mi.material_override = _del_sur(m) if sur else m
		mi.set_layer_mask_value(CAPA_MUROS, true)
		if sur or SIN_SOMBRA.has(id):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.nodo = nodo
	return true


## ¿Es `c` un muro de una sola casilla, con suelo a los dos lados?
func es_tabique(c: Vector2i) -> bool:
	return es_muro(c) and [Vector2i(0, 1), Vector2i(1, 0)].any(func(d): return not es_muro(c + d) and not es_muro(c - d))


## ¿Es `c` suelo de pasillo (una casilla de ancho, con sus recodos)? Lo es si no entra en ningún cuadrado de 2 × 2 de suelo.
func es_pasillo(c: Vector2i) -> bool:
	if es_muro(c):
		return false
	for d in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		if not es_muro(c + d) and not es_muro(c + Vector2i(d.x, 0)) and not es_muro(c + Vector2i(0, d.y)):
			return false
	return true


## ¿Solo da a pasillos? Mira el suelo bajo su planta y el que la toca de lado.
func solo_pasillo(c: AABB) -> bool:
	var S: float = Terreno3D.casilla
	var ini := Vector2i((Vector2(c.position.x + 0.5, c.position.z + 0.5) / S).floor())
	var fin := Vector2i((Vector2(c.end.x - 0.5, c.end.z - 0.5) / S).floor())
	var hay := false
	for y in range(ini.y, fin.y + 1):
		for x in range(ini.x, fin.x + 1):
			for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if es_muro(q):
					continue
				if not es_pasillo(q):
					return false
				hay = true
	return hay


func casilla_de(p: Dictionary) -> Vector2i:
	return Vector2i(Vector2(float(p.x), float(p.z)).floor())


## La colada del tesoro está en un tabique: hundida salía cortada, así que se queda entera.
func es_exenta(p: Dictionary) -> bool:
	return EXENTAS.has(p.id) or (p.id == "cv_colada" and es_tabique(casilla_de(p)))


## Cuánto sobra de una pieza de coronación `tope` para que, vista desde el otro lado de un suelo a `dist` u, no tape más de `tapa`.
func _sobra_de_vista(tope: float, dist: float, tapa: float, azar: float) -> float:
	return 0.0 if dist == INF else maxf(0.0, tope - ((dist + tapa) * PICADO + azar))


## Cuánto baja la pieza: `fija` (se aplica al montarla y no cambia nunca), `atras` (lo único que se mueve: solo las paredes de fondo y solo con
## la cámara girada más de 100°) y `oscuro`. Regla única, sin tablas por sala; la cámara de salida mira al norte:
##  - suelo al norte (el lado de la cámara): baja lo que hace falta para no taparlo;
##  - suelo al este o al oeste: se queda a ALTO_PASILLO (o lo que permita la vista, si está más lejos);
##  - suelo solo al sur (pared de fondo): entera, y se hunde con la cámara al norte.
func bajada(p: Dictionary) -> Dictionary:
	var r: Dictionary = {"fija": 0.0, "atras": 0.0, "oscuro": 0.0}
	if es_exenta(p) or (p.get("jamba", false) and (p.mira as Vector2i).x != 0):
		return r                          # las jambas de los lados no se bajan: cierran el muro que se rompe
	var tapa: float = TAPA_TABIQUE if es_tabique(casilla_de(p)) else TAPA
	var c: AABB = caja(p.nodo)
	var tope: float = c.end.y - Terreno3D.alto_suelo
	# Un pelín distinto en cada una, siempre igual: que la coronación baja no salga a regla.
	var azar: float = (_azar(p.x, p.z, 17) - 0.5) * 0.2
	var norte: float = _sobra_de_vista(tope, distancia_a_suelo(c, Vector2i(0, -1)), tapa, azar)
	# Los lados se miran desde un poco dentro del muro: una pared de fondo que asoma sobre su suelo no tiene suelo al lado.
	var detras := AABB(c.position - Vector3(p.mira.x, 0.0, p.mira.y) * 0.5, c.size)
	var al_lado: float = minf(distancia_a_suelo(detras, Vector2i(1, 0)), distancia_a_suelo(detras, Vector2i(-1, 0)))
	var alto_lado: float = ALTO_PASILLO + azar
	var lado: float = 0.0
	if al_lado < INF:
		lado = maxf(0.0, tope - maxf(alto_lado, (al_lado + tapa) * PICADO + azar))
	if solo_pasillo(c):
		lado = maxf(lado, tope - alto_lado)
	r.fija = maxf(norte, lado)
	r.oscuro = smoothstep(0.1, 0.9, norte)
	if r.fija <= 0.05:
		r.atras = _sobra_de_vista(tope, distancia_a_suelo(c, Vector2i(0, 1)), tapa, azar)
	return r


func _asentar(p: Dictionary) -> void:
	var nodo: Node3D = p.nodo
	# Al bajar, lo que queda a la vista es la parte alta, más metida en el muro que el pie: se adelanta hasta donde llegaba el pie.
	# Cuánto, se calcula una vez y se guarda con el plan (mirar vértice a vértice que no invada el suelo cuesta).
	if not p.has("avance"):
		p.avance = _adelanto(p)
	nodo.position += p.avance as Vector3
	var b: Dictionary = bajada(p)
	p.merge(b, true)
	nodo.position.y -= float(b.fija)
	for m in nodo.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).set_instance_shader_parameter("hundir_atras", b.atras)
		(m as MeshInstance3D).set_instance_shader_parameter("oscuro_fijo", b.oscuro)
		(m as MeshInstance3D).extra_cull_margin = b.atras

## El adelanto de una pieza: lo que pide `_avance`, recortado hasta que, ya bajada, no se meta en el suelo más de lo permitido.
func _adelanto(p: Dictionary) -> Vector3:
	var fija: float = bajada(p).fija
	if fija <= ADELANTA_DESDE:
		return Vector3.ZERO
	var nodo: Node3D = p.nodo
	var sitio: Vector3 = nodo.position
	var r: Vector3 = _avance(p, fija)
	for intento in 5:
		if r == Vector3.ZERO:
			break
		nodo.position = sitio + r
		nodo.position.y -= float(bajada(p).fija)
		if invasion(nodo, 0, 2) <= 0.43 and invasion(nodo, 1, 2) <= 0.23 and invasion(nodo, 2, 2) <= 0.04:
			break
		r = r * 0.8 if intento < 4 else Vector3.ZERO
	nodo.position = sitio
	return r


## Cuánto hay que acercar a la sala una pieza que va a bajar `fija` para que su parte visible llegue donde llegaba su pie. Se mira por la cara
## de la pieza y, en esquinas y puntas, también por los lados que tocan suelo.
func _avance(p: Dictionary, fija: float) -> Vector3:
	var c: AABB = caja(p.nodo)
	var s: float = (p.nodo as Node3D).scale.y
	var y0: float = float(p.y)
	var r := Vector3.ZERO
	for d in DIRS:
		if d == -p.mira or (d != p.mira and distancia_a_suelo(c, d) > 0.5):
			continue
		var perfil: Dictionary = _perfil(p, d)
		var pie: float = _frente(perfil, -y0 / s, (PIE_VISTO - y0) / s)
		var visto: float = _frente(perfil, (fija - y0) / s, (fija + PIE_VISTO - y0) / s)
		if pie > -INF and visto > -INF:
			r += Vector3(d.x, 0.0, d.y) * clampf((pie - visto) * s, 0.0, AVANCE_MAX)
	return r


## Lo que asoma el modelo hacia `d` a cada altura (en sus medidas, sin escala): tramo de altura -> máximo. Se calcula una vez por modelo y giro.
func _perfil(p: Dictionary, d: Vector2i) -> Dictionary:
	var nodo: Node3D = p.nodo
	var local: Vector3 = nodo.global_transform.basis.orthonormalized().inverse() * Vector3(d.x, 0.0, d.y)
	var clave := [p.id, Vector3i((local * 20.0).round())]
	if not _perfiles.has(clave):
		var r: Dictionary = {}
		for h in nodo.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = h
			var xf: Transform3D = nodo.global_transform.affine_inverse() * mi.global_transform
			for i in mi.mesh.get_surface_count():
				var verts: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				for k in range(0, verts.size(), maxi(1, verts.size() / 6000)):
					var v: Vector3 = xf * verts[k]
					var tramo: int = floori(v.y / TRAMO_PERFIL)
					r[tramo] = maxf(float(r.get(tramo, -INF)), v.dot(local))
		_perfiles[clave] = r
	return _perfiles[clave]


func _frente(perfil: Dictionary, desde: float, hasta: float) -> float:
	var r: float = -INF
	for tramo in range(floori(desde / TRAMO_PERFIL), floori(hasta / TRAMO_PERFIL) + 1):
		r = maxf(r, float(perfil.get(tramo, -INF)))
	return r


## Distancia (u) al primer suelo en la dirección `d`, mirada en todo el ancho de la pieza (centro y los dos extremos); INF si no hay
## en MIRAR casillas. Un extremo que ya cae fuera del muro no cuenta: es el canto de un muro de lado, no suelo que quede detrás.
func distancia_a_suelo(c: AABB, d: Vector2i) -> float:
	var S: float = Terreno3D.casilla
	var centro := Vector2(c.get_center().x, c.get_center().z)
	var lado := Vector2(absf(d.y), absf(d.x))
	var medio: float = 0.4 * (c.size.x * lado.x + c.size.z * lado.y)
	var mejor: float = INF
	for k in [0.0, -1.0, 1.0]:
		var q: Vector2 = centro + lado * medio * k
		var casilla := Vector2i((q / S).floor())
		if not es_muro(casilla):
			if k == 0.0:
				return 0.0
			continue
		for paso in MIRAR + 1:
			casilla += d
			var borde: Vector2 = (Vector2(casilla) + Vector2(0.5, 0.5) - Vector2(d) * 0.5) * S
			var dist: float = (borde - q).dot(Vector2(d))
			if dist > MIRAR * S:
				break
			if not es_muro(casilla):
				mejor = minf(mejor, dist)
				break
	return mejor


func _material_de(mi: MeshInstance3D, id: String) -> Material:
	if _materiales.has(id):
		return _materiales[id]
	var base: BaseMaterial3D = mi.get_active_material(0) as BaseMaterial3D
	if base == null:
		return null
	var m := _material(base.albedo_texture, base.normal_texture)
	if id in ["cv_pared_recta", "cv_pilar_roca", "cv_rincon", "cv_talud", "cv_repisa_musgo", "cv_pilar_trisquel"]:
		m.set_shader_parameter("vetas", 0.6)
	if id == "cv_colada":
		# Piedra crema mojada: la crema se queda cálida y sus vetas se acercan a un crema tostado medio; la roca de su base, gris como las demás.
		m.set_shader_parameter("umbral_calida", Vector2(0.03, 0.1))
		m.set_shader_parameter("igualar", 0.55)
		m.set_shader_parameter("brillo_crema", 0.74)
		m.set_shader_parameter("relieve", 0.5)
		m.set_shader_parameter("relleno", 0.05)
		m.set_shader_parameter("rugosidad", 0.5)
	if id == "cv_vagoneta" or id == "cv_portico_mina":
		m.set_shader_parameter("calido", 0.35)                  # madera y hierro: se quedan como son
	_materiales[id] = m
	return m


func _del_sur(m: ShaderMaterial) -> ShaderMaterial:
	if not _materiales.has(m):
		var copia: ShaderMaterial = m.duplicate()
		copia.set_shader_parameter("relleno", RELLENO_SUR)
		copia.set_shader_parameter("claridad", CLARIDAD_SUR)
		_materiales[m] = copia
	return _materiales[m]


## Los materiales de las piezas (la captura les quita el hundido en sus vistas propias).
func materiales() -> Array:
	return _materiales.values()


func _material(color: Texture2D, normal: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("t_color", color)
	m.set_shader_parameter("t_normal", normal)
	m.set_shader_parameter("y_suelo", Terreno3D.alto_suelo)
	for k in MAT_PIEZAS:
		m.set_shader_parameter(k, MAT_PIEZAS[k])
	return m


# ---------------------------------------------------------------------------------------------------------------------
#  Los muros que se rompen: encajados en la roca
# ---------------------------------------------------------------------------------------------------------------------

## Una jamba a cada lado (donde haya roca) de cada muro que se rompe: un pilar de los nuestros que mira al paso, de toda la hondura del muro,
## que asoma JAMBA_ASOMA sobre él y se queda cuando se rompe.
func _jambas() -> void:
	var S: float = Terreno3D.casilla
	for c in rompibles:
		var a := Vector2i(1, 0) if es_muro(c + Vector2i(1, 0)) or es_muro(c + Vector2i(-1, 0)) else Vector2i(0, 1)
		for lado in [a, -a]:
			if not es_muro(c + lado):
				continue
			var mira: Vector2i = -lado
			var p := _pieza("cv_pilar_roca", (Vector2(c) + Vector2(0.5, 0.5)) * S, mira, ALTO_PASILLO + JAMBA_SOBRE, -0.05)
			p["jamba"] = true
			# La cara: desde el borde de la casilla, lo que la roca de al lado entra en ella más lo que la jamba asoma.
			var cara: Vector2 = (Vector2(c) + Vector2(0.5, 0.5) + Vector2(lado) * (0.5 - CARA_ROCA - JAMBA_ASOMA / S)) * S
			var pts: PackedVector2Array = puntos(p)
			var frente: float = -INF
			for q in pts:
				frente = maxf(frente, (q - Vector2(p.x, p.z) * S).dot(Vector2(mira)))
			var centro: Vector2 = cara - Vector2(mira) * frente
			if mira.x != 0:
				p.x = centro.x / S
			else:
				p.z = centro.y / S
			puestas.append(p)
			_apuntar_huella(puestas.size() - 1)


## El canto de los sillares y el pie de las jambas son irregulares y entre los dos se colaba la luz: por dentro, a media hondura del muro, un
## tajo de la roca de fondo que arranca en la cara de la roca de al lado y se mete en ella. Queda detrás de la jamba y no pasa de la altura del muro.
func _cerrar_canto(c: Vector2i, alto: float) -> void:
	var S: float = Terreno3D.casilla
	var a := Vector2i(1, 0) if es_muro(c + Vector2i(1, 0)) or es_muro(c + Vector2i(-1, 0)) else Vector2i(0, 1)
	var centro := Vector3((c.x + 0.5) * S, Terreno3D.alto_suelo, (c.y + 0.5) * S)
	for lado in [a, -a]:
		if es_muro(c + lado):
			_doble_pared(centro, Vector3(lado.x, 0, lado.y), Vector3(absi(lado.y), 0, absi(lado.x)), CIERRE_DESDE, alto, alto - 0.1)


## Dos paredes espalda con espalda que arrancan a `desde` u del centro hacia `fuera`: cada cara del muro (a un lado y otro de `eje`) enseña la
## cara buena de una (la de atrás del modelo, que sobresale por igual), y donde una se mete hacia dentro está la otra. Con `cara`, las dos caras
## quedan a esas u del centro (detrás de un marco). Devuelve sus nodos.
func _doble_pared(centro: Vector3, fuera: Vector3, eje: Vector3, desde: float, alto: float, tope: float, cara: float = INF) -> Array:
	var r: Array = []
	for sentido in [-1, 1]:
		var p := _pieza("cv_pared_recta", Vector2(centro.x, centro.z), Vector2i(int(eje.x) * sentido, int(eje.z) * sentido), alto, -0.05)
		if not _nodo_de_pieza(p):
			continue
		var nodo: Node3D = p.nodo
		var hacia_cara: Vector3 = eje * -sentido
		var dentro: float = INF
		var asoma: float = -INF
		for m in _mallas_de(nodo, Transform3D(Basis(), centro)):
			for v in (m[1] as Mesh).get_faces():
				var q: Vector3 = (m[0] as Transform3D) * v
				if q.y > 0.1 and q.y < tope:
					dentro = minf(dentro, q.dot(fuera))
				asoma = maxf(asoma, q.dot(hacia_cara))
		nodo.position += fuera * (desde - dentro)
		if cara < INF:
			nodo.position += hacia_cara * (cara - asoma)
		r.append(nodo)
	return r

## La altura de la roca que tiene al lado: la mediana de las paredes y pilares pegados a su casilla.
func alto_de_vecinas(c: Vector2i) -> float:
	var altos: Array = []
	for p in puestas:
		if p.nodo == null or p.get("jamba", false) or not (p.id in ["cv_pared_recta", "cv_pilar_roca"]):
			continue
		if Vector2(float(p.x) - c.x - 0.5, float(p.z) - c.y - 0.5).length() > 1.8:
			continue
		altos.append(caja(p.nodo).end.y - Terreno3D.alto_suelo)
	if altos.is_empty():
		return ALTO_PASILLO
	altos.sort()
	return clampf(altos[altos.size() / 2], ALTO_MURO_MIN, ALTO_MURO_MAX)


## El modelo de cada muro que se rompe de este nivel: escala uniforme hasta la altura de la roca (lo que sobra de ancho se mete en ella) y
## el gris de las piezas, con el pie oscurecido. Todo por cambios: con X vuelve el de antes.
func _vestir_rompibles(lugar: Node) -> void:
	muros_vestidos.clear()
	for n in get_tree().get_nodes_in_group("muro_agrietado3d"):
		if not lugar.is_ancestor_of(n) or not rompibles.has(n.celda) or n.modelo_id != ROMPIBLE or n._cuerpo == null:
			continue
		var cuerpo: Node3D = n._cuerpo
		var mallas: Array = cuerpo.find_children("*", "MeshInstance3D", true, false)
		if mallas.is_empty():
			continue
		var c: AABB = caja(cuerpo)
		var alto: float = alto_de_vecinas(n.celda)
		var k: float = alto / maxf(c.end.y - n.global_position.y, 0.1) * cuerpo.scale.x
		_cambio(cuerpo, "scale", Vector3.ONE * k)
		muros_vestidos.append([n, alto, k])
		if _negro == null:
			var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
			img.fill(Color.BLACK)
			_negro = ImageTexture.create_from_image(img)
		var mi: MeshInstance3D = mallas[0]
		var abajo: float = mi.get_aabb().position.y
		var por_u: float = mi.global_transform.basis.get_scale().y / cuerpo.scale.x * k
		for m in n._mats_modelo:
			_cambio(m, "shader_parameter/color", MURO_TINTE_DE.get(n.celda, MURO_TINTE))
			var tex: Texture2D = m.get_shader_parameter("tex_albedo")
			_cambio(m, "shader_parameter/tex_albedo", _sin_color(tex))
			_cambio(m, "shader_parameter/disolver_color", MURO_BORDE)       # al deshacerse, polvo de piedra y no brasa naranja
			_cambio(m, "shader_parameter/disolver_energia", 0.5)
			_cambio(m, "shader_parameter/contacto_suelo", _negro)
			_cambio(m, "shader_parameter/contacto_altura", Vector2(abajo, abajo + 0.8 / por_u))
			_cambio(m, "shader_parameter/fuerza_contacto", 1.0 - float(MAT_PIEZAS["pie"]))
		_cerrar_canto(n.celda, alto)
		if not n.roto.is_connected(_cascotes_grises):
			n.roto.connect(_cascotes_grises.bind(n))


## La textura de los sillares casi sin color (la claridad de cada piedra y las juntas oscuras se quedan). Una vez por textura.
func _sin_color(tex: Texture2D) -> Texture2D:
	if not _grises.has(tex):
		var img: Image = tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		img.adjust_bcs(1.0, 1.0, MURO_COLOR)
		img.generate_mipmaps()
		_grises[tex] = ImageTexture.create_from_image(img)
	return _grises[tex]


## Los cascotes salen del color pardo de siempre (Capacidades3D): los de este muro, del gris de la roca.
func _cascotes_grises(muro: Node3D) -> void:
	if not nuevos:
		return
	var gris: Color = MAT_PIEZAS["gris_calido"]
	for rb in get_tree().get_nodes_in_group("cascote"):
		if (rb as Node3D).global_position.distance_to(muro.global_position) > 2.5:
			continue
		for mi in rb.find_children("*", "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
			if m != null:
				m.albedo_color = gris * (m.albedo_color.v / 0.46) * 0.8


# ---------------------------------------------------------------------------------------------------------------------
#  Las puertas y la reja: roca a los lados
# ---------------------------------------------------------------------------------------------------------------------

## Las mallas de `parte` (sin la sombra de contacto), cada una con su transformación respecto a `base`.
func _mallas_de(parte: Node3D, base: Transform3D) -> Array:
	var r: Array = []
	var todas: Array = parte.find_children("*", "MeshInstance3D", true, false)
	if parte is MeshInstance3D:
		todas.append(parte)
	for h in todas:
		var mi: MeshInstance3D = h
		if mi.mesh == null or mi.mesh is QuadMesh or mi.mesh is PlaneMesh or String(mi.name) == "sombra_contacto":
			continue
		r.append([base.affine_inverse() * mi.global_transform, mi.mesh])
	return r


func _vestir_puertas(lugar: Node) -> void:
	jambas_puertas.clear()
	var S: float = Terreno3D.casilla
	for n in lugar.find_children("*", "Node3D", true, false):
		if not (n.has_method("_poner_madera") and puertas.has(n.celda)) or n._losa == null:
			continue
		var c: Vector2i = n.celda
		var a := Vector2i(1, 0) if es_muro(c + Vector2i(1, 0)) or es_muro(c + Vector2i(-1, 0)) else Vector2i(0, 1)
		var lado := Vector3(a.x, 0, a.y)
		var eje := Vector3(a.y, 0, a.x)
		var centro := Vector3((c.x + 0.5) * S, Terreno3D.alto_suelo, (c.y + 0.5) * S)
		var en_centro := Transform3D(Basis(), centro)
		var losa: Node3D = n._losa
		# La hoja, en su sitio de CERRADA: el nivel puede cargar con la puerta ya abierta.
		var baja: float = losa.position.y - float(n._y0)
		var hoja: Array = _mallas_de(losa, en_centro)
		var marco: Node = n.find_child("marco", true, false)
		var con_marco: bool = marco != null and (marco as Node3D).is_visible_in_tree()
		var borde: float = 0.0
		var tope: float = 0.0
		var solido := TriangleMesh.new()
		var caras := PackedVector3Array()
		for m in hoja:
			var tf: Transform3D = (m[0] as Transform3D).translated(Vector3(0, -baja, 0))
			for v in (m[1] as Mesh).get_faces():
				var q: Vector3 = tf * v
				caras.append(q)
				tope = maxf(tope, q.y)
				if not con_marco:
					borde = maxf(borde, absf(q.dot(lado)))
		# Con marco de piedra (la reja), el canto es irregular: se mete hasta lo más estrecho que tiene a la altura del cuerpo, por detrás de su cara.
		var bordes: Dictionary = {-1: borde, 1: borde}
		if con_marco:
			var piedra := PackedVector3Array()
			for m in _mallas_de(marco as Node3D, en_centro):
				for v in (m[1] as Mesh).get_faces():
					piedra.append((m[0] as Transform3D) * v)
			var tm := TriangleMesh.new()
			tm.create_from_faces(piedra)
			for sgn in [-1, 1]:
				bordes[sgn] = _canto_de(tm, lado * sgn, eje)
			borde = minf(bordes[-1], bordes[1])
		if caras.is_empty() or borde < 0.2:
			continue
		solido.create_from_faces(caras)
		var alto: float = maxf(alto_de_vecinas(c), tope + 0.11)
		var d: Dictionary = {"puerta": n, "celda": c, "lado": lado, "eje": eje, "borde": borde, "bordes": bordes, "alto": alto, "tope": tope,
			"con_marco": con_marco, "marco": marco, "nodos": [], "caras": {}, "circulos": [], "arco": null, "y0": float(n._y0)}
		for sgn in [-1, 1]:
			if es_muro(c + a * sgn):
				_jamba_de_puerta(d, centro, sgn)
		if not con_marco:
			_relleno_de_arco(d, centro, solido)
		jambas_puertas.append(d)


## Hasta dónde llega la piedra del marco hacia `fuera` donde más estrecho es, entre el suelo y la altura de la cabeza.
func _canto_de(tm: TriangleMesh, fuera: Vector3, eje: Vector3) -> float:
	var canto: float = INF
	var y: float = 0.15
	while y < 1.8:
		var s: float = Terreno3D.casilla * 0.5
		while s > 0.3:
			var o: Vector3 = fuera * s + Vector3(0, y, 0)
			if not tm.intersect_segment(o - eje * 0.8, o + eje * 0.8).is_empty():
				canto = minf(canto, s)
				break
			s -= 0.02
		y += 0.1
	return canto if canto < INF else 0.0


## La jamba de una puerta: dos paredes espalda con espalda cuyo punto que más asoma queda PUERTA_METE detrás del canto; por dentro, un tajo de
## roca de fondo, bajo y retirado del paso, que solo tapa rendijas. Su cuerpo (círculos que solo frenan a la jugadora) sale de lo que se ve.
func _jamba_de_puerta(d: Dictionary, centro: Vector3, sgn: int) -> void:
	var S: float = Terreno3D.casilla
	var fuera: Vector3 = (d.lado as Vector3) * sgn
	var eje: Vector3 = d.eje
	var borde: float = d.bordes[sgn]
	var paredes: Array = _doble_pared(centro, fuera, eje, borde - PUERTA_METE, d.alto, d.tope, PUERTA_CARA if d.con_marco else INF)
	(d.nodos as Array).append_array(paredes)
	d.caras[sgn] = paredes
	var de_la_jamba: Array = []
	# El tajo no va en un arco de piedra ancho (la del jefe): allí la roca se monta sobre el arco y el tajo quedaba tan afuera que asomaba tras la
	# roca que la cámara desvanece.
	if not (d.con_marco and borde > 0.7):
		var tajo := BoxMesh.new()
		var desde: float = borde + PUERTA_CIERRE_RETIRA
		var largo: float = S * 0.6 - desde
		tajo.size = Vector3(largo if fuera.x != 0.0 else PUERTA_CIERRE_HONDO, float(d.tope) - PUERTA_CIERRE_BAJA, largo if fuera.z != 0.0 else PUERTA_CIERRE_HONDO)
		var mi := _roca_de_relleno(tajo, "CierrePuerta_%d_%d_%d" % [d.celda.x, d.celda.y, sgn + 1])
		mi.position = centro + fuera * (desde + largo * 0.5) + Vector3(0, tajo.size.y * 0.5 - 0.02, 0)
		(d.nodos as Array).append(mi)
		de_la_jamba = _mallas_de_una(mi, Transform3D(Basis(), centro))
	# El cuerpo: por cada franja a lo hondo del paso, desde la primera piedra que se ve a la altura del cuerpo hasta la pared. El marco de piedra
	# (la reja) cuenta: si no, entre la roca y el hueco quedaría un poste que se atraviesa.
	for nodo in paredes:
		de_la_jamba.append_array(_mallas_de(nodo, Transform3D(Basis(), centro)))
	if d.con_marco:
		de_la_jamba.append_array(_mallas_de(d.marco, Transform3D(Basis(), centro)))
	var visto: TriangleMesh = _malla_junta(de_la_jamba, S * 1.4)
	var hondo: float = -S * 0.5
	while hondo <= S * 0.5:
		var cara: float = INF
		for y in [0.25, 0.55, 0.85, 1.15]:
			var o: Vector3 = eje * hondo + Vector3(0, y, 0)
			var toca: Dictionary = visto.intersect_segment(o, o + fuera * S * 0.65)
			if not toca.is_empty():
				cara = minf(cara, (toca.position as Vector3).dot(fuera))
		if cara < S * 0.5:
			var s: float = maxf(cara, PUERTA_PASO_MIN * 0.5) + PUERTA_BOLA
			while s < S * 0.5 + PUERTA_BOLA:
				var q: Vector3 = centro + eje * hondo + fuera * s
				(d.circulos as Array).append(Vector3(q.x, q.z, PUERTA_BOLA))
				s += 0.18
		hondo += 0.115


## Las mallas en una sola, en unidades del juego y solo lo que queda a menos de `radio` en planta. Los rayos van contra esta y no contra cada
## malla en sus medidas: las de Meshy vienen diminutas y `TriangleMesh` se salta sus triángulos.
func _malla_junta(mallas: Array, radio: float) -> TriangleMesh:
	var caras := PackedVector3Array()
	for m in mallas:
		var tf: Transform3D = m[0]
		var todas: PackedVector3Array = (m[1] as Mesh).get_faces()
		for i in range(0, todas.size(), 3):
			var a: Vector3 = tf * todas[i]
			if absf(a.x) < radio and absf(a.z) < radio and a.y < 2.6:
				caras.append(a)
				caras.append(tf * todas[i + 1])
				caras.append(tf * todas[i + 2])
	var tm := TriangleMesh.new()
	tm.create_from_faces(caras)
	return tm


func _mallas_de_una(mi: MeshInstance3D, base: Transform3D) -> Array:
	return [[base.affine_inverse() * mi.global_transform, mi.mesh]]


func _roca_de_relleno(malla: Mesh, nombre: String) -> MeshInstance3D:
	# El fondo de las rendijas de las puertas va en sombra: a la luz de las piezas se leía como un tabique liso.
	if _mat_hueco == null:
		_mat_hueco = _material_de_fondo()
		_mat_hueco.set_shader_parameter("claridad", PUERTA_SOMBRA)
		_mat_hueco.set_shader_parameter("relleno", PUERTA_SOMBRA * 0.3)
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = malla
	mi.material_override = _mat_hueco
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_layer_mask_value(CAPA_MUROS, true)
	raiz.add_child(mi)
	return mi


## Lo que la hoja redondeada deja ver por las esquinas de arriba: roca fina dentro del grueso de la hoja, que BAJA con ella (no queda dintel).
func _relleno_de_arco(d: Dictionary, centro: Vector3, hoja: TriangleMesh) -> void:
	var lado: Vector3 = d.lado
	var eje: Vector3 = d.eje
	var borde: float = d.borde
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fila: float = 0.04
	var hay: bool = false
	var y: float = fila * 0.5
	while y < float(d.tope):
		for sgn in [-1.0, 1.0]:
			var s: float = borde - 0.01
			while s > 0.05:
				var o: Vector3 = lado * sgn * s + Vector3(0, y, 0)
				if not hoja.intersect_segment(o - eje, o + eje).is_empty():
					break
				s -= 0.02
			if s < borde - 0.04:
				var b := BoxMesh.new()
				var desde: float = maxf(s - 0.035, 0.0)
				var ancho: float = borde + 0.03 - desde
				b.size = Vector3(ancho if lado.x != 0.0 else 0.02, fila, ancho if lado.z != 0.0 else 0.02)
				st.append_from(b, 0, Transform3D(Basis(), lado * sgn * (desde + ancho * 0.5) + Vector3(0, y, 0)))
				hay = true
		y += fila
	if not hay:
		return
	# Delante del relleno, la roca: un recorte de la cara de la propia jamba, corrido hasta la esquina (sin escalar nada) y con la forma justa de
	# lo que la hoja deja libre, así que no le tapa nada. Todo va junto y baja con ella.
	var arco := Node3D.new()
	arco.name = "ArcoPuerta_%d_%d" % [d.celda.x, d.celda.y]
	raiz.add_child(arco)
	var relleno := _roca_de_relleno(st.commit(), "ArcoFondo_%d_%d" % [d.celda.x, d.celda.y])
	relleno.reparent(arco, false)
	for sgn in d.caras:
		var paredes: Array = d.caras[sgn]
		for i in paredes.size():
			_recorte_de_esquina(arco, paredes[i], d, centro, hoja, sgn, eje * (1.0 if i == 0 else -1.0))
	arco.position = centro
	d.arco = arco
	(d.nodos as Array).append(arco)


## Los triángulos de la cara de `pared` que mira a `hacia`, corridos PUERTA_CORRE u hacia el centro del paso y hasta el plano de la hoja, y de
## ellos solo los que caen en la esquina que la hoja deja libre.
func _recorte_de_esquina(arco: Node3D, pared: Node3D, d: Dictionary, centro: Vector3, hoja: TriangleMesh, sgn: int, hacia: Vector3) -> void:
	var fuera: Vector3 = (d.lado as Vector3) * sgn
	var eje: Vector3 = d.eje
	for h in pared.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		var tf: Transform3D = Transform3D(Basis(), centro).affine_inverse() * mi.global_transform
		var datos: Array = mi.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
		var hondo: float = 0.0                        # dónde queda la cara: lo que más asoma
		for v in vertices:
			hondo = maxf(hondo, (tf * v).dot(hacia))
		var corre: Vector3 = fuera * -PUERTA_CORRE + hacia * (PUERTA_RELIEVE - hondo)
		var quedan := PackedInt32Array()
		var libre: Dictionary = {}                    # por altura, hasta dónde llega la hoja
		for i in range(0, indices.size(), 3):
			var a: Vector3 = tf * vertices[indices[i]]
			var b: Vector3 = tf * vertices[indices[i + 1]]
			var c: Vector3 = tf * vertices[indices[i + 2]]
			var medio: Vector3 = (a + b + c) / 3.0 + corre
			var s: float = medio.dot(fuera)
			if medio.y > float(d.tope) - 0.01 or medio.y < float(d.tope) * 0.55 or s < 0.02 or s > float(d.borde) + 0.04:
				continue
			if medio.dot(hacia) < -0.06:              # la otra cara de la pared: no entra
				continue
			var fila: int = int(medio.y / 0.02)
			if not libre.has(fila):
				var x: float = float(d.borde)
				while x > 0.0 and hoja.intersect_segment(fuera * x + Vector3(0, fila * 0.02, 0) - eje, fuera * x + Vector3(0, fila * 0.02, 0) + eje).is_empty():
					x -= 0.01
				libre[fila] = x
			if s > float(libre[fila]) + 0.005:
				quedan.append_array(PackedInt32Array([indices[i], indices[i + 1], indices[i + 2]]))
		if quedan.is_empty():
			continue
		datos[Mesh.ARRAY_INDEX] = quedan
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
		var trozo := MeshInstance3D.new()
		trozo.name = "EsquinaRoca"
		trozo.mesh = malla
		trozo.material_override = mi.material_override
		trozo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trozo.set_layer_mask_value(CAPA_MUROS, true)
		arco.add_child(trozo)
		trozo.transform = tf.translated(corre)


## El cuerpo de las jambas va y viene con la roca (con X no queda ninguna pared invisible). Son `Terreno3D.jambas`: solo frenan a la jugadora.
func _poner_cuerpos(si: bool) -> void:
	if si == _circulos_puestos:
		return
	_circulos_puestos = si
	for d in jambas_puertas:
		for circulo in d.circulos:
			var q := Vector3(circulo.x, 0.0, circulo.y)
			var alcance: float = circulo.z + Terreno3D.MARGEN_HUELLA
			var vistas: Dictionary = {}
			for dx: float in [-alcance, alcance]:
				for dz: float in [-alcance, alcance]:
					var cel: Vector2i = Terreno3D.celda_de(q + Vector3(dx, 0.0, dz))
					if vistas.has(cel):
						continue
					vistas[cel] = true
					if si:
						if not Terreno3D.jambas.has(cel):
							Terreno3D.jambas[cel] = []
						(Terreno3D.jambas[cel] as Array).append(circulo)
					elif Terreno3D.jambas.has(cel):
						(Terreno3D.jambas[cel] as Array).erase(circulo)
						if (Terreno3D.jambas[cel] as Array).is_empty():
							Terreno3D.jambas.erase(cel)


func _exit_tree() -> void:
	_poner_cuerpos(false)


func _process(_delta: float) -> void:
	for d in jambas_puertas:
		var arco: Node3D = d.arco
		if arco != null and is_instance_valid(d.puerta) and d.puerta._losa != null:
			arco.position.y = Terreno3D.alto_suelo + d.puerta._losa.position.y - float(d.y0)


# ---------------------------------------------------------------------------------------------------------------------
#  La roca de fondo: cierra las juntas entre piezas y lo que queda detrás de ellas. Nace en 0 en el borde del suelo.
# ---------------------------------------------------------------------------------------------------------------------

const PIE := 0.56                              ## alto (u) del pie de roca que queda siempre a lo largo del borde del suelo
const FONDO_DESDE := 0.25                       ## casillas dentro del muro desde donde sube la roca de fondo: detrás de las piezas hundidas
const PIE_DESDE := 0.1
const MUESTRAS := 3                            ## cuadros por lado de casilla junto al suelo; lejos, uno

func _relleno_de_roca() -> void:
	var mat := _material_de_fondo()
	if not de_cache:
		_mallas_de_fondo()
	for i in fondo_mallas.size():
		var mi := MeshInstance3D.new()
		mi.name = "RocaDeFondo_%d" % i
		mi.mesh = fondo_mallas[i]
		mi.set_layer_mask_value(CAPA_MUROS, true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = mat
		raiz.add_child(mi)


func _mallas_de_fondo() -> void:
	fondo_mallas = []
	var ruido := FastNoiseLite.new()
	ruido.seed = 3112
	ruido.frequency = 0.3
	ruido.fractal_octaves = 3
	var vertices: Dictionary = {}                  ## punto de la rejilla -> [Vector3, sombra]; compartido entre casillas y trozos
	var trozos: Dictionary = {}                    ## Vector2i -> [PackedVector3Array, normales, colores, tangentes]
	for c in _fondo:
		var k := Vector2i(c.x / TROZO, c.y / TROZO)
		if not trozos.has(k):
			trozos[k] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedFloat32Array()]
		var t: Array = trozos[k]
		for j in MUESTRAS:                          # todas igual de finas: entre finas y bastas se abren rendijas
			for i in MUESTRAS:
				var q: Array = []
				for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var g: Vector2i = c * MUESTRAS + Vector2i(i, j) + d
					if not vertices.has(g):
						vertices[g] = _vertice_roca(Vector2(g) / MUESTRAS, ruido)
					q.append(vertices[g])
				for tri in [[0, 1, 2], [0, 2, 3]]:
					var a: Vector3 = q[tri[0]][0]
					var b: Vector3 = q[tri[1]][0]
					var e: Vector3 = q[tri[2]][0]
					if maxf(a.y, maxf(b.y, e.y)) < Terreno3D.alto_suelo - 0.02:
						continue
					var nor: Vector3 = (e - a).cross(b - a).normalized()
					# Cada cara con su tono (más clara la que mira arriba, y un poco al azar): sin luces, así se siguen viendo las piedras.
					var faceta: float = (0.62 + 0.38 * clampf(absf(nor.y), 0.0, 1.0)) * (0.82 + 0.18 * _azar(a.x + e.x, a.z + b.z))
					var tan: Vector3 = Vector3.RIGHT.slide(nor).normalized() if absf(nor.x) < 0.9 else Vector3.BACK.slide(nor).normalized()
					for v in tri:
						t[0].append(q[v][0])
						t[1].append(nor)
						var s: float = q[v][1] * faceta
						t[2].append(Color(s, s, s))
						t[3].append_array(PackedFloat32Array([tan.x, tan.y, tan.z, 1.0]))
	for k in trozos:
		var t: Array = trozos[k]
		if (t[0] as PackedVector3Array).is_empty():
			continue
		var datos: Array = []
		datos.resize(Mesh.ARRAY_MAX)
		datos[Mesh.ARRAY_VERTEX] = t[0]
		datos[Mesh.ARRAY_NORMAL] = t[1]
		datos[Mesh.ARRAY_COLOR] = t[2]
		datos[Mesh.ARRAY_TANGENT] = t[3]
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
		fondo_mallas.append(malla)


## La roca de fondo va más oscura que las piezas, y más aún al pie: clara, asoma entre ellas como un papel y junto a los pasillos parece suelo.
## La pared alta de la arena (`alta`) no: es el fondo de la presentación del Xigantón.
func _material_de_fondo(alta: bool = false) -> ShaderMaterial:
	const LADO := 256
	var grano := FastNoiseLite.new()
	grano.seed = 918
	grano.noise_type = FastNoiseLite.TYPE_CELLULAR     # lajas de canto recto, como la piedra de las piezas
	grano.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	grano.frequency = 0.035
	grano.fractal_octaves = 3
	var color := grano.get_seamless_image(LADO, LADO)
	color.convert(Image.FORMAT_RGB8)
	var base := Color("78716a")
	var bytes := color.get_data()
	for i in range(0, bytes.size(), 3):
		var v: float = 0.82 + 0.36 * bytes[i] / 255.0
		bytes[i] = mini(255, int(base.r8 * v))
		bytes[i + 1] = mini(255, int(base.g8 * v))
		bytes[i + 2] = mini(255, int(base.b8 * v))
	color.set_data(LADO, LADO, false, Image.FORMAT_RGB8, bytes)
	color.generate_mipmaps()
	grano.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB      # y sus juntas hundidas
	var normal := grano.get_seamless_image(LADO, LADO)
	normal.bump_map_to_normal_map(14.0)
	normal.generate_mipmaps()
	var mat := _material(ImageTexture.create_from_image(color), ImageTexture.create_from_image(normal))
	mat.set_shader_parameter("triplanar", 0.22)
	mat.set_shader_parameter("relieve", 0.6)
	mat.set_shader_parameter("claridad", 0.62 if alta else 0.44)
	mat.set_shader_parameter("relleno", 0.16 if alta else 0.24)          # las masas anchas no reciben luz: sin esto son un negro liso
	mat.set_shader_parameter("pie", 1.0 if alta else 0.4)
	return mat


## [posición, cuánto se apaga] del vértice de la rejilla en `p` (casillas).
func _vertice_roca(p: Vector2, ruido: FastNoiseLite) -> Array:
	var S: float = Terreno3D.casilla
	var c := Vector2i(p.floor())
	var d2 := 9.0
	for z in range(c.y - 3, c.y + 4):
		for x in range(c.x - 3, c.x + 4):
			if not es_muro(Vector2i(x, z)):
				var d: float = (p - Vector2(x + 0.5, z + 0.5)).abs().max(Vector2(0.5, 0.5)).distance_squared_to(Vector2(0.5, 0.5))
				d2 = minf(d2, d)
	var d: float = sqrt(d2)
	var n: float = ruido.get_noise_2d(p.x * S, p.y * S)
	var tope: float = 1.5 + 0.35 * n                                      # por debajo de la coronación de las piezas
	# Alrededor de la arena del Xigantón la roca sube, como la pared de antes: es el fondo de su presentación. Al sur (la cámara), menos.
	var arena := Rect2(ARENA)
	var lejos_arena: float = p.distance_to(p.clamp(arena.position, arena.end))
	if lejos_arena < 5.0:
		var alta: float = 2.2 + 0.6 * n if p.y > arena.end.y else 4.0 + 1.3 * n
		tope = lerpf(tope, alta, smoothstep(0.55, 1.6, d) * (1.0 - smoothstep(4.0, 5.0, lejos_arena)))
	var aspero: float = 1.0 + 0.08 * ruido.get_noise_2d(p.x * S * 2.9, p.y * S * 2.9)
	# La roca de fondo no se mueve nunca: se hace ya a la altura que, mirada desde cualquier lado, tapa como mucho TAPA u de suelo.
	var h: float = minf(tope * smoothstep(FONDO_DESDE, 0.85 + 0.3 * n, d) * aspero, (d * S + TAPA) * PICADO)
	# El pie: pegado al borde del suelo y subiendo deprisa, para que el muro se lea como muro aunque las piezas estén hundidas.
	h = maxf(h, (PIE + 0.09 * n) * smoothstep(PIE_DESDE, PIE_DESDE + 0.35, d) * aspero)
	var desvio := Vector2(ruido.get_noise_2d(p.y * S * 2.3, p.x * S), ruido.get_noise_2d(p.x * S, p.y * S * 2.3)) * 0.1 * smoothstep(0.1, 0.5, d)
	p += desvio
	# Lejos del suelo se apaga, como el fondo de la cueva de antes.
	return [Vector3(p.x * S, Terreno3D.alto_suelo - 0.06 + h, p.y * S), 1.0 - 0.62 * smoothstep(0.35, 1.8, d)]


# ---------------------------------------------------------------------------------------------------------------------
#  Lo de antes que se esconde con los muros nuevos
# ---------------------------------------------------------------------------------------------------------------------

## ¿Este punto del mundo cae en una casilla `#` a ANILLO casillas o menos del suelo?
func en_anillo(p: Vector3) -> bool:
	return _anillo.has(Vector2i(int(floor(p.x / Terreno3D.casilla)), int(floor(p.z / Terreno3D.casilla))))


func _cambio(obj: Object, propiedad: String, valor: Variant) -> void:
	cambios.append([obj, propiedad, obj.get(propiedad), valor])


func _apuntar_lo_de_antes(lugar: Node, pas: Node) -> void:
	var vistos: Dictionary = {}
	# Rocas de muro (cada malla, por la posición de su pieza).
	if lugar.get("_pc_lab") != null:
		for mi in lugar._pc_lab._paredes:
			if not is_instance_valid(mi):
				continue
			var pieza: Node = mi
			while pieza.get_parent() != null and pieza.scene_file_path.is_empty():
				pieza = pieza.get_parent()
			if pieza is Node3D and en_anillo((pieza as Node3D).global_position):
				vistos[mi] = true
				_cambio(mi, "visible", false)
	# Atrezo de roca y matas metidos en esas casillas.
	for grupo in lugar.get_children():
		if grupo != lugar.get("_props") and not String(grupo.name).begins_with("Lab_"):
			continue
		for n in grupo.get_children():
			if not n is Node3D or vistos.has(n) or not en_anillo((n as Node3D).global_position):
				continue
			var de: String = (n.scene_file_path.get_file() if not n.scene_file_path.is_empty() else String(n.name)).to_lower()
			if de.begins_with("@"):
				for h in n.find_children("*", "Node3D", true, false):
					if not h.scene_file_path.is_empty():
						de = h.scene_file_path.get_file().to_lower()
						break
			if SE_ESCONDE.any(func(k): return de.contains(k)):
				_cambio(n, "visible", false)
	if pas != null:
		# Bancos de piedra y jambas del pasadizo. El nodo no: el pasadizo le pone `visible` cada fotograma.
		for a in pas.anclas:
			_solo_plantas(a[0] as Node3D)
		# La pared alta de la arena del Xigantón se queda como fondo de la presentación: en gris cálido y algo más atrás que la roca nueva.
		for h in pas.find_children("ParedContinuaXiganton", "MeshInstance3D", true, false):
			var centro: Vector2 = Rect2(ARENA).get_center() * Terreno3D.casilla
			var medio := Vector3(centro.x, 0.0, centro.y)
			var lejos := Transform3D(Basis.from_scale(Vector3(1.05, 1.0, 1.05)), medio - medio * Vector3(1.05, 1.0, 1.05))
			var alta := _material_de_fondo(true)
			alta.set_shader_parameter("radial", 1.0)
			alta.set_shader_parameter("radial_centro", centro)
			var S: float = Terreno3D.casilla
			for i in PASOS_ARENA.size():
				var r := Rect2(PASOS_ARENA[i])
				alta.set_shader_parameter(["paso_a", "paso_b"][i], Vector4(r.position.x * S, r.position.y * S, r.end.x * S, r.end.y * S))
			_cambio(h, "material_override", alta)
			_cambio(h, "transform", lejos * (h as MeshInstance3D).transform)
	_filtrar_lotes(lugar)
	_cambiar_rocas_altas(lugar)
	# La cámara no tiene nada que esquivar en estos muros y sus cuerpos de antes la hacían saltar.
	if "anti_pared" in lugar:
		_cambio(lugar, "anti_pared", false)


## Las rocas azules altas sueltas en mitad del suelo: se esconde su malla (el cuerpo no se toca) y en su sitio va un pilar bajo, fijo, que
## cubre la planta de ese cuerpo sin pasarse más de una décima por lado.
func _cambiar_rocas_altas(lugar: Node) -> void:
	sueltas.clear()
	var S: float = Terreno3D.casilla
	for h in lugar.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		if is_ancestor_of(mi) or mi.mesh == null or mi.mesh.get_surface_count() == 0 or not _es_azul(mi.get_active_material(0)):
			continue
		var c: AABB = mi.global_transform * mi.mesh.get_aabb()
		if c.end.y - Terreno3D.alto_suelo <= ROCA_ALTA or not mi.is_visible_in_tree() or es_muro(Vector2i((Vector2(c.get_center().x, c.get_center().z) / S).floor())):
			continue
		var pieza: Node = mi
		while pieza.get_parent() != lugar and pieza.find_children("*", "CollisionShape3D", true, false).is_empty():
			pieza = pieza.get_parent()
		var cuerpo := AABB()
		var primera := true
		for f in pieza.find_children("*", "CollisionShape3D", true, false):
			var forma: CollisionShape3D = f
			var b: AABB = forma.global_transform * forma.shape.get_debug_mesh().get_aabb()
			cuerpo = b if primera else cuerpo.merge(b)
			primera = false
		if primera or cuerpo.size.x > S or cuerpo.size.z > S:
			continue                                 # sin cuerpo propio no hay planta que cubrir
		_cambio(mi, "visible", false)
		var planta: Rect2 = _planta("cv_pilar_roca")
		var k: float = minf((cuerpo.size.x + 0.2) / planta.size.x, (cuerpo.size.z + 0.2) / planta.size.y)
		var centro := Vector2(cuerpo.get_center().x, cuerpo.get_center().z) - planta.get_center() * k
		var p := _pieza("cv_pilar_roca", centro, Vector2i(0, 1), k * float(Pieza3D.MEDIDA["cv_pilar_roca"]))
		if _nodo_de_pieza(p):
			_que_no_se_abra(p.nodo)
		sueltas.append(p)


## El pilar de en medio del suelo no se abre nunca con la oclusión (se veía hueco por dentro): la jugadora ya se silueta detrás.
func _que_no_se_abra(nodo: Node3D) -> void:
	for h in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		var m := mi.get_active_material(0) as ShaderMaterial
		if m != null:
			var fijo: ShaderMaterial = m.duplicate()
			fijo.set_shader_parameter("pie_visible", 100.0)
			mi.material_override = fijo


## De un banco o una jamba del pasadizo se esconde la piedra; sus plantas se quedan si tienen dónde apoyarse (el suelo o la roca nueva).
func _solo_plantas(banco: Node3D) -> void:
	for h in banco.find_children("*", "GeometryInstance3D", true, false):
		var mi := h as MeshInstance3D
		var sm: ShaderMaterial = null if mi == null else mi.material_override as ShaderMaterial
		if mi != null and sm != null and sm.shader.code.contains("VERTEX.x += .018*COLOR.a"):
			if _mata >= matas_mallas.size():
				matas_mallas.append(_hojas_apoyadas(mi, banco))
			_cambio(mi, "mesh", matas_mallas[_mata])
			_mata += 1
		elif mi == null or not _queda(mi):
			_cambio(h, "visible", false)


func _queda(mi: MeshInstance3D) -> bool:
	if _piedra >= matas_quedan.size():
		matas_quedan.append(_es_mata(mi))
	_piedra += 1
	return matas_quedan[_piedra - 1]


func _apuntar_lo_pendiente() -> void:
	var n: int = _sin_apuntar
	_sin_apuntar = 0
	for i in n:
		_apuntar_huella(i)


func _es_mata(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return false
	var m := mi.get_active_material(0) as BaseMaterial3D
	if m == null or m.albedo_texture == null:
		return false
	var nombre: String = m.albedo_texture.resource_path.get_file()
	if nombre.contains("roca"):
		return false
	return mi.global_position.y < Terreno3D.alto_suelo + 0.35 or _apoyada(Vector2(mi.global_position.x, mi.global_position.z))


## Las hojas de un banco, bajadas a donde se apoyen: sin la piedra, cada mata (triángulos unidos por sus puntas) cae hasta el suelo.
func _hojas_apoyadas(mi: MeshInstance3D, banco: Node3D) -> ArrayMesh:
	var datos: Array = mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var indices: Variant = datos[Mesh.ARRAY_INDEX]
	var total: int = (indices as PackedInt32Array).size() if indices != null else v.size()
	var xf := Transform3D(Basis(Vector3.UP, banco.rotation.y), banco.position) * mi.transform
	var grupo: Array = []                              # union-find sobre las puntas, juntando las que están a menos de 4 cm
	grupo.resize(v.size())
	var clave: Dictionary = {}
	for i in v.size():
		grupo[i] = i
		var k := Vector3i((v[i] / 0.04).round())
		if clave.has(k):
			_unir(grupo, i, clave[k])
		else:
			clave[k] = i
	for i in range(0, total - 2, 3):
		var a: int = i if indices == null else indices[i]
		_unir(grupo, a, i + 1 if indices == null else indices[i + 1])
		_unir(grupo, a, i + 2 if indices == null else indices[i + 2])
	var bajo: Dictionary = {}                          # mata -> altura de su punto más bajo sobre el suelo
	for i in v.size():
		var r: int = _raiz_de(grupo, i)
		bajo[r] = minf(bajo.get(r, 1.0e9), (xf * v[i]).y - Terreno3D.alto_suelo)
	var nv := v.duplicate()
	var arriba: Vector3 = xf.basis.inverse() * Vector3.UP
	for i in v.size():
		var h: float = bajo[_raiz_de(grupo, i)]
		if h > 0.04:
			nv[i] -= arriba * (h - 0.01)
	var nuevos_datos: Array = datos.duplicate()
	nuevos_datos[Mesh.ARRAY_VERTEX] = nv
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, nuevos_datos)
	return malla


func _raiz_de(grupo: Array, i: int) -> int:
	while grupo[i] != i:
		i = grupo[i]
	return i


func _unir(grupo: Array, a: int, b: int) -> void:
	var ra: int = _raiz_de(grupo, a)
	var rb: int = _raiz_de(grupo, b)
	if ra != rb:
		grupo[rb] = ra


## Las masas y el zócalo del piloto van en lotes que abarcan toda la cueva: cada lote se cambia por una copia sin las instancias de las casillas de muro.
func _filtrar_lotes(lugar: Node) -> void:
	var propias: Array = []                        # [Transform3D, Mesh] de la vagoneta y del arco de mina de antes
	var lotes: Dictionary = lugar.get("_v4_lotes") if lugar.get("_v4_lotes") != null else {}
	for ruta in [VIEJA_VAGONETA, VIEJO_ARCO]:
		if not lotes.has(ruta):
			continue
		var esc: Node = (load(ruta) as PackedScene).instantiate()
		for h in esc.find_children("*", "MeshInstance3D", true, false):
			var rel := Transform3D.IDENTITY
			var n: Node = h
			while n != null and n != esc:
				if n is Node3D:
					rel = (n as Node3D).transform * rel
				n = n.get_parent()
			for xf in lotes[ruta][0]:
				propias.append([xf * rel, (h as MeshInstance3D).mesh])
		esc.free()
	for h in lugar.find_children("*", "MultiMeshInstance3D", true, false):
		var lote: MultiMeshInstance3D = h
		var ruta_nodo: String = str(lugar.get_path_to(lote))
		if not ruta_nodo.begins_with("VestidoPiloto") or "Sombra" in ruta_nodo or lote.multimesh == null:
			continue
		var mm: MultiMesh = lote.multimesh
		var queda_en_muro: bool = false
		var mat: Material = lote.material_override
		if mat == null and mm.mesh.get_surface_count() > 0:
			mat = mm.mesh.surface_get_material(0)
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture != null:
			var nombre: String = (mat as BaseMaterial3D).albedo_texture.resource_path.get_file()
			queda_en_muro = LOTE_SE_QUEDA.any(func(k): return nombre.contains(k))
		var quedan: Array[Transform3D] = []
		for i in mm.instance_count:
			var xf: Transform3D = mm.get_instance_transform(i)
			var fuera: bool = not queda_en_muro and en_anillo(lote.global_transform * xf.origin)
			for p in propias:
				if mm.mesh.get_aabb().is_equal_approx((p[1] as Mesh).get_aabb()) and xf.origin.distance_to((p[0] as Transform3D).origin) < 0.05:
					fuera = true
			if not fuera:
				quedan.append(xf)
		if quedan.size() == mm.instance_count:
			continue
		var copia := MultiMesh.new()
		copia.transform_format = MultiMesh.TRANSFORM_3D
		copia.mesh = mm.mesh
		copia.instance_count = quedan.size()
		for i in quedan.size():
			copia.set_instance_transform(i, quedan[i])
		_cambio(lote, "multimesh", copia)


# ---------------------------------------------------------------------------------------------------------------------
#  Gris cálido en las rocas azules que se quedan
# ---------------------------------------------------------------------------------------------------------------------

func _tintar_rocas(lugar: Node) -> void:
	var escondidas: Dictionary = {}
	for c in cambios:
		if c[1] == "visible" or c[1] == "material_override":      # escondida, o ya con material nuevo (la pared de la arena)
			escondidas[c[0]] = true
	for h in lugar.find_children("*", "GeometryInstance3D", true, false):
		if is_ancestor_of(h) or escondidas.has(h):
			continue
		var puesto: Material = (h as GeometryInstance3D).material_override
		var mesh: Mesh = null
		if h is MeshInstance3D:
			mesh = (h as MeshInstance3D).mesh
		elif h is MultiMeshInstance3D and (h as MultiMeshInstance3D).multimesh != null:
			mesh = (h as MultiMeshInstance3D).multimesh.mesh
		if puesto != null:
			var copia: Material = _copia_nueva(puesto)
			if copia != null:
				_quitar_veladura(h, puesto)
				_cambio(h, "material_override", copia)
			continue
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var m: Material = (h as MeshInstance3D).get_active_material(s) if h is MeshInstance3D else mesh.surface_get_material(s)
			var copia: Material = _copia_nueva(m)
			if copia == null:
				continue
			_quitar_veladura(h, m)
			if h is MeshInstance3D:
				_cambio(h, "surface_material_override/%d" % s, copia)
			elif mesh.get_surface_count() == 1:
				_cambio(h, "material_override", copia)


## El azul lo pone sobre todo la veladura de color que la cueva echa encima de las rocas (`material_overlay`): fuera.
func _quitar_veladura(h: Node, m: Material) -> void:
	if _es_azul(m) and (h as GeometryInstance3D).material_overlay is BaseMaterial3D:
		_cambio(h, "material_overlay", null)


func _es_azul(m: Material) -> bool:
	var sm := m as ShaderMaterial
	if sm == null or sm.shader == null:
		return false
	var tex: Variant = sm.get_shader_parameter("tex_albedo")
	if not tex is Texture2D:
		return false
	var nombre: String = (tex as Texture2D).resource_path.get_file()
	return ROCAS_AZULES.any(func(k): return nombre.contains(k))


## La copia de un material de antes que se usa con los muros nuevos; null si no necesita ninguna. Dos cosas:
## · gris cálido en las rocas azules (el tono no es gris en el albedo: la niebla de la cueva suma azul verdoso y en pantalla queda gris);
## · sin el aplastado del pasadizo (la línea de CORTE que baja los vértices según dónde está la cámara: se veía comprimir la roca al
##   andar). Su erosión, que es fija, se queda.
func _copia_nueva(m: Material) -> Material:
	var sm := m as ShaderMaterial
	if sm == null or sm.shader == null:
		return null
	var azul: bool = _es_azul(sm)
	if not azul and not sm.shader.code.contains(MARCA_APLASTA):
		return null
	if _tintados.has(sm):
		return _tintados[sm]
	var clave: Array = [sm.shader, azul]
	if not _codigos.has(clave):
		var sh := Shader.new()
		var codigo: String = sm.shader.code
		var en: int = codigo.find(MARCA_APLASTA)
		while en >= 0:
			var ini: int = codigo.rfind("\n", en) + 1
			codigo = codigo.erase(ini, codigo.find("\n", en) + 1 - ini)
			en = codigo.find(MARCA_APLASTA)
		if azul:
			var fin: int = codigo.rfind("}", codigo.find("void light()"))          # el cierre de fragment()
			codigo = codigo.insert(fin, """
	{ // gris cálido de las rocas sueltas
		vec3 tg_mundo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec2 tg_p = tg_mundo.xz / tinte_casilla;
		float tg_f = 1.0 - smoothstep(1.0, tinte_fundido, distance(tg_p, clamp(tg_p, tinte_galeria.xy, tinte_galeria.zw)));
		vec3 tg_s = sqrt(ALBEDO);
		float tg_musgo = smoothstep(0.005, 0.07, tg_s.g - max(tg_s.r * 0.99, tg_s.b));
		vec3 tg_tono = vec3(1.50, 0.91, 0.60);
		vec3 tg_gris = dot(ALBEDO, vec3(0.2126, 0.7152, 0.0722)) * tg_tono * tinte_claridad;
		ALBEDO = mix(ALBEDO, tg_gris, tg_f * tinte_calido * (1.0 - tg_musgo));
	}
""")
			codigo = codigo.insert(codigo.find("void fragment()"), "uniform vec4 tinte_galeria; uniform float tinte_casilla; uniform float tinte_fundido; uniform float tinte_calido; uniform float tinte_claridad;\n")
		sh.code = codigo
		_codigos[clave] = sh
	var copia := ShaderMaterial.new()
	copia.shader = _codigos[clave]
	for u in sm.shader.get_shader_uniform_list():
		var v: Variant = sm.get_shader_parameter(u.name)
		if v != null:
			copia.set_shader_parameter(u.name, v)
	if azul:
		copia.set_shader_parameter("tinte_galeria", Vector4(0, 0, ANCHO, ALTO))
		copia.set_shader_parameter("tinte_casilla", Terreno3D.casilla)
		copia.set_shader_parameter("tinte_fundido", 2.0)
		copia.set_shader_parameter("tinte_calido", TINTE_CALIDO)
		copia.set_shader_parameter("tinte_claridad", TINTE_CLARIDAD)
		copia.set_shader_parameter("rampa_sombra", TINTE_RAMPA)
	copia.render_priority = sm.render_priority
	copia.next_pass = sm.next_pass
	_tintados[sm] = copia
	return copia

# ---------------------------------------------------------------------------------------------------------------------
#  Medidas (las usan la prueba y la captura)
# ---------------------------------------------------------------------------------------------------------------------

## Cuánto (u) se mete la pieza en el suelo pisable, a la altura del cuerpo (de 0,1 a 1,6 u sobre el suelo), medido sobre sus vértices.
## `solo`: 0 todo el suelo, 1 solo pasos de una casilla, 2 solo casillas con objeto. `paso`: un vértice de cada `paso`.
func invasion(nodo: Node3D, solo: int = 0, paso: int = 1) -> float:
	var S: float = Terreno3D.casilla
	var peor := 0.0
	for h in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		var xf: Transform3D = mi.global_transform
		for s in mi.mesh.get_surface_count():
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for i in range(0, verts.size(), paso):
				var w: Vector3 = xf * verts[i]
				var alto: float = w.y - Terreno3D.alto_suelo
				if alto < 0.1 or alto > 1.6:
					continue
				var p := Vector2(w.x, w.z) / S
				var c := Vector2i(p.floor())
				if es_muro(c) or (solo == 1 and not es_paso(c)) or (solo == 2 and not objetos.has(c)):
					continue
				var d := 9.0
				for z in range(c.y - 1, c.y + 2):
					for x in range(c.x - 1, c.x + 2):
						if es_muro(Vector2i(x, z)):
							d = minf(d, (p - Vector2(x + 0.5, z + 0.5)).abs().max(Vector2(0.5, 0.5)).distance_to(Vector2(0.5, 0.5)))
				peor = maxf(peor, d * S)
	return peor


## Caja en el mundo de la pieza.
func caja(nodo: Node3D) -> AABB:
	var r := AABB()
	var primera := true
	for h in nodo.find_children("*", "MeshInstance3D", true, false):
		var c: AABB = (h as MeshInstance3D).global_transform * (h as MeshInstance3D).get_aabb()
		r = c if primera else r.merge(c)
		primera = false
	return r

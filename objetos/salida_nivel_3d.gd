class_name SalidaNivel3D
extends Node3D

## SALIDA A OTRO NIVEL (mapas abiertos al estilo EoW, 23/10). Una o varias casillas que, al pisarlas (o al pulsar E estando cerca, `modo=usar`), cargan otro nivel y dejan a la jugadora en
## una ENTRADA con nombre de ese nivel (`Niveles.ir_a`). La otra mitad es `EntradaNivel3D` (más abajo, en este mismo archivo).
##
## Se coloca desde un mapa con (escenas/puzle.gd):
##   ; pieza <id> salida <x> <y> a=<Nivel>:<entrada> [celdas=<lista>] [modo=pisar|usar] [marca=si|no]
## `celdas` = las casillas que cuentan como salida (por defecto la propia x,y: una puerta ancha puede ser un rectángulo `celdas=4,18..6,18`). `marca=no` quita la losa tenue del suelo.
##
## NO SE DISPARA AL APARECER. Una salida nace DESARMADA y se arma cuando la jugadora no está en ninguna de sus casillas: llegar a una entrada que está junto a una salida no te devuelve
## al instante, y salir de una zona de salida y volver a pisarla sí. `modo=usar` no necesita armarse: la tecla E es una orden clara.
## Si el nivel de destino no existe todavía, avisa en pantalla y en consola (`Niveles.ir_a`), se vuelve a desarmar y no rompe nada.

signal usada(destino: String)

const MODO_PISAR: String = "pisar"
const MODO_USAR: String = "usar"
const CADA: float = 0.1
const ALCANCE_USAR: float = 3.0               ## u: a cuánto del centro de una casilla de salida vale E (la casilla mide 2,3)
const COLOR_MARCA: Color = Color(0.75, 0.92, 1.0, 0.16)
const ALTO_MARCA: float = 0.03
const AVISO_COLOR: Color = Color(1.0, 0.85, 0.6)
## 25/12/2026: la salida se marca con cosas del mundo: en las ruinas, una losa de umbral; en los demás biomas, un milladoiro a un lado del paso.
const UMBRAL: String = "res://arte/gondemunde/go_umbral.glb"
const MILLADOIRO: String = "res://arte/bosque03/bq_milladoiro.glb"
const HUNDE_UMBRAL: float = -0.015
const MILLADOIRO_AL_BORDE: float = 0.38         ## fracción de casilla del centro al milladoiro

var celdas: Array = []
var destino: String = ""
var modo: String = MODO_PISAR
var armada: bool = false
var veces: int = 0                             ## cuántas veces se ha disparado (las pruebas)
var _mundo: Node = null
var _t: float = 0.0
var _marca: bool = true
var rotulo: String = ""
var alcance: float = ALCANCE_USAR               ## u: a cuánto vale E en ESTA salida (`alcance=` en el mapa; 22/12: una trampilla junto a un cofre no puede robarle la E)


func preparar(p_celdas: Array, p_destino: String, p_modo: String, p_marca: bool, p_mundo: Node) -> void:
	celdas = p_celdas
	destino = p_destino
	modo = p_modo
	_marca = p_marca
	_mundo = p_mundo
	position = Terreno3D.centro_de(celdas[0] as Vector2i, Terreno3D.y_pies(celdas[0] as Vector2i))


func _ready() -> void:
	add_to_group("salida_nivel")
	Niveles.precargar(Niveles.partir(destino)[0] if not Niveles.partir(destino).is_empty() else "", _mundo)
	if _marca:
		_poner_marca()
	if rotulo!="":
		var texto := Label3D.new()
		texto.text=rotulo.replace("_"," ")
		texto.font_size=32
		texto.pixel_size=0.007
		texto.position.y=2.1
		texto.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		add_child(texto)


## Marca cada casilla de salida (sin colisión): se ve por dónde se sale sin tapar el suelo.
func _poner_marca() -> void:
	if Pulsador3D.modelo_por_defecto == "ruinas":
		if ResourceLoader.exists(UMBRAL):
			_poner_umbrales()
			return
	elif ResourceLoader.exists(MILLADOIRO):
		_poner_milladoiros()
		return
	_poner_losas()


## El eje que CRUZA el paso (a lo ancho): el de la fila de casillas si hay varias. Con una sola, se sale hacia donde el suelo se acaba antes: el paso es el eje más DESIGUAL
## (mucho suelo por un lado, poco por el otro) y, a igualdad, el más largo (un pasillo).
func _cruce() -> Vector2i:
	var a: Vector2i = celdas[0]
	for c in celdas:
		if (c as Vector2i).y != a.y:
			return Vector2i(0, 1)
		if (c as Vector2i).x != a.x:
			return Vector2i(1, 0)
	var puntos: Array = []
	for d in [Vector2i(1, 0), Vector2i(0, 1)]:
		var ida: int = _libre_seguido(a, d)
		var vuelta: int = _libre_seguido(a, -d)
		puntos.append(absi(ida - vuelta) * 100 + ida + vuelta)
	return Vector2i(1, 0) if int(puntos[1]) >= int(puntos[0]) else Vector2i(0, 1)


func _es_suelo(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and Terreno3D.letra_de(c) != "#" and Terreno3D.letra_de(c) != " " and not Terreno3D.bloqueada(c)


func _libre_seguido(desde: Vector2i, d: Vector2i) -> int:
	var n: int = 0
	while n < 6 and _es_suelo(desde + d * (n + 1)):
		n += 1
	return n


func _suelo_local(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c)) - position


## El umbral, con su lado largo (X del modelo) cruzando el paso.
func _poner_umbrales() -> void:
	var cruce: Vector2i = _cruce()
	for c in celdas:
		var m: Node3D = (load(UMBRAL) as PackedScene).instantiate() as Node3D
		m.name = "marca_%d_%d" % [(c as Vector2i).x, (c as Vector2i).y]
		m.position = _suelo_local(c as Vector2i) + Vector3(0.0, -HUNDE_UMBRAL, 0.0)
		m.rotation.y = 0.0 if cruce.x != 0 else PI * 0.5
		add_child(m)


## Un milladoiro en cada extremo de la fila de casillas, por fuera del paso; con una sola casilla, uno, en el lado que ya esté cerrado.
func _poner_milladoiros() -> void:
	var cruce: Vector2i = _cruce()
	var primera: Vector2i = celdas[0]
	var ultima: Vector2i = celdas[0]
	for c in celdas:
		var v: Vector2i = c
		if v.x * cruce.x + v.y * cruce.y < primera.x * cruce.x + primera.y * cruce.y:
			primera = v
		if v.x * cruce.x + v.y * cruce.y > ultima.x * cruce.x + ultima.y * cruce.y:
			ultima = v
	var sitios: Array = [[primera, -cruce], [ultima, cruce]]
	if celdas.size() == 1:
		sitios = [sitios[0] if not _es_suelo(primera - cruce) else sitios[1]]
	for s in sitios:
		var c: Vector2i = s[0]
		var fuera: Vector2i = s[1]
		var m: Node3D = (load(MILLADOIRO) as PackedScene).instantiate() as Node3D
		m.name = "marca_%d_%d" % [c.x, c.y]
		m.position = _suelo_local(c) + Vector3(float(fuera.x), 0.0, float(fuera.y)) * Terreno3D.casilla * MILLADOIRO_AL_BORDE
		m.rotation.y = float((c.x * 3 + c.y * 5) % 8) * PI * 0.25
		add_child(m)


## Sin el modelo: la losa tenue de antes.
func _poner_losas() -> void:
	var lado: float = Terreno3D.casilla * 0.92
	for c in celdas:
		var m := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(lado, lado)
		m.mesh = q
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = COLOR_MARCA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = mat
		m.name = "marca_%d_%d" % [(c as Vector2i).x, (c as Vector2i).y]
		m.position = Terreno3D.centro_de(c as Vector2i, Terreno3D.y_pies(c as Vector2i)) - position + Vector3(0.0, ALTO_MARCA, 0.0)
		add_child(m)


## La casilla de la jugadora (Vector2i(-9999,-9999) si no hay jugadora).
func _celda_jugador() -> Vector2i:
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), _mundo)
	return Terreno3D.celda_de(j.global_position) if j != null else Vector2i(-9999, -9999)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = CADA
	var c: Vector2i = _celda_jugador()
	var dentro: bool = celdas.has(c)
	if not dentro:
		armada = true
		return
	if armada and modo == MODO_PISAR and not _puerta_cerrada(c):
		usar()


## ¿Hay una puerta cerrada en esa casilla? 22/12/2026 (partida de Gondemunde): la reja se roza por su forma, así que arrimada a los barrotes la jugadora ya pisa la casilla;
## con la salida en la misma casilla que la reja (Ruinas_01 `a_transito`, PtCanouroJefe `a_ruinas01`) se cruzaba cerrada.
func _puerta_cerrada(c: Vector2i) -> bool:
	for p in get_tree().get_nodes_in_group("e_puerta"):
		if is_instance_valid(p) and p.get("celda") == c and not bool(p.get("abierta")):
			return true
	return false


func _unhandled_input(ev: InputEvent) -> void:
	if modo != MODO_USAR or not (ev is InputEventKey):
		return
	var k: InputEventKey = ev as InputEventKey
	if not k.pressed or k.echo or not k.is_action("interactuar"):
		return
	if cerca() and usar():
		get_viewport().set_input_as_handled()


## ¿Está la jugadora a tiro de E de alguna casilla de salida?
func cerca() -> bool:
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), _mundo)
	if j == null:
		return false
	for c in celdas:
		if _puerta_cerrada(c as Vector2i):
			continue
		var d: Vector3 = j.global_position - Terreno3D.centro_de(c as Vector2i, j.global_position.y)
		d.y = 0.0
		if d.length() <= alcance:
			return true
	return false


## Dispara la salida (la pisada, E, o una regla/prueba). Devuelve true si el viaje ha empezado; si el nivel no existe, avisa y se desarma.
var requisito: Callable

func usar() -> bool:
	if requisito.is_valid() and not requisito.call():
		armada = false
		return false
	veces += 1
	if Niveles.ir_a(_mundo, destino):
		usada.emit(destino)
		return true
	armada = false
	var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
	if lz != null and lz.has_method("avisar") and not Niveles.en_curso:
		lz.call("avisar", Niveles.TXT_SIN_NIVEL, AVISO_COLOR)
	return false


## El punto de LLEGADA de otro nivel (`; pieza <id> entrada <x> <y> [mira=n|e|s|o]`): el id de la pieza es su nombre. No dibuja ni bloquea nada. Mira hacia `mira` o, si no se dice,
## hacia donde hay más suelo libre seguido (hacia dentro del nivel: la boca de una cueva mira al interior, no a la pared).
class EntradaNivel3D extends Node3D:
	const DIRS: Dictionary = {"n": Vector2i(0, -1), "e": Vector2i(1, 0), "s": Vector2i(0, 1), "o": Vector2i(-1, 0)}
	var nombre: String = ""
	var celda: Vector2i = Vector2i.ZERO
	var mira: String = ""                   ## n|e|s|o, o vacío = hacia dentro

	func preparar(p_celda: Vector2i, p_nombre: String, p_mira: String) -> void:
		celda = p_celda
		nombre = p_nombre
		mira = p_mira
		position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))
		add_to_group("entrada_nivel")

	## La dirección en casillas (n|e|s|o) en la que mira: la pedida o la que tiene más suelo libre delante.
	func dir_celda() -> Vector2i:
		if DIRS.has(mira):
			return DIRS[mira]
		var mejor: Vector2i = DIRS["s"]
		var largo_mejor: int = -1
		for k in ["s", "n", "e", "o"]:
			var d: Vector2i = DIRS[k]
			var largo: int = 0
			var c: Vector2i = celda + d
			while largo < Niveles.LARGO_MAX_MIRADA and Terreno3D.en_mapa(c) and _libre(c):
				largo += 1
				c += d
			if largo > largo_mejor:
				largo_mejor = largo
				mejor = d
		return mejor

	## Esa casilla no es pared ni vacío.
	func _libre(c: Vector2i) -> bool:
		var l: String = Terreno3D.letra_de(c)
		return l != "#" and l != " "

	## La dirección en el mundo (horizontal, unitaria) para `Jugador3D.mirar_hacia`.
	func direccion_mirada() -> Vector3:
		var d: Vector2i = dir_celda()
		var a: Vector3 = Terreno3D.centro_de(celda, 0.0)
		var b: Vector3 = Terreno3D.centro_de(celda + d, 0.0)
		var v := Vector3(b.x - a.x, 0.0, b.z - a.z)
		return v.normalized() if v.length() > 0.001 else Vector3(0.0, 0.0, 1.0)

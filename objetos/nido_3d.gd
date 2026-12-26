class_name Nido3D
extends Area3D

## NIDO (F1 de docs/PLAN_BASE_DATOS.md §3.2, 29/10; pieza nueva de Puzle3D: `; pieza <id> nido <x> <y>`). Un nido en un árbol. El VIENTO lo sacude y suelta una `pluma` al suelo (`reactivos_mapa.tsv`:
## `pluma:1`), como mucho una vez cada `cada_s` (45) s: «rebrota», no es de una sola vez. Con otro elemento no hace nada. Mientras no pasa el tiempo, el viento lo mece pero no cae nada.
##
## 13/12 (Pablo, revisión de reactivos: «Recolectable huevo, ponlos encima de árboles y que al golpearlo en el tronco caigan huevos»): el nido va EN LO ALTO DE UN
## ÁRBOL que trae consigo (bloquea su casilla, como cualquier árbol). Un GOLPE DE TIERRA en el tronco sacude el árbol y caen `huevo:1-2` a la casilla libre del lado
## desde el que se golpeó (`reactivos_mapa.tsv`, fila `nido` / `tierra`), con su propia espera. El viento sigue soltando la pluma.
##
## ASPECTO: primitivas (un cuenco de ramitas) hasta que el Pipeline dibuje la pieza `nido`; si existe `res://arte/piezas/nido.tscn` se enseña ella. No bloquea su casilla.

signal suelta

const ALTO_NIDO: float = 1.4          ## u sobre el suelo (ver Colmena3D.ALTO_COLGADA: a la altura a la que vuelan los hechizos)
const RADIO_HIT: float = 0.7
const T_DEFECTO: float = 45.0            ## s entre dos plumas si la tabla no dice otra cosa
const COLOR_RAMAS: Color = Color(0.45, 0.32, 0.2)
const ARBOL: String = "arbol_redondo"    ## el árbol que lo sostiene (pieza del decorado)
const ALTO_EN_COPA: float = 0.42         ## a qué fracción del alto del árbol se posa el nido (bajo la copa, para que la cámara lo vea)
const FRENTE_EN_COPA: float = 0.30       ## cuánto se adelanta hacia la cámara (+z), en fracción del fondo del árbol: en el centro de la copa no se ve
const ESCALA_EN_ARBOL: float = 1.7       ## el nido, agrandado por igual en los tres ejes: a su tamaño se pierde en un árbol de 4 u
const ALTO_TRONCO: float = 1.0           ## u: centro de la caja de acierto del tronco (por ahí vuelan los hechizos)
const VIAS: Array = ["viento", "tierra", "fuego"]
## 15/12/2026 (idea «el fuego asa los huevos», aceptada por Pablo): el FUEGO quema el nido y caen los huevos ASADOS (`huevo_asado`), si quedaban huevos.
## Un nido da una cosa u otra: quemado, ni tierra ni viento le sacan nada hasta que las aves lo rehacen, y tarda REHACE_FACTOR veces más que tras sacudirlo.
const REHACE_FACTOR: float = 3.0
var quemas: int = 0                      ## veces que ha ardido (las pruebas)
var _quemado_hasta: float = -1.0         ## reloj (s) hasta el que el nido está quemado

var celda: Vector2i = Vector2i.ZERO
var sacudidas: int = 0                   ## veces que soltó una pluma (las pruebas)
var soltado: Array = []                  ## lo último que soltó ([{que, n}])
var caidas: Dictionary = {}              ## vía -> veces que soltó algo por ella (las pruebas)
var _ultima_de: Dictionary = {}          ## vía -> reloj (s) de la última vez que soltó algo por ella
var _visual: Node3D = null
var _arbol: Node3D = null
var _alto_nido: float = ALTO_NIDO
var _frente_nido: float = 0.0


func preparar(p_celda: Vector2i) -> void:
	celda = p_celda
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	add_to_group("nido")
	add_to_group(HechizoVivo.GRUPO_TOCABLE)      # 21/12: el toque y el muro quieto también lo alcanzan
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = RADIO_HIT
	forma.shape = esfera
	forma.position = Vector3(0.0, ALTO_TRONCO, 0.0)
	add_child(forma)
	_poner_arbol()
	_poner_visual()
	Terreno3D.bloquear_celda(celda)


## El árbol que sostiene el nido. Sin la pieza (o sin su modelo) el nido se queda a ALTO_NIDO, como antes.
func _poner_arbol() -> void:
	_arbol = Pieza3D.crear_visual(ARBOL)
	if _arbol == null:
		return
	_arbol.name = "arbol"
	add_child(_arbol)
	var caja: AABB = Pieza3D._caja(_arbol, Transform3D.IDENTITY)
	if caja.size.y > 0.5:
		_alto_nido = caja.position.y + caja.size.y * ALTO_EN_COPA
		_frente_nido = caja.size.z * FRENTE_EN_COPA


func _poner_visual() -> void:
	var ruta: String = "res://arte/piezas/nido.tscn"
	if ResourceLoader.exists(ruta):
		var n: Node3D = (load(ruta) as PackedScene).instantiate() as Node3D
		if n != null:
			n.name = "modelo"
			if _arbol != null:
				n.position = Vector3(0.0, _alto_nido, _frente_nido)      # la pieza trae el nido a ras de suelo
				n.scale = Vector3.ONE * ESCALA_EN_ARBOL
			add_child(n)
			_visual = n
			return
	var raiz := Node3D.new()
	raiz.name = "modelo"
	var cuenco := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 0.32
	es.height = 0.36
	es.radial_segments = 12
	es.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = COLOR_RAMAS
	m.roughness = 0.95
	es.material = m
	cuenco.mesh = es
	cuenco.position = Vector3(0.0, _alto_nido, _frente_nido)
	raiz.add_child(cuenco)
	add_child(raiz)
	_visual = raiz


## --- Contrato con los hechizos ---

## 13/11 (tarea 11): por propiedades: lo sacude el aire (`Materia.sopla`: empuje de un gas). La tierra (empuja pero es sólida) y el agua no.
func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if spell_reacts(rune_data, direccion, hechizo):
		sacudir(-1.0, _via(rune_data, hechizo), direccion)


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	return rune_data != null and VIAS.has(_via(rune_data, hechizo)) and not esta_quemado()


## ¿Está quemado ahora? (`ahora` = reloj en s; -1 = el del motor). Al pasar el plazo el nido vuelve a verse.
func esta_quemado(ahora: float = -1.0) -> bool:
	var t: float = ahora if ahora >= 0.0 else Time.get_ticks_msec() / 1000.0
	if _quemado_hasta < 0.0:
		return false
	if t < _quemado_hasta:
		return true
	_quemado_hasta = -1.0
	if _visual != null:
		_visual.visible = true
	return false


func _via(rune_data: RuneData, hechizo: Hechizo) -> String:
	return Materia.via(Materia.de(hechizo if hechizo != null else rune_data))


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


## El viento lo sacude y cae la pluma; un golpe de tierra sacude el árbol y caen huevos. Suelta lo de esa `via` si pasaron `cada_s` s desde la última vez por ella;
## devuelve lo que cayó ([] si todavía no). `ahora` = reloj en s (-1 = el del motor; las pruebas lo pasan). `direccion` = hacia dónde iba el hechizo: lo que cae va a
## la casilla libre del lado desde el que llegó.
func sacudir(ahora: float = -1.0, via: String = "viento", direccion: Vector3 = Vector3.ZERO) -> Array:
	var t: float = ahora if ahora >= 0.0 else Time.get_ticks_msec() / 1000.0
	if esta_quemado(t):
		soltado = []
		return []
	if via == "fuego":
		return _quemar(t, direccion)
	var fx = preload("res://presentacion/feedback_objeto_3d.gd")
	if is_inside_tree():
		if _visual != null:
			fx.sacudir(_visual, 0.035)
		if _arbol != null and via == "tierra":
			fx.sacudir(_arbol, 0.05)
	var fila: Dictionary = Botin.fila_reactivo("nido", via)
	var espera: float = float(fila.get("cada_s", 0)) if float(fila.get("cada_s", 0)) > 0.0 else T_DEFECTO
	if t - float(_ultima_de.get(via, -1000000.0)) < espera:
		soltado = []
		return []
	_ultima_de[via] = t
	sacudidas += 1
	caidas[via] = int(caidas.get(via, 0)) + 1
	Sfx.play(self, "nido_sacude")      # 6/12 revisión SFX H16: una sacudida, con la misma espera (`cada_s`) que el botín
	soltado = Botin.desde_texto(String(fila.get("botin", "huevo:1" if via == "tierra" else "pluma:1")))
	var padre: Node3D = get_parent() as Node3D
	if padre != null:
		if _visual != null:
			fx.sacudir(_visual, 0.12)
			var centro_visual: Vector3 = global_transform * Pieza3D._caja(_visual, Transform3D.IDENTITY).get_center()
			fx.rafaga(padre, centro_visual, "pluma", Color(0.85, 0.82, 0.68), 3)
		var cae: Vector2i = casilla_de_caida(direccion)
		Botin.soltar(padre, Terreno3D.centro_de(cae, Terreno3D.y_pies(cae)), soltado)
	suelta.emit()
	return soltado


## El fuego quema el nido. Si quedaban huevos (la vía de tierra no está en espera), caen asados; si ya se los habían llevado, arde vacío.
func _quemar(t: float, direccion: Vector3) -> Array:
	var fila_t: Dictionary = Botin.fila_reactivo("nido", "tierra")
	var espera_t: float = float(fila_t.get("cada_s", 0)) if float(fila_t.get("cada_s", 0)) > 0.0 else T_DEFECTO
	var habia_huevos: bool = t - float(_ultima_de.get("tierra", -1000000.0)) >= espera_t
	var fila: Dictionary = Botin.fila_reactivo("nido", "fuego")
	var espera: float = float(fila.get("cada_s", 0)) if float(fila.get("cada_s", 0)) > 0.0 else T_DEFECTO
	_quemado_hasta = t + espera * REHACE_FACTOR
	quemas += 1
	caidas["fuego"] = int(caidas.get("fuego", 0)) + 1
	soltado = Botin.desde_texto(String(fila.get("botin", "huevo_asado:1"))) if habia_huevos else []
	Sfx.play(self, "fuego")
	var padre: Node3D = get_parent() as Node3D
	if padre != null:
		if _visual != null:
			var centro: Vector3 = global_transform * Pieza3D._caja(_visual, Transform3D.IDENTITY).get_center()
			preload("res://presentacion/feedback_objeto_3d.gd").rafaga(padre, centro, "chispa", Color(1.0, 0.5, 0.15), 6)
		if not soltado.is_empty():
			var cae: Vector2i = casilla_de_caida(direccion)
			Botin.soltar(padre, Terreno3D.centro_de(cae, Terreno3D.y_pies(cae)), soltado)
	if _visual != null:
		_visual.visible = false             # el nido ha ardido: no se ve hasta que lo rehacen
	suelta.emit()
	return soltado


## Dónde cae lo que suelta: el árbol ocupa su casilla, así que cae a la vecina libre del lado desde el que llegó el golpe; si no, a la primera vecina libre;
## si no hay ninguna, a la suya.
func casilla_de_caida(direccion: Vector3 = Vector3.ZERO) -> Vector2i:
	var orden: Array = []
	if absf(direccion.x) > 0.01 or absf(direccion.z) > 0.01:
		orden.append(Vector2i(-signi(roundi(direccion.x)), 0) if absf(direccion.x) >= absf(direccion.z) else Vector2i(0, -signi(roundi(direccion.z))))
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		if not orden.has(d):
			orden.append(d)
	for d in orden:
		var c: Vector2i = celda + d
		if d != Vector2i.ZERO and Terreno3D.en_mapa(c) and not Terreno3D.bloqueada(c) and not Terreno3D.es_agua(c) and not Terreno3D.es_vacio(c):
			return c
	return celda

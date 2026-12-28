class_name Habla3D
extends Node3D

## 19/12/2026 (Pablo, prototipo del Bosque 02: «habría que generar los guardias con la conversación. Habría que poner en un nido el papel para leerlo»).
## Dos piezas de Puzle3D que hablan con la tecla E (`interactuar`) y enseñan el texto en la caja de pergamino (CajaDialogo):
##   `; pieza <id> pnj <x> <y> quien=guardia|vecino nombre=<texto> dice=<texto> [si=<flag> luego=<texto>] [mira=n|e|s|o]`
##       una persona de Sumicio (arte/piezas/sumicio/sumiciu.tscn) que dice `dice`; con la flag `si` puesta dice `luego`. Cierra su casilla.
##   `; pieza <id> nota <x> <y> texto=<texto> [titulo=<texto>] [flag=<flag>] [nido=si]`
##       un papel que se lee con E; al leerlo pone `flag`. Con `nido=si` el papel asoma de un nido en lo alto de un árbol (el árbol cierra la casilla).
## En los `<texto>` el «_» es un espacio y « / » parte el texto en dos cajas (se pasa con otra E). Señal `leida` (condición `leida`) la primera vez.

signal leida

const ALCANCE_USAR: float = 2.7            ## u: a cuánto vale E (como el atril y la aguja)
const ARBOL: String = "arbol_redondo"
const SUMICIU: String = "res://arte/piezas/sumicio/sumiciu.tscn"
const NIDO: String = "res://arte/piezas/nido.tscn"
const DURA_S: float = 7.0                  ## s que se queda la caja si no se pulsa nada

var tipo: String = "pnj"                   ## «pnj» | «nota»
var celda: Vector2i = Vector2i.ZERO
var quien: String = "guardia"
var nombre: String = ""
var dice: String = ""
var si_flag: String = ""
var luego: String = ""
var mira: String = "s"
var en_cofre := false                     ## El cofre ya bloquea la casilla de la nota.
var flag: String = ""
var nido: bool = false
var veces: int = 0                          ## veces que se ha hablado o leído (las pruebas)
var ultimo: String = ""                     ## lo último que dijo (las pruebas)

var _cola: PackedStringArray = []
var _rotulo: Label3D = null


func preparar(p_tipo: String, p_celda: Vector2i, p: Dictionary) -> void:
	tipo = p_tipo
	celda = p_celda
	quien = String(p.get("quien", "guardia"))
	nombre = String(p.get("nombre", p.get("titulo", "")))
	dice = String(p.get("dice", p.get("texto", "")))
	si_flag = String(p.get("si", ""))
	luego = String(p.get("luego", ""))
	mira = String(p.get("mira", "s"))
	flag = String(p.get("flag", ""))
	nido = bool(p.get("nido", false))
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	add_to_group("habla")
	if tipo == "pnj":
		_poner_persona()
	else:
		_poner_nota()
	if not en_cofre and (tipo == "pnj" or nido):      # 26/12: un papel en el suelo se pisa (cerraba su casilla entera: un muro invisible)
		Terreno3D.bloquear_celda(celda)
	_rotulo = Label3D.new()
	_rotulo.text = "E · hablar" if tipo == "pnj" else "E · leer"
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.pixel_size = 0.006
	_rotulo.outline_size = 10
	_rotulo.no_depth_test = true
	_rotulo.position = Vector3(0.0, 2.6 if tipo == "pnj" else 1.2, 0.6 if nido else 0.0)
	_rotulo.visible = false
	add_child(_rotulo)


func _poner_persona() -> void:
	if not ResourceLoader.exists(SUMICIU):
		_caja_simple(Color(0.55, 0.42, 0.3), Vector3(0.5, 1.7, 0.5))
		return
	var f: Node3D = (load(SUMICIU) as PackedScene).instantiate() as Node3D
	f.name = "persona"
	f.set("oficio", 0)
	f.set("estatura", 1.16 if quien == "guardia" else 1.06)
	f.set("nombre_visible", nombre)
	add_child(f)
	f.rotation.y = {"s": 0.0, "e": PI * 0.5, "n": PI, "o": -PI * 0.5}.get(mira, 0.0)


func _poner_nota() -> void:
	var alto: float = 0.05
	var frente: float = 0.0
	if nido:
		var arbol: Node3D = Pieza3D.crear_visual(ARBOL)
		if arbol != null:
			arbol.name = "arbol"
			add_child(arbol)
			# 19/12: en la copa (como Nido3D) la cámara no lo veía: el nido va AL PIE del tronco, por delante (hacia la cámara), y grande.
			var caja: AABB = Pieza3D._caja(arbol, Transform3D.IDENTITY)
			frente = clampf(caja.size.z * 0.22, 0.5, 0.8)
		if ResourceLoader.exists(NIDO):
			var n: Node3D = (load(NIDO) as PackedScene).instantiate() as Node3D
			n.name = "nido"
			n.position = Vector3(0.0, alto, frente)
			n.scale = Vector3.ONE * 2.2
			add_child(n)
			alto += 0.62          # encima de los huevos del modelo
	# el papel: una hoja clara, doblada, que asoma
	var papel := MeshInstance3D.new()
	papel.name = "papel"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.02, 0.62)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.93, 0.88, 0.74)
	m.roughness = 0.9
	m.emission_enabled = true
	m.emission = Color(0.93, 0.88, 0.74)
	m.emission_energy_multiplier = 0.25          # que se vea en la sombra de la copa
	bm.material = m
	papel.mesh = bm
	papel.position = Vector3(0.0, alto, frente + (0.05 if nido else 0.0))
	papel.rotation = Vector3(deg_to_rad(35.0) if nido else 0.0, deg_to_rad(15.0), 0.0)      # inclinado hacia la cámara (+z)
	add_child(papel)


func _caja_simple(c: Color, tam: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	bm.material = m
	mi.mesh = bm
	mi.position = Vector3(0.0, tam.y * 0.5, 0.0)
	add_child(mi)


func _process(_d: float) -> void:
	if _rotulo != null:
		_rotulo.visible = cerca()


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey):
		return
	var k: InputEventKey = ev as InputEventKey
	if not k.pressed or k.echo or not k.is_action("interactuar"):
		return
	if cerca() and usar() != "":
		get_viewport().set_input_as_handled()


## ¿Está la jugadora a tiro de E?
func cerca() -> bool:
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), null)
	if j == null:
		return false
	var d: Vector3 = j.global_position - global_position
	d.y = 0.0
	return d.length() <= ALCANCE_USAR


## E a su lado (o una prueba): dice el trozo que toca. Devuelve el texto dicho.
func usar() -> String:
	if _cola.is_empty():
		var t: String = luego if si_flag != "" and luego != "" and Flags.i().tiene(si_flag) else dice
		_cola = t.split(" / ", false)
	if _cola.is_empty():
		return ""
	var trozo: String = _cola[0]
	_cola.remove_at(0)
	ultimo = trozo
	_caja().decir(nombre, trozo)
	if tipo == "pnj":
		var j: Node3D = Puzle3D.jugador_nodo(get_tree(), null)
		var f: Node3D = get_node_or_null("persona") as Node3D
		if j != null and f != null:
			var dv: Vector3 = j.global_position - global_position
			f.rotation.y = atan2(dv.x, dv.z)
	if _cola.is_empty():
		veces += 1
		if veces == 1:
			if flag != "":
				Flags.i().poner(flag)
			leida.emit()
		PlayLog.event("habla", {"tipo": tipo, "nombre": nombre, "veces": veces})
	return trozo


## La caja de pergamino del nivel (una para todas las piezas que hablan).
func _caja() -> CajaDialogo:
	var raiz: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	var c: CajaDialogo = raiz.get_node_or_null("CajaDialogoPiezas") as CajaDialogo
	if c == null:
		c = CajaDialogo.new()
		c.name = "CajaDialogoPiezas"
		raiz.add_child(c)
	c.dura_s = DURA_S
	return c

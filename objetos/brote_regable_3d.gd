class_name BroteRegable3D
extends Area3D
## BROTE QUE SE RIEGA (15/12/2026, entrega R8 de docs/PLAN_REACTIVIDAD_2026-12-14.md): «un brote opcional reacciona al riego y ofrece una cosecha».
## Un brote pequeño en una casilla de paso. El agua (un hechizo que riega, o el suelo de su casilla mojado) lo RIEGA; regado, crece y MADURA: en su sitio queda una
## planta de las de siempre (`Recolectable3D`, por defecto un arbusto de bayas) que se coge con E. Cogida, no vuelve: una cosecha por brote y por partida.
##
## REGLAS DEL PLAN
##   · «Regar un brote marcado y volver después produce una cosecha con identidad estable»: el estado va en UNA bandera, `<nivel>.brote.<id>` =
##     "regado" | "maduro" | "cosechado". Regado y al volver al nivel: ya está maduro. Sin salir, madura a los `T_CRECER` s.
##   · «Cambiar de zona no multiplica la cosecha»: con la bandera en "cosechado" se monta el arbusto ya vacío, sin fruto que coger.
##   · «Sin crecimiento en rutas críticas»: ni el brote ni la planta bloquean la casilla (no llaman a `Terreno3D.bloquear_celda`); crecer no cierra ningún paso.
##   · El fruto se pide a `Recolectable3D`, así que la mochila llena se trata como en cualquier planta: no se pierde, se queda en la mata.
##
## ASPECTO: el brote es un montoncito de tierra con dos hojas (primitivas: no hay modelo; ver la tarjeta del tablero); regado, la tierra se oscurece y las hojas
## crecen poco a poco; maduro, la planta de verdad. Mapa: `; pieza <id> brote <x> <y> [planta=bayas|flor|lavanda|helecho] [crece=<s>]`.

signal regado
signal maduro
signal cosechado(objeto: String)

const SECO: String = ""
const REGADO: String = "regado"
const MADURO: String = "maduro"
const COSECHADO: String = "cosechado"
const T_CRECER: float = 20.0               ## s de partida de regado a maduro sin salir del nivel
const T_MIRAR_SUELO: float = 0.5           ## s entre dos miradas al suelo mojado de su casilla
const COLOR_TIERRA: Color = Color(0.42, 0.32, 0.22)
const COLOR_TIERRA_MOJADA: Color = Color(0.24, 0.18, 0.13)
const COLOR_HOJA: Color = Color(0.36, 0.62, 0.26)

var celda: Vector2i = Vector2i.ZERO
var nivel: String = ""
var planta: String = "bayas"
var crece_s: float = T_CRECER
var estado: String = SECO
var riegos: int = 0                        ## riegos que cambiaron algo (las pruebas: regar lo regado no cuenta)
var cosechas: int = 0                      ## frutos entregados por ESTE nodo
var mundo: Node = null                     ## la maqueta, para el modelo de la planta
var fruto: Recolectable3D = null           ## la planta madura (o la mata vacía tras recargar)
var _t: float = 0.0
var _t_suelo: float = 0.0
var _tierra: MeshInstance3D = null
var _hojas: Node3D = null
var _mat_tierra: StandardMaterial3D = null


func flag() -> String:
	return "%s.brote.%s" % [nivel, name]


func preparar(p_celda: Vector2i, p_planta: String = "bayas", p_crece: float = 0.0, p_mundo: Node = null) -> void:
	celda = p_celda
	planta = p_planta if p_planta != "" else "bayas"
	crece_s = p_crece if p_crece > 0.0 else T_CRECER
	mundo = p_mundo
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.9, 0.7, 0.9)
	forma.shape = caja
	forma.position = Vector3(0.0, 0.35, 0.0)
	add_child(forma)
	_dibujar()
	# Lo guardado manda. «regado» de otra visita = ya creció mientras no estábamos.
	var guardado: String = String(Flags.i().valor(flag())) if nivel != "" and Flags.i().tiene(flag()) else SECO
	match guardado:
		REGADO, MADURO:
			_madurar(false)
		COSECHADO:
			estado = COSECHADO
			_poner_fruto(true)
			_pintar()
		_:
			_pintar()


## --- Contrato con los hechizos: solo el agua le hace algo, y solo si está seco ---

func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	return estado == SECO and rune_data != null and Materia.riega(Materia.de(hechizo if hechizo != null else rune_data))


func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if spell_reacts(rune_data, Vector3.ZERO, hechizo):
		regar()


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 0


func punto_activacion() -> Vector3:
	return to_global(Vector3(0.0, 0.3, 0.0))


## Riega el brote seco. Devuelve true si cambió algo (regar uno ya regado, maduro o cosechado no hace nada).
func regar() -> bool:
	if estado != SECO:
		return false
	estado = REGADO
	riegos += 1
	_t = crece_s
	_guardar()
	_pintar()
	regado.emit()
	return true


func _process(delta: float) -> void:
	if estado == SECO:
		_t_suelo -= delta
		if _t_suelo <= 0.0:
			_t_suelo = T_MIRAR_SUELO
			if Terreno3D.estados != null and Terreno3D.estados.tiene(celda, EstadosSuelo3D.MOJADA):
				regar()
	elif estado == REGADO:
		_t -= delta
		if _hojas != null:
			_hojas.scale = Vector3.ONE * lerpf(2.4, 1.0, clampf(_t / maxf(crece_s, 0.01), 0.0, 1.0))
		if _t <= 0.0:
			_madurar(true)


func _madurar(con_aviso: bool) -> void:
	estado = MADURO
	_guardar()
	_poner_fruto(false)
	_pintar()
	if con_aviso:
		maduro.emit()


## La planta de verdad en la casilla del brote. `vacia` = ya se cogió en otra visita: la mata sin fruto, que no se puede coger.
func _poner_fruto(vacia: bool) -> void:
	if fruto != null and is_instance_valid(fruto):
		return
	fruto = Recolectable3D.new()
	fruto.name = String(name) + "_fruto"
	fruto.preparar(celda, "", 0.0, mundo, planta)
	if vacia:
		fruto.recogido_ya = true
	get_parent().add_child.call_deferred(fruto)          # diferido: al recargar esto corre dentro del `_ready`, con el padre ocupado
	if vacia:
		_vaciar.call_deferred()
	else:
		fruto.recogido.connect(_al_recoger)


func _vaciar() -> void:
	if fruto == null or not is_instance_valid(fruto):
		return
	fruto.recogido_ya = true
	fruto.collision_layer = 0
	var frutos: Node = fruto.find_child("frutos", true, false)
	if frutos is Node3D:
		(frutos as Node3D).visible = false


func _al_recoger(objeto: String) -> void:
	if estado == COSECHADO:
		return
	estado = COSECHADO
	cosechas += 1
	_guardar()
	_pintar()
	cosechado.emit(objeto)


func _guardar() -> void:
	if nivel != "":
		Flags.i().poner(flag(), estado)


func _pintar() -> void:
	if _mat_tierra == null:
		return
	_mat_tierra.albedo_color = COLOR_TIERRA if estado == SECO else COLOR_TIERRA_MOJADA
	var con_brote: bool = estado == SECO or estado == REGADO
	_hojas.visible = con_brote
	_tierra.visible = true
	collision_layer = Lanzador3D.CAPA_REACTIVO if estado == SECO else 0


func _dibujar() -> void:
	_mat_tierra = StandardMaterial3D.new()
	_mat_tierra.albedo_color = COLOR_TIERRA
	_mat_tierra.roughness = 1.0
	_tierra = MeshInstance3D.new()
	var monton := SphereMesh.new()
	monton.radius = 0.38
	monton.height = 0.3
	monton.is_hemisphere = true
	_tierra.mesh = monton
	_tierra.material_override = _mat_tierra
	add_child(_tierra)
	_hojas = Node3D.new()
	_hojas.position = Vector3(0.0, 0.14, 0.0)
	add_child(_hojas)
	var mh := StandardMaterial3D.new()
	mh.albedo_color = COLOR_HOJA
	mh.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tallo := MeshInstance3D.new()
	var ct := CylinderMesh.new()
	ct.top_radius = 0.015
	ct.bottom_radius = 0.02
	ct.height = 0.16
	tallo.mesh = ct
	tallo.material_override = mh
	tallo.position = Vector3(0.0, 0.08, 0.0)
	_hojas.add_child(tallo)
	for lado in [-1.0, 1.0]:
		var hoja := MeshInstance3D.new()
		var eh := SphereMesh.new()
		eh.radius = 0.09
		eh.height = 0.035
		hoja.mesh = eh
		hoja.material_override = mh
		hoja.position = Vector3(0.08 * lado, 0.17, 0.0)
		hoja.rotation.z = -0.5 * lado
		_hojas.add_child(hoja)

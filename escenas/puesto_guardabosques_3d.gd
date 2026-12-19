extends Node
## EL PUESTO DEL GUARDABOSQUES POR DENTRO (19/12/2026, Pablo: «Vamos a dejar una hoja ahí, busquemos hacerlo transitable. Dentro de la cabaña del
## guardabosques vamos a encontrar una trampilla que va a trasladar a la cueva del canouro. El objetivo de esta parte es recolectar la historia y en el
## final de la historia se revelará que ha estado excavando un túnel a la madriguera de la bestia.»).
##
## Nodo hijo de la maqueta del lugar «CabanaGuardabosques» (escenas/PruebaCabanaGuardabosques.tscn). Dos salas:
##   · la VIGÍA de la torre de vigilancia (pieza cab_torre): se sube con E en su puerta; arriba está la hoja `cab_hoja_torre`.
##   · el INTERIOR de la cabaña (pieza cab_casa): se entra con E en su puerta; dentro, la última hoja (`cab_hoja_final`) y la trampilla
##     (`cab_trampilla`, una salida `modo=usar` a la Cueva del Canouro). La trampilla tiene una tranca hasta que se lee la última hoja.
## Las salas son casillas reales del plano (letra g) en el margen sur del mapa, detrás de la cámara, rodeadas de masa (#): la masa hace de pared.
## Se ven con una cámara propia que solo pinta la capa CAPA (las salas, la jugadora y las hojas); la cámara del juego no pinta esa capa,
## así que desde fuera las salas no existen. Mientras estás dentro se apagan los soles del exterior (sus sombras caerían en la sala).
## Para retocar: las listas SALAS y los muebles de `_montar_cabana` / `_montar_torre`. Las salas en el plano: herramientas/cabana_kit/mapa_cabana.py.

const CAPA: int = 20                                  ## capa de render de las salas (1..20)
const KIT: String = "res://arte/cabana_guardabosques/godot/"
const PIEZAS: String = "res://arte/piezas/"
const ALCANCE: float = 1.7                            ## u: a cuánto de una puerta o de la trampilla vale E
const T_FUNDIDO: float = 0.16
const DESTINO: String = "PtCanouroJefe:inicio"
const F_HOJA_FINAL: String = "cabanaguardabosques.hoja.final"     ## la pone la nota cab_hoja_final al leerse (flag= en el plano)
## Cada sala: rect de casillas del plano, casilla de llegada, hacia dónde mira al llegar, y la puerta de fuera (pieza y punto en su local).
const SALAS: Dictionary = {
	"cabana": {"rect": Rect2i(2, 24, 4, 3), "llega": Vector2i(2, 25), "mira": Vector3.RIGHT,
		"pieza": "cab_casa", "puerta": Vector3(-2.3, 0.0, 2.55), "entrar": "E · Entrar en la cabaña", "salir": "E · Salir"},
	"torre": {"rect": Rect2i(20, 24, 3, 3), "llega": Vector2i(21, 26), "mira": Vector3.FORWARD,
		"pieza": "cab_torre", "puerta": Vector3(0.0, 0.0, 2.55), "entrar": "E · Subir a la vigía", "salir": "E · Bajar"},
}
const TRAMPILLA: Vector2i = Vector2i(5, 24)           ## casilla de la trampilla (la de la pieza cab_trampilla)
const CAM_ALTO: float = 7.4
const CAM_ATRAS: float = 7.2
const CAM_FOV: float = 42.0
const BAJO_COPAS: float = 6.0                         ## u: cuánto por debajo del suelo de la vigía nacen los árboles que se ven abajo

var m: Variant = null                                 ## la maqueta (PruebaTest2 y herederos)
var dentro: String = ""                               ## "" fuera; si no, la clave de SALAS
var _salas: Dictionary = {}                           ## clave → Node3D de la sala
var _camara: Camera3D = null
var _entornos: Dictionary = {}
var _soles: Array = []
var _fundido: ColorRect = null
var _aviso: Label = null
var _t_aviso: float = 0.0
var _en_transicion: bool = false
var _listo: bool = false
var dijo: String = ""                                 ## el último aviso (las pruebas)


func _ready() -> void:
	call_deferred("_arrancar")


func _arrancar() -> void:
	m = get_parent()
	_montar_hud()
	# Las piezas del plano (casa, torre, hojas, trampilla) las monta el nodo Puzles después del _ready de la maqueta.
	var espera: float = 0.0
	while (m as Node).find_child("cab_casa", true, false) == null and espera < 15.0:
		await get_tree().process_frame
		espera += get_process_delta_time()
	_salas["cabana"] = _montar_cabana()
	_salas["torre"] = _montar_torre()
	for k in _salas:
		(m as Node).add_child(_salas[k])
		_a_capa(_salas[k])
	for id in ["cab_hoja_torre", "cab_hoja_final", "cab_trampilla"]:
		var n: Node = (m as Node).find_child(id, true, false)
		if n != null:
			_a_capa(n)
	var trampilla: Node = (m as Node).find_child("cab_trampilla", true, false)
	if trampilla != null:
		trampilla.set_process_unhandled_input(false)      # la E la decide este nodo (la tranca)
	_camara = Camera3D.new()
	_camara.name = "CamaraSalas"
	_camara.fov = CAM_FOV
	_camara.cull_mask = 1 << (CAPA - 1)
	add_child(_camara)
	_entornos["cabana"] = _entorno(Color(0.035, 0.028, 0.022), Color(0.62, 0.48, 0.34), 0.55)
	_entornos["torre"] = _entorno(Color(0.55, 0.66, 0.70), Color(0.50, 0.56, 0.62), 0.55)
	(_entornos["torre"] as Environment).fog_enabled = true          # las copas de abajo se pierden en la bruma
	(_entornos["torre"] as Environment).fog_light_color = Color(0.55, 0.66, 0.70)
	(_entornos["torre"] as Environment).fog_mode = Environment.FOG_MODE_DEPTH
	(_entornos["torre"] as Environment).fog_depth_begin = 13.0
	(_entornos["torre"] as Environment).fog_depth_end = 32.0
	var cam_juego: Camera3D = m.get("_camara") as Camera3D
	if cam_juego != null:
		cam_juego.set_cull_mask_value(CAPA, false)
	_listo = true


# ---------------------------------------------------------------------------------------------------------------------- las salas

func _centro_sala(r: Rect2i) -> Vector3:
	var a: Vector3 = Terreno3D.centro_de(r.position, Terreno3D.y_pies(r.position))
	var b: Vector3 = Terreno3D.centro_de(r.end - Vector2i.ONE, Terreno3D.y_pies(r.position))
	return (a + b) * 0.5


func _sala_base(nombre: String, r: Rect2i, suelo: String) -> Node3D:
	var sala := Node3D.new()
	sala.name = nombre
	sala.position = _centro_sala(r)
	var ancho: float = r.size.x * Terreno3D.casilla
	var fondo: float = r.size.y * Terreno3D.casilla
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(ancho, fondo)
	piso.mesh = plano
	piso.material_override = load(suelo)
	piso.position.y = 0.01
	piso.name = "Suelo"
	sala.add_child(piso)
	return sala


## Un módulo del kit de la cabaña, en local de la sala. giro en grados (0 = la cara buena mira al sur, +Z).
func _pon(sala: Node3D, ruta: String, pos: Vector3, giro: float = 0.0, escala: float = 1.0) -> Node3D:
	var res: PackedScene = load(ruta) as PackedScene
	if res == null:
		push_warning("Puesto: no carga " + ruta)
		return null
	var n: Node3D = res.instantiate() as Node3D
	n.position = pos
	n.rotation_degrees.y = giro
	n.scale = Vector3.ONE * escala
	sala.add_child(n)
	for c in n.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()                                   # en las salas manda la rejilla del plano (la masa de alrededor)
	return n


## Muros de piedra de la casa por el norte, el oeste y el este (el sur queda abierto hacia la cámara, como en la Torre Verde).
func _muros(sala: Node3D, r: Rect2i, puerta_oeste: int = -1, ventanas: bool = false) -> void:
	var c: float = Terreno3D.casilla
	var t: float = 0.411                                  # medio grueso del muro del kit
	var ax: float = r.size.x * c * 0.5
	var az: float = r.size.y * c * 0.5
	for i in r.size.x:
		var x: float = -ax + (i + 0.5) * c
		var mod: String = "casa_muro_ventana" if ventanas and i == r.size.x / 2 else "casa_muro_recto"
		_pon(sala, KIT + mod + ".gltf", Vector3(x, 0.0, -az - t), 0.0)
	for j in r.size.y:
		var z: float = -az + (j + 0.5) * c
		var oeste: String = "casa_muro_puerta" if j == puerta_oeste else "casa_muro_recto"
		_pon(sala, KIT + oeste + ".gltf", Vector3(-ax - t, 0.0, z), 90.0)
		_pon(sala, KIT + "casa_muro_recto.gltf", Vector3(ax + t, 0.0, z), -90.0)
	for sx in [-1.0, 1.0]:
		_pon(sala, KIT + "casa_esquinal.gltf", Vector3(sx * (ax + t), 0.0, -az - t), 0.0)


func _montar_cabana() -> Node3D:
	var r: Rect2i = SALAS["cabana"]["rect"]
	var sala := _sala_base("SalaCabana", r, "res://arte/suelo_meshy/losas_torre_sumicio.tres")
	_muros(sala, r, SALAS["cabana"]["llega"].y - r.position.y, true)
	var c: float = Terreno3D.casilla
	var ax: float = r.size.x * c * 0.5
	var az: float = r.size.y * c * 0.5
	# alfombra en el centro, apartada de la trampilla
	var alfombra := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(c * 1.6, c * 1.1)
	alfombra.mesh = q
	alfombra.material_override = load("res://arte/suelo_meshy/alfombra_torre_despacho.tres")
	alfombra.position = Vector3(-c * 0.6, 0.025, c * 0.2)
	sala.add_child(alfombra)
	# la vida de Leonardo: banco y tinaja contra el muro del norte, caja y barriles al oeste
	_pon(sala, PIEZAS + "banco_castano.tscn", Vector3(-c * 0.9, 0.0, -az + 0.45), 0.0)
	_pon(sala, PIEZAS + "tinaja_barro.tscn", Vector3(-ax + 0.5, 0.0, -az + 0.5), 0.0)
	_pon(sala, PIEZAS + "caja.tscn", Vector3(-ax + 0.55, 0.0, az - 0.6), 12.0)
	_pon(sala, PIEZAS + "barril.tscn", Vector3(ax - 0.55, 0.0, az - 0.55), 0.0)
	# el túnel: tierra sacada a cestos junto a la trampilla
	var tr: Vector3 = Terreno3D.centro_de(TRAMPILLA, 0.0) - sala.position
	tr.y = 0.0
	_pon(sala, PIEZAS + "hojas_monton.tscn", tr + Vector3(-0.2, 0.0, c * 0.85), 0.0, 0.8)
	_trampilla(sala, tr)
	var farol := OmniLight3D.new()
	farol.light_color = Color(1.0, 0.68, 0.36)
	farol.light_energy = 2.4
	farol.omni_range = 7.5
	farol.position = Vector3(0.0, 2.2, -0.3)
	farol.light_cull_mask = 1 << (CAPA - 1)
	sala.add_child(farol)
	return sala


## La trampilla: un marco de madera en el suelo con su tapa y la tranca atravesada (la tranca se quita al leer la última hoja).
func _trampilla(sala: Node3D, pos: Vector3) -> void:
	var madera: Material = load("res://arte/suelo_meshy/madera_torre_sumicio.tres")
	var hueco := MeshInstance3D.new()
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color(0.02, 0.015, 0.01)
	var qh := PlaneMesh.new()
	qh.size = Vector2(1.25, 1.25)
	hueco.mesh = qh
	hueco.material_override = negro
	hueco.position = pos + Vector3(0, 0.02, 0)
	hueco.name = "TrampillaHueco"
	sala.add_child(hueco)
	var tapa := MeshInstance3D.new()
	var bt := BoxMesh.new()
	bt.size = Vector3(1.2, 0.07, 1.2)
	tapa.mesh = bt
	tapa.material_override = madera
	tapa.position = pos + Vector3(0, 0.05, 0)
	tapa.name = "TrampillaTapa"
	sala.add_child(tapa)
	var tranca := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(1.6, 0.12, 0.16)
	tranca.mesh = bb
	tranca.material_override = madera
	tranca.position = pos + Vector3(0, 0.13, 0)
	tranca.rotation_degrees.y = 18.0
	tranca.name = "TrampillaTranca"
	sala.add_child(tranca)


func _montar_torre() -> Node3D:
	var r: Rect2i = SALAS["torre"]["rect"]
	var sala := _sala_base("SalaTorre", r, "res://arte/suelo_meshy/madera_torre_sumicio.tres")
	var c: float = Terreno3D.casilla
	var ax: float = r.size.x * c * 0.5
	var az: float = r.size.y * c * 0.5
	# la vigía: pilares de piedra en las esquinas y la cancela de baranda (como la torre por fuera), abierta al cielo
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_pon(sala, KIT + "casa_esquinal.gltf", Vector3(sx * (ax + 0.2), 0.0, sz * (az + 0.2)), 0.0 if sz > 0 else 180.0)
	for i in r.size.x:
		var x: float = -ax + (i + 0.5) * c
		_pon(sala, KIT + "cancela_madera.gltf", Vector3(x, 0.0, -az - 0.15), 0.0, 0.85)
	for j in r.size.y:
		var z: float = -az + (j + 0.5) * c
		_pon(sala, KIT + "cancela_madera.gltf", Vector3(-ax - 0.15, 0.0, z), 90.0, 0.85)
		_pon(sala, KIT + "cancela_madera.gltf", Vector3(ax + 0.15, 0.0, z), -90.0, 0.85)
	# la boca de la escalera, por donde se sube y se baja
	var boca := MeshInstance3D.new()
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color(0.03, 0.02, 0.015)
	var qb := PlaneMesh.new()
	qb.size = Vector2(1.3, 1.0)
	boca.mesh = qb
	boca.material_override = negro
	var llega: Vector3 = Terreno3D.centro_de(SALAS["torre"]["llega"], 0.0) - sala.position
	boca.position = Vector3(llega.x, 0.02, llega.z + 0.55)
	sala.add_child(boca)
	_pon(sala, PIEZAS + "tinaja_barro.tscn", Vector3(ax - 0.5, 0.0, -az + 0.5), 0.0, 0.8)
	# allá abajo, las copas del bosque: la vigía está alta (solo se ven las copas, el tronco queda bajo el borde)
	var copas: Array = [["arbol_redondo", -9.0, -7.5, 1.3], ["arbol_viejo", -2.0, -11.0, 1.5], ["arbol_redondo_2", 6.5, -9.5, 1.35],
		["arbol_redondo", 11.0, -3.0, 1.2], ["arbol_redondo_2", -11.5, 1.5, 1.25], ["arbol_viejo", 10.5, 4.5, 1.3]]
	for a in copas:
		_pon(sala, PIEZAS + String(a[0]) + ".tscn", Vector3(float(a[1]), -BAJO_COPAS, float(a[2])), randf() * 360.0, float(a[3]))
	var sol := DirectionalLight3D.new()
	sol.light_color = Color(1.0, 0.8, 0.6)
	sol.light_energy = 1.3
	sol.rotation_degrees = Vector3(-38.0, -35.0, 0.0)
	sol.light_cull_mask = 1 << (CAPA - 1)
	sol.shadow_enabled = true
	sol.visible = false
	sol.name = "SolVigia"
	sala.add_child(sol)
	return sala


func _entorno(fondo: Color, ambiente: Color, energia: float) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = fondo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambiente
	e.ambient_light_energy = energia
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return e


## Todo lo visible del nodo pasa a pintarse SOLO en la capa de las salas.
func _a_capa(n: Node) -> void:
	var todos: Array = n.find_children("*", "VisualInstance3D", true, false)
	if n is VisualInstance3D:
		todos.append(n)
	for v in todos:
		if v is Light3D:
			continue
		(v as VisualInstance3D).layers = 1 << (CAPA - 1)


## La jugadora se pinta en las dos capas (la del juego y la de las salas).
func _jugadora_en_capa(si: bool) -> void:
	var j: Node3D = _jugadora()
	if j == null:
		return
	for v in j.find_children("*", "VisualInstance3D", true, false):
		if not (v is Light3D):
			(v as VisualInstance3D).set_layer_mask_value(CAPA, si)


# ---------------------------------------------------------------------------------------------------------------------- entrar y salir

func _jugadora() -> Node3D:
	return m.get("_jugador") as Node3D if m != null else null


static func _dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## La puerta de fuera de una sala, en el mundo (null si su pieza no está).
func _puerta(k: String) -> Variant:
	var pieza: Node3D = (m as Node).find_child(SALAS[k]["pieza"], true, false) as Node3D
	return pieza.to_global(SALAS[k]["puerta"]) if pieza != null else null


## Lo que hay a tiro de E: ["entrar", sala] | ["salir", sala] | ["trampilla", ""] | [].
func a_tiro() -> Array:
	var j: Node3D = _jugadora()
	if j == null or not _listo:
		return []
	if dentro == "":
		for k in SALAS:
			var p: Variant = _puerta(k)
			if p != null and _dist(j.global_position, p) <= ALCANCE:
				return ["entrar", k]
		return []
	if dentro == "cabana" and _dist(j.global_position, Terreno3D.centro_de(TRAMPILLA)) <= ALCANCE + 0.4:
		return ["trampilla", ""]
	if _dist(j.global_position, Terreno3D.centro_de(SALAS[dentro]["llega"])) <= ALCANCE:
		return ["salir", dentro]
	return []


func _process(delta: float) -> void:
	if not _listo:
		return
	_t_aviso = maxf(_t_aviso - delta, 0.0)
	var t: Array = a_tiro()
	if _t_aviso <= 0.0:
		var texto: String = ""
		if not t.is_empty() and not _en_transicion:
			match String(t[0]):
				"entrar": texto = SALAS[t[1]]["entrar"]
				"salir": texto = SALAS[t[1]]["salir"]
				"trampilla": texto = "E · Bajar por la trampilla" if Flags.i().tiene(F_HOJA_FINAL) else "E · Mirar la trampilla"
		_aviso.text = texto
	if dentro != "":
		_seguir(delta)
		if dentro == "cabana":
			var tranca: Node3D = (_salas["cabana"] as Node).get_node_or_null("TrampillaTranca") as Node3D
			if tranca != null:
				tranca.visible = not Flags.i().tiene(F_HOJA_FINAL)


func _seguir(delta: float) -> void:
	var j: Node3D = _jugadora()
	if j == null:
		return
	var r: Rect2i = SALAS[dentro]["rect"]
	var centro: Vector3 = _centro_sala(r)
	var foco: Vector3 = j.global_position + Vector3.UP * 0.8
	# en salas pequeñas la cámara apenas se mueve: se queda a medio camino entre la jugadora y el centro
	foco = foco.lerp(centro + Vector3.UP * 0.8, 0.55)
	var meta: Vector3 = foco + Vector3(0.0, CAM_ALTO, CAM_ATRAS)
	var k: float = 1.0 if delta <= 0.0 else 1.0 - exp(-6.0 * delta)
	_camara.global_position = _camara.global_position.lerp(meta, k)
	_camara.look_at(_camara.global_position - Vector3(0.0, CAM_ALTO, CAM_ATRAS), Vector3.UP)


func _unhandled_input(ev: InputEvent) -> void:
	if not _listo or _en_transicion or not (ev is InputEventKey):
		return
	var k: InputEventKey = ev as InputEventKey
	if not k.pressed or k.echo or not k.is_action("interactuar"):
		return
	var t: Array = a_tiro()
	if t.is_empty():
		return
	get_viewport().set_input_as_handled()
	usar(t)


## Hace lo que haya a tiro (también lo llaman las pruebas). Devuelve lo hecho.
func usar(t: Array) -> String:
	if t.is_empty():
		return ""
	match String(t[0]):
		"entrar": entrar(String(t[1]))
		"salir": salir()
		"trampilla":
			if not Flags.i().tiene(F_HOJA_FINAL):
				_decir("Una trampilla en el suelo, atrancada con un madero. Al lado, una hoja escrita con la letra de Leonardo.", 5.0)
				return "tranca"
			bajar_trampilla()
	return String(t[0])


func entrar(k: String) -> void:
	await _fundir(true)
	dentro = k
	_jugadora_en_capa(true)
	_soles.clear()
	for s in (m as Node).find_children("*", "DirectionalLight3D", true, false):
		if s.visible and not (_salas[k] as Node).is_ancestor_of(s):
			_soles.append(s)
			s.visible = false
	var sol: Node = (_salas[k] as Node).get_node_or_null("SolVigia")
	if sol != null:
		sol.visible = true
	_colocar(SALAS[k]["llega"], SALAS[k]["mira"])
	_camara.environment = _entornos[k]
	_camara.global_position = _jugadora().global_position + Vector3(0.0, CAM_ALTO, CAM_ATRAS)
	_seguir(0.0)
	_camara.make_current()
	await _fundir(false)


func salir() -> void:
	var k: String = dentro
	await _fundir(true)
	dentro = ""
	for s in _soles:
		if is_instance_valid(s):
			s.visible = true
	_soles.clear()
	var sol: Node = (_salas[k] as Node).get_node_or_null("SolVigia")
	if sol != null:
		sol.visible = false
	var p: Variant = _puerta(k)
	var pieza: Node3D = (m as Node).find_child(SALAS[k]["pieza"], true, false) as Node3D
	if p != null:
		var fuera: Vector3 = (p as Vector3) + pieza.global_basis.z.normalized() * 1.1
		_colocar(Terreno3D.celda_de(fuera), pieza.global_basis.z.normalized(), fuera)
	_jugadora_en_capa(false)
	var cam_juego: Camera3D = m.get("_camara") as Camera3D
	if cam_juego != null:
		cam_juego.make_current()
	await _fundir(false)


func bajar_trampilla() -> void:
	var s: Node = (m as Node).find_child("cab_trampilla", true, false)
	if s == null or not s.has_method("usar"):
		_decir("La trampilla no lleva a ninguna parte (falta la pieza cab_trampilla).", 4.0)
		return
	await _fundir(true)
	if not s.call("usar"):
		await _fundir(false)


## Lleva a la jugadora a una casilla (o a un punto exacto) mirando hacia `mira`.
func _colocar(c: Vector2i, mira: Vector3, punto: Variant = null) -> void:
	var j: Node3D = _jugadora()
	if j == null:
		return
	m.call("ir_a", c)
	var p: Vector3 = j.global_position
	if punto != null:
		p = Vector3((punto as Vector3).x, Terreno3D.y_pies(c), (punto as Vector3).z)
		j.global_position = p
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	var control: Variant = lz.get("jugador") if lz != null else null
	if control is Node3D and control != j:
		(control as Node3D).global_position = p
	if j.has_method("girar_hacia"):
		j.call("girar_hacia", mira, 1.0, TAU)
	m.set("_foco", m.call("_centro", j))
	m.set("_camara_salto", true)


# ---------------------------------------------------------------------------------------------------------------------- pantalla

func _montar_hud() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 60
	add_child(capa)
	_fundido = ColorRect.new()
	_fundido.color = Color(0, 0, 0, 0)
	_fundido.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundido.hide()
	capa.add_child(_fundido)
	var capa_aviso := CanvasLayer.new()
	capa_aviso.layer = 6
	add_child(capa_aviso)
	_aviso = Label.new()
	_aviso.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_aviso.position = Vector2(-340.0, -290.0)            # por encima de la caja de pergamino de las hojas
	_aviso.custom_minimum_size = Vector2(680.0, 0.0)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.add_theme_font_size_override("font_size", 22)
	_aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	_aviso.add_theme_constant_override("outline_size", 8)
	capa_aviso.add_child(_aviso)


func _fundir(a_negro: bool) -> void:
	_en_transicion = a_negro
	_fundido.show()
	var tw := create_tween()
	tw.tween_property(_fundido, "color:a", 1.0 if a_negro else 0.0, T_FUNDIDO)
	await tw.finished
	if not a_negro:
		_fundido.hide()
		_en_transicion = false


func _decir(texto: String, seg: float) -> void:
	dijo = texto
	_aviso.text = texto
	_t_aviso = seg

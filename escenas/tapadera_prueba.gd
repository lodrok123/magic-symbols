extends Node
## 27/12/2026 · LOS MANDOS DEL NIVEL DE PRUEBA PtTapadera (nodo Tapadera de la escena):
##   Alt+F6  REPONE los goblins de la zona donde está la jugadora (vivos, muertos o con la tapadera en el suelo: se quitan y se vuelven a crear como al cargar) y le
##           devuelve la vida y la tinta.
##   Alt+F2  apaga y enciende `Escudo3D.METAL_SE_CALIENTA`, para comparar. Al salir del nivel queda como estaba.
##   28/12: al entrar enciende `Hechizo.HAZ_CORTO` y `Hechizo.HAZ_MANTENIDO` (mantener la tecla del chorro lo sostiene y lo que se ve calienta); Alt+F10 alterna los dos a la vez
##           (la misma tecla que en PtHazCorto). Al salir quedan como estaban.
##   Un panel abajo a la izquierda: las teclas y, de la tapadera más cercana, su calor (con barra) y dónde está.
## Los goblins con IA no salen de su zona (si cruzan un paso, vuelven a la última casilla de dentro).
## La lista de salas de AtajosPlaytest se esconde aquí (tapaba a los goblins): el nombre de la zona va en el panel. Cada zona tiene una luz fija sobre sus goblins para verlos al entrar.
## Alt+F6 y Alt+F2 no pisan otras: cogidas Alt+F5, F7, F8, F9, F11 y Ctrl+F6, F7, F8 (Alt+F10 es el chorro de aquí y de PtHazCorto, que no se cargan a la vez). El evento se da por gestionado para que no llegue a las teclas de función sueltas.
## El escudo se mira con `get` para no depender de qué versión de `Escudo3D` haya.

const TECLA_REPONER: Key = KEY_F6      ## con Alt
const TECLA_CALOR: Key = KEY_F2        ## con Alt
const TECLA_HAZ: Key = KEY_F10         ## con Alt
const INTERRUPTOR: StringName = &"METAL_SE_CALIENTA"
const TIPOS_GOBLIN: Array = ["goblin", "goblin_escudo"]
const GUION_SUELO: String = "tapadera_suelo"      ## el nombre del guion de la tapadera caída (enemigos/tapadera_suelo_3d.gd)
const LUZ_ENERGIA: float = 1.6
const LUZ_ALCANCE: float = 11.0
const LUZ_ALTURA: float = 4.0
const CALOR_QUEMA: float = 0.25                   ## desde aquí, en el suelo «quema» (si Escudo3D.CALOR_COGIBLE existe, manda él)

var _antes: Variant = null
var _haz_antes: Array = []             ## [HAZ_CORTO, HAZ_MANTENIDO] al entrar
var _modelos: Dictionary = {}          ## id de pieza -> Pj3D: el modelo de un muerto se queda aunque su Combate3D ya no esté
var _dentro: Dictionary = {}           ## id de pieza -> última posición dentro de su zona
var _zona_de: Dictionary = {}          ## id de pieza -> Rect2i de su zona
var _listo: bool = false
var _titulo: Label = null
var _estado: Label = null
var _barra: ProgressBar = null
var _t: float = 0.0


func _ready() -> void:
	process_physics_priority = 100       # después de que se muevan los goblins
	_antes = (Escudo3D as Script).get(INTERRUPTOR)
	_haz_antes = [Hechizo.HAZ_CORTO, Hechizo.HAZ_MANTENIDO]
	Hechizo.HAZ_CORTO = true
	Hechizo.HAZ_MANTENIDO = true
	_montar_panel()


func _exit_tree() -> void:
	if _antes != null:
		(Escudo3D as Script).set(INTERRUPTOR, _antes)
	if not _haz_antes.is_empty():
		Hechizo.HAZ_CORTO = _haz_antes[0]
		Hechizo.HAZ_MANTENIDO = _haz_antes[1]


func _montar_panel() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 7
	add_child(capa)
	var panel := PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.04, 0.04, 0.72)
	fondo.set_corner_radius_all(6)
	fondo.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", fondo)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 16.0
	panel.offset_bottom = -170.0             # encima del brazal del HUD
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(panel)
	var caja := VBoxContainer.new()
	panel.add_child(caja)
	_titulo = _rotulo(caja, 14)
	_estado = _rotulo(caja, 16)
	_barra = ProgressBar.new()
	_barra.max_value = 100.0
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(260, 10)
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = Color(1.0, 0.36, 0.12)
	_barra.add_theme_stylebox_override("fill", relleno)
	var hueco := StyleBoxFlat.new()
	hueco.bg_color = Color(0.22, 0.18, 0.16)
	_barra.add_theme_stylebox_override("background", hueco)
	caja.add_child(_barra)
	_pintar()


func _rotulo(caja: VBoxContainer, cuerpo: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", cuerpo)
	l.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	caja.add_child(l)
	return l


func _puzle() -> Puzle3D:
	return get_parent().get_node_or_null("Puzles") as Puzle3D


func _atajos() -> AtajosPlaytest:
	return get_parent().get_node_or_null("AtajosPlaytest") as AtajosPlaytest


func _jugadora() -> Jugador3D:
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	return lz.get("jugador") as Jugador3D if lz != null else null


## Las piezas de goblin del nivel cuya casilla de partida cae en `r`.
func _piezas_en(r: Rect2i) -> Array:
	var z: Puzle3D = _puzle()
	if z == null:
		return []
	return z.piezas().filter(func(pz: Variant) -> bool: return pz.tipo in TIPOS_GOBLIN and r.has_point(pz.celda))


## El combate de una pieza, o null si ya se liberó.
func _combate(pz: Variant) -> Combate3D:
	var n: Variant = pz.nodo
	if not is_instance_valid(n) or (n as Node).is_queued_for_deletion():
		return null
	return n as Combate3D


## Apunta los goblins recién creados: su modelo, su zona y dónde están.
func _anotar(pz: Variant) -> void:
	var c: Combate3D = _combate(pz)
	if c == null:
		return
	_modelos[pz.id] = c.pj
	_dentro[pz.id] = c.position


func _preparar() -> bool:
	var z: Puzle3D = _puzle()
	var a: AtajosPlaytest = _atajos()
	if z == null or not z.listo or a == null or a.salas.is_empty():
		return false
	_quitar_hierba()
	for s in a.salas:
		_alumbrar(s)
		for pz in _piezas_en(s["rect"]):
			_zona_de[pz.id] = s["rect"]
			_anotar(pz)
	return true


func _physics_process(_delta: float) -> void:
	if not _listo:
		return
	for pz in _puzle().piezas():
		if not _zona_de.has(pz.id):
			continue
		var c: Combate3D = _combate(pz)
		if c == null or c.muerto or c.quieto:
			continue
		if (_zona_de[pz.id] as Rect2i).has_point(Terreno3D.celda_de(c.position)):
			_dentro[pz.id] = c.position
		else:
			c.position = _dentro[pz.id]
			if c.pj != null and is_instance_valid(c.pj):
				c.pj.position = c.position


func _process(delta: float) -> void:
	_esconder_lista()
	if not _listo:
		_listo = _preparar()
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.1
		_pintar()


## La lista de salas va a media pantalla y tapaba al goblin: en este nivel no se enseña (Alt+número sigue funcionando).
func _esconder_lista() -> void:
	var a: AtajosPlaytest = _atajos()
	var lista: PanelContainer = a.get("_panel") as PanelContainer if a != null else null
	if lista != null:
		lista.visible = false


## La hierba del suelo llano (matojos de adorno: aquí no hay casillas que ardan) tapaba a los goblins: en este nivel no se dibuja.
func _quitar_hierba() -> void:
	var h: Node3D = get_parent().get("_hierba") as Node3D
	if h != null:
		h.visible = false


## Una luz fija por zona, sobre donde están sus goblins: la cueva es oscura y a tres casillas no se veían. Solo alumbra.
func _alumbrar(sala: Dictionary) -> void:
	var piezas: Array = _piezas_en(sala["rect"])
	if piezas.is_empty():
		return
	var centro := Vector3.ZERO
	for pz in piezas:
		centro += Terreno3D.centro_de(pz.celda, Terreno3D.y_pies(pz.celda))
	var luz := OmniLight3D.new()
	luz.name = "LuzZona%d" % int(sala["n"])
	luz.light_color = Color(1.0, 0.9, 0.72)
	luz.light_energy = LUZ_ENERGIA
	luz.light_specular = 0.0
	luz.omni_range = LUZ_ALCANCE
	luz.omni_attenuation = 0.7
	luz.position = centro / float(piezas.size()) + Vector3(0.0, LUZ_ALTURA, 1.0)
	add_child(luz)


## Repone los goblins de la zona donde está la jugadora (o la última en la que estuvo). Devuelve cuántos ha creado.
func reponer() -> int:
	var a: AtajosPlaytest = _atajos()
	if not _listo or a == null:
		return 0
	var sala: Dictionary = a.sala_actual()
	if sala.is_empty():
		return 0
	var z: Puzle3D = _puzle()
	var mundo: Node = get_parent()
	var zona: Rect2i = sala["rect"]
	var n: int = 0
	_quitar_sueltos(zona)
	for pz in _piezas_en(zona):
		var viejo: Combate3D = _combate(pz)
		if viejo != null:
			viejo.name = String(viejo.name) + "_fuera"       # que el nuevo pueda llamarse como la pieza
			viejo.retirar()
		var modelo: Variant = _modelos.get(pz.id)
		if is_instance_valid(modelo):
			var lista: Variant = mundo.get("_goblins")
			if lista is Array:
				(lista as Array).erase(modelo)
			(modelo as Node).queue_free()
		pz.nodo = null
		z.call("_crear", pz)
		_anotar(pz)
		if _combate(pz) != null:
			n += 1
	var j: Jugador3D = _jugadora()
	if j != null and not j.muerto:
		j.vida = Estado.i().vida_max
		j.tinta.rellenar()
		j.vida_cambiada.emit(j.vida, Estado.i().vida_max)
	PlayLog.event("tapadera_repuesta", {"sala": int(sala["n"]), "goblins": n})
	_pintar()
	return n


## Las tapaderas caídas de la zona, y lo que anda por el aire (avisos de ataque y flechas).
func _quitar_sueltos(zona: Rect2i) -> void:
	for t in tapaderas_caidas():
		if zona.has_point(Terreno3D.celda_de((t as Node3D).global_position)):
			t.queue_free()
	for av in get_tree().get_nodes_in_group(AvisoAtaque3D.GRUPO):
		(av as AvisoAtaque3D).cancelar()
	for n in get_parent().get_children():
		if n.has_meta("flecha_goblin"):
			n.queue_free()


## Las piezas «tapadera en el suelo» que haya en el nivel.
func tapaderas_caidas() -> Array:
	var salida: Array = []
	var pila: Array = [get_parent()]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		var g: Script = n.get_script() as Script
		if g != null and n is Node3D and g.resource_path.get_file().begins_with(GUION_SUELO) and not n.is_queued_for_deletion():
			salida.append(n)
		pila.append_array(n.get_children())
	return salida


func alternar_calor() -> void:
	var v: Variant = (Escudo3D as Script).get(INTERRUPTOR)
	if v == null:
		return
	(Escudo3D as Script).set(INTERRUPTOR, not bool(v))
	PlayLog.event("metal_se_calienta_alternado", {"activo": not bool(v)})
	_pintar()


## Alt+F10: el chorro corto y mantenido, los dos a la vez, para comparar.
func alternar_haz() -> void:
	var activo: bool = not (Hechizo.HAZ_CORTO and Hechizo.HAZ_MANTENIDO)
	Hechizo.HAZ_CORTO = activo
	Hechizo.HAZ_MANTENIDO = activo
	PlayLog.event("haz_mantenido_alternado", {"activo": activo})
	_pintar()


## La tapadera más cercana a la jugadora: {calor: 0..1, donde: String}. {} si no hay ninguna.
func tapadera_cercana() -> Dictionary:
	var j: Jugador3D = _jugadora()
	if j == null or not _listo:
		return {}
	var caidas: Array = tapaderas_caidas()
	var mejor: Dictionary = {}
	var dist: float = INF
	for pz in _puzle().piezas():
		if pz.tipo != "goblin_escudo" or String(pz.p.get("material", "")) != "metal":
			continue
		var c: Combate3D = _combate(pz)
		if c == null or c.escudo == null or not is_instance_valid(c.escudo):
			continue
		var e: Node = c.escudo
		var estado: String = String(e.get("estado"))
		var calor: float = float(e.get("calor")) if e.get("calor") != null else 0.0
		var pos: Vector3 = c.position
		var donde: String = "en el brazo"
		if estado == "suelto":
			donde = "perdida"
			var cerca: Node3D = _caida_de(caidas, e, c)
			if cerca != null:
				pos = cerca.global_position
				if cerca.get("calor") != null:
					calor = float(cerca.get("calor"))
				var tope: Variant = (Escudo3D as Script).get(&"CALOR_COGIBLE")
				donde = "en el suelo, quema" if calor > (float(tope) if tope != null else CALOR_QUEMA) else "en el suelo, fría"
		elif estado == "roto" or estado == "quemado" or c.muerto:
			donde = "perdida"
		var d: float = Vector2(pos.x - j.position.x, pos.z - j.position.z).length()
		if d < dist:
			dist = d
			mejor = {"calor": clampf(calor, 0.0, 1.0), "donde": donde, "pieza": pz.id}
	return mejor


## De las tapaderas caídas, la de este escudo: la que lo apunte; si ninguna apunta a nadie, la más cercana a su goblin.
func _caida_de(caidas: Array, escudo: Node, c: Combate3D) -> Node3D:
	var mejor: Node3D = null
	var dist: float = INF
	for t in caidas:
		var suyo: Variant = t.get("escudo")
		if suyo == escudo:
			return t
		if suyo != null:
			continue
		var d: float = (t as Node3D).global_position.distance_squared_to(c.position)
		if d < dist:
			dist = d
			mejor = t
	return mejor


## «2. Vapor» y salto de línea, o nada si aún no ha entrado en ninguna.
func _nombre_zona() -> String:
	var a: AtajosPlaytest = _atajos()
	var s: Dictionary = a.sala_actual() if a != null and _listo else {}
	return "" if s.is_empty() else "%d. %s\n" % [int(s["n"]), String(s["titulo"])]


func _pintar() -> void:
	if _titulo == null:
		return
	var v: Variant = (Escudo3D as Script).get(INTERRUPTOR)
	var calor: String = "sin interruptor" if v == null else ("SÍ" if bool(v) else "NO")
	var haz: String = "SÍ" if Hechizo.HAZ_CORTO and Hechizo.HAZ_MANTENIDO else "NO"
	_titulo.text = "%sAlt+1..6 ir a la zona · Alt+F6 reponer la zona\nMantén la tecla del chorro para calentar\nAlt+F10 chorro corto y mantenido: %s\nAlt+F2 el metal se calienta: %s" % [_nombre_zona(), haz, calor]
	var t: Dictionary = tapadera_cercana()
	if t.is_empty():
		_estado.text = "Tapadera: —"
		_barra.value = 0.0
		return
	_estado.text = "Tapadera: %d %% · %s" % [roundi(float(t["calor"]) * 100.0), String(t["donde"])]
	_barra.value = float(t["calor"]) * 100.0


func _input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k == null or not k.pressed or k.echo or not k.alt_pressed or k.ctrl_pressed:
		return
	if k.keycode == TECLA_REPONER:
		reponer()
	elif k.keycode == TECLA_CALOR:
		alternar_calor()
	elif k.keycode == TECLA_HAZ:
		alternar_haz()
	else:
		return
	get_viewport().set_input_as_handled()

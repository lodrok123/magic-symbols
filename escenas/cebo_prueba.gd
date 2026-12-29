extends Node
## 28/12/2026 · LOS MANDOS DE LA SALA DE PRUEBA PtCebo (nodo Cebo de la escena). No añade reglas al juego.
##   Al montarse el nivel desbloquea para ESTA sala los glifos que en Gondemunde ya se tendrían y el kit no da porque se ganan en cofres: suelo, Carga (`retardo`), rebote y buscar.
##   No pone flags `global.glifo.*`: no se guarda nada en la partida.
##   Alt+F6  REPONE la sala: goblin nuevo en su casilla con la vida entera, el vigía listo para volver a lanzarlo (se crea también de nuevo), brasero apagado, reja cerrada (abierta si el
##           cofre ya está abierto), los fuegos de Suelo retirados y la vida y la tinta llenas. No mueve a la jugadora.
##   Un panel abajo a la izquierda: la tecla y el estado del brasero y del goblin.
## El evento se da por gestionado para que no llegue a las teclas de función sueltas.

const TECLA_REPONER: Key = KEY_F6      ## con Alt
const GLIFOS: Array = ["suelo", "retardo", "rebote", "buscar"]
const ID_BRASERO: String = "cebo_br"
const ID_GOBLIN: String = "cebo_goblin"
const ID_VIGIA: String = "cebo_vg"
const ID_REJA: String = "cebo_rj"
const ID_COFRE: String = "cebo_cofre"

var _modelo: Variant = null            ## el Pj3D del goblin: el de un muerto se queda aunque su Combate3D ya no esté
var _listo: bool = false
var _brasero_txt: Label = null
var _goblin_txt: Label = null
var _t: float = 0.0


func _ready() -> void:
	_montar_panel()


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
	_rotulo(caja, 14).text = "Alt+F6 · reponer el goblin"
	_brasero_txt = _rotulo(caja, 16)
	_goblin_txt = _rotulo(caja, 16)
	_pintar()


func _rotulo(caja: VBoxContainer, cuerpo: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", cuerpo)
	l.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	caja.add_child(l)
	return l


func _puzle() -> Puzle3D:
	return get_parent().get_node_or_null("Puzles") as Puzle3D


func _lanzador() -> Lanzador3D:
	return get_tree().get_first_node_in_group("spellcaster") as Lanzador3D


func _pieza(id: String) -> Variant:
	var z: Puzle3D = _puzle()
	if z == null or not z.listo:
		return null
	for pz in z.piezas():
		if pz.id == id:
			return pz
	return null


## El nodo de una pieza, o null si no está o ya se liberó.
func _nodo(id: String) -> Node:
	var pz: Variant = _pieza(id)
	if pz == null:
		return null
	var n: Variant = pz.nodo
	if not is_instance_valid(n) or (n as Node).is_queued_for_deletion():
		return null
	return n as Node


## Espera a que el nivel esté montado (piezas y jugadora) y desbloquea los glifos: para entonces `aplicar_progresion` ya ha puesto el kit.
func _preparar() -> bool:
	var z: Puzle3D = _puzle()
	var lz: Lanzador3D = _lanzador()
	if z == null or not z.listo or lz == null or lz.jugador == null:
		return false
	for g in GLIFOS:
		Repertoire.unlock_sigil(String(g))
	return true


func _process(delta: float) -> void:
	if not _listo:
		_listo = _preparar()
		return
	var c: Combate3D = _nodo(ID_GOBLIN) as Combate3D
	if c != null and c.pj != null:
		_modelo = c.pj
	_t -= delta
	if _t <= 0.0:
		_t = 0.1
		_pintar()


## Repone la sala. Devuelve true si hay goblin nuevo.
func reponer() -> bool:
	if not _listo:
		return false
	var z: Puzle3D = _puzle()
	var mundo: Node = get_parent()
	var lz: Lanzador3D = _lanzador()

	# Lo que anda suelto: fuegos de Suelo, avisos de ataque.
	for s in lz.suelos_vivos():
		(s as GlifoSuelo).retirar("sala_repuesta")
	for av in get_tree().get_nodes_in_group(AvisoAtaque3D.GRUPO):
		(av as AvisoAtaque3D).cancelar()

	# El goblin, como en `tapadera_prueba`: se retira con su modelo y se vuelve a crear como al cargar.
	var pz: Variant = _pieza(ID_GOBLIN)
	var viejo: Combate3D = _nodo(ID_GOBLIN) as Combate3D
	if viejo != null:
		viejo.name = String(viejo.name) + "_fuera"       # que el nuevo pueda llamarse como la pieza
		viejo.retirar()
	if is_instance_valid(_modelo):
		var lista: Variant = mundo.get("_goblins")
		if lista is Array:
			(lista as Array).erase(_modelo)
		(_modelo as Node).queue_free()
	_modelo = null
	pz.nodo = null
	z.call("_crear", pz)

	# El vigía, después del goblin: recuerda que ya lo lanzó y a quién vigilaba. Ninguna regla cuelga de él.
	var pv: Variant = _pieza(ID_VIGIA)
	var vg: Node = _nodo(ID_VIGIA)
	if vg != null:
		vg.name = String(vg.name) + "_fuera"
		vg.set_process(false)
		vg.queue_free()
	pv.nodo = null
	z.call("_crear", pv)

	var br: Reactivo3D = _nodo(ID_BRASERO) as Reactivo3D
	if br != null and br.is_lit:
		br.call("_apagar_fuente", Mundo3D.R_CONSUMIDO)
	var rj: Node = _nodo(ID_REJA)
	var cofre: Node = _nodo(ID_COFRE)
	if rj != null and cofre != null:
		rj.call("abrir" if bool(cofre.get("es_abierto")) else "cerrar")

	var j: Jugador3D = lz.jugador as Jugador3D
	if j != null and not j.muerto:
		j.vida = Estado.i().vida_max
		j.tinta.rellenar()
		j.vida_cambiada.emit(j.vida, Estado.i().vida_max)
	var nuevo: bool = _nodo(ID_GOBLIN) != null
	PlayLog.event("cebo_repuesto", {"goblin": nuevo})
	_pintar()
	return nuevo


func _pintar() -> void:
	if _brasero_txt == null:
		return
	var br: Reactivo3D = _nodo(ID_BRASERO) as Reactivo3D if _listo else null
	if br != null and br.is_lit:
		var queda: float = maxf(0.0, float(br.rele_dura) - float(br.get("_t_rele")))
		_brasero_txt.text = "Brasero: encendido, le quedan %s s" % ("%.1f" % queda).replace(".", ",")
	else:
		_brasero_txt.text = "Brasero: apagado"
	var c: Combate3D = _nodo(ID_GOBLIN) as Combate3D if _listo else null
	var estado: String = "vencido (Alt+F6)"
	if not _listo:
		estado = "—"
	elif c != null and not c.muerto:
		estado = "va a por ti" if c.objetivo != null or c.estado in ["persigue", "busca", "oye", "cebo"] else "en su sitio"
	_goblin_txt.text = "Goblin: %s" % estado


func _input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k == null or not k.pressed or k.echo or not k.alt_pressed or k.ctrl_pressed or k.keycode != TECLA_REPONER:
		return
	reponer()
	get_viewport().set_input_as_handled()

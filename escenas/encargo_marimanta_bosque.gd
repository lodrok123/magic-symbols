extends Node
## 16/12/2026 · EL ENCARGO DE MARIMANTA EN CUALQUIER BOSQUE (ruta de la demo). Hasta hoy solo lo sabía hacer el Bosque_02 antiguo (`bosque_02_3d.gd`), que
## ya no está en la ruta. Este nodo se cuelga de la escena del bosque que pide el encargo (`Cartografia.NIVEL_ENCARGO`, hoy BosqueProto02) y hace lo mismo:
##   · cartografía las casillas que ve Mid (`Cartografia.registrar`) y avisa al llegar a la meta;
##   · pone en el suelo el helecho (planta) y el nido (criatura), que se anotan con E (`EncargoMarimanta.anotar`);
##   · tiene la misión al día con la flecha del borde de pantalla en el siguiente punto y, al final, en la salida a Monte Sumicio.
## Las casillas son del mapa del nivel: si se rehace el mapa, se cambian aquí (exportadas, se tocan en el inspector).

@export var celda_planta: Vector2i = Vector2i(16, 47)       ## claro del puente del aliviadero (oeste), del lado que se alcanza sin resolverlo
@export var celda_criatura: Vector2i = Vector2i(50, 73)     ## orilla del arroyo, junto al muíño (sur)
@export var celda_vuelta: Vector2i = Vector2i(82, 2)        ## la salida a Monte Sumicio
@export var modelo_planta: String = "helecho_ancho"
@export var modelo_criatura: String = "nido"

const ALCANCE_E: float = 2.7            ## u (la casilla mide 2,3): como hablar con la gente
const T_SONDEO: float = 0.1
const T_AVISO: float = 6.0

var _mundo: Node = null
var _t: float = 0.0
var _aviso: Label = null
var _t_aviso: float = 0.0
var marcas: Array = []                  ## los dos modelos puestos (lo leen las pruebas)


func _ready() -> void:
	_mundo = get_parent()
	var nivel: String = String(_mundo.get("nivel")) if _mundo != null and _mundo.get("nivel") != null else ""
	if nivel != Cartografia.NIVEL_ENCARGO:
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	Cartografia.preparar_desde_mapa(nivel)
	var capa := CanvasLayer.new()
	capa.layer = 6
	add_child(capa)
	_aviso = Label.new()
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_aviso.offset_top = -150.0
	_aviso.offset_bottom = -110.0
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_size_override("font_size", 22)
	_aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	_aviso.add_theme_constant_override("outline_size", 6)
	capa.add_child(_aviso)
	_poner_marcas.call_deferred()


## El helecho y el nido, de adorno (sin colisión): el sitio donde se pulsa E.
func _poner_marcas() -> void:
	for par in [[celda_planta, modelo_planta], [celda_criatura, modelo_criatura]]:
		var v: Node3D = Pieza3D.crear_visual(String(par[1]))
		if v == null:
			continue
		var c: Vector2i = par[0]
		v.name = "Encargo_" + String(par[1])
		_mundo.add_child(v)
		v.global_position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		marcas.append(v)


func _jugador_pos() -> Variant:
	var jug: Node = Niveles._jugador(get_tree())
	if jug == null:
		return null
	var pj: Node3D = jug.get("pj") as Node3D
	return pj.global_position if pj != null else (jug as Node3D).global_position


func _physics_process(delta: float) -> void:
	if _t_aviso > 0.0:
		_t_aviso -= delta
		if _t_aviso <= 0.0 and _aviso != null:
			_aviso.text = ""
	_t -= delta
	if _t > 0.0:
		return
	_t = T_SONDEO
	var yo: Variant = _jugador_pos()
	if yo == null:
		return
	var antes: int = Cartografia.porcentaje()           # `registrar` no apunta nada sin el encargo (Cartografia.desbloqueado)
	if Cartografia.registrar(Terreno3D.celda_de(yo as Vector3)) and antes < Cartografia.META and Cartografia.porcentaje() >= Cartografia.META:
		decir("Mapa del bosque cartografiado al %d %%. Ya puedes enseñárselo a Marimanta." % Cartografia.porcentaje())
	EncargoMarimanta.sincronizar()
	var mi: Misiones = Misiones.i()
	if mi.existe(EncargoMarimanta.MISION):
		mi.fijar_punto(EncargoMarimanta.MISION, _punto(celda_planta), 1)
		mi.fijar_punto(EncargoMarimanta.MISION, _punto(celda_criatura), 2)
		mi.fijar_punto(EncargoMarimanta.MISION, _punto(celda_vuelta), 3)


func _punto(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


## El punto del encargo al alcance de E (1 planta, 2 criatura), o -1.
func encargo_cercano(yo: Vector3) -> int:
	for par in [[1, celda_planta], [2, celda_criatura]]:
		var d: Vector3 = _punto(par[1]) - yo
		d.y = 0.0
		if d.length() <= ALCANCE_E:
			return int(par[0])
	return -1


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.is_action_pressed("interactuar") or (ev as InputEventKey).echo:
		return
	var yo: Variant = _jugador_pos()
	if yo == null:
		return
	var i: int = encargo_cercano(yo as Vector3)
	if i < 0:
		return
	decir(EncargoMarimanta.anotar(i))
	get_viewport().set_input_as_handled()


func decir(texto: String) -> void:
	if _aviso != null:
		_aviso.text = texto
	_t_aviso = T_AVISO

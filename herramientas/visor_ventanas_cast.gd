extends Control

## Instrumentación de laboratorio. No toca el flujo de lanzamiento.
const HITOS := ["preparacion", "nace", "disparo", "permiso", "cierre"]
const NOMBRES := ["Preparación", "Gesto", "Disparo", "Marcha / página", "Cierre"]
const COLORES := ["a5b4fc", "f9be67", "53e4de", "9ce798", "ee9ac6"]
var marcas := {}
var accion := -1
var _inicio := 0.0
var _reloj: Node
var _j: Jugador3D
var _csv: FileAccess

static func montar(j: Jugador3D, reloj: Node, carpeta: String) -> Control:
	var capa := CanvasLayer.new()
	capa.layer = 100
	j.add_child(capa)
	var visor := new()
	capa.add_child(visor)
	visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visor.position = Vector2(12, 12)
	visor.size = Vector2(458, 162)
	visor._j = j
	visor._reloj = reloj
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(carpeta))
	visor._csv = FileAccess.open(carpeta.path_join("ventanas.csv"), FileAccess.WRITE)
	visor._csv.store_line("accion,hito,frame,segundos,cola_juego")
	j.hito_cast.connect(visor._anotar)
	var c := j.pj.casteo_libro()
	if c != null:
		c.nace.connect(visor._nace)
	return visor

func _nace(_p: Vector3, _d: Vector3) -> void:
	_anotar(_j.accion_cast, "nace", _j._t_cola_lanzar)

func _anotar(id: int, h: String, cola: float) -> void:
	if h == "preparacion":
		accion = id
		_inicio = _reloj.get("t")
		marcas.clear()
	if id != accion:
		return
	var t := float(_reloj.get("t")) - _inicio
	marcas[h] = t
	_csv.store_line(",".join([id, h, Engine.get_process_frames(), t, cola]))
	_csv.flush()
	queue_redraw()

func _draw() -> void:
	if accion < 0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("101422ed"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(14, 22), "GRIMORIO    /    %03d" % accion, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	var dur := maxf(1.0, float(marcas.values().max()))
	for i in HITOS.size():
		var y := 43.0 + i * 25
		var col := Color(COLORES[i])
		draw_string(font, Vector2(14, y + 4), NOMBRES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
		draw_line(Vector2(133, y), Vector2(372, y), Color("4b5163"), 1)
		if marcas.has(HITOS[i]):
			var t := float(marcas[HITOS[i]])
			draw_circle(Vector2(133 + 239 * t / dur, y), 4, col)
			draw_string(font, Vector2(382, y + 4), "%.3f s" % t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)

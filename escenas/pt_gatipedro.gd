extends Node
## 27/12/2026 · SALA DE PRUEBA DEL GATIPEDRO (nivel PtGatipedro, tools\probar_gatipedro.cmd). Pone lo que el mapa no sabe escribir: el charco que no se
## seca (línea «; charco x0,y0..x1,y1»), la luz de cada estación y la ayuda para ajustar.
##
## Teclas (solo en esta sala; todas las F sueltas son ya de la maqueta, así que van con Ctrl):
##   Ctrl+F2  los cinco valores y la acción en curso sobre cada gato (empieza apagada)
##   Ctrl+F4  apaga y enciende las travesuras (`Gatopedro3D.TRAVESURAS`)
##   Y        reinicia la sala (también Esc y R, como en cualquier nivel)

const RUTA_MAPA: String = "res://mundo/datos_nivel/mapas/PtGatipedro.txt"
## Luces cálidas repartidas por cada estación (casillas), para que se vea a los gatos lejos del halo de la jugadora.
const LUCES: Array[Vector2i] = [Vector2i(3, 3), Vector2i(8, 3), Vector2i(3, 8), Vector2i(8, 8), Vector2i(14, 3), Vector2i(20, 3), Vector2i(14, 8), Vector2i(20, 8),
	Vector2i(17, 5), Vector2i(26, 3), Vector2i(30, 3), Vector2i(26, 8), Vector2i(30, 8), Vector2i(34, 3), Vector2i(34, 8)]
const ALTO_LUZ: float = 3.2
const ALTO_ROTULO: float = 0.55

## Otra sala que reaproveche este guion (pt_despensa_gatipedros.gd) pone aquí su mapa y sus luces antes de `super()` en `_ready`.
var ruta_mapa: String = RUTA_MAPA
var luces: Array[Vector2i] = LUCES
var mundo: Node3D = null
var montado: bool = false
var ayuda: bool = false
var charco: Array[Vector2i] = []
var _rotulos: Dictionary = {}          ## Gatopedro3D -> Label3D
var _aviso: Label = null


func _ready() -> void:
	mundo = get_parent() as Node3D
	var capa := CanvasLayer.new()
	capa.layer = 6
	add_child(capa)
	_aviso = Label.new()
	_aviso.add_theme_font_size_override("font_size", 14)
	_aviso.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	_aviso.add_theme_color_override("font_shadow_color", Color.BLACK)
	_aviso.visible = false
	_aviso.position = Vector2(16.0, 180.0)
	capa.add_child(_aviso)


func _exit_tree() -> void:
	Gatopedro3D.TRAVESURAS = true


func _process(_delta: float) -> void:
	if not montado:
		_montar()
		return
	if ayuda:
		_pintar_ayuda()


## El terreno y los gatos se montan unos fotogramas después que la escena.
func _montar() -> void:
	var l: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if l == null or l.jugador == null or not Terreno3D.datos_propios or Terreno3D.estados == null or gatos().is_empty():
		return
	montado = true
	charco = celdas_del_charco(ruta_mapa)
	for c in charco:
		Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, true, 1.0, 0.0)      # 0 = no caduca
	for c in luces:
		var luz := OmniLight3D.new()
		luz.name = "LuzEstacion_%d_%d" % [c.x, c.y]
		luz.light_color = Color(1.0, 0.82, 0.58)
		luz.light_energy = 2.2
		luz.light_specular = 0.1
		luz.omni_range = Terreno3D.casilla * 4.5
		luz.omni_attenuation = 0.7
		mundo.add_child(luz)
		luz.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c) + ALTO_LUZ)


static func celdas_del_charco(ruta: String = RUTA_MAPA) -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	var re: RegEx = RegEx.create_from_string("(?m)^; charco (\\d+),(\\d+)\\.\\.(\\d+),(\\d+)")
	for m in re.search_all(FileAccess.get_file_as_string(ruta)):
		for y in range(m.get_string(2).to_int(), m.get_string(4).to_int() + 1):
			for x in range(m.get_string(1).to_int(), m.get_string(3).to_int() + 1):
				res.append(Vector2i(x, y))
	return res


func gatos() -> Array[Gatopedro3D]:
	var res: Array[Gatopedro3D] = []
	for n in mundo.get_children():
		if n is Gatopedro3D:
			res.append(n as Gatopedro3D)
	return res


func _unhandled_key_input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k == null or not k.pressed or k.echo or k.alt_pressed or k.ctrl_pressed or k.keycode != KEY_Y:
		return
	get_viewport().set_input_as_handled()
	reiniciar()


## Con Ctrl hay que ir por `_input`: la maqueta mira solo la tecla F y haría lo suyo además.
func _input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k == null or not k.pressed or k.echo or not k.ctrl_pressed or k.alt_pressed:
		return
	match k.keycode:
		KEY_F2:
			poner_ayuda(not ayuda)
		KEY_F4:
			poner_travesuras(not Gatopedro3D.TRAVESURAS)
		_:
			return
	get_viewport().set_input_as_handled()


func poner_ayuda(si: bool) -> void:
	ayuda = si
	_aviso.visible = si
	for n in _rotulos.values():
		if is_instance_valid(n):
			(n as Label3D).visible = si
	if si:
		_pintar_ayuda()


func poner_travesuras(si: bool) -> void:
	Gatopedro3D.TRAVESURAS = si
	PlayLog.event("gatipedro_travesuras", {"activas": si})
	if ayuda:
		_pintar_ayuda()


func _pintar_ayuda() -> void:
	_aviso.text = "AYUDA DEL GATIPEDRO\nSal seca: pared para el gato (también huyendo)\nSal + tú sin otra salida: atrápalo (E)\nCon agua la estornuda; el fuego la seca\nCtrl+F2 · valores\nCtrl+F4 · travesuras: %s\nY · reiniciar" % ("sí" if Gatopedro3D.TRAVESURAS else "no")
	for g in gatos():
		var r: Label3D = _rotulos.get(g) as Label3D
		if r == null:
			r = Label3D.new()
			r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			r.no_depth_test = true
			r.fixed_size = true
			r.pixel_size = 0.0007
			r.font_size = 26
			r.outline_size = 8
			r.modulate = Color(1.0, 0.95, 0.8)
			r.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			mundo.add_child(r)
			_rotulos[g] = r
		r.visible = true
		r.position = g.position + Vector3(0.0, g.altura + ALTO_ROTULO, 0.0)
		r.text = texto_de(g)


func texto_de(g: Gatopedro3D) -> String:
	var accion: String = g.arbitro.actual if g.arbitro.actual != "" else g.estado
	return "%s · %s\nhambre %d · sueño %d · miedo %d\nagua %d · onírica %d" % [g.apodo, accion, roundi(g.hambre), roundi(g.somnolencia), roundi(g.miedo),
		roundi(g.agua), roundi(g.onirica)]


func reiniciar() -> void:
	var arbol: SceneTree = get_tree()
	var ruta: String = arbol.current_scene.scene_file_path if arbol.current_scene != null else ""
	if ruta == "":
		arbol.reload_current_scene()
	elif not Niveles.entrando and not Niveles.en_curso:
		Niveles.entrar(arbol, ruta, true)

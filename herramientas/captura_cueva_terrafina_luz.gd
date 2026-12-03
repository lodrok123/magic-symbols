extends "res://herramientas/escenario_base.gd"
## CAPTURAS de la PRUEBA DE LUZ de la Cueva de Terra Fina (3/12/2026; escenas/PruebaCuevaTerrafinaLuz.tscn, reglas escenas/cueva_terrafina_luz.gd).
## Cada sala de `SITIOS` con cada luz de `LUCES`, con la cámara del juego, y una LÁMINA por sala (las luces en rejilla) y una por luz (las salas).
## Comprueba además que la escena carga sin avisos de piezas que falten. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_cueva_terrafina_luz.gd [-- carpeta]
## Por defecto escribe en docs/capturas/cueva_terrafina_luz/.

const RUTA: String = "res://escenas/PruebaCuevaTerrafinaLuz.tscn"
const TAM_VENTANA: Vector2i = Vector2i(1280, 720)
const MINI: Vector2i = Vector2i(640, 360)          ## tamaño de cada foto dentro de la lámina
const TAM_CAMARA: float = 18.0                     ## tamaño de la cámara ortogonal (más grande = se ve más sala)

var _dir: String = "res://docs/capturas/cueva_terrafina_luz"
var _fotos: Dictionary = {}       ## "sitio|luz" -> Image


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "":
		_dir = a[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir) if _dir.begins_with("res://") else _dir)
	root.get_window().size = TAM_VENTANA
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, false)
	if maqueta == null:
		quit(1)
		return
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	var reglas: Node = maqueta.get_node_or_null("Reglas")
	_ok("1 están las reglas de la prueba de luz", reglas != null)
	if reglas == null:
		quit(1)
		return
	while int(reglas.call("luz_actual")) < 0:
		await process_frame
	var pz: Node = maqueta.get_node_or_null("Puzles")
	var avisos: Array = pz.get("avisos") if pz != null else []
	_ok("2 Puzle3D carga el mapa sin avisos", avisos.is_empty(), str(avisos.slice(0, 6)))
	_ocultar_ui(root)
	var luces: Array = reglas.get("LUCES")
	var sitios: Array = reglas.get("SITIOS")
	for i in range(sitios.size()):
		reglas.call("ir_a", i)
		await avanzar(40)
		maqueta.set("_tam_camara", TAM_CAMARA)
		var cam: Camera3D = maqueta.get("_camara") as Camera3D
		if cam != null:
			cam.size = TAM_CAMARA
		await avanzar(10)
		for j in range(luces.size()):
			reglas.call("poner_luz", j)
			await avanzar(12)
			await RenderingServer.frame_post_draw
			var img: Image = root.get_viewport().get_texture().get_image()
			var nombre: String = "%s_luz%d" % [String(sitios[i][0]), j + 1]
			img.save_png(_ruta(nombre + ".png"))
			img.resize(MINI.x, MINI.y, Image.INTERPOLATE_BILINEAR)
			_fotos["%d|%d" % [i, j]] = img
	# Láminas: una por sala (todas las luces) y una por luz (todas las salas).
	for i in range(sitios.size()):
		var lista: Array = []
		for j in range(luces.size()):
			lista.append(_fotos["%d|%d" % [i, j]])
		_lamina(lista, "lamina_sala_%s.png" % String(sitios[i][0]))
	for j in range(luces.size()):
		var lista2: Array = []
		for i in range(sitios.size()):
			lista2.append(_fotos["%d|%d" % [i, j]])
		_lamina(lista2, "lamina_luz%d.png" % (j + 1))
	print("Capturas en ", _dir)
	quit(_fallos)


func _lamina(imgs: Array, nombre: String) -> void:
	var cols: int = 3 if imgs.size() > 4 else 2
	var filas: int = int(ceil(float(imgs.size()) / float(cols)))
	var lam := Image.create(MINI.x * cols, MINI.y * filas, false, Image.FORMAT_RGBA8)
	lam.fill(Color(0.05, 0.05, 0.06))
	for k in range(imgs.size()):
		var im: Image = imgs[k]
		im.convert(Image.FORMAT_RGBA8)
		lam.blit_rect(im, Rect2i(Vector2i.ZERO, MINI), Vector2i((k % cols) * MINI.x, (k / cols) * MINI.y))
	lam.save_png(_ruta(nombre))


func _ruta(nombre: String) -> String:
	return (ProjectSettings.globalize_path(_dir) if _dir.begins_with("res://") else _dir).path_join(nombre)


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer and h.name != "HudLuzCueva":
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)

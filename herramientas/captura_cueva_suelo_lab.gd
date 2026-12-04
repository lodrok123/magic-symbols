extends "res://herramientas/escenario_base.gd"
## CAPTURAS DEL LABORATORIO DE SUELO de la Cueva de Terra Fina (4/12/2026; escenas/cueva_suelo_lab.gd). Cada prueba de PRUEBAS en dos sitios
## (la charca de cristales y la galería de raíces) con la cámara del juego, y una LÁMINA por tanda (A-G) y sitio, con la prueba 0 (el suelo de
## ahora) siempre la primera para comparar. Con «-- carpeta finalistas 41,42,…» hace además la lámina final con esas pruebas en los dos sitios.
## NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_cueva_suelo_lab.gd -- <carpeta> [solo=n,n,…] [final=n,n,…]

const RUTA: String = "res://escenas/PruebaCuevaTerrafinaLuz.tscn"
const TAM_VENTANA: Vector2i = Vector2i(1280, 720)
const MINI: Vector2i = Vector2i(640, 360)
const CAMARA: float = 14.0
const VISTAS: Array = [["charca", 2, 14.0], ["galeria", 1, 14.0], ["cerca", 2, 8.0]]      ## [nombre, índice de SITIOS de las reglas, tamaño de cámara]

var _dir: String = ""
var _fotos: Dictionary = {}      ## "n|vista" -> Image (pequeña)


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ProjectSettings.globalize_path("res://docs/capturas/cueva_suelo_lab")
	var solo: Array = []
	var final: Array = []
	var limpio: bool = false       ## «limpio»: sin rótulo y sin titileo de las luces (para comparar pasos con tools/laminas_suelo_marcadas.py)
	for arg in a:
		if String(arg) == "limpio":
			limpio = true
			LuzTitila3D.activo = false
		elif String(arg).begins_with("solo="):
			for x in String(arg).substr(5).split(","):
				solo.append(int(x))
		elif String(arg).begins_with("final="):
			for x in String(arg).substr(6).split(","):
				final.append(int(x))
	DirAccess.make_dir_recursive_absolute(_dir)
	root.get_window().size = TAM_VENTANA
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, false)
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	var reglas: Node = maqueta.get_node_or_null("Reglas")
	var t0: int = Time.get_ticks_msec()
	while (reglas.get("lab") == null or not bool(reglas.get("lab").get("listo"))) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var lab: Node = reglas.get("lab")
	_ok("1 el laboratorio de suelo está listo", lab != null and bool(lab.get("listo")))
	if lab == null or not bool(lab.get("listo")):
		quit(1)
		return
	lab.set("_cam0", CAMARA)
	_ocultar_ui(root)
	var pruebas: Array = lab.get("PRUEBAS")
	var lista: Array = []
	for i in range(pruebas.size()):
		var n: int = int(pruebas[i]["n"])
		if solo.is_empty() or n == 0 or solo.has(n) or final.has(n):
			lista.append(i)
	for v in VISTAS:
		reglas.call("ir_a", int(v[1]))
		lab.set("_cam0", float(v[2]))
		await avanzar(40)
		for i in lista:
			lab.call("aplicar", i)
			if limpio:
				var hud: Node = reglas.get_node_or_null("HudLuzCueva")
				if hud != null:
					(hud as CanvasLayer).visible = false
			await avanzar(14)
			await RenderingServer.frame_post_draw
			var img: Image = root.get_viewport().get_texture().get_image()
			var n2: int = int(pruebas[i]["n"])
			img.save_png(_dir.path_join("prueba_%02d_%s.png" % [n2, String(v[0])]))
			img.resize(MINI.x, MINI.y, Image.INTERPOLATE_BILINEAR)
			_fotos["%d|%s" % [n2, String(v[0])]] = img
	# Láminas por tanda: la prueba 0 y las de la tanda.
	var tandas: Dictionary = {}
	for p in pruebas:
		if String(p["tanda"]) != "":
			if not tandas.has(p["tanda"]):
				tandas[p["tanda"]] = []
			tandas[p["tanda"]].append(int(p["n"]))
	for t in tandas:
		for v in VISTAS:
			var imgs: Array = []
			for n3 in [0] + tandas[t]:
				var k: String = "%d|%s" % [n3, String(v[0])]
				if _fotos.has(k):
					imgs.append(_fotos[k])
			if imgs.size() > 1:
				_lamina(imgs, "lamina_%s_%s.png" % [String(t), String(v[0])], 4)
	# Lámina final: cada finalista en una fila con sus dos vistas.
	if not final.is_empty():
		var imgs2: Array = []
		for n4 in final:
			for v in VISTAS:
				var k2: String = "%d|%s" % [n4, String(v[0])]
				if _fotos.has(k2):
					imgs2.append(_fotos[k2])
		_lamina(imgs2, "lamina_FINAL.png", VISTAS.size())
	print("Capturas en ", _dir)
	quit(_fallos)


func _lamina(imgs: Array, nombre: String, cols: int) -> void:
	var filas: int = int(ceil(float(imgs.size()) / float(cols)))
	var lam := Image.create(MINI.x * cols, MINI.y * filas, false, Image.FORMAT_RGBA8)
	lam.fill(Color(0.05, 0.05, 0.06))
	for k in range(imgs.size()):
		var im: Image = imgs[k]
		im.convert(Image.FORMAT_RGBA8)
		lam.blit_rect(im, Rect2i(Vector2i.ZERO, MINI), Vector2i((k % cols) * MINI.x, (k / cols) * MINI.y))
	lam.save_png(_dir.path_join(nombre))


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer and h.name != "HudLuzCueva":
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)

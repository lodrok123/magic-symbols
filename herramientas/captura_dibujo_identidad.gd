extends "res://herramientas/escenario_base.gd"
## CAPTURAS de «reforzar la identidad del dibujo» (22/12/2026). CON ventana:
##   godot --fixed-fps 60 --path E:\magic-symbols --script res://herramientas/captura_dibujo_identidad.gd -- <carpeta> [<escena>]
## Los nombres de las tres páginas abajo, y las runas de la jugadora sobre el libro al apuntar (fuego sin círculo, agua con él) y al lanzar.

const TintaViva = preload("res://presentacion/ui/tinta_viva.gd")
const ESCENA: String = "res://escenas/PruebaBosque01Prototipo01.tscn"
var _dir: String = ""


func foto(nombre: String, zona: Rect2i = Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(nombre + ".png"))
	if zona.size != Vector2i.ZERO:
		var r: Image = img.get_region(zona)
		r.resize(zona.size.x * 3, zona.size.y * 3, Image.INTERPOLATE_LANCZOS)
		r.save_png(_dir.path_join(nombre + "_cerca.png"))
	print("CAPTURA ", nombre)


## Una letra torcida, como de una mano.
func _letra(simbolo: String, semilla: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var salida: Array = []
	for l in LibroRojo.polilineas(simbolo):
		var r: PackedVector2Array = TintaViva.remuestrear(l, 12)
		var giro: float = rng.randf_range(-0.12, 0.12)
		for i in range(r.size()):
			r[i] = r[i].rotated(giro) + Vector2(sin(float(i) * 0.9 + rng.randf()), cos(float(i) * 0.7 + rng.randf())) * 0.03
		salida.append(r)
	return TintaViva.a_numeros(TintaViva.normalizar(salida))


func _pagina(i: int, sello: String, glifos: Array, nombre: String = "") -> void:
	lanzador.select_page(i)
	lanzador.clear_sequence()
	lanzador.place_element(sello)
	lanzador.poner_letra("sello", sello, _letra(sello, 3 + i))
	for k in range(glifos.size()):
		lanzador.add_sigil(Grimorio.dir_corona(k), glifos[k])
		lanzador.poner_letra(Grimorio.clave_letra(Grimorio.dir_corona(k)), glifos[k], _letra(glifos[k], 20 + i * 5 + k))
	if nombre != "":
		lanzador.renombrar_pagina(i, nombre)


func _alrededor_del_libro() -> Rect2i:
	var vp: Viewport = root.get_viewport()
	var p: Vector2 = vp.get_camera_3d().unproject_position(lanzador.pos_libro())
	return Rect2i(Vector2i(p) - Vector2i(140, 130), Vector2i(280, 220))


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://docs/capturas/dibujo_identidad_2026-12-22")
	DirAccess.make_dir_recursive_absolute(_dir)
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1600, 900)
	kit_de_pruebas = false
	await cargar(args[1] if args.size() > 1 else ESCENA, false)
	await avanzar(20)
	for g in ["flecha", "muro", "rebote", "repeticion"]:
		Repertoire.unlock_sigil(g)
	Repertoire.unlock_element("agua")
	Repertoire.max_sigils_per_page = 4
	_pagina(0, "fuego", ["flecha", "flecha", "rebote"], "La que rebota")
	_pagina(1, "fuego", ["linea_z"])
	_pagina(2, "agua", ["flecha", "repeticion"])
	lanzador.select_page(0)
	await avanzar(4)
	await foto("1_hud_al_cambiar", Rect2i(500, 760, 600, 140))
	await avanzar(130)
	await foto("2_hud_tres_nombres", Rect2i(500, 760, 600, 140))
	for i in [0, 2]:
		lanzador.cast_page(i)
		await avanzar(30)
		await foto("3_apuntar_%d_a_medias" % i, _alrededor_del_libro())
		await avanzar(60)
		await foto("4_apuntar_%d" % i, _alrededor_del_libro())
		lanzador._cancelar_modo()
		await avanzar(60)
	_ok("capturas hechas", true)
extends "res://herramientas/escenario_base.gd"
## CAPTURAS de «dibujar con gusto» (21/12/2026; docs/PROPUESTA_DIBUJO_SATISFACTORIO_2026-12-21.md). CON ventana:
##   godot --fixed-fps 60 --path E:\magic-symbols --script res://herramientas/captura_dibujo_satisfactorio.gd -- <carpeta> [<escena>]
## Dibuja con eventos de ratón de verdad, con el pulso torcido de una mano: la tinta a medias, el vuelo del sello, los huecos con la letra de la jugadora y el esquema de casillas, qué haría una
## nota con el ratón encima, el tramo malo señalado, y la runa camino de la mano al cerrar.

const ESCENA: String = "res://escenas/PruebaPtNuevos1.tscn"
var _dir: String = ""
var _lr: LibroRojo = null
var _rng := RandomNumberGenerator.new()


func foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("CAPTURA ", nombre)


func _boton(p: Vector2, pulsado: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pulsado
	ev.position = p
	_lr._gui_input(ev)


func _mover(p: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = p
	_lr._gui_input(ev)


## Un trazo a mano por estos puntos (en unidades de `lado`), con las esquinas lentas y los tramos rápidos. `hasta` < 1 lo deja a medias, sin soltar.
func _dibujar(v: Array, lado: float = 120.0, hasta: float = 1.0) -> void:
	var c: Vector2 = _lr.zona_trazado()["centro"]
	var caja := Rect2(v[0], Vector2.ZERO)
	for p in v:
		caja = caja.expand(p)
	var pts := PackedVector2Array()
	for i in range(1, v.size()):
		var n: int = 14
		var comba: float = _rng.randf_range(-0.05, 0.05)
		for k in range(n + (1 if i == v.size() - 1 else 0)):
			var t: float = float(k) / float(n)
			t = t * t * (3.0 - 2.0 * t)
			var a: Vector2 = v[i - 1]
			var b: Vector2 = v[i]
			var q: Vector2 = a.lerp(b, t) + (b - a).orthogonal() * comba * sin(PI * t)
			pts.append(c + (q - caja.get_center()) * lado + Vector2(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.8, 0.8)))
	_boton(pts[0], true)
	var tope: int = int(float(pts.size() - 1) * hasta)
	for i in range(1, tope + 1):
		_mover(pts[i])
		await process_frame
	if hasta >= 1.0:
		_boton(pts[pts.size() - 1], false)


const FUEGO: Array = [Vector2(0.55, -0.8), Vector2(-0.35, 0.0), Vector2(0.5, 0.85)]
const FLECHA: Array = [Vector2(0.5, -0.4), Vector2(0.05, -0.85), Vector2(-0.05, 0.85), Vector2(-0.5, 0.4)]
const FLECHA_CORTA: Array = [Vector2(-0.05, 0.85), Vector2(0.0, -0.85), Vector2(0.5, -0.4)]
const FLECHA_MALA: Array = [Vector2(0.5, -0.4), Vector2(0.05, -0.9), Vector2(-0.02, 0.7), Vector2(0.75, 0.75)]


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://docs/capturas/dibujo_satisfactorio_2026-12-21")
	DirAccess.make_dir_recursive_absolute(_dir)
	_rng.seed = 7
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1600, 900)
	kit_de_pruebas = false
	await cargar(args[1] if args.size() > 1 else ESCENA, false)
	await avanzar(20)
	Repertoire.unlock_sigil("muro")
	Repertoire.unlock_sigil("rebote")
	Repertoire.max_sigils_per_page = 4
	lanzador.select_page(0)
	lanzador.clear_sequence()
	_lr = lanzador.libro_rojo
	_lr.abrir()
	_lr.elegir_destino("nucleo")
	await avanzar(5)
	await _dibujar(FUEGO, 130.0, 0.8)
	await foto("1_tinta_a_medias")
	_lr._dibujando = false                      # se deja a medias: soltarlo aquí ya sería fuego
	_lr._trazo = PackedVector2Array()
	_lr.elegir_destino("nucleo")
	await _dibujar(FUEGO, 130.0)
	for i in range(3):
		await avanzar(6)
		await foto("2_vuelo_%d" % i)
	await avanzar(6)
	await foto("2_vuelo_llega")
	await avanzar(30)
	await _dibujar(FLECHA, 130.0)
	await avanzar(26)
	await foto("3_flecha_recien_escrita")
	await avanzar(60)
	await _dibujar(FLECHA_CORTA, 130.0)
	await avanzar(120)
	await foto("4_dos_flechas")
	for nota in ["nota:rebote", "nota:muro"]:
		if _lr._botones.has(nota):
			_mover((_lr._botones[nota] as Rect2).get_center())
			await avanzar(10)
			await foto("5_raton_sobre_%s" % String(nota).substr(5))
	_mover(_lr.pos_hueco(0))
	await avanzar(10)
	await foto("6_raton_sobre_hueco")
	_mover(Vector2(5.0, 5.0))
	await _dibujar(FLECHA_MALA, 130.0)
	await avanzar(80)
	await foto("7_tramo_malo")
	_lr.elegir_destino("hueco:2")
	lanzador.clear_sequence()
	lanzador.place_element("agua")
	_lr.elegir_destino("hueco:0")
	await _dibujar([Vector2(0.03, -0.9), Vector2(-0.02, 0.9)], 130.0)
	await avanzar(120)
	await foto("8_muro_de_agua")
	_lr.cerrar()
	for i in range(4):
		await avanzar(5)
		await foto("9_a_la_mano_%d" % i)
	_ok("capturas hechas", true)

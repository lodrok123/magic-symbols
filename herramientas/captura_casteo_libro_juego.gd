extends "res://herramientas/escenario_base.gd"
## SOLO CAPTURA (9/12, Pablo: «enlázalos con los hechizos»): el casteo con el libro EN EL JUEGO, con hechizos de verdad. No prueba nada. CON VENTANA (sin --headless):
##   Godot_v4.7.2-stable_win64.exe --fixed-fps 30 --resolution 1280x720 --path . --script res://herramientas/captura_casteo_libro_juego.gd
## PruebaBosque con la jugadora del juego: una receta por variante (frente: bola de fuego · arriba: pilar de fuego · suelo: barrera de tierra), lanzada por el Lanzador3D
## como al soltar la página. Fotos a tiempos fijos desde que suelta, con la cámara del juego y un plano cercano de tres cuartos.
## Salida: docs/capturas/casteo_libro_juego_2026-12-09/<receta>_<n>_<juego|cerca>.png (la hoja la monta herramientas/hoja_casteo_libro_juego.py).

const DESDE := Vector2i(6, 24)
const SALIDA: String = "res://docs/capturas/casteo_libro_juego_2026-12-09/"
## receta → [glifos, elemento]
const RECETAS: Array = [["bola_fuego", ["flecha"], "fire"], ["pilar_fuego", ["altura"], "fire"], ["barrera_tierra", ["barrera"], "earth"]]
## s desde que suelta (el disparo sale a 0,25-0,46 s según la variante y el elemento)
const TIEMPOS: Array = [0.08, 0.18, 0.30, 0.45, 0.75, 1.1, 1.5]

var pj: Pj3D = null
var sv: SubViewport = null
var cam_cerca: Camera3D = null


func _datos_de(glifos: Array, elem: String) -> Dictionary:
	var r := Lanzador3D.Receta3D.new(Vector2.RIGHT)
	for g in glifos:
		r.apply(String(g))
	return {"indice": 0, "receta": r, "rune": load("res://nucleo/%s_rune.tres" % elem) as RuneData, "calidad": 1.0, "glifos": glifos, "elemento_nombre": elem}


func _listo() -> void:
	lanzador.cooldown_left[0] = 0.0
	if jugador.tinta != null:
		jugador.tinta.actual = 100.0


func _reposo() -> void:
	var t: float = 0.0
	while (lanzador.conjurando or bool(jugador.get("_lanzando"))) and t < 6.0:
		t += await avanzar_s(0.1)
	_listo()
	await avanzar_s(0.7)


func _escenario() -> void:
	if OS.get_cmdline_user_args().has("sin_libro"):
		CasteoLibro3D.en_juego = false          # para comparar con los cast points de siempre (las fotos se guardan igual: usar otra carpeta o mover las de antes)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	Flags.nuevo()
	Estado.nuevo()
	await cargar()
	Repertoire.activate_all()
	colocar_jugador(DESDE)
	await avanzar(40)
	pj = jugador.get("pj") as Pj3D
	_ok("0 la jugadora lanza con el libro", pj != null and pj.casteo_libro() != null)
	sv = SubViewport.new()
	sv.size = Vector2i(1280, 720)
	sv.world_3d = root.world_3d
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	cam_cerca = Camera3D.new()
	cam_cerca.fov = 42.0
	sv.add_child(cam_cerca)
	cam_cerca.current = true
	# calentamiento (shaders)
	lanzador.lanzar_ahora(_datos_de(["flecha"], "fire"), jugador.position, Vector3.RIGHT, true)
	await _reposo()
	await avanzar_s(3.0)
	for rc in RECETAS:
		var nombre: String = String(rc[0])
		await _reposo()
		var base: Vector3 = jugador.global_position
		var alto: float = pj.alto_modelo() * pj.scale.y
		var objetivo: Vector3 = base + Vector3(0.25, alto * (0.55 if nombre != "pilar_fuego" else 0.75), 0.0)
		cam_cerca.global_position = objetivo + Vector3(1.6, 0.45, 1.9) * alto
		cam_cerca.look_at(objetivo, Vector3.UP)
		var t0: float = reloj.t
		lanzador.lanzar_ahora(_datos_de(rc[1] as Array, String(rc[2])), jugador.position, Vector3.RIGHT, true)
		print("RECETA %s → punto %s · variante %s" % [nombre, pj.punto_activo(), pj.casteo_libro().variante if pj.casteo_libro() != null else "(sin libro)"])
		for i in TIEMPOS.size():
			while reloj.t - t0 < float(TIEMPOS[i]):
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path(SALIDA + "%s_%d_juego.png" % [nombre, i]))
			sv.get_texture().get_image().save_png(ProjectSettings.globalize_path(SALIDA + "%s_%d_cerca.png" % [nombre, i]))
		await _reposo()
		await avanzar_s(8.0)          # que se vaya el hechizo anterior
	print("CAPTURAS EN ", ProjectSettings.globalize_path(SALIDA))

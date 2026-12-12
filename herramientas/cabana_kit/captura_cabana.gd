extends "res://herramientas/escenario_base.gd"
## CAPTURAS DEL LUGAR «CabanaGuardabosques» (12/12/2026) con la cámara del juego. NECESITA VENTANA (no --headless); se abre y se cierra sola:
##   godot --path . --script res://herramientas/cabana_kit/captura_cabana.gd
## Salida: docs/conceptos/cabana_guardabosques/juego/<foto>.png

const DIR: String = "res://docs/conceptos/cabana_guardabosques/juego"
const ESCENA: String = "res://escenas/PruebaCabanaGuardabosques.tscn"
## [foto, casilla de la jugadora, zoom (1 = el del juego)]
const FOTOS: Array = [
	["1_patio", Vector2i(12, 12), 1.0],
	["2_puerta", Vector2i(11, 11), 1.0],
	["3_cancela", Vector2i(18, 12), 1.0],
	["4_llegada", Vector2i(12, 16), 1.0],
	["5_senda_oeste", Vector2i(6, 11), 1.0],
	["6_arroyo", Vector2i(22, 14), 1.0],
	["7_conjunto", Vector2i(13, 14), 2.2],
	["8_castano", Vector2i(19, 11), 1.35],
]


func _escenario() -> void:
	var dir: String = ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_window().size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ESCENA, false)
	if maqueta == null:
		_ok("la escena carga", false)
		return
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(20)
	var casa: Node = maqueta.find_child("cab_casa", true, false)
	_ok("la cabaña modular está en el nivel", casa != null)
	if casa != null:
		_ok("la cabaña trae sus módulos", casa.find_children("*", "MeshInstance3D", true, false).size() >= 30, "mallas: %d" % casa.find_children("*", "MeshInstance3D", true, false).size())
	for p in ["cab_lenera", "cab_castano", "cab_cancela", "cab_banco", "cab_tinaja"]:
		_ok("está " + p, maqueta.find_child(p, true, false) != null)
	for c in [Vector2i(23, 13), Vector2i(24, 13)]:
		_ok("paso seco en %s" % c, Terreno3D.letra_de(c) == "b" and not Terreno3D.es_agua(c) and Terreno3D.y_puentes.has(c))
		_ok("agua bajo %s" % c, Terreno3D.agua_sim != null and Terreno3D.agua_sim.es_agua_casilla(c))
	for f in FOTOS:
		colocar_jugador(f[1])
		await avanzar(80)
		var lejos: Camera3D = null
		if float(f[2]) != 1.0:
			var cj: Camera3D = maqueta.get("_camara") as Camera3D
			lejos = Camera3D.new()
			lejos.projection = cj.projection
			if cj.projection == Camera3D.PROJECTION_ORTHOGONAL:
				lejos.size = cj.size * float(f[2])
			else:
				lejos.fov = cj.fov
			lejos.near = cj.near
			lejos.far = cj.far * 3.0
			maqueta.add_child(lejos)
			lejos.global_transform = cj.global_transform
			if cj.projection != Camera3D.PROJECTION_ORTHOGONAL:
				lejos.global_position += cj.global_transform.basis.z * 14.0 * (float(f[2]) - 1.0)
			lejos.current = true
			await avanzar(8)
		var ruta: String = "%s/%s.png" % [dir, f[0]]
		root.get_viewport().get_texture().get_image().save_png(ruta)
		print("captura: ", ruta)
		if lejos != null:
			lejos.queue_free()
			await avanzar(2)

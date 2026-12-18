extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · Fotos de la sala del torno de dos marchas para el nivel 2 («en el juego») del laboratorio de conceptos. CON VENTANA.
##   godot --path . --resolution 1600x900 -s res://herramientas/captura_torno_marchas.gd
## Deja docs/conceptos/fisica_totk/juego/torno_marchas.jpg (cámara del juego) y torno_marchas_cerca.jpg (de cerca, en marcha lenta con la cuña),
## y output/torno_marchas/{rapida,lenta}_cerca.jpg para comparar las dos posiciones de la palanca.

const DIR_JUEGO: String = "res://docs/conceptos/fisica_totk/juego/"
const DIR_OUT: String = "res://output/torno_marchas/"


func _foto(ruta: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path(ruta), 0.88)


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1600, 900)
	await cargar("res://laboratorios/TornoMarchas.tscn", true, 3000)
	if maqueta == null:
		return
	await avanzar_s(1.5)
	var sala: Puzle3D = maqueta.get_node("Reglas").puzles
	var torno := sala.nodo("torno") as TornoMarchas3D
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_OUT))
	colocar_jugador(Vector2i(8, 5))
	# Cámara de cerca: desde el sureste, un poco por encima del engranaje.
	var cam := Camera3D.new()
	cam.fov = 40.0
	maqueta.add_child(cam)
	var foco: Vector3 = torno.to_global(Vector3(0.2, 0.7, 0.5))
	cam.look_at_from_position(foco + Vector3(2.6, 2.3, 4.2), foco, Vector3.UP)
	var cam_juego: Camera3D = root.get_viewport().get_camera_3d() if root.get_viewport().get_camera_3d() != cam else null
	cam.current = true
	await avanzar_s(0.5)
	await _foto(DIR_OUT + "rapida_cerca.jpg")
	torno.cambiar_marcha()
	torno.poner_cuna(true)
	torno.subida = 0.6
	await avanzar_s(1.0)
	await _foto(DIR_OUT + "lenta_cerca.jpg")
	await _foto(DIR_JUEGO + "torno_marchas_cerca.jpg")
	cam.current = false
	if cam_juego != null:
		cam_juego.current = true
	await avanzar_s(0.8)
	await _foto(DIR_JUEGO + "torno_marchas.jpg")
	print("FOTOS LISTAS")

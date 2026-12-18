extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · IMÁGENES DE LOS ÁRBOLES para el fondo lejano (idea de Pablo: «para los árboles que estén muy lejos o de fondo, usar imágenes»).
## Los árboles de Meshy no admiten LOD (cada triángulo lleva sus vértices y su trozo de textura: herramientas/diag_lod_generar.gd), y el fondo de
## fuera del mapa planta unos 1.500 de 12.000 triángulos. Aquí se fotografía cada árbol del nivel, con sus materiales del juego, desde la elevación
## a la que la cámara A ve lo lejano, en varios giros, sobre fondo transparente. El fondo (presentacion/arte_bosque.gd, `fondo_imagenes`) los pone
## como tarjetas. Deja arte/imagenes_arboles/<id>.png: una tira con las variantes una al lado de otra.
## NECESITA VENTANA.   godot --path . --script res://herramientas/hornear_imagenes_arboles.gd
## Después hay que importar las imágenes una vez:   godot --headless --path . --import

const ARTE := preload("res://presentacion/arte_bosque.gd")
const ARBOLES: Array = ["pino", "arbol_viejo", "sauce"]
const PX: int = 384


func _escenario() -> void:
	kit_de_pruebas = false
	await cargar("res://escenas/PruebaDemoNovedades.tscn", false, 4800)
	if maqueta == null:
		return
	await avanzar(30)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ARTE.IMAGEN_DIR))
	var vp := SubViewport.new()
	vp.size = Vector2i(PX, PX)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var entorno := WorldEnvironment.new()
	entorno.environment = Environment.new()
	entorno.environment.background_mode = Environment.BG_COLOR
	entorno.environment.background_color = Color(0, 0, 0, 0)
	entorno.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.environment.ambient_light_color = Color(1, 1, 1)
	entorno.environment.ambient_light_energy = 0.75
	vp.add_child(entorno)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52.0, 35.0, 0.0)
	sol.light_energy = 0.9
	vp.add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var variantes: int = ARTE.IMAGEN_VARIANTES
	var el: float = deg_to_rad(ARTE.IMAGEN_ELEVACION)
	var lotes: Dictionary = maqueta.get("_lotes")
	for id in ARBOLES:
		if not lotes.has(id):
			_aviso("el nivel no tiene %s" % id)
			continue
		var partes: Array = maqueta.call("_plantilla", id)
		var arbol := Node3D.new()
		for parte in partes:
			var mi := MeshInstance3D.new()
			mi.mesh = parte[0] as Mesh
			mi.transform = parte[1] as Transform3D
			if parte[2] != null:
				mi.material_override = parte[2] as Material
			arbol.add_child(mi)
		vp.add_child(arbol)
		var medida: Vector2 = ARTE.medida_imagen(partes)      # lado de la foto, altura del centro de la tarjeta
		var centro := Vector3(0.0, medida.y / cos(el), 0.0)   # media altura del árbol
		cam.size = medida.x
		cam.position = centro + Vector3(0.0, sin(el), cos(el)) * 30.0
		cam.look_at(centro, Vector3.UP)
		var tira := Image.create(PX * variantes, PX, false, Image.FORMAT_RGBA8)
		for k in variantes:
			arbol.rotation.y = TAU * float(k) / float(variantes)
			for i in 6:
				await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			var usados: int = 0
			for y in range(0, PX, 8):
				for x in range(0, PX, 8):
					if img.get_pixel(x, y).a > 0.5:
						usados += 1
			_ok("foto %s nº %d con árbol dentro" % [id, k], usados > 200, "%d de %d muestras opacas" % [usados, (PX / 8) * (PX / 8)])
			tira.blit_rect(img, Rect2i(0, 0, PX, PX), Vector2i(PX * k, 0))
		# Lo transparente toma el color del borde del árbol: sin esto, al reducirse la imagen con la distancia sale un cerco negro.
		tira.fix_alpha_edges()
		_ok("tira %s guardada" % id, tira.save_png("%s/%s.png" % [ARTE.IMAGEN_DIR, id]) == OK)
		print("HORNEADO %s · foto de %.2f u de lado · centro a %.2f u" % [id, medida.x, medida.y])
		arbol.queue_free()
		await process_frame

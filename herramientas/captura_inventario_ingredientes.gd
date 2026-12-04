extends SceneTree
## Capturas reales de los iconos y modelos del inventario, sin modificar assets.
## Ejecutar con renderizador (no --headless); el manifest lo prepara el .cjs.
const CARPETA: String = "res://docs/inventario_visual_ingredientes_2026-12-01/"
var _carpeta: String = CARPETA
var _vp2: SubViewport
var _vp3: SubViewport
var _escena: Node3D

class Icono extends Control:
	var objeto: String = ""
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 320, 320), Color("eeeae0"))
		Objetos.dibujar(self, objeto, Vector2(160,160), 92.0)

func _initialize() -> void:
	call_deferred("_correr")

func _correr() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_carpeta = args[0].trim_suffix("/") + "/"
	root.size = Vector2i(320,320)
	var fichas: Array = JSON.parse_string(FileAccess.get_file_as_string(_carpeta + "manifest.json")) as Array
	_vp2 = SubViewport.new()
	_vp2.size = Vector2i(320,320)
	_vp2.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp2)
	var icono := Icono.new()
	_vp2.add_child(icono)
	_vp3 = SubViewport.new()
	_vp3.size = Vector2i(400,400)
	_vp3.own_world_3d = true
	_vp3.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp3)
	_escena = Node3D.new()
	_vp3.add_child(_escena)
	var entorno := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("eeeae0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.65
	entorno.environment = env
	_escena.add_child(entorno)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-45,-35,0)
	luz.light_energy = 1.6
	_escena.add_child(luz)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.1
	cam.position = Vector3(3,2.4,4)
	_escena.add_child(cam)
	cam.look_at(Vector3.ZERO)
	cam.current = true
	var contenedor := Node3D.new()
	_escena.add_child(contenedor)
	var fallos: int = 0
	for ficha in fichas:
		var f: Dictionary = ficha as Dictionary
		var id: String = str(f["id"])
		if not bool(f.get("solo_3d",false)):
			icono.objeto = id
			icono.queue_redraw()
			await _esperar()
			_vp2.get_texture().get_image().save_png(_carpeta + "imagenes/" + id + "_2d.png")
		var ruta: String = str(f.get("ruta_captura", ""))
		f["captura_3d"] = false
		if ruta != "" and ResourceLoader.exists(ruta):
			var recurso: PackedScene = load(ruta) as PackedScene
			if recurso != null:
				var cargado: Node3D = recurso.instantiate() as Node3D
				var modelo: Node3D = cargado
				var nodo: String = str(f.get("nodo_captura", ""))
				if nodo != "":
					var encontrado: Node = cargado if String(cargado.name) == nodo else cargado.find_child(nodo, true, false)
					if encontrado is Node3D:
						modelo = encontrado.duplicate() as Node3D
						cargado.free()
					else:
						cargado.free()
						modelo = null
				if modelo != null:
					var pivot := Node3D.new()
					contenedor.add_child(pivot)
					pivot.add_child(modelo)
					var cajas: Array[AABB] = []
					_cajas(modelo, cajas)
					if not cajas.is_empty():
						var caja: AABB = cajas[0]
						for c in cajas:
							caja = caja.merge(c)
						var lado: float = maxf(caja.size.x, maxf(caja.size.y,caja.size.z))
						if lado > 0.0001:
							pivot.position = -caja.get_center()
							contenedor.scale = Vector3.ONE * (2.1 / lado)
							await _esperar()
							_vp3.get_texture().get_image().save_png(_carpeta + "imagenes/" + id + "_3d.png")
							f["captura_3d"] = true
					pivot.free()
					contenedor.scale = Vector3.ONE
			if ruta != "" and not bool(f["captura_3d"]):
				fallos += 1
				print("No se pudo capturar: ", id, " · ", ruta)
		print("Ficha capturada: ", id)
	var salida := FileAccess.open(_carpeta + "capturas.json", FileAccess.WRITE)
	salida.store_string(JSON.stringify(fichas,"\t"))
	salida.close()
	print("TOTAL DE FALLOS: ", fallos)
	quit(fallos)

func _cajas(n: Node, cajas: Array[AABB]) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		cajas.append((n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb())
	for h in n.get_children():
		_cajas(h, cajas)

func _esperar() -> void:
	for i in range(3):
		await process_frame
	await RenderingServer.frame_post_draw

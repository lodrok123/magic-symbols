extends SceneTree
## 13/12/2026 · Hoja de contacto de assets del proyecto por su ruta res:// (escenas .tscn de piezas, .glb, .gltf, .fbx ya importados). Necesita ventana.
##   godot --path . --script res://herramientas/hoja_assets.gd -- <salida.png> <res://…> <res://…> …
## Cada pieza se centra en su caja, se escala a una celda común y se mira como en el juego (desde el sur, inclinada). Debajo, su número de orden y su
## tamaño real (ancho × alto × fondo, en u) para saber a qué escala montarla. Con `escala=3` delante de las rutas, todas a la MISMA escala (esas u por celda); `ruta*0.58` escala esa pieza antes (la jugadora suelta mide 1,65 y en el juego 0,95). Lo que no carga se anota en la salida y deja la celda vacía.

const CELDA: int = 300
const COLUMNAS: int = 5


func _initialize() -> void:
	_correr()


func _caja(n: Node3D) -> AABB:
	var caja := AABB()
	var hay: bool = false
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		caja = b if not hay else caja.merge(b)
		hay = true
	return caja


func _correr() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var salida: String = a[0]
	var rutas: PackedStringArray = a.slice(1)
	var u_celda: float = 0.0
	if rutas.size() > 0 and rutas[0].begins_with("escala="):
		u_celda = rutas[0].trim_prefix("escala=").to_float()
		rutas = rutas.slice(1)
	var n: int = rutas.size()
	var cols: int = mini(n, COLUMNAS)
	var filas: int = ceili(float(n) / float(cols))
	root.size = Vector2i(cols * CELDA, filas * CELDA)
	await process_frame
	await process_frame
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.5, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.85)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	root.add_child(luz)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(filas) * 1.0
	cam.far = 200.0
	root.add_child(cam)
	cam.rotation_degrees = Vector3(-50.0, 0.0, 0.0)
	cam.position = Vector3(0.0, 0.0, 0.0) - (-cam.global_basis.z) * 60.0
	var derecha: Vector3 = cam.global_basis.x
	var arriba: Vector3 = cam.global_basis.y
	for i in range(n):
		var c: int = i % cols
		var f: int = i / cols
		var centro: Vector3 = derecha * (float(c) - float(cols - 1) * 0.5) + arriba * (float(filas - 1) * 0.5 - float(f))
		var texto: String = str(i)
		var factor: float = 1.0
		if rutas[i].contains("*"):
			factor = rutas[i].get_slice("*", 1).to_float()
			rutas[i] = rutas[i].get_slice("*", 0)
		if ResourceLoader.exists(rutas[i]):
			var esc: PackedScene = load(rutas[i]) as PackedScene
			var nodo: Node3D = esc.instantiate() as Node3D if esc != null else null
			if nodo != null:
				nodo.scale *= factor
				root.add_child(nodo)
				var caja: AABB = _caja(nodo)
				var mayor: float = maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
				if mayor > 0.0001:
					var k: float = 0.62 / mayor if u_celda <= 0.0 else 0.9 / u_celda
					nodo.scale *= k
					nodo.position = centro - caja.get_center() * k
					texto = "%d  %.2f×%.2f×%.2f" % [i, caja.size.x, caja.size.y, caja.size.z]
				else:
					print("SIN MALLA ", rutas[i])
			else:
				print("NO ES ESCENA ", rutas[i])
		else:
			print("NO EXISTE ", rutas[i])
		var et := Label3D.new()
		et.text = texto
		et.font_size = 40
		et.pixel_size = 0.0022
		et.outline_size = 10
		et.no_depth_test = true
		et.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		root.add_child(et)
		et.position = centro - arriba * 0.44 - (-cam.global_basis.z) * 20.0
		print("%d %s" % [i, rutas[i]])
	for k in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(salida) if salida.begins_with("res://") else salida)
	print("escrito ", salida)
	quit()

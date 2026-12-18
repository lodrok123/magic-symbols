extends SceneTree
## Muestrario de los conjuntos modulares del pueblo de Terra Fina (12/12/2026). NECESITA VENTANA.
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_conjuntos_pueblo_terrafina.gd -- <carpeta> [nombre,nombre…]
## Una foto por conjunto (de frente en 3/4, con una cápsula roja de 1 u y una casilla blanca de 2,3 u) y una con todos en fila.
const Conjuntos = preload("res://laboratorios/terra_fina_pueblo/conjuntos_pueblo.gd")


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	var carpeta: String = a[0] if a.size() > 0 else "user://conjuntos_pueblo"
	var nombres: Array = Array(a[1].split(",")) if a.size() > 1 else Conjuntos.NOMBRES
	DirAccess.make_dir_recursive_absolute(carpeta)
	await process_frame
	var mundo := Node3D.new()
	root.add_child(mundo)
	_decorado(mundo)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 500.0
	mundo.add_child(cam)
	cam.current = true
	var x: float = 0.0
	var centros: Array = []
	for nombre in nombres:
		var c: Node3D = Conjuntos.crear(String(nombre))
		c.position = Vector3(x, 0, 0)
		mundo.add_child(c)
		_referencia(mundo, Vector3(x + 3.6, 0, 1.6))
		var et := Label3D.new()
		et.text = String(nombre)
		et.font_size = 48
		et.outline_size = 12
		et.pixel_size = 0.008
		et.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		et.no_depth_test = true
		et.position = Vector3(x, 0.1, 3.4)
		mundo.add_child(et)
		centros.append(x)
		x += 9.0
	for i in nombres.size():
		_mirar(cam, Vector3(float(centros[i]) + 0.8, 2.2, 0.5), 9.0, 25.0)
		for _k in 20:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombres[i]])
		print("captura ", nombres[i])
	quit()


func _mirar(cam: Camera3D, foco: Vector3, tam: float, giro: float) -> void:
	cam.size = tam
	var e: float = deg_to_rad(30.0)
	var g: float = deg_to_rad(giro)
	var dir := Vector3(sin(g) * cos(e), sin(e), cos(g) * cos(e))
	cam.position = foco + dir * 80.0
	cam.look_at(foco, Vector3.UP)


func _decorado(mundo: Node3D) -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sol.light_energy = 1.3
	sol.shadow_enabled = true
	mundo.add_child(sol)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color(0.62, 0.70, 0.78)
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.75, 0.80, 0.88)
	amb.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = amb
	mundo.add_child(we)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(1000, 1000)
	suelo.mesh = plano
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.40, 0.46, 0.32)
	ms.roughness = 1.0
	suelo.material_override = ms
	suelo.position.y = -0.002
	mundo.add_child(suelo)


func _referencia(mundo: Node3D, pos: Vector3) -> void:
	var capsula := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.height = 1.0
	cm.radius = 0.18
	capsula.mesh = cm
	var rojo := StandardMaterial3D.new()
	rojo.albedo_color = Color(0.85, 0.15, 0.12)
	capsula.material_override = rojo
	capsula.position = pos + Vector3(0, 0.5, 0)
	mundo.add_child(capsula)
	var casilla := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.3, 2.3)
	casilla.mesh = pm
	var blanco := StandardMaterial3D.new()
	blanco.albedo_color = Color(0.92, 0.92, 0.88)
	casilla.material_override = blanco
	casilla.position = pos + Vector3(0, 0.004, 0)
	mundo.add_child(casilla)

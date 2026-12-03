extends SceneTree
## DESTELLOS Y FLOTACIÓN (3/12/2026) en el lab del agua. NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_destellos_flotacion.gd -- <carpeta>
## 1. Los cuatro shaders de agua (el del lab y los tres de AguaBase3D) conocen los uniformes destello_* (compilan con el include).
## 2. Echa un tronco, una caja y una piedra al río del lab y, pasados 6 s, dice cómo está cada uno.
## 3. Fotos del río con destellos y sin ellos (destello_fuerza 0) y cuenta los píxeles que se aclaran con los destellos.
## Termina con «FALLOS: n».
const S: float = 2.3
const SHADERS: Array = ["res://presentacion/elementos/agua_base.gdshader", "res://presentacion/elementos/agua_redonda.gdshader", "res://presentacion/elementos/agua_orilla_gpu.gdshader"]

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	_correr()


func _uniformes(sh: Shader) -> Array:
	return sh.get_shader_uniform_list().map(func(u): return String(u["name"]))


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	var carpeta: String = a[0] if a.size() > 0 else "user://captura_destellos"
	DirAccess.make_dir_recursive_absolute(carpeta)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for ruta in SHADERS:
		var u: Array = _uniformes(load(ruta) as Shader)
		_ok("1 %s tiene los destellos" % ruta.get_file(), u.has("destello_fuerza") and u.has("destello_nitidez"), "%d uniformes" % u.size())
	var lab: Node3D = (load("res://laboratorios/LabAgua3D.tscn") as PackedScene).instantiate()
	root.add_child(lab)
	for _i in 5:
		await process_frame
	var render: AguaRender3D = lab.get("_render")
	var mat: ShaderMaterial = render.material_agua()
	_ok("1 el agua del lab (AguaRender3D) tiene los destellos", _uniformes(mat.shader).has("destello_fuerza"))
	# Los tres shaders de AguaBase3D, dibujados un momento en un plano para que la GPU los compile (si fallan, sale «SHADER ERROR» en el registro).
	for ruta in SHADERS:
		var m := MeshInstance3D.new()
		var pl := PlaneMesh.new()
		pl.size = Vector2(1, 1)
		m.mesh = pl
		var sm := ShaderMaterial.new()
		sm.shader = load(ruta)
		m.material_override = sm
		lab.add_child(m)
		m.position = Vector3(3.0, 0.5, 3.0)
		await process_frame
		await process_frame
		m.queue_free()
	(lab.get("_texto") as Label).visible = false
	var cosas: Array = []
	for par in [["tronco", 2.5], ["caja", 5.0], ["piedra", 7.5]]:
		cosas.append(lab.call("echar_tronco", Vector3(float(par[1]) * S, 2.0, 7.5 * S), par[0]))
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		await process_frame
	var ag: AguaSim3D = lab.get("agua")
	for f in cosas:
		var fl := f as Flotador3D
		var sup: float = ag.superficie_en(fl.global_position)
		print("  %s: x %.2f · centro %.3f u bajo la superficie · columna %.2f · hundidas %d · flota %s" % [fl.name, fl.global_position.x, sup - fl.global_position.y, fl.columna_media, fl.hundidas, "sí" if fl.flota() else "no"])
	_ok("2 el tronco flota", (cosas[0] as Flotador3D).flota())
	_ok("2 la caja flota", (cosas[1] as Flotador3D).flota())
	_ok("2 la piedra no flota", not (cosas[2] as Flotador3D).flota())
	var cam: Camera3D = lab.get("_camara")
	var vistas: Array = [["rio", Vector2(5.5, 8.0), 9.0], ["cerca", Vector2(5.0, 7.6), 4.5]]
	for v in vistas:
		var c: Vector2 = v[1]
		var foco := Vector3(c.x * S, 0.0, c.y * S)
		cam.size = float(v[2])
		cam.look_at_from_position(foco + Vector3(0.0, 30.0, 22.0), foco)
		var claros_max: int = 0
		for k in 3:
			var imgs: Array = []
			for fuerza in [1.0, 0.0]:
				mat.set_shader_parameter("destello_fuerza", fuerza)
				for _i in 3:
					await RenderingServer.frame_post_draw
				var img: Image = root.get_viewport().get_texture().get_image()
				img.save_png("%s/%s_%s_f%d.png" % [carpeta, v[0], "con" if fuerza > 0.5 else "sin", k])
				imgs.append(img)
			# Entre las dos fotos pasan unos fotogramas y el agua se mueve: lo que se OSCURECE con destellos es ese ruido; lo que se aclara de más son los destellos.
			var claros: int = 0
			var oscuros: int = 0
			var im_c: Image = imgs[0]
			var im_s: Image = imgs[1]
			for y in range(0, im_c.get_height(), 2):
				for x in range(0, im_c.get_width(), 2):
					var dl: float = im_c.get_pixel(x, y).get_luminance() - im_s.get_pixel(x, y).get_luminance()
					if dl > 0.12:
						claros += 1
					elif dl < -0.12:
						oscuros += 1
			claros_max = maxi(claros_max, claros - oscuros)
			print("  %s f%d: %d píxeles (1 de cada 4) más claros con destellos, %d más oscuros (movimiento del agua)" % [v[0], k, claros, oscuros])
			var t1: int = Time.get_ticks_msec()
			while Time.get_ticks_msec() - t1 < 400:
				await process_frame
		_ok("3 %s: los destellos se ven" % v[0], claros_max > 20, "máx. %d píxeles" % claros_max)
	mat.set_shader_parameter("destello_fuerza", 1.0)
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

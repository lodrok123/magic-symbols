extends SceneTree
## CÁUSTICAS EN TODO LO SUMERGIDO, ESTELA EN V Y ESPUMA SIN MOSAICO (3/12/2026) en el lab del agua. NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_causticas_estela.gd -- <carpeta>
## 1. Los cuatro shaders de agua conocen caus_proy, estela_pts y mosaico_romper; el lab usa el agua del juego (AguaBase3D, orilla de Norn).
## 2. Fotos del río con y sin cáusticas proyectadas (caus_proy) y cuenta de los píxeles que aclaran.
## 3. La figura del lab vadea el río: AguaOndas3D guarda su estela y la foto con estela aclara más que sin ella (estela_fuerza 0).
## 4. Rizado de las ruinas con y sin mosaico_romper: la correlación de la imagen desplazada un periodo de la textura baja (se repite menos).
## Termina con «FALLOS: n».
const S: float = 2.3
const SHADERS: Array = ["res://presentacion/elementos/agua_base.gdshader", "res://presentacion/elementos/agua_redonda.gdshader", "res://presentacion/elementos/agua_orilla_gpu.gdshader"]
const NUEVOS: Array = ["caus_proy", "estela_pts", "estela_cuantos", "mosaico_romper"]

var _fallos: int = 0
var _carpeta: String = ""


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	_correr()


func _tiene(sh: Shader) -> bool:
	var u: Array = sh.get_shader_uniform_list().map(func(x): return String(x["name"]))
	for n in NUEVOS:
		if not u.has(n):
			return false
	return true


func _esperar(ms: int) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		await process_frame


func _foto(nombre: String) -> Image:
	for _i in 3:
		await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [_carpeta, nombre])
	return img


## Píxeles (1 de cada 4) que aclaran de `sin` a `con`, menos los que oscurecen (lo que se mueve el agua entre las dos fotos).
func _aclara(con: Image, sin: Image) -> Vector2i:
	var claros: int = 0
	var oscuros: int = 0
	for y in range(0, con.get_height(), 2):
		for x in range(0, con.get_width(), 2):
			var dl: float = con.get_pixel(x, y).get_luminance() - sin.get_pixel(x, y).get_luminance()
			if dl > 0.06:
				claros += 1
			elif dl < -0.06:
				oscuros += 1
	return Vector2i(claros, oscuros)


## Correlación (Pearson) de la luminancia de la franja central (el río) con ella misma desplazada `d` píxeles en horizontal.
func _correlacion(img: Image, d: int) -> float:
	var h: int = img.get_height()
	var w: int = img.get_width()
	var a: PackedFloat32Array = PackedFloat32Array()
	var b: PackedFloat32Array = PackedFloat32Array()
	for y in range(h / 2 - 120, h / 2 + 120, 2):
		for x in range(40, w - d - 40, 2):
			a.append(img.get_pixel(x, y).get_luminance())
			b.append(img.get_pixel(x + d, y).get_luminance())
	var ma: float = 0.0
	var mb: float = 0.0
	for i in a.size():
		ma += a[i]
		mb += b[i]
	ma /= a.size()
	mb /= b.size()
	var sab: float = 0.0
	var saa: float = 0.0
	var sbb: float = 0.0
	for i in a.size():
		sab += (a[i] - ma) * (b[i] - mb)
		saa += (a[i] - ma) * (a[i] - ma)
		sbb += (b[i] - mb) * (b[i] - mb)
	return sab / maxf(sqrt(saa * sbb), 1.0e-9)


## Compara con/sin un ajuste tres veces y devuelve el máximo de (claros − oscuros).
func _comparar(render: AguaRender3D, nombre: String, param: String, con: Variant, sin: Variant) -> int:
	var mejor: int = -999999
	for k in 3:
		render.ajustar(param, con)
		var a: Image = await _foto("%s_con_f%d" % [nombre, k])
		render.ajustar(param, sin)
		var b: Image = await _foto("%s_sin_f%d" % [nombre, k])
		var r: Vector2i = _aclara(a, b)
		print("  %s f%d: %d píxeles aclaran, %d oscurecen" % [nombre, k, r.x, r.y])
		mejor = maxi(mejor, r.x - r.y)
		await _esperar(300)
	render.ajustar(param, con)
	return mejor


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	_carpeta = a[0] if a.size() > 0 else "user://captura_causticas_estela"
	DirAccess.make_dir_recursive_absolute(_carpeta)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for ruta in SHADERS:
		_ok("1 %s tiene cáusticas, estela y mosaico" % ruta.get_file(), _tiene(load(ruta) as Shader))
	var lab: Node3D = (load("res://laboratorios/LabAgua3D.tscn") as PackedScene).instantiate()
	root.add_child(lab)
	for _i in 5:
		await process_frame
	var render: AguaRender3D = lab.get("_render")
	_ok("1 el lab usa el agua del juego con la orilla de Norn (AguaBase3D)", render.get_script().resource_path.ends_with("agua_base_3d.gd"), render.get_script().resource_path)
	_ok("1 el agua del lab tiene cáusticas, estela y mosaico", _tiene(render.material_agua().shader))
	_ok("1 cáusticas proyectadas activas", render.causticas_proyectadas() and float(render.material_agua().get_shader_parameter("caus_proy")) > 0.0)
	(lab.get("_texto") as Label).visible = false
	await _esperar(8000)                      # el manantial baja la escalera y el río corre
	var cam: Camera3D = lab.get("_camara")
	var foco := Vector3(5.5 * S, 0.0, 7.8 * S)
	cam.size = 9.0
	cam.look_at_from_position(foco + Vector3(0.0, 30.0, 22.0), foco)
	await _esperar(500)
	var n_caus: int = await _comparar(render, "causticas", "caus_proy", AguaRender3D.CAUSTICAS_FUERZA, 0.0)
	_ok("2 las cáusticas se ven en el río (fondo, piedras y pilar)", n_caus > 200, "máx. %d píxeles" % n_caus)
	# Estela: la figura vadea.
	lab.call("poner_vadeo", true)
	await _esperar(1500)
	var ondas: AguaOndas3D = lab.get("_ondas")
	var d: Dictionary = ondas.datos_estela()
	_ok("3 la figura deja estela (puntos guardados)", int((d["cuantos"] as Vector2i).x) >= 5, "puntos %s" % [d["cuantos"]])
	var n_est: int = await _comparar(render, "estela", "estela_fuerza", 0.6, 0.0)
	_ok("3 la estela en V se ve", n_est > 30, "máx. %d píxeles" % n_est)
	var v: MeshInstance3D = lab.get("_vadeador")
	if v != null:
		cam.size = 5.0
		var f2 := Vector3(v.position.x, 0.0, 7.7 * S)
		cam.look_at_from_position(f2 + Vector3(0.0, 30.0, 22.0), f2)
		await _esperar(200)
		await _foto("estela_cerca")
	lab.call("poner_vadeo", false)
	# Mosaico: el rizado de las ruinas (se repite cada 2,6 u) sobre el río, sin cáusticas ni destellos para ver solo eso. La repetición se mide como la
	# correlación de la imagen con ella misma desplazada un periodo de la textura en horizontal (1 = el mismo dibujo otra vez; 0 = nada que ver).
	if bool(lab.call("poner_rizado", true)):
		# Solo para medir: sin cáusticas, destellos ni manchas oscuras, el rizado más marcado (luz 1,5) y la cámara casi cenital sobre el río.
		render.ajustar("caus_proy", 0.0)
		render.ajustar("destello_fuerza", 0.0)
		render.ajustar("sombra_org_fuerza", 0.0)
		render.ajustar("normal_detalle_luz", 1.5)
		cam.size = 8.0
		cam.look_at_from_position(foco + Vector3(0.0, 30.0, 1.5), foco)
		await _esperar(500)
		# Lo que más se repite visto desde arriba son los brillos del sol de las olas (senos fijos: el primero repite cada 2π/1,9 = 3,3 u en x).
		# Se mide la correlación de la imagen consigo misma desplazada alrededor de ese periodo (la mejor entre ±15 %), con y sin mosaico.
		render.ajustar("normal_detalle_luz", 0.35)
		var px_u: float = float(root.get_viewport().get_visible_rect().size.y) / cam.size
		var corr: Array = []
		for m in [0.0, 1.0]:
			render.ajustar("mosaico_romper", m)
			var mejor: float = -1.0
			for k in 3:
				var img: Image = await _foto("olas_mosaico_%d_f%d" % [int(m), k])
				for f in [0.85, 0.95, 1.0, 1.05, 1.15]:
					mejor = maxf(mejor, _correlacion(img, int(round(TAU / 1.9 * f * px_u))))
				await _esperar(400)
			corr.append(mejor)
		print("  repetición de las olas (correlación a ~3,3 u): antes %.3f · ahora %.3f" % [corr[0], corr[1]])
		_ok("4 sin mosaico los brillos de las olas se repiten menos", float(corr[1]) < float(corr[0]) - 0.05, "%.3f -> %.3f" % [corr[0], corr[1]])
	else:
		print("  (el pack Lost Cave no está en esta máquina: no se comprueba el mosaico del rizado)")
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

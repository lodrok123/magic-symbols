extends SceneTree
const LAB = preload("res://laboratorios/lab_referencias_lanzables.gd")
const MUESTRA = preload("res://laboratorios/muestra_referencias_lanzables.gd")
const DIR: String = "res://docs/capturas/referencias_lanzables_2026-11-30/"
var fallos: int = 0


func _initialize() -> void:
	call_deferred("correr")


func correr() -> void:
	root.size = Vector2i(1280, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR + "frames"))
	var lab := LAB.new()
	lab.capturando = true
	root.add_child(lab)
	lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 8: await process_frame
	validar_raices(lab)
	for paso in 28:
		lab.poner_tiempo(paso / 15.0)
	# Las poses de la lámina se eligen para leer el rasgo de cada efecto.
	for i in 4: lab.efectos[i].mostrar_tiempo([1.5, 1.15, 1.05, 1.85][i])
	await process_frame
	await RenderingServer.frame_post_draw
	guardar(root.get_texture().get_image(), DIR + "lamina.png")
	for i in 4: guardar(lab.vistas[i].get_texture().get_image(), DIR + MUESTRA.IDS_REF[i] + ".png")
	var datos: Array = []
	for i in 4: datos.append({"id":MUESTRA.IDS_REF[i],"nombre":MUESTRA.NOMBRES_REF[i],"descripcion":MUESTRA.NOTAS_REF[i]})
	for i in 75:
		lab.poner_tiempo(i / 15.0)
		await process_frame
		await RenderingServer.frame_post_draw
		guardar(root.get_texture().get_image(), DIR + "frames/%03d.png" % i)
		if i % 15 == 0: print("FOTOGRAMA ",i,"/75")
	FileAccess.open(DIR+"muestras.json",FileAccess.WRITE).store_string(JSON.stringify(datos,"\t"))
	print("FALLOS: ",fallos)
	quit(0 if fallos == 0 else 1)


func guardar(im: Image, ruta: String) -> void:
	if im == null or im.is_empty():
		fallos += 1
		return
	if im.save_png(ruta) != OK: fallos += 1


func validar_raices(lab: Control) -> void:
	var efecto = lab.efectos[3]
	var mallas: Array[Node] = efecto.raices.find_children("*", "MeshInstance3D", true, false)
	comprobar("GLB: cuatro mallas y cuatro animaciones", mallas.size() == 4 and efecto.animaciones.size() == 4)
	for caso in [{"t":0.0,"crecidas":false},{"t":1.85,"crecidas":true},{"t":4.5,"crecidas":false}]:
		efecto.mostrar_tiempo(float(caso.t))
		var bien: bool = true
		for nodo in mallas:
			var mi: MeshInstance3D = nodo as MeshInstance3D
			var suma: float = 0
			for k in mi.get_blend_shape_count(): suma += absf(mi.get_blend_shape_value(k))
			bien = bien and (suma > 0.8 if bool(caso.crecidas) else suma < 0.01)
		comprobar("Raices: pose animada t=" + str(caso.t), bien)


func comprobar(nombre: String, bien: bool) -> void:
	print(("OK " if bien else "FALLO ") + nombre)
	if not bien: fallos += 1

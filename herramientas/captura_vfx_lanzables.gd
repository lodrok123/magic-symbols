extends SceneTree
## Render real de las doce propuestas: lámina, sesenta fotogramas y doce detalles.
## Ejecutar CON renderer: godot --path . --script res://herramientas/captura_vfx_lanzables.gd
const LAB = preload("res://laboratorios/lab_vfx_lanzables.gd")
const MUESTRA = preload("res://laboratorios/muestra_lanzables.gd")
const DIR: String = "res://docs/capturas/vfx_lanzables_2026-11-30/"
var fallos: int = 0


func _initialize() -> void:
	call_deferred("correr")


func correr() -> void:
	root.size = Vector2i(1440, 1100)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR + "frames"))
	var lab := LAB.new()
	lab.capturando = true
	root.add_child(lab)
	lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 8: await process_frame
	var datos: Array = []
	lab.poner_tiempo(1.35)
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	guardar(root.get_texture().get_image(), DIR + "lamina.png")
	for i in MUESTRA.IDS.size():
		guardar(lab.vistas[i].get_texture().get_image(), DIR + MUESTRA.IDS[i] + ".png")
		datos.append({"id":MUESTRA.IDS[i], "nombre":MUESTRA.NOMBRES[i], "descripcion":MUESTRA.NOTAS[i], "estado":"Propuesta visual; no conectada al juego", "objeto_nuevo":i >= 7})
	for i in 60:
		lab.poner_tiempo(i / 15.0)
		await process_frame
		await RenderingServer.frame_post_draw
		guardar(root.get_texture().get_image(), DIR + "frames/%03d.png" % i)
		if i % 15 == 0: print("FOTOGRAMA ", i, "/60")
	var f := FileAccess.open(DIR + "muestras.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(datos, "\t"))
	print("FALLOS: ", fallos)
	quit(0 if fallos == 0 else 1)


func guardar(im: Image, p: String) -> void:
	if im == null or im.is_empty():
		fallos += 1
		push_error("Captura vacía: " + p)
		return
	if im.save_png(p) != OK:
		fallos += 1
		push_error("No se pudo escribir " + p)

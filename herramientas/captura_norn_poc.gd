extends SceneTree
## Ejecutar con ventana/renderizador real; guarda cuatro estaciones y sale.
const Escena = preload("res://laboratorios/LabNornPoC.tscn")
const DESTINO: String = "res://docs/capturas/norn_poc_2026-12-02"


func _initialize() -> void:
	call_deferred("_capturar")


func _capturar() -> void:
	root.size = Vector2i(1440, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	var lab := Escena.instantiate()
	root.add_child(lab)
	var fallos: int = 0
	for i in range(4):
		lab.preparar_captura(i)
		for f in range(40):
			await process_frame
		await RenderingServer.frame_post_draw
		var ruta: String = "%s/%02d_%s.png" % [DESTINO, i + 1, ["vapor", "baba", "jefe", "shaders"][i]]
		var error: Error = root.get_texture().get_image().save_png(ruta)
		if error != OK:
			fallos += 1
		print("Captura: ", ruta, " resultado=", error)
	lab.free()
	print("Norn capturas: TOTAL DE FALLOS: ", fallos)
	quit(1 if fallos > 0 else 0)

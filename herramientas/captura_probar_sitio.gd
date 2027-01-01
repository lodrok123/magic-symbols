extends SceneTree
## 31/12/2026 · Comprueba y fotografía lo que abre `ProbarSitio.tscn` (los `tools\probar_*` que aparecen en un sitio de la ruta): que Mid acaba en su casilla y qué tiene cerca.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_probar_sitio -Ventana -ALaVez 1 -Extra "escena=res://escenas/Bosque01C.tscn celda=7,15 foto=C:/ruta/foto.jpg"

func _initialize() -> void:
	_mirar.call_deferred()


func _mirar() -> void:
	var foto: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("foto="):
			foto = a.trim_prefix("foto=")
	var sitio: Node = (load("res://escenas/ProbarSitio.tscn") as PackedScene).instantiate()
	root.add_child(sitio)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and sitio.get("_jugador") == null:
		await process_frame
	await create_timer(3.0).timeout
	var j: Node3D = sitio.get("_jugador") as Node3D
	var donde: Vector2i = Terreno3D.celda_de(j.global_position) if j != null else Vector2i(-1, -1)
	var pedida: Vector2i = sitio.get("_celda")
	var bien: bool = j != null and Vector2(donde - pedida).length() <= 1.5
	print("%s Mid aparece en %s (pedida %s)" % ["OK   " if bien else "FALLO", donde, pedida])
	if foto != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(foto, 0.9)
	print("FALLOS: %d" % (0 if bien else 1))
	quit(0 if bien else 1)

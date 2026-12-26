extends "res://herramientas/escenario_base.gd"
## 25/12/2026 · Fotos de «El Canouro en la cabaña» (presentacion/canouro_cabana.gd) en los segundos que se pidan, sin esperar a que corra. Con ventana:
##   godot --path . --resolution 960x540 --script res://herramientas/captura_canouro_cabana.gd -- <carpeta> 1.0,2.6,4.9…
##   con «video» en vez de segundos guarda la escena entera a 15 fotos por segundo.
func _escenario() -> void:
	Partida.AUTOGUARDADO = false
	var a: PackedStringArray = OS.get_cmdline_user_args()
	Flags.nuevo()
	await cargar("res://escenas/PuestoLeonardo.tscn")
	var p: Node = maqueta.get_node("PuestoGuardabosques")
	var pl: Node = maqueta.get_node("PuestoLeonardo")
	var n := 0
	while (not p.call("listo") or not pl.is_processing()) and n < 3000:
		n += 1
		await process_frame
	pl.set_process(false)
	p.call("entrar", "cabana")
	await avanzar_s(2.0)
	p.set("ocupada", true)
	p.set("camara_libre", true)
	(pl.get("_jug") as Node).call("bloquear", true)
	var c: Node3D = pl.call("crear_cabana")
	var segs: Array = []
	if a[1] == "video":
		for k in int(22.6 * 15.0):
			segs.append(k / 15.0)
	else:
		for s in a[1].split(","):
			segs.append(float(s))
	for k in segs.size():
		for r in (1 if a[1] == "video" else 4):
			c.call("poner", segs[k])
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [a[0], k] if a[1] == "video" else "%s/t_%05.2f.jpg" % [a[0], segs[k]], 0.9)
	_ok("fotografiado", true)
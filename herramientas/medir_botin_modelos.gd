extends "res://herramientas/escenario_base.gd"
## Cuánto tarda en APARECER cada pieza de botín (31/12, hoja `materiales_botin`): la primera vez y las siguientes, en ms de reloj sobre un fotograma normal, dentro del Bosque y sin vsync.
## Necesita ventana y la máquina tranquila:
##   godot --path . --resolution 1280x720 --script res://herramientas/medir_botin_modelos.gd
## Con `-Extra "precarga"` pide antes `BotinObjeto3D.precargar()` y espera a que termine (lo que hace el juego al montar el nivel); sin ello, mide en frío.
## Escribe por pieza: llamada = lo que dura `BotinObjeto3D.soltar`; aparece = hasta el primer fotograma dibujado menos un fotograma normal; otra = una segunda con la primera delante;
## vuelve = otra después de quitar todas (lo que se suelta más tarde en el mismo nivel). También los niveles de LOD de la malla.

const IDS: Array = ["colmillo_goblin", "pelaje_loberno", "garra_canouro", "jiron_escudo", "baba_limo", "resina", "corteza", "carbon", "zanahoria", "baya", "esporas", "seta"]

var _normal: float = 0.0


func _escenario() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var precarga: bool = OS.get_cmdline_user_args().has("precarga")
	BotinObjeto3D.precarga_activa = false       # que no la pida la jugadora al montarse: se pide abajo y se mira cuánto cuesta
	await cargar()
	for n in get_nodes_in_group("combate3d"):
		n.quieto = true
	if precarga:
		var video: float = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
		var t: int = Time.get_ticks_msec()
		var peor: float = 0.0
		var antes: int = Time.get_ticks_usec()
		BotinObjeto3D.precarga_activa = true
		BotinObjeto3D.precargar()
		while true:
			await RenderingServer.frame_post_draw
			peor = maxf(peor, (Time.get_ticks_usec() - antes) / 1000.0)
			antes = Time.get_ticks_usec()
			if BotinObjeto3D.precarga_lista() or Time.get_ticks_msec() - t > 60000:
				break
		await avanzar(5)
		print("PRECARGA lista en %d ms en segundo plano; peor fotograma %.1f ms; memoria de vídeo +%.0f MB" % [Time.get_ticks_msec() - t, peor,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0 - video])
		_ok("la precarga termina", BotinObjeto3D.precarga_lista())
	await avanzar(120)
	var tiempos: Array = []
	for _i in 60:
		var a: int = Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		tiempos.append((Time.get_ticks_usec() - a) / 1000.0)
	tiempos.sort()
	_normal = tiempos[30]
	print("FOTOGRAMA normal %.2f ms" % _normal)
	var pos: Vector3 = jugador.position + Vector3(2.0, 0.0, -1.5)
	for id in IDS:
		var primera: Array = await _aparecer(id, pos)
		var segunda: Array = await _aparecer(id, pos + Vector3(0.6, 0.0, 0.0))
		for n in [primera[2], segunda[2]]:
			(n as Node).queue_free()
		await avanzar(10)
		var vuelta: Array = await _aparecer(id, pos)
		print("APARECE %-16s llamada %7.1f · aparece %7.1f · otra %6.1f · vuelve %7.1f ms · %s" % [id, primera[0], primera[1], segunda[1], vuelta[1], _lods(vuelta[2])])
		(vuelta[2] as Node).queue_free()
		await avanzar(10)
	_ok("medidas", true)


func _aparecer(id: String, pos: Vector3) -> Array:
	await RenderingServer.frame_post_draw
	var a: int = Time.get_ticks_usec()
	var b: BotinObjeto3D = BotinObjeto3D.soltar(maqueta as Node3D, null, id, 1, pos)
	var llamada: float = (Time.get_ticks_usec() - a) / 1000.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return [llamada, maxf((Time.get_ticks_usec() - a) / 1000.0 - 2.0 * _normal, 0.0), b]


func _lods(b: Node) -> String:
	for mi in b.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m is ArrayMesh:
			var s: Dictionary = RenderingServer.mesh_get_surface(m.get_rid(), 0)
			return "%d triángulos, %d LOD" % [(m as ArrayMesh).surface_get_array_index_len(0) / 3, (s.get("lods", []) as Array).size()]
	return "sin malla"

extends "res://herramientas/escenario_base.gd"
## 30/11/2026 · CAPTURAS DEL VIAJE DE LA CÁMARA AL COFRE (presentacion/viaje_camara_cofre.gd). NECESITA VENTANA:
##   godot --path . --resolution 1280x720 --script res://herramientas/captura_camara_cofre.gd -- [carpeta]   (por defecto res://docs/capturas/camara_cofre)
## En PruebaPtNuevos1 pone a la jugadora lejos del cofre `cat3_cofre`, lo hace aparecer (la flag que lo hace salir) y saca 4 fotos: 1 antes, 2 la cámara de camino, 3 la cámara en el cofre
## con su efecto de aparición, 4 de vuelta con la jugadora. Cada foto lleva su línea con la fase, el tiempo y la posición del foco de cámara.

const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Viaje = preload("res://presentacion/viaje_camara_cofre.gd")

var _dir: String = "res://docs/capturas/camara_cofre"


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "":
		_dir = a[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(Exportador.ruta_escena("PtNuevos1"), true)
	reloj.process_mode = Node.PROCESS_MODE_ALWAYS
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	var cofre: Puzle3D.CofrePuzle = z.nodo("cat3_cofre") as Puzle3D.CofrePuzle
	_ocultar_ui(root)
	if not await _lejos_del_cofre(cofre):
		print("no hay sitio desde el que el cofre quede fuera de plano")
		return
	await avanzar_s(1.0)
	_ocultar_ui(root)
	await _foto("1_antes", cam)
	Flags.i().poner("ptnuevos1.cat3.hecho")                 # lo que hace aparecer el cofre
	var d: Node = Viaje._vivo
	var hecha: Array = [false, false, false]
	var guard: float = 0.0
	while Viaje._vivo != null and guard < 10.0:
		await process_frame
		guard += 0.033
		if not is_instance_valid(d):
			break
		var fase: int = int(d.get("fase"))
		var t: float = float(d.get("_t"))
		if fase == Viaje.Fase.IDA and t >= 0.22 and not hecha[0]:
			hecha[0] = true
			await _foto("2_de_camino", cam, "IDA t=%.2f" % t)
		elif fase == Viaje.Fase.PAUSA and t >= 0.30 and not hecha[1]:
			hecha[1] = true
			await _foto("3_en_el_cofre", cam, "PAUSA t=%.2f" % t)
	await avanzar_s(0.8)
	await _foto("4_de_vuelta", cam)
	print("hecho: ", hecha)


func _suelo(c: Vector2i) -> bool:
	var l: String = Terreno3D.letra_de(c)
	return l.length() == 1 and ".,g".contains(l) and not Terreno3D.bloqueada(c)


func _lejos_del_cofre(cofre: Node3D) -> bool:
	var base: Vector2i = Terreno3D.celda_de(cofre.global_position)
	for r in range(5, 12):
		for d in [Vector2i(-r, 0), Vector2i(r, 0), Vector2i(0, -r), Vector2i(0, r), Vector2i(-r, r), Vector2i(r, r), Vector2i(-r, -r), Vector2i(r, -r)]:
			var c: Vector2i = base + d
			if c.x < 2 or c.y < 2 or not _suelo(c):
				continue
			colocar_jugador(c)
			await avanzar(70)
			if Viaje.motivo_sin_viaje(maqueta, cofre) == "":
				return true
	return false


func _foto(nombre: String, cam: Camera3D, nota: String = "") -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	var foco: Vector3 = maqueta.get("_foco")
	print("foto %s · %s · zoom %.3f · cámara %s · foco de seguimiento %s · jugadora %s · pausado %s" % [nombre, nota, cam.size, str(cam.global_position), str(foco), str(jugador.position), str(root.get_tree().paused)])


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)

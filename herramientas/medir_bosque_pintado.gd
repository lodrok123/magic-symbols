extends "res://herramientas/escenario_base.gd"

const DIR := "res://output/bosque_01_pintado/"
const NOMBRES := ["actual","pintado","filtro"]
const RUTAS := [["entrada",Vector2i(2,20),"mover_adelante"],["claro",Vector2i(13,3),"mover_derecha"]]
var resultados := []

func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600,900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/Bosque01Pintado.tscn",true)
	await avanzar(30)
	var p = maqueta.get_node("Pintura")
	_ok("Pintado 5 con filtro activo",p.listo and p.modo==6)
	if not p.listo:
		return
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	print("RESOLUCION ventana ",root.size," viewport ",root.get_texture().get_size())
	colocar_jugador(Vector2i(8,5))
	maqueta._camara_salto = true
	await avanzar(40)
	for v in [0,1,2]:
		p.poner(v)
		await avanzar(8)
		_ok("ribera",root.get_texture().get_image().save_jpg(DIR+"ribera_"+NOMBRES[v]+".jpg",.95)==OK)
	for ruta in RUTAS:
		colocar_jugador(ruta[1])
		maqueta._camara_salto = true
		await avanzar(40)
		Engine.time_scale = 0.
		for v in [0,1,2]:
			p.poner(v)
			await avanzar(8)
			var archivo: String = DIR+ruta[0]+"_"+NOMBRES[v]+".jpg"
			_ok(archivo,root.get_texture().get_image().save_jpg(archivo,.95)==OK)
		Engine.time_scale = 1.
		for v in [0,1,2,2,1,0]:
			p.poner(v)
			colocar_jugador(ruta[1])
			maqueta._camara_salto = true
			await avanzar(20)
			Input.action_press(ruta[2])
			Input.action_press("correr")
			await avanzar(24)
			var origen := jugador.global_position
			var cam: Vector3 = maqueta._camara.global_position
			var gpu := PackedFloat64Array()
			var pared := PackedFloat64Array()
			var t := Time.get_ticks_usec()
			for i in 180:
				await process_frame
				var ahora := Time.get_ticks_usec()
				pared.append((ahora-t)*.001)
				t = ahora
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			Input.action_release(ruta[2])
			Input.action_release("correr")
			var distancia := origen.distance_to(jugador.global_position)
			var desplazamiento := cam.distance_to(maqueta._camara.global_position)
			_ok("jugadora y cámara en movimiento",distancia>1.0 and desplazamiento>.4)
			var fila := {"ruta":ruta[0],"modo":NOMBRES[v],"distancia":distancia,"camara":desplazamiento,"gpu_ms":gpu,"pared_ms":pared}
			resultados.append(fila)
			FileAccess.open(DIR+"movimiento.json",FileAccess.WRITE).store_string(JSON.stringify(resultados))
			var orden := gpu.duplicate()
			orden.sort()
			print("TRAMO ",ruta[0]," ",NOMBRES[v]," jugador ",distancia," cam ",desplazamiento," gpu ",orden[90]," p95 ",orden[170])
			await avanzar(10)
	p.poner(0)
	_ok("materiales originales",p.cambios.keys().all(func(m): return m.shader==p.cambios[m][0]) and p.detalle.originales.keys().all(func(m): return m.shader==p.detalle.originales[m]))

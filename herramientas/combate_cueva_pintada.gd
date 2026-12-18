extends "res://herramientas/captura_cueva_pintada.gd"

const DIR := "res://output/cueva_referencias/"
const NOMBRES := ["","","","P2","P3"]
const MAGIA := [preload("res://nucleo/fire_rune.tres"),preload("res://nucleo/wind_rune.tres"),preload("res://nucleo/lightning_rune.tres")]
var patrulla := []
var disparos := []
var datos := []

func _escenario() -> void:
	root.size = Vector2i(1600,900)
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	await cargar("res://laboratorios/CuevaPintada.tscn",false)
	await avanzar(185)
	var p = maqueta.get_node("Pintura")
	if p.modo != 4:
		_ok("pintura",false)
		return
	await capturas(p)
	colocar_jugador(Vector2i(13,112))
	maqueta._camara_salto = true
	p.poner(4)
	await avanzar(50)
	for i in 3:
		var modelo = maqueta._personaje(maqueta.PJ_GOBLIN,jugador.position+Vector3(i*4-4,0,-5))
		maqueta._goblins.append(modelo)
		var e := Combate3D.equipar(modelo,maqueta,jugador,lanzador)
		e.vida_max = 100000.
		e.health = e.vida_max
		patrulla.append(e)
	lanzador.hechizo_vivo_creado.connect(func(h): disparos.append(weakref(h)))
	p.cartel.visible = false
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	_colocar()
	await avanzar(20)
	_salva()
	await avanzar(65)
	await _medir(p,rid,"entrada")

func _medir(p, rid: RID, zona: String) -> void:
	for v in [3,4,4,3]:
		p.poner(v)
		_colocar()
		await avanzar(24)
		disparos.clear()
		var serie := []
		var varios := 0
		var impactos := _vida()
		var t := Time.get_ticks_usec()
		for i in 120:
			if i%20==0:
				_salva()
			await process_frame
			var ahora := Time.get_ticks_usec()
			var activos := 0
			for ref in disparos:
				var h = ref.get_ref()
				if h!=null and h.activo:
					activos += 1
			var cerca := 0
			for e in patrulla:
				if not e.muerto and e.objetivo==jugador and e.pj.global_position.distance_to(jugador.global_position)<10.:
					cerca += 1
			serie.append([RenderingServer.viewport_get_measured_render_time_gpu(rid),(ahora-t)*.001,cerca,activos,RenderingServer.viewport_get_render_info(rid,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
			if activos>=2 and cerca>=2:
				varios += 1
			t = ahora
		print("TIEMPO ",Engine.time_scale," pausa ",paused," posiciones ",jugador.position,patrulla[0].position)
		print("PELEA ",NOMBRES[v]," solapados ",varios," lanzados ",disparos.size()," daño ",impactos-_vida())
		_ok("combate simultáneo",varios>0 and _vida()<impactos)
		datos.append({"zona":zona,"modo":NOMBRES[v],"muestras":serie,"golpes":impactos-_vida()})
		FileAccess.open(DIR+"combate_cueva.json",FileAccess.WRITE).store_string(JSON.stringify(datos))
		await avanzar(42)
	_colocar()
	p.poner(4)
	await avanzar(14)
	_salva()
	await avanzar(6)
	root.get_texture().get_image().save_jpg(DIR+"combate_cueva_"+zona+".jpg",.95)

func _colocar() -> void:
	colocar_jugador(Vector2i(13,112))
	maqueta._camara_salto = true
	for i in patrulla.size():
		var e: Combate3D = patrulla[i]
		var c: Vector2i = [Vector2i(12,111),Vector2i(13,110),Vector2i(14,111)][i]
		e.pj.position = Terreno3D.centro_de(c,Terreno3D.y_pies(c))
		e.position = e.pj.position
		e.casa = e.position
		e.objetivo = jugador
		e.estado = "persigue"
		e.acosa = true
		e.ultima_pos = jugador.position

func _salva() -> void:
	for i in 3:
		var dir: Vector3 = patrulla[i].pj.global_position-jugador.global_position
		dir.y = 0.
		var h := Hechizo.construir(MAGIA[i],{"linea_x":2} if i==0 else {"flecha":1},1.)
		lanzador.lanzar_hechizo(h,jugador.global_position,dir.normalized())

func _vida() -> float:
	return patrulla[0].health+patrulla[1].health+patrulla[2].health

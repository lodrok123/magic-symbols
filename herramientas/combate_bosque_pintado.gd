extends "res://herramientas/escenario_base.gd"

const DIR := "res://output/bosque_01_pintado/"
const NOMBRES := ["actual","pintado","filtro","p4","p4f","p5","p5f"]
const MAGIA := [preload("res://nucleo/fire_rune.tres"),preload("res://nucleo/wind_rune.tres"),preload("res://nucleo/lightning_rune.tres")]
var patrulla: Array
var disparos := []
var datos := []
var linde := false

func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600,900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/Bosque01Pintado.tscn",true)
	await avanzar(25)
	var p = maqueta.get_node("Pintura")
	if not p.listo:
		_ok("pintura",false)
		return
	patrulla = maqueta.get_node("Reglas")._patrulla
	_ok("patrulla de tres",patrulla.size()==3)
	if patrulla.size()!=3:
		return
	for e in patrulla:
		e.vida_max = 100000.
		e.health = e.vida_max
	lanzador.hechizo_vivo_creado.connect(func(h): disparos.append(weakref(h)))
	await avanzar(100)
	_ok("reemplazos",p.hojas.cantidades.min()>0 and p.hojas.cantidades.reduce(func(a,b): return a+b)==p.redondos.keys().filter(func(mi): return mi.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY).reduce(func(a,mi): return a+mi.multimesh.instance_count,0))
	for zona in [["ribera",8,5],["entrada",2,19],["claro",13,3],["linde",9,5],["arbustos",2,9]]:
		colocar_jugador(Vector2i(zona[1],zona[2]))
		maqueta._camara_salto = true
		await avanzar(28)
		Engine.time_scale = 0.
		for v in [0,1,2,3,4,5,6,7]:
			p.ocultos = v==7
			p.poner(mini(v,6))
			await avanzar(5)
			var ruta: String = DIR+zona[0]+"_"+("sin" if v==7 else NOMBRES[v])+".jpg"
			_ok(ruta,root.get_texture().get_image().save_jpg(ruta,.95)==OK)
		Engine.time_scale = 1.
	p.ocultos = false
	p.poner(4)
	jugador.vida = 100000.
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	_colocar()
	await avanzar(20)
	_salva()
	await avanzar(55)
	for zona in ["claro","linde"]:
		linde = zona=="linde"
		await _medir(p,rid,zona)
	p.poner(0)
	_ok("restauración",not p.hojas.visible and p.redondos.keys().all(func(mi): return mi.visible==p.redondos[mi]) and p.cambios.keys().all(func(m): return m.shader==p.cambios[m][0]) and p.detalle.originales.keys().all(func(m): return m.shader==p.detalle.originales[m]))

func _medir(p, rid: RID, zona: String) -> void:
	for v in [4,6,6,4]:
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
		print("PELEA ",NOMBRES[v]," solapados ",varios," lanzados ",disparos.size()," daño ",impactos-_vida())
		_ok("combate simultáneo",varios>0 and _vida()<impactos)
		datos.append({"zona":zona,"modo":NOMBRES[v],"muestras":serie,"golpes":impactos-_vida()})
		FileAccess.open(DIR+"combate_hojas.json",FileAccess.WRITE).store_string(JSON.stringify(datos))
		await avanzar(42)
	_colocar()
	p.poner(6)
	await avanzar(14)
	_salva()
	await avanzar(6)
	root.get_texture().get_image().save_jpg(DIR+"combate_hojas_"+zona+".jpg",.95)

func _colocar() -> void:
	colocar_jugador(Vector2i(12,4) if linde else Vector2i(21,3))
	maqueta._camara_salto = true
	for i in patrulla.size():
		var e: Combate3D = patrulla[i]
		var c: Vector2i = [Vector2i(19,3),Vector2i(23,2),Vector2i(23,4)][i]
		if linde:
			c = [Vector2i(12,2),Vector2i(14,3),Vector2i(13,5)][i]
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
		var h := Hechizo.construir(MAGIA[i],{"flecha":1},1.)
		lanzador.lanzar_hechizo(h,jugador.global_position,dir.normalized())

func _vida() -> float:
	return patrulla[0].health+patrulla[1].health+patrulla[2].health

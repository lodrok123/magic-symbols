extends "res://herramientas/escenario_base.gd"
const DIR := "res://output/terrafina_relieve/"
func limites() -> PackedByteArray:
	var r := PackedByteArray()
	for y in 55:
		for x in 83:
			var c := Vector2i(x,y)
			r.append(int(Terreno3D.bloqueada(c))+2*int(Terreno3D.celda_solida(c,0)))
	return r
func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Engine.set_meta("lab_sin_raton",true)
	root.size = Vector2i(1440,810)
	LuzTitila3D.activo = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/PasadizoNatural.tscn",false)
	var lab = maqueta.get_node("Pasadizo")
	for i in 550:
		if lab.lab_listo:
			break
		await process_frame
	_ok("Preparación",lab.lab_listo)
	if not lab.lab_listo:
		return
	for n in get_nodes_in_group("combate3d"):
		n.quieto = true
	await avanzar(22)
	_ok("Sin colisiones añadidas",lab.decor.find_children("*","CollisionObject3D",true,false).is_empty())
	var malas := []
	for a in lab.anclas:
		if Terreno3D.celda_de(a[0].position)!=a[1] or lab.mapa[a[1].y][a[1].x]!="#":
			malas.append(a[1])
	_ok("Anclajes en pared",malas.is_empty(),str(malas))
	var cerrados := []
	for c in lab.eje:
		if Terreno3D.bloqueada(c):
			cerrados.append(c)
	print("CIERRES ",cerrados)
	for c in [Vector2i(19,41),Vector2i(39,30),Vector2i(49,25),Vector2i(60,16)]:
		_ok("Puerta en ruta "+str(c),lab.eje.has(c))
	for i in lab.VISTAS.size():
		lab.visitar(i)
		await avanzar(21)
		var v = lab.VISTAS[i]
		_ok(v[0],celda_jugador()==Vector2i(v[1],v[2]),str(celda_jugador()))
		var prev := limites()
		for n in 2:
			lab.poner(n)
			await avanzar(7)
			_ocultar_ui(root)
			_ok("Mismo paso y tiro "+str(i),prev==limites())
			await RenderingServer.frame_post_draw
			_ok("Foto "+str(i)+"AC"[n],root.get_texture().get_image().save_jpg(DIR+"AC"[n]+str(i)+".jpg",.96)==OK)
	var pz = maqueta.get_node("Puzles")
	for i in 4:
		var c:Vector2i = lab.PUERTAS[i]
		var puerta = pz.nodo("puerta_"+str(i+1))
		colocar_jugador(c+Vector2i.LEFT)
		maqueta._camara_salto = true
		await avanzar(12)
		_ok("Cerrada "+str(i),Terreno3D.bloqueada(c))
		await detalle(i,"cerrada")
		puerta.abrir()
		await avanzar(35)
		_ok("Abierta "+str(i),not Terreno3D.bloqueada(c))
		await detalle(i,"abierta")
		var camino := true
		for j in 17:
			var p := Terreno3D.centro_de(c,Terreno3D.alto_suelo)+Vector3.RIGHT*Terreno3D.casilla*(j/8.-1.)
			if not jugador.call("_puede_estar",p):
				camino=false
				break
			jugador.pj.position = p
			jugador.position = p
		_ok("Cruce físico "+str(i),camino)

func detalle(i:int,tipo:String) -> void:
	_ocultar_ui(root)
	await RenderingServer.frame_post_draw
	_ok("Detalle "+tipo+str(i),root.get_texture().get_image().save_jpg(DIR+tipo+str(i)+".jpg",.96)==OK)
func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)





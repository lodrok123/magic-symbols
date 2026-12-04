extends "res://herramientas/escenario_base.gd"
## Regresión de la captura de Pablo: una flecha de hielo no lleva faldón
## naranja ni labio de terreno. Se conserva el cuerpo y su altura física.
func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaAguaReferencia.tscn",false)
	_ok("la flecha real de hielo sale",await lanzar_a_celda("hielo",["flecha"],Vector2i(11,4),Vector2i(9,4)))
	var hielo:Node3D=null
	var inicio:float=reloj.t
	while hielo==null and reloj.t-inicio<3.0:
		for n in get_nodes_in_group("peso"):
			if n is Node3D and n.name==&"BloqueHielo":hielo=n;break
		await process_frame
	_ok("aparece el bloque lógico del impacto",hielo!=null)
	if hielo==null:return
	var c:Vector2i=Terreno3D.celda_de(hielo.global_position)
	await avanzar_s(0.65)
	_ok("conserva su altura física",Terreno3D.altura_en(c)>0,str(c))
	var profundidad:PackedFloat32Array=Terreno3D.agua_sim.prof.duplicate()
	_ok("el hielo se dibuja sin remate de terreno",VfxToyJuego.oculta_terraza(c))
	var bordes:Node=maqueta.get_node_or_null("BordesTerraza")
	var mallas:int=0
	if bordes!=null:
		for n in bordes.get_children():
			if n is MeshInstance3D and n.visible and n.mesh!=null and n.mesh.get_surface_count()>0:mallas+=1
	_ok("el impacto no crea el labio ni las faldas naranjas",mallas==0,"mallas de borde: %d" % mallas)
	_ok("la decisión visual no escribe agua ni alturas",Terreno3D.agua_sim.prof==profundidad and Terreno3D.altura_en(c)>0)
	# Una terraza permanente conserva su remate aunque coincida con un bloque.
	Terreno3D.permanentes[c]=Terreno3D.altura_en(c)
	_ok("la terraza permanente mantiene sus bordes",not VfxToyJuego.oculta_terraza(c))
	Terreno3D.permanentes.erase(c)
	var falso:=Area3D.new()
	falso.name="BloqueHielo"
	falso.add_to_group("bloque_hielo")
	falso.position=Terreno3D.centro_de(Vector2i(6,9),0)
	root.add_child(falso)
	_ok("otro bloque no oculta el terreno de esta casilla",not VfxToyJuego.oculta_terraza(Vector2i(7,9)))
	falso.queue_free()
	await avanzar_s(8)
	_ok("el bloque caduca y se recupera la altura",Terreno3D.altura_en(c)==0)
	_ok("sin bloque de hielo no se ocultan bordes",not VfxToyJuego.oculta_terraza(c))
	maqueta.queue_free()
	await avanzar(8)

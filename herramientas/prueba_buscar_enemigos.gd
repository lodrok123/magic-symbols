extends "res://herramientas/escenario_base.gd"
## godot --headless --fixed-fps 60 --path . --script res://herramientas/prueba_buscar_enemigos.gd
## Patrulla con cambio de sentido, disparo directo y por rebote, y persecución.
var vuelo: HechizoVivo
var fin := Vector3.INF
var contacto := Vector3.INF
var inicio: int
var salida: int
var puntos := PackedVector3Array()
func observar(v: HechizoVivo) -> void:
	vuelo = v
	salida = Engine.get_physics_frames()
	v.rebotado.connect(func(q: Vector3,_d: Vector3): contacto = q)
	v.terminado.connect(func(_causa: String,q: Vector3,_n: Vector3,_m: String): fin = q)

func _escenario() -> void:
	await cargar("res://escenas/PruebaPtLuzEsquina.tscn",true)
	if maqueta == null:
		return
	await avanzar_s(1.0)
	var b := get_nodes_in_group(Reactivo3D.GRUPO_BRASERO)[0] as Reactivo3D
	lanzador.hechizo_vivo_creado.connect(observar)
	b.encender_llama()
	for caso in range(11):
		var salta := caso >= 9
		var persigue := caso >= 6
		var rebote := caso >= 3 and not persigue
		var cel := Vector2i(19,8) if rebote else Vector2i(21,17)
		var pos := Terreno3D.centro_de(cel,Terreno3D.y_pies(cel))
		var modelo: Pj3D
		var g: Combate3D
		if salta:
			g = Limo3D.crear(maqueta,pos,"agua" if caso == 9 else "tierra")
			g.quieto = true
		else:
			modelo = maqueta.call("_personaje",["goblin_warrior_chibi"],pos)
			g = Combate3D.equipar(modelo,maqueta,jugador as Jugador3D,lanzador)
		g.casa = pos
		g.position = pos + Vector3.RIGHT * [-1.0,0.0,1.8][caso % 3]
		g.health = 10000.0
		g.vida_max = 10000.0
		if salta:
			g.position = pos - Vector3.RIGHT
			(g as Limo3D)._empezar_brinco(Vector3.RIGHT)
		elif persigue:
			g.objetivo = jugador
			g.acosa = true
		else:
			g.cegado = 60.0
		g.sin_miedo_fuego = true
		g._direccion = 1.0
		colocar_jugador(Vector2i(16,9) if rebote else Vector2i(21,21))
		await avanzar_s(0.15)
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element("fuego")
		for id in (["flecha","rebote","buscar"] if rebote else ["flecha","flecha","buscar"]):
			lanzador.place_sigil(id)
		lanzador.cooldown_left[0] = 0.0
		lanzador.tinta.actual = lanzador.tinta.maxima
		lanzador.cast_page(0)
		var d := Vector3.FORWARD
		lanzador._punto_vivo = jugador.position + d*8
		lanzador._calcular_origen_vivo()
		var antes := g.position
		if salta:
			_ok("salto en curso",(g as Limo3D).cuerpo.en_salto)
		else:
			_ok("estado de partida",g.estado == ("persigue" if persigue else "patrulla"),g.estado)
		var estado := g.estado
		lanzador._pintar_marcadores()
		var pred := PrevisionHechizo.ultimo_recorrido
		var guia: PackedVector3Array = pred.caminos[0]
		var rombos: PackedVector3Array = pred.contactos[0]
		_ok("no modifica al enemigo",antes==g.position and estado==g.estado and g.health==10000.0)
		fin = Vector3.INF
		contacto = Vector3.INF
		puntos.clear()
		inicio = Engine.get_physics_frames()
		lanzador._soltar()
		for i in range(600):
			await physics_frame
			if fin != Vector3.INF:
				break
			if (not rebote or contacto != Vector3.INF) and is_instance_valid(vuelo) and vuelo.activo:
				puntos.append(vuelo.p)
		var err := 0.0
		for p in puntos:
			var dist := INF
			for i in range(1,guia.size()):
				dist = minf(dist,p.distance_to(Geometry3D.get_closest_point_to_segment(p,guia[i-1],guia[i])))
			err = maxf(err,dist)
		var final_u := fin.distance_to(guia[-1])
		var ok := g.health < 10000.0 and not puntos.is_empty() and rombos.size()==int(rebote) and (not rebote or contacto.distance_to(rombos[0])<0.002)
		_ok("tiro %d" % caso,ok and err < 0.05 and final_u < 0.06,"salida=%d curva=%.4f final=%.4f esperado=%s real=%s" % [salida-inicio,err,final_u,guia[-1],fin])
		g.queue_free()
		if modelo != null:
			modelo.queue_free()
		vuelo = null
		await avanzar_s(3.0)

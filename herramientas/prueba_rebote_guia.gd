extends "res://herramientas/escenario_base.gd"
## godot --headless --fixed-fps 60 --path . --script res://herramientas/prueba_rebote_guia.gd
## Compara la guía con el vuelo por ticks en la brecha. El barrido congela el mundo entre ambos.
func _escenario() -> void:
	await cargar("res://escenas/PruebaPtLuzEsquina.tscn", true)
	if maqueta == null:
		return
	await avanzar_s(1.0)
	# Este barrido aísla las paredes. prueba_buscar_vaiven cubre el movimiento real.
	for b in get_nodes_in_group(Reactivo3D.GRUPO_BRASERO):
		b.set_physics_process(false)
	var dt := 1.0 / Engine.physics_ticks_per_second
	for gl in [["flecha","flecha","rebote"], ["flecha","rebote","buscar"], ["flecha","rebote","rebote"]]:
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element("fuego")
		for g in gl:
			lanzador.place_sigil(g)
		lanzador.cooldown_left[0] = 0.0
		lanzador.cast_page(0)
		var datos: Dictionary = lanzador._preparado
		lanzador._salir_modo(true)
		var fallos := 0
		var mayor := 0.0
		var rebotes := 0
		var total := 0
		for c in [Vector2i(16,9),Vector2i(16,10),Vector2i(15,10)]:
			colocar_jugador(c)
			var origen := jugador.position
			for i in range(-40, 81):
				var dir := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(-0.5*i))
				PrevisionHechizo.prever_rapido(lanzador,datos,origen,dir,99999)
				var guia := PrevisionHechizo.ultimo_recorrido
				var h := lanzador.hechizo_de(datos)
				lanzador.desplaza_mano = lanzador._salida_de_mano(h,origen)
				var v := HechizoVivo.preparar(h,lanzador)
				v.seco = true
				v.linaje = HechizoVivo.Linaje.new()
				v.prevision = {"golpes":[],"suelo":[],"fin":Vector3.INF,"causa":"","rebotes":0,"cruces":[]}
				v._iniciar_proyectil(origen,dir)
				lanzador.desplaza_mano = Vector3.ZERO
				for tick in range(1200):
					if not v.activo:
						break
					v._physics_process(dt)
				var fin: Vector3 = guia.fines[0]
				var error := fin.distance_to(v.prevision.fin)
				var puntos: PackedVector3Array = guia.get("contactos",[PackedVector3Array()])[0]
				if puntos.size() != v.rebotes_vistos.size():
					error = maxf(error,1.0)
				else:
					for k in range(puntos.size()):
						error = maxf(error,puntos[k].distance_to(v.rebotes_vistos[k][0]))
				rebotes += v.rebotes_usados
				mayor = maxf(mayor,error)
				if error > 0.001 or guia.causas[0] != v.prevision.causa:
					if fallos < 2:
						print("DIF ",c," ",i," ",guia.causas," ",v.prevision.causa," ",fin," ",v.prevision.fin)
					fallos += 1
				total += 1
				v.free()
		_ok(str(gl),fallos == 0 and rebotes > 0,"desvios=%d/%d rebotes=%d max_u=%.5f" % [fallos,total,rebotes,mayor])


extends "res://herramientas/escenario_base.gd"

func _escenario() -> void:
	await cargar("res://escenas/PruebaPtSieteCaminos.tscn",true)
	var z := maqueta.get_node("Puzles") as Puzle3D
	var lab := maqueta.get_node("AtajosPlaytest")
	_ok("piezas",z.avisos.is_empty(),str(z.avisos))
	var manual := OS.get_cmdline_user_args().has("manual")
	var carga := OS.get_cmdline_user_args().has("carga")
	for n in ([3,7] if carga else range(1,8)):
		_ok("Sala %d" % n,lab.ir_a(n))
		await avanzar_s(0.25)
		var o: Vector2i = lab.salas[n-1].rect.position + Vector2i.ONE
		match n:
			1:
				if manual:
					for x in [4,7]:
						_ok("Flecha",lanzar_a_celda("fuego",["flecha"],o+Vector2i(x,4),o+Vector2i(x,7)))
						await avanzar_s(4)
						if x == 4:
							_ok("Una sola cuerda no basta",not lab.z.nodo("cats1_puente").tendido)
				else:
					for x in [4,7]:      # 29/12/2026: el haz llega a 2 casillas y las cuerdas están a 3; un haz para cada una
						_ok("Haz",await _lanzar_sostenido("fuego",["linea_x"],o+Vector2i(x,4),o+Vector2i(x-1,4),2.6))
						await avanzar_s(2.0)
				await avanzar_s(5)
				_ok("Puente tendido",z._cumple("cats1_puente","tendido"))
			2:
				lab.guia.reiniciar_vaiven()
				if manual:
					for x in [2,10]:
						_ok("Tiro lateral",lanzar_a_celda("fuego",["flecha"],o+Vector2i(x,2),o+Vector2i(x,5)))
						await avanzar_s(4)
				else:
					_ok("Farol",lanzar_a_celda("fuego",["linea_z"],o+Vector2i(4,3),o+Vector2i(4,4)))
				await avanzar_s(13)
				_ok("Dos faros",z.nodo("cats2_izq").is_lit and z.nodo("cats2_der").is_lit,str(lab.guia.is_lit))
			3:
				if carga:
					await avanzar(190)
					colocar_jugador(o+Vector2i(5,3))
					for k in range(600):
						if lab.escolta.ultimo_choque == "arquero":
							break
						await process_frame
					_ok("El jabalí golpea al arquero",lab.escolta.ultimo_choque=="arquero")
				elif manual:
					_ok("Tiro directo",lanzar_a_celda("fuego",["flecha"],o+Vector2i(5,1),o+Vector2i(7,4)))
				else:
					colocar_jugador(o+Vector2i(5,7))
					for k in range(200):
						if lab.escolta.fase == Verraco3D.Fase.EMBISTE:
							break
						await process_frame
					_ok("Muro",lanzar("fuego",["linea_z"],Vector3.FORWARD))
					await avanzar(28)

					var f := Node3D.new()
					maqueta.add_child(f)
					var acc := Contacto.flecha_en(lanzador,f,jugador.position+Vector3.UP,jugador.position+Vector3.UP+Vector3.FORWARD*6,1,maqueta)
					_ok("Flecha detenida",acc=="quema",acc)
					f.queue_free()
					for k in range(130):
						if lab.escolta.choques > 0:
							break
						await process_frame
					_ok("La carga choca con el fuego",lab.escolta.ultimo_choque=="fuego",lab.escolta.ultimo_choque)
					_ok("Por el flanco",lanzar_a_celda("fuego",["flecha","buscar"],o+Vector2i(5,1),o+Vector2i(7,4)))
				await avanzar_s(6)
				if not carga:
					# 01/01/2027: desde el 30/12 la llama quita como mucho 12 por lanzamiento (R1, `Balance.LLAMA_CON_TOPE`): una flecha de fuego hace unos 41 y el
					# arquero tiene 50. La sala pide una segunda flecha igual que la primera (con la carga del jabalí sigue cayendo de un golpe).
					var arq: Combate3D = _arquero(lab)
					_ok("Una flecha lo hiere y no lo mata",arq != null and not arq.muerto and arq.health < arq.vida_max,_vida_arquero(lab))
					_ok("Segunda flecha",lanzar_a_celda("fuego",["flecha"] if manual else ["flecha","buscar"],o+Vector2i(5,1),o+Vector2i(7,4)))
					await avanzar_s(6)
				_ok("Arquero derrotado",Flags.i().tiene("ptsietecaminos.cats3.arq"),_vida_arquero(lab))
			4:
				if manual:
					colocar_jugador(o+Vector2i(4,5))
					await avanzar_s(0.52)
					_ok("Muro bajo campana",lanzar("fuego",["linea_z"],Vector3.FORWARD))
				else:
					_ok("Trampa",lanzar_a_celda("fuego",["suelo"],o+Vector2i(4,1),o+Vector2i(4,4)))
					colocar_jugador(o+Vector2i(4,7))
				await avanzar_s(6)
				_ok("Campana",lab.cabo.rota_ya,lab.corredor.ultimo_choque)
			5:
				_ok("Fuga",await _lanzar_sostenido("agua",["linea_x"],o+Vector2i(7,4),o+Vector2i(7,6),2.7))
				await avanzar_s(1)
				_ok("El cubo no tira con un haz",not lab.cubo.tirando and lab.cubo.nivel_agua < 0.4)
				if manual:
					for i in range(5):
						_ok("Pozo",await _lanzar_sostenido("agua",["linea_x"],o+Vector2i(4,2),o+Vector2i(4,5),2.9))
						await avanzar_s(2)
						if z._cumple("cats5_nivel","alcanzado"):
							break
				else:
					_ok("Triple haz",await _lanzar_sostenido("agua",["linea_x","linea_x","linea_x"],o+Vector2i(7,4),o+Vector2i(7,6),2.8))
				await avanzar_s(12)
				var nv: Node = z.nodo("cats5_nivel")
				_ok("Pozo lleno",z._cumple("cats5_nivel","alcanzado"),"pozo %.3f de %.2f · cubo %.2f · tirando %s" % [nv.profundidad,nv.objetivo,lab.cubo.nivel_agua,lab.cubo.tirando])
			6:
				if manual:
					for i in range(2):
						if lab.roca.celda == lab.asc.plato:
							break
						_ok("Empuje",lab.roca.empujar(Vector2i.UP))
						for k in range(320):
							if not lab.roca.moviendo:
								break
							await process_frame
					print("ASC ",lab.roca.celda," ",lab.asc.plato)
					colocar_jugador(lab.asc.celda)
				else:
					_ok("Lastre",_lastre(o))
				await avanzar_s(1.8)
				_ok("Ascensor arriba",lab.asc.en_lo_alto,str(lab.asc.subida))
			7:
				if not manual:
					_ok("Toma",lanzar_a_celda("tierra",["suelo","permanencia"],o+Vector2i(2,8),o+Vector2i(2,9)))
					await avanzar_s(0.5)
				colocar_jugador(lab.muelle)
				for i in range(1000):
					if lab.frenada or (manual and lab._embarcar()):
						break
					await process_frame
				if not manual:
					_ok("Freno",lab.frenada)
					_ok("Cubierta pisable",Terreno3D.pisable(lab.muelle+Vector2i.UP,0,true,1,false))
					_tecla(KEY_W,true)
					await avanzar_s(1.3)
					_tecla(KEY_W,false)
				_ok("Embarca",lab.embarcada)
				await avanzar_s(7)
				_ok("Desembarca",celda_jugador()==lab.muelle+Vector2i(0,-6))

				var tecla := InputEventKey.new()
				tecla.keycode = KEY_B
				tecla.pressed = true
				lab._input(tecla)
				for k in range(1400):
					if celda_jugador() == lab.muelle:
						break
					await process_frame
				_ok("Vuelta a la orilla inicial",celda_jugador()==lab.muelle and jugador.is_processing())

## El arquero de la sala 3 según su vigía; null si ya no está.
func _arquero(lab: Node) -> Combate3D:
	for e in (lab.z.nodo("cats3_vg") as Node).get("vistos"):
		if is_instance_valid(e) and (e as Combate3D).arquero:
			return e as Combate3D
	return null

func _vida_arquero(lab: Node) -> String:
	var a: Combate3D = _arquero(lab)
	return "arquero retirado" if a == null else "arquero %.1f de %.1f, muerto %s" % [a.health, a.vida_max, a.muerto]

## Pone el ratón sobre la casilla `c` (el punto de pantalla donde cae ahora con la cámara que hay).
func _raton_en(c: Vector2i) -> void:
	if lanzador.camara == null:
		return
	var p: Vector3 = Terreno3D.centro_de(c, 0.0)
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * lanzador.camara.unproject_position(Vector3(p.x, float(jugador.call("y_pies_actual")), p.z))
	ev.global_position = ev.position
	Input.parse_input_event(ev)

func _lastre(o: Vector2i) -> bool:
	colocar_jugador(o+Vector2i(6,3))
	var c := o+Vector2i(8,4)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	for gl in ["suelo","posicion","permanencia"]:
		lanzador.place_sigil(gl)
	lanzador.cooldown_left[0] = 0.0
	return lanzador.lanzar_pagina_ya(0,Terreno3D.centro_de(c,Terreno3D.y_pies(c)),Vector3.RIGHT)

func _lanzar_sostenido(elem: String, glifos: Array, objetivo: Vector2i, desde: Vector2i, seg: float) -> bool:
	colocar_jugador(desde)
	var dir: Vector3 = Terreno3D.centro_de(objetivo, 0.0) - Terreno3D.centro_de(desde, 0.0)
	dir = Vector3(dir.x, 0.0, dir.z).normalized()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elem)
	for gl in glifos:
		lanzador.place_sigil(String(gl))
	lanzador.cooldown_left[0] = 0.0
	var previos: Dictionary = lanzador.cambios_hechizo.duplicate()
	if not previos.has("gravedad"):
		lanzador.cambios_hechizo = previos.duplicate()
		lanzador.cambios_hechizo["gravedad"] = 0.0
	lanzador.cast_page(0)
	if not lanzador.modo_lanzar:
		lanzador.cambios_hechizo = previos
		return false
	var datos: Dictionary = lanzador._preparado
	datos["haz_sostenible"] = true
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	var salio: bool = lanzador.lanzar_ahora(datos, jugador.position, dir, false)
	lanzador.cambios_hechizo = previos
	if not salio:
		return false
	# 20/12 (F5 de la tierra): con el TRAMO (tierra + suelo + flecha), «sostener» es volver a pulsar la página: la losa que te lleva. Se espera `seg` s.
	if not lanzador._losa_ventana.is_empty():
		if not lanzador.montar_losa():
			return false
		await avanzar_s(seg)
		return true
	var n: int = 0
	while lanzador._haz_sost.is_empty() and n < 120:
		await process_frame
		n += 1
	if lanzador._haz_sost.is_empty() or not lanzador._empezar_haz_sostenido():
		return false
	# 01/01/2027: desde el 31/12 el chorro sostenido gira hacia el ratón (`Hechizo.HAZ_GIRA`). Sin nadie que apunte, se iba del objetivo a medio sostén:
	# el ratón se mantiene sobre él, como quien apunta.
	var ini: float = reloj.t
	while reloj.t - ini < seg - 1.0e-6:
		_raton_en(objetivo)
		await process_frame
	lanzador._terminar_haz_sostenido("suelta")
	return true

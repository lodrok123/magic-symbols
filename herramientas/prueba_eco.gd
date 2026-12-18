extends "res://herramientas/escenario_base.gd"

const Logica = preload("res://objetos/mecanismos/logica_sala.gd")
const PLACA := Vector2i(11, 33)


func centro(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _escenario() -> void:
	var memoria := Logica.new(["a", "b"], 1, true)
	memoria.poner("b", true)
	memoria.poner("b", false)
	_ok("OR con memoria", memoria.activo)
	memoria.reiniciar()
	_ok("reinicio", not memoria.activo)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE, false)
	await avanzar(20)
	colocar_jugador(Vector2i(2, 21))
	var p := centro(Vector2i(10, 33))
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], p)
	var g := Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.altura = 0.85
	g.position = p
	g.casa = centro(Vector2i(9, 33))
	# Cauce temporal del laboratorio. El mapa en disco queda intacto.
	Terreno3D.poner_letra(Vector2i(12, 32), "c")
	var sala := Puzle3D.new()
	maqueta.add_child(sala)
	sala.iniciar(maqueta, "Eco", """; pieza placa pulsador 11 33 modo=presencia eco=si salida=dique
; pieza sello pulsador 10 32 modo=magia salida=dique
; pieza dique compuerta 12 32 minimo=2 demora=1""")
	_ok("la plantilla monta el circuito", sala._circuitos.size() == 1 and maqueta.has_node("AudicionSala"))
	if sala._circuitos.is_empty() or not maqueta.has_node("AudicionSala"):
		return
	var placa := sala.nodo("placa") as Pulsador3D
	var puerta := sala.nodo("dique") as Compuerta3D
	var logica: Logica = sala._circuitos[0]
	var sello := sala.nodo("sello") as Pulsador3D
	var oido := maqueta.get_node("AudicionSala")
	var eventos := []
	var avisos := []
	oido.aviso.connect(func(_origen: Vector3, vista: Vector3, n: int): avisos.append([vista, n]))
	oido.emitido.connect(func(tipo: String, _p: Vector3, n: int): eventos.append([tipo, n]))
	var radio := Terreno3D.casilla * 5.0
	if "--demo" in OS.get_cmdline_user_args():
		await _demo(placa, puerta, sello, oido, g)
		return
	_ok("ruido amortiguado", not g.oir_impacto(centro(PLACA), radio, 0.1))
	var tinaja := preload("res://objetos/tinaja_fragil_3d.gd").new()
	tinaja.preparar(PLACA)
	maqueta.add_child(tinaja)
	tinaja.romper()
	tinaja.romper()
	_ok("la rotura despierta sospecha", g.fase_atencion() == "sospecha")
	_ok("una rotura audible", eventos.size() == 1 and eventos[0][0] == "tinaja" and eventos[0][1] > 0, str(eventos))
	_ok("ignora otro más débil", not g.oir_impacto(centro(Vector2i(7, 33)), radio))
	for i in 210:
		await avanzar(1)
		if placa.activo:
			break
	_ok("investiga sin detectar a la jugadora", placa.activo and g.objetivo == null, str(g.position))
	_ok("falta el sello", not puerta.abierta)
	sello.pulsar()
	_ok("dos entradas abren", puerta.abierta)
	sello._rearmar()
	logica.avanzar(0.6)
	_ok("cierre diferido", puerta.abierta)
	sello.pulsar()
	logica.avanzar(1.0)
	_ok("reactivar cancela cierre", puerta.abierta)
	var fases := {}
	for i in 210:
		await avanzar(1)
		fases[g.fase_atencion()] = true
	_ok("inspecciona y se tranquiliza", fases.has("inspeccionando") and fases.has("recuperando la calma") and g.fase_atencion() == "tranquilo", str(fases))

	_ok("abandona la placa y cierra", not placa.activo and not puerta.abierta)
	eventos.clear()
	(jugador as Jugador3D)._emitir_pisada(true)
	_ok("pisada real", eventos.size() == 1 and eventos[0][0] == "paso", str(eventos))
	eventos.clear()
	var segundo_p := centro(Vector2i(10, 33))
	var segundo_pj: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], segundo_p)
	var segundo := Combate3D.equipar(segundo_pj, maqueta, jugador as Jugador3D, lanzador)
	segundo.position = segundo_p
	segundo.casa = segundo_p
	g.position = g.casa
	oido.recibir(oido, "prueba", centro(PLACA), 5.0)
	_ok("dos goblins oyen un impacto", eventos.size() == 1 and eventos[0][1] >= 2, str(eventos))
	_ok("los ruidos no propagan alarmas", avisos.is_empty())
	segundo.cegado = 5.0
	colocar_jugador(Vector2i(8, 33))
	await avanzar(3)
	var recuerdo := segundo._ruido_pos
	_ok("solo el testigo identifica a la jugadora", g.objetivo == jugador and segundo.objetivo == null and avisos.size() == 1, str(avisos))
	_ok("el aviso reemplaza la distracción", not avisos.is_empty() and recuerdo == avisos[0][0] and avisos[0][1] >= 1)
	colocar_jugador(Vector2i(2, 21))
	await avanzar(10)
	_ok("sin rastreo ni retransmisión", segundo._ruido_pos == recuerdo and segundo.objetivo == null and avisos.size() == 1)
	_ok("un ruido menor no desvía el aviso", not segundo.oir_impacto(segundo.position, radio))
	eventos.clear()
	eventos.clear()
	var h := HechizoVivo.new()
	h.lanz = lanzador
	h.seco = true
	h._sonar_impacto_vuelo("muro", p)
	h.seco = false
	h._sonar_impacto_vuelo("alcance", p)
	_ok("previsión y fin de alcance silenciosos", eventos.is_empty())
	h._sonar_impacto_vuelo("suelo", p)
	_ok("impacto sobre suelo", eventos.size() == 1 and eventos[0][0] == "hechizo")
	eventos.clear()
	h.free()
	var barril := Barril3D.new()
	barril.preparar(Vector2i(14, 33))
	maqueta.add_child(barril)
	barril._explotar()
	_ok("explosión audible", eventos.size() > 0 and eventos[0][0] == "barril")


func _demo(placa: Pulsador3D, puerta: Compuerta3D, sello: Pulsador3D, oido: Node, g: Combate3D) -> void:
	var origen := centro(Vector2i(8, 33))
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], origen)
	var vecino := Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	vecino.position = origen
	vecino.casa = origen
	var visible := false
	var cam := Camera3D.new()
	maqueta.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = Terreno3D.casilla * 6.0
	var foco := centro(PLACA) + Vector3.LEFT * Terreno3D.casilla
	cam.position = foco + Vector3(0, 14, 8)
	cam.look_at(foco)
	cam.make_current()
	var capa := CanvasLayer.new()
	capa.layer = 120
	root.add_child(capa)
	var panel := PanelContainer.new()
	capa.add_child(panel)
	panel.position = Vector2(24, 24)
	var texto := Label.new()
	panel.add_child(texto)
	texto.add_theme_font_size_override("font_size", 20)

	var anterior := 0
	var aviso := "Atrae al goblin a la placa y activa el sello."
	while not Input.is_key_pressed(KEY_END):
		await process_frame
		var teclas := int(Input.is_key_pressed(KEY_U)) + 2 * int(Input.is_key_pressed(KEY_Y)) + 4 * int(Input.is_key_pressed(KEY_L)) + 8 * int(Input.is_key_pressed(KEY_O))
		var nuevas := teclas & ~anterior
		anterior = teclas
		if nuevas & 3:
			var destino := PLACA if nuevas & 1 else Vector2i(9, 33)
			if nuevas & 1:
				var jarra := preload("res://objetos/tinaja_fragil_3d.gd").new()
				jarra.preparar(destino)
				maqueta.add_child(jarra)
				jarra.romper()
				aviso = "Tinaja rota en la placa"
			else:
				oido.recibir(oido, "impacto", centro(destino), 5.0)
				aviso = "Impacto en el origen"
		if nuevas & 4:
			if sello.activo:
				sello._rearmar()
			else:
				sello.pulsar()

		if nuevas & 8:
			visible = not visible
			if visible:
				vecino.cegado = 5.0
			colocar_jugador(Vector2i(10, 33) if visible else Vector2i(2, 21))
			aviso = "El segundo goblin no ve durante 5 s" if visible else "Jugadora fuera de vista"
		texto.text = "  U  Tinaja    Y  Ruido    L  Sello    O  Mostrar/ocultar jugadora    Fin  Salir  \n  %s\n  Goblin 1: %s    Goblin 2: %s\n  Placa %s   ·   Sello %s   ·   Compuerta %s" % [
			aviso, g.fase_atencion(), vecino.fase_atencion(), "pisada" if placa.activo else "libre", "activo" if sello.activo else "inactivo",
			"abierta" if puerta.abierta else "cerrada"]

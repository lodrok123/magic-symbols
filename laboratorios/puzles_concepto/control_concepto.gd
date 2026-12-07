extends Node3D
## Banco aislado: nuevas reacciones solo en PtConcepto01–20.
## Las piezas nativas se consultan por Puzle3D.nodo; no se cambia IA, hechizos ni render del juego.
const PiezaConcepto = preload("res://laboratorios/puzles_concepto/pieza_concepto.gd")
const MANIFIESTO: String = "res://laboratorios/puzles_concepto/conceptos.json"
@export_range(1, 20) var numero: int = 1
var datos: Dictionary = {}
var piezas: Dictionary = {}
var pz: Puzle3D
var lanzador: Lanzador3D
var jugador: Jugador3D
var listo: bool = false
var resuelto: bool = false
var fallo: bool = false
var estado: Dictionary = {}
var tiempo: float = 0.0
var hud: Label
var detalle: Label
var mostrar_pista: bool = false
var mensaje: String = ""
var plataformas: Dictionary = {}
var volumen_trasvasado: float = 0.0


func _ready() -> void:
	set_process(false)
	call_deferred("_iniciar")


func _iniciar() -> void:
	var manifiesto: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFIESTO))
	datos = manifiesto["conceptos"][numero - 1]
	pz = get_parent().get_node("Puzles") as Puzle3D
	while not pz.listo: await get_tree().process_frame
	lanzador = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	while lanzador == null or lanzador.jugador == null:
		await get_tree().process_frame
		lanzador = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador as Jugador3D
	Flags.i().quitar(_flag())
	for d in datos["extras"]:
		var pieza: Area3D = PiezaConcepto.new()
		pieza.preparar(d, self)
		add_child(pieza)
		piezas[String(d["id"])] = pieza
	for d in datos["marcas"]:
		var etiqueta := Label3D.new()
		etiqueta.text = String(d["texto"])
		etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		etiqueta.pixel_size = 0.004
		etiqueta.font_size = 28
		etiqueta.outline_size = 8
		etiqueta.position = Terreno3D.centro_de(_celda(d["celda"]), Terreno3D.y_pies(_celda(d["celda"])) + 0.2)
		add_child(etiqueta)
	_crear_hud()
	match numero:
		1:
			nativo("ramal").mojar()
			nativo("ramal").mojado = 3600.0
			nativo("riesgo").explota.connect(func(_punto: Vector3, _radio: float) -> void: fallo = true; mensaje = "La geoda recibió el pulso. R prepara otro intento.")
			# Dos segundos antes de entregar el premio: la carga de la geoda dura 0,9 s.
			nativo("receptor").activado.connect(func() -> void: estado["receptor_t"] = tiempo)
		7:
			nativo("riego").pulsado.connect(func(_modo: String) -> void: _puente(datos["datos"]["puente"], true); estado["puente"] = true)
		9:
			for id in ["pa", "pb"]:
				nativo(id).pulsado.connect(func(_modo: String) -> void: estado[id] = true)
		11:
			# El barril portátil original tiene radio 1,6 u: no alcanza una pared
			# en la casilla contigua (2,3 u). Esta variante local sí permite voladuras.
			nativo("barril").radio = Terreno3D.casilla * 1.25
			nativo("barril").explota.connect(func(punto: Vector3, radio: float) -> void:
				var muro: Node3D = nativo("muro") as Node3D
				if muro != null and punto.distance_to(muro.global_position) <= radio + 0.8: estado["voladura"] = true)
		12:
			nativo("visita").pulsado.connect(func(_modo: String) -> void: estado["visita"] = true)
		16:
			_puerta("retorno", true)
	listo = true
	set_process(true)
	_actualizar_hud()


func nativo(id: String) -> Node:
	return pz.nodo(id) if pz != null else null


func _flag() -> String:
	return "conceptos.c%d.resuelto" % numero


func _celda(a: Array) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))


func _celdas_rect(a: Array) -> Array:
	var salida: Array = []
	for y in range(int(a[1]), int(a[3]) + 1):
		for x in range(int(a[0]), int(a[2]) + 1): salida.append(Vector2i(x, y))
	return salida


func _prof(a: Array) -> float:
	var suma: float = 0.0
	var celdas: Array = _celdas_rect(a)
	for c in celdas: suma += Terreno3D.agua_sim.profundidad_casilla(c)
	return suma / maxf(float(celdas.size()), 1.0)


func _retirar(a: Array, volumen: float) -> float:
	var celdas: Array = _celdas_rect(a)
	var retirado: float = 0.0
	for c in celdas:
		retirado += Terreno3D.agua_sim.quitar(Terreno3D.centro_de(c), volumen / float(celdas.size()), Terreno3D.casilla * 0.7)
	return retirado


func _anadir(a: Array, volumen: float) -> void:
	var celdas: Array = _celdas_rect(a)
	for c in celdas:
		Terreno3D.agua_sim.anadir(Terreno3D.centro_de(c), volumen / float(celdas.size()), Terreno3D.casilla * 0.5)


func _puerta(id: String, abierta: bool) -> void:
	var n: Node = nativo(id)
	if n == null: return
	if abierta: n.abrir()
	else: n.cerrar()


func _activo(id: String) -> bool:
	var n: Node = nativo(id)
	return n != null and bool(n.get("activo"))


func _ganar() -> void:
	if resuelto or fallo: return
	resuelto = true
	Flags.i().poner(_flag())
	_puerta("salida", true)
	mensaje = "Concepto resuelto. El cofre está al norte. AvPág: siguiente mapa."


func _process(delta: float) -> void:
	if not listo: return
	tiempo += delta
	var celda: Vector2i = Terreno3D.celda_de(jugador.global_position)
	var d: Dictionary = datos["datos"]
	match numero:
		1:
			if estado.has("receptor_t") and tiempo - float(estado["receptor_t"]) >= 2.0 and not fallo: _ganar()
		2:
			var sentido: int = int(estado.get("sentido", 0))
			if sentido != 0:
				var origen: Array = d["a"] if sentido == 1 else d["b"]
				var destino: Array = d["b"] if sentido == 1 else d["a"]
				var q: float = _retirar(origen, 32.0 * delta)
				_anadir(destino, q)
				volumen_trasvasado += q
			for i in [0, 1]:
				var rect: Array = d["a"] if i == 0 else d["b"]
				if celda.distance_to(_celda(d["visitas"][i])) < 1.4 and _prof(rect) < 0.18: estado["visita%d" % i] = true
			if bool(estado.get("visita0", false)) and bool(estado.get("visita1", false)): _ganar()
			mensaje = "Fondos visitados: %s / %s" % ["A" if estado.get("visita0", false) else "—", "B" if estado.get("visita1", false) else "—"]
		3:
			var nivel: Node = nativo("marca")
			var correcto: bool = nivel != null and bool(nivel.get("alcanzado"))
			estado["banda_s"] = float(estado.get("banda_s", 0.0)) + delta if correcto else 0.0
			if float(estado["banda_s"]) >= 1.5: _ganar()
			if nivel != null: mensaje = "Nivel: %.2f · marcas: 0,32–0,48" % float(nivel.get("profundidad"))
		4:
			if estado.get("llenando", false) and not estado.get("desague", false) and _prof(d["canal"]) < 0.72: _anadir(d["canal"], 65.0 * delta)
			var sumergida: bool = _prof(d["canal"]) >= 0.50
			for id in ["dragon_a", "dragon_b"]:
				if sumergida: nativo(id).apagar(0.3)
			if estado.get("desague", false): _retirar(d["canal"], 65.0 * delta)
			if sumergida: estado["inundada"] = true
			if estado.get("inundada", false) and estado.get("desague", false) and _prof(d["canal"]) < 0.18 and celda.y >= 12: _ganar()
			mensaje = "Canal: %.2f · %s" % [_prof(d["canal"]), "trampas sumergidas" if sumergida else "trampas emergidas"]
		5:
			if estado.get("planta", "") != "" and celda.y <= 8: _ganar()
		6:
			if _activo("boton") and celda.y <= 8: _ganar()
		7:
			if estado.get("puente", false) and celda.y <= 8: _ganar()
		8:
			if estado.has("a_t") and estado.has("b_t"):
				var ultimo: float = maxf(float(estado["a_t"]), float(estado["b_t"]))
				if absf(float(estado["a_t"]) - float(estado["b_t"])) <= 0.35 and tiempo - ultimo > 0.40 and float(estado.get("exceso_t", -100.0)) < minf(float(estado["a_t"]), float(estado["b_t"])): _ganar()
		9:
			if estado.get("pa", false) and estado.get("pb", false): _ganar()
		10:
			var enemigo: Node3D = nativo("perseguidor") as Node3D
			if enemigo == null:
				mensaje = "El perseguidor ha caído. R permite volver a probar la separación."
			elif _activo("boton"):
				var boton: Node3D = nativo("boton") as Node3D
				if enemigo.global_position.distance_to(boton.global_position) >= Terreno3D.casilla * 5.0: _ganar()
		11:
			var muro: Node = nativo("muro")
			if estado.get("voladura", false) and (muro == null or bool(muro.get("roto_ya"))): _ganar()
		12:
			if estado.get("visita", false) and _activo("placa"): _ganar()
		13:
			_puerta("relevo", _activo("pa"))
			if _activo("pb"): _ganar()
		14:
			var roca: Node = nativo("roca")
			var tapon: bool = roca != null and roca.get("celda") == _celda(d["tapon"])
			if not tapon and not estado.get("desague", false) and _prof(d["vaso"]) < 0.7: _anadir(d["vaso"], 30.0 * delta)
			if estado.get("desague", false): _retirar(d["vaso"], 50.0 * delta)
			if _activo("placa") and estado.get("desague", false) and _prof(d["vaso"]) < 0.18: _ganar()
		15:
			_procesar_mecha()
		16:
			if estado.get("reliquia", false):
				if estado.get("desague", false):
					_retirar(d["canal"], 35.0 * delta)
					if _prof(d["canal"]) < 0.2: _puerta("retorno", true)
				elif _prof(d["canal"]) < 0.7: _anadir(d["canal"], 35.0 * delta)
				if celda.y >= 15: _ganar()
		17:
			var patio: Array = d["patio"]
			if celda.x >= int(patio[0]) and celda.x <= int(patio[2]) and celda.y >= int(patio[1]) and celda.y <= int(patio[3]):
				var segura: bool = false
				for a in d["camino"]:
					if celda == _celda(a): segura = true
				if not segura and tiempo - float(estado.get("dano_t", -2.0)) > 0.9:
					jugador.recibir_dano(12.0, Terreno3D.centro_de(celda), true)
					estado["dano_t"] = tiempo
					mensaje = "Pinchos bajo el barro. El agua descubre las marcas."
				if celda == _celda(d["camino"][-1]): _ganar()
		19:
			var r: Array = d["mirador"]
			if celda.x >= int(r[0]) and celda.x <= int(r[2]) and celda.y >= int(r[1]) and celda.y <= int(r[3]):
				estado["vio"] = true
				mensaje = "Desde aquí se ve: el canal este llega al receptor; el oeste vuelve al desagüe."
				piezas["destino"].cambiar_color(Color(0.3, 0.9, 0.55), "Receptor de salida")
			if estado.get("canal", "") == "vb": _ganar()
		20:
			var golem: Node3D = nativo("guardian") as Node3D
			var sobre: bool = golem != null and Terreno3D.celda_de(golem.global_position).distance_to(piezas["peso"].celda) <= 1.0
			if sobre:
				estado["plazo"] = tiempo + 8.0
				piezas["peso"].cambiar_color(Color(0.3, 0.85, 0.45), "Peso suficiente")
			var abierta: bool = tiempo < float(estado.get("plazo", -1.0))
			if abierta and not resuelto: mensaje = "La reja se cierra en %.1f s" % (float(estado["plazo"]) - tiempo)
			if not resuelto: _puerta("salida", abierta)
			if abierta and celda.y <= 4: _ganar()
			if golem == null: mensaje = "Sin guardián no hay contrapeso. R repone la sala."
	_actualizar_hud()


func recibir(id: String, elemento: String, _dir: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> void:
	if not listo or resuelto or fallo or not piezas.has(id): return
	var pieza: Area3D = piezas[id]
	match numero:
		2:
			if id == "valvula": _usar(id)
		4:
			if id == "llenar" and elemento == "agua":
				estado["llenando"] = true
				pieza.cambiar_color(Color(0.2, 0.7, 0.95), "Llenando")
			elif id == "vaciar" and Terreno3D.celda_de(jugador.global_position).y < 9: _usar(id)
		5:
			if elemento == "agua":
				estado["planta"] = "crecida"
				_puerta("zarza", false)
				_puente(datos["datos"]["puente"], true, Color(0.35, 0.60, 0.22))
				pieza.cambiar_color(Color(0.3, 0.7, 0.25), "Raíz crecida")
			elif elemento == "fuego":
				estado["planta"] = "quemada"
				_puerta("zarza", true)
				_puente(datos["datos"]["puente"], false)
				pieza.cambiar_color(Color(0.25, 0.19, 0.12), "Raíz quemada")
		8:
			if elemento == "agua":
				estado[id + "_t"] = tiempo
				pieza.cambiar_color(Color(0.2, 0.7, 0.95))
				if id == "exceso":
					estado.erase("a_t")
					estado.erase("b_t")
					mensaje = "El exceso ha vaciado las pilas. Puedes volver a intentarlo."
		14:
			if id == "desague" and _prof(datos["datos"]["vaso"]) < 0.25 and Terreno3D.celda_de(jugador.global_position).distance_to(pieza.celda) <= 2.0: _usar(id)
		15:
			if elemento == "agua" and not pieza.quemada:
				pieza.mojada = true
				pieza.cambiar_color(Color(0.20, 0.50, 0.72))
			elif elemento == "fuego" and not pieza.mojada: _prender(id, tiempo)
		16:
			if id == "desague": _usar(id)
		17:
			if elemento == "agua":
				pieza.revelada = true
				pieza.cambiar_color(Color(0.65, 0.75, 0.57) if pieza.datos["seguro"] else Color(0.68, 0.37, 0.28), String(pieza.datos["texto"]))
		19:
			if id in ["va", "vb"]: _usar(id)


func recibir_pulso(id: String, _pulso: Pulso3D) -> void:
	if numero != 18 or not piezas.has(id): return
	var pieza: Area3D = piezas[id]
	var verdadera: bool = bool(pieza.datos.get("verdadero", false))
	pieza.revelada = true
	pieza.cambiar_color(Color(0.5, 0.8, 0.95), "Eco doble" if verdadera else "Eco seco")
	if verdadera:
		Sfx.play(pieza, "pulso_resonante", 0.6)
		get_tree().create_timer(0.28).timeout.connect(func() -> void:
			if is_instance_valid(pieza): Sfx.play(pieza, "pulso_resonante", 0.52))
	else: Sfx.play(pieza, "pulso_resonante", 0.8)


func _usar(id: String) -> void:
	if not piezas.has(id): return
	match numero:
		2:
			estado["sentido"] = -1 if int(estado.get("sentido", -1)) == 1 else 1
			piezas[id].cambiar_color(Color(0.25, 0.7, 0.85), "A → B" if estado["sentido"] == 1 else "B → A")
		4:
			if id == "vaciar" and _prof(datos["datos"]["canal"]) >= 0.5:
				estado["desague"] = true
				piezas[id].cambiar_color(Color(0.3, 0.8, 0.5), "Desagüe abierto")
		14:
			if _prof(datos["datos"]["vaso"]) < 0.25:
				estado["desague"] = true
				piezas[id].cambiar_color(Color(0.3, 0.8, 0.5), "Desagüe abierto")
		16:
			if id == "reliquia" and not estado.get("reliquia", false):
				estado["reliquia"] = true
				piezas[id].cuerpo.visible = false
				if not estado.get("desague", false): _puerta("retorno", false)
			elif id == "desague":
				estado["desague"] = true
				piezas[id].cambiar_color(Color(0.3, 0.8, 0.5), "Desagüe abierto")
		18:
			if bool(piezas[id].datos.get("verdadero", false)):
				_puerta("pared_15", true)
				_ganar()
			else: mensaje = "Esta pared no tiene galería detrás."
		19:
			estado["canal"] = id
			var x: int = 14 if id == "vb" else 6
			_anadir([x,8,x,13], 8.0)
			piezas[id].cambiar_color(Color(0.3, 0.7, 0.95), "Canal abierto")
			if id == "va": mensaje = "El canal oeste devuelve el agua al desagüe."


func _prender(id: String, instante: float) -> void:
	var pieza: Area3D = piezas[id]
	if pieza.quemada or pieza.mojada or estado.has("arde_" + id): return
	estado["arde_" + id] = instante


func _procesar_mecha() -> void:
	var nuevos: Array = []
	for id in piezas:
		if not estado.has("arde_" + id) or tiempo < float(estado["arde_" + id]): continue
		var p: Area3D = piezas[id]
		if p.quemada or p.mojada: continue
		p.quemada = true
		p.cambiar_color(Color(0.95, 0.32, 0.09))
		if p.celda == _celda(datos["datos"]["terminal"]):
			if _activo("placa"): _ganar()
			else:
				fallo = true
				mensaje = "El fuego llegó sin ti en el descansillo. R prepara otra mecha."
		for otro in piezas:
			if piezas[otro].celda.distance_to(p.celda) == 1.0: nuevos.append(otro)
	for id in nuevos: _prender(String(id), tiempo + 0.8)


func _puente(celdas: Array, poner: bool, color: Color = Color(0.55, 0.58, 0.54)) -> void:
	for a in celdas:
		var c: Vector2i = _celda(a)
		if poner and not plataformas.has(c):
			var m := MeshInstance3D.new()
			var caja := BoxMesh.new()
			caja.size = Vector3(Terreno3D.casilla, 0.15, Terreno3D.casilla)
			m.mesh = caja
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			m.material_override = mat
			m.position = Terreno3D.centro_de(c, Terreno3D.alto_suelo)
			add_child(m)
			plataformas[c] = m
			Terreno3D.plataformas_tierra[c] = Terreno3D.alto_suelo + 0.1
		elif not poner and plataformas.has(c):
			plataformas[c].queue_free()
			plataformas.erase(c)
			Terreno3D.plataformas_tierra.erase(c)


func _crear_hud() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 15
	add_child(capa)
	var panel := VBoxContainer.new()
	panel.position = Vector2(18, 110)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(panel)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 19)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 6)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hud)
	detalle = Label.new()
	detalle.add_theme_font_size_override("font_size", 16)
	detalle.add_theme_color_override("font_outline_color", Color.BLACK)
	detalle.add_theme_constant_override("outline_size", 5)
	detalle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(detalle)


func _actualizar_hud() -> void:
	if hud == null: return
	hud.text = "%02d / 20 · %s\n%s\nR reiniciar · RePág/AvPág cambiar · F1 pista · E usar" % [numero, datos["titulo"], datos["objetivo"]]
	detalle.text = ("RESUELTO · " if resuelto else "") + mensaje
	if mostrar_pista: detalle.text += "\n" + String(datos["pista"])


func _input(evento: InputEvent) -> void:
	if not listo or not (evento is InputEventKey) or not evento.pressed or evento.echo: return
	if evento.keycode == KEY_F1:
		mostrar_pista = not mostrar_pista
		get_viewport().set_input_as_handled()
	elif evento.keycode == KEY_R:
		_cambiar(numero)
	elif evento.keycode == KEY_PAGEDOWN:
		_cambiar(numero % 20 + 1)
	elif evento.keycode == KEY_PAGEUP:
		_cambiar((numero + 18) % 20 + 1)
	elif evento.keycode == KEY_E:
		var cercana: String = ""
		var distancia: float = Terreno3D.casilla * 1.7
		for id in piezas:
			if String(piezas[id].datos["tipo"]) not in ["valvula", "reliquia", "eco"]: continue
			var dis: float = jugador.global_position.distance_to(piezas[id].global_position)
			if dis < distancia:
				distancia = dis
				cercana = String(id)
		if cercana != "":
			_usar(cercana)
			get_viewport().set_input_as_handled()


func _cambiar(n: int) -> void:
	Engine.time_scale = 1.0
	get_viewport().set_input_as_handled()
	get_tree().change_scene_to_file("res://escenas/PruebaPtConcepto%02d.tscn" % n)


func _exit_tree() -> void:
	for c in plataformas: Terreno3D.plataformas_tierra.erase(c)

extends "res://herramientas/captura_salas_montados.gd"
## 8/12/2026 · PRUEBA EN EL JUEGO de los dos combates rehechos tras la revisión de Pablo en el laboratorio de conceptos («A cambiar»):
##   · ruinas_trampa_viva (PtCombate1): las cuatro cabezas de la columna central escupen POR TURNOS y en el sentido del reloj (e → s → o → n), nunca dos a la vez.
##   · carga_y_tirador (PtCombate2): con la jugadora quieta en la entrada, los guerreros llegan a ella en pocos segundos (amenaza inmediata) y el arquero empieza LEJOS,
##     fuera de su alcance, y tiene que acercarse (amenaza incipiente).
## NECESITA VENTANA (carga los niveles de verdad).
##   godot --path . --script res://herramientas/prueba_combates_rehechos.gd -- PtCombate1|PtCombate2
## Sin ventana o sin nivel sale SALTADA (así la lanza la batería):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_combates_rehechos.gd


func _escenario() -> void:
	kit_de_pruebas = true
	var nivel: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("Pt"):
			nivel = a
	if not ["PtCombate1", "PtCombate2"].has(nivel) or DisplayServer.get_name() == "headless":
		_saltar_prueba("prueba_combates_rehechos pide el nivel y ventana (saca fotos): godot --path . --script res://herramientas/prueba_combates_rehechos.gd -- PtCombate1|PtCombate2")
		return
	root.get_window().size = Vector2i(1600, 900)
	var salas: Array = _salas(nivel)
	await cargar("res://escenas/Prueba%s.tscn" % nivel, true)
	if maqueta == null:
		return
	if nivel == "PtCombate1":
		await _dragones(salas)
	elif nivel == "PtCombate2":
		await _carga(salas)


func _sala(salas: Array, id: String) -> Dictionary:
	for s in salas:
		if String(s["id"]) == id:
			return s
	return {}


## La sala: la caja de sus piezas (si el mapa trae receta) con margen, o la zona `pt_` del mapa.
func _caja(s: Dictionary) -> Rect2i:
	return (s["piezas"] as Rect2i).grow(3) if s.has("piezas") else (s["rect"] as Rect2i)


## La zona `de=` del vigía de la sala cuya pieza `cat<n>_<pieza>` está en el mapa (el prefijo `cat<n>` es el mismo para todas las piezas de una sala).
func _zona_vigia(nivel: String, pieza: String, si_no: Rect2i) -> Rect2i:
	var texto: String = FileAccess.get_file_as_string(RUTA_MAPA % nivel)
	var m: RegExMatch = RegEx.create_from_string("; pieza (cat\\d+)_%s " % pieza).search(texto)
	if m == null:
		return si_no
	var v: RegExMatch = RegEx.create_from_string("; pieza %s_vg vigia .*de=(-?\\d+),(-?\\d+)\\.\\.(-?\\d+),(-?\\d+)" % m.get_string(1)).search(texto)
	if v == null:
		return si_no
	var a := Vector2i(v.get_string(1).to_int(), v.get_string(2).to_int())
	var b := Vector2i(v.get_string(3).to_int(), v.get_string(4).to_int())
	return Rect2i(a.min(b), (a - b).abs() + Vector2i.ONE)


func _dragones(salas: Array) -> void:
	var trampas: Dictionary = {}
	for t in maqueta.find_children("*", "TrampaDragon3D", true, false):
		var n: String = String(t.name)
		if n.ends_with("_dn") or n.ends_with("_de") or n.ends_with("_ds") or n.ends_with("_do"):
			trampas[n.right(1)] = t
	_ok("ruinas_trampa_viva: cuatro cabezas en la columna central", trampas.size() == 4, str(trampas.keys()))
	if trampas.size() != 4:
		return
	var s: Dictionary = _sala(salas, "ruinas_trampa_viva")
	var r: Rect2i = _caja(s)
	# 8/12 (Pablo: «añade verracos»): dos verracos con barda de madera en los brazos oeste y este, mirando a la columna.
	var verracos: Array = []
	for v in root.find_children("*", "Verraco3D", true, false):
		if not verracos.has(v) and r.has_point(Terreno3D.celda_de((v as Node3D).global_position)):
			verracos.append(v)
	_ok("ruinas_trampa_viva: dos verracos con barda de madera", verracos.size() == 2 and verracos.all(func(v): return String(v.barda) == "madera"), "%d" % verracos.size())
	colocar_jugador(_casilla_libre(Rect2i(r.position.x, r.end.y - 2, r.size.x, 1)))
	# Se apunta qué cabeza está en FUEGO cada 0,1 s durante 13 s y el orden en que empiezan.
	var orden: Array = []
	var dos_a_la_vez: int = 0
	var antes: Dictionary = {}
	for _i in range(130):
		await avanzar_s(0.1)
		var en_fuego: Array = []
		for k in trampas:
			var f: bool = int((trampas[k] as TrampaDragon3D).fase) == TrampaDragon3D.Fase.FUEGO
			if f:
				en_fuego.append(k)
				if not bool(antes.get(k, false)):
					orden.append(k)
			antes[k] = f
		if en_fuego.size() > 1:
			dos_a_la_vez += 1
	var texto: String = "".join(orden)
	print("orden de encendido: ", texto)
	_ok("ruinas_trampa_viva: nunca escupen dos a la vez", dos_a_la_vez == 0, "%d muestras" % dos_a_la_vez)
	_ok("ruinas_trampa_viva: giran en el sentido del reloj (e → s → o → n)", texto.length() >= 5 and ("esonesone").contains(texto.substr(0, 5)), texto)
	await _foto_amplia(r, "res://output/ruinas_trampa_viva_gira.jpg")


func _carga(salas: Array) -> void:
	var s: Dictionary = _sala(salas, "carga_y_tirador")
	var zona: Rect2i = s["rect"]
	var guerreros: Array = []
	var arquero: Combate3D = null
	var r: Rect2i = _zona_vigia("PtCombate2", "res", _caja(s))
	print("zona del vigía: ", r)
	var entrada: Vector2i = _casilla_libre(Rect2i(r.position.x, r.end.y - 1, r.size.x, 1))
	colocar_jugador(entrada)
	await avanzar_s(0.5)
	for c in get_nodes_in_group("combate3d"):
		var cb: Combate3D = c as Combate3D
		if cb == null or not r.has_point(Terreno3D.celda_de(cb.global_position)):
			continue
		if cb.arquero:
			arquero = cb
		else:
			guerreros.append(cb)
	_ok("carga_y_tirador: dos guerreros y un arquero", guerreros.size() == 2 and arquero != null, "%d guerreros, arquero %s" % [guerreros.size(), arquero != null])
	if arquero == null or guerreros.is_empty():
		return
	_ok("carga_y_tirador: el arquero no es de puesto", not arquero.fijo)
	for g in guerreros + [arquero]:
		var cb: Combate3D = g
		print("  %s celda %s quieto=%s estado=%s objetivo=%s dist=%.1f u (detecta a %.1f) proceso=%s" % [cb.name, Terreno3D.celda_de(cb.global_position), cb.quieto, cb.estado,
			cb.objetivo != null, cb.global_position.distance_to(jugador.global_position), Combate3D.RADIO_DETECCION, cb.is_physics_processing()])
	var vida0: float = float(jugador.get("vida"))
	var t_guerrero: float = -1.0
	var d_arquero0: float = arquero.global_position.distance_to(jugador.global_position) / Terreno3D.casilla
	var d_arquero_min: float = d_arquero0
	var t_dano: float = -1.0
	for i in range(150):
		await avanzar_s(0.1)
		if t_dano < 0.0 and float(jugador.get("vida")) < vida0:
			t_dano = (i + 1) * 0.1
		if i % 10 == 9:
			var t: String = ""
			for g in guerreros + [arquero]:
				if is_instance_valid(g):
					var cb: Combate3D = g
					t += "%s %s %s rango=%s carga=%.1f ataque=%.1f stun=%.1f int=%.1f mov=%d · " % [String(g.name).right(6), Terreno3D.celda_de(cb.global_position), cb.estado,
						cb.get("_en_rango"), float(cb.get("_carga")), float(cb.get("_ataque")), cb.stun_timer, cb.interrupcion, cb.moviendo]
			print("  t=%.0f s jugadora %s · %s" % [(i + 1) * 0.1, Terreno3D.celda_de(jugador.global_position), t])
		for g in guerreros:
			if is_instance_valid(g) and t_guerrero < 0.0 and ((g as Node3D).global_position.distance_to(jugador.global_position) < Terreno3D.casilla * 1.6 or float(jugador.get("vida")) < vida0):
				t_guerrero = (i + 1) * 0.1
		if is_instance_valid(arquero):
			d_arquero_min = minf(d_arquero_min, arquero.global_position.distance_to(jugador.global_position) / Terreno3D.casilla)
	print("guerrero a su lado a los %.1f s · arquero: empieza a %.1f casillas, llega a %.1f · vida %.0f → %.0f" % [t_guerrero, d_arquero0, d_arquero_min, vida0, float(jugador.get("vida"))])
	print("primer daño a la jugadora a los %.1f s" % t_dano)
	_ok("carga_y_tirador: los guerreros llegan enseguida (≤ 4 s)", t_guerrero > 0.0 and t_guerrero <= 4.0, "%.1f s" % t_guerrero)
	_ok("carga_y_tirador: el arquero empieza fuera de su alcance (> 3 casillas)", d_arquero0 > Combate3D.ARQUERO_ALCANCE / Terreno3D.casilla + 0.3, "%.1f casillas" % d_arquero0)
	_ok("carga_y_tirador: el arquero se acerca hasta su alcance (≤ 3 casillas en 15 s)", d_arquero_min <= Combate3D.ARQUERO_ALCANCE / Terreno3D.casilla + 0.2, "%.1f → %.1f" % [d_arquero0, d_arquero_min])
	_ok("carga_y_tirador: a los 2 s todavía no ha recibido daño (el arquero aún no llega)", t_dano < 0.0 or t_dano > 2.0, "%.1f s" % t_dano)
	await _foto_amplia(r.grow(1), "res://output/carga_y_tirador_en_juego.jpg")

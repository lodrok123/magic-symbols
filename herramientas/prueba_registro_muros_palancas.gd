extends "res://herramientas/escenario_base.gd"
## 31/12/2026 (MS-858): lo que el registro de la partida apunta de los muros agrietados (`muro_roto`: qué lo rompió) y de las palancas (`palanca_usada`).
## Sala F10 del laboratorio de fuego, con hechizos, un barril que explota de verdad y la tecla E. Lo lee herramientas/metricas_partida.py.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_registro_muros_palancas.gd

const RUTA_LAB: String = "res://laboratorios/LabPuzlesFuego3D.tscn"
const C_PALANCA := Vector2i(20, 14)
const C_AGUJA := Vector2i(19, 12)


func _escenario() -> void:
	await cargar(RUTA_LAB)
	var lab: Node = maqueta.get_node_or_null("Reglas")
	_ok("0 el laboratorio cuelga de la escena", lab != null)
	if lab == null:
		return
	PlayLog.event("prueba_registro_muros_palancas")      # abre el diario
	var q: Dictionary = lab.call("nuevo", "F10")
	var muro: MuroAgrietado3D = q["muro"]
	var grande: Barril3D = (lab.get("_puzle_nodo") as Puzle3D).nodo("f6_grande") as Barril3D
	lanzador.tinta = null
	await avanzar_s(0.5)
	_ok("0 al cargar no se apunta ningún muro roto ni ninguna palanca", eventos("muro_roto").is_empty() and eventos("palanca_usada").is_empty())

	# 1 · Dos flechas de tierra al muro del nicho.
	lanzar_a_celda("tierra", ["flecha"], Vector2i(18, 11), Vector2i(18, 13))
	await avanzar_s(2.0)
	_ok("1 el primer golpe no lo rompe ni se apunta", not muro.roto_ya and eventos("muro_roto").is_empty(), "golpes %d" % muro.recibidos)
	lanzar_a_celda("tierra", ["flecha"], Vector2i(18, 11), Vector2i(18, 13))
	await avanzar_s(2.0)
	var ev: Array = eventos("muro_roto")
	_ok("1 el segundo lo rompe y sale UN `muro_roto`", muro.roto_ya and ev.size() == 1, str(ev))
	if ev.size() == 1:
		var e: Dictionary = ev[0]
		_ok("1 con la casilla, el id y el tipo", int(e["celda"][0]) == 18 and int(e["celda"][1]) == 11 and str(e["id"]) == "f10_muro" and str(e["tipo"]) == "muro", str(e))
		_ok("1 lo rompió un hechizo de tierra en flecha", str(e["por"]) == "hechizo" and str(e.get("elemento", "")) == "tierra" and str(e.get("glifos", [])).contains("flecha") and str(e.get("forma", "")) == "proyectil", str(e))
	muro.romper()
	muro.recibir_explosion(muro.global_position)
	_ok("1 romperlo otra vez no lo repite", eventos("muro_roto").size() == 1)

	# 2 · Un muro nuevo al lado del barril grande, que explota con una flecha de fuego.
	var otro := MuroAgrietado3D.new()
	otro.name = "reg_muro"
	otro.preparar(Vector2i(22, 11), 2)
	muro.get_parent().add_child(otro)
	await avanzar(3)
	lanzar_a_celda("fuego", ["flecha"], Vector2i(22, 12), Vector2i(20, 12))
	var t0: float = reloj.t
	while not otro.roto_ya and reloj.t - t0 < 8.0:
		await process_frame
	await avanzar_s(0.5)
	ev = eventos("muro_roto")
	_ok("2 el barril explota y rompe el muro: segundo `muro_roto`", otro.roto_ya and grande.explotado and ev.size() == 2, str(ev))
	if ev.size() == 2:
		var e2: Dictionary = ev[1]
		_ok("2 dice que fue el barril y cuál", str(e2["por"]) == "barril" and str(e2.get("causante_id", "")) == "f6_grande" and str(e2["id"]) == "reg_muro", str(e2))

	# 3 · La palanca, con E.
	var pal := Pulsador3D.new()
	pal.name = "reg_palanca"
	pal.preparar(C_PALANCA, "palanca", 1.0)
	muro.get_parent().add_child(pal)
	await _junto(C_PALANCA + Vector2i(0, -1))
	await _pulsar_e()
	ev = eventos("palanca_usada")
	_ok("3 E junto a la palanca: UN `palanca_usada`", ev.size() == 1, str(ev))
	if ev.size() == 1:
		var e3: Dictionary = ev[0]
		_ok("3 con casilla, id, estado y que fue la jugadora", int(e3["celda"][0]) == C_PALANCA.x and int(e3["celda"][1]) == C_PALANCA.y and str(e3["id"]) == "reg_palanca"
			and str(e3["tipo"]) == "pulsador" and str(e3["estado"]) == "activada" and e3["jugadora"] == true, str(e3))
	await _pulsar_e()
	_ok("3 E otra vez sin rearmar no se apunta", eventos("palanca_usada").size() == 1)
	await avanzar_s(1.5)
	await _pulsar_e()
	_ok("3 rearmada, el segundo uso sí", eventos("palanca_usada").size() == 2)
	pal.queue_free()

	# 4 · La aguja de la vía, con E.
	var ag := Aguja3D.new()
	ag.name = "reg_aguja"
	ag.preparar(C_AGUJA, "n", "e")
	muro.get_parent().add_child(ag)
	await _junto(C_AGUJA + Vector2i(0, 1))
	await _pulsar_e()
	ev = eventos("palanca_usada")
	_ok("4 E junto a la aguja: se apunta con el ramal en que queda", ev.size() == 3 and str(ev.back()["tipo"]) == "aguja" and str(ev.back()["estado"]) == "b" and ev.back()["jugadora"] == true, str(ev.back()))
	await avanzar_s(1.0)
	ag.cambiar()
	ev = eventos("palanca_usada")
	_ok("4 movida por una regla: se apunta que no fue la jugadora", ev.size() == 4 and ev.back()["jugadora"] == false and str(ev.back()["estado"]) == "a", str(ev.back()))


func _junto(c: Vector2i) -> void:
	colocar_jugador(c)
	await avanzar_s(1.0)


func _pulsar_e() -> void:
	_tecla(KEY_E, true)
	await avanzar(3)
	_tecla(KEY_E, false)
	await avanzar(3)

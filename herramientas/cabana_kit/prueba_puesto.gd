extends "res://herramientas/escenario_base.gd"
## PRUEBA Y CAPTURAS DEL PUESTO DEL GUARDABOSQUES POR DENTRO (19/12/2026): subir a la vigía de la torre, leer su hoja, bajar, entrar en la
## cabaña amueblada, la trampilla escondida bajo la alfombra hasta leer la última hoja, y que la trampilla lleve a la Cueva del Canouro.
## NECESITA VENTANA:  godot --path . --fixed-fps 30 --script res://herramientas/cabana_kit/prueba_puesto.gd
## Capturas: docs/conceptos/cabana_guardabosques/puesto/*.jpg

const DIR := "res://docs/conceptos/cabana_guardabosques/puesto/"


func _foto(nombre: String) -> void:
	await avanzar(12)
	_ok("foto " + nombre, root.get_texture().get_image().save_jpg(DIR + nombre + ".jpg", 0.92) == OK)


func _a_la_puerta(p: Node, k: String) -> void:
	var punto: Vector3 = p.call("_puerta", k)
	colocar_jugador(Terreno3D.celda_de(punto))
	var pj: Node3D = jugador.get("pj") as Node3D
	var y: float = jugador.position.y
	jugador.position = Vector3(punto.x, y, punto.z)
	if pj != null:
		pj.position = jugador.position
	await avanzar(10)


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/CabanaPintada.tscn", false)
	await avanzar(40)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		if cl.layer == 90:
			cl.visible = false                       # el cartel del comparador de la pintura
	var p: Node = maqueta.get_node_or_null("PuestoGuardabosques")
	_ok("el nodo del puesto está en la escena", p != null)
	if p == null:
		return
	var n: int = 0
	while not p.get("_listo") and n < 300:
		await avanzar(1)
		n += 1
	_ok("el puesto monta sus dos salas", p.get("_listo") and (p.get("_salas") as Dictionary).size() == 2)
	_ok("no hay guardabosques en persona (letra m)", not String("\n".join(maqueta.get("_mapa"))).contains("m"))
	for id in ["cab_torre", "cab_casa", "cab_hoja_torre", "cab_hoja_final", "cab_trampilla"]:
		_ok("está la pieza " + id, maqueta.find_child(id, true, false) != null)
	var cam_juego: Camera3D = maqueta.get("_camara") as Camera3D
	_ok("la cámara del juego no pinta las salas", cam_juego != null and not cam_juego.get_cull_mask_value(20))

	# --- la torre
	await _a_la_puerta(p, "torre")
	await _foto("1_puerta_torre")
	var t: Array = p.call("a_tiro")
	_ok("en la puerta de la torre, E sube", t == ["entrar", "torre"], str(t))
	await p.call("entrar", "torre")
	await avanzar(20)
	_ok("dentro de la vigía", p.get("dentro") == "torre" and (p.get("_camara") as Camera3D).current)
	await _foto("2_vigia")
	var llego: bool = await mover_hacia(Vector2i(21, 25), 8.0, 0.45)
	_ok("se anda por la vigía", llego, "casilla %s" % celda_jugador())
	await mover_hacia(Vector2i(21, 24), 2.0, 0.3)            # la hoja ocupa su casilla: se arrima hasta tocarla
	var hoja: Node = maqueta.find_child("cab_hoja_torre", true, false)
	_ok("la hoja de la vigía está a tiro de E", hoja != null and hoja.call("cerca"))
	for i in 3:
		hoja.call("usar")
	_ok("leída la hoja de la vigía", Flags.i().tiene("cabanaguardabosques.hoja.torre"))
	await _foto("3_vigia_hoja")
	await avanzar(30)
	colocar_jugador(Vector2i(21, 25))                          # despegarse de la hoja (contra ella, W no mueve y mover_hacia se rinde)
	await avanzar(5)
	await mover_hacia(Vector2i(21, 26), 8.0, 0.45)
	t = p.call("a_tiro")
	_ok("en la boca de la escalera, E baja", t == ["salir", "torre"], "%s casilla %s pos %s" % [t, celda_jugador(), jugador.position])
	await p.call("salir")
	await avanzar(20)
	_ok("fuera otra vez, con la cámara del juego", p.get("dentro") == "" and cam_juego.current)
	await _foto("4_fuera_torre")

	# --- la cabaña
	await _a_la_puerta(p, "cabana")
	t = p.call("a_tiro")
	_ok("en la puerta de la cabaña, E entra", t == ["entrar", "cabana"], str(t))
	await p.call("entrar", "cabana")
	await avanzar(20)
	_ok("dentro de la cabaña", p.get("dentro") == "cabana")
	await _foto("5_cabana")
	var sala_cab: Node = p.get("_salas")["cabana"]
	_ok("la cabaña está amueblada (hogar, cama, escritorio, mesa, sillas, estantería, arcón)",
		["HogarEncendido", "TorreCama", "TorreEscritorio", "SumicioMesaPan", "SumicioSilla", "SumicioEstanteriaDespacho", "SumicioArconAprendiz"].all(
			func(nm): return sala_cab.find_child(nm + "*", false, false) != null))
	await mover_hacia(Vector2i(5, 25), 10.0, 0.45)
	_ok("se anda de la puerta a la trampilla sin chocar con los muebles", celda_jugador() == Vector2i(5, 25), "casilla %s" % celda_jugador())
	colocar_jugador(Vector2i(4, 25))                            # junto a la alfombra, sin pisarla: que se vea en la foto
	await avanzar(5)
	t = p.call("a_tiro")
	_ok("al principio la trampilla no se ve ni se usa", t.is_empty() and not p.get("_descubierta"), str(t))
	await _foto("6_cabana_sin_trampilla")
	colocar_jugador(Vector2i(4, 25))
	await avanzar(5)
	var final: Node = maqueta.find_child("cab_hoja_final", true, false)
	_ok("la última hoja está a tiro de E", final != null and final.call("cerca"))
	for i in 3:
		final.call("usar")
	_ok("leída la última hoja", Flags.i().tiene("cabanaguardabosques.hoja.final"))
	await avanzar(45)
	_ok("la alfombra se aparta y descubre la trampilla", p.get("_descubierta"))
	colocar_jugador(Vector2i(5, 25))
	await avanzar(10)
	t = p.call("a_tiro")
	_ok("ahora la trampilla está a tiro", t == ["trampilla", ""], str(t))
	await _foto("7_trampilla_descubierta")
	var salida: Node = maqueta.find_child("cab_trampilla", true, false)
	_ok("la trampilla va a la Cueva del Canouro", String(salida.get("destino")) == "PtCanouroJefe:inicio")
	_ok("la trampilla no se dispara sola con E (manda el puesto)", not salida.is_processing_unhandled_input())
	# y de verdad baja: se carga la Cueva del Canouro
	p.call("bajar_trampilla")
	var cueva: Node = null
	for i in 400:
		await avanzar(1)
		cueva = root.find_child("PruebaPtCanouroJefe", true, false)
		if cueva != null:
			break
	_ok("la trampilla carga la Cueva del Canouro", cueva != null, "nivel actual: %s" % [root.get_children().map(func(n): return n.name)])
	if cueva != null:
		await avanzar(60)
		await _foto("8_cueva_canouro")

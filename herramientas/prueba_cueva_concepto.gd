extends "res://herramientas/prueba_cueva_terrafina.gd"
## La copia jugable del concepto de la Cueva de Terra Fina (29/12/2026), con las mismas comprobaciones que la cueva de la ruta. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cueva_concepto.gd -- <parte>
## partes: nivel (carga, piezas, suelo y paredes) · camino (se llega a cada sala) · puzles (haz, lesmas, muro) · jefe (arena, tercer hueco, salida) · muerte (se vuelve a la puerta de la arena). Acaba con «FALLOS: n».
const COPIA: String = "CuevaTerrafinaConcepto01"


func _escenario() -> void:
	Partida.carpeta = CARPETA
	kit_de_pruebas = false
	avisos_permitidos = ["la cámara tendrá que acercarse al máximo", "pide muro, que aquí aún no se tiene", "tiene poco sitio para huir"]      # el muro sale del cofre del rostro; el gatopedro de la vagoneta es del concepto
	mapa_a_mano = "montado por tools/montar_cueva_concepto.py"
	Flags.nuevo()
	Estado.nuevo()
	var parte: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "nivel"
	await _cargar_nivel(COPIA)
	_ok("guarda aparte de la demo", Partida.carpeta == "user://partidas_cueva_concepto", Partida.carpeta)
	Partida.carpeta = CARPETA
	match parte:
		"nivel":
			_ok("se empieza con fuego, flecha y dos huecos", Repertoire.max_sigils_per_page == 2, str(Repertoire.max_sigils_per_page))
			await _comprobar_estatico()
			await _comparar_colision(COPIA)
		"camino":
			await _recorrer(false)
		"puzles":
			await _puzles()
		"jefe":
			await _jefe()
		"muerte":
			await _muerte()
	await _descargar()
	_borrar_carpeta()


func _puzles() -> void:
	var raices: Callable = func(a: Vector2i, b: Vector2i) -> Array: return [Terreno3D.bloqueada(a), Terreno3D.bloqueada(b)]
	(jugador as Jugador3D).vida = 1.0e9
	# Sala del haz: con dos flechas seguidas rebrotan; el haz las prende a la vez.
	var a := Vector2i(13, 69)
	var b := Vector2i(14, 69)
	_ok("las raíces cierran la sala del haz", raices.call(a, b) == [true, true], str(raices.call(a, b)))
	Repertoire.set_active(PackedStringArray(["fuego"]), PackedStringArray(["flecha", "haz", "muro"]))
	colocar_jugador(Vector2i(16, 69))
	await avanzar(5)
	lanzar("fuego", ["flecha"], Vector3.LEFT)
	await avanzar_s(6.0)
	_ok("una flecha no las quita", raices.call(a, b) == [true, true], str(raices.call(a, b)))
	lanzar("fuego", ["linea_x"], Vector3.LEFT)
	await avanzar_s(6.0)
	_ok("el haz sí", raices.call(a, b) == [false, false], str(raices.call(a, b)))
	# Las raíces de dos: el muro de dos rayas (2 huecos) las prende a la vez.
	a = Vector2i(23, 32)
	b = Vector2i(24, 32)
	_ok("las raíces de dos cierran el paso a la arena", raices.call(a, b) == [true, true], str(raices.call(a, b)))
	for x in [23, 24]:
		if Terreno3D.bloqueada(a) or Terreno3D.bloqueada(b):
			colocar_jugador(Vector2i(x, 33))
			await avanzar(5)
			lanzar("fuego", ["linea_z", "linea_z"], Vector3.FORWARD)
			await avanzar_s(6.0)
	_ok("el muro de dos las quema", raices.call(a, b) == [false, false], str(raices.call(a, b)))
	# Las lesmas en fila: un haz desde la puerta da a las tres.
	colocar_jugador(Vector2i(7, 61))
	await avanzar(3)
	var limos: Array = get_nodes_in_group("combate3d").filter(func(e: Node) -> bool: return Rect2i(2, 57, 6, 9).has_point(Terreno3D.celda_de((e as Node3D).global_position)))
	_ok("en la sala de las lesmas hay cinco enemigos", limos.size() == 5, str(limos.size()))
	var fila: Array = limos.filter(func(e: Combate3D) -> bool: return Terreno3D.celda_de(e.global_position).y == 61)
	var vidas: Array = fila.map(func(e: Combate3D) -> float: return e.health)
	lanzar("fuego", ["linea_x"], Vector3.LEFT)
	await avanzar_s(0.6)
	var tocadas: int = 0
	for i in range(fila.size()):
		if not is_instance_valid(fila[i]) or fila[i].muerto or fila[i].health < vidas[i]:
			tocadas += 1
	_ok("un haz desde la puerta da a las tres lesmas", fila.size() == 3 and tocadas == 3, "%d de %d" % [tocadas, fila.size()])


func _jefe() -> void:
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var jefe: Combate3D = pz.nodo("jefe1") as Combate3D
	_ok("el Xigantón de verdad está en la arena", jefe != null and jefe.get("_jefe_elem") != null)
	_ok("sin cofre", pz.nodo("jefe1_cofre") == null)
	var puerta: Node = pz.nodo("jefe1_puerta")
	_ok("la salida empieza cerrada", puerta != null and not bool(puerta.get("abierta")) and Terreno3D.bloqueada(Vector2i(15, 20)))
	(jugador as Jugador3D).vida = 1.0e9
	colocar_jugador(Vector2i(23, 26))
	await avanzar(5)
	await mover_hacia(Vector2i(19, 26), 8.0)
	await avanzar_s(4.0)
	_ok("al entrar se cierra la boca con enredaderas", Terreno3D.bloqueada(Vector2i(21, 25)) and Terreno3D.bloqueada(Vector2i(21, 26)), str(celda_jugador()))
	await avanzar_s(12.0)
	_ok("tras la presentación el jefe pelea", not bool(jefe.get("quieto")))
	var antes: int = Repertoire.max_sigils_per_page
	jefe.receive_damage(1.0e9)
	await avanzar_s(7.0)
	_ok("al caer se abre la salida", bool(puerta.get("abierta")) and not Terreno3D.bloqueada(Vector2i(15, 20)))
	_ok("y se pasa de 2 a 3 glifos por página", antes == 2 and Repertoire.max_sigils_per_page == 3, "%d -> %d" % [antes, Repertoire.max_sigils_per_page])


func _muerte() -> void:
	var jg: Jugador3D = jugador as Jugador3D
	jg.vida = 1.0e9
	colocar_jugador(Vector2i(23, 26))
	await avanzar(5)
	await mover_hacia(Vector2i(19, 26), 8.0)
	await avanzar_s(16.0)
	jg.set("_t_inv", 0.0)
	jg.vida = 1.0
	jg.recibir_dano(100000)
	for i in 24:
		await avanzar_s(0.5)
		if not jg.muerto:
			break
	await avanzar_s(3.0)
	_ok("al morir ante el jefe se vuelve a la puerta de la arena", not jg.muerto and celda_jugador().distance_to(Vector2i(23, 26)) < 3.0, str(celda_jugador()))

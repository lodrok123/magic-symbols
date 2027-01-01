extends "res://herramientas/comprobar_puzles_agua.gd"
## 31/12/2026 · LA PRÁCTICA DEL REBOTE DEL BOSQUE 01 (sala de detrás de la laxe), medida en el nivel horneado de la ruta: con qué se enciende la antorcha y con qué no.
## Extiende el comprobador de puzles para usar su haz sostenido (`barre`). Tarda varios minutos.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 medir_rebote_bosque01 -ALaVez 1 -Segundos 2400 [-Extra "recta|haz|muro|rebote"]
## Sin argumento, las cuatro familias. Falla si la flecha recta o el haz sin Rebote encienden la antorcha.

const BRASERO_ID: String = "cats11_br"
const BRASERO: Vector2i = Vector2i(10, 13)
const VENTANA: Vector2i = Vector2i(8, 15)

var _br: Node = null


func _escenario() -> void:
	Partida.carpeta = "user://medir_rebote_bosque01/"
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/Bosque01C.tscn", true, 4800)
	if maqueta == null or jugador == null:
		return
	for e in get_nodes_in_group("combate3d"):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_br = (maqueta.get_node("Puzles") as Puzle3D).nodo(BRASERO_ID)
	_ok("0 está la antorcha y empieza apagada", _br != null and not bool(_br.get("is_lit")))
	if _br == null:
		return
	Repertoire.max_glifos = 0
	for g in ["linea", "flecha", "rebote", "muro", "raido"]:
		Repertoire.unlock_sigil(g)
	Repertoire.max_sigils_per_page = 3
	var cuales: PackedStringArray = OS.get_cmdline_user_args()
	if cuales.has("fino"):
		await _fino()
	if cuales.has("abanico"):
		await _abanico()
	if cuales.is_empty() or cuales.has("recta"):
		await _rectas()
	if cuales.is_empty() or cuales.has("haz"):
		await _haces()
	if cuales.is_empty() or cuales.has("muro"):
		await _muros()
	if cuales.is_empty() or cuales.has("rebote"):
		await _rebotes()


## Las casillas desde las que se puede tirar: las que se pisan de la sala (la cámara de delante de la ventana y el pasillo de abajo).
func _casillas(x0: int, x1: int, y0: int, y1: int) -> Array:
	var r: Array = []
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if not Terreno3D.bloqueada(Vector2i(x, y)):
				r.append(Vector2i(x, y))
	return r


## Tira y dice si la antorcha prende antes de `espera` s; la deja apagada.
func _tiro(elemento: String, glifos: Array, desde: Vector2i, dir: Vector3, espera: float) -> bool:
	colocar_jugador(desde)
	lanzador.tinta.actual = lanzador.tinta.maxima
	lanzar(elemento, glifos, dir)
	return await _esperar(espera)


func _esperar(espera: float) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < espera and not bool(_br.get("is_lit")):
		await process_frame
	var si: bool = bool(_br.get("is_lit"))
	if si:
		_br.call("apagar_llama")
		await avanzar_s(0.6)
	return si


func _hacia(desde: Vector2i, meta: Vector2i) -> Vector3:
	var a: Vector3 = Terreno3D.centro_de(meta, 0.0) - Terreno3D.centro_de(desde, 0.0)
	return Vector3(a.x, 0.0, a.z)


## Flecha recta con 1, 2 y 3 flechas, apuntando a la antorcha y a la ventana con un margen a cada lado.
func _rectas() -> void:
	var salen: Array = []
	var n: int = 0
	for c: Vector2i in _casillas(3, 7, 13, 19):
		for meta: Vector2i in [BRASERO, VENTANA]:
			for giro in [-6.0, -2.0, 2.0, 6.0]:
				n += 1
				if await _tiro("fuego", ["flecha", "flecha", "flecha"], c, _hacia(c, meta).rotated(Vector3.UP, deg_to_rad(giro)), 2.6):
					salen.append("%s hacia %s %+.0f°" % [c, meta, giro])
	for c: Vector2i in [Vector2i(7, 14), Vector2i(7, 15), Vector2i(7, 16), Vector2i(6, 17)]:
		for receta in [["flecha"], ["flecha", "flecha"]]:
			n += 1
			if await _tiro("fuego", receta, c, _hacia(c, BRASERO), 2.6):
				salen.append("%s %s" % [c, receta])
	_ok("recta: ninguna flecha recta la enciende", salen.is_empty(), "%d tiros · %s" % [n, str(salen.slice(0, 12))])


## El haz sostenido (3 s) barriendo de un lado a otro, con 1, 2 y 3 glifos de haz, desde delante de la ventana.
func _haces() -> void:
	await _limpiar()
	var salen: Array = []
	var n: int = 0
	for c: Vector2i in [Vector2i(7, 13), Vector2i(7, 14), Vector2i(7, 15), Vector2i(7, 16), Vector2i(7, 17), Vector2i(6, 17)]:
		for receta in [["linea_x"], ["linea_x", "linea_x"], ["linea_x", "linea_x", "linea_x"]]:
			for par in [[Vector2i(9, 18), Vector2i(9, 12)], [Vector2i(9, 12), Vector2i(9, 18)], [BRASERO, BRASERO]]:
				n += 1
				lanzador.tinta.actual = lanzador.tinta.maxima
				var salio: bool = await _lanzar_sostenido("fuego", receta, par[0], c, 3.0, par[1])
				if await _esperar(0.8) and salio:
					salen.append("%s %d ᛁ de %s a %s" % [c, receta.size(), par[0], par[1]])
	_ok("haz: el haz sin Rebote no la enciende barriendo", salen.is_empty(), "%d barridos · %s" % [n, str(salen.slice(0, 12))])


## Lo que no usa Rebote pero es otra idea (muro, pulso): se apunta lo que salga, no es fallo.
func _muros() -> void:
	await _limpiar()
	var salen: Array = []
	var n: int = 0
	for c: Vector2i in [Vector2i(7, 13), Vector2i(7, 14), Vector2i(7, 15), Vector2i(7, 16), Vector2i(7, 17)]:
		for receta in [["muro"], ["muro", "muro"], ["muro", "flecha"], ["muro", "linea_x"], ["raido", "flecha"], ["raido", "linea_x"], ["raido"]]:
			for meta: Vector2i in [BRASERO, VENTANA]:
				n += 1
				if await _tiro("fuego", receta, c, _hacia(c, meta), 3.5):
					salen.append("%s %s hacia %s" % [c, "+".join(receta), meta])
	print("      SIN REBOTE (muro/pulso): %d tiros, encienden %d: %s" % [n, salen.size(), str(salen.slice(0, 30))])


## Las soluciones con Rebote: cada 6° en la mitad sur y norte que mira a la ventana, desde las casillas de delante.
func _rebotes() -> void:
	await _limpiar()
	for receta in [["flecha", "rebote"], ["linea_x", "rebote"]]:
		var salen: Dictionary = {}
		var n: int = 0
		var casillas: Array = [Vector2i(7, 13), Vector2i(7, 14), Vector2i(7, 15), Vector2i(7, 16), Vector2i(7, 17), Vector2i(6, 14)]
		for c: Vector2i in casillas:
			for g in range(-72, 73, 8):
				n += 1
				if await _tiro("fuego", receta, c, Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(-g)) * 8.0, 3.0):
					var lista: Array = salen.get(c, [])
					lista.append(g)
					salen[c] = lista
		print("      REBOTE %s: %d tiros; ángulos que encienden (0 = este, + = hacia el sur) por casilla: %s" % ["+".join(receta), n, str(salen)])
		if receta == ["flecha", "rebote"]:
			_ok("rebote: flecha + rebote la enciende", not salen.is_empty())


## Entre familias: que no quede fuego de los tiros anteriores que encienda la antorcha a destiempo.
func _limpiar() -> void:
	await avanzar_s(8.0)
	if bool(_br.get("is_lit")):
		_br.call("apagar_llama")
		await avanzar_s(0.6)


## La diagonal por la ventana (la que se coló en la primera medida), grado a grado y también desde los bordes de la casilla; y el abanico de la solución.
func _fino() -> void:
	var salen: Array = []
	var n: int = 0
	for c: Vector2i in [Vector2i(7, 15), Vector2i(7, 17), Vector2i(6, 17), Vector2i(5, 16), Vector2i(5, 18)]:
		for corr in [Vector2.ZERO, Vector2(0.4, -0.4), Vector2(-0.4, 0.4), Vector2(0.4, 0.4), Vector2(-0.4, -0.4)]:
			for giro in range(-6, 7, 3):
				colocar_jugador(c)
				jugador.position += Vector3(corr.x, 0.0, corr.y) * Terreno3D.casilla
				var a: Vector3 = Terreno3D.centro_de(BRASERO, 0.0) - jugador.position
				lanzador.tinta.actual = lanzador.tinta.maxima
				n += 1
				lanzar("fuego", ["flecha", "flecha", "flecha"], Vector3(a.x, 0.0, a.z).rotated(Vector3.UP, deg_to_rad(giro)))
				if await _esperar(1.6):
					salen.append("%s%s %+d" % [c, corr, giro])
	_ok("fino: la diagonal por la ventana no la enciende", salen.is_empty(), "%d tiros · %s" % [n, str(salen)])
	var si: Array = []
	for g in range(40, 67, 2):
		if await _tiro("fuego", ["flecha", "rebote"], Vector2i(7, 14), Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(-g)) * 8.0, 3.0):
			si.append(g)
	_ok("fino: flecha + rebote desde la losa, en un abanico de ángulos", si.size() >= 3, str(si))


## Lo ancho que es el blanco de flecha + rebote: ángulos de 2 en 2 desde la losa y sus vecinas. `-Extra "abanico sin_derrumbe"` lo mide sin el trozo de muro.
func _abanico() -> void:
	if OS.get_cmdline_user_args().has("sin_derrumbe"):
		Terreno3D.liberar_celda(Vector2i(9, 14))
		(maqueta.get_node("Puzles") as Puzle3D).nodo("cats11_derrumbe").free()
	for c: Vector2i in [Vector2i(7, 14), Vector2i(6, 14), Vector2i(7, 13), Vector2i(7, 15), Vector2i(6, 13)]:
		var si: Array = []
		for g in range(32, 69, 2):
			if await _tiro("fuego", ["flecha", "rebote"], c, Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(-g)) * 8.0, 3.0):
				si.append(g)
		print("      ABANICO %s: %s" % [c, str(si)])

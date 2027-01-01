extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · LA CASILLA VIVA (presentacion/vfx/glifo_suelo): la trampa de fuego y la de agua del glifo de Suelo, en el nivel PtPosicion.
## Fuego y agua plantan la casilla viva; los demás elementos, y todo con `GlifoSueloVfx.CASILLA_VIVA` apagado, el aro y la runa. Al pisarla un
## enemigo explota y se libera; si caduca, también; la hierba de la casilla se queda como estaba. Y el juego no carga nada de laboratorios/.
##   godot --fixed-fps 30 --resolution 640x360 --position -4000,-4000 --path . --script res://herramientas/prueba_casilla_viva.gd
## CON VENTANA (fuera de la pantalla): sin ella Godot no guarda las transformaciones de las MultiMesh y la parte de la hierba no se puede mirar
## (con --headless se salta con un aviso y el resto vale igual).

const ESCENA: String = "res://escenas/PruebaPtPosicion.tscn"
const CasillaViva = preload("res://presentacion/vfx/glifo_suelo/casilla_viva.gd")
const ESTE := Vector3(1, 0, 0)
const C_FUEGO := Vector2i(7, 25)
const C_AGUA := Vector2i(9, 25)


func _plantar(archivo: String, c: Vector2i) -> GlifoSuelo:
	var h: Hechizo = Hechizo.construir(load("res://nucleo/%s_rune.tres" % archivo), {"suelo": 1, "posicion": 1})
	if lanzador.lanzar_hechizo(h, Terreno3D.centro_de(c, Terreno3D.y_pies(c)), ESTE) != 1:
		return null
	return lanzador.suelos_vivos().back() as GlifoSuelo


## Todas las transformaciones de la hierba del nivel.
func _hierba() -> Array:
	var r: Array = []
	for h in root.find_children("*", "Node3D", true, false):
		if not h is Hierba3D:
			continue
		for n in (h as Node).find_children("*", "MultiMeshInstance3D", true, false):
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				r.append([mm, i, mm.get_instance_transform(i)])
	return r


func _cambiadas(antes: Array) -> int:
	var n: int = 0
	for e in antes:
		if not (e[0] as MultiMesh).get_instance_transform(int(e[1])).is_equal_approx(e[2]):
			n += 1
	return n


func _nodos_trampa() -> int:
	return root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is CasillaViva.Trampa).size()


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	await cargar(ESCENA)
	await avanzar(20)
	colocar_jugador(Vector2i(8, 26))
	await avanzar(5)
	_ok("0 el precalentado no deja nada puesto", _nodos_trampa() == 0)
	var antes: Array = _hierba()

	var f: GlifoSuelo = _plantar("fire", C_FUEGO)
	var a: GlifoSuelo = _plantar("water", C_AGUA)
	await avanzar_s(0.6)
	_ok("1 fuego planta la casilla viva", f != null and f._vfx is CasillaViva.Trampa and f._vfx.elemento == "fuego" and f._vfx.get_node_or_null("Llamas") != null)
	_ok("2 agua planta la casilla viva (lámina)", a != null and a._vfx is CasillaViva.Trampa and a._vfx.elemento == "agua" and a._vfx.get_node_or_null("Lamina") != null)
	var agachadas: int = _cambiadas(antes)
	if DisplayServer.get_name() == "headless":
		_aviso("3, 11 y 12: sin ventana no hay transformaciones de hierba que mirar")
	else:
		_ok("3 la hierba de las casillas se agacha (%d matas de %d)" % [agachadas, antes.size()], agachadas > 0)

	for archivo in ["wind", "lightning", "magma"]:
		var s: GlifoSuelo = _plantar(archivo, Vector2i(8, 23))
		_ok("4 %s planta el símbolo de siempre" % archivo, s != null and String(s._vfx.name).begins_with("Simbolo") and s._vfx.has_meta("mats"))
		if s != null:
			s.retirar("prueba")
		await avanzar_s(1.5)
	GlifoSueloVfx.CASILLA_VIVA = false
	for archivo in ["fire", "water"]:
		var s: GlifoSuelo = _plantar(archivo, Vector2i(8, 23))
		_ok("5 con el interruptor apagado, %s planta el símbolo" % archivo, s != null and String(s._vfx.name).begins_with("Simbolo") and s._vfx.has_meta("mats"))
		if s != null:
			s.retirar("prueba")
		await avanzar_s(1.5)
	GlifoSueloVfx.CASILLA_VIVA = true

	# pisar: un goblin entra en la de fuego
	var p: Vector3 = Terreno3D.centro_de(Vector2i(4, 25), Terreno3D.y_pies(Vector2i(4, 25)))
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], p)
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.quieto = true
	g.position = p
	g.casa = p
	g.health = 100000.0
	g.vida_max = 100000.0
	await avanzar(3)
	_ok("6 sigue puesta mientras nadie entra", f.activo and not f.disparada)
	g.position = Terreno3D.centro_de(C_FUEGO, Terreno3D.y_pies(C_FUEGO))
	await avanzar(2)
	_ok("7 entra un enemigo: explota y la casilla viva se dispara", f.disparada and is_instance_valid(f._vfx) and f._vfx.gastada)
	await avanzar_s(1.5)
	_ok("8 explotada: el dibujo y la trampa se liberan", not is_instance_valid(f) and _nodos_trampa() == 1)
	g.queue_free()
	modelo.queue_free()

	# caducar
	lanzador._avanzar_caducidades(GlifoSuelo.TRAMPA_VIDA_S + 0.5)
	_ok("9 caduca sin explotar", not a.activo and not a.disparada)
	await avanzar_s(1.6)
	_ok("10 caducada: se libera todo", not is_instance_valid(a) and _nodos_trampa() == 0)
	_ok("11 la hierba queda exactamente como estaba (%d cambiadas)" % _cambiadas(antes), _cambiadas(antes) == 0 and CasillaViva._agachadas.is_empty())

	# borrar con trampas vivas (cambio de nivel)
	_plantar("fire", C_FUEGO)
	_plantar("water", C_FUEGO + Vector2i(1, 0))
	await avanzar_s(0.5)
	for s in lanzador.suelos_vivos():
		(s as Node).queue_free()
	await avanzar(3)
	_ok("12 borradas de golpe con ellas vivas: sin restos y la hierba en su sitio", _nodos_trampa() == 0 and _cambiadas(antes) == 0 and CasillaViva._agachadas.is_empty())

	var malos: Array = []
	var rutas: Array = ["res://presentacion/vfx/glifo_suelo_vfx.gd"]
	for n in DirAccess.get_files_at(CasillaViva.DIR):
		if not n.ends_with(".uid"):
			rutas.append(CasillaViva.DIR + n)
	for r in rutas:
		if FileAccess.get_file_as_string(r).contains("res://laboratorios"):
			malos.append(r)
	_ok("13 la casilla viva no carga nada de laboratorios/ (%d archivos mirados %s)" % [rutas.size(), str(malos)], malos.is_empty() and rutas.size() >= 6)

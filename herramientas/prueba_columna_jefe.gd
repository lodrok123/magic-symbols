extends SceneTree
## 2/12/2026 (Pablo, MS-206 «B: columna»): EL PUZLE DE LA COLUMNA CONTRA EL JEFE ELEMENTAL (objetos/columna_jefe_3d.gd + ElementalJefe sección 10). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_columna_jefe.gd
##   1. La columna existe, bloquea su casilla y NO la rompen ni el fuego, ni el agua, ni un pulso, ni una explosión (solo el puñetazo del jefe).
##   2. Con ella escondida detrás, en línea con él, el puñetazo da en la columna y NO en ella; la columna cae HACIA él.
##   3. La caída le quita COLUMNA_DANO de su vida máxima y lo aturde T_ATURDIDO_COLUMNA s, con su texto.
##   4. Un solo uso, y la casilla queda libre (el escombro es solo visual).
##   5. Sin la columna en medio, el puñetazo da a la jugadora como siempre; con la jugadora MÁS CERCA que la columna también.
##   6. Si él se aparta antes de que llegue al suelo, no le hace nada. El elemental normal no hace nada con las columnas.

const DT: float = 1.0 / 60.0
const S: float = 2.3
const LADO: int = 24
const Y: int = 12

class MundoFalso extends Node3D:
	var _lado: int = 24
	var _helada: Dictionary = {}
	var _bloqueadas: Dictionary = {}
	var _mapa: PackedStringArray = []
	func _letra(c: Vector2i) -> String:
		return String(_mapa[c.y][c.x])
	func _al_impactar(_elemento: String, _punto: Vector3) -> void:
		pass
	func _personaje(ids: Array, pos: Vector3) -> Pj3D:
		var m := Pj3D.new()
		m.id = String(ids[0])
		m.position = pos
		add_child(m)
		return m

class JugadorFalso extends Jugador3D:
	pass

var _fallos: int = 0
var _m: MundoFalso = null
var _l: Lanzador3D = null
var _jug: JugadorFalso = null
var _runas: Dictionary = {}
var _nodos: Array = []


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	await process_frame
	_runas["fuego"] = load("res://nucleo/fire_rune.tres") as RuneData
	_runas["agua"] = load("res://nucleo/water_rune.tres") as RuneData
	await _principal()
	await _sin_columna()
	await _jugadora_delante()
	await _se_aparta()
	_normal()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _montar() -> void:
	for n in _nodos:
		if is_instance_valid(n):
			n.free()
	_nodos.clear()
	for n in [_l, _m, _jug]:
		if n != null and is_instance_valid(n):
			n.free()
	Terreno3D.alturas.clear()
	Terreno3D.conductores.clear()
	Terreno3D.plataformas_tierra.clear()
	var filas: PackedStringArray = []
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			f += "#" if (x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1) else "."
		filas.append(f)
	_m = MundoFalso.new()
	_m._mapa = filas
	root.add_child(_m)
	Lanzador3D.configurar(_m)
	for y in range(LADO):
		for x in range(LADO):
			if filas[y][x] == "#":
				_m._bloqueadas[Vector2i(x, y)] = true
	_jug = JugadorFalso.new()
	root.add_child(_jug)
	_l = Lanzador3D.new()
	_l.mundo = _m
	_l.jugador = _jug
	root.add_child(_l)
	_jug.lanz = _l
	_poner_jugadora(Vector2i(2, 2))


func _pos(c: Vector2i) -> Vector3:
	return Lanzador3D.centro_de(c, Terreno3D.y_pies(c))


func _poner_jugadora(c: Vector2i) -> void:
	_jug.position = _pos(c)
	_jug.vida = 100.0


func _jefe(c: Vector2i, jefe: bool = true) -> Combate3D:
	var g: Combate3D
	if jefe:
		g = Combate3D.invocar_elemental_jefe(_m, _jug, _l, _pos(c))
	else:
		g = Combate3D.invocar_elemental(_m, _jug, _l, _pos(c))
	g.set_physics_process(false)
	g.altura = 1.7 * (ElementalJefe.ESCALA_JEFE if jefe else 1.0)
	g.casa = g.position
	g.mirada = Vector3(1, 0, 0)
	g._cd_conjuro = 9999.0
	g._cd_raices = 9999.0
	_nodos.append(g)
	return g


func _columna(c: Vector2i) -> ColumnaJefe3D:
	var col := ColumnaJefe3D.new()
	col.preparar(c, 2, _m)
	_m.add_child(col)
	_nodos.append(col)
	return col


## Avanza hasta que `cond` se cumple (o se acaba el tiempo). Devuelve los fotogramas gastados (-1 = no se cumplió).
func _hasta(g: Combate3D, cond: Callable, maximo: int = 1500) -> int:
	for i in range(maximo):
		if not is_instance_valid(g):
			return -1
		g._physics_process(DT)
		if cond.call():
			return i
	return -1


## Persigue a la jugadora y, si tiene un golpe pendiente, lo suelta YA (el golpe real sale por un temporizador de tiempo real que aquí, avanzando a mano, no corre).
func _persigue(g: Combate3D) -> void:
	g.objetivo = _jug
	g.estado = "persigue"
	g.vista_perdida = 0.0
	if g._golpe_pendiente and g._ataque > 0.0:
		g._efecto_ataque(g._ataque_id, Callable(g, "_golpe_elemental"))


func _principal() -> void:
	_montar()
	var cc := Vector2i(9, Y)
	var col := _columna(cc)
	var g := _jefe(Vector2i(7, Y))
	var j: ElementalJefe = g._jefe_elem
	_poner_jugadora(Vector2i(10, Y))             # detrás de la columna (a 2,3 u de ella), en línea con él
	await process_frame
	# 1. la columna
	_ok("1 la columna está en el grupo columna_jefe, en pie y es una MuroAgrietado3D (columna)", col.is_in_group(ColumnaJefe3D.GRUPO) and not col.roto_ya and col.por_pulso and col is MuroAgrietado3D)
	_ok("1 no está en el grupo de los pulsos ni de las explosiones", not col.is_in_group(Pulso3D.GRUPO_PULSABLE) and not col.is_in_group("explosionable"))
	var bloqueada: bool = Terreno3D.bloqueada(cc)
	for el in ["fuego", "agua"]:
		col.on_spell_hit(_runas[el], Vector3(1, 0, 0), Hechizo.construir(_runas[el], {}))
	_ok("1 ni el fuego ni el agua le hacen nada (ni reacciona)", not col.roto_ya and not col.spell_reacts(_runas["fuego"]) and col.reaccion_a(_runas["fuego"]) == "")
	_ok("1 un pulso no la rompe", not col.on_pulso(null) and not col.roto_ya)
	col.recibir_explosion(col.global_position)
	_ok("1 una explosión no la rompe", not col.roto_ya)
	_ok("1 sigue bloqueando su casilla (si la prueba tiene solidez)", Terreno3D.bloqueada(cc) == bloqueada)
	_ok("1 el jefe la ve como columna que esconde a la jugadora (y su rango crece %.1f u)" % ElementalJefe.RANGO_EXTRA_COLUMNA, j.columna_que_la_esconde() == col and is_equal_approx(g._rango_ataque(), Combate3D.ELEM_RANGO * g._k_puno() + ElementalJefe.RANGO_EXTRA_COLUMNA))
	# 2. pega a la columna, no a ella
	_persigue(g)
	var vida_j: float = _jug.vida
	var vida_e: float = g.health
	var n: int = _hasta(g, func() -> bool:
		_persigue(g)
		return j.columnas_golpeadas > 0, 2400)
	_ok("2 el jefe pega y el puñetazo da en la columna", n >= 0 and j.columnas_golpeadas == 1 and col.roto_ya and col.golpeada_por == g, "tras %d fotogramas" % n)
	_ok("2 la jugadora escondida no recibe daño", is_equal_approx(_jug.vida, vida_j), "vida %.1f" % _jug.vida)
	var hacia_el: Vector3 = (g.global_position - col.global_position)
	hacia_el.y = 0.0
	_ok("2 la columna cae HACIA él (el eje de la caída apunta al jefe)", col.dir_caida.dot(hacia_el.normalized()) > 0.99, "%.3f" % col.dir_caida.dot(hacia_el.normalized()))
	_ok("2 y está cayendo", col.cayendo)
	_ok("2 a esa distancia el cuerpo queda bajo la caída (a %.2f u de la base)" % hacia_el.length(), col.aplasta_a(g.global_position, 0.7 * g.altura / Combate3D.ELEM_ALTO_REF))
	await create_timer(ColumnaJefe3D.T_CAER_JEFE + 0.5).timeout
	# 3. daño y aturdido
	_ok("3 al llegar al suelo le cae encima (aplastado)", col.aplasto and not col.cayendo and j.aplastado_veces == 1)
	var esperado: float = g.vida_max * ElementalJefe.COLUMNA_DANO
	_ok("3 le quita %.0f %% de su vida máxima (%.0f)" % [ElementalJefe.COLUMNA_DANO * 100.0, esperado], absf((vida_e - g.health) - esperado) < 1.0, "quitó %.1f" % (vida_e - g.health))
	_ok("3 queda aturdido ≈ %.1f s (por el aturdimiento del jefe)" % ElementalJefe.T_ATURDIDO_COLUMNA, g.stun_timer > ElementalJefe.T_ATURDIDO_COLUMNA - 0.3 and g._aturdido_v2, "%.2f s" % g.stun_timer)
	# aturdido no se mueve (varios fotogramas)
	var p0: Vector3 = g.position
	_persigue(g)
	for _i in range(30):
		g._physics_process(DT)
	_ok("3 aturdido no anda ni pega (parado 0,5 s)", g.position.distance_to(p0) < 0.01 and g.stun_timer > 0.0)
	# 4. un solo uso
	_ok("4 un solo uso: no se puede volver a golpear", not col.golpeada_por_jefe(g) and j.columnas_golpeadas == 1)
	_ok("4 y la casilla queda libre (el escombro es solo visual)", not Terreno3D.bloqueada(cc) and col.collision_layer == 0)
	_ok("4 sin columnas en pie ya no esconde ni amplía el rango", j.columna_que_la_esconde() == null and j.rango_extra() == 0.0)
	await create_timer(ColumnaJefe3D.ESPERA_DESHACER + MuroAgrietado3D.T_DESHACER + 0.3).timeout
	_ok("4 pasado un rato el escombro se ha deshecho (invisible)", not col._cuerpo.visible)


func _sin_columna() -> void:
	_montar()
	var g := _jefe(Vector2i(5, Y))
	var j: ElementalJefe = g._jefe_elem
	_poner_jugadora(Vector2i(7, Y))
	_persigue(g)
	var n: int = _hasta(g, func() -> bool:
		_persigue(g)
		return _jug.vida < 100.0, 2400)
	_ok("5 sin columna en medio el puñetazo da a la jugadora como siempre", n >= 0 and _jug.vida < 100.0 and j.columnas_golpeadas == 0, "vida %.1f tras %d fotogramas" % [_jug.vida, n])


func _jugadora_delante() -> void:
	_montar()
	var col := _columna(Vector2i(9, Y))
	var g := _jefe(Vector2i(4, Y))
	var j: ElementalJefe = g._jefe_elem
	_poner_jugadora(Vector2i(6, Y))              # entre él y la columna
	_persigue(g)
	var n: int = _hasta(g, func() -> bool:
		_persigue(g)
		return _jug.vida < 100.0, 2400)
	_ok("5 con la jugadora más cerca que la columna, se la lleva ella y la columna sigue en pie", n >= 0 and _jug.vida < 100.0 and not col.roto_ya and j.columnas_golpeadas == 0, "vida %.1f" % _jug.vida)


func _se_aparta() -> void:
	_montar()
	var col := _columna(Vector2i(9, Y))
	var g := _jefe(Vector2i(5, Y))
	var j: ElementalJefe = g._jefe_elem
	await process_frame
	col.golpeada_por_jefe(g)                    # la tumba hacia él
	g.position += Vector3(0.0, 0.0, 6.0)         # …y él se aparta (6 u al lado)
	await create_timer(ColumnaJefe3D.T_CAER_JEFE + 0.5).timeout
	_ok("6 si él ya no está bajo la caída, no le hace nada", not col.aplasto and j.aplastado_veces == 0 and g.stun_timer <= 0.0 and is_equal_approx(g.health, g.vida_max))


func _normal() -> void:
	_montar()
	var col := _columna(Vector2i(9, Y))
	var g := _jefe(Vector2i(5, Y), false)
	_poner_jugadora(Vector2i(11, Y))
	_ok("6 el elemental normal no tiene ElementalJefe: su rango no cambia y no golpea columnas", g._jefe_elem == null and is_equal_approx(g._rango_ataque(), Combate3D.ELEM_RANGO * g._k_puno()) and is_equal_approx(g._k_puno(), g._k_ref()))
	_persigue(g)
	g._golpe_elemental()
	_ok("6 su puñetazo no rompe la columna", not col.roto_ya)

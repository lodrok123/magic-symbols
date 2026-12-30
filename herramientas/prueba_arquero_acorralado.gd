extends "res://herramientas/escenario_base.gd"
## 30/12/2026 · DOS FALLOS DEL GOBLIN ARQUERO, sobre la ArenaCombate real:
##   1  con la huida y el escape APAGADOS, acorralado contra una pared con la jugadora pegada, llega a dar su golpe (antes la carga volvía a 0 cada fotograma y no pegaba jamás);
##   2  andando de espaldas suena `walk_back` (y no el andar hacia delante), con la IA de siempre y con la huida; de frente o acercándose, `walk`.
## Los interruptores los pone la propia prueba y los devuelve al acabar.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_arquero_acorralado.gd

const CASILLA := Vector2i(13, 6)
var _j: Jugador3D = null
var _muros: Array = []


func _arquero(c: Vector2i) -> Combate3D:
	var r: Dictionary = {"clase": "combate", "id": "goblin_archer_chibi", "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "A_%d_%d" % [c.x, c.y], "nombre": "arquero",
		"debil": "", "resiste": "", "fijo": false, "quieto": false, "premia_tinta": false, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	var g: Combate3D = Combate3D.recrear(r, maqueta as Node3D, _j, lanzador)
	g.health = 1.0e6
	g.vida_max = 1.0e6
	return g


func _poner(p: Vector3) -> void:
	_j.global_position = Vector3(p.x, _j.global_position.y, p.z)
	_j._empuje = Vector3.ZERO


## Un arquero en `c` y la jugadora en `rel` respecto a él, dejando antes que la cámara llegue.
func _montar(rel: Vector3, c: Vector2i = CASILLA) -> Combate3D:
	for m in _muros:
		Terreno3D.liberar_celda(m)
	_muros.clear()
	CoordinadorEncuentro.reiniciar()
	_j.vida = 1.0e6
	_j._t_inv = 0.0
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c)) + rel
	var t0: float = reloj.t
	while reloj.t - t0 < 1.5:
		_poner(p)
		await avanzar(1)
	var g: Combate3D = _arquero(c)
	_poner(p)
	return g


func _bloquear(c: Vector2i) -> void:
	if not Terreno3D.bloqueada(c):
		Terreno3D.bloquear_celda(c)
		_muros.append(c)


func _quitar(g: Combate3D) -> void:
	g.retirar()
	await avanzar_s(1.0)


## Avanza `s` segundos con ella en `donde` y cuenta, en los fotogramas en que el arquero se ha movido (tras `margen` s), qué clip suena andando de espaldas y de frente.
func _mirar_clips(g: Combate3D, donde: Callable, s: float, margen: float = 0.4) -> Dictionary:
	var r: Dictionary = {"atras": 0, "atras_bien": 0, "frente": 0, "frente_bien": 0, "clips": {}}
	var t0: float = reloj.t
	var antes: Vector3 = g.position
	var sentido: int = 0
	var t_sentido: float = 0.0
	while reloj.t - t0 < s:
		_poner(donde.call())
		await avanzar(1)
		var u: Vector3 = g.position - antes
		antes = g.position
		u.y = 0.0
		if u.length() < 0.005 or g.moviendo == 0:
			sentido = 0
			continue
		var d: float = u.normalized().dot(g.mirada)
		var ahora: int = -1 if d < -0.35 else (1 if d > 0.35 else 0)
		if ahora != sentido:
			sentido = ahora
			t_sentido = reloj.t
		# el cambio de clip espera LOCO_CAMBIO_MIN: solo cuenta lo que lleva un rato en el mismo sentido
		if ahora == 0 or reloj.t - t_sentido < 0.25 or reloj.t - t0 < margen:
			continue
		var clip: String = g.pj.animacion_actual
		r["clips"][clip] = int(r["clips"].get(clip, 0)) + 1
		if ahora < 0:
			r["atras"] += 1
			r["atras_bien"] += 1 if clip == "walk_back" and g.pj._arbol.estado_real() == "walk_back" else 0
		else:
			r["frente"] += 1
			r["frente_bien"] += 1 if clip == "walk" else 0
	return r


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	for id in ["escudo_a", "escudo_b", "coraza_arena", "limo_brasa_arena", "tumba_arena", "mouro_arena", "compana_arena"]:
		var m: Node = z.nodo(id) if z != null else null
		if m is Combate3D:
			(m as Combate3D).retirar()
		elif m != null:
			m.queue_free()
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and is_instance_valid(n):
			(n as Combate3D).retirar()
	_j = jugador as Jugador3D
	await avanzar(5)
	var antes: Array = [ArqueroTactica.RECOLOCA, ArqueroTactica.HUIDA, ArqueroTactica.ESCAPE, ArqueroTactica.ADELANTO, Combate3D.ARQUERO_SOLO_EN_PANTALLA]
	ArqueroTactica.RECOLOCA = false
	ArqueroTactica.HUIDA = false
	ArqueroTactica.ESCAPE = false
	ArqueroTactica.ADELANTO = false
	Combate3D.ARQUERO_SOLO_EN_PANTALLA = false

	# 1 · contra una pared (la casilla de detrás y sus dos diagonales) con ella pegada
	var g: Combate3D = await _montar(Vector3(-1.0, 0.0, 0.0))
	for dz in [-1, 0, 1]:
		_bloquear(CASILLA + Vector2i(1, dz))
	var vida0: float = _j.vida
	var t0: float = reloj.t
	var carga_max: float = 0.0
	while reloj.t - t0 < 5.0 and _j.vida == vida0:
		_j._t_inv = 0.0
		_poner(g.position + Vector3(-0.9, 0.0, 0.0))
		await avanzar(1)
		carga_max = maxf(carga_max, g._carga)
	_ok("1 huida apagada, acorralado: pega (%.0f de daño en %.2f s)" % [vida0 - _j.vida, reloj.t - t0], absf((vida0 - _j.vida) - Combate3D.DANO_GOLPE) < 0.01,
		"carga máxima %.3f de %.2f" % [carga_max, Combate3D.PREPARAR_GOLPE])
	await _quitar(g)

	# 2 · la IA de siempre retrocede de espaldas
	g = await _montar(Vector3(-2.0, 0.0, 0.0), Vector2i(9, 8))
	var r: Dictionary = await _mirar_clips(g, func() -> Vector3: return g.position + Vector3(-2.0, 0.0, 0.0), 3.0)
	_ok("2 retrocede con walk_back (%d de %d fotogramas)" % [r["atras_bien"], r["atras"]], r["atras"] > 20 and r["atras_bien"] == r["atras"], str(r["clips"]))
	var clip: String = g.pj.clip_de("walk_back")
	_ok("2 walk_back es el clip «%s», a velocidad %.2f" % [clip, g.pj._arbol.vel_global], clip != "" and clip != g.pj.clip_de("walk"))
	await _quitar(g)

	# 3 · acercándose, walk
	g = await _montar(Vector3(-6.0, 0.0, 0.0))
	r = await _mirar_clips(g, func() -> Vector3: return g.position + Vector3(-6.0, 0.0, 0.0), 3.0)
	_ok("3 acercándose anda con walk (%d de %d)" % [r["frente_bien"], r["frente"]], r["frente"] > 20 and r["frente_bien"] == r["frente"], str(r["clips"]))
	await _quitar(g)

	# 4 · huida: hacia atrás mirándola (walk_back); con pared detrás, de lado y mirando hacia donde va (walk)
	ArqueroTactica.HUIDA = true
	g = await _montar(Vector3(-2.0, 0.0, 0.3), Vector2i(9, 8))
	# un poco en diagonal: con ella justo en el eje, un destino puede caer en el límite exacto de HUIDA_DE_ESPALDAS (60°)
	r = await _mirar_clips(g, func() -> Vector3: return g.position + Vector3(-2.0, 0.0, 0.3), 3.0)
	_ok("4 huida hacia atrás: walk_back (%d de %d)" % [r["atras_bien"], r["atras"]], r["atras"] > 10 and r["atras_bien"] == r["atras"], str(r))
	await _quitar(g)
	g = await _montar(Vector3(-2.0, 0.0, 0.0))
	for dz in [-1, 0, 1]:
		_bloquear(CASILLA + Vector2i(1, dz))
	var p: Vector3 = _j.position
	r = await _mirar_clips(g, func() -> Vector3: return p, 2.0)
	_ok("4 huida de frente (de lado respecto a ella): walk (%d de %d)" % [r["frente_bien"], r["frente"]], r["frente"] >= 3 and r["frente_bien"] == r["frente"], str(r))
	await _quitar(g)

	for m in _muros:
		Terreno3D.liberar_celda(m)
	_muros.clear()
	ArqueroTactica.RECOLOCA = antes[0]
	ArqueroTactica.HUIDA = antes[1]
	ArqueroTactica.ESCAPE = antes[2]
	ArqueroTactica.ADELANTO = antes[3]
	Combate3D.ARQUERO_SOLO_EN_PANTALLA = antes[4]

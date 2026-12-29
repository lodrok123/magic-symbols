extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · EL ÁREA DEL GOLPE CON ARMA (espada y garrote, `Combate3D.CORTE_ARMA`): el aviso y el daño son un círculo adelantado que coincide con el barrido del arma y se
## da un paso al pegar; quien no lleva un arma de la tabla (arquero, asesino) sigue como siempre. En la ArenaCombate, con un goblin cada vez. Con -Extra "espada" o
## -Extra "garrote" solo se mira esa arma (y los que no cambian).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_area_corte.gd

## Quién se mide con cada arma, lo que se exige de ella y las fracciones del clip en que se mira dónde va su extremo.
const ARMAS: Dictionary = {
	"espada": {"id": "goblin_tapadero", "momento": 0.24, "rango": 1.0, "fracciones": [0.20, 0.21, 0.22, 0.23, 0.235, 0.24, 0.245, 0.25, 0.255, 0.26, 0.265]},
	"garrote": {"id": "goblin_warrior_chibi", "momento": 0.226, "rango": 0.9, "fracciones": [0.20, 0.21, 0.22, 0.226, 0.23, 0.24, 0.25, 0.26]},
}
const CASILLA: Vector2i = Vector2i(11, 10)
const DELANTE: Vector3 = Vector3(-1.0, 0.0, 0.0)

var _j: Jugador3D
var _g: Combate3D = null
var _arma: String = ""          ## la que se está midiendo (clave de ARMAS y de CORTE_ARMA)
var _id: String = ""
var _ficha: Dictionary = {}


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	for id in ["escudo_a", "escudo_b", "coraza_arena", "limo_brasa_arena"]:
		var n: Node = z.nodo(id) if z != null else null
		if n is Combate3D:
			(n as Combate3D).retirar()
	_j = jugador as Jugador3D
	var pedidas: PackedStringArray = OS.get_cmdline_user_args()
	for arma in ARMAS:
		if not pedidas.is_empty() and not pedidas.has(arma):
			continue
		_arma = arma
		_id = ARMAS[arma]["id"]
		_ficha = Combate3D.CORTE_ARMA[arma]
		await _caso_zona()
		await _caso_barrido()
		await _caso_real()
		await _caso_paso()
	await _caso_sin_arma()
	_quitar()


func _quitar() -> void:
	if _g != null and is_instance_valid(_g):
		_g._cancelar_ataque()
		_g._quitar_aviso()
		_g.retirar()
	_g = null


func _nuevo(id: String, en: Vector3 = Vector3.INF) -> void:
	_quitar()
	await avanzar(3)
	var p: Vector3 = Terreno3D.centro_de(CASILLA, Terreno3D.y_pies(CASILLA)) if en == Vector3.INF else en
	_j.global_position = Vector3(p.x, _j.global_position.y, p.z + 6.0)
	var r: Dictionary = {"clase": "combate", "id": id, "casa": p, "nombre_nodo": "Corte_" + id, "nombre": id, "debil": "", "resiste": "", "fijo": false, "quieto": false,
		"premia_tinta": false, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	_g = Combate3D.recrear(r, maqueta as Node3D, _j, lanzador)
	_g.set_physics_process(false)
	_g.health = 1.0e6
	_g.vida_max = 1.0e6
	_j.vida = 1.0e6
	await avanzar(3)
	_g.mirada = DELANTE
	_g.pj.mirar(DELANTE, 1.0)


func _poner(p: Vector3) -> void:
	_j.position = Vector3(p.x, _g.position.y, p.z)
	_j._t_inv = 0.0
	_j._empuje = Vector3.ZERO


func _derecha() -> Vector3:
	return _g.mirada.cross(Vector3.UP)


func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- a) lo que se ve es lo que pega -----------------------------------------------------------------------------------

func _caso_zona() -> void:
	await _nuevo(_id)
	_ok("a %s: momento %.3f y empieza a pegar a %.1f" % [_arma, ARMAS[_arma]["momento"], ARMAS[_arma]["rango"]], Equipo3D.arma_de_corte(_g.pj.id) == _arma
		and is_equal_approx(_g._momento_arma(), ARMAS[_arma]["momento"]) and is_equal_approx(_g._rango_ataque(), ARMAS[_arma]["rango"]))
	_g._avisar_ataque(_g._conectar, 30.0)
	var a: AvisoAtaque3D = _g._aviso
	var c: Vector3 = _g.position + DELANTE * (float(_ficha["paso"]) + float(_ficha["delante"])) + _derecha() * float(_ficha["lado"])
	_ok("a %s: el aviso es el círculo adelantado" % _arma, a != null and a.forma == "circulo" and is_equal_approx(a.radio, float(_ficha["radio"])) and _plano(a.centro, c) < 0.001,
		"%s r %.2f" % [str(a.centro - _g.position), a.radio] if a != null else "sin aviso")
	if a == null:
		return
	var malos: int = 0
	var dentro: int = 0
	for ix in range(-16, 9):
		for iz in range(-10, 11):
			var p: Vector3 = _g.position + Vector3(ix * 0.1, 0.0, iz * 0.1)
			if absf(_plano(p, a.centro) - a.radio) < 0.001:
				continue
			_poner(p)
			_j.vida = 1.0e6
			_g._conectar()
			var dana: bool = _j.vida < 1.0e6
			if dana:
				dentro += 1
			if dana != a.contiene(_j.position):
				malos += 1
	_ok("a %s: en la rejilla de 0,1 u daña justo donde marca el aviso" % _arma, malos == 0 and dentro > 100, "%d distintos · %d puntos dentro" % [malos, dentro])
	await avanzar_s(0.5)


# --- b) la zona es la de la hoja --------------------------------------------------------------------------------------

## El extremo de la hoja en el espacio del arma: el del eje más largo que queda lejos del puño (como herramientas/medir_corte_goblin.gd).
func _punta(arma: Node3D) -> Vector3:
	var caja := AABB()
	var primero: bool = true
	for m in arma.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var c: AABB = (arma.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		caja = c if primero else caja.merge(c)
		primero = false
	var eje: int = caja.get_longest_axis_index()
	var a: Vector3 = caja.get_center()
	var b: Vector3 = a
	a[eje] = caja.position[eje]
	b[eje] = caja.end[eje]
	return b if a.length() < b.length() else a


func _arma_en_mano() -> Node3D:
	return Equipo3D.espada_de(_g.pj) if _arma == "espada" else _g.pj.pieza_equipo(_arma)


func _caso_barrido() -> void:
	await _nuevo(_id)
	var arma: Node3D = _arma_en_mano()
	_ok("b %s: la lleva en la mano" % _arma, arma != null)
	if arma == null:
		return
	var punta: Vector3 = _punta(arma)
	_g.set_process(false)
	var ap: AnimationPlayer = _g.pj._ap
	_g.pj.arbol().active = false
	ap.active = true
	var clip: String = _g.pj.clip_de("attack")
	var dur: float = ap.get_animation(clip).length
	_g._avisar_ataque(_g._conectar, 30.0)
	var a: AvisoAtaque3D = _g._aviso
	var fuera: Array = []
	var lejos: float = -INF
	for f in ARMAS[_arma]["fracciones"]:
		ap.play(clip)
		ap.seek(dur * f, true)
		ap.pause()
		for _k in 2:
			await process_frame
		var q: Vector3 = arma.global_transform * punta + DELANTE * float(_ficha["paso"])
		lejos = maxf(lejos, (q - _g.position).dot(DELANTE))
		if not a.contiene(q):
			fuera.append("%.3f: %.2f del centro" % [f, _plano(q, a.centro)])
	_ok("b %s: todas las puntas del golpe (%.2f a %.3f, con el paso) caen dentro de la zona" % [_arma, ARMAS[_arma]["fracciones"][0], ARMAS[_arma]["fracciones"][-1]], fuera.is_empty(), str(fuera))
	var sobra: float = (a.centro - _g.position).dot(DELANTE) + a.radio - lejos
	_ok("b %s: por delante la zona no sobresale más de 0,25 + 0,12 de la punta" % _arma, sobra <= 0.37 + 0.005, "sobresale %.3f (punta a %.3f)" % [sobra, lejos])


# --- c, d) ataques de verdad ------------------------------------------------------------------------------------------

## Deja que la IA ataque con la jugadora a 0,9 delante; al empezar el clip la pasa a `donde` (delante, derecha) respecto a él.
## Devuelve [daño, ángulo de la punta al dañar (0 = al frente, negativo = a su derecha)].
func _atacar_de_verdad(donde: Variant = null) -> Array:
	await _nuevo(_id)
	var arma: Node3D = _arma_en_mano()
	var punta: Vector3 = _punta(arma)
	var junto: Vector3 = _g.position + DELANTE * 0.9
	_g.estado = "persigue"
	_g.objetivo = _j
	_poner(junto)
	_g.set_physics_process(true)
	var t: float = 0.0
	while not _g._golpe_pendiente and t < 6.0:
		_poner(junto)
		t += await avanzar_s(1.0 / 30.0)
	if not _g._golpe_pendiente:
		return [-1.0, 999.0]
	var vida0: float = _j.vida
	var t0: float = reloj.t
	while _g._golpe_pendiente and reloj.t - t0 < 3.0:
		var p: Vector3 = junto
		if donde != null:
			var d: Vector2 = donde
			p = _g.position + _g.mirada * d.x + _derecha() * d.y
		_poner(p)
		await avanzar(1)
	var q: Vector3 = arma.global_transform * punta - _g.global_position
	var ang: float = rad_to_deg(atan2(q.dot(-_derecha()), q.dot(_g.mirada)))
	return [vida0 - _j.vida, ang]


func _caso_real() -> void:
	var r: Array = await _atacar_de_verdad()
	_ok("c %s: delante a 0,9 u recibe el golpe" % _arma, float(r[0]) > 0.0, "daño %.0f" % float(r[0]))
	_ok("c %s: y en ese instante el arma está delante (entre −60° y +20°)" % _arma, float(r[1]) >= -60.0 and float(r[1]) <= 20.0, "%.1f°" % float(r[1]))
	for caso in [["a su espalda a 0,7 u", Vector2(-0.7, 0.0)], ["a su derecha a 1,1 u", Vector2(0.0, 1.1)], ["a su izquierda a 1,1 u", Vector2(0.0, -1.1)]]:
		r = await _atacar_de_verdad(caso[1])
		_ok("d %s, %s: sin daño" % [_arma, caso[0]], is_zero_approx(float(r[0])), "daño %.0f" % float(r[0]))


# --- e) el paso -------------------------------------------------------------------------------------------------------

## Un tajo lanzado a mano con la jugadora quieta en `rel` (delante, derecha); devuelve lo que ha avanzado.
func _tajo(rel: Vector2) -> Vector3:
	var p0: Vector3 = _g.position
	_poner(p0 + _g.mirada * rel.x + _derecha() * rel.y)
	_g.set_physics_process(true)
	_lanzar()
	var t0: float = reloj.t
	while _g._golpe_pendiente and reloj.t - t0 < 3.0:
		await avanzar(1)
	await avanzar(3)
	_g.set_physics_process(false)
	return _g.position - p0


## El ataque que de verdad usa ese goblin: el golpe seco (guerrero de garrote) o el corriente.
func _lanzar() -> void:
	if _g._usa_golpe_seco():
		_g._iniciar_golpe_seco()
	else:
		_g._iniciar_ataque(Combate3D.VEL_ANIM_GUERRERO, _g._momento_arma(), _g._conectar)


## Una casilla pisable con una pared entera justo delante (DELANTE = −X).
func _casilla_con_muro() -> Vector2i:
	for x in range(1, 30):
		for y in range(1, 30):
			var c := Vector2i(x, y)
			var n := c + Vector2i.LEFT
			if not Terreno3D.en_mapa(c) or not Terreno3D.en_mapa(n) or Terreno3D.bloqueada(c) or not Terreno3D.bloqueada(n) or Terreno3D.es_parcial(n):
				continue
			if Terreno3D.pisable(c, Terreno3D.altura_en(c), false, Terreno3D.altura_en(c), false):
				return c
	return Vector2i(-1, -1)


func _caso_paso() -> void:
	await _nuevo(_id)
	# Con sitio, pero sin pasar del margen con que se cancela el golpe (rango × MARGEN_CANCELAR).
	var lejos: float = minf(1.3, float(_ficha["rango"]) * Combate3D.MARGEN_CANCELAR - 0.06)
	var m: Vector3 = await _tajo(Vector2(lejos, 0.0))
	_ok("e %s: con sitio avanza el paso (≈0,4) hacia donde mira" % _arma, absf(m.dot(DELANTE) - 0.4) < 0.02, "%.3f" % m.dot(DELANTE))
	_ok("e %s: sin dejar el clip del ataque" % _arma, not (_g.pj.animacion_actual in ["walk", "walk02", "run", "idle"]), _g.pj.animacion_actual)
	for d in [0.9, 0.7]:
		await _nuevo(_id)
		m = await _tajo(Vector2(d, 0.0))
		var queda: float = d - m.dot(DELANTE)
		_ok("e %s: con la jugadora a %.1f u no se le echa encima (se para a 0,6)" % [_arma, d], queda >= 0.6 - 0.02 and m.dot(DELANTE) > 0.05, "queda a %.3f" % queda)
	var celda: Vector2i = _casilla_con_muro()
	_ok("e %s: hay un muro en la arena para probar" % _arma, celda.x >= 0, str(celda))
	if celda.x >= 0:
		var junto_muro: Vector3 = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda)) + DELANTE * (Terreno3D.casilla * 0.5 - 0.1)
		await _nuevo(_id, junto_muro)
		_g.position = junto_muro
		m = await _tajo(Vector2(0.0, 1.0))
		_ok("e %s: no atraviesa el muro" % _arma, Terreno3D.celda_de(_g.position) == celda and m.dot(DELANTE) <= 0.101, "%.3f" % m.dot(DELANTE))
	await _nuevo(_id)
	var p0: Vector3 = _g.position
	_poner(p0 + DELANTE * lejos)
	_lanzar()
	var resto: float = _g._ataque
	_g._cancelar_ataque()
	_g._ataque = resto - 1.5                      # como si el clip siguiera: el paso ya no existe
	_g._paso_corte()
	_ok("e %s: cancelar el ataque corta el paso" % _arma, _g.position.is_equal_approx(p0), str(_g.position - p0))


# --- f) quien no lleva un arma de la tabla, como siempre ------------------------------------------------------------------

func _caso_sin_arma() -> void:
	await _nuevo("goblin_asesino")
	_ok("f dagas: sin ficha, momento 0,19 y rango de siempre", _g._corte_arma().is_empty() and is_equal_approx(_g._momento_arma(), 0.19) and is_equal_approx(_g._rango_ataque(), Combate3D.RANGO_ATAQUE))
	_g._avisar_ataque(_g._conectar, 30.0)
	var a: AvisoAtaque3D = _g._aviso
	_ok("f dagas: `_conectar` es un círculo RANGO_ATAQUE + 0,5 alrededor de él", a != null and a.forma == "circulo" and is_equal_approx(a.radio, Combate3D.RANGO_ATAQUE + 0.5) and _plano(a.centro, _g.position) < 0.001)
	_poner(_g.position - DELANTE * 1.5)
	_j.vida = 1.0e6
	_g._conectar()
	_ok("f dagas: y da por la espalda a 1,5 u", _j.vida < 1.0e6)
	var m: Vector3 = await _tajo(Vector2(1.2, 0.0))
	_ok("f dagas: no da el paso", m.length() < 0.001, "%.3f" % m.length())
	await _nuevo("goblin_archer_chibi")
	_ok("f el arquero no cambia", _g._corte_arma().is_empty() and is_equal_approx(_g._rango_ataque(), Combate3D.RANGO_ATAQUE))

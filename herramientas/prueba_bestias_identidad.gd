extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · Fase 4 del pulido (docs/PLAN_PULIDO_ANIMACIONES_2026-12-26.md): el jabalí escarba, embiste con la testuz, frena y choca; el loberno cae con peso y jadea (`PoseBestia3D`).
## Cada caso se juega con el interruptor encendido y apagado: la postura cambia, y los tiempos, el recorrido y el daño no.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bestias_identidad.gd

const Fase = Verraco3D.Fase
var v: Verraco3D = null
var j: Jugador3D = null


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaSalaVerraco.tscn", true)
	if maqueta == null or lanzador == null:
		return
	j = jugador as Jugador3D
	v = (maqueta.get_node("Puzles") as Puzle3D).nodo("verraco") as Verraco3D
	_ok("el jabalí tiene la capa", v._postura != null)
	var con: Dictionary = {}
	var sin: Dictionary = {}
	for encendido in [true, false]:
		PoseBestia3D.ACTIVA = encendido
		var r: Dictionary = con if encendido else sin
		r["choca"] = await _carga(Vector2i(8, 2), Vector2i(2, 2), true)
		r["frena"] = await _carga(Vector2i(13, 2), Vector2i(9, 2), true)
		r["pilla"] = await _carga(Vector2i(13, 2), Vector2i(9, 2), false)
	PoseBestia3D.ACTIVA = true
	_jabali(con, sin)
	await _muere()
	v.set_physics_process(false)
	v._quitar_aviso()
	v.global_position.y -= 50.0
	var salto: Dictionary = await _salto()
	PoseBestia3D.ACTIVA = false
	var salto_sin: Dictionary = await _salto()
	PoseBestia3D.ACTIVA = true
	_loberno(salto, salto_sin)
	await _cortado()


## Una embestida entera, desde la pose hasta que vuelve a acechar y 0,85 s más. `aparta`: la jugadora se quita en cuanto arranca.
## Por fase: cuántos fotogramas dura y la postura de cada uno; y al final dónde quedó, la vida y los choques.
func _carga(de: Vector2i, a: Vector2i, aparta: bool) -> Dictionary:
	v.reiniciar()
	v.global_position = Terreno3D.centro_de(de, Terreno3D.y_pies(de))
	v._t = 99.0
	colocar_jugador(a)
	j.vida = 1.0e6
	j._t_inv = 0.0
	j._empuje = Vector3.ZERO
	var r: Dictionary = {"fases": {}, "choques": v.choques, "golpes": v.golpes_jugadora, "barda": 0.0}
	for i in 60:
		if v.fase == Fase.POSE:
			break
		await avanzar(1)
	var despues: int = 0
	for i in 240:
		if v.fase == Fase.EMBISTE and aparta:
			j.global_position.z += 3.0
			aparta = false
		(r["fases"].get_or_add(v.fase, []) as Array).append(v._postura.ult.duplicate())
		var testera: BoneAttachment3D = v._placas[2] as BoneAttachment3D
		if testera != null and PoseBestia3D.ACTIVA:
			r["barda"] = maxf(float(r["barda"]), testera.transform.origin.distance_to(v._postura.ult["cabeza"]))
		if v.fase == Fase.ACECHA:
			despues += 1
			if despues > 25:
				break
		await avanzar(1)
	r["x"] = v.global_position.x
	r["choques"] = v.choques - int(r["choques"])
	r["golpes"] = v.golpes_jugadora - int(r["golpes"])
	r["vida"] = 1.0e6 - j.vida
	r["peso"] = v._postura._peso
	return r


func _serie(r: Dictionary, fase: int, hueso: String, eje: int) -> Array:
	return ((r["fases"] as Dictionary).get(fase, []) as Array).map(func(u: Dictionary) -> float: return (u[hueso] as Vector3)[eje])


func _duran(r: Dictionary) -> Dictionary:
	var d: Dictionary = {}
	for f in r["fases"]:
		d[f] = (r["fases"][f] as Array).size()
	return d


func _jabali(con: Dictionary, sin: Dictionary) -> void:
	for caso in ["choca", "frena", "pilla"]:
		var a: Dictionary = con[caso]
		var b: Dictionary = sin[caso]
		_ok("jabalí, %s: cada fase dura lo mismo" % caso, _duran(a) == _duran(b), "%s / %s" % [_duran(a), _duran(b)])
		_ok("jabalí, %s: acaba en el mismo sitio, con los mismos choques y el mismo daño" % caso, absf(float(a["x"]) - float(b["x"])) < 0.01 and a["choques"] == b["choques"] and a["golpes"] == b["golpes"] and is_equal_approx(a["vida"], b["vida"]),
			"%s / %s" % [[a["x"], a["choques"], a["golpes"], a["vida"]], [b["x"], b["choques"], b["golpes"], b["vida"]]])
		_ok("jabalí, %s: después no queda postura" % caso, float(a["peso"]) == 0.0)
	var alto: float = v._postura._alto
	# Escarba
	var pies: Array = ["pie_i", "pie_d"]
	var sube: Array = pies.map(func(p: String) -> float: return float(_serie(con["choca"], Fase.POSE, p, 1).max()) - float(_serie(con["choca"], Fase.POSE, p, 1).min()))
	var raspa: int = 0 if float(sube[0]) > float(sube[1]) else 1
	_ok("escarba: levanta una pezuña y la otra no", float(sube[raspa]) > alto * 0.18 and float(sube[1 - raspa]) < alto * 0.03, str(sube))
	_ok("escarba: la de este lado de la cámara", v._lado_de_la_camara() == (raspa == 0))
	var z: Array = _serie(con["choca"], Fase.POSE, pies[raspa], 2)
	_ok("escarba: la lleva adelante y raspa hacia atrás", float(z.max()) - float(z.min()) > alto * 0.4, str(float(z.max()) - float(z.min())))
	var vueltas: int = 0
	var ys: Array = _serie(con["choca"], Fase.POSE, pies[raspa], 1)
	for i in range(1, ys.size() - 1):
		if float(ys[i]) > float(ys[i - 1]) and float(ys[i]) >= float(ys[i + 1]) and float(ys[i]) - float(ys.min()) > alto * 0.12:
			vueltas += 1
	_ok("escarba: dos pasadas dentro del aviso", vueltas == 2, str(vueltas))
	_ok("escarba: antes no levantaba la pezuña", float(_serie(sin["choca"], Fase.POSE, pies[raspa], 1).max()) - float(_serie(sin["choca"], Fase.POSE, pies[raspa], 1).min()) < alto * 0.05)
	_ok("escarba: la testuz baja antes de salir", float(_serie(con["choca"], Fase.POSE, "cabeza", 1).back()) < float(_serie(sin["choca"], Fase.POSE, "cabeza", 1).back()) - alto * 0.1)
	# Embiste
	var media := func(r: Dictionary) -> float: return float(_serie(r, Fase.EMBISTE, "cabeza", 1).reduce(func(s: float, y: float) -> float: return s + y)) / _serie(r, Fase.EMBISTE, "cabeza", 1).size()
	_ok("embiste: la testuz va más baja que con el galope solo", media.call(con["choca"]) < media.call(sin["choca"]) - alto * 0.1, "%.2f / %.2f" % [media.call(con["choca"]), media.call(sin["choca"])])
	# Choca
	var c: Array = _serie(con["choca"], Fase.ATURDIDO, "cabeza", 1)
	_ok("choca: hubo choque", int(con["choca"]["choques"]) == 1 and c.size() > 50, str(c.size()))
	_ok("choca: el golpe le levanta la cabeza y luego le cuelga", float(c.slice(0, 12).max()) > float(c[0]) + alto * 0.3 and float(c[36]) < float(c.slice(0, 12).max()) - alto * 0.5, "%.2f %.2f %.2f" % [c[0], c.slice(0, 12).max(), c[36]])
	_ok("choca: sigue vencido a 1,2 s, y antes estaba de pie", float(_serie(con["choca"], Fase.ATURDIDO, "pecho", 1)[36]) < float(_serie(sin["choca"], Fase.ATURDIDO, "pecho", 1)[36]) - alto * 0.12)
	_ok("choca: las pezuñas no se hunden ni flotan", pies.all(func(p: String) -> bool: return absf(float(_serie(con["choca"], Fase.ATURDIDO, p, 1)[36]) - float(_serie(sin["choca"], Fase.ATURDIDO, p, 1)[36])) < alto * 0.03))
	_ok("la testera de la barda va pegada a la cabeza", float(con["choca"]["barda"]) < alto * 0.12, "%.3f" % con["choca"]["barda"])
	# Frena
	var f: Array = _serie(con["frena"], Fase.ACECHA, "pecho", 1)
	_ok("frena: sin choque, se clava y se asienta", int(con["frena"]["choques"]) == 0 and float(f.slice(0, 8).min()) < float(f.back()) - alto * 0.08, "%.2f %.2f" % [f.slice(0, 8).min(), f.back()])
	# Cornada
	_ok("pilla: la alcanzó", int(con["pilla"]["golpes"]) == 1 and float(con["pilla"]["vida"]) > 0.0)
	_ok("pilla: da el tirón de cabeza", float(_serie(con["pilla"], Fase.EMBISTE, "cabeza", 1).max()) > float(_serie(con["frena"], Fase.EMBISTE, "cabeza", 1).max()) + alto * 0.1)


func _muere() -> void:
	await _carga(Vector2i(13, 2), Vector2i(9, 2), true)
	v._t = 99.0
	for i in 60:
		if v.fase == Fase.POSE:
			break
		await avanzar(1)
	await avanzar(5)
	_ok("muere a media pose: la postura estaba puesta", v._postura._peso == 1.0)
	v._morir()
	await avanzar(10)
	_ok("muere a media pose: cae con su clip, sin postura", v._postura._peso == 0.0 and v.clip_actual == "Death")


func _nuevo_loberno() -> Combate3D:
	CoordinadorEncuentro.reiniciar()
	var c := Vector2i(12, 5)
	return Combate3D.recrear({"clase": "combate", "id": "loberno", "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "P_loberno", "nombre": "loberno", "debil": "", "resiste": "",
		"fijo": false, "quieto": false, "premia_tinta": true, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}, maqueta as Node3D, j, lanzador)


func _hasta(g: Combate3D, f: int) -> void:
	for i in 150:
		if g._salto.fase == f:
			return
		await avanzar(1)


func _salto() -> Dictionary:
	var g: Combate3D = _nuevo_loberno()
	j.global_position = Vector3(g.position.x - 4.6, j.global_position.y, g.position.z)
	j.vida = 1.0e6
	j._t_inv = 0.0
	j._empuje = Vector3.ZERO
	await _hasta(g, LobernoSalto.Fase.DESCANSO)
	var r: Dictionary = {"serie": [], "vida": 1.0e6 - j.vida, "recorrido": g._salto.recorrido, "capa": g._salto._postura != null}
	while g._salto.fase == LobernoSalto.Fase.DESCANSO and (r["serie"] as Array).size() < 90:
		await avanzar(1)
		(r["serie"] as Array).append(g._salto._postura.ult.duplicate())
	await avanzar(8)
	r["peso"] = g._salto._postura._peso
	r["alto"] = g._salto._postura._alto
	g.retirar()
	await avanzar(3)
	return r


func _loberno(con: Dictionary, sin: Dictionary) -> void:
	_ok("loberno: tiene la capa", bool(con["capa"]))
	_ok("loberno: vendido el mismo tiempo, con el mismo salto y el mismo daño", (con["serie"] as Array).size() == (sin["serie"] as Array).size() and is_equal_approx(con["recorrido"], sin["recorrido"]) and is_equal_approx(con["vida"], sin["vida"]) and float(con["vida"]) > 0.0,
		"%s / %s" % [[(con["serie"] as Array).size(), con["recorrido"], con["vida"]], [(sin["serie"] as Array).size(), sin["recorrido"], sin["vida"]]])
	var alto: float = con["alto"]
	var y := func(r: Dictionary, h: String, i: int) -> float: return (r["serie"][i][h] as Vector3).y
	_ok("loberno: al caer se hunde sobre las manos", y.call(con, "pecho", 3) < y.call(sin, "pecho", 3) - alto * 0.15, "%.3f / %.3f" % [y.call(con, "pecho", 3), y.call(sin, "pecho", 3)])
	_ok("loberno: a 0,8 s sigue vencido, con la cabeza colgando", y.call(con, "cabeza", 24) < y.call(sin, "cabeza", 24) - alto * 0.3, "%.3f / %.3f" % [y.call(con, "cabeza", 24), y.call(sin, "cabeza", 24)])
	var jadeo: Array = range(14, 26).map(func(i: int) -> float: return y.call(con, "cabeza", i))
	_ok("loberno: jadea", float(jadeo.max()) - float(jadeo.min()) > alto * 0.04, "%.3f de %.3f" % [float(jadeo.max()) - float(jadeo.min()), alto * 0.04])
	_ok("loberno: los pies siguen en el suelo", absf(y.call(con, "pie_d", 24) - y.call(sin, "pie_d", 24)) < alto * 0.05 and absf(y.call(con, "pie_i", 24) - y.call(sin, "pie_i", 24)) < alto * 0.05)
	_ok("loberno: después no queda postura", float(con["peso"]) == 0.0)


func _cortado() -> void:
	var g: Combate3D = _nuevo_loberno()
	j.global_position = Vector3(g.position.x - 4.6, j.global_position.y, g.position.z)
	await _hasta(g, LobernoSalto.Fase.DESCANSO)
	await avanzar(8)
	_ok("loberno golpeado mientras jadea: la postura estaba puesta", g._salto._postura._peso == 1.0)
	g._cancelar_ataque()
	g.stun_timer = 1.0
	await avanzar(8)
	_ok("loberno golpeado mientras jadea: la postura se deshace", g._salto._postura._peso == 0.0)
	g.retirar()

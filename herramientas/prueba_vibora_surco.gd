extends "res://herramientas/escenario_base.gd"
## 25/12/2026 · EL SURCO DE LA VÍBORA (nivel PtViboraSurco, prueba mínima provisional).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_vibora_surco.gd

const ESCENA: String = "res://escenas/PruebaPtViboraSurco.tscn"
const Vibora = preload("res://escenas/pt_vibora_provisional.gd")
const EN_MEDIO := Vector2i(8, 8)          ## tierra, entre las dos islas
const ISLA := Vector2i(4, 7)              ## casilla de losa (isla de la izquierda: 4,7..5,8)

var guion: Node = null
var _pisadas_malas: int = 0
var _muestras: int = 0
var _max_atacando: int = 0
var _sobre_losa: int = 0                  ## terrones vistos sobre losa o muro
var _terrones_vistos: int = 0
var _posados: Dictionary = {}             ## "víbora:serie" -> dónde se posó
var _movidos: int = 0                     ## posados que han cambiado de sitio en planta
var _avanzando: int = 0                   ## veces que se ha comprobado uno posado con su víbora avanzando
var _antes: Dictionary = {}               ## víbora -> posición del fotograma anterior


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	await cargar(ESCENA)
	if lanzador == null:
		return
	await avanzar(5)
	guion = maqueta.get_node_or_null("ViboraSurco")
	_ok("1 el guion está montado, sin errores, con 1 víbora al sol", guion != null and guion.montado and guion.viboras.size() == 1
			and guion.viboras[0].estado == Vibora.Estado.AL_SOL)
	if guion == null or not guion.montado:
		return
	_ok("1 la casilla de la isla es losa y la de en medio es tierra (lo dice la letra del terreno)",
			not guion.casilla_excavable(ISLA) and not guion.casilla_excavable(ISLA + Vector2i(1, 1)) and guion.casilla_excavable(EN_MEDIO),
			"losa=%s tierra=%s" % [Terreno3D.letra_de(ISLA), Terreno3D.letra_de(EN_MEDIO)])
	for c in guion.PIEDRAS:
		var d: float = Vector2(c - celda_jugador()).length()
		_ok("1 la piedra %s está a más de %d casillas de la entrada" % [c, int(Vibora.DIST_DESPIERTA)], d > Vibora.DIST_DESPIERTA and guion.casilla_excavable(c), "%.1f" % d)
	await _entierra_y_asoma()
	await _mordida_quieta()
	await _modelo()
	await _mordida_apartada()
	await _mordida_invulnerable()
	await _mordida_guardia()
	await _isla()
	await _apunta()
	await _segundo()
	await _velocidad()
	_no_se_atasca()
	await _tres()
	await _reiniciar_y_morir()
	_ok("9 el surco no ha pisado losa ni muro en ningún fotograma", _pisadas_malas == 0 and _muestras > 300, "%d malas de %d" % [_pisadas_malas, _muestras])
	_ok("9 ningún terrón queda sobre losa ni muro", _sobre_losa == 0 and _terrones_vistos > 5000, "%d de %d" % [_sobre_losa, _terrones_vistos])
	_ok("9 un terrón ya posado no se mueve en planta mientras la víbora avanza", _movidos == 0 and _avanzando > 5000, "%d movidos de %d" % [_movidos, _avanzando])
	_ok("9 nunca ha habido dos asomando o mordiendo a la vez", _max_atacando == 1, "máximo %d" % _max_atacando)


## Un fotograma, mirando dónde está cada surco y cuántas atacan.
func _mirar() -> void:
	await process_frame
	var atacando: int = 0
	for v in guion.viboras:
		if v.atacando():
			atacando += 1
		if v.bajo_tierra():
			_muestras += 1
			var c: Vector2i = Terreno3D.celda_de(v.position)
			var l: String = Terreno3D.letra_de(c)
			if not "gS".contains(l) or Terreno3D.bloqueada(c):
				_pisadas_malas += 1
	_max_atacando = maxi(_max_atacando, atacando)
	for v in guion.viboras:
		var avanza: bool = v.bajo_tierra() and _antes.has(v) and (v.position as Vector3).distance_to(_antes[v]) > 0.01
		_antes[v] = v.position
		for t in v._tierra.terrones():
			var p: Vector3 = t["p"]
			_terrones_vistos += 1
			if not guion.excavable_en(p, float(t["tam"]) * 0.6):
				_sobre_losa += 1
			if not bool(t["posado"]):
				continue
			var clave: String = "%d:%d" % [v.get_instance_id(), int(t["serie"])]
			if not _posados.has(clave):
				_posados[clave] = p
				continue
			if avanza:
				_avanzando += 1
			var q: Vector3 = _posados[clave]
			if Vector2(p.x - q.x, p.z - q.z).length() > 0.001:
				_movidos += 1


func _esperar_estado(v: Node3D, estado: int, max_s: float) -> bool:
	var ini: float = reloj.t
	while reloj.t - ini < max_s:
		if v.estado == estado:
			return true
		await _mirar()
	return v.estado == estado


func _preparar(c: Vector2i) -> void:
	guion.reiniciar()
	colocar_jugador(c)
	jugador.set("vida", 100.0)
	jugador.lavar_veneno()
	jugador.set("_t_inv", 0.0)


func _entierra_y_asoma() -> void:
	_preparar(Vector2i(8, 11))
	await avanzar(10)
	var v: Node3D = guion.viboras[0]
	_ok("2 en la entrada sigue al sol", v.estado == Vibora.Estado.AL_SOL)
	colocar_jugador(Vector2i(8, 10))      # a 5 casillas justas de su piedra
	await _mirar()
	await _mirar()
	_ok("2 a 5 casillas se entierra", v.estado == Vibora.Estado.SE_ENTIERRA, Vibora.NOMBRE_ESTADO[v.estado])
	var salio: bool = await _esperar_estado(v, Vibora.Estado.SURCO, 2.0)
	_ok("2 sale el surco", salio)
	# 26/12: la velocidad ya no es fija (ver el caso 11): aquí, que mientras está lejos va a la de lejos.
	var p0: Vector3 = v.position
	var t0: float = reloj.t
	for _i in range(8):
		await _mirar()
	var vel: float = Vector2(v.position.x - p0.x, v.position.z - p0.z).length() / (reloj.t - t0)
	_ok("2 lejos avanza a %.1f u/s" % Vibora.VEL_SURCO_LEJOS, absf(vel - Vibora.VEL_SURCO_LEJOS) < 0.15, "%.2f" % vel)
	var asoma: bool = await _esperar_estado(v, Vibora.Estado.ASOMA, 10.0)
	var d: float = Vector2(v.position.x - jugador.position.x, v.position.z - jugador.position.z).length() / Terreno3D.casilla
	_ok("2 llega y asoma a 1,4 casillas o menos", asoma and d <= Vibora.ALCANCE_ASOMA + 0.01, "%.2f casillas" % d)


func _asomar(c: Vector2i) -> Node3D:
	_preparar(c)
	var v: Node3D = guion.viboras[0]
	var si: bool = await _esperar_estado(v, Vibora.Estado.ASOMA, 15.0)
	_ok("3 asoma contra la jugadora en %s" % c, si)
	return v


func _mordida_quieta() -> void:
	var v: Node3D = await _asomar(EN_MEDIO)
	var ini: float = reloj.t
	var antes: float = jugador.vida
	await _esperar_estado(v, Vibora.Estado.TENDIDA, 2.0)
	var tarda: float = reloj.t - ini
	_ok("3 el golpe llega a los %.2f s del aviso" % (Vibora.T_AVISO + Vibora.T_MORDIDA), absf(tarda - Vibora.T_AVISO - Vibora.T_MORDIDA) < 0.1, "%.2f s" % tarda)
	_ok("3 quieta en la franja: 12 de daño", absf((antes - jugador.vida) - 12.0) < 0.01, "%.2f" % (antes - jugador.vida))
	_ok("3 y envenenada", float(jugador.get("_veneno_t")) > 2.5 and absf(float(jugador.get("_veneno_dps")) - 3.0) < 0.01,
			"%.1f s a %.1f/s" % [float(jugador.get("_veneno_t")), float(jugador.get("_veneno_dps"))])
	var t0: float = reloj.t
	await _esperar_estado(v, Vibora.Estado.SE_ENTIERRA, 3.0)
	_ok("3 tendida %.1f s" % Vibora.T_TENDIDA, absf(reloj.t - t0 - Vibora.T_TENDIDA) < 0.1, "%.2f s" % (reloj.t - t0))
	await _esperar_estado(v, Vibora.Estado.APARTA, 1.0)
	var d0: float = Vector2(v.position.x - jugador.position.x, v.position.z - jugador.position.z).length()
	t0 = reloj.t
	await _esperar_estado(v, Vibora.Estado.SURCO, 3.0)
	var d1: float = Vector2(v.position.x - jugador.position.x, v.position.z - jugador.position.z).length()
	_ok("3 se aparta bajo tierra %.1f s antes de volver" % Vibora.T_APARTA, absf(reloj.t - t0 - Vibora.T_APARTA) < 0.1 and d1 > d0 + 1.0,
			"%.2f s, de %.1f a %.1f u" % [reloj.t - t0, d0, d1])


## El modelo sobre el ciclo: la boca, el alcance que se ve y que las dianas caigan sobre el cuerpo.
func _modelo() -> void:
	var v: Node3D = await _asomar(EN_MEDIO)
	await _esperar_estado(v, Vibora.Estado.MUERDE, 2.0)
	_ok("m boca abierta al morder", v._modelo.apertura() > 25.0, "%.0f grados" % v._modelo.apertura())
	await _esperar_estado(v, Vibora.Estado.TENDIDA, 1.0)
	for _i in range(3):
		await _mirar()
	_ok("m boca cerrada tendida", v._modelo.apertura() < 1.0, "%.1f grados" % v._modelo.apertura())
	var antes: float = Vibora.LARGO_FRANJA * Terreno3D.casilla + 0.47          # la cabeza provisional llegaba 0,47 u por delante de la franja
	var morro: float = (v.position + v._modelo.morro() - v._origen).dot(v.rumbo)
	_ok("m el morro tendido llega donde antes (±0,1 u)", absf(morro - antes) <= 0.1, "%.2f de %.2f" % [morro, antes])
	_dianas_sobre_el_cuerpo(v, "tendida")
	guion.reiniciar()
	await avanzar(2)
	v = guion.viboras[0]
	_dianas_sobre_el_cuerpo(v, "al sol")


func _dianas_sobre_el_cuerpo(v: Node3D, cuando: String) -> void:
	var peor: float = 0.0
	var n: int = 0
	for k in range(1, v.partes.size()):
		var d: Node3D = v.partes[k]
		if not d.activa:
			continue
		n += 1
		var p := Vector2(d.position.x - v.position.x, d.position.z - v.position.z)
		var cerca: float = INF
		if k == 1:          # la de la cabeza sigue al hueso Cabeza (de la nuca al morro)
			var a: Vector3 = v._modelo.nuca
			var b: Vector3 = v._modelo.morro()
			cerca = p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(a.x, a.z), Vector2(b.x, b.z)))
		else:
			for o in v._modelo.origenes:
				cerca = minf(cerca, p.distance_to(Vector2(o.x, o.z)))
		peor = maxf(peor, cerca)
	_ok("m las dianas caen sobre el cuerpo que se ve (%s)" % cuando, n >= 4 and peor < 0.3, "%d dianas, la peor a %.2f u" % [n, peor])


func _mordida_apartada() -> void:
	var v: Node3D = await _asomar(EN_MEDIO)
	# 26/12: antes bastaba apartarse nada más asomar; ahora el aviso la sigue, así que hay que quitarse cuando ya se ha fijado.
	var ini: float = reloj.t
	while not v.fijado and reloj.t - ini < 2.0:
		await _mirar()
	var mordiscos: int = v.mordiscos
	var lado := Vector3(-v.rumbo.z, 0.0, v.rumbo.x)
	var p: Vector3 = jugador.position + lado * (Vibora.MEDIO_ANCHO_FRANJA + 0.6)
	var pj: Node3D = jugador.get("pj") as Node3D
	pj.position = p
	jugador.position = p
	var antes: float = jugador.vida
	while v.mordiscos == mordiscos and reloj.t - ini < 3.0:
		await _mirar()
	_ok("4 apartada con el aviso fijado: 0 de daño y sin veneno", v.mordiscos == mordiscos + 1 and jugador.vida == antes and float(jugador.get("_veneno_t")) <= 0.0, "%.2f" % (antes - jugador.vida))


func _mordida_invulnerable() -> void:
	var v: Node3D = await _asomar(EN_MEDIO)
	jugador.set("_t_inv", 2.0)          # lo que da la voltereta mientras dura
	var antes: float = jugador.vida
	await _esperar_estado(v, Vibora.Estado.TENDIDA, 2.0)
	_ok("5 invulnerable (voltereta), en la franja: ni daño ni veneno", jugador.vida == antes and float(jugador.get("_veneno_t")) <= 0.0)


func _mordida_guardia() -> void:
	var v: Node3D = await _asomar(EN_MEDIO)
	var antes: float = jugador.vida
	_tecla(KEY_C, true)
	await _esperar_estado(v, Vibora.Estado.TENDIDA, 2.0)
	_tecla(KEY_C, false)
	var g: Guardia = jugador.guardia
	_ok("5 con la guardia (C): ni daño ni veneno", jugador.vida == antes and float(jugador.get("_veneno_t")) <= 0.0 and g.paradas + g.perfectas + g.rotas > 0,
			"paradas %d, perfectas %d, rotas %d, daño %.1f" % [g.paradas, g.perfectas, g.rotas, antes - jugador.vida])
	await avanzar(30)


func _isla() -> void:
	_preparar(ISLA)
	var v: Node3D = guion.viboras[0]
	var asomo: int = 0
	var dentro_losa: int = 0
	for punto in [Vector2(4.5, 7.5), Vector2(5.0, 8.0)]:          # centro de una casilla y centro de la isla (lo más lejos de la tierra)
		_preparar(ISLA)
		var p: Vector3 = Vector3(punto.x * Terreno3D.casilla, jugador.position.y, punto.y * Terreno3D.casilla)
		(jugador.get("pj") as Node3D).position = p
		jugador.position = p
		if await _esperar_estado(v, Vibora.Estado.ASOMA, 14.0):
			asomo += 1
			if not guion.casilla_excavable(Terreno3D.celda_de(v.position)):
				dentro_losa += 1
		for _i in range(120):
			jugador.set("vida", 100.0)
			await _mirar()
	_ok("6 con ella en la losa, llega igual y asoma desde la tierra", asomo == 2 and dentro_losa == 0, "asoma %d de 2" % asomo)
	_preparar(ISLA + Vector2i(1, 0))


# ---------------------------------------------------------------------------------------------------------------------
#  9 · apunta por delante · 10 · segundo mordisco · 11 · velocidad del surco
# ---------------------------------------------------------------------------------------------------------------------

var _ejes: Array = []                       ## hacia dónde llevan W y D con esta cámara


func _andar_hacia(dir: Vector3, correr: bool) -> void:
	var d := Vector2(dir.x, dir.z).normalized()
	var w: Vector2 = _ejes[0]
	var de: Vector2 = _ejes[1]
	_tecla(KEY_W, d.dot(w) > 0.38)
	_tecla(KEY_S, d.dot(w) < -0.38)
	_tecla(KEY_D, d.dot(de) > 0.38)
	_tecla(KEY_A, d.dot(de) < -0.38)
	if correr:
		Input.action_press("correr")
	else:
		Input.action_release("correr")


func _soltar() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	Input.action_release("correr")


## Un mordisco entero con la jugadora haciendo `modo` desde que asoma. Devuelve lo medido del aviso.
func _un_aviso(modo: String) -> Dictionary:
	await _asomar_sin_ok(EN_MEDIO)
	var v: Node3D = guion.viboras[0]
	var lado := Vector3(-v.rumbo.z, 0.0, v.rumbo.x).normalized()
	var mordiscos: int = v.mordiscos
	var aciertos: int = v.aciertos
	var giro_max: float = 0.0
	var giro_fijado: float = 0.0
	var desajuste: float = 0.0
	var queda_al_fijar: float = -1.0
	var antes: Vector3 = v.rumbo
	var ini: float = reloj.t
	while v.mordiscos == mordiscos and reloj.t - ini < 3.0:
		match modo:
			"andando":
				_andar_hacia(lado, false)
			"corriendo":
				_andar_hacia(lado, true)
			"cambiando":
				_andar_hacia(-lado if v.fijado else lado, true)
		var fijado_antes: bool = v.fijado
		var t0: float = reloj.t
		await _mirar()
		var g: float = rad_to_deg(antes.angle_to(v.rumbo))
		antes = v.rumbo
		giro_max = maxf(giro_max, g / maxf(reloj.t - t0, 0.001))
		if fijado_antes:
			giro_fijado = maxf(giro_fijado, g)
		if v.fijado and queda_al_fijar < 0.0 and v._aviso != null and is_instance_valid(v._aviso):
			queda_al_fijar = v._aviso.queda()
		if v._aviso != null and is_instance_valid(v._aviso):
			desajuste = maxf(desajuste, v._aviso.dir.distance_to(v.rumbo) + v._aviso.centro.distance_to(v._origen))
	_soltar()
	return {"dio": v.aciertos > aciertos, "giro_max": giro_max, "giro_fijado": giro_fijado, "desajuste": desajuste, "queda": queda_al_fijar}


func _asomar_sin_ok(c: Vector2i) -> void:
	_preparar(c)
	await _esperar_estado(guion.viboras[0], Vibora.Estado.ASOMA, 15.0)


func _apunta() -> void:
	_preparar(EN_MEDIO)
	await avanzar(3)
	_ejes = [await _empuje(KEY_W), await _empuje(KEY_D)]
	var res: Dictionary = {}
	for modo in ["quieta", "andando", "corriendo", "cambiando"]:
		res[modo] = await _un_aviso(modo)
		print("      9 %s: %s" % [modo, str(res[modo])])
	_ok("9 quieta, le da", res["quieta"]["dio"])
	_ok("9 andando recto de lado, le da igual (apunta por delante)", res["andando"]["dio"])
	_ok("9 corriendo recto de lado, le da", res["corriendo"]["dio"])
	_ok("9 corriendo y cambiando de sentido al fijarse, falla", not res["cambiando"]["dio"])
	var giro: float = 0.0
	var fijo: float = 0.0
	var des: float = 0.0
	var queda_bien: bool = true
	for m in res:
		giro = maxf(giro, res[m]["giro_max"])
		fijo = maxf(fijo, res[m]["giro_fijado"])
		des = maxf(des, res[m]["desajuste"])
		queda_bien = queda_bien and absf(float(res[m]["queda"]) - Vibora.T_FIJA) < 0.05
	_ok("9 no gira a más de %d °/s" % int(Vibora.GIRO_MAX), giro <= Vibora.GIRO_MAX + 1.0, "%.0f" % giro)
	_ok("9 se fija cuando faltan %.2f s y ya no se mueve" % Vibora.T_FIJA, queda_bien and fijo < 0.01, "%.2f° después de fijarse" % fijo)
	_ok("9 el aviso dibujado y la franja que golpea son la misma en todos los fotogramas", des < 0.001, "%.4f" % des)
	# Un tirón de un solo fotograma no manda el aviso lejos.
	await _asomar_sin_ok(EN_MEDIO)
	var v: Node3D = guion.viboras[0]
	var rumbo0: Vector3 = v.rumbo
	var lado := Vector3(-rumbo0.z, 0.0, rumbo0.x)
	var p: Vector3 = jugador.position + lado * 0.5
	(jugador.get("pj") as Node3D).position = p
	jugador.position = p
	await _mirar()
	_ok("9 un tirón de un fotograma apenas cuenta como velocidad", v._vel_j.length() < 1.0 and v._vel_j.length() > 0.0, "%.2f u/s" % v._vel_j.length())


func _mordiscos_del_registro() -> Array:
	return eventos("vibora_surco").map(func(e: Dictionary) -> Dictionary: return e.get("datos", e)).filter(func(d: Dictionary) -> bool: return String(d.get("que", "")) == "muerde")


func _segundo() -> void:
	# No quita vida (invulnerable) y ella sigue cerca: hay segundo, y solo uno.
	await _asomar_sin_ok(EN_MEDIO)
	var v: Node3D = guion.viboras[0]
	jugador.set("_t_inv", 1.0)
	var n: int = v.mordiscos
	var estados: Array = []
	var ini: float = reloj.t
	var t_recoge: float = 0.0
	var t_aviso2: float = 0.0
	var queda_fija: float = -1.0
	while v.estado != Vibora.Estado.TENDIDA and reloj.t - ini < 4.0:
		var t0: float = reloj.t
		await _mirar()
		if estados.is_empty() or estados[-1] != v.estado:
			estados.append(v.estado)
		if v.estado == Vibora.Estado.RECOGE:
			t_recoge += reloj.t - t0
		if v.estado == Vibora.Estado.ASOMA and v.mordisco_n == 2:
			t_aviso2 += reloj.t - t0
			if v.fijado and queda_fija < 0.0 and v._aviso != null:
				queda_fija = v._aviso.queda()
			_ok_turno(v)
	var log: Array = _mordiscos_del_registro()
	_ok("10 si no quita vida, recoge y muerde otra vez", v.mordiscos == n + 2 and estados.has(Vibora.Estado.RECOGE) and jugador.vida < 100.0,
			"%s, vida %.1f" % [str(estados.map(func(e: int) -> String: return Vibora.NOMBRE_ESTADO[e])), jugador.vida])
	_ok("10 recoge en %.2f s, avisa %.2f s y se fija a %.2f" % [Vibora.T_RECOGE, Vibora.T_AVISO2, Vibora.T_FIJA2],
			absf(t_recoge - Vibora.T_RECOGE) < 0.05 and absf(t_aviso2 - Vibora.T_AVISO2) < 0.05 and absf(queda_fija - Vibora.T_FIJA2) < 0.05,
			"%.2f · %.2f · %.2f" % [t_recoge, t_aviso2, queda_fija])
	_ok("10 el registro «muerde» numera el primero y el segundo", log.size() >= 2 and int(log[-2]["numero"]) == 1 and int(log[-1]["numero"]) == 2, str(log.slice(-2)))
	_ok("10 tras el segundo, tendida aunque falle", v.estado == Vibora.Estado.TENDIDA)
	# Invulnerable los dos: tampoco hay tercero.
	await _asomar_sin_ok(EN_MEDIO)
	v = guion.viboras[0]
	jugador.set("_t_inv", 5.0)
	n = v.mordiscos
	await _esperar_estado(v, Vibora.Estado.TENDIDA, 4.0)
	for _i in range(20):
		await _mirar()
	_ok("10 como mucho uno más por salida", v.mordiscos == n + 2 and v.estado == Vibora.Estado.TENDIDA, "%d" % (v.mordiscos - n))
	# Lejos del agujero: sin segundo.
	await _asomar_sin_ok(EN_MEDIO)
	v = guion.viboras[0]
	jugador.set("_t_inv", 5.0)
	n = v.mordiscos
	ini = reloj.t
	while not v.fijado and reloj.t - ini < 2.0:
		await _mirar()
	var lejos: Vector3 = v._origen - v.rumbo * (Vibora.DIST_SEGUNDO + 0.4) * Terreno3D.casilla
	(jugador.get("pj") as Node3D).position = lejos
	jugador.position = lejos
	await _esperar_estado(v, Vibora.Estado.TENDIDA, 2.0)
	for _i in range(10):
		await _mirar()
	_ok("10 a más de %.1f casillas del agujero no hay segundo" % Vibora.DIST_SEGUNDO, v.mordiscos == n + 1 and v.estado == Vibora.Estado.TENDIDA)


var _turno_mal: int = 0

func _ok_turno(v: Node3D) -> void:
	if guion.turno != v:
		_turno_mal += 1


func _velocidad() -> void:
	_preparar(EN_MEDIO)
	guion.set_process(false)
	var v: Node3D = guion.viboras[0]
	var s: float = Terreno3D.casilla
	var medidas: Array = []
	for d in [6.0, 3.0, 1.8]:
		v.position = Vector3(2.5 * s, v.casa.y, 11.5 * s)
		v.estado = Vibora.Estado.SURCO
		v.meta = v.position + Vector3(3.0, 0.0, 0.0)
		var p: Vector3 = v.position + Vector3(0.0, 0.0, -float(d) * s)
		(jugador.get("pj") as Node3D).position = p
		jugador.position = p
		var p0: Vector3 = v.position
		v.paso(0.1, jugador as Jugador3D)
		medidas.append(v.position.distance_to(p0) / 0.1)
	guion.set_process(true)
	_ok("11 surco: %.1f u/s a más de 4 casillas, %.1f a 2 o menos y en medio entre los dos" % [Vibora.VEL_SURCO_LEJOS, Vibora.VEL_SURCO_CERCA],
			absf(medidas[0] - 3.4) < 0.05 and absf(medidas[2] - 2.1) < 0.05 and medidas[1] > 2.3 and medidas[1] < 3.2, str(medidas))
	_ok("11 se aparta 1,0 s", Vibora.T_APARTA == 1.0)
	_ok("10 durante el segundo mordisco el turno es suyo", _turno_mal == 0, "%d fotogramas sin él" % _turno_mal)
	guion.reiniciar()


## Sin esperar fotogramas: desde tierra de toda la sala hacia varios sitios de la jugadora (losa incluida), el surco siempre llega a tiro.
func _no_se_atasca() -> void:
	_preparar(Vector2i(8, 11))
	guion.set_process(false)
	var v: Node3D = guion.viboras[0]
	var s: float = Terreno3D.casilla
	var sitios: Array = [Vector2(8.5, 8.5), Vector2(5.0, 8.0), Vector2(12.0, 8.0), Vector2(1.2, 1.2), Vector2(15.8, 12.8), Vector2(4.2, 8.8), Vector2(12.9, 7.1)]
	var viajes: int = 0
	var atascos: Array = []
	var malas: int = 0
	for y in range(1, 13, 2):
		for x in range(1, 16, 2):
			if not guion.casilla_excavable(Vector2i(x, y)):
				continue
			var jp: Vector2 = sitios[viajes % sitios.size()]
			var p := Vector3(jp.x * s, v.casa.y, jp.y * s)
			viajes += 1
			v.position = Terreno3D.centro_de(Vector2i(x, y), v.casa.y)
			v.estado = Vibora.Estado.SURCO
			var llega: bool = false
			for _i in range(900):                  # 30 s a 30 fps: cruzar la sala son unos 20
				if Vector2(v.position.x - p.x, v.position.z - p.z).length() <= Vibora.ALCANCE_ASOMA * s:
					llega = true
					break
				v.meta = guion.punto_de_tierra_mas_cercano(p, v.position)
				v.set("_t_polvo", 99.0)
				v._avanzar(1.0 / 30.0)
				if not guion.casilla_excavable(Terreno3D.celda_de(v.position)):
					malas += 1
			if not llega:
				atascos.append("%s>%s en (%.2f,%.2f)" % [Vector2i(x, y), jp, v.position.x / s, v.position.z / s])
	_ok("6 desde toda la sala llega a tiro, sin atascarse ni pisar losa", atascos.is_empty() and malas == 0, "%d viajes, %d atascos %s, %d pisadas malas" % [viajes, atascos.size(), str(atascos.slice(0, 4)), malas])
	guion.set_process(true)
	guion.reiniciar()


func _tres() -> void:
	guion.poner_numero(3)
	_preparar(EN_MEDIO)
	_ok("7 con V hay tres, cada una en su piedra", guion.viboras.size() == 3)
	var ataques: Dictionary = {}
	var muestras_rodeo: int = 0
	var en_rango: int = 0
	var juntas: int = 0
	var ini: float = reloj.t
	var antes_atacando: Node3D = null
	var us0: int = 0
	var fot: int = 0
	for v in guion.viboras:
		us0 -= int(v._tierra.us)
	while reloj.t - ini < 22.0:
		jugador.set("vida", 100.0)
		# Desde los dos lados de la sala, para que despierten las tres.
		if reloj.t - ini < 2.0:
			if celda_jugador() != Vector2i(5, 6):
				colocar_jugador(Vector2i(5, 6))
		elif reloj.t - ini < 4.0:
			if celda_jugador() != Vector2i(11, 6):
				colocar_jugador(Vector2i(11, 6))
		elif reloj.t - ini < 4.1:
			colocar_jugador(EN_MEDIO)
		await _mirar()
		fot += 1
		if guion.turno != null and guion.turno != antes_atacando:
			ataques[guion.turno.name] = int(ataques.get(guion.turno.name, 0)) + 1
		antes_atacando = guion.turno
		if reloj.t - ini > 9.0:
			for v in guion.viboras:
				if v.estado == Vibora.Estado.SURCO and v != guion.cazadora:
					muestras_rodeo += 1
					var d: float = Vector2(v.position.x - jugador.position.x, v.position.z - jugador.position.z).length() / Terreno3D.casilla
					if d >= 2.4 and d <= 3.6:
						en_rango += 1
					for o in guion.viboras:
						if o != v and o.bajo_tierra() and o.position.distance_to(v.position) < 1.0 * Terreno3D.casilla:
							juntas += 1
	for v in guion.viboras:
		us0 += int(v._tierra.us)
	_aviso("7 coste de la tierra de las tres (CPU, sin ventana)", "%.3f ms por fotograma en %d fotogramas" % [us0 / 1000.0 / maxi(fot, 1), fot])
	var total: int = 0
	for k in ataques:
		total += int(ataques[k])
	_ok("7 las tres se turnan para morder", ataques.size() == 3 and total >= 4, str(ataques))
	_ok("7 las que no muerden rodean a 2,5-3,5 casillas", muestras_rodeo > 60 and float(en_rango) / maxf(muestras_rodeo, 1) >= 0.75,
			"%d %% de %d muestras" % [int(100.0 * en_rango / maxf(muestras_rodeo, 1)), muestras_rodeo])
	_ok("7 y separadas entre sí (a más de una casilla)", float(juntas) / maxf(muestras_rodeo, 1) < 0.05, "%d muestras juntas" % juntas)


func _reiniciar_y_morir() -> void:
	_tecla(KEY_Y, true)
	_tecla(KEY_Y, false)
	await process_frame
	var en_casa: bool = true
	for v in guion.viboras:
		# colocadas fuera del alcance de cualquier piedra no estamos: basta con que hayan vuelto
		en_casa = en_casa and v.position.distance_to(v.casa) < 0.01 and (v.estado == Vibora.Estado.AL_SOL or v.estado == Vibora.Estado.SE_ENTIERRA)
	_ok("8 con Y vuelven a su piedra", en_casa)
	_preparar(EN_MEDIO)
	for _i in range(60):
		await _mirar()
	colocar_jugador(Vector2i(8, 11))
	jugador.set("_t_inv", 0.0)
	jugador.recibir_dano(10000.0)
	await avanzar(3)
	var casa: bool = jugador.muerto
	for v in guion.viboras:
		casa = casa and v.estado == Vibora.Estado.AL_SOL and v.position.distance_to(v.casa) < 0.01
	_ok("8 al morir la jugadora vuelven a su piedra", casa)
	_tecla(KEY_V, true)
	_tecla(KEY_V, false)
	_tecla(KEY_U, true)
	_tecla(KEY_U, false)
	await process_frame
	_ok("8 V vuelve a 1 víbora y U pasa a Marcado", guion.viboras.size() == 1 and guion.modo == 2, "%d, modo %d" % [guion.viboras.size(), guion.modo])
	var registro: Array = eventos("vibora_surco")
	var que: Dictionary = {}
	for e in registro:
		var dato: String = String(e.get("que", e.get("datos", {}).get("que", "")))
		que[dato] = int(que.get(dato, 0)) + 1
	_ok("8 quedan en el registro los entierros, asomos, mordiscos y cambios de modo", que.has("entierra") and que.has("asoma") and que.has("muerde") and que.has("modo"), str(que))

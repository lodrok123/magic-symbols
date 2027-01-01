extends "res://herramientas/escenario_base.gd"
## 25/12/2026 · HERIR Y MATAR A LA VÍBORA con los hechizos de verdad (Lanzador3D.lanzar_pagina_ya, sin tocar su gravedad ni llamar a ninguna función de daño).
## La otra mitad (el surco, la mordida, el turno) es `prueba_vibora_surco.gd`; las dos se pueden lanzar a la vez.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_vibora_combate.gd

const ESCENA: String = "res://escenas/PruebaPtViboraSurco.tscn"
const Vibora = preload("res://escenas/pt_vibora_provisional.gd")
const BOCA := Vector2(5.5, 10.5)           ## en casillas: el agujero de la tendida de pruebas (mira a +X, todo en tierra)

const VUELO: float = 1.3                   ## s que hay que dar a un proyectil: sale y llega a 2 casillas en 1,0 s

var guion: Node = null
var _pulsos: Array = []                    ## los Pulso3D del jugador que han nacido


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	await cargar(ESCENA)
	if lanzador == null:
		return
	await avanzar(5)
	guion = maqueta.get_node_or_null("ViboraSurco")
	_ok("1 el guion está montado con su víbora de %d de vida" % int(Vibora.VIDA), guion != null and guion.montado and guion.viboras.size() == 1
			and guion.viboras[0].maestra.health == Vibora.VIDA)
	if guion == null or not guion.montado:
		return
	maqueta.child_entered_tree.connect(func(n: Node) -> void:
		if n is Pulso3D:
			_pulsos.append(n))
	await _flechas_al_cuerpo()
	await _haz_y_un_solo_golpe()
	await _linea()
	await _golpe_f()
	await _asomando()
	await _una_flecha_de_verdad(0.0)
	await _una_flecha_de_verdad(1.75)             # lo más que tardó Pablo en soltarla tras el mordisco (25/12)
	await _contra_el_surco()
	await _trampa()
	await _pulso()
	await _morir_y_reiniciar()
	await _tres()
	await _arde_con_trampa()
	await _arde_con_muro_y_charco()
	await _roce()
	await _respeta()
	await _tope_de_zona()
	await _recorta()


# ---------------------------------------------------------------------------------------------------------------------
#  Ayudas
# ---------------------------------------------------------------------------------------------------------------------

func _u(c: Vector2) -> Vector3:
	var s: float = Terreno3D.casilla
	return Vector3(c.x * s, guion.viboras[0].casa.y, c.y * s)


func _poner_jugador(p: Vector3) -> void:
	var q := Vector3(p.x, jugador.position.y, p.z)
	var pj: Node3D = jugador.get("pj") as Node3D
	pj.position = q
	jugador.position = q
	jugador.set("vida", 100.0)
	jugador.set("_t_inv", 0.0)
	jugador.lavar_veneno()


func _hechizo(elemento: String, glifos: Array, dir: Vector3) -> bool:
	lanzador.tinta.actual = lanzador.tinta.maxima
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	return lanzador.lanzar_pagina_ya(0, jugador.position, Vector3(dir.x, 0.0, dir.z).normalized())


## Deja `v` quieta en un estado `s` segundos (se le reinicia el reloj cada fotograma).
func _sostener(v: Node3D, estado: int, pos: Vector3, s: float, reloj_estado: float = 0.0) -> void:
	var ini: float = reloj.t
	while reloj.t - ini < s:
		_fijar(v, estado, pos, reloj_estado)
		jugador.set("vida", 100.0)
		await process_frame


func _fijar(v: Node3D, estado: int, pos: Vector3, reloj_estado: float = 0.0) -> void:
	if v.muerta:
		return
	v.position = pos
	v._origen = pos
	v.rumbo = Vector3.RIGHT
	v.estado = estado
	v.t = reloj_estado
	v._primera_vez = false
	v._t_reaccion = -1.0          # sujeta: que un golpe no la entierre a los 0,7 s (eso se prueba en el caso 18)


## Que no quede nada del caso anterior: el charco de una flecha de fuego quema unos 3 s y el suelo quemado 8 s, y siguen quitando vida.
func _despejar() -> void:
	await avanzar_s(10.0)


## Vida entera y tendida en el sitio de pruebas, con las partes ya puestas en el mundo de físicas.
func _tender() -> Node3D:
	await _despejar()
	guion.reiniciar()
	lanzador.cooldown_left[0] = 0.0
	var v: Node3D = guion.viboras[0]
	_poner_jugador(_u(Vector2(8.5, 12.5)))
	await _sostener(v, Vibora.Estado.TENDIDA, _u(BOCA), 0.25)
	return v


func _heridas() -> Array:
	var r: Array = []
	for e in eventos("vibora_surco"):
		var d: Dictionary = e.get("datos", e)
		if String(d.get("que", "")) == "herida":
			r.append(d)
	return r


func _cuantos(que: String) -> int:
	var n: int = 0
	for e in eventos("vibora_surco"):
		var d: Dictionary = e.get("datos", e)
		if String(d.get("que", "")) == que:
			n += 1
	return n


func _nuevas(desde: int, via: String) -> Array:
	return _heridas().slice(desde).filter(func(d: Dictionary) -> bool: return String(d.get("via", "")) == via)


func _resumen(lista: Array) -> String:
	return str(lista.map(func(d: Dictionary) -> String: return "%s %s" % [d.get("via"), d.get("dano")]))


# ---------------------------------------------------------------------------------------------------------------------
#  Casos
# ---------------------------------------------------------------------------------------------------------------------

func _flechas_al_cuerpo() -> void:
	var largo: float = Vibora.LARGO_FRANJA * Terreno3D.casilla
	for caso in [["la cabeza", largo], ["el medio", largo * 0.5], ["la cola", 0.25]]:
		var v: Node3D = await _tender()
		var punto: Vector3 = _u(BOCA) + Vector3(float(caso[1]), 0.0, 0.0)
		_poner_jugador(punto + Vector3(0.0, 0.0, 2.0 * Terreno3D.casilla))
		var n: int = _heridas().size()
		var sale: bool = _hechizo("fuego", ["flecha"], Vector3.FORWARD)
		var salida: float = reloj.t
		var vida0: float = v.maestra.health
		while v.maestra.health >= vida0 and reloj.t - salida < 3.0:
			_fijar(v, Vibora.Estado.TENDIDA, _u(BOCA))
			await process_frame
		print("      de soltar la flecha al impacto a 2 casillas: %.2f s" % (reloj.t - salida))
		await _sostener(v, Vibora.Estado.TENDIDA, _u(BOCA), 0.08)
		var barra: bool = (v.maestra._barra_vida as Node3D).visible
		var vida1: float = v.maestra.health
		await _sostener(v, Vibora.Estado.TENDIDA, _u(BOCA), VUELO)
		var golpes: Array = _nuevas(n, "golpe")
		var dano: float = float(golpes[0]["dano"]) if golpes.size() == 1 else 0.0
		_ok("2 flecha de fuego a %s de la tendida: un solo golpe" % caso[0], sale and golpes.size() == 1 and dano > 0.0, _resumen(golpes))
		if caso[0] == "la cabeza":
			print("      recarga de fuego + flecha: %.2f s" % float(lanzador.cooldown_total[0]))
			_ok("2 el registro «herida» lleva daño, vida, estado, elemento y glifos", golpes.size() == 1 and golpes[0].has("vida") and golpes[0]["estado"] == "tendida"
					and golpes[0]["elemento"] == "fuego" and (golpes[0]["glifos"] as Array).has("flecha"), str(golpes))
			_ok("2 la barra de vida se ve desde el primer golpe", barra and vida1 < Vibora.VIDA and vida1 > 0.0, "vida %.1f" % vida1)
			print("      y quieta en el charco de esa misma flecha, %.1f s después: vida %.1f%s" % [VUELO, v.maestra.health, " (muerta)" if v.muerta else ""])


func _haz_y_un_solo_golpe() -> void:
	var v: Node3D = await _tender()
	var medio: Vector3 = _u(BOCA) + Vector3(1.7, 0.0, 0.0)
	_poner_jugador(medio + Vector3(0.0, 0.0, 1.5 * Terreno3D.casilla))
	var n: int = _heridas().size()
	var sale: bool = _hechizo("fuego", ["linea_x"], Vector3.FORWARD)
	await _sostener(v, Vibora.Estado.TENDIDA, _u(BOCA), 1.6)
	_ok("3 el haz la hiere (un golpe)", sale and _nuevas(n, "golpe").size() == 1, _resumen(_heridas().slice(n)))
	# A lo largo del cuerpo: el haz cruza todas las partes.
	v = await _tender()
	_poner_jugador(_u(BOCA) + Vector3(-1.5 * Terreno3D.casilla, 0.0, 0.0))
	n = _heridas().size()
	sale = _hechizo("fuego", ["linea_x", "linea_x"], Vector3.RIGHT)
	await _sostener(v, Vibora.Estado.TENDIDA, _u(BOCA), 1.6)
	_ok("3 el haz a lo largo de todo el cuerpo cuenta una sola vez", sale and _nuevas(n, "golpe").size() == 1, _resumen(_heridas().slice(n)))
	_ok("3 el daño continuo de la quemadura sigue haciendo tic", _nuevas(n, "quemadura").size() >= 1, "%d tics" % _nuevas(n, "quemadura").size())


func _linea() -> void:
	var v: Node3D = await _tender()
	var medio: Vector3 = _u(BOCA) + Vector3(1.7, 0.0, 0.0)
	_poner_jugador(medio + Vector3(0.0, 0.0, 1.0 * Terreno3D.casilla))
	var n: int = _heridas().size()
	var sale: bool = _hechizo("fuego", ["linea_z", "linea_z"], Vector3.FORWARD)
	var tiempos: Array = []
	var vistas: int = n
	var ini: float = reloj.t
	while reloj.t - ini < 2.0:
		_fijar(v, Vibora.Estado.TENDIDA, _u(BOCA))
		await process_frame
		var h: Array = _heridas()
		for i in range(vistas, h.size()):
			if h[i]["via"] == "zona":
				tiempos.append(reloj.t)
		vistas = h.size()
	var golpes: Array = _nuevas(n, "golpe")
	_ok("4 la línea (muro de fuego) la hiere", sale and v.maestra.health < Vibora.VIDA, _resumen(_heridas().slice(n)))
	_ok("4 la zona da un solo golpe de entrada aunque pise varias partes", golpes.size() <= 1, "%d golpes, %d tics de zona" % [golpes.size(), tiempos.size()])
	var juntos: int = 0
	for i in range(1, tiempos.size()):
		if tiempos[i] - tiempos[i - 1] < 0.1:
			juntos += 1
	_ok("4 los tics de zona no se suman por parte", juntos == 0, "%d pegados de %d" % [juntos, tiempos.size()])


func _golpe_f() -> void:
	var v: Node3D = await _tender()
	var medio: Vector3 = _u(BOCA) + Vector3(1.7, 0.0, 0.0)
	_poner_jugador(medio + Vector3(0.0, 0.0, 0.7 * Terreno3D.casilla))
	var n: int = _heridas().size()
	jugador.set("_mirada", Vector3.FORWARD)
	(jugador.get("pj") as Node3D).call("mirar", Vector3.FORWARD, 0.0)
	_tecla(KEY_F, true)
	await _sostener(v, Vibora.Estado.TENDIDA, _u(BOCA), 0.15)
	_tecla(KEY_F, false)
	await _sostener(v, Vibora.Estado.TENDIDA, _u(BOCA), 0.9)
	var golpes: Array = _nuevas(n, "golpe_f")
	_ok("5 el golpe F la hiere, una sola vez", golpes.size() == 1, _resumen(_heridas().slice(n)))
	_ok("5 y no la mueve", v.position.distance_to(_u(BOCA)) < 0.01)


func _asomando() -> void:
	await avanzar_s(1.5)
	guion.reiniciar()
	var v: Node3D = guion.viboras[0]
	_poner_jugador(_u(Vector2(8.5, 8.5)))
	var ini: float = reloj.t
	while v.estado != Vibora.Estado.ASOMA and reloj.t - ini < 15.0:
		await process_frame
	while v.estado == Vibora.Estado.ASOMA and v.t < 0.2:
		await process_frame
	var n: int = _heridas().size()
	var mordiscos: int = v.mordiscos
	var aciertos: int = v.aciertos
	var sale: bool = _hechizo("fuego", ["flecha"], v.position - jugador.position)
	ini = reloj.t
	while v.estado != Vibora.Estado.TENDIDA and reloj.t - ini < 2.0:
		await process_frame
	var golpes: Array = _nuevas(n, "golpe")
	_ok("6 flecha mientras asoma: la hiere", sale and golpes.size() == 1 and golpes[0]["estado"] in ["asoma", "muerde"], str(golpes))
	_ok("6 y muerde igual", v.mordiscos == mordiscos + 1 and v.aciertos == aciertos + 1, "mordiscos %d, aciertos %d" % [v.mordiscos - mordiscos, v.aciertos - aciertos])


## Sin sujetarla: una flecha soltada en cuanto se tiende, y lo que le queda cuando ya se ha metido bajo tierra (impacto, quemadura y el charco que deja).
func _una_flecha_de_verdad(espera: float) -> void:
	await _despejar()
	guion.reiniciar()
	var v: Node3D = guion.viboras[0]
	_poner_jugador(_u(Vector2(8.5, 8.5)))
	var ini: float = reloj.t
	while v.estado != Vibora.Estado.TENDIDA and reloj.t - ini < 15.0:
		jugador.set("vida", 100.0)
		await process_frame
	ini = reloj.t
	while reloj.t - ini < espera:
		jugador.set("vida", 100.0)
		await process_frame
	var n: int = _heridas().size()
	var medio: Vector3 = v.position + v.rumbo * Vibora.LARGO_FRANJA * Terreno3D.casilla * 0.5
	var sale: bool = _hechizo("fuego", ["flecha"], medio - jugador.position)
	ini = reloj.t
	while (reloj.t - ini < 0.5 or not v.bajo_tierra()) and reloj.t - ini < 6.0 and not v.muerta:
		jugador.set("vida", 100.0)
		await process_frame
	await avanzar_s(3.5)
	print("      una flecha de fuego %.2f s después del mordisco, sin sujetarla: vida %.1f de %d%s" % [espera, maxf(0.0, v.maestra.health), int(Vibora.VIDA), " (muerta)" if v.muerta else ""])
	_ok("6 una flecha soltada %.2f s después del mordisco le da de lleno" % espera, sale and _nuevas(n, "golpe").size() == 1, _resumen(_heridas().slice(n)))


func _contra_el_surco() -> void:
	guion.poner_numero(3)
	await avanzar(3)
	var bajo: Node3D = guion.viboras[0]
	var detras: Node3D = guion.viboras[1]
	await _despejar()                              # la flecha de fuego llega a unas 4 casillas
	var boca_detras: Vector3 = _u(Vector2(8.5, 10.5))
	_poner_jugador(_u(Vector2(5.5, 10.5)))
	var sitio: Vector3 = _u(Vector2(7.0, 10.5))
	var ini: float = reloj.t
	while reloj.t - ini < 0.25:
		_fijar(bajo, Vibora.Estado.APARTA, sitio)
		_fijar(detras, Vibora.Estado.TENDIDA, boca_detras)
		_fijar(guion.viboras[2], Vibora.Estado.AL_SOL, guion.viboras[2].casa)
		await process_frame
	var n: int = _heridas().size()
	var sale: bool = _hechizo("fuego", ["flecha"], Vector3.RIGHT)
	ini = reloj.t
	while reloj.t - ini < 3.0:
		_fijar(bajo, Vibora.Estado.APARTA, sitio)
		_fijar(detras, Vibora.Estado.TENDIDA, boca_detras)
		jugador.set("vida", 100.0)
		await process_frame
	_ok("7 la flecha contra el surco no le hace nada", sale and bajo.maestra.health == Vibora.VIDA and not bajo.partes[0].is_in_group("combate3d"), "vida %.1f" % bajo.maestra.health)
	var golpes: Array = _nuevas(n, "golpe")
	_ok("7 y sigue de largo: hiere a la tendida de detrás", golpes.size() == 1 and detras.maestra.health < Vibora.VIDA, "vida %.1f, %s" % [detras.maestra.health, _resumen(golpes)])
	guion.poner_numero(1)
	await avanzar_s(1.0)


func _trampa() -> void:
	await _despejar()
	guion.reiniciar()
	var v: Node3D = guion.viboras[0]
	var casilla_t := Vector2i(8, 10)
	_poner_jugador(_u(Vector2(8.5, 10.5)))
	await avanzar(2)
	# 26/12: la trampa de FUEGO ya no la saca tendida sino ardiendo (caso 15): lo de sacarla tendida se prueba con la de rayo.
	var sale: bool = _hechizo("rayo", ["suelo"], Vector3.RIGHT)
	await avanzar_s(0.6)
	var trampas: Array = lanzador.suelos_vivos().filter(func(s: Variant) -> bool: return s.caso == GlifoSuelo.Caso.TRAMPA and s.activo)
	_ok("8 hay una trampa de rayo puesta", sale and trampas.size() == 1, "%d en %s" % [trampas.size(), str(trampas.map(func(s: Variant) -> Vector2i: return s.celda))])
	if trampas.is_empty():
		return
	casilla_t = trampas[0].celda
	_poner_jugador(_u(Vector2(casilla_t.x + 4.5, casilla_t.y + 0.5)))
	_fijar(v, Vibora.Estado.SURCO, _u(Vector2(casilla_t.x - 2.5, casilla_t.y + 0.5)))
	var n: int = _heridas().size()
	var sacadas: int = _cuantos("sacada")
	var mordiscos: int = v.mordiscos
	var ini: float = reloj.t
	while v.estado != Vibora.Estado.TENDIDA and reloj.t - ini < 8.0:
		await process_frame
	var t0: float = reloj.t
	_ok("8 al pasar el surco por la casilla, la trampa la saca tendida", v.estado == Vibora.Estado.TENDIDA and Terreno3D.celda_de(v.position) == casilla_t
			and _cuantos("sacada") == sacadas + 1, "en %s, %s" % [Terreno3D.celda_de(v.position), Vibora.NOMBRE_ESTADO[v.estado]])
	_ok("8 la saca sobre tierra y suelta el turno", guion.casilla_excavable(Terreno3D.celda_de(v.position)) and guion.turno != v)
	while v.estado == Vibora.Estado.TENDIDA and reloj.t - t0 < 4.0:
		await process_frame
	var tendida: float = reloj.t - t0
	var golpes: Array = _nuevas(n, "golpe")
	_ok("8 la trampa le hace su daño, una vez", golpes.size() == 1 and (golpes[0]["glifos"] as Array).has("suelo"), _resumen(_heridas().slice(n)))
	_ok("8 tendida %.1f s y sin morder" % Vibora.T_TENDIDA, absf(tendida - Vibora.T_TENDIDA) < 0.12 and v.mordiscos == mordiscos, "%.2f s" % tendida)


func _pulso() -> void:
	await _despejar()
	var alcance_texto: String = ""
	for caso in ["cerca", "fuera"]:
		guion.reiniciar()
		var v: Node3D = guion.viboras[0]
		var jc := Vector2(8.5, 10.5)
		# 01/01/2027: puesta al día con el toque con apoyo (`Hechizo.TOQUE_CON_APOYO`, encendido el 31/12): fuego + ᚱ ya no nace en la casilla de la jugadora sino en la
		# de delante, y el pulso sale de ahí. Con la víbora en esa misma casilla el fuego le caía encima (acababa «ardiendo») y no se medía el Pulso: va una más allá,
		# que es la vecina del hechizo, como antes lo era la (9, 10).
		var cerca: Vector2 = Vector2(10.5, 10.5) if Hechizo.TOQUE_CON_APOYO else Vector2(9.5, 10.5)
		var lejos: Vector2 = cerca if caso == "cerca" else Vector2(14.5, 10.5)
		_poner_jugador(_u(jc))
		await _sostener(v, Vibora.Estado.APARTA, _u(lejos), 0.2)
		_pulsos.clear()
		var sacadas: int = _cuantos("sacada")
		var sale: bool = _hechizo("fuego", ["raido"], Vector3.RIGHT)
		var celdas: Dictionary = {}
		var ini: float = reloj.t
		while reloj.t - ini < 2.0 and not (v.estado == Vibora.Estado.TENDIDA):
			_fijar(v, Vibora.Estado.APARTA, _u(lejos))
			jugador.set("vida", 100.0)
			await process_frame
			for p in _pulsos:
				if is_instance_valid(p):
					celdas.merge(p.alcanzadas)
					celdas.merge(p.tocadas)
		var vc: Vector2i = Terreno3D.celda_de(_u(lejos))
		alcance_texto = "%d pulsos; casillas a las que llega: %s" % [_pulsos.size(), str(celdas.keys())]
		print("      " + alcance_texto)
		if caso == "cerca":
			_ok("9 el Pulso cerca la saca tendida", sale and celdas.has(vc) and v.estado == Vibora.Estado.TENDIDA and _cuantos("sacada") == sacadas + 1,
					"víbora en %s, %s" % [vc, Vibora.NOMBRE_ESTADO[v.estado]])
		else:
			_ok("9 fuera de su alcance, sigue bajo tierra", sale and not _pulsos.is_empty() and not celdas.has(vc) and v.bajo_tierra() and _cuantos("sacada") == sacadas,
					"víbora en %s, %s" % [vc, Vibora.NOMBRE_ESTADO[v.estado]])


func _morir_y_reiniciar() -> void:
	await avanzar_s(1.0)
	var v: Node3D = await _tender()
	var largo: float = Vibora.LARGO_FRANJA * Terreno3D.casilla
	var medio: Vector3 = _u(BOCA) + Vector3(largo * 0.5, 0.0, 0.0)
	_poner_jugador(medio + Vector3(0.0, 0.0, 2.0 * Terreno3D.casilla))
	var flechas: int = 0
	var muertes: int = _cuantos("muere")
	var recarga: float = 1.0
	var n: int = _heridas().size()
	while not v.muerta and flechas < 12:
		_hechizo("fuego", ["flecha"], Vector3.FORWARD)
		flechas += 1
		recarga = float(lanzador.cooldown_total[0])
		var ini: float = reloj.t
		while reloj.t - ini < maxf(recarga, VUELO) and not v.muerta:
			_fijar(v, Vibora.Estado.TENDIDA, _u(BOCA))
			await process_frame
	var golpes: Array = _nuevas(n, "golpe")
	print("      %d flechas de fuego (una cada %.2f s) la matan: %s" % [flechas, recarga, _resumen(_heridas().slice(n))])
	if golpes.size() > 0:
		print("      sin contar la quemadura: %d flechas de %s" % [ceili(Vibora.VIDA / float(golpes[0]["dano"])), golpes[0]["dano"]])
	_ok("10 muere a 0 de vida", v.muerta and v.maestra.health <= 0.0 and _cuantos("muere") == muertes + 1, "%d flechas" % flechas)
	await avanzar_s(0.4 + (Vibora.T_AGONIA if Vibora.VIVA else 0.0))      # 26/12: antes de desvanecerse se retuerce y cae
	var alfa: float = v._materiales[0].albedo_color.a
	_ok("10 se queda tendida y se desvanece", v.estado == Vibora.Estado.TENDIDA and v._cuerpo.visible and alfa > 0.05 and alfa < 0.95, "alfa %.2f a los 0,4 s de empezar" % alfa)
	_ok("10 ya no está en lo que los hechizos tocan", v.partes.filter(func(p: Variant) -> bool: return p.is_in_group("combate3d") or p.collision_layer != 0).is_empty())
	await avanzar_s(4.0)
	_ok("10 no vuelve", v.muerta and not v._cuerpo.visible and not v._surco_nodo.visible and v.position.distance_to(_u(BOCA)) < 0.01)
	_ok("10 con todas muertas, el rótulo lo dice", guion._texto.text == "Vencidas · Y para repetir", guion._texto.text)
	n = _heridas().size()
	_hechizo("fuego", ["flecha"], Vector3.FORWARD)
	await avanzar_s(1.0)
	_ok("10 a la muerta no se le puede pegar más", _heridas().size() == n)
	_poner_jugador(_u(Vector2(8.5, 12.5)))
	_tecla(KEY_Y, true)
	_tecla(KEY_Y, false)
	await avanzar(3)
	_ok("11 con Y vuelve con la vida entera y el cuerpo entero", not v.muerta and v.maestra.health == Vibora.VIDA and v._cuerpo.visible
			and v._materiales[0].albedo_color.a == 1.0 and v.maestra.quemando <= 0.0 and v.position.distance_to(v.casa) < 0.01
			and guion._texto.text.begins_with("SURCO"), "vida %.1f" % v.maestra.health)


func _tres() -> void:
	guion.poner_numero(3)
	_poner_jugador(_u(Vector2(8.5, 8.5)))
	await avanzar(3)
	# Las otras dos despiertan (desde los dos lados) antes de medir.
	_poner_jugador(_u(Vector2(5.5, 6.5)))
	await avanzar_s(1.0)
	_poner_jugador(_u(Vector2(11.5, 6.5)))
	await avanzar_s(1.0)
	_poner_jugador(_u(Vector2(8.5, 8.5)))
	var ini: float = reloj.t
	while guion.turno == null and reloj.t - ini < 15.0:
		jugador.set("vida", 100.0)
		await process_frame
	var v: Node3D = guion.turno
	_ok("12 con tres, una tiene el turno", v != null)
	if v == null:
		return
	var sitio: Vector3 = v.position
	var rumbo: Vector3 = v.rumbo
	var flechas: int = 0
	while not v.muerta and flechas < 12:
		_hechizo("fuego", ["flecha"], sitio - jugador.position)
		flechas += 1
		var t0: float = reloj.t
		while reloj.t - t0 < VUELO and not v.muerta:
			_fijar(v, Vibora.Estado.ASOMA, sitio, 0.3)
			v.rumbo = rumbo
			jugador.set("vida", 100.0)
			await process_frame
	_ok("12 la del turno muere asomada", v.muerta, "%d flechas" % flechas)
	_ok("12 y suelta el turno", guion.turno != v and guion.cazadora != v)
	var otras: Dictionary = {}
	var con_la_muerta: int = 0
	ini = reloj.t
	while reloj.t - ini < 16.0:
		jugador.set("vida", 100.0)
		await process_frame
		if guion.turno == v or guion.cazadora == v:
			con_la_muerta += 1
		if guion.turno != null and guion.turno != v:
			otras[guion.turno.name] = true
	_ok("12 las otras siguen mordiendo y la muerta no cuenta", otras.size() == 2 and con_la_muerta == 0, "%s, %d fotogramas con la muerta" % [str(otras.keys()), con_la_muerta])
	_tecla(KEY_V, true)
	_tecla(KEY_V, false)
	await avanzar(3)
	_ok("12 con V vuelven con la vida entera", guion.viboras.size() == 1 and guion.viboras[0].maestra.health == Vibora.VIDA)


# ---------------------------------------------------------------------------------------------------------------------
#  26/12 · El fuego del suelo y la dificultad
# ---------------------------------------------------------------------------------------------------------------------

func _datos(que: String) -> Array:
	return eventos("vibora_surco").map(func(e: Dictionary) -> Dictionary: return e.get("datos", e)).filter(func(d: Dictionary) -> bool: return String(d.get("que", "")) == que)


func _nueva_una() -> Node3D:
	guion.poner_numero(1)
	await _despejar()
	guion.reiniciar()
	lanzador.cooldown_left[0] = 0.0
	return guion.viboras[0]


## Sigue hasta que `que` sea verdad (o se pase el tiempo), sin dejar que la jugadora muera.
func _hasta(que: Callable, max_s: float) -> bool:
	var ini: float = reloj.t
	while reloj.t - ini < max_s:
		if que.call():
			return true
		if jugador.vida < 50.0:
			jugador.set("vida", 100.0)
		await process_frame
	return que.call()


## Pone una trampa de fuego de verdad delante de la jugadora y devuelve su casilla.
func _trampa_de(elemento: String, jc: Vector2) -> Vector2i:
	_poner_jugador(_u(jc))
	await avanzar(2)
	_hechizo(elemento, ["suelo"], Vector3.RIGHT)
	await avanzar_s(0.6)
	var t: Array = lanzador.suelos_vivos().filter(func(x: Variant) -> bool: return x.caso == GlifoSuelo.Caso.TRAMPA and x.activo)
	return t[0].celda if not t.is_empty() else Vector2i(-1, -1)


func _enterrada_hacia(v: Node3D, desde: Vector2, ella: Vector2) -> void:
	_fijar(v, Vibora.Estado.SURCO, _u(desde))
	v.meta = _u(ella)
	_poner_jugador(_u(ella))


func _arde_con_trampa() -> void:
	var v: Node3D = await _nueva_una()
	var c: Vector2i = await _trampa_de("fuego", Vector2(8.5, 10.5))
	_ok("13 hay una trampa de fuego puesta", c.x >= 0, str(c))
	if c.x < 0:
		return
	var n: int = _heridas().size()
	var vida0: float = v.maestra.health
	var antes: Array = [_datos("prende").size(), _datos("ardiendo").size(), _datos("apaga").size(), v.mordiscos]
	_enterrada_hacia(v, Vector2(c.x - 2.5, c.y + 0.5), Vector2(c.x + 4.5, c.y + 0.5))
	await _hasta(func() -> bool: return v.prendiendo() or not v.bajo_tierra(), 8.0)
	var t0: float = reloj.t
	var p0: Vector3 = v.position
	_ok("13 al pasar por la trampa de fuego la tierra prende y ella sigue bajo tierra", v.prendiendo() and v.bajo_tierra() and v._fuego.activo() and _datos("prende").size() == antes[0] + 1,
			Vibora.NOMBRE_ESTADO[v.estado])
	await _hasta(func() -> bool: return v.estado == Vibora.Estado.ARDIENDO, 1.5)
	var tarda: float = reloj.t - t0
	_ok("13 sale ardiendo a los %.2f s, habiendo avanzado" % Vibora.T_PRENDE, v.estado == Vibora.Estado.ARDIENDO and absf(tarda - Vibora.T_PRENDE) < 0.08 and v.position.distance_to(p0) > 0.3,
			"%.2f s, %.2f u" % [tarda, v.position.distance_to(p0)])
	await avanzar_s(0.45)          # lo que tarda en sacar el cuerpo
	var activas: int = v.partes.filter(func(p: Variant) -> bool: return p.activa).size()
	_ok("13 ardiendo se la puede herir en todas sus partes", activas >= 6 and _datos("ardiendo").size() == antes[1] + 1, "%d de %d" % [activas, v.partes.size()])
	t0 = reloj.t
	await _hasta(func() -> bool: return v.estado != Vibora.Estado.ARDIENDO, 4.0)
	var dura: float = reloj.t - t0 + 0.45
	_ok("13 arde %.1f s, sin morder, y se entierra" % Vibora.T_ARDIENDO, v.estado == Vibora.Estado.SE_ENTIERRA and absf(dura - Vibora.T_ARDIENDO) < 0.2 and v.mordiscos == antes[3], "%.2f s" % dura)
	var quitado: float = vida0 - v.maestra.health
	_ok("14 el fuego solo le quita %d al prender y como mucho %d más" % [int(Vibora.DANO_PRENDE), int(Vibora.DANO_ARDE_MAX)],
			quitado >= Vibora.DANO_PRENDE - 0.01 and quitado <= Vibora.DANO_PRENDE + Vibora.DANO_ARDE_MAX + 0.01, "%.1f: %s" % [quitado, _resumen(_heridas().slice(n))])
	_ok("14 al enterrarse se apaga", v.maestra.quemando == 0.0 and _datos("apaga").size() == antes[2] + 1)
	await avanzar_s(1.5)
	_ok("14 y no queda fuego ni brillo encima", not v._fuego_cuerpo.activo() and v._modelo._malla.material_overlay == null and v.maestra.quemando == 0.0 and v.bajo_tierra(),
			Vibora.NOMBRE_ESTADO[v.estado])


func _arde_con_muro_y_charco() -> void:
	# El muro de fuego, con su forma real.
	var v: Node3D = await _nueva_una()
	_poner_jugador(_u(Vector2(8.5, 10.5)))
	await avanzar(2)
	var sale: bool = _hechizo("fuego", ["linea_z", "linea_z"], Vector3.LEFT)
	await avanzar_s(0.5)
	_poner_jugador(_u(Vector2(13.5, 10.5)))
	_fijar(v, Vibora.Estado.SURCO, _u(Vector2(4.5, 10.5)))
	var n: int = _datos("prende").size()
	await _hasta(func() -> bool: return v.estado == Vibora.Estado.ARDIENDO, 4.0)
	_ok("15 el muro de fuego la saca ardiendo", sale and v.estado == Vibora.Estado.ARDIENDO and _datos("prende").size() == n + 1,
			"%s en %s" % [Vibora.NOMBRE_ESTADO[v.estado], Terreno3D.celda_de(v.position)])
	# El charco de una flecha que cae al suelo delante de ella (no le ha dado).
	v = await _nueva_una()
	_poner_jugador(_u(Vector2(10.5, 10.5)))
	await avanzar(2)
	_fijar(v, Vibora.Estado.APARTA, _u(Vector2(2.5, 11.5)))
	v.meta = v.position
	var antes: Array = lanzador._zonas_v2.duplicate()
	sale = _hechizo("fuego", ["flecha"], Vector3.LEFT)
	# Mientras la flecha le pasa por encima, ella no se mueve de su sitio.
	var volando_prende: bool = false
	var ini: float = reloj.t
	var celdas: Dictionary = {}
	while reloj.t - ini < 3.0 and celdas.is_empty():
		v.position = _u(Vector2(8.0, 10.5))
		v.estado = Vibora.Estado.APARTA
		v.t = 0.0
		for z in guion.zonas_de_fuego():
			if not antes.has(z):
				celdas = z.celdas
		volando_prende = volando_prende or (celdas.is_empty() and v.prendiendo())
		await process_frame
	_ok("15 una flecha que pasa volando por encima no la prende", sale and not celdas.is_empty() and not volando_prende and not celdas.has(Terreno3D.celda_de(v.position)), "charco en %s" % str(celdas.keys()))
	if not celdas.is_empty():
		var c: Vector2i = celdas.keys()[0]
		_fijar(v, Vibora.Estado.APARTA, Terreno3D.centro_de(c, v.casa.y))
		await _hasta(func() -> bool: return v.estado == Vibora.Estado.ARDIENDO, 2.0)
		_ok("15 y el charco que deja sí", v.estado == Vibora.Estado.ARDIENDO, Vibora.NOMBRE_ESTADO[v.estado])


func _sacar_ardiendo(v: Node3D, sitio: Vector3) -> void:
	_fijar(v, Vibora.Estado.SURCO, sitio)
	v._t_respeta = 0.0
	v.prender("prueba")
	v._t_prende = Vibora.T_PRENDE
	await _hasta(func() -> bool: return v.estado == Vibora.Estado.ARDIENDO, 0.5)


## El contacto: la jugadora encima del cuerpo.
func _roce() -> void:
	var v: Node3D = await _nueva_una()
	var boca: Vector3 = _u(Vector2(6.5, 10.5))
	_poner_jugador(_u(Vector2(9.5, 12.5)))
	await _sacar_ardiendo(v, boca)
	var golpes: int = 0
	var vida: float = 100.0
	jugador.set("vida", 100.0)
	jugador.set("_t_inv", 0.0)
	var ini: float = reloj.t
	var tiempos: Array = []
	while v.estado == Vibora.Estado.ARDIENDO and reloj.t - ini < 1.9:
		var d: Node3D = v.partes[0]
		var q := Vector3(d.position.x, jugador.position.y, d.position.z)
		(jugador.get("pj") as Node3D).position = q
		jugador.position = q
		await process_frame
		if jugador.vida < vida - 0.001:
			golpes += 1
			tiempos.append(snappedf(reloj.t - ini, 0.01))
			_ok("16 cada roce quita 5", absf(vida - jugador.vida - Vibora.DANO_ROCE) < 0.01, "%.2f" % (vida - jugador.vida))
			vida = jugador.vida
	_ok("16 como mucho uno cada %.1f s" % Vibora.T_ROCE, golpes >= 2 and golpes <= 3 and (tiempos.size() < 2 or tiempos[1] - tiempos[0] >= Vibora.T_ROCE - 0.04), str(tiempos))
	for caso in ["invulnerable", "guardia"]:
		v = await _nueva_una()
		_poner_jugador(_u(Vector2(9.5, 12.5)))
		await _sacar_ardiendo(v, boca)
		jugador.set("vida", 100.0)
		jugador.set("_t_inv", 3.0 if caso == "invulnerable" else 0.0)
		if caso == "guardia":
			_tecla(KEY_C, true)
			await avanzar(2)
		var d: Node3D = v.partes[0]
		var q := Vector3(d.position.x, jugador.position.y, d.position.z)
		(jugador.get("pj") as Node3D).position = q
		jugador.position = q
		await avanzar(4)
		_ok("16 el roce respeta la %s" % caso, jugador.vida == 100.0, "vida %.1f" % jugador.vida)
		_tecla(KEY_C, false)
		await avanzar(20)


func _respeta() -> void:
	var v: Node3D = await _nueva_una()
	var c: Vector2i = await _trampa_de("fuego", Vector2(8.5, 10.5))
	if c.x < 0:
		_ok("17 hay trampa", false)
		return
	_enterrada_hacia(v, Vector2(c.x - 2.5, c.y + 0.5), Vector2(c.x + 4.5, c.y + 0.5))
	await _hasta(func() -> bool: return v.estado == Vibora.Estado.ARDIENDO, 8.0)
	await _hasta(func() -> bool: return v.bajo_tierra(), 5.0)
	_ok("17 tras arder respeta el fuego %d s" % int(Vibora.T_RESPETA), v.bajo_tierra() and v._t_respeta > Vibora.T_RESPETA - 1.0, "%.1f" % v._t_respeta)
	# Un muro de fuego en su camino: lo rodea o espera, sin pisarlo.
	_poner_jugador(_u(Vector2(10.5, 9.5)))
	v.position = _u(Vector2(4.5, 9.5))
	v.estado = Vibora.Estado.SURCO
	await avanzar(2)
	_hechizo("fuego", ["linea_z", "linea_z"], Vector3.LEFT)
	await avanzar_s(0.8)
	var muro: Dictionary = guion.celdas_de_fuego()
	var pisadas: int = 0
	var prendes: int = _datos("prende").size()
	var ini: float = reloj.t
	while reloj.t - ini < 1.6:
		if v.bajo_tierra() and muro.has(Terreno3D.celda_de(v.position)) and guion.celdas_de_fuego().has(Terreno3D.celda_de(v.position)):
			pisadas += 1
		jugador.set("vida", 100.0)
		await process_frame
	_ok("17 con fuego en medio, ni lo pisa ni vuelve a prender", not muro.is_empty() and pisadas == 0 and _datos("prende").size() == prendes, "%d casillas ardiendo, %d pisadas" % [muro.size(), pisadas])
	# Rodeada: espera quieta bajo tierra y sigue cuando puede.
	v = await _nueva_una()
	_poner_jugador(_u(Vector2(10.5, 10.5)))
	_fijar(v, Vibora.Estado.SURCO, _u(Vector2(4.5, 10.5)))
	v._t_respeta = 60.0
	var cerco: Dictionary = {}
	var mio: Vector2i = Terreno3D.celda_de(v.position)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if dx != 0 or dy != 0:
				cerco[mio + Vector2i(dx, dy)] = true
	guion.set_process(false)          # solo ella, con el cerco puesto a mano
	var p0: Vector3 = v.position
	var quieta: bool = true
	for _i in range(20):
		v.meta = _u(Vector2(10.5, 10.5))
		v._avanzar_con(cerco)
		quieta = quieta and Terreno3D.celda_de(v.position) == mio and v.bajo_tierra()
		await process_frame
	_ok("17 rodeada espera bajo tierra", quieta and v.atascada, "en %s" % Terreno3D.celda_de(v.position))
	v._t_respeta = 0.0
	guion.set_process(true)
	await _hasta(func() -> bool: return v.position.distance_to(p0) > 1.0, 3.0)
	_ok("17 y sigue en cuanto puede", v.position.distance_to(p0) > 1.0 and not v.atascada)


func _tope_de_zona() -> void:
	for elemento in ["fuego"]:          # solo el fuego deja en el suelo una zona que hace daño
		var v: Node3D = await _nueva_una()
		var medio: Vector3 = _u(BOCA) + Vector3(1.7, 0.0, 0.0)
		_poner_jugador(medio + Vector3(0.0, 0.0, 1.0 * Terreno3D.casilla))
		await _sostener(v, Vibora.Estado.TENDIDA, _u(BOCA), 0.25)
		v._nueva_salida()
		var n: int = _heridas().size()
		_hechizo(elemento, ["linea_z", "linea_z"], Vector3.FORWARD)
		await _sostener(v, Vibora.Estado.TENDIDA, _u(BOCA), 3.0)
		var zona: float = v._zona_dada
		var total: float = 0.0
		for d in _nuevas(n, "zona"):
			total += float(d["dano"])
		_ok("18 la zona de %s le quita como mucho %d en la salida" % [elemento, int(Vibora.TOPE_ZONA)], zona <= Vibora.TOPE_ZONA + 0.01 and total <= Vibora.TOPE_ZONA + 0.01,
				"zona %.1f: %s" % [zona, _resumen(_heridas().slice(n))])


func _recorta() -> void:
	var largo: float = Vibora.LARGO_FRANJA * Terreno3D.casilla
	for caso in ["flecha", "golpe_f", "nada"]:
		var v: Node3D = await _nueva_una()
		var medio: Vector3 = _u(BOCA) + Vector3(largo * 0.5, 0.0, 0.0)
		_poner_jugador(medio + Vector3(0.0, 0.0, (0.7 if caso == "golpe_f" else 2.0) * Terreno3D.casilla))
		await _sostener(v, Vibora.Estado.TENDIDA, _u(BOCA), 0.25)
		v.t = 0.0
		v._nueva_salida()
		var recortes: int = _datos("recorta").size()
		var vida0: float = v.maestra.health
		var t_golpe: float = -1.0
		var ini: float = reloj.t
		if caso == "flecha":
			_hechizo("fuego", ["flecha"], Vector3.FORWARD)
		elif caso == "golpe_f":
			jugador.set("_mirada", Vector3.FORWARD)
			(jugador.get("pj") as Node3D).call("mirar", Vector3.FORWARD, 0.0)
			_tecla(KEY_F, true)
		while v.estado == Vibora.Estado.TENDIDA and reloj.t - ini < 5.0:
			await process_frame
			if t_golpe < 0.0 and v.maestra.health < vida0:
				t_golpe = reloj.t
		_tecla(KEY_F, false)
		if caso == "nada":
			_ok("19 sin golpe sigue tendida %.1f s" % Vibora.T_TENDIDA, absf(reloj.t - ini - Vibora.T_TENDIDA) < 0.12 and _datos("recorta").size() == recortes, "%.2f s" % (reloj.t - ini))
		else:
			_ok("19 %s a la tendida: se entierra a los %.1f s" % [caso, Vibora.T_REACCION], v.estado == Vibora.Estado.SE_ENTIERRA and t_golpe >= 0.0
					and absf(reloj.t - t_golpe - Vibora.T_REACCION) < 0.1 and _datos("recorta").size() == recortes + 1, "%.2f s" % (reloj.t - t_golpe))
			await avanzar_s(0.5)
			_ok("19 y bajo tierra ya no arde (%s)" % caso, v.bajo_tierra() and v.maestra.quemando == 0.0, "quemando %.1f" % v.maestra.quemando)
	# Ardiendo: igual, y además se apaga.
	var v2: Node3D = await _nueva_una()
	_poner_jugador(_u(Vector2(9.5, 12.5)))
	await _sacar_ardiendo(v2, _u(BOCA))
	await avanzar_s(0.3)
	var punto: Vector3 = v2.partes[0].position          # la boca del agujero: la única que no se mueve
	_poner_jugador(punto + Vector3(0.0, 0.0, 1.0 * Terreno3D.casilla))
	var remates: int = _datos("remate").size()
	var vida1: float = v2.maestra.health
	_hechizo("agua", ["flecha"], Vector3.FORWARD)
	var t1: float = -1.0
	var ini2: float = reloj.t
	while v2.estado == Vibora.Estado.ARDIENDO and reloj.t - ini2 < 4.0:
		await process_frame
		if t1 < 0.0 and _datos("remate").size() > remates:
			t1 = reloj.t
	_ok("19 ardiendo y golpeada: se entierra a los %.1f s y se apaga" % Vibora.T_REACCION, v2.estado == Vibora.Estado.SE_ENTIERRA and t1 >= 0.0 and absf(reloj.t - t1 - Vibora.T_REACCION) < 0.1
			and v2.maestra.health < vida1 and v2.maestra.quemando == 0.0, "%.2f s, vida %.1f" % [reloj.t - t1, v2.maestra.health])
	_ok("20 la víbora tiene 80 de vida", Vibora.VIDA == 80.0)

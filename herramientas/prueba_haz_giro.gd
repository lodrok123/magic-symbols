extends "res://herramientas/prueba_tapadera_calor.gd"
## 30/12/2026 · EL CHORRO QUE GIRA (`Hechizo.HAZ_GIRA`): el chorro sostenido gira hacia el ratón a `HAZ_GIRO_GRADOS_S`, por el camino real de teclas y ratón en PtEscudos.
## Comprueba el giro, los trazos de barrido y que lo que ya no toca no sigue recibiendo nada.
## Sin ventana: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_haz_giro.gd

const YO := Vector2i(9, 40)

## Apunta el calor y el agua que le llegan.
class Diana extends Reactivo3D:
	var calor: float = 0.0
	var agua: float = 0.0
	func calentar(segundos: float, _elemento: String) -> void:
		calor += segundos
	func llenar_chorro(segundos: float, _elemento: String) -> void:
		agua += segundos


var _dianas: Array = []


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_SALA, true)
	if maqueta == null or lanzador == null:
		return
	_ok("0 de serie apagado, 90 grados por segundo y barrido cada 8", not Hechizo.HAZ_GIRA and is_equal_approx(Hechizo.HAZ_GIRO_GRADOS_S, 90.0) and is_equal_approx(Hechizo.HAZ_GIRO_TRAZO_GRADOS, 8.0))
	_ok("0 el chorro corto y el mantenido vienen de serie", Hechizo.HAZ_CORTO and Hechizo.HAZ_MANTENIDO)
	var paso_antes: float = Hechizo.HAZ_SOSTENIDO_PASO_S
	await _apagado()
	Hechizo.HAZ_GIRA = true
	await _giro()
	await _barrido()
	await _fuera()
	await _ritmo()
	await _agua_y_tierra()
	await _rebote()
	await _escudo()
	Hechizo.HAZ_GIRA = false
	Hechizo.HAZ_SOSTENIDO_PASO_S = paso_antes
	if _dichos < 27:
		_ok("la prueba ha llegado al final", false, "solo %d comprobaciones" % _dichos)


## Deja a la jugadora en su casilla, sin goblins ni dianas.
func _limpio() -> void:
	_tecla(KEY_1, false)
	await avanzar_s(0.5)
	await _retirar_goblins()
	for d in _dianas:
		if is_instance_valid(d):
			(d as Node).queue_free()
	_dianas.clear()
	for z in lanzador._zonas_v2.duplicate():
		if is_instance_valid(z):
			(z as Node).queue_free()
	colocar_jugador(YO)
	await avanzar_s(1.0)


func _diana(casilla: Vector2i) -> Diana:
	var d := Diana.new()
	d.preparar("brasero", casilla, "", maqueta.get("_fx") as Vfx3D, null)
	d.position = Terreno3D.centro_de(casilla, Terreno3D.y_pies(casilla))
	maqueta.add_child(d)
	_dianas.append(d)
	return d


func _monigote(casilla: Vector2i) -> Combate3D:
	var g: Combate3D = _goblin("madera", casilla)
	g.escudo.queue_free()
	g.escudo = null
	g.defensa = 0.0
	return g


## El punto del suelo a `casillas` de la jugadora, a `grados` hacia la derecha (este) desde el norte.
func _punto(grados: float, casillas: float = 2.0) -> Vector3:
	# Sosteniendo se cuenta desde donde sale el chorro (al empezar, la jugadora retrocede un poco).
	var yo: Vector3 = lanzador._haz_sost["origen"] if _sosteniendo() else (jugador as Node3D).position
	return yo + Vector3(0.0, 0.0, -casillas * Terreno3D.casilla).rotated(Vector3.UP, -deg_to_rad(grados))


func _grados() -> float:
	var d: Vector3 = lanzador._haz_sost["dir"]
	return rad_to_deg(atan2(d.x, -d.z))


func _sosteniendo() -> bool:
	return not lanzador._haz_sost.is_empty() and bool(lanzador._haz_sost["activo"])


## Apunta a `grados`, mantiene la 1 y espera a que el chorro esté sostenido.
func _mantener(elemento: String, grados: float = 0.0, mas: Array = []) -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.place_sigil("linea_x")
	for g in mas:
		Repertoire.unlock_sigil(Sigils.repertorio_de(String(g)))
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	_raton(_punto(grados))
	await avanzar(2)
	_tecla(KEY_1, true)
	var n: int = 0
	while not _sosteniendo() and n < 120:
		await process_frame
		n += 1
	return _sosteniendo()


func _soltar_tecla() -> void:
	_tecla(KEY_1, false)
	await avanzar(3)


func _apagado() -> void:
	await _limpio()
	var bien: bool = await _mantener("fuego")
	var antes: Vector3 = lanzador._haz_sost.get("dir", Vector3.ZERO)
	var mirada: Vector3 = jugador.call("mirada")
	var origen: Vector3 = lanzador._haz_sost.get("origen", Vector3.ZERO)
	_raton(_punto(90.0))
	await avanzar_s(1.0)
	_ok("1 apagado, el origen no se mueve nada", _sosteniendo() and (lanzador._haz_sost["origen"] as Vector3) == origen)
	_ok("1 apagado, mover el ratón no cambia la dirección ni la mirada", bien and _sosteniendo() and (lanzador._haz_sost["dir"] as Vector3).is_equal_approx(antes) and (jugador.call("mirada") as Vector3).is_equal_approx(mirada),
		"%s → %s" % [antes, lanzador._haz_sost.get("dir")])
	await _soltar_tecla()


func _giro() -> void:
	await _limpio()
	var bien: bool = await _mantener("fuego")
	var origen: Vector3 = lanzador._haz_sost.get("origen", Vector3.ZERO)
	var g0: float = _grados()
	var medidas: Array = []
	var mira_igual: bool = true
	var peor: float = 0.0
	for i in 45:
		_raton(_punto(90.0))          # cada fotograma: la cámara se mueve un poco al lanzar y el punto de pantalla se quedaría atrás
		await process_frame
		if not _sosteniendo():
			break
		medidas.append(_grados())
		var esperado: float = minf(g0 + 3.0 * float(i + 1), 90.0)
		peor = maxf(peor, absf(_grados() - esperado))
		mira_igual = mira_igual and (jugador.call("mirada") as Vector3).angle_to(lanzador._haz_sost["dir"]) < 0.01
	_ok("2 gira hacia el ratón a 90 grados por segundo, con un fotograma de margen", bien and medidas.size() == 45 and peor <= 3.1, "peor desvío %.1f°, a los 0,5 s %.1f°" % [peor, float(medidas[14]) if medidas.size() > 14 else -1.0])
	_ok("2 y se para al llegar", not medidas.is_empty() and absf(float(medidas.back()) - 90.0) < 1.0 and absf(float(medidas[-8]) - float(medidas.back())) < 0.01, "%.2f°" % float(medidas.back()))
	_ok("2 la jugadora mira hacia donde sale", mira_igual)
	# Vuelta a 0, ya sin retroceso: el origen la acompaña.
	var brazos: Array = []
	var desvio: float = 0.0
	for i in 40:
		_raton(_punto(0.0))
		await process_frame
		if not _sosteniendo():
			break
		var brazo: Vector3 = (lanzador._haz_sost["origen"] as Vector3) - (jugador as Node3D).position
		brazo.y = 0.0
		brazos.append(brazo.length())
		desvio = maxf(desvio, rad_to_deg(brazo.angle_to(lanzador._haz_sost["dir"])))
	_ok("2 el origen la acompaña: a la misma distancia y delante, hacia donde sale", brazos.size() == 40 and float(brazos.min()) > 0.05 and float(brazos.max()) - float(brazos.min()) <= 0.02 and desvio <= 2.0,
		"distancia %.3f a %.3f u, desvío %.1f°, origen de partida %s" % [brazos.min() if not brazos.is_empty() else -1.0, brazos.max() if not brazos.is_empty() else -1.0, desvio, origen])
	await _soltar_tecla()
	_ok("2 al soltar se corta", lanzador._haz_sost.is_empty())
	await _limpio()
	await _mantener("fuego")
	_raton(_punto(-135.0))
	await avanzar(10)
	_ok("3 por el lado corto: a -135 grados va por la izquierda", _sosteniendo() and _grados() < -20.0 and _grados() > -45.0, "%.1f°" % _grados())
	await _soltar_tecla()


## Con un paso cada segundo, de 0 a 90 grados solo un barrido puede alcanzar lo que está a 45.
func _barrido() -> void:
	await _limpio()
	Hechizo.HAZ_SOSTENIDO_PASO_S = 1.0
	var enmedio: Combate3D = _monigote(YO + Vector2i(1, -1))
	await avanzar_s(0.8)
	var vida: float = enmedio.health
	var bien: bool = await _mantener("agua")
	var antes: float = enmedio.health
	_raton(_punto(90.0))
	await avanzar(25)
	_ok("4 barriendo 90 grados toca al que está entre dos pasos", bien and antes == vida and enmedio.health < vida, "%.1f → %.1f (al nacer %.1f)" % [vida, enmedio.health, antes])
	Hechizo.HAZ_SOSTENIDO_PASO_S = 0.25
	await _soltar_tecla()


func _fuera() -> void:
	await _limpio()
	var g: Combate3D = _monigote(YO + Vector2i(0, -2))
	var d: Diana = _diana(YO + Vector2i(0, -1))
	await avanzar_s(0.8)
	var vida: float = g.health
	var bien: bool = await _mantener("agua")
	await avanzar_s(0.3)
	var golpe_y_pulsos: float = vida - g.health
	_raton(_punto(90.0))
	await avanzar_s(1.1)
	var fuera_vida: float = g.health
	var fuera_agua: float = d.agua
	await avanzar_s(0.5)
	_ok("5 lo que queda fuera deja de recibir pulsos", bien and golpe_y_pulsos > 0.0 and is_equal_approx(g.health, fuera_vida), "%.1f → %.1f → %.1f" % [vida, fuera_vida, g.health])
	_ok("5 el agua no sigue llenando lo que ya no toca", fuera_agua > 0.0 and is_equal_approx(d.agua, fuera_agua), "%.2f → %.2f s" % [fuera_agua, d.agua])
	await _soltar_tecla()
	await _limpio()
	d = _diana(YO + Vector2i(0, -1))
	await avanzar_s(0.3)
	await _mantener("fuego")
	await avanzar_s(0.3)
	_raton(_punto(90.0))
	await avanzar_s(1.1)
	var fuera_calor: float = d.calor
	await avanzar_s(0.5)
	_ok("5 ni calentando", fuera_calor > 0.0 and is_equal_approx(d.calor, fuera_calor), "%.2f → %.2f" % [fuera_calor, d.calor])
	await _soltar_tecla()
	# Sale y vuelve: no cobra otra vez el golpe inicial.
	await _limpio()
	g = _monigote(YO + Vector2i(0, -2))
	await avanzar_s(0.8)
	vida = g.health
	await _mantener("agua")
	var primero: float = vida - g.health
	_raton(_punto(90.0))
	await avanzar_s(1.1)
	_raton(_punto(0.0))
	var mayor: float = 0.0
	var previa: float = g.health
	var total: float = 0.0
	for i in 36:
		await process_frame
		mayor = maxf(mayor, previa - g.health)
		total += previa - g.health
		previa = g.health
	var pulso: float = Hechizo.HAZ_DANO_SOSTENIDO_S * Hechizo.HAZ_SOSTENIDO_PASO_S
	print("MEDIDA  golpe inicial %.2f · pulso %.2f · mayor caída al volver %.2f" % [primero, pulso, mayor])
	_ok("6 el golpe inicial no se repite al salir y volver: solo pulsos", primero > pulso + 0.5 and total > 0.0 and mayor <= pulso + 0.01, "golpe %.2f, al volver %.2f en trozos de %.2f como mucho" % [primero, total, mayor])
	await _soltar_tecla()


## Daño por segundo y tinta, quieto y girando dentro del mismo enemigo.
func _ritmo() -> void:
	var res: Array = []
	for girando in [false, true]:
		await _limpio()
		var g: Combate3D = _monigote(YO + Vector2i(0, -1))
		await avanzar_s(0.8)
		await _mantener("agua")
		var vida: float = g.health
		var tinta: float = lanzador.tinta.actual
		for i in 60:
			if girando and i % 12 == 0:
				_raton(_punto(20.0 if (i / 12) % 2 == 0 else -20.0, 1.0))
			await process_frame
		res.append([vida - g.health, tinta - lanzador.tinta.actual, _grados()])
		await _soltar_tecla()
	_ok("7 el daño a uno que sigue dentro es el mismo girando que quieto", float(res[0][0]) > 0.0 and is_equal_approx(float(res[0][0]), float(res[1][0])), "quieto %.2f, girando %.2f" % [res[0][0], res[1][0]])
	_ok("7 la tinta gastada es la misma", float(res[0][1]) > 0.0 and absf(float(res[0][1]) - float(res[1][1])) < 0.01, "quieto %.2f, girando %.2f" % [res[0][1], res[1][1]])


func _agua_y_tierra() -> void:
	await _limpio()
	var g: Combate3D = _monigote(YO + Vector2i(0, -1))
	await avanzar_s(0.8)
	var sitio: Vector3 = g.position
	var bien: bool = await _mantener("tierra")
	await avanzar_s(0.2)
	_ok("8 la tierra empuja a quien toca", bien and g.position.distance_to(sitio) > 0.05, "%.2f u" % g.position.distance_to(sitio))
	var antes: Vector3 = lanzador._haz_sost.get("dir", Vector3.ZERO)
	_raton(_punto(120.0))
	await avanzar_s(1.0)
	_ok("8 la tierra no gira: las púas brotan del suelo", _sosteniendo() and (lanzador._haz_sost["dir"] as Vector3).is_equal_approx(antes), "%s → %s" % [antes, lanzador._haz_sost.get("dir")])
	await _soltar_tecla()


## Con Rebote contra la pared de la izquierda: al girar cambia el tramo doblado y quien deja de estar en él deja de cobrar.
func _rebote() -> void:
	await _limpio()
	colocar_jugador(Vector2i(3, 40))
	var g: Combate3D = _monigote(Vector2i(4, 39))          # solo lo alcanza el tramo que vuelve de la pared, apuntando al noroeste
	await avanzar_s(1.0)
	var vida: float = g.health
	var bien: bool = await _mantener("agua", -60.0, ["rebote"])
	await avanzar_s(0.6)
	var dentro: float = vida - g.health
	var antes: Array = (lanzador._haz_sost.get("celdas_ahora", {}) as Dictionary).keys()
	_ok("9 con Rebote, el tramo doblado toca al de detrás", bien and dentro > 0.0 and antes.has(Vector2i(4, 39)), "%.1f · %s" % [dentro, antes])
	_raton(_punto(-120.0))
	await avanzar_s(0.9)
	var fuera: float = g.health
	await avanzar_s(0.6)
	var luego: Array = (lanzador._haz_sost.get("celdas_ahora", {}) as Dictionary).keys()
	_ok("9 al girar cambia el tramo doblado", _sosteniendo() and not luego.has(Vector2i(4, 39)) and luego.any(func(c: Vector2i) -> bool: return c.x >= 4 and c.y >= 41), str(luego))
	_ok("9 y quien deja de estar en él deja de recibir pulsos", _sosteniendo() and is_equal_approx(g.health, fuera), "%.1f → %.1f" % [fuera, g.health])
	await _soltar_tecla()


## Un goblin con escudo a la derecha: al girar, el chorro le llega por el lado. Con el escudo vuelto hacia el chorro, no cobra.
func _escudo() -> void:
	for de_cara in [false, true]:
		await _limpio()
		var g: Combate3D = _goblin("madera", YO + Vector2i(1, 0))
		g.mirada = Vector3(-1, 0, 0) if de_cara else Vector3(0, 0, 1)
		g.pj.mirar(g.mirada, 1.0)
		await avanzar_s(1.0)
		var vida: float = g.health
		var bien: bool = await _mantener("agua")
		await avanzar_s(0.3)
		var sin_tocar: bool = g.health == vida
		_raton(_punto(90.0))
		await avanzar_s(1.6)
		if de_cara:
			_ok("10 con el escudo vuelto hacia el chorro, no cobra", bien and sin_tocar and g.health == vida and g.escudo != null and g.escudo.bloqueos > 0, "%.1f → %.1f, bloqueos %d" % [vida, g.health, g.escudo.bloqueos if g.escudo != null else -1])
		else:
			_ok("10 tras girar le llega por el lado que no cubre el escudo y cobra", bien and sin_tocar and g.health < vida, "%.1f → %.1f" % [vida, g.health])
		await _soltar_tecla()

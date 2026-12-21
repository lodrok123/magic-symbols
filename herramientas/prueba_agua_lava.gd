extends "res://herramientas/escenario_base.gd"
## EL AGUA LAVA EL VENENO Y LA BABA (regla de Pablo, 2/12/2026). Sin ventana: `--headless --fixed-fps 30`.
##   1 · SUELO: la casilla PEGAJOSA (tarro de baba) deja de serlo cuando le llega agua (queda mojada, factor de velocidad otra vez 1) y el resto de transiciones del agua sigue igual.
##   2 · JUGADORA: `lavar_veneno()` y las vías por las que queda mojada (`aplicar_estado("agua")`, pisar una casilla `mojada`, nadar) quitan el veneno de ambiente y las pilas del chamán;
##       sin agua, o con otro elemento, el veneno sigue. El rótulo «Lavado» sale solo cuando de verdad se quitó algo.
##   3 · ENEMIGOS: un golpe de agua que los moja les quita `envenenado`; el fuego, el hielo o no pasar nada, no.
##   4 · INTEGRACIÓN: baba en una casilla + un hechizo de agua real encima = casilla sin baba.
## Las constantes AGUA_LAVA_VENENO / LAVA_PISAR_MOJADO son `const`: no se pueden poner a false desde aquí, así que el caso «con la constante apagada no lava» NO se prueba (ver informe).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_agua_lava.gd
## o, desde la raíz del repo:  tools\prueba_una.cmd prueba_agua_lava


func _etiquetas(texto: String) -> int:
	var n: int = 0
	for l in maqueta.find_children("*", "Label3D", true, false):
		if (l as Label3D).text == texto:
			n += 1
	return n


func _initialize() -> void:
	await process_frame
	await _escenario()
	print("TOTAL DE FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _escenario() -> void:
	_suelo()
	Flags.nuevo()
	Estado.nuevo()
	await cargar()
	if maqueta == null or jugador == null or lanzador == null:
		return
	await _jugadora()
	_enemigos()
	await _integracion()
	await _agua_simulada()


# ---------------------------------------------------------------------------------------------------------------------
#  5 · AGUA SIMULADA (playtest de Pablo, 2/12: «no he conseguido quitarme el veneno pisando agua»). El agua de los hechizos vive en `AguaSim3D`
#      y no pone el estado `mojada` de la casilla: hay que lavar también con ella, a la jugadora y a la baba.
# ---------------------------------------------------------------------------------------------------------------------

func _agua_simulada() -> void:
	print("--- 5 · agua simulada")
	var j: Jugador3D = jugador as Jugador3D
	var sim: AguaSim3D = Terreno3D.agua_sim
	_ok("5.0 el nivel tiene simulación de agua", sim != null)
	if sim == null:
		return
	# La casilla de la sección 4 quedó mojada por su hechizo: se busca una SECA de verdad (ni agua, ni simulación mojada) para que el antes sea limpio.
	var c: Vector2i = celda_jugador()
	for cand in [Vector2i(12, 4), Vector2i(10, 10), Vector2i(8, 8), Vector2i(20, 20), Vector2i(14, 12), Vector2i(4, 4)]:
		if Terreno3D.en_mapa(cand) and not Terreno3D.bloqueada(cand) and not Terreno3D.es_agua(cand) and not sim.casilla_mojada(cand) and not Terreno3D.estados.tiene(cand, "mojada"):
			c = cand
			break
	colocar_jugador(c)
	await avanzar(5)
	c = celda_jugador()
	_limpia_j(j, c)
	await avanzar(3)
	_ok("5.1 antes de echar agua: ni estado mojada, ni agua, ni simulación mojada", not j.esta_mojada() and not j.pisa_agua() and not sim.casilla_mojada(c), "celda %s" % str(c))
	j.envenenar(2.0, 30.0)
	j.envenenar_pila()
	Terreno3D.estados.poner(c, "pegajosa", true, 1.0, 30.0)
	await avanzar(10)
	_ok("5.2 sin agua, el veneno y la baba siguen", j.tiene_estado("veneno") and j.pilas_veneno() == 1 and Terreno3D.estados.tiene(c, "pegajosa"))
	sim.anadir(j.position, 0.3, 0.6)                  # un charco de hechizo a sus pies, por la misma puerta que usan los hechizos de agua
	await avanzar(10)
	_ok("5.3 la simulación ve agua bajo ella y NO hay estado `mojada` (el caso del playtest)", sim.casilla_mojada(c) and not Terreno3D.estados.tiene(c, "mojada"),
			"sim mojada=%s prof=%.3f estado mojada=%s" % [str(sim.casilla_mojada(c)), sim.profundidad_casilla(c), str(Terreno3D.estados.tiene(c, "mojada"))])
	_ok("5.4 pisa_agua lo reconoce", j.pisa_agua())
	_ok("5.5 el agua simulada le quita el veneno de ambiente y las pilas", not j.tiene_estado("veneno") and j.pilas_veneno() == 0, "t=%.2f pilas=%d" % [j._veneno_t, j.pilas_veneno()])
	_ok("5.6 el agua simulada lava la baba de la casilla", not Terreno3D.estados.tiene(c, "pegajosa"))
	await _muro_de_agua()


# ---------------------------------------------------------------------------------------------------------------------
#  6 · MURO DE AGUA (segundo playtest de Pablo, 2/12, con vídeo: envenenada «Veneno x3», lanza el muro de agua de la página 3 y se pega a él; no se lava).
#      El muro es agua de pie (SolidezV2 con elemento agua): no moja el suelo de al lado. Tocarlo tiene que lavar. Se lanza el hechizo REAL.
# ---------------------------------------------------------------------------------------------------------------------

func _muros_agua() -> Array:
	var r: Array = []
	for s in (lanzador as Lanzador3D)._solideces_v2:
		if is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and (s as Lanzador3D.SolidezV2).elemento == "agua":
			r.append(s)
	return r


func _muro_de_agua() -> void:
	print("--- 6 · muro de agua")
	var j: Jugador3D = jugador as Jugador3D
	var sim: AguaSim3D = Terreno3D.agua_sim
	var c := Vector2i(20, 20)
	for cand in [Vector2i(20, 20), Vector2i(14, 12), Vector2i(4, 4), Vector2i(12, 4), Vector2i(8, 8)]:
		if Terreno3D.en_mapa(cand) and not Terreno3D.bloqueada(cand) and not Terreno3D.es_agua(cand) and not sim.casilla_mojada(cand) and not Terreno3D.estados.tiene(cand, "mojada"):
			c = cand
			break
	colocar_jugador(c)
	await avanzar(5)
	c = celda_jugador()
	_limpia_j(j, c)
	_ok("6.0 arranca seca y sin muros de agua", not j.pisa_agua() and not j.esta_mojada() and _muros_agua().is_empty(), "celda %s" % str(c))
	j.envenenar_pila()
	j.envenenar_pila()
	j.envenenar_pila()
	j.envenenar(2.0, 60.0)
	await avanzar(10)
	_ok("6.1 envenenada x3 y de ambiente, sin muro: sigue", j.pilas_veneno() == 3 and j.tiene_estado("veneno"))
	# El muro de la página 3 de la sala del chamán: agua + línea vertical ×2 + altura ×3 (sin «posición»: nace delante de ella).
	var receta: Array = ["linea_z", "linea_z", "altura", "altura", "altura"]
	var salio: bool = lanzar("agua", receta, Vector3(1, 0, 0))
	if salio:
		await avanzar_s(1.5)
	if _muros_agua().is_empty():
		_aviso("6.2 el muro por geometría no dejó solidez en este nivel", "se prueba con el glifo barrera")
		receta = ["barrera", "linea_z", "altura", "altura"]
		salio = lanzar("agua", receta, Vector3(1, 0, 0))
		await avanzar_s(1.5)
	var muros: Array = _muros_agua()
	_ok("6.3 el hechizo real levanta un muro de agua (SolidezV2 de agua)", salio and not muros.is_empty(), "receta %s" % str(receta))
	if muros.is_empty():
		return
	var celdas: Array = (muros[0] as Lanzador3D.SolidezV2).celdas.keys()
	var cj: Vector2i = celda_jugador()
	var pegada: bool = false
	for m in celdas:
		if maxi(absi((m as Vector2i).x - cj.x), absi((m as Vector2i).y - cj.y)) <= 1:
			pegada = true
	_aviso("6.4 dónde quedó el muro", "jugadora en %s, muro en %s, pegada=%s, estado mojada bajo ella=%s, sim mojada=%s" % [str(cj), str(celdas), str(pegada), str(j.esta_mojada()), str(sim.casilla_mojada(cj))])
	if not pegada:                                    # si nació a más de una casilla, se acerca: es lo que hizo Pablo
		var m0: Vector2i = celdas[0]
		for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			if not celdas.has(m0 + d) and not Terreno3D.bloqueada(m0 + d):
				colocar_jugador(m0 + d)
				break
		j.envenenar_pila()
		j.envenenar(2.0, 60.0)
		await avanzar(10)
	_ok("6.5 pegada al muro de agua: pisa_agua lo reconoce", j.pisa_agua(), "jugadora en %s" % str(celda_jugador()))
	_ok("6.6 ... y se le quita el veneno (pilas y ambiente)", j.pilas_veneno() == 0 and not j.tiene_estado("veneno"), "pilas=%d t=%.2f" % [j.pilas_veneno(), j._veneno_t])
	# Negativo: lejos del muro (a más de una casilla) no lava.
	var lejos := Vector2i(-1, -1)
	for cand in [Vector2i(4, 4), Vector2i(12, 4), Vector2i(8, 8), Vector2i(14, 12), Vector2i(20, 20)]:
		var cerca: bool = false
		for m in celdas:
			if maxi(absi((m as Vector2i).x - cand.x), absi((m as Vector2i).y - cand.y)) <= 2:
				cerca = true
		if not cerca and Terreno3D.en_mapa(cand) and not Terreno3D.bloqueada(cand) and not Terreno3D.es_agua(cand) and not sim.casilla_mojada(cand) and not Terreno3D.estados.tiene(cand, "mojada"):
			lejos = cand
			break
	if lejos.x >= 0:
		colocar_jugador(lejos)
		await avanzar(5)
		j.envenenar_pila()
		await avanzar(10)
		_ok("6.7 lejos del muro el veneno sigue", j.pilas_veneno() == 1 and not j.pisa_agua(), "jugadora en %s" % str(celda_jugador()))
	else:
		_aviso("6.7 sin casilla seca lejos del muro", "no se prueba el negativo")


# ---------------------------------------------------------------------------------------------------------------------
#  1 · SUELO
# ---------------------------------------------------------------------------------------------------------------------

func _suelo() -> void:
	print("--- 1 · suelo")
	var e := EstadosSuelo3D.new()
	var c := Vector2i(10, 10)
	e.poner(c, "pegajosa", true)
	_ok("1.1 pegajosa frena a 0,4", is_equal_approx(e.factor_velocidad(c), 0.4))
	var fila: Dictionary = e.fila_para(c, "agua")
	_ok("1.2 la previsión ve la fila «lavado»", String(fila.get("rotulo", "")) == "lavado", str(fila))
	var r: Dictionary = e.aplicar(c, "agua")
	_ok("1.3 agua sobre pegajosa: cambia", bool(r["cambio"]), str(r))
	_ok("1.4 ya no es pegajosa", not e.tiene(c, "pegajosa"))
	_ok("1.5 queda mojada (y no helada)", e.tiene(c, "mojada") and not e.tiene(c, "helada"))
	_ok("1.6 el factor de velocidad vuelve a 1", is_equal_approx(e.factor_velocidad(c), 1.0))
	# Negativos: solo el AGUA lava.
	var d := Vector2i(11, 10)
	e.poner(d, "pegajosa", true)
	e.aplicar(d, "frio")
	_ok("1.7 el frío no lava la baba", e.tiene(d, "pegajosa"))
	e.aplicar(d, "calor")
	_ok("1.8 el calor no lava la baba", e.tiene(d, "pegajosa"))
	e.aplicar(d, "sopla")
	_ok("1.9 el viento no lava la baba", e.tiene(d, "pegajosa"))
	# La baba de una casilla no se contagia a otra: lavar una no toca a su vecina.
	e.poner(Vector2i(12, 10), "pegajosa", true)
	e.aplicar(d, "agua")
	_ok("1.10 lavar una casilla no toca la vecina pegajosa", e.tiene(Vector2i(12, 10), "pegajosa") and not e.tiene(d, "pegajosa"))
	# 7/12 (MS-205): la MANCHA de baba (canal A de la imagen extra, la que pinta el shader del suelo).
	var mb := Vector2i(20, 20)
	var lejos := Vector2i(24, 20)
	_ok("1.11 sin baba no hay mancha", is_zero_approx(e.imagen_extra().get_pixelv(mb).a))
	e.poner(mb, "pegajosa", true)
	var a0: float = e.imagen_extra().get_pixelv(mb).a
	e.avanzar(float(EstadosSuelo3D.SUBE["pegajosa"]) / 2.0)
	var a_mitad: float = e.imagen_extra().get_pixelv(mb).a
	e.avanzar(float(EstadosSuelo3D.SUBE["pegajosa"]) / 2.0 + 0.05)
	var a1: float = e.imagen_extra().get_pixelv(mb).a
	_ok("1.12 al poner pegajosa la mancha aparece con fundido (0 → medio → entera)", a0 < 0.05 and a_mitad > 0.2 and a_mitad < 0.9 and a1 > 0.99, "%.3f → %.3f → %.3f" % [a0, a_mitad, a1])
	_ok("1.13 la mancha es solo de esa casilla", is_zero_approx(e.imagen_extra().get_pixelv(lejos).a))
	e.aplicar(mb, "agua")
	_ok("1.14 lavada con agua, la mancha desaparece", is_zero_approx(e.imagen_extra().get_pixelv(mb).a) and e.tiene(mb, "mojada"), "A %.3f" % e.imagen_extra().get_pixelv(mb).a)
	# Fin del reloj: se apaga en su último SECADO y desaparece al caducar.
	var mr := Vector2i(22, 22)
	e.poner(mr, "pegajosa", true, 1.0, 2.0)
	e.avanzar(1.0)
	var r_llena: float = e.imagen_extra().get_pixelv(mr).a
	e.avanzar(1.0 - float(EstadosSuelo3D.SECADO["pegajosa"]) / 2.0)
	var r_apaga: float = e.imagen_extra().get_pixelv(mr).a
	e.avanzar(float(EstadosSuelo3D.SECADO["pegajosa"]))
	var r_fin: float = e.imagen_extra().get_pixelv(mr).a
	_ok("1.15 al acabar el reloj la mancha se apaga y desaparece", r_llena > 0.99 and r_apaga > 0.05 and r_apaga < 0.95 and is_zero_approx(r_fin) and not e.tiene(mr, "pegajosa"), "%.3f → %.3f → %.3f" % [r_llena, r_apaga, r_fin])

	# Resto de transiciones del agua: igual que antes.
	var s := Vector2i(14, 14)
	e.aplicar(s, "agua")
	_ok("2.1 agua sobre seco = mojada", e.tiene(s, "mojada") and not e.tiene(s, "helada"))
	e.aplicar(s, "agua")
	_ok("2.2 dos aguas NO hielan (21/12/2026): sigue mojada", e.tiene(s, "mojada") and not e.tiene(s, "helada"))
	e.aplicar(s, "frio")
	r = e.aplicar(s, "agua")
	_ok("2.3 agua sobre helada: nada", not bool(r["cambio"]) and e.tiene(s, "helada"))
	var q := Vector2i(15, 14)
	e.poner(q, "quemada", true)
	r = e.aplicar(q, "agua")
	_ok("2.4 agua sobre quemada = mojada + vapor, con efecto vapor", e.tiene(q, "mojada") and e.tiene(q, "vapor") and String(r["efecto"]) == "vapor" and e.tiene(q, "quemada"), str(r))
	# Pegajosa + helada: «ya helada: nada» manda (la baba bajo el hielo no se lava).
	var h := Vector2i(16, 14)
	e.poner(h, "helada", true)
	e.poner(h, "pegajosa", true)
	r = e.aplicar(h, "agua")
	_ok("2.5 pegajosa y helada + agua: nada (sigue como antes)", not bool(r["cambio"]) and e.tiene(h, "helada") and e.tiene(h, "pegajosa"), str(r))
	# Pegajosa + mojada: la primera agua es el lavado (se queda mojada, NO se hiela).
	var m := Vector2i(17, 14)
	e.poner(m, "mojada", true)
	e.poner(m, "pegajosa", true)
	e.aplicar(m, "agua")
	_ok("2.6 pegajosa y mojada + agua: se lava y sigue mojada", e.tiene(m, "mojada") and not e.tiene(m, "pegajosa") and not e.tiene(m, "helada"))
	e.aplicar(m, "agua")
	_ok("2.7 ... y la agua siguiente ya NO hiela (21/12/2026): sigue mojada", e.tiene(m, "mojada") and not e.tiene(m, "helada"))
	# El rótulo y el resto de filas con «sin pegajosa» no cambian.
	_ok("2.8 sin baba, la fila de agua sobre seco es la de siempre", String(e.fila_para(Vector2i(2, 2), "agua").get("rotulo", "")) == "")


# ---------------------------------------------------------------------------------------------------------------------
#  2 · JUGADORA
# ---------------------------------------------------------------------------------------------------------------------

func _limpia_j(j: Jugador3D, c: Vector2i) -> void:
	j.curar_estado("veneno")
	j._veneno_t = 0.0
	j._pilas_veneno.clear()
	j.vida = 100.0
	j._t_inv = 0.0
	j._t_ultimo_lavado = -10.0
	j._t_est_vel = 0.0
	Terreno3D.estados.poner(c, "mojada", false)


func _jugadora() -> void:
	print("--- 2 · jugadora")
	var j: Jugador3D = jugador as Jugador3D
	var c := Vector2i(12, 4)
	for cand in [Vector2i(12, 4), Vector2i(10, 10), Vector2i(8, 8), Vector2i(20, 20)]:
		if not Terreno3D.bloqueada(cand) and not Terreno3D.es_agua(cand):
			c = cand
			break
	colocar_jugador(c)
	await avanzar(5)
	c = celda_jugador()
	_limpia_j(j, c)
	_ok("2.0 arrancamos sin veneno, seca y sin nadar", not j.tiene_estado("veneno") and not j.esta_mojada() and not j.nadando, "celda %s" % str(c))

	# lavar_veneno a pelo
	_ok("2.1 lavar sin veneno devuelve false", not j.lavar_veneno())
	j.envenenar(2.0, 30.0)
	_ok("2.2 envenenada de ambiente", j.tiene_estado("veneno"))
	_ok("2.3 lavar_veneno quita el de ambiente y devuelve true", j.lavar_veneno() and not j.tiene_estado("veneno") and j._veneno_dps == 0.0)
	_ok("2.4 lavar otra vez ya no tiene nada: false", not j.lavar_veneno())
	j.envenenar_pila()
	j.envenenar_pila()
	_ok("2.5 dos pilas", j.pilas_veneno() == 2)
	_ok("2.6 lavar_veneno quita las pilas", j.lavar_veneno() and j.pilas_veneno() == 0 and not j.tiene_estado("veneno"))
	j.envenenar(2.0, 30.0)
	j.envenenar_pila()
	_ok("2.7 ambiente + pila: se quitan las dos", j.lavar_veneno() and not j.tiene_estado("veneno") and j.pilas_veneno() == 0)

	# Vía (a): aplicar_estado("agua")
	_limpia_j(j, c)
	j.envenenar(2.0, 30.0)
	j.envenenar_pila()
	var rotulos_antes: int = _etiquetas("Lavado")
	var nombre: String = j.aplicar_estado("agua", 3.0)
	_ok("2.8 aplicar_estado(agua) devuelve «mojada» y limpia ambiente y pilas", nombre == "mojada" and not j.tiene_estado("veneno") and j.pilas_veneno() == 0, nombre)
	_ok("2.9 sale un rótulo «Lavado» (uno solo)", _etiquetas("Lavado") == rotulos_antes + 1, "%d -> %d" % [rotulos_antes, _etiquetas("Lavado")])
	nombre = j.aplicar_estado("agua", 3.0)
	_ok("2.10 un agua más sin veneno no saca otro rótulo", _etiquetas("Lavado") == rotulos_antes + 1, "%d" % _etiquetas("Lavado"))
	j._t_est_vel = 0.0                                  # que lo lento de «mojada» no ensucie los casos siguientes
	# Negativos: otros elementos y el paso del tiempo no lavan.
	_limpia_j(j, c)
	j.envenenar(2.0, 30.0)
	j.envenenar_pila()
	for el in ["hielo", "fuego", "rayo", "tierra", "viento"]:
		j.aplicar_estado(el, 1.0)
	j._t_est_vel = 0.0
	_ok("2.11hielo, fuego, rayo, tierra y viento no lavan", j.tiene_estado("veneno") and j._veneno_t > 0.0 and j.pilas_veneno() == 1)
	await avanzar_s(1.0)
	_ok("2.12 pasar un segundo en seco sigue envenenada", j._veneno_t > 0.0 and j.pilas_veneno() == 1, "t=%.2f pilas=%d" % [j._veneno_t, j.pilas_veneno()])

	# Vía (b): pisar una casilla mojada
	_limpia_j(j, c)
	j.envenenar(2.0, 30.0)
	j.envenenar_pila()
	Terreno3D.estados.poner(c, "mojada", true)
	await avanzar(3)
	_ok("2.13 pisar una casilla mojada limpia (ambiente y pilas)", not j.tiene_estado("veneno") and j.pilas_veneno() == 0, "t=%.2f pilas=%d" % [j._veneno_t, j.pilas_veneno()])
	_ok("2.14 con rótulo", _etiquetas("Lavado") >= 1)
	# Seguir en la casilla mojada: un veneno nuevo se vuelve a lavar (el agua sigue ahí).
	j.envenenar(2.0, 30.0)
	await avanzar(3)
	_ok("2.15 sigue mojada: otro veneno se lava también", not j.tiene_estado("veneno"))
	# Sin pisar mojado, no.
	_limpia_j(j, c)
	await avanzar(2)
	j.envenenar(2.0, 30.0)
	await avanzar(5)
	_ok("2.16 casilla seca: el veneno sigue", j.tiene_estado("veneno"))

	# Vía (c): nadar (se fuerza la bandera: el nado real exige agua profunda en el mapa)
	_limpia_j(j, c)
	j.envenenar(2.0, 30.0)
	j.nadando = true
	await avanzar(2)
	_ok("2.17 nadando limpia el veneno", not j.tiene_estado("veneno"), "nadando=%s t=%.2f" % [str(j.nadando), j._veneno_t])
	j.nadando = false
	_limpia_j(j, c)

	# Una nube/zona fija vuelve a envenenar: se comprueba la vía directa (envenenar tras lavar).
	j.envenenar(2.0, 30.0)
	j.aplicar_estado("agua", 3.0)
	j.envenenar(2.0, 30.0)
	_ok("2.18 envenenar DESPUÉS de mojarse vuelve a envenenar (la zona fija manda)", j.tiene_estado("veneno"))
	_limpia_j(j, c)


# ---------------------------------------------------------------------------------------------------------------------
#  3 · ENEMIGOS
# ---------------------------------------------------------------------------------------------------------------------

func _enemigo() -> Combate3D:
	var modelo := Pj3D.new()
	modelo.position = Vector3(12 * 2.3, 2.3 * 0.45, 12 * 2.3)
	maqueta.add_child(modelo)
	var g: Combate3D = Combate3D.equipar(modelo, maqueta as Node3D, jugador as Jugador3D, null)
	g.set_physics_process(false)
	g.altura = 0.85
	g.health = 1000.0
	g.vida_max = 1000.0
	g.debil = ""
	g.resiste = ""
	return g


func _golpe(g: Combate3D, fichero: String) -> void:
	g.on_spell_hit(load("res://nucleo/%s_rune.tres" % fichero) as RuneData, Vector3(1, 0, 0))


func _enemigos() -> void:
	print("--- 3 · enemigos")
	var g: Combate3D = _enemigo()
	g.envenenar(3.0, 8.0)
	_ok("3.0 envenenado", g.envenenado > 0.0 and g._dps_veneno > 0.0)
	_golpe(g, "water")
	_ok("3.1 un golpe de agua lo moja", g.mojado > 0.0, "mojado=%.2f" % g.mojado)
	_ok("3.2 y le quita el veneno (tiempo, dps y pulso)", g.envenenado == 0.0 and g._dps_veneno == 0.0 and g._tick_veneno == 0.0)

	var h: Combate3D = _enemigo()
	h.envenenar(3.0, 8.0)
	_golpe(h, "fire")
	_ok("3.3 el fuego no lava (sigue envenenado)", h.envenenado > 0.0)
	h.envenenar(3.0, 8.0)
	_golpe(h, "ice")
	_ok("3.4 el hielo no lava", h.envenenado > 0.0)
	_golpe(h, "lightning")
	_ok("3.5 el rayo no lava", h.envenenado > 0.0)
	_golpe(h, "earth")
	_ok("3.6 la tierra no lava", h.envenenado > 0.0)
	_ok("3.7 sin golpe de agua no se moja", h.mojado <= 0.0)

	# Ya mojado y envenenado después: el agua siguiente lo vuelve a lavar; un golpe sin agua no.
	var k: Combate3D = _enemigo()
	_golpe(k, "water")
	k.envenenar(3.0, 8.0)
	_ok("3.8 mojado y envenenado después: sigue envenenado (solo lava el golpe)", k.envenenado > 0.0 and k.mojado > 0.0)
	_golpe(k, "water")
	_ok("3.9 otra agua encima lo lava", k.envenenado == 0.0)
	_ok("3.10 lavar_veneno de un sano devuelve false", not k.lavar_veneno())
	for x in [g, h, k]:
		(x as Combate3D).queue_free()


# ---------------------------------------------------------------------------------------------------------------------
#  4 · INTEGRACIÓN (hechizo de agua real sobre una casilla pegajosa)
# ---------------------------------------------------------------------------------------------------------------------

func _integracion() -> void:
	print("--- 4 · integración")
	var j: Jugador3D = jugador as Jugador3D
	var desde := Vector2i(9, 24)         # hierba abierta del Bosque, lejos de agua y de muros (la misma que usa escenario_agua_estanque)
	var meta := Vector2i(6, 24)
	_ok("4.0 la zona es hierba libre", not Terreno3D.es_agua(meta) and not Terreno3D.bloqueada(meta) and not Terreno3D.es_agua(desde))
	_limpia_j(j, desde)
	Terreno3D.estados.poner(meta, "pegajosa", true, 1.0, 30.0)
	_ok("4.1 la casilla de destino es pegajosa", Terreno3D.estados.tiene(meta, "pegajosa"), "%s -> %s" % [str(desde), str(meta)])
	# 4a · el hechizo de agua real en vuelo (informativo): en headless el impacto del VFX no siempre llega a `aplicar_accion`, así que solo se mide y se cuenta.
	var salio: bool = lanzar_a_celda("agua", ["flecha"], meta, desde)
	_ok("4.2 sale el hechizo de agua", salio)
	await avanzar_s(4.0)
	_aviso("4.3 el hechizo real en vuelo", "baba aún en la casilla=%s, estados mojada en la casilla=%s, sim mojada=%s" % [str(Terreno3D.estados.tiene(meta, "pegajosa")), str(Terreno3D.estados.tiene(meta, "mojada")), str(Terreno3D.agua_sim.casilla_mojada(meta))])
	# 4b · el punto único por el que todo impacto de agua llega al suelo (`Lanzador3D.al_impactar` → `Mundo3D.aplicar_accion`), con la baba de un tarro de verdad.
	Terreno3D.estados.poner(meta, "mojada", false)
	var casillas: int = Lanzables._baba(meta, 30.0)
	_ok("4.4 el tarro de baba deja la casilla y sus vecinas pegajosas", casillas >= 3 and Terreno3D.estados.tiene(meta, "pegajosa"), "%d casillas" % casillas)
	_ok("4.5 sobre la baba la jugadora va a ×0,4 si la pisa (factor del suelo)", is_equal_approx(Terreno3D.estados.factor_velocidad(meta), 0.4))
	Mundo3D.aplicar_accion(AccionElemental.nueva("agua", Terreno3D.centro_de(meta, 0.0)))
	_ok("4.6 un impacto de agua en la casilla la deja SIN baba", not Terreno3D.estados.tiene(meta, "pegajosa"), "clase %s" % ReaccionesSuelo3D.clase_de(meta))
	_ok("4.7 y mojada", Terreno3D.estados.tiene(meta, "mojada"))
	_ok("4.8 su factor de velocidad vuelve a 1", is_equal_approx(Terreno3D.estados.factor_velocidad(meta), 1.0))
	var vecina := meta + Vector2i(1, 0)
	_ok("4.9 la vecina (un impacto sin radio solo toca una casilla) sigue pegajosa", Terreno3D.estados.tiene(vecina, "pegajosa"))
	# 4c · la jugadora envenenada pisando esa casilla recién mojada se lava sola (camino completo: baba → agua → casilla mojada → veneno fuera).
	colocar_jugador(meta)
	j.envenenar(2.0, 30.0)
	await avanzar(4)
	_ok("4.10 la jugadora envenenada que pisa la casilla mojada se lava", not j.tiene_estado("veneno"))
	_aviso("4.11 ¿el propio hechizo de agua mojó a la jugadora?", "esta_mojada tras el vuelo en su casilla de salida: %s" % str(Terreno3D.estados.tiene(desde, "mojada")))
	# 4d (7/12, MS-205) · la MANCHA de baba en el mundo: un tarro de verdad en una casilla seca (lejos del agua que dejó el vuelo de 4a, que lavaría la baba mientras se espera
	# el fundido), la mancha en el canal A de la imagen que lee el suelo, y un impacto de agua que la quita solo de esa casilla.
	var seca := Vector2i(-1, -1)
	for dx in range(3, 12):
		var cand := Vector2i(meta.x + dx, meta.y + 3)
		var libre: bool = true
		for d4 in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var cc: Vector2i = cand + (d4 as Vector2i)
			if not Terreno3D.en_mapa(cc) or Terreno3D.es_agua(cc) or Terreno3D.bloqueada(cc) or Terreno3D.agua_sim.casilla_mojada(cc) or Terreno3D.estados.tiene(cc, "mojada"):
				libre = false
		if libre:
			seca = cand
			break
	_ok("4.12 hay una casilla seca con sus cuatro vecinas libres para la mancha", seca.x >= 0)
	if seca.x < 0:
		return
	var vec_b := seca + Vector2i(1, 0)
	Lanzables._baba(seca, 30.0)
	await avanzar_s(float(EstadosSuelo3D.SUBE["pegajosa"]) + 0.1)
	var ex: Image = Terreno3D.estados.imagen_extra()
	_ok("4.13 la mancha de baba se ve en la casilla y en la vecina (canal A de la imagen que lee el suelo)", ex.get_pixelv(seca).a > 0.99 and ex.get_pixelv(vec_b).a > 0.99 and Mundo3D.textura_estados_extra() == Terreno3D.estados.textura_extra(), "%s · A %.3f · %.3f" % [str(seca), ex.get_pixelv(seca).a, ex.get_pixelv(vec_b).a])
	Mundo3D.aplicar_accion(AccionElemental.nueva("agua", Terreno3D.centro_de(seca, 0.0)))
	ex = Terreno3D.estados.imagen_extra()
	_ok("4.14 lavada con agua, la mancha desaparece de esa casilla y la vecina la conserva", is_zero_approx(ex.get_pixelv(seca).a) and not Terreno3D.estados.tiene(seca, "pegajosa") and ex.get_pixelv(vec_b).a > 0.99, "A %.3f · %.3f" % [ex.get_pixelv(seca).a, ex.get_pixelv(vec_b).a])

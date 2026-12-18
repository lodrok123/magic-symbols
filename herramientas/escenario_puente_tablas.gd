extends "res://herramientas/escenario_base.gd"
## 15/12/2026 · Puente de tablas: cuelga en seco, hace rampa a medio llenar, se pisa lleno y vuelve a caer al vaciar.
##   godot --headless --path . --script res://herramientas/escenario_puente_tablas.gd


func _nivel(sim: AguaSim3D, celdas: Array, prof: float) -> void:
	for c in celdas:
		sim.llenar_casilla(c, Terreno3D.y_pies(c) + prof if prof > 0.0 else -100.0)


func _escenario() -> void:
	await cargar("res://laboratorios/PuenteTablas.tscn", true, 3000)
	if _fallos: return
	await avanzar(5)
	var lab = maqueta.get_node("Reglas")
	var sala: Puzle3D = lab.puzles
	_ok("Montaje sin avisos", sala != null and sala.avisos.is_empty(), str(sala.avisos) if sala != null else "")
	var p := sala.nodo("puente") as PuenteTablas3D
	var cofre = sala.nodo("cofre")
	_ok("Piezas", p != null and cofre != null)
	if _fallos: return
	var c0: Vector2i = p.celdas[0]
	var c1: Vector2i = p.celdas[1]
	var letras := [Terreno3D.letra_de(c0), Terreno3D.letra_de(c1)]
	_ok("Cuatro tramos sobre dos casillas", p._tramos.size() == 4 and p.celdas.size() == 2)
	_ok("El foso es hondo", p._alto > 0.6, "%.2f u" % p._alto)
	_ok("En seco cuelga: no se pisa y la punta no llega", not p.a_ras and p.alcance < 0.95 and Terreno3D.letra_de(c0) != "b", "alcance %.2f" % p.alcance)
	_ok("En seco el primer tramo cae y el último descansa tumbado", (p._tramos[0] as Node3D).transform.basis.x.y < -0.5 and absf((p._tramos[3] as Node3D).transform.basis.x.y) < 0.2)
	_ok("Cofre sellado", not cofre.call("sellado_cumplido"))
	var sim := Terreno3D.agua_sim
	var foso: Array = []
	for x in [3, 4]:
		for y in range(4, 9):
			foso.append(Vector2i(x, y))
	# A medio llenar.
	_nivel(sim, foso, p._alto * 0.5)
	await avanzar_s(2.0)
	var medio: float = p.alcance
	_ok("A medio llenar hace rampa y sigue sin pisarse", not p.a_ras and p._y_flota > p._alto * 0.3 and Terreno3D.letra_de(c0) == letras[0], "flota %.2f alcance %.2f" % [p._y_flota, medio])
	# Lleno.
	_nivel(sim, foso, p._alto - 0.05)
	await avanzar_s(2.5)
	_ok("Lleno queda a ras", p.a_ras and p.alcance > 0.99, "alcance %.2f" % p.alcance)
	_ok("Sus casillas pasan a ser puente", Terreno3D.letra_de(c0) == "b" and Terreno3D.letra_de(c1) == "b")
	_ok("A ras todos los tramos van tumbados", p._tramos.all(func(t): return absf((t as Node3D).transform.basis.x.y) < 0.01))
	_ok("Medio llenar alcanzaba menos que lleno", medio < p.alcance)
	await avanzar(3)
	_ok("El cofre queda libre", cofre.call("sellado_cumplido"))
	colocar_jugador(Vector2i(5, 6))
	var cruzo: bool = await mover_hacia(Vector2i(2, 6), 12.0)
	if cruzo:
		_ok("La jugadora cruza andando por el puente", true)
	else:
		_aviso("La jugadora no llegó a la otra orilla andando (comprobar jugando)", str(celda_jugador()))
	# Vaciar: vuelve a caer.
	_nivel(sim, foso, 0.0)
	await avanzar_s(3.0)
	_ok("Al vaciar vuelve a caer", not p.a_ras and p.alcance < 0.95 and p._y_flota < 0.1, "alcance %.2f" % p.alcance)
	_ok("Las casillas recuperan su letra", Terreno3D.letra_de(c0) == letras[0] and Terreno3D.letra_de(c1) == letras[1], str(letras))
	# Con la tinaja de verdad: ¿da para llenarlo hasta el borde?
	colocar_jugador(Vector2i(6, 2))
	var lanzado := lanzar_a_celda("agua", ["flecha"], Vector2i(4, 2), Vector2i(6, 2))
	var t := reloj.t
	while not p.a_ras and reloj.t - t < 90.0:
		await avanzar(10)
	if lanzado and p.a_ras:
		_ok("La tinaja llena el foso hasta levantar el puente", true, "%.0f s" % (reloj.t - t))
	else:
		_aviso("La tinaja no llegó a levantar el puente en 90 s (ajustar el volumen)", "lanzado %s profundidad %.2f de %.2f" % [lanzado, p._profundidad(), p._alto])
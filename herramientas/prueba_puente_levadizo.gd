extends "res://herramientas/escenario_base.gd"
## godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_puente_levadizo.gd

const ESCENA := "res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn"
const RESUELTO := "cuevaterrafinaprototipo01.cats7.puente"
const VANO := [Vector2i(32, 91), Vector2i(32, 90)]      # 16/12: el puente va centrado en la sala (segundo playtest)


func _escenario() -> void:
	Flags.nuevo()
	await cargar(ESCENA)
	if maqueta == null or jugador == null:
		return
	var puzles := maqueta.get_node("Puzles") as Puzle3D
	var puente: Node3D = puzles.nodo("cats7_puente")
	var a := puzles.nodo("cats7_ca") as Cuerda3D
	var b := puzles.nodo("cats7_cb") as Cuerda3D
	_ok("Montan el bastidor y las dos cuerdas", puente != null and a != null and b != null and puente.has_node("Tiro2"))
	if _fallos > 0:
		return
	Repertoire.unlock_sigil("flecha")
	var orden := [a, b]
	var origenes := [Vector2i(Terreno3D.celda_de(orden[0].global_position).x, 94), Vector2i(Terreno3D.celda_de(orden[1].global_position).x, 94)]
	if "inverso" in OS.get_cmdline_user_args():
		orden.reverse()
		origenes.reverse()
	var tablero := puente.get_node("Tablero") as Node3D
	var angulo := tablero.rotation.x
	_ok("El tablero empieza levantado y el vano sigue siendo agua", angulo < 0 and not _vano_tendido())
	_ok("Sale la primera flecha de fuego", lanzar_a_celda("fuego", ["flecha"], orden[0].celda, origenes[0]))
	await avanzar_s(4.0)
	_ok("Una sola cuerda rota mantiene el tablero en alto", orden[0].rota_ya and not orden[1].rota_ya and is_equal_approx(tablero.rotation.x, angulo) and not _vano_tendido(), "%s / %s; ángulo %.2f" % [a.estado, b.estado, tablero.rotation.x])
	_ok("Sale la segunda flecha de fuego", lanzar_a_celda("fuego", ["flecha"], orden[1].celda, origenes[1]))
	await avanzar_s(4.0)
	_ok("El tablero cae, la orilla queda a ras y se registra el cruce", a.rota_ya and b.rota_ya and is_zero_approx(tablero.rotation.x) and _vano_tendido() and Flags.i().tiene(RESUELTO), "%s / %s; ángulo %.2f" % [a.estado, b.estado, tablero.rotation.x])
	if _fallos > 0:
		return
	maqueta.queue_free()
	await process_frame
	await cargar(ESCENA)
	if maqueta == null or jugador == null:
		return
	puzles = maqueta.get_node("Puzles") as Puzle3D
	puente = puzles.nodo("cats7_puente")
	a = puzles.nodo("cats7_ca") as Cuerda3D
	b = puzles.nodo("cats7_cb") as Cuerda3D
	_ok("Al volver, el tablero está horizontal y las cuerdas siguen rotas", a.rota_ya and b.rota_ya and is_zero_approx(puente.get_node("Tablero").rotation.x) and _vano_tendido())


func _vano_tendido() -> bool:
	for c in VANO:
		if Terreno3D.letra_de(c) != "b" or Terreno3D.bloqueada(c):
			return false
		if not is_equal_approx(Terreno3D.y_pies(c), Terreno3D.y_pies(Vector2i(29, 92))):
			return false
	return true

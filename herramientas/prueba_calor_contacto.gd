extends "res://herramientas/prueba_haz_sostenido.gd"
## Regresión de contacto térmico. Arrancar con --headless --fixed-fps 30
## y --path apuntando al proyecto Magic Symbols. Usa el doble del propio juego.
class Testigo extends BraseroCalor:
	var golpes := 0
	func on_spell_hit(_runa: RuneData, _dir: Vector3 = Vector3.ZERO, _h: Hechizo = null) -> void:
		golpes += 1

func _mover(r: Testigo, distancia: int) -> void:
	var c := _origen_c + Vector2i(0, distancia)
	r._vaiven_a_celda(c)
	r.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))

func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE, false)
	_ok("Escena de prueba disponible", maqueta != null and jugador != null and lanzador != null)
	if _fallos > 0:
		return
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 3)
	_fx = maqueta.get("_fx") as Vfx3D
	for enemigo in get_nodes_in_group("combate3d"):
		(enemigo as Combate3D).quieto = true
		(enemigo as Combate3D).position = Vector3(-500, 0, -500)
	_ok("Hay pasillo llano", _buscar_fila())
	if _fallos > 0:
		return
	await avanzar(40)
	var fijo := _brasero(2, true) as BraseroCalor
	var movil := Testigo.new()
	movil.preparar("brasero", _origen_c + Vector2i(0, 1), "", _fx, null)
	maqueta.add_child(movil)
	_braseros.append(movil)
	_mover(movil, 1)      # 29/12/2026: delante del fijo; el haz llega a 2 casillas
	await avanzar(2)
	var lejano := _brasero(7, true) as BraseroCalor
	_preparar("fuego", ["linea_x", "linea_x"])
	var lanzado := await _lanzar_haz()
	_ok("Lanzamiento y ventana", lanzado)
	if not lanzado:
		return
	var activo := await _sostener(0.5)
	_ok("Haz activo y dos receptores calientes", activo and fijo.calor > 0 and movil.calor > 0)
	_mover(movil, 9)
	var a := fijo.calor
	var b := movil.calor
	var inicio := float(lanzador._haz_sost.get("t", -1.0))
	await avanzar_s(0.35)
	var fin := float(lanzador._haz_sost.get("t", -1.0))
	_ok("El mismo haz sigue calentando dentro", fin > inicio and fijo.calor > a)
	_ok("El testigo en 7 nunca se calienta", is_zero_approx(lejano.calor))
	_ok("Al salir de 1 a 9 deja de recibir calor", is_equal_approx(movil.calor, b))
	_mover(movil, 1)      # 29/12/2026: delante del fijo; el haz llega a 2 casillas
	await avanzar_s(0.35)
	_ok("El calor vuelve con el contacto", movil.calor > b)
	_mover(movil, 9)
	b = movil.calor
	await avanzar_s(0.3)
	_ok("Segunda salida", is_equal_approx(movil.calor, b))
	_mover(movil, 1)      # 29/12/2026: delante del fijo; el haz llega a 2 casillas
	await avanzar_s(0.35)
	_ok("Tres intervalos, un único golpe", movil.calor > b and movil.golpes == 1, str(movil.golpes))
	movil.queue_free()
	var muro := _origen_c + Vector2i(0, 1)
	Terreno3D.bloquear_celda(muro)
	await avanzar_s(0.35)
	a = fijo.calor
	await avanzar_s(0.3)
	_ok("La nueva pared corta el calor", not lanzador._haz_sost.is_empty() and is_equal_approx(fijo.calor, a))
	Terreno3D.liberar_celda(muro)
	_tecla(KEY_1, false)
	await avanzar(4)
	_quitar_braseros()
	await avanzar(2)

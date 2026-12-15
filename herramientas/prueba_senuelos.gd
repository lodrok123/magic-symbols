extends "res://herramientas/escenario_base.gd"
## 15/12/2026: la campana señuelo y la caldera de niebla CON ENEMIGOS, en el nivel de verdad (escenas/PruebaSenuelos.tscn). Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_senuelos.gd

const ESCENA: String = "res://escenas/PruebaSenuelos.tscn"
const AGUA := preload("res://nucleo/water_rune.tres")
const FUEGO := preload("res://nucleo/fire_rune.tres")


func _nodo(z: Puzle3D, id: String) -> Node:
	var pz: Puzle3D.Pieza = z._piezas.get(id, null)
	return pz.nodo if pz != null and is_instance_valid(pz.nodo) else null


func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ESCENA, false, 3000)
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var n: int = 0
	while z != null and not z.listo and n < 3000:
		await process_frame
		n += 1
	_ok("el nivel está montado y sin avisos", z != null and z.listo and z.avisos.is_empty(), str(z.avisos) if z != null else "")
	if z == null:
		return
	jugador.set("vida", 9999.0)
	var campana: Pulsador3D = _nodo(z, "campana") as Pulsador3D
	var suelto: Combate3D = _nodo(z, "suelto") as Combate3D
	var puesto: Combate3D = _nodo(z, "puesto") as Combate3D
	var guardia: Combate3D = _nodo(z, "guardia") as Combate3D
	var caldera: Node = _nodo(z, "caldera")
	_ok("están la campana, los tres goblins y la caldera", campana != null and suelto != null and puesto != null and guardia != null and caldera != null)
	if campana == null or suelto == null or puesto == null or guardia == null or caldera == null:
		return

	# --- campana señuelo ---
	colocar_jugador(Vector2i(3, 10))
	await avanzar_s(1.5)
	_ok("escondida tras el muro, ninguno de los dos te tiene como objetivo", suelto.objetivo == null and puesto.objetivo == null)
	var d0: float = _plano(suelto.position, campana.global_position)
	var p0: Vector3 = puesto.position
	campana.pulsar()
	_ok("la campana da un ruido y lo oyen los dos de su sala (no el guardia de la otra)", campana.ruidos == 1 and campana.oyeron == 2 and guardia.ruidos_oidos == 0,
		"oyeron %d · guardia %d" % [campana.oyeron, guardia.ruidos_oidos])
	_ok("el suelto pasa a investigar el ruido", suelto.estado == "oye" and suelto.pista_oido.is_finite(), suelto.estado)
	await avanzar_s(3.0)
	var d1: float = _plano(suelto.position, campana.global_position)
	_ok("el suelto se acerca a la campana", d1 < d0 - Terreno3D.casilla * 0.5, "de %.1f a %.1f u" % [d0, d1])
	_ok("el de puesto no se mueve de su sitio", _plano(puesto.position, p0) < 0.2, "%.2f u" % _plano(puesto.position, p0))

	# --- caldera de niebla ---
	colocar_jugador(Vector2i(15, 10))
	await avanzar_s(0.5)
	var ojo: Vector3 = guardia.position
	var yo: Vector3 = jugador.position
	_ok("sin vapor no hay pantalla entre el guardia y tú", not CoberturaVapor.oculta(ojo, yo))
	caldera.call("on_spell_hit", FUEGO)
	await avanzar_s(1.0)
	_ok("la caldera se pone al rojo", bool(caldera.get("caliente")))
	caldera.call("on_spell_hit", AGUA)
	await avanzar(3)
	_ok("agua a la caldera al rojo: la nube corta la vista del guardia", int(caldera.get("nieblas")) == 1 and CoberturaVapor.oculta(guardia.position, jugador.position))
	await avanzar_s(2.0)
	_ok("con la nube en medio el guardia no te tiene como objetivo", guardia.objetivo == null, str(guardia.objetivo))
	await avanzar_s(float(caldera.get("NIEBLA_S")) + 1.0)
	_ok("pasados 8 s la pantalla se ha ido", not CoberturaVapor.oculta(guardia.position, jugador.position))

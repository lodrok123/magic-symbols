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

	# --- 15/12 · el enjambre va a por quien tenga más cerca, goblins incluidos ---
	var vida0: float = float(puesto.get("health"))
	var enj: Node3D = preload("res://objetos/enjambre_abejas_3d.gd").soltar(maqueta, puesto.global_position + Vector3(0.6, 0.0, 0.0))
	await avanzar_s(3.0)
	_ok("el enjambre suelto junto a un goblin (tú lejos) le pica a él", enj != null and int(enj.get("picaduras_enemigos")) >= 1 and float(puesto.get("health")) < vida0,
		"picaduras a enemigos %s · vida %.1f → %.1f" % [str(enj.get("picaduras_enemigos")) if enj != null else "-", vida0, float(puesto.get("health"))])
	_ok("y a ti, que estás lejos, no", enj != null and int(enj.get("picaduras")) == int(enj.get("picaduras_enemigos")))

	# --- 15/12 · la tinaja que vuelca moja al enemigo de la casilla a la que vierte ---
	var c_g: Vector2i = Terreno3D.celda_de(guardia.global_position)
	var vt := Node3D.new()
	vt.name = "tinaja_ruina"
	var ti := Reactivo3D.new()
	ti.add_child(vt)
	ti.preparar("surtidor", c_g + Vector2i(-1, 0), "", maqueta.get("_fx") as Vfx3D, vt)
	ti.position = Terreno3D.centro_de(c_g + Vector2i(-1, 0), Terreno3D.y_pies(c_g))
	maqueta.add_child(ti)
	await avanzar(2)
	ti.fijar_lado()
	ti.vuelca = true
	guardia.quemando = 3.0
	ti._mojar_lado()
	_ok("la tinaja vierte hacia el guardia: lo moja y le apaga la quemadura", ti.lado == "e" and ti.mojados == 1 and guardia.mojado > 0.0 and guardia.quemando <= 0.0,
		"lado %s · mojados %d · mojado %.1f" % [ti.lado, ti.mojados, guardia.mojado])
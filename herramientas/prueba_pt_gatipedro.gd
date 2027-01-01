extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · La sala de prueba del Gatipedro (nivel PtGatipedro):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_gatipedro.gd
## Carga sin avisos, están los cinco gatos con los valores del mapa, la sal y la jaula, arranca en cámara A, el charco queda mojado, el paseante
## no gasta la sal a solas y la prueba cuando Mid se acerca, las teclas de ayuda responden y la sala se recorre andando de punta a punta.
## Al final, capturarlo a mano deja el mundo sin referencias a un modelo liberado.

const ESCENA: String = "res://escenas/PruebaPtGatipedro.tscn"
const PARADAS: Array[Vector2i] = [Vector2i(9, 4), Vector2i(17, 4), Vector2i(26, 4), Vector2i(31, 3), Vector2i(34, 3)]


func _escenario() -> void:
	kit_de_pruebas = false
	await cargar(ESCENA)
	if maqueta == null or jugador == null:
		return
	await avanzar(10)
	var sala: Node = maqueta.get_node("Gatipedro")
	var puzles: Node = maqueta.get_node("Puzles")
	var avisos: Variant = puzles.get("avisos")
	_ok("1 el mapa se lee sin avisos de piezas", avisos is Array and (avisos as Array).is_empty(), str(avisos))
	var gatos: Dictionary = {}
	for g in sala.gatos():
		gatos[g.apodo] = g
	_ok("2 están los cinco gatos", gatos.size() == 5 and gatos.has("dormilon") and gatos.has("paseante") and gatos.has("hambriento") and gatos.has("tramposo") and gatos.has("aguador"), str(gatos.keys()))
	if gatos.size() != 5:
		return
	var d: Gatopedro3D = gatos["dormilon"]
	var p: Gatopedro3D = gatos["paseante"]
	var h: Gatopedro3D = gatos["hambriento"]
	var t: Gatopedro3D = gatos["tramposo"]
	_ok("2 el dormilón empieza dormido, sin hambre", d.esta_dormido() and d.hambre < 5.0, "%s hambre %.1f sueño %.1f" % [d.arbitro.actual, d.hambre, d.somnolencia])
	_ok("2 el paseante: hambre 30, sueño 40", absf(p.hambre - 30.0) < 3.0 and absf(p.somnolencia - 40.0) < 3.0, "%.1f · %.1f" % [p.hambre, p.somnolencia])
	_ok("2 el hambriento: hambre 85, agua 100", absf(h.hambre - 85.0) < 3.0 and h.agua > 95.0, "%.1f · %.1f" % [h.hambre, h.agua])
	_ok("2 el tramposo: hambre 30, agua 60, onírica 60", absf(t.hambre - 30.0) < 3.0 and absf(t.agua - 60.0) < 3.0 and absf(t.onirica - 60.0) < 0.1,
		"%.1f · %.1f · %.1f" % [t.hambre, t.agua, t.onirica])
	var sal: Array = get_nodes_in_group(SalNivel.GRUPO)
	var ranuras: int = sal.filter(func(s: Variant) -> bool: return (s as SalNivel).forma == "ranura").size()
	_ok("3 un cuenco y tres ranuras de sal, secos", sal.size() == 4 and ranuras == 3 and sal.all(func(s: Variant) -> bool: return not (s as SalNivel).diluida))
	_ok("3 una jaula libre", JaulaGato3D.libres(self).size() == 1)
	_ok("4 arranca en cámara A", int(maqueta.get("cp_modo")) == 1, "cp_modo %s" % str(maqueta.get("cp_modo")))
	var charco: Array = sala.charco
	_ok("5 el charco son 6 casillas mojadas", charco.size() == 6 and charco.all(func(c: Vector2i) -> bool: return Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA)), str(charco.size()))

	# El paseante: con la jugadora en el inicio (lejos) pasea sin probar la sal; cuando se acerca (tras el muro) la prueba, y no la pisa.
	var sal_c := Vector2i(7, 8)
	var toco: bool = false
	var vulnerable: bool = false
	var piso: bool = false
	var toco_solo: bool = false
	var t0: float = reloj.t
	while reloj.t - t0 < 25.0:
		await process_frame
		toco_solo = toco_solo or p.arbitro.actual == "sal"
		piso = piso or Terreno3D.celda_de(p.position) == sal_c
	_ok("6 con Mid lejos, 25 s de paseo sin probar la sal ni pisarla", not toco_solo and not piso, "probó %s, pisó %s" % [str(toco_solo), str(piso)])
	colocar_jugador(Vector2i(5, 6))
	t0 = reloj.t
	while reloj.t - t0 < 40.0:
		await process_frame
		if p.arbitro.actual == "sal":
			toco = true
		if toco and p.puede_capturarse():
			vulnerable = true
		piso = piso or Terreno3D.celda_de(p.position) == sal_c
		if toco and p.arbitro.actual != "sal" and reloj.t - t0 > 15.0:
			break
	_ok("6 con Mid cerca la toca y se le puede atrapar en ese momento", toco and vulnerable, "tocó %s" % str(toco))
	_ok("6 y no la pisa nunca", not piso)

	# Teclas de ayuda.
	sala.poner_ayuda(true)
	await avanzar(3)
	_ok("7 la ayuda pone los valores sobre los cinco", (sala.get("_rotulos") as Dictionary).size() == 5)
	sala.poner_travesuras(false)
	_ok("7 las travesuras se apagan", not Gatopedro3D.TRAVESURAS)
	sala.poner_ayuda(false)

	# Recorrido andando (sin travesuras: aquí se prueba el camino, no el sueño).
	colocar_jugador(Vector2i(1, 5))
	await avanzar(10)
	for c in PARADAS:
		var llego: bool = await mover_hacia(c, s_andando(25.0), 0.6)
		_ok("8 llega andando a %s" % str(c), llego, "está en %s" % str(celda_jugador()))
		if not llego:
			break
	sala.poner_travesuras(true)

	await _capturar_a_mano(d)


## 9 · Atraparlo a mano con la escena de verdad: tras el clip, el mundo no guarda el modelo liberado y no salta ningún error.
func _capturar_a_mano(d: Gatopedro3D) -> void:
	if not d.esta_dormido():
		d.olvidar_pelea()                 # vuelve a como lo pone el mapa: dormido
	colocar_jugador(Vector2i(4, 3))
	await avanzar(5)
	var antes: int = (maqueta.get("_goblins") as Array).size()
	var modelo: Variant = d.pj
	_ok("9 dormido y a un paso: se puede atrapar", d.puede_capturarse() and d.accion_pista() == "Atrapar", d.arbitro.actual)
	var errores: int = PlayLog3D.errores_total
	_ok("9 se captura", d.capturar())
	var lista: Array = maqueta.get("_goblins")
	_ok("9 sale de la lista de enemigos en el acto", lista.size() == antes - 1 and not lista.has(modelo), "%d -> %d" % [antes, lista.size()])
	await avanzar_s(2.5)                  # el clip dura 1 s
	_ok("9 el modelo se ha retirado", not is_instance_valid(modelo))
	_ok("9 sin referencias liberadas en la lista", (maqueta.get("_goblins") as Array).all(func(g: Variant) -> bool: return is_instance_valid(g)))
	_ok("9 y sin errores de script después", PlayLog3D.errores_total == errores, "%d" % (PlayLog3D.errores_total - errores))

	# Enjaulado: el cuerpo NO se retira; se queda a la vista, en reposo y también fuera de la lista.
	var t: Gatopedro3D = null
	for g in maqueta.get_node("Gatipedro").gatos():
		if g.apodo == "tramposo":
			t = g
	var j: JaulaGato3D = JaulaGato3D.libres(self)[0] as JaulaGato3D
	t.position = Terreno3D.centro_de(j.celda, Terreno3D.y_pies(j.celda))      # en la jaula, con la puerta cerrándose sobre él
	_ok("9 la jaula se cierra", j.cerrar())
	t.jaula = j
	t.arbitro.pedir("captura", t._iniciar_captura)
	await avanzar_s(3.0)
	_ok("9 enjaulado sigue a la vista y en reposo", is_instance_valid(t.pj) and t.pj.visible and t.pj.animacion_actual == "idle" and not (maqueta.get("_goblins") as Array).has(t.pj),
		t.pj.animacion_actual if is_instance_valid(t.pj) else "sin modelo")
	_ok("9 y sin errores de script", PlayLog3D.errores_total == errores, "%d" % (PlayLog3D.errores_total - errores))

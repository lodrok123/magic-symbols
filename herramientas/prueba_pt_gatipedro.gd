extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · La sala de prueba del Gatipedro (nivel PtGatipedro):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_gatipedro.gd
## Carga sin avisos, están los cuatro gatos con los valores del mapa, la sal y la jaula, arranca en cámara A, el charco queda mojado, el paseante
## toca la sal y la rodea, las teclas de ayuda responden y la sala se recorre andando de punta a punta.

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
	_ok("2 están los cuatro gatos", gatos.size() == 4 and gatos.has("dormilon") and gatos.has("paseante") and gatos.has("hambriento") and gatos.has("tramposo"), str(gatos.keys()))
	if gatos.size() != 4:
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
	_ok("3 un cuenco y dos ranuras de sal, secos", sal.size() == 3 and ranuras == 2 and sal.all(func(s: Variant) -> bool: return not (s as SalNivel).diluida))
	_ok("3 una jaula libre", JaulaGato3D.libres(self).size() == 1)
	_ok("4 arranca en cámara A", int(maqueta.get("cp_modo")) == 1, "cp_modo %s" % str(maqueta.get("cp_modo")))
	var charco: Array = sala.charco
	_ok("5 el charco son 6 casillas mojadas", charco.size() == 6 and charco.all(func(c: Vector2i) -> bool: return Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA)), str(charco.size()))

	# El paseante: con la jugadora en el inicio (tras el muro) pasea, toca la sal, y luego la rodea.
	var sal_c := Vector2i(6, 8)
	var toco: bool = false
	var vulnerable: bool = false
	var al_este: float = 0.0
	var piso_sal_despues: bool = false
	var t0: float = reloj.t
	while reloj.t - t0 < 60.0:
		await process_frame
		if p.arbitro.actual == "sal":
			toco = true
		if toco and p.puede_capturarse():
			vulnerable = true
		if toco and p.arbitro.actual != "sal":
			al_este = maxf(al_este, p.position.x)
			if Terreno3D.celda_de(p.position) == sal_c and p.estado == "patrulla":
				piso_sal_despues = true
		if toco and al_este > Terreno3D.centro_de(Vector2i(7, 8)).x - 0.4:
			break
	_ok("6 el paseante toca la sal y se le puede atrapar en ese momento", toco and vulnerable)
	_ok("6 después la rodea y sigue hasta el otro lado sin pisarla", al_este > Terreno3D.centro_de(Vector2i(7, 8)).x - 0.4 and not piso_sal_despues,
		"x máx %.2f, pisó %s, a los %.1f s" % [al_este, str(piso_sal_despues), reloj.t - t0])

	# Teclas de ayuda.
	sala.poner_ayuda(true)
	await avanzar(3)
	_ok("7 la ayuda pone los valores sobre los cuatro", (sala.get("_rotulos") as Dictionary).size() == 4)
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

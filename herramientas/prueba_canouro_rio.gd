extends "res://herramientas/escenario_base.gd"
## Regresión del Canouro. Disparar sobre vapor previo en las siete direcciones.
const Vapor = preload("res://mundo/vapor_material_3d.gd")
const Guion = preload("res://escenas/canouro_encuentro.gd")
const SALIDAS := [Vector2i(5,10),Vector2i(5,7),Vector2i(5,5),Vector2i(9,5),Vector2i(13,5),Vector2i(13,7),Vector2i(13,10)]

func _escenario() -> void:
	kit_de_pruebas = false
	await cargar("res://escenas/Canouro.tscn",false)
	await avanzar(5)
	var g := maqueta.get_node("CanouroJefe") as Guion
	var jefe := g.jefe
	jefe.quieto = true
	jefe.position = g._pos(Guion.CENTRO)
	g.fase = 2
	g.paso = Guion.Paso.CEGADO
	g.t = 100.0
	# Dejar que la simulación inicial se estabilice antes de medir el volumen.
	await avanzar_s(3.0)
	colocar_jugador(Vector2i(9,7))
	await avanzar(3)
	var inicial := Terreno3D.agua_sim.volumen_total()
	lanzador.select_page(2)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("flecha")
	var corta := lanzador.lanzar_pagina_ya(2,jugador.position,Vector3.FORWARD)
	lanzador.select_page(0)
	await avanzar_s(3.0)
	_ok("Una flecha corta que termina sobre el río no genera vapor",corta and Vapor.vivas.is_empty() and absf(Terreno3D.agua_sim.volumen_total()-inicial)<0.01,str([inicial,Terreno3D.agua_sim.volumen_total()]))
	for i in SALIDAS.size():
		var r := g.exteriores[i]
		var origen := g._pos(SALIDAS[i])
		var destino := g._pos(r.celda)
		colocar_jugador(SALIDAS[i])
		var agua := Vector2i(-1,-1)
		for k in range(1,20):
			var c := Terreno3D.celda_de(origen.lerp(destino,k/20.0))
			if Terreno3D.letra_de(c) == "~" and (i != 2 or c == Vector2i(4,4)):
				agua = c
				break
		_ok("Cruza el río hacia %s" % str(r.celda),agua.x >= 0,str(agua))
		if agua.x < 0:
			continue
		Lanzador3D.hechizo_sobre_agua("fuego",g._pos(agua))
		await avanzar(4)
		_ok("Vapor activo en la trayectoria",Vapor.vivas.any(func(n):return is_instance_valid(n) and Terreno3D.celda_de(n.global_position)==agua))
		lanzador.tinta.rellenar_barra()
		lanzador.cooldown_left[0] = 0.0
		var vol := Terreno3D.agua_sim.volumen_total()
		var sale := lanzador.lanzar_pagina_ya(0,origen,(destino-origen).normalized())
		await avanzar_s(2.5)
		_ok("Flecha de fuego enciende %s sobre el vapor" % str(r.celda),sale and r.is_lit)
		_ok("No evapora agua adicional",Terreno3D.agua_sim.volumen_total() >= vol-0.01,str([vol,Terreno3D.agua_sim.volumen_total()]))
		r.apagar_llama()


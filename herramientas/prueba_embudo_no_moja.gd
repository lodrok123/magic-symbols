extends "res://herramientas/escenario_base.gd"
## 7/12/2026 (Pablo): «cuando moje el elemento no moje todo el grid, solo lo que tendría sentido». Una flecha de agua de verdad contra el
## embudo (Pulsador3D modo agua) de PtActivadorAgua: el embudo se activa y el agua NO se queda en el suelo de alrededor (ni estado `mojada`
## ni agua de la simulación). De referencia, la misma flecha contra el suelo desnudo sí moja.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_embudo_no_moja.gd

const RUTA: String = "res://escenas/PruebaPtActivadorAgua.tscn"
const RADIO_MIRA: int = 5          ## casillas alrededor del objetivo que se cuentan


func _mojadas(centro: Vector2i) -> Array:
	var r: Array = []
	for dy in range(-RADIO_MIRA, RADIO_MIRA + 1):
		for dx in range(-RADIO_MIRA, RADIO_MIRA + 1):
			var c: Vector2i = centro + Vector2i(dx, dy)
			if not Terreno3D.en_mapa(c):
				continue
			var e: bool = Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA)
			var s: bool = Terreno3D.agua_sim != null and Terreno3D.agua_sim.casilla_mojada(c)
			if e or s:
				r.append(c)
	return r


func _buscar(n: Node, f: Callable) -> Node:
	if f.call(n):
		return n
	for h in n.get_children():
		var r: Node = _buscar(h, f)
		if r != null:
			return r
	return null


## Una casilla libre en línea recta con `obj`, a `d` casillas, con todas las intermedias libres.
func _desde(obj: Vector2i, d: int) -> Vector2i:
	for dir in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var bien: bool = true
		for k in range(1, d + 1):
			var c: Vector2i = obj + dir * k
			if not Terreno3D.en_mapa(c) or Terreno3D.bloqueada(c) or Terreno3D.letra_de(c) == "~":
				bien = false
				break
		if bien:
			return obj + dir * d
	return Vector2i(-999, -999)


func _escenario() -> void:
	await cargar(RUTA)
	await avanzar_s(1.0)
	var puzle: Puzle3D = _buscar(root, func(n: Node) -> bool: return n is Puzle3D) as Puzle3D
	_ok("0 el nivel monta su Puzle3D", puzle != null)
	if puzle == null:
		return
	for id in ["cats1_pila", "cats3_pila", "cats4_pila"]:
		var pila: Pulsador3D = puzle.nodo(id) as Pulsador3D
		var celda: Vector2i = puzle.pieza(id).celda
		var desde: Vector2i = _desde(celda, 2)          # la flecha de agua llega a unas 2 casillas (desde 3 se queda corta: «alcance»)
		if desde.x < -900:
			_aviso("%s: sin casilla libre a 2 en línea" % id)
			continue
		var antes: Array = _mojadas(celda)
		var veces0: int = pila.veces
		var salio: bool = lanzar_a_celda("agua", ["flecha"], celda, desde)
		await avanzar_s(5.0)          # la flecha recorre sus 4 casillas en unos 2,6 s: antes se miraba con ella aún en el aire
		print("      %s en %s, tiro desde %s, salió=%s, veces %d -> %d" % [id, celda, desde, salio, veces0, pila.veces])
		var nuevas: Array = _mojadas(celda).filter(func(c): return not antes.has(c))
		_ok("1 %s: la flecha de agua llena el embudo" % id, pila.veces > veces0, "activo=%s" % pila.activo)
		_ok("2 %s: el agua se la bebe el embudo, no moja el suelo de alrededor (%d casillas nuevas)" % [id, nuevas.size()], nuevas.size() == 0, str(nuevas))
	# Referencia: la misma flecha al suelo desnudo sí moja (si no, la prueba de arriba no probaría nada).
	var p1: Vector2i = puzle.pieza("cats1_pila").celda
	var ocupadas: Dictionary = {}
	for pz in puzle.piezas():
		ocupadas[pz.celda] = true
	var suelo: Vector2i = Vector2i(-999, -999)
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var c: Vector2i = p1 + Vector2i(dx, dy)
			if suelo.x > -900 or absi(dx) + absi(dy) < 3 or ocupadas.has(c):
				continue
			if Terreno3D.en_mapa(c) and ReaccionesSuelo3D.clase_de(c) == "suelo" and _desde(c, 2).x > -900:
				suelo = c
	if suelo.x > -900:
		var antes2: Array = _mojadas(suelo)
		lanzar_a_celda("agua", ["flecha"], suelo, _desde(suelo, 2))
		await avanzar_s(5.0)          # la flecha recorre sus 4 casillas en unos 2,6 s: antes se miraba con ella aún en el aire
		var nuevas2: Array = _mojadas(suelo).filter(func(c): return not antes2.has(c))
		_ok("3 referencia: la flecha al suelo desnudo sí moja (%d casillas)" % nuevas2.size(), nuevas2.size() >= 1, str(nuevas2))

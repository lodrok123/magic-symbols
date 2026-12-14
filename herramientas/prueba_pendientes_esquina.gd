extends SceneTree
## Cuña de las esquinas salientes de PendientesSuelo3D (11/12). La cuña se dibujaba pero no se apuntaba en Terreno3D.rampas:
## en la casilla diagonal los pies se quedaban hasta 0,52 u por debajo de ella. Ahora `_registrar_esquina` la apunta (6 datos,
## relativos al suelo de la diagonal) y `realce_en` la lee. Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_pendientes_esquina.gd

const S: float = 2.3
const CAPA: float = 0.5175     ## alto de una casilla del GridMap (medio nivel)

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


## Un Node3D con el GridMap «Suelo» (plano de 9×9 a planta 0; `altos`: casilla → índice de capa) y su PendientesSuelo3D.
func _escena(altos: Dictionary) -> Array:
	var raiz := Node3D.new()
	var suelo := GridMap.new()
	suelo.name = "Suelo"
	suelo.cell_size = Vector3(S, CAPA, S)
	var lib := MeshLibrary.new()
	lib.create_item(0)
	var caja := BoxMesh.new()
	caja.size = Vector3(S, CAPA, S)
	lib.set_item_mesh(0, caja)
	suelo.mesh_library = lib
	for x in range(1, 10):
		for z in range(1, 10):
			var k: int = int(altos.get(Vector2i(x, z), 0))
			suelo.set_cell_item(Vector3i(x, k, z), 0)
	raiz.add_child(suelo)
	var pend := PendientesSuelo3D.new()
	raiz.add_child(pend)
	root.add_child(raiz)
	return [raiz, pend]


func _tope(k: int) -> float:
	return float(k + 1) * CAPA


## Altura de la malla de las pendientes en (x, z): la del triángulo que la contiene (0 si ninguno; aquí solapan solo
## en bordes, así que da igual cuál).
func _altura_malla(pend: PendientesSuelo3D, x: float, z: float) -> float:
	var m := pend.mesh as ArrayMesh
	for s in m.get_surface_count():
		var v: PackedVector3Array = m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for i in range(0, v.size(), 3):
			var a := v[i]
			var b := v[i + 1]
			var c := v[i + 2]
			var det := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
			if absf(det) < 0.000001:
				continue
			var l1 := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / det
			var l2 := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / det
			var l3 := 1.0 - l1 - l2
			if l1 >= -0.0001 and l2 >= -0.0001 and l3 >= -0.0001:
				return l1 * a.y + l2 * b.y + l3 * c.y
	return -1.0


func _cuñas() -> int:
	var n: int = 0
	for c in Terreno3D.rampas:
		for r in (Terreno3D.rampas[c] as Array):
			if (r as Array).size() == 6:
				n += 1
	return n


func _initialize() -> void:
	await process_frame
	Terreno3D.rampas.clear()

	# --- (a) una casilla alta (5,5) a 2 capas (1,035 u) rodeada de planta 0.
	var e := _escena({Vector2i(5, 5): 2})
	await process_frame
	var pend: PendientesSuelo3D = e[1]
	pend.construir()
	var y_alto: float = _tope(2) + 0.02
	var y_bajo: float = _tope(0) + 0.015
	var w: float = 1.4
	_ok("a1 se apuntan 4 cuñas (una por esquina)", _cuñas() == 4, "%d" % _cuñas())
	# Esquina sureste: x = z = 6 * S. Diagonal = casilla (6,6).
	var ex: float = 6.0 * S
	var maximo: float = 0.0
	var peor: float = 0.0
	var pruebas := [Vector2(0.3, 0.3), Vector2(0.7, 0.2), Vector2(0.2, 1.0), Vector2(1.0, 1.0), Vector2(0.05, 0.05), Vector2(1.3, 0.9), Vector2(0.9, 1.35)]
	for d in pruebas:
		var p := Vector3(ex + d.x, 0.0, ex + d.y)
		var esperado := _altura_malla(pend, p.x, p.z) - _tope(0)
		var obtenido := Terreno3D.realce_en(p)
		var m := maxf(d.x, d.y)
		var teorico := (y_bajo + (y_alto - y_bajo) * (1.0 - m / w)) - _tope(0)
		maximo = maxf(maximo, absf(obtenido - esperado))
		peor = maxf(peor, absf(obtenido - teorico))
	_ok("a2 realce_en = altura de la malla de la cuña (tol 0,03)", maximo <= 0.03, "dif máx %.4f" % maximo)
	_ok("a3 realce_en = fórmula lineal del diseño (tol 0,03)", peor <= 0.03, "dif máx %.4f" % peor)
	var cerca := Terreno3D.realce_en(Vector3(ex + 0.02, 0.0, ex + 0.02))
	_ok("a4 junto a la esquina ≈ el desnivel (1,035)", absf(cerca - 1.035) < 0.08, "%.3f" % cerca)
	_ok("a5 baja con la distancia", Terreno3D.realce_en(Vector3(ex + 0.3, 0, ex + 0.3)) > Terreno3D.realce_en(Vector3(ex + 1.0, 0, ex + 1.0)))
	_ok("a6 fuera de w no hay realce", absf(Terreno3D.realce_en(Vector3(ex + 1.6, 0, ex + 1.6))) < 0.0001 and absf(Terreno3D.realce_en(Vector3(ex + 1.5, 0, ex + 0.3))) < 0.0001)
	# La cuña no invade el cuadrante contiguo de otra casilla: hacia la casilla (5,6) (x < ex) manda la rampa del lado.
	# --- (b) las rampas de lado siguen igual: 1,035·(1 − d/w).
	var lado_ok: bool = true
	var detalle: String = ""
	for d in [0.1, 0.5, 1.0, 1.3]:
		var p := Vector3(5.5 * S, 0.0, 6.0 * S + d)          # al sur de la casilla alta, a mitad de lado
		var esp: float = 1.035 * (1.0 - d / w)
		var obt: float = Terreno3D.realce_en(p)
		if absf(obt - esp) > 0.01:
			lado_ok = false
			detalle += " d=%.1f:%.3f≠%.3f" % [d, obt, esp]
	_ok("b rampas de lado = desnivel·(1 − d/w) como antes", lado_ok, detalle)
	_ok("b2 las rampas de lado siguen siendo de 4 datos", _rampas_de(Vector2i(5, 6), 4) >= 1)

	# --- (d) al quitar el nodo se borran (se mira antes que (c) para no mezclar escenas).
	e[0].remove_child(pend)
	pend.free()
	_ok("d las cuñas y rampas se borran al salir del árbol", _cuñas() == 0 and Terreno3D.rampas.is_empty(), "%d casillas" % Terreno3D.rampas.size())
	e[0].free()

	# --- (c) la diagonal (6,6) tan alta como la casilla (5,5): la cuña queda enterrada y no se registra en ella.
	Terreno3D.rampas.clear()
	var e2 := _escena({Vector2i(5, 5): 3, Vector2i(6, 6): 3})
	await process_frame
	var pend2: PendientesSuelo3D = e2[1]
	pend2.construir()
	_ok("c diagonal más alta: ninguna cuña en (6,6)", _rampas_de(Vector2i(6, 6), 6) == 0, "%d" % _rampas_de(Vector2i(6, 6), 6))
	_ok("c2 la cuña de esquina que sí cae en suelo bajo se registra (p. ej. (4,6))", _rampas_de(Vector2i(4, 6), 6) >= 1)
	e2[0].remove_child(pend2)
	pend2.free()
	e2[0].free()

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _rampas_de(c: Vector2i, tam: int) -> int:
	var n: int = 0
	for r in (Terreno3D.rampas.get(c, []) as Array):
		if (r as Array).size() == tam:
			n += 1
	return n

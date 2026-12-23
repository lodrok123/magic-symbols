extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · Las cuatro casas de los lados del barrio de Gondemunde: ¿se llega a pie a sus puertas y no se sale uno del barrio por los pasos nuevos?
## Inunda Ruinas 01 a PASO x PASO u con el choque de verdad de la jugadora (`_puede_estar`), desde el centro de la calle.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_barrio_rellanos.gd
const PASO: float = 0.2


func _escenario() -> void:
	await cargar("res://escenas/PruebaRuinas01.tscn", false)
	await avanzar(60)
	var estudio: Node3D = maqueta.get("estudio")
	colocar_jugador(Vector2i(9, 21))
	await avanzar(6)
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var y0: float = jugador.global_position.y
	var origen: Vector3 = jugador.global_position
	var vistos: Dictionary = {Vector2i.ZERO: true}
	var cola: Array = [Vector2i.ZERO]
	var i: int = 0
	while i < cola.size():
		var k: Vector2i = cola[i]
		i += 1
		jugador.position = Vector3(origen.x + k.x * PASO, y0, origen.z + k.y * PASO)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = k + d
			if vistos.has(n):
				continue
			var p := Vector3(origen.x + n.x * PASO, y0, origen.z + n.y * PASO)
			var e: Vector3 = estudio.to_local(p)
			if e.z < -4.0 or e.z > 21.0 or absf(e.x) > 22.0 or not bool(jugador.call("_puede_estar", p)):
				continue
			vistos[n] = true
			cola.append(n)
	jugador.position = origen
	for c in [["forja", Vector2i(3, 18)], ["carbonera", Vector2i(3, 21)], ["aljibero", Vector2i(15, 18)], ["barca", Vector2i(15, 21)]]:
		var m: Vector3 = Terreno3D.centro_de(c[1], 0.0)
		var mejor: float = INF
		for k in vistos:
			mejor = minf(mejor, Vector2(origen.x + k.x * PASO - m.x, origen.z + k.y * PASO - m.z).length())
		_ok("%s: a pie se llega a la puerta (E a 1,9)" % c[0], mejor < 1.5, "%.2f u" % mejor)
	var fuera: Array = []
	var filas: Dictionary = {}
	for k in vistos:
		var e: Vector3 = estudio.to_local(Vector3(origen.x + k.x * PASO, y0, origen.z + k.y * PASO))
		filas[Vector2i(roundi(e.x / 0.4), roundi(e.z / 0.4))] = true
		if absf(e.x) > 16.4 or (absf(e.x) > 11.3 and (e.z < 4.2 or e.z > 16.3)):
			fuera.append(Vector2(e.x, e.z))
	_ok("por los pasos no se sale del barrio", fuera.is_empty(), "%d sitios, p. ej. %s" % [fuera.size(), str(fuera.slice(0, 4))])
	for fz in range(-10, 53):
		var f: String = ""
		for fx in range(-46, 47):
			f += "o" if filas.has(Vector2i(fx, fz)) else ("|" if fx == 0 else "·")
		print("  z %5.1f %s" % [fz * 0.4, f])
	# La rejilla (la que usan los enemigos y las pruebas para trazar caminos): # = casilla cerrada.
	for fy in range(15, 24):
		var g: String = ""
		for fx in 17:
			g += "#" if Terreno3D.bloqueada(Vector2i(fx, fy)) else "."
		print("  fila %d %s" % [fy, g])
	# En línea recta del rellano a la puerta no se tropieza con nada.
	jugador.set_physics_process(true)
	jugador.set_process(true)
	for c in [["forja", Vector2i(4, 18), Vector2i(3, 18)], ["carbonera", Vector2i(4, 21), Vector2i(3, 21)], ["aljibero", Vector2i(14, 18), Vector2i(15, 18)], ["barca", Vector2i(14, 21), Vector2i(15, 21)]]:
		var de: Vector3 = Terreno3D.centro_de(c[1], 0.0)
		var a: Vector3 = Terreno3D.centro_de(c[2], 0.0)
		var lejos: float = 0.0
		for k in 21:
			var p: Vector3 = de.lerp(a, k / 20.0)
			p.y = y0
			if not bool(jugador.call("_puede_estar", p)):
				break
			lejos = k / 20.0
		_ok("%s: recto del rellano a la puerta, hasta tenerla a mano" % c[0], (1.0 - lejos) * Terreno3D.casilla < 1.8, "se queda a %.2f u" % ((1.0 - lejos) * Terreno3D.casilla))

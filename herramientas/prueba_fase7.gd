extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · FASE 7: en La acequia de tablas, el agua echada primero en el lado malo dejaba la sala sin más salida que el fuego. Ahora la tierra también parte las tablas:
## agua en el lado bajo y luego flechas de tierra de verdad abren la reja. El aire y el hielo no las dañan.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_fase7.gd

const ESCENA: String = "res://escenas/PruebaGondCerrojos.tscn"


func _pieza(id: String) -> Node:
	for z in root.find_children("*", "Puzle3D", true, false):
		var n: Node = (z as Puzle3D).nodo(id)
		if n != null:
			return n
	return null


func _agua(celdas: Array, u3: float) -> void:
	for c in celdas:
		Terreno3D.agua_sim.anadir(Terreno3D.centro_de(c as Vector2i, Terreno3D.y_pies(c as Vector2i)), u3 / float(celdas.size()), Terreno3D.casilla * 0.4)


func _escenario() -> void:
	await cargar(ESCENA)
	if maqueta == null:
		return
	var tb: Node = _pieza("cat3_tb")
	var rj: Node = _pieza("cat3_rj")
	_ok("están las tablas y la reja", tb != null and rj != null)
	if tb == null or rj == null:
		return
	for el in ["wind", "ice"]:
		tb.call("on_spell_hit", load("res://nucleo/%s_rune.tres" % el) as RuneData)
	_ok("el aire y el hielo no las dañan", float(tb.get("desgaste")) < 0.01, "%.2f" % float(tb.get("desgaste")))
	Repertoire.max_glifos = maxi(Repertoire.max_glifos, Repertoire._sigils.size() + 1)
	Repertoire.unlock_sigil("flecha")
	Repertoire.unlock_element("tierra")          # en la ruta aquí solo hay fuego y agua: es para quien vuelva con ella
	# El primer chorro, al lado malo: entre los dos lados casi no queda diferencia y la presión ya no ayuda.
	_agua([Vector2i(32, 9), Vector2i(33, 9), Vector2i(34, 9)], 2.0)
	await avanzar_s(3.0)
	_ok("con eso sigue cerrada", not bool(rj.get("abierta")) and not bool(tb.get("rota")), "lados %s, agua en el lado bajo %s" % [str(tb.call("profundidades_lados")), str(profundidades([Vector2i(32, 9), Vector2i(33, 9), Vector2i(34, 9)]))])
	var tiros: int = 0
	while not bool(tb.get("rota")) and tiros < 7:
		if not lanzar_a_celda("tierra", ["flecha"], Vector2i(31, 9), Vector2i(31, 11)):
			_ok("sale la tierra", false)
			break
		tiros += 1
		await avanzar_s(2.0)
	_ok("la tierra las parte en pocas flechas", bool(tb.get("rota")) and tiros >= 2 and tiros <= 5, "%d flechas, desgaste %.2f" % [tiros, float(tb.get("desgaste"))])
	for i in range(20):
		if bool(rj.get("abierta")):
			break
		await avanzar_s(1.0)
	_ok("pasa el agua y se abre la reja", bool(rj.get("abierta")))

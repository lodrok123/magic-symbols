extends "res://herramientas/escenario_base.gd"
## 11/12/2026 · SALIR AL ENCUENTRO (MS-341, Pablo: «los enemigos deben ser visibles para fomentar la preparación salvo casos especiales (emboscadas o
## jefes)»). En PtCombate2, con la jugadora en la puerta de una sala grande, los enemigos de su vigía salen hasta tenerla delante, se plantan un momento
## sin atacar y luego pelean. Los limos (IA propia) se despiertan y van hacia ella. Sin ventana:
##   godot --headless --path . --script res://herramientas/escenario_sale_al_encuentro.gd

const VigiaPuzle = preload("res://escenas/puzle.gd").VigiaPuzle


func _escenario() -> void:
	kit_de_pruebas = true
	await cargar("res://escenas/PruebaPtCombate2.tscn", true)
	var vgs: Array = []
	for n in root.find_children("*", "", true, false):
		if n is VigiaPuzle:
			vgs.append(n)
	_ok("0 hay vigías en PtCombate2", vgs.size() >= 5, "%d" % vgs.size())

	# 1 · coraza_en_el_charco: dos corazas a 7 filas de la puerta (30, 18).
	var vg: Node = _vigia_de(vgs, Vector2i(28, 11))
	_ok("1 el vigía de las corazas tiene `sale` de serie", vg != null and bool(vg.sale))
	if vg == null:
		return
	var vida0: float = float(jugador.get("vida"))
	colocar_jugador(Vector2i(30, 18))
	await avanzar_s(0.5)
	var salen: int = 0
	for e in vg.vistos:
		if is_instance_valid(e) and (e.saliendo or e.plantado > 0.0):
			salen += 1
	_ok("1 al llegar ella a la puerta salen los dos", bool(vg._salido) and salen == 2, "salen %d" % salen)
	await avanzar_s(1.5)
	_ok("1 mientras salen no la atacan", is_equal_approx(float(jugador.get("vida")), vida0), "vida %.1f → %.1f" % [vida0, float(jugador.get("vida"))])
	var plantados: int = 0
	for paso in range(40):
		await avanzar_s(0.1)
		for e in vg.vistos:
			if is_instance_valid(e) and e.plantado > 0.0:
				plantados = maxi(plantados, 1)
	_ok("1 se plantan antes de pelear (SALE_PAUSA)", plantados > 0)
	var lejos: float = 0.0
	for e in vg.vistos:
		if is_instance_valid(e):
			lejos = maxf(lejos, (e as Node3D).global_position.distance_to((jugador as Node3D).global_position))
	_ok("1 a los 6 s están a la vista (≤ 5 u de ella)", lejos <= 5.0, "el más lejano a %.1f u" % lejos)
	var pelean: int = 0
	for e in vg.vistos:
		if is_instance_valid(e) and not e.saliendo and e.plantado <= 0.0 and e.objetivo != null:
			pelean += 1
	_ok("1 después pelean (la persiguen)", pelean == 2, "%d" % pelean)

	# 2 · brasa_y_agua: los limos tienen IA propia; se despiertan y se acercan. El arquero es de puesto (`puesto=si`): no sale.
	var vl: Node = _vigia_de(vgs, Vector2i(44, 13))
	_ok("2 el vigía de los limos", vl != null)
	if vl == null:
		return
	var antes: Dictionary = {}
	for e in vl.vistos:
		if is_instance_valid(e):
			antes[e] = (e as Node3D).global_position
	colocar_jugador(Vector2i(46, 18))
	await avanzar_s(4.0)
	var acercan: int = 0
	var arquero_quieto: bool = true
	for e in antes.keys():
		if not is_instance_valid(e):
			continue
		var p: Vector3 = (jugador as Node3D).global_position
		if e.arquero:
			arquero_quieto = arquero_quieto and not e.saliendo and (e as Node3D).global_position.distance_to(antes[e]) < 0.5
		elif (e as Node3D).global_position.distance_to(p) < (antes[e] as Vector3).distance_to(p) - 1.0:
			acercan += 1
	_ok("2 los dos limos se acercan a ella", acercan == 2, "%d" % acercan)
	_ok("2 el arquero de puesto no sale", arquero_quieto)


func _vigia_de(vgs: Array, celda: Vector2i) -> Node:
	for v in vgs:
		if (v.de as Array).has(celda):
			return v
	return null

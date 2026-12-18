extends "res://herramientas/escenario_base.gd"
## 15/12/2026 · Escora: la balsa lleva una roca; a flote y parada, la tierra la hace rodar a la casilla vecina si es suelo; la roca pisa la placa.
##   godot --headless --path . --script res://herramientas/escenario_balsa_escora.gd

const TIERRA := preload("res://nucleo/earth_rune.tres")
const AGUA := preload("res://nucleo/water_rune.tres")


func _navegar(b: Balsa3D, hasta: Callable, pasos: int = 3000) -> void:
	for i in range(pasos):
		b._physics_process(1.0 / 60.0)
		if hasta.call():
			return


func _escenario() -> void:
	await cargar("res://laboratorios/BalsaEscora.tscn", true, 3000)
	if _fallos: return
	await avanzar(5)
	var lab = maqueta.get_node("Reglas")
	var sala: Puzle3D = lab.puzles
	_ok("Montaje sin avisos", sala != null and sala.avisos.is_empty(), str(sala.avisos) if sala != null else "")
	var b: Balsa3D = lab.balsa
	var placa = sala.nodo("placa")
	var cofre = sala.nodo("cofre")
	_ok("Piezas", b != null and placa != null and cofre != null)
	if _fallos: return
	var zona: Area3D = b.get_node("ZonaEscora")
	_ok("La balsa lleva la roca y se ve", b.lleva_roca and b.get_node("RocaCarga").visible and b.roca_tam == "mediana")
	_ok("En seco no escora: la tierra no le hace nada", not zona.spell_reacts(TIERRA) and not b.escorar(Vector2i(0, -1)))
	var sim := Terreno3D.agua_sim
	for c in b.ruta:
		sim.llenar_casilla(c, Terreno3D.y_pies(c) + 0.7)
	await _navegar(b, func(): return b.velocidad_actual > 0.01, 600)
	_ok("Navegando no escora", b.flota and not b.escorar(Vector2i(0, -1)))
	await _navegar(b, func(): return b.atracada)
	_ok("Atraca con la roca encima", b.atracada and b.lleva_roca and b.celda_actual() == Vector2i(8, 8))
	_ok("Atracada reacciona a la tierra y no al agua", zona.spell_reacts(TIERRA) and not zona.spell_reacts(AGUA))
	_ok("La placa está libre y el cofre sellado", not placa.activo and not cofre.call("sellado_cumplido"))
	# Hacia el cauce (oeste): escora, pero no hay suelo y la roca vuelve.
	zona.on_spell_hit(TIERRA, Vector3(-1, 0, 0.2))
	_ok("La tierra la hace escorar", b.escorando and b.get_node("CunaTierra").visible)
	await _navegar(b, func(): return absf(b.rotation.z) > 0.15, 200)
	_ok("La inclinación se ve (más de 8°) hacia el oeste", b.rotation.z > 0.15, "%.2f rad" % b.rotation.z)
	await _navegar(b, func(): return not b.escorando, 300)
	_ok("Hacia el cauce la roca no cae: vuelve al centro", b.lleva_roca and b.escoras_fallidas == 1 and b.get_node("RocaCarga").position.length() < 0.2 and not b.get_node("CunaTierra").visible)
	# Hacia la placa (norte).
	zona.on_spell_hit(TIERRA, Vector3(0.1, 0, -1))
	await _navegar(b, func(): return not b.escorando, 300)
	var roca := b.get_parent().get_node_or_null("balsa_roca") as BloqueEmpujable3D
	_ok("Hacia la placa la roca rueda a la orilla", not b.lleva_roca and roca != null and roca.celda == Vector2i(8, 7) and not b.get_node("RocaCarga").visible)
	_ok("La balsa vuelve a estar derecha", absf(b.rotation.z) < 0.05 and absf(b.rotation.x) < 0.05)
	await avanzar_s(1.0)
	_ok("La roca pisa la placa", placa.activo, "peso %s" % (roca.peso_valor if roca != null else "?"))
	_ok("El cofre queda libre", cofre.call("sellado_cumplido"))
	_ok("Sin roca ya no reacciona", not zona.spell_reacts(TIERRA) and not b.escorar(Vector2i(0, 1)))
	# Las balsas de siempre no cambian.
	var normal := Balsa3D.new()
	_ok("Sin `roca=` no hay roca ni zona de escora", not normal.lleva_roca and normal.roca_tam == "")
	normal.free()
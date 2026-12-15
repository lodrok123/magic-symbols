extends "res://herramientas/escenario_base.gd"
## 15/12/2026 · Torno con contrapeso: el molino solo no abre, la roca chica sola tampoco, juntos sí; al parar el molino la reja baja; la roca grande la deja abierta.
##   godot --headless --path . --script res://herramientas/escenario_torno_contrapeso.gd

const AGUA := preload("res://nucleo/water_rune.tres")


func _peso(valor: float, c: Vector2i) -> Node3D:
	var n := Node3D.new()
	n.add_to_group("peso")
	n.set_meta("peso_valor", valor)
	maqueta.add_child(n)
	n.global_position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	return n


func _escenario() -> void:
	await cargar("res://laboratorios/TornoContrapeso.tscn", true, 3000)
	if _fallos: return
	await avanzar(5)
	var lab = maqueta.get_node("Reglas")
	var sala: Puzle3D = lab.puzles
	_ok("Montaje sin avisos", sala != null and sala.avisos.is_empty(), str(sala.avisos) if sala != null else "")
	var cesta := sala.nodo("cesta") as PesoColgante3D
	var molino := sala.nodo("molino") as Molino3D
	var reja = sala.nodo("reja")
	var chica: Node3D = sala.nodo("chica")
	var grande: Node3D = sala.nodo("grande")
	_ok("Piezas", cesta != null and molino != null and reja != null and chica != null and grande != null)
	if _fallos: return
	_ok("La cesta tiene el molino enlazado y su soga", cesta._molino == molino and cesta.get_node_or_null("SogaMolino") != null and is_equal_approx(cesta.ayuda_peso, 1.0))
	_ok("Rocas de 1 y de 2", is_equal_approx(float(chica.get("peso_valor")), 1.0) and is_equal_approx(float(grande.get("peso_valor")), 2.0), "%s y %s" % [chica.get("peso_valor"), grande.get("peso_valor")])
	await avanzar_s(1.0)
	_ok("En reposo: reja cerrada", not reja.abierta and not cesta.tirando)
	# 1) El molino solo.
	molino.on_spell_hit(AGUA, Vector3.RIGHT)
	await avanzar_s(2.5)
	_ok("El agua pone a girar el molino y la cesta lo nota", molino.activo and cesta.ayudando)
	_ok("El molino solo no abre la reja", not reja.abierta and not cesta.tirando, "carga %.1f" % cesta.carga)
	var t := reloj.t
	while molino.activo and reloj.t - t < 30.0:
		await avanzar(10)
	_ok("El molino se para solo", not molino.activo and not cesta.ayudando, "%.1f s" % (reloj.t - t))
	# 2) La roca chica sola.
	var c_cesta: Vector2i = cesta.celda
	chica.global_position = Terreno3D.centro_de(c_cesta, chica.global_position.y)
	await avanzar_s(2.0)
	_ok("La roca chica sola no abre", is_equal_approx(cesta.carga, 1.0) and not reja.abierta, "carga %.1f" % cesta.carga)
	# 3) Roca chica + molino.
	molino.on_spell_hit(AGUA, Vector3.RIGHT)
	t = reloj.t
	while not reja.abierta and reloj.t - t < 8.0:
		await avanzar(5)
	_ok("Roca chica + molino: la reja abre", reja.abierta and cesta.tirando, "%.1f s tras el agua" % (reloj.t - t))
	var t_abre := reloj.t
	while reja.abierta and reloj.t - t_abre < 40.0:
		await avanzar(5)
	var abierta_s: float = reloj.t - t_abre
	_ok("Al parar el molino la reja vuelve a cerrar", not reja.abierta and not cesta.tirando)
	_ok("Da tiempo a cruzar (más de 3 s abierta) y no se eterniza (menos de 15)", abierta_s > 3.0 and abierta_s < 15.0, "%.1f s" % abierta_s)
	# 4) La roca grande sola: abierta sin molino y para siempre.
	chica.global_position = Terreno3D.centro_de(Vector2i(8, 6), chica.global_position.y)
	grande.global_position = Terreno3D.centro_de(c_cesta, grande.global_position.y)
	await avanzar_s(4.0)
	_ok("La roca grande abre sin molino", reja.abierta and not cesta.ayudando)
	await avanzar_s(8.0)
	_ok("Y la reja no vuelve a bajar", reja.abierta)
	# Las cestas de siempre no cambian.
	var normal := PesoColgante3D.new()
	_ok("Sin `molino=` no hay ayuda", not normal.ayudando and normal._molino == null)
	normal.free()
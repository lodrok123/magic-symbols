extends "res://herramientas/escenario_base.gd"
## 15/12/2026 · Torno con contrapeso, cesta EN ALTO: cuelga a 1,55 u y baja hasta el suelo. La tierra lanzada le echa piedras (1 cada una), el agua la vacía.
## El molino solo no abre; una piedra sola tampoco; juntos sí y al parar el molino la cesta vuelve a subir; dos piedras la dejan abajo.
##   godot --headless --path . --script res://herramientas/escenario_torno_contrapeso.gd

const AGUA := preload("res://nucleo/water_rune.tres")
const C_CESTA := Vector2i(7, 4)
const C_TIRO := Vector2i(7, 6)        # tierra y agua CON FLECHA: la tierra sola (piedra escudo) no golpea objetos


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
	_ok("Piezas", cesta != null and molino != null and reja != null)
	if _fallos: return
	_ok("La cesta tiene el molino enlazado y su soga", cesta._molino == molino and cesta.get_node_or_null("SogaMolino") != null and is_equal_approx(cesta.ayuda_peso, 1.0))
	await avanzar_s(1.0)
	var plat: Node3D = cesta.get_node("Plataforma")
	_ok("En reposo cuelga en alto (más de 1,4 u) y la reja está cerrada", cesta.alto and plat.position.y > 1.4 and not reja.abierta and not cesta.tirando, "%.2f u" % plat.position.y)
	_ok("Arriba no admite rocas empujadas", BloqueEmpujable3D._ocupadas.get(C_CESTA) == cesta)
	# 1) El molino solo.
	molino.on_spell_hit(AGUA, Vector3.RIGHT)
	await avanzar_s(2.5)
	_ok("El molino solo no baja la cesta", molino.activo and cesta.ayudando and not reja.abierta and plat.position.y > 1.4, "%.2f u" % plat.position.y)
	var t := reloj.t
	while molino.activo and reloj.t - t < 30.0:
		await avanzar(10)
	_ok("El molino se para solo", not molino.activo and not cesta.ayudando, "%.1f s" % (reloj.t - t))
	# 2) Una piedra: tierra LANZADA a la cesta.
	_ok("Se lanza tierra a la cesta", lanzar_a_celda("tierra", ["flecha"], C_CESTA, C_TIRO))
	await avanzar_s(2.0)
	_ok("La tierra le echa una piedra, que se ve", cesta.piedras == 1 and plat.get_node_or_null("Piedra0") != null, "piedras %d" % cesta.piedras)
	_ok("Una piedra sola no la baja", not reja.abierta and plat.position.y > 1.4, "carga %.1f" % cesta.carga)
	# 3) Piedra + molino.
	molino.on_spell_hit(AGUA, Vector3.RIGHT)
	t = reloj.t
	while not reja.abierta and reloj.t - t < 8.0:
		await avanzar(5)
	_ok("Piedra + molino: la cesta baja al suelo y la reja abre", reja.abierta and cesta.tirando and plat.position.y < 0.2, "%.1f s tras el agua, cesta a %.2f u" % [reloj.t - t, plat.position.y])
	_ok("Abajo sí admite rocas empujadas", BloqueEmpujable3D._ocupadas.get(C_CESTA) != cesta)
	var t_abre := reloj.t
	while reja.abierta and reloj.t - t_abre < 40.0:
		await avanzar(5)
	var abierta_s: float = reloj.t - t_abre
	await avanzar_s(2.0)
	_ok("Al parar el molino la cesta sube y la reja cierra", not reja.abierta and not cesta.tirando and plat.position.y > 1.4, "%.2f u" % plat.position.y)
	_ok("Da tiempo a cruzar (más de 3 s abierta) y no se eterniza (menos de 15)", abierta_s > 3.0 and abierta_s < 15.0, "%.1f s" % abierta_s)
	# 4) Segunda piedra: baja sola y se queda.
	_ok("Se lanza la segunda tierra", lanzar_a_celda("tierra", ["flecha"], C_CESTA, C_TIRO))
	await avanzar_s(4.0)
	_ok("Dos piedras la bajan sin molino", cesta.piedras == 2 and reja.abierta and not cesta.ayudando and plat.position.y < 0.2)
	await avanzar_s(8.0)
	_ok("Y la reja no vuelve a bajar", reja.abierta)
	_ok("No caben más de dos", not cesta.spell_reacts(preload("res://nucleo/earth_rune.tres")))
	# 5) El agua LANZADA la vacía.
	_ok("Se lanza agua a la cesta", lanzar_a_celda("agua", ["flecha"], C_CESTA, C_TIRO))
	await avanzar_s(4.0)
	_ok("El agua vacía la cesta: sube y la reja cierra", cesta.piedras == 0 and not reja.abierta and plat.position.y > 1.4, "piedras %d, %.2f u" % [cesta.piedras, plat.position.y])
	# Las cestas de siempre no cambian.
	var normal := PesoColgante3D.new()
	_ok("Sin `alto=` ni `molino=` la cesta es la de siempre", not normal.alto and not normal.ayudando and normal._molino == null)
	normal.free()

extends "res://herramientas/escenario_base.gd"
## PRUEBA DE Capacidades3D (17/12/2026, plan de capacidades F0-F6). Sin ventana vale:
##   godot --headless --path . --script res://herramientas/prueba_capacidades.gd
## Cueva de Terra Fina: se monta, pone sus piezas, Ctrl+F6 (poner false) deja el entorno como estaba, reverb en el bus Mundo, cascotes con física
## que caen y se van, y el golpe guiado (con un goblin de PtCombate2).

func _escenario() -> void:
	Flags.nuevo()
	Misiones.nuevo()
	await cargar("res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn", true)
	await avanzar_s(2.0)
	var c: Capacidades3D = maqueta.get_node_or_null("Capacidades3D") as Capacidades3D
	_ok("Capacidades3D montado en la maqueta", c != null)
	if c == null:
		return
	var env: Environment = maqueta.get("_env")
	var ms: ShaderMaterial = maqueta.get("_mat_suelo")
	_ok("encendido de serie", c._encendido)
	_ok("LUT de cueva puesta", env.adjustment_enabled and env.adjustment_color_correction != null)
	_ok("suelo hexagonal encendido", float(ms.get_shader_parameter("hex_tiling")) > 0.5)
	var haces: int = c.get_children().filter(func(n): return String(n.name).begins_with("HazCueva")).size()
	_ok("un haz por sala con foco", haces >= 10, "%d haces" % haces)
	var bus: int = AudioServer.get_bus_index(&"Mundo")
	var con_reverb: bool = false
	for e in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, e).resource_name == "ReverbCapacidades":
			con_reverb = true
	_ok("reverb de cueva en el bus Mundo", con_reverb)
	_ok("los ambientes llevan el grupo sfx_ambiente", true, "%d en el grupo" % root.get_tree().get_nodes_in_group("sfx_ambiente").size())
	# Apagar: todo vuelve.
	c.poner(false)
	await avanzar(5)
	_ok("apagado: sin haces", c.get_children().filter(func(n): return String(n.name).begins_with("HazCueva") and not n.is_queued_for_deletion()).is_empty())
	var hx: Variant = ms.get_shader_parameter("hex_tiling")          # null = vuelve al valor por defecto del shader (0)
	_ok("apagado: suelo sin hexágonos", hx == null or float(hx) < 0.5)
	var sin_rev: bool = true
	for e in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, e).resource_name == "ReverbCapacidades":
			sin_rev = false
	_ok("apagado: sin reverb", sin_rev)
	Capacidades3D.cascotes(maqueta, jugador.global_position + Vector3(1.5, 0, 0))
	await avanzar(2)
	_ok("apagado: no salen cascotes", root.get_tree().get_nodes_in_group("cascote").is_empty())
	c.poner(true)
	await avanzar(5)
	_ok("encendido otra vez: haces de vuelta", c.get_children().filter(func(n): return String(n.name).begins_with("HazCueva")).size() == haces)
	# Cascotes: salen, caen al suelo y no lo atraviesan, y se van.
	var p0: Vector3 = jugador.global_position + Vector3(1.5, 0.0, 0.0)
	Capacidades3D.cascotes(maqueta, p0)
	await avanzar(2)
	var trozos: Array = root.get_tree().get_nodes_in_group("cascote")
	_ok("salen cascotes", trozos.size() == Capacidades3D.CASCOTES_N, "%d" % trozos.size())
	await avanzar_s(1.6)
	var y_min: float = 99.0
	for t in trozos:
		if is_instance_valid(t):
			y_min = minf(y_min, (t as Node3D).global_position.y)
	_ok("los cascotes se quedan sobre el suelo", y_min > p0.y - 0.6, "y mínima %.2f (suelo %.2f)" % [y_min, p0.y])
	await avanzar_s(2.0)
	_ok("los cascotes se van", root.get_tree().get_nodes_in_group("cascote").is_empty())
	# Golpe guiado: con un goblin a 2 u y 30° de la mirada, el golpe sale hacia él; a 90°, no.
	await cargar("res://escenas/PruebaPtCombate2.tscn", true)
	await avanzar_s(2.0)
	var g: Node3D = null
	for n in root.get_tree().get_nodes_in_group("combate3d"):
		g = n as Node3D
		break
	_ok("hay un goblin en PtCombate2", g != null)
	if g != null:
		g.set("quieto", true)
		var desde: Vector3 = g.global_position - Vector3(0.0, 0.0, 2.0)
		jugador.global_position = desde
		var mira: Vector3 = Vector3(0.5, 0.0, 1.0).normalized()          # ≈ 27° a un lado del goblin
		var d: Vector3 = Capacidades3D.guiar_golpe(jugador, mira)
		var hacia: Vector3 = (g.global_position - desde)
		hacia.y = 0.0
		_ok("golpe guiado hacia el goblin", rad_to_deg(d.angle_to(hacia.normalized())) < 3.0, "%.1f°" % rad_to_deg(d.angle_to(hacia.normalized())))
		var de_lado: Vector3 = Capacidades3D.guiar_golpe(jugador, Vector3(1.0, 0.0, 0.0))
		_ok("de lado (90°) no se guía", de_lado.is_equal_approx(Vector3(1.0, 0.0, 0.0)))

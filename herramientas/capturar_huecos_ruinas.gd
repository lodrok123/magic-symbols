extends "res://herramientas/escenario_base.gd"
## 7/12/2026 · CAPTURAS de los huecos cerrados entre salas de las ruinas de interior (no es prueba): tierra oscura con hojarasca y cascotes en vez de prado.
##   godot --path . --script res://herramientas/capturar_huecos_ruinas.gd -- PruebaRuinasGlifos        (fotos en docs/capturas/huecos_ruinas/)
const SALIDA: String = "res://docs/capturas/huecos_ruinas/"


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var escena: String = args[0] if not args.is_empty() else "PruebaRuinasGlifos"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	await cargar("res://escenas/%s.tscn" % escena, true)
	if maqueta == null:
		_ok("carga", false)
		return
	await avanzar(60)
	var huecos: Dictionary = load("res://presentacion/exterior_ruinas_3d.gd").huecos_cerrados(maqueta)
	print("Huecos cerrados: %d casillas" % huecos.size())
	# un hueco por componente: la casilla de suelo más cercana (al sur, que la cámara mira desde ahí)
	var hechos: Array = []
	var i: int = 0
	for c in huecos:
		var hc: Vector2i = c
		var cerca: bool = false
		for h in hechos:
			cerca = cerca or (h as Vector2i).distance_to(hc) < 6.0
		if cerca:
			continue
		for d in [Vector2i(0, 2), Vector2i(0, 3), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, -2)]:
			if String(maqueta.call("_letra", hc + d)) != "#" and String(maqueta.call("_letra", hc + d)) != " ":
				colocar_jugador(hc + d)
				await avanzar(45)
				root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(SALIDA + "%s_%d_%d_%d.png" % [escena, i, hc.x, hc.y]))
				hechos.append(hc)
				i += 1
				break
		if i >= 3:
			break
	print("Fotos en ", ProjectSettings.globalize_path(SALIDA))

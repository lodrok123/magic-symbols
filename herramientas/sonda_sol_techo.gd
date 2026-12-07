extends "res://herramientas/escenario_base.gd"
## 7/12/2026 · SONDA (no es prueba): en una escena de ruinas con techo de sombra, la dirección del sol y la altura del techo, para saber dónde cae el
## charco de luz de un boquete (desplazado respecto al agujero). Uso: godot --headless --path . --script res://herramientas/sonda_sol_techo.gd -- PruebaRuinasCompactas
func _escenario() -> void:
	var lista: PackedStringArray = OS.get_cmdline_user_args()
	var nombre: String = lista[0] if not lista.is_empty() else "PruebaRuinasCompactas"
	await cargar("res://escenas/%s.tscn" % nombre, true)
	await avanzar(30)
	for n in maqueta.find_children("*", "DirectionalLight3D", true, false):
		var d: DirectionalLight3D = n
		var dir: Vector3 = -d.global_transform.basis.z
		print("SOL %s visible=%s energia=%.2f sombra=%s dir=%s" % [d.get_path(), d.is_visible_in_tree(), d.light_energy, d.shadow_enabled, str(dir)])
	for n in maqueta.find_children("*echo*", "Node3D", true, false):
		var aabb := AABB()
		if n is GeometryInstance3D:
			aabb = (n as GeometryInstance3D).get_aabb()
		print("TECHO %s y=%.3f aabb=%s" % [n.get_path(), (n as Node3D).global_position.y, str(aabb)])
	print("SUELO y_pies(5,5)=%.3f  S=2.3" % Terreno3D.y_pies(Vector2i(5, 5)))
	print("FALLOS: 0")

extends "res://herramientas/escenario_base.gd"
## 14/12/2026 · RF07: FOTOS del embrague del molino en el juego, con la cámara real (laboratorio de puzles de agua). NECESITA VENTANA.
##   engranado.png: la corriente mueve la rueda y el piñón está metido · libre.png: la rueda gira pero no llega al umbral y el piñón está separado.
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_molino_embrague.gd -- [carpeta absoluta]

var DIR: String = "E:/magic-symbols/output/rf07"


func _foto(nombre: String) -> void:
	await avanzar(3)
	root.get_viewport().get_texture().get_image().save_png(DIR + "/" + nombre + ".png")
	print("[foto] ", nombre)


func _escenario() -> void:
	kit_de_pruebas = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		DIR = args[0]
	DirAccess.make_dir_recursive_absolute(DIR)
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://laboratorios/LabPuzlesAgua3D.tscn", true)
	if maqueta == null:
		return
	for n in root.find_children("*", "PanelContainer", true, false):
		if String(n.get_path()).contains("Atajos"):
			(n as CanvasItem).visible = false
	var mo: Molino3D = null
	for m in maqueta.find_children("*", "Molino3D", true, false):
		if not (m as Molino3D).vapor and not (m as Molino3D).atasco:
			mo = m
			break
	_ok("hay un molino de agua normal", mo != null)
	if mo == null:
		return
	var cm: Vector2i = Terreno3D.celda_de(mo.global_position)
	colocar_jugador(cm + Vector2i(-1, 0))
	for capa in root.find_children("*", "CanvasLayer", true, false):
		(capa as CanvasLayer).visible = false
	await avanzar_s(4.0)
	print("[molino] vertical=", mo.vertical, " velocidad=", mo.velocidad, " activo=", mo.activo, " pinon_x=", mo.pinon().position.x)
	if not mo.activo:
		mo.on_spell_hit(load("res://nucleo/water_rune.tres"), Vector3(0, 0, -1))
		await avanzar_s(2.5)
	_ok("engranado: el piñón está metido", mo.activo and absf(absf(mo.pinon().position.x) - Molino3D.X_PINON) < 0.03, "x %.2f" % mo.pinon().position.x)
	await _foto("engranado")
	# Girando libre: se sube el umbral para que la misma corriente ya no baste. La rueda sigue girando.
	mo.umbral = 50.0
	mo.set("_t_impulso", 0.0)
	await avanzar_s(0.6)
	_ok("libre: gira y el piñón está separado", not mo.activo and absf(mo.velocidad) > 0.05 and absf(mo.pinon().position.x) > Molino3D.X_PINON + 0.1, "ω %.2f · x %.2f" % [mo.velocidad, mo.pinon().position.x])
	await _foto("libre")

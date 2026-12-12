extends "res://herramientas/escenario_base.gd"
## Diagnóstico de la «lámina negra» de la orilla de un río (Pablo, 12/12/2026): una vista alta de la ribera, para ver si la sombra del
## dosel se monta en las orillas. Necesita ventana. Sin argumentos mira el arroyo de la cabaña:
##   godot --path . --script res://herramientas/cabana_kit/diag_orilla.gd
##   godot --path . --script res://herramientas/cabana_kit/diag_orilla.gd -- res://escenas/PruebaBosquePiloto01.tscn 21 12 bosque01_despues
const DIR: String = "res://docs/conceptos/cabana_guardabosques/juego/diag"


func _foto(nombre: String) -> void:
	await avanzar(8)
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(DIR) + "/" + nombre + ".png")
	print("captura: ", nombre)


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var escena: String = a[0] if a.size() > 0 else "res://escenas/PruebaCabanaGuardabosques.tscn"
	var casilla := Vector2i(int(a[1]), int(a[2])) if a.size() > 2 else Vector2i(21, 11)
	var nombre: String = a[3] if a.size() > 3 else "a_todo"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.get_window().size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(escena, false)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(30)
	colocar_jugador(casilla)
	await avanzar(80)
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var cam := Camera3D.new()
	maqueta.add_child(cam)
	cam.fov = cj.fov
	cam.global_transform = cj.global_transform
	cam.global_position += cj.global_transform.basis.z * 9.0 + Vector3(3.0, 0, -2.0)
	cam.current = true
	await _foto(nombre)

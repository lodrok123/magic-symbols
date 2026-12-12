extends "res://herramientas/escenario_base.gd"
## Diagnóstico de la línea recta de la arena de la orilla (Pablo, 12/12/2026): vista cenital y cercana de un punto, entera y ocultando
## cada candidato. Necesita ventana.
##   godot --path . --script res://herramientas/cabana_kit/diag_linea.gd -- <escena> <x casilla> <y casilla> <alto> [ocultar]
const DIR: String = "res://docs/conceptos/cabana_guardabosques/juego/diag"


func _foto(nombre: String) -> void:
	await avanzar(6)
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(DIR) + "/" + nombre + ".png")
	print("captura: ", nombre)


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var escena: String = a[0]
	var punto := Vector3(float(a[1]) * 2.3, 1.0, float(a[2]) * 2.3)
	var alto: float = float(a[3])
	root.get_window().size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(escena, false)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(30)
	colocar_jugador(Vector2i(int(float(a[1])) - 2, int(float(a[2]))))
	await avanzar(80)
	var cam := Camera3D.new()
	maqueta.add_child(cam)
	cam.fov = 50.0
	cam.global_position = punto + Vector3(0.0, alto, alto * 0.45)
	cam.look_at(punto)
	cam.current = true
	await _foto("linea_0_todo")
	if a.size() > 4:
		var n := 1
		for g in maqueta.find_children("*", "GeometryInstance3D", true, false):
			var gi := g as GeometryInstance3D
			if not gi.is_visible_in_tree():
				continue
			var caja: AABB = gi.global_transform * gi.get_aabb()
			if not caja.grow(0.3).has_point(Vector3(punto.x, clampf(punto.y, caja.position.y, caja.end.y), punto.z)) or caja.position.y > 2.0:
				continue
			print("CAND %d %s capas %d y %.2f..%.2f tam %.1fx%.1f" % [n, gi.get_path(), gi.layers, caja.position.y, caja.end.y, caja.size.x, caja.size.z])
			gi.visible = false
			await _foto("linea_%d" % n)
			gi.visible = true
			n += 1

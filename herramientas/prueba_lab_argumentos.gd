extends SceneTree
## PRUEBA de arrancar el laboratorio de humanoides en un personaje y un clip (28/12/2026, tools\ver_hondero.cmd):
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_lab_argumentos -Extra "goblin_hondero DisparoHonda"

var _fallos: int = 0


func _ok(c: bool, m: String) -> void:
	print("OK    " if c else "FALLO ", m)
	if not c:
		_fallos += 1


func _initialize() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.is_empty():          # 01/01/2027: lo que se prueba es que el laboratorio lee esos dos argumentos; sin ellos no hay nada que mirar (antes salía en rojo en la batería)
		print("SALTADA: prueba_lab_argumentos pide personaje y clip: tools\\gd_claude.ps1 prueba_lab_argumentos -Extra \"goblin_hondero DisparoHonda\"")
		quit(0)
		return
	_ok(a.size() >= 2, "la prueba recibe personaje y clip: %s" % [a])
	if a.size() >= 2:
		var lab: Node = (load("res://laboratorios/LabHumanoide3D.tscn") as PackedScene).instantiate()
		root.add_child(lab)
		for _i in 30:
			await process_frame
		_ok(lab.get("_id") == a[0], "personaje: %s" % lab.get("_id"))
		_ok(lab.get("_clip") == a[1], "clip: %s" % lab.get("_clip"))
		_ok(lab.get("_pj") != null, "montado como en el juego (Pj3D)")
		var ap: AnimationPlayer = lab.get("_ap")
		_ok(ap != null and ap.is_playing() and String(ap.current_animation) == a[1], "se está reproduciendo")
		var p0: float = ap.current_animation_position
		await create_timer(0.3).timeout
		_ok(ap.current_animation_position != p0, "avanza (%.2f -> %.2f s)" % [p0, ap.current_animation_position])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

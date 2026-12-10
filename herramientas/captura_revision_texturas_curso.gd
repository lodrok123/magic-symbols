extends SceneTree

## Fotos de la revisión de texturas del curso (laboratorios/lab_texturas_curso.gd, Ctrl+T en LabVfxComparativa3D), 10/12/2026.
## Pone la revisión en el lab y saca una foto por fila (las cuatro copias) y una de cerca. Necesita ventana; no espera clics.
##   godot --path . --script res://herramientas/captura_revision_texturas_curso.gd -- [carpeta]

const Revision = preload("res://laboratorios/lab_texturas_curso.gd")

var _dir: String = "docs/capturas/vfx_curso_2026-12-10/lab"


func _initialize() -> void:
	_correr()


func _correr() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() > 0:
		_dir = a[0]
	if not _dir.is_absolute_path():
		_dir = ProjectSettings.globalize_path("res://" + _dir)
	DirAccess.make_dir_recursive_absolute(_dir)
	root.get_window().size = Vector2i(1600, 900)
	root.get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var lab: Node3D = (load("res://laboratorios/LabVfxComparativa3D.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(lab)
	await _seg(0.4)
	var r: Node = Revision.alternar(lab)
	for i in Revision.FILAS.size():
		r.call("poner_fila", i)
		await _seg(1.4)
		_guardar("fila%d_%s.png" % [i + 1, Revision.FILAS[i][0]])
	r.call("poner_fila", 0)
	r.call("poner_pagina", 1)
	await _seg(1.2)
	_guardar("fila1_pagina2.png")
	r.set("zoom", 2)
	r.call("_encuadrar")
	await _seg(0.3)
	_guardar("fila1_cerca2.png")
	Revision.alternar(lab)
	await _seg(0.2)
	print("CAPTURAS en " + _dir)
	quit()


func _seg(s: float) -> void:
	await create_timer(s).timeout


func _guardar(nombre: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre))
	print("captura " + nombre)

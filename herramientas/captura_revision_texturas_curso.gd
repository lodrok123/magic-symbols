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
	if a.size() > 1 and a[1] == "todas":
		await _todas(r)
		quit()
		return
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


## «todas»: de cerca, la actual y cada candidata de cada fila (fila_0 = actual, fila_1..9 = candidatas), en dos momentos
## (a y b, 0,5 s después) para ver cuánto se mueve. Para el análisis: herramientas/analisis_texturas_curso.py.
func _todas(r: Node) -> void:
	root.get_window().size = Vector2i(720, 720)
	await process_frame
	(r.get("_rotulo") as Label).visible = false
	for i in Revision.FILAS.size():
		var clave: String = Revision.FILAS[i][0]
		r.call("poner_fila", i)
		for p in int(r.call("paginas")):
			r.call("poner_pagina", p)
			await _seg(1.4)
			var desde: int = 1 if p == 0 else 2          # la columna 1 (actual) solo en la primera página
			for z in range(desde, (r.get("_items") as Array).size() + 1):
				r.set("zoom", z)
				r.call("_encuadrar")
				await _seg(0.15)
				var n: int = 0 if z == 1 else p * 3 + z - 1
				_guardar("%s_%d_a.png" % [clave, n])
				await _seg(0.5)
				_guardar("%s_%d_b.png" % [clave, n])
			r.set("zoom", 0)


func _seg(s: float) -> void:
	await create_timer(s).timeout


func _guardar(nombre: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre))
	print("captura " + nombre)

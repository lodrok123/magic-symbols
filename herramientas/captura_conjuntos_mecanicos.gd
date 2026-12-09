extends SceneTree

var DIR: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "res://output/revision_mecanismos_2026-12-08/"
var lab: Node3D

func _initialize() -> void:
	_capturar.call_deferred()


func _capturar() -> void:
	root.size = Vector2i(1600, 1000)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	lab = load("res://laboratorios/LabConjuntosMecanicos.tscn").instantiate()
	root.add_child(lab)
	for c in lab.conjuntos:
		c.set_physics_process(false)
	await _foto("00_general")
	lab.enfocar(0)
	await _foto("01_contrapeso_retenido")
	lab.conjuntos[0].soltar()
	_avanzar(0, 0.5)
	await _foto("02_contrapeso_movimiento")
	_avanzar(0, 3.0)
	await _foto("03_contrapeso_abierto")
	lab.enfocar(1)
	await _foto("04_agua_cerrada")
	lab.conjuntos[1].poner_valvula(true)
	_avanzar(1, 0.25)
	await _foto("05_agua_en_tuberia")
	_avanzar(1, 4.0)
	await _foto("06_agua_llenando")
	_avanzar(1, 12.0)
	await _foto("07_agua_abierta")
	lab.conjuntos[1].poner_valvula(false)
	lab.conjuntos[1].poner_desague(true)
	_avanzar(1, 2.0)
	await _foto("08_agua_desague")
	_avanzar(1, 14.0)
	await _foto("09_agua_vacia")
	lab.enfocar(2)
	await _foto("10_balanza_equilibrada")
	lab.conjuntos[2].cargar_izquierda(2)
	_avanzar(2, 3.0)
	await _foto("11_balanza_izquierda")
	lab.conjuntos[2].cargar_derecha(3)
	_avanzar(2, 3.0)
	await _foto("12_balanza_derecha")
	print("CAPTURAS: 13")
	quit()


func _avanzar(indice: int, segundos: float) -> void:
	for i in range(ceili(segundos * 60)):
		lab.conjuntos[indice].actualizar(1.0 / 60.0)


func _foto(nombre: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var ruta: String = ProjectSettings.globalize_path(DIR + nombre + ".png")
	var error: Error = img.save_png(ruta)
	print("CAPTURA ", nombre, ": ", error)

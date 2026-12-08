extends SceneTree
## Fotos del LIMO elemental (E1, prototipo visual, 27/10). NECESITA VENTANA:
##   Godot --path . --resolution 1280x720 --script res://herramientas/captura_limo.gd -- [carpeta]   (por defecto res://docs/capturas/limo)

var _dir: String = "res://docs/capturas/limo"
var _e: Node3D = null


func _initialize() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "":
		_dir = a[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	var gi: FileAccess = FileAccess.open(_dir.path_join(".gdignore"), FileAccess.WRITE)
	if gi != null:
		gi.close()
	_e = (load("res://escenas/PruebaLimo.tscn") as PackedScene).instantiate()
	root.add_child(_e)
	await _esperar(1.0)
	await _foto("fila_juego")
	var l: Array = _e.limos
	# Primeros planos frontales (cámara baja, mismo ortogonal).
	_e.enfocar(l[0].global_position + Vector3(0, 0.3, 0), 1.5, 82.0)
	await _esperar(0.3)
	await _foto("cerca_neutro")
	_e.enfocar(l[1].global_position + Vector3(0, 0.3, 0), 1.5, 82.0)
	await _esperar(0.2)
	await _foto("cerca_fuego")
	_e.enfocar(l[2].global_position + Vector3(0, 0.3, 0), 1.5, 82.0)    # limo de tinta viva (8/12): agua y tierra también de cerca
	await _esperar(0.2)
	await _foto("cerca_agua")
	var pt: LimoVisual3D = _e.principal
	pt.cargar("tierra")
	_e.enfocar(pt.global_position + Vector3(0, 0.3, 0), 1.5, 82.0)
	await _esperar(0.7)
	await _foto("cerca_tierra")
	pt.cargar("")
	_e.enfocar(l[4].global_position + Vector3(0, 0.3, 0), 1.5, 82.0)
	await _esperar(0.2)
	await _foto("congelado")
	_e.enfocar(_e.grande.global_position + Vector3(0, 0.45, 0), 2.4, 82.0)
	await _esperar(0.3)
	await _foto("grande")
	# Salto, con la cámara del juego cerrada sobre el limo de pruebas.
	var p: LimoVisual3D = _e.principal
	p.cargar("agua")
	_e.enfocar(p.global_position + Vector3(1.1, 0.7, 0), 3.2, 60.0)
	await _esperar(0.6)
	p.saltar(Vector3.RIGHT)
	await _esperar(0.18 + 0.5 * 0.4)
	await _foto("salto")
	await _esperar(1.2)
	# Crecer: el mismo elemento otra vez; foto en el pico del rebote (~0,35 s).
	p.position = Vector3(0, 0, 1.6)
	p.cargar("fuego")
	_e.enfocar(p.global_position + Vector3(0, 0.5, 0), 3.4, 60.0)
	await _esperar(0.7)
	p.cargar("fuego")
	await _esperar(0.3)
	await _foto("crecer")
	await _esperar(1.5)
	print("tamano ", p.tamano)
	# División a mitad (grande → dos normales).
	p.dividir()
	await _esperar(0.32 + 0.07)
	_e.enfocar(p.global_position + Vector3(0, 0.3, 0), 4.2, 60.0)
	await process_frame
	await _foto("dividir")
	# Tercera pasada: la silueta de cada elemento de cerca (segunda fila de PruebaLimo: tierra, hielo, rayo, viento).
	for par in [["tierra", 8], ["hielo", 9], ["rayo", 10], ["viento", 11]]:
		_e.enfocar(l[par[1]].global_position + Vector3(0, 0.3, 0), 1.5, 60.0)
		await _esperar(0.3)
		await _foto("cerca_" + par[0] + "_forma")
	# Perfil y tres cuartos (neutro, fuego y agua) para ver la punta posterior.
	for vista in [["perfil", Vector3(-1.0, -0.25, 0.0)], ["tres_cuartos", Vector3(-0.7, -0.35, -0.6)]]:
		for quien in [["", l[0]], ["_fuego", l[1]], ["_agua", l[2]]]:
			var dir: Vector3 = (vista[1] as Vector3).normalized()
			var foco: Vector3 = (quien[1] as Node3D).global_position + Vector3(0, 0.3, 0)
			_e.camara.size = 1.6
			_e.camara.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), foco - dir * 40.0)
			await _esperar(0.3)
			await _foto(String(vista[0]) + String(quien[0]))
	# Salto con la tinta rezagada: en el aire y justo al aterrizar (neutro, cámara del juego cerrada).
	var sj := LimoVisual3D.new()
	_e.add_child(sj)
	sj.position = Vector3(-1.5, 0.0, 3.2)
	await _esperar(0.4)
	_e.enfocar(sj.global_position + Vector3(1.1, 0.7, 0), 3.0, 60.0)
	sj.saltar(Vector3.RIGHT)
	await _esperar(0.18 + 0.5 * 0.5)
	await _foto("salto_aire")
	await _esperar(0.5 * 0.5 + 0.03)
	await _foto("salto_aterriza")
	await _esperar(1.5)
	# Segunda pasada: fundido a medias (neutro → fuego) y grandes de agua y tierra.
	var fu := LimoVisual3D.new()
	_e.add_child(fu)
	fu.position = Vector3(0.0, 0.0, 3.0)
	await _esperar(0.3)
	fu.cargar("fuego")
	await _esperar(0.15)
	_e.enfocar(fu.global_position + Vector3(0, 0.3, 0), 1.5, 60.0)
	await process_frame
	await _foto("fundido_neutro_fuego")
	var z: float = -3.0
	for el in ["agua", "tierra"]:
		var g := LimoVisual3D.new()
		_e.add_child(g)
		g.position = Vector3(0.0, 0.0, z)
		g.cargar(el)
		await _esperar(0.5)
		g.cargar(el)
		await _esperar(1.3)
		_e.enfocar(g.global_position + Vector3(0, 0.45, 0), 2.4, 60.0)
		await _esperar(0.2)
		await _foto("grande_" + el)
		g.position = Vector3(30.0, 0.0, 0.0)
	print("fotos hechas")
	quit(0)


func _esperar(s: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		await process_frame


func _foto(nombre: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("foto " + nombre)

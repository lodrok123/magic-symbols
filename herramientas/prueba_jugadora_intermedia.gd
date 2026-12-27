extends "res://herramientas/escenario_base.gd"
## LA JUGADORA NUEVA EN EL JUEGO (3/12, Pablo: «intégrala como la nueva jugadora base»): carga el bosque de verdad y comprueba que la jugadora es
## `jugadora_intermedia`, que lleva su conjunto fijo y el atuendo de viaje, que el Vestuario la reconoce, que el atuendo del loberno (loberno_int, 20/12) se le pone,
## que una prenda del cuerpo anterior no, y que una partida guardada con la jugadora anterior la deja vestida. Además, fotos de la pantalla del juego y un recorte
## ampliado quieta, andando y lanzando. NECESITA VENTANA:
##   tools/Godot_v4.7.2-stable_win64.exe --path . --resolution 1280x720 --script res://herramientas/prueba_jugadora_intermedia.gd
## Fotos en res://docs/capturas/jugadora_intermedia_juego/.

const DIR: String = "res://docs/capturas/jugadora_intermedia_juego"
const AMPLIA: int = 4
const RECORTE: Vector2i = Vector2i(200, 240)


func _foto(nombre: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	if img == null:                                       # 27/12/2026: sin ventana no hay imagen; las comprobaciones siguen
		_aviso("sin ventana no hay foto «%s»" % nombre)
		return
	img.save_png(DIR.path_join("%s.png" % nombre))
	var pj: Node3D = jugador.get("pj") as Node3D
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	if pj != null and cam != null:
		var p: Vector2 = cam.unproject_position(pj.global_position + Vector3(0, 0.5, 0))
		var r := Rect2i(Vector2i(p) - RECORTE / 2, RECORTE).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		var c: Image = img.get_region(r)
		c.resize(c.get_width() * AMPLIA, c.get_height() * AMPLIA, Image.INTERPOLATE_LANCZOS)
		c.save_png(DIR.path_join("%s_cerca.png" % nombre))
	print("foto " + nombre)


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var gi: FileAccess = FileAccess.open(DIR.path_join(".gdignore"), FileAccess.WRITE)
	if gi != null:
		gi.close()
	Flags.nuevo()
	Estado.nuevo()
	Estado.i().agregar("atuendo_sumicio")
	Estado.i().agregar("atuendo_lobo")
	await cargar(RUTA_BOSQUE, false)
	if maqueta == null or jugador == null:
		return
	await avanzar_s(1.0)
	var pj: Pj3D = jugador.get("pj") as Pj3D
	_ok("1 la jugadora del juego es jugadora_intermedia", pj != null and pj.id == "jugadora_intermedia", pj.id if pj != null else "sin pj")
	if pj == null:
		return
	var puestas: Array = pj.ropa_puesta()
	_ok("2 lleva el atuendo de aventurera y el conjunto no cuenta como ropa puesta",
		puestas == ["aventurera_int"], str(puestas))
	_ok("3 el conjunto (camisa, pantalón y botas) va puesto debajo", Ropa3D.puesta(pj.get("_modelo") as Node3D, "conjunto_int") != null)
	pj.quitar_ropa("conjunto_int")
	_ok("4 el conjunto es fijo: quitar_ropa no lo quita", Ropa3D.puesta(pj.get("_modelo") as Node3D, "conjunto_int") != null)
	_ok("5 el Vestuario la reconoce como aventurera", Atuendos.puesto(pj) == "atuendo_aventurera", Atuendos.puesto(pj))
	# 27/12/2026: el atuendo del loberno ya existe para su cuerpo (`loberno_int`, 20/12, 2ae01be9a).
	_ok("6 el atuendo del loberno se le pone desde el Vestuario…", Atuendos.poner(pj, "atuendo_lobo"))
	_ok("6 …con la prenda de su cuerpo", pj.ropa_puesta() == ["loberno_int"], str(pj.ropa_puesta()))
	_ok("6 …y vuelve a la aventurera", Atuendos.poner(pj, "atuendo_aventurera") and pj.ropa_puesta() == ["aventurera_int"], str(pj.ropa_puesta()))
	_ok("7 una prenda del cuerpo anterior no se le puede poner suelta", not pj.poner_ropa("tunica"))
	# Lo que haría Partida al leer una partida guardada con la jugadora anterior: quitar lo puesto, intentar poner lo guardado y, si no queda nada, la de serie.
	for id in pj.ropa_puesta().duplicate():
		pj.quitar_ropa(String(id))
	for id in ["capa", "tunica"]:
		pj.poner_ropa(String(id))
	if pj.ropa_puesta().is_empty():
		pj.vestir_por_defecto()
	_ok("8 con la ropa de una partida antigua (capa, tunica) acaba con su atuendo de serie", pj.ropa_puesta() == ["aventurera_int"], str(pj.ropa_puesta()))
	# 3/12: la skin roja nueva (chaleco con zurrón y capa con esclavina) es el uniforme de Monte Sumicio de este cuerpo.
	_ok("8b el uniforme de Sumicio de su cuerpo se le pone desde el Vestuario", Atuendos.poner(pj, "atuendo_sumicio") and Atuendos.puesto(pj) == "atuendo_sumicio", str(pj.ropa_puesta()))
	await avanzar_s(0.5)
	_foto("juego_sumicio")
	_ok("8c y vuelve al atuendo de viaje", Atuendos.poner(pj, "atuendo_verde") and Atuendos.puesto(pj) == "atuendo_verde", str(pj.ropa_puesta()))
	_ok("8d recupera la aventurera", Atuendos.poner(pj, "atuendo_aventurera") and pj.ropa_puesta() == ["aventurera_int"])
	_ok("9 mide 1,0 u de alto en el juego", absf(pj.alto_modelo() * pj.scale.y - 1.0) < 0.02, "%.3f" % (pj.alto_modelo() * pj.scale.y))
	_ok("10 tiene los clips de andar, correr, voltereta y conjuro", pj.clip_de("walk") != "" and pj.clip_de("run") != "" and pj.clip_de("roll") != "" and pj.clip_de("cast") != "",
		"%s %s %s %s" % [pj.clip_de("walk"), pj.clip_de("run"), pj.clip_de("roll"), pj.clip_de("cast")])
	# Fotos: unas casillas hacia la cámara (nace entre abetos), quieta, andando y lanzando.
	var c: Vector2i = celda_jugador()
	colocar_jugador(c + Vector2i(0, 3))
	await avanzar_s(1.2)
	_foto("juego_idle")
	_tecla(KEY_D, true)
	await avanzar_s(0.45)
	_foto("juego_andar_lado")
	_tecla(KEY_D, false)
	_tecla(KEY_S, true)
	await avanzar_s(0.5)
	_foto("juego_andar_frente")
	_tecla(KEY_S, false)
	await avanzar_s(0.6)
	lanzar("fuego", [], Vector3(1, 0, 0))
	await avanzar_s(0.25)
	_foto("juego_lanzar")
	await avanzar_s(1.0)
	_foto("juego_idle_2")

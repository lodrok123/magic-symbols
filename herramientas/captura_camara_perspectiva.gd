extends "res://herramientas/escenario_base.gd"
## CAPTURAS COMPARADAS DE LA CÁMARA EN PERSPECTIVA (4/12/2026): `laboratorios/lab_camara_perspectiva_3d.gd` en dos niveles (BosqueGen01 y CuevaPrueba),
## dos puntos por nivel (la entrada y la sala del primer puzle) y, en cada punto, una foto por modo con su preajuste principal:
##   ORTO (cámara actual) · A1 (persecución elevada) · B1 (perspectiva con giro fijo) · A1 con cielo y niebla.
## También imprime los fps aproximados, dónde caen en pantalla los pies y la cabeza de la jugadora, y a qué distancia cae el centro de la pantalla.
## NECESITA VENTANA (no --headless); se abre y se cierra sola:
##   Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_camara_perspectiva.gd [-- nivel=CuevaPrueba]
## Salida: docs/capturas/camara_perspectiva_2026-12-04/<nivel>_<punto>_<modo>.png

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const DIR: String = "res://docs/capturas/camara_perspectiva_2026-12-04"
## [nivel, escena del laboratorio]
const NIVELES: Array = [["BosqueGen01", "res://laboratorios/LabCamaraPerspectiva3D.tscn"], ["CuevaPrueba", "res://laboratorios/LabCamaraPerspectivaCueva3D.tscn"]]
## [sufijo, modo, preajuste, cielo]
const FOTOS: Array = [["ORTO", 0, 0, false], ["A1", 1, 0, false], ["A4", 1, 3, false], ["B1", 2, 0, false], ["A1_cielo", 1, 0, true]]

var _dir: String = ""


func _escenario() -> void:
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nivel="):
			solo = a.substr(6)
	_dir = ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(_dir)
	Engine.set_meta("lab_sin_raton", true)
	for n in NIVELES:
		if solo == "" or solo == n[0]:
			await _nivel(n[0], n[1])


func _mapa_de(nombre: String) -> Dictionary:
	var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre))
	var par: Dictionary = Exportador._tipar(Exportador.parametros_de(texto))
	return Generador.new().generar(par, Exportador.retoques_de(texto), Exportador.enlaces_de(texto), Exportador.puzles_de(texto), Exportador.movidos_de(texto),
		Exportador.anadidos_de(texto), Exportador.apariciones_de(texto))


func _nivel(nombre: String, escena: String) -> void:
	var m: Dictionary = _mapa_de(nombre)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(escena, false)
	if maqueta == null:
		print("NO CARGA el nivel ", nombre)
		return
	for cl in root.find_children("*", "CanvasLayer", true, false):
		if cl.name != "HudCamaraPerspectiva":
			(cl as CanvasLayer).visible = false
	for g in (maqueta.get("_goblins") as Array):
		if is_instance_valid(g):
			(g as Node3D).visible = false
	root.get_window().size = Vector2i(1600, 900)
	await avanzar(10)
	var filas: PackedStringArray = m["filas"]
	var sitios: Array = [["entrada", m["inicio"]]]
	var salas: Dictionary = {}
	for s in m["salas"]:
		salas[int(s["id"])] = s
	var con_puzle: Array = (m["puzles"] as Dictionary).keys()
	con_puzle.sort_custom(func(a, b) -> bool: return int(salas[a]["dist"]) < int(salas[b]["dist"]))
	if con_puzle.size() > 0:
		sitios.append(["puzle", _suelo_cerca(filas, salas[con_puzle[0]]["rect"])])
	for s in sitios:
		var c: Vector2i = s[1]
		if c.x < 0:
			print("sin sitio para ", nombre, " ", s[0])
			continue
		colocar_jugador(c)
		await avanzar(60)
		for f in FOTOS:
			maqueta.set("cp_cielo", bool(f[3]))
			maqueta.call("fijar_modo", int(f[1]), int(f[2]))
			await avanzar(50)
			var img: Image = root.get_viewport().get_texture().get_image()
			var ruta: String = "%s/%s_%s_%s.png" % [_dir, nombre, s[0], f[0]]
			img.save_png(ruta)
			print("captura: %s  casilla %s  fps %d  brillo %.3f%s" % [ruta.get_file(), str(c), Engine.get_frames_per_second(), _brillo(img), _info_pantalla()])
	maqueta.set("cp_cielo", false)
	maqueta.call("fijar_modo", 0, 0)
	maqueta.get_parent().remove_child(maqueta)
	maqueta.queue_free()
	maqueta = null
	await avanzar(5)


## Dónde caen en pantalla los pies y la cabeza de la jugadora y a qué distancia (casillas) cae el centro de la pantalla.
func _info_pantalla() -> String:
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	var tam: Vector2 = root.get_viewport().get_visible_rect().size
	var pies: Vector3 = jugador.position
	var cabeza: Vector3 = pies + Vector3(0.0, 1.6, 0.0)
	var pp: Vector2 = cam.unproject_position(pies) / tam
	var pc: Vector2 = cam.unproject_position(cabeza) / tam
	var suelo: Vector3 = lanzador.punto_en_suelo(tam * 0.5)
	var d: float = Vector2(suelo.x - pies.x, suelo.z - pies.z).length() / Terreno3D.casilla
	return "  pies(%.2f,%.2f) cabeza(%.2f,%.2f) centro→suelo a %.2f casillas" % [pp.x, pp.y, pc.x, pc.y, d]


func _brillo(img: Image) -> float:
	var suma: float = 0.0
	var n: int = 0
	for y in range(0, img.get_height(), 20):
		for x in range(0, img.get_width(), 20):
			suma += img.get_pixel(x, y).get_luminance()
			n += 1
	return suma / maxf(1.0, float(n))


func _suelo_cerca(filas: PackedStringArray, r: Rect2i) -> Vector2i:
	var centro: Vector2 = Vector2(r.position) + Vector2(r.size) * 0.5
	var mejor: Vector2i = Vector2i(-1, -1)
	var dm: float = INF
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if ".,gvR".contains(filas[y][x]) and Terreno3D.pisable(Vector2i(x, y), 0, true, 1, false) and Vector2(x + 0.5, y + 0.5).distance_to(centro) < dm:
				dm = Vector2(x + 0.5, y + 0.5).distance_to(centro)
				mejor = Vector2i(x, y)
	return mejor

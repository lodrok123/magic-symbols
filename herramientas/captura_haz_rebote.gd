extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · Fotos del haz que rebota (nivel PtHazRebote): en cada zona, la guía al apuntar y el haz mantenido. CON VENTANA; la carpeta va detrás de `--`:
##   tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_haz_rebote.gd -- salida=C:/carpeta [largo=2] [solo=4_esquina] [desde=9,4]
## 29/12: `largo` es el del haz en casillas (2, 3 o 4; sin él, 4, para el que están hechas las zonas).

const ESCENA: String = "res://escenas/PruebaPtHazRebote.tscn"
## [nombre, elemento, rebotes, casilla, dirección en planta]
const TIROS: Array = [
	["1_pared", "fire", 1, Vector2i(7, 26), Vector2(0.6157, -0.788)],
	["2_cubo", "water", 1, Vector2i(6, 18), Vector2(0.848, -0.53)],
	["3_dos", "fire", 2, Vector2i(6, 11), Vector2.ZERO],
	["4_esquina", "fire", 1, Vector2i(6, 4), Vector2.ZERO]]

var salida: String = ""


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(salida.path_join(nombre + ".png"))
	print("OK    foto " + nombre)


func _datos(elemento: String, rebotes: int) -> Dictionary:
	var sellos: Array = ["linea_x"]
	for i in rebotes:
		sellos.append("rebote")
	var runa: RuneData = load("res://nucleo/%s_rune.tres" % elemento) as RuneData
	var calidades: Array = sellos.map(func(_s: String) -> float: return 1.0)
	var d: Dictionary = Lanzador3D.receta_de_ficha({"element": Runes.Type.NONE, "element_q": 1.0, "components": [{"direction": Vector2.RIGHT, "sigils": sellos, "quality": calidades}]}, runa)
	d["indice"] = 0
	return d


## La dirección con la que el haz acaba en un brasero o un enemigo de los de cerca (la primera que encuentra la previsión).
func _buscar(h: Hechizo, o: Vector3) -> Vector3:
	for g in range(0, 360, 1):
		var d := Vector3(cos(deg_to_rad(float(g))), 0.0, sin(deg_to_rad(float(g))))
		var p: Dictionary = HechizoVivo.prever(h, lanzador, o, d)
		if int(p["rebotes"]) == h.rebotes and not (p["golpes"] as Array).is_empty():
			return d
	return Vector3.ZERO


func _escenario() -> void:
	var largo: int = 4
	var solo: String = ""
	var desde := Vector2i.ZERO
	for a in OS.get_cmdline_user_args():
		if a.begins_with("largo="):
			largo = int(a.trim_prefix("largo="))
		if a.begins_with("desde="):
			var xy: PackedStringArray = a.trim_prefix("desde=").split(",")
			desde = Vector2i(int(xy[0]), int(xy[1]))
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=")
		if a.begins_with("salida="):
			salida = a.trim_prefix("salida=")
	if salida == "":
		_ok("falta -- salida=<carpeta>", false)
		return
	DirAccess.make_dir_recursive_absolute(salida)
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	root.get_window().size = Vector2i(1920, 1080)
	await cargar(ESCENA, true)
	if lanzador == null:
		return
	lanzador.tinta = null
	root.find_child("HazRebote", true, false).poner(largo - 2)
	for t in TIROS:
		if solo != "" and t[0] != solo:
			continue
		colocar_jugador(desde if desde != Vector2i.ZERO else t[3])
		await avanzar_s(1.5)
		var datos: Dictionary = _datos(t[1], t[2])
		var h: Hechizo = lanzador.hechizo_de(datos)
		var o: Vector3 = (jugador as Node3D).global_position
		var d := Vector3(t[4].x, 0.0, t[4].y)
		if d == Vector3.ZERO:
			d = _buscar(h, o)
		_ok("%s: hay tiro" % t[0], d != Vector3.ZERO)
		if d == Vector3.ZERO:
			await _foto("%s_sin_tiro" % t[0])
			continue
		for n in root.find_children("*", "", true, false):      # la cámara mira hacia el tiro, como al apuntar con el ratón
			if "_giro_cam" in n:
				n.set("_giro_cam", fposmod(rad_to_deg(atan2(-d.x, -d.z)), 360.0))
			if "cp_apunte" in n:
				n.set("cp_apunte", 3.0 * Terreno3D.casilla)      # apuntando lejos
		await avanzar_s(3.0)      # y el rótulo de la zona se va
		lanzador._preparado = datos
		lanzador._punto_vivo = o + d * 4.0
		lanzador._origen_vivo = o
		lanzador._entrar_modo_lanzar(false)
		for k in 6:
			lanzador._pintar_marcadores()
			await process_frame
		await _foto("%s_guia" % t[0])
		lanzador._cancelar_modo()
		await avanzar_s(0.3)
		lanzador.lanzar_hechizo(h, o, d)
		lanzador._abrir_ventana_haz(datos, h, o, d, lanzador._vivo_reciente)
		if not lanzador._haz_sost.is_empty():
			lanzador._haz_sost["activo"] = true
		await avanzar_s(0.9)
		await _foto("%s_haz" % t[0])
		if not lanzador._haz_sost.is_empty():
			lanzador._terminar_haz_sostenido("suelta")
		await avanzar_s(3.0)

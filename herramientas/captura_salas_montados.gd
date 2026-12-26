extends "res://herramientas/escenario_base.gd"
## 8/12/2026 · CAPTURAS DEL JUEGO PARA EL LABORATORIO DE CONCEPTOS, nivel 2 de revisión («en el juego»). Pablo, tras revisar los montados con el
## esquema: «falta un segundo nivel de ver como queda en el juego». Carga un nivel de playtest Pt*, recorre sus salas de puzle (zonas `nombre=pt_<id>`
## del mapa, las mismas que usa AtajosPlaytest) y por cada una guarda dos fotos en docs/conceptos/montados/juego/:
##   <id>.jpg        la sala entera, desde la dirección de la cámara del juego pero más lejos (encuadra el rectángulo de la zona);
##   <id>_cerca.jpg  lo que ve la jugadora con la cámara normal, de pie en la entrada de la sala.
## NECESITA VENTANA. Un nivel por proceso (cargar varios en el mismo proceso arrastra estado): lo recorre todo tools\capturas_salas_montados.cmd.
##   godot --path . --script res://herramientas/captura_salas_montados.gd -- PtFuegoBosque2 [solo=<id>,<id>] [dir=res://otra/carpeta]
## (16/12: `dir=` guarda las fotos en otra carpeta, para niveles que no son de la tanda «montados»)

const RUTA_MAPA: String = "res://mundo/datos_nivel/mapas/%s.txt"
var DIR: String = "res://docs/conceptos/montados/juego"


func _escenario() -> void:
	kit_de_pruebas = true
	var nivel: String = ""
	var solo: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			DIR = a.trim_prefix("dir=")
		elif a.begins_with("solo="):
			solo = Array(a.trim_prefix("solo=").split(","))
		elif a.begins_with("Pt"):
			nivel = a
		elif a.begins_with("nivel="):
			nivel = a.trim_prefix("nivel=")          # 17/12: un nivel que no es Pt* (el prototipo del Bosque 01): sus salas son las zonas `nombre=pz_<id>`
	_ok("se indica un nivel Pt*", nivel != "")
	if nivel == "":
		return
	var salas: Array = _salas(nivel)
	_ok("%s tiene salas de puzle" % nivel, not salas.is_empty(), str(salas.size()))
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/Prueba%s.tscn" % nivel, true)
	if maqueta == null:
		return
	# 22/12: la ventana captura el ratón y quien esté usando el equipo giraba la cámara (cuatro salas salieron de espaldas): aquí no entra ninguna tecla ni ratón.
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	if "_raton_liberado" in maqueta:
		maqueta.set("_raton_liberado", true)
		maqueta.set("_giro_cam", 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for s in salas:
		var id: String = String(s["id"])
		if not solo.is_empty() and not solo.has(id):
			continue
		# La zona `pt_<id>` del mapa no siempre coincide con la sala montada (plantillas reflejadas): se encuadra con las piezas del puzle
		# (`; pieza cat<nodo>_…`), con dos casillas de margen; sin piezas, con la zona.
		var r: Rect2i = (s["piezas"] as Rect2i).grow(2) if s.has("piezas") else s["rect"]
		# De pie en el centro de la sala para la foto «cerca»; la cámara la sigue y deja que se vaya el rótulo de la sala.
		colocar_jugador(_casilla_libre(r))
		await avanzar_s(4.0)
		_ocultar_paneles()
		await _foto_amplia(r, "%s/%s.jpg" % [DIR, id])
		await _foto_normal("%s/%s_cerca.jpg" % [DIR, id])
		print("sala %d %s" % [int(s["n"]), id])


func _salas(nivel: String) -> Array:
	var res: Array = []
	var re: RegEx = RegEx.create_from_string("^; zona (\\d+),(\\d+)\\.\\.(\\d+),(\\d+) .*nombre=pt_(\\w+) rotulo=(\\d+)\\.")
	for linea in FileAccess.get_file_as_string(RUTA_MAPA % nivel).split("\n"):
		var m: RegExMatch = re.search(String(linea).strip_edges())
		if m != null:
			var a := Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int())
			var b := Vector2i(m.get_string(3).to_int(), m.get_string(4).to_int())
			res.append({"id": m.get_string(5), "n": m.get_string(6).to_int(), "rect": Rect2i(a, b - a + Vector2i.ONE)})
	if res.is_empty():
		# 17/12: niveles generados que no son de playtest (sin `zonas_playtest`): las zonas de puzle y de lugar se llaman `pz_<plantilla>`; n = su orden en el mapa.
		var re2: RegEx = RegEx.create_from_string("^; zona (\\d+),(\\d+)\\.\\.(\\d+),(\\d+) .*nombre=pz_(\\w+) rotulo=")
		for linea in FileAccess.get_file_as_string(RUTA_MAPA % nivel).split("\n"):
			var m2: RegExMatch = re2.search(String(linea).strip_edges())
			if m2 != null:
				var a2 := Vector2i(m2.get_string(1).to_int(), m2.get_string(2).to_int())
				var b2 := Vector2i(m2.get_string(3).to_int(), m2.get_string(4).to_int())
				res.append({"id": m2.get_string(5), "n": res.size() + 1, "rect": Rect2i(a2, b2 - a2 + Vector2i.ONE)})
	res.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["n"]) < int(y["n"]))
	# Nodo de la receta (`; generador {…}`) de cada plantilla y caja de sus piezas.
	var texto: String = FileAccess.get_file_as_string(RUTA_MAPA % nivel)
	var nodo_de: Dictionary = {}
	for linea in texto.split("\n"):
		if String(linea).begins_with("; generador "):
			var g: Variant = JSON.parse_string(String(linea).trim_prefix("; generador "))
			if g is Dictionary:
				for n in ((g as Dictionary).get("receta", {}) as Dictionary).get("nodos", []):
					if (n as Dictionary).has("plantilla"):
						nodo_de[String(n["plantilla"])] = String(n["id"])
	var rp: RegEx = RegEx.create_from_string("^; pieza cat(\\w+?)_\\S+ \\S+ (-?\\d+) (-?\\d+)")
	var cajas: Dictionary = {}
	for linea in texto.split("\n"):
		var m: RegExMatch = rp.search(String(linea))
		if m == null:
			continue
		var c := Vector2i(m.get_string(2).to_int(), m.get_string(3).to_int())
		var k: String = m.get_string(1)
		cajas[k] = [(cajas[k][0] as Vector2i).min(c), (cajas[k][1] as Vector2i).max(c)] if cajas.has(k) else [c, c]
	for s in res:
		var k: String = String(nodo_de.get(String(s["id"]), ""))
		if k != "" and cajas.has(k):
			s["piezas"] = Rect2i(cajas[k][0], cajas[k][1] - cajas[k][0] + Vector2i.ONE)
	return res


## La casilla transitable más cercana al centro del borde sur de la sala (por donde se suele entrar).
func _casilla_libre(r: Rect2i) -> Vector2i:
	var mejor: Vector2i = r.get_center()
	var d_mejor: float = INF
	var objetivo := Vector2(r.get_center())
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			if Caminos3D.transitable(c) and Vector2(c).distance_to(objetivo) < d_mejor:
				d_mejor = Vector2(c).distance_to(objetivo)
				mejor = c
	return mejor


func _ocultar_paneles() -> void:
	for n in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false


func _foto_amplia(r: Rect2i, ruta: String) -> void:
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var amplia := Camera3D.new()
	amplia.projection = cj.projection
	amplia.near = cj.near
	amplia.far = cj.far * 3.0
	amplia.fov = cj.fov
	maqueta.add_child(amplia)
	amplia.global_transform = cj.global_transform
	var centro: Vector3 = (Terreno3D.centro_de(r.position, 0.0) + Terreno3D.centro_de(r.end - Vector2i.ONE, 0.0)) * 0.5
	var adelante: Vector3 = -cj.global_basis.z
	# Ancho a encuadrar: el de la sala, o su fondo corregido por el aspecto, con un margen de una casilla y media por lado.
	var ancho: float = Terreno3D.casilla * (maxf(float(r.size.x), float(r.size.y) * 16.0 / 9.0 * 0.8) + 3.0)
	if cj.projection == Camera3D.PROJECTION_ORTHOGONAL:
		amplia.size = ancho * 9.0 / 16.0
		amplia.global_position = centro - adelante * 60.0
	else:
		var tv: float = tan(deg_to_rad(cj.fov) * 0.5)
		amplia.global_position = centro - adelante * (ancho * 0.5 / (tv * 16.0 / 9.0))
	amplia.current = true
	await avanzar(4)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	# Cuevas y salas techadas: con su luz real la foto amplia sale casi negra (fuera del halo de la jugadora no se ve nada). Entonces se repite
	# con una LUZ DE REVISIÓN (sol cenital y ambiente blanco), avisándolo en la esquina; la foto «cerca» sigue con la luz del juego.
	if _brillo(img) < 0.18:
		var sol := DirectionalLight3D.new()
		sol.light_energy = 1.3
		sol.shadow_enabled = true
		maqueta.add_child(sol)
		sol.global_rotation = Vector3(deg_to_rad(-65.0), deg_to_rad(25.0), 0.0)
		var amb := DirectionalLight3D.new()
		amb.light_energy = 0.45
		maqueta.add_child(amb)
		amb.global_rotation = Vector3(deg_to_rad(-40.0), deg_to_rad(200.0), 0.0)
		await avanzar(4)
		await RenderingServer.frame_post_draw
		img = root.get_viewport().get_texture().get_image()
		sol.queue_free()
		amb.queue_free()
		_marca(img)
	amplia.queue_free()
	cj.current = true
	img.save_jpg(ProjectSettings.globalize_path(ruta), 0.88)


func _brillo(img: Image) -> float:
	var s: float = 0.0
	var n: int = 0
	for y in range(0, img.get_height(), 30):
		for x in range(0, img.get_width(), 30):
			s += img.get_pixel(x, y).get_luminance()
			n += 1
	return s / maxf(1.0, float(n))


## Franja ámbar en la esquina superior izquierda: «esta foto lleva luz de revisión».
func _marca(img: Image) -> void:
	img.fill_rect(Rect2i(0, 0, 260, 14), Color(0.95, 0.65, 0.2))


func _foto_normal(ruta: String) -> void:
	await avanzar(4)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path(ruta), 0.88)

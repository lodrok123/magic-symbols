extends "res://herramientas/escenario_base.gd"
## 1/12/2026 · RECOLECTABLES AL AZAR. Capturas del MISMO encuadre de BosqueGen01 en dos cargas con semillas forzadas distintas (1 y 2): el mapa entero visto de arriba y un plano del claro con más sitios,
## en ángulo de juego. Las plantas cambian de sitio y de tipo entre una carga y otra; el resto, no.
## NECESITA VENTANA (no --headless):
##   godot --path . --script res://herramientas/captura_recolectables_azar.gd -- [carpeta]
## Por defecto escribe en docs/capturas/recolectables_azar_2026-12-01/.

const RecAzar = preload("res://mundo/recolectables_azar.gd")
const S: float = 2.3
const NIVEL: String = "BosqueGen01"
const SEMILLAS: Array = [1, 2]
var _dir: String = "res://docs/capturas/recolectables_azar_2026-12-01"


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] != "":
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	kit_de_pruebas = false
	var texto: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % NIVEL)
	var filas: int = 0
	var ancho: int = 0
	var sitios: Array = []
	for l in texto.split("\n"):
		var s: String = String(l)
		if not s.begins_with(";") and s.length() > 20:
			filas += 1
			ancho = maxi(ancho, s.length())
		elif s.begins_with("; pieza rec_zona") and s.contains(" zona_recolectables "):      # una por claro (`rec_zona_<sala>`) o la única antigua
			for tr in s.split(" ", false):
				if tr.begins_with("sitios="):
					for q in tr.substr(7).split("+", false):
						sitios.append(Vector2i(q.get_slice(",", 0).to_int(), q.get_slice(",", 1).to_int()))
	# El claro con más sitios: la casilla con más sitios a menos de 7 casillas.
	var centro: Vector2i = sitios[0]
	var mejor: int = -1
	for c in sitios:
		var n: int = 0
		for q in sitios:
			n += 1 if maxi(absi((q as Vector2i).x - (c as Vector2i).x), absi((q as Vector2i).y - (c as Vector2i).y)) <= 6 else 0
		if n > mejor:
			mejor = n
			centro = c
	print("sitios: ", sitios.size(), " · claro con más sitios: ", centro, " (", mejor, " a 6 casillas)")
	for semilla in SEMILLAS:
		Flags.nuevo()
		Estado.nuevo()
		RecAzar.semilla_forzada = int(semilla)
		await cargar("res://escenas/Prueba%s.tscn" % NIVEL, false)
		RecAzar.semilla_forzada = -1
		if maqueta == null:
			print("no carga ", NIVEL)
			return
		for cl in root.find_children("*", "CanvasLayer", true, false):
			(cl as CanvasLayer).visible = false
		var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
		var tipos: Dictionary = {}
		for r in pz.reparto_azar():
			tipos[r["tipo"]] = int(tipos.get(r["tipo"], 0)) + 1
		print("semilla ", semilla, ": ", pz.reparto_azar().size(), " plantas ", tipos)
		await _arriba(Rect2i(0, 0, ancho, filas), 2000, "%s/%s_semilla%d_arriba.png" % [_dir, NIVEL, semilla])
		await _cerca(centro, "%s/%s_semilla%d_claro.png" % [_dir, NIVEL, semilla])
		maqueta.get_parent().remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
		await avanzar(5)


func _arriba(r: Rect2i, ancho_px: int, ruta: String) -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 400.0
	maqueta.add_child(cam)
	var alto_px: int = clampi(int(round(float(ancho_px) * float(r.size.y) / float(r.size.x))), 500, 1800)
	root.get_window().size = Vector2i(ancho_px, alto_px)
	cam.size = float(r.size.y) * S * maxf(1.0, (float(ancho_px) / float(alto_px)) / (float(r.size.x) / float(r.size.y)))
	var centro := Vector3(float(r.size.x) * 0.5 * S, 0.0, float(r.size.y) * 0.5 * S)
	cam.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3(0, 0, -1)), centro + Vector3(0, 120, 0))
	cam.current = true
	await avanzar(40)
	_guardar(ruta)
	cam.queue_free()


## Plano de la casilla `c` con la inclinación de la cámara del juego (mirando al norte desde el sur), más abierto que el de las otras capturas para que quepa todo el claro.
func _cerca(c: Vector2i, ruta: String) -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 400.0
	maqueta.add_child(cam)
	root.get_window().size = Vector2i(1280, 800)
	cam.size = 13.0
	var centro := Vector3((float(c.x) + 0.5) * S, 0.0, (float(c.y) + 0.5) * S)
	var pos: Vector3 = centro + Vector3(0, 40, 24)
	cam.transform = Transform3D(Basis.looking_at(centro - pos, Vector3.UP), pos)
	cam.current = true
	await avanzar(40)
	_guardar(ruta)
	cam.queue_free()


func _guardar(ruta: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(ruta) if ruta.begins_with("res://") else ruta)
	print("captura: ", ruta, " ", img.get_size())

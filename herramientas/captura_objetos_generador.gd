extends "res://herramientas/escenario_base.gd"
## 30/11/2026 · OBJETOS PROCEDURALES. Capturas de BosqueGen01 regenerado con los tres parámetros (`recolectables`, `jarrones_zona`, `cofres_variados`): el mapa entero visto de arriba y tres
## planos cercanos, en ángulo de juego, de los claros con recolectables (se lee de `; pieza rec_*` del propio .txt: los dos primeros grupos de cada claro).
## NECESITA VENTANA (no --headless):
##   godot --path . --script res://herramientas/captura_objetos_generador.gd -- [carpeta]
## Por defecto escribe en docs/capturas/objetos_generador_2026-12-01/ (con planos de las fuentes `fte_*`: árboles que se sacuden, desde el 1/12).

const S: float = 2.3
const NIVEL: String = "BosqueGen01"
var _dir: String = "res://docs/capturas/objetos_generador_2026-12-01"


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] != "":
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	kit_de_pruebas = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/Prueba%s.tscn" % NIVEL, false)
	if maqueta == null:
		print("no carga ", NIVEL)
		return
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var t: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % NIVEL)
	var filas: int = 0
	var ancho: int = 0
	var recs: Array = []
	var fuentes: Array = []                              # 1/12: [pieza, casilla] de las líneas `; pieza fte_*` (parámetro `fuentes_reactivas`)
	for l in t.split("\n"):
		var s: String = String(l)
		if not s.begins_with(";") and s.length() > 20:
			filas += 1
			ancho = maxi(ancho, s.length())
		elif s.begins_with("; pieza fte_"):
			var pf: PackedStringArray = s.substr(1).strip_edges().split(" ", false)
			fuentes.append([pf[2], Vector2i(pf[3].to_int(), pf[4].to_int())])
	# 1/12: los recolectables ya no son líneas del .txt: salen del sorteo de la carga (`Puzle3D.reparto_azar`, ver captura_recolectables_azar.gd).
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	if pz != null:
		for r in pz.reparto_azar():
			recs.append([r["tipo"], r["celda"]])
	print("recolectables en el mapa: ", recs.size())
	await _arriba(Rect2i(0, 0, ancho, filas), 2000, "%s/%s_arriba.png" % [_dir, NIVEL])
	# Tres planos cercanos: el primer recolectable de tres claros distintos (a más de 12 casillas unos de otros).
	var centros: Array = []
	for r in recs:
		var c: Vector2i = r[1]
		var lejos: bool = true
		for q in centros:
			lejos = lejos and maxi(absi(c.x - (q as Vector2i).x), absi(c.y - (q as Vector2i).y)) > 12
		if lejos:
			centros.append(c)
	for i in range(mini(3, centros.size())):
		await _cerca(centros[i], "%s/%s_recolectables_%d.png" % [_dir, NIVEL, i + 1])
	# 1/12: planos cercanos de las fuentes (los dos primeros árboles u otras piezas `fte_`, a más de 8 casillas entre sí).
	print("fuentes en el mapa: ", fuentes.size())
	var hechas: Array = []
	for f in fuentes:
		var c2: Vector2i = f[1]
		var lejos2: bool = true
		for q in hechas:
			lejos2 = lejos2 and maxi(absi(c2.x - (q as Vector2i).x), absi(c2.y - (q as Vector2i).y)) > 8
		if lejos2 and hechas.size() < 3:
			hechas.append(c2)
			await _cerca(c2, "%s/%s_fuente_%s_%d.png" % [_dir, NIVEL, String(f[0]), hechas.size()])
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


## Plano cercano de la casilla `c`, con la inclinación de la cámara del juego (mirando al norte desde el sur).
func _cerca(c: Vector2i, ruta: String) -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 400.0
	maqueta.add_child(cam)
	root.get_window().size = Vector2i(1280, 800)
	cam.size = 9.0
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

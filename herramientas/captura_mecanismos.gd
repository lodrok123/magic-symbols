extends "res://herramientas/captura_salas_montados.gd"
## 25/12/2026 · Fotos de los MECANISMOS de la ruta, uno a uno, y de las salas enteras: para juzgar si se entienden y si sobra decorado.
## NECESITA VENTANA. Un nivel por proceso:
##   godot --path . --script res://herramientas/captura_mecanismos.gd -- nivel=GondTorre dir=res://docs/conceptos/mecanismos/antes [solo=cat6_caldera,sala3] [que=piezas|salas]
## <nivel>__<tipo>[_variante]__<nombre>.jpg: la dirección de la cámara del juego, más cerca. <nivel>__sala<n>.jpg: cada `; zona` del mapa.

const FUERA: Array = ["entrada", "salida", "decorado", "adorno_go", "nota", "pnj", "limo", "loberno", "goblin", "goblin_escudo", "asesino", "verraco", "jarron", "cofre", "vigia", "logica"]
const ACERCA: float = 0.42
var _salidas: Array = []           ## casillas de salida: pisar una cambia de nivel y se acaba la tanda


func _escenario() -> void:
	Partida.AUTOGUARDADO = false           # con ventana se autoguardaría en la partida de verdad
	kit_de_pruebas = true
	var nivel: String = ""
	var que: String = "todo"
	var solo: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nivel="):
			nivel = a.trim_prefix("nivel=")
		elif a.begins_with("dir="):
			DIR = a.trim_prefix("dir=")
		elif a.begins_with("solo="):
			solo = Array(a.trim_prefix("solo=").split(","))
		elif a.begins_with("que="):
			que = a.trim_prefix("que=")
	Flags.nuevo()
	Estado.nuevo()
	root.get_window().size = Vector2i(1280, 720)
	var escena: String = "res://escenas/Prueba%s.tscn" % nivel.replace("_", "")
	if not ResourceLoader.exists(escena):
		escena = "res://escenas/%s.tscn" % nivel
	await cargar(escena, true)
	if maqueta == null:
		quit(1)
		return
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var texto: String = FileAccess.get_file_as_string(RUTA_MAPA % nivel)
	var visto: Dictionary = {}
	var re: RegEx = RegEx.create_from_string("^; pieza (\\S+) (\\S+) (-?\\d+) (-?\\d+)(.*)")
	var rv: RegEx = RegEx.create_from_string("\\b(?:modelo|estilo|modo|tam|tipo)=(\\S+)")
	for l in texto.split("\n"):
		var ms: RegExMatch = re.search(String(l).strip_edges())
		if ms != null and ms.get_string(2) == "salida":
			_salidas.append(Vector2i(ms.get_string(3).to_int(), ms.get_string(4).to_int()))
	if que != "salas":
		for l in texto.split("\n"):
			var m: RegExMatch = re.search(String(l).strip_edges())
			if m == null or (FUERA.has(m.get_string(2)) and not solo.has(m.get_string(1))):      # `solo=` manda sobre FUERA
				continue
			var v: RegExMatch = rv.search(m.get_string(5))
			var clase: String = m.get_string(2) + ("_" + v.get_string(1) if v != null else "")
			if (solo.is_empty() and visto.has(clase)) or (not solo.is_empty() and not solo.has(m.get_string(1))):
				continue
			visto[clase] = true
			await _pieza(Vector2i(m.get_string(3).to_int(), m.get_string(4).to_int()), "%s/%s__%s__%s.jpg" % [DIR, nivel, clase, m.get_string(1)])
	if que != "piezas":
		var rz: RegEx = RegEx.create_from_string("^; zona (\\d+),(\\d+)\\.\\.(\\d+),(\\d+)")
		var n: int = 0
		for l in texto.split("\n"):
			var m: RegExMatch = rz.search(String(l).strip_edges())
			if m == null:
				continue
			n += 1
			if not solo.is_empty() and not solo.has("sala%d" % n):
				continue
			var a := Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int())
			var r := Rect2i(a, Vector2i(m.get_string(3).to_int(), m.get_string(4).to_int()) - a + Vector2i.ONE)
			colocar_jugador(_casilla_libre(r))
			jugador.set("vida", 99999.0)
			await avanzar_s(1.5)
			_ocultar_paneles()
			await _foto_amplia(r, "%s/%s__sala%d.jpg" % [DIR, nivel, n])
	print("FOTOS LISTAS ", nivel)
	quit(0)


func _pieza(c: Vector2i, ruta: String) -> void:
	colocar_jugador(_casilla_libre(Rect2i(c + Vector2i(-2, 1), Vector2i(5, 3))))
	jugador.set("vida", 99999.0)
	await avanzar_s(1.4)
	_ocultar_paneles()
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var cam := Camera3D.new()
	cam.fov = cj.fov
	cam.near = 0.1
	cam.far = cj.far
	cam.attributes = cj.attributes
	maqueta.add_child(cam)
	var foco: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c)) + Vector3.UP * 0.8
	var d: float = cj.global_position.distance_to(jugador.global_position) * ACERCA
	cam.global_transform = cj.global_transform
	cam.global_position = foco + cj.global_basis.z * maxf(d, 7.5)
	cam.current = true
	await _foto_normal(ruta)
	cam.queue_free()
	cj.current = true


## Como la de la base, lejos de las salidas del nivel.
func _casilla_libre(r: Rect2i) -> Vector2i:
	var mejor: Vector2i = r.get_center()
	var d_mejor: float = INF
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			if not Caminos3D.transitable(c) or _salidas.any(func(e: Vector2i) -> bool: return (e - c).length() < 2.5):
				continue
			var d: float = Vector2(c).distance_to(Vector2(r.get_center()))
			if d < d_mejor:
				d_mejor = d
				mejor = c
	if d_mejor == INF and r.size.x < 14:
		return _casilla_libre(r.grow(2))            # nada libre lejos de la salida: se busca más lejos, nunca encima de ella
	return mejor
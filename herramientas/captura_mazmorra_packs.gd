extends "res://herramientas/escenario_base.gd"

## FOTOS (3/12/2026) de la mazmorra de prueba de los packs nuevos (escenas/PruebaMazmorraPacks.tscn): la jugadora en varias casillas,
## con la cámara, la luz y los materiales del juego, para ver cómo quedan las piezas `fe_*` y `shd_*` puestas con `; atrezo`.
## Comprueba además que cada línea `; atrezo` del mapa ha encontrado su pieza. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_mazmorra_packs.gd
## Fotos en docs/capturas/packs_2026-12-02/mazmorra/.

const DIR: String = "res://docs/capturas/packs_2026-12-02/mazmorra"
const MAPA: String = "res://mundo/datos_nivel/mapas/MazmorraPacks.txt"
const PUNTOS: Array = [["1_corredor_oeste", Vector2i(4, 6)], ["2_corredor_centro", Vector2i(10, 6)], ["3_corredor_este", Vector2i(16, 6)],
	["4_celda_almacen", Vector2i(5, 2)], ["5_celda_tesoro", Vector2i(11, 3)], ["6_celda_naturaleza", Vector2i(16, 3)]]


func _escenario() -> void:
	var dir: String = ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaMazmorraPacks.tscn", false)
	# cada `; atrezo` del mapa tiene que tener su pieza en esta máquina
	var pedidas: Array = []
	for linea in FileAccess.get_file_as_string(MAPA).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 4 and t[0] == "atrezo":
			pedidas.append(t[1])
	var faltan: Array = []
	for id in pedidas:
		var carpeta: String = "fantasy_env" if String(id).begins_with("fe_") else "stylescape_hd"
		if not ResourceLoader.exists("res://arte/%s/piezas/%s.tscn" % [carpeta, id]):
			faltan.append(id)
	_ok("1 las %d líneas de atrezo tienen su pieza" % pedidas.size(), faltan.is_empty(), str(faltan))
	var puestas: int = 0
	for n in maqueta.find_children("*", "Node3D", true, false):
		if (n as Node).has_meta("pack") and String((n as Node).get_meta("id", "")).left(3) in ["fe_", "shd"]:
			puestas += 1
	_ok("2 están en el nivel", puestas == pedidas.size(), "%d puestas de %d" % [puestas, pedidas.size()])
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	for p in PUNTOS:
		colocar_jugador(p[1])
		await avanzar(90)
		await RenderingServer.frame_post_draw
		var ruta: String = "%s/%s.png" % [dir, p[0]]
		root.get_viewport().get_texture().get_image().save_png(ruta)
		print("captura: ", ruta)

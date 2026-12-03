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
		if (n as Node).has_meta("pack") and not String((n as Node).get_parent().name).begins_with("visual_fe_") and String((n as Node).get_meta("id", "")).left(3) in ["fe_", "shd"]:
			puestas += 1
	_ok("2 están en el nivel", puestas == pedidas.size(), "%d puestas de %d" % [puestas, pedidas.size()])
	# 3/12: braseros y antorchas de pared con el modelo del pack (objetos/brasero_pack.gd)
	var braseros: Dictionary = {}
	for n in get_nodes_in_group(Reactivo3D.GRUPO_BRASERO):
		braseros[(n as Reactivo3D).celda] = n
	var de_pie: int = 0
	var de_pared: int = 0
	for c in braseros:
		var m: String = String((braseros[c] as Node).get_meta("modelo_pack", ""))
		de_pie += int(m == "pie")
		de_pared += int(m == "pared")
	_ok("3 los 10 braseros llevan el modelo del pack", de_pie == 2 and de_pared == 8, "de pie %d, de pared %d, total %d" % [de_pie, de_pared, braseros.size()])
	var ap_reja: Reactivo3D = braseros.get(Vector2i(8, 5)) as Reactivo3D
	var pie: Reactivo3D = braseros.get(Vector2i(13, 5)) as Reactivo3D
	_ok("4 la antorcha de pared (8,5) y el brasero (13,5) nacen apagados", ap_reja != null and pie != null and not ap_reja.is_lit and not pie.is_lit)
	_ok("4b las que llevan encendido=si arden", (braseros.get(Vector2i(2, 5)) as Reactivo3D).is_lit and (braseros.get(Vector2i(16, 1)) as Reactivo3D).is_lit)
	# la casilla de una antorcha de pared se cruza andando
	colocar_jugador(Vector2i(7, 5))
	await avanzar(10)
	var cruza: bool = await mover_hacia(Vector2i(9, 5), 8.0)
	_ok("5 se cruza andando la casilla (8,5) de una antorcha de pared", cruza, "acaba en %s" % celda_jugador())
	# una flecha de fuego a ras de suelo hacia el muro la enciende, y la regla del mapa abre la reja del tesoro
	var reja: Node = null
	for n in maqueta.find_children("*", "Node3D", true, false):
		if Terreno3D.celda_de((n as Node3D).global_position) == Vector2i(10, 4) and (n.has_method("abrir") or "abierta" in n):
			reja = n
	lanzar_a_celda("fuego", ["flecha"], Vector2i(8, 5), Vector2i(8, 6))
	await avanzar_s(2.5)
	_ok("6 una flecha de fuego desde (8,6) enciende la antorcha de pared", ap_reja.is_lit)
	if reja != null and "abierta" in reja:
		_ok("6b al encenderla se abre la reja del tesoro", bool(reja.get("abierta")))
	else:
		_aviso("6b no he sabido leer si la reja del tesoro se abrió", str(reja))
	# El disparo sale de la casilla de una antorcha de pared (11,5) y pasa junto a otras: no se lo tiene que quedar ninguna (el 3/12, con la
	# antorcha colgada pero su brasero aún en el centro de la casilla, la flecha chocaba con ella nada más salir).
	lanzar_a_celda("fuego", ["flecha"], Vector2i(13, 5), Vector2i(11, 5))
	await avanzar_s(2.5)
	_ok("7 una flecha de fuego lanzada desde la casilla de una antorcha de pared enciende el brasero de pie", pie.is_lit)
	_ok("7b y no enciende de paso la antorcha de pared apagada de (15,5)", not (braseros.get(Vector2i(15, 5)) as Reactivo3D).is_lit)
	lanzar_a_celda("agua", ["flecha"], Vector2i(13, 5), Vector2i(11, 5))
	await avanzar_s(2.5)
	_ok("8 una flecha de agua lo apaga", not pie.is_lit)
	# la llama de los braseros del pack no lleva las lenguas de base, que salían de lado por fuera del cesto
	var con_lenguas: Array = []
	var con_llama: int = 0
	for c in braseros:
		var ll: Node3D = (braseros[c] as Reactivo3D).get("_llama") as Node3D
		if (braseros[c] as Reactivo3D).is_lit and ll != null:
			con_llama += 1
			for capa in ll.find_children("BaseLenguas", "", true, false):
				if (capa as Node3D).visible:
					con_lenguas.append(c)
	_ok("9 ninguna llama encendida lleva las lenguas de base", con_llama >= 4 and con_lenguas.is_empty(), "%d encendidas; con lenguas: %s" % [con_llama, con_lenguas])
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	for p in PUNTOS:
		colocar_jugador(p[1])
		await avanzar(90)
		await RenderingServer.frame_post_draw
		var ruta: String = "%s/%s.png" % [dir, p[0]]
		root.get_viewport().get_texture().get_image().save_png(ruta)
		print("captura: ", ruta)

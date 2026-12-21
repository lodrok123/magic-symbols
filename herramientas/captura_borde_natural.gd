extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · CAPTURAS DEL BORDE NATURAL LEGIBLE (docs/BORDE_NATURAL_LEGIBLE.md). Con la cámara del juego, en tramos del nivel donde la masa `#` queda al
## NORTE de la jugadora (la cara que la cámara fija ve de frente). Se corre DOS veces, con y sin la cinta de cierre (variable MS_CIERRE_BORDE), y
## `herramientas/componer_borde_natural.py` junta las parejas. NECESITA VENTANA (no --headless):
##   set MS_CIERRE_BORDE=0 & Godot.exe --path . --script res://herramientas/captura_borde_natural.gd -- BosqueProto02 sin
##   set MS_CIERRE_BORDE=1 & Godot.exe --path . --script res://herramientas/captura_borde_natural.gd -- BosqueProto02 con
## Salida: docs/capturas/borde_natural_2026-12-20/<nivel>_<n>_<sufijo>.png
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const DIR: String = "res://docs/capturas/borde_natural_2026-12-20"
const SITIOS: int = 4
const LARGO_MIN: int = 4                  ## casillas seguidas de borde (masa al norte, suelo debajo) para que el tramo se lea


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var nivel: String = args[0] if args.size() > 0 else "BosqueProto02"
	var sufijo: String = args[1] if args.size() > 1 else "con"
	var dir: String = ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_window().size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(Exportador.ruta_escena(nivel), HorneadorNivel.existe_nivel(nivel))
	if maqueta == null:
		print("NO CARGA ", nivel)
		return
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	for g in (maqueta.get("_goblins") as Array):
		if is_instance_valid(g):
			(g as Node3D).visible = false
	print("cinta de cierre: %s · piezas %d" % [str(maqueta.get("cierre_borde")), int(maqueta.get("n_cierre"))])
	await avanzar(20)
	var puestos: Array = []
	var lim: Rect2i = maqueta.call("limites")
	var inicio: Vector2i = celda_jugador()
	var candidatos: Array = []
	for y in range(lim.position.y + 2, lim.end.y - 2):
		var racha: int = 0
		for x in range(lim.position.x + 1, lim.end.x - 1):
			var c := Vector2i(x, y)
			var ok: bool = Terreno3D.letra_de(c + Vector2i(0, -1)) == "#" and not Terreno3D.bloqueada(c) and not Terreno3D.es_agua(c) \
					and not Terreno3D.bloqueada(c + Vector2i(0, 1)) and Terreno3D.altura_en(c) == 0
			racha = racha + 1 if ok else 0
			if racha == LARGO_MIN:
				candidatos.append(Vector2i(x - LARGO_MIN / 2, y + 1))      # una casilla más al sur: la cinta queda en el tercio alto de la foto
	candidatos.sort_custom(func(a, b) -> bool: return (a as Vector2i).distance_squared_to(inicio) < (b as Vector2i).distance_squared_to(inicio))
	for c in candidatos:
		var lejos: bool = true
		for p in puestos:
			if (p as Vector2i).distance_to(c) < 10.0:
				lejos = false
		if lejos:
			puestos.append(c)
		if puestos.size() >= SITIOS:
			break
	var n: int = 0
	for c in puestos:
		n += 1
		colocar_jugador(c)
		maqueta.set("_camara_salto", true)
		await avanzar(90)
		var img: Image = root.get_viewport().get_texture().get_image()
		var ruta: String = "%s/%s_%d_%s.png" % [dir, nivel, n, sufijo]
		img.save_png(ruta)
		print("foto %s · casilla (%d,%d)" % [ruta, c.x, c.y])
	print("FALLOS: 0")

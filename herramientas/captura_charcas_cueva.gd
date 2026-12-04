extends "res://herramientas/escenario_base.gd"
## Diagnóstico (4/12/2026; Pablo: «analiza por qué algunos bordes salen así, accidentados y en pico», PruebaCuevaTerrafinaLuz). NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_charcas_cueva.gd -- <carpeta> <si|no> [escena]
## Foto de cada charca `~` del nivel con la jugadora al lado, con las esquinas redondas de OrillaNatural3D encendidas (si) o apagadas (no).
const OrillaNatural = preload("res://presentacion/orilla_natural_3d.gd")
const RUTA: String = "res://escenas/PruebaCuevaTerrafinaLuz.tscn"


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var dir: String = a[0]
	var redondas: bool = a.size() < 2 or a[1] != "no"
	DirAccess.make_dir_recursive_absolute(dir)
	OrillaNatural.ESQUINAS_REDONDAS = redondas
	root.get_window().size = Vector2i(1600, 1000)
	await cargar(a[2] if a.size() > 2 else RUTA, false)
	await avanzar_s(2.0)
	var lado: int = int(maqueta.get("_lado"))
	# grupos de casillas de agua (4-vecindad)
	var visto: Dictionary = {}
	var grupos: Array = []
	for y in range(lado):
		for x in range(lado):
			var c := Vector2i(x, y)
			if visto.has(c) or String(maqueta.call("_letra", c)) != "~":
				continue
			var g: Array = []
			var pila: Array = [c]
			visto[c] = true
			while not pila.is_empty():
				var q: Vector2i = pila.pop_back()
				g.append(q)
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n: Vector2i = q + d
					if n.x >= 0 and n.y >= 0 and n.x < lado and n.y < lado and not visto.has(n) and String(maqueta.call("_letra", n)) == "~":
						visto[n] = true
						pila.append(n)
			grupos.append(g)
	print("charcas: %d" % grupos.size())
	var k: int = 0
	for g in grupos:
		# casilla pisable al sur del grupo (la cámara mira hacia el norte)
		var sitio := Vector2i(-1, -1)
		for q in g:
			for d in [Vector2i(0, 2), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
				var n: Vector2i = (q as Vector2i) + d
				var l: String = String(maqueta.call("_letra", n))
				if l != "~" and l != "#" and not (maqueta.get("_bloqueadas") as Dictionary).has(n):
					sitio = n
					break
			if sitio.x >= 0:
				break
		print("charca %d: %s · jugadora en %s" % [k, str(g), str(sitio)])
		if sitio.x >= 0:
			colocar_jugador(sitio)
			await avanzar_s(1.2)
			root.get_viewport().get_texture().get_image().save_png(dir.path_join("charca_%02d_%s.png" % [k, "redondas" if redondas else "antes"]))
		k += 1

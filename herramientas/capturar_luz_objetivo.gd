extends "res://herramientas/escenario_base.gd"
## 7/12/2026 · CAPTURAS de `luz_objetivo` (no es prueba). Exporta RuinasLuzObjetivo (RuinasCompactas con `luz_objetivo` y `vestido`; el nivel original no se toca),
## lo carga CON VENTANA y saca una foto con la jugadora al lado de cada objetivo de puzle y otra junto a cada farol con luz.
##   godot --path . --script res://herramientas/capturar_luz_objetivo.gd           (las fotos van a docs/capturas/luz_objetivo/)
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const ORIGEN: String = "RuinasCompactas"
const NOMBRE: String = "RuinasLuzObjetivo"
const SALIDA: String = "res://docs/capturas/luz_objetivo/"


func _escenario() -> void:
	Catalogo.recargar()
	var texto: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % ORIGEN)
	var par: Dictionary = Exportador.parametros_de(texto)
	par.merge({"luz_objetivo": true, "vestido": 1.0, "nombre": NOMBRE}, true)
	var m: Dictionary = Generador.new().generar(Exportador._tipar(par), Exportador.retoques_de(texto), Exportador.enlaces_de(texto), Exportador.puzles_de(texto),
		Exportador.movidos_de(texto), Exportador.anadidos_de(texto), Exportador.apariciones_de(texto), Exportador.plano_de(texto))
	var r: Dictionary = Exportador.exportar(m, true)
	_ok("se exporta %s" % NOMBRE, bool(r["ok"]), String(r["error"]))
	if not bool(r["ok"]):
		return
	var objetivos: Array = Exportador.objetivos_puzle(Array(m["lineas"]))
	var faroles: Array = []
	for l in m["lineas"]:
		if String(l).begins_with("; atrezo sh_farol_pared ") and String(l).contains(" luz=si"):
			var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
			faroles.append(Vector2i(t[2].to_int(), t[3].to_int()))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	await cargar(Exportador.ruta_escena(NOMBRE), true)
	if maqueta == null:
		_ok("carga", false)
		return
	await avanzar(60)
	var i: int = 0
	for c in objetivos:
		await _foto(c + Vector2i(0, 1), "objetivo_%d_%d_%d.png" % [i, c.x, c.y])
		i += 1
	i = 0
	for c in faroles:
		await _foto(c + Vector2i(0, 1), "farol_%d_%d_%d.png" % [i, c.x, c.y])
		i += 1
		if i >= 3:
			break
	# 7/12: y los huecos cerrados entre salas (tierra oscura, sin hierba): la casilla de suelo más cercana a dos de ellos
	var huecos: Dictionary = load("res://presentacion/exterior_ruinas_3d.gd").huecos_cerrados(maqueta)
	print("Huecos cerrados: %d casillas" % huecos.size())
	i = 0
	for c in huecos:
		var hc: Vector2i = c
		for d in [Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			if String(maqueta.call("_letra", hc + d)) != "#":
				await _foto(hc + d, "hueco_%d_%d_%d.png" % [i, hc.x, hc.y])
				i += 1
				break
		if i >= 2:
			break
	print("Fotos en ", ProjectSettings.globalize_path(SALIDA), " · objetivos ", str(objetivos), " · faroles ", str(faroles))


func _foto(c: Vector2i, archivo: String) -> void:
	colocar_jugador(c)
	await avanzar(45)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(SALIDA + archivo))

extends "res://herramientas/escenario_base.gd"
## 02/01/2027 (MS-1184): en el Bosque 01 el primer roce con un objeto no congela el juego (las formas de choque se calculan tras el velo de carga)
## y los setos no meten la cámara A en la nuca de la jugadora.
##   tools\gd_claude.ps1 prueba_bosque01_sin_tirones

const TOPE_MS: float = 60.0      ## lo que puede costar la primera pregunta por una casilla; antes, unos 600


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	Partida.carpeta = "user://tmp_sin_tirones_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	await cargar("res://escenas/Bosque01C.tscn", true, 4800)
	if maqueta == null:
		return
	var f: Terreno3D.FuenteSolidez = Terreno3D.fuente
	var con_forma: int = f.formas.size()
	_ok("al quitarse el velo las formas ya están hechas", con_forma > 20, "%d casillas con forma, %d pendientes" % [con_forma, f._pend.size()])

	# La primera pregunta de verdad, la que se hacía al rozar las zarzas.
	var t0: int = Time.get_ticks_usec()
	var parcial: bool = Terreno3D.es_parcial(Vector2i(29, 78), true)
	var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	_ok("rozar las zarzas de la vereda por primera vez no congela", ms < TOPE_MS, "%.1f ms · parcial %s" % [ms, str(parcial)])

	# Lo adelantado es lo mismo que saldría al preguntar más tarde.
	var antes: Dictionary = {}
	for c in f.formas:
		antes[c] = _resumen(f.formas[c])
	for c in antes:
		f.formas.erase(c)
		f._pend[c] = [0, 0]
	t0 = Time.get_ticks_usec()
	f._resolver_formas()
	print("@@calcularlas todas: %.0f ms" % (float(Time.get_ticks_usec() - t0) / 1000.0))
	var distintas: PackedStringArray = []
	for c in antes:
		if _resumen(f.formas.get(c, [])) != antes[c]:
			distintas.append(str(c))
	_ok("las formas adelantadas son las mismas que calculadas después", distintas.is_empty(), ", ".join(distintas))

	# La cámara junto a los setos de la campana y del laberinto.
	_ok("el Bosque 01 lleva apagado el rayo que acerca la cámara", not bool(maqueta.get("anti_pared")))
	for caso in [[Vector2i(26, 74), 0.0], [Vector2i(26, 74), 270.0], [Vector2i(16, 22), 0.0], [Vector2i(29, 9), 180.0]]:
		colocar_jugador(caso[0])
		maqueta.set("_giro_cam", caso[1])
		maqueta.set("_camara_salto", true)
		await avanzar(4)
		var fr: float = float(maqueta.get("_fraccion_pared"))
		_ok("cámara a su distancia en %s mirando a %d°" % [str(caso[0]), int(caso[1])], fr > 0.95, "%.2f" % fr)


func _resumen(l: Array) -> String:
	var t := PackedStringArray()
	for x in l:
		t.append(str((x as Dictionary)["poli"]))
	t.sort()
	return "|".join(t)
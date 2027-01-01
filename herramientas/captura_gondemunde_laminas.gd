extends "res://herramientas/captura_salas_montados.gd"
## 25/12/2026 · Fotos de las tres salas nuevas de Gondemunde y de los tres atajos, antes / a medias / resueltos (docs/conceptos/gondemunde_laminas/juego/).
## <nombre>_<1antes|2medias|3resuelto>.jpg (el encuadre entero) y ..._cerca.jpg (la cámara de la jugadora). NECESITA VENTANA. Un nivel por proceso:
##   godot --path . --script res://herramientas/captura_gondemunde_laminas.gd -- nivel=GondPrision
##   godot --path . --script res://herramientas/captura_gondemunde_laminas.gd -- nivel=GondTorre


func _escenario() -> void:
	Partida.AUTOGUARDADO = false           # con ventana se autoguardaría en la partida de verdad
	kit_de_pruebas = true
	DIR = "res://docs/conceptos/gondemunde_laminas/juego"
	var nivel: String = "GondPrision"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nivel="):
			nivel = a.trim_prefix("nivel=")
	Flags.nuevo()
	Estado.nuevo()
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/Prueba%s.tscn" % nivel, true)
	if maqueta == null:
		return
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var z: Puzle3D = maqueta.get_node("Puzles") as Puzle3D
	jugador.set("vida", 99999.0)
	if nivel == "GondPrision":
		await _cocinas(z)
		await _atajos()
	else:
		await _caldera(z)
		await _vigas(z)
	quit(0)


func _par(nombre: String, r: Rect2i, pie: Vector2i, espera: float = 3.0) -> void:
	colocar_jugador(pie)
	jugador.set("vida", 99999.0)
	await avanzar_s(espera)
	_ocultar_paneles()
	await _foto_amplia(r, "%s/%s.jpg" % [DIR, nombre])
	await _foto_normal("%s/%s_cerca.jpg" % [DIR, nombre])
	print("foto ", nombre)


func _cocinas(z: Puzle3D) -> void:
	var r := Rect2i(16, 28, 9, 9)
	var pie := Vector2i(20, 34)
	var br: Node = z.nodo("cat7_br")
	await _par("gt_cocinas_1antes", r, pie)
	for y in [31, 32, 33]:
		br.call("apagar", Vector2i(20, y))
	await _par("gt_cocinas_2medias", r, pie, 1.2)
	var li: Node = z.nodo("cat7_l1")
	if li != null:
		li.set("muerto", true)
		var cuerpo: Variant = li.get("cuerpo")
		if cuerpo is Node:
			(cuerpo as Node).queue_free()
		li.queue_free()
	await avanzar_s(0.3)
	for y in [31, 32, 33]:
		for x in range(17, 24):
			br.call("apagar", Vector2i(x, y))
	await _par("gt_cocinas_3resuelto", r, pie)


func _caldera(z: Puzle3D) -> void:
	var r := Rect2i(53, 20, 9, 9)
	var pie := Vector2i(57, 26)
	var cal: Node = z.nodo("cat6_caldera")
	await _par("gt_caldera_1antes", r, pie)
	cal.call("llenar")
	await _par("gt_caldera_2medias", r, pie, 2.0)
	cal.call("encender")
	await _par("gt_caldera_3resuelto", r, pie, 3.5)


func _vigas(z: Puzle3D) -> void:
	var r := Rect2i(36, 3, 9, 9)
	var pie := Vector2i(40, 10)
	var pas: Node = z.nodo("cat7_pas")
	await _par("gt_vigas_1antes", r, pie)
	pas.call("mojar", Vector2i(40, 8))
	pas.call("quemar_raices")
	await _par("gt_vigas_2medias", r, pie, 1.6)
	await _par("gt_vigas_3resuelto", r, pie, 14.0)   # las tablas que arden caen a los 5 s y vuelven a los 6


func _atajos() -> void:
	# [nombre, ramal, encuadre, casilla de la jugadora (orilla sur o hornacina)]
	var lista: Array = [
		["atajo_acequia", "gs_acequia", Rect2i(17, 5, 8, 6), Vector2i(22, 8)],
		["atajo_bocas", "gs_ronda", Rect2i(28, 3, 8, 7), Vector2i(30, 8)],
		["atajo_caneria_aljibe", "gs_caneria", Rect2i(18, 8, 8, 5), Vector2i(22, 10)],
		["atajo_caneria_origen", "", Rect2i(3, 1, 8, 5), Vector2i(6, 3)],
	]
	await _par("atajo_caneria_origen_1antes", Rect2i(3, 1, 8, 5), Vector2i(6, 3))
	for a in lista:
		if String(a[1]) != "":
			await _par(String(a[0]) + "_1antes", a[2], a[3])
			Flags.i().poner("gondprision.%s.ramal" % String(a[1]))
			await _par(String(a[0]) + "_2medias", a[2], a[3], 0.35)
			await _par(String(a[0]) + "_3resuelto", a[2], a[3])
		else:
			await _par(String(a[0]) + "_3resuelto", a[2], a[3])

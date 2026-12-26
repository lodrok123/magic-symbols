extends "res://herramientas/captura_mecanismos.gd"
## 25/12/2026 · Fotos de los mecanismos CARGADOS (la bola puesta en la placa, la báscula a medias y llena, la bola a medio empujar). NECESITA VENTANA. Un nivel por proceso:
##   godot --path . --script res://herramientas/captura_mecanismos_cargados.gd -- nivel=PuestoLeonardo dir=res://docs/conceptos/mecanismos/despues


func _escenario() -> void:
	Partida.AUTOGUARDADO = false
	kit_de_pruebas = true
	var nivel: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nivel="):
			nivel = a.trim_prefix("nivel=")
		elif a.begins_with("dir="):
			DIR = a.trim_prefix("dir=")
	Flags.nuevo()
	Estado.nuevo()
	root.get_window().size = Vector2i(1280, 720)
	var escena: String = "res://escenas/Prueba%s.tscn" % nivel
	if not ResourceLoader.exists(escena):
		escena = "res://escenas/%s.tscn" % nivel
	await cargar(escena, true)
	if maqueta == null:
		quit(1)
		return
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if nivel == "PuestoLeonardo":
		# la bola grande, en la cuna de una placa
		await _llevar("cat3_roca", Vector2i(60, 30))
		await _pieza(Vector2i(60, 30), "%s/%s__placa_con_bola.jpg" % [DIR, nivel])
		# la báscula: vacía, con uno (falta más) y con los dos
		await _llevar("cat14_rb", Vector2i(47, 27))
		await _pieza(Vector2i(49, 25), "%s/%s__bascula_0.jpg" % [DIR, nivel])
		await _llevar("cat14_rp", Vector2i(50, 25))
		await _pieza(Vector2i(49, 25), "%s/%s__bascula_1.jpg" % [DIR, nivel])
		await _llevar("cat14_rb", Vector2i(49, 25))
		await _pieza(Vector2i(49, 25), "%s/%s__bascula_2.jpg" % [DIR, nivel])
	else:
		await _llevar("cats1_ro", Vector2i(15, 71))
		await _pieza(Vector2i(15, 71), "%s/%s__placa_con_bola.jpg" % [DIR, nivel])
	print("FOTOS LISTAS ", nivel)
	quit(0)


## Pone la roca `id` en la casilla `c` sin empujarla (con su peso y su solidez).
func _llevar(id: String, c: Vector2i) -> void:
	var r: BloqueEmpujable3D = maqueta.find_child(id, true, false) as BloqueEmpujable3D
	if r == null:
		print("NO ESTÁ ", id)
		return
	Terreno3D.liberar_celda(r.celda)
	r.call("_olvidar", r.celda)
	r.celda = c
	r.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	Terreno3D.bloquear_celda(c)
	r.call("_registrar", c)
	await avanzar_s(2.0)

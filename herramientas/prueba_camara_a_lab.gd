extends "res://herramientas/escenario_base.gd"
## Prueba sin ventana de la escena de prueba de la cámara A (4/12/2026, laboratorios/LabCamaraPerspectivaPruebaA3D.tscn): arranca en A (A4), el piso y la
## escalera del pack están montados y se suben andando, y en combate (un guerrero persiguiendo) la H abre el libro.
##   Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/prueba_camara_a_lab.gd


func _tecla(k: Key, pulsada: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = pulsada
	Input.parse_input_event(ev)


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	await cargar("res://laboratorios/LabCamaraPerspectivaPruebaA3D.tscn", false)
	_ok("1 arranca en el modo A con el preajuste A4", int(maqueta.get("cp_modo")) == 1 and String(maqueta.call("_nombre_preset")) == "A4")
	_ok("2 piso a nivel 2 y escalera del pack montados", Terreno3D.altura_en(Vector2i(13, 4)) == 2
		and maqueta.find_children("*", "", true, false).any(func(n): return n.scene_file_path.ends_with("lost_stair_b.tscn")))
	_ok("3 H y T son teclas del libro y el libro se abre en combate (en el juego, 4/12)", Lanzador3D.LIBRO_EN_COMBATE and not Lanzador3D.combate_impide_libro(3)
		and InputMap.action_get_events("libro").any(func(e): return e is InputEventKey and (e as InputEventKey).keycode == KEY_H)
		and InputMap.action_get_events("libro").any(func(e): return e is InputEventKey and (e as InputEventKey).keycode == KEY_T))
	# 5/12: el puente del lab es de una casilla de ancho y dos filas: un modelo por fila, cruzando el río (antes salían girados).
	var props: Node = maqueta.get("_props")
	var puentes: Array = props.get_children().filter(func(n): return String(n.name).begins_with("puente_"))
	# El río corre de este a oeste: se cruza de norte a sur, el modelo sin girar (paso por su Z) y uno por fila (10 y 11), en la columna 12.
	_ok("3b el puente (dos filas) lleva un modelo por fila, sin girar (%d)" % puentes.size(), puentes.size() == 2
		and puentes.all(func(n): return String(n.name).begins_with("puente_12_") and absf((n as Node3D).rotation.y) < 0.01),
		str(puentes.map(func(n): return String(n.name))))
	# 5/12: pétalos y hojas del aire: se desvanecen cerca de la cámara y salen más pequeños con la revisión de arte encendida.
	var fx: Node = maqueta.get("_efectos")
	var a1: GPUParticles3D = fx.get_node_or_null("Ambiente1") as GPUParticles3D
	var mat_a: StandardMaterial3D = (a1.draw_pass_1 as QuadMesh).material as StandardMaterial3D if a1 != null else null
	_ok("3c los pétalos se desvanecen cerca de la cámara y salen más pequeños", mat_a != null
		and mat_a.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA and (a1.draw_pass_1 as QuadMesh).size.x < 0.2)
	await avanzar_s(1.0)
	# Sube la escalera andando hacia el norte.
	colocar_jugador(Vector2i(11, 9))
	await avanzar(5)
	maqueta.set("_giro_cam", 0.0)
	_tecla(KEY_W, true)
	var inicio: float = reloj.t
	while reloj.t - inicio < 6.0 and Terreno3D.celda_de(jugador.position).y > 5:
		await process_frame
	_tecla(KEY_W, false)
	await avanzar(5)
	var c: Vector2i = Terreno3D.celda_de(jugador.position)
	_ok("4 sube la escalera andando hasta el piso (casilla %s, nivel %d)" % [str(c), Terreno3D.altura_en(c)], Terreno3D.altura_en(c) == 2)
	# Combate: junto a un guerrero hasta que persiga; entonces la H abre el libro.
	colocar_jugador(Vector2i(20, 8))
	var t0: float = reloj.t
	while reloj.t - t0 < 6.0 and Sensacion3D.enemigos_en_combate(jugador).is_empty():
		await process_frame
	var en_combate: int = Sensacion3D.enemigos_en_combate(jugador).size()
	# 7/12 (MS-310): en combate el encuadre se abre poco a poco (fov +FOV_COMBATE) sin acercar la cámara.
	await avanzar_s(1.5)
	var k_c: float = float(maqueta.get("_combate_k"))
	var fov_c: float = (maqueta.get("_camara") as Camera3D).fov
	_ok("5a en combate el encuadre se abre (k %.2f, fov %.1f sobre %.1f)" % [k_c, fov_c, float(maqueta.get("cp_fov"))],
		en_combate > 0 and k_c > 0.9 and fov_c > float(maqueta.get("cp_fov")) + 4.0)
	_tecla(KEY_H, true)
	await avanzar(3)
	_tecla(KEY_H, false)
	await avanzar(3)
	var abierto: bool = lanzador.libro_abierto() or lanzador.libro_nuevo_abierto()
	_ok("5 en combate (%d enemigos persiguiendo) la H abre el libro" % en_combate, en_combate > 0 and abierto)
	_ok("5b en combate quedan pocos pétalos (%.2f)" % a1.amount_ratio, a1.amount_ratio < 0.9)
	_ok("6 con el libro abierto el ratón se suelta", bool(maqueta.call("_ui_abierta")))
	_tecla(KEY_H, true)
	await avanzar(3)
	_tecla(KEY_H, false)
	await avanzar(3)
	_ok("7 la H lo vuelve a cerrar", not (lanzador.libro_abierto() or lanzador.libro_nuevo_abierto()))

extends SceneTree
## REVISIÓN DE ALTURAS (8/12/2026, Pablo: «revisa que las texturas se comportan bien y no quedan como papel pintado»). NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_alturas.gd -- <carpeta> [bosque,cueva,ruinas]
## Monta el mapa LabAlturas (−1 foso, 0 suelo, +1 y +2 terrazas, y agua) con la maqueta de cada estilo, fija las alturas con
## Terreno3D.fijar_altura y las dibuja con TerraFina3D._montar_terrazas (el código del juego, con los materiales de la maqueta).
## Fotografía con la cámara del juego (ortográfica, mirando al norte) una vista general y tres de cerca. No cambia nada del juego.
const S: float = 2.3
const MAPA: String = "LabAlturas"
const ESTILOS: Dictionary = {
	"bosque": {"zona_luz": "bosque"},
	"cueva": {"zona_luz": "cueva"},
	"ruinas": {"zona_luz": "mazmorra_techada", "ruinas_completas": true},
}
## [casilla x, casilla y, tamaño de cámara, nivel de la y del foco]
const VISTAS: Dictionary = {
	"general": [8.5, 6.0, 15.0, 0],
	"pared_2": [12.5, 4.5, 5.5, 1],
	"escalon_1_2": [5.0, 4.0, 5.5, 1],
	"foso": [4.5, 8.5, 5.0, 0],
}


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		push_error("uso: -- <carpeta> [bosque,cueva,ruinas]")
		quit(2)
		return
	var carpeta: String = a[0]
	var estilos: PackedStringArray = (a[1] if a.size() > 1 else "bosque,cueva,ruinas").split(",")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	DirAccess.make_dir_recursive_absolute(carpeta)
	for est in estilos:
		await _un_estilo(String(est), carpeta)
	quit()


func _un_estilo(est: String, carpeta: String) -> void:
	var m := Node3D.new()
	m.set_script(load("res://presentacion/prueba_test2.gd"))
	m.name = "LabAlturas_" + est
	m.set("fuego_nuevo", true)
	m.set("nivel", MAPA)
	m.set("estilo", est)
	m.set("agua_fisica", true)
	m.set("agua_corre", false)
	m.set("kit", "pruebas")
	m.set("usar_escena", false)
	for k in ESTILOS[est]:
		m.set(k, ESTILOS[est][k])
	var pz := Node.new()
	pz.name = "Puzles"
	pz.set_script(load("res://escenas/puzle.gd"))
	m.add_child(pz)
	root.add_child(m)
	for _i in 120:
		await process_frame
	Jugador3D.tope_niveles_nivel = 2
	for y in range(1, 4):
		for x in range(2, 16):
			Terreno3D.fijar_altura(Vector2i(x, y), 2)
	for y in range(4, 6):
		for x in range(2, 9):
			Terreno3D.fijar_altura(Vector2i(x, y), 1)
	# Sin añadirlo al árbol: en el árbol, TerraFina3D arranca su nivel (titán, suelo del escenario, alturas de Terra Fina) y lo tapa todo.
	var tf := TerraFina3D.new()
	tf.m = m
	tf.call("_montar_terrazas", m.get("_mapa"), S)
	tf.free()
	for _i in 60:        # el labio de los escalones lo rehace la maqueta al sondear alturas (cada 0,5 s)
		await process_frame
	_ocultar_ui(root)
	var jug: Node3D = m.get("_jugador") as Node3D
	if jug != null:
		jug.position = Terreno3D.centro_de(Vector2i(8, 7), Terreno3D.y_pies(Vector2i(8, 7)))
	for k in VISTAS.keys():
		var v: Array = VISTAS[k]
		var foco := Vector3((float(v[0]) + 0.5) * S, Terreno3D.alto_suelo + float(int(v[3])) * Terreno3D.ALTO_NIVEL, (float(v[1]) + 0.5) * S)
		# La cámara del juego sigue a la jugadora (aunque se le quite `_jugador`): se la lleva al foco de la vista.
		if jug != null:
			var cf := Vector2i(int(v[0]), int(v[1]))
			jug.position = Terreno3D.centro_de(cf, Terreno3D.y_pies(cf))
		m.set("_foco", foco)
		m.set("_tam_camara", float(v[2]))
		var cam: Camera3D = m.get("_camara") as Camera3D
		cam.size = float(v[2])
		m.call("_colocar_camara")
		for _i in 40:
			await process_frame
		if k == "general":
			var terr: MeshInstance3D = m.get_node_or_null("Terrazas") as MeshInstance3D
			print("TERRAZAS %s · malla=%s · superficies=%d · caja=%s" % [est, str(terr != null and terr.mesh != null), terr.mesh.get_surface_count() if terr != null and terr.mesh != null else 0, str(terr.get_aabb()) if terr != null else "-"])
			for q in [[Vector2i(2, 1), 2], [Vector2i(15, 3), 2], [Vector2i(2, 5), 1], [Vector2i(8, 5), 1], [Vector2i(3, 8), 0], [Vector2i(14, 9), 0], [Vector2i(8, 11), 0]]:
				var pq: Vector3 = Terreno3D.centro_de(q[0], Terreno3D.alto_suelo + float(q[1]) * Terreno3D.ALTO_NIVEL)
				print("  casilla %s nivel %d → pantalla %s" % [str(q[0]), int(q[1]), str(cam.unproject_position(pq))])
		var img: Image = root.get_viewport().get_texture().get_image()
		var ruta: String = "%s/%s_%s.png" % [carpeta, est, k]
		img.save_png(ruta)
		print("captura ", ruta, " ", img.get_size(), " viewport ", root.get_viewport().get_visible_rect().size)
		# Depuración (variable de entorno ALTURAS_DEPURA=1): la malla de las terrazas en rojo y sin ella, para ver qué es de quién.
		if k == "general" and OS.get_environment("ALTURAS_DEPURA") == "1":
			var terr2: MeshInstance3D = m.get_node_or_null("Terrazas") as MeshInstance3D
			var rojo := StandardMaterial3D.new()
			rojo.albedo_color = Color(1, 0, 0)
			rojo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			rojo.cull_mode = BaseMaterial3D.CULL_DISABLED
			terr2.material_override = rojo
			for _i in 10:
				await process_frame
			root.get_viewport().get_texture().get_image().save_png("%s/%s_%s_depura.png" % [carpeta, est, k])
			terr2.material_override = null
			terr2.visible = false
			for _i in 10:
				await process_frame
			root.get_viewport().get_texture().get_image().save_png("%s/%s_%s_sin_terrazas.png" % [carpeta, est, k])
			terr2.visible = true
	_medir(m, est)
	Jugador3D.tope_niveles_nivel = 0
	m.queue_free()
	for _i in 10:
		await process_frame


## Datos del material de los costados: textura, repeticiones y cuántos texeles caen en una pared de un nivel.
func _medir(m: Node3D, est: String) -> void:
	var ml: Material = m.get("_mat_lado_suelo") as Material
	if ml is StandardMaterial3D:
		var sm := ml as StandardMaterial3D
		var t: Texture2D = sm.albedo_texture
		var tam: Vector2i = Vector2i(t.get_width(), t.get_height()) if t != null else Vector2i.ZERO
		var rep: Vector3 = sm.uv1_scale
		var u_por_tile: Vector2 = Vector2(1.0 / rep.x, 1.0 / rep.y) if rep.x > 0.0 and rep.y > 0.0 else Vector2.ZERO
		print("MEDIDA %s · costado: %s · %s px · triplanar=%s · una repetición cada %.2f u (horiz.) × %.2f u (vert.) · mapa de normales=%s · pared de 1 nivel (%.3f u) = %.0f %% del alto de la textura · %.0f px/u" % [
			est, t.resource_path if t != null else "(sin textura)", str(tam), str(sm.uv1_triplanar), u_por_tile.x, u_por_tile.y, str(sm.normal_enabled),
			Terreno3D.ALTO_NIVEL, 100.0 * Terreno3D.ALTO_NIVEL / maxf(u_por_tile.y, 0.001), float(tam.y) / maxf(u_por_tile.y, 0.001)])
	else:
		print("MEDIDA %s · costado: %s" % [est, str(ml)])


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer and not (h is TiltShift3D) and h.name != "Vineta3D":
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)

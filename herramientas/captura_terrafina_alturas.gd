extends SceneTree
## REVISIÓN DE ALTURAS EN TERRA FINA (11/12/2026). NECESITA VENTANA.
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_terrafina_alturas.gd -- <carpeta>
## Abre PruebaTerraFina (el único nivel del juego con `; altura`) y lo fotografía con la cámara del juego en los cambios de altura.
## Además mide: (1) piezas de _props cuyo pie queda por debajo del suelo de su terraza (enterradas bajo la tapa);
## (2) los muros `#` que lindan con una terraza más alta que ellos (hasta el 11/12 _montar_terrazas no dibujaba esa cara: había hueco).
const S: float = 2.3
## [nombre, casilla x, casilla y, tamaño de cámara, casilla donde se pone a la jugadora]
const VISTAS: Array = [
	["cauce", 4.5, 18.9, 9.0, Vector2i(6, 19)],
	["huerto", 2.0, 14.0, 10.0, Vector2i(3, 15)],
	["escalera", 9.0, 14.0, 11.0, Vector2i(9, 14)],
	["puente", 9.0, 20.5, 9.0, Vector2i(9, 20)],
	["cueva", 12.5, 10.0, 9.0, Vector2i(12, 11)],
	["pueblo", 9.0, 11.0, 46.0, Vector2i(9, 11)],
	["templo", 9.0, 2.0, 20.0, Vector2i(9, 2)],
	["barrio", 5.5, 15.0, 10.0, Vector2i(5, 16)],
	["general", 9.0, 12.0, 26.0, Vector2i(9, 13)],
	["acantilado_1_2_oeste", 4.0, 8.5, 7.0, Vector2i(4, 9)],
	["acantilado_1_2_paso", 9.0, 8.5, 7.0, Vector2i(9, 9)],
	["seto_0_1", 9.0, 18.0, 7.0, Vector2i(6, 19)],
	["salida_este", 17.0, 4.0, 6.0, Vector2i(17, 4)],
	["borde_sur_1", 5.0, 17.0, 5.0, Vector2i(5, 17)],
	["pie_muro_2", 4.0, 9.0, 4.0, Vector2i(4, 9)],
]


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	var carpeta: String = a[0] if a.size() > 0 else "user://captura_terrafina_alturas"
	DirAccess.make_dir_recursive_absolute(carpeta)
	var m: Node3D = (load("res://escenas/PruebaTerraFina.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(m)
	for _i in 180:
		await process_frame
	_ocultar_ui(root)
	_medir(m)
	# Vista de conjunto sin desenfoque para comprobar el encaje de los módulos.
	var vista := Camera3D.new()
	m.add_child(vista)
	vista.position = Vector3(31, 25, 72)
	vista.look_at(Vector3(21.85, 7, 26))
	vista.fov = 51
	vista.make_current()
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(carpeta.path_join("tf_conjunto.png"))
	vista.free()
	(m.get("_camara") as Camera3D).make_current()
	var jug: Node3D = m.get("_jugador") as Node3D
	for v in VISTAS:
		var cf: Vector2i = v[4]
		if jug != null:
			jug.position = Terreno3D.centro_de(cf, Terreno3D.y_superficie(Terreno3D.centro_de(cf)))
		var foco := Vector3((float(v[1]) + 0.5) * S, Terreno3D.y_pies(cf), (float(v[2]) + 0.5) * S)
		m.set("_foco", foco)
		m.set("_tam_camara", float(v[3]))
		var cam: Camera3D = m.get("_camara") as Camera3D
		cam.size = float(v[3])
		m.set("_camara_salto", true)
		m.call("_colocar_camara")
		for _i in 40:
			await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		var ruta: String = "%s/tf_%s.png" % [carpeta, v[0]]
		img.save_png(ruta)
		print("captura ", ruta)
	Jugador3D.tope_niveles_nivel = 0
	quit()


func _medir(m: Node3D) -> void:
	var props: Node = m.get("_props") as Node
	var enterradas: int = 0
	if props != null:
		for h in props.get_children():
			var n3 := h as Node3D
			if n3 == null:
				continue
			var c: Vector2i = Terreno3D.celda_de(n3.global_position)
			var n: int = Terreno3D.altura_en(c)
			if n <= 0:
				continue
			var yp: float = Terreno3D.y_pies(c)
			if n3.global_position.y < yp - 0.2:
				enterradas += 1
				print("ENTERRADA %s en %s (nivel %d): y=%.2f, suelo de la terraza=%.2f" % [n3.name, str(c), n, n3.global_position.y, yp])
	print("MEDIDA piezas enterradas bajo terrazas: %d" % enterradas)
	# Muros # junto a terrazas: altura del muro dibujado (AABB de lo que haya en su casilla) frente a la tapa de la terraza.
	var mapa: PackedStringArray = m.get("_mapa")
	var huecos: int = 0
	for y in range(int(m.get("_alto"))):
		for x in range(int(m.get("_ancho"))):
			var c := Vector2i(x, y)
			if String(mapa[y][x]) != "#":
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var v: Vector2i = c + d
				if v.x < 0 or v.y < 0 or v.y >= mapa.size() or v.x >= mapa[v.y].length():
					continue
				var nv: int = Terreno3D.altura_en(v)
				if nv > 0 and String(mapa[v.y][v.x]) != "#":
					huecos += 1
					if huecos <= 12:
						print("MURO_JUNTO_A_TERRAZA %s junto a %s (nivel %d, tapa y=%.2f)" % [str(c), str(v), nv, Terreno3D.y_pies(v)])
	print("MEDIDA caras de terraza contra muro # (hasta el 11/12 _montar_terrazas no las dibujaba): %d" % huecos)
	var j: Node3D = m.get("_jugador") as Node3D
	if j != null:
		var cj: Vector2i = Terreno3D.celda_de(j.position)
		print("MEDIDA jugadora al empezar: casilla %s y=%.2f, suelo=%.2f" % [str(cj), j.position.y, Terreno3D.y_pies(cj)])


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer and not (h is TiltShift3D) and h.name != "Vineta3D":
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)

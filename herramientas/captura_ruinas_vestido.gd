extends "res://herramientas/captura_niveles_cueva_ruinas.gd"
## 7/12/2026 (Pablo: «mete elementos acorde al pptx, que no sean salas vacías»): fotos del modo `completo` (cámara del juego, un sitio por foto) de las
## ruinas con el VESTIDO del generador (`vestido` en el lote; ver «Vestido de las ruinas» en generador_mazmorra.gd).
##   godot --path . --script res://herramientas/captura_ruinas_vestido.gd -- [nivel=RuinasGlifos|RecorridoCarcel|RuinasAlternativasA]
## Salida: output/ruinas_vestido_2026-12-07/<nivel>/. Las fotos de RuinasGlifos SIN vestido (mismo mapa, mismos sitios) están en
## output/ruinas_material_2026-12-07/ahora/RuinasGlifos/.
const NIVELES_JUEGO: Array = ["RuinasGlifos", "RecorridoCarcel", "RuinasAlternativasA"]


func _escenario() -> void:
	var solo_nivel: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nivel="):
			solo_nivel = a.substr(6)
		elif a.begins_with("zona="):      # 7/12: una sola foto de esa casilla, como en la base (`zona=x,y foto=nombre`)
			var xy: PackedStringArray = a.substr(5).split(",")
			_zona = Vector2i(int(xy[0]), int(xy[1]))
		elif a.begins_with("foto="):
			_foto = a.substr(5)
	_completo = true
	_dir_sueltas = ProjectSettings.globalize_path("user://capturas_sueltas")
	DirAccess.make_dir_recursive_absolute(_dir_sueltas)
	root.get_window().size = Vector2i(1600, 900)
	for n in NIVELES_JUEGO:
		if solo_nivel != "" and solo_nivel != n:
			continue
		# con `-- sin-estilo-comun` (lo lee EstiloComun3D) las fotos van a <nivel>_sin_estilo, para comparar la unificación de materiales
		var sufijo: String = "_sin_estilo" if OS.get_cmdline_user_args().has("sin-estilo-comun") else ""
		# 7/12 (lámina de maderas): `sufijo=X` cambia la carpeta y `pack_madera=r,g,b,desat` pone en memoria el tinte y la desaturación de la
		# madera del pack de ruinas (MI_Wall_Wood.tres; el .tres no se toca). La madera de las otras piezas va con la variable ESTILO_MADERA.
		for a in OS.get_cmdline_user_args():
			if a.begins_with("sufijo="):
				sufijo = "_" + a.substr(7)
			elif a.begins_with("pack_madera="):
				var v: PackedFloat64Array = a.substr(12).split_floats(",")
				var m: ShaderMaterial = load("res://arte/stylescape/materiales/MI_Wall_Wood.tres") as ShaderMaterial
				if m != null and v.size() == 4:
					m.set_shader_parameter("tinte", Color(v[0], v[1], v[2]))
					m.set_shader_parameter("desaturacion", v[3])
		_dir = ProjectSettings.globalize_path("res://output/ruinas_vestido_2026-12-07/%s%s" % [n, sufijo])
		DirAccess.make_dir_recursive_absolute(_dir)
		await _nivel(n)

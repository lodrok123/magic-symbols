extends "res://herramientas/escenario_base.gd"
## 21/12/2026 · A/B DEL ASPECTO DE LAS OPTIMIZACIONES DE TIRONES. CON VENTANA:
##   godot --path . --resolution 1600x900 -s res://herramientas/captura_ab_tirones.gd -- etiqueta=on|off|off2 [escena=res://escenas/TerrafinaC.tscn] [salida=output/ab_tirones/cambio] [casillas=64,8;66,8;71,8]
## Carga el nivel, pone a la jugadora en cada casilla, espera 2 s y guarda
## <salida>/<x>_<y>_<etiqueta>.png. Se ejecuta una vez con el interruptor del cambio apagado y otra encendido (el interruptor es una constante: se edita
## el archivo entre las dos), más una tercera igual que la primera para saber cuánto cambia la imagen por sí sola (partículas, agua, viento).
## `herramientas/comparar_fotos_ab.py <carpeta> off on [off2]` saca la diferencia media y máxima y el % de píxeles distintos.

const CASILLAS_POR_DEFECTO: String = "64,8;66,8;71,8;55,22;20,41"


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/TerrafinaC.tscn"
	var etiqueta: String = "on"
	var salida: String = "output/ab_tirones/cambio"
	var casillas_txt: String = CASILLAS_POR_DEFECTO
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("etiqueta="):
			etiqueta = a.substr(9)
		elif a.begins_with("salida="):
			salida = a.substr(7)
		elif a.begins_with("casillas="):
			casillas_txt = a.substr(9)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join(salida))
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	for p in root.find_children("*", "ReflectionProbe", true, false):
		var rp := p as ReflectionProbe
		print("@@AB sonda de reflejo en %s (casilla %s) tamaño %s modo %d" % [str(rp.global_position), str(Terreno3D.celda_de(rp.global_position)), str(rp.size), rp.update_mode])
	for txt in casillas_txt.split(";"):
		var xy: PackedStringArray = txt.split(",")
		var c := Vector2i(int(xy[0]), int(xy[1]))
		if not Terreno3D.en_mapa(c):
			continue
		colocar_jugador(c)
		await avanzar_s(2.0)
		var img: Image = root.get_texture().get_image()
		var ruta: String = ProjectSettings.globalize_path("res://").path_join(salida).path_join("%d_%d_%s.png" % [c.x, c.y, etiqueta])
		img.save_png(ruta)
		print("@@AB %s casilla %s -> %s" % [etiqueta, str(c), ruta])
	print("@@AB fin")

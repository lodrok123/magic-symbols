extends "res://herramientas/escenario_base.gd"
## 18/12/2026 · DESGLOSE DEL TIRÓN AL APUNTAR. `medir_tirones` mide que `cast_page` (entrar a apuntar) cuesta 30-40 ms de CPU cada vez y 60+ la primera.
## Aquí se repite lo que hace `Lanzador3D.cast_page` → `_entrar_modo_lanzar`, paso a paso y cronometrado (la copia de sus pasos tiene que seguir a la del lanzador).
##   godot --path . --resolution 1600x900 -s res://herramientas/medir_apuntar_desglose.gd -- [escena=...] [n=6] [elemento=fuego]

func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/PruebaBosque01Prototipo01.tscn"
	var n: int = 6
	var elemento: String = "fuego"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("elemento="):
			elemento = a.substr(9)
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	jugador.set("vida", 99999.0)
	Repertoire.unlock_sigil("flecha")
	await avanzar_s(3.0)
	var filas: Array = []
	for k in n:
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element(elemento)
		lanzador.place_sigil("flecha")
		lanzador.cooldown_left[0] = 0.0
		var t: Dictionary = {}
		var u: int = Time.get_ticks_usec()
		var ok: bool = lanzador._preparar_pagina(0)
		t["preparar_pagina"] = (Time.get_ticks_usec() - u) / 1000.0
		if not ok:
			print("@@APUNTAR no se pudo preparar la página")
			return
		# == _entrar_modo_lanzar(false, -1), por pasos ==
		u = Time.get_ticks_usec()
		lanzador.modo_lanzar = true
		lanzador._ts_antes = Engine.time_scale
		Engine.time_scale = Lanzador3D.RALENTIZADO
		var rune: RuneData = lanzador._preparado["rune"]
		var receta = lanzador._preparado["receta"]
		var forma_vfx: String = receta.forma_vfx()
		var conjuro_ual: bool = lanzador.usa_conjuro_ual(receta, Objetos.elemento_de(rune))
		var punto: String = String(lanzador.gesto_de(receta, rune)["punto"])
		t["receta_y_gesto"] = (Time.get_ticks_usec() - u) / 1000.0
		u = Time.get_ticks_usec()
		jugador.call("bloquear", true)
		t["bloquear"] = (Time.get_ticks_usec() - u) / 1000.0
		u = Time.get_ticks_usec()
		jugador.call("apuntar_lanzar", Objetos.elemento_de(rune), forma_vfx, Lanzador3D.RALENTIZADO, conjuro_ual, punto)
		t["jugador_apuntar_lanzar"] = (Time.get_ticks_usec() - u) / 1000.0
		u = Time.get_ticks_usec()
		lanzador._crear_marcadores(rune.color)
		t["crear_marcadores"] = (Time.get_ticks_usec() - u) / 1000.0
		u = Time.get_ticks_usec()
		Sensacion3D.carga(lanzador, Objetos.elemento_de(rune))
		t["sensacion_carga"] = (Time.get_ticks_usec() - u) / 1000.0
		u = Time.get_ticks_usec()
		lanzador.modo_cambiado.emit(true)
		t["senal_modo_cambiado"] = (Time.get_ticks_usec() - u) / 1000.0
		# Primer fotograma con el modo puesto (lo que se dibuja y procesa la primera vez)
		u = Time.get_ticks_usec()
		await process_frame
		t["1er_fotograma"] = (Time.get_ticks_usec() - u) / 1000.0
		u = Time.get_ticks_usec()
		await process_frame
		t["2o_fotograma"] = (Time.get_ticks_usec() - u) / 1000.0
		await avanzar_s(0.3)
		lanzador._salir_modo(false)
		lanzador._preparado = {}
		await avanzar_s(0.8)
		var txt: PackedStringArray = PackedStringArray()
		for key in t:
			txt.append("%s %.1f" % [key, float(t[key])])
		print("@@APUNTAR vez %d: %s" % [k + 1, " · ".join(txt)])
		filas.append(t)
	# Media sin la primera vez
	if filas.size() > 1:
		var media: Dictionary = {}
		for f in filas.slice(1):
			for key in f:
				media[key] = float(media.get(key, 0.0)) + float(f[key]) / float(filas.size() - 1)
		var txt2: PackedStringArray = PackedStringArray()
		for key in media:
			txt2.append("%s %.1f" % [key, float(media[key])])
		print("@@APUNTAR media de la 2.ª en adelante: ", " · ".join(txt2))

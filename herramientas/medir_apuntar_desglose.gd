extends "res://herramientas/escenario_base.gd"
## 18/12/2026 · DESGLOSE DEL TIRÓN AL APUNTAR. `medir_tirones` mide que `cast_page` (entrar a apuntar) cuesta 30-40 ms de CPU cada vez y 60+ la primera.
## Aquí se repite lo que hace `Lanzador3D.cast_page` → `_entrar_modo_lanzar`, paso a paso y cronometrado, y dentro de cada paso sus partes
## (la copia de los pasos tiene que seguir a la del lanzador, `Pj3D.apuntar` y `VfxToyJuego._empezar_carga_apuntando`).
##   godot --path . --resolution 1600x900 -s res://herramientas/medir_apuntar_desglose.gd -- [escena=...] [n=6] [elemento=fuego] [completo]
## `completo`: llama a `cast_page` tal cual (para medir antes/después de un arreglo, sin copiar pasos).

var _u: int = 0
var _t: Dictionary = {}


func _ini() -> void:
	_u = Time.get_ticks_usec()


func _fin(clave: String) -> void:
	var a: int = Time.get_ticks_usec()
	_t[clave] = float(_t.get(clave, 0.0)) + (a - _u) / 1000.0
	_u = a


func _toy() -> Object:
	for c in lanzador.get_signal_connection_list("modo_cambiado"):
		var o: Object = (c["callable"] as Callable).get_object()
		if o != null and o.has_method("_empezar_carga_apuntando"):
			return o
	return null


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/PruebaBosque01Prototipo01.tscn"
	var n: int = 6
	var elemento: String = "fuego"
	var completo: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("elemento="):
			elemento = a.substr(9)
		elif a == "completo":
			completo = true
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	jugador.set("vida", 99999.0)
	Repertoire.unlock_sigil("flecha")
	await avanzar_s(3.0)
	var filas: Array = []
	var toy: Object = _toy()
	for k in n:
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element(elemento)
		lanzador.place_sigil("flecha")
		lanzador.cooldown_left[0] = 0.0
		_t = {}
		if completo:
			_ini()
			lanzador.cast_page(0)
			_fin("cast_page")
		else:
			_ini()
			if not lanzador._preparar_pagina(0):
				print("@@APUNTAR no se pudo preparar la página")
				return
			_fin("preparar_pagina")
			lanzador.modo_lanzar = true
			lanzador._ts_antes = Engine.time_scale
			Engine.time_scale = Lanzador3D.RALENTIZADO
			var rune: RuneData = lanzador._preparado["rune"]
			var receta = lanzador._preparado["receta"]
			var el: String = Objetos.elemento_de(rune)
			var conjuro_ual: bool = lanzador.usa_conjuro_ual(receta, el)
			var punto: String = String(lanzador.gesto_de(receta, rune)["punto"])
			_fin("receta_y_gesto")
			jugador.call("bloquear", true)
			_fin("bloquear")
			# == Jugador3D.apuntar_lanzar → Pj3D.apuntar ==
			var pj: Node = jugador.pj
			if conjuro_ual:
				pj.apuntar_conjuro()
				_fin("pj.apuntar_conjuro")
			else:
				pj._quitar_chispas()
				pj.animacion_actual = ""
				var c: CasteoLibro3D = pj.casteo_libro()
				_fin("pj.casteo_libro")
				if c != null:
					pj.jugar(pj.rol_apuntar())
					_fin("pj.jugar(apuntar)")
					pj.libro_en_manos(true)
					_fin("pj.libro_en_manos")
					pj._esconder_libro_mano()
					_fin("pj.esconder_libro_mano")
					c.apuntar(CasteoLibro3D.variante_de_punto(punto), el)
					_fin("casteo.apuntar")
				else:
					pj.jugar("leer")
					pj.libro_en_manos(true)
					_fin("pj.leer")
			pj.set_velocidad_animacion(1.0 / Lanzador3D.RALENTIZADO)
			_fin("pj.velocidad")
			lanzador._crear_marcadores(rune.color)
			_fin("crear_marcadores")
			# == Sensacion3D.carga ==
			Sensacion3D.carga_fin(lanzador)
			_fin("aro.carga_fin")
			var aro := Sensacion3D.AroCarga.new()
			aro.name = "AroCarga"
			aro.lanz = lanzador
			aro.elemento = el
			aro.color = Vfx3D.COLOR.get(el, Color.WHITE)
			aro.visible = Sensacion3D.ACTIVA
			_fin("aro.new")
			lanzador.add_child(aro)
			_fin("aro.add_child")
			# == modo_cambiado: el FuegoToy de la mano y la previsión ==
			for cx in lanzador.get_signal_connection_list("modo_cambiado"):
				var cb: Callable = cx["callable"]
				var o: Object = cb.get_object()
				var nombre: String = (o.get_script().resource_path.get_file() if o != null and o.get_script() != null else str(o)) + "." + cb.get_method()
				if o == toy and toy != null:
					toy._retirar_carga()
					_fin("toy.retirar")
					var h = receta.call("hechizo", rune) if receta.has_method("hechizo") else null
					_fin("toy.hechizo")
					var t3: Node3D = toy._nuevo(el)
					_fin("toy.nuevo")
					toy._colgar(t3)
					_fin("toy.colgar")
					t3.global_position = toy._pos_mano_lanzador()
					t3.call("empezar_carga", toy.CARGA_APUNTAR_S * maxf(Engine.time_scale, 0.05), toy._radio_carga(h))
					_fin("toy.empezar_carga")
					toy._carga = t3
					toy._carga_el = el
					toy._carga_apuntando = true
				else:
					cb.call(true)
					_fin("señal:" + nombre)
		_ini()
		await process_frame
		_fin("1er_fotograma")
		await process_frame
		_fin("2o_fotograma")
		await avanzar_s(0.3)
		lanzador._salir_modo(false)
		lanzador._preparado = {}
		await avanzar_s(0.8)
		var txt: PackedStringArray = PackedStringArray()
		for key in _t:
			txt.append("%s %.1f" % [key, float(_t[key])])
		print("@@APUNTAR vez %d: %s" % [k + 1, " · ".join(txt)])
		filas.append(_t)
	if filas.size() > 1:
		var media: Dictionary = {}
		for f in filas.slice(1):
			for key in f:
				media[key] = float(media.get(key, 0.0)) + float(f[key]) / float(filas.size() - 1)
		var txt2: PackedStringArray = PackedStringArray()
		for key in media:
			txt2.append("%s %.1f" % [key, float(media[key])])
		print("@@APUNTAR media de la 2.ª en adelante: ", " · ".join(txt2))

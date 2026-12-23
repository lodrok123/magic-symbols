extends "res://herramientas/prueba_filtro_demo.gd"
## Segundo tramo del filtro: escribir TODOS los multiconjuntos mediante
## place_element/place_sigil y pasar por la validación real de las páginas.
## No confirma disparos: el barrido de ejecución es prueba_filtro_demo.gd.


func _initialize() -> void:
	await process_frame
	Flags.nuevo()
	Estado.nuevo()
	_montar()
	_jug.mundo = _m
	_jug.en_suelo = true
	_jug.set_physics_process(false)
	_l.set_process(false)
	_l.tinta = Tinta.new()
	Lanzador3D.aplicar_progresion("demo")
	# 10/12/2026: con ᛁ partida en haz y muro el universo de la demo son 7 glifos y el primer libro admite 6 (`CAPACIDAD_PRIMER_LIBRO`): esta prueba mide las páginas, no la capacidad, así que se quita el tope.
	Repertoire.fijar_capacidad(0, 0)
	for glifo in LibroRojo.UNIVERSO_DEMO_GLIFOS:
		Repertoire.unlock_sigil(glifo)
	for id in LibroRojo.UNIVERSO_DEMO_GLIFOS:
		if id == "haz":
			glifos_filtro.append("linea_x")          # 10/12/2026: ᛁ partida; en las páginas va con el nombre de su orientación
		elif id == "muro":
			glifos_filtro.append("linea_z")
		else:
			glifos_filtro.append(id)
	var tope: int = 2 if OS.get_cmdline_user_args().has("--corto") else Hechizo.MAX_GLIFOS
	var combos: Array = []
	_generar(glifos_filtro, tope, 0, [], combos)
	var rechazadas: Array = []
	var numero: int = 0
	var t0: int = Time.get_ticks_msec()
	for combo in combos:
		for elemento in LibroRojo.UNIVERSO_DEMO_SELLOS:
			numero += 1
			var id: String = "FD-%04d" % numero
			_l.select_page(0)
			_l.clear_sequence()
			_l.place_element(elemento)
			for glifo in combo:
				_l.place_sigil(glifo)
			_l.cooldown_left[0] = 0.0
			_l.tinta.actual = Tinta.MAXIMA_INICIAL
			# 7/12/2026 (Pablo, D02): fuego y agua sin glifos se admiten como TOQUE BÁSICO (antes el libro los rechazaba); el resto de sellos sin glifos seguiría rechazado (hoy la demo solo tiene fuego, agua y tierra).
			# 7/12/2026: regla del mundo «rayo o muro» (Pablo, 1/12; `Sigils.LINEAS_SIN_MEZCLA`): si se escriben ᛁ horizontal y vertical, el libro borra todas las ᛁ y la nueva no entra.
			# Lo que se espera en la página es lo que deja esa regla, no la combinación escrita.
			var queda: Array = _tras_regla_lineas(combo)
			var esperado: bool = not queda.is_empty() or elemento == "tierra" or Hechizo.es_toque_de(elemento, 0)
			var preparada: bool = _l._preparar_pagina(0)
			verificar_filtro(preparada == esperado, "la página se admite (con glifos, como piedra de tierra o como toque de fuego/agua): " + _l.feedback_text, id)
			verificar_filtro(_l.tinta.actual == Tinta.MAXIMA_INICIAL and _l.cooldown_left[0] == 0.0, "preparar no cobra ni activa recarga", id)
			verificar_filtro(not _l.modo_lanzar and is_equal_approx(Engine.time_scale, 1.0), "preparar no apunta ni altera el tiempo", id)
			if preparada:
				var h: Hechizo = _l._preparado["hechizo"]
				verificar_filtro(h.n_glifos == queda.size(), "no se pierde ningún glifo al escribir (salvo las ᛁ que borra la regla «rayo o muro»)", id)
				verificar_filtro(iguales_filtro(h.glifos, _contadores(queda)), "la página conserva orientación y repetición", id)
			else:
				rechazadas.append({"id": id, "elemento": elemento, "glifos": combo.duplicate(), "aviso": _l.feedback_text})
			_l._preparado = {}
		if numero % 300 == 0:
			print("PROGRESO PAGINAS: %d recetas, %d fallos" % [numero, _fallos])
			await process_frame
	resumen_filtro = {"paginas": numero, "tope_glifos": tope, "comprobaciones": comprobaciones_filtro, "fallos": _fallos, "segundos": (Time.get_ticks_msec() - t0) * 0.001, "rechazadas": rechazadas}
	var ruta: String = CARPETA_FILTRO + ("/paginas_cortas.json" if tope == 2 else "/paginas.json")
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		verificar_filtro(false, "se escribe el informe de páginas", "salida")
	else:
		f.store_string(JSON.stringify({"resumen": resumen_filtro, "incidencias": incidencias_filtro}, "\t"))
		f.close()
	for nodo in [_l, _jug, _m]:
		if is_instance_valid(nodo):
			nodo.queue_free()
	await process_frame
	print("RESUMEN: " + JSON.stringify(resumen_filtro))
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## Lo que queda en la página tras escribir `glifos` en orden con la regla «rayo o muro» (`Sigils.LINEAS_SIN_MEZCLA`): al llegar la ᛁ contraria se borran todas las ᛁ y la nueva no entra.
static func _tras_regla_lineas(glifos: Array) -> Array:
	var quedan: Array = []
	for g in glifos:
		# 22/12/2026: la regla lee la tabla de categorías (`Sigils.formas_chocan`): se van las formas que chocan con la nueva y la nueva no entra.
		if quedan.any(func(x: Variant) -> bool: return Sigils.formas_chocan(String(x), String(g))):
			quedan = quedan.filter(func(x: Variant) -> bool: return not Sigils.formas_chocan(String(x), String(g)))
			continue
		quedan.append(g)
	return quedan

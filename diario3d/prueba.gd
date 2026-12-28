extends "res://herramientas/prueba_puesto_leonardo.gd"
func _escenario() -> void:
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"
	Niveles.registrar("PuestoLeonardo", ESCENA)
	await _cargar_nivel("desde_fraga")
	var hojas: Dictionary = _pl.get("_hojas")
	for id in HojaLeonardo.ORDEN:
		var h: HojaLeonardo = hojas[id]
		colocar_jugador(Terreno3D.celda_de(h.global_position) + Vector2i(1,0))
		await avanzar(5)
		_ok("disponible "+id, h.activa and h._papel.visible)
		var inicio := h._papel.global_transform
		if h.usar().is_empty():
			_ok("acceso "+id,false)
			continue
		var espera := ceili(h._panel.get("paso")*60.0)
		await avanzar(espera+20)
		_ok("inmovil "+id, h._papel.global_transform.is_equal_approx(inicio))
		await avanzar(35)
		_ok("despegue "+id, paused and h._papel.position.y > 0.1)
		await avanzar(65)
		_ok("lectura "+id, h.leyendo() and h._papel.visible and is_equal_approx(h._papel.scale.x,0.34) and h._panel.get("foto").texture != null)
		var tecla := InputEventKey.new()
		tecla.keycode = KEY_T
		tecla.pressed = true
		h._panel._input(tecla)
		_ok("texto "+id, h._panel._raiz.visible)
		h._panel._input(tecla)
		h._panel.siguiente()
		await avanzar(58)
		_ok("guardado "+id, not paused and not h._papel.visible and Flags.i().tiene(h.flag))
		if id == "jornada1":
			h.usar()
			await avanzar(20)
			h._panel.siguiente()
			await avanzar(3)
			_ok("relectura sin duplicar", not paused and not h._papel.visible)
	_limpiar()

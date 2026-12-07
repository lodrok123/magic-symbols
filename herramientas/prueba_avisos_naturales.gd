extends "res://herramientas/prueba_elemental_jefe.gd"

func _aviso(c: Node3D, sonido: String) -> void:
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	var a: AvisoAtaque3D = AvisoAtaque3D.circulo(_m, c.global_position + Vector3(3, 0, 0), 1.0, 0.4, c)
	_ok("selección " + sonido, a._sonido_aviso() == sonido and Sfx.veces(sonido) == 1)
	if sonido.begins_with("prueba_aviso_") or AvisoAtaque3D.SONIDO_FAMILIA.values().has(sonido):      # 6/12: también los avisos por familia (R03/R04)
		_ok("no añade el aviso sintético " + sonido, Sfx.veces("aviso_ataque") == 0)
		var espacial: bool = false
		for p in root.get_children():
			if p is AudioStreamPlayer3D and p.stream.resource_path.get_file() == Sfx.archivos_de(Sfx.CATALOGO[sonido])[0]:
				espacial = p.global_position.is_equal_approx(c.global_position)
		_ok("la preparación se oye desde el enemigo " + sonido, espacial)
		var flujo: AudioStream = load(Sfx.CARPETA + String(Sfx.archivos_de(Sfx.CATALOGO[sonido])[0]))
		_ok("aviso breve para anticipación de 0,4 s " + sonido, flujo.get_length() <= 0.36)
	_ok("no cambia el plazo del impacto", is_equal_approx(a.t_impacto, 0.4))
	a.queue_free()

func _initialize() -> void:
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	await process_frame
	_montar()
	Sfx.REGISTRAR = true
	var pj: Pj3D = _m._personaje(["goblin_warrior_chibi"], _pos(Vector2i(3,Y)))
	var goblin: Combate3D = Combate3D.equipar(pj, _m, _jug, _l)
	goblin.set_physics_process(false)
	var golem: Golem3D = Golem3D.invocar_golem(_m, _pos(Vector2i(5,Y)), _jug, _l)
	golem.set_physics_process(false)
	var limo: Limo3D = Limo3D.crear(_m, _pos(Vector2i(7,Y)))
	limo.set_physics_process(false)
	var elemental: Combate3D = _nuevo(Vector2i(9,Y), false)
	AvisoAtaque3D.PROBAR_AVISOS_NATURALES = true
	# 6/12 (revisión SFX, R03 B / R04 B): el goblin con arma suena «aviso_arma» (manda sobre la prueba «prueba_aviso_goblin» del 1/12) y el arquero «aviso_arco».
	_aviso(goblin, "aviso_arma")
	_aviso(golem, "prueba_aviso_golem")
	_aviso(limo, "prueba_aviso_limo")
	_aviso(elemental, "elemental_aviso")
	goblin.arquero = true
	_aviso(goblin, "aviso_arco")
	goblin.arquero = false
	Sensacion3D.ACTIVA = false
	_aviso(goblin, "aviso_arma")
	Sensacion3D.ACTIVA = true
	AvisoAtaque3D.PROBAR_AVISOS_NATURALES = false
	_aviso(goblin, "aviso_arma")
	_aviso(golem, "aviso_ataque")
	_aviso(limo, "aviso_ataque")
	_aviso(elemental, "elemental_aviso")
	AvisoAtaque3D.PROBAR_AVISOS_NATURALES = true
	for n in [_l, _jug, _m]:
		if is_instance_valid(n):
			n.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

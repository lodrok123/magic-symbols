extends "res://herramientas/prueba_elemental_jefe.gd"
## 6/12: los dos sonidos del aviso «tinta» elegidos en la revisión SFX (P11 A, P12 B) cargan y suenan una sola vez cada uno:
## «solo rodar» al marcar el aviso y «ventana» al cerrarse el trazo. Sin ventana.

func _initialize() -> void:
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	await process_frame
	_montar()
	Sfx.REGISTRAR = true
	for k in [AvisoAtaque3D.SONIDO_IMPARABLE, AvisoAtaque3D.SONIDO_AHORA]:
		var f: String = Sfx.CARPETA + String(Sfx.archivos_de(Sfx.CATALOGO[k])[0])
		var flujo: AudioStream = load(f) as AudioStream
		_ok("carga " + f, flujo != null and flujo.get_length() > 0.05 and flujo.get_length() < 0.5)
	var pj: Pj3D = _m._personaje(["goblin_warrior_chibi"], _pos(Vector2i(3, Y)))
	var goblin: Combate3D = Combate3D.equipar(pj, _m, _jug, _l)
	goblin.set_physics_process(false)
	Sfx.vaciar_registro()
	var a: AvisoAtaque3D = AvisoAtaque3D.circulo(_m, goblin.global_position + Vector3(3, 0, 0), 1.0, 1.0, goblin)
	a.marcar_imparable()
	a.marcar_imparable()
	_ok("solo rodar suena una vez al marcar", Sfx.veces(AvisoAtaque3D.SONIDO_IMPARABLE) == 1)
	_ok("la ventana aún no ha sonado", Sfx.veces(AvisoAtaque3D.SONIDO_AHORA) == 0)
	for i in 40:
		await process_frame
		await create_timer(0.03).timeout
	_ok("la ventana suena una vez", Sfx.veces(AvisoAtaque3D.SONIDO_AHORA) == 1, "veces %d" % Sfx.veces(AvisoAtaque3D.SONIDO_AHORA))
	if is_instance_valid(a):
		a.queue_free()
	for n in [_l, _jug, _m]:
		if is_instance_valid(n):
			n.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

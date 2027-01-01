extends SceneTree
## --headless --fixed-fps 60 --script res://herramientas/prueba_canouro_reaparecer.gd
## 01/01/2027: acaba con «FALLOS: n» y una línea FALLO por lo que falle. Antes solo salía con un código y el corredor la daba por SIN RESULTADO aunque pasara.

func _initialize():
	probar.call_deferred()

func probar():
	if change_scene_to_file("res://escenas/CanouroCircularVFX.tscn") != OK:
		_mal("No carga res://escenas/CanouroCircularVFX.tscn", 1)
		return
	for intento in 4:
		await scene_changed
		var lab = current_scene.get_node("CanouroCircularVFX")
		if intento in [0,3]: lab.g.guarida.omitir=true
		for i in 900:
			if lab.started: break
			await process_frame
		if paused or not lab.started or lab.mid.muerto or lab.mid.bloqueado or lab.g._fin or lab.ended or lab.g.fase!=1 or lab.boss.health!=lab.g.VIDA or lab.ver!="D":
			_mal("No se puede jugar tras el intento "+str(intento), 2)
			return
		print("INTENTO ",intento," vida ",lab.mid.vida," jefe ",lab.boss.health)
		if intento==3: break
		if intento==2:
			lab.key(KEY_F9)
			continue
		if intento==1:
			lab.g._exponer(2)
			lab.boss.receive_damage(9999)
			for i in 150: await physics_frame
			if lab.g.fase!=2:
				_mal("No se alcanzó Acecho", 3)
				return
		lab.mid.recibir_dano(9999,lab.boss.position)
		if not lab.mid.muerto:
			_mal("No se produjo la derrota", 4)
			return
		print("DERROTA FASE ",lab.g.fase)
	print("OK    reaparición tras la derrota en las dos fases y reinicio con F9")
	print("REAPARICION Y F9 OK")
	print("FALLOS: 0")
	quit()

## Un fallo: lo dice como lo lee el corredor y sale con su código de siempre.
func _mal(texto: String, codigo: int) -> void:
	push_error(texto)
	print("FALLO " + texto)
	print("FALLOS: 1")
	quit(codigo)

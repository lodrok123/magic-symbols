extends SceneTree
## --headless --fixed-fps 60 --script res://herramientas/prueba_canouro_reaparecer.gd

func _initialize():
	probar.call_deferred()

func probar():
	if change_scene_to_file("res://escenas/CanouroCircularVFX.tscn") != OK:
		quit(1)
		return
	for intento in 4:
		await scene_changed
		var lab = current_scene.get_node("CanouroCircularVFX")
		if intento in [0,3]: lab.g.guarida.omitir=true
		for i in 900:
			if lab.started: break
			await process_frame
		if paused or not lab.started or lab.mid.muerto or lab.mid.bloqueado or lab.g._fin or lab.ended or lab.g.fase!=1 or lab.boss.health!=lab.g.VIDA or lab.ver!="D":
			push_error("No se puede jugar tras el intento "+str(intento))
			quit(2)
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
				push_error("No se alcanzó Acecho")
				quit(3)
				return
		lab.mid.recibir_dano(9999,lab.boss.position)
		if not lab.mid.muerto:
			push_error("No se produjo la derrota")
			quit(4)
			return
		print("DERROTA FASE ",lab.g.fase)
	print("REAPARICION Y F9 OK")
	quit()

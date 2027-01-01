extends SceneTree
## Ejecutar con --headless --fixed-fps 60 --script res://herramientas/prueba_canouro_vfx.gd

func _initialize() -> void:
	probar.call_deferred()

func probar() -> void:
	if change_scene_to_file("res://escenas/PruebaCanouroVFX.tscn") != OK:
		quit(1)
		return
	for paso in [["D", KEY_F9], ["D", KEY_F5], ["A", KEY_F6], ["B", KEY_F7], ["C", KEY_F8], ["D", 0]]:
		await scene_changed
		var lab = current_scene.get_node("CanouroABCD")
		for i in 300:
			if lab.loaded:
				break
			await physics_frame
		if not lab.loaded or lab.ver != paso[0] or Engine.get_meta("can_lab") != lab:
			push_error("No se pudo iniciar Canouro " + paso[0])
			quit(1)
			return
		if lab.gl.dominio != (lab.ver in ["C", "D"]) or lab.gl.version_completa != (lab.ver == "D"):
			quit(5)
			return
		if paso[1]:
			lab.key(paso[1])
			continue
		lab.started = true
		lab.key(KEY_F2)
		if lab.forced != "escudo":
			quit(2)
			return
		lab.forced = ""
		for ataque in ["escudo","aliento","manada","salto","cerco","sombra","cargas","vinculos","circulo","aullido"]:
			lab.begin(ataque)
			for i in 180:
				if lab.action != ataque:
					break
				lab.run(1.0 / 30.0, 3.0)
				lab.art_update(1.0 / 30.0)
			if not lab.total.has("inicia_" + ataque):
				push_error("No se ha iniciado " + ataque)
				quit(6)
				return
			lab.stop("prueba")
			print("Probado ", ataque)
	if change_scene_to_file("res://escenas/PruebaPtCanouroJefe.tscn") != OK:
		quit(3)
		return
	await scene_changed
	await physics_frame
	if Engine.has_meta("can_lab") or current_scene.get_node("GlifosJefe").dominio:
		push_error("La prueba base ha heredado el laboratorio")
		quit(4)
		return
	print("CANOURO VFX OK")
	quit()

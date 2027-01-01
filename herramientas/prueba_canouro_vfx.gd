extends SceneTree
## Ejecutar con --headless --fixed-fps 60 --script res://herramientas/prueba_canouro_vfx.gd
## 01/01/2027: acaba con «FALLOS: n» y una línea FALLO por lo que falle. Antes solo salía con un código y el corredor la daba por SIN RESULTADO aunque pasara.

func _initialize() -> void:
	probar.call_deferred()

func probar() -> void:
	if change_scene_to_file("res://escenas/PruebaCanouroVFX.tscn") != OK:
		_mal("No carga res://escenas/PruebaCanouroVFX.tscn", 1)
		return
	for paso in [["D", KEY_F9], ["D", KEY_F5], ["A", KEY_F6], ["B", KEY_F7], ["C", KEY_F8], ["D", 0]]:
		await scene_changed
		var lab = current_scene.get_node("CanouroABCD")
		for i in 300:
			if lab.loaded:
				break
			await physics_frame
		if not lab.loaded or lab.ver != paso[0] or Engine.get_meta("can_lab") != lab:
			_mal("No se pudo iniciar Canouro " + paso[0], 1)
			return
		if lab.gl.dominio != (lab.ver in ["C", "D"]) or lab.gl.version_completa != (lab.ver == "D"):
			_mal("La versión %s no lleva el dominio o la versión completa que le toca" % lab.ver, 5)
			return
		print("OK    versión %s iniciada" % lab.ver)
		if paso[1]:
			lab.key(paso[1])
			continue
		lab.started = true
		lab.key(KEY_F2)
		if lab.forced != "escudo":
			_mal("F2 no fuerza el escudo (forzado: %s)" % str(lab.forced), 2)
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
				_mal("No se ha iniciado " + ataque, 6)
				return
			lab.stop("prueba")
			print("OK    ataque probado: ", ataque)
	if change_scene_to_file("res://escenas/PruebaPtCanouroJefe.tscn") != OK:
		_mal("No carga res://escenas/PruebaPtCanouroJefe.tscn", 3)
		return
	await scene_changed
	await physics_frame
	if Engine.has_meta("can_lab") or current_scene.get_node("GlifosJefe").dominio:
		_mal("La prueba base ha heredado el laboratorio", 4)
		return
	print("OK    la sala base del jefe no hereda el laboratorio")
	print("CANOURO VFX OK")
	print("FALLOS: 0")
	quit()

## Un fallo: lo dice como lo lee el corredor y sale con su código de siempre.
func _mal(texto: String, codigo: int) -> void:
	push_error(texto)
	print("FALLO " + texto)
	print("FALLOS: 1")
	quit(codigo)

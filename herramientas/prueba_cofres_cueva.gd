extends "res://herramientas/escenario_base.gd"
## Integración focalizada con un cofre legendario de un nivel real.
func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaCueva.tscn", true)
	if maqueta == null or jugador == null:
		_ok("carga cueva", false)
		return
	var puzles := maqueta.get_node("Puzles") as Puzle3D
	var tesoro := puzles.nodo("tesoro") as Puzle3D.CofrePuzle
	var receptor := puzles.nodo("ante_cofre") as ReceptorPulso3D
	receptor.activar()
	colocar_jugador(Vector2i(13, 14))
	await avanzar_s(ReceptorPulso3D.T_DESTELLO + 0.2)      # 22/12: la referencia es la luz del receptor YA asentada; a los 0,2 s seguía en el destello de activarse y no podía «volver» a él
	var tam: float = float(maqueta.get("_tam_camara"))
	var estado_libro: String = jugador.pj.libro_estado()
	_ok("arranca ceremonia real", tesoro.abrir())
	var seq: CeremoniaCofre3D = tesoro.secuencia
	var inicio: float = reloj.t
	var espera_desde: float = -1.0
	var plano_fijo := Transform3D.IDENTITY
	var verifico_espera := false
	var hubo_pagina := false
	var hubo_vuelo := false
	var mira_al_cofre := true
	var pagina_legible := false
	var libro_sobre_personaje := false
	var arco_visto: float = 0.0                 # 7/12: lo que sube el MODELO visible de Mid en el empujón (con la jugadora real: su gravedad no debe comérselo)
	var luces_rec: Array = receptor.find_children("*", "Light3D", true, false)       # 7/12: la luz del receptor de al lado se apaga en la penumbra y vuelve después
	var energia_rec0: Array = []
	for l in luces_rec:
		energia_rec0.append((l as Light3D).light_energy)
	var mancha: ShaderMaterial = null                 # 7/12: y su mancha de luz en el suelo (BrilloPulso3D.suelo_azul), que es la que se ve
	var mancha_mi := receptor.find_child("suelo_azul", true, false) as MeshInstance3D
	if mancha_mi != null:
		mancha = mancha_mi.material_override as ShaderMaterial
	var mancha0: float = float(mancha.get_shader_parameter("energia")) if mancha != null else 0.0
	var mancha_temblor: float = -1.0
	var rec_en_temblor: float = -1.0
	var cofre_y_temblor: float = -1.0
	while not seq.hecha and reloj.t - inicio < 16:
		await process_frame
		if seq.fase_anticipacion == "tiembla" and cofre_y_temblor < 0.0:
			var vp: Vector2 = root.get_viewport().get_visible_rect().size
			cofre_y_temblor = seq._cam.unproject_position(tesoro.global_position + Vector3.UP * 0.5).y / vp.y
			rec_en_temblor = 0.0
			for i in luces_rec.size():
				rec_en_temblor = maxf(rec_en_temblor, (luces_rec[i] as Light3D).light_energy / maxf(float(energia_rec0[i]), 0.0001))
			if mancha != null:
				mancha_temblor = float(mancha.get_shader_parameter("energia")) / maxf(mancha0, 0.0001)
		if seq._anticipa and seq.t >= CeremoniaCofre3D.T_ESTALLIDO and seq.t <= CeremoniaCofre3D.T_ESTALLIDO + CeremoniaCofre3D.EMPUJE_T:
			arco_visto = maxf(arco_visto, jugador.pj.global_position.y - seq._acercar_a.y)
		if seq.esperando_input:
			if espera_desde < 0:
				espera_desde = reloj.t
				plano_fijo = seq._cam.global_transform
			elif reloj.t - espera_desde > 0.75:
				_ok("espera con camara inmovil y control bloqueado", seq._cam.global_transform.is_equal_approx(plano_fijo) and jugador.bloqueado and not seq.hecha)
				verifico_espera = true
				var aceptar := InputEventKey.new()
				aceptar.keycode = KEY_E
				aceptar.pressed = true
				Input.parse_input_event(aceptar)
				await process_frame
				aceptar = InputEventKey.new()
				aceptar.keycode = KEY_E
				Input.parse_input_event(aceptar)
				_ok("input real continua", not seq.esperando_input)
		hubo_pagina = hubo_pagina or (seq._libro != null and seq._libro.inscripcion != null)
		hubo_vuelo = hubo_vuelo or seq.fase == "vuelo"
		var hacia_cofre: Vector3 = tesoro.global_position - jugador.pj.global_position
		hacia_cofre.y = 0
		mira_al_cofre = mira_al_cofre and jugador.pj.global_basis.z.normalized().dot(hacia_cofre.normalized()) > 0.99
		if seq._libro != null and seq._libro.apertura > 0.95 and seq._cam != null:
			var normal: Vector3 = seq._libro.pagina.global_basis.y.normalized()
			pagina_legible = pagina_legible or normal.dot(seq._cam.global_basis.z.normalized()) > 0.4
			libro_sobre_personaje = libro_sobre_personaje or (seq._libro.global_position - jugador.global_position - Vector3.UP).dot(seq._cam.global_basis.y) > 0.2
	_ok("personaje mira al cofre durante toda la ceremonia", mira_al_cofre)
	if seq._anticipa and seq.empuje_dist > 0.05:
		_ok("el empujón se ve con su arco entero (%.2f m de %.2f; 7/12)" % [arco_visto, CeremoniaCofre3D.EMPUJE_ALTURA], arco_visto >= CeremoniaCofre3D.EMPUJE_ALTURA * 0.9)
	if seq._anticipa:
		_ok("en el temblor el cofre está cerca del centro vertical del cuadro (%.2f de la altura; 7/12)" % cofre_y_temblor, cofre_y_temblor > 0.35 and cofre_y_temblor < 0.65)
		var vuelve: bool = true
		for i in luces_rec.size():
			vuelve = vuelve and is_equal_approx((luces_rec[i] as Light3D).light_energy, float(energia_rec0[i]))
		_ok("la luz del receptor se apaga en el temblor (%.2f de su energía) y vuelve al acabar (7/12)" % rec_en_temblor, not luces_rec.is_empty() and rec_en_temblor <= CeremoniaCofre3D.LUCES_PENUMBRA + 0.01 and vuelve)
		_ok("y su mancha de luz en el suelo también (%.2f) y vuelve (7/12)" % mancha_temblor, mancha != null and mancha_temblor <= CeremoniaCofre3D.LUCES_PENUMBRA + 0.01 and is_equal_approx(float(mancha.get_shader_parameter("energia")), mancha0))
	_ok("presentacion espera confirmacion explicita", verifico_espera)
	_ok("libro tridimensional y vuelo presentes", hubo_pagina and hubo_vuelo)
	_ok("pagina orientada hacia la camara del nivel", pagina_legible)
	_ok("libro encuadrado sobre la posicion final del personaje", libro_sobre_personaje)
	_ok("termina tras confirmar", seq.hecha and reloj.t - inicio < 16)
	_ok("cofre y runa concordantes", tesoro.es_abierto and Repertoire.sigil_active(tesoro.glifo) and Flags.i().tiene(tesoro.flag_abierto))
	_ok("restaura libro de equipo", jugador.pj.libro_valido() and jugador.pj.libro_estado() == estado_libro)
	_ok("restaura camara y control", absf(float(maqueta.get("_tam_camara")) - tam) < 0.01 and not jugador.bloqueado and not jugador.animacion_externa)
	_ok("no repite apertura", not tesoro.abrir())

extends SceneTree
## Prueba de recursos reales, restauración e integración de entrega única.
var fallos := 0

func ok(bien: bool, texto: String) -> void:
	print(("OK " if bien else "FALLO ") + texto)
	if not bien:
		fallos += 1

func _initialize() -> void:
	await process_frame
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.size = 7.0
	cam.h_offset = 0.3
	cam.v_offset = -0.2
	cam.position = Vector3(3, 3, 5)
	cam.look_at(Vector3(0, 1, 0))
	cam.current = true
	for calidad: String in ["comun", "epico", "legendario"]:
		var ruta: String = "res://arte/piezas/cofre%s.tscn" % ("" if calidad == "comun" else "_" + calidad)
		var cofre: Node3D = (load(ruta) as PackedScene).instantiate()
		root.add_child(cofre)
		var c := Cofre3D.en(cofre)
		ok(c != null and c.calidad == calidad, "control real " + calidad)
		if Cofre3D.CON_ESTRELLAS:
			ok(c.estrellas.estrellas.size() == int(CofreEstrellas3D.NUMERO[calidad]), "estrellas " + calidad)
		else:
			ok(c.estrellas == null, "sin estrellas (5/12, decisión de Pablo) " + calidad)
		if calidad != "comun":
			var s := SecuenciaCofreLegendario3D.new()
			s.modo_prueba = true
			s.calidad = calidad
			root.add_child(s)
			var entregas := [0]
			s.recompensa_lista.connect(func() -> void: entregas[0] += 1)
			ok(s.iniciar(cofre, c, null, "raido" if calidad == "legendario" else ""), "inicia " + calidad)
			s.set_process(false)
			var inicio_orbita: Transform3D = s._pose_orbita(0.0)
			var fin_orbita: Transform3D = s._pose_orbita(1.0)
			var medio_orbita: Transform3D = s._pose_orbita(0.5)
			ok(inicio_orbita.is_equal_approx(s._cam_inicio), "orbita empieza sin salto " + calidad)
			ok(medio_orbita.origin.distance_to(inicio_orbita.origin.lerp(fin_orbita.origin, 0.5)) > 0.15, "recorrido curvo alrededor del personaje " + calidad)
			var v0: Vector3 = inicio_orbita.origin - s._orbita_centro
			var v1: Vector3 = fin_orbita.origin - s._orbita_centro
			var giro: float = absf(rad_to_deg(wrapf(atan2(v1.x, v1.z) - atan2(v0.x, v0.z), -PI, PI)))
			ok(giro > 30 and giro < 90, "cambia el angulo de vista alrededor del personaje " + calidad)
			for i in 130:                       # RITMO x1,5: la pausa legendaria llega a ~8,3 s
				s._process(0.1)
			ok(s.esperando_input and not s.hecha, "espera input sin cierre automatico " + calidad)
			var tiempo_fijo: float = s.t
			var plano: Transform3D = s._cam.global_transform
			var zoom_fijo: float = s._cam.size
			var camara_juego: Transform3D = cam.global_transform
			cam.position += Vector3(2, 1, 0)
			for i in 30:
				s._process(0.1)
			ok(s._cam.global_transform.is_equal_approx(plano) and is_equal_approx(s._cam.size, zoom_fijo) and is_equal_approx(s.t, tiempo_fijo), "plano inmovil aunque se mueva la camara de juego " + calidad)
			ok(plano.origin.distance_to(camara_juego.origin) > 0.1, "travelling desplaza la camara " + calidad)
			cam.global_transform = camara_juego
			var retenida := InputEventKey.new()
			retenida.keycode = KEY_E
			retenida.pressed = true
			retenida.echo = true
			s._input(retenida)
			ok(s.esperando_input, "tecla mantenida no cierra " + calidad)
			var pulsacion := InputEventKey.new()
			pulsacion.keycode = KEY_ENTER
			pulsacion.pressed = true
			if s._lamina != null:
				# 23/11: con la ficha de la runa a medias escribirse, la 1.ª pulsación la completa de golpe y NO continúa.
				ok(not s._lamina.texto_completo(), "la ficha de la runa se esta escribiendo " + calidad)
				s._input(pulsacion)
				ok(s._lamina.texto_completo() and s.esperando_input, "la 1a pulsacion completa el texto de la ficha sin continuar " + calidad)
			s._input(pulsacion)
			ok(not s.esperando_input, "pulsacion nueva continua " + calidad)
			for i in 16:
				s._process(0.1)
			if calidad == "legendario":
				ok(s._libro != null and s._libro.inscripcion != null, "runa llega a pagina 3D tras confirmar")
			for i in 30:
				s._process(0.1)
			ok(s.escrito and entregas[0] == 1, "entrega una vez " + calidad)
			s.saltar()
			s.saltar()
			ok(entregas[0] == 1 and s.hecha and c.esta_abierto(), "salto idempotente " + calidad)
			ok(is_equal_approx(cam.size, 7.0) and is_equal_approx(cam.h_offset, 0.3) and is_equal_approx(cam.v_offset, -0.2), "restaura camara " + calidad)
			ok(not c.gesto_externo, "libera gesto " + calidad)
			s.free()
		cofre.free()
	# Anticipación B2: orden y tiempos de las fases, cofre de vuelta a su transform, columna apagada al final; interruptor a false = tiempos de antes.
	for b2: bool in [true, false]:
		CeremoniaCofre3D.ANTICIPACION_B2 = b2
		var pz := (load("res://arte/piezas/cofre_legendario.tscn") as PackedScene).instantiate() as Node3D
		root.add_child(pz)
		pz.position = Vector3(5, 0, 5)
		var cz := Cofre3D.en(pz)
		var an := CeremoniaCofre3D.new()
		an.modo_prueba = true
		root.add_child(an)
		ok(an.iniciar(pz, cz, null, "raido"), "B2=%s inicia" % b2)
		an.set_process(false)
		var t0: Transform3D = pz.transform
		ok(an._anticipa == b2, "B2=%s anticipa=%s" % [b2, b2])
		var maximo_lateral: float = 0.0
		var cambio_en_temblor: bool = false
		var quieto_ok: bool = true
		var estado_a_1_0: StringName = &""
		var fases: Array = []
		var luz_02: float = 0.0
		var luz_04: float = 0.0
		var estado_a_0_85: StringName = &""
		var estado_a_1_25: StringName = &""
		var luz_10: float = 0.0
		var t_runa: float = CeremoniaCofre3D.T_ESTALLIDO + CeremoniaCofre3D.T_RUNA_TRAS_TAPA + 0.25
		var t_ap0: float = CeremoniaCofre3D.T_TEMBLOR_FIN
		var t_ap1: float = CeremoniaCofre3D.T_TEMBLOR_FIN + CeremoniaCofre3D.T_APERTURA_LENTA
		var angulos_ap: Array = []
		var luces_ap: Array = []
		var estallo_antes: bool = false
		var quieto_apertura: bool = true
		while an.t < (t_runa if b2 else 2.3):
			an._process(0.01)
			if b2 and (fases.is_empty() or fases[-1] != an.fase_anticipacion):
				fases.append(an.fase_anticipacion)
			if an.t > CeremoniaCofre3D.T_HUNDE * 0.6 and an.t < CeremoniaCofre3D.T_HUNDE * 0.7:
				luz_02 = an.luz_baja
			if an.t > CeremoniaCofre3D.T_HUNDE + 0.02 and an.t < CeremoniaCofre3D.T_HUNDE + 0.04:
				luz_04 = an.luz_baja
			if an.t > 0.84 and an.t < 0.86:
				estado_a_0_85 = cz.estado_nombre()
			if an.t > CeremoniaCofre3D.T_TEMBLOR_FIN - 0.05 and an.t < CeremoniaCofre3D.T_TEMBLOR_FIN - 0.03:
				estado_a_1_0 = cz.estado_nombre()
				luz_10 = an.luz_baja
			if an.t > CeremoniaCofre3D.T_ESTALLIDO + 0.04 and an.t < CeremoniaCofre3D.T_ESTALLIDO + 0.06:
				estado_a_1_25 = cz.estado_nombre()
			if b2 and an.t > CeremoniaCofre3D.T_HUNDE + 0.01 and an.t < CeremoniaCofre3D.T_QUIETO_FIN - 0.01:
				quieto_ok = quieto_ok and pz.transform.is_equal_approx(t0)
			if b2 and an.t > CeremoniaCofre3D.T_QUIETO_FIN + 0.01 and an.t < CeremoniaCofre3D.T_TEMBLOR_FIN - 0.01:
				var d: float = (pz.position - t0.origin).length()
				maximo_lateral = maxf(maximo_lateral, d)
				cambio_en_temblor = cambio_en_temblor or not pz.transform.is_equal_approx(t0)
			if b2 and an.t > t_ap0 + 0.01 and an.t < t_ap1 - CeremoniaCofre3D.APERTURA_TEMBLOR_T - 0.01:
				quieto_apertura = quieto_apertura and pz.transform.is_equal_approx(t0)           # apertura lenta: cofre quieto de golpe, solo se mueve la tapa
			if b2 and an.t > t_ap0 + 0.01 and an.t < CeremoniaCofre3D.T_ESTALLIDO - 0.005:
				angulos_ap.append(rad_to_deg((an._tapa_nodo.quaternion * an._tapa_q0.inverse()).get_angle()))
				luces_ap.append(an._resplandor.light_energy)
				estallo_antes = estallo_antes or cz.estado_nombre() != &"cerrado" or an._eventos.has("tapa") or an.fase_anticipacion == "estallido"
		if b2:
			ok(fases == ["hunde", "quieto", "tiembla", "abre_lenta", "corte", "estallido"], "B2 orden de fases " + str(fases))
			var creciente_ap: bool = angulos_ap.size() > 10
			for i in range(1, angulos_ap.size()):
				creciente_ap = creciente_ap and angulos_ap[i] >= angulos_ap[i - 1] - 0.001
			var luz_crece: bool = luces_ap.size() > 10 and luces_ap[-1] > luces_ap[0] + 1.0
			ok(creciente_ap and angulos_ap[0] >= CeremoniaCofre3D.RENDIJA_GRADOS - 0.5 and angulos_ap[0] < CeremoniaCofre3D.RENDIJA_GRADOS + 1.5 and absf(angulos_ap[-1] - CeremoniaCofre3D.APERTURA_GRADOS) < 0.5, "B2 apertura lenta: la tapa sube de %.1f a %.1f grados sin saltos hacia atras" % [angulos_ap[0], angulos_ap[-1]])
			ok(luz_crece and luces_ap[-1] <= CeremoniaCofre3D.APERTURA_LUZ + 0.01, "B2 apertura lenta: la luz de la rendija crece (%.2f -> %.2f)" % [luces_ap[0], luces_ap[-1]])
			ok(not estallo_antes and quieto_apertura, "B2 apertura lenta: sin estallido antes de tiempo y el cofre quieto (solo la tapa y el temblorcillo final)")
			ok(luz_02 < 1.0 and luz_02 > CeremoniaCofre3D.LUZ_ANTICIPACION, "B2 la sala se oscurece mientras se hunde (%.2f)" % luz_02)
			ok(absf(luz_04 - CeremoniaCofre3D.LUZ_ANTICIPACION) < 0.01, "B2 oscura del todo en la quietud (%.2f)" % luz_04)
			ok(quieto_ok, "B2 cofre inmovil en la quietud y en el corte, exacto en su transform")
			ok(cambio_en_temblor and maximo_lateral <= CeremoniaCofre3D.TEMBLOR_LATERAL + CeremoniaCofre3D.TEMBLOR_SALTO + 0.0005 and maximo_lateral > CeremoniaCofre3D.TEMBLOR_LATERAL * 0.5, "B2 tiembla en el sitio dentro de ±4 cm + salto 2 cm (max %.4f)" % maximo_lateral)
			ok(estado_a_1_0 == &"cerrado" and estado_a_1_25 == &"abriendo", "B2 la tapa sigue cerrada hasta el estallido y gira entonces (%s, %s)" % [estado_a_1_0, estado_a_1_25])
			ok(an.fase == "runa" and an._runa.visible, "B2 la runa sale T_RUNA_TRAS_TAPA tras el estallido")
		else:
			ok(estado_a_0_85 != &"cerrado" and not an._anticipa and an.fase_anticipacion == "", "B2=false la tapa se abre a 0,8 s como antes (%s)" % estado_a_0_85)
			ok(absf(luz_10 - lerpf(1.0, CeremoniaCofre3D.LUZ_ZONA_FRACCION, smoothstep(0.0, 0.55, 1.0))) < 0.001 and pz.transform.is_equal_approx(t0), "B2=false luz y cofre como antes")
		an.saltar()
		ok(an.hecha and pz.transform.is_equal_approx(t0) and cz.esta_abierto(), "B2=%s cofre en su transform y abierto al acabar" % b2)
		an.free()
		pz.free()
	CeremoniaCofre3D.ANTICIPACION_B2 = true
	# B2 empujón: Mid sale despedida hacia atrás (cofre → Mid), 1,6 m, sobre suelo, mirando al cofre; obstáculos y vacío la acortan; saltar a mitad de vuelo la deja en suelo válido.
	var casos: Array = [["libre", 10.0, -1.0], ["muro", 10.0, 1.2], ["borde", 0.95 + 0.5, -1.0], ["salto", 10.0, -1.0]]
	for caso: Array in casos:
		var r: Dictionary = await _caso_empuje(caso[0], caso[1], caso[2])
		var nombre: String = caso[0]
		ok(r["inicia"], "empuje %s inicia" % nombre)
		ok(r["cofre_igual"], "empuje %s el cofre vuelve exactamente a su transform" % nombre)
		ok(r["mid_quieta"], "empuje %s: Mid quieta durante la apertura lenta" % nombre)
		ok(absf(r["y"]) < 0.01, "empuje %s Mid acaba en el suelo (y=%.3f)" % [nombre, r["y"]])
		match nombre:
			"libre":
				ok(absf(r["recorrido"] - CeremoniaCofre3D.EMPUJE_DIST) < 0.02 and r["en_aire"] > CeremoniaCofre3D.EMPUJE_ALTURA - 0.02, "empuje libre: %.2f m con arco de %.2f m (pedido %.2f; 7/12: antes bastaba > 0,1)" % [r["recorrido"], r["en_aire"], CeremoniaCofre3D.EMPUJE_ALTURA])
				ok(r["detras"] > 0.99 and r["mira"] > 0.99, "empuje libre: detrás del cofre (%.3f) y mirándolo (%.3f)" % [r["detras"], r["mira"]])
			"muro":
				ok(r["recorrido"] < CeremoniaCofre3D.EMPUJE_DIST - 0.4 and r["recorrido"] > 0.3 and r["atraviesa_muro"] == false, "empuje con muro detrás se acorta sin atravesarlo (%.2f m)" % r["recorrido"])
			"borde":
				ok(r["recorrido"] < 0.6 and r["recorrido"] >= 0.3, "empuje con el suelo acabándose se acorta (%.2f m)" % r["recorrido"])
			"salto":
				ok(r["en_vuelo_valido"] and absf(r["recorrido"] - CeremoniaCofre3D.EMPUJE_DIST) < 0.02, "saltar a mitad de vuelo la deja en el destino válido (%.2f m)" % r["recorrido"])
	# FASE 2: una sola pausa AL FINAL, la runa se escribe trazo a trazo, entrega única; con PAUSA_AL_FINAL=false el orden de antes.
	for pausa: bool in [true, false]:
		var r2: Dictionary = await _caso_fase2(pausa, -1.0, false)
		var tag: String = "PAUSA=%s" % pausa
		ok(r2["pausas"] == 1 and r2["entregas"] == 1 and r2["hecha"], "%s una sola pausa (%d) y entrega única (%d)" % [tag, r2["pausas"], r2["entregas"]])
		ok(r2["cam_ok"] and r2["gesto_libre"], "%s cámara y control restaurados" % tag)
		if pausa:
			ok(absf(r2["t_pausa"] - (CeremoniaCofre3D.T_ESTALLIDO + CeremoniaCofre3D.T_RUNA_TRAS_TAPA + CeremoniaCofre3D.T_TRAVELLING * CeremoniaCofre3D.RITMO + CeremoniaCofre3D.T_LIBRO_ABRE + CeremoniaCofre3D.T_VUELO_RUNA + CeremoniaCofre3D.T_ESCRITURA + CeremoniaCofre3D.T_DESTELLO)) < 0.03, "%s la pausa llega al final: t=%.2f" % [tag, r2["t_pausa"]])
			ok(r2["escritura_creciente"] and r2["escritura_media"] > 0.4 and r2["escritura_media"] < 0.6 and r2["escritura_fin"] >= 0.999, "%s la escritura avanza 0→1 (a mitad %.2f)" % [tag, r2["escritura_media"]])
			ok(r2["trazos_a_medias"] and r2["tinta_acabada"], "%s hay tinta a medias a mitad y la tinta se funde con el glifo al acabar" % tag)
			ok(r2["t_entrega"] <= r2["t_pausa"] + 0.001 and r2["t_entrega"] > r2["t_pausa"] - CeremoniaCofre3D.T_DESTELLO - 0.05, "%s el glifo se entrega al terminar de escribirse (t=%.2f)" % [tag, r2["t_entrega"]])
			ok(absf(r2["regreso"] - CeremoniaCofre3D.T_REGRESO) < 0.03, "%s regreso tras continuar %.2f s" % [tag, r2["regreso"]])
		else:
			ok(absf(r2["t_pausa"] - (CeremoniaCofre3D.T_ESTALLIDO + CeremoniaCofre3D.T_RUNA_TRAS_TAPA + CeremoniaCofre3D.T_TRAVELLING * CeremoniaCofre3D.RITMO)) < 0.03 and r2["escritura_fin"] == 0.0, "%s pausa tras el travelling como antes (t=%.2f)" % [tag, r2["t_pausa"]])
	for pausa: bool in [true, false]:
		for cuando: float in [0.5, 2.0, 2.4, 2.9, 3.3, 5.5, 7.0, 8.5]:       # incluye la apertura lenta (T_TEMBLOR_FIN a +0,9 s): saltar y cancelar funcionan en ese tramo
			for cancel: bool in [false, true]:
				var rs: Dictionary = await _caso_fase2(pausa, cuando, cancel)
				ok(rs["hecha"] and rs["entregas"] == 1 and rs["cam_ok"] and rs["gesto_libre"] and rs["cofre_abierto"], "PAUSA=%s %s en t=%.2f: hecha, glifo entregado 1 vez, todo restaurado" % [pausa, "cancelar" if cancel else "saltar", cuando])
	CeremoniaCofre3D.PAUSA_AL_FINAL = true
	# Columna: la de reposo se hunde y NO vuelve; el estallido se apaga solo.
	Estado.nuevo()
	Flags.nuevo()
	var mundo_b2 := Node3D.new()
	root.add_child(mundo_b2)
	var tes := Puzle3D.CofrePuzle.new()
	mundo_b2.add_child(tes)
	tes.modelo = (load("res://arte/piezas/cofre_legendario.tscn") as PackedScene).instantiate()
	tes.add_child(tes.modelo)
	tes.ctrl = Cofre3D.en(tes.modelo)
	tes.calidad = "legendario"
	tes.glifo = "raido"
	tes.es_cerrado = true
	tes.flag_abierto = "prueba.cofre.b2"
	tes.columna = VfxCalidad3D.columna_luz(tes, Color(1, 0.8, 0.3))
	var col_reposo: Node3D = tes.columna
	ok(tes.abrir(), "B2 abre el cofre del puzle")
	tes.secuencia.set_process(false)
	var s2: CeremoniaCofre3D = tes.secuencia
	s2.saltable = true
	while s2.t < CeremoniaCofre3D.T_HUNDE + 0.1:
		s2._process(0.02)
	ok(is_instance_valid(col_reposo) and col_reposo.scale.y < 0.01, "B2 la columna de reposo se ha hundido a los 0,4 s")
	while s2.t < CeremoniaCofre3D.T_TEMBLOR_FIN - 0.2:
		s2._process(0.02)
	ok(tes.columna == null, "B2 la columna de reposo no vuelve")
	s2.saltar()
	for i in 12:
		await create_timer(0.15).timeout
	ok(tes.find_children("ColumnaLuz", "", true, false).is_empty(), "B2 el cofre abierto queda sin columna ni estallido al acabar")
	mundo_b2.free()
	# 7.º encargo: el legendario en reposo no echa columna: lleva un brillo dorado en el contorno de la tapa (misma condición que la columna); con el interruptor a false, la columna de siempre.
	for brillo_on: bool in [true, false]:
		BrilloTapa3D.BRILLO_TAPA_LEGENDARIO = brillo_on
		Estado.nuevo()
		Flags.nuevo()
		var mundo_br := Node3D.new()
		root.add_child(mundo_br)
		var tb := Puzle3D.CofrePuzle.new()
		mundo_br.add_child(tb)
		tb.modelo = (load("res://arte/piezas/cofre_legendario.tscn") as PackedScene).instantiate()
		tb.add_child(tb.modelo)
		tb.ctrl = Cofre3D.en(tb.modelo)
		tb.calidad = "legendario"
		tb.glifo = "raido"
		tb.flag_abierto = "prueba.cofre.brillo.%s" % brillo_on
		tb.es_cerrado = false
		tb._columna_actualizar()
		var tg: String = "BRILLO=%s" % brillo_on
		ok(tb.columna == null, "%s: sin condición (no cerrado) no hay nada encendido" % tg)
		tb.es_cerrado = true
		tb._columna_actualizar()
		if brillo_on:
			var br0: BrilloTapa3D = tb.columna as BrilloTapa3D
			ok(br0 != null and tb.find_children("ColumnaLuz", "", true, false).is_empty(), "%s: en reposo no hay columna y sí brillo de tapa" % tg)
			ok(br0 != null and VfxCalidad3D.encendida(tb.columna) and br0.visible and br0.is_ancestor_of(br0.get_node("haz")) and br0.get_parent() == tb.ctrl._tapa, "%s: la tira cuelga de la tapa y está encendida" % tg)
			br0.fijo = 0.0
			br0._actualizar()
			var i_min: float = br0.intensidad()
			br0.fijo = 1.0
			br0._actualizar()
			var i_max: float = br0.intensidad()
			ok(absf(i_min / i_max - BrilloTapa3D.RESPIRA_MIN) < 0.001 and (br0.get_node("luz") as OmniLight3D).light_energy <= BrilloTapa3D.ENERGIA_LUZ + 0.001 and BrilloTapa3D.ENERGIA_LUZ <= 0.3, "%s: respira entre %.2f y %.2f y la luz es tenue (%.2f)" % [tg, i_min, i_max, (br0.get_node("luz") as OmniLight3D).light_energy])
			br0.fijo = -1.0
		else:
			ok(tb.columna != null and tb.columna.name == "ColumnaLuz" and not tb.columna is BrilloTapa3D, "%s: vuelve la columna de siempre" % tg)
		tb.es_cerrado = false
		tb._columna_actualizar()
		ok(tb.columna == null, "%s: al dejar de estar cerrado se apaga" % tg)
		tb.es_cerrado = true
		tb._columna_actualizar()
		# ceremonia real del puzle con la anticipación
		ok(tb.abrir(), "%s: abre el cofre del puzle" % tg)
		tb.secuencia.set_process(false)
		var sb: CeremoniaCofre3D = tb.secuencia
		sb.saltable = true
		var nivel_hunde: float = 0.0
		var nivel_quieto: float = -1.0
		var niveles_temblor: Array = []
		var brillo_vivo_tras: bool = true
		while sb.t < CeremoniaCofre3D.T_ESTALLIDO + 0.3:
			sb._process(0.01)
			if sb._brillo != null and is_instance_valid(sb._brillo):
				if sb.t > 0.08 and sb.t < 0.12:
					nivel_hunde = maxf(nivel_hunde, sb._brillo.nivel)
				if sb.t > CeremoniaCofre3D.T_HUNDE + 0.01 and sb.t < CeremoniaCofre3D.T_QUIETO_FIN - 0.01:
					nivel_quieto = sb._brillo.nivel
				if sb.t > CeremoniaCofre3D.T_QUIETO_FIN + 0.05 and sb.t < CeremoniaCofre3D.T_TEMBLOR_FIN - 0.05:
					niveles_temblor.append(sb._brillo.nivel)
		var mx: float = 0.0
		var mn: float = 99.0
		for nv: float in niveles_temblor:
			mx = maxf(mx, nv)
			mn = minf(mn, nv)
		if brillo_on:
			ok(nivel_hunde > 1.0 and nivel_quieto == 0.0, "%s: el brillo se intensifica al hundirse (%.2f) y se apaga en la quietud" % [tg, nivel_hunde])
			ok(mn >= BrilloTapa3D.RESPIRA_MIN * 0.0 and absf(mn - CeremoniaCofre3D.BRILLO_TEMBLOR) < 0.2 and mx > CeremoniaCofre3D.BRILLO_TEMBLOR + 1.5, "%s: en el temblor, resplandor bajo (%.2f) y destello por sacudida (%.2f)" % [tg, mn, mx])
			ok(sb._brillo == null, "%s: tras abrirse la ceremonia suelta su brillo" % tg)
		sb.saltar()
		for i in 12:
			await create_timer(0.15).timeout
		ok(tb.find_children("BrilloTapa", "", true, false).is_empty() and tb.find_children("ColumnaLuz", "", true, false).is_empty() and tb.columna == null, "%s: no queda nada encendido al final" % tg)
		mundo_br.free()
	BrilloTapa3D.BRILLO_TAPA_LEGENDARIO = true	# Interrupción antes de que la tapa termine: conserva el cierre de progreso.
	var pieza := (load("res://arte/piezas/cofre_legendario.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(pieza)
	var seq := SecuenciaCofreLegendario3D.new()
	seq.modo_prueba = true
	root.add_child(seq)
	var veces := [0]
	seq.recompensa_lista.connect(func() -> void: veces[0] += 1)
	seq.iniciar(pieza, Cofre3D.en(pieza), null, "raido")
	seq.cancelar()
	seq.cancelar()
	ok(veces[0] == 1 and seq.hecha, "cancelacion no duplica recompensa")
	seq.free()
	pieza.free()
	for nivel in [1, 2, 3]:
		var libro := LibroCeremonia3D.new()
		root.add_child(libro)
		libro.preparar(nivel)
		libro.poner_apertura(1.0)
		ok(libro.pagina != null and is_equal_approx(libro.apertura, 1.0), "libro articulado nivel %d" % nivel)
		libro.free()
		# 9/12: el de la ceremonia es el grimorio del cinto partido (GrimorioArticulado3D): sus dos mitades con la página y la runa en la derecha.
		var grim := GrimorioArticulado3D.new()
		root.add_child(grim)
		grim.preparar(nivel)
		grim.poner_apertura(1.0)
		var mallas: int = grim.find_children("*", "MeshInstance3D", true, false).size()
		ok(grim.pagina != null and grim.pagina.get_parent() == grim.derecha and mallas == 4 and grim.nivel_libro == nivel, "grimorio articulado nivel %d (%d mallas)" % [nivel, mallas])
		grim.free()
	# Libro del personaje: entrada desde cinto y desde mano, sin perder su estado.
	var pj := Pj3D.new()
	root.add_child(pj)
	pj.cargar("jugadora_base")
	pj.set_alto(1.0)
	pj.position = Vector3(0, 0, 1.0)
	var cofre_repetido := (load("res://arte/piezas/cofre_legendario.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(cofre_repetido)
	var control_repetido := Cofre3D.en(cofre_repetido)
	for repeticion in 2:
		control_repetido.cerrar()
		pj.mirar(Vector3.RIGHT, 1.0)
		var ceremonia := SecuenciaCofreLegendario3D.new()
		ceremonia.modo_prueba = true
		ceremonia.pj_explicito = pj
		root.add_child(ceremonia)
		ceremonia.iniciar(cofre_repetido, control_repetido, null, "raido")
		ceremonia.set_process(false)
		var hacia_cofre: Vector3 = (cofre_repetido.global_position - pj.global_position).normalized()
		ok(pj.global_basis.z.normalized().dot(hacia_cofre) > 0.999, "mira al cofre al iniciar apertura %d" % repeticion)
		for i in 130:
			ceremonia._process(0.1)
		ok(ceremonia.esperando_input and pj.global_basis.z.normalized().dot(hacia_cofre) > 0.999, "mantiene orientacion al cofre durante orbita y presentacion %d" % repeticion)
		ceremonia.cancelar()
		ceremonia.free()
	cofre_repetido.free()
	for en_mano: bool in [false, true]:
		pj.libro_en_manos(en_mano, 0.0)
		pj.libro_asentar()
		var previo: String = pj.libro_estado()
		ok(pj.iniciar_ceremonia_libro(), "cesion del libro " + previo)
		ok(not pj.iniciar_ceremonia_libro(), "rechaza segunda cesion")
		if pj._libro != null:
			ok(not pj._libro.visible, "libro de mano oculto durante ceremonia")
		pj.terminar_ceremonia_libro()
		ok(pj.libro_estado() == previo and pj.libro_valido(), "restaura estado del libro " + previo)
		if pj._libro != null:
			ok(pj._libro.visible, "restaura visibilidad de mano")
	pj.libro_en_manos(false, 0)
	pj.libro_asentar()
	pj.free()
	# Integración con CofrePuzle: el evento visual no concede botín dos veces.
	Estado.nuevo()
	Flags.nuevo()
	var mundo := Node3D.new()
	root.add_child(mundo)
	var tesoro := Puzle3D.CofrePuzle.new()
	mundo.add_child(tesoro)
	tesoro.modelo = (load("res://arte/piezas/cofre_epico.tscn") as PackedScene).instantiate()
	tesoro.add_child(tesoro.modelo)
	tesoro.ctrl = Cofre3D.en(tesoro.modelo)
	tesoro.calidad = "epico"
	tesoro.es_cerrado = true
	tesoro.flag_abierto = "prueba.cofre.integrado"
	tesoro.da = [{"que": "oro", "n": 3}]
	ok(tesoro.abrir() and not tesoro.abrir(), "interaccion real rechaza doble apertura")
	tesoro.secuencia.saltable = true
	tesoro.secuencia.saltar()
	ok(Estado.i().oro == 3 and Flags.i().tiene(tesoro.flag_abierto) and tesoro.es_abierto, "botin y flag reales concordantes al saltar")
	ok(not tesoro.abrir() and Estado.i().oro == 3, "cofre consumido no repite botin")
	mundo.free()
	await process_frame
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)

## Escenario del empujón: suelo de `largo` m desde el cofre, muro opcional a `muro` m detrás de Mid (<0 = sin muro). Devuelve medidas.
func _caso_empuje(nombre: String, largo: float, muro: float) -> Dictionary:
	var r: Dictionary = {}
	CeremoniaCofre3D.ANTICIPACION_B2 = true
	var base := Vector3(5, 0, 5)
	var pz := (load("res://arte/piezas/cofre_legendario.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(pz)
	pz.position = base
	var d: Vector3 = root.get_viewport().get_camera_3d().global_basis.z
	d.y = 0.0
	d = d.normalized()
	var giro := Basis(Vector3.UP, atan2(d.x, d.z))
	var suelo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(6.0, 0.2, minf(largo, 8.0))
	cs.shape = caja
	suelo.add_child(cs)
	root.add_child(suelo)
	suelo.global_transform = Transform3D(giro, base + d * (minf(largo, 8.0) * 0.5) + Vector3(0, -0.1, 0))
	var inicio: Vector3 = base + d * CeremoniaCofre3D.FRENTE_DIST
	var pared: StaticBody3D = null
	if muro >= 0.0:
		pared = StaticBody3D.new()
		var cp := CollisionShape3D.new()
		var cj := BoxShape3D.new()
		cj.size = Vector3(6.0, 3.0, 0.2)
		cp.shape = cj
		pared.add_child(cp)
		root.add_child(pared)
		pared.global_transform = Transform3D(giro, inicio + d * (muro + 0.1) + Vector3(0, 1.4, 0))
	var scr := GDScript.new()
	scr.source_code = "extends Node3D\nvar ultimo := Vector3.ZERO\nvar animacion_externa := false\nvar bloqueado := false\nfunc mirar_hacia(v: Vector3) -> void:\n\tultimo = v\n"
	scr.reload()
	var mid := Node3D.new()
	mid.set_script(scr)
	root.add_child(mid)
	mid.global_position = base + d * 1.2
	await physics_frame
	await physics_frame
	var an := CeremoniaCofre3D.new()
	an.modo_prueba = true
	an.jugador_explicito = mid
	root.add_child(an)
	var t0: Transform3D = pz.transform
	r["inicia"] = an.iniciar(pz, Cofre3D.en(pz), null, "raido")
	an.set_process(false)
	var maxy: float = 0.0
	var objetivo_t: float = CeremoniaCofre3D.T_ESTALLIDO + (0.1 if nombre == "salto" else CeremoniaCofre3D.EMPUJE_T + 0.35)
	var mid_ap0 := Vector3.ZERO
	var mid_quieta: bool = true
	var valido_vuelo: bool = true
	while an.t < objetivo_t:
		an._process(0.01)
		if an.t >= CeremoniaCofre3D.T_TEMBLOR_FIN and an.t < CeremoniaCofre3D.T_ESTALLIDO:
			if mid_ap0 == Vector3.ZERO:
				mid_ap0 = mid.global_position
			mid_quieta = mid_quieta and mid.global_position.is_equal_approx(mid_ap0)       # Mid no se mueve durante la apertura lenta
		if an.t > CeremoniaCofre3D.T_ESTALLIDO:
			maxy = maxf(maxy, mid.global_position.y)
	if nombre == "salto":
		an.saltar()
		valido_vuelo = absf(mid.global_position.y) < 0.01 and mid.global_position.distance_to(an._mid_final) < 0.001
		r["en_vuelo_valido"] = valido_vuelo
	var fin: Vector3 = mid.global_position
	var rel: Vector3 = fin - inicio
	rel.y = 0.0
	r["y"] = fin.y
	r["mid_quieta"] = mid_quieta
	r["recorrido"] = rel.length()
	r["en_aire"] = maxy
	r["detras"] = rel.normalized().dot(d) if rel.length() > 0.01 else 1.0
	var hacia: Vector3 = (base - fin)
	hacia.y = 0.0
	r["mira"] = mid.ultimo.normalized().dot(hacia.normalized())
	r["atraviesa_muro"] = pared != null and rel.length() > muro
	an.saltar()
	r["cofre_igual"] = pz.transform.is_equal_approx(t0)
	an.free()
	mid.free()
	suelo.free()
	if pared != null:
		pared.free()
	pz.free()
	return r

## Fase 2: `saltar_en < 0` = ceremonia entera (continúa a los 0,6 s de pausa) y se miden fases; si no, se salta/cancela en ese instante.
func _caso_fase2(pausa: bool, saltar_en: float, cancelar: bool) -> Dictionary:
	CeremoniaCofre3D.ANTICIPACION_B2 = true
	CeremoniaCofre3D.PAUSA_AL_FINAL = pausa
	var r: Dictionary = {}
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var tam0: float = cam.size
	var pz := (load("res://arte/piezas/cofre_legendario.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(pz)
	pz.position = Vector3(5, 0, 5)
	var cz := Cofre3D.en(pz)
	var an := CeremoniaCofre3D.new()
	an.modo_prueba = true
	an.saltable = true
	root.add_child(an)
	var entregas: Array = [0, -1.0]
	an.glifo_escrito.connect(func() -> void:
		entregas[0] += 1
		entregas[1] = an.t)
	an.iniciar(pz, cz, null, "raido")
	an.set_process(false)
	var pausas: int = 0
	var previa: bool = false
	var anterior: float = 0.0
	var creciente: bool = true
	var media: float = -1.0
	var a_medias: bool = false
	var t_pausa: float = -1.0
	var t_cont: float = -1.0
	var regreso: float = -1.0
	var limite: float = 12.0
	var esc_max: float = 0.0
	var tinta_fin: bool = false
	while not an.hecha and limite > 0.0:
		limite -= 0.01
		if saltar_en >= 0.0 and (an.t >= saltar_en or an.esperando_input):
			if cancelar:
				an.cancelar()
			else:
				an.saltar()                      # en la pausa saltar equivale a continuar: se sigue hasta el cierre
			while not an.hecha and limite > 0.0:
				limite -= 0.01
				an._process(0.01)
			break
		an._process(0.01)
		if an.esperando_input and not previa:
			pausas += 1
			t_pausa = an.t
			t_cont = an.t
			r["escritura_fin"] = an.escritura
			if an._libro != null and an._libro._malla != null:
				tinta_fin = an._libro._malla.get_surface_count() == 0
			r["tinta_acabada"] = tinta_fin or not pausa
		previa = an.esperando_input
		if an.escritura < anterior - 0.0001:
			creciente = false
		anterior = an.escritura
		if absf(an.t - (CeremoniaCofre3D.T_ESTALLIDO + CeremoniaCofre3D.T_RUNA_TRAS_TAPA + CeremoniaCofre3D.T_TRAVELLING * CeremoniaCofre3D.RITMO + CeremoniaCofre3D.T_LIBRO_ABRE + CeremoniaCofre3D.T_VUELO_RUNA + CeremoniaCofre3D.T_ESCRITURA * 0.5)) < 0.005 and pausa:
			media = an.escritura
			a_medias = an._libro != null and an._libro._malla != null and an._libro._malla.get_surface_count() > 0
		if an.esperando_input and saltar_en < 0.0:
			# 0,6 s de pausa y se continúa (una pulsación completa antes el texto de la ficha si hace falta)
			for i in 60:
				an._process(0.01)
			t_cont = an.t
			var antes: float = an.t
			var seguro: int = 0
			while not an.continuar() and seguro < 5:
				if is_instance_valid(an._lamina):
					an._lamina.completar_texto()
				seguro += 1
			t_cont = an.t
			var inicio: float = an.t
			while not an.hecha and limite > 0.0:
				limite -= 0.01
				an._process(0.01)
			regreso = an.t - inicio
			pausas += 1 if an.esperando_input else 0
	if not r.has("escritura_fin"):
		r["escritura_fin"] = an.escritura
		r["tinta_acabada"] = true
	r["pausas"] = pausas
	r["entregas"] = entregas[0]
	r["t_entrega"] = entregas[1]
	r["hecha"] = an.hecha
	r["t_pausa"] = t_pausa
	r["regreso"] = regreso
	r["escritura_creciente"] = creciente
	r["escritura_media"] = media
	r["trazos_a_medias"] = a_medias
	r["cam_ok"] = is_equal_approx(cam.size, tam0) and cam.current
	r["gesto_libre"] = not cz.gesto_externo
	r["cofre_abierto"] = cz.esta_abierto()
	an.free()
	pz.free()
	CeremoniaCofre3D.PAUSA_AL_FINAL = true
	return r

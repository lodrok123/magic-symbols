extends "res://herramientas/prueba_correcciones_revision_jugadora.gd"
const G = preload("res://jugador/correcciones_revision_goblin.gd")

func _probar() -> void:
	directorio = "res://output/revision_goblin_r2"
	nombres_captura = ["Idle002", "LeftSlash", "ManoQuemada"]
	tiempos_captura = [4.94, 0.77, 0.5]
	titulo_despues = "SEGUNDA PASADA"
	Pj3D.validar_al_cargar = false
	G.activo = false
	var antes := Pj3D.new()
	root.add_child(antes)
	antes.cargar("goblin_warrior_chibi")
	for pieza in antes._equipo:
		if pieza.get_meta("equipo_id", "") == "garrote":
			pieza.rotation_degrees = Equipo3D.GARROTE_GIRO
	G.activo = true
	var despues := Pj3D.new()
	root.add_child(despues)
	despues.cargar("goblin_warrior_chibi")
	var sk := despues._esqueleto()
	for nombre in antes.lista_clips():
		var a := antes._ap.get_animation(nombre)
		var b := despues._ap.get_animation(nombre)
		if nombre not in ["LeftSlash", "ManoQuemada"]:
			comprobar(a == b, "curvas conservadas " + nombre)
		else:
			comprobar(a != b and is_equal_approx(a.length, b.length), "clip propio y duración conservada " + nombre)
	var golpe := despues._ap.get_animation("LeftSlash")
	var giro_max: float = 0
	for t in golpe.get_track_count():
		if golpe.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(golpe.track_get_path(t)).ends_with(":mixamorig_RightHand"):
			var reposo := sk.get_bone_rest(sk.find_bone("mixamorig_RightHand")).basis.get_rotation_quaternion()
			for k in golpe.track_get_key_count(t):
				giro_max = maxf(giro_max, rad_to_deg(reposo.angle_to(golpe.track_get_key_value(t, k))))
	comprobar(giro_max <= 60.1, "muñeca del golpe dentro del giro corregido")
	var inicial := G._pose(sk, despues._ap.get_animation("Idle"), 0)
	var suelo := INF
	var pies: Array[int] = []
	for nombre in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
		var b := sk.find_bone("mixamorig_" + nombre)
		pies.append(b)
		suelo = minf(suelo, inicial[b].origin.y)
	var hundimiento: float = 0
	for i in range(121):
		var g := G._pose(sk, golpe, golpe.length * i / 120.0)
		var minimo := INF
		for b in pies:
			minimo = minf(minimo, g[b].origin.y)
		hundimiento = maxf(hundimiento, suelo - minimo)
	comprobar(hundimiento < 0.003, "golpe sin hundimiento de pies respecto al reposo (<3 mm)")
	var base := despues._ap.get_animation("Idle002")
	var sacudir := despues._ap.get_animation("ManoQuemada")
	var vuelve: bool = true
	for t in sacudir.get_track_count():
		if sacudir.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			vuelve = vuelve and sacudir.rotation_track_interpolate(t, 0).is_equal_approx(base.rotation_track_interpolate(t, 0)) and sacudir.rotation_track_interpolate(t, sacudir.length).is_equal_approx(base.rotation_track_interpolate(t, 0))
	comprobar(vuelve, "sacudida empieza y termina en Idle002")
	var combate := Combate3D.new()
	combate.pj = despues
	combate.es_goblin = true
	combate.estado = "persigue"
	combate.moviendo = 2
	combate._v_avance = combate.v_base("walk02")
	despues.arbol().grafo = ArbolAnimPj.GRAFO_REDUCIDO
	combate._dt_anim = Combate3D.LOCO_CAMBIO_MIN         # 11/12: el filtro de locomoción confirma el clip nuevo tras LOCO_CAMBIO_MIN s de pedirlo igual
	combate._animar()
	combate._animar()
	# 30/12/2026: Walk002 es un andar de espaldas (zancada −0,386 por ciclo, `medir_patinaje_goblin`): persiguiendo con él los pies iban al revés que el cuerpo. Ahora se acerca a la misma
	# velocidad (la de `walk02`, 0,31 u/s) con el clip de andar hacia delante, y el clip va a lo que avanza el cuerpo.
	comprobar(despues.animacion_actual == "walk" and despues.arbol().rechazos == 0, "acercamiento anda hacia delante (clip walk) en el grafo reducido")
	var pies_u_s: float = float(Combate3D.ZANCADA_GOBLIN.goblin_warrior_chibi.walk) * despues.velocidad_animacion() / despues.duracion("walk")
	comprobar(absf(pies_u_s - combate._v_avance) < 0.03 * combate._v_avance, "ritmo de acercamiento acompaña el avance físico (pies %.3f u/s, cuerpo %.3f u/s)" % [pies_u_s, combate._v_avance])
	combate.free()
	var posicion_correcta := false
	for pieza in despues._equipo:
		if pieza.get_meta("equipo_id", "") == "garrote":
			posicion_correcta = pieza.rotation_degrees.is_equal_approx(Equipo3D.GARROTE_GIRO_GUERRERO_REVISION)
	comprobar(posicion_correcta, "porra con giro de 90 grados según referencia")
	var informe := {"giro_muneca_grados": giro_max, "hundimiento_m": hundimiento, "zancada_walk02": Combate3D.ZANCADA_GOBLIN.goblin_warrior_chibi.walk02}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directorio))      # 27/12/2026: `output` no está en git; sin la carpeta el script se cortaba
	var f := FileAccess.open(directorio.path_join("medidas_correccion.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(informe, "\t"))
	f.close()
	if OS.get_cmdline_user_args().has("captura"):
		await _capturas(antes, despues)
	print("TOTAL DE FALLOS: ", fallos)
	antes.queue_free()
	despues.queue_free()
	await process_frame
	quit(fallos)

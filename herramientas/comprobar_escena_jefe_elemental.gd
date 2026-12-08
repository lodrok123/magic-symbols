extends SceneTree
## 1/12 (Juego): ¿la escena de prueba PruebaPtJefeElemental crea de verdad al elemental JEFE desde la pieza `elemental_jefe` del mapa? ¿Y la cámara lo deja siempre en pantalla?
## CON VENTANA 16:9 (sin ventana la pantalla sale cuadrada, 1152 × 1152, y no se puede cambiar; ahí lo horizontal no cabe):
##   godot --path . --resolution 1280x720 --script res://herramientas/comprobar_escena_jefe_elemental.gd

const ESCENA: String = "res://escenas/PruebaPtJefeElemental.tscn"


func _initialize() -> void:
	var fallos: int = 0
	var ps: PackedScene = load(ESCENA)
	if ps == null:
		print("FALLO no carga la escena " + ESCENA)
		quit(1)
		return
	var maq: Node = ps.instantiate()
	root.add_child(maq)
	for i in 30:
		await process_frame
	var jefes: Array = []
	var normales: int = 0
	for n in get_nodes_in_group("combate3d"):
		var c: Combate3D = n as Combate3D
		if c == null or not c.elemental:
			continue
		if c._jefe_elem != null:
			jefes.append(c)
		else:
			normales += 1
	var ok: bool = jefes.size() == 1 and normales == 0
	print(("OK    " if ok else "FALLO ") + "la escena crea un elemental y es jefe  jefes %d, normales %d" % [jefes.size(), normales])
	if not ok:
		fallos += 1
	if jefes.size() == 1:
		var j: Combate3D = jefes[0]
		var celda: Vector2i = Terreno3D.celda_de(j.position)
		var bien_puesto: bool = celda == Vector2i(13, 7)
		print(("OK    " if bien_puesto else "FALLO ") + "está en su casilla del mapa (13,7)  " + str(celda))
		if not bien_puesto:
			fallos += 1
		var kp: float = j._k_puno()       # 7/12 (Pablo, opción A de ESCALA_MAPAS_Y_ARENAS): con el modelo de verdad (agrandado ×1,7) se mide el puñetazo del jefe frente a su cuerpo
		print("AVISO jefe real: altura %.2f, k_ref %.2f, k_puno %.2f → alcance %.2f, a cada lado %.2f, empieza a %.2f" % [j.altura, j._k_ref(), kp, Combate3D.ELEM_ALCANCE_GOLPE * kp, Combate3D.ELEM_ANCHO_GOLPE * kp, j._rango_ataque()])
		var puno_ok: bool = j._k_ref() > kp and Combate3D.ELEM_ALCANCE_GOLPE * kp <= 4.8 and Combate3D.ELEM_ANCHO_GOLPE * kp <= 2.2 and j._rango_ataque() <= 3.5
		print(("OK    " if puno_ok else "FALLO ") + "el puñetazo del jefe es más corto que su cuerpo (alcance ≤ 4,8 u, ≤ 2,2 a cada lado, empieza a ≤ 3,5 u)")
		if not puno_ok:
			fallos += 1
		var barra: bool = j._jefe_capa == null and j._jefe_elem.presentacion != null
		print(("OK    " if barra else "FALLO ") + "una sola barra (la de la presentación)")
		if not barra:
			fallos += 1
		# 1/12 (Pablo): la pieza lleva `secuencia=si`: el jefe empieza hundido y la cámara no lo encuadra hasta que acaba la presentación. Se la dispara (la jugadora a la fila 13) y se espera a que
		# se abra el combate; a partir de ahí se comprueba lo de siempre (los dos en pantalla desde cualquier casilla de la arena).
		var seq: SecuenciaJefe = j._jefe_elem.secuencia
		var con_secuencia: bool = seq != null
		print(("OK    " if con_secuencia else "FALLO ") + "la pieza del mapa lleva la secuencia de presentación (secuencia=si)")
		if not con_secuencia:
			fallos += 1
		else:
			maq.call("ir_a", Vector2i(12, 9))             # 7/12: arena de 10 casillas (antes (12,8)); el jefe duerme (aparicion=dormido, fila 9): la fila lo despierta
			var t_fin: int = Time.get_ticks_msec() + 20000
			while seq.fase != SecuenciaJefe.Fase.LISTA and Time.get_ticks_msec() < t_fin:
				await process_frame
			var abierta: bool = seq.fase == SecuenciaJefe.Fase.LISTA and j._jefe_elem.presentacion.barra_visible
			print(("OK    " if abierta else "FALLO ") + "la secuencia se abre sola al llegar a la fila de disparo")
			if not abierta:
				fallos += 1
			for i in 90:
				await process_frame             # que la cámara acabe de volver al encuadre de combate
		fallos += await _jefe_siempre_visible(maq, j)
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)


## 1/12 (Pablo: «que el jefe sea visible siempre»): con la jugadora en los bordes de la arena circular, el jefe y ella (pies y cabeza) caen dentro de la pantalla.
func _jefe_siempre_visible(maq: Node, j: Combate3D) -> int:
	var cam: Camera3D = maq.get("_camara") as Camera3D
	var jug: Pj3D = maq.get("_jugador") as Pj3D
	var base: float = float(maq.get("_tam_camara"))
	if cam == null or jug == null or j.pj == null:
		print("FALLO no encuentro la cámara, la jugadora o el modelo del jefe")
		return 1
	j.quieto = true
	var fallos: int = 0
	var rect: Rect2 = cam.get_viewport().get_visible_rect()
	for celda in [Vector2i(11, 14), Vector2i(11, 16), Vector2i(7, 11), Vector2i(16, 11), Vector2i(9, 14), Vector2i(13, 6), Vector2i(12, 9)]:
		maq.call("ir_a", celda)
		for i in 3:
			await process_frame
		var pts: Array[Vector3] = [jug.position, jug.position + Vector3(0.0, jug.alto_modelo() * jug.scale.y, 0.0),
			j.pj.global_position, j.pj.global_position + Vector3(0.0, j.pj.alto_modelo() * j.pj.scale.y, 0.0)]
		var fuera: int = 0
		for p in pts:
			if not rect.has_point(cam.unproject_position(p)):
				fuera += 1
		var zoom_bien: bool = cam.size >= base - 0.01 and cam.size <= base * 2.0 + 0.01
		var ok: bool = fuera == 0 and zoom_bien
		print(("OK    " if ok else "FALLO ") + "jugadora en %s: los dos en pantalla  puntos fuera %d, zoom %.1f (base %.1f)" % [str(celda), fuera, cam.size, base])
		if not ok:
			fallos += 1
			print("      pantalla ", rect, "  en pantalla: ", pts.map(func(p: Vector3) -> Vector2: return cam.unproject_position(p)))
	return fallos

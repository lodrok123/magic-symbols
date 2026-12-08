extends "res://herramientas/escenario_base.gd"
## 8/12/2026 · FOTOS DE LA RESINA EN EL JUEGO: puzle 9 «El eje de resina» (molino con atasco=si) de PtFuegoBosque2, con la CÁMARA REAL del juego
##   (maqueta._camara, la misma altura, ángulo y zoom con que se juega; no hay cámara de laboratorio). NECESITA VENTANA.
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_resina_molino_juego.gd -- [carpeta absoluta]

var DIR: String = "C:/Users/pablo/Documents/magic-symbols/revision_resina_2026-12-08/juego"


func _foto(nombre: String, espera: int = 3) -> void:
	if espera > 0:
		await avanzar(espera)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(DIR + "/" + nombre + ".png")
	print("[foto] ", nombre)


func _escenario() -> void:
	kit_de_pruebas = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		DIR = args[0]
	# segundo argumento «cerca»: toda la toma con el zoom del juego más cerrado (para ver las gotas entrar en el agua); las fotos llevan prefijo cerca_
	var cerca: bool = args.size() > 1 and args[1] == "cerca"
	var pre: String = "cerca_" if cerca else ""
	DirAccess.make_dir_recursive_absolute(DIR)
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaPtFuegoBosque2.tscn", true)
	if maqueta == null:
		return
	for n in root.find_children("*", "PanelContainer", true, false):
		if String(n.get_path()).contains("Atajos"):
			(n as CanvasItem).visible = false
	var mo: Molino3D = null
	for m in maqueta.find_children("*", "Molino3D", true, false):
		if (m as Molino3D).atasco:
			mo = m
	_ok("hay un molino atascado", mo != null)
	if mo == null:
		return
	var cm: Vector2i = Terreno3D.celda_de(mo.global_position)
	# La jugadora, cerca del molino (a su lado, en la orilla): la cámara de la sala la sigue.
	var orilla: Vector2i = cm + Vector2i(-1, 0)
	colocar_jugador(orilla)
	await avanzar_s(5.0)
	var cam: Camera3D = maqueta.get("_camara")
	if cam != null:
		print("[camara] size=", cam.size, " proyeccion=", cam.projection, " rot=", cam.rotation_degrees, " pos=", cam.global_position)
	await _foto(pre + "juego_1_atascado")
	await avanzar_s(2.7)
	await _foto(pre + "juego_1b_goteo_a")
	await avanzar_s(3.2)
	await _foto(pre + "juego_1b_goteo_b")
	# Cerca (antes del fuego, que es cuando hay resina): se acerca el zoom ortográfico, solo para leer el detalle.
	if cam != null and cerca:
		var tam1: float = float(maqueta.get("_tam_camara"))
		maqueta.set("_tam_camara", tam1 * 0.55)
		maqueta.set("_zoom_destino_sala", tam1 * 0.55)
		await avanzar_s(1.5)
	elif cam != null:
		var tam0: float = float(maqueta.get("_tam_camara"))
		maqueta.set("_tam_camara", tam0 * 0.6)
		maqueta.set("_zoom_destino_sala", tam0 * 0.6)
		await avanzar_s(1.5)
		print("[camara cerca] size=", cam.size)
		await _foto("juego_4_cerca")
		maqueta.set("_tam_camara", tam0)
		maqueta.set("_zoom_destino_sala", tam0)
		await avanzar_s(1.5)
	# Fuego por la ruta real del juego: un hechizo de fuego + flecha lanzado de lado contra el molino.
	for rr in mo.get("_resina"):
		print("[resina] alto=", rr.alto, " r_gota=", rr.r_gota, " y_agua_local=", rr.sonda_agua.call(), " cy=", mo.get("_cy"), " pos_y=", rr.global_position.y)
	var ok_lanza: bool = lanzar_a_celda("fuego", ["flecha"], cm, orilla)
	print("[lanzado] ", ok_lanza)
	# Se guardan los fotogramas en memoria (sin codificar PNG entre medias, que retrasaría el juego) y se eligen después: el fundido por lo que QUEDA (`_fundir_s`) y el
	# final (la rueda ya libre, la última gota cayendo y lo que queda desvaneciéndose) por segundos desde que quedó libre.
	var cuadros: Array = []   # [fundir_s, Image, s desde que quedó libre (-1 antes)]
	var t: float = 0.0
	var visto: bool = false
	var n_cuadro: int = 0
	var t_libre: float = -1.0
	while t < 9.0 and cuadros.size() < 140:
		await avanzar(1)
		t += 1.0 / 60.0
		var f: float = float(mo.get("_fundir_s"))
		if f > 0.0:
			visto = true
		if visto:
			n_cuadro += 1
			if not mo.atasco and t_libre < 0.0:
				t_libre = Time.get_ticks_msec() / 1000.0
			var desde_libre: float = (Time.get_ticks_msec() / 1000.0 - t_libre) if t_libre >= 0.0 else -1.0
			if desde_libre > 1.4:
				break
			if (n_cuadro % 4 != 0 and mo.atasco) or (n_cuadro % 2 != 0 and not mo.atasco):
				continue
			cuadros.append([f, root.get_viewport().get_texture().get_image(), desde_libre])
		if t > 3.5 and not visto and mo.atasco:
			print("[aviso] el hechizo no llego; se usa _calor")
			mo.call("_calor")
			t = 3.4
	print("[ondas] nodo=", maqueta.get_node_or_null("OndasAgua"), " ref=", maqueta.get("_ondas_agua"), " render=", maqueta.get("_agua_render"))
	print("[cuadros] ", cuadros.size(), " fundir_s: ", cuadros.map(func(c): return snappedf(c[0], 0.01)))
	var tf: float = float(mo.get("T_FUNDIR"))
	var nombres: Array = ["juego_2_fundiendo_a", "juego_2_fundiendo_b", "juego_2_fundiendo_c", "juego_2_fundiendo_d"]
	var fracs: Array = [0.9, 0.6, 0.3, 0.1] if cerca else [0.85, 0.5, 0.15]   # _fundir_s es lo que QUEDA (cuenta atrás desde T_FUNDIR)
	for k in range(fracs.size()):
		var mejor: int = -1
		var dif: float = 1e9
		for q in range(cuadros.size()):
			if float(cuadros[q][2]) >= 0.0:
				continue
			var d: float = absf(float(cuadros[q][0]) - tf * float(fracs[k]))
			if d < dif:
				dif = d
				mejor = q
		if mejor >= 0:
			(cuadros[mejor][1] as Image).save_png(DIR + "/" + pre + String(nombres[k]) + ".png")
			print("[foto] ", nombres[k], " fundir_s=", cuadros[mejor][0])
	var tiempos: Array = [0.0, 0.1, 0.2, 0.3, 0.45, 0.6, 0.8, 1.1] if cerca else [0.0, 0.3, 0.7]
	for k in range(tiempos.size()):
		var mejor2: int = -1
		var dif2: float = 1e9
		for q in range(cuadros.size()):
			if float(cuadros[q][2]) < 0.0:
				continue
			var d2: float = absf(float(cuadros[q][2]) - float(tiempos[k]))
			if d2 < dif2:
				dif2 = d2
				mejor2 = q
		if mejor2 >= 0:
			(cuadros[mejor2][1] as Image).save_png(DIR + "/" + pre + "juego_2_final_%d.png" % k)
			print("[foto] final_", k, " t=", snappedf(float(cuadros[mejor2][2]), 0.01))
	var siguiente: int = cuadros.size()
	_ok("el molino se libera", not mo.atasco or siguiente > 0)
	await avanzar_s(3.5)
	await _foto(pre + "juego_3_libre")
	_ok("el molino gira", mo.activo)
	# Dos fotos separadas 0,2 s con la rueda girando (se guardan en memoria para que el PNG no mueva el reloj).
	var g1: Image = root.get_viewport().get_texture().get_image()
	await avanzar_s(0.2)
	var g2: Image = root.get_viewport().get_texture().get_image()
	g1.save_png(DIR + "/" + pre + "juego_3b_gira_a.png")
	g2.save_png(DIR + "/" + pre + "juego_3b_gira_b.png")
	print("[foto] juego_3b_gira_a/b  velocidad=", mo.velocidad)

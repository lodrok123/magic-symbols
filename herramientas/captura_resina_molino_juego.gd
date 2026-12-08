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
	var ok_lanza: bool = lanzar_a_celda("fuego", ["flecha"], cm, orilla)
	print("[lanzado] ", ok_lanza)
	# Se guardan los fotogramas en memoria (sin codificar PNG entre medias, que retrasaría el juego) y se eligen después por fracción de fundido.
	var cuadros: Array = []   # [fundir_s, Image]
	var t: float = 0.0
	var visto: bool = false
	var n_cuadro: int = 0
	while t < 8.0 and cuadros.size() < 120:
		await avanzar(1)
		t += 1.0 / 60.0
		var f: float = float(mo.get("_fundir_s"))
		if f > 0.0:
			visto = true
		if visto:
			n_cuadro += 1
			if n_cuadro % 3 != 0 and mo.atasco:
				continue
			cuadros.append([f, root.get_viewport().get_texture().get_image()])
			if not mo.atasco:
				break
		if t > 3.5 and not visto and mo.atasco:
			print("[aviso] el hechizo no llego; se usa _calor")
			mo.call("_calor")
			t = 3.4
	print("[cuadros] ", cuadros.size(), " fundir_s: ", cuadros.map(func(c): return snappedf(c[0], 0.01)))
	var tf: float = float(mo.get("T_FUNDIR"))
	var nombres: Array = ["juego_2_fundiendo_a", "juego_2_fundiendo_b", "juego_2_fundiendo_c", "juego_2_fundiendo_d", "juego_2_fundiendo_e"]
	var fracs: Array = [0.9, 0.7, 0.5, 0.3, 0.12] if cerca else [0.85, 0.5, 0.15]   # _fundir_s es lo que QUEDA (cuenta atrás desde T_FUNDIR)
	for k in range(fracs.size()):
		var mejor: int = 0
		var dif: float = 1e9
		for q in range(cuadros.size()):
			var d: float = absf(float(cuadros[q][0]) - tf * float(fracs[k]))
			if d < dif:
				dif = d
				mejor = q
		if cuadros.size() > 0:
			(cuadros[mejor][1] as Image).save_png(DIR + "/" + pre + String(nombres[k]) + ".png")
			print("[foto] ", nombres[k], " fundir_s=", cuadros[mejor][0])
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

extends SceneTree

## Mide la trayectoria de ambos tobillos ya modificados por el esqueleto.
## El rumbo del libro está fijo. Se compara el tramo central de cada apoyo.
var pj := Pj3D.new()
var c: CasteoLibro3D
var angulo := 0
var medir := false
var frame := -1
var prev: Array[Vector3] = []
var prev_f := -1.0
var vectores: Array[Vector3] = []
var cruce := 0
var mano := 0.0
var minimo := 99.0
var dir := Vector3.BACK
var fallos := 0
var base := "res://output/animacion_b/"

func _initialize() -> void:
	_iniciar.call_deferred()

func _iniciar() -> void:
	root.add_child(pj)
	Pj3D.paso_lateral_clip = false      # 15/12: esta prueba mide la corrección de piernas (C, PasoApuntado); el paso lateral con clip se mide en medir_marcha_clips.gd
	if not pj.cargar("jugadora_intermedia") or not pj.activar_casteo_libro():
		quit(1)
		return
	pj.set_alto(1.0)
	c = pj.casteo_libro()
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0.65, 0.9, 1.35), Vector3(0, 0.55, 0))
	cam.fov = 49
	var luz := DirectionalLight3D.new()
	root.add_child(luz)
	luz.rotation_degrees = Vector3(-48, 30, 0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	c._sk.skeleton_updated.connect(_leer)
	pj.apuntar("x_mano", "fire")
	pj.apuntar_andando(Vector3.BACK)
	for i in 40:
		await process_frame
	var original := Vector3.ZERO
	for grados in [0, 45, 90, 135, 180, 225, 270, 315, 360]:
		angulo = grados
		dir = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(grados))
		pj.apuntar_andando(dir)
		for i in 10:
			await process_frame
		vectores.clear()
		prev.clear()
		cruce = 0
		mano = 0.0
		minimo = 99.0
		medir = true
		for i in 48:
			await process_frame
			if i == 15 and DisplayServer.get_name() != "headless":
				root.get_texture().get_image().save_png(base + "paso_%03d.png" % grados)
		medir = false
		var promedio := Vector3.ZERO
		for v in vectores:
			promedio += v
		promedio /= maxi(1, vectores.size())
		if grados == 0:
			original = promedio
		var nominal := 1.6 * Pj3D.RITMO_ANDAR_INT        # 15/12: la velocidad de andar de la jugadora (Jugador3D.montar)
		var antes := (original + dir * nominal).length()
		var despues := (promedio + dir * nominal).length()
		print("RUMBO ", grados, " n=", vectores.size(), " velocidad=", promedio, " residuo A/B=", antes, "/", despues, " cruces=", cruce, " y_min=", minimo, " dedo=", mano)
		if vectores.size() < 12 or cruce != 0 or mano > 0.015 or minimo < -0.01 or promedio.dot(dir) >= 0.0 or despues > antes + 0.15:
			fallos += 1
	pj.soltar_lanzar(true)
	for i in 30:
		await process_frame
	if pj._arbol.mascara_libro != 0 or pj.paso_apuntado.apoyo(1) != Vector3.INF:
		fallos += 1
	print("FALLOS: ", fallos)
	quit(fallos)

func _leer() -> void:
	if not medir or frame == Engine.get_process_frames():
		return
	frame = Engine.get_process_frames()
	var a := pj._arbol
	var f := a.posicion() / a.largo()
	var ahora: Array[Vector3] = []
	mano = maxf(mano, c.punta_dedo().distance_to(c.pos_libro()) / c._alto())
	for lado in ["Left", "Right"]:
		var pie: Transform3D = pj.hueso_ahora(lado + "Foot")
		var punta: Transform3D = pj.hueso_ahora(lado + "ToeBase")
		minimo = minf(minimo, punta.origin.y)
		ahora.append(pie.origin)
	if ahora[0].x < ahora[1].x:
		cruce += 1
	if not prev.is_empty():
		for i in 2:
			var tramo := fposmod(f - 0.5 * i, 1.0)
			var previo := fposmod(prev_f - 0.5 * i, 1.0)
			if previo >= 0.31 and previo < tramo and tramo <= 0.68:
				var v := (ahora[i] - prev[i]) / pj.get_process_delta_time()
				v.y = 0.0
				vectores.append(v)
	prev = ahora
	prev_f = f

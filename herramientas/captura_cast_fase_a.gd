extends "res://herramientas/escenario_base.gd"
## SOLO CAPTURA (9/12, cast fase A): cómo se VE la tinta (círculo de glifos, gota e hilo, aros, polvo). No prueba nada. CON VENTANA (sin --headless):
##   Godot_v4.7.2-stable_win64.exe --fixed-fps 30 --resolution 1280x720 --path . --script res://herramientas/captura_cast_fase_a.gd
##   (si el driver de serie falla: añadir `--rendering-driver opengl3`)
## Escena real (PruebaBosque: Jugador3D con `jugadora_intermedia`, Lanzador3D, ConjuroVfx3D, entorno y glow del juego). Dos cámaras por momento, en el MISMO fotograma:
##   juego   la cámara real del juego (`lanzador.camara`), a pantalla completa (la ventana)
##   cerca   un plano de tres cuartos al torso y las manos (SubViewport que comparte el mundo)
## Salida: docs/capturas/cast_fase_a_2026-12-09/<variacion>_<momento>_<camara>.png y hoja.png (hoja de contactos etiquetada).

const DESDE := Vector2i(6, 24)
## 9/12 (piloto Empuje Blender), argumentos tras «--» (todos opcionales): `variacion=x_mano` solo esa fila · `salida=res://ruta/` · `prefijo=nuevo` (nombre de los PNG: <prefijo>_<momento>_<camara>.png, y sin hoja)
##   · `empuje=1|0` (CastPoints.EMPUJE_BLENDER) · `mezcla=0.05` (fundido de entrada del clip, s reales). Sin ellos, todo como antes.
var SALIDA: String = "res://docs/capturas/cast_fase_a_2026-12-09/"
var _prefijo: String = ""
const POSICIONES: Dictionary = {"x_mano": ["linea_x"], "alto": ["altura"], "abajo": ["barrera", "linea_x", "linea_x", "linea_x"]}
## 9/12: «3a_coil» = el clip va por el 15 % (f3 del Empuje de Blender: la anticipación), antes de «3_antes_disparo».
const MOMENTOS: Array = ["1_apuntando", "2_voluta", "2b_tras_llegar", "3_antes_disparo", "4_disparo", "5_cierre", "3a_coil"]
## variación → [nombre derivado, altura a la que mira el plano cercano (u sobre los pies)]
const VARIACIONES: Array = [["x_mano", "x_mano", 1.2], ["alto_cielo", "alto", 1.5], ["abajo_golpe", "abajo", 0.95]]

var pj: Pj3D = null
var vfx: ConjuroVfx3D = null
var sv: SubViewport = null
var cam_cerca: Camera3D = null
var fases: Dictionary = {}                ## fase → reloj.t de la última vez que salió
var tiempos_voluta: float = 0.0
var frames_hilo: int = 0                  ## fotogramas (a 30 fps) con el hilo visible durante un lanzamiento
var _llegada: float = -1.0                ## reloj.t en que se vio por primera vez un aro (= la gota llegó a la mano)
var fotos: Dictionary = {}                ## "<variacion>_<momento>_<camara>" → Image
var _mira_y: float = 1.2
var _dir_abs: String = ""


func _datos_de(nombre: String, elem: String) -> Dictionary:
	var r := Lanzador3D.Receta3D.new(Vector2.RIGHT)
	for g in (POSICIONES[nombre] as Array):
		r.apply(String(g))
	return {"indice": 0, "receta": r, "rune": load("res://nucleo/%s_rune.tres" % elem) as RuneData, "calidad": 1.0, "glifos": POSICIONES[nombre], "elemento_nombre": elem}


func _listo() -> void:
	lanzador.cooldown_left[0] = 0.0
	lanzador.cooldown_left[1] = 0.0
	if jugador.tinta != null:
		jugador.tinta.actual = 100.0


func _reposo() -> void:
	var t: float = 0.0
	while (lanzador.conjurando or bool(jugador.get("_lanzando"))) and t < 5.0:
		t += await avanzar_s(0.1)
	jugador.set("_lanzando", false)
	jugador.set("_t_lanzar", 0.0)
	pj.soltar_lanzar()
	_listo()
	fases.clear()
	await avanzar_s(0.7)


## Pone la cámara cercana mirando al torso/manos desde delante-derecha (tres cuartos); la jugadora lanza hacia +X.
func _colocar_cerca() -> void:
	# El objetivo es el punto medio entre la mano que lanza y el libro (la posición del nodo de la jugadora no es la de su torso).
	var objetivo: Vector3 = (lanzador.pos_mano() + lanzador.pos_libro()) * 0.5
	cam_cerca.global_position = objetivo + Vector3(1.25, 0.35, 1.15)
	cam_cerca.look_at(objetivo, Vector3.UP)


## Una foto de las dos cámaras en el fotograma ya dibujado. Devuelve las medidas de lo que hay en pantalla (para decir si algo no se ve).
func _foto(var_id: String, momento: String) -> void:
	_colocar_cerca()
	await RenderingServer.frame_post_draw
	var base: String = "%s_%s" % [var_id, momento]
	fotos[base + "_juego"] = root.get_texture().get_image()
	fotos[base + "_cerca"] = sv.get_texture().get_image()
	if var_id == "abajo_golpe" and momento.begins_with("3_"):
		_volcar_altos()          # diagnóstico: lista lo alto que haya cerca de la jugadora
	var t: TintaConjuro3D = vfx.tinta
	var cam: Camera3D = lanzador.camara
	var mano: Vector3 = lanzador.pos_mano()
	var libro: Vector3 = lanzador.pos_libro()
	var px_aro: float = _px(cam, mano, float(TintaConjuro3D.RADIOS_AROS[1]) * 2.0)        # diámetro del aro exterior
	var px_hilo: float = _px(cam, libro, TintaConjuro3D.ANCHO_HILO * 2.0)                 # ancho total de la cinta
	var px_glifos: float = _px(cam, libro, TintaConjuro3D.RADIO_GLIFOS * 2.0)             # diámetro del círculo
	print("MEDIDA %-28s hilo=%s aros=%s glifos=%s · mano-libro %.2f u · px juego: hilo ancho %.1f, aro ext diámetro %.1f, círculo diámetro %.1f" % [
		base, t.hilo_vivo(), t.aros_vivos(), t.glifos_visibles(), mano.distance_to(libro), px_hilo, px_aro, px_glifos])


## Píxeles (en pantalla de `cam`) que mide `largo` u a la altura de `p`.
func _px(cam: Camera3D, p: Vector3, largo: float) -> float:
	var d: Vector3 = cam.global_transform.basis.x.normalized() * largo
	return cam.unproject_position(p + d).distance_to(cam.unproject_position(p))


func _escenario() -> void:
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("variacion="):
			solo = a.get_slice("=", 1)
		elif a.begins_with("salida="):
			SALIDA = a.get_slice("=", 1)
		elif a.begins_with("prefijo="):
			_prefijo = a.get_slice("=", 1)
		elif a.begins_with("mezcla="):
			CastPoints.EMPUJE_BLENDER_DATOS["mezcla"] = float(a.get_slice("=", 1))
		elif a.begins_with("empuje="):
			CastPoints.EMPUJE_BLENDER = a.get_slice("=", 1) == "1"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	Flags.nuevo()
	Estado.nuevo()
	await cargar()
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 8)
	colocar_jugador(DESDE)
	await avanzar(40)
	pj = jugador.get("pj") as Pj3D
	vfx = maqueta.find_child("ConjuroVfx3D", true, false) as ConjuroVfx3D
	if vfx == null:
		vfx = ConjuroVfx3D.conectar(lanzador, maqueta)
	if pj == null or vfx == null or vfx.tinta == null or lanzador.camara == null:
		_ok("0 montaje completo (jugadora, ConjuroVfx3D con tinta, cámara de juego)", false)
		return
	if OS.get_cmdline_user_args().has("--ventanas"):
		preload("res://herramientas/visor_ventanas_cast.gd").montar(jugador, reloj, SALIDA)
	lanzador.conjuro_fase.connect(func(f: String, _e: String, _p: Vector3) -> void:
		fases[f] = reloj.t
		if f == "voluta" and lanzador.tiempos_fase_actual.size() == 3:
			tiempos_voluta = float(lanzador.tiempos_fase_actual[1]))
	var guardado: Dictionary = CastPoints.a_diccionario()
	CastPoints.POR_NOMBRE.erase("haz")
	# Cámara cercana: un SubViewport que comparte el mundo de la ventana.
	sv = SubViewport.new()
	sv.size = Vector2i(1280, 720)
	sv.world_3d = root.world_3d
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	cam_cerca = Camera3D.new()
	cam_cerca.fov = 38.0
	sv.add_child(cam_cerca)
	cam_cerca.current = true
	_ok("0 la ventana mide %s (cámara de juego: fov %.1f, a %.2f u de la jugadora)" % [root.size, lanzador.camara.fov, lanzador.camara.global_position.distance_to(jugador.global_position)], true)

	for v in VARIACIONES:
		var id: String = String(v[0])
		var nombre: String = String(v[1])
		if solo != "" and id != solo:
			continue
		_mira_y = float(v[2])
		CastPoints.POR_NOMBRE[nombre] = id
		await _reposo()
		# 1 · apuntando (basta con una variación: el círculo es el mismo)
		if id == "x_mano":
			lanzador.select_page(0)
			lanzador.clear_sequence()
			lanzador.place_element("fuego")
			lanzador.place_sigil("flecha")
			_listo()
			lanzador.pulsar_pagina(0)
			await avanzar_s(0.5)
			await _foto(id, MOMENTOS[0])
			lanzador._cancelar_modo()
			await _reposo()
		# 2..5 · un lanzamiento
		var dat: Dictionary = _datos_de(nombre, "fire")
		var instante: float = float(CastPoints.datos(id)["instante"])
		fases.clear()
		lanzador.lanzar_ahora(dat, jugador.position, Vector3.RIGHT, true)
		var hecho: Array = [false, false, false, false, false, false]
		frames_hilo = 0
		_llegada = -1.0
		var t_cierre: float = -1.0
		var t_ini: float = reloj.t
		while reloj.t - t_ini < 6.0 and not hecho[4]:
			await process_frame
			var t: float = reloj.t
			if vfx.tinta.hilo_vivo():
				frames_hilo += 1
			if _llegada < 0.0 and vfx.tinta.aros_vivos():
				_llegada = t
			if not hecho[0] and fases.has("voluta") and t - float(fases["voluta"]) >= tiempos_voluta * 0.5:
				hecho[0] = true
				await _foto(id, MOMENTOS[1])
			elif not hecho[1] and _llegada >= 0.0 and t - _llegada >= 0.10:
				hecho[1] = true
				await _foto(id, MOMENTOS[2])
			elif not hecho[5] and fases.has("forma") and not fases.has("disparo") and float(lanzador.jugador.call("fraccion_cast")) >= instante - 0.25:
				hecho[5] = true
				await _foto(id, MOMENTOS[6])
			elif not hecho[2] and fases.has("forma") and not fases.has("disparo") and float(lanzador.jugador.call("fraccion_cast")) >= instante - 0.12:
				hecho[2] = true
				await _foto(id, MOMENTOS[3])
			elif not hecho[3] and fases.has("disparo") and t - float(fases["disparo"]) >= 0.03:
				hecho[3] = true
				await _foto(id, MOMENTOS[4])
			elif hecho[3] and t_cierre < 0.0 and not bool(jugador.get("_lanzando")):
				t_cierre = t
			elif t_cierre >= 0.0 and t - t_cierre >= 0.05:
				hecho[4] = true
				await _foto(id, MOMENTOS[5])
		print("HILO %s: visible %d fotogramas a 30 fps (%.2f s)" % [id, frames_hilo, frames_hilo / 30.0])
		_ok("%s: momentos capturados %s" % [id, str(hecho)], hecho[0] and hecho[1] and hecho[2] and hecho[3] and hecho[4] and hecho[5])
		await _reposo()
		# El hechizo anterior (p. ej. la columna de fuego de «altura», que dura segundos) se quedaría en la escena y taparía a la jugadora en la variación siguiente.
		await avanzar_s(9.0)

	CastPoints.desde_diccionario(guardado)
	CastPoints.POR_NOMBRE = (guardado["por_nombre"] as Dictionary).duplicate()
	for k in fotos:
		var nombre_png: String = String(k) if _prefijo == "" else "%s_%s" % [_prefijo, String(k).trim_prefix(solo + "_")]
		(fotos[k] as Image).save_png(ProjectSettings.globalize_path(SALIDA + "%s.png" % nombre_png))
	if _prefijo == "":
		await _hoja()
	print("CAPTURAS EN ", ProjectSettings.globalize_path(SALIDA))


## Hoja de contactos: una fila por variación y momento, columnas «juego» y «cerca», con etiquetas.
func _hoja() -> void:
	var filas: Array = []
	for v in VARIACIONES:
		for m in MOMENTOS:
			if fotos.has("%s_%s_juego" % [v[0], m]):
				filas.append("%s_%s" % [v[0], m])
	var w: int = 560
	var h: int = 315
	var ancho_lab: int = 230
	var hoja := SubViewport.new()
	hoja.size = Vector2i(ancho_lab + 2 * w + 30, 40 + filas.size() * (h + 6))
	hoja.disable_3d = true
	hoja.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(hoja)
	var fondo := ColorRect.new()
	fondo.color = Color(0.08, 0.08, 0.1)
	fondo.size = Vector2(hoja.size)
	hoja.add_child(fondo)
	for j in range(2):
		var cab := Label.new()
		cab.text = "cámara de juego" if j == 0 else "plano cercano (tres cuartos)"
		cab.position = Vector2(ancho_lab + j * (w + 10) + 6, 8)
		cab.add_theme_font_size_override("font_size", 20)
		hoja.add_child(cab)
	for i in range(filas.size()):
		var y: float = 40.0 + i * (h + 6)
		var lab := Label.new()
		lab.text = String(filas[i]).replace("_", " ")
		lab.position = Vector2(6, y + h * 0.5 - 14)
		lab.add_theme_font_size_override("font_size", 20)
		hoja.add_child(lab)
		for j in range(2):
			var img: Image = (fotos["%s_%s" % [filas[i], "juego" if j == 0 else "cerca"]] as Image).duplicate()
			img.resize(w, h, Image.INTERPOLATE_BILINEAR)
			var tr := TextureRect.new()
			tr.texture = ImageTexture.create_from_image(img)
			tr.position = Vector2(ancho_lab + j * (w + 10), y)
			tr.size = Vector2(w, h)
			hoja.add_child(tr)
	await avanzar(3)
	await RenderingServer.frame_post_draw
	hoja.get_texture().get_image().save_png(ProjectSettings.globalize_path(SALIDA + "hoja.png"))


## Diagnóstico: qué nodos visibles y altos hay cerca de la jugadora (para saber quién dibuja la columna de Plantar).
func _volcar_altos() -> void:
	var c: Vector3 = jugador.global_position
	for n in maqueta.find_children("*", "VisualInstance3D", true, false):
		var g: VisualInstance3D = n as VisualInstance3D
		if not g.is_visible_in_tree() or g.global_position.distance_to(c) > 5.0:
			continue
		var h: float = g.get_aabb().size.y * g.global_transform.basis.get_scale().y
		if h > 0.8 and not String(g.get_path()).contains("Nivel"):
			print("ALTO %.2f u · %s · %s · pos %s" % [h, g.get_class(), g.get_path(), g.global_position])

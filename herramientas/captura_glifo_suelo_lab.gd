extends SceneTree

## FOTOS Y COMPROBACIÓN DE LA COMPARATIVA DE LA TRAMPA DEL GLIFO DE SUELO (laboratorios/lab_glifo_suelo.gd). Necesita ventana (sin --headless); se pone fuera de pantalla.
##   godot --path . --script res://herramientas/captura_glifo_suelo_lab.gd -- [carpeta de salida] [1|2]
## En dos partes para que cada una no pase de ~1 min: 1 = crear/soltar, fotos quietas, jugadora y salir · 2 = activar, D en movimiento, pilares, color y muros.
## Escribe OK / FALLO y acaba con «LISTO» (código de salida 1 si algo falla).

const TAM: Vector2i = Vector2i(1600, 900)
const Modo = preload("res://laboratorios/lab_glifo_suelo.gd")
const Variantes = preload("res://laboratorios/glifo_suelo/variantes.gd")

var _dir: String = ""
var _lab: Node3D = null
var _modo: Node3D = null
var _fallos: int = 0
var _parte: int = 1


func _initialize() -> void:
	_correr()


func _correr() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else OS.get_temp_dir().path_join("claude/s/510246662083/scratchpad/gs")
	DirAccess.make_dir_recursive_absolute(_dir)
	_parte = int(a[1]) if a.size() > 1 else 1
	var w: Window = root.get_window()
	w.mode = Window.MODE_WINDOWED
	w.borderless = true
	w.unfocusable = true
	w.position = Vector2i(-4000, -4000)
	w.size = TAM
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_lab = (load("res://laboratorios/LabVfxComparativa3D.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_lab)
	await _seg(0.6)

	if _parte == 1:
		await _fugas_variantes()

	# ---- el modo: poner, fotografiar, quitar ----
	var nodos_antes: int = get_node_count()
	var cam_antes: Camera3D = root.get_camera_3d()
	var env_antes: Environment = (_lab.get_node("Ambiente") as WorldEnvironment).environment
	_modo = Modo.alternar(_lab) as Node3D
	await _seg(0.8)
	_sin_rotulos()
	if _parte == 2:
		await _parte_2()
	else:
		await _parte_1()

	# ---- salir ----
	_modo.plantar()
	_modo.disparar(true)
	await _seg(0.4)
	_modo.caducar()
	Modo.alternar(_lab)
	_modo = null
	await _seg(3.5)
	_comprueba("al salir del modo no queda ningún nodo (antes %d, después %d)" % [nodos_antes, get_node_count()], get_node_count() <= nodos_antes)
	_comprueba("al salir vuelven la cámara, el entorno y el suelo del lab", root.get_camera_3d() == cam_antes
		and (_lab.get_node("Ambiente") as WorldEnvironment).environment == env_antes and (_lab.get_node("Suelo") as MeshInstance3D).visible)
	print("fotos en " + _dir)
	print("LISTO · parte %d · fallos: %d" % [_parte, _fallos])
	quit(1 if _fallos > 0 else 0)


func _parte_1() -> void:
	for s in [[0, false, "hierba_dia"], [1, false, "piedra_dia"], [2, false, "tierra_dia"], [0, true, "hierba_noche"], [1, true, "piedra_noche"]]:
		_modo.poner_suelo(s[0])
		_modo.poner_noche(s[1])
		_modo.acercar(0)
		await _seg(0.45)
		_guardar(await _foto(), "todas_%s" % s[2])
	_modo.poner_noche(false)
	for s in [[0, "hierba"], [1, "piedra"]]:
		_modo.poner_suelo(s[0])
		for c in Modo.COLUMNAS.size():
			_modo.acercar(c + 1)
			await _seg(0.3)
			_guardar(await _foto(), "col%d_%s" % [c + 1, s[1]])

	# ---- la jugadora encima ----
	_modo.poner_suelo(0)
	_modo.acercar(0)
	_modo.poner_jugadora(1)
	await _seg(0.35)
	_guardar(await _foto(), "jugadora_fuego")
	await _piernas()
	for c in [3, 5]:
		_modo.acercar(c)
		_modo.poner_jugadora(2)
		await _seg(0.35)
		_guardar(await _foto(), "jugadora_agua_col%d" % c)
	_modo.poner_jugadora(1)
	await _seg(0.35)
	_guardar(await _foto(), "jugadora_fuego_col5")
	_modo.poner_jugadora(0)
	_modo.acercar(0)


func _parte_2() -> void:
	_modo.poner_suelo(0)
	_modo.acercar(0)

	# ---- la activación ----
	await _activacion(false, [0.05, 0.15, 0.3, 0.5], "activa")
	await _activacion(true, [0.15], "explota")
	await _reposo_y_retirada()
	await _pilar_sobre_d()
	# ---- color del fuego y paredes, sobre piedra ----
	_modo.poner_suelo(1)
	_modo.acercar(0)
	await _amarillo()
	await _pared()


func _fugas_variantes() -> void:
	var soporte := Node3D.new()
	_lab.add_child(soporte)
	var lado: float = Modo.lado_juego()
	for modo in ["activar", "apagar"]:
		var lista: Array = []
		for el in Variantes.ELEMENTOS:
			for v in Variantes.VERSIONES:
				var n: Node3D = Variantes.crear(el, v, lado)          # antes de add_child, como en el juego
				soporte.add_child(n)
				n.position = Vector3(0.0, Variantes.ALTO_ORIGEN, 0.0)
				lista.append([el, v, n])
		await _seg(0.35)
		for t in lista:
			if modo == "activar":
				Variantes.activar(t[2], lado)
			else:
				Variantes.apagar(t[2])
		await _seg(0.85)
		for t in lista:
			_comprueba("%s %s: se crea, %s y se libera sola" % [t[0], t[1], "se activa" if modo == "activar" else "se apaga"], not is_instance_valid(t[2]))
		_comprueba("%s: no quedan nodos en el soporte (%d)" % [modo, soporte.get_child_count()], soporte.get_child_count() == 0)
	soporte.queue_free()
	await _seg(0.1)


func _activacion(con_explosion: bool, tiempos: Array, nombre: String) -> void:
	_modo.plantar()
	await _seg(0.5)
	var fotos: Array = []
	_modo.disparar(con_explosion)
	var t0: int = Time.get_ticks_usec()
	for t in tiempos:
		while float(Time.get_ticks_usec() - t0) / 1.0e6 < float(t):
			await process_frame
		fotos.append(await _foto())
	for i in tiempos.size():
		_guardar(fotos[i], "%s_%03d" % [nombre, int(float(tiempos[i]) * 100.0)])
	await _seg(1.6)


## Varias fotos seguidas de la columna D en reposo (que las llamas y las ondas se muevan), de noche, su retirada al caducar y su disparo de cerca.
func _reposo_y_retirada() -> void:
	_limpiar_efectos()
	for s in [[0, "hierba"], [1, "piedra"]]:
		_modo.poner_suelo(s[0])
		_modo.plantar()
		_modo.acercar(5)
		await _seg(0.6)
		for i in 3:
			_guardar(await _foto(), "d_reposo_%s_%d" % [s[1], i + 1])
			await _seg(0.23)
	_modo.poner_suelo(0)
	_modo.poner_noche(true)
	await _seg(0.4)
	_guardar(await _foto(), "d_noche")
	_modo.poner_noche(false)
	for caso in [["caduca", [0.12, 0.28]], ["activa", [0.08, 0.18, 0.32]]]:
		_modo.plantar()
		await _seg(0.5)
		if caso[0] == "caduca":
			_modo.caducar()
		else:
			_modo.disparar(false)
		var t0: int = Time.get_ticks_usec()
		var fotos: Array = []
		for t in caso[1]:
			while float(Time.get_ticks_usec() - t0) / 1.0e6 < float(t):
				await process_frame
			fotos.append([t, await _foto()])
		for f in fotos:
			_guardar(f[1], "d_%s_%03d" % [caso[0], int(float(f[0]) * 100.0)])
		await _seg(1.6)
	_modo.acercar(0)


## La D como pie de columna: el PILAR oficial de fuego y el de agua (tamaño de la figura 2 de FIGURAS_PARAM del lab) sobre sus casillas,
## y al lado el mismo pilar sin casilla, para comparar. De izquierda a derecha: fuego sobre D · fuego solo · agua sobre D · agua sola.
func _pilar_sobre_d() -> void:
	_limpiar_efectos()
	var letreros: Array = _modo.find_children("*", "Label3D", false, false)
	for l in letreros:
		(l as Label3D).visible = false
	for s in [[0, "pilar_sobre_d"], [1, "pilar_sobre_d_piedra"]]:
		_modo.poner_suelo(s[0])
		_modo.plantar()
		_ver(func(t: Dictionary) -> bool: return int(t["col"]) == 4)
		var pilares: Array = []
		for t in _modo.trampas:
			if int(t["col"]) != 4:
				continue
			var agua: bool = t["elemento"] == "agua"
			var x: float = 1.7 if agua else -5.1
			(t["nodo"] as Node3D).global_position = Vector3(x, Variantes.ALTO_ORIGEN, 0.2)
			for k in 2:
				var e: Node3D = AguaToy.new() if agua else FuegoToy.new()
				e.call("definir", 2, 0.5, 4.0, 0.5, false)
				_modo.efectos.add_child(e)
				e.global_position = Vector3(x + 3.4 * float(k), 0.0, 0.2)
				e.call("lanzar", -1.0)
				pilares.append(e)
		var cam: Camera3D = root.get_camera_3d()
		var el: float = deg_to_rad(30.0)
		cam.size = 8.0
		cam.global_position = Vector3(0.0, 1.7, 0.2) + Vector3(0.0, sin(el), cos(el)) * 20.0
		cam.look_at(Vector3(0.0, 1.7, 0.2), Vector3.UP)
		await _seg(1.8)
		_guardar(await _foto(), s[1])
		for e in pilares:
			(e as Node).queue_free()
		await _seg(0.3)
	for l in letreros:
		(l as Label3D).visible = true
	_modo.acercar(0)
	_modo.poner_suelo(0)


## Oculta las trampas que no cumplan `filtro`.
func _ver(filtro: Callable) -> void:
	for t in _modo.trampas:
		if is_instance_valid(t["nodo"]):
			(t["nodo"] as Node3D).visible = filtro.call(t)


func _zona(elemento: String, col: int) -> Rect2i:
	var cam: Camera3D = root.get_camera_3d()
	var p: Vector3 = _modo.posicion(elemento, col)
	var m: float = Modo.lado_juego() * 0.56
	var r := Rect2(cam.unproject_position(p + Vector3(-m, 0, -m)), Vector2.ZERO)
	r = r.expand(cam.unproject_position(p + Vector3(m, 0, m)))
	r = r.expand(cam.unproject_position(p + Vector3(0, 0.6, -m)))
	return Rect2i(r).intersection(Rect2i(Vector2i.ZERO, TAM))


## [píxeles que cambian, de ellos amarillos (matiz 40°–70°, saturación > 0,35)]
func _cuenta(con: Image, sin: Image, zona: Rect2i) -> Array:
	var n: int = 0
	var amarillos: int = 0
	var limite: int = 0                  ## matiz 34°–40°: ni rojo-naranja ni amarillo
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			var c: Color = con.get_pixel(x, y)
			var s: Color = sin.get_pixel(x, y)
			if absf(c.r - s.r) + absf(c.g - s.g) + absf(c.b - s.b) < 0.05:
				continue
			n += 1
			var h: float = c.h * 360.0
			if h >= 40.0 and h <= 70.0 and c.s > 0.35 and c.v > 0.2:
				amarillos += 1
			elif h > 34.0 and h < 40.0 and c.s > 0.35 and c.v > 0.5:
				limite += 1
	return [n, amarillos, limite]


func _amarillo() -> void:
	_limpiar_efectos()
	_modo.plantar()
	_ver(func(_t: Dictionary) -> bool: return false)
	await _seg(0.4)
	var vacio: Image = await _foto()
	_ver(func(t: Dictionary) -> bool: return t["elemento"] == "fuego")
	await _seg(0.2)
	var fotos: Array = []
	for i in 3:                                  # tres momentos (respira, onda)
		fotos.append(await _foto())
		await _seg(0.55)
	_guardar(fotos[0], "fuego_solo_piedra")
	for i in [0.06, 0.2]:
		_limpiar_efectos()
		_modo.plantar()
		_ver(func(t: Dictionary) -> bool: return t["elemento"] == "fuego")
		await _seg(0.4)
		_modo.disparar(false)
		await _seg(i)
		fotos.append(await _foto())
	for c in Modo.COLUMNAS.size():
		var zona: Rect2i = _zona("fuego", c)
		var n: int = 0
		var am: int = 0
		var lim: int = 0
		for f in fotos:
			var r: Array = _cuenta(f, vacio, zona)
			n += int(r[0])
			am += int(r[1])
			lim += int(r[2])
		var pct: float = 100.0 * float(am) / maxf(float(n), 1.0)
		var texto: String = "amarillo fuego %s: %.2f %% de %d píxeles cambiados" % [Modo.COLUMNAS[c], pct, n] + " · matiz 34°–40° claro: %.2f %%" % (100.0 * float(lim) / maxf(float(n), 1.0))
		if c == 0:
			print("INFO  " + texto)              # la actual es la del juego: solo como referencia
		else:
			_comprueba(texto + " (< 2 %)", pct < 2.0 and n > 500)
	await _seg(1.6)


## Las piernas de la jugadora no se tiñen: de los píxeles que SON de ella (foto sin trampa con ella frente a sin ella), cuántos cambian al poner la trampa.
func _piernas() -> void:
	_limpiar_efectos()
	_modo.poner_suelo(1)
	_ver(func(_t: Dictionary) -> bool: return false)
	_modo.poner_jugadora(0)
	# Sin su sombra, que es suelo (y sí se pinta): así «lo que cambia al ponerla» es solo su cuerpo.
	var sombras: Dictionary = {}
	for g in (_lab.get("_pj") as Node3D).find_children("*", "GeometryInstance3D", true, false):
		sombras[g] = (g as GeometryInstance3D).cast_shadow
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sin la mancha de contacto y sin animarse: que entre las fotos solo cambie la trampa.
	var pj: Node = _lab.get("_pj")
	pj.call("apagar_sombra")
	var anim: AnimationPlayer = pj.get("_ap")
	if anim != null:
		anim.speed_scale = 0.0
	await _seg(0.4)
	var sin_ella: Image = await _foto()
	_modo.poner_jugadora(1)
	await _seg(0.4)
	var con_ella: Image = await _foto()
	_ver(func(t: Dictionary) -> bool: return int(t["col"]) > 0)
	await _seg(0.2)
	var con_trampa: Image = await _foto()
	var cam: Camera3D = root.get_camera_3d()
	var pie: Vector3 = (_lab.get("_pj") as Node3D).global_position
	var r := Rect2i(Rect2(cam.unproject_position(pie + Vector3(-0.2, 0.34, 0)), Vector2.ZERO).expand(cam.unproject_position(pie + Vector3(0.2, 0.06, 0))))
	var de_ella: int = 0
	var tocados: int = 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if _distinto(con_ella.get_pixel(x, y), sin_ella.get_pixel(x, y), 0.3):          # 0,3: deja fuera su sombra falsa (mancha suave)
				de_ella += 1
				if _distinto(con_trampa.get_pixel(x, y), con_ella.get_pixel(x, y)):
					tocados += 1
	var pct: float = 100.0 * float(tocados) / maxf(float(de_ella), 1.0)
	for g in sombras:
		(g as GeometryInstance3D).cast_shadow = sombras[g]
	if anim != null:
		anim.speed_scale = 1.0
	if pj.get("_sombra") != null:
		(pj.get("_sombra") as Node3D).visible = true
	_comprueba("las piernas de la jugadora no se tiñen (%.1f %% de %d píxeles de piernas)" % [pct, de_ella], de_ella > 50 and pct < 10.0)
	_modo.poner_suelo(0)
	_ver(func(_t: Dictionary) -> bool: return true)


func _distinto(a: Color, b: Color, umbral: float = 0.05) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) >= umbral


## Un muro en la casilla de delante no se tiñe (ni se ve la trampa a través).
func _pared() -> void:
	_limpiar_efectos()
	_modo.plantar()
	var muros: Array = []
	for el in ["fuego", "agua"]:
		for c in [1, 2, 3, 4]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(1.4, 0.9, 0.3)
			mi.mesh = bm
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.5, 0.42, 0.34)
			mi.material_override = m
			_modo.add_child(mi)
			var p: Vector3 = _modo.posicion(el, c)
			mi.global_position = Vector3(p.x, 0.45, p.z + Terreno3D.casilla * 0.5 + 0.15)
			muros.append(mi)
	_ver(func(_t: Dictionary) -> bool: return false)
	await _seg(0.4)
	var vacio: Image = await _foto()
	# Las chispas sueltas que vuelan por delante de un muro tienen profundidad de verdad: aquí se mide lo que se PINTA.
	for t in _modo.trampas:
		var ch: Node = (t["nodo"] as Node).get_node_or_null("Chispas")
		if ch != null:
			(ch as Node3D).visible = false
	_ver(func(t: Dictionary) -> bool: return int(t["col"]) > 0)
	await _seg(0.4)
	var con: Image = await _foto()
	_guardar(con, "pared_delante")
	var cam: Camera3D = root.get_camera_3d()
	var tocados: int = 0
	for mi in muros:
		var cara: Vector3 = (mi as Node3D).global_position + Vector3(0.0, 0.0, 0.15)
		var r := Rect2(cam.unproject_position(cara + Vector3(-0.66, 0.4, 0)), Vector2.ZERO).expand(cam.unproject_position(cara + Vector3(0.66, -0.42, 0)))
		tocados += int(_cuenta(con, vacio, Rect2i(r).grow(-2))[0])
	_comprueba("los muros de delante no se tiñen (%d píxeles cambiados)" % tocados, tocados < 20)
	for mi in muros:
		mi.queue_free()


func _limpiar_efectos() -> void:
	for h in _modo.efectos.get_children():
		h.queue_free()


func _sin_rotulos() -> void:
	for c in root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false


func _comprueba(texto: String, ok: bool) -> void:
	if not ok:
		_fallos += 1
	print(("OK    " if ok else "FALLO ") + texto)


func _seg(s: float) -> void:
	await create_timer(s).timeout


func _foto() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()


func _guardar(img: Image, nombre: String) -> void:
	img.save_png(_dir.path_join(nombre + ".png"))

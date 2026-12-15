extends "res://herramientas/escenario_base.gd"
## 7/12 (MS-322): fotos de la respuesta al paso: polvo tenue en camino/tierra seca y gotas bajas en suelo mojado.
##   godot --path . --script res://herramientas/captura_pasos.gd -- <carpeta>
## Con --headless guarda solo CSV. Tras la carpeta, --distancia vuelve al sistema
## anterior y --sin-enlace conserva los impactos sin alinear la zancada.
## Escena Bosque 01 v01. La jugadora anda y corre por un camino seco y, después, por el mismo camino con las casillas «mojadas». De cada toma, la
## pantalla entera y un recorte ampliado (×2) alrededor de los pies. Termina con «FALLOS: n».
const RUTA_V01: String = "res://escenas/PruebaBosque01_v01.tscn"

var _dir: String = ""
var _traza: FileAccess
var _tramo := ""
var _apoyos := 0

func _anotar(lado: int, punto: Vector3, correr: bool, sonido: String) -> void:
	var j := jugador as Jugador3D
	var a := j.pj._arbol
	if lado != 0:
		_apoyos += 1
	_traza.store_line(",".join([_tramo, Engine.get_process_frames(), reloj.t, j.pj.id, a.estado_real(),
			a.clip_actual(), a.posicion(), a.largo(), j.position.x, j.position.z, lado, punto.x, punto.z, int(correr), sonido]))
	_traza.flush()


func _foto(nombre: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(nombre + ".png"))
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	if cam != null:
		var p: Vector2 = cam.unproject_position(jugador.position + Vector3(0.0, 0.3, 0.0))
		var r := Rect2i(int(p.x) - 180, int(p.y) - 130, 360, 220)
		r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		if r.size.x > 10 and r.size.y > 10:
			var rec: Image = img.get_region(r)
			rec.resize(r.size.x * 2, r.size.y * 2, Image.INTERPOLATE_NEAREST)
			rec.save_png(_dir.path_join(nombre + "_pies.png"))
	print("captura: ", nombre)


## Una tira recta de `n` casillas de camino (o tierra) secas, sin agua al lado. Devuelve [inicio, dirección] o [].
func _tira(n: int) -> Array:
	var lado: int = Terreno3D.lado_del_mapa()
	for tipo in [1, 2]:
		for y in range(2, lado - 2):
			for x in range(2, lado - 2):
				for d in [Vector2i(1, 0), Vector2i(0, 1)]:
					var vale: bool = true
					for i in range(n):
						var c: Vector2i = Vector2i(x, y) + d * i
						if not Terreno3D.en_mapa(c) or Terreno3D.letra_de(c) in ["#", "b"] or Terreno3D.es_agua(c) or int(maqueta.call("_tipo_suelo", c)) != tipo \
								or Caminar3D.humedad_pie(Terreno3D.centro_de(c, 0.0)) != 0 or not Terreno3D.pisable(c, 0, false, 9, false):
							vale = false
							break
					if vale:
						return [Vector2i(x, y), d]
	return []


## Espera a que la jugadora se aleje 1,5 casillas de `ini` (ya en marcha de verdad, tras las medidas de `mover_hacia`) y saca tres fotos seguidas.
func _fotos_en_marcha(nombre: String, ini: Vector2i) -> void:
	var c0: Vector3 = Terreno3D.centro_de(ini, 0.0)
	var t0: int = Time.get_ticks_msec()
	while Vector2(jugador.position.x - c0.x, jugador.position.z - c0.z).length() < 1.5 * Terreno3D.casilla and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	for i in range(3):
		await _foto("%s_%d" % [nombre, i + 1])
		await avanzar(4)


## Anda (o corre) por la tira y saca tres fotos seguidas a mitad de camino.
func _marcha(ini: Vector2i, d: Vector2i, correr: bool, nombre: String) -> void:
	_tramo = nombre
	_apoyos = 0
	colocar_jugador(ini)
	await avanzar_s(0.6)
	var dest: Vector2i = ini + d * 5
	if correr:
		Input.action_press("correr")
	if DisplayServer.get_name() != "headless":
		_fotos_en_marcha(nombre, ini)              # sin await: saca las fotos mientras anda
	await mover_hacia(dest, 8.0, 0.4)
	Input.action_release("correr")
	await avanzar_s(0.5)
	if jugador.pasos_por_fase:
		_ok(nombre + " usa apoyos del esqueleto", _apoyos > 0, str(_apoyos))
	_ok("%s: la jugadora avanzó por la tira" % nombre, celda_jugador() != ini, "de %s a %s (meta %s)" % [ini, celda_jugador(), dest])


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ProjectSettings.globalize_path("user://captura_pasos")
	DirAccess.make_dir_recursive_absolute(_dir)
	root.get_window().size = Vector2i(1280, 720)
	Sensacion3D.ACTIVA = true
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_V01, false)
	if maqueta == null or jugador == null:
		_ok("carga la escena", false)
		return
	jugador.pasos_por_fase = not a.has("--distancia")
	jugador.pj.enlazar_zancada = jugador.pasos_por_fase and not a.has("--sin-enlace")
	_traza = FileAccess.open(_dir.path_join("pisadas.csv"), FileAccess.WRITE)
	_traza.store_line("tramo,frame,t,modelo,estado,clip,posicion,largo,x,z,lado,pie_x,pie_z,correr,sonido")
	jugador.pisada.connect(_anotar)
	for n in maqueta.find_children("*", "", true, false):
		if n is Combate3D:
			n.queue_free()                       # sin enemigos: solo los pasos
	await avanzar_s(2.0)
	var t: Array = _tira(7)
	_ok("hay una tira de 7 casillas de camino/tierra secas", not t.is_empty())
	if t.is_empty():
		return
	var ini: Vector2i = t[0]
	var d: Vector2i = t[1]
	print("tira: ", ini, " dir ", d, " tipo ", int(maqueta.call("_tipo_suelo", ini)))
	var p0: int = int(Caminar3D.cuenta["polvo_paso"])
	await _marcha(ini, d, false, "pasos_1_seco_andando")
	await _marcha(ini, d, true, "pasos_2_seco_corriendo")
	_ok("en seco hay polvo de paso", int(Caminar3D.cuenta["polvo_paso"]) > p0, str(int(Caminar3D.cuenta["polvo_paso"]) - p0))
	# Mojado: las mismas casillas con el estado «mojada» (y las vecinas, para que el suelo se vea oscuro alrededor).
	for i in range(-1, 8):
		for l in [-1, 0, 1]:
			var c: Vector2i = ini + d * i + Vector2i(d.y, d.x) * l
			if Terreno3D.en_mapa(c):
				Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, true, 1.0, 120.0)
	await avanzar_s(0.5)
	var s0: int = int(Caminar3D.cuenta["salpica_paso"])
	p0 = int(Caminar3D.cuenta["polvo_paso"])
	await _marcha(ini, d, false, "pasos_3_mojado_andando")
	await _marcha(ini, d, true, "pasos_4_mojado_corriendo")
	_ok("en mojado salpica y no hay polvo", int(Caminar3D.cuenta["salpica_paso"]) > s0 and int(Caminar3D.cuenta["polvo_paso"]) == p0,
			"salpica %d polvo %d" % [int(Caminar3D.cuenta["salpica_paso"]) - s0, int(Caminar3D.cuenta["polvo_paso"]) - p0])

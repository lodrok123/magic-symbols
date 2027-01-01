extends "res://herramientas/escenario_base.gd"
## Fotos y coste de los muros nuevos de la cueva (laboratorios/SalaPiezasCueva.tscn, que es la escena de la ruta), en los dos modos. Necesita ventana:
##   powershell -File tools\gd_claude.ps1 captura_piezas_cueva -Ventana [-Extra "vista=sala_06"]
## Opciones tras `--`: `vista=<trozo de nombre>` (se puede repetir) saca solo esas vistas; `coste` mide la gráfica; `base` mide la memoria de vídeo y
## lo que tarda en montarse TerrafinaC sin los muros. Sin `vista=` ni `coste`, saca todas las vistas.
## `rompibles`: los dos muros que se rompen (enteros, a medio golpear, rompiéndose y rotos) y las puertas y la reja (muro_*.jpg, puerta_*.jpg).
## `puertas [solo=<nombre>]`: las puertas y la reja, cerradas, abiertas y a medio abrir, de frente y ±40° desde los dos lados (puertas_*.jpg).
## `relleno`: cuánta pantalla ocupa el relleno liso (CierrePuerta_, ArcoPuerta_, CierreMuro_) en las vistas de la partida; no guarda fotos.
## `andar [sufijo=antes]` saca las tiras de la jugadora andando (andar_*.jpg) y de la cámara girando (andar_girar_*.jpg), con los muros nuevos.
## Salida en output/cueva_vestida/: <vista>_ahora.jpg, <vista>_nuevos.jpg y <vista>_hoja.jpg (antes | nuevos).

const DIR := "res://output/cueva_vestida/"
## Las salas que además se miran con la cámara girada media vuelta.
const GIRADAS: Array = [0, 9, 17, 20]
## Salas en las que se mide la gráfica.
const COSTE: Array = [0, 2, 6, 9, 17, 20]

var pz: Node = null        ## el comparador
var muros: Node = null
var _solo: Array = []


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1440, 810)
	LuzTitila3D.activo = false
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("vista="):
			_solo.append(a.trim_prefix("vista="))
	Flags.nuevo()
	Estado.nuevo()
	if args.has("base"):
		var t0: int = Time.get_ticks_msec()
		var escena: Node = (load("res://escenas/TerrafinaC.tscn") as PackedScene).instantiate()
		escena.get_node("MurosPiezas").activo = false
		root.add_child(escena)
		var lab: Node = escena.get_node("Pasadizo")
		while not lab.lab_listo:
			await process_frame
		for i in 3:
			await process_frame
		print("CARGA sin muros: %d ms" % (Time.get_ticks_msec() - t0))
		for i in 60:
			await process_frame
		print("MEMORIA sin muros: vídeo %.1f MB, texturas %.1f MB" % [_mb(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), _mb(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)])
		_ok("medida la base", true)
		return
	var t1: int = Time.get_ticks_msec()
	await cargar("res://laboratorios/SalaPiezasCueva.tscn", false)
	pz = maqueta.get_node("PiezasCueva")
	muros = maqueta.get_node("MurosPiezas")
	for i in 4000:
		if pz.listo:
			break
		await process_frame
	_ok("la sala está montada", pz.listo)
	if not pz.listo:
		return
	print("CARGA con muros: %d ms (montaje %d ms)" % [Time.get_ticks_msec() - t1, muros.ms_montaje])
	for n in get_nodes_in_group("combate3d"):
		n.quieto = true
	await avanzar(30)
	print("MEMORIA con muros: vídeo %.1f MB, texturas %.1f MB" % [_mb(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), _mb(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)])
	_ocultar_ui(root)
	if args.has("rompibles"):
		await _rompibles()
		return
	if args.has("relleno"):
		await _relleno()
		return
	if args.has("puertas"):
		await _puertas(args)
		return
	if args.has("andar"):
		await _andar(args)
		return
	if args.has("coste"):
		await _coste()
		if _solo.is_empty():
			return
	for i in pz.SALAS.size() - 1:
		await _sala(i)
	# Un paso de una casilla con muro al sur: la jugadora tiene que verse entera.
	if _toca("paso_muro_sur"):
		_poner_jugadora(Vector2i(17, 41))
		await avanzar(60)
		await _par("paso_muro_sur", root.get_camera_3d())
	# Forzado: sin hundir, un muro tapa a la jugadora y se tiene que abrir el hueco de la oclusión.
	if _toca("tapada"):
		for m in muros.materiales():
			m.set_shader_parameter("hundir_escala", 0.0)
		for par in [["tapada_paso", Vector2i(17, 41)], ["tapada_galeria", Vector2i(25, 42)], ["tapada_braseros", Vector2i(30, 24)]]:
			_poner_jugadora(par[1])
			await avanzar(90)
			await _par(par[0], root.get_camera_3d())
		for m in muros.materiales():
			m.set_shader_parameter("hundir_escala", 1.0)
	# General de todo el mapa, desde arriba.
	var juego: Camera3D = root.get_camera_3d()
	var cam := Camera3D.new()
	root.add_child(cam)
	var S: float = Terreno3D.casilla
	if _toca("general") or _toca("zona"):
		for m in muros.materiales():
			m.set_shader_parameter("hundir_escala", 0.0)
		cam.far = 600.0
		cam.environment = _sin_niebla(juego)
		for v in [["general", Vector2(41.5, 27.0), 150.0], ["zona_oeste", Vector2(17.0, 38.0), 62.0], ["zona_centro", Vector2(42.0, 24.0), 62.0], ["zona_este", Vector2(67.0, 12.0), 60.0]]:
			if not _toca(v[0]):
				continue
			cam.fov = 40.0
			cam.global_position = Vector3(v[1].x * S, Terreno3D.alto_suelo + v[2], v[1].y * S + v[2] * 0.45)
			cam.look_at(Vector3(v[1].x * S, Terreno3D.alto_suelo, v[1].y * S))
			cam.current = true
			await avanzar(8)
			await _par(v[0], cam)
		for m in muros.materiales():
			m.set_shader_parameter("hundir_escala", 1.0)
	juego.current = true
	# La arena, lo último: su presentación se queda con la cámara.
	await _sala(pz.SALAS.size() - 1)
	if _toca("arena_presentacion"):
		_poner_jugadora(Vector2i(73, 8))
		await avanzar(360)
		await _par("arena_presentacion", root.get_camera_3d())


## Los muros que se rompen, desde los dos lados y girando ±40°: [nombre, casilla del muro, casilla de la jugadora al sur, al norte].
const ROTOS: Array = [
	["muro_cats8", Vector2i(21, 23), Vector2i(21, 25), Vector2i(21, 22)],
	["muro_cats3", Vector2i(5, 25), Vector2i(5, 26), Vector2i(5, 24)],
]
const PUERTAS: Array = [["puerta_1", Vector2i(18, 41)], ["puerta_3", Vector2i(48, 25)], ["reja_cats10", Vector2i(40, 21)]]
## [nombre, dónde está la jugadora (0 sur, 1 norte), giro de la cámara].
const MIRADAS: Array = [["sur", 0, 0.0], ["sur_izq", 0, -40.0], ["sur_der", 0, 40.0], ["norte", 1, 180.0], ["norte_izq", 1, 140.0], ["norte_der", 1, 220.0]]


func _rompibles() -> void:
	pz.poner(true)
	for d in PUERTAS:
		_girar(0.0)
		_poner_jugadora(d[1])
		await avanzar(60)
		_rejilla([await _foto()], 1, d[0])
	for r in ROTOS:
		var muro: Node3D = null
		for n in get_nodes_in_group("muro_agrietado3d"):
			if n.celda == r[1]:
				muro = n
		_ok("está " + String(r[0]), muro != null)
		if muro == null:
			continue
		for m in MIRADAS:
			_girar(0.0)
			_poner_jugadora(r[2 + int(m[1])])
			_girar(fposmod(m[2], 360.0))
			await avanzar(50)
			await _par("%s_%s" % [r[0], m[0]], root.get_camera_3d())
		_girar(0.0)
		_poner_jugadora(r[2])
		await avanzar(50)
		muro.recibidos = maxi(1, muro.golpes / 2)
		muro._agrietar(float(muro.recibidos) / float(muro.golpes))
		await avanzar(20)
		_rejilla([await _foto()], 1, "%s_golpeado" % r[0])
		muro.romper({"por": "otro"})
		var fotos: Array = []
		for i in 4:
			await avanzar(5)
			fotos.append(await _foto())
		_rejilla(fotos, 2, "%s_rompiendose" % r[0])
		await avanzar(120)
		for m in MIRADAS:
			_girar(0.0)
			_poner_jugadora(r[2 + int(m[1])])
			_girar(fposmod(m[2], 360.0))
			await avanzar(50)
			_rejilla([await _foto()], 1, "%s_roto_%s" % [r[0], m[0]])
		_girar(0.0)
		_poner_jugadora(r[1])
		await avanzar(50)
		_rejilla([await _foto()], 1, "%s_roto_dentro" % r[0])


## Cada puerta con roca a los lados: una hoja con las tres miradas de cada lado (arriba un lado, abajo el otro), cerrada y abierta, y una a medio abrir.
func _puertas(args: PackedStringArray) -> void:
	pz.poner(true)
	var solo: String = ""
	for a in args:
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=")
	# De cerca y a la altura de la jugadora, con cámara propia; la de la arena solo así (ir hasta ella dispara la presentación o saca del nivel).
	var juego: Camera3D = root.get_camera_3d()
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 45.0
	var S: float = Terreno3D.casilla
	for c in [Vector2i(19, 41), Vector2i(49, 25), Vector2i(40, 20), Vector2i(76, 2)]:
		var nombre: String = "jefe1_puerta" if c == Vector2i(76, 2) else ("reja_cats10" if c == Vector2i(40, 20) else ("puerta_1" if c == Vector2i(19, 41) else "puerta_3"))
		if solo != "" and not nombre.contains(solo):
			continue
		var ve: Vector3 = Vector3(1, 0, 0) if nombre.begins_with("puerta_") else Vector3(0, 0, -1)   # hacia dónde mira la cámara
		var de: Vector3 = Vector3((c.x + 0.5) * S, Terreno3D.alto_suelo, (c.y + 0.5) * S)
		var cerca: Array = []
		for giro in [-30.0, 0.0, 30.0]:
			cam.environment = _sin_niebla(juego)
			cam.global_position = de - ve.rotated(Vector3.UP, deg_to_rad(giro)) * 4.6 + Vector3(0, 3.0, 0)
			cam.look_at(de + Vector3(0, 0.9, 0))
			cam.current = true
			await avanzar(8)
			cerca.append(await _foto())
		_rejilla(cerca, 3, "puertas_cerca_%s" % nombre)
		# La misma mirada de frente a medio abrir y abierta.
		for d in muros.jambas_puertas:
			if d.celda != c:
				continue
			var tiras: Array = []
			cam.global_position = de - ve * 4.6 + Vector3(0, 3.0, 0)
			cam.look_at(de + Vector3(0, 0.9, 0))
			d.puerta.poner(true)
			for espera in [12, 70]:
				await avanzar(espera)
				tiras.append(await _foto())
			d.puerta.poner(false)
			await avanzar(70)
			_rejilla(tiras, 2, "puertas_cerca_abriendo_abierta_%s" % nombre)
	juego.current = true
	await avanzar(5)
	for d in muros.jambas_puertas:
		var nombre: String = String(d.puerta.name)
		if solo != "" and not nombre.contains(solo):
			continue
		var c: Vector2i = d.celda
		var e := Vector2i(1, 0) if absf((d.eje as Vector3).x) > 0.5 else Vector2i(0, 1)
		# [casilla de la jugadora, giro de frente]: en un paso de este a oeste, se mira a lo largo de él.
		var lados: Array = [[c - e, 270.0], [c + e, 90.0]] if e.x == 1 else [[c + e, 0.0], [c - e, 180.0]]
		if nombre == "jefe1_puerta":
			lados = [[c + e, 0.0]]                # al otro lado está la salida al bosque: solo desde la arena
		for estado in ["cerrada", "abriendo", "abierta"]:
			if estado == "abriendo":
				d.puerta.poner(true)
				await avanzar(12)
				_rejilla([await _foto()], 1, "puertas_%s_%s" % [nombre, estado])
				await avanzar(70)
				continue
			var fotos: Array = []
			for lado in lados:
				for giro in [-40.0, 0.0, 40.0]:
					_girar(0.0)
					_poner_jugadora(lado[0])
					_girar(fposmod(lado[1] + giro, 360.0))
					await avanzar(45)
					fotos.append(await _foto())
			_rejilla(fotos, 3, "puertas_%s_%s" % [nombre, estado])
		if nombre == "jefe1_puerta":
			# En pleno combate: la jugadora dentro de la arena, pasada la presentación, y el jefe peleando.
			d.puerta.poner(false)
			_girar(0.0)
			_poner_jugadora(Vector2i(76, 6))
			await avanzar(30 * 22)
			_rejilla([await _foto()], 1, "puertas_jefe1_puerta_combate")
	_girar(0.0)


## El % de pantalla que ocupa el relleno: la misma foto, quieta, con él pintado de un color plano y de otro; lo que cambia es él.
func _pct_relleno(prefijos: Array) -> float:
	var mallas: Array = muros.raiz.get_children().filter(func(n): return n is MeshInstance3D and prefijos.any(func(k): return String(n.name).begins_with(k)))
	var antes: Array = mallas.map(func(m): return m.material_override)
	_ocultar_ui(root)
	paused = true
	var fotos: Array = []
	for color in [Color(1, 0, 1), Color(0, 1, 0)]:
		var plano := StandardMaterial3D.new()
		plano.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		plano.disable_fog = true
		plano.albedo_color = color
		for m in mallas:
			m.material_override = plano
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		fotos.append(img)
	paused = false
	for i in mallas.size():
		mallas[i].material_override = antes[i]
	var a: PackedByteArray = fotos[0].get_data()
	var b: PackedByteArray = fotos[1].get_data()
	var n: int = 0
	for i in range(0, a.size(), 3):
		if absi(a[i] - b[i]) + absi(a[i + 1] - b[i + 1]) + absi(a[i + 2] - b[i + 2]) > 150:
			n += 1
	if n * 1000 > a.size() / 3:                  # por encima del 0,1 %: se guarda la foto, con el relleno en magenta, para ver dónde
		fotos[0].save_jpg(DIR + "relleno_%d.jpg" % Time.get_ticks_msec(), 0.9)
	return 100.0 * n / (a.size() / 3)


func _relleno() -> void:
	pz.poner(true)
	for d in muros.jambas_puertas:
		var c: Vector2i = d.celda
		var e := Vector2i(1, 0) if absf((d.eje as Vector3).x) > 0.5 else Vector2i(0, 1)
		var lados: Array = [[c - e, 270.0], [c + e, 90.0]] if e.x == 1 else [[c + e, 0.0], [c - e, 180.0]]
		if c == Vector2i(76, 2):
			lados = [[c + e, 0.0]]                    # al otro lado está la salida al bosque
		for estado in ["cerrada", "abierta"]:
			d.puerta.poner(estado == "abierta")
			await avanzar(90)
			var l := ""
			var peor: float = 0.0
			for lado in lados:
				for giro in [-40.0, 0.0, 40.0]:
					_girar(0.0)
					_poner_jugadora(lado[0])
					_girar(fposmod(lado[1] + giro, 360.0))
					await avanzar(45)
					var v: float = await _pct_relleno(["CierrePuerta_", "ArcoPuerta_"])
					peor = maxf(peor, v)
					l += " %.3f" % v
			print("RELLENO %s %s: peor %.3f %% ·%s" % [d.puerta.name, estado, peor, l])
		d.puerta.poner(false)
		await avanzar(60)
	for r in ROTOS:
		var muro: Node3D = null
		for n in get_nodes_in_group("muro_agrietado3d"):
			if n.celda == r[1]:
				muro = n
		for estado in ["entero", "roto"]:
			if estado == "roto":
				_girar(0.0)
				_poner_jugadora(r[2])
				muro.romper({"por": "otro"})
				await avanzar(120)
			var l := ""
			var peor: float = 0.0
			for m in MIRADAS:
				_girar(0.0)
				_poner_jugadora(r[2 + int(m[1])])
				_girar(fposmod(m[2], 360.0))
				await avanzar(45)
				var v: float = await _pct_relleno(["CierreMuro_"])
				peor = maxf(peor, v)
				l += " %.3f" % v
			print("RELLENO %s %s: peor %.3f %% ·%s" % [r[0], estado, peor, l])
	_girar(0.0)
	_ok("medido el relleno", muros.jambas_puertas.size() == 4)


## Recorridos de la opción `andar`: [nombre, desde (casilla), hasta (casilla)].
const RECORRIDOS: Array = [
	["galeria", Vector2i(27, 36), Vector2i(27, 42)],
	["pasillo_haz", Vector2i(20, 33), Vector2i(20, 30)],
	["paso_puerta", Vector2i(16, 41), Vector2i(19, 41)],
	["paso_braseros", Vector2i(33, 27), Vector2i(33, 23)],
]
const GIROS: Array = [
	["galeria", Vector2i(26, 40), 0.0, 180.0], ["cristal_este", Vector2i(55, 19), 0.0, 90.0], ["cristal_oeste", Vector2i(55, 19), 0.0, -90.0],
	["cristal_atras", Vector2i(55, 19), 90.0, 180.0], ["pasillo_haz", Vector2i(20, 31), 0.0, 180.0], ["tesoro", Vector2i(63, 16), 0.0, 180.0],
]
const FOTOS_ANDANDO: int = 8
const CADA_FOTOGRAMAS: int = 8              ## a 30 por segundo, 0,27 s


## La jugadora anda en línea recta a su velocidad, con la cámara siguiéndola como en la partida. Dos tiras por recorrido: ocho fotogramas
## seguidos (cada 0,27 s, en mitad del camino) y ocho repartidos por todo el camino.
func _andar(args: PackedStringArray) -> void:
	var sufijo: String = "despues"
	for a in args:
		if a.begins_with("sufijo="):
			sufijo = a.trim_prefix("sufijo=")
	pz.poner(true)
	var velocidad: float = float(jugador.get("_vel_andar")) if jugador.get("_vel_andar") != null else 1.12
	for r in RECORRIDOS:
		var a: Vector3 = Terreno3D.centro_de(r[1], Terreno3D.y_pies(r[1]))
		var b: Vector3 = Terreno3D.centro_de(r[2], Terreno3D.y_pies(r[2]))
		var total: int = int(ceil(a.distance_to(b) / velocidad * 30.0))
		for tira in [["", maxi(0, total / 2 - FOTOS_ANDANDO * CADA_FOTOGRAMAS / 2), CADA_FOTOGRAMAS], ["_largo", 0, maxi(1, total / (FOTOS_ANDANDO - 1))]]:
			_poner_jugadora(r[1])
			await avanzar(45)
			var fotos: Array = []
			var f: int = 0
			while fotos.size() < FOTOS_ANDANDO:
				var p: Vector3 = a.lerp(b, minf(1.0, float(f) / total))
				jugador.position = p
				maqueta._jugador.position = p
				maqueta._jugador.jugar("walk")
				await process_frame
				if f >= int(tira[1]) and (f - int(tira[1])) % int(tira[2]) == 0:
					fotos.append(await _foto())
				f += 1
			_rejilla(fotos, 4, "andar_%s%s_%s" % [r[0], tira[0], sufijo])
	# La cámara gira con la jugadora quieta: [nombre, casilla, del grado, al grado].
	for g in GIROS:
		var giros: Array = []
		_girar(g[2])
		_poner_jugadora(g[1])
		await avanzar(45)
		for i in 10:
			_girar(fposmod(lerpf(g[2], g[3], i / 9.0), 360.0))
			maqueta._camara_salto = true
			await avanzar(6)
			giros.append(await _foto())
		_girar(0.0)
		_rejilla(giros, 5, "andar_girar_%s_%s" % [g[0], sufijo])

func _foto() -> Image:
	_ocultar_ui(root)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(720, 405, Image.INTERPOLATE_LANCZOS)
	return img


func _rejilla(fotos: Array, columnas: int, nombre: String) -> void:
	var filas: int = (fotos.size() + columnas - 1) / columnas
	var hoja := Image.create(columnas * 726 - 6, filas * 411 - 6, false, Image.FORMAT_RGB8)
	hoja.fill(Color.WHITE)
	for i in fotos.size():
		hoja.blit_rect(fotos[i], Rect2i(Vector2i.ZERO, fotos[i].get_size()), Vector2i((i % columnas) * 726, (i / columnas) * 411))
	hoja.save_jpg(DIR + nombre + ".jpg", 0.9)
	_ok("tira " + nombre, true)


func _sala(i: int) -> void:
	var nombre: String = "sala_%02d" % i
	if _toca(nombre):
		pz.ir(i)
		_poner_jugadora(pz.SALAS[i][1])
		await avanzar(50)
		await _par(nombre, root.get_camera_3d())
	if i in GIRADAS and _toca(nombre + "_girada"):
		_poner_jugadora(pz.SALAS[i][1])
		_girar(180.0)
		await avanzar(60)
		await _par(nombre + "_girada", root.get_camera_3d())
		_girar(0.0)
		await avanzar(40)


func _toca(nombre: String) -> bool:
	if _solo.is_empty():
		return true
	return _solo.any(func(k): return nombre == k or (k.ends_with("*") and nombre.begins_with(k.trim_suffix("*"))))


## Para las vistas desde lejos: el mismo ambiente de la cueva sin niebla (a 150 u la niebla lo tapa todo).
func _sin_niebla(juego: Camera3D) -> Environment:
	var e: Environment = juego.environment if juego.environment != null else root.world_3d.environment
	if e == null:
		e = maqueta.get("_env")
	var copia: Environment = e.duplicate()
	copia.fog_enabled = false
	copia.volumetric_fog_enabled = false
	copia.ambient_light_energy *= 1.6
	return copia


func _par(nombre: String, cam: Camera3D) -> void:
	var fotos: Array = []
	paused = true                                   # las dos fotos, en el mismo instante: misma cámara y mismo momento del jefe
	for modo in [false, true]:
		pz.poner(modo)
		await avanzar(8)
		_ocultar_ui(root)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg(DIR + nombre + ("_nuevos" if modo else "_ahora") + ".jpg", 0.93)
		fotos.append(img)
	paused = false
	var hoja := Image.create(fotos[0].get_width() * 2 + 12, fotos[0].get_height(), false, Image.FORMAT_RGB8)
	hoja.fill(Color.WHITE)
	hoja.blit_rect(fotos[0], Rect2i(Vector2i.ZERO, fotos[0].get_size()), Vector2i.ZERO)
	hoja.blit_rect(fotos[1], Rect2i(Vector2i.ZERO, fotos[1].get_size()), Vector2i(fotos[0].get_width() + 12, 0))
	hoja.save_jpg(DIR + nombre + "_hoja.jpg", 0.9)
	_ok("foto " + nombre, true)


func _coste() -> void:
	var rid: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for i in COSTE:
		pz.ir(i)
		_poner_jugadora(pz.SALAS[i][1])
		await avanzar(60)
		for modo in [false, true, false, true]:
			pz.poner(modo)
			await avanzar(30)
			var suma := 0.0
			for k in 120:
				await process_frame
				suma += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			print("COSTE %-30s %s: GPU %.2f ms · %d triángulos · %d llamadas" % [pz.SALAS[i][0], "nuevos" if modo else "antes ", suma / 120.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		_ok("medida " + String(pz.SALAS[i][0]), true)


func _girar(grados: float) -> void:
	for n in [maqueta] + maqueta.find_children("*", "", true, false):
		if "_giro_cam" in n:
			n.set("_giro_cam", grados)
			n.set("_yaw_vista", grados)


func _poner_jugadora(c: Vector2i) -> void:
	colocar_jugador(c)
	maqueta._jugador.position = jugador.position
	maqueta._camara_salto = true


func _mb(cual: int) -> float:
	return RenderingServer.get_rendering_info(cual) / 1048576.0


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)

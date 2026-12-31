extends "res://herramientas/escenario_base.gd"
## El valle de Giamonios (escenas/PrototipoTerraFinaValle.tscn): carga, pies sobre la geometría a todas las alturas, andar con las teclas
## desde la entrada sur hasta la plaza, los dos puentes, las dos terrazas, los dos corredores altos y la puerta de la ciudad; no se sale ni
## cae al río; los cuatro miradores (el titán en pantalla y sin nada delante; al salir, la cámara A tal cual); la presentación al cruzar el
## río, una sola vez; no se lanzan hechizos; se baja andando a la Mourindade, se aparece bajo su marco y se vuelve a subir, sin rebotar.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_valle
## Para comprobar que la prueba se entera cuando algo se rompe (tiene que FALLAR):
##   ... tools\gd_claude.ps1 prueba_terrafina_valle -Extra "--romper=suelo"      (o barrera, puente, mirador, presentacion, salida)
## No escribe en la partida de Pablo: la carpeta de guardado se desvía.

const ESCENA := "res://escenas/PrototipoTerraFinaValle.tscn"
const SinHechizos := preload("res://herramientas/sin_hechizos_comun.gd")
const Rayo := preload("res://herramientas/rayo_maqueta.gd")
const ESCALA := 1.0 / 2.2
const INICIO := Vector2(4.0, 17.75)
## 5 cm de juego: lo más que flotan o se hunden los pies.
const HOLGURA_PIES := 0.05
## (x, altura, z) de la maqueta: sitios llanos repartidos por todas las alturas.
const PIES: Array[Vector3] = [
	Vector3(-31.0, 10.17, -17.25), Vector3(21.5, -0.16, 23.25), Vector3(33.75, 9.08, -16.75), Vector3(-23.0, 0.37, 22.25),
	Vector3(0.0, 3.48, -7.5), Vector3(33.25, 8.31, 9.25), Vector3(-34.25, 7.17, 12.75), Vector3(1.5, 0.02, 15.25),
	Vector3(-19.0, 2.8, 2.0), Vector3(16.5, 3.51, 3.0), Vector3(15.5, 9.08, -16.5), Vector3(-13.25, 10.17, -15.5),
	Vector3(-33.75, 10.15, -1.0), Vector3(-24.0, 5.58, -10.25), Vector3(33.75, 10.09, -3.25), Vector3(-12.0, 0.0, 15.5),
	Vector3(24.0, 0.55, 11.25), Vector3(24.0, 6.41, -12.75), Vector3(-7.75, 3.47, 1.0), Vector3(-34.0, 11.64, -9.5),
	Vector3(4.0, 0.16, 23.0), Vector3(23.0, 2.81, 7.0), Vector3(-22.25, -0.54, 15.75),
]
## Recorrido a pie: cada tramo sale de donde acabó el anterior.
const RUTA: Array = [
	["de la entrada sur a la plaza alta", Vector2(4.0, 6.5)],
	["cruza el puente norte hacia poniente", Vector2(-13.0, 1.0)],
	["cruza el puente sur de vuelta", Vector2(-3.0, 16.0)],
	["llega delante de la puerta de la ciudad", Vector2(19.0, 15.0)],
	["sube a la terraza norte de levante", Vector2(21.0, -15.5)],
	["llega al corredor alto de levante", Vector2(33.5, -3.0)],
	["vuelve a la plaza", Vector2(4.0, 6.5)],
	["sube a la terraza norte de poniente", Vector2(-20.5, -15.5)],
	["llega al corredor alto de poniente", Vector2(-33.5, 0.0)],
]

var _romper := ""


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--romper="):
			_romper = a.substr(9)
	Engine.set_meta("lab_sin_raton", true)
	Partida.carpeta = "user://prueba_terrafina_valle/"
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1280, 720)
	Flags.i().poner("terrafina.valle.presentacion")      # se prueba aparte
	await cargar(ESCENA)
	if jugador == null:
		return
	jugador.vida = 9999.0

	var raiz := maqueta.find_child("Valle", true, false) as Node3D
	for parte: String in ["ValleAldea", "ValleNaturaleza", "ValleTitan", "ValleHorizonte"]:
		var nodo := raiz.find_child(parte, true, false) if raiz != null else null
		var piezas := 0
		if nodo != null:
			piezas = nodo.find_children("*", "MeshInstance3D", true, false).size() + nodo.find_children("*", "MultiMeshInstance3D", true, false).size()
		_ok("1 %s cuelga y tiene geometría" % parte, piezas > 20, "%d piezas" % piezas)
		var ruta := "res://arte/terra_fina_pueblo/valle_%s.scn" % parte.trim_prefix("Valle").to_lower()
		var megas := float(FileAccess.open(ruta, FileAccess.READ).get_length()) / 1048576.0
		_ok("1 %s pesa 90 MB o menos" % ruta.get_file(), megas <= 90.0, "%.1f MB" % megas)
	var escala := raiz.global_transform.basis.get_scale()
	_ok("1 el valle va a 1/2,2 y sin deformar", absf(escala.x - ESCALA) < 0.001 and absf(escala.x - escala.y) < 0.0001 and absf(escala.x - escala.z) < 0.0001, str(escala))
	_romper_algo(raiz)
	await avanzar(10)
	_ok("2 la jugadora empieza en la entrada sur", _en_maqueta().distance_to(INICIO) < 0.3, str(_en_maqueta()))

	await _pies(raiz)
	await _andar_el_valle()
	_contenido()
	await _empujar_bordes()
	await _miradores(raiz)
	await _presentacion()

	_poner(4.0, 10.0)
	await avanzar(10)
	await SinHechizos.comprobar(self)

	await _ciudad()


## `--romper=…`: estropea a propósito una cosa; la prueba tiene que fallar.
func _romper_algo(raiz: Node3D) -> void:
	match _romper:
		"suelo":
			(raiz.find_child("ValleAldea", true, false) as Node3D).visible = false
		"barrera":
			Terreno3D.jambas.clear()
		"puente":
			var p: Vector3 = maqueta.call("punto_maqueta", -8.0, 1.0)
			for dz in range(-6, 7):
				var c := Terreno3D.celda_de(p + Vector3(0.0, 0.0, dz * 0.2))
				Terreno3D.poner_letra(c, " ")
		"mirador":
			var muro := MeshInstance3D.new()
			var caja := BoxMesh.new()
			caja.size = Vector3(60.0, 30.0, 0.5)
			muro.mesh = caja
			muro.position = Vector3(-10.0, 25.0, -25.0)
			(raiz.find_child("ValleAldea", true, false) as Node3D).add_child(muro)
		"presentacion":
			(maqueta.get("miradores") as Node).set_process(false)
		"salida":
			maqueta.find_child("a_ciudad", true, false).free()
	if _romper != "":
		print("      ROTO A PROPÓSITO: ", _romper)


func _pies(raiz: Node3D) -> void:
	var rayo := Rayo.new(raiz)
	var mal: Array[String] = []
	var peor := 0.0
	for s in PIES:
		_poner(s.x, s.z)
		await avanzar(4)
		var pies := jugador.position.y
		var cota := (pies - (maqueta.get("origen") as Vector3).y) / ESCALA
		var golpe: Dictionary = rayo.primero(jugador.position + Vector3(0.0, 0.25, 0.0), jugador.position + Vector3(0.0, -0.7, 0.0))
		var dif := 99.0 if golpe.is_empty() else absf(pies - (golpe["punto"] as Vector3).y)
		peor = maxf(peor, dif)
		if dif > HOLGURA_PIES or absf(cota - s.y) > 0.15:
			mal.append("(%.1f, %.1f): cota %.2f (se esperaba %.2f), %.0f cm al suelo dibujado" % [s.x, s.z, cota, s.y, dif * 100.0])
	_ok("3 en %d puntos a todas las alturas los pies van sobre la geometría (±5 cm)" % PIES.size(), mal.is_empty() and PIES.size() >= 15, "peor %.1f cm %s" % [peor * 100.0, str(mal)])


func _andar_el_valle() -> void:
	_poner(INICIO.x, INICIO.y)
	await avanzar(5)
	for tramo: Array in RUTA:
		var destino: Vector2 = tramo[1]
		var ruta := _camino(_en_maqueta(), destino)
		if ruta.is_empty():
			_ok("4 " + tramo[0], false, "sin camino en la rejilla desde %s" % _en_maqueta())
		else:
			await _seguir(ruta)
			var h := (jugador.position.y - (maqueta.get("origen") as Vector3).y) / ESCALA
			_ok("4 " + tramo[0], _en_maqueta().distance_to(destino) < 0.6, "acaba en %s, cota %.2f m" % [_en_maqueta(), h])
		if _en_maqueta().distance_to(destino) >= 0.6:
			_poner(destino.x, destino.y)      # para que un tramo atascado no arrastre los siguientes
			await avanzar(5)


## Nodo de la rejilla más próximo a (x, z) de la maqueta que se pisa.
func _nodo(m: Vector2) -> Vector2i:
	var cero: Vector2 = maqueta.call("nodo_xz", 0, 0)
	var k := Vector2i(roundi((m.x - cero.x) / 0.25), roundi((m.y - cero.y) / 0.25))
	for r in range(0, 6):
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				if _pisa(k + Vector2i(di, dj)):
					return k + Vector2i(di, dj)
	return k


func _pisa(k: Vector2i) -> bool:
	return float(maqueta.call("altura_nodo", k.x, k.y)) > -100.0


## Camino por la rejilla medida, prefiriendo ir separado de los bordes.
func _camino(desde: Vector2, hasta: Vector2) -> Array[Vector2]:
	var a := _nodo(desde)
	var b := _nodo(hasta)
	var coste := {a: 0}
	var padre := {}
	var cubos: Array = [[a]]
	var c := 0
	while c < cubos.size():
		for k: Vector2i in cubos[c]:
			if int(coste[k]) != c:
				continue
			if k == b:
				c = cubos.size()
				break
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				var v := k + d
				if not _pisa(v) or absf(float(maqueta.call("altura_nodo", v.x, v.y)) - float(maqueta.call("altura_nodo", k.x, k.y))) > 0.6:
					continue
				var en: Vector2 = maqueta.call("nodo_xz", v.x, v.y)
				if Terreno3D.choca_jamba(maqueta.call("punto_maqueta", en.x, en.y)):
					continue      # un vecino en medio: se rodea
				var paso := 7 if d.x != 0 and d.y != 0 else 5
				for r in [1, 2]:
					if not (_pisa(v + Vector2i(r, 0)) and _pisa(v + Vector2i(-r, 0)) and _pisa(v + Vector2i(0, r)) and _pisa(v + Vector2i(0, -r))):
						paso += 20 if r == 1 else 6
				var total := c + paso
				if not coste.has(v) or total < int(coste[v]):
					coste[v] = total
					padre[v] = k
					while cubos.size() <= total:
						cubos.append([])
					(cubos[total] as Array).append(v)
		c += 1
	var res: Array[Vector2] = []
	if not padre.has(b) and a != b:
		return res
	var k := b
	while k != a:
		res.push_front(maqueta.call("nodo_xz", k.x, k.y))
		k = padre[k]
	return res


func _seguir(ruta: Array[Vector2]) -> void:
	var i := 0
	var inicio: float = reloj.t
	var ultimo_avance: float = reloj.t
	var max_s := ruta.size() * 0.25 * ESCALA / 1.0 * 1.8 + 8.0
	while reloj.t - inicio < max_s and not Niveles.en_curso and reloj.t - ultimo_avance < 6.0:
		var aqui := _en_maqueta()
		for j in range(i, mini(i + 12, ruta.size())):
			if aqui.distance_to(ruta[j]) < 0.35 and j > i:
				i = j
				ultimo_avance = reloj.t
		if aqui.distance_to(ruta[-1]) < 0.3:
			break
		var meta := ruta[mini(i + 3, ruta.size() - 1)]
		var d := meta - aqui
		_tecla(KEY_W, d.y < -0.1)
		_tecla(KEY_S, d.y > 0.1)
		_tecla(KEY_A, d.x < -0.1)
		_tecla(KEY_D, d.x > 0.1)
		await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	await avanzar(3)


## Todo lo que deja andar la regla del movimiento desde la entrada (pasos de 0,2 m) tiene que estar sobre lo medido.
func _contenido() -> void:
	const PASO := 0.2
	var a := Vector2i(roundi(INICIO.x / PASO), roundi(INICIO.y / PASO))
	var vistos := {a: true}
	var cola: Array[Vector2i] = [a]
	var i := 0
	var fuera: Array[Vector2] = []
	while i < cola.size() and cola.size() < 120000:
		var k := cola[i]
		i += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var v := k + d
			if vistos.has(v):
				continue
			vistos[v] = true
			var p: Vector3 = maqueta.call("punto_maqueta", v.x * PASO, v.y * PASO)
			if not Terreno3D.pisable(Terreno3D.celda_de(p), 0, false, 0, false) or Terreno3D.choca_jamba(p):
				continue
			var m := Vector2(v) * PASO
			var cero: Vector2 = maqueta.call("nodo_xz", 0, 0)
			var q := Vector2i(roundi((m.x - cero.x) / 0.25), roundi((m.y - cero.y) / 0.25))
			var junto := false
			for dj in range(-1, 2):
				for di in range(-1, 2):
					junto = junto or _pisa(q + Vector2i(di, dj))
			if not junto:
				if fuera.size() < 2000:
					fuera.append(m)
				continue
			cola.append(v)
	_ok("5 se anda todo el valle (%d puntos)" % cola.size(), cola.size() > 20000)
	_ok("5 nada andable se sale de lo medido ni cae al río", fuera.is_empty(), "%d: %s" % [fuera.size(), str(fuera.slice(0, 8))])


## Empujando con las teclas contra los bordes: acaba siempre sobre suelo medido.
func _empujar_bordes() -> void:
	for caso: Array in [
		["el río desde el puente norte", Vector2(-8.0, 1.0), [KEY_S]], ["el río desde el puente sur", Vector2(-8.0, 16.0), [KEY_W]],
		["el río por la orilla", Vector2(-12.0, 9.0), [KEY_D]], ["la muralla sur", Vector2(4.0, 21.0), [KEY_S]],
		["el borde del corredor de poniente", Vector2(-33.5, 0.0), [KEY_A]], ["el borde del corredor de levante", Vector2(33.5, -3.0), [KEY_D]],
		["la baranda de la terraza de levante", Vector2(21.0, -15.5), [KEY_S]], ["la esquina de la terraza de poniente", Vector2(-20.5, -15.5), [KEY_S, KEY_D]],
	]:
		var desde: Vector2 = caso[1]
		_poner(desde.x, desde.y)
		await avanzar(5)
		var alto := jugador.position.y
		for t: Key in caso[2]:
			_tecla(t, true)
		var peor := 0.0
		var inicio: float = reloj.t
		var bajada := 0.0
		var antes := alto
		while reloj.t - inicio < 8.0 and not Niveles.en_curso:
			await process_frame
			var m := _en_maqueta()
			var q := _nodo(m)
			peor = maxf(peor, m.distance_to(maqueta.call("nodo_xz", q.x, q.y)))
			bajada = maxf(bajada, antes - jugador.position.y)
			antes = jugador.position.y
		for t: Key in caso[2]:
			_tecla(t, false)
		await avanzar(3)
		_ok("5 empujando contra %s no sale ni cae" % caso[0], peor <= 0.36 and bajada < 0.25, "a %.2f m de lo medido, mayor bajada de golpe %.2f u, en %s" % [peor, bajada, _en_maqueta()])


func _pulsar(tecla: Key) -> void:
	_tecla(tecla, true)
	await process_frame
	_tecla(tecla, false)
	await process_frame


func _miradores(raiz: Node3D) -> void:
	var mir: Node = maqueta.get("miradores")
	var rayo := Rayo.new(raiz)
	var salidas: Array = [KEY_E, KEY_ESCAPE, KEY_W, KEY_E]
	for i: int in mir.MIRADORES.size():
		var m: Array = mir.MIRADORES[i]
		var nombre: String = "6 mirador «%s»" % m[0]
		_poner((m[1] as Vector2).x, (m[1] as Vector2).y)
		await avanzar_s(1.0)
		var camara_a: Camera3D = root.get_camera_3d()
		var antes := camara_a.global_transform
		var sitio := jugador.position
		_ok(nombre + ": se ofrece «Mirar»", mir.accion_pista() == "Mirar", mir.accion_pista())
		await _pulsar(KEY_E)
		await avanzar_s(1.0)
		var cam: Camera3D = mir.camara
		_ok(nombre + ": con E cambia el encuadre", cam.current and mir.accion_pista() == "Volver" and cam.global_position.distance_to(antes.origin) > 0.5)
		_ok(nombre + ": la vida y los consumibles no se ven", not _hud_visible())
		_ok(nombre + ": no se abre el recorte", int(maqueta.get("recorte").cuantos_abiertos()) == 0)
		var cabeza: Vector3 = maqueta.call("de_maqueta", mir.CABEZA_TITAN)
		var en := cam.unproject_position(cabeza)
		_ok(nombre + ": la cabeza del titán cae dentro de la pantalla", not cam.is_position_behind(cabeza) and Rect2(80, 40, 1120, 520).has_point(en), str(en))
		var tapan: Array[String] = []
		for dif: Vector3 in [Vector3.ZERO, Vector3(1.8, 0, 0), Vector3(-1.8, 0, 0), Vector3(0, 1.8, 0), Vector3(0, -1.8, 0)]:
			var punto: Vector3 = maqueta.call("de_maqueta", mir.CABEZA_TITAN + dif)
			var golpe: Dictionary = rayo.primero(cam.global_position, punto)
			if golpe.is_empty():
				continue
			var q: Vector3 = ((golpe["punto"] as Vector3) - (maqueta.get("origen") as Vector3)) / ESCALA
			if not String((golpe["nodo"] as Node).get_path()).contains("ValleTitan") or q.distance_to(mir.CABEZA_TITAN) > 12.0:
				tapan.append("%s en %s" % [(golpe["nodo"] as Node).name, q.snappedf(0.1)])
		if _romper == "mirador":
			# El muro se ha puesto después de montar el rayo de la prueba de pies: se mide con uno nuevo.
			var g: Dictionary = Rayo.new(raiz).primero(cam.global_position, cabeza)
			if not g.is_empty() and not String((g["nodo"] as Node).get_path()).contains("ValleTitan"):
				tapan.append("muro")
		_ok(nombre + ": nada tapa la cabeza del titán", tapan.is_empty(), str(tapan.slice(0, 5)))
		var salida: Key = salidas[i % salidas.size()]
		await _pulsar(salida)
		await avanzar_s(1.0)
		var vuelta := root.get_camera_3d()
		_ok(nombre + ": al salir (%s) vuelve la cámara A tal cual" % OS.get_keycode_string(salida),
			vuelta == camara_a and vuelta.global_transform.origin.distance_to(antes.origin) < 0.03 and vuelta.global_transform.basis.z.angle_to(antes.basis.z) < 0.01,
			"%.3f u, %.3f rad" % [vuelta.global_transform.origin.distance_to(antes.origin), vuelta.global_transform.basis.z.angle_to(antes.basis.z)])
		_ok(nombre + ": la interfaz vuelve", _hud_visible())
		_ok(nombre + ": ella sigue en su sitio y puede andar", jugador.position.distance_to(sitio) < 0.05 and not bool(jugador.get("bloqueado")), str(jugador.position - sitio))


## Cruza andando y devuelve cuántos segundos estuvo mirando (0 si no saltó). `saltar` pulsa E al segundo.
func _cruzar(desde: Vector2, hacia: Vector2, saltar: bool = false) -> float:
	var mir: Node = maqueta.get("miradores")
	_poner(desde.x, desde.y)
	await avanzar(10)
	var tecla := KEY_D if hacia.x > desde.x else KEY_A
	_tecla(tecla, true)
	var inicio: float = reloj.t
	while reloj.t - inicio < 8.0 and mir.estado == 0 and absf(_en_maqueta().x - hacia.x) > 0.3:
		await process_frame
	_tecla(tecla, false)
	if mir.estado == 0:
		return 0.0
	var t0: float = reloj.t
	var pulsado := false
	while mir.estado != 0 and reloj.t - t0 < 10.0:
		if saltar and not pulsado and reloj.t - t0 > 1.0:
			pulsado = true
			await _pulsar(KEY_E)
		await process_frame
	await avanzar(5)
	return reloj.t - t0


func _presentacion() -> void:
	Flags.nuevo()
	var mir: Node = maqueta.get("miradores")
	var dura := await _cruzar(Vector2(-11.0, 1.0), Vector2(-5.0, 1.0))
	_ok("7 al cruzar el puente por primera vez sale la presentación (≈3,5 s)", dura > 3.0 and dura < 5.0, "%.1f s" % dura)
	_ok("7 y devuelve la cámara A y el control", not (mir.camara as Camera3D).current and not bool(jugador.get("bloqueado")) and _en_maqueta().distance_to(Vector2(-8.0, 1.0)) < 2.5, str(_en_maqueta()))
	var otra := await _cruzar(Vector2(-5.0, 1.0), Vector2(-11.0, 1.0))
	var sur := await _cruzar(Vector2(-11.0, 16.0), Vector2(-5.0, 16.0))
	_ok("7 no se repite, ni por el mismo puente ni por el otro", otra == 0.0 and sur == 0.0, "%.1f y %.1f s" % [otra, sur])
	Flags.nuevo()
	var saltada := await _cruzar(Vector2(-11.0, 16.0), Vector2(-5.0, 16.0), true)
	_ok("7 por el puente sur también sale, y con E se salta", saltada > 0.8 and saltada < 2.6, "%.1f s" % saltada)


func _ciudad() -> void:
	var salida: Node = maqueta.find_child("a_ciudad", true, false)
	_ok("8 la salida a la Mourindade existe y apunta a TerraFinaPlaza:valle", salida != null and String(salida.get("destino")) == "TerraFinaPlaza:valle",
		"nada" if salida == null else String(salida.get("destino")))
	var entrada: Node = maqueta.find_child("ciudad", true, false)
	_ok("8 la entrada «ciudad» existe", entrada != null)
	if salida == null:
		return
	_poner(19.0, 15.0)
	await avanzar(10)
	var veces := int(salida.get("veces"))
	_tecla(KEY_W, true)
	var inicio: float = reloj.t
	while reloj.t - inicio < 6.0 and is_instance_valid(salida) and int(salida.get("veces")) == veces:
		await process_frame
	_tecla(KEY_W, false)
	_ok("8 entrando por el hueco de la puerta se usa la salida", not is_instance_valid(salida) or int(salida.get("veces")) > veces,
		str(_en_maqueta()) if is_instance_valid(jugador) else "ya en el otro nivel")

	var abajo := await _esperar_nivel("TerraFinaPlaza")
	_ok("9 se llega a la Mourindade", abajo)
	if not abajo:
		return
	_ok("9 se aparece delante del marco «Subida a Terra Fina»", _en_plaza().distance_to(Vector2(6.0, -9.1)) < 0.3, str(_en_plaza()))
	await avanzar_s(1.0)
	_ok("9 no rebota al valle", _nivel() == "TerraFinaPlaza" and not Niveles.en_curso)
	_tecla(KEY_W, true)
	inicio = reloj.t
	while reloj.t - inicio < 6.0 and not Niveles.en_curso:
		await process_frame
	_tecla(KEY_W, false)
	var arriba := await _esperar_nivel("TerraFinaValle")
	_ok("9 andando hacia el marco se vuelve a subir al valle", arriba)
	if not arriba:
		return
	_ok("9 se aparece delante de la casa-cantera", _en_maqueta().distance_to(Vector2(19.0, 15.0)) < 0.3, str(_en_maqueta()))
	await avanzar_s(1.0)
	_ok("9 no rebota a la ciudad", _nivel() == "TerraFinaValle" and not Niveles.en_curso)
	_tecla(KEY_S, true)
	await avanzar_s(0.5)
	_tecla(KEY_S, false)
	_ok("9 y sigue andando por el valle", _en_maqueta().y > 15.3, str(_en_maqueta()))


func _hud_visible() -> bool:
	for h in get_nodes_in_group("hud_eow"):
		if bool(h.get("visible")):
			return true
	return false


func _nivel() -> String:
	return String(maqueta.get("nivel")) if is_instance_valid(maqueta) else ""


## Espera a que termine el viaje y vuelve a coger la escena, la jugadora y el lanzador. false si no hubo viaje a ese nivel.
func _esperar_nivel(nombre: String) -> bool:
	var t := Time.get_ticks_msec()
	while Niveles.en_curso and Time.get_ticks_msec() - t < 90000:
		await process_frame
	for hijo in root.get_children():
		if not hijo.is_queued_for_deletion() and "nivel" in hijo and String(hijo.get("nivel")) == nombre:
			maqueta = hijo
			lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
			jugador = lanzador.jugador
			await avanzar(10)
			return true
	return false


## Dónde está en la plaza (maqueta): esa escena no tiene `en_maqueta`.
func _en_plaza() -> Vector2:
	var cero: Vector3 = maqueta.call("punto_maqueta", 0.0, 0.0)
	return Vector2(jugador.position.x - cero.x, jugador.position.z - cero.z) / ESCALA


func _poner(x: float, z: float) -> void:
	var p: Vector3 = maqueta.call("suelo_maqueta", x, z)
	(jugador.get("pj") as Node3D).position = p
	jugador.position = p


func _en_maqueta() -> Vector2:
	return maqueta.call("en_maqueta", jugador.position)

extends "res://herramientas/escenario_base.gd"
## La Mourindade (escenas/PrototipoTerraFinaPlaza.tscn): plaza alta, las dos escaleras, terraza baja y puente bajo, andando de una a otra
## sin carga; no se atraviesan fachadas, barandas, muros, puestos ni muebles; los pies van a la altura de la geometría; no hay sitio
## andable sin suelo dibujado ni con algo en medio del cuerpo; va a 1/2,2 y no se lanzan hechizos (es ciudad).
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_plaza
## Para comprobar que la prueba se entera cuando algo se rompe (tiene que FALLAR):
##   ... tools\gd_claude.ps1 prueba_terrafina_plaza -Extra "--romper=puente"      (o escalera, barrera, suelo)
## No escribe en la partida de Pablo: la carpeta de guardado se desvía.

const ESCENA := "res://escenas/PrototipoTerraFinaPlaza.tscn"
const INICIO := Vector2i(4, 4)
const SinHechizos := preload("res://herramientas/sin_hechizos_comun.gd")
const ESCALA := 1.0 / 2.2
## 5 cm de juego, en metros de la maqueta: lo más que flotan o se hunden los pies.
const HOLGURA_PIES := 0.05
## Rejilla de triángulos de la maqueta, para preguntar qué hay bajo un punto.
const TESELA := 0.6
## Puntos donde se miden los pies (maqueta x, z): plaza alta, puentes, escaleras y terraza baja.
const PIES: Array[Vector2] = [
	Vector2(-11.45, -9.2), Vector2(-12.0, -3.4), Vector2(12.0, -3.4), Vector2(-17.0, -6.0),
	Vector2(0.0, -5.0), Vector2(-1.5, -5.0), Vector2(2.0, -5.0),
	# Las escaleras son peldaños de 0,25 m: se mide en el centro de la huella.
	Vector2(-5.4, -0.475), Vector2(-5.4, 0.775), Vector2(-5.4, 2.275), Vector2(-5.4, 3.775), Vector2(-5.4, 5.275),
	Vector2(5.4, -0.475), Vector2(5.4, 1.525), Vector2(5.4, 2.775), Vector2(5.4, 4.525),
	Vector2(0.0, 10.0), Vector2(-1.5, 10.0), Vector2(2.0, 10.0),
	Vector2(-5.4, 8.0), Vector2(-9.0, 14.0), Vector2(-18.0, 17.0), Vector2(5.4, 12.0), Vector2(12.0, 16.0), Vector2(18.0, 17.0),
	Vector2(-12.0, 16.5), Vector2(0.0, 9.0),
]

var _teselas: Dictionary = {}        ## Vector2i -> PackedVector3Array (triángulos en coordenadas de la maqueta)
var _romper := ""


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--romper="):
			_romper = a.substr(9)
	Engine.set_meta("lab_sin_raton", true)
	Partida.carpeta = "user://prueba_terrafina_plaza/"
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ESCENA)
	if jugador == null:
		return
	jugador.vida = 9999.0

	for nombre: String in ["MourindadePlaza", "MourindadeBaja", "MourindadeCierre", "MourindadeFondo"]:
		var nodo := maqueta.find_child(nombre, true, false)
		var triangulos := 0
		if nodo != null:
			for m: MeshInstance3D in nodo.find_children("*", "MeshInstance3D", true, false):
				if m.mesh != null:
					triangulos += m.mesh.get_faces().size() / 3
		_ok("1 la escena %s cuelga y tiene geometría" % nombre, triangulos > 10000, "%d triángulos" % triangulos)
		var ruta := "res://arte/terra_fina_pueblo/mourindade_%s.scn" % nombre.trim_prefix("Mourindade").to_lower()
		var megas := float(FileAccess.open(ruta, FileAccess.READ).get_length()) / 1048576.0
		_ok("1 %s pesa menos de 90 MB" % ruta.get_file(), megas < 90.0, "%.1f MB" % megas)
	_romper_algo()
	_montar_teselas()

	_ok("2 la jugadora empieza en la S, delante de la Casa de Mid", celda_jugador() == INICIO, str(celda_jugador()))
	var alcance := _alcance(INICIO)
	for c: Vector2i in [Vector2i(2, 4), Vector2i(5, 5), Vector2i(6, 5), Vector2i(7, 5), Vector2i(10, 4), Vector2i(5, 7), Vector2i(7, 7),
			Vector2i(6, 8), Vector2i(2, 10), Vector2i(10, 10)]:
		_ok("2 por casillas se llega a %s" % c, alcance.has(c))
	var cerradas: Array[Vector2i] = []
	for x in range(2, 11):
		cerradas.append(Vector2i(x, 3))      # al norte de las fachadas
		cerradas.append(Vector2i(x, 11))     # al sur de la baranda del sur
	for z: int in [4, 6, 7, 9, 10]:
		cerradas.append(Vector2i(6, z))      # el río, fuera de los dos puentes
	var coladas: Array[Vector2i] = []
	for c in cerradas:
		if alcance.has(c) or Terreno3D.pisable(c, 0, false, 0, false):
			coladas.append(c)
	_ok("3 fuera del empedrado y el río no se pisan", coladas.is_empty(), str(coladas))

	# La escala, contra cifras escritas aquí: el empedrado tiene 41,4 m de ancho, 18,82 u a 1/2,2 (25,09 a 1/1,65).
	var ancho: float = ((maqueta.call("punto_maqueta", 20.7, 0.0) as Vector3) - (maqueta.call("punto_maqueta", -20.7, 0.0) as Vector3)).x
	var escala := (maqueta.find_child("Mourindade", true, false) as Node3D).global_transform.basis.get_scale()
	_ok("3 la ciudad va a 1/2,2 (±2 %) y sin deformar", absf(ancho - 41.4 / 2.2) < 0.02 * 41.4 / 2.2 and absf(escala.x - ESCALA) < 0.01 and absf(escala.x - escala.y) < 0.001 and absf(escala.x - escala.z) < 0.001,
		"%.2f u, escala %s" % [ancho, escala])

	await _pies()
	_andable()
	await _andar_la_ciudad()
	await _limites()

	# En la ciudad no se lanzan hechizos.
	colocar_jugador(Vector2i(4, 5))
	await avanzar(10)
	await SinHechizos.comprobar(self)

	# Terra Fina es de antes del Canouro: sin el Brazal en la mochila no se ve en el antebrazo ni hay guardia; con él, sí.
	var pieza := (jugador.get("pj") as Node3D).call("pieza_equipo", Equipo3D.BRAZAL_ID) as Node3D
	_ok("7 el modelo de Mid tiene la pieza del Brazal", pieza != null)
	if pieza != null:
		await avanzar(5)
		_ok("7 sin el Brazal en la mochila no se ve en el antebrazo ni hay guardia", not pieza.visible and not jugador.guardia._activa())
		Input.action_press("guardia")
		await avanzar_s(0.5)
		_ok("7 sin el Brazal la guardia no sube", not jugador.guardia.levantada)
		Input.action_release("guardia")
		Estado.i().agregar(Guardia.ID_OBJETO_BRAZAL, 1)
		await avanzar(5)
		_ok("7 con el Brazal en la mochila se ve y hay guardia", pieza.visible and jugador.guardia._activa())


## `--romper=…`: quita a propósito un puente, una escalera, las barreras o el suelo del barrio bajo.
func _romper_algo() -> void:
	match _romper:
		"puente":
			Terreno3D.poner_letra(Vector2i(6, 8), " ")
		"escalera":
			Terreno3D.poner_letra(Vector2i(5, 7), " ")
		"barrera":
			Terreno3D.jambas.clear()
		"suelo":
			(maqueta.find_child("MourindadeBaja", true, false) as Node3D).visible = false
	if _romper != "":
		print("      ROTO A PROPÓSITO: ", _romper)


## Pies contra la geometría: en cada punto, la cara más alta que hay a la altura de los pies.
func _pies() -> void:
	var mal: Array[String] = []
	var peor := 0.0
	for p in PIES:
		_poner(p.x, p.y)
		await avanzar(4)
		var en := _en_maqueta()
		var pies := _altura_maqueta(jugador.position.y)
		var suelo := _golpe(en.x, en.y, pies + 0.55, pies - 1.5)
		var dif := absf(pies - suelo) * ESCALA
		peor = maxf(peor, dif)
		if dif > HOLGURA_PIES:
			mal.append("%s: pies %.2f, suelo %.2f (%.0f cm)" % [p, pies, suelo, dif * 100.0])
	_ok("4 en %d puntos los pies van sobre la geometría (±5 cm)" % PIES.size(), mal.is_empty(), "peor %.1f cm %s" % [peor * 100.0, str(mal)])


## Recorre todo lo que se puede andar, en pasos de 0,3 m, con la misma regla que el movimiento (casilla pisable y sin chocar con una
## barrera), y mira que debajo haya suelo dibujado y que nada ocupe el cuerpo (de la rodilla a la cabeza).
func _andable() -> void:
	const PASO := 0.3
	var inicio := Vector2i(roundi(-11.45 / PASO), roundi(-9.2 / PASO))
	var vistos := {inicio: true}
	var cola: Array[Vector2i] = [inicio]
	var i := 0
	while i < cola.size() and cola.size() < 40000:
		var k := cola[i]
		i += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var v := k + d
			if vistos.has(v):
				continue
			var p: Vector3 = maqueta.call("punto_maqueta", v.x * PASO, v.y * PASO)
			if not Terreno3D.pisable(Terreno3D.celda_de(p), 0, false, 0, false) or Terreno3D.choca_jamba(p):
				continue
			vistos[v] = true
			cola.append(v)
	var sin_suelo: Array[Vector2] = []
	var estorbos: Array[Vector2] = []
	var fuera: Array[Vector2] = []
	var minimo := Vector2(100, 100)
	var maximo := Vector2(-100, -100)
	for k in cola:
		var m := Vector2(k) * PASO
		minimo = minimo.min(m)
		maximo = maximo.max(m)
		if absf(m.x) > 20.75 or m.y < -10.9 or m.y > 19.05 or (absf(m.x) < 3.4 and absf(m.y + 5.0) > 2.0 and absf(m.y - 10.0) > 2.0):
			fuera.append(m)
		var p: Vector3 = maqueta.call("punto_maqueta", m.x, m.y)
		var h := _altura_maqueta(p.y + Terreno3D.relieve_terreno_en(p))
		if _golpe(m.x, m.y, h + 0.3, h - 0.3) < -100.0:
			sin_suelo.append(m)
		if _golpe(m.x, m.y, h + 1.6, h + 0.6) > -100.0:
			estorbos.append(m)
	_ok("4 se anda la ciudad entera (%d puntos, de %s a %s)" % [cola.size(), minimo, maximo],
		cola.size() > 4000 and minimo.x < -19.0 and maximo.x > 19.0 and maximo.y > 18.0 and minimo.y < -9.0)
	_ok("4 nada andable se sale de la ciudad ni cae al río", fuera.is_empty(), "%d: %s" % [fuera.size(), str(fuera.slice(0, 8))])
	_ok("4 ningún sitio andable sin suelo dibujado debajo", sin_suelo.is_empty(), "%d: %s" % [sin_suelo.size(), str(sin_suelo.slice(0, 8))])
	_ok("4 ningún sitio andable con una pieza en medio del cuerpo", estorbos.size() <= cola.size() / 100, "%d de %d: %s" % [estorbos.size(), cola.size(), str(estorbos.slice(0, 12))])


## Andando de verdad, con las teclas: se baja por una escalera, se cruza el puente de abajo y se sube por la otra, en los dos sentidos.
func _andar_la_ciudad() -> void:
	# Se empieza lejos de la puerta: un paso al norte desde el inicio ya entra en la casa.
	colocar_jugador(Vector2i(4, 5))
	await avanzar(5)
	var cruza := await mover_hacia(Vector2i(8, 5), 30.0, 0.5)
	_ok("5 cruza el puente alto andando", cruza and _en_maqueta().x > 3.66, str(_en_maqueta()))
	for lado: float in [-1.0, 1.0]:
		var de := "oeste" if lado < 0.0 else "este"
		_poner(lado * 5.4, -2.6)
		await avanzar(5)
		await _andar(lado * 5.4, 8.0, 20.0)
		var abajo := _en_maqueta()
		_ok("5 baja andando por la escalera %s a la terraza baja" % de, abajo.y > 7.0 and _altura_maqueta(jugador.position.y) < 0.4,
			"%s, altura %.2f m" % [abajo, _altura_maqueta(jugador.position.y)])
		await _andar(lado * 5.4, 10.0, 10.0)
		await _andar(-lado * 5.4, 10.0, 25.0)
		_ok("5 cruza el puente bajo desde el %s" % de, _en_maqueta().x * lado < -3.9, str(_en_maqueta()))
		await _andar(-lado * 5.4, -2.6, 25.0)
		_ok("5 y sube andando por la otra escalera", _en_maqueta().y < -1.8 and _altura_maqueta(jugador.position.y) > 4.4,
			"%s, altura %.2f m" % [_en_maqueta(), _altura_maqueta(jugador.position.y)])


func _limites() -> void:
	# Llega a 0,15 u o menos de cada borde y no lo pasa. `hueco` es lo que queda hasta el borde, en u (negativo = lo ha pasado).
	# Cifras de la maqueta: barandas del río a ±3,66, fachadas z = -10,9, borde sur -1,35, extremos altos ±20,7, pretiles a 1,95 del
	# centro de cada puente, muros de escalera ±7, pie del talud z = 6, extremos bajos ±19,9 y baranda del sur z = 19,05.
	for z: float in [-9.0, -2.2, 1.5, 4.2, 7.0, 14.0, 18.0]:
		for lado: float in [-1.0, 1.0]:
			await _llega("baranda del río, lado %s (z %.1f)" % ["este" if lado > 0.0 else "oeste", z], Vector2(lado * 5.4, z), Vector2(0.0, z),
				func(p: Vector2) -> float: return (p.x * lado - 3.66) / 2.2)
	for x: float in [-18.0, -6.5, 8.5, 12.0]:      # en x = 6 está el marco de la subida al valle: ahí se viaja
		await _llega("fachada norte (x %.0f)" % x, Vector2(x, -9.0), Vector2(x, -14.0), func(p: Vector2) -> float: return (p.y + 10.9) / 2.2)
	for x: float in [-12.0, 12.0]:
		await _llega("borde sur de la plaza alta (x %.0f)" % x, Vector2(x, -2.5), Vector2(x, 1.5), func(p: Vector2) -> float: return (-1.35 - p.y) / 2.2)
		await _llega("pie del talud (x %.0f)" % x, Vector2(x, 7.0), Vector2(x, 2.0), func(p: Vector2) -> float: return (p.y - 6.0) / 2.2)
	for lado: float in [-1.0, 1.0]:
		var de := "este" if lado > 0.0 else "oeste"
		await _llega("extremo alto %s" % de, Vector2(lado * 18.0, -4.0), Vector2(lado * 24.0, -4.0), func(p: Vector2) -> float: return (20.7 - absf(p.x)) / 2.2)
		await _llega("extremo bajo %s" % de, Vector2(lado * 18.0, 14.0), Vector2(lado * 24.0, 14.0), func(p: Vector2) -> float: return (19.9 - absf(p.x)) / 2.2)
		await _llega("muro de la escalera %s" % de, Vector2(lado * 5.4, 2.0), Vector2(lado * 10.0, 2.0), func(p: Vector2) -> float: return (7.0 - absf(p.x)) / 2.2)
	for x: float in [-17.0, -6.0, 5.4, 12.0, 18.0]:
		await _llega("baranda del sur (x %.0f)" % x, Vector2(x, 17.0), Vector2(x, 23.0), func(p: Vector2) -> float: return (19.05 - p.y) / 2.2)
	for puente: float in [-5.0, 10.0]:
		var cual := "alto" if puente < 0.0 else "bajo"
		await _llega("pretil norte del puente %s" % cual, Vector2(0.0, puente), Vector2(0.0, puente - 4.0), func(p: Vector2) -> float: return (p.y - (puente - 1.95)) / 2.2)
		await _llega("pretil sur del puente %s" % cual, Vector2(0.0, puente), Vector2(0.0, puente + 4.0), func(p: Vector2) -> float: return (puente + 1.95 - p.y) / 2.2)
	# Muebles: para antes de llegar al centro, sin quedarse lejos.
	await _para("la lumbre del hogar común", Vector2(-12.0, 13.5), Vector2(-12.0, 10.0), Vector2(11.2, 12.6))
	await _para("el puesto del medio", Vector2(12.88, 12.5), Vector2(12.88, 8.0), Vector2(9.6, 10.8))
	await _para("la boca cerrada del túnel", Vector2(19.5, 13.0), Vector2(19.5, 7.0), Vector2(9.4, 10.3))


## Anda hacia el norte desde `desde` y tiene que quedarse con la z entre `franja.x` y `franja.y`.
func _para(que: String, desde: Vector2, hacia: Vector2, franja: Vector2) -> void:
	_poner(desde.x, desde.y)
	await avanzar(5)
	await _andar(hacia.x, hacia.y, 7.0)
	var z := _en_maqueta().y
	_ok("6 para en %s" % que, z >= franja.x and z <= franja.y, "z = %.2f (entre %.1f y %.1f)" % [z, franja.x, franja.y])


func _llega(nombre: String, desde: Vector2, hacia: Vector2, hueco: Callable) -> void:
	_poner(desde.x, desde.y)
	await avanzar(5)
	await _andar(hacia.x, hacia.y, 7.0)
	var queda: float = hueco.call(_en_maqueta())
	_ok("6 llega a %s y no pasa" % nombre, queda >= -0.005 and queda <= 0.15, "queda %.3f u en %s" % [queda, _en_maqueta()])


## Anda con las teclas hacia un punto de la maqueta (cámara mirando al norte), hasta llegar o agotar `max_s`.
func _andar(x: float, z: float, max_s: float) -> void:
	var inicio: float = reloj.t
	while reloj.t - inicio < max_s and not Niveles.en_curso:
		var d := Vector2(x, z) - _en_maqueta()
		if d.length() < 0.25:
			break
		_tecla(KEY_W, d.y < -0.15)
		_tecla(KEY_S, d.y > 0.15)
		_tecla(KEY_A, d.x < -0.15)
		_tecla(KEY_D, d.x > 0.15)
		await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	await avanzar(2)


func _poner(x: float, z: float) -> void:
	var p: Vector3 = maqueta.call("punto_maqueta", x, z)
	p.y += Terreno3D.relieve_terreno_en(p)
	(jugador.get("pj") as Node3D).position = p
	jugador.position = p


## Posición de la jugadora en coordenadas (x, z) de la maqueta.
func _en_maqueta() -> Vector2:
	var cero: Vector3 = maqueta.call("punto_maqueta", 0.0, 0.0)
	var uno: Vector3 = maqueta.call("punto_maqueta", 1.0, 0.0)
	var k := uno.x - cero.x
	return Vector2((jugador.position.x - cero.x) / k, (jugador.position.z - cero.z) / k)


## De altura del juego a altura de la maqueta.
func _altura_maqueta(y: float) -> float:
	var raiz := maqueta.find_child("Mourindade", true, false) as Node3D
	return (y - raiz.position.y) / ESCALA


## Reparte en teselas los triángulos visibles que quedan donde se anda (sin las escenas que solo se ven de lejos, por altura).
func _montar_teselas() -> void:
	var raiz := maqueta.find_child("Mourindade", true, false) as Node3D
	var inversa := raiz.global_transform.affine_inverse()
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.find_parent("Vecino_*") != null:
			continue
		var t := inversa * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = t * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in range(0, idx.size(), 3):
				var p0 := v[idx[i]]
				var p1 := v[idx[i + 1]]
				var p2 := v[idx[i + 2]]
				var lo := p0.min(p1).min(p2)
				var hi := p0.max(p1).max(p2)
				if hi.y < -1.5 or lo.y > 7.5 or hi.x < -22.0 or lo.x > 22.0 or hi.z < -12.0 or lo.z > 20.0:
					continue
				for tx in range(floori(maxf(lo.x, -22.0) / TESELA), floori(minf(hi.x, 22.0) / TESELA) + 1):
					for tz in range(floori(maxf(lo.z, -12.0) / TESELA), floori(minf(hi.z, 20.0) / TESELA) + 1):
						var k := Vector2i(tx, tz)
						if not _teselas.has(k):
							_teselas[k] = []
						(_teselas[k] as Array).append(p0)
						(_teselas[k] as Array).append(p1)
						(_teselas[k] as Array).append(p2)


## La cara más alta entre `hasta` y `desde` bajo (x, z) de la maqueta; -1000 si no hay.
func _golpe(x: float, z: float, desde: float, hasta: float) -> float:
	var tris: Array = _teselas.get(Vector2i(floori(x / TESELA), floori(z / TESELA)), [])
	var alto := -1000.0
	var origen := Vector3(x, desde, z)
	for i in range(0, tris.size(), 3):
		var g: Variant = Geometry3D.ray_intersects_triangle(origen, Vector3.DOWN, tris[i], tris[i + 1], tris[i + 2])
		if g != null and (g as Vector3).y >= hasta and (g as Vector3).y > alto:
			alto = (g as Vector3).y
	return alto


func _alcance(inicio: Vector2i) -> Dictionary:
	var visitadas: Dictionary = {inicio: true}
	var cola: Array[Vector2i] = [inicio]
	var i := 0
	while i < cola.size():
		var celda := cola[i]
		i += 1
		for paso: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var vecina := celda + paso
			if visitadas.has(vecina) or not Terreno3D.pisable(vecina, 0, false, 0, false):
				continue
			visitadas[vecina] = true
			cola.append(vecina)
	return visitadas

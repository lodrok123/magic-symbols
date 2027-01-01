extends SceneTree
## DIENTES, HUECOS Y ESCALONES de los muros de la Cueva de Terra Fina (presentacion/muros_piezas_cueva.gd). Sin ventana, cerca de un minuto.
##   powershell -File tools\gd_claude.ps1 medir_dientes_muros [-Extra "romper"] [-Extra "detalle=8"]
## Recorre cada cara de muro que da a suelo (galería incluida) en pasos de 0,1 u, con dos medidas:
##   A · la planta de las piezas puestas (`puntos(p)`): cuánto entra o sale la piedra.
##   B · rayos contra las mallas: horizontales a 0,3 / 0,9 / 1,5 u y verticales para la cresta; distingue «pieza», «roca de fondo» y «nada».
## Mide igual las rocas de ANTES (las que MurosPiezas esconde, más la pared de la arena), para poder comparar con la misma vara.
## Umbrales: hueco > 0,3 u seguidas sin pieza; vacío (nada en ninguna altura) ninguno; escalón de fondo entre vecinas > 0,35 u;
## escalón de cresta > 0,6 u (sin pilar, colada, repisa ni pórtico); diente = 3 o más cambios de sentido de más de 0,25 u en 6 u de muro.
## Los escalones comparan la mediana de lo que se ve de cada pieza; el diente, el perfil alisado a 0,7 u. «rugosidad» no tiene umbral.
## `romper` desplaza una pieza de cada dos: los números tienen que dispararse. `detalle=N` lista los N peores de cada tipo en cada sala (de serie 3).
## No es una prueba: no aprueba ni suspende, solo mide (acaba con FALLOS: 0 si ha podido medir).

const PASO := 0.1
const K := 100.0                    ## ver _tm
const ALTURAS: Array = [0.3, 0.9, 1.5]
const FUERA := 0.9                  ## el rayo sale de esta distancia dentro del suelo
const HASTA := 3.0                  ## y llega hasta aquí dentro del muro
const HONDO_NADA := 2.0             ## lo que vale en el perfil no tocar nada
const RECORTE := 0.4                ## se dejan fuera las puntas de cada tramo (esquinas)
const H_HUECO := 0.3
const H_FONDO := 0.35
const H_CRESTA := 0.6
const H_DIENTE := 0.25
const VENTANA_DIENTE := 60          ## muestras (6 u)
const SIN_CRESTA: Array = ["cv_pilar_roca", "cv_pilar_trisquel", "cv_colada", "cv_repisa_musgo", "cv_portico_mina"]
const SIN_PLANTA: Array = ["cv_talud", "cv_repisa_musgo", "cv_vagoneta"]
const MATAS: Array = ["fern", "helecho", "grass", "clover", "groundcover", "leaf"]
const CUBO := 2.0

var _muros: Node = null
var _mallas: Dictionary = {}        ## Mesh -> TriangleMesh
var _rejilla: Dictionary = {}       ## cubo -> Array de instancias
var _tramos: Array = []


func _initialize() -> void:
	await process_frame
	var t0: int = Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	var detalle: int = 3
	for a in args:
		if a.begins_with("detalle="):
			detalle = int(a.trim_prefix("detalle="))
	Engine.set_meta("lab_sin_raton", true)
	Flags.nuevo()
	Estado.nuevo()
	var cueva: Node = (load("res://escenas/TerrafinaC.tscn") as PackedScene).instantiate()
	root.add_child(cueva)
	_muros = cueva.get_node("MurosPiezas")
	while not _muros.listo:
		await process_frame
	await process_frame
	if args.has("romper"):
		_romper()
	_sacar_tramos()
	print("Montado en %d ms (de lo guardado: %s). %d piezas, %d caras de muro." % [Time.get_ticks_msec() - t0, _muros.de_cache, _muros.puestas.size(), _tramos.size()])

	# --- AHORA: piezas + roca de fondo + pared de la arena.
	_rejilla.clear()
	for p in _muros.puestas:
		_meter_nodo(p.nodo, "pieza", p.id, p.nodo.get_instance_id())
	for h in _muros.raiz.get_children():
		if String(h.name).begins_with("RocaDeFondo"):
			_meter_nodo(h, "fondo", "fondo", 0)
	var arena: Array = cueva.find_children("ParedContinuaXiganton", "MeshInstance3D", true, false)
	for h in arena:
		_meter_nodo(h, "fondo", "fondo", 0)
	var ahora: Dictionary = _medir()
	var planta: Dictionary = _medir_planta()

	# --- ANTES: lo que MurosPiezas esconde, y la pared de la arena.
	_muros.poner(false)
	await process_frame
	_rejilla.clear()
	var n_antes: int = _meter_lo_de_antes()
	for h in arena:
		_meter_nodo(h, "fondo", "fondo", 0)
	var antes: Dictionary = _medir()
	print("Rocas de antes: %d mallas o instancias." % n_antes)

	_tabla(antes, ahora, planta)
	_por_sala(ahora.hallazgos, detalle)
	print("Tiempo total: %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	print("FALLOS: 0")
	quit(0)


## Estropea a propósito: una pieza de cada dos se mete 0,7 u en su muro (o sale, según su sitio en la lista).
func _romper() -> void:
	var S: float = Terreno3D.casilla
	for i in range(0, _muros.puestas.size(), 2):
		var p: Dictionary = _muros.puestas[i]
		var d: Vector2 = Vector2(p.mira) * (0.7 if i % 4 == 0 else -0.7)
		p.x = float(p.x) + d.x / S
		p.z = float(p.z) + d.y / S
		(p.nodo as Node3D).position += Vector3(d.x, 0.0, d.y)
	print("ROTO a propósito: %d piezas movidas" % ceili(_muros.puestas.size() / 2.0))


## Cada cara recta de muro que da a suelo. {mira, ini (casilla de muro), n, paso}.
func _sacar_tramos() -> void:
	for mira in _muros.DIRS:
		var paso := Vector2i(1, 0) if mira.x == 0 else Vector2i(0, 1)
		var usadas: Dictionary = {}
		for y in _muros.ALTO:
			for x in _muros.ANCHO:
				var c := Vector2i(x, y)
				if usadas.has(c) or not _muros.es_muro(c) or _muros.es_muro(c + mira):
					continue
				var n: int = 0
				var q := c
				while _muros.es_muro(q) and not _muros.es_muro(q + mira) and not usadas.has(q):
					usadas[q] = true
					q += paso
					n += 1
				_tramos.append({"mira": mira, "ini": c, "n": n, "paso": paso})


## OJO: los modelos cv_* miden 0,4 unidades y van escalados ×8: sus triángulos son tan pequeños que TriangleMesh los da por paralelos al rayo
## (is_zero_approx) y el rayo atraviesa la cara delantera. Por eso la malla se copia multiplicada por K y el rayo también.
func _tm(mesh: Mesh) -> TriangleMesh:
	if not _mallas.has(mesh):
		var caras: PackedVector3Array = mesh.get_faces()
		for i in caras.size():
			caras[i] *= K
		var datos: Array = []
		datos.resize(Mesh.ARRAY_MAX)
		datos[Mesh.ARRAY_VERTEX] = caras
		var grande := ArrayMesh.new()
		grande.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
		_mallas[mesh] = grande.generate_triangle_mesh()
	return _mallas[mesh]


func _meter(mesh: Mesh, xf: Transform3D, tipo: String, id: String, clave: int) -> int:
	if mesh == null or _tm(mesh) == null:
		return 0
	var caja: AABB = xf * mesh.get_aabb()
	var e := {"tm": _tm(mesh), "inv": xf.affine_inverse(), "xf": xf, "caja": caja.grow(0.01), "tipo": tipo, "id": id, "clave": clave}
	for z in range(floori(caja.position.z / CUBO), floori(caja.end.z / CUBO) + 1):
		for x in range(floori(caja.position.x / CUBO), floori(caja.end.x / CUBO) + 1):
			var k := Vector2i(x, z)
			if not _rejilla.has(k):
				_rejilla[k] = []
			_rejilla[k].append(e)
	return 1


func _meter_nodo(nodo: Node, tipo: String, id: String, clave: int) -> int:
	var n: int = 0
	var lista: Array = nodo.find_children("*", "MeshInstance3D", true, false)
	if nodo is MeshInstance3D:
		lista.append(nodo)
	for h in lista:
		var mi: MeshInstance3D = h
		n += _meter(mi.mesh, mi.global_transform, tipo, id, clave if clave != 0 else mi.get_instance_id())
	return n


func _meter_lo_de_antes() -> int:
	var n: int = 0
	var vistos: Dictionary = {}
	for c in _muros.cambios:
		var obj: Object = c[0]
		if c[1] == "visible" and obj is Node3D:
			var nombre: String = (obj as Node).scene_file_path.get_file().to_lower() + String((obj as Node).name).to_lower()
			if MATAS.any(func(k): return nombre.contains(k)):
				continue
			var lista: Array = (obj as Node).find_children("*", "MeshInstance3D", true, false)
			if obj is MeshInstance3D:
				lista.append(obj)
			for h in lista:
				if not vistos.has(h):
					vistos[h] = true
					n += _meter_nodo_solo(h)
		elif c[1] == "multimesh":
			var lote: MultiMeshInstance3D = obj
			var viejo: MultiMesh = c[2]
			var nuevo: MultiMesh = c[3]
			var quedan: Dictionary = {}
			for i in nuevo.instance_count:
				quedan[nuevo.get_instance_transform(i)] = true
			for i in viejo.instance_count:
				var xf: Transform3D = viejo.get_instance_transform(i)
				if not quedan.has(xf):
					n += _meter(viejo.mesh, lote.global_transform * xf, "pieza", "antes", lote.get_instance_id() * 1000 + i)
	return n


func _meter_nodo_solo(mi: MeshInstance3D) -> int:
	return _meter(mi.mesh, mi.global_transform, "pieza", "antes", mi.get_instance_id())


## Primer choque del segmento a-b: [fracción, instancia] o [] si no toca nada.
func _rayo(a: Vector3, b: Vector3) -> Array:
	var lo := Vector2(minf(a.x, b.x), minf(a.z, b.z))
	var hi := Vector2(maxf(a.x, b.x), maxf(a.z, b.z))
	var largo: float = a.distance_to(b)
	var mejor: float = 2.0
	var quien: Dictionary = {}
	var vistos: Dictionary = {}
	for z in range(floori(lo.y / CUBO), floori(hi.y / CUBO) + 1):
		for x in range(floori(lo.x / CUBO), floori(hi.x / CUBO) + 1):
			for e in _rejilla.get(Vector2i(x, z), []):
				var marca: int = (e.tm as TriangleMesh).get_instance_id()
				var firma := [marca, e.xf.origin]
				if vistos.has(firma):
					continue
				vistos[firma] = true
				if not (e.caja as AABB).intersects_segment(a, b):
					continue
				var r: Dictionary = (e.tm as TriangleMesh).intersect_segment((e.inv as Transform3D) * a * K, (e.inv as Transform3D) * b * K)
				if r.is_empty():
					continue
				var t: float = a.distance_to((e.xf as Transform3D) * ((r.position as Vector3) / K)) / largo
				if t < mejor:
					mejor = t
					quien = e
	return [] if quien.is_empty() else [mejor, quien]


func _sala_de(c: Vector2i) -> int:
	for i in _muros.salas.size():
		if (_muros.salas[i] as Rect2i).has_point(c):
			return i
	return -1


## Puntos de muestra de un tramo: {borde (u, plano), s (u a lo largo), suelo (casilla)}.
func _muestras(t: Dictionary) -> Array:
	var S: float = Terreno3D.casilla
	var f := Vector2(t.mira)
	var u := Vector2(t.paso)
	var origen: Vector2 = (Vector2(t.ini) + Vector2(0.5, 0.5) - u * 0.5 + f * 0.5) * S
	var largo: float = int(t.n) * S
	var r: Array = []
	var s: float = RECORTE
	while s <= largo - RECORTE + 0.001:
		var casilla: Vector2i = t.ini + t.paso * mini(int(s / S), int(t.n) - 1)
		r.append({"borde": origen + u * s, "s": s, "muro": casilla, "suelo": casilla + t.mira})
		s += PASO
	return r


func _medir() -> Dictionary:
	var hall: Array = []
	var largo_sala: Dictionary = {}
	var rugoso: Dictionary = {}
	var suelo: float = Terreno3D.alto_suelo
	for t in _tramos:
		var f := Vector2(t.mira)
		var m: Array = _muestras(t)
		var datos: Array = []
		for q in m:
			var borde: Vector2 = q.borde
			var d := {"pieza": false, "algo": false, "hondo": HONDO_NADA, "clave": 0, "id": "", "cresta": 0.0, "cclave": 0, "cid": ""}
			for h in ALTURAS:
				var a := Vector3(borde.x + f.x * FUERA, suelo + h, borde.y + f.y * FUERA)
				var b := Vector3(borde.x - f.x * HASTA, suelo + h, borde.y - f.y * HASTA)
				var r: Array = _rayo(a, b)
				if r.is_empty():
					continue
				d.algo = true
				var e: Dictionary = r[1]
				d.pieza = d.pieza or e.tipo == "pieza"
				if is_equal_approx(h, 0.9):
					d.hondo = minf(float(r[0]) * (FUERA + HASTA) - FUERA, HONDO_NADA)
					if e.tipo == "pieza":
						d.clave = e.clave
						d.id = e.id
			for dentro in [0.25, 0.7, 1.2]:
				var p: Vector2 = borde - f * dentro
				var r: Array = _rayo(Vector3(p.x, suelo + 9.0, p.y), Vector3(p.x, suelo - 0.05, p.y))
				if r.is_empty():
					continue
				var alto: float = 9.0 - float(r[0]) * 9.05
				if alto > d.cresta:
					d.cresta = alto
					d.cclave = r[1].clave if r[1].tipo == "pieza" else 0
					d.cid = r[1].id
			datos.append(d)
		for i in m.size():
			var sala: int = _sala_de(m[i].suelo)
			largo_sala[sala] = float(largo_sala.get(sala, 0.0)) + PASO
		_huecos(hall, m, datos, "pieza", "hueco", H_HUECO)
		_huecos(hall, m, datos, "algo", "vacio", 0.0)
		_escalones(hall, m, datos, "clave", "id", "hondo", "fondo", H_FONDO, [])
		_escalones(hall, m, datos, "cclave", "cid", "cresta", "cresta", H_CRESTA, SIN_CRESTA)
		_dientes(hall, m, datos.map(func(d): return d.hondo), "diente")
		if not m.is_empty():
			var sala: int = _sala_de(m[0].suelo)
			var r: Array = _rugosidad(_liso(datos.map(func(d): return d.hondo)))
			for k in [sala, -99]:
				var s: Array = rugoso.get(k, [0.0, 0])
				rugoso[k] = [s[0] + r[0], s[1] + r[1]]
	return {"hallazgos": hall, "largo": largo_sala, "rugoso": rugoso}


## La medida A: el perfil de la planta de las piezas, sin rayos.
func _medir_planta() -> Dictionary:
	var puntos: Dictionary = {}          ## cubo -> puntos de huella
	for p in _muros.puestas:
		if SIN_PLANTA.has(p.id):
			continue
		for w in _muros.puntos(p):
			var k := Vector2i((w / CUBO).floor())
			if not puntos.has(k):
				puntos[k] = []
			puntos[k].append(w)
	var hall: Array = []
	for t in _tramos:
		var f := Vector2(t.mira)
		var u := Vector2(t.paso)
		var m: Array = _muestras(t)
		var datos: Array = []
		var perfil: Array = []
		for q in m:
			var borde: Vector2 = q.borde
			var k := Vector2i((borde / CUBO).floor())
			var hondo: float = HONDO_NADA
			var hay := false
			for z in range(k.y - 1, k.y + 2):
				for x in range(k.x - 1, k.x + 2):
					for w in puntos.get(Vector2i(x, z), []):
						var dif: Vector2 = w - borde
						if absf(dif.dot(u)) > 0.15:
							continue
						var d: float = -dif.dot(f)
						if d > -1.0 and d < 1.6:
							hay = true
							hondo = minf(hondo, d)
			datos.append({"pieza": hay, "id": ""})
			perfil.append(hondo)
		_huecos(hall, m, datos, "pieza", "hueco", H_HUECO)
		_dientes(hall, m, perfil, "diente")
	return {"hallazgos": hall}


func _apuntar(hall: Array, tipo: String, q: Dictionary, valor: float, peso: float, quien := "") -> void:
	hall.append({"tipo": tipo, "sala": _sala_de(q.suelo), "muro": q.muro, "suelo": q.suelo, "valor": valor, "peso": peso, "quien": quien, "borde": q.borde})


func _huecos(hall: Array, m: Array, datos: Array, campo: String, tipo: String, minimo: float) -> void:
	var desde: int = -1
	for i in datos.size() + 1:
		var falta: bool = i < datos.size() and not datos[i][campo]
		if falta and desde < 0:
			desde = i
		elif not falta and desde >= 0:
			var largo: float = (i - desde) * PASO
			if largo > minimo + 0.001:
				_apuntar(hall, tipo, m[(desde + i - 1) / 2], largo, largo / maxf(minimo, 0.1) + (10.0 if tipo == "vacio" else 0.0))
			desde = -1


## Los trozos seguidos en que se ve una misma pieza: {ini, fin, id, v (mediana de `campo`)}. Las astillas (< 0,5 u) no cuentan.
func _trozos(datos: Array, clave: String, id: String, campo: String) -> Array:
	var r: Array = []
	var i: int = 0
	while i < datos.size():
		var j: int = i
		while j + 1 < datos.size() and datos[j + 1][clave] == datos[i][clave]:
			j += 1
		if datos[i][clave] != 0 and (j - i + 1) * PASO >= 0.5 - 0.001:
			var v: Array = datos.slice(i, j + 1).map(func(d): return d[campo])
			v.sort()
			r.append({"ini": i, "fin": j, "id": datos[i][id], "v": v[v.size() / 2]})
		i = j + 1
	return r


## Escalón entre dos piezas vecinas (a 0,8 u como mucho una de otra): lo que difiere la cara típica (mediana) de lo que se ve de cada una.
func _escalones(hall: Array, m: Array, datos: Array, clave: String, id: String, campo: String, tipo: String, umbral: float, fuera: Array) -> void:
	var t: Array = _trozos(datos, clave, id, campo)
	for k in t.size() - 1:
		var a: Dictionary = t[k]
		var b: Dictionary = t[k + 1]
		if (int(b.ini) - int(a.fin)) * PASO > 0.81 or fuera.has(a.id) or fuera.has(b.id):
			continue
		var dif: float = absf(float(a.v) - float(b.v))
		if dif > umbral:
			_apuntar(hall, tipo, m[b.ini], dif, dif / umbral, "%s|%s" % [a.id, b.id])


## El perfil sin el grano de la piedra: mediana de 0,7 u.
func _liso(perfil: Array) -> Array:
	var r: Array = []
	for i in perfil.size():
		var v: Array = perfil.slice(maxi(0, i - 3), mini(perfil.size(), i + 4))
		v.sort()
		r.append(v[v.size() / 2])
	return r


## Lo que se aparta, de media, el perfil liso de su propia media de 3 u: [suma de desvíos, muestras]. Es la medida sin umbral.
func _rugosidad(perfil: Array) -> Array:
	var suma := 0.0
	for i in perfil.size():
		var v: Array = perfil.slice(maxi(0, i - 15), mini(perfil.size(), i + 16))
		suma += absf(float(perfil[i]) - v.reduce(func(a, b): return a + b, 0.0) / v.size())
	return [suma, perfil.size()]


func _dientes(hall: Array, m: Array, crudo: Array, tipo: String) -> void:
	var perfil: Array = _liso(crudo)
	if perfil.size() < 3:
		return
	var cambios: Array = []              ## índices donde el perfil da la vuelta más de H_DIENTE
	var sentido: int = 0
	var extremo: float = perfil[0]
	for i in perfil.size():
		var v: float = perfil[i]
		if sentido == 0:
			if absf(v - extremo) > H_DIENTE:
				sentido = int(signf(v - extremo))
				extremo = v
		elif (v - extremo) * sentido > 0.0:
			extremo = v
		elif (extremo - v) * sentido > H_DIENTE:
			sentido = -sentido
			extremo = v
			cambios.append(i)
	var i: int = 0
	while i + 2 < cambios.size():
		if cambios[i + 2] - cambios[i] <= VENTANA_DIENTE:
			var j: int = i + 2
			while j + 1 < cambios.size() and cambios[j + 1] - cambios[i] <= VENTANA_DIENTE:
				j += 1
			_apuntar(hall, tipo, m[cambios[i + 1]], float(j - i + 1), float(j - i + 1) / 3.0)
			i = j + 1
		else:
			i += 1

## Las dos piezas puestas más cercanas al sitio del hallazgo: «id (x, z en casillas, alto)».
func _cercanas(borde: Vector2) -> String:
	var S: float = Terreno3D.casilla
	var lista: Array = _muros.puestas.filter(func(p): return not SIN_PLANTA.has(p.id))
	lista.sort_custom(func(a, b): return borde.distance_squared_to(Vector2(a.x, a.z) * S) < borde.distance_squared_to(Vector2(b.x, b.z) * S))
	return " · cerca: " + ", ".join(lista.slice(0, 2).map(func(p): return "%s (%.2f, %.2f, alto %.1f)" % [p.id, p.x, p.z, p.alto]))


func _texto(h: Dictionary) -> String:
	var unidad: String = " cambios" if h.tipo == "diente" else " u"
	return "sala_%02d %-6s %.2f%s · muro (%d,%d) desde suelo (%d,%d) %s%s" % [h.sala, h.tipo, h.valor, unidad, h.muro.x, h.muro.y, h.suelo.x, h.suelo.y, h.quien,
		_cercanas(h.borde) if h.tipo == "hueco" or h.tipo == "vacio" or h.tipo == "fondo" else ""]

func _cuenta(hall: Array, sala: int, tipo: String) -> int:
	return hall.filter(func(h): return (sala == -99 or h.sala == sala) and h.tipo == tipo).size()


## Dos tablas aparte: huecos, vacíos y escalón de fondo (lo que vale aunque los muros se hundan por shader) y, por otro lado, cresta y
## diente. La CRESTA se mide sobre los nodos: si el shader baja los muros del lado de la cámara, deja de decir lo que se ve.
func _tabla(antes: Dictionary, ahora: Dictionary, planta: Dictionary) -> void:
	var hora: String = Time.get_datetime_string_from_system(false, true)
	var salas: Array = ahora.largo.keys()
	salas.sort()
	var total: float = ahora.largo.values().reduce(func(a, b): return a + b, 0.0)
	for bloque in [["HUECOS Y ESCALÓN DE FONDO", ["hueco", "vacio", "fondo"]], ["DIENTE (perfil a 0,9 u; planta: huecos/dientes solo ahora)", ["diente"]], ["CRESTA (sobre los nodos: no cuenta el hundido por shader)", ["cresta"]]]:
		print("--- %s · antes -> ahora · %s" % [bloque[0], hora])
		print("sala    muro_u | " + " | ".join((bloque[1] as Array).map(func(t): return "%-10s" % t)))
		for s in salas + [-99]:
			var linea: String = "%-7s %6.0f" % ["TOTAL" if s == -99 else ("sala_%02d" % s), total if s == -99 else ahora.largo[s]]
			for tipo in bloque[1]:
				linea += " | %3d -> %-3d" % [_cuenta(antes.hallazgos, s, tipo), _cuenta(ahora.hallazgos, s, tipo)]
			if bloque[1] == ["diente"]:
				linea += " | rugosidad %.2f -> %.2f u" % [_media(antes.rugoso.get(s, [0.0, 0])), _media(ahora.rugoso.get(s, [0.0, 0]))]
				linea += " | planta %d/%d" % [_cuenta(planta.hallazgos, s, "hueco"), _cuenta(planta.hallazgos, s, "diente")]
			print(linea)
	for bloque in [["HUECO, VACÍO O FONDO", ["hueco", "vacio", "fondo"]], ["CRESTA", ["cresta"]]]:
		var lista: Array = ahora.hallazgos.filter(func(h): return (bloque[1] as Array).has(h.tipo))
		lista.sort_custom(func(a, b): return a.peso > b.peso)
		print("LAS 10 PEORES JUNTAS DE %s (ahora):" % bloque[0])
		for i in mini(10, lista.size()):
			print("  %2d. %s" % [i + 1, _texto(lista[i])])


func _media(r: Array) -> float:
	return float(r[0]) / maxi(1, int(r[1]))


## Los `n` peores de cada tipo en cada sala.
func _por_sala(hall: Array, n: int) -> void:
	var lista: Array = hall.duplicate()
	lista.sort_custom(func(a, b): return a.valor > b.valor)
	var van: Dictionary = {}
	var fuera: Array = []
	for h in lista:
		var k := "%02d %s" % [h.sala, h.tipo]
		if h.tipo == "diente" or h.tipo == "cresta" or int(van.get(k, 0)) >= n:
			continue
		van[k] = int(van.get(k, 0)) + 1
		fuera.append(h)
	fuera.sort_custom(func(a, b): return a.sala < b.sala)
	print("--- LOS %d PEORES HUECOS Y ESCALONES DE FONDO DE CADA SALA (ahora)" % n)
	for h in fuera:
		print("  " + _texto(h))

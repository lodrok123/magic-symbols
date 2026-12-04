extends SceneTree
## ESQUINAS DE LA ORILLA NATURAL (3/12/2026; Pablo: «redondéalas»). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_orilla_esquinas.gd
## Una charca en cruz (esquinas de tierra y rincones de agua) construida con OrillaNatural3D.construir. Comprueba:
##   1. la playa mira hacia arriba en los cuatro sentidos de orilla y en las esquinas (si una cara mira abajo no se dibuja);
##   2. el talud mira hacia el agua y hacia arriba;
##   3. con ESQUINAS_REDONDAS hay más triángulos que sin ellas (esquinas y rincones), y sin ellas sale lo de antes.
const OrillaNatural = preload("res://presentacion/orilla_natural_3d.gd")
const LADO: float = 2.3
var fallos: int = 0


func _ok(n: String, c: bool, d: String = "") -> void:
	print(("OK    " if c else "FALLO ") + n + "  " + d)
	if not c:
		fallos += 1


func _bordes(agua: Dictionary) -> Array:
	var r: Array = []
	for c in agua:
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var t: Vector2i = (c as Vector2i) - v
			if not agua.has(t):
				r.append({"c": t, "v": v, "y_alto": 1.035, "y_bajo": 0.095, "perfil": "natural"})
	return r


## Caras de una superficie: [normal geométrica de la cara FRONTAL, centro]. Godot: cara frontal = vértices en sentido horario vistos desde delante.
func _caras(malla: ArrayMesh, s: int) -> Array:
	var a: Array = malla.surface_get_arrays(s)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var r: Array = []
	for i in range(0, idx.size(), 3):
		var p0: Vector3 = vs[idx[i]]
		var p1: Vector3 = vs[idx[i + 1]]
		var p2: Vector3 = vs[idx[i + 2]]
		r.append([-(p1 - p0).cross(p2 - p0).normalized(), (p0 + p1 + p2) / 3.0])
	return r


## Altura de la playa (la más alta) en (x, z), o −INF si no hay playa ahí.
func _alto(tris: Array, x: float, z: float) -> float:
	var mejor: float = -INF
	for t in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var d: float = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(d) < 1e-9:
			continue
		var l1: float = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d
		var l2: float = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d
		var l3: float = 1.0 - l1 - l2
		if l1 >= -1e-4 and l2 >= -1e-4 and l3 >= -1e-4:
			mejor = maxf(mejor, l1 * a.y + l2 * b.y + l3 * c.y)
	return mejor


## [puntos con arena sobre el agua en el rincón (4,2), ídem junto a la esquina de tierra (4,4)], en un cuadrado de 1,6 u dentro del agua.
func _arena(malla: ArrayMesh, nivel: float) -> Array:
	var arr: Array = malla.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var tris: Array = []
	for i in range(0, idx.size(), 3):
		tris.append([vs[idx[i]], vs[idx[i + 1]], vs[idx[i + 2]]])
	var r: Array = []
	for q in [Vector2(4, 2) * LADO, Vector2(4, 4) * LADO]:
		var n: int = 0
		for zi in range(16):
			for xi in range(16):
				if _alto(tris, q.x + 0.05 + xi * 0.1, q.y + 0.05 + zi * 0.1) > nivel:
					n += 1
		r.append(n)
	return r


func _initialize() -> void:
	# Charca en cruz: centro 3x3 con brazos de una casilla → esquinas de tierra (convexas) y rincones de agua.
	var agua: Dictionary = {}
	for y in range(2, 9):
		for x in range(2, 9):
			var brazo: bool = (x >= 4 and x <= 6) or (y >= 4 and y <= 6)
			if brazo:
				agua[Vector2i(x, y)] = true
	var bordes: Array = _bordes(agua)
	var mat := StandardMaterial3D.new()
	OrillaNatural.ESQUINAS_REDONDAS = false
	var antes: Dictionary = OrillaNatural.construir(bordes, LADO, 0.995, mat, mat)
	OrillaNatural.ESQUINAS_REDONDAS = true
	var desp: Dictionary = OrillaNatural.construir(bordes, LADO, 0.995, mat, mat)
	_ok("3 con esquinas redondas hay más triángulos", int(desp["tris"]) > int(antes["tris"]), "%d → %d" % [antes["tris"], desp["tris"]])
	for par in [["antes", antes], ["ahora", desp]]:
		var m: ArrayMesh = (par[1] as Dictionary)["malla"]
		var abajo: int = 0
		var total: int = 0
		var ej: String = ""
		for c in _caras(m, 0):
			var n: Vector3 = c[0]
			if n.length() < 0.5:
				continue
			total += 1
			if n.y < 0.0:
				abajo += 1
				if ej.length() < 300:
					ej += " %s@(%.1f,%.1f)" % [str(n.snappedf(0.01)), (c[1] as Vector3).x / LADO, (c[1] as Vector3).z / LADO]
		_ok("1 (%s) la playa mira hacia arriba" % par[0], abajo == 0, "%d de %d caras miran abajo%s" % [abajo, total, ej])
		var abajo_t: int = 0
		var total_t: int = 0
		for c in _caras(m, 1):
			var n2: Vector3 = c[0]
			if n2.length() < 0.5:
				continue
			total_t += 1
			if n2.y < 0.0:
				abajo_t += 1
		_ok("2 (%s) el talud mira hacia arriba" % par[0], abajo_t == 0, "%d de %d" % [abajo_t, total_t])
	# 4. Visto desde arriba: en el rincón del agua (4,2) (tierra al norte y al oeste) y en la esquina de tierra (4,4) (la casilla (3,3) es tierra y da al agua por el este
	#    y por el sur), cuántos puntos de una rejilla de 0,1 u tienen arena por encima del agua. Redondear añade arena en el rincón y la esquina deja de recogerse.
	for nivel in [0.995, 1.02]:
		var n_antes: Array = _arena(antes["malla"], nivel)
		var n_desp: Array = _arena(desp["malla"], nivel)
		_ok("4 (agua a %.3f) el rincón del agua gana arena en arco" % nivel, n_desp[0] > n_antes[0], "%d → %d puntos" % [n_antes[0], n_desp[0]])
		_ok("4 (agua a %.3f) la esquina de tierra ya no se recoge" % nivel, n_desp[1] > n_antes[1], "%d → %d puntos" % [n_antes[1], n_desp[1]])
	# 5. ORILLA EN U (4/12): el perfil de cada orilla, con playa muy corta (roca de la cueva) y ancha (playa del bosque).
	for caso in [["corta (cueva)", 0.03, 0.40], ["media", 0.30, 0.80], ["ancha (bosque)", 0.88, 1.06]]:
		var pu: Array = OrillaNatural.perfil(float(caso[1]), float(caso[2]), 1.035, 0.995, 0.095)
		var pts: Array = []
		for q in pu[0]:
			pts.append(q)
		for q2 in pu[1]:
			pts.append(q2[0])
		var baja: bool = true
		var dentro: bool = false
		var salto: float = 0.0
		var pend_prev: float = 0.0
		for i in range(1, pts.size()):
			var p0: Vector2 = pts[i - 1]
			var p1: Vector2 = pts[i]
			if p1.y > p0.y + 1e-5:
				baja = false
			if p1.x - p0.x > 1e-5:
				var pend: float = (p1.y - p0.y) / (p1.x - p0.x)
				if i > 1:
					salto = maxf(salto, absf(pend - pend_prev))
				pend_prev = pend
		for q in pts:
			if (q as Vector2).x < -1e-5:
				dentro = true
		var ini: Vector2 = pts[0]
		var seg: Vector2 = pts[1]
		var fin: Vector2 = pts[pts.size() - 1]
		var ante: Vector2 = pts[pts.size() - 2]
		_ok("5 U %s: baja siempre, sale del canto (x=0, sobre la cara) y no entra en el bloque" % caso[0], baja and not dentro and absf(ini.x) < 1e-5 and ini.y >= 1.035, "inicio %s" % str(ini))
		# Pendiente media de cada segmento: la de salida (primero) y la de llegada (último) son mucho menores que la más empinada (la curva se redondea en los dos extremos).
		var maxima: float = 0.0
		for i in range(1, pts.size()):
			var d: Vector2 = (pts[i] as Vector2) - (pts[i - 1] as Vector2)
			if d.x > 1e-5:
				maxima = maxf(maxima, -d.y / d.x)
		var sal: float = (ini.y - seg.y) / maxf(seg.x - ini.x, 1e-4)
		var lle: float = (ante.y - fin.y) / maxf(fin.x - ante.x, 1e-4)
		_ok("5 U %s: sale y llega redondeada (pendiente en los extremos < 45 %% de la máxima)" % caso[0], sal < maxima * 0.45 and lle < maxima * 0.45,
				"salida %.2f · llegada %.2f · máxima %.2f" % [sal, lle, maxima])
	OrillaNatural.ESQUINAS_REDONDAS = true
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)

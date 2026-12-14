extends SceneTree
## ContornoAltura (11/12): el contorno suavizado de las alturas, sin nodos ni escena. Casillas altas → bordes → cadenas con las
## esquinas redondeadas. Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_contorno_altura.gd

const S: float = 2.3
const NIVEL: float = 1.035
const ALTO0: float = 1.035
const DIRS: Array = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


## Bordes de una región alta (casilla → nivel). `bajo_de`: Callable(c_baja) -> nivel de la vecina (por defecto 0).
func _bordes(region: Dictionary, bajo_de: Callable = Callable()) -> Array:
	var res: Array = []
	for c in region:
		var n: int = int(region[c])
		for v in DIRS:
			var vec: Vector2i = (c as Vector2i) + (v as Vector2i)
			var nv: int = int(region.get(vec, bajo_de.call(vec) if bajo_de.is_valid() else 0))
			if nv >= n:
				continue
			res.append({"c": c, "v": v, "y_alto": ALTO0 + float(n) * NIVEL, "y_bajo": ALTO0 + float(nv) * NIVEL})
	return res


func _rect(x0: int, y0: int, x1: int, y1: int, n: int = 1) -> Dictionary:
	var r: Dictionary = {}
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			r[Vector2i(x, y)] = n
	return r


func _cuenta(es: Array, tipo: String) -> int:
	var n: int = 0
	for e in es:
		if String(e["tipo"]) == tipo:
			n += 1
	return n


func _cerradas(cs: Array) -> int:
	var n: int = 0
	for c in cs:
		if bool(c["cerrada"]):
			n += 1
	return n


## Distancia de un punto a un segmento.
func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## Comprobaciones comunes (5 y 6): cerca de la rejilla, normales hacia lo bajo, los rectos sobre la línea de rejilla.
func _comunes(nombre: String, region: Dictionary, bordes: Array, cs: Array) -> void:
	var segs: Array = []
	for b in bordes:
		var c: Vector2i = b["c"]
		var v: Vector2i = b["v"]
		var t := Vector2(-v.y, v.x)
		var medio := (Vector2(c) + Vector2(0.5, 0.5) + Vector2(v) * 0.5) * S
		segs.append([medio - t * S * 0.5, medio + t * S * 0.5])
	var lejos: float = 0.0
	var normal_mal: int = 0
	var recto_fuera: float = 0.0
	var puntos: int = 0
	for ch in cs:
		var ps: PackedVector2Array = ch["puntos"]
		var ns: PackedVector2Array = ch["normales"]
		var ts: PackedInt32Array = ch["tipos"]
		for i in ps.size():
			puntos += 1
			var d: float = 1000000.0
			for sg in segs:
				d = minf(d, _dist_seg(ps[i], sg[0], sg[1]))
			lejos = maxf(lejos, d)
			if absf(ns[i].length() - 1.0) > 0.001:
				normal_mal += 1
			# Recto: el punto + normal·0,1 cae fuera de la región alta. Arco: en una esquina saliente el arco está hasta 0,25 u DENTRO de la
			# casilla alta (0,1 no sale de ella, y en dos casillas diagonales 0,4 cae en la otra casilla alta), así que se mira que la normal
			# apunte como el lado bajo del borde más cercano (cos ≥ 0,69, el arco llega a 45°).
			if ts[i] == ContornoAltura.PUNTO_RECTO:
				var q: Vector2 = ps[i] + ns[i] * 0.1
				if region.has(Vector2i(int(floorf(q.x / S)), int(floorf(q.y / S)))):
					normal_mal += 1
			else:
				var mejor: float = 1000000.0
				var cos_mejor: float = -1.0
				for k in segs.size():
					var dd: float = _dist_seg(ps[i], segs[k][0], segs[k][1])
					if dd < mejor - 0.0001:
						mejor = dd
						cos_mejor = ns[i].dot(Vector2((bordes[k]["v"] as Vector2i)))
					elif dd < mejor + 0.0001:
						cos_mejor = maxf(cos_mejor, ns[i].dot(Vector2((bordes[k]["v"] as Vector2i))))
				if cos_mejor < 0.69:
					normal_mal += 1
			if ts[i] == ContornoAltura.PUNTO_RECTO:
				var fx: float = absf(ps[i].x / S - roundf(ps[i].x / S)) * S
				var fy: float = absf(ps[i].y / S - roundf(ps[i].y / S)) * S
				recto_fuera = maxf(recto_fuera, minf(fx, fy))
	_ok(nombre + " 5a cada punto a ≤ 0,25 de la rejilla", lejos <= 0.25 + 0.001, "máx %.4f (%d puntos)" % [lejos, puntos])
	_ok(nombre + " 5b normales unitarias hacia el lado bajo", normal_mal == 0, "%d mal" % normal_mal)
	_ok(nombre + " 6 los puntos rectos están sobre la línea de rejilla", recto_fuera < 0.0001, "máx %.5f" % recto_fuera)


func _initialize() -> void:
	# 1. Una casilla sola.
	var r1 := _rect(5, 5, 5, 5)
	var b1 := _bordes(r1)
	var c1 := ContornoAltura.cadenas(b1, S)
	var e1 := ContornoAltura.esquinas(b1, S)
	_ok("1 una casilla: 1 cadena cerrada", c1.size() == 1 and _cerradas(c1) == 1, "%d cadenas" % c1.size())
	_ok("1 una casilla: 4 salientes y 0 rincones", _cuenta(e1, "saliente") == 4 and _cuenta(e1, "rincon") == 0, "%d/%d" % [_cuenta(e1, "saliente"), _cuenta(e1, "rincon")])
	_ok("1 la celda de cada saliente es la casilla alta", e1.all(func(e): return e["celda"] == Vector2i(5, 5)))
	_comunes("1", r1, b1, c1)

	# 2. Una L de 3 casillas.
	var r2: Dictionary = {Vector2i(5, 5): 1, Vector2i(6, 5): 1, Vector2i(5, 6): 1}
	var b2 := _bordes(r2)
	var c2 := ContornoAltura.cadenas(b2, S)
	var e2 := ContornoAltura.esquinas(b2, S)
	_ok("2 una L: 1 cadena cerrada", c2.size() == 1 and _cerradas(c2) == 1, "%d cadenas" % c2.size())
	_ok("2 una L: 5 salientes y 1 rincón", _cuenta(e2, "saliente") == 5 and _cuenta(e2, "rincon") == 1, "%d/%d" % [_cuenta(e2, "saliente"), _cuenta(e2, "rincon")])
	for e in e2:
		if String(e["tipo"]) == "rincon":
			_ok("2 el rincón cubre la esquina de la casilla BAJA (6,6)", e["celda"] == Vector2i(6, 6), str(e["celda"]))
	_comunes("2", r2, b2, c2)

	# 3. Dos casillas que solo se tocan en diagonal.
	var r3: Dictionary = {Vector2i(5, 5): 1, Vector2i(6, 6): 1}
	var b3 := _bordes(r3)
	var c3 := ContornoAltura.cadenas(b3, S)
	var e3 := ContornoAltura.esquinas(b3, S)
	_ok("3 diagonal: 2 cadenas cerradas", c3.size() == 2 and _cerradas(c3) == 2, "%d cadenas" % c3.size())
	_ok("3 diagonal: 8 salientes y 0 rincones", _cuenta(e3, "saliente") == 8 and _cuenta(e3, "rincon") == 0, "%d/%d" % [_cuenta(e3, "saliente"), _cuenta(e3, "rincon")])
	_comunes("3", r3, b3, c3)

	# 4. Rectángulo 3×2 a nivel 1: al este de x=6 el suelo de abajo es el nivel −1 (otro y_bajo). La cadena se abre ahí.
	var r4 := _rect(5, 5, 7, 6)
	var b4 := _bordes(r4, func(c: Vector2i): return -1 if c.x >= 7 else 0)
	var c4 := ContornoAltura.cadenas(b4, S)
	var e4 := ContornoAltura.esquinas(b4, S)
	_ok("4 cambio de y_bajo: dos cadenas abiertas", c4.size() == 2 and _cerradas(c4) == 0, "%d cadenas, %d cerradas" % [c4.size(), _cerradas(c4)])
	var extremos_en_rejilla: bool = true
	for ch in c4:
		var ps: PackedVector2Array = ch["puntos"]
		for p in [ps[0], ps[ps.size() - 1]]:
			if absf(p.x / S - roundf(p.x / S)) > 0.0001 or absf(p.y / S - roundf(p.y / S)) > 0.0001:
				extremos_en_rejilla = false
	_ok("4 los extremos abiertos no se redondean (están en un vértice de la rejilla)", extremos_en_rejilla)
	# 4 esquinas: el suelo de al lado de x ≥ 7 (este, y también el norte y el sur de la casilla (7,·)) es el nivel −1. Cadena del oeste (NO y SO)
	# y cadena del este (SE y NE): las 4 esquinas del rectángulo están dentro de una cadena; los dos cortes (mitad norte, mitad sur) no tienen arco.
	_ok("4 se redondean las 4 esquinas y los cortes no", _cuenta(e4, "saliente") == 4 and _cuenta(e4, "rincon") == 0, "%d salientes" % _cuenta(e4, "saliente"))
	_comunes("4", r4, b4, c4)

	# 6. Un tramo recto largo: una fila de 10 casillas. Sus puntos rectos están en la línea de rejilla y hay 2 salientes en cada extremo.
	var r6 := _rect(2, 5, 11, 5)
	var b6 := _bordes(r6)
	var c6 := ContornoAltura.cadenas(b6, S)
	var e6 := ContornoAltura.esquinas(b6, S)
	_ok("6 fila larga: 1 cadena cerrada, 4 salientes", c6.size() == 1 and _cuenta(e6, "saliente") == 4, "%d cadenas" % c6.size())
	_comunes("6", r6, b6, c6)

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

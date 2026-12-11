class_name ContornoAltura
extends RefCounted
## CONTORNO SUAVIZADO COMÚN DE LAS ALTURAS (11/12/2026). Hasta hoy la pared de cada terraza (ParedAltura3D) y su tapa iban «por lado de
## casilla»: cada tira acababa en la esquina de la rejilla, con un ángulo de 90° exactos que se ve de papel doblado. Aquí se encadenan los
## lados que son la misma pared (misma altura de arriba y de abajo) en polilíneas y se redondean sus esquinas con un arco. Es solo dibujo:
## la lógica (alturas por casilla, pisable, colisión) no cambia y no se toca `Terreno3D`.
## Sin nodos: funciones estáticas sobre la misma lista de bordes que ya usan ParedAltura3D y BordePiedras3D,
##   {"c": casilla alta, "v": dirección hacia la casilla baja, "y_alto", "y_bajo"} (y absolutas).
##
## Convención: cada borde es un segmento de la línea de rejilla (el lado `v` de la casilla `c`) recorrido con t = perp(v) = (−v.y, v.x), que deja
## SIEMPRE la casilla alta al mismo lado. Por eso un giro `cross(t, t2) > 0` es una esquina SALIENTE (la pared gira alrededor de la misma casilla
## alta) y `< 0` un RINCÓN (el suelo bajo se mete entre tres casillas altas).

## Interruptor para comparar con lo de antes (lo usan ParedAltura3D, la tapa de las terrazas y el lab de alturas).
static var activo: bool = true
## Radio del arco. 0,6 porque el arco se separa de la esquina de la rejilla como mucho 0,414·r = 0,25 u, el radio del cuerpo de la jugadora
## (`Terreno3D.FuenteSolidez.RADIO_CUERPO`): ni se la ve de pie en el aire en una esquina saliente ni metida en la roca en un rincón.
const RADIO_ESQUINA: float = 0.6
const TOL_Y: float = 0.01          ## dos bordes son la misma pared si sus y_alto e y_bajo difieren menos que esto
## Tipos de punto de una cadena (campo "tipos").
const PUNTO_RECTO: int = 0
const PUNTO_SALIENTE: int = 1
const PUNTO_RINCON: int = 2


## Cadenas de pared. Cada una: {
##   "puntos": PackedVector2Array (XZ en mundo), "normales": PackedVector2Array (unitarias, hacia el lado BAJO; en un arco, la radial;
##   en un vértice recto, la del tramo), "cerrada": bool (sin repetir el primer punto al final), "y_alto", "y_bajo",
##   y, para quien quiera tratar distinto los arcos: "tipos": PackedInt32Array (PUNTO_RECTO / PUNTO_SALIENTE / PUNTO_RINCON) y
##   "u": PackedFloat32Array (posición 0…1 dentro de su arco; 0 en los rectos) }.
## Los extremos de una cadena ABIERTA (cambia la altura, o la pared acaba en un «#» o en el borde del mapa) no se redondean: quedan en la
## rejilla para casar con la pared de al lado.
static func cadenas(bordes: Array, casilla: float, radio: float = RADIO_ESQUINA, muestras_arco: int = 6) -> Array:
	return _calcular(bordes, casilla, radio, muestras_arco)["cadenas"]


## Los arcos de esquina de las mismas cadenas (`cadenas` y `esquinas` salen del mismo cálculo; llamar a las dos es barato). Cada uno: {
##   "tipo": "saliente" | "rincon", "vertice": Vector2 (la esquina de la rejilla, en mundo),
##   "arco": PackedVector2Array (de tangente a tangente, en el sentido de la cadena), "normales": PackedVector2Array (hacia lo bajo),
##   "celda": Vector2i (saliente: la casilla ALTA que pierde la punta; rincón: la casilla BAJA cuya esquina se cubre),
##   "alta": Vector2i (la casilla alta del borde de entrada: su letra da el color a la tapa), "y_alto", "y_bajo" }.
static func esquinas(bordes: Array, casilla: float, radio: float = RADIO_ESQUINA, muestras_arco: int = 6) -> Array:
	return _calcular(bordes, casilla, radio, muestras_arco)["esquinas"]


static func _clave(c: Vector2i, v: Vector2i) -> String:
	return "%d,%d,%d,%d" % [c.x, c.y, v.x, v.y]


static func _misma_pared(a: Dictionary, b: Dictionary) -> bool:
	return absf(float(a["y_alto"]) - float(b["y_alto"])) < TOL_Y and absf(float(a["y_bajo"]) - float(b["y_bajo"])) < TOL_Y


static func _calcular(bordes: Array, casilla: float, radio: float, muestras_arco: int) -> Dictionary:
	var segs: Array[Dictionary] = []
	var por_clave: Dictionary = {}
	for b in bordes:
		var c: Vector2i = b["c"]
		var v: Vector2i = b["v"]
		var t := Vector2i(-v.y, v.x)
		var m2: Vector2i = c * 2 + Vector2i(1, 1) + v          # punto medio del lado, ×2 (para no salir de los enteros)
		segs.append({"c": c, "v": v, "t": t, "ini": (m2 - t) / 2, "fin": (m2 + t) / 2,
			"y_alto": float(b["y_alto"]), "y_bajo": float(b["y_bajo"]), "sig": -1, "ant": -1})
		por_clave[_clave(c, v)] = segs.size() - 1
	# Encadenado. Prioridad en cada vértice: 1 esquina saliente (misma casilla), 2 recto (la vecina a lo largo), 3 rincón.
	# Tres pasadas para que una prioridad alta de un borde no le quite el sitio a otra más baja de otro.
	for pasada in 3:
		for i in segs.size():
			var s: Dictionary = segs[i]
			if int(s["sig"]) != -1:
				continue
			var c: Vector2i = s["c"]
			var v: Vector2i = s["v"]
			var t: Vector2i = s["t"]
			var j: int = -1
			match pasada:
				0:
					# la pared gira dentro de la misma casilla alta: el otro lado que empieza donde éste acaba
					for w in [Vector2i(-t.x, -t.y), t]:
						var k: Variant = por_clave.get(_clave(c, w))
						if k != null and segs[int(k)]["ini"] == s["fin"]:
							j = int(k)
							break
				1:
					j = int(por_clave.get(_clave(c + t, v), -1))
				2:
					j = int(por_clave.get(_clave(c + t + v, Vector2i(-t.x, -t.y)), -1))
			if j < 0 or j == i or int(segs[j]["ant"]) != -1 or segs[j]["ini"] != s["fin"] or not _misma_pared(s, segs[j]):
				continue
			s["sig"] = j
			segs[j]["ant"] = i
	# Recorrido: primero las cadenas abiertas (empiezan donde no hay anterior), luego lo que quede son ciclos.
	var visto: Dictionary = {}
	var cadenas: Array = []
	var esquinas: Array = []
	for i in segs.size():
		if int(segs[i]["ant"]) == -1:
			_recorrer(segs, i, false, visto, casilla, radio, muestras_arco, cadenas, esquinas)
	for i in segs.size():
		if not visto.has(i):
			_recorrer(segs, i, true, visto, casilla, radio, muestras_arco, cadenas, esquinas)
	return {"cadenas": cadenas, "esquinas": esquinas}


static func _recorrer(segs: Array[Dictionary], inicio: int, cerrada: bool, visto: Dictionary, casilla: float, radio: float,
		muestras_arco: int, cadenas: Array, esquinas: Array) -> void:
	var orden: Array[int] = []
	var i: int = inicio
	while i != -1 and not visto.has(i):
		visto[i] = true
		orden.append(i)
		i = int(segs[i]["sig"])
	var n: int = orden.size()
	# Vértices de la polilínea: el inicio de cada tramo (+ el final del último si la cadena es abierta).
	var verts: Array[Vector2i] = []
	for k in n:
		verts.append(segs[orden[k]]["ini"])
	if not cerrada:
		verts.append(segs[orden[n - 1]]["fin"])
	var nv: int = verts.size()
	var puntos := PackedVector2Array()
	var normales := PackedVector2Array()
	var tipos := PackedInt32Array()
	var us := PackedFloat32Array()
	for k in nv:
		var p := Vector2(verts[k]) * casilla
		var abierto_ini: bool = (not cerrada) and k == 0
		var abierto_fin: bool = (not cerrada) and k == nv - 1
		# tramo que llega (ant) y tramo que sale (sig) de este vértice
		var s_in: Dictionary = {}
		var s_out: Dictionary = {}
		if not abierto_ini:
			s_in = segs[orden[(k - 1 + n) % n]]
		if not abierto_fin:
			s_out = segs[orden[k % n]]
		if abierto_ini or abierto_fin:
			var sg: Dictionary = s_out if abierto_ini else s_in
			puntos.append(p)
			normales.append(Vector2(sg["v"]))
			tipos.append(PUNTO_RECTO)
			us.append(0.0)
			continue
		var d_in := Vector2(s_in["t"])
		var d_out := Vector2(s_out["t"])
		var n_in := Vector2(s_in["v"])
		var cruz: float = d_in.cross(d_out)
		if absf(cruz) < 0.5:
			puntos.append(p)
			normales.append(n_in)
			tipos.append(PUNTO_RECTO)
			us.append(0.0)
			continue
		# Giro de 90°: arco de radio r tangente a los dos tramos (a r de la esquina por cada uno).
		var v_ant := Vector2(verts[(k - 1 + nv) % nv]) * casilla
		var v_sig := Vector2(verts[(k + 1) % nv]) * casilla
		var r: float = minf(radio, 0.5 * minf(p.distance_to(v_ant), p.distance_to(v_sig)))
		var signo: float = 1.0 if cruz > 0.0 else -1.0
		var t1: Vector2 = p - d_in * r
		var t2: Vector2 = p + d_out * r
		var centro: Vector2 = t1 - n_in * (signo * r)       # saliente: dentro de la casilla alta; rincón: en el suelo bajo
		var u1: Vector2 = t1 - centro
		var u2: Vector2 = t2 - centro
		var m: int = maxi(muestras_arco, 1)
		var arco := PackedVector2Array()
		var norm_arco := PackedVector2Array()
		for q in m + 1:
			var ang: float = float(q) / float(m) * PI * 0.5
			var radial: Vector2 = u1 * cos(ang) + u2 * sin(ang)
			arco.append(centro + radial)
			norm_arco.append((radial / maxf(r, 0.0001)) * signo)
			puntos.append(centro + radial)
			normales.append(norm_arco[q])
			tipos.append(PUNTO_SALIENTE if signo > 0.0 else PUNTO_RINCON)
			us.append(float(q) / float(m))
		var c_in: Vector2i = s_in["c"]
		esquinas.append({"tipo": "saliente" if signo > 0.0 else "rincon", "vertice": p, "arco": arco, "normales": norm_arco,
			"celda": c_in if signo > 0.0 else c_in + (s_in["v"] as Vector2i), "alta": c_in,
			"y_alto": float(s_in["y_alto"]), "y_bajo": float(s_in["y_bajo"])})
	cadenas.append({"puntos": puntos, "normales": normales, "cerrada": cerrada, "tipos": tipos, "u": us,
		"y_alto": float(segs[orden[0]]["y_alto"]), "y_bajo": float(segs[orden[0]]["y_bajo"])})

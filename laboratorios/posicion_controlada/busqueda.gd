extends RefCounted
## ¿Se puede cada reto en cada variante? No se escribe a ojo: se recorre la sala usando el mismo plan y las
## mismas reglas de movimiento que el juego del laboratorio, y se guarda el recorrido que lo consigue.
## Simplificaciones: duran a la vez los dos últimos sólidos y «esperar» los deshace; no se mira el tiempo ni la tinta.

const Plan = preload("plan.gd")
const Mundo = preload("mundo.gd")
const TOPE_ESTADOS: int = 60000

static var _hecho: Dictionary = {}


## {"subir": {se_puede, pasos}, "caja": …, "brasero": …}
static func retos(letra: String) -> Dictionary:
	if not _hecho.has(letra):
		var v: Dictionary = Plan.VARIANTES[letra]
		var r: Dictionary = {"subir": _no(), "caja": _no(), "brasero": _brasero(v)}
		# Sin poder elevarse no hay cima ni caja: andando no se sube un nivel.
		if puede_elevarse(v):
			_recorrer(v, r)
		_hecho[letra] = r
	return _hecho[letra]


static func _no() -> Dictionary:
	return {"se_puede": false, "pasos": []}


static func puede_elevarse(v: Dictionary) -> bool:
	var e: Dictionary = Mundo.nuevo_estado()
	for c: Vector2i in e["alturas"]:
		if not Mundo.libre(e, c):
			continue
		e["jugadora"] = c
		for n in [1, 2]:
			for d in Mundo.DIRS:
				for glifos in [{"altura": n, "posicion": 1}, {"suelo": 1, "flecha": 1, "posicion": 1}]:
					var p: Dictionary = Plan.calcular(glifos, "tierra", c, c, d, e, v)
					if Plan.pisables(p).has(c) and float(p["sube"]) > Mundo.PASO_MAX:
						return true
	return false


## El brasero: basta con encontrar una casilla alcanzable andando desde la que algún lanzamiento lo prenda.
static func _brasero(v: Dictionary) -> Dictionary:
	var inicio: Dictionary = Mundo.nuevo_estado()
	var cola: Array = [[inicio, []]]
	var vistos: Dictionary = {inicio["jugadora"]: true}
	var i: int = 0
	while i < cola.size():
		var e: Dictionary = cola[i][0]
		var pasos: Array = cola[i][1]
		i += 1
		var yo: Vector2i = e["jugadora"]
		for d in Mundo.DIRS:
			for glifos: Dictionary in [{"altura": 1}, {"linea_z": 1}, {"altura": 1, "posicion": _glifos_radio(yo, Mundo.BRASERO, v)}]:
				var p: Dictionary = Plan.calcular(glifos, "fuego", Mundo.BRASERO, yo, d, e, v)
				if p["vale"] and p["enciende"]:
					return {"se_puede": true, "pasos": pasos + [{"lanzar": glifos, "elemento": "fuego", "casilla": Mundo.BRASERO, "dir": d}]}
		for d in Mundo.DIRS:
			var s: Dictionary = _copia(e)
			if Mundo.mover(s, d) and not vistos.has(s["jugadora"]):
				vistos[s["jugadora"]] = true
				cola.append([s, pasos + [{"andar": d}]])
	return _no()


static func _glifos_radio(yo: Vector2i, a: Vector2i, v: Dictionary) -> int:
	return clampi(ceili(Vector2(a - yo).length() - 0.001), 1, 3) if int(v["radio"]) == 0 else 1


static func _copia(e: Dictionary) -> Dictionary:
	var s: Dictionary = e.duplicate()
	s["solidos"] = (e["solidos"] as Dictionary).duplicate()
	return s


static func _recorrer(v: Dictionary, r: Dictionary) -> void:
	var cola: Array = [[Mundo.nuevo_estado(), []]]
	var vistos: Dictionary = {}
	var i: int = 0
	while i < cola.size() and i < TOPE_ESTADOS and not (r["subir"]["se_puede"] and r["caja"]["se_puede"]):
		var e: Dictionary = cola[i][0]
		var pasos: Array = cola[i][1]
		i += 1
		var hijos: Array = []
		for d in Mundo.DIRS:
			var s: Dictionary = _copia(e)
			if Mundo.mover(s, d):
				hijos.append([s, {"andar": d}])
		var yo: Vector2i = e["jugadora"]
		for a: Vector2i in [yo, e["caja"]]:
			if Vector2(a - yo).length() > 3.001:
				continue
			for n in range(1, int(v["niveles"]) + 1):
				var glifos: Dictionary = {"altura": n, "posicion": _glifos_radio(yo, a, v)}
				_probar(e, v, glifos, a, Vector2i.RIGHT, hijos)
		if not (e["solidos"] as Dictionary).is_empty():
			var s: Dictionary = _copia(e)
			(s["solidos"] as Dictionary).clear()
			hijos.append([s, {"esperar": true}])
		for h in hijos:
			var s: Dictionary = h[0]
			var clave: Array = [s["jugadora"], s["caja"], s["solidos"]]
			var k: String = str(clave)
			if vistos.has(k):
				continue
			vistos[k] = true
			var camino: Array = pasos + [h[1]]
			if s["jugadora"] == Mundo.CIMA and not r["subir"]["se_puede"]:
				r["subir"] = {"se_puede": true, "pasos": camino}
			if s["caja"] == Mundo.PLACA and not r["caja"]["se_puede"]:
				r["caja"] = {"se_puede": true, "pasos": camino}
			cola.append([s, camino])


static func _probar(e: Dictionary, v: Dictionary, glifos: Dictionary, a: Vector2i, d: Vector2i, hijos: Array) -> void:
	var p: Dictionary = Plan.calcular(glifos, "tierra", a, e["jugadora"], d, e, v)
	if not p["vale"]:
		return
	var s: Dictionary = _copia(e)
	var solidos: Dictionary = s["solidos"]
	while solidos.size() >= 2:
		solidos.erase(solidos.keys()[0])
	Mundo.aplicar(s, p)
	hijos.append([s, {"lanzar": glifos, "elemento": "tierra", "casilla": a, "dir": d}])

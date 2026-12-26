extends RefCounted
## La sala como datos y sus reglas de movimiento. Sin nodos: la escena, la búsqueda y la prueba leen lo mismo.

const NIVEL_U: float = 2.0                        ## unidades de escena por nivel
const PASO_MAX: float = 0.12                      ## niveles que se suben andando (una losa sí, un nivel no)
const JUGADORA_INICIO := Vector2i(0, 0)
const CAJA_INICIO := Vector2i(0, -2)
const PLACA := Vector2i(1, -2)
const BRASERO := Vector2i(-3, -2)
const TECHO := Vector2i(-2, 1)
const CIMA := Vector2i(4, -1)
const MUROS: Array[Vector2i] = [Vector2i(-2, -1), Vector2i(-2, -2), Vector2i(-2, -3)]
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]


static func alturas() -> Dictionary:
	var a: Dictionary = {}
	for x in range(-5, 6):
		for z in range(-4, 5):
			var h: int = 0
			if (x >= 2 and x <= 4 and (z == 0 or z == 1)) or Vector2i(x, z) == PLACA:
				h = 1
			if x >= 3 and x <= 4 and (z == -2 or z == -1):
				h = 2
			a[Vector2i(x, z)] = h
	return a


static func es_agua(c: Vector2i) -> bool:
	return c.x >= -4 and c.x <= -1 and c.y >= 2 and c.y <= 3


## Estado vivo de la sala. `solidos`: casilla -> {sube (niveles), bloquea}.
static func nuevo_estado() -> Dictionary:
	var agua: Array[Vector2i] = []
	var base: Dictionary = alturas()
	for c: Vector2i in base:
		if es_agua(c):
			agua.append(c)
	return {"alturas": base, "muros": MUROS, "techos": [TECHO], "agua": agua, "brasero": BRASERO,
		"jugadora": JUGADORA_INICIO, "caja": CAJA_INICIO, "solidos": {}}


static func altura(estado: Dictionary, c: Vector2i) -> float:
	var y: float = float((estado["alturas"] as Dictionary).get(c, 0))
	var s: Dictionary = (estado["solidos"] as Dictionary).get(c, {})
	return y + float(s.get("sube", 0.0))


static func libre(estado: Dictionary, c: Vector2i) -> bool:
	if not (estado["alturas"] as Dictionary).has(c) or MUROS.has(c) or c == BRASERO:
		return false
	return not bool((estado["solidos"] as Dictionary).get(c, {}).get("bloquea", false))


## Un paso de la jugadora; empuja la caja si está a su altura. Cambia `estado` y dice si se movió.
static func mover(estado: Dictionary, d: Vector2i) -> bool:
	var yo: Vector2i = estado["jugadora"]
	var sig: Vector2i = yo + d
	if not libre(estado, sig) or altura(estado, sig) > altura(estado, yo) + PASO_MAX:
		return false
	if sig == estado["caja"]:
		var mas: Vector2i = sig + d
		if not libre(estado, mas) or altura(estado, mas) > altura(estado, sig) + PASO_MAX or absf(altura(estado, sig) - altura(estado, yo)) > 0.15:
			return false
		estado["caja"] = mas
	estado["jugadora"] = sig
	return true


## Deja en la sala lo que el plan construye (solo lo sólido cambia el suelo).
static func aplicar(estado: Dictionary, plan: Dictionary) -> void:
	if not bool(plan["vale"]) or not bool(plan["solido"]):
		return
	for c: Vector2i in plan["casillas"]:
		(estado["solidos"] as Dictionary)[c] = {"sube": float(plan["sube"]), "bloquea": bool(plan["bloquea"])}

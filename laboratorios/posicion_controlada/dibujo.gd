extends RefCounted
## El efecto, SOLO desde el plan y con los toys oficiales. `ordenes` es lo que se le pasa a `definir`
## (la prueba mide eso); `crear` lo ejecuta.

const Plan = preload("plan.gd")
const Mundo = preload("mundo.gd")
const C: float = Plan.CELDA


static func mundo_de(c: Vector2i, nivel: float) -> Vector3:
	return Vector3(float(c.x) * C, nivel * Mundo.NIVEL_U, float(c.y) * C)


## Lista de {figura, x, y, z, pos, giro, vuela}. Los toys miran hacia -Z: `x` es medio ancho y `z` medio fondo,
## salvo el haz, que nace en `pos` y mide 2·x de largo.
static func ordenes(plan: Dictionary) -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	if not bool(plan["vale"]):
		return salida
	var cs: Array = plan["casillas"]
	var d: Vector2i = plan["dir"]
	var giro: float = atan2(-float(d.x), -float(d.y))
	var figura: int = Plan.TIPOS[plan["tipo"]]["figura"]
	var alto: float = plan["altura_u"]
	var base: float = plan["base"]
	match String(plan["tipo"]):
		"muro", "muro_tierra":
			var centro: Vector3 = (mundo_de(cs[0], base) + mundo_de(cs[cs.size() - 1], base)) * 0.5
			salida.append(_orden(figura, float(cs.size()) * C * 0.47, alto, C * 0.3, centro, giro))
		"haz":
			var inicio: Vector3 = mundo_de(cs[0], base) - Vector3(d.x, 0.0, d.y) * C * 0.5
			salida.append(_orden(figura, float(cs.size()) * C * 0.5, alto, Hechizo.HAZ_ANCHO * C * 0.5, inicio, giro))
		"flecha", "bola", "toque":
			var r: float = alto * 0.5
			var o: Dictionary = _orden(figura, r, r, r, mundo_de(plan["origen"], base) + Vector3.UP * 1.1, giro)
			o["vuela"] = plan["tipo"] == "flecha"
			salida.append(o)
		_:
			# Las llamas y las grietas de los toys sobresalen de su medida: se piden más estrechas para que queden en el marco.
			var medio: float = C * float({"columna": 0.3, "trampa": 0.3, "pilar": 0.42}.get(plan["tipo"], 0.47))
			for c: Vector2i in cs:
				salida.append(_orden(figura, medio, alto, medio, mundo_de(c, base), giro))
	return salida


static func _orden(figura: int, x: float, y: float, z: float, pos: Vector3, giro: float) -> Dictionary:
	return {"figura": figura, "x": x, "y": y, "z": z, "pos": pos, "giro": giro, "vuela": false}


## Qué casillas tapa de verdad lo que se ha pedido dibujar (para comprobar que coincide con el plan).
static func casillas_dibujadas(plan: Dictionary) -> Array[Vector2i]:
	var salida: Array[Vector2i] = []
	for o in ordenes(plan):
		var frente := Vector2(-sin(o["giro"]), -cos(o["giro"]))
		var lado := Vector2(-frente.y, frente.x)
		var p := Vector2(o["pos"].x, o["pos"].z)
		var es_haz: bool = o["figura"] == Plan.HAZ
		var alcance: int = ceili(maxf(2.0 * float(o["x"]) if es_haz else float(o["x"]), float(o["z"])) / C) + 1
		var medio := Vector2i(roundi(p.x / C), roundi(p.y / C))
		for x in range(medio.x - alcance, medio.x + alcance + 1):
			for z in range(medio.y - alcance, medio.y + alcance + 1):
				var rel: Vector2 = Vector2(x, z) * C - p
				var f: float = rel.dot(frente)
				var dentro: bool = f >= -0.01 and f <= 2.0 * float(o["x"]) + 0.01 and absf(rel.dot(lado)) <= 0.01 if es_haz \
					else absf(f) <= float(o["z"]) + 0.01 and absf(rel.dot(lado)) <= float(o["x"]) + 0.01
				if dentro and not salida.has(Vector2i(x, z)):
					salida.append(Vector2i(x, z))
	return salida


static func crear(plan: Dictionary, padre: Node3D) -> Array[Node3D]:
	var nodos: Array[Node3D] = []
	for o in ordenes(plan):
		var toy: Node3D
		match String(plan["elemento"]):
			"agua":
				toy = AguaToy.new()
			"fuego":
				toy = FuegoToy.new()
			_:
				toy = TierraToy.new()
		toy.call("definir", o["figura"], o["x"], o["y"], o["z"], o["vuela"])
		toy.position = o["pos"]
		toy.rotation.y = o["giro"]
		padre.add_child(toy)
		toy.call("lanzar", float(plan["dura"]))
		nodos.append(toy)
	return nodos

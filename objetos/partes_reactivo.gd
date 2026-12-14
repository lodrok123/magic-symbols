class_name PartesReactivo
extends RefCounted
## PARTES DE UN REACTIVO (15/12/2026, RF04 de docs/PLAN_REACTIVIDAD_2026-12-14.md). Una pieza puede resolver un impacto POR PARTE cuando la parte tocada cambia el
## resultado (el agua de un cuenco frente a su piedra; las palas de un molino frente a su eje). No es herencia ni un sistema de subobjetos: es una lista corta de
## cajas con nombre, propia de cada tipo, y una pregunta: «¿en qué parte ha dado esto?».
##
## Es OPCIONAL por pieza: sin pedirlo, la pieza sigue con su receptor único de siempre (el plan: «mantener el contrato anterior»).
##   · Reactivo3D: retoque de papeles `+por_partes` (hoy solo el cuenco tiene partes definidas: `Reactivo3D.PARTES_POR_TIPO`).
##   · Molino3D: `partes=si` en su línea del mapa (`Molino3D.PARTES`).
##
## DEFINICIÓN: Array en orden de PRIORIDAD. Cada parte: {"id": String, "cajas": [[centro: Vector3, media: Vector3], …], "cambia": {reaccion: otra}}.
##   · `cajas`: en coordenadas LOCALES de la pieza; `media` son los semilados.
##   · `cambia` (opcional): la reacción que la pieza iba a tener y la que tiene si el impacto da en esta parte ("" = no pasa nada). Lo que no se nombra, no cambia:
##     así una parte solo decide donde de verdad hay otra decisión.
## REGLAS (los controles del plan):
##   · Un impacto con área que toca dos partes se resuelve en UNA, la de más prioridad (`resolver`), y la pieza reacciona una sola vez.
##   · Si a una pieza le llegan dos avisos del mismo impacto (dos colisiones del mismo hechizo en el mismo paso), el segundo se descarta (`consumir`).
##   · Un punto que no cae en ninguna caja, o un impacto sin punto conocido, no resuelve parte ("" ): la pieza hace lo de siempre.

## Las partes tocadas por un punto (o por una esfera de radio `radio`), en el orden de la definición.
static func tocadas(defs: Array, p_local: Vector3, radio: float = 0.0) -> PackedStringArray:
	var res := PackedStringArray()
	for d in defs:
		var parte: Dictionary = d
		for caja in (parte.get("cajas", []) as Array):
			var c: Vector3 = (caja as Array)[0]
			var m: Vector3 = (caja as Array)[1]
			var dx: Vector3 = (p_local - c).abs() - m
			if dx.x <= radio and dx.y <= radio and dx.z <= radio:
				res.append(String(parte.get("id", "")))
				break
	return res


## La parte en la que se resuelve el impacto: la primera tocada ("" si ninguna).
static func resolver(defs: Array, p_local: Vector3, radio: float = 0.0) -> String:
	var t: PackedStringArray = tocadas(defs, p_local, radio)
	return t[0] if not t.is_empty() else ""


## La reacción que queda tras pasar por la parte: la que `cambia` diga, o la misma.
static func reaccion_en(defs: Array, parte: String, reaccion: String) -> String:
	for d in defs:
		if String((d as Dictionary).get("id", "")) == parte:
			var cambia: Dictionary = (d as Dictionary).get("cambia", {}) as Dictionary
			return String(cambia[reaccion]) if cambia.has(reaccion) else reaccion
	return reaccion


## ¿Es la primera vez que `dueno` ve este impacto? `clave` identifica el impacto (ver `clave_de`). true = adelante; false = ya se consumió.
static func consumir(dueno: Object, clave: String) -> bool:
	if clave == "":
		return true
	if String(dueno.get_meta("_impacto_parte", "")) == clave:
		return false
	dueno.set_meta("_impacto_parte", clave)
	return true


## Clave de un impacto: el hechizo vivo que lo trae y el paso físico. Sin hechizo no hay clave ("" ): no se deduplica (dos flechas sueltas son dos impactos).
static func clave_de(hechizo: Object) -> String:
	if hechizo == null:
		return ""
	return "%d@%d" % [hechizo.get_instance_id(), Engine.get_physics_frames()]


## Defectos de una definición (para el validador): sin id, id repetido, sin cajas, caja de lado nulo, `cambia` hacia una reacción que no existe.
static func errores(defs: Array, reacciones_validas: Array = []) -> PackedStringArray:
	var res := PackedStringArray()
	var vistos: Dictionary = {}
	for d in defs:
		if not d is Dictionary:
			res.append("una parte no es un diccionario")
			continue
		var id: String = String((d as Dictionary).get("id", ""))
		if id == "":
			res.append("parte sin id")
		elif vistos.has(id):
			res.append("id de parte repetido «%s»" % id)
		vistos[id] = true
		var cajas: Array = (d as Dictionary).get("cajas", []) as Array
		if cajas.is_empty():
			res.append("la parte «%s» no tiene cajas" % id)
		for caja in cajas:
			if not caja is Array or (caja as Array).size() != 2 or not (caja as Array)[1] is Vector3:
				res.append("la parte «%s» tiene una caja mal escrita" % id)
			elif ((caja as Array)[1] as Vector3).x <= 0.0 or ((caja as Array)[1] as Vector3).y <= 0.0 or ((caja as Array)[1] as Vector3).z <= 0.0:
				res.append("la parte «%s» tiene una caja de lado nulo" % id)
		for k in ((d as Dictionary).get("cambia", {}) as Dictionary):
			var hacia: String = String(((d as Dictionary)["cambia"] as Dictionary)[k])
			if not reacciones_validas.is_empty() and ((not reacciones_validas.has(String(k))) or (hacia != "" and not reacciones_validas.has(hacia))):
				res.append("la parte «%s» cambia «%s» → «%s»: reacción desconocida" % [id, k, hacia])
	return res

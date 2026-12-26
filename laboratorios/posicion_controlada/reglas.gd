extends RefCounted
## Por qué no vale un lanzamiento (se pregunta antes de cobrar). Puro: solo lee el plan y el mundo.

const Mundo = preload("mundo.gd")


static func motivo(plan: Dictionary, glifos: Dictionary, jugadora: Vector2i, mundo: Dictionary, variante: Dictionary, glifos_validos: Array[String], radio: int) -> String:
	if _total(glifos) > Hechizo.MAX_GLIFOS:
		return "Máximo %d glifos" % Hechizo.MAX_GLIFOS
	var forma: String = ""
	for g in glifos_validos:
		var f: String = Sigils.forma_de(g) if int(glifos.get(g, 0)) > 0 else ""
		if f == "":
			continue
		if forma != "" and f != forma:
			return "Una sola forma: %s o %s" % [forma.capitalize(), f.capitalize()]
		forma = f
	var altura: int = int(glifos.get("altura", 0))
	if altura > 2:
		return "Altura llega como mucho a ×2"
	if altura > int(variante["niveles"]):
		return "En esta variante solo Altura ×1"
	var o: Vector2i = plan["origen"]
	var alturas: Dictionary = mundo["alturas"]
	if not alturas.has(o):
		return "Fuera de la sala"
	if (mundo["muros"] as Array).has(o):
		return "Hay un muro"
	if int(glifos.get("posicion", 0)) > 0:
		if o == jugadora and not bool(variante["bajo_pies"]):
			return "Aquí no vale bajo tus pies"
		if Vector2(o - jugadora).length() > float(radio) + 0.001:
			return "Fuera del radio"
		if not _se_ve(mundo, jugadora, o):
			return "Sin línea de visión"
	var cs: Array = plan["casillas"]
	if cs.is_empty():
		return "No hay dónde tender el suelo"
	for c: Vector2i in cs:
		if not alturas.has(c) or (mundo["muros"] as Array).has(c):
			return "No cabe ahí"
	var tipo: String = plan["tipo"]
	if (bool(plan["solido"]) or tipo == "columna") and int(plan["niveles"]) > 0:
		for c: Vector2i in cs:
			if (mundo["techos"] as Array).has(c):
				return "Techo bajo"
	if not bool(plan["solido"]):
		return ""
	for c: Vector2i in cs:
		if absf(float(alturas[c]) - float(alturas[o])) > 0.05:
			return "La base tiene que ser plana"
		if (mundo["solidos"] as Dictionary).has(c):
			return "No se puede apilar"
		if c == mundo["brasero"]:
			return "El brasero ocupa la casilla"
		if (mundo["agua"] as Array).has(c):
			return "Sobre el agua no se sostiene"
		if bool(plan["bloquea"]) and (c == jugadora or c == mundo["caja"]):
			return "Hay alguien ahí"
	if float(alturas[o]) + float(plan["sube"]) > 2.0 + 0.15:
		return "Límite de dos niveles"
	return ""


static func _se_ve(mundo: Dictionary, desde: Vector2i, a: Vector2i) -> bool:
	var ojo := Vector3(desde.x, Mundo.altura(mundo, desde) + 0.75, desde.y)
	var fin := Vector3(a.x, Mundo.altura(mundo, a) + 0.1, a.y)
	for i in range(1, 32):
		var p: Vector3 = ojo.lerp(fin, float(i) / 32.0)
		var c := Vector2i(roundi(p.x), roundi(p.z))
		if c != desde and c != a and ((mundo["muros"] as Array).has(c) or Mundo.altura(mundo, c) > p.y + 0.005):
			return false
	return true


static func _total(glifos: Dictionary) -> int:
	var n: int = 0
	for g in glifos:
		n += int(glifos[g])
	return n

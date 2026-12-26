extends RefCounted
## La vida de lo lanzado en la sala: nace (tras la carga), vuela o avanza por las casillas del plan y se deshace.

const Dibujo = preload("dibujo.gd")
const Mundo = preload("mundo.gd")


static func nacer(sala: Node3D, e: Dictionary) -> void:
	e["nacido"] = true
	var p: Dictionary = e["plan"]
	# La carga deja tiempo para moverse: lo sólido se vuelve a comprobar contra quien haya ahora.
	var motivo: String = _ya_no_cabe(sala.estado, p)
	if motivo != "":
		sala.devolver(p, motivo)
		e["anulado"] = true
		e["edad"] = 1000.0
		return
	e["toys"] = Dibujo.crear(p, e["raiz"])
	Mundo.aplicar(sala.estado, p)
	if p["solido"] and not p["bloquea"] and int(p["niveles"]) > 0:
		sala.vista.tapas(e["raiz"], p)
	if p["enciende"]:
		sala.resolver("brasero")


static func _ya_no_cabe(estado: Dictionary, p: Dictionary) -> String:
	if not p["solido"]:
		return ""
	for c: Vector2i in p["casillas"]:
		if (estado["solidos"] as Dictionary).has(c):
			return "No se puede apilar"
		if p["bloquea"] and (c == estado["jugadora"] or c == estado["caja"]):
			return "Hay alguien ahí"
	return ""


static func seguir(sala: Node3D, e: Dictionary, dt: float) -> void:
	var p: Dictionary = e["plan"]
	e["edad"] += dt
	var edad: float = e["edad"]
	if edad < 0.0:
		return
	if not e["nacido"]:
		nacer(sala, e)
	var camino: Array = p["recorrido"]
	var toys: Array = e["toys"]
	var dura: float = p["dura"]
	if not camino.is_empty() and not toys.is_empty():
		# Lo que vuela o avanza recorre las casillas del plan.
		var t: float = clampf(edad / 0.16, 0.0, float(camino.size()))
		var i: int = mini(int(t), camino.size() - 1)
		var antes: Vector2i = p["origen"] if i == 0 else camino[i - 1]
		var donde: Vector3 = Dibujo.mundo_de(antes, p["base"]).lerp(Dibujo.mundo_de(camino[i], p["base"]), clampf(t - i, 0.0, 1.0))
		var toy: Node3D = toys[0]
		if is_instance_valid(toy):
			toy.position = donde + (Vector3.UP * 1.1 if p["tipo"] == "flecha" else Vector3.ZERO)
		if p["tipo"] == "flecha":
			dura = 0.16 * camino.size()
			if edad >= dura and is_instance_valid(toy) and not e.has("choco"):
				e["choco"] = true
				toy.call("impactar")
				dura += 1.0
			elif e.has("choco"):
				dura += 1.0
	if edad >= dura:
		if p["solido"] and not e.has("anulado"):
			for c: Vector2i in p["casillas"]:
				(sala.estado["solidos"] as Dictionary).erase(c)
		(e["raiz"] as Node3D).queue_free()
		sala.efectos.erase(e)



extends RefCounted
## Cocina: solo junto a una olla encendida (objetos/olla_cocina_3d.gd). Los platos se guardan en la bolsa normal, sin ocupar hebillas, y se comen en cualquier sitio fuera de combate.

static func se_come(id: String) -> bool:
	return id == "baya" or BD.objeto(id).get("uso") == "comer"


static func bloqueo(j: Jugador3D, comer: bool) -> String:
	if not is_instance_valid(j) or not j.is_inside_tree() or j.muerto or j.vida <= 0:
		return "Ahora no puedes cocinar ni comer."
	var arbol := j.get_tree()
	if not Sensacion3D.enemigos_en_combate(j).is_empty() or Partida.jefe_activo(arbol, j, j.mundo):
		return "Espera a que termine el combate."
	for v in arbol.get_nodes_in_group("verraco"):
		if not v is Verraco3D or v.fase == Verraco3D.Fase.MUERTO:
			continue
		if v.fase != Verraco3D.Fase.ACECHA or (j.global_position.distance_to(v.global_position) <= Verraco3D.VISTA_CASILLAS * Terreno3D.casilla and Terreno3D.linea_libre(v.global_position, j.global_position)):
			return "Espera a que termine el combate."
	if comer and j.vida >= Estado.i().vida_max:
		return "Ya tienes toda la vida."
	return ""


static func olla_al_alcance(j: Jugador3D) -> bool:
	for olla in j.get_tree().get_nodes_in_group("olla_cocina"):
		if olla.has_method("al_alcance") and olla.call("al_alcance", j):
			return true
	return false


static func comer(j: Jugador3D, id: String) -> String:
	var aviso := bloqueo(j, true)
	if aviso != "":
		return aviso
	if not se_come(id) or not Estado.i().quitar(id):
		return "No queda ese plato."
	j.curar(float(Objetos.efecto(id)["cura"]))
	return ""


static func preparar(j: Jugador3D, id: String, consumir: bool) -> String:
	var aviso := bloqueo(j, consumir)
	if aviso != "":
		return aviso
	if not olla_al_alcance(j):
		return "Necesitas una olla caliente."
	if not Sintesis.conocidas("cocina").has(id):
		return "Receta desconocida."
	var ingredientes := Sintesis.sugerir(id)
	if not Sintesis.puede(id, ingredientes, "cocina").ok:
		return "Faltan ingredientes en el zurrón."
	if not Sintesis.hacer(id, ingredientes, "cocina", j.curar if consumir else Callable()):
		return "No hay espacio en el zurrón."
	return ""

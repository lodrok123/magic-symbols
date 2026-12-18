extends SceneTree

const ESCENA := "res://escenas/PrototipoTerraFinaCiudad.tscn"
const INICIO := Vector2i(11, 23)
const PUENTES := [Vector2i(15, 10), Vector2i(16, 22)]
const PLAZA := Vector2i(25, 14)

var _fallos := 0


func _initialize() -> void:
	call_deferred("_probar")


func _probar() -> void:
	var escena := load(ESCENA) as PackedScene
	if escena == null:
		push_error("No se pudo cargar el prototipo")
		quit(1)
		return
	var ciudad := escena.instantiate()
	root.add_child(ciudad)
	await process_frame
	await process_frame
	var agua := ciudad.get_node_or_null("AguaFisica") as AguaRender3D
	_comprobar(agua != null and Terreno3D.agua_sim != null, "agua física del proyecto")
	var flujo: Dictionary = agua.proveedor_flujo.call() if agua != null else {}
	_comprobar(flujo.has(Vector2i(11, 0)) and flujo.has(Vector2i(21, 31)), "corriente continua de norte a sur")
	_comprobar(ciudad.get("_jugador") != null and Terreno3D.letra_de(INICIO) == "S", "jugadora en el prototipo")
	var accesibles := _alcance(INICIO)
	for puente in PUENTES:
		var sim := Terreno3D.agua_sim
		_comprobar(Terreno3D.letra_de(puente) == "b" and accesibles.has(puente), "cruce transitable %s" % puente)
		_comprobar(sim != null and sim.es_agua_casilla(puente) and flujo.has(puente), "el río sigue por debajo %s" % puente)
	_comprobar(accesibles.has(PLAZA) and Terreno3D.bloqueada(Vector2i(25, 11)), "la plaza se alcanza y la academia ocupa su solar")
	var barrios := ciudad.get_node("Ciudad")
	var montana := barrios.get_node_or_null("MontanaDelValle") as MeshInstance3D
	_comprobar(montana != null and montana.mesh.get_surface_count() == 1, "montaña continua alrededor del valle")
	var caras := montana.mesh.get_faces() if montana != null else PackedVector3Array()
	var cuevas := barrios.find_children("CasaCueva_*", "Node3D", false, false)
	_comprobar(cuevas.size() == 19, "19 casas-cueva")
	for cueva: Node3D in cuevas:
		var entrada := Terreno3D.celda_de(cueva.position + cueva.basis.z * Terreno3D.casilla)
		var boca := cueva.position + cueva.basis.z * 0.85
		_comprobar(accesibles.has(entrada) and not _montana_tapa_boca(boca, caras), "entrada accesible y despejada de %s" % cueva.name)
	_comprobar(barrios.find_children("CasaTeja_*", "Node3D", false, false).size() == 18, "18 casas de teja")
	_comprobar(ciudad.has_node("Ciudad/Giamonios") and ciudad.has_node("PanoramicaCiudad"), "Giamonios y cámara panorámica")
	print("Terra Fina ciudad · fallos: %d" % _fallos)
	quit(0 if _fallos == 0 else 1)


func _montana_tapa_boca(boca: Vector3, caras: PackedVector3Array) -> bool:
	var origen := boca + Vector3.UP * 60.0
	for i in range(0, caras.size(), 3):
		var punto: Variant = Geometry3D.ray_intersects_triangle(origen, Vector3.DOWN, caras[i], caras[i + 1], caras[i + 2])
		if punto != null and (punto as Vector3).y > boca.y + 0.3:
			return true
	return false


func _alcance(inicio: Vector2i) -> Dictionary:
	var visitadas: Dictionary = {inicio: true}
	var cola: Array[Vector2i] = [inicio]
	var indice := 0
	while indice < cola.size():
		var celda := cola[indice]
		indice += 1
		for paso in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var vecina: Vector2i = celda + paso
			if visitadas.has(vecina) or not Terreno3D.pisable(vecina, 0, false, 0, false):
				continue
			visitadas[vecina] = true
			cola.append(vecina)
	return visitadas


func _comprobar(bien: bool, mensaje: String) -> void:
	if not bien:
		_fallos += 1
	print(("%s  " % ("OK" if bien else "FALLO")) + mensaje)

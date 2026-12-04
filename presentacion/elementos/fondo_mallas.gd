extends RefCounted
## Reutiliza nodos y sus ArrayMesh. La cola limita reconstrucciones; el fondo
## evita reemplazar objetos de escena por cada versión de una región.
var libres: Array[MeshInstance3D] = []
var usados: Array[MeshInstance3D] = []
var creados: int = 0
var reutilizados: int = 0
var limite: int = 256


func tomar(padre: Node) -> MeshInstance3D:
	var nodo: MeshInstance3D
	if libres.is_empty():
		nodo = MeshInstance3D.new()
		nodo.mesh = ArrayMesh.new()
		padre.add_child(nodo)
		creados += 1
	else:
		nodo = libres.pop_back()
		if nodo.get_parent() != padre: nodo.reparent(padre, false)
		reutilizados += 1
	nodo.visible = true
	nodo.transform = Transform3D.IDENTITY
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	usados.append(nodo)
	return nodo


func soltar(nodo: MeshInstance3D) -> void:
	if not is_instance_valid(nodo) or not usados.has(nodo): return
	usados.erase(nodo)
	nodo.visible = false
	nodo.material_override = null
	if libres.size() >= limite: nodo.queue_free()
	else: libres.append(nodo)


func poner(nodo: MeshInstance3D, fuente: ArrayMesh) -> void:
	if not (nodo.mesh is ArrayMesh): nodo.mesh = ArrayMesh.new()
	var destino: ArrayMesh = nodo.mesh
	if fuente == destino: return
	destino.clear_surfaces()
	if fuente != null:
		for i in range(fuente.get_surface_count()):
			destino.add_surface_from_arrays(fuente.surface_get_primitive_type(i), fuente.surface_get_arrays(i))
		destino.custom_aabb = fuente.custom_aabb

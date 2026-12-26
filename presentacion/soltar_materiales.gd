extends RefCounted
## 25/12/2026 · Antes de borrar un modelo que es el ÚNICO dueño de sus materiales (copias puestas por código). Si el modelo nació o se retocó en ese mismo
## fotograma, el material se borraba antes que la pieza y el motor daba «Parameter "material" is null» (4 errores al entrar en Ruinas 01, por los braseros).
## Sin `class_name`: se usa con preload.

static func de(raiz: Node) -> void:
	if raiz == null or not is_instance_valid(raiz):
		return
	var piezas: Array = raiz.find_children("*", "GeometryInstance3D", true, false)
	if raiz is GeometryInstance3D:
		piezas.append(raiz)
	for n in piezas:
		var g := n as GeometryInstance3D
		g.material_override = null
		g.material_overlay = null
		var mi := n as MeshInstance3D
		if mi != null:
			for i in range(mi.get_surface_override_material_count()):
				mi.set_surface_override_material(i, null)

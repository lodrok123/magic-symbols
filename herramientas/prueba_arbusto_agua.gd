extends SceneTree
## Dos arbustos en el mismo lote y otro lote con la misma malla.
const Agua = preload("res://presentacion/arbusto_agua.gd")
var fallos := 0

func comprobar(nombre: String, ok: bool) -> void:
	print("OK " if ok else "FALLO ", nombre)
	if not ok:
		fallos += 1

func _initialize() -> void:
	await process_frame
	var mundo := Node3D.new()
	root.add_child(mundo)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = SphereMesh.new()
	mm.instance_count = 2
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	mm.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3(3,0,0)))
	var con_lote := mm.get_instance_transform(1).origin.x > 2.9
	var arbusto: GeometryInstance3D = MultiMeshInstance3D.new() if con_lote else MeshInstance3D.new()
	if con_lote:
		arbusto.set("multimesh",mm)
	else:
		print("Sin transformaciones de MultiMesh. Se comprueba la malla individual.")
		arbusto.set("mesh",mm.mesh)
		arbusto.position.x=3.0
	mundo.add_child(arbusto)
	var otro := MultiMeshInstance3D.new()
	otro.multimesh = mm
	otro.position.z = 8.0
	mundo.add_child(otro)
	Agua.registrar(arbusto, "arbusto")
	Agua.registrar(otro, "arbusto_flores")
	Agua.impacto(mundo, Vector3(0,0,4))
	comprobar("fuera de alcance", not arbusto.has_meta(Agua.ACTIVO) and not otro.has_meta(Agua.ACTIVO))
	Agua.impacto(mundo, Vector3(3,0,0.42))
	comprobar("sin contagio de lote", not otro.has_meta(Agua.ACTIVO))
	var fx: Node = arbusto.get_meta(Agua.ACTIVO) if arbusto.has_meta(Agua.ACTIVO) else null
	comprobar("segundo ejemplar del lote" if con_lote else "ejemplar individual", fx != null and fx.ejemplar == (1 if con_lote else 0))
	if fx != null:
		fx._process(0.8)
		comprobar("gotas retenidas", fx.gotas.any(func(g): return g[0].visible))
		Agua.impacto(mundo, Vector3(3,0,0.42))
		await process_frame
		var nuevo := arbusto.get_meta(Agua.ACTIVO) as Node
		comprobar("reactivación sin duplicar", nuevo != null and arbusto.get_child_count() == 1)
		nuevo._process(8.1)
		await process_frame
		comprobar("secado y retirada", not arbusto.has_meta(Agua.ACTIVO) and arbusto.get_child_count() == 0)
	mundo.free()
	print("FALLOS: ",fallos)
	quit(1 if fallos else 0)

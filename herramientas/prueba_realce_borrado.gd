extends SceneTree
## Dos fallos de «dato que ya no está» (31/12/2026):
##   1 (MS-1106) borrar un objeto que `Realce3D` tenía resaltado no da errores y lo olvida.
##   2 (MS-1069) un mundo sin la propiedad `estilo` no revienta al preguntarle el estilo (antorcha de pared y runas gastadas).
##
##   Godot --headless --path . --script res://herramientas/prueba_realce_borrado.gd
##
## El primer fallo es un SCRIPT ERROR, que no para la prueba: por eso se mira también que las líneas de después se ejecutan (`_puestos` vacío).

var fallos: int = 0


func _initialize() -> void:
	_probar()


func _ok(que: String, bien: bool, extra: String = "") -> void:
	if not bien:
		fallos += 1
	print("%s %s%s" % ["OK" if bien else "FALLO", que, "" if extra == "" else " · " + extra])


func _reactivo(padre: Node) -> Area3D:
	var a := Area3D.new()
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	a.add_child(m)
	padre.add_child(a)
	return a


func _probar() -> void:
	await process_frame
	var raiz := Node3D.new()
	root.add_child(raiz)
	var r: Realce3D = Realce3D.montar(null, raiz)
	await process_frame
	r.set_process(false)                       # sin lanzador; aquí se llama a mano a lo que hace `_process`

	var vivo: Area3D = _reactivo(raiz)
	var borrado: Area3D = _reactivo(raiz)
	r._poner(vivo, 1.0)
	r._poner(borrado, 1.0)
	_ok("1 los dos quedan resaltados", r._puestos.size() == 2 and (vivo.get_child(0) as MeshInstance3D).material_overlay != null)
	borrado.free()
	r._quitar_todo()
	_ok("1 al quitar todo con uno borrado, no queda ninguno apuntado", r._puestos.is_empty(), str(r._puestos.size()))
	_ok("1 y el que sigue vivo pierde el borde", (vivo.get_child(0) as MeshInstance3D).material_overlay == null)

	var otro: Area3D = _reactivo(raiz)
	r._poner(otro, 1.0)
	otro.free()
	for o in r._puestos.keys():                 # lo que hace `_process` con lo que ya no está a la vista
		r._quitar(o)
	_ok("1 quitar uno suelto ya borrado también lo olvida", r._puestos.is_empty(), str(r._puestos.size()))

	var mundo := Node3D.new()                   # sin `estilo`
	raiz.add_child(mundo)
	_ok("2 el mundo de la prueba no tiene estilo", mundo.get("estilo") == null)
	var runas := RunasGastadas3D.new()
	mundo.add_child(runas)
	var acaba: Array = [false]                  # si `_poner` revienta no vuelve nunca: no se la espera, se mira si acabó
	(func() -> void:
		await runas._poner(mundo)
		acaba[0] = true).call()
	for i in 5:
		await process_frame
	_ok("2 las runas gastadas acaban de ponerse", acaba[0])

	raiz.queue_free()
	await process_frame
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)

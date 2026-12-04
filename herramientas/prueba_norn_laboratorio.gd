extends SceneTree
## Comprueba entradas reales del laboratorio, el puente con AguaSim3D y
## colisión física del residuo; no valida el aspecto de los shaders.
const Escena = preload("res://laboratorios/LabNornPoC.tscn")
const Charco = preload("res://laboratorios/norn_poc/malla_charco.gd")
var fallos: int = 0
var comprobaciones: int = 0


func _ok(condicion: bool, texto: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		print("FALLO: ", texto)


func _initialize() -> void:
	call_deferred("_ejecutar")


func _ejecutar() -> void:
	var lab := Escena.instantiate()
	root.add_child(lab)
	lab.set_process(false)
	lab.lanzar("receptor", "hielo")
	_ok(lab.receptor.volumen_total() == 0.0, "frío sin vapor no vierte agua al simulador")
	lab.lanzar("poza", "hielo")
	_ok(lab.ciclo.agua_origen == 8, "un elemento incorrecto no evapora")
	for i in range(4):
		lab.lanzar("poza", "fuego")
		lab.lanzar("conducto", "viento")
		lab.lanzar("receptor", "hielo")
	_ok(lab.ciclo.resuelto() and lab.ciclo.total() == 8, "el contrato de impactos resuelve el puzle conservando inventario")
	_ok(absf(lab.receptor.volumen_total() - 0.6) < 0.00001, "seis unidades añaden exactamente 0,6 u³ a AguaSim3D")
	_ok(lab.ciclo.vapor_destino == 2, "la capacidad del receptor conserva dos unidades de vapor")
	lab.lanzar("receptor", "hielo")
	_ok(absf(lab.receptor.volumen_total() - 0.6) < 0.00001, "repetir frío no duplica el agua del simulador")
	lab.cambiar_modo(1)
	lab.lanzar("baba", "hielo")
	_ok(not lab.baba.bloquea(), "frío no materializa un tapón")
	for i in range(240):
		lab.canal.paso(1.0 / 30.0)
	var profundidad_abierta: float = lab.canal.profundidad_casilla(Vector2i(7, 1))
	_ok(profundidad_abierta > 0.05, "el agua cruza el canal abierto")
	lab.cambiar_modo(1)
	lab.lanzar("baba", "fuego")
	for i in range(240):
		lab.canal.paso(1.0 / 30.0)
	_ok(lab.canal.profundidad_casilla(Vector2i(7, 1)) < 0.0001, "el tapón impide el paso real del agua")
	await physics_frame
	await physics_frame
	var consulta := PhysicsRayQueryParameters3D.create(Vector3(0, 3, 0), Vector3(0, 0, 0), 2)
	_ok(not lab.get_world_3d().direct_space_state.intersect_ray(consulta).is_empty(), "el residuo tiene colisión física activa")
	lab.lanzar("baba", "tierra")
	for i in range(240):
		lab.canal.paso(1.0 / 30.0)
	_ok(lab.canal.profundidad_casilla(Vector2i(7, 1)) > 0.05, "romper el residuo reabre la circulación")
	await physics_frame
	await physics_frame
	_ok(lab.get_world_3d().direct_space_state.intersect_ray(consulta).is_empty(), "la colisión desaparece al romper")
	_ok(lab.baba.total() == 4, "el recorrido completo conserva los cuatro materiales de baba")
	_malla()
	lab.cambiar_modo(2)
	lab._paso_jefe(0.01)
	_ok(lab.ataque_pendiente == "proyectil", "la escena selecciona proyectil con jugadora lejana y seca")
	lab.visuales["jugadora"].position.z = 3.0
	for i in range(25):
		lab._paso_jefe(0.05)
	_ok(lab.vida == 5, "salir de la marca evita el golpe sin seguimiento injusto")
	lab.cambiar_modo(2)
	lab.mojada = true
	lab._paso_jefe(0.01)
	_ok(lab.ataque_pendiente == "descarga", "la escena elige descarga contra mojada")
	for i in range(25):
		lab._paso_jefe(0.05)
	_ok(lab.vida == 4 and lab.impactos == 1, "quedarse en el aviso recibe exactamente un impacto")
	lab.cambiar_modo(3)
	_ok(lab.visuales.has("material_agua") and lab.nube_actual != null, "la comparación monta implementación actual y ensayo")
	lab.free()
	await process_frame
	print("Norn laboratorio: %d comprobaciones; TOTAL DE FALLOS: %d" % [comprobaciones, fallos])
	quit(1 if fallos > 0 else 0)


func _malla() -> void:
	var m := Charco.crear()
	var a: Array = m.surface_get_arrays(0)
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	_ok(vertices.size() > 0 and vertices.size() == normales.size(), "malla con normales para todos los vértices")
	var valida: bool = true
	for p in vertices:
		valida = valida and p.is_finite()
	for i in range(0, indices.size(), 3):
		var ab: Vector3 = vertices[indices[i + 1]] - vertices[indices[i]]
		var ac: Vector3 = vertices[indices[i + 2]] - vertices[indices[i]]
		valida = valida and ab.cross(ac).length_squared() > 0.000000001
	_ok(valida, "la malla no contiene NaN ni triángulos degenerados")

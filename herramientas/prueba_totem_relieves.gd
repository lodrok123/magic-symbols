extends "res://herramientas/escenario_base.gd"
## PRUEBA DE LA LÓGICA DE LOS RELIEVES DEL TÓTEM (28/11/2026; v6 29/11): tres indicadores (hombro izq, hombro der, círculo de la base): con 1 solo la base, con 2 los hombros,
## con 3 los tres; con más de 3, símbolos pintados primero; el aro grande se enciende SOLO al completar. El segundo pase convive con el material de Ocluso3D. Sirve en headless:
##   godot --headless --path . --script res://herramientas/prueba_totem_relieves.gd

var _dummy: GDScript = null


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtFuego.tscn", false)
	_dummy = GDScript.new()
	_dummy.source_code = "extends Node\nvar is_lit: bool = false\n"
	_dummy.reload()
	var base_celda: Vector2i = Terreno3D.celda_de(jugador.global_position)
	for cuenta in [1, 2, 3, 5]:
		await _caso(cuenta, base_celda)


func _contador(cuenta: int, celda: Vector2i) -> Array:
	var lista: Array = []
	for i in cuenta:
		var d := Node.new()
		d.set_script(_dummy)
		maqueta.add_child(d)
		lista.append(d)
	var ct := ContadorReactivos3D.new()
	ct.preparar(lista, cuenta, celda)
	maqueta.add_child(ct)
	return [ct, lista]


func _caso(cuenta: int, celda: Vector2i) -> void:
	var r: Array = _contador(cuenta, celda)
	var ct: ContadorReactivos3D = r[0]
	var lista: Array = r[1]
	await avanzar(2)
	var zonas: Array = ct.get("_zonas")
	var pintados: Array = ct.get("_simbolos")
	# v6: los indicadores son hombro izq (0), hombro der (1) y círculo de la base (2); con 1 solo la base, con 2 los hombros, con 3 o más los tres. El aro (3) es el premio.
	var esperadas: Array = [[2], [0, 1], [0, 1, 2]][mini(cuenta, 3) - 1]
	_ok("cuenta %d: indicadores %s y %d símbolos pintados" % [cuenta, str(esperadas), maxi(cuenta - 3, 0)], zonas == esperadas and pintados.size() == maxi(cuenta - 3, 0), str(zonas))
	var malla: MeshInstance3D = (ct.get("_totem") as Node).find_children("*", "MeshInstance3D", true, false)[0]
	var mat: Material = malla.get_surface_override_material(0)
	_ok("cuenta %d: el material base es el de Ocluso3D (ShaderMaterial) y lleva el segundo pase" % cuenta, mat is ShaderMaterial and mat.next_pass == ct.get("_relieve"))
	var niv: Array = ct.get("_niveles")
	_ok("cuenta %d: apagado no ilumina nada" % cuenta, niv[0] == 0.0 and niv[1] == 0.0 and niv[2] == 0.0 and niv[3] == 0.0)
	for i in cuenta:
		lista[i].is_lit = true
		await avanzar_s(0.6)
		niv = ct.get("_niveles")
		var encendidas: int = 0
		for z in 3:
			encendidas += 1 if niv[z] > 0.1 else 0
		var pintados_on: int = 0
		for m in pintados:
			pintados_on += 1 if (m as ShaderMaterial).get_shader_parameter("color").r > 0.5 else 0
		_ok("cuenta %d, %d encendidos: %d indicadores (relieves + pintados) encendidos" % [cuenta, i + 1, mini(i + 1, pintados.size() + zonas.size())], encendidas + pintados_on == mini(i + 1, pintados.size() + zonas.size()), "relieves %d pintados %d" % [encendidas, pintados_on])
		# el orden: los relieves se encienden en el orden de _zonas (los pintados antes)
		var k: int = i - pintados.size()
		if k >= 0 and k < zonas.size():
			_ok("cuenta %d: la activación %d enciende el indicador %d" % [cuenta, i + 1, zonas[k]], niv[zonas[k]] > 0.1)
		if i < cuenta - 1:
			_ok("cuenta %d, %d de %d: el aro sigue apagado (no es un indicador, es el premio)" % [cuenta, i + 1, cuenta], niv[3] < 0.01)
	_ok("cuenta %d: completo y el aro encendido" % cuenta, ct.completo and niv[3] > 0.1)
	# si el puzle deja de estar completo, el aro se apaga
	lista[0].is_lit = false
	await avanzar_s(0.6)
	niv = ct.get("_niveles")
	_ok("cuenta %d: al dejar de estar completo el aro se apaga" % cuenta, (not ct.completo) and niv[3] < 0.01)
	lista[0].is_lit = true
	await avanzar_s(0.6)
	niv = ct.get("_niveles")
	_ok("cuenta %d: vuelve a completarse y el aro se vuelve a encender" % cuenta, ct.completo and niv[3] > 0.1)
	for d in lista:
		d.is_lit = false
	await avanzar_s(0.6)
	niv = ct.get("_niveles")
	_ok("cuenta %d: al apagarse todo vuelve a la piedra normal" % cuenta, niv[0] < 0.01 and niv[1] < 0.01 and niv[2] < 0.01 and niv[3] < 0.01)
	ct.queue_free()
	for d in lista:
		d.queue_free()

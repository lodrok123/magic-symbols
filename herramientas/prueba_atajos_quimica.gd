extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · ¿ABRE LA QUÍMICA DEL ENTORNO ALGÚN ATAJO EN LA RUTA? Carga un nivel de la ruta, quema toda su hierba y sus arbustos y explota sus barriles, y escribe lo que ha cambiado: casillas que
## se abren y flags nuevas. Se pasa dos veces, con MS_QUIMICA=0 y sin ella, y se comparan las dos salidas (`herramientas/atajos_quimica.py`): lo que solo sale con la química es un posible atajo.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_atajos_quimica.gd -- res://escenas/PruebaBosqueProto02.tscn

func _flags() -> Dictionary:
	var d: Dictionary = {}
	for k in Flags.i().nombres():
		d[k] = Flags.i().valor(k)
	return d


func _escenario() -> void:
	if OS.get_cmdline_user_args().is_empty():          # la batería la lanza sin nivel: no hay nada que comparar
		_saltar_prueba("prueba_atajos_quimica pide una escena como argumento: se usa desde herramientas/atajos_quimica.py")
		return
	kit_de_pruebas = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar(OS.get_cmdline_user_args()[0], true)
	await avanzar_s(3.0)
	for e in get_nodes_in_group("combate3d"):          # quietos y sin decidir nada: que las dos pasadas solo se distingan por la química
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var celdas: Array = []
	for y in range(120):
		for x in range(120):
			if Terreno3D.en_mapa(Vector2i(x, y)):
				celdas.append(Vector2i(x, y))
	var bloq: Dictionary = {}
	for c in celdas:
		bloq[c] = Terreno3D.bloqueada(c)
	var f0: Dictionary = _flags()
	print("PIEZAS barriles %d · arden %d · muros %d · quimica3d %d · enemigos %d · hierba %d" % [get_nodes_in_group(Barril3D.GRUPO_BARRILES).size(), get_nodes_in_group(Reactivo3D.GRUPO_ARDE).size(),
		get_nodes_in_group("muro_agrietado3d").size(), get_nodes_in_group("quimica3d").size(), get_nodes_in_group("combate3d").size(), celdas.filter(func(c: Vector2i) -> bool: return bool(maqueta.call("_es_hierba", c))).size()])
	# 1 · los barriles, de uno en uno
	for b in get_nodes_in_group(Barril3D.GRUPO_BARRILES).duplicate():
		if is_instance_valid(b) and not (b as Barril3D).explotado:
			print("BARRIL %s" % str((b as Barril3D).celda))
			(b as Barril3D).encender()
			await avanzar_s(4.0)
	_informe("barriles", celdas, bloq, f0)
	# 2 · toda la hierba, en tandas que respetan el tope de casillas ardiendo
	for r in range(6):
		for i in range(r, celdas.size(), 6):
			if bool(maqueta.call("_es_hierba", celdas[i])):
				maqueta.call("_hierba_cerca", Terreno3D.centro_de(celdas[i], Terreno3D.y_pies(celdas[i])), 0.5, Vector3.ZERO)
		await avanzar_s(11.0)
	# 3 · y los arbustos que queden
	for n in get_nodes_in_group(Reactivo3D.GRUPO_ARDE).duplicate():
		if is_instance_valid(n) and n is Reactivo3D and (n as Reactivo3D).tipo == "seto" and (n as Reactivo3D).can_burn():
			(n as Reactivo3D).ignite()
	await avanzar_s(8.0)
	_informe("todo", celdas, bloq, f0)
	var asadas: int = 0
	for n in get_nodes_in_group("recolectable"):
		if String(n.get("objeto")) in ["seta_asada", "carbon", "ambar", "flor_ardiente", "raiz_cenizas", "alga_seca"]:
			asadas += 1
	print("PLANTAS transformadas por el fuego: %d de %d" % [asadas, get_nodes_in_group("recolectable").size()])
	_ok("el nivel aguanta el incendio entero", true)


func _informe(paso: String, celdas: Array, bloq: Dictionary, f0: Dictionary) -> void:
	for c in celdas:
		if bool(bloq[c]) != Terreno3D.bloqueada(c):
			print("CAMBIA %s celda %s %s" % [paso, str(c), "abierta" if bloq[c] else "cerrada"])
	var f: Dictionary = _flags()
	for k in f:
		if str(f0.get(k)) != str(f[k]) and not String(k).begins_with("mapa."):
			print("CAMBIA %s flag %s = %s" % [paso, k, str(f[k]).left(60)])
	for n in get_nodes_in_group(Reactivo3D.GRUPO_BRASERO):
		if n is Reactivo3D and (n as Reactivo3D).is_lit:
			print("CAMBIA %s brasero %s encendido" % [paso, str((n as Reactivo3D).celda)])

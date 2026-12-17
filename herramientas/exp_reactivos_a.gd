extends "res://herramientas/escenario_base.gd"
## 13/12/2026 · Experimento del bloque A de la revisión de reactivos (no es una prueba): va a un sello de la revisión jugable, deja correr su demostración y
## escribe, segundo a segundo, lo que se le pida de la casilla `obj` y de las piezas dadas.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/exp_reactivos_a.gd -- <sello> <segundos> [<id de pieza> …]

const RUTA: String = "user://exp_reactivos_a.json"


func _escenario() -> void:
	kit_de_pruebas = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var guion: GDScript = load("res://escenas/revision_reactivos.gd")
	guion.set("ruta_de_prueba", RUTA)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaMuestrarioReactivos.tscn", true, 3000)
	var rev: Node = maqueta.get_node_or_null("RevisionReactivos")
	var n: int = 0
	while not rev._listo and n < 3000:
		await process_frame
		n += 1
	var pz: Node = maqueta.get_node_or_null("Puzles")
	for a in (pz.get("avisos") as Array):
		print("AVISO DEL MAPA ", a)
	await avanzar_s(2.0)
	var idx: int = -1
	for i in rev.piezas.size():
		if String(rev.piezas[i]["id"]) == args[0]:
			idx = i
	var obj: Vector2i = rev.piezas[idx]["obj"]
	rev.ir_a(idx)
	for t in int(args[1]):
		await avanzar_s(1.0)
		var linea: String = "t=%d jugadora=%s obj=%s letra=%s bloqueada=%s clase=%s mojada=%s agua=%.2f pasos=%s" % [t + 1, str(Terreno3D.celda_de(jugador.global_position)), str(obj),
			Terreno3D.letra_de(obj), str(Terreno3D.bloqueada(obj)), ReaccionesSuelo3D.clase_de(obj), str(Terreno3D.estados.tiene(obj, "mojada")),
			Terreno3D.agua_sim.profundidad_casilla(obj), str(rev.demo_pasos_hechos)]
		for k in range(2, args.size()):
			var nd: Node = pz.call("nodo", args[k])
			linea += "\n      %s: %s" % [args[k], _vars(nd)]
		for h in maqueta.find_children("*", "Node3D", true, false):
			if h.get("tipo") is String and String(h.get("tipo")) == "placa" and Terreno3D.celda_de((h as Node3D).global_position) == obj:
				var v: Node3D = h.get("visual") as Node3D
				linea += "\n      placa: usado=%s cedida=%s visual.y=%.3f global.y=%.3f visible=%s" % [str(h.get("usado")), str(h.get("cedida")), v.position.y, v.global_position.y, str(v.is_visible_in_tree())]
		print(linea)
	guion.set("ruta_de_prueba", "")


func _vars(nodo: Node) -> String:
	if nodo == null or not is_instance_valid(nodo):
		return "(sin nodo)"
	var res: Array = []
	var sc: Script = nodo.get_script() as Script
	while sc != null:
		for p in sc.get_script_property_list():
			var pn: String = String(p["name"])
			if pn.begins_with("_"):
				continue
			if int(p["type"]) in [TYPE_BOOL, TYPE_INT, TYPE_STRING]:
				res.append("%s=%s" % [pn, str(nodo.get(pn))])
			elif int(p["type"]) == TYPE_FLOAT:
				res.append("%s=%.2f" % [pn, float(nodo.get(pn))])
		sc = sc.get_base_script()
	return ", ".join(res)

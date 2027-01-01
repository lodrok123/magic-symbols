extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · DIAGNÓSTICO: qué hace chocar a la jugadora en unas casillas (para cazar colisiones fantasma que señala `prueba_colisiones_mapa`).
## Por cada casilla dice: letra, si está bloqueada / es parcial, si es «extra» de la fuente por nodos, y qué cuerpos de la capa sólida la tocan (ruta del nodo,
## tipo de forma y si el nodo o su padre tiene malla visible).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/diag_solidos_casilla.gd -- <Escena o Nivel> x,y x,y …
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		return
	var nombre: String = args[0]
	var ruta: String = "res://escenas/%s.tscn" % nombre
	var usar: bool = true
	if not ResourceLoader.exists(ruta) and Niveles.existe(nombre):
		ruta = Exportador.ruta_escena(nombre)
		usar = HorneadorNivel.existe_nivel(nombre)
	await cargar(ruta, usar)
	var n_esp: int = 0
	while n_esp < 120 and not (Terreno3D.fuente is Terreno3D.FuenteNodos):
		await process_frame
		n_esp += 1
	await avanzar(30)
	print("fuente: ", Terreno3D.fuente.get_class(), " nodos=", Terreno3D.fuente is Terreno3D.FuenteNodos)
	var espacio: PhysicsDirectSpaceState3D = maqueta.get_world_3d().direct_space_state
	for a in args.slice(1):
		var xy: PackedStringArray = String(a).split(",")
		var c := Vector2i(int(xy[0]), int(xy[1]))
		var f: Variant = Terreno3D.fuente
		var extra: bool = f is Terreno3D.FuenteNodos and (f as Terreno3D.FuenteNodos).extras.has(c)
		print("== (%d,%d) letra «%s» bloqueada=%s parcial=%s extra=%s y_pies=%.2f" % [c.x, c.y, Terreno3D.letra_de(c), Terreno3D.bloqueada(c), Terreno3D.es_parcial(c, true), extra, Terreno3D.y_pies(c)])
		var caja := BoxShape3D.new()
		caja.size = Vector3(Terreno3D.casilla, 4.0, Terreno3D.casilla)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = caja
		q.collision_mask = Terreno3D.CAPA_SOLIDO
		q.transform = Transform3D(Basis(), Terreno3D.centro_de(c, Terreno3D.FuenteNodos.suelo_de(c) + 2.0))
		var vistos: Dictionary = {}
		for r in espacio.intersect_shape(q, 32):
			var co: Object = r["collider"]
			if co == null or vistos.has(co):
				continue
			vistos[co] = true
			var nd: Node = co as Node
			var formas: Array = []
			for h in nd.find_children("*", "CollisionShape3D", true, false):
				formas.append((h as CollisionShape3D).shape.get_class() if (h as CollisionShape3D).shape != null else "null")
			var padre: Node = nd.get_parent()
			var mallas: int = 0
			if padre != null:
				for m in padre.find_children("*", "GeometryInstance3D", true, false):
					if (m as GeometryInstance3D).is_visible_in_tree():
						mallas += 1
			print("   cuerpo %s · %s · formas %s · mallas visibles junto a él: %d" % [maqueta.get_path_to(nd), nd.get_class(), str(formas), mallas])
	print("FALLOS: 0")

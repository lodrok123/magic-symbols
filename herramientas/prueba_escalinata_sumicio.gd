extends SceneTree
## 12/12/2026 · Pueblo ampliado de Monte Sumicio: cerro de la Torre, escalinata, empalizada nueva (herramientas/ampliar_pueblo_sumicio.gd,
## escenas/monte_sumicio_escalinata.gd).
##   godot --headless --path . --script res://herramientas/prueba_escalinata_sumicio.gd

var _fallos := 0


func _ok(si: bool, que: String) -> void:
	print(("OK    " if si else "FALLO ") + que)
	if not si:
		_fallos += 1


func _initialize() -> void:
	var escena: Node3D = (load("res://escenas/PruebaMonteSumicio.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	for i in 60:
		await physics_frame
	var maq := escena.get_node("Maqueta")
	var anillo: Dictionary = maq.get("_anillo")
	_ok(float(anillo.get("radio", 0.0)) > 23.0, "la empalizada se ha ampliado (radio %.1f m; antes 17,5)" % float(anillo.get("radio", 0.0)))
	var torre: Vector3 = maq.torre.global_position
	var pie := Terreno3D.y_pies(Vector2i(10, 11))
	_ok(absf(torre.y - Terreno3D.y_pies(Vector2i(10, 4))) < 0.01, "la torre está apoyada en su cerro (y %.2f)" % torre.y)
	_ok(torre.y - pie > 2.0, "el cerro queda %.2f m por encima del pueblo" % (torre.y - pie))
	# Escalinata: de la fila 11 a la 7 por la columna 10, cada casilla como mucho medio escalón (0,55) más alta que la anterior.
	var antes := pie
	var andable := true
	for z in [10, 9, 8, 7]:
		var y := Terreno3D.y_pies(Vector2i(10, z))
		if y - antes > 0.55 or y < antes:
			andable = false
		antes = y
	_ok(andable, "la escalinata se sube andando, medio escalón por casilla")
	# Pero por fuera de la escalinata el cerro es pared: ninguna casilla vecina del cerro (salvo la escalinata) queda a menos de 1 m.
	var paredes := 0
	for z in range(0, 8):
		for x in range(6, 16):
			var c := Vector2i(x, z)
			if Terreno3D.y_pies(c) < torre.y - 0.01:
				continue
			for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var o: Vector2i = c + v
				if o.x == 10 and o.y >= 7 or Terreno3D.es_vacio(o) or Terreno3D.y_pies(o) >= torre.y - 0.6:
					continue
				if torre.y - Terreno3D.y_pies(o) < 1.0:
					paredes += 1
	_ok(paredes == 0, "fuera de la escalinata no se sube al cerro andando (%d bordes bajos)" % paredes)
	var esc := escena.get_node_or_null("Escalinata")
	_ok(esc != null and esc.get_child_count() > 13, "hay peldaños y peñas")
	# Los peldaños suben siempre.
	var ys: Array[float] = []
	for h in esc.get_children():
		if h is MeshInstance3D and (h as MeshInstance3D).mesh is BoxMesh:
			var b := h as MeshInstance3D
			ys.append(b.global_position.y + ((b.mesh as BoxMesh).size.y) * 0.5)
	var sube := ys.size() >= 10
	for i in range(1, ys.size()):
		if ys[i] < ys[i - 1] - 0.001:
			sube = false
	_ok(sube, "%d peldaños, cada uno más alto que el anterior" % ys.size())
	# Los pies van sobre la piedra: en el centro de cada peldaño, la superficie de los pies y la cara del peldaño difieren poco.
	var peor := 0.0
	for h in esc.get_children():
		if h is MeshInstance3D and (h as MeshInstance3D).mesh is BoxMesh:
			var b := h as MeshInstance3D
			var cara := b.global_position.y + ((b.mesh as BoxMesh).size.y) * 0.5
			peor = maxf(peor, absf(cara - Terreno3D.y_superficie(b.global_position)))
	_ok(peor < 0.35, "los pies pisan los peldaños (desfase máximo %.2f m)" % peor)
	# Nada sólido sobre la escalinata ni en el rellano.
	var espacio := escena.get_world_3d().direct_space_state
	var tapada := 0
	for z in [7, 8, 9, 10, 11]:
		var p := Terreno3D.centro_de(Vector2i(10, z), Terreno3D.y_pies(Vector2i(10, z)) + 0.8)
		var q := PhysicsShapeQueryParameters3D.new()
		var bola := SphereShape3D.new()
		bola.radius = 0.4
		q.shape = bola
		q.transform = Transform3D(Basis(), p)
		q.collision_mask = Terreno3D.CAPA_SOLIDO
		if not espacio.intersect_shape(q, 1).is_empty():
			tapada += 1
	_ok(tapada == 0, "la escalinata y el rellano quedan libres (%d casillas con algo sólido)" % tapada)
	# La escolta acaba delante de la puerta, arriba.
	var ultimo := maq.escolta.get_child(maq.escolta.get_child_count() - 1) as Node3D
	_ok(absf(ultimo.global_position.y - torre.y) < 0.05, "el guardia espera arriba, a la altura de la torre")
	# La cancela, en la fila 21, y la Fraga abajo, en la subida.
	_ok(Terreno3D.celda_de(maq.porton.global_position) == Vector2i(11, 21), "la cancela está en (11, 21)")
	_ok(Terreno3D.celda_de(maq.inicio.global_position).y >= 28, "la Fraga queda al pie de la subida nueva")
	print("\n%d fallo(s)" % _fallos)
	quit(1 if _fallos > 0 else 0)

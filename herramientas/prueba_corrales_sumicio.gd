extends SceneTree
## Corrales de la subida de Monte Sumicio (escenas/monte_sumicio_corrales.gd) y su jabalí manso (escenas/jabali_manso.gd).
##   godot --headless --path . --script res://herramientas/prueba_corrales_sumicio.gd

const Corrales = preload("res://escenas/monte_sumicio_corrales.gd")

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
	var raiz := escena.get_node_or_null("Corrales")
	_ok(raiz != null, "hay corrales")
	if raiz == null:
		_fin()
		return
	_ok(raiz.get_child_count() == Corrales.CORRALES.size(), "son %d corrales" % Corrales.CORRALES.size())
	var jab := raiz.find_child("JabaliManso", true, false) as Node3D
	_ok(jab != null, "hay un jabalí manso")
	_ok(raiz.find_children("*", "AnimalVivo", true, false).size() == 3, "y tres animales quietos (vaca y dos cerdos)")
	_ok(escena.find_children("*", "Verraco3D", true, false).is_empty(), "el jabalí no es el Verraco (no hay enemigos)")
	# Cada corral cae entero sobre casillas del monte: ni una esquina en el aire.
	for d in Corrales.CORRALES:
		var r: Rect2 = d["rect"]
		var en_el_aire := 0
		for e in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			var c := Terreno3D.celda_de(Vector3(e.x, 0, e.y))
			if not Terreno3D.en_mapa(c) or Terreno3D.es_vacio(c):
				en_el_aire += 1
		_ok(en_el_aire == 0, "%s: sus cuatro esquinas están sobre el monte" % d["nombre"])
	# El camino de la subida y la salida al Guardabosques quedan fuera de los corrales.
	var maq := escena.get_node("Maqueta")
	var libres: Array = [Vector2i(maq.get("celda_guardabosques")), Terreno3D.celda_de(maq.inicio.global_position), Terreno3D.celda_de(maq.guardia.global_position)]
	for z in range(11, 31):
		libres.append(Vector2i(11 if z >= 15 else 10, z))      # 12/12: la calle nueva de la cancela a la escalinata y la subida
	for p in maq.escolta.get_children():
		libres.append(Terreno3D.celda_de((p as Node3D).global_position))
	# 12/12 (Pablo: «Mételo todo dentro del pueblo»): los corrales, enteros dentro del círculo de la empalizada.
	var anillo: Dictionary = maq.get("_anillo")
	for d in Corrales.CORRALES:
		var r: Rect2 = d["rect"]
		var fuera := 0
		for e in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			if (e as Vector2).distance_to(Vector2(anillo["centro"].x, anillo["centro"].z)) > float(anillo["radio"]) - 1.0:
				fuera += 1
		_ok(fuera == 0, "%s: dentro de la empalizada, con 1 m de holgura" % d["nombre"])
	var pisado := 0
	for c in libres:
		var centro := Terreno3D.centro_de(c)
		for d in Corrales.CORRALES:
			if (d["rect"] as Rect2).grow(1.0).has_point(Vector2(centro.x, centro.z)):
				pisado += 1
	_ok(pisado == 0, "el camino, la Fraga, el guardia y la salida al Guardabosques quedan fuera de los corrales")
	# La cerca choca: un rayo a media altura que cruza el lado oeste del corral grande da con algo sólido.
	var rg: Rect2 = Corrales.CORRALES[0]["rect"]
	var y := Corrales.suelo(Vector3(rg.position.x, 0, rg.get_center().y)) + 0.5
	var q := PhysicsRayQueryParameters3D.create(Vector3(rg.position.x - 1.0, y, rg.get_center().y), Vector3(rg.position.x + 1.0, y, rg.get_center().y), Terreno3D.CAPA_SOLIDO)
	_ok(not escena.get_world_3d().direct_space_state.intersect_ray(q).is_empty(), "la cerca del corral grande es sólida")
	# El jabalí pasea sin salirse.
	var dentro := true
	var desde := jab.global_position
	var recorrido := 0.0
	var antes := desde
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 10000:      # 10 s: su primera parada dura de 3 a 7
		await process_frame
		recorrido += jab.global_position.distance_to(antes)
		antes = jab.global_position
		if not rg.has_point(Vector2(jab.global_position.x, jab.global_position.z)):
			dentro = false
	_ok(dentro, "en 10 s no sale del corral")
	_ok(recorrido > 0.3, "y se mueve (%.1f m)" % recorrido)
	# Se aparta de la jugadora.
	var mid: Jugador3D = null
	for n in escena.get_children():
		if n is Jugador3D:
			mid = n
	var p := jab.global_position + Vector3(-1.5, 0, 0)
	mid.position = p
	mid.pj.position = p
	var d0 := Vector2(jab.global_position.x - p.x, jab.global_position.z - p.z).length()
	for i in 240:
		mid.position = p
		mid.pj.position = p
		await process_frame
	var d1 := Vector2(jab.global_position.x - p.x, jab.global_position.z - p.z).length()
	_ok(d1 > d0 + 0.8, "cuando Mid se acerca, se aparta (%.1f → %.1f m)" % [d0, d1])
	_ok(mid.vida >= 100.0 if "vida" in mid else true, "y no la hiere")
	_fin()


func _fin() -> void:
	print("\n%d fallo(s)" % _fallos)
	quit(1 if _fallos > 0 else 0)

extends SceneTree
## Comprueba las escaleras con la colisión y el movimiento vertical reales, sin saltar.

func _initialize() -> void:
	var mundo := preload("res://escenas/PruebaTerraFina.tscn").instantiate()
	root.add_child(mundo)
	for i in 12:
		await process_frame
	var j: Jugador3D = mundo.get_node("Reglas")._jug
	for x in [8, 9, 10]:
		mundo.call("_liberar", Vector2i(x, 19))
	var fallos := 0
	var central := [Vector2i(9,19), Vector2i(9,16), Vector2i(10,16), Vector2i(10,12),
		Vector2i(9,11), Vector2i(9,8), Vector2i(8,8), Vector2i(8,5), Vector2i(9,2)]
	for ruta in [central, [Vector2i(3,16), Vector2i(3,13)], [Vector2i(15,16), Vector2i(15,13)]]:
		for sentido in 2:
			if not _andar(j, ruta):
				fallos += 1
			ruta.reverse()
	var reglas := mundo.get_node("Reglas")
	for c: Vector2i in reglas.relieve.repisas:
		var casa := mundo.get_node("casa_cueva_%d_%d" % [c.x, c.y]) as Node3D
		var frente := c + Vector2i.DOWN
		var pie := Terreno3D.centro_de(frente)
		pie.y = Terreno3D.y_superficie(pie)
		j.position = pie
		j.en_suelo = true
		if not j._puede_estar(pie) or Terreno3D.bloqueada(frente) or absf(casa.position.y - pie.y) > 0.65:
			print("Revisar umbral ", c, " fachada ", casa.position.y, " acceso ", pie.y)
			fallos += 1
	print("FALLOS: ", fallos)
	quit(fallos)


func _andar(j: Jugador3D, ruta: Array) -> bool:
	j.position = Terreno3D.centro_de(ruta[0], Terreno3D.y_pies(ruta[0]))
	j.position.y += Terreno3D.relieve_terreno_en(j.position)
	j.en_suelo = true
	j.vy = 0
	for destino in ruta.slice(1):
		var fin := Terreno3D.centro_de(destino, Terreno3D.y_pies(destino))
		fin.y += Terreno3D.relieve_terreno_en(fin)
		for i in 600:
			var p := j.position.move_toward(Vector3(fin.x, j.position.y, fin.z), 0.1)
			if not j._puede_estar(p):
				break
			j.position = p
			j._vertical(1.0 / 60, false)
			if j.position.distance_to(fin) < 0.01:
				break
		if j.position.distance_to(fin) > 0.08 or not j.en_suelo:
			print("Bloqueo en ", j.position, " hacia ", fin)
			return false
	print("OK ", ruta.front(), " -> ", ruta.back(), " altura ", j.position.y)
	return true

extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · R6: el toque del ánima de la Santa Compaña avisa antes de herir, y el barrido del Xigantón va en el morado de «imparable».
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_avisos_r6.gd

func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtBalance.tscn", true)
	var j: Jugador3D = jugador as Jugador3D
	var c := Vector2i(9, 68)
	colocar_jugador(Vector2i(4, 68))
	await avanzar(5)
	var pos: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var a: AnimaCompana3D = AnimaCompana3D.crear(maqueta as Node3D, pos, null, 0, false, pos, j, lanzador)
	_ok("ánima creada", a != null)
	if a == null:
		return
	await avanzar(10)
	for caso in ["se queda", "sale", "golpeada", "sigue"]:
		colocar_jugador(Vector2i(4, 68))
		a.position = pos
		await avanzar_s(2.0)
		j.vida = 1000.0
		j._t_inv = 0.0
		var v0: float = j.vida
		colocar_jugador(c + Vector2i(0, 0))
		await avanzar_s(0.2)
		var av: AvisoAtaque3D = a._aviso_toque
		_ok("%s: sale el aviso y aún no hiere" % caso, av != null and is_instance_valid(av) and j.vida == v0 and is_equal_approx(av.radio, Terreno3D.casilla) and not av.imparable)
		if caso == "sale":
			colocar_jugador(Vector2i(4, 68))
		elif caso == "golpeada":
			a.stun_timer = 1.0
		elif caso == "sigue":
			a.position = pos + Vector3(0.6, 0, 0)
			await avanzar(3)
			_ok("el aviso va con el ánima", is_instance_valid(av) and absf(av.centro.x - a.global_position.x) < 0.05, "%s / %s" % [str(av.centro), str(a.global_position)])
		await avanzar_s(0.7)
		var hiere: bool = j.vida < v0
		_ok("%s: daño %s" % [caso, str(caso in ["se queda", "sigue"])], hiere == (caso in ["se queda", "sigue"]), "vida %.1f" % j.vida)
		_ok("%s: el aviso ya no está" % caso, a._aviso_toque == null)
	Combate3D.AVISAR_ATAQUES = false
	colocar_jugador(Vector2i(4, 68))
	await avanzar_s(2.0)
	j.vida = 1000.0
	j._t_inv = 0.0
	colocar_jugador(c)
	await avanzar_s(0.2)
	_ok("AVISAR_ATAQUES apagado: sin dibujo", a._aviso_toque == null and j.vida == 1000.0)
	await avanzar_s(0.6)
	_ok("AVISAR_ATAQUES apagado: hiere a los 0,5 s", j.vida < 1000.0)
	Combate3D.AVISAR_ATAQUES = true

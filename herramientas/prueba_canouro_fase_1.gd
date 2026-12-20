extends "res://herramientas/escenario_base.gd"

func _escenario() -> void:
	kit_de_pruebas = false
	await cargar("res://escenas/CanouroFase1.tscn", false)
	await avanzar(20)
	var g = maqueta.get_node("CanouroJefe")
	var c: Combate3D = g.jefe
	_ok("Modelo y niebla", g.con_modelo_propio and is_instance_valid(c._niebla) and c._niebla.emisores.size() > 0)
	_ok("Cuatro antorchas", g.antorchas.size() == 4 and g.antorchas.all(func(a): return a.is_lit))
	if g.antorchas.size() != 4:
		return
	var h := Hechizo.construir(load("res://nucleo/fire_rune.tres") as RuneData, {"flecha": 1}, 1.0)
	c.golpe(h, Vector3.FORWARD)
	c.receive_damage(10.0)
	_ok("Velo absorbe el daño", c.health == g.VIDA and not c._cv2.expuesto())
	var j := jugador as Jugador3D
	var vida := j.vida
	await avanzar_s(9.0)
	_ok("Persigue y conecta el zarpazo", g.clips_jefe.has("Zarpazo") and j.vida < vida, str([c.position,j.position,g.clips_jefe,j.vida,vida]))
	var anterior := j.vida
	for i in 100:
		if c._golpe_pendiente:
			break
		await avanzar(1)
	var pendiente := c._golpe_pendiente
	colocar_jugador(Vector2i(6,4))
	await avanzar_s(0.6)
	_ok("Esquivar evita el daño", pendiente and j.vida == anterior)
	c.quieto = true
	var r: Reactivo3D = g.antorchas[0]
	c.position = r.global_position + Vector3.RIGHT * 1.5
	await avanzar_s(0.25)
	_ok("Luz rompe el velo y consume una llama", c._cv2.expuesto() and not r.is_lit and g.agotadas.size() == 1)
	c.golpe(h,Vector3.RIGHT)
	_ok("Fuego hiere al quedar expuesto", c.health < g.VIDA, str(c.health))
	r.on_spell_hit(load("res://nucleo/fire_rune.tres") as RuneData, Vector3.RIGHT, h)
	await avanzar_s(0.1)
	_ok("El fuego no reactiva una antorcha agotada", not r.is_lit)
	await avanzar_s(4.1)
	_ok("Recupera el velo", not c._cv2.expuesto())
	await avanzar_s(2.0)
	r.on_spell_hit(load("res://nucleo/fire_rune.tres") as RuneData, Vector3.RIGHT, h)
	await avanzar_s(0.2)
	_ok("Se puede reactivar", c._cv2.expuesto())
	c.receive_damage(1000)
	await avanzar_s(0.2)
	_ok("Fin de fase sin matar al jefe", g.terminada and is_equal_approx(c.health,g.LIMITE) and not c.muerto)

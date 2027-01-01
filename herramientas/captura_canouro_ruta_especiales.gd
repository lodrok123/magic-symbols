extends "res://herramientas/prueba_canouro_ruta_especiales.gd"
## 01/01/2027 · FOTOS DE LOS ATAQUES DEL CANOURO EN LA CUEVA DE LA RUTA Y SU RESPUESTA CON HECHIZOS DE VERDAD: cada ataque se fotografía en su aviso y se contesta lanzando
## una flecha o un haz de fuego desde el sitio que toca (de frente y por detrás en el escudo, al cable en los vínculos…). Con ventana saca fotos; sin ella solo comprueba.
##   godot --fixed-fps 30 --path . --script res://herramientas/captura_canouro_ruta_especiales.gd -- <carpeta de fotos>

var salida: String = ""


func _escenario() -> void:
	kit_de_pruebas = false
	seed(31)
	if OS.get_cmdline_user_args().size() > 0:
		salida = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(salida)
	Partida.carpeta = "user://fraga_canouro_foto_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	await _nueva({HiloDemo.F_VISTO: true})
	if not await _esperar_jefe():
		_ok("lista", false)
		return
	await _fase_1()
	await _fase_2()
	await _respuestas_fase_2()
	await _fase_3()
	await _final_del_anillo()


## El final: con las brasas del suelo de vida ruge, corre el anillo y, prendido, lo remata.
func _final_del_anillo() -> void:
	await _esperar_paso(P.DISTANCIA, 25.0)
	g._alejar()
	lab.cd.clear()
	_golpe_enorme()
	var ruge: bool = await _hasta(func() -> bool: return lab._remate == Mando.Remate.RUGE, 2.0)
	_ok("final: al llegar al suelo de vida ruge", ruge and not c.muerto, str([c.health, lab._remate]))
	await _seguir(0.4)
	await _foto("3_rugido_suelo")
	if not await _hasta(func() -> bool: return lab.action == "circulo", 3.0):
		_ok("final: corre el anillo", false, str([lab._remate, lab.action]))
		return
	await _seguir(2.6)
	_poner(g._pos(g.CENTRO), Vector3(0, 0, 1), 0.1)
	_fuego(["flecha", "flecha"], _brasa_del_anillo())
	await _hasta(func() -> bool: return lab._remate >= Mando.Remate.PRENDIDO, 3.0)
	await _foto("3_anillo_final")
	var muere: bool = await _hasta(func() -> bool: return c.muerto, 3.0)
	_ok("final: el anillo ardiendo lo remata", muere, str([c.health, lab._remate]))


func _foto(nombre: String) -> void:
	if salida != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(salida.path_join(nombre + ".jpg"), 0.9)


## La jugadora a `cas` casillas de `p` en la dirección `dir`.
func _poner(p: Vector3, dir: Vector3, cas: float) -> void:
	var q: Vector3 = p + Vector3(dir.x, 0, dir.z).normalized() * cas * Terreno3D.casilla
	q.y = Terreno3D.y_pies(Terreno3D.celda_de(q))
	jugador.get("pj").position = q
	jugador.position = q


## Fuego de verdad desde donde está la jugadora hacia `p`.
func _fuego(glifos: Array, p: Vector3) -> void:
	jugador.set("vida", 9999.0)
	lanzador.tinta.actual = lanzador.tinta.maxima
	_ok("   sale el hechizo %s" % "+".join(glifos), lanzar("fuego", glifos, p - jugador.position))


func _cuenta(suceso: String) -> int:
	return int(lab.total.get(suceso, 0))


func _abrir(fase: int, op: String, espera: float) -> bool:
	if c.stun_timer > 0:
		await avanzar_s(c.stun_timer + 0.1)
	g._velo()
	var empieza: bool = await _forzar(op)
	_ok("%d.%s empieza" % [fase, op], empieza, str([g.fase, g.paso, lab.action]))
	if empieza:
		await avanzar_s(espera)
		await _foto("%d_%s" % [fase, op])
	return empieza


func _acabar() -> void:
	for i in 600:
		if lab.action == "":
			break
		jugador.set("vida", 9999.0)
		await avanzar(1)
	await avanzar_s(1.0)


func _fase_1() -> void:
	for op in ["escudo", "robo", "cerco", "salto", "vinculos"]:
		c.position = g._pos(g.CENTRO)
		_poner(c.position, Vector3(0, 0, 1), 2.2)
		for r in g.antorchas:
			r.encender_llama()
		if not await _abrir(1, op, 1.0 if op != "cerco" else 0.4):
			continue
		match op:
			"escudo":
				_fuego(["flecha"], c.position)
				await avanzar_s(1.4)
				_ok("1.escudo de frente para la flecha", _cuenta("bloqueo") > 0 and lab.action == "escudo", str(lab.total))
				_poner(c.position, -lab.face, 1.6)
				_fuego(["flecha"], c.position)
				await avanzar_s(0.8)
				_ok("1.escudo por detrás se rompe", _cuenta("espalda") > 0 and _cuenta("interrumpe_escudo") > 0, str(lab.total))
				await _foto("1_escudo_roto")
			"vinculos":
				if lab.bodies.is_empty():
					_ok("1.vínculos sigue en marcha", false, str(lab.total))
					continue
				var b: Dictionary = lab.bodies[1]
				_poner(b.p, Vector3(0, 0, 1), 1.2)
				_fuego(["flecha"], b.p)
				await avanzar_s(0.7)
				_ok("1.vínculos: la flecha corta uno", _cuenta("vinculo_cortado") > 0, str(lab.total))
				await _foto("1_vinculos_cortado")
		await _acabar()
		await avanzar_s(4.0)                      # que se apague el fuego del suelo: si arde bajo el jefe, corta el ataque siguiente él solo


func _fase_2() -> void:
	g._exponer(2.0)
	c.receive_damage(9999.0)
	await avanzar_s(0.2)
	_ok("fase 2", g.fase == 2)
	for op in ["aliento", "aliento", "manada", "aullido"]:
		await _esperar_paso(P.PATRULLA, 8.0)
		_poner(g._pos(g.CENTRO), Vector3.RIGHT, 0.1)
		g._reloj = 0.0
		var rompe: bool = _cuenta("inicia_aliento") > 0
		if not await _abrir(2, op, 2.0 if op != "aullido" else 0.8):
			continue
		match op:
			"aliento":
				if rompe:
					_poner(c.position, lab.face, 1.6)
					_fuego(["linea_x", "linea_x", "linea_x"], c.position)
					await avanzar_s(0.5)
					_ok("2.aliento: el haz a la boca lo corta", _cuenta("interrumpe_aliento") > 0, str(lab.total))
					await _foto("2_aliento_roto")
				else:
					_poner(c.position, lab.face, 4.0)
					_fuego(["flecha", "flecha"], c.position)
					await avanzar_s(0.5)
					_ok("2.aliento: la flecha abre la niebla", _cuenta("disipa_niebla") > 0, str(lab.total))
					await _foto("2_aliento_abierto")
			"manada":
				await _a_una_copia("2.manada")
		await _acabar()


## La manada con el cambio de sitio (las tres figuras), su círculo de aviso y el aliento que suelta al levantarse de una caída.
func _respuestas_fase_2() -> void:
	c.health = Guion.LIMITE
	c.quemando = 0.0
	await _hasta(func() -> bool: return g.paso == P.PATRULLA and lab.action == "" and c.stun_timer <= 0.0, 20.0)
	_poner(g._pos(g.CENTRO), Vector3.RIGHT, 0.1)
	lab.cd.clear()
	lab.previous = ""
	g._reloj = 0.0
	if await _forzar("manada"):
		await _seguir(1.0)
		_ok("2.manada: tres figuras", lab.bodies.filter(func(b: Dictionary) -> bool: return b.active and b.n.visible).size() == 2, str(lab.bodies.size()))
		await _foto("2_manada_tres")
		await _seguir(1.3)
		_ok("2.manada: el círculo del salto", lab._salto_destino != Vector3.INF)
		await _foto("2_manada_aviso")
	await _hasta(func() -> bool: return g.paso == P.PATRULLA and lab.action == "", 12.0)
	c.health = Guion.LIMITE
	c.quemando = 0.0
	lab.cd.clear()
	lab.previous = ""
	# Caído y con un golpe de cerca: al levantarse, el aliento.
	g._exponer(1.5)
	g._estado(P.CAIDO, 1.5)
	var hacia: Vector3 = g._pos(g.CENTRO) - c.position
	_poner(c.position, hacia if Vector2(hacia.x, hacia.z).length() > 0.1 else Vector3.RIGHT, 2.0)
	await _seguir(0.2)
	c.receive_damage(5.0)
	_ok("2.levantarse: echa el aliento", await _hasta(func() -> bool: return lab.action == "aliento", 4.0), str([g.paso, lab.action]))
	await _seguir(2.5)
	await _foto("2_aliento_levantarse")
	await _acabar()


func _a_una_copia(rotulo: String) -> void:
	for b in lab.bodies:
		if b.active and not lab.free_at(b.p + Vector3(0, 0, 1.0 * Terreno3D.casilla)):
			continue
		if b.active:
			_poner(b.p, Vector3(0, 0, 1), 1.0)
			_fuego(["flecha"], b.p)
			await avanzar_s(0.4)
			break
	_ok("%s: la flecha deshace una copia" % rotulo, _cuenta("disipa_copia") > 0, str(lab.total))


func _fase_3() -> void:
	g._exponer(2.0)
	c.receive_damage(9999.0)
	await avanzar_s(0.2)
	_ok("fase 3", g.fase == 3)
	await _esperar_paso(P.DISTANCIA, 25.0)
	for op in ["sombra", "cargas", "circulo"]:
		c.position = g._pos(g.CENTRO)
		_poner(c.position, Vector3(0, 0, 1), 2.6)
		g._alejar()
		if not await _abrir(3, op, 1.0 if op != "circulo" else 3.2):
			continue
		match op:
			"sombra":
				var b: Dictionary = lab.bodies[0]
				_poner(b.p, lab.face.cross(Vector3.UP), 1.3)
				_fuego(["flecha"], b.p)
				await avanzar_s(0.6)
				_ok("3.sombra: quemarla lo expone", _cuenta("interrumpe_sombra") > 0, str(lab.total))
				await _foto("3_sombra_rota")
			"cargas":
				lab.total.erase("disipa_copia")
				await _a_una_copia("3.cargas")
			"circulo":
				_fuego(["flecha", "flecha"], lab.rastro.front().p)
				await avanzar_s(0.8)
				await _foto("3_circulo_arde")
				await avanzar_s(0.8)
				_ok("3.círculo: una flecha prende el anillo", _cuenta("anillo_prendido") > 0 and _cuenta("interrumpe_circulo") > 0, str(lab.total))
		await _acabar()

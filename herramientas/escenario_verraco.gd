extends "res://herramientas/escenario_base.gd"
## X2 de docs/PLAN_COMBATE_2026-11-22.md · EL VERRACO (enemigos/verraco_3d.gd) en la Sala del Verraco (mapas/SalaVerraco.txt), y D1 (daño contra pared).
##   1. con armadura: un hechizo al cuerpo (fuego, agua o tierra) no le quita vida;
##   2. embiste contra la pared: pose (con su línea en el suelo y ventana de 0,25 s) → embestida → hiere a la jugadora que pilla → le arranca una placa y queda aturdido;
##   3. una barrera que aparece mientras se prepara lo hace FRENAR; una que aparece cuando ya ha arrancado lo para y le arranca una placa;
##   4. sin agua se para antes de la pared; con el suelo mojado PATINA y se estrella;
##   5. al tercer choque cae la armadura y NO vuelve (tras 10 s sigue sin ella); sin armadura recibe daño de los tres elementos (×1; aturdido ×1,5) y un choque le quita DANO_CHOQUE;
##   6. la voltereta a 0,4 s de arrancar no da tiempo bruja; a 0,2 s, sí;
##   7. al morir la jugadora vuelve a su sitio entero y con la armadura puesta (G1);
##   8. D1: un goblin empujado fuerte contra la pared pierde vida y queda aturdido; empujado flojo, no.
##   9. (30/11) la barda de PIEDRA y la de MADERA, colgadas de los huesos del jabalí: los otros elementos no le hacen nada; el 1.er golpe de su
##      debilidad (tierra / fuego) la agrieta (piedra: piezas agrietadas a la vista; madera: chamuscada) sin quitar vida; el 2.º la tira entera;
##      después ese elemento ya hace daño; al reiniciar vuelve entera y sin grietas. Por defecto el verraco lleva la de piedra.
##  10. (30/11) las piezas sueltas: la piedra cae con un bote y se desmorona; la madera con fuego se prende en el suelo y se consume, y el jabalí queda
##      chamuscado QUEMADO_S (lamidas en el lomo); la madera arrancada por un choque sin fuego no arde.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/escenario_verraco.gd

const RUTA: String = "res://escenas/PruebaSalaVerraco.tscn"
const ELEMENTO: Dictionary = {"fire": "fuego", "water": "agua", "earth": "tierra"}    ## runa → `Hechizo.elemento`
var vr: Verraco3D = null
var j: Jugador3D = null


func _poner(c_verraco: Vector2i, c_jugadora: Vector2i) -> void:
	vr._quitar_aviso()
	vr.global_position = Terreno3D.centro_de(c_verraco, Terreno3D.y_pies(c_verraco))
	vr._cambiar(Verraco3D.Fase.ACECHA)
	vr._t = 99.0                                            # sin el reposo
	colocar_jugador(c_jugadora)
	j.vida = 1.0e6
	j._t_inv = 0.0


func _esperar_fase(f: int, max_s: float) -> bool:
	var t: float = 0.0
	while vr.fase != f and t < max_s:
		t += await avanzar_s(1.0 / 30.0)
	return vr.fase == f


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	vr = z.nodo("verraco") as Verraco3D if z != null else null
	j = jugador as Jugador3D
	_ok("0 la pieza `verraco` lo monta en (14,2)", vr != null and Terreno3D.celda_de(vr.global_position) == Vector2i(14, 2), str(z.avisos) if z != null else "")
	if vr == null:
		return
	Repertoire.activate_all()
	var fuego: Hechizo = Hechizo.construir(load("res://nucleo/fire_rune.tres") as RuneData, {"flecha": 1})
	# --- 1 · con armadura (los elementos que NO son su debilidad; la debilidad va en la 9) ---
	var elementos: Array = ["fire", "water", "earth"]
	var no_debiles: Array = elementos.filter(func(e: String) -> bool: return ELEMENTO[e] != String(Verraco3D.DEBILIDAD.get(vr.barda, "")))
	var sin_dano: bool = true
	var v0: float = vr.vida
	var golpes0: int = vr.golpes_sin_efecto
	for e in no_debiles:
		var rd: RuneData = load("res://nucleo/%s_rune.tres" % e) as RuneData
		vr.on_spell_hit(rd, Vector3.LEFT, Hechizo.construir(rd, {"flecha": 1}))
		sin_dano = sin_dano and is_equal_approx(vr.vida, v0)
	_ok("1 con armadura de %s: %s no le quitan vida ni la agrietan" % [vr.barda, str(no_debiles)], sin_dano and vr.golpes_sin_efecto == golpes0 + no_debiles.size()
		and not vr.sin_armadura and vr.placas_rotas == 0 and not vr.agrietada)
	# --- 2 · contra la pared (la jugadora junto a ella: la embestida se pasa 2 casillas y llega al muro) ---
	await _poner(Vector2i(6, 2), Vector2i(2, 2))
	var en_pose: bool = await _esperar_fase(Verraco3D.Fase.POSE, 2.0)
	var av: AvisoAtaque3D = vr._aviso
	_ok("2 al verla se pone en pose con una línea en el suelo (ventana de esquiva de %.2f s)" % AvisoAtaque3D.VENTANA_CUERPO,
		en_pose and av != null and av.forma == "rect" and is_equal_approx(av.ventana, AvisoAtaque3D.VENTANA_CUERPO))
	var p_pose: Vector3 = vr.global_position
	await avanzar_s(Verraco3D.POSE_S * 0.6)
	_ok("2 en la pose se queda quieto", vr.fase == Verraco3D.Fase.POSE and vr.global_position.distance_to(p_pose) < 0.01)
	await _esperar_fase(Verraco3D.Fase.ATURDIDO, 3.0)
	_ok("2 embiste, la pilla y se estrella contra la pared: 1 placa y aturdido", vr.embestidas == 1 and vr.golpes_jugadora == 1 and vr.choques == 1 and vr.placas_rotas == 1
		and vr.fase == Verraco3D.Fase.ATURDIDO and vr.ultimo_choque == "muro", "embestidas %d · golpes %d · choques %d · placas %d · %s" % [vr.embestidas, vr.golpes_jugadora, vr.choques, vr.placas_rotas, vr.ultimo_choque])
	await avanzar_s(Verraco3D.ATURDIDO_S + 0.1)
	# --- 3 · barreras ---
	# 01/01/2027: puesto al día con R4 (`Balance.JABALI_CHOCA`, del 27/12 y de serie desde el 30/12): la barrera que aparece en la pose ya no lo frena,
	# embiste y choca contra ella. Hasta hoy esta parte pedía el frenazo de antes y fallaba. La regla apagada (frena) la mira `prueba_jabali_choca`, caso A.
	var choca_r4: bool = Verraco3D.Balance.JABALI_CHOCA
	await _poner(Vector2i(8, 2), Vector2i(4, 2))
	await _esperar_fase(Verraco3D.Fase.POSE, 2.0)
	Terreno3D.bloquear_celda(Vector2i(6, 2))               # una barrera NUEVA mientras se prepara
	if choca_r4:
		var choco: bool = await _esperar_fase(Verraco3D.Fase.ATURDIDO, 3.0)
		_ok("3 una barrera que aparece mientras se prepara no lo frena: embiste, choca contra ella y pierde una placa, sin pillar a la jugadora (R4)",
			choco and vr.frenazos == 0 and vr.choques == 2 and vr.placas_rotas == 2 and vr.golpes_jugadora == 1,
			"frenazos %d · choques %d · placas %d · golpes %d · contra %s" % [vr.frenazos, vr.choques, vr.placas_rotas, vr.golpes_jugadora, vr.ultimo_choque])
		Terreno3D.liberar_celda(Vector2i(6, 2))
		await avanzar_s(Verraco3D.ATURDIDO_S + 0.1)
		vr.placas_rotas = 0                                    # (que el choque de abajo no sea el tercero y le tire la armadura antes del paso 5)
		vr._pintar_placas()
	else:
		await avanzar_s(0.2)
		_ok("3 una barrera que aparece mientras se prepara lo hace frenar (R4 apagada)", vr.frenazos == 1 and vr.fase == Verraco3D.Fase.ACECHA and vr.choques == 1)
		Terreno3D.liberar_celda(Vector2i(6, 2))
	var ch3: int = vr.choques
	var pl3: int = vr.placas_rotas
	var fr3: int = vr.frenazos
	await _poner(Vector2i(8, 2), Vector2i(4, 2))
	await _esperar_fase(Verraco3D.Fase.EMBISTE, 2.0)
	Terreno3D.bloquear_celda(Vector2i(6, 2))               # y ahora cuando ya ha arrancado
	await _esperar_fase(Verraco3D.Fase.ATURDIDO, 2.0)
	_ok("3 una barrera puesta cuando ya ha arrancado lo para y le arranca una placa", vr.choques == ch3 + 1 and vr.placas_rotas == pl3 + 1 and vr.frenazos == fr3,
		"choques %d → %d · placas %d → %d · frenazos %d → %d" % [ch3, vr.choques, pl3, vr.placas_rotas, fr3, vr.frenazos])
	Terreno3D.liberar_celda(Vector2i(6, 2))
	await avanzar_s(Verraco3D.ATURDIDO_S + 0.1)
	vr.placas_rotas = 0
	vr._pintar_placas()
	# --- 4 · suelo mojado ---
	var ch4: int = vr.choques                              # (los choques de antes dependen de R4: aquí se cuenta desde lo que haya)
	await _poner(Vector2i(12, 6), Vector2i(6, 6))
	await _esperar_fase(Verraco3D.Fase.EMBISTE, 2.0)
	await _esperar_fase(Verraco3D.Fase.ACECHA, 3.0)
	_ok("4 sin agua se para antes de la pared (no choca)", vr.choques == ch4, "choques %d · en %s" % [vr.choques, Terreno3D.celda_de(vr.global_position)])
	for x in range(2, 12):
		Terreno3D.estados.poner(Vector2i(x, 6), EstadosSuelo3D.MOJADA, true)
	await _poner(Vector2i(12, 6), Vector2i(6, 6))
	await _esperar_fase(Verraco3D.Fase.EMBISTE, 2.0)
	await _esperar_fase(Verraco3D.Fase.ATURDIDO, 3.0)
	_ok("4 con el suelo mojado patina y se estrella más lejos", vr.patinazos >= 1 and vr.choques == ch4 + 1, "patinazos %d · choques %d · en %s" % [vr.patinazos, vr.choques, Terreno3D.celda_de(vr.global_position)])
	for x in range(2, 12):
		Terreno3D.estados.poner(Vector2i(x, 6), EstadosSuelo3D.MOJADA, false)
	await avanzar_s(Verraco3D.ATURDIDO_S + 0.1)
	# --- 5 · la armadura cae y no vuelve; sin ella, daño ---
	vr.placas_rotas = Verraco3D.PLACAS - 1
	vr._pintar_placas()
	await _poner(Vector2i(6, 2), Vector2i(2, 2))
	await _esperar_fase(Verraco3D.Fase.ATURDIDO, 5.0)
	_ok("5 al tercer choque cae la armadura", vr.sin_armadura and vr.placas_rotas == Verraco3D.PLACAS and vr.fase == Verraco3D.Fase.ATURDIDO and not vr._placas[0].visible and not vr._placas[2].visible)
	var v1: float = vr.vida
	var ok_el: bool = true
	var detalle: String = ""
	for e in elementos:
		var rd2: RuneData = load("res://nucleo/%s_rune.tres" % e) as RuneData
		var hz: Hechizo = Hechizo.construir(rd2, {"flecha": 1})
		var antes: float = vr.vida
		vr.on_spell_hit(rd2, Vector3.LEFT, hz)
		var esperado: float = hz.dano * Verraco3D.MULT_NUCLEO            # sigue aturdido
		ok_el = ok_el and absf((antes - vr.vida) - esperado) < 0.01
		detalle += " %s %.1f/%.1f" % [e, antes - vr.vida, esperado]
	_ok("5 sin armadura y aturdido: los tres elementos le quitan vida (×%.1f)" % Verraco3D.MULT_NUCLEO, ok_el and vr.vida < v1, detalle)
	await avanzar_s(Verraco3D.ATURDIDO_S + 0.1)
	vr.vida = vr.vida_max
	var vf: float = vr.vida
	vr.on_spell_hit(load("res://nucleo/fire_rune.tres") as RuneData, Vector3.LEFT, fuego)
	_ok("5 sin armadura y sin aturdir: daño ×1", vr.fase != Verraco3D.Fase.ATURDIDO and absf((vf - vr.vida) - fuego.dano) < 0.01, "%.1f → %.1f" % [vf, vr.vida])
	vr.vida = vr.vida_max
	var choques0: int = vr.choques
	await _poner(Vector2i(6, 2), Vector2i(2, 2))
	await _esperar_fase(Verraco3D.Fase.ATURDIDO, 5.0)
	_ok("5 un choque sin armadura quita DANO_CHOQUE y aturde", vr.choques == choques0 + 1 and absf((vr.vida_max - vr.vida) - Verraco3D.DANO_CHOQUE) < 0.01 and vr.fase == Verraco3D.Fase.ATURDIDO, "vida %.1f" % vr.vida)
	vr.vida_max = 1000.0                                    # que las embestidas de estos 10 s no lo maten
	vr.vida = vr.vida_max
	await avanzar_s(10.0)
	_ok("5 pasados 10 s la armadura no ha vuelto", vr.sin_armadura and vr.placas_rotas == Verraco3D.PLACAS and not vr._placas[1].visible)
	# --- 6 · voltereta perfecta ---
	for caso in [[0.4, false], [0.2, true]]:
		TiempoBruja.terminar(lanzador)
		await _poner(Vector2i(8, 6), Vector2i(4, 6))
		await _esperar_fase(Verraco3D.Fase.POSE, 2.0)
		var a: AvisoAtaque3D = vr._aviso
		while a != null and is_instance_valid(a) and a.queda() > float(caso[0]):
			await avanzar(1)
		var veces: int = TiempoBruja.veces
		j._t_roll = 0.0
		j._iniciar_voltereta(Vector3(0, 0, -1))
		_ok("6 voltereta a %.1f s de arrancar: %s" % [float(caso[0]), "tiempo bruja" if bool(caso[1]) else "nada"], (TiempoBruja.veces == veces + 1) == bool(caso[1]))
		TiempoBruja.terminar(lanzador)
		await _esperar_fase(Verraco3D.Fase.ACECHA, 4.0)
		await avanzar_s(Verraco3D.ATURDIDO_S + 0.2)
	# --- 7 · reintentar ---
	vr.vida = 10.0
	j.vida = 0.0
	j._morir()
	await avanzar(3)
	# 27/12/2026: la hace reaparecer la pantalla de muerte (1,45 s desde el 6/12, DIARIO). Llamar además a `reaparecer()` a mano la repetía más tarde y curaba
	# a los enemigos sueltos a mitad del paso 8. Se espera a que la pantalla termine.
	var t_muerte: float = reloj.t
	while j.pantalla_muerte.activa and reloj.t - t_muerte < 8.0:
		await avanzar(1)
	await avanzar(3)
	_ok("7 al reaparecer vuelve a su sitio entero y con la armadura puesta (G1)", vr.reinicios >= 1 and vr.placas_rotas == 0 and not vr.sin_armadura and vr._placas[0].visible and vr._placas[1].visible and vr._placas[2].visible and is_equal_approx(vr.vida, vr.vida_max) and Terreno3D.celda_de(vr.global_position) == Vector2i(14, 2))
	# --- 8 · D1: daño contra pared ---
	vr.set_physics_process(false)                           # que no estorbe
	var r: Dictionary = {"clase": "combate", "id": "goblin_warrior_chibi", "casa": Terreno3D.centro_de(Vector2i(2, 4), Terreno3D.y_pies(Vector2i(2, 4))), "nombre_nodo": "GoblinPared",
		"nombre": "Goblin guerrero", "debil": "", "resiste": "", "fijo": false, "quieto": true, "premia_tinta": true, "suelta_recogibles": false, "puestos_disparo": [],
		"puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	var g: Combate3D = Combate3D.recrear(r, maqueta as Node3D, j, lanzador)
	colocar_jugador(Vector2i(10, 6))
	await avanzar(3)
	g.health = 100.0
	g.vida_max = 100.0
	g.position = Terreno3D.centro_de(Vector2i(1, 4), Terreno3D.y_pies(Vector2i(1, 4))) + Vector3(-0.75, 0, 0)    # pegado a la pared oeste
	g._empuje = Vector3(-1.5, 0, 0)                         # flojo
	await avanzar_s(0.8)
	_ok("8 D1: empujado flojo contra la pared no pierde vida", g.choques_pared == 0 and is_equal_approx(g.health, 100.0), "choques %d · vida %.1f" % [g.choques_pared, g.health])
	g.stun_timer = 0.0
	g.position = Terreno3D.centro_de(Vector2i(1, 4), Terreno3D.y_pies(Vector2i(1, 4))) + Vector3(-0.75, 0, 0)
	g._empuje = Vector3(-9.0, 0, 0)                         # fuerte, hacia la pared oeste
	await avanzar_s(0.8)
	_ok("8 D1: empujado fuerte contra la pared pierde vida y queda aturdido", g.choques_pared == 1 and g.health < 100.0, "choques %d · vida %.1f" % [g.choques_pared, g.health])
	# --- 9 · barda de piedra y de madera: debilidad ---
	_ok("9 el verraco de la sala lleva la barda que pide el mapa (barda=madera); sin parámetro también madera (18/12)", vr.barda == "madera" and Verraco3D.BARDA_POR_DEFECTO == "madera")
	# 18/12 · las dos variantes con nombre: `jabali_madera` y `jabali_piedra` son el verraco con su barda fijada
	var av9: Array = []
	var pm: Variant = Puzle3D._leer_pieza(PackedStringArray(["pieza", "j1", "jabali_madera", "3", "4"]), 1, "", {}, av9)
	var pp: Variant = Puzle3D._leer_pieza(PackedStringArray(["pieza", "j2", "jabali_piedra", "3", "4", "mira=e"]), 2, "", {}, av9)
	_ok("9 `jabali_madera` y `jabali_piedra` son un verraco con barda de madera y de piedra", pm != null and pp != null and pm.tipo == "verraco" and pp.tipo == "verraco"
		and String(pm.p.get("barda", "")) == "madera" and String(pp.p.get("barda", "")) == "piedra" and av9.is_empty(), str(av9))
	var av9b: Array = []
	var px: Variant = Puzle3D._leer_pieza(PackedStringArray(["pieza", "j3", "jabali_piedra", "3", "4", "barda=madera"]), 3, "", {}, av9b)
	_ok("9 `jabali_piedra barda=madera` se rechaza con aviso", px == null and av9b.size() == 1, str(av9b))
	var runa_de: Dictionary = {"tierra": "earth", "fuego": "fire"}
	for b in ["piedra", "madera"]:
		var v := Verraco3D.new()
		v.name = "Verraco_" + b
		maqueta.add_child(v)
		v.preparar(Vector2i(10, 6), "s", 90.0, maqueta, b)
		v.set_physics_process(false)
		await avanzar(2)
		var n_grietas: int = 4 if b == "piedra" else 0                # flanquera izq. y der., lomera, testera
		_ok("9 %s: tres piezas de Meshy colgadas de los huesos (4 mallas, %d agrietadas)" % [b, n_grietas],
			v._placas.size() == 3 and v._piezas_sanas.size() == 4 and v._piezas_grietas.size() == n_grietas and v._placas.all(func(p: Node) -> bool: return p is BoneAttachment3D),
			"placas %d · sanas %d · grietas %d" % [v._placas.size(), v._piezas_sanas.size(), v._piezas_grietas.size()])
		var debil: String = String(Verraco3D.DEBILIDAD[b])
		var otro: String = "agua"
		var rd_otro: RuneData = load("res://nucleo/water_rune.tres") as RuneData
		v.on_spell_hit(rd_otro, Vector3.LEFT, Hechizo.construir(rd_otro, {"flecha": 1}))
		_ok("9 %s: el %s no la agrieta" % [b, otro], not v.agrietada and v.golpes_debilidad == 0 and is_equal_approx(v.vida, 90.0))
		var rd: RuneData = load("res://nucleo/%s_rune.tres" % runa_de[debil]) as RuneData
		var hz: Hechizo = Hechizo.construir(rd, {"flecha": 1})
		v.on_spell_hit(rd, Vector3.LEFT, hz)
		var hay: bool = v._piezas_sanas.size() == 4 and v._piezas_grietas.size() == n_grietas      # (sin piezas, los «all» de abajo pasarían en vacío)
		var se_ve: bool = false
		if b == "piedra":
			se_ve = hay and v._piezas_grietas.all(func(m: Node3D) -> bool: return m.visible) and v._piezas_sanas.all(func(m: Node3D) -> bool: return not m.visible)
		else:
			se_ve = hay and v._piezas_sanas.all(func(m: MeshInstance3D) -> bool: return m.visible and m.material_overlay != null)
		_ok("9 %s: 1.er golpe de %s la agrieta sin quitar vida (%s)" % [b, debil, "piezas agrietadas" if b == "piedra" else "chamuscada"],
			v.agrietada and not v.sin_armadura and is_equal_approx(v.vida, 90.0) and se_ve)
		# 01/01/2027: puesto al día con R4: la barda aguanta `golpes_que_aguanta()` golpes de su debilidad (4 con `Balance.JABALI_CHOCA`, de serie; 2 sin ella).
		# Hasta hoy pedía que cayera al segundo y fallaba.
		var aguanta: int = v.golpes_que_aguanta()
		for _g in range(aguanta - 2):
			v.on_spell_hit(rd, Vector3.LEFT, hz)
		_ok("9 %s: hasta el golpe %d de %s la barda sigue puesta, agrietada y sin quitar vida" % [b, aguanta - 1, debil],
			v.agrietada and not v.sin_armadura and v.golpes_debilidad == aguanta - 1 and v.placas_rotas == 0 and is_equal_approx(v.vida, 90.0),
			"golpes %d · placas %d · vida %.1f" % [v.golpes_debilidad, v.placas_rotas, v.vida])
		v.on_spell_hit(rd, Vector3.LEFT, hz)
		_ok("9 %s: el golpe %d de %s la tira entera (sin armadura, sin quitar vida)" % [b, aguanta, debil],
			v.sin_armadura and v.placas_rotas == Verraco3D.PLACAS and v._placas.all(func(p: Node3D) -> bool: return not p.visible) and is_equal_approx(v.vida, 90.0))
		v.on_spell_hit(rd, Vector3.LEFT, hz)
		_ok("9 %s: sin armadura, la %s ya le quita vida" % [b, debil], v.vida < 90.0, "vida %.1f" % v.vida)
		v.reiniciar()
		_ok("9 %s: al reiniciar vuelve entera y sin grietas" % b, hay and not v.agrietada and v.golpes_debilidad == 0 and not v.sin_armadura
			and v._placas.all(func(p: Node3D) -> bool: return p.visible) and v._piezas_sanas.all(func(m: MeshInstance3D) -> bool: return m.visible and m.material_overlay == null))
		v.queue_free()
	# --- 10 · cómo caen las piezas: la piedra rebota y se desmorona; la madera con fuego arde en el suelo y el jabalí queda chamuscado un rato ---
	for b in ["piedra", "madera"]:
		for n in get_nodes_in_group("verraco_pieza_suelta"):
			n.queue_free()
		await avanzar(1)
		var v := Verraco3D.new()
		v.name = "VerracoCae_" + b
		maqueta.add_child(v)
		v.preparar(Vector2i(10, 6), "s", 90.0, maqueta, b)
		v.set_physics_process(false)
		await avanzar(2)
		var rd: RuneData = load("res://nucleo/%s_rune.tres" % ("earth" if b == "piedra" else "fire")) as RuneData
		var hz: Hechizo = Hechizo.construir(rd, {"flecha": 1})
		for _g in range(v.golpes_que_aguanta()):               # el último golpe que aguanta tira la barda entera (4 con R4, 2 sin ella)
			v.on_spell_hit(rd, Vector3.LEFT, hz)
		var sueltas: Array = get_nodes_in_group("verraco_pieza_suelta")
		_ok("10 %s: al caer la barda salen 4 piezas sueltas al mundo" % b, sueltas.size() == 4, "%d" % sueltas.size())
		var y0: float = v.global_position.y
		await avanzar_s(0.9)
		sueltas = get_nodes_in_group("verraco_pieza_suelta")
		var en_suelo: bool = sueltas.all(func(p: Node3D) -> bool: return p.get("fase") != "cae" and absf(p.global_position.y - (y0 + 0.12)) < 0.05)
		if b == "piedra":
			_ok("10 piedra: caen al suelo con un bote", en_suelo and sueltas.all(func(p: Node) -> bool: return int(p.get("botes")) == 1), str(sueltas.map(func(p: Node) -> String: return "%s/%d" % [p.get("fase"), int(p.get("botes"))])))
			await avanzar_s(Verraco3D.PIEDRA_REPOSO_S + 0.6)
			_ok("10 piedra: se desmoronan y desaparecen", get_nodes_in_group("verraco_pieza_suelta").is_empty(), "%d quedan" % get_nodes_in_group("verraco_pieza_suelta").size())
			_ok("10 piedra: el jabalí no queda chamuscado", v.quemado_t == 0.0 and v._lenguas_quemado.is_empty())
		else:
			v._animar(0.0)                                          # (sin _physics_process: la capa se pone a mano)
			var con_fuego: bool = sueltas.all(func(p: Node) -> bool: return p.get("fase") == "arde" and not (p.get("llamas") as Array).is_empty())
			_ok("10 madera: caen al suelo y se prenden (FuegoToy en cada pieza)", en_suelo and con_fuego, str(sueltas.map(func(p: Node) -> String: return "%s/%d" % [p.get("fase"), (p.get("llamas") as Array).size()])))
			_ok("10 madera: el jabalí queda chamuscado (%d lamidas en el lomo, %.0f s)" % [Verraco3D.LENGUAS_QUEMADO.size(), Verraco3D.QUEMADO_S],
				v.quemado_t > 0.0 and v._lenguas_quemado.size() == Verraco3D.LENGUAS_QUEMADO.size() and v._brasas_quemado != null and v._mallas_modelo[0].material_overlay == v._mat_quemado,
				"t %.1f · lamidas %d" % [v.quemado_t, v._lenguas_quemado.size()])
			await avanzar_s(Verraco3D.MADERA_ARDE_S + 0.6)
			_ok("10 madera: se consumen y desaparecen", get_nodes_in_group("verraco_pieza_suelta").is_empty(), "%d quedan" % get_nodes_in_group("verraco_pieza_suelta").size())
			v._seguir_quemado(Verraco3D.QUEMADO_S)              # (sin _physics_process: el reloj a mano)
			v._animar(0.0)
			_ok("10 madera: pasado QUEMADO_S el jabalí se apaga", v.quemado_t == 0.0 and v._lenguas_quemado.is_empty() and v._mallas_modelo[0].material_overlay == null)
		v.queue_free()
	# madera arrancada por un choque, sin fuego: no arde
	var vc := Verraco3D.new()
	maqueta.add_child(vc)
	vc.preparar(Vector2i(10, 6), "s", 90.0, maqueta, "madera")
	vc.set_physics_process(false)
	await avanzar(2)
	vc.placas_rotas = 1
	vc._pintar_placas()
	await avanzar_s(0.9)
	var sc: Array = get_nodes_in_group("verraco_pieza_suelta")
	_ok("10 madera arrancada por un choque (sin fuego): cae y no arde", not sc.is_empty() and sc.all(func(p: Node) -> bool: return p.get("fase") != "arde") and vc.quemado_t == 0.0, "%d piezas" % sc.size())
	vc.queue_free()

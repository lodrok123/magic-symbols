extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · Fase 1 del pulido de animaciones (docs/PLAN_PULIDO_ANIMACIONES_2026-12-26.md): qué clip suena en cada momento.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pulido_animaciones.gd

const Fase = LobernoSalto.Fase


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	var j := jugador as Jugador3D
	j.vida = 1.0e6
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and (n as Combate3D).pj != null and (n as Combate3D).pj.id.begins_with("goblin"):
			(n as Combate3D).retirar()
	await _golpe(j)
	await _reacciones(j)
	await _loberno(j)
	await _ahogo()
	await _jabali()
	await _vecinos()


func _golpe(j: Jugador3D) -> void:
	var cinto: Node3D = j.pj._libro_cinto()
	_ok("golpe F: lleva el grimorio en el cinto", cinto != null and cinto.visible)
	_ok("golpe F: el impacto cae cuando caía", is_equal_approx(Pj3D.GOLPE_MID_INSTANTE / (Pj3D.GOLPE_MID_HASTA / GolpeCuerpo.DUR), Pj3D.golpe_retardo(GolpeCuerpo.DUR)))
	j._iniciar_golpe_cuerpo()
	await avanzar_s(0.2)
	_ok("golpe F: empuja con el grimorio, que ha salido del cinto", j.pj.clip_actual() == Pj3D.GolpeGrimorio.CLIP and j.pj._golpe_grimorio.activo() and not cinto.visible, j.pj.clip_actual())
	await avanzar_s(0.7)
	_ok("golpe F: y vuelve al cinto", not j.pj._golpe_grimorio.activo() and cinto.visible)
	Pj3D.GOLPE_GRIMORIO = false
	j._pegar_cd = 0.0
	j._iniciar_golpe_cuerpo()
	await avanzar_s(0.2)
	_ok("golpe F: con el interruptor apagado, el de antes", j.pj.clip_actual() == "MageSoellCast001" and cinto.visible, j.pj.clip_actual())
	Pj3D.GOLPE_GRIMORIO = true
	await avanzar_s(0.8)


## Fase 2: las reacciones de Mid (`jugador/reacciones_mid.gd`).
func _reacciones(j: Jugador3D) -> void:
	Guardia.REQUIERE_BRAZAL_EN_RUTA = false
	var R := Pj3D.ReaccionesMid
	for encendido in [true, false]:
		Pj3D.REACCIONES_MID = encendido
		var con: String = "" if encendido else " (apagado: como antes)"
		for caso in ["perfecta", "bloqueo"]:
			await avanzar_s(0.8)
			j.guardia.t_baja = 99.0
			Input.action_press("guardia")
			await avanzar(3 if caso == "perfecta" else 15)
			var vida: float = j.vida
			j.recibir_dano(8.0, j.position + Vector3(1.2, 0, 0))
			await avanzar(4)
			_ok("%s%s: su clip, sin daño" % [caso, con], (j.pj.clip_actual() == R.clip(caso)) == encendido and j.vida == vida, j.pj.clip_actual())
			await avanzar_s(0.8)
			_ok("%s%s: después vuelve al reposo, con la guardia alta" % [caso, con], j.pj.animacion_actual == "idle" and j.guardia.levantada, j.pj.animacion_actual)
			Input.action_release("guardia")
		await avanzar_s(0.8)
		j.pj.apuntar("frente", "fuego")
		j.animacion_externa = true
		await avanzar(15)
		j._t_inv = 0.0
		j.recibir_dano(5.0, j.position + Vector3(1.2, 0, 0))
		_ok("golpe con el libro abierto%s" % con, (j.pj.clip_actual() == R.clip("encaja")) == encendido and j.pj.casteo_libro_activo() and j._t_golpe == Jugador3D.T_GOLPE, j.pj.clip_actual())
		j.pj.soltar_lanzar()
		j.animacion_externa = false
		await avanzar_s(0.8)
		j._t_inv = 0.0
		j.recibir_dano(5.0, j.position + Vector3(1.2, 0, 0))
		_ok("golpe sin el libro%s: el de siempre" % con, j.pj.clip_actual() != R.clip("encaja"), j.pj.clip_actual())
		await avanzar_s(0.8)
	Pj3D.REACCIONES_MID = true
	# Moverse la corta.
	j.guardia.t_baja = 99.0
	Input.action_press("guardia")
	await avanzar(15)
	j.recibir_dano(8.0, j.position + Vector3(1.2, 0, 0))
	await avanzar(2)
	Input.action_press("mover_derecha")
	await avanzar(3)
	_ok("bloqueo: andar lo corta", not j.pj.animacion_actual.begins_with("mid_"), j.pj.animacion_actual)
	Input.action_release("guardia")
	Input.action_press("correr")
	await avanzar(15)
	Input.action_press("saltar")
	await avanzar(3)
	Input.action_release("saltar")
	var clips: Array = []
	# Los 45 fotogramas originales a 30 Hz equivalen a 1,5 s de simulación.
	var inicio_salto: float = reloj.t
	while reloj.t - inicio_salto < 1.5 - 1.0e-6:
		await avanzar(1)
		if clips.is_empty() or clips.back() != j.pj.animacion_actual:
			clips.append(j.pj.animacion_actual)
	_ok("cae corriendo: enlaza con la carrera", clips.find("mid_cae_corre") >= 0 and clips.find("run") > clips.find("mid_cae_corre") and not clips.has("salto_caer"), str(clips))
	Input.action_release("correr")
	Input.action_release("mover_derecha")
	await avanzar_s(0.5)
	# Ningún rol de siempre se ha quedado con un clip de Mid.
	var robados: Array = Pj3D.SINONIMOS.keys().filter(func(r: String) -> bool: return j.pj.clip_de(r).begins_with("Mid_"))
	_ok("los demás roles conservan su clip", robados.is_empty(), str(robados))


func _loberno(j: Jugador3D) -> void:
	var c := Vector2i(14, 11)
	var g: Combate3D = Combate3D.recrear({"clase": "combate", "id": "loberno", "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "P_loberno", "nombre": "loberno", "debil": "", "resiste": "",
		"fijo": false, "quieto": false, "premia_tinta": true, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}, maqueta as Node3D, j, lanzador)
	j.global_position = Vector3(g.position.x - 4.6, j.global_position.y, g.position.z)
	var vistos: Dictionary = {}
	for _i in range(150):
		await avanzar(1)
		var f: int = g._salto.fase
		if f != Fase.LIBRE:
			var lista: Array = vistos.get_or_add(f, [])
			if not lista.has(g.pj.clip_actual()):
				lista.append(g.pj.clip_actual())
		elif not vistos.is_empty():
			break
	_ok("loberno: agazapado, Creep", (vistos.get(Fase.AGAZAPADO, []) as Array).has("Creep"), str(vistos))
	_ok("loberno: en el aire, solo Gallop_Jump", vistos.get(Fase.VUELO, []) == ["Gallop_Jump"])
	_ok("loberno: al caer se recompone y pasa al reposo", (vistos.get(Fase.DESCANSO, []) as Array).has("Jump_ToIdle") and (vistos.get(Fase.DESCANSO, []) as Array).back() == "Idle")
	_ok("loberno: deja de estar agachado", g._marcha.agachado == 0.0)
	g.retirar()


func _ahogo() -> void:
	for id in ["goblin_warrior_chibi", "goblin_espadachin"]:
		var pj := Pj3D.new()
		maqueta.add_child(pj)
		pj.grafo = ArbolAnimPj.GRAFO_REDUCIDO
		pj.cargar(id)
		pj.poner_equipo_visible("escudo", false)               # como cuando `Escudo3D` lleva el de verdad
		var arma: Node3D = pj.pieza_equipo("garrote") if id == "goblin_warrior_chibi" else pj.pieza_equipo("espada_goblin")
		await avanzar(3)
		_ok("%s: de pie lleva el arma, y el escudo de adorno sigue escondido" % id, arma.visible and not pj.pieza_equipo("escudo").visible)
		pj.jugar("drown", true)
		await avanzar(3)
		_ok("%s: ahogándose no lleva el arma" % id, pj.estado_anim() == "drown" and not arma.visible, pj.estado_anim())
		pj.jugar("idle")
		await avanzar(3)
		_ok("%s: y al volver, el arma sí y el escudo de adorno no" % id, arma.visible and not pj.pieza_equipo("escudo").visible)
		pj.queue_free()


func _jabali() -> void:
	var v := Verraco3D.new()
	maqueta.add_child(v)
	v.preparar(Vector2i(14, 11), "o", Verraco3D.VIDA, maqueta, "madera")
	await avanzar(3)
	if v._ap == null:
		_ok("jabalí: tiene su modelo", false)
		return
	v._cambiar(Verraco3D.Fase.ATURDIDO)
	var ultimo: String = ""
	while v.fase == Verraco3D.Fase.ATURDIDO:
		await avanzar(1)
		if v.fase == Verraco3D.Fase.ATURDIDO:
			ultimo = v._ap.current_animation
	_ok("jabalí: aturdido hasta el final, con la cabeza caída", ultimo == "Idle_2_HeadLow", ultimo)
	await avanzar(3)
	_ok("jabalí: después vuelve a lo suyo", v._ap.current_animation in ["Idle", "Eating"], v._ap.current_animation)
	v.queue_free()


func _vecinos() -> void:
	var instantes: Dictionary = {}
	var lenador: Node3D = null
	for i in 5:
		var a: Node3D = load("res://arte/piezas/sumicio/sumiciu.tscn").instantiate()
		a.set("oficio", 2)
		maqueta.add_child(a)
		instantes[snappedf((a.get("_animador") as AnimationPlayer).current_animation_position, 0.1)] = true
		lenador = a
	_ok("vecinos: no empiezan el reposo a la vez", instantes.size() >= 3, str(instantes.keys()))
	_ok("leñador: lleva el hacha en la mano", preload("res://presentacion/hacha_sumicio.gd").poner(lenador) != null and lenador.find_child("Hacha", true, false) is BoneAttachment3D)

@abstract
# Combate3D, capa 2 de 9: dormir lejos, pasos, hitstop, reacciones visuales, estados elementales (veneno, quemado, fuego por contacto).
extends "res://enemigos/combate/combate_datos.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _reaccion_suelo() -> void
@abstract func _cancelar_ataque() -> void
@abstract func _efectos_elemental(delta: float) -> void
@abstract func receive_damage(cantidad: float, _desde_nivel: int = 0) -> void

func multiplicador(elemento: String) -> float:
	if _jefe_elem != null and elemento == "fuego":
		return ElementalJefe.RESISTENCIA_FUEGO
	if elemento == "":
		return 1.0
	if elemento == debil:
		return MULT_DEBIL
	if elemento == resiste or (resiste == "agua" and elemento == "hielo"):
		return MULT_RESISTE
	return 1.0

## A4: avisa de una reacción con nombre (catálogo de Mundo3D.REACCIONES) en el centro del cuerpo. Qué se ve y suena lo decide el Pipeline.
func _reaccionar(nombre: String, punto: Variant = null) -> void:
	var p: Vector3 = (punto as Vector3) if punto != null else _pos_mundo() + Vector3(0.0, altura * 0.5, 0.0)
	Mundo3D.avisar_reaccion(nombre, p, self)

func _dormido_lejos(delta: float) -> bool:
	_t_dormir -= delta
	if _t_dormir > 0.0 and (not dormido or _sigue_tranquilo()):
		return dormido
	_t_dormir = T_MIRAR_DORMIR * randf_range(0.8, 1.2)     # repartidos: no miran todos en el mismo fotograma
	if dormido:
		_reaccion_suelo()                          # el suelo bajo sus pies sigue contando (puede aturdirlo o quemarlo: eso lo despierta abajo)
	var toca: bool = _sigue_tranquilo() and jugador != null and is_instance_valid(jugador) and _dist(jugador.position) > DIST_DORMIR and not _cerca_de_camara()
	if toca != dormido:
		_poner_dormido(toca)
	return dormido

## Nada en marcha: patrulla sin objetivo ni estados, golpes, ataques o empujes a medias. Lo raro (jefes, IA de encargo) no duerme nunca.
func _sigue_tranquilo() -> bool:
	return estado == "patrulla" and objetivo == null and _jefe_elem == null and not ia_propia.is_valid() and not saliendo and plantado <= 0.0 \
		and cebo_t <= 0.0 and _empuje.length() <= 0.1 and _fase_empuje == FASE_NINGUNA and quemando <= 0.0 and congelado <= 0.0 and envenenado <= 0.0 \
		and mojado <= 0.0 and patina <= 0.0 and enraizado <= 0.0 and costra <= 0.0 and lento <= 0.0 and stun_timer <= 0.0 and interrupcion <= 0.0 and _hitstop <= 0.0 and _ataque <= 0.0 \
		and _carga <= 0.0 and not _golpe_pendiente and _t_elev <= 0.0 and (_salto == null or not _salto.activo()) and not arde_siempre and _t_firme <= 0.0

func _cerca_de_camara() -> bool:
	if not is_inside_tree():
		return true
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return true
	var p: Vector3 = global_position + Vector3(0.0, altura * 0.5, 0.0)
	if cam.is_position_behind(p):
		return false
	var tam: Vector2 = get_viewport().get_visible_rect().size
	var s: Vector2 = cam.unproject_position(p)
	var m: Vector2 = tam * MARGEN_CAMARA_DORMIR
	return s.x >= -m.x and s.y >= -m.y and s.x <= tam.x + m.x and s.y <= tam.y + m.y

func _poner_dormido(si: bool) -> void:
	dormido = si
	if pj == null or not is_instance_valid(pj):
		return
	if si:
		_modo_pj_despierto = pj.process_mode
		pj.process_mode = Node.PROCESS_MODE_DISABLED     # la animación se queda en su pose (está fuera de cámara)
	else:
		pj.process_mode = _modo_pj_despierto as Node.ProcessMode
		_t_dormir = T_MIRAR_DORMIR

## 2/11 (tarea R): las pisadas del enemigo. No hay evento de apoyo en los clips, así que suenan POR DISTANCIA recorrida (cada `zancada_sonido` u, que es una pisada de las del clip `walk`).
## Solo cuenta el movimiento propio: un empujón (`_empuje`), un salto de más de ZANCADA_TELEPORTE en un fotograma o ir en el aire no suenan.
func _sonar_pasos() -> void:
	if snd_paso == "":
		return
	var pos: Vector3 = Vector3(position.x, 0.0, position.z)
	if _paso_prev.x == INF:
		_paso_prev = pos
		return
	var d: float = pos.distance_to(_paso_prev)
	_paso_prev = pos
	if d > ZANCADA_TELEPORTE or _empuje.length() > 0.3 or _salto_y > 0.05:
		return
	_paso_acc += d
	if _paso_acc >= zancada_sonido:
		_paso_acc = fmod(_paso_acc, zancada_sonido)
		if _jefe_elem == null or not _jefe_elem.al_pisada():       # 2/12 (Pablo): la pisada del jefe pesa (más grave, temblor y polvo; ElementalJefe)
			Sfx3D.play(self, snd_paso)

## Congela a este enemigo `t` s (si ya estaba congelado más rato, no se acorta). La animación se para con velocidad 0.
func _iniciar_hitstop(t: float) -> void:
	if t <= 0.0 or t <= _hitstop:
		return
	_hitstop = t
	if pj != null and is_instance_valid(pj):
		pj.set_velocidad_animacion(0.0)

## Devuelve la velocidad de animación que tocaba (congelado = 0; atacando = la del ataque; si no, 1). Si hay un `hit` pendiente, _animar lo pondrá a 1.
func _fin_hitstop() -> void:
	_hitstop = 0.0
	if pj == null or not is_instance_valid(pj):
		return
	var v: float = 1.0
	if congelado > 0.0:
		v = 0.0
	elif _ataque > 0.0:
		v = _ataque_vel
	pj.set_velocidad_animacion(v)

## Aplastamiento (no al elemental: su tamaño lo lleva el tween del agua con `set_alto`, que pisaría el factor) y salto visual del viento y la tierra.
func _reaccion_visual(el: String) -> void:
	# La pausa del impacto inmoviliza al enemigo. Al terminar, conservar la
	# altura del salto interrumpido y aterrizar mientras retrocede.
	var caida := false
	if contacto_haz != Vector3.INF and _salto != null and _salto.activo() and interrupcion > 0.0:
		var alto := _salto_y
		var volando := _salto.fase == LobernoSalto.Fase.VUELO
		var baja := _salto.recorrido > 0.55 * _salto.largo
		_cancelar_ataque()
		if volando and alto > 0.01:
			caida = true
			if _tw_salto != null and _tw_salto.is_valid():
				_tw_salto.kill()
			_salto_y = alto
			var impulso := -0.5 if baja else (1.35 if SALTO_ELEMENTOS.has(el) else 0.35)
			var gravedad := 23.0
			var duracion := (impulso + sqrt(impulso * impulso + 2.0 * gravedad * alto)) / gravedad
			_tw_salto = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			_tw_salto.tween_interval(maxf(_hitstop, 0.0))
			_tw_salto.tween_method(func(t: float) -> void: _salto_y = maxf(0.0, alto + impulso * t - 0.5 * gravedad * t * t), 0.0, duracion, duracion)
			_tw_salto.tween_callback(func() -> void: _salto_y = 0.0)
	if not elemental and pj != null and is_instance_valid(pj):
		_cancelar_squash()
		var esc: Vector3 = Vector3.ONE.lerp(SQUASH_ESCALA, _k_golpe)     # tarea P: el aplastamiento sigue a la fuerza del empujón
		_poner_squash(esc)
		_tw_squash = create_tween()
		_tw_squash.tween_method(_poner_squash, esc, Vector3.ONE, SQUASH_TIEMPO) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not caida and SALTO_ELEMENTOS.has(el) and _fase_empuje == FASE_NINGUNA and not (_golpe_firme and _salto != null and _salto.activo()):      # lanzado por el aire, el saltito sobra. 27/12 R5: ni con un golpe ligero a media carrera de su salto
		if _tw_salto != null and _tw_salto.is_valid():
			_tw_salto.kill()
		_tw_salto = create_tween()
		_tw_salto.tween_method(func(t: float) -> void: _salto_y = SALTO_ALTO * sin(PI * t), 0.0, 1.0, SALTO_TIEMPO)
		_tw_salto.tween_callback(func() -> void: _salto_y = 0.0)

## Estrella de impacto del elemento sobre el enemigo y un temblor de cámara: más fuerte si es su punto débil (T-CP2 / MEJORAS_POTENCIA §2). Sin `_fx` en el mundo
## (escenarios sin ventana) no hace nada.
## Gamefeel (28/10): y un chorro de partículas en la DIRECCIÓN del golpe (`dir`; el golpe F, sin elemento, solo eso y en blanco).
func _impacto_visual(el: String, debil: bool, dir: Vector3 = Vector3.ZERO) -> void:
	if not muerto:
		_respingar(dir)
		Sensacion3D.golpe_enemigo(self, el, debil)    # gamefeel lote 4: el cuerpo suena (solo con elemento: el golpe F y el «Piedra» ya suenan)
	var k_temblor: float = _k_golpe if Sensacion3D.ACTIVA else 1.0      # tarea C2: el temblor sigue a la fuerza del empujón (con la sensación apagada, el de siempre)
	_k_golpe = 1.0                                    # tarea P: ya se usó; el siguiente golpe sin empuje vuelve a la fuerza normal
	var fx: Variant = mundo.get("_fx") if mundo != null else null
	if not (fx is Vfx3D) or not is_inside_tree():
		return
	if Sensacion3D.ACTIVA and Vector2(dir.x, dir.z).length() > 0.01:
		(fx as Vfx3D).golpe_direccional(contacto_haz if contacto_haz != Vector3.INF else global_position + Vector3(0.0, 0.55, 0.0), dir, el, (1.4 if debil else 1.0) * (k_temblor if contacto_haz != Vector3.INF else 1.0))
	if not Vfx3D.ELEMENTOS.has(el):
		return
	(fx as Vfx3D).golpe_estrella(contacto_haz if contacto_haz != Vector3.INF else global_position + Vector3(0.0, 0.6, 0.0), el, (1.5 if debil else 1.0) * (0.62 if contacto_haz != Vector3.INF and _salto != null else 1.0))
	# Tarea C2/C3: débil = TEMBLOR_DEBIL tal cual; si no, TEMBLOR_GOLPE × la fuerza del empujón con tope TEMBLOR_MAX. `temblor_golpe` junta los de un mismo fotograma en el mayor.
	var t_temblor: float = TEMBLOR_DEBIL if debil else minf(TEMBLOR_GOLPE * k_temblor, TEMBLOR_MAX)
	Sensacion3D.temblor_golpe(fx as Vfx3D, t_temblor)
	impactos_visuales += 1

## Gamefeel lote 3: el modelo da un tirón hacia donde va el golpe (o lejos de la jugadora si el golpe no trae dirección) y vuelve. Corre aunque esté en
## hitstop (el tween es del nodo, no de su IA): es justo lo que se ve mientras está congelado. El nodo, la colisión y el aviso no se mueven.
func _respingar(dir: Vector3) -> void:
	if not Sensacion3D.ACTIVA or not is_inside_tree() or Sensacion3D.RESPINGO <= 0.0:
		return
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.01 and jugador != null and is_instance_valid(jugador):
		d = position - jugador.position
		d.y = 0.0
	if d.length() < 0.01:
		return
	var f: float = Sensacion3D.RESPINGO * (0.6 if elemental else 1.0) * _k_golpe
	if _tw_respingo != null and _tw_respingo.is_valid():
		_tw_respingo.kill()
	Sensacion3D.cuenta["respingo"] = int(Sensacion3D.cuenta["respingo"]) + 1
	var t: float = maxf(Sensacion3D.T_RESPINGO, 0.02)
	_tw_respingo = create_tween()
	_tw_respingo.tween_property(self, "respingo", d.normalized() * f, t * 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw_respingo.tween_property(self, "respingo", Vector3.ZERO, t * 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Aplica un factor de aplastamiento RELATIVO al anterior (escala × nuevo / viejo), así se compone con cualquier otra escala de pj.
func _poner_squash(f: Vector3) -> void:
	if pj == null or not is_instance_valid(pj):
		return
	var s: Vector3 = pj.scale
	pj.scale = Vector3(s.x / _squash.x * f.x, s.y / _squash.y * f.y, s.z / _squash.z * f.z)
	_squash = f

func _cancelar_squash() -> void:
	if _tw_squash != null and _tw_squash.is_valid():
		_tw_squash.kill()
	_poner_squash(Vector3.ONE)

func _efectos(delta: float) -> void:
	_reaccion_suelo()
	_barra_t = maxf(0.0, _barra_t - delta)
	_destello = maxf(0.0, _destello - delta)
	cegado = maxf(0.0, cegado - delta)
	investiga = maxf(0.0, investiga - delta)
	enraizado = maxf(0.0, enraizado - delta)
	costra = maxf(0.0, costra - delta)
	if arde_siempre and mojado <= 0.0 and congelado <= 0.0:
		quemando = maxf(quemando, ARDE_SIEMPRE_MIN_S)        # 8/12: el que nace ardiendo no se consume (ver `arde_siempre`)
	if quemando > 0.0:
		quemando -= delta
		if quemando <= 0.0:
			_reaccionar(Mundo3D.R_CONSUMIDO)                # se le acabó el fuego solo: el Pipeline corta las llamas del cuerpo con `consumido`
		_tick_fuego -= delta
		if _tick_fuego <= 0.0 and arde_siempre:
			_tick_fuego = 0.5                               # 8/12: arde sin herirse
		elif _tick_fuego <= 0.0:
			_tick_fuego = 0.5
			_num_elemento = "fuego"
			_dano_continuo = true
			var tic := ELEM_IGNITE if elemental else 3.0 * multiplicador("fuego")
			receive_damage(tic * ElementalJefe.RESISTENCIA_FUEGO if _jefe_elem != null else tic)       # 5/12: el tic respeta `debil` (x1,5) y `resiste` (x0,75) como el impacto
			_dano_continuo = false
			if muerto:
				return
	_fuego_por_contacto(delta)
	if muerto:
		return
	if envenenado > 0.0:
		envenenado = maxf(0.0, envenenado - delta)
		_tick_veneno -= delta
		if _tick_veneno <= 0.0:
			_tick_veneno = TICK_VENENO
			_num_elemento = "veneno"
			_dano_continuo = true
			receive_damage(_dps_veneno * TICK_VENENO)
			_dano_continuo = false
			if muerto:
				return
		if envenenado <= 0.0:
			_dps_veneno = 0.0
	_aguante_zona(delta)
	if muerto:
		return
	var estaba_mojado: bool = mojado > 0.0
	var estaba_congelado: bool = congelado > 0.0
	mojado = maxf(0.0, mojado - delta)
	congelado = maxf(0.0, congelado - delta)
	if congelado > 0.0 and not has_method("congelar_en_bloque"):          # 18/11: bloques de hielo pegados, cuadraditos celestes y vaho (CongeladoToy; se quita solo). El limo ya se hace cubo
		CongeladoToy.asegurar(self, altura)
	if quemando > 0.0 and not muerto:                                     # 18/11: el cuerpo incandescente, lenguas en cabeza y hombros, brasas y luz (ArdiendoToy; se quita solo)
		ArdiendoToy.asegurar(self, altura)
	if estaba_mojado and mojado <= 0.0:
		_reaccionar(Mundo3D.R_SECADO)
	if estaba_congelado and congelado <= 0.0:
		_reaccionar(Mundo3D.R_DERRETIDO)
	lento = maxf(0.0, lento - delta)
	_t_patina_inmune = maxf(0.0, _t_patina_inmune - delta)
	_t_anim = maxf(0.0, _t_anim - delta)
	_avanzar_empujado(delta)
	_ataque = maxf(0.0, _ataque - delta)
	_descanso = maxf(0.0, _descanso - delta)
	if elemental:
		_efectos_elemental(delta)


## --- F4 · Estados del mundo: veneno, calor, frío ---

## ¿No le afecta `estado` ("veneno", "calor", "frio")? (`inmune_estados`; el limo de fuego lo amplía.)
func inmune_a(estado: String) -> bool:
	return inmune_estados.has(estado)

## Envenena `segundos` s a `dps` por segundo (lo hace la nube de veneno, `NubeVeneno3D`). false si es inmune o ya murió. Se queda con lo más largo y lo más fuerte, como `golpe`.
func envenenar(dps: float, segundos: float) -> bool:
	if muerto or inmune_a("veneno"):
		return false
	envenenado = maxf(envenenado, segundos)
	_dps_veneno = maxf(_dps_veneno, dps)
	return true

func lavar_veneno() -> bool:
	if not AGUA_LAVA_VENENO or envenenado <= 0.0:
		return false
	envenenado = 0.0
	_dps_veneno = 0.0
	_tick_veneno = 0.0
	FeedbackReaccion3D.rafaga(self, FeedbackReaccion3D.Rastro.LAVADO)
	return true

## ¿Está protegido de `estado` ahora? Inmune, o la misma regla de la jugadora: calor → mojado (o la casilla mojada, o en el agua); frío → un brasero o fogata encendidos a ≤ 2 casillas.
func protegido_de(estado: String) -> bool:
	if inmune_a(estado):
		return true
	var c: Vector2i = Terreno3D.celda_de(position)
	match estado:
		"calor":
			return mojado > 0.0 or Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA) or Terreno3D.es_agua(c)
		"frio":
			if _t_brasero_e <= 0.0:
				_t_brasero_e = EstadoZona3D.PERIODO_BRASERO
				_brasero_cerca_e = is_inside_tree() and EstadoZona3D.brasero_cerca(get_tree(), position, float(BD.estado_mundo("frio").get("brasero_casillas", 2)))
			return _brasero_cerca_e
	return false

## El aguante del enemigo: un paso con los estados de su casilla (casi siempre vacíos: sale enseguida).
func _aguante_zona(delta: float) -> void:
	_t_brasero_e = maxf(0.0, _t_brasero_e - delta)
	if aguante >= EstadoZona3D.AGUANTE_MAX and EstadoZona3D.actual == null:
		return
	var zona: Array = Mundo3D.estado_zona(Terreno3D.celda_de(position))
	if zona.is_empty() and aguante >= EstadoZona3D.AGUANTE_MAX:
		return
	var prot: Dictionary = {}
	for e in ["calor", "frio"]:
		prot[e] = zona.has(e) and protegido_de(e)
	var r: Dictionary = EstadoZona3D.paso_aguante(aguante, delta, zona, prot, mojado > 0.0 or Terreno3D.estados.tiene(Terreno3D.celda_de(position), EstadosSuelo3D.MOJADA))
	aguante = float(r["valor"])
	if float(r["dano"]) > 0.0:
		_acum_dano_aguante += float(r["dano"])
		_t_dano_aguante += delta
		if _t_dano_aguante >= 0.5:
			_t_dano_aguante = 0.0
			var d: float = _acum_dano_aguante
			_acum_dano_aguante = 0.0
			_num_elemento = ""
			_dano_continuo = true
			receive_damage(d)
			_dano_continuo = false
	else:
		_t_dano_aguante = 0.0
		_acum_dano_aguante = 0.0


## --- A2 · El fuego pasa por contacto ---

## ¿Está ardiendo este enemigo? (quemadura activa). Es el «ardiendo» de la regla: el que prende lo inflamable que toca.
func esta_ardiendo() -> bool:
	return quemando > 0.0 and not muerto

## ¿Es inflamable AHORA? Todo enemigo vivo lo es, salvo si está mojado (el agua lo protege: fuego sobre mojado = vapor) o congelado.
func puede_prender() -> bool:
	return not muerto and mojado <= 0.0 and congelado <= 0.0

## Lo prende el contacto con una llama. Devuelve si prendió. No acorta una quemadura más larga (quedarse en la llama la mantiene).
func prender_por_contacto(segundos: float = QUEMA_CONTACTO) -> bool:
	if not puede_prender():
		return false
	var estaba: bool = quemando > 0.0
	quemando = maxf(quemando, maxf(segundos, ELEMENTAL_QUEMA) if elemental else segundos)
	if not estaba:
		_reaccionar(Mundo3D.R_PRENDIDO)
		iniciar_destello("fuego", false, true)
		PlayLog.event("goblin_prende_por_contacto", {"nombre": nombre})
	return true

func _radio_cuerpo() -> float:
	if _col != null and _col.shape is CapsuleShape3D:
		return (_col.shape as CapsuleShape3D).radius
	return RADIO_CUERPO_ENEMIGO

func _pos_mundo() -> Vector3:
	return global_position if is_inside_tree() else position

## Cada INTERVALO_CONTACTO_FUEGO s: si arde, prende lo inflamable que toca; si no, mira si lo toca algo que arde. Todo por CONTACTO de cuerpos.
func _fuego_por_contacto(delta: float) -> void:
	if Engine.has_meta("can_lab") and Engine.get_meta("can_lab").level >= 1 and Engine.get_meta("can_lab").airborne(self): return
	_t_contacto_fuego -= delta
	if _t_contacto_fuego > 0.0 or muerto or not is_inside_tree():
		return
	_t_contacto_fuego = INTERVALO_CONTACTO_FUEGO
	var arde: bool = esta_ardiendo()
	if not arde and not puede_prender():
		return                                  # mojado o congelado y sin fuego encima: nada que hacer
	var p: Vector3 = _pos_mundo()
	var r: float = _radio_cuerpo()
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if not is_instance_valid(n) or not (n is Reactivo3D):
			continue
		var o: Reactivo3D = n
		if arde:
			if o.can_burn() and o.toca_punto(p, r):      # can_burn ya excluye lo mojado y lo que no es inflamable
				o.ignite(p)
		elif o.emite_fuego_por_contacto() and o.toca_punto(p, r):
			arde = prender_por_contacto()
			break
	if not CONTACTO_ENTRE_ENEMIGOS:
		return
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n == self or not is_instance_valid(n) or not (n is Combate3D):
			continue
		var otro: Combate3D = n
		if otro.muerto or absf(otro._pos_mundo().y - p.y) > maxf(altura, otro.altura):
			continue
		var d: Vector3 = otro._pos_mundo() - p
		d.y = 0.0
		if d.length() > r + otro._radio_cuerpo():
			continue
		if arde and not otro.esta_ardiendo():
			otro.prender_por_contacto()
		elif not arde and otro.esta_ardiendo():
			arde = prender_por_contacto()

func _dist(p: Vector3) -> float:
	return Vector2(p.x - position.x, p.z - position.z).length()

## Pasa de volar a levantarse y de levantarse a nada cuando acaba cada clip (el tiempo se para mientras está congelado, como su animación).
func _avanzar_empujado(delta: float) -> void:
	_t_firme = maxf(0.0, _t_firme - delta)          # 27/12 R2
	if _fase_empuje == FASE_NINGUNA or congelado > 0.0:
		return
	_t_fase_empuje -= delta
	if _t_fase_empuje > 0.0:
		return
	if _fase_empuje == FASE_VOLANDO:
		_fase_empuje = FASE_LEVANTANDOSE
		_t_fase_empuje = pj.duracion("levantarse") if pj != null and is_instance_valid(pj) else 0.0
		pj.animacion_actual = ""
	else:
		_fase_empuje = FASE_NINGUNA
		_t_fase_empuje = 0.0
		if Balance.DERRIBO_FIRME:
			_t_firme = Balance.FIRME_S                  # 27/12 R2: recién levantado, firme

## Empieza un destello (tarea H, 31/10). `el` = elemento que lo tiñe ("" = blanco puro, "piedra" = gris corto del gólem); `debil` = golpe de su elemento débil (más largo y fuerte);
## `continuo` = daño que no es golpe (quemadura, veneno, pulsos: tinte del elemento sin fase blanca). Un destello nuevo sustituye al que hubiera, salvo que uno continuo
## no pisa un golpe en curso. Con DESTELLO_GOLPE = 0 los golpes no destellan.
func iniciar_destello(el: String, debil: bool, continuo: bool = false) -> void:
	var dur: float = DESTELLO_DANO if continuo else (DESTELLO_DEBIL if debil else DESTELLO_GOLPE)
	if dur <= 0.0 or (DESTELLO_GOLPE <= 0.0 and not continuo):
		return
	if continuo and _destello > 0.0 and not _destello_continuo:
		return
	_destello = dur
	_destello_total = dur
	_destello_el = el
	_destello_debil = debil
	_destello_continuo = continuo

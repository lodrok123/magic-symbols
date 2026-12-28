@abstract
# Combate3D, capa 7 de 9: IA tactica y percepcion, patrulla, ataque cuerpo a cuerpo, golpe seco, arqueros, flechas y avisos de ataque.
extends "res://enemigos/combate/combate_empuje.gd"

func fase_atencion() -> String:
	if objetivo != null:
		return estado
	if _ruido_t <= 0.0:
		return "tranquilo"
	if _ruido_t <= CALMA_S:
		return "recuperando la calma"
	return "inspeccionando" if _observando else "sospecha"

func oir_impacto(origen: Vector3, radio: float, audicion: float = 1.0) -> bool:
	if muerto or quieto or fijo or elemental or objetivo != null or cebo_t > 0.0 or _ataque > 0.0:
		return false
	var alcance := radio * audicion
	if radio <= 0.0 or audicion <= 0.0 or not origen.is_finite():
		return false
	var intensidad := 1.0 - position.distance_to(origen) / alcance
	if intensidad <= 0.0 or (_ruido_t > 0.0 and intensidad < _ruido_intensidad):
		return false
	return _investigar_punto(origen, intensidad)

func recibir_aviso(punto: Vector3) -> bool:
	if muerto or quieto or fijo or elemental or objetivo != null or cebo_t > 0.0 or _ataque > 0.0:
		return false
	if not punto.is_finite() or (_ruido_t > CALMA_S and _ruido_intensidad > 1.0):
		return false
	# Prioridad superior a los impactos. El aviso no asigna objetivo ni llama a otros.
	return _investigar_punto(punto, 2.0)

func _investigar_punto(origen: Vector3, intensidad: float) -> bool:
	if _ruido_t <= 0.0 and is_instance_valid(mundo):
		flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0), "?", Color(0.5, 0.9, 1))
	_observando = false
	_ruido_pos = origen
	_ruido_intensidad = intensidad
	_ruido_t = 6.0
	return true

func _investigar_impacto(delta: float, vel: float) -> void:
	estado = "vuelve"
	moviendo = 0
	if _ruido_t <= CALMA_S:
		_ruido_intensidad = minf(_ruido_intensidad, _ruido_t / CALMA_S)
		return
	# La placa registra la casilla completa. El centro puede quedar detrás de un obstáculo.
	if Terreno3D.celda_de(position) == Terreno3D.celda_de(_ruido_pos) or _dist(_ruido_pos) <= Terreno3D.casilla * 0.22:
		if not _observando:
			_observando = true
			_mirada_inicial = mirada
			_ruido_t = minf(_ruido_t, INSPECCION_S + CALMA_S)
		var progreso := 1.0 - (_ruido_t - CALMA_S) / INSPECCION_S
		mirada = _mirada_inicial.rotated(Vector3.UP, sin(TAU * progreso) * 0.9)
		return
	_observando = false
	moviendo = 1
	_v_avance = v_base("walk") * vel * (1.0 if _ruido_intensidad > 1.0 else 0.85)
	_modo_marcha = ""
	var dir := _dir_hacia(_ruido_pos, delta)
	if not dir.is_zero_approx():
		mirada = dir
	var paso := dir * _v_avance * delta
	if _marcha != null:
		paso = _marcha.paso_suave(paso, delta)
	_mover_paso(paso, false, true)

## RF03: este enemigo oye un ruido en `pos` (con `alcance` u). Devuelve si lo ha oído. No toca `ultima_pos` ni `objetivo`.
func oir(pos: Vector3, alcance: float = ALCANCE_RUIDO) -> bool:
	if muerto:
		return false
	var d: Vector3 = pos - position
	d.y = 0.0
	if d.length() > alcance:
		return false
	ruidos_oidos += 1
	pista_oido = pos
	if objetivo != null:
		return true                                 # ya está con la jugadora: lo oye, pero no lo distrae
	if d.length() > 0.05:
		mirada = d.normalized()
	if fijo or quieto:
		return true                                 # de puesto: mira, no se mueve
	oido_s = T_OIDO
	estado = "oye"
	return true

## RF03: un ruido en el mundo. Lo oyen los enemigos vivos a `alcance` u o menos; devuelve cuántos. No reproduce ningún sonido.
static func ruido(arbol: SceneTree, pos: Vector3, alcance: float = ALCANCE_RUIDO) -> int:
	var n: int = 0
	if arbol == null:
		return n
	for e in arbol.get_nodes_in_group("combate3d"):
		if e is Combate3D and (e as Combate3D).oir(pos, alcance):
			n += 1
	return n

## 11/11 (bomba de humo): pierde de vista a la jugadora `segundos` s y, si la estaba persiguiendo, va a buscarla a donde la vio por última vez sin rendirse
## hasta un poco después (`investiga`). Devuelve si estaba alerta (lo usa la prueba).
func perder_de_vista(segundos: float) -> bool:
	if muerto or segundos <= 0.0:
		return false
	cegado = maxf(cegado, segundos)
	var alerta: bool = objetivo != null
	if alerta:
		investiga = maxf(investiga, segundos + INVESTIGA_EXTRA_S)
		estado = "busca"
	return alerta

## 11/11 (cebo de miel): deja lo que hacía y va a `pos` a comer durante `segundos` s. Al acabar, vuelve a su sitio (no recuerda a la jugadora).
func atraer(pos: Vector3, segundos: float) -> void:
	if muerto or segundos <= 0.0:
		return
	cebo_pos = pos
	cebo_t = maxf(cebo_t, segundos)
	objetivo = null
	_cancelar_ataque()
	estado = "cebo"
	PlayLog.event("cebo_atrae", {"enemigo": pj.id if pj != null else "", "segundos": segundos})

func _ia_cebo(delta: float, vel: float) -> void:
	cebo_t = maxf(0.0, cebo_t - delta)
	_carga = 0.0
	var d: Vector3 = cebo_pos - position
	d.y = 0.0
	if cebo_t <= 0.0:
		estado = "vuelve"
		moviendo = 0
		return
	if d.length() > CEBO_LLEGA * Terreno3D.casilla:
		mirada = d.normalized()
		moviendo = 1
		_v_avance = v_base("walk") * 1.3 * vel
		_modo_marcha = ""
		var paso: Vector3 = _dir_hacia(cebo_pos, delta) * _v_avance * delta
		if _marcha != null:
			paso = _marcha.paso_suave(paso, delta)
		_mover_paso(paso, false, true)
	else:
		moviendo = 0                               # comiendo

func _patrullar(delta: float, vel: float) -> void:
	tick_patrulla = Engine.get_physics_frames()
	_carga = 0.0
	moviendo = 1
	mirada = Vector3(_direccion, 0.0, 0.0)
	_v_avance = v_base("walk") * vel
	_modo_marcha = ""
	var dir_pat: Vector3 = _dir_patrulla(delta)
	var por_ruta: bool = not _ruta.is_empty()
	if por_ruta:
		mirada = dir_pat                          # rodeando algo: mira hacia donde anda, no hacia el punto de patrulla
	var paso: Vector3 = dir_pat * _v_avance * delta
	if _marcha != null:
		paso = _marcha.paso_suave(paso, delta)
	var movido: bool = _mover_paso(paso, false, por_ruta)
	if _marcha != null:
		# 4/11 · el animal gira con velocidad angular máxima: tras dar la vuelta aún sigue un rato hacia fuera, así que solo se invierte si va hacia fuera y no más de una vez cada 0,8 s
		var fuera: bool = absf(position.x - casa.x) >= DISTANCIA_PATRULLA - 0.6 and (position.x - casa.x) * _direccion > 0.0       # 0,6 u de margen: lo que se pasa mientras gira
		if (not movido or fuera) and _marcha.permitir_vuelta():
			_direccion *= -1.0
		return
	if not movido or absf(position.x - casa.x) >= DISTANCIA_PATRULLA:
		_direccion *= -1.0

## 13/11 (tarea 19) · hacia dónde andar en la patrulla. Los puntos de patrulla son `casa ± DISTANCIA_PATRULLA` en X. Si el camino recto hasta el punto de este lado está libre (la misma
## prueba que `_dir_hacia`), anda como siempre: (±1, 0, 0), sin tocar `_ruta`. Si hay algo en medio (un muro, un río, un escalón de 2 niveles, un muro de tierra) sigue la ruta de
## Caminos3D hasta ese punto, en vez de chocar y darse la vuelta. Sin ruta (o si da una vuelta de más de PATRULLA_RUTA_MAX_CASILLAS casillas) hace lo de antes: recto y, si no
## puede, dar la vuelta. El elemental no rutea (no cabe por los pasos de una casilla). Con ruta, `_ruta` queda con casillas y el que llama usa `por_ruta`.
func _dir_patrulla(delta: float) -> Vector3:
	var recto := Vector3(_direccion, 0.0, 0.0)
	if elemental or not PATRULLA_POR_RUTA:
		_ruta.clear()
		return recto
	var punto := Vector3(casa.x + _direccion * DISTANCIA_PATRULLA, position.y, position.z)
	var muros: Dictionary = _obstaculos_ruta(punto)
	var muro_en_medio: bool = not muros.is_empty() and _celdas_entre(position, punto, muros)
	if not muro_en_medio and Terreno3D.linea_libre(position, punto) and Caminos3D.recta_andable(position, punto):
		_ruta.clear()
		return recto
	var meta := Vector3(punto.x, position.y, casa.z)
	var hacia: Vector3 = meta - position
	hacia.y = 0.0
	if hacia.length() < 0.0001:
		_ruta.clear()
		return recto
	var d: Vector3 = _seguir_ruta(meta, hacia.normalized(), muros, delta)
	if _ruta.is_empty() or _ruta.size() > PATRULLA_RUTA_MAX_CASILLAS:
		_ruta.clear()
		return recto
	return d

func _atacar(delta: float) -> void:
	if _descanso > 0.0:
		_carga = 0.0
		return
	var empieza: bool = _carga <= 0.0
	if empieza and _coordinable() and not CoordinadorEncuentro.puede(self):
		_recolocar(delta)                           # G2 (22/11): ya hay bastantes atacando: no se queda quieto, busca otro ángulo o protege al chamán
		return
	if empieza and _usa_golpe_seco():
		_descanso = DESCANSO_GOLPE
		_iniciar_golpe_seco()                       # C25 (22/11): pose de carga sostenida y golpe seco (toda la espera va dentro del «ataque»)
		return
	_carga += delta
	if empieza and not elemental:
		var cortes_c: Array = pj.momentos_corte("attack") if pj != null else []
		if not cortes_c.is_empty():
			_avisar_carga(PREPARAR_GOLPE, VEL_ANIM_GUERRERO, float(cortes_c[0]), _conectar_corte)
		else:
			_avisar_carga(PREPARAR_GOLPE, VEL_ANIM_GUERRERO, _momento_arma(), _conectar)
	if _carga >= PREPARAR_GOLPE:
		_carga = 0.0
		if elemental:
			_descanso = ELEM_DESCANSO * (ELEM_FURIA_DESCANSO if enfurecido() else 1.0)
			_iniciar_ataque(ELEM_VEL_ANIM_GOLPE, ELEM_MOMENTO_GOLPE, _golpe_elemental)
			_vel_tras_golpe = ELEM_VEL_ANIM_TRAS
			return
		_descanso = DESCANSO_GOLPE
		# Modelo con cortes propios en su ataque (Pj3D.momentos_corte; goblin asesino: la puñalada doble, un golpe frontal; o los dos cortes cruzados): un golpe por corte, cada uno con el daño del golpe del guerrero.
		# La invulnerabilidad del jugador tras un golpe (Jugador3D.INVULNERABLE; 0,6 s desde el 22/11, G7 de gamefeel) hace que el segundo corte solo cuente si el primero falló: ~el mismo daño por ataque.
		var cortes: Array = pj.momentos_corte("attack") if pj != null else []
		if not cortes.is_empty():
			_iniciar_ataque(VEL_ANIM_GUERRERO, float(cortes[0]), _conectar_corte)
			var total: float = _ataque
			for k in range(1, cortes.size()):
				get_tree().create_timer(total * float(cortes[k]), false).timeout.connect(_efecto_ataque.bind(_ataque_id, _conectar_corte))
			return
		_iniciar_ataque(VEL_ANIM_GUERRERO, _momento_arma(), _conectar)

## Fracción del clip en que cae el golpe cuerpo a cuerpo: con un arma de CORTE_ARMA, cuando cruza el frente. Aviso y daño usan la misma marca.
func _momento_arma() -> float:
	return float(_corte_arma().get("momento", MOMENTO_GOLPE_GUERRERO))

var _centro_corte: Vector3 = Vector3.INF     ## centro del corte que se avisó: el daño usa ESE
var _corte_total: float = 0.0                ## `_ataque` al empezar el clip (0 = no hay paso de corte)
var _corte_contacto: float = 0.0             ## s desde ahí hasta el contacto
var _corte_andado: float = 0.0               ## u del paso ya dadas

func _centro_corte_arma() -> Vector3:
	var corte: Dictionary = _corte_arma()
	if corte.is_empty():
		return position
	var f := Vector3(mirada.x, 0.0, mirada.z).normalized()
	return position + f * (float(corte["paso"]) + float(corte["delante"])) + f.cross(Vector3.UP) * float(corte["lado"])

## El paso al dar el golpe: `paso` u hacia la mirada en los últimos `paso_s` s antes del contacto (CORTE_ARMA). Se para a 0,6 u de la jugadora.
func _paso_corte() -> void:
	if _corte_total <= 0.0 or congelado > 0.0 or stun_timer > 0.0 or _hitstop > 0.0 or muerto:
		return
	var corte: Dictionary = _corte_arma()
	if corte.is_empty():
		return
	var parte: float = clampf((_corte_total - _ataque - _corte_contacto) / float(corte["paso_s"]) + 1.0, 0.0, 1.0)
	var paso: float = float(corte["paso"]) * parte - _corte_andado
	if paso <= 0.0:
		return
	var f := Vector3(mirada.x, 0.0, mirada.z).normalized()
	if jugador != null and is_instance_valid(jugador):
		var ahora: float = _dist(jugador.position)
		var luego: float = Vector2(jugador.position.x - position.x - f.x * paso, jugador.position.z - position.z - f.z * paso).length()
		if luego < 0.6 and luego < ahora:
			paso = maxf(ahora - 0.6, 0.0)
			_corte_total = 0.0                        # hasta aquí
	_corte_andado += paso
	_mover_paso(f * paso)

func _en_pantalla() -> bool:
	if not ARQUERO_SOLO_EN_PANTALLA or not is_inside_tree():
		return true
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return true
	var p: Vector3 = global_position + Vector3(0.0, altura * 0.5, 0.0)
	if cam.is_position_behind(p):
		return false
	var tam: Vector2 = get_viewport().get_visible_rect().size
	var s: Vector2 = cam.unproject_position(p)
	var m: Vector2 = tam * ARQUERO_MARGEN_PANTALLA
	return s.x >= m.x and s.y >= m.y and s.x <= tam.x - m.x and s.y <= tam.y - m.y

func _ia_arquero(delta: float, vel: float) -> void:
	var d: Vector3 = jugador.position - position
	d.y = 0.0
	var dist: float = d.length()
	if dist > 0.05:
		mirada = d.normalized()
	# 11/12: histéresis en los dos bordes. Quieto en la franja de disparo solo se acerca si dist > ALCANCE · 1,08 (y sigue acercándose hasta ≤ ALCANCE); solo retrocede por debajo de MIN
	# (y sigue hasta ≥ MIN · 1,08). Sin esto, con la jugadora justo en el borde alternaba andar/parar/disparar cada pocos fotogramas.
	if dist > ARQUERO_ALCANCE * ARQUERO_HISTERESIS:
		_arq_acercando = true
		_arq_retrocede = false
	elif dist <= ARQUERO_ALCANCE:
		_arq_acercando = false
	if dist < ARQUERO_MIN:
		_arq_retrocede = true
		_arq_acercando = false
	elif dist >= ARQUERO_MIN * ARQUERO_HISTERESIS:
		_arq_retrocede = false
	var acercarse_a_verse: bool = not _arq_acercando and not _arq_retrocede and not _en_pantalla()     # 18/12: fuera de pantalla no dispara; se acerca hasta verse
	if _arq_acercando or acercarse_a_verse:
		_carga = 0.0
		moviendo = 2 if vel > 0.8 else 1
		_v_avance = v_base("run") * vel
		_mover_paso(_dir_hacia(jugador.position, delta) * _v_avance * delta, false, true)
	elif _arq_retrocede:
		var carga_previa: float = _carga
		_carga = 0.0
		if _tactica != null and _tactica.retroceder(delta, vel, dist):
			return                              # 27/12/2026: brinco de escape o huida con destino (ArqueroTactica); apagadas, sigue lo de siempre
		moviendo = 1
		_v_avance = (v_base("run") if es_goblin else VEL_PATRULLA * 1.6) * vel
		if not _mover_paso(-mirada * _v_avance * delta):
			moviendo = 0
			if dist <= RANGO_ATAQUE:
				# 27/12/2026: con el `_carga = 0` de arriba la carga del golpe nunca llegaba a PREPARAR_GOLPE (acorralado, no pegaba jamás). Con HUIDA o ESCAPE se conserva; apagadas, como estaba.
				if _tactica != null and _tactica.acorralado_pega():
					_carga = carga_previa
				_atacar(delta)      # acorralado: pega con el arco
	else:
		moviendo = 0
		if _descanso > 0.0:
			_carga = 0.0
			return
		if _carga <= 0.0 and _coordinable() and not CoordinadorEncuentro.puede(self):
			_recolocar(delta, true)                 # G2 (22/11): sin ficha, se mueve de lado buscando otra línea
			return
		if _carga <= 0.0:
			if TENSADO_PROPIO:
				Sfx3D.play(self, "arco_carga")     # 13/11 (elección de Pablo). A1 (22/11): suena al EMPEZAR a tensar, con el aviso, no 0,9 s después
			_avisar_carga(PREPARAR_FLECHA, VEL_ANIM_ARQUERO, pj.momento_golpe("attack"), _soltar_flecha)
		_carga += delta
		if _carga >= PREPARAR_FLECHA:
			_carga = 0.0
			_descanso = DESCANSO_FLECHA
			_iniciar_ataque(VEL_ANIM_ARQUERO, pj.momento_golpe("attack"), _soltar_flecha)

## Arquero de puesto (`fijo`): se queda donde está, mira al jugador mientras lo ve (hasta ARQUERO_FIJO_ALCANCE, con línea libre) y dispara con el mismo ritmo que el
## arquero normal. Si lo pierde de vista deja de cargar y espera.
func _ia_asomarse(delta: float) -> void:
	if jugador == null or jugador.muerto:
		moviendo = 0
		return
	var en_alcance: bool = _dist(jugador.position) <= ARQUERO_FIJO_ALCANCE
	if not en_alcance:
		_volver_a_cubierto = true
	var meta: Vector3 = puesto_cubierto
	if en_alcance and _volver_a_cubierto and _dist(meta) < 0.15:
		_espera_cubierto -= delta
		if _espera_cubierto <= 0.0:
			_volver_a_cubierto = false
	if not _volver_a_cubierto:
		for punto in puestos_disparo:
			if Terreno3D.linea_libre(punto, jugador.position) and not (lanz != null and lanz.muro_entre(punto, jugador.position)) and not CoberturaVapor.oculta(punto, jugador.position):
				meta = punto
				break
		if meta == puesto_cubierto:
			_carga = 0.0
			_volver_a_cubierto = true
			_espera_cubierto = 0.8
	if _dist(meta) < 0.15:
		moviendo = 0
		if not _volver_a_cubierto:
			_ia_arquero_fijo(delta)
		return
	_carga = 0.0
	_v_avance = v_base("run") * vel_mult()
	mirada = _dir_hacia(meta, delta)
	moviendo = 2 if _mover_paso(mirada * minf(_dist(meta), _v_avance * delta), false, true) else 0

func _ia_arquero_fijo(delta: float) -> void:
	moviendo = 0
	var d: Vector3 = jugador.position - position if jugador != null and is_instance_valid(jugador) else Vector3.ZERO
	d.y = 0.0
	# 7/11: pasa a usar `_ve` (antes solo miraba distancia y línea libre y se saltaba el cegado B2, el vapor B3 y la oscuridad F4: no había forma de romperle la vista).
	var ve: bool = _ve(ARQUERO_FIJO_ALCANCE)
	if jugador != null and is_instance_valid(jugador):
		var v: Vector3 = (jugador.position - _pos_jug_prev) / maxf(delta, 0.0001)
		_vel_jug = _vel_jug.lerp(v, SUAVIZADO_VEL_JUGADOR) if objetivo != null else Vector3.ZERO
		_pos_jug_prev = jugador.position
	if not ve:
		objetivo = null
		_carga = 0.0
		return
	if not _en_pantalla():
		_carga = 0.0                                # 18/12: el de puesto tampoco dispara fuera de pantalla; espera a que la cámara lo enseñe
		return
	if objetivo == null:
		flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0), "!", Color(1, 0.85, 0.2))
		Sfx3D.play(self, snd_alerta)
		PlayLog.event("goblin_ve_al_jugador", {"distancia": snappedf(d.length(), 0.1), "fijo": true})
	objetivo = jugador
	if d.length() > 0.05:
		mirada = d.normalized()
	if _descanso > 0.0:
		_carga = 0.0
		return
	if _carga <= 0.0:
		if TENSADO_PROPIO:
			Sfx3D.play(self, "arco_carga")     # 13/11 (elección de Pablo). A1 (22/11): al empezar a tensar
		_avisar_carga(PREPARAR_FLECHA, VEL_ANIM_ARQUERO * ARQUERO_FIJO_RAFAGA, pj.momento_golpe("attack"), _soltar_flecha)
	_carga += delta
	if _carga >= PREPARAR_FLECHA:
		_carga = 0.0
		_descanso = DESCANSO_FLECHA
		_iniciar_ataque(VEL_ANIM_ARQUERO * ARQUERO_FIJO_RAFAGA, pj.momento_golpe("attack"), _soltar_flecha)

## Hacia dónde apuntar para acertar a quien se mueve: donde estará cuando llegue la flecha, a la velocidad que se le ha visto (una pasada de refinamiento: la distancia cambia al adelantarse).
func _con_adelanto(origen: Vector3, destino: Vector3) -> Vector3:
	var avance := Vector3(_vel_jug.x, 0.0, _vel_jug.z)
	var t: float = maxf(origen.distance_to(destino) / VEL_FLECHA, 0.1)
	t = maxf(origen.distance_to(destino + avance * t) / VEL_FLECHA, 0.1)
	return destino + avance * t

## Lanza la animación de ataque entera y programa el golpe/la flecha en su momento. Hasta que acaba no se mueve.
func _iniciar_ataque(vel_anim: float, momento: float, efecto: Callable) -> void:
	var dur: float = pj.duracion("attack")
	var hay_clip: bool = dur > 0.0
	if dur <= 0.0:
		dur = T_ANIM_ATAQUE
		vel_anim = 1.0
		momento = 0.3
	# C3: entre el aviso y el golpe pasan al menos AvisoAtaque3D.T_MIN s. Si el clip golpea antes (un modelo sin clip de ataque: 0,24 s), se reproduce más despacio.
	# La flecha no lo necesita: a lo que tarda en soltarla se suma el vuelo.
	# 28/10: el clip se reproduce a vel_anim × ritmo (Pj3D.ritmo): lo que tarda de verdad es dur / (vel_anim · ritmo). `_ataque_vel` guarda solo vel_anim: el ritmo lo pone Pj3D.
	var r: float = ritmo()
	_vel_tras_golpe = 0.0                 # A3: quien la quiera la pone después de llamar
	if AVISAR_ATAQUES and efecto != _soltar_flecha and dur / (vel_anim * r) * momento < AvisoAtaque3D.T_MIN:
		vel_anim = dur * momento / (AvisoAtaque3D.T_MIN * r)
	# 5/12: el arquero EMPIEZA el clip por `ini` (ARQUERO_CLIP_INICIO): dura dur · (1 − ini) / (vel · ritmo) y la flecha sale dur · (momento − ini) / (vel · ritmo) después de empezar.
	var ini: float = _inicio_clip(efecto, dur if hay_clip else 0.0, momento)
	var total: float = dur * (1.0 - ini) / (vel_anim * r)
	var t_efecto: float = dur * (momento - ini) / (vel_anim * r)
	_ataque = total
	_t_anim = total
	_ataque_vel = vel_anim
	_ataque_desde = ini
	if _marcha != null:
		_marcha.al_atacar()
	anim_orden = "attack"
	_ataque_id += 1
	_golpe_pendiente = true
	get_tree().create_timer(t_efecto, false).timeout.connect(_efecto_ataque.bind(_ataque_id, efecto))
	_avisar_ataque(efecto, t_efecto)
	PlayLog.event("goblin_ataca", {"duracion": snappedf(total, 0.01), "efecto_en": snappedf(t_efecto, 0.01)})

func _inicio_clip(efecto: Callable, dur: float, momento: float) -> float:
	if efecto != _soltar_flecha or dur <= 0.0:
		return 0.0
	return clampf(ARQUERO_CLIP_INICIO, 0.0, maxf(momento - 0.05, 0.0))

## C25: ¿este ataque va con anticipación quieta y golpe seco? Hoy, solo el guerrero goblin (un corte, clip `attack` con LeftSlash); el asesino, el loberno y el canouro, después de que Pablo lo vea.
func _usa_golpe_seco() -> bool:
	return GOLPE_SECO and _es_guerrero_goblin()

## 27/12/2026: quién es «guerrero goblin», aparte del interruptor del golpe seco: lo usan el golpe seco y la embestida (GoblinEmbestida).
func _es_guerrero_goblin() -> bool:
	if elemental or arquero or _cv2 != null or _marcha != null or pj == null or not is_instance_valid(pj) or get_script() != Combate3D:
		return false
	if pj.duracion("attack") <= 0.0 or pj.momentos_corte("attack").size() >= 2:
		return false
	return pj.id.begins_with("goblin_warrior")

func _iniciar_golpe_seco() -> void:
	var dur: float = pj.duracion("attack")
	var r: float = maxf(ritmo(), 0.01)
	var t_llega: float = minf(GOLPE_SECO_LLEGA, PREPARAR_GOLPE * 0.5)
	var v_llega: float = dur * MOMENTO_CARGA_GUERRERO / (t_llega * r)
	var v_golpe: float = dur * (_momento_arma() - MOMENTO_CARGA_GUERRERO) / (GOLPE_SECO_EJECUTA * r)
	var t_contacto: float = PREPARAR_GOLPE + GOLPE_SECO_EJECUTA
	var t_recupera: float = dur * (1.0 - _momento_arma()) / r
	_vel_tras_golpe = 0.0
	_ataque = t_contacto + t_recupera
	_t_anim = _ataque
	_ataque_vel = v_llega
	_ataque_desde = 0.0
	if _marcha != null:
		_marcha.al_atacar()
	anim_orden = "attack"
	_ataque_id += 1
	var id: int = _ataque_id
	_golpe_pendiente = true
	golpes_secos += 1
	var arbol: SceneTree = get_tree()
	arbol.create_timer(t_llega, false).timeout.connect(_tramo_golpe_seco.bind(id, 0.0))                # 2) congelado en la carga
	arbol.create_timer(PREPARAR_GOLPE, false).timeout.connect(_tramo_golpe_seco.bind(id, v_golpe))    # 3) el golpe seco
	arbol.create_timer(t_contacto, false).timeout.connect(_contacto_golpe_seco.bind(id))
	_avisar_ataque(_conectar, t_contacto)
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.ventana = AvisoAtaque3D.VENTANA_CUERPO   # A5 (Pablo, 22/11): esquiva perfecta en los últimos 0,25 s (el blanco empieza ahí)
	_sostener_anticipacion(t_contacto)
	PlayLog.event("goblin_ataca", {"duracion": snappedf(_ataque, 0.01), "efecto_en": snappedf(t_contacto, 0.01), "golpe_seco": true})

func _tramo_golpe_seco(id: int, vel: float) -> void:
	if id != _ataque_id or muerto:
		return
	_ataque_vel = vel
	if _hitstop <= 0.0 and congelado <= 0.0 and pj != null and is_instance_valid(pj):
		pj.set_velocidad_animacion(vel)

func _contacto_golpe_seco(id: int) -> void:
	if id != _ataque_id or muerto:
		return
	_tramo_golpe_seco(id, 1.0)                 # la recuperación, a su paso (se ve: es la ventana para pegarle)
	_squash_sostenido = false
	_cancelar_squash()
	_efecto_ataque(id, _conectar)

## C25: el encogimiento de la anticipación SOSTENIDO (no un pulso): baja en 0,12 s, se queda así hasta el golpe y vuelve de golpe.
func _sostener_anticipacion(t: float) -> void:
	if not Sensacion3D.ACTIVA or elemental or pj == null or not is_instance_valid(pj):
		return
	_cancelar_squash()
	_squash_sostenido = true
	_tw_squash = create_tween()
	_tw_squash.tween_method(_poner_squash, Vector3.ONE, ANTICIPA_ESCALA, 0.12).set_ease(Tween.EASE_OUT)
	_tw_squash.tween_interval(maxf(t - 0.12, 0.0))
	_tw_squash.tween_method(_poner_squash, ANTICIPA_ESCALA, Vector3.ONE, 0.06)      # por si nadie lo suelta antes

## C3: saca el aviso del ataque que empieza, con la MISMA zona que comprueba su golpe y el mismo tiempo (`t_golpe` s hasta el golpe):
##   · guerrero (`_conectar`): con espada o garrote, un círculo adelantado (`_centro_corte_arma`, CORTE_ARMA); sin ellos, uno alrededor de él. Los cortes del asesino son frontales.
##   · elemental (`_golpe_elemental`): el rectángulo del puñetazo, delante de él (ELEM_ALCANCE_GOLPE × ELEM_ANCHO_GOLPE a cada lado, desde 0,3 por detrás);
##   · arquero (`_soltar_flecha`): un círculo de RADIO_IMPACTO_FLECHA que sigue a la jugadora mientras tensa y se queda donde suelta (`_soltar_flecha` lo fija con el vuelo).
## El asesino da dos cortes: el aviso marca el primero (el segundo solo cuenta si el primero falla).
func _avisar_ataque(efecto: Callable, t_golpe: float) -> void:
	var ficha: Dictionary = _corte_arma() if efecto == _conectar else SIN_CORTE
	var corte: bool = not ficha.is_empty()
	if corte:
		_centro_corte = _centro_corte_arma()       # también sin aviso: es la zona del daño
		if _ataque > 0.0:                            # arranca el clip (en la carga previa aún no hay ataque)
			_corte_total = _ataque
			_corte_contacto = t_golpe
			_corte_andado = 0.0
	# A1 (22/11): si el aviso ya salió en la carga previa, no se rehace: se le ajusta el tiempo al instante real del golpe (el ritmo pudo cambiar) y el cuerpo vuelve a encogerse.
	if _aviso_carga:
		_aviso_carga = false
		if _aviso != null and is_instance_valid(_aviso) and not _aviso.cancelado:
			var t_real: float = t_golpe
			if efecto == _soltar_flecha and jugador != null and is_instance_valid(jugador):
				t_real += maxf(position.distance_to(jugador.position) / VEL_FLECHA, 0.1)
			_aviso.ajustar(t_real)
			if corte:
				_aviso.fijar(_centro_corte)          # se giró durante la carga: la zona, adonde mira ahora
			_anticipar()
			return
	_quitar_aviso()
	if not AVISAR_ATAQUES or mundo == null or not is_inside_tree():
		return
	if efecto == _soltar_flecha:
		if jugador == null or not is_instance_valid(jugador):
			return
		var t_vuelo: float = maxf(position.distance_to(jugador.position) / VEL_FLECHA, 0.1)
		_aviso = AvisoAtaque3D.circulo(mundo, jugador.position, RADIO_IMPACTO_FLECHA, t_golpe + t_vuelo, self)
		if _tactica != null and _tactica.apunta_por_delante():
			_aviso.seguir_punto(_tactica.punto_suelo)      # 27/12/2026 (ADELANTO): el círculo va adonde va a ir la flecha
		else:
			_aviso.seguir(jugador)
		_poner_linea_de_mira(t_golpe, AvisoAtaque3D.COLOR)
	elif efecto == _golpe_elemental:
		var k: float = _k_puno()
		_aviso = AvisoAtaque3D.rectangulo(mundo, position, mirada, ELEM_ALCANCE_GOLPE * k, ELEM_ANCHO_GOLPE * k, t_golpe, self, 0.3)
		_aviso.marcar_imparable()                       # 5/12: el puñetazo al suelo atraviesa la guardia (morado)
	elif efecto == _conectar_corte:
		_aviso = AvisoAtaque3D.rectangulo(mundo, position, mirada, RANGO_ATAQUE + 0.5, ANCHO_CORTE_ASESINO, t_golpe, self, 0.0)
	elif corte:
		_aviso = AvisoAtaque3D.circulo(mundo, _centro_corte, float(ficha["radio"]), t_golpe, self)
		if _ataque <= 0.0:
			_aviso.seguir_punto(_centro_corte_arma)      # en la carga aún se gira: la zona, con él; se fija al arrancar el clip
	else:
		_aviso = AvisoAtaque3D.circulo(mundo, position, RANGO_ATAQUE + 0.5, t_golpe, self)
	avisos_dados += 1
	_anticipar()

## Gamefeel (28/10): al empezar el aviso el cuerpo se ENCOGE un instante (coge impulso) y vuelve: el aviso se lee también en el enemigo, no solo en el suelo.
func _anticipar() -> void:
	if not Sensacion3D.ACTIVA or elemental or pj == null or not is_instance_valid(pj):
		return
	_cancelar_squash()
	_tw_squash = create_tween()
	_tw_squash.tween_method(_poner_squash, Vector3.ONE, ANTICIPA_ESCALA, 0.12).set_ease(Tween.EASE_OUT)
	_tw_squash.tween_method(_poner_squash, ANTICIPA_ESCALA, Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _quitar_aviso() -> void:
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.cancelar()
	_aviso = null
	_aviso_carga = false
	_quitar_linea()

## A1 (22/11): saca el aviso al EMPEZAR la carga previa, con la duración de toda la espera (`t_espera`) más lo que tardará el clip en golpear (o soltar la flecha).
## La zona es la misma que la del golpe (`_avisar_ataque`); cuando arranca el clip se le ajusta el tiempo. Si la carga se corta, `_physics_process` lo cancela.
func _avisar_carga(t_espera: float, vel_anim: float, momento: float, efecto: Callable) -> void:
	if not AVISAR_CARGA or not AVISAR_ATAQUES:
		return
	_avisar_ataque(efecto, t_espera + _t_hasta_golpe(vel_anim, momento, efecto))
	_aviso_carga = _aviso != null

## Lo que tardará `_iniciar_ataque(vel_anim, momento, efecto)` en llegar al golpe, con sus mismas cuentas (clip, ritmo y el mínimo de AvisoAtaque3D.T_MIN).
func _t_hasta_golpe(vel_anim: float, momento: float, efecto: Callable) -> float:
	var dur: float = pj.duracion("attack") if pj != null else 0.0
	var ini: float = _inicio_clip(efecto, dur, momento)          # 5/12: el arquero empieza el clip más adelante (ARQUERO_CLIP_INICIO)
	if dur <= 0.0:
		dur = T_ANIM_ATAQUE
		vel_anim = 1.0
		momento = 0.3
	var r: float = maxf(ritmo(), 0.01)
	if AVISAR_ATAQUES and efecto != _soltar_flecha and dur / (vel_anim * r) * momento < AvisoAtaque3D.T_MIN:
		vel_anim = dur * momento / (AvisoAtaque3D.T_MIN * r)
	return dur * (momento - ini) / (vel_anim * r)

## 21/11 (Pablo: «quiero que las flechas sean visibles»): la LÍNEA DE MIRA de la flecha que se tensa (`AvisoAtaque3D.linea`): del arco hasta donde se parará, tenue y siguiendo el apuntado (con adelanto en el
## arquero de puesto) hasta los últimos AvisoAtaque3D.T_FIJADO s, y entonces FIJADA: la flecha sale hacia ese punto (`_al_fijar_apunte`), así que quien se aparta a tiempo se libra. `t_suelta` s hasta soltar.
func _poner_linea_de_mira(t_suelta: float, color: Color, halo: float = AvisoAtaque3D.LINEA_HALO_DEFECTO) -> void:
	_quitar_linea()
	_apunte_es_fijo = false
	_apunte_fijado = _apunte_vivo()
	_linea = AvisoAtaque3D.linea(mundo, _origen_flecha(), _apunte_fijado, t_suelta, self, lanz, color, halo)
	if _linea != null:
		_linea.apuntar(_origen_flecha, _apunte_vivo)
		_linea.fijado.connect(_al_fijar_apunte)

func _quitar_linea() -> void:
	if _linea != null and is_instance_valid(_linea):
		_linea.apagar()
	_linea = null

# El frente del clip es +Z. También los puestos deben girar en parado.
func _encarar_tiro(punto: Vector3) -> void:
	var rumbo := punto - _origen_flecha()
	rumbo.y = 0.0
	if rumbo.length_squared() < 0.000001:
		return
	mirada = rumbo.normalized()
	if is_instance_valid(pj):
		pj.mirar(mirada, 1.0)

func _origen_flecha() -> Vector3:
	return position + Vector3(0.0, altura * 0.65, 0.0)

## Adonde apuntaría la flecha ahora mismo: donde ESTÁ la jugadora (con adelanto el arquero de puesto). Si ya no hay jugadora, lo último que se apuntó.
func _apunte_vivo() -> Vector3:
	if jugador == null or not is_instance_valid(jugador):
		return _apunte_fijado
	var destino: Vector3 = jugador.position + Vector3(0.0, 0.8, 0.0)
	if fijo:
		return _con_adelanto(_origen_flecha(), destino)
	return _tactica.apunte(destino) if _tactica != null else destino      # 27/12/2026 (ADELANTO): apagado, `destino` tal cual

## La línea se fijó: desde ahora la flecha va a ese punto y el círculo del destino se queda allí (cae donde la suelte, cuando llegue).
func _al_fijar_apunte(punto: Vector3) -> void:
	if arquero:
		_encarar_tiro(punto)
	_apunte_es_fijo = true
	_apunte_fijado = punto
	if _aviso != null and is_instance_valid(_aviso) and jugador != null and is_instance_valid(jugador):
		var t_vuelo: float = maxf(_origen_flecha().distance_to(punto) / VEL_FLECHA, 0.1)
		var resta: float = _linea.queda() if _linea != null and is_instance_valid(_linea) else 0.0
		_aviso.fijar(Vector3(punto.x, jugador.position.y, punto.z), resta + t_vuelo)

## Golpe, parálisis, hielo o muerte: la animación se corta y el golpe/flecha pendiente ya no sale.
func _cancelar_ataque() -> void:
	_corte_total = 0.0
	if _jefe_elem != null and _jefe_elem.en_aliento():
		_jefe_elem.cancelar_aliento()
	if _jefe_elem != null and _jefe_elem._id_barrido >= 0:
		_jefe_elem.cancelar_barrido()
	if _salto != null:
		_salto.cancelar()                          # 5/12: le cortan el salto del loberno (idempotente)
	if _embestida != null:
		_embestida.cancelar()                      # 27/12/2026: y la embestida del goblin guerrero (idempotente)
	if _tactica != null:
		_tactica.cancelar()                        # 27/12/2026: y el brinco del arquero: cae donde esté (idempotente)
	if _golpe_pendiente:
		_quitar_aviso()
	if _squash_sostenido:
		_squash_sostenido = false                  # C25: le cortaron la pose de carga: se desencoge
		_cancelar_squash()
	# 23/11 (regresión de A5): el golpe seco deja el clip a velocidad 0 (pose de carga congelada) o muy rápida (el tramo del golpe). Si lo cortan ahí (empujón, golpe…),
	# el clip siguiente (empujado, hit) salía congelado o acelerado. Se devuelve el clip a su paso, salvo que lo pare a propósito el hielo o un hitstop.
	if _ataque > 0.0 and _ataque_vel != 1.0 and congelado <= 0.0 and _hitstop <= 0.0 and pj != null and is_instance_valid(pj):
		pj.set_velocidad_animacion(1.0)
	_ataque_vel = 1.0
	_vel_tras_golpe = 0.0
	if _ataque > 0.0:
		_ataque = 0.0
		_t_anim = 0.0
		_ataque_id += 1
		_golpe_pendiente = false

## La flecha sale hacia donde ESTÁ el jugador (o, si la línea de mira ya se fijó, hacia donde la línea apuntaba: lo que se ve es lo que pega) y tarda en llegar: si se ha movido, falla.
func _soltar_flecha() -> void:
	var apunte_fijo: bool = _apunte_es_fijo
	var apunte: Vector3 = _apunte_fijado
	_apunte_es_fijo = false
	# El aviso ignora la profundidad y taparía el tiro frontal durante su fundido.
	if is_instance_valid(_linea):
		_linea.visible = false
	_quitar_linea()
	if not puestos_disparo.is_empty():
		_volver_a_cubierto = true
		_espera_cubierto = 1.4
	if muerto or jugador == null or not is_instance_valid(jugador) or jugador.muerto or stun_timer > 0.0 \
			or interrupcion > 0.0 or congelado > 0.0:
		return
	if fijo and not _ve(ARQUERO_FIJO_ALCANCE):
		_quitar_aviso()
		return
	if CoberturaVapor.oculta(position, jugador.position):
		_quitar_aviso()                                             # R1: se le puso una nube de vapor delante mientras tensaba: la flecha no sale (la que ya voló, sí llega)
		return
	var origen: Vector3 = _origen_flecha()
	var destino: Vector3 = apunte if apunte_fijo else _apunte_vivo()
	_encarar_tiro(destino)
	var bloqueada: bool = not Terreno3D.linea_libre(position, jugador.position)
	var t_vuelo: float = maxf(origen.distance_to(destino) / VEL_FLECHA, 0.1)
	if _aviso != null and is_instance_valid(_aviso):
		if bloqueada:
			_aviso.cancelar()                                   # no va a llegar: que no avise de un golpe que no existe
		else:
			_aviso.fijar(Vector3(destino.x, jugador.position.y, destino.z), t_vuelo)     # C3: cae donde la suelta, cuando llega
	var flecha: Node3D = _crear_flecha()
	mundo.add_child(flecha)
	flecha.position = origen
	flecha.look_at(destino, Vector3.UP)
	if pj != null:
		_ajustar_salida_visual(flecha, pj.soltar_flecha_visual(flecha.global_position))
	flecha.set_meta("tirador", self)          # 5/12 (guardia): quien la tira; una guardia perfecta se la DEVUELVE
	Sfx3D.play(self, "arco")     # 13/11 (inventario SFX): antes no sonaba
	var t: float = t_vuelo
	var tw: Tween = flecha.create_tween()
	if not bloqueada:
		# Por tramos: así nota la burbuja del jugador (si hay lanzador) y cualquier llama que cruce (A2). Sin lanzador antes volaba de golpe.
		tw.tween_method(_vuelo_flecha.bind(flecha, origen, destino), 0.0, 1.0, t)
	else:
		tw.tween_property(flecha, "position", destino, t)
	tw.tween_callback(_flecha_llega.bind(flecha, destino, bloqueada))
	PlayLog.event("flecha_goblin", {"bloqueada": bloqueada})
	if _tactica != null:
		_tactica.tras_flecha()                     # 27/12/2026 (RECOLOCA): dispara y cambia de sitio

## Un paso del vuelo de la flecha. Si entra en la burbuja del jugador (16/10, barrera-burbuja) la revienta ahí mismo, en el punto donde la
## toca, y la flecha desaparece sin hacer daño. Va por tramos y no con un solo `tween_property` porque la burbuja SE MUEVE con el jugador.
func _vuelo_flecha(k: float, flecha: Node3D, origen: Vector3, destino: Vector3) -> void:
	if not is_instance_valid(flecha) or flecha.has_meta("parada"):
		return
	var p: Vector3 = origen.lerp(destino, k)
	var anterior: Vector3 = flecha.position
	flecha.position = p
	# B2 de PLAN_COMBATE (22/11, C19): la burbuja y las barreras ya no paran igual todas las flechas: decide la tabla de contacto (`Contacto`). La flecha se quema en el fuego,
	# cae mojada en el agua, se clava en la tierra, rebota en la burbuja (C10)… o la cruza (la flecha ardiendo pasa por el fuego). El muro de viento con cara sigue desviándola.
	if lanz != null and not lanz.burbuja_contiene(p) and not lanz.guardia_contiene(p) and _desviar_flecha(flecha, anterior, destino - origen, p):
		return
	var acc: String = Contacto.flecha_en(lanz, flecha, p, anterior, DANO_FLECHA, mundo) if lanz != null else ""
	if flecha.has_meta("parada"):
		PlayLog.event("flecha_contacto", {"accion": acc})
		return
	else:
		# A2: la flecha es inflamable. Cruzar una llama (fogata, brasero, algo ardiendo) la deja ardiendo; ardiendo, prende lo inflamable que toca.
		if not flecha.has_meta("ardiendo") and _flecha_toca_fuego(p):
			_encender_flecha(flecha)
		if flecha.has_meta("ardiendo"):
			_prender_en(p, RADIO_FLECHA_FUEGO)

func _desviar_flecha(flecha: Node3D, anterior: Vector3, trayectoria: Vector3, contacto: Vector3) -> bool:
	var normal: Vector3 = lanz.normal_rebote_flecha(contacto)
	if normal == Vector3.ZERO:
		return false
	var salida: Vector3 = trayectoria.normalized().bounce(normal)
	flecha.set_meta("parada", true)
	flecha.set_meta("desviada", true)
	flecha.position = anterior
	flecha.look_at(flecha.global_position + salida, Vector3.UP)
	var desvio: Tween = flecha.create_tween()
	desvio.tween_property(flecha, "position", anterior + salida * VEL_FLECHA * 0.2, 0.2)
	desvio.tween_callback(flecha.queue_free)
	return true

## ¿Toca la flecha, en `p`, algo que ESTÁ ARDIENDO y pasa la llama? Objetos (fogata/brasero encendidos, seto en llamas…) y otros enemigos ardiendo.
func _flecha_toca_fuego(p: Vector3) -> bool:
	if not is_inside_tree():
		return false
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(n) and n is Reactivo3D and (n as Reactivo3D).emite_fuego_por_contacto() and (n as Reactivo3D).toca_punto(p, RADIO_FLECHA_FUEGO):
			return true
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n == self or not is_instance_valid(n) or not (n is Combate3D) or not (n as Combate3D).esta_ardiendo():
			continue
		var otro: Combate3D = n
		var q: Vector3 = otro._pos_mundo()
		if Vector2(p.x - q.x, p.z - q.z).length() <= otro._radio_cuerpo() + RADIO_FLECHA_FUEGO and p.y >= q.y and p.y <= q.y + otro.altura:
			return true
	return false

# El dibujo sale de la mano y converge con la trayectoria sin mover la colisión.
static func _ajustar_salida_visual(flecha: Node3D, centro: Vector3) -> void:
	var ajuste := flecha.to_local(centro)
	if ajuste.length_squared() > 0.36 or ajuste.is_zero_approx():
		return
	var salida := flecha.create_tween().set_parallel()
	for hijo in flecha.get_children():
		if hijo is Node3D:
			var reposo: Vector3 = hijo.position
			hijo.position += ajuste
			if hijo is EstelaFlecha3D:
				# La cola crece detrás del culatín sin cruzar la cara al soltar.
				hijo.scale.z = 0.01
				hijo.position.z += LARGO_FLECHA * 0.495
				salida.tween_property(hijo, "scale:z", 1.0, 0.085)
			salida.tween_property(hijo, "position", reposo, 0.085)

## El proyectil del arquero: la flecha de verdad (`arte/equipo/flecha.glb`, la misma que lleva en la mano: 0,6 de largo, punta hacia +Y, centrada)
## dentro de una raíz que vuela con `look_at` (mira por −Z). La pieza va girada −90° en X para que su +Y salga por el −Z de la raíz, y escalada
## para medir LARGO_FLECHA en el mundo (lo que medía la caja de antes), midiendo el GLB por su AABB por si cambia. Si el GLB faltara, caja marrón de respaldo.
func _crear_flecha() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "FlechaGoblin"
	raiz.set_meta("flecha_goblin", true)
	raiz.add_child(EstelaFlecha3D.crear(LARGO_FLECHA * 0.5, 0.95, 0.14, Color("bcefff"), 0.96) if arquero else EstelaFlecha3D.crear(LARGO_FLECHA * 0.5))     # 21/11: la estela clara detrás (Pablo: «quiero que las flechas sean visibles»)
	var pieza: Node3D = Equipo3D.pieza("flecha")
	if pieza == null:
		var mi := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(0.05, 0.05, LARGO_FLECHA)
		mi.mesh = caja
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.62, 0.45, 0.25)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = mat
		raiz.add_child(mi)
		return raiz
	var largo: float = _largo_y(pieza)
	var k: float = LARGO_FLECHA / largo if largo > 0.001 else 1.0
	pieza.transform = Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0.0, 0.0)).scaled_local((Vector3(1.75, 1.0, 1.75) if arquero else Vector3.ONE) * k), Vector3.ZERO)
	if arquero:
		_contraste_flecha(pieza)
	raiz.add_child(pieza)
	return raiz

static func _contraste_flecha(pieza: Node3D) -> void:
	for malla: MeshInstance3D in pieza.find_children("*", "MeshInstance3D", true, false):
		if _material_flecha == null:
			var base := malla.get_active_material(0) as StandardMaterial3D
			if base == null:
				continue
			var shader := Shader.new()
			shader.code = """
shader_type spatial;
render_mode unshaded;
uniform sampler2D madera : source_color;
varying float eje;
void vertex() {
	eje = VERTEX.y;
}
void fragment() {
	vec3 original = texture(madera, UV).rgb;
	float frente = max(dot(normalize(NORMAL), VIEW), 0.0);
	vec3 luz = vec3(0.56, 0.86, 1.0);
	vec3 oscuro = vec3(0.009, 0.018, 0.048);
	vec3 color = mix(oscuro, luz, smoothstep(0.33, 0.62, frente));
	if (eje > 0.115) {
		color = oscuro + original * 0.38;
		if (eje > 0.245 || (eje < 0.173 && eje > 0.15)) {
			color += luz * 0.85;
		}
	} else if (eje < -0.125) {
		color = original * 0.55 + luz * 0.22;
	}
	ALBEDO = color;
}
"""
			_material_flecha = ShaderMaterial.new()
			_material_flecha.shader = shader
			_material_flecha.set_shader_parameter("madera", base.albedo_texture)
		malla.material_override = _material_flecha

## Largo en Y (en el espacio local de `pieza`) de la unión de las AABB de sus mallas.
static func _largo_y(pieza: Node3D) -> float:
	var y0: float = INF
	var y1: float = -INF
	for n in pieza.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null:
			continue
		var caja: AABB = (pieza.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb() \
			if pieza.is_inside_tree() else (_rel(pieza, mi) * mi.mesh.get_aabb())
		y0 = minf(y0, caja.position.y)
		y1 = maxf(y1, caja.end.y)
	return y1 - y0 if y1 > y0 else 0.0

## Transformada de `n` respecto a `raiz` (ambos fuera del árbol), encadenando padres.
static func _rel(raiz: Node3D, n: Node3D) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != raiz:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t

## Deja la flecha ardiendo: lo dice la marca `ardiendo` (la leen `_flecha_llega` y las pruebas) y se ve naranja con brillo en todas sus mallas.
func _encender_flecha(flecha: Node3D) -> void:
	flecha.set_meta("ardiendo", true)
	var mallas: Array[Node] = flecha.find_children("*", "MeshInstance3D", true, false)
	if flecha is MeshInstance3D:
		mallas.append(flecha)
	for n in mallas:
		var mi: MeshInstance3D = n
		var m := StandardMaterial3D.new()
		m.albedo_color = COLOR_FLECHA_ARDIENDO
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.emission = COLOR_FLECHA_ARDIENDO
		m.emission_energy_multiplier = 2.0
		mi.material_override = m

## Prende lo inflamable (objetos) cuyo cuerpo toca el punto `p` con un radio `radio`. Lo usa la flecha ardiendo, en vuelo y al impactar.
func _prender_en(p: Vector3, radio: float) -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(n) and n is Reactivo3D and (n as Reactivo3D).can_burn() and (n as Reactivo3D).toca_punto(p, radio):
			(n as Reactivo3D).ignite(p)

func _flecha_llega(flecha: Node3D, destino: Vector3, bloqueada: bool) -> void:
	var ardiendo: bool = false
	if is_instance_valid(flecha):
		if flecha.has_meta("desviada"):
			return
		var parada: bool = flecha.has_meta("parada")
		ardiendo = flecha.has_meta("ardiendo")
		flecha.queue_free()
		if parada:
			return
	if bloqueada or jugador == null or not is_instance_valid(jugador) or jugador.muerto:
		return
	Sfx.play_en(self, "flecha_clava", destino)     # 13/11 (inventario SFX): antes no sonaba
	var dx: float = jugador.position.x - destino.x
	var dz: float = jugador.position.z - destino.z
	if Vector2(dx, dz).length() <= RADIO_IMPACTO_FLECHA and absf(jugador.position.y + 0.8 - destino.y) < Terreno3D.ALTO_NIVEL:
		golpe_sumicio(jugador, DANO_FLECHA, position, "fuego" if ardiendo else "flecha")
		if ardiendo:
			# A2: el impacto de una flecha ardiendo QUEMA. El jugador aún no tiene quemadura propia: si algún día define `quemar(segundos)`, se llama aquí.
			if jugador.has_method("quemar"):
				jugador.call("quemar", QUEMA_CONTACTO)
			flecha_ardiente_impacta.emit(jugador)
			_prender_en(destino, RADIO_FLECHA_FUEGO)

func _conectar_corte() -> void:
	_conectar(true)

## Comparar la vida antes y después excluye esquivas, guardia, invulnerabilidad y barreras.
static func golpe_sumicio(j: Jugador3D, cantidad: float, desde: Vector3, tipo: String) -> void:
	var antes := j.vida
	j.recibir_dano(cantidad, desde)
	if tipo != "" and j.vida < antes:
		_trazo_impacto(j, j.global_position + Vector3.UP * 0.53, j.position - desde, tipo, (antes - j.vida) / maxf(Estado.i().vida_max, 1.0))

func _conectar(corte_frontal: bool = false) -> void:
	if _cv2 != null:
		_cv2.al_conectar()                          # 6/11: el mordisco del canouro (12 de daño; si la burbuja lo para, rebota y se aturde)
		return
	if muerto or jugador == null or not is_instance_valid(jugador) or stun_timer > 0.0 or interrupcion > 0.0 \
			or congelado > 0.0:
		return
	Sfx3D.play(self, "maza_impacto")     # 13/11 (inventario SFX): antes no sonaba (el arma al conectar)
	var en_alcance: bool = _dist(jugador.position) <= RANGO_ATAQUE + 0.5
	if corte_frontal:
		var rel: Vector3 = jugador.position - position
		var delante: float = rel.dot(mirada)
		var lado: float = absf(rel.dot(Vector3(-mirada.z, 0.0, mirada.x)))
		en_alcance = delante >= 0.0 and delante <= RANGO_ATAQUE + 0.5 and lado <= ANCHO_CORTE_ASESINO
	elif not _corte_arma().is_empty():
		if _centro_corte == Vector3.INF:
			_centro_corte = _centro_corte_arma()
		en_alcance = Vector2(jugador.position.x - _centro_corte.x, jugador.position.z - _centro_corte.z).length() <= float(_corte_arma()["radio"])
	if en_alcance and absf(jugador.position.y - position.y) < Terreno3D.ALTO_NIVEL * 0.9:
		var tipo := ""
		if is_instance_valid(pj) and pj.id in Pj3D.SUMICIOS:
			tipo = "espada" if Equipo3D.lleva_espada(pj.id) else ("dagas" if pj.id == "goblin_asesino" else "maza")
		golpe_sumicio(jugador, DANO_GOLPE, position, tipo)

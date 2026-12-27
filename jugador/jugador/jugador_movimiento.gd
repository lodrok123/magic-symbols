# Jugador3D, capa 8 de 9: desplazamiento: rampa andar/correr, giro de cámara, hielo, empujar bloques y giro o curva del cuerpo al arrancar o dar la vuelta.
extends "res://jugador/jugador/jugador_acciones.gd"

## 4/11 · ACELERACIÓN andar↔correr. Devuelve la velocidad base de este fotograma (sin el factor de nado): `vel_marcha` sube de `_vel_andar` a `_vel_correr` en `T_ANDAR_A_CORRER` s y baja
## en `T_CORRER_A_ANDAR` (rampas lineales). Quieta (o sin la tecla de correr) la meta es la de andar: el siguiente arranque corriendo empieza gradual, no a tope.
func _rampa_velocidad(quiere_correr: bool, delta: float) -> float:
	var meta: float = _vel_correr if quiere_correr else _vel_andar
	if vel_marcha < 0.0:
		vel_marcha = _vel_andar
	var salto: float = maxf(_vel_correr - _vel_andar, 0.01)
	var tasa: float = salto / (T_ANDAR_A_CORRER if meta > vel_marcha else T_CORRER_A_ANDAR)
	vel_marcha = move_toward(vel_marcha, meta, tasa * delta)
	return vel_marcha

## 4/11 · ¿Va corriendo DE VERDAD? Por la velocidad de la rampa (no por la tecla), con histéresis. Lo leen `_animar` (clip walk/run) y los pasos (distancia entre pasos, polvo).
func _actualizar_corre_real(hay_mov: bool) -> void:
	if not hay_mov:
		corre_real = false
		return
	var dif: float = _vel_correr - _vel_andar
	if corre_real:
		corre_real = vel_marcha >= _vel_andar + FRACCION_CORRE_SALE * dif
	else:
		corre_real = vel_marcha >= _vel_andar + FRACCION_CORRE_ENTRA * dif

## 13/11 (tarea 18) · La jugadora que resbala sobre hielo y choca DE FRENTE (la velocidad apunta a una cara, componente ≥ `EMPUJE_CARDINAL`) contra un bloque de HIELO en reposo lo empuja: cuenta como un
## empujón (`empujones`) y el bloque sale resbalando (`empujar(dir, false, true)`: ya suelto, sin acoplarla). Contra un bloque de piedra o de roca (o con `BloqueEmpujable3D.EMPUJE_AL_RESBALAR` en false) no
## hace nada aquí: se para como contra una pared. Necesita llegar con `VEL_MIN_EMPUJE_RESBALANDO` u/s y tener el bloque a una casilla o menos por delante. Devuelve true si lo empujó.
func _empujar_bloque_al_resbalar(v: Vector3) -> bool:
	if not BloqueEmpujable3D.EMPUJE_AL_RESBALAR or _acoplada or v.length() < BloqueEmpujable3D.VEL_MIN_EMPUJE_RESBALANDO:
		return false
	var m := Vector2(v.x, v.z)
	var dir: Vector2i = Vector2i.ZERO
	if absf(m.x) >= EMPUJE_CARDINAL * m.length():
		dir = Vector2i(1 if m.x > 0.0 else -1, 0)
	elif absf(m.y) >= EMPUJE_CARDINAL * m.length():
		dir = Vector2i(0, 1 if m.y > 0.0 else -1)
	if dir == Vector2i.ZERO:
		return false
	var d3 := Vector3(float(dir.x), 0.0, float(dir.y))
	var yo: Vector2i = Terreno3D.celda_de(position)
	for n in get_tree().get_nodes_in_group("empujable"):
		if not is_instance_valid(n) or not (n is BloqueEmpujable3D):
			continue
		var b: BloqueEmpujable3D = n as BloqueEmpujable3D
		if b.material != "hielo" or b.moviendo:
			continue
		var delante: float = (b.global_position - position).dot(d3)
		if (b.celda == yo + dir or (b.celda == yo and delante > 0.0)) and delante <= Terreno3D.casilla:
			return b.empujar(dir, false, true)
	return false

## 27/10 · EMPUJAR BLOQUES (28/10: con PESO). Con `mov` (ya en coordenadas del mundo: es el vector de las teclas girado con la cámara) hacia una cara (componente dominante ≥ `EMPUJE_CARDINAL`), en suelo y sin
## nadar, lanzar, rodar ni hacer un gesto, si la casilla vecina en esa dirección tiene un bloque (grupo `empujable`) y ella está pegada a él (adelantada ≥ `EMPUJE_PEGADA` · casilla desde el centro de la
## suya), cuenta el tiempo apretando (el clip `empujar` va lento, `VEL_CLIP_CARGA`, para que se lea el esfuerzo); a los `T_EMPUJAR` s llama a `bloque.empujar(dir, true)`. `empujando` queda true mientras
## empuja (haya cedido o no: un bloque atascado se lee como «no puedo»). Si el bloque se mueve, ella queda ACOPLADA: su posición la marca el bloque (detrás de su cara, a la distancia a la que estaba pegada,
## con su posición lateral de entonces) y no su velocidad de andar; mientras siga apretando hacia donde va el bloque le avisa (`sostener`) para que ENCADENE casillas; al soltar, el bloque acaba la
## casilla frenando y ella se para con él. El hielo solo la lleva media casilla. Devuelve true si está acoplada este fotograma (entonces `_process` no la mueve).
func _gestionar_empuje(delta: float, mov: Vector3) -> bool:
	var dir: Vector2i = Vector2i.ZERO
	var libre_de_accion: bool = en_suelo and not nadando and _t_roll <= 0.0 and not _lanzando and _t_gesto <= 0.0 and _t_beber <= 0.0 and _t_golpe <= 0.0 and _t_pegar <= 0.0 \
			and not (lanz != null and lanz.modo_lanzar)
	if libre_de_accion and mov != Vector3.ZERO:
		var m := Vector2(mov.x, mov.z)
		if absf(m.x) >= EMPUJE_CARDINAL * m.length():
			dir = Vector2i(1 if m.x > 0.0 else -1, 0)
		elif absf(m.y) >= EMPUJE_CARDINAL * m.length():
			dir = Vector2i(0, 1 if m.y > 0.0 else -1)
	# Acoplada a un bloque en marcha: lo manda él.
	if _acoplada:
		var b: Node = _bloque_empuje
		if b == null or not is_instance_valid(b) or not libre_de_accion or not bool(b.get("moviendo")) or not bool(b.get("acoplado")):
			_acoplada = false
		else:
			var bp: Vector3 = (b as Node3D).global_position
			if _dir_empuje.x != 0:
				position.x = bp.x - float(_dir_empuje.x) * _dist_empuje
				position.z = _lat_empuje
			else:
				position.z = bp.z - float(_dir_empuje.y) * _dist_empuje
				position.x = _lat_empuje
			if dir == _dir_empuje:
				b.call("sostener", dir)
			empujando = true
			_vel_clip_empuje = clampf(float(b.get("vel")) / ZANCADA_EMPUJAR, VEL_CLIP_CARGA, 2.5)
			_vel_hielo = Vector3.ZERO
			return true
	var bloque: Node = null
	if dir != Vector2i.ZERO:
		var yo: Vector2i = Terreno3D.celda_de(position)
		var vecina: Vector2i = yo + dir
		# 12/11: la jugadora choca con el CONTORNO del bloque (Terreno3D.es_parcial(c, true)), no con su casilla entera: para llegar a tocar una roca pequeña entra en la
		# casilla de la roca. Por eso el bloque puede estar en la casilla vecina o en la suya propia (siempre por delante de ella).
		var d3 := Vector3(float(dir.x), 0.0, float(dir.y))
		for n in get_tree().get_nodes_in_group("empujable"):
			if not is_instance_valid(n) or not (n is Node3D):
				continue
			var cb: Variant = n.get("celda")
			if cb == vecina or (cb == yo and ((n as Node3D).global_position - position).dot(d3) > 0.0):
				bloque = n
				if cb == vecina:
					break
		if bloque != null:
			var c_bloque: Vector2i = bloque.get("celda")
			if Terreno3D.es_parcial(c_bloque, true):
				# con forma conocida: pegada = un paso corto más hacia él ya choca con su contorno
				var toque: Vector3 = position + d3 * EMPUJE_TOQUE
				if not Terreno3D.choca_huella(c_bloque, toque):
					bloque = null
				elif Terreno3D.fuente != null and Terreno3D.fuente.has_method("solo_sellado") and bool(Terreno3D.fuente.call("solo_sellado", c_bloque, toque)):
					# 26/11 (Pablo: «revisa la hitbox de cuando empieza a empujar la roca pequeña»): lo que tiene delante es el hueco que la regla de no colarse
					# cierra junto al modelo, no el modelo. Con una roca estrecha (la pequeña mide 0,5 u en una casilla de 2,3), llegando un poco de lado empezaba a
					# empujar a casi una casilla de ella. Ahora solo empuja si el paso corto toca la roca de verdad; mientras tanto, apretando hacia ella, se desliza
					# de lado hacia su eje (si no, la regla la dejaba parada contra un muro invisible) y empieza a empujar al llegar delante del modelo.
					var bp: Vector3 = (bloque as Node3D).global_position
					if dir.x != 0:
						position.z = move_toward(position.z, bp.z, _vel_andar * delta)
					else:
						position.x = move_toward(position.x, bp.x, _vel_andar * delta)
					bloque = null
			else:
				# sin forma (la casilla entera bloquea): lo de siempre, adelantada hacia el borde de su casilla
				var centro: Vector3 = Terreno3D.centro_de(yo)
				var adelantada: float = (position.x - centro.x) * float(dir.x) + (position.z - centro.z) * float(dir.y)
				if c_bloque != vecina or adelantada < EMPUJE_PEGADA * Terreno3D.casilla:
					bloque = null                    # aún no está pegada a él
	if bloque != null:
		empujando = true
		_vel_clip_empuje = VEL_CLIP_CARGA
		if bloque != _bloque_empuje or dir != _dir_empuje:
			_bloque_empuje = bloque
			_dir_empuje = dir
			_t_empuje = 0.0
		if bool(bloque.get("moviendo")):
			_t_empuje = 0.0                      # ya se mueve (el viento, o resbala): hasta que pare no se cuenta
		else:
			_t_empuje += delta
			if _t_empuje >= T_EMPUJAR:
				_t_empuje = 0.0
				if bool(bloque.call("empujar", dir, true)):          # si no puede moverse devuelve false y ella se queda empujando (atascado)
					var bp2: Vector3 = (bloque as Node3D).global_position
					_dist_empuje = (bp2.x - position.x) * float(dir.x) + (bp2.z - position.z) * float(dir.y)
					_lat_empuje = position.z if dir.x != 0 else position.x
					_acoplada = true
		return false
	empujando = false
	_t_empuje = 0.0
	_bloque_empuje = null
	_dir_empuje = Vector2i.ZERO
	return false

## La velocidad sobre hielo tras `delta`: se acerca al objetivo (lo que piden las teclas) con HIELO_ACEL si hay teclas, o con
## HIELO_FRENO si no. Estática para medirla sin escena.
static func velocidad_hielo(v: Vector3, objetivo: Vector3, delta: float) -> Vector3:
	var tasa: float = HIELO_ACEL if objetivo != Vector3.ZERO else HIELO_FRENO
	return v.move_toward(objetivo, tasa * delta)

## Giro actual de la cámara de la maqueta en grados (0 si el mundo no gira la cámara).
func _giro_camara() -> float:
	var g: Variant = mundo.get("_giro_cam") if mundo != null else null
	return float(g) if g != null else 0.0

## ¿Con este rumbo empieza una media vuelta? (lo preguntan el giro del cuerpo, antes de girar, y `_marcha_paso`). `_rumbo_antes` es el rumbo sin el giro de
## este fotograma.
func _marcha_va_a_girar(mov: Vector3) -> bool:
	if not MARCHA_VUELTAS or not Pj3D.clips_marcha or pj == null or pj.id != "jugadora_intermedia" or _marcha_tipo.begins_with("vuelta"):
		return false
	if _t_roll > 0.0 or not en_suelo or nadando or apuntando_rapido or empujando or animacion_externa:
		return false
	# Las teclas invierten el rumbo que llevaban, y el cuerpo iba ya encarado a ese rumbo (si aún estaba girando hacia él, sigue con el giro normal).
	if _dir_marcha == Vector3.ZERO or _v_reciente <= 0.5 * _vel_andar or not pj.tiene_marcha("vuelta_andar"):
		return false
	var llevaba: float = atan2(_dir_marcha.x, _dir_marcha.z)
	return absf(angle_difference(llevaba, atan2(mov.x, mov.z))) > deg_to_rad(MARCHA_VUELTA_GRADOS) and absf(angle_difference(_rumbo_antes, llevaba)) < deg_to_rad(45.0)

## ¿Empieza este fotograma un giro en parado? Devuelve el tipo de clip (el del lado hacia el que hay que girar) o "".
func _marcha_va_a_pivotar(mov: Vector3) -> String:
	if not MARCHA_GIRO_PARADO or not Pj3D.clips_marcha or pj == null or pj.id != "jugadora_intermedia" or mov == Vector3.ZERO or not (_marcha_tipo == "" or _marcha_tipo.begins_with("frenar")):
		return ""
	if _mov_antes != Vector3.ZERO or vel_suelo.length() >= 0.5 * _vel_andar:
		return ""
	if _t_roll > 0.0 or not en_suelo or nadando or apuntando_rapido or empujando or animacion_externa or Terreno3D.sobre_hielo(position):
		return ""
	var falta: float = angle_difference(pj.rumbo(), atan2(mov.x, mov.z))
	if absf(falta) < deg_to_rad(GIRO_PARADO_GRADOS) or not pj.tiene_marcha("vuelta_parada_a"):
		return ""
	return "vuelta_parada_a" if signf(pj.giro_marcha("vuelta_parada_a", 1.0)) == signf(falta) else "vuelta_parada_b"

## Parte de la velocidad que se deja pasar mientras el cuerpo se encara al arrancar girando (1 = toda). Durante el giro en parado, casi nada hasta el final;
## arrancando hacia un lado, según lo que falta por girar.
func _freno_giro(mov: Vector3) -> float:
	# Sobre hielo o empujando no: ahí el cuerpo gira despacio o no gira, y la velocidad no entraría nunca (batería 15/12: prueba_bloque_enemigos C1).
	if not MARCHA_GIRO_PARADO or pj == null or mov == Vector3.ZERO or pj.id != "jugadora_intermedia" or empujando or Terreno3D.sobre_hielo(position):
		_arranca_girando = false
		return 1.0
	if _marcha_tipo.begins_with("vuelta_parada"):
		return pow(clampf(_marcha_t / maxf(_marcha_dur, 0.001), 0.0, 1.0), 2.0)
	if _marcha_va_a_pivotar(mov) != "":
		return 0.0
	var falta: float = absf(angle_difference(pj.rumbo(), atan2(mov.x, mov.z)))
	if _mov_antes == Vector3.ZERO and vel_suelo.length() < 0.5 * _vel_andar and not apuntando_rapido and _t_roll <= 0.0 and en_suelo and not nadando:
		_arranca_girando = falta > deg_to_rad(ARRANQUE_GIRO_GRADOS)
	if not _arranca_girando:
		return 1.0
	if falta < deg_to_rad(20.0) or apuntando_rapido or _t_roll > 0.0:
		_arranca_girando = false
		return 1.0
	return clampf(1.0 - (falta - deg_to_rad(20.0)) / deg_to_rad(70.0), 0.0, 1.0)

## Inclinación en las curvas: según lo que ha girado el cuerpo este fotograma y lo deprisa que va.
func _inclinar_en_curva(delta: float) -> void:
	if pj == null or delta <= 0.0:
		return
	var grados: float = 0.0
	if en_suelo and not nadando and not apuntando_rapido and _t_roll <= 0.0 and not empujando:
		var giro: float = rad_to_deg(angle_difference(_rumbo_antes, pj.rumbo())) / delta
		grados = clampf(giro * INCLINA_POR_GIRO * clampf(vel_suelo.length() / maxf(_vel_correr, 0.01), 0.0, 1.0), -INCLINA_MAX, INCLINA_MAX)
	pj.inclinar(grados)

## La vuelta en curva (MARCHA_VUELTA_CURVA): hacia dónde avanza este fotograma. Fuera de la curva, `mov` tal cual; dentro, hacia donde mira el cuerpo y
## más despacio cuanto más le falta por girar.
func _curva_dir(mov: Vector3) -> Vector3:
	if not MARCHA_VUELTA_CURVA or mov == Vector3.ZERO or pj == null or _t_roll > 0.0 or not en_suelo or nadando or apuntando_rapido or empujando \
			or Terreno3D.sobre_hielo(position):
		_curva = false
		return mov
	if not _curva:
		_rumbo_antes = pj.rumbo()
		# Solo si de verdad se está moviendo: `_v_reciente` recuerda la velocidad de hace un momento, y soltar y pulsar la contraria (ya parada) no es una
		# vuelta en marcha sino un giro en parado (batería 15/12: la calibración de teclas de los escenarios).
		_curva = _marcha_va_a_girar(mov) and vel_suelo.length() > 0.5 * _vel_andar
		if not _curva:
			return mov
	var r: float = pj.rumbo()
	var falta: float = absf(angle_difference(r, atan2(mov.x, mov.z)))
	if falta < deg_to_rad(CURVA_FIN_GRADOS):
		_curva = false
		return mov
	# 15/12 (batería: escenario_bosque_01_ramas se atascaba): de espaldas al rumbo nuevo NO sigue avanzando por donde iba (se pasaba de largo ~0,4 u y un
	# recorrido que corrige a pasos cortos no llegaba nunca): frena, y la velocidad entra desde que está de lado (CURVA_VEL) hasta encararse (1).
	var de_lado: float = clampf((PI - falta) / (PI * 0.5), 0.0, 1.0)            # 0 de espaldas, 1 de lado o mejor
	return Vector3(sin(r), 0.0, cos(r)) * (CURVA_VEL * de_lado if falta > PI * 0.5 else lerpf(1.0, CURVA_VEL, falta / (PI * 0.5)))

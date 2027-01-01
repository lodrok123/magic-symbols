# HechizoVivo · vuelo del proyectil: salida, paso a paso, búsqueda de blanco, estela, sonido y fin (ida, vuelta e impacto).
extends "res://magia/hechizo_vivo/hechizo_vivo_choque.gd"

## Un reproductor por proyectil, hijo suyo: sigue su posición y no sobrevive al nodo.
## La previsión en seco, la espera inicial y los hechizos instantáneos no generan vuelo.
func _actualizar_sonido_vuelo() -> void:
	if seco or not proyectil or not activo or espera > 0.0 or h == null or not is_inside_tree() or v.length_squared() < 0.000001:
		_parar_sonido_vuelo()
		return
	var nombre: String = elemento + "_vuelo"
	if not Sfx.CATALOGO.has(nombre):
		_parar_sonido_vuelo()
		return
	if is_instance_valid(_sonido_vuelo) and _nombre_sonido_vuelo == nombre:
		return
	_parar_sonido_vuelo()
	_sonido_vuelo = Sfx.bucle(self, nombre, 1.0) as AudioStreamPlayer3D
	if _sonido_vuelo == null:
		return
	_nombre_sonido_vuelo = nombre
	_sonido_vuelo.reparent(self, false)
	_sonido_vuelo.position = Vector3.ZERO
	_sonido_vuelo.unit_size = 2.0
	_sonido_vuelo.max_distance = 16.0
	_sonido_vuelo.bus = Sfx3D.bus_para(_sonido_vuelo)

func _parar_sonido_vuelo() -> void:
	if is_instance_valid(_sonido_vuelo):
		_sonido_vuelo.stop()
		_sonido_vuelo.queue_free()
	_sonido_vuelo = null
	_nombre_sonido_vuelo = ""

## `desvio` (u): cuánto se aparta de la mano esta copia del abanico (ver `salida_de_copia`); cero para un proyectil solo.
func _iniciar_proyectil(origen: Vector3, dir: Vector3, desvio: Vector3 = Vector3.ZERO) -> int:
	proyectil = true
	activo = true
	# Sale a `altura_salida` sobre el suelo de su casilla (el origen que llega es el de los pies del jugador: sin esto, un proyectil con gravedad nace ya en el suelo).
	var c0: Vector2i = Terreno3D.celda_de(origen)
	p = Vector3(origen.x, (Terreno3D.y_pies(c0) if Terreno3D.en_mapa(c0) else origen.y) + (h.altura_salida + h.elevacion) * Terreno3D.casilla, origen.z)
	# 24/10: sale de la mano de la jugadora (Lanzador3D._salida_de_mano), no del centro de sus pies. Un hechizo `en_punto` NO: nace donde apunta (ESPEC §1.2) y sumarle el desplazamiento de
	# la mano lo sacaba de la mano en vez del punto (auditoría D-5, «barrera + flecha»).
	if lanz != null and not h.en_punto and lanz.get("desplaza_mano") is Vector3:
		if h.rebotes > 0 or h.busca > 0.0:
			_mano_visual = lanz.desplaza_mano
		else:
			p += lanz.desplaza_mano
	p += desvio
	var d: Vector3 = dir.normalized() if dir.length() > 0.001 else Vector3.RIGHT
	v = d * h.velocidad * Terreno3D.casilla                    # el Hechizo habla en m/s; aquí se pasa a u/s (ESPEC §0.1)
	if h.gravedad > 0.0 and h.impulso_salida > 0.0:
		v.y += h.impulso_salida * Terreno3D.casilla               # sale en arco (el agua): sin gravedad no se aplica, o subiría para siempre
	_max_recorrido = (h.distancia_max if h.distancia_max > 0.0 else Hechizo.LIM_DISTANCIA) * Terreno3D.casilla     # sin alcance, el tope de seguridad: nada vuela para siempre
	_radio_pleno_u = maxf(h.semiejes_vuelo.x, h.semiejes_vuelo.z) * Terreno3D.casilla       # con qué radio acierta EN VUELO (Hechizo.ESCALA_PROYECTIL); la explosión y las zonas no lo usan
	_radio_u = _radio_pleno_u
	if h.crece > 0.0:
		# 24/10 (D-7): `crece` es m/s de radio. El proyectil nace a `escala_nace` de su radio y crece en vuelo; el VFX y el golpe leen `_radio_u`, que sube cada paso (ver `paso`).
		_radio_u = _radio_pleno_u * h.escala_nace
		_crece_u = h.crece * Terreno3D.casilla
		tiempo_crecimiento = tiempo_de_crecer(h.crece, h.escala_nace, _radio_pleno_u / Terreno3D.casilla)
	_viaja_sig = []
	for a in (h.eventos.get("al_viajar", []) as Array):
		_viaja_sig.append(maxf(float((a as Dictionary).get("cada", 1.0)), 0.1) * Terreno3D.casilla)
	if is_inside_tree():
		global_position = p + _mano_visual
	if seco:
		return 1                                       # la previsión no espera: simula desde que arranca
	if h.retardo > 0.0 and h.profundidad == 0:
		espera = h.retardo                             # H5: nace quieto en el origen y arranca a los `retardo` s (un hijo no repite la espera de su padre)
	if h.estela != "":
		lanz.vfx_hechizo.emit(h.estela, p, elemento)
	_actualizar_sonido_vuelo()
	return 1

func _paso_vuelo(delta: float) -> void:
	paso(delta * _arranque(delta))

## El factor de este fotograma (en el punto medio del paso, para que lo recorrido cuadre) y avanza el reloj del arranque.
func _arranque(delta: float) -> float:
	if espera > 0.0:
		return 1.0                                     # H5: esperando su `retardo`: el arranque suave empieza cuando se pone en marcha
	if volviendo or not activo or t_arranque >= Sensacion3D.T_ARRANQUE or v.length() < 0.01:
		t_arranque = maxf(t_arranque, Sensacion3D.T_ARRANQUE) if v.length() >= 0.01 else t_arranque
		factor_arranque = 1.0
		return 1.0
	factor_arranque = Sensacion3D.factor_arranque(t_arranque + delta * 0.5)
	t_arranque += delta
	return factor_arranque

## Un paso de `dt` segundos: orienta (busca o vuelta), acelera, cae, avanza chocando con el mundo, golpea y comprueba si ha acabado. En este orden y sin más estado que el de arriba.
func paso(dt: float) -> void:
	if not activo or dt <= 0.0:
		return
	if espera > 0.0:                                   # H5: `retardo` del proyectil: quieto en el origen, sin edad ni golpes; lo que sobra del paso ya cuenta como vuelo
		if dt <= espera:
			espera -= dt
			return
		dt -= espera
		espera = 0.0
	_actualizar_sonido_vuelo()
	edad += dt
	if _radio_u < _radio_pleno_u:                                          # `crece` en vuelo: el radio de acierto sube a `crece` m/s hasta el entero
		_radio_u = minf(_radio_pleno_u, _radio_u + _crece_u * dt)
	# 1. hacia dónde: la vuelta apunta al lanzador; `busca` gira hacia el objetivo más cercano del cono
	if volviendo:
		var j: Vector3 = _pos_lanzador()
		if (j - p).length() > 0.01:
			v = (j - p).normalized() * v.length()
	elif h.busca > 0.0:
		_buscar(dt)
	# 2. cuánto: aceleración (negativa = frena) y caída
	if h.aceleracion != 0.0:
		var nuevo_modulo: float = v.length() + h.aceleracion * Terreno3D.casilla * dt
		if nuevo_modulo <= VEL_MIN_PROYECTIL:
			_terminar("frenado")
			return
		v = v.normalized() * nuevo_modulo
	if h.gravedad != 0.0:
		v.y -= GRAVEDAD_U * h.gravedad * dt
	# 3. avanza, chocando con el mundo si le toca
	if not seco and Engine.has_meta("can_lab") and Engine.get_meta("can_lab").level >= 2 and Engine.get_meta("can_lab").action == "escudo":
		var lab_len: float = Vector2(v.x,v.z).length() * dt
		if Engine.get_meta("can_lab").shield_limit(p, v, lab_len) < lab_len:
			_terminar("muro")
			return
	var sigue: bool = _avanzar(dt)
	if not seco and elemento == "fuego" and Engine.has_meta("can_lab") and Engine.get_meta("can_lab").level >= 1: Engine.get_meta("can_lab").trace(_p_previa, p, false)
	if not sigue or not activo:
		return
	if is_inside_tree():
		global_position = p
		if _mano_visual != Vector3.ZERO and rebotes_usados == 0 and edad < 0.12:
			global_position += _mano_visual * (1.0 - smoothstep(0.0, 0.12, edad))
	if _tramo_celda != SIN_TRAMO:
		_rastro()                                      # 13/12/2026: en el último tramo solo vuela hasta el modelo; cruces, golpes y alcance ya se decidieron en el borde
		return
	# 3 bis (B5): al ENTRAR en una casilla con una zona viva de otro hechizo, el proyectil puede transformarse (CRUCES). Antes de los golpes: un proyectil apagado no golpea.
	_cruzar_zonas()
	if not activo:
		return
	# 4. golpes, rastro y estela
	_golpes_del_paso()
	if not activo:
		return
	_rastro()
	# 5. ¿ha llegado al final de su tramo?
	if volviendo:
		if (_pos_lanzador() - p).length() <= LLEGADA_U or edad >= VIDA_RETORNO_S:
			_terminar("retorno")
	elif recorrido >= _max_recorrido:
		_fin_de_ida("alcance")
	elif edad >= Hechizo.LIM_VIDA_S:                                 # tope de seguridad (§1.9): la `persiste` del elemento ya NO acaba un viaje (§0.3)
		_fin_de_ida("tiempo")

func _pos_lanzador() -> Vector3:
	if lanz.jugador != null and is_instance_valid(lanz.jugador):
		return lanz.jugador.global_position + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0)
	return p

func _choca_mundo() -> bool:
	return h.choca_con == 0 or (h.choca_con & Hechizo.CHOCA_MUNDO) != 0

func _choca_enemigos() -> bool:
	return h.choca_con == 0 or (h.choca_con & Hechizo.CHOCA_ENEMIGOS) != 0

## El coseno del cono de `busca`: lo usan la flecha, el haz y el toque (`Lanzador3D.blanco_de_toque`).
static func cos_de_busca(busca: float) -> float:
	return lerpf(BUSCA_COS, BUSCA_COS - 2.0 * BUSCA_COS_POR_NIVEL, clampf((busca - 1.0) / 2.0, 0.0, 1.0))

## Hacia dónde tira `busca` desde `desde` mirando a `dir`: el vector unitario al objetivo más cercano del cono, o cero si no hay ninguno. Lo usan la flecha (que gira poco a poco) y cada
## tramo del haz (que sale ya orientado, 26/12). `vistas`: casillas por las que el haz ya ha pasado, cuyos objetivos no vuelven a atraer. `alcance_cas`: hasta dónde ve (como mucho BUSCA_ALCANCE_CAS).
func _rumbo_buscado(desde: Vector3, dir: Vector3, vistas: Dictionary = {}, alcance_cas: float = BUSCA_ALCANCE_CAS) -> Vector3:
	if lanz == null or not lanz.is_inside_tree():
		return Vector3.ZERO
	var alcance: float = minf(alcance_cas, BUSCA_ALCANCE_CAS) * Terreno3D.casilla
	var mejor: Vector3 = Vector3.ZERO
	var mejor_d: float = INF
	var cos_cono: float = cos_de_busca(h.busca)
	for e in lanz.get_tree().get_nodes_in_group("combate3d"):
		if not is_instance_valid(e) or e.get("muerto") == true or golpeados.has((e as Object).get_instance_id()) or vistas.has(Terreno3D.celda_de((e as Node3D).global_position)):
			continue
		if e.has_method("apuntable") and not e.apuntable():
			continue                                    # 6/11: el canouro con niebla no se deja fijar
		var a: Vector3 = _pos_objeto(e as Node3D) + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0) - desde
		var dist: float = a.length()
		if dist < 0.01 or dist > alcance or dir.dot(a / dist) < cos_cono:
			continue
		if dist < mejor_d:
			mejor_d = dist
			mejor = a / dist
	# 28/11 (Pablo): `busca` también persigue BRASEROS APAGADOS, pero solo si este hechizo los enciende de verdad (`reaccion_a` == "enciende": el fuego, el magma… no el agua ni la tierra, y un brasero
	# ya encendido no atrae). Mismo cono y alcance que con enemigos; gana el más cercano de todos. Se apunta a la misma altura a la que `_golpes_del_paso` mide el acierto (pies + CENTRO_ENEMIGO_U).
	# Solo se recorre el grupo `brasero3d` (los braseros), no todos los reactivos.
	for b in lanz.get_tree().get_nodes_in_group(Reactivo3D.GRUPO_BRASERO):
		if not is_instance_valid(b) or golpeados.has((b as Object).get_instance_id()) or vistas.has(Terreno3D.celda_de((b as Node3D).global_position)) or not b.has_method("reaccion_a"):
			continue
		if b.reaccion_a(data, h) != "enciende":
			continue
		var ab: Vector3 = _pos_objeto(b as Node3D) + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0) - desde
		var dist_b: float = ab.length()
		if dist_b < 0.01 or dist_b > alcance or dir.dot(ab / dist_b) < cos_cono:
			continue
		if dist_b < mejor_d:
			mejor_d = dist_b
			mejor = ab / dist_b
	return mejor

## `busca`: gira la velocidad hacia el enemigo vivo más cercano del cono delante (`BUSCA_COS`, más abierto con más `busca`) y dentro de BUSCA_ALCANCE_CAS, hasta `busca × GIRO_BASE` rad/s.
## Ignora a los ya golpeados en este tramo (así un hijo que encadena no vuelve al que acaba de herir).
## 28/11: además, si el hechizo enciende braseros, también los braseros APAGADOS cuentan como blanco (el más cercano de enemigos y braseros).
func _buscar(dt: float) -> void:
	var dir: Vector3 = v.normalized()
	var mejor: Vector3 = _rumbo_buscado(p, dir)
	if mejor == Vector3.ZERO:
		return
	var ang: float = dir.angle_to(mejor)
	if ang < 0.0001:
		return
	var giro: float = minf(ang, h.busca * GIRO_BASE * dt)
	v = dir.slerp(mejor, giro / ang) * v.length()

## Estela y `al_viajar`: lo que toca según lo recorrido.
func _rastro() -> void:
	if seco:
		return                                         # estela y `al_viajar` son efectos: en seco no
	if h.estela != "" and recorrido + (PASO_ESTELA_U if recorrido == 0.0 else 0.0) >= _estela_sig:
		_estela_sig = recorrido + PASO_ESTELA_U
		lanz.vfx_hechizo.emit(h.estela, p, elemento)
	var acciones: Array = h.eventos.get("al_viajar", []) as Array
	for i in range(mini(acciones.size(), _viaja_sig.size())):
		if recorrido >= float(_viaja_sig[i]):
			_viaja_sig[i] = float(_viaja_sig[i]) + maxf(float((acciones[i] as Dictionary).get("cada", 1.0)), 0.1) * Terreno3D.casilla
			eventos_vistos.append("al_viajar")
			_accion(acciones[i] as Dictionary, p, v.normalized(), {})

## Acaba la ida: si `retorna`, da la vuelta (nuevo tramo: puede volver a golpear a todos); si no, acaba.
func _terminar_o_volver(causa: String) -> void:
	_fin_de_ida(causa)

func _fin_de_ida(causa: String) -> void:
	if h.retorna and not volviendo:
		_sonar_impacto_vuelo(causa)
		volviendo = true
		golpeados.clear()
		golpes_dados = 0
		recorrido = 0.0
		_sitio_golpe = Vector3.INF
		_bebido = false
		_contacto_celdas = []
		edad = 0.0
		if v.length() < VEL_MIN_PROYECTIL:
			v = Vector3.RIGHT * maxf(h.velocidad * Terreno3D.casilla, VEL_MIN_PROYECTIL)
		return
	_terminar(causa)

## Las casillas de donde sale el momento «final» de un proyectil que se ha parado en `sitio`: la superficie que tocó (`_contacto_celdas`) y la casilla en la que
## está; si no tocó nada (llegó a su alcance), las de su volumen (`_celdas_en`).
func celdas_de_contacto(sitio: Vector3, dir_fin: Vector3) -> Array:
	if _contacto_celdas.is_empty():
		return _celdas_en(sitio, dir_fin)
	var r: Array = _contacto_celdas.duplicate()
	var aqui: Vector2i = Terreno3D.celda_de(sitio)
	if not r.has(aqui) and Terreno3D.en_mapa(aqui):
		r.append(aqui)
	return r

## Contacto audible del proyectil, incluso si perfora, rebota o comienza a regresar.
func _sonar_impacto_vuelo(causa: String, en: Vector3 = Vector3.INF) -> void:
	if seco or causa in ["retorno", "cruce"] or not is_instance_valid(lanz):
		return
	var sitio: Vector3 = en if en != Vector3.INF else _sitio_golpe if causa == "golpe" and _sitio_golpe != Vector3.INF else p
	if causa in ["golpe", "muro", "suelo"]:
		preload("res://enemigos/audicion_sala.gd").emitir(lanz, "hechizo", sitio, 3.5)
	lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), sitio, self)

## Acaba el proyectil (H2): `al_impactar` si lo paró un golpe, `al_detenerse` en cualquier otra causa.
## El momento final de los glifos sale una vez; recoger un retorno no genera ese pulso.
func _terminar(causa: String) -> void:
	if activo and not seco and elemento == "fuego" and Engine.has_meta("can_lab") and Engine.get_meta("can_lab").level >= 1: Engine.get_meta("can_lab").trace(p,p,false)
	if not activo:
		return
	if not _pend_modelo.is_empty():
		_dar_pendientes_modelo(true)          # 20/12/2026: acaba antes de llegar al modelo de lo que esperaba: el golpe se da ahora, como antes
		if not activo:
			return
	if not _aplazados.is_empty():
		_dar_aplazados()                               # 13/12/2026: acaba por otra causa antes de entrar en la casilla del objeto: el golpe aplazado se da ahora (puede acabarlo de «golpe»)
		if not activo:
			return
	activo = false
	_parar_sonido_vuelo()
	motivo_fin = causa
	if causa == "muro" and _cara_modelo != Vector3.INF:
		p = _cara_modelo  # _sitio_logico conserva el borde para materia y finales.
	if causa == "golpe" and _p_impacto != Vector3.INF:
		# 20/12/2026: el impacto de un golpe se VE en el modelo del objeto (una planta o un brote están por debajo del vuelo: antes estallaba en el aire encima). La materia y los finales salen de donde estaba.
		if _sitio_logico == Vector3.INF:
			_sitio_logico = p
		p = _p_impacto
	if is_inside_tree():
		global_position = p
	# 13/12/2026: con último tramo, `p` es donde se VE el impacto (la superficie del modelo) y `p_log` el sitio de siempre (el borde de la casilla), del que salen la materia y los finales.
	var p_log: Vector3 = _sitio_logico if _sitio_logico != Vector3.INF else p
	var dir_fin: Vector3 = v.normalized() if v.length() > 0.001 else Vector3.RIGHT
	if causa == "cruce":
		# B5: el proyectil se gastó en el cruce con la zona de otro hechizo (vapor, descarga): no aplica su materia donde está ni salta ningún final (ni el hijo de «al impactar»: no impactó).
		# El VFX lo recibe como un fin sin choque («alcance»: se encoge y se va), que es el que ya sabe dibujar.
		if seco:
			prevision["fin"] = p
			prevision["causa"] = causa
		else:
			terminado.emit("alcance", p, -dir_fin, "")
		quedandose = false
		_revisar_fin()
		return
	# En un objeto con contorno, p_log puede quedar en la casilla libre
	# anterior. Si la copa detuvo la bola, no depositar allí agua o plasma.
	var copa: Dictionary = {}
	var bola_basica := elemento in ["agua", "fuego"] and h.glifos == {"flecha": 1} and h.semiejes.is_equal_approx(Vector3.ONE * Sigils.RADIO_BASE_V2)
	if bola_basica and causa == "muro" and lanz != null and is_instance_valid(lanz.mundo) and lanz.mundo.has_method("contacto_arbusto"):
		copa = lanz.mundo.call("contacto_arbusto", p, _contacto_celdas)
		if not copa.is_empty():
			p_log = p
	if not seco:
		_sonar_impacto_vuelo(causa)
		if causa in ["suelo", "muro", "golpe"] and elemento == "agua" and h.glifos == {"flecha": 1} and lanz != null and is_instance_valid(lanz.mundo) and lanz.mundo.has_method("impacto_arbusto_agua"):
			if not copa.is_empty():
				lanz.mundo.call("impacto_arbusto_agua", p, copa)
			elif causa != "muro" or not bola_basica:
				lanz.mundo.call("impacto_arbusto_agua", p)
		terminado.emit(causa, p, _normal_de_fin(causa, dir_fin), _material_de_fin(causa))      # A1: el VFX recibe el fin con su normal y su material
	if (causa == "muro" or causa == "suelo") and not seco and lanz != null:
		Sensacion3D.impacto_mundo(lanz, p, dir_fin, h.elemento, _radio_u, causa)      # gamefeel lote 4: parar contra el mundo se nota
	var celdas_final: Array = []
	if causa != "retorno":
		# el sitio del impacto es donde se para; si lo paró un golpe, donde está lo golpeado (un goblin en el agua se hiela con su casilla, no la de antes)
		var sitio: Vector3 = _sitio_golpe if (causa == "golpe" and _sitio_golpe != Vector3.INF) else p_log
		if copa.is_empty() and not (causa == "golpe" and _bebido):
			_aplicar_materia_en_el_sitio(sitio, dir_fin)    # 7/12/2026 (Pablo): lo que se bebe la materia (el embudo, el agua) no la deja en el suelo de alrededor
		if seco:
			prevision["fin"] = sitio
			prevision["causa"] = causa
			return                                      # momentos y finales son efectos: en seco no
		if causa == "suelo" and elemento in ["agua", "fuego"] and lanz != null and is_instance_valid(lanz.mundo) and lanz.mundo.has_method("impacto_bola_hierba"):
			lanz.mundo.call("impacto_bola_hierba", h, sitio)
		# MOMENTO «final» (ᚱ + flecha = el pulso sale donde choca, sin caso especial). 29/10 (Pablo): si se paró CONTRA algo (pared, barrera, objeto, enemigo, suelo), sale
		# de la SUPERFICIE DE CONTACTO (la casilla tocada más la de delante, donde está), no de todo el volumen; así entra en la veta o el agua que ha tocado. Si llegó a su alcance sin tocar nada, del volumen.
		celdas_final = celdas_de_contacto(sitio, dir_fin)
	_disparar_final("al_impactar" if causa == "golpe" else "al_detenerse", causa, p_log, dir_fin, celdas_final)
	var expirar: Callable = func() -> void:
		quedandose = false
	# §0.3: donde se para (llega, choca o golpea) se queda `permanencia` s y luego desaparece; sin permanencia, desaparece ya. La vuelta de un `retorna` no se queda.
	if h.permanencia > 0.0 and causa != "retorno":
		quedandose = true
		_despues(h.permanencia, expirar)
	else:
		expirar.call()
	_revisar_fin()

## Normal de la superficie para el dibujo. Sin geometría se usa la dirección de llegada.
func _normal_de_fin(causa: String, dir_fin: Vector3) -> Vector3:
	if causa == "golpe" and not _normal_golpe.is_zero_approx():
		return _normal_golpe
	if causa == "suelo":
		return Terreno3D.normal_relieve_en(p) if Terreno3D.perfil_relieve.is_valid() and not Terreno3D.es_agua(Terreno3D.celda_de(p)) else Vector3.UP
	if causa == "muro":
		if not _normal_muro.is_zero_approx():
			return _normal_muro
		if _sitio_logico != Vector3.INF and Vector2(dir_fin.x, dir_fin.z).length() > 0.001:
			return Vector3(-dir_fin.x, 0.0, -dir_fin.z).normalized()      # 13/12/2026: paró contra el modelo de un objeto (no contra la cara recta de una casilla): de cara a quien lo lanzó
		return Vector3(-signf(dir_fin.x), 0.0, 0.0) if absf(dir_fin.x) >= absf(dir_fin.z) else Vector3(0.0, 0.0, -signf(dir_fin.z))
	return -dir_fin

## A1: el material de lo que paró al proyectil, solo para el dibujo: la letra del mapa de la casilla de contacto (muro, suelo); "" si no hay (un golpe, el alcance). Aún no hay tabla letra → material.
func _material_de_fin(causa: String) -> String:
	if (causa == "muro" or causa == "suelo") and not _contacto_celdas.is_empty() and Lanzador3D.en_mapa(_contacto_celdas[0] as Vector2i):
		return Lanzador3D.letra_de(_contacto_celdas[0] as Vector2i)
	return ""

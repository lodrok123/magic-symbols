@abstract
# Combate3D, capa 8 de 9: animacion y aspecto: _animar, destello, tinte, rastros, estado dibujado, barra de vida normal e iconos de estado, barra del jefe.
extends "res://enemigos/combate/combate_ia_ataques.gd"

func _animar() -> void:
	if _jefe_elem != null and (_jefe_elem.de_rodillas() or _jefe_elem.en_aliento() or _jefe_elem._id_barrido >= 0):
		return
	pj.ritmo = ritmo()          # un solo punto: Pj3D multiplica por él todos los clips que no pidan lo contrario
	if _fase_empuje != FASE_NINGUNA:
		anim_orden = ""                 # el "hit" de este mismo golpe no pisa el vuelo
		if congelado > 0.0:
			pj.set_velocidad_animacion(0.0)
			return
		pj.set_velocidad_animacion(1.0, false)          # el vuelo va con la física del empuje: sin ritmo
		pj.jugar("empujado" if _fase_empuje == FASE_VOLANDO else "levantarse", true)
		if _fase_empuje == FASE_LEVANTANDOSE:
			pj.mirar(_dir_previa, 0.02)         # se gira poco a poco a su postura de antes mientras se incorpora
		return
	# 16/12 (Kimodo, tanda 1; MS-451 «faltaría una animación de quemándose»): al PRENDERSE se sacude el fuego a palmadas (rol `quemarse`, 1,5 s) y se para mientras
	# tanto (`interrupcion`). Solo si no está atacando ni cargando, como el `hit` de los tics de quemadura: el fuego no le corta un ataque que ya ha empezado.
	var ardiendo: bool = quemando > 0.0 and not muerto
	if ardiendo and not _quemaba and (anim_orden == "" or anim_orden == "hit") and _ataque <= 0.0 and _carga <= 0.0 and not _golpe_pendiente and not _aviso_carga \
			and stun_timer <= 0.0 and congelado <= 0.0 and pj.duracion(ROL_QUEMARSE) > 0.0:
		anim_orden = ROL_QUEMARSE
		interrupcion = maxf(interrupcion, pj.duracion(ROL_QUEMARSE) / ritmo())
	_quemaba = ardiendo
	if anim_orden == "hit" and _t_anim > 0.0 and pj.animacion_actual == ROL_QUEMARSE:
		anim_orden = ""                 # los tics de la quemadura no cortan la sacudida (el `hit` de un golpe de verdad, tampoco: dura 1,5 s y ya está parado)
	if anim_orden != "":
		var orden: String = anim_orden
		anim_orden = ""
		pj.animacion_actual = ""
		if orden == "cast":
			pj.set_velocidad_animacion(1.0)
			pj.jugar(orden, true)
		elif orden == "attack":
			pj.set_velocidad_animacion(_ataque_vel)
			pj.jugar(orden, true, 1.0, _ataque_desde)       # 5/12: el arquero empieza el clip por ARQUERO_CLIP_INICIO
			_ataque_desde = 0.0
		elif orden == Escudo3D.ROL_MANO_QUEMADA or orden == ROL_QUEMARSE:
			pj.set_velocidad_animacion(1.0)
			pj.jugar(orden, true)
			_t_anim = maxf(_t_anim, pj.duracion(orden) / ritmo())        # sin esto el aturdimiento lo pasaría a reposo en el fotograma siguiente
		else:
			pj.set_velocidad_animacion(1.0)
			pj.jugar(orden)
		if orden == "hit":
			_t_anim = maxf(_t_anim, 0.35 / ritmo())
	# Seguir el mismo blanco que la flecha, incluido el adelanto, hasta la fijación.
	if arquero and (_carga > 0.0 or (_ataque > 0.0 and _golpe_pendiente)):
		_encarar_tiro(_apunte_fijado if _apunte_es_fijo else _apunte_vivo())
	if _t_anim > 0.0:
		return
	if congelado > 0.0:
		pj.set_velocidad_animacion(0.0)          # congelado: se queda en la pose a propósito
		return
	if stun_timer > 0.0:
		# Aturdido: sin esto se quedaba en el último fotograma de attack/cast; pasa a reposo. 16/12: con clip de aturdido (Kimodo), se tambalea en bucle.
		pj.set_velocidad_animacion(1.0)
		pj.jugar(ROL_ATURDIDO if pj.duracion(ROL_ATURDIDO) > 0.0 else "idle")
		return
	pj.set_velocidad_animacion(1.0)
	if _salto != null and _salto.animar():         # 26/12: agazapado, en el aire y al caer, el loberno tiene sus clips
		return
	if _embestida != null and _embestida.animar():  # 27/12/2026: en la embestida corre (`run`), no persigue andando (`walk02`)
		return
	if _tactica != null and _tactica.animar():     # 27/12/2026: el brinco del arquero (reposo; el arco y el encoger-estirar los pone ArqueroTactica)
		return
	if _marcha != null and moviendo > 0:
		# 4/11: el animal elige clip y velocidad de reproducción para su avance real (sin patinar) y gira con velocidad angular máxima
		_marcha.animar_andar(_v_avance, _modo_marcha)
		if mirada.length() > 0.01:
			pj.mirar(_marcha.rumbo_vec(), 0.05)
		return
	if _jefe_elem != null and moviendo == 0 and _jefe_elem.deslizando():
		moviendo = 1                              # 2/12 (Pablo): el jefe remata el paso con inercia: el clip de andar sigue hasta que se para
	if elemental and moviendo == 1:
		# Pies resbalando: el clip `walk` (5,5 s) a velocidad 1 va más lento que el suelo. Se acelera lo justo.
		var dur: float = pj.duracion("walk")
		if dur > 0.0:
			var vel_real: float = VEL_PERSEGUIR * ELEM_VEL * vel_mult() * (ELEM_FURIA_VEL if enfurecido() else 1.0)
			pj.set_velocidad_animacion(clampf(vel_real * dur / ELEM_ZANCADA_WALK, 0.5, 2.5))
			if _jefe_elem != null:
				pj.set_velocidad_animacion(_jefe_elem.vel_anim(dur))      # 2/12 (Pablo): la del jefe sigue su velocidad real (inercia) y su zancada grande
	var clip_andar: String = "run" if moviendo == 2 else "walk"
	if es_goblin:
		# 11/12 · filtro de locomoción estable: se calcula el clip deseado como siempre, pero solo se cambia del que está puesto si se mantiene LOCO_CAMBIO_MIN s.
		var puesto: String = pj.animacion_actual
		var deseado: String = "idle"
		if moviendo > 0:
			# 28/10 · sin patinar: el clip va a lo que pide el suelo (u/s reales, con ritmo y estados) · duración / zancada medida (ZANCADA_GOBLIN). Sin ritmo extra: ya va incluido en `_v_avance`.
			# 11/12: histéresis walk↔run: se pasa a run por encima de umbral·1,08 y se vuelve a walk por debajo de umbral·0,92 (según el clip puesto).
			var corriendo: bool = puesto == "run"
			var umbral: float = umbral_correr() * (1.0 - LOCO_HISTERESIS if corriendo else 1.0 + LOCO_HISTERESIS)
			deseado = "run" if _v_avance > umbral and not arquero else "walk"     # 6/12 (Pablo): el arquero solo anda
			if escudo != null and is_instance_valid(escudo) and escudo.avanza_cubierto():
				deseado = "run"                              # 28/12: AVANZA CUBIERTO (Escudo3D): `_v_avance` es su paso natural de correr
			elif estado == "persigue" and pj.id == "goblin_warrior_chibi" and not GUERRERO_CORRE and not va_corriendo:      # 27/12: si corre, con su clip `run`
				deseado = "walk"                             # 30/12/2026 (Pablo: «el guerrero se desliza por el escenario»): `walk02` es un andar de ESPALDAS (zancada medida −0,386 por ciclo: los pies iban al revés que el cuerpo; `medir_patinaje_goblin`). Sigue a 0,31 u/s (`v_base("walk02")`), con el clip de andar hacia delante
			# 30/12/2026: el arquero que anda de espaldas (retrocede sin dejar de mirarla) usa su clip de retroceso. Se mira el último paso dado; sin paso este fotograma, se queda como estaba.
			if arquero and deseado == "walk" and pj.duracion("walk_back") > 0.0:
				var con_paso: bool = tick_marcha == Engine.get_physics_frames()
				if (con_paso and velocidad_marcha.normalized().dot(mirada) < -0.35) or (not con_paso and puesto == "walk_back"):
					deseado = "walk_back"
		if deseado == puesto or not LOCO_CLIPS.has(puesto) or (deseado == "run" and escudo != null and is_instance_valid(escudo) and escudo.avanza_cubierto()):   # (cubierto arranca ya: sin deslizarse en reposo)
			_loco_deseado = ""                               # sin cambio, o se viene de attack/hit/cast/empujado/aturdido (o de "": primer fotograma): entra al instante
			_t_loco = 0.0
		else:
			var espera: float = LOCO_ARRANQUE if puesto == "idle" else (LOCO_PARADA if deseado == "idle" else LOCO_CAMBIO_MIN)
			if deseado != _loco_deseado:
				_loco_deseado = deseado
				_t_loco = 0.0
			else:
				_t_loco += _dt_anim
			if _t_loco >= espera - 0.0001:
				_loco_deseado = ""
				_t_loco = 0.0
			else:
				deseado = puesto                             # se sigue con el confirmado mientras tanto
		clip_andar = deseado
		if deseado != "idle":
			var dur_c: float = pj.duracion(deseado)
			var zanc: float = zancada_goblin(deseado)
			if dur_c > 0.0 and zanc > 0.0:
				# parado (`moviendo` 0) y sosteniendo el clip de andar: `_v_avance` se queda con el valor del último paso, así que el clip baja a su mínimo hasta que pase LOCO_PARADA
				var v_clip: float = _v_avance if moviendo > 0 else 0.0
				pj.set_velocidad_animacion(clampf(v_clip * dur_c / zanc, CLIP_ANDAR_MIN, CLIP_ANDAR_MAX), false)
		pj.jugar(deseado)
	else:
		match moviendo:
			0:
				pj.jugar("idle")
			_:
				pj.jugar(clip_andar)
	if mirada.length() > 0.01 and (moviendo > 0 or estado == "persigue"):
		pj.mirar(_marcha.rumbo_vec() if _marcha != null else mirada, 0.05)

## 4/11 · cada fotograma tras la IA: el giro del cuerpo con velocidad angular máxima, la cabeza que sigue a la presa y el fin del ataque (retirada de la hiena).
func _actualizar_marcha(delta: float) -> void:
	if _ataque_visto > 0.0 and _ataque <= 0.0:
		_marcha.al_acabar_ataque()
	_ataque_visto = _ataque
	var presa: Vector3 = jugador.position if jugador != null and is_instance_valid(jugador) else position
	_marcha.actualizar(delta, self, mirada, presa, objetivo != null and not muerto, _v_avance if moviendo > 0 else 0.0)


## =====================================================================================================
##  Aspecto: tinte por material y barra de vida
## =====================================================================================================

func _color_destello(el: String) -> Color:
	if el == "piedra":
		return COLOR_FLASH_PIEDRA
	if el == "veneno":
		return Color(0.55, 0.9, 0.35)
	if el == "fuego" and elemental and ELEMENTAL_V2:
		return COLOR_FLASH_FUEGO_ELEM                 # ELEMENTAL V2: su punto débil se ve en rojo anaranjado puro (el naranja aclarado de los demás tiraba a amarillo claro)
	return (COLORES[el] as Color).lerp(Color.WHITE, 0.35) if COLORES.has(el) else Color.WHITE

## Qué toca pintar ahora: [color, energía], según el tiempo transcurrido del destello. Sin sensación, o sin elemento (golpe F): blanco de siempre.
func _destello_fase() -> Array:
	var blanco: Array = [Color.WHITE, 1.0]
	if not Sensacion3D.ACTIVA or _destello_el == "":
		return blanco
	if _destello_el == "piedra":
		return [COLOR_FLASH_PIEDRA, 1.0]
	if _destello_continuo:
		var cc: Color = _color_destello(_destello_el)
		return blanco if cc == Color.WHITE else [cc, ENERGIA_FLASH_CONTINUO]
	var fuego_elem: bool = _destello_el == "fuego" and elemental and ELEMENTAL_V2        # sin fase blanca: solo rojo/naranja
	if not COLORES.has(_destello_el) or (_destello_total - _destello < T_FLASH_BLANCO and not fuego_elem):
		return blanco
	var energia: float = ENERGIA_FLASH_DEBIL if _destello_debil else ENERGIA_FLASH
	if T_FLASH_FUNDIDO > 0.0 and _destello < T_FLASH_FUNDIDO:
		energia *= _destello / T_FLASH_FUNDIDO
	return [_color_destello(_destello_el), energia]

## Destello: albedo negro + emisión de `color` a `energia`, así la textura del modelo no se ve (el tinte ×2,2 de antes la dejaba asomar). Al apagarlo se devuelve la emisión que cada
## material tenía. Se llama cada fotograma desde _dibujar_estado; solo toca la emisión de los materiales cuando cambian el color o la energía (el albedo negro sí, porque
## _aplicar_tinte lo repinta cada fotograma).
func _destello_pintar(activo: bool, color: Color = Color.WHITE, energia: float = 1.0) -> void:
	if activo == _flash_blanco:
		if activo:
			var cambia: bool = not color.is_equal_approx(_flash_color) or not is_equal_approx(energia, _flash_energia)
			if cambia:
				_flash_color = color
				_flash_energia = energia
			for m in _materiales:
				var mat3: StandardMaterial3D = m as StandardMaterial3D
				if is_instance_valid(mat3):
					mat3.albedo_color = Color.BLACK    # _aplicar_tinte lo acaba de repintar con el tinte
					if cambia:
						mat3.emission = color
						mat3.emission_energy_multiplier = energia
		return
	_flash_blanco = activo
	if activo:
		_flash_color = color
		_flash_energia = energia
		_emision_previa.clear()
		for m in _materiales:
			var mat: StandardMaterial3D = m as StandardMaterial3D
			if not is_instance_valid(mat):
				_emision_previa.append(null)
				continue
			_emision_previa.append([mat.emission_enabled, mat.emission, mat.emission_energy_multiplier])
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = energia
			mat.albedo_color = Color.BLACK
	else:
		for i in range(_materiales.size()):
			var mat2: StandardMaterial3D = _materiales[i] as StandardMaterial3D
			if not is_instance_valid(mat2) or i >= _emision_previa.size() or _emision_previa[i] == null:
				continue
			var e: Array = _emision_previa[i]
			mat2.emission_enabled = bool(e[0])
			mat2.emission = e[1]
			mat2.emission_energy_multiplier = float(e[2])
		_emision_previa.clear()

func _aplicar_tinte(c: Color) -> void:
	for i in range(_materiales.size()):
		var m: StandardMaterial3D = _materiales[i]
		if is_instance_valid(m):
			var b: Color = _bases[i]
			m.albedo_color = Color(b.r * c.r, b.g * c.g, b.b * c.b, b.a)

func _actualizar_rastros(delta: float, ocultar: bool) -> void:
	_raices_pies = FeedbackReaccion3D.atadura(self, _raices_pies, 0.0 if ocultar else enraizado, delta)
	_burbujas = FeedbackReaccion3D.rastro(self, _burbujas, FeedbackReaccion3D.Rastro.VENENO, 0.0 if ocultar else envenenado, delta)
	_derrape = FeedbackReaccion3D.rastro(self, _derrape, FeedbackReaccion3D.Rastro.PATINA, 0.0 if ocultar else patina, delta, _dir_patina)

func _dibujar_estado(delta: float) -> void:
	var c: Color = tinte
	if congelado > 0.0:
		c = c.lerp(Color(0.6, 0.9, 1.4), 0.7)
	elif quemando > 0.0:
		# Con la envoltura de ArdiendoToy el cuerpo ya brilla solo: el tinte pasa a un rojo-naranja más oscuro (el de antes, melocotón claro, lavaba la capa de llamas y tiraba a pálido)
		c = c.lerp(TINTE_ARDIENDO if ArdiendoToy.envuelve(self) else Color(1.5, 0.7, 0.4), 0.5 + 0.3 * sin(Time.get_ticks_msec() * 0.02))
	elif mojado > 0.0:
		c = c.lerp(Color(0.6, 0.75, 1.2), 0.45)
	if _jefe_elem != null and _jefe_elem.fase == 3 and not is_instance_valid(_jefe_elem.corteza):
		c = c.lerp(Color(0.74 + 0.14 * sin(Time.get_ticks_msec() * 0.005), 0.24, 0.10), 0.72)
	elif _t_conjuro > 0.0:
		c = c.lerp(Color(0.8, 1.55, 0.85), 0.35 + 0.15 * sin(Time.get_ticks_msec() * 0.012))
	_aplicar_tinte(c)
	if _destello > 0.0:
		var fase: Array = _destello_fase()
		_destello_pintar(true, fase[0], float(fase[1]))
	else:
		_destello_pintar(false)

	var fr: float = clampf(health / vida_max, 0.0, 1.0)
	_barra_destello = maxf(0.0, _barra_destello - delta)
	_perdida_espera = maxf(0.0, _perdida_espera - delta)
	if fr >= _vida_mostrada:
		_vida_mostrada = fr                                   # curarse: sin trozo blanco
	elif _perdida_espera <= 0.0:
		_vida_mostrada = lerpf(_vida_mostrada, fr, clampf(8.0 * delta, 0.0, 1.0))
	_poner_barra(_barra_vida, fr)
	_poner_barra(_barra_perdida, _vida_mostrada)
	(_barra_vida.material_override as StandardMaterial3D).albedo_color = Color.WHITE if _barra_destello > 0.0 else \
		(Color(0.35, 0.9, 0.4) if fr > 0.5 else (Color(1.0, 0.8, 0.25) if fr > 0.25 else Color(1.0, 0.3, 0.25)))
	# Con la vida llena la barra no se ve (solo el rombo de su debilidad); aparece con el primer daño. El elemental ya las tiene ocultas.
	# 1/12: el goblin asesino oculto (AsesinoSigilo) no enseña barra, rombo, nombre ni iconos: lo delatarían.
	var oculto_sigilo: bool = _sigilo != null and _sigilo.oculto() and not muerto
	if stun_timer <= 0.0:
		_aturdido_por_rayo = false
	if enraizado > 0.0 or envenenado > 0.0 or patina > 0.0 or _raices_pies != null or _burbujas != null or _derrape != null:
		_actualizar_rastros(delta, oculto_sigilo or muerto)
	if cegado > 0.0 or _velo_ojos != null:
		_velo_ojos = FeedbackReaccion3D.ceguera(self, _velo_ojos, altura, _salto_y, 0.0 if oculto_sigilo or muerto else cegado, delta)
	if stun_timer > 0.0 or _mareo != null:
		var alto_mareo := altura + (0.63 if health < vida_max or _barra_t > 0.0 else 0.32)
		_mareo = FeedbackReaccion3D.mareo(self, _mareo, alto_mareo + _salto_y, 0.0 if oculto_sigilo or muerto else stun_timer, delta)
	if not elemental and not muerto:
		var ver: bool = (fr < 0.999 or _barra_destello > 0.0) and not oculto_sigilo
		for n in [_barra_fondo, _barra_perdida, _barra_vida]:
			(n as Node3D).visible = ver
	if _sigilo != null:
		_marca_debil.visible = not oculto_sigilo
	if _salto != null:
		# La información de combate no debe tapar al loberno durante el vuelo.
		var y_barra := altura + ALTO_BARRA_EXTRA + _salto_y
		for pieza in [_barra_fondo, _barra_vida, _barra_perdida, _marca_debil]:
			pieza.position.y = y_barra
		_nombre_etiqueta.position.y = y_barra + 0.14
		for icono in _iconos_estado:
			icono.letra.position.y = y_barra - ICONO_BAJADA
			icono.barra.position.y = y_barra - ICONO_BAJADA - 0.1
	_nombre_etiqueta.visible = _barra_t > 0.0 and not elemental and not oculto_sigilo
	_actualizar_iconos_estado(not elemental and (fr < 0.999 or _barra_destello > 0.0) and not oculto_sigilo)
	if elemental:
		_actualizar_barra_jefe(fr)

func _poner_barra(mi: MeshInstance3D, fr: float) -> void:
	var q: QuadMesh = mi.mesh as QuadMesh
	var ancho: float = maxf(ANCHO_BARRA * fr, 0.0001)
	q.size = Vector2(ancho, ALTO_BARRA * (0.66 if mi != _barra_fondo else 1.0))
	q.center_offset = Vector3(-ANCHO_BARRA * 0.5 + ancho * 0.5, 0.0, 0.0)

func _construir_barra() -> void:
	var alto: float = altura + ALTO_BARRA_EXTRA
	_barra_fondo = _quad(Color(0, 0, 0, 0.8), 0, alto)
	_barra_perdida = _quad(Color(1, 1, 1, 0.55), 1, alto)
	_barra_vida = _quad(Color(0.35, 0.9, 0.4), 2, alto)
	_barra_fondo.mesh = _quad_mesh()
	var q: QuadMesh = _barra_fondo.mesh as QuadMesh
	q.size = Vector2(ANCHO_BARRA + 0.04, ALTO_BARRA + 0.03)
	q.center_offset = Vector3.ZERO
	_marca_debil = Label3D.new()
	_marca_debil.text = "◆"
	_marca_debil.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marca_debil.no_depth_test = true
	_marca_debil.pixel_size = 0.004
	_marca_debil.font_size = 40
	_marca_debil.outline_size = 8
	_marca_debil.modulate = COLORES.get(debil, Color.WHITE)
	_marca_debil.position = Vector3(ANCHO_BARRA * 0.5 + 0.13, alto, 0.0)
	add_child(_marca_debil)
	_nombre_etiqueta = Label3D.new()
	_nombre_etiqueta.text = "Loberno" if pj != null and pj.id == "loberno" and nombre == "Goblin guerrero" else nombre
	_nombre_etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nombre_etiqueta.no_depth_test = true
	_nombre_etiqueta.pixel_size = 0.0035
	_nombre_etiqueta.font_size = 36
	_nombre_etiqueta.outline_size = 8
	_nombre_etiqueta.position = Vector3(0.0, alto + 0.14, 0.0)
	_nombre_etiqueta.visible = false
	add_child(_nombre_etiqueta)
	_construir_iconos_estado(alto)

## B2: los huecos de los iconos (letra + barra de tiempo), ocultos, bajo la barra de vida.
func _construir_iconos_estado(alto: float) -> void:
	_iconos_estado.clear()
	for i in range(MAX_ICONOS_ESTADO):
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.pixel_size = 0.0035
		l.font_size = ICONO_TAM_FUENTE
		l.outline_size = 10
		l.visible = false
		l.position = Vector3(0.0, alto - ICONO_BAJADA, 0.0)
		add_child(l)
		var b := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(ICONO_BARRA_ANCHO, 0.025)
		b.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.no_depth_test = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.render_priority = 3
		b.material_override = m
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		b.position = Vector3(0.0, alto - ICONO_BAJADA - 0.1, 0.0)
		add_child(b)
		_iconos_estado.append({"letra": l, "barra": b, "id": ""})

## B2: los estados activos, en el orden de ICONOS_ESTADO, con su fracción de tiempo restante (0..1). Solo lee. Lo usan el dibujo y las pruebas.
func estados_activos() -> Array:
	var r: Array = []
	for d in ICONOS_ESTADO:
		var t: float = float(get(String(d["var"])))
		var id: String = String(d["id"])
		if t > 0.0:
			_estado_visto_max[id] = maxf(float(_estado_visto_max.get(id, 0.0)), t)
			r.append({"id": id, "tiempo": t, "fraccion": clampf(t / maxf(float(_estado_visto_max[id]), 0.001), 0.0, 1.0), "icono": d})
		else:
			_estado_visto_max.erase(id)
	return r

## B2: pinta los iconos. `barra_visible`: ¿se ve la barra de vida? (con ICONOS_ESTADO_SIEMPRE = false solo entonces).
func _actualizar_iconos_estado(barra_visible: bool) -> void:
	if _iconos_estado.is_empty():
		return
	var activos: Array = estados_activos() if (not muerto and not elemental and (ICONOS_ESTADO_SIEMPRE or barra_visible)) else []
	# El reloj de aturdimiento también se usa para los golpes físicos. Solo el rayo lleva la E.
	if not _aturdido_por_rayo and not activos.is_empty() and activos.back()["id"] == "electrificado":
		activos.pop_back()
	var n: int = mini(activos.size(), MAX_ICONOS_ESTADO)
	for i in range(_iconos_estado.size()):
		var h: Dictionary = _iconos_estado[i]
		var l: Label3D = h["letra"]
		var b: MeshInstance3D = h["barra"]
		if i >= n:
			l.visible = false
			b.visible = false
			h["id"] = ""
			continue
		var a: Dictionary = activos[i]
		var d: Dictionary = a["icono"]
		var x: float = (float(i) - float(n - 1) * 0.5) * ICONO_SEPARACION
		var col: Color = d["color"]
		l.text = String(d["simbolo"] if ICONOS_CON_SIMBOLOS else d["letra"])
		l.modulate = col
		l.outline_modulate = Color(0.05, 0.05, 0.08, 1.0)
		l.position.x = x
		l.visible = true
		var fr: float = float(a["fraccion"])
		var q: QuadMesh = b.mesh as QuadMesh
		q.size = Vector2(maxf(ICONO_BARRA_ANCHO * fr, 0.002), 0.025)
		q.center_offset = Vector3(-ICONO_BARRA_ANCHO * 0.5 + q.size.x * 0.5, 0.0, 0.0)
		(b.material_override as StandardMaterial3D).albedo_color = col
		b.position.x = x
		b.visible = true
		h["id"] = String(a["id"])

## Los ids de los iconos que se ven AHORA (las pruebas).
func iconos_estado_visibles() -> Array:
	var r: Array = []
	for h in _iconos_estado:
		if (h["letra"] as Label3D).visible:
			r.append(String(h["id"]))
	return r

func _quad_mesh() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(ANCHO_BARRA, ALTO_BARRA)
	return q

func _quad(color: Color, prioridad: int, alto: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _quad_mesh()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.render_priority = prioridad
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, alto, 0)
	add_child(mi)
	return mi


## =====================================================================================================
##  ELEMENTAL DE BOSQUE (8/10): usa el mismo cuerpo que un goblin (barra, efectos, empuje) con reglas propias.
##  Por qué aquí y no en un archivo nuevo: comparte con Combate3D todo el combate (daño, ataque bloqueante, muerte, botín); un
##  archivo aparte habría duplicado esa lógica o obligado a abrir Combate3D a herencia.
## =====================================================================================================

func _actualizar_barra_jefe(fr: float) -> void:
	if _jefe_capa == null:
		return
	_jefe_capa.visible = not muerto and (objetivo != null or _barra_t > 0.0)
	_jefe_relleno.size.x = 594.0 * fr
	_jefe_perdida.size.x = 594.0 * _vida_mostrada



## =====================================================================================================
##  Muerte y botín
## =====================================================================================================

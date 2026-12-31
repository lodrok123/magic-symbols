# Lanzador3D, capa 10 de 10: apuntado: modo lanzar, marcadores, previsualización, páginas y buffer.
extends "res://magia/lanzador/lanzador_haz.gd"

## Todas las comprobaciones de `cast_page` (recarga, tinta, altura, glifos sin uso…) y, si pasan, deja la página lista en `_preparado`. Devuelve false si se negó
## (con su aviso). No toca el tiempo ni la jugadora: de ahí cuelgan los dos modos, el de siempre (`cast_page`) y el rápido (`pulsar_pagina`).
func _preparar_pagina(indice: int, rapida: bool = false) -> bool:
	if indice < 0 or indice >= Repertoire.pages_available(PAGES):
		return false
	if modo_lanzar:
		_cancelar_modo()
	if jugador != null and not bool(jugador.call("puede_lanzar")):
		_negar(indice, "Ahora no puedes lanzar")      # 7/12 (gamefeel tanda 2): un sonido y el motivo en el aviso
		return false

	var de_combate: bool = rapida and indice < fichas_combate.size()
	var ficha: Dictionary = fichas_combate[indice] if de_combate else pages[indice]
	var element_data: RuneData = rune_database.get(ficha["element"])
	var componentes: Array = ficha["components"]
	if element_data == null:
		_negar(indice, "La página %d no tiene elemento" % (indice + 1))      # 7/12 (gamefeel tanda 2): antes mudo
		return false
	# 5/12 · ATRIL (`permite=`): un sello que la sala no permite se rechaza AQUÍ, antes de apuntar y de cobrar tinta (el cobro es en `lanzar_ahora`).
	var no_permitido: String = AtrilPrestamo3D.sello_no_permitido(self, ficha)
	if no_permitido != "":
		var aviso_atril: String = AtrilPrestamo3D.texto_permite(self)
		_negar(indice, aviso_atril, AtrilPrestamo3D.COLOR_AVISO)      # 7/12 (gamefeel tanda 2): mismo camino de rechazo
		PlayLog.event("atril_bloquea", {"pagina": indice + 1, "sello": no_permitido})
		return false
	if not Repertoire.element_active(_gesture_name_of(ficha["element"])):
		_negar(indice, "Ese elemento ya no está activo")      # 7/12 (gamefeel tanda 2): antes mudo
		return false
	# LIBRO AVANZADO (6/11/2026): la pareja de sellos se resuelve ANTES de construir el hechizo. Opuestos: no se lanza, no se cobra tinta (el cobro es al soltar,
	# `lanzar_ahora`, y de aquí no se pasa) y se avisa por el mismo canal que «Aún sin uso». Pareja fuera de la tabla: se lanza el sello 1 y se avisa «Sin reacción».
	# Con un solo sello (o en el libro de siempre) `rune_de_ficha` devuelve el de siempre y esto no hace nada.
	var pareja: Dictionary = rune_de_ficha(ficha)
	if es_avanzado() and int(ficha.get("element2", Runes.Type.NONE)) != Runes.Type.NONE \
			and not Repertoire.element_active(_gesture_name_of(ficha["element2"])):
		_negar(indice, "Ese elemento ya no está activo")      # 7/12 (gamefeel tanda 2): antes mudo
		return false
	if String(pareja["estado"]) == CombosSellos.SE_ANULAN:
		_negar(indice, "Se anulan")      # 7/12 (gamefeel tanda 2): un sonido y el motivo en el aviso
		PlayLog.event("cast_anulado", {"pagina": indice + 1, "sellos": [String(CombosSellos.de_ficha(ficha)["a"]), String(CombosSellos.de_ficha(ficha)["b"])]})
		return false
	if String(pareja["estado"]) == CombosSellos.REACCION:
		element_data = pareja["rune"]
	# 7/12/2026 (Pablo, D02): fuego o agua SIN glifos ya no se rechazan: salen como TOQUE BÁSICO (`Hechizo.como_toque`, en `receta_de_ficha`). La tierra sola tenía lo suyo (la losa); los demás elementos
	# (y una reacción de dos sellos, p. ej. magma) siguen pidiendo algún glifo, como antes.
	if componentes.is_empty() and Objetos.elemento_de(element_data) != "tierra" and not Hechizo.es_toque_de(Objetos.elemento_de(element_data), 0):
		_negar(indice, "A la página %d le falta algún glifo" % (indice + 1))      # 7/12 (gamefeel tanda 2): antes mudo
		return false
	if cooldown_left[indice] > 0.0:
		_negar(indice, "Recargando (%.1f s)" % cooldown_left[indice], COLOR_AVISO_RECARGA)      # 7/12 (gamefeel tanda 2): un sonido, motivo en ámbar
		PlayLog.event("cast_bloqueado", {"pagina": indice + 1, "queda": snappedf(cooldown_left[indice], 0.1)})
		return false

	# UNA RECETA POR PÁGINA: los glifos de todos los sectores se funden en un solo hechizo (H7: `receta_de_ficha`, la misma fusión que usa el libro para avisar antes de lanzar).
	# H1 (29/10): el `Hechizo` de la página se construye UNA vez, aquí (con el pigmento de daño del elemento, E1: único sitio donde se aplica); `en_punto`, el rechazo de construcción, la altura,
	# el coste, la recarga, la previsión y el disparo leen este (`hechizo_de` lo copia).
	var montada: Dictionary = receta_de_ficha(ficha, element_data, tinta)
	var receta: Receta3D = montada["receta"]
	var calidad: float = float(montada["calidad"])
	var glifos_pagina: Array = montada["glifos"]
	for s in glifos_pagina:
		if not Repertoire.sigil_active(Sigils.repertorio_de(s)) and not (de_combate and s == "posicion"):
			_negar(indice, "Un glifo de la página ya no está activo")      # 7/12 (gamefeel tanda 2): antes mudo
			return false
	if String(pareja["estado"]) == CombosSellos.SIN_REACCION:
		_negar(indice, "Sin reacción", COLOR_AVISO_NO, AVISO_BORDE, false)      # los dos sellos no reaccionan: sale el sello 1; si luego hay otro aviso (glifo sin uso...) pisa a este. 7/12: ahora también se ve (sin sonido de fallo: sí se lanza)
	var hechizo: Hechizo = montada["hechizo"]
	if hechizo == null:
		_negar(indice, "La página %d no se puede lanzar" % (indice + 1))      # 7/12 (gamefeel tanda 2): antes mudo
		return false
	var geo_h: Dictionary = hechizo.geo()
	# 8.6: el tope de altura combinado. Si lo supera, se avisa y NO se lanza (no se recorta en silencio).
	# R2: el tope de pisar depende del ESTADO del elemento (un sólido más alto de lo que se sube no se lanza).
	var aviso_v2: String = aviso_altura(hechizo, element_data)
	if aviso_v2 != "":
		_negar(indice, aviso_v2)      # 7/12 (gamefeel tanda 2): un sonido y el motivo en el aviso
		PlayLog.event("cast_rechazado_altura", {"pagina": indice + 1, "y_tope": int(geo_h["y_tope"]), "glifos": glifos_pagina.duplicate()})
		return false
	# R3: los glifos aparcados (retardo, atracción, espejo, amplificar) no rompen nada: se dibujan, se avisa y no hacen nada.
	var aviso_uso: String = aviso_sin_uso(receta.ignorados)
	if aviso_uso != "":
		_negar(indice, aviso_uso, COLOR_AVISO_NO, AVISO_BORDE, false)      # 7/12 (gamefeel tanda 2): informa en el aviso de la demo (se lanza igual: sin sonido de fallo)
		PlayLog.event("glifo_sin_uso", {"pagina": indice + 1, "glifos": Array(receta.ignorados)})

	# TINTA (15/10): se comprueba aquí, antes de apuntar, para no ralentizar el tiempo y luego negarte el lanzamiento. Se COBRA al soltar
	# (`lanzar_ahora`): si cancelas el apuntado no pierdes nada.
	var aviso_ink: String = aviso_tinta(hechizo, element_data, tinta)
	if aviso_ink != "":
		_negar(indice, aviso_ink, COLOR_AVISO_TINTA, COLOR_BORDE_TINTA)      # 7/12 (gamefeel tanda 2): un sonido; el motivo en azul tinta
		PlayLog.event("cast_sin_tinta", {"pagina": indice + 1, "forma": receta.forma(), "coste": snappedf(tinta_prevista(hechizo, element_data, tinta), 0.1), "hay": snappedf(tinta.actual, 0.1)})
		return false

	_preparado = {"indice": indice, "receta": receta, "rune": element_data, "calidad": calidad,
		"glifos": glifos_pagina.duplicate(),
		"elemento_nombre": String(pareja["id"]) if String(pareja["id"]) != "" else _gesture_name_of(ficha["element"]),      # el derivado («magma») si la pareja reacciona
		"hechizo": hechizo, "en_punto": hechizo.en_punto}      # 18/10: «nace donde apuntas» (cast on point); lo pide un glifo (la barrera)
	return true

## 27/10 · A1 LANZAMIENTO RÁPIDO (docs/PROPUESTA_COMBATE.md §1.1). Las teclas 1/2/3 con el libro cerrado: al PULSAR la página entra en un modo de apuntar corto (`TIEMPO_PAGINA`,
## sin bloquear a la jugadora: anda mientras apunta) con los mismos marcadores y la misma previsualización de siempre, pegados al ratón; al SOLTAR esa misma tecla (`soltar_pagina`)
## lanza hacia donde está el ratón; clic derecho o Esc cancelan sin cobrar y soltar después ya no hace nada. Un toque corto lanza igual. Mientras dura, otra página se ignora.
## Con `lanzamiento_inteligente` pulsar lanza al instante hacia el ratón, sin indicador. Si la página no se puede lanzar (recarga, tinta…) avisa y no entra en nada.
func pulsar_pagina(indice: int) -> void:
	# 31/12: la puerta de TODO lo que lanza la jugadora con las teclas (rápido, toque, haz, losa, pulsación guardada).
	if sin_hechizos():
		return
	# 20/12 (F5) · LA LOSA QUE TE LLEVA: pulsar otra vez la página del tramo recién lanzado monta a la jugadora en una losa (ver `montar_losa`).
	if not _losa_ventana.is_empty() and not modo_lanzar and indice == int(_losa_ventana["pagina"]) and montar_losa():
		return
	# 10/12 · HAZ SOSTENIDO: mientras el haz de ESTA página se ve, pulsarla otra vez no apunta: lo sostiene. Con otra página, o sosteniendo, se ignora.
	if not _haz_sost.is_empty() and not modo_lanzar:
		if bool(_haz_sost["activo"]):
			return
		if indice == int(_haz_sost["pagina"]) and _empezar_haz_sostenido():
			if Hechizo.HAZ_MANTENIDO:
				_sujetar_tecla(indice)           # 28/12: por si el evento de soltar no llega (`_vigilar_tecla_sujeta`)
			return
	if modo_lanzar and _rapido:
		return                                   # ya hay una página en la mano: la otra tecla se ignora hasta soltar o cancelar
	# Gamefeel (28/10): pulsada mientras rueda, golpea o encaja un golpe, se GUARDA `BUFFER_PULSACION` s y entra en cuanto puede (si suelta antes, lanza al entrar).
	if jugador != null and not bool(jugador.call("puede_lanzar")) and jugador.has_method("ocupada_un_momento") and bool(jugador.call("ocupada_un_momento")):
		_buffer_pagina = indice
		_buffer_t = BUFFER_PULSACION
		_buffer_t0 = BUFFER_PULSACION
		_buffer_soltada = false
		return
	# 6/12 (tanda 1): recarga a punto de acabar → se guarda hasta que acabe (más un margen) en vez de negarla.
	if indice >= 0 and indice < cooldown_left.size() and cooldown_left[indice] > 0.0 and cooldown_left[indice] <= BUFFER_RECARGA:
		_buffer_pagina = indice
		_buffer_t = cooldown_left[indice] / maxf(Engine.time_scale, 0.05) + BUFFER_PULSACION      # s reales
		_buffer_t0 = _buffer_t
		_buffer_soltada = false
		return
	if not _preparar_pagina(indice, true):
		return
	# 9/12 (cast fase A): pulsar otra página corta el cierre del lanzamiento anterior si ya se puede (el libro se cierra y esta página entra a apuntar: la pulsación no se pierde).
	if jugador != null and jugador.has_method("pulsacion_lanzar"):
		jugador.call("pulsacion_lanzar")
	_sujetar_tecla(indice if _es_pagina_de_haz(_preparado) else -1)      # 28/12: antes de apuntar (la guía lo dice)
	if lanzamiento_inteligente and indice >= fichas_combate.size():
		_lanzar_al_instante()
		return
	_entrar_modo_lanzar(true, indice)

## La pulsación guardada: en cuanto la jugadora puede, entra (y si ya la soltó, lanza); pasados BUFFER_PULSACION s, se niega como siempre.
func _atender_buffer(delta: float) -> void:
	if _buffer_pagina < 0:
		return
	var p: int = _buffer_pagina
	var recargada: bool = p >= cooldown_left.size() or cooldown_left[p] <= 0.0      # 6/12: guardada por recarga, espera también a que acabe
	if jugador != null and bool(jugador.call("puede_lanzar")) and recargada:
		var soltada: bool = _buffer_soltada
		_buffer_pagina = -1
		PlayLog.event("pulsacion_guardada", {"pagina": p + 1, "espera": snappedf(_buffer_t0 - _buffer_t, 0.01)})
		pulsar_pagina(p)
		if soltada:
			soltar_pagina(p)
		return
	_buffer_t -= delta / maxf(Engine.time_scale, 0.05)       # s reales: la ventana no se alarga en cámara lenta
	if _buffer_t <= 0.0:
		_buffer_pagina = -1
		_preparar_pagina(p)                                  # se niega con su aviso de siempre («Ahora no puedes lanzar»)

## Suelta la tecla de página: si es la que está apuntando en modo rápido, lanza. Si el modo ya se canceló (clic derecho, Esc, tinta…) o es otra página, no hace nada.
func soltar_pagina(indice: int) -> void:
	if indice == _tecla_sujeta:
		_sujetar_tecla(-1)
	if not _haz_sost.is_empty() and bool(_haz_sost["activo"]):
		if indice == int(_haz_sost["pagina"]):
			_terminar_haz_sostenido("suelta")        # 10/12 · HAZ SOSTENIDO: soltar la tecla corta el haz
		return
	if indice == _buffer_pagina:
		_buffer_soltada = true                   # se soltó mientras esperaba: al entrar, lanza en el acto (un toque corto)
		return
	if not (modo_lanzar and _rapido and indice == _pagina_rapida):
		return
	_actualizar_raton_rapido()
	_soltar()

## El lanzamiento inteligente: sin modo ni indicador, de la jugadora hacia el ratón (o del punto del ratón recortado, si el hechizo nace donde apuntas), con el conjuro de siempre.
func _lanzar_al_instante() -> void:
	_fijado = false
	_actualizar_raton_rapido()
	var origen: Vector3 = _origen_vivo
	var dir: Vector3 = _direccion_actual()
	var datos: Dictionary = _preparado
	_preparado = {}
	if Hechizo.HAZ_MANTENIDO:
		datos["haz_sostenible"] = true            # 28/12: también sin modo de apuntar, mantener la tecla sostiene
	if lanzar_ahora(datos, origen, dir, true):
		PlayLog.event("lanzamiento_inteligente", {"pagina": int(datos["indice"]) + 1})
	else:
		_sujetar_tecla(-1)

## 28/12 · HAZ MANTENIDO: apunta (o quita, con −1) la página cuya tecla sigue sujeta.
func _sujetar_tecla(indice: int) -> void:
	_tecla_sujeta = indice
	_tecla_vista = false

## ¿Lo preparado es un chorro de los que se sostienen? Solo con `Hechizo.HAZ_MANTENIDO`: con él apagado nada cambia.
func _es_pagina_de_haz(datos: Dictionary) -> bool:
	if not Hechizo.HAZ_MANTENIDO or datos.is_empty():
		return false
	var h: Hechizo = hechizo_de(datos)
	return h != null and _con_cambios(h).haz

## Cada fotograma: morir suelta la tecla, y también se suelta si la acción ya no está pulsada y el evento de soltar se lo quedó otro (guardia alzada, bolsa abierta, ventana sin foco).
func _vigilar_tecla_sujeta() -> void:
	if _tecla_sujeta < 0:
		return
	if jugador != null and bool(jugador.get("muerto")):
		_sujetar_tecla(-1)
		return
	var accion: String = "pagina_%d" % (posmod(_tecla_sujeta, TECLAS_PAGINA) + 1)      # 29/12: `_tecla_sujeta` es la PÁGINA; su tecla es la del capítulo
	if not InputMap.has_action(accion):
		return
	if Input.is_action_pressed(accion):
		_tecla_vista = true
	elif _tecla_vista:
		soltar_pagina(_tecla_sujeta)

func _actualizar_raton_rapido() -> void:
	var vp: Viewport = get_viewport()
	if vp != null and jugador != null:
		var pos: Vector2 = vp.get_mouse_position()
		if puntero_externo.is_valid():
			var v: Variant = puntero_externo.call()
			if v is Vector2:
				pos = v
		_actualizar_puntero(pos)

## 15/10 (Fase 13.10, escenarios) · Lanza la página SIN el modo de apuntar: lo que hacen `cast_page` y luego soltar el botón, pero con
## el origen y la dirección dados. Existe para los escenarios de `herramientas/` (que no tienen ratón ni cámara que apunte) y para
## cualquier mando futuro que no apunte con el puntero. Devuelve false si `cast_page` se negó (recarga, sin glifos, altura de más…).
## Por qué aquí y no en la prueba: salir del modo toca estado privado (`_preparado`, el tiempo ralentizado) que no debe manejar de fuera.
## `con_conjuro` (false por defecto: los escenarios existentes esperan el hechizo al instante) pasa por la secuencia del conjuro.
func lanzar_pagina_ya(indice: int, origen: Vector3, dir: Vector3, con_conjuro: bool = false) -> bool:
	cast_page(indice)
	if not modo_lanzar:
		return false
	var datos: Dictionary = _preparado
	_salir_modo(true)
	_preparado = {}
	return lanzar_ahora(datos, origen, dir, con_conjuro)

## `rapido` (A1): el modo de las teclas 1/2/3 — tiempo a `TIEMPO_PAGINA`, la jugadora NO se bloquea (anda a paso normal) y se lanza al soltar la tecla de `pagina`.
func _entrar_modo_lanzar(rapido: bool = false, pagina: int = -1) -> void:
	modo_lanzar = true
	_rapido = rapido
	_pagina_rapida = pagina
	_fijado = false
	t_mantener = 0.0                              # C1: la sobrecarga cuenta desde que entra el modo rápido
	_ms_modo = Time.get_ticks_msec()
	_ts_antes = Engine.time_scale
	var tiempo: float = TIEMPO_PAGINA if rapido else RALENTIZADO
	Engine.time_scale = tiempo
	if TiempoBruja.activa():
		# C4: dentro del tiempo bruja manda él (0,3) y ella ya va compensada: el clip de apuntar va a su paso, sin la compensación propia del modo. Al acabar se vuelve a
		# `escala_de_tiempo()`; y al salir del modo, a 1.
		_ts_antes = 1.0
		Engine.time_scale = TiempoBruja.ESCALA
		tiempo = 1.0
	var rune: RuneData = _preparado["rune"]
	var forma: String = (_preparado["receta"] as Receta3D).forma()
	if jugador != null:
		if rapido:
			jugador.call("apuntar_en_marcha", true)
		else:
			jugador.call("bloquear", true)
		jugador.call("apuntar_lanzar", Objetos.elemento_de(rune), (_preparado["receta"] as Receta3D).forma_vfx(), tiempo,
			usa_conjuro_ual(_preparado["receta"] as Receta3D, Objetos.elemento_de(rune)), String(gesto_de(_preparado["receta"] as Receta3D, rune)["punto"]))
	_crear_marcadores(rune.color)
	Sensacion3D.carga(self, Objetos.elemento_de(rune))     # gamefeel lote 4: el aro que se cierra en la mano y el zumbido que sube
	if rapido:
		_actualizar_raton_rapido()                # ya desde el primer fotograma: un toque corto lanza hacia el ratón de ahora
		_pintar_marcadores()
	if _guia != null:
		_guia.text = ("Suelta [%s] para lanzar · clic derecho o Esc cancela" % texto_tecla_de_pagina(pagina)) if rapido \
			else "Apunta con el ratón · arrastra para dirigir · suelta para lanzar · clic derecho o Esc cancela"
		if rapido and pagina == _tecla_sujeta:
			_guia.text = "Mantén [%s] para sostener el chorro · clic derecho o Esc cancela" % texto_tecla_de_pagina(pagina)
		_guia.visible = true
	modo_cambiado.emit(true)
	PlayLog.event("modo_lanzar", {"pagina": int(_preparado["indice"]) + 1, "forma": forma, "rapido": rapido})

## `lanzando` true = se sale para LANZAR (el libro se queda en la mano hasta que acabe el lanzamiento, T-CP1); false = se cancela (el libro vuelve al cinto).
func _salir_modo(lanzando: bool = false) -> void:
	var era_rapido: bool = _rapido
	modo_lanzar = false
	_rapido = false
	_pagina_rapida = -1
	_fijado = false
	Sensacion3D.carga_fin(self)                   # gamefeel lote 4: el aro se abre y se apaga
	Engine.time_scale = TiempoBruja.ESCALA if TiempoBruja.activa() else (1.0 if _ts_antes <= 0.0 else _ts_antes)
	if _guia != null:
		_guia.visible = false
	for m in [_marca_origen, _marca_flecha, _marca_alcance, _marca_radio_minimo]:
		if m != null and is_instance_valid(m):
			(m as Node).queue_free()
	_quitar_casillas_posicion()
	_marca_origen = null
	_marca_flecha = null
	_marca_alcance = null
	_marca_radio_minimo = null
	if _vista_reaccion != null and is_instance_valid(_vista_reaccion):
		_vista_reaccion.queue_free()
	_vista_reaccion = null
	if _apuntado != null and is_instance_valid(_apuntado):
		_apuntado.queue_free()
	_apuntado = null
	t_mantener = 0.0
	if _page_hud != null and is_instance_valid(_page_hud) and _page_hud.has_method("sobrecarga"):
		_page_hud.call("sobrecarga", -1)          # C1: el arco de la página se apaga al soltar o cancelar
	_poner_cursor(Color.WHITE, false, false)
	for m in _prev_casillas:
		if is_instance_valid(m):
			(m as Node).queue_free()
	_prev_casillas.clear()
	if jugador != null:
		if era_rapido:
			jugador.call("apuntar_en_marcha", false)      # A1: no se la bloqueó al entrar, así que no se «desbloquea» (otra cosa pudo bloquearla entretanto)
		else:
			jugador.call("bloquear", false)
		jugador.call("terminar_apuntar", lanzando)
	modo_cambiado.emit(false)

func _cancelar_modo() -> void:
	if not modo_lanzar:
		return
	_salir_modo()
	_preparado = {}
	_sujetar_tecla(-1)                            # 28/12: cancelado, no sale nada aunque la tecla siga pulsada
	PlayLog.event("modo_lanzar_cancelado")

## Rayo cámara → plano del suelo (a la altura de los pies del jugador).
func punto_en_suelo(pos_pantalla: Vector2) -> Vector3:
	if camara == null or jugador == null:
		return Vector3.ZERO
	var o: Vector3 = camara.project_ray_origin(pos_pantalla)
	var d: Vector3 = camara.project_ray_normal(pos_pantalla)
	var y: float = float(jugador.call("y_pies_actual"))
	var hechizo: Hechizo = _preparado.get("hechizo") as Hechizo
	if hechizo != null and hechizo.glifos.has("posicion"):
		y = y_pies(celda_de((jugador as Node3D).position))
	if absf(d.y) < 0.0001:
		return Vector3(o.x, y, o.z)
	var t: float = (y - o.y) / d.y
	return o + d * t

func _actualizar_puntero(pos_pantalla: Vector2) -> void:
	_punto_vivo = punto_en_suelo(pos_pantalla)
	_calcular_origen_vivo()

## De dónde nace lo que se lanza, según el punto apuntado (`_punto_vivo`). Aparte de `_actualizar_puntero` para poder probarlo sin cámara.
func _calcular_origen_vivo() -> void:
	var yo: Vector3 = (jugador as Node3D).position
	var hacia: Vector3 = _punto_vivo - yo
	hacia.y = 0.0
	# 5.1: el ratón da SOLO la dirección; todo nace en el jugador (lanzar lejos trivializaba el puzle).
	# 18/10: salvo un hechizo con `en_punto` (la barrera): nace en el punto apuntado, pero sin salir del anillo de ALCANCE_ORIGEN (no se lanza a cualquier parte).
	_origen_vivo = yo
	if bool(_preparado.get("en_punto", false)):
		var hechizo: Hechizo = _preparado.get("hechizo") as Hechizo
		if hechizo != null and hechizo.glifos.has("posicion"):
			_origen_vivo = yo if en_su_casilla(yo + hacia) else yo + hacia
			return
		var tope: float = ALCANCE_ORIGEN * Terreno3D.casilla
		if hacia.length() > tope:
			hacia = hacia.normalized() * tope
		_origen_vivo = Vector3(yo.x + hacia.x, yo.y, yo.z + hacia.z)

## Con Posición, ¿el punto `p` cae en la casilla de la jugadora y vale lanzar ahí?
func en_su_casilla(p: Vector3) -> bool:
	return POSICION_BAJO_PIES and jugador != null and celda_de(p) == celda_de((jugador as Node3D).position)

## ¿Se está apuntando un hechizo que puede nacer en la propia casilla? La cámara A lo mira para dejar bajar la retícula hasta los pies.
func apunta_a_los_pies() -> bool:
	var h: Hechizo = _preparado.get("hechizo") as Hechizo
	return POSICION_BAJO_PIES and modo_lanzar and h != null and h.glifos.has("posicion")

## Dirección con la que sale ahora: el arrastre desde el origen fijado; sin arrastre, de ti hacia el origen.
func _direccion_actual() -> Vector3:
	var yo: Vector3 = (jugador as Node3D).position
	if _fijado:
		var arr: Vector3 = _punto_vivo - _origen_fijo
		arr.y = 0.0
		if arr.length() >= ARRASTRE_MINIMO * Terreno3D.casilla:
			return arr.normalized()
	var de_ti: Vector3 = (_origen_fijo if _fijado else _origen_vivo) - yo
	de_ti.y = 0.0
	if de_ti.length() > 0.2:
		return de_ti.normalized()
	var al_puntero: Vector3 = _punto_vivo - yo         # nace en ti: sale hacia donde señala el ratón
	al_puntero.y = 0.0
	if al_puntero.length() > 0.2:
		return al_puntero.normalized()
	var m: Vector3 = jugador.call("mirada")
	return m if m.length() > 0.01 else Vector3(0, 0, 1)

## La mochila llama aquí al pulsar una poción (el nodo "player" es el lanzador; el que bebe es el jugador).
func usar_pocion() -> void:
	if jugador != null:
		jugador.call("usar_pocion")

func _crear_marcadores(color: Color) -> void:
	# 28/10 (aspecto del apuntado): los colores y materiales salen de `Apuntado3D` (más vivos que la runa y con contorno oscuro: la tierra parda no se veía sobre la tierra).
	_prev_color = Apuntado3D.color_de(Objetos.elemento_de(_preparado.get("rune") as RuneData) if _preparado.has("rune") else "", color)
	_marca_origen = Apuntado3D.disco(0.5 * Terreno3D.casilla, _prev_color, 0.09)
	mundo.add_child(_marca_origen)
	_marca_alcance = Apuntado3D.disco(2.0 * ALCANCE_ORIGEN * Terreno3D.casilla, Color(_prev_color, 0.6), 0.06, 64.0, false, false, 0.02)
	mundo.add_child(_marca_alcance)
	var hechizo: Hechizo = _preparado.get("hechizo") as Hechizo
	if hechizo != null and hechizo.glifos.has("posicion") and not POSICION_BAJO_PIES:
		_marca_radio_minimo = Apuntado3D.disco(2.0 * RADIO_MIN_POSICION * Terreno3D.casilla, Apuntado3D.COLOR_NO, 0.06, 24.0)
		mundo.add_child(_marca_radio_minimo)
	_marca_flecha = MeshInstance3D.new()          # se queda (lo miran las pruebas de A1), pero la flecha la dibuja ya `Apuntado3D` siguiendo el vuelo real
	_marca_flecha.visible = false
	mundo.add_child(_marca_flecha)
	if _apuntado == null:
		_apuntado = Apuntado3D.new()
		mundo.add_child(_apuntado)
	_poner_cursor(_prev_color, false)
	if PREVER_REACCIONES and _vista_reaccion == null:
		_vista_reaccion = PrevisionReaccion3D.new()
		mundo.add_child(_vista_reaccion)

## 28/10: el cursor del ratón mientras se apunta es una retícula del color del elemento (roja con X si no se lanzaría), la misma que la del suelo (`Apuntado3D.imagen_cursor`).
## `puesto` false = vuelve el del sistema. Solo se toca el cursor cuando cambia (crear la imagen cuesta); sin ventana (headless) se apunta el estado y no se toca nada.
func _poner_cursor(color: Color, cruz: bool, puesto: bool = true) -> void:
	var clave: String = ("%s|%s" % [color.to_html(), cruz]) if puesto else ""
	if clave == cursor_puesto:
		return
	cursor_puesto = clave
	if DisplayServer.get_name() == "headless":
		return
	if puesto:
		var c: int = Apuntado3D.TAM_CURSOR / 2
		Input.set_custom_mouse_cursor(Apuntado3D.imagen_cursor(color, cruz), Input.CURSOR_ARROW, Vector2(c, c))
	else:
		Input.set_custom_mouse_cursor(null)

func _pintar_marcadores() -> void:
	if _marca_origen == null:
		return
	var yo: Vector3 = (jugador as Node3D).position
	var o: Vector3 = _origen_fijo if _fijado else _origen_vivo
	_marca_origen.position = Vector3(o.x, y_pies(celda_de(o)) + 0.1, o.z)
	_marca_alcance.position = Vector3(yo.x, y_pies(celda_de(yo)) + 0.07, yo.z)
	if _marca_radio_minimo != null:
		_marca_radio_minimo.position = _marca_alcance.position
	var d: Vector3 = _direccion_actual()
	var largo: float = 1.1 * Terreno3D.casilla
	_marca_flecha.position = o + d * largo * 0.5 + Vector3(0, 0.1, 0)
	_pintar_previsualizacion(o, d)
	_pintar_casillas_posicion(d)

func _pintar_casillas_posicion(dir: Vector3) -> void:
	if not CASILLAS_POSICION or not bool(_preparado.get("en_punto", false)):
		_quitar_casillas_posicion()
		return
	if not is_instance_valid(_marca_casillas):
		_marca_casillas = CASILLAS_POSICION_3D.new()
		mundo.add_child(_marca_casillas)
	_marca_casillas.call("actualizar", self, _preparado, dir, _prev_color, _prev_casillas)

func _quitar_casillas_posicion() -> void:
	if is_instance_valid(_marca_casillas):
		_marca_casillas.queue_free()
	_marca_casillas = null

## 8.8 / R3: las casillas que ocupará el hechizo y su altura, calculadas con la MISMA geometría con la que se lanza (así lo que se ve es lo
## que sale). Rojo = no se lanzaría con este elemento.
## 28/10 (aspecto del apuntado): un proyectil ya no enseña la caja de su cuerpo bajo la jugadora (no es donde cae), sino su RECORRIDO real y una retícula donde se para
## (`Apuntado3D`, con el vuelo en seco de `PrevisionHechizo`); lo que no vuela (barrera, haz) enseña sus casillas como un fantasma de su alto real y una cinta recta.
## El anillo de alcance solo sale si el hechizo nace donde apuntas (es lo único a lo que limita). Un sólido que no cabe sale en rojo con su motivo, antes de soltar.
## Contorno de preparación. Se basa en propiedades finales, incluyendo cambios del lab.
func posicion_prevision_casteo() -> Vector3:
	return _pos_cast_point() if conjurando else _pos_mano()

func _mostrar_prevision_casteo(h: Hechizo, origen: Vector3, dir: Vector3, valido: bool, en_conjuro: bool = false) -> void:
	if not PREVISION_CASTEO_ACTIVA or jugador == null or h == null:
		if is_instance_valid(_prevision_casteo):
			_prevision_casteo.call("ocultar")
		return
	if not is_instance_valid(_prevision_casteo):
		_prevision_casteo = PREVISION_CASTEO.new()
		add_child(_prevision_casteo)
	_prevision_casteo.call("mostrar", h, origen, dir, jugador.global_position, _pos_mano(), valido, self, jugador, en_conjuro)

func _pintar_previsualizacion(origen: Vector3, dir: Vector3) -> void:
	var receta: Receta3D = _preparado.get("receta") as Receta3D
	if receta == null:
		return
	var hechizo: Hechizo = _preparado.get("hechizo") as Hechizo
	var g: Dictionary = hechizo.geo() if hechizo != null else receta.geo()
	var viaja: float = float((g["props"] as Dictionary).get("viaja", 0.0))
	var largo_flecha: float = viaja * Terreno3D.casilla          # lo que se desplaza lo que no vuela como proyectil (0 = nace y se queda)
	var valido: bool = GeometriaV2.aviso_materia(g, _preparado.get("rune") as RuneData) == ""
	var alto: float = Terreno3D.ALTO_NIVEL * float(GeometriaV2.niveles(g) - 1)
	var motivo: String = ""
	var plataforma: bool = hechizo != null and hechizo.es_plataforma_tierra()
	if valido and (alto > 0.0 or bool(_preparado.get("en_punto", false)) or (hechizo != null and hechizo.suelo)):
		motivo = rechazo_de_construccion(_preparado, origen, dir)
	var prevision: Array = PrevisionHechizo.prever_rapido(self, _preparado, origen, dir) if valido and motivo == "" else []
	var recorrido: Dictionary = PrevisionHechizo.ultimo_recorrido if valido and motivo == "" else {}
	var vuela: bool = not (recorrido.get("caminos", []) as Array).is_empty()
	_marca_alcance.visible = bool(_preparado.get("en_punto", false))
	var cs: Array = [] if vuela else GeometriaV2.celdas(g, Vector2(origen.x, origen.z), Vector2(dir.x, dir.z), Terreno3D.casilla)
	if plataforma:
		cs = celdas_plataforma_tierra(hechizo, origen, dir)
		if cs.is_empty():
			cs = [celda_de(origen)]
	if hechizo != null and hechizo.es_piedra_tierra() and jugador != null:
		# 7/12/2026 (Pablo): la previsión de la piedra escudo pinta la casilla donde flotará (la de delante de la jugadora, según lo apuntado)
		var lado_p := Vector3(dir.x, 0.0, dir.z)
		lado_p = lado_p.normalized() if lado_p.length() > 0.001 else Vector3.RIGHT
		cs = [celda_de((jugador as Node3D).global_position + lado_p * PiedraTierra.DISTANCIA_CAS * Terreno3D.casilla)]
	if hechizo != null and hechizo.suelo and motivo == "":
		# 28/11: el suelo se planta a tus pies (o en el punto con posición): una casilla, o las del tramo de tierra + suelo + flecha
		if GlifoSuelo.es_avance(hechizo):      # 31/12: por donde pasará la figura
			var paso_fig: Dictionary = SueloAvanza.recorrido(self, hechizo, origen, dir)
			cs = paso_fig["pasan"]
		elif GlifoSuelo.es_tramo(hechizo):
			cs = []
			for p_s in (GlifoSuelo.plan_tramo(self, hechizo, origen, dir)["pasos"] as Array):
				cs.append(p_s["c"])
		elif GlifoSuelo.es_reguero(hechizo):      # 26/12/2026: la fila de trampas del reguero
			cs = []
			for p_r in (GlifoSuelo.plan_reguero(self, hechizo, origen, dir)["pasos"] as Array):
				cs.append(p_r["c"])
		else:
			cs = [GlifoSuelo.celda_base(self, hechizo, origen, dir)]      # 6/12: tierra + suelo sin flecha va a la casilla de delante
	# 7/12/2026 (Pablo, D02): el TOQUE BÁSICO actúa en la casilla de delante: es la que se pinta (la previsión de reacciones ya sale de `HechizoVivo.prever`, que lo ajusta por dentro).
	# 31/12/2026: con Buscar se pinta además la casilla del blanco al que iría ahora la bola.
	var pasos_toque: Array[Dictionary] = recorrido_de_toque(hechizo, origen, dir)
	var del_toque: Dictionary = pasos_toque[0]
	if hechizo != null and hechizo.toque and motivo == "":
		cs = pasos_toque.map(func(t: Dictionary) -> Vector2i: return t["celda"])
	var no_vale: bool = not valido or motivo != ""
	var origen_prev: Vector3 = origen
	var dir_prev: Vector3 = dir
	if hechizo != null and hechizo.toque:
		origen_prev = del_toque["centro"]
		dir_prev = del_toque["dir"]
	_mostrar_prevision_casteo(_con_cambios(hechizo_de(_preparado)), origen_prev, dir_prev, not no_vale)
	while _prev_casillas.size() < cs.size():
		var mi := MeshInstance3D.new()
		var caja := BoxMesh.new()
		mi.mesh = caja
		mi.material_override = Apuntado3D.material_casilla(_prev_color)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mundo.add_child(mi)
		_prev_casillas.append(mi)
	for i in range(_prev_casillas.size()):
		var mi: MeshInstance3D = _prev_casillas[i]
		mi.visible = i < cs.size()
		if not mi.visible:
			continue
		var c: Vector2i = cs[i]
		var h: float = ALTO_PLATAFORMA_TIERRA if plataforma else 0.06 + alto
		var tam := Vector3(Terreno3D.casilla * 0.9, h, Terreno3D.casilla * 0.9)
		(mi.mesh as BoxMesh).size = tam
		mi.set_instance_shader_parameter("tam", tam)
		var mat: ShaderMaterial = mi.material_override as ShaderMaterial
		mat.set_shader_parameter("color", Apuntado3D.COLOR_NO if no_vale else _prev_color)
		mat.set_shader_parameter("invalido", no_vale)
		var base: float = y_pies(celda_de(origen)) if plataforma and motivo == "" else y_pies(c)
		mi.position = Vector3((float(c.x) + 0.5) * Terreno3D.casilla, base + h * 0.5 + 0.02, (float(c.y) + 0.5) * Terreno3D.casilla)
	Apuntado3D.pintar_disco(_marca_origen, Apuntado3D.COLOR_NO if no_vale else _prev_color)
	_poner_cursor(Apuntado3D.COLOR_NO if no_vale else _prev_color, no_vale)
	if _apuntado != null and is_instance_valid(_apuntado):
		var recorrido_dibujo: Dictionary = PREVISION_CASTEO.recorrido_visual(hechizo, recorrido, jugador.global_position) if PREVISION_CASTEO_ACTIVA else recorrido
		_apuntado.mostrar(recorrido_dibujo, origen, dir, largo_flecha, _prev_color, motivo if motivo != "" else ("" if valido else "Demasiado alto: no se podría pisar"),
			(jugador as Node3D).position if bool(_preparado.get("en_punto", false)) else Vector3.INF)
	# A3: lo que pasaría al soltar AQUÍ (el mismo origen y la misma dirección que `_soltar` pasa a `lanzar_ahora`). Un hechizo que no se lanzaría no prevé nada.
	if _vista_reaccion != null and is_instance_valid(_vista_reaccion):
		_vista_reaccion.mostrar(prevision)



## =====================================================================================================
##  Materializar la receta en 3D
## =====================================================================================================

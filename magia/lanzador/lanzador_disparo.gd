@abstract
# Lanzador3D, capa 8 de 10: disparo: lanzar_ahora, conjuro, cast point y lanzar_hechizo.
extends "res://magia/lanzador/lanzador_trazado.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _mostrar_prevision_casteo(h: Hechizo, origen: Vector3, dir: Vector3, valido: bool, en_conjuro: bool = false) -> void
@abstract func puede_sobrecargar(datos: Dictionary) -> bool
@abstract func _sujetar_tecla(indice: int) -> void
@abstract func _abrir_ventana_haz(datos: Dictionary, hechizo: Hechizo, origen: Vector3, dir: Vector3, vivo: HechizoVivo) -> void
@abstract func _empezar_haz_sostenido() -> bool
@abstract func _marcar_haz_vivo(hz: Hechizo, id: int) -> void

## El aviso de «ahí no se puede construir» (también en `feedback_text`, que es lo que leen las pruebas y los escenarios).
func _avisar_sin_construir(motivo: String) -> void:
	var texto: String = "Ahí no se puede construir: %s" % motivo
	feedback_text = texto
	avisar(texto, COLOR_AVISO_NO)
	Sfx.play(self, "sello_no")      # 7/12 (gamefeel tanda 2): un solo sonido de fallo (`no_puedes` ya no suena aparte)
	Sensacion3D.no_puedes(self, int(_preparado.get("indice", _pagina_rapida)))
	PlayLog.event("cast_rechazado_construccion", {"motivo": motivo})

static func usa_conjuro_ual(receta: Receta3D, elemento: String) -> bool:
	return receta != null and CONJURO_UAL_ELEMENTOS.has(elemento) and int(receta.contadores.get("flecha", 0)) > 0

## Lo que pasa al soltar: animación, cobro, recarga y (tras el conjuro, si lo hay) el disparo. Público para las pruebas.
## `con_conjuro` false = el disparo sale en el mismo fotograma, como antes de la Fase 14.5.
## Devuelve false si un sólido quieto no cabe donde nace (aviso y NADA se cobra: ni tinta ni recarga); true si se lanzó.
func lanzar_ahora(datos: Dictionary, origen: Vector3, dir: Vector3, con_conjuro: bool = false) -> bool:
	var motivo_no: String = rechazo_de_construccion(datos, origen, dir)
	if motivo_no != "":
		_avisar_sin_construir(motivo_no)
		return false
	var receta: Receta3D = datos["receta"]
	var rune: RuneData = datos["rune"]
	var indice: int = int(datos["indice"])
	var elemento: String = Objetos.elemento_de(rune)
	var forma: String = receta.forma()
	_cast_point = {}
	if jugador != null:
		jugador.call("mirar_hacia", dir)
		var gesto: Dictionary = gesto_de(receta, rune)
		var punto: String = String(gesto["punto"])
		jugador.call("lanzar_clip", elemento, receta.forma_vfx(), punto, float(gesto["sostener"]), bool(gesto["conjuro"]))
		var activo: String = String(jugador.call("punto_cast")) if jugador.has_method("punto_cast") else ""
		if activo != "":
			_cast_point = {"id": activo, "origen": String(CastPoints.datos(activo)["origen"]), "dir": dir, "origen_mundo": origen, "elemento": elemento}

	# C1: la sobrecarga cuesta el doble. Se vuelve a comprobar AQUÍ (el único sitio del cobro): si entre el anillo y soltar la tinta bajó, sale normal con su aviso y se cobra lo de siempre.
	if bool(datos.get("sobrecarga", false)) and not puede_sobrecargar(datos):
		datos = datos.duplicate()
		datos["sobrecarga"] = false
		avisar(AVISO_SIN_TINTA_SOBRECARGA)
		_feedback(AVISO_SIN_TINTA_SOBRECARGA)
	var factor_tinta: float = TINTA_SOBRECARGA if bool(datos.get("sobrecarga", false)) else 1.0
	# 6/12: lo que había ANTES de cobrar, por si la voltereta cancela el conjuro (`cancelar_conjuro` lo devuelve tal cual).
	_conjuro_pago = {"indice": indice, "elemento": elemento, "cd_total": cooldown_total[indice], "cd_left": cooldown_left[indice]}
	if tinta != null:
		_conjuro_pago["tinta"] = tinta.actual
		_conjuro_pago["frascos"] = tinta.frascos
		_conjuro_pago["pigmento"] = tinta.pigmento
		tinta.gastar(forma, _coste_de(datos) * factor_tinta, elemento)       # E1: con el elemento, para la rebaja del pigmento

	# Recarga y coste al SOLTAR: durante el conjuro la página ya no se puede volver a lanzar.
	cooldown_total[indice] = _recarga_de(datos)
	cooldown_left[indice] = _recarga_de(datos)

	var tiempos: Array = tiempos_conjuro(elemento)
	# 31/10 (REV 01, ⧖ carga: «el hechizo se debe sostener en la mano durante el retraso»): con conjuro, el `retardo` se pasa con la forma creciendo en la mano y el hechizo sale ya sin esperar
	# (`_disparar` le quita el retardo). Sin conjuro (laboratorios, pruebas), lo espera `HechizoVivo` como antes.
	var carga: float = 0.0
	if con_conjuro and conjuro_activo and is_inside_tree():
		var hc: Hechizo = hechizo_de(datos)
		carga = hc.retardo if hc != null else 0.0
		conjuro_actual = {"hechizo": hc, "carga": carga}      # A1: lo que `VfxToyJuego` necesita para la carga de la mano (el Hechizo y los s de ⧖ carga)
	if carga > 0.0:
		datos = datos.duplicate()
		datos["carga_en_mano"] = carga
		tiempos = [tiempos[0], tiempos[1], float(tiempos[2]) + carga]
	if con_conjuro and conjuro_activo and is_inside_tree():
		var h_prev: Hechizo = _con_cambios(hechizo_de(datos))
		var origen_prev: Vector3 = origen
		var dir_prev: Vector3 = dir
		if h_prev != null and h_prev.toque:      # 7/12/2026 (Pablo, D02): el toque se prepara sobre su casilla
			var del_toque: Dictionary = ajustar_toque(h_prev, origen, dir)
			origen_prev = del_toque["centro"]
			dir_prev = del_toque["dir"]
		_mostrar_prevision_casteo(h_prev, origen_prev, dir_prev, true, true)
	if con_conjuro and conjuro_activo and is_inside_tree() and not _cast_point.is_empty() and conjuro_escala > 0.0:
		_conjurar_punto(datos, origen, dir)       # el clip manda: el hechizo nace en el `instante` del cast point
	elif con_conjuro and conjuro_activo and is_inside_tree() and (float(tiempos[0]) + float(tiempos[1]) + float(tiempos[2])) > 0.0:
		_conjurar(datos, origen, dir, tiempos)    # sin clip de cast point: el reloj de RETARDO_CONJURO, como antes
	else:
		_disparar(datos, origen, dir, 0.0)
	return true

## El gesto con que se lanza la receta: {punto: variación de CastPoints («» = sin cast point), sostener: s que se sostiene (un haz; −1 = el de la tabla), conjuro: el conjuro UAL}.
## Lo usan `lanzar_ahora` y, desde el 9/12, el apuntado (el casteo con el libro apunta ya con la variante del hechizo: frente, arriba o suelo).
func gesto_de(receta: Receta3D, rune: RuneData) -> Dictionary:
	var elemento: String = Objetos.elemento_de(rune)
	# T-CP1: el cast point sale del nombre DERIVADO de la receta (x_mano · alto · abajo → variación de CastPoints). Sin variación o sin clip: como siempre.
	# 7/12: si no, de la FAMILIA VFX del hechizo (bola, zona, pilar, muro, barrera, onda, haz: `CastPoints.POR_FAMILIA`), la misma figura con la que se dibuja.
	var nombre_gesto: String = String(receta.geo().get("nombre", ""))
	var h_gesto: Hechizo = receta.hechizo(rune)
	var punto: String = CastPoints.variacion_de_hechizo(h_gesto, nombre_gesto)
	# 19/11 (Pablo): un HAZ se lanza con la mano extendida (CastPoints.HAZ) y el gesto se SOSTIENE lo que dura el haz (Hechizo.HAZ_DURA_S + su permanencia).
	var sostener_gesto: float = -1.0
	var punto_haz: String = CastPoints.variacion_haz()
	var es_haz: bool = GESTO_HAZ and h_gesto != null and h_gesto.haz and punto_haz != ""
	if es_haz:
		punto = punto_haz
		sostener_gesto = Hechizo.HAZ_DURA_S + h_gesto.permanencia
	elif h_gesto != null and h_gesto.haz:
		punto = CastPoints.variacion_de(nombre_gesto)       # un haz sin su gesto propio sale con el de su nombre derivado, como antes
	# 25/11: flecha + fuego se lanza con el conjuro UAL (soltar → salir), sin cast point; un haz conserva su gesto sostenido.
	var conjuro: bool = usa_conjuro_ual(receta, elemento) and not es_haz
	if conjuro:
		punto = ""
	return {"punto": punto, "sostener": sostener_gesto, "conjuro": conjuro}

## 6/12 (tanda 1): corta el conjuro en marcha ANTES de que salga el hechizo y devuelve lo cobrado al soltar (tinta, frascos, pigmento y recarga de la página, tal como
## estaban). Devuelve si canceló algo. La fase «runa» que emite es la que ya usan ConjuroVfx3D y VfxToyJuego para retirar lo que quedara de un conjuro sin disparar.
func cancelar_conjuro(con_rotulo: bool = true) -> bool:
	if not CANCELA_CONJURO or not conjurando or _conjuro_pago.is_empty():
		return false
	var p: Dictionary = _conjuro_pago
	_conjuro_pago = {}
	_conjuro_serie += 1
	conjurando = false
	_sujetar_tecla(-1)
	conjuro_actual = {}
	var indice: int = int(p["indice"])
	if indice >= 0 and indice < cooldown_left.size():
		cooldown_total[indice] = float(p["cd_total"])
		cooldown_left[indice] = float(p["cd_left"])
	if tinta != null and p.has("tinta"):
		tinta.actual = float(p["tinta"])
		if tinta.frascos != int(p["frascos"]):
			tinta.frascos = int(p["frascos"])
			tinta._guardar_frascos()
		if tinta.pigmento != p["pigmento"]:
			tinta.pigmento = p["pigmento"]          # el pigmento de carga que este hechizo había gastado vuelve a estar cargado
			tinta._vuelo = ""                       # (y deja de estar «en vuelo»: no vale dos veces)
			tinta._t_vuelo = 0.0
		tinta.cambiada.emit()
	conjuro_fase.emit("runa", String(p["elemento"]), _pos_mano())
	if con_rotulo:                                  # 01/01/2027: el rugido del Canouro lo corta sin rótulo (sin textos en pantalla)
		avisar("Cancelado", Color(0.8, 0.85, 0.9))
	PlayLog.event("conjuro", {"pagina": indice + 1, "elemento": String(p["elemento"]), "cancelado": true, "a_los": snappedf(_t_conjuro, 0.01)})
	return true

## Los tres tiempos [runa, voluta, forma] de un elemento, ya con `conjuro_escala`.
func tiempos_conjuro(elemento: String) -> Array:
	var base: Array = RETARDO_CONJURO.get(elemento, RETARDO_CONJURO["defecto"])
	var k: float = maxf(conjuro_escala, 0.0)
	return [float(base[0]) * k, float(base[1]) * k, float(base[2]) * k]

## Segundos que pasan entre soltar y que salga el hechizo (la suma de los tres tiempos).
func retardo_total(elemento: String) -> float:
	var t: Array = tiempos_conjuro(elemento)
	return float(t[0]) + float(t[1]) + float(t[2])

## La animación libera la flecha en el primer fotograma que alcanza el instante.
## Al soltar se restaura la escala previa al apuntado. El farol sigue en marcha.
func espera_guia_buscar(h: Hechizo, receta: Receta3D) -> float:
	if not modo_lanzar or not conjuro_activo:
		return 0.0
	var t := retardo_total(h.elemento)
	if conjuro_escala > 0.0 and jugador != null and not usa_conjuro_ual(receta,h.elemento):
		var id := CastPoints.variacion_de_hechizo(h, String(receta.geo().get("nombre","")))
		var instante := float(CastPoints.datos(id).get("t_disparo",0.0))
		if instante > 0.0:
			t = instante * CastPoints.escala_tiempo(h.elemento)
	var frame := _periodo_imagen * (_ts_antes if _ts_antes > 0.0 else 1.0)
	var tick := 1.0 / Engine.physics_ticks_per_second
	if frame > tick * 1.5 and frame < 0.1:
		t = ceilf(t / frame - 0.0001) * frame
	return t

## La secuencia. Usa temporizadores que respetan la pausa y el `time_scale` (como todo lo del mundo).
func _conjurar(datos: Dictionary, origen: Vector3, dir: Vector3, tiempos: Array) -> void:
	var rune: RuneData = datos["rune"]
	var elemento: String = Objetos.elemento_de(rune)
	var indice: int = int(datos["indice"])
	var color: Color = rune.color
	_t_conjuro = 0.0
	conjurando = true
	_conjuro_serie += 1
	var serie: int = _conjuro_serie              # 6/12: si `cancelar_conjuro` la cambia, esta corrutina se retira sin disparar
	tiempos_fase_actual = [float(tiempos[0]), float(tiempos[1]), float(tiempos[2])]
	# 1. La runa brilla en la página.
	conjuro_fase.emit("runa", elemento, _pos_mano())
	_sonar_fase_v2("carga", elemento)
	if _page_hud != null and _page_hud.has_method("destello"):
		_page_hud.call("destello", indice, float(tiempos[0]) + 0.15)
	await get_tree().create_timer(float(tiempos[0]), false).timeout
	if serie != _conjuro_serie:
		return
	# 2. La voluta del libro a la mano.
	var libro_p: Vector3 = _pos_libro()
	conjuro_fase.emit("voluta", elemento, libro_p)
	if not VfxToyJuego.usa_cast_propio(elemento) and not _tinta_sustituye_voluta():
		_voluta(libro_p, color, float(tiempos[1]))
	await get_tree().create_timer(float(tiempos[1]), false).timeout
	if serie != _conjuro_serie:
		return
	# 3. La forma se crece en la mano.
	var mano: Vector3 = _pos_mano()
	conjuro_fase.emit("forma", elemento, mano)
	var esfera: MeshInstance3D = null if forma_externa else _forma_en_mano(mano, color, float(tiempos[2]))
	await get_tree().create_timer(float(tiempos[2]), false).timeout
	if is_instance_valid(esfera):
		esfera.queue_free()
	if serie != _conjuro_serie:
		return
	conjurando = false
	_conjuro_pago = {}
	# Si el jugador murió mientras conjuraba, no sale nada (la tinta ya se gastó: se anota).
	if jugador != null and bool(jugador.get("muerto")):
		PlayLog.event("conjuro", {"pagina": indice + 1, "elemento": datos["elemento_nombre"], "interrumpido": true})
		return
	_disparar(datos, origen, dir, _t_conjuro)

## T-CP1: el conjuro cuando hay cast point. Las tres anticipaciones (runa, voluta, forma) se reparten el tiempo que tarda el CLIP en llegar a su `instante`
## (CastPoints: `anticipacion`) y el disparo NO sale por reloj sino cuando el clip llega a ese instante, mirado fotograma a fotograma (el reloj solo es el
## respaldo: si el clip no avanza —pausa, sin esqueleto— sale al acabar el tiempo previsto + 0,6 s). `conjuro_fase` lleva la posición del cast point
## en «forma» (la mano libre, sobre la cabeza o a los pies), que es donde crece la forma.
func _conjurar_punto(datos: Dictionary, origen: Vector3, dir: Vector3) -> void:
	var rune: RuneData = datos["rune"]
	var elemento: String = Objetos.elemento_de(rune)
	var indice: int = int(datos["indice"])
	var color: Color = rune.color
	var id: String = String(_cast_point["id"])
	var d: Dictionary = CastPoints.datos(id)
	var anticipacion: Array = d["anticipacion"]
	var total: float = maxf(float(jugador.call("tiempo_instante_cast")), 0.05)
	var instante: float = clampf(float(d["instante"]), 0.0, 1.0)
	_t_conjuro = 0.0
	conjurando = true
	_conjuro_serie += 1
	var serie: int = _conjuro_serie              # 6/12: si `cancelar_conjuro` la cambia, esta corrutina se retira sin disparar
	var t_runa: float = total * float(anticipacion[0])
	var t_voluta: float = total * float(anticipacion[1])
	var t_forma: float = total * float(anticipacion[2])
	tiempos_fase_actual = [t_runa, t_voluta, t_forma]
	conjuro_fase.emit("runa", elemento, _pos_mano())
	_sonar_fase_v2("carga", elemento)
	var carga: float = float(datos.get("carga_en_mano", 0.0))
	if _page_hud != null and _page_hud.has_method("destello"):
		_page_hud.call("destello", indice, t_runa + 0.15)
	await get_tree().create_timer(maxf(t_runa, 0.001), false).timeout
	if serie != _conjuro_serie:
		return
	var libro_p: Vector3 = _pos_libro()
	conjuro_fase.emit("voluta", elemento, libro_p)
	if not VfxToyJuego.usa_cast_propio(elemento) and not _tinta_sustituye_voluta():
		_voluta(libro_p, color, t_voluta)
	await get_tree().create_timer(maxf(t_voluta, 0.001), false).timeout
	if serie != _conjuro_serie:
		return
	var punto: Vector3 = _pos_cast_point()
	conjuro_fase.emit("forma", elemento, punto)
	var esfera: MeshInstance3D = null if forma_externa else _forma_en_mano(punto, color, t_forma + carga)
	# Espera al instante del clip (por fotograma). El respaldo por reloj evita quedarse esperando si el clip no avanza.
	var espera: float = 0.0
	var limite: float = t_forma + 0.6
	while espera < limite:
		var f: float = float(jugador.call("fraccion_cast"))
		if f < 0.0 or f >= instante - 0.0001:
			break
		await get_tree().process_frame
		if serie != _conjuro_serie:
			break
		espera += get_process_delta_time()
	if carga > 0.0 and serie == _conjuro_serie:
		await get_tree().create_timer(carga, false).timeout       # ⧖ carga: la forma se sostiene en el cast point lo que dure el retardo
	if is_instance_valid(esfera):
		esfera.queue_free()
	if serie != _conjuro_serie:
		return
	conjurando = false
	_conjuro_pago = {}
	if jugador != null and bool(jugador.get("muerto")):
		PlayLog.event("conjuro", {"pagina": indice + 1, "elemento": datos["elemento_nombre"], "interrumpido": true})
		return
	_medir_cast_point(instante, total)
	_disparar(datos, origen, dir, _t_conjuro)

## Lo que se mide al disparar con cast point: cuánto se desvió el fotograma del clip del `instante` pedido (objetivo ≤ 1 fotograma) y a qué distancia de la
## mano libre sale (con el origen en la mano, ≤ 0,15 u). Queda en `ultimo_castpoint` (para el lab y las pruebas) y en PlayLog `castpoint`.
func _medir_cast_point(instante: float, total: float) -> void:
	var f: float = float(jugador.call("fraccion_cast"))
	var dt: float = maxf(get_process_delta_time(), 0.0001)
	var desfase_s: float = (f - instante) * (total / maxf(instante, 0.0001)) if f >= 0.0 else 0.0
	var mano: Vector3 = _pos_mano()
	var punto: Vector3 = _pos_cast_point()
	ultimo_castpoint = {"id": String(_cast_point["id"]), "origen": String(_cast_point["origen"]), "instante": snappedf(instante, 0.001), "fraccion": snappedf(f, 0.001),
		"desfase_s": snappedf(desfase_s, 0.0001), "desfase_fotogramas": snappedf(desfase_s / dt, 0.01), "dist_mano": snappedf(mano.distance_to(punto), 0.001)}
	PlayLog.event("castpoint", ultimo_castpoint)

## Dónde nace el hechizo: el punto de CastPoints de la variación en curso, más su `desplazamiento` (que afina el laboratorio). Sin jugador: la mano.
func _pos_cast_point() -> Vector3:
	var p: Vector3 = _pos_mano()
	if jugador != null and jugador.has_method("posicion_punto_cast") and not _cast_point.is_empty():
		p = jugador.call("posicion_punto_cast", String(_cast_point["origen"]), _cast_point["dir"] as Vector3) as Vector3
	if not _cast_point.is_empty() and not _con_libro():
		p += CastPoints.desplazamiento_mundo(String(_cast_point["id"]), _cast_point["dir"] as Vector3)      # (afina los clips; con el libro nace en la punta del dedo)
	return p

## 9/12: ¿la jugadora está lanzando con el libro (CasteoLibro3D)? Entonces la mano es la punta del dedo y el libro, la página.
func _con_libro() -> bool:
	var pj: Node = jugador.get("pj") if jugador != null else null
	return pj != null and pj.has_method("casteo_libro_activo") and bool(pj.call("casteo_libro_activo"))

## Para ConjuroVfx3D (148): de dónde sale el hechizo en curso y a qué punto del suelo va. `origen` es mano_libre · manos_alto · suelo_delante (sin cast point,
## mano_libre); `destino` es el punto del suelo (una casilla delante en el alto y el suelo; a tres casillas en el eje X). Se puede llamar en cualquier fase.
func origen_conjuro(_elemento: String = "") -> Dictionary:
	var o: String = String(_cast_point.get("origen", "mano_libre"))
	if not ["mano_libre", "manos_alto", "suelo_delante"].has(o):
		o = "mano_libre"
	var base: Vector3 = _cast_point.get("origen_mundo", jugador.global_position if jugador != null else Vector3.ZERO) as Vector3
	var dir: Vector3 = _cast_point.get("dir", Vector3.RIGHT) as Vector3
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.001 else Vector3.RIGHT
	var casillas: float = 3.0 if o == "mano_libre" else 1.0
	var destino: Vector3 = base + dir * Terreno3D.casilla * casillas
	destino.y = Terreno3D.y_pies(celda_de(destino))
	return {"origen": o, "destino": destino}

## El disparo: lo que antes hacía `lanzar_ahora` tras cobrar. `retardo` = lo que tardó el conjuro (0 si no lo hubo).
func _disparar(datos: Dictionary, origen: Vector3, dir: Vector3, retardo: float) -> void:
	var receta: Receta3D = datos["receta"]
	var rune: RuneData = datos["rune"]
	var indice: int = int(datos["indice"])
	var elemento: String = Objetos.elemento_de(rune)
	var forma: String = receta.forma()
	ultimo_disparo = {"pagina": indice + 1, "origen": origen, "dir": dir}
	conjuro_fase.emit("disparo", elemento, _pos_mano())
	tiempos_fase_actual = []
	if jugador != null and jugador.has_method("marcar_disparo"):
		jugador.call("marcar_disparo")          # 9/12 (cast fase A): desde aquí cuenta la ventana de cancelación del cierre
	# 26/11: una FLECHA (hechizo que viaja) usa «<elemento>_flecha»; los seis elementos tienen variante 1 aprobada para esta salida.
	var snd_flecha: String = "%s_flecha" % elemento
	if Sfx.CATALOGO.has(snd_flecha) and bool(receta.geo().get("viaja", false)):
		sonidos_fase.append({"fase": "disparo", "pedido": snd_flecha, "suena": snd_flecha, "elemento": elemento})
		Sfx.play_en(self, snd_flecha, _pos_mano())
	else:
		_sonar_fase_v2("disparo", elemento)
	var hechizo: Hechizo = hechizo_de(datos)
	if bool(datos.get("sobrecarga", false)):
		Combate3D.flotante(mundo, _pos_mano() + Vector3(0.0, 0.5, 0.0), ROTULO_SOBRECARGA, COLOR_ROTULO_SOBRECARGA, 1.2)      # C1: el rótulo de lo que acaba de salir
		PlayLog.event("sobrecarga", {"pagina": indice + 1, "g": G_SOBRECARGA, "tinta_x": TINTA_SOBRECARGA})
	if float(datos.get("carga_en_mano", 0.0)) > 0.0 and hechizo != null:
		hechizo.retardo = 0.0             # ⧖ carga: ya se esperó en la mano (`lanzar_ahora`)
	desplaza_mano = _salida_de_mano(hechizo, origen)
	_vivo_reciente = null
	if Hechizo.HAZ_GIRA and bool(datos.get("haz_sostenible", false)) and hechizo != null and hechizo.haz:      # 30/12: antes de nacer, para que su primer dibujo ya sea el que gira
		_haz_vivo_n += 1
		_marcar_haz_vivo(hechizo, _haz_vivo_n)
	var n: int = lanzar_hechizo(hechizo, origen, dir)
	desplaza_mano = Vector3.ZERO
	_haz_sost = {}
	_losa_ventana = {}
	if hechizo != null and n > 0 and GlifoSuelo.es_tramo(hechizo) and not GlifoSuelo.es_escalera(hechizo) and not GlifoSuelo.SUELO_AVANZA:      # 27/12: la escalera no se monta · 31/12: con el suelo que avanza, tampoco
		_abrir_ventana_losa(indice, hechizo, dir)       # 20/12 (F5): volver a pulsar la página monta la losa que te lleva
	if bool(datos.get("haz_sostenible", false)) and hechizo != null and hechizo.haz and _vivo_reciente != null and is_instance_valid(_vivo_reciente):
		_abrir_ventana_haz(datos, hechizo, origen, dir, _vivo_reciente)
	var n_glifos: int = maxi(1, (datos["glifos"] as Array).size()) if datos.get("glifos") is Array else 1      # tarea C1: cuántos glifos lleva la receta (la cámara retrocede más con más)
	Sensacion3D.disparo(self, elemento, dir, _pos_mano(), not bool(datos.get("en_punto", false)), n_glifos)   # gamefeel: retroceso (si sale de la mano), golpe de zoom, destello y la salida común
	var ev: Dictionary = {"pagina": indice + 1, "elemento": datos["elemento_nombre"], "glifos": datos["glifos"],
		"calidad": snappedf(float(datos["calidad"]), 0.01), "recarga": _recarga_de(datos), "forma": forma, "tinta": snappedf(tinta.actual if tinta != null else -1.0, 0.1),
		"origen": [snappedf(origen.x, 0.1), snappedf(origen.z, 0.1)], "manifestaciones": n}
	if retardo > 0.0:
		ev["retardo"] = snappedf(retardo, 0.01)
	PlayLog.event("cast", ev)
	if Engine.has_meta("can_lab"): Engine.get_meta("can_lab").cast(ev, hechizo)
	_registrar_receta_v2(hechizo, datos, n)
	if retardo > 0.0:
		var t: Array = tiempos_conjuro(elemento)
		PlayLog.event("conjuro", {"pagina": indice + 1, "elemento": datos["elemento_nombre"], "runa": t[0], "voluta": t[1], "forma": t[2],
			"previsto": snappedf(float(t[0]) + float(t[1]) + float(t[2]), 0.01), "retardo": snappedf(retardo, 0.01), "interrumpido": false})
	PlayLog3D.manifestaciones(n, forma, elemento, datos.get("glifos", []))
	Estadisticas.contar_lanzamiento(indice + 1, String(datos.get("elemento_nombre", elemento)), datos["glifos"] if datos.get("glifos") is Array else [])      # M1 (22/11): por página y por receta
	if indice >= 0 and indice < Repertoire.paginas.size() and indice != prestamo_indice and not prestamo_en_curso:
		Repertoire.recordar(Repertoire.paginas[indice], nombre_pagina(indice))          # 22/12: el libro recuerda lo que ha lanzado
	glifos_lanzados.emit((datos["glifos"] as Array).duplicate() if datos.get("glifos") is Array else [])
	lanzado.emit(elemento, forma, n)
	# 28/12 · HAZ MANTENIDO: la tecla sigue sujeta cuando el chorro nace → entra directo en el sostén (si no puede, queda su ventana de siempre).
	if Hechizo.HAZ_MANTENIDO and _tecla_sujeta == indice and not _haz_sost.is_empty() and int(_haz_sost["pagina"]) == indice:
		_empezar_haz_sostenido()

## H1: coste en tinta (antes de la rebaja del pigmento) y recarga de una página preparada: los del `Hechizo` (la receta, si no lo trae: laboratorios y pruebas con `datos` a mano).
func _coste_de(datos: Dictionary) -> float:
	var h: Hechizo = datos.get("hechizo") as Hechizo
	return h.coste_tinta if h != null else (datos["receta"] as Receta3D).coste_tinta()

func _recarga_de(datos: Dictionary) -> float:
	var h: Hechizo = datos.get("hechizo") as Hechizo
	return h.recarga if h != null else (datos["receta"] as Receta3D).cooldown

## 28/10 · A2 / H1: el `Hechizo` que sale de una página preparada (`datos` de `_preparar_pagina`), tal cual lo lanza `_disparar`. Lo usan `_disparar`, el rechazo de construcción y la previsión
## (`PrevisionHechizo`), para que prevean EXACTAMENTE lo que sale. Devuelve el de `datos["hechizo"]` (ya con el pigmento de daño, E1) COPIADO: `lanzar_hechizo`/`_salida_de_mano` y los laboratorios
## lo tocan y la previsión lo pide cada fotograma, y copiar no construye. Solo si `datos` no lo trae (laboratorios y pruebas que lo montan a mano) se construye aquí, con el pigmento.
## Devuelve null si la runa no se lanza.
func hechizo_de(datos: Dictionary) -> Hechizo:
	var preparado: Hechizo = datos.get("hechizo") as Hechizo
	var hechizo: Hechizo = null
	if preparado != null:
		hechizo = preparado.copiar()
	else:
		var rune: RuneData = datos["rune"]
		hechizo = (datos["receta"] as Receta3D).hechizo(rune)
		if hechizo != null:
			hechizo.haz_de_jugadora = true            # 27/12: la página es de la jugadora (ver `Hechizo.HAZ_CORTO`)
		if tinta != null and hechizo != null:
			hechizo.dano *= tinta.mult_dano(Objetos.elemento_de(rune))         # E1: pigmento de daño del elemento. Se queda en el hechizo: golpe, área y escudo lo leen de ahí
	if hechizo != null and bool(datos.get("sobrecarga", false)):
		hechizo.potencia *= G_SOBRECARGA          # C1: la G de Dano (decidir_golpe ya la multiplica); aquí, y no en dano.gd, para que la previsión y el disparo vean lo mismo
	return hechizo

## 24/10 (Pablo: «que los proyectiles salgan de la mano real de la jugadora»): con un personaje con esqueleto, el proyectil nace EN LA MANO (el cast point de la
## variación en curso, o la mano que lanza si no hay) y no a `Hechizo.ALTURA_MANO_U` (0,9 u) sobre los pies, que no era la altura de ninguna mano (la de la
## jugadora está a ~0,40 u en el instante del cast). Cambia `altura_salida` (la altura de la mano sobre el suelo de su casilla: HechizoVivo suma ahí `elevacion`)
## y devuelve cuánto se aparta la mano de `origen` en el plano: `desplaza_mano`, que solo aplica el PROYECTIL al nacer (HechizoVivo._iniciar_proyectil); el
## volumen y sus casillas siguen saliendo de `origen`, para que la mano no cambie de casilla un hechizo. Sin esqueleto (laboratorios, pruebas) no cambia nada;
## y si el laboratorio sobrescribe `altura_salida` (`cambios`), manda él.
func _salida_de_mano(hechizo: Hechizo, origen: Vector3) -> Vector3:
	if hechizo == null or not hechizo.proyectil or jugador == null or not (jugador.get("pj") is Node3D):
		return Vector3.ZERO
	if hechizo.en_punto:
		return Vector3.ZERO                               # 24/10 (D-5): lo que se apunta (barrera + flecha) nace EN EL PUNTO apuntado, no en la mano ni a su altura (ESPEC §1.2)
	if String(_cast_point.get("origen", "mano_libre")) == "suelo_delante":
		return Vector3.ZERO                               # ese cast point está en el suelo: un proyectil que naciera ahí chocaría al salir; sale como siempre
	var mano: Vector3 = _pos_cast_point()
	var c: Vector2i = celda_de(mano)
	if not Terreno3D.en_mapa(c):
		return Vector3.ZERO
	# Con gravedad (la flecha de tierra, el agua en arco) sale como siempre: su alcance está pensado desde 0,9 u sobre los pies, y saliendo de la mano la
	# flecha de tierra chocaba con el borde de la casilla a 0,5 casillas en vez de caer a 0,7 (prueba_cast_points E2b, 24/10): ni con la altura de diseño
	# valía apartarla en el plano. La Cueva (enlace y muro de C2) depende de ese arco.
	if hechizo.gravedad > 0.0:
		return Vector3.ZERO
	if hechizo.rebotes > 0 or hechizo.busca > 0.0:
		# La animación de soltar puede cambiar de mano tras apuntar. Solo la imagen
		# sale del hueso. La simulación conserva el origen y altura de la guía.
		if c != celda_de(origen):
			return Vector3.ZERO
		var base := Vector3(origen.x, Terreno3D.y_pies(c) + hechizo.altura_salida * Terreno3D.casilla, origen.z)
		return mano - base
	hechizo.altura_salida = maxf(mano.y - Terreno3D.y_pies(c), 0.0) / Terreno3D.casilla
	if c != celda_de(origen):
		return Vector3.ZERO                               # la mano asoma a otra casilla (junto a un muro): solo la altura, el punto se queda en la suya
	return Vector3(mano.x - origen.x, 0.0, mano.z - origen.z)

## La mano que lanza (la derecha: la de las motas del lanzamiento). Sin esqueleto (laboratorios) se aproxima.
## 9/12 (cast fase A): con `ConjuroVfx3D` conectado (`forma_externa`) y la tinta activa, la voluta de tinta dorada sustituye al hilo de luz del elemento (también al de este lanzador).
func _tinta_sustituye_voluta() -> bool:
	return forma_externa and TintaConjuro3D.activo

## Dónde está el libro (pública para `TintaConjuro3D`: el círculo de glifos flota sobre la página).
func pos_libro() -> Vector3:
	return _pos_libro()

## Dónde está la mano que lanza (pública desde el 29/10: el aro de carga de `Sensacion3D` la sigue).
func pos_mano() -> Vector3:
	return _pos_mano()

## 22/12/2026: dónde suenan los sellos, el libro y el «no puedes». El lanzador cuelga del mundo y no se mueve (global_position = 0,0,0): sonaban a más de 40 u de
## la jugadora. Se usa el pecho de la jugadora y no sus pies (el rayo de oclusión de Sfx3D daría contra el suelo). Sin jugadora, donde esté el lanzador.
func donde_suena() -> Vector3:
	if jugador != null and is_instance_valid(jugador) and jugador.is_inside_tree():
		return jugador.global_position + Vector3(0.0, 1.1, 0.0)
	return global_position

func _pos_mano() -> Vector3:
	var pj: Node3D = jugador.get("pj") if jugador != null else null
	if pj != null and _con_libro():
		return pj.call("casteo_punta") as Vector3
	if pj != null:
		var chispas: Variant = pj.get("_chispas")
		if chispas is Node3D and is_instance_valid(chispas) and (chispas as Node3D).is_inside_tree():
			return (chispas as Node3D).global_position
		return pj.global_transform * Vector3(0.28, 0.85, 0.30)
	if jugador != null:
		return jugador.global_position + Vector3(0.0, 0.9, 0.0)
	return Vector3.ZERO

## El libro del jugador: el del cinto si se ve, o un punto en la cadera.
func _pos_libro() -> Vector3:
	var pj: Node3D = jugador.get("pj") if jugador != null else null
	if pj != null and _con_libro():
		return pj.call("casteo_pagina") as Vector3
	if pj != null:
		# T-CP1: con el libro YA en la mano (no vuelve al cinto al lanzar) la voluta sale de él.
		var en_mano: Variant = pj.get("_libro")
		if en_mano is Node3D and is_instance_valid(en_mano) and (en_mano as Node3D).is_inside_tree():
			return (en_mano as Node3D).global_position
		if pj.has_method("_libro_cinto"):
			var cinto: Variant = pj.call("_libro_cinto")
			if cinto is Node3D and is_instance_valid(cinto) and (cinto as Node3D).is_inside_tree():
				return (cinto as Node3D).global_position
		return pj.global_transform * Vector3(-0.30, 0.55, -0.05)
	if jugador != null:
		return jugador.global_position + Vector3(-0.3, 0.55, 0.0)
	return Vector3.ZERO

## La voluta: un hilo de luz con un arco suave (sube a mitad de camino) del libro a la mano. Se borra sola al llegar.
func _voluta(desde: Vector3, color: Color, dura: float) -> void:
	var hasta: Vector3 = _pos_mano()
	var medio: Vector3 = (desde + hasta) * 0.5 + Vector3(0.0, 0.25, 0.0)
	var hilo := HiloLuz3D.new()
	var padre: Node = mundo if mundo != null else self
	padre.add_child(hilo)
	# 5/12 (playtest de la V8, Pablo: «aparece un shader rojo al lanzar hechizos»): la voluta usaba la cinta de los puzles, de 0,85 u de ancho y tumbada: del libro a la
	# mano era una losa del color del elemento que tapaba el torso (con la cámara detrás, toda la espalda). Ahora es un hilo de `ANCHO_VOLUTA`.
	hilo.preparar([desde, desde.lerp(medio, 0.6), medio, medio.lerp(hasta, 0.6), hasta], color, ANCHO_VOLUTA)
	hilo.viajar(maxf(dura, 0.05))
	get_tree().create_timer(dura + 0.8, false).timeout.connect(Lanzador3D._borrar_si_vive.bind(weakref(hilo)))   # referencia DÉBIL: una lambda que capture el hilo da error en el motor si muere antes (ver HechizoVivo._olvidar)

## La forma en la mano: una esfera emisiva que crece de 0 a su tamaño en `dura` s (sustituto del VFX del Pipeline).
func _forma_en_mano(pos: Vector3, color: Color, dura: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = RADIO_BOLA * 0.8
	esfera.height = RADIO_BOLA * 1.6
	m.mesh = esfera
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var padre: Node = mundo if mundo != null else self
	padre.add_child(m)
	m.global_position = pos
	m.scale = Vector3.ONE * 0.05
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE, maxf(dura, 0.05)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return m


## --- Marcadores del modo lanzar ---

## Devuelve cuántas manifestaciones salen en total. Desde HC2 (18/10) el Lanzador solo conjura: construye el `Hechizo` de la receta y crea el `HechizoVivo` que lo ejecuta.
func _materializar(receta: Receta3D, rune: RuneData, origen: Vector3, dir: Vector3, permitir_cinematico: bool = false) -> int:
	return lanzar_hechizo(receta.hechizo(rune, permitir_cinematico), origen, dir)

## HC2: lanza un `Hechizo` ya construido (el de `Hechizo.construir`, el del libro o el que un laboratorio haya tocado a mano). Devuelve cuántas casillas ocupa (0 = rechazado).
func lanzar_hechizo(hechizo: Hechizo, origen: Vector3, dir: Vector3) -> int:
	if hechizo == null:
		return 0                                            # p. ej. una runa cinemática sin permiso (Hechizo.construir devolvió null)
	hechizo = _con_cambios(hechizo)
	# ᛒ suelo (18/11, diseño de Pablo; 28/11: a los PIES de la jugadora, o en la apuntada solo con posición): no viaja ni nace en la mano: se PLANTA y hace lo que toque según el elemento (GlifoSuelo). Los demás glifos de forma no la cambian.
	if hechizo.suelo and hechizo.profundidad == 0:
		return GlifoSuelo.plantar(self, hechizo, origen, dir)
	# C2: ráfaga en fila (ᛇ antes de ᚠ). HechizoVivo no admite retardo entre copias, así que se lanza AQUÍ la primera sola y las demás cada `intervalo_copias` s por la misma línea (cada una un
	# HechizoVivo de una copia). Sin esto las copias saldrían todas a la vez y la fila sería un solo disparo más grueso.
	var linaje_rafaga: HechizoVivo.Linaje = null                 # 27/12 R1: las copias de una ráfaga comparten el tope de la llama
	if hechizo.rafaga and hechizo.proyectil and hechizo.copias > 1 and hechizo.profundidad == 0 and hechizo.intervalo_copias > 0.0 and is_inside_tree():
		linaje_rafaga = HechizoVivo.Linaje.new()
		var primera: Hechizo = hechizo.copiar().con({"copias": 1})
		for i in range(1, hechizo.copias):
			var tarda: float = float(i) * hechizo.intervalo_copias
			get_tree().create_timer(tarda, false).timeout.connect(_lanzar_copia_rafaga.bind(primera.copiar(), origen, dir, linaje_rafaga.llama))
		hechizo = primera
	# C4: tope de barreras vivas. Antes de crear la nueva, las que sobren (la más antigua primero) se disuelven.
	var es_barrera: bool = cuenta_para_tope_barreras(hechizo)
	if es_barrera:
		_hacer_sitio_barrera()
	var vivo: HechizoVivo = HechizoVivo.crear(hechizo, origen, dir, self, linaje_rafaga)
	_vivo_reciente = vivo
	if es_barrera and vivo.casillas > 0:
		barreras_vivas.append({"linaje": vivo.linaje, "pos": origen, "vivo": weakref(vivo)})
	hechizo_vivo_creado.emit(vivo)          # 23/11: el prototipo de anidación del lab del libro rojo escucha aquí (nadie más; no cambia nada del juego)
	return vivo.casillas

## C2: una copia que sale tarde de una ráfaga. Un temporizador atado al lanzador: si el lanzador muere antes, no llama.
func _lanzar_copia_rafaga(copia: Hechizo, origen: Vector3, dir: Vector3, llama: Dictionary = {}) -> void:
	if not is_inside_tree() or (jugador != null and bool(jugador.get("muerto"))):
		return
	var linaje: HechizoVivo.Linaje = HechizoVivo.Linaje.new()
	linaje.llama = llama
	HechizoVivo.crear(copia, origen, dir, self, linaje)

## C4: ¿sigue viva esta barrera? Su lanzamiento tiene algún HechizoVivo vivo o alguna SolidezV2 suya en el mundo.
func _barrera_viva(b: Dictionary) -> bool:
	var v: Variant = (b["vivo"] as WeakRef).get_ref()
	if v != null and is_instance_valid(v) and (v as Node).is_inside_tree() and not (v as Node).is_queued_for_deletion():
		return true
	for s in _solideces_v2:
		if is_instance_valid(s) and s.linaje == b["linaje"] and not (s as Node).is_queued_for_deletion():
			return true
	return false

## C4: ¿este hechizo cuenta para el tope de `MAX_BARRERAS_VIVAS`? (la misma regla que aplica `_materializar`; la usa también la previsión, B9b).
static func cuenta_para_tope_barreras(h: Hechizo) -> bool:
	return h != null and h.solidez > 0.0 and h.en_punto and h.profundidad == 0

## B9b (22/11, PLAN_HECHIZOS §11): la barrera que se DISOLVERÁ si ahora se lanza otra que cuenta para el tope ({linaje, pos, vivo}), o {} si aún cabe.
## Solo mira: no limpia la lista ni disuelve nada (eso lo hace `_hacer_sitio_barrera` al lanzar). Es la primera viva, la misma que quitaría `_hacer_sitio_barrera`.
func barrera_que_se_ira() -> Dictionary:
	var vivas: Array = []
	for b in barreras_vivas:
		if _barrera_viva(b):
			vivas.append(b)
	return vivas[0] if vivas.size() >= MAX_BARRERAS_VIVAS else {}

## C4: deja sitio para UNA barrera más: quita de la lista las que ya murieron y disuelve las más antiguas hasta quedar en `MAX_BARRERAS_VIVAS - 1`. Disolver = el camino de muerte de siempre:
## las SolidezV2 del lanzamiento se liberan (`queue_free`, lo mismo que cuando se agota su vida o su aguante) y su HechizoVivo también; con rótulo «Se disuelve» sobre ella.
func _hacer_sitio_barrera() -> void:
	var vivas: Array = []
	for b in barreras_vivas:
		if _barrera_viva(b):
			vivas.append(b)
	barreras_vivas = vivas
	while barreras_vivas.size() >= MAX_BARRERAS_VIVAS:
		var vieja: Dictionary = barreras_vivas.pop_front()
		for s in _solideces_v2:
			if is_instance_valid(s) and s.linaje == vieja["linaje"]:
				(s as Node).queue_free()
		var v: Variant = (vieja["vivo"] as WeakRef).get_ref()
		if v != null and is_instance_valid(v):
			(v as Node).queue_free()
		Combate3D.flotante(mundo, (vieja["pos"] as Vector3) + Vector3(0.0, ALTO_ROTULO_DISUELVE, 0.0), ROTULO_DISUELVE, COLOR_ROTULO_DISUELVE)
		PlayLog.event("barrera_disuelta", {"quedan": barreras_vivas.size()})

func _con_cambios(hechizo: Hechizo) -> Hechizo:
	return hechizo.con(cambios_hechizo) if not cambios_hechizo.is_empty() else hechizo

## R4 (17/10): entrada PÚBLICA para lanzar una receta ya montada sin pasar por el libro, la tinta ni la recarga. La usan los laboratorios
## (LabRecetas3D, y el de cast points cuando exista) para no llamar a un método con «_». Devuelve cuántas casillas/manifestaciones salieron
## (0 = no se lanzó: p. ej. un sólido más alto de lo que se puede pisar).
func lanzar_receta(receta: Receta3D, rune: RuneData, origen: Vector3, dir: Vector3) -> int:
	return _materializar(receta, rune, origen, dir)

## P2: el punto de activación del objeto que PARA este tramo (el último golpe, a la distancia a la que acaba el tramo, que
## reacciona al hechizo). Vector3.INF si el tramo acaba en una pared, en el alcance, o en un objeto sin punto propio.
func _activacion_al_final(tramo: Dictionary) -> Vector3:
	var largo: float = (tramo["desde"] as Vector3).distance_to(tramo["hasta"] as Vector3)
	var golpes: Array = tramo["golpes"]
	for i in range(golpes.size() - 1, -1, -1):
		var g: Dictionary = golpes[i]
		if absf(float(g["dist"]) - largo) > 0.01:
			continue
		var obj: Node = g["obj"]
		if not is_instance_valid(obj) or not obj.has_method("punto_activacion"):
			return Vector3.INF
		if not reacciona_a(obj, tramo["rune"], tramo["dir"], tramo.get("hechizo") as Hechizo):
			return Vector3.INF
		return obj.call("punto_activacion")
	return Vector3.INF

## Borra un nodo si sigue vivo. Se conecta con `.bind(weakref(nodo))`: una lambda que capture el nodo da error en el motor («Lambda capture at index 0 was freed») cuando
## muere antes que el temporizador (pruebas, cambio de escena), aunque la lambda compruebe `is_instance_valid`.
static func _borrar_si_vive(ref: WeakRef) -> void:
	var n: Variant = ref.get_ref()
	if n != null and is_instance_valid(n):
		(n as Node).queue_free()

## Una burbuja salió del árbol: cuenta una manifestación menos. Por referencia débil (ver `_borrar_si_vive`): el lanzador puede haber muerto ya.
static func _burbuja_terminada(lanzador_ref: WeakRef) -> void:
	var l: Variant = lanzador_ref.get_ref()
	if l == null:
		return
	(l as Lanzador3D).manifestaciones_vivas = maxi(0, (l as Lanzador3D).manifestaciones_vivas - 1)

func _despues(t: float, f: Callable) -> void:
	if t <= 0.001:
		f.call()
		return
	get_tree().create_timer(t, false).timeout.connect(f)

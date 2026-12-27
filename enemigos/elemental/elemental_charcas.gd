@abstract
# ElementalJefe, capa 4 de 10: fases por vida y charcas: ir a beber, beber y abandonar.
extends "res://enemigos/elemental/elemental_obstaculos.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func seq_mirar(delta: float) -> void

func _actualizar_fase() -> void:
	var fr: float = _fraccion()
	var nueva: int = 3 if fr < F3_VIDA else (2 if fr < F2_VIDA else 1)
	nueva = maxi(nueva, mini(3, 1 + heridas))
	if nueva <= fase:
		return                                   # las fases solo avanzan: beber no lo devuelve a la anterior
	fase = nueva
	if is_instance_valid(corteza):
		# Las grietas ya emiten luz. Conservar las llamas sin tapar la madera.
		_c.set_meta(&"intensidad_capa_fuego", 0.48 if fase == 2 else 0.26)
	_c.texto("El bosque despierta" if fase == 2 else "Última brasa", Color(0.95, 0.8, 0.45), 0.3)
	PlayLog.event("elemental_jefe_fase", {"fase": fase, "vida": snappedf(_c.health, 0.1)})
	if fase >= 2:
		_quiere = true                           # cruzar el umbral lo manda a beber (si hay agua)
		_t_charca = 0.0
	if fase >= 3:
		_abandonar("última brasa")
		_quiere = false
		_c._cd_raices = minf(_c._cd_raices, Combate3D.ELEM_RAICES_CD * RAICES_CD_F3)
	fase_cambiada.emit(fase)


# ---------------------------------------------------------------------------------------------------------------------
#  3 · Charcas
# ---------------------------------------------------------------------------------------------------------------------

## Distancia (en el suelo) de `p` al rectángulo de la casilla `celda`.
func _distancia_a_celda(p: Vector3, celda: Vector2i) -> float:
	var cas: float = Terreno3D.casilla
	var x0: float = float(celda.x) * cas
	var z0: float = float(celda.y) * cas
	var dx: float = maxf(maxf(x0 - p.x, p.x - (x0 + cas)), 0.0)
	var dz: float = maxf(maxf(z0 - p.z, p.z - (z0 + cas)), 0.0)
	return Vector2(dx, dz).length()

func _llegado(desde: Vector3, celda: Vector2i) -> bool:
	return _distancia_a_celda(desde, celda) <= _radio() + MARGEN_BEBER

## ¿Puede ir en línea recta hasta beber en `celda`? Comprueba cada PASO_COMPROBAR u con las mismas reglas con las que anda (`_puede_estar_desde`).
func _camino_libre(celda: Vector2i) -> bool:
	var c: Combate3D = _c
	var meta: Vector3 = Terreno3D.centro_de(celda, c.position.y)
	var largo: float = Vector2(meta.x - c.position.x, meta.z - c.position.z).length()
	var pasos: int = maxi(1, int(ceil(largo / PASO_COMPROBAR)))
	var previo: Vector3 = c.position
	for i in range(1, pasos + 1):
		var s: Vector3 = Vector3(lerpf(c.position.x, meta.x, float(i) / float(pasos)), c.position.y, lerpf(c.position.z, meta.z, float(i) / float(pasos)))
		if _llegado(s, celda):
			return true
		if not c._puede_estar_desde(previo, s, false, false):
			return false
		previo = s
	return true

## Busca la casilla de agua más cercana a la que llegue en línea recta. Devuelve false (y `sin_agua = true`) si no hay ninguna.
func _planear() -> bool:
	var c: Combate3D = _c
	var lado: int = Terreno3D.lado_del_mapa()
	var yo: Vector2i = Terreno3D.celda_de(c.position)
	var cand: Array = []
	for y in range(maxi(0, yo.y - RADIO_BUSQUEDA_CAS), mini(lado, yo.y + RADIO_BUSQUEDA_CAS + 1)):
		for x in range(maxi(0, yo.x - RADIO_BUSQUEDA_CAS), mini(lado, yo.x + RADIO_BUSQUEDA_CAS + 1)):
			var q := Vector2i(x, y)
			if Terreno3D.es_agua(q):
				cand.append([_distancia_a_celda(c.position, q), q])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var probadas: int = 0
	for k in cand:
		if probadas >= MAX_CANDIDATAS:
			break
		probadas += 1
		if _camino_libre(k[1] as Vector2i):
			celda_charca = k[1] as Vector2i
			sin_agua = false
			return true
	sin_agua = true
	return false

## ¿Está yendo a beber (o bebiendo)? Combate3D le deja la IA aunque de camino pierda de vista a la jugadora («busca»).
func en_marcha() -> bool:
	return estado != Modo.LIBRE

## Lo llama `Combate3D._ia` en «persigue»: devuelve true si él lleva el movimiento este fotograma (va hacia la charca) y false si sigue la IA de siempre.
func ia(delta: float, vel: float) -> bool:
	var c: Combate3D = _c
	if _margen_entrada > 0.0:
		_margen_entrada = maxf(0.0,_margen_entrada-delta)
		c.moviendo = 0
		if _margen_entrada <= 0.0 and is_instance_valid(c.jugador):
			seq_mirar(1.0)
			c._conjurar()
			c._cd_raices = maxf(c._cd_raices,c._t_conjuro+0.6)
		return true
	if anclado() and is_instance_valid(c.jugador) and c._dist(c.jugador.position) > Combate3D.RADIO_SOLTAR:
		c.moviendo = 0
		_parar_pesado()
		return true
	if _t_alerta > 0.0 and estado == Modo.LIBRE and c.jugador != null and is_instance_valid(c.jugador):
		# 1/12 (Pablo, apertura de la presentación): ella puede estar más lejos de RADIO_SOLTAR (la fila de disparo está a ~11,5 u): sin esto la perdería de vista en el acto y volvería a casa.
		# Durante T_ALERTA_APERTURA s, o hasta que esté a tiro de su IA de siempre, la sigue andando hacia ella (y las raíces, con recarga a cero, salen en cuanto la tenga a RADIO_SOLTAR).
		_t_alerta -= delta
		if c._dist(c.jugador.position) > Combate3D.RADIO_SOLTAR - 1.0:
			c.objetivo = c.jugador
			c.estado = "persigue"
			c.vista_perdida = 0.0
			var d_a: Vector3 = c.jugador.position - c.position
			d_a.y = 0.0
			var dir_a: Vector3 = d_a.normalized()
			c.mirada = dir_a
			c._carga = 0.0
			c.moviendo = 1
			c._v_avance = c.v_base("run") * vel
			c._modo_marcha = ""
			c._mover_paso(dir_a * c._v_avance * delta, false, false)
			return true
		_t_alerta = 0.0
	if estado == Modo.LIBRE:
		if fase != 2 or not _quiere:
			return false
		if not _planear():
			_quiere = false                      # sin agua (o sin camino): nada raro; lo vuelve a intentar dentro de T_IR_A_CHARCA s
			_t_charca = 0.0
			return false
		estado = Modo.A_CHARCA
		_t_camino = 0.0
		_t_atasco = 0.0
		c.texto("¡Va a beber!", Color(0.45, 0.8, 1.0), 0.3)
		PlayLog.event("elemental_jefe_va_a_beber", {"celda": [celda_charca.x, celda_charca.y], "vida": snappedf(c.health, 0.1)})
	if estado != Modo.A_CHARCA:
		return estado == Modo.BEBIENDO
	_t_camino += delta
	if _t_camino > T_CAMINATA_MAX:
		_abandonar("tarda")
		return false
	var muros: Dictionary = celdas_de_muro_de_fuego()
	if _llegado(c.position, celda_charca):
		if _muro_en_el_trago(muros):
			_no_puede_beber()                    # un muro de fuego cubre la charca o el sitio donde bebe: se queda ahí plantado hasta que se apague (o se canse)
			c.moviendo = 0
			return true
		_empezar_a_beber()
		return true
	var meta: Vector3 = Terreno3D.centro_de(celda_charca, c.position.y)
	var d: Vector3 = meta - c.position
	d.y = 0.0
	var dir: Vector3 = d.normalized()
	c.mirada = dir
	c._carga = 0.0
	if not muros.is_empty() and not muros.has(Terreno3D.celda_de(c.position)) and muros.has(Terreno3D.celda_de(c.position + dir * (_radio() + FRENO_MURO))):
		c.moviendo = 0                           # frenado delante del muro de fuego: no lo cruza por su propio pie
		_t_atasco = 0.0
		_no_puede_beber()
		return true
	c.moviendo = 1                               # el elemental anda siempre (no tiene clip de correr)
	c._v_avance = c.v_base("run") * vel
	c._modo_marcha = ""
	var antes: Vector3 = c.position
	c._mover_paso(dir * c._v_avance * delta, false, false)
	if antes.distance_to(c.position) < c._v_avance * delta * 0.25:
		_t_atasco += delta
		if _t_atasco > T_ATASCO:
			_abandonar("atascado")
			return false
	else:
		_t_atasco = 0.0
	return true

func _empezar_a_beber() -> void:
	var c: Combate3D = _c
	estado = Modo.BEBIENDO
	var meta: Vector3 = Terreno3D.centro_de(celda_charca, c.position.y)
	var d: Vector3 = meta - c.position
	d.y = 0.0
	if d.length() > 0.01:
		c.mirada = d.normalized()
	c.moviendo = 0
	c._ataque = T_BEBER + 0.05                   # el mismo bloqueo que el conjuro: ni anda ni pega mientras bebe
	c._t_anim = T_BEBER + 0.05
	c.anim_orden = "cast"
	c._ataque_id += 1
	_id_ataque = c._ataque_id
	_t_beber = T_BEBER
	c.get_node("SonidoElemental").call("empezar_bebida")

## Mientras va a beber o bebe: ¿algo lo interrumpe?
func cortar_bebida() -> void:
	if estado == Modo.BEBIENDO:
		_abandonar("flecha de fuego")
		_c._aturdido_v2 = true
		_c._aturdir(1.2)

func _vigilar_charca(delta: float, caida: float) -> void:
	var c: Combate3D = _c
	if c.stun_timer > 0.0 or c.congelado > 0.0 or c._fase_empuje != Combate3D.FASE_NINGUNA or c.interrupcion > 0.0:
		_abandonar("aturdido")
		return
	if caida >= DANO_ABANDONA:
		_abandonar("golpe")
		return
	if estado == Modo.A_CHARCA:
		if c.estado != "persigue" and c.estado != "busca":
			_abandonar("sin objetivo")             # la perdió del todo (vuelve a casa)
		return
	# BEBIENDO
	if c._ataque_id != _id_ataque:
		_abandonar("cortado")                    # algo canceló el clip (`_cancelar_ataque` cambia el id)
		return
	_t_beber -= delta
	if _t_beber <= 0.0:
		if _muro_en_el_trago(celdas_de_muro_de_fuego()):
			_no_puede_beber()
			_abandonar("muro de fuego")          # le han puesto el muro mientras bebía: no se cura
			return
		estado = Modo.LIBRE
		_quiere = false
		_t_charca = 0.0
		charcas_bebidas += 1
		c.get_node("SonidoElemental").call("parar_bebida")
		c._agua_elemental()                      # cura ELEM_CURA_AGUA y crece la primera vez
		PlayLog.event("elemental_jefe_bebe", {"vida": snappedf(c.health, 0.1), "celda": [celda_charca.x, celda_charca.y]})

func _abandonar(motivo: String) -> void:
	if estado == Modo.LIBRE:
		return
	var c: Combate3D = _c
	var bebiendo: bool = estado == Modo.BEBIENDO
	c.get_node("SonidoElemental").call("parar_bebida")
	estado = Modo.LIBRE
	_quiere = false
	_t_charca = 0.0                              # no insiste hasta dentro de T_IR_A_CHARCA s
	abandonos += 1
	if bebiendo:
		c._cancelar_ataque()
		c.texto("¡Interrumpido!", Color(0.9, 0.9, 1.0), 0.3)
	PlayLog.event("elemental_jefe_abandona_charca", {"motivo": motivo})


# ---------------------------------------------------------------------------------------------------------------------
#  4 · Muro de fuego
# ---------------------------------------------------------------------------------------------------------------------

func anclado() -> bool:
	if fase != 1:
		return false
	for v in _c._vides:
		if is_instance_valid(v) and v.fase in [Enredadera3D.Fase.VIVA, Enredadera3D.Fase.BROTANDO]:
			return true
	return false

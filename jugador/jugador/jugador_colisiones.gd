@abstract
# Jugador3D, capa 3 de 9: colisiones y altura: casilla y nivel, choque contra paredes, gravedad, salto, caídas, plataformas, pilares y nado.
extends "res://jugador/jugador/jugador_efectos.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func recibir_dano(cantidad: float, desde: Vector3 = Vector3.ZERO, atraviesa_guardia: bool = false) -> void

## 11/12 (MS-360): hasta qué altura de pies se puede entrar en otra casilla. En el suelo, lo de siempre; en el aire, además, nunca más alto que el suelo del despegue
## + TOLERANCIA_SUELO (saltando no se sube a +1), salvo `sube_saltando_nivel`. `extra` = lo que se suma al salir de un cauce hondo.
func _y_entrada_max(extra: float) -> float:
	var y: float = position.y + (TOLERANCIA_SUELO if en_suelo else TOLERANCIA_AIRE) + extra
	if not en_suelo and not sube_saltando_nivel:
		y = minf(y, _y_apoyo + TOLERANCIA_SUELO + extra)
	return y

func y_pies_actual() -> float:
	var c: Vector2i = Terreno3D.celda_de(position)
	return Terreno3D.alto_agua if nadando else Terreno3D.y_pies(c)

## ¿Está el jugador en esa casilla? Impide construir tierra debajo de él.
func ocupa(c: Vector2i) -> bool:
	return Terreno3D.celda_de(position) == c

func nivel_actual() -> int:
	return Terreno3D.altura_en(Terreno3D.celda_de(position))


## =====================================================================================================
##  Vida
## =====================================================================================================

func elevar(altura_u: float, dt: float = 0.016) -> void:
	if muerto or nadando:
		return
	var objetivo: float = Terreno3D.y_pies(Terreno3D.celda_de(position)) + altura_u
	if position.y >= objetivo - 0.02:
		return
	en_suelo = false
	_y_apoyo = maxf(_y_apoyo, position.y)       # 11/12 (MS-360): lo que alza un hechizo sí cuenta como apoyo: desde el pilar se pasa a la casilla alta
	vy = clampf((objetivo - position.y) / maxf(dt, 0.001), 0.0, ELEVAR_VY_MAX)       # sube justo lo que le falta para la cima (sin arrastrar la inercia más allá de ella)

func _mover_con_choque(paso: Vector3) -> void:
	for v in [paso, Vector3(paso.x, 0.0, 0.0), Vector3(0.0, 0.0, paso.z)]:
		var candidato: Vector3 = v
		if candidato.length_squared() < 0.00000001:
			continue
		if not nadando and is_inside_tree():
			for tejido in get_tree().get_nodes_in_group("paso_zarcillos"):
				candidato = tejido.ajustar_paso(position, candidato)
		var destino: Vector3 = position + candidato
		if candidato.length() > 0.0001 and _puede_estar(destino):
			position.x = destino.x
			position.z = destino.z
			return

## ¿Cabe el jugador (de pie, a su altura actual) en esa posición?
## 11/12/2026: con cuerpo. Antes se miraba solo el centro y se medía que llegaba a 1 cm de cualquier pared de terraza, muro o casa: medio cuerpo
## dentro de la roca. Ahora, además del centro, los cuatro puntos a RADIO_CUERPO en x y z no pueden caer en una casilla que sea pared para ella
## (cerrada, o más alta de lo que sube). Hacia abajo no cuenta: por un borde se sigue cayendo con el centro. Si ya estaba metida, puede salir.
func _puede_estar(p: Vector3) -> bool:
	if not _puede_estar_centro(p):
		return false
	if nadando or not _caida_plataforma.is_empty():
		return true
	for off in [Vector3(RADIO_CUERPO, 0, 0), Vector3(-RADIO_CUERPO, 0, 0), Vector3(0, 0, RADIO_CUERPO), Vector3(0, 0, -RADIO_CUERPO)]:
		if Terreno3D.celda_de(p + (off as Vector3)) == Terreno3D.celda_de(position):
			continue                     # la casilla de la que sale (aunque esté cerrada: un hechizo la cerró con ella dentro)
		if _es_pared(p + (off as Vector3), p) and not _es_pared(position + (off as Vector3), position):
			return false
	return true

## ¿El punto `q` del cuerpo (de quien tiene el centro en `centro`) cae en una casilla que es pared para la jugadora?
func _es_pared(q: Vector3, centro: Vector3) -> bool:
	var cq: Vector2i = Terreno3D.celda_de(q)
	var cc: Vector2i = Terreno3D.celda_de(centro)
	if cq == cc:
		return false
	if Terreno3D.es_parcial(cq, true):
		return false                     # objetos con contorno (barriles, rompibles…): ya los mira su huella
	if Terreno3D.es_vacio(cq) or Terreno3D.es_agua(cq):
		return false                     # precipicio y agua no son pared: el centro decide (se cae o no se entra)
	if not Terreno3D.pisable(cq, _nivel_en(cc), true, maxi(MAX_NIVELES_SUBIBLES, tope_niveles_nivel), nado_permitido, false):
		return true
	var extra: float = 0.0
	if Terreno3D.es_hueco_cauce(cc) and not Terreno3D.es_hueco_cauce(cq):
		extra = Terreno3D.LECHO_AGUA + (Terreno3D.alto_suelo - Terreno3D.alto_agua)
	return Terreno3D.y_pies(cq) + CUESTAS.altura(q) > _y_entrada_max(extra)

## El nivel desde el que pisa en la casilla `c` (la suya). 22/12: sobre una plataforma que sube (el contrapeso), el que marca su altura, no el del suelo de debajo.
func _nivel_en(c: Vector2i) -> int:
	if Terreno3D.plataformas_tierra.has(c):
		return maxi(Terreno3D.altura_en(c), roundi((float(Terreno3D.plataformas_tierra[c]) - Terreno3D.alto_suelo) / Terreno3D.ALTO_NIVEL))
	return Terreno3D.altura_en(c)

func _puede_estar_centro(p: Vector3) -> bool:
	if not _caida_plataforma.is_empty():
		return false
	if TroncoEstanque3D.bloquea_a(p, position.y) and not TroncoEstanque3D.bloquea_a(position, position.y):
		return false                       # 22/10: el tronco del estanque (aún en el fondo del cauce) no se atraviesa
	if Terreno3D.choca_jamba(p) and not Terreno3D.choca_jamba(position):
		return false                       # 7/12 (MS-174 A): las jambas de la puerta del pack no se atraviesan (si ya estaba dentro, puede salir)
	var c: Vector2i = Terreno3D.celda_de(p)
	var actual: Vector2i = Terreno3D.celda_de(position)
	var parcial: bool = Terreno3D.es_parcial(c, true)      # 12/11: también el contorno del modelo de los objetos (rompibles, barriles, bloques…), no su casilla entera
	if c == actual:
		if parcial and Terreno3D.choca_huella(c, p) and not Terreno3D.choca_huella(c, position):
			return false                   # dentro de una casilla bloqueada solo se roza lo que no es el objeto
		return Terreno3D.en_mapa(c) or Terreno3D.plataformas_tierra.has(c)
	if parcial and Terreno3D.choca_huella(c, p):
		return false
	var nivel: int = _nivel_en(actual)
	if not Terreno3D.pisable(c, nivel, true, maxi(MAX_NIVELES_SUBIBLES, tope_niveles_nivel), nado_permitido or nadando, parcial):
		return false
	if nadando:
		return Terreno3D.altura_en(c) == 0          # del agua solo se sale a suelo llano
	var y_dest: float = Terreno3D.y_pies(c) + CUESTAS.altura(p)      # 22/12: una rampa no se sube por el costado
	var extra: float = 0.0
	if Terreno3D.es_hueco_cauce(actual) and not Terreno3D.es_hueco_cauce(c):
		extra = Terreno3D.LECHO_AGUA + (Terreno3D.alto_suelo - Terreno3D.alto_agua)   # 15/10: de una cuenca vacía se sale trepando el borde (un pozo de 0,94 u). 22/10: igual del cauce hondo
	return y_dest <= _y_entrada_max(extra)

## 22/12/2026 (caídas, `Choques.CAIDAS`): un nivel se salta sin más; desde dos, duele. Nunca la mata.
func _duele_la_caida(h: float) -> void:
	var n: int = Choques.niveles(h)
	if not Choques.CAIDAS or n < 2 or vida <= 1.0:
		return
	caidas_con_dano += 1
	PlayLog.event("caida_jugadora", {"niveles": n})
	recibir_dano(minf(Choques.DANO_CAIDA_ELLA * float(n - 1), vida - 1.0), position, true)

func _vertical(delta: float, salto: bool) -> void:
	var c: Vector2i = Terreno3D.celda_de(position)
	if not _caida_plataforma.is_empty():
		if c != _caida_plataforma["celda"] or Terreno3D.plataformas_tierra.has(c):
			_caida_plataforma.clear()
		else:
			vy -= GRAVEDAD * delta
			position.y += vy * delta
			if position.y <= float(_caida_plataforma["fondo"]):
				_volver_a_suelo_seguro(c)
			_salto_antes = salto
			return
	var agua: bool = Terreno3D.se_nada(c)          # el canal de ruinas con agua se vadea (P3): es_agua, pero no se nada

	if nadando:
		if not agua:
			_cambiar_nado(false)                       # tocó suelo, puente o hielo: sale
			position.y = Terreno3D.y_pies(c)
		else:
			# 15/10: se flota en la superficie que diga el mundo (en una cuenca, la de la simulación: sube y baja con el nivel).
			position.y = move_toward(position.y, Terreno3D.superficie_agua(c) - HUNDIDO, 3.0 * delta)
			vy = 0.0
			en_suelo = true
			_y_apoyo = position.y
			_salto_antes = salto
			return

	var suelo: float = Terreno3D.y_pies(c) + Terreno3D.realce_en(position)      # 4/11: encima de una piedra o un tronco bajo, los pies suben (no bloquean: ver ColisionPieza.REALCE)
	if Terreno3D.letra_de(c) == "b" and is_inside_tree() and not Terreno3D.plataformas_tierra.has(c):
		for tejido in get_tree().get_nodes_in_group("paso_zarcillos"):
			suelo = tejido.altura_apoyo(position, suelo)
	if en_suelo:
		if position.y > suelo + TOLERANCIA_SUELO:
			en_suelo = false                           # se acabó el suelo (bloque caducado): cae
			vy = 0.0
		else:
			# 22/10 (cauce hondo): salir de un foso es TREPAR (mide 0,94 u): más despacio que el escalón de menos de 0,55 u que se sube de un paso.
			if suelo > position.y + TOLERANCIA_SUELO:
				_trepando = true
			elif suelo <= position.y + 0.01:
				_trepando = false
			position.y = move_toward(position.y, suelo, (TASA_TREPAR if _trepando else 9.0) * delta)
			if salto and not _salto_antes and absf(position.y - suelo) < 0.05:
				vy = VEL_SALTO
				en_suelo = false
				saltos += 1
				_despego_saltando = true
				Sfx.play(self, "salto")     # 13/11 (inventario SFX): antes no sonaba
	if not en_suelo:
		vy -= GRAVEDAD * delta
		position.y += vy * delta
		if position.y <= suelo and vy <= 0.0:
			if vy <= -Sensacion3D.VY_POLVO_CAIDA and not agua:
				Sensacion3D.polvo(mundo, Vector3(position.x, suelo, position.z), Sensacion3D.POLVO_CAIDA)     # gamefeel lote 2: cae de alto
			if not agua:
				Sfx.play(self, "aterrizar")     # 13/11 (inventario SFX): antes no sonaba
				Caminar3D.aterrizar(self, vy)     # gamefeel W1: el cuerpo se aplasta un poco al tocar suelo
			position.y = suelo
			vy = 0.0
			en_suelo = true
			if agua:
				_cambiar_nado(true)
			else:
				_duele_la_caida(_y_apoyo - suelo)
	if en_suelo:
		_y_apoyo = position.y                  # 11/12 (MS-360): el suelo del despegue, para no subir a +1 saltando
	_salto_antes = salto
	# Por si algo ha cambiado el suelo justo debajo (el hielo se derrite bajo los pies ya apoyados)
	if en_suelo and agua and not nadando and position.y <= Terreno3D.superficie_agua(c) + 0.3:
		_cambiar_nado(true)

## `fijo`: vuelve a `anclaje` sin buscar la casilla pisable más cercana, que puede ser la tabla de al lado, también a punto de caer (29/12/2026, pasarela de raíces).
func caer_de_plataforma(celda: Vector2i, anclaje: Vector2i, fijo: bool = false) -> void:
	var fondo: float = position.y - 0.9
	if not Terreno3D.es_vacio(celda) and Terreno3D.es_agua(celda):
		fondo = minf(Terreno3D.superficie_agua(celda), position.y - 0.45)
	_caida_plataforma = {"celda": celda, "anclaje": anclaje, "fondo": fondo, "fijo": fijo}
	en_suelo = false
	vy = minf(vy, 0.0)

func _volver_a_suelo_seguro(desde: Vector2i) -> void:
	var a_la_sima: bool = Terreno3D.es_vacio(desde)
	var destino: Vector2i = _caida_plataforma["anclaje"]
	var distancia: int = 2147483647
	var lado: int = 0 if bool(_caida_plataforma.get("fijo", false)) else Terreno3D.lado_del_mapa()
	for z in range(lado):
		for x in range(lado):
			var c := Vector2i(x, z)
			var d: int = (c - desde).length_squared()
			if d >= distancia:
				continue
			if not Terreno3D.plataformas_tierra.has(c):
				if Terreno3D.es_agua(c) or not Terreno3D.pisable(c, 0, true, maxi(MAX_NIVELES_SUBIBLES, tope_niveles_nivel), false):
					continue
			destino = c
			distancia = d
	_caida_plataforma.clear()
	position = Terreno3D.centro_de(destino, Terreno3D.y_pies(destino))
	vy = 0.0
	en_suelo = true
	if a_la_sima:
		PlayLog.event("cae_sima", {"celda": [desde.x, desde.y], "vuelve_a": [destino.x, destino.y]})
		recibir_dano(DANO_SIMA, Vector3.ZERO, true)        # sin empuje (desde = 0) y sin que la guardia lo pare

func _cambiar_nado(n: bool) -> void:
	if nadando == n:
		return
	nadando = n
	if n:
		caidas_al_agua += 1
		PlayLog.event("nada", {"celda": [Terreno3D.celda_de(position).x, Terreno3D.celda_de(position).y]})
		if lanz != null:
			lanz.avisar("Nadas: lento y sin lanzar", Color(0.6, 0.85, 1.0))
	else:
		PlayLog.event("sale_del_agua")
		Sfx.play(self, "chapoteo")     # 13/11 (inventario SFX): antes no sonaba
	nado_cambiado.emit(n)

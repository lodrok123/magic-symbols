@abstract
# HechizoVivo · golpes del proyectil: a quién toca en vuelo, cuándo llega el golpe al modelo y los cruces con zonas de otro hechizo.
extends "res://magia/hechizo_vivo/hechizo_vivo_volumen.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _afinable(c: Vector2i, con_rebote: bool = false) -> bool
@abstract func _sonar_impacto_vuelo(causa: String, en: Vector3 = Vector3.INF) -> void
@abstract func _terminar_o_volver(causa: String) -> void
@abstract func _choca_enemigos() -> bool
@abstract func _terminar(causa: String) -> void
@abstract func _actualizar_sonido_vuelo() -> void
@abstract func _pos_lanzador() -> Vector3

## 13/12/2026 · ¿Se aplaza el golpe a `obj`? Sí cuando es un objeto (no un enemigo) de una casilla sólida de forma conocida a la que el proyectil está a punto de entrar: su área asoma de la
## casilla y el golpe saltaría antes de tocar el modelo. Queda anotado y se da al llegar (`_dar_aplazados`).
func _aplazar(obj: Node) -> bool:
	if _parando or not (obj is Node3D) or obj is Combate3D or _tramo_celda != SIN_TRAMO:
		return false
	var c: Vector2i = Lanzador3D.celda_de(_pos_objeto(obj as Node3D))
	var aqui: Vector2i = Lanzador3D.celda_de(p)
	if c == aqui or not Lanzador3D.en_mapa(c) or not _solida_vuelo(c) or not _afinable(c):
		return false
	var d := Vector3(v.x, 0.0, v.z)
	if d.length() < 0.001:
		return false
	d = d.normalized()
	for k in range(1, 13):                             # ¿es `c` la primera casilla en la que va a entrar?
		var q: Vector2i = Lanzador3D.celda_de(p + d * (float(k) * 0.1 * Terreno3D.casilla))
		if q != aqui:
			if q != c:
				return false
			_aplazados[obj.get_instance_id()] = obj
			return true
	return false

## Da los golpes aplazados, como los habría dado al llegar al borde: uno por objeto, y si pasa de `perfora` acaba de «golpe» en el sitio del objeto.
func _dar_aplazados() -> void:
	if _aplazados.is_empty():
		return
	var lista: Array = _aplazados.values()
	_aplazados = {}
	for obj in lista:
		if not activo:
			return
		if not is_instance_valid(obj) or golpeados.has((obj as Object).get_instance_id()) or not (obj as Object).has_method("on_spell_hit") or fuera_de_juego(obj):
			continue
		golpeados[(obj as Object).get_instance_id()] = true
		golpes_dados += 1
		_golpear_en_vuelo(obj as Node3D)
		if not volviendo and golpes_dados > h.perfora:
			_sitio_golpe = _pos_objeto(obj as Node3D)
			_contacto_celdas = [Lanzador3D.celda_de(_sitio_golpe)]
			_bebido = _lo_bebe(obj)
			motivo_choque = "golpe_aplazado:" + _nombre_obj(obj)
			_terminar_o_volver("golpe")
			return
		_sonar_impacto_vuelo("golpe", _pos_objeto(obj as Node3D))

## ---- 20/12/2026 · EL GOLPE LLEGA AL MODELO (revisión de colisiones fantasma) ----
## El área de muchos objetos es mayor que su modelo (la de un recolectable es la de recogerlo; la de una caldera, un brote o un nexo, una caja de casilla): el
## proyectil los golpeaba y se paraba en el aire, hasta más de 1 u antes de tocarlos. Ahora, si al entrar en su área el proyectil aún no toca la planta del modelo
## (la caja de sus mallas visibles), el golpe espera: se da al tocarla o, si la recta no llega a tocarla, en el punto más cercano (nunca se pierde un golpe que antes se daba).
## Los enemigos no esperan (su radio ya es su cuerpo). Los objetos sin mallas (nubes, vapor) tampoco.
static var GOLPE_EN_MODELO: bool = true

const MARGEN_MODELO_U: float = 0.1           ## u de más con que se da por tocada la planta del modelo

var _pend_modelo: Dictionary = {}             ## instance_id -> [obj, distancia del paso anterior]

var _solo_en_celdas: Array = []              ## mientras para contra casillas sólidas: solo se golpea lo que está en ellas

var _normal_golpe := Vector3.ZERO

var _p_impacto: Vector3 = Vector3.INF         ## dónde se VE el impacto de un golpe: el punto del modelo del objeto más cercano al proyectil (INF = `p`)

## Fijar el contacto antes de que el daño mueva al enemigo o añada mallas de estado.
## Los eventos y la materia conservan su ancla lógica, también cuando perfora.
func _golpear_en_vuelo(obj: Node3D) -> void:
	_normal_golpe = Vector3.ZERO
	_p_impacto = _punto_en_modelo(obj) if (not volviendo and golpes_dados > h.perfora) or h.efecto_impacto != "" else Vector3.INF
	_golpear(obj, v.normalized(), _pos_objeto(obj), p, _p_impacto)

## El punto de la caja del modelo de `obj` más cercano al proyectil (INF si no tiene mallas): donde se dibuja el impacto de un golpe.
func _punto_en_modelo(obj: Node3D) -> Vector3:
	if not GOLPE_EN_MODELO or obj == null:
		return Vector3.INF
	# Las mallas de estados (p. ej. fuego al recibir el golpe) aparecen después
	# del contacto. En los enemigos el impacto visual se posa en la cápsula del cuerpo.
	if obj is Combate3D and is_instance_valid(obj._col) and obj._col.shape is CapsuleShape3D:
		var capsula := obj._col.shape as CapsuleShape3D
		var tf: Transform3D = obj._col.global_transform
		tf.origin += _pos_objeto(obj) - obj.global_position
		var local: Vector3 = tf.affine_inverse() * p
		var eje := maxf(0.0, capsula.height * 0.5 - capsula.radius)
		var centro := Vector3(0,clampf(local.y,-eje,eje),0)
		var radial := local - centro
		# Si el paso acabó dentro, usar el lado de entrada, incluso al atravesar el eje.
		if radial.length_squared() < capsula.radius * capsula.radius:
			var entrada := tf.affine_inverse() * _p_previa
			var interior := local
			for _i in range(10):
				var medio := entrada.lerp(interior, 0.5)
				var eje_medio := Vector3(0, clampf(medio.y, -eje, eje), 0)
				if medio.distance_squared_to(eje_medio) < capsula.radius * capsula.radius:
					interior = medio
				else:
					entrada = medio
			centro = Vector3(0, clampf(entrada.y, -eje, eje), 0)
			radial = entrada - centro
		if radial.is_zero_approx():
			radial = tf.basis.inverse() * (-v)
		if radial.is_zero_approx():
			radial = Vector3.RIGHT
		_normal_golpe = (tf.basis.inverse().transposed() * radial).normalized()
		return tf * (centro + radial.normalized() * capsula.radius)
	var b: AABB = caja_modelo(obj)
	if _vias.has(obj) or _enemigos_previstos.has(obj):
		b.position += _pos_objeto(obj) - obj.global_position
	if b.size == Vector3.ZERO:
		return Vector3.INF
	return Vector3(clampf(p.x, b.position.x, b.end.x), clampf(p.y, b.position.y, b.end.y), clampf(p.z, b.position.z, b.end.z))

## Distancia en planta del centro del proyectil a la planta del modelo de `obj` (0 dentro; -1 si no se sabe: sin mallas).
func _dist_modelo(obj: Node3D, q: Vector3) -> float:
	var r: Rect2 = planta_modelo(obj)
	if _vias.has(obj):
		q -= _pos_objeto(obj) - obj.global_position
	if r.size == Vector2.ZERO:
		return -1.0
	var dx: float = maxf(maxf(r.position.x - q.x, 0.0), q.x - r.end.x)
	var dz: float = maxf(maxf(r.position.y - q.z, 0.0), q.z - r.end.y)
	return Vector2(dx, dz).length()

## ¿Espera el golpe a `obj` (aún no toca su modelo)? Si espera, lo apunta en `_pend_modelo` y `_dar_pendientes_modelo` lo dará.
func _esperar_modelo(obj: Node) -> bool:
	if not GOLPE_EN_MODELO or _parando or not (obj is Node3D) or obj is Combate3D or _tramo_celda != SIN_TRAMO:
		return false
	var id: int = obj.get_instance_id()
	if _pend_modelo.has(id):
		return true
	var d: float = _dist_modelo(obj as Node3D, p)
	if d < 0.0 or d <= _radio_u + MARGEN_MODELO_U:
		return false
	_pend_modelo[id] = [obj, d]
	return true

## Da los golpes que esperaban al modelo: al tocarlo, o al empezar a alejarse de él (ya pasó por el punto más cercano). `todos`: al acabar, los que queden.
func _dar_pendientes_modelo(todos: bool = false) -> void:
	if _pend_modelo.is_empty():
		return
	for id in _pend_modelo.keys():
		if not activo:
			return
		if not _pend_modelo.has(id):
			continue
		var e: Array = _pend_modelo[id]
		var obj: Object = e[0]
		if not is_instance_valid(obj) or golpeados.has(id) or fuera_de_juego(obj):
			_pend_modelo.erase(id)
			continue
		var d: float = _dist_modelo(obj as Node3D, p)
		if not todos and d > _radio_u + MARGEN_MODELO_U and d < float(e[1]) - 0.001:
			e[1] = d
			continue
		_pend_modelo.erase(id)
		golpeados[id] = true
		golpes_dados += 1
		_golpear_en_vuelo(obj as Node3D)
		if not volviendo and golpes_dados > h.perfora:
			_sitio_golpe = _pos_objeto(obj as Node3D)
			_contacto_celdas = [Lanzador3D.celda_de(_sitio_golpe)]
			_bebido = _lo_bebe(obj)
			motivo_choque = "golpe_modelo:" + _nombre_obj(obj)
			_terminar_o_volver("golpe")
			return
		_sonar_impacto_vuelo("golpe", _pos_objeto(obj as Node3D))

## Los objetos que no están en los grupos (pulsadores, antorchas, barriles, compuertas, tótems…) son Area3D en la capa reactiva: se encuentran con un rayo del tramo
## recorrido, como hacía `trazar`. Un objeto activable detiene el proyectil (más allá de `perfora`); una barrera que bloquea proyectiles también.
func _golpes_areas(desde: Vector3, hasta: Vector3) -> void:
	if not activo or not _choca_enemigos() or lanz == null or lanz.mundo == null:          # sin lanzador o sin mundo (pruebas del VFX) no hay a quién golpear: se salta
		return
	var plano: Vector3 = Vector3(hasta.x - desde.x, 0.0, hasta.z - desde.z)
	var largo: float = plano.length()
	if largo < 0.0001:
		return
	var c: Vector2i = Lanzador3D.celda_de(desde)
	var y: float = desde.y if (h.gravedad != 0.0 or absf(v.y) > 0.01) else ((Lanzador3D.y_pies(c) + Terreno3D.ALTO_NIVEL * 0.5) if Terreno3D.en_mapa(c) else desde.y)
	if not Terreno3D.terrazas_suelo.is_empty() and h.gravedad == 0.0:
		y = Terreno3D.suelo_magia(desde) + Terreno3D.ALTO_NIVEL * 0.5      # 22/12: en una rampa, sobre el suelo inclinado
	var espacio: PhysicsDirectSpaceState3D = lanz.mundo.get_world_3d().direct_space_state
	for hit in _areas_vuelo(espacio, Vector3(desde.x, y, desde.z), plano / largo, largo):
		var obj: Node = hit["obj"]
		if not is_instance_valid(obj) or golpeados.has(obj.get_instance_id()):
			continue
		if not _solo_en_celdas.is_empty() and obj is Node3D and not _solo_en_celdas.has(Lanzador3D.celda_de(_pos_objeto(obj as Node3D))):
			continue
		if obj.has_method("bloquea_proyectiles") and bool(obj.call("bloquea_proyectiles", lanz)):
			if obj is Node3D:
				_contacto_celdas = [Lanzador3D.celda_de(_pos_objeto(obj as Node3D))]
			motivo_choque = "bloquea_proyectiles:" + _nombre_obj(obj)
			_terminar_o_volver("muro")
			return
		if not obj.has_method("on_spell_hit") or fuera_de_juego(obj):
			continue
		# 28/12/2026 (playtest de la tapadera): el vapor es AIRE y no para nada. Su caja (4,2 u) se comía las flechas que la cruzaban. El frío y el viento le hacen lo suyo y siguen.
		if obj is VaporRio:
			if not seco and Lanzador3D.reacciona_a(obj, data, v.normalized(), h):
				golpeados[obj.get_instance_id()] = true
				_golpear_en_vuelo(obj as Node3D)
			continue
		if obj.has_method("acepta_proyectil") and not obj.call("acepta_proyectil", elemento):
			continue
		if _esperar_modelo(obj):
			continue                                   # 20/12/2026: su área llega antes que su modelo: el golpe se da al tocar el modelo
		if _aplazar(obj):
			continue                                   # 13/12/2026: su área asoma de la casilla en la que va a entrar: el golpe se da al tocar el modelo
		golpeados[obj.get_instance_id()] = true
		golpes_dados += 1
		_golpear_en_vuelo(obj as Node3D)
		if not volviendo and golpes_dados > h.perfora:
			_sitio_golpe = _pos_objeto(obj as Node3D)
			_contacto_celdas = [Lanzador3D.celda_de(_sitio_golpe)]
			_bebido = _lo_bebe(obj)
			motivo_choque = "golpe_area:" + _nombre_obj(obj)
			_terminar_o_volver("golpe")
			return
		_sonar_impacto_vuelo("golpe", _pos_objeto(obj as Node3D))

## Golpea (una vez por objeto y tramo) a los reactivos y enemigos cuya casilla está en `celdas`. Solo se usa al chocar con una casilla sólida.
func _golpear_celdas(celdas: Array) -> void:
	if not _choca_enemigos() or lanz == null or not lanz.is_inside_tree():             # sin lanzador en el árbol (pruebas del VFX) se salta el golpe de casillas
		return
	for grupo in ["combate3d", "reactivo3d"]:
		for obj in lanz.get_tree().get_nodes_in_group(grupo):
			if fuera_de_juego(obj) or golpeados.has((obj as Object).get_instance_id()):
				continue
			if not celdas.has(Lanzador3D.celda_de(_pos_objeto(obj as Node3D))):
				continue
			golpeados[(obj as Object).get_instance_id()] = true
			golpes_dados += 1
			_golpear(obj, v.normalized(), _pos_objeto(obj as Node3D), p)

## B5: las zonas vivas de hechizo que ocupan la casilla `c`: elemento -> [zonas]. Son las ZonaV2 con pulso del lanzador (llama, campo) y los charcos de `Lanzador3D.zonas_cruce`. Una zona que ya se
## está borrando no cuenta (el fuego que acaba de apagarse no enciende el viento).
static func zonas_en(lanzador: Lanzador3D, c: Vector2i) -> Dictionary:
	var r: Dictionary = {}
	for lista in [lanzador._zonas_v2, lanzador.zonas_cruce]:
		for z in lista:
			if not is_instance_valid(z) or (z as Node).is_queued_for_deletion() or not (z as Lanzador3D.ZonaV2).celdas.has(c):
				continue
			var e: String = (z as Lanzador3D.ZonaV2).elemento
			if not r.has(e):
				r[e] = []
			(r[e] as Array).append(z)
	return r

## B5: al ENTRAR en una casilla nueva, mira si la ocupa una zona de otro hechizo con la que haya cruce (`CRUCES`). Solo al entrar: un proyectil lento que tarda tres fotogramas en salir de una
## casilla no se transforma tres veces. Un cruce por casilla (el primero de la fila de su elemento).
func _cruzar_zonas() -> void:
	if lanz == null or not lanz.is_inside_tree() or not CRUCES.has(elemento):
		return
	var c: Vector2i = Lanzador3D.celda_de(p)
	# El viento puede tocar el muro después de entrar en la casilla.
	if elemento == "viento":
		for z: Lanzador3D.ZonaV2 in lanz._zonas_v2:
			if is_instance_valid(z) and z.muro != null and not z.is_queued_for_deletion() and z.toca_muro(p, _radio_u, _radio_u):
				_cruce(CRUCES["viento"]["fuego"], c, [z])
				return
	if c == _celda_cruce:
		return
	_celda_cruce = c
	if not Lanzador3D.en_mapa(c):
		return
	var zonas: Dictionary = zonas_en(lanz, c)
	if elemento == "viento" and zonas.has("fuego"):
		zonas["fuego"] = zonas["fuego"].filter(func(z: Lanzador3D.ZonaV2) -> bool: return z.muro == null)
		if zonas["fuego"].is_empty():
			zonas.erase("fuego")
	var fila: Dictionary = CRUCES[elemento]
	for otro in fila:
		if zonas.has(otro):
			_cruce(fila[otro] as Dictionary, c, zonas[otro] as Array)
			return

## B5: ejecuta una fila de `CRUCES`. En seco (previsión) solo anota el cruce y deja que el proyectil siga el mismo camino (se acaba o se transforma), sin tocar el suelo ni avisar.
func _cruce(f: Dictionary, c: Vector2i, zonas: Array) -> void:
	cruces_vistos.append({"accion": String(f["accion"]), "aviso": String(f["aviso"]), "celda": c})
	if seco:
		(prevision["cruces"] as Array).append({"reaccion": String(f["previsto"]), "celda": c, "accion": String(f["accion"])})
	match String(f["accion"]):
		"apagar", "costra":
			if not seco:
				Terreno3D.estados.mantener(c, EstadosSuelo3D.VAPOR)
				if String(f["accion"]) == "costra":
					Terreno3D.estados.mantener(c, EstadosSuelo3D.ESCOMBRO)      # R3: la lava que se enfría deja costra (escombro 6 s: frena y para proyectiles)
			_terminar("cruce")
		"encender":
			_transformar(f)
		"descargar":
			_descargar_en_zona(zonas)
			_terminar("cruce")
	if not seco:
		Mundo3D.avisar_reaccion(String(f["aviso"]), Terreno3D.centro_de(c, Terreno3D.y_pies(c)), null)

## B5 · «encender»: el proyectil pasa a ser de otro elemento SIN dejar de volar (misma velocidad, mismo camino). Se reconstruye el hechizo con la runa de la fila y los mismos glifos, así hereda
## todo lo del nuevo elemento (la quema, el daño por tics, lo que deja). La potencia (sobrecarga) y la profundidad se conservan, y también el hijo de «al impactar» (C3), que no sale del elemento.
func _transformar(f: Dictionary) -> void:
	var rune: RuneData = load(String(f["runa"])) as RuneData
	if rune == null:
		return
	var nuevo: Hechizo = Hechizo.construir(rune, h.glifos, h.calidad, false, h.orden_glifos)
	if nuevo == null:
		return
	nuevo.potencia = h.potencia
	nuevo.haz_de_jugadora = h.haz_de_jugadora       # 27/12 (`HAZ_CORTO`)
	nuevo.profundidad = h.profundidad
	for ev in h.eventos:
		for a in (h.eventos[ev] as Array):
			if (a as Dictionary).has("glifos_hijo"):
				var lista: Array = nuevo.eventos.get(ev, []) as Array
				lista.append((a as Dictionary).duplicate(true))
				nuevo.eventos[ev] = lista
	h = nuevo
	data = rune
	elemento = nuevo.elemento
	estado = nuevo.estado_materia if MATERIA_V2.has(nuevo.estado_materia) else ESTADO_RESERVA_V2
	_actualizar_sonido_vuelo()

## B5 · «descargar»: el rayo que cruza un charco descarga sobre TODA la zona de agua (y el agua que la toca): daño del hechizo a quien esté dentro, y la zona pasa a `electrificada`. Es la
## descarga de siempre (`_descarga`) con las casillas de la zona; `golpeados` es la lista de «ya tocados», así el proyectil no vuelve a herir al mismo enemigo en su siguiente paso.
func _descargar_en_zona(zonas: Array) -> void:
	if data == null:
		return
	var celdas: Array = []
	for z in zonas:
		for k in (z as Lanzador3D.ZonaV2).celdas:
			if not celdas.has(k):
				celdas.append(k)
	_descarga({"data": data, "elemento": elemento, "celdas": celdas, "tocados": golpeados, "dir": v.normalized() if v.length() > 0.001 else Vector3.RIGHT, "origen": p}, {})
	if not seco:
		for k in celdas:
			Terreno3D.estados.mantener(k as Vector2i, EstadosSuelo3D.ELECTRIFICADA)

## Los objetos que toca el proyectil en su posición: enemigos y reactivos a menos de radio + RADIO_ENEMIGO_U (en planta) y dentro de la ventana vertical. Uno por objeto y tramo.
func _golpes_del_paso() -> void:
	_dar_pendientes_modelo()
	if not activo:
		return
	_golpes_areas(_p_previa, p)
	if not activo:
		return
	if _choca_enemigos() and lanz != null and lanz.is_inside_tree():
		for grupo in ["combate3d", "reactivo3d"]:
			for obj in lanz.get_tree().get_nodes_in_group(grupo):
				if not activo:
					return
				if fuera_de_juego(obj) or golpeados.has((obj as Object).get_instance_id()):
					continue
				var c: Vector3 = _pos_objeto(obj as Node3D) + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0)
				var plano: Vector3 = c - p
				plano.y = 0.0
				if plano.length() > _radio_u + RADIO_ENEMIGO_U or absf(c.y - p.y) > _radio_u + VENTANA_Y_U:
					continue
				if _esperar_modelo(obj):
					continue                                   # 20/12/2026: su área llega antes que su modelo: el golpe se da al tocar el modelo
				if _aplazar(obj):
					continue                               # 13/12/2026: igual que en `_golpes_areas`
				golpeados[(obj as Object).get_instance_id()] = true
				golpes_dados += 1
				_golpear_en_vuelo(obj as Node3D)
				if not volviendo and golpes_dados > h.perfora:
					_sitio_golpe = _pos_objeto(obj as Node3D)
					_contacto_celdas = [Lanzador3D.celda_de(_sitio_golpe)]
					_bebido = _lo_bebe(obj)
					motivo_choque = "golpe_radio:" + _nombre_obj(obj)
					_terminar_o_volver("golpe")
					return
				_sonar_impacto_vuelo("golpe", _pos_objeto(obj as Node3D))
	if lanz != null and not seco and h.golpea_lanzador and not volviendo and not _golpeo_lanzador and edad > SEGURIDAD_S and lanz.jugador != null and is_instance_valid(lanz.jugador):
		var al_j: Vector3 = _pos_lanzador() - p
		al_j.y = 0.0
		if al_j.length() <= _radio_u + RADIO_ENEMIGO_U and lanz.jugador.has_method("recibir_dano"):
			_golpeo_lanzador = true
			lanz.jugador.call("recibir_dano", h.dano, p)
			if elemento == "viento":
				VfxToyJuego.aura_viento(lanz.jugador, 0.85)
			disparar_evento("al_golpear", p, v.normalized(), {"obj": lanz.jugador})

## 7/12/2026 (Pablo: «que no moje todo el grid, solo lo que tendría sentido»): ¿se bebe `obj` la materia de este hechizo? El embudo de agua (Pulsador3D)
## se bebe el agua que le entra y la manda por su surco: el proyectil que para no deja charco ni casillas mojadas alrededor.
func _lo_bebe(obj: Object) -> bool:
	return is_instance_valid(obj) and obj.has_method("bebe_materia") and bool(obj.call("bebe_materia", elemento))

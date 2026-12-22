@abstract
# Combate3D, capa 4 de 9: movimiento y navegacion: salir al encuentro, rutas, huir del fuego y del agua, mover un paso, caber con el cuerpo, ajustar al suelo.
extends "res://enemigos/combate/combate_danio.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func v_base(clip: String) -> float
@abstract func patinar(dir: Vector3 = Vector3.ZERO) -> bool
@abstract func _caer_a_sima(c: Vector2i) -> void
@abstract func _hundirse(c: Vector2i) -> void

func vel_mult() -> float:
	if congelado > 0.0 or enraizado > 0.0:
		return 0.0
	var m: float = 1.0
	if mojado > 0.0:
		m *= 0.75
	if lento > 0.0:
		m *= 0.6
	if Terreno3D.estados != null:
		m *= Terreno3D.estados.factor_velocidad(Terreno3D.celda_de(position),inmune_estados)
	return m

## 11/12 (MS-341) · SALIR AL ENCUENTRO. Lo arranca `salir_al_encuentro`; lo mueve `_process` mientras `saliendo` o `plantado`.
func salir_al_encuentro(a: Vector3) -> void:
	if muerto or jugador == null or not is_instance_valid(jugador):
		return
	saliendo = true
	sale_a = a
	_t_sale = 0.0
	_cancelar_ataque()
	flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0), "!", Color(1, 0.85, 0.2))
	Sfx3D.play(self, snd_alerta)
	PlayLog.event("goblin_sale_al_encuentro", {"distancia": snappedf(_dist(jugador.position), 0.1)})

func _salir(delta: float) -> void:
	var hacia_ella: Vector3 = jugador.position - position if jugador != null and is_instance_valid(jugador) else mirada
	hacia_ella.y = 0.0
	if hacia_ella.length() > 0.05:
		mirada = hacia_ella.normalized()
	if saliendo:
		_t_sale += delta
		var d: Vector3 = sale_a - position
		d.y = 0.0
		# Llega a su sitio, se atasca, o le pegan por el camino: se planta (si le pegaron, sin pausa: ya está en la pelea).
		if d.length() <= 0.35 or _t_sale >= SALE_MAX_S or health < vida_max - 0.01:
			saliendo = false
			plantado = SALE_PAUSA if health >= vida_max - 0.01 else 0.0
			moviendo = 0
		else:
			moviendo = 2
			_v_avance = v_base("run") * vel_mult()
			_modo_marcha = ""
			var paso: Vector3 = _dir_hacia(sale_a, delta) * _v_avance * delta
			if _marcha != null:
				paso = _marcha.paso_suave(paso, delta)
			_mover_paso(paso, false, true)
			return
	plantado = maxf(0.0, plantado - delta)
	moviendo = 0
	if plantado > 0.0:
		return
	# Fin de la pausa: a pelear, como si la hubiera visto (y sin rendirse por distancia, como los de `carga`).
	objetivo = jugador
	ultima_pos = jugador.position if jugador != null and is_instance_valid(jugador) else position
	vista_perdida = 0.0
	estado = "persigue"
	acosa = true
	investiga = maxf(investiga, 6.0)

## D2: hacia dónde andar para llegar a `meta`. Si la línea recta está libre (la misma que usa para VER), va derecho como siempre. Si no (un muro, un río, un
## escalón de dos niveles en medio), sigue la ruta por casillas de `Caminos3D`: la recalcula cada PERIODO_CAMINO s, o al cambiar de casilla la meta, o si se sale
## de su ruta. Sin ruta (no hay camino, o es el elemental, que no cabe por los pasos de una casilla) devuelve la recta, que es lo que hacía antes.
func _dir_hacia(meta: Vector3, delta: float) -> Vector3:
	var recto: Vector3 = meta - position
	recto.y = 0.0
	if recto.length() < 0.0001:
		return Vector3.ZERO
	recto = recto.normalized()
	if elemental:
		_ruta.clear()
		return recto
	var muros: Dictionary = _obstaculos_ruta(meta)          # 21/11: barreras de la jugadora (RODEA_MUROS) y casillas con fuego (si lo teme)
	var muro_en_medio: bool = not muros.is_empty() and _celdas_entre(position, meta, muros)
	if _forzar_ruta <= 0.0 and not muro_en_medio and Terreno3D.linea_libre(position, meta) and Caminos3D.recta_andable(position, meta):
		_ruta.clear()
		return recto
	var d: Vector3 = _seguir_ruta(meta, recto, muros, delta)
	if _ruta.is_empty() and muro_en_medio and _celdas_entre(position, meta, _fuego_aqui()):
		return Vector3.ZERO                  # 21/11: el fuego tapa el único paso: espera a que se apague (si no, andaría hacia él, huiría y volvería sin parar)
	return d

## 21/11 · ¿Rodea las barreras vivas de la jugadora? El modo táctico siempre; el resto si RODEA_MUROS (el elemental no: las embiste).
func _rodea_muros() -> bool:
	return lanz != null and is_instance_valid(lanz) and (combate_tactico or (RODEA_MUROS and not elemental))

## 21/11 · ¿Le da miedo el fuego? (ver MIEDO_FUEGO)
func teme_fuego() -> bool:
	return MIEDO_FUEGO and not sin_miedo_fuego and not elemental and not muerto and not fijo and not inmune_a("calor") and not inmune_a("fuego")

## 21/11 · Casillas con fuego del mundo, Vector2i -> FUEGO_PELIGRO / FUEGO_FUENTE. Se calcula una vez por fotograma de física para todos los enemigos (`olvidar_fuego` lo fuerza).
##   peligro: zonas vivas de fuego o magma del lanzador (`_zonas_v2`) y objetos ARDIENDO (`Reactivo3D`: seto, tronco, barril…)
##   fuente:  braseros y fogatas encendidos (arden pero no se propagan) y el suelo QUEMADA. La lava no hace falta: ya bloquea sus casillas.
static func celdas_de_fuego(arbol: SceneTree, l: Lanzador3D) -> Dictionary:
	var f: int = Engine.get_physics_frames()
	if f == _fuego_frame:
		return _fuego_cache
	_fuego_frame = f
	var r: Dictionary = {}
	if Terreno3D.estados != null and RODEA_SUELO_QUEMADO:
		for c in Terreno3D.estados.celdas(EstadosSuelo3D.QUEMADA):
			r[c] = FUEGO_FUENTE
	if arbol != null:
		for n in arbol.get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
			if not is_instance_valid(n) or not (n is Reactivo3D) or not (n as Node).is_inside_tree():
				continue
			var o: Reactivo3D = n
			if o.estado == Reactivo3D.EstadoObj.ARDIENDO:
				r[Terreno3D.celda_de(o.global_position)] = FUEGO_PELIGRO
			elif o.esta_ardiendo():
				var c2: Vector2i = Terreno3D.celda_de(o.global_position)
				if int(r.get(c2, 0)) < FUEGO_FUENTE:
					r[c2] = FUEGO_FUENTE
	if l != null and is_instance_valid(l):
		for z in l._zonas_v2:
			if is_instance_valid(z) and not (z as Node).is_queued_for_deletion() and ZONAS_QUE_ARDEN.has(String(z.elemento)) and float(z.vida) > 0.0:
				for c3 in (z.celdas as Dictionary):
					r[c3] = FUEGO_PELIGRO
	_fuego_cache = r
	return r

## 21/11 · Que la próxima consulta de `celdas_de_fuego` vuelva a mirar el mundo (las pruebas encienden algo y preguntan en el mismo fotograma).
static func olvidar_fuego() -> void:
	_fuego_frame = -1

func _fuego_aqui() -> Dictionary:
	if not teme_fuego() or not is_inside_tree():
		return {}
	return celdas_de_fuego(get_tree(), lanz)

## 21/11 · Obstáculos para la ruta hacia `meta`: barreras de la jugadora (si las rodea) + casillas con fuego (si lo teme). Nunca su casilla ni la de la meta (si no, no habría ruta).
func _evita_corriente() -> bool:
	return not elemental and not inmune_a("rayo") and not inmune_a("electricidad")

func _peligro_suelo(c: Vector2i) -> bool:
	var e := Terreno3D.estados
	if e == null:
		return false
	if EstadosSuelo3D.interacciones and _evita_corriente() and e.tiene(c,EstadosSuelo3D.ELECTRIFICADA):
		return true
	return (EstadosSuelo3D.interacciones or EstadosSuelo3D.ascuas_demo) and teme_fuego() and e.tiene(c,EstadosSuelo3D.ASCUAS)

func _reaccion_suelo() -> void:
	var e := Terreno3D.estados
	var todo := EstadosSuelo3D.interacciones
	if not (todo or EstadosSuelo3D.ascuas_demo or EstadosSuelo3D.busca_charco) or muerto or e==null or not Terreno3D.hay_mundo():
		return
	reaccion_en_celda(e,Terreno3D.celda_de(position),todo,todo or EstadosSuelo3D.ascuas_demo,todo or EstadosSuelo3D.busca_charco)

## Los escenarios independientes tienen su propio suelo y reloj.
func reaccion_en_celda(e: EstadosSuelo3D, c: Vector2i, corriente_y_hielo: bool = true, con_ascuas: bool = true, con_charco: bool = true) -> void:
	if muerto or e==null:
		return
	var corriente := e.tiene(c,EstadosSuelo3D.ELECTRIFICADA)
	if corriente_y_hielo and corriente and not _pisaba_corriente and _evita_corriente():
		_aturdir(maxf(stun_timer,0.65))
	_pisaba_corriente = corriente
	var hielo := e.tiene(c,EstadosSuelo3D.HELADA)
	if corriente_y_hielo and hielo and not _pisaba_hielo and not fijo and not elemental and not inmune_a("frio") and moviendo>0:
		patinar(mirada)
	_pisaba_hielo = hielo
	if con_ascuas and e.tiene(c,EstadosSuelo3D.ASCUAS) and not elemental and not inmune_a("calor") and not inmune_a("fuego"):
		prender_por_contacto()
	elif con_charco and quemando>0 and not arde_siempre and not elemental and not corriente and not hielo and e.tiene(c,EstadosSuelo3D.MOJADA):
		quemando = 0
		mojado = maxf(mojado,2)
		_reaccionar(Mundo3D.R_APAGADO_AGUA)
		e.mantener(c,EstadosSuelo3D.VAPOR)

func _charco_seguro(c: Vector2i) -> bool:
	var e := Terreno3D.estados
	return e.tiene(c,EstadosSuelo3D.MOJADA) and not e.tiene(c,EstadosSuelo3D.HELADA) and not e.tiene(c,EstadosSuelo3D.ELECTRIFICADA) and not e.tiene(c,EstadosSuelo3D.ASCUAS) and not _fuego_aqui().has(c) and not _es_agua_honda(c)

func _buscar_agua(delta: float, vel: float) -> bool:
	if not (EstadosSuelo3D.interacciones or EstadosSuelo3D.busca_charco) or quemando<=0 or arde_siempre or not teme_fuego() or Terreno3D.estados==null:
		_buscar_charco_s = 0
		return false
	_buscar_charco_s -= delta
	var desde := Terreno3D.celda_de(position)
	if _buscar_charco_s<=0:
		_buscar_charco_s = 0.45
		_charco_refugio = Vector2i(-1,-1)
		var mejor := 7
		var candidatas: Array[Vector2i] = []
		for c: Vector2i in Terreno3D.estados.celdas(EstadosSuelo3D.MOJADA):
			if c!=desde and desde.distance_squared_to(c)<=16 and _charco_seguro(c):
				candidatas.append(c)
		candidatas.sort_custom(func(a: Vector2i,b: Vector2i): return desde.distance_squared_to(a)<desde.distance_squared_to(b))
		for i in range(mini(3,candidatas.size())):
			var destino := candidatas[i]
			var obstaculos := _obstaculos_ruta(Terreno3D.centro_de(destino))
			var camino := Caminos3D.camino(desde,destino,obstaculos)
			if camino.size()>=2 and camino.size()<mejor:
				mejor = camino.size()
				_charco_refugio = destino
	if _charco_refugio.x<0 or not _charco_seguro(_charco_refugio):
		return false
	var dir := _dir_hacia(Terreno3D.centro_de(_charco_refugio),delta)
	if dir.is_zero_approx():
		return false
	_cancelar_ataque()
	moviendo = 2
	mirada = dir
	_v_avance = v_base("run")*vel
	return _mover_paso(dir*_v_avance*delta,false,true)

func _obstaculos_ruta(meta: Vector3) -> Dictionary:
	var muros: Dictionary = lanz.muros_tacticos() if _rodea_muros() else {}
	var fuego: Dictionary = _fuego_aqui()
	var e := Terreno3D.estados
	var corriente := EstadosSuelo3D.interacciones and e!=null and e.cuantas(EstadosSuelo3D.ELECTRIFICADA)>0 and _evita_corriente()
	var ascuas := e!=null and e.cuantas(EstadosSuelo3D.ASCUAS)>0 and teme_fuego()
	if fuego.is_empty() and not corriente and not ascuas:
		return muros
	var r: Dictionary = muros.duplicate()
	r.merge(fuego)
	if corriente:
		for c in e.celdas(EstadosSuelo3D.ELECTRIFICADA):
			r[c] = true
	if ascuas:
		for c in e.celdas(EstadosSuelo3D.ASCUAS):
			r[c] = true
	r.erase(Terreno3D.celda_de(position))
	r.erase(Terreno3D.celda_de(meta))
	return r

## 21/11 · ¿Cruza el CUERPO que va en recta de `a` a `b` alguna de `celdas` (sin contar la de salida)? Como `Lanzador3D.muro_entre`, pero más fino (cada 0,1 casilla) y con el ancho del cuerpo
## (la recta y dos paralelas a ±radio): con muestras cada 0,25 casilla y sin ancho, una recta que rozaba la esquina de una casilla con fuego pasaba por libre, el goblin iba derecho, chocaba con el
## borde y se asustaba.
func _celdas_entre(a: Vector3, b: Vector3, celdas: Dictionary) -> bool:
	if celdas.is_empty():
		return false
	var d := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var largo: float = d.length()
	if largo < 0.0001:
		return false
	var lado: Vector3 = Vector3(-d.z, 0.0, d.x) / largo * _radio_cuerpo()
	var pasos: int = maxi(1, ceili(largo / (Terreno3D.casilla * 0.1)))
	var inicio: Vector2i = Terreno3D.celda_de(a)
	for i in range(1, pasos + 1):
		var p: Vector3 = a.lerp(b, float(i) / pasos)
		for q: Vector3 in [p, p + lado, p - lado]:
			var c: Vector2i = Terreno3D.celda_de(q)
			if c != inicio and celdas.has(c):
				return true
	return false

## 21/11 · Hacia dónde huir del fuego PELIGROSO a menos de RADIO_MIEDO_FUEGO: la suma de los «lejos de» cada casilla, pesados por lo cerca que está. ZERO = nada que temer.
func direccion_huida() -> Vector3:
	var fuego: Dictionary = _fuego_aqui()
	if fuego.is_empty():
		return Vector3.ZERO
	var r := Vector3.ZERO
	for c in fuego:
		if int(fuego[c]) < FUEGO_PELIGRO:
			continue
		var d: Vector3 = position - Terreno3D.centro_de(c)
		d.y = 0.0
		var l: float = d.length()
		if l > RADIO_MIEDO_FUEGO:
			continue
		if l < 0.05:
			d = -mirada if mirada.length() > 0.01 else Vector3(1, 0, 0)        # en el centro mismo del fuego: hacia atrás
			l = 0.05
		r += d / l * ((RADIO_MIEDO_FUEGO - l) / RADIO_MIEDO_FUEGO + 0.05)
	r.y = 0.0
	return r.normalized() if r.length() > 0.001 else Vector3.ZERO

## 21/11 · HUIR DEL FUEGO. true = este fotograma huye (y `_ia` no hace nada más). Sin atacar, corriendo en sentido contrario; si choca, prueba de lado.
func _huir_del_fuego(delta: float, vel: float) -> bool:
	if not teme_fuego():
		_huida = 0.0
		return false
	var lejos: Vector3 = direccion_huida()
	if lejos != Vector3.ZERO:
		if _huida <= 0.0:
			texto("¡Fuego!", COLOR_LLAMARADA, 0.4)
			PlayLog.event("enemigo_huye_fuego", {"nombre": nombre})
		_huida = HUIDA_MIN_S
		_dir_huida = lejos
	elif _huida > 0.0:
		_huida -= delta
	if _huida <= 0.0:
		return false
	_cancelar_ataque()
	_carga = 0.0
	_en_rango = false
	_modo_marcha = ""
	moviendo = 2
	_v_avance = v_base("run") * vel * VEL_HUIDA_MULT
	mirada = _dir_huida
	var paso: Vector3 = _dir_huida * _v_avance * delta
	if not _mover_paso(paso):
		var lado := Vector3(-_dir_huida.z, 0.0, _dir_huida.x)
		if not _mover_paso(lado * paso.length()):
			_mover_paso(-lado * paso.length())
	return true

## 21/11 · ATASCO: si el paso real es mucho menor que el pedido durante ATASCO_S s, sigue la ruta por casillas ATASCO_RUTA_S s (un barril o un arbusto en la recta).
func _medir_atasco(antes: Vector3, paso: Vector3, delta: float) -> void:
	var pedido: float = Vector2(paso.x, paso.z).length()
	if pedido < 0.0001:
		_t_atasco = 0.0
		return
	var hecho: float = Vector2(position.x - antes.x, position.z - antes.z).length()
	if hecho < pedido * ATASCO_AVANCE:
		_t_atasco += delta
		if _t_atasco >= ATASCO_S and _forzar_ruta <= 0.0:
			_forzar_ruta = ATASCO_RUTA_S
			_t_ruta = 0.0                        # que la ruta se calcule ya
			_t_atasco = 0.0
	else:
		_t_atasco = 0.0

## La mitad de `_dir_hacia` que sigue (y recalcula cuando toca) la ruta por casillas hasta `meta`, sin mirar si la recta está libre: ya lo decidió quien llama (13/11, tarea 19: la patrulla
## decide con SU punto y no debe repetir la prueba con otro, que a veces sí encuentra la recta libre rozando una esquina). `recto` = la dirección directa a la meta (lo que devuelve si no hay ruta).
func _seguir_ruta(meta: Vector3, recto: Vector3, muros: Dictionary, delta: float) -> Vector3:
	var c_ini: Vector2i = Terreno3D.celda_de(position)
	var c_fin: Vector2i = Terreno3D.celda_de(meta)
	_t_ruta -= delta
	var pos_en_ruta: int = _ruta.find(c_ini)
	# Sin ruta (no la hay) también espera al periodo: si no, la buscaría en cada fotograma.
	if _t_ruta <= 0.0 or _revision_pasos != Caminos3D.revision_pasos or c_fin != _ruta_meta or muros != _ruta_muros or (pos_en_ruta == -1 and not _ruta.is_empty()):
		_ruta = Caminos3D.camino(c_ini, c_fin, muros)
		_revision_pasos = Caminos3D.revision_pasos
		_ruta_muros = muros
		_ruta_meta = c_fin
		_t_ruta = PERIODO_CAMINO
		rutas_calculadas += 1
		pos_en_ruta = 0
	if _ruta.is_empty():
		return recto
	if pos_en_ruta == -1 or pos_en_ruta >= _ruta.size() - 1:
		return recto                       # ya está en la última casilla: el tramo final es en recta
	var sig: Vector3 = Terreno3D.centro_de(_ruta[pos_en_ruta + 1])
	var d: Vector3 = sig - position
	d.y = 0.0
	return d.normalized() if d.length() > 0.0001 else recto

## ¿Ve al jugador? Distancia + línea de visión (árboles, muros y torres de tierra la cortan).
## `motivo_no_ve` deja dicho por qué no (diagnóstico de las pruebas; "" cuando ve).
func _ve(radio: float) -> bool:
	if jugador == null or not is_instance_valid(jugador) or jugador.muerto:
		motivo_no_ve = "sin_objetivo"
		return false
	if cegado > 0.0:
		motivo_no_ve = "cegado"
		return false                  # B2: el vapor lo ciega; sin esto seguiría persiguiendo a quien ya no ve (todos los tipos pasan por aquí)
	if Terreno3D.estados != null and (Terreno3D.estados.oculta_vision(Terreno3D.celda_de(position)) or Terreno3D.estados.oculta_vision(Terreno3D.celda_de(jugador.position))):
		motivo_no_ve = "vapor_extremo"
		return false                  # B3: una nube de vapor en su casilla o en la de ella corta la vista (el cegado de B2 es del enemigo; esto, del lugar)
	if _dist(jugador.position) > radio:
		motivo_no_ve = "lejos"
		return false
	# F4: en una zona con OSCURIDAD solo ve a la jugadora a ≤ `vista_enemigo_casillas` (3), salvo que su casilla esté iluminada (fuego, rayo, esporas: `Mundo3D.iluminar`).
	if EstadoZona3D.actual != null:
		var zona: Array = Mundo3D.estado_zona(Terreno3D.celda_de(position))
		if zona.has("oscuridad") and not Mundo3D.iluminada(Terreno3D.celda_de(jugador.position)):
			if _dist(jugador.position) > EstadoZona3D.numero(zona, "vista_enemigo_casillas") * Terreno3D.casilla:
				motivo_no_ve = "oscuridad"
				return false
	if _jefe_elem != null and _jefe_elem.columna_que_la_esconde() != null:
		motivo_no_ve = ""
		return true                                     # 2/12 (Pablo, MS-206): ve a la jugadora escondida tras una columna del puzle (si no, la perdería de vista y no pegaría)
	if not Terreno3D.linea_libre(position, jugador.position) and (_jefe_elem == null or not _jefe_elem.ve_tras_raices(jugador.position)):
		motivo_no_ve = "pared"
		return false
	if CoberturaVapor.oculta(position, jugador.position):
		motivo_no_ve = "vapor_intermedio"
		return false                                    # R1: una nube de vapor de suelo ENTRE los dos (opción de laboratorio `CoberturaVapor.activa`) también corta la vista
	motivo_no_ve = ""
	return true

## Un goblin no sube ni nada: casillas a nivel 0 y que no sean agua. Desliza por los ejes.
## `empujado` = el paso lo da un empuje (no sus piernas): entonces el agua honda deja de ser pared y lo que lo lleve dentro lo hunde (ver `_puede_estar`).
## `por_ruta` (D2) = el paso sigue la ruta de `Caminos3D`: entonces puede cambiar de nivel (±1) hacia una casilla DE LA RUTA, que es lo que la ruta ya ha
## decidido que se puede subir/bajar. Sin eso, el goblin seguiría sin poder escalar un escalón aunque el camino pasara por él.
func _mover_paso(paso: Vector3, empujado: bool = false, por_ruta: bool = false) -> bool:
	if paso.length() < 0.0001:
		return false
	if _jefe_elem != null and not empujado:
		paso = _jefe_elem.paso_pesado(paso, 0.0)      # 2/12 (Pablo): el jefe anda con inercia (acelera, remata el paso, giro limitado; ElementalJefe)
	for v in [paso, Vector3(paso.x, 0.0, 0.0), Vector3(0.0, 0.0, paso.z)]:
		var vv: Vector3 = v
		if vv.length() < 0.0001:
			continue
		var destino: Vector3 = position + vv
		if _puede_estar(destino, empujado, por_ruta):
			if not empujado and get_physics_process_delta_time() > 0.0:
				tick_marcha = Engine.get_physics_frames()
				velocidad_marcha = vv / get_physics_process_delta_time()
			position.x = destino.x
			position.z = destino.z
			if empujado and Choques.CAIDAS and _cae_desde == -INF and _cae_a_sima() and position.y - Terreno3D.y_superficie(position) > Choques.H_CAIDA:
				_cae_desde = position.y               # 22/12: lo han tirado por el borde de una terraza
				_vy_cae = 0.0
				_dir_cae = vv.normalized()
			return true
	return false

func _puede_estar(p: Vector3, empujado: bool = false, por_ruta: bool = false) -> bool:
	return _puede_estar_desde(position, p, empujado, por_ruta)

## 28/10 · A2: `_puede_estar` mirando desde una posición cualquiera `desde` (la del cuerpo, o la simulada de `prever_empuje`): una sola regla para el paso real y la previsión.
func _puede_estar_desde(desde: Vector3, p: Vector3, empujado: bool = false, por_ruta: bool = false) -> bool:
	var c: Vector2i = Terreno3D.celda_de(p)
	if _rodea_muros() and c != Terreno3D.celda_de(desde) and lanz.muros_tacticos().has(c):
		return false
	# 21/11: con sus piernas no entra en una casilla con fuego si lo teme (empujado, sí). Salir de una, siempre.
	if not empujado and c != Terreno3D.celda_de(desde) and (_peligro_suelo(c) or _fuego_aqui().has(c)):
		return false
	# A3: un cuerpo EMPUJADO entra en el agua honda no helada (no hay suelo que lo frene: por eso se hunde en `_ajustar_al_suelo`). Con sus piernas, nunca:
	# por eso esta salida va antes de las comprobaciones de suelo y solo existe con `empujado`. Misma regla de agua que el jugador usa para nadar (`_es_agua_honda`).
	if empujado and c != Terreno3D.celda_de(desde) and _es_agua_honda(c):
		return true
	# 19/12/2026 (tierra_identidad, lámina 8 «Empujar a la sima», aceptada): igual con la SIMA: un cuerpo empujado entra en el vacío y cae (`_ajustar_al_suelo`). Jefes y gólem, no.
	if empujado and c != Terreno3D.celda_de(desde) and _es_sima(c) and _cae_a_sima():
		return true
	if elemental and not _cabe_con_cuerpo(p, desde):
		return false
	# 20/10 (Pablo: colisiones cercanas al modelo y no a la cuadrícula): como el jugador, en una casilla bloqueada cuya forma real se conoce («parcial»: un barril,
	# una roca, un arbusto) solo choca contra esa forma, no contra la casilla entera. Sin forma conocida (agua, muro, telaraña…) sigue siendo la casilla.
	var parcial: bool = Terreno3D.es_parcial(c)
	if c == Terreno3D.celda_de(desde):
		if parcial and Terreno3D.choca_huella(c, p) and not Terreno3D.choca_huella(c, desde):
			return false
		return Terreno3D.en_mapa(c)
	if parcial and Terreno3D.choca_huella(c, p):
		return false
	# Se mueve por SU nivel (el de la casilla donde está): a nivel 0 es lo de siempre; en una terraza (Terra Fina) recorre la
	# terraza y puede bajar, pero no sube: pisable con `sube = false` y tope = su nivel.
	var nivel: int = Terreno3D.altura_en(Terreno3D.celda_de(desde))
	# D2: siguiendo la ruta, una casilla de la ruta que está a ±1 nivel SÍ se pisa (misma regla de arista que usó el A*). La altura de los pies la pone
	# `_ajustar_al_suelo` (sube de golpe con el bloque; baja a 6 u/s), por eso aquí no se exige el `y_pies` de abajo.
	if por_ruta and not elemental and _ruta.has(c):
		var nc: int = Terreno3D.altura_en(c)
		if absi(nc - nivel) <= Caminos3D.SALTO_MAX and Terreno3D.pisable(c, nc, false, nc, false, parcial):
			return true
	# 22/12/2026 (caídas): a un cuerpo empujado no lo para el borde de una terraza.
	if empujado and Choques.CAIDAS and _cae_a_sima():
		var abajo: int = Terreno3D.altura_en(c)
		if desde.y - Terreno3D.y_superficie(p) > Choques.H_CAIDA and Terreno3D.pisable(c, abajo, false, abajo, false, parcial):
			return true
	# 22/12/2026 (cuestas): por la rampa se cambia de nivel andando, y un empujón también lo sube por ella.
	if Cuestas.activo and absf(Terreno3D.y_superficie(p) - desde.y) <= 0.6 and Terreno3D.pisable(c, Terreno3D.altura_en(c), false, Terreno3D.altura_en(c), false, parcial):
		return true
	if not Terreno3D.pisable(c, nivel, false, nivel, false, parcial):
		return false
	# Un escalón (del puente al suelo) se sube; un bloque no.
	var y_destino := Terreno3D.y_pies(c)
	if Terreno3D.perfil_relieve.is_valid():
		y_destino = Terreno3D.y_superficie(p)
	return absf(y_destino - desde.y) <= 0.6

## 9.13: el elemental mide 2,5 u de alto y su cuerpo (cápsula) tiene un radio de ~1 u, casi media casilla (la casilla mide 2,3).
## `_puede_estar` solo miraba la casilla del CENTRO, así que el centro podía llegar al borde de una pared y el cuerpo se le metía
## un radio entero en los árboles del borde (medido: el modelo con los brazos abiertos mide ±1,2 u). Aquí se comprueban cuatro
## puntos a un radio del centro (±X, ±Z): si alguno entra en una casilla NUEVA que no se pisa, no se avanza. Si ya estaba
## metido (un nivel que lo coloca pegado a una pared), se le deja salir: solo se rechaza ENTRAR en una casilla bloqueada.
## Solo el elemental: los goblins miden 0,32 de radio y no tenían el problema. Efecto de diseño: con 2,06 u de cuerpo, un hueco
## de una casilla (2,3) como la puerta de la sala solo lo cruza si va centrado; en la práctica se queda en su sala.
func _cabe_con_cuerpo(p: Vector3, desde: Vector3 = Vector3.INF) -> bool:
	if desde == Vector3.INF:
		desde = position
	var r: float = 0.7 * altura / ELEM_ALTO_REF
	for o in [Vector3(r, 0.0, 0.0), Vector3(-r, 0.0, 0.0), Vector3(0.0, 0.0, r), Vector3(0.0, 0.0, -r)]:
		var nueva: Vector2i = Terreno3D.celda_de(p + o)
		if nueva == Terreno3D.celda_de(desde + o):
			continue                                   # no cambia de casilla por ese lado: nada que comprobar
		if not Terreno3D.pisable(nueva, 0, false, 0, false):
			return false
	return true

## ¿Es agua HONDA para hundirse? La regla con la que el jugador nada (`Terreno3D.se_nada`: agua de verdad, no helada, y no el canal de ruinas que se vadea) más,
## si hay simulación, que la profundidad llegue a UMBRAL_NADO (una cuenca con un charquito es `es_agua` pero no se nada). Un puente («b») nunca es agua.
func _es_agua_honda(c: Vector2i) -> bool:
	if not Terreno3D.en_mapa(c) or Terreno3D.letra_de(c) == "b" or not Terreno3D.se_nada(c):
		return false
	return Terreno3D.agua_sim == null or Terreno3D.agua_sim.se_nada_en(c)

## 19/12/2026 (lámina 8): casilla de SIMA: vacío del mapa sin losa ni relleno encima.
func _es_sima(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and Terreno3D.es_vacio(c) and not Terreno3D.plataformas_tierra.has(c)

## ¿Este cuerpo cae a la sima si lo empujan? Todos menos el elemental (también el jefe) y el gólem, que se plantan en el borde.
func _cae_a_sima() -> bool:
	return not elemental and _jefe_elem == null and not (self is Golem3D)

func _ajustar_al_suelo(delta: float) -> void:
	var c: Vector2i = Terreno3D.celda_de(position)
	if _es_sima(c) and _cae_a_sima():
		_caer_a_sima(c)
		return
	if Terreno3D.es_agua(c):
		# A3: agua honda sin hielo bajo los pies (lo empujaron, el hielo se derritió, el agua subió): se hunde. El hielo sigue sosteniendo (con él `es_agua` es falso).
		if _es_agua_honda(c):
			_hundirse(c)
			return
		# Agua baja (no se nada): se le fue el suelo (hielo derretido): vuelve a su puesto, sin daño
		position = Vector3(casa.x, Terreno3D.y_pies(Terreno3D.celda_de(casa)), casa.z)
		estado = "patrulla"
		objetivo = null
		return
	var suelo := Terreno3D.y_superficie(position) if Terreno3D.perfil_relieve.is_valid() else Terreno3D.y_pies(c)
	if _cae_desde > -INF:
		_caer_de_nivel(suelo, delta)
		return
	if Terreno3D.altura_en(c) > 0:
		# Le han levantado un bloque debajo: sube con él
		position.y = suelo
		return
	position.y = move_toward(position.y, suelo, 6.0 * delta)

## 22/12/2026 (caídas, `Choques.CAIDAS`): lo han tirado por el borde de una terraza. Cae con la gravedad de la jugadora; abajo se hace daño por cada nivel, se queda aturdido y
## le hace daño a quien tuviera debajo.
func _caer_de_nivel(suelo: float, delta: float) -> void:
	_vy_cae += Choques.G_CAIDA * delta
	stun_timer = maxf(stun_timer, 0.1)
	position.y = maxf(position.y - _vy_cae * delta, suelo)
	if position.y > suelo + 0.001:
		return
	var h: float = _cae_desde - suelo
	_cae_desde = -INF
	_vy_cae = 0.0
	var n: int = Choques.niveles(h)
	if n < 1:
		return
	caidas_nivel += 1
	stun_timer = maxf(stun_timer, Choques.T_ATURDE_CAIDA)
	_cancelar_ataque()
	Choques.suena_caida(self, 1)
	var dados: int = Choques.aplastar(self, position, 1, h, _dir_cae)
	PlayLog.event("enemigo_cae", {"nombre": nombre, "niveles": n, "aplasta": dados})
	receive_damage(Choques.DANO_CAIDA * float(n))

## Busca a la jugadora y su lanzador por grupo (antes copiada igual en anima_compana, chaman, golem, limo y mouro_espectro).
func _buscar_jugador() -> void:
	if not is_inside_tree():
		return
	for grupo in ["spellcaster", "player"]:
		var l: Node = get_tree().get_first_node_in_group(grupo)
		if l != null and l.get("jugador") is Jugador3D:
			jugador = l.get("jugador") as Jugador3D
			lanz = l as Lanzador3D if l is Lanzador3D else jugador.lanz
			return

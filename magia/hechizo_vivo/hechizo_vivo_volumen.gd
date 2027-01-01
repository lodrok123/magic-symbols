@abstract
# HechizoVivo · volumen: las tandas de casillas y su camino, y lo que hace un volumen mientras vive (órbita, pilar, estallido).
extends "res://magia/hechizo_vivo/hechizo_vivo_haz.gd"

## Hace que ocurra lo que dice el Hechizo: avisa al VFX, y cada tanda de casillas cobra vida a su hora. Devuelve cuántas casillas ocupa (0 = rechazado).
func _materializar(origen: Vector3, dir: Vector3) -> int:
	if h.es_piedra_tierra():
		# 7/12/2026 (Pablo): tierra SOLA = PIEDRA ESCUDO que levita y sigue a la jugadora (`Lanzador3D.levantar_piedra_tierra`). Ocupa una casilla (la de delante de la jugadora); sin jugadora (previsión suelta), la de `origen`.
		var lado := Vector3(dir.x, 0.0, dir.z)
		lado = lado.normalized() if lado.length() > 0.001 else Vector3.RIGHT
		var base: Vector3 = (lanz.jugador as Node3D).global_position if lanz.jugador != null else origen
		var c_piedra: Vector2i = Terreno3D.celda_de(base + lado * PiedraTierra.DISTANCIA_CAS * Terreno3D.casilla)
		if not seco:
			lanz.plataforma_tierra_lanzada.emit()           # la señal de siempre de «ya salió la tierra sola»: el VFX de carga se retira
			lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), origen)
			lanz.levantar_piedra_tierra(h, dir, h.persiste + h.permanencia)
		_celdas_volumen = [c_piedra]
		return 1
	if h.es_plataforma_tierra():
		var celdas: Array[Vector2i] = lanz.celdas_plataforma_tierra(h, origen, dir)
		if not seco:
			lanz.plataforma_tierra_lanzada.emit()
			if not celdas.is_empty():
				lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), origen)
				lanz.levantar_plataforma_tierra(celdas, h.persiste + h.permanencia)
		_celdas_volumen = celdas
		return celdas.size()
	if h.orbita:
		return _materializar_orbita(origen, dir)          # 3/11 (R3): ᛃ sin flecha y con ᚠ: las copias orbitan al lanzador
	if h.haz:
		return _materializar_haz(origen, dir)             # RAYO (21/10): ᛁ + elemento. No es un volumen que se rasteriza: es un recorrido
	var aviso: String = Lanzador3D.GeometriaV2.aviso_materia(g, h.fuente)
	if aviso != "":
		if not seco:
			PlayLog.event("cast_rechazado_altura", {"elemento": elemento, "y_tope": int(g["y_tope"])})
		_rechazado = true
		return 0
	var props: Dictionary = g["props"]
	var d2 := Vector2(dir.x, dir.z)
	if d2.length() < 0.001:
		d2 = Vector2.RIGHT
	d2 = d2.normalized()
	# 1-4. cuándo y dónde aparece cada tanda de casillas (solo números).
	var eventos: Array = eventos_de(g, Vector2(origen.x, origen.z), d2)
	var todas: Array = []
	for ev in eventos:
		todas.append_array(ev["celdas"] as Array)
	_celdas_volumen = todas
	var niveles: int = Lanzador3D.GeometriaV2.niveles(g)
	# Lo que el VFX por estado (155) necesita y no podía adivinar: `persiste` ya multiplicado por la calidad, la altura del SUELO bajo el origen (el origen
	# es la mano) y los eventos de tiempo del hechizo (copias, viaje, rebotes: {t, pos: Vector2 del mundo, dir: Vector2}), sin las casillas.
	var t_caida: float = tiempo_caida(g) if estado == "liquido" else 0.0
	var c_origen: Vector2i = Terreno3D.celda_de(origen)
	var suelo: float = Terreno3D.y_pies(c_origen) if Terreno3D.en_mapa(c_origen) else origen.y
	var eventos_vfx: Array = []
	for ev in eventos:
		eventos_vfx.append({"t": float(ev["t"]), "pos": ev["pos"], "dir": ev["dir"], "vuelta": bool(ev.get("vuelta", false)), "copia": int(ev.get("copia", 0))})
	# §0.3 — la vida: si viaja, desaparece al llegar o chocar (+ `permanencia`) y la `persiste` del elemento NO cuenta; si nace quieto, `persiste` + `permanencia`.
	var viaja: bool = h.viaja
	_t_viaje = float(eventos.back()["t"]) if (viaja and not eventos.is_empty()) else 0.0
	var vida_total: float = (_t_viaje if viaja else h.persiste) + h.permanencia
	var volumen: Dictionary = {"x": g["x"], "y": g["y"], "z": g["z"], "celdas": todas, "niveles": niveles,
		"persiste": data.persiste, "suelo": suelo, "eventos": eventos_vfx, "t_caida": t_caida,
		"viaja": viaja, "velocidad": _velocidad_viaje(), "permanencia": h.permanencia, "vida_total": vida_total,
		"elevacion": h.elevacion, "separacion": h.separacion, "dispersion": h.dispersion, "gravedad": h.gravedad}
	if h.retorna and viaja:
		volumen["retorna"] = true                                              # 3/11 (R2): la ruta de `eventos` incluye la VUELTA (cada evento dice si es de vuelta); la clave solo sale si pasa
	# 3/11 (R4/R5): lo que el dibujo necesita del volumen que crece en altura o estalla (solo datos: la lógica ya lo decide aquí).
	var p0: Vector2 = (eventos[0]["pos"] as Vector2) if not eventos.is_empty() else Vector2(origen.x, origen.z)
	_centro_volumen = Vector3(p0.x, suelo + 0.3, p0.y)
	if h.columna and not viaja:
		var celdas_col: Dictionary = {}
		for c in todas:
			celdas_col[c] = true
		columna = {"celdas": celdas_col, "y1": float(g["y"]), "nace": h.escala_nace, "t0": h.retardo, "t": tiempo_crecimiento,
			"vida": h.retardo + maxf(maxf(tiempo_crecimiento, h.persiste + h.permanencia), COLUMNA_VIDA_MIN_S), "suelo": suelo}
		volumen["columna"] = {"y1": float(g["y"]), "nace": h.escala_nace, "t0": h.retardo, "t": tiempo_crecimiento}
		if not seco:
			_despues(float(columna["vida"]), func() -> void: pass)         # el hechizo vive mientras el pilar alza lo que tiene dentro (si no, se borraba al acabar de echar el agua)
	if h.estalla and h.profundidad == 0:
		volumen["estalla"] = {"t": h.retardo + _t_estallido(), "radio": h.radio_estallido}
	if not seco:
		lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), origen)
		lanz.hechizo_v2.emit(estado, elemento, volumen, origen, dir, props)
	else:
		# 28/10 (apuntado): lo que se anunciaría al dibujo, para el FANTASMA del indicador (`Apuntado3D`); no cambia lo que hace
		if not prevision.has("volumenes"):
			prevision["volumenes"] = []
		(prevision["volumenes"] as Array).append({"estado": estado, "elemento": elemento, "volumen": volumen, "origen": origen, "dir": dir, "props": props})
	var copias: float = float(props.get("copias", 1.0))
	var solidez: float = float(props.get("solidez", 0.0))
	var refleja: bool = float(props.get("rebotes", 0.0)) > 0.0 and float(props.get("viaja", 0.0)) <= 0.0
	var cuenta: int = 0
	var tocados: Dictionary = {}                       # a quién le llegó ya el golpe entero en ESTE hechizo (instance_id -> true)
	var tocados_vuelta: Dictionary = {}                # R2: el tramo de VUELTA es un tramo nuevo: puede volver a golpear a todos (como el proyectil que vuelve, `_fin_de_ida`)
	var ocupacion_s: float = (2.0 * float(g["z"]) + 1.0) / maxf(_velocidad_viaje(), 0.001)    # R1: lo que tarda el volumen en pasar por encima de una casilla (su fondo + una casilla)
	for ev in eventos:
		var celdas_ev: Array = ev["celdas"]
		var dir_ev: Vector2 = ev["dir"]
		var dir3: Vector3 = dir if dir_ev.is_equal_approx(d2) else Vector3(dir_ev.x, 0.0, dir_ev.y)
		var pos: Vector2 = ev["pos"]
		var vuelta: bool = bool(ev.get("vuelta", false))
		var vida: float = -1.0                             # -1 = sin vida declarada: cada materia usa la suya de siempre
		if viaja:
			vida = maxf(_t_viaje - float(ev["t"]) + h.permanencia, h.intervalo)
			if ev.has("ocupa"):
				# R1: la materia de un volumen que VIAJA y es sólido (muro) vive lo que el volumen tarda en pasar por la casilla (más la `permanencia` si es el último paso): el muro lleva su fuego o su agua, no los siembra
				vida = maxf(ocupacion_s + (h.permanencia if float(ev["t"]) >= float(ev["fin"]) - 0.001 else 0.0), h.intervalo)
		elif vida_total > 0.0:
			vida = vida_total
		var ctx: Dictionary = {"data": data, "elemento": elemento, "g": g, "celdas": celdas_ev, "niveles": niveles, "vida": vida, "suelo_muro": suelo,
			"origen": origen if pos.is_equal_approx(Vector2(origen.x, origen.z)) else Vector3(pos.x, origen.y, pos.y),
			"dir": dir3, "estado": estado, "fraccion": copias * float(celdas_ev.size()) / float(maxi(todas.size(), 1)),
			"tocados": tocados_vuelta if vuelta else tocados, "golpes": ev.get("golpes", [])}
		if ev.has("ocupa"):                                 # R1: el volumen que viaja lleva su solidez consigo (`_solidez_sigue`)
			ctx["sigue"] = true
			ctx["ocupa"] = ev["ocupa"]
			ctx["copia"] = int(ev.get("copia", 0))
			ctx["t_ev"] = float(ev["t"])
			ctx["fin"] = float(ev["fin"])
			var mv: Vector2 = ev.get("mueve", dir_ev)
			ctx["mueve"] = Vector3(mv.x, 0.0, mv.y)
		if vuelta:
			ctx["vuelta"] = true                            # R2: en la vuelta solo golpea y mueve la solidez; la materia ya se echó en la ida
		var t: float = float(ev["t"])
		if t <= 0.001 or seco:           # en seco no se espera: todas las tandas, de golpe (lo que ocupará el hechizo en total)
			cuenta += _vivir(ctx, solidez, refleja)
		else:
			if not vuelta:
				cuenta += celdas_ev.size()
			_despues(t, func() -> void: _vivir(ctx, solidez, refleja))
	return cuenta

const ORBE_LANZADO_VEL: float = 5.0         ## m/s del orbe que sale disparado con ᚨ (más rápido que la flecha: ya va con su tamaño y rumbo)

func avanzar_volumen(dt: float) -> void:
	if proyectil or seco or not _nacido or dt <= 0.0:
		return
	_t_nacido += dt
	if not columna.is_empty():
		_avanzar_columna(dt)
	if not orbes.is_empty():
		_avanzar_orbes(dt)

## R3 · ᛃ sin flecha y con ᚠ (`Hechizo.orbita`): cada copia es un ORBE que da vueltas al lanzador. Radio = `ORBITA_RADIO_BASE_CAS` + `ORBITA_RADIO_POR_SEMIEJE` × el mayor de X y Z (así las ᛁ abren la órbita), una vuelta cada
## `ORBITA_VUELTA_S` s, repartidos a partes iguales; viven persiste + permanencia (mínimo `ORBITA_VIDA_MIN_S`). Cada orbe golpea una vez por vuelta a lo que toca (como el proyectil: `_golpear` → `al_golpear`). Con ᚨ (`busca`),
## un orbe por glifo sale disparado como proyectil contra un enemigo vivo cercano (`_orbe_busca`: el mismo imán que el proyectil). Devuelve cuántos orbes salen (las copias).
func _materializar_orbita(origen: Vector3, dir: Vector3) -> int:
	var cas: float = Terreno3D.casilla
	var n: int = maxi(h.copias, 1)
	var d2 := Vector2(dir.x, dir.z)
	d2 = d2.normalized() if d2.length() > 0.001 else Vector2.RIGHT
	radio_orbita_u = (ORBITA_RADIO_BASE_CAS + ORBITA_RADIO_POR_SEMIEJE * maxf(float(g["x"]), float(g["z"]))) * cas
	_vida_orbita = clampf(h.persiste + h.permanencia, ORBITA_VIDA_MIN_S, Hechizo.LIM_VIDA_S)
	_t_orbita = 0.0
	_centro_volumen = Vector3(origen.x, 0.0, origen.z)
	orbes = []
	for i in range(n):
		orbes.append({"ang": d2.angle() + TAU * float(i) / float(n), "vuelta": 0.0, "golpeados": {}, "activo": true, "lanzado": false, "p": Vector3.ZERO})
	_poner_orbes()
	if seco:
		return n
	var c0: Vector2i = Terreno3D.celda_de(origen)
	var suelo: float = Terreno3D.y_pies(c0) if Terreno3D.en_mapa(c0) else origen.y
	var volumen: Dictionary = {"x": g["x"], "y": g["y"], "z": g["z"], "celdas": [c0], "niveles": 1, "persiste": 0.0, "suelo": suelo,
		"eventos": [{"t": 0.0, "pos": Vector2(origen.x, origen.z), "dir": d2, "vuelta": false}], "t_caida": 0.0, "viaja": false, "velocidad": 0.0, "permanencia": h.permanencia, "vida_total": _vida_orbita,
		"elevacion": h.elevacion, "separacion": h.separacion, "dispersion": h.dispersion, "gravedad": h.gravedad,
		"orbita": {"n": n, "radio": radio_orbita_u, "vuelta_s": ORBITA_VUELTA_S, "vida": _vida_orbita, "radio_orbe": maxf(maxf(float(g["x"]), float(g["z"])) * Hechizo.ESCALA_PROYECTIL * cas, ORBE_RADIO_MIN_U)}}
	lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), origen)
	lanz.hechizo_v2.emit(estado, elemento, volumen, origen, dir, g["props"])
	SonidoPersistencia3D.registrar(self, elemento, linaje, Callable(self, "_centro_orbita"))
	_despues(_vida_orbita, _fin_orbita)
	return n

## El centro de la órbita: el lanzador a la altura de su mano (si no hay lanzador en juego, donde se lanzó).
func _centro_orbita() -> Vector3:
	var base: Vector3 = _centro_volumen
	if lanz != null and lanz.jugador != null and is_instance_valid(lanz.jugador):
		base = (lanz.jugador as Node3D).global_position
	var c: Vector2i = Terreno3D.celda_de(base)
	var suelo: float = Terreno3D.y_pies(c) if Terreno3D.en_mapa(c) else base.y
	return Vector3(base.x, suelo + (h.altura_salida + h.elevacion) * Terreno3D.casilla, base.z)

## Pone cada orbe en su sitio de la órbita (sin avanzar el ángulo).
func _poner_orbes() -> void:
	var centro: Vector3 = _centro_orbita()
	for o in orbes:
		var a: float = float((o as Dictionary)["ang"])
		(o as Dictionary)["p"] = centro + Vector3(cos(a), 0.0, sin(a)) * radio_orbita_u

func _avanzar_orbes(dt: float) -> void:
	_t_orbita += dt
	if _t_orbita >= _vida_orbita:
		_fin_orbita()
		return
	var w: float = TAU / ORBITA_VUELTA_S
	var centro: Vector3 = _centro_orbita()
	var r_acierto: float = maxf(maxf(float(g["x"]), float(g["z"])) * Hechizo.ESCALA_PROYECTIL * Terreno3D.casilla, ORBE_RADIO_MIN_U)
	for o in orbes:
		var od: Dictionary = o
		if not bool(od["activo"]):
			continue
		od["ang"] = float(od["ang"]) + w * dt
		od["vuelta"] = float(od["vuelta"]) + w * dt
		if float(od["vuelta"]) >= TAU:
			od["vuelta"] = float(od["vuelta"]) - TAU
			(od["golpeados"] as Dictionary).clear()                 # una vuelta nueva: puede volver a golpear a lo que ya tocó
		var a: float = float(od["ang"])
		od["p"] = centro + Vector3(cos(a), 0.0, sin(a)) * radio_orbita_u
		_golpes_del_orbe(od, r_acierto, Vector3(-sin(a), 0.0, cos(a)))
	_orbe_busca()

## Lo que toca un orbe en su posición (enemigos y reactivos a menos de radio + RADIO_ENEMIGO_U en planta y dentro de la ventana vertical): un golpe por objeto y vuelta.
func _golpes_del_orbe(o: Dictionary, r: float, tangente: Vector3) -> void:
	if lanz == null or not lanz.is_inside_tree():
		return
	var p_orbe: Vector3 = o["p"]
	var golpeados_orbe: Dictionary = o["golpeados"]
	for grupo in ["combate3d", "reactivo3d"]:
		for obj in lanz.get_tree().get_nodes_in_group(grupo):
			if fuera_de_juego(obj) or golpeados_orbe.has((obj as Object).get_instance_id()):
				continue
			var c: Vector3 = (obj as Node3D).global_position + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0)
			var plano: Vector3 = c - p_orbe
			plano.y = 0.0
			if plano.length() > r + RADIO_ENEMIGO_U or absf(c.y - p_orbe.y) > r + VENTANA_Y_U:
				continue
			golpeados_orbe[(obj as Object).get_instance_id()] = true
			golpes_dados += 1
			_golpear(obj, tangente, (obj as Node3D).global_position, p_orbe)

## R3 + ᚨ: «un orbe sale disparado hacia un enemigo vivo cercano (como el imán actual)». Por cada ᚨ (`busca`) un orbe — el más cercano al enemigo — deja la órbita como PROYECTIL (copia del hechizo con velocidad, alcance
## `BUSCA_ALCANCE_CAS` y su `busca`, que lo gira hacia el objetivo con `_buscar`), contra el enemigo vivo más cercano al lanzador dentro de ese alcance que aún no tenga un orbe encima.
func _orbe_busca() -> void:
	if h.busca <= 0.0 or orbes_lanzados >= int(ceilf(h.busca)) or lanz == null or not lanz.is_inside_tree() or linaje == null or linaje.vivos >= Hechizo.MAX_VIVOS:
		return
	var centro: Vector3 = _centro_orbita()
	var objetivo: Node3D = null
	var mejor: float = INF
	for e in lanz.get_tree().get_nodes_in_group("combate3d"):
		if fuera_de_juego(e) or _objetivos_orbe.has((e as Object).get_instance_id()) or (e.has_method("apuntable") and not e.apuntable()):
			continue                                    # (6/11: el canouro con niebla no se deja fijar)
		var dist: float = ((e as Node3D).global_position + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0) - centro).length()
		if dist <= BUSCA_ALCANCE_CAS * Terreno3D.casilla and dist < mejor:
			mejor = dist
			objetivo = e as Node3D
	if objetivo == null:
		return
	var elegido: int = -1
	var cerca: float = INF
	for i in range(orbes.size()):
		if bool((orbes[i] as Dictionary)["activo"]):
			var dd: float = ((orbes[i] as Dictionary)["p"] as Vector3).distance_to(objetivo.global_position)
			if dd < cerca:
				cerca = dd
				elegido = i
	if elegido < 0:
		return
	var od: Dictionary = orbes[elegido]
	od["activo"] = false
	od["lanzado"] = true
	orbes_lanzados += 1
	_objetivos_orbe[(objetivo as Object).get_instance_id()] = true
	var hijo: Hechizo = h.copiar()
	hijo.eventos = {}
	hijo.profundidad = h.profundidad + 1
	hijo.con({"velocidad": ORBE_LANZADO_VEL, "distancia_max": BUSCA_ALCANCE_CAS, "copias": 1, "retorna": false, "crece": 0.0, "solidez": 0.0, "gravedad": 0.0, "retardo": 0.0})
	var al: Vector3 = objetivo.global_position + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0) - (od["p"] as Vector3)
	al.y = 0.0
	var d: Vector3 = al.normalized() if al.length() > 0.01 else Vector3.RIGHT
	HechizoVivo.crear(hijo, od["p"] as Vector3, d, lanz, linaje, golpeados.duplicate(), manual)

## Se acaba la órbita: los orbes se apagan (lo que ya salió disparado sigue su vuelo).
func _fin_orbita() -> void:
	SonidoPersistencia3D.retirar(self, true)
	for o in orbes:
		(o as Dictionary)["activo"] = false

## R4 · la altura (u sobre el suelo) a la que ha subido el pilar que crece: de `nace` × su altura final a la entera, a `crece` m/s de radio (el mismo tiempo que ya manda `tiempo_de_crecer`). 0 si no es un pilar o aún no ha nacido.
func altura_columna_u() -> float:
	if columna.is_empty():
		return 0.0
	var t: float = _t_nacido - float(columna["t0"])
	if t < 0.0:
		return 0.0
	var total: float = float(columna["t"])
	var nace: float = float(columna["nace"])
	var s: float = 1.0 if total <= 0.0 else clampf(nace + (1.0 - nace) * t / total, nace, 1.0)
	return float(columna["y1"]) * s * Terreno3D.casilla

## R4 · «ELEVA lo que haya dentro»: mientras vive el pilar (`columna["vida"]`), todo lo que está en sus casillas y tiene `elevar` (el contrato nuevo, hermano de `push`: `Jugador3D.elevar` usa su `vy`, el salto de siempre;
## `Combate3D.elevar` alza su dibujo como el saltito del golpe) sube con la cima: se queda a la altura que lleva el pilar. Al acabar, se suelta (el jugador cae por su gravedad; el enemigo baja).
func _avanzar_columna(dt: float) -> void:
	if lanz == null or not lanz.is_inside_tree() or _t_nacido < float(columna["t0"]) or _t_nacido > float(columna["vida"]):
		return
	var alto: float = altura_columna_u()
	var celdas: Dictionary = columna["celdas"]
	var dentro: Array = []
	if lanz.jugador != null and is_instance_valid(lanz.jugador) and celdas.has(Terreno3D.celda_de((lanz.jugador as Node3D).global_position)):
		dentro.append(lanz.jugador)
	for grupo in ["combate3d", "reactivo3d"]:
		dentro.append_array(nodos_en(lanz, grupo, celdas))
	for obj in dentro:
		if obj.has_method("elevar"):
			obj.call("elevar", alto, dt)
			if elemento == "viento" and not (obj is Jugador3D and obj.nadando):
				VfxToyJuego.aura_viento(obj, 0.55, true)
			elevados += 1
		elif elemento == "viento" and obj is RigidBody3D:
			var cuerpo := obj as RigidBody3D
			if cuerpo.freeze:
				continue
			var suelo: float = Terreno3D.y_pies(Terreno3D.celda_de(cuerpo.global_position))
			var diferencia: float = suelo + alto - cuerpo.global_position.y
			cuerpo.sleeping = false
			cuerpo.linear_velocity.y = clampf(diferencia * 7.0, -2.0, 5.0)
			VfxToyJuego.aura_viento(cuerpo, 0.55, true)
			elevados += 1

## R5 · cuánto vive (s, desde que nace) el volumen líquido que crece antes de estallar: su vida (persiste + permanencia) con un mínimo de `Hechizo.ESTALLIDO_MIN_S` y nunca menos de lo que tarda en crecer.
func _t_estallido() -> float:
	return maxf(maxf(h.persiste + h.permanencia, Hechizo.ESTALLIDO_MIN_S), tiempo_crecimiento)

## R5 · el estallido del volumen líquido que ha crecido (`Hechizo.estalla`): el agua revienta y daña en área (`_danar_area`, el mismo de `radio_explosion`) de `Hechizo.radio_estallido` casillas desde su centro, con el daño del hechizo.
func _estallar(dir: Vector3) -> void:
	if lanz == null or not lanz.is_inside_tree():
		return
	estallidos += 1
	eventos_vistos.append("estallido")
	_danar_area(h.radio_estallido, h.dano, _centro_volumen, dir)

## Las tandas de casillas de TODO el hechizo, en orden de tiempo: [{t, celdas, pos: Vector2, dir: Vector2}]. Las casillas de cada tanda son las
## NUEVAS (las que no estaban ya en una anterior): un volumen que crece o viaja deja su rastro sin repetir casillas.
##   1. copias   n volúmenes repartidos a lo largo de X (perpendicular a la mirada), separados lo que mide cada uno de ancho
##   2. nace     en la mano, quieto; si `crece`, empieza a `escala_nace` en planta y su radio crece `crece` m/s hasta el 100 % (`tiempo_de_crecer`)
##   3. viaja    `distancia_max` m desde ahí (a `velocidad`, 8 m/s si es 0), parando donde para `trazar`; 4. rebota `rebotes` veces (el rebote de `trazar`)
func eventos_de(geo: Dictionary, origen: Vector2, d: Vector2) -> Array:
	var props: Dictionary = geo["props"]
	var cas: float = Terreno3D.casilla
	var copias: int = maxi(1, int(props.get("copias", 1.0)))
	var crece: float = float(props.get("crece", 0.0))
	var viaja: float = float(props.get("viaja", 0.0))
	var rebotes: int = int(props.get("rebotes", 0.0))
	var perp: Vector2 = d.orthogonal()
	# de centro a centro: lo que mide cada copia + el hueco entre ellas, pero nunca menos de una casilla (24/10: con la base 0,10 la esfera base mide 0,2 y dos copias caían en la misma casilla)
	var separacion: float = maxf(2.0 * float(geo["x"]) + h.separacion, SEPARACION_COPIAS_MIN_CASILLAS) * cas
	var vel: float = _velocidad_viaje()                                      # m/s = casillas/s
	var semieje_crece: float = maxf(float(geo["x"]), float(geo["z"]))        # el radio que manda el tiempo de crecimiento: el mayor de la planta (la altura nace entera)
	if h.columna:
		semieje_crece = maxf(semieje_crece, float(geo["y"]))                   # 3/11 (R4): un pilar crece también de abajo arriba y manda su altura: la altura NO nace entera
	var fases: Array = fases_crece(crece, h.escala_nace, h.intervalo, semieje_crece)
	tiempo_crecimiento = tiempo_de_crecer(crece, h.escala_nace, semieje_crece)
	var ya: Dictionary = {}
	var eventos: Array = []
	var sigue: bool = h.volumen_viaja                                          # 3/11 (R1): cada paso del volumen sólido que viaja es un evento aunque no gane casillas, con TODAS las que ocupa (su solidez las lleva)
	# Con un número PAR de copias el reparto simétrico (−0,5, +0,5 pasos…) pone sus centros justo en el borde entre dos casillas, y el redondeo de coma flotante los mete a veces en la misma:
	# ᚠ×1 daba 1 casilla en vez de 2 y ᚠ×3 daba 3 en vez de 4 (auditoría D-1). El centro del reparto se corre medio paso (la primera copia, o la mitad de ellas, queda en la mano y el resto
	# a un paso entero): cada centro cae a un número entero de pasos de la mano, nunca en un borde. Con un número impar el reparto es el simétrico de siempre.
	var mitad_copias: int = floori(float(copias - 1) * 0.5)
	for i in range(copias):
		var o: Vector2 = origen + perp * (float(i - mitad_copias) * separacion)
		var di: Vector2 = d.rotated(deg_to_rad((float(i) - float(copias - 1) * 0.5) * h.dispersion))   # abanico: cada copia mira `dispersion` grados más allá que la anterior
		var primero_copia: int = eventos.size()
		for f in fases:
			_evento(eventos, ya, geo, float(f["s"]), o, di, h.retardo + float(f["t"]), sigue, i)
		if viaja > 0.0:
			var t0: float = h.retardo + float((fases.back() as Dictionary)["t"])
			# 8/12/2026: el muro que viaja (ᛁ vertical + ᛇ, o ᛜ + ᛇ) nace `adelanto` casillas por delante de la mano: la ruta se traza desde SU CUERPO, no desde la mano, o una pared a esa distancia no lo pararía
			# (el rayo acababa antes de ella pero el volumen entraba en su casilla). Las posiciones se devuelven relativas a la mano, como siempre (`_evento` vuelve a sumar el adelanto).
			var adel_m: float = Lanzador3D.GeometriaV2.adelanto(geo) * cas if (sigue and Hechizo.MURO_VIAJA_CON_FLECHA) else 0.0
			var recorrido: Array = camino(o + di * adel_m, di, viaja, rebotes)
			if adel_m > 0.0:
				for paso_r in recorrido:
					paso_r["p"] = (paso_r["p"] as Vector2) - (paso_r["d"] as Vector2) * adel_m
			# 19/12/2026 (tierra_identidad, lámina 2 «El muro que cae a la sima», aceptada): el muro de TIERRA que viaja PESA: en cuanto pasa sobre una sima cae dentro y ahí acaba su
			# viaje (la rellena: `_materia_solido`). Si ya nace sobre la sima, no viaja. Un segundo muro pasa por encima de lo rellenado y cae en la fila siguiente.
			var cayo: bool = _cae_en_sima(eventos, primero_copia)
			if cayo:
				recorrido = []
			for j in range(recorrido.size()):
				var paso: Dictionary = recorrido[j]
				var antes_ev: int = eventos.size()
				_evento(eventos, ya, geo, 1.0, paso["p"], paso["d"], t0 + float(j + 1) / vel, sigue, i)
				if _cae_en_sima(eventos, antes_ev):
					recorrido = recorrido.slice(0, j + 1)
					cayo = true
					break
			# El trazo (`camino`) se corta en el BORDE de la sima (el vacío lo para): si el muro de tierra acaba justo delante de una, da un paso más y cae dentro.
			if not cayo and h.elemento == "tierra" and h.solidez > 0.0:
				var ult: Dictionary = recorrido.back() if not recorrido.is_empty() else {"p": o, "d": di}
				# Sigue por encima de lo ya rellenado (losas de tierra) hasta la primera casilla de sima; si topa con otra cosa, nada.
				for k_mas in range(1, 4):
					var p_mas: Vector2 = (ult["p"] as Vector2) + (ult["d"] as Vector2) * cas * float(k_mas)
					var antes_mas: int = eventos.size()
					_evento(eventos, ya, geo, 1.0, p_mas, ult["d"], t0 + float(recorrido.size() + 1) / vel, sigue, i)
					if _cae_en_sima(eventos, antes_mas):
						recorrido.append({"p": p_mas, "d": ult["d"]})
						break
					# (las posiciones del trazo van algo por detrás del cuerpo: el primer paso extra puede caer aún en la casilla de antes, firme)
					# 20/12: SOLO por encima de losas de tierra (antes bastaba con «no sólida» y el muro seguía 3 casillas por el suelo normal: lo cazó prueba_reglas_glifos).
					var previas: Array = []
					if k_mas == 1 and antes_mas > 0:
						previas = ((eventos[antes_mas - 1] as Dictionary).get("ocupa", (eventos[antes_mas - 1] as Dictionary)["celdas"]) as Array)
					var sobre_losas: bool = eventos.size() > antes_mas
					var alguna_losa: bool = false
					for k_ev in range(antes_mas, eventos.size()):
						for c_ev in ((eventos[k_ev] as Dictionary).get("ocupa", (eventos[k_ev] as Dictionary)["celdas"]) as Array):
							var ce: Vector2i = c_ev
							if Terreno3D.plataformas_tierra.has(ce):
								alguna_losa = true
							elif not previas.has(ce):
								sobre_losas = false
					if sobre_losas and not alguna_losa and k_mas == 1:
						eventos.resize(antes_mas)          # el paso extra cayó aún en la casilla de antes: no se repite su materia, solo se mira la siguiente
						continue
					if sobre_losas and alguna_losa:
						recorrido.append({"p": p_mas, "d": ult["d"]})
						continue
					eventos.resize(antes_mas)
					break
			if not golpes_camino.is_empty():
				var fin: Dictionary = recorrido.back() if not recorrido.is_empty() else {"p": o, "d": di}
				eventos.append({"t": t0 + float(recorrido.size()) / vel, "celdas": [], "pos": fin["p"], "dir": fin["d"], "golpes": golpes_camino.duplicate()})
			# 3/11 · R2 (decisión de Pablo: «ᛃ sobre cualquier cosa que viaja = el camino incluye la VUELTA»): el volumen que viaja y `retorna` deshace su ruta hasta la mano. El tramo de vuelta es un tramo nuevo
			# (vuelve a golpear a todos lo que cruza, y su solidez lo sigue) pero NO repite la materia: el fuego o el agua ya quedaron en la ida. La dirección del dibujo (`dir`) es la de siempre; `mueve` es hacia dónde va.
			if h.retorna and not recorrido.is_empty():
				var t_ida: float = t0 + float(recorrido.size()) / vel
				var puntos: Array = [{"p": o, "d": di}] + recorrido
				for k in range(1, puntos.size()):
					var destino: Dictionary = puntos[puntos.size() - 1 - k]
					var desde: Dictionary = puntos[puntos.size() - k]
					var sentido: Vector2 = ((destino["p"] as Vector2) - (desde["p"] as Vector2))
					sentido = sentido.normalized() if sentido.length() > 0.001 else -(desde["d"] as Vector2)
					var cs_vuelta: Array = _celdas_del_volumen(geo, destino["p"] as Vector2, di)
					var ev_vuelta: Dictionary = {"t": t_ida + float(k) / vel, "celdas": cs_vuelta, "pos": destino["p"], "dir": di, "mueve": sentido, "vuelta": true}
					if sigue:
						ev_vuelta["ocupa"] = cs_vuelta
						ev_vuelta["copia"] = i
					eventos.append(ev_vuelta)
		if sigue:
			var t_fin: float = 0.0
			for k in range(primero_copia, eventos.size()):
				t_fin = maxf(t_fin, float((eventos[k] as Dictionary)["t"]))
			for k in range(primero_copia, eventos.size()):
				if (eventos[k] as Dictionary).has("ocupa"):
					(eventos[k] as Dictionary)["fin"] = t_fin
	eventos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
	if eventos.size() > MAX_EVENTOS_V2:
		eventos.resize(MAX_EVENTOS_V2)
	return eventos

## A qué velocidad (m/s = casillas/s) se desplaza lo que viaja: `velocidad`, o la de siempre (8) si el hechizo no la fija.
func _velocidad_viaje() -> float:
	return h.velocidad if h.velocidad > 0.0 else Hechizo.VELOCIDAD_VIAJE_DEFECTO

## Cuánto tarda (s) en llegar a su tamaño entero lo que crece `crece` m/s de RADIO (ESPEC §1.3) desde `escala_nace` × `semieje` hasta `semieje` m: (semieje − semieje × escala_nace) / crece.
## Antes (hasta el 24/10) `crece` era una fracción de escala por segundo: (1 − escala_nace) / crece, igual para un volumen de 0,2 m que para uno de 3 m. Sin `crece`: 0.
static func tiempo_de_crecer(crece: float, escala_nace: float, semieje: float) -> float:
	if crece <= 0.0:
		return 0.0
	return maxf(semieje - semieje * escala_nace, 0.0) / crece

## Fases de crecimiento en planta: [{t, s}] con s de `escala_nace` a 1, repartidas en MUESTRAS_CRECE_V2 pasos iguales del tiempo de crecimiento (el radio crece LINEAL a `crece` m/s). Sin `crece`: una sola
## fase al 100 % en t = 0. `semieje` es el radio entero en m (el mayor de la planta): con 1 m es el tiempo «de referencia». `eventos_de` solo guarda las fases en que el volumen gana una casilla
## nueva (las que no cambian nada no dejan tanda), así que muestrear fino no llena de eventos: es lo que hace que el volumen vuelva a rasterizar justo cuando su radio cruza una casilla.
## (`_intervalo` ya no limita las fases: se conserva solo para no romper a quien llama con tres argumentos.)
static func fases_crece(crece: float, escala_nace: float, _intervalo: float, semieje: float = 1.0) -> Array:
	if crece <= 0.0:
		return [{"t": 0.0, "s": 1.0}]
	var fases: Array = []
	var total: float = tiempo_de_crecer(crece, escala_nace, semieje)
	var paso: float = maxf(total / float(MUESTRAS_CRECE_V2), PASO_CRECE_MIN_S)
	var t: float = 0.0
	while t < total - 0.001:
		fases.append({"t": t, "s": minf(1.0, escala_nace + (1.0 - escala_nace) * t / maxf(total, 0.0001))})
		t += paso
	fases.append({"t": total, "s": 1.0})
	return fases

## Añade la tanda de casillas del volumen a escala `s` (en planta) centrado en `pos`, sin las que ya tenía un evento anterior.
func _evento(eventos: Array, ya: Dictionary, geo: Dictionary, s: float, pos: Vector2, d: Vector2, t: float, con_ocupa: bool = false, copia: int = 0) -> void:
	var gs: Dictionary = geo.duplicate()
	gs["x"] = float(geo["x"]) * s
	gs["z"] = float(geo["z"]) * s
	var nuevas: Array = []
	var todas_en_mapa: Array = []
	var lista_celdas: Array = _celdas_de_paso(gs, pos, d) if con_ocupa else Lanzador3D.GeometriaV2.celdas(gs, pos, d, Terreno3D.casilla)
	for c in lista_celdas:
		var cc: Vector2i = c
		if not Lanzador3D.en_mapa(cc):
			continue
		todas_en_mapa.append(cc)
		if not ya.has(cc):
			ya[cc] = true
			nuevas.append(cc)
	if con_ocupa:
		# R1: el volumen sólido que viaja deja un evento en CADA paso (aunque no gane casillas) con todas las que ocupa en él: su SolidezV2 se mueve con ellas
		eventos.append({"t": t, "celdas": nuevas, "pos": pos, "dir": d, "ocupa": todas_en_mapa, "copia": copia})
	elif not nuevas.is_empty():
		eventos.append({"t": t, "celdas": nuevas, "pos": pos, "dir": d})

## 19/12/2026 (tierra_identidad, lámina 2): ¿algún evento desde `desde` pone TIERRA sólida sobre una casilla de sima (vacío sin losa)? Entonces el muro cae ahí. Apunta la cota del
## borde (los pies de quien lanza, en el momento de lanzar) a la que quedará el relleno.
func _cae_en_sima(eventos: Array, desde: int) -> bool:
	if h == null or h.elemento != "tierra" or lanz == null or h.solidez <= 0.0:
		return false
	for k in range(desde, eventos.size()):
		var ev: Dictionary = eventos[k]
		for c in (ev.get("ocupa", ev["celdas"]) as Array):
			var cc: Vector2i = c
			if Terreno3D.en_mapa(cc) and Terreno3D.es_vacio(cc) and not Terreno3D.plataformas_tierra.has(cc):
				if _cota_borde == INF:
					_cota_borde = (lanz.jugador as Node3D).global_position.y if lanz.jugador != null else Terreno3D.alto_suelo
				return true
	return false

## Las casillas del volumen (a su escala entera) centrado en `pos` mirando a `d`, sin las que quedan fuera del mapa: lo que ocupa en ese paso de su ruta.
func _celdas_del_volumen(geo: Dictionary, pos: Vector2, d: Vector2) -> Array:
	var r: Array = []
	for c in _celdas_de_paso(geo, pos, d):
		if Lanzador3D.en_mapa(c as Vector2i):
			r.append(c)
	return r

## 3/11 (R1): las casillas del volumen centrado en `pos` SIN la propia casilla de `pos` cuando el centro del volumen va más de media casilla por delante (ᛜ + ᛁ: el muro nace una casilla delante de quien lanza). `GeometriaV2.celdas`
## mete siempre la casilla de `pos` (para la esfera base es su centro); en un muro es la de quien lanza, y un volumen que se desplaza no debe arrastrarla consigo. Un volumen quieto no pasa por aquí: no cambia.
func _celdas_de_paso(gs: Dictionary, pos: Vector2, d: Vector2) -> Array:
	var cas: float = Terreno3D.casilla
	var r: Array = Lanzador3D.GeometriaV2.celdas(gs, pos, d, cas)
	var avance: float = Lanzador3D.GeometriaV2.adelanto(gs)
	if avance < 0.5:
		return r
	var c0 := Vector2i(int(floorf(pos.x / cas)), int(floorf(pos.y / cas)))
	var dn: Vector2 = d.normalized() if d.length() > 0.001 else Vector2.RIGHT
	var rel: Vector2 = (Vector2((float(c0.x) + 0.5) * cas, (float(c0.y) + 0.5) * cas) - pos) / cas
	var lz: float = rel.dot(dn) - avance
	var lx: float = rel.dot(dn.orthogonal())
	var sx: float = maxf(float(gs["x"]), 0.0001)
	var sz: float = maxf(float(gs["z"]), 0.0001)
	if (lz * lz) / (sz * sz) + (lx * lx) / (sx * sx) <= 1.0:
		return r
	r.erase(c0)
	return r

## El camino del desplazamiento: una posición por casilla recorrida, [{p: Vector2, d: Vector2}], SIN la de partida. Lo traza `trazar` (para
## en casillas sólidas, barreras y objetos que reaccionan; rebota `rebotes` veces), así que viajar y rebotar es lo MISMO que una flecha.
func camino(origen: Vector2, d: Vector2, viaja: float, rebotes: int, atraviesa: bool = false) -> Array:
	var cas: float = Terreno3D.casilla
	var res: Array = []
	golpes_camino = []
	_celda_tope = SIN_TRAMO
	_normal_tope = Vector3.ZERO
	_trazo_completo = false
	if lanz.mundo == null:
		for k in range(1, int(floorf(viaja)) + 1):
			res.append({"p": origen + d * cas * float(k), "d": d})
		return res
	var inicio := Vector3(origen.x, Lanzador3D.y_pies(Lanzador3D.celda_de(Vector3(origen.x, 0.0, origen.y))) + Terreno3D.ALTO_NIVEL * 0.5, origen.y)
	var altura_antes: int = lanz.altura
	var tr: Dictionary = lanz.trazar(inicio, Vector3(d.x, 0.0, d.y), viaja * cas, 0, data, atraviesa, rebotes, false, h)
	lanz.altura = altura_antes
	var recorrido: float = 0.0
	var siguiente: float = cas
	for tramo in tr["tramos"]:
		_celda_tope = tramo.get("celda_choque", SIN_TRAMO)
		_normal_tope = tramo.get("normal", Vector3.ZERO)
		var a: Vector3 = tramo["desde"]
		var b: Vector3 = tramo["hasta"]
		var largo: float = a.distance_to(b)
		var dd := Vector2((tramo["dir"] as Vector3).x, (tramo["dir"] as Vector3).z)
		while siguiente <= recorrido + largo + 0.001:
			var q: Vector3 = a.lerp(b, (siguiente - recorrido) / maxf(largo, 0.0001))
			res.append({"p": Vector2(q.x, q.z), "d": dd})
			siguiente += cas
		recorrido += largo
		for gp in tramo["golpes"]:
			golpes_camino.append({"obj": gp["obj"], "punto": gp["punto"], "dir": tramo["dir"], "desde": tramo["desde"]})
	# Si el trazo se cortó entre dos casillas (un objeto, una pared), el volumen llega hasta ese punto: ahí es donde «impacta».
	var fin3: Vector3 = tr["fin"]
	var fin2 := Vector2(fin3.x, fin3.z)
	_trazo_completo = origen.distance_to(fin2) >= viaja * cas - 0.001
	var hacia_atras := Vector2(((tr["tramos"] as Array).back() as Dictionary)["dir"].x, ((tr["tramos"] as Array).back() as Dictionary)["dir"].z)
	for _k in range(8):                                   # `trazar` acaba unos centímetros DENTRO de la casilla sólida que lo para: el volumen se queda delante
		if not Lanzador3D.celda_solida(Lanzador3D.celda_de(Vector3(fin2.x, 0.0, fin2.y)), 0):
			break
		fin2 -= hacia_atras * cas * 0.1
	var ultima: Vector2 = (res.back()["p"] as Vector2) if not res.is_empty() else origen
	if fin2.distance_to(ultima) > cas * 0.05:
		var tramos: Array = tr["tramos"]
		var dir_fin := Vector2(((tramos.back() as Dictionary)["dir"] as Vector3).x, ((tramos.back() as Dictionary)["dir"] as Vector3).z)
		res.append({"p": fin2, "d": dir_fin})
	return res

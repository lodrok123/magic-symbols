# Combate3D, capa 9 de 9: muerte y botin: hundirse, caer a la sima, _morir, particulas, muerte elemental, botin, recogibles y ahogo.
extends "res://enemigos/combate/combate_visual.gd"

## Cae al agua honda en la casilla `c`: lo mismo que morir, pero ahogado (ver `_morir(true)`). Lo llama `_ajustar_al_suelo`.
func _hundirse(c: Vector2i) -> void:
	if muerto:
		return
	_punto_hundido = Vector3(position.x, Terreno3D.superficie_agua(c), position.z)
	_empuje = Vector3.ZERO
	_morir(true)

## 19/12/2026 (lámina 8): cae a la SIMA en la casilla `c`: muere como ahogado (sin botín, sin cuerpo en el suelo), pero cayendo al vacío en vez de hundirse en el agua.
func _caer_a_sima(c: Vector2i) -> void:
	if muerto:
		return
	cayo_a_sima = true
	_punto_hundido = Vector3(position.x, position.y, position.z)
	_empuje = Vector3.ZERO
	PlayLog.event("enemigo_cae_sima", {"nombre": nombre, "celda": [c.x, c.y]})
	_morir(true)

## `ahogado`: muere en el agua (A3): sin botín, no cae tumbado sino que se hunde bajo la superficie, avisa a Mundo3D para las burbujas y emite `hundido`.
func _morir(ahogado: bool = false) -> void:
	if muerto:
		return
	_quitar_aviso()
	if quemando > 0.0:
		_reaccionar(Mundo3D.R_APAGADO_AGUA if ahogado else Mundo3D.R_CONSUMIDO)     # muere ardiendo: que se corten las llamas del cuerpo (el agua las apaga)
	muerto = true
	_actualizar_rastros(0.0, true)
	if is_instance_valid(_velo_ojos):
		_velo_ojos.hide()
		_velo_ojos.queue_free()
		_velo_ojos = null
	if _mareo != null:
		_mareo = FeedbackReaccion3D.mareo(self, _mareo, 0.0, 0.0, 0.0)
	_fase_empuje = FASE_NINGUNA                       # muerto o hundido en pleno vuelo: no se levanta
	_t_fase_empuje = 0.0
	se_hundio = ahogado
	if pj != null:
		pj.apagar_sombra()      # V5: sin mancha en el suelo bajo un cuerpo caído o hundiéndose
		if _niebla != null and is_instance_valid(_niebla):
			_niebla.apagar()
	collision_layer = 0
	monitorable = false
	remove_from_group("combate3d")
	if elemental:
		_morir_elemental()
	for n in [_barra_fondo, _barra_perdida, _barra_vida, _marca_debil, _nombre_etiqueta]:
		if n != null:
			(n as Node3D).visible = false
	_actualizar_iconos_estado(false)                  # B2: muerto → los iconos de estado se apagan
	# Si muere en pleno golpe: sin destello blanco, sin aplastamiento ni salto a medias (el tween de muerte encoge pj.scale desde su valor actual).
	_destello = 0.0
	_hitstop = 0.0
	_salto_y = 0.0
	if _tw_salto != null and _tw_salto.is_valid():
		_tw_salto.kill()
	_cancelar_squash()
	_destello_pintar(false)
	_aplicar_tinte(tinte)
	# Tarea E (1/11): la muerte por elemento. `variante` = el elemento del golpe que lo mató (solo fuego, hielo, rayo, agua y tierra; ahogado y elemental, no); `completo` = además lleva el
	# efecto entero (partículas, trozos…): con ACTIVA y dentro del tope MAX_MUERTES_VFX por segundo. Sin cupo: solo tinte y sonido.
	var variante: String = ""
	var completo: bool = false
	if not ahogado and not elemental:
		variante = _elemento_letal()
		if not VARIANTES_MUERTE.has(variante):
			variante = ""
		if variante != "" and Sensacion3D.ACTIVA:
			completo = _cupo_muerte_vfx()
	var derrumbe := _jefe_elem != null and is_instance_valid(_jefe_elem.corteza) and not ahogado
	var dur_hundir: float = 0.0
	if ahogado:
		dur_hundir = _animar_ahogo()
	elif variante == "rayo" and completo:
		pj.set_velocidad_animacion(0.0)                   # rígido: ni clip `death`, la pose del golpe se queda congelada (el AnimationPlayer del árbol, a velocidad 0)
	elif not derrumbe:
		Jugador3D.una_vez(pj, "death")
	if not elemental:
		Sfx3D.play(self, snd_muere)
	var lista: Variant = mundo.get("_goblins")
	if lista is Array:
		(lista as Array).erase(pj)
	PlayLog.event("goblin_muere", {"nombre": nombre, "celda": [Terreno3D.celda_de(position).x, Terreno3D.celda_de(position).y], "ahogado": ahogado})
	Estado.i().enemigo_muerto.emit(Vector2(position.x, position.z), nombre)
	Sensacion3D.muerte(self)                          # gamefeel lote 2: temblor y, si era el último de la sala, cámara lenta
	if ahogado:
		if _jefe_elem != null:
			# 28/12: ahogado = sin botín, salvo las piezas de mejora del jefe (no reaparece: se perderían). Ni oro ni savia. Siempre caben (`Estado.PILA_PIEZAS`).
			tabla_botin_usada = Botin.tabla_enemigo(tabla_botin, Rompible3D.zona_de(mundo, Terreno3D.celda_de(position)))
			botin_soltado = Botin.tirar(tabla_botin_usada).filter(func(it: Dictionary) -> bool: return Objetos.es_pieza(String(it["que"])))
			_guardar_piezas_jefe(botin_soltado)
		_hundir_modelo(dur_hundir)
		return
	var salida: String = "normal"
	if variante != "":
		salida = _muerte_elemental(variante, completo)
	_soltar_botin()
	var tw: Tween = create_tween()
	if derrumbe:
		tw.tween_interval(ElementalJefe.FIN_MUERTE)
		tw.tween_callback(_retirar_cuerpo)
		return
	tw.tween_interval(float(get_meta("espera_retirada",1.4)))
	var esc0: Vector3 = pj.scale
	match salida:
		"desmorona":                                       # fuego: primero se hunde en altura y luego se queda en nada a lo ancho (0,2 + 0,15 s: lo mismo que el encogido de siempre)
			tw.tween_property(pj, "scale:y", esc0.y * 0.01, 0.2)
			tw.tween_property(pj, "scale", esc0 * 0.01, 0.15)
		"nada":                                            # hielo: el modelo ya se fue; solo se espera lo de siempre
			tw.tween_interval(0.35)
		"desliza":                                         # agua: se escurre 0,5 u hacia donde iba mientras encoge
			tw.tween_property(pj, "scale", esc0 * 0.01, 0.35)
			tw.parallel().tween_property(pj, "position", pj.position + _dir_empuje_muerte() * 0.5, 0.35)
		_:
			tw.tween_property(pj, "scale", esc0 * 0.01, 0.35)
	tw.tween_callback(_retirar_cuerpo)

func _retirar_cuerpo() -> void:
	const Soltar = preload("res://presentacion/soltar_materiales.gd")
	Soltar.de(self)
	if is_instance_valid(pj):
		Soltar.de(pj)
		pj.queue_free()
	queue_free()


## =====================================================================================================
##  Muerte por elemento (tarea E, 1/11)
## =====================================================================================================

## El elemento del golpe que lo mata. OJO: NO sale de `_destello_el`, porque `golpe` arranca el destello DESPUÉS de `receive_damage` (que es quien llama a `_morir`) y ahí aún
## está el del golpe anterior; `_num_elemento` sí es el del golpe letal. Sin golpe (daño continuo), muere ardiendo si ardía; el veneno y lo demás, sin elemento.
func _elemento_letal() -> String:
	if _num_golpe:
		return _num_elemento
	return "fuego" if quemando > 0.0 else ""

## ¿Cabe otra muerte con el efecto completo? Como mucho MAX_MUERTES_VFX en el último segundo (reloj de pared). Si cabe, la apunta.
static func _cupo_muerte_vfx() -> bool:
	var ahora: int = Time.get_ticks_msec()
	while not _t_muertes_vfx.is_empty() and ahora - int(_t_muertes_vfx[0]) >= 1000:
		_t_muertes_vfx.pop_front()
	if _t_muertes_vfx.size() >= MAX_MUERTES_VFX:
		return false
	_t_muertes_vfx.append(ahora)
	return true

func _fx_muerte() -> Vfx3D:
	var fx: Variant = mundo.get("_fx") if mundo != null else null
	return fx as Vfx3D if fx is Vfx3D and is_instance_valid(fx) and (fx as Vfx3D).is_inside_tree() else null

## Hacia dónde iba el último empuje (plano XZ, normalizado); si no lo hubo, lejos de la jugadora.
func _dir_empuje_muerte() -> Vector3:
	var d := Vector3(_empuje.x, 0.0, _empuje.z)
	if d.length() < 0.01 and jugador != null and is_instance_valid(jugador):
		d = Vector3(position.x - jugador.position.x, 0.0, position.z - jugador.position.z)
	return d.normalized() if d.length() > 0.01 else Vector3.RIGHT

## Tiñe el cuerpo hacia `c` en `t` s (muerto, `_dibujar_estado` ya no corre: el tinte se queda donde acaba).
func _tenir_muerte(c: Color, t: float) -> void:
	var tw: Tween = create_tween()
	tw.tween_method(_aplicar_tinte, tinte, c, maxf(t, 0.01))

## Las partículas sueltas de la muerte de `el` (las que no dependen del cuerpo, y por eso también las del limo): ceniza y llamitas, salpicadura y vapor, polvo y grietas.
## `con_cuerpo` = quien llama ya trae su propio remate de rayo y de hielo (el goblin rígido, los trozos); sin cuerpo (el limo) basta un chispazo.
func _particulas_muerte(el: String, con_cuerpo: bool) -> void:
	var fx: Vfx3D = _fx_muerte()
	var p: Vector3 = position + Vector3(0.0, altura * 0.5, 0.0)
	match el:
		"fuego":
			if fx != null:
				fx.ceniza(p)
				var l: Node3D = fx.llamas(position, 0.5, 0.3)
				get_tree().create_timer(0.8).timeout.connect(l.queue_free)
		"agua":
			if fx != null:
				fx.salpicadura(position, 1.2)
				fx.vapor(p)
		"tierra":
			Sensacion3D.polvo(mundo, position, 1.2)
			if fx != null:
				fx.grietas(position, 0.6, 1.5)
		"rayo":
			if fx != null and not con_cuerpo:
				fx.chispazo(p, "rayo")
		"hielo":
			if fx != null and not con_cuerpo:
				fx.chispazo_suave(p, Vfx3D.COLOR["hielo"])

## E1/E2: la muerte de `el` (fuego, hielo, rayo, agua o tierra). Suena el remate del elemento; con `Sensacion3D.ACTIVA` además se tiñe (fuego y hielo) y, si `completo` (cupo de
## MAX_MUERTES_VFX por segundo), lleva el efecto entero. Los hijos pueden sobrescribirla (llamando a `super`). Devuelve cómo acaba el cuerpo, que `_morir` anima tras 1,4 s:
## «normal» (encoge), «desmorona» (fuego: baja en altura y luego a lo ancho), «nada» (hielo: el modelo ya se rompió) o «desliza» (agua: encoge escurriéndose 0,5 u).
func _muerte_elemental(el: String, completo: bool) -> String:
	Sfx.play(self, String(SONIDO_MUERTE.get(el, "")))
	if not Sensacion3D.ACTIVA or pj == null or not is_instance_valid(pj):
		return "normal"
	if el == "fuego":
		_tenir_muerte(TINTE_CARBON, T_MUERTE_TINTE)
	elif el == "hielo":
		_tenir_muerte(TINTE_HIELO, T_MUERTE_HIELO)
	if not completo:
		return "normal"
	Sensacion3D.cuenta["muerte_vfx"] = int(Sensacion3D.cuenta["muerte_vfx"]) + 1
	_particulas_muerte(el, true)
	match el:
		"fuego":
			return "desmorona"
		"hielo":
			for m in _materiales:                          # emisión fría mientras se congela del todo
				var mat: StandardMaterial3D = m as StandardMaterial3D
				if is_instance_valid(mat):
					mat.emission_enabled = true
					mat.emission = Color(0.45, 0.75, 1.0)
					mat.emission_energy_multiplier = 0.8
			var tw: Tween = create_tween()
			tw.tween_interval(T_MUERTE_HIELO)
			tw.tween_callback(_romper_hielo)
			return "nada"
		"rayo":
			_sacudir_rigido()
		"agua":
			return "desliza"
		"tierra":
			var hundir: Tween = create_tween()
			hundir.tween_property(pj, "position:y", pj.position.y - 0.3, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return "normal"

## Hielo: el cuerpo se rompe. El modelo desaparece de golpe, un chispazo suave y 6-8 trozos que caen y se funden en 1 s.
func _romper_hielo() -> void:
	if pj == null or not is_instance_valid(pj):
		return
	pj.visible = false
	var p: Vector3 = position + Vector3(0.0, altura * 0.5, 0.0)
	var fx: Vfx3D = _fx_muerte()
	if fx != null:
		fx.chispazo_suave(p, Vfx3D.COLOR["hielo"])
	TrozosHielo3D.crear(mundo if mundo != null else get_parent(), p, TINTE_HIELO.clamp(Color(0, 0, 0, 1), Color(1, 1, 1, 1)), clampi(N_TROZOS_HIELO, 1, 12), altura)

## Rayo: rígido (sin clip de muerte; el árbol de animación está a velocidad 0), tiembla en sitio T_MUERTE_RAYO s (`_respingar` repetido), suelta tres chispazos y cae de golpe
## (rotación X de 90° en 0,15 s).
func _sacudir_rigido() -> void:
	var base: Vector3 = pj.position
	var fx: Vfx3D = _fx_muerte()
	var p: Vector3 = position + Vector3(0.0, altura * 0.5, 0.0)
	var tw: Tween = create_tween()
	var pasos: int = 5
	for i in range(pasos):
		tw.tween_callback(func() -> void:
			_respingar(Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU))
			if fx != null and is_instance_valid(fx) and i % 2 == 0:
				fx.chispazo(p, "rayo"))
		tw.tween_interval(T_MUERTE_RAYO / float(pasos))
	tw.tween_callback(func() -> void:
		respingo = Vector3.ZERO
		if is_instance_valid(pj):
			pj.position = base)
	tw.tween_property(pj, "rotation:x", PI * 0.5, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var sync: Tween = create_tween()                      # muerto, `_physics_process` ya no pone el modelo donde toca: se le copia el respingo aquí
	sync.tween_method(func(_t: float) -> void:
		if is_instance_valid(pj):
			pj.position = base + respingo, 0.0, 1.0, T_MUERTE_RAYO)

## F1 (29/10): el botín de este enemigo, por su tabla (`Botin.tirar(tabla_botin)`; más `goblin_escudo` si su escudo ardió). El oro de la tabla se sustituye por `oro` si la pieza lo fija
## (`oro` > 0: el goblin inicial del Bosque da 20, el gato 15…) y se quita si `oro` es 0 (un muñeco sin recompensa). Lo llaman también los enemigos con muerte propia (limo).
## 10/12: la tabla sale del BIOMA de su casilla (`Rompible3D.zona_de`): `loot_<bioma>_enemigos_<especie>` si existe (goblin, limo, chamán, loberno, canouro en el bosque; goblin, limo, chamán, gólem, mouro en
## las ruinas); si no, `tabla_botin` como siempre (elemental, ánima, pj, cualquier enemigo en una zona sin tabla). La vida y la tinta no pasan por aquí: `_soltar_recogibles`.
func _soltar_botin() -> void:
	var bioma: String = Rompible3D.zona_de(mundo, Terreno3D.celda_de(position))
	tabla_botin_usada = Botin.tabla_enemigo(tabla_botin, bioma)
	var lista: Array = Botin.tirar(tabla_botin_usada)
	if escudo_quemado:
		lista.append_array(Botin.tirar("goblin_escudo"))
	var final: Array = []
	for it in lista:
		var d: Dictionary = it as Dictionary
		if String(d["que"]) == Botin.ORO:
			if oro <= 0:
				continue
			d["n"] = oro                                   # (con cuota < 1 el `oro` ya viene repartido por quien lo dividió)
		elif cuota_botin < 1.0 and randf() >= cuota_botin:
			continue                                       # §11.5: un trozo de un limo dividido saca los materiales con su parte de probabilidad (el total esperado, el del original)
		final.append(d)
	botin_soltado = final
	var al_suelo: Array = final
	if _jefe_elem != null:
		al_suelo = _guardar_piezas_jefe(final)
	Botin.soltar(mundo, position, al_suelo, jugador)
	_soltar_recogibles()

## 28/12: el jefe no reaparece y el suelo no se guarda en la partida: sus piezas de mejora (el engarce del tercer hueco) van directas a la bolsa, para que no se puedan
## perder. Devuelve lo demás de `lista` (y lo que no quepa), que cae al suelo como siempre. No toca `lista`.
func _guardar_piezas_jefe(lista: Array) -> Array:
	var al_suelo: Array = []
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
	for it in lista:
		var d: Dictionary = it as Dictionary
		var id: String = String(d["que"])
		if not Objetos.es_pieza(id):
			al_suelo.append(d)
			continue
		var n: int = int(d["n"])
		var entra: int = Estado.i().agregar(id, n)
		if entra > 0:
			AvisoObjeto.mostrar(lanz, id, entra)
			PlayLog.event("objeto_suelo", {"objeto": id, "n": entra})
		if entra < n:
			var resto: Dictionary = d.duplicate()          # copia: `botin_soltado` conserva la lista completa
			resto["n"] = n - entra
			al_suelo.append(resto)
	return al_suelo

## §11.4: la probabilidad de soltar vida con la vida (más la curación pendiente) en la fracción `h` (0..1) de la máxima. 6/12: lineal por tramos (ver arriba).
static func prob_vida(h: float) -> float:
	h = clampf(h, 0.0, 1.0)
	if h >= VIDA_H_NULA:
		return 0.0
	if h >= VIDA_H_MEDIA:
		return VIDA_P_MEDIA * (VIDA_H_NULA - h) / maxf(VIDA_H_NULA - VIDA_H_MEDIA, 0.0001)
	if h > VIDA_H_BAJA:
		return lerpf(VIDA_P_MEDIA, VIDA_P_BAJA, (VIDA_H_MEDIA - h) / maxf(VIDA_H_MEDIA - VIDA_H_BAJA, 0.0001))
	return VIDA_P_BAJA

## §11.4: la vida que curarían los recogibles de vida que siguen en el suelo a ≤ VIDA_PENDIENTE_CASILLAS de `jug`.
static func curacion_pendiente(arbol: SceneTree, jug: Node3D) -> float:
	if arbol == null or jug == null:
		return 0.0
	var r: float = VIDA_PENDIENTE_CASILLAS * Terreno3D.casilla
	var suma: float = 0.0
	for b in arbol.get_nodes_in_group(Botin3D.GRUPO_VIDA):
		if is_instance_valid(b) and (b as Botin3D)._vivo and (b as Node3D).global_position.distance_to(jug.global_position) <= r:
			suma += (b as Botin3D).valor
	return suma

## §11.5: apunta en `cuentas` (y en PlayLog) un movimiento de recogibles.
static func contar(tipo: String, campo: String, cantidad: float) -> void:
	if not cuentas.has(tipo):
		cuentas[tipo] = {"generado": 0.0, "recogido": 0.0, "recuperado": 0.0, "desperdiciado": 0.0, "caducado": 0.0}
	(cuentas[tipo] as Dictionary)[campo] = float((cuentas[tipo] as Dictionary)[campo]) + cantidad

func _soltar_recogibles() -> void:
	if not suelta_recogibles or not premia_tinta or is_in_group("muneco") or mundo == null or not (mundo is Node3D):
		return
	var jug: Jugador3D = jugador if jugador != null and is_instance_valid(jugador) else Botin.jugador_de(mundo)
	var t: float = TINTA_MATAR_GRANDE if (masa >= MASA_GRANDE or elemental) else TINTA_MATAR
	var por_debil: bool = debil != "" and _elemento_letal() == debil
	var por_reaccion: bool = false
	for m in get_meta_list():
		if String(m).begins_with("tinta_reaccion_"):
			por_reaccion = true
			break
	if por_debil or por_reaccion:
		t += TINTA_MATAR_EXTRA
	t *= cuota_botin                                    # §11.5: un trozo de limo dividido, su parte
	soltar_recogibles_en(mundo as Node3D, jug, position, t, cuota_botin, es_reposicion, {"debil": por_debil, "reaccion": por_reaccion})

## 6/12: lo que suelta UN enemigo muerto en `pos`: la tinta `t` (ya con su cuota) en una o dos gotas y, según la curva, la savia. Lo usa `_soltar_recogibles` y los jefes que no son
## Combate3D (`soltar_recogibles_jefe`). `cuota` multiplica la probabilidad de vida; `reposicion` = fuera de la red de seguridad. `extra_log` se suma al evento «gota_tinta».
static func soltar_recogibles_en(p_mundo: Node3D, jug: Jugador3D, pos: Vector3, t: float, cuota: float = 1.0, reposicion: bool = false, extra_log: Dictionary = {}) -> void:
	if p_mundo == null:
		return
	if GOTAS_TINTA and t > 0.0:
		var n: int = _soltar_gotas(p_mundo, jug, pos, t)
		contar(Botin3D.TIPO_TINTA, "generado", t)
		var d: Dictionary = {"tinta": snappedf(t, 0.01), "gotas": n, "cuota": snappedf(cuota, 0.01)}
		d.merge(extra_log, true)
		PlayLog.event("gota_tinta", d)
	if RECOGIBLES_VIDA and jug != null:
		var vmax: float = maxf(Estado.i().vida_max, 1.0)
		var pendiente: float = curacion_pendiente(p_mundo.get_tree(), jug) if p_mundo.is_inside_tree() else 0.0
		var h: float = clampf((jug.vida + pendiente) / vmax, 0.0, 1.0)
		var prob: float = prob_vida(h) * cuota
		var tirada: float = tirada_recogible_forzada if tirada_recogible_forzada >= 0.0 else randf()
		var segura: bool = VIDA_RACHA_ACTIVA and not reposicion and prob > 0.0 and racha_sin_vida >= VIDA_RACHA_MAX
		if segura or tirada < prob:
			var cura: float = vmax * RECOGIBLE_VIDA_FRACCION
			Botin3D.soltar_recogible(p_mundo, jug, Botin3D.TIPO_VIDA, cura, pos)
			contar(Botin3D.TIPO_VIDA, "generado", cura)
			PlayLog.event("recogible_vida", {"vida": cura, "h": snappedf(h, 0.01), "pendiente": pendiente, "p": snappedf(prob, 0.001), "racha_antes": racha_sin_vida, "segura": segura})
			racha_sin_vida = 0
		elif prob > 0.0 and not reposicion:
			racha_sin_vida += 1
			PlayLog.event("sin_vida", {"h": snappedf(h, 0.01), "p": snappedf(prob, 0.001), "racha": racha_sin_vida})

## 6/12: suelta la tinta `t` en `pos`: dos gotas de la mitad que saltan a GOTA_SALTO_MIN–GOTA_SALTO_MAX casillas del cuerpo, en lados opuestos (si GOTA_DIVIDIDA y t ≥ GOTA_DIVIDE_MIN),
## o una sola. Cada destino se busca libre (dentro del mapa, sin muro ni agua, a la altura del cuerpo); si no hay ninguno, la gota cae donde caía antes. Devuelve cuántas.
static func _soltar_gotas(p_mundo: Node3D, jug: Jugador3D, pos: Vector3, t: float) -> int:
	if not GOTA_DIVIDIDA or t < GOTA_DIVIDE_MIN:
		Botin3D.soltar_recogible(p_mundo, jug, Botin3D.TIPO_TINTA, t, pos)
		return 1
	var a0: float = randf() * TAU
	for i in range(2):
		var destino: Vector3 = Vector3.INF
		var lejos: float = randf_range(GOTA_SALTO_MIN, GOTA_SALTO_MAX) * Terreno3D.casilla
		for dist in [lejos, GOTA_SALTO_ESTRECHO * Terreno3D.casilla]:
			for giro in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
				var ang: float = a0 + float(i) * PI + float(giro)
				var p: Vector3 = pos + Vector3(cos(ang), 0.0, sin(ang)) * float(dist)
				# 7/12: a la distancia larga, que no atraviese un muro (el punto medio también libre)
				if _punto_libre(p, pos.y) and _punto_libre(pos.lerp(p, 0.5), pos.y):
					destino = p
					break
			if destino != Vector3.INF:
				break
		Botin3D.soltar_recogible(p_mundo, jug, Botin3D.TIPO_TINTA, t * 0.5, pos, destino)
	return 2

static func _punto_libre(p: Vector3, y_cuerpo: float) -> bool:
	if not Terreno3D.hay_mundo():
		return true
	var c: Vector2i = Terreno3D.celda_de(p)
	return Terreno3D.en_mapa(c) and not Terreno3D.bloqueada(c) and not Terreno3D.es_agua(c) and absf(Terreno3D.y_pies(c) - y_cuerpo) <= 0.8

## 6/12: el verraco, la coca y el dragón (jefes que no heredan de Combate3D) sueltan tinta grande y, según la curva, savia donde caen. `origen` = el jefe (su padre es el mundo).
static func soltar_recogibles_jefe(origen: Node3D) -> void:
	if not JEFES_SUELTAN or origen == null or not origen.is_inside_tree():
		return
	var m: Node3D = origen.get_parent() as Node3D
	if m == null:
		return
	soltar_recogibles_en(m, Botin.jugador_de(m), origen.global_position, TINTA_MATAR_GRANDE, 1.0, false, {"jefe": String(origen.name)})

## Pone el clip «Drowning» si el modelo lo trae Y el árbol de animación lo admite (el grafo reducido de los enemigos hoy no: ver el encargo del informe). Si no, la pose de
## muerte de siempre. Devuelve cuánto debe durar el hundimiento: lo que dura el clip (así la cabeza se pierde justo al acabar el forcejeo) o TIEMPO_HUNDIMIENTO sin clip.
## Ya no se espera al 60 % del clip: se empieza a bajar en el acto y es la curva (HUNDIMIENTO_CURVA) la que hace que al principio apenas se hunda.
func _animar_ahogo() -> float:
	if pj == null or not is_instance_valid(pj):
		return TIEMPO_HUNDIMIENTO
	var dur: float = pj.duracion(CLIP_AHOGARSE)
	if dur > 0.0:
		pj.animacion_actual = ""
		pj.set_velocidad_animacion(1.0, false)            # el hundimiento dura lo que el clip (así lo cuenta `dur`): sin ritmo
		pj.jugar(CLIP_AHOGARSE, true)
		if pj.animacion_actual == CLIP_AHOGARSE:
			return dur
	Jugador3D.una_vez(pj, "death")
	return TIEMPO_HUNDIMIENTO

## Altura relativa del hundimiento (0 = en la superficie, 1 = todo el recorrido) para el progreso `p` (0..1): curva potencial y, encima, rebotes de flotación
## que se apagan al final. Es función pura para poder medirla en las pruebas.
static func perfil_hundimiento(p: float) -> float:
	p = clampf(p, 0.0, 1.0)
	return pow(p, HUNDIMIENTO_CURVA)

## Subida (en u, >= 0) por los rebotes de flotación en el progreso `p`: |seno| apagado con (1 - p), así nunca sube de la superficie y a p = 1 vale 0.
static func rebote_hundimiento(p: float) -> float:
	p = clampf(p, 0.0, 1.0)
	return absf(sin(p * PI * HUNDIMIENTO_REBOTES)) * HUNDIMIENTO_REBOTE_ALTURA * (1.0 - p)

## El hundimiento en sí: avisa a Mundo3D («hundido», en la superficie, para las burbujas) y emite `hundido` UNA vez, en el contacto con el agua (no al final), y
## baja el modelo bajo el agua durante `duracion` s con la curva de arriba. El nodo no se libera hasta que acaba.
## Se mueve el modelo y no este nodo: `_physics_process` ya no corre (muerto) y es el que copiaba la posición. Sin botín.
func _hundir_modelo(duracion: float) -> void:
	if cayo_a_sima:
		_caer_modelo_sima()
		return
	texto_grande("¡Hundido!", COLORES["agua"], 0.1)
	duracion_hundimiento = maxf(duracion, 0.1)         # lo lee el Pipeline (`ReaccionesVfx3D.dura_hundimiento`): burbujas y sonido duran lo que el cuerpo tarda en bajar
	if Mundo3D.actual != null:
		Mundo3D.actual.avisar_impacto(_punto_hundido, AVISO_HUNDIDO, maxf(_radio_cuerpo(), 0.4) * 1.5)
	_reaccionar(Mundo3D.R_HUNDIDO, _punto_hundido)          # A4: el mismo hecho que el aviso `impacto` de arriba (conviven: los usan consumidores distintos)
	hundido.emit(self)
	if pj == null or not is_instance_valid(pj):
		queue_free()
		return
	var y_ini: float = pj.position.y
	var y_fin: float = minf(_punto_hundido.y, y_ini) - altura - PROFUNDIDAD_EXTRA_HUNDIDO
	var modelo: Pj3D = pj
	var tw: Tween = create_tween()
	tw.tween_method(func(p: float) -> void:
		if is_instance_valid(modelo):
			modelo.position.y = lerpf(y_ini, y_fin, perfil_hundimiento(p)) + rebote_hundimiento(p),
		0.0, 1.0, maxf(duracion, 0.1))
	tw.tween_callback(func() -> void:
		if is_instance_valid(pj):
			pj.queue_free()
		queue_free())

## 19/12/2026 (lámina 8): la caída a la sima: «¡Al vacío!», el cuerpo baja acelerando `CAIDA_SIMA_U` u y encoge; sin burbujas ni aviso de agua. Emite `hundido` como el ahogado.
func _caer_modelo_sima() -> void:
	texto_grande("¡Al vacío!", COLORES["tierra"] if COLORES.has("tierra") else Color(0.75, 0.55, 0.3), 0.1)
	duracion_hundimiento = CAIDA_SIMA_S
	hundido.emit(self)
	if pj == null or not is_instance_valid(pj):
		queue_free()
		return
	var tw: Tween = create_tween()
	tw.tween_property(pj, "position:y", pj.position.y - CAIDA_SIMA_U, CAIDA_SIMA_S).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(pj, "scale", pj.scale * 0.6, CAIDA_SIMA_S)
	tw.tween_callback(func() -> void:
		if is_instance_valid(pj):
			pj.queue_free()
		queue_free())

## Moneda de oro que se recoge al pasar cerca. Gamefeel lote 2: al soltarse SALTA desde el cuerpo hasta su sitio (un arco con un botecito) y, ya en el suelo, si ella
## pasa a menos de RADIO_IMAN se IMANTA: vuela hacia ella acelerando y se recoge al llegar, con su «ting». Con `Sensacion3D.ACTIVA` = false, como antes: aparece en su sitio
## y se coge a menos de RADIO_COGER.
class Botin3D extends MeshInstance3D:
	const T_SALTO: float = 0.42          ## s del arco desde el cuerpo hasta donde se queda
	const ALTO_SALTO: float = 0.9        ## u que sube el arco
	const RADIO_IMAN: float = 2.4        ## u (en el plano) a las que empieza a ir hacia ella
	const ACEL_IMAN: float = 40.0        ## u/s² con que acelera hacia ella
	const VEL_IMAN_MAX: float = 14.0
	const RADIO_COGER: float = 1.1       ## u a las que se coge sin imán (el de siempre)
	const RADIO_LLEGA: float = 0.45      ## u a las que se coge cuando viene imantada
	var jugador: Jugador3D = null
	var cantidad: int = 10
	var imantada: bool = false
	## C1 (22/11): el mismo recogible sirve para el oro, la GOTA DE TINTA y el de VIDA. Los dos nuevos curan al cogerlos y desaparecen a los RECOGIBLE_DURA s, parpadeando antes.
	const TIPO_ORO: String = "oro"
	const TIPO_TINTA: String = "tinta"
	const TIPO_VIDA: String = "vida"
	const COLOR_VIDA: Color = Color("A3242E")            ## 6/12: color de la SAVIA (antes rosa-rojo de corazón 0,95·0,32·0,38; Pablo vetó los corazones)
	const COLOR_VETA: Color = Color("D9A55B")             ## las vetas doradas de la savia
	const COLOR_BROTE: Color = Color(0.36, 0.66, 0.27)    ## el brote verde de la savia
	const T_PARPADEO: float = 2.0                          ## s finales en que parpadea
	const TANDA_TINTA_MS: int = 900                        ## 22/12: las gotas recogidas con menos de esto entre una y otra son la misma tanda y suenan una sola vez
	static var _ultima_tinta_ms: int = -100000             ## cuándo se recogió la última gota
	const GRUPO_VIDA: String = "recogible_vida"           ## §11.4: los de vida vivos (la curación pendiente los suma)
	var tipo: String = TIPO_ORO
	var valor: float = 0.0                                 ## tinta o vida que da (el oro usa `cantidad`)
	var dura: float = -1.0                                 ## s que le quedan en el suelo (< 0 = para siempre, el oro)
	var _amp_bote: float = 0.06                            ## u de subida y bajada mientras espera en el suelo (la savia, más)
	var _mat_pulso: StandardMaterial3D = null              ## material de la savia: su brillo late
	var _t: float = 0.0
	var _base_y: float = 0.0
	var _vivo: bool = true
	var _t_salto: float = -1.0           ## < 0 = ya en su sitio
	var _desde: Vector3 = Vector3.ZERO
	var _hasta: Vector3 = Vector3.ZERO
	var _vel: float = 0.0

	static var _moneda: ArrayMesh = null

	## 23/12/2026 (Pablo: «vamos a ir mejorando el drop del escenario»): la moneda era una esfera aplastada. Ahora es una moneda de canto: disco, cordón en el borde y un trisquel de tres botones
	## en cada cara. Gira de pie, así que el brillo le recorre la cara.
	static func malla_moneda() -> ArrayMesh:
		if _moneda != null:
			return _moneda
		var de_canto := Basis(Vector3.RIGHT, PI * 0.5)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var hondo := Color(0.62, 0.36, 0.07)
		var claro := Color(1.0, 0.80, 0.34)
		var disco := CylinderMesh.new()
		disco.top_radius = 0.155
		disco.bottom_radius = 0.155
		disco.height = 0.035
		disco.radial_segments = 24
		disco.rings = 1
		_sumar_malla(st, disco, Transform3D(de_canto, Vector3.ZERO), hondo)
		var cordon := TorusMesh.new()
		cordon.inner_radius = 0.135
		cordon.outer_radius = 0.18
		cordon.rings = 24
		cordon.ring_segments = 8
		_sumar_malla(st, cordon, Transform3D(de_canto, Vector3.ZERO), claro)
		var boton := SphereMesh.new()
		boton.radius = 0.042
		boton.height = 0.05
		boton.radial_segments = 10
		boton.rings = 5
		for k in range(3):
			var a: float = PI * 0.5 + TAU * float(k) / 3.0
			for cara in [-1.0, 1.0]:
				_sumar_malla(st, boton, Transform3D(de_canto, Vector3(cos(a) * 0.066, sin(a) * 0.066, 0.016 * float(cara))), claro)
		_moneda = st.commit()
		return _moneda

	## `append_from` no lleva color por vértice: se copian los triángulos a mano con el suyo.
	static func _sumar_malla(st: SurfaceTool, malla: PrimitiveMesh, t: Transform3D, color: Color) -> void:
		var a: Array = malla.get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
			st.set_color(color)
			st.set_normal((t.basis * n[i]).normalized())
			st.add_vertex(t * v[i])

	static func soltar(p_mundo: Node3D, p_jugador: Jugador3D, p_cantidad: int, pos: Vector3) -> Botin3D:
		var b := Botin3D.new()
		b.jugador = p_jugador
		b.cantidad = p_cantidad
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true               # el campo de la moneda, hondo; cordón y trisquel, claros
		m.metallic = 0.25
		m.roughness = 0.35
		m.emission_enabled = true
		m.emission = Color(0.42, 0.22, 0.03)
		m.emission_energy_multiplier = 0.6
		b.mesh = malla_moneda()
		b.material_override = m
		b.name = "Oro"
		b._hasta = pos + Vector3(randf_range(-0.4, 0.4), 0.3, randf_range(0.2, 0.6))
		b._base_y = pos.y + 0.3
		if Sensacion3D.ACTIVA:
			b._desde = pos + Vector3(0.0, 0.6, 0.0)
			b._t_salto = 0.0
			b.position = b._desde
		else:
			b.position = b._hasta
		p_mundo.add_child(b)
		return b

	## C1 (22/11): una GOTA DE TINTA (`TIPO_TINTA`, color del pigmento activo) o un recogible de VIDA (`TIPO_VIDA`, la SAVIA), que dan `p_valor` al cogerlos.
	## 6/12: `p_destino` (finito) = donde se queda la gota tras el salto (la tinta en dos gotas); `Vector3.INF` = el sitio al azar de siempre.
	static func soltar_recogible(p_mundo: Node3D, p_jugador: Jugador3D, p_tipo: String, p_valor: float, pos: Vector3, p_destino: Vector3 = Vector3.INF) -> Botin3D:
		var b: Botin3D = soltar(p_mundo, p_jugador, 0, pos)
		b.material_override = null                        # el oro era de la moneda
		b.tipo = p_tipo
		b.valor = p_valor
		b.dura = Combate3D.RECOGIBLE_DURA
		b.name = "GotaTinta" if p_tipo == TIPO_TINTA else "RecogibleVida"
		if p_destino.is_finite():
			b._hasta = Vector3(p_destino.x, pos.y + 0.3, p_destino.z)
			if not b.saltando():
				b.position = b._hasta
		if p_tipo == TIPO_VIDA:
			b.add_to_group(GRUPO_VIDA)
			b._amp_bote = 0.12
			_montar_savia(b)
			return b
		var col: Color = COLOR_VIDA
		if p_tipo == TIPO_TINTA:
			var lz: Node = p_mundo.get_tree().get_first_node_in_group("spellcaster") if p_mundo.is_inside_tree() else null
			var t: Variant = lz.get("tinta") if lz != null else null
			col = (t as Tinta).color() if t is Tinta else Color(0.25, 0.4, 0.95)
		var forma := SphereMesh.new()                       # la esfera de abajo se descarta con la gota de verdad
		forma.radius = 0.15
		forma.height = 0.42
		forma.radial_segments = 12
		forma.rings = 6
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.25
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 0.9
		forma.material = m
		b.mesh = forma
		b.set_meta("color", col)
		if p_tipo == TIPO_TINTA:
			GotaTinta3D.montar(b, col)                     # 24/11 (gamefeel, concepto de Pablo): la gota de verdad, con su charco; la esfera de arriba se descarta
		return b

	## 6/12: la SAVIA (provisional, primitivas; Pablo vetó los corazones): una gota roja #A3242E algo mayor que la de tinta, con dos VETAS doradas #D9A55B (anillos finos que giran con ella)
	## y un BROTE verde encima (tallo y dos hojitas). Brilla con un pulso suave y rebota más que el oro, para leerse de lejos y distinguirse de la gota azul de tinta.
	static func _montar_savia(b: Botin3D) -> void:
		var cuerpo := SphereMesh.new()
		cuerpo.radius = 0.2
		cuerpo.height = 0.4
		cuerpo.radial_segments = 14
		cuerpo.rings = 8
		var m := StandardMaterial3D.new()
		m.albedo_color = COLOR_VIDA
		m.roughness = 0.2
		m.emission_enabled = true
		m.emission = COLOR_VIDA
		m.emission_energy_multiplier = 0.9
		cuerpo.material = m
		b.mesh = cuerpo
		b._mat_pulso = m
		b.set_meta("color", COLOR_VIDA)
		var oro := StandardMaterial3D.new()
		oro.albedo_color = COLOR_VETA
		oro.metallic = 0.5
		oro.roughness = 0.3
		oro.emission_enabled = true
		oro.emission = COLOR_VETA
		oro.emission_energy_multiplier = 0.7
		var vetas := MeshInstance3D.new()
		vetas.name = "Vetas"
		var anillo := TorusMesh.new()
		anillo.inner_radius = 0.2
		anillo.outer_radius = 0.216
		anillo.rings = 20
		anillo.ring_segments = 6
		vetas.mesh = anillo
		vetas.material_override = oro
		vetas.rotation = Vector3(PI * 0.5, 0.0, 0.0)           # anillo vertical
		b.add_child(vetas)
		var veta2 := MeshInstance3D.new()
		veta2.name = "Veta2"
		veta2.mesh = anillo
		veta2.material_override = oro
		veta2.rotation = Vector3(PI * 0.5, 0.0, PI * 0.5)      # otro, cruzado con el primero
		b.add_child(veta2)
		var verde := StandardMaterial3D.new()
		verde.albedo_color = COLOR_BROTE
		verde.roughness = 0.5
		verde.emission_enabled = true
		verde.emission = COLOR_BROTE
		verde.emission_energy_multiplier = 0.4
		var brote := MeshInstance3D.new()
		brote.name = "Brote"
		var tallo := CylinderMesh.new()
		tallo.top_radius = 0.014
		tallo.bottom_radius = 0.02
		tallo.height = 0.14
		brote.mesh = tallo
		brote.material_override = verde
		brote.position = Vector3(0.0, 0.26, 0.0)
		b.add_child(brote)
		for lado in [-1.0, 1.0]:
			var hoja := MeshInstance3D.new()
			hoja.name = "Hoja"
			var hm := SphereMesh.new()
			hm.radius = 0.07
			hm.height = 0.05
			hm.radial_segments = 8
			hm.rings = 4
			hoja.mesh = hm
			hoja.material_override = verde
			hoja.position = Vector3(0.07 * lado, 0.34, 0.0)
			hoja.rotation = Vector3(0.0, 0.0, -0.5 * lado)
			b.add_child(hoja)

	## ¿Está todavía saltando hacia su sitio? (las pruebas lo leen)
	func saltando() -> bool:
		return _t_salto >= 0.0

	func _process(delta: float) -> void:
		if not _vivo:
			return
		if dura >= 0.0 and _t_salto < 0.0 and not imantada:
			dura -= delta
			visible = dura > T_PARPADEO or fmod(dura, 0.25) > 0.1     # parpadea al final: hay que ir a por él
			if dura <= 0.0:
				_vivo = false
				Combate3D.contar(tipo, "caducado", valor)
				PlayLog.event("recogible_perdido", {"tipo": tipo, "valor": snappedf(valor, 0.01)})
				queue_free()
				return
		_t += delta
		rotate_y(delta * (2.0 if not imantada else 9.0))
		if _mat_pulso != null:
			_mat_pulso.emission_energy_multiplier = 0.9 + 0.5 * sin(_t * 5.0)          # 6/12: la savia late
		if tipo == TIPO_TINTA:                                  # 24/11 (gamefeel): el charco solo con ella quieta; imantada, se estira hacia ella
			var hacia_j: Vector3 = jugador.position + Vector3(0.0, 0.8, 0.0) - position if jugador != null and is_instance_valid(jugador) else Vector3.ZERO
			GotaTinta3D.al_paso(self, _t_salto < 0.0 and not imantada, _base_y - 0.3, imantada, hacia_j, _vel)
		if _t_salto >= 0.0:
			_t_salto += delta
			var u: float = clampf(_t_salto / T_SALTO, 0.0, 1.0)
			var plano: Vector3 = _desde.lerp(_hasta, u)
			var arco: float = 4.0 * ALTO_SALTO * u * (1.0 - u)
			var bote: float = absf(sin(clampf((_t_salto - T_SALTO) / 0.18, 0.0, 1.0) * PI)) * 0.12
			position = Vector3(plano.x, lerpf(_desde.y, _base_y, u) + arco + bote, plano.z)
			if _t_salto >= T_SALTO + 0.18 or (_t_salto >= T_SALTO and _cerca_para_iman()):     # si ella ya está cerca, no espera al bote
				_t_salto = -1.0
				_t = 0.0
			return
		if jugador == null or not is_instance_valid(jugador) or jugador.muerto:
			position.y = _base_y + sin(_t * 3.0) * _amp_bote
			return
		if tipo != TIPO_ORO and cabe() <= 0.01:
			# §11.5 (22/11): con la barra llena ni se imanta ni se coge: se queda en el suelo (y caduca a su hora) para cuando haga falta.
			imantada = false
			_vel = 0.0
			position.y = _base_y + sin(_t * 3.0) * _amp_bote
			return
		var hacia: Vector3 = jugador.position + Vector3(0.0, 0.8, 0.0) - position
		var d: float = Vector2(hacia.x, hacia.z).length()
		var misma_altura: bool = absf(jugador.position.y - _base_y) < 1.4
		if Sensacion3D.ACTIVA and misma_altura and (imantada or d < jugador.radio_botin(RADIO_IMAN)):
			imantada = true
			_vel = minf(VEL_IMAN_MAX, _vel + ACEL_IMAN * delta)
			var paso: float = minf(_vel * delta, hacia.length())
			position += hacia.normalized() * paso
			if hacia.length() - paso <= RADIO_LLEGA:
				_coger()
			return
		position.y = _base_y + sin(_t * 3.0) * _amp_bote
		if d < jugador.radio_botin(RADIO_COGER) and misma_altura:
			_coger()

	func _cerca_para_iman() -> bool:
		if jugador == null or not is_instance_valid(jugador) or jugador.muerto:
			return false
		return Vector2(jugador.position.x - position.x, jugador.position.z - position.z).length() < jugador.radio_botin(RADIO_IMAN) and absf(jugador.position.y - _base_y) < 1.4

	## §11.5: cuánto de este recogible cabe ahora en su barra (la tinta o la vida que le falta a ella); el oro, todo.
	func cabe() -> float:
		if tipo == TIPO_TINTA:
			var t: Tinta = _tinta()
			return maxf(0.0, t.maxima - t.actual) if t != null else 0.0
		if tipo == TIPO_VIDA:
			return maxf(0.0, Estado.i().vida_max - jugador.vida) if jugador != null and is_instance_valid(jugador) else 0.0
		return INF

	func _tinta() -> Tinta:
		var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
		var t: Variant = lz.get("tinta") if lz != null else null
		return t as Tinta if t is Tinta else null

	func _coger() -> void:
		_vivo = false
		visible = true
		if tipo == TIPO_TINTA or tipo == TIPO_VIDA:
			# §11.5: entra lo que cabe; el número enseña ESO (antes «+12 vida» aunque curase 3), y lo que sobra se apunta como desperdiciado.
			var entra: float = minf(valor, cabe())
			if tipo == TIPO_TINTA:
				var t: Tinta = _tinta()
				if t != null:
					t.recuperar(entra)
				Combate3D.flotante(get_parent(), position + Vector3(0, 0.5, 0), "+%d tinta" % int(round(entra)), get_meta("color", Color(0.3, 0.55, 1.0)) as Color)     # 24/11: la gota ya no lleva malla propia
				# 22/12 (Pablo: «no hace falta en cada gota; un sonido de recoger muy sutil»): suena la primera de cada tanda y las que llegan seguidas callan.
				var ahora: int = Time.get_ticks_msec()
				if ahora - _ultima_tinta_ms > TANDA_TINTA_MS:
					Sfx.play(self, "recoger_tinta")
				_ultima_tinta_ms = ahora
			else:
				if jugador != null and is_instance_valid(jugador):
					jugador.curar(entra)
				Combate3D.flotante(get_parent(), position + Vector3(0, 0.5, 0), "+%d vida" % int(round(entra)), COLOR_VIDA.lerp(COLOR_VETA, 0.35).lightened(0.2))
				Sfx.play(self, "pocion_fin")
			Combate3D.contar(tipo, "recogido", valor)
			Combate3D.contar(tipo, "recuperado", entra)
			Combate3D.contar(tipo, "desperdiciado", valor - entra)
			PlayLog.event("coge_" + tipo, {"valor": snappedf(valor, 0.01), "recuperado": snappedf(entra, 0.01), "desperdiciado": snappedf(valor - entra, 0.01)})
			queue_free()
			return
		Estado.i().dar_oro(cantidad)
		Combate3D.flotante(get_parent(), position + Vector3(0, 0.5, 0), "+%d oro" % cantidad, Color(1, 0.9, 0.4))
		if Sensacion3D.ACTIVA:
			Sfx.play(self, "moneda")
		PlayLog.event("oro", {"cantidad": cantidad, "total": Estado.i().oro})
		queue_free()

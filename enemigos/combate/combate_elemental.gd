@abstract
# Combate3D, capa 5 de 9: elemental antiguo: preparacion, tirantes, raices, golpe elemental, conjurar enredaderas y su muerte.
extends "res://enemigos/combate/combate_movimiento.gd"

func _efecto_ataque(id: int, efecto: Callable) -> void:
	if id == _ataque_id:
		_golpe_pendiente = false
		if _vel_tras_golpe > 0.0 and _ataque > 0.0 and _ataque_vel > 0.0:
			# A3: lo que queda del clip, a la velocidad de después del golpe (el tiempo que falta se reparte en proporción).
			var k: float = _ataque_vel / _vel_tras_golpe
			_ataque *= k
			_t_anim *= k
			_ataque_vel = _vel_tras_golpe
			if _hitstop <= 0.0 and congelado <= 0.0 and pj != null and is_instance_valid(pj):
				pj.set_velocidad_animacion(_ataque_vel)
		_vel_tras_golpe = 0.0
		efecto.call()
		_aviso = null                     # el aviso acaba solo en su instante (o lo fijó la flecha y vuela con ella): cancelar el ataque ya no lo toca

func _preparar_elemental() -> void:
	snd_alerta = ""
	snd_golpe = ""                 # EB03: crepita mientras arde; no suena a carne.
	snd_paso = "elemental_paso"
	zancada_sonido = 1.8
	var sonido: Node3D = preload("res://presentacion/sonido_elemental_3d.gd").new()
	sonido.name = "SonidoElemental"
	add_child(sonido)
	vida_max = ELEM_VIDA
	masa = 3.3
	defensa = Dano.DEF_ELEMENTAL
	health = ELEM_VIDA
	nombre = "Elemental del bosque"
	debil = "fuego"
	resiste = ""
	oro = ELEM_ORO
	tabla_botin = "elemental"
	_alto_base = altura
	for n in [_barra_fondo, _barra_perdida, _barra_vida, _marca_debil, _nombre_etiqueta]:
		if n != null:
			(n as Node3D).visible = false       # su barra es la grande de la pantalla
	_construir_barra_jefe()

## Escala de las medidas del elemental respecto a su altura de referencia (1,7 u).
## Incluye el crecimiento del agua, porque el puño y el alcance crecen con el cuerpo.
func _k_ref() -> float:
	return altura / ELEM_ALTO_REF

## 7/12 (Pablo, opción A de ESCALA_MAPAS_Y_ARENAS): escala del PUÑETAZO (alcance, ancho, aviso, fuego del suelo y distancia a la que empieza a pegar). Igual que `_k_ref()` en el elemental
## normal; en el jefe la fija ElementalJefe (`k_golpe`): más corta que su cuerpo y sin crecer con el agua. Cápsula, brotes y enredaderas siguen con `_k_ref()`.
func _k_puno() -> float:
	if _jefe_elem != null:
		return _jefe_elem.k_golpe()
	return _k_ref()

## --- AGUA: lo cura y lo agranda una sola vez ---
func _limite_cura_elemental() -> float:
	return _jefe_elem.limite_cura() if _jefe_elem != null else vida_max

func _agua_elemental() -> void:
	if ELEMENTAL_V2:
		_t_regado = ELEM_REGADO_VENTANA            # ELEMENTAL V2: queda regado: un golpe de hielo en los próximos s lo congela (decidir_golpe)
	var recuperada := minf(ELEM_CURA_AGUA, maxf(0.0, _limite_cura_elemental() - health))
	health += recuperada
	_barra_t = TIEMPO_BARRA
	if recuperada >= 1.0:
		texto("+%d" % int(recuperada), Color(0.5, 1.0, 0.6))
	PlayLog.event("elemental_agua", {"vida": snappedf(health, 0.1), "crece": not _ya_crecio})
	if _ya_crecio:
		return
	_ya_crecio = true
	_potenciado = true
	Sfx3D.play(self, "elemental_crecer")
	_cambiar_tamano(_alto_base * ELEM_ESCALA_AGUA)

## --- FUEGO sobre el potenciado: le quita el tamaño ---
func _encoger() -> void:
	_potenciado = false
	texto("¡Encoge!", COLORES["fuego"], 0.3)
	_cambiar_tamano(_alto_base)

func _cambiar_tamano(alto_final: float) -> void:
	var tw: Tween = create_tween()
	tw.tween_method(_poner_alto, altura, alto_final, 0.8)

func _poner_alto(a: float) -> void:
	if not is_instance_valid(pj):
		return
	pj.set_alto(a)
	altura = a
	if _col != null:
		_col.scale = Vector3.ONE * (a / _alto_base)

func _efectos_elemental(delta: float) -> void:
	_cd_conjuro = maxf(0.0, _cd_conjuro - delta)
	_t_conjuro = maxf(0.0, _t_conjuro - delta)
	var cura: float = 0.0
	if _t_conjuro > 0.0 and _jefe_elem == null:
		cura += ELEM_CURA_CONJURO
	var vivas: Array = []
	for v in _vides:
		if is_instance_valid(v):
			vivas.append(v)
			var e: Enredadera3D = v
			if e.fase == Enredadera3D.Fase.VIVA:
				if _jefe_elem == null or not _jefe_elem.enredadera_cortada(e):      # 1/12 (jefe): un muro de fuego entre los dos corta la cura
					cura += ELEM_CURA_ENREDADERA
				if (e.global_position - position).length() > ELEM_VINCULO:
					e.deshacer()                 # se ha alejado demasiado de quien la conjuró
	_vides = vivas
	if cura > 0.0 and health < _limite_cura_elemental():
		health = minf(_limite_cura_elemental(), health + cura * delta)
	if ELEMENTAL_V2:
		_t_regado = maxf(0.0, _t_regado - delta)
		_tirantes_elemental()
		_raices_elemental(delta)
		var furioso: bool = enfurecido()
		if furioso and not _furia_vista:
			Sfx3D.play(self, "elemental_furia")
			texto("¡Enfurece!", Color(1.0, 0.35, 0.15), 0.3)
		_furia_vista = furioso

## ELEMENTAL V2 · 2. ¿Está enfurecido? Mientras arde (y solo mientras): ×ELEM_FURIA_VEL de velocidad, ×ELEM_FURIA_DESCANSO de descanso entre puñetazos y su puñetazo prende la hierba.
func enfurecido() -> bool:
	return ELEMENTAL_V2 and elemental and (quemando > 0.0 or (_jefe_elem != null and _jefe_elem.fase == 3)) and not muerto

## ELEMENTAL V2 · 6. Su puñetazo lo ha parado la barrera de la jugadora: se queda aturdido ELEM_BARRERA_ATURDE s. Es el único aturdimiento que admite (`_ia` lo respeta con `_aturdido_v2`).
func _aturdir_barrera() -> void:
	_aturdido_v2 = true
	_aturdir(ELEM_BARRERA_ATURDE)
	texto_grande("¡Aturdido!", Color(0.9, 0.9, 1.0), 0.2)
	_cancelar_raices()
	PlayLog.event("elemental_aturdido_barrera", {"s": ELEM_BARRERA_ATURDE})

## ELEMENTAL V2 · 5. Un tirante verde por cada enredadera VIVA (la que lo cura): se crea cuando la enredadera termina de brotar y se quita cuando arde, se deshace o muere el elemental.
func _tirantes_elemental() -> void:
	var vivos: Dictionary = {}
	if not muerto:
		for v in _vides:
			if is_instance_valid(v) and (v.fase == Enredadera3D.Fase.VIVA or (_jefe_elem != null and v.fase == Enredadera3D.Fase.BROTANDO)) and (_jefe_elem == null or not _jefe_elem.enredadera_cortada(v)):       # 1/12 (jefe): sin tirante si un muro de fuego corta la cura
				vivos[(v as Node).get_instance_id()] = v
	for id in _tirantes.keys():
		if not vivos.has(id) or not is_instance_valid(_tirantes[id]):
			if is_instance_valid(_tirantes[id]):
				(_tirantes[id] as Node).queue_free()
			_tirantes.erase(id)
	for id in vivos.keys():
		if not _tirantes.has(id) and mundo != null and is_instance_valid(mundo):
			_tirantes[id] = TiranteEnredadera3D.crear(mundo, vivos[id] as Node3D, self)

## Cuántos tirantes hay ahora (las pruebas: uno por enredadera viva).
func n_tirantes() -> int:
	var n: int = 0
	for id in _tirantes:
		if is_instance_valid(_tirantes[id]) and not (_tirantes[id] as Node).is_queued_for_deletion():
			n += 1
	return n

## ELEMENTAL V2 · 1. RAÍCES BAJO LA JUGADORA. Cada fotograma: cuenta atrás de la recarga y del aviso; si toca y ella está lejos, las marca.
func _raices_elemental(delta: float) -> void:
	_cd_raices = maxf(0.0, _cd_raices - delta)
	if _t_raices > 0.0:
		if congelado > 0.0 or stun_timer > 0.0 or muerto:
			_cancelar_raices()                     # un conjuro a medias se corta si lo congelan o lo aturden
			return
		_t_raices -= delta
		if _t_raices <= 0.0:
			_t_raices = 0.0
			_brotar_raices()
		return
	if _cd_raices <= 0.0 and _quiere_raices():
		_lanzar_raices()

## ¿Marca raíces ahora? Ella a más de ELEM_RAICES_DIST_MIN y a la vista (RADIO_SOLTAR, con línea libre), él con ella de objetivo y libre para actuar.
func _quiere_raices() -> bool:
	if muerto or jugador == null or not is_instance_valid(jugador) or jugador.muerto or quieto:
		return false
	if objetivo == null or estado != "persigue" or congelado > 0.0 or stun_timer > 0.0 or _fase_empuje != FASE_NINGUNA or _hitstop > 0.0:
		return false
	var dist: float = _dist(jugador.position)
	var minimo := ELEM_RAICES_DIST_MIN
	if _jefe_elem != null and (_jefe_elem.fase >= 2 or _jefe_elem.anclado()):
		minimo = 4.5
	return dist > minimo and dist <= RADIO_SOLTAR and _ve(RADIO_SOLTAR)

## Marca el círculo bajo los pies de la jugadora AHORA (donde está, no donde irá: hay que moverse). No para al elemental: sigue andando.
func _lanzar_raices(repite: bool = false) -> void:
	_segundo_agarre = not repite and _jefe_elem != null and _jefe_elem.fase == 2
	if not repite:
		_cd_raices = ELEM_RAICES_CD * (_jefe_elem.k_raices_cd() if _jefe_elem != null else 1.0)       # 1/12 (jefe): en F3 la mitad
	_t_raices = ELEM_RAICES_AVISO
	_centro_raices = Vector3(jugador.position.x, Terreno3D.y_pies(Terreno3D.celda_de(jugador.position)), jugador.position.z)
	raices_lanzadas += 1
	_quitar_raices_vis()
	_aviso_raices = AvisoAtaque3D.circulo(mundo, _centro_raices, ELEM_RAICES_RADIO, ELEM_RAICES_AVISO, self)
	_aviso_raices.marcar_imparable()                       # 5/12: las raíces brotan del suelo: atraviesan la guardia (morado)
	_raices_vis = RaicesElemental3D.avisar(mundo, _centro_raices, ELEM_RAICES_RADIO, ELEM_RAICES_AVISO, _jefe_elem != null)
	if not repite:
		texto("¡Agarre!" if _jefe_elem != null else "¡Raíces!", Color(0.85, 0.55, 0.3), 0.3)
	PlayLog.event("elemental_raices", {"distancia": snappedf(_dist(jugador.position), 0.1)})

## Se acaba el aviso: las raíces brotan. Si ella sigue dentro del círculo (y a su altura) y el golpe le entra (no lo para una voltereta ni la barrera), la sujeta y le hace daño.
func _brotar_raices() -> void:
	Sfx.play_en(self, "elemental_raices", _centro_raices)     # EB06: se oye donde brotan.
	_aviso_raices = null                           # el aviso acaba solo en su instante
	var atrapada: bool = false
	if jugador != null and is_instance_valid(jugador) and not jugador.muerto:
		var d: float = Vector2(jugador.position.x - _centro_raices.x, jugador.position.z - _centro_raices.z).length()
		if d <= ELEM_RAICES_RADIO and absf(jugador.position.y - _centro_raices.y) < Terreno3D.ALTO_NIVEL:
			var vida_antes: float = jugador.vida
			jugador.recibir_dano(ELEM_RAICES_DANO, _centro_raices, true)      # 5/12: atraviesa la guardia
			if jugador.vida < vida_antes:           # el golpe entró: si lo paró la barrera, el bálsamo o la invulnerabilidad de una voltereta, se libra
				atrapada = true
				jugador.enraizar(ELEM_RAICES_ENRAIZA)
	if atrapada:
		raices_acertadas += 1
	if _raices_vis != null and is_instance_valid(_raices_vis):
		_raices_vis.brotar(ELEM_RAICES_ENRAIZA if atrapada else 0.6)
		if atrapada:
			_raices_vis.cerrar_sobre(jugador.position)
	_raices_vis = null
	PlayLog.event("elemental_raices_brotan", {"atrapada": atrapada})
	if _segundo_agarre and not atrapada and _jefe_elem.fase == 2 and is_instance_valid(jugador) and not jugador.muerto and _dist(jugador.position) <= RADIO_SOLTAR:
		_lanzar_raices(true)
	else:
		_segundo_agarre = false

func _cancelar_raices() -> void:
	_segundo_agarre = false
	_t_raices = 0.0
	if _aviso_raices != null and is_instance_valid(_aviso_raices):
		_aviso_raices.cancelar()
	_aviso_raices = null
	_quitar_raices_vis()

func _quitar_raices_vis() -> void:
	if _raices_vis != null and is_instance_valid(_raices_vis):
		_raices_vis.cancelar()
	_raices_vis = null

## --- GOLPE: puñetazo al suelo con un ÁREA delante de él (no un punto) ---
func _golpe_elemental() -> void:
	if muerto or jugador == null or not is_instance_valid(jugador):
		return
	Sfx3D.play(self, "elemental_golpe_suelo")     # EB04: variante 1 aprobada.
	if _jefe_elem != null:
		_jefe_elem.sacudir(0.14)
	else:
		Sensacion3D.temblor_cuerpo_grande(self)     # 22/11 (C17, Mystralia O9): el cuerpo grande golpea el suelo
	_descanso = maxf(_descanso, _ataque + 0.65)
	var f: Vector3 = Vector3(mirada.x, 0.0, mirada.z)
	f = f.normalized() if f.length() > 0.01 else Vector3(0, 0, 1)
	var k: float = _k_puno()
	var centro: Vector3 = position + f * (ELEM_ALCANCE_GOLPE * 0.5 * k)
	var fx: Node = mundo.get("_fx")
	if fx != null and Vfx3D.ELEMENTOS.has("tierra"):
		fx.call("lanzar_forma", "onda", "tierra", centro, centro, {"radio": ELEM_ANCHO_GOLPE * k, "dura": 0.6})
	if _jefe_elem != null and _jefe_elem.columna_golpeada(f, k):
		return                                          # 2/12 (Pablo, MS-206): el puño da en una columna del puzle (la tumba hacia él) y no llega a la jugadora (ElementalJefe)
	if jugador.muerto:
		return
	var rel: Vector3 = jugador.position - position
	rel.y = 0.0
	var delante: float = rel.dot(f)
	var lado: float = absf(rel.dot(Vector3(-f.z, 0.0, f.x)))
	var dentro: bool = delante >= -0.3 and delante <= ELEM_ALCANCE_GOLPE * k and lado <= ELEM_ANCHO_GOLPE * k
	var barrera: bool = false
	if dentro and absf(jugador.position.y - position.y) < Terreno3D.ALTO_NIVEL * 0.9:
		jugador.recibir_dano(ELEM_DANO_GOLPE, position, true)      # 5/12: el puñetazo al suelo atraviesa la guardia
		barrera = ELEMENTAL_V2 and jugador.golpe_absorbido_por_barrera
	if enfurecido():
		_prender_hierba_golpe(f, k)
	if barrera:
		_aturdir_barrera()                              # ELEMENTAL V2: el puñetazo se estrella contra la barrera y lo deja aturdido
	PlayLog.event("elemental_golpe", {"acierta": dentro, "barrera": barrera, "enfurecido": enfurecido()})

## ELEMENTAL V2 · 2. Enfurecido, el puñetazo prende el suelo de su área (la misma que avisa y daña: `delante` de −0,3 a ELEM_ALCANCE_GOLPE·k, `lado` hasta ELEM_ANCHO_GOLPE·k). Reutiliza el impacto
## de fuego de siempre: `Lanzador3D.impacto_filtrado("fuego", punto)` (el de las llamas de una enredadera: la maqueta prende la hierba, `al_impactar` hace el resto); sin lanzador
## (pruebas, escenas sueltas) pasa la acción directa a `Mundo3D.aplicar_accion`. Deja en `hierba_prendida` las casillas a las que se lo ha pedido.
func _prender_hierba_golpe(f: Vector3, k: float) -> void:
	hierba_prendida.clear()
	var lat := Vector3(-f.z, 0.0, f.x)
	var ext: float = ELEM_ALCANCE_GOLPE * k + ELEM_ANCHO_GOLPE * k
	var c0: Vector2i = Terreno3D.celda_de(position)
	var n: int = int(ceil(ext / Terreno3D.casilla)) + 1
	for cy in range(c0.y - n, c0.y + n + 1):
		for cx in range(c0.x - n, c0.x + n + 1):
			var c := Vector2i(cx, cy)
			if not Terreno3D.en_mapa(c) or Terreno3D.es_agua(c):
				continue
			var rel: Vector3 = Terreno3D.centro_de(c) - position
			rel.y = 0.0
			var delante: float = rel.dot(f)
			if delante < -0.3 or delante > ELEM_ALCANCE_GOLPE * k or absf(rel.dot(lat)) > ELEM_ANCHO_GOLPE * k:
				continue
			var punto := Vector3(position.x + rel.x, Terreno3D.y_pies(c), position.z + rel.z)
			if lanz != null and is_instance_valid(lanz):
				lanz.impacto_filtrado("fuego", punto)
			else:
				Mundo3D.aplicar_accion(AccionElemental.nueva("fuego", punto))
			hierba_prendida.append(c)

## --- CONJURO: enredaderas delante, vinculadas a él ---
func _quiere_conjurar(dist: float) -> bool:
	if _jefe_elem != null and _jefe_elem.hay_siembra():
		return false
	if _cd_conjuro > 0.0 or _ataque > 0.0 or _descanso > 0.0:
		return false
	if dist < ELEM_CONJURO_MIN or dist > ELEM_CONJURO_MAX:
		return false
	for v in _vides:
		if is_instance_valid(v) and (v as Enredadera3D).fase != Enredadera3D.Fase.QUEMADA \
				and (v as Enredadera3D).fase != Enredadera3D.Fase.DESHACIENDO:
			return false                        # ya tiene sus enredaderas
	return true

func _conjurar() -> void:
	Sfx3D.play(self, "elemental_conjuro")
	var dur: float = pj.duracion("cast")
	if dur <= 0.0:
		dur = 2.7
	_cd_conjuro = ELEM_CD_CONJURO
	_ataque = dur
	_t_anim = dur
	_t_conjuro = dur
	anim_orden = "cast"
	_ataque_id += 1
	if _jefe_elem != null:
		_jefe_elem.animar_siembra(dur)
		_brotar_enredaderas(dur * ELEM_MOMENTO_CONJURO)
	else:
		get_tree().create_timer(dur * ELEM_MOMENTO_CONJURO, false).timeout.connect(_efecto_ataque.bind(_ataque_id, _brotar_enredaderas))
	PlayLog.event("elemental_conjura", {"duracion": snappedf(dur, 0.01)})

func _brotar_enredaderas(aviso: float = 0.0) -> void:
	if muerto:
		return
	var f: Vector3 = Vector3(mirada.x, 0.0, mirada.z)
	f = f.normalized() if f.length() > 0.01 else Vector3(0, 0, 1)
	var der: Vector3 = Vector3(-f.z, 0.0, f.x)
	var n: int = clampi(_jefe_elem.n_enredaderas(ELEM_NUM_ENREDADERAS) if _jefe_elem != null else ELEM_NUM_ENREDADERAS, 1, 3)       # 1/12 (jefe): F3 saca tres
	var ocupadas: Dictionary = {}
	for i in range(n):
		var lateral: float = (float(i) - float(n - 1) * 0.5) * (Terreno3D.casilla if _jefe_elem != null else 1.6)
		var p: Vector3 = position + f * (ELEM_ALTO_REF + 0.35 * float(i % 2)) * _k_ref() + der * lateral
		if _jefe_elem != null:
			p = _jefe_elem.punto_enredadera(i, n, p)         # 1/12 (jefe): en F3, en fila a lo largo de la recta él-jugadora (INF = no cabe)
			if p != Vector3.INF:
				p = _jefe_elem.sitio_raiz(p, ocupadas)
			if p == Vector3.INF:
				continue
		var c: Vector2i = Terreno3D.celda_de(p)
		if not Terreno3D.en_mapa(c) or Terreno3D.es_agua(c) or Terreno3D.bloqueada(c) or Terreno3D.altura_en(c) > 0:
			continue
		p.y = Terreno3D.y_pies(c)
		if _jefe_elem != null and aviso > 0.0:
			_jefe_elem.anticipar_brote(p, f, n, aviso)
		else:
			_crear_enredadera(p, f, n)
	if aviso <= 0.0:
		PlayLog.event("elemental_enredaderas", {"n": _vides.size()})

func _crear_enredadera(p: Vector3, f: Vector3, n: int) -> void:
	var fx: Variant = mundo.get("_fx")
	var c := Terreno3D.celda_de(p)
	var e := Enredadera3D.new()
	e.sfx_elemental = true
	e.sfx_elemental_db = -linear_to_db(float(n))     # Una tanda de tres no triplica la amplitud.
	mundo.add_child(e)
	e.position = Vector3(p.x, Terreno3D.y_pies(c), p.z)
	e.rotation.y = atan2(-f.x, -f.z)         # su largo (eje X local) queda de lado, cortando el paso
	e.preparar(fx as Vfx3D, 1.6)
	var enlace := EnlaceEnredadera.new()
	enlace.vid = e
	enlace.dueno = self
	enlace.celda = c
	e.add_child(enlace)
	e.brotada.connect(enlace.al_brotar)
	e.ardiendo.connect(_enredadera_arde.bind(e), CONNECT_ONE_SHOT)
	if _jefe_elem != null:
		e.ardiendo.connect(enlace.liberar)
	e.foco.connect(_foco_enredadera.bind(e))
	e.quemada.connect(enlace.liberar)
	e.deshecha.connect(enlace.liberar)
	e.brotar()
	_vides.append(e)

## Quemar su enredadera le duele a él (D3).
func _enredadera_arde(vid: Enredadera3D) -> void:
	if muerto:
		return
	if _jefe_elem != null:
		_jefe_elem.al_arder_enredadera(vid)
		return                                          # 1/12 (jefe): la enredadera es su defensa, no su punto débil: quemarla no le quita vida
	texto("¡Su enredadera arde!", COLORES["fuego"], 0.3)
	receive_damage(ELEM_DANO_ENREDADERA_ARDE)

## Cada llama nueva de una enredadera ardiendo prende lo que haya a ~1 u: suelo y objetos (como un impacto de fuego), otras
## enredaderas y el jugador si está encima.
func _foco_enredadera(punto: Vector3, origen: Enredadera3D) -> void:
	if lanz != null:
		lanz.impacto_filtrado("fuego", punto)
	for v in _vides:
		if is_instance_valid(v) and v != origen and (v as Enredadera3D).global_position.distance_to(punto) <= ELEM_RADIO_FOCO + 0.9:
			(v as Enredadera3D).quemar()
	if jugador != null and is_instance_valid(jugador) and not jugador.muerto:
		var d: float = Vector2(jugador.position.x - punto.x, jugador.position.z - punto.z).length()
		if d <= ELEM_RADIO_FOCO and absf(jugador.position.y - punto.y) < Terreno3D.ALTO_NIVEL:
			jugador.recibir_dano(ELEM_DANO_FOCO, punto, true)      # 5/12: llama del suelo: atraviesa la guardia

## Quita lo que tiene conjurado en el mundo: raíces en aviso, tirantes y enredaderas (que bloquean su casilla). Al morir y, desde el 22/12/2026, también al retirarlo
## (`Combate3D.retirar`): si no, tras morir ella las enredaderas del intento anterior se quedaban en la arena sin dueño.
func _soltar_conjuros() -> void:
	_cancelar_raices()
	for id in _tirantes.keys():
		if is_instance_valid(_tirantes[id]):
			(_tirantes[id] as Node).queue_free()
	_tirantes.clear()
	for v in _vides:
		if is_instance_valid(v):
			(v as Enredadera3D).deshacer()
	_vides.clear()

func _morir_elemental() -> void:
	Sfx3D.play(self, "elemental_muere")
	_soltar_conjuros()
	if _jefe_elem != null:
		_jefe_elem.al_morir()                           # 1/12 (jefe): apaga la barra de PresentacionJefe
	if _jefe_capa != null:
		_jefe_capa.visible = false

## Zona de golpe de una enredadera: recibe el fuego (on_spell_hit) y bloquea su casilla mientras vive.
class EnlaceEnredadera extends Area3D:
	var vid: Enredadera3D = null
	var dueno: Combate3D = null
	var celda: Vector2i = Vector2i(-1, -1)
	var _bloqueando: bool = false

	func _ready() -> void:
		collision_layer = Lanzador3D.CAPA_REACTIVO
		collision_mask = 0
		monitoring = false
		monitorable = true
		var cs := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(vid.ancho if vid != null else 1.6, 1.0, 0.7)
		cs.shape = caja
		cs.position = Vector3(0, 0.5, 0)
		add_child(cs)

	func nivel_altura() -> int:
		return 1

	## Solo el calor la toca (13/11, tarea 11: por propiedades, `Materia.via`; el magma no cuenta, como antes); lo demás (flechas de otro elemento...) pasa de largo.
	func spell_reacts(rune: RuneData, _dir: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
		return Materia.via(Materia.de(hechizo if hechizo != null else rune)) == "fuego"

	func on_spell_hit(rune: RuneData, _dir: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if dueno != null and dueno._jefe_elem != null:
			dueno._jefe_elem.al_golpe_enredadera(vid, hechizo)      # 1/12 (jefe): la flecha se para aquí y se lee («¡Enredadera!»); la línea pasa de largo
		if vid != null and is_instance_valid(vid) and spell_reacts(rune, _dir, hechizo):
			vid.quemar()

	## Al terminar de brotar bloquea su casilla (si estaba libre y no es la del jugador).
	func al_brotar() -> void:
		if Terreno3D.bloqueada(celda):
			return
		var j: Variant = dueno.jugador if dueno != null else null
		if j != null and is_instance_valid(j) and Terreno3D.celda_de((j as Node3D).position) == celda:
			return
		Terreno3D.bloquear_celda(celda)
		_bloqueando = true

	func liberar() -> void:
		if _bloqueando:
			Terreno3D.liberar_celda(celda)
			_bloqueando = false
		monitorable = false
		collision_layer = 0

	func _exit_tree() -> void:
		if _bloqueando:
			Terreno3D.liberar_celda(celda)
			_bloqueando = false

## --- Barra de vida grande, arriba en el centro de la pantalla ---
func _construir_barra_jefe() -> void:
	_jefe_capa = CanvasLayer.new()
	_jefe_capa.layer = 20
	_jefe_capa.visible = false
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.75)
	fondo.anchor_left = 0.5
	fondo.anchor_right = 0.5
	fondo.offset_left = -300.0
	fondo.offset_right = 300.0
	fondo.offset_top = 22.0
	fondo.offset_bottom = 46.0
	_jefe_capa.add_child(fondo)
	_jefe_perdida = ColorRect.new()
	_jefe_perdida.color = Color(1, 1, 1, 0.55)
	_jefe_perdida.position = Vector2(3, 3)
	_jefe_perdida.size = Vector2(594, 18)
	fondo.add_child(_jefe_perdida)
	_jefe_relleno = ColorRect.new()
	_jefe_relleno.color = Color(0.35, 0.8, 0.3)
	_jefe_relleno.position = Vector2(3, 3)
	_jefe_relleno.size = Vector2(594, 18)
	fondo.add_child(_jefe_relleno)
	var rotulo := Label.new()
	rotulo.text = nombre
	rotulo.anchor_left = 0.5
	rotulo.anchor_right = 0.5
	rotulo.offset_left = -300.0
	rotulo.offset_right = 300.0
	rotulo.offset_top = 2.0
	rotulo.offset_bottom = 22.0
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_jefe_capa.add_child(rotulo)
	add_child(_jefe_capa)

extends "res://herramientas/escenario_base.gd"
## 1/12 (Pablo, presentación de jefe «inspirada en Zelda»): ESCENARIO de la SECUENCIA del elemental jefe (enemigos/secuencia_jefe.gd + ElementalJefe.seq_*) sobre la escena real
## PruebaPtJefeElemental (pieza `elemental_jefe ... secuencia=si cierra=11,5+12,5+11,16+12,16`).
## NECESITA VENTANA 16:9 (la cámara y el encuadre se miden en pantalla; sin ventana sale cuadrada):
##   godot --path . --resolution 1280x720 --script res://herramientas/prueba_secuencia_jefe_elemental.gd
## Comprueba: 1) antes del disparo (hundido, quieto, sin barra, control libre, montículo, bocas abiertas); 2) tras el disparo (control bloqueado, las DOS bocas cerradas de verdad, no arden);
## 3) el jefe sube y el montículo se va; 4) primer plano (zoom cerrado) y rótulo UNA vez; 5) apertura (control libre, barra, no quieto, cámara con los dos, primera acción = raíces);
## 6) muerte: se abren las dos bocas; 7) con la flag puesta, versión corta (sin rótulo, ≤ 1 s sin control); 8) `aparicion=muerte`: el clip `death` al revés.

const ESCENA: String = "res://escenas/PruebaPtJefeElemental.tscn"
const BOCAS: Array = [Vector2i(11, 5), Vector2i(12, 5), Vector2i(11, 16), Vector2i(12, 16)]

var _jefe: Combate3D = null
var _seq: SecuenciaJefe = null


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await _montar("suelo")
	if _seq == null:
		return
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	var base: float = float(maqueta.get("_tam_camara"))
	var pj: Pj3D = _jefe.pj
	# --- 1 · antes del disparo ---
	_ok("1 la pieza activa la secuencia y espera", _seq.fase == SecuenciaJefe.Fase.ESPERA and not _seq.corta, str(_seq.fase))
	_ok("1 el jefe está bajo el suelo (oculto y hundido) y quieto", not pj.visible and _jefe.respingo.y < -_jefe.altura and _jefe.quieto, "visible %s, y %.2f" % [pj.visible, _jefe.respingo.y])
	_ok("1 hay un montículo en su casilla", _jefe._jefe_elem._monticulo != null and is_instance_valid(_jefe._jefe_elem._monticulo))
	_ok("1 su barra está oculta y no sale rótulo", not _jefe._jefe_elem.presentacion.barra_visible and _jefe._jefe_elem.titulos_mostrados == 0)
	_ok("1 la cámara no lo encuadra todavía", (maqueta.get("_camara_tambien") as Array).is_empty() and not bool(maqueta.call("camara_guion_activa")))
	var libres: bool = true
	for c in BOCAS:
		libres = libres and not Terreno3D.bloqueada(c)
	_ok("1 las bocas están abiertas", libres)
	_ok("1 el jefe no es golpeable mientras duerme", not _jefe.monitorable)
	(jugador as Jugador3D).vida = 1.0e9
	colocar_jugador(Vector2i(11, 18))
	await avanzar_s(0.5)
	var llego: bool = await mover_hacia(Vector2i(11, 15), 8.0, 0.6)
	_ok("1 entra por el sur con control normal (anda con el teclado) y no salta la secuencia", llego and not (jugador as Jugador3D).bloqueado and _seq.fase == SecuenciaJefe.Fase.ESPERA,
		"celda %s, fase %s" % [str(celda_jugador()), str(_seq.fase)])
	# --- 2 · disparo ---
	colocar_jugador(Vector2i(11, 14))
	var t_disparo: float = reloj.t
	await avanzar(3)
	_ok("2 al llegar a la fila 14 salta el cierre", _seq.fase == SecuenciaJefe.Fase.CIERRE, str(_seq.fase))
	_ok("2 el control está bloqueado", (jugador as Jugador3D).bloqueado)
	var bloqueadas: int = 0
	for c in BOCAS:
		if Terreno3D.bloqueada(c):
			bloqueadas += 1
	_ok("2 las DOS bocas (norte y sur) quedan bloqueadas de verdad", bloqueadas == 4 and _seq.vides.size() == 4, "%d bloqueadas, %d enredaderas" % [bloqueadas, _seq.vides.size()])
	var pasa: bool = true
	for c in [Vector2i(11, 5), Vector2i(12, 5)]:
		pasa = pasa and Terreno3D.bloqueada(c)
	await avanzar_s(1.3)
	# La cámara guionizada enseña la boca principal (la norte: la más lejana a la jugadora) mientras se cierra; la verja de raíces ya ha reventado.
	var rect_c: Rect2 = cam.get_viewport().get_visible_rect()
	var pb: Vector3 = _seq.boca_principal
	var norte_en_pantalla: bool = rect_c.grow(-4.0).has_point(cam.unproject_position(pb)) and rect_c.has_point(cam.unproject_position(Terreno3D.centro_de(Vector2i(11, 5), 0.0))) \
		and rect_c.has_point(cam.unproject_position(Terreno3D.centro_de(Vector2i(12, 5), 0.0)))
	_ok("2 la cámara va a la boca NORTE y la enseña en pantalla durante el cierre", _seq.fase == SecuenciaJefe.Fase.CIERRE and norte_en_pantalla and pb.z < Terreno3D.centro_de(Vector2i(11, 9), 0.0).z,
		"boca %s, zoom %.1f, fase %s" % [str(pb), cam.size, str(_seq.fase)])
	var raices_vivas: int = 0
	for r in _seq.raices_verja:
		if is_instance_valid(r):
			raices_vivas += 1
	_ok("2 la verja: revientan raíces en las dos bocas (6 por boca)", raices_vivas == 12, "%d" % raices_vivas)
	var col_extra: int = 0
	for r in _seq.raices_verja:
		col_extra += (r as Node).find_children("*", "CollisionObject3D", true, false).size()
	_ok("2 las raíces de la verja son solo malla (sin colisión ni daño)", col_extra == 0)
	var extra_bloq: int = 0
	for cc in _seq.celdas_bloqueadas:
		extra_bloq += 0 if BOCAS.has(cc) else 1
	_ok("2 solo se bloquean las casillas de `cierra` (ninguna de más)", extra_bloq == 0 and _seq.celdas_bloqueadas.size() == 4, "%d casillas" % _seq.celdas_bloqueadas.size())
	var madura: int = 0
	for e in _seq.vides:
		madura += 1 if (e as Enredadera3D).fase in [Enredadera3D.Fase.BROTANDO, Enredadera3D.Fase.VIVA] else 0
	_ok("2 el matorral de bloqueo remata la verja", madura == 4, "%d de 4" % madura)
	# no arden con fuego: explícito e impacto de fuego real sobre sus casillas
	var arden: int = 0
	for e in _seq.vides:
		(e as Enredadera3D).quemar()
		lanzador.impacto_filtrado("fuego", (e as Node3D).global_position)
	await avanzar_s(0.2)
	for e in _seq.vides:
		if (e as Enredadera3D).fase in [Enredadera3D.Fase.ARDIENDO, Enredadera3D.Fase.QUEMADA, Enredadera3D.Fase.DESHACIENDO]:
			arden += 1
	_ok("2 las enredaderas de cierre no arden con fuego mientras vive el jefe", arden == 0 and _seq.vides.size() == 4, "%d ardiendo" % arden)
	# --- 3-5 · aparición, primer plano, rótulo, apertura (se vigila cada fotograma) ---
	var vio_aparicion: bool = false
	var vio_zoom: float = 1.0e9
	var rotulo_visto: bool = false
	var barra_antes: bool = false
	var control_en_presentacion: bool = true
	var guion_visto: bool = false
	var celda_pie: Vector2i = Vector2i(-1, -1)
	var y_pie: float = -9.0
	var monticulo_fin: Node3D = pj
	var max_t: float = reloj.t + 14.0
	while _seq.fase != SecuenciaJefe.Fase.LISTA and reloj.t < max_t:
		await process_frame
		if _seq.fase == SecuenciaJefe.Fase.APARICION and pj.visible:
			vio_aparicion = true
		if _seq.fase == SecuenciaJefe.Fase.PRIMER_PLANO and celda_pie == Vector2i(-1, -1):
			celda_pie = Terreno3D.celda_de(_jefe.position)          # al empezar el primer plano ya ha subido (después, en la apertura, echa a andar)
			y_pie = _jefe.respingo.y
			monticulo_fin = _jefe._jefe_elem._monticulo
		if _seq.fase in [SecuenciaJefe.Fase.PRIMER_PLANO, SecuenciaJefe.Fase.ROTULO, SecuenciaJefe.Fase.APARICION, SecuenciaJefe.Fase.CIERRE]:
			control_en_presentacion = control_en_presentacion and (jugador as Jugador3D).bloqueado
			barra_antes = barra_antes or _jefe._jefe_elem.presentacion.barra_visible
		if _seq.fase == SecuenciaJefe.Fase.ROTULO:
			rotulo_visto = rotulo_visto or _jefe._jefe_elem.presentacion.titulo_visible
			vio_zoom = minf(vio_zoom, cam.size)
			guion_visto = guion_visto or bool(maqueta.call("camara_guion_activa"))
	var t_total: float = reloj.t - t_disparo
	_ok("3 el jefe se hace visible y sube durante la aparición", vio_aparicion)
	_ok("3 acaba la aparición de pie en su casilla (11,9) y sin montículo", celda_pie == Vector2i(11, 9) and absf(y_pie) < 0.01 and pj.visible and monticulo_fin == null,
		"celda %s, y %.3f" % [str(celda_pie), y_pie])
	_ok("4 primer plano: la cámara guionizada cierra el zoom (%.1f de %.1f)" % [vio_zoom, base], guion_visto and vio_zoom < base * 0.7, "zoom mínimo %.2f" % vio_zoom)
	_ok("4 el rótulo sale una sola vez", rotulo_visto and _jefe._jefe_elem.titulos_mostrados == 1, "veces %d" % _jefe._jefe_elem.titulos_mostrados)
	_ok("4 sin control y sin barra durante la presentación", control_en_presentacion and not barra_antes)
	_ok("4 la flag «presentación vista» queda puesta", Flags.i().tiene(_seq.clave_flag), _seq.clave_flag)
	_ok("5 duración total del control quitado ≈ 7,2 s (6,8-7,8)", t_total > 6.8 and t_total < 7.8, "%.2f s" % t_total)
	_ok("5 al final: control libre, barra visible y jefe no quieto", not (jugador as Jugador3D).bloqueado and _jefe._jefe_elem.presentacion.barra_visible and not _jefe.quieto)
	await avanzar_s(2.0)
	_ok("5 apertura a distancia: brotan las tres raíces antes del agarre", _jefe._vides.size() == 3 and _jefe._t_raices <= 0.0, "raíces %d" % _jefe._vides.size())
	_ok("5 la cámara vuelve a encuadrar a los dos", (maqueta.get("_camara_tambien") as Array).has(pj) and not bool(maqueta.call("camara_guion_activa")))
	var rect: Rect2 = cam.get_viewport().get_visible_rect()
	var fuera: int = 0
	for p in [jugador.position, jugador.position + Vector3(0.0, 1.5, 0.0), pj.global_position, pj.global_position + Vector3(0.0, pj.alto_modelo() * pj.scale.y, 0.0)]:
		if not rect.has_point(cam.unproject_position(p)):
			fuera += 1
	_ok("5 jugadora y jefe (pies y cabeza) en pantalla tras abrir", fuera == 0 and cam.size > base * 0.9, "fuera %d, zoom %.1f (base %.1f)" % [fuera, cam.size, base])
	_ok("5 las bocas siguen cerradas y las enredaderas vivas en combate", _seq.cierre_activo and Terreno3D.bloqueada(BOCAS[0]) and Terreno3D.bloqueada(BOCAS[3]))
	for e in _seq.vides:
		(e as Enredadera3D).quemar()
	await avanzar_s(0.3)
	var ardio: bool = false
	for e in _seq.vides:
		ardio = ardio or (e as Enredadera3D).fase == Enredadera3D.Fase.ARDIENDO
	_ok("5 en combate tampoco arden", not ardio)
	# --- 6 · muerte ---
	var vides_antes: Array = _seq.vides.duplicate()
	_jefe.receive_damage(1.0e9)
	await avanzar_s(0.5)
	_ok("6 muere el jefe", _jefe.muerto)
	var cerradas: int = 0
	for c in BOCAS:
		if Terreno3D.bloqueada(c):
			cerradas += 1
	_ok("6 al morir se abren las dos bocas", cerradas == 0 and not _seq.cierre_activo, "%d siguen bloqueadas" % cerradas)
	var deshechas: int = 0
	for e in vides_antes:
		if not is_instance_valid(e) or (e as Enredadera3D).fase in [Enredadera3D.Fase.DESHACIENDO, Enredadera3D.Fase.DESHECHA]:
			deshechas += 1
	_ok("6 las enredaderas se deshacen solas", deshechas == vides_antes.size(), "%d de %d" % [deshechas, vides_antes.size()])
	_ok("6 el control sigue libre", not (jugador as Jugador3D).bloqueado)
	await avanzar_s(maxf(SecuenciaJefe.VERJA_HUNDE, Enredadera3D.DURA_DESHACER) + 0.5)
	var raices_quedan: int = 0
	for r in _seq.raices_verja:
		if is_instance_valid(r):
			raices_quedan += 1
	_ok("6 las raíces de la verja se hunden y se borran", raices_quedan == 0, "%d quedan" % raices_quedan)
	# --- 7 · versión corta (la flag sigue puesta) ---
	await _desmontar()
	await _montar("suelo")
	_ok("7 con la flag puesta, la secuencia es la corta y el jefe ya está de pie", _seq.corta and _jefe.pj.visible and absf(_jefe.respingo.y) < 0.01 and _jefe.quieto and _jefe._jefe_elem._monticulo == null)
	(jugador as Jugador3D).vida = 1.0e9
	colocar_jugador(Vector2i(11, 14))
	var t0: float = reloj.t
	await avanzar(3)
	_ok("7 salta el cierre rápido y se bloquea el control", _seq.fase == SecuenciaJefe.Fase.CIERRE_CORTO and (jugador as Jugador3D).bloqueado)
	var tapadas: int = 0
	for c in BOCAS:
		if Terreno3D.bloqueada(c):
			tapadas += 1
	_ok("7 las dos bocas se cierran también", tapadas == 4, "%d" % tapadas)
	_ok("7 la versión corta NO mueve la cámara a la boca", not bool(maqueta.call("camara_guion_activa")))
	await avanzar_s(0.3)
	var r7: int = 0
	for r in _seq.raices_verja:
		r7 += 1 if is_instance_valid(r) else 0
	_ok("7 también revienta la verja de raíces (más rápida)", r7 == 12, "%d" % r7)
	var t_sin: float = 0.0
	while (jugador as Jugador3D).bloqueado and reloj.t - t0 < 4.0:
		await process_frame
	t_sin = reloj.t - t0
	_ok("7 el control vuelve en ≤ 1 s", t_sin <= 1.0, "%.2f s" % t_sin)
	await avanzar_s(0.3)
	_ok("7 sin rótulo y sin primer plano; barra y combate", _jefe._jefe_elem.titulos_mostrados == 0 and not bool(maqueta.call("camara_guion_activa")) and _jefe._jefe_elem.presentacion.barra_visible and not _jefe.quieto)
	# --- 8 · aparición «muerte»: el clip death al revés ---
	await _desmontar()
	Flags.nuevo()
	await _montar("muerte")
	_jefe._jefe_elem.modo_aparicion = "muerte"
	(jugador as Jugador3D).vida = 1.0e9
	colocar_jugador(Vector2i(11, 14))
	var al_reves: bool = false
	var clip_inv: String = ""
	var max8: float = reloj.t + 6.0
	while _seq.fase != SecuenciaJefe.Fase.PRIMER_PLANO and reloj.t < max8:
		await process_frame
		if _seq.fase == SecuenciaJefe.Fase.APARICION and _jefe.pj.arbol() != null and _jefe.pj.arbol().estado.ends_with("_inverso"):
			al_reves = true
			clip_inv = _jefe.pj.arbol().clip_actual()
	_ok("8 aparicion=muerte: reproduce el clip death al revés", al_reves and clip_inv.ends_with("__inverso"), clip_inv)
	_ok("8 y acaba de pie en su casilla", Terreno3D.celda_de(_jefe.position) == Vector2i(11, 9) and _jefe.pj.visible)
	# La animación invertida es la original con el tiempo al revés: misma longitud y claves en orden contrario.
	var ap: AnimationPlayer = _jefe.pj.get("_ap") as AnimationPlayer
	var orig: String = _jefe.pj._buscar_clip("death")
	var a: Animation = ap.get_animation(orig)
	var b: Animation = ap.get_animation(clip_inv) if ap.has_animation(clip_inv) else null
	var reves: bool = b != null and absf(a.length - b.length) < 0.001 and a.get_track_count() >= b.get_track_count() and b.get_track_count() > 0
	if reves:
		var t0k: float = b.track_get_key_time(0, 0)
		var n0: int = a.track_get_key_count(0)
		reves = absf(t0k - (a.length - a.track_get_key_time(0, n0 - 1))) < 0.001
	_ok("8 el clip invertido es el original con el tiempo al revés", reves)
	print("t_total secuencia larga: %.2f s" % t_total)
	await _desmontar()
	await _bloque_dormido()
	await _desmontar()
	await _bloque_dormido_golpe()
	await _desmontar()
	await _bloque_sentado()
	await _desmontar()
	await _bloque_sentado_golpe()
	await _desmontar()


## 9 · `aparicion=dormido` (el modo del mapa): tumbado y a la vista, no salta al entrar, salta cerca de la salida, se levanta con el clip death al revés, rótulo una vez y combate.
func _bloque_dormido() -> void:
	Flags.nuevo()
	await _montar("dormido", false)              # el mapa trae otro modo: se reconfigura en `dormido` en su misma casilla (13,7), fila 9, radio 5
	if _seq == null:
		return
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	var base: float = float(maqueta.get("_tam_camara"))
	var pj: Pj3D = _jefe.pj
	var je: ElementalJefe = _jefe._jefe_elem
	_ok("9 el mapa lo trae en modo dormido, en (13,7), fila 9", je.modo_aparicion == "dormido" and Terreno3D.celda_de(_jefe.position) == Vector2i(13, 7) and _seq.fila_disparo == 9, "%s %s fila %d" % [je.modo_aparicion, str(Terreno3D.celda_de(_jefe.position)), _seq.fila_disparo])
	_ok("9 está a la vista, tumbado (clip death invertido congelado) y quieto", pj.visible and je._durmiendo and _jefe.quieto and pj.arbol().estado.ends_with("_inverso") and pj.arbol().vel_global == 0.0,
		"estado %s, vel %.2f" % [pj.arbol().estado, pj.arbol().vel_global])
	_ok("9 sin montículo, sin barra, sin rótulo y la cámara no lo encuadra", je._monticulo == null and not je.presentacion.barra_visible and je.titulos_mostrados == 0 and (maqueta.get("_camara_tambien") as Array).is_empty() and not bool(maqueta.call("camara_guion_activa")))
	var esc0: Vector3 = pj.scale
	await avanzar_s(1.4)
	_ok("9 respira (la escala del modelo cambia) y sigue dormido", not pj.scale.is_equal_approx(esc0) and je._durmiendo)
	(jugador as Jugador3D).vida = 1.0e9
	colocar_jugador(Vector2i(11, 18))
	await avanzar_s(0.5)
	var llego: bool = await mover_hacia(Vector2i(11, 15), 8.0, 0.6)
	colocar_jugador(Vector2i(9, 11))               # (las charcas de la fila 13 cortan el paso recto: se la sube de un salto a la fila 11)
	await avanzar_s(0.6)
	_ok("9 entra por el sur con control normal y NO dispara (fila 11)", llego and not (jugador as Jugador3D).bloqueado and _seq.fase == SecuenciaJefe.Fase.ESPERA, "celda %s, fase %s" % [str(celda_jugador()), str(_seq.fase)])
	colocar_jugador(Vector2i(12, 9))
	var t_disparo: float = reloj.t
	await avanzar(3)
	_ok("9 al llegar a la fila 9 (cerca de la salida) dispara", _seq.fase == SecuenciaJefe.Fase.CIERRE and (jugador as Jugador3D).bloqueado, str(_seq.fase))
	var cerradas: int = 0
	for c in BOCAS:
		cerradas += 1 if Terreno3D.bloqueada(c) else 0
	_ok("9 se cierran las dos bocas", cerradas == 4, "%d" % cerradas)
	await avanzar_s(1.3)
	var rect: Rect2 = cam.get_viewport().get_visible_rect()
	var boca_ok: bool = rect.grow(-4.0).has_point(cam.unproject_position(_seq.boca_principal))
	var jefe_ok: bool = rect.has_point(cam.unproject_position(pj.global_position))
	_ok("9 durante el cierre la cámara enseña la boca norte", boca_ok and _seq.fase == SecuenciaJefe.Fase.CIERRE)
	if not jefe_ok:
		_aviso("9 el jefe queda fuera de pantalla durante el cierre")
	_ok("9 el jefe sigue tumbado mientras se cierra", je._durmiendo)
	var se_levanto: bool = false
	var rotulo: bool = false
	var celda_pie: Vector2i = Vector2i(-1, -1)
	var max_t: float = reloj.t + 14.0
	while _seq.fase != SecuenciaJefe.Fase.LISTA and reloj.t < max_t:
		await process_frame
		if _seq.fase == SecuenciaJefe.Fase.APARICION and not je._durmiendo and pj.arbol().vel_global > 0.0 and pj.arbol().estado.ends_with("_inverso"):
			se_levanto = true
		if _seq.fase == SecuenciaJefe.Fase.PRIMER_PLANO and celda_pie == Vector2i(-1, -1):
			celda_pie = Terreno3D.celda_de(_jefe.position)
		if _seq.fase == SecuenciaJefe.Fase.ROTULO:
			rotulo = rotulo or je.presentacion.titulo_visible
	var t_total: float = reloj.t - t_disparo
	_ok("9 se levanta con el clip death al revés y acaba de pie en su casilla (13,7)", se_levanto and celda_pie == Vector2i(13, 7), "celda %s" % str(celda_pie))
	_ok("9 el rótulo sale una sola vez", rotulo and je.titulos_mostrados == 1, "%d" % je.titulos_mostrados)
	_ok("9 duración total ≈ 7,2 s (6,8-7,8)", t_total > 6.8 and t_total < 7.8, "%.2f s" % t_total)
	_ok("9 combate abierto: control libre, barra, no quieto, escala normal", not (jugador as Jugador3D).bloqueado and je.presentacion.barra_visible and not _jefe.quieto and pj.scale.is_equal_approx(je._escala_base))
	await avanzar_s(2.0)
	_ok("9 empieza el combate: va a por ella (a esta distancia, su primera acción es el golpe, no las raíces)", _jefe.objetivo != null and _jefe.estado == "persigue", _jefe.estado)


## 10 · despertarlo PEGÁNDOLE: el golpe no le quita vida y dispara la secuencia.
func _bloque_dormido_golpe() -> void:
	Flags.nuevo()
	await _montar("dormido", false)
	if _seq == null:
		return
	(jugador as Jugador3D).vida = 1.0e9
	colocar_jugador(Vector2i(11, 18))
	await avanzar_s(0.3)
	var vida0: float = _jefe.health
	_ok("10 dormido y sin disparar al entrar", _jefe._jefe_elem._durmiendo and _seq.fase == SecuenciaJefe.Fase.ESPERA)
	_jefe.receive_damage(15.0)
	await avanzar(4)
	_ok("10 si le pegan, el golpe no le quita vida", is_equal_approx(_jefe.health, vida0), "%.1f de %.1f" % [_jefe.health, vida0])
	_ok("10 y despierta la secuencia (cierre, control bloqueado)", _seq.fase == SecuenciaJefe.Fase.CIERRE and (jugador as Jugador3D).bloqueado, str(_seq.fase))
	_ok("10 sigue tumbado mientras se cierra (el «hit» no lo levanta)", _jefe._jefe_elem._durmiendo and _jefe.pj.arbol().estado.ends_with("_inverso"), _jefe.pj.arbol().estado)
	var max_t: float = reloj.t + 14.0
	while _seq.fase != SecuenciaJefe.Fase.LISTA and reloj.t < max_t:
		await process_frame
	_ok("10 acaba la presentación y el combate se abre", _seq.fase == SecuenciaJefe.Fase.LISTA and not _jefe.quieto and not (jugador as Jugador3D).bloqueado)


## 11 · `aparicion=sentado` (el modo del mapa): sentado con el clip de Mixamo, no dispara al entrar, dispara cerca de la salida, la verja se cierra ANTES de que empiece a levantarse, se incorpora con el
## clip de levantarse, acaba de pie en su casilla, rótulo una vez y combate.
func _bloque_sentado() -> void:
	Flags.nuevo()
	await _montar("")                            # tal como lo trae el mapa
	if _seq == null:
		return
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	var pj: Pj3D = _jefe.pj
	var je: ElementalJefe = _jefe._jefe_elem
	var par: Array = je._clips_sentado()
	var largo_lev: float = (float(par[4]) if float(par[4]) > 0.0 else (pj.get("_ap") as AnimationPlayer).get_animation(String(par[1])).length) - float(par[3])     # el tramo del clip que se usa
	_ok("11 el mapa lo trae en modo sentado, en (13,7), fila 9", je.modo_aparicion == "sentado" and Terreno3D.celda_de(_jefe.position) == Vector2i(13, 7) and _seq.fila_disparo == 9, "%s %s" % [je.modo_aparicion, str(Terreno3D.celda_de(_jefe.position))])
	_ok("11 está a la vista, sentado con el clip de Mixamo en bucle (el clip va a velocidad normal) y quieto", pj.visible and je._sentado and _jefe.quieto and pj.arbol().estado == "idle_sentado" and pj.arbol().clip_actual() == String(par[0]) and pj.arbol().vel_global > 0.0,
		"estado %s, clip %s" % [pj.arbol().estado, pj.arbol().clip_actual()])
	_ok("11 sin «Z» ni escala (no respira por escala), sin barra, sin rótulo, la cámara no lo encuadra", je._zetas.is_empty() and pj.scale.is_equal_approx(je._escala_base) and not je.presentacion.barra_visible and je.titulos_mostrados == 0 and (maqueta.get("_camara_tambien") as Array).is_empty() and not bool(maqueta.call("camara_guion_activa")))
	_ok("11 la roca baja solo está en la pareja que la lleva", (je._roca != null and is_instance_valid(je._roca)) == bool(par[2]))
	await avanzar_s(2.2)
	_ok("11 sigue sentado y sin «Z» pasados 2 s", je._sentado and je._zetas.is_empty() and pj.arbol().clip_actual() == String(par[0]))
	(jugador as Jugador3D).vida = 1.0e9
	colocar_jugador(Vector2i(9, 11))
	await avanzar_s(0.6)
	_ok("11 a la fila 11 no dispara", _seq.fase == SecuenciaJefe.Fase.ESPERA)
	colocar_jugador(Vector2i(12, 9))
	var t_disparo: float = reloj.t
	await avanzar(3)
	_ok("11 al llegar a la fila 9 dispara: control bloqueado y las dos bocas cerrándose", _seq.fase == SecuenciaJefe.Fase.CIERRE and (jugador as Jugador3D).bloqueado and _seq.vides.size() == 4, str(_seq.fase))
	await avanzar_s(1.3)
	var rect: Rect2 = cam.get_viewport().get_visible_rect()
	_ok("11 durante el cierre la cámara enseña la boca norte", rect.grow(-4.0).has_point(cam.unproject_position(_seq.boca_principal)) and _seq.fase == SecuenciaJefe.Fase.CIERRE)
	# 6/12 (guion del vídeo de referencia): mientras se cierra la verja sigue sentado, pero ya ha levantado la cabeza (pose propia).
	_ok("11 sigue sentado mientras se cierra la verja, con la cabeza ya levantada", je._sentado and pj.arbol().estado == "idle_despierto" and pj.arbol().clip_actual() == "Elem_SentadoDespierto", "%s / %s" % [pj.arbol().estado, pj.arbol().clip_actual()])
	var verja_antes: bool = false
	var se_levanto: bool = false
	var rotulo: bool = false
	var orden: Array = []                         # 6/12: los estados del árbol por los que pasa, en orden (el guion del vídeo de referencia)
	var en_guardia: bool = false                  # durante el rótulo aguanta el bucle de guardia
	var t_rotulo: float = -1.0
	var estado_al_rotulo: String = ""
	var celda_pie: Vector2i = Vector2i(-1, -1)
	var max_t: float = reloj.t + 16.0
	while _seq.fase != SecuenciaJefe.Fase.LISTA and reloj.t < max_t:
		await process_frame
		if orden.is_empty() or String(orden[orden.size() - 1]) != pj.arbol().estado:
			orden.append(pj.arbol().estado)
		if _seq.fase == SecuenciaJefe.Fase.APARICION and not se_levanto and pj.arbol().estado == "idle_incorpora" and pj.arbol().clip_actual() == String((ElementalJefe.GUION[0] as Array)[2]):
			se_levanto = true
			var madura: int = 0
			for e in _seq.vides:
				madura += 1 if is_instance_valid(e) and (e as Enredadera3D).fase in [Enredadera3D.Fase.BROTANDO, Enredadera3D.Fase.VIVA] else 0
			verja_antes = madura == 4 and _seq.celdas_bloqueadas.size() == 4
		if _seq.fase == SecuenciaJefe.Fase.PRIMER_PLANO and celda_pie == Vector2i(-1, -1):
			celda_pie = Terreno3D.celda_de(_jefe.position)
		if _seq.fase == SecuenciaJefe.Fase.ROTULO:
			rotulo = rotulo or je.presentacion.titulo_visible
			if t_rotulo < 0.0:
				t_rotulo = reloj.t - t_disparo
				estado_al_rotulo = pj.arbol().estado
			en_guardia = en_guardia or pj.arbol().estado == "idle_guardia"
	var t_total: float = reloj.t - t_disparo
	_ok("11 la verja se cierra ANTES de que empiece a levantarse (matorral brotando y 4 casillas bloqueadas)", se_levanto and verja_antes)
	_ok("11 la aparición dura hasta el primer plano del guion", absf(_seq.duracion_aparicion - ElementalJefe.GUION_T_PRIMER_PLANO) < 0.05 and largo_lev > 0.0, "%.2f s" % _seq.duracion_aparicion)
	_ok("11 acaba de pie en su casilla (13,7)", celda_pie == Vector2i(13, 7), str(celda_pie))
	_ok("11 el rótulo sale una sola vez", rotulo and je.titulos_mostrados == 1, "%d" % je.titulos_mostrados)
	# 6/12 (Pablo, DIARIO 6/12, MS-207): despertar entero, ~7 s hasta el rótulo, y el rótulo al ponerse en guardia. Tramos del vídeo de referencia, en su orden y sin rugido.
	var t_pp: float = je.seq_duracion_primer_plano()
	var esperado_rotulo: float = SecuenciaJefe.T_CIERRE + _seq.duracion_aparicion + t_pp
	var esperado_total: float = esperado_rotulo + SecuenciaJefe.T_ROTULO + SecuenciaJefe.T_APERTURA
	var guion: Array = ["idle_despierto", "idle_incorpora", "idle_guardia"]
	_ok("11 pasa por los tramos del vídeo en su orden: cabeza, incorporarse, agachado, erguirse, guardia (sin idle ni rugido en medio)", orden.slice(0, guion.size()) == guion and t_pp > 0.0, str(orden))
	_ok("11 el rótulo entra con la guardia ya puesta", estado_al_rotulo == "idle_guardia" and pj.arbol().clip_actual() != "" and absf(t_rotulo - esperado_rotulo) < 0.2, "%s a los %.2f s (esperado %.2f)" % [estado_al_rotulo, t_rotulo, esperado_rotulo])
	_ok("11 el rótulo llega a los ~7 s (6,0-7,5)", t_rotulo > 6.0 and t_rotulo < 7.5, "%.2f s" % t_rotulo)
	# 6/12: ojos y gema. Se encendieron al despertar (se crean entonces) y con el combate abierto están en su resto.
	_ok("11 al despertar se le encienden ojos y gema (3 destellos) y acaban en su resto", je._luces.size() == 3 and is_equal_approx((((je._luces[0] as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("color") as Color).a, clampf(ElementalJefe.LUZ_RESTO, 0.0, 1.0)), "%d" % je._luces.size())
	_ok("11 con el rótulo puesto se queda en el bucle de guardia", en_guardia)
	_ok("11 duración total = cierre + levantarse + primer plano + rótulo + apertura", absf(t_total - esperado_total) < 0.3, "%.2f s (esperado %.2f)" % [t_total, esperado_total])
	_ok("11 combate abierto: control libre, barra, no quieto", not (jugador as Jugador3D).bloqueado and je.presentacion.barra_visible and not _jefe.quieto)
	await avanzar_s(0.8)
	_ok("11 el clip de levantarse ya ha pasado a otro (idle de pie o lo que haga en combate)", pj.arbol().estado != "idle_incorpora" and pj.arbol().estado != "idle_sentado" and not pj.arbol().estado in ["idle_guardia", "idle_agachado", "idle_erguirse", "idle_despierto"], pj.arbol().estado)
	print("t_total secuencia sentado: %.2f s (aparición %.2f s)" % [t_total, _seq.duracion_aparicion])


## 12 · sentado y le pegan: sin daño y despierta a la secuencia (el «hit» no lo levanta).
func _bloque_sentado_golpe() -> void:
	Flags.nuevo()
	await _montar("")
	if _seq == null:
		return
	(jugador as Jugador3D).vida = 1.0e9
	colocar_jugador(Vector2i(11, 18))
	await avanzar_s(0.3)
	var vida0: float = _jefe.health
	var par: Array = _jefe._jefe_elem._clips_sentado()
	_ok("12 sentado y sin disparar al entrar", _jefe._jefe_elem._sentado and _seq.fase == SecuenciaJefe.Fase.ESPERA)
	_jefe.receive_damage(15.0)
	await avanzar(4)
	_ok("12 el golpe no le quita vida", is_equal_approx(_jefe.health, vida0), "%.1f de %.1f" % [_jefe.health, vida0])
	_ok("12 despierta la secuencia y sigue sentado mientras se cierra", _seq.fase == SecuenciaJefe.Fase.CIERRE and _jefe._jefe_elem._sentado and _jefe.pj.arbol().clip_actual() == String(par[0]), "%s / %s" % [str(_seq.fase), _jefe.pj.arbol().clip_actual()])
	var max_t: float = reloj.t + 16.0
	while _seq.fase != SecuenciaJefe.Fase.LISTA and reloj.t < max_t:
		await process_frame
	_ok("12 acaba la presentación y se abre el combate", _seq.fase == SecuenciaJefe.Fase.LISTA and not _jefe.quieto and not (jugador as Jugador3D).bloqueado)


## Carga la escena de verdad y deja `_jefe` y `_seq`. `forzar`: si no es "", coloca al jefe en (11,9) con la fila 14 y lo reconfigura en ese modo de aparición (el mapa trae el modo `dormido`).
func _montar(forzar: String = "", colocar: bool = true) -> void:
	await cargar(ESCENA, true)
	_jefe = null
	_seq = null
	for n in get_nodes_in_group("combate3d"):
		var c: Combate3D = n as Combate3D
		if c != null and c.elemental and c._jefe_elem != null:
			_jefe = c
	if _jefe != null:
		_seq = _jefe._jefe_elem.secuencia
	_ok("0 la escena crea al jefe con secuencia", _jefe != null and _seq != null)
	if forzar != "" and _jefe != null and _seq != null:
		if colocar:
			_jefe.position = Terreno3D.centro_de(Vector2i(11, 9), Terreno3D.y_pies(Vector2i(11, 9)))
			_seq.fila_disparo = 14
			_seq.radio_disparo = 0.0
		_jefe._jefe_elem.reconfigurar(forzar)
		await avanzar(3)


func _desmontar() -> void:
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.queue_free()
	maqueta = null
	await avanzar(10)

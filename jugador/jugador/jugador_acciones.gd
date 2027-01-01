# Jugador3D, capa 7 de 9: acciones del cuerpo: voltereta y esquiva, golpe cuerpo a cuerpo, pociones, lanzables, gestos y fase de la acción.
extends "res://jugador/jugador/jugador_lanzar.gd"

## Intenta el paso entero y, si no cabe, cada eje por separado (para deslizar por las paredes).
## 6.6: Ctrl = voltereta. Se dispara al PULSAR (no mientras se mantiene). (Q ya no bebe aquí: desde el 24/10 Q usa el consumible equipado, en `HudEoW`,
## que para la poción llama a `usar_pocion()` de más abajo.)
func _gestionar_acciones(libre: bool, mov: Vector3) -> void:
	var ctrl: bool = libre and not lleva_carga() and Input.is_action_pressed("voltereta")
	var ocupado: bool = (_lanzando and not recuperando_lanzar() and not conjuro_cancelable()) or _t_golpe > 0.0 or _t_gesto > 0.0 or _t_pegar > 0.0 or (lanz != null and lanz.modo_lanzar)
	var puede_rodar: bool = _roll_cd <= 0.0 and _t_roll <= 0.0 and _t_beber <= 0.0 and not ocupado and not nadando and en_suelo and _t_enraizada <= 0.0 and not esta_aturdida()      # 5/12: aturdida no rueda (con la guardia alta SÍ: sale rodando y la baja)
	if ctrl and not _roll_previa:
		if puede_rodar:
			_iniciar_voltereta(mov)
		else:
			# Gamefeel (28/10): pulsada mientras aún rueda, golpea o lanza (o con la recarga a punto de acabar), se guarda Lanzador3D.BUFFER_PULSACION s reales.
			_roll_guardado = Lanzador3D.BUFFER_PULSACION
			_roll_guardado_mov = mov
	elif _roll_guardado > 0.0:
		_roll_guardado = maxf(0.0, _roll_guardado - get_process_delta_time() / maxf(Engine.time_scale, 0.05))
		if puede_rodar and libre:
			_roll_guardado = 0.0
			PlayLog.event("pulsacion_guardada", {"accion": "voltereta"})
			_iniciar_voltereta(mov if mov != Vector3.ZERO else _roll_guardado_mov)
	# C1 (28/10): F = golpe cuerpo a cuerpo. Se dispara al PULSAR; no gasta tinta. En suelo y sin nadar, rodar, beber, lanzar, apuntar, hacer un gesto ni empujar un bloque; con su reutilización.
	var tecla_golpe: bool = libre and not lleva_carga() and Input.is_action_pressed("golpe")
	if tecla_golpe and not _pegar_previa:
		# 22/11 (G1, buffer del golpe F): si no puede golpear ahora, se guarda Lanzador3D.BUFFER_PULSACION s reales, como la voltereta. PRIORIDAD: con una voltereta
		# guardada, el golpe espera (y se descarta si ella sale: `_iniciar_voltereta` lo borra).
		if _roll_guardado > 0.0 or not _iniciar_golpe_cuerpo():          # (`_iniciar_golpe_cuerpo` comprueba `puede_golpear_cuerpo`)
			if golpe_guardable():
				_pegar_guardado = Lanzador3D.BUFFER_PULSACION
	elif _pegar_guardado > 0.0:
		_pegar_guardado = maxf(0.0, _pegar_guardado - get_process_delta_time() / maxf(Engine.time_scale, 0.05))
		if libre and _roll_guardado <= 0.0 and puede_golpear_cuerpo():
			_pegar_guardado = 0.0
			PlayLog.event("pulsacion_guardada", {"accion": "golpe"})
			_iniciar_golpe_cuerpo()
	_pegar_previa = tecla_golpe
	# F11: invoca un elemental de bosque 6 u por delante (banco de pruebas; los niveles lo traerán con su marcador).
	# Mayús+F11: invoca un Gatopedro (el lince que huye) en el mismo sitio. Alt+F11: un goblin asesino.
	# No F8: es el atajo del editor de Godot para DETENER el juego y la ventana se cerraba antes de llegar aquí.
	var f8: bool = libre and Input.is_key_pressed(KEY_F11) and Repertoire.teclas_de_prueba()      # 7/12 (MS-75): no en los kits de demo
	if f8 and not _f8_previa and lanz != null:
		var m: Vector3 = _mirada.normalized()
		var destino: Vector3 = position + m * 6.0
		var cc: Vector2i = Terreno3D.celda_de(destino)
		if Terreno3D.en_mapa(cc) and not Terreno3D.es_agua(cc) and not Terreno3D.bloqueada(cc):
			destino.y = Terreno3D.y_pies(cc)
			if Input.is_key_pressed(KEY_SHIFT):
				Gatopedro3D.invocar(mundo, self, lanz, destino)
			else:
				if Input.is_key_pressed(KEY_ALT):
					Combate3D.invocar_asesino(mundo, self, lanz, destino)      # Alt+F11: goblin asesino (22/10)
				else:
					Combate3D.invocar_elemental(mundo, self, lanz, destino)
		else:
			lanz.avisar("No cabe un elemental ahí delante", Color(1, 0.7, 0.5))
	_f8_previa = f8
	_roll_previa = ctrl

## 6/12 (tanda 1): durante el hitstop `_process` sale antes de mirar las teclas, y un toque corto de Ctrl o F (pulsado y soltado dentro de la congelación) se perdía.
## Aquí solo se GUARDA la pulsación (el mismo buffer de siempre); sale, si puede, en cuanto acaba el hitstop (`_gestionar_acciones`).
func _entrada_en_hitstop() -> void:
	if muerto or bloqueado or lleva_carga():
		return
	var ctrl: bool = Input.is_action_pressed("voltereta")
	if ctrl and not _roll_previa:
		_roll_guardado = Lanzador3D.BUFFER_PULSACION
		_roll_guardado_mov = Vector3.ZERO
	_roll_previa = ctrl
	var tecla_golpe: bool = Input.is_action_pressed("golpe")
	if tecla_golpe and not _pegar_previa and golpe_guardable():
		_pegar_guardado = Lanzador3D.BUFFER_PULSACION
	_pegar_previa = tecla_golpe

## Cuánto le queda a la voltereta para volver (1 = recién usada, 0 = lista). Lo pinta `PageHud` junto a las páginas (29/10: el HUD lo pedía desde el 14/10 y nadie lo daba).
func roll_cooldown_fraction() -> float:
	return clampf(_roll_cd / maxf(_roll_total, 0.01), 0.0, 1.0)

## Lo que le queda a la voltereta (s). Lo lee `Sensacion3D.DirectorSensacion` para el clic de «ya puedes».
func roll_cd() -> float:
	return _roll_cd

func _iniciar_voltereta(mov: Vector3) -> void:
	if guardia != null:
		guardia.bajar("voltereta")                     # 5/12: salir rodando baja la guardia (como el escudo de Smash)
	_pegar_guardado = 0.0                         # 22/11 (G1): la voltereta tiene prioridad; un golpe F guardado no sale al acabar de rodar
	_roll_dir = mov if mov != Vector3.ZERO else _mirada
	_roll_dir = Vector3(_roll_dir.x, 0.0, _roll_dir.z).normalized()
	if conjuro_cancelable():
		lanz.call("cancelar_conjuro")              # 6/12 (tanda 1): rodar ANTES de que salga el hechizo lo cancela y devuelve tinta y recarga
	cortar_lanzar("voltereta")                    # 6/12 (tanda 1): rodar en la cola del lanzamiento corta el gesto (si no estaba lanzando, no hace nada)
	var dur_clip: float = clampf(pj.duracion("roll"), 0.35, 1.0) if pj.duracion("roll") > 0.0 else 0.6
	var dur: float = clampf(DUR_VOLTERETA, 0.2, 1.0) if DUR_VOLTERETA > 0.0 else dur_clip       # 6/12: más corta que su clip (0 = como antes)
	_t_roll = dur
	_roll_vel = DIST_VOLTERETA * Terreno3D.casilla / dur
	_roll_total = TIEMPO_VOLTERETA * factor_atuendo("atuendo_lobo")
	_roll_cd = _roll_total
	_t_inv = maxf(_t_inv, dur * clampf(INV_VOLTERETA, 0.0, 1.0))      # sin daño por contacto mientras dura (o la fracción que diga INV_VOLTERETA)
	_mirada = _roll_dir
	pj.mirar(_roll_dir, 1.0)
	pj.rodar()                                     # 6.12: roll sin desplazamiento de cadera (lo movemos nosotros)
	if absf(dur - dur_clip) > 0.01:
		pj.set_velocidad_animacion(dur_clip / dur)   # 6/12: el clip entero cabe en `dur` (vuelve a 1 en `_process` al acabar)
		_roll_acelerado = true
	Sensacion3D.voltereta(self)                    # gamefeel lote 4: polvo a los pies y roce de tela
	# C6: con fuego/hielo/agua seleccionado deja su estado en la casilla de la que sale (4 de tinta; ver VolteretaRastro). Antes de moverse, para que sea la de salida.
	VolteretaRastro.dejar(lanz, tinta, Terreno3D.celda_de(position))
	PlayLog.event("voltereta", {"dir": [_roll_dir.x, _roll_dir.z], "dur": dur})
	_esquiva_con_premio()

## C4: si rueda en los últimos AvisoAtaque3D.VENTANA_ESQUIVA s de un aviso que la cubre, gana el tiempo bruja: el mundo a 0,3 durante 0,6 s de juego, ella a su paso,
## invulnerable mientras dura y con una página a mano (`puede_lanzar` deja lanzar aunque aún ruede). A destiempo no pasa nada más que la voltereta.
func _esquiva_con_premio() -> void:
	var av: AvisoAtaque3D = AvisoAtaque3D.esquiva_a_tiempo(get_tree(), position)
	if av == null:
		return
	TiempoBruja.activar()
	esquivas_perfectas += 1
	_t_inv = maxf(_t_inv, TiempoBruja.DURA / TiempoBruja.ESCALA)        # s reales (su reloj va compensado)
	Combate3D.flotante(mundo, position + Vector3(0, 1.9, 0), "¡Esquiva!", Color(0.8, 0.7, 1.0))
	Sfx3D.play(self, "esquiva_perfecta")         # 6/12 (revisión SFX, R02 A): aire corto propio; antes «sello_ok», que se queda para el sello
	Sensacion3D.esquiva_perfecta(self)             # gamefeel lote 2: filtro violeta, estela de copias y tic-tac
	PlayLog.event("esquiva_perfecta", {"queda": snappedf(av.queda(), 0.01), "veces": esquivas_perfectas})
	esquiva_perfecta.emit(av)

## Lanza el elegido de la rueda. `hacia` = dónde apunta (Vector3.INF = el ratón). Devuelve el proyectil o null (y avisa por qué).
func lanzar_objeto(hacia: Vector3 = Vector3.INF) -> Lanzable3D:
	# 31/12 (Pablo: «Bloquea también los lanzables en la ciudad»): en un nivel `sin_hechizos` la G no lanza ni infunde la guardia, y no gasta el objeto. Sin aviso, como el libro.
	if mundo != null and mundo.get("sin_hechizos") == true:
		return null
	if muerto or _t_beber > 0.0 or _t_roll > 0.0 or lleva_carga() or nadando or esta_aturdida():
		return null
	if guardia_alzada():
		guardia.infundir()                             # 5/12: con la guardia levantada la G no lanza: gasta el lanzable elegido y se lo da a la guardia 8 s (Guardia.INFUSIONES)
		return null
	var id: String = Estado.i().lanzable_elegido()
	var motivo: String = Lanzables.motivo_no(id)
	if motivo != "":
		if lanz != null and lanz.has_method("avisar"):
			lanz.call("avisar", motivo, Color(1.0, 0.75, 0.55))
		return null
	var objetivo: Vector3 = hacia
	if objetivo == Vector3.INF:
		if lanz != null and lanz.has_method("punto_en_suelo") and is_inside_tree():
			objetivo = lanz.call("punto_en_suelo", get_viewport().get_mouse_position())
		else:
			objetivo = position + _mirada.normalized() * 4.0
	var desde: Vector3 = position + Vector3(0.0, 1.1, 0.0)
	return Lanzables.lanzar(mundo, lanz, self, id, desde, objetivo)

func usar_pocion(id: String = "pocion") -> bool:
	var ocupado: bool = _lanzando or _t_golpe > 0.0 or _t_gesto > 0.0 or _t_pegar > 0.0 or (lanz != null and lanz.modo_lanzar)
	if _t_beber <= 0.0 and _t_roll <= 0.0 and not ocupado and not nadando and en_suelo and not muerto and not guardia_alzada() and not esta_aturdida() \
			and vida < Estado.i().vida_max and Estado.i().cuenta(id) > 0:
		_beber_id = id
		_iniciar_beber()
		return true
	return false

func _iniciar_beber() -> void:
	_t_beber = T_BEBER * factor_atuendo("atuendo_teja")
	if pj.beber(_t_beber) <= 0.0:                   # Pipeline: stand_drink recortado + poción en la mano
		pj.jugar("drink", true)                    # sin clip: al menos que dure lo mismo
	_sonar_beber()
	PlayLog.event("beber_inicio", {"pociones": Estado.i().cuenta("pocion")})

## Un GESTO (24/10): el clip del rol (`agacharse`, `ofrecer`, `saludo`...: Pj3D.SINONIMOS) suena UNA vez a la velocidad `vel` y te deja quieto lo que dura; después vuelve idle.
## Devuelve lo que dura (s) con esa velocidad, o 0 si no se pudo (muerto, nadando, en el aire, rodando, bebiendo, lanzando, con la animación llevada desde fuera o sin ese clip):
## entonces no pasa nada y quien llama sigue como si el gesto no existiera.
func gesto(rol: String, vel: float = 1.0) -> float:
	var ocupado: bool = _lanzando or _t_golpe > 0.0 or _t_beber > 0.0 or _t_roll > 0.0 or _t_gesto > 0.0 or _t_pegar > 0.0 or (lanz != null and lanz.modo_lanzar)
	var clip_dur: float = pj.duracion(rol)
	if ocupado or muerto or nadando or not en_suelo or animacion_externa or clip_dur <= 0.0 or vel <= 0.0:
		return 0.0
	_t_gesto = clip_dur / vel
	pj.animacion_actual = ""
	pj.jugar(rol, true, vel)
	PlayLog.event("gesto", {"rol": rol, "dur": snappedf(_t_gesto, 0.01)})
	return _t_gesto

## ¿Está haciendo un gesto ahora mismo?
func en_gesto() -> bool:
	return _t_gesto > 0.0

func _terminar_beber() -> void:
	if pj.has_method("desequipar"):
		pj.call("desequipar")
	_parar_sonido_beber()
	if Estado.i().quitar(_beber_id):
		Estado.i().registrar_uso(_beber_id)
		var cura: float = Mejoras.cura_de(_beber_id) if Objetos.efecto(_beber_id).has("cura") else CURA_POCION   # F3: la de la tabla + la mejora «Poción más dulce»
		curar(cura)
		var ef: Dictionary = Objetos.efecto(_beber_id)
		if ef.has("regen") and hud_eow != null and hud_eow.get("consumibles") is Consumibles:
			(hud_eow.get("consumibles") as Consumibles).iniciar_regen(float(ef["regen"]), float(ef.get("dura", 10.0)))   # 10/11: la poción mayor
		Combate3D.flotante(mundo, position + Vector3(0, 1.6, 0), "+%d" % int(cura), Color(0.5, 1.0, 0.55))
		Sfx.play_ui("pocion_fin")                                       # M4: el último trago (la poción +15 %)
		destello_color(COLOR_DESTELLO_BEBER, T_DESTELLO_BEBER_S, ENERGIA_DESTELLO_BEBER)
		if hud_eow != null:
			hud_eow.pulso_vida()
		PlayLog.event("beber_fin", {"vida": vida})
	pj.animacion_actual = ""

func _cancelar_beber() -> void:
	_t_beber = 0.0
	_parar_sonido_beber()
	Sfx.play_ui("no_puedes", DB_CANCELAR_BEBER)         # M4: el golpe te cortó el trago
	if pj.has_method("desequipar"):
		pj.call("desequipar")
	pj.animacion_actual = ""
	PlayLog.event("beber_interrumpido", {})

## ¿Puede dar un golpe ahora mismo? En suelo, sin nadar, rodar, beber, lanzar, apuntar (A1), gesto ni empujar un bloque, y con la reutilización (`GolpeCuerpo.CD`) cumplida.
func puede_golpear_cuerpo() -> bool:
	return not muerto and not nadando and en_suelo and not animacion_externa and not guardia_alzada() and not esta_aturdida() and _t_pegar <= 0.0 and _pegar_cd <= 0.0 and _t_roll <= 0.0 and _t_beber <= 0.0 \
		and _t_gesto <= 0.0 and _t_golpe <= 0.0 and not _lanzando and not apuntando_rapido and not empujando and not _acoplada \
		and not (lanz != null and lanz.modo_lanzar) and mundo != null and mundo.get("_velo") == null

## 22/11 (G1): ¿se guarda un golpe F que no puede salir ahora? Solo si lo que falta es breve: viva, en suelo, sin nadar ni carga, y con la recarga del golpe a menos de
## BUFFER_PULSACION de acabar. Así aporrear F durante un golpe (recarga 0,8 s > duración 0,45 s) no encadena golpes sin querer. Lo que lo impide (rodar, lanzar, encajar un golpe,
## un gesto) no se mira aquí: si dura más que el buffer, la pulsación caduca sola.
func golpe_guardable() -> bool:
	return not muerto and not nadando and en_suelo and not lleva_carga() and _pegar_cd <= Lanzador3D.BUFFER_PULSACION

## 22/11 (G1): EN QUÉ FASE va la acción en curso, para saber qué se puede cancelar (prepara la 2.1 de PLAN_GAMEFEEL_2026-11-22; la cancelación no está hecha).
## Devuelve {"accion": "golpe" | "lanzar" | "voltereta" | "apuntar" | "", "fase": "preparacion" | "ejecucion" | "recuperacion" | ""}:
##   · golpe F: preparación hasta el impacto; ejecución el impacto y T_EJECUCION_GOLPE s después; recuperación el resto de GolpeCuerpo.DUR.
##   · lanzar: preparación mientras `Lanzador3D.conjurando` (runa, voluta y forma en la mano: el hechizo aún no ha salido); recuperación el resto del clip, con el hechizo ya fuera.
##   · voltereta: toda ella es ejecución (no tiene preparación ni recuperación propias).
##   · apuntar: modo de apuntar (libro o mantener 1/2/3), fase «preparacion»: aún no se ha comprometido nada.
## El orden de las comprobaciones es la prioridad cuando coinciden (un golpe F no puede empezar lanzando, pero el conjuro sí sigue tras soltar).
const T_EJECUCION_GOLPE: float = 0.05

func fase_accion() -> Dictionary:
	if _t_roll > 0.0:
		return {"accion": "voltereta", "fase": "ejecucion"}
	if _t_pegar > 0.0:
		if not _pegar_hecho:
			return {"accion": "golpe", "fase": "preparacion"}
		var desde_impacto: float = (GolpeCuerpo.DUR - _pegar_retardo) - _t_pegar
		return {"accion": "golpe", "fase": "ejecucion" if desde_impacto <= T_EJECUCION_GOLPE else "recuperacion"}
	if lanz != null and lanz.conjurando:
		return {"accion": "lanzar", "fase": "preparacion"}
	if _lanzando:
		return {"accion": "lanzar", "fase": "recuperacion"}
	if apuntando_rapido or (lanz != null and lanz.modo_lanzar):
		return {"accion": "apuntar", "fase": "preparacion"}
	return {"accion": "", "fase": ""}

## ¿Está dando un golpe cuerpo a cuerpo ahora mismo?
func golpeando() -> bool:
	return _t_pegar > 0.0

## Empieza el golpe: se queda quieta hacia donde mira, suena el clip y a los `retardo` s sale el impacto (`_impactar_golpe`). No cuesta tinta. Devuelve false si no puede.
func _iniciar_golpe_cuerpo() -> bool:
	if not puede_golpear_cuerpo():
		return false
	_t_pegar = GolpeCuerpo.DUR
	_pegar_cd = GolpeCuerpo.CD
	_pegar_hecho = false
	_pegar_retardo = Pj3D.golpe_retardo(GolpeCuerpo.DUR)
	_pegar_dir = Vector3(_mirada.x, 0.0, _mirada.z)
	if _pegar_dir.length() < 0.01:
		_pegar_dir = Vector3(0, 0, 1)
	_pegar_dir = _pegar_dir.normalized()
	_pegar_dir = Capacidades3D.guiar_golpe(self, _pegar_dir)      # 17/12 (plan de capacidades F5): hacia el enemigo cercano si está casi delante
	_vel_hielo = Vector3.ZERO
	pj.mirar(_pegar_dir, 1.0)
	pj.animacion_actual = ""
	var con_clip: bool = pj.golpear_cuerpo(GolpeCuerpo.DUR)
	PlayLog.event("golpe_inicio", {"dir": [snappedf(_pegar_dir.x, 0.01), snappedf(_pegar_dir.z, 0.01)], "clip": con_clip, "retardo": snappedf(_pegar_retardo, 0.01)})
	return true

## El instante del impacto: aplica el golpe a lo que haya en el cono (`GolpeCuerpo.impactar`) y lo apunta en el diario.
func _impactar_golpe() -> void:
	_pegar_hecho = true
	var r: Dictionary = GolpeCuerpo.impactar(self, _pegar_dir)
	ultimo_golpe_cuerpo = r
	PlayLog.event("golpe", {"enemigos": r["enemigos"], "escudos": r["escudos"], "rompibles": r["rompibles"], "bloques": r["bloques"], "movidos": r["movidos"],
		"celda": [Terreno3D.celda_de(position).x, Terreno3D.celda_de(position).y]})
	golpe_cuerpo_dado.emit(r)

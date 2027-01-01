class_name Combate3D
extends "res://enemigos/combate/combate_muerte.gd"

## ---------------------------------------------------------------------------------------------------------------------
## ESTRUCTURA DEL ARCHIVO (22/12/2026): este script se partió en una cadena de herencia, sin cambiar nada de lo que hace.
## Cada capa extiende la anterior; este archivo es la última: conserva el ciclo de vida del nodo (`_ready`, `_physics_process`),
## la IA principal (`_ia`) y es el que se instancia y el que heredan los enemigos (anima_compana, chaman, gatopedro, golem, limo, mouro_espectro, Guardian).
##   enemigos/combate/combate_datos.gd   datos: constantes, enums, senales, clases auxiliares y todas las variables (incluidos los `@export`) del enemigo.
##   enemigos/combate/combate_estados.gd   dormir lejos, pasos, hitstop, reacciones visuales, estados elementales (veneno, quemado, fuego por contacto).
##   enemigos/combate/combate_danio.gd   dano y golpes: decidir y aplicar golpe, receive_damage, aturdir, numeros flotantes y texto.
##   enemigos/combate/combate_movimiento.gd   movimiento y navegacion: salir al encuentro, rutas, huir del fuego y del agua, mover un paso, caber con el cuerpo, ajustar al suelo.
##   enemigos/combate/combate_elemental.gd   elemental antiguo: preparacion, tirantes, raices, golpe elemental, conjurar enredaderas y su muerte.
##   enemigos/combate/combate_empuje.gd   construccion y equipo, choques y empuje contra cuerpos, recolocar, empujar y elevar, multiplicadores y velocidad base, patinar.
##   enemigos/combate/combate_ia_ataques.gd   IA tactica y percepcion, patrulla, ataque cuerpo a cuerpo, golpe seco, arqueros, flechas y avisos de ataque.
##   enemigos/combate/combate_visual.gd   animacion y aspecto: _animar, destello, tinte, rastros, estado dibujado, barra de vida normal e iconos de estado, barra del jefe.
##   enemigos/combate/combate_muerte.gd   muerte y botin: hundirse, caer a la sima, _morir, particulas, muerte elemental, botin, recogibles y ahogo.
## OJO: `get_script_constant_map()`, `get_script_method_list()` y `source_code` de ESTE script solo devuelven lo suyo, no lo heredado:
## lee las constantes con `ConstantesGuion.de(script)` (nucleo/constantes_guion.gd), que recorre `get_base_script()`.
## ---------------------------------------------------------------------------------------------------------------------

func _ready() -> void:
	add_to_group("combate3d")
	add_to_group("goblins")
	collision_layer = Lanzador3D.CAPA_REACTIVO
	collision_mask = 0
	monitoring = false
	monitorable = true
	elemental = pj != null and pj.id == ID_ELEMENTAL
	if elemental and not inmune_estados.has("veneno"):
		inmune_estados.append("veneno")                 # no tiene carne que envenenar (ya lo ignoraba `golpe`)
	if elemental and not inmune_estados.has("raices"):
		inmune_estados.append("raices")                 # R3: es vegetal, las raíces de la naturaleza no lo sujetan
	es_goblin = pj != null and pj.id.begins_with("goblin")
	# 11/11 (docs/REVISION_OBJETOS_SINTESIS.md §4): los animales y cualquier enemigo con tabla propia en `botin_tablas.tsv` (loberno, canouro...) sueltan lo suyo,
	# no el colmillo de goblin. Solo si nadie ha fijado otra tabla antes (el chamán, el gólem y el elemental la ponen en su propio código).
	if pj != null and tabla_botin == "goblin" and not es_goblin and Botin.existe(pj.id):
		tabla_botin = pj.id
	if es_goblin:
		pj.ritmo = RITMO_GOBLIN
	if MarchaCuadrupedo3D.MARCHA_ANIMAL and pj != null and MarchaCuadrupedo3D.tiene_perfil(pj.id):
		_marcha = MarchaCuadrupedo3D.para(pj)
	if pj != null and pj.id == "loberno":     # 13/11 (elección de Pablo): ladrido y muerte propios
		snd_alerta = "loberno_ladrido"
		snd_muere = "loberno_muere"
		if Pj3D.glb_de(pj.id) == "loberno_fraga":
			tinte = Color.WHITE               # 27/12: el cálido de serie (1,12 · 0,9 · 0,85) volvía salmón la punta crema de la cola
		_salto = LobernoSalto.nuevo(self)     # 5/12 (Pablo): el loberno SALTA para cerrar distancia (agazapado con aviso rojo, vuelo, vendido al caer; LobernoSalto)
	if pj != null and pj.id == "canouro":
		_niebla = NieblaCanouro3D.poner(pj, altura)      # 5/11: niebla negra a ras de las patas (Pablo)
		_cv2 = CanouroV2.nuevo(self)                     # 6/11: stats propios, acecho en círculo, niebla con juego (Pablo)
	var forma := CapsuleShape3D.new()
	forma.radius = 0.7 * altura / ELEM_ALTO_REF if elemental else 0.32
	forma.height = maxf(altura, 0.7)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = Vector3(0, forma.height * 0.5, 0)
	add_child(cs)
	_col = cs
	health = vida_max
	arquero = pj != null and pj.id.begins_with("goblin_archer")
	if arquero:
		nombre = "Goblin arquero"
		masa = 0.9
	elif pj != null and pj.id.begins_with("goblin_asesino"):
		nombre = "Goblin asesino"
		masa = 0.8
		tinte = Color(1.45, 1.45, 1.45)                 # 26/12: gris, para no virar los colores de su lámina (el cálido de serie volvía parda la capa); aclara, que de lejos se perdía
		_sigilo = AsesinoSigilo.nuevo(self)             # 1/12: casi invisible; el fuego y el bulbo de luz lo revelan (Pablo)
	if pj != null and pj.id == "goblin_tapadero":
		tinte = Color(0.87, 0.87, 0.87)                     # 28/12: gris, para no virar los colores de su lámina (el cálido de serie le volvía amarilla la piel); oscurece lo que aclara el grado del nivel
	_embestida = GoblinEmbestida.nuevo(self)            # 27/12/2026: solo el guerrero; apagada de serie (GoblinEmbestida.ACTIVO)
	_tactica = ArqueroTactica.nuevo(self)               # 27/12/2026: solo el arquero; sus interruptores, apagados de serie (ArqueroTactica)
	_vida_mostrada = 1.0
	_ultima_celda_ok()
	# Materiales del modelo (cada copia tiene los suyos) y su color de partida
	var lista: Variant = pj.get("_materiales")
	if lista is Array:
		for m in (lista as Array):
			if m is StandardMaterial3D:
				_materiales.append(m)
				_bases.append((m as StandardMaterial3D).albedo_color)
	_construir_barra()
	if elemental:
		_preparar_elemental()
	_aplicar_tinte(tinte)
	# V5: el borde brillante del enemigo es del color de su debilidad (el mismo rombo que lleva sobre la cabeza): se lee de un vistazo con qué pegarle.
	if pj != null:
		pj.set_rol_visual("enemigo", (COLORES.get(debil, Pj3D.RIM_ENEMIGO) as Color).lerp(Color.WHITE, 0.25))

func _physics_process(delta: float) -> void:
	if muerto or pj == null or not is_instance_valid(pj):
		return
	if DORMIR_LEJANOS and _dormido_lejos(delta):
		return
	if _t_elev > 0.0:
		_t_elev -= delta
		if _t_elev <= 0.0:
			_bajar_de_la_elevacion()
	if _hitstop > 0.0:
		# Pausa de impacto de ESTE enemigo: no avanzan ni su IA, ni su animación (velocidad 0 desde _iniciar_hitstop), ni su empuje (va
		# dentro de _ia). Sí corren el destello y el dibujo, que son justo lo que hace que el golpe se vea.
		_hitstop -= delta
		_destello = maxf(0.0, _destello - delta)
		pj.position = position + Vector3(0.0, _salto_y, 0.0) + respingo
		_dibujar_estado(delta)
		if _hitstop <= 0.0:
			_fin_hitstop()
		return
	_efectos(delta)
	if _cv2 != null:
		_cv2.tick(delta)                            # 6/11: los relojes de la niebla del canouro
	if _sigilo != null:
		_sigilo.tick(delta)                         # 1/12: el asesino aparece a la luz y se desvanece en la sombra
	if _salto != null:
		_salto.tick(delta)                          # 5/12: el enfriamiento del salto del loberno
	if _embestida != null:
		_embestida.tick(delta)                      # 27/12/2026: enfriamiento y cuánto lleva ella alejándose
	if _tactica != null:
		_tactica.tick(delta)                        # 27/12/2026: enfriamiento del escape y cuánto lleva ella andando en línea recta
	if _jefe_elem != null:
		_jefe_elem.tick(delta)                      # 1/12: el elemental jefe (fases, charcas, muro de fuego; ElementalJefe)
	_ia(delta)
	if _jefe_elem != null:
		_jefe_elem.post_ia(delta)                   # 2/12 (Pablo): el jefe remata el paso si la IA no anduvo este fotograma (inercia; ElementalJefe)
	if _aviso_carga and _carga <= 0.0:
		_quitar_aviso()                             # A1: la carga se cortó sin atacar (se alejó, le pegaron, lo perdió de vista): el aviso no avisa de nada
	if _carga <= 0.0 and not _golpe_pendiente and CoordinadorEncuentro.tiene(self):
		CoordinadorEncuentro.soltar(self)           # G2: ya no carga ni tiene un golpe en camino: la ficha pasa a otro
	if _marcha != null:
		_actualizar_marcha(delta)
	_ajustar_al_suelo(delta)
	if muerto:
		# `_ajustar_al_suelo` puede haberlo ahogado (`_hundirse` → `_morir(true)`, que ya pidió el clip `drown`): seguir con `_animar` pediría `idle`
		# y lo pisaría, y `pj.position` pelearía con el tween que lo hunde. Muerto, esta pasada se acaba aquí.
		return
	# La IA pide un paso completo, pero una pared puede detenerlo o dejar pasar solo un eje.
	# Usar el recorrido aceptado para la animación, sin alterar la ruta ni el empuje.
	if moviendo > 0 and pj.id in Pj3D.SUMICIOS and _fase_empuje == FASE_NINGUNA:
		if tick_marcha != Engine.get_physics_frames():
			moviendo = 0
		else:
			_v_avance = velocidad_marcha.length()
	_dt_anim = delta
	_animar()
	_sonar_pasos()
	pj.position = position + Vector3(0.0, _salto_y, 0.0) + respingo
	_dibujar_estado(delta)

func _ia(delta: float) -> void:
	_ruido_t = maxf(0.0, _ruido_t - delta)
	# Retroceso por golpes (decae solo)
	_paso_empuje(delta)
	if patina > 0.0 and not muerto:
		# ᛒ suelo: patina. Sin tracción: desliza hacia donde iba, cada vez más despacio; ni anda ni ataca ni carga mientras tanto. Como el empuje, va antes de los demás estados (un quieto también resbala).
		patina = maxf(patina - delta, 0.0)
		_mover_paso(_dir_patina * V_PATINA * (patina / T_PATINA) * delta)
		_cancelar_ataque()
		_carga = 0.0
		moviendo = 0
		if patina <= 0.0:
			_t_patina_inmune = T_PATINA_INMUNE
		return
	if elemental:
		if _aturdido_v2 and stun_timer <= 0.0:
			_aturdido_v2 = false
		if not _aturdido_v2:
			stun_timer = 0.0                        # pesa demasiado para aturdirse... salvo el aturdimiento de la barrera (ELEMENTAL V2, `_aturdir_barrera`)
		interrupcion = 0.0
	if _fase_empuje != FASE_NINGUNA:
		# Volando o levantándose: ni anda, ni ataca, ni carga (el empuje horizontal de arriba sí sigue).
		_cancelar_ataque()
		_carga = 0.0
		moviendo = 0
		return
	if escudo != null and is_instance_valid(escudo) and escudo.ocupa_al_goblin():
		# 21/11: el escudo le arde en el brazo (Escudo3D, el bucle del brazo ardiendo): ni anda ni ataca hasta que se consume o se lo apagan. El empuje de arriba sí sigue.
		_cancelar_ataque()
		_carga = 0.0
		moviendo = 0
		return
	if stun_timer > 0.0:
		stun_timer -= delta
		_cancelar_ataque()
		_carga = 0.0
		moviendo = 0
		return
	if congelado > 0.0:
		_cancelar_ataque()
		moviendo = 0
		_carga = 0.0
		return
	if interrupcion > 0.0:
		interrupcion -= delta
		_cancelar_ataque()
		_carga = 0.0
		moviendo = 0
		return
	if _sigilo != null and _sigilo.sorprendido():
		# 27/12 R5: el asesino descubierto: ni anda ni ataca mientras dura la sorpresa.
		_cancelar_ataque()
		_carga = 0.0
		moviendo = 0
		return

	if escudo != null and is_instance_valid(escudo) and escudo.ia_recoger(delta):
		return                                     # 27/12: la tapadera que soltó al quemarse ya está fría: vuelve a por ella (Escudo3D)

	if quieto:
		# R4: el laboratorio de recetas quiere goblins que no se muevan. Va DESPUÉS del empuje y de los estados (aturdido, congelado), así que un
		# golpe todavía los empuja y los congela; solo se quita lo que los haría ir a por el jugador.
		objetivo = null
		moviendo = 0
		_cancelar_ataque()
		return

	if saliendo or plantado > 0.0:
		_salir(delta)                              # 11/12 (MS-341): sale al encuentro y se planta a la vista; luego sigue como siempre
		return

	# Animación de ataque a medias: se queda quieto y mirando donde estaba hasta que acabe.
	if _ataque > 0.0:
		moviendo = 0
		# Si el jugador se aleja antes de que salga el golpe, no se queda clavado en la pose: lo cancela y persigue.
		if _golpe_pendiente and not arquero and jugador != null and is_instance_valid(jugador) \
				and _dist(jugador.position) > _rango_ataque() * MARGEN_CANCELAR:
			_cancelar_ataque()
			_en_rango = false
		else:
			_paso_corte()                             # solo con un arma de CORTE_ARMA: avanza al dar el golpe
			return
	if fijo and arquero:
		if not puestos_disparo.is_empty():
			_ia_asomarse(delta)
			return
		_ia_arquero_fijo(delta)
		return
	var vel: float = vel_mult() * (ELEM_VEL if elemental else 1.0) * (ELEM_FURIA_VEL if enfurecido() else 1.0)
	if _sigilo != null:
		vel *= _sigilo.vel_acecho()                # 1/12: oculto acecha andando; revelado, corre como cualquier goblin
	if cebo_t > 0.0:
		_ruido_t = 0.0
		_ia_cebo(delta, vel)                       # 11/11: el cebo de miel manda sobre todo lo demás mientras dure
		return
	if _salto != null and _salto.activo():
		_salto.continuar(delta)                    # 5/12: agazapado, en el aire o vendido tras caer (LobernoSalto): ya no decide nada más hasta que acabe
		return
	if _embestida != null and _embestida.activo():
		_embestida.continuar(delta)                # 27/12/2026: avisando, corriendo o vendido (GoblinEmbestida)
		return
	if _tactica != null and _tactica.activo():
		_tactica.continuar(delta)                  # 27/12/2026: el arquero está en el brinco (ArqueroTactica): ni tensa ni dispara
		return
	_forzar_ruta = maxf(0.0, _forzar_ruta - delta)
	if ia_propia.is_valid() and ia_propia.call(delta, vel):
		return                                     # 13/12: IA de encargo (canouro jefe)
	if _buscar_agua(delta,vel):
		return
	# 28/12 · AVANZA CUBIERTO (Escudo3D): detrás del escudo no huye del fuego (ni del haz ni de su propio escudo); un muro o suelo ardiendo delante lo sigue frenando la ruta.
	var cubierto: bool = escudo != null and is_instance_valid(escudo) and escudo.avanza_cubierto()
	if cubierto:
		_huida = 0.0
	if not cubierto and _huir_del_fuego(delta, vel):
		_ruido_t = 0.0
		return                                     # 21/11: el miedo al fuego manda sobre perseguir y patrullar (no sobre el cebo)
	if _jefe_elem != null and (_jefe_elem.en_marcha() or (estado == "persigue" and objetivo != null)) and _jefe_elem.ia(delta, vel):
		return                                     # 1/12 (jefe): va a la charca a beber (ElementalJefe); manda sobre perseguir aunque de camino la jugadora quede lejos
	var ve: bool = _ve(RADIO_DETECCION if objetivo == null else RADIO_SOLTAR)
	if ve:
		_ruido_t = 0.0
	elif objetivo == null and _ruido_t > 0.0:
		_investigar_impacto(delta, vel)
		return
	if ve:
		if objetivo == null and _sigilo != null and _sigilo.oculto():
			PlayLog.event("goblin_ve_al_jugador", {"distancia": snappedf(position.distance_to(jugador.position), 0.1), "oculto": true})   # 1/12: acecha sin delatarse
		elif objetivo == null:
			flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0), "!", Color(1, 0.85, 0.2))
			if es_goblin and not elemental and mundo.has_node("AudicionSala"):
				mundo.get_node("AudicionSala").avisar(self, jugador.position)
			if not elemental:
				Sfx3D.play(self, snd_alerta)        # el «!» sobre la cabeza, también al oído
			PlayLog.event("goblin_ve_al_jugador", {"distancia": snappedf(position.distance_to(jugador.position), 0.1)})
		objetivo = jugador
		vista_perdida = 0.0
		ultima_pos = jugador.position
		estado = "persigue"
	elif objetivo != null:
		vista_perdida += delta
		var lejos: bool = jugador != null and _dist(jugador.position) > (RADIO_SOLTAR_ACOSO if acosa else RADIO_SOLTAR)
		if (vista_perdida > TIEMPO_PERDER and investiga <= 0.0) or lejos:
			objetivo = null
			estado = "vuelve"
			PlayLog.event("goblin_se_rinde")
		else:
			estado = "busca"

	if estado == "oye":
		oido_s -= delta
		if oido_s <= 0.0:
			estado = "vuelve"                           # RF03: no encontró nada donde sonó; a su sitio

	match estado:
		"persigue", "busca", "oye":
			if arquero and estado == "persigue":
				_ia_arquero(delta, vel)
				return
			if _cv2 != null and estado == "persigue":
				_cv2.ia(delta, vel)             # 6/11: el canouro acecha en círculo, embiste, muerde y huye (CanouroV2)
				return
			var meta: Vector3 = jugador.position if estado == "persigue" else (pista_oido if estado == "oye" else ultima_pos)
			var d: Vector3 = meta - position
			d.y = 0.0
			if d.length() > 0.05:
				mirada = d.normalized()
			if _jefe_elem != null and estado == "persigue" and _jefe_elem.puede_aspirar(d.length()):
				_jefe_elem.iniciar_aliento()
				return
			if _jefe_elem != null and estado == "persigue" and _jefe_elem.puede_barrer(d.length()):
				_jefe_elem.iniciar_barrido()
				return
			if elemental and estado == "persigue" and _quiere_conjurar(d.length()):
				moviendo = 0
				_conjurar()
				return
			if _salto != null and estado == "persigue" and _salto.intentar(d.length()):
				return                             # 5/12: el loberno se agazapa para saltar (a 2,5-6 u, línea libre, con ficha de ataque)
			if _embestida != null and not cubierto and estado == "persigue" and d.length() >= GoblinEmbestida.EMB_MIN and _embestida.intentar(d.length()):
				return                             # 27/12/2026: se le escapa: el guerrero embiste
			var rango: float = _rango_ataque()
			# Histéresis: se entra en rango a `rango` y se sale a rango*1,2, para no alternar clips en el borde.
			if estado != "persigue":
				_en_rango = false
			elif d.length() <= rango:
				_en_rango = true
			elif d.length() > rango * HISTERESIS_RANGO:
				_en_rango = false
			if _marcha != null and _marcha.retirada > 0.0:
				_en_rango = false                  # la hiena se retira tras morder: no espera pegada al jugador
			if estado == "persigue" and _en_rango and not (_rodea_muros() and lanz.muro_entre(position, meta)):
				moviendo = 0
				_atacar(delta)
			elif _jefe_elem != null and _jefe_elem.anclado():
				moviendo = 0
				_carga = 0.0
				_jefe_elem._parar_pesado()
			elif d.length() > 0.3:
				_carga = 0.0
				moviendo = 2 if vel > 0.8 and not elemental else 1       # el elemental anda siempre (enfurecido, 0,91 pasaría el umbral y pondría el clip de correr, que no tiene)
				_v_avance = v_base("run") * vel
				if cubierto:
					_v_avance = escudo.v_cubierto() * vel     # 28/12: detrás del escudo, al paso natural de su `run`
				elif estado == "persigue" and pj != null and pj.id == "goblin_warrior_chibi" and not GUERRERO_CORRE and not va_corriendo:
					_v_avance = v_base("walk02") * vel # aproximación andando elegida en la revisión; ritmo físico del nuevo clip
				var dir_p: Vector3 = _dir_hacia(meta, delta)
				if dir_p == Vector3.ZERO:
					moviendo = 0                       # 21/11: esperando a que el fuego deje paso
				var atras: bool = false
				_modo_marcha = ""
				if _marcha != null and estado == "persigue":
					# 4/11 · conducta del animal por datos (MarchaCuadrupedo3D.PERFILES): acecho del lobo; zigzag, parada, retroceso y arrancada de la hiena
					var cond: Dictionary = _marcha.conducta(d.length(), dir_p, delta)
					dir_p = cond["dir"]
					_v_avance *= float(cond["v"])
					moviendo = int(cond["moviendo"]) if vel > 0.8 or int(cond["moviendo"]) == 0 else 1
					_modo_marcha = String(cond["modo"])
					atras = bool(cond["atras"])
				var paso_p: Vector3 = dir_p * _v_avance * delta
				if _marcha != null:
					paso_p = _marcha.paso_suave(paso_p, delta, atras)
				var antes_p: Vector3 = position
				_mover_paso(paso_p, false, true)
				_medir_atasco(antes_p, paso_p, delta)
			else:
				moviendo = 0
		"vuelve":
			_carga = 0.0
			var h: Vector3 = casa - position
			h.y = 0.0
			if h.length() < 0.25:
				estado = "patrulla"
				moviendo = 0
			else:
				mirada = h.normalized()
				moviendo = 1
				_v_avance = v_base("walk") * (1.0 if es_goblin else 1.5) * vel
				if va_corriendo:
					moviendo = 2
					_v_avance = v_base("run") * vel
				_modo_marcha = ""
				var paso_v: Vector3 = _dir_hacia(casa, delta) * _v_avance * delta
				if _marcha != null:
					paso_v = _marcha.paso_suave(paso_v, delta)
				var antes_v: Vector3 = position
				if not _mover_paso(paso_v, false, true):
					if _forzar_ruta <= 0.0:
						_forzar_ruta = ATASCO_RUTA_S      # 21/11: antes de rendirse y patrullar donde esté, lo intenta por la ruta
					else:
						estado = "patrulla"
				else:
					_medir_atasco(antes_v, paso_v, delta)
		_:
			_patrullar(delta, vel)

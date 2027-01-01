class_name Jugador3D
extends "res://jugador/jugador/jugador_animacion.gd"

## ---------------------------------------------------------------------------------------------------------------------
## ESTRUCTURA DEL ARCHIVO (27/12/2026): este script se partió en una cadena de herencia (tools/trocear_gd.py), sin cambiar nada de lo que hace.
## Cada capa extiende la anterior; este archivo es la última: conserva el montaje (`montar`), el bucle del nodo (`_process`, `_unhandled_input`)
## y es el que se usa (`class_name Jugador3D`).
##   jugador/jugador/jugador_datos.gd   datos: constantes, ajustes en static var, señales, variables y preloads, con el factor de atuendo.
##   jugador/jugador/jugador_efectos.gd   lo que se ve y se oye: destellos y parpadeo del golpe, sonido de beber, pisadas, río, oyente y HUD.
##   jugador/jugador/jugador_colisiones.gd   colisiones y altura: casilla y nivel, choque contra paredes, gravedad, salto, caídas, plataformas, pilares y nado.
##   jugador/jugador/jugador_entorno.gd   veneno y estados de zona: pilas, lavado, defensa e inmunidades, protecciones, aguante (calor/frío) y vendaval.
##   jugador/jugador/jugador_dano.gd   vida y daño: estados de personaje, antídotos, raíces, golpes recibidos, empujes, curar, muerte y reaparición.
##   jugador/jugador/jugador_lanzar.gd   lanzamiento de hechizos y sus bloqueos: si puede lanzar, apuntar, clip de lanzar y cast point, haz sostenido, cola cancelable y cierre del libro.
##   jugador/jugador/jugador_acciones.gd   acciones del cuerpo: voltereta y esquiva, golpe cuerpo a cuerpo, pociones, lanzables, gestos y fase de la acción.
##   jugador/jugador/jugador_movimiento.gd   desplazamiento: rampa andar/correr, giro de cámara, hielo, empujar bloques y giro o curva del cuerpo al arrancar o dar la vuelta.
##   jugador/jugador/jugador_animacion.gd   animación de cada fotograma: reacciones, salto y aterrizaje, clips de marcha y cadencia del andar.
## OJO: `get_script_constant_map()`, `get_script_method_list()` y `source_code` de ESTE script solo devuelven lo suyo, no lo heredado:
## usa `ConstantesGuion.de(script)` / `ConstantesGuion.fuente(script)` (nucleo/constantes_guion.gd), que recorren toda la cadena.
## ---------------------------------------------------------------------------------------------------------------------

## EL JUGADOR DEL TEST 3 (4.3 jugador mínimo, 4.4 altura, 4.4b agua). Dueño: Juego.
##
## No es un modelo nuevo: gobierna al `Pj3D` que PruebaTest2 ya crea (`_jugador`) y le quita el control. Ese nodo sigue
## siendo del Pipeline (el modelo, la escala, la luz); aquí vive lo que el Juego decide: moverse por NIVELES de casilla,
## saltar, nadar, la vida, la muerte y el modo apuntar. Su `position` es la de los pies y se copia a `pj` cada fotograma;
## si algo externo mueve `pj.position` (PruebaTest2.ir_a) se adopta la nueva posición.
##
## Lo monta una sola línea al final de PruebaTest2._ready():   Jugador3D.montar(self)
## (y PruebaTest2 deja de mover al jugador con `externo = true`: ver el diario del 6/10).
##
## ALTURA (4.4). Un nivel = ALTO_NIVEL (un bloque). Se sube a una casilla un nivel más alta SALTANDO; no se puede
## estar a más de MAX_NIVELES_SUBIBLES niveles. Caer no hace daño. Lo que dice cuántos niveles tiene cada casilla es
## Terreno3D.alturas (tierra apilada, columnas de barrera + levitación, cornisas del nivel).
##
## AGUA (4.4b). Si el suelo bajo los pies pasa a ser agua (se derrite el hielo, o se pisa agua) el jugador cae y pasa a
## `nadando`: velocidad x0,4, sin lanzar ni saltar, clip swim_forward (si el modelo no lo tiene, walk), sin daño. Sale
## al tocar una casilla de suelo llano.

## Lo monta todo: Lanzador3D, Jugador3D, los goblins con Combate3D, las mediciones y la vida en pantalla.
## Devuelve null si el mundo no tiene jugador.
static func montar(p_mundo: Node3D) -> Jugador3D:
	var modelo: Pj3D = p_mundo.get("_jugador")
	if modelo == null:
		push_warning("Jugador3D.montar: el mundo no tiene jugador (_jugador)")
		return null
	Lanzador3D.configurar(p_mundo)
	var j := Jugador3D.new()
	j.name = "Jugador3D"
	j.mundo = p_mundo
	j.pj = modelo
	modelo.activar_casteo_libro()               # 9/12: la jugadora lanza con el libro (CasteoLibro3D; se apaga con CasteoLibro3D.en_juego)
	j.position = modelo.position
	j.puntos_inicio = modelo.position
	j._ultima = modelo.position
	var k: Dictionary = ConstantesGuion.de(p_mundo.get_script())
	j._vel_andar = float(k.get("VEL_ANDAR", 1.6))
	# 15/12/2026 (Pablo: «ralentiza al personaje acorde»): el clip de andar de la jugadora va más lento (Pj3D.RITMO_ANDAR_INT) y ella avanza lo mismo
	# de menos, para que los pies no patinen: 1,6 × 0,70 = 1,12 u/s. Correr no cambia.
	if modelo.id == "jugadora_intermedia":
		j._vel_andar *= Pj3D.RITMO_ANDAR_INT
	j._vel_correr = float(k.get("VEL_CORRER", 3.0))
	j.vida = Estado.i().vida_max
	p_mundo.add_child(j)
	p_mundo.set("externo", true)
	var guardia_t := GuardiaTiempo.new()        # 13/11: tope a la cámara lenta que se queda puesta (ver guardia_tiempo.gd)
	guardia_t.name = "GuardiaTiempo"
	p_mundo.add_child(guardia_t)
	var ez: EstadoZona3D = p_mundo.get_node_or_null("EstadoZona3D") as EstadoZona3D
	if ez == null:
		ez = EstadoZona3D.montar(p_mundo)      # F4: los estados de zona del mapa (`; zona … estado=calor`)
	ez.jugador = j

	var l := Lanzador3D.new()
	l.name = "Lanzador3D"
	l.mundo = p_mundo
	l.fx = p_mundo.get("_fx")
	l.jugador = j
	l.tinta = j.tinta
	l.camara = p_mundo.get("_camara")
	j.lanz = l
	var grimorio_antes: int = Equipo3D.nivel_grimorio
	p_mundo.add_child(l)
	if Equipo3D.nivel_grimorio != grimorio_antes:
		modelo.reequipar()      # 30/11: el kit decide el nivel del grimorio (`Lanzador3D.PROGRESIONES[…]["grimorio"]`) y el modelo se equipó antes de saberlo
	l.construir_interfaz()
	if l.fx != null:
		# H4: el impacto pasa por el Lanzador, que descarta agua/hielo sobre casillas elevadas y luego llama a
		# PruebaTest2._al_impactar y a su propio al_impactar (el orden de siempre). Se sustituye la conexion del mundo.
		var directo := Callable(p_mundo, "_al_impactar")
		if l.fx.impacto.is_connected(directo):
			l.fx.impacto.disconnect(directo)
			l.fx.impacto.connect(l.impacto_filtrado)
		else:
			l.fx.impacto.connect(l.al_impactar)     # el mundo no la habia conectado: no se duplica nada

	# Los objetos del Pipeline (Reactivo3D) nacen sin capa (layer 0) hasta que existe el Lanzador: se les da CAPA_REACTIVO.
	for n in p_mundo.get_tree().get_nodes_in_group("reactivo3d"):
		if n is CollisionObject3D:
			(n as CollisionObject3D).collision_layer |= Lanzador3D.CAPA_REACTIVO
	Lanzador3D.colocar_barreras(p_mundo)
	Terreno3D.calcular_huellas(p_mundo)
	PlayLog.nueva_partida()
	PlayLog3D.montar(p_mundo, l)
	if DisplayServer.get_name() != "headless":
		BotinObjeto3D.precargar()                  # 31/12: las piezas de botín pesan; se leen en segundo plano para que la primera que caiga no pare el juego
	for g in (p_mundo.get("_goblins") as Array):
		if (g as Pj3D).id == Gatopedro3D.ID_MODELO:
			Gatopedro3D.equipar_gatopedro(g as Pj3D, p_mundo, j, l)      # el lince enemigo huye en vez de atacar
		else:
			Escudo3D.de_serie(Combate3D.equipar(g as Pj3D, p_mundo, j, l))      # 30/12: los guerreros del mapa nacen con escudo (`Escudo3D.GUERREROS_SIEMPRE`)
	# C2 (28/10): las reacciones de combo contra enemigos devuelven tinta (`TintaReaccion`, cuelga del Mundo3D de la maqueta)
	TintaReaccion.conectar(p_mundo.get("_mundo") as Mundo3D, j.tinta)
	Estadisticas.conectar(p_mundo.get("_mundo") as Mundo3D, j, l)      # tercera tanda A3: enemigos, hechizos, daño, oro, muertes y cofres
	Partida.vigilar_misiones()                                          # tercera tanda A2: completar una misión autoguarda
	j.carga = CargarObjeto3D.montar(j)
	j._construir_hud()
	j.pantalla_muerte = PantallaMuerte.new()
	j.pantalla_muerte.name = "PantallaMuerte"
	p_mundo.add_child(j.pantalla_muerte)
	return j


## =====================================================================================================
##  Lo que pregunta Lanzador3D
## =====================================================================================================

func _process(delta: float) -> void:
	if mundo == null or pj == null or not is_instance_valid(pj):
		return
	if _director == null or not is_instance_valid(_director):
		_director = Sensacion3D.director(self)      # gamefeel lote 3: flechas de avisos fuera de pantalla y música de combate
	# C4: en el tiempo bruja el mundo va a 0,3 y ella a su paso: su reloj y su animación se dividen por la escala.
	TiempoBruja.actualizar(lanz, delta)
	var comp: float = TiempoBruja.compensacion()
	delta *= comp
	if _t_hitstop > 0.0:
		# Gamefeel: congelada un instante (su golpe ha conectado, o le han dado): ni se mueve ni se anima.
		_t_hitstop = maxf(0.0, _t_hitstop - delta)
		pj.set_vel_tiempo(0.0)
		_entrada_en_hitstop()
		return
	pj.set_vel_tiempo(comp)
	if pj.position.distance_to(_ultima) > 0.05:
		position = pj.position              # lo han movido desde fuera (ir_a)
		vy = 0.0
	_t_lanzar = maxf(0.0, _t_lanzar - delta)
	if _lanzando and _t_lanzar <= 0.0:
		_lanzando = false
		_lanzar_sostenido = false
		_cerrar_libro_cast()                # quita las motas, cierra el libro (clac + polvo de tinta) y vuelve a idle
	_avanzar_cola(delta)
	if _roll_acelerado and _t_roll <= 0.0:
		_roll_acelerado = false
		if lanz == null or not lanz.modo_lanzar:      # (si la cortó apuntar en el tiempo bruja, la velocidad ya la manda `apuntar_lanzar`)
			pj.set_velocidad_animacion(1.0)     # 6/12: la voltereta acabó (o la cortaron): el clip vuelve a su velocidad
	_t_golpe = maxf(0.0, _t_golpe - delta)
	_t_inv = maxf(0.0, _t_inv - delta)
	_t_enraizada = maxf(0.0, _t_enraizada - delta)
	if (_veneno_t > 0.0 or not _pilas_veneno.is_empty()) and (nadando or (LAVA_PISAR_MOJADO and (esta_mojada() or pisa_agua()))):
		lavar_veneno()                  # 2/12: el agua lava el veneno (solo se consulta si hay veneno: coste nulo el resto del tiempo)
	if _veneno_t > 0.0 and not muerto:
		_veneno_t -= delta
		_veneno_tick -= delta
		if _veneno_tick <= 0.0:
			_veneno_tick = TICK_VENENO
			vida = _vida_tras_veneno(_veneno_dps * TICK_VENENO)      # 6/11: no mata (VENENO_PUEDE_MATAR)
			Combate3D.flotante(mundo, position + Vector3(0, 1.6, 0), str(int(ceil(_veneno_dps * TICK_VENENO))), Color(0.55, 0.9, 0.35), 0.8)
			vida_cambiada.emit(vida, Estado.i().vida_max)
			if vida <= 0.0:
				_morir()
	_veneno_pilas_paso(delta)
	_estados_paso(delta)
	var zona: Array = Mundo3D.estado_zona(Terreno3D.celda_de(position))        # F4: calor, frío, vendaval... (casi siempre [])
	_actualizar_aguante(delta, zona)
	if not zona.is_empty():
		_veneno_de_zona(zona)
	_t_sin_combate += delta
	tinta.actualizar(delta, _t_sin_combate < TINTA_COMBATE)
	# F7: cambia de pigmento (comando de prueba hasta que haya recetas y mochila de pigmentos). F8 no: es "detener" en el editor de Godot.
	var f7: bool = Input.is_key_pressed(KEY_F7) and not Input.is_key_pressed(KEY_ALT) and Repertoire.teclas_de_prueba()      # 7/12 (MS-75): no en los kits de demo. 26/12: Alt+F7 es el pulido del Canouro
	if f7 and not _f7_previa:
		tinta.siguiente_pigmento()
		if lanz != null:
			lanz.avisar("Pigmento: %s" % tinta.nombre_pigmento(), tinta.color())
	_f7_previa = f7
	_roll_cd = maxf(0.0, _roll_cd - delta)
	_pegar_cd = maxf(0.0, _pegar_cd - delta)
	if _t_pegar > 0.0:
		_t_pegar = maxf(0.0, _t_pegar - delta)
		if not _pegar_hecho and (_t_pegar <= GolpeCuerpo.DUR - _pegar_retardo or _t_pegar <= 0.0):
			_impactar_golpe()
		if _t_pegar <= 0.0:
			pj.animacion_actual = ""              # el golpe acabó: el siguiente `_animar` vuelve a idle / andar
	if _t_beber > 0.0:
		_t_beber = maxf(0.0, _t_beber - delta)
		if _t_beber <= 0.0:
			_terminar_beber()
	if _t_gesto > 0.0:
		_t_gesto = maxf(0.0, _t_gesto - delta)
		if _t_gesto <= 0.0:
			pj.animacion_actual = ""              # el gesto acabó: el siguiente `_animar` vuelve a idle / andar
	if _t_roll > 0.0:
		_t_roll = maxf(0.0, _t_roll - delta)
	if guardia == null:
		guardia = Guardia.new(self)
	guardia.paso(delta)                         # 5/12: sube y baja la guardia, gasta y recupera el aguante, cuenta el aturdimiento

	if muerto:
		_t_muerte -= delta
		empujando = false
		_acoplada = false
		if _t_muerte <= 0.0:
			reaparecer()
		_sincronizar()
		_actualizar_hud()
		return

	var entrada := Vector2.ZERO
	var libre: bool = not bloqueado and mundo.get("_velo") == null and not get_tree().paused \
			and not (lanz != null and lanz.libro_abierto())     # con el libro abierto el tiempo corre, pero tú estás escribiendo
	if libre:
		if Input.is_action_pressed("mover_izquierda"):
			entrada.x -= 1.0
		if Input.is_action_pressed("mover_derecha"):
			entrada.x += 1.0
		if Input.is_action_pressed("mover_adelante"):
			entrada.y -= 1.0
		if Input.is_action_pressed("mover_atras"):
			entrada.y += 1.0
	if puede_cancelar_cast() and entrada.length() >= UMBRAL_ENTRADA_CANCELAR:
		cortar_lanzar("movimiento")         # 6/12 + 9/12: con el hechizo ya fuera, andar corta el remate del gesto y cierra el libro
	var sin_guardia: bool = not guardia_alzada() and not esta_aturdida()       # 5/12: con la guardia alta o aturdida no se corre ni se salta
	var correr: bool = libre and sin_guardia and not apuntando_rapido and not lleva_carga() and Input.is_action_pressed("correr")     # A1: apuntando de pie-andando no se corre ni se salta
	var salto: bool = libre and sin_guardia and not apuntando_rapido and not lleva_carga() and salto_activo and _t_enraizada <= 0.0 and Input.is_action_pressed("saltar")
	# Las teclas son de PANTALLA: W = «hacia arriba» como la ve el jugador, sea cual sea el giro de la cámara (Q/E, de 90° en 90°).
	# Se gira el vector de entrada lo mismo que la cámara; así la tecla que lleva hacia donde mira el personaje en pantalla
	# sigue siendo la misma al girarla. Mismo cálculo que el mover propio de la maqueta (PruebaTest2._process): la voltereta,
	# la mirada y la animación parten de este `mov` ya girado, así que ahí no hay que tocar nada.
	var mov := Vector3(entrada.x, 0.0, entrada.y).normalized().rotated(Vector3.UP, deg_to_rad(_giro_camara()))
	_gestionar_acciones(libre, mov)
	if _t_golpe > 0.0 or _t_beber > 0.0 or _lanzando or _t_gesto > 0.0 or _t_pegar > 0.0 or (carga != null and carga.quieta()):
		mov = Vector3.ZERO           # el golpe te frena; beber, el clip de lanzar (6.2b), los gestos (agacharse...) y coger o lanzar algo te dejan quieto hasta que acaban
	if _t_enraizada > 0.0:
		mov = Vector3.ZERO           # 6/11: las raíces del elemental te sujetan los pies (puedes lanzar, no andar)
	if esta_aturdida() or SomnolenciaMid.duerme(self):
		mov = Vector3.ZERO           # 5/12: guardia rota: aturdida, sin moverse (27/12: o dormida por el goteo)
	var vel: float = _rampa_velocidad(correr and mov != Vector3.ZERO, delta) * (MULT_NADO if nadando else 1.0) * mult_velocidad_estado()
	_actualizar_corre_real(mov != Vector3.ZERO)
	if carga != null:
		vel *= carga.mult_vel()           # cargando: ×0,7 (CargarObjeto3D.COGIBLES)
	if guardia != null:
		vel *= guardia.mult_vel()         # 5/12: con la guardia levantada anda a Guardia.VEL_MULT (×0,45)
	var objetivo: Vector3 = _curva_dir(mov) * vel * _freno_giro(mov)
	var en_hielo: bool = not nadando and _t_roll <= 0.0 and Terreno3D.sobre_hielo(position)
	corriendo = correr and mov != Vector3.ZERO
	if en_hielo:
		_vel_hielo = Jugador3D.velocidad_hielo(_vel_hielo, objetivo, delta)
		vel_suelo = _vel_hielo
	else:
		# Gamefeel lote 4: andar arranca y frena en un suspiro (ACEL_SUELO / FRENO_SUELO); con la sensación apagada es `objetivo` tal cual, como siempre.
		vel_suelo = Sensacion3D.velocidad_suelo(vel_suelo, objetivo, delta) if (en_suelo and not nadando and _t_roll <= 0.0 and not _acoplada) else objetivo
		_vel_hielo = vel_suelo                   # al salir del hielo vuelve lo normal (y al entrar conserva lo que llevabas)
	var paso: Vector3 = (_vel_hielo if en_hielo else vel_suelo) * delta + _empuje * delta
	if not zona.is_empty():
		paso += _viento_paso(delta, zona)          # F4: el vendaval te empuja (salvo tras un muro)
	if _t_enraizada > 0.0:
		paso = Vector3.ZERO                        # 6/11: enraizada ni siquiera el viento o un empujón te mueven
		vel_suelo = Vector3.ZERO
		_vel_hielo = Vector3.ZERO
	if _t_roll > 0.0:
		mov = Vector3.ZERO
		paso = _roll_dir * _roll_vel * delta       # voltereta: sustituye al andar
	var acoplada: bool = _gestionar_empuje(delta, mov)
	if acoplada:
		paso = Vector3.ZERO                       # la posición la marca el bloque (ya puesta): no se anda
		mov = Vector3(float(_dir_empuje.x), 0.0, float(_dir_empuje.y))      # solo para mirar y animar hacia donde empuja
	_empuje = _empuje.lerp(Vector3.ZERO, clampf(7.0 * delta, 0.0, 1.0))
	var recorrido_pie := 0.0
	var avance_pie := Vector3.ZERO
	if paso.length() > 0.0001:
		var antes: Vector3 = position
		_mover_con_choque(paso)
		if mov != Vector3.ZERO and not acoplada:
			avance_pie = position - antes
			avance_pie.y = 0.0
			recorrido_pie = avance_pie.length()
		if _t_roll > 0.0 and position.distance_to(antes) < 0.0001:
			_t_roll = 0.0                           # choca con algo: la voltereta se acaba ahí
		if en_hielo and position.distance_to(antes) < paso.length() * 0.25:
			_empujar_bloque_al_resbalar(_vel_hielo)   # 13/11: si es un bloque de hielo y chocó de frente, lo empuja
			_vel_hielo = Vector3.ZERO               # choca contra algo: se para (si no, seguiría empujando la pared)
	if mov == Vector3.ZERO and pj != null:
		pj.inclinar(0.0)
	if mov != Vector3.ZERO:
		if not apuntando_rapido:                       # A1: apuntando, la mirada la manda el Lanzador (hacia el ratón), no el rumbo
			_mirada = mov                                  # la dirección lógica (voltereta, golpe, lanzar) es la del rumbo, al instante; lo que gira suave es el modelo
			_rumbo_antes = pj.rumbo()
			# 15/12: en la media vuelta el giro lo lleva el clip, también en el fotograma en que va a empezar (si no, el cuerpo daría un paso de giro por el
			# lado corto y el clip lo desharía por el suyo: un vaivén).
			if _curva:
				pj.girar_hacia(mov, delta, CURVA_GIRO_CORRER if corre_real else CURVA_GIRO_ANDAR)
			elif _marcha_va_a_pivotar(mov) != "":
				pass                                       # el giro lo lleva el clip de giro en parado, desde este fotograma
			elif not ((_marcha_tipo.begins_with("vuelta") and _marcha_n == _n_animar) or _marcha_va_a_girar(mov)):
				pj.girar_hacia(mov, delta * (HIELO_GIRO if en_hielo else 1.0), VEL_GIRO_CORRER if corre_real else VEL_GIRO_ANDAR)
		_inclinar_en_curva(delta)
		if mundo.has_method("marcar_pisado") and not nadando:
			mundo.call("marcar_pisado", Terreno3D.celda_de(position), Caminar3D.PISADO_CORRER if (corriendo and Sensacion3D.ACTIVA) else Caminar3D.PISADO_ANDAR)    # gamefeel W2: más marcado al correr

	_vertical(delta, salto)
	_actualizar_apoyos(recorrido_pie, corre_real)
	_animar(mov, corre_real, avance_pie, delta)
	# Anclar la entrada antes del siguiente avance. Si el primer tick cruza
	# una marca al pasar de andar a correr, también le corresponde una pisada.
	if pasos_por_fase and pj._arbol != null and apoyos.serie != pj._arbol.reproduccion and apoyos.preparar(pj):
		var a := pj._arbol
		if a.estado_real() == a.estado and a.largo() > 0.0:
			apoyos.anterior = a.posicion() / a.largo()
	Caminar3D.actualizar(self, mov != Vector3.ZERO, delta)     # 2/11 (gamefeel W1-W5): cuerpo, cámara, rastro de la hierba, agua, hojas y pájaros
	_actualizar_sonido(delta)
	_sincronizar()
	_actualizar_hud()

## Beber una poción (la usa `Consumibles` cuando Q tiene la poción equipada). Devuelve si empezó a beber.
## 10/11 (docs/PROPUESTA_CONSUMIBLES.md §2): la G (acción `lanzar_objeto`) lanza el lanzable elegido de la rueda (`Estado.lanzable_elegido`) hacia el punto del
## suelo bajo el ratón (`Lanzador3D.punto_en_suelo`; sin lanzador, 4 u hacia donde mira). Se marca como atendida para que no llegue a las teclas de depuración de
## la maqueta (allí la G enseña u oculta la hierba). La rueda que se abre con Alt es del Pipeline; hasta entonces se elige con `Estado.elegir_hueco`.
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo and ev.is_action("lanzar_objeto"):
		get_viewport().set_input_as_handled()
		lanzar_objeto()

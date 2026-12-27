# ElementalJefe, capa 6 de 10: presentación: rótulo y barra, modos de espera (hundido, dormido, sentado) y los seq_* de SecuenciaJefe.
extends "res://enemigos/elemental/elemental_despertar.gd"

func _actualizar_presentacion() -> void:
	var p: PresentacionJefe = presentacion
	if p == null or not is_instance_valid(p):
		return
	if secuencia != null:
		# 1/12 (Pablo): con secuencia, el rótulo y la cámara los manda SecuenciaJefe (`seq_*`); aquí solo la vida y la barra (visible desde que se abre el combate hasta que muere).
		p.fijar_vida(_fraccion())
		var ver_s: bool = _abierta and not _c.muerto
		if ver_s and not p.barra_visible:
			p.mostrar_barra()
		elif not ver_s and p.barra_visible:
			p.ocultar_barra()
		return
	if not _presentado and _c.objetivo != null:
		_presentado = true
		titulos_mostrados += 1
		_titulo_en_curso = true
		p.titulo_terminado.connect(_al_acabar_titulo)
		p.mostrar_titulo()
		PlayLog.event("elemental_jefe_presentacion", {"epiteto": EPITETO})
	p.fijar_vida(_fraccion())
	if _presentado and not _titulo_en_curso:
		var ver: bool = not _c.muerto and (_c.objetivo != null or _c._barra_t > 0.0)
		if ver and not p.barra_visible:
			p.mostrar_barra()
		elif not ver and p.barra_visible:
			p.ocultar_barra()

func _al_acabar_titulo() -> void:
	_titulo_en_curso = false


# ---------------------------------------------------------------------------------------------------------------------
#  1b · Secuencia de presentación (1/12, Pablo: «inspirada en Zelda»). OPT-IN: la pieza `elemental_jefe ... secuencia=si`.
#  El DIRECTOR genérico es SecuenciaJefe (disparo por fila, cierre de bocas, control, cámara guionizada, rótulo, soltar); aquí vive lo ESPECÍFICO del elemental: estar hundido
#  bajo el suelo con un montículo de vegetación encima, subir (o levantarse con la muerte al revés), girar hacia ella, rotular y abrir el combate con raíces.
# ---------------------------------------------------------------------------------------------------------------------

const MONTICULO_PIEZAS: Array = [["arbusto_frutos", Vector3(0.0, 0.0, 0.0), 2.0, 0.0], ["arbusto_hojas", Vector3(-1.0, 0.0, 0.5), 1.5, 0.9],
		["arbusto_hojas", Vector3(1.0, 0.0, -0.4), 1.6, -0.7], ["raiz_grande", Vector3(0.2, 0.0, 1.0), 1.3, 2.2]]   ## [pieza de PiezaBosque3D, desplazamiento, escala, giro]: el montículo provisional

const HUNDIMIENTO_EXTRA: float = 0.4            ## u por debajo del suelo (además de su altura) a las que espera hundido

const POLVO_APARICION: float = 2.2              ## radio del polvo al salir

const TEMBLOR_APARICION: float = 0.4            ## temblor de cámara al salir (0..1)

var op_secuencia: Dictionary = {}                ## 22/12/2026: las opciones con que se configuró la secuencia (para recrear al jefe con ella, y para el punto de reaparición)

const REAPARECE_CASILLAS: int = 2                ## casillas a las puertas de la arena, hacia fuera, donde reaparece ella

const REAPARECE_MARGEN: float = 2.0              ## u de más sobre el radio que despierta al jefe

var _tw_aparicion: Tween = null

## --- Modo `dormido` (1/12, Pablo) ---
const DORMIDO_GIRO: float = 0.0                 ## ° de giro (eje Y) del modelo tumbado: de qué lado queda la cabeza (ver capturas; ajustable)

const DORMIDO_Y: float = 0.0                    ## u de ajuste vertical del modelo tumbado (si la pose lo deja hundido o flotando)

const DORMIDO_RESPIRA: float = 0.03             ## amplitud de la respiración (fracción de la escala vertical del modelo)

const DORMIDO_T_RESPIRA: float = 2.6            ## s por respiración

const DORMIDO_Z: bool = true                    ## false = sin las «Z» flotando

var _zetas: Array = []                          ## las «Z» vivas (se apagan al despertar)

const DORMIDO_T_Z: float = 1.6                  ## s entre una «Z» y la siguiente

const DORMIDO_Z_ALTO: float = 1.3               ## u sobre su casilla a las que nace cada «Z»

var _escala_base: Vector3 = Vector3.ONE

var _t_resp: float = 0.0

var _t_z: float = 0.0

const T_PRIMERAS_RAICES: float = 1.5            ## s tras abrir el combate hasta sus primeras raíces (antes salían en el mismo fotograma en que ella recuperaba el control)

const T_ALERTA_APERTURA: float = 6.0           ## s tras abrir el combate en los que, si ella sigue lejos, él avanza hacia ella en vez de perderla de vista

## Activa la secuencia de presentación en este jefe (lo llama la pieza de mapa justo tras crearlo; la jugadora ya no ve a la cámara encuadrarlo hasta que la secuencia lo diga).
## `op`: «cierra» (Array de Vector2i: casillas de las bocas a cerrar), «aparicion» («suelo»/«muerte»), «clave» (nombre de la flag de «presentación vista», vacío = «jefes.elemental.presentado»).
func configurar_secuencia(op: Dictionary) -> SecuenciaJefe:
	op_secuencia = op.duplicate(true)            # 22/12/2026: la receta (`Combate3D.receta`) la guarda para recrear al jefe con su secuencia tras morir ella
	_a_camara(false)                             # `nuevo` ya lo apuntó a la cámara: con secuencia no se encuadra hasta abrir el combate
	modo_aparicion = String(op.get("aparicion", "suelo"))
	if modo_aparicion != "muerte" and modo_aparicion != "dormido" and modo_aparicion != "sentado":
		modo_aparicion = "suelo"
	secuencia = SecuenciaJefe.crear(_c, self, op)
	secuencia.disparada.connect(_al_disparar_secuencia)
	secuencia.disparada.connect(_fijar_reaparicion)
	return secuencia

## 22/12/2026: al empezar la presentación, si ella muere reaparece a las puertas de la arena y no en la entrada del nivel (a ~90 u). Es la casilla a REAPARECE_CASILLAS de la primera boca
## de `cierra`, en el lado contrario al jefe (Cueva_Terrafina: boca (70,8), jefe (77,4) → (68,8), suelo, a ~22,6 u de él: fuera de su radio de 16). Si no es suelo, no cambia nada.
func _fijar_reaparicion() -> void:
	var cierra: Array = op_secuencia.get("cierra", []) as Array
	var j: Variant = _c.jugador
	if cierra.is_empty() or not (j is Jugador3D) or not is_instance_valid(j):
		return
	var boca: Vector2i = cierra[0] as Vector2i
	var del_jefe: Vector2i = Terreno3D.celda_de(_c.casa)
	var d: Vector2i = boca - del_jefe
	var paso: Vector2i = Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
	var cel: Vector2i = boca + paso * REAPARECE_CASILLAS
	if not Terreno3D.en_mapa(cel) or Terreno3D.celda_solida(cel, 0):
		return
	var p: Vector3 = Terreno3D.centro_de(cel, Terreno3D.y_pies(cel))
	if Vector2(p.x - _c.casa.x, p.z - _c.casa.z).length() <= maxf(float(op_secuencia.get("radio", 0.0)), Combate3D.RADIO_SOLTAR) + REAPARECE_MARGEN:
		return                                      # dentro de su radio: la pelea empezaría al reaparecer
	(j as Jugador3D).puntos_inicio = p

## (anfitrión) Deja al jefe como espera: quieto, sin barra y, si es la primera vez, hundido bajo el suelo con un montículo en su casilla. `corta` = ya se vio la presentación (de pie).
func seq_preparar(corta: bool) -> void:
	var c: Combate3D = _c
	c.quieto = true
	_abierta = false
	if presentacion != null and is_instance_valid(presentacion):
		presentacion.ocultar_barra()
	if corta or c.pj == null:
		return
	if modo_aparicion == "dormido":
		if _dormir():
			return
		modo_aparicion = "suelo"                     # sin clip `death`: se hunde como siempre
	elif modo_aparicion == "sentado":
		if _sentar():
			return
		modo_aparicion = "suelo"                     # sin los clips de Mixamo: se hunde como siempre
	c.pj.visible = false                        # además de hundido, oculto: nada se asoma por una esquina del suelo
	c.respingo = Vector3(0.0, -(c.altura + HUNDIMIENTO_EXTRA), 0.0)
	c.monitorable = false                        # no recibe golpes mientras duerme
	_monticulo = _crear_monticulo()

## 1/12 (Pablo, «que el elemental esté DORMIDO cerca de la salida»): modo `aparicion=dormido`. Está a la vista, TUMBADO (la última pose del clip `death`, que aquí se ve como dormido porque respira
## y le salen «Z») junto a la salida, quieto, sin barra y sin que la cámara lo encuadre. La pose es el clip `death` AL REVÉS congelado en su primer instante (velocidad de animación 0): así, al
## levantarse, se reproduce el mismo clip invertido desde ahí sin saltos (ver `Pj3D.jugar_invertido`). Sigue siendo golpeable: si ella le PEGA, el golpe NO le quita vida (se le devuelve) y
## despierta a la secuencia (`SecuenciaJefe.despertar`). Devuelve false si no hay clip `death`.
func _dormir() -> bool:
	var c: Combate3D = _c
	c.pj.set_velocidad_animacion(1.0)
	if c.pj.jugar_invertido("death", 1.0) <= 0.0:
		return false
	_durmiendo = true
	_escala_base = c.pj.scale
	_t_z = 0.0
	c.pj.rotation.y = deg_to_rad(DORMIDO_GIRO)
	c.respingo = Vector3(0.0, DORMIDO_Y, 0.0)
	_congelar_pose()
	return true

## Sienta al jefe en su casilla (bucle del clip sentado, una roca baja detrás si la pareja la lleva). false si faltan los clips.
func _sentar() -> bool:
	var c: Combate3D = _c
	var ap: AnimationPlayer = _ap_pj()
	var par: Array = _clips_sentado()
	if ap == null or c.pj.arbol() == null or not ap.has_animation(String(par[0])) or not ap.has_animation(String(par[1])):
		return false
	if GUARDIA:
		_crear_poses()                               # 7/12: antes de sentarlo, para que el bucle sentado ya esté retrasado (SENTADO_ATRAS)
	c.pj.set_velocidad_animacion(1.0, false)
	c.pj.rotation.y = deg_to_rad(SENTADO_GIRO)
	c.pj.arbol().pedir("idle_sentado", String(par[0]), {"bucle": Animation.LOOP_LINEAR, "vel": 1.0, "reiniciar": true})
	c.pj.animacion_actual = "sentado"
	_durmiendo = true
	_sentado = true
	_escala_base = c.pj.scale
	c.respingo = Vector3.ZERO
	c._t_anim = 1.0e9
	if bool(par[2]):
		_roca = PiezaBosque3D.crear(ROCA_PIEZA)
		if _roca != null:
			c.mundo.add_child(_roca)
			var atras: Vector3 = -Vector3(sin(c.pj.rotation.y), 0.0, cos(c.pj.rotation.y)) * ROCA_DETRAS
			_roca.position = Vector3(c.position.x + atras.x, Terreno3D.y_pies(Terreno3D.celda_de(c.position)), c.position.z + atras.z)
			_roca.scale = Vector3.ONE * ROCA_ESCALA
			_roca.rotation.y = deg_to_rad(SENTADO_GIRO) + 0.4
	return true

## (anfitrión) Lo que dura el levantarse en la secuencia: el clip de levantarse de la pareja (tope T_LEVANTARSE_MAX). -1 = que mande SecuenciaJefe.T_APARICION (los demás modos).
func seq_duracion_aparicion() -> float:
	if modo_aparicion != "sentado":
		return -1.0
	if _con_guardia():
		return GUION_T_PRIMER_PLANO              # 6/12: con guion, la aparición acaba cuando la cámara cierra el zoom
	var ap: AnimationPlayer = _ap_pj()
	var par: Array = _clips_sentado()
	if ap == null or not ap.has_animation(String(par[1])):
		return -1.0
	var largo_tramo: float = (float(par[4]) if float(par[4]) > 0.0 else ap.get_animation(String(par[1])).length) - float(par[3])
	return minf(largo_tramo, T_LEVANTARSE_MAX)

func _congelar_pose() -> void:
	var c: Combate3D = _c
	c._t_anim = 1.0e9                            # `_animar` no le pide nada mientras duerme
	c.anim_orden = ""                            # ni un «hit» pendiente
	if not _sentado:
		c.pj.set_velocidad_animacion(0.0)        # clip congelado en su primer instante (tumbado); sentado respira con su propio clip

## Cada fotograma mientras duerme: pose congelada, respiración (escala del modelo), «Z» y el golpe que lo despierta.
func _tick_dormido(delta: float, caida: float) -> void:
	var c: Combate3D = _c
	_congelar_pose()
	_t_resp += delta
	if not _sentado:
		var k: float = 1.0 + DORMIDO_RESPIRA * sin(TAU * _t_resp / DORMIDO_T_RESPIRA)
		c.pj.scale = _escala_base * Vector3(1.0, k, 1.0)
	if DORMIDO_Z and not _sentado:
		_t_z -= delta
		if _t_z <= 0.0:
			_t_z = DORMIDO_T_Z
			_lanzar_z()
	if caida > 0.0 and secuencia != null:
		c.health += caida                        # el golpe no le hace daño: solo lo despierta
		_vida_previa = c.health
		secuencia.despertar()

## Una «Z» que sube y se desvanece sobre su cabeza (Label3D con billboard).
func _lanzar_z() -> void:
	var c: Combate3D = _c
	var l := Label3D.new()
	l.text = "Z"
	l.font_size = 96
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(0.85, 0.92, 1.0, 0.0)
	l.outline_modulate = Color(0.1, 0.12, 0.25, 0.0)
	l.outline_size = 12
	l.no_depth_test = true
	c.mundo.add_child(l)
	var p0: Vector3 = c.position + Vector3(0.0, DORMIDO_Z_ALTO, 0.0) + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
	l.position = p0
	_zetas.append(l)
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "position:y", p0.y + 1.4, 2.2)
	tw.parallel().tween_property(l, "modulate:a", 0.9, 0.5)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.9, 0.5)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(1.3)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.9).set_delay(1.3)
	tw.tween_callback(l.queue_free)

## Deja de estar dormido (se levanta o se reconfigura): escala y animación normales.
func _despertar_pose() -> void:
	if not _durmiendo:
		return
	_durmiendo = false
	_sentado = false
	# Las «Z» que aún flotan se quitan: que no sigan sobre él mientras se levanta (su tween se va con el nodo).
	for z in _zetas:
		if is_instance_valid(z):
			(z as Node).queue_free()
	_zetas.clear()
	var c: Combate3D = _c
	c.pj.scale = _escala_base
	c.pj.set_velocidad_animacion(1.0)
	c._t_anim = 0.0

## (pruebas y herramientas) Vuelve a dejar al jefe esperando en otro modo de aparición (por si el mapa lo trae en otro). Colóquese antes donde se quiera que espere.
func reconfigurar(modo: String) -> void:
	_despertar_pose()
	if _monticulo != null and is_instance_valid(_monticulo):
		_monticulo.queue_free()
	_monticulo = null
	if _roca != null and is_instance_valid(_roca):
		_roca.queue_free()
	_roca = null
	_c.respingo = Vector3.ZERO
	_c.pj.visible = true
	_c.pj.animacion_actual = ""
	modo_aparicion = modo
	seq_preparar(secuencia != null and secuencia.corta)

## El montículo provisional: arbustos y raíces del bosque (PiezaBosque3D) apilados en su casilla. Si faltan las láminas, una enredadera normal viva (vale como provisional).
func _crear_monticulo() -> Node3D:
	var c: Combate3D = _c
	var raiz := Node3D.new()
	raiz.name = "MonticuloJefe"
	c.mundo.add_child(raiz)
	raiz.position = Vector3(c.position.x, Terreno3D.y_pies(Terreno3D.celda_de(c.position)), c.position.z)
	var n: int = 0
	for d in MONTICULO_PIEZAS:
		var m: MeshInstance3D = PiezaBosque3D.crear(String(d[0]))
		if m == null:
			continue
		m.position = d[1]
		m.scale = Vector3.ONE * float(d[2])
		m.rotation.y = float(d[3])
		raiz.add_child(m)
		n += 1
	if n == 0:
		var e := Enredadera3D.new()
		raiz.add_child(e)
		e.preparar(c.mundo.get("_fx") as Vfx3D, 2.0)
		e.brotar()
	return raiz

## (anfitrión) Dónde mira la cámara en el primer plano: el centro del cuerpo del jefe.
func seq_foco_camara() -> Vector3:
	return _c.position + Vector3(0.0, _c.altura * (GUION_FOCO_ALTO if _con_guardia() else 0.55), 0.0)

## (anfitrión) Zoom del primer plano. -1 = el de SecuenciaJefe. Con el guion, más abierto: que se vean pies y puños hasta que acaba la guardia.
func seq_zoom_primer_plano() -> float:
	return GUION_ZOOM_PRIMER_PLANO if _con_guardia() else -1.0

## (anfitrión) Sale del suelo en `dur` s con polvo y temblor; el montículo desaparece a la vez. «suelo»: el modelo sube desde debajo del suelo. «muerte»: el clip `death` al revés.
## EB18 B: el brote acompaña al cierre; los apoyos de peso se sincronizan con la aparición.
func seq_sonido_cierre(fuerte: bool) -> bool:
	Sfx3D.play(_c, "elemental_presentacion_raices", 0.0 if fuerte else -4.0)
	return true

func seq_aparecer(dur: float) -> void:
	var c: Combate3D = _c
	if c.pj == null:
		return
	c.pj.visible = true
	Sensacion3D.polvo(c.mundo, c.position, POLVO_SENTADO if modo_aparicion == "sentado" else POLVO_APARICION)
	Sensacion3D.temblor_cuerpo_grande(c, TEMBLOR_APARICION)
	Sfx3D.play(c, "elemental_presentacion_peso")
	if _tw_aparicion != null and _tw_aparicion.is_valid():
		_tw_aparicion.kill()
	_tw_aparicion = c.create_tween()
	c._t_anim = dur + 0.1                        # que `_animar` no lo pase a idle a mitad de la subida
	if _durmiendo:
		_despertar_pose()
		c._t_anim = dur + 0.1
	if modo_aparicion == "sentado":
		c.respingo = Vector3.ZERO
		c.pj.animacion_actual = ""
		c.pj.set_velocidad_animacion(1.0, false)
		var par: Array = _clips_sentado()
		var ap: AnimationPlayer = _ap_pj()
		if _con_guardia():
			# 6/12: el guion entero (incorporarse, agachado, erguirse, guardia): ver GUION. No pasa por el idle hasta que se abre el combate.
			_tocar_guion()
		else:
			var largo: float = (float(par[4]) if float(par[4]) > 0.0 else ap.get_animation(String(par[1])).length) - float(par[3])
			c.pj.arbol().pedir("idle_incorpora", String(par[1]), {"bucle": Animation.LOOP_NONE, "vel": largo / maxf(dur, 0.1), "mezcla": float(par[5]), "reiniciar": true, "desde": float(par[3]), "hasta": float(par[4])})
			c.pj.animacion_actual = "incorpora"
			# Al acabar el clip se mezcla despacio con el idle de pie (el último fotograma del levantarse no es la pose del idle: sin esto, un tirón).
			_tw_aparicion.tween_callback(func() -> void:
				c.pj.arbol().pedir("idle", "idle", {"mezcla": SENTADO_MEZCLA_IDLE})
				c.pj.animacion_actual = "idle"
				c._t_anim = 0.0).set_delay(dur)
	if modo_aparicion == "muerte" or modo_aparicion == "dormido":
		c.respingo = Vector3.ZERO
		c.pj.animacion_actual = ""
		c.pj.set_velocidad_animacion(1.0)
		if c.pj.jugar_invertido("death", dur) <= 0.0:
			modo_aparicion = "suelo"             # sin clip `death` (o sin árbol): se sube desde el suelo
			c.respingo = Vector3(0.0, -(c.altura + HUNDIMIENTO_EXTRA), 0.0)
	if modo_aparicion == "suelo":
		_tw_aparicion.tween_property(c, "respingo:y", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_tw_aparicion.tween_interval(dur)
	if modo_aparicion != "sentado":
		_tw_aparicion.parallel().tween_callback(func() -> void: Sensacion3D.polvo(c.mundo, c.position, POLVO_APARICION * 0.7)).set_delay(dur * 0.5)
	if _monticulo != null and is_instance_valid(_monticulo):
		var mt: Node3D = _monticulo
		_monticulo = null
		var tm: Tween = mt.create_tween()
		tm.tween_property(mt, "scale", Vector3.ONE * 0.05, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tm.parallel().tween_property(mt, "position:y", mt.position.y - 0.6, dur)
		tm.tween_callback(mt.queue_free)

## (anfitrión) Gira hacia la jugadora (cada fotograma mientras dura el primer plano).
func seq_mirar(delta: float) -> void:
	var c: Combate3D = _c
	if c.jugador == null or not is_instance_valid(c.jugador) or c.pj == null:
		return
	var d: Vector3 = c.jugador.position - c.position
	d.y = 0.0
	if d.length() < 0.01:
		return
	c.mirada = d.normalized()
	c.pj.mirar(c.mirada, delta)

## (anfitrión) El rótulo con los tiempos de la secuencia (entra / se queda / sale, en s). Cuenta como «presentado».
func seq_rotulo(entra: float, dura: float, sale: float) -> void:
	_presentado = true
	titulos_mostrados += 1
	PlayLog.event("elemental_jefe_presentacion", {"epiteto": epiteto, "secuencia": true})
	if presentacion != null and is_instance_valid(presentacion):
		presentacion.mostrar_titulo(entra, dura, sale)

## (anfitrión) Abre el combate: la cámara pasa al encuadre de combate (suave), barra, ya no está quieto y su primera acción es un ataque: las RAÍCES bajo la jugadora (recarga a cero y objetivo
## puesto: `_quiere_raices` las lanza en cuanto toque). `corta`: la versión corta (no se había hundido ni hay primer plano).
func seq_abrir(_corta: bool) -> void:
	var c: Combate3D = _c
	_abierta = true
	if _tw_guardia != null and _tw_guardia.is_valid():
		_tw_guardia.kill()                       # si aún estaba abriendo la guardia, el combate manda
	c.monitorable = true
	c.quieto = false
	c._t_anim = 0.0
	if c.pj != null:
		c.pj.animacion_actual = ""
		c.pj.visible = true
	c.respingo = Vector3.ZERO
	if c.jugador != null and is_instance_valid(c.jugador):
		c.objetivo = c.jugador
		c.estado = "persigue"
		c.vista_perdida = 0.0
		c.ultima_pos = c.jugador.position
	c._cd_raices = T_PRIMERAS_RAICES             # su primera acción: las raíces (con su aviso), pero no en el mismo instante en que ella recupera el control
	_t_alerta = T_ALERTA_APERTURA
	_a_camara(true)
	if secuencia != null and secuencia.frontera != null:
		_margen_entrada = 1.0
		_encuadrar_frontera = true
		c._t_anim = _margen_entrada
		return
	if is_instance_valid(c.jugador) and c._dist(c.jugador.position) > Combate3D.ELEM_CONJURO_MAX:
		var frente: Vector3 = c.jugador.position - c.position
		frente.y = 0.0
		c.mirada = frente.normalized()
		c.pj.mirar(c.mirada, 1.0)
		c._conjurar()
		c._cd_raices = maxf(c._cd_raices, c._t_conjuro + 0.6)


# ---------------------------------------------------------------------------------------------------------------------
#  2 · Fases
# ---------------------------------------------------------------------------------------------------------------------

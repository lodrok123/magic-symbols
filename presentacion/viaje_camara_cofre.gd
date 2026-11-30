extends Node
## 30/11/2026 · LA CÁMARA VA AL COFRE QUE APARECE (petición de Pablo; referencia: Link's Awakening, remake 2019).
##
## Cuando algo hace aparecer un cofre FUERA del centro de la pantalla, la cámara se DESLIZA hasta él (solo TRASLACIÓN del punto que mira: el ángulo, la inclinación y el zoom no se
## tocan, regla firme de Pablo: los cambios de vista le marean), el cofre hace su efecto de aparición cuando ya ha llegado, la cámara se queda un momento y vuelve sola con la jugadora.
## Mientras dura, el MUNDO está parado (`SceneTree.paused`, la misma pausa real que usan los menús y la muerte): ella no anda ni lanza ni recibe daño, y los enemigos, sus flechas y los
## hechizos en vuelo quedan quietos. Antes de pararlo espera (máx. `T_ESPERA_MAX`) a que acaben el hitstop y el zoom de «sala despejada», para no congelar la cámara a medio zoom.
##
## UN SOLO PUNTO COMÚN: `ViajeCamaraCofre.aparecer_con_aviso(mundo, cofre, efecto)`. Quien hace aparecer un cofre le pasa lo que quería hacer (`efecto`: el pop de Cofre3D, el logro, la
## columna de luz…) y esto lo llama YA (sin viaje) o cuando la cámara ha llegado (con viaje). Hoy lo usan `CofrePuzle.aparecer` (todos los cofres del motor de puzles: los que salen al
## resolver, el del campamento al limpiarlo, el de jefe, `aparece_si=`, la acción `aparecer`) y el cofre del Bosque_01 hecho a mano. Los cofres que ya están (nivel cargado con el puzle
## resuelto) nacen con `_poner_estado`, no pasan por aquí: nunca hay viaje al cargar.
##
## DECISIONES (los casos):
##   · Cofre ya a la vista y cerca del centro (dentro de `UMBRAL_CENTRO` de la pantalla a cada lado del centro) → SIN viaje: solo el efecto, como hasta ahora.
##   · Varios cofres a la vez (los que piden aparecer en el mismo fotograma, p. ej. una sala que da dos) → UN solo viaje, al más cercano a la jugadora; los demás hacen su efecto a la vez,
##     al llegar la cámara (si alguno queda fuera de plano, sale igual: se oye y su estado ya es «cerrado»). Un cofre que pide aparecer con el viaje ya en marcha: efecto al instante.
##   · Enemigos vivos cerca: NO se espera ni se esquiva: el mundo entero está parado, así que nada ataca durante el viaje (tampoco hay que hacerla invulnerable). Al volver, todo sigue
##     donde estaba.
##   · Cofre lejísimos (más de `DIST_MAX` u de donde mira ahora la cámara): SIN viaje (otra zona del mapa, un barrido tan largo marea y la hierba no está sembrada allí). Entre
##     `DIST_CORTA` y `DIST_MAX` la ida se alarga de `T_IDA` a `T_IDA_LARGA`.
##   · Sin viaje también: mientras el velo de carga está puesto, con el libro o el modo apuntar abiertos, con otra pausa ya activa (menú), con una ceremonia de cofre en marcha, con la
##     jugadora muerta, o con el viaje apagado (`activo = false`).
##   · Que nunca la deje bloqueada: cualquier cosa rara (el árbol lo despausa otro, el mundo o el cofre desaparecen, se pasa de `T_SEGURIDAD`) corta el viaje, devuelve la cámara y
##     despausa SOLO si la pausa es la nuestra.
##
## INTERRUPTOR: `ViajeCamaraCofre.activo = false` (o `ACTIVADO_DE_SERIE = false` para apagarlo de raíz) y los cofres aparecen como antes. Es un static: vale para toda la sesión.

const Camaras = preload("res://presentacion/camara_salas.gd")

const ACTIVADO_DE_SERIE: bool = true
## Interruptor en marcha. Una prueba o un laboratorio lo puede apagar a mano.
static var activo: bool = ACTIVADO_DE_SERIE

const T_IDA: float = 0.45               ## s de la ida cuando el cofre está cerca (hasta DIST_CORTA)
const T_IDA_LARGA: float = 0.9          ## s de la ida cuando está a DIST_MAX (entre medias, lineal)
const T_PAUSA: float = 0.8              ## s que se queda la cámara en el cofre (cubre el pop de Cofre3D, 0,55 s, y casi toda la materialización, 0,9 s)
const T_VUELTA: float = 0.4             ## s de la vuelta con la jugadora
const DIST_CORTA: float = 12.0          ## u (≈ 5 casillas de 2,3): hasta aquí la ida dura T_IDA
const DIST_MAX: float = 40.0            ## u (≈ 17 casillas): más lejos no hay viaje
const UMBRAL_CENTRO: float = 0.35       ## fracción de la pantalla (ancho y alto) a cada lado del centro donde el cofre cuenta como «ya a la vista»: el 70 % central (el zoom de juego es de 6 u de alto: ~1,5 casillas)
const T_ESPERA_MAX: float = 1.5         ## s de reloj de juego que se espera a que acaben el hitstop y el zoom de «sala despejada»
const T_SEGURIDAD: float = 6.0          ## s: si todo el viaje pasa de esto, se corta (nunca se queda la pausa puesta)
const ALTO_MIRADA: float = 0.45         ## u sobre la base del cofre a la que se le pone el centro de la pantalla

enum Fase { ESPERA, IDA, PAUSA, VUELTA, FIN }

static var _vivo: Node = null           ## el viaje en curso (uno por sesión)
static var viajes_hechos: int = 0       ## cuántos viajes han empezado (las pruebas)

var fase: int = Fase.ESPERA
var _mundo: Node = null
var _camara: Camera3D = null
var _jugador: Node3D = null
var _peticiones: Array = []             ## [{cofre: Node3D, efecto: Callable, modo0: int}]
var _foco0: Vector3 = Vector3.ZERO      ## el foco de la cámara con la jugadora (donde vuelve)
var _desfase: Vector3 = Vector3.ZERO    ## cámara − foco (constante: la cámara no gira ni se acerca)
var _destino: Vector3 = Vector3.ZERO
var _t: float = 0.0
var _t_total: float = 0.0
var _dur_ida: float = T_IDA
var _pause_mia: bool = false
var _fx: Node3D = null
var _acabado: bool = false


## El punto común. Devuelve true si se hará con viaje (el `efecto` se llamará más tarde, al llegar la cámara) y false si ya se ha llamado.
static func aparecer_con_aviso(mundo: Variant, cofre: Node3D, efecto: Callable) -> bool:
	if _vivo != null and is_instance_valid(_vivo):
		var v: Node = _vivo
		if int(v.get("fase")) == Fase.ESPERA and is_instance_valid(cofre) and cofre.is_inside_tree():
			(v.get("_peticiones") as Array).append({"cofre": cofre, "efecto": efecto})       # el mismo fotograma: va en el mismo viaje
			return true
		efecto.call()                                                                      # con el viaje ya en marcha: sin más
		return false
	var motivo: String = motivo_sin_viaje(mundo, cofre)
	if motivo != "":
		efecto.call()
		return false
	var d: Node = (load("res://presentacion/viaje_camara_cofre.gd") as GDScript).new()
	d.name = "ViajeCamaraCofre"
	d.set("_mundo", mundo)
	d.set("_camara", (mundo as Node).get("_camara"))
	d.set("_jugador", (mundo as Node).get("_jugador"))
	(d.get("_peticiones") as Array).append({"cofre": cofre, "efecto": efecto})
	(mundo as Node).add_child(d)
	_vivo = d
	return true


## Por qué NO habría viaje ahora ("" = sí lo habría). Público para las pruebas.
static func motivo_sin_viaje(mundo: Variant, cofre: Node3D) -> String:
	if not activo:
		return "apagado"
	if mundo == null or not (mundo is Node) or not is_instance_valid(mundo) or not (mundo as Node).is_inside_tree():
		return "sin mundo"
	var m: Node = mundo as Node
	var cam: Camera3D = m.get("_camara") as Camera3D
	var jug: Node3D = m.get("_jugador") as Node3D
	if cam == null or jug == null or not cam.is_inside_tree() or not (m.get("_foco") is Vector3):
		return "sin cámara o sin jugadora"
	if cofre == null or not is_instance_valid(cofre) or not cofre.is_inside_tree():
		return "cofre fuera del árbol"
	var arbol: SceneTree = m.get_tree()
	if arbol.paused:
		return "ya hay una pausa"
	if m.get("_velo") != null:
		return "cargando (velo)"
	if jugadora_muerta(arbol):
		return "jugadora muerta"
	if arbol.get_first_node_in_group("ceremonia_cofre_activa") != null:
		return "ceremonia de cofre"
	var lz: Node = arbol.get_first_node_in_group("spellcaster")
	if lz != null and (bool(lz.get("modo_lanzar")) or (lz.has_method("libro_abierto") and bool(lz.call("libro_abierto")))):
		return "libro o apuntado abiertos"
	var foco: Vector3 = m.get("_foco")
	var dest: Vector3 = destino_para(cofre)
	if Vector2(dest.x - foco.x, dest.z - foco.z).length() > DIST_MAX:
		return "demasiado lejos"
	if cerca_del_centro(cam, dest):
		return "ya a la vista"
	return ""


## `_jugador` de la maqueta es el cuerpo (Pj3D); quien muere es el Jugador3D, que cuelga del Lanzador.
static func jugadora_muerta(arbol: SceneTree) -> bool:
	var lz: Node = arbol.get_first_node_in_group("spellcaster")
	var j: Variant = lz.get("jugador") if lz != null else null
	return j != null and is_instance_valid(j) and bool((j as Object).get("muerto"))


## El punto al que hay que llevar el foco para que el cofre quede en el centro de la pantalla.
static func destino_para(cofre: Node3D) -> Vector3:
	return cofre.global_position + Vector3(0.0, ALTO_MIRADA, 0.0)


## ¿Cae `punto` dentro del tramo central de la pantalla (UMBRAL_CENTRO a cada lado)?
static func cerca_del_centro(cam: Camera3D, punto: Vector3) -> bool:
	if cam.is_position_behind(punto):
		return false
	var tam: Vector2 = cam.get_viewport().get_visible_rect().size
	if tam.x <= 0.0 or tam.y <= 0.0:
		return false
	var p: Vector2 = cam.unproject_position(punto)
	return absf(p.x - tam.x * 0.5) <= tam.x * UMBRAL_CENTRO and absf(p.y - tam.y * 0.5) <= tam.y * UMBRAL_CENTRO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	_terminar(true)


## Segundos de JUEGO de este fotograma pasados a «reloj»: el viaje dura lo mismo aunque haya una escala de tiempo (hitstop, cámara lenta).
func _dt(delta: float) -> float:
	return delta / maxf(Engine.time_scale, 0.05)


func _process(delta: float) -> void:
	if _acabado:
		return
	var dt: float = _dt(delta)
	_t_total += dt
	if not is_instance_valid(_mundo) or not is_instance_valid(_camara) or not is_instance_valid(_jugador):
		_abortar()
		return
	if _t_total > T_SEGURIDAD:
		_abortar()
		return
	match fase:
		Fase.ESPERA:
			_esperar(dt)
		Fase.IDA:
			if not _sigue_pausado():
				return
			_t += dt
			var f: float = clampf(_t / _dur_ida, 0.0, 1.0)
			_poner_foco(_foco0.lerp(_destino, _suave(f)))
			if f >= 1.0:
				_llegar()
		Fase.PAUSA:
			if not _sigue_pausado():
				return
			_t += dt
			_poner_foco(_destino)
			if _t >= T_PAUSA:
				fase = Fase.VUELTA
				_t = 0.0
		Fase.VUELTA:
			if not _sigue_pausado():
				return
			_t += dt
			var g: float = clampf(_t / T_VUELTA, 0.0, 1.0)
			_poner_foco(_destino.lerp(_foco0, _suave(g)))
			if g >= 1.0:
				_poner_foco(_foco0)
				_terminar(false)


## Suavizado de entrada y salida (coseno).
static func _suave(f: float) -> float:
	return 0.5 - 0.5 * cos(PI * clampf(f, 0.0, 1.0))


func _esperar(dt: float) -> void:
	# Espera a que el hitstop y el zoom de «sala despejada» acaben: pausar a medio zoom lo dejaría congelado y, al volver, parecería un cambio de vista.
	var ocupado: bool = Logros3D.hitstop_activo() or Logros3D.zoom_activo()
	_t += dt
	if ocupado and _t < T_ESPERA_MAX:
		return
	_comenzar()


func _comenzar() -> void:
	# Fuera los cofres que ya no valen y elegir el más cercano a la jugadora.
	var validas: Array = []
	for p in _peticiones:
		var c: Variant = p["cofre"]
		if is_instance_valid(c) and (c as Node).is_inside_tree():
			validas.append(p)
		else:
			(p["efecto"] as Callable).call()
	_peticiones = validas
	if _peticiones.is_empty():
		_terminar(false)
		return
	var arbol: SceneTree = get_tree()
	# Las condiciones pueden haber cambiado durante la espera (se abrió el libro, murió, otra pausa): entonces, sin viaje.
	var motivo: String = ""
	var elegida: Dictionary = _peticiones[0]
	var mejor: float = INF
	for p in _peticiones:
		var dd: float = (p["cofre"] as Node3D).global_position.distance_to(_jugador.global_position)
		if dd < mejor:
			mejor = dd
			elegida = p
	var cofre: Node3D = elegida["cofre"]
	_foco0 = _mundo.get("_foco")
	_destino = _limitar_al_mapa(destino_para(cofre))
	var dist: float = Vector2(_destino.x - _foco0.x, _destino.z - _foco0.z).length()
	if arbol.paused:
		motivo = "ya hay una pausa"
	elif jugadora_muerta(arbol):
		motivo = "jugadora muerta"
	elif dist > DIST_MAX:
		motivo = "demasiado lejos"
	elif cerca_del_centro(_camara, destino_para(cofre)):
		motivo = "ya a la vista"
	else:
		var lz: Node = arbol.get_first_node_in_group("spellcaster")
		if lz != null and (bool(lz.get("modo_lanzar")) or (lz.has_method("libro_abierto") and bool(lz.call("libro_abierto")))):
			motivo = "libro o apuntado abiertos"
		elif arbol.get_first_node_in_group("ceremonia_cofre_activa") != null:
			motivo = "ceremonia de cofre"
	if motivo != "":
		_terminar(false)
		return
	_desfase = _camara.global_position - _foco0
	_dur_ida = lerpf(T_IDA, T_IDA_LARGA, clampf((dist - DIST_CORTA) / (DIST_MAX - DIST_CORTA), 0.0, 1.0))
	# Los cofres siguen funcionando con el árbol parado (su pop, su luz y sus motas) y los efectos del logro cuelgan de un nodo que también.
	for p in _peticiones:
		var n: Node = p["cofre"]
		p["modo0"] = n.process_mode
		n.process_mode = Node.PROCESS_MODE_ALWAYS
	_fx = Node3D.new()
	_fx.name = "EfectosViaje"
	_fx.process_mode = Node.PROCESS_MODE_ALWAYS
	_mundo.add_child(_fx)
	Logros3D.padre_fx_forzado = _fx
	arbol.paused = true
	_pause_mia = true
	viajes_hechos += 1
	fase = Fase.IDA
	_t = 0.0


## Lleva el foco al punto del cofre sin salirse del mapa (el mismo límite que usa la cámara por sala, si la maqueta lo tiene).
func _limitar_al_mapa(foco: Vector3) -> Vector3:
	var lim: Rect2 = _mundo.get("_limites_mapa_cam") if _mundo.get("_limites_mapa_cam") is Rect2 else Rect2()
	if lim.size.x <= 0.0 or lim.size.y <= 0.0 or not bool(_mundo.get("camara_por_sala")):
		return foco
	var alto: float = float(_mundo.get("ALTO"))
	var vista: Rect2 = Camaras.huella_desde_foco(_camara, foco, alto)
	return Camaras.limitar(foco, lim, vista)


func _llegar() -> void:
	fase = Fase.PAUSA
	_t = 0.0
	_poner_foco(_destino)
	# La cámara ya está: ahora sí, el efecto de aparición de cada cofre (con su aviso, su luz y sus motas).
	for p in _peticiones:
		var c: Variant = p["cofre"]
		if is_instance_valid(c):
			(p["efecto"] as Callable).call()


func _poner_foco(foco: Vector3) -> void:
	_camara.global_position = foco + _desfase           # solo la posición: ni la rotación ni `size` se tocan


## Si alguien (el libro, un menú que se cierra) despausó el árbol, el viaje se corta: la cámara vuelve de golpe a su sitio.
func _sigue_pausado() -> bool:
	if get_tree().paused:
		return true
	_abortar()
	return false


func _abortar() -> void:
	if _acabado:
		return
	if fase != Fase.ESPERA and is_instance_valid(_camara):
		_poner_foco(_foco0)
	_terminar(false)


## Deja todo como estaba: efectos pendientes lanzados (un cofre no se queda sin aparecer), process_mode de los cofres, pausa (solo si es nuestra) y cámara.
func _terminar(saliendo: bool) -> void:
	if _acabado:
		return
	_acabado = true
	if fase == Fase.ESPERA or fase == Fase.IDA:
		# El viaje no llegó a mostrar el efecto: que el cofre aparezca igualmente.
		for p in _peticiones:
			var c: Variant = p["cofre"]
			if is_instance_valid(c) and not saliendo:
				(p["efecto"] as Callable).call()
	for p in _peticiones:
		var c2: Variant = p["cofre"]
		if is_instance_valid(c2) and p.has("modo0"):
			(c2 as Node).process_mode = int(p["modo0"]) as Node.ProcessMode
	if Logros3D.padre_fx_forzado == _fx:
		Logros3D.padre_fx_forzado = null
	if is_instance_valid(_fx):
		_fx.queue_free()
	if _pause_mia and is_inside_tree() and get_tree().paused:
		get_tree().paused = false
	_pause_mia = false
	fase = Fase.FIN
	if _vivo == self:
		_vivo = null
	if not saliendo and is_inside_tree():
		queue_free()

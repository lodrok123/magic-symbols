extends "res://escenas/canouro_encuentro.gd"
## 22/12/2026 · EL CANOURO EN LA CUEVA DE LA RUTA (CuevaCanouro.tscn). Es el combate de Canouro.tscn (que no cambia) MÁS los once ataques especiales de la versión D del lab
## CanouroCircularVFX (31/12/2026, Pablo: «integra este combate como el combate del canouro mas actualizado»; `ESPECIALES`, canouro_ruta_especiales.gd), con lo que pide el hilo de la demo:
##   · se pelea con el LIBRO DE QUIEN JUEGA (`_llenar_libro` vacío: nadie le escribe las respuestas; el kit lo da `Lanzador3D.progresion_de`);
##   · las FASES se recuerdan (F_FASE, nunca baja) y se autoguardan: al morir se vuelve a la fase en que se cayó, no a la entrada del combate;
##   · la VICTORIA se escribe en el instante en que pasa (F_VENCIDO, antes de la animación) y al volver o cargar no hay jefe: sale el desenlace sin animación;
##   · la muerte recarga el nivel entero (el estado del jefe es una máquina larga; recargar es más fiable que reiniciarla a mano);
##   · el desenlace (amanecer, restos, grimorio, brazalete, carta, salida) vive en `canouro_desenlace.gd`.
## LAS FLAGS SE LEEN EN EL PRIMER FOTOGRAMA DE FÍSICA, no en `_ready`: `Partida.aplicar_continuar` corre después del `_ready` de los hijos (medido el 22/12 en pt_canouro_jefe.gd).
## Regla APRENDE (repetir la misma forma rinde menos): apagada, como pide el contrato. El gancho `Bestia.al_recibir` ya está; `APRENDE` solo lo conecta.

const Desenlace = preload("res://escenas/canouro_desenlace.gd")
const Especiales = preload("res://escenas/canouro_ruta_especiales.gd")
const APRENDE: bool = false                       ## la regla A/B de «no repitas la misma forma»; apagada hasta que Pablo la pida
const ESCENA: String = "res://escenas/CuevaCanouro.tscn"
const ENTRADA: String = "inicio"                  ## la entrada del mapa (celda 9,10): la jugadora siempre empieza ahí
const T_ESPERA_ENTRADA_S: float = 3.0             ## s que se espera a que el mapa monte su entrada antes de seguir sin ella
const T_TITULO_S: float = 2.0                     ## s que se ve el nombre de la fase al empezarla
const T_PISTA_TARDE_S: float = 40.0               ## s de fase sin abrir una ventana para que salga la pista tardía
const T_PISTA_REINTENTO_S: float = 3.0            ## s tras reaparecer en una fase para repetir su pista
const T_PISTA_DURA_S: float = 6.0                 ## s que se lee la pista
const TAPA_U: float = 1.6                         ## u que se adelanta el Canouro hacia el centro en los turnos que tapa la antorcha (la medida dice hasta dónde)
const PISTAS: Dictionary = {
	1: "La luz le quita el velo.",
	2: "Antes de saltar, siempre mira una antorcha apagada.",
	3: "Corre en línea recta. El fuego en pie lo para.",
}
const TITULOS: Dictionary = {1: "I. Arrogancia", 2: "II. Acecho", 3: "III. Desesperación"}

## Los ataques especiales del lab (versión D). De serie encendidos; los apagan solo las pruebas y las medidas que miran el combate de antes.
static var ESPECIALES: bool = true

## Sobreviven a la recarga de la escena (son del script, no del nodo).
static var _bulbos_entrada: int = -1              ## motas que llevaba al entrar (al morir se devuelven: las de la pelea no se heredan)
static var _reintento: bool = false               ## la escena se recargó por una muerte

var _flags_leidas: bool = false
var _vencido_modo: bool = false                   ## sin jefe: el Canouro ya cayó (flag guardada)
var _colocada: bool = false
var _t_colocar: float = 0.0
var _restaurado: bool = false
var _es_reintento: bool = false
var _recargando: bool = false
var _jug_enganchada: Jugador3D = null
var desenlace: Node = null
var _fase_vista: int = 0
var _t_fase: float = 0.0
var _t_sin_ventana: float = 0.0
var _pista_dada: bool = false
var _guardar_victoria: bool = false


func _llenar_libro() -> void:
	pass                                          # el libro es el de quien juega


func _physics_process(dt: float) -> void:
	if not _flags_leidas:
		_flags_leidas = true
		_leer_flags()
	if _vencido_modo:
		_modo_vencido(dt)
		return
	if jefe == null and not _colocar(dt):
		return                                    # sin jugadora o sin entrada todavía: no sale el jefe (su `_ultimo_suelo` sería el de antes de colocarla)
	super._physics_process(dt)
	if jefe == null or not is_instance_valid(jefe):
		return
	if not _restaurado:
		_al_crear_jefe()
	_vigilar(dt)
	_hud_ruta(dt)


func _leer_flags() -> void:
	var f: Flags = Flags.i()
	if f.tiene("ptcanourojefe.jefe.hecho") and not f.tiene(HiloDemo.F_VENCIDO):
		f.poner(HiloDemo.F_VENCIDO)               # una partida de antes de la ruta: el jefe ya estaba vencido
	_vencido_modo = f.tiene(HiloDemo.F_VENCIDO)
	_es_reintento = _reintento
	_reintento = false
	if _bulbos_entrada < 0 or not _es_reintento:
		_bulbos_entrada = Estado.i().cuenta(OBJETO_MOTE)
	if f.tiene(HiloDemo.F_VISTO):
		guarida.omitir = true
	Desenlace.Osario.montar(get_parent() as Node3D)         # los cinco esqueletos, desde el principio del combate
	var hilo: Node = preload("res://escenas/hilo_demo_nivel.gd").new()   # misiones y flecha del hilo (HiloDemo)
	hilo.name = "HiloDemoNivel"
	get_parent().add_child(hilo)


## La jugadora de esta maqueta (aún no está en `_jug`: lo pone `_crear_jefe`).
func _jugadora() -> Jugador3D:
	var m: Node = get_parent()
	if m == null:
		return null
	for n in m.get_children():
		if n is Jugador3D:
			return n as Jugador3D
	return null


## La pone en la entrada `inicio`, mirando hacia dentro. false mientras falte la jugadora o la entrada (con un tope: sin entrada, se queda donde nace).
func _colocar(dt: float) -> bool:
	if _colocada:
		return true
	var jug: Jugador3D = _jugadora()
	if jug == null or jug.lanz == null:
		return false
	_t_colocar += dt
	var e: Node = Niveles._entrada(get_tree(), ENTRADA)
	if e == null and _t_colocar < T_ESPERA_ENTRADA_S:
		return false
	if e != null and not _vencido_modo:           # 24/12: con el Canouro vencido manda la posición guardada (o la entrada, que ya la pone el viaje)
		Niveles.colocar(get_parent(), e)
	_colocada = true                              # (no se toca `_jug`: con jugadora y sin jefe, el encuentro daría el combate por terminado)
	return true


func _al_crear_jefe() -> void:
	_restaurado = true
	_enganchar()
	var fase_guardada: int = int(Flags.i().valor(HiloDemo.F_FASE, 1))
	# Con la vida justo en el umbral, el `_acecho` (y en la 3.ª, la `_furia` del fotograma siguiente) corren solos: nunca queda un salto a medias.
	if fase_guardada >= 3:
		jefe.health = UMBRAL_3
	elif fase_guardada == 2:
		jefe.health = LIMITE
	if APRENDE:
		(jefe as Bestia).al_recibir = _factor_repite
	if ESPECIALES and not _vencido_modo:
		var mando: Node = Especiales.new()
		mando.name = "CanouroEspeciales"
		get_parent().add_child(mando)


func _enganchar() -> void:
	if _jug != null and _jug != _jug_enganchada:
		_jug_enganchada = _jug
		if not _jug.reaparecio.is_connected(_al_reaparecer):
			_jug.reaparecio.connect(_al_reaparecer)


## Sin la regla APRENDE todo golpe vale 1.
func _factor_repite(_h: Hechizo) -> float:
	return 1.0


func _vigilar(_dt: float) -> void:
	_enganchar()
	var f: Flags = Flags.i()
	if not guarida.entrada and not f.tiene(HiloDemo.F_VISTO):
		f.poner(HiloDemo.F_VISTO)
	if fase >= 2 and fase > int(f.valor(HiloDemo.F_FASE, 1)) and not _fin:
		f.poner(HiloDemo.F_FASE, fase)            # nunca baja
		PlayLog.event("canouro", {"fase": fase, "accion": "fase_guardada"})
		_autoguardar("canouro")
	if desenlace == null and int(cuenta.get("fin_derrota", 0)) > 0 and is_instance_valid(_jug) and not _jug.muerto:
		_crear_desenlace(true)


func _autoguardar(motivo: String) -> void:
	# Siempre en la entrada: al cargar se la vuelve a colocar ahí (la posición exacta, en plena arena, no serviría).
	Partida.autoguardar(get_tree(), motivo, {"posicion": _pos(Vector2i(9, 10))})


func _crear_desenlace(con_animacion: bool) -> void:
	desenlace = Desenlace.new()
	desenlace.name = "Desenlace"
	get_parent().add_child(desenlace)
	desenlace.call("preparar", self, con_animacion)


## Victoria: la flag se escribe EN EL INSTANTE (antes de la animación de caída). Si cae ella a la vez, al reaparecer se recarga y entra en modo vencido.
func _final() -> void:
	if is_instance_valid(jefe) and jefe.muerto and not Flags.i().tiene(HiloDemo.F_VENCIDO):
		Flags.i().poner(HiloDemo.F_VENCIDO)
		PlayLog.event("canouro_vencido", {})
		_guardar_victoria = true
	super._final()
	_hud.text = ""
	if _guardar_victoria:
		_guardar_victoria = false
		_autoguardar("canouro_vencido")


# ---------------------------------------------------------------------------------------------------------------- muerte
## Ella ha muerto y reaparece: se recarga la cueva con la fase guardada. Las motas vuelven a las de la entrada.
func _al_reaparecer() -> void:
	if _recargando or not is_inside_tree():
		return
	_recargando = true
	if _bulbos_entrada >= 0:
		var dif: int = Estado.i().cuenta(OBJETO_MOTE) - _bulbos_entrada
		if dif > 0:
			Estado.i().quitar(OBJETO_MOTE, dif)
		elif dif < 0:
			Estado.i().agregar(OBJETO_MOTE, -dif)
	Niveles._velo(get_tree()).color.a = 1.0       # la pantalla de muerte ya es negra: sin parpadeo
	PlayLog.viaje_en_curso = true
	_reintento = true
	PlayLog.event("canouro", {"fase": fase, "accion": "reintento"})
	Niveles.entrar(get_tree(), ESCENA, true)


# ---------------------------------------------------------------------------------------------------------------- vencido
## Entra con el Canouro ya vencido: sin jefe, con la cueva vestida y el desenlace en su estado final.
func _modo_vencido(dt: float) -> void:
	if desenlace != null:
		return
	if not _colocar(dt):
		return
	_m.set("cp_cielo", false)
	_m.call("fijar_modo", Camara.Modo.A, Camara.PRESET_A_ENTRADA)
	_vestir_cueva()
	_crear_desenlace(false)
	_autoguardar("canouro_vencido")


## Los restos de Leonardo, donde caían con el jefe vivo (`_equipar_jefe` lo pone en 9,5). Sin jefe se montan a mano.
func montar_restos_sin_jefe() -> void:
	_m.add_child(guarida)
	guarida.add_child(guarida.silueta)
	guarida.silueta.global_position = posicion_restos()
	guarida._restos()


func posicion_restos() -> Vector3:
	return _pos(Vector2i(9, 5)) + Vector3(0.60, 0.016, 1.38)


# ---------------------------------------------------------------------------------------------------------------- texto
## El nombre de la fase 2 s y luego nada (Pablo: nada de explicar el truco en pantalla); una pista tardía si lleva 40 s sin abrir una ventana, o al reaparecer en esa fase.
func _hud_ruta(dt: float) -> void:
	if guarida.entrada:
		_hud.text = ""
		return
	if fase != _fase_vista:
		_fase_vista = fase
		_t_fase = 0.0
		_t_sin_ventana = 0.0
		_pista_dada = false
	_t_fase += dt
	if is_instance_valid(jefe) and jefe._cv2 != null and jefe._cv2.expuesto():
		_t_sin_ventana = 0.0
	else:
		_t_sin_ventana += dt
	var texto: String = String(TITULOS.get(fase, "")) if _t_fase < T_TITULO_S and not _fin else ""
	if fase == 3 and not sueltos.is_empty() and not _fin:
		texto += ("   ·   " if texto != "" else "") + "G · Motas %d" % Estado.i().cuenta(OBJETO_MOTE)
	_hud.text = texto
	var tarde: bool = _t_sin_ventana >= T_PISTA_TARDE_S
	var reaparecida: bool = _es_reintento and _t_fase >= T_PISTA_REINTENTO_S and fase == int(Flags.i().valor(HiloDemo.F_FASE, 1))
	if not _pista_dada and not _fin and (tarde or reaparecida) and is_instance_valid(_jug) and _jug.lanz != null:
		_pista_dada = true
		_jug.lanz.avisar(String(PISTAS.get(fase, "")), DORADO, Color(0.2, 0.12, 0.05, 0.85), T_PISTA_DURA_S)


# ---------------------------------------------------------------------------------------------------------------- mundo
## El turno que tapa (fase 2): en los turnos impares el Canouro espera TAPA_U más cerca del centro, con su cuerpo entre la jugadora y la antorcha.
## Así el flechazo ya no es la única salida: hay que buscar el ángulo (haz, muro) o esperar al turno que no tapa. Nunca sobre agua, muro ni brasero de dentro.
func _puesto(i: int) -> Vector3:
	var base: Vector3 = super._puesto(i)
	if fase != 2 or _turno % 2 != 1:
		return base
	var antorcha: Vector3 = _pos(ORILLA[i])
	var hacia: Vector3 = _pos(CENTRO) - antorcha
	hacia.y = 0.0
	if hacia.length() < 0.1:
		return base
	var p: Vector3 = antorcha + hacia.normalized() * TAPA_U
	var c: Vector2i = Terreno3D.celda_de(p)
	if Terreno3D.es_agua(c) or Terreno3D.letra_de(c) == "#" or INTERIOR.has(c) or not _dentro(p):
		return base
	p.y = antorcha.y
	return p


## Caer sobre fuego: si al aterrizar de la emboscada hay un muro de la jugadora en el sitio, el Canouro se quema (3,5 s abierto, sin daño a ella).
func _volar() -> void:
	if t <= 0.0 and _siguiente == Paso.GARRA:
		var zona: Object = _muro_en(_hasta)
		if zona != null:
			_caer_sobre_fuego(zona)
			return
	super._volar()


func _muro_en(p: Vector3) -> Object:
	for zona in _jug.lanz._zonas_v2:
		if is_instance_valid(zona) and not zona.is_queued_for_deletion() and not zona.ajena and zona.vida > 0.0 and zona.elemento == "fuego" \
				and zona.get_meta("muro_geo", false) and zona.toca_muro(p, 1.0, jefe.altura):
			return zona
	return null


func _caer_sobre_fuego(zona: Object) -> void:
	jefe.position = _hasta
	jefe._salto_y = 0.0
	zona.vida = 0.0
	if zona.muro != null:
		for efecto in _jug.lanz.mundo.get_children():
			if efecto is FuegoToy and efecto.figura == FuegoToy.Figura.MURO and _plano(efecto.global_position, zona.muro.centro) < 0.35:
				efecto.morir()
	VfxPuzle3D.polvo(_m, _hasta, 0.85)
	_flash(_hasta, Color("ff7826"))
	Sfx3D.play(jefe, "escudo_golpe", -1.0, 0.74)
	_exponer(EXP_MURO)
	_estado(Paso.CAIDO, EXP_MURO, "¡Ha caído sobre el fuego!")
	(jefe as Bestia).quemadura_muro(FUEGO_MURO)
	_evento("caida_fuego")

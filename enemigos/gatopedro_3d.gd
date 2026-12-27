class_name Gatopedro3D
extends Combate3D
## El Gatipedro (27/12/2026, docs/conceptos/gatipedro/FICHA.md): el gato travieso de la leyenda. La clase y el identificador internos siguen
## siendo `Gatopedro`/`gatopedro`; el nombre que se ve es Gatipedro.
##
## Decidido por Pablo: SOLO CAPTURA. No hace daño, no muere y no tiene barra de vida. Un hechizo que le da es un «impacto directo» (miedo +90;
## si es de fuego, además lo interrumpe con prioridad 95 y huye). Se le coge con la tecla de interactuar, a un paso, en tres casos:
## dormido sin haberlo despertado, durante el segundo de vulnerabilidad de la sal o acorralado sin salida.
##
## Reparto: los datos en `gatipedro/gatipedro_fichas.gd`, los cinco valores en `gatipedro_necesidades.gd`, el orden de interrupción en
## `gatipedro_arbitro.gd`, la reproducción por fotogramas en `presentacion/gatipedro_actuacion.gd`; aquí, la percepción y la conducta.
##
## Las travesuras (goteo, lengüetazo, estornudo, falsa pesadilla, alimentarse, beber) están en `gatipedro/gatipedro_habilidades.gd` y se apagan
## todas con `TRAVESURAS`. La sal (`objetos/sal_3d.gd`) y la jaula (`objetos/jaula_gato_3d.gd`) son piezas del mapa.
##   sal_en(casilla: Vector2i) -> bool        la lengua toca sal en `casilla`
##   tocar_sal(probando := false) -> bool     secuencia Sal; `probando` la empieza por el olfateo (aún no la ha pisado)
##   intentar_goteo() -> bool · intentar_lenguetazo() -> bool · intentar_estornudo(objetivo: Vector3) -> bool · intentar_pesadilla() -> bool
##   alimentarse() -> bool                    come de Mid dormida
##   dejar_huella() -> void                   en cada apoyo de la marcha
##   refugio_mas_cercano() -> Vector3         una jaula libre o su casa
##   señales: capturado · actuacion.pose_iniciada(secuencia, pose) · actuacion.secuencia_terminada(secuencia)
##
## Todo lo medible está en constantes. Las marcadas ESTIMADO no se han visto en el juego: afinar a ojo.

signal capturado

const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")
const RUTA_MODELO_NUEVO: String = "res://arte/modelos/gatipedro.glb"
const NOMBRE_OFICIAL: String = "Gatipedro"
const FLAG_CAPTURADO: String = "enemigos.gatipedro.capturado"
const VIDA: float = 45.0                    ## ya no se gasta (no muere): queda porque `Combate3D` necesita una vida máxima
const ORO_GATOPEDRO: int = 15               ## el premio de la captura
const VEL_HUIDA: float = 2.6              ## u/s corriendo (ESTIMADO): entre andar (1,6) y correr (3,0) del jugador
const MULT_SUSTO: float = 1.3             ## × la velocidad mientras está asustado por un golpe
const T_SUSTO: float = 2.0                ## s que dura el susto tras recibir un hechizo vivo
const TRAMO_CARRERA: float = 1.2          ## s corriendo antes de poder pararse (ESTIMADO)
const TRAMO_PARADA: float = 0.9           ## s quieto mirándote: la ventana de tiro (ESTIMADO)
const DIST_SIN_PARADA: float = 3.5        ## más cerca que esto no se para (ESTIMADO)
const RADIO_CASA: float = 9.0             ## no se aleja más de esto de su sitio (huye en círculo en vez de irse)
const VEL_VUELTA: float = 1.2             ## u/s al volver a casa tras perderte de vista
const VEL_RETROCESO: float = 0.8          ## u/s andando hacia atrás sin perderte de vista (ESTIMADO)
## u/s que recorre el suelo con el clip a velocidad 1 (ya contando VEL_CLIP_PJ). `walk`: 0,46 × 0,5 que anotó el Pipeline (entrada 59).
## `run` (gallop): midiendo el apoyo de la pata en los dos clips del GLB, el galope va 4,0 veces más rápido que el walk al mismo
## escalado -> 1,85 u/s. ESTIMADO: las dos cifras salen de una medida a ojo del apoyo; si patina, tocar solo estas dos.
const ZANCADA_WALK: float = 0.23
const ZANCADA_RUN: float = 1.85
const AVANCE_SONDEO: float = 1.15         ## a qué distancia mira si puede pisar para elegir rumbo (media casilla)
const ANGULOS_HUIDA: Array = [0.0, 35.0, -35.0, 70.0, -70.0, 110.0, -110.0, 150.0, -150.0, 180.0]   ## grados respecto a «directo contra ti»

var _t_tramo: float = 0.0
var _parado: bool = false
var _t_susto: float = 0.0
var _rumbo: Vector3 = Vector3.ZERO        ## último rumbo elegido (da histéresis: sin esto zigzaguea entre dos rumbos casi iguales)
var _vel_real: float = 0.0                ## u/s que lleva este frame (la usa _animar para que las patas no patinen)

## El modelo propio en cuanto exista (lo construye otra tanda); mientras, el del lince. La mascota del guardabosques sigue siendo `lince`.
static var ID_MODELO: String = "gatipedro" if ResourceLoader.exists(RUTA_MODELO_NUEVO) else "lince"
## Las travesuras. `TRAVESURAS = false` las apaga todas (también alimentarse y beber) y queda la conducta base.
static var TRAVESURAS: bool = true
static var GOTEO_ACTIVO: bool = true
static var LENGUETAZO_ACTIVO: bool = true
static var ESTORNUDO_ACTIVO: bool = true
static var PESADILLA_ACTIVA: bool = true
var habilidades: GatipedroHabilidades = null
var jaula: JaulaGato3D = null              ## en la que está encerrado
var _jaula_meta: JaulaGato3D = null        ## a la que huye
var _pos_llama: Vector3 = Vector3.ZERO
var _t_confiado: float = 0.0               ## s tras comer en los que Mid cerca no alarma
var _t_sin_actualizar: float = 0.0         ## s congelado por lejanía (`DORMIR_LEJANOS`): se ponen al día al volver
var _sal_probando: bool = false
var _andado: float = 0.0
var _pos_huella: Vector3 = Vector3(INF, 0.0, 0.0)
var _pasos_mojados: int = 0
## El ronroneo es ahora el del gato SATISFECHO (antes: quieto y cerca de la jugadora). Suena mientras dura esa conducta.
static var RONRONEO_ACTIVO: bool = true
var _ronroneo: AudioStreamPlayer3D = null

var necesidades := GatipedroNecesidades.new()
var arbitro := GatipedroArbitro.new()
var actuacion: GatipedroActuacion = null

## Los cinco valores (0-100), para que la sala o una prueba los fijen.
var hambre: float:
	get:
		return necesidades.hambre
	set(v):
		necesidades.hambre = v
var somnolencia: float:
	get:
		return necesidades.somnolencia
	set(v):
		necesidades.somnolencia = v
var miedo: float:
	get:
		return necesidades.miedo
	set(v):
		necesidades.miedo = v
var agua: float:
	get:
		return necesidades.agua
	set(v):
		necesidades.agua = v
var onirica: float:
	get:
		return necesidades.onirica
	set(v):
		necesidades.onirica = v

## Estado inicial escrito en el mapa (`; pieza <id> gatopedro x y hambre=… dormido=si …`). Vacío = los valores de serie.
var inicio: Dictionary = {}
var apodo: String = ""                     ## `nombre=` de la pieza: solo para el registro de la partida
var paseo_u: float = 0.0                   ## `paseo=` (en casillas): largo del paseo a cada lado de su casa; 0 = el de todos (DISTANCIA_PATRULLA)

var orejas_movidas: int = 0               ## ruidos leves oídos dormido (legibilidad y pruebas)
var _atrapado: bool = false
var _acorralado: bool = false
var _t_vulnerable: float = 0.0
var _t_amenaza: float = 0.0               ## s que aún recuerda la amenaza tras dejar de percibirla
var _t_fuego: float = 0.0                 ## s que le queda a la huida por impacto de fuego (prioridad 95)
var _t_retroceso: float = 0.0             ## s retrocediendo por una llama lejana
var _t_sin_ver: float = 0.0
var _t_sin_impacto: float = 99.0
var _t_zz: float = 0.0
var _t_oreja: float = 0.0
var _impactos: int = 0
var _en_golpe: bool = false
var _ve_ahora: bool = false
var _corriendo_ahora: bool = false
var _fuego_cerca: int = 0
var _pos_mid_prev: Vector3 = Vector3(INF, 0.0, 0.0)
var _recarga: Dictionary = {}             ## habilidad -> s que faltan
var _sal_sitios: Dictionary = {}          ## casillas con sal que recuerda (las rodea andando)
var _braseros_apagados: Dictionary = {}   ## casillas de braseros que ha visto apagados: si arden después, son una llama nueva
var _rumbo_ini: float = 0.0               ## media vuelta: de dónde y a dónde
var _rumbo_fin: float = 0.0


## Le cuelga el comportamiento de Gatipedro a un modelo (`gatipedro` o `lince`) que ya está en el mundo.
static func equipar_gatopedro(modelo: Pj3D, p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D) -> Gatopedro3D:
	var c := Gatopedro3D.new()
	c.name = "Gatopedro_" + modelo.id
	c.pj = modelo
	c.mundo = p_mundo
	c.jugador = p_jugador
	c.lanz = p_lanz
	c.position = modelo.position
	c.casa = modelo.position
	c.altura = modelo.alto_modelo() * modelo.scale.y
	# Antes de add_child: `_ready` de Combate3D copia vida_max a health y construye la barra con estos valores.
	c.nombre = NOMBRE_OFICIAL
	c.vida_max = VIDA
	c.masa = 0.5                             # tarea P: el gato se mueve mucho
	c.defensa = 0.0                          # 29/10 (DANO_Y_TINTA): sin defensa (un gato)
	c.debil = ""
	c.resiste = ""
	c.tinte = Color.WHITE
	c.oro = ORO_GATOPEDRO
	c.snd_alerta = "gato_maullido"
	c.snd_paso = ""
	c.snd_muere = "gato_maullido"
	p_mundo.add_child(c, true)
	c._marca_debil.visible = false          # sin debilidad no hay rombo de elemento
	return c


## Crea un Gatopedro en `pos` (modelo nuevo + comportamiento). Lo usa Mayús+F11 del Jugador3D (banco de pruebas) y servirá a
## cualquier marcador del nivel que lo pida. Devuelve null si falta el modelo.
static func invocar(p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D, pos: Vector3) -> Gatopedro3D:
	var modelo: Pj3D = p_mundo.call("_personaje", [ID_MODELO], pos)
	if modelo == null:
		return null
	var lista: Variant = p_mundo.get("_goblins")
	if lista is Array:
		(lista as Array).append(modelo)
	return equipar_gatopedro(modelo, p_mundo, p_jugador, p_lanz)


## Fija su estado de partida con las claves de la pieza del mapa: `hambre`, `somnolencia`, `agua`, `onirica`, `miedo` (0-100), `dormido` (bool:
## empieza ya en Dormido), `nombre` (registro) y `paseo` (casillas). Las que no vengan se quedan como están.
func fijar_inicio(claves: Dictionary) -> void:
	inicio = claves.duplicate()
	if inicio.is_empty():
		return
	_aplicar_inicio()
	PlayLog.event("gatipedro_colocado", {"apodo": apodo, "hambre": snappedf(hambre, 1.0), "somnolencia": snappedf(somnolencia, 1.0),
		"agua": snappedf(agua, 1.0), "onirica": snappedf(onirica, 1.0), "miedo": snappedf(miedo, 1.0), "dormido": esta_dormido()})


func _aplicar_inicio() -> void:
	for clave in ["hambre", "somnolencia", "agua", "onirica", "miedo"]:
		if inicio.has(clave):
			set(clave, float(inicio[clave]))
	apodo = String(inicio.get("nombre", apodo))
	paseo_u = float(inicio.get("paseo", 0.0)) * Terreno3D.casilla
	if bool(inicio.get("dormido", false)):
		if not inicio.has("somnolencia"):
			somnolencia = 90.0             # con menos de SOMNOLENCIA_DESPIERTA se despertaría al primer fotograma
		if _pedir_sueno():
			actuacion.reproducir("dormido", 5)      # ya dormido: entra directo en la respiración, sin el cabeceo


func _ready() -> void:
	super()
	habilidades = GatipedroHabilidades.new(self)
	actuacion = GatipedroActuacion.new(pj)
	actuacion.pose_iniciada.connect(_al_pose)
	actuacion.secuencia_terminada.connect(_al_terminar)
	var huesos: Array[Node] = pj.find_children("*", "Skeleton3D", true, false)
	if not huesos.is_empty():
		var lengua_m := GatipedroLengua3D.new()
		lengua_m.name = "LenguaContacto"
		lengua_m.gato = self
		huesos[0].add_child(lengua_m)
	_ocultar_barras()
	add_to_group(PistaProximidad.GRUPO)
	PistaProximidad.asegurar(get_tree())
	if lanz != null and is_instance_valid(lanz):
		lanz.modo_cambiado.connect(_al_glifo)
		lanz.lanzado.connect(_al_lanzar)


func _physics_process(delta: float) -> void:
	if _atrapado:
		actuacion.avanzar(delta)          # atrapado ya cuenta como fuera de combate: solo queda acabar el forcejeo
		return
	var t_antes: float = actuacion.t
	super(delta)
	if DORMIR_LEJANOS and dormido:
		_t_sin_actualizar += delta
		return
	if _t_sin_actualizar > 0.0:
		_ponerse_al_dia()
	# Un golpe en pleno susto para la IA (parada de impacto, interrupción) pero no el salto: aterriza en su fotograma.
	if actuacion.secuencia == "susto" and actuacion.t == t_antes and stun_timer <= 0.0 and congelado <= 0.0:
		actuacion.avanzar(delta)
	_mirar_sal()
	_mirar_jaula()
	_rastrear()
	_actualizar_ronroneo(delta)


## Lo que habría pasado con sus cinco valores mientras estaba congelado lejos de la cámara (sin simular conducta: estaba a salvo).
func _ponerse_al_dia() -> void:
	var t: float = _t_sin_actualizar
	_t_sin_actualizar = 0.0
	necesidades.tick(t, true, false, esta_dormido(), arbitro.actual == "ronroneo")
	for k in _recarga.keys():
		_recarga[k] = maxf(0.0, float(_recarga[k]) - t)
	_t_confiado = maxf(0.0, _t_confiado - t)


## La lengua va por delante cuando anda despacio (o apoyada si duerme): la sal seca la espanta. Corriendo la lleva recogida.
func _mirar_sal() -> void:
	if muerto or _atrapado or not (arbitro.actual in ["", "sueno", "ronroneo"]):
		return
	var andando: bool = moviendo == 1 and estado in ["patrulla", "vuelve", "acecha"]
	if not andando and not esta_dormido():
		return
	var aqui: Vector2i = Terreno3D.celda_de(position)
	if not _sal_sitios.has(aqui) and SalNivel.hay_seca(get_tree(), aqui):
		if tocar_sal():
			_sal_sitios[aqui] = true
		return
	var frente := Vector3(mirada.x, 0.0, mirada.z).normalized()
	var delante: Vector2i = Terreno3D.celda_de(position + frente * F.LENGUA_APOYO_U)
	if delante != aqui and not _sal_sitios.has(delante) and SalNivel.hay_seca(get_tree(), delante):
		if tocar_sal(andando):
			_sal_sitios[delante] = true


func _mirar_jaula() -> void:
	if muerto or _jaula_meta == null or not is_instance_valid(_jaula_meta) or not (arbitro.actual in ["huida", "fuego"]):
		return
	if Terreno3D.celda_de(position) != _jaula_meta.celda or not _jaula_meta.cerrar():
		return
	jaula = _jaula_meta
	_jaula_meta = null
	position = Terreno3D.centro_de(jaula.celda, Terreno3D.y_pies(jaula.celda))
	pj.position = position
	arbitro.en_salto = false
	arbitro.pedir("captura", _iniciar_captura)


func _rastrear() -> void:
	if muerto or moviendo == 0:
		_pos_huella = position
		return
	if _pos_huella.x == INF:
		_pos_huella = position
		return
	_andado += Vector2(position.x - _pos_huella.x, position.z - _pos_huella.z).length()
	_pos_huella = position
	if actuacion.secuencia != "marcha" and _andado >= F.RASTRO_CADA_U:
		_andado = 0.0
		var r: GatipedroRastro3D = GatipedroRastro3D.de(mundo)
		if r != null:
			r.huella(position, mirada, _mojado())


## Pisando agua se le mojan las patas y lo va dejando unos pasos.
func _mojado() -> bool:
	var c: Vector2i = Terreno3D.celda_de(position)
	if Terreno3D.es_agua(c) or (Terreno3D.estados != null and Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA)):
		_pasos_mojados = F.RASTRO_PASOS_MOJADOS
		return true
	if _pasos_mojados > 0:
		_pasos_mojados -= 1
		return true
	return false


func _ia(delta: float) -> void:
	_vel_real = 0.0
	_corriendo_ahora = false
	moviendo = 0
	# Lo mismo que Combate3D: retroceso por golpes, aturdimiento, hielo e interrupción lo dejan quieto.
	if _empuje.length() > 0.1:
		_mover_paso(_empuje * delta, true)
		_empuje = _empuje.lerp(Vector3.ZERO, clampf(7.0 * delta, 0.0, 1.0))
	_relojes(delta)
	if stun_timer > 0.0 or congelado > 0.0 or interrupcion > 0.0:
		if arbitro.actual in ["goteo", "lenguetazo", "estornudo", "pesadilla", "alimentacion"]:
			arbitro.acabar()                   # un golpe corta la travesura y limpia lo que tuviera puesto
	if stun_timer > 0.0:
		stun_timer -= delta
		return
	if congelado > 0.0:
		return
	if interrupcion > 0.0:
		interrupcion -= delta
		return
	if quieto:
		return
	if cebo_t > 0.0:                      # cebo de miel: la golosina puede con todo
		if arbitro.actual != "":
			arbitro.cancelar_todo()
		actuacion.cancelar()
		_ia_cebo(delta, vel_mult())
		return
	_percibir(delta)
	actuacion.avanzar(delta)
	_decidir(delta, vel_mult())
	if moviendo > 0 and actuacion.secuencia == "alerta":
		actuacion.cancelar()


func _relojes(delta: float) -> void:
	_t_susto = maxf(0.0, _t_susto - delta)
	_t_vulnerable = maxf(0.0, _t_vulnerable - delta)
	_t_amenaza = maxf(0.0, _t_amenaza - delta)
	_t_retroceso = maxf(0.0, _t_retroceso - delta)
	_t_oreja = maxf(0.0, _t_oreja - delta)
	_t_sin_impacto += delta
	_t_confiado = maxf(0.0, _t_confiado - delta)
	for k in _recarga.keys():
		_recarga[k] = maxf(0.0, float(_recarga[k]) - delta)


# ---------------------------------------------------------------------------------------------------------------------
#  Percepción
# ---------------------------------------------------------------------------------------------------------------------
func _hay_mid() -> bool:
	return jugador != null and is_instance_valid(jugador) and not jugador.muerto


func _percibir(delta: float) -> void:
	var hay: bool = _hay_mid()
	var d: float = _dist(jugador.position) if hay else INF
	var vel_mid: Vector3 = Vector3.ZERO
	if hay and _pos_mid_prev.x != INF and delta > 0.0:
		vel_mid = (jugador.position - _pos_mid_prev) / delta
		vel_mid.y = 0.0
		if vel_mid.length() > F.VEL_MID_TELEPORTE:
			vel_mid = Vector3.ZERO
	_pos_mid_prev = jugador.position if hay else Vector3(INF, 0.0, 0.0)
	var dormido_ya: bool = esta_dormido()
	_ve_ahora = hay and not dormido_ya and _ve(RADIO_SOLTAR if estado == "huye" else RADIO_DETECCION)
	if _ve_ahora:
		_t_sin_ver = 0.0
		ultima_pos = jugador.position
		objetivo = jugador
		if necesidades.sumar_miedo("detectar_mid", "mid"):
			_decir("?", Color(0.5, 0.9, 1.0))
			Sfx3D.play(self, snd_alerta)
			PlayLog.event("gatipedro_ve_a_mid", {"distancia": snappedf(d, 0.1)})
		var hacia_el: Vector3 = position - jugador.position
		hacia_el.y = 0.0
		if vel_mid.dot(hacia_el.normalized()) > F.VEL_MID_DEPRISA:
			necesidades.sumar_miedo("mid_deprisa", "mid_deprisa")
			_t_confiado = 0.0
		if necesidades.banda() >= F.BANDA_ALERTA or estado == "huye":
			_t_amenaza = TIEMPO_PERDER
	else:
		_t_sin_ver += delta
		if _t_sin_ver > F.T_OLVIDO_ENCUENTRO:
			necesidades.olvidar("mid")
			necesidades.olvidar("mid_deprisa")
			if estado != "huye":
				objetivo = null
	if dormido_ya and hay and vel_mid.length() > 0.2:
		if (jugador.corriendo or vel_mid.length() > F.VEL_MID_DEPRISA) and d <= F.DIST_OIDO_CARRERA:
			despertar(jugador.position)
		elif d <= F.DIST_OIDO_PASO:
			_mover_oreja()
	_mirar_fuego()
	_actualizar_acorralado(d)
	var libre: bool = hay and Terreno3D.linea_libre(position, jugador.position)
	var escondido: bool = not libre and d > F.DIST_ESCONDIDO
	var a_salvo: bool = (not libre or d > F.DIST_AMENAZA) and _fuego_cerca == 0
	necesidades.tick(delta, a_salvo, escondido, esta_dormido(), arbitro.actual == "ronroneo")
	if Terreno3D.estados != null:
		var c: Vector2i = Terreno3D.celda_de(position)
		if Terreno3D.es_agua(c) or Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA):
			necesidades.agua += F.AGUA_RECARGA_POR_S * delta


## Fuego nuevo (cada casilla suma una vez mientras arde): cerca, salto; lejos, retroceso; mucho junto, huida.
func _mirar_fuego() -> void:
	_fuego_cerca = 0
	if not teme_fuego():
		return
	var fuego: Dictionary = _fuego_aqui().duplicate()
	for c in _braseros_recien_encendidos():
		fuego[c] = FUEGO_PELIGRO
	var vivas: Dictionary = {}
	var nuevas: Array = []
	var centro: Vector3 = Vector3.ZERO
	var d_min: float = INF
	var p_min: Vector3 = Vector3.ZERO
	for c in fuego:
		if int(fuego[c]) < FUEGO_PELIGRO:
			continue
		var p: Vector3 = Terreno3D.centro_de(c)
		var d: float = Vector2(p.x - position.x, p.z - position.z).length()
		var clave: String = "fuego:%s" % str(c)
		vivas[clave] = true
		if d > F.DIST_LLAMA_LEJOS:
			continue
		_fuego_cerca += 1
		centro += p
		if not necesidades.ya_sumado(clave):
			nuevas.append(clave)
			if d < d_min:
				d_min = d
				p_min = p
	necesidades.olvidar_prefijo("fuego:", vivas)
	if _fuego_cerca == 0:
		necesidades.olvidar("muro_fuego")
	if nuevas.is_empty():
		return
	for clave in nuevas:
		necesidades.marcar(clave)
	if _fuego_cerca >= F.CASILLAS_MURO_FUEGO:
		if necesidades.sumar_miedo("muro_fuego", "muro_fuego"):
			_amenaza(centro / float(_fuego_cerca))
			_pedir_huida()
		return
	necesidades.sumar_miedo("llama_pequena", String(nuevas[0]) + "#")
	necesidades.olvidar(String(nuevas[0]) + "#")
	_amenaza(p_min)
	_pos_llama = p_min
	if d_min <= F.DIST_LLAMA_CERCA:
		arbitro.pedir("susto", _iniciar_susto, _limpiar.bind("susto"))
	else:
		_t_retroceso = 1.5


## Un brasero o una fogata que se ENCIENDE delante de él es una llama pequeña (FICHA §4). Los que ya ardían cuando llegó no le asustan: para el
## resto de enemigos son fuego manso (`FUEGO_FUENTE`: se rodea, no se huye) y para él también hasta que ve uno apagado encenderse.
func _braseros_recien_encendidos() -> Array:
	var res: Array = []
	if not is_inside_tree():
		return res
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		var o: Reactivo3D = n as Reactivo3D
		if o == null or not o.is_inside_tree() or not o.tiene_papel(Reactivo3D.P_FUENTE_FUEGO):
			continue
		var c: Vector2i = Terreno3D.celda_de(o.global_position)
		if not o.esta_ardiendo():
			_braseros_apagados[c] = true
		elif _braseros_apagados.has(c):
			res.append(c)
	return res


## Acorralado = Mid cerca y a la vista, y ningún camino que no pase a su lado lleva lejos de ella.
func _actualizar_acorralado(d: float) -> void:
	_acorralado = false
	if _hay_mid() and not esta_dormido() and d < F.DIST_ACORRALADO and Terreno3D.linea_libre(position, jugador.position):
		if not _hay_salida(jugador.position):
			_acorralado = true
			if necesidades.sumar_miedo("acorralado", "acorralado"):
				_decir("!", Color(1.0, 0.5, 0.2))
				PlayLog.event("gatipedro_acorralado")
	if not _acorralado and d > F.DIST_ACORRALADO + 1.5:
		necesidades.olvidar("acorralado")


## ¿Puede ir, casilla a casilla y sin arrimarse a Mid (PASO_JUNTO_A_MID), hasta una que esté a DIST_SALIDA de ella? Busca unos pocos pasos:
## un pasillo tapado no tiene salida aunque dentro quede sitio para dar un paso de lado.
func _hay_salida(mid: Vector3) -> bool:
	var origen: Vector2i = Terreno3D.celda_de(position)
	var vistas: Dictionary = {origen: true}
	var frente: Array = [origen]
	for paso in range(F.PASOS_SALIDA):
		var siguiente: Array = []
		for c in frente:
			var desde: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
			for v in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = c + v
				if vistas.has(n) or not Terreno3D.en_mapa(n):
					continue
				var p: Vector3 = Terreno3D.centro_de(n, Terreno3D.y_pies(n))
				var lejos: float = Vector2(p.x - mid.x, p.z - mid.z).length()
				if lejos < F.PASO_JUNTO_A_MID or not _puede_estar_desde(desde, p):
					continue
				if lejos >= F.DIST_SALIDA:
					return true
				vistas[n] = true
				siguiente.append(n)
		frente = siguiente
	return false


func _amenaza(origen: Vector3) -> void:
	ultima_pos = origen
	_t_amenaza = TIEMPO_PERDER


func _sin_amenaza() -> bool:
	return _fuego_cerca == 0 and (not _ve_ahora or _t_confiado > 0.0 or _dist(jugador.position) > F.DIST_AMENAZA)


# ---------------------------------------------------------------------------------------------------------------------
#  Decisión
# ---------------------------------------------------------------------------------------------------------------------
func _decidir(delta: float, vel: float) -> void:
	match arbitro.actual:
		"":
			_conducta_libre(delta, vel)
		"fuego":
			_t_fuego -= delta
			_huir(delta, vel)
			if _t_fuego <= 0.0:
				arbitro.acabar("fuego")
				_pedir_huida()
		"huida":
			_conducta_huida(delta, vel)
		"ronroneo":
			if necesidades.banda() >= F.BANDA_ALERTA or (_ve_ahora and _t_confiado <= 0.0 and _dist(jugador.position) < F.DIST_AMENAZA):
				arbitro.acabar("ronroneo")
				_cambiar_estado("alerta")
			elif somnolencia > F.SOMNOLENCIA_DORMIR and miedo < F.MIEDO_MAX_DORMIR:
				arbitro.acabar("ronroneo")
				_pedir_sueno()
		"sueno":
			_t_zz -= delta
			if _t_zz <= 0.0:
				_t_zz = 2.5
				_decir("Zz", Color(0.75, 0.8, 1.0))
			if somnolencia <= F.SOMNOLENCIA_DESPIERTA:
				arbitro.acabar("sueno")
				_cambiar_estado("patrulla")
		"goteo":
			habilidades.paso_goteo(delta)
		"pesadilla":
			habilidades.paso_pesadilla(delta, vel)
		"alimentacion":
			habilidades.paso_alimento(delta, vel)
		"giro":
			if actuacion.usa_reserva:
				pj.poner_rumbo(lerp_angle(_rumbo_ini, _rumbo_fin, clampf(float(actuacion.fotograma) / 18.0, 0.0, 1.0)))


func _conducta_libre(delta: float, vel: float) -> void:
	var banda: int = necesidades.banda()
	if alimentarse():
		return
	if _ve_ahora and banda <= F.BANDA_ALERTA and intentar_goteo():
		return
	if _ve_ahora or _t_amenaza > 0.0 or _t_retroceso > 0.0:
		if banda >= F.BANDA_HUIDA:
			if not intentar_pesadilla():
				_pedir_huida()
			return
		if banda == F.BANDA_DEFENSA:
			if not intentar_lenguetazo():
				_retroceder(delta, vel)
			return
		if banda == F.BANDA_ALERTA or _t_retroceso > 0.0:
			_retroceder(delta, vel)
			return
	if necesidades.hambre < F.HAMBRE_SACIADO and miedo < F.MIEDO_MAX_DORMIR and _sin_amenaza():
		_pedir_ronroneo()
		return
	if somnolencia > F.SOMNOLENCIA_DORMIR and miedo < F.MIEDO_MAX_DORMIR and _sin_amenaza() and _terreno_apto():
		_pedir_sueno()
		return
	if habilidades.intentar_beber():
		return
	if _ve_ahora:
		if necesidades.hambre >= F.HAMBRE_ACECHO and miedo < F.MIEDO_MAX_ACECHO:
			if _dist(jugador.position) <= F.DIST_ACECHO or _dist_de_casa(jugador.position) <= RADIO_CASA:
				_acechar(delta, vel)
			else:
				_observar(jugador.position)
		elif _dist(jugador.position) < F.DIST_ESPACIO:
			_retroceder(delta, vel)
		else:
			_observar(jugador.position)
		return
	if estado == "vuelve":
		_volver(delta, vel)
		return
	if estado != "patrulla":
		_cambiar_estado("vuelve")
		return
	_pasear(delta, vel)


func _terreno_apto() -> bool:
	var c: Vector2i = Terreno3D.celda_de(position)
	return not Terreno3D.es_agua(c) and not _fuego_aqui().has(c)


func _conducta_huida(delta: float, vel: float) -> void:
	var se_calma: bool = _t_amenaza <= 0.0 or (jugador != null and _dist(ultima_pos) > RADIO_SOLTAR) or (necesidades.banda() == F.BANDA_CURIOSA and (not _hay_mid() or _dist(jugador.position) > F.DIST_AMENAZA))
	if se_calma:
		arbitro.acabar("huida")
		_jaula_meta = null
		objetivo = null
		_cambiar_estado("vuelve")
		PlayLog.event("gatopedro_se_calma")
		return
	_huir(delta, vel)


## Huye de la amenaza: a tramos (carrera / parada) salvo en pánico, asustado o con ella encima.
func _huir(delta: float, vel: float) -> void:
	var fuera: Vector3 = position - ultima_pos
	fuera.y = 0.0
	var d_am: float = fuera.length()
	var panico: bool = necesidades.banda() == F.BANDA_PANICO
	var asustado: bool = _t_susto > 0.0
	_t_tramo -= delta
	if _t_tramo <= 0.0:
		if _parado:
			_parado = false
			_t_tramo = TRAMO_CARRERA
		elif not asustado and not panico and d_am > DIST_SIN_PARADA:
			_parado = true
			_t_tramo = TRAMO_PARADA
		else:
			_t_tramo = TRAMO_CARRERA
	if asustado or panico or d_am <= DIST_SIN_PARADA:
		_parado = false
	var directo: Vector3 = fuera.normalized() if d_am > 0.05 else -mirada
	if _parado:
		moviendo = 0
		mirada = -directo                     # quieto, mirando atrás
		return
	_corriendo_ahora = true
	if panico and (_jaula_meta == null or not is_instance_valid(_jaula_meta) or _jaula_meta.ocupada):
		_jaula_meta = _jaula_refugio()
	if _jaula_meta != null and is_instance_valid(_jaula_meta) and not _jaula_meta.ocupada and _correr_a_jaula(delta, vel):
		return
	var dir: Vector3 = _elegir_rumbo(directo, ultima_pos, refugio_mas_cercano() if panico else Vector3.INF)
	if dir == Vector3.ZERO:                  # sin rumbo: se queda mirando a la amenaza
		moviendo = 0
		mirada = -directo
		return
	mirada = dir
	var v: float = VEL_HUIDA * vel * (MULT_SUSTO if asustado else 1.0)
	if _mover_paso(dir * v * delta):
		moviendo = 2
		_vel_real = v
		_rumbo = dir


## La jaula libre más cercana a la que se llega, si está más cerca que su casa o a casa no puede llegar.
func _jaula_refugio() -> JaulaGato3D:
	var mejor: JaulaGato3D = null
	var mejor_d: float = INF
	for j in JaulaGato3D.libres(get_tree()):
		var c: Vector2i = (j as JaulaGato3D).celda
		var p: Vector3 = Terreno3D.centro_de(c)
		var d: float = Vector2(p.x - position.x, p.z - position.z).length()
		if d < mejor_d and (c == Terreno3D.celda_de(position) or _siguiente_hacia(c) != Vector2i(-1, -1)):
			mejor = j
			mejor_d = d
	if mejor == null:
		return null
	var casa_c: Vector2i = Terreno3D.celda_de(casa)
	var a_casa: bool = casa_c == Terreno3D.celda_de(position) or _siguiente_hacia(casa_c) != Vector2i(-1, -1)
	var d_casa: float = Vector2(casa.x - position.x, casa.z - position.z).length()
	return mejor if not a_casa or mejor_d < d_casa else null


## La primera casilla del camino hasta `destino` (búsqueda corta por casillas que puede pisar); (-1,-1) si no llega.
func _siguiente_hacia(destino: Vector2i, pasos: int = 24, sin_sal: bool = false) -> Vector2i:
	var origen: Vector2i = Terreno3D.celda_de(position)
	var primera: Dictionary = {origen: origen}
	var frente: Array = [origen]
	for i in range(pasos):
		var siguiente: Array = []
		for c in frente:
			var desde: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
			for v in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = c + v
				if primera.has(n) or not Terreno3D.en_mapa(n) or not super._puede_estar_desde(desde, Terreno3D.centro_de(n, Terreno3D.y_pies(n))):
					continue
				if sin_sal and _sal_recordada(n):
					continue
				primera[n] = n if c == origen else primera[c]
				if n == destino:
					return primera[n]
				siguiente.append(n)
		frente = siguiente
	return Vector2i(-1, -1)


func _correr_a_jaula(delta: float, vel: float) -> bool:
	var meta_c: Vector2i = _jaula_meta.celda
	var sig: Vector2i = _siguiente_hacia(meta_c)
	if sig == Vector2i(-1, -1):
		return false
	var d: Vector3 = Terreno3D.centro_de(sig, position.y) - position
	d.y = 0.0
	if d.length() < 0.05:
		return true
	_parado = false
	mirada = d.normalized()
	var v: float = VEL_HUIDA * vel
	if _mover_paso(mirada * minf(v * delta, d.length())):
		moviendo = 2
		_vel_real = v
		_rumbo = mirada
	return true


## Para la copia de la pesadilla: pisa lo mismo que él, sin memoria de la sal.
func puede_pisar_copia(desde: Vector3, p: Vector3) -> bool:
	return super._puede_estar_desde(desde, p)


func _dist_de_casa(p: Vector3) -> float:
	return Vector2(p.x - casa.x, p.z - casa.z).length()


## Alerta y retroceso: se aparta andando sin darle la espalda.
func _retroceder(delta: float, vel: float) -> void:
	_cambiar_estado("alerta")
	var origen: Vector3 = jugador.position if _ve_ahora else ultima_pos
	var fuera: Vector3 = position - origen
	fuera.y = 0.0
	if fuera.length() < F.DIST_RETROCESO and fuera.length() > 0.05:
		var dir: Vector3 = _elegir_rumbo(fuera.normalized(), origen)
		var v: float = VEL_RETROCESO * vel
		if dir != Vector3.ZERO and _mover_paso(dir * v * delta):
			moviendo = 1
			_vel_real = v
			mirada = -fuera.normalized()
			_rumbo = dir
			return
	_observar(origen)


func _observar(punto: Vector3) -> void:
	_cambiar_estado("alerta")
	var d: Vector3 = punto - position
	d.y = 0.0
	if d.length() > 0.05:
		_encarar(d.normalized())
	if arbitro.actual == "" and actuacion.secuencia != "alerta":
		actuacion.reproducir("alerta")


## Con hambre busca a Mid: la acecha con la marcha de cinco apoyos hasta tenerla a DIST_ACECHO.
func _acechar(delta: float, vel: float) -> void:
	if _dist(jugador.position) <= F.DIST_ACECHO:
		if not intentar_goteo():
			_observar(jugador.position)
		return
	if actuacion.secuencia == "alerta":
		actuacion.cancelar()
	_cambiar_estado("acecha")
	var dir: Vector3 = _dir_hacia(jugador.position, delta)
	var paso: float = _paso_marcha(delta) * vel
	moviendo = 1
	if dir == Vector3.ZERO:
		return
	mirada = dir
	if paso > 0.0001 and _mover_paso(dir * paso, false, not _ruta.is_empty()):
		_vel_real = paso / delta


## Lo que avanza el cuerpo este fotograma siguiendo la curva del clip de la marcha (no a velocidad constante).
func _paso_marcha(_delta: float) -> float:
	if actuacion.secuencia != "marcha":
		actuacion.reproducir("marcha")
		return 0.0
	var paso: float = F.avance_marcha(actuacion.t) - F.avance_marcha(actuacion.t_prev)
	# 27/12: la distancia del meta ya está en unidades del juego para el gato a su escala de siempre (`escala_ref`); multiplicar además por
	# `pj.scale` lo dejaba 6 veces más lento de lo que anda el clip. Solo se corrige si este gato tiene otra escala que la del meta.
	var escala_ref: float = float(F.marcha().get("escala_ref", 0.0))
	return paso * (pj.scale.x / escala_ref if escala_ref > 0.0 and pj.id == "gatipedro" else 1.0)


func _pasear(delta: float, vel: float) -> void:
	moviendo = 1
	mirada = Vector3(_direccion, 0.0, 0.0)
	# 13/11 (tarea 19): recto si está libre, por ruta si algo corta el camino hasta su punto de paseo.
	var dir_p: Vector3 = _dir_patrulla(delta)
	var por_ruta: bool = not _ruta.is_empty()
	if por_ruta:
		mirada = dir_p
	var paso: float = _paso_marcha(delta) * vel
	var movido: bool = true
	if paso > 0.0001:
		movido = _mover_paso(dir_p * paso, false, por_ruta)
		_vel_real = paso / delta
	var largo: float = paseo_u if paseo_u > 0.0 else DISTANCIA_PATRULLA
	var fuera: bool = absf(position.x - casa.x) >= largo - 0.05 and (position.x - casa.x) * _direccion > 0.0
	if not movido or fuera:
		_direccion *= -1.0
		moviendo = 0
		_encarar(Vector3(_direccion, 0.0, 0.0))


## Con `paseo_u` (pieza `paseo=`) el paseo es más largo, y si en el camino hay sal que ya conoce la RODEA por las casillas de al lado (FICHA §4:
## «busca un rodeo»). Sin `paseo_u`, el paseo de siempre.
func _dir_patrulla(delta: float) -> Vector3:
	if paseo_u <= 0.0:
		return super(delta)
	_ruta.clear()
	var meta := Vector3(casa.x + _direccion * paseo_u, position.y, casa.z)
	var hacia: Vector3 = meta - position
	hacia.y = 0.0
	if _sal_en_medio(meta):
		var sig: Vector2i = _siguiente_hacia(Terreno3D.celda_de(meta), 24, true)
		if sig != Vector2i(-1, -1):
			var d: Vector3 = Terreno3D.centro_de(sig, position.y) - position
			d.y = 0.0
			if d.length() > 0.01:
				return d.normalized()
	return hacia.normalized() if hacia.length() > 0.05 else Vector3(_direccion, 0.0, 0.0)


func _sal_recordada(c: Vector2i) -> bool:
	return _sal_sitios.has(c) and SalNivel.hay_seca(get_tree(), c)


func _sal_en_medio(meta: Vector3) -> bool:
	if _sal_sitios.is_empty():
		return false
	var n: int = maxi(1, int(ceil(position.distance_to(meta) / 0.3)))
	for i in range(1, n + 1):
		if _sal_recordada(Terreno3D.celda_de(position.lerp(meta, float(i) / float(n)))):
			return true
	return false


func _volver(delta: float, vel: float) -> void:
	var h: Vector3 = casa - position
	h.y = 0.0
	if h.length() < 0.25:
		_cambiar_estado("patrulla")
		return
	if actuacion.activa():
		actuacion.cancelar()
	mirada = h.normalized()
	moviendo = 1
	_vel_real = VEL_VUELTA * vel
	var dir_v: Vector3 = _dir_hacia(casa, delta) if PATRULLA_POR_RUTA else h.normalized()
	if not _ruta.is_empty():
		mirada = dir_v
	if not _mover_paso(dir_v * _vel_real * delta, false, not _ruta.is_empty()):
		_cambiar_estado("patrulla")


## Entre los rumbos posibles (el directo contra la amenaza y giros de hasta 180°) elige el que se pueda pisar y deje más lejos de ella,
## sin alejarse más de RADIO_CASA de su sitio. Con la amenaza encima no vale un rumbo que la acerque. ZERO si no hay ninguno.
func _elegir_rumbo(directo: Vector3, origen: Vector3, refugio: Vector3 = Vector3.INF) -> Vector3:
	var mejor: Vector3 = Vector3.ZERO
	var mejor_p: float = -INF
	var d_ahora: float = Vector2(position.x - origen.x, position.z - origen.z).length()
	for a in ANGULOS_HUIDA:
		var dir: Vector3 = directo.rotated(Vector3.UP, deg_to_rad(float(a)))
		var p1: Vector3 = position + dir * AVANCE_SONDEO
		if not _puede_estar(p1):
			continue
		if d_ahora < F.DIST_ACORRALADO and Vector2(p1.x - origen.x, p1.z - origen.z).length() < d_ahora - 0.1:
			continue
		var p2: Vector3 = position + dir * 2.3
		var punt: float = Vector2(p2.x - origen.x, p2.z - origen.z).length()
		if not _puede_estar(p2):
			punt -= 1.5                      # pasa la primera sonda pero la segunda da en pared: callejón probable
		punt -= 0.25 * maxf(0.0, Vector2(p2.x - casa.x, p2.z - casa.z).length() - RADIO_CASA)
		if refugio != Vector3.INF:
			punt -= 0.5 * Vector2(p2.x - refugio.x, p2.z - refugio.z).length()
		punt -= 0.01 * absf(float(a))        # a igualdad, el más directo
		if _rumbo != Vector3.ZERO:
			punt += 0.6 * dir.dot(_rumbo)    # histéresis
		if punt > mejor_p:
			mejor_p = punt
			mejor = dir
	return mejor


## Recuerda la sal: andando (con la lengua fuera) la rodea; corriendo, pasa por encima.
func _puede_estar_desde(desde: Vector3, p: Vector3, empujado: bool = false, por_ruta: bool = false) -> bool:
	if not empujado and not _corriendo_ahora and not _sal_sitios.is_empty():
		var c: Vector2i = Terreno3D.celda_de(p)
		var s: SalNivel = SalNivel.en(get_tree(), c) if is_inside_tree() else null
		if _sal_sitios.has(c) and (s == null or not s.diluida) and c != Terreno3D.celda_de(desde):
			return false
	return super(desde, p, empujado, por_ruta)


## Media vuelta parado: con más de 150° por girar, el clip Giro180.
func _encarar(dir: Vector3) -> void:
	var destino: float = atan2(dir.x, dir.z)
	if moviendo == 0 and arbitro.actual == "" and absf(angle_difference(pj.rumbo(), destino)) > deg_to_rad(150.0):
		_rumbo_ini = pj.rumbo()
		_rumbo_fin = destino
		arbitro.pedir("giro", actuacion.reproducir.bind("giro180"), _limpiar.bind("giro180"))
	mirada = dir


func _cambiar_estado(nuevo: String) -> void:
	if estado == nuevo:
		return
	PlayLog.event("gatipedro_conducta", {"de": estado, "a": nuevo, "miedo": snappedf(miedo, 1.0)})
	estado = nuevo


func _decir(txt: String, color: Color) -> void:
	flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0), txt, color)


# ---------------------------------------------------------------------------------------------------------------------
#  Acciones
# ---------------------------------------------------------------------------------------------------------------------
func _limpiar(secuencia: String) -> void:
	if actuacion.secuencia == secuencia:
		actuacion.cancelar()
	if secuencia == "ronroneo":
		_parar_ronroneo()
	elif secuencia == "sal":
		_sal_probando = false
	habilidades.limpiar(secuencia)


func _pedir_huida() -> bool:
	return arbitro.pedir("huida", _iniciar_huida)


func _iniciar_huida() -> void:
	actuacion.cancelar()
	_cambiar_estado("huye")
	if _hay_mid():
		objetivo = jugador
	_parado = false
	_t_tramo = TRAMO_CARRERA
	_t_amenaza = TIEMPO_PERDER
	_decir("!", Color(1, 0.85, 0.2))
	Sfx3D.play(self, snd_alerta)
	PlayLog.event("gatopedro_huye", {"miedo": snappedf(miedo, 1.0)})


func _iniciar_fuego() -> void:
	_t_fuego = T_SUSTO
	_t_susto = T_SUSTO
	_iniciar_huida()


func _iniciar_susto() -> void:
	_cambiar_estado("susto")
	actuacion.reproducir("susto")
	_decir("!", Color(1, 0.6, 0.2))
	Sfx3D.play(self, snd_alerta)


func _pedir_ronroneo() -> bool:
	return arbitro.pedir("ronroneo", _iniciar_en_bucle.bind("ronroneo", "ronronea"), _limpiar.bind("ronroneo"))


func _pedir_sueno() -> bool:
	_t_zz = 0.0
	return arbitro.pedir("sueno", _iniciar_en_bucle.bind("dormido", "duerme"), _limpiar.bind("dormido"))


func _iniciar_en_bucle(secuencia: String, nuevo_estado: String) -> void:
	objetivo = null
	_cambiar_estado(nuevo_estado)
	actuacion.reproducir(secuencia)


func _al_pose(secuencia: String, pose: Dictionary) -> void:
	if secuencia == "susto":
		if pose["ev"] == "salto":
			arbitro.saltar(true)          # en el aire: lo que llegue espera a que aterrice
		elif pose["ev"] == "aterrizaje":
			arbitro.saltar(false)
	elif secuencia == "marcha" and pose["ev"] == "planta":
		dejar_huella()
	elif secuencia == "sal" and _sal_probando and pose["ev"] == "sobresalto":
		_efecto_sal()
	habilidades.al_pose(secuencia, pose)


func _al_terminar(secuencia: String) -> void:
	habilidades.al_terminar(secuencia)
	match secuencia:
		"capturado":
			_retirar_cuerpo()
		"giro180":
			pj.poner_rumbo(_rumbo_fin)
			arbitro.acabar("giro")
		"susto":
			arbitro.acabar("susto")
			intentar_estornudo(_pos_llama)     # tras aterrizar: la llama pequeña, a estornudos
		"sal", "goteo", "lenguetazo", "estornudo", "pesadilla", "despertar":
			arbitro.acabar(secuencia)


# ---------------------------------------------------------------------------------------------------------------------
#  Sueño y ruido
# ---------------------------------------------------------------------------------------------------------------------
func esta_dormido() -> bool:
	return arbitro.actual == "sueno"


## Despertar brusco (ruido intenso): sale del sueño, clip Despertar y queda alerta.
func despertar(origen: Vector3) -> void:
	if not esta_dormido():
		return
	arbitro.acabar("sueno")
	somnolencia -= F.SOMNOLENCIA_AL_DESPERTAR
	miedo = maxf(miedo, F.MIEDO_AL_DESPERTAR)
	_amenaza(origen)
	_cambiar_estado("alerta")
	_decir("!", Color(1, 0.85, 0.2))
	Sfx3D.play(self, snd_alerta)
	PlayLog.event("gatipedro_despierta")
	arbitro.pedir("despertar", actuacion.reproducir.bind("despertar"), _limpiar.bind("despertar"))


func _mover_oreja() -> void:
	if _t_oreja > 0.0:
		return
	_t_oreja = 2.0
	orejas_movidas += 1
	_decir("…", Color(0.8, 0.8, 0.8))
	PlayLog.event("gatipedro_oreja")


func oir_ruido(intenso: bool, origen: Vector3) -> void:
	if muerto:
		return
	if esta_dormido():
		if intenso:
			despertar(origen)
		else:
			_mover_oreja()
	elif arbitro.actual == "" and moviendo == 0:
		var d: Vector3 = origen - position
		d.y = 0.0
		if d.length() > 0.05:
			mirada = d.normalized()
			_decir("?", Color(0.5, 0.9, 1.0))


func oir(pos: Vector3, alcance: float = ALCANCE_RUIDO) -> bool:
	if muerto:
		return false
	var d: float = _dist(pos)
	if d > alcance:
		return false
	ruidos_oidos += 1
	pista_oido = pos
	oir_ruido(d <= alcance * F.RUIDO_FRACCION_INTENSA, pos)
	return true


func oir_impacto(origen: Vector3, radio: float, audicion: float = 1.0) -> bool:
	if muerto or radio <= 0.0 or audicion <= 0.0 or not origen.is_finite() or _dist(origen) >= radio * audicion:
		return false
	oir_ruido(_dist(origen) <= radio * audicion * F.RUIDO_FRACCION_INTENSA, origen)
	return true


## El aviso de un compañero no es cosa de gatos.
func recibir_aviso(_punto: Vector3) -> bool:
	return false


func _al_glifo(activo: bool) -> void:
	if not activo:
		necesidades.olvidar("mid_glifo")
		return
	if muerto or esta_dormido() or not _hay_mid() or not _ve(RADIO_DETECCION):
		return
	necesidades.sumar_miedo("mid_glifo", "mid_glifo")
	_t_confiado = 0.0
	intentar_lenguetazo()


func _al_lanzar(_elemento: String, _forma: String, _n: int) -> void:
	if not muerto and _hay_mid() and esta_dormido() and _dist(jugador.position) <= F.DIST_OIDO_HECHIZO:
		despertar(jugador.position)


# ---------------------------------------------------------------------------------------------------------------------
#  Golpes: no le quitan vida, le dan miedo
# ---------------------------------------------------------------------------------------------------------------------
func golpe(hechizo: Hechizo, direccion: Vector3) -> void:
	if muerto or hechizo == null:
		return
	_en_golpe = true
	super.golpe(hechizo, direccion)       # estados (arde, hielo, empujón…) como cualquiera; el daño se lo come `receive_damage`
	_en_golpe = false
	_impacto(hechizo.elemento)


## Todo daño que llegue por otra vía (caída, arco, zona, golpe de cuerpo) es un impacto; los tics continuos no cuentan.
func receive_damage(cantidad: float, _desde_nivel: int = 0) -> void:
	if muerto or cantidad <= 0.0 or _en_golpe or _dano_continuo:
		return
	_impacto("")


func _impacto(elemento: String) -> void:
	if muerto:
		return
	_impactos += 1
	_t_sin_impacto = 0.0
	necesidades.sumar_miedo("impacto_directo", "impacto:%d" % _impactos)
	necesidades.olvidar("impacto:%d" % _impactos)
	if _hay_mid():
		_amenaza(jugador.position)
	_t_susto = T_SUSTO
	if elemento == "fuego":
		if arbitro.actual == "fuego":
			_t_fuego = T_SUSTO
		arbitro.pedir("fuego", _iniciar_fuego)
	else:
		_pedir_huida()
	PlayLog.event("gatipedro_impacto", {"elemento": elemento, "miedo": snappedf(miedo, 1.0)})


## Contrato A3 de enemigos: arde, se moja, se hiela, se aturde y sale empujado como cualquiera; no pierde vida con el rayo ni se ahoga.
func reacciones_soportadas() -> PackedStringArray:
	return PackedStringArray(["quemado", "mojado", "congelado", "empujado", "aturdido"])


## No se ahoga ni se despeña: reaparece en su casa.
func _hundirse(_c: Vector2i) -> void:
	_escapar_a_casa("agua")


func _caer_a_sima(_c: Vector2i) -> void:
	_escapar_a_casa("sima")


func _escapar_a_casa(motivo: String) -> void:
	position = Vector3(casa.x, Terreno3D.y_pies(Terreno3D.celda_de(casa)), casa.z)
	_empuje = Vector3.ZERO
	_fase_empuje = FASE_NINGUNA
	_cae_desde = -INF
	arbitro.cancelar_todo()
	actuacion.cancelar()
	_t_amenaza = 0.0
	objetivo = null
	_cambiar_estado("patrulla")
	PlayLog.event("gatipedro_escapa", {"de": motivo})


func olvidar_pelea() -> void:
	if muerto:
		return
	super()
	arbitro.cancelar_todo()
	actuacion.cancelar()
	necesidades.reiniciar()
	_sal_sitios.clear()
	_t_amenaza = 0.0
	_ocultar_barras()
	_aplicar_inicio()


# ---------------------------------------------------------------------------------------------------------------------
#  Captura
# ---------------------------------------------------------------------------------------------------------------------
func puede_capturarse() -> bool:
	return not muerto and not _atrapado and not arbitro.en_salto and (esta_dormido() or _t_vulnerable > 0.0 or _acorralado)


func capturar() -> bool:
	if not puede_capturarse():
		return false
	return arbitro.pedir("captura", _iniciar_captura)


func _iniciar_captura() -> void:
	_atrapado = true
	muerto = true                          # para vigías, puertas y cuentas, está vencido
	estado = "capturado"
	collision_layer = 0
	monitorable = false
	remove_from_group("combate3d")
	remove_from_group(PistaProximidad.GRUPO)
	if habilidades.copia != null and is_instance_valid(habilidades.copia):
		habilidades.copia.deshacer()
	_quitar_aviso()
	_parar_ronroneo()
	_actualizar_iconos_estado(false)
	if pj != null:
		pj.apagar_sombra()
	_aplicar_tinte(tinte)
	_destello_pintar(false)
	actuacion.reproducir("capturado")
	Sfx3D.play(self, snd_muere)
	_decir("¡Atrapado!", Color(1.0, 0.85, 0.35))
	_soltar_botin()                        # el premio de siempre: oro, tabla y tinta
	Flags.i().poner(FLAG_CAPTURADO)
	PlayLog.event("gatipedro_capturado", {"miedo": snappedf(miedo, 1.0)})
	Estado.i().enemigo_muerto.emit(Vector2(position.x, position.z), nombre)
	capturado.emit()


func _a_mano() -> bool:
	return puede_capturarse() and _hay_mid() and not jugador.bloqueado and _dist(jugador.position) <= F.DIST_CAPTURA


func accion_pista() -> String:
	return "Atrapar" if _a_mano() else ""


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("interactuar") and not evento.is_echo() and _a_mano():
		capturar()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------------------------------------------------
#  Ganchos de la segunda tanda
# ---------------------------------------------------------------------------------------------------------------------
## Hay sal en `casilla`: si le toca con la lengua fuera (pegado, sin correr), salta la secuencia.
func sal_en(casilla: Vector2i) -> bool:
	var c: Vector2i = Terreno3D.celda_de(position)
	if muerto or _corriendo_ahora or maxi(absi(c.x - casilla.x), absi(c.y - casilla.y)) > 1:
		return false
	if not tocar_sal():
		return false
	_sal_sitios[casilla] = true
	return true


## `probando`: la ve venir andando y primero la olfatea y la lame (poses 01-02); el susto llega con la 03. Sin ella, el contacto ya ha ocurrido.
func tocar_sal(probando: bool = false) -> bool:
	if muerto:
		return false
	return arbitro.pedir("sal", _iniciar_sal.bind(probando), _limpiar.bind("sal"))


func _iniciar_sal(probando: bool) -> void:
	_cambiar_estado("sal")
	_sal_probando = probando
	actuacion.reproducir("sal", 1 if probando else 3)
	if not probando:
		_efecto_sal()


func _efecto_sal() -> void:
	_sal_probando = false
	_t_vulnerable = F.T_VULNERABLE_SAL
	var clave: String = "sal:%s" % str(Terreno3D.celda_de(position))
	necesidades.sumar_miedo("sal", clave)
	necesidades.olvidar(clave)
	_amenaza(position)
	_decir("!", Color(0.95, 0.95, 1.0))
	PlayLog.event("gatipedro_sal")


func intentar_goteo() -> bool:
	return habilidades.intentar_goteo()


func intentar_lenguetazo() -> bool:
	return habilidades.intentar_lenguetazo()


func intentar_estornudo(objetivo_estornudo: Vector3) -> bool:
	return habilidades.intentar_estornudo(objetivo_estornudo)


func intentar_pesadilla() -> bool:
	return habilidades.intentar_pesadilla()


func alimentarse() -> bool:
	return habilidades.alimentarse()


## Un apoyo de la marcha: las patas (una a cada lado) y la marca húmeda de la lengua.
func dejar_huella() -> void:
	if muerto or not is_inside_tree():
		return
	var r: GatipedroRastro3D = GatipedroRastro3D.de(mundo)
	if r == null:
		return
	var frente := Vector3(mirada.x, 0.0, mirada.z).normalized()
	var mojado: bool = _mojado()
	r.apoyo(position, frente, mojado)
	r.lengua(position + frente * F.LENGUA_APOYO_U, frente, mojado)


func refugio_mas_cercano() -> Vector3:
	var j: JaulaGato3D = _jaula_refugio() if is_inside_tree() else null
	return Terreno3D.centro_de(j.celda, Terreno3D.y_pies(j.celda)) if j != null else casa


## Encerrado se queda dentro, a la vista y quieto; capturado a mano, desaparece.
func _retirar_cuerpo() -> void:
	if jaula != null:
		actuacion.cancelar()
		if pj != null and is_instance_valid(pj):
			pj.set_velocidad_animacion(1.0)
			pj.jugar("idle")
		return
	super()


# ---------------------------------------------------------------------------------------------------------------------
#  Sonido y aspecto
# ---------------------------------------------------------------------------------------------------------------------
func _actualizar_ronroneo(_delta: float) -> void:
	var debe: bool = RONRONEO_ACTIVO and not muerto and arbitro.actual == "ronroneo"
	if debe and (_ronroneo == null or not is_instance_valid(_ronroneo)):
		_ronroneo = Sfx3D.ambiente(self, "gato_ronroneo")
	elif not debe:
		_parar_ronroneo()


func _parar_ronroneo() -> void:
	if _ronroneo != null and is_instance_valid(_ronroneo):
		Sfx3D.parar(_ronroneo)
	_ronroneo = null


func _animar() -> void:
	if _fase_empuje != FASE_NINGUNA or congelado > 0.0 or stun_timer > 0.0 or anim_orden != "":
		super._animar()
		return
	if _t_anim > 0.0:
		return
	if moviendo == 0 and arbitro.actual != "giro" and mirada.length() > 0.01 and estado in ["huye", "alerta"]:
		pj.mirar(mirada, 0.1)
	if moviendo > 0 and mirada.length() > 0.01:
		pj.mirar(mirada, 0.05)
	if actuacion.activa():
		actuacion.mantener_visual()
		return
	pj.ritmo = ritmo()
	pj.set_velocidad_animacion(1.0)
	pj.jugar("idle" if moviendo == 0 else ("run" if moviendo == 2 else "walk"))
	if moviendo > 0 and _vel_real > 0.0:
		var ref: float = ZANCADA_RUN if moviendo == 2 else ZANCADA_WALK
		pj.set_velocidad_animacion(clampf(_vel_real / ref, 0.4, 2.5))


## Sin barra de vida ni nombre: no hay nada que gastar.
func _dibujar_estado(delta: float) -> void:
	super(delta)
	_ocultar_barras()


## También al nacer: uno congelado por lejanía no llega a dibujar su estado y se quedaba con la barra verde puesta.
func _ocultar_barras() -> void:
	for n in [_barra_fondo, _barra_perdida, _barra_vida, _nombre_etiqueta, _marca_debil]:
		if n != null:
			(n as Node3D).visible = false

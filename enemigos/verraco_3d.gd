class_name Verraco3D
extends Node3D

## X2 de docs/PLAN_COMBATE_2026-11-22.md · EL VERRACO (docs/ENEMIGOS_MITOLOGIA_2026-11-22.md §2; Pablo, 22/11: «Sí, ese orden»). Dueño: Juego. PLACEHOLDER de primitivas, como el dragón.
##
## Un jabalí vivo con ARMADURA puesta (barda de cuero, hueso y tablas atada con correas). Filosofía (§0, del jefe sombra de Mystralia, O27): con la armadura puesta no hay daño; la ventana la abre el entorno.
##   · ACECHA: mira a la jugadora. Si la ve en línea libre y a ≤ VISTA_CASILLAS, se prepara.
##   · POSE (C25, A5): pezuña y cabeza baja, QUIETO, POSE_S; una línea en el suelo (`AvisoAtaque3D.rectangulo`, ventana de esquiva de 0,25 s del cuerpo a cuerpo).
##     Si en ese tiempo aparece una BARRERA NUEVA en su línea, FRENA y no embiste (hay que ponerla cuando ya ha arrancado: la tierra tarda 0,70 s en salir, C18).
##     27/12 (R4, `Balance.JABALI_CHOCA`): ya no frena: arranca contra ella y CHOCA. La barda aguanta `Balance.JABALI_GOLPES_BARDA` golpes y el choque contra el muro de fuego
##     cuenta 2 (dos muros la tiran). Una barrera puesta ANTES de la pose sigue haciendo que no embista.
##   · EMBISTE en línea recta a VEL_EMBESTIDA hasta la jugadora + PASADA_CASILLAS. Si choca contra algo SÓLIDO (pared, columna, barrera de tierra) queda ATURDIDO ATURDIDO_S;
##     si no choca, se para y vuelve a acechar. Sobre suelo MOJADO patina y sigue (hasta PATINA_EXTRA_CASILLAS más): se estrella más lejos de lo que calculaba.
##     A la jugadora que pilla la hiere (DANO_EMBESTIDA) y la aparta (la voltereta la libra).
##   · CON ARMADURA (estado inicial): ningún hechizo, del elemento que sea, le hace daño (golpe sordo y «Armadura», lo ineficaz, C20). Cada choque le arranca UNA placa
##     (`placas_rotas`, de PLACAS: testuz, lomo, flancos). Al último choque CAE LA ARMADURA (`sin_armadura`, señal `expuesto`) y NO vuelve: solo `reiniciar` la devuelve.
##   · SIN ARMADURA: cualquier hechizo le hace daño, ×1; mientras está ATURDIDO, ×MULT_NUCLEO. Sigue acechando y embistiendo igual; si choca contra algo sólido
##     recibe DANO_CHOQUE y queda aturdido. El agua sigue haciéndolo patinar, con o sin armadura.
## Al morir la jugadora vuelve como al empezar (`reiniciar`, G1).

signal embiste
signal choca(placas: int)
signal frena
signal expuesto
signal derrotado
signal se_agrieta                             ## el primer golpe de su debilidad (piedra + tierra, madera + fuego)

enum Fase { ACECHA, POSE, EMBISTE, ATURDIDO, MUERTO }

static var VIDA: float = 90.0
static var VISTA_CASILLAS: float = 7.0
static var POSE_S: float = 0.6
static var VEL_EMBESTIDA: float = 9.0          ## u/s
static var PASADA_CASILLAS: float = 2.0       ## cuánto se pasa de donde estaba ella si no choca
static var PATINA_EXTRA_CASILLAS: float = 4.0 ## lo más que alarga la embestida el suelo mojado
static var ATURDIDO_S: float = 2.0
static var REPOSO_S: float = 1.2              ## tras una embestida sin choque o un frenazo, antes de volver a prepararse
static var PLACAS: int = 3                    ## choques que aguanta la armadura (una placa por choque)
static var MULT_NUCLEO: float = 1.5
static var DANO_EMBESTIDA: float = 25.0
static var EMPUJE_JUGADORA: float = 2200.0    ## la unidad de `Jugador3D.push` (la del 2D)
static var DANO_CHOQUE: float = 20.0           ## lo que se hace al chocar sin armadura
static var DANO_BARRERA: float = 40.0         ## lo que le quita a la barrera contra la que se estrella
static var TEMBLOR_CHOQUE: float = 0.45
## 30/11: el cuerpo es el jabalí de Meshy (arte/modelos/jabali.glb, esqueleto «Wolf» del loberno ajustado, herramientas/rig/rigar_jabali.py).
## false = el jabalí de primitivas de antes. La barda sigue siendo de cajas hasta que lleguen las piezas de Meshy.
static var MODELO_JABALI: bool = true
static var LARGO_MODELO: float = 2.5          ## u, del hocico a la punta de la cola
static var VEL_CLIP_GALOPE: float = 1.6       ## velocidad del clip Gallop durante la embestida
## Clip de cada fase (nombres del GLB). ATURDIDO encadena el golpe con la cabeza caída (26/12: antes, con el reposo, y a los 0,67 s de los 2 parecía recuperado).
const ATURDIDO_CAIDA: Vector2 = Vector2(0.75, 2.2)    ## s de Idle_2_HeadLow con la cabeza abajo; se repite lo que dure el aturdimiento
static var CLIPS: Dictionary = {"acecha": "Idle", "pose": "Idle_2_HeadLow", "embiste": "Gallop", "aturdido": "Idle_HitReact1", "muerto": "Death", "pasta": "Eating"}
## 26/12 (fase 4 del pulido): la postura propia sobre los clips del lobo: escarba, embiste con la testuz, frena y choca (`PoseBestia3D`; interruptor, `PoseBestia3D.ACTIVA`).
var _postura: PoseBestia3D = null
var _cornada_t: float = -1.0             ## s desde que alcanzó a la jugadora en esta embestida (< 0: no la ha tocado)
var _frena_t: float = -1.0               ## s desde que se paró sin chocar (< 0: no frena)
var _zurda: bool = false                 ## escarba con la izquierda: la pezuña que queda del lado de la cámara (la otra la tapa el cuerpo)
var _raspadas: int = 0                   ## pasadas de pezuña que ya han levantado polvo
var _lejos: bool = false                 ## la jugadora no está a la vista (o no hay): hocica
const RUTA_MODELO: String = "res://arte/modelos/jabali.glb"
## 30/11: la barda es de MADERA o de PIEDRA (piezas de Meshy encajadas en el jabalí, herramientas/rig/encajar_barda.py, colgadas de los huesos).
## Cada una tiene una debilidad: el 1.er golpe de ese elemento la agrieta (piedra: modelo agrietado; madera: se chamusca) y el
## GOLPES_DEBILIDAD-ésimo la tira entera (queda sin armadura, como al último choque). Los demás elementos siguen sin hacerle nada.
## 27/12 (R4): con `Balance.JABALI_CHOCA` hacen falta `Balance.JABALI_GOLPES_BARDA` (ver `golpes_que_aguanta`).
static var BARDA_POR_DEFECTO: String = "madera"      # 18/12 (Pablo: «usa la versión con madera para el jabali»): antes «piedra». La de piedra sigue con `barda=piedra`
static var GOLPES_DEBILIDAD: int = 2
const DEBILIDAD: Dictionary = {"madera": "fuego", "piedra": "tierra"}
const RUTA_BARDA: String = "res://arte/modelos/barda_%s.glb"              ## piezas «testera», «lomera», «flanquera» (la izquierda)
const RUTA_BARDA_GRIETAS: String = "res://arte/modelos/barda_%s_grietas.glb"
## Hueso del que cuelga cada pieza, en el orden en que se caen con los choques (la testera, que es la que choca, la última).
const HUESO_PIEZA: Dictionary = {"flanquera": "Torso", "lomera": "Torso", "testera": "Head"}
const ORDEN_PIEZAS: Array = ["flanquera", "lomera", "testera"]
static var COLOR_CHAMUSCADO: Color = Color(0.05, 0.02, 0.01, 0.78)   ## capa sobre la madera tras el 1.er golpe de fuego (alfa = cuánto se oscurece)
## Cómo caen las piezas sueltas (clase PiezaSuelta, abajo):
static var PIEDRA_REPOSO_S: float = 0.7        ## s que la piedra se queda en el suelo antes de desmoronarse en polvo
static var MADERA_ARDE_S: float = 3.0          ## s que arde la madera en el suelo antes de consumirse
static var MADERA_ARDE_SIEMPRE: bool = false   ## false = solo arde si la barda ya recibió fuego; true = toda pieza de madera que cae se prende
static var LLAMA_PIEZA: float = 0.42           ## escala de la lamida de FuegoToy sobre cada pieza (1 = 0,9 u de alto)
## El jabalí chamuscado al soltar la madera ardiendo (solo se ve):
static var QUEMADO_S: float = 6.0              ## s que le dura (0 = nunca)
static var QUEMADO_OSCURO: float = 0.4         ## cuánto oscurece la piel al principio (alfa de la capa)
## [hueso, cuánto sube sobre él (u), escala de la lamida]: dos lamidas pequeñas en el lomo
static var LENGUAS_QUEMADO: Array = [["Torso2", 0.42, 0.30], ["Back", 0.38, 0.24]]
const VfxPuzle = preload("res://presentacion/vfx_puzle_3d.gd")
const Balance = preload("res://nucleo/balance_combate.gd")   ## 27/12 (R4)
const ANCHO_LINEA: float = 0.55               ## media anchura de la línea del suelo y de su golpe
const RADIO_CUERPO: float = 0.75
const COLOR_CERDA: Color = Color(0.27, 0.18, 0.12)          ## cerda marrón oscuro
const COLOR_PLACA: Color = Color(0.72, 0.55, 0.36)          ## cuero claro de la barda
const COLOR_DANO: Color = Color(1.0, 0.55, 0.15)

var fase: int = Fase.ACECHA
var vida: float = VIDA
var vida_max: float = VIDA
var placas_rotas: int = 0
var sin_armadura: bool = false                ## cae al último choque y solo `reiniciar` la devuelve
var celda: Vector2i = Vector2i.ZERO
var casa: Vector3 = Vector3.ZERO
var dir: Vector3 = Vector3(0, 0, 1)
var _mundo: Node = null
var _t: float = 0.0
var _libre_u: float = 0.0                     ## en la pose: distancia libre por delante (para notar una barrera nueva)
var _queda_u: float = 0.0                     ## en la embestida: lo que le queda por recorrer
var _patinado_u: float = 0.0
var _hirio: bool = false
var _aviso: AvisoAtaque3D = null
var _lanz: Lanzador3D = null
# Para las pruebas
var embestidas: int = 0
var choques: int = 0
var frenazos: int = 0
var patinazos: int = 0
var golpes_sin_efecto: int = 0
var golpes_dano: int = 0
var golpes_jugadora: int = 0
var reinicios: int = 0
var ultimo_choque: String = ""

var _raiz: Node3D = null
var _cabeza: Node3D = null
var _placas: Array[Node3D] = []              ## testuz, lomo, flancos: una se oculta por choque
var _mat: StandardMaterial3D = null
var _cuerpo: CuerpoVerraco = null
var _mareo: MeshInstance3D
var _destello: float = 0.0
var _modelo: Node3D = null                   ## el jabalí de Meshy (null = primitivas)
var _ap: AnimationPlayer = null
var _mallas_modelo: Array[MeshInstance3D] = []
var _mat_destello: StandardMaterial3D = null
var clip_actual: String = ""                 ## para las pruebas
var barda: String = ""                        ## «madera» o «piedra»
var golpes_debilidad: int = 0
var agrietada: bool = false
var _piezas_sanas: Array[MeshInstance3D] = []
var _piezas_grietas: Array[MeshInstance3D] = []
var _reaccion_barda: ShaderMaterial
var _pulso_barda: Tween
var quemado_t: float = 0.0                    ## > 0 mientras el jabalí sigue chamuscado (madera)
var _lenguas_quemado: Array = []
var _brasas_quemado: GPUParticles3D = null
var _mat_quemado: StandardMaterial3D = null


## El cuerpo que reciben los hechizos (capa de reactivos, como los cristales del dragón).
class CuerpoVerraco extends Area3D:
	var verraco: Verraco3D = null

	func montar(v: Verraco3D) -> void:
		verraco = v
		monitoring = false
		monitorable = true
		collision_mask = 0
		collision_layer = Lanzador3D.CAPA_REACTIVO
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(1.3, 2.4, 1.9)
		forma.shape = caja
		forma.position = Vector3(0.0, 1.2, 0.0)
		add_child(forma)

	func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if verraco != null:
			verraco.on_spell_hit(rune_data, direccion, hechizo)

	func spell_reacts(_r: RuneData, _d: Vector3 = Vector3.ZERO, _h: Hechizo = null) -> bool:
		return verraco != null and verraco.fase != Verraco3D.Fase.MUERTO

	func carried_element() -> RuneData:
		return null


## Lo monta la pieza `verraco` de Puzle3D: en la casilla `p_celda`, mirando hacia `p_mira` (n, e, s, o).
func preparar(p_celda: Vector2i, p_mira: String, p_vida: float, p_mundo: Node, p_barda: String = "") -> void:
	celda = p_celda
	_mundo = p_mundo
	barda = p_barda if DEBILIDAD.has(p_barda) else BARDA_POR_DEFECTO
	vida = p_vida if p_vida > 0.0 else VIDA
	vida_max = vida
	match p_mira:
		"n": dir = Vector3(0, 0, -1)
		"e": dir = Vector3(1, 0, 0)
		"o": dir = Vector3(-1, 0, 0)
		_: dir = Vector3(0, 0, 1)
	casa = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda)) if Terreno3D.en_mapa(celda) else Vector3.ZERO
	position = casa
	_construir()
	_orientar()


func _ready() -> void:
	add_to_group("verraco")


func lanzador() -> Lanzador3D:
	if _lanz == null or not is_instance_valid(_lanz):
		_lanz = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null
	return _lanz


func jugadora() -> Node3D:
	var l: Lanzador3D = lanzador()
	return l.jugador as Node3D if l != null and l.jugador != null and is_instance_valid(l.jugador) else null


# ---------------------------------------------------------------------------------------------------------------------
#  Marcha
# ---------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_t += delta
	_destello = maxf(0.0, _destello - delta)
	match fase:
		Fase.ACECHA:
			_acechar()
		Fase.POSE:
			_pose()
		Fase.EMBISTE:
			_embestir(delta)
		Fase.ATURDIDO:
			if _t >= ATURDIDO_S:
				_cambiar(Fase.ACECHA)
	_animar(delta)
	_seguir_quemado(delta)
	if fase == Fase.ATURDIDO:
		_mareo = FeedbackReaccion3D.mareo(self, _mareo, 1.72, ATURDIDO_S - _t, delta)


func _cambiar(nueva: int) -> void:
	if nueva != Fase.ATURDIDO and _mareo != null:
		_mareo = FeedbackReaccion3D.mareo(self, _mareo, 0.0, 0.0, 0.0)
	_frena_t = 0.0 if fase == Fase.EMBISTE and nueva == Fase.ACECHA else -1.0
	_cornada_t = -1.0
	_raspadas = 0
	if nueva == Fase.POSE:
		_zurda = _lado_de_la_camara()
	fase = nueva
	_t = 0.0


## Mira a la jugadora; si la ve en línea libre, a tiro, y sin barrera en medio, se prepara (pose + línea en el suelo).
func _acechar() -> void:
	var j: Node3D = jugadora()
	# 15/12/2026 (Pablo: «sí, primero A + B»): sin nadie a la vista, hocica (clip «Eating» del jabalí, que no usaba nadie) en vez de quedarse en el reposo.
	_lejos = j == null or bool(j.get("muerto")) or Vector2(j.global_position.x - global_position.x, j.global_position.z - global_position.z).length() > VISTA_CASILLAS * Terreno3D.casilla
	if j == null or bool(j.get("muerto")) or _t < REPOSO_S:
		return
	var rel: Vector3 = j.global_position - global_position
	rel.y = 0.0
	if rel.length() < 0.2 or rel.length() > VISTA_CASILLAS * Terreno3D.casilla:
		return
	dir = rel.normalized()
	_orientar()
	if not Terreno3D.linea_libre(global_position, j.global_position):
		return
	if Balance.JABALI_CHOCA and _barrera_encima() != Vector3.INF:
		return                                           # 27/12 (R4): una barrera ya puesta entre su centro y el morro tampoco le deja prepararse
	var libre: float = _libre_hasta(maxf(rel.length() + (PASADA_CASILLAS + PATINA_EXTRA_CASILLAS) * Terreno3D.casilla, 0.0))
	if libre < rel.length() - 0.3:
		return                                           # hay algo entre los dos (una barrera ya puesta): no embiste contra lo que ve
	_libre_u = libre
	_queda_u = minf(rel.length() + PASADA_CASILLAS * Terreno3D.casilla, libre + 0.05)
	_cambiar(Fase.POSE)
	_quitar_aviso()
	if is_inside_tree() and get_parent() != null:
		_aviso = AvisoAtaque3D.rectangulo(get_parent(), global_position, dir, _queda_u, ANCHO_LINEA, POSE_S, self, 0.0)
		_aviso.ventana = AvisoAtaque3D.VENTANA_CUERPO     # A5: esquiva perfecta en los últimos 0,25 s
		_aviso.marcar_imparable()                         # 5/12: la embestida atraviesa la guardia (morado)
	Sfx3D.play(self, "verraco_carga")      # 7/12 (revisión SFX, G4): antes pedía «golem_carga», que no existía, y embestía mudo


## La pose (C25): quieto. Si aparece una barrera NUEVA en su línea (más cerca que lo libre de antes), frena.
## 27/12 (R4): con `Balance.JABALI_CHOCA` no frena: `_queda_u` (fijado al acechar) llega más allá de ella y `_embestir` choca.
func _pose() -> void:
	var libre: float = _libre_u if Balance.JABALI_CHOCA else _libre_hasta(_libre_u + 0.1)
	if libre < _libre_u - 0.3 and libre < _queda_u:
		frenazos += 1
		_quitar_aviso()
		Combate3D.flotante(get_parent(), global_position + Vector3(0, 2.0, 0), "¡Frena!", COLOR_PLACA, 1.0)
		PlayLog.event("verraco_frena", {"libre": snappedf(libre, 0.01)})
		frena.emit()
		_cambiar(Fase.ACECHA)
		return
	if _t >= POSE_S:
		embestidas += 1
		_hirio = false
		_apartados.clear()
		_patinado_u = 0.0
		_aviso = null                                    # el aviso acaba solo en su instante
		embiste.emit()
		PlayLog.event("verraco_embiste", {"largo": snappedf(_queda_u, 0.01)})
		_cambiar(Fase.EMBISTE)


## 27/12 (R4): barrera o muro de fuego entre su centro y el morro, que `_embestir` no mira (empieza en la punta): una levantada pegada a él. INF = nada.
func _barrera_encima() -> Vector3:
	var s: float = 0.0
	while s < RADIO_CUERPO:
		var p: Vector3 = global_position + dir * s
		var que: String = _obstaculo(p)
		if que == "barrera" or que == "fuego":
			return p
		s += 0.15
	return Vector3.INF


func _embestir(delta: float) -> void:
	if Balance.JABALI_CHOCA:
		var encima: Vector3 = _barrera_encima()
		if encima != Vector3.INF:
			_chocar(_obstaculo(encima), encima)
			return
	var paso: float = minf(VEL_EMBESTIDA * delta, maxf(_queda_u, 0.0))
	var sig: Vector3 = global_position + dir * paso
	var punta: Vector3 = sig + dir * RADIO_CUERPO
	var obst: String = _obstaculo(punta)
	if obst != "":
		_chocar(obst, punta)
		return
	global_position = sig
	_queda_u -= paso
	# Suelo mojado: patina y sigue (lo que le quede se alarga, con tope).
	var c: Vector2i = Terreno3D.celda_de(global_position)
	if Terreno3D.estados != null and Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA) and _patinado_u < PATINA_EXTRA_CASILLAS * Terreno3D.casilla:
		var extra: float = minf(paso, PATINA_EXTRA_CASILLAS * Terreno3D.casilla - _patinado_u)
		if _patinado_u <= 0.0 and extra > 0.0:
			patinazos += 1
			Combate3D.flotante(get_parent(), global_position + Vector3(0, 1.8, 0), "¡Patina!", Combate3D.COLORES.get("agua", Color.CYAN), 0.9)
		_queda_u += extra
		_patinado_u += extra
	if Choques.JABALI:
		_apartar_gente()
	# La jugadora en su camino.
	var j: Node3D = jugadora()
	if j != null and not _hirio:
		var d: Vector3 = j.global_position - global_position
		d.y = 0.0
		if d.length() <= RADIO_CUERPO + 0.35:
			_hirio = true
			_cornada_t = 0.0
			var vida0: float = float(j.get("vida"))
			if j.has_method("recibir_dano"):
				j.call("recibir_dano", DANO_EMBESTIDA, global_position, true)      # 5/12: la embestida atraviesa la guardia
			if float(j.get("vida")) < vida0:
				golpes_jugadora += 1
				var lado: Vector3 = Vector3(-dir.z, 0.0, dir.x)
				if lado.dot(d) < 0.0:
					lado = -lado
				if j.has_method("push"):
					j.call("push", (lado + dir * 0.5).normalized(), EMPUJE_JUGADORA)
	if _queda_u <= 0.01:
		_cambiar(Fase.ACECHA)                            # no chocó: se para y vuelve a acechar


## 22/12/2026 (física en el juego, `nucleo/choques_3d.gd`): los demás enemigos no paran la embestida: salen despedidos hacia un lado, una vez por embestida. Atraer al jabalí
## contra los goblins es una jugada.
## 31/12 (Pablo: «que la carga del jabali pueda dañar a los mismos sumicios»): les hace lo mismo que a la jugadora: DANO_EMBESTIDA y atraviesa la guardia. Antes, 15, y nada a uno cubierto de frente.
const Choques = preload("res://nucleo/choques_3d.gd")
const EMPUJE_A_ENEMIGOS: float = 5000.0
var _apartados: Array = []
var enemigos_apartados: int = 0               ## pruebas

func _apartar_gente() -> void:
	for n in get_tree().get_nodes_in_group("combate3d"):
		var c := n as Combate3D
		if c == null or not is_instance_valid(c) or c.muerto or _apartados.has(c):
			continue
		var d: Vector3 = c.global_position - global_position
		d.y = 0.0
		if d.length() > RADIO_CUERPO + c._radio_cuerpo() or d.dot(dir) < -0.1:
			continue
		_apartados.append(c)
		enemigos_apartados += 1
		var lado := Vector3(-dir.z, 0.0, dir.x)
		if lado.dot(d) < 0.0:
			lado = -lado
		c.recibir_golpe_de_arriba((lado * 0.8 + dir).normalized(), DANO_EMBESTIDA, EMPUJE_A_ENEMIGOS)      # el escudo no cuenta, venga de donde venga
		PlayLog.event("verraco_aparta", {"a": c.nombre})


## Lo que mueve al estrellarse contra ello: un barril sale rodando (encendido, explota ahí) y una roca, una casilla.
func _golpear_objeto(punto: Vector3) -> void:
	var c: Vector2i = Terreno3D.celda_de(punto)
	var d: Vector2i = BloqueEmpujable3D.dir_cardinal(dir)
	for n in get_tree().get_nodes_in_group(Barril3D.GRUPO_BARRILES):
		if n is Barril3D and is_instance_valid(n) and (n as Barril3D).celda == c and not (n as Barril3D).explotado:
			preload("res://objetos/rodar_3d.gd").golpear(n as Barril3D, d)
			return
	var b: BloqueEmpujable3D = BloqueEmpujable3D.en(c)
	if b != null and is_instance_valid(b) and b.material == "roca":
		b.golpear(d)


## Una explosión de barril que lo alcanza (`Barril3D._danar`). Con barda, cuenta como un golpe de su debilidad (la madera arde, la piedra se parte) y lo aturde; sin ella, le hiere.
func recibir_explosion(_punto: Vector3, dano: float = 35.0) -> void:
	if fase == Fase.MUERTO or not Choques.JABALI:
		return
	_quitar_aviso()
	if not sin_armadura:
		_golpe_debilidad(2 if Balance.JABALI_CHOCA else 1)   # 30/12 (R4): vale 2, como el muro de fuego: dos barriles siguen tirando la barda. La que va más lenta es la flecha
	else:
		recibir(dano)
	if fase != Fase.MUERTO:
		_cambiar(Fase.ATURDIDO)


## Qué hay en `p` que le pare: «muro» (terreno sólido o bloqueado), «barrera» (una SolidezV2 de la jugadora), «agua» (honda) o «» (nada).
func _obstaculo(p: Vector3) -> String:
	var c: Vector2i = Terreno3D.celda_de(p)
	if not Terreno3D.en_mapa(c):
		return "muro"
	if Terreno3D.celda_solida(c, 0) or (Terreno3D.bloqueada(c) and c != Terreno3D.celda_de(global_position)):
		return "muro"
	var l: Lanzador3D = lanzador()
	if l != null and l.solidez_en(Vector3(p.x, Terreno3D.y_pies(c) + 0.8, p.z)) != null:
		return "barrera"
	if l != null and _muro_de_fuego_en(l, p):
		return "fuego"                                   # 19/12 (Bosque 02: jabalíes que piden muro): el muro de fuego de la jugadora también le para
	if Lanzador3D.es_agua(c):
		return "agua"
	return ""


## La punta ya incluye RADIO_CUERPO. No sumar el radio dos veces ni excluir la casilla propia.
func _muro_de_fuego_en(l: Lanzador3D, p: Vector3) -> bool:
	for z: Lanzador3D.ZonaV2 in l._zonas_v2:
		if is_instance_valid(z) and not z.is_queued_for_deletion() and z.elemento == "fuego" and z.has_meta("muro_geo") and z.vida > 0.0 and z.toca_muro(p):
			return true
	return false


## Distancia libre (u) por delante, en `dir`, hasta `maximo`.
func _libre_hasta(maximo: float) -> float:
	var paso: float = Terreno3D.casilla * 0.25
	var s: float = paso
	while s <= maximo:
		if _obstaculo(global_position + dir * (s + RADIO_CUERPO)) != "":
			return s
		s += paso
	return maximo


func _chocar(que: String, punto: Vector3) -> void:
	_quitar_aviso()
	if que == "agua":
		_cambiar(Fase.ACECHA)                            # se para en la orilla (no se tira al agua)
		return
	choques += 1
	ultimo_choque = que
	if que == "muro" and Choques.JABALI:
		_golpear_objeto(punto)
	if que == "barrera":
		var l: Lanzador3D = lanzador()
		if l != null:
			l.solidez_para(Vector3(punto.x, Terreno3D.y_pies(Terreno3D.celda_de(punto)) + 0.8, punto.z), DANO_BARRERA)
	_temblar(TEMBLOR_CHOQUE)
	Sensacion3D.golpe_sordo(self)
	if que == "fuego" and not sin_armadura and String(DEBILIDAD.get(barda, "")) == "fuego":
		_golpe_debilidad(2 if Balance.JABALI_CHOCA else 1)   # 19/12: entrar en el muro de fuego chamusca la barda de madera. 27/12 (R4): vale 2, así dos muros la tiran
	if not sin_armadura:
		placas_rotas = mini(placas_rotas + 1, PLACAS)
		_pintar_placas()
	PlayLog.event("verraco_choca", {"contra": que, "placas": placas_rotas})
	choca.emit(placas_rotas)
	if not sin_armadura and placas_rotas >= PLACAS:
		_soltar_armadura()
	elif sin_armadura:
		recibir(DANO_CHOQUE)
	if fase != Fase.MUERTO:
		_cambiar(Fase.ATURDIDO)


## Al último choque la barda se desata y cae: ya no se la vuelve a poner.
func _soltar_armadura() -> void:
	sin_armadura = true
	_temblar(TEMBLOR_CHOQUE * 1.5)
	PlayLog.event("verraco_expuesto", {})
	expuesto.emit()


# ---------------------------------------------------------------------------------------------------------------------
#  Hechizos
# ---------------------------------------------------------------------------------------------------------------------

## Con armadura no hay daño (de ningún elemento); sin ella, daño normal, y ×MULT_NUCLEO si está aturdido.
func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if fase == Fase.MUERTO:
		return
	if hechizo != null:
		PlayLog.event("golpe_verraco", {"elemento": hechizo.elemento, "enemigo": "Verraco" + ("" if sin_armadura else " (con barda de %s)" % barda),
			"glifos": PlayLog.glifos_de(hechizo), "toque": hechizo.toque})
	if not sin_armadura:
		var el: String = hechizo.elemento if hechizo != null else ""
		if el != "" and el == String(DEBILIDAD.get(barda, "")):
			_golpe_debilidad()
			return
		golpes_sin_efecto += 1
		Sensacion3D.golpe_sordo(self)
		_pulso_placas(false)
		return
	var d: float = hechizo.dano if hechizo != null else 0.0
	if d <= 0.0 and rune_data != null and rune_data.get("damage") != null:
		d = float(rune_data.get("damage"))
	golpes_dano += 1
	_destello = 0.1
	recibir(d * (MULT_NUCLEO if fase == Fase.ATURDIDO else 1.0))


## La debilidad de su barda: el primer golpe la agrieta, el GOLPES_DEBILIDAD-ésimo la tira entera. Sin daño a la vida.
## 27/12 (R4): cuántos golpes de su debilidad aguanta la barda (sin escribir en la estática).
func golpes_que_aguanta() -> int:
	return Balance.JABALI_GOLPES_BARDA if Balance.JABALI_CHOCA else GOLPES_DEBILIDAD


func _golpe_debilidad(cuanto: int = 1) -> void:
	golpes_debilidad += cuanto
	_temblar(TEMBLOR_CHOQUE * 0.5)
	if golpes_debilidad >= golpes_que_aguanta():
		PlayLog.event("verraco_barda_rota", {"barda": barda, "golpes": golpes_debilidad})
		placas_rotas = PLACAS
		_pintar_placas()
		_soltar_armadura()
		return
	var primera: bool = not agrietada                     # 27/12: con más golpes de aguante, la señal sigue saliendo solo la primera vez
	agrietada = true
	_pulso_placas(true)
	PlayLog.event("verraco_agrieta", {"barda": barda})
	if primera:
		se_agrieta.emit()


## Las placas reflejan un golpe bloqueado y vuelven al estado que tenían.
## Si ceden, se ve el cambio de material incluso después del destello.
func _pulso_placas(debilidad: bool) -> void:
	if _reaccion_barda == null:
		_reaccion_barda = ShaderMaterial.new()
		_reaccion_barda.shader = preload("res://presentacion/vfx/reaccion_barda.gdshader")
		_reaccion_barda.set_shader_parameter("ruido", preload("res://assets/vfx/lelu_noise/T_CloudNoise_Tiled.png"))
		_reaccion_barda.set_shader_parameter("carbon", COLOR_CHAMUSCADO)
		_reaccion_barda.set_shader_parameter("piedra", barda == "piedra")
	if _pulso_barda != null:
		_pulso_barda.kill()
	_reaccion_barda.set_shader_parameter("danada", agrietada)
	_reaccion_barda.set_shader_parameter("golpe", 1.0 if debilidad else 0.0)
	_reaccion_barda.set_shader_parameter("bloqueo", 0.0 if debilidad else 1.0)
	_pintar_grietas(true)
	_pulso_barda = create_tween()
	var parametro := "golpe" if debilidad else "bloqueo"
	_pulso_barda.tween_property(_reaccion_barda, "shader_parameter/" + parametro, 0.0, 0.72 if debilidad else 0.24)
	_pulso_barda.tween_callback(_pintar_grietas)


func _pintar_grietas(pulso: bool = false) -> void:
	var rotas := agrietada and not _piezas_grietas.is_empty()
	var capa := _reaccion_barda if pulso or (agrietada and not rotas) else null
	for m in _piezas_sanas:
		m.visible = not rotas
		m.material_overlay = capa
	for m in _piezas_grietas:
		m.visible = rotas
		m.material_overlay = capa


func recibir(d: float) -> void:
	if d <= 0.0 or fase == Fase.MUERTO:
		return
	vida = maxf(vida - d, 0.0)
	Combate3D.flotante(get_parent(), global_position + Vector3(0, 2.2, 0), str(int(round(d))), COLOR_DANO, 1.1)
	if vida <= 0.0:
		_morir()


func _morir() -> void:
	if fase == Fase.MUERTO:
		return
	_quitar_aviso()
	_cambiar(Fase.MUERTO)
	if _cuerpo != null:
		_cuerpo.collision_layer = 0
		_cuerpo.monitorable = false
	_temblar(TEMBLOR_CHOQUE * 1.5)
	PlayLog.event("verraco_derrotado", {})
	Combate3D.soltar_recogibles_jefe(self)               # 6/12: tinta grande y, según la curva, savia (no es un Combate3D y antes no soltaba nada)
	if _mundo != null and fase == Fase.MUERTO:
		Botin.soltar(_mundo, position, Botin.tirar("verraco"), jugadora() as Jugador3D)      # 1/1/2027 (Pablo): la carne para la olla, además de la de los cofres
	derrotado.emit()
	_apagar_quemado()
	if _ap != null:
		_poner_clip(String(CLIPS.get("muerto", "Death")))   # cae de lado con el clip
		for p in _placas:
			p.visible = false                                # la barda de cajas no sigue al clip: fuera
		return
	var tw: Tween = create_tween()
	tw.tween_property(_raiz, "scale", Vector3(1.2, 0.05, 1.2), 0.6).set_ease(Tween.EASE_IN)


## G1 (morir y reintentar): vuelve a su sitio, entero y con la armadura puesta. Vencido, se queda vencido.
func reiniciar() -> void:
	if fase == Fase.MUERTO:
		return
	_quitar_aviso()
	global_position = casa
	vida = vida_max
	placas_rotas = 0
	sin_armadura = false
	golpes_debilidad = 0
	agrietada = false
	if _pulso_barda != null:
		_pulso_barda.kill()
		_pulso_barda = null
	_reaccion_barda = null
	_apagar_quemado()
	_pintar_placas()
	_pintar_grietas()
	reinicios += 1
	_cambiar(Fase.ACECHA)


func _quitar_aviso() -> void:
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.cancelar()
	_aviso = null


func _temblar(intensidad: float) -> void:
	var fx: Variant = _mundo.get("_fx") if _mundo != null else null
	if fx is Vfx3D:
		(fx as Vfx3D).temblor(intensidad)


# ---------------------------------------------------------------------------------------------------------------------
#  Dibujo (primitivas: un jabalí con barda)
# ---------------------------------------------------------------------------------------------------------------------

func _caja(nombre: String, tam: Vector3, pos: Vector3, mat: Material, padre: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	padre.add_child(mi)
	return mi


func _placa(nombre: String, mat: Material, padre: Node3D, partes: Array) -> void:
	var n := Node3D.new()
	n.name = nombre
	padre.add_child(n)
	for pt in partes:
		_piezas_sanas.append(_caja(nombre + "_p", pt[0], pt[1], mat, n))
	_placas.append(n)


func _construir() -> void:
	_raiz = Node3D.new()
	_raiz.name = "Raiz"
	add_child(_raiz)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = COLOR_CERDA
	_mat.roughness = 1.0
	var oscuro := StandardMaterial3D.new()
	oscuro.albedo_color = COLOR_CERDA.darkened(0.35)
	oscuro.roughness = 1.0
	var cuero := StandardMaterial3D.new()
	cuero.albedo_color = COLOR_PLACA
	cuero.roughness = 0.9
	var escena: PackedScene = load(RUTA_MODELO) as PackedScene if MODELO_JABALI and ResourceLoader.exists(RUTA_MODELO) else null
	if escena != null:
		_montar_modelo(escena, cuero)
	else:
		_construir_primitivas(oscuro, cuero)
	_cuerpo = CuerpoVerraco.new()
	_cuerpo.name = "Cuerpo"
	add_child(_cuerpo)
	_cuerpo.montar(self)


## El jabalí de Meshy: escalado a LARGO_MODELO, pies en y = 0 y centrado; la barda de cajas se ajusta a su talla.
func _montar_modelo(escena: PackedScene, cuero: Material) -> void:
	_modelo = escena.instantiate() as Node3D
	_modelo.name = "Jabali"
	_raiz.add_child(_modelo)
	var caja: AABB = _caja_modelo(_modelo)
	var k: float = LARGO_MODELO / maxf(caja.size.z, 0.01)
	_modelo.scale = Vector3.ONE * k
	_modelo.position = Vector3(-caja.get_center().x * k, -caja.position.y * k, -caja.get_center().z * k)
	for n in _modelo.find_children("*", "MeshInstance3D", true, false):
		_mallas_modelo.append(n as MeshInstance3D)
	_postura = PoseBestia3D.para(_modelo)
	_ap = _modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _ap != null:
		for nombre in [CLIPS.get("acecha", ""), CLIPS.get("pose", ""), CLIPS.get("embiste", "")]:
			if _ap.has_animation(String(nombre)):
				_ap.get_animation(String(nombre)).loop_mode = Animation.LOOP_LINEAR
		_poner_clip(String(CLIPS.get("acecha", "Idle")))
	_mat_destello = StandardMaterial3D.new()
	_mat_destello.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_destello.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_destello.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat_destello.albedo_color = Color(1, 1, 1, 0.6)
	_cabeza = Node3D.new()
	_cabeza.name = "Cabeza"
	_raiz.add_child(_cabeza)
	if _montar_barda():
		return
	var ancho: float = caja.size.x * k
	var alto: float = caja.size.y * k
	var largo: float = LARGO_MODELO
	_cabeza.position = Vector3(0.0, alto * 0.62, largo * 0.33)
	_placa("PlacaTestuz", cuero, _cabeza, [[Vector3(ancho * 0.5, 0.12, largo * 0.14), Vector3(0.0, 0.0, 0.0)]])
	_placa("PlacaLomo", cuero, _raiz, [[Vector3(ancho * 0.75, 0.12, largo * 0.36), Vector3(0.0, alto * 0.78, -largo * 0.05)]])
	_placa("PlacaFlancos", cuero, _raiz, [[Vector3(0.08, alto * 0.3, largo * 0.34), Vector3(-ancho * 0.42, alto * 0.48, -largo * 0.03)],
		[Vector3(0.08, alto * 0.3, largo * 0.34), Vector3(ancho * 0.42, alto * 0.48, -largo * 0.03)]])


## La barda de Meshy de `barda` colgada de los huesos del jabalí (BoneAttachment3D): sigue a los clips.
## Las piezas vienen en el espacio del modelo del jabalí (encajar_barda.py), así que cada una se pone con la inversa del reposo
## de su hueso. La flanquera derecha es la izquierda reflejada. Devuelve false si falta el GLB (se usan las cajas).
func _montar_barda() -> bool:
	var ruta: String = RUTA_BARDA % barda
	var sk: Skeleton3D = _modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or not ResourceLoader.exists(ruta):
		return false
	var sanas: Dictionary = _piezas_de(ruta)
	var grietas: Dictionary = _piezas_de(RUTA_BARDA_GRIETAS % barda) if ResourceLoader.exists(RUTA_BARDA_GRIETAS % barda) else {}
	# skeleton respecto a la raíz del GLB (las piezas están en el espacio de esa raíz)
	var sk_rel := Transform3D.IDENTITY
	var p: Node = sk
	while p != _modelo and p is Node3D:
		sk_rel = (p as Node3D).transform * sk_rel
		p = p.get_parent()
	var espejo := Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	for nombre in ORDEN_PIEZAS:
		if not sanas.has(nombre):
			continue
		var hueso: int = sk.find_bone(String(HUESO_PIEZA[nombre]))
		if hueso < 0:
			continue
		var ba := BoneAttachment3D.new()
		ba.name = "Barda_" + String(nombre)
		ba.bone_name = String(HUESO_PIEZA[nombre])
		sk.add_child(ba)
		var inv: Transform3D = (sk_rel * sk.get_bone_global_rest(hueso)).affine_inverse()
		var lados: Array = [Transform3D.IDENTITY, espejo] if nombre == "flanquera" else [Transform3D.IDENTITY]
		for lado in lados:
			for par in [[sanas, _piezas_sanas], [grietas, _piezas_grietas]]:
				var fuente: Dictionary = par[0]
				if not fuente.has(nombre):
					continue
				var m := MeshInstance3D.new()
				m.name = String(nombre) + ("_grieta" if fuente == grietas else "")
				m.mesh = fuente[nombre][0] as Mesh
				m.transform = inv * (lado as Transform3D) * (fuente[nombre][1] as Transform3D)
				ba.add_child(m)
				(par[1] as Array).append(m)
		_placas.append(ba)
	_pintar_grietas()
	return not _placas.is_empty()


## {nombre de pieza: [Mesh, transform respecto a la raíz del GLB]} de un GLB de barda.
func _piezas_de(ruta: String) -> Dictionary:
	var out: Dictionary = {}
	var escena: PackedScene = load(ruta) as PackedScene
	if escena == null:
		return out
	var raiz: Node3D = escena.instantiate() as Node3D
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var q: Node = n
		while q != raiz and q is Node3D:
			t = (q as Node3D).transform * t
			q = q.get_parent()
		for nombre in ORDEN_PIEZAS:
			if String(n.name).begins_with(String(nombre)):
				out[nombre] = [(n as MeshInstance3D).mesh, t]     # el recurso, no el nodo (la escena se libera aquí)
	raiz.free()
	return out


## Caja de las mallas de `raiz` en su propio espacio (sin estar en el árbol todavía).
func _caja_modelo(raiz: Node3D) -> AABB:
	var caja := AABB()
	var hay: bool = false
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var p: Node = n
		while p != raiz and p is Node3D:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var c: AABB = t * (n as MeshInstance3D).get_aabb()
		caja = c if not hay else caja.merge(c)
		hay = true
	return caja


func _poner_clip(nombre: String) -> void:
	if _ap == null or nombre == clip_actual or not _ap.has_animation(nombre):
		return
	clip_actual = nombre
	_ap.speed_scale = VEL_CLIP_GALOPE if nombre == String(CLIPS.get("embiste", "")) else 1.0
	_ap.play(nombre, 0.15)


## Aturdido: cuando acaba el clip del golpe, la cabeza caída hasta que se recupera (`clip_actual` sigue siendo el de aturdido).
func _cabeza_caida() -> void:
	var caida: String = String(CLIPS.get("pose", ""))
	if _ap == null or _ap.is_playing() or not _ap.has_animation(caida):
		return
	_ap.play_section(caida, ATURDIDO_CAIDA.x, ATURDIDO_CAIDA.y, 0.2)


## El jabalí de primitivas de antes (MODELO_JABALI = false o sin GLB).
func _construir_primitivas(oscuro: Material, cuero: Material) -> void:
	_caja("Lomo", Vector3(1.1, 0.9, 1.7), Vector3(0.0, 0.95, 0.0), _mat, _raiz)
	_caja("Cruz", Vector3(1.0, 0.35, 0.6), Vector3(0.0, 1.5, 0.45), _mat, _raiz)            # la joroba del jabalí
	for x in [-0.35, 0.35]:
		for z in [-0.55, 0.55]:
			_caja("Pata", Vector3(0.28, 0.55, 0.28), Vector3(x, 0.28, z), oscuro, _raiz)
	_cabeza = Node3D.new()
	_cabeza.name = "Cabeza"
	_cabeza.position = Vector3(0.0, 1.05, 0.95)
	_raiz.add_child(_cabeza)
	_caja("Testa", Vector3(0.8, 0.65, 0.7), Vector3(0.0, 0.0, 0.2), _mat, _cabeza)
	_caja("Hocico", Vector3(0.5, 0.35, 0.4), Vector3(0.0, -0.12, 0.65), oscuro, _cabeza)
	var colmillo := StandardMaterial3D.new()
	colmillo.albedo_color = Color(0.92, 0.9, 0.82)
	for x in [-0.22, 0.22]:
		var cm: MeshInstance3D = _caja("Colmillo", Vector3(0.08, 0.3, 0.08), Vector3(x, 0.05, 0.75), colmillo, _cabeza)
		cm.rotation.x = -0.5
	# La barda: tres placas de cuero (testuz, lomo, flancos), una por choque.
	_placa("PlacaTestuz", cuero, _cabeza, [[Vector3(0.86, 0.2, 0.55), Vector3(0.0, 0.36, 0.2)]])
	_placa("PlacaLomo", cuero, _raiz, [[Vector3(1.2, 0.14, 1.2), Vector3(0.0, 1.43, -0.15)]])
	_placa("PlacaFlancos", cuero, _raiz, [[Vector3(0.1, 0.65, 1.3), Vector3(-0.58, 0.95, 0.0)], [Vector3(0.1, 0.65, 1.3), Vector3(0.58, 0.95, 0.0)]])


func _pintar_placas() -> void:
	for i in range(_placas.size()):
		var ver: bool = i >= placas_rotas
		if _placas[i].visible and not ver and _modelo != null:
			_soltar_pieza(_placas[i])
		_placas[i].visible = ver


## Una pieza de la barda que se suelta: una copia (`PiezaSuelta`) cae de verdad al suelo y allí hace lo suyo; la de verdad solo se oculta.
## PIEDRA: rebota, se queda un momento y se desmorona en polvo. MADERA que ha recibido fuego (o siempre, con MADERA_ARDE_SIEMPRE): se prende en el
## suelo, se carboniza y se consume; si se la arrancó un choque sin fuego, cae y se desvanece. Si se suelta ardiendo, el jabalí se queda chamuscado un rato.
func _soltar_pieza(pieza: Node3D) -> void:
	if not is_inside_tree() or get_parent() == null:
		return
	var arde: bool = barda == "madera" and (golpes_debilidad > 0 or MADERA_ARDE_SIEMPRE)
	for m in pieza.get_children():
		if not (m is MeshInstance3D) or not (m as MeshInstance3D).visible:
			continue
		var p := PiezaSuelta.new()
		get_parent().add_child(p)
		p.empezar(m as MeshInstance3D, global_position, global_position.y, barda, arde)
	if arde:
		_empezar_quemado()


## El jabalí chamuscado tras soltar la barda de madera ardiendo: dos lamidas pequeñas en el lomo, unas brasas y la piel algo
## oscurecida, que se van apagando en QUEMADO_S. Solo se ve (no quema ni hace daño).
func _empezar_quemado() -> void:
	if _modelo == null or QUEMADO_S <= 0.0:
		return
	quemado_t = QUEMADO_S
	if not _lenguas_quemado.is_empty():
		return
	var sk: Skeleton3D = _modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return
	for d in LENGUAS_QUEMADO:
		var h: int = sk.find_bone(String(d[0]))
		if h < 0:
			continue
		var llama: FuegoToy = VfxReaccion3D.llama_vertical(self, Vector3.ZERO, 0.3, 0.9, 0.0, -1.0)   # tamaño de referencia de FuegoToy, y se escala
		llama.name = "Quemado_" + String(d[0])
		llama.chispas = 0.0
		llama_limpia(llama)
		var k: float = float(d[2])
		llama.scale = Vector3(k * 0.8, k, k * 0.8)
		_lenguas_quemado.append({"nodo": llama, "hueso": h, "sube": float(d[1]), "sk": sk})
	_brasas_quemado = VfxPuzle._emisor(self, Vector3(0.0, LARGO_MODELO * 0.42, 0.0), "brasa", 8, 1.0, 0.05, 0.45,
		{"color": Color(1.0, 0.36, 0.08, 1.0), "aditivo": true, "hdr": 1.6, "gravedad": 0.9, "abanico": 25.0, "continuo": true, "radio_emision": LARGO_MODELO * 0.18})
	_mat_quemado = StandardMaterial3D.new()
	_mat_quemado.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_quemado.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_quemado.albedo_color = Color(0.04, 0.02, 0.01, 0.0)


func _seguir_quemado(delta: float) -> void:
	if quemado_t <= 0.0 and _lenguas_quemado.is_empty():
		return
	quemado_t = maxf(0.0, quemado_t - delta)
	var f: float = clampf(quemado_t / maxf(QUEMADO_S * 0.35, 0.01), 0.0, 1.0)      # se apaga en el último tercio
	if _mat_quemado != null:
		_mat_quemado.albedo_color.a = QUEMADO_OSCURO * f
	for l in _lenguas_quemado:
		var n: FuegoToy = l["nodo"] as FuegoToy
		var sk: Skeleton3D = l["sk"] as Skeleton3D
		if n != null and is_instance_valid(n) and is_instance_valid(sk) and sk.is_inside_tree():
			n.global_position = (sk.global_transform * sk.get_bone_global_pose(int(l["hueso"]))).origin + Vector3.UP * float(l["sube"])
	if quemado_t <= 0.0:
		_apagar_quemado()


func _apagar_quemado() -> void:
	quemado_t = 0.0
	for l in _lenguas_quemado:
		var n: FuegoToy = l["nodo"] as FuegoToy
		if n != null and is_instance_valid(n):
			n.morir()
	_lenguas_quemado.clear()
	if _brasas_quemado != null and is_instance_valid(_brasas_quemado):
		_brasas_quemado.emitting = false
		get_tree().create_timer(1.2, false).timeout.connect(_brasas_quemado.queue_free)
	_brasas_quemado = null
	_mat_quemado = null


## Las lamidas de FuegoToy del verraco: sin las partes de suelo del pilar (ArdiendoToy.quitar_suelo) y sin los aros de choque de su base
## (Cuerpo/Adorno/AroBase*), que vistos desde arriba salían como dianas naranjas sobre la pieza y el lomo.
static func llama_limpia(llama: FuegoToy) -> void:
	ArdiendoToy.quitar_suelo(llama)
	var adorno: Node = llama.get_node_or_null("Cuerpo/Adorno")
	if adorno == null:
		return
	for n in adorno.get_children():
		if n is Node3D and String(n.name).begins_with("AroBase"):
			(n as Node3D).visible = false


## Una pieza suelta de la barda, en el mundo (hermana del verraco). Cae con gravedad desde donde estaba, girando, hacia fuera del cuerpo.
class PiezaSuelta extends Node3D:
	var malla: MeshInstance3D = null
	var barda: String = ""
	var arde: bool = false
	var suelo_y: float = 0.0
	var vel: Vector3 = Vector3.ZERO
	var giro: Vector3 = Vector3.ZERO
	var botes: int = 0
	var fase: String = "cae"                    ## cae → suelo → (arde) → fin
	var t: float = 0.0
	var llamas: Array = []
	var brasas: GPUParticles3D = null
	var mat_carbon: StandardMaterial3D = null

	func empezar(m: MeshInstance3D, centro_cuerpo: Vector3, p_suelo: float, p_barda: String, p_arde: bool) -> void:
		add_to_group("verraco_pieza_suelta")
		barda = p_barda
		arde = p_arde
		suelo_y = p_suelo
		var c: Vector3 = m.global_transform * m.get_aabb().get_center()      # el pivote, en el centro de la pieza (su origen es el del modelo)
		global_position = c
		malla = MeshInstance3D.new()
		malla.mesh = m.mesh
		malla.material_overlay = m.material_overlay
		add_child(malla)
		malla.global_transform = m.global_transform
		var fuera: Vector3 = (c - centro_cuerpo) * Vector3(1, 0, 1)
		fuera = fuera.normalized() if fuera.length() > 0.05 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		vel = fuera * randf_range(1.4, 2.2) + Vector3.UP * randf_range(1.2, 2.0)
		giro = Vector3(randf_range(-4, 4), randf_range(-2, 2), randf_range(-4, 4))

	func _process(delta: float) -> void:
		t += delta
		match fase:
			"cae":
				vel.y -= 14.0 * delta
				global_position += vel * delta
				rotation += giro * delta
				if global_position.y <= suelo_y + 0.12 and vel.y < 0.0:
					global_position.y = suelo_y + 0.12
					if barda == "piedra" and botes == 0:
						botes = 1                              # un bote seco: la piedra pesa
						vel = Vector3(vel.x * 0.45, -vel.y * 0.32, vel.z * 0.45)
						giro *= 0.4
						Sensacion3D.golpe_sordo(self)
					else:
						_al_suelo()
			"suelo":
				if barda == "piedra" and t >= Verraco3D.PIEDRA_REPOSO_S:
					VfxPuzle._emisor(get_parent(), global_position, "polvo", 10, 0.9, 0.5, 1.0,
						{"color": Color(0.62, 0.6, 0.58, 0.65), "gravedad": 0.0, "abanico": 80.0, "direccion": Vector3(0, 0.3, 0), "crece": true, "radio_emision": 0.25, "amortigua": 1.6})
					VfxPuzle._emisor(get_parent(), global_position, "piedrecitas", 10, 0.7, 0.1, 2.0,
						{"color": Color(0.55, 0.53, 0.5, 1.0), "gravedad": -9.0, "abanico": 70.0, "radio_emision": 0.25})
					_fin(0.3)
				elif barda == "madera" and not arde and t >= 0.6:
					_fin(0.5)
			"arde":
				var k: float = clampf(t / Verraco3D.MADERA_ARDE_S, 0.0, 1.0)
				if mat_carbon != null:
					mat_carbon.albedo_color.a = 0.85 * k              # se va carbonizando
				if t >= Verraco3D.MADERA_ARDE_S:
					for l in llamas:
						if is_instance_valid(l):
							(l as FuegoToy).morir()
					if brasas != null and is_instance_valid(brasas):
						brasas.emitting = false
					_fin(0.8)

	func _al_suelo() -> void:
		vel = Vector3.ZERO
		t = 0.0
		fase = "suelo"
		if not arde:
			return
		# se prende: lamidas de FuegoToy repartidas por la pieza, brasas y la madera que se oscurece
		fase = "arde"
		var tam: Vector3 = malla.get_aabb().size * malla.global_transform.basis.get_scale()
		var n: int = 2 if maxf(tam.x, tam.z) > 0.7 else 1
		for i in n:
			var off := Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2)) * maxf(tam.x, tam.z)
			var llama: FuegoToy = VfxReaccion3D.llama_vertical(get_parent(), (get_parent() as Node3D).to_local(global_position + off - Vector3(0, 0.1, 0)),
				0.3, 0.9, 0.35 if i == 0 else 0.0, Verraco3D.MADERA_ARDE_S + 0.6)
			llama.chispas = 0.0
			Verraco3D.llama_limpia(llama)
			var e: float = Verraco3D.LLAMA_PIEZA * randf_range(0.85, 1.15)
			llama.scale = Vector3(e * 0.9, e, e * 0.9)
			llamas.append(llama)
		brasas = VfxPuzle._emisor(self, Vector3.ZERO, "brasa", 10, 1.0, 0.045, 0.6,
			{"color": Color(1.0, 0.36, 0.08, 1.0), "aditivo": true, "hdr": 1.8, "gravedad": 1.2, "abanico": 30.0, "continuo": true, "radio_emision": 0.25})
		mat_carbon = StandardMaterial3D.new()
		mat_carbon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_carbon.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_carbon.albedo_color = Color(0.05, 0.02, 0.01, 0.0)
		malla.material_overlay = mat_carbon

	func _fin(s: float) -> void:
		fase = "fin"
		var tw: Tween = create_tween()
		tw.tween_property(malla, "scale", malla.scale * Vector3(1.0, 0.05, 1.0) * 0.6, s).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)


func _orientar() -> void:
	if dir.length() > 0.01:
		rotation.y = atan2(dir.x, dir.z)


func _con_postura() -> bool:
	return _postura != null and PoseBestia3D.ACTIVA


## La postura de la fase, encima del clip, y el polvo que levanta (26/12). Solo se ve: ni los tiempos ni los golpes cambian.
func _posturas(delta: float) -> void:
	if _postura == null:
		return
	var p: Dictionary = {}
	match fase:
		Fase.ACECHA:
			if _frena_t >= 0.0:
				if _frena_t == 0.0:
					_polvo(0.55, 0.9)
				p = PoseBestia3D.jabali_frena(_frena_t)
				_frena_t = -1.0 if p.is_empty() else _frena_t + delta
		Fase.POSE:
			p = PoseBestia3D.jabali_pose(_t, POSE_S, _zurda)
			if _raspadas < 2 and _t >= PoseBestia3D.ESCARBA_DESDE + PoseBestia3D.ESCARBA_S * (float(_raspadas) + 0.6):
				_raspadas += 1
				_polvo(0.35, 0.5, 0.22 if _zurda else -0.22)
		Fase.EMBISTE:
			if _cornada_t >= 0.0:
				_cornada_t += delta
			p = PoseBestia3D.jabali_embiste(_t, _cornada_t)
		Fase.ATURDIDO:
			p = PoseBestia3D.jabali_choca(_t, ATURDIDO_S)
	_postura.poner(p)


## true si la cámara lo ve por su izquierda.
func _lado_de_la_camara() -> bool:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam != null and (cam.global_position - global_position).dot(Vector3(dir.z, 0.0, -dir.x)) > 0.0


## Polvo a los pies, `delante` u por delante del centro y `lado` u a su izquierda.
func _polvo(radio: float, delante: float, lado: float = 0.0) -> void:
	if not PoseBestia3D.ACTIVA or not is_inside_tree() or get_parent() == null:
		return
	Sensacion3D.polvo(get_parent(), global_position + dir * delante + Vector3(dir.z, 0.0, -dir.x) * lado, radio)


func _animar(delta: float) -> void:
	if _raiz == null:
		return
	_posturas(delta)
	var inclina: float = 0.0
	var cabeza_x: float = 0.0
	var sube: float = 0.0
	match fase:
		Fase.POSE:
			var k: float = clampf(_t / 0.15, 0.0, 1.0)
			inclina = 0.12 * k                              # se echa hacia delante…
			cabeza_x = 0.45 * k                             # …con la cabeza baja (C25: la pose se SOSTIENE)
			sube = -0.08 * k
		Fase.EMBISTE:
			inclina = 0.16
			cabeza_x = 0.4
			sube = absf(sin(_t * 22.0)) * 0.08              # galope
		Fase.ATURDIDO:
			cabeza_x = -0.2
			_raiz.rotation.z = 0.08 * sin(_t * 9.0)         # tambaleo
		Fase.MUERTO:
			return
	if fase != Fase.ATURDIDO:
		_raiz.rotation.z = 0.0
	if _modelo != null:
		# El clip hace el galope y la cabeza; aquí solo la inclinación de la pose y el tambaleo.
		var clave: String = {Fase.ACECHA: "acecha", Fase.POSE: "pose", Fase.EMBISTE: "embiste", Fase.ATURDIDO: "aturdido"}.get(fase, "acecha")
		if fase == Fase.ACECHA and _lejos and _ap != null and _ap.has_animation(String(CLIPS.get("pasta", ""))):
			clave = "pasta"
		_poner_clip(String(CLIPS.get(clave, "")))
		if fase == Fase.ATURDIDO:
			_cabeza_caida()
		if _con_postura():
			inclina = 0.0                                    # el peso lo pone la postura, con los pies en el suelo
			_raiz.rotation.z = 0.0
		_raiz.rotation.x = inclina * 0.5
		var flash: Material = _mat_destello if _destello > 0.0 else _mat_quemado
		for m in _mallas_modelo:
			m.material_overlay = flash
		return
	_raiz.rotation.x = inclina
	_raiz.position.y = sube
	_cabeza.rotation.x = cabeza_x
	_mat.emission_enabled = _destello > 0.0
	_mat.emission = Color.WHITE
	_mat.emission_energy_multiplier = 2.0

class_name Chaman3D
extends Combate3D

## E2 · CHAMÁN GOBLIN (docs/PROPUESTA_COMBATE.md §4 y §7; reglas de Pablo del 28/10). Dueño: Juego.
##
## 27/12/2026 · APOYO PURO (Pablo: el chamán se parte en dos para que la jugadora tenga que «ir a por él primero»). Con `CHAMAN_APOYO` (encendido de serie) NO ataca: hace sus rituales (curar → escudar),
## entre uno y otro se esconde DETRÁS de los goblins (DETRAS_GRUPO u del centro del grupo, del lado opuesto a ella) y, sin aliados vivos, está indefenso y huye (DIST_HUIR_SOLO). El veneno (flecha,
## bola, pilas) pasa al DRUIDA (`Druida3D`, enemigos/druida_3d.gd, que hereda de aquí el lanzamiento). Lo que sigue describe el chamán anterior, que se recupera con `CHAMAN_APOYO = false`.
##
## 31/12/2026 · PROTECTOR (Pablo: «que fuera mas protector con sus compañeros y haga hechizos rapido para protegerlos»). Con `GUARDIA_RAPIDA` (encendido de serie) acompaña a su grupo cuando este entra
## en combate, aunque él no vea a la jugadora, y lanza la HOJA DE GUARDIA: gesto de GUARDIA_GESTO_S s y un escudo pequeño (GUARDIA_ABSORBE) a UN compañero en peligro. El ritual no cambia.
##
## Pregunta que plantea: «¿a quién ataco primero?». Las reglas:
##   · PRIMERO ESCUDA. Si hay aliados (goblins, Combate3D vivos a ≤ ALIADOS_CASILLAS casillas de él) SIN escudo de naturaleza y ya no está en enfriamiento, va a un sitio DETRÁS de ellos
##     (a ESPALDAS_ALIADOS u del centro del grupo, del lado opuesto a la jugadora) y hace el RITUAL (`ChamanRitual`): traza con el bastón, en el suelo, un ROMBO dentro de un sello circular
##     (el trazo ES el aviso: se ve venir) y lo clava; a los AnimacionesChaman.INSTANTE_CLAVAR s sale una ONDA VERDE (RunaSuelo3D) que da un ESCUDO DE NATURALEZA (`EscudoNaturaleza3D`:
##     absorbe ESCUDO_VIDA de daño; el fuego lo quema de un golpe) a cada aliado al que llega (≈ ONDA_CASILLAS casillas desde la runa).
##   · Con todos los aliados escudados (o sin aliados) SE MANTIENE LEJOS de la jugadora (entre DIST_MIN y DIST_MAX u: se acerca si está más lejos, RETROCEDE si se acerca) y le tira BOLAS DE VENENO
##     (`BolaVeneno3D`: arco visible, aviso en el suelo, daño pequeño y veneno) cada CD_BOLA s con línea libre.
##   · Si le pegan, lo aturden, lo congelan o lo empujan MIENTRAS TRAZA, el ritual se interrumpe: la runa se rompe (`cancelar`) y espera CD_RITUAL s para volver a intentarlo. Con la onda ya
##     fuera (tras clavar) ya no hay nada que romper.
##   · Vida baja (VIDA).
## Es un `Combate3D` (vida, barra, estados, empujes, previsión, vigía: se heredan) con modelo Pj3D `goblin_chaman`. Se sustituyen la IA, el dibujo de su animación mientras dura el ritual y la
## muerte. Se pone desde un mapa con la pieza `chaman` de Puzle3D o con `Chaman3D.invocar_chaman`.

signal ritual_empezado
signal ritual_roto
signal ritual_completado
signal bola_lanzada(bola: BolaVeneno3D)
signal flecha_lanzada(flecha: Node3D)

## 6/11 (Pablo): CHAMÁN V2. Con `CHAMAN_V2 = true` decide por PRIORIDADES (curar al aliado herido → escudar → atacar), ataca sobre todo con FLECHAS DE VENENO (rectas, rápidas, 4 de daño y una pila de
## veneno) y deja la bola de veneno como ataque de área para quien se queda quieto o se esconde; además suelta un antídoto el 50 % de las veces (fila `chaman` de botin_tablas.tsv). Con `false` se
## comporta como el 28/10 (escudar → bolas cada 3 s), para poder compararlos. Lo cambian las pruebas y el laboratorio.
static var CHAMAN_V2: bool = true
## 27/12/2026: el chamán solo apoya (rituales y esconderse tras los goblins); con `false` ataca como antes. Lo cambian las pruebas para poder comparar.
static var CHAMAN_APOYO: bool = true
static var DETRAS_GRUPO: float = 2.5            ## u: cuánto se esconde por detrás del centro del grupo entre rituales
static var RADIO_GRUPO: float = 13.0            ## u: los aliados a esta distancia de él cuentan como «su grupo» para esconderse
static var DIST_HUIR_SOLO: float = 7.0          ## u: sin aliados, retrocede si ella está más cerca que esto
static var T_RECALCULA_SITIO: float = 0.5       ## s entre dos cálculos de su sitio detrás del grupo (cada fotograma temblaba)
static var CLIP_TRAZO: String = "trazar_bajo"         ## 27/12/2026: clip con el que traza el sello; "trazar" = el de antes
static var CLIP_CLAVAR: String = "clavar_dos_manos"   ## 27/12/2026: clip con el que clava (la runa se centra en su punta); "clavar" = el de antes
static var T_PISADA: float = 0.3                      ## 27/12/2026: s entre dos bocanadas de polvo al huir o correr agachado
## --- 31/12/2026: hoja de guardia (cifras de partida del encargo de Pablo) ---
static var GUARDIA_RAPIDA: bool = true          ## acompaña a su grupo y protege deprisa; false = como antes del 31/12 (para comparar)
static var GUARDIA_ABSORBE: float = 12.0        ## daño que se come: la mitad corta del ritual (25), para que siga siendo vencible
static var GUARDIA_PELIGRO: float = 3.5         ## u: con ella así de cerca de un compañero, este está en peligro (ya casi a golpe)
static var GUARDIA_HERIDO_S: float = 1.0        ## s: también lo está si ha perdido vida hace menos de esto
static var GUARDIA_ALCANCE: float = 8.0         ## u desde el chamán, con línea libre
static var GUARDIA_GESTO_S: float = 0.45        ## s desde que levanta el bastón hasta que sale: se ve venir y aún da tiempo a cortarlo
static var GUARDIA_VUELO_S: float = 0.25        ## s que tarda en llegar al compañero: se ve de quién viene
static var GUARDIA_TRAS_S: float = 0.3          ## s que sigue quieto bajando el bastón después de soltar
static var GUARDIA_CD_S: float = 3.0            ## s entre dos (si se la cortan, cuenta entera desde el golpe)
const HojaGuardia = preload("res://presentacion/vfx/toy/guardia_hoja_vfx.gd")
const GOLPE_ADELANTE: float = 0.25                    ## u: dónde salta el chispazo del sello roto (delante de su pecho, hacia ella)
const GOLPE_ALTO: float = 0.55                        ## en veces su altura
const SITIO_PARA: float = 0.5                   ## u: llegó a su sitio...
const SITIO_ARRANCA: float = 0.9                ## ...y no vuelve a moverse hasta que se le aleja más de esto
const UMBRAL_CURAR: float = 0.6                 ## v2: un aliado con menos de esta fracción de vida pide el ritual de CURAR
const CURA_RITUAL: float = 20.0                 ## v2: vida que da la onda del ritual de curar a cada aliado herido al que llega
const CD_FLECHA: float = 2.2                    ## v2: s entre dos flechas
const ALCANCE_FLECHA: float = 10.0
const VEL_FLECHA_VENENO: float = 9.0            ## u/s (la del arquero goblin)
const DANO_FLECHA_VENENO: float = 4.0
const CD_BOLA_V2: float = 6.0                   ## v2: la bola pasa a ser secundaria
const T_QUIETA: float = 2.0                     ## v2: s que la jugadora lleva casi sin moverse para que valga la bola...
const RADIO_QUIETA: float = 1.0                 ## ...«casi» = a menos de esta distancia (u) de donde estaba hace T_QUIETA s
const COLOR_FLECHA_VENENO: Color = Color(0.45, 0.95, 0.3)
## 25/11 (Pablo: la «magic flame» de la demo de EffectBlocks, «para el ataque de veneno del goblin chamán»): llama de veneno en la punta del bastón mientras carga el lanzamiento, y otra pequeña
## con estela en la flecha de veneno. El efecto es presentacion/vfx/bloques/bloques_vfx.gd (tamaños en VENENO_K_BASTON / VENENO_K_FLECHA / VENENO_VIDA_FLECHA de ese archivo).
const BloquesVfx = preload("res://presentacion/vfx/bloques/bloques_vfx.gd")
const LLAMA_VENENO: bool = true
var llama_baston: Node3D = null                 ## la llama de la punta del bastón mientras lanza (null si no hay)

const ID: String = "goblin_chaman"
const VIDA: float = 30.0                    ## 29/10 (DANO_Y_TINTA): 50 → 30
const ORO_CHAMAN: int = 15
## 29/10: sus velocidades ya no son constantes: andar = v_base("walk") y retroceso = v_base("run") (clip ×1,1 con su zancada: ver Combate3D.PASO_GOBLIN)
const ALIADOS_CASILLAS: float = 4.0             ## busca escudar a los aliados a esta distancia de él
const ESPALDAS_ALIADOS: float = 1.8             ## u: cuánto se coloca detrás del centro del grupo
const DIST_MIN: float = 5.0                     ## u: más cerca de la jugadora que esto, retrocede
const DIST_MAX: float = 7.0                     ## u: más lejos, se acerca
const DIST_VER: float = 13.0                    ## u: la ve (con línea libre) a esto
const ALCANCE_BOLA: float = 10.0
const CD_RITUAL: float = 8.0                    ## s entre dos rituales (se cuenta desde que acaba o se rompe)
const CD_BOLA: float = 3.0
const T_IR_MAX: float = 8.0                     ## s máximos yendo a su sitio antes de empezar donde esté (29/10: 5 → 8 al ir más despacio)
const LLEGADA: float = 0.4
const COLOR_VENENO: Color = Color(0.6, 0.95, 0.35)
const ENERGIA_VENENO: float = 1.8
const RADIO_CAPSULA: float = 0.32

var c_estado: String = "vigila"                 ## vigila · yendo · ritual · lanzando · guardando (muerto: `muerto`)
var ritual: ChamanRitual = null
var rituales: int = 0                           ## rituales empezados (pruebas)
var rituales_rotos: int = 0
var rituales_completos: int = 0
var escudos_dados: int = 0
var bolas: int = 0                              ## bolas lanzadas
var ultima_bola: BolaVeneno3D = null
var _cd_ritual: float = 0.0
var _cd_bola: float = 1.0
var _t_estado: float = 0.0
var _destino_ritual: Vector3 = Vector3.ZERO
var _dir_ritual: Vector3 = Vector3(0, 0, 1)
var _t_lanzar: float = 0.0
var _bola_soltada: bool = false
var flechas: int = 0                            ## v2: flechas de veneno lanzadas (pruebas)
var ultima_flecha: Node3D = null
var curas_dadas: int = 0                        ## v2: aliados curados por la onda (pruebas)
var rituales_curar: int = 0                     ## v2: rituales de curar empezados
var _cd_flecha: float = 1.0
var _curados_onda: Dictionary = {}              ## v2: aliados que ya curó la onda en curso (instance_id -> true)
var _ritual_cura: bool = false                 ## v2: el ritual en curso (o por empezar) es de curar y no de escudar
var _tipo_lanzar: String = "bola"               ## v2: lo que suelta el lanzamiento en curso: bola | flecha
var _ref_jug: Vector3 = Vector3.ZERO            ## v2: dónde estaba la jugadora al empezar a contar su quietud
var _t_quieta: float = 0.0
var _sitio_apoyo: Vector3 = Vector3.INF         ## 27/12: su sitio detrás del grupo (INF = no tiene)
var _t_sitio: float = 0.0
var _andando_apoyo: bool = false
var _modo_apoyo: String = ""                    ## 27/12: "sitio" (detrás de los suyos) · "huir" (solo) · ""
var _t_roto: float = 0.0                        ## 27/12: s que le quedan de la sacudida del ritual roto
var _dir_paso: Vector3 = Vector3(0, 0, 1)       ## 27/12: hacia dónde dio el último paso al huir
var _t_pisada: float = 0.0
var _pie: float = 1.0
var _lanz_anim: Dictionary = {}                 ## 27/12: clip e instantes del lanzamiento en curso (ver `_lanzamiento`)
var guardias: int = 0                           ## hojas de guardia empezadas (pruebas)
var guardias_rotas: int = 0                     ## cortadas por un golpe antes de salir
var guardias_puestas: int = 0                   ## las que llegaron y pusieron escudo
var guardia_de: Combate3D = null                ## a quién protege el gesto en curso
var hoja_guardia: Node3D = null                 ## lo verde que viaja del bastón al compañero
var _cd_guardia: float = 0.0
var _t_guardia: float = 0.0
var _guardia_suelta: bool = false
var _grupo: Array = []                          ## sus compañeros: los que estaban con él al empezar y los que tenga cerca; no se pierden por alejarse
var _vida_vista: Dictionary = {}                ## instance_id -> vida de cada compañero el fotograma anterior
var _herido: Dictionary = {}                    ## instance_id -> s que le quedan contando como recién herido
var _fue_con_ellos: bool = false                ## salió tras su grupo: al acabar la pelea vuelve a casa, como los guerreros
## 6/12 (revisión SFX, R05 A): sus avisos (bola y flecha de veneno) son de magia de NATURALEZA: suenan «aviso_naturaleza» (ver `AvisoAtaque3D.familia_amenaza`).
var familia_aviso: String = "naturaleza"
## 6/12 (revisión SFX): sonido del ritual al activarse. S06 B: la barrera (escudar) suena «chaman_barrera» (antes «escudo_golpe», que se queda para el escudo físico);
## N12 A: el ritual de CURAR suena «chaman_cura», una vez al activarse (no por aliado ni por fotograma de la onda).
static var SONIDO_RITUAL_BARRERA: String = "chaman_barrera"
static var SONIDO_RITUAL_CURA: String = "chaman_cura"
## N11 B: la flecha de veneno al SALIR del bastón (solo la salida: el aviso y el impacto tienen los suyos).
static var SONIDO_FLECHA_SALE: String = "veneno_flecha_sale"


## Crea un chamán en `pos` (modelo Pj3D `goblin_chaman` + su combate) y lo cuelga del mundo. Devuelve null si falta el modelo.
static func invocar_chaman(p_mundo: Node3D, pos: Vector3, p_jugador: Jugador3D = null, p_lanz: Lanzador3D = null) -> Chaman3D:
	var modelo: Pj3D = p_mundo.call("_personaje", [ID], pos)
	if modelo == null:
		return null
	var lista: Variant = p_mundo.get("_goblins")
	if lista is Array:
		(lista as Array).append(modelo)
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	var c := Chaman3D.new()
	c.name = "Chaman_" + str(modelo.get_instance_id())
	c.pj = modelo
	c.mundo = p_mundo
	c.jugador = p_jugador
	c.lanz = p_lanz
	c.position = pos
	c.casa = pos
	c.altura = modelo.alto_modelo() * modelo.scale.y
	p_mundo.add_child(c, true)
	return c


func _init() -> void:
	inmune_estados = ["veneno"]               # F4: el chamán no se envenena con su propio veneno


func _ready() -> void:
	nombre = "Chamán goblin"
	vida_max = VIDA
	masa = 0.9
	defensa = Dano.DEF_CHAMAN                 # 29/10 (DANO_Y_TINTA): 0
	oro = ORO_CHAMAN
	tabla_botin = "chaman"
	debil = ""
	resiste = ""
	tinte = Color.WHITE
	if jugador == null or lanz == null:
		_buscar_jugador()
	super()
	health = VIDA
	if _col != null and _col.shape is CapsuleShape3D:
		(_col.shape as CapsuleShape3D).radius = RADIO_CAPSULA
	if _marca_debil != null:
		_marca_debil.visible = false


## =====================================================================================================
##  Aliados
## =====================================================================================================

## Los aliados vivos a `radio` u o menos de él (goblins con combate; no el limo ni el gólem, que no llevan escudo de hojas).
func aliados(radio: float = -1.0) -> Array:
	var res: Array = []
	if not is_inside_tree():
		return res
	var r: float = radio if radio > 0.0 else ALIADOS_CASILLAS * Terreno3D.casilla
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n == self or not is_instance_valid(n) or not (n is Combate3D):
			continue
		var a: Combate3D = n
		if a.muerto or a is Limo3D or a is Golem3D or a is Chaman3D:
			continue
		if _dist(a.position) <= r:
			res.append(a)
	return res


func aliados_sin_escudo(radio: float = -1.0) -> Array:
	var res: Array = []
	for a in aliados(radio):
		var c: Combate3D = a
		if _falta_escudo_ritual(c):
			res.append(c)
	return res


## Para el ritual, el escudo pequeño de la hoja de guardia no cuenta: lo sube al de 25 (sin eso, la guardia le quitaría el ritual).
func _falta_escudo_ritual(c: Combate3D) -> bool:
	return c.escudo_natural == null or not is_instance_valid(c.escudo_natural) or not c.escudo_natural.activo() or c.escudo_natural.vida_max < EscudoNaturaleza3D.VIDA


## v2: los aliados vivos con menos de UMBRAL_CURAR de su vida (a ≤ `radio` u; por defecto ALIADOS_CASILLAS casillas).
func aliados_heridos(radio: float = -1.0) -> Array:
	var res: Array = []
	for a in aliados(radio):
		var c: Combate3D = a
		if c.health < c.vida_max * UMBRAL_CURAR:
			res.append(c)
	return res


## v2: qué hace ahora en lugar de moverse: «curar» (hay un aliado herido y el ritual está listo), «escudo» (hay uno sin escudo y está listo) o «atacar». El ritual de curar y el de escudar
## comparten el enfriamiento CD_RITUAL. Con CHAMAN_V2 apagado solo existe «escudo» / «atacar» (como el 28/10).
func decidir_accion() -> String:
	if _cd_ritual <= 0.0:
		if CHAMAN_V2 and not aliados_heridos().is_empty():
			return "curar"
		if not aliados_sin_escudo().is_empty():
			return "escudo"
	return "atacar"


## v2: qué lanza a `dist` u de la jugadora si `ve` (línea libre): la bola de veneno (área) solo si ella lleva ≥ T_QUIETA s casi quieta (< RADIO_QUIETA u) o si no la ve (cobertura) y la bola está
## lista; si no, la flecha de veneno si está lista y la ve. "" = nada todavía. 27/12: de apoyo, nunca.
func decidir_ataque(dist: float, ve: bool) -> String:
	if _apoya() or dist > ALCANCE_FLECHA:
		return ""
	if _cd_bola <= 0.0 and (_t_quieta >= T_QUIETA or not ve):
		return "bola"
	if _cd_flecha <= 0.0 and ve:
		return "flecha"
	return ""


## 27/12: ¿es de apoyo puro? (`Druida3D` dice que no).
func _apoya() -> bool:
	return CHAMAN_APOYO


## Lo que dura la pila de veneno de su flecha (0 = la de la jugadora, `PILA_VENENO_S`).
func _duracion_pila() -> float:
	return 0.0


## 27/12: retrocede de ella; si detrás no puede (pared), prueba a los lados. true si se movió.
func _huir_de_ella(paso: float) -> bool:
	var fuera: Vector3 = _plano(position - jugador.position)
	fuera = fuera.normalized() if fuera.length() > 0.05 else -mirada
	for grados in [0.0, 50.0, -50.0, 90.0, -90.0]:
		if _mover_paso(fuera.rotated(Vector3.UP, deg_to_rad(grados)) * paso):
			_dir_paso = fuera.rotated(Vector3.UP, deg_to_rad(grados))
			return true
	return false


## 27/12: entre rituales, detrás de los goblins respecto a ella; sin goblins, huye y nada más.
func _ia_apoyo(delta: float, dist: float) -> void:
	_t_sitio -= delta
	var grupo: Array = _grupo_en_combate() if _guardia_activa() else []
	if grupo.is_empty():
		grupo = aliados(RADIO_GRUPO)
	moviendo = 0
	_modo_apoyo = "huir" if grupo.is_empty() else "sitio"
	if grupo.is_empty():
		_sitio_apoyo = Vector3.INF
		if dist < DIST_HUIR_SOLO:
			_v_avance = v_base("run")
			if _huir_de_ella(_v_avance * delta):
				moviendo = 1
		return
	if _t_sitio <= 0.0 or _sitio_apoyo == Vector3.INF:
		_t_sitio = T_RECALCULA_SITIO
		_sitio_apoyo = _sitio_detras(grupo)
	var falta: float = _plano(_sitio_apoyo - position).length()
	_andando_apoyo = falta > (SITIO_PARA if _andando_apoyo else SITIO_ARRANCA)
	if not _andando_apoyo:
		return
	_v_avance = v_base("run")
	var hacia: Vector3 = _dir_hacia(_sitio_apoyo, delta)
	if hacia.length() > 0.01:
		mirada = hacia.normalized()
		pj.mirar(mirada, 0.1)
	if _mover_paso(hacia * minf(_v_avance * delta, falta), false, true):
		moviendo = 1


## El punto DETRAS_GRUPO u por detrás del centro de `grupo`, del lado opuesto a ella; si no se pisa, más cerca o girado; si nada vale, donde está.
func _sitio_detras(grupo: Array) -> Vector3:
	var c := Vector3.ZERO
	for a in grupo:
		c += (a as Combate3D).position
	c /= float(grupo.size())
	var lejos: Vector3 = _plano(c - jugador.position)
	lejos = lejos.normalized() if lejos.length() > 0.05 else _plano(position - jugador.position).normalized()
	var nivel: int = Terreno3D.altura_en(Terreno3D.celda_de(position))
	for grados in [0.0, 30.0, -30.0, 60.0, -60.0]:
		for f in [1.0, 0.7, 0.45]:
			var p: Vector3 = c + lejos.rotated(Vector3.UP, deg_to_rad(grados)) * DETRAS_GRUPO * float(f)
			p.y = position.y
			if Terreno3D.pisable(Terreno3D.celda_de(p), nivel, false, nivel, false):
				return p
	return position


## v2: cuenta cuánto lleva la jugadora sin alejarse más de RADIO_QUIETA u del punto de referencia (se reinicia al salir de él).
func _seguir_quietud(delta: float) -> void:
	if jugador == null or not is_instance_valid(jugador):
		return
	if _plano(jugador.position - _ref_jug).length() > RADIO_QUIETA:
		_ref_jug = jugador.position
		_t_quieta = 0.0
	else:
		_t_quieta += delta


func _plano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Sitio donde se coloca para escudar a `grupo`: detrás de su centro, del lado opuesto a la jugadora, y la dirección en que mirará (hacia ellos).
func _sitio_ritual(grupo: Array) -> Dictionary:
	var c := Vector3.ZERO
	for a in grupo:
		c += (a as Combate3D).position
	c /= float(maxi(grupo.size(), 1))
	var lejos: Vector3 = _plano(c - jugador.position)
	lejos = lejos.normalized() if lejos.length() > 0.05 else _plano(position - jugador.position).normalized()
	var spot: Vector3 = c + lejos * ESPALDAS_ALIADOS
	spot.y = position.y
	if not _puede_estar(spot):
		spot = position
	if combate_tactico and lanz != null and lanz.muro_entre(jugador.position, position):
		spot = position
	var mira: Vector3 = _plano(c - spot)
	mira = mira.normalized() if mira.length() > 0.05 else -lejos
	return {"spot": spot, "mira": mira}


## =====================================================================================================
##  Grupo y hoja de guardia (31/12)
## =====================================================================================================

func _guardia_activa() -> bool:
	return GUARDIA_RAPIDA and _apoya()


## Apunta a su grupo: al empezar, todos los que tenga a RADIO_GRUPO; después se suman los que tenga a RADIO_GRUPO y a la vista (no los de otra sala). Solo salen al morir.
func _actualizar_grupo() -> void:
	_grupo = _grupo.filter(func(a: Variant) -> bool: return is_instance_valid(a) and not (a as Combate3D).muerto)
	var al_empezar: bool = _grupo.is_empty()
	for a in aliados(RADIO_GRUPO):
		if not _grupo.has(a) and (al_empezar or Terreno3D.linea_libre(position, (a as Combate3D).position)):
			_grupo.append(a)


## Los suyos que están peleando: con objetivo (la han visto, los han herido o los lanzó el vigía) o saliendo al encuentro (`salir_al_encuentro`).
func _grupo_en_combate() -> Array:
	var res: Array = []
	for a in _grupo:
		if not is_instance_valid(a):
			continue
		var c: Combate3D = a
		if not c.muerto and (c.objetivo != null or c.saliendo or c.plantado > 0.0):
			res.append(c)
	return res


func _apuntar_heridos(delta: float) -> void:
	for a in _grupo:
		var c: Combate3D = a
		var id: int = c.get_instance_id()
		_herido[id] = maxf(0.0, float(_herido.get(id, 0.0)) - delta)
		if c.health < float(_vida_vista.get(id, c.health)) - 0.001:
			_herido[id] = GUARDIA_HERIDO_S
		_vida_vista[id] = c.health


## El compañero a quien toca proteger: sin escudo de naturaleza, en peligro (ella encima o recién herido), a GUARDIA_ALCANCE y a la vista; de varios, el de menos vida. null = nadie.
func a_quien_proteger() -> Combate3D:
	if jugador == null or not is_instance_valid(jugador):
		return null
	var mejor: Combate3D = null
	for a in aliados(GUARDIA_ALCANCE):
		var c: Combate3D = a
		if c.escudo_natural != null and is_instance_valid(c.escudo_natural) and c.escudo_natural.activo():
			continue
		var encima: bool = _plano(jugador.position - c.position).length() <= GUARDIA_PELIGRO
		if not encima and float(_herido.get(c.get_instance_id(), 0.0)) <= 0.0:
			continue
		if not Terreno3D.linea_libre(position, c.position):
			continue
		if mejor == null or c.health < mejor.health:
			mejor = c
	return mejor


func _empezar_guardia(a: Combate3D) -> void:
	c_estado = "guardando"
	_t_estado = 0.0
	_t_guardia = 0.0
	_guardia_suelta = false
	guardia_de = a
	guardias += 1
	moviendo = 0
	if objetivo == null:
		objetivo = jugador
		vista_perdida = 0.0
	pj.agarrar_baston(true, 0.1)
	pj.teñir_baston(HojaGuardia.COLOR_BASTON, HojaGuardia.ENERGIA_BASTON)
	pj.set_velocidad_animacion(1.0)
	pj.animacion_actual = ""
	# El clip de lanzar, acelerado para que su instante de soltar caiga a los GUARDIA_GESTO_S s.
	pj.jugar("lanzar", true, AnimacionesChaman.INSTANTE_LANZAR / (GUARDIA_GESTO_S * maxf(ritmo(), 0.1)))
	if mundo != null:
		hoja_guardia = HojaGuardia.crear(mundo, _cima_baston(), GUARDIA_GESTO_S)
	var casilla: Vector2i = Terreno3D.celda_de(a.position)
	PlayLog.event("chaman_guardia", {"a": String(a.name), "casilla": [casilla.x, casilla.y], "vida": snappedf(a.health, 0.1)})


func _cima_baston() -> Vector3:
	var b: BastonChaman3D = pj.baston() if pj != null else null
	return b.cima_global() if b != null else position + Vector3(0, altura * 0.8, 0)


func _ia_guardando(delta: float) -> void:
	moviendo = 0
	_t_guardia += delta
	if is_instance_valid(guardia_de):
		var d: Vector3 = _plano(guardia_de.position - position)
		if d.length() > 0.05:
			mirada = d.normalized()
			pj.mirar(mirada, 0.25)
	if _guardia_suelta:
		if _t_guardia >= GUARDIA_GESTO_S + GUARDIA_TRAS_S:
			_terminar_guardia()
		return
	if not is_instance_valid(guardia_de) or guardia_de.muerto:
		_cortar_guardia(false)
		return
	if hoja_guardia != null and is_instance_valid(hoja_guardia):
		hoja_guardia.call("seguir", _cima_baston())
	if _t_guardia < GUARDIA_GESTO_S:
		return
	_guardia_suelta = true
	_cd_guardia = GUARDIA_CD_S
	Sfx3D.play(self, SONIDO_RITUAL_BARRERA)
	if hoja_guardia != null and is_instance_valid(hoja_guardia):
		hoja_guardia.connect("llego", _al_llegar_guardia)
		hoja_guardia.call("volar", guardia_de, GUARDIA_VUELO_S)
		hoja_guardia = null                        # ya va sola
	else:
		_al_llegar_guardia(guardia_de)


func _al_llegar_guardia(a: Combate3D) -> void:
	if a == null or a.muerto:
		return
	if EscudoNaturaleza3D.poner(a, GUARDIA_ABSORBE) != null:
		guardias_puestas += 1


## Corta el gesto antes de que salga; la espera cuenta entera desde aquí, como la del ritual roto.
func _cortar_guardia(por_golpe: bool = true) -> void:
	if not _guardia_suelta:
		_cd_guardia = GUARDIA_CD_S
		if por_golpe:
			guardias_rotas += 1
			PlayLog.event("chaman_guardia_rota", {})
	_terminar_guardia()


func _terminar_guardia() -> void:
	if hoja_guardia != null and is_instance_valid(hoja_guardia):
		hoja_guardia.call("apagar")
	hoja_guardia = null
	guardia_de = null
	c_estado = "vigila"
	_t_estado = 0.0
	pj.agarrar_baston(false, 0.25)
	pj.teñir_baston(Color.WHITE, 0.0)
	pj.animacion_actual = ""


## Acabada la pelea, vuelve andando a su sitio, como los guerreros.
func _volver_a_casa(delta: float) -> void:
	var falta: float = _plano(casa - position).length()
	if falta <= SITIO_PARA:
		_fue_con_ellos = false
		return
	_v_avance = v_base("walk")
	var hacia: Vector3 = _dir_hacia(casa, delta)
	if hacia.length() > 0.01:
		mirada = hacia.normalized()
		pj.mirar(mirada, 0.1)
	if _mover_paso(hacia * minf(_v_avance * delta, falta), false, true):
		moviendo = 1


## =====================================================================================================
##  Fotograma e IA
## =====================================================================================================

## 22/12: a mitad de un ritual o de lanzar no se duerme aunque esté lejos y fuera de cámara (se quedaba congelado a medias; ver Combate3D._dormido_lejos).
func _sigue_tranquilo() -> bool:
	if _guardia_activa():
		_actualizar_grupo()                     # si no, dormido lejos no se enteraría de que los suyos pelean
		if not _grupo_en_combate().is_empty():
			return false
	return super() and c_estado == "vigila"


func _ia(delta: float) -> void:
	_t_estado += delta
	_t_roto = maxf(0.0, _t_roto - delta)
	_cd_ritual = maxf(0.0, _cd_ritual - delta)
	_cd_bola = maxf(0.0, _cd_bola - delta)
	_cd_flecha = maxf(0.0, _cd_flecha - delta)
	_cd_guardia = maxf(0.0, _cd_guardia - delta)
	if _guardia_activa():
		_actualizar_grupo()
		_apuntar_heridos(delta)
	_seguir_quietud(delta)
	_paso_empuje(delta, false)
	if _fase_empuje != FASE_NINGUNA or stun_timer > 0.0 or congelado > 0.0 or interrupcion > 0.0:
		if stun_timer > 0.0:
			stun_timer -= delta
		elif interrupcion > 0.0 and _fase_empuje == FASE_NINGUNA and congelado <= 0.0:
			interrupcion -= delta
		_interrumpir_todo()
		moviendo = 0
		return
	if quieto or jugador == null or not is_instance_valid(jugador) or jugador.muerto:
		objetivo = null
		moviendo = 0
		return
	# La guardia manda sobre ir al ritual y sobre moverse; el ritual que ya traza no se corta.
	if _guardia_activa() and _cd_guardia <= 0.0 and _t_roto <= 0.0 and c_estado in ["vigila", "yendo"]:
		var protegido: Combate3D = a_quien_proteger()
		if protegido != null:
			_empezar_guardia(protegido)
			return
	match c_estado:
		"guardando":
			_ia_guardando(delta)
		"vigila":
			_ia_vigila(delta)
		"yendo":
			_ia_yendo(delta)
		"ritual":
			moviendo = 0                            # el giro lo lleva el ritual (gira en el sitio al trazar)
		"lanzando":
			_ia_lanzando(delta)


func _ia_vigila(delta: float) -> void:
	var d: Vector3 = _plano(jugador.position - position)
	var dist: float = d.length()
	var ve: bool = _ve(DIST_VER)
	var con_ellos: bool = _guardia_activa() and not _grupo_en_combate().is_empty()      # los suyos pelean: él también, la vea o no
	_fue_con_ellos = _fue_con_ellos or con_ellos
	if ve or con_ellos:
		if objetivo == null:
			flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0), "!", Color(1, 0.85, 0.2))
			Sfx3D.play(self, snd_alerta)     # 13/11 (inventario SFX): antes no sonaba
		objetivo = jugador
		vista_perdida = 0.0
	elif objetivo != null:
		vista_perdida += delta
		if vista_perdida > TIEMPO_PERDER:
			objetivo = null
	if objetivo == null:
		moviendo = 0
		if _guardia_activa() and _fue_con_ellos:
			_volver_a_casa(delta)
		return
	if d.length() > 0.05:
		mirada = d.normalized()
	# 1) escudar antes que nada (v2: curar al herido antes que escudar)
	if _cd_ritual <= 0.0:
		var accion: String = decidir_accion()
		if accion != "atacar":
			_ritual_cura = accion == "curar"
			var grupo: Array = aliados_heridos() if _ritual_cura else aliados_sin_escudo()
			var s: Dictionary = _sitio_ritual(grupo)
			_destino_ritual = s["spot"]
			_dir_ritual = s["mira"]
			c_estado = "yendo"
			_t_estado = 0.0
			return
	if _apoya():                                # 27/12: ni distancia ni ataques: a su sitio detrás de los goblins (o a huir)
		if _t_roto > 0.0:                       # la sacudida del ritual roto: se queda en el sitio
			moviendo = 0
			return
		_ia_apoyo(delta, dist)
		return
	# 2) mantener la distancia
	moviendo = 0
	if dist < DIST_MIN:
		moviendo = 1
		_v_avance = v_base("run")
		if not _mover_paso(-mirada * _v_avance * delta):
			moviendo = 0
	elif dist > DIST_MAX:
		moviendo = 1
		_v_avance = v_base("walk")
		_mover_paso(_dir_hacia(jugador.position, delta) * _v_avance * delta, false, true)
	# 3) bolas de veneno (v2: flechas de veneno, y la bola solo si ella está quieta o escondida)
	if CHAMAN_V2:
		var tiro_libre: bool = ve and not (combate_tactico and lanz != null and lanz.muro_entre(position, jugador.position))
		var ataque: String = decidir_ataque(dist, tiro_libre)
		if ataque != "":
			_empezar_lanzar(ataque)
	elif _cd_bola <= 0.0 and ve and dist <= ALCANCE_BOLA:
		_empezar_lanzar()


func _ia_yendo(delta: float) -> void:
	var sin: Array = aliados_heridos() if (CHAMAN_V2 and _ritual_cura) else aliados_sin_escudo()
	if sin.is_empty():
		c_estado = "vigila"
		return
	var d: Vector3 = _plano(_destino_ritual - position)
	if d.length() <= LLEGADA or _t_estado > T_IR_MAX:
		_empezar_ritual()
		return
	mirada = d.normalized()
	moviendo = 1
	pj.mirar(mirada, 0.1)
	_v_avance = v_base("run")                  # 29/10: va a su sitio a paso ligero (correr): a su andar (0,47 u/s) los 5 s de T_IR_MAX no llegaban y el ritual empezaba lejos de los aliados
	_mover_paso(_dir_hacia(_destino_ritual, delta) * _v_avance * delta, false, true)


func _empezar_ritual() -> void:
	moviendo = 0
	mirada = _dir_ritual
	pj.mirar(_dir_ritual, 1.0)
	pj.set_velocidad_animacion(1.0)
	ritual = ChamanRitual.iniciar(pj, mundo, CLIP_TRAZO, CLIP_CLAVAR)
	if ritual == null:
		c_estado = "vigila"
		_cd_ritual = CD_RITUAL
		return
	c_estado = "ritual"
	_t_estado = 0.0
	rituales += 1
	_curados_onda.clear()
	if _ritual_cura:
		rituales_curar += 1
	ritual.activado.connect(_on_activado)
	ritual.terminado.connect(_on_terminado)
	ritual.interrumpido.connect(_on_interrumpido)
	ritual.runa.onda_avanza.connect(_on_onda.bind(ritual.runa))
	PlayLog.event("chaman_ritual", {"aliados": aliados_sin_escudo().size(), "cura": _ritual_cura})
	ritual_empezado.emit()


func _on_activado() -> void:
	Sfx3D.play(self, SONIDO_RITUAL_CURA if _ritual_cura else SONIDO_RITUAL_BARRERA)      # 6/12: N12 A (curar) / S06 B (barrera); antes los dos «escudo_golpe»


func _on_onda(radio: float, de_runa: RunaSuelo3D = null) -> void:
	if ritual == null or ritual.runa == null or not is_instance_valid(ritual.runa):
		return
	if de_runa != null and de_runa != ritual.runa:
		return                                     # 6/11: la onda de un ritual anterior que aún se apaga no cuenta para el de ahora
	var c: Vector3 = ritual.runa.global_position
	if _ritual_cura:
		_curar_onda(c, radio)
		return
	for a in aliados(1000.0):
		var ally: Combate3D = a
		if Vector2(ally.position.x - c.x, ally.position.z - c.z).length() <= radio:
			if _falta_escudo_ritual(ally):
				if EscudoNaturaleza3D.poner(ally) != null:
					escudos_dados += 1
					texto_en(ally, "¡Escudo!")


## v2: la onda del ritual de curar da CURA_RITUAL de vida (sin pasar de su máximo) a cada aliado herido al que llega; texto verde sobre él. La onda y la runa son las del escudo (verdes).
func _curar_onda(c: Vector3, radio: float) -> void:
	for a in aliados(1000.0):
		var ally: Combate3D = a
		if ally.health >= ally.vida_max or ally.health <= 0.0 or _curados_onda.has(ally.get_instance_id()):
			continue
		if Vector2(ally.position.x - c.x, ally.position.z - c.z).length() <= radio:
			_curados_onda[ally.get_instance_id()] = true       # `onda_avanza` suena cada fotograma: una cura por aliado y por onda
			curar_aliado(ally, CURA_RITUAL)


## v2: sube la vida de `ally` hasta `cantidad` (tope vida_max), enseña la barra y el «+n». Devuelve lo que curó de verdad.
func curar_aliado(ally: Combate3D, cantidad: float) -> float:
	var antes: float = ally.health
	ally.health = minf(ally.vida_max, ally.health + cantidad)
	var dado: float = ally.health - antes
	if dado > 0.0:
		ally._barra_t = Combate3D.TIEMPO_BARRA
		curas_dadas += 1
		CuraVfx.crear(mundo, ally, ally.altura)                  # 27/12: cruces y luz sobre el curado (el «+n» es el flotante de abajo)
		flotante(mundo, ally.position + Vector3(0, ally.altura + 0.45, 0), "+%d" % int(round(dado)), EscudoNaturaleza3D.COLOR)
	return dado


func texto_en(a: Combate3D, txt: String) -> void:
	flotante(mundo, a.position + Vector3(0, a.altura + 0.45, 0), txt, EscudoNaturaleza3D.COLOR)


func _on_terminado() -> void:
	rituales_completos += 1
	ritual = null
	c_estado = "vigila"
	_t_estado = 0.0
	_cd_ritual = CD_RITUAL
	ritual_completado.emit()


func _on_interrumpido() -> void:
	rituales_rotos += 1
	ritual = null
	c_estado = "vigila"
	_t_estado = 0.0
	_cd_ritual = CD_RITUAL
	if not muerto and pj.duracion("ritual_roto") > 0.0:          # 27/12: la sacudida del sello roto
		_t_roto = AnimacionesChamanDruida.DUR_RITUAL_ROTO / maxf(ritmo(), 0.1)
		pj.ritmo = ritmo()
		pj.set_velocidad_animacion(1.0)
		pj.animacion_actual = ""
		pj.jugar("ritual_roto", true)
	ritual_roto.emit()
	PlayLog.event("chaman_ritual_roto", {})


## 27/12: donde salta el chispazo del sello roto (la señal del daño no trae el punto: su pecho, del lado de ella).
func _punto_golpe() -> Vector3:
	var d := Vector3.ZERO
	if jugador != null and is_instance_valid(jugador):
		d = _plano(jugador.position - position).normalized()
	return position + d * GOLPE_ADELANTE + Vector3(0, altura * GOLPE_ALTO, 0)


## Corta lo que esté haciendo (ritual o lanzar) porque lo han golpeado, aturdido, congelado o empujado.
func _interrumpir_todo() -> void:
	if ritual != null and is_instance_valid(ritual) and ritual.en_curso():
		ritual.interrumpir(_punto_golpe())
	if c_estado == "lanzando":
		_terminar_lanzar()
	if c_estado == "guardando":
		_cortar_guardia()
	if c_estado == "yendo":
		c_estado = "vigila"


func receive_damage(cantidad: float, desde_nivel: int = 0) -> void:
	if _golpe_firme:                                # 27/12 R2: firme, un golpe ligero no le corta el ritual ni el lanzamiento
		super(cantidad, desde_nivel)
		return
	if ritual != null and is_instance_valid(ritual) and ritual.en_curso():
		ritual.interrumpir(_punto_golpe())      # le pegan trazando: la runa se rompe
	if c_estado == "lanzando":
		_terminar_lanzar()
	if c_estado == "guardando":
		_cortar_guardia()
	super(cantidad, desde_nivel)


## --- La bola de veneno ---

func _empezar_lanzar(tipo: String = "bola") -> void:
	var d: Vector3 = _plano(jugador.position - position)
	_dir_ritual = d.normalized() if d.length() > 0.05 else mirada
	mirada = _dir_ritual
	pj.mirar(_dir_ritual, 1.0)
	c_estado = "lanzando"
	_t_lanzar = 0.0
	_bola_soltada = false
	_tipo_lanzar = tipo
	if tipo == "flecha":
		_cd_flecha = CD_FLECHA
		# 21/11 (Pablo: «quiero que las flechas sean visibles»): la línea de mira, teñida del verde del veneno, desde que levanta el bastón hasta que suelta (INSTANTE_LANZAR s de clip).
		_apunte_es_fijo = false
		_apunte_fijado = jugador.position + Vector3(0.0, 0.8, 0.0)
		_poner_linea_de_mira(float(_lanzamiento(tipo)["suelta"]) / maxf(ritmo(), 0.1), COLOR_FLECHA_VENENO)
	else:
		_cd_bola = CD_BOLA_V2 if CHAMAN_V2 else CD_BOLA
	moviendo = 0
	_lanz_anim = _lanzamiento(tipo)
	pj.agarrar_baston(true, 0.15)
	pj.teñir_baston(COLOR_VENENO, ENERGIA_VENENO)
	pj.set_velocidad_animacion(1.0)
	pj.animacion_actual = ""
	pj.jugar(String(_lanz_anim["clip"]), true, float(_lanz_anim["vel"]))
	_encender_llama_baston()


## 27/12: clip del lanzamiento, cuándo suelta y cuánto dura (s de clip a ritmo 1), a qué velocidad va antes de soltar y por cuánto se multiplica después.
func _lanzamiento(_tipo: String) -> Dictionary:
	return {"clip": "lanzar", "suelta": AnimacionesChaman.INSTANTE_LANZAR, "dur": AnimacionesChaman.DUR_LANZAR, "vel": 1.0, "tras": 1.0}


## La llama de veneno en la cima del bastón (en el mundo, no colgada del bastón: el bastón va escalado y la llama no debe heredarlo; la sigue `_seguir_llama_baston`).
func _encender_llama_baston() -> void:
	_apagar_llama_baston()
	if not LLAMA_VENENO or mundo == null:
		return
	llama_baston = BloquesVfx.crear_veneno_chaman(false, BloquesVfx.VENENO_K_BASTON)
	mundo.add_child(llama_baston)
	_seguir_llama_baston()


func _seguir_llama_baston() -> void:
	if llama_baston == null or not is_instance_valid(llama_baston):
		return
	var b: BastonChaman3D = pj.baston() if pj != null else null
	llama_baston.global_position = b.cima_global() if b != null else global_position + Vector3(0, altura * 0.8, 0)


## Deja de echar llama (las bocanadas que ya están en el aire acaban su vida) y se suelta la referencia.
func _apagar_llama_baston() -> void:
	if llama_baston != null and is_instance_valid(llama_baston):
		if llama_baston.has_method("apagar"):
			llama_baston.call("apagar")
		else:
			llama_baston.queue_free()
	llama_baston = null


func _ia_lanzando(delta: float) -> void:
	moviendo = 0
	_seguir_llama_baston()
	_t_lanzar += delta * ritmo()         # tiempo DEL CLIP: el clip va a ritmo, así que INSTANTE_LANZAR / DUR_LANZAR (s de clip) tardan 1 / ritmo
	if not _bola_soltada and _t_lanzar >= float(_lanz_anim["suelta"]):
		if _tipo_lanzar == "flecha":
			_soltar_flecha_veneno()
		else:
			_soltar_bola()
		pj.set_velocidad_animacion(float(_lanz_anim["tras"]))
	if _t_lanzar >= float(_lanz_anim["dur"]):
		_terminar_lanzar()


func _soltar_bola() -> void:
	_bola_soltada = true
	_apagar_llama_baston()                 # el veneno sale del bastón
	Sfx3D.play(self, "veneno_bola")     # 13/11 (pack de magia): antes no sonaba
	var b: BastonChaman3D = pj.baston()
	var origen: Vector3 = b.cima_global() if b != null else position + Vector3(0, altura * 0.8, 0)
	var destino: Vector3 = jugador.position
	ultima_bola = BolaVeneno3D.lanzar(mundo, origen, destino, self, jugador, lanz)
	bolas += 1
	bola_lanzada.emit(ultima_bola)


## --- v2: la flecha de veneno (la del arquero goblin, teñida de verde: recta, VEL_FLECHA_VENENO u/s) ---

## Sale de la punta del bastón hacia donde ESTÁ la jugadora ahora (sin adelanto: si se mueve, falla), con aviso en el suelo. La burbuja y los volúmenes con solidez la paran, como a la flecha goblin
## (`_vuelo_flecha`). Al llegar: DANO_FLECHA_VENENO y una pila de veneno (`Jugador3D.envenenar_pila`).
func _soltar_flecha_veneno() -> void:
	_bola_soltada = true
	var b: BastonChaman3D = pj.baston()
	var origen: Vector3 = b.cima_global() if b != null else position + Vector3(0, altura * 0.8, 0)
	# Si la línea de mira ya se fijó, la flecha va hacia donde la línea apuntaba (lo que se ve es lo que pega); si no (AVISAR_ATAQUES apagado, lanzamiento muy corto), hacia donde está la jugadora.
	var destino: Vector3 = _apunte_fijado if _apunte_es_fijo else jugador.position + Vector3(0.0, 0.8, 0.0)
	_apunte_es_fijo = false
	_quitar_linea()
	var t_vuelo: float = maxf(origen.distance_to(destino) / VEL_FLECHA_VENENO, 0.1)
	var aviso: AvisoAtaque3D = AvisoAtaque3D.circulo(mundo, Vector3(destino.x, jugador.position.y, destino.z), RADIO_IMPACTO_FLECHA, t_vuelo, self)
	var flecha: Node3D = _crear_flecha()
	_teñir_flecha(flecha)
	mundo.add_child(flecha)
	flecha.position = origen
	flecha.look_at(destino, Vector3.UP)
	flecha.set_meta("tirador", self)          # 5/12 (guardia): quien la tira (una guardia perfecta se la devuelve)
	_apagar_llama_baston()                 # el veneno sale del bastón...
	if SONIDO_FLECHA_SALE != "":
		Sfx3D.play(self, SONIDO_FLECHA_SALE)      # 6/12: N11 B, la salida (una por flecha)
	_vestir_flecha(flecha, origen)
	var tw: Tween = flecha.create_tween()
	tw.tween_method(_vuelo_flecha_veneno.bind(flecha, origen, destino, aviso), 0.0, 1.0, t_vuelo)
	tw.tween_callback(_flecha_veneno_llega.bind(flecha, destino))
	ultima_flecha = flecha
	flechas += 1
	PlayLog.event("flecha_veneno", {})
	flecha_lanzada.emit(flecha)


## El aspecto de la flecha ya en el mundo: ...y el veneno viaja con ella, dejando estela (top_level: el giro de la flecha no tuerce la llama; la mueve _vuelo_flecha_veneno).
func _vestir_flecha(flecha: Node3D, origen: Vector3) -> void:
	if not LLAMA_VENENO:
		return
	var llama: Node3D = BloquesVfx.crear_veneno_chaman(true, BloquesVfx.VENENO_K_FLECHA, BloquesVfx.VENENO_VIDA_FLECHA)
	llama.name = "LlamaVeneno"
	llama.top_level = true
	flecha.add_child(llama)
	llama.global_position = origen


## La estela no desaparece de golpe con la flecha: se queda en el mundo y se apaga.
func _despedir_flecha(flecha: Node3D, _parada: bool, _destino: Vector3) -> void:
	var llama: Node3D = flecha.get_node_or_null("LlamaVeneno") as Node3D
	if llama != null and mundo != null:
		var pos: Vector3 = llama.global_position
		llama.reparent(mundo)
		llama.global_position = pos
		llama.call("apagar")


func _teñir_flecha(flecha: Node3D) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = COLOR_FLECHA_VENENO
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = COLOR_FLECHA_VENENO
	m.emission_energy_multiplier = 1.6
	for n in flecha.find_children("*", "MeshInstance3D", true, false):
		if (n as Node).get_parent() is EstelaFlecha3D:
			continue                                          # la estela lleva su propio material (abajo, teñida)
		(n as MeshInstance3D).material_override = m
	var estela: Node = flecha.get_node_or_null("Estela")
	if estela is EstelaFlecha3D:
		(estela as EstelaFlecha3D).poner_color(COLOR_FLECHA_VENENO)


func _vuelo_flecha_veneno(k: float, flecha: Node3D, origen: Vector3, destino: Vector3, aviso: AvisoAtaque3D) -> void:
	_vuelo_flecha(k, flecha, origen, destino)           # burbuja, solidez, llamas
	if is_instance_valid(flecha) and flecha.has_meta("parada") and aviso != null and is_instance_valid(aviso):
		aviso.cancelar()
	if is_instance_valid(flecha):
		var llama: Node3D = flecha.get_node_or_null("LlamaVeneno") as Node3D
		if llama != null:
			llama.global_position = flecha.global_position


func _flecha_veneno_llega(flecha: Node3D, destino: Vector3) -> void:
	if is_instance_valid(flecha):
		var parada: bool = flecha.has_meta("parada")
		_despedir_flecha(flecha, parada, destino)
		flecha.queue_free()
		if parada:
			return
	if jugador == null or not is_instance_valid(jugador) or jugador.muerto:
		return
	var dx: float = jugador.position.x - destino.x
	var dz: float = jugador.position.z - destino.z
	if Vector2(dx, dz).length() <= RADIO_IMPACTO_FLECHA and absf(jugador.position.y + 0.8 - destino.y) < Terreno3D.ALTO_NIVEL:
		golpe_sumicio(jugador, DANO_FLECHA_VENENO, position, "veneno")
		jugador.envenenar_pila(_duracion_pila())


func _terminar_lanzar() -> void:
	_apagar_llama_baston()                 # interrumpido antes de soltar, o al acabar
	_quitar_linea()
	_apunte_es_fijo = false
	c_estado = "vigila"
	_t_estado = 0.0
	pj.agarrar_baston(false, 0.25)
	pj.teñir_baston(Color.WHITE, 0.0)
	pj.animacion_actual = ""


func _animar() -> void:
	if c_estado == "ritual" or c_estado == "lanzando" or c_estado == "guardando":
		return                                     # el ritual, el lanzar y la guardia ponen sus clips
	if _animar_propio():
		return
	super()


## 27/12: los clips propios (acechar, huir, asomar, retirada...). false = manda el dibujo de siempre (golpe, empuje, aturdido, andar, reposo).
func _animar_propio() -> bool:
	if muerto or pj == null or _fase_empuje != FASE_NINGUNA or congelado > 0.0 or stun_timer > 0.0:
		return false
	if _t_roto > 0.0:
		if anim_orden == "hit":
			anim_orden = ""                        # el golpe que rompe el sello es la sacudida misma
		if anim_orden != "":
			return false
		pj.ritmo = ritmo()
		pj.set_velocidad_animacion(1.0)
		pj.jugar("ritual_roto", true)
		return true
	if anim_orden != "" or _t_anim > 0.0 or (quemando > 0.0 and not _quemaba):
		return false
	var rol: String = _rol_propio()
	if rol == "" or pj.duracion(rol) <= 0.0:
		return false
	pj.ritmo = ritmo()
	var base: String = "run" if rol in ["huir", "correr_agachado"] else ("walk" if rol == "retirada" else "")
	var zancada: float = zancada_goblin(base) if base != "" else 0.0
	if zancada > 0.0:                              # sin patinar: el clip a lo que pide el suelo, como andar y correr
		pj.set_velocidad_animacion(clampf(_v_avance * pj.duracion(rol) / zancada, CLIP_ANDAR_MIN, CLIP_ANDAR_MAX), false)
	else:
		pj.set_velocidad_animacion(1.0)
	pj.jugar(rol)
	var mira: Vector3 = _mira_propia(rol)
	if mira.length() > 0.01:
		pj.mirar(mira, 0.08)
	if rol in ["huir", "correr_agachado"]:
		_t_pisada -= _dt_anim
		if _t_pisada <= 0.0 and mundo != null:
			_t_pisada = T_PISADA
			_pie = -_pie
			PolvoPasos.soltar(mundo, position + Vector3(-mira.z, 0.0, mira.x) * 0.1 * _pie, mira)
	return true


func _rol_propio() -> String:
	if not _apoya() or c_estado != "vigila" or objetivo == null:
		return ""
	if _modo_apoyo == "huir" and moviendo > 0:
		return "huir"
	if _modo_apoyo == "sitio" and moviendo == 0:
		return "acechar"
	return ""


## Hacia dónde mira con `rol`: al huir y retirarse, hacia donde va (la cabeza del clip ya mira atrás).
func _mira_propia(rol: String) -> Vector3:
	return _dir_paso if rol in ["huir", "retirada"] else mirada


func _morir(ahogado: bool = false) -> void:
	if muerto:
		return
	if ritual != null and is_instance_valid(ritual) and ritual.en_curso():
		ritual.interrumpir()
	if hoja_guardia != null and is_instance_valid(hoja_guardia):
		hoja_guardia.call("apagar")
	if escudo_natural != null and is_instance_valid(escudo_natural):
		escudo_natural.queue_free()
	if pj != null and is_instance_valid(pj):
		pj.agarrar_baston(false, 0.0)
		pj.teñir_baston(Color.WHITE, 0.0)
	_apagar_llama_baston()
	_t_roto = 0.0
	c_estado = "muerto"
	super(ahogado)

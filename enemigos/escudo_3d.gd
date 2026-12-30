class_name Escudo3D
extends Node3D

## EL ESCUDO DEL GOBLIN COMO COMPONENTE (A5 de docs/PLAN_EOW.md, 21/10; §4 de docs/DISENO_FUTURO.md). Dueño: Juego.
##
## Un nodo HIJO de un `Combate3D` con vida propia, su propio `on_spell_hit` y dos PAPELES (la misma idea que `Reactivo3D.papeles`, A1; el escudo NO es un Reactivo3D
## porque no vive en una casilla: va colgado de un enemigo que se mueve):
##   `bloquea_proyectiles`  mientras está entero, un disparo DIRECTO DE FRENTE no llega al goblin: lo recibe el escudo y se avisa `bloqueado`.
##   `inflamable`           el fuego lo prende y arde `T_CONSUMO` s hasta consumirse (`consumido`). Mojado no prende (fuego sobre mojado = vapor), y el agua o el hielo
##                          apagan el que arde (`apagado_agua`), como en el resto del juego. Si el GOBLIN arde (A2: contacto con una llama), el escudo que lleva arde con él.
## Retoques por pieza: `papeles = PackedStringArray(["-inflamable"])` quita un papel y `+nombre` lo añade (como en Reactivo3D). Un escudo de hierro sería `-inflamable`.
##
## POR QUÉ UN COMPONENTE: ni el goblin ni el fuego saben qué es un escudo. Lo ÚNICO que `Combate3D` sabe es que puede tener un `escudo` y, antes de aplicar un
## disparo, preguntarle `escudo.para(direccion, hechizo)`; si responde true, el disparo ya lo ha recibido el escudo y el goblin no se entera. El fuego (A2) tampoco
## mira escudos: el escudo lee `combate.esta_ardiendo()` por su cuenta. Para armaduras, monturas… (DISENO_FUTURO §4) se repite el patrón: nodo hijo + una consulta.
##
## CÓMO SE EQUIPA: `Escudo3D.equipar(combate)`. Desde el 30/12/2026 los guerreros que el nivel crea desde su mapa nacen con él (`GUERREROS_SIEMPRE`, `de_serie`); un `Combate3D` creado a mano, no.
##
## AVISOS (A4, `Mundo3D.avisar_reaccion(nombre, punto, nodo)` con este nodo; su `tipo` es «escudo» para que el Pipeline use sus excepciones):
##   `bloqueado`   cada disparo de frente que para · `prendido` al empezar a arder · `consumido` al acabarse (quemado o roto) · `apagado_agua` si lo apagan · `mojado`.

## 28/12/2026 · AVANZA CUBIERTO (Pablo, tras PtIaGoblins: «sería mejor que bloquearan y siguieran avanzando; con un haz se quema el escudo pero sigue protegiéndole un tiempo»).
## 30/12/2026 (Pablo: «Sí enciéndela»): ENCENDIDO DE SERIE. Solo la madera; la tapadera de metal no lo nota. Encendido, arder o aguantar un chorro ya no planta al goblin (salvo el gesto corto de parar el primer impacto): anda con
## el clip de correr a su paso natural, con el escudo más alto (`AgarreEscudo3D`), no huye del fuego, no embiste y su golpe no se corta porque el chorro siga. El final (mano quemada) no cambia.
static var AVANZA_CUBIERTO: bool = true
static var T_PARA_AVANZANDO: float = 0.3      ## s que se queda plantado al parar el primer impacto (lo mismo dura el gesto: que no ande con él puesto)
static var VEL_CUBIERTO: float = 1.3          ## factor sobre el paso natural de su `run` (v_base("run") / CARRERA_GOBLIN, ≈ 1,2 u/s): 1,6 u/s. A 1,0 se consumía a 2 u de ella y no llegaba a pegar; ella anda a 1,12 y corre a 3,0

## 30/12/2026 (Pablo: «darle a los guerreros escudos siempre (de madera o metal)»; en vez de hacerlos correr). Lo miran quienes CREAN un nivel desde su mapa (la letra `W`:
## `Jugador3D.montar`; el guerrero de la vuelta: `fraga_cailiag.gd`), no `Combate3D` ni `equipar`. Las piezas `goblin` (de puzle) no lo llevan salvo `escudo=madera|metal`, ni las `goblin_coraza`.
static var GUERREROS_SIEMPRE: bool = true
const ID_GUERRERO: String = "goblin_warrior_chibi"


## Le pone el escudo de madera de serie a `c` si es un guerrero y el interruptor está encendido.
static func de_serie(c: Combate3D) -> void:
	if GUERREROS_SIEMPRE and c != null and c.pj != null and c.pj.id == ID_GUERRERO:
		equipar(c)


## Qué cuenta como «de frente»: ángulo TOTAL del cono frontal del goblin, en grados (mitad a cada lado de hacia dónde mira). 120° = ±60°: el escudo cubre el
## frente y algo de los costados, pero no el flanco puro (90°) ni la espalda. Un disparo que viaja contra la mirada del goblin (dentro del cono) se bloquea.
const ANGULO_CONO_FRONTAL: float = 120.0
const VIDA_ESCUDO: float = 60.0               ## daño que aguanta si alguien lo desgasta a mano (`_desgastar`); desde el 21/11 los hechizos que no son fuego ya NO lo desgastan
const T_CONSUMO: float = 4.0                  ## s que tarda en consumirse una vez prendido. 21/11 (Pablo: «aguanta varios segundos»): 3 → 4; mientras arde el goblin se quema el brazo y no ataca
## 21/11 (Pablo: «la debilidad es el fuego; el resto podrían empujar levemente al goblin sin hacerle daño con una animación de bloqueo acorde»). Lo que NO es fuego y llega de frente
## ni le hace daño ni desgasta el escudo: lo empuja un poco hacia atrás (sin tumbarlo: no pasa por `Combate3D.push`, que lo haría volar) y el goblin hace el clip de BLOQUEO.
const EMPUJE_BLOQUEO: float = 2.2             ## u/s de arranque del retroceso (decae con `Combate3D.DECAIMIENTO_EMPUJE`: recorre ~0,3 u, media casilla corta)
const CLIP_BLOQUEO: String = "parrybackward002"   ## se busca por nombre en el GLB del guerrero (SwordParryBackward002: el 001 es casi una pose fija, el brazo no se mueve); sin él, el «hit»
const ESTADO_BLOQUEO: String = "lanzar_bloqueo"   ## estado del grafo reducido (`lanzar*` admite cualquier clip, como el agarre del mouro)
const T_BLOQUEO_FUEGO: float = 0.45           ## 11/12: s del bloqueo cuando lo que para es una bola de FUEGO (prenda o ya ardiera): solo el gesto de parar el golpe y enseguida se sacude el brazo (bucle del brazo ardiendo), no el clip entero
const VEL_BLOQUEO: float = 1.6                ## el parry original dura ~1,3 s; acelerado se lee como un golpe parado, no como una pausa
## BRAZO ARDIENDO (21/11, Pablo: «una animación del goblin quemándose el brazo; inspírate en cuando a un hilichurl del Genshin se le quema el escudo»): mientras el escudo arde,
## el goblin NO ataca ni persigue: sacude el brazo del escudo con el codo doblado, se inclina apartándose de la llama, con la otra mano se palmea el antebrazo y da saltitos.
## Clip hecho por código sobre su Idle (`preparar_brazo_ardiendo`), en bucle; dura un CICLO y todas las oscilaciones caben un número entero de veces (el bucle no salta).
const ANIM_BRAZO_ARDIENDO: String = "BrazoArdiendo"
const ESTADO_BRAZO_ARDIENDO: String = "lanzar_brazo_ardiendo"
const CICLO_BRAZO_ARDIENDO: float = 1.6
const SACUDIDAS_CICLO: int = 14               ## sacudidas de la mano por ciclo (~8,8 por segundo)
const BALANCEOS_CICLO: int = 2                ## giros del torso a un lado y otro por ciclo
const PALMADAS_CICLO: int = 4                 ## palmadas de la otra mano sobre el antebrazo
const SALTITOS_CICLO: int = 4                 ## saltitos (la cadera sube y baja)
const SALTITO_ALTO: float = 0.05              ## fracción de la altura de la cadera en reposo
## Hueso -> [eje local, grados de la POSTURA, grados de la OSCILACIÓN, oscilaciones por ciclo]. Los del brazo izquierdo son los de `Pj3D.MANO_QUEMADA_HUESOS` (mismos ejes, más fuertes).
const BRAZO_ARDIENDO_HUESOS: Dictionary = {
	"mixamorig_LeftArm": [Vector3(0.0, 0.0, 1.0), 55.0, 10.0, SACUDIDAS_CICLO],
	"mixamorig_LeftForeArm": [Vector3(1.0, 0.0, 0.0), -80.0, 12.0, SACUDIDAS_CICLO],
	"mixamorig_LeftHand": [Vector3(0.0, 0.0, 1.0), 0.0, 55.0, SACUDIDAS_CICLO],
	"mixamorig_Spine1": [Vector3(1.0, 0.0, 0.0), 14.0, 5.0, SALTITOS_CICLO],
	"mixamorig_Spine": [Vector3(0.0, 1.0, 0.0), 0.0, 14.0, BALANCEOS_CICLO],
	"mixamorig_RightArm": [Vector3(0.0, 0.0, 1.0), -35.0, 18.0, PALMADAS_CICLO],
	"mixamorig_RightForeArm": [Vector3(1.0, 0.0, 0.0), -65.0, 22.0, PALMADAS_CICLO],
	"mixamorig_Head": [Vector3(0.0, 1.0, 0.0), 20.0, 8.0, BALANCEOS_CICLO],
}
## BLOQUEO POR MATERIAL (27/12/2026, Pablo: «si el chorro lo para el escudo. Crea animaciones de bloqueo para el escudo de madera y el escudo de metal nuevo»): dos escudos, «madera»
## (el de siempre, arde) y «metal» (una tapadera de olla: papel `-inflamable` y malla propia). Cada uno tiene un clip de GOLPE (una flecha) y otro de AGUANTE en bucle (un chorro que no
## para), construidos por código (`preparar_bloqueo`) sobre los clips de UAL 2 de `ClipsFamilia.FUENTE_UAL2_ESCUDO`. El chorro llega por `Combate3D.calentar` → `aguantar`.
## Con BLOQUEO_NUEVO = false, el bloqueo de antes (CLIP_BLOQUEO) y sin aguante; también es la reserva si el modelo no trae los clips de UAL.
static var BLOQUEO_NUEVO: bool = true
const MATERIAL_MADERA: String = "madera"
const MATERIAL_METAL: String = "metal"
const ID_TAPADERA: String = "goblin_tapadera"          ## la malla PROVISIONAL del escudo de metal (PiezaFuego3D)
const CLIP_PARA: String = "esc_para"                   ## Shield_OneShot: alza el brazo, para y lo baja
const CLIP_GUARDIA: String = "esc_aguanta"             ## Idle_Shield: guardia con el escudo delante
const CLIP_AGAZAPA: String = "esc_agazapa"             ## Shield_Dash: agazapado de 0,2 a 0,45 s; después se levanta
const ANIM_GOLPE: Dictionary = {MATERIAL_MADERA: "EscudoMaderaGolpe", MATERIAL_METAL: "EscudoMetalGolpe"}
const ANIM_AGUANTA: Dictionary = {MATERIAL_MADERA: "EscudoMaderaAguanta", MATERIAL_METAL: "EscudoMetalAguanta"}
const ESTADO_AGUANTA: String = "lanzar_bloqueo_aguanta"
const T_SUELTA_AGUANTE: float = 0.25                   ## s sin contacto del chorro antes de soltar la guardia
const T_GOLPE_ANTES_DE_AGUANTAR: float = 0.3           ## s que se ve el golpe antes de pasar al bucle si el chorro sigue (la tapadera aún está agazapada)
const VEL_GOLPE_MADERA: float = 1.2                    ## va cocida en el clip
const CICLO_AGUANTA_MADERA: float = 2.5                ## lo que dura Idle_Shield
const CICLO_AGUANTA_METAL: float = 1.2
const TEMBLORES_MADERA: int = 20                       ## temblores por ciclo (8 por segundo)
const TEMBLORES_METAL: int = 12                        ## 10 por segundo
const DASH_DESDE: float = 0.2                          ## s de Shield_Dash en que ya está detrás del escudo
const DASH_HASTA: float = 0.95                         ## s en que ya está casi de pie
const DASH_GUARDIA: Vector2 = Vector2(0.22, 0.44)      ## el tramo agazapado, ida y vuelta, del bucle de metal
const T_CAMPANAZO: float = 0.35                        ## s que vibra el brazo y la cabeza tras el golpe en el metal
const HZ_CAMPANAZO: float = 18.0
const ASOMA_CABEZA: float = -20.0                      ## grados que levanta la cara mientras está agazapado: el clip de UAL la hunde y detrás de la tapadera solo se veía pelo
## CARBONIZADO (21/11, Pablo: «que se vea visualmente el escudo quemado»): mientras arde, una capa marrón-negra que va tapando la madera hasta ALFA_CARBON_MAX al consumirse.
const COLOR_CARBON: Color = Color(0.03, 0.02, 0.02)
const ALFA_CARBON_MAX: float = 0.9
const BRASA_CARBON: float = 0.06              ## brillo de las brasas (emisión naranja de la capa) al final de la quema. Con 0,25 ya se veía rojo oscuro en vez de negro (captura «carbon» del 21/11)
## COMO UN MURO (21/11, Pablo: «cuando bloquee debería ser como si fuera un muro, teniendo en cuenta el modelo»): el escudo lleva su PROPIA caja de choque, del tamaño de su
## malla, en la capa de los reactivos. Los rayos de los hechizos la encuentran ANTES que al goblin (va delante), así que el impacto ocurre en la cara del escudo y no en el cuerpo.
const GROSOR_MIN_CHOQUE: float = 0.12         ## u: el disco es casi plano; con menos grosor un rayo rasante lo atravesaría
const T_MOJADO: float = 6.0                   ## s que un escudo mojado no prende
## MANO QUEMADA (21/10, Pablo tras el playtest): cuando el escudo termina de arder, al goblin le quema la mano: lo suelta, se queda aturdido T_MANO_QUEMADA s
## con el clip ROL_MANO_QUEMADA (si su GLB lo trae; si no, el de golpe) y el escudo se DESINTEGRA en T_DESINTEGRA s en vez de quedarse quemado en el brazo.
## El goblin NO se prende por su propio escudo. El clip es del Pipeline (diario); el disolver por celdas es V6 (`Ocluso3D`, uniform `disolver`): la malla quemada se deshace en T_DESINTEGRA s. Con
## `Ocluso3D.usar_quemado_disolver = false` (o sin material común) vuelve a encoger hasta desaparecer, como antes.
const T_MANO_QUEMADA: float = Pj3D.MANO_QUEMADA_DUR      ## 1,2 s: lo que dura el clip `mano_quemada` (Pj3D.MANO_QUEMADA_DUR), para que acaben a la vez
const T_DESINTEGRA: float = 0.8
const ROL_MANO_QUEMADA: String = "mano_quemada"
const DISTANCIA_MANO: float = 0.42            ## (SIN esqueleto) u por delante del centro del cuerpo
const ALTURA_RELATIVA: float = 0.55           ## (SIN esqueleto) a qué fracción de la altura del goblin va el centro del disco
## EN EL BRAZO (22/10): con un goblin de verdad el escudo ya no flota delante del cuerpo: va colgado del antebrazo izquierdo (el hueso `LeftForeArm`, donde ya iba el
## escudo de adorno de `Equipo3D`, que se oculta mientras el de verdad exista) y sigue cada fotograma la pose del clip. Medidas en unidades de juego, en el espacio del hueso
## (el eje Y va del codo a la muñeca; Z sale hacia fuera del brazo): el disco queda sobre la cara exterior del antebrazo, apoyado y no clavado en él.
const HUESO_ESCUDO: String = "LeftForeArm"
const ESCALA_EN_BRAZO: float = 0.62           ## el disco de la pieza mide 0,55 u (más que el torso del goblin, 0,85 de alto): sobre el brazo se queda en ~0,34 u
const POS_EN_BRAZO: Vector3 = Vector3(0.0, 0.07, 0.07)
const GIRO_EN_BRAZO: Vector3 = Vector3(0.0, 0.0, 0.0)    ## grados (X, Y, Z) en el espacio del hueso (solo si CARA_AL_FRENTE = false)
## 21/11 (Pablo, captura «cerca»: de frente el escudo iba de canto y la mano lo atravesaba): la POSICIÓN sigue al antebrazo, pero la CARA del escudo mira hacia delante
## del goblin (girada GIRO_HACIA_FUERA grados hacia su lado izquierdo, el del brazo) y se separa ADELANTE_EN_BRAZO u del brazo hacia delante, para que puño y dedos queden detrás.
const CARA_AL_FRENTE: bool = true
const GIRO_HACIA_FUERA: float = 20.0
const ADELANTE_EN_BRAZO: float = 0.16         ## con 0,10 aún asomaban los dedos por la cara del escudo en tres cuartos
const BAJADA_EN_BRAZO: float = 0.07           ## u que baja respecto al antebrazo: con 0 tapaba la cara del goblin de frente
const INCLINACION_ATRAS: float = 8.0          ## grados que se echa hacia atrás por arriba (no se ve un disco de canto vertical perfecto)
const PIEZA_EQUIPO_ADORNO: String = "escudo"  ## el id de `Equipo3D.EQUIPO` que se oculta
## 27/12/2026 (Pablo: «depura el cómo va con el brazo»): el disco va AGARRADO al antebrazo y el goblin lo porta en guardia (`AgarreEscudo3D`). Con false, todo lo de arriba como antes.
static var AGARRE_NUEVO: bool = true
## ESCUDO MOJADO (22/10): una capa translúcida azul oscura con brillo húmedo (`PiezaFuego3D.capa_mojada`) mientras `mojado_t > 0`, que se aclara en los últimos T_SECADO s.
const ALFA_ESCUDO_MOJADO: float = 0.55
const T_SECADO: float = 1.5
const ID_ENTERO: String = "goblin_escudo_entero"
const ID_QUEMADO: String = "goblin_escudo_quemado"
const PAPEL_INFLAMABLE: String = "inflamable"
const PAPEL_BLOQUEA: String = "bloquea_proyectiles"
const PAPELES_DE_SERIE: Array = [PAPEL_INFLAMABLE, PAPEL_BLOQUEA]

## METAL AL ROJO (27/12/2026, Pablo: «haz que el metal se caliente y lo suelte»; la idea: «se protege de las bolas de fuego pero el haz calienta el objeto y lo tiene que soltar; fuego más agua crea
## vapor que lo ciega y daña»; tono oportunista y cómico). Solo la tapadera. «La flecha golpea, el haz calienta»: el calor solo entra por `aguantar` (el haz sostenido, `Combate3D.calentar`).
## Al llegar a 1 la SUELTA (`estado` = «suelto»: sin escudo, defensa de goblin normal) y queda en el suelo como objeto (`TapaderaSuelo3D`); cuando se enfría vuelve a por ella UNA vez. Agua sobre
## la que lleva caliente = vapor: daño y ciego. Con METAL_SE_CALIENTA = false, como antes (el metal no se calienta).
static var METAL_SE_CALIENTA: bool = true
static var T_AL_ROJO: float = 1.5          ## s de haz con una ᛁ para pasar de fría a soltarla (los segundos ya llegan multiplicados por las ᛁ)
static var ESPERA_ENFRIAR: float = 1.0     ## s sin contacto antes de empezar a enfriarse
static var T_ENFRIA: float = 8.0           ## s de 1 a 0
static var CALOR_COGIBLE: float = 0.25     ## por debajo, se puede recoger del suelo
static var CALOR_VAPOR: float = 0.4        ## desde aquí, el agua suelta vapor en vez de mojar
static var CALOR_HUMEA: float = 0.6        ## desde aquí tiembla y humea (aviso de que va a saltar)
static var DANO_VAPOR: float = 12.0        ## vida que quita el vapor (directo: ni su escudo ni su defensa lo paran)
static var T_BRINCO: float = 0.55          ## s del respingo (Idle_Shield_Break) antes de sacudirse la mano
static var T_RECOGER: float = 0.9          ## s agachado, indefenso, para recuperarla
static var RECOGER_SUBE_DESDE: float = 0.55  ## fracción del gesto desde la que la malla sube del suelo al brazo (ahí la mano aún está abajo)
static var RECOGIDAS_MAX: int = 1          ## veces que vuelve a por ella cada goblin; a la siguiente la pierde
static var RECOGER_RADIO: float = 8.0      ## u: más lejos no va
static var RECOGER_LLEGA: float = 0.34     ## u a las que se agacha
static var RECOGER_QUIETO: float = 1.2     ## casillas: un goblin `quieto` solo la recoge si le queda así de cerca (da el paso y se agacha)
static var CALOR_SALA: float = 0.8         ## `mantener_caliente`: el calor con el que nace y del que no baja
static var T_VUELVE_CALOR: float = 2.0     ## `mantener_caliente`: s en volver tras un vapor
static var CAIDA_U: float = 1.1            ## u a las que salta la tapadera al soltarla
const CLIP_QUEMA: String = "esc_quema"     ## Idle_Shield_Break (UAL 2): el respingo al soltarla
const CLIP_RECOGE: String = "esc_recoge"   ## Farm_PlantSeed (UAL 2) recortado: se agacha a por algo del suelo
const ESTADO_QUEMA: String = "lanzar_bloqueo_quema"
const ESTADO_RECOGE: String = "lanzar_bloqueo_recoge"

## Se acabó el escudo: `causa` = «quemado» o «roto».
signal consumido(causa: String)
## Un disparo de frente chocó contra el escudo (haya hecho algo o no).
signal bloqueado(punto: Vector3)
## Se consumió ardiendo y le quemó la mano a `goblin` (para el Pipeline: chispas en la mano, el disolver del escudo).
signal mano_quemada(goblin: Combate3D)

var combate: Combate3D = null
var tipo: String = "escudo"                    ## lo lee el Pipeline (`ReaccionesVfx3D.tipo_de`) para elegir las excepciones del escudo
@export var papeles: PackedStringArray = PackedStringArray()
var vida: float = VIDA_ESCUDO
var vida_max: float = VIDA_ESCUDO
var arde_t: float = 0.0                        ## s que le quedan de arder (> 0 = está ardiendo). No se llama `quemando` a propósito: el Pipeline tomaría el nodo por un goblin
var mojado_t: float = 0.0                      ## s que le quedan mojado
var estado: String = "entero"                  ## entero · ardiendo · quemado (se consumió ardiendo) · roto (se consumió a golpes) · suelto (la tapadera al rojo, en el suelo)
var calor: float = 0.0                         ## 0..1, solo la tapadera (ver METAL AL ROJO); suelta, es el de la del suelo
## Para las salas de prueba: nace caliente (CALOR_SALA), no se enfría por debajo mientras la lleva y tras un vapor vuelve sola.
var mantener_caliente: bool = false:
	set(v):
		mantener_caliente = v
		if v and se_calienta() and calor < CALOR_SALA:
			_poner_calor(CALOR_SALA)
var recogidas: int = 0                         ## veces que la ha recogido del suelo
var _suelo: TapaderaSuelo3D = null             ## la tapadera caída (null si la lleva)
var _sin_calor_t: float = 0.0                  ## s sin contacto del haz de fuego
var _calor_frame: int = -1                     ## el haz avisa por separado al goblin y a la caja: en un fotograma cuenta la vía que más traiga, no la suma
var _calor_vias: Vector2 = Vector2.ZERO        ## (goblin, caja) s avisados en este fotograma
var _calor_dado: float = 0.0
var _desde_caja: bool = false
var _t_vapor: float = 0.0                      ## s que ignora más agua tras un vapor (el mismo hechizo avisa dos veces)
var _t_sacude: float = 0.0                     ## s del respingo antes de sacudirse la mano
var _gira_t: float = 0.0                       ## s que le quedan de volverse hacia ella tras recogerla
const T_GIRO_RECOGIDA: float = 0.5
var _recoge_t: float = 0.0                     ## s que le quedan agachado (> 0 = recogiéndola)
var _vida_al_agachar: float = 0.0
var _yendo: bool = false                       ## va andando a por ella
var _mejor_dist: float = INF
var _atasco_t: float = 0.0
var _espera_camino: float = 0.0
var _humo: GPUParticles3D = null
var bloqueos: int = 0                          ## cuántos disparos ha parado (para las pruebas y el diario de partida)
var desintegra_t: float = 0.0                  ## s que le quedan a la malla quemada antes de desaparecer (> 0 = desintegrándose)

var _entero: PiezaFuego3D = null
var _quemado: PiezaFuego3D = null
var _escala_quemado: Vector3 = Vector3.ONE
var en_brazo: bool = false                     ## true si va colgado del hueso del brazo (modelo con esqueleto); false = delante del cuerpo
var agarre: AgarreEscudo3D = null              ## 27/12: la postura y el sitio en el brazo (null sin esqueleto o con AGARRE_NUEVO = false)
var _capa_mojada: StandardMaterial3D = null    ## la capa de «mojado» sobre la malla entera (null = seco)
var _mats_quemado: Array[ShaderMaterial] = []  ## V6: materiales comunes de la malla quemada (su uniform `disolver` hace la desintegración)
var disolver: float = 0.0                      ## V6: 0..1, cuánto lleva deshecho (lo lee la prueba; 0 si no se usa el disolver)
var empujes_bloqueo: int = 0                   ## 21/11: cuántas veces un hechizo que no era fuego lo empujó (pruebas)
var giros_cubrirse: int = 0                    ## 21/11: cuántas veces se giró a cubrirse tras un golpe por la espalda o el costado (pruebas)
var _defensa_previa: float = 0.0               ## la defensa del goblin antes del escudo: se la devuelve al consumirse («que pelee pero sin la ventaja»)
var _capa_carbon: StandardMaterial3D = null    ## la capa de carbonizado mientras arde (null = sin quemar)
var _choque: Area3D = null                     ## la caja de choque del escudo (ver COMO UN MURO)
var _bucle_ardiendo: bool = false              ## true mientras está pedido el clip del brazo ardiendo
var _cubierto: bool = false                    ## AVANZA CUBIERTO: ya se ha apuntado que ha empezado (ver `_empieza_a_cubrirse`)
var _planta_t: float = 0.0                     ## s que le quedan plantado parando el primer impacto
var material: String = MATERIAL_MADERA         ## «madera» | «metal»
var _aguanta_t: float = 0.0                    ## s que le quedan de aguantar el chorro sin más contacto (> 0 = plantado detrás del escudo)
var _t_golpe: float = 99.0                     ## s desde el último gesto de parar un golpe
var _dir_golpe: Vector3 = Vector3.ZERO         ## hacia dónde viajaba el último disparo recibido
var _repetido: bool = false                    ## true mientras se recibe otro aviso del mismo chorro (ver _es_el_mismo_chorro): no se repite ni el gesto ni el empujón


## La caja de choque: un Area3D que reenvía el golpe al escudo. Los hechizos la tratan como a cualquier reactivo (`on_spell_hit` con tres argumentos).
class ChoqueEscudo extends Area3D:
	var escudo: Escudo3D = null

	func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if escudo != null and is_instance_valid(escudo):
			escudo.on_spell_hit(rune_data, direccion, hechizo)

	## El haz sostenido avisa a lo que toca: si toca la cara del escudo y no el cuerpo, el aviso llega igual al goblin.
	func calentar(segundos: float, elemento: String) -> void:
		if escudo != null and is_instance_valid(escudo) and escudo.combate != null and is_instance_valid(escudo.combate):
			escudo._desde_caja = true
			escudo.combate.calentar(segundos, elemento)
			escudo._desde_caja = false


## Le pone un escudo a `c` (o devuelve el que ya tiene). `con_modelo = false` fuerza las formas sencillas de PiezaFuego3D. `p_material`: «madera» (de serie) o «metal».
static func equipar(c: Combate3D, con_modelo: bool = true, p_material: String = MATERIAL_MADERA) -> Escudo3D:
	if c == null:
		return null
	if c.escudo != null and is_instance_valid(c.escudo):
		return c.escudo
	var e := Escudo3D.new()
	e.name = "Escudo"
	e.combate = c
	var opc: Dictionary = {} if con_modelo else {"modelos": false}
	e.material = MATERIAL_METAL if p_material == MATERIAL_METAL else MATERIAL_MADERA
	if e.material == MATERIAL_METAL:
		e.papeles = PackedStringArray(["-" + PAPEL_INFLAMABLE])      # no arde: no necesita malla quemada
		e._entero = PiezaFuego3D.crear(ID_TAPADERA, opc)
	else:
		e._entero = PiezaFuego3D.crear(ID_ENTERO, opc)
		e._quemado = PiezaFuego3D.crear(ID_QUEMADO, opc)
	if e._entero != null:
		e.add_child(e._entero)
	if e._quemado != null:
		e._quemado.visible = false
		e.add_child(e._quemado)
		# V6: la malla quemada se dibuja con el material común para poder DISOLVERSE por celdas (con el borde de brasa) al desintegrarse.
		Ocluso3D.preparar()                                  # idempotente; el parámetro global no hace nada mientras nadie lo active
		e._mats_quemado = Ocluso3D.convertir_nodo(e._quemado)
		for m in e._mats_quemado:
			Ocluso3D.configurar_disolver(m, Ocluso3D.DISOLVER_COLOR, Ocluso3D.DISOLVER_CELDA_ESCUDO)
	c.escudo = e
	e._defensa_previa = c.defensa
	c.defensa = maxf(c.defensa, Dano.DEF_ESCUDO)          # 29/10 (DANO_Y_TINTA): el guerrero con escudo lleva defensa 5 (el resto de goblins, 2)
	c.add_child(e)
	e._colocar()
	e._crear_choque()
	if c.pj != null and is_instance_valid(c.pj):
		preparar_brazo_ardiendo(c.pj)
		preparar_bloqueo(c.pj)
		if AGARRE_NUEVO and e.en_brazo:
			e._poner_agarre()
	if e.en_brazo and c.pj != null and is_instance_valid(c.pj):
		c.pj.poner_equipo_visible(PIEZA_EQUIPO_ADORNO, false)     # el de adorno del brazo ya no hace falta (se vería doble)
	e.mano_quemada.connect(func(g: Combate3D) -> void:            # las chispas de la mano: Pipeline (VfxReaccion3D), enganchadas a la señal de arriba
		if g != null and is_instance_valid(g) and g.pj != null:
			VfxReaccion3D.mano_quemada(g.pj, T_MANO_QUEMADA))
	return e


## 27/12: el modificador va el ÚLTIMO del esqueleto (después de ProporcionChibi), así que ve y deja la pose final.
func _poner_agarre() -> void:
	var sk: Skeleton3D = combate.pj._esqueleto()
	if sk == null:
		return
	var a := AgarreEscudo3D.new()
	a.name = "AgarreEscudo"
	sk.add_child(a)
	if not a.preparar(self, combate.pj):
		a.queue_free()
		return
	agarre = a
	a.aplicar(0.0)


## 21/11 (arena de combate, pieza `goblin_escudo` de Puzle3D): un goblin guerrero con su combate y su escudo, colgado de `p_mundo` en `pos`. null si falta el modelo.
## 27/12: con `p_material` = «metal» el que sale lleva espada y la tapadera. 28/12: es `goblin_tapadero`, con cuerpo propio (el espadachín queda de reserva).
static func invocar_goblin_escudo(p_mundo: Node3D, pos: Vector3, p_jugador: Jugador3D = null, p_lanz: Lanzador3D = null, p_material: String = MATERIAL_MADERA) -> Combate3D:
	if p_mundo == null or not p_mundo.has_method("_personaje"):
		return null
	var ids: Array = ["goblin_tapadero", "goblin_espadachin", "goblin_warrior_chibi"] if p_material == MATERIAL_METAL else ["goblin_warrior_chibi"]
	var modelo: Pj3D = p_mundo.call("_personaje", ids, pos)
	if modelo == null:
		return null
	var lista: Variant = p_mundo.get("_goblins")
	if lista is Array:
		(lista as Array).append(modelo)
	var c: Combate3D = Combate3D.equipar(modelo, p_mundo, p_jugador, p_lanz)
	equipar(c, true, p_material)
	return c


## ¿Tiene ocupado al goblin? Mientras el escudo arde se quema el brazo, y mientras aguanta un chorro está plantado detrás de él: ni ataca ni persigue (lo consulta `Combate3D._ia`).
## Con AVANZA_CUBIERTO y madera, solo el gesto corto del primer impacto.
func ocupa_al_goblin() -> bool:
	if avanza_cubierto():
		return _planta_t > 0.0
	return (esta_ardiendo() or esta_aguantando()) and combate != null and is_instance_valid(combate) and not combate.muerto


## ¿Va (o puede ir ya) andando detrás del escudo? Lo consultan `Combate3D._ia`, `_animar` y la postura (`AgarreEscudo3D`).
func avanza_cubierto() -> bool:
	return AVANZA_CUBIERTO and material == MATERIAL_MADERA and esta_activo() and (esta_ardiendo() or esta_aguantando())


## Velocidad (u/s, antes de estados) a la que avanza cubierto: el paso natural de su `run`, sin la CARRERA_GOBLIN.
func v_cubierto() -> float:
	return combate.v_base("run") / maxf(Combate3D.CARRERA_GOBLIN, 0.01) * VEL_CUBIERTO


func _distancia_jugadora() -> float:
	if combate == null or not is_instance_valid(combate) or combate.jugador == null or not is_instance_valid(combate.jugador):
		return -1.0
	var d: Vector3 = combate.jugador.position - combate.position
	return snappedf(Vector2(d.x, d.z).length(), 0.01)


## AVANZA CUBIERTO: empieza (prende o le pilla un chorro). Corta la embestida, se planta lo que dura el gesto (no si está dando un golpe: ese no se toca) y va a por ella.
func _empieza_a_cubrirse() -> void:
	if _cubierto or not avanza_cubierto():
		return
	_cubierto = true
	if combate._embestida != null and combate._embestida.activo():
		combate._cancelar_ataque()
	if combate._ataque <= 0.0:
		_planta_t = T_PARA_AVANZANDO
		if combate.pj != null and is_instance_valid(combate.pj) and combate.pj.animacion_actual == ESTADO_BLOQUEO:
			combate._t_anim = minf(combate._t_anim, T_PARA_AVANZANDO)     # un gesto largo ya puesto: que no ande con él
	if combate.objetivo == null and combate.jugador != null and is_instance_valid(combate.jugador):
		combate.objetivo = combate.jugador
	PlayLog.event("escudo_avanza", {"distancia": _distancia_jugadora(), "estado": estado})


func esta_aguantando() -> bool:
	return _aguanta_t > 0.0


## Un chorro sigue dando de frente en el escudo (lo llama `Combate3D.calentar` cada fotograma de contacto): se planta detrás con el bucle de aguante de su material, y lo suelta
## T_SUELTA_AGUANTE s después del último contacto. El brazo ardiendo manda sobre esto; aturdido, congelado o volando no se cubre.
func aguantar(segundos: float, elemento: String) -> void:
	if elemento == "fuego" and se_calienta() and esta_activo():
		_calentar_metal(segundos)
		if estado != "entero":
			return                              # acaba de soltarla
	if not BLOQUEO_NUEVO or not _puede_aguantar():
		return
	var pj: Pj3D = combate.pj
	if pj == null or not is_instance_valid(pj) or pj._ap == null or not pj._ap.has_animation(String(ANIM_AGUANTA[material])):
		return
	if _aguanta_t <= 0.0 and not (AVANZA_CUBIERTO and material == MATERIAL_MADERA):
		combate._cancelar_ataque()                 # (avanzando cubierto, que el chorro dé en el escudo no le corta el golpe)
	_aguanta_t = T_SUELTA_AGUANTE
	_empieza_a_cubrirse()


func _puede_aguantar() -> bool:
	return combate != null and is_instance_valid(combate) and esta_activo() and not esta_ardiendo() \
		and combate.stun_timer <= 0.0 and combate.congelado <= 0.0 and combate._fase_empuje == Combate3D.FASE_NINGUNA


## Cada fotograma de física mientras aguanta: pide el bucle cuando el golpe ya se ha visto y sostiene `_t_anim` para que ni el andar ni el reposo lo pisen.
func _paso_aguante(delta: float) -> void:
	_t_golpe += delta
	if _aguanta_t <= 0.0:
		return
	_aguanta_t -= delta
	if _aguanta_t <= 0.0 or not _puede_aguantar():
		_soltar_aguante()
		return
	var pj: Pj3D = combate.pj
	if pj == null or not is_instance_valid(pj) or combate.anim_orden != "":
		return
	if avanza_cubierto():
		if pj.animacion_actual == ESTADO_AGUANTA:      # el interruptor se encendió con la guardia ya puesta
			pj.animacion_actual = ""
			combate._t_anim = 0.0
		return                                          # anda cubierto: sin bucle de aguante
	var golpe_visto: bool = pj.animacion_actual == ESTADO_BLOQUEO and _t_golpe >= T_GOLPE_ANTES_DE_AGUANTAR
	if combate._t_anim > 0.1 and not golpe_visto:
		return
	combate._t_anim = maxf(combate._t_anim if not golpe_visto else 0.0, 0.1)
	if pj.animacion_actual != ESTADO_AGUANTA:
		var arbol: ArbolAnimPj = pj.arbol()
		if arbol != null and arbol.pedir(ESTADO_AGUANTA, String(ANIM_AGUANTA[material]), {"bucle": Animation.LOOP_LINEAR, "vel": 1.0, "mezcla": 0.12}):
			pj.animacion_actual = ESTADO_AGUANTA
			pj.set_velocidad_animacion(1.0, false)


## Deja la guardia y vuelve a la animación normal (solo si lo que se ve es el bucle: un golpe o un ataque en curso no se cortan).
func _soltar_aguante() -> void:
	_aguanta_t = 0.0
	if combate == null or not is_instance_valid(combate) or combate.pj == null or not is_instance_valid(combate.pj):
		return
	if combate.pj.animacion_actual == ESTADO_AGUANTA:
		combate.pj.animacion_actual = ""
		combate._t_anim = 0.0


# ---------------------------------------------------------------------------------------------------------------------
#  METAL AL ROJO (27/12/2026)
# ---------------------------------------------------------------------------------------------------------------------

func se_calienta() -> bool:
	return METAL_SE_CALIENTA and material == MATERIAL_METAL


## La tapadera que está en el suelo, o null si la lleva (o no la hay).
func quieto_en_suelo() -> TapaderaSuelo3D:
	return _suelo if _suelo != null and is_instance_valid(_suelo) and not _suelo.is_queued_for_deletion() else null


func _calentar_metal(segundos: float) -> void:
	var f: int = Engine.get_process_frames()
	if f != _calor_frame:
		_calor_frame = f
		_calor_vias = Vector2.ZERO
		_calor_dado = 0.0
	_calor_vias[1 if _desde_caja else 0] += segundos
	var nuevo: float = maxf(_calor_vias.x, _calor_vias.y) - _calor_dado
	if nuevo <= 0.0:
		return
	_calor_dado += nuevo
	_sin_calor_t = 0.0
	mojado_t = 0.0                               # el haz la seca
	_poner_calor(calor + nuevo / maxf(T_AL_ROJO, 0.01))
	if calor >= 0.9999:
		_soltar_por_calor()


func _poner_calor(v: float) -> void:
	calor = clampf(v, 0.0, 1.0)
	if _entero != null and is_instance_valid(_entero) and _entero.id == ID_TAPADERA:
		_entero.poner_calor(calor)
	var humea: bool = calor >= CALOR_HUMEA and estado == "entero"
	if humea and _humo == null and is_inside_tree():
		_humo = VfxPuzle3D.vapor(self, Vector3(0.0, 0.12, 0.05), 0.35, true)
	elif not humea and _humo != null:
		if is_instance_valid(_humo):
			_humo.queue_free()
		_humo = null


func _paso_calor(delta: float) -> void:
	if _gira_t > 0.0:
		_gira_t -= delta
		if combate.pj != null and is_instance_valid(combate.pj):
			combate.pj.mirar(combate.mirada, delta * 0.5 if _gira_t > 0.0 else 1.0)
	_t_vapor = maxf(0.0, _t_vapor - delta)
	_espera_camino = maxf(0.0, _espera_camino - delta)
	if _t_sacude > 0.0:
		_t_sacude -= delta
		if _t_sacude <= 0.0 and combate.congelado <= 0.0:
			_quemar_mano("")
	if _recoge_t > 0.0 and (combate.patina > 0.0 or combate.health < _vida_al_agachar - 0.001 or combate.stun_timer > 0.0 or combate.interrupcion > 0.0 or combate.congelado > 0.0 \
			or combate.cegado > 0.0 or combate._fase_empuje != Combate3D.FASE_NINGUNA):
		_cortar_recogida()                       # un golpe mientras se agacha: el gesto empieza de nuevo
	if not se_calienta() or estado != "entero":
		return
	_sin_calor_t += delta
	var frio: bool = _sin_calor_t > ESPERA_ENFRIAR
	if mantener_caliente:
		if calor < CALOR_SALA:
			_poner_calor(minf(CALOR_SALA, calor + CALOR_SALA / maxf(T_VUELVE_CALOR, 0.01) * delta))
		elif frio and calor > CALOR_SALA:
			_poner_calor(maxf(CALOR_SALA, calor - delta / maxf(T_ENFRIA, 0.01)))
	elif frio and calor > 0.0:
		_poner_calor(calor - delta / maxf(T_ENFRIA, 0.01))


## Quema: la suelta, con respingo y sacudida de mano. No le quita vida.
func _soltar_por_calor() -> void:
	if estado != "entero" or combate == null or not is_instance_valid(combate) or combate.muerto:
		return
	_soltar_aguante()
	combate._cancelar_ataque()
	combate._carga = 0.0
	estado = "suelto"
	mojado_t = 0.0
	_actualizar_mojado()
	_poner_calor(calor)                          # quita el humo del brazo
	_apagar_choque()
	combate.defensa = _defensa_previa
	_crear_suelo()
	combate.texto("¡Quema!", Color(1.0, 0.55, 0.2), 0.3)
	Sfx.play_en(combate, "siseo_apagado", _pos_mundo())
	combate.stun_timer = maxf(combate.stun_timer, T_BRINCO + T_MANO_QUEMADA)
	if _pedir_clip(ESTADO_QUEMA, CLIP_QUEMA, 1.0):
		combate._t_anim = maxf(combate._t_anim, T_BRINCO)
		_t_sacude = T_BRINCO
	else:
		_quemar_mano("")
	PlayLog.event("tapadera_suelta", {"recogidas": recogidas})
	if recogidas >= RECOGIDAS_MAX:
		PlayLog.event("tapadera_perdida", {})


func _pedir_clip(nombre_estado: String, clip: String, vel: float) -> bool:
	var pj: Pj3D = combate.pj
	if pj == null or not is_instance_valid(pj) or pj._ap == null or not pj._ap.has_animation(clip):
		return false
	var arbol: ArbolAnimPj = pj.arbol()
	if arbol == null or not arbol.pedir(nombre_estado, clip, {"bucle": Animation.LOOP_NONE, "vel": vel, "mezcla": 0.1}):
		return false
	pj.animacion_actual = nombre_estado
	pj.set_velocidad_animacion(1.0, false)
	combate.anim_orden = ""
	return true


## La malla (la misma, al mismo tamaño) pasa del brazo al suelo.
func _crear_suelo() -> void:
	if _entero == null or combate.mundo == null or not is_instance_valid(combate.mundo):
		return
	var desde: Transform3D = global_transform
	_suelo = TapaderaSuelo3D.new()
	_suelo.name = "TapaderaSuelo"
	combate.mundo.add_child(_suelo)
	remove_child(_entero)
	_suelo.lanzar(self, _entero, desde, _sitio_caida(), calor)


## Dónde cae: a un lado (el del brazo primero), en una casilla pisable de su mismo nivel; si no hay, a sus pies.
func _sitio_caida() -> Vector3:
	var fwd := Vector3(combate.mirada.x, 0.0, combate.mirada.z)
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(0.0, 0.0, 1.0)
	for dist in [CAIDA_U, CAIDA_U * 0.65]:
		for ang in [90.0, 135.0, -90.0, -135.0, 45.0, -45.0]:
			var p: Vector3 = combate.position + fwd.rotated(Vector3.UP, deg_to_rad(ang)) * float(dist)
			if _sitio_vale(p):
				return p
	return combate.position


func _sitio_vale(p: Vector3) -> bool:
	var c: Vector2i = Terreno3D.celda_de(p)
	var c0: Vector2i = Terreno3D.celda_de(combate.position)
	if not Terreno3D.en_mapa(c) or Terreno3D.es_agua(c) or Terreno3D.es_vacio(c):
		return false
	var nivel: int = Terreno3D.altura_en(c0)
	if c != c0 and (not Terreno3D.pisable(c, nivel, false, nivel, false, Terreno3D.es_parcial(c)) or absf(Terreno3D.y_pies(c) - combate.position.y) > 0.3):
		return false
	if Terreno3D.es_parcial(c) and Terreno3D.choca_huella(c, p):
		return false
	return Terreno3D.linea_libre(combate.position, p)


## 27/12/2026 · OPORTUNISTA (lo consulta `Combate3D._ia`): con la tapadera fría en el suelo deja la pelea, va, se agacha y la recupera. Devuelve si este fotograma está en ello.
func ia_recoger(delta: float) -> bool:
	if estado != "suelto" or recogidas >= RECOGIDAS_MAX or combate == null or not is_instance_valid(combate) or combate.muerto:
		return false
	var t: TapaderaSuelo3D = quieto_en_suelo()
	if t == null or t.en_vuelo() or t.calor >= CALOR_COGIBLE or combate.cegado > 0.0 or _t_sacude > 0.0:
		_cortar_recogida()
		return false
	var d: Vector3 = t.global_position - combate.position
	d.y = 0.0
	var largo: float = d.length()
	if _recoge_t > 0.0:
		combate.moviendo = 0
		combate._t_anim = maxf(combate._t_anim, 0.1)
		_recoge_t -= delta
		if _recoge_t <= 0.0:
			_recuperar()
		else:
			var hecho: float = 1.0 - _recoge_t / maxf(T_RECOGER, 0.01)
			if hecho > RECOGER_SUBE_DESDE:
				_colocar()                           # el sitio que tendría en el brazo ahora mismo
				t.subir((hecho - RECOGER_SUBE_DESDE) / maxf(1.0 - RECOGER_SUBE_DESDE, 0.01), global_transform)
		return true
	if not _yendo:
		if _espera_camino > 0.0 or largo > RECOGER_RADIO or (combate.quieto and largo > RECOGER_QUIETO * Terreno3D.casilla):
			return false
		if not _hay_camino(t.global_position):
			_espera_camino = 2.0
			return false
		_yendo = true
		_mejor_dist = INF
		_atasco_t = 0.0
		combate._cancelar_ataque()
	if largo > RECOGER_RADIO:
		_yendo = false
		return false
	combate._carga = 0.0
	if largo > 0.001:
		combate.mirada = d / largo
	if largo > RECOGER_LLEGA:
		if largo < _mejor_dist - 0.05:
			_mejor_dist = largo
			_atasco_t = 0.0
		else:
			_atasco_t += delta
			if _atasco_t > 1.5:                  # no llega: se rinde un rato y vuelve a la pelea
				_yendo = false
				_espera_camino = 4.0
				return false
		combate.moviendo = 1
		combate.estado = "busca"
		combate._v_avance = combate.v_base("walk") * 1.3 * combate.vel_mult()
		combate._modo_marcha = ""
		combate._mover_paso(combate._dir_hacia(t.global_position, delta) * combate._v_avance * delta, false, true)
		return true
	combate.moviendo = 0
	combate._cancelar_ataque()
	_recoge_t = T_RECOGER
	_vida_al_agachar = combate.health
	if combate.pj != null and is_instance_valid(combate.pj):
		combate.pj.mirar(combate.mirada, 1.0)
		var largo_clip: float = combate.pj._ap.get_animation(CLIP_RECOGE).length if combate.pj._ap != null and combate.pj._ap.has_animation(CLIP_RECOGE) else T_RECOGER
		if _pedir_clip(ESTADO_RECOGE, CLIP_RECOGE, largo_clip / maxf(T_RECOGER, 0.01)):
			combate._t_anim = maxf(combate._t_anim, 0.1)
	return true


func _hay_camino(meta: Vector3) -> bool:
	var a: Vector2i = Terreno3D.celda_de(combate.position)
	var b: Vector2i = Terreno3D.celda_de(meta)
	if a == b or (Terreno3D.linea_libre(combate.position, meta) and Caminos3D.recta_andable(combate.position, meta)):
		return true
	return not Caminos3D.camino(a, b).is_empty()


## Cuánto lleva del gesto de recogerla (0..1); -1 si no la está recogiendo.
func progreso_recoger() -> float:
	return 1.0 - _recoge_t / maxf(T_RECOGER, 0.01) if _recoge_t > 0.0 else -1.0


func _cortar_recogida() -> void:
	_yendo = false
	if _recoge_t <= 0.0:
		return
	_recoge_t = 0.0
	var t: TapaderaSuelo3D = quieto_en_suelo()
	if t != null:
		t.soltar()                               # si la llevaba a medio subir, vuelve a su sitio
	if combate != null and is_instance_valid(combate) and combate.pj != null and is_instance_valid(combate.pj) and combate.pj.animacion_actual == ESTADO_RECOGE:
		combate.pj.animacion_actual = ""
		combate._t_anim = 0.0


func _recuperar() -> void:
	var t: TapaderaSuelo3D = quieto_en_suelo()
	if t == null or _entero == null or not is_instance_valid(_entero):
		return
	var c: float = t.calor
	t.remove_child(_entero)
	add_child(_entero)
	_entero.transform = Transform3D.IDENTITY
	for g in _entero.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).transparency = 0.0
	t.queue_free()
	_suelo = null
	estado = "entero"
	recogidas += 1
	if _entero.viva != null:
		_entero.viva.quieta()
		_entero.viva.poner_suelo(-100000.0)
	if agarre != null and is_instance_valid(agarre):
		agarre.recogida_hecha()                   # ya está en la guardia: sin volver a entrar en ella
	_yendo = false
	_recoge_t = 0.0
	_sin_calor_t = 0.0
	_poner_calor(maxf(c, CALOR_SALA) if mantener_caliente else c)
	if _choque != null and is_instance_valid(_choque):
		_choque.collision_layer = Lanzador3D.CAPA_REACTIVO
		_choque.set_deferred("monitorable", true)
	combate.defensa = maxf(combate.defensa, Dano.DEF_ESCUDO)
	if combate.jugador != null and is_instance_valid(combate.jugador):
		var a_ella: Vector3 = combate.jugador.position - combate.position
		a_ella.y = 0.0
		if a_ella.length() > 0.01:
			combate.mirada = a_ella.normalized()      # se planta otra vez de cara a ella (si no, un goblin `quieto` se quedaba mirando al suelo de al lado)
			_gira_t = T_GIRO_RECOGIDA                  # las reglas ya miran a ella; el cuerpo gira en un momento, sin que el disco salte
	_colocar()
	combate._t_anim = 0.0
	if combate.pj != null and is_instance_valid(combate.pj):
		combate.pj.animacion_actual = ""
	combate.texto("¡Mi tapadera!", Color(0.8, 0.75, 0.55), 0.28)
	PlayLog.event("tapadera_recogida", {"calor": snappedf(c, 0.01)})


## Agua sobre la tapadera caliente que lleva: no moja, suelta una nube que lo daña y lo ciega. Conserva la tapadera.
func _vapor() -> void:
	_t_vapor = 0.6
	_sin_calor_t = 0.0
	_poner_calor(0.0)
	mojado_t = 0.0
	_soltar_aguante()
	var punto: Vector3 = _pos_mundo()
	if combate.mundo != null and is_instance_valid(combate.mundo):
		VfxReaccion3D.vapor(combate.mundo, punto, 0.8)     # una sola nube suya (más la de la casilla): tiene que seguir viéndose él
	Sfx.play_en(combate, "siseo_apagado", punto)
	if Terreno3D.estados != null:
		Terreno3D.estados.poner(Terreno3D.celda_de(combate.position), EstadosSuelo3D.VAPOR, true)
	combate._cancelar_ataque()
	combate._carga = 0.0
	combate.texto("¡Vapor!", Color(0.92, 0.92, 0.95), 0.3)
	combate._num_elemento = "agua"
	combate.receive_damage(DANO_VAPOR)
	if not combate.muerto:
		combate.perder_de_vista(Combate3D.CEGADO_S)     # lo mismo que ciega el agua sobre quien arde
	PlayLog.event("tapadera_vapor", {"dano": DANO_VAPOR})


## La caja de choque del tamaño de la malla del escudo (en el espacio del escudo, que ya lleva la escala del brazo). Sin malla, un disco aproximado.
func _crear_choque() -> void:
	_choque = ChoqueEscudo.new()
	_choque.name = "ChoqueEscudo"
	_choque.escudo = self
	_choque.collision_layer = Lanzador3D.CAPA_REACTIVO
	_choque.collision_mask = 0
	_choque.monitoring = false
	_choque.monitorable = true
	var caja := AABB(Vector3(-0.28, -0.28, -0.04), Vector3(0.56, 0.56, 0.08))
	if _entero != null:
		var hay: bool = false
		for mi in _entero.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi as MeshInstance3D
			if m.mesh == null or String(m.name).begins_with("int_"):     # 27/12: el agarre interior no engorda la caja
				continue
			var t: Transform3D = _transform_hasta(m, _entero)     # en el espacio del escudo (el padre de la malla entera)
			var a: AABB = t * m.mesh.get_aabb()
			caja = a if not hay else caja.merge(a)
			hay = true
	var forma := BoxShape3D.new()
	var tam: Vector3 = caja.size
	var minimo: float = GROSOR_MIN_CHOQUE / maxf(ESCALA_EN_BRAZO, 0.01)
	forma.size = Vector3(maxf(tam.x, minimo), maxf(tam.y, minimo), maxf(tam.z, minimo))
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = caja.get_center()
	_choque.add_child(cs)
	add_child(_choque)


## La transformación de `n` relativa a `hasta` (subiendo por los padres).
static func _transform_hasta(n: Node3D, hasta: Node3D) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var x: Node = n
	while x != null and x != hasta:
		if x is Node3D:
			t = (x as Node3D).transform * t
		x = x.get_parent()
	return (hasta.transform * t) if x == hasta else t


func _apagar_choque() -> void:
	if _choque != null and is_instance_valid(_choque):
		_choque.set_deferred("monitorable", false)
		_choque.collision_layer = 0


## Construye (una vez por modelo) el clip ANIM_BRAZO_ARDIENDO sobre el Idle del goblin. Devuelve si el modelo lo tiene.
static func preparar_brazo_ardiendo(pj: Pj3D) -> bool:
	if pj == null or pj._ap == null:
		return false
	if pj._ap.has_animation(ANIM_BRAZO_ARDIENDO):
		return true
	var idle_n: String = pj._buscar_clip("idle")
	var sk: Skeleton3D = pj._esqueleto()
	if idle_n == "" or sk == null:
		return false
	var idle: Animation = pj._ap.get_animation(idle_n)
	var prefijo: String = String(pj._ap.get_node(pj._ap.root_node).get_path_to(sk)) + ":"
	var dest := Animation.new()
	dest.length = CICLO_BRAZO_ARDIENDO
	dest.loop_mode = Animation.LOOP_LINEAR
	var n: int = maxi(int(ceil(CICLO_BRAZO_ARDIENDO * 60.0)), 2)     # 60 fotogramas por segundo: 14 sacudidas por ciclo necesitan muestras finas
	var hips_y: float = 0.0
	for i in range(idle.get_track_count()):
		var tipo: int = idle.track_get_type(i)
		if tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_POSITION_3D:
			continue
		var nom: String = String(idle.track_get_path(i)).get_slice(":", 1)
		if sk.find_bone(nom) < 0:
			continue
		var d: int = dest.add_track(tipo)
		dest.track_set_path(d, NodePath(prefijo + nom))
		if tipo == Animation.TYPE_POSITION_3D and nom.ends_with("Hips"):
			hips_y = absf(idle.position_track_interpolate(i, 0.0).y)
		for f in range(n + 1):
			var u: float = float(f) / float(n)
			var t: float = CICLO_BRAZO_ARDIENDO * u
			var ts: float = fposmod(t, maxf(idle.length, 0.001))
			if tipo == Animation.TYPE_ROTATION_3D:
				var q: Quaternion = idle.rotation_track_interpolate(i, ts)
				if BRAZO_ARDIENDO_HUESOS.has(nom):
					q = q * giro_brazo_ardiendo(nom, u)
				dest.rotation_track_insert_key(d, t, q)
			else:
				var p: Vector3 = idle.position_track_interpolate(i, ts)
				if nom.ends_with("Hips"):
					p.y += hips_y * SALTITO_ALTO * absf(sin(PI * SALTITOS_CICLO * u))
				dest.position_track_insert_key(d, t, p)
	var lib: AnimationLibrary = pj._ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		pj._ap.add_animation_library("", lib)
	lib.add_animation(ANIM_BRAZO_ARDIENDO, dest)
	return true


## Construye (una vez por modelo) los cuatro clips de bloqueo sobre los de UAL 2. Devuelve si el modelo los tiene. La cadera no se desplaza en planta (Shield_Dash avanza): solo sube y baja.
static func preparar_bloqueo(pj: Pj3D) -> bool:
	if pj == null or pj._ap == null:
		return false
	var ap: AnimationPlayer = pj._ap
	if ap.has_animation(String(ANIM_AGUANTA[MATERIAL_METAL])):
		return true
	var sk: Skeleton3D = pj._esqueleto()
	if sk == null or not ap.has_animation(CLIP_PARA) or not ap.has_animation(CLIP_GUARDIA) or not ap.has_animation(CLIP_AGAZAPA):
		return false
	var para_an: Animation = ap.get_animation(CLIP_PARA)
	var guardia: Animation = ap.get_animation(CLIP_GUARDIA)
	var agazapa: Animation = ap.get_animation(CLIP_AGAZAPA)
	var planta: Vector2 = _cadera_en_planta(para_an)
	var prefijo: String = String(ap.get_node(ap.root_node).get_path_to(sk)) + ":"
	var lib: AnimationLibrary = ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		ap.add_animation_library("", lib)
	# madera, golpe: el de UAL un poco acelerado.
	lib.add_animation(String(ANIM_GOLPE[MATERIAL_MADERA]), _componer(sk, prefijo, para_an, para_an.length / VEL_GOLPE_MADERA, false, planta,
		func(t: float) -> float: return t * VEL_GOLPE_MADERA,
		func(_hueso: String, _t: float) -> Quaternion: return Quaternion.IDENTITY))
	# madera, aguanta: la guardia, echado hacia delante contra el chorro y con el brazo del escudo temblando.
	lib.add_animation(String(ANIM_AGUANTA[MATERIAL_MADERA]), _componer(sk, prefijo, guardia, CICLO_AGUANTA_MADERA, true, planta,
		func(t: float) -> float: return fposmod(t, guardia.length),
		func(hueso: String, t: float) -> Quaternion:
			var s: float = sin(TAU * TEMBLORES_MADERA * t / CICLO_AGUANTA_MADERA)
			match hueso:
				"mixamorig_Spine": return _giro(Vector3.RIGHT, 7.0)
				"mixamorig_Spine1": return _giro(Vector3.RIGHT, 8.0 + 0.8 * s)
				"mixamorig_Head": return _giro(Vector3.RIGHT, -8.0)
				"mixamorig_LeftArm": return _giro(Vector3.BACK, 2.5 * s)
				"mixamorig_LeftForeArm": return _giro(Vector3.RIGHT, 4.0 * s)
			return Quaternion.IDENTITY))
	# metal, golpe: se mete detrás, el metal resuena (vibra y se apaga) y al final se asoma.
	lib.add_animation(String(ANIM_GOLPE[MATERIAL_METAL]), _componer(sk, prefijo, agazapa, T_CAMPANAZO + 0.5, false, planta,
		func(t: float) -> float:
			if t < T_CAMPANAZO:
				return lerpf(DASH_DESDE, DASH_GUARDIA.y, t / T_CAMPANAZO)
			return lerpf(DASH_GUARDIA.y, DASH_HASTA, clampf((t - T_CAMPANAZO) / 0.5, 0.0, 1.0)),
		func(hueso: String, t: float) -> Quaternion:
			var k: float = maxf(0.0, 1.0 - t / T_CAMPANAZO)
			var s: float = k * k * sin(TAU * HZ_CAMPANAZO * t)
			match hueso:
				"mixamorig_LeftForeArm": return _giro(Vector3.RIGHT, 16.0 * s)
				"mixamorig_LeftHand": return _giro(Vector3.BACK, 14.0 * s)
				"mixamorig_Head": return _giro(Vector3.RIGHT, ASOMA_CABEZA * (1.0 - clampf((t - T_CAMPANAZO) / 0.5, 0.0, 1.0))) * _giro(Vector3.BACK, 12.0 * s)
			return Quaternion.IDENTITY))
	# metal, aguanta: agazapado (ida y vuelta por el tramo de DASH_GUARDIA) con el brazo temblando.
	lib.add_animation(String(ANIM_AGUANTA[MATERIAL_METAL]), _componer(sk, prefijo, agazapa, CICLO_AGUANTA_METAL, true, planta,
		func(t: float) -> float: return lerpf(DASH_GUARDIA.x, DASH_GUARDIA.y, 0.5 - 0.5 * cos(TAU * t / CICLO_AGUANTA_METAL)),
		func(hueso: String, t: float) -> Quaternion:
			var s: float = sin(TAU * TEMBLORES_METAL * t / CICLO_AGUANTA_METAL)
			match hueso:
				"mixamorig_LeftArm": return _giro(Vector3.BACK, 2.5 * s)
				"mixamorig_LeftForeArm": return _giro(Vector3.RIGHT, 4.5 * s)
				"mixamorig_Head": return _giro(Vector3.RIGHT, ASOMA_CABEZA) * _giro(Vector3.BACK, 1.5 * s)
			return Quaternion.IDENTITY))
	return true


static func _giro(eje: Vector3, grados: float) -> Quaternion:
	return Quaternion(eje, deg_to_rad(grados))


## La posición (x, z) de la cadera al empezar `an`.
static func _cadera_en_planta(an: Animation) -> Vector2:
	for i in range(an.get_track_count()):
		if an.track_get_type(i) == Animation.TYPE_POSITION_3D and String(an.track_get_path(i)).ends_with("Hips"):
			var p: Vector3 = an.position_track_interpolate(i, 0.0)
			return Vector2(p.x, p.z)
	return Vector2.ZERO


## Un clip nuevo de `largo` s muestreado a 60 por segundo de `base`: en el instante `t` toma la pose de `base` en `tiempo.call(t)` y suma a cada hueso `giro.call(hueso, t)` (ejes locales).
static func _componer(sk: Skeleton3D, prefijo: String, base: Animation, largo: float, bucle: bool, planta: Vector2, tiempo: Callable, giro: Callable) -> Animation:
	var dest := Animation.new()
	dest.length = largo
	dest.loop_mode = Animation.LOOP_LINEAR if bucle else Animation.LOOP_NONE
	var n: int = maxi(int(ceil(largo * 60.0)), 2)
	for i in range(base.get_track_count()):
		var tipo: int = base.track_get_type(i)
		if tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_POSITION_3D:
			continue
		var nom: String = String(base.track_get_path(i)).get_slice(":", 1)
		if sk.find_bone(nom) < 0:
			continue
		var d: int = dest.add_track(tipo)
		dest.track_set_path(d, NodePath(prefijo + nom))
		for f in range(n + 1):
			var t: float = largo * float(f) / float(n)
			var ts: float = clampf(float(tiempo.call(t)), 0.0, base.length)
			if tipo == Animation.TYPE_ROTATION_3D:
				dest.rotation_track_insert_key(d, t, base.rotation_track_interpolate(i, ts) * (giro.call(nom, t) as Quaternion))
			else:
				var p: Vector3 = base.position_track_interpolate(i, ts)
				if nom.ends_with("Hips"):
					p.x = planta.x
					p.z = planta.y
				dest.position_track_insert_key(d, t, p)
	return dest


## El giro que se suma a `hueso` en el instante normalizado `u` (0..1) del ciclo: la postura fija más la oscilación (entera por ciclo: el bucle cierra).
static func giro_brazo_ardiendo(hueso: String, u: float) -> Quaternion:
	var d: Array = BRAZO_ARDIENDO_HUESOS[hueso]
	var grados: float = float(d[1]) + float(d[2]) * sin(TAU * float(d[3]) * u)
	return Quaternion((d[0] as Vector3).normalized(), deg_to_rad(grados))


## Pide (o quita) el bucle del brazo ardiendo al árbol del goblin.
func _poner_bucle_ardiendo(si: bool) -> void:
	if combate == null or not is_instance_valid(combate) or combate.pj == null or not is_instance_valid(combate.pj):
		return
	var pj: Pj3D = combate.pj
	if si:
		var arbol: ArbolAnimPj = pj.arbol()
		if arbol != null and pj._ap != null and pj._ap.has_animation(ANIM_BRAZO_ARDIENDO) \
				and arbol.pedir(ESTADO_BRAZO_ARDIENDO, ANIM_BRAZO_ARDIENDO, {"bucle": Animation.LOOP_LINEAR, "vel": 1.0, "mezcla": 0.12}):
			pj.animacion_actual = ESTADO_BRAZO_ARDIENDO
			pj.set_velocidad_animacion(1.0, false)
			_bucle_ardiendo = true
			return
		combate.anim_orden = "hit"
		_bucle_ardiendo = true
	elif _bucle_ardiendo:
		_bucle_ardiendo = false
		pj.animacion_actual = ""
		combate._t_anim = 0.0


## 21/11 (Pablo: «que se gire a cubrirse»): un golpe que le entró por la espalda o el costado (viajaba en `direccion`) lo hace GIRARSE de golpe hacia de donde vino, con el escudo
## por delante y el clip de bloqueo, y a partir de ahí va a por ella: el siguiente disparo desde el mismo sitio ya lo para. Solo con el escudo activo (entero o ardiendo) y sin estar
## quemándose el brazo (entonces no se cubre: sacude el brazo). Devuelve si se giró.
func cubrirse(direccion: Vector3) -> bool:
	if combate == null or not is_instance_valid(combate) or combate.muerto or not esta_activo() or ocupa_al_goblin() or avanza_cubierto():
		return false
	if se_calienta() and combate.cegado > 0.0:
		return false                             # 27/12: ciego por el vapor no sabe de dónde viene: se le puede rodear
	var d := Vector3(-direccion.x, 0.0, -direccion.z)
	if d.length() < 0.01 or es_de_frente(direccion):
		return false
	combate.mirada = d.normalized()
	if combate.pj != null and is_instance_valid(combate.pj):
		combate.pj.mirar(combate.mirada, 1.0)                 # el giro es inmediato: se cubre ya, no a la velocidad de andar
	if combate.jugador != null and is_instance_valid(combate.jugador):
		combate.objetivo = combate.jugador
	giros_cubrirse += 1
	combate.texto("¡Se cubre!", Color(0.8, 0.75, 0.55), 0.28)
	_animar_bloqueo()
	PlayLog.event("escudo_se_cubre", {})
	return true


## 21/11: lo que no es fuego y para de frente lo empuja un poco hacia atrás, sin daño, con el clip de bloqueo.
func _empujar_bloqueo() -> void:
	if _repetido or combate == null or not is_instance_valid(combate) or combate.muerto:
		return
	empujes_bloqueo += 1
	var atras := Vector3(-combate.mirada.x, 0.0, -combate.mirada.z)
	if atras.length() > 0.01 and combate.enraizado <= 0.0:
		combate._empuje += atras.normalized() * EMPUJE_BLOQUEO
	_animar_bloqueo()


## El clip de bloqueo (parry) del goblin; sin él, el «hit». No mientras arde (manda el clip del brazo), salvo con `forzar` (11/12: el fuego que da de frente a un escudo
## que ya arde, o que acaba de prender, también se para con el gesto del bloqueo). `t_max` > 0 recorta lo que manda el clip (`_t_anim`) a esos segundos.
func _animar_bloqueo(forzar: bool = false, t_max: float = -1.0) -> void:
	if _repetido or (esta_ardiendo() and not forzar) or combate == null or not is_instance_valid(combate):
		return
	var pj: Pj3D = combate.pj
	if pj == null or not is_instance_valid(pj) or pj._ap == null:
		return
	_t_golpe = 0.0
	if avanza_cubierto():
		if _planta_t <= 0.0 or combate._ataque > 0.0:
			return                                       # andando (o golpeando) no hay gesto: patinaría o pisaría el golpe
		t_max = T_PARA_AVANZANDO
	var clip: String = ""
	var vel: float = VEL_BLOQUEO
	var mezcla: float = 0.08
	if BLOQUEO_NUEVO and pj._ap.has_animation(String(ANIM_GOLPE[material])):
		clip = String(ANIM_GOLPE[material])
		vel = 1.0                                        # la velocidad va cocida en el clip
		mezcla = 0.04 if material == MATERIAL_METAL else 0.08     # el campanazo está al principio: que la mezcla no se lo coma
	else:
		for a in pj._ap.get_animation_list():
			if String(a).to_lower().contains(CLIP_BLOQUEO):
				clip = String(a)
				break
	var arbol: ArbolAnimPj = pj.arbol()
	if clip != "" and arbol != null and arbol.pedir(ESTADO_BLOQUEO, clip, {"bucle": Animation.LOOP_NONE, "vel": vel, "mezcla": mezcla}):
		pj.animacion_actual = ESTADO_BLOQUEO
		pj.set_velocidad_animacion(1.0, false)           # la velocidad del clip ya va en `vel` del estado (si no, se multiplicaría dos veces)
		var dur: float = pj._ap.get_animation(clip).length / vel
		combate._t_anim = maxf(combate._t_anim, minf(dur, t_max) if t_max > 0.0 else dur)
	else:
		combate.anim_orden = "hit"


## ¿Tiene este papel? Los de serie más los retoques de `papeles` (`+nombre` añade, `-nombre` quita; sin signo añade), en orden.
func tiene_papel(papel: String) -> bool:
	var ok: bool = PAPELES_DE_SERIE.has(papel)
	for r in papeles:
		var nombre: String = r.substr(1) if r.begins_with("+") or r.begins_with("-") else r
		if nombre == papel:
			ok = not r.begins_with("-")
	return ok


## ¿Está parando disparos ahora mismo? Entero o ardiendo todavía lo hace (arde y aún protege hasta consumirse); quemado o roto, no.
func esta_activo() -> bool:
	return (estado == "entero" or estado == "ardiendo") and tiene_papel(PAPEL_BLOQUEA) \
		and combate != null and is_instance_valid(combate) and not combate.muerto


func esta_ardiendo() -> bool:
	return arde_t > 0.0 and (estado == "ardiendo")


## ¿Viaja `direccion` contra la mirada del goblin, dentro del cono frontal? Solo cuenta el plano horizontal: un disparo cenital o sin dirección (una onda, el
## suelo) no es «de frente» y pasa de largo.
func es_de_frente(direccion: Vector3) -> bool:
	if combate == null:
		return false
	var d := Vector3(direccion.x, 0.0, direccion.z)
	var m := Vector3(combate.mirada.x, 0.0, combate.mirada.z)
	if d.length() < 0.01 or m.length() < 0.01:
		return false
	return (-d.normalized()).dot(m.normalized()) >= cos(deg_to_rad(ANGULO_CONO_FRONTAL * 0.5))


## EL ÚNICO PUNTO DE CONSULTA de Combate3D: ¿para este disparo? Si responde true, el escudo YA lo ha recibido (su `on_spell_hit`) y el goblin no debe aplicarlo.
func para(direccion: Vector3, hechizo: Hechizo) -> bool:
	if not cubre(direccion, hechizo):
		return false
	_dir_golpe = direccion
	_recibir(hechizo)
	return true


## 28/10 · A2 (previsión): la DECISIÓN de `para`, sin recibir nada: ¿pararía este disparo? Es lo que `para` consulta antes de actuar, así que predicción y golpe real no divergen.
func cubre(direccion: Vector3, hechizo: Hechizo) -> bool:
	return hechizo != null and esta_activo() and es_de_frente(direccion)


## 28/10 · A2: qué le pasaría al ESCUDO con este hechizo (lo que decide `_recibir`, sin tocarlo): «prende», «seca» (fuego sobre mojado), «moja», «apaga» (hielo, o agua sobre uno que arde)
## o «desgasta» (cualquier otro). Cadena vacía = nada. `_recibir` usa esta misma tabla.
func reaccion_a(hechizo: Hechizo) -> String:
	match hechizo.elemento:
		"fuego":
			if mojado_t > 0.0:
				return "seca"
			if se_calienta() and hechizo.haz and estado == "entero":
				return "calienta"                    # 27/12: la flecha golpea, el haz calienta
			return "prende" if (estado == "entero" and tiene_papel(PAPEL_INFLAMABLE)) else ""
		"agua":
			if se_calienta() and calor >= CALOR_VAPOR and estado == "entero":
				return "vapor"
			return "apaga" if esta_ardiendo() else "moja"
		"hielo":
			return "apaga" if esta_ardiendo() else "empuja"
	return "empuja"                                          # 21/11: ya no desgasta; lo empuja un poco sin daño


## El contrato de los reactivos, para quien golpee al escudo directamente (sin pasar por el cono): el golpe es del escudo, no del goblin.
func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	var h: Hechizo = hechizo if hechizo != null else (Hechizo.construir(rune_data, {}) if rune_data != null else null)
	if h != null and (estado == "entero" or estado == "ardiendo"):
		_dir_golpe = _direccion
		_recibir(h)


func _recibir(h: Hechizo) -> void:
	if h.elemento == "agua" and _t_vapor > 0.0:
		return                                   # el segundo aviso del mismo chorro que ya hizo vapor
	bloqueos += 1
	_repetido = _es_el_mismo_chorro(h)
	_avisar(Mundo3D.R_BLOQUEADO)
	bloqueado.emit(_pos_mundo())
	var r: String = reaccion_a(h)                        # A2: la decisión del fuego es de `reaccion_a`, la misma que consulta la previsión
	match h.elemento:
		"fuego":
			if r == "seca":
				mojado_t = 0.0                           # fuego sobre mojado = vapor: lo seca y no prende (como el goblin)
				_avisar(Mundo3D.R_SECADO)
				_actualizar_mojado()
				_animar_bloqueo()                        # 11/12: antes no hacía nada; ahora el bloqueo normal (como el agua, sin empuje)
			else:
				# 11/12: primero el gesto de parar la bola (bloqueo corto) y luego el bucle del brazo ardiendo, que pide `_physics_process` cuando el bloqueo acaba
				var ardia: bool = esta_ardiendo()
				if prender(true) or ardia:
					_animar_bloqueo(true, T_BLOQUEO_FUEGO)
				else:
					_animar_bloqueo()                    # no prendió (no es inflamable…): el bloqueo de siempre
		"agua":
			if r == "vapor":
				_vapor()
				_repetido = false
				PlayLog.event("escudo_bloquea", {"elemento": h.elemento, "vida": snappedf(vida, 0.1), "estado": estado})
				return
			if se_calienta():
				_poner_calor(0.0)                    # templada: se enfría sin más
			if tiene_papel(PAPEL_INFLAMABLE) and mojado_t <= 0.0:
				_avisar(Mundo3D.R_MOJADO)
			mojado_t = T_MOJADO
			apagar()
			_actualizar_mojado()
			_empujar_bloqueo()
		"hielo":
			apagar()
			if se_calienta():
				_poner_calor(0.0)                    # el hielo la enfría de golpe
			_empujar_bloqueo()
		_:
			_empujar_bloqueo()                               # 21/11: tierra, viento, rayo… lo empujan un poco y no le hacen nada
	if combate != null and is_instance_valid(combate):
		if not _es_chapa():
			mostrar_bloqueo()
		elif not _repetido:
			_golpe_en_tapadera()
	_repetido = false
	PlayLog.event("escudo_bloquea", {"elemento": h.elemento, "vida": snappedf(vida, 0.1), "estado": estado})


## Un haz llega más de una vez: al trazarlo, a la caja del escudo y al goblin; y sostenido, otra vez cuando el brazo mete el escudo en él. Es el mismo chorro si el gesto acaba de
## saltar, si ya aguanta, o si es un paso sostenido sobre un brazo que ya arde.
func _es_el_mismo_chorro(h: Hechizo) -> bool:
	return BLOQUEO_NUEVO and h.haz and (_t_golpe < T_GOLPE_ANTES_DE_AGUANTAR or esta_aguantando() or (esta_ardiendo() and h.haz_alcance_fijo > 0.0))


## Lo prende el fuego (directo o porque el goblin arde). Devuelve si prendió. No reinicia la cuenta de uno que ya arde.
func prender(por_impacto: bool = false) -> bool:
	if estado != "entero" or not tiene_papel(PAPEL_INFLAMABLE) or mojado_t > 0.0:
		return false
	_soltar_aguante()                        # el brazo ardiendo manda sobre aguantar el chorro
	estado = "ardiendo"
	arde_t = T_CONSUMO
	if _entero != null:
		_entero.poner_estado("ardiendo")
	_avisar(Mundo3D.R_PRENDIDO)
	if avanza_cubierto():
		combate.texto("¡Se cubre!", Color(1.0, 0.55, 0.2), 0.3)
		_poner_bucle_ardiendo(false)
		_empieza_a_cubrirse()
	elif combate != null and is_instance_valid(combate):
		combate._cancelar_ataque()                       # 21/11: se le quema el brazo: el ataque que tuviera a medias se corta
		combate.texto("¡Se quema el brazo!", Color(1.0, 0.55, 0.2), 0.3)
	if avanza_cubierto():
		pass                                             # AVANZA CUBIERTO: sin bucle del brazo ardiendo
	elif por_impacto:
		_bucle_ardiendo = true               # 11/12: lo para un bola de fuego: `_recibir` pone el bloqueo corto y el bucle lo pide `_physics_process` al acabar (`_t_anim` <= 0,1)
	else:
		_poner_bucle_ardiendo(true)          # arde el propio goblin (sin impacto): el bucle entra ya
	PlayLog.event("escudo_brazo_ardiendo", {})
	return true


## Lo apaga el agua o el hielo. Devuelve si estaba ardiendo.
func apagar() -> bool:
	if estado != "ardiendo":
		return false
	estado = "entero"
	arde_t = 0.0
	if _entero != null:
		_entero.poner_estado("entero")
	_avisar(Mundo3D.R_APAGADO_AGUA)
	if combate != null and combate.mundo != null and is_instance_valid(combate.mundo):
		VfxReaccion3D.vapor(combate.mundo, _pos_mundo(), 0.8)     # 28/12: la misma nubecilla que la tapadera; la cruz de vapor que ciega ya no la levanta (QuimicaAgua3D.humear)
	_poner_bucle_ardiendo(false)                         # apagado a tiempo: vuelve a pelear con el escudo (lo chamuscado se queda)
	return true


func _desgastar(cantidad: float) -> void:
	vida -= maxf(cantidad, 0.0)
	if vida <= 0.0:
		_consumir("roto")


## Se acaba: quemado (le quema la mano al goblin y la malla quemada se desintegra) o roto (desaparece). El goblin queda expuesto en ambos casos.
func _consumir(causa: String) -> void:
	if estado == "quemado" or estado == "roto":
		return
	estado = causa
	arde_t = 0.0
	vida = 0.0
	_poner_bucle_ardiendo(false)
	_apagar_choque()
	if combate != null and is_instance_valid(combate):
		combate.defensa = _defensa_previa                # 21/11 (Pablo: «que pelee pero sin la ventaja»): sin escudo vuelve a la defensa de un goblin normal
	if _entero != null:
		_entero.visible = false
	if _quemado != null:
		_quemado.visible = causa == "quemado"
		_escala_quemado = _quemado.scale
	if causa == "quemado":
		desintegra_t = T_DESINTEGRA
		if combate != null and is_instance_valid(combate):
			combate.escudo_quemado = true                    # F1: al morir ese goblin suelta los jirones del escudo (tabla `goblin_escudo`)
		_quemar_mano()
	_avisar(Mundo3D.R_CONSUMIDO)
	consumido.emit(causa)
	PlayLog.event("escudo_consumido", {"causa": causa, "distancia": _distancia_jugadora()})


## El goblin suelta el escudo quemándose la mano: aturdido T_MANO_QUEMADA s con su clip (o el de golpe). No le prende fuego ni le quita vida.
func _quemar_mano(aviso: String = "¡Se quema la mano!") -> void:
	if combate == null or not is_instance_valid(combate) or combate.muerto:
		return
	combate.stun_timer = maxf(combate.stun_timer, T_MANO_QUEMADA)
	var tiene_clip: bool = combate.pj != null and is_instance_valid(combate.pj) and combate.pj.duracion(ROL_MANO_QUEMADA) > 0.0
	combate.anim_orden = ROL_MANO_QUEMADA if tiene_clip else "hit"
	if tiene_clip:
		# 16/12: el clip (sacudirse el fuego de Kimodo, 1,5 s) dura más que el aturdimiento: que no ande mientras acaba (la interrupción corre al acabar el aturdimiento).
		combate.interrupcion = maxf(combate.interrupcion, combate.pj.duracion(ROL_MANO_QUEMADA) - T_MANO_QUEMADA)
	if aviso != "":
		combate.texto(aviso, Color(1.0, 0.55, 0.2), 0.3)
	mano_quemada.emit(combate)
	PlayLog.event("escudo_mano_quemada", {"clip": combate.anim_orden})


func _physics_process(delta: float) -> void:
	if combate == null or not is_instance_valid(combate):
		return
	if combate.muerto:
		visible = false                                  # el escudo cae con el goblin; ya no para nada
		return
	_colocar()
	mojado_t = maxf(0.0, mojado_t - delta)
	_actualizar_mojado()
	if desintegra_t > 0.0:
		desintegra_t = maxf(0.0, desintegra_t - delta)
		if _quemado != null:
			if Ocluso3D.usar_quemado_disolver and not _mats_quemado.is_empty():
				# V6: se deshace por celdas en el MISMO tiempo que antes tardaba en encoger (decisión de Pablo, diario 239).
				disolver = 1.0 - desintegra_t / T_DESINTEGRA
				for m in _mats_quemado:
					Ocluso3D.poner_disolver(m, disolver)
			else:
				_quemado.scale = _escala_quemado * maxf(desintegra_t / T_DESINTEGRA, 0.001)    # comportamiento de antes de V6 (encoger)
			_quemado.visible = desintegra_t > 0.0
	# A2: lo que el goblin lleva encima arde con él (el escudo es inflamable y lo toca). El agua lo protege igual que a cualquier madera.
	if estado == "entero" and combate.esta_ardiendo():
		prender()
	_paso_aguante(delta)
	_paso_calor(delta)
	_planta_t = maxf(0.0, _planta_t - delta)
	if avanza_cubierto():
		_empieza_a_cubrirse()                                # (también si el interruptor se enciende con el escudo ya ardiendo)
	else:
		_cubierto = false
		_planta_t = 0.0
	if estado == "ardiendo":
		arde_t -= delta
		_actualizar_carbon(1.0 - arde_t / T_CONSUMO)
		if avanza_cubierto():
			_poner_bucle_ardiendo(false)
		else:
			_bucle_ardiendo = true                           # (y si se apaga el interruptor a media quema, vuelve el bucle)
		if _bucle_ardiendo:
			# 11/12: el bucle solo se vuelve a pedir cuando lo que lo quitó (hit, bloqueo) ya se ha reproducido: `_t_anim` se mira ANTES de subirlo a 0,1 y sin orden pendiente.
			# Orden: Escudo3D es hijo de Combate3D, así que su `_physics_process` va DESPUÉS del de Combate3D (que ya restó el delta y puso el «hit» con `_t_anim` = 0,35/ritmo en `_animar`).
			# Antes se pedía en el mismo fotograma del golpe y el «hit» no llegaba a verse (A→B→A).
			var libre: bool = combate._t_anim <= 0.1 and combate.anim_orden == ""
			combate._t_anim = maxf(combate._t_anim, 0.1)     # el clip del bucle manda: ni el andar ni el reposo lo pisan
			if libre and combate.pj != null and is_instance_valid(combate.pj) and combate.pj.animacion_actual != ESTADO_BRAZO_ARDIENDO \
					and combate._fase_empuje == Combate3D.FASE_NINGUNA:
				_poner_bucle_ardiendo(true)                  # un golpe o un empujón lo quitó: se vuelve a pedir
		if arde_t <= 0.0:
			_consumir("quemado")


## La capa de carbonizado: aparece al prender y se oscurece con lo que lleva ardido (`k` 0..1). Se queda chamuscado si lo apagan.
func _actualizar_carbon(k: float) -> void:
	if _entero == null:
		return
	if _capa_carbon == null:
		_capa_carbon = StandardMaterial3D.new()
		_capa_carbon.albedo_color = Color(COLOR_CARBON, 0.0)
		_capa_carbon.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_capa_carbon.roughness = 1.0
		_capa_carbon.emission_enabled = true
		_capa_carbon.emission = Color(0.85, 0.22, 0.05)
		PiezaFuego3D.poner_capa(_entero, _capa_carbon)
	var a: float = ALFA_CARBON_MAX * clampf(k, 0.0, 1.0)
	_capa_carbon.albedo_color.a = maxf(_capa_carbon.albedo_color.a, a)
	var lat: float = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.012)          # las brasas laten
	_capa_carbon.emission_energy_multiplier = BRASA_CARBON * clampf(k, 0.0, 1.0) * lat


## ¿Cuánto se ve carbonizado (0..1 del máximo)? Pruebas y capturas.
func carbonizado() -> float:
	return 0.0 if _capa_carbon == null else _capa_carbon.albedo_color.a / ALFA_CARBON_MAX


## Colgado del brazo se recoloca también en cada fotograma de dibujo (el clip avanza ahí, no en la física): sin esto iría un fotograma por detrás de la mano.
func _process(_delta: float) -> void:
	if en_brazo and combate != null and is_instance_valid(combate) and not combate.muerto:
		_colocar()


const HUESOS_BRAZO: PackedStringArray = ["mixamorig_LeftForeArm", "mixamorig_RightForeArm", "mixamorig_LeftHand", "mixamorig_RightHand"]


## Lo pone delante del cuerpo, mirando hacia donde mira el goblin (el frente de la pieza es +Z).
func _colocar() -> void:
	if combate == null:
		return
	if agarre != null and is_instance_valid(agarre) and agarre.listo and combate.pj != null and is_instance_valid(combate.pj) and is_inside_tree():
		en_brazo = true
		global_transform = agarre.del_escudo()
		_temblar(global_transform.basis.x.normalized())
		return
	# Con un goblin de verdad (esqueleto en el árbol): colgado del antebrazo, siguiendo el clip.
	var hueso: Variant = null
	if combate.pj != null and is_instance_valid(combate.pj) and is_inside_tree():
		hueso = combate.pj.hueso_ahora(HUESO_ESCUDO)
	en_brazo = hueso != null
	if en_brazo:
		var tb: Transform3D = hueso
		var b: Basis = tb.basis.orthonormalized()
		if CARA_AL_FRENTE:
			var fwd: Vector3 = combate.pj.global_transform.basis.z
			fwd.y = 0.0
			if fwd.length() < 0.01:
				fwd = Vector3(combate.mirada.x, 0.0, combate.mirada.z)
			fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(0.0, 0.0, 1.0)
			var cara: Vector3 = fwd.rotated(Vector3.UP, deg_to_rad(GIRO_HACIA_FUERA))
			var bas: Basis = Basis.looking_at(-cara, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(-INCLINACION_ATRAS))
			global_transform = Transform3D(bas * Basis.from_scale(Vector3.ONE * ESCALA_EN_BRAZO), tb.origin + b * POS_EN_BRAZO + fwd * ADELANTE_EN_BRAZO + Vector3(0.0, -BAJADA_EN_BRAZO, 0.0))
			_temblar(bas.x)
			return
		var giro := Basis.from_euler(Vector3(deg_to_rad(GIRO_EN_BRAZO.x), deg_to_rad(GIRO_EN_BRAZO.y), deg_to_rad(GIRO_EN_BRAZO.z)))
		global_transform = Transform3D(b * giro * Basis.from_scale(Vector3.ONE * ESCALA_EN_BRAZO), tb.origin + b * POS_EN_BRAZO)
		return
	var m := Vector3(combate.mirada.x, 0.0, combate.mirada.z)
	if m.length() < 0.01:
		m = Vector3(0.0, 0.0, 1.0)
	m = m.normalized()
	position = Vector3(0.0, combate.altura * ALTURA_RELATIVA, 0.0) + m * DISTANCIA_MANO
	basis = Basis.looking_at(-m, Vector3.UP)
	# Empujado (22/10): mientras vuela o se levanta, el escudo viaja con el cuerpo en vez de quedarse flotando donde estaba el brazo de pie. Se mueve con el HUESO DEL BRAZO
	# más cercano a donde lo lleva de pie (antebrazo o mano) lo mismo que ese hueso se ha movido respecto a su postura de pie: `Rel = hueso_ahora × hueso_de_pie⁻¹`.
	if combate.en_empujado() and combate.pj != null and is_instance_valid(combate.pj) and is_inside_tree():
		var de_pie := Transform3D(basis, combate.global_position + position)
		var cd: Array = []
		var d_min: float = INF
		for h in HUESOS_BRAZO:
			var hm: Array = combate.pj.hueso_mundo(h)
			if hm.size() == 2 and ((hm[1] as Transform3D).origin - de_pie.origin).length() < d_min:
				d_min = ((hm[1] as Transform3D).origin - de_pie.origin).length()
				cd = hm
		if cd.size() == 2:
			var rel: Transform3D = (cd[0] as Transform3D) * (cd[1] as Transform3D).affine_inverse()
			var ahora: Transform3D = rel * de_pie
			ahora.basis = ahora.basis.orthonormalized()
			global_transform = ahora


## 27/12: tiembla cuando está a punto de saltar.
func _temblar(eje: Vector3) -> void:
	if calor < CALOR_HUMEA or estado != "entero":
		return
	var tiembla: float = 0.022 * inverse_lerp(CALOR_HUMEA, 1.0, calor)
	var ms: float = float(Engine.get_physics_frames())
	global_position += eje * sin(ms * 2.3) * tiembla + Vector3.UP * cos(ms * 3.1) * tiembla * 0.6


## Dibuja el escudo MOJADO mientras `mojado_t > 0`: una capa translúcida (`material_overlay` de la malla entera, sin tocar sus materiales) con el brillo húmedo; en los
## últimos T_SECADO s se aclara hasta quitarse. Se llama cada fotograma (y al recibir el agua, para que se vea ya).
func _actualizar_mojado() -> void:
	if _entero == null:
		return
	if mojado_t <= 0.0 or estado != "entero":
		if _capa_mojada != null:
			_capa_mojada = null
			PiezaFuego3D.poner_capa(_entero, _capa_carbon)     # seco: vuelve lo chamuscado, si lo hay (null = sin capa, como antes)
		return
	if _capa_mojada == null:
		_capa_mojada = PiezaFuego3D.capa_mojada(ALFA_ESCUDO_MOJADO)
		PiezaFuego3D.poner_capa(_entero, _capa_mojada)
	_capa_mojada.albedo_color.a = ALFA_ESCUDO_MOJADO * smoothstep(0.0, T_SECADO, mojado_t)


## ¿Se ve el escudo mojado ahora? (pruebas y capturas)
func se_ve_mojado() -> bool:
	return _capa_mojada != null and _capa_mojada.albedo_color.a > 0.01


func _pos_mundo() -> Vector3:
	return global_position if is_inside_tree() else position


func _avisar(nombre: String) -> void:
	Mundo3D.avisar_reaccion(nombre, _pos_mundo(), self)


## 27/12: en la tapadera, además, el disco vibra corto y destella donde ha dado. El disparo no trae el punto: se saca de por dónde viene, con un poco de azar.
func _golpe_en_tapadera() -> void:
	if not _es_chapa() or not is_inside_tree():
		return
	var local: Vector3 = global_transform.basis.orthonormalized().inverse() * (-_dir_golpe.normalized())
	var en: Vector2 = Vector2(local.x, local.y) * 0.17 + Vector2(randf_range(-0.05, 0.05), randf_range(-0.05, 0.05))
	en = en.limit_length(0.2)
	_entero.viva.golpe(en)
	var padre: Node3D = get_parent() as Node3D
	while padre is Node3D and padre.get_parent() is Node3D:
		padre = padre.get_parent() as Node3D
	if padre != null:
		VfxReaccion3D.chispazo_metal(padre, padre.to_local(_entero.global_transform * Vector3(en.x, en.y, 0.095)), _entero.global_basis.z)


## 27/12: lo que cambia del aviso «bloqueado» en la tapadera de metal (`ReaccionesVfx3D`): suena a chapa y las chispas las pone `_golpe_en_tapadera` donde ha dado.
func aviso_bloqueo() -> Dictionary:
	if not _es_chapa():
		return {}
	return {"sfx": "tapadera_para", "vfx": ""}


## ¿Lleva puesta la tapadera de metal entera?
func _es_chapa() -> bool:
	return material == MATERIAL_METAL and estado == "entero" and _entero != null and _entero.viva != null


## El aviso de golpe parado. 28/12 (Pablo: «Quítalo en la metálica. Solo chispas, vibración y sonido de chapa»): la tapadera no pinta el escudo azul. El golpe F
## solo pasa por aquí (no por `_recibir`), así que las chispas y la chapa se ponen también para él.
func mostrar_bloqueo() -> void:
	if _es_chapa():
		_dir_golpe = -combate.mirada
		_golpe_en_tapadera()
		Sfx.play_en(self, "tapadera_para", _pos_mundo())
		return
	FeedbackReaccion3D.impacto(self, FeedbackReaccion3D.Impacto.BLOQUEO, combate.altura, combate.mirada)

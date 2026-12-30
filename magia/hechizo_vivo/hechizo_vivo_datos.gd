# HechizoVivo · datos: constantes, señales, variables de estado y la clase Linaje.
extends Node3D

## --- MATERIA V2 (R2, 17/10; docs/GLIFOS_RECETA.md §2.3-2.4): lo que llena el volumen lo decide el estado de la materia, UNA vez por estado ---
## 16/11 (Pablo: «ocupa casi todo el mapa»; decidió «las dos cosas»): un hechizo echa la MITAD del agua que dice `volumen_agua_v2` (el agua escurría en una película que mojaba el doble de ancho que la huella
## lógica: un pilar de 1 casilla mojaba 7×7) y la que queda como película fina la absorbe el suelo (AguaSim3D.marcar_hechizo / HZ_PELICULA). prueba_materia_v2 mide ahora contra `volumen_agua_v2 × FACTOR_AGUA_HECHIZO`.
## 27/12 R1-R2: tope de la llama y pulsos continuos (`nucleo/balance_combate.gd`).
const Balance = preload("res://nucleo/balance_combate.gd")

const FACTOR_AGUA_HECHIZO: float = 0.5

const T_LLENADO_V2: float = 1.0             ## líquido: s que tarda en echar el agua de su volumen

const T_CAIDA_BASE_V2: float = 0.4          ## líquido: cuándo entra el agua en AguaSim = T_CAIDA_BASE_V2 + T_CAIDA_POR_Y_V2 × semieje_y (máx. T_CAIDA_MAX_V2): casa con la caída de la masa del VFX (155)

const T_CAIDA_POR_Y_V2: float = 0.07

const T_CAIDA_MAX_V2: float = 0.8

const ESTADO_RESERVA_V2: String = "campo"   ## estado que se usa si un Hechizo trae uno que no conocemos (el más inofensivo)

## estado -> método que lo materializa (recibe el contexto y devuelve cuántas manifestaciones ocupa). Añadir un estado es añadir una línea.
const MATERIA_V2: Dictionary = {
	"solido": "_materia_solido", "liquido": "_materia_liquido", "plasma": "_materia_plasma",
	"energia": "_materia_energia", "gas": "_materia_gas", "campo": "_materia_campo",
}

## estado -> método que corre en cada pulso de su zona (los estados instantáneos no tienen)
const PULSO_V2: Dictionary = {"plasma": "pulso_plasma", "gas": "pulso_gas", "campo": "pulso_campo"}

## 6/11/2026 · B5 HECHIZO × HECHIZO (PROPUESTAS_COMBATE bloque B; Spellbreak). Un proyectil vivo que ENTRA en una casilla ocupada por una ZONA viva de otro elemento se transforma. La tabla es la UNICA regla:
## CRUCES[elemento del proyectil][elemento de la zona] = {accion, aviso (reacción de Mundo3D.REACCIONES que se avisa, sin catálogo nuevo), previsto (rótulo de PrevisionReaccion3D.ESTILO), …}.
##   apagar     el proyectil se apaga y deja `vapor` (EstadosSuelo3D) en la casilla       encender  el proyectil pasa a `a` (se reconstruye con su runa `runa` y sus mismos glifos: hereda su quema)
##   descargar  daño del hechizo a todo enemigo/pieza de la zona de agua (y del agua conectada) y la zona queda electrificada; el proyectil se gasta
## Una "zona viva" es la de un HECHIZO (las ZonaV2 de `Lanzador3D._zonas_v2`: la llama del fuego, el campo del viento; y `Lanzador3D.zonas_cruce`: el charco que deja el agua), NO el agua del mapa: si lo
## fuera, la flecha de fuego que cruza un río en un puzle se apagaría. Fallo que evita: ningún hechizo reaccionaba con otro, así que dos zonas se pisaban sin más.
## Añadir un cruce es una fila aquí (y, si es un tipo de acción nuevo, un caso en `_cruce`); la previsión (`prevision["cruces"]`) lo anuncia con el mismo rótulo.
const CRUCES: Dictionary = {
	"fuego": {"agua": {"accion": "apagar", "aviso": Mundo3D.R_APAGADO_AGUA, "previsto": "vapor"}},
	"viento": {"fuego": {"accion": "encender", "a": "fuego", "runa": "res://nucleo/fire_rune.tres", "aviso": Mundo3D.R_LLAMARADA, "previsto": "llamarada"}},
	"rayo": {"agua": {"accion": "descargar", "aviso": Mundo3D.R_ELECTROCUTADO, "previsto": "descarga"}},
	# R3 (6/11): la lava en el agua hierve: vapor y, al enfriarse, costra (escombro 6 s). Se gasta el proyectil. «previsto» sigue siendo «vapor» (la costra no tiene rótulo propio).
	"magma": {"agua": {"accion": "costra", "aviso": Mundo3D.R_APAGADO_AGUA, "previsto": "vapor"}},
}

## R3 (§10 de docs/REACCIONES_ENTORNO: presupuesto de 16 nodos conductores): lo máximo que SE SUMA a la zona del rayo por agua/conductor conectado (casillas fuera del volumen, por anillos desde la zona).
## Fallo que evita: la búsqueda de `agua_conectada` llega a LIMITE_BUSQUEDA, así que un rayo en la orilla de un lago lo electrificaba entero (y golpeaba a todo lo que hubiera dentro).
const MAX_NODOS_DESCARGA: int = 16

const ZONA_AGUA_S: float = 6.0             ## B5: lo que dura el charco de un hechizo de agua como zona de cruce (el agua real sigue en AguaSim3D; esto es solo para que otro hechizo la reconozca)

## --- CICLO DE VIDA V2 (R3, 17/10; GLIFOS_RECETA §2.2 y §2.4; vida nueva: ESPEC_HECHIZO §0.3, 19/10) ---
## Orden fijo, y cada paso lee SOLO números del Hechizo (ningún `if` por pareja de glifos):
##   1. copias   repartidas a lo largo de X con `separacion` m entre una y otra y abiertas `dispersion` grados
##   2. nace tras `retardo`, quieto, y crece si `crece` desde `escala_nace` (solo en planta: la altura nace entera; ver diario)
##   3. se desplaza `distancia_max` m a `velocidad` (8 m/s si es 0), parando donde para `trazar` (casilla sólida, barrera, objeto)
##   4. rebota `rebotes` veces (es el rebote de `trazar`); sin desplazamiento, el volumen refleja los proyectiles que le llegan
##   5. VIDA: si viaja desaparece al llegar o chocar y se queda `permanencia` s; si nace quieto dura `persiste` + `permanencia` (la `persiste` del elemento NO cuenta al viajar)
##   6. `solidez` por encima de cualquier estado: SolidezV2 bloquea proyectiles y aguanta golpes
const MUESTRAS_CRECE_V2: int = 24          ## 24/10: en cuántos pasos iguales se muestrea el crecimiento de un volumen para ver cuándo su radio cruza una casilla (antes: 8 fases de al menos un `intervalo`)

const PASO_CRECE_MIN_S: float = 0.05       ## s: paso mínimo entre dos muestras del crecimiento (un crecimiento muy corto no se parte en trozos más pequeños que unos fotogramas)

const SEPARACION_COPIAS_MIN_CASILLAS: float = 1.0   ## casillas de centro a centro entre dos copias como mínimo (una copia por casilla: la casilla es lo que se rasteriza)

const MAX_EVENTOS_V2: int = 128           ## tope de apariciones (copias × fases × posiciones) por hechizo (3/11: 64 → 128, que el volumen que viaja y vuelve con copias no se corte en la vuelta)

## 3/11 (R1/R2): el muro que viaja y empuja. Fracción de `Lanzador3D.FUERZA_EMPUJE` con que arrastra a quien alcanza; cuánto se queda su SolidezV2 tras su último paso si no hay `permanencia`.
const EMPUJE_MURO_K: float = 0.5

const COLA_SOLIDEZ_S: float = 0.3

## 6/11 (bloque B7, fuego amigo suave; Magicka): las zonas vivas de TU hechizo (la llama que deja el fuego, la descarga de tu rayo sobre el agua que pisas) también te dañan. Fallo que evita: poner
## una barrera de fuego o un rayo sobre el agua no tenía riesgo ninguno, así que dónde la ponías daba igual. `static var` y no `const` para que las pruebas que no lo quieran lo apaguen.
## 17/12/2026 (Pablo: «quita el fuego amigo para evitar daños indeseados», con el muro de fuego ya a la altura de la mano): APAGADO. Tus hechizos no te dañan.
static var FUEGO_AMIGO: bool = false

## 17/12/2026 (Pablo: «rebote suma alcance, es como si volviera a lanzarse»): cada rebote devuelve al proyectil su alcance entero (aquí y en `Lanzador3D.trazar`).
static var REBOTE_RENUEVA_ALCANCE: bool = true

const INTERVALO_LATIDO: float = 0.6      ## 6/11 (C2): s por mitad del latido de una barrera `late` cuando el hechizo no fija `intervalo` (0,25 s por defecto latiria demasiado rapido para verse)

const DANO_PROPIO_POR_TIC: float = 2.0    ## lo que te quita cada pulso de la zona (el mismo `intervalo` que a los enemigos); pasa por tu defensa y tu invulnerabilidad (`Jugador3D.dano_ambiental`)

const GRACIA_PROPIA_S: float = 0.6         ## s tras lanzar sin daño propio: el hechizo sale de TU casilla y sin esto te quemarías al nacer

var _t_creado_ms: int = Time.get_ticks_msec()   ## cuándo nació este lanzamiento (la gracia de la descarga, que no tiene zona con reloj propio)

## 3/11 (R3): los orbes de ᛃ + ᚠ. Radio de la órbita = ORBITA_RADIO_BASE_CAS + ORBITA_RADIO_POR_SEMIEJE × el mayor de X y Z (casillas); una vuelta cada ORBITA_VUELTA_S s; dura persiste + permanencia (mínimo ORBITA_VIDA_MIN_S).
const ORBITA_RADIO_BASE_CAS: float = 1.0

const ORBITA_RADIO_POR_SEMIEJE: float = 2.0

const ORBITA_VUELTA_S: float = 2.0

const ORBITA_VIDA_MIN_S: float = 3.0

const ORBE_RADIO_MIN_U: float = 0.2         ## u: el orbe acierta con su tamaño en vuelo (semiejes × ESCALA_PROYECTIL), pero nunca menos de esto

## 3/11 (R4): lo que vive como mínimo (s) el pilar que sube, alzando lo que tiene dentro.
const COLUMNA_VIDA_MIN_S: float = 1.0

const PASO_SECO_S: float = 1.0 / 20.0          ## 28/10 · A2: paso de la simulación en seco. Más grueso que el de la física (1/60) para que sea barata (se llama cada fotograma al apuntar): el rayo de `_golpes_areas` cubre todo el tramo, así que no se salta nada; el arco cambia unos milímetros

const PASOS_MAX_SECO: int = 100             ## A2: tope de pasos de un proyectil en seco (5 s de vuelo): lo que no ha parado a tiempo se da por llegado

## Estados cuya materia NO golpea por sí sola lo que toca (plasma, gas y energía sí: ver sus pulsos). Al llegar su tanda de casillas, golpean UNA vez a los
## reactivos y enemigos que haya dentro, igual que lo hacía la flecha de siempre (`_golpear`: on_spell_hit, hielo que apresa, agua que moja…).
const CONTACTO_V2: PackedStringArray = ["solido", "liquido", "campo"]

## 13/11: Area3D reactivas que NO son Reactivo3D (el pulsador de agua, la barrera de fuego `B` del mapa) y que el agua de un volumen líquido (agua + ᛜ) debe tocar por contacto, como las toca la flecha
## de agua (su misma regla, por Materia, en su `on_spell_hit`/`spell_reacts`). Solo el estado líquido las busca: una barrera de tierra o fuego no pulsa ni apaga nada más de lo que ya hace.
const GRUPO_TOCA_AGUA: String = "toca_agua"

## 21/12: objetos que reaccionan y NO son Reactivo3D (jarrón, caja, barril, planta, colmena, nido). La flecha y el haz los tocaban con su rayo; el toque y el muro quieto, que
## golpean por casillas, no los encontraban. Entran en todos los contactos por casilla.
const GRUPO_TOCABLE: String = "toca_hechizo"

const GRUPOS_CONTACTO: Array = ["reactivo3d", "combate3d", GRUPO_TOCABLE]

const VIDA_MIN_SOLIDEZ_V2: float = 2.0    ## s que dura la solidez de lo que no persiste (agua, rayo)

## --- HC4 (18/10; HECHIZO_CLASE §2.2 y §2.3): el hechizo que SE MUEVE y los eventos ---
## Un hechizo con `velocidad` > 0 es un PROYECTIL: un punto con volumen que se mueve en el mundo paso a paso (`paso(dt)`) en vez de materializar sus casillas de golpe.
## Un hechizo con `velocidad` = 0 (todos los de hoy) sigue por el camino de siempre, sin cambios. Ambos disparan los eventos de `Hechizo.eventos`.
const GRAVEDAD_U: float = 9.8               ## u/s² de una caída con `gravedad` = 1

const VEL_MIN_PROYECTIL: float = 0.5        ## u/s: por debajo, un proyectil que frena se da por parado

const VIDA_RETORNO_S: float = 4.0           ## s máximos de la vuelta de un `retorna`

const RADIO_ENEMIGO_U: float = 0.6          ## radio con que un enemigo (o un reactivo) recibe un golpe de proyectil

const CENTRO_ENEMIGO_U: float = 0.8         ## altura del pecho sobre sus pies: a donde apunta `busca` y de donde cuenta la ventana vertical del golpe

const VENTANA_Y_U: float = 1.0              ## holgura vertical del golpe (más el radio del proyectil)

const GIRO_BASE: float = 1.5 * TAU         ## rad/s de giro hacia el objetivo con `busca` = 1 (30/10, playtest de Pablo: «un solo ᚨ ya debe notarse como imán»; antes TAU)

const BUSCA_ALCANCE_CAS: float = 6.0        ## casillas a las que `busca` ve un objetivo

const BUSCA_COS: float = 0.5                ## cono de `busca` = 1: coseno de 60° a cada lado

const BUSCA_COS_POR_NIVEL: float = 0.5      ## 30/10: el cono se abre con `busca`: cada glifo más baja el coseno esto (busca 1 → 0,5 · 2 → 0 (±90°) · 3 → −0,5 (±120°)): más glifos ven objetivos más laterales

const LLEGADA_U: float = 0.7                ## a esta distancia del lanzador, lo que vuelve (`retorna`) se da por recogido

const SEGURIDAD_S: float = 0.25             ## s tras nacer en los que NO hiere al lanzador aunque `golpea_lanzador`

const DESPLAZA_HIJO_U: float = 0.15         ## un hijo nace un poco por delante, para no chocar en el mismo punto que su padre

const PASO_ESTELA_U: float = 0.5            ## cada cuántas unidades recorridas pide su `estela`

const HAZ_BOCA_U: float = 0.4               ## RAYO: u que el haz nace por delante de la mano (el lanzallamas de siempre)

const HAZ_TOPE_MARGEN_U: float = 0.12            ## VFX: el haz «chocó» si se quedó corto por más de esto (u) de lo que pedía; menos es el redondeo de la última casilla

const HAZ_MAX_CHOQUES_VFX: int = 2                ## VFX: puntos de choque que se mandan al dibujo

const HAZ_PUNTA_Y_U: float = 0.1           ## RAYO: altura sobre el suelo (u) de la punta del dibujo

## 21/11 (Pablo: «el haz no se corta en los enemigos, solo en los muros; el de fuego los atraviesa y golpea a todos los de la fila: otra ventaja del fuego»): el interruptor y la lista de lo que
## ATRAVIESA enemigos. Los demás haces (agua, tierra, hielo, rayo) se CORTAN en el PRIMER enemigo vivo de su recorrido: solo ese recibe el golpe y el estado, el dibujo acaba en su cara con su impacto
## y lo que hay detrás (otros enemigos, casillas, objetos) no se toca. A false, el haz de antes (todos atraviesan). El corte se fija al nacer el haz: golpea UNA vez, en ese instante.
const HAZ_CORTA_EN_ENEMIGO: bool = true

## 18/12/2026 (Pablo acepta la lámina «Los limos en fila»: «las púas golpean a LOS TRES y los empujan»): la TIERRA también atraviesa: sus púas recorren el suelo y golpean a toda la fila.
const HAZ_ATRAVIESA_ENEMIGOS: PackedStringArray = ["fuego", "viento", "magma", "tierra"]

## 27/12/2026 (Pablo: «el chorro lo para el escudo»): los haces que ATRAVIESAN enemigos se cortan en la cara del primer escudo activo que les da de frente (`Escudo3D.cubre`; solo escudos, no la
## coraza): los de delante reciben como siempre, el que lo lleva recibe en el escudo y lo de detrás no se toca. Se decide en cada trazo (si el escudo cae a mitad del sostén, el haz vuelve a
## pasar). A false, como antes.
static var HAZ_CORTA_EN_ESCUDO: bool = true

const HAZ_CORTE_COLA_U: float = 0.6        ## un objeto (no enemigo) a esta distancia de la cara del corte, o menos, aún recibe el golpe (su radio de contacto)

## 10/12/2026 (Pablo, «La vena recta»): el haz de FUEGO y de MAGMA atraviesa las matas (casillas con un `seto` sin consumir) y las prende a su paso, igual que ya atraviesa a los enemigos
## (`HAZ_ATRAVIESA_ENEMIGOS`). Es una regla del elemento, no del sostén: vale para el haz instantáneo y para el sostenido. El resto de elementos se para en el seto como siempre; paredes, rocas,
## braseros de pie y barreras paran también al fuego; un seto ya consumido no estorba (su casilla queda libre). A false, vuelve a pararse en el primero. Ver `_haz_cruza_matas`.
static var HAZ_FUEGO_ATRAVIESA_MATAS: bool = true

const HAZ_MATAS_ELEMENTOS: PackedStringArray = ["fuego", "magma"]

const HAZ_MATAS_PASOS_MAX: int = 16             ## cuántas veces como mucho reanuda el haz tras cruzar matas (tope de seguridad del bucle)

const HAZ_CORTE_MIN_U: float = 0.3        ## el haz cortado mide al menos esto (u): un enemigo pegado a la mano no lo reduce a nada

## Cuántos hechizos vivos lleva un mismo lanzamiento (el padre y sus hijos comparten uno): el tope es Hechizo.MAX_VIVOS.
class Linaje extends RefCounted:
	var vivos: int = 0
	## 13/11: lo lanzó algo que no es la jugadora (una trampa de pared) con su Lanzador3D; sus zonas y descargas no cuentan como fuego amigo (B7).
	var ajeno: bool = false
	## 27/12 R1: daño de llama ya aplicado a cada enemigo en ESTE lanzamiento (instance_id -> puntos); lo comparten sus tandas, hijos y copias.
	var llama: Dictionary = {}

var linaje: Linaje = null

var _hundidas: Dictionary = {}                  ## 19/12: casillas de agua donde ya se hundió la tierra de este hechizo (`TierraHundida`, una vez por casilla)

var _cota_borde: float = INF                    ## 19/12: cota del borde a la que el muro de tierra rellena la sima en que cae (`_cae_en_sima`)

var proyectil: bool = false                ## ¿se mueve? (velocidad > 0)

var activo: bool = false                   ## proyectil en vuelo

var motivo_fin: String = ""                ## «golpe» | «muro» | «suelo» | «alcance» | «tiempo» | «frenado» | «retorno»

var p: Vector3 = Vector3.ZERO              ## posición en el mundo

var _sonido_vuelo: AudioStreamPlayer3D = null

var _nombre_sonido_vuelo: String = ""

var v: Vector3 = Vector3.ZERO              ## velocidad (u/s): su dirección es hacia dónde va y su módulo, cuánto

var recorrido: float = 0.0                 ## u recorridas en este tramo (la ida o la vuelta)

var _p_previa: Vector3 = Vector3.ZERO     ## dónde estaba al empezar el paso (el rayo de los objetos va de aquí a `p`)

var edad: float = 0.0                      ## s de este tramo

var volviendo: bool = false

var golpes_dados: int = 0                  ## objetos que ha golpeado en este tramo (perfora)

var espera: float = 0.0                    ## H5: s de `retardo` que le quedan a un proyectil antes de ponerse en marcha (nace quieto en la mano; `paso` los descuenta; 0 = ya en marcha). El VFX y las pruebas lo leen

var rebotes_usados: int = 0

var golpeados: Dictionary = {}             ## instance_id -> true: a quién ya golpeó en este tramo (un hijo hereda los del padre)

var eventos_vistos: Array = []             ## nombres de los eventos disparados, en orden (las pruebas y el lab los leen)

var manual: bool = false                   ## true = no avanza solo (las pruebas llaman a `paso`)

var _max_recorrido: float = 0.0

var quedandose: bool = false              ## true mientras dura su `permanencia` (ya se paró o llegó, y todavía no desaparece)

var _t_viaje: float = 0.0                  ## s hasta que el volumen que viaja llega o choca (0 = no viaja)

## La guía de Rebote comparte el arranque del vuelo real. El dibujo lee factor_arranque para estirarse.
var _mano_visual := Vector3.ZERO             ## La animación acompaña la salida sin desplazar el recorrido de Rebote.

var t_arranque: float = 0.0                ## s de juego desde que salió (deja de contar al acabar el arranque)

var factor_arranque: float = 1.0           ## el factor de velocidad de este fotograma (1 = su velocidad)

var _radio_u: float = 0.0                  ## radio con que el proyectil acierta AHORA (u); con `crece` sube en vuelo hasta `_radio_pleno_u`

var _radio_pleno_u: float = 0.0            ## el radio de acierto entero del proyectil (u): el de `semiejes_vuelo`

var _crece_u: float = 0.0                  ## u/s a los que crece el radio de acierto del proyectil (`crece` m/s × casilla; 0 = no crece)

var tiempo_crecimiento: float = 0.0        ## s que tarda en llegar a su tamaño entero lo que `crece` (volumen o proyectil); 0 = no crece (las pruebas y el lab lo leen)

var _reflejado: bool = false               ## el proyectil ya fue devuelto una vez por una SolidezV2 con rebote (como `trazar`: un trazo se refleja una vez)

var _viaja_sig: Array = []                 ## para cada acción de al_viajar, el recorrido en que le toca

var _estela_sig: float = 0.0

var _golpeo_lanzador: bool = false

var _sitio_golpe: Vector3 = Vector3.INF         ## dónde estaba lo que lo paró de un golpe (el sitio de su impacto); INF = no lo paró un golpe

var _bebido: bool = false                        ## 7/12/2026: lo que lo paró de un golpe se bebe su materia (el embudo y el agua): no deja nada en el suelo

var _contacto_celdas: Array = []                 ## 29/10: las casillas que tocó al pararse (pared, barrera, objeto, enemigo o suelo): de ahí sale su momento «final» (el pulso ᚱ); vacío = no tocó nada

var _contado: bool = false

## ---- 13/12/2026 · ÚLTIMO TRAMO (Pablo: «que el punto de colisión sea lógico con lo que se esperaría») ----
## La solidez de los hechizos es de CASILLA (2,3 u) y casi ningún objeto llena la suya: el proyectil se paraba en el borde de la casilla y el impacto saltaba en el aire, de 0,45 a 1,06 u antes
## del modelo (medido con `herramientas/medir_impacto_hechizos.gd`). Ahora, si la casilla que lo para tiene una forma conocida (`Terreno3D.es_parcial(c, true)`: el contorno del objeto, el casco
## de la pieza, el muro fino de las ruinas), sigue volando DENTRO de ella hasta tocar esa forma y ahí acaba. Es solo un retraso de lo de siempre: golpea a lo mismo (los golpes que habría dado al
## llegar al borde se aplazan, `_aplazados`), deja su materia y lanza sus finales desde el mismo sitio (`_sitio_logico`, el borde) y nunca sale de la casilla que lo paró. No lo hace lo que rebota
## ni lo que vuelve (`_afinable`). Lo que cambia es dónde se ve y cuándo: `terminado` y el impacto salen en la superficie del modelo.
const AFINAR_IMPACTO: bool = true           ## false = como antes (el proyectil acaba en el borde de la casilla)

const MARGEN_FORMA_U: float = 0.25          ## el margen con que `Terreno3D.choca_huella` da por tocada una forma (el radio del cuerpo de la jugadora): un proyectil más gordo para antes

const SIN_TRAMO: Vector2i = Vector2i(-9999, -9999)

var _tramo_celda: Vector2i = SIN_TRAMO      ## la casilla sólida dentro de la que vuela su último tramo (SIN_TRAMO = no está en él)

var _tramo_celdas: Array = []               ## las casillas contra las que paró (lo que recibe `_parar_en_muro` al llegar)

var _tramo_desde: Vector3 = Vector3.ZERO    ## dónde estaba al entrar (el borde: donde acababa antes)

var _tramo_dir: Vector3 = Vector3.RIGHT     ## hacia dónde iba al entrar

var _tramo_suelo: float = 0.0               ## el suelo de la casilla desde la que entró (no baja de ahí)

var _parando: bool = false                  ## dentro de `_parar_en_muro`: los golpes ya no se aplazan

var _tramo_mirado: bool = false            ## ya pasó junto al centro sin tocar y miró si tocará más adelante

var _aplazados: Dictionary = {}             ## instance_id -> objeto: los golpes que habría dado antes de entrar; se dan al llegar (o al acabar por otra causa)

var _sitio_logico: Vector3 = Vector3.INF    ## el sitio del que salen la materia y los finales cuando hubo último tramo (INF = `p`, como siempre)

## ---- 20/12/2026 · CHOQUE POR FORMA (Pablo: «detecta colisiones fantasma con los distintos hechizos y formas; elimínalas por sistema») ----
## Medido con herramientas/prueba_fantasmas_hechizos.gd. Tres reglas, para todo proyectil:
##   · una ESQUINA solo cierra si las dos casillas de la diagonal son sólidas (pasar junto a la esquina de una casilla no es chocar);
##   · lo que REBOTA entra en la casilla de forma conocida y rebota en el modelo, no en el borde de la casilla;
##   · si la recta no toca el modelo y la casilla no cierra un paso de puzle (`celda_cierra_paso`), el proyectil CRUZA la casilla por el hueco.
## false = como antes.
static var CHOQUE_POR_FORMA: bool = true    ## (static var: la prueba de fantasmas lo apaga con «antes» para comparar)

var _tramo_por_x: bool = false              ## entró al último tramo por una cara perpendicular a X

var _tramo_por_z: bool = false

var _cruzando: Vector2i = SIN_TRAMO         ## casilla sólida que está cruzando por un hueco (no lo vuelve a parar mientras esté dentro)

## 20/12/2026 · Revisión de colisiones fantasma (herramientas/prueba_fantasmas_hechizos.gd): POR QUÉ se paró o rebotó. Solo informa; nada lo lee para decidir.
var motivo_choque: String = ""

var rebotes_vistos: Array = []              ## [punto, motivo] de cada rebote

var lanz: Lanzador3D = null               ## quien lo conjuró: presta trazar, golpear, marcar suelo, construir tierra y los registros

var h: Hechizo = null                      ## la definición (no se toca)

var g: Dictionary = {}                     ## su geometría en el formato de siempre (Hechizo.geo())

var data: RuneData = null                  ## lo que ven los estados y los reactivos (Combate3D y Reactivo3D aún leen un RuneData: HC3)

var elemento: String = ""

var estado: String = "campo"

var casillas: int = 0                      ## cuántas manifestaciones ocupó al nacer (lo que devolvía `_materializar_v2`)

## 10/12 (HAZ SOSTENIDO): lo que dejó el último haz materializado: {tocados: ids ya golpeados, celdas: {celda: true} ya cubiertas, largo_cas: lo que mide de verdad}. `Lanzador3D` lo recoge para encadenar los pasos.
var haz_resultado: Dictionary = {}

var receptores_calor: Dictionary = {}     ## Solo este trazo, incluso si ya cobró el golpe inicial. id → celda.

var receptores_chorro: Dictionary = {}    ## 30/12: como el anterior, para los objetos con `llenar_chorro` (`Lanzador3D._llenar_con_haz` con `Hechizo.HAZ_GIRA`). id → true.

var enemigos_en_haz: Dictionary = {}      ## 27/12 (`Hechizo.HAZ_CORTO`): en un paso sostenido, los enemigos que ESTE trazo toca y que ya habían cobrado el golpe inicial. id → true.

var _haz_estado: Dictionary = {}            ## 10/12: no vacío = paso de un haz sostenido (ver `crear`): {tocados, celdas, vida}

var _celda_tope := SIN_TRAMO

var _trazo_completo := false

var golpes_camino: Array = []              ## lo que tocó el último `camino`: [{obj, punto, dir, desde}] (los golpes se dan cuando llega el volumen)

var _pendientes: int = 0                   ## eventos retardados por cumplir

var _nacido: bool = false

var _celdas_volumen: Array = []            ## las casillas que ocupa el volumen que NACE quieto (de ahí salen los efectos de momento «inicio», «continuo» y «final»)

var momentos_vistos: Array = []            ## MOMENTO DE EJECUCIÓN: [{momento, glifo, accion, t}] en el orden en que se dispararon (las pruebas y el lab lo leen)

var pulsos_soltados: Array = []            ## los Pulso3D que ha soltado este hechizo (glifo ᚱ)

var _momento_hecho: Dictionary = {}        ## momento -> true para «inicio» y «final» (una vez cada uno: sin reentradas)

var finales_vistos: Array = []             ## H2: los eventos de final (`Hechizo.EVENTOS_FINAL`) que SALTARON, tengan o no acciones: un tramo termina en exactamente uno (las pruebas lo leen)

var ecos_de_retorno: int = 0               ## 31/10: veces que ᛃ sin flecha repitió el impacto (las pruebas lo leen)

## --- 3/11 (R1-R5): el estado en marcha de las reglas de combinar glifos (las pruebas y el VFX lo leen) ---
var _solideces_sigue: Dictionary = {}      ## R1: copia -> {nodo: SolidezV2, hasta: ms}: la solidez que acompaña a cada copia del volumen que viaja

var orbes: Array = []                      ## R3: [{p: Vector3, ang: float, vuelta: float (rad de esta vuelta), golpeados: Dictionary, activo: bool, lanzado: bool}]; vacío si no orbita

var radio_orbita_u: float = 0.0            ## R3: radio de la órbita (u)

var orbes_lanzados: int = 0                ## R3 + ᚨ: orbes que salieron disparados contra un enemigo

var _vida_orbita: float = 0.0

var _t_orbita: float = 0.0

var _objetivos_orbe: Dictionary = {}       ## R3 + ᚨ: instance_id -> true de los enemigos a los que ya se disparó un orbe

var _t_nacido: float = 0.0                 ## s de juego desde que nació el volumen (lo que cuenta `avanzar_volumen`)

var columna: Dictionary = {}               ## R4: {celdas: Dictionary, y1: m de la altura final (casillas), nace: fracción con que nace, t0: s hasta que nace, t: s que tarda en crecer, vida: s hasta que suelta lo que alza}; vacío si no crece en altura

var elevados: int = 0                      ## R4: veces que `elevar` alzó a algo (las pruebas lo leen)

var estallidos: int = 0                    ## R5: veces que el volumen líquido estalló en área (las pruebas lo leen)

var _centro_volumen: Vector3 = Vector3.ZERO ## el centro del volumen que nace quieto, en el suelo: de ahí sale el estallido

## ⧖ / ᛃ (31/10, REV 01 del checklist, Pablo: «haz que haya un impacto con un pequeño delay»): sin flecha, ᛃ repite el impacto EN EL PUNTO DE IMPACTO (la punta del haz o el sitio del volumen)
## este tiempo después de acabar: otra vez la materia y el daño. Sustituye a «vuelve a la mano» (30/10).
const RETORNO_ECO_S: float = 0.4

var _final_hecho: bool = false             ## H2: ya saltó uno de los tres finales: ningún hechizo dispara dos (la ida de un `retorna` no cuenta: solo acaba el tramo de vuelta)

var reloj_vida: float = 0.0                ## s de juego desde que nació (`edad` solo cuenta los tramos de un proyectil): fecha los momentos de ejecución

var _en_momento: bool = false             ## true mientras corren las acciones de un momento: un efecto que nace en él no dispara otro momento de este hechizo

var _rechazado: bool = false              ## el hechizo se rechazó entero (altura que la materia no admite): no suelta ni su pulso

var _juice_impacto: bool = false          ## E1 (6/11): ya pidió el temblor/hitstop de su primer impacto (un área que golpea a cinco, o un haz que perfora, lo hace UNA vez, no cinco: congelaría el mundo en tartamudeo)

var seco: bool = false                     ## 28/10 · A2: modo «en seco» (`HechizoVivo.prever`): corre las MISMAS reglas pero no aplica nada: los golpes y las marcas de suelo se anotan en `prevision` en vez de darse

var prevision: Dictionary = {}             ## A2: lo que haría el hechizo en seco: {golpes: [{obj, dir, punto, desde}], suelo: [{elemento, celda}], fin: Vector3 (INF = no se detuvo), causa: String, rebotes: int, cruces: [{reaccion, celda, accion}] (B5)}

var cruces_vistos: Array = []              ## B5: los cruces que hizo este proyectil, en orden: [{accion, aviso, celda, zona}] (las pruebas lo leen)

var _celda_cruce: Vector2i = Vector2i(-9999, -9999)   ## B5: la última casilla en la que se miraron las zonas (solo se mira al ENTRAR en una casilla nueva)

## A1 (2/11, VFX en el juego; solo DATOS para el dibujo, la lógica no los lee): el proyectil avisa de su fin y de sus rebotes con lo que el VFX necesita y antes no llegaba (la normal de la superficie y su material).
signal terminado(causa: String, pos: Vector3, normal: Vector3, material: String)   ## causa = `motivo_fin`; normal = hacia fuera de lo que paró al proyectil; material = letra del mapa de la casilla (muro, suelo) o ""

signal rebotado(pos: Vector3, normal: Vector3)

## RAYO («haz», 21/10, decisión de Pablo): ᛁ `linea` + elemento. Un haz recto de la mano hacia `dir`, de `Hechizo.alcance_haz` m, que se PARA en casillas sólidas y barreras (el mismo `trazar` que el
## desplazamiento) y aplica el golpe del elemento a TODO el recorrido a la vez: cada casilla recibe su estado de suelo (mojado, quemado, helado…) y cada enemigo o reactivo que cruza, el golpe UNA vez
## (un haz perfora: no se detiene en el primero). No deja bloques, agua en la simulación ni zonas: el muro es de `barrera`. El dibujo (VfxElemento3D) llega por `hechizo_v2` con `volumen["haz"]`
## ({desde: la mano, hasta: la punta a ras de suelo, ancho en u, alcance, largo}). Devuelve las casillas que recorre (mínimo 1: un haz contra una pared pegada también se dispara).
##
## 26/12/2026 (Pablo: «los hechizos deben adquirir las propiedades de los glifos que le pongas; las formas deben ser procedurales»): el haz ya no es UNA recta, es una CADENA de tramos
## rectos (`_tramo_haz`), y cada glifo actúa sobre la cadena leyendo la propiedad del `Hechizo`, sin recetas de «haz + algo»:
##   · `rebotes` (rebote): al parar en una pared o una barrera sale otro tramo reflejado, con su alcance entero (`REBOTE_RENUEVA_ALCANCE`), tantas veces como rebotes. Lo calcula `trazar`: la misma cara que la flecha.
##   · `busca` (buscar): cada tramo, también el que sale de un rebote, se orienta al objetivo más cercano del mismo cono que la flecha (`_rumbo_buscado`). Sigue siendo recto: se gira entero, no se curva.
##   · `copias` (repetición): el mismo abanico que las flechas (`salida_de_copia`), un haz por copia.
## Lo que ya sabía hacer (perforar, permanencia, retorno, carga, sostener) lo hace cada tramo. Vale igual en la previsión, en el eco del retorno y en cada paso del haz sostenido.
## A false (las pruebas lo cambian), el haz recto de antes.
static var HAZ_HEREDA_GLIFOS: bool = true

var _haz_cadena: Dictionary = {}          ## lo que comparten los tramos de una misma copia (ver `_materializar_haz`)

var _haz_choque: Dictionary = {}          ## dónde acabó el último tramo contra algo que refleja: {p: Vector2, n: Vector3}; vacío si no chocó

var _normal_tope: Vector3 = Vector3.ZERO  ## la cara contra la que se paró el último `camino` (cero: agotó el alcance)

## 27/12/2026: el muro SÓLIDO que viaja y no vuelve «SE PLANTA donde llega» (la regla de `_solidez_sigue`), pero sus bloques conservaban la vida corta de la tanda que los puso y en la
## última casilla quedaba una solidez sin bloque: un muro invisible. Con esto, en el último paso los bloques de las casillas que ocupa duran lo mismo que la solidez. Solo renueva su reloj (no
## vuelve a construir): no apila niveles ni cuenta golpes otra vez. Con false, como antes.
static var MURO_VIAJA_SE_PLANTA: bool = true

class_name HechizoVivo
extends Node3D

## UN HECHIZO EN MARCHA (HC2, 18/10; docs/HECHIZO_CLASE.md §2.1). Dueño: Juego.
##
## Ejecuta un `Hechizo` (la definición, datos puros): lo materializa en el mundo en el orden de siempre y lo deja vivir. El `Lanzador3D` solo conjura
## y lo crea con `HechizoVivo.crear(hechizo, origen, dir, lanzador)`; todo lo que antes hacían `_materializar_v2`, `_eventos_v2` y `_materia_*` vive aquí.
## **Su estado en marcha vive aquí, no en la definición** (el camino que recorre, a qué golpeó ya, qué le queda por hacer).
##
## HC2 es una MUDANZA: mismo resultado que antes (pruebas de materia, receta y lab a 0). Los servicios que siguen siendo del lanzador (trazar, golpear,
## marcar suelo, construir tierra, el registro de zonas y solideces, la señal `hechizo_v2`) se piden con `lanz.`
##
## Nace en el origen del cast point, se desplaza, rebota y persiste (`eventos`), y cada tanda de casillas se llena según el estado de la materia
## (`MATERIA_V2`). Cuando se han cumplido todos sus eventos retardados, se borra solo: lo que deja en el mundo (ZonaV2, SolidezV2, tierra, agua) tiene su propia vida.
##
## CUATRO REGLAS NUEVAS (24/10, decisión de Pablo tras la auditoría docs/ANALISIS_DIRECCION_24-10/05_auditoria_hechizo.md, D-1, D-6 y D-7):
##   · ᚠ en el PROYECTIL: con `copias` > 1 salen `copias` proyectiles (un HechizoVivo hermano cada uno), abiertos en abanico de `dispersion` grados EN TOTAL y separados `separacion` m
##     de lado. Antes salía UNO solo y el glifo cobraba tinta y recarga sin hacer nada. La tinta y la recarga se cobran una vez (en `lanzar_ahora`); cada copia cobra el mismo golpe.
##     Con las copias de un VOLUMEN quieto en número PAR, los centros caían justo en el borde entre dos casillas y se rasterizaban en la misma (ᚠ×1 daba 1 casilla en vez de 2): ahora el
##     reparto se desplaza medio paso (ver `eventos_de`).
##   · El PROYECTIL se para en una `SolidezV2` de otro hechizo igual que `Lanzador3D.trazar`: gasta un rebote si le quedan, y si la solidez refleja (barrera + rebote) se refleja una vez.
##     Nunca choca con la solidez de su propio lanzamiento (`linaje`): sin eso la flecha de «barrera + flecha» se autodestruiría contra el muro que ella misma levanta.
##   · ᚷ `crece` va en m/s DE RADIO (ESPEC §1.3), no en escala por segundo: el volumen nace a `escala_nace` × sus semiejes y crece hasta el 100 % en
##     (semieje − semieje × escala_nace) / crece segundos (`tiempo_crecimiento`). Mientras crece rasteriza casillas nuevas cada vez que su radio cruza una (antes solo había 8 fases fijas).
##     El proyectil con `crece` crece en vuelo (su radio de acierto `_radio_u` sube a `crece` m/s hasta el de `semiejes_vuelo`).
##
## CINCO REGLAS GENERALES DE COMBINAR GLIFOS (3/11/2026, decisión de Pablo «R1…R5»: no se hardcodean recetas; salen de condiciones por PROPIEDADES del Hechizo —solidez, velocidad, copias, retorna, crece, semiejes— para cualquier elemento):
##   · R1 · ᛇ sobre algo con FORMA = la forma viaja. Con solidez (`Hechizo.volumen_viaja`, ᛜ + ᛇ) NO sale una bola: el volumen entero recorre su ruta (`eventos_de`, a la velocidad de la flecha) y su SolidezV2 lo ACOMPAÑA
##     (`_solidez_sigue`: ocupa las casillas donde está y suelta las que deja); lo que encuentra se golpea (`_contacto` por tanda) y se empuja (`EMPUJE_MURO_K`). ᚲ + ᛇ sin solidez sigue siendo la bola de siempre.
##   · R2 · ᛃ sobre lo que viaja = el camino incluye la VUELTA. El proyectil ya volvía (`_fin_de_ida`); ahora el volumen que viaja también vuelve al lanzador (tramo de vuelta en `eventos_de`: vuelve a golpear, sin repetir su materia).
##   · R3 · ᛃ SIN flecha y con ᚠ (≥ 2 copias) = las copias ORBITAN el lanzador (`Hechizo.orbita`, `_materializar_orbita`): un orbe por copia, el radio lo abren los semiejes X/Z, la duración la dan persiste + permanencia; golpean lo
##     que tocan en su vuelta y, con ᚨ, un orbe sale disparado contra un enemigo vivo cercano. Sin copias, ᛃ sigue siendo el eco del impacto.
##   · R4 · ᚷ sobre un volumen que domina en altura (`Hechizo.columna`, ᛏ + ᚷ) = crece de ABAJO ARRIBA (antes la altura nacía entera): su altura sube con `crece` y ELEVA lo que haya dentro (`_avanzar_columna`: `elevar` del
##     jugador y los enemigos, el mismo contrato que `push`).
##   · R5 · ᚷ golpea AL CRECER: cada fase de crecimiento ya golpeaba las casillas NUEVAS que alcanza (`eventos_de` + `_vivir` + `tocados`: onda expansiva por casillas); y un volumen líquido que crece (`Hechizo.estalla`, ᛚ ᚷ…) ESTALLA al expirar
##     con daño en área de su tamaño final (`_estallar`, `Hechizo.radio_estallido`): lo que ya dibuja `AguaToy.area_al_impactar`.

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
var dirs_haz: Dictionary = {}             ## 28/12 (`Hechizo.HAZ_REBOTA`, solo con rebotes): enemigo → dirección del tramo del haz que lo toca. id → Vector3.
var receptores_calor: Dictionary = {}     ## Solo este trazo, incluso si ya cobró el golpe inicial. id → celda.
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


## Crea el hechizo vivo de una definición, lo materializa y devuelve el nodo (`casillas` = cuántas casillas ocupó; 0 = no se lanzó).
## `linaje` y `ya_golpeados` los pasa `crear_hijo` (los límites son del lanzamiento entero y un hijo no repite el golpe de su padre); `a_mano` = no avanza solo (pruebas).
## `copia` (24/10): qué proyectil de los `copias` del hechizo es éste. El que llama pasa 0 y `crear` lanza los demás (hermanos con el mismo linaje); solo el hechizo lanzado (profundidad 0)
## se multiplica, un hijo de `crear_hijo` no (ya lleva su propio abanico). `casillas` del devuelto suma las de todos los hermanos.
## 10/12 (HAZ SOSTENIDO): `haz_estado` no vacío = este HechizoVivo es un PASO de un haz que se sostiene (`Lanzador3D._avanzar_haz_sostenido`): vuelve a materializar el haz con el largo nuevo,
## sin repetir golpes ni marcas de las casillas ya cubiertas, sin sonido de impacto, sin temblor ni hitstop y sin los momentos del hechizo (al_nacer…: ya los dio el primero).
static func crear(hechizo: Hechizo, origen: Vector3, dir: Vector3, lanzador: Lanzador3D, linaje_: Linaje = null, ya_golpeados: Dictionary = {}, a_mano: bool = false, copia: int = 0, haz_estado: Dictionary = {}) -> HechizoVivo:
	# 7/12/2026 (Pablo, D02): TOQUE BÁSICO: el hechizo nace en la casilla de delante de quien lo lanza (`Lanzador3D.ajustar_toque`), centrado en ella. Solo el lanzado (profundidad 0, copia 0): lo que ya
	# llega ajustado (un hermano, un hijo) no se vuelve a mover.
	if hechizo != null and hechizo.toque and hechizo.profundidad == 0 and copia == 0 and lanzador != null:
		var del_toque: Dictionary = lanzador.ajustar_toque(hechizo, origen, dir)
		origen = del_toque["origen"]
		dir = del_toque["dir"]
	var nuevo: HechizoVivo = preparar(hechizo, lanzador)
	nuevo.linaje = linaje_ if linaje_ != null else Linaje.new()
	nuevo.linaje.vivos += 1
	nuevo._contado = true
	nuevo.golpeados = ya_golpeados.duplicate()
	nuevo.manual = a_mano
	nuevo._haz_estado = haz_estado
	lanzador.add_child(nuevo)
	nuevo.set_physics_process(not a_mano)
	var n_proyectiles: int = copias_de_proyectil(hechizo)
	if hechizo.proyectil:                      # 3/11 (R1): el volumen sólido que viaja (ᛜ + ᛇ) no es un proyectil: lo recorre `_materializar`
		var salida: Dictionary = salida_de_copia(hechizo, copia, n_proyectiles, dir)
		nuevo.casillas = nuevo._iniciar_proyectil(origen, salida["dir"], salida["desvio"])
	else:
		nuevo.casillas = nuevo._materializar(origen, dir)
	nuevo._nacido = true
	if nuevo.casillas == 0 and not nuevo.proyectil and hechizo.resuena > 0.0 and not nuevo._rechazado:
		nuevo._pulso_sin_volumen(origen)
	if nuevo.casillas > 0 and haz_estado.is_empty():
		# 28/11 (vídeo de Pablo en PtNuevos1: «tiembla la pantalla y me desplaza»): el retroceso, el hitstop y el temblor son de lo que lanza la JUGADORA. Una trampa de pared (dragón, flechas) lanza por
		# su Lanzador con `linaje.ajeno`: sin este filtro cada chorro del dragón (uno cada 0,8 s, desde cualquier punto del nivel) la empujaba 1,6 u/s, la congelaba 3 fotogramas y sacudía su cámara.
		if copia == 0 and hechizo.profundidad == 0 and not nuevo.linaje.ajeno:
			Sensacion3D.juice_hechizo(hechizo.nivel_potencia, false, lanzador, dir, hechizo.haz)      # E1 (6/11): temblor e hitstop de la salida según su potencia; solo el hechizo lanzado, no sus hijos ni copias
		nuevo.disparar_evento("al_nacer", origen, dir)
		nuevo._arrancar_momentos(origen, dir)
		nuevo._programar_extincion(origen, dir)
	nuevo._revisar_fin()
	if copia == 0 and haz_estado.is_empty():
		for i in range(1, n_proyectiles):
			if nuevo.linaje.vivos >= Hechizo.MAX_VIVOS:
				break                                                    # el tope de hechizos vivos es del lanzamiento entero (las copias también cuentan)
			var hermano: HechizoVivo = crear(hechizo, origen, dir, lanzador, nuevo.linaje, ya_golpeados, a_mano, i)
			nuevo.casillas += hermano.casillas
	return nuevo


## Cuántos proyectiles salen de un hechizo: sus `copias` si es un PROYECTIL lanzado (velocidad > 0, profundidad 0), y 1 en cualquier otro caso (un volumen se reparte en `eventos_de`; un hijo no se multiplica).
static func copias_de_proyectil(hechizo: Hechizo) -> int:
	if not hechizo.proyectil or hechizo.profundidad > 0:
		return 1
	return maxi(hechizo.copias, 1)


## Dirección y desvío de la copia `i` de `n` de un proyectil: el abanico abre `dispersion` grados EN TOTAL (de −d/2 a +d/2 repartidos a partes iguales; una sola copia va recta) y las copias se
## separan `separacion` m de lado, centradas en la mano. Devuelve {dir: Vector3 horizontal-con-su-inclinación, desvio: Vector3 en u que se suma a la salida}.
static func salida_de_copia(hechizo: Hechizo, i: int, n: int, dir: Vector3) -> Dictionary:
	var d0: Vector3 = dir.normalized() if dir.length() > 0.001 else Vector3.RIGHT
	if n <= 1:
		return {"dir": d0, "desvio": Vector3.ZERO}
	# 8/12/2026: el abanico ABRE hacia el lado de cada copia. Antes la copia 0 salía desplazada a −lado y girada hacia +lado (girar +θ en torno a UP lleva
	# hacia −lado): las copias se cruzaban a ~2 casillas (0,575 m / tan 7,5°) y a esa distancia caían todas en la casilla del centro.
	var grados: float = lerpf(hechizo.dispersion * 0.5, -hechizo.dispersion * 0.5, float(i) / float(n - 1))
	var lado: Vector3 = d0.cross(Vector3.UP).normalized()
	var desvio: Vector3 = lado * ((float(i) - float(n - 1) * 0.5) * hechizo.separacion * Terreno3D.casilla)
	return {"dir": d0.rotated(Vector3.UP, deg_to_rad(grados)), "desvio": desvio}


## Un reproductor por proyectil, hijo suyo: sigue su posición y no sobrevive al nodo.
## La previsión en seco, la espera inicial y los hechizos instantáneos no generan vuelo.
func _actualizar_sonido_vuelo() -> void:
	if seco or not proyectil or not activo or espera > 0.0 or h == null or not is_inside_tree() or v.length_squared() < 0.000001:
		_parar_sonido_vuelo()
		return
	var nombre: String = elemento + "_vuelo"
	if not Sfx.CATALOGO.has(nombre):
		_parar_sonido_vuelo()
		return
	if is_instance_valid(_sonido_vuelo) and _nombre_sonido_vuelo == nombre:
		return
	_parar_sonido_vuelo()
	_sonido_vuelo = Sfx.bucle(self, nombre, 1.0) as AudioStreamPlayer3D
	if _sonido_vuelo == null:
		return
	_nombre_sonido_vuelo = nombre
	_sonido_vuelo.reparent(self, false)
	_sonido_vuelo.position = Vector3.ZERO
	_sonido_vuelo.unit_size = 2.0
	_sonido_vuelo.max_distance = 16.0
	_sonido_vuelo.bus = Sfx3D.bus_para(_sonido_vuelo)


func _parar_sonido_vuelo() -> void:
	if is_instance_valid(_sonido_vuelo):
		_sonido_vuelo.stop()
		_sonido_vuelo.queue_free()
	_sonido_vuelo = null
	_nombre_sonido_vuelo = ""


func _exit_tree() -> void:
	_parar_sonido_vuelo()
	if _contado and linaje != null:
		linaje.vivos -= 1
		_contado = false


## 28/10 · A2 (previsión del indicador, docs/PROPUESTA_COMBATE.md §7). Corre el hechizo EN SECO: las mismas reglas que al lanzarlo de verdad (el vuelo del proyectil con su gravedad, sus choques y su
## alcance; el camino de lo que viaja; las casillas de un volumen; el haz) pero sin aplicar nada — no suena, no emite señales, no levanta tierra ni echa agua, no crea zonas ni solideces, no golpea. En
## vez de golpear, ANOTA a quién habría golpeado (`_golpear`) y qué casillas de suelo habría marcado (`_marcar`). Devuelve:
##   golpes  [{obj, dir, punto, desde}] en el orden en que llegarían    suelo  [{elemento, celda}]    fines  [Vector3] dónde se detiene cada proyectil (vacío si no hay proyectil)
##   causas  [String] por qué se detuvo (golpe · muro · suelo · alcance · tiempo · frenado)    rebotes  cuántos rebotes dio en total
## NO cubre (se anota en la previsión): los eventos del hechizo (hijos, explosión en área `radio_explosion`, `al_golpear`…), los pulsos periódicos de las zonas, el empuje del gas a los enemigos ni los momentos
## de los glifos (el pulso de ᚱ). Un proyectil con `retorna` se prevé solo en la ida.
## Solo para la trayectoria en seco. El reloj de la vía avanza en ticks de mundo,
## independiente de la aceleración de salida y de la renovación del alcance al rebotar.
const PrevisionEnemigo = preload("res://magia/prevision_enemigo.gd")
var _enemigos_previstos: Dictionary = {}
var _antes_del_tiro: Array = []
var _despues_del_tiro: Array = []
var _vias: Dictionary = {}

func _prever_moviles(espera_s: float, dt: float) -> void:
	for b in lanz.get_tree().get_nodes_in_group(Reactivo3D.GRUPO_BRASERO):
		if b is Reactivo3D and b._vaiven.size() > 1 and b.is_physics_processing() and b.can_process():
			var via := Reactivo3D.PrevisionVaiven.new(b)
			for k in range(roundi(espera_s / dt)):
				via.avanzar(dt)
			_vias[b] = via
	for g in lanz.get_tree().get_nodes_in_group("combate3d"):
		if not g is Combate3D or g.muerto or not g.can_process() or not g.is_physics_processing():
			continue
		var copia := PrevisionEnemigo.new(g)
		if copia.mueve:
			for k in range(roundi(espera_s / dt)):
				copia.avanzar(dt)
			_enemigos_previstos[g] = copia
			# Cada proyectil es hijo del lanzador. A igual prioridad física
			# el árbol decide si ve al enemigo antes o después de su paso.
			if g.process_physics_priority < 0 or (g.process_physics_priority == 0 and not g.is_greater_than(lanz)):
				_antes_del_tiro.append(copia)
			else:
				_despues_del_tiro.append(copia)


func _pos_objeto(obj: Node3D) -> Vector3:
	if _enemigos_previstos.has(obj):
		return _enemigos_previstos[obj].mundo
	return _vias[obj].mundo if _vias.has(obj) else obj.global_position


func _solida_vuelo(c: Vector2i) -> bool:
	if not _vias.is_empty():
		for b in _vias:
			var via: Reactivo3D.PrevisionVaiven = _vias[b]
			if via.bloquea:
				if Lanzador3D.celda_de(via.mundo) == c:
					return true
				if b.celda == c:
					return Terreno3D.altura_magia(c) >= 1 or Terreno3D.cubre_hielo(c)
	return Lanzador3D.celda_solida(c, 0)


## Mantener el rayo del mundo para el resto. La caja del farol viaja con él en la copia.
func _areas_vuelo(espacio: PhysicsDirectSpaceState3D, inicio: Vector3, dir: Vector3, largo: float) -> Array:
	var hits := lanz._rayo_areas(espacio, inicio, dir, largo)
	if _vias.is_empty() and _enemigos_previstos.is_empty():
		return hits
	for i in range(hits.size()-1,-1,-1):
		if _vias.has(hits[i]["obj"]) or _enemigos_previstos.has(hits[i]["obj"]):
			hits.remove_at(i)
	# Consultar la cápsula real desde el segmento trasladado. Así no queda
	# una segunda diana en la posición que ocupaba antes de disparar.
	for g: Combate3D in _enemigos_previstos:
		var prevista: Vector3 = _enemigos_previstos[g].mundo
		var margen := largo + maxf(2.0,g.altura)
		if inicio.distance_squared_to(prevista) > margen * margen:
			continue
		for hit in lanz._rayo_areas(espacio,inicio + (g.global_position - prevista),dir,largo):
			if hit["obj"] == g:
				hits.append(hit)
				break
	for b: Reactivo3D in _vias:
		var forma := b._forma_cuerpo
		if forma == null or forma.disabled or not forma.shape is BoxShape3D or b.collision_layer == 0:
			continue
		var tf := forma.global_transform
		tf.origin += _pos_objeto(b) - b.global_position
		var inv := tf.affine_inverse()
		var tam := (forma.shape as BoxShape3D).size
		var punto: Variant = AABB(-tam * 0.5,tam).intersects_segment(inv * inicio, inv * (inicio + dir * largo))
		if punto != null:
			hits.append({"obj":b,"dist":inicio.distance_to(tf * (punto as Vector3))})
	hits.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a["dist"] < b["dist"])
	return hits


static func prever(hechizo: Hechizo, lanzador: Lanzador3D, origen: Vector3, dir: Vector3, espera_s: float = 0.0) -> Dictionary:
	var res: Dictionary = {"golpes": [], "suelo": [], "fines": [], "causas": [], "rebotes": 0, "caminos": [], "volumenes": [], "cruces": []}     # B5: cruces = lo que haría el proyectil al pasar por zonas de otro hechizo · caminos (28/10, apuntado): los puntos del vuelo de cada copia, para dibujarlo
	if hechizo == null or lanzador == null or lanzador.mundo == null or not lanzador.is_inside_tree():
		return res
	if hechizo.toque and hechizo.profundidad == 0:
		var del_toque: Dictionary = lanzador.ajustar_toque(hechizo, origen, dir)      # 7/12/2026 (Pablo, D02): se prevé donde nacerá (la casilla de delante), igual que `crear`
		origen = del_toque["origen"]
		dir = del_toque["dir"]
	var copias: int = copias_de_proyectil(hechizo)
	for i in range(copias if hechizo.proyectil else 1):
		var v := HechizoVivo.new()
		v.lanz = lanzador
		v.h = hechizo
		v.g = hechizo.geo()
		v.elemento = hechizo.elemento
		v.estado = hechizo.estado_materia if MATERIA_V2.has(hechizo.estado_materia) else ESTADO_RESERVA_V2
		v.data = hechizo.fuente
		v.seco = true
		v.prevision = {"golpes": [], "suelo": [], "fin": Vector3.INF, "causa": "", "rebotes": 0, "cruces": []}
		v.linaje = Linaje.new()
		if hechizo.proyectil:
			var salida: Dictionary = salida_de_copia(hechizo, i, copias, dir)
			v._iniciar_proyectil(origen, salida["dir"], salida["desvio"])
			var camino: PackedVector3Array = [v.p]
			var pasos: int = 0
			# En una esquina un paso largo puede cambiar la cara de choque.
			# Repetir la física desde la suelta, sin la cámara lenta de apuntado.
			var preciso := hechizo.rebotes > 0 or hechizo.busca > 0.0
			var dt := 1.0 / Engine.physics_ticks_per_second if preciso else PASO_SECO_S
			var limite := ceili(Hechizo.LIM_VIDA_S / dt) + 2 if preciso else PASOS_MAX_SECO
			var contactos := PackedVector3Array()
			if hechizo.busca > 0.0:
				v._prever_moviles(espera_s + hechizo.retardo, dt)
			while v.activo and not v.volviendo and pasos < limite:
				if preciso:
					for farol in v._vias:
						v._vias[farol].avanzar(dt)
					for enemigo in v._antes_del_tiro:
						enemigo.avanzar(dt)
					v._paso_vuelo(dt)
					for enemigo in v._despues_del_tiro:
						enemigo.avanzar(dt)
				else:
					v.paso(dt)
				pasos += 1
				var choque := contactos.size() < v.rebotes_vistos.size()
				if choque:
					contactos.append(v.rebotes_vistos.back()[0])
				# Aligerar la cinta sin saltarse ninguna esquina.
				if not v.activo and hechizo.busca > 0.0 and v.prevision["causa"] == "golpe" and camino[-1] != v._p_previa:
					camino.append(v._p_previa)
				if not preciso or choque or pasos % 3 == 0 or not v.activo or v.volviendo:
					camino.append(v.p)
			if preciso:
				if not res.has("contactos"):
					res["contactos"] = []
				res["contactos"].append(contactos)
			if v.activo and v.prevision["fin"] == Vector3.INF:
				v.prevision["fin"] = v.p                                # volvía (`retorna`) o no acabó: se queda donde llegó la ida
				v.prevision["causa"] = "retorna" if v.volviendo else "tiempo"
			if v.prevision["fin"] != Vector3.INF and camino[camino.size() - 1] != v.prevision["fin"] and v._sitio_logico == Vector3.INF and not (hechizo.busca > 0.0 and v.prevision["causa"] == "golpe"):      # 13/12/2026: con último tramo el camino ya acaba en el modelo (el `fin` lógico queda atrás, en el borde)
				camino.append(v.prevision["fin"])
			(res["caminos"] as Array).append(camino)
		elif hechizo.haz:
			v._materializar_haz(origen, dir)
			if v.prevision.has("haz"):
				(res["caminos"] as Array).append(v.prevision["haz"])
		else:
			v._materializar(origen, dir)
		(res["golpes"] as Array).append_array(v.prevision["golpes"] as Array)
		(res["volumenes"] as Array).append_array(v.prevision.get("volumenes", []) as Array)
		(res["suelo"] as Array).append_array(v.prevision["suelo"] as Array)
		(res["cruces"] as Array).append_array(v.prevision["cruces"] as Array)
		if v.prevision["fin"] != Vector3.INF:
			(res["fines"] as Array).append(v.prevision["fin"])
			(res["causas"] as Array).append(String(v.prevision["causa"]))
		res["rebotes"] = int(res["rebotes"]) + int(v.prevision["rebotes"])
		v.free()
	return res


## Un HechizoVivo montado pero sin nacer ni colgar del árbol: lo que `crear` usa y lo que las pruebas piden para mirar `eventos` o `camino` sin lanzar.
static func preparar(hechizo: Hechizo, lanzador: Lanzador3D) -> HechizoVivo:
	var v := HechizoVivo.new()
	v.lanz = lanzador
	v.h = hechizo
	v.g = hechizo.geo()
	v.elemento = hechizo.elemento
	v.estado = hechizo.estado_materia if MATERIA_V2.has(hechizo.estado_materia) else ESTADO_RESERVA_V2
	# 5. dura `persiste` × calidad: lo vean los estados en una COPIA (el .tres es compartido).
	v.data = hechizo.fuente
	if v.data != null and v.data.persiste > 0.0:
		v.data = hechizo.fuente.duplicate()
		v.data.persiste = hechizo.persiste
	return v


## Cuándo entra el agua de un hechizo líquido: 0,4 s + 0,07 s por cada unidad de semieje Y, hasta 0,8 s (la caída de la masa del VFX por estado).
static func tiempo_caida(geo: Dictionary) -> float:
	return minf(T_CAIDA_BASE_V2 + T_CAIDA_POR_Y_V2 * float(geo.get("y", 0.0)), T_CAIDA_MAX_V2)


## Hace que ocurra lo que dice el Hechizo: avisa al VFX, y cada tanda de casillas cobra vida a su hora. Devuelve cuántas casillas ocupa (0 = rechazado).
func _materializar(origen: Vector3, dir: Vector3) -> int:
	if h.es_piedra_tierra():
		# 7/12/2026 (Pablo): tierra SOLA = PIEDRA ESCUDO que levita y sigue a la jugadora (`Lanzador3D.levantar_piedra_tierra`). Ocupa una casilla (la de delante de la jugadora); sin jugadora (previsión suelta), la de `origen`.
		var lado := Vector3(dir.x, 0.0, dir.z)
		lado = lado.normalized() if lado.length() > 0.001 else Vector3.RIGHT
		var base: Vector3 = (lanz.jugador as Node3D).global_position if lanz.jugador != null else origen
		var c_piedra: Vector2i = Terreno3D.celda_de(base + lado * PiedraTierra.DISTANCIA_CAS * Terreno3D.casilla)
		if not seco:
			lanz.plataforma_tierra_lanzada.emit()           # la señal de siempre de «ya salió la tierra sola»: el VFX de carga se retira
			lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), origen)
			lanz.levantar_piedra_tierra(h, dir, h.persiste + h.permanencia)
		_celdas_volumen = [c_piedra]
		return 1
	if h.es_plataforma_tierra():
		var celdas: Array[Vector2i] = lanz.celdas_plataforma_tierra(h, origen, dir)
		if not seco:
			lanz.plataforma_tierra_lanzada.emit()
			if not celdas.is_empty():
				lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), origen)
				lanz.levantar_plataforma_tierra(celdas, h.persiste + h.permanencia)
		_celdas_volumen = celdas
		return celdas.size()
	if h.orbita:
		return _materializar_orbita(origen, dir)          # 3/11 (R3): ᛃ sin flecha y con ᚠ: las copias orbitan al lanzador
	if h.haz:
		return _materializar_haz(origen, dir)             # RAYO (21/10): ᛁ + elemento. No es un volumen que se rasteriza: es un recorrido
	var aviso: String = Lanzador3D.GeometriaV2.aviso_materia(g, h.fuente)
	if aviso != "":
		if not seco:
			PlayLog.event("cast_rechazado_altura", {"elemento": elemento, "y_tope": int(g["y_tope"])})
		_rechazado = true
		return 0
	var props: Dictionary = g["props"]
	var d2 := Vector2(dir.x, dir.z)
	if d2.length() < 0.001:
		d2 = Vector2.RIGHT
	d2 = d2.normalized()
	# 1-4. cuándo y dónde aparece cada tanda de casillas (solo números).
	var eventos: Array = eventos_de(g, Vector2(origen.x, origen.z), d2)
	var todas: Array = []
	for ev in eventos:
		todas.append_array(ev["celdas"] as Array)
	_celdas_volumen = todas
	var niveles: int = Lanzador3D.GeometriaV2.niveles(g)
	# Lo que el VFX por estado (155) necesita y no podía adivinar: `persiste` ya multiplicado por la calidad, la altura del SUELO bajo el origen (el origen
	# es la mano) y los eventos de tiempo del hechizo (copias, viaje, rebotes: {t, pos: Vector2 del mundo, dir: Vector2}), sin las casillas.
	var t_caida: float = tiempo_caida(g) if estado == "liquido" else 0.0
	var c_origen: Vector2i = Terreno3D.celda_de(origen)
	var suelo: float = Terreno3D.y_pies(c_origen) if Terreno3D.en_mapa(c_origen) else origen.y
	var eventos_vfx: Array = []
	for ev in eventos:
		eventos_vfx.append({"t": float(ev["t"]), "pos": ev["pos"], "dir": ev["dir"], "vuelta": bool(ev.get("vuelta", false)), "copia": int(ev.get("copia", 0))})
	# §0.3 — la vida: si viaja, desaparece al llegar o chocar (+ `permanencia`) y la `persiste` del elemento NO cuenta; si nace quieto, `persiste` + `permanencia`.
	var viaja: bool = h.viaja
	_t_viaje = float(eventos.back()["t"]) if (viaja and not eventos.is_empty()) else 0.0
	var vida_total: float = (_t_viaje if viaja else h.persiste) + h.permanencia
	var volumen: Dictionary = {"x": g["x"], "y": g["y"], "z": g["z"], "celdas": todas, "niveles": niveles,
		"persiste": data.persiste, "suelo": suelo, "eventos": eventos_vfx, "t_caida": t_caida,
		"viaja": viaja, "velocidad": _velocidad_viaje(), "permanencia": h.permanencia, "vida_total": vida_total,
		"elevacion": h.elevacion, "separacion": h.separacion, "dispersion": h.dispersion, "gravedad": h.gravedad}
	if h.retorna and viaja:
		volumen["retorna"] = true                                              # 3/11 (R2): la ruta de `eventos` incluye la VUELTA (cada evento dice si es de vuelta); la clave solo sale si pasa
	# 3/11 (R4/R5): lo que el dibujo necesita del volumen que crece en altura o estalla (solo datos: la lógica ya lo decide aquí).
	var p0: Vector2 = (eventos[0]["pos"] as Vector2) if not eventos.is_empty() else Vector2(origen.x, origen.z)
	_centro_volumen = Vector3(p0.x, suelo + 0.3, p0.y)
	if h.columna and not viaja:
		var celdas_col: Dictionary = {}
		for c in todas:
			celdas_col[c] = true
		columna = {"celdas": celdas_col, "y1": float(g["y"]), "nace": h.escala_nace, "t0": h.retardo, "t": tiempo_crecimiento,
			"vida": h.retardo + maxf(maxf(tiempo_crecimiento, h.persiste + h.permanencia), COLUMNA_VIDA_MIN_S), "suelo": suelo}
		volumen["columna"] = {"y1": float(g["y"]), "nace": h.escala_nace, "t0": h.retardo, "t": tiempo_crecimiento}
		if not seco:
			_despues(float(columna["vida"]), func() -> void: pass)         # el hechizo vive mientras el pilar alza lo que tiene dentro (si no, se borraba al acabar de echar el agua)
	if h.estalla and h.profundidad == 0:
		volumen["estalla"] = {"t": h.retardo + _t_estallido(), "radio": h.radio_estallido}
	if not seco:
		lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), origen)
		lanz.hechizo_v2.emit(estado, elemento, volumen, origen, dir, props)
	else:
		# 28/10 (apuntado): lo que se anunciaría al dibujo, para el FANTASMA del indicador (`Apuntado3D`); no cambia lo que hace
		if not prevision.has("volumenes"):
			prevision["volumenes"] = []
		(prevision["volumenes"] as Array).append({"estado": estado, "elemento": elemento, "volumen": volumen, "origen": origen, "dir": dir, "props": props})
	var copias: float = float(props.get("copias", 1.0))
	var solidez: float = float(props.get("solidez", 0.0))
	var refleja: bool = float(props.get("rebotes", 0.0)) > 0.0 and float(props.get("viaja", 0.0)) <= 0.0
	var cuenta: int = 0
	var tocados: Dictionary = {}                       # a quién le llegó ya el golpe entero en ESTE hechizo (instance_id -> true)
	var tocados_vuelta: Dictionary = {}                # R2: el tramo de VUELTA es un tramo nuevo: puede volver a golpear a todos (como el proyectil que vuelve, `_fin_de_ida`)
	var ocupacion_s: float = (2.0 * float(g["z"]) + 1.0) / maxf(_velocidad_viaje(), 0.001)    # R1: lo que tarda el volumen en pasar por encima de una casilla (su fondo + una casilla)
	for ev in eventos:
		var celdas_ev: Array = ev["celdas"]
		var dir_ev: Vector2 = ev["dir"]
		var dir3: Vector3 = dir if dir_ev.is_equal_approx(d2) else Vector3(dir_ev.x, 0.0, dir_ev.y)
		var pos: Vector2 = ev["pos"]
		var vuelta: bool = bool(ev.get("vuelta", false))
		var vida: float = -1.0                             # -1 = sin vida declarada: cada materia usa la suya de siempre
		if viaja:
			vida = maxf(_t_viaje - float(ev["t"]) + h.permanencia, h.intervalo)
			if ev.has("ocupa"):
				# R1: la materia de un volumen que VIAJA y es sólido (muro) vive lo que el volumen tarda en pasar por la casilla (más la `permanencia` si es el último paso): el muro lleva su fuego o su agua, no los siembra
				vida = maxf(ocupacion_s + (h.permanencia if float(ev["t"]) >= float(ev["fin"]) - 0.001 else 0.0), h.intervalo)
		elif vida_total > 0.0:
			vida = vida_total
		var ctx: Dictionary = {"data": data, "elemento": elemento, "g": g, "celdas": celdas_ev, "niveles": niveles, "vida": vida, "suelo_muro": suelo,
			"origen": origen if pos.is_equal_approx(Vector2(origen.x, origen.z)) else Vector3(pos.x, origen.y, pos.y),
			"dir": dir3, "estado": estado, "fraccion": copias * float(celdas_ev.size()) / float(maxi(todas.size(), 1)),
			"tocados": tocados_vuelta if vuelta else tocados, "golpes": ev.get("golpes", [])}
		if ev.has("ocupa"):                                 # R1: el volumen que viaja lleva su solidez consigo (`_solidez_sigue`)
			ctx["sigue"] = true
			ctx["ocupa"] = ev["ocupa"]
			ctx["copia"] = int(ev.get("copia", 0))
			ctx["t_ev"] = float(ev["t"])
			ctx["fin"] = float(ev["fin"])
			var mv: Vector2 = ev.get("mueve", dir_ev)
			ctx["mueve"] = Vector3(mv.x, 0.0, mv.y)
		if vuelta:
			ctx["vuelta"] = true                            # R2: en la vuelta solo golpea y mueve la solidez; la materia ya se echó en la ida
		var t: float = float(ev["t"])
		if t <= 0.001 or seco:           # en seco no se espera: todas las tandas, de golpe (lo que ocupará el hechizo en total)
			cuenta += _vivir(ctx, solidez, refleja)
		else:
			if not vuelta:
				cuenta += celdas_ev.size()
			_despues(t, func() -> void: _vivir(ctx, solidez, refleja))
	return cuenta


## RAYO («haz», 21/10, decisión de Pablo): ᛁ `linea` + elemento. Un haz recto de la mano hacia `dir`, de `Hechizo.alcance_haz` m, que se PARA en casillas sólidas y barreras (el mismo `trazar` que el
## desplazamiento) y aplica el golpe del elemento a TODO el recorrido a la vez: cada casilla recibe su estado de suelo (mojado, quemado, helado…) y cada enemigo o reactivo que cruza, el golpe UNA vez
## (un haz perfora: no se detiene en el primero). No deja bloques, agua en la simulación ni zonas: el muro es de `barrera`. El dibujo (VfxElemento3D) llega por `hechizo_v2` con `volumen["haz"]`
## ({desde: la mano, hasta: la punta a ras de suelo, ancho en u, alcance, largo}). Devuelve las casillas que recorre (mínimo 1: un haz contra una pared pegada también se dispara).
func _materializar_haz(origen: Vector3, dir: Vector3) -> int:
	var d2 := Vector2(dir.x, dir.z)
	if d2.length() < 0.001:
		d2 = Vector2.RIGHT
	d2 = d2.normalized()
	var paso_sostenido: bool = not _haz_estado.is_empty()        # 10/12: un paso del haz sostenido (ver `crear`)
	# 28/12 (`Hechizo.HAZ_REBOTA`): cada tramo es un haz normal (`_tramo_haz`); aquí solo se encadenan y se junta lo que cada uno toca. Sin rebotes, un solo tramo.
	var rebotes: int = mini(h.rebotes, HAZ_REBOTES_MAX) if Hechizo.HAZ_REBOTA else 0
	var tocados: Dictionary = (_haz_estado["tocados"] as Dictionary) if paso_sostenido else {}       # 10/12: en un paso sostenido, lo ya golpeado no se vuelve a golpear
	var comun: Dictionary = {
		"c0": Terreno3D.celda_de(origen), "rebotes": rebotes, "tocados": tocados,
		"antes": tocados.duplicate(),                             # quién había cobrado ya ANTES de este trazo entero (`_apuntar_enemigos_en_haz`)
		"celdas_hechas": (_haz_estado["celdas"] as Dictionary) if paso_sostenido else {},
		"celdas": [], "golpes": [], "tapados": {}, "dirs": {}, "hundidas": [], "largo_cas": 0.0, "camino": PackedVector3Array(), "vida": 0.0,
	}
	var desde: Vector3 = origen
	var rumbo: Vector2 = d2
	var senal: Vector3 = dir                                      # la dirección que viaja en `hechizo_v2`: la de quien lanza en el primer tramo
	for n in range(rebotes + 1):
		var choque: Dictionary = _tramo_haz(comun, desde, senal, rumbo, n, n < rebotes)
		if choque.is_empty():
			break
		if seco:
			prevision["rebotes"] = int(prevision.get("rebotes", 0)) + 1
		var p: Vector2 = (choque["punto"] as Vector2) + (choque["normal"] as Vector2) * HAZ_REBOTE_SEPARA_U
		desde = Vector3(p.x, origen.y, p.y)
		rumbo = choque["dir"]
		senal = Vector3(rumbo.x, 0.0, rumbo.y)
	golpes_camino = comun["golpes"]
	_celdas_volumen = comun["celdas"]
	var vida_vfx: float = float(comun["vida"])
	if not seco and not paso_sostenido and estado == "liquido" and not (comun["hundidas"] as Array).is_empty():
		echar_en_pozo(comun["hundidas"], _agua_por_tinta())       # 23/12: el haz suelto también deja agua en el pozo que cruza (sostenido, sigue echando `HAZ_AGUA_U3_S`: `Lanzador3D._llenar_con_haz`)
	if rebotes > 0:
		dirs_haz = comun["dirs"]
		if paso_sostenido:
			var dirs_antes: Dictionary = _haz_estado.get("dirs", {})
			dirs_antes.merge(comun["dirs"], true)
			_haz_estado["dirs"] = dirs_antes
	haz_resultado = {"tocados": tocados, "celdas": comun["celdas_hechas"], "largo_cas": float(comun["largo_cas"]), "tapados": comun["tapados"]}
	if rebotes > 0:
		haz_resultado["dirs"] = dirs_haz
	if is_inside_tree() and not seco:
		if not paso_sostenido:
			SonidoPersistencia3D.temporal(self, elemento, origen, vida_vfx, linaje)
		_despues(vida_vfx, func() -> void: pass)         # el HechizoVivo vive lo que se ve el haz: el dibujo cuelga de él y, si se va antes, se apaga a los 0,5 s (VfxElemento3D._soltar)
	return maxi((comun["celdas"] as Array).size(), 1)


## UN TRAMO del haz: de `origen` hacia `d2`, con su alcance entero (`Hechizo.alcance_haz`). Golpea, marca y dibuja lo suyo, y apunta en `comun` lo que se junta entre tramos.
## `num` = qué tramo es (0 = el que sale de la mano). `puede_rebotar`: quedan rebotes. Devuelve {} si el haz acaba aquí, o cómo se dobla: {punto, normal, dir} (en planta).
func _tramo_haz(comun: Dictionary, origen: Vector3, dir: Vector3, d2: Vector2, num: int, puede_rebotar: bool) -> Dictionary:
	var o2 := Vector2(origen.x, origen.z)
	var cas: float = Terreno3D.casilla
	var paso_sostenido: bool = not _haz_estado.is_empty()
	var ultimo_inicio: Vector2 = o2                  # desde dónde se trazó el último segmento y contra qué casilla sólida acabó (SIN_TRAMO: contra ninguna)
	var ultima_pared: Vector2i = SIN_TRAMO
	# 30/10 (playtest de Pablo: ᚦ «tiene que tener efecto en el punto de impacto»): sin flecha, `perfora` deja ATRAVESAR hasta `perfora` casillas sólidas o barreras: el haz sigue detrás de ellas
	# con el alcance que le queda en vez de pararse en la primera. Cada tramo libre es un segmento; las casillas atravesadas no entran en el recorrido (siguen sin quemarse).
	var segmentos: Array = []
	var golpes_total: Array = []
	var topes: Array = []                          # 9/11 (solo VFX): dónde se paró el haz contra algo (muro, bloque, barrera) en cada tramo; el final del alcance contra el suelo no cuenta
	var inicio_s: Vector2 = o2
	var restante_cas: float = h.alcance_haz
	var atravesadas: int = 0
	var fin2: Vector2 = o2
	var cruza_lava: bool = lanz != null and lanz.is_inside_tree() and (Materia.enfria(Materia.de(h)) or Materia.moja(Materia.de(h)))
	var lavas_cruzadas: int = 0
	var matas_cruzadas: int = 0
	var celdas_matas: Array = []                   # 10/12: las casillas de seto que el haz de fuego cruza (para que reciban el golpe)
	var cruza_matas: bool = HAZ_FUEGO_ATRAVIESA_MATAS and HAZ_MATAS_ELEMENTOS.has(elemento) and lanz != null and lanz.is_inside_tree()
	while true:
		var pedido_m: float = restante_cas * cas
		var tramo: Array = camino(inicio_s, d2, restante_cas, 0, true)
		fin2 = (tramo.back()["p"] as Vector2) if not tramo.is_empty() else inicio_s
		ultimo_inicio = inicio_s
		ultima_pared = _celda_tope
		if inicio_s.distance_to(fin2) < pedido_m - cas * HAZ_TOPE_MARGEN_U:
			topes.append(fin2)
		segmentos.append([inicio_s, fin2])
		golpes_total.append_array(golpes_camino)
		restante_cas -= inicio_s.distance_to(fin2) / cas
		# 8/12/2026 (lámina «El camino de basalto»): el haz de AGUA (o hielo) no se para ante la lava: la enfría a su paso y sigue por encima (ver `_haz_cruza_lava`). No gasta `perfora`.
		if cruza_lava and restante_cas >= 0.05 and lavas_cruzadas < HAZ_LAVA_PASOS_MAX:
			var sal_lava: Variant = _haz_cruza_lava(fin2, d2, restante_cas * cas)
			if sal_lava != null:
				lavas_cruzadas += 1
				segmentos.append([fin2, sal_lava as Vector2])
				restante_cas -= fin2.distance_to(sal_lava as Vector2) / cas
				inicio_s = sal_lava as Vector2
				fin2 = inicio_s
				ultima_pared = SIN_TRAMO
				continue
		if cruza_matas and restante_cas >= 0.05 and matas_cruzadas < HAZ_MATAS_PASOS_MAX:
			var por_matas: Dictionary = _haz_cruza_matas(fin2, d2, restante_cas * cas)
			if not por_matas.is_empty():
				matas_cruzadas += 1
				celdas_matas.append_array(por_matas["celdas"] as Array)
				segmentos.append([fin2, por_matas["salida"] as Vector2])
				restante_cas -= fin2.distance_to(por_matas["salida"] as Vector2) / cas
				inicio_s = por_matas["salida"]
				fin2 = inicio_s
				ultima_pared = SIN_TRAMO
				if restante_cas < 0.05:
					break                                   # sin alcance para otro tramo (`camino` no traza menos de ~0,05 casillas)
				continue
		if atravesadas >= h.perfora or restante_cas < 0.05:
			break
		var salto: Dictionary = _haz_salto_obstaculo(fin2, d2, restante_cas * cas)
		if salto.is_empty() or atravesadas + int(salto["n"]) > h.perfora:
			break                                       # no hay obstáculo delante (acabó el alcance) o es más grueso de lo que perfora: se para como siempre
		atravesadas += int(salto["n"])
		restante_cas -= fin2.distance_to(salto["salida"] as Vector2) / cas
		inicio_s = salto["salida"]
		fin2 = inicio_s
	if cruza_lava:
		# La lava ya se ha enfriado casilla a casilla al cruzarla: su Area (dentro de la casilla bloqueada) NO recibe además el golpe del recorrido, que enfriaría de más (la lava más cercana a la 1ª casilla).
		golpes_total = golpes_total.filter(func(gp: Dictionary) -> bool: return not (is_instance_valid(gp["obj"]) and gp["obj"] is Lava3D))
	# Las casillas del recorrido: la recta de la mano al final muestreada a un cuarto de casilla (una diagonal no se salta ninguna), sin la del lanzador ni las sólidas.
	var c0: Vector2i = comun["c0"]                          # la casilla de quien lanza (no la del tramo): la vuelta de un rebote tampoco la marca
	var c_ini: Vector2i = Terreno3D.celda_de(origen)
	var celdas: Array = _haz_celdas(segmentos, c0)
	for cm in celdas_matas:
		if not celdas.has(cm):
			celdas.append(cm)                           # 10/12: el seto cruzado recibe el golpe de fuego por el camino de siempre (`_contacto`)
	# 21/11: los haces que no atraviesan enemigos se cortan en el primero (ver HAZ_CORTA_EN_ENEMIGO): se recorta el trazo, las casillas, los golpes y los topes a su cara, y el resto de enemigos se da por tocado.
	var ya_tocados: Dictionary = comun["tocados"]       # de todo el haz: ningún tramo vuelve a golpear lo que ya golpeó otro
	var marcados_corte: Array = []                 # 10/12: los que el corte da por «tocados» sin haberlos golpeado: no cuentan como golpeados para el paso siguiente
	# 27/12 (`HAZ_CORTO`): solo en un paso sostenido se apunta quién sigue dentro. La foto es de ANTES de este paso: el que entra ahora cobra el golpe entero y los pulsos desde el siguiente.
	var apuntar_dentro: bool = paso_sostenido and not seco and h.es_haz_corto() and lanz != null and lanz.is_inside_tree()
	var golpeados_antes: Dictionary = comun["antes"]
	var primero: Node3D = null                     # el único enemigo que alcanza un haz que se corta
	var cortes: Array = []
	var objetivo_corte: Node3D
	var suelo: float = Terreno3D.y_pies(c_ini) if Terreno3D.en_mapa(c_ini) else origen.y
	var d3 := Vector3(d2.x, 0.0, d2.y)
	var en_bosque: bool = is_instance_valid(Terreno3D.mundo_s) and Terreno3D.mundo_s.get("estilo") == "bosque"
	# Las casillas y el barrido dan candidatos. Resolver una sola vez por
	# paso antes del corte, del daño por casilla y de los efectos.
	var impactos := {}
	var omitidos := {}
	if en_bosque and lanz != null and lanz.is_inside_tree():
		var inicio := Vector3(o2.x, suelo + (h.altura_salida + h.elevacion) * cas, o2.y)
		var radio := Hechizo.HAZ_ANCHO * cas * 0.5 * HazGas.escala_de(h)
		var longitud := o2.distance_to(fin2)
		if elemento == "tierra":
			# Las púas nacen del suelo y ocupan su altura, no la de la mano.
			radio = TierraToy.REF_HAZ.y * 0.5
			inicio.y = suelo + radio
		var zona_haz := {}
		for cel in celdas:
			zona_haz[cel] = true
		var candidatos := nodos_en(lanz, "combate3d", zona_haz)
		for gp in golpes_total:
			if is_instance_valid(gp.obj) and gp.obj is Combate3D and not candidatos.has(gp.obj):
				candidatos.append(gp.obj)
		for ob in candidatos:
			if not ob is Combate3D or not is_instance_valid(ob.pj) or ob.pj.id == "":
				continue
			var id: int = ob.get_instance_id()
			var choque := _interseccion_haz(ob, inicio, d3, longitud, radio)
			if choque.is_empty():
				omitidos[id] = true
			else:
				impactos[id] = choque
		if not omitidos.is_empty():
			golpes_total = golpes_total.filter(func(gp: Dictionary) -> bool: return is_instance_valid(gp.obj) and not omitidos.has(gp.obj.get_instance_id()))
	if HAZ_CORTA_EN_ENEMIGO and not HAZ_ATRAVIESA_ENEMIGOS.has(elemento) and lanz != null and lanz.is_inside_tree():
		var pe: Dictionary = _haz_primer_enemigo(celdas, golpes_total, o2, d2, impactos, omitidos)
		if not pe.is_empty():
			primero = pe["obj"]
			var corte_m: float = maxf(float(pe["d"]), HAZ_CORTE_MIN_U)
			if corte_m < o2.distance_to(fin2):
				segmentos = _haz_recortar(segmentos, o2, d2, corte_m)
				fin2 = o2 + d2 * corte_m
				topes = topes.filter(func(t: Vector2) -> bool: return (t - o2).dot(d2) < corte_m)
				golpes_total = golpes_total.filter(func(gp: Dictionary) -> bool:
					var ob: Node = gp["obj"] as Node
					if ob == null or not is_instance_valid(ob):
						return false
					if ob.is_in_group("combate3d"):
						return ob == pe["obj"]
					return ((gp["punto"] as Vector3) - Vector3(o2.x, (gp["punto"] as Vector3).y, o2.y)).dot(Vector3(d2.x, 0.0, d2.y)) <= corte_m + HAZ_CORTE_COLA_U)
				celdas = _haz_celdas(segmentos, c0)
				for cm in celdas_matas:
					if not celdas.has(cm):
						celdas.append(cm)
				var ce: Vector2i = Terreno3D.celda_de((pe["obj"] as Node3D).global_position)
				if ce != c0 and not celdas.has(ce) and Lanzador3D.en_mapa(ce) and not Lanzador3D.celda_solida(ce, 0):
					celdas.append(ce)                       # el suelo bajo el enemigo golpeado también recibe el estado
				for n in lanz.get_tree().get_nodes_in_group("combate3d"):       # 28/11: `lanz`, no `self`: en la previsión (seco) este HechizoVivo no está en el árbol y `get_tree()` era null (error y sin cinta al apuntar un haz con un enemigo delante)
					if n != pe["obj"] and not ya_tocados.has(n.get_instance_id()):
						ya_tocados[n.get_instance_id()] = true
						marcados_corte.append(n.get_instance_id())
				objetivo_corte = pe.obj
				cortes.append(Vector2(fin2.x, fin2.y))
	# 27/12 (`HAZ_CORTA_EN_ESCUDO`): lo que queda detrás del escudo va a `omitidos` (ni golpe, ni pulsos, ni calor), sin marcarlo como tocado: si el escudo cae, lo puede recibir.
	var escudado: Node3D = null
	var tapados: Dictionary = {}                   # id → true: los enemigos que este trazo tiene detrás de un escudo
	var corte_escudo_m: float = INF
	if HAZ_CORTA_EN_ESCUDO and HAZ_ATRAVIESA_ENEMIGOS.has(elemento) and lanz != null and lanz.is_inside_tree():
		var con_escudo: Dictionary = _haz_primer_enemigo(celdas, golpes_total, o2, d2, impactos, omitidos, d3)
		if not con_escudo.is_empty():
			escudado = con_escudo["obj"]
			var fondo: float = (Vector2(escudado.global_position.x, escudado.global_position.z) - o2).dot(d2)
			for n in lanz.get_tree().get_nodes_in_group("combate3d"):
				if n != escudado and (Vector2((n as Node3D).global_position.x, (n as Node3D).global_position.z) - o2).dot(d2) > fondo + 0.01:
					omitidos[n.get_instance_id()] = true
					tapados[n.get_instance_id()] = true
			var corte_m: float = maxf(float(con_escudo["d"]), HAZ_CORTE_MIN_U)
			var acorta: bool = corte_m < o2.distance_to(fin2)     # false: el trazo ya acababa antes de la cara del escudo
			golpes_total = golpes_total.filter(func(gp: Dictionary) -> bool:
				if not is_instance_valid(gp["obj"]):
					return false
				var ob: Node = gp["obj"] as Node
				if ob is Escudo3D.ChoqueEscudo:
					ob = (ob as Escudo3D.ChoqueEscudo).escudo.combate
				if ob.is_in_group("combate3d"):
					return not tapados.has(ob.get_instance_id())
				return not acorta or (Vector2((gp["punto"] as Vector3).x, (gp["punto"] as Vector3).z) - o2).dot(d2) <= corte_m + HAZ_CORTE_COLA_U)
			if acorta:
				corte_escudo_m = corte_m
				segmentos = _haz_recortar(segmentos, o2, d2, corte_m)
				fin2 = o2 + d2 * corte_m
				topes = topes.filter(func(t: Vector2) -> bool: return (t - o2).dot(d2) < corte_m)
				celdas_matas = celdas_matas.filter(func(c: Vector2i) -> bool:
					var centro: Vector3 = Lanzador3D.centro_de(c, 0.0)
					return (Vector2(centro.x, centro.z) - o2).dot(d2) <= corte_m)
				celdas = _haz_celdas(segmentos, c0)
				for cm in celdas_matas:
					if not celdas.has(cm):
						celdas.append(cm)
				var bajo: Vector2i = Terreno3D.celda_de(escudado.global_position)
				if bajo != c0 and not celdas.has(bajo) and Lanzador3D.en_mapa(bajo) and not Lanzador3D.celda_solida(bajo, 0):
					celdas.append(bajo)                     # como en el corte de siempre: el que para el haz recibe el golpe en su casilla
				cortes.append(fin2)
	golpes_camino = golpes_total
	var largo: float = o2.distance_to(fin2)
	if apuntar_dentro:
		_apuntar_enemigos_en_haz(celdas, golpes_total, omitidos, primero, golpeados_antes)
	# 28/12 (rebote): solo si lo para algo sólido que no reacciona. Ni un enemigo, ni un escudo, ni el aire.
	var rebote: Dictionary = {}
	if puede_rebotar and primero == null and corte_escudo_m == INF:
		rebote = _haz_rebote(ultimo_inicio, d2, fin2, ultima_pared, golpes_total)
	var mano := Vector3(o2.x, suelo + (h.altura_salida + h.elevacion) * cas, o2.y)                # de donde sale: la altura de la mano de una flecha, un poco por delante
	if num == 0:
		mano += d3 * minf(HAZ_BOCA_U, maxf(0.0, largo - HAZ_CORTE_MIN_U))                        # los tramos doblados salen de la pared, no de la mano
	# 13/12/2026 (solo el dibujo): si el haz se paró contra la casilla de un objeto de forma conocida, se VE llegar hasta su modelo (el recorrido, las casillas y los golpes no cambian).
	var bosque: Dictionary = {}
	var fin_vis: Vector2 = fin2
	# El ajuste de la última casilla de suelo puede acortar un trazo que
	# agotó su alcance sin tocar nada. No lanzar un impacto sobre el río.
	if rebote.is_empty() and en_bosque and _trazo_completo and _celda_tope == SIN_TRAMO and cortes.is_empty() and not topes.is_empty() and (topes.back() as Vector2).is_equal_approx(fin2):
		topes.pop_back()
		fin_vis = o2 + d2 * h.alcance_haz * cas
	# El fuego atraviesa el seto. Sus entradas intermedias no son paredes
	# para el gas cuando hay una pieza sólida inmediatamente detrás.
	if en_bosque and AFINAR_IMPACTO and CHOQUE_POR_FORMA and cortes.is_empty() and not celdas_matas.is_empty() and h.perfora == 0 and _celda_tope != SIN_TRAMO and not celdas_matas.has(_celda_tope):
		topes = [fin2]
	if rebote.is_empty() and AFINAR_IMPACTO and cortes.is_empty() and not topes.is_empty() and (topes.back() as Vector2).distance_to(fin2) < 0.01:
		if CHOQUE_POR_FORMA and _celda_tope != SIN_TRAMO and not celda_cierra_paso(_celda_tope):
			bosque = FormasHechizo.contacto_bosque(_celda_tope, Vector3(fin2.x, mano.y, fin2.y), d3, h.alcance_haz * cas - largo)
		if bosque.is_empty() and CHOQUE_POR_FORMA and _celda_tope != SIN_TRAMO:
			var borde := Vector3(fin2.x, mano.y, fin2.y)
			bosque = FormasHechizo.contacto_objeto(_celda_tope, mano, d3, borde, h.alcance_haz * cas - (mano - Vector3(o2.x, mano.y, o2.y)).length(), golpes_total)
		if bosque.is_empty():
			fin_vis = _haz_fin_visual(fin2, d2)
		else:
			# La chispa toca la malla, el eje no gira ni cambia los golpes.
			fin_vis = o2 + d2 * (Vector2(bosque.punto.x, bosque.punto.z) - o2).dot(d2)
		if not bosque.is_empty() and bosque.normal == Vector3.ZERO:
			topes.pop_back()
		else:
			topes[topes.size() - 1] = fin_vis
	var punta := Vector3(fin_vis.x, suelo + HAZ_PUNTA_Y_U, fin_vis.y)                                                    # y acaba a ras del suelo, como el lanzallamas de siempre
	if not rebote.is_empty():
		# El tramo que se dobla acaba en la cara, a la altura de la mano: de ahí sale el siguiente.
		var en_cara: Vector2 = rebote["punto"]
		punta = Vector3(en_cara.x, mano.y, en_cara.y)
		fin_vis = en_cara
		if not topes.is_empty() and (topes.back() as Vector2).distance_to(fin2) < 0.01:
			topes.pop_back()
		topes.append(en_cara)
	var vida_vfx: float = float(_haz_estado["vida"]) if paso_sostenido else Hechizo.HAZ_DURA_S + h.permanencia       # 10/12: un paso intermedio del haz sostenido se ve poco (el siguiente lo sustituye)
	comun["vida"] = vida_vfx
	if seco:
		var cam: PackedVector3Array = comun["camino"]
		if num == 0:
			cam.append(mano)
		cam.append(punta)
		comun["camino"] = cam
		prevision["haz"] = cam       # 28/10 (apuntado): por dónde va el haz, para dibujarlo; no cambia lo que hace
	var volumen: Dictionary = {"x": g["x"], "y": g["y"], "z": g["z"], "celdas": celdas, "niveles": 1, "persiste": 0.0, "suelo": suelo,
		"eventos": [{"t": 0.0, "pos": o2, "dir": d2}], "t_caida": 0.0, "viaja": false, "velocidad": 0.0, "permanencia": h.permanencia, "vida_total": vida_vfx,
		"elevacion": h.elevacion, "separacion": h.separacion, "dispersion": h.dispersion, "gravedad": h.gravedad,
		"haz": {"desde": mano, "hasta": punta, "ancho": Hechizo.HAZ_ANCHO * cas, "alcance": h.alcance_haz, "largo": o2.distance_to(fin_vis),
			"choques": _haz_choques(topes, golpes_total, o2, d2, mano.y, cortes, escudado)}}
	if int(comun["rebotes"]) > 0:
		volumen["haz"]["tramo"] = num                    # el dibujo no repite en la mano lo de los tramos 1 y siguientes
	if not rebote.is_empty():
		var normal_cara := Vector3((rebote["normal"] as Vector2).x, 0.0, (rebote["normal"] as Vector2).y)
		for ch in volumen.haz.choques:
			if ch.tipo == "muro" and Vector2(ch.punto.x, ch.punto.z).distance_to(rebote["punto"]) < 0.01:
				ch.normal = normal_cara
	if not bosque.is_empty():
		var hz: Dictionary = volumen.haz
		for cm in celdas_matas:
			bosque.celdas[cm] = true
		hz["bosque"] = bosque
		for ch in hz.choques:
			if ch.tipo == "muro" and ch.punto.is_equal_approx(Vector3(fin_vis.x, mano.y, fin_vis.y)):
				ch.punto = bosque.punto
				ch.normal = bosque.normal
	# Los impactos visuales usan el cuerpo elegido por la lógica. Las casillas,
	# los eventos y los puntos de daño permanecen intactos.
	var contactos: Dictionary = {}
	if en_bosque and lanz != null and lanz.is_inside_tree():
		var hz: Dictionary = volumen.haz
		if not omitidos.is_empty():
			hz["omitidos"] = omitidos
		if objetivo_corte != null:
			for ch in hz.choques:
				if ch.get("corte", false):
					if impactos.has(objetivo_corte.get_instance_id()):
						ch.merge(impactos[objetivo_corte.get_instance_id()], true)
					else:
						_ajustar_contacto_haz(ch, objetivo_corte, mano, d3)
					contactos[objetivo_corte.get_instance_id()] = ch.punto
		else:
			var zona := {}
			for cel in celdas:
				zona[cel] = true
			var cuerpos := nodos_en(lanz, "combate3d", zona)
			for gp in golpes_total:
				var ob: Node = gp.obj
				if is_instance_valid(ob) and ob.is_in_group("combate3d") and not fuera_de_juego(ob) and not cuerpos.has(ob):
					cuerpos.append(ob)
			var lista: Array = []
			for ob in cuerpos:
				if omitidos.has(ob.get_instance_id()):
					continue
				var ch := {"tipo": "enemigo"}
				if ob == escudado and not cortes.is_empty():
					# 27/12: su contacto es la cara del escudo, no la cápsula (que queda detrás)
					ch.merge({"punto": Vector3(fin2.x, mano.y, fin2.y), "normal": -d3, "cuerpo_id": ob.get_instance_id()})
				elif impactos.has(ob.get_instance_id()):
					ch.merge(impactos[ob.get_instance_id()], true)
				else:
					_ajustar_contacto_haz(ch, ob, mano, d3)
				if ch.has("punto"):
					contactos[ob.get_instance_id()] = ch.punto
					lista.append(ch)
			if not lista.is_empty():
				lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.punto - mano).dot(d3) < (b.punto - mano).dot(d3))
				if elemento == "agua" and not ya_tocados.has(lista.front().cuerpo_id):
					hz["roce"] = lista.front()
				elif elemento == "fuego":
					hz["brasas"] = lista.filter(func(ch: Dictionary) -> bool: return not ya_tocados.has(ch.cuerpo_id)).slice(0, HAZ_MAX_CHOQUES_VFX)
				hz.choques = hz.choques.filter(func(ch: Dictionary) -> bool: return ch.tipo != "enemigo")
				for ch in lista:
					if escudado != null and not cortes.is_empty() and ch.cuerpo_id == escudado.get_instance_id():
						continue                          # ya lo es el choque del corte
					if hz.choques.size() < HAZ_MAX_CHOQUES_VFX:
						hz.choques.append(ch)
	if seco and num == 0:
		prevision["haz_vfx"] = volumen.haz
	if not seco:
		if not paso_sostenido and num == 0:
			lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), origen)
		lanz.hechizo_v2.emit(estado, elemento, volumen, origen, dir, g["props"])
	var celdas_hechas: Dictionary = comun["celdas_hechas"]
	var celdas_nuevas: Array = celdas.filter(func(c: Variant) -> bool: return not celdas_hechas.has(c))      # 10/12: la marca de suelo (quemado, mojado…) solo en las casillas que el paso gana
	var ctx: Dictionary = {"data": data, "elemento": elemento, "g": g, "celdas": celdas, "celdas_nuevas": celdas_nuevas, "niveles": 1, "vida": vida_vfx, "origen": origen, "dir": d3, "estado": estado,
		"fraccion": 1.0, "tocados": ya_tocados, "contactos_haz": contactos, "omitidos_haz": omitidos, "golpes": golpes_camino.duplicate()}
	_golpes_del_camino(ctx)
	if not seco and lanz != null and lanz.is_inside_tree():
		_haz_antorchas_pared(ctx)
	_materia_haz(ctx)
	if not seco and not paso_sostenido and estado == "liquido":
		for c in celdas:                                     # lo hundido que cruza el haz (todos sus tramos) se echa de una vez al final (`_materializar_haz`)
			if Terreno3D.es_hueco_cauce(c as Vector2i) and not (comun["hundidas"] as Array).has(c):
				(comun["hundidas"] as Array).append(c)
	if not seco and elemento == "tierra" and lanz != null:
		lanz.anotar_puas_tierra(celdas, vida_vfx)       # 6/12 (Pablo: «sí, que pese»): mientras las púas están fuera, pesan en las casillas que recorren (placa de peso)
		_haz_empuja_rocas(c_ini, d2, o2, corte_escudo_m)
	for id_marcado in marcados_corte:
		ya_tocados.erase(id_marcado)                    # 10/12: lo que el corte solo dio por tocado sigue pudiendo recibir el golpe si el haz llega a él más adelante
	for c in celdas:
		celdas_hechas[c] = true
		if not (comun["celdas"] as Array).has(c):
			(comun["celdas"] as Array).append(c)
	(comun["golpes"] as Array).append_array(golpes_total)
	(comun["tapados"] as Dictionary).merge(tapados)
	comun["largo_cas"] = float(comun["largo_cas"]) + largo / cas
	if int(comun["rebotes"]) > 0 and lanz != null and lanz.is_inside_tree():
		# Hacia dónde iba el tramo que tocó a cada enemigo: el haz mantenido lo empuja y lo daña en esa dirección (manda el primer tramo que lo toca).
		var zona: Dictionary = {}
		for c in celdas:
			zona[c] = true
		var tocadas: Array = nodos_en(lanz, "combate3d", zona)
		for gp in golpes_total:
			if is_instance_valid(gp["obj"]) and (gp["obj"] as Node).is_in_group("combate3d"):
				tocadas.append(gp["obj"])
		for ob in tocadas:
			if not omitidos.has(ob.get_instance_id()) and not (comun["dirs"] as Dictionary).has(ob.get_instance_id()):
				(comun["dirs"] as Dictionary)[ob.get_instance_id()] = d3
	return rebote


const HAZ_REBOTES_MAX: int = 3                 ## tramos de más como mucho (con `Hechizo.HAZ_REBOTA`)
const HAZ_REBOTE_SEPARA_U: float = 0.05        ## a cuánto de la cara arranca el tramo doblado
const HAZ_REBOTE_ESQUINA_CAS: float = 0.12     ## a menos de esto (en casillas) de una pared perpendicular, es un rincón: el haz vuelve por donde vino

## 28/12: cómo se dobla un tramo que se paró contra la casilla sólida `pared` (SIN_TRAMO: contra ninguna), trazado desde `inicio` en la dirección `d` y acabado en `fin`. Como un espejo: la cara
## golpeada da la normal y solo se invierte esa componente; en un rincón interior, las dos. Devuelve {} si no rebota (al aire, o lo que hay en la pared recibe el golpe), o {punto, normal, dir} en planta.
func _haz_rebote(inicio: Vector2, d: Vector2, fin: Vector2, pared: Vector2i, golpes: Array) -> Dictionary:
	var cas: float = Terreno3D.casilla
	if pared == SIN_TRAMO:
		# Una barrera de solidez no tiene caras: devuelve el haz por donde vino, como a la flecha.
		var q: Vector2 = fin + d * 0.06
		if lanz == null or lanz.mundo == null or not lanz._barrera_en(Vector3(q.x, Terreno3D.y_pies(Terreno3D.celda_de(Vector3(q.x, 0.0, q.y))), q.y), 0):
			return {}
		return {"punto": fin, "normal": -d, "dir": -d}
	var centro3: Vector3 = Terreno3D.centro_de(pared, 0.0)
	var centro := Vector2(centro3.x, centro3.z)
	var sx: int = 0 if absf(d.x) < 0.0001 else (1 if d.x > 0.0 else -1)
	var sz: int = 0 if absf(d.y) < 0.0001 else (1 if d.y > 0.0 else -1)
	var tx: float = -INF if sx == 0 else (centro.x - float(sx) * cas * 0.5 - inicio.x) / d.x
	var tz: float = -INF if sz == 0 else (centro.y - float(sz) * cas * 0.5 - inicio.y) / d.y
	var en_x: bool = tx >= tz                      # la cara por la que ENTRA es la del plano que cruza en último lugar
	# En diagonal exacta a un rincón el trazo da en la casilla de la esquina, con pared a los dos lados: también vuelve por donde vino.
	var rincon: bool = sx != 0 and sz != 0 and Lanzador3D.celda_solida(pared - Vector2i(sx, 0), 0) and Lanzador3D.celda_solida(pared - Vector2i(0, sz), 0)
	# Si al otro lado de esa cara también es sólido, no es una cara: es la pared corrida, golpeada por la otra.
	if en_x and sz != 0 and Lanzador3D.celda_solida(pared - Vector2i(sx, 0), 0):
		en_x = false
	elif not en_x and sx != 0 and Lanzador3D.celda_solida(pared - Vector2i(0, sz), 0):
		en_x = true
	var t: float = maxf(tx if en_x else tz, 0.0)
	var punto: Vector2 = inicio + d * t
	if punto.distance_to(fin) > cas * 0.6:
		return {}                                   # el trazo no acaba en esa cara (algo lo ha desviado o acortado antes)
	# Lo que hay en la pared y recibe el golpe (un brasero, un cubo, un enemigo…) para el haz: no se dobla.
	var d3 := Vector3(d.x, 0.0, d.y)
	for gp in golpes:
		if not is_instance_valid(gp["obj"]):
			continue
		var obj := gp["obj"] as Node3D
		if obj == null:
			continue
		var p3: Vector3 = gp["punto"]
		var en_la_pared: bool = Terreno3D.celda_de(obj.global_position) == pared or (Vector2(p3.x, p3.z) - inicio).dot(d) > t + 0.02
		if en_la_pared and (obj.is_in_group("combate3d") or obj.has_method("llenar_chorro") or Lanzador3D.reacciona_a(obj, data, d3, h)):
			return {}
	var normal: Vector2 = Vector2(-float(sx), 0.0) if en_x else Vector2(0.0, -float(sz))
	var sale: Vector2 = d.bounce(normal)
	# Rincón interior: pegado a la arista y con pared también de frente en el otro eje.
	var previa: Vector2i = pared - (Vector2i(sx, 0) if en_x else Vector2i(0, sz))
	var lado: int = sz if en_x else sx
	if rincon:
		sale = -d
		normal = -d
	elif lado != 0:
		var borde: float = (centro.y if en_x else centro.x) + float(lado) * cas * 0.5
		var falta: float = (borde - (punto.y if en_x else punto.x)) * float(lado)
		if falta < cas * HAZ_REBOTE_ESQUINA_CAS and Lanzador3D.celda_solida(previa + (Vector2i(0, lado) if en_x else Vector2i(lado, 0)), 0):
			sale = -d
			normal = -d
	return {"punto": punto, "normal": normal, "dir": sale.normalized()}


## =====================================================================================================
##  3/11/2026 · R3, R4 y R5 (decisión de Pablo): lo que hace un volumen que NO es un proyectil mientras vive
## =====================================================================================================
## Un solo ticker, `avanzar_volumen(dt)`: lo llama `_physics_process` (y las pruebas, a mano, con `a_mano`). Hace avanzar los orbes (R3) y alza lo que haya dentro del pilar que crece (R4).

const ORBE_LANZADO_VEL: float = 5.0         ## m/s del orbe que sale disparado con ᚨ (más rápido que la flecha: ya va con su tamaño y rumbo)

func avanzar_volumen(dt: float) -> void:
	if proyectil or seco or not _nacido or dt <= 0.0:
		return
	_t_nacido += dt
	if not columna.is_empty():
		_avanzar_columna(dt)
	if not orbes.is_empty():
		_avanzar_orbes(dt)


## R3 · ᛃ sin flecha y con ᚠ (`Hechizo.orbita`): cada copia es un ORBE que da vueltas al lanzador. Radio = `ORBITA_RADIO_BASE_CAS` + `ORBITA_RADIO_POR_SEMIEJE` × el mayor de X y Z (así las ᛁ abren la órbita), una vuelta cada
## `ORBITA_VUELTA_S` s, repartidos a partes iguales; viven persiste + permanencia (mínimo `ORBITA_VIDA_MIN_S`). Cada orbe golpea una vez por vuelta a lo que toca (como el proyectil: `_golpear` → `al_golpear`). Con ᚨ (`busca`),
## un orbe por glifo sale disparado como proyectil contra un enemigo vivo cercano (`_orbe_busca`: el mismo imán que el proyectil). Devuelve cuántos orbes salen (las copias).
func _materializar_orbita(origen: Vector3, dir: Vector3) -> int:
	var cas: float = Terreno3D.casilla
	var n: int = maxi(h.copias, 1)
	var d2 := Vector2(dir.x, dir.z)
	d2 = d2.normalized() if d2.length() > 0.001 else Vector2.RIGHT
	radio_orbita_u = (ORBITA_RADIO_BASE_CAS + ORBITA_RADIO_POR_SEMIEJE * maxf(float(g["x"]), float(g["z"]))) * cas
	_vida_orbita = clampf(h.persiste + h.permanencia, ORBITA_VIDA_MIN_S, Hechizo.LIM_VIDA_S)
	_t_orbita = 0.0
	_centro_volumen = Vector3(origen.x, 0.0, origen.z)
	orbes = []
	for i in range(n):
		orbes.append({"ang": d2.angle() + TAU * float(i) / float(n), "vuelta": 0.0, "golpeados": {}, "activo": true, "lanzado": false, "p": Vector3.ZERO})
	_poner_orbes()
	if seco:
		return n
	var c0: Vector2i = Terreno3D.celda_de(origen)
	var suelo: float = Terreno3D.y_pies(c0) if Terreno3D.en_mapa(c0) else origen.y
	var volumen: Dictionary = {"x": g["x"], "y": g["y"], "z": g["z"], "celdas": [c0], "niveles": 1, "persiste": 0.0, "suelo": suelo,
		"eventos": [{"t": 0.0, "pos": Vector2(origen.x, origen.z), "dir": d2, "vuelta": false}], "t_caida": 0.0, "viaja": false, "velocidad": 0.0, "permanencia": h.permanencia, "vida_total": _vida_orbita,
		"elevacion": h.elevacion, "separacion": h.separacion, "dispersion": h.dispersion, "gravedad": h.gravedad,
		"orbita": {"n": n, "radio": radio_orbita_u, "vuelta_s": ORBITA_VUELTA_S, "vida": _vida_orbita, "radio_orbe": maxf(maxf(float(g["x"]), float(g["z"])) * Hechizo.ESCALA_PROYECTIL * cas, ORBE_RADIO_MIN_U)}}
	lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), origen)
	lanz.hechizo_v2.emit(estado, elemento, volumen, origen, dir, g["props"])
	SonidoPersistencia3D.registrar(self, elemento, linaje, Callable(self, "_centro_orbita"))
	_despues(_vida_orbita, _fin_orbita)
	return n


## El centro de la órbita: el lanzador a la altura de su mano (si no hay lanzador en juego, donde se lanzó).
func _centro_orbita() -> Vector3:
	var base: Vector3 = _centro_volumen
	if lanz != null and lanz.jugador != null and is_instance_valid(lanz.jugador):
		base = (lanz.jugador as Node3D).global_position
	var c: Vector2i = Terreno3D.celda_de(base)
	var suelo: float = Terreno3D.y_pies(c) if Terreno3D.en_mapa(c) else base.y
	return Vector3(base.x, suelo + (h.altura_salida + h.elevacion) * Terreno3D.casilla, base.z)


## Pone cada orbe en su sitio de la órbita (sin avanzar el ángulo).
func _poner_orbes() -> void:
	var centro: Vector3 = _centro_orbita()
	for o in orbes:
		var a: float = float((o as Dictionary)["ang"])
		(o as Dictionary)["p"] = centro + Vector3(cos(a), 0.0, sin(a)) * radio_orbita_u


func _avanzar_orbes(dt: float) -> void:
	_t_orbita += dt
	if _t_orbita >= _vida_orbita:
		_fin_orbita()
		return
	var w: float = TAU / ORBITA_VUELTA_S
	var centro: Vector3 = _centro_orbita()
	var r_acierto: float = maxf(maxf(float(g["x"]), float(g["z"])) * Hechizo.ESCALA_PROYECTIL * Terreno3D.casilla, ORBE_RADIO_MIN_U)
	for o in orbes:
		var od: Dictionary = o
		if not bool(od["activo"]):
			continue
		od["ang"] = float(od["ang"]) + w * dt
		od["vuelta"] = float(od["vuelta"]) + w * dt
		if float(od["vuelta"]) >= TAU:
			od["vuelta"] = float(od["vuelta"]) - TAU
			(od["golpeados"] as Dictionary).clear()                 # una vuelta nueva: puede volver a golpear a lo que ya tocó
		var a: float = float(od["ang"])
		od["p"] = centro + Vector3(cos(a), 0.0, sin(a)) * radio_orbita_u
		_golpes_del_orbe(od, r_acierto, Vector3(-sin(a), 0.0, cos(a)))
	_orbe_busca()


## Lo que toca un orbe en su posición (enemigos y reactivos a menos de radio + RADIO_ENEMIGO_U en planta y dentro de la ventana vertical): un golpe por objeto y vuelta.
func _golpes_del_orbe(o: Dictionary, r: float, tangente: Vector3) -> void:
	if lanz == null or not lanz.is_inside_tree():
		return
	var p_orbe: Vector3 = o["p"]
	var golpeados_orbe: Dictionary = o["golpeados"]
	for grupo in ["combate3d", "reactivo3d"]:
		for obj in lanz.get_tree().get_nodes_in_group(grupo):
			if fuera_de_juego(obj) or golpeados_orbe.has((obj as Object).get_instance_id()):
				continue
			var c: Vector3 = (obj as Node3D).global_position + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0)
			var plano: Vector3 = c - p_orbe
			plano.y = 0.0
			if plano.length() > r + RADIO_ENEMIGO_U or absf(c.y - p_orbe.y) > r + VENTANA_Y_U:
				continue
			golpeados_orbe[(obj as Object).get_instance_id()] = true
			golpes_dados += 1
			_golpear(obj, tangente, (obj as Node3D).global_position, p_orbe)


## R3 + ᚨ: «un orbe sale disparado hacia un enemigo vivo cercano (como el imán actual)». Por cada ᚨ (`busca`) un orbe — el más cercano al enemigo — deja la órbita como PROYECTIL (copia del hechizo con velocidad, alcance
## `BUSCA_ALCANCE_CAS` y su `busca`, que lo gira hacia el objetivo con `_buscar`), contra el enemigo vivo más cercano al lanzador dentro de ese alcance que aún no tenga un orbe encima.
func _orbe_busca() -> void:
	if h.busca <= 0.0 or orbes_lanzados >= int(ceilf(h.busca)) or lanz == null or not lanz.is_inside_tree() or linaje == null or linaje.vivos >= Hechizo.MAX_VIVOS:
		return
	var centro: Vector3 = _centro_orbita()
	var objetivo: Node3D = null
	var mejor: float = INF
	for e in lanz.get_tree().get_nodes_in_group("combate3d"):
		if fuera_de_juego(e) or _objetivos_orbe.has((e as Object).get_instance_id()) or (e.has_method("apuntable") and not e.apuntable()):
			continue                                    # (6/11: el canouro con niebla no se deja fijar)
		var dist: float = ((e as Node3D).global_position + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0) - centro).length()
		if dist <= BUSCA_ALCANCE_CAS * Terreno3D.casilla and dist < mejor:
			mejor = dist
			objetivo = e as Node3D
	if objetivo == null:
		return
	var elegido: int = -1
	var cerca: float = INF
	for i in range(orbes.size()):
		if bool((orbes[i] as Dictionary)["activo"]):
			var dd: float = ((orbes[i] as Dictionary)["p"] as Vector3).distance_to(objetivo.global_position)
			if dd < cerca:
				cerca = dd
				elegido = i
	if elegido < 0:
		return
	var od: Dictionary = orbes[elegido]
	od["activo"] = false
	od["lanzado"] = true
	orbes_lanzados += 1
	_objetivos_orbe[(objetivo as Object).get_instance_id()] = true
	var hijo: Hechizo = h.copiar()
	hijo.eventos = {}
	hijo.profundidad = h.profundidad + 1
	hijo.con({"velocidad": ORBE_LANZADO_VEL, "distancia_max": BUSCA_ALCANCE_CAS, "copias": 1, "retorna": false, "crece": 0.0, "solidez": 0.0, "gravedad": 0.0, "retardo": 0.0})
	var al: Vector3 = objetivo.global_position + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0) - (od["p"] as Vector3)
	al.y = 0.0
	var d: Vector3 = al.normalized() if al.length() > 0.01 else Vector3.RIGHT
	HechizoVivo.crear(hijo, od["p"] as Vector3, d, lanz, linaje, golpeados.duplicate(), manual)


## Se acaba la órbita: los orbes se apagan (lo que ya salió disparado sigue su vuelo).
func _fin_orbita() -> void:
	SonidoPersistencia3D.retirar(self, true)
	for o in orbes:
		(o as Dictionary)["activo"] = false


## R4 · la altura (u sobre el suelo) a la que ha subido el pilar que crece: de `nace` × su altura final a la entera, a `crece` m/s de radio (el mismo tiempo que ya manda `tiempo_de_crecer`). 0 si no es un pilar o aún no ha nacido.
func altura_columna_u() -> float:
	if columna.is_empty():
		return 0.0
	var t: float = _t_nacido - float(columna["t0"])
	if t < 0.0:
		return 0.0
	var total: float = float(columna["t"])
	var nace: float = float(columna["nace"])
	var s: float = 1.0 if total <= 0.0 else clampf(nace + (1.0 - nace) * t / total, nace, 1.0)
	return float(columna["y1"]) * s * Terreno3D.casilla


## R4 · «ELEVA lo que haya dentro»: mientras vive el pilar (`columna["vida"]`), todo lo que está en sus casillas y tiene `elevar` (el contrato nuevo, hermano de `push`: `Jugador3D.elevar` usa su `vy`, el salto de siempre;
## `Combate3D.elevar` alza su dibujo como el saltito del golpe) sube con la cima: se queda a la altura que lleva el pilar. Al acabar, se suelta (el jugador cae por su gravedad; el enemigo baja).
func _avanzar_columna(dt: float) -> void:
	if lanz == null or not lanz.is_inside_tree() or _t_nacido < float(columna["t0"]) or _t_nacido > float(columna["vida"]):
		return
	var alto: float = altura_columna_u()
	var celdas: Dictionary = columna["celdas"]
	var dentro: Array = []
	if lanz.jugador != null and is_instance_valid(lanz.jugador) and celdas.has(Terreno3D.celda_de((lanz.jugador as Node3D).global_position)):
		dentro.append(lanz.jugador)
	for grupo in ["combate3d", "reactivo3d"]:
		dentro.append_array(nodos_en(lanz, grupo, celdas))
	for obj in dentro:
		if obj.has_method("elevar"):
			obj.call("elevar", alto, dt)
			if elemento == "viento" and not (obj is Jugador3D and obj.nadando):
				VfxToyJuego.aura_viento(obj, 0.55, true)
			elevados += 1
		elif elemento == "viento" and obj is RigidBody3D:
			var cuerpo := obj as RigidBody3D
			if cuerpo.freeze:
				continue
			var suelo: float = Terreno3D.y_pies(Terreno3D.celda_de(cuerpo.global_position))
			var diferencia: float = suelo + alto - cuerpo.global_position.y
			cuerpo.sleeping = false
			cuerpo.linear_velocity.y = clampf(diferencia * 7.0, -2.0, 5.0)
			VfxToyJuego.aura_viento(cuerpo, 0.55, true)
			elevados += 1


## R5 · cuánto vive (s, desde que nace) el volumen líquido que crece antes de estallar: su vida (persiste + permanencia) con un mínimo de `Hechizo.ESTALLIDO_MIN_S` y nunca menos de lo que tarda en crecer.
func _t_estallido() -> float:
	return maxf(maxf(h.persiste + h.permanencia, Hechizo.ESTALLIDO_MIN_S), tiempo_crecimiento)


## R5 · el estallido del volumen líquido que ha crecido (`Hechizo.estalla`): el agua revienta y daña en área (`_danar_area`, el mismo de `radio_explosion`) de `Hechizo.radio_estallido` casillas desde su centro, con el daño del hechizo.
func _estallar(dir: Vector3) -> void:
	if lanz == null or not lanz.is_inside_tree():
		return
	estallidos += 1
	eventos_vistos.append("estallido")
	_danar_area(h.radio_estallido, h.dano, _centro_volumen, dir)


## SOLO PARA EL VFX (13/12/2026): hasta dónde se VE el haz que se paró en `fin` (el borde de una casilla sólida) yendo hacia `d`. Si esa casilla es la de un objeto de forma conocida, el punto
## donde la recta toca su modelo; si no lo toca, el más cercano al centro de la casilla; en cualquier otro caso, `fin`.
func _haz_fin_visual(fin: Vector2, d: Vector2) -> Vector2:
	var cas: float = Terreno3D.casilla
	var aqui: Vector2i = Terreno3D.celda_de(Vector3(fin.x, 0.0, fin.y))
	var c: Vector2i = aqui
	var s0: float = 0.0
	while c == aqui and s0 < cas * 0.4:
		s0 += 0.05
		c = Terreno3D.celda_de(Vector3(fin.x + d.x * s0, 0.0, fin.y + d.y * s0))
	if c == aqui or not Terreno3D.en_mapa(c) or not Terreno3D.bloqueada(c) or Terreno3D.altura_magia(c) >= 1 or Terreno3D.cubre_hielo(c) or not forma_conocida(c):
		return fin
	var centro: Vector3 = Terreno3D.centro_de(c, 0.0)
	var mejor: Vector2 = fin
	var mejor_d: float = INF
	var s: float = s0
	while s < cas * 1.6:
		var q: Vector2 = fin + d * s
		if Terreno3D.celda_de(Vector3(q.x, 0.0, q.y)) != c:
			break
		if toca_forma(c, Vector3(q.x, 0.0, q.y)):
			# Avanzar solo sobre el eje del haz, sin girarlo al rozar una esquina.
			var cara := FormasHechizo.superficie(c, q, MARGEN_FORMA_U)
			return q + d * maxf(0.0, (cara - q).dot(d))
		var dc: float = q.distance_to(Vector2(centro.x, centro.z))
		if dc < mejor_d:
			mejor_d = dc
			mejor = q
		s += 0.05
	return mejor


## SOLO PARA EL VFX (9/11, haz de fuego: «el fuego envuelve lo que golpea»): los puntos donde el haz CHOCA, a la altura de la mano. `topes` = donde se paró contra una casilla sólida o una barrera
## (la normal es la de la cara golpeada, hacia el lanzador); `golpes` = lo que cruza (enemigos, objetos que reaccionan: la normal mira contra el haz). El final del alcance sin obstáculo NO es un choque.
## Devuelve [{punto: Vector3, normal: Vector3, tipo: «muro» | «enemigo» | «objeto»}], el tope primero y luego lo cruzado por orden de distancia, como mucho `HAZ_MAX_CHOQUES_VFX`. No toca la lógica.
func _haz_choques(topes: Array, golpes: Array, o2: Vector2, d2: Vector2, y: float, cortes: Array = [], escudado: Node = null) -> Array:
	var res: Array = []
	var cas: float = Terreno3D.casilla
	for t in topes:
		var fin: Vector2 = t
		var sx: bool = absf(d2.x) > 0.05 and Lanzador3D.celda_solida(Lanzador3D.celda_de(Vector3(fin.x + signf(d2.x) * cas * 0.3, 0.0, fin.y)), 0)
		var sz: bool = absf(d2.y) > 0.05 and Lanzador3D.celda_solida(Lanzador3D.celda_de(Vector3(fin.x, 0.0, fin.y + signf(d2.y) * cas * 0.3)), 0)
		var en_x: bool = (sx and not sz) or (sx == sz and absf(d2.x) >= absf(d2.y))          # la cara golpeada es la perpendicular a X o a Z (las casillas son rectas)
		var n: Vector3 = Vector3(-signf(d2.x), 0.0, 0.0) if en_x else Vector3(0.0, 0.0, -signf(d2.y))
		res.append({"punto": Vector3(fin.x, y, fin.y), "normal": n, "tipo": "muro"})
	for ct in cortes:
		# 21/11: el haz cortado en un enemigo dibuja su impacto como contra un tope («muro»: corta el dibujo), de cara al lanzador, y la marca `corte` lo distingue de un muro de verdad (el hielo pone ahí su corona)
		res.append({"punto": Vector3((ct as Vector2).x, y, (ct as Vector2).y), "normal": Vector3(-d2.x, 0.0, -d2.y), "tipo": "muro", "corte": true, "escudo": escudado != null})      # 28/12: `escudo` = la llama no pasa de su cara (solo dibujo)
	var cruzados: Array = []
	var vistos: Dictionary = {}
	for gp in golpes:
		var obj: Node = gp["obj"] as Node
		if obj == null or not is_instance_valid(obj) or vistos.has(obj.get_instance_id()):
			continue
		if not cortes.is_empty() and obj.is_in_group("combate3d") and (escudado == null or obj == escudado):
			continue                                          # el enemigo del corte ya es el choque «muro» de arriba (27/12: en el corte por escudo, los de delante sí se marcan)
		if not cortes.is_empty() and escudado != null and obj is Escudo3D.ChoqueEscudo and (obj as Escudo3D.ChoqueEscudo).escudo.combate == escudado:
			continue
		vistos[obj.get_instance_id()] = true
		var pt: Variant = gp.get("punto", null)
		if not (pt is Vector3):
			continue
		var p2 := Vector2((pt as Vector3).x, (pt as Vector3).z)
		cruzados.append({"d": (p2 - o2).dot(d2), "punto": Vector3(p2.x, y, p2.y), "normal": Vector3(-d2.x, 0.0, -d2.y),
			"tipo": "enemigo" if obj.is_in_group("combate3d") else "objeto"})
	cruzados.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	for cz in cruzados:
		if res.size() >= HAZ_MAX_CHOQUES_VFX:
			break
		res.append({"punto": cz["punto"], "normal": cz["normal"], "tipo": cz["tipo"]})
	return res.slice(0, HAZ_MAX_CHOQUES_VFX)


## Las casillas de los segmentos del haz (la recta de cada tramo muestreada a un cuarto de casilla), sin la del lanzador (`c0`), sin las que están fuera del mapa ni las sólidas.
func _haz_celdas(segmentos: Array, c0: Vector2i) -> Array:
	var cas: float = Terreno3D.casilla
	var celdas: Array = []
	var vistas: Dictionary = {}
	for seg in segmentos:
		var a_s: Vector2 = seg[0]
		var b_s: Vector2 = seg[1]
		var pasos: int = maxi(int(ceilf(a_s.distance_to(b_s) / (cas * 0.25))), 1)
		for i in range(pasos + 1):
			var q: Vector2 = a_s.lerp(b_s, float(i) / float(pasos))
			var c: Vector2i = Terreno3D.celda_de(Vector3(q.x, 0.0, q.y))
			if c == c0 or vistas.has(c) or not Lanzador3D.en_mapa(c) or Lanzador3D.celda_solida(c, 0):
				continue
			vistas[c] = true
			celdas.append(c)
	return celdas


const RADIO_TRONCO_HAZ := 0.18  # fracción de la altura del elemental de bosque

## Tres centros en la pose actual. El modelo incluye salto y respingo,
## ausentes en la cápsula de navegación. Sin esqueleto se usa la cápsula.
static func postura_loberno(ob: Combate3D) -> PackedVector3Array:
	var postura := PackedVector3Array()
	if not is_instance_valid(ob.pj) or ob.pj.id != "loberno" or not ob.pj.is_inside_tree():
		return postura
	for hueso in ["Back", "Torso2", "Head"]:
		var tr: Variant = ob.pj.hueso_ahora(hueso)
		if not tr is Transform3D or not tr.origin.is_finite():
			return PackedVector3Array()
		postura.append(tr.origin)
	return postura


## Barrido de un segmento con grosor contra la postura actual.
## El punto devuelto está sobre la piel, no en el centro del haz.
static func _interseccion_haz(ob: Combate3D, inicio: Vector3, dir: Vector3, largo: float, grosor: float) -> Dictionary:
	var pose := postura_loberno(ob)
	var radio := ob.altura * 0.24
	if pose.is_empty():
		var centro := ob.global_position + Vector3.UP * ob.altura * 0.5
		radio = Combate3D.RADIO_CUERPO_ENEMIGO
		var alto := ob.altura
		if is_instance_valid(ob._col) and ob._col.shape is CapsuleShape3D:
			var forma := ob._col.shape as CapsuleShape3D
			radio = forma.radius * ob._col.global_basis.x.length()
			alto = forma.height * ob._col.global_basis.y.length()
			centro = ob._col.global_position
		if ob.pj.id == "elemental_bosque":
			radio = minf(radio, ob.altura * RADIO_TRONCO_HAZ)
		centro += ob.pj.global_position - ob.global_position
		var mitad := maxf(0.0, alto * 0.5 - radio)
		pose = PackedVector3Array([centro - Vector3.UP * mitad, centro + Vector3.UP * mitad])
	var mejor := {}
	var fin := inicio + dir * largo
	var limite := (radio + grosor) * (radio + grosor)
	for i in range(1, pose.size()):
		var a := pose[i - 1]
		var b := pose[i]
		var par := Geometry3D.get_closest_points_between_segments(inicio, fin, a, b)
		if par[0].distance_squared_to(par[1]) > limite:
			continue
		# La distancia a una cápsula es convexa. Acotar la primera entrada
		# hasta el mínimo evita saltarse una cabeza en tiros oblicuos.
		var izq := 0.0
		var der := (par[0] - inicio).dot(dir)
		for _paso in range(12):
			var medio := (izq + der) * 0.5
			var q := inicio + dir * medio
			if q.distance_squared_to(Geometry3D.get_closest_point_to_segment(q, a, b)) <= limite:
				der = medio
			else:
				izq = medio
		var eje := inicio + dir * der
		var cuerpo := Geometry3D.get_closest_point_to_segment(eje, a, b)
		var normal := (eje - cuerpo).normalized()
		if normal.is_zero_approx():
			normal = -dir
		var punto := cuerpo + normal * radio
		var d := clampf((punto - inicio).dot(dir), 0.0, largo)
		if mejor.is_empty() or d < float(mejor.d):
			mejor = {"punto": punto, "normal": normal, "d": d, "cuerpo_id": ob.get_instance_id()}
	return mejor


## Punto de entrada sobre la cápsula vertical. Si solo roza la casilla,
## tomar el costado más cercano y mantener la dirección de juego.
static func _ajustar_contacto_haz(ch: Dictionary, ob: Node3D, mano: Vector3, dir: Vector3) -> void:
	if not ob is Combate3D or not is_instance_valid(ob._col) or not ob._col.shape is CapsuleShape3D:
		return
	var col: CollisionShape3D = ob._col
	var forma := col.shape as CapsuleShape3D
	var radio := forma.radius * col.global_basis.x.length()
	# La cápsula del elemental incluye los brazos y las ramas. En el
	# tronco la sección visible es más estrecha a la altura de la mano.
	if is_instance_valid(ob.pj) and ob.pj.id == "elemental_bosque":
		radio = minf(radio, ob.altura * RADIO_TRONCO_HAZ)
	var mitad := maxf(0.0, forma.height * col.global_basis.y.length() * 0.5 - radio)
	var centro := col.global_position
	var lado := dir.cross(Vector3.UP)
	var pose := postura_loberno(ob)
	if not pose.is_empty():
		# Aproximación por secciones del lomo, pecho y cabeza. Priorizar la
		# primera superficie alcanzable desde la mano, incluso de costado.
		var mejor := INF
		for i in range(5):
			var p := pose[i >> 1].lerp(pose[mini(2, (i >> 1) + 1)], (i % 2) * 0.5)
			var r: float = ob.altura * (0.20 if i == 4 else 0.24)
			var avance := (p - mano).dot(dir)
			if avance < 0.0:
				continue
			var fuera := maxf(0.0, absf((p - mano).dot(lado)) - r)
			var coste := avance + 4.0 * fuera + absf(p.y - mano.y)
			if coste < mejor:
				mejor = coste
				centro = p
				radio = r
				mitad = 0.0
	var lateral := clampf((mano - centro).dot(lado), -radio, radio)
	var frente := sqrt(maxf(0.0, radio * radio - lateral * lateral))
	centro.y = clampf(mano.y, centro.y - mitad, centro.y + mitad)
	var offset := lado * lateral - dir * frente
	ch.punto = centro + offset
	ch.normal = offset.normalized()
	ch.cuerpo_id = ob.get_instance_id()


## 27/12 (`HAZ_CORTO`): los enemigos vivos que toca el trazo de este paso, con la misma regla que decide a quién golpea al nacer (las casillas del recorrido y lo que cruzó el barrido, sin los
## `omitidos`; si el elemento se corta en el primero, solo ese). De ellos se apuntan los que ya habían cobrado el golpe (`antes`).
func _apuntar_enemigos_en_haz(celdas: Array, golpes: Array, omitidos: Dictionary, primero: Node3D, antes: Dictionary) -> void:
	var dentro: Array = []
	if primero != null:
		dentro.append(primero)
	else:
		var zona: Dictionary = {}
		for cel in celdas:
			zona[cel] = true
		dentro = nodos_en(lanz, "combate3d", zona)
		for gp in golpes:
			var ob: Node = gp["obj"] as Node
			if ob != null and is_instance_valid(ob) and ob.is_in_group("combate3d"):
				dentro.append(ob)
	for ob in dentro:
		var id: int = ob.get_instance_id()
		if antes.has(id) and not omitidos.has(id) and not fuera_de_juego(ob):
			enemigos_en_haz[id] = true


## 21/11: el primer enemigo vivo (grupo combate3d) tocado por el haz: el que está en una de sus casillas o lo cruzó el barrido (`golpes`), el de menor distancia a lo largo de la recta.
## Devuelve {obj, d} (d en m desde `o2` en la dirección `d2`) o vacío. Los que quedan detrás de la mano no cuentan.
## 27/12: con `frente_escudo` (la dirección del haz) solo cuentan los que lo paran con su escudo, y `d` es la de su escudo, no la de su cuerpo.
func _haz_primer_enemigo(celdas: Array, golpes: Array, o2: Vector2, d2: Vector2, impactos: Dictionary = {}, omitidos: Dictionary = {}, frente_escudo: Vector3 = Vector3.ZERO) -> Dictionary:
	var cand: Dictionary = {}
	var en_celdas: Dictionary = {}
	for c in celdas:
		en_celdas[c] = true
	for n in lanz.get_tree().get_nodes_in_group("combate3d"):
		if is_instance_valid(n) and not fuera_de_juego(n) and en_celdas.has(Lanzador3D.celda_de((n as Node3D).global_position)):
			cand[n.get_instance_id()] = n
	for gp in golpes:
		var ob: Node = gp["obj"] as Node
		if ob != null and is_instance_valid(ob) and ob.is_in_group("combate3d") and not fuera_de_juego(ob):
			cand[ob.get_instance_id()] = ob
	var mejor: Dictionary = {}
	for id in cand:
		if omitidos.has(id):
			continue
		var n3: Node3D = cand[id] as Node3D
		if frente_escudo != Vector3.ZERO:
			var cb := n3 as Combate3D
			if cb == null or cb.escudo == null or not is_instance_valid(cb.escudo) or not cb.escudo.cubre(frente_escudo, h):
				continue
			if (Vector2(n3.global_position.x, n3.global_position.z) - o2).dot(d2) < -0.3:
				continue
			var de: float = (Vector2(cb.escudo.global_position.x, cb.escudo.global_position.z) - o2).dot(d2)
			if mejor.is_empty() or de < float(mejor["d"]):
				mejor = {"obj": n3, "d": de}
			continue
		if impactos.has(id):
			var distancia: float = impactos[id].d
			if mejor.is_empty() or distancia < float(mejor.d):
				mejor = {"obj": n3, "d": distancia}
			continue
		var d: float = (Vector2(n3.global_position.x, n3.global_position.z) - o2).dot(d2)
		if d < -0.3:
			continue
		# La casilla decide a quién alcanza. La cara depende del radio real y del desplazamiento lateral.
		var radio := Combate3D.RADIO_CUERPO_ENEMIGO
		if n3 is Combate3D and is_instance_valid(n3._col) and n3._col.shape is CapsuleShape3D:
			radio = (n3._col.shape as CapsuleShape3D).radius * n3._col.global_basis.x.length()
		var lateral := (Vector2(n3.global_position.x, n3.global_position.z) - o2).cross(d2)
		d -= sqrt(maxf(0.0, radio * radio - lateral * lateral))
		if mejor.is_empty() or d < float(mejor["d"]):
			mejor = {"obj": n3, "d": d}
	return mejor


## Los segmentos [a, b] del haz recortados a `corte_m` metros de `o2` a lo largo de `d2`: los que empiezan después desaparecen y el que lo contiene acaba en el corte.
func _haz_recortar(segmentos: Array, o2: Vector2, d2: Vector2, corte_m: float) -> Array:
	var res: Array = []
	for seg in segmentos:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var ta: float = (a - o2).dot(d2)
		var tb: float = (b - o2).dot(d2)
		if ta >= corte_m:
			continue
		res.append([a, b if tb <= corte_m else o2 + d2 * corte_m])
	if res.is_empty():
		res.append([o2, o2 + d2 * corte_m])
	return res


## `perfora` del haz: si justo delante de `desde` (a menos de media casilla) hay una casilla sólida o una barrera, sigue en línea recta hasta salir de ella (como mucho `max_m` metros) y devuelve
## {salida: Vector2 (un poco más allá), n: casillas sólidas distintas y barreras atravesadas}. Vacío si no hay obstáculo delante o no se sale de él dentro del alcance.
const HAZ_LAVA_PASOS_MAX: int = 8             ## cuántas veces como mucho puede reanudar el haz tras enfriar lava (tope de seguridad del bucle)
const HAZ_LAVA_SONDA_K: float = 0.35          ## en casillas: a cuánto del final del tramo se busca la lava que lo ha parado (el trazo acaba unos cm antes de su casilla)

## 8/12/2026 (lámina «El camino de basalto», agua 10): la lava bloquea sus casillas (`Lava3D`), así que el haz se paraba en su borde como ante una pared y no la enfriaba.
## Si justo delante de `desde` hay lava y el elemento enfría o moja, cruza las casillas de lava seguidas que el alcance (`max_m`) permita: cada una se enfría (ella y sus
## vecinas, la regla de siempre; en la previsión `seco` no se toca nada) y devuelve el punto de salida. null si delante no hay lava. NO es un obstáculo que se perfore: no gasta `perfora`.
func _haz_cruza_lava(desde: Vector2, d: Vector2, max_m: float) -> Variant:
	var cas: float = Terreno3D.casilla
	var lavas: Array = []
	for n in lanz.get_tree().get_nodes_in_group("lava3d"):
		if n is Lava3D:
			lavas.append(n)
	if lavas.is_empty():
		return null
	var paso: float = cas * 0.1
	var via: String = Lava3D.VIA_HIELO if Materia.enfria(Materia.de(h)) else Lava3D.VIA_AGUA
	var dentro: bool = false
	var rec: float = paso
	while rec <= max_m:
		var q: Vector2 = desde + d * rec
		var cq: Vector2i = Terreno3D.celda_de(Vector3(q.x, 0.0, q.y))
		var lv: Lava3D = null
		for l in lavas:
			if (l as Lava3D).es_lava(cq):
				lv = l
				break
		if lv != null:
			dentro = true
			if not seco:
				lv.enfriar_en(cq, via)
		elif dentro:
			return q
		elif rec > cas * HAZ_LAVA_SONDA_K:
			return null                                     # no había lava pegada al final del tramo
		rec += paso
	return (desde + d * max_m) if dentro else null


func _haz_salto_obstaculo(desde: Vector2, d: Vector2, max_m: float) -> Dictionary:
	if lanz == null or lanz.mundo == null:
		return {}
	var cas: float = Terreno3D.casilla
	var paso: float = cas * 0.1
	var y: float = Terreno3D.y_pies(Terreno3D.celda_de(Vector3(desde.x, 0.0, desde.y))) + Terreno3D.ALTO_NIVEL * 0.5
	var dentro: bool = false
	var cuenta: Dictionary = {}
	var libres_seguidos: int = 0
	var rec: float = paso
	while rec <= max_m:
		var q: Vector2 = desde + d * rec
		var cq: Vector2i = Terreno3D.celda_de(Vector3(q.x, 0.0, q.y))
		var sol: bool = Lanzador3D.celda_solida(cq, 0)
		var bar: bool = lanz._barrera_en(Vector3(q.x, y, q.y), 0)
		if sol or bar:
			dentro = true
			cuenta[cq if sol else Vector2i(-1000, int(floorf(rec / cas)))] = true         # una barrera cuenta una vez por casilla de recorrido que ocupa
			libres_seguidos = 0
		elif dentro:
			return {"salida": q + d * paso, "n": cuenta.size()}
		elif rec > cas * 0.5:
			return {}                                       # no hay obstáculo pegado al final del tramo
		rec += paso
	return {}


## 10/12 (HAZ_FUEGO_ATRAVIESA_MATAS): si justo delante de `desde` (a menos de media casilla) hay una casilla con un seto sin consumir, el haz de fuego la cruza: sigue en línea recta por todas las casillas de seto
## seguidas hasta la primera libre (o hasta `max_m`). Devuelve {salida: dónde reanuda, celdas: las de seto cruzadas}; {} si lo de delante no es un seto. Si tras las matas hay otra cosa sólida (una pared),
## el haz se queda en el borde de la última mata y esa cosa lo para como siempre.
func _haz_cruza_matas(desde: Vector2, d: Vector2, max_m: float) -> Dictionary:
	var cas: float = Terreno3D.casilla
	var paso: float = cas * 0.1
	var matas: Array = []
	var previa: Vector2i = Terreno3D.celda_de(Vector3(desde.x, 0.0, desde.y))
	var ultima: Vector2 = desde
	var rec: float = paso
	while rec <= max_m:
		var q: Vector2 = desde + d * rec
		var cq: Vector2i = Terreno3D.celda_de(Vector3(q.x, 0.0, q.y))
		if cq != previa:
			if Lanzador3D.celda_solida(cq, 0):
				if not _hay_mata_en(cq):
					break                                   # una pared, una roca, un brasero de pie…: para como siempre
				matas.append(cq)
			elif not matas.is_empty():
				return {"salida": q, "celdas": matas}       # primera casilla libre tras las matas
			previa = cq
		elif rec > cas * 0.6 and matas.is_empty():
			return {}                                       # no hay mata pegada al final del tramo
		if not matas.is_empty() and Lanzador3D.celda_solida(cq, 0):
			ultima = q
		rec += paso
	if matas.is_empty():
		return {}
	return {"salida": ultima, "celdas": matas}


## ¿Hay en esa casilla un seto sin consumir? (el que `HAZ_FUEGO_ATRAVIESA_MATAS` deja cruzar al fuego.)
func _hay_mata_en(c: Vector2i) -> bool:
	for obj in lanz.get_tree().get_nodes_in_group("reactivo3d"):
		if is_instance_valid(obj) and str(obj.get("tipo")) == "seto" and obj.get("celda") == c and obj.get("estado") != Reactivo3D.EstadoObj.CONSUMIDO:
			return true
	return false


## 18/12/2026 · LAS PÚAS EMPUJAN LA FILA (Pablo acepta la lámina «Las dos rocas en fila»): el haz de tierra empuja una casilla, A LA VEZ, todas las rocas empujables
## (`BloqueEmpujable3D`) que haya en su línea dentro de su alcance, en la dirección cardinal del haz. Las rocas no paran a las púas (van por el suelo); una pared, sí.
## Cada paso del haz sostenido vuelve a empujar las que ya se han parado. Una flecha de tierra no empuja rocas (golpea lo primero; las rocas solo las mueve el viento).
func _haz_empuja_rocas(c0: Vector2i, d2: Vector2, o2: Vector2 = Vector2.ZERO, hasta_m: float = INF) -> int:
	var dir: Vector2i = BloqueEmpujable3D.dir_cardinal(Vector3(d2.x, 0.0, d2.y))
	if dir == Vector2i.ZERO:
		return 0
	var fila: Array = []
	for k in range(1, int(round(h.alcance_haz)) + 1):
		var c: Vector2i = c0 + dir * k
		if not Terreno3D.en_mapa(c):
			break
		var centro: Vector3 = Lanzador3D.centro_de(c, 0.0)
		if (Vector2(centro.x, centro.z) - o2).dot(d2) > hasta_m:
			break                                       # 27/12: las púas no pasan del escudo
		var b: BloqueEmpujable3D = BloqueEmpujable3D.en(c)
		if b != null:
			fila.append(b)
		elif Terreno3D.bloqueada(c):
			break
	return BloqueEmpujable3D.empujar_fila(fila, dir, lanz)        # 19/12: con el lanzador, la roca que tiene agua delante se hunde (tierra_identidad, lámina 0)


## Lo que el haz hace en sus casillas (RAYO): la ENERGÍA es la descarga de siempre (recorre el agua y los conductores y golpea a todo lo que haya); el resto marca el estado de suelo que deja el
## elemento (`deja`) y golpea UNA vez a cada enemigo y reactivo de las casillas, como un impacto de ese elemento (`_contacto` → `Lanzador3D._golpear`: daño, estados, empuje del viento…).
func _materia_haz(ctx: Dictionary) -> int:
	var celdas: Array = ctx["celdas"]
	if celdas.is_empty():
		return 0
	if String(ctx["estado"]) == "energia":
		return _descarga(ctx, {})
	var rune: RuneData = ctx["data"]
	if rune != null and rune.deja != "":
		for c in (ctx["celdas_nuevas"] as Array if ctx.has("celdas_nuevas") else celdas):       # 10/12: un paso del haz sostenido solo marca las casillas que gana
			_marcar(String(ctx["elemento"]), c as Vector2i)
	_contacto(ctx)
	return celdas.size()


## 26/12 (Fase 6): libera la casilla `c` dentro de `segundos`, aunque este nodo ya no exista, pero SOLO si el nivel sigue siendo el mismo: el reloj es del árbol y sobrevivía al viaje, así que
## abría la casilla de las mismas coordenadas en el nivel siguiente (una pared o una puerta).
func _liberar_luego(c: Vector2i, segundos: float) -> void:
	var de: int = _id_mundo()
	get_tree().create_timer(maxf(segundos, 0.001), false).timeout.connect(HechizoVivo._liberar_si_es.bind(de, c))


static func _id_mundo() -> int:
	return Terreno3D.mundo_s.get_instance_id() if is_instance_valid(Terreno3D.mundo_s) else 0


static func _liberar_si_es(de: int, c: Vector2i) -> void:
	if _id_mundo() == de:
		Lanzador3D.liberar_celda(c)


## Ejecuta `f` dentro de `t` s (de juego: respeta la pausa y el time_scale). El nodo no se borra hasta que se hayan cumplido todos sus retrasos.
func _despues(t: float, f: Callable) -> void:
	if t <= 0.001:
		f.call()
		return
	_pendientes += 1
	get_tree().create_timer(t, false).timeout.connect(HechizoVivo._tras_espera.bind(weakref(self), f))      # referencia DÉBIL (como `_olvidar`): una lambda que capture `self` da error en el motor si el nodo muere antes


## Cumple un retraso de `_despues`. Si el HechizoVivo ya no existe (pruebas, cambio de escena) no hace nada y `f` ni se llama (sus propias capturas apuntan a él).
static func _tras_espera(yo_ref: WeakRef, f: Callable) -> void:
	var yo: Variant = yo_ref.get_ref()
	if yo == null or not is_instance_valid(yo) or not (yo as HechizoVivo).is_inside_tree():
		return
	f.call()
	(yo as HechizoVivo)._pendientes -= 1
	(yo as HechizoVivo)._revisar_fin()


## Cuando ya nació y no le queda nada por cumplir, se borra (lo que dejó en el mundo sigue con su vida propia).
func _revisar_fin() -> void:
	if _nacido and _pendientes <= 0 and not activo and is_inside_tree() and not is_queued_for_deletion():
		queue_free()


## Una tanda de casillas cobra vida: el estado del elemento la llena (MATERIA_V2) y, si hay `solidez`, un SolidezV2 la protege por encima.
func _vivir(ctx: Dictionary, solidez: float, refleja: bool) -> int:
	var vuelta: bool = bool(ctx.get("vuelta", false))
	if vuelta and seco:
		return 0                                           # R2: la previsión no cuenta la vuelta
	_golpes_del_camino(ctx)
	var sigue: bool = bool(ctx.get("sigue", false)) and solidez > 0.0
	if sigue and not seco:
		_solidez_sigue(ctx, solidez, refleja)              # R1: la solidez del volumen que viaja se mueve con él (también en un paso sin casillas nuevas)
	if (ctx["celdas"] as Array).is_empty():
		if sigue and not seco:
			_plantar_muro(ctx)                                 # 27/12/2026: el último paso casi nunca gana casillas nuevas
		return 0
	if CONTACTO_V2.has(String(ctx["estado"])) or vuelta:
		_contacto(ctx, GRUPOS_CONTACTO + [GRUPO_TOCA_AGUA] if String(ctx["estado"]) == "liquido" else GRUPOS_CONTACTO)                                    # R2: en la vuelta TODOS los estados golpean lo que cruzan (en la ida los de zona lo hacen por su pulso)
	if vuelta:
		return 0                                           # …pero sin repetir la materia
	if seco:
		return _materia_seca(ctx)
	var n: int = int(call(String(MATERIA_V2[String(ctx["estado"])]), ctx))
	if sigue:
		_plantar_muro(ctx)
	if solidez > 0.0 and not sigue:
		var s: Lanzador3D.SolidezV2 = _solidez(ctx, solidez, refleja)
		# 22/11 (A4 de PLAN_COMBATE, decisión de Pablo: «círculo de tierra alrededor, capa fina; así hay una debilidad en los ataques del suelo o explosiones»): la barrera de tierra
		# que nace en la casilla de la jugadora no puede levantar su bloque («estás encima») y no se veía nada, aunque su SolidezV2 sí la protegía. Ahora se ve como un ANILLO fino de
		# tierra a su alrededor mientras dura la protección, y cuenta como una manifestación (entra en el tope de barreras, C4). Solo para los PROYECTILES (lo único que consulta la
		# solidez: flechas, chorros); los golpes desde el suelo, el cuerpo a cuerpo y las explosiones la atraviesan.
		if n == 0 and s != null and (ctx["data"] as RuneData).pisable and String(ctx["estado"]) == "solido":
			_anillo_tierra(s, ctx)
			n = 1
	return n


## 27/12/2026: el muro SÓLIDO que viaja y no vuelve «SE PLANTA donde llega» (la regla de `_solidez_sigue`), pero sus bloques conservaban la vida corta de la tanda que los puso y en la
## última casilla quedaba una solidez sin bloque: un muro invisible. Con esto, en el último paso los bloques de las casillas que ocupa duran lo mismo que la solidez. Solo renueva su reloj (no
## vuelve a construir): no apila niveles ni cuenta golpes otra vez. Con false, como antes.
static var MURO_VIAJA_SE_PLANTA: bool = true

func _plantar_muro(ctx: Dictionary) -> void:
	if not MURO_VIAJA_SE_PLANTA or h.retorna or lanz == null or String(ctx["estado"]) != "solido" or float(ctx["t_ev"]) < float(ctx["fin"]) - 0.001:
		return
	var cola: float = maxf(h.persiste + h.permanencia, VIDA_MIN_SOLIDEZ_V2)      # la misma cuenta que `_solidez_sigue`
	var ocupa: Array = ctx["ocupa"]
	for b in lanz._bloques:
		if bool(b.get("v2", false)) and String(b.get("elemento", "")) == String(ctx["elemento"]) and ocupa.has(b["celda"]):
			b["resta"] = maxf(float(b["resta"]), cola)


const ANILLO_RADIO_K: float = 0.46          ## radio del anillo, en casillas (rodea a la jugadora dentro de su casilla)
const ANILLO_ALTO_U: float = 0.75            ## alto de la capa de tierra
const ANILLO_GROSOR_U: float = 0.07          ## grosor: capa FINA
const ANILLO_SUBE_S: float = 0.15            ## lo que tarda en brotar del suelo
const ANILLO_BAJA_S: float = 0.25            ## y en hundirse al acabar

## 22/11 (A4): el anillo de tierra fino de la barrera de tierra en la casilla de la jugadora. Cuelga de la SolidezV2 (se va con ella), brota del suelo y se hunde al final.
func _anillo_tierra(s: Lanzador3D.SolidezV2, ctx: Dictionary) -> void:
	var celdas: Array = ctx["celdas"]
	if celdas.is_empty() or not s.is_inside_tree():
		return
	var c: Vector2i = celdas[0]
	var cas: float = Terreno3D.casilla
	var r: float = cas * ANILLO_RADIO_K
	var malla := CylinderMesh.new()
	malla.top_radius = r
	malla.bottom_radius = r + ANILLO_GROSOR_U
	malla.height = ANILLO_ALTO_U
	malla.cap_top = false
	malla.cap_bottom = false
	malla.radial_segments = 24
	malla.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = (ctx["data"] as RuneData).color.darkened(0.15)
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Malla"
	mi.mesh = malla
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# El pivote va a ras de suelo y la malla encima: al escalar en Y, el anillo BROTA del suelo (y se hunde en él), no crece desde el medio.
	var pivote := Node3D.new()
	pivote.name = "AnilloTierra"
	s.add_child(pivote)
	var y: float = Terreno3D.y_pies(c) if Terreno3D.en_mapa(c) else 0.0
	pivote.global_position = Vector3((float(c.x) + 0.5) * cas, y, (float(c.y) + 0.5) * cas)
	mi.position = Vector3(0.0, ANILLO_ALTO_U * 0.5, 0.0)
	pivote.add_child(mi)
	pivote.scale = Vector3(1.0, 0.05, 1.0)
	var tw: Tween = pivote.create_tween()
	tw.tween_property(pivote, "scale:y", 1.0, ANILLO_SUBE_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var espera: float = maxf(s.vida - ANILLO_SUBE_S - ANILLO_BAJA_S, 0.0)
	tw.tween_interval(espera)
	tw.tween_property(pivote, "scale:y", 0.05, ANILLO_BAJA_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Los contactos de un paso se resuelven después de recortar la trayectoria.
## Sólo las piezas con la interfaz térmica reciben tiempo. La celda permite descartar
## un receptor que se aleje entre dos trazados sin repetir el barrido cada fotograma.
func _registrar_calor(obj: Node) -> void:
	if not obj is Node3D or not obj.has_method("calentar") or obj.get_method_argument_count("calentar") != 2:
		return
	receptores_calor[obj.get_instance_id()] = Terreno3D.celda_de((obj as Node3D).global_position)


## ¿Este trazo apunta receptores de calor? Los pasos sostenidos, siempre; con `Hechizo.HAZ_MANTENIDO` (28/12) también el primer trazo del haz. En seco (previsión), nunca.
func _anota_calor() -> bool:
	return not seco and (not _haz_estado.is_empty() or (Hechizo.HAZ_MANTENIDO and h != null and h.haz))


## Lo que el desplazamiento tocó por el camino (`trazar`: objetos que reaccionan y paran el trazo): un golpe a cada uno, una vez.
func _golpes_del_camino(ctx: Dictionary) -> void:
	var tocados: Dictionary = ctx["tocados"]
	for gp in ctx["golpes"]:
		if not is_instance_valid(gp["obj"]):          # 22/12: antes de asignarlo con tipo; la pieza puede haber desaparecido entre el trazo y el golpe
			continue
		var obj: Node = gp["obj"]
		if _anota_calor():
			_registrar_calor(obj)
		if tocados.has(obj.get_instance_id()):
			continue
		tocados[obj.get_instance_id()] = true
		_golpear(obj, gp["dir"], gp["punto"], gp["desde"], ctx.get("contactos_haz", {}).get(obj.get_instance_id(), Vector3.INF))


## 7/12/2026 («La fila que se apaga», `haz_fila_braseros`): la antorcha de pared (brasero `modelo=pared`, BraseroPack) está colgada DENTRO del muro, fuera
## de la recta del haz, pero su casilla del mapa (`celda`) es la de suelo que tiene delante. El haz que recorre esa casilla también la golpea, una vez: así
## una fila de antorchas a lo largo de un muro se prende con un haz pegado a la pared. Solo las de pared: al resto de reactivos ya los toca la recta.
func _haz_antorchas_pared(ctx: Dictionary) -> void:
	var tocados: Dictionary = ctx["tocados"]
	var celdas: Dictionary = {}
	for c in ctx["celdas"]:
		celdas[c] = true
	for obj in lanz.get_tree().get_nodes_in_group("reactivo3d"):
		if not is_instance_valid(obj) or tocados.has(obj.get_instance_id()) or String(obj.get_meta("modelo_pack", "")) != "pared":
			continue
		if not celdas.has(obj.get("celda")):
			continue
		tocados[obj.get_instance_id()] = true
		_golpear(obj, ctx["dir"], (obj as Node3D).global_position, ctx["origen"], ctx.get("contactos_haz", {}).get(obj.get_instance_id(), Vector3.INF))


## Golpe de contacto de los estados que no lo dan en su materia: a cada reactivo y enemigo de las casillas, una vez por hechizo.
func _contacto(ctx: Dictionary, grupos: Array = GRUPOS_CONTACTO) -> void:
	var tocados: Dictionary = ctx["tocados"]
	var celdas: Dictionary = {}
	for c in ctx["celdas"]:
		celdas[c] = true
	for grupo in grupos:
		for obj in nodos_en(lanz, grupo, celdas):
			if fuera_de_juego(obj) or ctx.get("omitidos_haz", {}).has(obj.get_instance_id()):
				continue
			if _anota_calor():
				_registrar_calor(obj)
			if tocados.has(obj.get_instance_id()):
				continue
			tocados[obj.get_instance_id()] = true
			_golpear(obj, ctx["dir"], (obj as Node3D).global_position, ctx["origen"], ctx.get("contactos_haz", {}).get(obj.get_instance_id(), Vector3.INF))


## Las tandas de casillas de TODO el hechizo, en orden de tiempo: [{t, celdas, pos: Vector2, dir: Vector2}]. Las casillas de cada tanda son las
## NUEVAS (las que no estaban ya en una anterior): un volumen que crece o viaja deja su rastro sin repetir casillas.
##   1. copias   n volúmenes repartidos a lo largo de X (perpendicular a la mirada), separados lo que mide cada uno de ancho
##   2. nace     en la mano, quieto; si `crece`, empieza a `escala_nace` en planta y su radio crece `crece` m/s hasta el 100 % (`tiempo_de_crecer`)
##   3. viaja    `distancia_max` m desde ahí (a `velocidad`, 8 m/s si es 0), parando donde para `trazar`; 4. rebota `rebotes` veces (el rebote de `trazar`)
func eventos_de(geo: Dictionary, origen: Vector2, d: Vector2) -> Array:
	var props: Dictionary = geo["props"]
	var cas: float = Terreno3D.casilla
	var copias: int = maxi(1, int(props.get("copias", 1.0)))
	var crece: float = float(props.get("crece", 0.0))
	var viaja: float = float(props.get("viaja", 0.0))
	var rebotes: int = int(props.get("rebotes", 0.0))
	var perp: Vector2 = d.orthogonal()
	# de centro a centro: lo que mide cada copia + el hueco entre ellas, pero nunca menos de una casilla (24/10: con la base 0,10 la esfera base mide 0,2 y dos copias caían en la misma casilla)
	var separacion: float = maxf(2.0 * float(geo["x"]) + h.separacion, SEPARACION_COPIAS_MIN_CASILLAS) * cas
	var vel: float = _velocidad_viaje()                                      # m/s = casillas/s
	var semieje_crece: float = maxf(float(geo["x"]), float(geo["z"]))        # el radio que manda el tiempo de crecimiento: el mayor de la planta (la altura nace entera)
	if h.columna:
		semieje_crece = maxf(semieje_crece, float(geo["y"]))                   # 3/11 (R4): un pilar crece también de abajo arriba y manda su altura: la altura NO nace entera
	var fases: Array = fases_crece(crece, h.escala_nace, h.intervalo, semieje_crece)
	tiempo_crecimiento = tiempo_de_crecer(crece, h.escala_nace, semieje_crece)
	var ya: Dictionary = {}
	var eventos: Array = []
	var sigue: bool = h.volumen_viaja                                          # 3/11 (R1): cada paso del volumen sólido que viaja es un evento aunque no gane casillas, con TODAS las que ocupa (su solidez las lleva)
	# Con un número PAR de copias el reparto simétrico (−0,5, +0,5 pasos…) pone sus centros justo en el borde entre dos casillas, y el redondeo de coma flotante los mete a veces en la misma:
	# ᚠ×1 daba 1 casilla en vez de 2 y ᚠ×3 daba 3 en vez de 4 (auditoría D-1). El centro del reparto se corre medio paso (la primera copia, o la mitad de ellas, queda en la mano y el resto
	# a un paso entero): cada centro cae a un número entero de pasos de la mano, nunca en un borde. Con un número impar el reparto es el simétrico de siempre.
	var mitad_copias: int = floori(float(copias - 1) * 0.5)
	for i in range(copias):
		var o: Vector2 = origen + perp * (float(i - mitad_copias) * separacion)
		var di: Vector2 = d.rotated(deg_to_rad((float(i) - float(copias - 1) * 0.5) * h.dispersion))   # abanico: cada copia mira `dispersion` grados más allá que la anterior
		var primero_copia: int = eventos.size()
		for f in fases:
			_evento(eventos, ya, geo, float(f["s"]), o, di, h.retardo + float(f["t"]), sigue, i)
		if viaja > 0.0:
			var t0: float = h.retardo + float((fases.back() as Dictionary)["t"])
			# 8/12/2026: el muro que viaja (ᛁ vertical + ᛇ, o ᛜ + ᛇ) nace `adelanto` casillas por delante de la mano: la ruta se traza desde SU CUERPO, no desde la mano, o una pared a esa distancia no lo pararía
			# (el rayo acababa antes de ella pero el volumen entraba en su casilla). Las posiciones se devuelven relativas a la mano, como siempre (`_evento` vuelve a sumar el adelanto).
			var adel_m: float = Lanzador3D.GeometriaV2.adelanto(geo) * cas if (sigue and Hechizo.MURO_VIAJA_CON_FLECHA) else 0.0
			var recorrido: Array = camino(o + di * adel_m, di, viaja, rebotes)
			if adel_m > 0.0:
				for paso_r in recorrido:
					paso_r["p"] = (paso_r["p"] as Vector2) - (paso_r["d"] as Vector2) * adel_m
			# 19/12/2026 (tierra_identidad, lámina 2 «El muro que cae a la sima», aceptada): el muro de TIERRA que viaja PESA: en cuanto pasa sobre una sima cae dentro y ahí acaba su
			# viaje (la rellena: `_materia_solido`). Si ya nace sobre la sima, no viaja. Un segundo muro pasa por encima de lo rellenado y cae en la fila siguiente.
			var cayo: bool = _cae_en_sima(eventos, primero_copia)
			if cayo:
				recorrido = []
			for j in range(recorrido.size()):
				var paso: Dictionary = recorrido[j]
				var antes_ev: int = eventos.size()
				_evento(eventos, ya, geo, 1.0, paso["p"], paso["d"], t0 + float(j + 1) / vel, sigue, i)
				if _cae_en_sima(eventos, antes_ev):
					recorrido = recorrido.slice(0, j + 1)
					cayo = true
					break
			# El trazo (`camino`) se corta en el BORDE de la sima (el vacío lo para): si el muro de tierra acaba justo delante de una, da un paso más y cae dentro.
			if not cayo and h.elemento == "tierra" and h.solidez > 0.0:
				var ult: Dictionary = recorrido.back() if not recorrido.is_empty() else {"p": o, "d": di}
				# Sigue por encima de lo ya rellenado (losas de tierra) hasta la primera casilla de sima; si topa con otra cosa, nada.
				for k_mas in range(1, 4):
					var p_mas: Vector2 = (ult["p"] as Vector2) + (ult["d"] as Vector2) * cas * float(k_mas)
					var antes_mas: int = eventos.size()
					_evento(eventos, ya, geo, 1.0, p_mas, ult["d"], t0 + float(recorrido.size() + 1) / vel, sigue, i)
					if _cae_en_sima(eventos, antes_mas):
						recorrido.append({"p": p_mas, "d": ult["d"]})
						break
					# (las posiciones del trazo van algo por detrás del cuerpo: el primer paso extra puede caer aún en la casilla de antes, firme)
					# 20/12: SOLO por encima de losas de tierra (antes bastaba con «no sólida» y el muro seguía 3 casillas por el suelo normal: lo cazó prueba_reglas_glifos).
					var previas: Array = []
					if k_mas == 1 and antes_mas > 0:
						previas = ((eventos[antes_mas - 1] as Dictionary).get("ocupa", (eventos[antes_mas - 1] as Dictionary)["celdas"]) as Array)
					var sobre_losas: bool = eventos.size() > antes_mas
					var alguna_losa: bool = false
					for k_ev in range(antes_mas, eventos.size()):
						for c_ev in ((eventos[k_ev] as Dictionary).get("ocupa", (eventos[k_ev] as Dictionary)["celdas"]) as Array):
							var ce: Vector2i = c_ev
							if Terreno3D.plataformas_tierra.has(ce):
								alguna_losa = true
							elif not previas.has(ce):
								sobre_losas = false
					if sobre_losas and not alguna_losa and k_mas == 1:
						eventos.resize(antes_mas)          # el paso extra cayó aún en la casilla de antes: no se repite su materia, solo se mira la siguiente
						continue
					if sobre_losas and alguna_losa:
						recorrido.append({"p": p_mas, "d": ult["d"]})
						continue
					eventos.resize(antes_mas)
					break
			if not golpes_camino.is_empty():
				var fin: Dictionary = recorrido.back() if not recorrido.is_empty() else {"p": o, "d": di}
				eventos.append({"t": t0 + float(recorrido.size()) / vel, "celdas": [], "pos": fin["p"], "dir": fin["d"], "golpes": golpes_camino.duplicate()})
			# 3/11 · R2 (decisión de Pablo: «ᛃ sobre cualquier cosa que viaja = el camino incluye la VUELTA»): el volumen que viaja y `retorna` deshace su ruta hasta la mano. El tramo de vuelta es un tramo nuevo
			# (vuelve a golpear a todos lo que cruza, y su solidez lo sigue) pero NO repite la materia: el fuego o el agua ya quedaron en la ida. La dirección del dibujo (`dir`) es la de siempre; `mueve` es hacia dónde va.
			if h.retorna and not recorrido.is_empty():
				var t_ida: float = t0 + float(recorrido.size()) / vel
				var puntos: Array = [{"p": o, "d": di}] + recorrido
				for k in range(1, puntos.size()):
					var destino: Dictionary = puntos[puntos.size() - 1 - k]
					var desde: Dictionary = puntos[puntos.size() - k]
					var sentido: Vector2 = ((destino["p"] as Vector2) - (desde["p"] as Vector2))
					sentido = sentido.normalized() if sentido.length() > 0.001 else -(desde["d"] as Vector2)
					var cs_vuelta: Array = _celdas_del_volumen(geo, destino["p"] as Vector2, di)
					var ev_vuelta: Dictionary = {"t": t_ida + float(k) / vel, "celdas": cs_vuelta, "pos": destino["p"], "dir": di, "mueve": sentido, "vuelta": true}
					if sigue:
						ev_vuelta["ocupa"] = cs_vuelta
						ev_vuelta["copia"] = i
					eventos.append(ev_vuelta)
		if sigue:
			var t_fin: float = 0.0
			for k in range(primero_copia, eventos.size()):
				t_fin = maxf(t_fin, float((eventos[k] as Dictionary)["t"]))
			for k in range(primero_copia, eventos.size()):
				if (eventos[k] as Dictionary).has("ocupa"):
					(eventos[k] as Dictionary)["fin"] = t_fin
	eventos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
	if eventos.size() > MAX_EVENTOS_V2:
		eventos.resize(MAX_EVENTOS_V2)
	return eventos


## A qué velocidad (m/s = casillas/s) se desplaza lo que viaja: `velocidad`, o la de siempre (8) si el hechizo no la fija.
func _velocidad_viaje() -> float:
	return h.velocidad if h.velocidad > 0.0 else Hechizo.VELOCIDAD_VIAJE_DEFECTO


## Cuánto tarda (s) en llegar a su tamaño entero lo que crece `crece` m/s de RADIO (ESPEC §1.3) desde `escala_nace` × `semieje` hasta `semieje` m: (semieje − semieje × escala_nace) / crece.
## Antes (hasta el 24/10) `crece` era una fracción de escala por segundo: (1 − escala_nace) / crece, igual para un volumen de 0,2 m que para uno de 3 m. Sin `crece`: 0.
static func tiempo_de_crecer(crece: float, escala_nace: float, semieje: float) -> float:
	if crece <= 0.0:
		return 0.0
	return maxf(semieje - semieje * escala_nace, 0.0) / crece


## Fases de crecimiento en planta: [{t, s}] con s de `escala_nace` a 1, repartidas en MUESTRAS_CRECE_V2 pasos iguales del tiempo de crecimiento (el radio crece LINEAL a `crece` m/s). Sin `crece`: una sola
## fase al 100 % en t = 0. `semieje` es el radio entero en m (el mayor de la planta): con 1 m es el tiempo «de referencia». `eventos_de` solo guarda las fases en que el volumen gana una casilla
## nueva (las que no cambian nada no dejan tanda), así que muestrear fino no llena de eventos: es lo que hace que el volumen vuelva a rasterizar justo cuando su radio cruza una casilla.
## (`_intervalo` ya no limita las fases: se conserva solo para no romper a quien llama con tres argumentos.)
static func fases_crece(crece: float, escala_nace: float, _intervalo: float, semieje: float = 1.0) -> Array:
	if crece <= 0.0:
		return [{"t": 0.0, "s": 1.0}]
	var fases: Array = []
	var total: float = tiempo_de_crecer(crece, escala_nace, semieje)
	var paso: float = maxf(total / float(MUESTRAS_CRECE_V2), PASO_CRECE_MIN_S)
	var t: float = 0.0
	while t < total - 0.001:
		fases.append({"t": t, "s": minf(1.0, escala_nace + (1.0 - escala_nace) * t / maxf(total, 0.0001))})
		t += paso
	fases.append({"t": total, "s": 1.0})
	return fases


## Añade la tanda de casillas del volumen a escala `s` (en planta) centrado en `pos`, sin las que ya tenía un evento anterior.
func _evento(eventos: Array, ya: Dictionary, geo: Dictionary, s: float, pos: Vector2, d: Vector2, t: float, con_ocupa: bool = false, copia: int = 0) -> void:
	var gs: Dictionary = geo.duplicate()
	gs["x"] = float(geo["x"]) * s
	gs["z"] = float(geo["z"]) * s
	var nuevas: Array = []
	var todas_en_mapa: Array = []
	var lista_celdas: Array = _celdas_de_paso(gs, pos, d) if con_ocupa else Lanzador3D.GeometriaV2.celdas(gs, pos, d, Terreno3D.casilla)
	for c in lista_celdas:
		var cc: Vector2i = c
		if not Lanzador3D.en_mapa(cc):
			continue
		todas_en_mapa.append(cc)
		if not ya.has(cc):
			ya[cc] = true
			nuevas.append(cc)
	if con_ocupa:
		# R1: el volumen sólido que viaja deja un evento en CADA paso (aunque no gane casillas) con todas las que ocupa en él: su SolidezV2 se mueve con ellas
		eventos.append({"t": t, "celdas": nuevas, "pos": pos, "dir": d, "ocupa": todas_en_mapa, "copia": copia})
	elif not nuevas.is_empty():
		eventos.append({"t": t, "celdas": nuevas, "pos": pos, "dir": d})


## 19/12/2026 (tierra_identidad, lámina 2): ¿algún evento desde `desde` pone TIERRA sólida sobre una casilla de sima (vacío sin losa)? Entonces el muro cae ahí. Apunta la cota del
## borde (los pies de quien lanza, en el momento de lanzar) a la que quedará el relleno.
func _cae_en_sima(eventos: Array, desde: int) -> bool:
	if h == null or h.elemento != "tierra" or lanz == null or h.solidez <= 0.0:
		return false
	for k in range(desde, eventos.size()):
		var ev: Dictionary = eventos[k]
		for c in (ev.get("ocupa", ev["celdas"]) as Array):
			var cc: Vector2i = c
			if Terreno3D.en_mapa(cc) and Terreno3D.es_vacio(cc) and not Terreno3D.plataformas_tierra.has(cc):
				if _cota_borde == INF:
					_cota_borde = (lanz.jugador as Node3D).global_position.y if lanz.jugador != null else Terreno3D.alto_suelo
				return true
	return false


## Las casillas del volumen (a su escala entera) centrado en `pos` mirando a `d`, sin las que quedan fuera del mapa: lo que ocupa en ese paso de su ruta.
func _celdas_del_volumen(geo: Dictionary, pos: Vector2, d: Vector2) -> Array:
	var r: Array = []
	for c in _celdas_de_paso(geo, pos, d):
		if Lanzador3D.en_mapa(c as Vector2i):
			r.append(c)
	return r


## 3/11 (R1): las casillas del volumen centrado en `pos` SIN la propia casilla de `pos` cuando el centro del volumen va más de media casilla por delante (ᛜ + ᛁ: el muro nace una casilla delante de quien lanza). `GeometriaV2.celdas`
## mete siempre la casilla de `pos` (para la esfera base es su centro); en un muro es la de quien lanza, y un volumen que se desplaza no debe arrastrarla consigo. Un volumen quieto no pasa por aquí: no cambia.
func _celdas_de_paso(gs: Dictionary, pos: Vector2, d: Vector2) -> Array:
	var cas: float = Terreno3D.casilla
	var r: Array = Lanzador3D.GeometriaV2.celdas(gs, pos, d, cas)
	var avance: float = Lanzador3D.GeometriaV2.adelanto(gs)
	if avance < 0.5:
		return r
	var c0 := Vector2i(int(floorf(pos.x / cas)), int(floorf(pos.y / cas)))
	var dn: Vector2 = d.normalized() if d.length() > 0.001 else Vector2.RIGHT
	var rel: Vector2 = (Vector2((float(c0.x) + 0.5) * cas, (float(c0.y) + 0.5) * cas) - pos) / cas
	var lz: float = rel.dot(dn) - avance
	var lx: float = rel.dot(dn.orthogonal())
	var sx: float = maxf(float(gs["x"]), 0.0001)
	var sz: float = maxf(float(gs["z"]), 0.0001)
	if (lz * lz) / (sz * sz) + (lx * lx) / (sx * sx) <= 1.0:
		return r
	r.erase(c0)
	return r


## El camino del desplazamiento: una posición por casilla recorrida, [{p: Vector2, d: Vector2}], SIN la de partida. Lo traza `trazar` (para
## en casillas sólidas, barreras y objetos que reaccionan; rebota `rebotes` veces), así que viajar y rebotar es lo MISMO que una flecha.
func camino(origen: Vector2, d: Vector2, viaja: float, rebotes: int, atraviesa: bool = false) -> Array:
	var cas: float = Terreno3D.casilla
	var res: Array = []
	golpes_camino = []
	_celda_tope = SIN_TRAMO
	_trazo_completo = false
	if lanz.mundo == null:
		for k in range(1, int(floorf(viaja)) + 1):
			res.append({"p": origen + d * cas * float(k), "d": d})
		return res
	var inicio := Vector3(origen.x, Lanzador3D.y_pies(Lanzador3D.celda_de(Vector3(origen.x, 0.0, origen.y))) + Terreno3D.ALTO_NIVEL * 0.5, origen.y)
	var altura_antes: int = lanz.altura
	var tr: Dictionary = lanz.trazar(inicio, Vector3(d.x, 0.0, d.y), viaja * cas, 0, data, atraviesa, rebotes, false, h)
	lanz.altura = altura_antes
	var recorrido: float = 0.0
	var siguiente: float = cas
	for tramo in tr["tramos"]:
		_celda_tope = tramo.get("celda_choque", SIN_TRAMO)
		var a: Vector3 = tramo["desde"]
		var b: Vector3 = tramo["hasta"]
		var largo: float = a.distance_to(b)
		var dd := Vector2((tramo["dir"] as Vector3).x, (tramo["dir"] as Vector3).z)
		while siguiente <= recorrido + largo + 0.001:
			var q: Vector3 = a.lerp(b, (siguiente - recorrido) / maxf(largo, 0.0001))
			res.append({"p": Vector2(q.x, q.z), "d": dd})
			siguiente += cas
		recorrido += largo
		for gp in tramo["golpes"]:
			golpes_camino.append({"obj": gp["obj"], "punto": gp["punto"], "dir": tramo["dir"], "desde": tramo["desde"]})
	# Si el trazo se cortó entre dos casillas (un objeto, una pared), el volumen llega hasta ese punto: ahí es donde «impacta».
	var fin3: Vector3 = tr["fin"]
	var fin2 := Vector2(fin3.x, fin3.z)
	_trazo_completo = origen.distance_to(fin2) >= viaja * cas - 0.001
	var hacia_atras := Vector2(((tr["tramos"] as Array).back() as Dictionary)["dir"].x, ((tr["tramos"] as Array).back() as Dictionary)["dir"].z)
	for _k in range(8):                                   # `trazar` acaba unos centímetros DENTRO de la casilla sólida que lo para: el volumen se queda delante
		if not Lanzador3D.celda_solida(Lanzador3D.celda_de(Vector3(fin2.x, 0.0, fin2.y)), 0):
			break
		fin2 -= hacia_atras * cas * 0.1
	var ultima: Vector2 = (res.back()["p"] as Vector2) if not res.is_empty() else origen
	if fin2.distance_to(ultima) > cas * 0.05:
		var tramos: Array = tr["tramos"]
		var dir_fin := Vector2(((tramos.back() as Dictionary)["dir"] as Vector3).x, ((tramos.back() as Dictionary)["dir"] as Vector3).z)
		res.append({"p": fin2, "d": dir_fin})
	return res


## Cuánto vive lo que nace en esta tanda (§0.3): la vida que calculó `_materializar`, o `defecto` si el hechizo no declara ninguna (persiste = permanencia = 0).
static func _vida(ctx: Dictionary, defecto: float) -> float:
	var v: float = float(ctx.get("vida", -1.0))
	return defecto if v < 0.0 else v


## SÓLIDO: un cuerpo con colisión por casilla × niveles. Pisable (`pisable`): el bloque de tierra de siempre, que sube `Terreno3D.alturas`
## y hace de presa del agua; si no, una casilla bloqueada. Dura `persiste` s (el hielo, por tanto, se «derrite» al acabar: el bloque se hunde). Si el
## elemento deja estado de suelo (`deja`: el hielo hiela el agua que cubre), se marca ANTES de construir (H4: con un bloque encima no se marca).
func _materia_solido(ctx: Dictionary) -> int:
	var rune: RuneData = ctx["data"]
	var persiste: float = _vida(ctx, Lanzador3D.DURACION_TIERRA)
	var puestos: int = 0
	for c in ctx["celdas"]:
		var cc: Vector2i = c
		if rune.deja != "":
			_marcar(String(ctx["elemento"]), cc)
		if rune.pisable:
			var opc: Dictionary = {"resta": persiste, "color": rune.color.darkened(0.15), "v2": true, "apilar": int(ctx["niveles"]), "elemento": String(ctx["elemento"])}
			opc["sfx_persistencia"] = true
			opc["sfx_linaje"] = linaje
			opc["sobre_cornisa"] = Lanzador3D.POSICION_SOBRE_CORNISA and h.glifos.has("posicion")      # 27/12/2026 (MS-1044): con Posición el bloque se puede levantar encima de una cornisa
			opc.merge(perfil_solido(cc, ctx))
			# 19/12/2026 (lámina 0 de tierra_identidad): la tierra no cuaja en el agua, SE HUNDE a la vista (una vez por casilla y hechizo: el muro que viaja pasa por muchas).
			# 19/12/2026 (lámina 2): sobre la SIMA el muro de tierra cae y la RELLENA: una losa pisable a la cota del borde, que dura lo que una losa del tramo.
			if String(ctx["elemento"]) == "tierra" and Lanzador3D.en_mapa(cc) and Terreno3D.es_vacio(cc) and not Terreno3D.plataformas_tierra.has(cc) and not lanz.losa_en_camino(cc):
				var cota: float = _cota_borde if _cota_borde != INF else ((lanz.jugador as Node3D).global_position.y if lanz.jugador != null else Terreno3D.alto_suelo)
				var una: Array[Vector2i] = [cc]
				lanz.levantar_plataforma_tierra(una, maxf(GlifoSuelo.vida_de(GlifoSuelo.Caso.PLATAFORMA_TIERRA, h), GlifoSuelo.RELLENO_SIMA_MIN_S), cota, GlifoSuelo.TRAMO_EMERGE_S)
				GlifoSuelo.efecto_asentar(lanz, cc, cota)
				if lanz.mundo is Node3D:
					VfxPuzle3D.polvo(lanz.mundo as Node3D, Terreno3D.centro_de(cc, cota) + Vector3(0.0, 0.1, 0.0), 0.8)
				PlayLog.event("muro_tierra_rellena_sima", {"celda": [cc.x, cc.y]})
				puestos += 1
				continue
			if String(ctx["elemento"]) == "tierra" and Lanzador3D.en_mapa(cc) and Lanzador3D.es_agua(cc) and not lanz.pozas_tapables.has(cc) and not Terreno3D.plataformas_tierra.has(cc):
				if not _hundidas.has(cc):
					_hundidas[cc] = true
					TierraHundida.hundir(lanz, cc, Terreno3D.casilla * 0.8, "losa")
				continue
			for _k in range(int(ctx["niveles"])):
				if lanz.construir_tierra(cc, true, opc):
					puestos += 1
		elif Lanzador3D.en_mapa(cc) and not Lanzador3D.es_agua(cc) and not Lanzador3D.bloqueada(cc):
			Lanzador3D.bloquear_celda(cc)
			_liberar_luego(cc, persiste)      # la casilla se libera aunque este nodo ya no exista
			puestos += int(ctx["niveles"])
	if puestos > 0 and not rune.pisable:
		SonidoPersistencia3D.temporal(lanz.mundo, String(ctx["elemento"]), ctx["origen"], persiste, linaje)
	return puestos


## 29/10 (Pablo, laboratorio de geometrías: «con el sólido crea formas que se parezcan a la geometría»): el DIBUJO de cada bloque sigue el perfil del elipsoide.
## Las casillas del centro, enteras; las del borde, más estrechas (hasta PERFIL_BORDE_XZ) y desplazadas hacia dentro, y un poco más bajas (PERFIL_BORDE_Y), así un
## muro ancho sale curvo y una losa larga, redondeada. La colisión y la altura que se pisa no cambian (la casilla sigue entera). Un volumen de una casilla no cambia.
const PERFIL_BORDE_XZ: float = 0.7
const PERFIL_BORDE_Y: float = 0.85

## {"escala": Vector3, "desplaza": Vector3} del bloque de la casilla `c` dentro del volumen de `ctx` (centro `origen`, dirección `dir`, semiejes `g` en casillas).
static func perfil_solido(c: Vector2i, ctx: Dictionary) -> Dictionary:
	var cas: float = Terreno3D.casilla
	var o: Vector3 = ctx["origen"]
	var d3: Vector3 = ctx["dir"]
	var d := Vector2(d3.x, d3.z)
	d = d.normalized() if d.length() > 0.001 else Vector2.RIGHT
	var g: Dictionary = ctx["g"]
	var sx: float = maxf(float(g["x"]), 0.5)
	var sz: float = maxf(float(g["z"]), 0.5)
	var rel: Vector2 = (Vector2((float(c.x) + 0.5) * cas, (float(c.y) + 0.5) * cas) - Vector2(o.x, o.z)) / cas
	# 31/10 (REV 01, Pablo: «la tierra, geometrías coherentes con los ejes X y Z»): el centro del elipsoide está `GeometriaV2.adelanto(g)` casillas por delante de `origen` (como en `celdas`);
	# antes se medía desde `origen` y una losa larga en Z salía con el fondo recortado como si fuera borde y la parte de atrás entera.
	# (Lo que aplica un proyectil al pararse ya va CENTRADO en el punto, `_celdas_en`: ahí no hay adelanto.)
	var lz: float = rel.dot(d) - (0.0 if bool(ctx.get("impacto", false)) else Lanzador3D.GeometriaV2.adelanto(g))
	var lx: float = rel.dot(d.orthogonal())
	# 27/12/2026 (MS-1021): un muro de ancho PAR en un punto tiene su centro ENTRE sus dos casillas centrales, no en el punto apuntado: sin esto un bloque salía entero y el otro recortado
	if Lanzador3D.GeometriaV2.es_muro_en_punto(g) and Lanzador3D.GeometriaV2.ancho_muro_casillas(float(g["x"])) % 2 == 0:
		var c0: Vector2i = Terreno3D.celda_de(o)
		var fwd: Vector2i = Vector2i(int(signf(d.x)), 0) if absf(d.x) >= absf(d.y) else Vector2i(0, int(signf(d.y)))
		var lat := Vector2i(-fwd.y, fwd.x)
		var medio: Vector2 = Vector2(c0) + Vector2(0.5, 0.5) + Vector2(lat) * (0.5 * Lanzador3D.GeometriaV2.lado_par_muro(Vector2(o.x, o.z) / cas, c0, lat))
		var rel_m: Vector2 = Vector2(float(c.x) + 0.5, float(c.y) + 0.5) - medio
		rel = rel_m
		lz = rel_m.dot(d)
		lx = rel_m.dot(d.orthogonal())
	var r2: float = (lx * lx) / (sx * sx) + (lz * lz) / (sz * sz)
	if r2 <= 0.0001 or (sx <= 0.5 and sz <= 0.5):
		return {}
	var k: float = sqrt(clampf(1.0 - r2, 0.0, 1.0))            # 1 en el centro, 0 en el borde del elipsoide
	var exz: float = lerpf(PERFIL_BORDE_XZ, 1.0, k)
	var ey: float = lerpf(PERFIL_BORDE_Y, 1.0, k)
	var hacia_centro: Vector2 = -rel.normalized() * cas * (1.0 - exz) * 0.5 * 0.94
	return {"escala": Vector3(exz, ey, exz), "desplaza": Vector3(hacia_centro.x, -Terreno3D.ALTO_NIVEL * (1.0 - ey) * 0.5, hacia_centro.y)}


## 23/12/2026 (Pablo: «No habría que tener miedo a que una solución a un puzzle no sea "usar el mecanismo del agua" que se ha preparado y directamente llenamos una piscina. Romper el juego
## también es divertido»; «Intentemos que el agua deje presencia en pozos de agua»). Todo hechizo de agua que cae en un pozo (`Terreno3D.es_hueco_cauce`: cuenca o cauce hondo) deja en él agua que
## se queda, según lo que ha costado: `POZO_U3_POR_TINTA` u³ por punto de tinta, y nunca menos que el agua de su volumen. Fuera de los pozos no cambia nada.
static var POZO_U3_POR_TINTA: float = 0.5

func _agua_por_tinta() -> float:
	return h.coste_tinta * POZO_U3_POR_TINTA / float(copias_de_proyectil(h))


static func echar_en_pozo(celdas: Array, volumen: float) -> void:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null or celdas.is_empty():
		return
	# El pozo entero (las casillas hundidas que se tocan por un lado) retiene el agua, no solo donde cae.
	var visto: Dictionary = {}
	var cola: Array = celdas.duplicate()
	while not cola.is_empty() and visto.size() < 400:
		var c: Vector2i = cola.pop_back()
		if visto.has(c) or not Terreno3D.en_mapa(c) or not Terreno3D.es_hueco_cauce(c):
			continue
		visto[c] = true
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			cola.append(c + d)
	sim.retener_pozo(visto.keys())
	for c in celdas:
		sim.anadir(Lanzador3D.centro_de(c as Vector2i, Terreno3D.alto_agua), volumen / float(celdas.size()), Terreno3D.casilla * 0.5)


## LÍQUIDO: agua en la simulación proporcional al volumen del elipsoide (`Sigils.volumen_agua_v2`, casillas³ × casilla³ = u³), repartido a partes iguales entre las casillas libres. Cada
## casilla echa su parte en T_LLENADO_V2 s y se apaga sola (fuente_en + limitar_fuente). Si la casilla ya tenía un manantial (un río, un surtidor) NO se
## pisa: ahí el agua se añade de golpe (anadir). El agua no se apila: los niveles no cuentan (el volumen ya los lleva), y H4 sigue: nada sobre tierra.
func _materia_liquido(ctx: Dictionary) -> int:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null:
		return 0
	var libres: Array = []
	for c in ctx["celdas"]:
		if not Lanzador3D.bloqueada(c as Vector2i) and Terreno3D.altura_magia(c as Vector2i) < 1:
			libres.append(c)
	if libres.is_empty():
		return 0
	var volumen: float = Sigils.volumen_agua_v2(ctx["g"])
	if h.toque:
		volumen = Sigils.VOLUMEN_AGUA_BASE_V2      # 7/12/2026 (Pablo, D02): el toque de agua echa la cantidad base de siempre (la de la esfera sin glifos), aunque su volumen dibujado cubra la casilla
		if not h.glifos.is_empty():
			volumen *= h.potencia                 # 27/12/2026 (MS-1020): el toque con apoyo de Carga echa más agua (`potencia` vale 1 sin Carga). Sin glifos no se toca, tampoco con la sobrecarga
	if lanz != null and h.solidez > 0.0 and h.glifos_linea() > 0 and not h.viaja:
		volumen = minf(volumen, lanz.limite_agua_muro)
	var total: float = volumen * pow(Terreno3D.casilla, 3.0) * float(ctx.get("fraccion", 1.0)) * FACTOR_AGUA_HECHIZO   # R3: copias y tandas reparten el volumen
	var n_ocupa: int = libres.size()
	if MURO_AGUA_HACIA_DELANTE and lanz != null and h.solidez > 0.0 and h.glifos_linea() > 0 and not h.viaja:
		libres = _casillas_agua_delante(libres, ctx["dir"] as Vector3)      # 21/11: el muro moja hacia delante, no a los dos lados
	var parte: float = total / float(libres.size())
	var pozos: Array = libres.filter(func(c: Variant) -> bool: return Terreno3D.es_hueco_cauce(c as Vector2i))
	if not pozos.is_empty():
		var toca: float = float(pozos.size()) / float(libres.size())
		var al_pozo: float = maxf(total, _agua_por_tinta() * float(ctx.get("fraccion", 1.0))) * toca
		_despues(tiempo_caida(ctx["g"]), func() -> void: echar_en_pozo(pozos, al_pozo))
		libres = libres.filter(func(c: Variant) -> bool: return not pozos.has(c))
		if libres.is_empty():
			return n_ocupa
	# El agua entra en la simulación cuando la masa del VFX por estado ha caído (t_caida); la solidez, si hay, protege desde el principio.
	var echar: Callable = func() -> void:
		for c in libres:
			var cc: Vector2i = c
			if sim.caudal_en(cc) > 0.0 or sim.volumen_restante(cc) != INF:
				sim.anadir(Lanzador3D.centro_de(cc, Terreno3D.alto_agua), parte, Terreno3D.casilla * 0.5)
			else:
				sim.fuente_en(cc, parte / T_LLENADO_V2)
				sim.limitar_fuente(cc, parte)
				sim.marcar_hechizo(cc)             # solo donde NO había manantial: es agua de hechizo en suelo llano, la que se absorbe si queda en película
	_despues(tiempo_caida(ctx["g"]), echar)
	_registrar_charco(libres, tiempo_caida(ctx["g"]))
	return n_ocupa


## 21/11 (Pablo: «el muro de agua moja hacia delante»): el agua de un MURO (barrera + ᛁ) no cae en las casillas del propio muro, repartida a los dos lados: cae en la franja de delante, coherente con la
## lámina que rompe hacia delante. Cada casilla del muro se desplaza `MURO_AGUA_ADELANTO_CAS` casillas en la dirección del lanzamiento (sin repetir, solo casillas libres y en mapa; si delante no hay sitio,
## se queda la casilla original). Nunca hay MÁS casillas que las del muro (el tope de legibilidad: el mismo volumen de agua, ni más casillas mojadas ni más extensas) y el volumen total no cambia.
const MURO_AGUA_HACIA_DELANTE: bool = true
const MURO_AGUA_ADELANTO_CAS: int = 1       ## casillas que se desplaza hacia delante la casilla donde cae el agua del muro
func _casillas_agua_delante(libres: Array, dir: Vector3) -> Array:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.001:
		return libres
	d = d.normalized()
	var cas: float = Terreno3D.casilla
	var res: Array = []
	for c in libres:
		var p: Vector3 = Terreno3D.centro_de(c as Vector2i) + d * cas * float(MURO_AGUA_ADELANTO_CAS)
		var q: Vector2i = Terreno3D.celda_de(p)
		if not Lanzador3D.en_mapa(q) or Lanzador3D.bloqueada(q) or Terreno3D.altura_magia(q) >= 1:
			q = c as Vector2i
		if not res.has(q):
			res.append(q)
	return res


## B5: el charco que deja un hechizo de agua, como zona de cruce (fuego por agua = vapor, rayo por agua = descarga). Una ZonaV2 sin pulso (no es zona de `_zonas_v2`: las pruebas y el limo cuentan esas)
## guardada en `Lanzador3D.zonas_cruce`; dura lo que tarda el agua en caer más `ZONA_AGUA_S`. El agua real sigue siendo la simulación; esto es solo para que otro hechizo sepa que hay agua DE HECHIZO aquí.
func _registrar_charco(celdas: Array, t_caida: float) -> void:
	var z := Lanzador3D.ZonaV2.new()
	z.lanz = lanz
	z.elemento = "agua"
	z.vida = t_caida + ZONA_AGUA_S
	for c in celdas:
		z.celdas[c] = true
	var l: Lanzador3D = lanz
	l.mundo.add_child(z)
	l.zonas_cruce.append(z)
	SonidoPersistencia3D.registrar_despues(z, z.elemento, linaje, t_caida)
	z.tree_exited.connect(HechizoVivo._olvidar.bind(weakref(l), z))


## PLASMA: una zona que hiere mientras dura (`persiste` s) y deja su estado de suelo (`deja`). Prende lo que arda: los reactivos (Reactivo3D) de
## sus casillas reciben el golpe del elemento UNA vez. Quien entra recibe el golpe entero; luego, un pulso de `dano_periodico` × `intervalo` cada `intervalo`.
func _materia_plasma(ctx: Dictionary) -> int:
	return _abrir_zona(ctx)


## ENERGÍA: una descarga instantánea sobre el volumen que además RECORRE el agua y los conductores conectados a él (la búsqueda de EmisorRayo3D).
## Golpea una vez a todo lo que esté en esas casillas (enemigos y reactivos: un tótem de rayo se activa).
func _materia_energia(ctx: Dictionary) -> int:
	var area: Dictionary = {}
	return _descarga(ctx, area)


## GAS: un campo de empuje durante `persiste` s; cada pulso empuja a quien esté dentro con `FUERZA_EMPUJE × empuje` por segundo.
func _materia_gas(ctx: Dictionary) -> int:
	return _abrir_zona(ctx)


## CAMPO: ralentiza durante `persiste` s lo que esté dentro (el `lento` de Combate3D).
func _materia_campo(ctx: Dictionary) -> int:
	return _abrir_zona(ctx)


## Abre la zona de un estado con pulsos (plasma, gas, campo): la vida es `persiste` y cada pulso llama al de PULSO_V2. Devuelve las casillas.
func _abrir_zona(ctx: Dictionary) -> int:
	var rune: RuneData = ctx["data"]
	var z := Lanzador3D.ZonaV2.new()
	z.lanz = lanz
	z.ajena = linaje != null and linaje.ajeno
	if h.muro_geo:
		z.set_meta("muro_geo", true)   # Distinguir la pared del toque en el encuentro del Canouro.
	z.sin_dano_propio = h.muro_geo or h.toque          # 27/11 (experimental: muro por geometría): el muro que lanzas no te quema a ti. 7/12/2026 (Pablo: «revisa que el fuego propio no dañe»): el TOQUE básico tampoco, ni cuando nace a tus pies (pared delante) ni si entras en su casilla
	z.rune = rune
	z.elemento = String(ctx["elemento"])
	z.dir = ctx["dir"]
	z.origen = ctx["origen"]
	z.vida = maxf(_vida(ctx, 0.0), h.intervalo)
	z.intervalo = h.intervalo
	z.dano_periodico = h.dano_periodico
	if h.toque:
		z.set_meta("toque", true)
		# 27/12/2026 (MS-1020): una zona solo lleva la runa, así que su golpe de entrada es el de un hechizo sin glifos y la Carga no pegaría más. El toque cargado guarda su Hechizo para ese golpe (`pulso_plasma`).
		if h.glifos.has("retardo"):
			var cargado: Hechizo = h.copiar()
			cargado.eventos = {}
			z.set_meta("toque_cargado", cargado)
	z.set_meta("gesto", Materia.gesto(h))
	if Lanzador3D.MuroFuego.aplica(h) and not bool(ctx.get("impacto", false)):
		var pie := z.origen
		pie.y = float(ctx.get("suelo_muro", pie.y))
		z.muro = Lanzador3D.MuroFuego.new(h, pie, z.dir)
	z.metodo_pulso = String(PULSO_V2.get(String(ctx["estado"]), ""))
	z.tocados = ctx["tocados"]                              # compartido con el resto de tandas del hechizo: el golpe entero llega una vez
	if linaje != null:
		z.llama = linaje.llama                              # 27/12 R1
	z.set_meta("ligero", Combate3D.golpe_ligero(h))         # 27/12 R2/R5: para el empujón de los pulsos de gas
	for c in ctx["celdas"]:
		z.celdas[c] = true
		if rune.deja != "" and z.muro != null:
			z._marcas[c] = true
		elif rune.deja != "":
			_marcar(z.elemento, c as Vector2i)    # el estado de suelo (quemado…) se marca al nacer, una vez por casilla
	var l: Lanzador3D = lanz                               # el callback no puede capturar `self` (este nodo se borra al acabar sus eventos) ni el lanzador (puede morir antes que la zona)
	l.mundo.add_child(z)
	l._zonas_v2.append(z)
	SonidoPersistencia3D.registrar(z, z.elemento, linaje)
	z.tree_exited.connect(HechizoVivo._olvidar.bind(weakref(l), z))
	if bool(ctx.get("impacto", false)):
		# la zona nace al PARARSE el proyectil: quien ya recibió su golpe no cobra además el pulso periódico en el mismo instante (sí los siguientes, si sigue dentro)
		var dp: float = z.dano_periodico
		z.dano_periodico = 0.0
		z.pulso()
		z.dano_periodico = dp
	else:
		z.pulso()                                          # el primer pulso es al nacer
	return (ctx["celdas"] as Array).size()


## Saca una zona o una solidez de las listas del lanzador cuando sale del árbol. Por una referencia DÉBIL: una lambda que captura el lanzador da error en el motor si el lanzador muere antes
## (cambio de escena, pruebas) aunque la lambda compruebe `is_instance_valid`, porque el error salta al llamarla.
static func _olvidar(lanzador_ref: WeakRef, nodo: Node) -> void:
	var l: Variant = lanzador_ref.get_ref()
	if l != null:
		(l as Lanzador3D)._zonas_v2.erase(nodo)
		(l as Lanzador3D).zonas_cruce.erase(nodo)
		(l as Lanzador3D)._solideces_v2.erase(nodo)


## 3/11 (diario 347): lo que ya no está en juego para un hechizo: un enemigo muerto o un reactivo CONSUMIDO. El consumido sigue ~1 s en escena disolviéndose, ya sin capa de
## colisión (el rayo de `_golpes_areas` no lo ve), pero los golpes POR GRUPO lo contaban: una flecha que salía de la casilla de una telaraña recién quemada moría ahí sin hacer nada.
static func fuera_de_juego(obj: Object) -> bool:
	if not is_instance_valid(obj):
		return true
	if obj.get("muerto") == true:
		return true
	return obj is Reactivo3D and (obj as Reactivo3D).estado == Reactivo3D.EstadoObj.CONSUMIDO


## Los nodos de un grupo cuya casilla está en `celdas` (Dictionary Vector2i -> true). Lo muerto y lo consumido no cuentan (`fuera_de_juego`).
static func nodos_en(lanzador: Lanzador3D, grupo: String, celdas: Dictionary) -> Array:
	var r: Array = []
	for n in lanzador.get_tree().get_nodes_in_group(grupo):
		if is_instance_valid(n) and not fuera_de_juego(n) and celdas.has(Lanzador3D.celda_de((n as Node3D).global_position)):
			r.append(n)
	return r


## Lo que hace una zona en cada pulso: la ZonaV2 pide aquí el método de su estado (PULSO_V2).
static func pulsar(metodo: String, lanzador: Lanzador3D, z: Lanzador3D.ZonaV2) -> void:
	match metodo:
		"pulso_plasma":
			pulso_plasma(lanzador, z)
		"pulso_gas":
			pulso_gas(lanzador, z)
		"pulso_campo":
			pulso_campo(lanzador, z)


## PULSO DE PLASMA: el golpe entero a quien entra (los reactivos arden una vez); a los que siguen dentro, un trozo del daño.
static func _en_plasma(l: Lanzador3D, z: Lanzador3D.ZonaV2, grupo: String) -> Array:
	if z.muro == null:
		return nodos_en(l, grupo, z.celdas)
	var dentro: Array = []
	for n in l.get_tree().get_nodes_in_group(grupo):
		if not n is Node3D or fuera_de_juego(n):
			continue
		var radio := 0.0
		var alto := 0.0
		if n is Combate3D:
			radio = n._radio_cuerpo()
			alto = n.altura
		elif n is Reactivo3D and is_instance_valid(n._forma_cuerpo) and n._forma_cuerpo.shape is BoxShape3D:
			var caja := (n._forma_cuerpo.shape as BoxShape3D).size
			radio = minf(caja.x, caja.z) * 0.5
			alto = caja.y
		if z.toca_muro(n.global_position, radio, alto):
			dentro.append(n)
	return dentro


static func pulso_plasma(lanzador: Lanzador3D, z: Lanzador3D.ZonaV2, solo_cuerpos: bool = false) -> void:
	if z.muro != null and z.tramo <= 0.0:
		return
	if not solo_cuerpos:
		_objetos_plasma(lanzador, z)
		if z.muro != null:
			return
	var d: Vector3 = z.dir
	for e in _en_plasma(lanzador, z, "combate3d"):
		if not is_instance_valid(e) or bool(e.get("muerto")):
			continue
		if z.muro != null:
			var id: int = e.get_instance_id()
			if z.edad < float(z._siguiente.get(id, 0.0)):
				continue
			z._siguiente[id] = z.edad + z.intervalo - 0.00001
		if z.tocados.has(e.get_instance_id()):
			# El impacto que el escudo paró deja su zona, y sus pulsos entran por aquí directos a `receive_damage` (no por `on_spell_hit`): sin esta
			# consulta el escudo ardiendo no protegía de su propio campo de llamas (el goblin perdía 10 cada 0,25 s). Si el escudo cubre de frente, no hay daño.
			if e.has_method("escudo_cubre") and bool(e.call("escudo_cubre", d)):
				continue
			# E1 (28/10): el limo teñido de ESTE elemento no se quema en su propia llama (si ya es grande, le cura).
			if e.has_method("absorbe_pulso") and bool(e.call("absorbe_pulso", z.elemento, z.dano_periodico * z.intervalo)):
				continue
			var r_pulso: float = float(e.call("multiplicador", z.elemento)) if e.has_method("multiplicador") else 1.0       # 29/10 (DANO_Y_TINTA): el daño continuo pasa por R, no por la defensa
			_quemar(z, e, Dano.continuo(z.dano_periodico * z.intervalo, r_pulso))
		else:
			z.tocados[e.get_instance_id()] = true
			lanzador._golpear(e, z.rune, d, (e as Node3D).global_position, 0, false, z.origen, (z.get_meta("toque_cargado") as Hechizo) if z.has_meta("toque_cargado") else null)      # 27/12/2026 (MS-1020)
	if z.dano_periodico > 0.0 and not z.ajena and not z.sin_dano_propio:
		var quitado: float = golpe_propio(lanzador, z.celdas, z.elemento, z.edad, not z.avisada_jugadora)
		if quitado > 0.0:
			z.avisada_jugadora = true


## 27/12: el daño de un pulso de plasma a un enemigo. R1: la llama con tope (`LLAMA_TOPE` por enemigo y lanzamiento; no los jefes). R2: con `DERRIBO_FIRME` es daño continuo (no corta, y huye del fuego).
static func _quemar(z: Lanzador3D.ZonaV2, e: Node, puntos: float) -> void:
	var llama: bool = z.elemento == "fuego" or z.elemento == "magma"
	var con_tope: bool = llama and Balance.LLAMA_CON_TOPE and e.has_method("llama_con_tope") and bool(e.call("llama_con_tope"))
	var id: int = e.get_instance_id()
	var antes: float = 0.0
	if con_tope:
		var queda: float = Balance.LLAMA_TOPE - float(z.llama.get(id, 0.0))
		if queda <= 0.001:
			return
		puntos = minf(puntos, queda / maxf(float(e.call("factor_llama")), 0.001))
		antes = float(e.get("health"))
	var continua: bool = llama and Balance.DERRIBO_FIRME and e.has_method("llama_continua") and bool(e.call("llama_continua"))
	if continua:
		e.set("_dano_continuo", true)
	e.call("receive_damage", puntos)
	if continua:
		e.set("_dano_continuo", false)
	if con_tope:
		z.llama[id] = float(z.llama.get(id, 0.0)) + maxf(0.0, antes - float(e.get("health")))      # solo cuenta lo que se aplica


static func _objetos_plasma(lanzador: Lanzador3D, z: Lanzador3D.ZonaV2) -> void:
	var d: Vector3 = z.dir
	# 28/10 (Gruta Batida): también lo inflamable que no es Reactivo3D (la cuerda que sostiene un puente, un barril): la llama que nace encima lo prende.
	var objetos: Array = _en_plasma(lanzador, z, "reactivo3d")
	for grupo in [Reactivo3D.GRUPO_ARDE, GRUPO_TOCABLE]:
		for obj in _en_plasma(lanzador, z, grupo):
			if not objetos.has(obj) and obj.has_method("on_spell_hit"):
				objetos.append(obj)
	for obj in objetos:
		if z.tocados.has(obj.get_instance_id()):
			continue
		z.tocados[obj.get_instance_id()] = true
		_golpe_de_zona(lanzador, z, obj, d)


## 21/12: el golpe de una zona a un objeto. La zona no lleva el Hechizo, solo su forma (meta `gesto`, `_abrir_zona`): se deja dicha para que el objeto la lea (`Lanzador3D.gesto_del_golpe`).
static func _golpe_de_zona(lanzador: Lanzador3D, z: Lanzador3D.ZonaV2, obj: Node, d: Vector3) -> void:
	Lanzador3D.ultimo_gesto = String(z.get_meta("gesto", ""))
	lanzador._golpear(obj, z.rune, d, (obj as Node3D).global_position, 0, false, z.origen)
	Lanzador3D.ultimo_gesto = ""


## B7: el daño de una zona o descarga de TU hechizo sobre ti, si estás dentro de sus `celdas` y ya pasó la gracia (`edad_s` desde que lanzaste). Va por `Jugador3D.dano_ambiental` (invulnerabilidad,
## defensa, viñeta, HUD; sin empujón ni hitstop). `con_rotulo`: el «¡Te quemas!» solo sale la primera vez por zona. Devuelve lo que te quitó (0 si nada).
static func golpe_propio(lanzador: Lanzador3D, celdas: Dictionary, elemento: String, edad_s: float, con_rotulo: bool = true) -> float:
	if not FUEGO_AMIGO or edad_s < GRACIA_PROPIA_S or lanzador == null or not is_instance_valid(lanzador):
		return 0.0
	var j: Node3D = lanzador.jugador
	if j == null or not is_instance_valid(j) or not j.has_method("dano_ambiental") or not celdas.has(Lanzador3D.celda_de(j.global_position)):
		return 0.0
	var quitado: float = float(j.call("dano_ambiental", DANO_PROPIO_POR_TIC, elemento))
	if quitado > 0.0 and con_rotulo:
		Combate3D.flotante(lanzador.mundo, j.global_position + Vector3(0.0, 2.1, 0.0), "¡Te quemas!" if elemento == "fuego" else "¡Te hiere tu hechizo!", Combate3D.COLORES.get(elemento, Color(1.0, 0.5, 0.2)), 0.9)
	return quitado


## PULSO DE GAS: empuja con `empuje` (0-1) × FUERZA_EMPUJE por segundo, en la dirección de la mirada. Los reactivos (no los enemigos: ya se empujan
## aquí) reciben el golpe del elemento una vez.
static func pulso_gas(lanzador: Lanzador3D, z: Lanzador3D.ZonaV2) -> void:
	var sopla: bool = Materia.sopla(Materia.de(z.rune))
	for e in nodos_en(lanzador, "combate3d", z.celdas):
		if e.has_method("push"):
			e.set("_empuje_ligero", bool(z.get_meta("ligero", true)))      # 27/12 R2/R5
			e.call("push", z.dir, Lanzador3D.FUERZA_EMPUJE * z.rune.empuje * z.intervalo)
			e.set("_empuje_ligero", false)
			if sopla:
				VfxToyJuego.aura_viento(e, maxf(0.65, z.intervalo + 0.22))
	for obj in nodos_en(lanzador, "reactivo3d", z.celdas) + nodos_en(lanzador, GRUPO_TOCABLE, z.celdas):
		if z.tocados.has(obj.get_instance_id()):
			continue
		z.tocados[obj.get_instance_id()] = true
		_golpe_de_zona(lanzador, z, obj, z.dir)


## PULSO DE CAMPO: ralentiza (el `lento` de Combate3D dura un poco más que el pulso, así no parpadea entre uno y otro).
static func pulso_campo(lanzador: Lanzador3D, z: Lanzador3D.ZonaV2) -> void:
	for e in nodos_en(lanzador, "combate3d", z.celdas):
		e.set("lento", maxf(float(e.get("lento")), z.intervalo * 2.0))


## DESCARGA: las casillas del volumen + el agua y los conductores conectados a ellas (la búsqueda de EmisorRayo3D, por las 4 vecinas). Un
## golpe a cada enemigo y reactivo que esté dentro. Instantánea: lo único que queda es el aviso al VFX (`hechizo_v2`) y el estado de suelo si lo hay.
func _descarga(ctx: Dictionary, area: Dictionary) -> int:
	var rune: RuneData = ctx["data"]
	var conduce := func(c: Vector2i) -> bool: return Lanzador3D.en_mapa(c) and Terreno3D.conduce(c)
	for c in ctx["celdas"]:
		area[c] = true
	var vistas: Dictionary = {}
	# C2 (3/11): la descarga de un rayo deja `electrificada` (2 s, `EstadosSuelo3D.DURA`) en el agua y los conductores que recorre. En seco solo se anota (no escribe estados). No cambia el daño ni la búsqueda.
	var electrifica: bool = not seco and String(ctx["elemento"]) == "rayo"
	var nodos: int = 0                                    # R3: casillas añadidas por conexión, fuera del volumen (ver MAX_NODOS_DESCARGA)
	for c in ctx["celdas"]:
		if vistas.has(c):
			continue
		for w in EmisorRayo3D.agua_conectada(c as Vector2i, conduce):
			if not area.has(w):
				if nodos >= MAX_NODOS_DESCARGA:
					break
				nodos += 1
			area[w] = true
			vistas[w] = true
			if electrifica:
				Terreno3D.estados.mantener(w as Vector2i, EstadosSuelo3D.ELECTRIFICADA)
	var d: Vector3 = ctx["dir"]
	var tocados: Dictionary = ctx["tocados"]
	for grupo in ["reactivo3d", "combate3d"]:
		for obj in nodos_en(lanz, grupo, area):
			if tocados.has(obj.get_instance_id()) or ctx.get("omitidos_haz", {}).has(obj.get_instance_id()):
				continue
			tocados[obj.get_instance_id()] = true
			_golpear(obj, d, (obj as Node3D).global_position, ctx["origen"], ctx.get("contactos_haz", {}).get(obj.get_instance_id(), Vector3.INF))
	if not seco and String(ctx["elemento"]) == "rayo" and not (linaje != null and linaje.ajeno):
		# B7: si pisas el agua o el conductor que recorre tu propia descarga, te llega (una vez: la descarga es instantánea)
		golpe_propio(lanz, area, "rayo", float(Time.get_ticks_msec() - _t_creado_ms) / 1000.0)
	if rune.deja != "":
		for c in ctx["celdas"]:
			_marcar(String(ctx["elemento"]), c as Vector2i)
	return (ctx["celdas"] as Array).size()


## 6. SOLIDEZ por encima de cualquier estado: las casillas de la tanda bloquean proyectiles y aguantan golpes (también el agua o el gas).
func _solidez(ctx: Dictionary, solidez: float, refleja: bool) -> Lanzador3D.SolidezV2:
	var s := Lanzador3D.SolidezV2.new()
	s.celdas = {}
	for c in ctx["celdas"]:
		s.celdas[c] = true
	s.niveles = int(ctx["niveles"])
	s.vida = maxf(_vida(ctx, 0.0), VIDA_MIN_SOLIDEZ_V2)
	s.aguante = h.resistencia
	s.refleja = refleja
	s.elemento = String(ctx["elemento"])
	if s.elemento == "viento" and maxf(h.semieje_x, h.semieje_z) >= 2.0 * minf(h.semieje_x, h.semieje_z) - 0.0001:
		var direccion: Vector3 = ctx.get("dir", Vector3.ZERO)
		if h.semieje_z > h.semieje_x:
			direccion = Vector3(-direccion.z, 0.0, direccion.x)
		s.normal_flecha = Vector3(direccion.x, 0.0, direccion.z).normalized()
	s.linaje = linaje                                       # de quién es: los proyectiles de este mismo lanzamiento no chocan con ella (ver `_avanzar`)
	var l: Lanzador3D = lanz                               # (ver _abrir_zona: el callback sobrevive a este nodo)
	# C2: «barrera + pulso» (`Hechizo.late`): la barrera nace entera y late (se retrae y vuelve) al ritmo del pulso de la zona; sin `intervalo` propio, `INTERVALO_LATIDO`.
	s.late = h.late
	s.periodo_late = h.intervalo if h.intervalo > 0.0 else INTERVALO_LATIDO
	l.mundo.add_child(s)
	l._solideces_v2.append(s)
	SonidoPersistencia3D.registrar(s, s.elemento, linaje)
	s.tree_exited.connect(HechizoVivo._olvidar.bind(weakref(l), s))
	return s


## 3/11/2026 · R1 (decisión de Pablo: «la solidez debe acompañar al volumen mientras se mueve»): el volumen sólido que viaja lleva UNA SolidezV2 por copia que ocupa, en cada paso de su ruta, justo las casillas donde está
## (`ctx["ocupa"]`): las casillas que deja se liberan y las nuevas bloquean. Vive hasta su último paso (`ctx["fin"]`) más la `permanencia` (o `COLA_SOLIDEZ_S`). Si la rompen a golpes (`aguante`) no se rehace.
## «Si es razonable se empuja»: lo que ya había en una casilla que el muro ocupa por primera vez (enemigos, que tienen `push`) sale arrastrado en la dirección del paso, con `EMPUJE_MURO_K` de la fuerza del viento.
func _solidez_sigue(ctx: Dictionary, solidez: float, refleja: bool) -> void:
	var copia: int = int(ctx.get("copia", 0))
	var ocupa: Array = ctx["ocupa"]
	# Tras su último paso: si vuelve (ᛃ) se deshace en cuanto llega (COLA_SOLIDEZ_S); si no, SE PLANTA donde llega como la barrera de ᛜ + ᛇ de siempre (§0.3): persiste + permanencia, mínimo VIDA_MIN_SOLIDEZ_V2
	var cola: float = COLA_SOLIDEZ_S if h.retorna else maxf(h.persiste + h.permanencia, VIDA_MIN_SOLIDEZ_V2)
	var vida: float = maxf(float(ctx["fin"]) - float(ctx["t_ev"]), 0.0) + cola
	var reg: Dictionary = _solideces_sigue.get(copia, {})
	var s: Lanzador3D.SolidezV2 = reg.get("nodo") as Lanzador3D.SolidezV2 if reg.has("nodo") and is_instance_valid(reg.get("nodo")) else null
	var antes: Dictionary = {}
	if s == null:
		if reg.has("nodo"):
			return                                          # la rompieron a golpes a mitad de camino: no se rehace
		s = _solidez({"data": ctx["data"], "elemento": ctx["elemento"], "niveles": ctx["niveles"],
			"celdas": ocupa, "vida": vida, "dir": ctx["dir"]}, solidez, refleja)
		_solideces_sigue[copia] = {"nodo": s}
	else:
		antes = s.celdas
	var nuevas: Dictionary = {}
	s.celdas = {}
	for c in ocupa:
		s.celdas[c] = true
		if not antes.has(c):
			nuevas[c] = true
	s.vida = vida
	var mueve: Vector3 = ctx.get("mueve", Vector3.ZERO)
	if mueve.length() > 0.01 and not nuevas.is_empty():
		for obj in nodos_en(lanz, "combate3d", nuevas):
			if obj.has_method("push"):
				obj.set("_empuje_ligero", Combate3D.golpe_ligero(h))      # 27/12 R2/R5
				obj.call("push", mueve.normalized(), Lanzador3D.FUERZA_EMPUJE * EMPUJE_MURO_K)
				obj.set("_empuje_ligero", false)


## =====================================================================================================
##  HC4: golpe con eventos, proyectil y catálogo de acciones
## =====================================================================================================

## El golpe del hechizo a un objeto: lo da el lanzador (con ESTE Hechizo, así un enemigo recibe sus campos) y después saltan `al_golpear` y, si lo mata, `al_matar`.
func _golpear(obj: Node, dir: Vector3, punto: Vector3, desde: Vector3, contacto_vfx: Vector3 = Vector3.INF) -> void:
	if seco:
		(prevision["golpes"] as Array).append({"obj": obj, "dir": dir, "punto": punto, "desde": desde})
		return
	var cuerpo := obj as Combate3D
	var anterior := Vector3.INF
	if cuerpo != null:
		anterior = cuerpo.contacto_haz
		cuerpo.contacto_haz = contacto_vfx if h.haz else Vector3.INF
	lanz._golpear(obj, data, dir, punto, 0, false, desde, h)
	if is_instance_valid(cuerpo):
		cuerpo.contacto_haz = anterior
	if not _juice_impacto and obj is Combate3D:
		_juice_impacto = true
		Sensacion3D.juice_hechizo(h.nivel_potencia, true, lanz)        # E1 (6/11): temblor e hitstop del impacto según su potencia, solo al dar a un enemigo
	_tras_golpe(obj, punto, dir, contacto_vfx)


## 28/10 · A2: marcar el suelo de una casilla con el estado de un elemento (`Lanzador3D.marcar_celda`); en seco solo se anota.
func _marcar(elemento_: String, c: Vector2i) -> void:
	if seco:
		(prevision["suelo"] as Array).append({"elemento": elemento_, "celda": c})
		return
	lanz.marcar_celda(elemento_, c)


## 28/10 · A2: lo que haría la MATERIA del hechizo en una tanda de casillas, en seco: la energía descarga (agua y conductores incluidos); la zona de plasma golpea a quien esté dentro en su primer pulso;
## la de gas, solo a los reactivos (el empuje a los enemigos no es un golpe); y todo lo que deja un estado de suelo (`deja`) lo marca, salvo el líquido (que no marca casillas: echa agua a la simulación).
## No levanta tierra, no echa agua a la simulación, no crea zonas ni solideces.
func _materia_seca(ctx: Dictionary) -> int:
	var rune: RuneData = ctx["data"]
	match String(ctx["estado"]):
		"energia":
			return _descarga(ctx, {})                       # ya marca `deja` y golpea
		"plasma":
			_contacto(ctx)
		"gas":
			_contacto(ctx, ["reactivo3d", GRUPO_TOCABLE])
		"liquido":
			return (ctx["celdas"] as Array).size()         # el agua no marca casillas: va a la simulación del agua (`_materia_liquido`), que aquí no se corre
	if rune != null and rune.deja != "":
		for c in ctx["celdas"]:
			_marcar(String(ctx["elemento"]), c as Vector2i)
	return (ctx["celdas"] as Array).size()


func _tras_golpe(obj: Node, punto: Vector3, dir: Vector3, contacto_vfx: Vector3 = Vector3.INF) -> void:
	if h.efecto_impacto != "":
		lanz.vfx_hechizo.emit(h.efecto_impacto, contacto_vfx if contacto_vfx != Vector3.INF else punto, elemento)
	disparar_evento("al_golpear", punto, dir, {"obj": obj})
	if is_instance_valid(obj) and obj.get("muerto") == true:
		disparar_evento("al_matar", punto, dir, {"obj": obj})


## Dispara un evento del Hechizo: sus acciones, en el orden fijo de `Hechizo.ordenar_acciones` (paso y orden de tabla del glifo que las puso; las que no vienen de un glifo,
## paso 1 y orden 0, van primero y entre sí en el orden de la lista). `radio_explosion` > 0 añade DESPUÉS de todas a `al_golpear` una explosión de ese radio con el daño del hechizo.
func disparar_evento(nombre: String, pos: Vector3, dir: Vector3, extra: Dictionary = {}) -> void:
	var acciones: Array = _ordenadas(h.eventos.get(nombre, []) as Array)
	if nombre == "al_golpear" and h.radio_explosion > 0.0:
		acciones.append({"accion": "danar_area", "radio": h.radio_explosion, "dano": h.dano})
	if acciones.is_empty():
		return
	eventos_vistos.append(nombre)
	for a in acciones:
		_accion(a as Dictionary, pos, dir, extra)


## Copia de una lista de acciones de un evento en el orden fijo. Una acción sin `paso` ni `orden` (la que se escribió a mano o la puso el laboratorio) vale `Sigils.PASO_DEFECTO` y orden 0.
func _ordenadas(lista: Array) -> Array:
	var r: Array = []
	for i in range(lista.size()):
		var a: Dictionary = (lista[i] as Dictionary).duplicate()
		a["paso"] = int(a.get("paso", Sigils.PASO_DEFECTO))
		a["orden"] = int(a.get("orden", 0))
		a["i"] = i
		r.append(a)
	return Hechizo.ordenar_acciones(r)


## El FINAL de un tramo: salta UNO de los tres eventos (`Hechizo.EVENTOS_FINAL`) y, antes que él, el momento «final» de los glifos con las casillas dadas (vacías = sin momento).
## `causa` = `motivo_fin` del proyectil, o «extincion» si acaba la vida de lo que nace quieto. Un segundo final del mismo hechizo se ignora (`_final_hecho`).
func _disparar_final(evento: String, causa: String, pos: Vector3, dir: Vector3, celdas: Array) -> void:
	if _final_hecho:
		return
	_final_hecho = true
	finales_vistos.append(evento)
	if h.profundidad == 0 and not celdas.is_empty() and not h.acciones_en_fin(causa).is_empty():
		_momento(Sigils.MOMENTO_FINAL, celdas, causa)
	disparar_evento(evento, pos, dir, {"causa": causa})      # C3: la causa viaja con el final (el hijo de «al impactar» no nace al recoger un proyectil que vuelve)


## ᛃ sin flecha (31/10): el ECO. El mismo `Hechizo` vuelve a golpear donde impactó: su materia (`_aplicar_materia_en_el_sitio`) y su daño en el área que ocupa (`_danar_area`).
## Al lanzador solo le hiere `golpea_lanzador`, como siempre.
func _eco_de_retorno(origen: Vector3, dir: Vector3) -> void:
	if lanz == null or not lanz.is_inside_tree():
		return
	ecos_de_retorno += 1
	if h.haz:
		_materializar_haz(origen, dir)          # el haz golpea en TODO su recorrido: el eco es otro haz igual (dibujo, sonido, estados y un golpe a cada uno)
		return
	_aplicar_materia_en_el_sitio(origen, dir)
	_danar_area(maxf(maxf(float(g.get("x", 0.0)), float(g.get("z", 0.0))), 0.5), h.dano, origen, dir)


## Lo que NACE QUIETO se extingue al acabar su vida (`persiste` + `permanencia`, o lo que dura el haz o el viaje del volumen): ahí saltan `al_expirar` y el momento «final» de los glifos
## (los de momento «final» o «extincion»), con las casillas del volumen. Un proyectil no pasa por aquí: su final lo dispara `_terminar`.
func _programar_extincion(origen: Vector3, dir: Vector3) -> void:
	if proyectil:
		return
	if h.estalla and h.profundidad == 0 and not seco:
		# 3/11 · R5 (decisión de Pablo: «ᚷ + agua = explosión»): el volumen líquido que ha crecido ESTALLA al acabar su vida (lo que dibuja `AguaToy.area_al_impactar`): daño en área de su tamaño final
		_despues(h.retardo + _t_estallido(), func() -> void: _estallar(dir))
	if h.retorna and not h.viaja and not h.orbita and h.profundidad == 0 and not seco:
		# 31/10 (REV 01, ᛃ sin flecha): al acabar (el haz es instantáneo: al nacer; el volumen quieto, al expirar) y RETORNO_ECO_S después, el impacto se repite en su sitio (`_eco_de_retorno`)
		# 3/11 (R2/R3): lo que viaja ya VUELVE (`eventos_de`) y lo que orbita ya da vueltas (`_materializar_orbita`): el eco es solo para el ᛃ sin camino ni copias
		var hasta_r: float = 0.0 if h.haz else maxf(h.persiste, 0.0) + h.permanencia
		_despues(maxf(hasta_r, 0.0) + RETORNO_ECO_S, func() -> void: _eco_de_retorno(origen, dir))
	var momento: bool = h.profundidad == 0 and not h.glifos.is_empty() and not h.acciones_en_fin("extincion").is_empty()
	if not momento and not h.eventos.has("al_expirar"):
		return
	# §0.3: lo que viaja expira al llegar + `permanencia`; lo que nace quieto, a `persiste` + `permanencia`
	var hasta: float = (Hechizo.HAZ_DURA_S if h.haz else (_t_viaje if h.viaja else maxf(h.persiste, 0.0))) + h.permanencia
	if h.orbita:
		hasta = _vida_orbita                              # 3/11 (R3): los orbes viven lo que dura la órbita
	_despues(maxf(hasta, 0.0), func() -> void: _disparar_final("al_expirar", "extincion", origen, dir, _celdas_del_momento(origen) if momento else []))


## =====================================================================================================
##  MOMENTO DE EJECUCIÓN (23/10, Pulso resonante fase 2; PLAN_PULSO_RESONANTE §10 bis, GLIFOS_RECETA §2.4 bis)
## =====================================================================================================
## Los glifos con `accion` (hoy ᚱ) hacen algo en el punto de la vida del hechizo que dice su dato `momento` (resuelto con `Hechizo.momento_de`):
##   inicio    al nacer el volumen (`crear`), una vez
##   continuo  mientras vive, cada `Sigils.PERIODO_MIN_CONTINUO_S` (o su `intervalo`, si es mayor), con tope `Sigils.MAX_DISPAROS_CONTINUOS`; el primero, al nacer
##   final     al acabarse: un proyectil, al pararse (alcance, choque, suelo, golpe); lo que nace quieto, al acabar su vida (persiste + permanencia, o el tiempo del haz).
##             H2 (29/10): el final son TRES eventos (`al_impactar`: lo paró un golpe · `al_detenerse`: se paró sin golpear · `al_expirar`: se extingue lo que nace quieto) y un hechizo dispara UNO por
##             tramo (`_disparar_final`). Un glifo con `momento` «final» actúa en los tres; con «impacto», «detencion» o «extincion», solo en el suyo (`Hechizo.acciones_en_fin`).
##             En la ida y vuelta de `retorna` solo cuenta el final de la VUELTA: al acabar la ida el proyectil da la vuelta (`_fin_de_ida`) y no dispara nada; el de la vuelta (motivo «retorno» al recogerse,
##             o el que sea si choca) es el único, sin momento «final» si es «retorno» (el pulso no sale al volver a la mano).
## UN SOLO DESPACHADOR Y UN SOLO CATÁLOGO: `_momento` no tiene catálogo propio, llama a `_accion` con {accion, celdas} y `Hechizo.ACCIONES` (que incluye `emitir_pulso`) es el único. Un solo orden:
## las acciones de un momento salen en el de `Hechizo.acciones_en` / `acciones_en_fin` (el `paso` de cada glifo y la tabla), y las de un evento en el de `Hechizo.ordenar_acciones` (`_ordenadas`), no en el de dibujo.
## SIN REENTRADAS: «inicio» y «final» disparan una vez por hechizo, y mientras corren las acciones de un momento (`_en_momento`) ningún otro momento de este hechizo puede dispararse. Un hijo (`crear_hijo`)
## no repite los efectos de su padre. Los demás glifos (flecha, barrera, repetición, rebote, crecer, permanencia) no tienen `accion`: su `momento` describe lo que ya hacen dentro del ciclo de vida.


## Programa los momentos «inicio», «continuo» y «final» de un hechizo que acaba de nacer (el «final» no: lo dispara `_terminar` en un proyectil y `_programar_extincion` en lo que nace quieto).
func _arrancar_momentos(origen: Vector3, dir: Vector3) -> void:
	if h.profundidad > 0 or h.glifos.is_empty():
		return
	var celdas: Array = _celdas_del_momento(origen)
	if not h.acciones_en(Sigils.MOMENTO_INICIO).is_empty():
		_momento(Sigils.MOMENTO_INICIO, celdas)
	var continuas: Array = h.acciones_en(Sigils.MOMENTO_CONTINUO)
	if not continuas.is_empty():
		var vida: float = _vida_continua()
		var periodo: float = maxf(h.intervalo, Sigils.PERIODO_MIN_CONTINUO_S)
		var n: int = mini(1 + int(floorf(vida / periodo)), Sigils.MAX_DISPAROS_CONTINUOS)
		for k in range(n):
			if k == 0:
				_momento(Sigils.MOMENTO_CONTINUO, celdas)
			else:
				_despues(float(k) * periodo, func() -> void: _momento(Sigils.MOMENTO_CONTINUO, _celdas_del_momento(origen)))


## ᚱ con una materia SÓLIDA (hielo, tierra) y el volumen bajo los pies de quien lanza (24/10, fase 3): el bloque no se puede levantar donde está la jugadora (`casillas` = 0), pero el glifo no
## tiene por qué quedarse mudo: el pulso sale UNA vez desde esas casillas, sea cual sea su momento (el periodo del continuo no tiene sentido sin un volumen que dure). Sin esto, ᚱ + hielo
## no hacía nada si no se le añadía una flecha, y las estatuas de C1 (que piden hielo) no se podían hacer con el glifo solo.
func _pulso_sin_volumen(origen: Vector3) -> void:
	var celdas: Array = _celdas_del_momento(origen)
	for momento in [Sigils.MOMENTO_INICIO, Sigils.MOMENTO_CONTINUO, Sigils.MOMENTO_FINAL]:
		if not _acciones_del(momento, "extincion").is_empty():
			_momento(momento, celdas)
			return


## Cuánto vive lo que nace quieto (s) para los disparos continuos: su `persiste` + `permanencia` (con el suelo de la solidez), sin pasar del límite global. Un proyectil vive lo que viaje.
func _vida_continua() -> float:
	var v: float = h.persiste + h.permanencia
	if h.solidez > 0.0:
		v = maxf(v, VIDA_MIN_SOLIDEZ_V2)
	if proyectil:
		v = maxf(_max_recorrido / maxf(h.velocidad * Terreno3D.casilla, 0.001), 0.0)
	return clampf(v, 0.0, Hechizo.LIM_VIDA_S)


## Las casillas de las que sale un efecto de momento: las del volumen que nació; un proyectil, las que ocupa donde está; sin ninguna, la del origen.
func _celdas_del_momento(origen: Vector3) -> Array:
	if proyectil:
		return _celdas_en(p, v.normalized() if v.length() > 0.001 else Vector3.RIGHT)
	if not _celdas_volumen.is_empty():
		return _celdas_volumen
	return [Terreno3D.celda_de(origen)]


## Las acciones de glifo de un momento: «final» incluye las del momento fino de `causa` (`Hechizo.acciones_en_fin`).
func _acciones_del(momento: String, causa: String) -> Array:
	return h.acciones_en_fin(causa) if momento == Sigils.MOMENTO_FINAL else h.acciones_en(momento)


## Dispara las acciones de un momento (ver arriba) por el despachador único `_accion`. Devuelve cuántas hizo. `causa` solo importa en «final» (por defecto, la extinción).
func _momento(momento: String, celdas: Array, causa: String = "extincion") -> int:
	if _en_momento or h.profundidad > 0:
		return 0
	if momento != Sigils.MOMENTO_CONTINUO:
		if _momento_hecho.has(momento):
			return 0
		_momento_hecho[momento] = true
	var hechas: int = 0
	_en_momento = true
	for a in _acciones_del(momento, causa):
		if not Hechizo.ACCIONES.has(String(a["accion"])):
			continue                                          # los datos nunca rompen el juego
		if _accion({"accion": String(a["accion"])}, p, Vector3.RIGHT, {"celdas": celdas}):
			hechas += 1
		momentos_vistos.append({"momento": momento, "glifo": String(a["glifo"]), "accion": String(a["accion"]), "t": reloj_vida})
	_en_momento = false
	return hechas


## ᚱ: suelta un Pulso3D desde las casillas dadas, con el elemento de la receta (sin elemento, el azul claro del base) y `resuena` casillas de alcance. Es del jugador.
func _soltar_pulso(celdas: Array) -> bool:
	var alcance: int = int(roundf(h.resuena))
	if alcance <= 0 or celdas.is_empty() or lanz == null or not lanz.is_inside_tree():
		return false
	var cont: Node = lanz.mundo if lanz.mundo != null else lanz
	pulsos_soltados.append(Pulso3D.emitir(cont, celdas, elemento, alcance, null, Callable(), true))
	return true


## El despachador único y el catálogo cerrado de acciones (`Hechizo.ACCIONES`), para los eventos y para los momentos de los glifos. Una acción que no está en él se ignora: los datos nunca rompen el juego.
## Devuelve si hizo algo (solo `emitir_pulso` puede no hacerlo: sin alcance, sin casillas o sin mundo).
func _accion(a: Dictionary, pos: Vector3, dir: Vector3, extra: Dictionary) -> bool:
	match String(a.get("accion", "")):
		"danar_area":
			_danar_area(float(a.get("radio", 1.0)), float(a.get("dano", h.dano)), pos, dir)
		"crear_hijo":
			_crear_hijo(a, pos, dir, extra)
		"estado_suelo":
			_estado_suelo(String(a.get("estado", elemento)), float(a.get("radio", 0.0)), pos)
		"sonido":
			lanz._sonar_fase_v2(String(a.get("nombre", "impacto")), elemento, "", pos)
		"vfx":
			lanz.vfx_hechizo.emit(String(a.get("nombre", "")), pos, elemento)
		"emitir_pulso":
			return _soltar_pulso(extra["celdas"] as Array if extra.has("celdas") else _celdas_del_momento(pos))
		_:
			return false
	return true


## Daño en área: a cada enemigo y reactivo a menos de `radio` casillas de `pos` le llega el golpe del elemento con ese `dano` (estados y empuje radial incluidos);
## al lanzador, solo si `golpea_lanzador`.
func _danar_area(radio: float, dano: float, pos: Vector3, dir: Vector3) -> void:
	var alcance: float = radio * Terreno3D.casilla
	var hd: Hechizo = h.copiar()
	hd.dano = dano
	hd.eventos = {}
	for grupo in ["combate3d", "reactivo3d"]:
		for obj in lanz.get_tree().get_nodes_in_group(grupo):
			if fuera_de_juego(obj):
				continue
			var c: Vector3 = (obj as Node3D).global_position + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0)
			var plano: Vector3 = c - pos
			plano.y = 0.0
			if plano.length() > alcance + RADIO_ENEMIGO_U or absf(c.y - pos.y) > alcance + VENTANA_Y_U + RADIO_ENEMIGO_U:
				continue
			var radial: Vector3 = plano.normalized() if plano.length() > 0.01 else dir
			lanz._golpear(obj, data, radial, (obj as Node3D).global_position, 0, false, pos, hd)
	if h.golpea_lanzador and lanz.jugador != null and is_instance_valid(lanz.jugador) and lanz.jugador.has_method("recibir_dano"):
		var al_j: Vector3 = lanz.jugador.global_position - pos
		al_j.y = 0.0
		if al_j.length() <= alcance + RADIO_ENEMIGO_U:
			lanz.jugador.call("recibir_dano", dano, pos)
			if elemento == "viento":
				VfxToyJuego.aura_viento(lanz.jugador, 0.85)


## Hijos: `cuantos` copias del hechizo (con `cambios` encima y SIN eventos, salvo que los traigan en «eventos»), repartidas en un abanico de `abanico` grados
## alrededor de la dirección. Profundidad ≤ Hechizo.MAX_PROFUNDIDAD y ≤ Hechizo.MAX_VIVOS vivos por lanzamiento. No repiten el golpe del padre.
func _crear_hijo(a: Dictionary, pos: Vector3, dir: Vector3, extra: Dictionary) -> void:
	if h.profundidad >= Hechizo.MAX_PROFUNDIDAD:
		return
	if (a.get("salvo", []) as Array).has(String(extra.get("causa", ""))):
		return                                         # C3: «salvo» = causas de fin con las que este hijo NO nace (retorno: el proyectil vuelve a la mano)
	var cuantos: int = maxi(int(a.get("cuantos", 1)), 1)
	var abanico: float = float(a.get("abanico", 0.0))
	var ya: Dictionary = golpeados.duplicate()
	if extra.has("obj") and is_instance_valid(extra["obj"]):
		ya[(extra["obj"] as Object).get_instance_id()] = true
	var d0: Vector3 = dir.normalized() if dir.length() > 0.001 else Vector3.RIGHT
	for i in range(cuantos):
		if linaje.vivos >= Hechizo.MAX_VIVOS:
			break
		var hijo: Hechizo = _hijo_de_pagina(a) if a.has("glifos_hijo") else h.copiar()
		if hijo == null:
			continue
		if not a.has("glifos_hijo"):
			hijo.eventos = {}
		hijo.profundidad = h.profundidad + 1
		if not a.has("glifos_hijo"):
			hijo.con(a.get("cambios", {}) as Dictionary)
		var grados: float = 0.0 if cuantos == 1 else lerpf(-abanico * 0.5, abanico * 0.5, float(i) / float(cuantos - 1))
		var d: Vector3 = d0.rotated(Vector3.UP, deg_to_rad(grados))
		HechizoVivo.crear(hijo, pos + d * DESPLAZA_HIJO_U, d, lanz, linaje, ya, manual)


## C3 (6/11/2026) · el hijo del glifo «al impactar» (⧖ `retardo` entre dos formas; ver `Hechizo.DISPARADOR`): NO es una copia del padre con cambios, es la SIGUIENTE forma de la página, construida desde sus glifos (`glifos_hijo`, con su
## orden de dibujo) y con el elemento del padre: la flecha + ⧖ + barrera deja una BARRERA, no una flecha gruesa. Hereda del padre la potencia (sobrecarga) y la proporción del pigmento de daño (el
## `dano *= mult_dano` del lanzador se aplica después de construir; sin esto el hijo saldría sin pigmento). Su coste de tinta no se cobra aparte: lo paga el padre con `Dano.K_HIJO`.
func _hijo_de_pagina(a: Dictionary) -> Hechizo:
	var hijo: Hechizo = Hechizo.construir(h.fuente, a["glifos_hijo"] as Dictionary, h.calidad, false, a.get("orden_hijo", []) as Array)
	if hijo == null:
		return null
	hijo.potencia = h.potencia
	hijo.haz_de_jugadora = h.haz_de_jugadora        # 27/12: el hijo de un hechizo de la jugadora sigue siendo suyo (`HAZ_CORTO`)
	if Dano.tiene_tabla(h.elemento):
		var base: float = Dano.base_elemental(h._contar_glifos_dano(), h.elemento)
		if base > 0.0:
			hijo.dano *= h.dano / base
	return hijo


## Marca el suelo con el estado de un elemento en un círculo de `radio` casillas (0 = solo la casilla de `pos`).
func _estado_suelo(estado_: String, radio: float, pos: Vector3) -> void:
	var c0: Vector2i = Terreno3D.celda_de(pos)
	var r: int = int(ceilf(radio))
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			if Vector2(dx, dy).length() <= radio + 0.001:
				_marcar(estado_, c0 + Vector2i(dx, dy))


## ---------------------------------------------------------------------------------------------------
##  El proyectil
## ---------------------------------------------------------------------------------------------------

## `desvio` (u): cuánto se aparta de la mano esta copia del abanico (ver `salida_de_copia`); cero para un proyectil solo.
func _iniciar_proyectil(origen: Vector3, dir: Vector3, desvio: Vector3 = Vector3.ZERO) -> int:
	proyectil = true
	activo = true
	# Sale a `altura_salida` sobre el suelo de su casilla (el origen que llega es el de los pies del jugador: sin esto, un proyectil con gravedad nace ya en el suelo).
	var c0: Vector2i = Terreno3D.celda_de(origen)
	p = Vector3(origen.x, (Terreno3D.y_pies(c0) if Terreno3D.en_mapa(c0) else origen.y) + (h.altura_salida + h.elevacion) * Terreno3D.casilla, origen.z)
	# 24/10: sale de la mano de la jugadora (Lanzador3D._salida_de_mano), no del centro de sus pies. Un hechizo `en_punto` NO: nace donde apunta (ESPEC §1.2) y sumarle el desplazamiento de
	# la mano lo sacaba de la mano en vez del punto (auditoría D-5, «barrera + flecha»).
	if lanz != null and not h.en_punto and lanz.get("desplaza_mano") is Vector3:
		if h.rebotes > 0 or h.busca > 0.0:
			_mano_visual = lanz.desplaza_mano
		else:
			p += lanz.desplaza_mano
	p += desvio
	var d: Vector3 = dir.normalized() if dir.length() > 0.001 else Vector3.RIGHT
	v = d * h.velocidad * Terreno3D.casilla                    # el Hechizo habla en m/s; aquí se pasa a u/s (ESPEC §0.1)
	if h.gravedad > 0.0 and h.impulso_salida > 0.0:
		v.y += h.impulso_salida * Terreno3D.casilla               # sale en arco (el agua): sin gravedad no se aplica, o subiría para siempre
	_max_recorrido = (h.distancia_max if h.distancia_max > 0.0 else Hechizo.LIM_DISTANCIA) * Terreno3D.casilla     # sin alcance, el tope de seguridad: nada vuela para siempre
	_radio_pleno_u = maxf(h.semiejes_vuelo.x, h.semiejes_vuelo.z) * Terreno3D.casilla       # con qué radio acierta EN VUELO (Hechizo.ESCALA_PROYECTIL); la explosión y las zonas no lo usan
	_radio_u = _radio_pleno_u
	if h.crece > 0.0:
		# 24/10 (D-7): `crece` es m/s de radio. El proyectil nace a `escala_nace` de su radio y crece en vuelo; el VFX y el golpe leen `_radio_u`, que sube cada paso (ver `paso`).
		_radio_u = _radio_pleno_u * h.escala_nace
		_crece_u = h.crece * Terreno3D.casilla
		tiempo_crecimiento = tiempo_de_crecer(h.crece, h.escala_nace, _radio_pleno_u / Terreno3D.casilla)
	_viaja_sig = []
	for a in (h.eventos.get("al_viajar", []) as Array):
		_viaja_sig.append(maxf(float((a as Dictionary).get("cada", 1.0)), 0.1) * Terreno3D.casilla)
	if is_inside_tree():
		global_position = p + _mano_visual
	if seco:
		return 1                                       # la previsión no espera: simula desde que arranca
	if h.retardo > 0.0 and h.profundidad == 0:
		espera = h.retardo                             # H5: nace quieto en el origen y arranca a los `retardo` s (un hijo no repite la espera de su padre)
	if h.estela != "":
		lanz.vfx_hechizo.emit(h.estela, p, elemento)
	_actualizar_sonido_vuelo()
	return 1


func _paso_vuelo(delta: float) -> void:
	paso(delta * _arranque(delta))


func _physics_process(delta: float) -> void:
	_paso_vuelo(delta)
	avanzar_volumen(delta)                                 # 3/11 (R3/R4): orbes y pilar que alza; un proyectil no pasa por aquí


## El factor de este fotograma (en el punto medio del paso, para que lo recorrido cuadre) y avanza el reloj del arranque.
func _arranque(delta: float) -> float:
	if espera > 0.0:
		return 1.0                                     # H5: esperando su `retardo`: el arranque suave empieza cuando se pone en marcha
	if volviendo or not activo or t_arranque >= Sensacion3D.T_ARRANQUE or v.length() < 0.01:
		t_arranque = maxf(t_arranque, Sensacion3D.T_ARRANQUE) if v.length() >= 0.01 else t_arranque
		factor_arranque = 1.0
		return 1.0
	factor_arranque = Sensacion3D.factor_arranque(t_arranque + delta * 0.5)
	t_arranque += delta
	return factor_arranque


func _process(delta: float) -> void:
	reloj_vida += delta


## Un paso de `dt` segundos: orienta (busca o vuelta), acelera, cae, avanza chocando con el mundo, golpea y comprueba si ha acabado. En este orden y sin más estado que el de arriba.
func paso(dt: float) -> void:
	if not activo or dt <= 0.0:
		return
	if espera > 0.0:                                   # H5: `retardo` del proyectil: quieto en el origen, sin edad ni golpes; lo que sobra del paso ya cuenta como vuelo
		if dt <= espera:
			espera -= dt
			return
		dt -= espera
		espera = 0.0
	_actualizar_sonido_vuelo()
	edad += dt
	if _radio_u < _radio_pleno_u:                                          # `crece` en vuelo: el radio de acierto sube a `crece` m/s hasta el entero
		_radio_u = minf(_radio_pleno_u, _radio_u + _crece_u * dt)
	# 1. hacia dónde: la vuelta apunta al lanzador; `busca` gira hacia el objetivo más cercano del cono
	if volviendo:
		var j: Vector3 = _pos_lanzador()
		if (j - p).length() > 0.01:
			v = (j - p).normalized() * v.length()
	elif h.busca > 0.0:
		_buscar(dt)
	# 2. cuánto: aceleración (negativa = frena) y caída
	if h.aceleracion != 0.0:
		var nuevo_modulo: float = v.length() + h.aceleracion * Terreno3D.casilla * dt
		if nuevo_modulo <= VEL_MIN_PROYECTIL:
			_terminar("frenado")
			return
		v = v.normalized() * nuevo_modulo
	if h.gravedad != 0.0:
		v.y -= GRAVEDAD_U * h.gravedad * dt
	# 3. avanza, chocando con el mundo si le toca
	var sigue: bool = _avanzar(dt)
	if not sigue or not activo:
		return
	if is_inside_tree():
		global_position = p
		if _mano_visual != Vector3.ZERO and rebotes_usados == 0 and edad < 0.12:
			global_position += _mano_visual * (1.0 - smoothstep(0.0, 0.12, edad))
	if _tramo_celda != SIN_TRAMO:
		_rastro()                                      # 13/12/2026: en el último tramo solo vuela hasta el modelo; cruces, golpes y alcance ya se decidieron en el borde
		return
	# 3 bis (B5): al ENTRAR en una casilla con una zona viva de otro hechizo, el proyectil puede transformarse (CRUCES). Antes de los golpes: un proyectil apagado no golpea.
	_cruzar_zonas()
	if not activo:
		return
	# 4. golpes, rastro y estela
	_golpes_del_paso()
	if not activo:
		return
	_rastro()
	# 5. ¿ha llegado al final de su tramo?
	if volviendo:
		if (_pos_lanzador() - p).length() <= LLEGADA_U or edad >= VIDA_RETORNO_S:
			_terminar("retorno")
	elif recorrido >= _max_recorrido:
		_fin_de_ida("alcance")
	elif edad >= Hechizo.LIM_VIDA_S:                                 # tope de seguridad (§1.9): la `persiste` del elemento ya NO acaba un viaje (§0.3)
		_fin_de_ida("tiempo")


func _pos_lanzador() -> Vector3:
	if lanz.jugador != null and is_instance_valid(lanz.jugador):
		return lanz.jugador.global_position + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0)
	return p


func _choca_mundo() -> bool:
	return h.choca_con == 0 or (h.choca_con & Hechizo.CHOCA_MUNDO) != 0


func _choca_enemigos() -> bool:
	return h.choca_con == 0 or (h.choca_con & Hechizo.CHOCA_ENEMIGOS) != 0


## 22/12/2026 (cuestas): lo que vuela recto sigue el terreno. Guarda sobre el suelo la altura con la que salió: sube con la rampa, se levanta antes de llegar al corte de una terraza de un
## nivel y baja al pasar el borde (como mucho a 45°). Más alto que un nivel, el corte lo para.
const MIRA_TERRENO: float = 1.15             ## u por delante que mira el suelo
var _alto_terreno: float = -1.0

func _seguir_terreno(dt: float) -> void:
	var plano := Vector3(v.x, 0.0, v.z)
	var aqui: float = Terreno3D.suelo_magia(p)
	if _alto_terreno < 0.0:
		_alto_terreno = maxf(p.y - aqui, 0.2)
	var delante: float = Terreno3D.suelo_magia(p + plano.normalized() * MIRA_TERRENO)
	if delante - aqui > Terreno3D.ALTO_NIVEL * 1.2:
		delante = aqui
	p.y = move_toward(p.y, maxf(aqui, delante) + _alto_terreno, plano.length() * dt)


## Mueve el punto `v·dt`. Si entra en una casilla sólida (o toca el suelo), rebota si le quedan rebotes y si no, acaba. Devuelve false si ha acabado.
func _avanzar(dt: float) -> bool:
	_normal_muro = Vector3.ZERO
	_cara_modelo = Vector3.INF
	_normal_golpe = Vector3.ZERO
	_p_previa = p
	if h.gravedad == 0.0 and absf(v.y) < 0.01 and not Terreno3D.terrazas_suelo.is_empty():
		_seguir_terreno(dt)
	var nuevo: Vector3 = p + v * dt
	if _choca_mundo():
		# 24/10 (D-6): el volumen con SOLIDEZ de otro hechizo (muro, barrera) para al proyectil igual que a `trazar` (`_barrera_en`, la misma consulta, no una copia): gasta un rebote si le quedan y, si
		# la solidez refleja (barrera + rebote), se devuelve UNA vez. Nunca la de su propio lanzamiento (`linaje`): la flecha de «barrera + flecha» levanta su muro al pararse y sus hermanas vuelan junto a él.
		if lanz != null and lanz._barrera_en(nuevo, 0, linaje):
			var entrada_barrera := v
			var devuelve: bool = lanz._solidez_refleja_en(nuevo, linaje) and not _reflejado
			if rebotes_usados < h.rebotes or devuelve:
				rebotes_vistos.append([p, "barrera"])
				v.x = -v.x
				v.z = -v.z
				if rebotes_usados < h.rebotes:
					_rebotar(v - entrada_barrera)
				else:
					_reflejado = true
				return true
			_contacto_celdas = [Lanzador3D.celda_de(nuevo)]
			motivo_choque = "barrera"
			_terminar_o_volver("muro")
			return false
		# 6/11 (B3): el escombro del suelo (`EstadosSuelo3D.bloquea_proyectil`) para al proyectil al ENTRAR en su casilla. Solo al entrar (celda distinta de la actual): si no, el que nace encima
		# de un escombro moriria en su primer paso.
		var c_ant: Vector2i = Lanzador3D.celda_de(p)
		var c_esc: Vector2i = Lanzador3D.celda_de(nuevo)
		if c_esc != c_ant and Lanzador3D.en_mapa(c_esc) and Terreno3D.estados != null and Terreno3D.estados.bloquea_proyectil(c_esc):
			_contacto_celdas = [c_esc]
			motivo_choque = "escombro"
			_terminar_o_volver("muro")
			return false
		if _tramo_celda != SIN_TRAMO:
			return _seguir_tramo(nuevo)
		return _paso_mundo(nuevo)
	return _paso_mundo(nuevo)


## El choque con el mundo de un paso (casillas sólidas, suelo) y el avance. Lo llama `_avanzar` y, cuando el proyectil sale por un hueco de la casilla que cruzaba, `_seguir_tramo`.
func _paso_mundo(nuevo: Vector3) -> bool:
	if _choca_mundo():
		if not Terreno3D.terrazas_suelo.is_empty() and p.y < Terreno3D.suelo_magia(nuevo) - 0.3:      # 22/12: el corte de una terraza que no ha podido subir
			motivo_choque = "terraza"
			_contacto_celdas = [Lanzador3D.celda_de(p)]
			_terminar_o_volver("muro")
			return false
		if _cruzando != SIN_TRAMO and Lanzador3D.celda_de(p) != _cruzando:
			_cruzando = SIN_TRAMO                          # 20/12/2026: ya salió de la casilla de decorado que cruzaba por un hueco
		var c_x: Vector2i = Lanzador3D.celda_de(Vector3(nuevo.x, p.y, p.z))
		var c_z: Vector2i = Lanzador3D.celda_de(Vector3(p.x, p.y, nuevo.z))
		var c_nn: Vector2i = Lanzador3D.celda_de(nuevo)
		var sol_x: bool = c_x != _cruzando and _solida_vuelo(c_x)
		var sol_z: bool = c_z != _cruzando and _solida_vuelo(c_z)
		var sol_n: bool = c_nn != _cruzando and _solida_vuelo(c_nn)
		if CHOQUE_POR_FORMA and not sol_n and not (sol_x and sol_z and c_x != c_z):
			# 20/12/2026 (revisión de colisiones fantasma): el proyectil es un punto que pasa JUNTO a la esquina de una casilla sólida, sin entrar en ella. Antes eso lo paraba
			# (o lo hacía rebotar) en el aire: 297 de 321 choques de esquina del muestrario eran fantasma. Solo cierra la esquina si las DOS casillas de la diagonal son sólidas.
			sol_x = false
			sol_z = false
		if sol_x or sol_z or sol_n:
			var c_n0: Vector2i = Lanzador3D.celda_de(nuevo)
			if CHOQUE_POR_FORMA and sol_n and _afinable(c_n0, true) and not (rebotes_usados < h.rebotes and (celda_cierra_paso(c_n0) or Terreno3D.letra_de(c_n0) == "#") and not _recta_toca(c_n0, p)):
				# (lo que aún rebota y no va a tocar el modelo de una pared «#» o de lo que cierra un paso rebota en el borde de la casilla, como siempre: no se cuela por el hueco
				#  de la pared de la capilla de la laxe; prueba_laxe_rebote, caso 3)
				# 20/12/2026: también lo que REBOTA entra en la casilla y rebota en el modelo (antes, en el borde de la casilla: rebotes en el aire).
				_entrar_tramo(c_n0, [c_n0], nuevo, c_x == c_n0, c_z == c_n0)
				return _seguir_tramo(nuevo)
			# Cara de entrada. Mantener el proyectil en el lado libre para que pueda regresar.
			var entrada_muro := v
			var celda_previa := Terreno3D.celda_de(p)
			if sol_n and c_nn != celda_previa and (c_x == c_nn or c_z == c_nn or not (sol_x or sol_z)):
				var libre := p
				var dentro := nuevo
				for _i in range(10):
					var medio := libre.lerp(dentro, 0.5)
					if Terreno3D.celda_de(medio) == c_nn:
						dentro = medio
					else:
						libre = medio
				var cara := Terreno3D.celda_de(libre) - c_nn
				_normal_muro = Vector3(cara.x, 0, cara.y).normalized()
				recorrido += Vector2(libre.x - p.x, libre.z - p.z).length()
				p = libre
			if rebotes_usados < h.rebotes:
				rebotes_vistos.append([p, _motivo_celda(sol_x, sol_z, sol_n, nuevo)])
				if sol_x or not sol_z:
					v.x = -v.x
				if sol_z or not sol_x:
					v.z = -v.z
				_rebotar(v - entrada_muro)
				return true
			# Un reactivo (pulsador, brasero, tótem…) o un enemigo en la casilla SÓLIDA contra la que choca también recibe el golpe: su casilla bloquea, así que el
			# proyectil nunca llegaría a su radio. Es lo que hacía la flecha de siempre (tocaba lo que había en la casilla donde paraba).
			var solidas: Array = []
			for cs in [[sol_x, Vector3(nuevo.x, p.y, p.z)], [sol_z, Vector3(p.x, p.y, nuevo.z)], [sol_n, nuevo]]:
				if bool(cs[0]) and not solidas.has(Lanzador3D.celda_de(cs[1] as Vector3)):
					solidas.append(Lanzador3D.celda_de(cs[1] as Vector3))
			# 13/12/2026: si lo para UNA casilla cuya forma se conoce, no acaba en su borde: entra y vuela hasta tocar el modelo (`_seguir_tramo`).
			var c_n: Vector2i = Lanzador3D.celda_de(nuevo)
			if sol_n and solidas.size() == 1 and _afinable(c_n):
				_tramo_celda = c_n
				_tramo_celdas = solidas
				_tramo_desde = p
				_tramo_dir = v.normalized()
				_tramo_mirado = false
				_sitio_logico = p
				var c_de: Vector2i = Lanzador3D.celda_de(p)
				_tramo_suelo = Lanzador3D.y_pies(c_de) if Lanzador3D.en_mapa(c_de) and Terreno3D.terrazas_suelo.is_empty() else p.y - 1.0
				return _seguir_tramo(nuevo)
			motivo_choque = _motivo_celda(sol_x, sol_z, sol_n, nuevo)
			_parar_en_muro(solidas, p, v.normalized())
			return false
		var c: Vector2i = Lanzador3D.celda_de(nuevo)
		var suelo_destino := Lanzador3D.y_pies(c) if Lanzador3D.en_mapa(c) else nuevo.y - 1.0
		if Terreno3D.perfil_relieve.is_valid() and Lanzador3D.en_mapa(c):
			suelo_destino = Terreno3D.y_superficie(nuevo)
		var alcanza_relieve := Terreno3D.perfil_relieve.is_valid() and not Terreno3D.es_agua(c)
		if (v.y < 0.0 or alcanza_relieve) and Lanzador3D.en_mapa(c) and nuevo.y < suelo_destino + 0.05:
			# Resolver el cruce en el segmento, sin dejar el impacto un paso por encima del suelo.
			var aire := p
			var tierra := nuevo
			for _i in range(10):
				var medio := aire.lerp(tierra, 0.5)
				var cm := Terreno3D.celda_de(medio)
				if not Terreno3D.en_mapa(cm):
					aire = medio
					continue
				var altura := Terreno3D.y_superficie(medio) if Terreno3D.perfil_relieve.is_valid() else Lanzador3D.y_pies(cm)
				if medio.y < altura + 0.05:
					tierra = medio
				else:
					aire = medio
			recorrido += Vector2(tierra.x - p.x, tierra.z - p.z).length()
			p = tierra
			c = Terreno3D.celda_de(p)
			p.y = Terreno3D.y_superficie(p) if Terreno3D.perfil_relieve.is_valid() else Lanzador3D.y_pies(c)
			if rebotes_usados < h.rebotes:
				var normal := _normal_de_fin("suelo", v.normalized())
				rebotes_vistos.append([p, "suelo"])
				v = v.bounce(normal) if v.dot(normal) < 0.0 else v
				p.y += 0.05
				_rebotar(normal)
				return true
			_contacto_celdas = [c]
			motivo_choque = "suelo"
			_terminar_o_volver("suelo")
			return false
	# El alcance se mide en el SUELO (lo que marca el anillo de casillas): un arco (`impulso_salida`) recorre más en 3D y, contado así, se acababa en el aire.
	recorrido += Vector2(nuevo.x - p.x, nuevo.z - p.z).length()
	p = nuevo
	return true


## Lo de siempre al chocar con casillas sólidas: golpea a los reactivos y enemigos de esas casillas y a lo que hay dentro, y acaba («muro»). `desde` y `dir` son el punto y el rumbo con que
## llegó al BORDE (con último tramo, los de la entrada: lo que recibe el golpe no cambia).
func _parar_en_muro(celdas: Array, desde: Vector3, dir: Vector3) -> void:
	_dar_aplazados()
	if not activo:
		return
	_parando = true                                    # ya está parando: lo que toque ahora se golpea, no se aplaza
	_golpear_celdas(celdas)
	if CHOQUE_POR_FORMA:
		_solo_en_celdas = celdas                     # 20/12/2026: solo lo que está DENTRO de las casillas que lo pararon, no lo de detrás cuya área asoma
	_golpes_areas(desde, desde + dir * Terreno3D.casilla * 1.05)         # lo que hay DENTRO de la casilla sólida (un pulsador, una antorcha…)
	_solo_en_celdas = []
	_contacto_celdas = celdas.duplicate()
	_terminar_o_volver("muro")


## 20/12/2026 · Para la revisión de colisiones fantasma: qué clase de casilla lo paró o lo hizo rebotar.
func _motivo_celda(sol_x: bool, sol_z: bool, sol_n: bool, nuevo: Vector3) -> String:
	var c: Vector2i = Lanzador3D.celda_de(nuevo)
	if not sol_n:
		return "esquina"
	if sol_x and sol_z and Lanzador3D.celda_de(Vector3(nuevo.x, p.y, p.z)) != Lanzador3D.celda_de(Vector3(p.x, p.y, nuevo.z)):
		return "esquina"
	if not Terreno3D.en_mapa(c):
		return "fuera_mapa"
	if Terreno3D.cubre_hielo(c):
		return "hielo"
	if not Terreno3D.bloqueada(c):
		return "altura"
	if Terreno3D.letra_de(c) == "#" and not forma_conocida(c):
		return "pared_terreno"
	if not forma_conocida(c):
		return "casilla_sin_forma"
	if Terreno3D.altura_magia(c) >= 1:
		return "casilla_alta"
	if h.retorna or volviendo or rebotes_usados < h.rebotes:
		return "casilla_rebota"
	return "casilla"


static func _nombre_obj(obj: Object) -> String:
	if obj is Reactivo3D:
		return String((obj as Reactivo3D).tipo)
	var sc: Script = obj.get_script() as Script
	if sc != null and sc.get_global_name() != &"":
		return String(sc.get_global_name())
	return String((obj as Node).name) if obj is Node else "?"


## 13/12/2026 · ¿Puede este proyectil volar su último tramo dentro de la casilla sólida `c`? Solo si lo que la cierra es un objeto de forma conocida (no un bloque de tierra, una cornisa ni un
## hielo gordo: esos llenan la casilla) y el proyectil no vuelve. `con_rebote` (20/12/2026, CHOQUE_POR_FORMA): lo que rebota también entra, y rebota en el modelo.
func _afinable(c: Vector2i, con_rebote: bool = false) -> bool:
	if not AFINAR_IMPACTO or h.retorna or volviendo or Terreno3D.fuente == null:
		return false
	if rebotes_usados < h.rebotes and not con_rebote:
		return false
	for b in _vias:
		if _vias[b].bloquea and Lanzador3D.celda_de(_vias[b].mundo) == c:
			return forma_conocida(b.celda)
	return Terreno3D.bloqueada(c) and Terreno3D.altura_magia(c) < 1 and not Terreno3D.cubre_hielo(c) and forma_conocida(c)


## ¿Toca el proyectil, con su centro en `q`, la forma de lo que ocupa la casilla `c`?
func _toca_modelo(c: Vector2i, q: Vector3) -> bool:
	var d := Vector3(v.x, 0.0, v.z)
	if d.length() > 0.001:
		q += d.normalized() * maxf(_radio_u - MARGEN_FORMA_U, 0.0)
	# La huella que conoce Terreno3D está en el presente. Trasladar la
	# consulta a esa huella en vez de mover al farol durante el apuntado.
	for b in _vias:
		if _vias[b].bloquea and Lanzador3D.celda_de(_vias[b].mundo) == c:
			return toca_forma(b.celda, q + (b.global_position - _vias[b].mundo))
	return toca_forma(c, q)


## 20/12/2026 · ¿Se conoce la forma de lo que ocupa la casilla sólida `c`? La de los objetos y piezas (`Terreno3D.es_parcial`) o, en una pared `#` de un mapa de letras,
## la de su decorado (`FormasHechizo`, solo para hechizos). Lo usan el proyectil, el haz y `Lanzador3D.trazar`: una sola regla para todas las formas.
static func forma_conocida(c: Vector2i) -> bool:
	if Terreno3D.es_parcial(c, true):
		return true
	return CHOQUE_POR_FORMA and Terreno3D.letra_de(c) == "#" and FormasHechizo.tiene(c)


## ¿Toca el punto `q` la forma de lo que ocupa `c`? (con el margen de siempre: el radio del cuerpo de la jugadora, `MARGEN_FORMA_U`)
static func toca_forma(c: Vector2i, q: Vector3) -> bool:
	if CHOQUE_POR_FORMA and Terreno3D.letra_de(c) == "#" and not Terreno3D.es_parcial(c, true) and FormasHechizo.tiene(c):
		return FormasHechizo.toca(c, q, MARGEN_FORMA_U)
	if CHOQUE_POR_FORMA and FormasHechizo.tiene_bajo(c):
		return FormasHechizo.toca_sin_bajo(c, q)           # 20/12 (Pablo): el decorado bajo (helechos, raíces, matas) se sobrevuela
	return Terreno3D.choca_huella(c, q)


## 20/12/2026 · Entra en la casilla sólida `c` (de forma conocida) para volar dentro hasta tocar su modelo. `por_x` / `por_z`: entra por una cara perpendicular a X / a Z (la que se refleja si rebota).
func _entrar_tramo(c: Vector2i, celdas: Array, _nuevo: Vector3, por_x: bool, por_z: bool) -> void:
	_tramo_celda = c
	_tramo_celdas = celdas
	_tramo_desde = p
	_tramo_dir = v.normalized()
	_tramo_mirado = false
	_tramo_por_x = por_x
	_tramo_por_z = por_z
	_sitio_logico = p
	var c_de: Vector2i = Lanzador3D.celda_de(p)
	_tramo_suelo = Lanzador3D.y_pies(c_de) if Lanzador3D.en_mapa(c_de) and Terreno3D.terrazas_suelo.is_empty() else p.y - 1.0


## 20/12/2026 · ¿Puede un hechizo cruzar la casilla sólida `c` (sin tocar su modelo) entrando desde `entra` y saliendo a `sale`? Las que no son pared «#», sí.
## La pared «#» es pared por diseño (el muro de la ruina, la masa del bosque): por sus huecos solo se pasa RECORTANDO UNA ESQUINA (entra y sale por dos caras vecinas,
## hacia una casilla que no es pared). Así la flecha que roza la esquina del muro no se para en el aire (rv26_barril_muro B), y la que atraviesa el muro de la ruina
## por un hueco entre piezas no llega a lo que solo se alcanza rebotando (lm_muro_esquina nd_*: la recta cruza casi una casilla de muro, 2 u).
## `cuerda`: cuánto recorre la recta dentro de `c` (u). Recortar la esquina es pasar menos de CUERDA_ESQUINA de casilla.
const CUERDA_ESQUINA: float = 0.3
static func cruza_pared(c: Vector2i, entra: Vector2i, sale: Vector2i, cuerda: float) -> bool:
	if Terreno3D.letra_de(c) != "#":
		return true
	if not Terreno3D.en_mapa(sale) or Terreno3D.letra_de(sale) == "#":
		return false
	return absi(sale.x - entra.x) == 1 and absi(sale.y - entra.y) == 1 and cuerda <= Terreno3D.casilla * CUERDA_ESQUINA


## La regla de `cruza_pared` para el último tramo del proyectil: entra donde empezó el tramo y sale por donde lo lleva su recta desde `q`.
func _cruza_pared_desde(c: Vector2i, q: Vector3) -> bool:
	if Terreno3D.letra_de(c) != "#":
		return true
	var d := Vector3(v.x, 0.0, v.z)
	if d.length() < 0.001:
		return false
	d = d.normalized()
	var s: float = 0.0
	while s < Terreno3D.casilla * 2.0:
		var pt: Vector3 = q + d * s
		var cq: Vector2i = Lanzador3D.celda_de(pt)
		if cq != c:
			var cuerda: float = Vector2(pt.x - _tramo_desde.x, pt.z - _tramo_desde.z).length()
			return cruza_pared(c, Lanzador3D.celda_de(_tramo_desde), cq, cuerda)
		s += 0.05
	return false


## 20/12/2026 · ¿Cierra la casilla `c` un paso de puzle (seto, bloque, puerta, muro rompible, barril…)? Esas paran el proyectil aunque pase junto al modelo, como siempre: los puzles
## cuentan con ellas. El decorado, los árboles, las piedras, los muros de ruina y los braseros no: se cruzan por sus huecos (la misma regla que la franja anti-colarse de la jugadora).
static func celda_cierra_paso(c: Vector2i) -> bool:
	var f: Terreno3D.FuenteSolidez = Terreno3D.fuente
	if f == null:
		return true
	for forma in f._formas_de(c):
		if f._cierra_paso(forma as Dictionary):
			return true
	return false


## Sale del último tramo sin tocar el modelo: sigue volando (cruza la casilla por su hueco). Los golpes aplazados de esa casilla no se dan: no tocó a nadie.
func _cruzar_hueco() -> void:
	_cruzando = _tramo_celda
	_tramo_celda = SIN_TRAMO
	_sitio_logico = Vector3.INF
	_aplazados = {}


## Un paso del último tramo. Acaba (devuelve false) al tocar el modelo, al ir a salir de la casilla, al llegar al suelo o, si su recta no toca el modelo, al pasar junto al centro de la casilla.
## 20/12/2026 (CHOQUE_POR_FORMA): al tocar el modelo, lo que rebota rebota AHÍ; y si la recta no toca el modelo y la casilla no cierra un paso de puzle, sigue volando por el hueco.
func _seguir_tramo(nuevo: Vector3) -> bool:
	var c: Vector2i = _tramo_celda
	var llega: bool = false
	var cruza: bool = CHOQUE_POR_FORMA and not celda_cierra_paso(c) and _cruza_pared_desde(c, nuevo)
	if nuevo.y < _tramo_suelo + 0.05:
		motivo_choque = "tramo_suelo"
		llega = true                                   # no se hunde en el suelo: acaba donde está
	elif Lanzador3D.celda_de(nuevo) != c:
		if cruza:
			_cruzar_hueco()                            # sale por el otro lado sin haber tocado nada
			return _paso_mundo(nuevo)
		motivo_choque = "tramo_sale"
		llega = true                                   # nunca sale de la casilla que lo paró: acaba donde está
	elif _toca_modelo(c, nuevo):
		var a: Vector3 = p
		var b: Vector3 = nuevo
		for _i in range(3):                            # afina el punto de contacto dentro del paso (un paso rápido mide 0,3 u)
			var m: Vector3 = a.lerp(b, 0.5)
			if _toca_modelo(c, m):
				b = m
			else:
				a = m
		if CHOQUE_POR_FORMA and _vias.is_empty() and not celda_cierra_paso(c):
			var centro := Vector2(b.x, b.z)
			var frente := centro + Vector2(v.x, v.z).normalized() * maxf(_radio_u - MARGEN_FORMA_U, 0.0)
			var cara := FormasHechizo.superficie(c, frente, MARGEN_FORMA_U)
			if not cara.is_equal_approx(frente) and (cara - centro).dot(Vector2(v.x, v.z)) >= 0.0:
				_cara_modelo = Vector3(cara.x, b.y, cara.y)
				_normal_muro = (b - _cara_modelo).normalized()
		if CHOQUE_POR_FORMA and rebotes_usados < h.rebotes:
			recorrido += Vector2(a.x - p.x, a.z - p.z).length()
			p = a
			var entrada_modelo := v
			rebotes_vistos.append([_cara_modelo if _cara_modelo != Vector3.INF else p, "modelo"])
			if _tramo_por_x or not _tramo_por_z:
				v.x = -v.x
			if _tramo_por_z or not _tramo_por_x:
				v.z = -v.z
			_cruzando = c                              # sale de la casilla por donde entró sin volver a chocar con ella
			_tramo_celda = SIN_TRAMO
			_sitio_logico = Vector3.INF
			_aplazados = {}                            # rebotar no golpea lo que hay dentro, como el rebote de siempre
			_rebotar(v - entrada_modelo)
			return true
		nuevo = b
		llega = true
		motivo_choque = "modelo"
	elif not _tramo_mirado:
		var centro: Vector3 = Terreno3D.centro_de(c, 0.0)
		if Vector2(centro.x - nuevo.x, centro.z - nuevo.z).dot(Vector2(v.x, v.z)) <= 0.0:
			_tramo_mirado = true                       # ya se aleja del centro sin haber tocado: si su recta no toca el modelo más adelante, acaba aquí, junto a él
			llega = not _tocara(c, nuevo)
			if llega and cruza:
				_cruzar_hueco()                        # su recta no toca el modelo: sigue por el hueco
				recorrido += Vector2(nuevo.x - p.x, nuevo.z - p.z).length()
				p = nuevo
				return true
			if llega:
				motivo_choque = "tramo_pasa_junto"
	if not llega or Lanzador3D.celda_de(nuevo) == c:
		recorrido += Vector2(nuevo.x - p.x, nuevo.z - p.z).length()
		p = nuevo
	if not llega:
		return true
	if is_inside_tree():
		global_position = p
	_tramo_celda = SIN_TRAMO
	_parar_en_muro(_tramo_celdas, _tramo_desde, _tramo_dir)
	return false


## 20/12/2026 · ¿Toca el modelo de `c` la recta del proyectil desde `desde` (fuera de la casilla), entre que entra en ella y que sale?
func _recta_toca(c: Vector2i, desde: Vector3) -> bool:
	var d := Vector3(v.x, 0.0, v.z)
	if d.length() < 0.001:
		return false
	d = d.normalized()
	var s: float = 0.0
	var dentro: bool = false
	while s < Terreno3D.casilla * 3.0:
		var q: Vector3 = desde + d * s
		if Lanzador3D.celda_de(q) == c:
			dentro = true
			if _toca_modelo(c, q):
				return true
		elif dentro:
			return false
		s += 0.08
	return false


## ¿Toca el modelo de `c` la recta del proyectil desde `desde` antes de salir de la casilla?
func _tocara(c: Vector2i, desde: Vector3) -> bool:
	var d := Vector3(v.x, 0.0, v.z)
	if d.length() < 0.001:
		return false
	d = d.normalized()
	var s: float = 0.1
	while s < Terreno3D.casilla * 1.5:
		var q: Vector3 = desde + d * s
		if Lanzador3D.celda_de(q) != c:
			return false
		if _toca_modelo(c, q):
			return true
		s += 0.1
	return false


## 13/12/2026 · ¿Se aplaza el golpe a `obj`? Sí cuando es un objeto (no un enemigo) de una casilla sólida de forma conocida a la que el proyectil está a punto de entrar: su área asoma de la
## casilla y el golpe saltaría antes de tocar el modelo. Queda anotado y se da al llegar (`_dar_aplazados`).
func _aplazar(obj: Node) -> bool:
	if _parando or not (obj is Node3D) or obj is Combate3D or _tramo_celda != SIN_TRAMO:
		return false
	var c: Vector2i = Lanzador3D.celda_de(_pos_objeto(obj as Node3D))
	var aqui: Vector2i = Lanzador3D.celda_de(p)
	if c == aqui or not Lanzador3D.en_mapa(c) or not _solida_vuelo(c) or not _afinable(c):
		return false
	var d := Vector3(v.x, 0.0, v.z)
	if d.length() < 0.001:
		return false
	d = d.normalized()
	for k in range(1, 13):                             # ¿es `c` la primera casilla en la que va a entrar?
		var q: Vector2i = Lanzador3D.celda_de(p + d * (float(k) * 0.1 * Terreno3D.casilla))
		if q != aqui:
			if q != c:
				return false
			_aplazados[obj.get_instance_id()] = obj
			return true
	return false


## Da los golpes aplazados, como los habría dado al llegar al borde: uno por objeto, y si pasa de `perfora` acaba de «golpe» en el sitio del objeto.
func _dar_aplazados() -> void:
	if _aplazados.is_empty():
		return
	var lista: Array = _aplazados.values()
	_aplazados = {}
	for obj in lista:
		if not activo:
			return
		if not is_instance_valid(obj) or golpeados.has((obj as Object).get_instance_id()) or not (obj as Object).has_method("on_spell_hit") or fuera_de_juego(obj):
			continue
		golpeados[(obj as Object).get_instance_id()] = true
		golpes_dados += 1
		_golpear_en_vuelo(obj as Node3D)
		if not volviendo and golpes_dados > h.perfora:
			_sitio_golpe = _pos_objeto(obj as Node3D)
			_contacto_celdas = [Lanzador3D.celda_de(_sitio_golpe)]
			_bebido = _lo_bebe(obj)
			motivo_choque = "golpe_aplazado:" + _nombre_obj(obj)
			_terminar_o_volver("golpe")
			return
		_sonar_impacto_vuelo("golpe", _pos_objeto(obj as Node3D))


## ---- 20/12/2026 · EL GOLPE LLEGA AL MODELO (revisión de colisiones fantasma) ----
## El área de muchos objetos es mayor que su modelo (la de un recolectable es la de recogerlo; la de una caldera, un brote o un nexo, una caja de casilla): el
## proyectil los golpeaba y se paraba en el aire, hasta más de 1 u antes de tocarlos. Ahora, si al entrar en su área el proyectil aún no toca la planta del modelo
## (la caja de sus mallas visibles), el golpe espera: se da al tocarla o, si la recta no llega a tocarla, en el punto más cercano (nunca se pierde un golpe que antes se daba).
## Los enemigos no esperan (su radio ya es su cuerpo). Los objetos sin mallas (nubes, vapor) tampoco.
static var GOLPE_EN_MODELO: bool = true
const MARGEN_MODELO_U: float = 0.1           ## u de más con que se da por tocada la planta del modelo
const LADO_MAX_MODELO_U: float = 6.0          ## una malla más ancha que esto no es el cuerpo del objeto (un suelo, un charco grande)
var _pend_modelo: Dictionary = {}             ## instance_id -> [obj, distancia del paso anterior]
var _solo_en_celdas: Array = []              ## mientras para contra casillas sólidas: solo se golpea lo que está en ellas
var _normal_golpe := Vector3.ZERO
var _normal_muro := Vector3.ZERO
var _cara_modelo := Vector3.INF
var _p_impacto: Vector3 = Vector3.INF         ## dónde se VE el impacto de un golpe: el punto del modelo del objeto más cercano al proyectil (INF = `p`)
static var _cajas_modelo: Dictionary = {}     ## instance_id -> [Transform3D global del objeto, Rect2 en planta (x, z)] (Rect2() vacío = sin mallas)


## La caja (mundo) de las mallas visibles de `obj`. AABB de tamaño 0 si no tiene.
static func caja_modelo(obj: Node3D) -> AABB:
	planta_modelo(obj)
	var e: Array = _cajas_modelo.get(obj.get_instance_id(), [])
	return e[2] if e.size() > 2 else AABB()


## La planta (x, z) de las mallas visibles de `obj`, en el mundo. Rect2 de tamaño 0 si no tiene.
static func planta_modelo(obj: Node3D) -> Rect2:
	var id: int = obj.get_instance_id()
	var tf: Transform3D = obj.global_transform
	if _cajas_modelo.has(id) and (_cajas_modelo[id] as Array)[0] == tf:
		return (_cajas_modelo[id] as Array)[1]
	var r := Rect2()
	var caja3 := AABB()
	var hay: bool = false
	var pila: Array = [obj]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).visible:
			var caja: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).mesh.get_aabb()
			if caja.size.x <= LADO_MAX_MODELO_U and caja.size.z <= LADO_MAX_MODELO_U:
				var r2 := Rect2(caja.position.x, caja.position.z, caja.size.x, caja.size.z)
				r = r2 if not hay else r.merge(r2)
				caja3 = caja if not hay else caja3.merge(caja)
				hay = true
		if n is Combate3D and n != obj:
			continue
		for h2 in n.get_children():
			pila.append(h2)
	if _cajas_modelo.size() > 4096:
		_cajas_modelo.clear()
	_cajas_modelo[id] = [tf, r if hay else Rect2(), caja3 if hay else AABB()]
	return r if hay else Rect2()


## Fijar el contacto antes de que el daño mueva al enemigo o añada mallas de estado.
## Los eventos y la materia conservan su ancla lógica, también cuando perfora.
func _golpear_en_vuelo(obj: Node3D) -> void:
	_normal_golpe = Vector3.ZERO
	_p_impacto = _punto_en_modelo(obj) if (not volviendo and golpes_dados > h.perfora) or h.efecto_impacto != "" else Vector3.INF
	_golpear(obj, v.normalized(), _pos_objeto(obj), p, _p_impacto)


## El punto de la caja del modelo de `obj` más cercano al proyectil (INF si no tiene mallas): donde se dibuja el impacto de un golpe.
func _punto_en_modelo(obj: Node3D) -> Vector3:
	if not GOLPE_EN_MODELO or obj == null:
		return Vector3.INF
	# Las mallas de estados (p. ej. fuego al recibir el golpe) aparecen después
	# del contacto. En los enemigos el impacto visual se posa en la cápsula del cuerpo.
	if obj is Combate3D and is_instance_valid(obj._col) and obj._col.shape is CapsuleShape3D:
		var capsula := obj._col.shape as CapsuleShape3D
		var tf: Transform3D = obj._col.global_transform
		tf.origin += _pos_objeto(obj) - obj.global_position
		var local: Vector3 = tf.affine_inverse() * p
		var eje := maxf(0.0, capsula.height * 0.5 - capsula.radius)
		var centro := Vector3(0,clampf(local.y,-eje,eje),0)
		var radial := local - centro
		# Si el paso acabó dentro, usar el lado de entrada, incluso al atravesar el eje.
		if radial.length_squared() < capsula.radius * capsula.radius:
			var entrada := tf.affine_inverse() * _p_previa
			var interior := local
			for _i in range(10):
				var medio := entrada.lerp(interior, 0.5)
				var eje_medio := Vector3(0, clampf(medio.y, -eje, eje), 0)
				if medio.distance_squared_to(eje_medio) < capsula.radius * capsula.radius:
					interior = medio
				else:
					entrada = medio
			centro = Vector3(0, clampf(entrada.y, -eje, eje), 0)
			radial = entrada - centro
		if radial.is_zero_approx():
			radial = tf.basis.inverse() * (-v)
		if radial.is_zero_approx():
			radial = Vector3.RIGHT
		_normal_golpe = (tf.basis.inverse().transposed() * radial).normalized()
		return tf * (centro + radial.normalized() * capsula.radius)
	var b: AABB = caja_modelo(obj)
	if _vias.has(obj) or _enemigos_previstos.has(obj):
		b.position += _pos_objeto(obj) - obj.global_position
	if b.size == Vector3.ZERO:
		return Vector3.INF
	return Vector3(clampf(p.x, b.position.x, b.end.x), clampf(p.y, b.position.y, b.end.y), clampf(p.z, b.position.z, b.end.z))


## Distancia en planta del centro del proyectil a la planta del modelo de `obj` (0 dentro; -1 si no se sabe: sin mallas).
func _dist_modelo(obj: Node3D, q: Vector3) -> float:
	var r: Rect2 = planta_modelo(obj)
	if _vias.has(obj):
		q -= _pos_objeto(obj) - obj.global_position
	if r.size == Vector2.ZERO:
		return -1.0
	var dx: float = maxf(maxf(r.position.x - q.x, 0.0), q.x - r.end.x)
	var dz: float = maxf(maxf(r.position.y - q.z, 0.0), q.z - r.end.y)
	return Vector2(dx, dz).length()


## ¿Espera el golpe a `obj` (aún no toca su modelo)? Si espera, lo apunta en `_pend_modelo` y `_dar_pendientes_modelo` lo dará.
func _esperar_modelo(obj: Node) -> bool:
	if not GOLPE_EN_MODELO or _parando or not (obj is Node3D) or obj is Combate3D or _tramo_celda != SIN_TRAMO:
		return false
	var id: int = obj.get_instance_id()
	if _pend_modelo.has(id):
		return true
	var d: float = _dist_modelo(obj as Node3D, p)
	if d < 0.0 or d <= _radio_u + MARGEN_MODELO_U:
		return false
	_pend_modelo[id] = [obj, d]
	return true


## Da los golpes que esperaban al modelo: al tocarlo, o al empezar a alejarse de él (ya pasó por el punto más cercano). `todos`: al acabar, los que queden.
func _dar_pendientes_modelo(todos: bool = false) -> void:
	if _pend_modelo.is_empty():
		return
	for id in _pend_modelo.keys():
		if not activo:
			return
		if not _pend_modelo.has(id):
			continue
		var e: Array = _pend_modelo[id]
		var obj: Object = e[0]
		if not is_instance_valid(obj) or golpeados.has(id) or fuera_de_juego(obj):
			_pend_modelo.erase(id)
			continue
		var d: float = _dist_modelo(obj as Node3D, p)
		if not todos and d > _radio_u + MARGEN_MODELO_U and d < float(e[1]) - 0.001:
			e[1] = d
			continue
		_pend_modelo.erase(id)
		golpeados[id] = true
		golpes_dados += 1
		_golpear_en_vuelo(obj as Node3D)
		if not volviendo and golpes_dados > h.perfora:
			_sitio_golpe = _pos_objeto(obj as Node3D)
			_contacto_celdas = [Lanzador3D.celda_de(_sitio_golpe)]
			_bebido = _lo_bebe(obj)
			motivo_choque = "golpe_modelo:" + _nombre_obj(obj)
			_terminar_o_volver("golpe")
			return
		_sonar_impacto_vuelo("golpe", _pos_objeto(obj as Node3D))


const VaporRio = preload("res://mundo/vapor_material_3d.gd")

func _flecha_sobre_rio() -> bool:
	return elemento == "fuego" and h.glifos.has("flecha") and lanz.get_meta("flechas_sobre_rio",false)


## Los objetos que no están en los grupos (pulsadores, antorchas, barriles, compuertas, tótems…) son Area3D en la capa reactiva: se encuentran con un rayo del tramo
## recorrido, como hacía `trazar`. Un objeto activable detiene el proyectil (más allá de `perfora`); una barrera que bloquea proyectiles también.
func _golpes_areas(desde: Vector3, hasta: Vector3) -> void:
	if not activo or not _choca_enemigos() or lanz == null or lanz.mundo == null:          # sin lanzador o sin mundo (pruebas del VFX) no hay a quién golpear: se salta
		return
	var plano: Vector3 = Vector3(hasta.x - desde.x, 0.0, hasta.z - desde.z)
	var largo: float = plano.length()
	if largo < 0.0001:
		return
	var c: Vector2i = Lanzador3D.celda_de(desde)
	var y: float = desde.y if (h.gravedad != 0.0 or absf(v.y) > 0.01) else ((Lanzador3D.y_pies(c) + Terreno3D.ALTO_NIVEL * 0.5) if Terreno3D.en_mapa(c) else desde.y)
	if not Terreno3D.terrazas_suelo.is_empty() and h.gravedad == 0.0:
		y = Terreno3D.suelo_magia(desde) + Terreno3D.ALTO_NIVEL * 0.5      # 22/12: en una rampa, sobre el suelo inclinado
	var espacio: PhysicsDirectSpaceState3D = lanz.mundo.get_world_3d().direct_space_state
	for hit in _areas_vuelo(espacio, Vector3(desde.x, y, desde.z), plano / largo, largo):
		var obj: Node = hit["obj"]
		if not is_instance_valid(obj) or golpeados.has(obj.get_instance_id()):
			continue
		if not _solo_en_celdas.is_empty() and obj is Node3D and not _solo_en_celdas.has(Lanzador3D.celda_de(_pos_objeto(obj as Node3D))):
			continue
		if obj.has_method("bloquea_proyectiles") and bool(obj.call("bloquea_proyectiles", lanz)):
			if obj is Node3D:
				_contacto_celdas = [Lanzador3D.celda_de(_pos_objeto(obj as Node3D))]
			motivo_choque = "bloquea_proyectiles:" + _nombre_obj(obj)
			_terminar_o_volver("muro")
			return
		if not obj.has_method("on_spell_hit") or fuera_de_juego(obj):
			continue
		# 28/12/2026 (playtest de la tapadera): el vapor es AIRE y no para nada. Su caja (4,2 u) se comía las flechas que la cruzaban. El frío y el viento le hacen lo suyo y siguen.
		if obj is VaporRio:
			if not seco and Lanzador3D.reacciona_a(obj, data, v.normalized(), h):
				golpeados[obj.get_instance_id()] = true
				_golpear_en_vuelo(obj as Node3D)
			continue
		if obj.has_method("acepta_proyectil") and not obj.call("acepta_proyectil", elemento):
			continue
		if _esperar_modelo(obj):
			continue                                   # 20/12/2026: su área llega antes que su modelo: el golpe se da al tocar el modelo
		if _aplazar(obj):
			continue                                   # 13/12/2026: su área asoma de la casilla en la que va a entrar: el golpe se da al tocar el modelo
		golpeados[obj.get_instance_id()] = true
		golpes_dados += 1
		_golpear_en_vuelo(obj as Node3D)
		if not volviendo and golpes_dados > h.perfora:
			_sitio_golpe = _pos_objeto(obj as Node3D)
			_contacto_celdas = [Lanzador3D.celda_de(_sitio_golpe)]
			_bebido = _lo_bebe(obj)
			motivo_choque = "golpe_area:" + _nombre_obj(obj)
			_terminar_o_volver("golpe")
			return
		_sonar_impacto_vuelo("golpe", _pos_objeto(obj as Node3D))


## Golpea (una vez por objeto y tramo) a los reactivos y enemigos cuya casilla está en `celdas`. Solo se usa al chocar con una casilla sólida.
func _golpear_celdas(celdas: Array) -> void:
	if not _choca_enemigos() or lanz == null or not lanz.is_inside_tree():             # sin lanzador en el árbol (pruebas del VFX) se salta el golpe de casillas
		return
	for grupo in ["combate3d", "reactivo3d"]:
		for obj in lanz.get_tree().get_nodes_in_group(grupo):
			if fuera_de_juego(obj) or golpeados.has((obj as Object).get_instance_id()):
				continue
			if not celdas.has(Lanzador3D.celda_de(_pos_objeto(obj as Node3D))):
				continue
			golpeados[(obj as Object).get_instance_id()] = true
			golpes_dados += 1
			_golpear(obj, v.normalized(), _pos_objeto(obj as Node3D), p)


func _rebotar(normal: Vector3 = Vector3.ZERO) -> void:
	_sonar_impacto_vuelo("golpe")
	rebotes_usados += 1
	if REBOTE_RENUEVA_ALCANCE:
		# 17/12/2026 (Pablo: «rebote suma alcance, es como si volviera a lanzarse»): desde el rebote vuelve a tener su alcance entero (también en la previsión).
		_max_recorrido = recorrido + (h.distancia_max if h.distancia_max > 0.0 else Hechizo.LIM_DISTANCIA) * Terreno3D.casilla
	if seco:
		prevision["rebotes"] = int(prevision.get("rebotes", 0)) + 1
		return                                         # `al_rebotar` son acciones (hijos, sonidos): en seco no
	rebotado.emit(_cara_modelo if _cara_modelo != Vector3.INF else p, normal.normalized() if not normal.is_zero_approx() else v.normalized())
	disparar_evento("al_rebotar", p, v.normalized())


## `busca`: gira la velocidad hacia el enemigo vivo más cercano del cono delante (`BUSCA_COS`, más abierto con más `busca`) y dentro de BUSCA_ALCANCE_CAS, hasta `busca × GIRO_BASE` rad/s.
## Ignora a los ya golpeados en este tramo (así un hijo que encadena no vuelve al que acaba de herir).
## 28/11: además, si el hechizo enciende braseros, también los braseros APAGADOS cuentan como blanco (el más cercano de enemigos y braseros).
func _buscar(dt: float) -> void:
	if lanz == null or not lanz.is_inside_tree():
		return
	var dir: Vector3 = v.normalized()
	var mejor: Vector3 = Vector3.ZERO
	var mejor_d: float = INF
	var cos_cono: float = lerpf(BUSCA_COS, BUSCA_COS - 2.0 * BUSCA_COS_POR_NIVEL, clampf((h.busca - 1.0) / 2.0, 0.0, 1.0))
	for e in lanz.get_tree().get_nodes_in_group("combate3d"):
		if not is_instance_valid(e) or e.get("muerto") == true or golpeados.has((e as Object).get_instance_id()):
			continue
		if e.has_method("apuntable") and not e.apuntable():
			continue                                    # 6/11: el canouro con niebla no se deja fijar
		var a: Vector3 = _pos_objeto(e as Node3D) + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0) - p
		var dist: float = a.length()
		if dist < 0.01 or dist > BUSCA_ALCANCE_CAS * Terreno3D.casilla or dir.dot(a / dist) < cos_cono:
			continue
		if dist < mejor_d:
			mejor_d = dist
			mejor = a / dist
	# 28/11 (Pablo): `busca` también persigue BRASEROS APAGADOS, pero solo si este hechizo los enciende de verdad (`reaccion_a` == "enciende": el fuego, el magma… no el agua ni la tierra, y un brasero
	# ya encendido no atrae). Mismo cono y alcance que con enemigos; gana el más cercano de todos. Se apunta a la misma altura a la que `_golpes_del_paso` mide el acierto (pies + CENTRO_ENEMIGO_U).
	# Solo se recorre el grupo `brasero3d` (los braseros), no todos los reactivos.
	for b in lanz.get_tree().get_nodes_in_group(Reactivo3D.GRUPO_BRASERO):
		if not is_instance_valid(b) or golpeados.has((b as Object).get_instance_id()) or not b.has_method("reaccion_a"):
			continue
		if b.reaccion_a(data, h) != "enciende":
			continue
		var ab: Vector3 = _pos_objeto(b as Node3D) + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0) - p
		var dist_b: float = ab.length()
		if dist_b < 0.01 or dist_b > BUSCA_ALCANCE_CAS * Terreno3D.casilla or dir.dot(ab / dist_b) < cos_cono:
			continue
		if dist_b < mejor_d:
			mejor_d = dist_b
			mejor = ab / dist_b
	if mejor_d == INF:
		return
	var ang: float = dir.angle_to(mejor)
	if ang < 0.0001:
		return
	var giro: float = minf(ang, h.busca * GIRO_BASE * dt)
	v = dir.slerp(mejor, giro / ang) * v.length()


## B5: las zonas vivas de hechizo que ocupan la casilla `c`: elemento -> [zonas]. Son las ZonaV2 con pulso del lanzador (llama, campo) y los charcos de `Lanzador3D.zonas_cruce`. Una zona que ya se
## está borrando no cuenta (el fuego que acaba de apagarse no enciende el viento).
static func zonas_en(lanzador: Lanzador3D, c: Vector2i) -> Dictionary:
	var r: Dictionary = {}
	for lista in [lanzador._zonas_v2, lanzador.zonas_cruce]:
		for z in lista:
			if not is_instance_valid(z) or (z as Node).is_queued_for_deletion() or not (z as Lanzador3D.ZonaV2).celdas.has(c):
				continue
			var e: String = (z as Lanzador3D.ZonaV2).elemento
			if not r.has(e):
				r[e] = []
			(r[e] as Array).append(z)
	return r


## B5: al ENTRAR en una casilla nueva, mira si la ocupa una zona de otro hechizo con la que haya cruce (`CRUCES`). Solo al entrar: un proyectil lento que tarda tres fotogramas en salir de una
## casilla no se transforma tres veces. Un cruce por casilla (el primero de la fila de su elemento).
func _cruzar_zonas() -> void:
	if lanz == null or not lanz.is_inside_tree() or not CRUCES.has(elemento):
		return
	var c: Vector2i = Lanzador3D.celda_de(p)
	# El viento puede tocar el muro después de entrar en la casilla.
	if elemento == "viento":
		for z: Lanzador3D.ZonaV2 in lanz._zonas_v2:
			if is_instance_valid(z) and z.muro != null and not z.is_queued_for_deletion() and z.toca_muro(p, _radio_u, _radio_u):
				_cruce(CRUCES["viento"]["fuego"], c, [z])
				return
	if c == _celda_cruce:
		return
	_celda_cruce = c
	if not Lanzador3D.en_mapa(c):
		return
	var zonas: Dictionary = zonas_en(lanz, c)
	if elemento == "viento" and zonas.has("fuego"):
		zonas["fuego"] = zonas["fuego"].filter(func(z: Lanzador3D.ZonaV2) -> bool: return z.muro == null)
		if zonas["fuego"].is_empty():
			zonas.erase("fuego")
	var fila: Dictionary = CRUCES[elemento]
	for otro in fila:
		if zonas.has(otro):
			_cruce(fila[otro] as Dictionary, c, zonas[otro] as Array)
			return


## B5: ejecuta una fila de `CRUCES`. En seco (previsión) solo anota el cruce y deja que el proyectil siga el mismo camino (se acaba o se transforma), sin tocar el suelo ni avisar.
func _cruce(f: Dictionary, c: Vector2i, zonas: Array) -> void:
	cruces_vistos.append({"accion": String(f["accion"]), "aviso": String(f["aviso"]), "celda": c})
	if seco:
		(prevision["cruces"] as Array).append({"reaccion": String(f["previsto"]), "celda": c, "accion": String(f["accion"])})
	match String(f["accion"]):
		"apagar", "costra":
			if not seco:
				Terreno3D.estados.mantener(c, EstadosSuelo3D.VAPOR)
				if String(f["accion"]) == "costra":
					Terreno3D.estados.mantener(c, EstadosSuelo3D.ESCOMBRO)      # R3: la lava que se enfría deja costra (escombro 6 s: frena y para proyectiles)
			_terminar("cruce")
		"encender":
			_transformar(f)
		"descargar":
			_descargar_en_zona(zonas)
			_terminar("cruce")
	if not seco:
		Mundo3D.avisar_reaccion(String(f["aviso"]), Terreno3D.centro_de(c, Terreno3D.y_pies(c)), null)


## B5 · «encender»: el proyectil pasa a ser de otro elemento SIN dejar de volar (misma velocidad, mismo camino). Se reconstruye el hechizo con la runa de la fila y los mismos glifos, así hereda
## todo lo del nuevo elemento (la quema, el daño por tics, lo que deja). La potencia (sobrecarga) y la profundidad se conservan, y también el hijo de «al impactar» (C3), que no sale del elemento.
func _transformar(f: Dictionary) -> void:
	var rune: RuneData = load(String(f["runa"])) as RuneData
	if rune == null:
		return
	var nuevo: Hechizo = Hechizo.construir(rune, h.glifos, h.calidad, false, h.orden_glifos)
	if nuevo == null:
		return
	nuevo.potencia = h.potencia
	nuevo.haz_de_jugadora = h.haz_de_jugadora       # 27/12 (`HAZ_CORTO`)
	nuevo.profundidad = h.profundidad
	for ev in h.eventos:
		for a in (h.eventos[ev] as Array):
			if (a as Dictionary).has("glifos_hijo"):
				var lista: Array = nuevo.eventos.get(ev, []) as Array
				lista.append((a as Dictionary).duplicate(true))
				nuevo.eventos[ev] = lista
	h = nuevo
	data = rune
	elemento = nuevo.elemento
	estado = nuevo.estado_materia if MATERIA_V2.has(nuevo.estado_materia) else ESTADO_RESERVA_V2
	_actualizar_sonido_vuelo()


## B5 · «descargar»: el rayo que cruza un charco descarga sobre TODA la zona de agua (y el agua que la toca): daño del hechizo a quien esté dentro, y la zona pasa a `electrificada`. Es la
## descarga de siempre (`_descarga`) con las casillas de la zona; `golpeados` es la lista de «ya tocados», así el proyectil no vuelve a herir al mismo enemigo en su siguiente paso.
func _descargar_en_zona(zonas: Array) -> void:
	if data == null:
		return
	var celdas: Array = []
	for z in zonas:
		for k in (z as Lanzador3D.ZonaV2).celdas:
			if not celdas.has(k):
				celdas.append(k)
	_descarga({"data": data, "elemento": elemento, "celdas": celdas, "tocados": golpeados, "dir": v.normalized() if v.length() > 0.001 else Vector3.RIGHT, "origen": p}, {})
	if not seco:
		for k in celdas:
			Terreno3D.estados.mantener(k as Vector2i, EstadosSuelo3D.ELECTRIFICADA)


## Los objetos que toca el proyectil en su posición: enemigos y reactivos a menos de radio + RADIO_ENEMIGO_U (en planta) y dentro de la ventana vertical. Uno por objeto y tramo.
func _golpes_del_paso() -> void:
	_dar_pendientes_modelo()
	if not activo:
		return
	_golpes_areas(_p_previa, p)
	if not activo:
		return
	if _choca_enemigos() and lanz != null and lanz.is_inside_tree():
		for grupo in ["combate3d", "reactivo3d"]:
			for obj in lanz.get_tree().get_nodes_in_group(grupo):
				if not activo:
					return
				if fuera_de_juego(obj) or golpeados.has((obj as Object).get_instance_id()):
					continue
				var c: Vector3 = _pos_objeto(obj as Node3D) + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0)
				var plano: Vector3 = c - p
				plano.y = 0.0
				if plano.length() > _radio_u + RADIO_ENEMIGO_U or absf(c.y - p.y) > _radio_u + VENTANA_Y_U:
					continue
				if _esperar_modelo(obj):
					continue                                   # 20/12/2026: su área llega antes que su modelo: el golpe se da al tocar el modelo
				if _aplazar(obj):
					continue                               # 13/12/2026: igual que en `_golpes_areas`
				golpeados[(obj as Object).get_instance_id()] = true
				golpes_dados += 1
				_golpear_en_vuelo(obj as Node3D)
				if not volviendo and golpes_dados > h.perfora:
					_sitio_golpe = _pos_objeto(obj as Node3D)
					_contacto_celdas = [Lanzador3D.celda_de(_sitio_golpe)]
					_bebido = _lo_bebe(obj)
					motivo_choque = "golpe_radio:" + _nombre_obj(obj)
					_terminar_o_volver("golpe")
					return
				_sonar_impacto_vuelo("golpe", _pos_objeto(obj as Node3D))
	if lanz != null and not seco and h.golpea_lanzador and not volviendo and not _golpeo_lanzador and edad > SEGURIDAD_S and lanz.jugador != null and is_instance_valid(lanz.jugador):
		var al_j: Vector3 = _pos_lanzador() - p
		al_j.y = 0.0
		if al_j.length() <= _radio_u + RADIO_ENEMIGO_U and lanz.jugador.has_method("recibir_dano"):
			_golpeo_lanzador = true
			lanz.jugador.call("recibir_dano", h.dano, p)
			if elemento == "viento":
				VfxToyJuego.aura_viento(lanz.jugador, 0.85)
			disparar_evento("al_golpear", p, v.normalized(), {"obj": lanz.jugador})


## Estela y `al_viajar`: lo que toca según lo recorrido.
func _rastro() -> void:
	if seco:
		return                                         # estela y `al_viajar` son efectos: en seco no
	if h.estela != "" and recorrido + (PASO_ESTELA_U if recorrido == 0.0 else 0.0) >= _estela_sig:
		_estela_sig = recorrido + PASO_ESTELA_U
		lanz.vfx_hechizo.emit(h.estela, p, elemento)
	var acciones: Array = h.eventos.get("al_viajar", []) as Array
	for i in range(mini(acciones.size(), _viaja_sig.size())):
		if recorrido >= float(_viaja_sig[i]):
			_viaja_sig[i] = float(_viaja_sig[i]) + maxf(float((acciones[i] as Dictionary).get("cada", 1.0)), 0.1) * Terreno3D.casilla
			eventos_vistos.append("al_viajar")
			_accion(acciones[i] as Dictionary, p, v.normalized(), {})


## 7/12/2026 (Pablo: «que no moje todo el grid, solo lo que tendría sentido»): ¿se bebe `obj` la materia de este hechizo? El embudo de agua (Pulsador3D)
## se bebe el agua que le entra y la manda por su surco: el proyectil que para no deja charco ni casillas mojadas alrededor.
func _lo_bebe(obj: Object) -> bool:
	return is_instance_valid(obj) and obj.has_method("bebe_materia") and bool(obj.call("bebe_materia", elemento))


## Acaba la ida: si `retorna`, da la vuelta (nuevo tramo: puede volver a golpear a todos); si no, acaba.
func _terminar_o_volver(causa: String) -> void:
	_fin_de_ida(causa)


func _fin_de_ida(causa: String) -> void:
	if h.retorna and not volviendo:
		_sonar_impacto_vuelo(causa)
		volviendo = true
		golpeados.clear()
		golpes_dados = 0
		recorrido = 0.0
		_sitio_golpe = Vector3.INF
		_bebido = false
		_contacto_celdas = []
		edad = 0.0
		if v.length() < VEL_MIN_PROYECTIL:
			v = Vector3.RIGHT * maxf(h.velocidad * Terreno3D.casilla, VEL_MIN_PROYECTIL)
		return
	_terminar(causa)


## Las casillas de donde sale el momento «final» de un proyectil que se ha parado en `sitio`: la superficie que tocó (`_contacto_celdas`) y la casilla en la que
## está; si no tocó nada (llegó a su alcance), las de su volumen (`_celdas_en`).
func celdas_de_contacto(sitio: Vector3, dir_fin: Vector3) -> Array:
	if _contacto_celdas.is_empty():
		return _celdas_en(sitio, dir_fin)
	var r: Array = _contacto_celdas.duplicate()
	var aqui: Vector2i = Terreno3D.celda_de(sitio)
	if not r.has(aqui) and Terreno3D.en_mapa(aqui):
		r.append(aqui)
	return r


## Contacto audible del proyectil, incluso si perfora, rebota o comienza a regresar.
func _sonar_impacto_vuelo(causa: String, en: Vector3 = Vector3.INF) -> void:
	if seco or causa in ["retorno", "cruce"] or not is_instance_valid(lanz):
		return
	var sitio: Vector3 = en if en != Vector3.INF else _sitio_golpe if causa == "golpe" and _sitio_golpe != Vector3.INF else p
	if causa in ["golpe", "muro", "suelo"]:
		preload("res://enemigos/audicion_sala.gd").emitir(lanz, "hechizo", sitio, 3.5)
	lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), sitio, self)


## Acaba el proyectil (H2): `al_impactar` si lo paró un golpe, `al_detenerse` en cualquier otra causa.
## El momento final de los glifos sale una vez; recoger un retorno no genera ese pulso.
func _terminar(causa: String) -> void:
	if not activo:
		return
	if not _pend_modelo.is_empty():
		_dar_pendientes_modelo(true)          # 20/12/2026: acaba antes de llegar al modelo de lo que esperaba: el golpe se da ahora, como antes
		if not activo:
			return
	if not _aplazados.is_empty():
		_dar_aplazados()                               # 13/12/2026: acaba por otra causa antes de entrar en la casilla del objeto: el golpe aplazado se da ahora (puede acabarlo de «golpe»)
		if not activo:
			return
	activo = false
	_parar_sonido_vuelo()
	motivo_fin = causa
	if causa == "muro" and _cara_modelo != Vector3.INF:
		p = _cara_modelo  # _sitio_logico conserva el borde para materia y finales.
	if causa == "golpe" and _p_impacto != Vector3.INF:
		# 20/12/2026: el impacto de un golpe se VE en el modelo del objeto (una planta o un brote están por debajo del vuelo: antes estallaba en el aire encima). La materia y los finales salen de donde estaba.
		if _sitio_logico == Vector3.INF:
			_sitio_logico = p
		p = _p_impacto
	if is_inside_tree():
		global_position = p
	# 13/12/2026: con último tramo, `p` es donde se VE el impacto (la superficie del modelo) y `p_log` el sitio de siempre (el borde de la casilla), del que salen la materia y los finales.
	var p_log: Vector3 = _sitio_logico if _sitio_logico != Vector3.INF else p
	var dir_fin: Vector3 = v.normalized() if v.length() > 0.001 else Vector3.RIGHT
	if causa == "cruce":
		# B5: el proyectil se gastó en el cruce con la zona de otro hechizo (vapor, descarga): no aplica su materia donde está ni salta ningún final (ni el hijo de «al impactar»: no impactó).
		# El VFX lo recibe como un fin sin choque («alcance»: se encoge y se va), que es el que ya sabe dibujar.
		if seco:
			prevision["fin"] = p
			prevision["causa"] = causa
		else:
			terminado.emit("alcance", p, -dir_fin, "")
		quedandose = false
		_revisar_fin()
		return
	# En un objeto con contorno, p_log puede quedar en la casilla libre
	# anterior. Si la copa detuvo la bola, no depositar allí agua o plasma.
	var copa: Dictionary = {}
	var bola_basica := elemento in ["agua", "fuego"] and h.glifos == {"flecha": 1} and h.semiejes.is_equal_approx(Vector3.ONE * Sigils.RADIO_BASE_V2)
	if bola_basica and causa == "muro" and lanz != null and is_instance_valid(lanz.mundo) and lanz.mundo.has_method("contacto_arbusto"):
		copa = lanz.mundo.call("contacto_arbusto", p, _contacto_celdas)
		if not copa.is_empty():
			p_log = p
	if not seco:
		_sonar_impacto_vuelo(causa)
		if causa in ["suelo", "muro", "golpe"] and elemento == "agua" and h.glifos == {"flecha": 1} and lanz != null and is_instance_valid(lanz.mundo) and lanz.mundo.has_method("impacto_arbusto_agua"):
			if not copa.is_empty():
				lanz.mundo.call("impacto_arbusto_agua", p, copa)
			elif causa != "muro" or not bola_basica:
				lanz.mundo.call("impacto_arbusto_agua", p)
		terminado.emit(causa, p, _normal_de_fin(causa, dir_fin), _material_de_fin(causa))      # A1: el VFX recibe el fin con su normal y su material
	if (causa == "muro" or causa == "suelo") and not seco and lanz != null:
		Sensacion3D.impacto_mundo(lanz, p, dir_fin, h.elemento, _radio_u, causa)      # gamefeel lote 4: parar contra el mundo se nota
	var celdas_final: Array = []
	if causa != "retorno":
		# el sitio del impacto es donde se para; si lo paró un golpe, donde está lo golpeado (un goblin en el agua se hiela con su casilla, no la de antes)
		var sitio: Vector3 = _sitio_golpe if (causa == "golpe" and _sitio_golpe != Vector3.INF) else p_log
		if copa.is_empty() and not (causa == "golpe" and _bebido):
			_aplicar_materia_en_el_sitio(sitio, dir_fin)    # 7/12/2026 (Pablo): lo que se bebe la materia (el embudo, el agua) no la deja en el suelo de alrededor
		if seco:
			prevision["fin"] = sitio
			prevision["causa"] = causa
			return                                      # momentos y finales son efectos: en seco no
		if causa == "suelo" and elemento in ["agua", "fuego"] and lanz != null and is_instance_valid(lanz.mundo) and lanz.mundo.has_method("impacto_bola_hierba"):
			lanz.mundo.call("impacto_bola_hierba", h, sitio)
		# MOMENTO «final» (ᚱ + flecha = el pulso sale donde choca, sin caso especial). 29/10 (Pablo): si se paró CONTRA algo (pared, barrera, objeto, enemigo, suelo), sale
		# de la SUPERFICIE DE CONTACTO (la casilla tocada más la de delante, donde está), no de todo el volumen; así entra en la veta o el agua que ha tocado. Si llegó a su alcance sin tocar nada, del volumen.
		celdas_final = celdas_de_contacto(sitio, dir_fin)
	_disparar_final("al_impactar" if causa == "golpe" else "al_detenerse", causa, p_log, dir_fin, celdas_final)
	var expirar: Callable = func() -> void:
		quedandose = false
	# §0.3: donde se para (llega, choca o golpea) se queda `permanencia` s y luego desaparece; sin permanencia, desaparece ya. La vuelta de un `retorna` no se queda.
	if h.permanencia > 0.0 and causa != "retorno":
		quedandose = true
		_despues(h.permanencia, expirar)
	else:
		expirar.call()
	_revisar_fin()


## Normal de la superficie para el dibujo. Sin geometría se usa la dirección de llegada.
func _normal_de_fin(causa: String, dir_fin: Vector3) -> Vector3:
	if causa == "golpe" and not _normal_golpe.is_zero_approx():
		return _normal_golpe
	if causa == "suelo":
		return Terreno3D.normal_relieve_en(p) if Terreno3D.perfil_relieve.is_valid() and not Terreno3D.es_agua(Terreno3D.celda_de(p)) else Vector3.UP
	if causa == "muro":
		if not _normal_muro.is_zero_approx():
			return _normal_muro
		if _sitio_logico != Vector3.INF and Vector2(dir_fin.x, dir_fin.z).length() > 0.001:
			return Vector3(-dir_fin.x, 0.0, -dir_fin.z).normalized()      # 13/12/2026: paró contra el modelo de un objeto (no contra la cara recta de una casilla): de cara a quien lo lanzó
		return Vector3(-signf(dir_fin.x), 0.0, 0.0) if absf(dir_fin.x) >= absf(dir_fin.z) else Vector3(0.0, 0.0, -signf(dir_fin.z))
	return -dir_fin


## A1: el material de lo que paró al proyectil, solo para el dibujo: la letra del mapa de la casilla de contacto (muro, suelo); "" si no hay (un golpe, el alcance). Aún no hay tabla letra → material.
func _material_de_fin(causa: String) -> String:
	if (causa == "muro" or causa == "suelo") and not _contacto_celdas.is_empty() and Lanzador3D.en_mapa(_contacto_celdas[0] as Vector2i):
		return Lanzador3D.letra_de(_contacto_celdas[0] as Vector2i)
	return ""


## ESPEC §0.3 (regla de impacto, 19/10): al PARARSE (alcance, choque, suelo, golpe más allá de `perfora`, frenado) el proyectil aplica su MATERIA una vez en el sitio: el agua va a
## AguaSim y forma el charco, el fuego prende lo que arda y deja el suelo quemado, el hielo hiela, la tierra levanta su bloque, el rayo descarga… Es el EFECTO DEL IMPACTO, no
## permanencia: lo que dura lo decide la materia. Dura `persiste` + `permanencia` (como lo que nace quieto: el bloque de tierra vive su `persiste`; el fuego, su zona). La
## `permanencia` además deja el cuerpo del proyectil colgado ese tiempo (`quedandose`, en `_terminar`). Antes de parar ya fue golpeando reactivos y enemigos (`_golpes_del_paso`):
## a quien ya recibió el golpe NO se le repite (`tocados` parte de `golpeados`). Sin lanzador o sin mundo (pruebas del VFX) se salta, en vez de fallar.
## 28/10 (Pablo): la flecha de TIERRA solo golpea (pedrada + retroceso, en vuelo): sin ᛉ ni ᛜ no levanta bloque al pararse (ESPEC §0.3). Con `permanencia` o `solidez` > 0 sí.
func _aplicar_materia_en_el_sitio(pos: Vector3, dir: Vector3) -> void:
	if lanz == null or lanz.mundo == null or not lanz.is_inside_tree() or not MATERIA_V2.has(estado):
		return
	var props: Dictionary = g["props"]
	if elemento == "tierra" and h.permanencia <= 0.0 and float(props.get("solidez", 0.0)) <= 0.0:
		return
	var celdas: Array = _celdas_en(pos, dir)
	if _flecha_sobre_rio():
		# Si se agota el alcance en el aire, no depositar plasma en el cauce inferior.
		celdas = celdas.filter(func(c: Vector2i) -> bool: return Terreno3D.letra_de(c) != "~")
	if celdas.is_empty():
		return
	if estado == "liquido" and Lanzador3D.bloqueada(Terreno3D.celda_de(pos)):
		# 23/12: contra la pared de un pozo, el agua escurre al pozo.
		var antes: Vector2i = Terreno3D.celda_de(pos - dir.normalized() * Terreno3D.casilla)
		if Terreno3D.en_mapa(antes) and Terreno3D.es_hueco_cauce(antes) and not celdas.has(antes):
			celdas = [antes]
	var niveles: int = Lanzador3D.GeometriaV2.niveles(g)
	var vida: float = h.persiste + h.permanencia if (h.persiste + h.permanencia) > 0.0 else -1.0       # -1 = cada materia usa la suya de siempre
	var ctx: Dictionary = {"data": data, "elemento": elemento, "g": g, "celdas": celdas, "niveles": niveles, "vida": vida,
		"origen": pos, "dir": dir, "estado": estado, "fraccion": 1.0, "tocados": golpeados.duplicate(), "golpes": [], "impacto": true}
	_vivir(ctx, float(props.get("solidez", 0.0)), false)


## Las casillas que ocupa el volumen del hechizo CENTRADO en `pos` (el mismo elipsoide que `GeometriaV2.celdas`, sin adelantarlo: el proyectil ya está donde tiene que estar).
func _celdas_en(pos: Vector3, dir: Vector3) -> Array:
	var cas: float = Terreno3D.casilla
	var d := Vector2(dir.x, dir.z)
	d = d.normalized() if d.length() > 0.001 else Vector2.RIGHT
	var perp: Vector2 = d.orthogonal()
	var sx: float = float(g["x"])
	var sz: float = float(g["z"])
	var o := Vector2(pos.x, pos.z)
	var c0: Vector2i = Terreno3D.celda_de(pos)
	var n: int = int(ceilf(maxf(sx, sz * 2.0))) + 1
	var salida: Array = []
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			var c := Vector2i(c0.x + dx, c0.y + dz)
			if not Terreno3D.en_mapa(c):
				continue
			var rel: Vector2 = (Vector2((float(c.x) + 0.5) * cas, (float(c.y) + 0.5) * cas) - o) / cas
			var lz: float = rel.dot(d)
			var lx: float = rel.dot(perp)
			if (lz * lz) / (sz * sz) + (lx * lx) / (sx * sx) <= 1.0 or c == c0:
				salida.append(c)
	return salida

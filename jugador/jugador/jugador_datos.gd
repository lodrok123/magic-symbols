# Jugador3D, capa 1 de 9: datos: constantes, ajustes en static var, señales, variables y preloads, con el factor de atuendo.
extends Node3D

const MAX_NIVELES_SUBIBLES: int = 1      ## 3/11/2026: lo que la jugadora puede ESCALAR de una casilla a otra, NO un límite de los hechizos (la altura de un bloque ya no se capa ni se rechaza)

## Tope propio de un nivel (0 = sin tope propio: vale MAX_NIVELES_SUBIBLES). Terra Fina lo pone a 2 (tres alturas: pies, pelvis y
## pecho del titán) y lo suelta al salir; así Bosque y los hechizos siguen con 1.
static var tope_niveles_nivel: int = 0

## 11/12/2026 (MS-360, Pablo: «Con rampa y hechizos. Saltar tenemos que ver cómo integrarlo»): a +1 ya NO se sube saltando. En el aire no se entra en una casilla
## más alta que el suelo del que despegó (`_y_apoyo`) más TOLERANCIA_SUELO: se sube por rampa, escalera o hechizo (el escalón de suelo + tierra mide medio nivel y
## se encadena: 0 → escalón → +1). El salto sigue para cruzar huecos y bajar. `sube_saltando_nivel = true` devuelve lo de antes en un nivel (Terra Fina y la
## maqueta de Monte Sumicio, hechos para subir saltando, hasta que tengan sus rampas; lo ponen al montarse y lo sueltan al salir).
static var sube_saltando_nivel: bool = false

const GRAVEDAD: float = 22.0

const VEL_SALTO: float = 8.4

const TOLERANCIA_SUELO: float = 0.55        ## desnivel que se camina sin saltar (de puente a suelo, escalón)

const TOLERANCIA_AIRE: float = 0.35         ## lo que una casilla puede estar por encima de tus pies en el aire

const RADIO_CUERPO: float = 0.25            ## 11/12/2026: medio ancho del cuerpo contra paredes de altura, muros y casas (antes, 0: medio cuerpo en la roca)

const MULT_NADO: float = 0.4

## NADO DESACTIVADO DE MOMENTO (Pablo, 16/10): nadar se salta los puzles del tronco (el río del Bosque 01 se cruza con el tronco-puente y el estanque
## con el tronco del estanque). Con false el jugador NO entra al agua andando: el agua se comporta como una pared. Sigue funcionando el nado si algo lo
## mete dentro (el hielo que se derrite bajo los pies, el agua que sube) para que no quede atrapado. Para probar el nado o un nivel que lo quiera:
## `Jugador3D.nado_permitido = true`.
static var nado_permitido: bool = false

const TASA_TREPAR: float = 3.5              ## u/s al salir trepando de un foso (cauce hondo / cuenca): 0,94 u en ~0,27 s

const HUNDIDO: float = 0.35               ## 6.8: los pies quedan a ALTO_AGUA - 0,35 (flota en la superficie)

## 6/11 (bloque A4, valor de partida para que Pablo lo afine): 0,7 → 0,4 s de invulnerabilidad tras recibir un golpe. Con 0,7 s un enemigo que pegaba dos veces seguidas casi nunca llegaba a hacer el segundo golpe y el combate cuerpo a cuerpo no tenía riesgo.
## 22/11 (G7, Pablo aprobó la revisión del feedback): 0,4 → 0,6 s. Con el coordinador de combate (G2) pueden pegarle dos a la vez, y ahora la invulnerabilidad se VE (parpadeo de
## brillo, ya no desaparece). No más de 0,8: `TrampaDragon3D.TICK_S` (0,8) tiene que seguir siendo mayor para que cada haz entre.
const INVULNERABLE: float = 0.6

## G7: el golpe recibido en el cuerpo, como el de los enemigos: blanco DESTELLO_BLANCO_S, luego rojo que se apaga en DESTELLO_ROJO_S; aplastamiento SQUASH_GOLPE que vuelve en SQUASH_GOLPE_S.
## Mientras dure la invulnerabilidad, el cuerpo parpadea con un brillo (COLOR_INVULNERABLE) en vez de apagarse (antes `pj.visible` y en las fotos desaparecía justo al recibir).
static var DESTELLO_BLANCO_S: float = 0.05

static var DESTELLO_ROJO_S: float = 0.2

static var COLOR_GOLPE: Color = Color(1.0, 0.18, 0.12)

static var ENERGIA_GOLPE: float = 2.5

static var COLOR_INVULNERABLE: Color = Color(1.0, 0.95, 0.9)

static var ENERGIA_INVULNERABLE: float = 0.9

static var HZ_PARPADEO: float = 7.0                  ## encendidos por segundo (antes 7 apagados por segundo)

static var SQUASH_GOLPE: Vector3 = Vector3(1.2, 0.82, 1.2)

static var SQUASH_GOLPE_S: float = 0.18

## G7: tambaleo del golpe GRANDE (`Sensacion3D.tamano_golpe` = 2): empujón y bloqueo más largos que el golpe normal (4,5 y T_GOLPE).
static var EMPUJE_GOLPE: float = 4.5

static var EMPUJE_GOLPE_GRANDE: float = 7.0

static var T_GOLPE_GRANDE: float = 0.5

const TICK_VENENO: float = 0.5               ## s entre dos pulsos del veneno (envenenar)

## 6/11 (Pablo, chamán v2): VENENO QUE SE ACUMULA. Cada golpe del chamán (`envenenar_pila`) añade una pila; cada pila hace PILA_VENENO_DPS por segundo y dura PILA_VENENO_S s (temporizador propio).
const PILA_VENENO_MAX: int = 3

const PILA_VENENO_DPS: float = 2.0

const PILA_VENENO_S: float = 10.0            ## 2/12/2026 (Pablo, tras el playtest del lavado: «Sí, a 10 s»): antes 4 s, que caducaban antes de llegar al agua; con 10 s lavarse ahorra daño de verdad

const VENENO_PUEDE_MATAR: bool = false       ## false: el veneno (pilas, nubes, pantano) nunca baja la vida de 1

## 2/12/2026 (regla de Pablo: el agua lava el veneno y la baba): quedar mojada (`aplicar_estado("agua")`), nadar o pisar una casilla `mojada` quita el veneno (el de ambiente y las pilas del chamán).
## Una zona fija de veneno (pantano) lo vuelve a poner mientras sigas dentro: es lo correcto. Con LAVA_PISAR_MOJADO a false solo lavan el hechizo/golpe de agua y nadar (no la casilla mojada).
const AGUA_LAVA_VENENO: bool = true

const LAVA_PISAR_MOJADO: bool = true

const LAVADO_ROTULO_S: float = 1.0           ## s mínimos entre dos rótulos «Lavado» (en un pantano que reenvenena cada fotograma no debe parpadear)

## 6/11 (bloque B7, fuego amigo suave): `dano_ambiental` es el daño de lo que NO es un golpe (tu propia llama, tu suelo electrificado, la quemadura de un limo): respeta la invulnerabilidad,
## sube la viñeta y el HUD, pero no empuja, no corta el gesto ni da hitstop (cada tic congelaría el juego). Como el veneno, no la mata: fallo que evita = morir quemada por tu propio hechizo.
const AMBIENTAL_PUEDE_MATAR: bool = false

const VINETA_AMBIENTAL: float = 0.3          ## intensidad de la viñeta roja de un tic ambiental (el golpe de un goblin usa 0,6-1,0)

const COLOR_AMBIENTAL: Dictionary = {"fuego": Color(1.0, 0.5, 0.2), "rayo": Color(1.0, 0.92, 0.3)}

## `aplicar_estado(elemento, segundos)`: los estados de personaje mínimos (D3 del limo). Agua → mojada (más lenta); hielo → ralentizada; fuego → quemada (daño por tics); rayo → aturdida (no hay aturdir
## propio: se queda en ralentizada muy fuerte durante pocos segundos).
const MOJADA_X: float = 0.8

const HIELO_X: float = 0.5

const RAYO_X: float = 0.3

const RAYO_ATURDE_S: float = 0.6             ## el rayo no dura lo que el resto (ESTADO_ATAQUE_S del limo = 3 s): una descarga aturde un instante

const QUEMADA_DANO: float = 2.0              ## por tic de la quemada

const QUEMADA_TICK: float = 0.5

const ELECTRIFICADA_DANO: float = 2.0        ## por descarga del suelo electrificado que pisa

const ELECTRIFICADA_TICK: float = 1.0        ## s entre descargas (la primera, al pisarlo); 1 s y no 0,5 porque cada una la aturde 0,6 s y mas seguidas la dejarian sin moverse

const TIEMPO_REAPARECER: float = 1.5         ## 6/12 (tanda 1): 2,2 → 1,5, a la par de la pantalla de muerte (1,45 s)

const T_GOLPE: float = 0.35

const T_LANZAR: float = 0.9

## --- 6.6 Voltereta: ≤ 1 casilla, colisiona paso a paso, sin daño mientras dura, reutilización larga ---
## 6/11 (bloque A4, valor de partida): la recarga baja de 4 s a 1,5 s: con 4 s la esquiva no se podía usar como parte del combate (un enemigo la gastaba y tocaba comérselo todo).
const TIEMPO_VOLTERETA: float = 1.5          ## segundos hasta poder repetirla

const DIST_VOLTERETA: float = 1.0            ## casillas

## 6/12 (auditoría de gamefeel, tanda 1; `static var` para afinarlas en vivo, como las de Sensacion3D):
##   · la voltereta duraba lo que su clip (0,91 s en la jugadora): 1 casilla a 2,5 u/s, MÁS LENTA que correr (3,0). Ahora dura DUR_VOLTERETA s y el clip se acelera
##     lo que haga falta para caber (0 = la duración del clip, como antes). 0,5 s → 4,6 u/s.
##   · INV_VOLTERETA: fracción de la voltereta sin daño (1 = toda, como antes).
static var DUR_VOLTERETA: float = 0.5

static var INV_VOLTERETA: float = 1.0

## 6/12 (tanda 1; es el punto 2.1 de PLAN_GAMEFEEL_2026-11-22): con el hechizo YA FUERA (`fase_accion()` = lanzar/recuperacion), el resto del clip de lanzar se puede cortar:
## rodar y subir la guardia lo cortan al instante; andar, pasados T_COLA_LANZAR s (para que se vea el remate del gesto si solo se mantiene una tecla de moverse).
## Un haz sostenido NO se corta (el gesto dura lo que el haz). Antes de que salga el hechizo no se cancela nada (pendiente de decisión de Pablo).
## 9/12 (merge con el cast de fase A): es el ÚNICO corte del lanzamiento. Andar (entrada ≥ UMBRAL_ENTRADA_CANCELAR) u otra página (`pulsacion_lanzar`) cortan pasados
## T_COLA_LANZAR s desde que salió el hechizo (`marcar_disparo`); rodar y la guardia, al instante. Todos cierran el libro con su «clac» (`_cerrar_libro_cast`)
## y anotan `cast_cancelado` con el motivo. La ventana cuenta tiempo de juego: el hitstop de salida del hechizo (`Sensacion3D.juice_hechizo`) no la consume.
static var LIBRE_TRAS_LANZAR: bool = true

static var T_COLA_LANZAR: float = 0.10

## La pose y la confirmación de juego se registran por separado. Solo
## Lanzador3D confirma la salida. Los observadores nunca crean hechizos.
signal hito_cast(accion: int, hito: String, cola: float)

var accion_cast := 0

var _disparo_confirmado := false

const UMBRAL_ENTRADA_CANCELAR: float = 0.3         ## 9/12: módulo mínimo del vector de entrada de movimiento para cortar la cola

## --- 6.7 Beber poción: bloqueado mientras bebe; cura al terminar; un golpe la interrumpe ---
const T_BEBER: float = 1.5

const CURA_POCION: float = 40.0

## --- 11.13 Hielo: resbala. Sobre agua helada la velocidad no sigue al teclado al instante: se acerca a ella poco a poco ---
const HIELO_ACEL: float = 3.0                ## u/s² con las teclas puestas (andar = 1,6 u/s: ~0,5 s en alcanzarlo)

const HIELO_FRENO: float = 0.9               ## u/s² sin teclas: cuesta frenar (de 1,6 u/s patinas ~1,4 u)

const HIELO_GIRO: float = 0.35               ## el giro de la mirada va a esta fracción de lo normal

## --- 4/11 (Pablo, Bosque 02) Movimiento: aceleración andar↔correr y giro del cuerpo ---
## 15/12/2026: con la jugadora andando a 1,12 u/s (antes 1,6) el salto a correr (3,0) es mayor. La rampa pasa de 0,3 a 0,4 s y la vuelta de 0,15 a 0,2 s
## para acelerar lo mismo que antes (4,7 u/s²), y el clip cambia antes (0,4 / 0,25 en vez de 0,6 / 0,4): con la cadencia por velocidad (abajo) el andar
## se acelera hasta ×1,5 y el correr entra a ×0,6, así que el cambio es un trote y no un tirón.
const T_ANDAR_A_CORRER: float = 0.4          ## s en pasar de la velocidad de andar a la de correr (rampa lineal) al pulsar correr

const T_CORRER_A_ANDAR: float = 0.2          ## s en volver de correr a andar al soltar la tecla de correr

const FRACCION_CORRE_ENTRA: float = 0.4      ## el clip y los pasos pasan a «correr» cuando la velocidad real pasa de andar + 0,4 · (correr − andar)…

const FRACCION_CORRE_SALE: float = 0.25      ## …y vuelven a «andar» por debajo de andar + 0,25 · (correr − andar) (la histéresis evita que parpadee)

## 15/12/2026 · CADENCIA POR VELOCIDAD (arranques, frenadas y giros): el clip de andar o correr va a la velocidad a la que se mueve el cuerpo de verdad
## (`vel_suelo`) y no siempre a la nominal. Al arrancar, al dar media vuelta (el cuerpo frena y vuelve a acelerar), con la guardia alta o en la rampa
## andar ↔ correr las piernas ya no van a tope con el cuerpo casi parado, ni despacio con el cuerpo lanzado. Entre CADENCIA_MIN y CADENCIA_MAX veces la
## velocidad nominal del clip. `false` = como antes (siempre ×1).
static var CADENCIA_POR_VELOCIDAD: bool = true

static var CADENCIA_MIN: float = 0.6

static var CADENCIA_MAX: float = 1.5

## 15/12/2026 · CLIPS DE MARCHA (Pablo: «revisados los clips, aprobados»): al soltar las teclas con el cuerpo en marcha suena la FRENADA; al invertir el rumbo
## (más de MARCHA_VUELTA_GRADOS) la MEDIA VUELTA, que lleva ella el giro del cuerpo; al echar a andar desde parada, el ARRANQUE. El cuerpo lo sigue moviendo
## el juego igual que antes (los clips van «en el sitio», Pj3D.MARCHA). Cada interruptor en `false` = como antes. Solo la jugadora del juego.
static var MARCHA_FRENADAS: bool = true

static var MARCHA_VUELTAS: bool = true

static var MARCHA_ARRANQUES: bool = true

## 15/12 (Pablo, vídeo: «sería mejor un cambio de dirección más natural»): la media vuelta con clip era un pivote en seco sobre el sitio. Con esto encendido,
## al invertir el rumbo NO suena el clip: sigue andando o corriendo y da la vuelta en una CURVA corta: el cuerpo gira a CURVA_GIRO_* °/s (más despacio que
## el giro normal), avanza hacia donde mira el cuerpo (no hacia las teclas) a CURVA_VEL de su velocidad, y la cabeza va por delante (Pj3D.girar_hacia).
## Apagado, vuelve la media vuelta con clip.
static var MARCHA_VUELTA_CURVA: bool = true

## 15/12 (Pablo: «ok 1, 2 y 4»): GIRO EN PARADO Y ARRANQUE GIRANDO. Quieta, si pulsas hacia un lado o hacia atrás:
##  · más de GIRO_PARADO_GRADOS (casi de espaldas): pivota sobre el sitio con el clip de giro (Pj3D.MARCHA «vuelta_parada_*») y luego echa a andar;
##  · entre ARRANQUE_GIRO_GRADOS y eso: gira el cuerpo con el giro normal mientras arranca.
## En los dos casos NO avanza de espaldas ni de lado mientras gira (antes iba a toda velocidad hacia las teclas con el cuerpo aún girando): la velocidad
## entra según el cuerpo se encara (`_freno_giro`).
static var MARCHA_GIRO_PARADO: bool = true

const GIRO_PARADO_GRADOS: float = 110.0

const ARRANQUE_GIRO_GRADOS: float = 50.0

var _arranca_girando: bool = false

## 15/12: inclinación en las curvas (Pj3D.inclinar): grados por cada °/s de giro a la velocidad de correr, y tope.
const INCLINA_POR_GIRO: float = 0.035

const INCLINA_MAX: float = 9.0

const CURVA_GIRO_ANDAR: float = 380.0        ## °/s: 180° ≈ 0,5 s

const CURVA_GIRO_CORRER: float = 460.0       ## °/s: 180° ≈ 0,4 s

const CURVA_VEL: float = 0.6                 ## parte de la velocidad que lleva en lo más cerrado de la curva

const CURVA_FIN_GRADOS: float = 25.0         ## ° que faltan al acabar la curva (el resto, el giro normal)

var _curva: bool = false

const MARCHA_VUELTA_GRADOS: float = 135.0

var _marcha_tipo: String = ""               ## el clip de marcha que manda ahora ("" = ninguno)

var _marcha_t: float = 0.0

var _marcha_dur: float = 0.0

var _marcha_yaw0: float = 0.0                ## rumbo del cuerpo al empezar la media vuelta

var _marcha_n: int = -1                      ## la llamada de `_animar` en que el clip de marcha siguió vivo (si no es la última, ya no manda)

var _n_animar: int = 0

var _mov_antes: Vector3 = Vector3.ZERO

var _dir_marcha: Vector3 = Vector3.ZERO      ## el último rumbo de las teclas (la media vuelta compara el nuevo con este, no con el cuerpo)

var _rumbo_antes: float = 0.0                ## rumbo del cuerpo antes del giro de este fotograma

var _v_reciente: float = 0.0                 ## velocidad de marcha reciente (cae a 4 u/s²): la frenada y la vuelta miran esta, no la del fotograma

const VEL_GIRO_ANDAR: float = 600.0          ## °/s como máximo que gira el cuerpo andando (180° ≈ 0,3 s con la cola del suavizado)

const VEL_GIRO_CORRER: float = 720.0         ## °/s corriendo

## --- 27/10 Empujar bloques (docs/EMPUJAR_BLOQUES.md) ---
const T_EMPUJAR: float = 0.35                ## s apretando contra un bloque pegado antes de que ceda

const EMPUJE_CARDINAL: float = 0.8           ## componente mínima (de la dirección normalizada) para contar como «hacia una cara»: la diagonal (0,71) no empuja

const EMPUJE_TOQUE: float = 0.30             ## u: con el contorno del bloque conocido, está «pegada» si un paso así de corto hacia él ya choca (12/11)

const EMPUJE_PEGADA: float = 0.3            ## × casilla: lo que hay que haberse adelantado desde el centro de su casilla hacia el bloque (a ≤ 0,7 · S de su centro)

const T_LANZAR_SOSTENIDO_MAX: float = 12.0  ## tope (s) de un lanzamiento con el gesto sostenido (haz con mucha permanencia)

const VEL_CLIP_CARGA: float = 0.4           ## velocidad del clip `empujar` mientras carga los T_EMPUJAR s sin moverse (se lee el esfuerzo)

const ZANCADA_EMPUJAR: float = 0.9          ## u/s de suelo por cada 1,0 de velocidad del clip `empujar` (ESTIMADO, afinar a ojo; como walk x1,6 = 1,6 u/s en commit 93fd42f7): la velocidad del clip = la real del bloque / esto

signal murio

signal reaparecio

## F4 (29/10): el aguante cambió. `activo` = hay calor o frío en la zona (o aún se está recuperando): el HUD (Pipeline) muestra la barra SOLO entonces.
signal aguante_cambio(valor: float, activo: bool)

signal nado_cambiado(nadando: bool)

signal vida_cambiada(vida: float, maxima: float)

signal dano_recibido(cantidad: float)             ## A3 (estadísticas): un golpe que de verdad ha quitado vida (no el absorbido por barrera o bálsamo)

func _init() -> void:
	tinta.factor_atuendo = factor_atuendo

func factor_atuendo(requerido: String) -> float:
	if not is_instance_valid(pj):
		return 1.0
	return Atuendos.factor(pj.atuendo_actual(), requerido)

func radio_botin(base: float) -> float:
	return base * factor_atuendo("atuendo_verde")

var pj: Pj3D = null

var mundo: Node3D = null

var lanz: Lanzador3D = null

var tinta: Tinta = Tinta.new()               ## el maná (15/10): lo gasta el Lanzador3D al soltar, lo pinta `_actualizar_hud`

## 5/12 (decisión de Pablo): la GUARDIA, la cúpula que se sostiene con el botón derecho o C (jugador/guardia.gd). La crea `_process` la primera vez (así vale también en las escenas que no pasan por `montar`).
var guardia: Guardia = null

var vida: float = 100.0

var muerto: bool = false

var nadando: bool = false

var en_suelo: bool = true

var bloqueado: bool = false

var salto_activo: bool = true         ## R4 (17/10): false = Espacio no salta (el laboratorio de recetas usa Espacio para lanzar)

var vy: float = 0.0

var _caida_plataforma: Dictionary = {}

var puntos_inicio: Vector3 = Vector3.ZERO

## La pantalla de «Has muerto» (Fase 14.3). Si existe, ella decide cuándo reaparece el jugador; si no, reaparece solo a los TIEMPO_REAPARECER.
var pantalla_muerte: PantallaMuerte = null

var _mirada: Vector3 = Vector3(0, 0, 1)

var _empuje: Vector3 = Vector3.ZERO

var _t_lanzar: float = 0.0

var _lanzando: bool = false

var _lanzar_sostenido: bool = false          ## 6/12: el clip de lanzar en curso sostiene un haz (no se corta con LIBRE_TRAS_LANZAR)

var _t_cola_lanzar: float = 0.0              ## 6/12: s que lleva en la recuperación del lanzamiento (hechizo ya fuera)

var _roll_acelerado: bool = false            ## 6/12: la voltereta en curso lleva el clip acelerado (DUR_VOLTERETA); al acabar vuelve a 1

var _t_golpe: float = 0.0

var _t_inv: float = 0.0

## 6/11 (Pablo, «El elemental»): ENRAIZADA. Las raíces del elemental de bosque la sujetan `_t_enraizada` s: no anda, no corre, no salta, no rueda y no la empuja nada; SÍ puede lanzar hechizos
## (la tinta, el libro y el cast no dependen de las piernas). Se pone con `enraizar(s)` (no se acorta si ya lo estaba más) y se quita sola, al morir o con `liberar_raices()`.
var _t_enraizada: float = 0.0

var _t_est_vel: float = 0.0                       ## 6/11 (`aplicar_estado`): s que le quedan al estado que la frena (mojada, ralentizada, aturdida)

var _x_est_vel: float = 1.0                       ## ... y por cuánto multiplica su velocidad (el más fuerte de los activos)

var _nombre_est_vel: String = ""                  ## 10/11: cuál de los tres es («mojada», «ralentizada», «aturdida»), para que un antídoto lo quite

var _t_quemada: float = 0.0                       ## s que le quedan de quemada (2 de daño ambiental cada QUEMADA_TICK)

var _tick_quemada: float = 0.0

var _tick_electrica: float = 0.0                  ## s hasta la proxima descarga del suelo electrificado (0 = la siguiente es inmediata)

## 6/11: el último `recibir_dano` lo paró la barrera (burbuja o cúpula del Lanzador3D). Se reinicia al principio de cada `recibir_dano`; lo lee quien acaba de pegar (el elemental, que se queda aturdido).
var golpe_absorbido_por_barrera: bool = false

var _beber_id: String = "pocion"                 ## F3: qué poción se está bebiendo (la grande tarda lo mismo)

## F4 (29/10): AGUANTE 0–100, la barra de las zonas con calor o frío. Baja `aguante_s` de la tabla por segundo (el frío ×`mojada_x` si estás mojada), a 0 quita `dano_s` de vida por segundo y
## fuera de todo estado sube `rellena_s` (20) por segundo. `protegida(estado)` lo anula. Se guarda en la partida (`jugadora.aguante`).
const AGUANTE_MAX: float = 100.0

const TICK_AGUANTE: float = 0.5                  ## s entre dos pulsos del daño por aguante agotado (como el veneno)

var aguante: float = AGUANTE_MAX

var aguante_activo: bool = false

var _aguante_emitido: float = AGUANTE_MAX

var _t_dano_aguante: float = 0.0

var _acum_dano_aguante: float = 0.0

var _t_brasero: float = 0.0                      ## s que faltan para volver a mirar si hay un brasero cerca (se cachea PERIODO_BRASERO)

var _brasero_cerca: bool = false

var _veneno_t: float = 0.0                       ## s que le quedan de veneno (envenenar)

var _veneno_dps: float = 0.0

var _veneno_tick: float = 0.0

var _pilas_veneno: Array[float] = []             ## 6/11: s que le quedan a cada pila de veneno del chamán (máx PILA_VENENO_MAX)

var _pila_tick: float = 0.0

var _t_ultimo_lavado: float = -10.0              ## 2/12: cuándo (s del reloj) salió el último rótulo «Lavado»

var _t_muerte: float = 0.0

var _ultima: Vector3 = Vector3.ZERO

var _salto_antes: bool = false

var _vel_andar: float = 1.6

var _vel_correr: float = 3.0

var _hud_texto: Label = null

## 24/10: la vida, los frascos y la barra de tinta y el consumible equipado (Q/R) los pinta y gestiona `HudEoW` (presentacion/ui/hud_eow.gd); antes eran aquí dos barras de ColorRect.
var hud_eow: HudEoW = null

var carga: CargarObjeto3D = null            ## 4/11: coger y lanzar objetos (jugador/cargar_objeto_3d.gd); sus siete enganches en este archivo llevan «carga»

var _t_sin_combate: float = 99.0             ## s desde el último golpe recibido: con menos de TINTA_COMBATE s la tinta se recupera más despacio

var _f7_previa: bool = false

const TINTA_COMBATE: float = 6.0

const Y_BARRAS: float = 14.0                 ## px desde arriba donde empiezan la barra de vida y la de tinta (5/12, Pablo: «sube la vida a la esquina superior izquierda»; antes 80, por un texto de depuración que ya no sale en los niveles)

var _trepando: bool = false                  ## cauce hondo: está saliendo de un foso (sube a TASA_TREPAR hasta pisar el suelo)

var _y_apoyo: float = 0.0                    ## 11/12 (MS-360): altura de los pies la última vez que pisaba suelo (en el aire no se sube por encima de esto + TOLERANCIA_SUELO)

var caidas_al_agua: int = 0

var saltos: int = 0

## 18/12/2026 (Pablo: «busca una animación para saltar, intégrala en el bucle»): el salto de UAL en `_animar_salto` (despegue → en el aire en bucle → aterrizaje).
var _despego_saltando: bool = false          ## el vuelo empezó con Espacio (no cayendo de un borde): se ve el despegue

var _t_aire: float = 0.0                     ## s en el aire (solo cuenta mientras `_animar` llega al salto)

var _t_cae_corre: float = 0.0                ## 26/12: s del aterrizaje en carrera de Mid que está sonando (0 = el de siempre; < 0 = acaba de tocar suelo, por decidir)

var _t_aterrizaje: float = -1.0              ## s desde que tocó suelo con el clip de aterrizar puesto (< 0 = no aterriza)

const T_AIRE_CAIDA: float = 0.12             ## una caída sin saltar más corta que esto (bajar un bordillo) no cambia de clip

const T_ATERRIZAR_ANDANDO: float = 0.15      ## si al tocar suelo ya se mueve, el aterrizaje solo se ve esto antes de volver a andar o correr

var _t_roll: float = 0.0                    ## lo que queda de voltereta (0 = no ruedas)

var _roll_dir: Vector3 = Vector3.ZERO

var _roll_vel: float = 0.0

var _roll_total := TIEMPO_VOLTERETA

var _roll_cd: float = 0.0                    ## reutilización

var _roll_previa: bool = false

var _t_beber: float = 0.0

var _t_gesto: float = 0.0                    ## lo que queda de un gesto (`gesto()`: agacharse, ofrecer, saludo...); 0 = no hay

## true mientras el jugador EMPUJA un bloque (`BloqueEmpujable3D`, 27/10): al andar suena el clip `empujar` (bucle, sin avance) en vez de `walk`/`run`. Lo calcula `_gestionar_empuje` cada fotograma: es true
## mientras anda con dirección cardinal contra un bloque pegado a ella (aunque no se mueva: así se lee «está atascado») y mientras va ACOPLADA a él moviéndose (su posición la marca el bloque); false al soltar,
## al alejarse o si nada/lanza/rueda/hace un gesto. A los `T_EMPUJAR` s de empujar llama a `bloque.empujar(dir)`.
var empujando: bool = false

var _t_empuje: float = 0.0                   ## s que lleva apretando contra el bloque

var _bloque_empuje: Node = null              ## el bloque que empuja (o que acaba de soltar y aún resbala)

var _dir_empuje: Vector2i = Vector2i.ZERO

var _acoplada: bool = false                 ## el bloque que empuja se mueve y su posición manda la de ella

var _dist_empuje: float = 0.0                ## u entre ella y el centro del bloque al acoplarse (se mantiene)

var _lat_empuje: float = 0.0                 ## su coordenada lateral al acoplarse (la entrada lateral se ignora)

var _vel_clip_empuje: float = 1.0            ## velocidad del clip `empujar` (la pone `_gestionar_empuje`, la usa `_animar`)

var _f8_previa: bool = false

## 28/10 · C1 GOLPE CUERPO A CUERPO (tecla F, `GolpeCuerpo`): lo que queda del golpe (0 = no hay), la reutilización, la tecla de antes, el retardo hasta el impacto y si ya salió. `_t_golpe` NO es esto: es el golpe RECIBIDO.
var _t_pegar: float = 0.0

var _pegar_cd: float = 0.0

var _pegar_previa: bool = false

var _pegar_retardo: float = 0.0

var _pegar_hecho: bool = true

var _pegar_dir: Vector3 = Vector3(0, 0, 1)

var ultimo_golpe_cuerpo: Dictionary = {}     ## el resumen del último golpe (GolpeCuerpo.impactar); lo lee la prueba

signal golpe_cuerpo_dado(resumen: Dictionary)

## 28/10 · C4: rodó a tiempo bajo un aviso (C3) y ganó el tiempo bruja (`TiempoBruja`). `aviso` es el AvisoAtaque3D esquivado.
signal esquiva_perfecta(aviso: AvisoAtaque3D)

var esquivas_perfectas: int = 0

var _director: Node = null                 ## Sensacion3D.DirectorSensacion (lote 3)

## Gamefeel (28/10, `Sensacion3D`): s que le quedan congelada (el hitstop compartido de sus golpes y el de recibir uno) y la voltereta pulsada cuando aún no podía rodar.
var _t_hitstop: float = 0.0

var _roll_guardado: float = 0.0

var _roll_guardado_mov: Vector3 = Vector3.ZERO

var _pegar_guardado: float = 0.0              ## 22/11 (G1): s reales que le quedan al golpe F pulsado cuando aún no podía golpear (0 = nada guardado)

var _vel_hielo: Vector3 = Vector3.ZERO       ## velocidad real sobre el hielo (u/s); fuera del hielo es la del teclado

## 29/10 (gamefeel lote 4): la velocidad de andar REAL (u/s) con el arranque y la frenada de `Sensacion3D.velocidad_suelo` (fuera del hielo; en el hielo, `_vel_hielo`).
## `corriendo` es lo que la cámara lee para adelantarse más.
var vel_suelo: Vector3 = Vector3.ZERO

var corriendo: bool = false

var vel_marcha: float = -1.0                 ## 4/11: velocidad de andar/correr de ahora (u/s), con rampa entre `_vel_andar` y `_vel_correr`; −1 = aún sin estrenar

var corre_real: bool = false                 ## 4/11: va CORRIENDO de verdad (la velocidad real ya pasó el umbral): lo que miran el clip run/walk y los pasos, no la tecla

## --- Sonido (Sfx3D): pasos, río y oyente. Todo en `_actualizar_sonido` y `_sonar_pasos`, más abajo. ---
const DIST_PASO_ANDAR: float = 0.85          ## u recorridas entre dos pasos andando (a 1,6 u/s: ~1,9 pasos por segundo)

const DIST_PASO_CORRER: float = 1.1          ## corriendo (a 3 u/s: ~2,7 pasos por segundo)

const AguaCorriente3D = preload("res://mundo/agua_corriente_3d.gd")   # 30/11: qué agua corre y cuánto suena (sin class_name: no depende de la caché de clases)

const RADIO_AGUA_CASILLAS: int = AguaCorriente3D.RADIO_CASILLAS   ## a cuántas casillas de agua que corre empieza a oírse el río (30/11: lo decide AguaCorriente3D)

const DB_AGUA: float = -8.0                  ## volumen del río con el agua pegada (estimado, no medido en el juego)

var _dist_paso: float = 0.0

const ApoyosPie = preload("res://jugador/apoyos_pie.gd")

const CUESTAS = preload("res://mundo/cuestas_3d.gd")                    # 22/12: las rampas del mapa (`; rampa`)

var apoyos := ApoyosPie.new()

var pasos_por_fase := true

signal pisada(lado: int, punto: Vector3, correr: bool, superficie: String)

var _oyente: AudioListener3D = null

var _rio: AudioStreamPlayer = null

var _t_rio: float = 0.0

var _vol_rio: float = 0.0

var _vol_rio_obj: float = 0.0

var _inten_rio: float = 0.0                  ## 30/11: intensidad (0-1) del agua que más suena (el tono del bucle)

## 27/10 · A1 (lanzamiento rápido): `true` mientras se mantiene 1/2/3. NO bloquea: la jugadora anda con WASD a paso normal, pero sin correr, saltar ni rodar, y no gira hacia donde camina sino hacia donde apunta
## (lo hace `Lanzador3D` con `mirar_hacia` cada fotograma): anda «de lado» con el clip de andar. Quieta se queda en la pose de apuntar. Lo pone y quita `Lanzador3D`.
var apuntando_rapido: bool = false

## Entra en el modo apuntar: la elfa pone el clip de lanzar de la forma y las motas del elemento en la mano (Pj3D.lanzar,
## del Pipeline) y sigue animada a velocidad normal aunque el mundo vaya al 70 %.
## 25/11: `conjuro_ual` true (flecha + fuego, lo decide Lanzador3D.usa_conjuro_ual) = en vez de readandwrite, el conjuro de Quaternius (Pj3D.apuntar_conjuro: entrar y mantener en bucle).
var _conjuro_ual: bool = false

## 6/12 (revisión SFX, P06 B): «veneno_entra» SOLO al pasar de sana a envenenada (ni por tic de daño ni por pila nueva). Se llama antes de añadir el veneno.
static var SONIDO_VENENO_ENTRA: String = "veneno_entra"

## P07 B: «veneno_lavado» una vez cuando `lavar_veneno` quita algo (devuelve true).
static var SONIDO_VENENO_LAVADO: String = "veneno_lavado"

## 10/11: el estado de personaje que corresponde a cada protección de los antídotos (frio → ralentizada por el hielo, rayo → aturdida). El calor es la quemada.
const ESTADO_DE_PROTECCION: Dictionary = {"frio": "ralentizada", "rayo": "aturdida"}

## ... y la protección que frena cada elemento de `aplicar_estado` (el agua no tiene: mojarse no es un estado dañino).
const PROTECCION_DE_ELEMENTO: Dictionary = {"hielo": "frio", "fuego": "calor", "rayo": "rayo"}

## 3/11/2026 · R4 (decisión de Pablo: «ᛏ + ᚷ eleva lo que haya dentro»): contrato `elevar`, hermano de `push`: un pilar que crece alza a la jugadora hasta `altura_u` (u sobre el suelo de su casilla) con el MISMO salto de siempre
## (`vy` y `en_suelo`, ver `_vertical`): sube a la velocidad que hace falta para seguir la cima (con tope) y, al acabar el pilar, cae por su gravedad.
const ELEVAR_VY_MAX: float = 7.0

## Gamefeel M4 (31/10): los «glu glu» de la poción en bucle `T_SONIDO_BEBER_S` s acompañando al clip `drink` (se corta antes si acaba o te golpean).
static var T_SONIDO_BEBER_S: float = 1.2

## ... y el destello verde de la jugadora al terminar de beber (emisión de sus materiales, como el hit flash de `Combate3D`, que se apaga solo).
static var COLOR_DESTELLO_BEBER: Color = Color(0.55, 1.0, 0.6)

static var T_DESTELLO_BEBER_S: float = 0.2

static var ENERGIA_DESTELLO_BEBER: float = 1.2

static var DB_CANCELAR_BEBER: float = -12.0

var _snd_beber: Node = null

var _tw_destello_beber: Tween = null

var _emision_destello_beber: Array = []            ## [material, enabled, color, energía] de cada material antes del destello, para devolverlo igual

## G7 (22/11): el golpe en el cuerpo y la invulnerabilidad, en un solo tween sobre la emisión de sus materiales (la misma maquinaria que `destello_color`, que guarda y devuelve
## la emisión de antes). Con `golpe`: blanco DESTELLO_BLANCO_S, rojo que se apaga en DESTELLO_ROJO_S y aplastamiento; después, hasta que acaba `_t_inv`, parpadeo de brillo
## a HZ_PARPADEO. Sin `golpe` (al reaparecer, `_sincronizar` lo arranca): solo el parpadeo. Nunca la oculta.
var _parpadeo_activo: bool = false

var _squash_golpe: Vector3 = Vector3.ONE

var _tw_squash_golpe: Tween = null

const Choques = preload("res://nucleo/choques_3d.gd")

var caidas_con_dano: int = 0                 ## (las pruebas)

## 18/12/2026 (MS-361, Pablo el 17/12: «caer a una sima quita un daño pequeño y devuelve al borde»): lo que quita caer al VACÍO. Caer a un foso −1 con fondo o al agua no quita nada.
const DANO_SIMA: float = 10.0

## A1: true = otro (el laboratorio, pestaña F5) lleva la animación del personaje; el Jugador3D no pide idle/andar/correr/nadar cada fotograma. Solo el laboratorio lo pone.
var animacion_externa: bool = false

const ATURDIDA_GOLPE_S: float = 0.45       ## 16/12: s del golpe de la guardia rota antes de pasar al tambaleo de aturdida

## 26/12/2026: reacciones de Mid sobre la guardia (`Pj3D.reaccion_mid`). Solo quieta: andando con la guardia alta patinaría.
var _t_reaccion: float = 0.0

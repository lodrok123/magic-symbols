# Combate3D, capa 1 de 9: datos: constantes, enums, senales, clases auxiliares y todas las variables (incluidos los `@export`) del enemigo.
extends Area3D

const ImpactoSumicio := preload("res://presentacion/impacto_sumicio.gd")

## COMBATE EN 3D Y LA IA DEL GOBLIN GUERRERO (4.3). Dueño: Juego.
##
## Es la tabla de debilidades, efectos y botín que nació en el 2D (ya propia de este archivo, no hereda de nada) más la IA de `goblin_guerrero.gd`, en un
## solo nodo. Se cuelga de un `Pj3D` (el modelo del Pipeline, que no sabe nada de IA) con `Combate3D.equipar(...)`.
## Cambios por ser 3D, y solo esos:
##   - un Area3D en la capa CAPA_REACTIVO que implementa el contrato on_spell_hit(rune_data, direccion: Vector3)
##   - el tinte va en los materiales del modelo (`albedo_color`) y no en `modulate`
##   - la barra de vida es una malla que mira a la cámara, y los números son Label3D
##   - las distancias están en unidades del 3D: 1 casilla = 2,3 u (en el 2D, 64 px)
##   - `anim_orden`: la IA pide una animación por su nombre y este nodo la traduce a Pj3D.jugar() (como MsActor)
##
## Posición: el Area3D es HERMANO del modelo, no hijo, para que su `position` sea la del mundo. Cada fotograma copia la
## del modelo, y la IA es la que mueve al modelo.
##
## Debilidad del guerrero: AGUA (x2). Resiste FUEGO (x0,5).
##   fuego   daño + QUEMADURA (3 cada 0,5 s durante 3 s). Mojado la apaga.
##   agua    daño + MOJADO (6 s): -25 % de velocidad; el rayo le hace +50 % y salta.
##   rayo    daño alto + ATURDE; si está mojado, x1,5 y SALTA al más cercano.
##   hielo   poco daño + CONGELA; mojado, congela más y hace +15.
##   EMPUJE (31/10, tarea P): v0 = fuerza_golpe × MULT_EMPUJE × ESCALA_EMPUJE × k_dano / masa; k_dano sube con el daño del golpe (K_EMPUJE_MIN..K_EMPUJE_MAX) y con la debilidad (K_EMPUJE_DEBIL); masa por enemigo (guerrero 1, limo 0,6, elemental 3,3...).
##   viento  casi sin daño: INTERRUMPE y EMPUJA.   tierra  pedrada + retroceso y lentitud (3 s).

const COLORES: Dictionary = {
	"fuego": Color(1.0, 0.45, 0.2), "agua": Color(0.35, 0.65, 1.0), "rayo": Color(1.0, 0.95, 0.35),
	"hielo": Color(0.65, 0.95, 1.0), "viento": Color(0.75, 1.0, 0.8), "tierra": Color(0.75, 0.55, 0.3),
}

## HC3: el daño extra de la tierra (+18), la fuerza del golpe por elemento y las duraciones de estado ya no están aquí: salen de los `modificadores` de cada *_rune.tres.
const TICK_VENENO: float = 0.5               ## s entre dos pulsos del veneno (HC4)

const ELEMENTAL_QUEMA: float = 5.0             ## el elemental arde más que un goblin (los que no son elementales usan la `quema` del hechizo)

## 29/10 (DANO_Y_TINTA): débil ×1,5 y resiste ×0,75 (antes ×2 y ×0,5); los valores viven en `Dano` (único sitio del cálculo).
const MULT_DEBIL: float = Dano.MULT_DEBIL

const MULT_RESISTE: float = Dano.MULT_RESISTE

const TIEMPO_BARRA: float = 4.0

const ESCALA_EMPUJE: float = 2.3 / 64.0 * 0.1      ## 2D: dir * fuerza * 0.1 px/s; aquí en u/s

## --- SENSACIÓN DE GOLPE (17/10, Pablo: «que los hechizos se sientan poderosos»; LAB_CASTPOINT §3, diario 148) ---
## Son `static var` y no `const` A PROPÓSITO: un panel del laboratorio tiene que poder cambiarlas en vivo (`Combate3D.HITSTOP = 0.1`),
## y una `const` no se puede escribir. Se leen igual que una constante (`Combate3D.MULT_EMPUJE`). Valores confirmados por Pablo.
## 6/12 (revisión SFX R04 B): el tensado del arquero lo da ya el aviso de su familia («aviso_arco», el tensado seco y corto que eligió
## Pablo frente al actual): sin esto sonaban dos tensados de la misma fuente a la vez. true = vuelve el «arco_carga» de antes.
static var TENSADO_PROPIO: bool = false

static var MULT_EMPUJE: float = 2.0           ## × sobre TODA fuerza de `push` (`fuerza_golpe` del Hechizo y también viento/atracción de Lanzador3D)

static var EMPUJE_MIN_CASILLAS: float = 0.35   ## ningún golpe con daño > 0 recorre menos de esto (× Terreno3D.casilla); a ×2 los básicos aún no se veían

## 31/10 (tarea P): el empuje depende del DAÑO del golpe y de la MASA del enemigo (`masa`; el elemental 3,3 sustituye al antiguo MULT_EMPUJE_ELEMENTAL 0,3):
##   v0 = fuerza × MULT_EMPUJE × ESCALA_EMPUJE × k_dano / masa,  k_dano = lerp(K_EMPUJE_MIN, K_EMPUJE_MAX, dano / DANO_EMPUJE_MAX) × (K_EMPUJE_DEBIL si debilidad)
static var K_EMPUJE_MIN: float = 0.7           ## k_dano con un golpe sin daño o ligero (menos que antes)

static var K_EMPUJE_MAX: float = 1.6           ## k_dano con DANO_EMPUJE_MAX de daño o más

static var DANO_EMPUJE_MAX: float = 40.0       ## daño a partir del cual el empuje ya no crece (el mismo corte que Sensacion3D.DANO_HITSTOP_MAX)

static var K_EMPUJE_DEBIL: float = 1.25        ## × extra si el golpe es de su elemento débil

static var DECAIMIENTO_EMPUJE: float = 7.0     ## `lerp(empuje, 0, 7·dt)` por fotograma: el recorrido es v0 / 7 (de ahí la v0 mínima del suelo)

static var TEMBLOR_GOLPE: float = 0.25         ## intensidad (0–1) del temblor de cámara al golpear a un enemigo (Vfx3D.temblor)

static var TEMBLOR_DEBIL: float = 0.5          ## ... y si el elemento es su punto débil

static var TEMBLOR_MAX: float = 0.5            ## 1/11 (tarea C2): tope del temblor de un golpe normal, que es TEMBLOR_GOLPE × `_k_golpe` (0,6..1,6 según la fuerza del empujón)

## 1/11 (tarea E): la muerte por elemento (`_muerte_elemental`). Como mucho MAX_MUERTES_VFX muertes por segundo llevan el efecto completo; las demás, solo tinte y sonido.
static var MAX_MUERTES_VFX: int = 3

static var T_MUERTE_TINTE: float = 0.4         ## s que tarda el cuerpo en teñirse (carbón del fuego; el hielo, 0,3 s: `T_MUERTE_HIELO`)

static var T_MUERTE_HIELO: float = 0.3         ## s de cuerpo helado antes de romperse

static var T_MUERTE_RAYO: float = 0.3          ## s que tiembla rígido antes de caer

static var N_TROZOS_HIELO: int = 7             ## trozos al romperse el hielo (6-8)

static var TINTE_CARBON: Color = Color(0.15, 0.1, 0.08)

static var TINTE_HIELO: Color = Color(0.7, 0.95, 1.35)

static var _t_muertes_vfx: Array = []          ## ms de las últimas muertes con efecto completo

## 28/10 (gamefeel, `Sensacion3D.hitstop_de`): el hitstop es PROPORCIONAL al daño, de HITSTOP (golpe flojo) a HITSTOP_DEBIL (Sensacion3D.DANO_HITSTOP_MAX de daño o más, o su debilidad),
## y la jugadora se congela también una fracción (Sensacion3D.HITSTOP_COMPARTIDO). Antes era fijo: 0,06 y 0,09.
static var HITSTOP: float = 0.04               ## s que se congela ESE enemigo con el golpe más flojo (IA, animación y empuje; el mundo no)

static var HITSTOP_DEBIL: float = 0.10         ## el máximo: un golpe grande o de su elemento débil

static var DESTELLO_GOLPE: float = 0.20        ## s del destello de un golpe (0 = sin destello). 31/10 (tarea H): empieza T_FLASH_BLANCO s en blanco puro y sigue con el color del elemento (antes 0,10 y tinte ×2,2, que dejaba ver la textura)

static var T_FLASH_BLANCO: float = 0.05        ## s de blanco puro al empezar el destello de un golpe con elemento (se ve a simple vista)

static var T_FLASH_FUNDIDO: float = 0.06       ## s finales en que la energía del destello baja linealmente a 0 (antes cortaba en seco)

static var ENERGIA_FLASH: float = 1.4          ## energía de la emisión del color del elemento (Color del elemento aclarado 35 % hacia blanco)

static var DESTELLO_DEBIL: float = 0.28        ## s del destello si el golpe es de su elemento débil...

static var ENERGIA_FLASH_DEBIL: float = 1.8    ## ... y su energía

static var ENERGIA_FLASH_CONTINUO: float = 0.8 ## energía del tinte del daño continuo (quemadura, veneno, pulsos): sin fase blanca, para que no parpadee

const COLOR_FLASH_PIEDRA: Color = Color(0.75, 0.75, 0.75)   ## destello corto del «Piedra» del gólem (elemento «piedra»)

static var SQUASH_ESCALA: Vector3 = Vector3(1.25, 0.8, 1.25)   ## aplastamiento del modelo al golpe: vuelve a 1 en SQUASH_TIEMPO con TRANS_BACK

static var SQUASH_TIEMPO: float = 0.15

static var ANTICIPA_ESCALA: Vector3 = Vector3(1.12, 0.86, 1.12)   ## gamefeel: cómo se encoge al empezar el aviso de su ataque (C3)

static var SALTO_ALTO: float = 0.25            ## u: salto SOLO visual (el cuerpo no se mueve) con los elementos de SALTO_ELEMENTOS

static var SALTO_TIEMPO: float = 0.3           ## s que dura (sube y baja)

static var SALTO_ELEMENTOS: Array = ["viento", "tierra"]

static var INTERRUPCION_GOLPE: float = 0.6     ## s sin atacar tras un golpe con daño (antes 0,3). El resto del daño sigue con INTERRUPCION_DANO

static var INTERRUPCION_DANO: float = 0.3      ## s que da cualquier otro daño que no es continuo (arco del rayo, choque contra la pared): con 0,6 no le dejaría atacar nunca

## 5/12 (Pablo: «el combate es demasiado fácil»): el daño CONTINUO (quemadura, veneno, pulsos de una zona) ya no interrumpe: un goblin ardiendo sigue atacando.
## Antes ese daño ponía INTERRUPCION_DANO (0,3 s) en cada tic de 0,5 s. El impacto del hechizo sigue con INTERRUPCION_GOLPE. Un tic continuo tampoco pone el clip `hit` si está cargando o atacando.
static var INTERRUPCION_CONTINUO: float = 0.0

## 5/12: multiplica el avance de perseguir (`v_base("run")`) de los goblins (guerrero, asesino, arquero y variantes; no el elemental, el gólem, el limo ni los animales con `_marcha`).
## 2,1 deja al guerrero a ≈ 2,6 u/s (antes ×1,0 ≈ 1,25 u/s): la jugadora anda a ~1,6 y corre a ~3,0. El clip de correr se acelera lo mismo (sin patinar). Patrulla (walk) sin cambios.
static var CARRERA_GOBLIN: float = 2.1

## 27/12/2026 (propuesta P1 de `docs/ANALISIS_COMBATE_2026-12-27.md`), APAGADA DE SERIE hasta que Pablo la juegue: el guerrero persigue CORRIENDO (`v_base("run")`, como el resto) y no con el
## avance de andar (`walk02`, 0,31 u/s), con el que nunca alcanza a la jugadora.
## 30/12/2026: Pablo no quiere subirle la velocidad; en su lugar, escudo siempre (`Escudo3D.GUERREROS_SIEMPRE`).
static var GUERRERO_CORRE: bool = false

## C3 (28/10): los ataques marcan antes en el suelo la zona que van a golpear (`AvisoAtaque3D`). `static var` para poder apagarlo desde un laboratorio.
static var AVISAR_ATAQUES: bool = true

## A1 de PLAN_COMBATE_2026-11-22 (C22, Pablo 22/11): el aviso sale al EMPEZAR la carga previa (`PREPARAR_GOLPE` del guerrero y el asesino, `PREPARAR_FLECHA` del arquero),
## no al arrancar el clip. Antes el guerrero esperaba 0,6 s quieto sin marca y luego avisaba ~0,6 s; el arquero tensaba 0,9 s sin aviso ni sonido. El elemental no entra (su aviso es A3).
static var AVISAR_CARGA: bool = true

## B2 (tercera tanda, 2/11): ICONOS DE ESTADO junto a la barra de vida: hasta 4 (quemado, congelado, envenenado, mojado, aturdido/electrificado) con una barra de tiempo restante debajo. SOLO LEEN
## `quemando`, `congelado`, `envenenado`, `mojado` y `stun_timer`; no cambian ningún estado. Son información, no sensación: se ven igual con `Sensacion3D.ACTIVA = false`. El elemental no los muestra.
static var ICONOS_ESTADO_SIEMPRE: bool = true  ## true = se ven mientras haya un estado activo; false = solo mientras se ve la barra de vida

static var ICONOS_CON_SIMBOLOS: bool = false   ## false = letras Q C V M E de color (la fuente por defecto no tiene ♨ ❄ ☠ ≈ ⚡); true = esos símbolos si la fuente del sistema los trae

static var ICONO_TAM_FUENTE: int = 44

static var ICONO_SEPARACION: float = 0.2       ## u entre iconos

static var ICONO_BAJADA: float = 0.2           ## u por debajo de la barra de vida

static var ICONO_BARRA_ANCHO: float = 0.16     ## u: ancho de la barra de tiempo (llena)

static var ICONOS_ESTADO: Array = [
	{"id": "quemado", "letra": "Q", "simbolo": "♨", "color": Color(1.0, 0.5, 0.2), "var": "quemando"},
	{"id": "congelado", "letra": "C", "simbolo": "❄", "color": Color(0.55, 0.9, 1.0), "var": "congelado"},
	{"id": "envenenado", "letra": "V", "simbolo": "☠", "color": Color(0.55, 0.9, 0.35), "var": "envenenado"},
	{"id": "mojado", "letra": "M", "simbolo": "≈", "color": Color(0.4, 0.65, 1.0), "var": "mojado"},
	{"id": "electrificado", "letra": "E", "simbolo": "⚡", "color": Color(1.0, 0.95, 0.35), "var": "stun_timer"},
]

const MAX_ICONOS_ESTADO: int = 4

const DESTELLO_DANO: float = 0.10              ## destello del daño que no es golpe (quemadura): el de siempre, para que no parpadee en blanco

## --- IA (px del 2D pasados a unidades: 300 px ≈ 2,5 casillas, §4.3 del plan) ---
const RADIO_DETECCION: float = 5.75

const RADIO_SOLTAR: float = 10.0

## 8/12 (carga_y_tirador, «el arquero una amenaza incipiente»): un enemigo al que su vigía ha lanzado a por la jugadora (`carga=si`, `acosa`) no se rinde por distancia
## hasta este radio (u): va a donde la vio aunque nazca lejos. Lo demás (perderla de vista TIEMPO_PERDER s, el humo, el vapor) sigue igual.
const RADIO_SOLTAR_ACOSO: float = 30.0

const TIEMPO_PERDER: float = 3.5

const INVESTIGA_EXTRA_S: float = 3.0         ## 11/11: lo que sigue buscando tras acabarse el humo antes de poder rendirse

const CEBO_LLEGA: float = 0.4                ## casillas a las que se para a comer el cebo

const PERIODO_CAMINO: float = 0.5                  ## D2: s entre dos recálculos de la ruta por casillas (también se recalcula si el objetivo cambia de casilla o el goblin se sale de ella). Barato, pero no hace falta cada fotograma

const VEL_PERSEGUIR: float = 2.4                   ## entre andar (1,6) y correr (3,0) del jugador

const VEL_PATRULLA: float = 1.0

const DISTANCIA_PATRULLA: float = 2.0

## 13/11 (tarea 19): la patrulla (y el paseo/vuelta a casa del Gatopedro) rodea por ruta de casillas lo que corte el camino recto hasta su punto de patrulla. false = como antes (recto y, si choca, vuelta).
static var PATRULLA_POR_RUTA: bool = true

## Tope de casillas de la ruta de patrulla: si rodear el obstáculo exige más que esto, no se rodea (se queda con el comportamiento de antes: recto y dar la vuelta). Una patrulla no debe irse a recorrer medio mapa.
static var PATRULLA_RUTA_MAX_CASILLAS: int = 12

const RANGO_ATAQUE: float = 1.2

const ANCHO_CORTE_ASESINO: float = 0.75

## Corte cuerpo a cuerpo según el arma (28/12; `Equipo3D.arma_de_corte`): círculo adelantado, ajustado al barrido de su extremo (herramientas/medir_corte_goblin.gd) más el
## cuerpo de la jugadora (0,25). Quien no lleve un arma de la tabla pega en un círculo de RANGO_ATAQUE + 0,5 alrededor de él. Campos:
##   radio    u del círculo que hiere (y que avisa)
##   lado     u que se desvía su centro hacia la derecha del goblin
##   delante  u de su centro por delante, desde donde queda él tras el paso
##   paso     u que avanza al dar el golpe
##   paso_s   s que tarda ese paso (acaba en el contacto): lo que el arma tarda en venir de atrás al frente
##   rango    a qué distancia empieza a pegar
##   momento  fracción de LeftSlash en que el arma cruza el frente (ahí cae el daño)
const CORTE_ARMA: Dictionary = {
	"espada": {"radio": 0.7, "lado": 0.12, "delante": 0.15, "paso": 0.4, "paso_s": 0.2, "rango": 1.0, "momento": 0.24},
	"garrote": {"radio": 0.65, "lado": 0.08, "delante": 0.10, "paso": 0.4, "paso_s": 0.1, "rango": 0.9, "momento": 0.226},
}
const SIN_CORTE: Dictionary = {}                 ## la ficha de quien no pega con un arma de la tabla

const HISTERESIS_RANGO: float = 1.2              ## empieza a pegar a `rango`, deja de esperar al pasar de rango*1,2 (evita parpadear entre atacar y perseguir)

const MARGEN_CANCELAR: float = 1.4               ## si el jugador se va más allá de rango*1,4 ANTES de que salga el golpe, se cancela el ataque

## 28/10 · RITMO DE LA FAMILIA GOBLIN (guerrero, arquero —también el de puesto—, asesino y chamán; no el elemental, el limo ni el gólem). Pedido de Pablo tras probar el chamán:
## «todo está muy acelerado, baja un 20 % animaciones y movimientos». UN SOLO MANDO para sus animaciones: `Pj3D.ritmo` multiplica todos sus clips (salvo los
## que van con la física o el mundo: empujado, levantarse, ahogo). El AVANCE no lo lleva: lo fija PASO_GOBLIN (29/10, «más pausado»). Lo cronometrado contra un clip (golpe, flecha, aviso, ritual, bola) divide su duración entre este número.
static var RITMO_GOBLIN: float = 0.8

## u de juego que avanza el cuerpo por ciclo de `walk` / `run` con el clip a velocidad 1 (sin root motion), medidas con herramientas/medidas_zancada_goblin.gd (pie apoyado, esqueleto
## escalado). Con ellas el clip va a vel_real · duración / zancada y los pies no patinan (`_animar`). Un modelo que no esté aquí usa el del guerrero.
const ZANCADA_GOBLIN: Dictionary = {
	"goblin_warrior_chibi": {"walk": 0.467, "run": 0.756, "walk02": 0.378}, # Walk002: ratio medido respecto a Walking (0,820 / 1,014).
	"goblin_tapadero": {"walk": 0.420, "run": 0.695, "walk02": 0.340},      # 28/12: piernas más cortas que las del guerrero (medidas_zancada_goblin, con el cuerpo definitivo)
	"goblin_archer_chibi": {"walk": 0.494, "run": 0.786, "walk_back": 0.422},   # 30/12: walk_back (Walk002, anda hacia atrás), herramientas/medir_patinaje_goblin.gd
	"goblin_hondero": {"walk": 0.479, "run": 0.776},       # 28/12: medidas_zancada_goblin
	"goblin_asesino": {"walk": 0.540, "run": 0.854},
	"goblin_chaman": {"walk": 0.431, "run": 0.656},     # 29/10: su `walk` es el «Walking» de Marimanta (el de anciana: 0,2 u/ciclo, no servía para moverse)
}

const PASO_GOBLIN: float = 1.1                   ## 29/10: velocidad a la que se mueven los clips de andar/correr de un goblin (×1,1 de su clip); de ahí sale su avance (`v_base`)

const CLIP_ANDAR_MIN: float = 0.5

## 11/12: segundos que el clip de locomoción deseado (idle / walk / walk02 / run) de un goblin debe mantenerse igual para que `_animar` cambie de verdad. Sin esto, las ramas de la IA
## que alternan `moviendo` o `_v_avance` de un fotograma a otro (fuego que corta el paso, arquero en el borde de ARQUERO_ALCANCE/ARQUERO_MIN, `_recolocar`) hacían A→B→A en
## 2-3 fotogramas con mezclas de 0,15 s y el goblin parpadeaba. Salir de attack/hit/cast/empujado… (o `animacion_actual` vacía) NO espera: entra al instante.
## Este valor es el de los cambios ENTRE clips de andar; arrancar y parar tienen los suyos (LOCO_ARRANQUE, LOCO_PARADA).
const LOCO_CAMBIO_MIN: float = 0.12

## 11/12: el filtro es ASIMÉTRICO (un goblin que arranca no debe deslizarse en idle, ni uno con movimiento intermitente quedarse en idle para siempre):
## idle → walk/walk02/run se confirma tras LOCO_ARRANQUE s pidiéndolo igual; walk/walk02/run → idle tras LOCO_PARADA s SEGUIDOS sin moverse (cualquier fotograma en que se mueva reinicia la cuenta,
## así que un movimiento intermitente se queda en el clip de andar). Entre clips de andar (walk ↔ run ↔ walk02) vale LOCO_CAMBIO_MIN, más la histéresis de LOCO_HISTERESIS.
const LOCO_ARRANQUE: float = 0.05

const LOCO_PARADA: float = 0.15

## 11/12: histéresis del paso de walk a run (y de vuelta) de un goblin, como fracción de `umbral_correr()`.
const LOCO_HISTERESIS: float = 0.08

const LOCO_CLIPS: PackedStringArray = ["idle", "walk", "walk02", "run", "walk_back"]

const CLIP_ANDAR_MAX: float = 2.2               ## 5/12: antes 2,5. Con CARRERA_GOBLIN el clip de correr pediría ×2,31: se limita a ×2,2 (pies ≈ 5 % más lentos que el suelo)

const ELEM_ZANCADA_WALK: float = 3.5            ## metros que avanza el elemental en un ciclo de `walk` a velocidad 1 (ESTIMADO, afinar a ojo)

const PREPARAR_GOLPE: float = 0.6

static var DESCANSO_GOLPE: float = 1.1           ## 5/12 (Pablo: combate demasiado fácil): s de descanso entre golpes del guerrero y el asesino. Antes `const` 1,6

const DANO_GOLPE: float = 20.0

const T_ANIM_ATAQUE: float = 0.8              ## solo si el modelo no tiene clip de ataque

## El ataque se reproduce ENTERO (el clip dura 3-5 s): mientras dura, el goblin no anda ni se gira.
const VEL_ANIM_GUERRERO: float = 1.0

static var VEL_ANIM_ARQUERO: float = 1.5         ## 5/12: velocidad del clip de disparo del arquero (× el ritmo 0,8 del goblin). Antes `const` 1,25. El clip dura 5 s y suelta al 84 %: con ×1,25 la flecha salía a los 4,2 s de empezar. Era 5,5 (para soltar a ≈ 1,0 s se veía como una sacudida); ahora el clip EMPIEZA más adelante (ARQUERO_CLIP_INICIO) y va a una velocidad normal

## 7/12: con «TensarSostenido» (TensarArco, Pablo) el clip empieza desde el principio: sacar la flecha forma parte del disparo. Antes 0,6 (en ArcheryShot).
static var ARQUERO_CLIP_INICIO: float = 0.0     ## 5/12: fracción del clip de disparo (0..1) por la que EMPIEZA a reproducirse: se salta el alzar el arco y deja solo el tramo de tensar y soltar (el clip tiene los brazos extendidos de ≈ 2,8 s a 3,7 s: 0,6 = 3,0 s). 0 = desde el principio. Con 0,6 y ×1,5 la flecha suelta a ≈ 1,0 s del inicio del clip (el mismo tiempo que con el ×5,5)

const MOMENTO_GOLPE_GUERRERO: float = 0.19    ## fracción del clip LeftSlash en que cae el golpe (~0,6 s de 3,2) de quien no lleva un arma de CORTE_ARMA

## C25 de PLAN_COMBATE (22/11, Pablo: «busquemos de inicio este output lag», Mystralia O23): ANTICIPACIÓN QUIETA Y GOLPE SECO en el guerrero.
## La espera de PREPARAR_GOLPE deja de ser estar de pie: llega a la pose de carga del clip en GOLPE_SECO_LLEGA s, la SOSTIENE congelada y encogida (ANTICIPA_ESCALA mantenido)
## hasta acabar la espera, y entonces va de la carga al contacto en GOLPE_SECO_EJECUTA s (≤ 0,1). Después, la recuperación a velocidad normal. El círculo dura justo eso.
## Medido sobre las pistas del clip (herramientas/medir_clip_guerrero.gd): el brazo del arma casi se para en el 0,14 (cambia de sentido: el arma atrás) y va más deprisa en el 0,19–0,20.
## 28/12: el contacto es el `momento` del arma (CORTE_ARMA; el garrote, 0,226): recorre más arco, así que GOLPE_SECO_EJECUTA sube de 0,07 a 0,10.
static var GOLPE_SECO: bool = true

const MOMENTO_CARGA_GUERRERO: float = 0.14

const GOLPE_SECO_LLEGA: float = 0.25

const GOLPE_SECO_EJECUTA: float = 0.10

const VIDA_MAXIMA: float = 50.0               ## 29/10 (DANO_Y_TINTA): 100 → 50, el daño bajó a ~la mitad

const ORO_BOTIN: int = 10

const ALTO_BARRA_EXTRA: float = 0.28

## --- ELEMENTAL DE BOSQUE (8/10): élite lento que pega con el puño, conjura enredaderas vinculadas y se cura con agua ---
const ID_ELEMENTAL: String = "elemental_bosque"

const ELEM_VIDA: float = 500.0              ## 29/10 (DANO_Y_TINTA): 1000 → 500

const ELEM_VEL: float = 0.7                    ## × la velocidad de un goblin

const ELEM_DANO_GOLPE: float = 45.0

const ELEM_ALTO_REF: float = 1.7              ## altura para la que se midieron rango, golpe, cápsula y brotes; todo escala con altura/esto

const ELEM_RANGO: float = 2.0                  ## distancia (centro a centro) a la que empieza a pegar

## A3 de PLAN_COMBATE (22/11, C22): fracción del clip `attack` en que el puño toca el suelo. Era 0,6 a ojo y el golpe se VEÍA ~1 s antes de hacer daño; medido en las fotos
## de `captura_anticipacion_enemigos.gd` (21/11): contacto hacia 0,28 del clip (~0,85 s de ~3,05 s).
const ELEM_MOMENTO_GOLPE: float = 0.28

## A3: hasta el golpe el clip va a ELEM_VEL_ANIM_GOLPE (anticipación más larga: ~1,4 s de aviso, lo que pide C18); después del golpe sigue a ELEM_VEL_ANIM_TRAS (si no, el ataque duraría ~5 s).
const ELEM_VEL_ANIM_GOLPE: float = 0.6

const ELEM_VEL_ANIM_TRAS: float = 1.0

const ELEM_ALCANCE_GOLPE: float = 2.8          ## el área del puñetazo: hasta tanto por delante...

const ELEM_ANCHO_GOLPE: float = 1.3            ## ...y tanto a cada lado (no es un punto)

const ELEM_DESCANSO: float = 1.2

const ELEM_CD_CONJURO: float = 9.0

const ELEM_CONJURO_MIN: float = 2.6

const ELEM_CONJURO_MAX: float = 8.0

const ELEM_NUM_ENREDADERAS: int = 2            ## Pablo dijo «unas enredaderas»: 2 (rango 1–3)

const ELEM_MOMENTO_CONJURO: float = 0.45       ## fracción del clip `cast` en que brotan

const ELEM_CURA_CONJURO: float = 25.0          ## vida/s mientras conjura (brillo)

const ELEM_CURA_ENREDADERA: float = 6.0        ## vida/s por cada enredadera VIVA

const ELEM_DANO_ENREDADERA_ARDE: float = 90.0  ## lo que le cuesta que le quemen una enredadera (D3)

const ELEM_CURA_AGUA: float = 120.0

const ELEM_ESCALA_AGUA: float = 1.25

const ELEM_IGNITE: float = 6.0                 ## daño por tick (0,5 s) mientras arde

const ELEM_VINCULO: float = 12.0               ## si una enredadera queda más lejos que esto, se deshace

const ELEM_DANO_FOCO: float = 6.0              ## daño al jugador que pisa una llama de la enredadera

const ELEM_RADIO_FOCO: float = 1.0

const ELEM_ORO: int = 150

## --- ELEMENTAL V2 (6/11, Pablo aprobó «El elemental»): seis reglas nuevas + el destello de su debilidad ---
## Interruptor general. `static var` y no `const` para poder apagarlo desde una prueba o un laboratorio y COMPARAR: con false el elemental es el del 8/10 (sin raíces, furia, helada
## tras el agua, corteza, tirantes ni aturdimiento por barrera). Todo lo de abajo cuelga de él.
static var ELEMENTAL_V2: bool = true

## 1 · RAÍCES BAJO LA JUGADORA (anti-kite): si ella está LEJOS (más de ELEM_RAICES_DIST_MIN y dentro de lo que ve, RADIO_SOLTAR) y él la tiene como objetivo, marca bajo SUS PIES un círculo
## (el rojo de `AvisoAtaque3D` + raíces que asoman); pasado ELEM_RAICES_AVISO s, si sigue dentro la sujeta y le hace daño. Sigue avanzando todo el rato (no se para a conjurar).
const ELEM_RAICES_DIST_MIN: float = 8.0         ## u: por debajo de esto no conjura raíces (a esa distancia ya tiene las enredaderas y el puño)

const ELEM_RAICES_RADIO: float = 1.8            ## u del círculo bajo la jugadora (≈ 0,8 casillas; 1 casilla = 2,3 u): corriendo se sale en el segundo del aviso, andando justo no

const ELEM_RAICES_AVISO: float = 1.0            ## s entre que sale el círculo y brotan las raíces

const ELEM_RAICES_ENRAIZA: float = 1.5          ## s que la sujetan (no anda, no rueda; SÍ lanza)

const ELEM_RAICES_DANO: float = 15.0            ## daño de las raíces (pasa por su DEF como todo golpe)

const ELEM_RAICES_CD: float = 7.0               ## s de recarga, aparte de la de las enredaderas (ELEM_CD_CONJURO)

const ELEM_RAICES_CD_INICIAL: float = 2.0       ## s antes de poder lanzarlas por primera vez (no abre el combate con ellas)

## 2 · ENFURECIDO MIENTRAS ARDE: más rápido y descansa menos entre puñetazos; su puñetazo prende la hierba de su área. Se acaba con la quemadura.
const ELEM_FURIA_VEL: float = 1.3               ## × su velocidad

const ELEM_FURIA_DESCANSO: float = 0.7          ## × ELEM_DESCANSO

## 3 · AGUA + HIELO: el agua lo cura y, durante ELEM_REGADO_VENTANA s, un golpe de hielo lo CONGELA ELEM_REGADO_CONGELA s (sin el agua, el hielo solo lo congela lo que dice la runa: 1,5 s).
## La ventana se gasta al congelarlo (así no se encadena).
const ELEM_REGADO_VENTANA: float = 5.0

const ELEM_REGADO_CONGELA: float = 4.0

## 4 · CORTEZA DELANTERA: su DEF solo vale de frente (ángulo entre hacia dónde mira y hacia dónde está quien golpea < 90°). Por la espalda: DEF 0 y ×ELEM_ESPALDA_MULT. El glifo
## ᚦ «perforar» (`Hechizo.perfora > 0`) se salta la DEF desde cualquier lado. Un golpe sin posición fiable (dirección cero) se trata como de frente.
const ELEM_ESPALDA_MULT: float = 1.5

## 6 · LA BARRERA LO ATURDE: si su puñetazo lo para la burbuja o cúpula de la jugadora, él queda aturdido (inmune al resto de aturdimientos, solo a este no).
const ELEM_BARRERA_ATURDE: float = 1.5

## 7 · DESTELLO DE DEBILIDAD: el fuego que le hace daño lo tiñe un instante de rojo anaranjado (nunca amarillo).
const COLOR_FLASH_FUEGO_ELEM: Color = Color(1.0, 0.24, 0.05)

## --- Arquero (modelo goblin_archer*): dispara desde lejos y retrocede si te acercas ---
const ARQUERO_ALCANCE: float = 6.5

const ARQUERO_MIN: float = 2.4

const ARQUERO_HISTERESIS: float = 1.08       ## 11/12: margen de los bordes ARQUERO_ALCANCE (se acerca por encima de ×1,08) y ARQUERO_MIN (deja de retroceder por encima de ×1,08)

static var PREPARAR_FLECHA: float = 0.4          ## 5/12: s de tensado antes de empezar el clip de disparo (el aviso y el sonido salen al empezar). Antes `const` 0,9

static var DESCANSO_FLECHA: float = 1.4          ## 5/12: s de descanso tras disparar (cuenta desde que empieza el clip). Antes `const` 2,2

const ARQUERO_FIJO_ALCANCE: float = 20.0        ## u: un arquero de puesto (`fijo`) dispara hasta aquí (≈ 8,7 casillas), con línea libre

static var ARQUERO_FIJO_RAFAGA: float = 1.0     ## × la velocidad de la animación de disparo de un arquero de puesto. Antes const 1,6 (ciclo ≈ 3,4 s en vez de ≈ 4,9). 5/12: 1,0 porque VEL_ANIM_ARQUERO ya es ×4,4 el de antes y el de puesto hereda lo mismo que el normal

const SUAVIZADO_VEL_JUGADOR: float = 0.3        ## cuánto pesa cada fotograma en la velocidad estimada del jugador (para apuntar con adelanto)

const DANO_FLECHA: float = 12.0

static var VEL_FLECHA: float = 11.5             ## u/s, también para el adelanto y el aviso de impacto

## 6/12 (Pablo, revisión de animaciones: «Este enemigo no debería ponerse a correr. Sino defender una posición y disparar. Como mucho desplazamiento andando»):
## el arquero nunca usa el clip de correr; donde la IA pide `v_base("run")` (acercarse, huir del fuego, recolocarse) anda a este múltiplo de su andar.
const ARQUERO_PASO_MAX: float = 1.6

const LARGO_FLECHA: float = 0.6                ## largo del proyectil del arquero en el mundo (lo que medía la caja original; el GLB se escala a esto)

const RADIO_IMPACTO_FLECHA: float = 0.75

## --- EL FUEGO PASA POR CONTACTO (21/10, A2 de docs/PLAN_EOW.md; regla de Pablo) ---
## Solo pasa de algo que ESTÁ ARDIENDO a algo INFLAMABLE que lo TOCA; no hay radio de calor. Aquí:
##   · un enemigo con `quemando > 0` está ARDIENDO (`esta_ardiendo()`) y prende lo inflamable que toca: objetos (`Reactivo3D.toca_punto`); a otros enemigos solo si `CONTACTO_ENTRE_ENEMIGOS`;
##   · todo enemigo es INFLAMABLE (`puede_prender()`) salvo mojado, congelado o muerto (como en `golpe`: fuego sobre mojado = vapor, no quema);
##     lo que arde y pasa llama (`Reactivo3D.emite_fuego_por_contacto`: fogata, brasero, seto en llamas…) lo prende si lo toca;
##   · la flecha del arquero es inflamable: sale ARDIENDO si cruza una llama (`_flecha_toca_fuego`) y, ardiendo, prende lo inflamable que toca y su impacto quema.
## El contagio entre OBJETOS no es de aquí: es el «vecino de rejilla» de `Reactivo3D._contagiar`.
const QUEMA_CONTACTO: float = 3.0               ## s de quemadura al prenderse por contacto (los 3 s de la runa de fuego; el elemental usa ELEMENTAL_QUEMA)

const INTERVALO_CONTACTO_FUEGO: float = 0.2     ## s entre dos comprobaciones de contacto (no hace falta cada fotograma: el fuego no va a esa velocidad)

const RADIO_CUERPO_ENEMIGO: float = 0.32        ## radio de la cápsula de un goblin (el del elemental se calcula de su altura)

const RADIO_FLECHA_FUEGO: float = 0.15          ## lo que «toca» una flecha en vuelo

## Decisión de Pablo (21/10, tras el playtest): los enemigos NO se contagian el fuego entre ellos; se prenden por OTRO elemento (brasero, seto en llamas,
## flecha ardiendo, hechizo). true = un enemigo ardiendo prende al enemigo que toca.
const CONTACTO_ENTRE_ENEMIGOS: bool = false

const COLOR_FLECHA_ARDIENDO: Color = Color(1.0, 0.5, 0.15)

const TINTE_ARDIENDO: Color = Color(1.2, 0.42, 0.2)         ## tinte del cuerpo de un enemigo con ArdiendoToy (rojo-naranja, sin amarillo)

## Una flecha ardiendo ha alcanzado a `objetivo` (el jugador): quien tenga mecánica de quemadura la escucha. El jugador no tiene aún (ver `quemar`).
signal flecha_ardiente_impacta(objetivo: Node3D)

## --- CONTRATO DE REACCIONES Y «CAE AL AGUA» (21/10, A3 de docs/PLAN_EOW.md) ---
## Todo enemigo responde a las mismas siete reacciones (nombres fijos, los de `reacciones_soportadas()`); la prueba herramientas/prueba_contrato_enemigo.gd
## recorre cada tipo y comprueba que lo que declara es lo que de verdad hace. Una reacción que un tipo NO tiene se declara ausente, no se finge.
const ROL_QUEMARSE: String = "quemarse"          ## 16/12: clip de sacudirse el fuego al prenderse (Pj3D.SINONIMOS; Kimodo)

const ROL_ATURDIDO: String = "aturdido"          ## 16/12: clip de tambaleo mientras dura `stun_timer` (Kimodo); sin él, reposo

const REACCIONES: PackedStringArray = ["quemado", "mojado", "congelado", "electrocutado", "empujado", "aturdido", "cae_al_agua"]

## --- 6/11/2026 · BLOQUE B (docs/PROPUESTAS_COMBATE_2026-11-06.md §2 y §6.2): reacciones nuevas SOBRE EL ENEMIGO ---
## B1 · ROTO: congelado + tierra, viento, rayo o golpe F. Fallo que evita: el congelado era un callejón sin salida (solo duraba y se acababa); ahora es un estado que ABRE un remate (daño ×`Dano.X_ROTO`,
## se rompe el hielo y cae). Con rayo, además salta metralla al vecino más cercano, pero a menos distancia que el arco del mojado.
const ROTO_EMPUJE: float = 2500.0               ## fuerza del empujón con que cae al romperse (si el golpe no trae el suyo): menos que el golpe F (5000), lo justo para tirarlo

const METRALLA_ALCANCE: float = 2.5             ## u a las que salta la metralla del rayo sobre congelado

const ARCO_ALCANCE: float = 4.5                 ## u a las que salta el arco del rayo sobre mojado (el de siempre; antes escrito a mano en `_arco_cercano`)

## B2 · LLAMARADA: el viento sobre un enemigo que ARDE no solo le corta el ataque: lleva el fuego al enemigo más cercano en la dirección del soplo.
const LLAMARADA_ALCANCE: float = 2.5            ## u máximas hasta el vecino que prende

const LLAMARADA_SEMIANGULO: float = 45.0        ## grados a cada lado de la dirección del viento (cono de ±45°)

const LLAMARADA_QUEMA_MIN: float = QUEMA_CONTACTO   ## s mínimos de quemadura que lleva (y con los que se refresca el que sopla): un tramo final de 0,2 s no contagiaría nada

## B2 · CEGADO: el agua sobre un enemigo que ARDE levanta vapor que lo ciega: su IA no ve a la jugadora (`_ve`) y vuelve a «busca» / patrulla mientras dura.
const CEGADO_S: float = 2.0

const COLOR_ROTO: Color = Color(0.7, 0.92, 1.0)         ## rótulo «¡Roto!»: el hielo (celeste), como el de la previsión

const COLOR_LLAMARADA: Color = Color(1.0, 0.45, 0.15)   ## rótulo «¡Llamarada!»: rojo-naranja, nunca amarillo

## R3 (6/11, docs/REACCIONES_ENTORNO_2026-11-06.md): MAGMA = quema como el fuego + `lento` como la tierra (y sobre congelado lo derrite SIN romperlo: es calor, no golpe);
## NATURALEZA = además del veneno de la runa, ENRAIZADO: no se mueve ni se deja empujar, pero sigue atacando a quien tenga al alcance (vel_mult 0 y no `congelado`, que le quita el ataque).
## Fallo que evita: la naturaleza (humedad 0,5) pasaba por la rama del agua y a quien ardía lo APAGABA y a quien estaba mojado lo SECABA (`hechizo.moja` es 0); ahora no toca esos estados.
const ENRAIZADO_S: float = 1.5                  ## s que lo sujetan las raíces; ×2 si estaba mojado (la tierra mojada agarra más)

const MAGMA_LENTO_S: float = 2.0                ## s de `lento` que deja el magma (los mismos que la tierra)

const COLOR_ENRAIZADO: Color = Color(0.45, 0.7, 0.25)   ## rótulo «¡Enraizado!»: el verde de la naturaleza

## 21/11 · TRIÁNGULO DE LA DEMO (docs/DEBILIDADES_ELEMENTOS_2026-11-21.md §0 y §5.1). Fallo que evita: con solo fuego, agua y tierra casi todas las reacciones con premio (roto, rayo y hielo
## sobre mojado, llamarada) quedaban fuera, porque piden hielo, rayo o viento; lo que más rendía era repetir el elemento que más pega. Ahora cada pareja de los tres sellos da algo:
##   COSTRA   fuego sobre un enemigo RALENTIZADO (tierra encima): la tierra se cuece y queda una costra `COSTRA_S` s. Tierra o golpe F sobre la costra = ROTO (el mismo ×`Dano.X_ROTO` del congelado).
##   SOFOCADO tierra sobre quien ARDE: lo apaga (aviso «apagado_agua», que ya premia tinta y corta las llamas) y lo aturde `SOFOCADO_ATURDE_S` s. El agua apaga y ciega; la tierra apaga y aturde.
##   EMPAPADO tierra sobre un MOJADO: el `lento` dura ×`LENTO_MOJADO_MULT` (el agua amplifica a la tierra; no es barro: no hay estado ni elemento nuevo, solo un multiplicador).
##   VAPOR    fuego sobre un MOJADO: además de secarlo, deja una nube de vapor (`EstadosSuelo3D.VAPOR`, 4 s) en su casilla; `_ve` ya corta la vista dentro del vapor.
const COSTRA_S: float = 3.0                     ## s que dura la costra (ventana para rematarla con tierra o el golpe F)

const SOFOCADO_ATURDE_S: float = 0.5            ## s de aturdido al sofocarlo con tierra

const LENTO_MOJADO_MULT: float = 2.0            ## × al `lento` de la tierra si estaba mojado

const COLOR_COSTRA: Color = Color(0.75, 0.42, 0.22)     ## rótulo «¡Costra!»: barro cocido, rojizo (nunca amarillo)

const COLOR_SOFOCADO: Color = Color(0.72, 0.58, 0.4)    ## rótulo «¡Sofocado!»: el ocre de la tierra

## 21/11 · IA QUE LEE EL MUNDO (Pablo: «cuando haya fuentes de fuego que huyan, que rodeen el agua y los obstáculos en general»). Antes: el agua, los muros del mapa y los escalones ya se rodeaban
## con la ruta por casillas (D2, `Caminos3D`), pero el fuego no existía para la IA (atravesaba un muro de fuego o un seto en llamas como si nada), las barreras de la jugadora solo las rodeaba
## el modo táctico de una sala de prueba (`combate_tactico`) y un barril o un arbusto en la recta lo dejaba rozando contra él.
##   HUIR      fuego PELIGROSO (zona viva de un hechizo de fuego o magma, o un objeto ARDIENDO: seto, tronco, barril) a menos de RADIO_MIEDO_FUEGO u → corre en sentido contrario al menos HUIDA_MIN_S s,
##             sin atacar. Un brasero o una fogata encendidos, o el suelo quemado, son FUENTES: no asustan (los goblins viven junto a sus fogatas), pero no los pisa.
##   RODEAR    las casillas con fuego (peligro o fuente) y las barreras vivas de la jugadora (`Lanzador3D.muros_tacticos`, si RODEA_MUROS) entran como obstáculos en la ruta y no las pisa con sus piernas
##             (empujado, sí: el empuje manda). Tras una barrera no pega a través: la rodea.
##   ATASCO    si al perseguir o volver apenas avanza durante ATASCO_S s (un barril, un arbusto en la recta), sigue la ruta por casillas ATASCO_RUTA_S s aunque la recta parezca libre.
## No temen al fuego: el elemental (es una criatura de fuego y savia y pesa demasiado), quien es inmune al calor (gólem, limo de fuego) ni el arquero de puesto (no se mueve).
static var MIEDO_FUEGO: bool = true             ## interruptor del miedo al fuego (huir y rodear el fuego)

static var RODEA_MUROS: bool = true             ## interruptor: false = solo el modo táctico rodea las barreras de la jugadora (lo de antes)

static var RODEA_SUELO_QUEMADO: bool = true     ## interruptor: false = el suelo quemado (8 s tras el fuego) no cuenta como fuego; si un pasillo entero queda quemado, no lo cruzan hasta que caduque

const RADIO_MIEDO_FUEGO: float = 1.9            ## u del centro de una casilla con fuego peligroso por debajo de las que huye. La casilla mide 2,3 u: el borde del fuego está a 1,15, y el centro de la
												## vecina a 2,3, así que rodear por la casilla de al lado NO asusta (si fuera > 2,3, huiría y volvería a perseguir sin parar); huye si el fuego le cae encima o pegado

const HUIDA_MIN_S: float = 0.6                  ## s mínimos de huida una vez empezada (no tiembla en el borde del radio)

const VEL_HUIDA_MULT: float = 1.15              ## × la velocidad de correr mientras huye

const ATASCO_S: float = 0.35                    ## s avanzando menos de ATASCO_AVANCE de lo que debería para darse por atascado

const ATASCO_AVANCE: float = 0.3                ## fracción del paso pedido por debajo de la cual cuenta como atasco

const ATASCO_RUTA_S: float = 1.5                ## s que sigue la ruta por casillas tras atascarse

const FUEGO_FUENTE: int = 1                     ## valor de casilla en `celdas_de_fuego`: brasero, fogata, suelo quemado (rodear, no huir)

const FUEGO_PELIGRO: int = 2                    ## zona de hechizo de fuego o magma, objeto ardiendo (huir y rodear)

const ZONAS_QUE_ARDEN: PackedStringArray = ["fuego", "magma"]

static var _fuego_frame: int = -1

static var _fuego_cache: Dictionary = {}

## 18/11 (ᛒ suelo, diseño de Pablo): la escarcha de ᛒ hace PATINAR a los enemigos pequeños y medianos, no a los grandes. Criterio de tamaño (no existía): la `masa` (goblin 1, chamán 0,9, limo 0,6 y
## 1,2 el grande, gato 0,5; elemental 3,3 y gólem 6). Patina quien pesa `MASA_MAX_PATINA` o menos. Patinar = perder el control `T_PATINA` s: desliza en la dirección en que iba, frenando poco a poco
## (`V_PATINA` u/s al empezar), sin andar ni atacar; después tiene `T_PATINA_INMUNE` s de agarre antes de poder volver a patinar (una capa de escarcha no lo deja deslizando sin fin).
const MASA_MAX_PATINA: float = 2.0

const T_PATINA: float = 0.9

const V_PATINA: float = 3.5

const T_PATINA_INMUNE: float = 1.2

## Cae al agua: si tras un EMPUJE (o porque el suelo se le va: el hielo se derrite, el agua sube) su casilla es agua honda y no helada, se HUNDE: baja bajo la
## superficie en TIEMPO_HUNDIMIENTO, avisa a Mundo3D (nombre del aviso: AVISO_HUNDIDO, para las burbujas), muere SIN botín y emite `hundido`.
## Un goblin que anda por su cuenta NO entra en el agua: solo el empuje (`_mover_paso(..., true)`) puede meterlo.
const AVISO_HUNDIDO: String = Mundo3D.R_HUNDIDO

## Ahogamiento lento (diario 245, pedido de Pablo tras validar el clip «Drowning»): el agua «se lo traga» despacio, no de golpe.
const TIEMPO_HUNDIMIENTO: float = 3.2          ## s que dura el hundimiento si el modelo NO trae clip (con clip, dura lo que el clip: así acaban a la vez)

const PROFUNDIDAD_EXTRA_HUNDIDO: float = 0.3   ## u que baja de más por debajo de la superficie (la cabeza también se pierde)

const HUNDIMIENTO_CURVA: float = 2.2           ## exponente de la bajada: 1 = lineal; >1 = se hunde poco mientras forcejea y más deprisa al final (el agua lo agarra)

const HUNDIMIENTO_REBOTES: float = 2.0         ## nº de «sacudidas» de flotación (sube un poco, vuelve a bajar) durante la caída; 0 = sin rebotes

const HUNDIMIENTO_REBOTE_ALTURA: float = 0.05  ## u que sube cada rebote al principio (se apaga hacia el final para no frenar el último tramo)

const CLIP_AHOGARSE: String = "drown"          ## rol del clip «Drowning» (diario 231): se usa si el modelo lo trae Y el árbol de animación lo admite

## Ser empujado (22/10, aprobado por Pablo): un empujón fuerte lanza al goblin por el aire con el clip «BeHit_FlyUp» (rol `empujado`, 1,5 s, acaba tumbado) y,
## si sigue vivo, se levanta con «Stand_Up1» recortado (rol `levantarse`, ~1,2 s) y vuelve a Idle. Mientras dura (EMPUJADO + LEVANTARSE, ~2,7 s) no anda ni ataca.
## Si muere o se hunde en mitad, se corta y pasa a muerte / hundirse como siempre. Solo los modelos que traen los dos clips (los goblins; `Pj3D.tiene_empujado`).
static var EMPUJADO_ACTIVO: bool = true               ## interruptor: false = los goblins no reaccionan al empuje con animación (como antes)

const EMPUJADO_V0_MIN: float = 1.0                    ## u/s de empuje inicial por debajo del cual NO se lanza (los soplos suaves del gas no lo tiran al suelo)

const FASE_NINGUNA: int = 0

const FASE_VOLANDO: int = 1                           ## clip `empujado`

const FASE_LEVANTANDOSE: int = 2                      ## clip `levantarse`

## Un enemigo se ha hundido en agua honda. Ya está marcado `muerto` y sin botín. `Estado.enemigo_muerto` también se emite (las misiones cuentan al caído).
signal hundido(enemigo: Combate3D)

var pj: Pj3D = null

## 28/10 (E2): el escudo de NATURALEZA que le pone el chamán (EscudoNaturaleza3D): absorbe daño por todos lados y el fuego lo quema de un golpe. null = sin él.
var escudo_natural: EscudoNaturaleza3D = null

var escudo: Escudo3D = null             ## A5: componente opcional (`Escudo3D.equipar(combate)`); null = sin escudo, como todos los goblins de los niveles

var coraza: CorazaElemento3D = null     ## B1 de PLAN_COMBATE (22/11): capa de elemento sobre todo el cuerpo (`CorazaElemento3D.equipar(combate, "barro"|"brasa")`); null = sin coraza

var mundo: Node3D = null

var jugador: Jugador3D = null

var lanz: Lanzador3D = null

var health: float = VIDA_MAXIMA

var vida_max: float = VIDA_MAXIMA

## 29/10 (DANO_Y_TINTA): DEFENSA plana del enemigo: `Dano.tras_defensa` la resta de cada golpe (con el suelo del 20 %). 2 = goblin (arquero, asesino, guerrero); 5 = el que lleva escudo
## (`Escudo3D.equipar`); 6 = elemental; 10 = gólem; 0 = limo, chamán, gatopedro. NO afecta al daño continuo (quemadura, veneno, pulsos).
@export var defensa: float = Dano.DEF_GOBLIN

## 6/11 (bloque A2, decisión de Pablo: «ningún elemento es más fuerte que otro»): ya NO hay debilidad ni resistencia por defecto. Antes TODOS los goblins eran débiles al agua y resistían
## el fuego (castigaba al elemento oficial del juego). Ahora salen de `DEBILIDAD_GOBLIN_POR_NIVEL` (el Bosque, nivel inicial, se queda como estaba) y la pieza `vigia` puede
## fijarlas por enemigo con `debil=` / `resiste=` (`fijar_debilidad`).
var debil: String = ""

var resiste: String = ""

## Debilidad de los goblins por nivel: se busca la primera clave que sea PREFIJO del `nivel` del mundo (Bosque, Bosque_01, Bosque_01_v01, Bosque_02...). Un nivel que no esté aquí
## no pone debilidad a nadie. Se eligió una tabla aquí y no una clave de `Lanzador3D.PROGRESIONES` porque las progresiones se buscan por el nombre EXACTO del nivel y Bosque_01 / Bosque_02
## caen en «todo» (o en el kit «pruebas»): la clave no llegaría a los mapas del Bosque.
## 17/12/2026 (Pablo, kit del Bosque 01: goblins neutros): el agua no llega en la demo, así que el Bosque deja de poner «débil agua / resiste fuego».
## Tabla vacía: ningún nivel pone debilidad de serie; la pieza `vigia debil= resiste=` sigue valiendo.
const DEBILIDAD_GOBLIN_POR_NIVEL: Dictionary = {}

var nombre: String = "Goblin guerrero"

var snd_alerta: String = "goblin_grito"      ## sonido al descubrir al jugador (Gatopedro usa otro)

var snd_muere: String = "goblin_muere"       ## sonido al morir

var snd_paso: String = "paso_goblin"        ## 2/11 (tarea R): la pisada al andar (`_sonar_pasos`); "" = sin pasos. El gólem usa «paso_golem»; el limo y el gato no llevan.

var zancada_sonido: float = 0.9              ## u andadas entre pisadas

var _paso_prev: Vector3 = Vector3(INF, 0.0, 0.0)

var _paso_acc: float = 0.0

const ZANCADA_TELEPORTE: float = 1.5         ## u por fotograma: más que esto no es andar (teletransporte, reaparición)

var snd_golpe: String = "golpe_carne"        ## 29/10 (gamefeel lote 4): el cuerpo al encajar un hechizo (`Sensacion3D.golpe_enemigo`); "" = sin sonido

var tinte: Color = Color(1.12, 0.9, 0.85)

var oro: int = ORO_BOTIN

var altura: float = 0.85                ## alto del modelo, para la barra

var quemando: float = 0.0

var _pisaba_corriente := false

var _pisaba_hielo := false

var _buscar_charco_s := 0.0

var _charco_refugio := Vector2i(-1,-1)

## 8/12/2026 (lámina de agua 18 «la trampa de vapor», pieza `goblin ardiendo=si`): nace ARDIENDO y no se consume: mantiene `quemando` por encima de ARDE_SIEMPRE_MIN_S mientras no esté mojado ni congelado y su quemadura NO le
## hiere (arde como estado, no como reloj: es el guardián que arde, no un goblin que se está muriendo). Prende lo inflamable que pisa como cualquier enemigo ardiendo (`_fuego_por_contacto`). En cuanto un golpe lo apaga
## (agua, hielo, tierra que lo sofoca) deja de arder para siempre: `golpe` pone `arde_siempre` a false.
var arde_siempre: bool = false

const ARDE_SIEMPRE_MIN_S: float = 1.0            ## s de quemadura que se le renuevan cada fotograma mientras `arde_siempre`

var envenenado: float = 0.0            ## HC4: s que le quedan de veneno (lo deja `Hechizo.veneno`); hiere `_dps_veneno` por segundo, en pulsos de TICK_VENENO

var _dps_veneno: float = 0.0

var _tick_veneno: float = 0.0

## F4 (29/10): ESTADOS DEL MUNDO de la zona. `inmune_estados` = los que no le afectan (cada tipo pone los suyos: limo y chamán de veneno, el limo de fuego y el gólem de calor, el gólem de veneno).
## `aguante` 0–100 como el de la jugadora (misma regla y misma tabla `estados_mundo.tsv`): en calor o frío baja, a 0 pierde `dano_s` de vida por segundo, fuera sube. Los goblins se cansan en el volcán.
var inmune_estados: Array = []

var aguante: float = EstadoZona3D.AGUANTE_MAX

var _acum_dano_aguante: float = 0.0

var _t_dano_aguante: float = 0.0

var _t_brasero_e: float = 0.0

var _brasero_cerca_e: bool = false

var mojado: float = 0.0

var congelado: float = 0.0

var lento: float = 0.0

var patina: float = 0.0                 ## ᛒ suelo (18/11): s que le quedan patinando sobre la escarcha (ver `patinar`)

var _dir_patina: Vector3 = Vector3.ZERO

var _t_patina_inmune: float = 0.0

var cegado: float = 0.0                ## B2 (6/11): s que le quedan ciego (agua sobre quemado): `_ve` devuelve false

## 11/11 (bomba de humo, PROPUESTA_CONSUMIBLES §8): s que le quedan INVESTIGANDO. Mientras dure no se rinde aunque no vea a la jugadora: va a buscarla donde la vio por
## última vez (`ultima_pos`, estado «busca»). Es la contra del humo: corta la vista pero no borra la alerta.
var investiga: float = 0.0

## RF03 (plan de reactividad, 14/12): el OÍDO, separado de la vista. Un ruido es un hecho del mundo (`Combate3D.ruido`), no un sonido: no pasa por el
## audio, así que silenciar el juego no cambia nada. La pista de oído (`pista_oido`) y el último avistamiento (`ultima_pos`) son registros distintos.
##   · móvil sin objetivo: va a mirar al origen del ruido (estado «oye») T_OIDO s y vuelve a su sitio. Si por el camino ve a la jugadora, la persigue.
##   · de puesto (`fijo`): lo oye y mira hacia allí, pero no abandona el puesto.
##   · si ya persigue o busca a la jugadora, el ruido no lo distrae.
const T_OIDO: float = 6.0

const ALCANCE_RUIDO: float = 9.0

var pista_oido: Vector3 = Vector3.ZERO

var oido_s: float = 0.0

var ruidos_oidos: int = 0

## 8/12: lo ha lanzado su vigía a por la jugadora (`carga=si`): no se rinde por distancia hasta RADIO_SOLTAR_ACOSO. Lo pone `VigiaPuzle._comprobar_carga`.
var acosa: bool = false

## 28/12 («El cebo»): persigue corriendo (como con `GUERRERO_CORRE`, pero solo él) y vuelve a su puesto corriendo. Lo pone `VigiaPuzle` si lleva `relevo=`: al paso de andar no llega al fuego
## mientras la ve (playtest de Pablo), y hay que esperar a que esté en su sitio para volver a intentarlo.
var va_corriendo: bool = false

## 11/12 (MS-341, Pablo: «los enemigos deben ser visibles para fomentar la preparación salvo casos especiales (emboscadas o jefes)»): SALIR AL ENCUENTRO.
## Lo lanza su vigía cuando la jugadora llega a la puerta (`VigiaPuzle._comprobar_sale`): corre hasta `sale_a` (a la vista, delante de ella), se PLANTA
## `SALE_PAUSA` s mirándola con su «!» y después pelea como siempre (persigue y acosa). Mientras sale no mira, no ataca y no se rinde.
const SALE_PAUSA: float = 0.8          ## s que se queda plantado a la vista antes de atacar (el tiempo de prepararse)

const SALE_MAX_S: float = 6.0          ## si en este tiempo no llega (atasco), se planta donde esté

var saliendo: bool = false

var sale_a: Vector3 = Vector3.ZERO

var plantado: float = 0.0

var _t_sale: float = 0.0

## 11/11 (cebo de miel): mientras `cebo_t` > 0 el animal deja a la jugadora y va a `cebo_pos` a comer (estado «cebo»). Lo pone `atraer`.
var cebo_pos: Vector3 = Vector3.ZERO

var cebo_t: float = 0.0

var enraizado: float = 0.0              ## R3 (6/11): s que le quedan sujeto por raíces (naturaleza): `vel_mult` 0 y `push` no lo mueve; el ataque no se le quita

var _huida: float = 0.0                 ## 21/11: s que le quedan huyendo del fuego (HUIDA_MIN_S al empezar)

var _dir_huida: Vector3 = Vector3.ZERO

var _t_atasco: float = 0.0              ## 21/11: s seguidos avanzando casi nada

var _forzar_ruta: float = 0.0           ## 21/11: s que le quedan siguiendo la ruta por casillas tras atascarse

var costra: float = 0.0                 ## 21/11 (triángulo de la demo): s que le quedan con costra de tierra cocida; tierra o golpe F encima = ROTO (ver COSTRA_S)

var _mareo: MeshInstance3D

var _velo_ojos: MeshInstance3D

var _raices_pies: MultiMeshInstance3D

var _burbujas: MeshInstance3D

var _derrape: MeshInstance3D

var _aturdido_por_rayo := false

var stun_timer: float = 0.0

var interrupcion: float = 0.0

var _quemaba: bool = false               ## 16/12: ardía en el fotograma anterior (para sacudirse el fuego solo al prenderse; `_animar`)

var estado: String = "patrulla"         ## patrulla, persigue, busca, vuelve

var objetivo: Node3D = null

var vista_perdida: float = 0.0

var motivo_no_ve: String = ""           ## R1: por qué `_ve` dijo que no la última vez ("sin_objetivo", "cegado", "vapor_extremo", "lejos", "oscuridad", "pared", "vapor_intermedio"; "" = la ve). Solo diagnóstico

var ultima_pos: Vector3 = Vector3.ZERO

var mirada: Vector3 = Vector3(0, 0, 1)

var moviendo: int = 0                   ## 0 quieto, 1 anda, 2 corre

var anim_orden: String = ""             ## animación puntual que se reproduce una vez

var casa: Vector3 = Vector3.ZERO

var muerto: bool = false

var se_hundio: bool = false              ## murió ahogado (cae al agua), no por daño: sin botín

var _punto_hundido: Vector3 = Vector3.ZERO   ## dónde se hundió (en la superficie), para el aviso y la animación

var cayo_a_sima: bool = false              ## 19/12 (tierra_identidad, lámina 8): murió cayendo a una sima (empujado al vacío); va con `se_hundio` (sin botín) pero sin agua

const CAIDA_SIMA_U: float = 7.0            ## u que baja el cuerpo al caer a la sima antes de desaparecer

const CAIDA_SIMA_S: float = 0.75           ## s que tarda

var duracion_hundimiento: float = 0.0    ## s que dura el hundimiento real (el clip de ahogarse o TIEMPO_HUNDIMIENTO); 0 = aún no se ha hundido. Burbujas y sonido la copian

## 13/12 (canouro jefe, `escenas/pt_canouro_jefe_glifos.gd`): IA de encargo. Si es válida y devuelve true, este fotograma manda ella sobre huir del fuego, ver y perseguir
## (no sobre aturdido, congelado, `quieto` ni un ataque a medias). Recibe (delta, vel).
var ia_propia: Callable = Callable()

## 13/12: true = ahora mismo no teme al fuego (ni huye ni lo rodea: lo cruza y se quema). El canouro jefe lo pone durante la embestida.
var sin_miedo_fuego: bool = false

var quieto: bool = false                 ## R4 (17/10): sin IA (ni ve, ni persigue, ni ataca): los laboratorios lo ponen para tener dianas con vida. Sí recibe golpes, empuje y efectos

## C1 (28/10): false = el golpe cuerpo a cuerpo de la jugadora (`GolpeCuerpo`) le hace daño pero NO lo mueve (por masa). Lo pone a false el gólem de piedra (`Golem3D`, E3, 28/10).
var empujable_golpe: bool = true

var botin_goblin: bool = true           ## HEREDADO (E3, 28/10): desde F1 (29/10) lo que suelta cada enemigo lo dice su tabla (`tabla_botin`); el gólem tiene la suya (`golem`) y ya no hace falta apagar nada. Se conserva por si alguien lo lee

## F1 (29/10, PLAN_BASE_DATOS): la tabla de `nucleo/datos/botin_tablas.tsv` que se tira al morir. Por defecto la del goblin; limo, chamán, gólem y elemental ponen la suya.
@export var tabla_botin: String = "goblin"

## 10/12: la tabla que se tiró de verdad en `_soltar_botin` (la de su bioma, `loot_<bioma>_enemigos_<especie>`, o `tabla_botin` si no hay). Solo para las pruebas.
var tabla_botin_usada: String = ""

## Lo marca `Escudo3D` cuando su escudo termina de arder: entonces, al morir, se suma la tirada `goblin_escudo` (los jirones del escudo).
var escudo_quemado: bool = false

var botin_soltado: Array = []          ## lo que soltó al morir ([{que, n}]; las pruebas lo leen)

var premia_tinta: bool = true           ## C2 (28/10): false = muñeco o diana que no da tinta por reacción (`Tinta.premiar_reaccion`)

var arquero: bool = false               ## ataque a distancia (lo decide el modelo: goblin_archer*)

var fijo: bool = false                  ## 24/10 (paso batido del Bosque 01 v01): arquero DE PUESTO. No persigue, no retrocede ni patrulla: dispara desde su sitio a quien entre en ARQUERO_FIJO_ALCANCE con línea libre, apuntando con adelanto (la flecha tarda ~1,5 s: sin él solo acierta al que está parado)

var _pos_jug_prev: Vector3 = Vector3.ZERO

var _vel_jug: Vector3 = Vector3.ZERO    ## velocidad del jugador estimada por el arquero de puesto (u/s)

var _direccion: float = 1.0

# Último paso admitido por las colisiones. El arquero puede caminar de espaldas.
var tick_marcha: int = -1

var velocidad_marcha := Vector3.ZERO

var tick_patrulla: int = -1

var _ruta: Array[Vector2i] = []         ## D2: ruta por casillas (Caminos3D) que sigue cuando no hay línea recta libre; vacía = va derecho

var _ruta_meta: Vector2i = Vector2i(-9999, -9999)   ## casilla a la que se calculó

var _revision_pasos := -1                ## 15/12 (puentes): revisión de Caminos3D con la que se calculó la ruta

var _t_ruta: float = 0.0                ## cuenta atrás hasta el próximo recálculo

var rutas_calculadas: int = 0           ## cuántas veces pidió una ruta (para las pruebas: «con moderación»)

var _carga: float = 0.0

var _descanso: float = 0.0

var _empuje: Vector3 = Vector3.ZERO

var _fase_empuje: int = FASE_NINGUNA     ## FASE_*: en qué parte del «ser empujado» está (0 = en nada)

var _dir_previa: Vector3 = Vector3(0.0, 0.0, 1.0)   ## hacia dónde miraba el cuerpo antes del empujón

var _t_fase_empuje: float = 0.0          ## s que le quedan a la fase actual

var _tick_fuego: float = 0.0

var _t_contacto_fuego: float = 0.0      ## cuenta atrás hasta la próxima comprobación de contacto con el fuego (A2)

var _barra_t: float = 0.0

var _vida_mostrada: float = 1.0

var impactos_visuales: int = 0              ## cuántas veces pidió estrella + temblor al Vfx3D (para las pruebas)

var _destello: float = 0.0              ## s que le quedan al destello

var _destello_total: float = 0.0        ## duración con que empezó (el tiempo transcurrido es _destello_total − _destello)

var _destello_el: String = ""           ## elemento que lo tiñe ("" = blanco, "piedra" = gris corto)

var _destello_debil: bool = false       ## golpe de su elemento débil: más largo y más fuerte

var _destello_continuo: bool = false    ## daño continuo (quemadura, veneno, pulsos): sin fase blanca

var _flash_blanco: bool = false         ## el destello está pintado ahora mismo (emisión en los materiales)

var _flash_color: Color = Color.WHITE   ## último color de emisión aplicado a los materiales

var _flash_energia: float = -1.0        ## ... y su energía

var _emision_previa: Array = []         ## [enabled, color, energía] de cada material antes del destello, para devolverlo igual

var _hitstop: float = 0.0               ## s que le quedan congelado por el último golpe

var respingo: Vector3 = Vector3.ZERO    ## gamefeel lote 3: desplazamiento del MODELO (no del nodo) del tirón al recibir un golpe; vuelve solo a cero

var _tw_respingo: Tween = null

var _squash: Vector3 = Vector3.ONE      ## factor de aplastamiento aplicado ahora mismo a pj.scale (se compone con otras escalas)

var _tw_squash: Tween = null

var _tw_salto: Tween = null

var _t_elev: float = 0.0                ## 3/11 (R4): s que le quedan elevado por un pilar que crece (`elevar`); al acabar baja solo

# Contacto del haz durante la llamada síncrona a on_spell_hit.
var contacto_haz: Vector3 = Vector3.INF

var _salto_y: float = 0.0               ## u de salto visual sobre el suelo (solo se suma a pj.position)

## 15/10 (gamefeel de la barra): la barra solo se ve tras recibir daño; al golpe, el relleno se pone BLANCO un instante y el trozo perdido
## se queda en blanco `RETARDO_PERDIDA` s antes de vaciarse, para que se vea cuánto ha quitado el golpe.
const RETARDO_PERDIDA: float = 0.35     ## s que el trozo perdido espera antes de encogerse

const DESTELLO_BARRA: float = 0.14      ## s que el relleno de la barra se queda blanco tras un golpe

var _barra_destello: float = 0.0

## Gamefeel (28/10): cómo se pinta el próximo número de daño. Un GOLPE (hechizo, golpe F) sale con «pop», del color del elemento y más grande si es su debilidad; el daño
## CONTINUO (quemadura, veneno, pulsos de una zona) se SUMA en un solo número mientras siga llegando (VENTANA_SUMA_MS).
const VENTANA_SUMA_MS: int = 600

var _dano_continuo: bool = false         ## 5/12: true solo mientras un tic de daño continuo (quemadura, veneno, pulso de zona) llama a `receive_damage`: no interrumpe (INTERRUPCION_CONTINUO)

## 27/12 · Balance del combate (R1-R5; interruptores y números en `nucleo/balance_combate.gd`)
const Balance = preload("res://nucleo/balance_combate.gd")
var _t_firme: float = 0.0               ## R2: s que le quedan firme tras levantarse de un derribo
var _golpe_firme: bool = false          ## R2/R5: true mientras entra un golpe ligero que no puede cortarle la acción (lo pone `golpe`)
var _empuje_ligero: bool = false        ## R2/R5: true mientras empuja un hechizo ligero (lo pone quien llama a `push`)
var _de_arriba: bool = false            ## 31/12 (MS-1134): true mientras entra un golpe que cae de un nivel superior (lo pone `recibir_golpe_de_arriba`): el escudo no cuenta

## R2/R5: ¿es un golpe ligero? Nivel de daño LIGERA (recuento ofensivo). null = el golpe de una zona, sin glifos.
static func golpe_ligero(h: Hechizo) -> bool:
	return h == null or h.nivel_dano == Dano.LIGERA

var _num_golpe: bool = false

var _num_elemento: String = ""

var _num_debil: bool = false

var _num_continuo: Label3D = null

var _suma_continua: float = 0.0

var _t_suma_ms: int = -100000

var _perdida_espera: float = 0.0

var _t_anim: float = 0.0

var _dt_anim: float = 0.0               ## 11/12: el delta del `_physics_process` en curso, para `_animar` (que no lo recibe: lo sobreescriben otras clases)

var _loco_deseado: String = ""          ## 11/12: el clip de locomoción que pide la IA y aún no se ha confirmado (filtro de `_animar`; LOCO_CAMBIO_MIN)

var _arq_acercando: bool = false        ## 11/12: el arquero va acercándose (histéresis de ARQUERO_ALCANCE)

var _arq_retrocede: bool = false        ## 11/12: el arquero va retrocediendo (histéresis de ARQUERO_MIN)

var _t_loco: float = 0.0                ## 11/12: cuánto lleva pidiéndose `_loco_deseado` sin cambiar

var _ataque: float = 0.0       ## s que le quedan a la animación de ataque en curso (bloquea movimiento y giro)

var _ataque_vel: float = 1.0

var elemental: bool = false             ## el elemental de bosque (comportamiento propio)

var masa: float = 1.0                   ## kg relativos: el empuje se divide por ella; 1 = goblin guerrero

var _k_golpe: float = 1.0               ## tarea P: fuerza visual del último empujón (v0 / V0_REF); lo leen el aplastamiento, el respingo y el polvo, y vuelve a 1 tras usarse

var es_goblin: bool = false             ## 28/10: de la familia goblin (modelo `goblin_*`): lleva RITMO_GOBLIN

var _niebla: NieblaCanouro3D = null   ## 5/11: niebla negra a ras de las patas del canouro (NieblaCanouro3D); null en el resto

var _cv2: CanouroV2 = null              ## 6/11: el rediseño del canouro (acecho en círculo, niebla con juego; CanouroV2); null en el resto y con CanouroV2.CANOURO_V2 = false

var _sigilo: AsesinoSigilo = null       ## 1/12: el goblin asesino casi invisible que la luz revela (AsesinoSigilo); null en el resto y con AsesinoSigilo.SIGILO = false

var _salto: LobernoSalto = null         ## 5/12: el salto del loberno (agazapado con aviso, vuelo, vendido; LobernoSalto); null en el resto y con LobernoSalto.ACTIVO = false

var _embestida: GoblinEmbestida = null  ## 27/12/2026: la embestida del goblin guerrero (GoblinEmbestida); se crea siempre en el guerrero y solo actúa con GoblinEmbestida.ACTIVO; null en el resto

var _tactica: ArqueroTactica = null     ## 27/12/2026: la táctica del goblin arquero (ArqueroTactica: brinco, huida, escape y adelanto); se crea en todo arquero y solo actúa con sus interruptores y sin ser `fijo`; null en el resto

var _jefe_elem: ElementalJefe = null    ## 1/12: el elemental como JEFE (fases, charcas, muro de fuego; ElementalJefe, `invocar_elemental_jefe`); null en el elemental normal y con ElementalJefe.JEFE_ELEMENTAL = false

var _marcha: MarchaCuadrupedo3D = null  ## 4/11: la marcha del animal (loberno = lobo, canouro = hiena); null en el resto y con MarchaCuadrupedo3D.MARCHA_ANIMAL = false

var _modo_marcha: String = ""           ## «» | «acecho» | «atras»: lo que pide la conducta del animal a la animación de andar

var _ataque_visto: float = 0.0          ## `_ataque` del fotograma anterior (para saber cuándo acaba el ataque de un animal)

var _v_avance: float = 0.0              ## 28/10: u/s a los que avanza ahora mismo (ya con ritmo y estados): de ahí sale la velocidad del clip de andar sin patinar

var _potenciado: bool = false           ## el agua lo ha agrandado ahora mismo

var _ya_crecio: bool = false            ## el agua solo lo agranda UNA vez

var _alto_base: float = 1.7

var _cd_conjuro: float = 4.0

var _t_conjuro: float = 0.0             ## lo que queda del brillo / conjuro

var _vides: Array = []                  ## Enredadera3D vinculadas

## ELEMENTAL V2 (6/11). Estado de las reglas nuevas:
var _cd_raices: float = ELEM_RAICES_CD_INICIAL    ## recarga de las raíces bajo la jugadora

var _segundo_agarre := false

var _t_raices: float = 0.0              ## > 0 = hay un círculo de raíces avisando: s que faltan para que broten

var _centro_raices: Vector3 = Vector3.ZERO

var _aviso_raices: AvisoAtaque3D = null

var _raices_vis: RaicesElemental3D = null

var raices_lanzadas: int = 0            ## cuántas veces ha marcado raíces (para las pruebas)

var raices_acertadas: int = 0           ## ... y cuántas atraparon a la jugadora

var _t_regado: float = 0.0              ## > 0 = el agua lo acaba de regar: un golpe de hielo lo congela ELEM_REGADO_CONGELA s

var _aturdido_v2: bool = false          ## el aturdimiento en curso es el de la barrera (el único que un elemental admite)

var _tirantes: Dictionary = {}          ## id de enredadera -> TiranteEnredadera3D

var _furia_vista: bool = false          ## estaba enfurecido en el fotograma anterior (para el aviso al empezar)

var hierba_prendida: Array = []         ## casillas que su último puñetazo enfurecido ha prendido (para las pruebas)

## Hacia dónde viaja el golpe que `decidir_golpe` está decidiendo (lo fijan `golpe` y `prever_golpe`; cero = sin posición fiable, se trata como de frente). Es un campo y no un
## parámetro porque `Limo3D` y `Golem3D` sobrescriben `decidir_golpe(hechizo)` con un solo parámetro.
var _dir_decision: Vector3 = Vector3.ZERO

var _col: CollisionShape3D = null

var _jefe_capa: CanvasLayer = null

var _jefe_relleno: ColorRect = null

var _jefe_perdida: ColorRect = null

var _golpe_pendiente: bool = false   ## hay un ataque cuerpo a cuerpo cuyo golpe aún no ha salido (se puede cancelar)

var _en_rango: bool = false          ## histéresis: ya está en rango de golpe

var _ataque_id: int = 0        ## cambia al cancelar el ataque: los golpes/flechas pendientes se descartan

var _linea: AvisoAtaque3D = null        ## 21/11: la LÍNEA DE MIRA de la flecha que tensa (arquero, chamán): del arco al sitio donde se parará. Ver AvisoAtaque3D.linea

var _apunte_es_fijo: bool = false       ## la línea ya se fijó: la flecha sale HACIA `_apunte_fijado` (lo que se ve es lo que pega), no hacia donde esté la jugadora al soltar

var _apunte_fijado: Vector3 = Vector3.ZERO

var _aviso: AvisoAtaque3D = null        ## C3: el aviso en el suelo del ataque en curso (null si no hay o si ya lo soltó: la flecha en vuelo lleva el suyo)

var _vel_tras_golpe: float = 0.0        ## A3 (22/11): > 0 = al llegar el golpe, el resto del clip de ataque pasa a esta velocidad (el elemental anticipa despacio y recoge a ritmo normal)

var _aviso_carga: bool = false         ## A1 (22/11): `_aviso` salió durante la carga previa y aún no ha empezado el clip (si la carga se corta, se cancela)

var avisos_dados: int = 0               ## C3: cuántos avisos ha sacado (para las pruebas)

var _materiales: Array = []

var _bases: Array = []

var _barra_fondo: MeshInstance3D = null

var _barra_perdida: MeshInstance3D = null

var _barra_vida: MeshInstance3D = null

var _marca_debil: Label3D = null

var _nombre_etiqueta: Label3D = null

var _iconos_estado: Array = []                  ## B2: MAX_ICONOS_ESTADO huecos {letra: Label3D, barra: MeshInstance3D, id: String}

var _estado_visto_max: Dictionary = {}          ## B2: el mayor tiempo visto de cada estado (la barra de tiempo es restante / eso)

const ANCHO_BARRA: float = 0.8

const ALTO_BARRA: float = 0.09

## D1 de PLAN_COMBATE (22/11, C11; va con el Verraco, X2): DAÑO CONTRA PARED. Un enemigo empujado que se para EN SECO contra algo sólido (pared, columna, bloque de tierra)
## con el empuje a ≥ V_CHOQUE_PARED u/s recibe DANO_PARED_MAX × (v / V_PARED_REF) (con tope) y queda aturdido T_PARED_ATURDE s. Golpe sordo, polvo y rótulo. El agua honda no
## cuenta (ahí se hunde). Un rozamiento (resbala a lo largo del muro) tampoco: solo el choque de frente, cuando el paso no avanza nada.
static var CHOQUE_PARED: bool = true

const V_CHOQUE_PARED: float = 2.5

const V_PARED_REF: float = 7.0

const DANO_PARED_MAX: float = 15.0

const T_PARED_ATURDE: float = 0.5

var choques_pared: int = 0                     ## pruebas

## 21/12/2026 · CHOQUES (`nucleo/choques_3d.gd`, tanda 1 de la propuesta de física). El fotograma del empuje, para todos los que se empujan: avanza, y si por el camino toca a otro
## enemigo se paran ahí y se reparten el golpe; si se para en seco contra lo sólido, choca (`con_pared` = false: solo decae, como el chamán y el espectro).
const Choques = preload("res://nucleo/choques_3d.gd")

const Cuestas = preload("res://mundo/cuestas_3d.gd")

var _cae_desde: float = -INF                  ## 22/12 (caídas): altura del borde por el que lo han tirado; -INF = no está cayendo

var _vy_cae: float = 0.0

var _dir_cae: Vector3 = Vector3.ZERO

var caidas_nivel: int = 0                      ## pruebas: caídas de un nivel a otro

var choques_cuerpo: int = 0                    ## pruebas: veces que ha chocado, lanzado, contra otro enemigo

var _t_choque_cuerpo: float = 0.0              ## s que le quedan sin volver a hacerse daño chocando con otro

var recolocaciones: int = 0                    ## G2: fotogramas que pasó recolocándose por no tener ficha (pruebas)

const RECOLOCA_ANGULO: float = 35.0            ## grados que adelanta su sitio alrededor de ella en cada momento (así la va rodeando)

const RECOLOCA_VEL: float = 0.55               ## × su velocidad de correr

const RADIO_PROTEGE_CHAMAN: float = 7.0        ## u: con un chamán vivo a esta distancia, se pone entre ella y él

## 27/12/2026 (G2) · el guerrero sin ficha, con cabeza. 30/12/2026 (Pablo: «Sí enciéndela»): los dos ENCENDIDOS de serie.
static var FLANQUEO_REAL: bool = true           ## se coloca al lado CONTRARIO de quienes la están atacando (antes: 35° por un lado fijo, y los tres acababan del mismo)
static var CUBRE_ARQUERO: bool = true           ## con un arquero aliado amenazado, se pone entre ella y él (como ya hacía con el chamán)
const FLANQUEO_TOLERANCIA: float = 12.0         ## grados: a menos de esto de su sitio se queda quieto, mirándola
const RADIO_PROTEGE_ARQUERO: float = 6.0        ## u: hasta dónde se siente responsable de un arquero
const ARQUERO_AMENAZADO: float = 3.5            ## u: el arquero está en apuros con ella así de cerca

## 3/11/2026 · R4 (decisión de Pablo: «ᛏ + ᚷ eleva lo que haya dentro»): contrato `elevar`, hermano de `push`: un pilar que crece alza a este enemigo hasta `altura_u` (u sobre el suelo). Se alza SU DIBUJO (`_salto_y`, el
## mismo saltito visual del golpe de viento o tierra) y sigue en su casilla (sigue siendo golpeable); si el pilar deja de pedírselo (`ELEVAR_RETENCION_S`), baja suave.
const ELEVAR_RETENCION_S: float = 0.25

## 20/12/2026 (optimización, punto 4) · ENEMIGOS LEJANOS DORMIDOS. Un enemigo que patrulla tranquilo, a más de DIST_DORMIR u de la jugadora y fuera
## de cámara (con margen), deja de pensar, de moverse y de animarse (su modelo se para) hasta que algo cambia. Lo mira cada T_MIRAR_DORMIR s; dormido
## sigue notando el suelo (corriente, ascuas…) y despierta con cualquier golpe, ruido, estado o en cuanto ella se acerca o él entra en cámara.
## En el Bosque 01, 9 enemigos lejos costaban ~3 ms de física y ~5 ms de proceso por fotograma (herramientas/medir_enemigos_lejanos.gd).
static var DORMIR_LEJANOS: bool = true

static var DIST_DORMIR: float = 16.0

const T_MIRAR_DORMIR: float = 0.25

const MARGEN_CAMARA_DORMIR: float = 0.3          ## fracción de pantalla que se añade por cada lado: lo que está a punto de entrar ya está despierto

var dormido: bool = false

var _t_dormir: float = 0.0

var _modo_pj_despierto: int = Node.PROCESS_MODE_INHERIT

## 2/12/2026 (regla de Pablo: el agua lava el veneno y la baba): quedar mojado quita el veneno (y su dps y su pulso). Misma regla para todos los enemigos. true si había veneno que quitar.
const AGUA_LAVA_VENENO: bool = true

var combate_tactico: bool = false

var puesto_cubierto: Vector3 = Vector3.ZERO

var puestos_disparo: Array[Vector3] = []

var _volver_a_cubierto: bool = true

var _espera_cubierto: float = 0.8

var _ruta_muros: Dictionary = {}

## Solo se activa si una sala envía un estímulo. Coordenadas del mundo de combate.
var _ruido_pos: Vector3

var _ruido_t := 0.0

var _ruido_intensidad := 0.0

var _observando := false

var _mirada_inicial := Vector3.RIGHT

const INSPECCION_S := 2.0

const CALMA_S := 0.8

## El arquero mantiene la distancia: se acerca hasta ARQUERO_ALCANCE, retrocede dentro de ARQUERO_MIN y dispara en medio.
## 18/12/2026 (Pablo, 17/12: «los arqueros solo disparan si están en pantalla», también los de puesto; los lobernos no cambian): un arquero no tensa ni dispara si no sale en la
## cámara. El normal se acerca hasta verse; el de puesto espera. `ARQUERO_MARGEN_PANTALLA` = fracción del borde de la pantalla que no cuenta (que se le vea entero, no asomando).
static var ARQUERO_SOLO_EN_PANTALLA: bool = true

const ARQUERO_MARGEN_PANTALLA: float = 0.04

## 5/12: fracción del clip de ataque por la que empieza a reproducirse (0 salvo el arquero, ver ARQUERO_CLIP_INICIO). Nunca pasa del momento del disparo menos un resto.
var _ataque_desde: float = 0.0                 ## el `desde` (fracción) que `_animar` pasa a Pj3D.jugar en el próximo clip «attack»

## C25: el ataque del guerrero en tres tramos sobre el mismo clip, con un solo aviso que dura justo la anticipación:
##   1) LLEGA a la pose de carga (fracción MOMENTO_CARGA_GUERRERO) en GOLPE_SECO_LLEGA s y se encoge;
##   2) la SOSTIENE quieto (clip congelado, encogido) hasta cumplir PREPARAR_GOLPE;
##   3) EJECUTA: de la carga al contacto (`_momento_arma`) en GOLPE_SECO_EJECUTA s, golpea, y recupera a velocidad normal.
var golpes_secos: int = 0                    ## pruebas

var _squash_sostenido: bool = false

# Coordenadas de flecha.glb: la punta está en +Y. Alternar valores claros
# y oscuros deja ver la dirección tanto sobre hierba como sobre piedra.
# El fuego sustituye el material completo al prender.
static var _material_flecha: ShaderMaterial

const VARIANTES_MUERTE: Array = ["fuego", "hielo", "rayo", "agua", "tierra"]       # viento, sin elemento y golpe F mueren como siempre

const SONIDO_MUERTE: Dictionary = {"fuego": "pira_muerte", "hielo": "hielo_rompe", "rayo": "chispazo", "agua": "salpicadura", "tierra": "derrumbe_muerte"}

## C1 de PLAN_COMBATE (22/11, cifras de Pablo: «de momento está bien así»): al morir suelta TINTA que se recoge al pasar (imán corto, como el oro): +TINTA_MATAR,
## +TINTA_MATAR_GRANDE si es grande (masa ≥ MASA_GRANDE: elemental, gólem…) y +TINTA_MATAR_EXTRA más si murió por su debilidad o tras una reacción premiada.
## 6/12 (Pablo, tras el playtest de PtCombate3: el combate se ha endurecido): TINTA_MATAR 6 → 8 y TINTA_MATAR_GRANDE 10 → 14, y la tinta sale en DOS gotas de la mitad que saltan
## a GOTA_SALTO_MIN–GOTA_SALTO_MAX casillas del cuerpo (en lados opuestos), para que haya que moverse a por ellas. `GOTA_DIVIDIDA` = false vuelve a una sola gota.
## Y a veces un RECOGIBLE DE VIDA (la SAVIA, no un corazón) que cura al cogerlo (no va a la bolsa: la poción sigue siendo objeto); probabilidad con `prob_vida`.
## Ninguno de los dos: muñecos y dianas (`premia_tinta` false o grupo «muneco»), enemigos con `suelta_recogibles` false (se apaga por encuentro) ni ahogados (no pasan por aquí).
## Tampoco el mouro que se deshace con la mámoa abierta (no muere), y la ánima de REPOSICIÓN de la Santa Compaña suelta a media cuota (`cuota_botin` 0,5) para que no se cultive.
## Duran RECOGIBLE_DURA s en el suelo y parpadean al final: hay que moverse a por ellos (C5).
static var GOTAS_TINTA: bool = true

static var RECOGIBLES_VIDA: bool = true

## 6/12: antes 6,0 / 10,0 (const).
static var TINTA_MATAR: float = 8.0

static var TINTA_MATAR_GRANDE: float = 14.0

const TINTA_MATAR_EXTRA: float = 4.0

const MASA_GRANDE: float = 2.0

static var GOTA_DIVIDIDA: bool = true               ## 6/12: la tinta en dos gotas de la mitad (false = una sola, como antes)

static var GOTA_DIVIDE_MIN: float = 4.0             ## tinta total mínima para partirla en dos (menos: una sola gota, no dos migajas)

static var GOTA_SALTO_MIN: float = 1.2              ## casillas mínimas del cuerpo a las que cae cada gota. 7/12 (Pablo: «sepáralas»): 0,5 → 1,2, más allá del imán (Botin3D.RADIO_IMAN 2,4 u ≈ 1,04 casillas): plantada sobre el cuerpo no coge ninguna

static var GOTA_SALTO_MAX: float = 1.8              ## casillas máximas (antes 1,0). Las dos caen en lados opuestos: entre ellas hay 2,4–3,6 casillas

static var GOTA_SALTO_ESTRECHO: float = 0.6         ## casillas a las que se prueba si a GOTA_SALTO_MIN–MAX no hay sitio libre (pasillos, esquinas); si tampoco, cae en el cuerpo

static var JEFES_SUELTAN: bool = true               ## 6/12: el verraco, la coca y el dragón (no son Combate3D) sueltan tinta grande y savia al ser derrotados

## §11.4 de MEJORAS_HECHIZOS_MYSTRALIA (Pablo, 22/11): CURVA CONTINUA de probabilidad del recogible de vida.
##   h = limitar((vida + curación pendiente) / vida_max)
## 6/12 (Pablo, combate más duro): MÁS GENEROSA, por interpolación lineal entre tres puntos:  h ≥ 95 % → 0 · 70 % → 30 % · h ≤ 35 % → 60 %.
## (Antes: p = 0,15·limitar((1 − h)/0,20) + 0,10·limitar((0,50 − h)/0,30)  →  100 %: 0 · 80 %: 15 % · 50 %: 15 % · 40 %: 18,3 % · ≤ 20 %: 25 %; cifras VIDA_P1 0,15, VIDA_H1 0,20, VIDA_P2 0,10, VIDA_H2 0,50, VIDA_H3 0,30.)
## La curación pendiente = los recogibles de vida que siguen en el suelo a ≤ VIDA_PENDIENTE_CASILLAS de ella (cuentan una vez y salen al cogerse o caducar).
static var VIDA_H_NULA: float = 0.95                ## con esta fracción de vida o más, probabilidad 0

static var VIDA_H_MEDIA: float = 0.70

static var VIDA_P_MEDIA: float = 0.30               ## probabilidad con VIDA_H_MEDIA

static var VIDA_H_BAJA: float = 0.35                ## con esta fracción o menos, la probabilidad máxima

static var VIDA_P_BAJA: float = 0.60

## 6/12: RED DE SEGURIDAD. Si hay VIDA_RACHA_MAX muertes seguidas con probabilidad > 0 sin soltar vida, la siguiente con probabilidad > 0 la suelta SEGURO (`racha_sin_vida`).
## No cuentan ni reciben la red las muertes de REPOSICIÓN (`es_reposicion`, la compaña) y las de probabilidad 0 (vida ≥ 95 %) no cuentan. La curación pendiente sigue entrando en h.
static var VIDA_RACHA_ACTIVA: bool = true           ## interruptor de la red de seguridad

static var VIDA_RACHA_MAX: int = 3

const VIDA_PENDIENTE_CASILLAS: float = 8.0

const RECOGIBLE_VIDA_FRACCION: float = 0.12      ## lo que cura: un 12 % de la vida máxima (12 de 100), lo mismo con vida baja o no

static var RECOGIBLE_DURA: float = 10.0    ## s en el suelo (parpadean al final). 7/12 (Pablo): 8 → 10, al separar las gotas a 1,2–1,8 casillas

static var tirada_recogible_forzada: float = -1.0   ## pruebas: >= 0 sustituye al azar de la vida

static var racha_sin_vida: int = 0               ## §11.6: muertes seguidas con tirada de vida que no la soltaron (6/12: la red de seguridad la usa)

## §11.5: contabilidad de los recogibles (por partida; las pruebas la leen): generado, recogido, recuperado de verdad y desperdiciado, por tipo.
static var cuentas: Dictionary = {}

var suelta_recogibles: bool = true

var cuota_botin: float = 1.0                     ## §11.5: la parte de la recompensa del original que lleva este enemigo (1 = entera; los trozos de un limo dividido, su parte)

var es_reposicion: bool = false                  ## 6/12: ánima de reposición de la compaña: no entra en la red de seguridad de la vida (y lleva `cuota_botin` 0,5)

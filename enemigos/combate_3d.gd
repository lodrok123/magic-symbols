class_name Combate3D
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
	"goblin_archer_chibi": {"walk": 0.494, "run": 0.786},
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
const LOCO_CLIPS: PackedStringArray = ["idle", "walk", "walk02", "run"]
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
const MOMENTO_GOLPE_GUERRERO: float = 0.19    ## fracción del clip LeftSlash en que cae el golpe (~0,6 s de 3,2)
## C25 de PLAN_COMBATE (22/11, Pablo: «busquemos de inicio este output lag», Mystralia O23): ANTICIPACIÓN QUIETA Y GOLPE SECO en el guerrero.
## La espera de PREPARAR_GOLPE deja de ser estar de pie: llega a la pose de carga del clip en GOLPE_SECO_LLEGA s, la SOSTIENE congelada y encogida (ANTICIPA_ESCALA mantenido)
## hasta acabar la espera, y entonces va de la carga al contacto en GOLPE_SECO_EJECUTA s (≤ 0,1). Después, la recuperación a velocidad normal. El círculo dura justo eso.
## Medido sobre las pistas del clip (herramientas/medir_clip_guerrero.gd): el brazo del arma casi se para en el 0,14 (cambia de sentido: el arma atrás) y va más deprisa en el 0,19–0,20.
static var GOLPE_SECO: bool = true
const MOMENTO_CARGA_GUERRERO: float = 0.14
const GOLPE_SECO_LLEGA: float = 0.25
const GOLPE_SECO_EJECUTA: float = 0.07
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


## G1 de PLAN_COMBATE (22/11, morir y reintentar): la RECETA de este enemigo tal como está al empezar el encuentro (lo justo para volver a crearlo igual con `recrear`).
## {} si es un tipo que no se sabe recrear (mouro, Santa Compaña, gatopedro): esos no se reponen.
func receta() -> Dictionary:
	# La lesma tiene cuerpo procedural y no necesita un Pj3D para reaparecer.
	var lesma := self is Limo3D
	if not lesma and not is_instance_valid(pj):
		return {}
	var r: Dictionary = {"id": "limo" if lesma else pj.id, "casa": casa, "nombre_nodo": String(name), "nombre": nombre, "debil": debil, "resiste": resiste, "fijo": fijo, "quieto": quieto,
		"premia_tinta": premia_tinta, "suelta_recogibles": suelta_recogibles, "puestos_disparo": puestos_disparo.duplicate(), "puesto_cubierto": puesto_cubierto,
		"escudo": escudo != null and is_instance_valid(escudo), "coraza": coraza.material if coraza != null and is_instance_valid(coraza) else ""}
	var guion: Script = get_script()
	if self is Limo3D:
		r["clase"] = "limo"
		r["elemento"] = (self as Limo3D).elemento
		r["grande"] = (self as Limo3D).grande
		r["pequeno"] = (self as Limo3D).pequeno
	elif self is Golem3D:
		r["clase"] = "golem"
	elif self is Chaman3D:
		r["clase"] = "chaman"
	elif elemental:
		r["clase"] = "elemental"
		if _jefe_elem != null:
			r["clase"] = "elemental_jefe"                   # 1/12: sigue siendo jefe al recrearlo
			r["epiteto"] = _jefe_elem.epiteto
			r["nombre_jefe"] = _jefe_elem.nombre_jefe
	elif guion == Combate3D:
		r["clase"] = "asesino" if pj.id.begins_with("goblin_asesino") else "combate"
	else:
		return {}
	return r


## G1: vuelve a crear un enemigo desde su `receta` (en su casilla de partida, sano y sin estados), colgado de `p_mundo`. null si no se pudo.
static func recrear(r: Dictionary, p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D) -> Combate3D:
	if r.is_empty() or p_mundo == null:
		return null
	var pos: Vector3 = r["casa"]
	var c: Combate3D = null
	match String(r.get("clase", "")):
		"limo":
			c = Limo3D.crear(p_mundo, pos, String(r["elemento"]), bool(r["grande"]), bool(r["pequeno"]))
		"golem":
			c = Golem3D.invocar_golem(p_mundo, pos, p_jugador, p_lanz)
		"chaman":
			c = Chaman3D.invocar_chaman(p_mundo, pos, p_jugador, p_lanz)
		"elemental":
			c = invocar_elemental(p_mundo, p_jugador, p_lanz, pos)
		"elemental_jefe":
			c = invocar_elemental_jefe(p_mundo, p_jugador, p_lanz, pos, String(r.get("epiteto", "")), String(r.get("nombre_jefe", "")))
		"asesino":
			c = invocar_asesino(p_mundo, p_jugador, p_lanz, pos)
		"combate":
			if not p_mundo.has_method("_personaje"):
				return null
			var modelo: Pj3D = p_mundo.call("_personaje", [String(r["id"])], pos)
			if modelo == null:
				return null
			var lista: Variant = p_mundo.get("_goblins")
			if lista is Array:
				(lista as Array).append(modelo)
			c = equipar(modelo, p_mundo, p_jugador, p_lanz)
	if c == null:
		return null
	c.name = String(r["nombre_nodo"])
	c.nombre = String(r["nombre"])
	c.casa = pos
	if String(r["debil"]) != c.debil or String(r["resiste"]) != c.resiste:
		c.fijar_debilidad(String(r["debil"]), String(r["resiste"]))
	c.fijo = bool(r["fijo"])
	c.quieto = bool(r["quieto"])
	c.premia_tinta = bool(r["premia_tinta"])
	c.suelta_recogibles = bool(r["suelta_recogibles"])
	c.puestos_disparo.assign(r["puestos_disparo"] as Array)
	c.puesto_cubierto = r["puesto_cubierto"]
	if bool(r["escudo"]):
		Escudo3D.equipar(c)
	if String(r["coraza"]) != "":
		CorazaElemento3D.equipar(c, String(r["coraza"]))
	PlayLog.event("enemigo_repuesto", {"nombre": c.nombre, "clase": String(r["clase"])})
	return c


## D1 de PLAN_COMBATE (22/11, C11; va con el Verraco, X2): DAÑO CONTRA PARED. Un enemigo empujado que se para EN SECO contra algo sólido (pared, columna, bloque de tierra)
## con el empuje a ≥ V_CHOQUE_PARED u/s recibe DANO_PARED_MAX × (v / V_PARED_REF) (con tope) y queda aturdido T_PARED_ATURDE s. Golpe sordo, polvo y rótulo. El agua honda no
## cuenta (ahí se hunde). Un rozamiento (resbala a lo largo del muro) tampoco: solo el choque de frente, cuando el paso no avanza nada.
static var CHOQUE_PARED: bool = true
const V_CHOQUE_PARED: float = 2.5
const V_PARED_REF: float = 7.0
const DANO_PARED_MAX: float = 15.0
const T_PARED_ATURDE: float = 0.5
var choques_pared: int = 0                     ## pruebas

func _chocar_pared() -> void:
	var direccion_choque := _empuje.normalized()
	var v: float = _empuje.length()
	if Choques.ROCAS:
		_mover_roca(direccion_choque, v)
	var dano: float = DANO_PARED_MAX * clampf(v / V_PARED_REF, 0.0, 1.0)
	choques_pared += 1
	_empuje = Vector3.ZERO
	stun_timer = maxf(stun_timer, T_PARED_ATURDE)
	_cancelar_ataque()
	FeedbackReaccion3D.rafaga(self, FeedbackReaccion3D.Rastro.CHOQUE, direccion_choque)
	Sensacion3D.golpe_sordo(self)
	if Sensacion3D.ACTIVA and mundo != null:
		Sensacion3D.polvo(mundo, _pos_mundo(), Sensacion3D.POLVO_CAIDA)
	PlayLog.event("choque_pared", {"nombre": nombre, "v": snappedf(v, 0.1), "dano": snappedf(dano, 0.1)})
	if dano > 0.0 and not muerto:
		receive_damage(dano)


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

func _paso_empuje(delta: float, con_pared: bool = true) -> void:
	_t_choque_cuerpo = maxf(_t_choque_cuerpo - delta, 0.0)
	if _empuje.length() <= 0.1:
		return
	var paso: Vector3 = _empuje * delta
	var choque: Dictionary = _cuerpo_en_camino(position, paso, _empuje, _gente_cerca(position, paso.length()))
	if not choque.is_empty():
		paso *= float(choque["u"])
	var se_movio: bool = _mover_paso(paso, true)          # empujado: SÍ puede acabar en el agua honda (y hundirse); andando por su cuenta, no
	if not choque.is_empty():
		_chocar_cuerpo(choque["otro"] as Combate3D, choque["dir"] as Vector3, float(choque["v"]))
	elif con_pared and not se_movio and _empuje.length() >= V_CHOQUE_PARED and CHOQUE_PARED:
		_chocar_pared()                          # D1 (22/11): se para en seco contra lo sólido
	_empuje = _empuje.lerp(Vector3.ZERO, clampf(DECAIMIENTO_EMPUJE * delta, 0.0, 1.0))


## El primer enemigo que toca al dar `paso` desde `desde` con la velocidad `e`: {otro, u (fracción del paso), dir (de este al otro, en el plano), v (u/s con que se acercan)} o {}.
## Cuenta la velocidad de los dos: los que salen juntos del mismo empujón no chocan entre ellos.
## `gente` = los que pueden estar en medio (`_gente_cerca`), para no buscarlos en cada paso de la previsión.
func _cuerpo_en_camino(desde: Vector3, paso: Vector3, e: Vector3, gente: Array) -> Dictionary:
	var r: Dictionary = {}
	for n in gente:
		var otro: Combate3D = n
		if absf(otro.position.y - desde.y) > maxf(altura, otro.altura):
			continue
		var u: float = Choques.toque(desde, paso, otro.position, _radio_cuerpo() + otro._radio_cuerpo())
		if u == INF or (not r.is_empty() and u >= float(r["u"])):
			continue
		var d: Vector3 = otro.position - (desde + paso * u)
		d.y = 0.0
		if d.length() < 0.01:
			continue
		d = d.normalized()
		var v: float = (e - otro._empuje).dot(d)
		if v > Choques.V_TOCA:
			r = {"otro": otro, "u": u, "dir": d, "v": v}
	return r


## Los enemigos vivos con los que podría chocar sin alejarse más de `alcance` de `desde`.
func _gente_cerca(desde: Vector3, alcance: float) -> Array:
	var r: Array = []
	if not Choques.GENTE or not is_inside_tree():
		return r
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n == self or not (n is Combate3D) or n is Gatopedro3D or (n as Combate3D).muerto:
			continue                                         # el gato se aparta: no paga los golpes de los demás
		var otro: Combate3D = n
		var tope: float = alcance + _radio_cuerpo() + otro._radio_cuerpo()
		if Vector2(otro.position.x - desde.x, otro.position.z - desde.z).length_squared() <= tope * tope:
			r.append(otro)
	return r


## ¿No lo mueve nadie? (el gólem, un ánima en su fila, uno agarrado por raíces): para el que llega es una pared.
func _plantado() -> bool:
	return enraizado > 0.0 or not empujable_golpe or self is Golem3D


func _chocar_cuerpo(otro: Combate3D, dir: Vector3, v: float) -> void:
	choques_cuerpo += 1
	var fuerte: bool = v >= Choques.V_DANO
	if otro._plantado():
		if fuerte and CHOQUE_PARED:
			_empuje = dir * v
			_chocar_pared()
		else:
			_empuje -= dir * maxf(_empuje.dot(dir), 0.0)
		return
	var rep: Dictionary = Choques.reparto(v, masa, otro.masa)
	_empuje -= dir * float(rep["pierde"])
	otro.push(dir, float(rep["gana"]) * maxf(otro.masa, 0.05) / (MULT_EMPUJE * ESCALA_EMPUJE))      # por `push`: cada enemigo reacciona a su manera (el limo corta su salto)
	if not fuerte:
		return
	var dano: float = Choques.DANO_MAX * clampf(v / V_PARED_REF, 0.0, 1.0)
	FeedbackReaccion3D.rafaga(self, FeedbackReaccion3D.Rastro.CHOQUE, dir)
	Sensacion3D.golpe_sordo(self)
	PlayLog.event("choque_cuerpo", {"nombre": nombre, "otro": otro.nombre, "v": snappedf(v, 0.1), "dano": snappedf(dano, 0.1)})
	for c in [self, otro]:
		(c as Combate3D)._doler_choque(dano)


func _doler_choque(dano: float) -> void:
	if muerto or _t_choque_cuerpo > 0.0:
		return
	_t_choque_cuerpo = Choques.T_ENTRE_DANOS
	stun_timer = maxf(stun_timer, Choques.T_ATURDE)
	_cancelar_ataque()
	receive_damage(dano)


## Lanzado contra una roca empujable: si lleva fuerza de sobra para su peso, la roca sale una casilla en esa dirección (y cae a la sima o al agua como siempre).
func _mover_roca(dir: Vector3, v: float) -> void:
	var d: Vector2i = BloqueEmpujable3D.dir_cardinal(dir)
	var b: BloqueEmpujable3D = BloqueEmpujable3D.en(Terreno3D.celda_de(position) + d)
	if b != null and is_instance_valid(b) and b.material == "roca" and Choques.mueve_roca(v, masa, b.peso_valor):
		b.golpear(d)
		return
	for n in get_tree().get_nodes_in_group(Barril3D.GRUPO_BARRILES) if is_inside_tree() else []:      # 22/12: y un barril sale rodando
		if n is Barril3D and is_instance_valid(n) and (n as Barril3D).celda == Terreno3D.celda_de(position) + d:
			preload("res://objetos/rodar_3d.gd").golpear(n as Barril3D, d)


## G2 de PLAN_COMBATE (22/11): ¿entra en el reparto de fichas de ataque (`CoordinadorEncuentro`)? Los goblins de cuerpo a cuerpo y los arqueros que se mueven; no el elemental,
## ni los canouros (sus propios turnos), ni los arqueros de puesto, ni las clases con IA propia (limo, gólem, chamán).
func _coordinable() -> bool:
	return not elemental and _cv2 == null and not fijo and get_script() == Combate3D and jugador != null and is_instance_valid(jugador)


var recolocaciones: int = 0                    ## G2: fotogramas que pasó recolocándose por no tener ficha (pruebas)
const RECOLOCA_ANGULO: float = 35.0            ## grados que adelanta su sitio alrededor de ella en cada momento (así la va rodeando)
const RECOLOCA_VEL: float = 0.55               ## × su velocidad de correr
const RADIO_PROTEGE_CHAMAN: float = 7.0        ## u: con un chamán vivo a esta distancia, se pone entre ella y él

## G2: sin ficha de ataque, NO se queda quieto. Con un chamán cerca se pone entre la jugadora y él (lo protege); si no, la rodea por su lado, al borde de su alcance (así no
## sale del rango y entra en cuanto le toque) o, si es arquero (`arquero_`), se mueve de lado a la misma distancia buscando otra línea.
func _recolocar(delta: float, arquero_: bool = false) -> void:
	_carga = 0.0
	var j: Vector3 = jugador.position
	var desde: Vector3 = position - j
	desde.y = 0.0
	if desde.length() < 0.05:
		desde = Vector3(1.0, 0.0, 0.0)
	var meta: Vector3
	var ch: Node3D = null if arquero_ else _chaman_cerca()
	if ch != null:
		var hacia_j: Vector3 = j - ch.position
		hacia_j.y = 0.0
		meta = ch.position + (hacia_j.normalized() if hacia_j.length() > 0.05 else desde.normalized()) * 1.3
	else:
		var lado: float = 1.0 if get_instance_id() % 2 == 0 else -1.0
		var r: float = desde.length() if arquero_ else _rango_ataque() * 1.1
		meta = j + desde.normalized().rotated(Vector3.UP, deg_to_rad(RECOLOCA_ANGULO) * lado) * r
	var hacia: Vector3 = meta - position
	hacia.y = 0.0
	var a_ella: Vector3 = j - position
	a_ella.y = 0.0
	if a_ella.length() > 0.05:
		mirada = a_ella.normalized()                # se mueve sin dejar de mirarla
	if hacia.length() < 0.15:
		moviendo = 0
		return
	recolocaciones += 1
	moviendo = 1
	_v_avance = v_base("run") * RECOLOCA_VEL * vel_mult()
	_mover_paso(hacia.normalized() * minf(_v_avance * delta, hacia.length()), false, true)


func _chaman_cerca() -> Node3D:
	if not is_inside_tree():
		return null
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n is Chaman3D and not (n as Combate3D).muerto and (n as Node3D).position.distance_to(position) <= RADIO_PROTEGE_CHAMAN:
			return n as Node3D
	return null


## G1: quita este enemigo de la escena del todo (vivo, muerto o a medio morir), con su modelo y su cuerpo. Lo usa el reinicio del encuentro.
func retirar() -> void:
	CoordinadorEncuentro.soltar(self)
	_quitar_aviso()
	muerto = true
	remove_from_group("combate3d")
	remove_from_group("goblins")
	if mundo != null:
		var lista: Variant = mundo.get("_goblins")
		if lista is Array:
			(lista as Array).erase(pj)
	var cuerpo_v: Variant = get("cuerpo")
	if cuerpo_v is Node and is_instance_valid(cuerpo_v):
		(cuerpo_v as Node).queue_free()
	if pj != null and is_instance_valid(pj):
		pj.queue_free()
	queue_free()


## G1: la jugadora reapareció y este enemigo (suelto, fuera de un encuentro) seguía vivo: deja de perseguirla, recupera la vida y vuelve a su sitio.
func olvidar_pelea() -> void:
	if muerto:
		return
	_cancelar_ataque()
	_quitar_aviso()
	_carga = 0.0
	health = vida_max
	objetivo = null
	estado = "vuelve"                             # (la barra sigue a `health` sola en cada fotograma)


## Crea el combate de `modelo` y lo cuelga del mundo.
static func equipar(modelo: Pj3D, p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D, c: Combate3D = null) -> Combate3D:
	if c == null:
		c = Combate3D.new()
	c.name = "Combate_" + modelo.id
	c.pj = modelo
	# A2: los enemigos usan un grafo de animación reducido (idle, andar, correr, atacar, lanzar, golpeado, muerto): lo que no está ahí no se reproduce.
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	c.mundo = p_mundo
	c.jugador = p_jugador
	c.lanz = p_lanz
	c.position = modelo.position
	c.casa = modelo.position
	c.altura = modelo.alto_modelo() * modelo.scale.y
	var def_nivel: Dictionary = debilidad_defecto_de(p_mundo)       # ANTES de add_child: lo que ajusten luego `_ready` o el tipo de enemigo (elemental, canouro) manda sobre el defecto
	c.debil = String(def_nivel.get("debil", ""))
	c.resiste = String(def_nivel.get("resiste", ""))
	p_mundo.add_child(c, true)
	return c


## 6/11 (bloque A2): la debilidad de goblin por defecto del nivel de `p_mundo` ({debil, resiste}; vacía si el nivel no tiene fila en `DEBILIDAD_GOBLIN_POR_NIVEL`).
static func debilidad_defecto_de(p_mundo: Node) -> Dictionary:
	if p_mundo == null:
		return {}
	var nivel: Variant = p_mundo.get("nivel")
	if nivel == null:
		return {}
	for clave in DEBILIDAD_GOBLIN_POR_NIVEL:
		if String(nivel).begins_with(String(clave)):
			return DEBILIDAD_GOBLIN_POR_NIVEL[clave]
	return {}


## 6/11 (bloque A2): fija la debilidad y la resistencia de ESTE enemigo (la pieza `vigia` con `debil=` / `resiste=`) y repinta lo que ya se dibujó con las anteriores: el rombo sobre la cabeza
## y el borde brillante del modelo. Sin repintar, el rombo seguía del color de la debilidad vieja (o blanco).
func fijar_debilidad(p_debil: String, p_resiste: String) -> void:
	debil = p_debil
	resiste = p_resiste
	if _marca_debil != null and is_instance_valid(_marca_debil):
		_marca_debil.modulate = COLORES.get(debil, Color.WHITE)
	if pj != null and is_instance_valid(pj):
		pj.set_rol_visual("enemigo", (COLORES.get(debil, Pj3D.RIM_ENEMIGO) as Color).lerp(Color.WHITE, 0.25))


## Crea un elemental de bosque en `pos` (un modelo nuevo + su combate). Lo usa la tecla F8 del Jugador3D y servirá a cualquier
## marcador del nivel que lo pida. Devuelve null si falta el modelo.
static func invocar_elemental(p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D, pos: Vector3) -> Combate3D:
	var modelo: Pj3D = p_mundo.call("_personaje", [ID_ELEMENTAL], pos)
	if modelo == null:
		return null
	var lista: Variant = p_mundo.get("_goblins")
	if lista is Array:
		(lista as Array).append(modelo)
	return equipar(modelo, p_mundo, p_jugador, p_lanz)


## 1/12: el elemental como JEFE (ElementalJefe: presentación, tres fases, charcas, muro de fuego). `epiteto` y `nombre` vacíos = los de serie. Con ElementalJefe.JEFE_ELEMENTAL = false sale normal.
static func invocar_elemental_jefe(p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D, pos: Vector3, epiteto: String = "", nombre: String = "") -> Combate3D:
	var c: Combate3D = invocar_elemental(p_mundo, p_jugador, p_lanz, pos)
	if c != null:
		c._jefe_elem = ElementalJefe.nuevo(c, epiteto, nombre)
	return c


## Crea un goblin asesino en `pos` (banco de pruebas: Alt+F11 en el Jugador3D; ningún nivel lo coloca todavía). Mismo comportamiento cuerpo a cuerpo que el guerrero.
## Si falta su modelo sale un goblin guerrero. Devuelve null si no hay ninguno de los dos.
static func invocar_asesino(p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D, pos: Vector3) -> Combate3D:
	var modelo: Pj3D = p_mundo.call("_personaje", ["goblin_asesino", "goblin_warrior_chibi"], pos)
	if modelo == null:
		return null
	var lista: Variant = p_mundo.get("_goblins")
	if lista is Array:
		(lista as Array).append(modelo)
	return equipar(modelo, p_mundo, p_jugador, p_lanz)


## 5/12: un loberno (emberheart.glb + MarchaCuadrupedo3D) en `pos`, con su salto (LobernoSalto). Lo usa la pieza `loberno` de los mapas (`escenas/puzle.gd`); los niveles hechos a mano lo siguen creando con `; marcador loberno`.
## Es un Combate3D normal: el vigía lo cuenta y el reintento (G1) lo recrea (`recrear`, clase «combate», id «loberno»). Devuelve null si falta su modelo.
static func invocar_loberno(p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D, pos: Vector3) -> Combate3D:
	var modelo: Pj3D = p_mundo.call("_personaje", ["loberno"], pos)
	if modelo == null:
		return null
	var lista: Variant = p_mundo.get("_goblins")
	if lista is Array:
		(lista as Array).append(modelo)
	return equipar(modelo, p_mundo, p_jugador, p_lanz)


func _ready() -> void:
	add_to_group("combate3d")
	add_to_group("goblins")
	collision_layer = Lanzador3D.CAPA_REACTIVO
	collision_mask = 0
	monitoring = false
	monitorable = true
	elemental = pj != null and pj.id == ID_ELEMENTAL
	if elemental and not inmune_estados.has("veneno"):
		inmune_estados.append("veneno")                 # no tiene carne que envenenar (ya lo ignoraba `golpe`)
	if elemental and not inmune_estados.has("raices"):
		inmune_estados.append("raices")                 # R3: es vegetal, las raíces de la naturaleza no lo sujetan
	es_goblin = pj != null and pj.id.begins_with("goblin")
	# 11/11 (docs/REVISION_OBJETOS_SINTESIS.md §4): los animales y cualquier enemigo con tabla propia en `botin_tablas.tsv` (loberno, canouro...) sueltan lo suyo,
	# no el colmillo de goblin. Solo si nadie ha fijado otra tabla antes (el chamán, el gólem y el elemental la ponen en su propio código).
	if pj != null and tabla_botin == "goblin" and not es_goblin and Botin.existe(pj.id):
		tabla_botin = pj.id
	if es_goblin:
		pj.ritmo = RITMO_GOBLIN
	if MarchaCuadrupedo3D.MARCHA_ANIMAL and pj != null and MarchaCuadrupedo3D.tiene_perfil(pj.id):
		_marcha = MarchaCuadrupedo3D.para(pj)
	if pj != null and pj.id == "loberno":     # 13/11 (elección de Pablo): ladrido y muerte propios
		snd_alerta = "loberno_ladrido"
		snd_muere = "loberno_muere"
		_salto = LobernoSalto.nuevo(self)     # 5/12 (Pablo): el loberno SALTA para cerrar distancia (agazapado con aviso rojo, vuelo, vendido al caer; LobernoSalto)
	if pj != null and pj.id == "canouro":
		_niebla = NieblaCanouro3D.poner(pj, altura)      # 5/11: niebla negra a ras de las patas (Pablo)
		_cv2 = CanouroV2.nuevo(self)                     # 6/11: stats propios, acecho en círculo, niebla con juego (Pablo)
	var forma := CapsuleShape3D.new()
	forma.radius = 0.7 * altura / ELEM_ALTO_REF if elemental else 0.32
	forma.height = maxf(altura, 0.7)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = Vector3(0, forma.height * 0.5, 0)
	add_child(cs)
	_col = cs
	health = vida_max
	arquero = pj != null and pj.id.begins_with("goblin_archer")
	if arquero:
		nombre = "Goblin arquero"
		masa = 0.9
	elif pj != null and pj.id.begins_with("goblin_asesino"):
		nombre = "Goblin asesino"
		masa = 0.8
		_sigilo = AsesinoSigilo.nuevo(self)             # 1/12: casi invisible; el fuego y el bulbo de luz lo revelan (Pablo)
	_vida_mostrada = 1.0
	_ultima_celda_ok()
	# Materiales del modelo (cada copia tiene los suyos) y su color de partida
	var lista: Variant = pj.get("_materiales")
	if lista is Array:
		for m in (lista as Array):
			if m is StandardMaterial3D:
				_materiales.append(m)
				_bases.append((m as StandardMaterial3D).albedo_color)
	_construir_barra()
	if elemental:
		_preparar_elemental()
	_aplicar_tinte(tinte)
	# V5: el borde brillante del enemigo es del color de su debilidad (el mismo rombo que lleva sobre la cabeza): se lee de un vistazo con qué pegarle.
	if pj != null:
		pj.set_rol_visual("enemigo", (COLORES.get(debil, Pj3D.RIM_ENEMIGO) as Color).lerp(Color.WHITE, 0.25))


## 6/11: ¿lo puede elegir la asistencia de apuntado (el `busca` de los proyectiles)? El canouro con niebla no: solo lo alcanza lo que llegue físicamente hasta él.
func apuntable() -> bool:
	if _sigilo != null and _sigilo.oculto():
		return false                                # 1/12: el asesino oculto no atrae la asistencia de apuntado
	return _cv2 == null or _cv2.apuntable()


func _ultima_celda_ok() -> void:
	ultima_pos = position


## =====================================================================================================
##  Contrato on_spell_hit, push y niveles
## =====================================================================================================

func nivel_altura() -> int:
	return 1


## El contrato con los reactivos sigue recibiendo un RuneData (HC3: no se toca); el enemigo lo convierte en el `Hechizo` del elemento (sin glifos), que es lo que lee `golpe`.
## `hechizo` (HC4): si el que golpea ya tiene su Hechizo (HechizoVivo), se usa ese y no se reconstruye desde el RuneData.
func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if rune_data == null:
		return
	var h: Hechizo = hechizo if hechizo != null else Hechizo.construir(rune_data, {})
	if h == null:
		return                                              # runa cinemática sin su Hechizo: no es un golpe del jugador
	# A5: único punto de consulta del escudo. Si está y el disparo viene de frente, lo recibe él y el goblin no se entera (por la espalda o el lado, pasa).
	if escudo != null and is_instance_valid(escudo) and escudo.para(direccion, h):
		return
	# B1 (22/11): la coraza de elemento cubre por todos los lados; si está entera, el golpe es suyo (lo rompe, la cambia o rebota).
	if coraza != null and is_instance_valid(coraza) and coraza.para(direccion, h):
		if objetivo == null and jugador != null and not muerto and _ve(RADIO_SOLTAR):
			objetivo = jugador
		return
	golpe(h, direccion)
	if escudo != null and is_instance_valid(escudo) and not muerto:
		escudo.cubrirse(direccion)  # 21/11 (Pablo: «que se gire a cubrirse»): le dieron por la espalda o el costado: se gira y pone el escudo de cara al golpe
	if objetivo == null and jugador != null and not muerto and _ve(RADIO_SOLTAR):
		objetivo = jugador          # un golpe te hace mirar a quien viene


## ¿Le cubre el escudo de lo que viaja en `direccion`, sin que el escudo lo «reciba»? Consulta pura (no cuenta bloqueo ni prende nada). La usa el daño por pulsos de
## una zona (`HechizoVivo.pulso_plasma`), que no pasa por `on_spell_hit`: lo que deja el impacto que el escudo paró (el campo de llamas) tampoco le llega al goblin.
func escudo_cubre(direccion: Vector3) -> bool:
	if coraza != null and is_instance_valid(coraza) and coraza.activa():
		return true                               # B1: la coraza entera cubre de todo lo que deja el impacto, venga de donde venga
	return escudo != null and is_instance_valid(escudo) and escudo.esta_activo() and escudo.es_de_frente(direccion)


## 28/10 · C1 (golpe cuerpo a cuerpo de la jugadora, `GolpeCuerpo`): daño plano `dano` (sin debilidades ni elementos) y un empujón FUERTE `fuerza` en `dir` por el `push` de siempre, así que si acaba en agua
## honda se hunde y da tinta por C2. Interrumpe el ataque que tuviera en curso. Con un escudo ACTIVO de frente (entero o ardiendo; `Escudo3D.esta_activo` ya excluye el quemado o roto) el golpe se para en él:
## sin daño y con `factor_escudo` del empuje; con el escudo quemado o roto, lo tumba como a cualquiera. Un enemigo con `empujable_golpe` false (el gólem, `Golem3D`) recibe el daño pero NO se mueve.
## Devuelve {escudo: bool, dano: float, v0: float}.
func recibir_golpe_cuerpo(dir: Vector3, dano: float, fuerza: float, factor_escudo: float = 0.5) -> Dictionary:
	var r: Dictionary = {"escudo": false, "dano": 0.0, "v0": 0.0, "roto": false}
	var d := Vector3(dir.x, 0.0, dir.z)
	if muerto or d.length() < 0.01:
		return r
	d = d.normalized()
	var parado: bool = escudo != null and is_instance_valid(escudo) and escudo.esta_activo() and escudo.es_de_frente(d)
	if parado:
		r["escudo"] = true
		escudo.bloqueos += 1
		escudo.bloqueado.emit(global_position + Vector3(0.0, altura * 0.5, 0.0))
		escudo.mostrar_bloqueo()
	elif escudo != null and is_instance_valid(escudo):
		escudo.cubrirse(d)          # 21/11: un golpe F por la espalda también lo hace girarse a cubrirse
	# Se interrumpe aunque no llegue a volar: el golpe le corta el ataque y la carga (como un hechizo con daño).
	_cancelar_ataque()
	_carga = 0.0
	interrupcion = maxf(interrupcion, INTERRUPCION_GOLPE)
	# B1 (6/11): el golpe F sobre un congelado lo ROMPE (daño ×X_ROTO, se acaba el hielo y el empujón de abajo lo tira). Con el escudo de frente no: el escudo para el golpe y el hielo aguanta.
	# 21/11 (triángulo de la demo): la costra de tierra cocida también se rompe con el golpe F.
	var roto: bool = (congelado > 0.0 or costra > 0.0) and not parado
	if roto:
		r["roto"] = true
		var era_costra := costra > 0.0
		congelado = 0.0
		costra = 0.0
		dano *= Dano.X_ROTO
		_mostrar_rotura(era_costra)
		_reaccionar(Mundo3D.R_ROTO)
	if empujable_golpe:
		var f: float = fuerza * (factor_escudo if parado else 1.0)
		r["v0"] = v0_de_empuje(f, true)
		push(d, f, true)
	if not parado and dano > 0.0:
		var cz: Dictionary = corteza_contra(d)           # ELEMENTAL V2: la corteza delantera también vale para el golpe F (por la espalda: DEF 0 y ×1,5)
		dano = Dano.tras_defensa(dano, float(cz["defensa"])) * float(cz["mult"])         # 29/10 (DANO_Y_TINTA): el golpe F también pasa por la defensa y su suelo (F = 5: goblin 2 → 3 · escudo 5 → 1)
		r["dano"] = dano
		_num_golpe = true
		_num_elemento = ""
		_num_debil = false
		receive_damage(dano)
		_num_golpe = false
		var hs: float = Sensacion3D.hitstop_de(dano, false)
		_hitstop_compartido(hs)
		if not muerto:
			_iniciar_hitstop(hs)
		_impacto_visual("", false, d)
	_k_golpe = 1.0
	iniciar_destello("", false)                          # golpe F: blanco corto, sin fase de color
	if objetivo == null and jugador != null and not muerto and _ve(RADIO_SOLTAR):
		objetivo = jugador                                  # un golpe te hace mirar a quien viene
	PlayLog.event("golpe_cuerpo_recibido", {"nombre": nombre, "dano": snappedf(float(r["dano"]), 0.1), "vida": snappedf(health, 0.1), "escudo": parado,
		"v0": snappedf(float(r["v0"]), 0.1)})
	return r


## `suelo` = es un golpe con daño: no recorre menos de EMPUJE_MIN_CASILLAS casillas (v0 mínima = casillas × tamaño × DECAIMIENTO, porque el
## empuje decae con lerp(…, 7·dt) y recorre v0 / 7). El suelo también se divide por `masa` (si no, el elemental pegaría igual que un goblin).
## Tarea P (31/10): `dano` y `debil` del golpe escalan el empuje (`v0_de_empuje`); viento/atracción llaman sin ellos (defaults).
func push(direccion: Vector3, fuerza: float, suelo: bool = false, dano: float = -1.0, debil: bool = false) -> void:
	var d := Vector3(direccion.x, 0.0, direccion.z)
	if d.length() < 0.01 or muerto:
		return
	if enraizado > 0.0:
		return                     # R3: las raíces lo agarran al suelo; ni se mueve ni cae (y no es un «empujado» que avisar)
	var v0: float = v0_de_empuje(fuerza, suelo, dano, debil)
	_k_golpe = clampf(v0 / Sensacion3D.V0_REF, 0.6, 1.6)
	_empuje += d.normalized() * v0
	_reaccionar(Mundo3D.R_EMPUJADO)                        # una vez por empujón (cada llamada a push), no por fotograma de desplazamiento
	if v0 >= EMPUJADO_V0_MIN:
		Sensacion3D.polvo(mundo, _pos_mundo(), Sensacion3D.POLVO_EMPUJE * _k_golpe)     # gamefeel lote 2: los pies levantan polvo al salir despedido
	_empezar_empujado(d, v0)


## 3/11/2026 · R4 (decisión de Pablo: «ᛏ + ᚷ eleva lo que haya dentro»): contrato `elevar`, hermano de `push`: un pilar que crece alza a este enemigo hasta `altura_u` (u sobre el suelo). Se alza SU DIBUJO (`_salto_y`, el
## mismo saltito visual del golpe de viento o tierra) y sigue en su casilla (sigue siendo golpeable); si el pilar deja de pedírselo (`ELEVAR_RETENCION_S`), baja suave.
const ELEVAR_RETENCION_S: float = 0.25

func elevar(altura_u: float, _dt: float = 0.0) -> void:
	if muerto:
		return
	if _tw_salto != null and _tw_salto.is_valid():
		_tw_salto.kill()
	_salto_y = maxf(altura_u, 0.0)
	_t_elev = ELEVAR_RETENCION_S


func _bajar_de_la_elevacion() -> void:
	if _tw_salto != null and _tw_salto.is_valid():
		_tw_salto.kill()
	_tw_salto = create_tween()
	_tw_salto.tween_property(self, "_salto_y", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## 28/10 · A2: la velocidad inicial (u/s) de un empujón de `fuerza`; `suelo` = es un golpe con daño (no recorre menos de EMPUJE_MIN_CASILLAS). Lo usan `push` y la previsión.
## Tarea P: × k_dano(dano, debil) / masa (ver K_EMPUJE_MIN…K_EMPUJE_DEBIL); el suelo también se divide por masa. `dano` < 0 (el defecto) = «sin escalar por daño» (k = 1): viento, atracción y el golpe F (empujón de fuerza, no de daño).
func v0_de_empuje(fuerza: float, suelo: bool = false, dano: float = -1.0, debil: bool = false) -> float:
	var m: float = maxf(masa, 0.05)
	var k: float = 1.0
	if dano >= 0.0:
		k = lerpf(K_EMPUJE_MIN, K_EMPUJE_MAX, clampf(dano / maxf(DANO_EMPUJE_MAX, 0.001), 0.0, 1.0)) * (K_EMPUJE_DEBIL if debil else 1.0)
	var v0: float = fuerza * MULT_EMPUJE * ESCALA_EMPUJE * k / m
	if suelo:
		v0 = maxf(v0, EMPUJE_MIN_CASILLAS * Terreno3D.casilla * DECAIMIENTO_EMPUJE / m)
	return v0


## 28/10 · A2: adónde llegaría este enemigo con los empujones `empujes` (Vector3 = dirección × v0, los que sumaría `push` a `_empuje`), SIN moverlo. Repite el bucle de `_ia`
## (`_mover_paso` con `empujado = true`, y el lerp de DECAIMIENTO_EMPUJE) con la misma `_puede_estar` (que mira desde la posición simulada), a pasos de `dt`. Si el cuerpo entra en
## agua honda, `_ajustar_al_suelo` lo hundiría en ese mismo fotograma: ahí se para y `hundira` es true. Devuelve {destino: Vector3, recorrido: float (u), hundira: bool, celda_agua}.
func prever_empuje(empujes: Array, dt: float = 1.0 / 60.0, desde: Vector3 = Vector3.INF) -> Dictionary:
	var e := Vector3.ZERO
	for v in empujes:
		e += v as Vector3
	var pos: Vector3 = position if desde == Vector3.INF else desde
	var res: Dictionary = {"destino": pos, "recorrido": 0.0, "hundira": false, "celda_agua": Vector2i(-9999, -9999)}
	var c_ini: Vector2i = Terreno3D.celda_de(pos)
	var recorrido: float = 0.0
	var n: int = 0
	var gente: Array = _gente_cerca(pos, e.length() / DECAIMIENTO_EMPUJE + 0.5)      # 21/12: quién puede estar en medio, una sola vez
	while e.length() > 0.1 and n < 600:
		n += 1
		var paso: Vector3 = e * dt
		var choque: Dictionary = _cuerpo_en_camino(pos, paso, e, gente) if not gente.is_empty() else {}      # 21/12: la misma regla que `_paso_empuje`: el choque con otro lo frena
		if not choque.is_empty():
			paso *= float(choque["u"])
			var contra: Combate3D = choque["otro"]
			var dc: Vector3 = choque["dir"]
			res["choca_con"] = contra
			e -= dc * (maxf(e.dot(dc), 0.0) if contra._plantado() else float(Choques.reparto(float(choque["v"]), masa, contra.masa)["pierde"]))
		for v in [paso, Vector3(paso.x, 0.0, 0.0), Vector3(0.0, 0.0, paso.z)]:
			var vv: Vector3 = v
			if vv.length() < 0.0001:
				continue
			var destino: Vector3 = pos + vv
			if _puede_estar_desde(pos, destino, true, false):
				pos.x = destino.x
				pos.z = destino.z
				recorrido += Vector2(vv.x, vv.z).length()
				break
		var c: Vector2i = Terreno3D.celda_de(pos)
		if c != c_ini and Terreno3D.es_agua(c) and _es_agua_honda(c):
			res["hundira"] = true                      # `_ajustar_al_suelo` lo hunde en el mismo fotograma en que pisa el agua honda
			res["celda_agua"] = c
			break
		e = e.lerp(Vector3.ZERO, clampf(DECAIMIENTO_EMPUJE * dt, 0.0, 1.0))
	res["destino"] = pos
	res["recorrido"] = recorrido
	return res


## 28/10 · A2: qué le pasaría a este enemigo si este hechizo le diera AHORA (misma regla que `on_spell_hit` → `golpe`), sin aplicar nada. `dir` = hacia dónde viaja el golpe;
## `empuje_previo` = empuje que `Lanzador3D._golpear` aplica ANTES del golpe (viento, atracción): {dir, fuerza} o {}. Devuelve:
##   cubierto   el escudo de frente lo para: entonces `escudo` lleva su reacción (`Escudo3D.reaccion_a`) y el goblin no recibe nada de lo demás (salvo el empuje previo, que no pasa por el escudo)
##   + todo lo de `decidir_golpe` (mult, dano, mojado/quemando/congelado nuevos, avisos…)
##   empujes    [{v0, dir}] los empujones que recibiría (el previo y el del golpe);  empuje  el resultado de `prever_empuje` con todos juntos ({} si no hay)
##   cae_al_agua  true si el empuje lo mete en agua honda
func prever_golpe(hechizo: Hechizo, dir: Vector3, empuje_previo: Dictionary = {}) -> Dictionary:
	var r: Dictionary = {"cubierto": false, "escudo": "", "muerto": muerto, "curado": false, "mult": 1.0, "dano": 0.0, "avisos": [], "empujes": [], "empuje": {}, "cae_al_agua": false,
		"aturde": false, "vapor": false, "arco": false}
	if muerto or hechizo == null:
		return r
	var empujes: Array = []
	var d := Vector3(dir.x, 0.0, dir.z)
	if not empuje_previo.is_empty():
		var dp: Vector3 = empuje_previo["dir"]
		var vp: float = v0_de_empuje(float(empuje_previo["fuerza"]), false)
		empujes.append({"v0": vp, "dir": dp.normalized()})
	if escudo != null and is_instance_valid(escudo) and escudo.cubre(dir, hechizo):
		r["cubierto"] = true
		r["escudo"] = escudo.reaccion_a(hechizo)
	elif coraza != null and is_instance_valid(coraza) and coraza.cubre(dir, hechizo):
		r["cubierto"] = true                      # B1: la previsión enseña lo que le hará a la coraza, no al enemigo
		r["coraza"] = coraza.reaccion_a(hechizo)
	else:
		_dir_decision = dir                           # ELEMENTAL V2: la corteza delantera necesita saber de dónde viene el golpe
		var dec: Dictionary = decidir_golpe(hechizo)
		_dir_decision = Vector3.ZERO
		for k in dec:
			r[k] = dec[k]
		if not bool(dec["curado"]) and d.length() > 0.01 and hechizo.fuerza_golpe > 0.0:
			empujes.append({"v0": v0_de_empuje(hechizo.fuerza_golpe, float(dec["dano"]) > 0.0, float(dec["dano"]), float(dec["mult"]) > 1.0), "dir": d.normalized()})
	r["empujes"] = empujes
	if not empujes.is_empty():
		var vs: Array = []
		for em in empujes:
			vs.append((em["dir"] as Vector3) * float(em["v0"]))
		r["empuje"] = prever_empuje(vs)
		r["cae_al_agua"] = bool((r["empuje"] as Dictionary)["hundira"])
	return r


## ¿Está volando o levantándose tras un empujón? (no anda ni ataca; el escudo va con el cuerpo)
func en_empujado() -> bool:
	return _fase_empuje != FASE_NINGUNA


func fase_empuje() -> int:
	return _fase_empuje


## Arranca el vuelo si el empujón es fuerte, el modelo trae los clips y no estaba ya en ello (los empujones seguidos del gas no lo reinician).
func _empezar_empujado(d: Vector3, v0: float) -> void:
	if not EMPUJADO_ACTIVO or elemental or muerto or _fase_empuje != FASE_NINGUNA or v0 < EMPUJADO_V0_MIN:
		return
	if pj == null or not is_instance_valid(pj) or not pj.tiene_empujado():
		return
	_fase_empuje = FASE_VOLANDO
	_t_fase_empuje = pj.duracion("empujado")
	_cancelar_ataque()
	_carga = 0.0
	_dir_previa = Vector3(sin(pj.rotation.y), 0.0, cos(pj.rotation.y))     # hacia dónde miraba: al levantarse vuelve a mirar ahí (mirada, y con ella el cono del escudo, no se toca)
	pj.mirar(-d, 1.0)             # el clip lo tira hacia atrás: de espaldas a donde va (de cara a quien lo empuja)
	anim_orden = ""
	pj.animacion_actual = ""      # que `jugar` no lo tome por «ya está puesto» si el último clip fue otro
	PlayLog.event("goblin_empujado", {"nombre": nombre, "v0": snappedf(v0, 0.1)})
	# Gamefeel lote 2: el polvo de la caída, hacia la mitad del clip de vuelo (cuando el cuerpo da en el suelo). Con hitstop o congelado el clip se para, el polvo no espera.
	if Sensacion3D.ACTIVA and is_inside_tree():
		var tw: Tween = create_tween()                 # un tween del nodo: si se libera antes, se va con él
		tw.tween_interval(maxf(_t_fase_empuje * 0.5, 0.05))
		tw.tween_callback(_polvo_caida)


## =====================================================================================================
##  Daño y efectos (la tabla de debilidades, heredada del 2D pero propia de este archivo)
## =====================================================================================================

func multiplicador(elemento: String) -> float:
	if _jefe_elem != null and elemento == "fuego":
		return ElementalJefe.RESISTENCIA_FUEGO
	if elemento == "":
		return 1.0
	if elemento == debil:
		return MULT_DEBIL
	if elemento == resiste or (resiste == "agua" and elemento == "hielo"):
		return MULT_RESISTE
	return 1.0


## Las reacciones de `REACCIONES` que ESTE enemigo tiene de verdad (leído de `golpe`, `_ia` y `_ajustar_al_suelo`, no supuesto):
##   · quemado, congelado, electrocutado, empujado y cae_al_agua: todos (el elemental también; pesa: masa 3,3, su empuje se divide por ella).
##   · mojado y aturdido: todos MENOS el elemental. El agua no lo moja: lo cura y lo agranda (`_agua_elemental`); y `golpe`/`_ia` ignoran el aturdimiento
##     de un elemental (pesa demasiado). Decisión de diseño anterior a A3, que se respeta y se declara aquí.
func reacciones_soportadas() -> PackedStringArray:
	var r := PackedStringArray()
	for nombre in REACCIONES:
		if elemental and (nombre == "mojado" or nombre == "aturdido"):
			continue
		r.append(nombre)
	return r


## 29/10 · PASO DE LOS GOBLINS (Pablo eligió «más pausado»): el AVANCE de un goblin es el que hace que su clip de andar o correr vaya a ×PASO_GOBLIN con su zancada medida: v = PASO_GOBLIN · zancada / duración del clip,
## por modelo y por clip (guerrero: andar ≈ 0,49 u/s, correr ≈ 1,25). `v_base("walk")` es lo que antes era VEL_PATRULLA y `v_base("run")` lo que era VEL_PERSEGUIR; los demás enemigos (elemental…) siguen con esas dos constantes.
## El ritmo (RITMO_GOBLIN) ya no entra en el avance: queda para el resto de los clips (idle, ataque, lanzar…).
func v_base(clip: String) -> float:
	if arquero and clip == "run":
		return v_base("walk") * ARQUERO_PASO_MAX     # 6/12 (Pablo): el arquero no corre; su «correr» es andar algo más deprisa
	if _marcha != null:
		return _marcha.v_base(clip)          # 4/11: animal con marcha propia (MarchaCuadrupedo3D.PERFILES)
	if es_goblin and pj != null and is_instance_valid(pj):
		var d: float = pj.duracion(clip)
		var z: float = zancada_goblin(clip)
		if d > 0.0 and z > 0.0:
			# 5/12: perseguir más deprisa (CARRERA_GOBLIN); el clip de correr se acelera lo mismo porque su velocidad sale de `_v_avance` (`_animar`). Ni el chamán ni el andar.
			var carrera: float = CARRERA_GOBLIN if clip == "run" and pj.id != "goblin_chaman" else 1.0
			return PASO_GOBLIN * z / d * carrera
	return VEL_PERSEGUIR if clip == "run" else VEL_PATRULLA


## u por ciclo medidos del clip `clip` ("walk" o "run") de este goblin (los del guerrero si el modelo no está en la tabla); 0 si no es goblin.
func zancada_goblin(clip: String) -> float:
	if not es_goblin or pj == null:
		return 0.0
	return float((ZANCADA_GOBLIN.get(pj.id, ZANCADA_GOBLIN["goblin_warrior_chibi"]) as Dictionary).get(clip, 0.0))


## Velocidad (u/s) por encima de la cual un goblin usa `run` aunque su estado sea «andando»: la media geométrica entre su andar y su correr (mojado persigue a 0,75 · v_correr y sigue con `run`).
func umbral_correr() -> float:
	return sqrt(v_base("walk") * v_base("run"))


## 28/10: el ritmo de este enemigo (RITMO_GOBLIN si es de la familia goblin; 1 el elemental, el limo, el gólem y el resto).
func ritmo() -> float:
	return RITMO_GOBLIN if es_goblin else 1.0


## ᛒ suelo (18/11): ¿puede patinar ahora? Pequeño o mediano (`masa` ≤ MASA_MAX_PATINA), vivo, sin patinar ya ni estar en su agarre posterior, y no preso (congelado, enraizado).
func puede_patinar() -> bool:
	return not muerto and masa <= MASA_MAX_PATINA and patina <= 0.0 and _t_patina_inmune <= 0.0 and congelado <= 0.0 and enraizado <= 0.0


## ᛒ suelo: lo hace patinar `T_PATINA` s hacia `dir` (plano; sin dirección, hacia su objetivo o hacia donde mira). Devuelve si patinó (false si es grande o ya patina).
func patinar(dir: Vector3 = Vector3.ZERO) -> bool:
	if not puede_patinar():
		return false
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.01 and objetivo != null and is_instance_valid(objetivo):
		d = Vector3(objetivo.position.x - position.x, 0.0, objetivo.position.z - position.z)
	if d.length() < 0.01:
		d = Vector3(mirada.x, 0.0, mirada.z)
	if d.length() < 0.01:
		d = Vector3(0.0, 0.0, 1.0)
	_dir_patina = d.normalized()
	patina = T_PATINA
	return true


func vel_mult() -> float:
	if congelado > 0.0 or enraizado > 0.0:
		return 0.0
	var m: float = 1.0
	if mojado > 0.0:
		m *= 0.75
	if lento > 0.0:
		m *= 0.6
	if Terreno3D.estados != null:
		m *= Terreno3D.estados.factor_velocidad(Terreno3D.celda_de(position),inmune_estados)
	return m


## 28/10 · A2 (previsión): la DECISIÓN del golpe, sin aplicar nada (ni estado, ni señales, ni texto). Es la única fuente de verdad: `golpe` aplica lo que devuelve esto y
## `prever_golpe` (la previsión del indicador) lo enseña. Devuelve:
##   curado     true = elemental con agua: lo cura y lo agranda (`_agua_elemental`), no recibe nada más
##   mult       R: debilidad ×1,5 / resistencia ×0,75 / 1        base  B·E·G·X (+ la suma de la reacción) ANTES de R y de la defensa (el rayo sobre mojado X = ×1,5; 6/11: el hielo sobre mojado también ×1,5, antes sumaba 15)
##   bruto      D = base × R, antes de la defensa        dano  D_final = máx(SUELO_DEF · D, D − defensa) (`Dano.aplicar`: el ÚNICO punto del cálculo)       defensa   la de este enemigo
##   mojado, quemando, congelado   cómo quedan esos contadores    lento   -1 = no cambia      interrumpe   -1 = no cambia (el viento la fija; el elemental no)
##   vapor      fuego sobre mojado       arco   el rayo sobre mojado salta al más cercano
##   avisos     las reacciones de `Mundo3D.REACCIONES` que saltarían, EN ORDEN (electrocutado, prendido, apagado_agua, secado, mojado, congelado)
##   aturde     true si el golpe lo aturde (no al elemental)        veneno  true si le deja veneno
##   ELEMENTAL V2: `defensa` es la efectiva de ESTE golpe (corteza delantera, `_dir_decision`; ᚦ perforar), `espalda` true = le da por detrás (DEF 0 y ×ELEM_ESPALDA_MULT sobre `dano`),
##   `regado` true = hielo sobre el elemental recién regado: lo congela ELEM_REGADO_CONGELA s (y `golpe` gasta la ventana)
##   R3: `enraizado` s que quedan sujeto (naturaleza; el calor lo pone a 0 y `raices_quemadas` true); magma = quema + `lento` MAGMA_LENTO_S y, sobre congelado, `congelado` 0 con aviso «derretido» y sin «roto»
func decidir_golpe(hechizo: Hechizo) -> Dictionary:
	var el: String = hechizo.elemento
	var x: float = 1.0               # X: la reacción (rayo sobre mojado)
	var suma_x: float = 0.0          # lo que SUMA la reacción (hielo sobre mojado)
	var corteza: Dictionary = corteza_contra(_dir_decision, hechizo.perfora > 0)
	var r: Dictionary = {"curado": false, "mult": multiplicador(el), "base": hechizo.dano, "bruto": 0.0, "defensa": float(corteza["defensa"]), "dano": 0.0,
		"mojado": mojado, "quemando": quemando, "congelado": congelado, "lento": -1.0, "interrumpe": -1.0,
		"vapor": false, "arco": false, "avisos": [], "aturde": hechizo.aturde > 0.0 and not elemental, "veneno": hechizo.veneno > 0.0 and not elemental,
		"espalda": bool(corteza["espalda"]), "regado": false,
		"roto": false, "llamarada": null, "cegado": 0.0, "alcance_arco": ARCO_ALCANCE,
		"enraizado": enraizado, "raices_quemadas": false,
		"costra": costra, "sofocado": false, "lento_mojado": false}
	# 30/10 (H6): la reacción sale de las PROPIEDADES del hechizo (`Materia`), no de su nombre; el nombre solo queda para la tabla de debilidades (`multiplicador`).
	# Los seis elementos no se solapan (calienta / enfría / riega / conduce / sopla / golpea), así que el orden de las ramas no cambia nada.
	var m: Dictionary = Materia.de(hechizo)
	var riega: bool = Materia.riega(m)
	var conduce: bool = Materia.conduce(m)
	if elemental and riega:
		r["curado"] = true
		return r
	# B1 (6/11): congelado + tierra, viento o rayo = ROTO (daño ×X_ROTO, se acaba el hielo). Un congelado mojado también: el remate manda sobre el ×1,5 del mojado (no se apilan).
	var roto: bool = congelado > 0.0 and (conduce or Materia.sopla(m) or Materia.golpea(m))
	# 21/11 (triángulo de la demo): la COSTRA (fuego sobre ralentizado) también se rompe, pero solo con tierra (el golpe F, en `recibir_golpe_cuerpo`).
	if costra > 0.0 and Materia.golpea(m):
		roto = true
	var naturaleza: bool = el == "naturaleza"
	var derrite: bool = false          # R3: magma sobre congelado
	if naturaleza:
		# R3: ni moja ni apaga (ver ENRAIZADO_S). Las raíces no agarran a quien ARDE (se queman al nacer: nada) ni a quien es inmune (elemental: vegetal; gólem: piedra).
		if quemando <= 0.0 and not inmune_a("raices"):
			r["enraizado"] = maxf(enraizado, ENRAIZADO_S * (2.0 if mojado > 0.0 else 1.0))
	elif Materia.calienta(m):
		if mojado > 0.0:
			r["mojado"] = 0.0
			r["vapor"] = true
		else:
			r["quemando"] = maxf(hechizo.quema, ELEMENTAL_QUEMA) if elemental else hechizo.quema       # el elemental queda ardiendo un poco más: «ignite»
		if enraizado > 0.0:
			r["enraizado"] = 0.0                    # R3: el calor quema las raíces y lo libera
			r["raices_quemadas"] = true
		if el != "magma" and lento > 0.0 and costra <= 0.0:
			r["costra"] = COSTRA_S                  # 21/11: la tierra que lo frena se cuece (el magma no: ya trae su propio `lento` y se cocería a sí mismo)
		if el == "magma":
			r["lento"] = MAGMA_LENTO_S              # R3: la lava pesa y pega: además de arder, lo frena como la tierra
			if congelado > 0.0:
				r["congelado"] = 0.0                # y derrite el hielo SIN romperlo (no hay golpe: `roto` es de tierra, viento y rayo)
				derrite = true
	elif riega:
		r["mojado"] = hechizo.moja
		r["quemando"] = 0.0
		if quemando > 0.0:
			r["cegado"] = CEGADO_S                    # B2: apaga y el vapor lo ciega (el aviso va tras «apagado_agua»)
	elif conduce:
		if roto:
			x = Dano.X_ROTO
			r["arco"] = true                          # metralla: el hielo roto sale despedido, pero a menos distancia que el arco del mojado
			r["alcance_arco"] = METRALLA_ALCANCE
		elif mojado > 0.0:
			x = Dano.X_RAYO_MOJADO
			r["arco"] = true
	elif Materia.enfria(m):
		r["congelado"] = hechizo.congela_mojado if mojado > 0.0 else hechizo.congela
		if elemental and ELEMENTAL_V2 and _t_regado > 0.0:
			r["congelado"] = maxf(float(r["congelado"]), ELEM_REGADO_CONGELA)       # ELEMENTAL V2: el agua lo ha dejado empapado de savia y agua: el hielo lo congela de verdad
			r["regado"] = true
		if mojado > 0.0:
			x = Dano.X_HIELO_MOJADO           # 6/11 (bloque A1): ×1,5 y no +15, que con el daño nuevo duplicaba una ligera (DANO_Y_TINTA §5)
		r["quemando"] = 0.0
	elif Materia.sopla(m):
		if not elemental:                 # pesa demasiado: el viento no le corta el ataque
			r["interrumpe"] = hechizo.interrumpe
		if roto:
			x = Dano.X_ROTO
		elif quemando > 0.0:
			var vecino: Combate3D = _vecino_llamarada()      # B2: LLAMARADA, el viento sobre quien arde lleva el fuego al vecino de delante
			if vecino != null:
				r["llamarada"] = vecino
				r["quemando"] = maxf(quemando, LLAMARADA_QUEMA_MIN)
	elif Materia.golpea(m):
		r["lento"] = hechizo.ralentiza
		if mojado > 0.0 and hechizo.ralentiza > 0.0:
			r["lento"] = hechizo.ralentiza * LENTO_MOJADO_MULT      # 21/11 EMPAPADO: el agua amplifica a la tierra
			r["lento_mojado"] = true
		if quemando > 0.0:
			r["quemando"] = 0.0                     # 21/11 SOFOCADO: la tierra apaga (el aviso «apagado_agua» sale abajo, como con el agua) y aturde
			r["sofocado"] = true
			if not elemental:
				r["aturde"] = true
		if roto:
			x = Dano.X_ROTO
	if roto:
		r["roto"] = true
		r["congelado"] = 0.0
		r["costra"] = 0.0
	var avisos: Array = r["avisos"]
	if conduce:
		avisos.append(Mundo3D.R_ELECTROCUTADO)                # cada descarga que le llega es una reacción (no hay estado que dure)
	if roto:
		avisos.append(Mundo3D.R_ROTO)
	if r["llamarada"] != null:
		avisos.append(Mundo3D.R_LLAMARADA)
	var ardia: bool = quemando > 0.0
	if float(r["quemando"]) > 0.0 and not ardia:
		avisos.append(Mundo3D.R_PRENDIDO)
	elif ardia and float(r["quemando"]) <= 0.0:
		avisos.append(Mundo3D.R_APAGADO_AGUA)                 # el agua, el hielo y (21/11) la tierra que lo sofoca lo apagan; el viento no
		if float(r["cegado"]) > 0.0:
			avisos.append(Mundo3D.R_CEGADO)
	var estaba_mojado: bool = mojado > 0.0
	if estaba_mojado and float(r["mojado"]) <= 0.0:
		avisos.append(Mundo3D.R_SECADO)                       # el fuego sobre mojado = vapor: lo seca
	elif not estaba_mojado and float(r["mojado"]) > 0.0:
		avisos.append(Mundo3D.R_MOJADO)
	if float(r["congelado"]) > 0.0 and not (congelado > 0.0):
		avisos.append(Mundo3D.R_CONGELADO)
	if derrite:
		avisos.append(Mundo3D.R_DERRETIDO)                    # R3: el magma lo derrite; `_efectos` ya no lo verá congelado, así que no lo avisa dos veces
	if float(r["enraizado"]) > 0.0 and not (enraizado > 0.0):
		avisos.append(Mundo3D.R_ENRAIZADO)
	# 29/10 (DANO_Y_TINTA): D = (B·E · G · X + suma) × R y después la defensa: UN solo punto de cálculo (`Dano`). `hechizo.dano` ya es B·E (con el pigmento); G = `hechizo.potencia`.
	r["base"] = hechizo.dano * hechizo.potencia * x + suma_x
	r["bruto"] = Dano.bruto(hechizo.dano, hechizo.potencia, x, float(r["mult"]), suma_x)
	r["dano"] = Dano.aplicar(hechizo.dano, hechizo.potencia, x, float(r["mult"]), float(corteza["defensa"]), suma_x) * float(corteza["mult"])
	if _jefe_elem != null and _jefe_elem.acierta_nucleo(hechizo, _dir_decision):
		if _jefe_elem.aspirando():
			r["corta_aliento"] = true
			r["dano"] = ElementalJefe.TOPE_CORTEZA
		else:
			r["dano"] = ceilf(vida_max * ElementalJefe.DANO_NUCLEO)
			r["mult"] = MULT_DEBIL
			r["nucleo"] = true
	elif _jefe_elem != null and el == "fuego" and float(r["bruto"]) > 0.0:
		r["dano"] = clampf(float(r["dano"]), 1.0, ElementalJefe.TOPE_CORTEZA)
	return r


## ELEMENTAL V2 · CORTEZA DELANTERA. Qué DEF y qué multiplicador tiene este enemigo contra un golpe que VIAJA en `dir` (de quien golpea hacia él); `perfora` = el hechizo lleva ᚦ.
## Solo el elemental con ELEMENTAL_V2 cambia algo: de frente (el ángulo entre su `mirada` y la dirección HACIA quien golpea es < 90°) tiene su DEF; por la espalda DEF 0 y ×ELEM_ESPALDA_MULT; con
## ᚦ perforar ignora la DEF desde cualquier lado (por la espalda, además, el ×). Sin dirección fiable (cero, o él sin mirada) cuenta como de frente. Devuelve {defensa, mult, espalda}.
func corteza_contra(dir: Vector3, perfora: bool = false) -> Dictionary:
	var r: Dictionary = {"defensa": defensa, "mult": 1.0, "espalda": false}
	if not (elemental and ELEMENTAL_V2):
		return r
	var d := Vector3(dir.x, 0.0, dir.z)
	var f := Vector3(mirada.x, 0.0, mirada.z)
	if d.length() > 0.01 and f.length() > 0.01 and f.normalized().dot(-d.normalized()) <= 0.0:
		r["defensa"] = 0.0
		r["mult"] = ELEM_ESPALDA_MULT
		r["espalda"] = true
	elif perfora:
		r["defensa"] = 0.0
	return r


## HC3 (18/10): el golpe lee del `Hechizo` (daño, fuerza, quema, moja, congela, aturde, ralentiza, interrumpe), ya no de tablas escritas aquí. Lo que SE QUEDA aquí son las reglas
## de interacción que dependen del estado del ENEMIGO (vapor si está mojado y recibe fuego, el rayo ×1,5 y el arco si está mojado, el hielo más largo si está mojado,
## el elemental curado por el agua y que arde más): son del que recibe, no del hechizo. A2: esas reglas viven en `decidir_golpe`; esto las APLICA.
func golpe(hechizo: Hechizo, direccion: Vector3) -> void:
	if muerto or hechizo == null:
		return
	if _cv2 != null:
		_cv2.al_golpe(hechizo)                      # 6/11: el fuego disipa la niebla del canouro (este mismo golpe ya lo encuentra expuesto)
	if _sigilo != null:
		_sigilo.al_golpe(hechizo)                   # 1/12: el fuego revela al asesino; otro golpe, un momento
	var el: String = hechizo.elemento
	_dir_decision = direccion                             # ELEMENTAL V2: de dónde viene (corteza delantera)
	var dec: Dictionary = decidir_golpe(hechizo)
	_dir_decision = Vector3.ZERO
	var estaba_mojado: bool = mojado > 0.0
	if bool(dec["curado"]):
		_agua_elemental()                # lo cura y lo agranda UNA vez; ni mojado ni barrera de agua que lo proteja
		return
	var base: float = float(dec["base"])
	var mult: float = float(dec["mult"])

	mojado = float(dec["mojado"])
	if mojado > 0.0 and hechizo.moja > 0.0:
		lavar_veneno()                         # 2/12/2026: el agua lava el veneno (también en el mismo golpe: el veneno nuevo, si lo trae, se aplica después)
	quemando = float(dec["quemando"])
	if arde_siempre and quemando <= 0.0:
		arde_siempre = false                      # 8/12: lo que lo apaga (agua, hielo, tierra) lo apaga para siempre
	congelado = float(dec["congelado"])
	if float(dec["costra"]) > 0.0 and costra <= 0.0:
		texto_grande("¡Costra!", COLOR_COSTRA)
	var era_costra := costra > 0.0
	costra = float(dec["costra"])
	if bool(dec["sofocado"]):
		texto_grande("¡Sofocado!", COLOR_SOFOCADO)
	if bool(dec["lento_mojado"]):
		texto("Empapado: muy lento", Color(0.55, 0.7, 0.85), 0.55)
	if float(dec["cegado"]) > 0.0:
		cegado = maxf(cegado, float(dec["cegado"]))
	if float(dec["enraizado"]) > enraizado:
		Sensacion3D.reaccion_grande(self, "", COLOR_ENRAIZADO, position)
	elif bool(dec["raices_quemadas"]):
		FeedbackReaccion3D.carbonizar(_raices_pies)
		_raices_pies = null
		FeedbackReaccion3D.rafaga(self, FeedbackReaccion3D.Rastro.ASCUAS)
	enraizado = float(dec["enraizado"])
	if float(dec["lento"]) >= 0.0:
		lento = float(dec["lento"])
	if float(dec["interrumpe"]) >= 0.0:
		interrupcion = float(dec["interrumpe"])
		_carga = 0.0
	if bool(dec["vapor"]):
		FeedbackReaccion3D.vapor_caliente(self, altura)
		Sensacion3D.reaccion_grande(self, "", Color.WHITE, position)
		if Terreno3D.estados != null and is_inside_tree():
			Terreno3D.estados.mantener(Terreno3D.celda_de(position), EstadosSuelo3D.VAPOR)      # 21/11: la nube que deja en su casilla corta la vista (`_ve`)
	if bool(dec["roto"]):
		_mostrar_rotura(era_costra)
	var vecino_llama: Variant = dec.get("llamarada", null)
	if vecino_llama != null and is_instance_valid(vecino_llama):
		# El salto visual de fuego se reserva para el futuro glifo Propagar. El viento conserva el contagio.
		Sensacion3D.reaccion_grande(self, "", COLOR_LLAMARADA, position)
		(vecino_llama as Combate3D).prender_por_contacto(float(dec["quemando"]))      # la misma quemadura que lleva (refrescada a LLAMARADA_QUEMA_MIN como mínimo)
	if bool(dec["arco"]):
		Sensacion3D.reaccion_grande(self, "", COLORES["rayo"], position)
		_arco_cercano(base * 0.5, float(dec["alcance_arco"]))
	elif el == "hielo" and (estaba_mojado or bool(dec["regado"])) and congelado > 0.0:
		texto_grande("¡Congelado!", COLORES.get("hielo", Color(0.6, 0.9, 1.0)))
	if bool(dec["regado"]):
		_t_regado = 0.0                                   # ELEMENTAL V2: la ventana del agua se gasta al congelarlo
	if bool(dec["espalda"]):
		texto("¡Por la espalda!", Color(1.0, 0.8, 0.45), 0.55)
	for aviso in dec["avisos"]:
		_reaccionar(String(aviso))       # A4: una vez por golpe, nunca por fotograma

	var dano: float = float(dec["dano"])
	if elemental and el == "fuego" and _potenciado:
		_encoger()                             # el fuego le quita lo que le dio el agua
	if dec.get("corta_aliento", false):
		_jefe_elem.interrumpir_aliento()
	elif dec.get("nucleo", false):
		_jefe_elem.herir_nucleo()
		texto_grande("¡Núcleo!", COLOR_LLAMARADA)
		Sensacion3D.ping_debil(self)
	elif _jefe_elem != null and el == "fuego":
		if _jefe_elem.estado == ElementalJefe.Modo.BEBIENDO and hechizo.proyectil and int(hechizo.glifos.get("flecha", 0)) > 0:
			_jefe_elem.cortar_bebida()
		elif _jefe_elem._cd_texto <= 0.0:
			_jefe_elem._cd_texto = 1.5
			texto("¡Quema las raíces!" if not _jefe_elem.de_rodillas() else "Corteza", Color(0.91, 0.76, 0.46), 0.35)
		Sensacion3D.golpe_sordo(self)
	elif mult > 1.0:
		FeedbackReaccion3D.impacto(self, FeedbackReaccion3D.Impacto.DEBIL, altura)
		Sensacion3D.ping_debil(self)                  # tarea D: el ping (y el flash de pantalla de un fotograma, con veda)
	elif mult < 1.0 and base > 0.0:
		FeedbackReaccion3D.resistir(self, altura, direccion)
		Sensacion3D.golpe_sordo(self)                 # tarea D: el golpe grave y apagado de lo que resiste

	if bool(dec["veneno"]):           # el veneno no hace nada a un elemental (no tiene carne); se queda el más largo / fuerte
		envenenado = maxf(envenenado, hechizo.veneno)
		_dps_veneno = maxf(_dps_veneno, hechizo.veneno_dps)
	var d := Vector3(direccion.x, 0.0, direccion.z)
	if d.length() > 0.01 and hechizo.fuerza_golpe > 0.0:      # el empuje del viento (y la atracción) lo da Lanzador3D por push(): su fuerza_golpe es 0
		push(d, hechizo.fuerza_golpe, dano > 0.0, dano, mult > 1.0)
	elif bool(dec["roto"]) and d.length() > 0.01 and el != "viento":
		push(d, ROTO_EMPUJE, true)                # B1: cae aunque el golpe no empuje (el viento ya empujó por `Lanzador3D._golpear`)
	if bool(dec["aturde"]):
		_aturdir(maxf(hechizo.aturde, SOFOCADO_ATURDE_S if bool(dec["sofocado"]) else 0.0))
		_aturdido_por_rayo = el == "rayo"
	if dano > 0.0:
		_num_golpe = true
		_num_elemento = el
		_num_debil = mult > 1.0
		receive_damage(dano)
		if dec.get("nucleo", false) and not muerto:
			_jefe_elem._ocultar_nucleo()
		_num_golpe = false
		var hs: float = Sensacion3D.hitstop_de(dano, mult > 1.0)
		_hitstop_compartido(hs)
		if not muerto:
			interrupcion = maxf(interrupcion, INTERRUPCION_GOLPE)
			_iniciar_hitstop(hs)
	iniciar_destello(el, mult > 1.0)
	if not muerto:
		_reaccion_visual(el)
	_impacto_visual(el, mult > 1.0, d)
	PlayLog.event("golpe_goblin", {"elemento": el, "dano": snappedf(dano, 0.1), "vida": snappedf(health, 0.1),
		"mult": mult})


## A4: avisa de una reacción con nombre (catálogo de Mundo3D.REACCIONES) en el centro del cuerpo. Qué se ve y suena lo decide el Pipeline.
func _reaccionar(nombre: String, punto: Variant = null) -> void:
	var p: Vector3 = (punto as Vector3) if punto != null else _pos_mundo() + Vector3(0.0, altura * 0.5, 0.0)
	Mundo3D.avisar_reaccion(nombre, p, self)


## El aviso R_ROTO lo emite cada vía de daño una sola vez.
func _mostrar_rotura(era_costra: bool) -> void:
	var tipo := FeedbackReaccion3D.Impacto.COSTRA if era_costra else FeedbackReaccion3D.Impacto.HIELO
	FeedbackReaccion3D.impacto(self, tipo, altura)
	Sensacion3D.reaccion_grande(self, "", COLOR_ROTO, position + Vector3.UP * altura)


## B2: el vecino más cercano que prendería una LLAMARADA del viento de `_dir_decision` (cono de ±LLAMARADA_SEMIANGULO°, a ≤ LLAMARADA_ALCANCE u), o null. Decisión pura:
## no prende nada (lo hace `golpe`), así que la previsión puede preguntarla. Salta a quien ya arde o no puede prender (mojado, congelado): no aportaría nada.
func _vecino_llamarada() -> Combate3D:
	var d := Vector3(_dir_decision.x, 0.0, _dir_decision.z)
	if d.length() < 0.01 or not is_inside_tree():
		return null
	d = d.normalized()
	var cos_min: float = cos(deg_to_rad(LLAMARADA_SEMIANGULO))
	var mejor: Combate3D = null
	var dmin: float = LLAMARADA_ALCANCE + 0.0001
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n == self or not is_instance_valid(n) or not (n is Combate3D):
			continue
		var c: Combate3D = n as Combate3D
		if c.muerto or c.esta_ardiendo() or not c.puede_prender():
			continue
		var v: Vector3 = c.position - position
		v.y = 0.0
		var dist: float = v.length()
		if dist < 0.01 or dist >= dmin or v.normalized().dot(d) < cos_min:
			continue
		dmin = dist
		mejor = c
	return mejor


func _aturdir(segundos: float) -> void:
	_aturdido_por_rayo = false
	if stun_timer <= 0.0:
		_reaccionar(Mundo3D.R_ATURDIDO)                    # solo al empezar: volver a aturdir a uno ya aturdido no es un cambio
	stun_timer = segundos
	_carga = 0.0


## Fase 3 del pulso (C4): el frente de un pulso que corre por una veta con `aturde` deja sin sentido a quien la pisa (lo llama `Pulso3D._aturdir_en`). Sin daño.
func aturdir_pulso(segundos: float) -> void:
	if muerto:
		return
	_aturdir(segundos)


func _arco_cercano(dano: float, alcance: float = ARCO_ALCANCE) -> void:
	var mejor: Combate3D = null
	var dmin: float = alcance
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n == self or not is_instance_valid(n) or (n as Combate3D).muerto:
			continue
		var dd: float = position.distance_to((n as Node3D).position)
		if dd < dmin:
			dmin = dd
			mejor = n as Combate3D
	if mejor != null:
		FeedbackReaccion3D.salto(self, mejor, false)
		mejor.receive_damage(dano)


func receive_damage(cantidad: float, _desde_nivel: int = 0) -> void:
	var continuo: bool = _dano_continuo          # 5/12: lo pone el tic de quemadura/veneno/pulso de zona (las subclases sobrescriben receive_damage con 2 parámetros: no se añade un tercero)
	if health <= 0.0:
		return
	if _cv2 != null:
		cantidad *= _cv2.mult_dano()                # 6/11: canouro con niebla ×0,5 · expuesto (sin niebla) ×1,5
	if escudo_natural != null and is_instance_valid(escudo_natural) and escudo_natural.activo():
		cantidad = escudo_natural.absorber(cantidad, _num_elemento)     # E2: el escudo de naturaleza se come el daño (el fuego lo quema)
		if cantidad <= 0.0:
			return
	Estadisticas.dano_hecho(minf(cantidad, health))     # A3: el daño que de verdad quita (no pasa de la vida que quedaba)
	if _num_golpe and not continuo and is_instance_valid(pj) and pj.id in Pj3D.SUMICIOS:
		var dir := position - jugador.position if is_instance_valid(jugador) else Vector3.RIGHT
		var punto := contacto_haz if contacto_haz != Vector3.INF else global_position + Vector3.UP * 0.48
		_trazo_impacto(self, punto, dir, _num_elemento, minf(cantidad, health) / maxf(vida_max, 1.0))
	health -= cantidad
	_barra_t = TIEMPO_BARRA
	if not _num_golpe:
		iniciar_destello(_num_elemento, false, true)     # daño continuo: tinte del elemento; los golpes ponen el suyo después (golpe, recibir_golpe_cuerpo)
	_barra_destello = DESTELLO_BARRA
	_perdida_espera = RETARDO_PERDIDA
	_numero(cantidad)
	if health > 0.0 and not elemental:      # el elemental no tiene clip `hit`. 17/10: también aturdido (antes se saltaba y el rayo no se notaba)
		if not continuo:
			anim_orden = "hit"
			interrupcion = maxf(interrupcion, INTERRUPCION_DANO)
		else:
			# 5/12: un tic de quemadura/veneno/pulso no corta la carga ni el aviso ni el ataque (INTERRUPCION_CONTINUO = 0); el clip `hit` solo si no está atacando
			interrupcion = maxf(interrupcion, INTERRUPCION_CONTINUO)
			if _ataque <= 0.0 and _carga <= 0.0 and not _golpe_pendiente and not _aviso_carga:
				anim_orden = "hit"
	if health <= 0.0:
		_morir()


## Gamefeel (28/10): el número de daño. Golpe: con «pop», del color de su elemento y más grande (con «!») si es su debilidad. Continuo: se suma al anterior si llega dentro de
## VENTANA_SUMA_MS (la quemadura de 3 s sale como un número que va subiendo, no como seis).
func _numero(cantidad: float) -> void:
	var p: Vector3 = position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0)
	if _num_golpe:
		var col: Color = Color(1, 0.95, 0.85)
		if _num_elemento != "" and COLORES.has(_num_elemento):
			col = (COLORES[_num_elemento] as Color).lerp(Color.WHITE, 0.3)
		flotante(mundo, p, str(int(round(cantidad))) + ("!" if _num_debil else ""), col, 1.45 if _num_debil else 1.0)
		return
	var ahora: int = Time.get_ticks_msec()
	if _num_continuo != null and is_instance_valid(_num_continuo) and ahora - _t_suma_ms < VENTANA_SUMA_MS:
		_suma_continua += cantidad
		_num_continuo.queue_free()
	else:
		_suma_continua = cantidad
	_t_suma_ms = ahora
	var col_c: Color = Color(0.85, 0.85, 0.85)
	if _num_elemento == "fuego":
		col_c = COLORES["fuego"]
	elif _num_elemento == "veneno":
		col_c = Color(0.55, 0.9, 0.35)
	_num_continuo = flotante(mundo, p, str(int(round(_suma_continua))), col_c, 0.8)
	_num_elemento = ""


## Gamefeel: la jugadora también se congela un instante cuando su golpe conecta (una fracción del hitstop del enemigo).
func _hitstop_compartido(hs: float) -> void:
	if Sensacion3D.ACTIVA and jugador != null and is_instance_valid(jugador) and jugador.has_method("hitstop"):
		jugador.hitstop(hs * Sensacion3D.HITSTOP_COMPARTIDO)


func texto(txt: String, color: Color, extra_alto: float = 0.0) -> void:
	Combate3D.flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA + extra_alto, 0), txt, color)


## Gamefeel lote 2: el polvo de la caída del vuelo del empujón (no si se hundió: ahí salpica el agua).
func _polvo_caida() -> void:
	if not se_hundio:
		Sensacion3D.polvo(mundo, _pos_mundo(), Sensacion3D.POLVO_CAIDA)


## Gamefeel lote 2: una REACCIÓN GRANDE (vapor, descarga, congelado sobre mojado, hundido…): rótulo grande, hitstop del mundo, temblor y su sonido
## (`Sensacion3D.reaccion_grande`). Con la sensación apagada, el texto pequeño de siempre.
func texto_grande(txt: String, color: Color, extra_alto: float = 0.0) -> void:
	var p: Vector3 = position + Vector3(0, altura + ALTO_BARRA_EXTRA + extra_alto + 0.15, 0)
	if not Sensacion3D.reaccion_grande(self, txt, color, p):
		texto(txt, color, extra_alto)


## Número o aviso que sube y se desvanece. Estático: lo usan también Jugador3D y Lanzador3D. Gamefeel (28/10): nace grande y encoge con rebote («pop») hasta `escala`;
## devuelve el Label3D (para sumarle daño continuo) o null.
static func flotante(en: Node, pos: Vector3, txt: String, color: Color, escala: float = 1.0) -> Label3D:
	if en == null or not en.is_inside_tree():
		return null
	var l := Label3D.new()
	l.text = txt
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.pixel_size = 0.0045
	l.font_size = 44
	l.outline_size = 10
	l.modulate = color
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.position = pos + Vector3(randf_range(-0.15, 0.15), 0, 0)
	en.add_child(l)
	var tw: Tween = l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", pos.y + 0.7, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.35)
	l.scale = Vector3.ONE * escala * 1.7
	tw.tween_property(l, "scale", Vector3.ONE * escala, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(l.queue_free)
	return l


## =====================================================================================================
##  Fotograma: efectos, IA, movimiento y animación
## =====================================================================================================

func _physics_process(delta: float) -> void:
	if muerto or pj == null or not is_instance_valid(pj):
		return
	if DORMIR_LEJANOS and _dormido_lejos(delta):
		return
	if _t_elev > 0.0:
		_t_elev -= delta
		if _t_elev <= 0.0:
			_bajar_de_la_elevacion()
	if _hitstop > 0.0:
		# Pausa de impacto de ESTE enemigo: no avanzan ni su IA, ni su animación (velocidad 0 desde _iniciar_hitstop), ni su empuje (va
		# dentro de _ia). Sí corren el destello y el dibujo, que son justo lo que hace que el golpe se vea.
		_hitstop -= delta
		_destello = maxf(0.0, _destello - delta)
		pj.position = position + Vector3(0.0, _salto_y, 0.0) + respingo
		_dibujar_estado(delta)
		if _hitstop <= 0.0:
			_fin_hitstop()
		return
	_efectos(delta)
	if _cv2 != null:
		_cv2.tick(delta)                            # 6/11: los relojes de la niebla del canouro
	if _sigilo != null:
		_sigilo.tick(delta)                         # 1/12: el asesino aparece a la luz y se desvanece en la sombra
	if _salto != null:
		_salto.tick(delta)                          # 5/12: el enfriamiento del salto del loberno
	if _jefe_elem != null:
		_jefe_elem.tick(delta)                      # 1/12: el elemental jefe (fases, charcas, muro de fuego; ElementalJefe)
	_ia(delta)
	if _jefe_elem != null:
		_jefe_elem.post_ia(delta)                   # 2/12 (Pablo): el jefe remata el paso si la IA no anduvo este fotograma (inercia; ElementalJefe)
	if _aviso_carga and _carga <= 0.0:
		_quitar_aviso()                             # A1: la carga se cortó sin atacar (se alejó, le pegaron, lo perdió de vista): el aviso no avisa de nada
	if _carga <= 0.0 and not _golpe_pendiente and CoordinadorEncuentro.tiene(self):
		CoordinadorEncuentro.soltar(self)           # G2: ya no carga ni tiene un golpe en camino: la ficha pasa a otro
	if _marcha != null:
		_actualizar_marcha(delta)
	_ajustar_al_suelo(delta)
	if muerto:
		# `_ajustar_al_suelo` puede haberlo ahogado (`_hundirse` → `_morir(true)`, que ya pidió el clip `drown`): seguir con `_animar` pediría `idle`
		# y lo pisaría, y `pj.position` pelearía con el tween que lo hunde. Muerto, esta pasada se acaba aquí.
		return
	# La IA pide un paso completo, pero una pared puede detenerlo o dejar pasar solo un eje.
	# Usar el recorrido aceptado para la animación, sin alterar la ruta ni el empuje.
	if moviendo > 0 and pj.id in Pj3D.SUMICIOS and _fase_empuje == FASE_NINGUNA:
		if tick_marcha != Engine.get_physics_frames():
			moviendo = 0
		else:
			_v_avance = velocidad_marcha.length()
	_dt_anim = delta
	_animar()
	_sonar_pasos()
	pj.position = position + Vector3(0.0, _salto_y, 0.0) + respingo
	_dibujar_estado(delta)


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

func _dormido_lejos(delta: float) -> bool:
	_t_dormir -= delta
	if _t_dormir > 0.0 and (not dormido or _sigue_tranquilo()):
		return dormido
	_t_dormir = T_MIRAR_DORMIR * randf_range(0.8, 1.2)     # repartidos: no miran todos en el mismo fotograma
	if dormido:
		_reaccion_suelo()                          # el suelo bajo sus pies sigue contando (puede aturdirlo o quemarlo: eso lo despierta abajo)
	var toca: bool = _sigue_tranquilo() and jugador != null and is_instance_valid(jugador) and _dist(jugador.position) > DIST_DORMIR and not _cerca_de_camara()
	if toca != dormido:
		_poner_dormido(toca)
	return dormido


## Nada en marcha: patrulla sin objetivo ni estados, golpes, ataques o empujes a medias. Lo raro (jefes, IA de encargo) no duerme nunca.
func _sigue_tranquilo() -> bool:
	return estado == "patrulla" and objetivo == null and _jefe_elem == null and not ia_propia.is_valid() and not saliendo and plantado <= 0.0 \
		and cebo_t <= 0.0 and _empuje.length() <= 0.1 and _fase_empuje == FASE_NINGUNA and quemando <= 0.0 and congelado <= 0.0 and envenenado <= 0.0 \
		and mojado <= 0.0 and patina <= 0.0 and enraizado <= 0.0 and costra <= 0.0 and lento <= 0.0 and stun_timer <= 0.0 and interrupcion <= 0.0 and _hitstop <= 0.0 and _ataque <= 0.0 \
		and _carga <= 0.0 and not _golpe_pendiente and _t_elev <= 0.0 and (_salto == null or not _salto.activo()) and not arde_siempre


func _cerca_de_camara() -> bool:
	if not is_inside_tree():
		return true
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return true
	var p: Vector3 = global_position + Vector3(0.0, altura * 0.5, 0.0)
	if cam.is_position_behind(p):
		return false
	var tam: Vector2 = get_viewport().get_visible_rect().size
	var s: Vector2 = cam.unproject_position(p)
	var m: Vector2 = tam * MARGEN_CAMARA_DORMIR
	return s.x >= -m.x and s.y >= -m.y and s.x <= tam.x + m.x and s.y <= tam.y + m.y


func _poner_dormido(si: bool) -> void:
	dormido = si
	if pj == null or not is_instance_valid(pj):
		return
	if si:
		_modo_pj_despierto = pj.process_mode
		pj.process_mode = Node.PROCESS_MODE_DISABLED     # la animación se queda en su pose (está fuera de cámara)
	else:
		pj.process_mode = _modo_pj_despierto as Node.ProcessMode
		_t_dormir = T_MIRAR_DORMIR


## 2/11 (tarea R): las pisadas del enemigo. No hay evento de apoyo en los clips, así que suenan POR DISTANCIA recorrida (cada `zancada_sonido` u, que es una pisada de las del clip `walk`).
## Solo cuenta el movimiento propio: un empujón (`_empuje`), un salto de más de ZANCADA_TELEPORTE en un fotograma o ir en el aire no suenan.
func _sonar_pasos() -> void:
	if snd_paso == "":
		return
	var pos: Vector3 = Vector3(position.x, 0.0, position.z)
	if _paso_prev.x == INF:
		_paso_prev = pos
		return
	var d: float = pos.distance_to(_paso_prev)
	_paso_prev = pos
	if d > ZANCADA_TELEPORTE or _empuje.length() > 0.3 or _salto_y > 0.05:
		return
	_paso_acc += d
	if _paso_acc >= zancada_sonido:
		_paso_acc = fmod(_paso_acc, zancada_sonido)
		if _jefe_elem == null or not _jefe_elem.al_pisada():       # 2/12 (Pablo): la pisada del jefe pesa (más grave, temblor y polvo; ElementalJefe)
			Sfx3D.play(self, snd_paso)


## Congela a este enemigo `t` s (si ya estaba congelado más rato, no se acorta). La animación se para con velocidad 0.
func _iniciar_hitstop(t: float) -> void:
	if t <= 0.0 or t <= _hitstop:
		return
	_hitstop = t
	if pj != null and is_instance_valid(pj):
		pj.set_velocidad_animacion(0.0)


## Devuelve la velocidad de animación que tocaba (congelado = 0; atacando = la del ataque; si no, 1). Si hay un `hit` pendiente, _animar lo pondrá a 1.
func _fin_hitstop() -> void:
	_hitstop = 0.0
	if pj == null or not is_instance_valid(pj):
		return
	var v: float = 1.0
	if congelado > 0.0:
		v = 0.0
	elif _ataque > 0.0:
		v = _ataque_vel
	pj.set_velocidad_animacion(v)


## Aplastamiento (no al elemental: su tamaño lo lleva el tween del agua con `set_alto`, que pisaría el factor) y salto visual del viento y la tierra.
func _reaccion_visual(el: String) -> void:
	# La pausa del impacto inmoviliza al enemigo. Al terminar, conservar la
	# altura del salto interrumpido y aterrizar mientras retrocede.
	var caida := false
	if contacto_haz != Vector3.INF and _salto != null and _salto.activo() and interrupcion > 0.0:
		var alto := _salto_y
		var volando := _salto.fase == LobernoSalto.Fase.VUELO
		var baja := _salto.recorrido > 0.55 * _salto.largo
		_cancelar_ataque()
		if volando and alto > 0.01:
			caida = true
			if _tw_salto != null and _tw_salto.is_valid():
				_tw_salto.kill()
			_salto_y = alto
			var impulso := -0.5 if baja else (1.35 if SALTO_ELEMENTOS.has(el) else 0.35)
			var gravedad := 23.0
			var duracion := (impulso + sqrt(impulso * impulso + 2.0 * gravedad * alto)) / gravedad
			_tw_salto = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			_tw_salto.tween_interval(maxf(_hitstop, 0.0))
			_tw_salto.tween_method(func(t: float) -> void: _salto_y = maxf(0.0, alto + impulso * t - 0.5 * gravedad * t * t), 0.0, duracion, duracion)
			_tw_salto.tween_callback(func() -> void: _salto_y = 0.0)
	if not elemental and pj != null and is_instance_valid(pj):
		_cancelar_squash()
		var esc: Vector3 = Vector3.ONE.lerp(SQUASH_ESCALA, _k_golpe)     # tarea P: el aplastamiento sigue a la fuerza del empujón
		_poner_squash(esc)
		_tw_squash = create_tween()
		_tw_squash.tween_method(_poner_squash, esc, Vector3.ONE, SQUASH_TIEMPO) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not caida and SALTO_ELEMENTOS.has(el) and _fase_empuje == FASE_NINGUNA:      # lanzado por el aire, el saltito de viento/tierra sobra
		if _tw_salto != null and _tw_salto.is_valid():
			_tw_salto.kill()
		_tw_salto = create_tween()
		_tw_salto.tween_method(func(t: float) -> void: _salto_y = SALTO_ALTO * sin(PI * t), 0.0, 1.0, SALTO_TIEMPO)
		_tw_salto.tween_callback(func() -> void: _salto_y = 0.0)


## Estrella de impacto del elemento sobre el enemigo y un temblor de cámara: más fuerte si es su punto débil (T-CP2 / MEJORAS_POTENCIA §2). Sin `_fx` en el mundo
## (escenarios sin ventana) no hace nada.
## Gamefeel (28/10): y un chorro de partículas en la DIRECCIÓN del golpe (`dir`; el golpe F, sin elemento, solo eso y en blanco).
func _impacto_visual(el: String, debil: bool, dir: Vector3 = Vector3.ZERO) -> void:
	if not muerto:
		_respingar(dir)
		Sensacion3D.golpe_enemigo(self, el, debil)    # gamefeel lote 4: el cuerpo suena (solo con elemento: el golpe F y el «Piedra» ya suenan)
	var k_temblor: float = _k_golpe if Sensacion3D.ACTIVA else 1.0      # tarea C2: el temblor sigue a la fuerza del empujón (con la sensación apagada, el de siempre)
	_k_golpe = 1.0                                    # tarea P: ya se usó; el siguiente golpe sin empuje vuelve a la fuerza normal
	var fx: Variant = mundo.get("_fx") if mundo != null else null
	if not (fx is Vfx3D) or not is_inside_tree():
		return
	if Sensacion3D.ACTIVA and Vector2(dir.x, dir.z).length() > 0.01:
		(fx as Vfx3D).golpe_direccional(contacto_haz if contacto_haz != Vector3.INF else global_position + Vector3(0.0, 0.55, 0.0), dir, el, (1.4 if debil else 1.0) * (k_temblor if contacto_haz != Vector3.INF else 1.0))
	if not Vfx3D.ELEMENTOS.has(el):
		return
	(fx as Vfx3D).golpe_estrella(contacto_haz if contacto_haz != Vector3.INF else global_position + Vector3(0.0, 0.6, 0.0), el, (1.5 if debil else 1.0) * (0.62 if contacto_haz != Vector3.INF and _salto != null else 1.0))
	# Tarea C2/C3: débil = TEMBLOR_DEBIL tal cual; si no, TEMBLOR_GOLPE × la fuerza del empujón con tope TEMBLOR_MAX. `temblor_golpe` junta los de un mismo fotograma en el mayor.
	var t_temblor: float = TEMBLOR_DEBIL if debil else minf(TEMBLOR_GOLPE * k_temblor, TEMBLOR_MAX)
	Sensacion3D.temblor_golpe(fx as Vfx3D, t_temblor)
	impactos_visuales += 1


## Gamefeel lote 3: el modelo da un tirón hacia donde va el golpe (o lejos de la jugadora si el golpe no trae dirección) y vuelve. Corre aunque esté en
## hitstop (el tween es del nodo, no de su IA): es justo lo que se ve mientras está congelado. El nodo, la colisión y el aviso no se mueven.
func _respingar(dir: Vector3) -> void:
	if not Sensacion3D.ACTIVA or not is_inside_tree() or Sensacion3D.RESPINGO <= 0.0:
		return
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.01 and jugador != null and is_instance_valid(jugador):
		d = position - jugador.position
		d.y = 0.0
	if d.length() < 0.01:
		return
	var f: float = Sensacion3D.RESPINGO * (0.6 if elemental else 1.0) * _k_golpe
	if _tw_respingo != null and _tw_respingo.is_valid():
		_tw_respingo.kill()
	Sensacion3D.cuenta["respingo"] = int(Sensacion3D.cuenta["respingo"]) + 1
	var t: float = maxf(Sensacion3D.T_RESPINGO, 0.02)
	_tw_respingo = create_tween()
	_tw_respingo.tween_property(self, "respingo", d.normalized() * f, t * 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw_respingo.tween_property(self, "respingo", Vector3.ZERO, t * 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Aplica un factor de aplastamiento RELATIVO al anterior (escala × nuevo / viejo), así se compone con cualquier otra escala de pj.
func _poner_squash(f: Vector3) -> void:
	if pj == null or not is_instance_valid(pj):
		return
	var s: Vector3 = pj.scale
	pj.scale = Vector3(s.x / _squash.x * f.x, s.y / _squash.y * f.y, s.z / _squash.z * f.z)
	_squash = f


func _cancelar_squash() -> void:
	if _tw_squash != null and _tw_squash.is_valid():
		_tw_squash.kill()
	_poner_squash(Vector3.ONE)


func _efectos(delta: float) -> void:
	_reaccion_suelo()
	_barra_t = maxf(0.0, _barra_t - delta)
	_destello = maxf(0.0, _destello - delta)
	cegado = maxf(0.0, cegado - delta)
	investiga = maxf(0.0, investiga - delta)
	enraizado = maxf(0.0, enraizado - delta)
	costra = maxf(0.0, costra - delta)
	if arde_siempre and mojado <= 0.0 and congelado <= 0.0:
		quemando = maxf(quemando, ARDE_SIEMPRE_MIN_S)        # 8/12: el que nace ardiendo no se consume (ver `arde_siempre`)
	if quemando > 0.0:
		quemando -= delta
		if quemando <= 0.0:
			_reaccionar(Mundo3D.R_CONSUMIDO)                # se le acabó el fuego solo: el Pipeline corta las llamas del cuerpo con `consumido`
		_tick_fuego -= delta
		if _tick_fuego <= 0.0 and arde_siempre:
			_tick_fuego = 0.5                               # 8/12: arde sin herirse
		elif _tick_fuego <= 0.0:
			_tick_fuego = 0.5
			_num_elemento = "fuego"
			_dano_continuo = true
			var tic := ELEM_IGNITE if elemental else 3.0 * multiplicador("fuego")
			receive_damage(tic * ElementalJefe.RESISTENCIA_FUEGO if _jefe_elem != null else tic)       # 5/12: el tic respeta `debil` (x1,5) y `resiste` (x0,75) como el impacto
			_dano_continuo = false
			if muerto:
				return
	_fuego_por_contacto(delta)
	if muerto:
		return
	if envenenado > 0.0:
		envenenado = maxf(0.0, envenenado - delta)
		_tick_veneno -= delta
		if _tick_veneno <= 0.0:
			_tick_veneno = TICK_VENENO
			_num_elemento = "veneno"
			_dano_continuo = true
			receive_damage(_dps_veneno * TICK_VENENO)
			_dano_continuo = false
			if muerto:
				return
		if envenenado <= 0.0:
			_dps_veneno = 0.0
	_aguante_zona(delta)
	if muerto:
		return
	var estaba_mojado: bool = mojado > 0.0
	var estaba_congelado: bool = congelado > 0.0
	mojado = maxf(0.0, mojado - delta)
	congelado = maxf(0.0, congelado - delta)
	if congelado > 0.0 and not has_method("congelar_en_bloque"):          # 18/11: bloques de hielo pegados, cuadraditos celestes y vaho (CongeladoToy; se quita solo). El limo ya se hace cubo
		CongeladoToy.asegurar(self, altura)
	if quemando > 0.0 and not muerto:                                     # 18/11: el cuerpo incandescente, lenguas en cabeza y hombros, brasas y luz (ArdiendoToy; se quita solo)
		ArdiendoToy.asegurar(self, altura)
	if estaba_mojado and mojado <= 0.0:
		_reaccionar(Mundo3D.R_SECADO)
	if estaba_congelado and congelado <= 0.0:
		_reaccionar(Mundo3D.R_DERRETIDO)
	lento = maxf(0.0, lento - delta)
	_t_patina_inmune = maxf(0.0, _t_patina_inmune - delta)
	_t_anim = maxf(0.0, _t_anim - delta)
	_avanzar_empujado(delta)
	_ataque = maxf(0.0, _ataque - delta)
	_descanso = maxf(0.0, _descanso - delta)
	if elemental:
		_efectos_elemental(delta)


## --- F4 · Estados del mundo: veneno, calor, frío ---

## ¿No le afecta `estado` ("veneno", "calor", "frio")? (`inmune_estados`; el limo de fuego lo amplía.)
func inmune_a(estado: String) -> bool:
	return inmune_estados.has(estado)


## Envenena `segundos` s a `dps` por segundo (lo hace la nube de veneno, `NubeVeneno3D`). false si es inmune o ya murió. Se queda con lo más largo y lo más fuerte, como `golpe`.
func envenenar(dps: float, segundos: float) -> bool:
	if muerto or inmune_a("veneno"):
		return false
	envenenado = maxf(envenenado, segundos)
	_dps_veneno = maxf(_dps_veneno, dps)
	return true


## 2/12/2026 (regla de Pablo: el agua lava el veneno y la baba): quedar mojado quita el veneno (y su dps y su pulso). Misma regla para todos los enemigos. true si había veneno que quitar.
const AGUA_LAVA_VENENO: bool = true
func lavar_veneno() -> bool:
	if not AGUA_LAVA_VENENO or envenenado <= 0.0:
		return false
	envenenado = 0.0
	_dps_veneno = 0.0
	_tick_veneno = 0.0
	FeedbackReaccion3D.rafaga(self, FeedbackReaccion3D.Rastro.LAVADO)
	return true


## ¿Está protegido de `estado` ahora? Inmune, o la misma regla de la jugadora: calor → mojado (o la casilla mojada, o en el agua); frío → un brasero o fogata encendidos a ≤ 2 casillas.
func protegido_de(estado: String) -> bool:
	if inmune_a(estado):
		return true
	var c: Vector2i = Terreno3D.celda_de(position)
	match estado:
		"calor":
			return mojado > 0.0 or Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA) or Terreno3D.es_agua(c)
		"frio":
			if _t_brasero_e <= 0.0:
				_t_brasero_e = EstadoZona3D.PERIODO_BRASERO
				_brasero_cerca_e = is_inside_tree() and EstadoZona3D.brasero_cerca(get_tree(), position, float(BD.estado_mundo("frio").get("brasero_casillas", 2)))
			return _brasero_cerca_e
	return false


## El aguante del enemigo: un paso con los estados de su casilla (casi siempre vacíos: sale enseguida).
func _aguante_zona(delta: float) -> void:
	_t_brasero_e = maxf(0.0, _t_brasero_e - delta)
	if aguante >= EstadoZona3D.AGUANTE_MAX and EstadoZona3D.actual == null:
		return
	var zona: Array = Mundo3D.estado_zona(Terreno3D.celda_de(position))
	if zona.is_empty() and aguante >= EstadoZona3D.AGUANTE_MAX:
		return
	var prot: Dictionary = {}
	for e in ["calor", "frio"]:
		prot[e] = zona.has(e) and protegido_de(e)
	var r: Dictionary = EstadoZona3D.paso_aguante(aguante, delta, zona, prot, mojado > 0.0 or Terreno3D.estados.tiene(Terreno3D.celda_de(position), EstadosSuelo3D.MOJADA))
	aguante = float(r["valor"])
	if float(r["dano"]) > 0.0:
		_acum_dano_aguante += float(r["dano"])
		_t_dano_aguante += delta
		if _t_dano_aguante >= 0.5:
			_t_dano_aguante = 0.0
			var d: float = _acum_dano_aguante
			_acum_dano_aguante = 0.0
			_num_elemento = ""
			_dano_continuo = true
			receive_damage(d)
			_dano_continuo = false
	else:
		_t_dano_aguante = 0.0
		_acum_dano_aguante = 0.0


## --- A2 · El fuego pasa por contacto ---

## ¿Está ardiendo este enemigo? (quemadura activa). Es el «ardiendo» de la regla: el que prende lo inflamable que toca.
func esta_ardiendo() -> bool:
	return quemando > 0.0 and not muerto


## ¿Es inflamable AHORA? Todo enemigo vivo lo es, salvo si está mojado (el agua lo protege: fuego sobre mojado = vapor) o congelado.
func puede_prender() -> bool:
	return not muerto and mojado <= 0.0 and congelado <= 0.0


## Lo prende el contacto con una llama. Devuelve si prendió. No acorta una quemadura más larga (quedarse en la llama la mantiene).
func prender_por_contacto(segundos: float = QUEMA_CONTACTO) -> bool:
	if not puede_prender():
		return false
	var estaba: bool = quemando > 0.0
	quemando = maxf(quemando, maxf(segundos, ELEMENTAL_QUEMA) if elemental else segundos)
	if not estaba:
		_reaccionar(Mundo3D.R_PRENDIDO)
		iniciar_destello("fuego", false, true)
		PlayLog.event("goblin_prende_por_contacto", {"nombre": nombre})
	return true


func _radio_cuerpo() -> float:
	if _col != null and _col.shape is CapsuleShape3D:
		return (_col.shape as CapsuleShape3D).radius
	return RADIO_CUERPO_ENEMIGO


func _pos_mundo() -> Vector3:
	return global_position if is_inside_tree() else position


## Cada INTERVALO_CONTACTO_FUEGO s: si arde, prende lo inflamable que toca; si no, mira si lo toca algo que arde. Todo por CONTACTO de cuerpos.
func _fuego_por_contacto(delta: float) -> void:
	_t_contacto_fuego -= delta
	if _t_contacto_fuego > 0.0 or muerto or not is_inside_tree():
		return
	_t_contacto_fuego = INTERVALO_CONTACTO_FUEGO
	var arde: bool = esta_ardiendo()
	if not arde and not puede_prender():
		return                                  # mojado o congelado y sin fuego encima: nada que hacer
	var p: Vector3 = _pos_mundo()
	var r: float = _radio_cuerpo()
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if not is_instance_valid(n) or not (n is Reactivo3D):
			continue
		var o: Reactivo3D = n
		if arde:
			if o.can_burn() and o.toca_punto(p, r):      # can_burn ya excluye lo mojado y lo que no es inflamable
				o.ignite(p)
		elif o.emite_fuego_por_contacto() and o.toca_punto(p, r):
			arde = prender_por_contacto()
			break
	if not CONTACTO_ENTRE_ENEMIGOS:
		return
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n == self or not is_instance_valid(n) or not (n is Combate3D):
			continue
		var otro: Combate3D = n
		if otro.muerto or absf(otro._pos_mundo().y - p.y) > maxf(altura, otro.altura):
			continue
		var d: Vector3 = otro._pos_mundo() - p
		d.y = 0.0
		if d.length() > r + otro._radio_cuerpo():
			continue
		if arde and not otro.esta_ardiendo():
			otro.prender_por_contacto()
		elif not arde and otro.esta_ardiendo():
			arde = prender_por_contacto()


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


func fase_atencion() -> String:
	if objetivo != null:
		return estado
	if _ruido_t <= 0.0:
		return "tranquilo"
	if _ruido_t <= CALMA_S:
		return "recuperando la calma"
	return "inspeccionando" if _observando else "sospecha"


func oir_impacto(origen: Vector3, radio: float, audicion: float = 1.0) -> bool:
	if muerto or quieto or fijo or elemental or objetivo != null or cebo_t > 0.0 or _ataque > 0.0:
		return false
	var alcance := radio * audicion
	if radio <= 0.0 or audicion <= 0.0 or not origen.is_finite():
		return false
	var intensidad := 1.0 - position.distance_to(origen) / alcance
	if intensidad <= 0.0 or (_ruido_t > 0.0 and intensidad < _ruido_intensidad):
		return false
	return _investigar_punto(origen, intensidad)


func recibir_aviso(punto: Vector3) -> bool:
	if muerto or quieto or fijo or elemental or objetivo != null or cebo_t > 0.0 or _ataque > 0.0:
		return false
	if not punto.is_finite() or (_ruido_t > CALMA_S and _ruido_intensidad > 1.0):
		return false
	# Prioridad superior a los impactos. El aviso no asigna objetivo ni llama a otros.
	return _investigar_punto(punto, 2.0)


func _investigar_punto(origen: Vector3, intensidad: float) -> bool:
	if _ruido_t <= 0.0 and is_instance_valid(mundo):
		flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0), "?", Color(0.5, 0.9, 1))
	_observando = false
	_ruido_pos = origen
	_ruido_intensidad = intensidad
	_ruido_t = 6.0
	return true


func _investigar_impacto(delta: float, vel: float) -> void:
	estado = "vuelve"
	moviendo = 0
	if _ruido_t <= CALMA_S:
		_ruido_intensidad = minf(_ruido_intensidad, _ruido_t / CALMA_S)
		return
	# La placa registra la casilla completa. El centro puede quedar detrás de un obstáculo.
	if Terreno3D.celda_de(position) == Terreno3D.celda_de(_ruido_pos) or _dist(_ruido_pos) <= Terreno3D.casilla * 0.22:
		if not _observando:
			_observando = true
			_mirada_inicial = mirada
			_ruido_t = minf(_ruido_t, INSPECCION_S + CALMA_S)
		var progreso := 1.0 - (_ruido_t - CALMA_S) / INSPECCION_S
		mirada = _mirada_inicial.rotated(Vector3.UP, sin(TAU * progreso) * 0.9)
		return
	_observando = false
	moviendo = 1
	_v_avance = v_base("walk") * vel * (1.0 if _ruido_intensidad > 1.0 else 0.85)
	_modo_marcha = ""
	var dir := _dir_hacia(_ruido_pos, delta)
	if not dir.is_zero_approx():
		mirada = dir
	var paso := dir * _v_avance * delta
	if _marcha != null:
		paso = _marcha.paso_suave(paso, delta)
	_mover_paso(paso, false, true)


func _ia(delta: float) -> void:
	_ruido_t = maxf(0.0, _ruido_t - delta)
	# Retroceso por golpes (decae solo)
	_paso_empuje(delta)
	if patina > 0.0 and not muerto:
		# ᛒ suelo: patina. Sin tracción: desliza hacia donde iba, cada vez más despacio; ni anda ni ataca ni carga mientras tanto. Como el empuje, va antes de los demás estados (un quieto también resbala).
		patina = maxf(patina - delta, 0.0)
		_mover_paso(_dir_patina * V_PATINA * (patina / T_PATINA) * delta)
		_cancelar_ataque()
		_carga = 0.0
		moviendo = 0
		if patina <= 0.0:
			_t_patina_inmune = T_PATINA_INMUNE
		return
	if elemental:
		if _aturdido_v2 and stun_timer <= 0.0:
			_aturdido_v2 = false
		if not _aturdido_v2:
			stun_timer = 0.0                        # pesa demasiado para aturdirse... salvo el aturdimiento de la barrera (ELEMENTAL V2, `_aturdir_barrera`)
		interrupcion = 0.0
	if _fase_empuje != FASE_NINGUNA:
		# Volando o levantándose: ni anda, ni ataca, ni carga (el empuje horizontal de arriba sí sigue).
		_cancelar_ataque()
		_carga = 0.0
		moviendo = 0
		return
	if escudo != null and is_instance_valid(escudo) and escudo.ocupa_al_goblin():
		# 21/11: el escudo le arde en el brazo (Escudo3D, el bucle del brazo ardiendo): ni anda ni ataca hasta que se consume o se lo apagan. El empuje de arriba sí sigue.
		_cancelar_ataque()
		_carga = 0.0
		moviendo = 0
		return
	if stun_timer > 0.0:
		stun_timer -= delta
		_cancelar_ataque()
		_carga = 0.0
		moviendo = 0
		return
	if congelado > 0.0:
		_cancelar_ataque()
		moviendo = 0
		_carga = 0.0
		return
	if interrupcion > 0.0:
		interrupcion -= delta
		_cancelar_ataque()
		_carga = 0.0
		moviendo = 0
		return

	if quieto:
		# R4: el laboratorio de recetas quiere goblins que no se muevan. Va DESPUÉS del empuje y de los estados (aturdido, congelado), así que un
		# golpe todavía los empuja y los congela; solo se quita lo que los haría ir a por el jugador.
		objetivo = null
		moviendo = 0
		_cancelar_ataque()
		return

	if saliendo or plantado > 0.0:
		_salir(delta)                              # 11/12 (MS-341): sale al encuentro y se planta a la vista; luego sigue como siempre
		return

	# Animación de ataque a medias: se queda quieto y mirando donde estaba hasta que acabe.
	if _ataque > 0.0:
		moviendo = 0
		# Si el jugador se aleja antes de que salga el golpe, no se queda clavado en la pose: lo cancela y persigue.
		if _golpe_pendiente and not arquero and jugador != null and is_instance_valid(jugador) \
				and _dist(jugador.position) > _rango_ataque() * MARGEN_CANCELAR:
			_cancelar_ataque()
			_en_rango = false
		else:
			return
	if fijo and arquero:
		if not puestos_disparo.is_empty():
			_ia_asomarse(delta)
			return
		_ia_arquero_fijo(delta)
		return
	var vel: float = vel_mult() * (ELEM_VEL if elemental else 1.0) * (ELEM_FURIA_VEL if enfurecido() else 1.0)
	if _sigilo != null:
		vel *= _sigilo.vel_acecho()                # 1/12: oculto acecha andando; revelado, corre como cualquier goblin
	if cebo_t > 0.0:
		_ruido_t = 0.0
		_ia_cebo(delta, vel)                       # 11/11: el cebo de miel manda sobre todo lo demás mientras dure
		return
	if _salto != null and _salto.activo():
		_salto.continuar(delta)                    # 5/12: agazapado, en el aire o vendido tras caer (LobernoSalto): ya no decide nada más hasta que acabe
		return
	_forzar_ruta = maxf(0.0, _forzar_ruta - delta)
	if ia_propia.is_valid() and ia_propia.call(delta, vel):
		return                                     # 13/12: IA de encargo (canouro jefe)
	if _buscar_agua(delta,vel):
		return
	if _huir_del_fuego(delta, vel):
		_ruido_t = 0.0
		return                                     # 21/11: el miedo al fuego manda sobre perseguir y patrullar (no sobre el cebo)
	if _jefe_elem != null and (_jefe_elem.en_marcha() or (estado == "persigue" and objetivo != null)) and _jefe_elem.ia(delta, vel):
		return                                     # 1/12 (jefe): va a la charca a beber (ElementalJefe); manda sobre perseguir aunque de camino la jugadora quede lejos
	var ve: bool = _ve(RADIO_DETECCION if objetivo == null else RADIO_SOLTAR)
	if ve:
		_ruido_t = 0.0
	elif objetivo == null and _ruido_t > 0.0:
		_investigar_impacto(delta, vel)
		return
	if ve:
		if objetivo == null and _sigilo != null and _sigilo.oculto():
			PlayLog.event("goblin_ve_al_jugador", {"distancia": snappedf(position.distance_to(jugador.position), 0.1), "oculto": true})   # 1/12: acecha sin delatarse
		elif objetivo == null:
			flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0), "!", Color(1, 0.85, 0.2))
			if es_goblin and not elemental and mundo.has_node("AudicionSala"):
				mundo.get_node("AudicionSala").avisar(self, jugador.position)
			if not elemental:
				Sfx3D.play(self, snd_alerta)        # el «!» sobre la cabeza, también al oído
			PlayLog.event("goblin_ve_al_jugador", {"distancia": snappedf(position.distance_to(jugador.position), 0.1)})
		objetivo = jugador
		vista_perdida = 0.0
		ultima_pos = jugador.position
		estado = "persigue"
	elif objetivo != null:
		vista_perdida += delta
		var lejos: bool = jugador != null and _dist(jugador.position) > (RADIO_SOLTAR_ACOSO if acosa else RADIO_SOLTAR)
		if (vista_perdida > TIEMPO_PERDER and investiga <= 0.0) or lejos:
			objetivo = null
			estado = "vuelve"
			PlayLog.event("goblin_se_rinde")
		else:
			estado = "busca"

	if estado == "oye":
		oido_s -= delta
		if oido_s <= 0.0:
			estado = "vuelve"                           # RF03: no encontró nada donde sonó; a su sitio

	match estado:
		"persigue", "busca", "oye":
			if arquero and estado == "persigue":
				_ia_arquero(delta, vel)
				return
			if _cv2 != null and estado == "persigue":
				_cv2.ia(delta, vel)             # 6/11: el canouro acecha en círculo, embiste, muerde y huye (CanouroV2)
				return
			var meta: Vector3 = jugador.position if estado == "persigue" else (pista_oido if estado == "oye" else ultima_pos)
			var d: Vector3 = meta - position
			d.y = 0.0
			if d.length() > 0.05:
				mirada = d.normalized()
			if _jefe_elem != null and estado == "persigue" and _jefe_elem.puede_aspirar(d.length()):
				_jefe_elem.iniciar_aliento()
				return
			if _jefe_elem != null and estado == "persigue" and _jefe_elem.puede_barrer(d.length()):
				_jefe_elem.iniciar_barrido()
				return
			if elemental and estado == "persigue" and _quiere_conjurar(d.length()):
				moviendo = 0
				_conjurar()
				return
			if _salto != null and estado == "persigue" and _salto.intentar(d.length()):
				return                             # 5/12: el loberno se agazapa para saltar (a 2,5-6 u, línea libre, con ficha de ataque)
			var rango: float = _rango_ataque()
			# Histéresis: se entra en rango a `rango` y se sale a rango*1,2, para no alternar clips en el borde.
			if estado != "persigue":
				_en_rango = false
			elif d.length() <= rango:
				_en_rango = true
			elif d.length() > rango * HISTERESIS_RANGO:
				_en_rango = false
			if _marcha != null and _marcha.retirada > 0.0:
				_en_rango = false                  # la hiena se retira tras morder: no espera pegada al jugador
			if estado == "persigue" and _en_rango and not (_rodea_muros() and lanz.muro_entre(position, meta)):
				moviendo = 0
				_atacar(delta)
			elif _jefe_elem != null and _jefe_elem.anclado():
				moviendo = 0
				_carga = 0.0
				_jefe_elem._parar_pesado()
			elif d.length() > 0.3:
				_carga = 0.0
				moviendo = 2 if vel > 0.8 and not elemental else 1       # el elemental anda siempre (enfurecido, 0,91 pasaría el umbral y pondría el clip de correr, que no tiene)
				_v_avance = v_base("run") * vel
				if estado == "persigue" and pj != null and pj.id == "goblin_warrior_chibi":
					_v_avance = v_base("walk02") * vel # aproximación andando elegida en la revisión; ritmo físico del nuevo clip
				var dir_p: Vector3 = _dir_hacia(meta, delta)
				if dir_p == Vector3.ZERO:
					moviendo = 0                       # 21/11: esperando a que el fuego deje paso
				var atras: bool = false
				_modo_marcha = ""
				if _marcha != null and estado == "persigue":
					# 4/11 · conducta del animal por datos (MarchaCuadrupedo3D.PERFILES): acecho del lobo; zigzag, parada, retroceso y arrancada de la hiena
					var cond: Dictionary = _marcha.conducta(d.length(), dir_p, delta)
					dir_p = cond["dir"]
					_v_avance *= float(cond["v"])
					moviendo = int(cond["moviendo"]) if vel > 0.8 or int(cond["moviendo"]) == 0 else 1
					_modo_marcha = String(cond["modo"])
					atras = bool(cond["atras"])
				var paso_p: Vector3 = dir_p * _v_avance * delta
				if _marcha != null:
					paso_p = _marcha.paso_suave(paso_p, delta, atras)
				var antes_p: Vector3 = position
				_mover_paso(paso_p, false, true)
				_medir_atasco(antes_p, paso_p, delta)
			else:
				moviendo = 0
		"vuelve":
			_carga = 0.0
			var h: Vector3 = casa - position
			h.y = 0.0
			if h.length() < 0.25:
				estado = "patrulla"
				moviendo = 0
			else:
				mirada = h.normalized()
				moviendo = 1
				_v_avance = v_base("walk") * (1.0 if es_goblin else 1.5) * vel
				_modo_marcha = ""
				var paso_v: Vector3 = _dir_hacia(casa, delta) * _v_avance * delta
				if _marcha != null:
					paso_v = _marcha.paso_suave(paso_v, delta)
				var antes_v: Vector3 = position
				if not _mover_paso(paso_v, false, true):
					if _forzar_ruta <= 0.0:
						_forzar_ruta = ATASCO_RUTA_S      # 21/11: antes de rendirse y patrullar donde esté, lo intenta por la ruta
					else:
						estado = "patrulla"
				else:
					_medir_atasco(antes_v, paso_v, delta)
		_:
			_patrullar(delta, vel)


## RF03: este enemigo oye un ruido en `pos` (con `alcance` u). Devuelve si lo ha oído. No toca `ultima_pos` ni `objetivo`.
func oir(pos: Vector3, alcance: float = ALCANCE_RUIDO) -> bool:
	if muerto:
		return false
	var d: Vector3 = pos - position
	d.y = 0.0
	if d.length() > alcance:
		return false
	ruidos_oidos += 1
	pista_oido = pos
	if objetivo != null:
		return true                                 # ya está con la jugadora: lo oye, pero no lo distrae
	if d.length() > 0.05:
		mirada = d.normalized()
	if fijo or quieto:
		return true                                 # de puesto: mira, no se mueve
	oido_s = T_OIDO
	estado = "oye"
	return true


## RF03: un ruido en el mundo. Lo oyen los enemigos vivos a `alcance` u o menos; devuelve cuántos. No reproduce ningún sonido.
static func ruido(arbol: SceneTree, pos: Vector3, alcance: float = ALCANCE_RUIDO) -> int:
	var n: int = 0
	if arbol == null:
		return n
	for e in arbol.get_nodes_in_group("combate3d"):
		if e is Combate3D and (e as Combate3D).oir(pos, alcance):
			n += 1
	return n


## 11/11 (bomba de humo): pierde de vista a la jugadora `segundos` s y, si la estaba persiguiendo, va a buscarla a donde la vio por última vez sin rendirse
## hasta un poco después (`investiga`). Devuelve si estaba alerta (lo usa la prueba).
func perder_de_vista(segundos: float) -> bool:
	if muerto or segundos <= 0.0:
		return false
	cegado = maxf(cegado, segundos)
	var alerta: bool = objetivo != null
	if alerta:
		investiga = maxf(investiga, segundos + INVESTIGA_EXTRA_S)
		estado = "busca"
	return alerta


## 11/11 (cebo de miel): deja lo que hacía y va a `pos` a comer durante `segundos` s. Al acabar, vuelve a su sitio (no recuerda a la jugadora).
func atraer(pos: Vector3, segundos: float) -> void:
	if muerto or segundos <= 0.0:
		return
	cebo_pos = pos
	cebo_t = maxf(cebo_t, segundos)
	objetivo = null
	_cancelar_ataque()
	estado = "cebo"
	PlayLog.event("cebo_atrae", {"enemigo": pj.id if pj != null else "", "segundos": segundos})


func _ia_cebo(delta: float, vel: float) -> void:
	cebo_t = maxf(0.0, cebo_t - delta)
	_carga = 0.0
	var d: Vector3 = cebo_pos - position
	d.y = 0.0
	if cebo_t <= 0.0:
		estado = "vuelve"
		moviendo = 0
		return
	if d.length() > CEBO_LLEGA * Terreno3D.casilla:
		mirada = d.normalized()
		moviendo = 1
		_v_avance = v_base("walk") * 1.3 * vel
		_modo_marcha = ""
		var paso: Vector3 = _dir_hacia(cebo_pos, delta) * _v_avance * delta
		if _marcha != null:
			paso = _marcha.paso_suave(paso, delta)
		_mover_paso(paso, false, true)
	else:
		moviendo = 0                               # comiendo


func _patrullar(delta: float, vel: float) -> void:
	tick_patrulla = Engine.get_physics_frames()
	_carga = 0.0
	moviendo = 1
	mirada = Vector3(_direccion, 0.0, 0.0)
	_v_avance = v_base("walk") * vel
	_modo_marcha = ""
	var dir_pat: Vector3 = _dir_patrulla(delta)
	var por_ruta: bool = not _ruta.is_empty()
	if por_ruta:
		mirada = dir_pat                          # rodeando algo: mira hacia donde anda, no hacia el punto de patrulla
	var paso: Vector3 = dir_pat * _v_avance * delta
	if _marcha != null:
		paso = _marcha.paso_suave(paso, delta)
	var movido: bool = _mover_paso(paso, false, por_ruta)
	if _marcha != null:
		# 4/11 · el animal gira con velocidad angular máxima: tras dar la vuelta aún sigue un rato hacia fuera, así que solo se invierte si va hacia fuera y no más de una vez cada 0,8 s
		var fuera: bool = absf(position.x - casa.x) >= DISTANCIA_PATRULLA - 0.6 and (position.x - casa.x) * _direccion > 0.0       # 0,6 u de margen: lo que se pasa mientras gira
		if (not movido or fuera) and _marcha.permitir_vuelta():
			_direccion *= -1.0
		return
	if not movido or absf(position.x - casa.x) >= DISTANCIA_PATRULLA:
		_direccion *= -1.0


## 13/11 (tarea 19) · hacia dónde andar en la patrulla. Los puntos de patrulla son `casa ± DISTANCIA_PATRULLA` en X. Si el camino recto hasta el punto de este lado está libre (la misma
## prueba que `_dir_hacia`), anda como siempre: (±1, 0, 0), sin tocar `_ruta`. Si hay algo en medio (un muro, un río, un escalón de 2 niveles, un muro de tierra) sigue la ruta de
## Caminos3D hasta ese punto, en vez de chocar y darse la vuelta. Sin ruta (o si da una vuelta de más de PATRULLA_RUTA_MAX_CASILLAS casillas) hace lo de antes: recto y, si no
## puede, dar la vuelta. El elemental no rutea (no cabe por los pasos de una casilla). Con ruta, `_ruta` queda con casillas y el que llama usa `por_ruta`.
func _dir_patrulla(delta: float) -> Vector3:
	var recto := Vector3(_direccion, 0.0, 0.0)
	if elemental or not PATRULLA_POR_RUTA:
		_ruta.clear()
		return recto
	var punto := Vector3(casa.x + _direccion * DISTANCIA_PATRULLA, position.y, position.z)
	var muros: Dictionary = _obstaculos_ruta(punto)
	var muro_en_medio: bool = not muros.is_empty() and _celdas_entre(position, punto, muros)
	if not muro_en_medio and Terreno3D.linea_libre(position, punto) and Caminos3D.recta_andable(position, punto):
		_ruta.clear()
		return recto
	var meta := Vector3(punto.x, position.y, casa.z)
	var hacia: Vector3 = meta - position
	hacia.y = 0.0
	if hacia.length() < 0.0001:
		_ruta.clear()
		return recto
	var d: Vector3 = _seguir_ruta(meta, hacia.normalized(), muros, delta)
	if _ruta.is_empty() or _ruta.size() > PATRULLA_RUTA_MAX_CASILLAS:
		_ruta.clear()
		return recto
	return d


func _rango_ataque() -> float:
	if _jefe_elem != null:
		return ELEM_RANGO * _k_puno() + _jefe_elem.rango_extra()      # 2/12 (Pablo, MS-206): con ella escondida tras una columna pega desde más lejos (ElementalJefe)
	return ELEM_RANGO * _k_puno() if elemental else RANGO_ATAQUE


func _atacar(delta: float) -> void:
	if _descanso > 0.0:
		_carga = 0.0
		return
	var empieza: bool = _carga <= 0.0
	if empieza and _coordinable() and not CoordinadorEncuentro.puede(self):
		_recolocar(delta)                           # G2 (22/11): ya hay bastantes atacando: no se queda quieto, busca otro ángulo o protege al chamán
		return
	if empieza and _usa_golpe_seco():
		_descanso = DESCANSO_GOLPE
		_iniciar_golpe_seco()                       # C25 (22/11): pose de carga sostenida y golpe seco (toda la espera va dentro del «ataque»)
		return
	_carga += delta
	if empieza and not elemental:
		var cortes_c: Array = pj.momentos_corte("attack") if pj != null else []
		if not cortes_c.is_empty():
			_avisar_carga(PREPARAR_GOLPE, VEL_ANIM_GUERRERO, float(cortes_c[0]), _conectar_corte)
		else:
			_avisar_carga(PREPARAR_GOLPE, VEL_ANIM_GUERRERO, _momento_arma(), _conectar)
	if _carga >= PREPARAR_GOLPE:
		_carga = 0.0
		if elemental:
			_descanso = ELEM_DESCANSO * (ELEM_FURIA_DESCANSO if enfurecido() else 1.0)
			_iniciar_ataque(ELEM_VEL_ANIM_GOLPE, ELEM_MOMENTO_GOLPE, _golpe_elemental)
			_vel_tras_golpe = ELEM_VEL_ANIM_TRAS
			return
		_descanso = DESCANSO_GOLPE
		# Modelo con cortes propios en su ataque (Pj3D.momentos_corte; goblin asesino: la puñalada doble, un golpe frontal; o los dos cortes cruzados): un golpe por corte, cada uno con el daño del golpe del guerrero.
		# La invulnerabilidad del jugador tras un golpe (Jugador3D.INVULNERABLE; 0,6 s desde el 22/11, G7 de gamefeel) hace que el segundo corte solo cuente si el primero falló: ~el mismo daño por ataque.
		var cortes: Array = pj.momentos_corte("attack") if pj != null else []
		if not cortes.is_empty():
			_iniciar_ataque(VEL_ANIM_GUERRERO, float(cortes[0]), _conectar_corte)
			var total: float = _ataque
			for k in range(1, cortes.size()):
				get_tree().create_timer(total * float(cortes[k]), false).timeout.connect(_efecto_ataque.bind(_ataque_id, _conectar_corte))
			return
		_iniciar_ataque(VEL_ANIM_GUERRERO, _momento_arma(), _conectar)


## LeftSlash con espada alcanza el frente al 23 % del clip. Aviso y daño usan la misma marca.
func _momento_arma() -> float:
	return 0.23 if pj != null and pj.id == "goblin_espadachin" else MOMENTO_GOLPE_GUERRERO


## El arquero mantiene la distancia: se acerca hasta ARQUERO_ALCANCE, retrocede dentro de ARQUERO_MIN y dispara en medio.
## 18/12/2026 (Pablo, 17/12: «los arqueros solo disparan si están en pantalla», también los de puesto; los lobernos no cambian): un arquero no tensa ni dispara si no sale en la
## cámara. El normal se acerca hasta verse; el de puesto espera. `ARQUERO_MARGEN_PANTALLA` = fracción del borde de la pantalla que no cuenta (que se le vea entero, no asomando).
static var ARQUERO_SOLO_EN_PANTALLA: bool = true
const ARQUERO_MARGEN_PANTALLA: float = 0.04

func _en_pantalla() -> bool:
	if not ARQUERO_SOLO_EN_PANTALLA or not is_inside_tree():
		return true
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return true
	var p: Vector3 = global_position + Vector3(0.0, altura * 0.5, 0.0)
	if cam.is_position_behind(p):
		return false
	var tam: Vector2 = get_viewport().get_visible_rect().size
	var s: Vector2 = cam.unproject_position(p)
	var m: Vector2 = tam * ARQUERO_MARGEN_PANTALLA
	return s.x >= m.x and s.y >= m.y and s.x <= tam.x - m.x and s.y <= tam.y - m.y


func _ia_arquero(delta: float, vel: float) -> void:
	var d: Vector3 = jugador.position - position
	d.y = 0.0
	var dist: float = d.length()
	if dist > 0.05:
		mirada = d.normalized()
	# 11/12: histéresis en los dos bordes. Quieto en la franja de disparo solo se acerca si dist > ALCANCE · 1,08 (y sigue acercándose hasta ≤ ALCANCE); solo retrocede por debajo de MIN
	# (y sigue hasta ≥ MIN · 1,08). Sin esto, con la jugadora justo en el borde alternaba andar/parar/disparar cada pocos fotogramas.
	if dist > ARQUERO_ALCANCE * ARQUERO_HISTERESIS:
		_arq_acercando = true
		_arq_retrocede = false
	elif dist <= ARQUERO_ALCANCE:
		_arq_acercando = false
	if dist < ARQUERO_MIN:
		_arq_retrocede = true
		_arq_acercando = false
	elif dist >= ARQUERO_MIN * ARQUERO_HISTERESIS:
		_arq_retrocede = false
	var acercarse_a_verse: bool = not _arq_acercando and not _arq_retrocede and not _en_pantalla()     # 18/12: fuera de pantalla no dispara; se acerca hasta verse
	if _arq_acercando or acercarse_a_verse:
		_carga = 0.0
		moviendo = 2 if vel > 0.8 else 1
		_v_avance = v_base("run") * vel
		_mover_paso(_dir_hacia(jugador.position, delta) * _v_avance * delta, false, true)
	elif _arq_retrocede:
		_carga = 0.0
		moviendo = 1
		_v_avance = (v_base("run") if es_goblin else VEL_PATRULLA * 1.6) * vel
		if not _mover_paso(-mirada * _v_avance * delta):
			moviendo = 0
			if dist <= RANGO_ATAQUE:
				_atacar(delta)      # acorralado: pega con el arco
	else:
		moviendo = 0
		if _descanso > 0.0:
			_carga = 0.0
			return
		if _carga <= 0.0 and _coordinable() and not CoordinadorEncuentro.puede(self):
			_recolocar(delta, true)                 # G2 (22/11): sin ficha, se mueve de lado buscando otra línea
			return
		if _carga <= 0.0:
			if TENSADO_PROPIO:
				Sfx3D.play(self, "arco_carga")     # 13/11 (elección de Pablo). A1 (22/11): suena al EMPEZAR a tensar, con el aviso, no 0,9 s después
			_avisar_carga(PREPARAR_FLECHA, VEL_ANIM_ARQUERO, pj.momento_golpe("attack"), _soltar_flecha)
		_carga += delta
		if _carga >= PREPARAR_FLECHA:
			_carga = 0.0
			_descanso = DESCANSO_FLECHA
			_iniciar_ataque(VEL_ANIM_ARQUERO, pj.momento_golpe("attack"), _soltar_flecha)


## Arquero de puesto (`fijo`): se queda donde está, mira al jugador mientras lo ve (hasta ARQUERO_FIJO_ALCANCE, con línea libre) y dispara con el mismo ritmo que el
## arquero normal. Si lo pierde de vista deja de cargar y espera.
func _ia_asomarse(delta: float) -> void:
	if jugador == null or jugador.muerto:
		moviendo = 0
		return
	var en_alcance: bool = _dist(jugador.position) <= ARQUERO_FIJO_ALCANCE
	if not en_alcance:
		_volver_a_cubierto = true
	var meta: Vector3 = puesto_cubierto
	if en_alcance and _volver_a_cubierto and _dist(meta) < 0.15:
		_espera_cubierto -= delta
		if _espera_cubierto <= 0.0:
			_volver_a_cubierto = false
	if not _volver_a_cubierto:
		for punto in puestos_disparo:
			if Terreno3D.linea_libre(punto, jugador.position) and not (lanz != null and lanz.muro_entre(punto, jugador.position)) and not CoberturaVapor.oculta(punto, jugador.position):
				meta = punto
				break
		if meta == puesto_cubierto:
			_carga = 0.0
			_volver_a_cubierto = true
			_espera_cubierto = 0.8
	if _dist(meta) < 0.15:
		moviendo = 0
		if not _volver_a_cubierto:
			_ia_arquero_fijo(delta)
		return
	_carga = 0.0
	_v_avance = v_base("run") * vel_mult()
	mirada = _dir_hacia(meta, delta)
	moviendo = 2 if _mover_paso(mirada * minf(_dist(meta), _v_avance * delta), false, true) else 0


func _ia_arquero_fijo(delta: float) -> void:
	moviendo = 0
	var d: Vector3 = jugador.position - position if jugador != null and is_instance_valid(jugador) else Vector3.ZERO
	d.y = 0.0
	# 7/11: pasa a usar `_ve` (antes solo miraba distancia y línea libre y se saltaba el cegado B2, el vapor B3 y la oscuridad F4: no había forma de romperle la vista).
	var ve: bool = _ve(ARQUERO_FIJO_ALCANCE)
	if jugador != null and is_instance_valid(jugador):
		var v: Vector3 = (jugador.position - _pos_jug_prev) / maxf(delta, 0.0001)
		_vel_jug = _vel_jug.lerp(v, SUAVIZADO_VEL_JUGADOR) if objetivo != null else Vector3.ZERO
		_pos_jug_prev = jugador.position
	if not ve:
		objetivo = null
		_carga = 0.0
		return
	if not _en_pantalla():
		_carga = 0.0                                # 18/12: el de puesto tampoco dispara fuera de pantalla; espera a que la cámara lo enseñe
		return
	if objetivo == null:
		flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0), "!", Color(1, 0.85, 0.2))
		Sfx3D.play(self, snd_alerta)
		PlayLog.event("goblin_ve_al_jugador", {"distancia": snappedf(d.length(), 0.1), "fijo": true})
	objetivo = jugador
	if d.length() > 0.05:
		mirada = d.normalized()
	if _descanso > 0.0:
		_carga = 0.0
		return
	if _carga <= 0.0:
		if TENSADO_PROPIO:
			Sfx3D.play(self, "arco_carga")     # 13/11 (elección de Pablo). A1 (22/11): al empezar a tensar
		_avisar_carga(PREPARAR_FLECHA, VEL_ANIM_ARQUERO * ARQUERO_FIJO_RAFAGA, pj.momento_golpe("attack"), _soltar_flecha)
	_carga += delta
	if _carga >= PREPARAR_FLECHA:
		_carga = 0.0
		_descanso = DESCANSO_FLECHA
		_iniciar_ataque(VEL_ANIM_ARQUERO * ARQUERO_FIJO_RAFAGA, pj.momento_golpe("attack"), _soltar_flecha)


## Hacia dónde apuntar para acertar a quien se mueve: donde estará cuando llegue la flecha, a la velocidad que se le ha visto (una pasada de refinamiento: la distancia cambia al adelantarse).
func _con_adelanto(origen: Vector3, destino: Vector3) -> Vector3:
	var avance := Vector3(_vel_jug.x, 0.0, _vel_jug.z)
	var t: float = maxf(origen.distance_to(destino) / VEL_FLECHA, 0.1)
	t = maxf(origen.distance_to(destino + avance * t) / VEL_FLECHA, 0.1)
	return destino + avance * t


## Lanza la animación de ataque entera y programa el golpe/la flecha en su momento. Hasta que acaba no se mueve.
func _iniciar_ataque(vel_anim: float, momento: float, efecto: Callable) -> void:
	var dur: float = pj.duracion("attack")
	var hay_clip: bool = dur > 0.0
	if dur <= 0.0:
		dur = T_ANIM_ATAQUE
		vel_anim = 1.0
		momento = 0.3
	# C3: entre el aviso y el golpe pasan al menos AvisoAtaque3D.T_MIN s. Si el clip golpea antes (un modelo sin clip de ataque: 0,24 s), se reproduce más despacio.
	# La flecha no lo necesita: a lo que tarda en soltarla se suma el vuelo.
	# 28/10: el clip se reproduce a vel_anim × ritmo (Pj3D.ritmo): lo que tarda de verdad es dur / (vel_anim · ritmo). `_ataque_vel` guarda solo vel_anim: el ritmo lo pone Pj3D.
	var r: float = ritmo()
	_vel_tras_golpe = 0.0                 # A3: quien la quiera la pone después de llamar
	if AVISAR_ATAQUES and efecto != _soltar_flecha and dur / (vel_anim * r) * momento < AvisoAtaque3D.T_MIN:
		vel_anim = dur * momento / (AvisoAtaque3D.T_MIN * r)
	# 5/12: el arquero EMPIEZA el clip por `ini` (ARQUERO_CLIP_INICIO): dura dur · (1 − ini) / (vel · ritmo) y la flecha sale dur · (momento − ini) / (vel · ritmo) después de empezar.
	var ini: float = _inicio_clip(efecto, dur if hay_clip else 0.0, momento)
	var total: float = dur * (1.0 - ini) / (vel_anim * r)
	var t_efecto: float = dur * (momento - ini) / (vel_anim * r)
	_ataque = total
	_t_anim = total
	_ataque_vel = vel_anim
	_ataque_desde = ini
	if _marcha != null:
		_marcha.al_atacar()
	anim_orden = "attack"
	_ataque_id += 1
	_golpe_pendiente = true
	get_tree().create_timer(t_efecto, false).timeout.connect(_efecto_ataque.bind(_ataque_id, efecto))
	_avisar_ataque(efecto, t_efecto)
	PlayLog.event("goblin_ataca", {"duracion": snappedf(total, 0.01), "efecto_en": snappedf(t_efecto, 0.01)})


## 5/12: fracción del clip de ataque por la que empieza a reproducirse (0 salvo el arquero, ver ARQUERO_CLIP_INICIO). Nunca pasa del momento del disparo menos un resto.
var _ataque_desde: float = 0.0                 ## el `desde` (fracción) que `_animar` pasa a Pj3D.jugar en el próximo clip «attack»

func _inicio_clip(efecto: Callable, dur: float, momento: float) -> float:
	if efecto != _soltar_flecha or dur <= 0.0:
		return 0.0
	return clampf(ARQUERO_CLIP_INICIO, 0.0, maxf(momento - 0.05, 0.0))


## C25: ¿este ataque va con anticipación quieta y golpe seco? Hoy, solo el guerrero goblin (un corte, clip `attack` con LeftSlash); el asesino, el loberno y el canouro, después de que Pablo lo vea.
func _usa_golpe_seco() -> bool:
	if not GOLPE_SECO or elemental or arquero or _cv2 != null or _marcha != null or pj == null or not is_instance_valid(pj) or get_script() != Combate3D:
		return false
	if pj.duracion("attack") <= 0.0 or pj.momentos_corte("attack").size() >= 2:
		return false
	return pj.id.begins_with("goblin_warrior")


## C25: el ataque del guerrero en tres tramos sobre el mismo clip, con un solo aviso que dura justo la anticipación:
##   1) LLEGA a la pose de carga (fracción MOMENTO_CARGA_GUERRERO) en GOLPE_SECO_LLEGA s y se encoge;
##   2) la SOSTIENE quieto (clip congelado, encogido) hasta cumplir PREPARAR_GOLPE;
##   3) EJECUTA: de la carga al contacto (MOMENTO_GOLPE_GUERRERO) en GOLPE_SECO_EJECUTA s, golpea, y recupera a velocidad normal.
var golpes_secos: int = 0                    ## pruebas

func _iniciar_golpe_seco() -> void:
	var dur: float = pj.duracion("attack")
	var r: float = maxf(ritmo(), 0.01)
	var t_llega: float = minf(GOLPE_SECO_LLEGA, PREPARAR_GOLPE * 0.5)
	var v_llega: float = dur * MOMENTO_CARGA_GUERRERO / (t_llega * r)
	var v_golpe: float = dur * (MOMENTO_GOLPE_GUERRERO - MOMENTO_CARGA_GUERRERO) / (GOLPE_SECO_EJECUTA * r)
	var t_contacto: float = PREPARAR_GOLPE + GOLPE_SECO_EJECUTA
	var t_recupera: float = dur * (1.0 - MOMENTO_GOLPE_GUERRERO) / r
	_vel_tras_golpe = 0.0
	_ataque = t_contacto + t_recupera
	_t_anim = _ataque
	_ataque_vel = v_llega
	_ataque_desde = 0.0
	if _marcha != null:
		_marcha.al_atacar()
	anim_orden = "attack"
	_ataque_id += 1
	var id: int = _ataque_id
	_golpe_pendiente = true
	golpes_secos += 1
	var arbol: SceneTree = get_tree()
	arbol.create_timer(t_llega, false).timeout.connect(_tramo_golpe_seco.bind(id, 0.0))                # 2) congelado en la carga
	arbol.create_timer(PREPARAR_GOLPE, false).timeout.connect(_tramo_golpe_seco.bind(id, v_golpe))    # 3) el golpe seco
	arbol.create_timer(t_contacto, false).timeout.connect(_contacto_golpe_seco.bind(id))
	_avisar_ataque(_conectar, t_contacto)
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.ventana = AvisoAtaque3D.VENTANA_CUERPO   # A5 (Pablo, 22/11): esquiva perfecta en los últimos 0,25 s (el blanco empieza ahí)
	_sostener_anticipacion(t_contacto)
	PlayLog.event("goblin_ataca", {"duracion": snappedf(_ataque, 0.01), "efecto_en": snappedf(t_contacto, 0.01), "golpe_seco": true})


func _tramo_golpe_seco(id: int, vel: float) -> void:
	if id != _ataque_id or muerto:
		return
	_ataque_vel = vel
	if _hitstop <= 0.0 and congelado <= 0.0 and pj != null and is_instance_valid(pj):
		pj.set_velocidad_animacion(vel)


func _contacto_golpe_seco(id: int) -> void:
	if id != _ataque_id or muerto:
		return
	_tramo_golpe_seco(id, 1.0)                 # la recuperación, a su paso (se ve: es la ventana para pegarle)
	_squash_sostenido = false
	_cancelar_squash()
	_efecto_ataque(id, _conectar)


## C25: el encogimiento de la anticipación SOSTENIDO (no un pulso): baja en 0,12 s, se queda así hasta el golpe y vuelve de golpe.
func _sostener_anticipacion(t: float) -> void:
	if not Sensacion3D.ACTIVA or elemental or pj == null or not is_instance_valid(pj):
		return
	_cancelar_squash()
	_squash_sostenido = true
	_tw_squash = create_tween()
	_tw_squash.tween_method(_poner_squash, Vector3.ONE, ANTICIPA_ESCALA, 0.12).set_ease(Tween.EASE_OUT)
	_tw_squash.tween_interval(maxf(t - 0.12, 0.0))
	_tw_squash.tween_method(_poner_squash, ANTICIPA_ESCALA, Vector3.ONE, 0.06)      # por si nadie lo suelta antes


var _squash_sostenido: bool = false


func _efecto_ataque(id: int, efecto: Callable) -> void:
	if id == _ataque_id:
		_golpe_pendiente = false
		if _vel_tras_golpe > 0.0 and _ataque > 0.0 and _ataque_vel > 0.0:
			# A3: lo que queda del clip, a la velocidad de después del golpe (el tiempo que falta se reparte en proporción).
			var k: float = _ataque_vel / _vel_tras_golpe
			_ataque *= k
			_t_anim *= k
			_ataque_vel = _vel_tras_golpe
			if _hitstop <= 0.0 and congelado <= 0.0 and pj != null and is_instance_valid(pj):
				pj.set_velocidad_animacion(_ataque_vel)
		_vel_tras_golpe = 0.0
		efecto.call()
		_aviso = null                     # el aviso acaba solo en su instante (o lo fijó la flecha y vuela con ella): cancelar el ataque ya no lo toca


## C3: saca el aviso del ataque que empieza, con la MISMA zona que comprueba su golpe y el mismo tiempo (`t_golpe` s hasta el golpe):
##   · guerrero (`_conectar`): un círculo alrededor de él. Los cortes del asesino son frontales.
##   · elemental (`_golpe_elemental`): el rectángulo del puñetazo, delante de él (ELEM_ALCANCE_GOLPE × ELEM_ANCHO_GOLPE a cada lado, desde 0,3 por detrás);
##   · arquero (`_soltar_flecha`): un círculo de RADIO_IMPACTO_FLECHA que sigue a la jugadora mientras tensa y se queda donde suelta (`_soltar_flecha` lo fija con el vuelo).
## El asesino da dos cortes: el aviso marca el primero (el segundo solo cuenta si el primero falla).
func _avisar_ataque(efecto: Callable, t_golpe: float) -> void:
	# A1 (22/11): si el aviso ya salió en la carga previa, no se rehace: se le ajusta el tiempo al instante real del golpe (el ritmo pudo cambiar) y el cuerpo vuelve a encogerse.
	if _aviso_carga:
		_aviso_carga = false
		if _aviso != null and is_instance_valid(_aviso) and not _aviso.cancelado:
			var t_real: float = t_golpe
			if efecto == _soltar_flecha and jugador != null and is_instance_valid(jugador):
				t_real += maxf(position.distance_to(jugador.position) / VEL_FLECHA, 0.1)
			_aviso.ajustar(t_real)
			_anticipar()
			return
	_quitar_aviso()
	if not AVISAR_ATAQUES or mundo == null or not is_inside_tree():
		return
	if efecto == _soltar_flecha:
		if jugador == null or not is_instance_valid(jugador):
			return
		var t_vuelo: float = maxf(position.distance_to(jugador.position) / VEL_FLECHA, 0.1)
		_aviso = AvisoAtaque3D.circulo(mundo, jugador.position, RADIO_IMPACTO_FLECHA, t_golpe + t_vuelo, self)
		_aviso.seguir(jugador)
		_poner_linea_de_mira(t_golpe, AvisoAtaque3D.COLOR)
	elif efecto == _golpe_elemental:
		var k: float = _k_puno()
		_aviso = AvisoAtaque3D.rectangulo(mundo, position, mirada, ELEM_ALCANCE_GOLPE * k, ELEM_ANCHO_GOLPE * k, t_golpe, self, 0.3)
		_aviso.marcar_imparable()                       # 5/12: el puñetazo al suelo atraviesa la guardia (morado)
	elif efecto == _conectar_corte:
		_aviso = AvisoAtaque3D.rectangulo(mundo, position, mirada, RANGO_ATAQUE + 0.5, ANCHO_CORTE_ASESINO, t_golpe, self, 0.0)
	else:
		_aviso = AvisoAtaque3D.circulo(mundo, position, RANGO_ATAQUE + 0.5, t_golpe, self)
	avisos_dados += 1
	_anticipar()


## Gamefeel (28/10): al empezar el aviso el cuerpo se ENCOGE un instante (coge impulso) y vuelve: el aviso se lee también en el enemigo, no solo en el suelo.
func _anticipar() -> void:
	if not Sensacion3D.ACTIVA or elemental or pj == null or not is_instance_valid(pj):
		return
	_cancelar_squash()
	_tw_squash = create_tween()
	_tw_squash.tween_method(_poner_squash, Vector3.ONE, ANTICIPA_ESCALA, 0.12).set_ease(Tween.EASE_OUT)
	_tw_squash.tween_method(_poner_squash, ANTICIPA_ESCALA, Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _quitar_aviso() -> void:
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.cancelar()
	_aviso = null
	_aviso_carga = false
	_quitar_linea()


## A1 (22/11): saca el aviso al EMPEZAR la carga previa, con la duración de toda la espera (`t_espera`) más lo que tardará el clip en golpear (o soltar la flecha).
## La zona es la misma que la del golpe (`_avisar_ataque`); cuando arranca el clip se le ajusta el tiempo. Si la carga se corta, `_physics_process` lo cancela.
func _avisar_carga(t_espera: float, vel_anim: float, momento: float, efecto: Callable) -> void:
	if not AVISAR_CARGA or not AVISAR_ATAQUES:
		return
	_avisar_ataque(efecto, t_espera + _t_hasta_golpe(vel_anim, momento, efecto))
	_aviso_carga = _aviso != null


## Lo que tardará `_iniciar_ataque(vel_anim, momento, efecto)` en llegar al golpe, con sus mismas cuentas (clip, ritmo y el mínimo de AvisoAtaque3D.T_MIN).
func _t_hasta_golpe(vel_anim: float, momento: float, efecto: Callable) -> float:
	var dur: float = pj.duracion("attack") if pj != null else 0.0
	var ini: float = _inicio_clip(efecto, dur, momento)          # 5/12: el arquero empieza el clip más adelante (ARQUERO_CLIP_INICIO)
	if dur <= 0.0:
		dur = T_ANIM_ATAQUE
		vel_anim = 1.0
		momento = 0.3
	var r: float = maxf(ritmo(), 0.01)
	if AVISAR_ATAQUES and efecto != _soltar_flecha and dur / (vel_anim * r) * momento < AvisoAtaque3D.T_MIN:
		vel_anim = dur * momento / (AvisoAtaque3D.T_MIN * r)
	return dur * (momento - ini) / (vel_anim * r)


## 21/11 (Pablo: «quiero que las flechas sean visibles»): la LÍNEA DE MIRA de la flecha que se tensa (`AvisoAtaque3D.linea`): del arco hasta donde se parará, tenue y siguiendo el apuntado (con adelanto en el
## arquero de puesto) hasta los últimos AvisoAtaque3D.T_FIJADO s, y entonces FIJADA: la flecha sale hacia ese punto (`_al_fijar_apunte`), así que quien se aparta a tiempo se libra. `t_suelta` s hasta soltar.
func _poner_linea_de_mira(t_suelta: float, color: Color, halo: float = AvisoAtaque3D.LINEA_HALO_DEFECTO) -> void:
	_quitar_linea()
	_apunte_es_fijo = false
	_apunte_fijado = _apunte_vivo()
	_linea = AvisoAtaque3D.linea(mundo, _origen_flecha(), _apunte_fijado, t_suelta, self, lanz, color, halo)
	if _linea != null:
		_linea.apuntar(_origen_flecha, _apunte_vivo)
		_linea.fijado.connect(_al_fijar_apunte)


func _quitar_linea() -> void:
	if _linea != null and is_instance_valid(_linea):
		_linea.apagar()
	_linea = null


# El frente del clip es +Z. También los puestos deben girar en parado.
func _encarar_tiro(punto: Vector3) -> void:
	var rumbo := punto - _origen_flecha()
	rumbo.y = 0.0
	if rumbo.length_squared() < 0.000001:
		return
	mirada = rumbo.normalized()
	if is_instance_valid(pj):
		pj.mirar(mirada, 1.0)


func _origen_flecha() -> Vector3:
	return position + Vector3(0.0, altura * 0.65, 0.0)


## Adonde apuntaría la flecha ahora mismo: donde ESTÁ la jugadora (con adelanto el arquero de puesto). Si ya no hay jugadora, lo último que se apuntó.
func _apunte_vivo() -> Vector3:
	if jugador == null or not is_instance_valid(jugador):
		return _apunte_fijado
	var destino: Vector3 = jugador.position + Vector3(0.0, 0.8, 0.0)
	return _con_adelanto(_origen_flecha(), destino) if fijo else destino


## La línea se fijó: desde ahora la flecha va a ese punto y el círculo del destino se queda allí (cae donde la suelte, cuando llegue).
func _al_fijar_apunte(punto: Vector3) -> void:
	if arquero:
		_encarar_tiro(punto)
	_apunte_es_fijo = true
	_apunte_fijado = punto
	if _aviso != null and is_instance_valid(_aviso) and jugador != null and is_instance_valid(jugador):
		var t_vuelo: float = maxf(_origen_flecha().distance_to(punto) / VEL_FLECHA, 0.1)
		var resta: float = _linea.queda() if _linea != null and is_instance_valid(_linea) else 0.0
		_aviso.fijar(Vector3(punto.x, jugador.position.y, punto.z), resta + t_vuelo)


## Golpe, parálisis, hielo o muerte: la animación se corta y el golpe/flecha pendiente ya no sale.
func _cancelar_ataque() -> void:
	if _jefe_elem != null and _jefe_elem.en_aliento():
		_jefe_elem.cancelar_aliento()
	if _jefe_elem != null and _jefe_elem._id_barrido >= 0:
		_jefe_elem.cancelar_barrido()
	if _salto != null:
		_salto.cancelar()                          # 5/12: le cortan el salto del loberno (idempotente)
	if _golpe_pendiente:
		_quitar_aviso()
	if _squash_sostenido:
		_squash_sostenido = false                  # C25: le cortaron la pose de carga: se desencoge
		_cancelar_squash()
	# 23/11 (regresión de A5): el golpe seco deja el clip a velocidad 0 (pose de carga congelada) o muy rápida (el tramo del golpe). Si lo cortan ahí (empujón, golpe…),
	# el clip siguiente (empujado, hit) salía congelado o acelerado. Se devuelve el clip a su paso, salvo que lo pare a propósito el hielo o un hitstop.
	if _ataque > 0.0 and _ataque_vel != 1.0 and congelado <= 0.0 and _hitstop <= 0.0 and pj != null and is_instance_valid(pj):
		pj.set_velocidad_animacion(1.0)
	_ataque_vel = 1.0
	_vel_tras_golpe = 0.0
	if _ataque > 0.0:
		_ataque = 0.0
		_t_anim = 0.0
		_ataque_id += 1
		_golpe_pendiente = false


## La flecha sale hacia donde ESTÁ el jugador (o, si la línea de mira ya se fijó, hacia donde la línea apuntaba: lo que se ve es lo que pega) y tarda en llegar: si se ha movido, falla.
func _soltar_flecha() -> void:
	var apunte_fijo: bool = _apunte_es_fijo
	var apunte: Vector3 = _apunte_fijado
	_apunte_es_fijo = false
	# El aviso ignora la profundidad y taparía el tiro frontal durante su fundido.
	if is_instance_valid(_linea):
		_linea.visible = false
	_quitar_linea()
	if not puestos_disparo.is_empty():
		_volver_a_cubierto = true
		_espera_cubierto = 1.4
	if muerto or jugador == null or not is_instance_valid(jugador) or jugador.muerto or stun_timer > 0.0 \
			or interrupcion > 0.0 or congelado > 0.0:
		return
	if fijo and not _ve(ARQUERO_FIJO_ALCANCE):
		_quitar_aviso()
		return
	if CoberturaVapor.oculta(position, jugador.position):
		_quitar_aviso()                                             # R1: se le puso una nube de vapor delante mientras tensaba: la flecha no sale (la que ya voló, sí llega)
		return
	var origen: Vector3 = _origen_flecha()
	var destino: Vector3 = apunte if apunte_fijo else _apunte_vivo()
	_encarar_tiro(destino)
	var bloqueada: bool = not Terreno3D.linea_libre(position, jugador.position)
	var t_vuelo: float = maxf(origen.distance_to(destino) / VEL_FLECHA, 0.1)
	if _aviso != null and is_instance_valid(_aviso):
		if bloqueada:
			_aviso.cancelar()                                   # no va a llegar: que no avise de un golpe que no existe
		else:
			_aviso.fijar(Vector3(destino.x, jugador.position.y, destino.z), t_vuelo)     # C3: cae donde la suelta, cuando llega
	var flecha: Node3D = _crear_flecha()
	mundo.add_child(flecha)
	flecha.position = origen
	flecha.look_at(destino, Vector3.UP)
	if pj != null:
		_ajustar_salida_visual(flecha, pj.soltar_flecha_visual(flecha.global_position))
	flecha.set_meta("tirador", self)          # 5/12 (guardia): quien la tira; una guardia perfecta se la DEVUELVE
	Sfx3D.play(self, "arco")     # 13/11 (inventario SFX): antes no sonaba
	var t: float = t_vuelo
	var tw: Tween = flecha.create_tween()
	if not bloqueada:
		# Por tramos: así nota la burbuja del jugador (si hay lanzador) y cualquier llama que cruce (A2). Sin lanzador antes volaba de golpe.
		tw.tween_method(_vuelo_flecha.bind(flecha, origen, destino), 0.0, 1.0, t)
	else:
		tw.tween_property(flecha, "position", destino, t)
	tw.tween_callback(_flecha_llega.bind(flecha, destino, bloqueada))
	PlayLog.event("flecha_goblin", {"bloqueada": bloqueada})


## Un paso del vuelo de la flecha. Si entra en la burbuja del jugador (16/10, barrera-burbuja) la revienta ahí mismo, en el punto donde la
## toca, y la flecha desaparece sin hacer daño. Va por tramos y no con un solo `tween_property` porque la burbuja SE MUEVE con el jugador.
func _vuelo_flecha(k: float, flecha: Node3D, origen: Vector3, destino: Vector3) -> void:
	if not is_instance_valid(flecha) or flecha.has_meta("parada"):
		return
	var p: Vector3 = origen.lerp(destino, k)
	var anterior: Vector3 = flecha.position
	flecha.position = p
	# B2 de PLAN_COMBATE (22/11, C19): la burbuja y las barreras ya no paran igual todas las flechas: decide la tabla de contacto (`Contacto`). La flecha se quema en el fuego,
	# cae mojada en el agua, se clava en la tierra, rebota en la burbuja (C10)… o la cruza (la flecha ardiendo pasa por el fuego). El muro de viento con cara sigue desviándola.
	if lanz != null and not lanz.burbuja_contiene(p) and not lanz.guardia_contiene(p) and _desviar_flecha(flecha, anterior, destino - origen, p):
		return
	var acc: String = Contacto.flecha_en(lanz, flecha, p, anterior, DANO_FLECHA, mundo) if lanz != null else ""
	if flecha.has_meta("parada"):
		PlayLog.event("flecha_contacto", {"accion": acc})
		return
	else:
		# A2: la flecha es inflamable. Cruzar una llama (fogata, brasero, algo ardiendo) la deja ardiendo; ardiendo, prende lo inflamable que toca.
		if not flecha.has_meta("ardiendo") and _flecha_toca_fuego(p):
			_encender_flecha(flecha)
		if flecha.has_meta("ardiendo"):
			_prender_en(p, RADIO_FLECHA_FUEGO)


func _desviar_flecha(flecha: Node3D, anterior: Vector3, trayectoria: Vector3, contacto: Vector3) -> bool:
	var normal: Vector3 = lanz.normal_rebote_flecha(contacto)
	if normal == Vector3.ZERO:
		return false
	var salida: Vector3 = trayectoria.normalized().bounce(normal)
	flecha.set_meta("parada", true)
	flecha.set_meta("desviada", true)
	flecha.position = anterior
	flecha.look_at(flecha.global_position + salida, Vector3.UP)
	var desvio: Tween = flecha.create_tween()
	desvio.tween_property(flecha, "position", anterior + salida * VEL_FLECHA * 0.2, 0.2)
	desvio.tween_callback(flecha.queue_free)
	return true


## ¿Toca la flecha, en `p`, algo que ESTÁ ARDIENDO y pasa la llama? Objetos (fogata/brasero encendidos, seto en llamas…) y otros enemigos ardiendo.
func _flecha_toca_fuego(p: Vector3) -> bool:
	if not is_inside_tree():
		return false
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(n) and n is Reactivo3D and (n as Reactivo3D).emite_fuego_por_contacto() and (n as Reactivo3D).toca_punto(p, RADIO_FLECHA_FUEGO):
			return true
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n == self or not is_instance_valid(n) or not (n is Combate3D) or not (n as Combate3D).esta_ardiendo():
			continue
		var otro: Combate3D = n
		var q: Vector3 = otro._pos_mundo()
		if Vector2(p.x - q.x, p.z - q.z).length() <= otro._radio_cuerpo() + RADIO_FLECHA_FUEGO and p.y >= q.y and p.y <= q.y + otro.altura:
			return true
	return false


# El dibujo sale de la mano y converge con la trayectoria sin mover la colisión.
static func _ajustar_salida_visual(flecha: Node3D, centro: Vector3) -> void:
	var ajuste := flecha.to_local(centro)
	if ajuste.length_squared() > 0.36 or ajuste.is_zero_approx():
		return
	var salida := flecha.create_tween().set_parallel()
	for hijo in flecha.get_children():
		if hijo is Node3D:
			var reposo: Vector3 = hijo.position
			hijo.position += ajuste
			if hijo is EstelaFlecha3D:
				# La cola crece detrás del culatín sin cruzar la cara al soltar.
				hijo.scale.z = 0.01
				hijo.position.z += LARGO_FLECHA * 0.495
				salida.tween_property(hijo, "scale:z", 1.0, 0.085)
			salida.tween_property(hijo, "position", reposo, 0.085)


## El proyectil del arquero: la flecha de verdad (`arte/equipo/flecha.glb`, la misma que lleva en la mano: 0,6 de largo, punta hacia +Y, centrada)
## dentro de una raíz que vuela con `look_at` (mira por −Z). La pieza va girada −90° en X para que su +Y salga por el −Z de la raíz, y escalada
## para medir LARGO_FLECHA en el mundo (lo que medía la caja de antes), midiendo el GLB por su AABB por si cambia. Si el GLB faltara, caja marrón de respaldo.
func _crear_flecha() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "FlechaGoblin"
	raiz.set_meta("flecha_goblin", true)
	raiz.add_child(EstelaFlecha3D.crear(LARGO_FLECHA * 0.5, 0.95, 0.14, Color("bcefff"), 0.96) if arquero else EstelaFlecha3D.crear(LARGO_FLECHA * 0.5))     # 21/11: la estela clara detrás (Pablo: «quiero que las flechas sean visibles»)
	var pieza: Node3D = Equipo3D.pieza("flecha")
	if pieza == null:
		var mi := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(0.05, 0.05, LARGO_FLECHA)
		mi.mesh = caja
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.62, 0.45, 0.25)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = mat
		raiz.add_child(mi)
		return raiz
	var largo: float = _largo_y(pieza)
	var k: float = LARGO_FLECHA / largo if largo > 0.001 else 1.0
	pieza.transform = Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0.0, 0.0)).scaled_local((Vector3(1.75, 1.0, 1.75) if arquero else Vector3.ONE) * k), Vector3.ZERO)
	if arquero:
		_contraste_flecha(pieza)
	raiz.add_child(pieza)
	return raiz


# Coordenadas de flecha.glb: la punta está en +Y. Alternar valores claros
# y oscuros deja ver la dirección tanto sobre hierba como sobre piedra.
# El fuego sustituye el material completo al prender.
static var _material_flecha: ShaderMaterial

static func _contraste_flecha(pieza: Node3D) -> void:
	for malla: MeshInstance3D in pieza.find_children("*", "MeshInstance3D", true, false):
		if _material_flecha == null:
			var base := malla.get_active_material(0) as StandardMaterial3D
			if base == null:
				continue
			var shader := Shader.new()
			shader.code = """
shader_type spatial;
render_mode unshaded;
uniform sampler2D madera : source_color;
varying float eje;
void vertex() {
	eje = VERTEX.y;
}
void fragment() {
	vec3 original = texture(madera, UV).rgb;
	float frente = max(dot(normalize(NORMAL), VIEW), 0.0);
	vec3 luz = vec3(0.56, 0.86, 1.0);
	vec3 oscuro = vec3(0.009, 0.018, 0.048);
	vec3 color = mix(oscuro, luz, smoothstep(0.33, 0.62, frente));
	if (eje > 0.115) {
		color = oscuro + original * 0.38;
		if (eje > 0.245 || (eje < 0.173 && eje > 0.15)) {
			color += luz * 0.85;
		}
	} else if (eje < -0.125) {
		color = original * 0.55 + luz * 0.22;
	}
	ALBEDO = color;
}
"""
			_material_flecha = ShaderMaterial.new()
			_material_flecha.shader = shader
			_material_flecha.set_shader_parameter("madera", base.albedo_texture)
		malla.material_override = _material_flecha


## Largo en Y (en el espacio local de `pieza`) de la unión de las AABB de sus mallas.
static func _largo_y(pieza: Node3D) -> float:
	var y0: float = INF
	var y1: float = -INF
	for n in pieza.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null:
			continue
		var caja: AABB = (pieza.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb() \
			if pieza.is_inside_tree() else (_rel(pieza, mi) * mi.mesh.get_aabb())
		y0 = minf(y0, caja.position.y)
		y1 = maxf(y1, caja.end.y)
	return y1 - y0 if y1 > y0 else 0.0


## Transformada de `n` respecto a `raiz` (ambos fuera del árbol), encadenando padres.
static func _rel(raiz: Node3D, n: Node3D) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != raiz:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


## Deja la flecha ardiendo: lo dice la marca `ardiendo` (la leen `_flecha_llega` y las pruebas) y se ve naranja con brillo en todas sus mallas.
func _encender_flecha(flecha: Node3D) -> void:
	flecha.set_meta("ardiendo", true)
	var mallas: Array[Node] = flecha.find_children("*", "MeshInstance3D", true, false)
	if flecha is MeshInstance3D:
		mallas.append(flecha)
	for n in mallas:
		var mi: MeshInstance3D = n
		var m := StandardMaterial3D.new()
		m.albedo_color = COLOR_FLECHA_ARDIENDO
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.emission = COLOR_FLECHA_ARDIENDO
		m.emission_energy_multiplier = 2.0
		mi.material_override = m


## Prende lo inflamable (objetos) cuyo cuerpo toca el punto `p` con un radio `radio`. Lo usa la flecha ardiendo, en vuelo y al impactar.
func _prender_en(p: Vector3, radio: float) -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(n) and n is Reactivo3D and (n as Reactivo3D).can_burn() and (n as Reactivo3D).toca_punto(p, radio):
			(n as Reactivo3D).ignite(p)


func _flecha_llega(flecha: Node3D, destino: Vector3, bloqueada: bool) -> void:
	var ardiendo: bool = false
	if is_instance_valid(flecha):
		if flecha.has_meta("desviada"):
			return
		var parada: bool = flecha.has_meta("parada")
		ardiendo = flecha.has_meta("ardiendo")
		flecha.queue_free()
		if parada:
			return
	if bloqueada or jugador == null or not is_instance_valid(jugador) or jugador.muerto:
		return
	Sfx.play_en(self, "flecha_clava", destino)     # 13/11 (inventario SFX): antes no sonaba
	var dx: float = jugador.position.x - destino.x
	var dz: float = jugador.position.z - destino.z
	if Vector2(dx, dz).length() <= RADIO_IMPACTO_FLECHA and absf(jugador.position.y + 0.8 - destino.y) < Terreno3D.ALTO_NIVEL:
		golpe_sumicio(jugador, DANO_FLECHA, position, "fuego" if ardiendo else "flecha")
		if ardiendo:
			# A2: el impacto de una flecha ardiendo QUEMA. El jugador aún no tiene quemadura propia: si algún día define `quemar(segundos)`, se llama aquí.
			if jugador.has_method("quemar"):
				jugador.call("quemar", QUEMA_CONTACTO)
			flecha_ardiente_impacta.emit(jugador)
			_prender_en(destino, RADIO_FLECHA_FUEGO)


func _conectar_corte() -> void:
	_conectar(true)


## Comparar la vida antes y después excluye esquivas, guardia, invulnerabilidad y barreras.
static func golpe_sumicio(j: Jugador3D, cantidad: float, desde: Vector3, tipo: String) -> void:
	var antes := j.vida
	j.recibir_dano(cantidad, desde)
	if tipo != "" and j.vida < antes:
		_trazo_impacto(j, j.global_position + Vector3.UP * 0.53, j.position - desde, tipo, (antes - j.vida) / maxf(Estado.i().vida_max, 1.0))


static func _trazo_impacto(blanco: Node3D, punto: Vector3, dir: Vector3, tipo: String, fraccion: float) -> void:
	if fraccion <= 0.0 or not blanco.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var cam := blanco.get_viewport().get_camera_3d()
	if cam == null or not cam.is_position_in_frustum(punto):
		return
	var ahora := Engine.get_physics_frames()
	if ahora < int(blanco.get_meta("siguiente_trazo", 0)):
		return
	blanco.set_meta("siguiente_trazo", ahora + maxi(1, roundi(Engine.physics_ticks_per_second * 0.10)))
	ImpactoSumicio.new().iniciar(blanco, punto, dir, tipo, fraccion, Sensacion3D.ACTIVA)


func _conectar(corte_frontal: bool = false) -> void:
	if _cv2 != null:
		_cv2.al_conectar()                          # 6/11: el mordisco del canouro (12 de daño; si la burbuja lo para, rebota y se aturde)
		return
	if muerto or jugador == null or not is_instance_valid(jugador) or stun_timer > 0.0 or interrupcion > 0.0 \
			or congelado > 0.0:
		return
	Sfx3D.play(self, "maza_impacto")     # 13/11 (inventario SFX): antes no sonaba (el arma al conectar)
	var en_alcance: bool = _dist(jugador.position) <= RANGO_ATAQUE + 0.5
	if corte_frontal:
		var rel: Vector3 = jugador.position - position
		var delante: float = rel.dot(mirada)
		var lado: float = absf(rel.dot(Vector3(-mirada.z, 0.0, mirada.x)))
		en_alcance = delante >= 0.0 and delante <= RANGO_ATAQUE + 0.5 and lado <= ANCHO_CORTE_ASESINO
	if en_alcance and absf(jugador.position.y - position.y) < Terreno3D.ALTO_NIVEL * 0.9:
		var tipo := ""
		if is_instance_valid(pj) and pj.id in Pj3D.SUMICIOS:
			tipo = "espada" if pj.id == "goblin_espadachin" else ("dagas" if pj.id == "goblin_asesino" else "maza")
		golpe_sumicio(jugador, DANO_GOLPE, position, tipo)


func _dist(p: Vector3) -> float:
	return Vector2(p.x - position.x, p.z - position.z).length()


## 11/12 (MS-341) · SALIR AL ENCUENTRO. Lo arranca `salir_al_encuentro`; lo mueve `_process` mientras `saliendo` o `plantado`.
func salir_al_encuentro(a: Vector3) -> void:
	if muerto or jugador == null or not is_instance_valid(jugador):
		return
	saliendo = true
	sale_a = a
	_t_sale = 0.0
	_cancelar_ataque()
	flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0), "!", Color(1, 0.85, 0.2))
	Sfx3D.play(self, snd_alerta)
	PlayLog.event("goblin_sale_al_encuentro", {"distancia": snappedf(_dist(jugador.position), 0.1)})


func _salir(delta: float) -> void:
	var hacia_ella: Vector3 = jugador.position - position if jugador != null and is_instance_valid(jugador) else mirada
	hacia_ella.y = 0.0
	if hacia_ella.length() > 0.05:
		mirada = hacia_ella.normalized()
	if saliendo:
		_t_sale += delta
		var d: Vector3 = sale_a - position
		d.y = 0.0
		# Llega a su sitio, se atasca, o le pegan por el camino: se planta (si le pegaron, sin pausa: ya está en la pelea).
		if d.length() <= 0.35 or _t_sale >= SALE_MAX_S or health < vida_max - 0.01:
			saliendo = false
			plantado = SALE_PAUSA if health >= vida_max - 0.01 else 0.0
			moviendo = 0
		else:
			moviendo = 2
			_v_avance = v_base("run") * vel_mult()
			_modo_marcha = ""
			var paso: Vector3 = _dir_hacia(sale_a, delta) * _v_avance * delta
			if _marcha != null:
				paso = _marcha.paso_suave(paso, delta)
			_mover_paso(paso, false, true)
			return
	plantado = maxf(0.0, plantado - delta)
	moviendo = 0
	if plantado > 0.0:
		return
	# Fin de la pausa: a pelear, como si la hubiera visto (y sin rendirse por distancia, como los de `carga`).
	objetivo = jugador
	ultima_pos = jugador.position if jugador != null and is_instance_valid(jugador) else position
	vista_perdida = 0.0
	estado = "persigue"
	acosa = true
	investiga = maxf(investiga, 6.0)


## D2: hacia dónde andar para llegar a `meta`. Si la línea recta está libre (la misma que usa para VER), va derecho como siempre. Si no (un muro, un río, un
## escalón de dos niveles en medio), sigue la ruta por casillas de `Caminos3D`: la recalcula cada PERIODO_CAMINO s, o al cambiar de casilla la meta, o si se sale
## de su ruta. Sin ruta (no hay camino, o es el elemental, que no cabe por los pasos de una casilla) devuelve la recta, que es lo que hacía antes.
func _dir_hacia(meta: Vector3, delta: float) -> Vector3:
	var recto: Vector3 = meta - position
	recto.y = 0.0
	if recto.length() < 0.0001:
		return Vector3.ZERO
	recto = recto.normalized()
	if elemental:
		_ruta.clear()
		return recto
	var muros: Dictionary = _obstaculos_ruta(meta)          # 21/11: barreras de la jugadora (RODEA_MUROS) y casillas con fuego (si lo teme)
	var muro_en_medio: bool = not muros.is_empty() and _celdas_entre(position, meta, muros)
	if _forzar_ruta <= 0.0 and not muro_en_medio and Terreno3D.linea_libre(position, meta) and Caminos3D.recta_andable(position, meta):
		_ruta.clear()
		return recto
	var d: Vector3 = _seguir_ruta(meta, recto, muros, delta)
	if _ruta.is_empty() and muro_en_medio and _celdas_entre(position, meta, _fuego_aqui()):
		return Vector3.ZERO                  # 21/11: el fuego tapa el único paso: espera a que se apague (si no, andaría hacia él, huiría y volvería sin parar)
	return d


## 21/11 · ¿Rodea las barreras vivas de la jugadora? El modo táctico siempre; el resto si RODEA_MUROS (el elemental no: las embiste).
func _rodea_muros() -> bool:
	return lanz != null and is_instance_valid(lanz) and (combate_tactico or (RODEA_MUROS and not elemental))


## 21/11 · ¿Le da miedo el fuego? (ver MIEDO_FUEGO)
func teme_fuego() -> bool:
	return MIEDO_FUEGO and not sin_miedo_fuego and not elemental and not muerto and not fijo and not inmune_a("calor") and not inmune_a("fuego")


## 21/11 · Casillas con fuego del mundo, Vector2i -> FUEGO_PELIGRO / FUEGO_FUENTE. Se calcula una vez por fotograma de física para todos los enemigos (`olvidar_fuego` lo fuerza).
##   peligro: zonas vivas de fuego o magma del lanzador (`_zonas_v2`) y objetos ARDIENDO (`Reactivo3D`: seto, tronco, barril…)
##   fuente:  braseros y fogatas encendidos (arden pero no se propagan) y el suelo QUEMADA. La lava no hace falta: ya bloquea sus casillas.
static func celdas_de_fuego(arbol: SceneTree, l: Lanzador3D) -> Dictionary:
	var f: int = Engine.get_physics_frames()
	if f == _fuego_frame:
		return _fuego_cache
	_fuego_frame = f
	var r: Dictionary = {}
	if Terreno3D.estados != null and RODEA_SUELO_QUEMADO:
		for c in Terreno3D.estados.celdas(EstadosSuelo3D.QUEMADA):
			r[c] = FUEGO_FUENTE
	if arbol != null:
		for n in arbol.get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
			if not is_instance_valid(n) or not (n is Reactivo3D) or not (n as Node).is_inside_tree():
				continue
			var o: Reactivo3D = n
			if o.estado == Reactivo3D.EstadoObj.ARDIENDO:
				r[Terreno3D.celda_de(o.global_position)] = FUEGO_PELIGRO
			elif o.esta_ardiendo():
				var c2: Vector2i = Terreno3D.celda_de(o.global_position)
				if int(r.get(c2, 0)) < FUEGO_FUENTE:
					r[c2] = FUEGO_FUENTE
	if l != null and is_instance_valid(l):
		for z in l._zonas_v2:
			if is_instance_valid(z) and not (z as Node).is_queued_for_deletion() and ZONAS_QUE_ARDEN.has(String(z.elemento)) and float(z.vida) > 0.0:
				for c3 in (z.celdas as Dictionary):
					r[c3] = FUEGO_PELIGRO
	_fuego_cache = r
	return r


## 21/11 · Que la próxima consulta de `celdas_de_fuego` vuelva a mirar el mundo (las pruebas encienden algo y preguntan en el mismo fotograma).
static func olvidar_fuego() -> void:
	_fuego_frame = -1


func _fuego_aqui() -> Dictionary:
	if not teme_fuego() or not is_inside_tree():
		return {}
	return celdas_de_fuego(get_tree(), lanz)


## 21/11 · Obstáculos para la ruta hacia `meta`: barreras de la jugadora (si las rodea) + casillas con fuego (si lo teme). Nunca su casilla ni la de la meta (si no, no habría ruta).
func _evita_corriente() -> bool:
	return not elemental and not inmune_a("rayo") and not inmune_a("electricidad")


func _peligro_suelo(c: Vector2i) -> bool:
	var e := Terreno3D.estados
	if e == null:
		return false
	if EstadosSuelo3D.interacciones and _evita_corriente() and e.tiene(c,EstadosSuelo3D.ELECTRIFICADA):
		return true
	return (EstadosSuelo3D.interacciones or EstadosSuelo3D.ascuas_demo) and teme_fuego() and e.tiene(c,EstadosSuelo3D.ASCUAS)


func _reaccion_suelo() -> void:
	var e := Terreno3D.estados
	var todo := EstadosSuelo3D.interacciones
	if not (todo or EstadosSuelo3D.ascuas_demo or EstadosSuelo3D.busca_charco) or muerto or e==null or not Terreno3D.hay_mundo():
		return
	reaccion_en_celda(e,Terreno3D.celda_de(position),todo,todo or EstadosSuelo3D.ascuas_demo,todo or EstadosSuelo3D.busca_charco)


## Los escenarios independientes tienen su propio suelo y reloj.
func reaccion_en_celda(e: EstadosSuelo3D, c: Vector2i, corriente_y_hielo: bool = true, con_ascuas: bool = true, con_charco: bool = true) -> void:
	if muerto or e==null:
		return
	var corriente := e.tiene(c,EstadosSuelo3D.ELECTRIFICADA)
	if corriente_y_hielo and corriente and not _pisaba_corriente and _evita_corriente():
		_aturdir(maxf(stun_timer,0.65))
	_pisaba_corriente = corriente
	var hielo := e.tiene(c,EstadosSuelo3D.HELADA)
	if corriente_y_hielo and hielo and not _pisaba_hielo and not fijo and not elemental and not inmune_a("frio") and moviendo>0:
		patinar(mirada)
	_pisaba_hielo = hielo
	if con_ascuas and e.tiene(c,EstadosSuelo3D.ASCUAS) and not elemental and not inmune_a("calor") and not inmune_a("fuego"):
		prender_por_contacto()
	elif con_charco and quemando>0 and not arde_siempre and not elemental and not corriente and not hielo and e.tiene(c,EstadosSuelo3D.MOJADA):
		quemando = 0
		mojado = maxf(mojado,2)
		_reaccionar(Mundo3D.R_APAGADO_AGUA)
		e.mantener(c,EstadosSuelo3D.VAPOR)


func _charco_seguro(c: Vector2i) -> bool:
	var e := Terreno3D.estados
	return e.tiene(c,EstadosSuelo3D.MOJADA) and not e.tiene(c,EstadosSuelo3D.HELADA) and not e.tiene(c,EstadosSuelo3D.ELECTRIFICADA) and not e.tiene(c,EstadosSuelo3D.ASCUAS) and not _fuego_aqui().has(c) and not _es_agua_honda(c)


func _buscar_agua(delta: float, vel: float) -> bool:
	if not (EstadosSuelo3D.interacciones or EstadosSuelo3D.busca_charco) or quemando<=0 or arde_siempre or not teme_fuego() or Terreno3D.estados==null:
		_buscar_charco_s = 0
		return false
	_buscar_charco_s -= delta
	var desde := Terreno3D.celda_de(position)
	if _buscar_charco_s<=0:
		_buscar_charco_s = 0.45
		_charco_refugio = Vector2i(-1,-1)
		var mejor := 7
		var candidatas: Array[Vector2i] = []
		for c: Vector2i in Terreno3D.estados.celdas(EstadosSuelo3D.MOJADA):
			if c!=desde and desde.distance_squared_to(c)<=16 and _charco_seguro(c):
				candidatas.append(c)
		candidatas.sort_custom(func(a: Vector2i,b: Vector2i): return desde.distance_squared_to(a)<desde.distance_squared_to(b))
		for i in range(mini(3,candidatas.size())):
			var destino := candidatas[i]
			var obstaculos := _obstaculos_ruta(Terreno3D.centro_de(destino))
			var camino := Caminos3D.camino(desde,destino,obstaculos)
			if camino.size()>=2 and camino.size()<mejor:
				mejor = camino.size()
				_charco_refugio = destino
	if _charco_refugio.x<0 or not _charco_seguro(_charco_refugio):
		return false
	var dir := _dir_hacia(Terreno3D.centro_de(_charco_refugio),delta)
	if dir.is_zero_approx():
		return false
	_cancelar_ataque()
	moviendo = 2
	mirada = dir
	_v_avance = v_base("run")*vel
	return _mover_paso(dir*_v_avance*delta,false,true)


func _obstaculos_ruta(meta: Vector3) -> Dictionary:
	var muros: Dictionary = lanz.muros_tacticos() if _rodea_muros() else {}
	var fuego: Dictionary = _fuego_aqui()
	var e := Terreno3D.estados
	var corriente := EstadosSuelo3D.interacciones and e!=null and e.cuantas(EstadosSuelo3D.ELECTRIFICADA)>0 and _evita_corriente()
	var ascuas := e!=null and e.cuantas(EstadosSuelo3D.ASCUAS)>0 and teme_fuego()
	if fuego.is_empty() and not corriente and not ascuas:
		return muros
	var r: Dictionary = muros.duplicate()
	r.merge(fuego)
	if corriente:
		for c in e.celdas(EstadosSuelo3D.ELECTRIFICADA):
			r[c] = true
	if ascuas:
		for c in e.celdas(EstadosSuelo3D.ASCUAS):
			r[c] = true
	r.erase(Terreno3D.celda_de(position))
	r.erase(Terreno3D.celda_de(meta))
	return r


## 21/11 · ¿Cruza el CUERPO que va en recta de `a` a `b` alguna de `celdas` (sin contar la de salida)? Como `Lanzador3D.muro_entre`, pero más fino (cada 0,1 casilla) y con el ancho del cuerpo
## (la recta y dos paralelas a ±radio): con muestras cada 0,25 casilla y sin ancho, una recta que rozaba la esquina de una casilla con fuego pasaba por libre, el goblin iba derecho, chocaba con el
## borde y se asustaba.
func _celdas_entre(a: Vector3, b: Vector3, celdas: Dictionary) -> bool:
	if celdas.is_empty():
		return false
	var d := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var largo: float = d.length()
	if largo < 0.0001:
		return false
	var lado: Vector3 = Vector3(-d.z, 0.0, d.x) / largo * _radio_cuerpo()
	var pasos: int = maxi(1, ceili(largo / (Terreno3D.casilla * 0.1)))
	var inicio: Vector2i = Terreno3D.celda_de(a)
	for i in range(1, pasos + 1):
		var p: Vector3 = a.lerp(b, float(i) / pasos)
		for q: Vector3 in [p, p + lado, p - lado]:
			var c: Vector2i = Terreno3D.celda_de(q)
			if c != inicio and celdas.has(c):
				return true
	return false


## 21/11 · Hacia dónde huir del fuego PELIGROSO a menos de RADIO_MIEDO_FUEGO: la suma de los «lejos de» cada casilla, pesados por lo cerca que está. ZERO = nada que temer.
func direccion_huida() -> Vector3:
	var fuego: Dictionary = _fuego_aqui()
	if fuego.is_empty():
		return Vector3.ZERO
	var r := Vector3.ZERO
	for c in fuego:
		if int(fuego[c]) < FUEGO_PELIGRO:
			continue
		var d: Vector3 = position - Terreno3D.centro_de(c)
		d.y = 0.0
		var l: float = d.length()
		if l > RADIO_MIEDO_FUEGO:
			continue
		if l < 0.05:
			d = -mirada if mirada.length() > 0.01 else Vector3(1, 0, 0)        # en el centro mismo del fuego: hacia atrás
			l = 0.05
		r += d / l * ((RADIO_MIEDO_FUEGO - l) / RADIO_MIEDO_FUEGO + 0.05)
	r.y = 0.0
	return r.normalized() if r.length() > 0.001 else Vector3.ZERO


## 21/11 · HUIR DEL FUEGO. true = este fotograma huye (y `_ia` no hace nada más). Sin atacar, corriendo en sentido contrario; si choca, prueba de lado.
func _huir_del_fuego(delta: float, vel: float) -> bool:
	if not teme_fuego():
		_huida = 0.0
		return false
	var lejos: Vector3 = direccion_huida()
	if lejos != Vector3.ZERO:
		if _huida <= 0.0:
			texto("¡Fuego!", COLOR_LLAMARADA, 0.4)
			PlayLog.event("enemigo_huye_fuego", {"nombre": nombre})
		_huida = HUIDA_MIN_S
		_dir_huida = lejos
	elif _huida > 0.0:
		_huida -= delta
	if _huida <= 0.0:
		return false
	_cancelar_ataque()
	_carga = 0.0
	_en_rango = false
	_modo_marcha = ""
	moviendo = 2
	_v_avance = v_base("run") * vel * VEL_HUIDA_MULT
	mirada = _dir_huida
	var paso: Vector3 = _dir_huida * _v_avance * delta
	if not _mover_paso(paso):
		var lado := Vector3(-_dir_huida.z, 0.0, _dir_huida.x)
		if not _mover_paso(lado * paso.length()):
			_mover_paso(-lado * paso.length())
	return true


## 21/11 · ATASCO: si el paso real es mucho menor que el pedido durante ATASCO_S s, sigue la ruta por casillas ATASCO_RUTA_S s (un barril o un arbusto en la recta).
func _medir_atasco(antes: Vector3, paso: Vector3, delta: float) -> void:
	var pedido: float = Vector2(paso.x, paso.z).length()
	if pedido < 0.0001:
		_t_atasco = 0.0
		return
	var hecho: float = Vector2(position.x - antes.x, position.z - antes.z).length()
	if hecho < pedido * ATASCO_AVANCE:
		_t_atasco += delta
		if _t_atasco >= ATASCO_S and _forzar_ruta <= 0.0:
			_forzar_ruta = ATASCO_RUTA_S
			_t_ruta = 0.0                        # que la ruta se calcule ya
			_t_atasco = 0.0
	else:
		_t_atasco = 0.0


## La mitad de `_dir_hacia` que sigue (y recalcula cuando toca) la ruta por casillas hasta `meta`, sin mirar si la recta está libre: ya lo decidió quien llama (13/11, tarea 19: la patrulla
## decide con SU punto y no debe repetir la prueba con otro, que a veces sí encuentra la recta libre rozando una esquina). `recto` = la dirección directa a la meta (lo que devuelve si no hay ruta).
func _seguir_ruta(meta: Vector3, recto: Vector3, muros: Dictionary, delta: float) -> Vector3:
	var c_ini: Vector2i = Terreno3D.celda_de(position)
	var c_fin: Vector2i = Terreno3D.celda_de(meta)
	_t_ruta -= delta
	var pos_en_ruta: int = _ruta.find(c_ini)
	# Sin ruta (no la hay) también espera al periodo: si no, la buscaría en cada fotograma.
	if _t_ruta <= 0.0 or _revision_pasos != Caminos3D.revision_pasos or c_fin != _ruta_meta or muros != _ruta_muros or (pos_en_ruta == -1 and not _ruta.is_empty()):
		_ruta = Caminos3D.camino(c_ini, c_fin, muros)
		_revision_pasos = Caminos3D.revision_pasos
		_ruta_muros = muros
		_ruta_meta = c_fin
		_t_ruta = PERIODO_CAMINO
		rutas_calculadas += 1
		pos_en_ruta = 0
	if _ruta.is_empty():
		return recto
	if pos_en_ruta == -1 or pos_en_ruta >= _ruta.size() - 1:
		return recto                       # ya está en la última casilla: el tramo final es en recta
	var sig: Vector3 = Terreno3D.centro_de(_ruta[pos_en_ruta + 1])
	var d: Vector3 = sig - position
	d.y = 0.0
	return d.normalized() if d.length() > 0.0001 else recto


## ¿Ve al jugador? Distancia + línea de visión (árboles, muros y torres de tierra la cortan).
## `motivo_no_ve` deja dicho por qué no (diagnóstico de las pruebas; "" cuando ve).
func _ve(radio: float) -> bool:
	if jugador == null or not is_instance_valid(jugador) or jugador.muerto:
		motivo_no_ve = "sin_objetivo"
		return false
	if cegado > 0.0:
		motivo_no_ve = "cegado"
		return false                  # B2: el vapor lo ciega; sin esto seguiría persiguiendo a quien ya no ve (todos los tipos pasan por aquí)
	if Terreno3D.estados != null and (Terreno3D.estados.oculta_vision(Terreno3D.celda_de(position)) or Terreno3D.estados.oculta_vision(Terreno3D.celda_de(jugador.position))):
		motivo_no_ve = "vapor_extremo"
		return false                  # B3: una nube de vapor en su casilla o en la de ella corta la vista (el cegado de B2 es del enemigo; esto, del lugar)
	if _dist(jugador.position) > radio:
		motivo_no_ve = "lejos"
		return false
	# F4: en una zona con OSCURIDAD solo ve a la jugadora a ≤ `vista_enemigo_casillas` (3), salvo que su casilla esté iluminada (fuego, rayo, esporas: `Mundo3D.iluminar`).
	if EstadoZona3D.actual != null:
		var zona: Array = Mundo3D.estado_zona(Terreno3D.celda_de(position))
		if zona.has("oscuridad") and not Mundo3D.iluminada(Terreno3D.celda_de(jugador.position)):
			if _dist(jugador.position) > EstadoZona3D.numero(zona, "vista_enemigo_casillas") * Terreno3D.casilla:
				motivo_no_ve = "oscuridad"
				return false
	if _jefe_elem != null and _jefe_elem.columna_que_la_esconde() != null:
		motivo_no_ve = ""
		return true                                     # 2/12 (Pablo, MS-206): ve a la jugadora escondida tras una columna del puzle (si no, la perdería de vista y no pegaría)
	if not Terreno3D.linea_libre(position, jugador.position) and (_jefe_elem == null or not _jefe_elem.ve_tras_raices(jugador.position)):
		motivo_no_ve = "pared"
		return false
	if CoberturaVapor.oculta(position, jugador.position):
		motivo_no_ve = "vapor_intermedio"
		return false                                    # R1: una nube de vapor de suelo ENTRE los dos (opción de laboratorio `CoberturaVapor.activa`) también corta la vista
	motivo_no_ve = ""
	return true


## Un goblin no sube ni nada: casillas a nivel 0 y que no sean agua. Desliza por los ejes.
## `empujado` = el paso lo da un empuje (no sus piernas): entonces el agua honda deja de ser pared y lo que lo lleve dentro lo hunde (ver `_puede_estar`).
## `por_ruta` (D2) = el paso sigue la ruta de `Caminos3D`: entonces puede cambiar de nivel (±1) hacia una casilla DE LA RUTA, que es lo que la ruta ya ha
## decidido que se puede subir/bajar. Sin eso, el goblin seguiría sin poder escalar un escalón aunque el camino pasara por él.
func _mover_paso(paso: Vector3, empujado: bool = false, por_ruta: bool = false) -> bool:
	if paso.length() < 0.0001:
		return false
	if _jefe_elem != null and not empujado:
		paso = _jefe_elem.paso_pesado(paso, 0.0)      # 2/12 (Pablo): el jefe anda con inercia (acelera, remata el paso, giro limitado; ElementalJefe)
	for v in [paso, Vector3(paso.x, 0.0, 0.0), Vector3(0.0, 0.0, paso.z)]:
		var vv: Vector3 = v
		if vv.length() < 0.0001:
			continue
		var destino: Vector3 = position + vv
		if _puede_estar(destino, empujado, por_ruta):
			if not empujado and get_physics_process_delta_time() > 0.0:
				tick_marcha = Engine.get_physics_frames()
				velocidad_marcha = vv / get_physics_process_delta_time()
			position.x = destino.x
			position.z = destino.z
			if empujado and Choques.CAIDAS and _cae_desde == -INF and _cae_a_sima() and position.y - Terreno3D.y_superficie(position) > Choques.H_CAIDA:
				_cae_desde = position.y               # 22/12: lo han tirado por el borde de una terraza
				_vy_cae = 0.0
				_dir_cae = vv.normalized()
			return true
	return false


func _puede_estar(p: Vector3, empujado: bool = false, por_ruta: bool = false) -> bool:
	return _puede_estar_desde(position, p, empujado, por_ruta)


## 28/10 · A2: `_puede_estar` mirando desde una posición cualquiera `desde` (la del cuerpo, o la simulada de `prever_empuje`): una sola regla para el paso real y la previsión.
func _puede_estar_desde(desde: Vector3, p: Vector3, empujado: bool = false, por_ruta: bool = false) -> bool:
	var c: Vector2i = Terreno3D.celda_de(p)
	if _rodea_muros() and c != Terreno3D.celda_de(desde) and lanz.muros_tacticos().has(c):
		return false
	# 21/11: con sus piernas no entra en una casilla con fuego si lo teme (empujado, sí). Salir de una, siempre.
	if not empujado and c != Terreno3D.celda_de(desde) and (_peligro_suelo(c) or _fuego_aqui().has(c)):
		return false
	# A3: un cuerpo EMPUJADO entra en el agua honda no helada (no hay suelo que lo frene: por eso se hunde en `_ajustar_al_suelo`). Con sus piernas, nunca:
	# por eso esta salida va antes de las comprobaciones de suelo y solo existe con `empujado`. Misma regla de agua que el jugador usa para nadar (`_es_agua_honda`).
	if empujado and c != Terreno3D.celda_de(desde) and _es_agua_honda(c):
		return true
	# 19/12/2026 (tierra_identidad, lámina 8 «Empujar a la sima», aceptada): igual con la SIMA: un cuerpo empujado entra en el vacío y cae (`_ajustar_al_suelo`). Jefes y gólem, no.
	if empujado and c != Terreno3D.celda_de(desde) and _es_sima(c) and _cae_a_sima():
		return true
	if elemental and not _cabe_con_cuerpo(p, desde):
		return false
	# 20/10 (Pablo: colisiones cercanas al modelo y no a la cuadrícula): como el jugador, en una casilla bloqueada cuya forma real se conoce («parcial»: un barril,
	# una roca, un arbusto) solo choca contra esa forma, no contra la casilla entera. Sin forma conocida (agua, muro, telaraña…) sigue siendo la casilla.
	var parcial: bool = Terreno3D.es_parcial(c)
	if c == Terreno3D.celda_de(desde):
		if parcial and Terreno3D.choca_huella(c, p) and not Terreno3D.choca_huella(c, desde):
			return false
		return Terreno3D.en_mapa(c)
	if parcial and Terreno3D.choca_huella(c, p):
		return false
	# Se mueve por SU nivel (el de la casilla donde está): a nivel 0 es lo de siempre; en una terraza (Terra Fina) recorre la
	# terraza y puede bajar, pero no sube: pisable con `sube = false` y tope = su nivel.
	var nivel: int = Terreno3D.altura_en(Terreno3D.celda_de(desde))
	# D2: siguiendo la ruta, una casilla de la ruta que está a ±1 nivel SÍ se pisa (misma regla de arista que usó el A*). La altura de los pies la pone
	# `_ajustar_al_suelo` (sube de golpe con el bloque; baja a 6 u/s), por eso aquí no se exige el `y_pies` de abajo.
	if por_ruta and not elemental and _ruta.has(c):
		var nc: int = Terreno3D.altura_en(c)
		if absi(nc - nivel) <= Caminos3D.SALTO_MAX and Terreno3D.pisable(c, nc, false, nc, false, parcial):
			return true
	# 22/12/2026 (caídas): a un cuerpo empujado no lo para el borde de una terraza.
	if empujado and Choques.CAIDAS and _cae_a_sima():
		var abajo: int = Terreno3D.altura_en(c)
		if desde.y - Terreno3D.y_superficie(p) > Choques.H_CAIDA and Terreno3D.pisable(c, abajo, false, abajo, false, parcial):
			return true
	# 22/12/2026 (cuestas): por la rampa se cambia de nivel andando, y un empujón también lo sube por ella.
	if Cuestas.activo and absf(Terreno3D.y_superficie(p) - desde.y) <= 0.6 and Terreno3D.pisable(c, Terreno3D.altura_en(c), false, Terreno3D.altura_en(c), false, parcial):
		return true
	if not Terreno3D.pisable(c, nivel, false, nivel, false, parcial):
		return false
	# Un escalón (del puente al suelo) se sube; un bloque no.
	var y_destino := Terreno3D.y_pies(c)
	if Terreno3D.perfil_relieve.is_valid():
		y_destino = Terreno3D.y_superficie(p)
	return absf(y_destino - desde.y) <= 0.6


## 9.13: el elemental mide 2,5 u de alto y su cuerpo (cápsula) tiene un radio de ~1 u, casi media casilla (la casilla mide 2,3).
## `_puede_estar` solo miraba la casilla del CENTRO, así que el centro podía llegar al borde de una pared y el cuerpo se le metía
## un radio entero en los árboles del borde (medido: el modelo con los brazos abiertos mide ±1,2 u). Aquí se comprueban cuatro
## puntos a un radio del centro (±X, ±Z): si alguno entra en una casilla NUEVA que no se pisa, no se avanza. Si ya estaba
## metido (un nivel que lo coloca pegado a una pared), se le deja salir: solo se rechaza ENTRAR en una casilla bloqueada.
## Solo el elemental: los goblins miden 0,32 de radio y no tenían el problema. Efecto de diseño: con 2,06 u de cuerpo, un hueco
## de una casilla (2,3) como la puerta de la sala solo lo cruza si va centrado; en la práctica se queda en su sala.
func _cabe_con_cuerpo(p: Vector3, desde: Vector3 = Vector3.INF) -> bool:
	if desde == Vector3.INF:
		desde = position
	var r: float = 0.7 * altura / ELEM_ALTO_REF
	for o in [Vector3(r, 0.0, 0.0), Vector3(-r, 0.0, 0.0), Vector3(0.0, 0.0, r), Vector3(0.0, 0.0, -r)]:
		var nueva: Vector2i = Terreno3D.celda_de(p + o)
		if nueva == Terreno3D.celda_de(desde + o):
			continue                                   # no cambia de casilla por ese lado: nada que comprobar
		if not Terreno3D.pisable(nueva, 0, false, 0, false):
			return false
	return true


## ¿Es agua HONDA para hundirse? La regla con la que el jugador nada (`Terreno3D.se_nada`: agua de verdad, no helada, y no el canal de ruinas que se vadea) más,
## si hay simulación, que la profundidad llegue a UMBRAL_NADO (una cuenca con un charquito es `es_agua` pero no se nada). Un puente («b») nunca es agua.
func _es_agua_honda(c: Vector2i) -> bool:
	if not Terreno3D.en_mapa(c) or Terreno3D.letra_de(c) == "b" or not Terreno3D.se_nada(c):
		return false
	return Terreno3D.agua_sim == null or Terreno3D.agua_sim.se_nada_en(c)


## 19/12/2026 (lámina 8): casilla de SIMA: vacío del mapa sin losa ni relleno encima.
func _es_sima(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and Terreno3D.es_vacio(c) and not Terreno3D.plataformas_tierra.has(c)


## ¿Este cuerpo cae a la sima si lo empujan? Todos menos el elemental (también el jefe) y el gólem, que se plantan en el borde.
func _cae_a_sima() -> bool:
	return not elemental and _jefe_elem == null and not (self is Golem3D)


func _ajustar_al_suelo(delta: float) -> void:
	var c: Vector2i = Terreno3D.celda_de(position)
	if _es_sima(c) and _cae_a_sima():
		_caer_a_sima(c)
		return
	if Terreno3D.es_agua(c):
		# A3: agua honda sin hielo bajo los pies (lo empujaron, el hielo se derritió, el agua subió): se hunde. El hielo sigue sosteniendo (con él `es_agua` es falso).
		if _es_agua_honda(c):
			_hundirse(c)
			return
		# Agua baja (no se nada): se le fue el suelo (hielo derretido): vuelve a su puesto, sin daño
		position = Vector3(casa.x, Terreno3D.y_pies(Terreno3D.celda_de(casa)), casa.z)
		estado = "patrulla"
		objetivo = null
		return
	var suelo := Terreno3D.y_superficie(position) if Terreno3D.perfil_relieve.is_valid() else Terreno3D.y_pies(c)
	if _cae_desde > -INF:
		_caer_de_nivel(suelo, delta)
		return
	if Terreno3D.altura_en(c) > 0:
		# Le han levantado un bloque debajo: sube con él
		position.y = suelo
		return
	position.y = move_toward(position.y, suelo, 6.0 * delta)


## 22/12/2026 (caídas, `Choques.CAIDAS`): lo han tirado por el borde de una terraza. Cae con la gravedad de la jugadora; abajo se hace daño por cada nivel, se queda aturdido y
## le hace daño a quien tuviera debajo.
func _caer_de_nivel(suelo: float, delta: float) -> void:
	_vy_cae += Choques.G_CAIDA * delta
	stun_timer = maxf(stun_timer, 0.1)
	position.y = maxf(position.y - _vy_cae * delta, suelo)
	if position.y > suelo + 0.001:
		return
	var h: float = _cae_desde - suelo
	_cae_desde = -INF
	_vy_cae = 0.0
	var n: int = Choques.niveles(h)
	if n < 1:
		return
	caidas_nivel += 1
	stun_timer = maxf(stun_timer, Choques.T_ATURDE_CAIDA)
	_cancelar_ataque()
	Choques.suena_caida(self, 1)
	var dados: int = Choques.aplastar(self, position, 1, h, _dir_cae)
	PlayLog.event("enemigo_cae", {"nombre": nombre, "niveles": n, "aplasta": dados})
	receive_damage(Choques.DANO_CAIDA * float(n))


## Pasa de volar a levantarse y de levantarse a nada cuando acaba cada clip (el tiempo se para mientras está congelado, como su animación).
func _avanzar_empujado(delta: float) -> void:
	if _fase_empuje == FASE_NINGUNA or congelado > 0.0:
		return
	_t_fase_empuje -= delta
	if _t_fase_empuje > 0.0:
		return
	if _fase_empuje == FASE_VOLANDO:
		_fase_empuje = FASE_LEVANTANDOSE
		_t_fase_empuje = pj.duracion("levantarse") if pj != null and is_instance_valid(pj) else 0.0
		pj.animacion_actual = ""
	else:
		_fase_empuje = FASE_NINGUNA
		_t_fase_empuje = 0.0


func _animar() -> void:
	if _jefe_elem != null and (_jefe_elem.de_rodillas() or _jefe_elem.en_aliento() or _jefe_elem._id_barrido >= 0):
		return
	pj.ritmo = ritmo()          # un solo punto: Pj3D multiplica por él todos los clips que no pidan lo contrario
	if _fase_empuje != FASE_NINGUNA:
		anim_orden = ""                 # el "hit" de este mismo golpe no pisa el vuelo
		if congelado > 0.0:
			pj.set_velocidad_animacion(0.0)
			return
		pj.set_velocidad_animacion(1.0, false)          # el vuelo va con la física del empuje: sin ritmo
		pj.jugar("empujado" if _fase_empuje == FASE_VOLANDO else "levantarse", true)
		if _fase_empuje == FASE_LEVANTANDOSE:
			pj.mirar(_dir_previa, 0.02)         # se gira poco a poco a su postura de antes mientras se incorpora
		return
	# 16/12 (Kimodo, tanda 1; MS-451 «faltaría una animación de quemándose»): al PRENDERSE se sacude el fuego a palmadas (rol `quemarse`, 1,5 s) y se para mientras
	# tanto (`interrupcion`). Solo si no está atacando ni cargando, como el `hit` de los tics de quemadura: el fuego no le corta un ataque que ya ha empezado.
	var ardiendo: bool = quemando > 0.0 and not muerto
	if ardiendo and not _quemaba and (anim_orden == "" or anim_orden == "hit") and _ataque <= 0.0 and _carga <= 0.0 and not _golpe_pendiente and not _aviso_carga \
			and stun_timer <= 0.0 and congelado <= 0.0 and pj.duracion(ROL_QUEMARSE) > 0.0:
		anim_orden = ROL_QUEMARSE
		interrupcion = maxf(interrupcion, pj.duracion(ROL_QUEMARSE) / ritmo())
	_quemaba = ardiendo
	if anim_orden == "hit" and _t_anim > 0.0 and pj.animacion_actual == ROL_QUEMARSE:
		anim_orden = ""                 # los tics de la quemadura no cortan la sacudida (el `hit` de un golpe de verdad, tampoco: dura 1,5 s y ya está parado)
	if anim_orden != "":
		var orden: String = anim_orden
		anim_orden = ""
		pj.animacion_actual = ""
		if orden == "cast":
			pj.set_velocidad_animacion(1.0)
			pj.jugar(orden, true)
		elif orden == "attack":
			pj.set_velocidad_animacion(_ataque_vel)
			pj.jugar(orden, true, 1.0, _ataque_desde)       # 5/12: el arquero empieza el clip por ARQUERO_CLIP_INICIO
			_ataque_desde = 0.0
		elif orden == Escudo3D.ROL_MANO_QUEMADA or orden == ROL_QUEMARSE:
			pj.set_velocidad_animacion(1.0)
			pj.jugar(orden, true)
			_t_anim = maxf(_t_anim, pj.duracion(orden) / ritmo())        # sin esto el aturdimiento lo pasaría a reposo en el fotograma siguiente
		else:
			pj.set_velocidad_animacion(1.0)
			pj.jugar(orden)
		if orden == "hit":
			_t_anim = maxf(_t_anim, 0.35 / ritmo())
	# Seguir el mismo blanco que la flecha, incluido el adelanto, hasta la fijación.
	if arquero and (_carga > 0.0 or (_ataque > 0.0 and _golpe_pendiente)):
		_encarar_tiro(_apunte_fijado if _apunte_es_fijo else _apunte_vivo())
	if _t_anim > 0.0:
		return
	if congelado > 0.0:
		pj.set_velocidad_animacion(0.0)          # congelado: se queda en la pose a propósito
		return
	if stun_timer > 0.0:
		# Aturdido: sin esto se quedaba en el último fotograma de attack/cast; pasa a reposo. 16/12: con clip de aturdido (Kimodo), se tambalea en bucle.
		pj.set_velocidad_animacion(1.0)
		pj.jugar(ROL_ATURDIDO if pj.duracion(ROL_ATURDIDO) > 0.0 else "idle")
		return
	pj.set_velocidad_animacion(1.0)
	if _marcha != null and moviendo > 0:
		# 4/11: el animal elige clip y velocidad de reproducción para su avance real (sin patinar) y gira con velocidad angular máxima
		_marcha.animar_andar(_v_avance, _modo_marcha)
		if mirada.length() > 0.01:
			pj.mirar(_marcha.rumbo_vec(), 0.05)
		return
	if _jefe_elem != null and moviendo == 0 and _jefe_elem.deslizando():
		moviendo = 1                              # 2/12 (Pablo): el jefe remata el paso con inercia: el clip de andar sigue hasta que se para
	if elemental and moviendo == 1:
		# Pies resbalando: el clip `walk` (5,5 s) a velocidad 1 va más lento que el suelo. Se acelera lo justo.
		var dur: float = pj.duracion("walk")
		if dur > 0.0:
			var vel_real: float = VEL_PERSEGUIR * ELEM_VEL * vel_mult() * (ELEM_FURIA_VEL if enfurecido() else 1.0)
			pj.set_velocidad_animacion(clampf(vel_real * dur / ELEM_ZANCADA_WALK, 0.5, 2.5))
			if _jefe_elem != null:
				pj.set_velocidad_animacion(_jefe_elem.vel_anim(dur))      # 2/12 (Pablo): la del jefe sigue su velocidad real (inercia) y su zancada grande
	var clip_andar: String = "run" if moviendo == 2 else "walk"
	if es_goblin:
		# 11/12 · filtro de locomoción estable: se calcula el clip deseado como siempre, pero solo se cambia del que está puesto si se mantiene LOCO_CAMBIO_MIN s.
		var puesto: String = pj.animacion_actual
		var deseado: String = "idle"
		if moviendo > 0:
			# 28/10 · sin patinar: el clip va a lo que pide el suelo (u/s reales, con ritmo y estados) · duración / zancada medida (ZANCADA_GOBLIN). Sin ritmo extra: ya va incluido en `_v_avance`.
			# 11/12: histéresis walk↔run: se pasa a run por encima de umbral·1,08 y se vuelve a walk por debajo de umbral·0,92 (según el clip puesto).
			var corriendo: bool = puesto == "run"
			var umbral: float = umbral_correr() * (1.0 - LOCO_HISTERESIS if corriendo else 1.0 + LOCO_HISTERESIS)
			deseado = "run" if _v_avance > umbral and not arquero else "walk"     # 6/12 (Pablo): el arquero solo anda
			if estado == "persigue" and pj.id == "goblin_warrior_chibi":
				deseado = "walk02"
		if deseado == puesto or not LOCO_CLIPS.has(puesto):
			_loco_deseado = ""                               # sin cambio, o se viene de attack/hit/cast/empujado/aturdido (o de "": primer fotograma): entra al instante
			_t_loco = 0.0
		else:
			var espera: float = LOCO_ARRANQUE if puesto == "idle" else (LOCO_PARADA if deseado == "idle" else LOCO_CAMBIO_MIN)
			if deseado != _loco_deseado:
				_loco_deseado = deseado
				_t_loco = 0.0
			else:
				_t_loco += _dt_anim
			if _t_loco >= espera - 0.0001:
				_loco_deseado = ""
				_t_loco = 0.0
			else:
				deseado = puesto                             # se sigue con el confirmado mientras tanto
		clip_andar = deseado
		if deseado != "idle":
			var dur_c: float = pj.duracion(deseado)
			var zanc: float = zancada_goblin(deseado)
			if dur_c > 0.0 and zanc > 0.0:
				# parado (`moviendo` 0) y sosteniendo el clip de andar: `_v_avance` se queda con el valor del último paso, así que el clip baja a su mínimo hasta que pase LOCO_PARADA
				var v_clip: float = _v_avance if moviendo > 0 else 0.0
				pj.set_velocidad_animacion(clampf(v_clip * dur_c / zanc, CLIP_ANDAR_MIN, CLIP_ANDAR_MAX), false)
		pj.jugar(deseado)
	else:
		match moviendo:
			0:
				pj.jugar("idle")
			_:
				pj.jugar(clip_andar)
	if mirada.length() > 0.01 and (moviendo > 0 or estado == "persigue"):
		pj.mirar(_marcha.rumbo_vec() if _marcha != null else mirada, 0.05)


## 4/11 · cada fotograma tras la IA: el giro del cuerpo con velocidad angular máxima, la cabeza que sigue a la presa y el fin del ataque (retirada de la hiena).
func _actualizar_marcha(delta: float) -> void:
	if _ataque_visto > 0.0 and _ataque <= 0.0:
		_marcha.al_acabar_ataque()
	_ataque_visto = _ataque
	var presa: Vector3 = jugador.position if jugador != null and is_instance_valid(jugador) else position
	_marcha.actualizar(delta, self, mirada, presa, objetivo != null and not muerto, _v_avance if moviendo > 0 else 0.0)


## =====================================================================================================
##  Aspecto: tinte por material y barra de vida
## =====================================================================================================

## Empieza un destello (tarea H, 31/10). `el` = elemento que lo tiñe ("" = blanco puro, "piedra" = gris corto del gólem); `debil` = golpe de su elemento débil (más largo y fuerte);
## `continuo` = daño que no es golpe (quemadura, veneno, pulsos: tinte del elemento sin fase blanca). Un destello nuevo sustituye al que hubiera, salvo que uno continuo
## no pisa un golpe en curso. Con DESTELLO_GOLPE = 0 los golpes no destellan.
func iniciar_destello(el: String, debil: bool, continuo: bool = false) -> void:
	var dur: float = DESTELLO_DANO if continuo else (DESTELLO_DEBIL if debil else DESTELLO_GOLPE)
	if dur <= 0.0 or (DESTELLO_GOLPE <= 0.0 and not continuo):
		return
	if continuo and _destello > 0.0 and not _destello_continuo:
		return
	_destello = dur
	_destello_total = dur
	_destello_el = el
	_destello_debil = debil
	_destello_continuo = continuo


func _color_destello(el: String) -> Color:
	if el == "piedra":
		return COLOR_FLASH_PIEDRA
	if el == "veneno":
		return Color(0.55, 0.9, 0.35)
	if el == "fuego" and elemental and ELEMENTAL_V2:
		return COLOR_FLASH_FUEGO_ELEM                 # ELEMENTAL V2: su punto débil se ve en rojo anaranjado puro (el naranja aclarado de los demás tiraba a amarillo claro)
	return (COLORES[el] as Color).lerp(Color.WHITE, 0.35) if COLORES.has(el) else Color.WHITE


## Qué toca pintar ahora: [color, energía], según el tiempo transcurrido del destello. Sin sensación, o sin elemento (golpe F): blanco de siempre.
func _destello_fase() -> Array:
	var blanco: Array = [Color.WHITE, 1.0]
	if not Sensacion3D.ACTIVA or _destello_el == "":
		return blanco
	if _destello_el == "piedra":
		return [COLOR_FLASH_PIEDRA, 1.0]
	if _destello_continuo:
		var cc: Color = _color_destello(_destello_el)
		return blanco if cc == Color.WHITE else [cc, ENERGIA_FLASH_CONTINUO]
	var fuego_elem: bool = _destello_el == "fuego" and elemental and ELEMENTAL_V2        # sin fase blanca: solo rojo/naranja
	if not COLORES.has(_destello_el) or (_destello_total - _destello < T_FLASH_BLANCO and not fuego_elem):
		return blanco
	var energia: float = ENERGIA_FLASH_DEBIL if _destello_debil else ENERGIA_FLASH
	if T_FLASH_FUNDIDO > 0.0 and _destello < T_FLASH_FUNDIDO:
		energia *= _destello / T_FLASH_FUNDIDO
	return [_color_destello(_destello_el), energia]


## Destello: albedo negro + emisión de `color` a `energia`, así la textura del modelo no se ve (el tinte ×2,2 de antes la dejaba asomar). Al apagarlo se devuelve la emisión que cada
## material tenía. Se llama cada fotograma desde _dibujar_estado; solo toca la emisión de los materiales cuando cambian el color o la energía (el albedo negro sí, porque
## _aplicar_tinte lo repinta cada fotograma).
func _destello_pintar(activo: bool, color: Color = Color.WHITE, energia: float = 1.0) -> void:
	if activo == _flash_blanco:
		if activo:
			var cambia: bool = not color.is_equal_approx(_flash_color) or not is_equal_approx(energia, _flash_energia)
			if cambia:
				_flash_color = color
				_flash_energia = energia
			for m in _materiales:
				var mat3: StandardMaterial3D = m as StandardMaterial3D
				if is_instance_valid(mat3):
					mat3.albedo_color = Color.BLACK    # _aplicar_tinte lo acaba de repintar con el tinte
					if cambia:
						mat3.emission = color
						mat3.emission_energy_multiplier = energia
		return
	_flash_blanco = activo
	if activo:
		_flash_color = color
		_flash_energia = energia
		_emision_previa.clear()
		for m in _materiales:
			var mat: StandardMaterial3D = m as StandardMaterial3D
			if not is_instance_valid(mat):
				_emision_previa.append(null)
				continue
			_emision_previa.append([mat.emission_enabled, mat.emission, mat.emission_energy_multiplier])
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = energia
			mat.albedo_color = Color.BLACK
	else:
		for i in range(_materiales.size()):
			var mat2: StandardMaterial3D = _materiales[i] as StandardMaterial3D
			if not is_instance_valid(mat2) or i >= _emision_previa.size() or _emision_previa[i] == null:
				continue
			var e: Array = _emision_previa[i]
			mat2.emission_enabled = bool(e[0])
			mat2.emission = e[1]
			mat2.emission_energy_multiplier = float(e[2])
		_emision_previa.clear()


func _aplicar_tinte(c: Color) -> void:
	for i in range(_materiales.size()):
		var m: StandardMaterial3D = _materiales[i]
		if is_instance_valid(m):
			var b: Color = _bases[i]
			m.albedo_color = Color(b.r * c.r, b.g * c.g, b.b * c.b, b.a)


func _actualizar_rastros(delta: float, ocultar: bool) -> void:
	_raices_pies = FeedbackReaccion3D.atadura(self, _raices_pies, 0.0 if ocultar else enraizado, delta)
	_burbujas = FeedbackReaccion3D.rastro(self, _burbujas, FeedbackReaccion3D.Rastro.VENENO, 0.0 if ocultar else envenenado, delta)
	_derrape = FeedbackReaccion3D.rastro(self, _derrape, FeedbackReaccion3D.Rastro.PATINA, 0.0 if ocultar else patina, delta, _dir_patina)


func _dibujar_estado(delta: float) -> void:
	var c: Color = tinte
	if congelado > 0.0:
		c = c.lerp(Color(0.6, 0.9, 1.4), 0.7)
	elif quemando > 0.0:
		# Con la envoltura de ArdiendoToy el cuerpo ya brilla solo: el tinte pasa a un rojo-naranja más oscuro (el de antes, melocotón claro, lavaba la capa de llamas y tiraba a pálido)
		c = c.lerp(TINTE_ARDIENDO if ArdiendoToy.envuelve(self) else Color(1.5, 0.7, 0.4), 0.5 + 0.3 * sin(Time.get_ticks_msec() * 0.02))
	elif mojado > 0.0:
		c = c.lerp(Color(0.6, 0.75, 1.2), 0.45)
	if _jefe_elem != null and _jefe_elem.fase == 3 and not is_instance_valid(_jefe_elem.corteza):
		c = c.lerp(Color(0.74 + 0.14 * sin(Time.get_ticks_msec() * 0.005), 0.24, 0.10), 0.72)
	elif _t_conjuro > 0.0:
		c = c.lerp(Color(0.8, 1.55, 0.85), 0.35 + 0.15 * sin(Time.get_ticks_msec() * 0.012))
	_aplicar_tinte(c)
	if _destello > 0.0:
		var fase: Array = _destello_fase()
		_destello_pintar(true, fase[0], float(fase[1]))
	else:
		_destello_pintar(false)

	var fr: float = clampf(health / vida_max, 0.0, 1.0)
	_barra_destello = maxf(0.0, _barra_destello - delta)
	_perdida_espera = maxf(0.0, _perdida_espera - delta)
	if fr >= _vida_mostrada:
		_vida_mostrada = fr                                   # curarse: sin trozo blanco
	elif _perdida_espera <= 0.0:
		_vida_mostrada = lerpf(_vida_mostrada, fr, clampf(8.0 * delta, 0.0, 1.0))
	_poner_barra(_barra_vida, fr)
	_poner_barra(_barra_perdida, _vida_mostrada)
	(_barra_vida.material_override as StandardMaterial3D).albedo_color = Color.WHITE if _barra_destello > 0.0 else \
		(Color(0.35, 0.9, 0.4) if fr > 0.5 else (Color(1.0, 0.8, 0.25) if fr > 0.25 else Color(1.0, 0.3, 0.25)))
	# Con la vida llena la barra no se ve (solo el rombo de su debilidad); aparece con el primer daño. El elemental ya las tiene ocultas.
	# 1/12: el goblin asesino oculto (AsesinoSigilo) no enseña barra, rombo, nombre ni iconos: lo delatarían.
	var oculto_sigilo: bool = _sigilo != null and _sigilo.oculto() and not muerto
	if stun_timer <= 0.0:
		_aturdido_por_rayo = false
	if enraizado > 0.0 or envenenado > 0.0 or patina > 0.0 or _raices_pies != null or _burbujas != null or _derrape != null:
		_actualizar_rastros(delta, oculto_sigilo or muerto)
	if cegado > 0.0 or _velo_ojos != null:
		_velo_ojos = FeedbackReaccion3D.ceguera(self, _velo_ojos, altura, _salto_y, 0.0 if oculto_sigilo or muerto else cegado, delta)
	if stun_timer > 0.0 or _mareo != null:
		var alto_mareo := altura + (0.63 if health < vida_max or _barra_t > 0.0 else 0.32)
		_mareo = FeedbackReaccion3D.mareo(self, _mareo, alto_mareo + _salto_y, 0.0 if oculto_sigilo or muerto else stun_timer, delta)
	if not elemental and not muerto:
		var ver: bool = (fr < 0.999 or _barra_destello > 0.0) and not oculto_sigilo
		for n in [_barra_fondo, _barra_perdida, _barra_vida]:
			(n as Node3D).visible = ver
	if _sigilo != null:
		_marca_debil.visible = not oculto_sigilo
	if _salto != null:
		# La información de combate no debe tapar al loberno durante el vuelo.
		var y_barra := altura + ALTO_BARRA_EXTRA + _salto_y
		for pieza in [_barra_fondo, _barra_vida, _barra_perdida, _marca_debil]:
			pieza.position.y = y_barra
		_nombre_etiqueta.position.y = y_barra + 0.14
		for icono in _iconos_estado:
			icono.letra.position.y = y_barra - ICONO_BAJADA
			icono.barra.position.y = y_barra - ICONO_BAJADA - 0.1
	_nombre_etiqueta.visible = _barra_t > 0.0 and not elemental and not oculto_sigilo
	_actualizar_iconos_estado(not elemental and (fr < 0.999 or _barra_destello > 0.0) and not oculto_sigilo)
	if elemental:
		_actualizar_barra_jefe(fr)


func _poner_barra(mi: MeshInstance3D, fr: float) -> void:
	var q: QuadMesh = mi.mesh as QuadMesh
	var ancho: float = maxf(ANCHO_BARRA * fr, 0.0001)
	q.size = Vector2(ancho, ALTO_BARRA * (0.66 if mi != _barra_fondo else 1.0))
	q.center_offset = Vector3(-ANCHO_BARRA * 0.5 + ancho * 0.5, 0.0, 0.0)


func _construir_barra() -> void:
	var alto: float = altura + ALTO_BARRA_EXTRA
	_barra_fondo = _quad(Color(0, 0, 0, 0.8), 0, alto)
	_barra_perdida = _quad(Color(1, 1, 1, 0.55), 1, alto)
	_barra_vida = _quad(Color(0.35, 0.9, 0.4), 2, alto)
	_barra_fondo.mesh = _quad_mesh()
	var q: QuadMesh = _barra_fondo.mesh as QuadMesh
	q.size = Vector2(ANCHO_BARRA + 0.04, ALTO_BARRA + 0.03)
	q.center_offset = Vector3.ZERO
	_marca_debil = Label3D.new()
	_marca_debil.text = "◆"
	_marca_debil.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marca_debil.no_depth_test = true
	_marca_debil.pixel_size = 0.004
	_marca_debil.font_size = 40
	_marca_debil.outline_size = 8
	_marca_debil.modulate = COLORES.get(debil, Color.WHITE)
	_marca_debil.position = Vector3(ANCHO_BARRA * 0.5 + 0.13, alto, 0.0)
	add_child(_marca_debil)
	_nombre_etiqueta = Label3D.new()
	_nombre_etiqueta.text = "Loberno" if pj != null and pj.id == "loberno" and nombre == "Goblin guerrero" else nombre
	_nombre_etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nombre_etiqueta.no_depth_test = true
	_nombre_etiqueta.pixel_size = 0.0035
	_nombre_etiqueta.font_size = 36
	_nombre_etiqueta.outline_size = 8
	_nombre_etiqueta.position = Vector3(0.0, alto + 0.14, 0.0)
	_nombre_etiqueta.visible = false
	add_child(_nombre_etiqueta)
	_construir_iconos_estado(alto)


## B2: los huecos de los iconos (letra + barra de tiempo), ocultos, bajo la barra de vida.
func _construir_iconos_estado(alto: float) -> void:
	_iconos_estado.clear()
	for i in range(MAX_ICONOS_ESTADO):
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.pixel_size = 0.0035
		l.font_size = ICONO_TAM_FUENTE
		l.outline_size = 10
		l.visible = false
		l.position = Vector3(0.0, alto - ICONO_BAJADA, 0.0)
		add_child(l)
		var b := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(ICONO_BARRA_ANCHO, 0.025)
		b.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.no_depth_test = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.render_priority = 3
		b.material_override = m
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		b.position = Vector3(0.0, alto - ICONO_BAJADA - 0.1, 0.0)
		add_child(b)
		_iconos_estado.append({"letra": l, "barra": b, "id": ""})


## B2: los estados activos, en el orden de ICONOS_ESTADO, con su fracción de tiempo restante (0..1). Solo lee. Lo usan el dibujo y las pruebas.
func estados_activos() -> Array:
	var r: Array = []
	for d in ICONOS_ESTADO:
		var t: float = float(get(String(d["var"])))
		var id: String = String(d["id"])
		if t > 0.0:
			_estado_visto_max[id] = maxf(float(_estado_visto_max.get(id, 0.0)), t)
			r.append({"id": id, "tiempo": t, "fraccion": clampf(t / maxf(float(_estado_visto_max[id]), 0.001), 0.0, 1.0), "icono": d})
		else:
			_estado_visto_max.erase(id)
	return r


## B2: pinta los iconos. `barra_visible`: ¿se ve la barra de vida? (con ICONOS_ESTADO_SIEMPRE = false solo entonces).
func _actualizar_iconos_estado(barra_visible: bool) -> void:
	if _iconos_estado.is_empty():
		return
	var activos: Array = estados_activos() if (not muerto and not elemental and (ICONOS_ESTADO_SIEMPRE or barra_visible)) else []
	# El reloj de aturdimiento también se usa para los golpes físicos. Solo el rayo lleva la E.
	if not _aturdido_por_rayo and not activos.is_empty() and activos.back()["id"] == "electrificado":
		activos.pop_back()
	var n: int = mini(activos.size(), MAX_ICONOS_ESTADO)
	for i in range(_iconos_estado.size()):
		var h: Dictionary = _iconos_estado[i]
		var l: Label3D = h["letra"]
		var b: MeshInstance3D = h["barra"]
		if i >= n:
			l.visible = false
			b.visible = false
			h["id"] = ""
			continue
		var a: Dictionary = activos[i]
		var d: Dictionary = a["icono"]
		var x: float = (float(i) - float(n - 1) * 0.5) * ICONO_SEPARACION
		var col: Color = d["color"]
		l.text = String(d["simbolo"] if ICONOS_CON_SIMBOLOS else d["letra"])
		l.modulate = col
		l.outline_modulate = Color(0.05, 0.05, 0.08, 1.0)
		l.position.x = x
		l.visible = true
		var fr: float = float(a["fraccion"])
		var q: QuadMesh = b.mesh as QuadMesh
		q.size = Vector2(maxf(ICONO_BARRA_ANCHO * fr, 0.002), 0.025)
		q.center_offset = Vector3(-ICONO_BARRA_ANCHO * 0.5 + q.size.x * 0.5, 0.0, 0.0)
		(b.material_override as StandardMaterial3D).albedo_color = col
		b.position.x = x
		b.visible = true
		h["id"] = String(a["id"])


## Los ids de los iconos que se ven AHORA (las pruebas).
func iconos_estado_visibles() -> Array:
	var r: Array = []
	for h in _iconos_estado:
		if (h["letra"] as Label3D).visible:
			r.append(String(h["id"]))
	return r


func _quad_mesh() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(ANCHO_BARRA, ALTO_BARRA)
	return q


func _quad(color: Color, prioridad: int, alto: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _quad_mesh()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.render_priority = prioridad
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, alto, 0)
	add_child(mi)
	return mi


## =====================================================================================================
##  ELEMENTAL DE BOSQUE (8/10): usa el mismo cuerpo que un goblin (barra, efectos, empuje) con reglas propias.
##  Por qué aquí y no en un archivo nuevo: comparte con Combate3D todo el combate (daño, ataque bloqueante, muerte, botín); un
##  archivo aparte habría duplicado esa lógica o obligado a abrir Combate3D a herencia.
## =====================================================================================================

func _preparar_elemental() -> void:
	snd_alerta = ""
	snd_golpe = ""                 # EB03: crepita mientras arde; no suena a carne.
	snd_paso = "elemental_paso"
	zancada_sonido = 1.8
	var sonido: Node3D = preload("res://presentacion/sonido_elemental_3d.gd").new()
	sonido.name = "SonidoElemental"
	add_child(sonido)
	vida_max = ELEM_VIDA
	masa = 3.3
	defensa = Dano.DEF_ELEMENTAL
	health = ELEM_VIDA
	nombre = "Elemental del bosque"
	debil = "fuego"
	resiste = ""
	oro = ELEM_ORO
	tabla_botin = "elemental"
	_alto_base = altura
	for n in [_barra_fondo, _barra_perdida, _barra_vida, _marca_debil, _nombre_etiqueta]:
		if n != null:
			(n as Node3D).visible = false       # su barra es la grande de la pantalla
	_construir_barra_jefe()



## Escala de las medidas del elemental respecto a su altura de referencia (1,7 u).
## Incluye el crecimiento del agua, porque el puño y el alcance crecen con el cuerpo.
func _k_ref() -> float:
	return altura / ELEM_ALTO_REF


## 7/12 (Pablo, opción A de ESCALA_MAPAS_Y_ARENAS): escala del PUÑETAZO (alcance, ancho, aviso, fuego del suelo y distancia a la que empieza a pegar). Igual que `_k_ref()` en el elemental
## normal; en el jefe la fija ElementalJefe (`k_golpe`): más corta que su cuerpo y sin crecer con el agua. Cápsula, brotes y enredaderas siguen con `_k_ref()`.
func _k_puno() -> float:
	if _jefe_elem != null:
		return _jefe_elem.k_golpe()
	return _k_ref()


## --- AGUA: lo cura y lo agranda una sola vez ---
func _limite_cura_elemental() -> float:
	return _jefe_elem.limite_cura() if _jefe_elem != null else vida_max


func _agua_elemental() -> void:
	if ELEMENTAL_V2:
		_t_regado = ELEM_REGADO_VENTANA            # ELEMENTAL V2: queda regado: un golpe de hielo en los próximos s lo congela (decidir_golpe)
	var recuperada := minf(ELEM_CURA_AGUA, maxf(0.0, _limite_cura_elemental() - health))
	health += recuperada
	_barra_t = TIEMPO_BARRA
	if recuperada >= 1.0:
		texto("+%d" % int(recuperada), Color(0.5, 1.0, 0.6))
	PlayLog.event("elemental_agua", {"vida": snappedf(health, 0.1), "crece": not _ya_crecio})
	if _ya_crecio:
		return
	_ya_crecio = true
	_potenciado = true
	Sfx3D.play(self, "elemental_crecer")
	_cambiar_tamano(_alto_base * ELEM_ESCALA_AGUA)


## --- FUEGO sobre el potenciado: le quita el tamaño ---
func _encoger() -> void:
	_potenciado = false
	texto("¡Encoge!", COLORES["fuego"], 0.3)
	_cambiar_tamano(_alto_base)


func _cambiar_tamano(alto_final: float) -> void:
	var tw: Tween = create_tween()
	tw.tween_method(_poner_alto, altura, alto_final, 0.8)


func _poner_alto(a: float) -> void:
	if not is_instance_valid(pj):
		return
	pj.set_alto(a)
	altura = a
	if _col != null:
		_col.scale = Vector3.ONE * (a / _alto_base)


func _efectos_elemental(delta: float) -> void:
	_cd_conjuro = maxf(0.0, _cd_conjuro - delta)
	_t_conjuro = maxf(0.0, _t_conjuro - delta)
	var cura: float = 0.0
	if _t_conjuro > 0.0 and _jefe_elem == null:
		cura += ELEM_CURA_CONJURO
	var vivas: Array = []
	for v in _vides:
		if is_instance_valid(v):
			vivas.append(v)
			var e: Enredadera3D = v
			if e.fase == Enredadera3D.Fase.VIVA:
				if _jefe_elem == null or not _jefe_elem.enredadera_cortada(e):      # 1/12 (jefe): un muro de fuego entre los dos corta la cura
					cura += ELEM_CURA_ENREDADERA
				if (e.global_position - position).length() > ELEM_VINCULO:
					e.deshacer()                 # se ha alejado demasiado de quien la conjuró
	_vides = vivas
	if cura > 0.0 and health < _limite_cura_elemental():
		health = minf(_limite_cura_elemental(), health + cura * delta)
	if ELEMENTAL_V2:
		_t_regado = maxf(0.0, _t_regado - delta)
		_tirantes_elemental()
		_raices_elemental(delta)
		var furioso: bool = enfurecido()
		if furioso and not _furia_vista:
			Sfx3D.play(self, "elemental_furia")
			texto("¡Enfurece!", Color(1.0, 0.35, 0.15), 0.3)
		_furia_vista = furioso


## ELEMENTAL V2 · 2. ¿Está enfurecido? Mientras arde (y solo mientras): ×ELEM_FURIA_VEL de velocidad, ×ELEM_FURIA_DESCANSO de descanso entre puñetazos y su puñetazo prende la hierba.
func enfurecido() -> bool:
	return ELEMENTAL_V2 and elemental and (quemando > 0.0 or (_jefe_elem != null and _jefe_elem.fase == 3)) and not muerto


## ELEMENTAL V2 · 6. Su puñetazo lo ha parado la barrera de la jugadora: se queda aturdido ELEM_BARRERA_ATURDE s. Es el único aturdimiento que admite (`_ia` lo respeta con `_aturdido_v2`).
func _aturdir_barrera() -> void:
	_aturdido_v2 = true
	_aturdir(ELEM_BARRERA_ATURDE)
	texto_grande("¡Aturdido!", Color(0.9, 0.9, 1.0), 0.2)
	_cancelar_raices()
	PlayLog.event("elemental_aturdido_barrera", {"s": ELEM_BARRERA_ATURDE})


## ELEMENTAL V2 · 5. Un tirante verde por cada enredadera VIVA (la que lo cura): se crea cuando la enredadera termina de brotar y se quita cuando arde, se deshace o muere el elemental.
func _tirantes_elemental() -> void:
	var vivos: Dictionary = {}
	if not muerto:
		for v in _vides:
			if is_instance_valid(v) and (v.fase == Enredadera3D.Fase.VIVA or (_jefe_elem != null and v.fase == Enredadera3D.Fase.BROTANDO)) and (_jefe_elem == null or not _jefe_elem.enredadera_cortada(v)):       # 1/12 (jefe): sin tirante si un muro de fuego corta la cura
				vivos[(v as Node).get_instance_id()] = v
	for id in _tirantes.keys():
		if not vivos.has(id) or not is_instance_valid(_tirantes[id]):
			if is_instance_valid(_tirantes[id]):
				(_tirantes[id] as Node).queue_free()
			_tirantes.erase(id)
	for id in vivos.keys():
		if not _tirantes.has(id) and mundo != null and is_instance_valid(mundo):
			_tirantes[id] = TiranteEnredadera3D.crear(mundo, vivos[id] as Node3D, self)


## Cuántos tirantes hay ahora (las pruebas: uno por enredadera viva).
func n_tirantes() -> int:
	var n: int = 0
	for id in _tirantes:
		if is_instance_valid(_tirantes[id]) and not (_tirantes[id] as Node).is_queued_for_deletion():
			n += 1
	return n


## ELEMENTAL V2 · 1. RAÍCES BAJO LA JUGADORA. Cada fotograma: cuenta atrás de la recarga y del aviso; si toca y ella está lejos, las marca.
func _raices_elemental(delta: float) -> void:
	_cd_raices = maxf(0.0, _cd_raices - delta)
	if _t_raices > 0.0:
		if congelado > 0.0 or stun_timer > 0.0 or muerto:
			_cancelar_raices()                     # un conjuro a medias se corta si lo congelan o lo aturden
			return
		_t_raices -= delta
		if _t_raices <= 0.0:
			_t_raices = 0.0
			_brotar_raices()
		return
	if _cd_raices <= 0.0 and _quiere_raices():
		_lanzar_raices()


## ¿Marca raíces ahora? Ella a más de ELEM_RAICES_DIST_MIN y a la vista (RADIO_SOLTAR, con línea libre), él con ella de objetivo y libre para actuar.
func _quiere_raices() -> bool:
	if muerto or jugador == null or not is_instance_valid(jugador) or jugador.muerto or quieto:
		return false
	if objetivo == null or estado != "persigue" or congelado > 0.0 or stun_timer > 0.0 or _fase_empuje != FASE_NINGUNA or _hitstop > 0.0:
		return false
	var dist: float = _dist(jugador.position)
	var minimo := ELEM_RAICES_DIST_MIN
	if _jefe_elem != null and (_jefe_elem.fase >= 2 or _jefe_elem.anclado()):
		minimo = 4.5
	return dist > minimo and dist <= RADIO_SOLTAR and _ve(RADIO_SOLTAR)


## Marca el círculo bajo los pies de la jugadora AHORA (donde está, no donde irá: hay que moverse). No para al elemental: sigue andando.
func _lanzar_raices(repite: bool = false) -> void:
	_segundo_agarre = not repite and _jefe_elem != null and _jefe_elem.fase == 2
	if not repite:
		_cd_raices = ELEM_RAICES_CD * (_jefe_elem.k_raices_cd() if _jefe_elem != null else 1.0)       # 1/12 (jefe): en F3 la mitad
	_t_raices = ELEM_RAICES_AVISO
	_centro_raices = Vector3(jugador.position.x, Terreno3D.y_pies(Terreno3D.celda_de(jugador.position)), jugador.position.z)
	raices_lanzadas += 1
	_quitar_raices_vis()
	_aviso_raices = AvisoAtaque3D.circulo(mundo, _centro_raices, ELEM_RAICES_RADIO, ELEM_RAICES_AVISO, self)
	_aviso_raices.marcar_imparable()                       # 5/12: las raíces brotan del suelo: atraviesan la guardia (morado)
	_raices_vis = RaicesElemental3D.avisar(mundo, _centro_raices, ELEM_RAICES_RADIO, ELEM_RAICES_AVISO, _jefe_elem != null)
	if not repite:
		texto("¡Agarre!" if _jefe_elem != null else "¡Raíces!", Color(0.85, 0.55, 0.3), 0.3)
	PlayLog.event("elemental_raices", {"distancia": snappedf(_dist(jugador.position), 0.1)})


## Se acaba el aviso: las raíces brotan. Si ella sigue dentro del círculo (y a su altura) y el golpe le entra (no lo para una voltereta ni la barrera), la sujeta y le hace daño.
func _brotar_raices() -> void:
	Sfx.play_en(self, "elemental_raices", _centro_raices)     # EB06: se oye donde brotan.
	_aviso_raices = null                           # el aviso acaba solo en su instante
	var atrapada: bool = false
	if jugador != null and is_instance_valid(jugador) and not jugador.muerto:
		var d: float = Vector2(jugador.position.x - _centro_raices.x, jugador.position.z - _centro_raices.z).length()
		if d <= ELEM_RAICES_RADIO and absf(jugador.position.y - _centro_raices.y) < Terreno3D.ALTO_NIVEL:
			var vida_antes: float = jugador.vida
			jugador.recibir_dano(ELEM_RAICES_DANO, _centro_raices, true)      # 5/12: atraviesa la guardia
			if jugador.vida < vida_antes:           # el golpe entró: si lo paró la barrera, el bálsamo o la invulnerabilidad de una voltereta, se libra
				atrapada = true
				jugador.enraizar(ELEM_RAICES_ENRAIZA)
	if atrapada:
		raices_acertadas += 1
	if _raices_vis != null and is_instance_valid(_raices_vis):
		_raices_vis.brotar(ELEM_RAICES_ENRAIZA if atrapada else 0.6)
		if atrapada:
			_raices_vis.cerrar_sobre(jugador.position)
	_raices_vis = null
	PlayLog.event("elemental_raices_brotan", {"atrapada": atrapada})
	if _segundo_agarre and not atrapada and _jefe_elem.fase == 2 and is_instance_valid(jugador) and not jugador.muerto and _dist(jugador.position) <= RADIO_SOLTAR:
		_lanzar_raices(true)
	else:
		_segundo_agarre = false


func _cancelar_raices() -> void:
	_segundo_agarre = false
	_t_raices = 0.0
	if _aviso_raices != null and is_instance_valid(_aviso_raices):
		_aviso_raices.cancelar()
	_aviso_raices = null
	_quitar_raices_vis()


func _quitar_raices_vis() -> void:
	if _raices_vis != null and is_instance_valid(_raices_vis):
		_raices_vis.cancelar()
	_raices_vis = null


## --- GOLPE: puñetazo al suelo con un ÁREA delante de él (no un punto) ---
func _golpe_elemental() -> void:
	if muerto or jugador == null or not is_instance_valid(jugador):
		return
	Sfx3D.play(self, "elemental_golpe_suelo")     # EB04: variante 1 aprobada.
	if _jefe_elem != null:
		_jefe_elem.sacudir(0.14)
	else:
		Sensacion3D.temblor_cuerpo_grande(self)     # 22/11 (C17, Mystralia O9): el cuerpo grande golpea el suelo
	_descanso = maxf(_descanso, _ataque + 0.65)
	var f: Vector3 = Vector3(mirada.x, 0.0, mirada.z)
	f = f.normalized() if f.length() > 0.01 else Vector3(0, 0, 1)
	var k: float = _k_puno()
	var centro: Vector3 = position + f * (ELEM_ALCANCE_GOLPE * 0.5 * k)
	var fx: Node = mundo.get("_fx")
	if fx != null and Vfx3D.ELEMENTOS.has("tierra"):
		fx.call("lanzar_forma", "onda", "tierra", centro, centro, {"radio": ELEM_ANCHO_GOLPE * k, "dura": 0.6})
	if _jefe_elem != null and _jefe_elem.columna_golpeada(f, k):
		return                                          # 2/12 (Pablo, MS-206): el puño da en una columna del puzle (la tumba hacia él) y no llega a la jugadora (ElementalJefe)
	if jugador.muerto:
		return
	var rel: Vector3 = jugador.position - position
	rel.y = 0.0
	var delante: float = rel.dot(f)
	var lado: float = absf(rel.dot(Vector3(-f.z, 0.0, f.x)))
	var dentro: bool = delante >= -0.3 and delante <= ELEM_ALCANCE_GOLPE * k and lado <= ELEM_ANCHO_GOLPE * k
	var barrera: bool = false
	if dentro and absf(jugador.position.y - position.y) < Terreno3D.ALTO_NIVEL * 0.9:
		jugador.recibir_dano(ELEM_DANO_GOLPE, position, true)      # 5/12: el puñetazo al suelo atraviesa la guardia
		barrera = ELEMENTAL_V2 and jugador.golpe_absorbido_por_barrera
	if enfurecido():
		_prender_hierba_golpe(f, k)
	if barrera:
		_aturdir_barrera()                              # ELEMENTAL V2: el puñetazo se estrella contra la barrera y lo deja aturdido
	PlayLog.event("elemental_golpe", {"acierta": dentro, "barrera": barrera, "enfurecido": enfurecido()})


## ELEMENTAL V2 · 2. Enfurecido, el puñetazo prende el suelo de su área (la misma que avisa y daña: `delante` de −0,3 a ELEM_ALCANCE_GOLPE·k, `lado` hasta ELEM_ANCHO_GOLPE·k). Reutiliza el impacto
## de fuego de siempre: `Lanzador3D.impacto_filtrado("fuego", punto)` (el de las llamas de una enredadera: la maqueta prende la hierba, `al_impactar` hace el resto); sin lanzador
## (pruebas, escenas sueltas) pasa la acción directa a `Mundo3D.aplicar_accion`. Deja en `hierba_prendida` las casillas a las que se lo ha pedido.
func _prender_hierba_golpe(f: Vector3, k: float) -> void:
	hierba_prendida.clear()
	var lat := Vector3(-f.z, 0.0, f.x)
	var ext: float = ELEM_ALCANCE_GOLPE * k + ELEM_ANCHO_GOLPE * k
	var c0: Vector2i = Terreno3D.celda_de(position)
	var n: int = int(ceil(ext / Terreno3D.casilla)) + 1
	for cy in range(c0.y - n, c0.y + n + 1):
		for cx in range(c0.x - n, c0.x + n + 1):
			var c := Vector2i(cx, cy)
			if not Terreno3D.en_mapa(c) or Terreno3D.es_agua(c):
				continue
			var rel: Vector3 = Terreno3D.centro_de(c) - position
			rel.y = 0.0
			var delante: float = rel.dot(f)
			if delante < -0.3 or delante > ELEM_ALCANCE_GOLPE * k or absf(rel.dot(lat)) > ELEM_ANCHO_GOLPE * k:
				continue
			var punto := Vector3(position.x + rel.x, Terreno3D.y_pies(c), position.z + rel.z)
			if lanz != null and is_instance_valid(lanz):
				lanz.impacto_filtrado("fuego", punto)
			else:
				Mundo3D.aplicar_accion(AccionElemental.nueva("fuego", punto))
			hierba_prendida.append(c)


## --- CONJURO: enredaderas delante, vinculadas a él ---
func _quiere_conjurar(dist: float) -> bool:
	if _jefe_elem != null and _jefe_elem.hay_siembra():
		return false
	if _cd_conjuro > 0.0 or _ataque > 0.0 or _descanso > 0.0:
		return false
	if dist < ELEM_CONJURO_MIN or dist > ELEM_CONJURO_MAX:
		return false
	for v in _vides:
		if is_instance_valid(v) and (v as Enredadera3D).fase != Enredadera3D.Fase.QUEMADA \
				and (v as Enredadera3D).fase != Enredadera3D.Fase.DESHACIENDO:
			return false                        # ya tiene sus enredaderas
	return true


func _conjurar() -> void:
	Sfx3D.play(self, "elemental_conjuro")
	var dur: float = pj.duracion("cast")
	if dur <= 0.0:
		dur = 2.7
	_cd_conjuro = ELEM_CD_CONJURO
	_ataque = dur
	_t_anim = dur
	_t_conjuro = dur
	anim_orden = "cast"
	_ataque_id += 1
	if _jefe_elem != null:
		_jefe_elem.animar_siembra(dur)
		_brotar_enredaderas(dur * ELEM_MOMENTO_CONJURO)
	else:
		get_tree().create_timer(dur * ELEM_MOMENTO_CONJURO, false).timeout.connect(_efecto_ataque.bind(_ataque_id, _brotar_enredaderas))
	PlayLog.event("elemental_conjura", {"duracion": snappedf(dur, 0.01)})


func _brotar_enredaderas(aviso: float = 0.0) -> void:
	if muerto:
		return
	var f: Vector3 = Vector3(mirada.x, 0.0, mirada.z)
	f = f.normalized() if f.length() > 0.01 else Vector3(0, 0, 1)
	var der: Vector3 = Vector3(-f.z, 0.0, f.x)
	var n: int = clampi(_jefe_elem.n_enredaderas(ELEM_NUM_ENREDADERAS) if _jefe_elem != null else ELEM_NUM_ENREDADERAS, 1, 3)       # 1/12 (jefe): F3 saca tres
	var ocupadas: Dictionary = {}
	for i in range(n):
		var lateral: float = (float(i) - float(n - 1) * 0.5) * (Terreno3D.casilla if _jefe_elem != null else 1.6)
		var p: Vector3 = position + f * (ELEM_ALTO_REF + 0.35 * float(i % 2)) * _k_ref() + der * lateral
		if _jefe_elem != null:
			p = _jefe_elem.punto_enredadera(i, n, p)         # 1/12 (jefe): en F3, en fila a lo largo de la recta él-jugadora (INF = no cabe)
			if p != Vector3.INF:
				p = _jefe_elem.sitio_raiz(p, ocupadas)
			if p == Vector3.INF:
				continue
		var c: Vector2i = Terreno3D.celda_de(p)
		if not Terreno3D.en_mapa(c) or Terreno3D.es_agua(c) or Terreno3D.bloqueada(c) or Terreno3D.altura_en(c) > 0:
			continue
		p.y = Terreno3D.y_pies(c)
		if _jefe_elem != null and aviso > 0.0:
			_jefe_elem.anticipar_brote(p, f, n, aviso)
		else:
			_crear_enredadera(p, f, n)
	if aviso <= 0.0:
		PlayLog.event("elemental_enredaderas", {"n": _vides.size()})


func _crear_enredadera(p: Vector3, f: Vector3, n: int) -> void:
	var fx: Variant = mundo.get("_fx")
	var c := Terreno3D.celda_de(p)
	var e := Enredadera3D.new()
	e.sfx_elemental = true
	e.sfx_elemental_db = -linear_to_db(float(n))     # Una tanda de tres no triplica la amplitud.
	mundo.add_child(e)
	e.position = Vector3(p.x, Terreno3D.y_pies(c), p.z)
	e.rotation.y = atan2(-f.x, -f.z)         # su largo (eje X local) queda de lado, cortando el paso
	e.preparar(fx as Vfx3D, 1.6)
	var enlace := EnlaceEnredadera.new()
	enlace.vid = e
	enlace.dueno = self
	enlace.celda = c
	e.add_child(enlace)
	e.brotada.connect(enlace.al_brotar)
	e.ardiendo.connect(_enredadera_arde.bind(e), CONNECT_ONE_SHOT)
	if _jefe_elem != null:
		e.ardiendo.connect(enlace.liberar)
	e.foco.connect(_foco_enredadera.bind(e))
	e.quemada.connect(enlace.liberar)
	e.deshecha.connect(enlace.liberar)
	e.brotar()
	_vides.append(e)


## Quemar su enredadera le duele a él (D3).
func _enredadera_arde(vid: Enredadera3D) -> void:
	if muerto:
		return
	if _jefe_elem != null:
		_jefe_elem.al_arder_enredadera(vid)
		return                                          # 1/12 (jefe): la enredadera es su defensa, no su punto débil: quemarla no le quita vida
	texto("¡Su enredadera arde!", COLORES["fuego"], 0.3)
	receive_damage(ELEM_DANO_ENREDADERA_ARDE)


## Cada llama nueva de una enredadera ardiendo prende lo que haya a ~1 u: suelo y objetos (como un impacto de fuego), otras
## enredaderas y el jugador si está encima.
func _foco_enredadera(punto: Vector3, origen: Enredadera3D) -> void:
	if lanz != null:
		lanz.impacto_filtrado("fuego", punto)
	for v in _vides:
		if is_instance_valid(v) and v != origen and (v as Enredadera3D).global_position.distance_to(punto) <= ELEM_RADIO_FOCO + 0.9:
			(v as Enredadera3D).quemar()
	if jugador != null and is_instance_valid(jugador) and not jugador.muerto:
		var d: float = Vector2(jugador.position.x - punto.x, jugador.position.z - punto.z).length()
		if d <= ELEM_RADIO_FOCO and absf(jugador.position.y - punto.y) < Terreno3D.ALTO_NIVEL:
			jugador.recibir_dano(ELEM_DANO_FOCO, punto, true)      # 5/12: llama del suelo: atraviesa la guardia


func _morir_elemental() -> void:
	Sfx3D.play(self, "elemental_muere")
	_cancelar_raices()
	for id in _tirantes.keys():
		if is_instance_valid(_tirantes[id]):
			(_tirantes[id] as Node).queue_free()
	_tirantes.clear()
	for v in _vides:
		if is_instance_valid(v):
			(v as Enredadera3D).deshacer()
	_vides.clear()
	if _jefe_elem != null:
		_jefe_elem.al_morir()                           # 1/12 (jefe): apaga la barra de PresentacionJefe
	if _jefe_capa != null:
		_jefe_capa.visible = false


## Zona de golpe de una enredadera: recibe el fuego (on_spell_hit) y bloquea su casilla mientras vive.
class EnlaceEnredadera extends Area3D:
	var vid: Enredadera3D = null
	var dueno: Combate3D = null
	var celda: Vector2i = Vector2i(-1, -1)
	var _bloqueando: bool = false

	func _ready() -> void:
		collision_layer = Lanzador3D.CAPA_REACTIVO
		collision_mask = 0
		monitoring = false
		monitorable = true
		var cs := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(vid.ancho if vid != null else 1.6, 1.0, 0.7)
		cs.shape = caja
		cs.position = Vector3(0, 0.5, 0)
		add_child(cs)

	func nivel_altura() -> int:
		return 1

	## Solo el calor la toca (13/11, tarea 11: por propiedades, `Materia.via`; el magma no cuenta, como antes); lo demás (flechas de otro elemento...) pasa de largo.
	func spell_reacts(rune: RuneData, _dir: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
		return Materia.via(Materia.de(hechizo if hechizo != null else rune)) == "fuego"

	func on_spell_hit(rune: RuneData, _dir: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if dueno != null and dueno._jefe_elem != null:
			dueno._jefe_elem.al_golpe_enredadera(vid, hechizo)      # 1/12 (jefe): la flecha se para aquí y se lee («¡Enredadera!»); la línea pasa de largo
		if vid != null and is_instance_valid(vid) and spell_reacts(rune, _dir, hechizo):
			vid.quemar()

	## Al terminar de brotar bloquea su casilla (si estaba libre y no es la del jugador).
	func al_brotar() -> void:
		if Terreno3D.bloqueada(celda):
			return
		var j: Variant = dueno.jugador if dueno != null else null
		if j != null and is_instance_valid(j) and Terreno3D.celda_de((j as Node3D).position) == celda:
			return
		Terreno3D.bloquear_celda(celda)
		_bloqueando = true

	func liberar() -> void:
		if _bloqueando:
			Terreno3D.liberar_celda(celda)
			_bloqueando = false
		monitorable = false
		collision_layer = 0

	func _exit_tree() -> void:
		if _bloqueando:
			Terreno3D.liberar_celda(celda)
			_bloqueando = false


## --- Barra de vida grande, arriba en el centro de la pantalla ---
func _construir_barra_jefe() -> void:
	_jefe_capa = CanvasLayer.new()
	_jefe_capa.layer = 20
	_jefe_capa.visible = false
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.75)
	fondo.anchor_left = 0.5
	fondo.anchor_right = 0.5
	fondo.offset_left = -300.0
	fondo.offset_right = 300.0
	fondo.offset_top = 22.0
	fondo.offset_bottom = 46.0
	_jefe_capa.add_child(fondo)
	_jefe_perdida = ColorRect.new()
	_jefe_perdida.color = Color(1, 1, 1, 0.55)
	_jefe_perdida.position = Vector2(3, 3)
	_jefe_perdida.size = Vector2(594, 18)
	fondo.add_child(_jefe_perdida)
	_jefe_relleno = ColorRect.new()
	_jefe_relleno.color = Color(0.35, 0.8, 0.3)
	_jefe_relleno.position = Vector2(3, 3)
	_jefe_relleno.size = Vector2(594, 18)
	fondo.add_child(_jefe_relleno)
	var rotulo := Label.new()
	rotulo.text = nombre
	rotulo.anchor_left = 0.5
	rotulo.anchor_right = 0.5
	rotulo.offset_left = -300.0
	rotulo.offset_right = 300.0
	rotulo.offset_top = 2.0
	rotulo.offset_bottom = 22.0
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_jefe_capa.add_child(rotulo)
	add_child(_jefe_capa)


func _actualizar_barra_jefe(fr: float) -> void:
	if _jefe_capa == null:
		return
	_jefe_capa.visible = not muerto and (objetivo != null or _barra_t > 0.0)
	_jefe_relleno.size.x = 594.0 * fr
	_jefe_perdida.size.x = 594.0 * _vida_mostrada



## =====================================================================================================
##  Muerte y botín
## =====================================================================================================

## Cae al agua honda en la casilla `c`: lo mismo que morir, pero ahogado (ver `_morir(true)`). Lo llama `_ajustar_al_suelo`.
func _hundirse(c: Vector2i) -> void:
	if muerto:
		return
	_punto_hundido = Vector3(position.x, Terreno3D.superficie_agua(c), position.z)
	_empuje = Vector3.ZERO
	_morir(true)


## 19/12/2026 (lámina 8): cae a la SIMA en la casilla `c`: muere como ahogado (sin botín, sin cuerpo en el suelo), pero cayendo al vacío en vez de hundirse en el agua.
func _caer_a_sima(c: Vector2i) -> void:
	if muerto:
		return
	cayo_a_sima = true
	_punto_hundido = Vector3(position.x, position.y, position.z)
	_empuje = Vector3.ZERO
	PlayLog.event("enemigo_cae_sima", {"nombre": nombre, "celda": [c.x, c.y]})
	_morir(true)


## `ahogado`: muere en el agua (A3): sin botín, no cae tumbado sino que se hunde bajo la superficie, avisa a Mundo3D para las burbujas y emite `hundido`.
func _morir(ahogado: bool = false) -> void:
	if muerto:
		return
	_quitar_aviso()
	if quemando > 0.0:
		_reaccionar(Mundo3D.R_APAGADO_AGUA if ahogado else Mundo3D.R_CONSUMIDO)     # muere ardiendo: que se corten las llamas del cuerpo (el agua las apaga)
	muerto = true
	_actualizar_rastros(0.0, true)
	if is_instance_valid(_velo_ojos):
		_velo_ojos.hide()
		_velo_ojos.queue_free()
		_velo_ojos = null
	if _mareo != null:
		_mareo = FeedbackReaccion3D.mareo(self, _mareo, 0.0, 0.0, 0.0)
	_fase_empuje = FASE_NINGUNA                       # muerto o hundido en pleno vuelo: no se levanta
	_t_fase_empuje = 0.0
	se_hundio = ahogado
	if pj != null:
		pj.apagar_sombra()      # V5: sin mancha en el suelo bajo un cuerpo caído o hundiéndose
		if _niebla != null and is_instance_valid(_niebla):
			_niebla.apagar()
	collision_layer = 0
	monitorable = false
	remove_from_group("combate3d")
	if elemental:
		_morir_elemental()
	for n in [_barra_fondo, _barra_perdida, _barra_vida, _marca_debil, _nombre_etiqueta]:
		if n != null:
			(n as Node3D).visible = false
	_actualizar_iconos_estado(false)                  # B2: muerto → los iconos de estado se apagan
	# Si muere en pleno golpe: sin destello blanco, sin aplastamiento ni salto a medias (el tween de muerte encoge pj.scale desde su valor actual).
	_destello = 0.0
	_hitstop = 0.0
	_salto_y = 0.0
	if _tw_salto != null and _tw_salto.is_valid():
		_tw_salto.kill()
	_cancelar_squash()
	_destello_pintar(false)
	_aplicar_tinte(tinte)
	# Tarea E (1/11): la muerte por elemento. `variante` = el elemento del golpe que lo mató (solo fuego, hielo, rayo, agua y tierra; ahogado y elemental, no); `completo` = además lleva el
	# efecto entero (partículas, trozos…): con ACTIVA y dentro del tope MAX_MUERTES_VFX por segundo. Sin cupo: solo tinte y sonido.
	var variante: String = ""
	var completo: bool = false
	if not ahogado and not elemental:
		variante = _elemento_letal()
		if not VARIANTES_MUERTE.has(variante):
			variante = ""
		if variante != "" and Sensacion3D.ACTIVA:
			completo = _cupo_muerte_vfx()
	var derrumbe := _jefe_elem != null and is_instance_valid(_jefe_elem.corteza) and not ahogado
	var dur_hundir: float = 0.0
	if ahogado:
		dur_hundir = _animar_ahogo()
	elif variante == "rayo" and completo:
		pj.set_velocidad_animacion(0.0)                   # rígido: ni clip `death`, la pose del golpe se queda congelada (el AnimationPlayer del árbol, a velocidad 0)
	elif not derrumbe:
		Jugador3D.una_vez(pj, "death")
	if not elemental:
		Sfx3D.play(self, snd_muere)
	var lista: Variant = mundo.get("_goblins")
	if lista is Array:
		(lista as Array).erase(pj)
	PlayLog.event("goblin_muere", {"nombre": nombre, "celda": [Terreno3D.celda_de(position).x, Terreno3D.celda_de(position).y], "ahogado": ahogado})
	Estado.i().enemigo_muerto.emit(Vector2(position.x, position.z), nombre)
	Sensacion3D.muerte(self)                          # gamefeel lote 2: temblor y, si era el último de la sala, cámara lenta
	if ahogado:
		_hundir_modelo(dur_hundir)
		return
	var salida: String = "normal"
	if variante != "":
		salida = _muerte_elemental(variante, completo)
	_soltar_botin()
	var tw: Tween = create_tween()
	if derrumbe:
		tw.tween_interval(ElementalJefe.FIN_MUERTE)
		tw.tween_callback(_retirar_cuerpo)
		return
	tw.tween_interval(float(get_meta("espera_retirada",1.4)))
	var esc0: Vector3 = pj.scale
	match salida:
		"desmorona":                                       # fuego: primero se hunde en altura y luego se queda en nada a lo ancho (0,2 + 0,15 s: lo mismo que el encogido de siempre)
			tw.tween_property(pj, "scale:y", esc0.y * 0.01, 0.2)
			tw.tween_property(pj, "scale", esc0 * 0.01, 0.15)
		"nada":                                            # hielo: el modelo ya se fue; solo se espera lo de siempre
			tw.tween_interval(0.35)
		"desliza":                                         # agua: se escurre 0,5 u hacia donde iba mientras encoge
			tw.tween_property(pj, "scale", esc0 * 0.01, 0.35)
			tw.parallel().tween_property(pj, "position", pj.position + _dir_empuje_muerte() * 0.5, 0.35)
		_:
			tw.tween_property(pj, "scale", esc0 * 0.01, 0.35)
	tw.tween_callback(_retirar_cuerpo)


func _retirar_cuerpo() -> void:
	if is_instance_valid(pj):
		pj.queue_free()
	queue_free()


## =====================================================================================================
##  Muerte por elemento (tarea E, 1/11)
## =====================================================================================================

const VARIANTES_MUERTE: Array = ["fuego", "hielo", "rayo", "agua", "tierra"]       # viento, sin elemento y golpe F mueren como siempre
const SONIDO_MUERTE: Dictionary = {"fuego": "pira_muerte", "hielo": "hielo_rompe", "rayo": "chispazo", "agua": "salpicadura", "tierra": "derrumbe_muerte"}


## El elemento del golpe que lo mata. OJO: NO sale de `_destello_el`, porque `golpe` arranca el destello DESPUÉS de `receive_damage` (que es quien llama a `_morir`) y ahí aún
## está el del golpe anterior; `_num_elemento` sí es el del golpe letal. Sin golpe (daño continuo), muere ardiendo si ardía; el veneno y lo demás, sin elemento.
func _elemento_letal() -> String:
	if _num_golpe:
		return _num_elemento
	return "fuego" if quemando > 0.0 else ""


## ¿Cabe otra muerte con el efecto completo? Como mucho MAX_MUERTES_VFX en el último segundo (reloj de pared). Si cabe, la apunta.
static func _cupo_muerte_vfx() -> bool:
	var ahora: int = Time.get_ticks_msec()
	while not _t_muertes_vfx.is_empty() and ahora - int(_t_muertes_vfx[0]) >= 1000:
		_t_muertes_vfx.pop_front()
	if _t_muertes_vfx.size() >= MAX_MUERTES_VFX:
		return false
	_t_muertes_vfx.append(ahora)
	return true


func _fx_muerte() -> Vfx3D:
	var fx: Variant = mundo.get("_fx") if mundo != null else null
	return fx as Vfx3D if fx is Vfx3D and is_instance_valid(fx) and (fx as Vfx3D).is_inside_tree() else null


## Hacia dónde iba el último empuje (plano XZ, normalizado); si no lo hubo, lejos de la jugadora.
func _dir_empuje_muerte() -> Vector3:
	var d := Vector3(_empuje.x, 0.0, _empuje.z)
	if d.length() < 0.01 and jugador != null and is_instance_valid(jugador):
		d = Vector3(position.x - jugador.position.x, 0.0, position.z - jugador.position.z)
	return d.normalized() if d.length() > 0.01 else Vector3.RIGHT


## Tiñe el cuerpo hacia `c` en `t` s (muerto, `_dibujar_estado` ya no corre: el tinte se queda donde acaba).
func _tenir_muerte(c: Color, t: float) -> void:
	var tw: Tween = create_tween()
	tw.tween_method(_aplicar_tinte, tinte, c, maxf(t, 0.01))


## Las partículas sueltas de la muerte de `el` (las que no dependen del cuerpo, y por eso también las del limo): ceniza y llamitas, salpicadura y vapor, polvo y grietas.
## `con_cuerpo` = quien llama ya trae su propio remate de rayo y de hielo (el goblin rígido, los trozos); sin cuerpo (el limo) basta un chispazo.
func _particulas_muerte(el: String, con_cuerpo: bool) -> void:
	var fx: Vfx3D = _fx_muerte()
	var p: Vector3 = position + Vector3(0.0, altura * 0.5, 0.0)
	match el:
		"fuego":
			if fx != null:
				fx.ceniza(p)
				var l: Node3D = fx.llamas(position, 0.5, 0.3)
				get_tree().create_timer(0.8).timeout.connect(l.queue_free)
		"agua":
			if fx != null:
				fx.salpicadura(position, 1.2)
				fx.vapor(p)
		"tierra":
			Sensacion3D.polvo(mundo, position, 1.2)
			if fx != null:
				fx.grietas(position, 0.6, 1.5)
		"rayo":
			if fx != null and not con_cuerpo:
				fx.chispazo(p, "rayo")
		"hielo":
			if fx != null and not con_cuerpo:
				fx.chispazo_suave(p, Vfx3D.COLOR["hielo"])


## E1/E2: la muerte de `el` (fuego, hielo, rayo, agua o tierra). Suena el remate del elemento; con `Sensacion3D.ACTIVA` además se tiñe (fuego y hielo) y, si `completo` (cupo de
## MAX_MUERTES_VFX por segundo), lleva el efecto entero. Los hijos pueden sobrescribirla (llamando a `super`). Devuelve cómo acaba el cuerpo, que `_morir` anima tras 1,4 s:
## «normal» (encoge), «desmorona» (fuego: baja en altura y luego a lo ancho), «nada» (hielo: el modelo ya se rompió) o «desliza» (agua: encoge escurriéndose 0,5 u).
func _muerte_elemental(el: String, completo: bool) -> String:
	Sfx.play(self, String(SONIDO_MUERTE.get(el, "")))
	if not Sensacion3D.ACTIVA or pj == null or not is_instance_valid(pj):
		return "normal"
	if el == "fuego":
		_tenir_muerte(TINTE_CARBON, T_MUERTE_TINTE)
	elif el == "hielo":
		_tenir_muerte(TINTE_HIELO, T_MUERTE_HIELO)
	if not completo:
		return "normal"
	Sensacion3D.cuenta["muerte_vfx"] = int(Sensacion3D.cuenta["muerte_vfx"]) + 1
	_particulas_muerte(el, true)
	match el:
		"fuego":
			return "desmorona"
		"hielo":
			for m in _materiales:                          # emisión fría mientras se congela del todo
				var mat: StandardMaterial3D = m as StandardMaterial3D
				if is_instance_valid(mat):
					mat.emission_enabled = true
					mat.emission = Color(0.45, 0.75, 1.0)
					mat.emission_energy_multiplier = 0.8
			var tw: Tween = create_tween()
			tw.tween_interval(T_MUERTE_HIELO)
			tw.tween_callback(_romper_hielo)
			return "nada"
		"rayo":
			_sacudir_rigido()
		"agua":
			return "desliza"
		"tierra":
			var hundir: Tween = create_tween()
			hundir.tween_property(pj, "position:y", pj.position.y - 0.3, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return "normal"


## Hielo: el cuerpo se rompe. El modelo desaparece de golpe, un chispazo suave y 6-8 trozos que caen y se funden en 1 s.
func _romper_hielo() -> void:
	if pj == null or not is_instance_valid(pj):
		return
	pj.visible = false
	var p: Vector3 = position + Vector3(0.0, altura * 0.5, 0.0)
	var fx: Vfx3D = _fx_muerte()
	if fx != null:
		fx.chispazo_suave(p, Vfx3D.COLOR["hielo"])
	TrozosHielo3D.crear(mundo if mundo != null else get_parent(), p, TINTE_HIELO.clamp(Color(0, 0, 0, 1), Color(1, 1, 1, 1)), clampi(N_TROZOS_HIELO, 1, 12), altura)


## Rayo: rígido (sin clip de muerte; el árbol de animación está a velocidad 0), tiembla en sitio T_MUERTE_RAYO s (`_respingar` repetido), suelta tres chispazos y cae de golpe
## (rotación X de 90° en 0,15 s).
func _sacudir_rigido() -> void:
	var base: Vector3 = pj.position
	var fx: Vfx3D = _fx_muerte()
	var p: Vector3 = position + Vector3(0.0, altura * 0.5, 0.0)
	var tw: Tween = create_tween()
	var pasos: int = 5
	for i in range(pasos):
		tw.tween_callback(func() -> void:
			_respingar(Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU))
			if fx != null and is_instance_valid(fx) and i % 2 == 0:
				fx.chispazo(p, "rayo"))
		tw.tween_interval(T_MUERTE_RAYO / float(pasos))
	tw.tween_callback(func() -> void:
		respingo = Vector3.ZERO
		if is_instance_valid(pj):
			pj.position = base)
	tw.tween_property(pj, "rotation:x", PI * 0.5, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var sync: Tween = create_tween()                      # muerto, `_physics_process` ya no pone el modelo donde toca: se le copia el respingo aquí
	sync.tween_method(func(_t: float) -> void:
		if is_instance_valid(pj):
			pj.position = base + respingo, 0.0, 1.0, T_MUERTE_RAYO)


## F1 (29/10): el botín de este enemigo, por su tabla (`Botin.tirar(tabla_botin)`; más `goblin_escudo` si su escudo ardió). El oro de la tabla se sustituye por `oro` si la pieza lo fija
## (`oro` > 0: el goblin inicial del Bosque da 20, el gato 15…) y se quita si `oro` es 0 (un muñeco sin recompensa). Lo llaman también los enemigos con muerte propia (limo).
## 10/12: la tabla sale del BIOMA de su casilla (`Rompible3D.zona_de`): `loot_<bioma>_enemigos_<especie>` si existe (goblin, limo, chamán, loberno, canouro en el bosque; goblin, limo, chamán, gólem, mouro en
## las ruinas); si no, `tabla_botin` como siempre (elemental, ánima, pj, cualquier enemigo en una zona sin tabla). La vida y la tinta no pasan por aquí: `_soltar_recogibles`.
func _soltar_botin() -> void:
	var bioma: String = Rompible3D.zona_de(mundo, Terreno3D.celda_de(position))
	tabla_botin_usada = Botin.tabla_enemigo(tabla_botin, bioma)
	var lista: Array = Botin.tirar(tabla_botin_usada)
	if escudo_quemado:
		lista.append_array(Botin.tirar("goblin_escudo"))
	var final: Array = []
	for it in lista:
		var d: Dictionary = it as Dictionary
		if String(d["que"]) == Botin.ORO:
			if oro <= 0:
				continue
			d["n"] = oro                                   # (con cuota < 1 el `oro` ya viene repartido por quien lo dividió)
		elif cuota_botin < 1.0 and randf() >= cuota_botin:
			continue                                       # §11.5: un trozo de un limo dividido saca los materiales con su parte de probabilidad (el total esperado, el del original)
		final.append(d)
	botin_soltado = final
	Botin.soltar(mundo, position, final, jugador)
	_soltar_recogibles()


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


## §11.4: la probabilidad de soltar vida con la vida (más la curación pendiente) en la fracción `h` (0..1) de la máxima. 6/12: lineal por tramos (ver arriba).
static func prob_vida(h: float) -> float:
	h = clampf(h, 0.0, 1.0)
	if h >= VIDA_H_NULA:
		return 0.0
	if h >= VIDA_H_MEDIA:
		return VIDA_P_MEDIA * (VIDA_H_NULA - h) / maxf(VIDA_H_NULA - VIDA_H_MEDIA, 0.0001)
	if h > VIDA_H_BAJA:
		return lerpf(VIDA_P_MEDIA, VIDA_P_BAJA, (VIDA_H_MEDIA - h) / maxf(VIDA_H_MEDIA - VIDA_H_BAJA, 0.0001))
	return VIDA_P_BAJA


## §11.4: la vida que curarían los recogibles de vida que siguen en el suelo a ≤ VIDA_PENDIENTE_CASILLAS de `jug`.
static func curacion_pendiente(arbol: SceneTree, jug: Node3D) -> float:
	if arbol == null or jug == null:
		return 0.0
	var r: float = VIDA_PENDIENTE_CASILLAS * Terreno3D.casilla
	var suma: float = 0.0
	for b in arbol.get_nodes_in_group(Botin3D.GRUPO_VIDA):
		if is_instance_valid(b) and (b as Botin3D)._vivo and (b as Node3D).global_position.distance_to(jug.global_position) <= r:
			suma += (b as Botin3D).valor
	return suma


## §11.5: apunta en `cuentas` (y en PlayLog) un movimiento de recogibles.
static func contar(tipo: String, campo: String, cantidad: float) -> void:
	if not cuentas.has(tipo):
		cuentas[tipo] = {"generado": 0.0, "recogido": 0.0, "recuperado": 0.0, "desperdiciado": 0.0, "caducado": 0.0}
	(cuentas[tipo] as Dictionary)[campo] = float((cuentas[tipo] as Dictionary)[campo]) + cantidad


func _soltar_recogibles() -> void:
	if not suelta_recogibles or not premia_tinta or is_in_group("muneco") or mundo == null or not (mundo is Node3D):
		return
	var jug: Jugador3D = jugador if jugador != null and is_instance_valid(jugador) else Botin.jugador_de(mundo)
	var t: float = TINTA_MATAR_GRANDE if (masa >= MASA_GRANDE or elemental) else TINTA_MATAR
	var por_debil: bool = debil != "" and _elemento_letal() == debil
	var por_reaccion: bool = false
	for m in get_meta_list():
		if String(m).begins_with("tinta_reaccion_"):
			por_reaccion = true
			break
	if por_debil or por_reaccion:
		t += TINTA_MATAR_EXTRA
	t *= cuota_botin                                    # §11.5: un trozo de limo dividido, su parte
	soltar_recogibles_en(mundo as Node3D, jug, position, t, cuota_botin, es_reposicion, {"debil": por_debil, "reaccion": por_reaccion})


## 6/12: lo que suelta UN enemigo muerto en `pos`: la tinta `t` (ya con su cuota) en una o dos gotas y, según la curva, la savia. Lo usa `_soltar_recogibles` y los jefes que no son
## Combate3D (`soltar_recogibles_jefe`). `cuota` multiplica la probabilidad de vida; `reposicion` = fuera de la red de seguridad. `extra_log` se suma al evento «gota_tinta».
static func soltar_recogibles_en(p_mundo: Node3D, jug: Jugador3D, pos: Vector3, t: float, cuota: float = 1.0, reposicion: bool = false, extra_log: Dictionary = {}) -> void:
	if p_mundo == null:
		return
	if GOTAS_TINTA and t > 0.0:
		var n: int = _soltar_gotas(p_mundo, jug, pos, t)
		contar(Botin3D.TIPO_TINTA, "generado", t)
		var d: Dictionary = {"tinta": snappedf(t, 0.01), "gotas": n, "cuota": snappedf(cuota, 0.01)}
		d.merge(extra_log, true)
		PlayLog.event("gota_tinta", d)
	if RECOGIBLES_VIDA and jug != null:
		var vmax: float = maxf(Estado.i().vida_max, 1.0)
		var pendiente: float = curacion_pendiente(p_mundo.get_tree(), jug) if p_mundo.is_inside_tree() else 0.0
		var h: float = clampf((jug.vida + pendiente) / vmax, 0.0, 1.0)
		var prob: float = prob_vida(h) * cuota
		var tirada: float = tirada_recogible_forzada if tirada_recogible_forzada >= 0.0 else randf()
		var segura: bool = VIDA_RACHA_ACTIVA and not reposicion and prob > 0.0 and racha_sin_vida >= VIDA_RACHA_MAX
		if segura or tirada < prob:
			var cura: float = vmax * RECOGIBLE_VIDA_FRACCION
			Botin3D.soltar_recogible(p_mundo, jug, Botin3D.TIPO_VIDA, cura, pos)
			contar(Botin3D.TIPO_VIDA, "generado", cura)
			PlayLog.event("recogible_vida", {"vida": cura, "h": snappedf(h, 0.01), "pendiente": pendiente, "p": snappedf(prob, 0.001), "racha_antes": racha_sin_vida, "segura": segura})
			racha_sin_vida = 0
		elif prob > 0.0 and not reposicion:
			racha_sin_vida += 1
			PlayLog.event("sin_vida", {"h": snappedf(h, 0.01), "p": snappedf(prob, 0.001), "racha": racha_sin_vida})


## 6/12: suelta la tinta `t` en `pos`: dos gotas de la mitad que saltan a GOTA_SALTO_MIN–GOTA_SALTO_MAX casillas del cuerpo, en lados opuestos (si GOTA_DIVIDIDA y t ≥ GOTA_DIVIDE_MIN),
## o una sola. Cada destino se busca libre (dentro del mapa, sin muro ni agua, a la altura del cuerpo); si no hay ninguno, la gota cae donde caía antes. Devuelve cuántas.
static func _soltar_gotas(p_mundo: Node3D, jug: Jugador3D, pos: Vector3, t: float) -> int:
	if not GOTA_DIVIDIDA or t < GOTA_DIVIDE_MIN:
		Botin3D.soltar_recogible(p_mundo, jug, Botin3D.TIPO_TINTA, t, pos)
		return 1
	var a0: float = randf() * TAU
	for i in range(2):
		var destino: Vector3 = Vector3.INF
		var lejos: float = randf_range(GOTA_SALTO_MIN, GOTA_SALTO_MAX) * Terreno3D.casilla
		for dist in [lejos, GOTA_SALTO_ESTRECHO * Terreno3D.casilla]:
			for giro in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
				var ang: float = a0 + float(i) * PI + float(giro)
				var p: Vector3 = pos + Vector3(cos(ang), 0.0, sin(ang)) * float(dist)
				# 7/12: a la distancia larga, que no atraviese un muro (el punto medio también libre)
				if _punto_libre(p, pos.y) and _punto_libre(pos.lerp(p, 0.5), pos.y):
					destino = p
					break
			if destino != Vector3.INF:
				break
		Botin3D.soltar_recogible(p_mundo, jug, Botin3D.TIPO_TINTA, t * 0.5, pos, destino)
	return 2


static func _punto_libre(p: Vector3, y_cuerpo: float) -> bool:
	if not Terreno3D.hay_mundo():
		return true
	var c: Vector2i = Terreno3D.celda_de(p)
	return Terreno3D.en_mapa(c) and not Terreno3D.bloqueada(c) and not Terreno3D.es_agua(c) and absf(Terreno3D.y_pies(c) - y_cuerpo) <= 0.8


## 6/12: el verraco, la coca y el dragón (jefes que no heredan de Combate3D) sueltan tinta grande y, según la curva, savia donde caen. `origen` = el jefe (su padre es el mundo).
static func soltar_recogibles_jefe(origen: Node3D) -> void:
	if not JEFES_SUELTAN or origen == null or not origen.is_inside_tree():
		return
	var m: Node3D = origen.get_parent() as Node3D
	if m == null:
		return
	soltar_recogibles_en(m, Botin.jugador_de(m), origen.global_position, TINTA_MATAR_GRANDE, 1.0, false, {"jefe": String(origen.name)})


## Pone el clip «Drowning» si el modelo lo trae Y el árbol de animación lo admite (el grafo reducido de los enemigos hoy no: ver el encargo del informe). Si no, la pose de
## muerte de siempre. Devuelve cuánto debe durar el hundimiento: lo que dura el clip (así la cabeza se pierde justo al acabar el forcejeo) o TIEMPO_HUNDIMIENTO sin clip.
## Ya no se espera al 60 % del clip: se empieza a bajar en el acto y es la curva (HUNDIMIENTO_CURVA) la que hace que al principio apenas se hunda.
func _animar_ahogo() -> float:
	if pj == null or not is_instance_valid(pj):
		return TIEMPO_HUNDIMIENTO
	var dur: float = pj.duracion(CLIP_AHOGARSE)
	if dur > 0.0:
		pj.animacion_actual = ""
		pj.set_velocidad_animacion(1.0, false)            # el hundimiento dura lo que el clip (así lo cuenta `dur`): sin ritmo
		pj.jugar(CLIP_AHOGARSE, true)
		if pj.animacion_actual == CLIP_AHOGARSE:
			return dur
	Jugador3D.una_vez(pj, "death")
	return TIEMPO_HUNDIMIENTO


## Altura relativa del hundimiento (0 = en la superficie, 1 = todo el recorrido) para el progreso `p` (0..1): curva potencial y, encima, rebotes de flotación
## que se apagan al final. Es función pura para poder medirla en las pruebas.
static func perfil_hundimiento(p: float) -> float:
	p = clampf(p, 0.0, 1.0)
	return pow(p, HUNDIMIENTO_CURVA)


## Subida (en u, >= 0) por los rebotes de flotación en el progreso `p`: |seno| apagado con (1 - p), así nunca sube de la superficie y a p = 1 vale 0.
static func rebote_hundimiento(p: float) -> float:
	p = clampf(p, 0.0, 1.0)
	return absf(sin(p * PI * HUNDIMIENTO_REBOTES)) * HUNDIMIENTO_REBOTE_ALTURA * (1.0 - p)


## El hundimiento en sí: avisa a Mundo3D («hundido», en la superficie, para las burbujas) y emite `hundido` UNA vez, en el contacto con el agua (no al final), y
## baja el modelo bajo el agua durante `duracion` s con la curva de arriba. El nodo no se libera hasta que acaba.
## Se mueve el modelo y no este nodo: `_physics_process` ya no corre (muerto) y es el que copiaba la posición. Sin botín.
func _hundir_modelo(duracion: float) -> void:
	if cayo_a_sima:
		_caer_modelo_sima()
		return
	texto_grande("¡Hundido!", COLORES["agua"], 0.1)
	duracion_hundimiento = maxf(duracion, 0.1)         # lo lee el Pipeline (`ReaccionesVfx3D.dura_hundimiento`): burbujas y sonido duran lo que el cuerpo tarda en bajar
	if Mundo3D.actual != null:
		Mundo3D.actual.avisar_impacto(_punto_hundido, AVISO_HUNDIDO, maxf(_radio_cuerpo(), 0.4) * 1.5)
	_reaccionar(Mundo3D.R_HUNDIDO, _punto_hundido)          # A4: el mismo hecho que el aviso `impacto` de arriba (conviven: los usan consumidores distintos)
	hundido.emit(self)
	if pj == null or not is_instance_valid(pj):
		queue_free()
		return
	var y_ini: float = pj.position.y
	var y_fin: float = minf(_punto_hundido.y, y_ini) - altura - PROFUNDIDAD_EXTRA_HUNDIDO
	var modelo: Pj3D = pj
	var tw: Tween = create_tween()
	tw.tween_method(func(p: float) -> void:
		if is_instance_valid(modelo):
			modelo.position.y = lerpf(y_ini, y_fin, perfil_hundimiento(p)) + rebote_hundimiento(p),
		0.0, 1.0, maxf(duracion, 0.1))
	tw.tween_callback(func() -> void:
		if is_instance_valid(pj):
			pj.queue_free()
		queue_free())


## 19/12/2026 (lámina 8): la caída a la sima: «¡Al vacío!», el cuerpo baja acelerando `CAIDA_SIMA_U` u y encoge; sin burbujas ni aviso de agua. Emite `hundido` como el ahogado.
func _caer_modelo_sima() -> void:
	texto_grande("¡Al vacío!", COLORES["tierra"] if COLORES.has("tierra") else Color(0.75, 0.55, 0.3), 0.1)
	duracion_hundimiento = CAIDA_SIMA_S
	hundido.emit(self)
	if pj == null or not is_instance_valid(pj):
		queue_free()
		return
	var tw: Tween = create_tween()
	tw.tween_property(pj, "position:y", pj.position.y - CAIDA_SIMA_U, CAIDA_SIMA_S).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(pj, "scale", pj.scale * 0.6, CAIDA_SIMA_S)
	tw.tween_callback(func() -> void:
		if is_instance_valid(pj):
			pj.queue_free()
		queue_free())


## Moneda de oro que se recoge al pasar cerca. Gamefeel lote 2: al soltarse SALTA desde el cuerpo hasta su sitio (un arco con un botecito) y, ya en el suelo, si ella
## pasa a menos de RADIO_IMAN se IMANTA: vuela hacia ella acelerando y se recoge al llegar, con su «ting». Con `Sensacion3D.ACTIVA` = false, como antes: aparece en su sitio
## y se coge a menos de RADIO_COGER.
class Botin3D extends MeshInstance3D:
	const T_SALTO: float = 0.42          ## s del arco desde el cuerpo hasta donde se queda
	const ALTO_SALTO: float = 0.9        ## u que sube el arco
	const RADIO_IMAN: float = 2.4        ## u (en el plano) a las que empieza a ir hacia ella
	const ACEL_IMAN: float = 40.0        ## u/s² con que acelera hacia ella
	const VEL_IMAN_MAX: float = 14.0
	const RADIO_COGER: float = 1.1       ## u a las que se coge sin imán (el de siempre)
	const RADIO_LLEGA: float = 0.45      ## u a las que se coge cuando viene imantada
	var jugador: Jugador3D = null
	var cantidad: int = 10
	var imantada: bool = false
	## C1 (22/11): el mismo recogible sirve para el oro, la GOTA DE TINTA y el de VIDA. Los dos nuevos curan al cogerlos y desaparecen a los RECOGIBLE_DURA s, parpadeando antes.
	const TIPO_ORO: String = "oro"
	const TIPO_TINTA: String = "tinta"
	const TIPO_VIDA: String = "vida"
	const COLOR_VIDA: Color = Color("A3242E")            ## 6/12: color de la SAVIA (antes rosa-rojo de corazón 0,95·0,32·0,38; Pablo vetó los corazones)
	const COLOR_VETA: Color = Color("D9A55B")             ## las vetas doradas de la savia
	const COLOR_BROTE: Color = Color(0.36, 0.66, 0.27)    ## el brote verde de la savia
	const T_PARPADEO: float = 2.0                          ## s finales en que parpadea
	const TANDA_TINTA_MS: int = 900                        ## 22/12: las gotas recogidas con menos de esto entre una y otra son la misma tanda y suenan una sola vez
	static var _ultima_tinta_ms: int = -100000             ## cuándo se recogió la última gota
	const GRUPO_VIDA: String = "recogible_vida"           ## §11.4: los de vida vivos (la curación pendiente los suma)
	var tipo: String = TIPO_ORO
	var valor: float = 0.0                                 ## tinta o vida que da (el oro usa `cantidad`)
	var dura: float = -1.0                                 ## s que le quedan en el suelo (< 0 = para siempre, el oro)
	var _amp_bote: float = 0.06                            ## u de subida y bajada mientras espera en el suelo (la savia, más)
	var _mat_pulso: StandardMaterial3D = null              ## material de la savia: su brillo late
	var _t: float = 0.0
	var _base_y: float = 0.0
	var _vivo: bool = true
	var _t_salto: float = -1.0           ## < 0 = ya en su sitio
	var _desde: Vector3 = Vector3.ZERO
	var _hasta: Vector3 = Vector3.ZERO
	var _vel: float = 0.0

	static func soltar(p_mundo: Node3D, p_jugador: Jugador3D, p_cantidad: int, pos: Vector3) -> Botin3D:
		var b := Botin3D.new()
		b.jugador = p_jugador
		b.cantidad = p_cantidad
		var esfera := SphereMesh.new()
		esfera.radius = 0.16
		esfera.height = 0.1
		esfera.radial_segments = 12
		esfera.rings = 4
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.82, 0.25)
		m.metallic = 0.6
		m.roughness = 0.35
		m.emission_enabled = true
		m.emission = Color(0.9, 0.6, 0.1)
		m.emission_energy_multiplier = 0.6
		esfera.material = m
		b.mesh = esfera
		b.name = "Oro"
		b._hasta = pos + Vector3(randf_range(-0.4, 0.4), 0.3, randf_range(0.2, 0.6))
		b._base_y = pos.y + 0.3
		if Sensacion3D.ACTIVA:
			b._desde = pos + Vector3(0.0, 0.6, 0.0)
			b._t_salto = 0.0
			b.position = b._desde
		else:
			b.position = b._hasta
		p_mundo.add_child(b)
		return b

	## C1 (22/11): una GOTA DE TINTA (`TIPO_TINTA`, color del pigmento activo) o un recogible de VIDA (`TIPO_VIDA`, la SAVIA), que dan `p_valor` al cogerlos.
	## 6/12: `p_destino` (finito) = donde se queda la gota tras el salto (la tinta en dos gotas); `Vector3.INF` = el sitio al azar de siempre.
	static func soltar_recogible(p_mundo: Node3D, p_jugador: Jugador3D, p_tipo: String, p_valor: float, pos: Vector3, p_destino: Vector3 = Vector3.INF) -> Botin3D:
		var b: Botin3D = soltar(p_mundo, p_jugador, 0, pos)
		b.tipo = p_tipo
		b.valor = p_valor
		b.dura = Combate3D.RECOGIBLE_DURA
		b.name = "GotaTinta" if p_tipo == TIPO_TINTA else "RecogibleVida"
		if p_destino.is_finite():
			b._hasta = Vector3(p_destino.x, pos.y + 0.3, p_destino.z)
			if not b.saltando():
				b.position = b._hasta
		if p_tipo == TIPO_VIDA:
			b.add_to_group(GRUPO_VIDA)
			b._amp_bote = 0.12
			_montar_savia(b)
			return b
		var col: Color = COLOR_VIDA
		if p_tipo == TIPO_TINTA:
			var lz: Node = p_mundo.get_tree().get_first_node_in_group("spellcaster") if p_mundo.is_inside_tree() else null
			var t: Variant = lz.get("tinta") if lz != null else null
			col = (t as Tinta).color() if t is Tinta else Color(0.25, 0.4, 0.95)
		var forma := SphereMesh.new()                       # la esfera de abajo se descarta con la gota de verdad
		forma.radius = 0.15
		forma.height = 0.42
		forma.radial_segments = 12
		forma.rings = 6
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.25
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 0.9
		forma.material = m
		b.mesh = forma
		b.set_meta("color", col)
		if p_tipo == TIPO_TINTA:
			GotaTinta3D.montar(b, col)                     # 24/11 (gamefeel, concepto de Pablo): la gota de verdad, con su charco; la esfera de arriba se descarta
		return b

	## 6/12: la SAVIA (provisional, primitivas; Pablo vetó los corazones): una gota roja #A3242E algo mayor que la de tinta, con dos VETAS doradas #D9A55B (anillos finos que giran con ella)
	## y un BROTE verde encima (tallo y dos hojitas). Brilla con un pulso suave y rebota más que el oro, para leerse de lejos y distinguirse de la gota azul de tinta.
	static func _montar_savia(b: Botin3D) -> void:
		var cuerpo := SphereMesh.new()
		cuerpo.radius = 0.2
		cuerpo.height = 0.4
		cuerpo.radial_segments = 14
		cuerpo.rings = 8
		var m := StandardMaterial3D.new()
		m.albedo_color = COLOR_VIDA
		m.roughness = 0.2
		m.emission_enabled = true
		m.emission = COLOR_VIDA
		m.emission_energy_multiplier = 0.9
		cuerpo.material = m
		b.mesh = cuerpo
		b._mat_pulso = m
		b.set_meta("color", COLOR_VIDA)
		var oro := StandardMaterial3D.new()
		oro.albedo_color = COLOR_VETA
		oro.metallic = 0.5
		oro.roughness = 0.3
		oro.emission_enabled = true
		oro.emission = COLOR_VETA
		oro.emission_energy_multiplier = 0.7
		var vetas := MeshInstance3D.new()
		vetas.name = "Vetas"
		var anillo := TorusMesh.new()
		anillo.inner_radius = 0.2
		anillo.outer_radius = 0.216
		anillo.rings = 20
		anillo.ring_segments = 6
		vetas.mesh = anillo
		vetas.material_override = oro
		vetas.rotation = Vector3(PI * 0.5, 0.0, 0.0)           # anillo vertical
		b.add_child(vetas)
		var veta2 := MeshInstance3D.new()
		veta2.name = "Veta2"
		veta2.mesh = anillo
		veta2.material_override = oro
		veta2.rotation = Vector3(PI * 0.5, 0.0, PI * 0.5)      # otro, cruzado con el primero
		b.add_child(veta2)
		var verde := StandardMaterial3D.new()
		verde.albedo_color = COLOR_BROTE
		verde.roughness = 0.5
		verde.emission_enabled = true
		verde.emission = COLOR_BROTE
		verde.emission_energy_multiplier = 0.4
		var brote := MeshInstance3D.new()
		brote.name = "Brote"
		var tallo := CylinderMesh.new()
		tallo.top_radius = 0.014
		tallo.bottom_radius = 0.02
		tallo.height = 0.14
		brote.mesh = tallo
		brote.material_override = verde
		brote.position = Vector3(0.0, 0.26, 0.0)
		b.add_child(brote)
		for lado in [-1.0, 1.0]:
			var hoja := MeshInstance3D.new()
			hoja.name = "Hoja"
			var hm := SphereMesh.new()
			hm.radius = 0.07
			hm.height = 0.05
			hm.radial_segments = 8
			hm.rings = 4
			hoja.mesh = hm
			hoja.material_override = verde
			hoja.position = Vector3(0.07 * lado, 0.34, 0.0)
			hoja.rotation = Vector3(0.0, 0.0, -0.5 * lado)
			b.add_child(hoja)

	## ¿Está todavía saltando hacia su sitio? (las pruebas lo leen)
	func saltando() -> bool:
		return _t_salto >= 0.0

	func _process(delta: float) -> void:
		if not _vivo:
			return
		if dura >= 0.0 and _t_salto < 0.0 and not imantada:
			dura -= delta
			visible = dura > T_PARPADEO or fmod(dura, 0.25) > 0.1     # parpadea al final: hay que ir a por él
			if dura <= 0.0:
				_vivo = false
				Combate3D.contar(tipo, "caducado", valor)
				PlayLog.event("recogible_perdido", {"tipo": tipo, "valor": snappedf(valor, 0.01)})
				queue_free()
				return
		_t += delta
		rotate_y(delta * (2.0 if not imantada else 9.0))
		if _mat_pulso != null:
			_mat_pulso.emission_energy_multiplier = 0.9 + 0.5 * sin(_t * 5.0)          # 6/12: la savia late
		if tipo == TIPO_TINTA:                                  # 24/11 (gamefeel): el charco solo con ella quieta; imantada, se estira hacia ella
			var hacia_j: Vector3 = jugador.position + Vector3(0.0, 0.8, 0.0) - position if jugador != null and is_instance_valid(jugador) else Vector3.ZERO
			GotaTinta3D.al_paso(self, _t_salto < 0.0 and not imantada, _base_y - 0.3, imantada, hacia_j, _vel)
		if _t_salto >= 0.0:
			_t_salto += delta
			var u: float = clampf(_t_salto / T_SALTO, 0.0, 1.0)
			var plano: Vector3 = _desde.lerp(_hasta, u)
			var arco: float = 4.0 * ALTO_SALTO * u * (1.0 - u)
			var bote: float = absf(sin(clampf((_t_salto - T_SALTO) / 0.18, 0.0, 1.0) * PI)) * 0.12
			position = Vector3(plano.x, lerpf(_desde.y, _base_y, u) + arco + bote, plano.z)
			if _t_salto >= T_SALTO + 0.18 or (_t_salto >= T_SALTO and _cerca_para_iman()):     # si ella ya está cerca, no espera al bote
				_t_salto = -1.0
				_t = 0.0
			return
		if jugador == null or not is_instance_valid(jugador) or jugador.muerto:
			position.y = _base_y + sin(_t * 3.0) * _amp_bote
			return
		if tipo != TIPO_ORO and cabe() <= 0.01:
			# §11.5 (22/11): con la barra llena ni se imanta ni se coge: se queda en el suelo (y caduca a su hora) para cuando haga falta.
			imantada = false
			_vel = 0.0
			position.y = _base_y + sin(_t * 3.0) * _amp_bote
			return
		var hacia: Vector3 = jugador.position + Vector3(0.0, 0.8, 0.0) - position
		var d: float = Vector2(hacia.x, hacia.z).length()
		var misma_altura: bool = absf(jugador.position.y - _base_y) < 1.4
		if Sensacion3D.ACTIVA and misma_altura and (imantada or d < jugador.radio_botin(RADIO_IMAN)):
			imantada = true
			_vel = minf(VEL_IMAN_MAX, _vel + ACEL_IMAN * delta)
			var paso: float = minf(_vel * delta, hacia.length())
			position += hacia.normalized() * paso
			if hacia.length() - paso <= RADIO_LLEGA:
				_coger()
			return
		position.y = _base_y + sin(_t * 3.0) * _amp_bote
		if d < jugador.radio_botin(RADIO_COGER) and misma_altura:
			_coger()

	func _cerca_para_iman() -> bool:
		if jugador == null or not is_instance_valid(jugador) or jugador.muerto:
			return false
		return Vector2(jugador.position.x - position.x, jugador.position.z - position.z).length() < jugador.radio_botin(RADIO_IMAN) and absf(jugador.position.y - _base_y) < 1.4

	## §11.5: cuánto de este recogible cabe ahora en su barra (la tinta o la vida que le falta a ella); el oro, todo.
	func cabe() -> float:
		if tipo == TIPO_TINTA:
			var t: Tinta = _tinta()
			return maxf(0.0, t.maxima - t.actual) if t != null else 0.0
		if tipo == TIPO_VIDA:
			return maxf(0.0, Estado.i().vida_max - jugador.vida) if jugador != null and is_instance_valid(jugador) else 0.0
		return INF

	func _tinta() -> Tinta:
		var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
		var t: Variant = lz.get("tinta") if lz != null else null
		return t as Tinta if t is Tinta else null

	func _coger() -> void:
		_vivo = false
		visible = true
		if tipo == TIPO_TINTA or tipo == TIPO_VIDA:
			# §11.5: entra lo que cabe; el número enseña ESO (antes «+12 vida» aunque curase 3), y lo que sobra se apunta como desperdiciado.
			var entra: float = minf(valor, cabe())
			if tipo == TIPO_TINTA:
				var t: Tinta = _tinta()
				if t != null:
					t.recuperar(entra)
				Combate3D.flotante(get_parent(), position + Vector3(0, 0.5, 0), "+%d tinta" % int(round(entra)), get_meta("color", Color(0.3, 0.55, 1.0)) as Color)     # 24/11: la gota ya no lleva malla propia
				# 22/12 (Pablo: «no hace falta en cada gota; un sonido de recoger muy sutil»): suena la primera de cada tanda y las que llegan seguidas callan.
				var ahora: int = Time.get_ticks_msec()
				if ahora - _ultima_tinta_ms > TANDA_TINTA_MS:
					Sfx.play(self, "recoger_tinta")
				_ultima_tinta_ms = ahora
			else:
				if jugador != null and is_instance_valid(jugador):
					jugador.curar(entra)
				Combate3D.flotante(get_parent(), position + Vector3(0, 0.5, 0), "+%d vida" % int(round(entra)), COLOR_VIDA.lerp(COLOR_VETA, 0.35).lightened(0.2))
				Sfx.play(self, "pocion_fin")
			Combate3D.contar(tipo, "recogido", valor)
			Combate3D.contar(tipo, "recuperado", entra)
			Combate3D.contar(tipo, "desperdiciado", valor - entra)
			PlayLog.event("coge_" + tipo, {"valor": snappedf(valor, 0.01), "recuperado": snappedf(entra, 0.01), "desperdiciado": snappedf(valor - entra, 0.01)})
			queue_free()
			return
		Estado.i().dar_oro(cantidad)
		Combate3D.flotante(get_parent(), position + Vector3(0, 0.5, 0), "+%d oro" % cantidad, Color(1, 0.9, 0.4))
		if Sensacion3D.ACTIVA:
			Sfx.play(self, "moneda")
		PlayLog.event("oro", {"cantidad": cantidad, "total": Estado.i().oro})
		queue_free()


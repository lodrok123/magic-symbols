# Reactivo3D · datos: señales, grupos, medidas, tabla de combustibles y fuentes, estado de la pieza y variables comunes.
extends "res://objetos/pieza_reactiva_3d.gd"

var flag_consumido: String = ""

var clave_carbonizacion: String = ""   ## Estado visual parcial, separado de la flag de consumo.

## OBJETOS DEL TEST 2 QUE REACCIONAN A UN HECHIZO EN 3D (tarea 4.7). Dueño: JUEGO (`objetos/` es del Juego, docs/PROPIETARIOS.md §1).
## El Pipeline solo lo COLOCA (PruebaTest2._reactivo: `preparar()` + `fx`/`celda`/`visual`) y pinta su visual; no decide cómo reacciona.
##
## 21/10 (A1 de docs/PLAN_EOW.md) · PAPELES. Lo que un objeto hace ante un hechizo ya no se decide por su `tipo` («es un seto») sino por
## sus PAPELES («puede arder», «propaga la llama»…): `PAPELES_POR_TIPO` da los de cada tipo y `papeles` (`@export`) los retoca por pieza con
## `+nombre` / `-nombre` (una variante = una diferencia de papeles: un seto con `-inflamable` no prende; una telaraña con `+mojable` se moja).
## `COMBUSTIBLES` y `FUENTES` guardan solo NÚMEROS (segundos, escala…). El MONTAJE visual y la geometría (`_ready`, `_alto_cuerpo`,
## `punto_activacion`, `nivel_altura`) siguen por `tipo`: dependen del modelo, no de lo que reacciona. Vocabulario y significado: ver PAPELES.
##
## 21/10 (A2 de docs/PLAN_EOW.md) · EL FUEGO PASA POR CONTACTO. Regla de Pablo: el fuego solo pasa de algo que ESTÁ ARDIENDO a algo INFLAMABLE
## que lo TOCA; no hay radio de calor. Dos formas de «tocar», las dos documentadas aquí:
##   · CUERPOS (enemigos y flechas): `toca_punto(p, radio)` mira si el punto está dentro de la caja de este objeto (+ el radio de quien toca).
##     Lo usa `Combate3D` (un goblin ardiendo prende lo que pisa; lo que arde le prende a él; la flecha sale ardiendo si cruza una llama).
##     `emite_fuego_por_contacto()` dice si este objeto, ahora, pasa la llama a lo que lo toca.
##   · REJILLA (objetos entre sí): `_contagiar` (≤ 1,7 casillas cada 0,8 s) NO es un radio de calor: es el «vecino de rejilla». Las cajas de dos
##     piezas de casillas distintas nunca se solapan (caja ≈ 0,9 casillas, hueco de 0,1 entre vecinas), así que el contacto entre piezas es,
##     en la práctica, ser vecino de casilla (alcance de 1,7 casillas = vecinas y diagonales). Se queda como está; solo cambia cómo se llama.
## Mojado sigue bloqueando en las dos formas (`can_burn` / `esta_mojado`).
##
## Un solo nodo con varios `tipo`, que implementa el contrato on_spell_hit de Lanzador3D (diario, 2026-10-06 00:50):
## es un Area3D en la capa CAPA_REACTIVO, decide por `rune_data.tags` y trae `spell_reacts`, `carried_element` y
## `nivel_altura`. Las reglas son las del 2D (combustible.gd, fogata.gd, nivel_base.gd: Interruptor, PlacaPeso, puente)
## y las de docs/ESTADOS_SUELO.md §1.6. Los estados se ven por MATERIAL (tinte, emisión, escala), no por PNG.
##
##   seto · tronco · telarana   arden: calor o rayo prenden → CHAMUSCADO (se oscurece) → desaparecen con su cuerpo; agua o
##                              frío los apagan (vuelven a estar sanos); contagian a ≤ 1,7 casillas cada 0,8 s y el viento,
##                              en su cono, a ≤ 3,6. Seto, tronco y telaraña son muro hasta que se queman.
##   totem (fuego|agua|rayo)    se activa con SU elemento (calor · agua · rayo/eléctrico) y se queda: brilla, suelta motas.
##   fogata · brasero           fuego de mapa: calor lo enciende, agua o frío lo apagan; si arde, el viento se lleva la llama.
##                              El brasero es la "antorcha" del Test 2 (empieza apagado); la fogata, empieza encendida.
##   puente                     plegado (levantado, la casilla bloquea) hasta `tender()`, que lo baja. No oye hechizos:
##                              lo tiende el tótem de rayo.
##   placa                      se hunde y se queda cuando algo con peso la pisa (nodo del grupo GRUPO_PESO: bloque de
##                              tierra del Lanzador o empujable). El jugador no pesa.
##   emisor_rayo                9.7 · fuente eléctrica del Bosque 1 (letra `e`): cristal con chispas y destellos PERMANENTES.
##                              No oye hechizos; la corriente por el agua la mete el Juego (emisor_rayo_3d.gd, 9.10).
##   puerta_goblin · torre_goblin  10/10 · madera del campamento goblin (letras `y` y `o`): arden como un seto grande y se
##                              consumen (la puerta deja libre el paso). Nacen con la pieza de su mismo nombre.
##   surtidor                   9.7 · fuente de piedra (letra `u`): con agua echa un chorro, se llena su pila y emite
##                              `activado("surtidor", "agua")` (cada vez). Llenar el cauce es cosa del Juego (9.11).
##                              Con la pieza `tinaja_ruina` (10/10) es una TINAJA con cuatro estados: vacía → llenándose
##                              (T_LLENADO s, sube el agua dentro) → inclinándose (T_INCLINA s, de INCLINA_DESDE° a INCLINA_HASTA°)
##                              → vertiendo (chorro por el pico, gotas y arroyo hacia +Z local hasta la casilla de
##                              delante). Emite `activado` AL EMPEZAR a verter, una sola vez; se queda vertiendo.
##   cuenco                     7/11 · pila de piedra CON AGUA a la vista (letra `C`): papeles `recibe_agua` + `hace_vapor`, material piedra (no arde). El calor revienta el agua:
##                              desaparece del cuenco y suelta una bocanada gorda de vapor y la nube grande de VAPOR_POR_TIPO["cuenco"]; el agua lo vuelve a llenar. Emite `activado("cuenco", "agua")`.
##
## Quien lo coloca (PruebaTest2._reactivo) pone antes `fx`, `celda` y `visual`, y conecta `consumido` para liberar la casilla.

signal consumido(celda: Vector2i)

## RF02 (14/12): ha acabado de arder SIN consumirse (no tiene el papel `se_consume`): sigue en su casilla, chamuscada.
signal chamuscado(celda: Vector2i)

var agotado: bool = false            ## RF02: ya ardió sin consumirse; no vuelve a prender

var botin_helado: String = ""        ## RF05: lo que da ESTA pieza al recogerla helada ("seda:1,pluma:1"); "" = lo de `reactivos_mapa.tsv`

var productos_dados: int = 0         ## RF02: veces que ha soltado la tabla del quemado (0 o 1; lo mira la prueba)

## tipo, elemento ("" si no aplica): tótem activado, fuente encendida/apagada, puente tendido, placa pisada.
signal activado(tipo: String, elemento: String)

## Solo la tinaja: el arroyo ha llegado al canal (T_CAUDAL s después de empezar a caer el agua). Es la señal para llenar el canal:
## llenarlo con `activado` (que sale al empezar a verter) lo haría arrancar antes de que el agua lo alcance.
signal agua_llega

## 15/12/2026 (idea «tinaja que la tierra vuelca», aceptada por Pablo): la tinaja ha girado y ahora vierte hacia `lado` (n, e, s, o).
signal volcada(lado: String)

## 16/10 (Fase 14.6, laboratorio de fuego): la llama de una fogata o un brasero se enciende (true) o se apaga (false). `activado` ya dice
## lo mismo pero con dos textos; esta es la que escucha Puzle3D (`brasero.encendido` / `brasero.apagado`).
signal llama(encendida: bool)

## F3 (29/10, hoguera): la jugadora ha pulsado E junto a una fogata o un brasero ENCENDIDOS. Lleva la casilla de la pieza. Quien lo escucha (`Jugabilidad3D`) guarda la partida y abre
## la síntesis con `donde = hoguera`; el Reactivo no sabe nada de partidas ni de recetas.
signal hoguera_abierta(celda: Vector2i)

## R2: cambios de estado por reacción, uno por señal para que `Puzle3D` pueda oírlos (`SENALES` de escenas/puzle.gd, que no se toca desde aquí): `true` = empieza, `false` = termina.
signal conduce_cambio(si: bool)      ## papel `conduce`: mojado lleva la corriente / se seca o se acaba el tiempo

signal congelado_cambio(si: bool)    ## papel `congelable`: el hielo lo congela / se descongela

signal enredado_cambio(si: bool)     ## la naturaleza lo traba / el fuego lo libera o se acaba el tiempo

const GRUPO_ARDE: String = "flammable3d"

const GRUPO_REACTIVO: String = "reactivo3d"

const GRUPO_BRASERO: String = "brasero3d"       ## 28/11: solo los braseros (cualquiera del juego): el glifo `busca` los recorre sin mirar todos los reactivos

const GRUPO_SACUDIBLE: String = "sacudible3d"

const GRUPO_PESO: String = "peso"          ## lo que pesa lo tiene que poner el Juego (bloque de tierra) y el empujable

const S: float = 2.3                       ## lado de una casilla (el de PruebaTest2.S)

const CONTAGIO: float = 1.7 * S            ## 110 px del 2D

const CONTAGIO_VIENTO: float = 3.6 * S     ## 230 px

const PUNTO_VIENTO: float = 0.3

const INTERVALO_CONTAGIO: float = 0.8

const FUNDIDO: float = 0.6

const CHAMUSCADO: Color = Color(0.3, 0.25, 0.22)       ## tinte uniforme de antes de V6: solo se usa si el material no es el común o `Ocluso3D.usar_quemado_disolver` = false

## V6: con el material común de `Ocluso3D` mientras arde sube su uniform `quemado` (0 → 1 a lo largo de los segundos de combustión) y al consumirse
## `disolver` va de 0 a 1 en T_DISOLVER s (el tiempo que antes tardaba en aplastarse) y SOLO ENTONCES se libera la pieza. La lógica no cambia.
const T_DISOLVER: float = 0.5

const APAGADO: Color = Color(0.72, 0.7, 0.72)          ## la pira apagada del 2D

const COLOR_ELEMENTO: Dictionary = {
	"fuego": Color(1.0, 0.55, 0.25), "agua": Color(0.45, 0.75, 1.0), "rayo": Color(1.0, 0.92, 0.4),
}

## tipo -> [segundos ardiendo, escala de las llamas, medio lado de la zona que arde (u), alto del cuerpo (u)]
const COMBUSTIBLES: Dictionary = {
	"seto": [3.5, 1.0, 0.8, 1.3], "tronco": [4.0, 0.8, 0.8, 0.7], "telarana": [1.6, 0.8, 0.7, 2.0],
	# 10/10 (campamento goblin): la madera de la puerta y de la torre. Más tiempo que un seto (son grandes) y llamas más grandes.
	"puerta_goblin": [5.0, 1.3, 1.4, 1.8], "torre_goblin": [7.0, 1.5, 1.0, 3.2],
}

## Cuerpo ancho (u) de lo que no cabe en una casilla: la zona donde le acierta un hechizo. Lo demás: 0,9 casillas.
const ANCHO_CUERPO: Dictionary = {"puerta_goblin": S * 1.6, "surtidor": S * 1.0}      # 11/10: la tinaja era 1,5 S (demasiado grande)

## Fondo (u) del cuerpo cuando no es 0,9 casillas. La tinaja es un cuerpo grande: su zona envuelve la panza, la boca y el pedestal
## aunque se incline, para que el hechizo le acierte donde se ve.
const FONDO_CUERPO: Dictionary = {"surtidor": S * 1.0}

## tipo -> [alto de las llamas sobre el suelo (u), escala de las llamas, radio de la zona que arde, alto del cuerpo]
const FUENTES: Dictionary = {
	"fogata": [0.1, 0.8, 0.25, 0.6], "brasero": [1.25, 0.65, 0.12, 1.4],
}

const ALTO_TOTEM: float = 1.8

## Números que se usan cuando una pieza gana `+inflamable` / `+fuente_fuego` sin tener fila propia arriba (los del seto y los de la fogata):
## así dar un papel a una pieza nueva no revienta con una clave que falta.
const COMBUSTIBLE_BASE: Array = [3.5, 1.0, 0.8, 1.3]

const FUENTE_BASE: Array = [0.1, 0.8, 0.25, 0.6]

## RF04: radio del impacto en curso (u). 0 = un punto. Lo puede poner quien aplica un efecto con área antes de avisar a las piezas; hoy nadie lo pone (las pruebas sí).
static var radio_impacto: float = 0.0

const ALCANCE_HOGUERA: float = 2.7               ## u: a cuánto hay que estar de una fogata / un brasero encendidos para usarlos con E (la casilla mide 2,3)

const ALCANCE_RECOGER: float = 2.0                ## u: a cuánto hay que estar para coger con E lo helado

## La tabla que suelta al consumirse ardiendo quien tiene `deja_producto` (el carbón). La telaraña no lo tiene: su botín es la seda helada.
const TABLA_QUEMADO: String = "seto_quemado"

const TABLA_SACUDIR: String = "tronco_golpe"

## 21/12/2026 (R2 de Pablo, 17/12: «la tabla manda»): los tipos que responden lo que dice la tabla de su material (`Materia.reaccion`). Ver `_tabla_manda`.
const QUIMICA = preload("res://mundo/quimica_entorno_3d.gd")

enum EstadoObj { SANO, ARDIENDO, CONSUMIDO }

var tipo: String = ""

var elemento: String = ""

var celda: Vector2i = Vector2i.ZERO

var fx: Vfx3D = null

var visual: Node3D = null

var start_lit: bool = false          ## fogata: nace encendida

## 24/10 (Cueva, fase 3): cuánto más luz da la llama de una fuente de fuego (brasero, fogata) que la de siempre. Lo pone el mapa (`; pieza … brasero luz=<x>`): en la Cueva, casi a oscuras, el brasero tiene
## que alumbrar de verdad. Multiplica la energía y abre un poco el alcance (la mitad de lo que sube).
var mult_luz: float = 1.0

var enciende_por_hierba: bool = false

## 17/12 (Pablo, playtest de Terra Fina: «he hecho trampa con flecha»): brasero `solo_mecha=si` que solo enciende la llama de una mecha (seto o hierba
## vecinos que arden), nunca un hechizo ni un pulso dados de lleno.
var solo_mecha: bool = false

var mult_emision: float = 1.0           ## 3/12: cuánto se tiñe el modelo al arder. Los braseros del pack (piedra, objetos/brasero_pack.gd) lo bajan: a 1 el pedestal entero salía naranja

var datos_fuente: Array = []            ## 24/10: [alto de las llamas, escala, radio, alto del cuerpo] propios de este brasero (si el modelo no mide lo de siempre); vacío = la fila de FUENTES

## Lo que el nivel hace para que el fuego de un objeto prenda la hierba: (posicion: Vector3, radio: float, viento: Vector3).
var hierba_cerca: Callable = Callable()

var estado: EstadoObj = EstadoObj.SANO

var helada: bool = false             ## F1 (`helable`): el hielo la heló; ya no bloquea ni arde y se coge con E

var cogida: bool = false             ## F1: ya se cogió lo que daba al helarse

var sacudidas: int = 0               ## F1 (`sacudible`): cuántas veces ha soltado algo (las pruebas)

var _ultima_sacudida: float = -1000000.0   ## reloj de juego (s) de la última vez que soltó algo

var soltado: Array = []              ## F1: lo último que soltó ([{que, n}]; las pruebas lo leen)

var is_lit: bool = false             ## arde (igual que en el 2D: el hielo y el viento lo miran)

var activo: bool = false             ## tótem activado

var ultima_parte: String = ""        ## RF04: la parte en que se resolvió el último impacto ("" = sin partes o fuera de todas)

var impactos_por_parte: Dictionary = {}     ## RF04: {parte: veces} (las pruebas y el inspector)

var impactos_descartados: int = 0    ## RF04: avisos repetidos del mismo impacto que no se aplicaron

var usado: bool = false              ## placa pisada / puente tendido

## --- 16/10 (Fase 14.6) · BRASERO CON RELÉ ---
## Un brasero con relé, al encenderse, cuenta: a los `T_RELE_ESPERA` s enciende al siguiente de la fila (`rele_siguiente`) y a los
## `T_RELE_DURA` s se apaga solo. El siguiente hace lo mismo con el suyo, así que la llama «corre» por la fila y va dejando atrás
## braseros apagados. Sin `configurar_rele` el brasero es el de siempre (no se apaga solo y no contagia).
const T_RELE_ESPERA: float = 1.5

const T_RELE_DURA: float = 6.0

var rele_activo: bool = false

var rele_siguiente: Reactivo3D = null

var rele_espera: float = T_RELE_ESPERA

var rele_dura: float = T_RELE_DURA

var _t_rele: float = 0.0

var _rele_contagiado: bool = false

## --- 7/12/2026 · RAÍCES QUE REBROTAN (plantilla `muro_fuego_raices`, «Las raíces que rebrotan» del MAPA CONCEPTUAL DEMO) ---
## Un seto con familia de rebrote (`seto … rebrota=<grupo>` en Puzle3D; todos los del mismo grupo comparten ESTE Array) no pasa la llama a sus vecinos
## (Puzle3D le quita `propaga_llama`) y, al acabar de arder, solo se consume si TODA su familia prendió a la vez: cada hermano arde con un `_t` que no se
## aparta del suyo más de `REBROTE_VENTANA` s, o ya se consumió. Si no, REBROTA: vuelve a sano, sin chamuscado. Entre dos flechas hay al menos la recarga
## de la flecha (1 s) más el trazo, así que una fila de raíces solo cae con algo que las prenda juntas: el muro de fuego (fuego + ᛁ vertical).
const REBROTE_VENTANA: float = 1.0

var rebrote_familia: Array = []

## 10/12: la ventana de ESTE hermano (`seto … rebrota=<grupo> ventana=<s>`; defecto REBROTE_VENTANA: nada cambia). La sala de la vena recta pide 3 s: el haz sostenido
## recorre la fila a 4 casillas/s y no la prende «a la vez» en 1 s, pero sí en 3.
var rebrote_ventana: float = REBROTE_VENTANA

signal rebrotado(celda: Vector2i)

## --- 16/10 (Fase 14.6) · LEÑA MOJABLE (el cortafuegos) ---
## El contagio (1,7 casillas cada 0,8 s) corre más que la combustión (3,5 s), así que un hueco quemado no frena un incendio: el único
## cortafuegos posible es no dar combustible. Con `mojable = true` el agua MOJA un seto/tronco sano y no prende durante T_MOJADO s
## (como la hierba mojada de la maqueta, que dura 8). Por defecto es false: sin pedirlo, el agua sigue sin hacerle nada a la leña sana.
## Por qué 12 s y no los 8 de la hierba: medido en F4, un seto vecino sigue ardiendo y contagiando cada 0,8 s durante 3,5 s (más lo que tarde en
## prender él); con 8 s el seto mojado se secaba a mitad del incendio y prendía igual.
const T_MOJADO: float = 12.0

var _mojado_s: float = 0.0           ## s que le quedan empapado (se cuenta con el delta del juego, no con el reloj de pared)

var _dosis_calor: int = 0            ## R2: calores recibidos estando mojado desde la última vez que se mojó (ver DOSIS_CALOR_MOJADO)

var _conduce_s: float = 0.0          ## R2 (`conduce`): s que le quedan mojado y conduciendo

var _congelado_s: float = 0.0        ## R2 (`congelable`): s que le quedan congelado

var _enredado_s: float = 0.0         ## R2: s que le quedan enredado

var _escarcha_s: float = 0.0         ## R2: s de escarcha (hielo sobre metal / tela)

var _caliente_s: float = 0.0         ## R2: s al rojo (magma sobre metal)

var astillado: bool = false          ## 21/12 (tabla de la madera): la tierra lo ha abierto en astillas; arde ARDE_ASTILLADO_X veces lo suyo

var _lleno_agua: bool = false        ## `hace_vapor`: el recipiente tiene agua (la pone `brotar`, la quita `_vaporizar`). La tinaja no lo usa: vierte y se queda vacía

var _humedad_visual: float = 0.0    ## secado de la piedra del recipiente; no es el papel mecánico mojable

var _vapor_faltan: int = 0           ## `hace_vapor`: marcados de vapor que le quedan por hacer

var _vapor_s: float = 0.0            ## `hace_vapor`: s hasta el siguiente marcado

var _conduciendo: bool = false       ## R2: está registrado en Terreno3D.conductores ahora (para emitir `conduce_cambio` solo al cambiar)

var _quemado_v: float = 0.0        ## V6: último valor de `quemado` aplicado (0..1)

var _disolver_v: float = 0.0       ## V6: último valor de `disolver` aplicado (0..1)

var _mats: Array = []            ## [material copiado (StandardMaterial3D o el ShaderMaterial de Ocluso3D), Color original]

var _sprites: Array = []             ## [SpriteBase3D, Color original]

var _llama: FuegoToy = null

var _combustion: Node3D = null   ## presentación del frente; no decide cuándo se consume

var _feedback_materia: Node3D

var _snd_fuego: AudioStreamPlayer3D = null   ## el crepitar en bucle mientras arde / está encendido (Sfx3D); se apaga con la llama

var _luz: OmniLight3D = null

var _t: float = 0.0

var _t_contagio: float = 0.0

var _k: float = 0.0                  ## 0 sano … 1 chamuscado

var _tween: Tween = null

var _disco: MeshInstance3D = null

var _motas: Node3D = null

var _plegado: bool = true

var _forma_cuerpo: CollisionShape3D = null   ## la caja de acierto (la crea `_ready`); A2 la usa para saber qué cuerpos lo tocan

var _agua_pila: MeshInstance3D = null    ## surtidor: el agua de la pila (invisible hasta el primer chorro)

var _es_tinaja: bool = false

var _llenando: bool = false

var _pivote: Node3D = null               ## tinaja: gira la tinaja entera (modelo, agua de la boca) al inclinarse

var vuelca: bool = false

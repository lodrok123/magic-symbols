class_name Reactivo3D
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

## --- PAPELES (21/10, A1 del plan EoW) ---
## Por qué: antes cada decisión era «¿es un seto? ¿es una fogata?» (`COMBUSTIBLES.has(tipo)`, `match tipo`). Para que una variante (un seto que no
## arde, una telaraña que se moja) no pida tocar el código, cada objeto lleva una lista de PAPELES y el código pregunta por el papel, no por el
## tipo. Lo que MIRA el código con cada uno (no lo que «parece»):
const P_INFLAMABLE: String = "inflamable"          ## calor o rayo lo prenden; arde COMBUSTIBLES[tipo][0] s, se chamusca y se consume. Mojado no prende.
const P_PROPAGA_LLAMA: String = "propaga_llama"    ## mientras arde contagia a lo inflamable de ≤ 1,7 casillas y el viento lleva su llama (≤ 3,6, en su cono)
const P_APAGA: String = "apaga"                    ## el agua o el frío APAGAN su llama (arde → sano). Es el nombre del plan: léase «se deja apagar»
const P_MOJABLE: String = "mojable"                ## el agua lo MOJA estando sano y no prende durante T_MOJADO s (el cortafuegos); por defecto nadie lo tiene
const P_PESADO: String = "pesado"                  ## cuenta como peso para las placas: entra en el grupo GRUPO_PESO
const P_CONDUCE: String = "conduce"                ## lleva la corriente (el cristal emisor). R2: el agua lo MOJA y mojado entra en `Terreno3D.conductores` T_CONDUCE s (como el nexo); el calor lo seca
const P_CONGELABLE: String = "congelable"          ## el frío lo CONGELA CONGELADO_S s (R2): no se activa, no se sacude y no arde; el calor lo descongela (distinto de `helable`, que es para siempre y se recoge)
## Tres papeles MÁS que el plan no nombra pero sin los cuales seguiría un `match tipo` en pie (Pablo lo dirá si prefiere otros nombres):
const P_FUENTE_FUEGO: String = "fuente_fuego"      ## fuego de mapa (fogata, brasero): el calor lo ENCIENDE, no se consume (FUENTES da los números); el rayo no lo toca
const P_ACTIVABLE: String = "activable"            ## se activa UNA vez con su `elemento` (tótem: calor · agua · rayo) y se queda
const P_RECIBE_AGUA: String = "recibe_agua"        ## el agua lo llena y brota (surtidor, tinaja)
## F1 (29/10, PLAN_BASE_DATOS §3.2): dos papeles más, los que hacen que reaccionar DÉ algo.
const P_SACUDIBLE: String = "sacudible"            ## un golpe cuerpo a cuerpo (F) lo sacude y suelta la tabla `tronco_golpe`, no más de una vez cada T_SACUDIR s (el árbol)
const P_HELABLE: String = "helable"                ## el hielo lo hiela: deja de bloquear su casilla, ya no arde y se recoge con E dando lo de `reactivos_mapa.tsv` (la telaraña → `seda`)
## 7/11: un recipiente de agua que el calor revienta.
const P_HACE_VAPOR: String = "hace_vapor"          ## el calor lo revienta y suelta una nube de vapor en su casilla y las de alrededor; se queda vacío y se puede volver a llenar con agua
## 14/12 (plan de reactividad, RF02): la combustión en cuatro papeles. «Puede arder» (`inflamable`) y «propaga» (`propaga_llama`) ya estaban; estos dos estaban
## atados al tipo de pieza (todo inflamable se consumía, y el carbón lo daba una lista de tipos).
const P_SE_CONSUME: String = "se_consume"          ## al acabar de arder DESAPARECE y libera su casilla. Sin él, se apaga sola y se queda en pie, chamuscada, y ya no vuelve a prender (`agotado`)
const P_DEJA_PRODUCTO: String = "deja_producto"    ## al consumirse suelta la tabla `seto_quemado` (el carbón), una sola vez. Sin `se_consume` no da nada: no hay transición
## 15/12 (plan de reactividad, RF04): resolver el impacto POR PARTE. Solo hace algo en los tipos con partes definidas (`PARTES_POR_TIPO`); en los demás no cambia nada.
const P_POR_PARTES: String = "por_partes"          ## el impacto se resuelve en la parte tocada (objetos/partes_reactivo.gd). De serie nadie lo tiene: se pide con `+por_partes`
const PAPELES_VALIDOS: Array = [
	P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_MOJABLE, P_PESADO, P_CONDUCE, P_CONGELABLE, P_FUENTE_FUEGO, P_ACTIVABLE, P_RECIBE_AGUA, P_SACUDIBLE, P_HELABLE, P_HACE_VAPOR,
	P_SE_CONSUME, P_DEJA_PRODUCTO, P_POR_PARTES,
]
## RF04: todas las reacciones que `reaccion_a` puede devolver (las lee el validador: una parte no puede cambiar hacia una reacción que no existe).
const REACCIONES: Array = ["activa", "agita", "apaga", "astilla", "aviva", "brota", "calienta", "chamusca", "congela", "crece", "derrite", "enciende", "enreda", "escarcha", "hiela", "libera", "moja", "prende", "seca", "vaporiza"]
## RF04: las PARTES de cada tipo, por orden de prioridad (formato en objetos/partes_reactivo.gd). Solo cuentan con el papel `por_partes`.
##   cuenco · `contenido`: la columna sobre el agua (lo que cae en la boca: una zona, algo que llueve). Reacciona como siempre.
##          · `recipiente`: la pared de piedra (un tiro de lado). El calor ya no revienta el agua: calienta la piedra, que se ve al rojo unos segundos.
const PARTES_POR_TIPO: Dictionary = {
	"cuenco": [
		{"id": "contenido", "cajas": [[Vector3(0.0, 0.9, 0.0), Vector3(0.5, 0.6, 0.5)]]},
		{"id": "recipiente", "cajas": [[Vector3(0.0, 0.75, 0.0), Vector3(1.0, 0.75, 1.0)]], "cambia": {"vaporiza": "calienta"}},
	],
}
## RF04: radio del impacto en curso (u). 0 = un punto. Lo puede poner quien aplica un efecto con área antes de avisar a las piezas; hoy nadie lo pone (las pruebas sí).
static var radio_impacto: float = 0.0
const T_SACUDIR: float = 30.0                     ## s que el mismo árbol tarda en volver a soltar algo
const ALCANCE_HOGUERA: float = 2.7               ## u: a cuánto hay que estar de una fogata / un brasero encendidos para usarlos con E (la casilla mide 2,3)
const ALCANCE_RECOGER: float = 2.0                ## u: a cuánto hay que estar para coger con E lo helado
## La tabla que suelta al consumirse ardiendo quien tiene `deja_producto` (el carbón). La telaraña no lo tiene: su botín es la seda helada.
const TABLA_QUEMADO: String = "seto_quemado"
const TABLA_SACUDIR: String = "tronco_golpe"
## tipo -> papeles de serie. `mojable` no está en ninguno: sin pedirlo, el agua no le hace nada a la leña sana (diario 100). Seto, tronco, telaraña,
## puerta y torre de madera comparten papeles: lo que cambia entre ellos son solo los números de COMBUSTIBLES.
const PAPELES_POR_TIPO: Dictionary = {
	"seto": [P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_SE_CONSUME, P_DEJA_PRODUCTO],
	"tronco": [P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_SE_CONSUME, P_DEJA_PRODUCTO],
	"telarana": [P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_HELABLE, P_SE_CONSUME],          # F1: además se hiela
	"arbol": [P_SACUDIBLE, P_CONGELABLE],                                                # F1: pieza `arbol` de Puzle3D; también vale `+sacudible` en cualquier otra
	"puerta_goblin": [P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_CONGELABLE, P_SE_CONSUME, P_DEJA_PRODUCTO],
	"torre_goblin": [P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_CONGELABLE, P_SE_CONSUME, P_DEJA_PRODUCTO],
	"fogata": [P_FUENTE_FUEGO, P_APAGA],
	"brasero": [P_FUENTE_FUEGO, P_APAGA],
	"totem": [P_ACTIVABLE, P_CONGELABLE],
	"surtidor": [P_RECIBE_AGUA, P_HACE_VAPOR],
	"cuenco": [P_RECIBE_AGUA, P_HACE_VAPOR],                                             # 7/11: pila de piedra con agua; sin papeles de fuego, así que el calor no lo quema
	"emisor_rayo": [P_CONDUCE],
	"puente": [],
	"placa": [],
}
## H6 (tercera parte): de QUÉ está hecha cada pieza (`Materia.MATERIALES`), para que la tabla de MEJORAS_POTENCIA §5 (`Materia.reaccion`) pueda decidir por material. Está DISPONIBLE
## (`material()`, `reaccion_material`) pero la lógica de arriba sigue siendo la de los papeles: solo la prueba (`prueba_materia_reactivos_2`) las compara. Los tipos de otros archivos
## (barril, cuerda, nexo, pulsador) figuran aquí para esa comparación; las hierbas, el cristal y el resto no existen aún como tipo.
const MATERIAL_POR_TIPO: Dictionary = Materia.Catalogo.POR_TIPO

## --- R2 (6/11/2026, docs/REACCIONES_ENTORNO_2026-11-06.md): relojes y dosis de los papeles `conduce`, `congelable` y del respaldo por material ---
const T_CONDUCE: float = 30.0              ## s que un objeto `conduce` mojado lleva la corriente (los mismos que el nexo: NexoRayo3D.T_MOJADO)
const CONGELADO_S: float = 6.0             ## s que el hielo deja congelado un `congelable`. 6 = lo que dura la helada del suelo en la práctica de un puzle: da tiempo a cruzar, no a quedarse
const ENREDADO_S: float = 8.0              ## s que la naturaleza traba lo activable y lo sacudible (más que el hielo: la enredadera no se rompe con calor suave, pero el fuego la libera)
const ESCARCHA_S: float = 6.0              ## s de escarcha del hielo sobre metal (no conduce ni se activa) o tela (la cuerda no cae aunque arda; ver Cuerda3D)
const CALIENTE_S: float = 3.0              ## s que el magma deja al rojo el metal: no se puede activar
## 21/12/2026 (R2 de Pablo, 17/12: «la tabla manda»): los tipos que responden lo que dice la tabla de su material (`Materia.reaccion`). Ver `_tabla_manda`.
const QUIMICA = preload("res://mundo/quimica_entorno_3d.gd")
const TABLA_MANDA: PackedStringArray = ["seto", "tronco"]
const ARDE_ASTILLADO_X: float = 0.5        ## la leña astillada por la tierra arde el doble de rápido (menos tiempo de llama y paso abierto antes)
const CHAMUSCA_K: float = 0.45             ## cuánto se ve quemado el tronco que chamusca un rayo (no llega a arder)
const COLOR_ASTILLA: Color = Color(1.0, 0.86, 0.66)
const DOSIS_CALOR_MOJADO: int = 2          ## calores seguidos que pide prender algo `mojable` MOJADO (el primero lo seca); seco prende al primero. El magma salta la dosis
## Vapor de un recipiente (`hace_vapor`): marca su casilla y las 8 de alrededor (radio 1) y sigue humeando. Una casilla de vapor vive `EstadosSuelo3D.VAPOR_S` (4 s) y cada marcado le renueva el reloj:
## con VAPOR_MARCADOS marcados, uno cada VAPOR_INTERVALO_S s, la nube dura (VAPOR_MARCADOS - 1) * VAPOR_INTERVALO_S + VAPOR_S = 7 s. El tope global (`MAX_CASILLAS_VIVAS["vapor"]` = 20) no se toca: son 9 casillas.
## Esta es la vía de SERIE (el surtidor y cualquier pieza con `+hace_vapor`). Cada tipo puede tener la suya en VAPOR_POR_TIPO, sin tocar estas tres.
const VAPOR_RADIO: int = 1
const VAPOR_MARCADOS: int = 3
const VAPOR_INTERVALO_S: float = 1.5
## Vapor del CUENCO (7/11, Pablo: «mucho vapor»): el MISMO radio (9 casillas: deja margen en el tope de 20 para el vapor de la jugadora) pero dura más, y la bocanada que se ve es más gorda.
##   · duración: (VAPOR_CUENCO_MARCADOS - 1) * VAPOR_CUENCO_INTERVALO_S + VAPOR_S = 4 * 1,25 + 4 = 9 s (el surtidor, 7).
##   · bocanada: `ArteEntorno3D.vapor_emisor` ya recibe escala (`esc`) y radio de emisión; la CANTIDAD de bocanadas no es parámetro suyo, así que se sube en el emisor que devuelve (`amount`).
const ARTE_ENTORNO = preload("res://presentacion/arte_entorno_3d.gd")     ## sin class_name: el vapor de la hoja vapor.png (`vapor_emisor`)
const VAPOR_CUENCO_MARCADOS: int = 5
const VAPOR_CUENCO_INTERVALO_S: float = 1.25
const VAPOR_CUENCO_ESCALA: float = 2.2          ## × la escala del Vfx3D (el vapor de siempre es 1)
const VAPOR_CUENCO_RADIO_EMISION: float = 0.7   ## u antes de la escala (el de siempre, 0,4)
const VAPOR_CUENCO_CANTIDAD: int = 24           ## bocanadas por marcado (el de siempre, 8)
## tipo -> [marcados, segundos entre marcados, escala de la bocanada, radio de emisión, bocanadas]. Lo que no está aquí usa la vía de serie (VAPOR_MARCADOS, VAPOR_INTERVALO_S y el `fx.vapor` de siempre).
const VAPOR_POR_TIPO: Dictionary = {
	"cuenco": [VAPOR_CUENCO_MARCADOS, VAPOR_CUENCO_INTERVALO_S, VAPOR_CUENCO_ESCALA, VAPOR_CUENCO_RADIO_EMISION, VAPOR_CUENCO_CANTIDAD],
}
const COLOR_HIELO: Color = Color(0.72, 0.9, 1.0)
const COLOR_ENREDO: Color = Color(0.55, 0.85, 0.45)
const COLOR_AL_ROJO: Color = Color(1.0, 0.55, 0.4)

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
## 21/10 (A1): `mojable` ya no es una variable suelta sino el papel `mojable`. Se mantiene como propiedad para no tocar a quien la pone
## (Puzle3D: `seto … mojable=si`): leer = ¿tiene el papel?; escribir = añadir `+mojable` / `-mojable` a `papeles`.
var mojable: bool:
	get:
		return tiene_papel(P_MOJABLE)
	set(v):
		_fijar_papel(P_MOJABLE, v)
var _mojado_s: float = 0.0           ## s que le quedan empapado (se cuenta con el delta del juego, no con el reloj de pared)
var _dosis_calor: int = 0            ## R2: calores recibidos estando mojado desde la última vez que se mojó (ver DOSIS_CALOR_MOJADO)
var _conduce_s: float = 0.0          ## R2 (`conduce`): s que le quedan mojado y conduciendo
var _congelado_s: float = 0.0        ## R2 (`congelable`): s que le quedan congelado
const CONGELADO_VFX_ALTO: float = 1.0      ## m: alto y radio del efecto de congelado (CongeladoToy) sobre un objeto; a ojo, no sale del tamaño de cada objeto
const CONGELADO_VFX_RADIO: float = 0.45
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


## Se llama una vez, con `visual` ya hijo (o sin él), antes de añadirlo al árbol.
func preparar(p_tipo: String, p_celda: Vector2i, p_elemento: String, p_fx: Vfx3D, p_visual: Node3D) -> void:
	tipo = p_tipo
	celda = p_celda
	elemento = p_elemento
	fx = p_fx
	visual = p_visual


## --- Papeles: consulta ---

## Retoques de ESTA pieza sobre los papeles de su tipo: `+nombre` añade, `-nombre` quita (sin signo = añade). Se aplican en orden, así que el
## último gana. Ej.: `["-inflamable"]` = seto que no prende · `["+mojable"]` = telaraña que se moja · `["+pesado"]` = pieza que aplasta placas.
## Un nombre que no está en PAPELES_VALIDOS se avisa y se ignora (una errata no debe pasar por buena en silencio).
@export var papeles: PackedStringArray = PackedStringArray():
	set(v):
		papeles = v
		_papeles_vale = false

var _papeles_ok: Dictionary = {}          ## papel -> true: los EFECTIVOS (tipo + retoques); se recalculan si cambia `papeles` o `tipo`
var _papeles_tipo: String = ""            ## el tipo para el que se calcularon (el Pipeline pone `tipo` en `preparar`, que va después del `new()`)
var _papeles_vale: bool = false


## ¿Tiene este papel? Es lo que el código pregunta en vez de «¿es de tal tipo?».
func tiene_papel(papel: String) -> bool:
	if not _papeles_vale or _papeles_tipo != tipo:
		_recalcular_papeles()
	if agotado and papel == P_INFLAMABLE:
		return false               # RF02: lo que ardió sin consumirse ya no es combustible (ni lo prenden ni se contagia)
	return _papeles_ok.has(papel)


## Los papeles efectivos, ordenados (para pruebas y para ver qué es una pieza).
func papeles_efectivos() -> PackedStringArray:
	if not _papeles_vale or _papeles_tipo != tipo:
		_recalcular_papeles()
	var res := PackedStringArray()
	for k in _papeles_ok.keys():
		res.append(String(k))
	res.sort()
	return res


## RF01 (plan de reactividad, 14/12): el INSPECTOR. Dice qué es esta pieza y por qué reacciona o no, sin tocarla:
##   tipo, tipo_conocido · serie (papeles del tipo) · retoques (los escritos en la pieza) · anadidos / quitados (efectivos frente a serie; incluye lo que
##   llega solo, como `se_consume` al ganar `+inflamable`) · desconocidos (retoques mal escritos, que se ignoran) · efectivos ·
##   material y material_origen: «catalogo» (MATERIAL_POR_TIPO) · «sin_material» (tipo conocido sin material: permitido, no tiene respaldo por material) ·
##   «tipo_desconocido» (el tipo no está en ninguna tabla: casi seguro una errata) · estado (lo que cambia la decisión ahora mismo).
## Con un hechizo añade `decision`: {reaccion, por}, donde `por` es quién decidió, en el orden de `reaccion_a`: «estado» (enredado, congelado, naturaleza,
## magma), «papeles», «material» (respaldo) o «nada». Es de solo lectura: llamarlo no cambia la pieza.
func inspeccion(rune_data: RuneData = null, hechizo: Hechizo = null) -> Dictionary:
	var serie := PackedStringArray()
	for p in (PAPELES_POR_TIPO.get(tipo, []) as Array):
		serie.append(String(p))
	serie.sort()
	var efectivos: PackedStringArray = papeles_efectivos()
	var anadidos := PackedStringArray()
	var quitados := PackedStringArray()
	for p in efectivos:
		if not serie.has(p):
			anadidos.append(p)
	for p in serie:
		if not efectivos.has(p):
			quitados.append(p)
	var desconocidos := PackedStringArray()
	for r in papeles:
		var ficha: String = r.strip_edges()
		var nombre: String = ficha.substr(1).strip_edges() if (ficha.begins_with("+") or ficha.begins_with("-")) else ficha
		if not PAPELES_VALIDOS.has(nombre):
			desconocidos.append(ficha)
	var conocido: bool = PAPELES_POR_TIPO.has(tipo) or MATERIAL_POR_TIPO.has(tipo)
	var mat: String = material()
	var res: Dictionary = {
		"tipo": tipo, "tipo_conocido": conocido, "serie": serie, "retoques": papeles.duplicate(), "anadidos": anadidos, "quitados": quitados,
		"desconocidos": desconocidos, "efectivos": efectivos, "material": mat,
		"material_origen": "catalogo" if mat != "" else ("sin_material" if conocido else "tipo_desconocido"),
		"estado": {"estado": String(EstadoObj.keys()[estado]).to_lower(), "mojado": esta_mojado(), "helada": helada, "agotado": agotado, "con_agua": _lleno_agua, "activo": activo},
	}
	var nombres_partes := PackedStringArray()                # RF04: las partes que cuentan AHORA (vacío = receptor único)
	for d in partes():
		nombres_partes.append(String((d as Dictionary).get("id", "")))
	res["partes"] = nombres_partes
	res["ultima_parte"] = ultima_parte
	if rune_data != null:
		var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
		var previa: Variant = _reaccion_previa(m)
		var reaccion: String = ""
		var por: String = "nada"
		if previa != null:
			reaccion = String(previa)
			por = "estado"
		else:
			reaccion = _reaccion_papeles(m)
			if reaccion != "":
				por = "papeles"
			else:
				reaccion = _respaldo_material(m)
				por = "material" if reaccion != "" else "nada"
		res["decision"] = {"elemento": String(m.get("elemento", "")), "reaccion": reaccion, "por": por}
	return res


## RF01: lo mismo en texto, para la consola y los laboratorios.
func inspeccion_texto(rune_data: RuneData = null, hechizo: Hechizo = null) -> String:
	var d: Dictionary = inspeccion(rune_data, hechizo)
	var origen: String = {"catalogo": "del catálogo", "sin_material": "sin material (permitido)", "tipo_desconocido": "TIPO DESCONOCIDO: ¿errata?"}[String(d["material_origen"])]
	var l: Array = ["«%s»" % tipo,
		"  de serie: %s" % (", ".join(d["serie"]) if not (d["serie"] as PackedStringArray).is_empty() else "ninguno"),
		"  retoques: %s" % (", ".join(d["retoques"]) if not (d["retoques"] as PackedStringArray).is_empty() else "ninguno")]
	if not (d["anadidos"] as PackedStringArray).is_empty():
		l.append("  gana: %s" % ", ".join(d["anadidos"]))
	if not (d["quitados"] as PackedStringArray).is_empty():
		l.append("  pierde: %s" % ", ".join(d["quitados"]))
	if not (d["desconocidos"] as PackedStringArray).is_empty():
		l.append("  MAL ESCRITOS (ignorados): %s" % ", ".join(d["desconocidos"]))
	l.append("  material: %s · %s" % [d["material"] if String(d["material"]) != "" else "—", origen])
	if not (d["partes"] as PackedStringArray).is_empty():
		l.append("  partes: %s%s" % [", ".join(d["partes"]), (" · último impacto en «%s»" % d["ultima_parte"]) if String(d["ultima_parte"]) != "" else ""])
	var e: Dictionary = d["estado"]
	var ahora: Array = [String(e["estado"])]
	for k in ["mojado", "helada", "agotado", "con_agua", "activo"]:
		if bool(e[k]):
			ahora.append(String(k).replace("_", " "))
	l.append("  ahora: %s" % ", ".join(ahora))
	if d.has("decision"):
		var dec: Dictionary = d["decision"]
		l.append("  con %s: %s · decide: %s" % [dec["elemento"] if String(dec["elemento"]) != "" else "ese hechizo", dec["reaccion"] if String(dec["reaccion"]) != "" else "nada", dec["por"]])
	return "\n".join(l)


func _recalcular_papeles() -> void:
	_papeles_ok.clear()
	_papeles_tipo = tipo
	_papeles_vale = true
	for p in (PAPELES_POR_TIPO.get(tipo, []) as Array):
		_papeles_ok[String(p)] = true
	var era_inflamable: bool = _papeles_ok.has(P_INFLAMABLE)
	var dicho_consumo: bool = false          # ¿la pieza dice algo de `se_consume`?
	for t in papeles:
		dicho_consumo = dicho_consumo or t.strip_edges().trim_prefix("+").trim_prefix("-").strip_edges() == P_SE_CONSUME
	_recalcular_retoques()
	# RF02: una pieza que GANA `+inflamable` (un tipo que no lo es de serie) se consume como siempre, salvo que diga `-se_consume`. Así los mapas de antes no cambian.
	if _papeles_ok.has(P_INFLAMABLE) and not era_inflamable and not dicho_consumo:
		_papeles_ok[P_SE_CONSUME] = true


func _recalcular_retoques() -> void:
	for t in papeles:
		var ficha: String = t.strip_edges()
		var signo: String = ficha.substr(0, 1)
		var nombre: String = ficha.substr(1).strip_edges() if (signo == "+" or signo == "-") else ficha
		if not PAPELES_VALIDOS.has(nombre):
			push_warning("Reactivo3D «%s»: papel desconocido «%s» (válidos: %s)" % [tipo, ficha, ", ".join(PAPELES_VALIDOS)])
			continue
		if signo == "-":
			_papeles_ok.erase(nombre)
		else:
			_papeles_ok[nombre] = true


## Deja `papel` puesto (`si`) o quitado en esta pieza: borra sus retoques anteriores y añade uno solo si hace falta (si ya es de serie, ninguno).
func _fijar_papel(papel: String, si: bool) -> void:
	var nuevos := PackedStringArray()
	for t in papeles:
		var f: String = t.strip_edges()
		if (f.substr(1).strip_edges() if (f.begins_with("+") or f.begins_with("-")) else f) != papel:
			nuevos.append(t)
	var de_serie: bool = (PAPELES_POR_TIPO.get(tipo, []) as Array).has(papel)
	if si != de_serie:
		nuevos.append(("+" if si else "-") + papel)
	papeles = nuevos            # pasa por el setter: invalida la caché


## Los números del combustible / de la fuente de ESTE objeto (sin fila propia: los de seto / fogata).
func _num_combustible() -> Array:
	return COMBUSTIBLES.get(tipo, COMBUSTIBLE_BASE) as Array


func _num_fuente() -> Array:
	if not datos_fuente.is_empty():
		return datos_fuente
	return FUENTES.get(tipo, FUENTE_BASE) as Array


## 24/10 (tercera tanda: el brasero de la Cueva, `brasero_cueva`). Cambia SOLO el modelo de un reactivo ya montado: el visual nuevo (hijo, con su transform de `PruebaTest2._pieza`) sustituye
## al viejo, se recogen otra vez sus materiales (para el tinte de apagado y el de arder) y, si el modelo es más bajo o más alto, `datos` = [alto de las llamas, escala, radio, alto del cuerpo]
## (como una fila de FUENTES) mueve la llama, la luz y la caja de acierto. Sigue siendo el mismo reactivo: papeles, luz, pulso de fuego, relés y flags no se tocan.
func cambiar_visual(nuevo: Node3D, datos: Array = []) -> void:
	if nuevo == null:
		return
	if visual != null and is_instance_valid(visual):
		if visual.get_parent() == self:
			remove_child(visual)
		preload("res://presentacion/soltar_materiales.gd").de(visual)
		visual.queue_free()
	_mats.clear()
	_sprites.clear()
	add_child(nuevo)
	move_child(nuevo, 0)
	visual = nuevo
	_recoger_materiales()
	if is_instance_valid(_feedback_materia):
		_feedback_materia.free()
		_feedback_materia = preload("res://presentacion/feedback_objeto_3d.gd").instalar(self,visual)
	if tiene_papel(P_INFLAMABLE): _montar_combustion()
	if datos.size() >= 4:
		datos_fuente = datos
		if _forma_cuerpo != null and _forma_cuerpo.shape is BoxShape3D:
			var caja: BoxShape3D = _forma_cuerpo.shape as BoxShape3D
			caja.size.y = float(datos[3])
			_forma_cuerpo.position.y = caja.size.y * 0.5
			_ajustar_cuerpo(caja, _forma_cuerpo)
		if is_lit and _luz != null and is_instance_valid(_luz):
			_luz.position.y = float(datos[0]) + 0.7
		if is_lit and is_instance_valid(_llama) and tiene_papel(P_FUENTE_FUEGO):
			_llama.boca_brasero = _boca_brasero()
			_llama.position.y = float(datos[0])
			_llama.definir(FuegoToy.Figura.PILAR, float(datos[2]), 1.15 * float(datos[1]), float(datos[2]))
	_pintar_tinte(0.0 if is_lit else 1.0)


func _ready() -> void:
	add_to_group(GRUPO_REACTIVO)
	if tipo == "brasero":
		add_to_group(GRUPO_BRASERO)          # 28/11: `busca` persigue braseros apagados (HechizoVivo._buscar)
	var reacciona: bool = tipo != "puente"
	collision_layer = Lanzador3D.CAPA_REACTIVO if reacciona else 0
	collision_mask = 0xFFFFF if tipo == "placa" else 0
	monitoring = tipo == "placa"
	monitorable = reacciona
	var alto: float = _alto_cuerpo()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(float(ANCHO_CUERPO.get(tipo, S * (0.7 if tipo == "placa" else 0.9))), alto, float(FONDO_CUERPO.get(tipo, S * (0.7 if tipo == "placa" else 0.9))))
	forma.shape = caja
	forma.position = Vector3(S * 0.5 if tipo == "puente" else 0.0, alto * 0.5, 0.0)
	_ajustar_cuerpo(caja, forma)
	if tipo == "emisor_rayo":          # el cristal: `tipo` del Reactivo es «emisor_rayo»; «roca_cristal» es el tipo del marcador, no este
		forma.position += Vector3(0.0, 0.0, 0.0)      # después de _ajustar_cuerpo, que recoloca la caja y se comería el desvío
	add_child(forma)
	_forma_cuerpo = forma                       # A2: `toca_punto` mide contra esta caja
	_recoger_materiales()
	if tipo == "seto":
		_montar_hojarasca()
	if tiene_papel(P_INFLAMABLE):
		_montar_combustion()
		add_to_group(GRUPO_ARDE)
	if tiene_papel(P_PESADO):
		add_to_group(GRUPO_PESO)            # lo que pesa lo detectan las placas (antes solo el bloque de tierra y el empujable)
	if tiene_papel(P_SACUDIBLE):
		add_to_group(GRUPO_SACUDIBLE)       # el golpe F (GolpeCuerpo) los busca por aquí
	set_process_unhandled_input(false)       # solo lo helado se coge con E: se enciende en `_helar`
	if tiene_papel(P_FUENTE_FUEGO):
		add_to_group(Pulso3D.GRUPO_PULSABLE)    # fase 3 del Pulso: un pulso de FUEGO que llega al brasero lo enciende (`on_pulso`)
		_montar_fuente()
		set_process_unhandled_input(true)       # F3: con E, una llama encendida es una hoguera (`hoguera_abierta`)
	match tipo:                              # el montaje visual sigue por tipo: depende del modelo, no de cómo reacciona
		"totem":
			_montar_totem()
		"puente":
			rotation.z = deg_to_rad(80.0)       # plegado: levantado contra la orilla
		"placa":
			_pintar_emision(Color(0.5, 0.9, 0.6), 0.0)
			if visual != null:
				visual.position.y += ALZA_PLACA      # 13/12: el centro rehundido del modelo quedaba bajo la hierba y la placa se veía como un aro hueco
				_y_placa = visual.position.y
		"emisor_rayo":
			_montar_emisor()
		"surtidor":
			_montar_surtidor()
		"cuenco":
			_montar_cuenco()
	if visual != null:
		_feedback_materia = preload("res://presentacion/feedback_objeto_3d.gd").instalar(self,visual)
	set_process(false)
	set_physics_process(tipo == "placa")


func _alto_cuerpo() -> float:
	if not datos_fuente.is_empty() and FUENTES.has(tipo):
		return float(datos_fuente[3])
	if COMBUSTIBLES.has(tipo):
		return float((COMBUSTIBLES[tipo] as Array)[3])
	if FUENTES.has(tipo):
		return float((FUENTES[tipo] as Array)[3])
	match tipo:
		"totem":
			return ALTO_TOTEM
		"placa":
			return 0.3
		"puente":
			return 0.3
		"emisor_rayo":
			return 1.4
		"surtidor":
			return 2.0       # la tinaja mide 1,5 y su boca sube al inclinarse
		"cuenco":
			return 0.8       # el borde del cuenco queda a ~0,53 u; un poco más para que un tiro a la altura de la mano también lo acierte
	return 1.0


## 11/10 (Pablo): las cajas de acierto eran demasiado grandes (0,9 casillas para todo) y la de la telaraña no coincidía con la red.
## Ahora el cuerpo se ajusta a lo que se VE: el tamaño de la caja de los tipos de TIPOS_CUERPO_AJUSTADO es el de su visual (más
## MARGEN_CUERPO), sin pasar de lo que tenía ni bajar de MIN_CUERPO. La telaraña, además, usa el alto y el sitio exactos de la red.
## 20/10 (Pablo: «que las colisiones sean cercanas al modelo real y no a la cuadrícula»): ahora se ajustan TODOS los tipos salvo estos. La caja solo se
## ENCOGE (nunca pasa de lo que tenía): antes un barril de 0,8 u o una seta tenían una caja de acierto de 0,9 casillas (2,07 u).
##   · «placa»: la caja es el área que PISA el jugador (no el modelo, que es una lámina) · «puente»: va plegado y girado ·
##   · «surtidor»: su ANCHO_CUERPO/FONDO_CUERPO está medido a mano para que envuelva la tinaja aunque se incline.
const TIPOS_SIN_AJUSTE: Array = ["placa", "puente", "surtidor"]
const MARGEN_CUERPO: float = 0.1         ## cuánto sobresale el cuerpo de lo que se ve (u): que acertar no pida puntería de píxel
const MIN_CUERPO: float = 0.8            ## lado mínimo de la caja (u)
const PUNTO_BAJO_TECHO: float = 0.05     ## cuánto por debajo de lo más alto del visual queda el punto de activación (u)
const TIPOS_PUNTO_ALTO: Array = ["totem", "fogata", "brasero", "emisor_rayo"]


func _ajustar_cuerpo(caja: BoxShape3D, forma: CollisionShape3D) -> void:
	if TIPOS_SIN_AJUSTE.has(tipo):
		return
	var ab: AABB = _aabb_visual()
	if ab.size.x < 0.05 or ab.size.z < 0.05:
		return          # sin malla que medir (sprites…): se queda la caja de siempre
	var c: Vector3 = ab.get_center()
	if tipo == "telarana":
		# la red es una lámina: la caja la envuelve entera (alto y sitio exactos, sin el tope de una casilla)
		caja.size = Vector3(maxf(ab.size.x + MARGEN_CUERPO, MIN_CUERPO), ab.size.y + MARGEN_CUERPO, maxf(ab.size.z + MARGEN_CUERPO, MIN_CUERPO))
		forma.position = c
		return
	caja.size.x = clampf(ab.size.x + MARGEN_CUERPO, MIN_CUERPO, caja.size.x)
	caja.size.z = clampf(ab.size.z + MARGEN_CUERPO, MIN_CUERPO, caja.size.z)
	forma.position.x = c.x
	forma.position.z = c.z
	if TIPOS_PUNTO_ALTO.has(tipo):
		# La columna llega hasta el punto de activación (12/10): un disparo a cualquier altura por debajo lo acierta.
		caja.size.y = maxf(caja.size.y, ab.end.y + MARGEN_CUERPO * 0.5)
		forma.position.y = caja.size.y * 0.5


## Caja (en el espacio local del reactivo) de las mallas visibles del visual.
func _aabb_visual() -> AABB:
	var res := AABB()
	if visual == null:
		return res
	var hay: bool = false
	var pila: Array = [[visual, visual.transform]]
	while not pila.is_empty():
		var par: Array = pila.pop_back()
		var n: Node3D = par[0]
		var t: Transform3D = par[1]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var m: Mesh = (n as MeshInstance3D).mesh
			var ab: AABB = t * (m.get_meta("aabb_parte") as AABB if m.has_meta("aabb_parte") else m.get_aabb())
			res = ab if not hay else res.merge(ab)
			hay = true
		for h in n.get_children():
			if h is Node3D and (h as Node3D).visible:
				pila.append([h, t * (h as Node3D).transform])
	return res


## --- Contrato con los hechizos (Lanzador3D) ---

## 12/10 (Pablo): PUNTO DE ACTIVACIÓN, en coordenadas del mundo: donde el hechizo «toca» este objeto y la acción se dispara. Antorcha/brasero,
## fogata, tótem y cristal: la parte de arriba (el cuenco, la piedra); la tinaja: la boca; el resto: el centro del cuerpo. El Lanzador lo usa
## para colocar el impacto y la chispa. (La caja de acierto es una columna que llega hasta él: acierta cualquier disparo por debajo.)
func punto_activacion() -> Vector3:
	match tipo:
		"surtidor":
			if _pivote != null and is_instance_valid(_pivote):
				return _pivote.to_global(BOCA_CENTRO - PIVOTE_TINAJA)
		"totem", "fogata", "brasero", "emisor_rayo":
			var ab: AABB = _aabb_visual()
			if ab.size.y > 0.05:
				return to_global(Vector3(ab.get_center().x, ab.end.y - PUNTO_BAJO_TECHO, ab.get_center().z))
		"seto", "tronco", "telarana":
			# 13/10 (P2): la caja de acierto de estos se ajusta a lo que SE VE (centro del visual), así que la mano los toca ahí; antes el
			# punto era la mitad del alto «de diseño» (p. ej. 1,0 en la telaraña) y no coincidía con la red.
			var av: AABB = _aabb_visual()
			if av.size.y > 0.05:
				return to_global(av.get_center())
	return to_global(Vector3(0.0, _alto_cuerpo() * 0.5, 0.0))

## 28/10 · A2 (previsión): QUÉ le haría este hechizo a esta pieza AHORA, sin tocarla: «prende», «apaga» (el agua o el frío a lo que arde, o a un fuego de mapa encendido), «moja» (el agua a la
## leña mojable), «aviva» (el viento lleva la llama de lo que arde), «enciende» (calor a un brasero o fogata apagados), «activa» (un tótem con su elemento), «brota» (el agua a un surtidor), «vaporiza» (calor a un recipiente lleno: `hace_vapor`) o
## «» (nada: o no le toca, o no puede, como prender lo que ya está mojado o ardiendo). `on_spell_hit` APLICA lo que dice esto; la previsión del indicador lo enseña.
func reaccion_a(rune_data: RuneData, hechizo: Hechizo = null) -> String:
	if rune_data == null:
		return ""
	# H6: decide por PROPIEDADES (Materia): las del Hechizo si viene, si no las del RuneData (sus números y, de respaldo, sus etiquetas)
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	var previa: Variant = _reaccion_previa(m)
	if previa != null:
		return String(previa)
	var tabla: Variant = _tabla_manda(m)
	if tabla != null:
		return String(tabla)
	var r: String = _reaccion_papeles(m)
	return r if r != "" else _respaldo_material(m)


## R2: lo que MANDA sobre los papeles. null = no decide nada, que siga la tabla de papeles; "" = decidido: no pasa nada.
##  · enredado: solo el calor (fuego, magma) lo libera · congelado: solo el calor lo descongela. Nada más lo toca mientras dura.
##  · naturaleza sobre lo activable o sacudible: lo ENREDA. Va antes que los papeles porque la naturaleza lleva humedad y, sin esto, el tótem de agua se activaría con ella.
##  · magma sobre algo inflamable sano: prende aunque esté mojado (calor fuerte: salta la dosis). `on_spell_hit` quita la humedad antes.
func _reaccion_previa(m: Dictionary) -> Variant:
	var calor: bool = Materia.calienta(m)
	if _enredado_s > 0.0:
		return "libera" if calor else ""
	if _congelado_s > 0.0:
		return "derrite" if calor else ""
	var elem: String = String(m.get("elemento", ""))
	if elem == "naturaleza" and (tiene_papel(P_ACTIVABLE) or tiene_papel(P_SACUDIBLE)):
		if activo or estado == EstadoObj.CONSUMIDO:
			return ""
		return "enreda" if _material_dice(m) == "enreda" else null
	if elem == "magma" and tiene_papel(P_INFLAMABLE) and estado == EstadoObj.SANO and not helada:
		return "prende"
	return null


## 21/12/2026 · R2, decisión de Pablo del 17/12: en el seto y el tronco SANOS manda la tabla de su material, no los papeles. null = la tabla no cambia nada aquí y
## siguen los papeles (prender, secar, la leña `mojable` de los puzles, que ya hacía lo mismo). Lo que arde también sigue en los papeles: coincide con la tabla.
##   seto: agua → crece (se moja y reverdece) · hielo → congela · viento → agita · rayo → nada      tronco: agua → moja · hielo → escarcha · tierra → astilla · rayo → chamusca
func _tabla_manda(m: Dictionary) -> Variant:
	if not TABLA_MANDA.has(tipo) or estado != EstadoObj.SANO or helada or not tiene_papel(P_INFLAMABLE) or not QUIMICA.vale("tabla_manda"):
		return null
	if _escarcha_s > 0.0 and Materia.calienta(m):
		return "derrite"
	var r: String = _material_dice(m)
	match r:
		"crece", "moja":
			return null if tiene_papel(P_MOJABLE) else r
		"astilla":
			return "" if astillado else r
		"congela", "escarcha", "agita", "chamusca":
			return r
		"":
			return "" if Materia.conduce(m) else null
	return null


## Lo que `Materia.reaccion` dice de este objeto para `m`, con su estado actual.
func _material_dice(m: Dictionary) -> String:
	return Materia.reaccion(m, material(), {"mojado": esta_mojado(), "ardiendo": estado == EstadoObj.ARDIENDO, "helado": helada})


## R2: respaldo por MATERIAL cuando los papeles no dicen nada: el hielo sobre metal o tela deja ESCARCHA, y el magma sobre metal lo pone al rojo (`calienta`).
## Solo se aceptan esos dos resultados de `Materia.reaccion`: el resto de su tabla ya lo deciden los papeles (y aquí duplicarlo cambiaría juegos ya probados).
func _respaldo_material(m: Dictionary) -> String:
	var mat: String = material()
	if mat == "":
		return ""
	var r: String = _material_dice(m)
	if mat == "metal" and Materia.enfria(m) and r == "":
		return "escarcha"           # la tabla de metal no tiene fila de frío (prueba_materia_propiedades la fija en ""): la escarcha se decide aquí
	if r == "rigida" and mat == "tela":
		return "escarcha"
	if r == "calienta" and mat == "metal" and String(m.get("elemento", "")) == "magma" and tiene_papel(P_ACTIVABLE) and _caliente_s <= 0.0:
		return "calienta"
	return ""


func _reaccion_papeles(m: Dictionary) -> String:
	var calor: bool = Materia.calienta(m)
	var rayo: bool = Materia.conduce(m)
	var frio: bool = Materia.enfria(m)
	var agua: bool = Materia.riega(m)
	var humedo: bool = Materia.moja(m) or frio
	if tiene_papel(P_INFLAMABLE):
		if tiene_papel(P_HELABLE) and frio and estado == EstadoObj.SANO and not helada:
			return "hiela"                                  # F1: la telaraña sana + hielo → se hiela (antes el frío no le hacía nada si no ardía)
		if calor and esta_mojado() and estado == EstadoObj.SANO and not helada and _dosis_calor + 1 < DOSIS_CALOR_MOJADO:
			return "seca"                                   # R2: mojado, el primer calor solo lo seca (dosis); el siguiente ya prende
		if calor or rayo:
			return "prende" if can_burn() else ""
		if humedo and estado == EstadoObj.ARDIENDO and tiene_papel(P_APAGA):
			return "apaga"
		if frio and tiene_papel(P_CONGELABLE) and estado == EstadoObj.SANO and not helada:
			return "congela"                                # R2: puerta o torre goblin sanas + hielo
		if tiene_papel(P_MOJABLE) and agua and estado == EstadoObj.SANO:
			return "moja"
		if Materia.sopla(m) and estado == EstadoObj.ARDIENDO and tiene_papel(P_PROPAGA_LLAMA):
			return "aviva"
		return ""
	if tiene_papel(P_FUENTE_FUEGO):
		if calor and not is_lit:
			return "enciende"
		if humedo and is_lit and tiene_papel(P_APAGA):
			return "apaga"
		return ""
	if frio and tiene_papel(P_CONGELABLE) and not activo:
		return "congela"                                    # R2: tótem o árbol (lo que no arde) + hielo
	if tiene_papel(P_ACTIVABLE):
		return "activa" if (not activo and not _trabado() and _le_toca(m)) else ""
	if tiene_papel(P_HACE_VAPOR) and calor and _lleno_agua:
		return "vaporiza"                                   # recipiente CON agua + calor; vacío no hace nada (se nota que hay que llenarlo)
	if tiene_papel(P_RECIBE_AGUA):
		return "brota" if agua else ""
	if tiene_papel(P_CONDUCE):
		if agua:
			return "moja"                                   # R2: mojado conduce T_CONDUCE s (volver a mojarlo los renueva)
		if calor and _conduce_s > 0.0:
			return "seca"
	return ""


## R2: ¿algo le impide activarse o sacudirse? (congelado, enredado, al rojo o con escarcha). Los que se mueven por empuje también deben mirarlo.
func _trabado() -> bool:
	return _congelado_s > 0.0 or _enredado_s > 0.0 or _caliente_s > 0.0 or _escarcha_s > 0.0


func esta_congelado() -> bool:
	return _congelado_s > 0.0


func esta_enredado() -> bool:
	return _enredado_s > 0.0


func conduce_ahora() -> bool:
	return _conduciendo


func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if _es_tinaja and vuelca and rune_data != null and Materia.golpea(Materia.de(hechizo if hechizo != null else rune_data)):
		volcar_hacia(direccion)
		return
	if rune_data != null and (_congelado_s>0.0 or _escarcha_s>0.0) and Materia.golpea(Materia.de(hechizo if hechizo != null else rune_data)) and get_parent() is Node3D:
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*0.5,"escarcha",Color(0.6,0.82,0.95),6)
	match _reaccion_por_parte(rune_data, hechizo):
		"hiela":
			_helar()
		"congela":
			_poner_congelado(true)
		"derrite":
			_escarcha_s = 0.0
			_poner_congelado(false)
		"enreda":
			_poner_enredado(true)
		"libera":
			_poner_enredado(false)
		"escarcha":
			_escarcha_s = ESCARCHA_S
			_tinte_estado()
			_actualizar_conductor()
			set_process(true)
		"calienta":
			_caliente_s = CALIENTE_S
			_tinte_estado()
			set_process(true)
		"seca":
			if tiene_papel(P_INFLAMABLE):
				_secar_lena()
				_dosis_calor += 1
			else:
				_conduce_s = 0.0
				_actualizar_conductor()
		"prende":
			if esta_mojado() and String(Materia.de(hechizo if hechizo != null else rune_data).get("elemento", "")) == "magma":
				_secar_lena()                                    # R2: el magma es calor fuerte: se salta la dosis y quita la humedad en el mismo golpe
			_escarcha_s = 0.0                                    # 21/12: con escarcha no se prende por contagio, pero este golpe la ha fundido (tela, magma)
			ignite(Lanzador3D.ultimo_impacto)
		"apaga":
			if tiene_papel(P_INFLAMABLE):
				_apagar()
			else:
				_apagar_fuente()
		"moja":
			if tiene_papel(P_CONDUCE):
				_conduce_s = T_CONDUCE
				_actualizar_conductor()
				set_process(true)
				return
			_mojar_lena()
		"crece":
			_mojar_lena()
			_reverdecer()
		"agita":
			_feedback_visual("hoja", Color(0.45, 0.62, 0.28), 6)
		"astilla":
			astillado = true
			_tinte_estado()
			_feedback_visual("astilla", Color(0.72, 0.52, 0.32), 10)
		"chamusca":
			_k = maxf(_k, _quemado_v)
			_animar_k(maxf(_k, CHAMUSCA_K))
			_feedback_visual("astilla", Color(0.16, 0.12, 0.10), 6)
		"aviva":
			_contagiar(CONTAGIO_VIENTO, direccion)
		"enciende":
			if not solo_mecha:
				_encender(true)
		"activa":
			_activar_totem()
		"brota":
			brotar()
		"vaporiza":
			_vaporizar()


## RF04: las partes de esta pieza: las de su tipo si tiene el papel `por_partes`; si no, ninguna (receptor único, como siempre).
func partes() -> Array:
	return (PARTES_POR_TIPO.get(tipo, []) as Array) if tiene_papel(P_POR_PARTES) else []


## RF04: la reacción de `reaccion_a` pasada por la parte tocada. Sin partes devuelve lo mismo. Con partes: un segundo aviso del mismo impacto se descarta (""),
## y el punto del impacto (`Lanzador3D.ultimo_impacto`, con `radio_impacto` si es un área) elige UNA parte, la de más prioridad, que puede cambiar la reacción.
func _reaccion_por_parte(rune_data: RuneData, hechizo: Hechizo = null) -> String:
	var r: String = reaccion_a(rune_data, hechizo)
	var defs: Array = partes()
	if defs.is_empty():
		return r
	if not PartesReactivo.consumir(self, PartesReactivo.clave_de(hechizo)):
		impactos_descartados += 1
		return ""
	ultima_parte = ""
	var p: Vector3 = Lanzador3D.ultimo_impacto
	if not p.is_finite():
		return r                                        # impacto sin punto conocido (una regla del mapa, un contagio): lo de siempre
	ultima_parte = PartesReactivo.resolver(defs, to_local(p) if is_inside_tree() else p - position, radio_impacto)
	if ultima_parte == "":
		return r
	impactos_por_parte[ultima_parte] = int(impactos_por_parte.get(ultima_parte, 0)) + 1
	return PartesReactivo.reaccion_en(defs, ultima_parte, r)


## H6: el material de esta pieza ("" si el catálogo no le da uno).
func material() -> String:
	return String(MATERIAL_POR_TIPO.get(tipo, ""))


## H6: lo que la tabla por MATERIAL (`Materia.reaccion`) haría con `m` (= `Materia.de(…)`) en el estado de esta pieza. NADA lo llama aún salvo la prueba: la decisión real sigue en `reaccion_a`.
func reaccion_material(m: Dictionary) -> String:
	return Materia.reaccion(m, material(), {"mojado": esta_mojado(), "ardiendo": estado == EstadoObj.ARDIENDO, "helado": helada})


## ¿Cambiaría algo este hechizo aquí? Si no, lo atraviesa.
func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if _es_tinaja and vuelca and Materia.golpea(m):
		return not usado and not _llenando and _giraria(_direccion)             # la tierra la gira mientras aún no vierte, si el golpe va hacia otro lado con cauce
	var previa: Variant = _reaccion_previa(m)           # R2: enredado, congelado, naturaleza, magma (lo mismo que decide `reaccion_a`)
	if previa != null:
		return String(previa) != ""
	var tabla: Variant = _tabla_manda(m)
	if tabla != null:
		return not String(tabla) in ["", "agita"]       # el viento mece el seto y sigue: `on_spell_hit` lo sacude, pero no lo para
	if _spell_reacts_papeles(m):
		return true
	return _respaldo_material(m) != ""


func _spell_reacts_papeles(m: Dictionary) -> bool:
	var calor: bool = Materia.calienta(m)
	var rayo: bool = Materia.conduce(m)
	var frio: bool = Materia.enfria(m)
	var agua: bool = Materia.riega(m)
	var humedo: bool = Materia.moja(m) or frio
	if tiene_papel(P_INFLAMABLE):
		if tiene_papel(P_HELABLE) and frio and estado == EstadoObj.SANO and not helada:
			return true
		if frio and tiene_papel(P_CONGELABLE) and estado == EstadoObj.SANO and not helada:
			return true
		if calor or rayo:
			return estado == EstadoObj.SANO and not helada
		if tiene_papel(P_MOJABLE) and agua and estado == EstadoObj.SANO:
			return not esta_mojado()
		var apaga: bool = humedo and tiene_papel(P_APAGA)
		var lleva: bool = Materia.sopla(m) and tiene_papel(P_PROPAGA_LLAMA)
		return (apaga or lleva) and estado == EstadoObj.ARDIENDO
	if tiene_papel(P_FUENTE_FUEGO):
		if calor:
			return not is_lit
		return humedo and is_lit and tiene_papel(P_APAGA)
	if frio and tiene_papel(P_CONGELABLE) and not activo:
		return true
	if tiene_papel(P_ACTIVABLE):
		return not activo and not _trabado() and _le_toca(m)
	if tiene_papel(P_HACE_VAPOR) and calor and _lleno_agua:
		return true
	if tiene_papel(P_RECIBE_AGUA):
		return agua
	if tiene_papel(P_CONDUCE):
		return agua or (calor and _conduce_s > 0.0)
	return false


## FASE 3 DEL PULSO (PLAN_PULSO_RESONANTE §4: «un brasero ya es un receptor de fuego»): el frente de un pulso de FUEGO que toca una fuente de fuego (brasero, fogata) la enciende, como si
## le hubiera dado un hechizo de fuego. Con otro elemento (o sin él) no hace nada. Devuelve true si la encendió.
func on_pulso(pulso: Pulso3D) -> bool:
	if pulso == null or pulso.elemento != "fuego" or not tiene_papel(P_FUENTE_FUEGO) or is_lit or solo_mecha:
		return false
	_encender(true)
	return true


## Lo que el viento puede llevarse: una llama si arde.
func carried_element() -> RuneData:
	return _runa_fuego() if is_lit else null


## Niveles de alto que ocupa (0 = a ras): lo que choca con un proyectil normal tiene 1.
func nivel_altura() -> int:
	return 0 if (tipo == "fogata" or tipo == "puente" or tipo == "placa") else 1


static func _runa_fuego() -> RuneData:
	var r := RuneData.new()
	r.display_name = "Fuego"
	var t: Array[String] = ["fuego", "calor"]
	r.tags = t
	return r


## ¿Es de lo que pide el tótem? `m` = `Materia.de(…)` del hechizo: calor (fuego), humedad sin frío (agua) o corriente (rayo).
func _le_toca(m: Dictionary) -> bool:
	match elemento:
		"fuego":
			return Materia.calienta(m)
		"agua":
			return Materia.riega(m)
	return Materia.conduce(m)


## --- F1 (PLAN_BASE_DATOS §3.2): reaccionar da algo ---

## Suelta `lista` ([{que, n}]) en la casilla de esta pieza (cuelga del mismo padre que ella, que no se libera al consumirse). La anota en `soltado`.
func _soltar(lista: Array) -> void:
	soltado = lista
	if lista.is_empty():
		return
	var padre: Node3D = get_parent() as Node3D
	if padre == null:
		return
	Botin.soltar(padre, Terreno3D.centro_de(celda, Terreno3D.y_pies(celda)), lista)


## `sacudible`: el golpe F (o el atajo de las pruebas) sacude la pieza. Suelta la tabla `tronco_golpe` y devuelve la lista; [] si no es sacudible o aún no pasaron T_SACUDIR s desde la
## última vez (se sacude igual, pero no cae nada). `ahora` = reloj de juego en s (por defecto el del motor; las pruebas lo pasan).
func sacudir(ahora: float = -1.0) -> Array:
	if not tiene_papel(P_SACUDIBLE) or estado == EstadoObj.CONSUMIDO or _trabado():
		return []                                           # R2: congelado, enredado o con escarcha no se sacude
	var t: float = ahora if ahora >= 0.0 else Time.get_ticks_msec() / 1000.0
	if visual != null and is_instance_valid(visual) and is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_property(visual, "rotation:z", 0.05, 0.06)
		tw.tween_property(visual, "rotation:z", -0.05, 0.1)
		tw.tween_property(visual, "rotation:z", 0.0, 0.08)
	var fila: Dictionary = Botin.fila_reactivo("arbol", "golpe")           # lo que da y cada cuánto: reactivos_mapa.tsv (si no está, los valores de siempre)
	var espera: float = float(fila.get("cada_s", 0)) if float(fila.get("cada_s", 0)) > 0.0 else T_SACUDIR
	if t - _ultima_sacudida < espera:
		soltado = []
		return []
	_ultima_sacudida = t
	sacudidas += 1
	var texto: String = String(fila.get("botin", ""))
	var lista: Array = Botin.desde_texto(texto) if texto != "" else Botin.tirar(TABLA_SACUDIR)
	_soltar(lista)
	return lista


## `helable`: el hielo hiela la pieza (la telaraña): deja de bloquear su casilla, se tiñe de azul claro, ya no arde y se coge con E.
func _helar() -> void:
	if helada or estado != EstadoObj.SANO:
		return
	helada = true
	Terreno3D.liberar_celda(celda)
	_pintar_tinte(1.0, Color(0.72, 0.9, 1.0))
	_reaccionar(Mundo3D.R_CONGELADO)
	set_process_unhandled_input(true)


## Lo helado se coge con E si la jugadora está cerca (ALCANCE_RECOGER u).
func _unhandled_input(ev: InputEvent) -> void:
	if tiene_papel(P_FUENTE_FUEGO):
		if is_lit and ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo and (ev as InputEventKey).is_action("interactuar") and _jugadora_junto(ALCANCE_HOGUERA):
			hoguera_abierta.emit(celda)
			get_viewport().set_input_as_handled()
		return
	if not helada or cogida or not (ev is InputEventKey):
		return
	var k: InputEventKey = ev as InputEventKey
	if not k.pressed or k.echo or not k.is_action("interactuar"):
		return
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	var j: Node3D = lanz.get("jugador") as Node3D if lanz != null else null
	if j == null:
		return
	var d: Vector3 = j.global_position - global_position
	d.y = 0.0
	if d.length() > ALCANCE_RECOGER + Terreno3D.casilla * 0.3:
		return
	if recoger_helado():
		get_viewport().set_input_as_handled()


## ¿Está la jugadora a menos de `alcance` u (en el suelo) de esta pieza? Se la busca como el resto del archivo: por el lanzador.
func _jugadora_junto(alcance: float) -> bool:
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	var j: Node3D = lanz.get("jugador") as Node3D if lanz != null else null
	if j == null:
		return false
	var d: Vector3 = j.global_position - global_position
	d.y = 0.0
	return d.length() <= alcance


## Coge lo que da lo helado (`reactivos_mapa.tsv`: telaraña + hielo → `seda:1`) y la pieza desaparece. false si no está helada, ya se cogió o la bolsa está llena.
func recoger_helado() -> bool:
	if not helada or cogida:
		return false
	var fila: Dictionary = Botin.fila_reactivo(tipo, "hielo")
	var lista: Array = Botin.desde_texto(botin_helado if botin_helado != "" else String(fila.get("botin", "")))
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
	var metido: Array = []
	for it in lista:
		var pide: int = int((it as Dictionary)["n"])
		var entra: int = Estado.i().agregar(String((it as Dictionary)["que"]), pide)
		if entra < pide:
			# RF05 (14/12): o entra TODO el lote o no entra nada. Antes, con dos productos y sitio para uno, el primero se quedaba en la bolsa y la pieza seguía
			# sin coger: al reintentar se duplicaba. Se devuelve lo ya metido y la pieza espera entera.
			if entra > 0:
				Estado.i().quitar(String((it as Dictionary)["que"]), entra)
			for m in metido:
				Estado.i().quitar(String((m as Dictionary)["que"]), int((m as Dictionary)["n"]))
			if lanz != null and lanz.has_method("avisar"):
				lanz.call("avisar", "Mochila llena")
			return false
		AvisoObjeto.mostrar(lanz, String((it as Dictionary)["que"]), entra)
		metido.append({"que": String((it as Dictionary)["que"]), "n": entra})
	cogida = true
	soltado = metido
	collision_layer = 0
	set_process_unhandled_input(false)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.0, 0.05, 1.0), 0.25)
	tw.tween_callback(queue_free)
	return true


## --- 21/12 · EL HAZ SOSTENIDO CALIENTA (docs/PLAN_INTERACCIONES_POR_FORMA_2026-12-21.md) ---
## Lo llama `Lanzador3D._calentar_tocados` mientras se SOSTIENE el haz de fuego sobre la pieza. No abre nada que una flecha no abra: acelera o aviva lo que el fuego ya hacía.
##  · brasero o fogata encendidos: T_AVIVA s de calor los AVIVAN (más llama y más luz durante AVIVADO_S). Solo alumbra: no enciende a los vecinos.
##  · leña mojada: cada T_SECA s la seca y luego la prende. Con una flecha hay que volver a lanzar.
##  · leña ardiendo: se consume antes, como mucho en la mitad de tiempo. La que rebrota en familia no se acelera (su puzle va por tiempos).
const T_AVIVA: float = 0.8
const AVIVADO_S: float = 20.0
const AVIVADO_LUZ: float = 1.7
const AVIVADO_LLAMA: float = 1.35
const T_SECA: float = 0.5
const CALOR_LENA: float = 1.5
var avivado: bool = false
var _calor_haz: float = 0.0
var _calor_extra: float = 0.0            ## s que el calor le ha quitado ya a la leña que arde
var _tw_aviva: Tween = null
var _rango_luz: float = 0.0

func calentar(segundos: float, elemento_haz: String) -> void:
	if elemento_haz != "fuego":
		return
	if tiene_papel(P_FUENTE_FUEGO):
		if not is_lit or avivado:
			return
		_calor_haz += segundos
		if _calor_haz >= T_AVIVA:
			_calor_haz = 0.0
			_avivar()
	elif tiene_papel(P_INFLAMABLE):
		if estado == EstadoObj.ARDIENDO and rebrote_familia.is_empty():
			var extra: float = minf(segundos * CALOR_LENA, t_arder() * 0.5 - _calor_extra)
			if extra > 0.0:
				_calor_extra += extra
				_t += extra
		elif estado == EstadoObj.SANO:
			_calor_haz += segundos
			if _calor_haz < T_SECA:
				return
			_calor_haz = 0.0
			if esta_mojado():
				_secar_lena()
			elif can_burn():
				ignite()


func _avivar() -> void:
	if avivado or not is_lit or _luz == null or not is_instance_valid(_luz):
		return
	avivado = true
	_rango_luz = _luz.omni_range
	_luz.light_energy = 1.1 * mult_luz * AVIVADO_LUZ       # LuzTitila3D la toma como base nueva
	_luz.omni_range = _rango_luz * AVIVADO_LUZ
	if _llama != null and is_instance_valid(_llama):
		create_tween().tween_property(_llama, "scale", Vector3.ONE * AVIVADO_LLAMA, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play(self, "fuego")
	PlayLog.event("variante_forma", {"objeto": tipo, "gesto": "haz", "efecto": "aviva"})
	_tw_aviva = create_tween()
	_tw_aviva.tween_interval(AVIVADO_S)
	_tw_aviva.tween_callback(_fin_avivado)


func _fin_avivado() -> void:
	if _tw_aviva != null and _tw_aviva.is_valid():
		_tw_aviva.kill()
	_tw_aviva = null
	if not avivado:
		return
	avivado = false
	if _luz != null and is_instance_valid(_luz):
		_luz.light_energy = 1.1 * mult_luz
		_luz.omni_range = _rango_luz
	if _llama != null and is_instance_valid(_llama):
		create_tween().tween_property(_llama, "scale", Vector3.ONE, 0.6)


## --- Objetos que arden ---

func can_burn() -> bool:
	return tiene_papel(P_INFLAMABLE) and estado == EstadoObj.SANO and not esta_mojado() and not helada and _congelado_s <= 0.0 and _escarcha_s <= 0.0


## Segundos que tarda ESTA pieza en consumirse (la fila de su tipo; astillada, la mitad).
func t_arder() -> float:
	return float(_num_combustible()[0]) * (ARDE_ASTILLADO_X if astillado else 1.0)


## El agua empapa la leña sana: no prende durante T_MOJADO s.
func _mojar_lena() -> void:
	_dosis_calor = 0
	if _mojado_s <= 0.0:
		_reaccionar(Mundo3D.R_MOJADO)                  # solo si estaba seco: regar lo ya mojado solo alarga el tiempo, no es un cambio
	_mojado_s = T_MOJADO
	PiezaFuego3D.mojado(visual, true)       # capa húmeda del Pipeline (diario 109); se quita al secarse, en `_process`
	set_process(true)


## 21/12 (tabla de lo vegetal: «crece»): el seto regado reverdece. Si se había apagado a medio quemar, pierde lo chamuscado y vuelve a tener toda su leña.
func _reverdecer() -> void:
	if _clave_carbonizacion() != "":
		Flags.i().quitar(_clave_carbonizacion())
	if _combustion != null and _combustion.progreso > 0.0:
		_combustion.reiniciar()
	_k = maxf(_k, _quemado_v)
	if _k > 0.0:
		_animar_k(0.0)
	_feedback_visual("hoja", Color(0.38, 0.68, 0.24), 8)


## Una sacudida corta del modelo y unos trocitos que saltan (la respuesta de lo que cambia sin arder).
func _feedback_visual(pieza: String, color: Color, cuantas: int) -> void:
	if visual == null or not is_inside_tree():
		return
	var fb = preload("res://presentacion/feedback_objeto_3d.gd")
	fb.sacudir(visual, 0.05)
	if get_parent() is Node3D:
		fb.rafaga(get_parent(), global_position + Vector3.UP * 0.6, pieza, color, cuantas, 1.6)


## R2: quita la humedad de la leña (el calor la seca; el magma, además, prende en el mismo golpe).
func _secar_lena() -> void:
	if _mojado_s <= 0.0:
		return
	_mojado_s = 0.0
	PiezaFuego3D.mojado(visual, false)
	_reaccionar(Mundo3D.R_SECADO)


## R2: congela o descongela (`congelable`). Mientras dura no se activa, no se sacude y no arde; el reloj lo cuenta `_process`.
func _poner_congelado(si: bool) -> void:
	var antes: bool = _congelado_s > 0.0
	_congelado_s = CONGELADO_S if si else 0.0
	_tinte_estado()
	if si:
		set_process(true)
		_reaccionar(Mundo3D.R_CONGELADO)
		if not antes:
			CongeladoToy.poner(self, CONGELADO_VFX_ALTO, CONGELADO_VFX_RADIO, CONGELADO_S)      # 18/11: costra, cuadraditos celestes y vaho mientras dura (se quita solo si el calor lo descongela antes)
	else:
		_reaccionar(Mundo3D.R_DERRETIDO)
		if antes and get_parent() is Node3D:
			preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*0.5,"gota",Color(0.5,0.75,0.9),6)
	if antes != si:
		congelado_cambio.emit(si)


func _poner_enredado(si: bool) -> void:
	var antes: bool = _enredado_s > 0.0
	_enredado_s = ENREDADO_S if si else 0.0
	_tinte_estado()
	if si:
		set_process(true)
	if antes != si:
		enredado_cambio.emit(si)


## Tinte según el estado de más prioridad: congelado/escarcha (azul claro) · enredado (verde) · al rojo (rojizo) · ninguno (el color de siempre). No pisa a lo helado ni a lo que arde.
func _tinte_estado() -> void:
	if estado == EstadoObj.ARDIENDO or helada:
		return
	if _congelado_s > 0.0 or _escarcha_s > 0.0:
		_pintar_tinte(1.0, COLOR_HIELO)
	elif _enredado_s > 0.0:
		_pintar_tinte(1.0, COLOR_ENREDO)
	elif _caliente_s > 0.0:
		_pintar_tinte(1.0, COLOR_AL_ROJO)
	elif astillado:
		_pintar_tinte(1.0, COLOR_ASTILLA)
	else:
		_pintar_tinte(0.0)


## `conduce`: ¿debe estar en Terreno3D.conductores? Mojado y sin escarcha. Emite `conduce_cambio` solo al cambiar.
func _actualizar_conductor() -> void:
	var debe: bool = _conduce_s > 0.0 and _escarcha_s <= 0.0
	if debe == _conduciendo:
		return
	_conduciendo = debe
	NexoRayo3D.poner_conductor(celda, debe, self)
	conduce_cambio.emit(debe)


func _exit_tree() -> void:
	if _conduciendo:
		_conduciendo = false
		NexoRayo3D.poner_conductor(celda, false, self)


## ¿Está empapado (leña mojable regada hace menos de T_MOJADO s)? Mojado no prende, ni por hechizo ni por contagio.
func esta_mojado() -> bool:
	return _mojado_s > 0.0


func _montar_combustion() -> void:
	var previo: float = 0.0
	var guardado: Dictionary={}
	if is_instance_valid(_combustion):
		previo = _combustion.progreso
		guardado=_combustion.estado_carbonizacion()
		_combustion.free()
		_combustion = null
	if visual == null or not Ocluso3D.usar_quemado_disolver: return
	_combustion = preload("res://presentacion/combustion_objeto_3d.gd").new()
	add_child(_combustion)
	_combustion.montar(visual,tipo == "telarana",tipo in ["tronco","puerta_goblin","torre_goblin"] and not has_meta("tocon"))
	_combustion.restos_ceniza = MATERIAL_POR_TIPO.get(tipo,"") == "vegetal" and not has_meta("tocon")   # 7/12 (MS-320): la mata deja ceniza con brasas
	if _combustion.materiales.is_empty() or _combustion.puntos.is_empty():
		_combustion.free()
		_combustion = null
	else:
		var clave: String=_clave_carbonizacion()
		if guardado.is_empty() and clave!="":
			var dato: Variant=Flags.i().valor(clave,"")
			if dato is String and dato!="":
				var valor: Variant=JSON.parse_string(dato)
				if valor is Dictionary: guardado=valor
		if not guardado.is_empty(): _combustion.restaurar_carbonizacion(guardado)
		if estado == EstadoObj.ARDIENDO:
			_combustion.prender()
			_combustion.actualizar(maxf(previo,_t/maxf(t_arder(),0.01)))

func _clave_carbonizacion() -> String:
	return clave_carbonizacion if clave_carbonizacion!="" else (flag_consumido+".carbonizacion" if flag_consumido!="" else "")

func _guardar_carbonizacion() -> void:
	var clave: String=_clave_carbonizacion()
	if clave=="" or _combustion==null or _combustion.progreso<=0.0: return
	Flags.i().poner(clave,JSON.stringify(_combustion.estado_carbonizacion()))

func ignite(_desde: Vector3 = Vector3.INF) -> void:
	if not can_burn():
		return
	estado = EstadoObj.ARDIENDO
	is_lit = true
	_reaccionar(Mundo3D.R_PRENDIDO)
	_t = 0.0
	_calor_extra = 0.0
	_t_contagio = 0.0
	var d: Array = _num_combustible()
	if _combustion != null:
		_combustion.prender(_desde)
	else:
		_llama = VfxReaccion3D.llama_vertical(self, Vector3.ZERO, float(d[2]), 1.15 * float(d[1]))
		_luz = _crear_luz(Color(1.0, 0.6, 0.3), 0.9, 3.0, Vector3(0.0, 0.8, 0.0))
		LuzTitila3D.aplicar(_luz)
	_snd_fuego = Sfx3D.ambiente(self, "fuego")
	_ver_ardiendo(true)
	if _hay_comun():
		if _tween != null and _tween.is_valid():
			_tween.kill()                   # un apagado anterior aún volviendo a sano no puede pelearse con el frente
		_poner_quemado(0.0)                 # lo sube _process con el tiempo que lleva ardiendo
	else:
		_animar_k(1.0)
	set_process(true)
	if hierba_cerca.is_valid():
		hierba_cerca.call(global_position, CONTAGIO, Vector3.ZERO)


func _process(delta: float) -> void:
	if _mojado_s > 0.0:
		_mojado_s = maxf(0.0, _mojado_s - delta)
		if _mojado_s <= 0.0:
			PiezaFuego3D.mojado(visual, false)
			_reaccionar(Mundo3D.R_SECADO)
	_avanzar_relojes(delta)
	if not _lleno_agua: _humedad_visual = maxf(0.0,_humedad_visual-delta/4.0)
	if _feedback_materia != null:
		var electrificada: bool = false
		if _conduciendo:
			for fuente in get_tree().get_nodes_in_group("emisor_rayo"):
				if (fuente.get("electrificada") as Array).has(celda): electrificada = true
		_feedback_materia.estado(maxf(_humedad_visual,maxf(_mojado_s/T_MOJADO,_conduce_s/T_CONDUCE)),maxf(_congelado_s/CONGELADO_S,_escarcha_s/ESCARCHA_S),_caliente_s/CALIENTE_S,1.0 if electrificada else 0.0)
	if rele_activo and is_lit:
		_avanzar_rele(delta)
	if estado != EstadoObj.ARDIENDO:
		if _mojado_s <= 0.0 and not (rele_activo and is_lit) and not _hay_relojes():
			set_process(false)
		return
	_t += delta
	if _hay_comun():
		_poner_quemado(clampf(_t / maxf(t_arder(), 0.01), 0.0, 1.0))
	if _combustion != null:
		_combustion.actualizar(_t / maxf(t_arder(),0.01))
		_guardar_carbonizacion()
	_t_contagio += delta
	if _t_contagio >= INTERVALO_CONTAGIO:
		_t_contagio = 0.0
		_contagiar(CONTAGIO, Vector3.ZERO)
	if _t >= t_arder():
		if not rebrote_familia.is_empty() and not _familia_prendio_junta():
			_rebrotar()
		elif not tiene_papel(P_SE_CONSUME):
			_quedar_chamuscado()
		else:
			_consumir()


## 7/12: ¿prendió toda la familia de rebrote a la vez? (ver REBROTE_VENTANA). Un hermano ya liberado cuenta como consumido.
func _familia_prendio_junta() -> bool:
	for n in rebrote_familia:
		if n == self or not is_instance_valid(n):
			continue
		var h: Reactivo3D = n as Reactivo3D
		if h == null or h.estado == EstadoObj.CONSUMIDO:
			continue
		if h.estado != EstadoObj.ARDIENDO or absf(h._t - _t) > rebrote_ventana:
			return false
	return true


## 14/12 (RF02): lo que arde sin `se_consume` (un tronco que hace de paso) se apaga solo al acabar su tiempo y se queda EN PIE, chamuscado: sigue bloqueando o
## sirviendo de cruce como antes, no suelta nada y no vuelve a prender (`agotado`). Mientras ardió sí pasó la llama si tiene `propaga_llama`.
## Límite conocido: `agotado` no se guarda en la partida; al volver al nivel la pieza vuelve a estar sana.
func _quedar_chamuscado() -> void:
	estado = EstadoObj.SANO
	is_lit = false
	agotado = true
	_t = 0.0
	_quitar_fuego()
	_ver_ardiendo(false)
	remove_from_group(GRUPO_ARDE)
	fx.ceniza(global_position)
	chamuscado.emit(celda)
	set_process(_mojado_s > 0.0 or _hay_relojes())


## 7/12: la raíz rebrota: vuelve a sana, sin llama y sin chamuscado (el chamuscado vuelve a cero con un fundido).
func _rebrotar() -> void:
	estado = EstadoObj.SANO
	is_lit = false
	_t = 0.0
	_quitar_fuego()
	if _clave_carbonizacion() != "":
		Flags.i().quitar(_clave_carbonizacion())
	if _combustion != null and _combustion.has_method("reiniciar"):
		_combustion.call("reiniciar")
	_ver_ardiendo(false)
	_k = maxf(_k, _quemado_v)
	_animar_k(0.0)
	fx.ceniza(global_position)
	rebrotado.emit(celda)
	set_process(_mojado_s > 0.0 or _hay_relojes())


## R2: cuenta atrás de los estados con reloj (conducción, congelado, enredado, escarcha, al rojo); al acabar cada uno avisa su señal y devuelve el color.
func _hay_relojes() -> bool:
	return (_humedad_visual>0.0 and not _lleno_agua) or _vapor_faltan > 0 or _conduce_s > 0.0 or _congelado_s > 0.0 or _enredado_s > 0.0 or _escarcha_s > 0.0 or _caliente_s > 0.0


func _avanzar_relojes(delta: float) -> void:
	if not _hay_relojes():
		return
	var cambio_tinte: bool = false
	if _vapor_faltan > 0:
		_vapor_s -= delta
		if _vapor_s <= 0.0:
			_vapor_faltan -= 1
			_vapor_s += float(_num_vapor()[1])
			_marcar_vapor()
	if _conduce_s > 0.0:
		_conduce_s = maxf(0.0, _conduce_s - delta)
		if _conduce_s <= 0.0:
			_actualizar_conductor()
	if _escarcha_s > 0.0:
		_escarcha_s = maxf(0.0, _escarcha_s - delta)
		if _escarcha_s <= 0.0:
			cambio_tinte = true
			_actualizar_conductor()                      # acabada la escarcha vuelve a conducir lo que le quedara de mojado
	if _caliente_s > 0.0:
		_caliente_s = maxf(0.0, _caliente_s - delta)
		cambio_tinte = cambio_tinte or _caliente_s <= 0.0
	if _congelado_s > 0.0:
		_congelado_s = maxf(0.0, _congelado_s - delta)
		if _congelado_s <= 0.0:
			cambio_tinte = true
			congelado_cambio.emit(false)
	if _enredado_s > 0.0:
		_enredado_s = maxf(0.0, _enredado_s - delta)
		if _enredado_s <= 0.0:
			cambio_tinte = true
			enredado_cambio.emit(false)
	if cambio_tinte:
		_tinte_estado()


## A4: avisa de una reacción con nombre (catálogo de Mundo3D.REACCIONES) en el centro de esta pieza. Qué se ve y suena lo decide el Pipeline.
func _reaccionar(nombre: String) -> void:
	var p: Vector3 = global_position if is_inside_tree() else position
	Mundo3D.avisar_reaccion(nombre, p + Vector3(0.0, 0.5, 0.0), self)


func _apagar() -> void:
	estado = EstadoObj.SANO
	is_lit = false
	_reaccionar(Mundo3D.R_APAGADO_AGUA)             # solo lo apaga el agua o el frío (`humedo` en on_spell_hit); el viento no apaga, lleva la llama
	_quitar_fuego()
	if _combustion != null:
		_combustion.apagar()
		_guardar_carbonizacion()
	_ver_ardiendo(false)
	_k = maxf(_k, _quemado_v)               # el fundido a sano parte de lo que llevara quemado (con el material común _k no se anima mientras arde)
	_animar_k(0.0)
	fx.vapor(global_position + Vector3(0.0, 0.5, 0.0))
	set_process(false)


func _consumir() -> void:
	if estado == EstadoObj.CONSUMIDO: return
	estado = EstadoObj.CONSUMIDO
	if _clave_carbonizacion()!="": Flags.i().quitar(_clave_carbonizacion())
	if flag_consumido != "": Flags.i().poner(flag_consumido)
	if has_meta("tocon") and get_parent() is Node3D:
		var medida: Vector3 = Pieza3D._caja(visual,Transform3D.IDENTITY).size if visual != null else Vector3.ZERO
		preload("res://presentacion/estados_blender_3d.gd").restos(get_parent(),global_transform,true,medida)
	is_lit = false
	_reaccionar(Mundo3D.R_CONSUMIDO)
	_quitar_fuego()
	var t_derrumbe: float = _derrumbar_torre() if tipo == "torre_goblin" else 0.0      # 13/12: la torre goblin se derrumba antes de deshacerse
	if _combustion != null and t_derrumbe <= 0.0:
		_combustion.consumir()
	fx.ceniza(global_position)
	collision_layer = 0
	remove_from_group(GRUPO_ARDE)
	consumido.emit(celda)
	if tiene_papel(P_INFLAMABLE) and tiene_papel(P_DEJA_PRODUCTO):
		productos_dados += 1
		_soltar(Botin.tirar(TABLA_QUEMADO))        # F1: al consumirse un seto, tronco o puerta goblin cae lo de `seto_quemado` (30 % carbón) en su casilla
	set_process(false)
	var tw := create_tween()
	tw.set_parallel(true)
	if _hay_comun():
		# V6: se deshace por celdas con el borde brillante en vez de aplastarse; carbonizado del todo (ceniza) mientras tanto.
		_poner_quemado(1.0)
		tw.tween_method(_poner_disolver, 0.0, 1.0, T_DISOLVER).set_delay(t_derrumbe)
	else:
		tw.tween_property(self, "scale", Vector3(1.0, 0.05, 1.0), T_DISOLVER).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN).set_delay(t_derrumbe)
	for s in _sprites:
		tw.tween_property(s[0], "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(queue_free)


## 13/12 (Pablo, revisión de reactivos, torre goblin: «Mejorar cómo colapsa al final»): la torre quemada no se deshace de pie. Cruje y se ladea, cede y cae de
## lado hundiéndose un poco, levanta polvo y astillas carbonizadas al dar en el suelo y deja las tablas quemadas; solo entonces se deshace. Devuelve los
## segundos que dura la caída (lo que espera la disolución); 0 si no hay modelo que tumbar.
const T_TORRE_CRUJE: float = 0.4
const T_TORRE_CAE: float = 0.6
const T_TORRE_REPOSA: float = 0.5
func _derrumbar_torre() -> float:
	if visual == null or not is_inside_tree():
		return 0.0
	if _combustion != null:
		_combustion.ardiendo = false
		for f in _combustion.focos: f.visible = false       # las llamas no giran con el modelo: fuera antes de tumbarlo
	var alto: float = maxf(1.0, Pieza3D._caja(visual, Transform3D.IDENTITY).size.y)
	var lado: float = -1.0 if (celda.x + celda.y) % 2 == 0 else 1.0          # hacia el este o el oeste: de lado a la cámara, que se vea caer
	var base_y: float = visual.position.y
	var padre: Node3D = get_parent() as Node3D
	var aqui: Vector3 = global_position
	var cae := create_tween()
	cae.tween_property(visual, "rotation:z", 0.10 * lado, T_TORRE_CRUJE * 0.5)
	cae.tween_property(visual, "rotation:z", 0.06 * lado, T_TORRE_CRUJE * 0.2)
	cae.tween_property(visual, "rotation:z", 0.20 * lado, T_TORRE_CRUJE * 0.3)
	cae.tween_callback(func() -> void:
		Sfx.play(self, "derrumbe", 0.8)
		if padre != null: VfxPuzle3D.polvo(padre, aqui + Vector3(0.0, 0.3, 0.0), 1.0))
	cae.tween_property(visual, "rotation:z", 1.42 * lado, T_TORRE_CAE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	cae.parallel().tween_property(visual, "position:y", base_y - 0.18, T_TORRE_CAE)
	cae.tween_callback(func() -> void:
		var golpe: Vector3 = aqui + Vector3(-lado * alto * 0.55, 0.2, 0.0)
		if padre != null:
			VfxPuzle3D.polvo(padre, golpe, 1.6)
			VfxPuzle3D.polvo(padre, aqui + Vector3(-lado * alto * 0.15, 0.2, 0.0), 1.2)
			preload("res://presentacion/feedback_objeto_3d.gd").rafaga(padre, golpe + Vector3(0.0, 0.3, 0.0), "astilla", Color(0.10, 0.07, 0.05), 14, 3.0)
		if _combustion != null: _combustion.consumir())     # ahora sí: tablas carbonizadas y cola de humo
	cae.tween_property(visual, "rotation:z", 1.36 * lado, 0.12)             # rebota un poco y se asienta
	cae.tween_property(visual, "rotation:z", 1.42 * lado, 0.12)
	return T_TORRE_CRUJE + T_TORRE_CAE + T_TORRE_REPOSA


## La telaraña de modelos (PruebaTest2._poner_telarana) trae dos hijas en `visual`: "sana" y "ardiendo" (la red con brasas).
## Sin ellas (la de Formas3D, otro combustible) no hace nada: basta el chamuscado del material.
func _ver_ardiendo(si: bool) -> void:
	if _combustion != null: return   # conservar la red sana: el shader consume sus hilos
	if visual == null:
		return
	var sana: Node3D = visual.get_node_or_null("sana") as Node3D
	var ardiendo: Node3D = visual.get_node_or_null("ardiendo") as Node3D
	if sana == null or ardiendo == null:
		return
	sana.visible = not si
	ardiendo.visible = si


func _quitar_fuego() -> void:
	_fin_avivado()
	Sfx3D.parar(_snd_fuego)
	_snd_fuego = null
	if _llama != null and is_instance_valid(_llama):
		_llama.morir()
	_llama = null
	if _luz != null and is_instance_valid(_luz):
		_luz.queue_free()
	_luz = null


## ¿Está esto ardiendo ahora? Un inflamable en llamas o una fogata / un brasero encendidos (A2). Es el «está ardiendo» de la regla de Pablo.
func esta_ardiendo() -> bool:
	return estado == EstadoObj.ARDIENDO or (tiene_papel(P_FUENTE_FUEGO) and is_lit)


## ¿Pasa la llama, ahora, a lo inflamable que lo TOCA con el cuerpo? Arde Y (propaga la llama O es fuente de fuego). Lo que arde con
## `-propaga_llama` se consume sin pasarla, igual que en `_contagiar`.
func emite_fuego_por_contacto() -> bool:
	return esta_ardiendo() and (tiene_papel(P_PROPAGA_LLAMA) or tiene_papel(P_FUENTE_FUEGO))


## ¿Toca un cuerpo de radio `radio` situado en `p` (mundo) la caja de este objeto? Mide en horizontal con el radio de quien toca, y en vertical
## con el alto de la caja (un cuerpo por encima o por debajo no la toca). Sin caja (aún no está en el árbol) no toca nada.
func toca_punto(p: Vector3, radio: float = 0.0) -> bool:
	if _forma_cuerpo == null or not is_instance_valid(_forma_cuerpo) or not (_forma_cuerpo.shape is BoxShape3D):
		return false
	var caja: Vector3 = (_forma_cuerpo.shape as BoxShape3D).size
	var l: Vector3 = _forma_cuerpo.global_transform.affine_inverse() * p
	return absf(l.x) <= caja.x * 0.5 + radio and absf(l.z) <= caja.z * 0.5 + radio and absf(l.y) <= caja.y * 0.5 + radio


## Contagia a los objetos que arden de alrededor (y a la hierba, vía `hierba_cerca`): `viento` ≠ 0 = solo en su cono.
## A2: esto es el «vecino de rejilla» (ver la cabecera): el contacto entre PIEZAS de casillas vecinas. El contacto con CUERPOS (goblins, flechas)
## va por `toca_punto` desde `Combate3D`.
func _contagiar(radio: float, viento: Vector3) -> void:
	# 17/12: las raíces que rebrotan no pasan la llama a otros setos, pero si TODO su grupo arde a la vez sí encienden el brasero de mecha que tocan
	# (la mecha de la sala central de Terra Fina no podía llegar nunca a su brasero).
	var solo_braseros: bool = false
	if not tiene_papel(P_PROPAGA_LLAMA):      # lo que arde pero no propaga (`-propaga_llama`) se consume sin pasar la llama
		if rebrote_familia.is_empty() or not _familia_prendio_junta():
			return
		solo_braseros = true
	for otro in get_tree().get_nodes_in_group(GRUPO_ARDE):
		if otro == self or not is_instance_valid(otro) or not otro.has_method("can_burn"):
			continue
		# 7/12 (lámina de fuego del bosque, «la mecha bifurcada»): un brasero `por_hierba` también lo prende la llama de un seto vecino, no solo la hierba.
		var brasero_mecha: bool = otro is Reactivo3D and (otro as Reactivo3D).enciende_por_hierba and not (otro as Reactivo3D).is_lit
		if not brasero_mecha and (solo_braseros or not otro.can_burn()):
			continue
		var hacia: Vector3 = (otro as Node3D).global_position - global_position
		hacia.y = 0.0
		if hacia.length() > radio:
			continue
		if viento != Vector3.ZERO and hacia.normalized().dot(viento.normalized()) < PUNTO_VIENTO:
			continue
		if brasero_mecha:
			(otro as Reactivo3D).encender_llama()
		else:
			otro.ignite(global_position)
	if not solo_braseros:
		QUIMICA.llama_vecina(get_tree(), global_position, radio, tipo, viento)      # 22/12: setas, ramas, cajas y colmenas de al lado
	if hierba_cerca.is_valid() and not solo_braseros:
		hierba_cerca.call(global_position, radio, viento)


## --- Tótems ---

func _montar_totem() -> void:
	var c: Color = COLOR_ELEMENTO.get(elemento, Color.WHITE)
	# Círculo rúnico en el suelo (pieza 3D plana, Formas3D "runa"): apagado = casi del color del suelo; al activarse, el del elemento.
	_disco = Formas3D.instancia("runa", c.lerp(Color(0.62, 0.6, 0.56), 0.72))
	_disco.scale = Vector3(S * 1.1, 1.0, S * 1.1)
	_disco.position = Vector3(0.0, 0.02, 0.0)      # = Y_DECAL - ALTO de prueba_test2.gd: una sola altura para todo decal
	add_child(_disco)
	_pintar_emision(c, 0.0)


func _activar_totem() -> void:
	activo = true
	var c: Color = COLOR_ELEMENTO.get(elemento, Color.WHITE)
	_luz = _crear_luz(c, 1.0, 3.5, Vector3(0.0, 1.4, 0.0))
	fx.chispazo(global_position + Vector3(0.0, 1.0, 0.0), elemento)
	# Motas sutiles que se quedan saliendo de la runa (como `_particulas_runa` del 2D).
	_motas = Node3D.new()
	_motas.position = Vector3(0.0, 1.1, 0.12)
	add_child(_motas)
	var gp: GPUParticles3D = fx.chispas_mano(elemento, 1.2)
	_motas.add_child(gp)
	if elemento == "rayo":
		# Encendido para siempre: chispas eléctricas continuas por el suelo.
		var suelo: GPUParticles3D = fx.chispas_mano("rayo", 1.6)
		suelo.position = Vector3(0.0, 0.1, 0.0)
		(suelo.process_material as ParticleProcessMaterial).emission_sphere_radius = S * 0.4
		_motas.add_child(suelo)
		suelo.global_position = global_position + Vector3(0.0, 0.1, 0.0)
	_animar_k(1.0)
	if _disco != null:
		_disco.set_surface_override_material(0, Formas3D.material_tinte(c, true))
	activado.emit("totem", elemento)


## --- Fogatas y braseros ---

func _boca_brasero() -> int:
	if tipo != "brasero":
		return -1
	match get_meta("modelo_pack", ""):
		"pared": return 0
		"pie": return 1
	return 2 if datos_fuente.is_empty() else -1

func _montar_fuente() -> void:
	if start_lit:
		_encender(false)
	else:
		_pintar_tinte(1.0)


func _encender(con_efectos: bool) -> void:
	is_lit = true
	if con_efectos:
		_reaccionar(Mundo3D.R_PRENDIDO)             # encenderse al montar el nivel (start_lit) no es un cambio: no avisa
	var d: Array = _num_fuente()
	_llama = VfxReaccion3D.llama_vertical(self, Vector3.UP * float(d[0]), float(d[2]), 1.15 * float(d[1]), 0.0, -1.0, _boca_brasero())
	_luz = _crear_luz(Color(1.0, 0.6, 0.3), 1.1 * mult_luz, 3.0 * (1.0 + (mult_luz - 1.0) * 0.5), Vector3(0.0, float(d[0]) + 0.7, 0.0))
	LuzTitila3D.aplicar(_luz)
	_snd_fuego = Sfx3D.ambiente(self, "fuego")
	_pintar_tinte(0.0)
	_pintar_emision(Color(1.0, 0.55, 0.25), 0.25)
	if con_efectos:
		activado.emit(tipo, "fuego")
	llama.emit(true)
	if rele_activo:
		_t_rele = 0.0
		_rele_contagiado = false
		set_process(true)


## `motivo` = nombre de reacción con que se avisa: por defecto la apaga el agua o el frío; el relé y las reglas de Puzle3D la apagan sin elemento (consumido).
func _apagar_fuente(motivo: String = Mundo3D.R_APAGADO_AGUA) -> void:
	is_lit = false
	_reaccionar(motivo)
	_t_rele = 0.0
	_quitar_fuego()
	_pintar_tinte(1.0)
	_pintar_emision(Color.BLACK, 0.0)
	fx.ceniza(global_position + Vector3(0.0, float(_num_fuente()[0]), 0.0))
	activado.emit(tipo, "")
	llama.emit(false)


## --- 28/11 · BRASERO QUE VA Y VIENE (`; pieza … brasero ruta=<casillas> vel=<u/s>`) ---
## «El farol que no para»: un brasero colgado de algo que no deja de moverse. Va de su casilla (la de la maqueta, la primera) por la `ruta` casilla a casilla a `vel` u/s y, al llegar a la última, vuelve
## por donde vino, sin parar nunca (también encendido: la llama y la luz son hijas suyas y lo siguen). Sin `ruta` no se llama a nada de esto y el brasero es el de siempre. La flecha de fuego a 4 u/s
## tarda en llegar: lo que se mueve más rápido que ella se le escapa en línea recta, y `busca` (ᚨ) sí lo alcanza (`HechizoVivo._buscar` mira el grupo de braseros apagados).
const VAIVEN_VEL_DEFECTO: float = 2.5
const VAIVEN_COTA_U: float = 0.02          ## u a las que se da por llegado a una casilla de la ruta
var _vaiven: Array[Vector3] = []           ## puntos del recorrido (en el espacio del padre); el 0 es donde nace
var _vaiven_vel: float = VAIVEN_VEL_DEFECTO
var _vaiven_i: int = 0                     ## punto al que se dirige
var _vaiven_sentido: int = 1               ## +1 ida, -1 vuelta
var _vaiven_bloqueo_propio: bool = false    ## 20/12: la casilla bloqueada en la que está es suya (el bloqueo viaja con él)
var _vaiven_bloqueo_decidido: bool = false
var _vaiven_mueve_bloqueo: bool = false


## `celdas`: la casilla de nacimiento y las de la ruta, en orden. Se llama una vez, al montar el nivel (Puzle3D). Conserva la altura que ya tiene.
func configurar_vaiven(celdas: Array, vel: float = VAIVEN_VEL_DEFECTO) -> void:
	_vaiven.clear()
	if celdas.size() < 2:
		return
	var base: Vector3 = Terreno3D.centro_de(celdas[0] as Vector2i, 0.0)
	for c in celdas:
		var q: Vector3 = Terreno3D.centro_de(c as Vector2i, 0.0) - base
		q.y = 0.0
		_vaiven.append(position + q)
	_vaiven_vel = maxf(vel, 0.1)
	_vaiven_bloqueo_decidido = false      # si la casilla de salida es suya se mira al salir de ella (Puzle3D la bloquea después de montarlo)
	_vaiven_i = 1
	_vaiven_sentido = 1
	set_physics_process(true)


## Lo devuelve a su casilla de salida, yendo hacia la ruta (las pruebas del comprobador: el instante del tiro tiene que ser el mismo en cada pasada; en el juego no se llama).
func reiniciar_vaiven() -> void:
	if _vaiven.size() < 2:
		return
	position = _vaiven[0]
	_vaiven_i = 1
	_vaiven_sentido = 1
	_vaiven_a_celda(Terreno3D.celda_de(position))


## La guía copia la posición y el destino. Leer la vía nunca desplaza el nodo ni sus bloqueos.
func siguiente_vaiven(i: int, sentido: int) -> Vector2i:
	if i + sentido < 0 or i + sentido >= _vaiven.size():
		sentido = -sentido
	return Vector2i(i + sentido, sentido)


class PrevisionVaiven:
	var farol: Reactivo3D
	var local: Vector3
	var meta: Vector2i
	var mundo: Vector3
	var base: Transform3D
	var bloquea: bool

	func _init(b: Reactivo3D) -> void:
		farol = b
		local = b.position
		meta = Vector2i(b._vaiven_i,b._vaiven_sentido)
		base = b.global_transform * b.transform.affine_inverse()
		mundo = b.global_position
		bloquea = b._vaiven_bloqueo_propio if b._vaiven_bloqueo_decidido else (Terreno3D.bloqueada(b.celda) and Terreno3D.letra_de(b.celda) != "#")

	func avanzar(dt: float) -> void:
		var destino := farol._vaiven[meta.x]
		local = local.move_toward(destino, farol._vaiven_vel * dt)
		if local.distance_to(destino) <= VAIVEN_COTA_U:
			meta = farol.siguiente_vaiven(meta.x,meta.y)
		mundo = base * local


func _mover_vaiven(delta: float) -> void:
	var meta: Vector3 = _vaiven[_vaiven_i]
	position = position.move_toward(meta, _vaiven_vel * delta)
	if position.distance_to(meta) <= VAIVEN_COTA_U:
		var siguiente := siguiente_vaiven(_vaiven_i, _vaiven_sentido)
		_vaiven_i = siguiente.x
		_vaiven_sentido = siguiente.y
	_vaiven_a_celda(Terreno3D.celda_de(position))      # `celda` sigue al brasero (lo que lo busque por casilla lo encuentra donde está)


## 20/12/2026 (Pablo: «evitar colisiones fantasma»): el bloqueo de su casilla viaja con él. Antes la casilla de salida seguía bloqueada ENTERA al irse (su
## forma ya no estaba ahí): un muro invisible en el sitio de partida (BosqueProto02, (66,62)). Solo si la casilla de salida la bloqueaba él (se mira al salir
## de ella: Puzle3D la bloquea después de montarlo), y nunca encima de otro bloqueo.
func _vaiven_a_celda(nueva: Vector2i) -> void:
	if nueva == celda:
		return
	if not _vaiven_bloqueo_decidido:
		_vaiven_bloqueo_decidido = true
		_vaiven_mueve_bloqueo = Terreno3D.bloqueada(celda) and Terreno3D.letra_de(celda) != "#"
		_vaiven_bloqueo_propio = _vaiven_mueve_bloqueo
	if _vaiven_mueve_bloqueo:
		if _vaiven_bloqueo_propio and Terreno3D.bloqueada(celda):
			Terreno3D.liberar_celda(celda)
		_vaiven_bloqueo_propio = false
		if Terreno3D.en_mapa(nueva) and not Terreno3D.bloqueada(nueva):
			Terreno3D.bloquear_celda(nueva)
			_vaiven_bloqueo_propio = true
	celda = nueva


## --- Brasero con relé (Fase 14.6) ---

## Convierte este brasero en uno con relé: `siguiente` (puede ser null: un brasero que solo se apaga solo) se enciende `espera` s después
## de este y este se apaga a los `dura` s. Se llama una vez, al montar la fila (Puzle3D, `pieza … brasero rele=<id>`).
func configurar_rele(siguiente: Reactivo3D, espera: float = T_RELE_ESPERA, dura: float = T_RELE_DURA) -> void:
	rele_activo = true
	rele_siguiente = siguiente
	rele_espera = espera
	rele_dura = dura
	if is_lit:                       # ya estaba encendido al configurarlo: la cuenta empieza ahora
		_t_rele = 0.0
		_rele_contagiado = false
		set_process(true)


func _avanzar_rele(delta: float) -> void:
	_t_rele += delta
	if not _rele_contagiado and rele_siguiente != null and _t_rele >= rele_espera:
		_rele_contagiado = true
		if is_instance_valid(rele_siguiente) and not rele_siguiente.is_lit:
			rele_siguiente.encender_llama()
	if _t_rele >= rele_dura:
		_apagar_fuente(Mundo3D.R_CONSUMIDO)


## Enciende la llama de una fogata o un brasero sin hechizo (lo usan el relé y las reglas de Puzle3D). No hace nada si ya arde.
func encender_llama() -> void:
	if tiene_papel(P_FUENTE_FUEGO) and not is_lit:
		_encender(true)


## Apaga la llama de una fogata o un brasero sin hechizo. No hace nada si ya está apagada.
func apagar_llama() -> void:
	if tiene_papel(P_FUENTE_FUEGO) and is_lit:
		_apagar_fuente(Mundo3D.R_CONSUMIDO)


## --- 9.7 · Fuente eléctrica y surtidor (Bosque 1) ---

const COLOR_RAYO: Color = Color(1.0, 0.92, 0.4)
var _agua_pila: MeshInstance3D = null    ## surtidor: el agua de la pila (invisible hasta el primer chorro)
var _t_chispa: Timer = null              ## emisor_rayo: cada cuánto salta un chispazo grande


## Chispas que no paran (dos emisores a distinta altura), luz amarilla que parpadea a golpes irregulares y, cada 1–2,5 s,
## un chispazo grande en un punto al azar del cristal. Por qué tanto: es lo único que dice «esto da corriente» antes de que
## el jugador vea el agua electrificada.
## Tiñe el modelo del cristal de amarillo (material propio por malla, con un brillo suave).
func _tinte_amarillo(nodo: Node) -> void:
	Pieza3D.tinte_amarillo(nodo)      # 13/10: el mismo tinte que el marcador `e` en el editor (vive en Pieza3D)


func _montar_emisor() -> void:
	_pintar_emision(COLOR_RAYO, 0.6)
	if visual != null:
		_tinte_amarillo(visual)          # 12/10: el cristal es amarillo con chispas, no azul (el modelo trae el azul de serie)
	_motas = Node3D.new()
	add_child(_motas)
	# 13/10 (Pablo): las chispas del cristal, mucho más sutiles: menos, más pequeñas y apagadas (BRILLO_CHISPAS_CRISTAL).
	for alto in [0.7, 1.35]:
		var gp: GPUParticles3D = fx.chispas_mano("rayo", 1.5)
		(gp.process_material as ParticleProcessMaterial).emission_sphere_radius = 0.45
		gp.amount = 4
		Vfx3D.atenuar(gp, BRILLO_CHISPAS_CRISTAL)
		_motas.add_child(gp)
		gp.global_position = global_position + Vector3(0.0, float(alto), 0.0)
	_luz = _crear_luz(COLOR_RAYO, LUZ_CRISTAL, 4.0, Vector3(0.0, 1.3, 0.0))
	var tw := _luz.create_tween().set_loops()
	for e in [1.7, 0.6, 1.3, 0.4, 1.9, 0.8]:          # parpadeo de tubo que falla, no un seno suave
		tw.tween_property(_luz, "light_energy", float(e) * LUZ_CRISTAL, 0.07)
		tw.tween_interval(0.05 + 0.1 * float(e))
	_t_chispa = Timer.new()
	_t_chispa.one_shot = true
	add_child(_t_chispa)
	_t_chispa.timeout.connect(_chispa_grande)
	_t_chispa.start(randf_range(0.5, 1.5))


func _chispa_grande() -> void:
	if fx != null:
		fx.chispazo_suave(global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.6, 1.5), randf_range(-0.4, 0.4)),
			COLOR_RAYO)
	_t_chispa.start(randf_range(2.5, 5.0))         # 13/10: menos a menudo (antes cada 1-2,5 s) y más pequeño


## 13/10 (Pablo: «mucho más sutiles»): brillo de las chispas del cristal (1 = el de antes) y energía de su luz (antes 1).
const BRILLO_CHISPAS_CRISTAL: float = 0.4
const LUZ_CRISTAL: float = 0.4


## La pila de piedra alrededor del pilar (la pieza `pilar` es el visual) y su agua, apagada hasta el primer chorro.
func _montar_surtidor() -> void:
	if visual != null and (visual.name == "tinaja_ruina" or visual.find_child("tinaja_ruina", true, false) != null):
		_montar_tinaja()
		return
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = Color(0.58, 0.56, 0.52)
	piedra.roughness = 0.95
	var borde := CylinderMesh.new()
	borde.top_radius = 0.95
	borde.bottom_radius = 1.0
	borde.height = 0.3
	borde.material = piedra
	var pila := MeshInstance3D.new()
	pila.mesh = borde
	pila.position = Vector3(0.0, 0.15, 0.0)
	add_child(pila)
	var agua := StandardMaterial3D.new()
	agua.albedo_color = Color(0.35, 0.62, 0.9, 0.85)
	agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	agua.roughness = 0.1
	agua.emission_enabled = true
	agua.emission = Color(0.2, 0.45, 0.7)
	agua.emission_energy_multiplier = 0.3
	var disco := CylinderMesh.new()
	disco.top_radius = 0.85
	disco.bottom_radius = 0.85
	disco.height = 0.02
	disco.material = agua
	_agua_pila = MeshInstance3D.new()
	_agua_pila.mesh = disco
	_agua_pila.position = Vector3(0.0, 0.31, 0.0)
	_agua_pila.visible = false
	add_child(_agua_pila)


## --- Cuenco de piedra con agua (7/11) ---
## Tipo `cuenco`: es el camino del surtidor con otra pila. `_agua_pila` es la lámina de agua, `_lleno_agua` lo que dice si hay agua (`brotar` la llena, `_vaporizar` la quita) y la nube es la de `hace_vapor`.
## La diferencia con el surtidor es que NACE LLENO y con el agua a la vista: lo que enseña «aquí hay agua» es lo que dice qué le hará el fuego.
## Modelo: la pila de piedra del puzle (`pila_piedra`, 1,1 de ancho × 0,38 de alto, hueco de radio ~0,4 con el fondo a 0,11 y el borde a 0,37). `cuenco_piedra.glb` NO sirve: es una laja plana (0,175 × 0,03 sin escalar, sin hueco).
const CUENCO_MODELO: String = "pila_piedra"
const CUENCO_ESCALA: float = 1.4                 ## la pila mide 1,1: a 1,4 ocupa 1,54 de una casilla de 2,3 y su borde queda a 0,53
const CUENCO_AGUA_Y: float = 0.30 * CUENCO_ESCALA       ## altura de la lámina (el hueco llega a 0,37 sin escalar)
const CUENCO_AGUA_RADIO: float = 0.36 * CUENCO_ESCALA   ## menos que el hueco (~0,4): a 0,40 la lámina asomaba por la pared (visto en captura). Solo para el respaldo de primitivas.
## 13/12 (Pablo, revisión de reactivos: «el agua no se adapta al cuenco», «no parece un cuenco con agua»): el hueco del modelo NO está centrado ni es un
## círculo limpio (medido en la malla: centro en x −0,026 z +0,006, radio 0,39–0,47) y su pared es fina, así que ningún disco vale: o deja rendija o asoma.
## La lámina se hace A LA MEDIDA del hueco (`LaminaHueco`: mide la pared interior de la malla a la altura del agua) y lleva el agua APROBADA.
const LAMINA_HUECO = preload("res://presentacion/lamina_hueco.gd")


func _montar_cuenco() -> void:
	var malla: Mesh = PiezaPuzle3D.malla_modelo(CUENCO_MODELO)
	var cuerpo := MeshInstance3D.new()
	cuerpo.name = "cuenco_piedra"
	if malla != null:
		cuerpo.mesh = malla
		cuerpo.scale = Vector3.ONE * CUENCO_ESCALA
	else:                                      # sin el GLB del puzle (o con `usar_modelos` apagado): una pila de piedra de primitivas
		var borde := CylinderMesh.new()
		borde.top_radius = 0.5 * CUENCO_ESCALA
		borde.bottom_radius = 0.55 * CUENCO_ESCALA
		borde.height = 0.37 * CUENCO_ESCALA
		var piedra := StandardMaterial3D.new()
		piedra.albedo_color = Color(0.58, 0.56, 0.52)
		piedra.roughness = 0.95
		borde.material = piedra
		cuerpo.mesh = borde
		cuerpo.position = Vector3(0.0, borde.height * 0.5, 0.0)
	cambiar_visual(cuerpo)                     # quita el visual que traiga (la pieza de `_reactivo_pieza`), recoge los materiales de este
	_pintar_tinte(0.0)                         # `cambiar_visual` lo deja con el tinte de «apagado» (pensado para el brasero): la piedra va con su color
	if _forma_cuerpo != null and _forma_cuerpo.shape is BoxShape3D:
		_ajustar_cuerpo(_forma_cuerpo.shape as BoxShape3D, _forma_cuerpo)         # `_ready` ya la ajustó al visual de antes
	# La lámina de agua: el mismo agua de la boca de la tinaja (`material_caudal`, opaca) pero casi quieta, que es un cuenco y no un arroyo.
	var disco := CylinderMesh.new()
	disco.top_radius = CUENCO_AGUA_RADIO
	disco.bottom_radius = CUENCO_AGUA_RADIO
	disco.height = 0.01
	disco.radial_segments = 24
	disco.rings = 1
	disco.radial_segments = 40
	var lamina: ArrayMesh = LAMINA_HUECO.malla(malla, CUENCO_AGUA_Y / CUENCO_ESCALA, CUENCO_ESCALA) if malla != null else null
	_agua_pila = MeshInstance3D.new()
	_agua_pila.mesh = lamina if lamina != null else disco
	_agua_pila.material_override = AcueductoMeshy.material_agua(false)       # 13/12: el agua APROBADA (RecursosElementales.liquido), como en embudos y surcos; antes, `material_caudal`
	_agua_pila.position = Vector3(0.0, CUENCO_AGUA_Y, 0.0)
	_agua_pila.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_agua_pila)
	_lleno_agua = true                         # nace lleno: se ve el agua antes del primer golpe


## `hace_vapor`: el calor revienta el recipiente. El primer marcado es ya; los demás, cada VAPOR_INTERVALO_S s (en `_avanzar_relojes`). Queda vacío hasta que `brotar` lo llene.
func _vaporizar() -> void:
	_humedad_visual = 1.0
	if get_parent() is Node3D:
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*CUENCO_AGUA_Y,"burbuja",Color(0.55,0.77,0.85),6,0.7)
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*CUENCO_AGUA_Y,"gota",Color(0.45,0.7,0.85),4,0.6)
	_lleno_agua = false
	if _agua_pila != null:
		_agua_pila.visible = false
	var num: Array = _num_vapor()
	_vapor_faltan = int(num[0]) - 1
	_vapor_s = float(num[1])
	_marcar_vapor()
	set_process(true)


## [marcados, segundos entre marcados, escala de la bocanada, radio de emisión, bocanadas] de ESTA pieza: su fila de VAPOR_POR_TIPO, o la vía de serie (escala 0 = el `fx.vapor` de siempre).
func _num_vapor() -> Array:
	if VAPOR_POR_TIPO.has(tipo):
		return VAPOR_POR_TIPO[tipo] as Array
	return [VAPOR_MARCADOS, VAPOR_INTERVALO_S, 0.0, 0.0, 0]


## Marca `vapor` en la casilla de la pieza y en las de radio VAPOR_RADIO, con el `Terreno3D.estados.poner` de los demás estados de suelo (sobre una casilla viva le renueva el reloj).
## Además suelta la bocanada: la de serie (`fx.vapor`) o, si el tipo tiene fila propia, una más gorda.
func _marcar_vapor() -> void:
	for dx in range(-VAPOR_RADIO, VAPOR_RADIO + 1):
		for dy in range(-VAPOR_RADIO, VAPOR_RADIO + 1):
			Terreno3D.estados.poner(celda + Vector2i(dx, dy), EstadosSuelo3D.VAPOR, true)
	if fx == null:
		return
	var num: Array = _num_vapor()
	if float(num[2]) <= 0.0:
		fx.vapor(global_position + Vector3(0.0, 0.5, 0.0))
		return
	# Mismo emisor que `Vfx3D.vapor` (el flipbook de vapor.png), con más escala, más radio y más bocanadas.
	var gp: GPUParticles3D = ARTE_ENTORNO.vapor_emisor(fx, global_position + Vector3(0.0, 0.7, 0.0), maxf(fx.escala, 0.1) * float(num[2]), false, float(num[3]))
	gp.amount = int(num[4])


## El surtidor echa agua: columna de agua de 2 s, salpicadura en la pila y la pila se llena (se queda llena). Público para que
## el Juego lo dispare también sin hechizo (p. ej. al cargar una partida con el cauce ya lleno).
func brotar(instantaneo: bool = false) -> void:
	_humedad_visual = 1.0
	if _feedback_materia != null: _feedback_materia.estado(1)
	if not instantaneo and get_parent() is Node3D:
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*CUENCO_AGUA_Y,"onda",Color(0.45,0.72,0.85),2,1.7)
	if _es_tinaja:
		_brotar_tinaja(instantaneo)
		return
	var es_cuenco: bool = tipo == "cuenco"
	if fx != null:
		if es_cuenco:
			fx.salpicadura(global_position + Vector3(0.0, CUENCO_AGUA_Y, 0.0), 0.7)      # el cuenco solo se llena: salpicadura en la lámina, sin la columna del surtidor
		else:
			fx.lanzar_forma("columna", "agua", global_position, global_position, {"dura": 2.0})
			fx.salpicadura(global_position + Vector3(0.0, 0.32, 0.0), 0.6)
	if _agua_pila != null and not _agua_pila.visible:
		_agua_pila.visible = true
		_agua_pila.scale = Vector3(0.2, 1.0, 0.2)
		_agua_pila.create_tween().tween_property(_agua_pila, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	usado = true
	_lleno_agua = true
	activado.emit(tipo if es_cuenco else "surtidor", "agua")      # el cuenco avisa con su nombre: lo que escucha «surtidor» (el cauce del Bosque 1) no es suyo


## --- Tinaja de ruinas (10/10): vacía → llenándose → vertiendo ---
## Medidas en unidades de juego, en el espacio local del reactivo (la pieza mide 1,5 de alto y mira hacia +Z con giro 0).
## Medidas sobre el modelo (ruinas_agua.glb, ×2,70): el pico es la muesca del borde. Si cambias la pieza, mídelas de nuevo.
const BOCA_PICO: Vector3 = Vector3(0.16, 1.1, 0.52)      ## por dónde se derrama, con la tinaja SIN inclinar
## La boca está medida sobre la malla (10/10, mapa de alturas visto desde arriba): el borde es un anillo casi plano, inclinado ~17° hacia
## +X, con plano y = -0,288 x - 0,095 z + 1,396. La tinaja es un cuello abierto y hueco (el interior se ve opaco).
const BOCA_CENTRO: Vector3 = Vector3(0.254, 1.307, 0.158)   ## centro del borde de la boca, sobre el plano del anillo
const BOCA_RADIO: float = 0.26                              ## radio del borde exterior (por donde se derrama al inclinar)
const BOCA_NORMAL: Vector3 = Vector3(0.288, 1.0, 0.095)     ## normal del plano del borde (sin normalizar): el cuello apunta así
const AGUA_RADIO: float = 0.19                              ## el agua de dentro: un disco algo más ancho que el hueco (~0,17): lo recortan las paredes del cuello (15/10: antes 0,15)…
const AGUA_PROFUNDIDAD: float = 0.14                        ## …como mucho a esta profundidad bajo el borde (con la tinaja sin llenar del todo)…
const AGUA_PROFUNDIDAD_MIN: float = 0.02                    ## …y como poco a esta: el agua llega casi al borde.
const VUELO_Z: float = 0.4                               ## velocidad horizontal del chorro al salir (u/s)
const GRAVEDAD_CHORRO: float = 9.8
const SUELO_CHORRO: float = 0.05                         ## altura a la que termina el chorro
const T_LLENADO: float = 1.6                             ## s que tarda en llenarse antes de inclinarse
## Inclinación (encargo de Pablo): de 90° a 135°, es decir 45° MÁS sobre la pose de reposo. INCLINA_DESDE/HASTA solo importan por su
## diferencia; INCLINA_SENTIDO la multiplica (0,5 = la mitad). HACIA QUÉ LADO se inclina lo decide INCLINA_HACIA (abajo).
const INCLINA_DESDE: float = 90.0
const INCLINA_HASTA: float = 135.0
const INCLINA_SENTIDO: float = 0.5
## Hacia dónde se inclina y vierte, en el espacio LOCAL de la tinaja (la pieza mira a +Z con giro 0; su izquierda es +X):
## (1, 0, 0) = su izquierda (el valor de Pablo) · (0, 0, 1) = hacia delante (como antes) · (-1, 0, 0) = su derecha · (0, 0, -1) = atrás.
## Va con el giro de la pieza (`; giro x y grados` en el mapa): con giro 180 la izquierda de la tinaja es el OESTE del mapa.
## El chorro, las gotas, el arroyo y la casilla donde empieza el canal (`_montar_canal`) siguen esta dirección.
const INCLINA_HACIA: Vector3 = Vector3(1.0, 0.0, 0.0)
const T_INCLINA: float = 1.2                             ## s que dura la inclinación
const PIVOTE_TINAJA: Vector3 = Vector3(0.0, 0.55, 0.0)   ## centro de la panza: la tinaja gira alrededor de este punto
const T_CAUDAL: float = 2.2                              ## s que tarda el arroyo en llegar a su tamaño
const ARROYO_HASTA: float = S * 0.5                      ## el arroyo llega hasta el borde de la casilla de delante (donde empieza el canal)
const ARROYO_ANCHO: float = 0.42
## Velocidad del arroyo (u/s). Tarda lo que mide el trecho entre donde cae el chorro y el borde del canal (máximo T_CAUDAL, mínimo 0,15 s);
## si el chorro ya cae DENTRO de la casilla del canal (tinaja movida hacia ella) no hay arroyo y el canal empieza a llenarse al instante.
const VEL_ARROYO: float = 0.6
const COLOR_AGUA: Color = Color(0.35, 0.66, 0.95, 0.85)
## Brillo de la tinaja al recibir agua (feedback): sube a BRILLO_PICO (energía de emisión) en T_BRILLO s al empezar a llenarse, se queda
## suave mientras vierte y se apaga solo. Sutil: con el color del agua y poca energía.
const COLOR_BRILLO: Color = Color(0.5, 0.8, 1.0)
const BRILLO_PICO: float = 0.9
const BRILLO_REPOSO: float = 0.35                        ## fracción del pico que se mantiene mientras se llena
const T_BRILLO: float = 0.35
const T_BRILLO_FIN: float = 1.6                          ## s que tarda en apagarse una vez que vierte

## Agua que fluye (sin cálculo de fluidos: franjas que corren por la superficie). `por_x`: la corriente va por U en vez de V.
## Se comparte con los canales del suelo (la tubería abierta).
const CODIGO_CAUDAL: String = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 color : source_color = vec4(0.35, 0.66, 0.95, 0.85);
uniform float velocidad = 2.5;
uniform float frecuencia = 6.0;
uniform bool por_x = false;
uniform bool opaco = false;
// 10/10 (canal): para que las franjas sigan sin salto de una tira a la siguiente, `u` se mide en unidades de mundo: UV * `largo` +
// `fase` (lo que lleva recorrido el agua antes de esta tira). Por defecto (largo 1, fase 0) es el de siempre.
uniform float largo = 1.0;
uniform float fase = 0.0;
uniform float desv_ini = 0.0;       // fracción de la tira (al principio) donde el agua se desvanece desde cero
uniform float desv_fin = 0.0;       // fracción al final donde se desvanece hasta cero (el río que entra en el lago)
void fragment() {
	float u = por_x ? UV.x : UV.y;
	float v = por_x ? UV.y : UV.x;
	float uw = u * largo + fase;
	float franja = sin((uw * frecuencia - TIME * velocidad) * 6.2832) * 0.5 + 0.5;
	float onda = sin((v * 5.0 + uw * 3.0 - TIME * 0.6) * 6.2832) * 0.5 + 0.5;
	float k = clamp(franja * 0.6 + onda * 0.4, 0.0, 1.0);
	ALBEDO = mix(color.rgb, vec3(0.9, 0.97, 1.0), k * 0.55);
	ALPHA = opaco ? 1.0 : color.a * (0.7 + 0.3 * k);
	if (desv_ini > 0.0) { ALPHA *= smoothstep(0.0, desv_ini, u); }
	if (desv_fin > 0.0) { ALPHA *= 1.0 - smoothstep(1.0 - desv_fin, 1.0, u); }
}
"""

var _es_tinaja: bool = false
var _llenando: bool = false
var _pivote: Node3D = null               ## tinaja: gira la tinaja entera (modelo, agua de la boca) al inclinarse
var _gotas: GPUParticles3D = null        ## tinaja: gotas finas que salen hacia abajo (casi solo Y, muy poco X y Z)
var _chorro: Array = []                  ## tramos del chorro (MeshInstance3D), se enseñan de arriba abajo
var _chorro_gotas: Variant = null        ## 11.18: el chorro de gotas (GPUParticles3D) que sustituye a los cilindros, o null
var _snd_agua_cae: AudioStreamPlayer3D = null   ## 15/10 (Pablo): el agua cayendo en bucle mientras la tinaja vierte (Sfx3D); se corta en `dejar_de_verter`
var _charco: MeshInstance3D = null            ## 15/10: el charco de agua donde cae el chorro (crece al empezar a verter, se quita al dejar de verter)
var _chorro_sustituido: bool = false
var _vertido_parado: bool = false      ## 13/10: `dejar_de_verter` ya se ha llamado (puzzle resuelto)
const R_GOTAS_TINAJA: float = 0.12       ## radio visual del hilo de agua de la tinaja (u)
const CHARCO_RADIO: float = 0.3          ## 15/10 (Pablo): charco redondo donde cae el chorro, para que el agua no salga de la nada; cabe en el hueco del canal (~0,8 de ancho)
const CHARCO_ALTO: float = 0.16          ## altura sobre el suelo: justo encima del fondo del hueco del canal (FONDO_CANAL 0,11), para que no lo tape la piedra
var _punto_caida: Vector3 = Vector3.ZERO     ## local: donde cae el chorro
var _arroyo: Node3D = null               ## pivote en el punto de caída; su escala Z es lo que avanza el arroyo
var _tira: PlaneMesh = null              ## la tira del arroyo (su largo se ajusta con ajustar_arroyo)
var _tira_mi: MeshInstance3D = null
var _dist_arroyo: float = 1.0           ## trecho real (u) del chorro al borde del canal; ≤ 0,15 = el chorro cae ya dentro del canal
var _t_salp: Timer = null
static var _sombreado_caudal: Shader = null
const ENTRADA_CHORRO: float = 0.2         ## 11/10: cuánto se mete el primer tramo del chorro hacia dentro de la boca, para unirlo con el agua
const ALTO_ENTRADA_CHORRO: float = 0.04    ## y cuánto sube sobre el pico (el agua de dentro está un poco más alta que el borde por el que sale)
const ENTRADA_GOTAS: float = 0.12         ## 15/10: lo mismo para el chorro de GOTAS (menos que el de cilindros: las gotas ya tienen grosor)


static func material_caudal(por_x: bool = false, velocidad: float = 2.5, frecuencia: float = 6.0, opaco: bool = false) -> ShaderMaterial:
	if _sombreado_caudal == null:
		_sombreado_caudal = Shader.new()
		_sombreado_caudal.code = CODIGO_CAUDAL
	var m := ShaderMaterial.new()
	m.shader = _sombreado_caudal
	m.set_shader_parameter("color", COLOR_AGUA)
	m.set_shader_parameter("por_x", por_x)
	m.set_shader_parameter("opaco", opaco)
	m.set_shader_parameter("velocidad", velocidad)
	m.set_shader_parameter("frecuencia", frecuencia)
	return m


## Un tramo del chorro: cilindro fino de `a` a `b` (local), oculto hasta que le toca verse. Lo usan el tramo de entrada y los de la parábola.
func _cilindro_chorro(a: Vector3, b: Vector3) -> MeshInstance3D:
	var cil := CylinderMesh.new()
	cil.top_radius = 0.06
	cil.bottom_radius = 0.05
	cil.height = a.distance_to(b)
	cil.radial_segments = 8
	cil.rings = 1
	cil.material = material_caudal(false, 3.5, 3.0)
	var mi := MeshInstance3D.new()
	mi.mesh = cil
	mi.position = (a + b) * 0.5
	mi.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


## Punto del chorro `t` segundos después de salir por el pico (tiro parabólico).
static func punto_chorro(t: float) -> Vector3:
	return pico_inclinado() + dir_vertido() * (VUELO_Z * t) + Vector3(0.0, -0.5 * GRAVEDAD_CHORRO * t * t, 0.0)


## Dirección horizontal (local, unitaria) hacia la que se inclina y vierte.
static func dir_vertido() -> Vector3:
	var d := Vector3(INCLINA_HACIA.x, 0.0, INCLINA_HACIA.z)
	return d.normalized() if d.length() > 0.001 else Vector3(0.0, 0.0, 1.0)


## Eje de giro que baja el borde del lado `dir_vertido()` (Y × dirección: para +Z da +X, como antes).
static func eje_inclina() -> Vector3:
	return Vector3.UP.cross(dir_vertido()).normalized()


## Por dónde sale el agua con la tinaja SIN inclinar: la muesca del pico si vierte hacia delante; si no, el punto del borde de la
## boca que mira hacia donde se inclina (sobre el plano del anillo).
static func boca_vertido() -> Vector3:
	if dir_vertido().is_equal_approx(Vector3(0.0, 0.0, 1.0)):
		return BOCA_PICO
	var p: Vector3 = BOCA_CENTRO + dir_vertido() * BOCA_RADIO
	p.y = 1.396 - 0.288 * p.x - 0.095 * p.z
	return p


## Dónde queda el punto de vertido cuando la tinaja ya está inclinada (giro alrededor del pivote).
static func pico_inclinado() -> Vector3:
	var giro := Basis(eje_inclina(), deg_to_rad((INCLINA_HASTA - INCLINA_DESDE) * INCLINA_SENTIDO))
	return PIVOTE_TINAJA + giro * (boca_vertido() - PIVOTE_TINAJA)


func _montar_tinaja() -> void:
	_es_tinaja = true
	set_meta("no_ocluye_agua", true)      # 15/10: la tinaja no tapa las gotas de su propio chorro (AguaMetaballs3D.oclusion), sale de dentro de su boca
	# El modelo cuelga de un pivote en la panza para poder inclinarlo sin mover la base de piedra del suelo.
	_pivote = Node3D.new()
	_pivote.position = PIVOTE_TINAJA
	add_child(_pivote)
	if visual != null and visual.get_parent() == self:
		remove_child(visual)
		_pivote.add_child(visual)
		visual.position -= PIVOTE_TINAJA
	# El agua dentro de la boca: un disco inclinado como la boca, invisible hasta que empieza a llenarse.
	# 10/10 (Pablo): el agua de dentro NO se ve fuera de la boca. Es un disco OPACO y más estrecho que el hueco, metido por el cuello
	# por debajo del borde: lo tapan las paredes y solo se ve a través de la abertura. Se queda nivelado al inclinar (_brotar_tinaja).
	var disco := CylinderMesh.new()
	disco.top_radius = AGUA_RADIO
	disco.bottom_radius = AGUA_RADIO
	disco.height = 0.01
	disco.material = material_caudal(false, 1.0, 3.0, true)
	_agua_pila = MeshInstance3D.new()
	_agua_pila.mesh = disco
	_agua_pila.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_agua_pila.visible = false
	_pivote.add_child(_agua_pila)
	_poner_pila(0.0)
	# Chorro: ocho cilindros finos siguiendo la parábola.
	var t_fin: float = sqrt(2.0 * (pico_inclinado().y - SUELO_CHORRO) / GRAVEDAD_CHORRO)
	# 11/10 (Pablo): el chorro arrancaba en el borde del pico y no se unía con el agua de dentro de la boca (un hilo suelto). Un primer
	# tramo recto lo une: del agua, metido `ENTRADA_CHORRO` hacia dentro de la boca y a la altura del agua, hasta el pico. Sale el
	# primero (el chorro se enseña de arriba abajo).
	var desde: Vector3 = pico_inclinado() - dir_vertido() * ENTRADA_CHORRO + Vector3(0.0, ALTO_ENTRADA_CHORRO, 0.0)
	_chorro.append(_cilindro_chorro(desde, punto_chorro(0.0)))
	for i in range(8):
		var a: Vector3 = punto_chorro(t_fin * float(i) / 8.0)
		var b: Vector3 = punto_chorro(t_fin * float(i + 1) / 8.0)
		_chorro.append(_cilindro_chorro(a, b))
	var caida: Vector3 = punto_chorro(t_fin)
	caida.y = 0.0
	_punto_caida = caida + Vector3(0.0, 0.045, 0.0)      # donde toca el suelo el chorro (salpicadura); ya no hay charco dibujado
	# 15/10 (Pablo): un fondo circular de agua en el punto de caída. Sin él el chorro caía sobre la piedra seca y el agua salía «de la nada»
	# hasta que el canal (que ahora tarda ~18 s en llenarse) tenía agua. Opaco y plano, como el agua de la boca; invisible hasta que vierte.
	var disco_c := CylinderMesh.new()
	disco_c.top_radius = CHARCO_RADIO
	disco_c.bottom_radius = CHARCO_RADIO
	disco_c.height = 0.01
	disco_c.material = material_caudal(false, 1.0, 3.0, true)
	_charco = MeshInstance3D.new()
	_charco.mesh = disco_c
	_charco.position = Vector3(caida.x, CHARCO_ALTO, caida.z)
	_charco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_charco.visible = false
	add_child(_charco)
	_arroyo = Node3D.new()
	_arroyo.position = caida + Vector3(0.0, 0.05, 0.0)
	_arroyo.rotation.y = atan2(dir_vertido().x, dir_vertido().z)      # su +Z mira hacia donde vierte
	_arroyo.visible = false
	add_child(_arroyo)
	var tira := PlaneMesh.new()
	_dist_arroyo = ARROYO_HASTA - caida.dot(dir_vertido())
	var largo: float = maxf(_dist_arroyo, 0.1)    # distancia hasta el borde de la casilla, en la dirección del vertido
	tira.size = Vector2(ARROYO_ANCHO, largo)
	tira.material = material_caudal(false, 2.5, 3.0)
	var tira_mi := MeshInstance3D.new()
	tira_mi.mesh = tira
	tira_mi.position = Vector3(0.0, 0.0, largo * 0.5)     # el pivote queda en el extremo de arriba de la tira
	tira_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arroyo.add_child(tira_mi)
	_tira = tira
	_tira_mi = tira_mi
	# Gotas: un «hechizo» de agua con la velocidad casi toda en Y (hacia abajo) y muy poca en X y Z.
	_gotas = GPUParticles3D.new()
	_gotas.amount = 28
	_gotas.lifetime = 0.5
	_gotas.emitting = false
	_gotas.local_coords = true
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(dir_vertido().x * 0.25, -1.0, dir_vertido().z * 0.25)
	pm.spread = 6.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0.0, -GRAVEDAD_CHORRO, 0.0)
	_gotas.process_material = pm
	var gota := SphereMesh.new()
	gota.radius = 0.025
	gota.height = 0.05
	gota.radial_segments = 6
	gota.rings = 3
	var mg := StandardMaterial3D.new()
	mg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mg.albedo_color = Color(0.7, 0.88, 1.0, 0.9)
	mg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gota.material = mg
	_gotas.draw_pass_1 = gota
	_gotas.position = punto_chorro(0.0)
	add_child(_gotas)
	_t_salp = Timer.new()
	_t_salp.wait_time = 0.7
	_t_salp.timeout.connect(_salpicar_caida)
	add_child(_t_salp)



## 13/10: dónde toca el suelo el chorro, en coordenadas del mundo. El canal empieza su agua justo aquí (PruebaTest2._montar_canal).
func punto_caida_global() -> Vector3:
	return global_transform * _punto_caida


## 16/12/2026 (fase 0 de PRINCIPIOS_PUZLES, R1): dónde cae AHORA el chorro de esta tinaja (mundo), o INF si no vierte. Lo lee el embudo
## (`Pulsador3D` modo agua): una tinaja que vierte sobre su casilla lo llena, igual que una flecha de agua.
func vierte_en() -> Vector3:
	if not _es_tinaja or not usado or _vertido_parado or not is_inside_tree():
		return Vector3.INF
	return punto_caida_global()


## 13/10: el canal empieza donde cae el chorro, así que no hay arroyo que recorrer: el agua llega al canal en cuanto cae.
func sin_arroyo() -> void:
	_dist_arroyo = 0.0


func _salpicar_caida() -> void:
	if fx != null and is_inside_tree():
		fx.salpicadura(to_global(_punto_caida), 0.35)


## Vacía → llenándose → inclinándose → vertiendo. Una sola vez; después se queda vertiendo. `instantaneo`: sin esperas ni
## animación (al cargar una partida): la tinaja aparece ya inclinada y vertiendo.
func _brotar_tinaja(instantaneo: bool) -> void:
	if _llenando or usado:
		return
	_llenando = true
	_agua_pila.visible = true
	var angulo: float = deg_to_rad((INCLINA_HASTA - INCLINA_DESDE) * INCLINA_SENTIDO)
	var eje: Vector3 = eje_inclina()
	if instantaneo:
		_agua_pila.scale = Vector3.ONE
		_pivote.basis = Basis(eje, angulo)
		_poner_pila(1.0)       # el agua se queda nivelada y a la altura del pico
		_empezar_a_verter(true)
		return
	_agua_pila.scale = Vector3(0.15, 1.0, 0.15)
	_brillar()
	var tw: Tween = create_tween()
	tw.tween_property(_agua_pila, "scale", Vector3.ONE, T_LLENADO).set_trans(Tween.TRANS_SINE)
	tw.tween_method(_inclinar.bind(eje, angulo), 0.0, 1.0, T_INCLINA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(_empezar_a_verter.bind(false))


## Un paso (k de 0 a 1) de la inclinación: gira la tinaja entera y contragira el agua para que se quede nivelada.
func _inclinar(k: float, eje: Vector3, angulo: float) -> void:
	_pivote.basis = Basis(eje, angulo * k)
	_poner_pila(k)


## 15/10 (Pablo: «el agua debería llenar la boca» y «hay una discontinuidad» entre el agua de dentro y el chorro): el agua de dentro se
## queda a la ALTURA DEL PICO (donde nace el chorro), con la tinaja inclinada `k` de 0 a 1. Así el chorro sale del agua, sin salto, y el agua
## llena la boca hasta el borde. Se desplaza a lo largo del cuello (nunca más hondo que AGUA_PROFUNDIDAD ni más arriba que AGUA_PROFUNDIDAD_MIN)
## y se contragira para quedar nivelada.
func _poner_pila(k: float) -> void:
	var eje: Vector3 = eje_inclina()
	var angulo: float = deg_to_rad((INCLINA_HASTA - INCLINA_DESDE) * INCLINA_SENTIDO) * k
	var giro := Basis(eje, angulo)
	var n: Vector3 = BOCA_NORMAL.normalized()
	var c: Vector3 = BOCA_CENTRO - PIVOTE_TINAJA
	var objetivo_y: float = (giro * (boca_vertido() - PIVOTE_TINAJA)).y      # altura del pico con esta inclinación (relativa al pivote)
	var rn: float = (giro * n).y
	var d: float = AGUA_PROFUNDIDAD
	if absf(rn) > 0.05:
		d = clampf(((giro * c).y - objetivo_y) / rn, AGUA_PROFUNDIDAD_MIN, AGUA_PROFUNDIDAD)
	_agua_pila.position = c - n * d
	_agua_pila.quaternion = Quaternion(eje, -angulo)


## Brillo sutil de la tinaja al recibir el agua (feedback visual): sube rápido, se queda suave mientras se llena y se apaga al verter.
func _brillar() -> void:
	var tb: Tween = create_tween()
	tb.tween_method(_poner_brillo, 0.0, 1.0, T_BRILLO).set_trans(Tween.TRANS_SINE)
	tb.tween_method(_poner_brillo, 1.0, BRILLO_REPOSO, T_LLENADO).set_trans(Tween.TRANS_SINE)


func _poner_brillo(k: float) -> void:
	_pintar_emision(COLOR_BRILLO, BRILLO_PICO * k)


func _empezar_a_verter(instantaneo: bool) -> void:
	usado = true
	if vuelca and not instantaneo:
		_mojar_lado()
	if instantaneo:
		for mi in _chorro:
			(mi as MeshInstance3D).visible = true
		_arroyo.visible = true
		_arroyo.scale = Vector3.ONE
		agua_llega.emit()
	else:
		var tw: Tween = create_tween()
		for i in range(_chorro.size()):         # el chorro baja de tramo en tramo (0,05 s cada uno)
			tw.tween_callback(_ver_tramo.bind(i))
			tw.tween_interval(0.05)
		tw.tween_callback(_abrir_caudal)
		create_tween().tween_method(_poner_brillo, BRILLO_REPOSO, 0.0, T_BRILLO_FIN).set_trans(Tween.TRANS_SINE)     # el brillo se apaga
	# 13/10 (Pablo): sin salpicadura donde cae el chorro: ahí empieza el río (el agua del canal), ver punto_caida_global.
	if _charco != null and not _charco.visible:
		_charco.visible = true
		_charco.scale = Vector3(0.2, 1.0, 0.2)
		_charco.create_tween().tween_property(_charco, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	_gotas.emitting = true
	_chorro_de_gotas()
	# El sonido sale de donde CAE el agua, no de la boca de la tinaja: es donde se oye el golpe. Sin audio importado `ambiente` devuelve null y no pasa nada.
	if _snd_agua_cae == null:
		_snd_agua_cae = Sfx3D.ambiente(self, "agua_cae")
		if _snd_agua_cae != null:
			_snd_agua_cae.position = _punto_caida + Vector3(0.0, 0.4, 0.0)
	activado.emit("surtidor", "agua")


## 13/10 (Pablo): puzzle resuelto → la tinaja deja de echar agua (antes vertía para siempre). Para el chorro de gotas (o los cilindros
## si no hay agua física), el arroyo y las gotas finas. Deja la tinaja inclinada y vacía; el agua que ya está en el canal NO se toca (la
## decide la maqueta). Idempotente; solo hace algo en una tinaja que está vertiendo. Lo llama la maqueta, pero es público para el Juego.
func dejar_de_verter() -> void:
	_humedad_visual = 1.0
	set_process(true)
	if not _es_tinaja or _vertido_parado:
		return
	_vertido_parado = true
	Sfx3D.parar(_snd_agua_cae)
	_snd_agua_cae = null
	if _charco != null:
		_charco.visible = false
	if not usado:          # puzzle resuelto antes de regarla: queda bloqueada, ya no vierte nunca (`brotar` sale si `usado`)
		usado = true
		return
	if _chorro_gotas != null:
		var maqueta: Node = get_parent()
		while maqueta != null and not maqueta.has_method("parar_chorro_agua"):
			maqueta = maqueta.get_parent()
		if maqueta != null:
			maqueta.call("parar_chorro_agua", _chorro_gotas)
		_chorro_gotas = null
	for mi in _chorro:
		(mi as MeshInstance3D).visible = false
	_arroyo.visible = false
	_gotas.emitting = false
	if _agua_pila != null:
		_agua_pila.visible = false


## Enseña el tramo `i` del chorro de cilindros, salvo que lo haya sustituido el chorro de gotas (11.18).
func _ver_tramo(i: int) -> void:
	if not _chorro_sustituido and i < _chorro.size():
		(_chorro[i] as MeshInstance3D).visible = true


## 11.18 (Pipeline): si la maqueta tiene agua con física, el chorro de la tinaja es de GOTAS fundidas (AguaMetaballs3D.chorro_fisico) con tantas
## gotas como caudal echa el surtidor (`Surtidor3D.CAUDAL_TINAJA`), en vez de los cilindros finos de arriba, que se ocultan. Sale del pico,
## con la X y la Y de la boca al punto de caída. Sin agua física (u otro nivel) no cambia nada.
func _chorro_de_gotas() -> void:
	var maqueta: Node = get_parent()
	while maqueta != null and not maqueta.has_method("chorro_agua"):
		maqueta = maqueta.get_parent()
	if maqueta == null or not is_inside_tree():
		return
	# 15/10 (Pablo: «mira la discontinuidad»): las gotas nacen METIDAS `ENTRADA_GOTAS` hacia dentro de la boca y a la altura del agua de dentro,
	# no en el borde: así el chorro cruza el borde y se une con el agua de la boca (como hacía el primer tramo de cilindros). Se alarga `x` y `y`
	# lo mismo que se retrasa el origen, así el punto de caída es el de siempre.
	var pico: Vector3 = to_global(punto_chorro(0.0) - dir_vertido() * ENTRADA_GOTAS + Vector3(0.0, ALTO_ENTRADA_CHORRO, 0.0))
	var dir_g: Vector3 = (global_transform.basis * dir_vertido()).normalized()
	var t_fin: float = sqrt(2.0 * (pico_inclinado().y - SUELO_CHORRO) / GRAVEDAD_CHORRO)
	var x: float = VUELO_Z * t_fin + ENTRADA_GOTAS
	var y: float = to_global(punto_chorro(0.0)).y + ALTO_ENTRADA_CHORRO - to_global(_punto_caida).y
	_chorro_gotas = maqueta.call("chorro_agua", pico, dir_g, x, y, R_GOTAS_TINAJA, -1.0, Surtidor3D.CAUDAL_TINAJA, false)
	if _chorro_gotas == null:
		return
	for mi in _chorro:
		(mi as MeshInstance3D).visible = false
	_gotas.emitting = false
	_chorro_sustituido = true


## El agua llega al suelo y el arroyo avanza hacia el canal (sin charco: el canal ya es el agua que se ve). Sin simulación: solo el
## tiempo y la escala. Al terminar el arroyo emite `agua_llega`: ahí empieza a llenarse el canal.
func _abrir_caudal() -> void:
	if _dist_arroyo <= 0.15:         # el chorro cae ya en el canal: nada que recorrer, el canal empieza ahora
		agua_llega.emit()
		return
	_arroyo.visible = true
	_arroyo.scale = Vector3(1.0, 1.0, 0.02)
	var tw: Tween = _arroyo.create_tween()
	tw.tween_property(_arroyo, "scale:z", 1.0, clampf(_dist_arroyo / VEL_ARROYO, 0.15, T_CAUDAL)).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(agua_llega.emit)


## --- Tinaja que la tierra vuelca (15/12/2026) ---
## Con `vuelca` (clave `vuelca=si` de la pieza `tinaja`), un golpe de tierra GIRA la tinaja para que vierta hacia donde iba el golpe (norte, este, sur u oeste).
## Solo mientras no vierte: una vez regada, vierte hacia donde mire. Si el mapa le dice qué lados tienen cauce (`lados_vertido`), no se deja girar hacia un
## lado sin cauce: tiembla y avisa, así el puzle no puede quedarse sin solución. Es la misma pieza, girada entera (sin deformar).
const LADOS: Dictionary = {"n": Vector2i(0, -1), "e": Vector2i(1, 0), "s": Vector2i(0, 1), "o": Vector2i(-1, 0)}
var vuelca: bool = false
var lado: String = ""                    ## hacia dónde vierte ahora (lo pone `fijar_lado` al enlazar la pieza y cada vuelco)
var lados_vertido: Array = []            ## Vector2i de los lados con cauce (vacío = cualquiera)
var vuelcos: int = 0
var vuelcos_rechazados: int = 0


static func nombre_lado(d: Vector2i) -> String:
	for k in LADOS:
		if LADOS[k] == d:
			return k
	return ""


## El lado (casilla vecina) hacia el que vierte la tinaja según su giro actual.
func lado_de_vertido() -> Vector2i:
	var d: Vector3 = (global_transform.basis if is_inside_tree() else transform.basis) * dir_vertido()
	return Vector2i(signi(roundi(d.x)), 0) if absf(d.x) >= absf(d.z) else Vector2i(0, signi(roundi(d.z)))


func fijar_lado() -> void:
	lado = nombre_lado(lado_de_vertido())


## 15/12 (mejora de la idea «tinaja que vuelca», aceptada por Pablo): al verter, el agua cae en la casilla del lado al que mira: la deja mojada,
## le da el agua a lo reactivo que haya allí (apaga un brasero o un seto en llamas) y moja y apaga a los enemigos que estén en ella.
const MOJA_ENEMIGO_S: float = 4.0
var mojados: int = 0                     ## enemigos mojados al verter (las pruebas)
var apagados: int = 0                    ## reactivos que ardían y recibieron el agua


func _mojar_lado() -> void:
	if not is_inside_tree():
		return
	var d: Vector2i = LADOS[lado] if LADOS.has(lado) else lado_de_vertido()
	var c: Vector2i = celda + d
	if Terreno3D.estados != null and Terreno3D.en_mapa(c) and not Terreno3D.es_agua(c):
		Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, true)
	var agua: RuneData = load("res://nucleo/water_rune.tres") as RuneData
	for n in get_tree().get_nodes_in_group(GRUPO_REACTIVO):
		if n == self or not (n is Reactivo3D) or not is_instance_valid(n) or not (n as Node).is_inside_tree():
			continue
		var o: Reactivo3D = n
		if Terreno3D.celda_de(o.global_position) != c or agua == null or not o.spell_reacts(agua):
			continue
		if o.estado == EstadoObj.ARDIENDO or o.esta_ardiendo():
			apagados += 1
		o.on_spell_hit(agua, Vector3(float(d.x), 0.0, float(d.y)))
	for e in get_tree().get_nodes_in_group("combate3d"):
		if e is Combate3D and is_instance_valid(e) and not (e as Combate3D).muerto and Terreno3D.celda_de((e as Combate3D).global_position) == c:
			var en: Combate3D = e
			if not en.arde_siempre:
				en.quemando = 0
			en.mojado = maxf(en.mojado, MOJA_ENEMIGO_S)
			mojados += 1


## ¿Giraría la tinaja con un golpe hacia `direccion`? (sin dirección conocida, sí: no se puede descartar).
func _giraria(direccion: Vector3) -> bool:
	if absf(direccion.x) < 0.01 and absf(direccion.z) < 0.01:
		return true
	var q: Vector2i = Vector2i(signi(roundi(direccion.x)), 0) if absf(direccion.x) >= absf(direccion.z) else Vector2i(0, signi(roundi(direccion.z)))
	var actual: Vector2i = LADOS[lado] if LADOS.has(lado) else lado_de_vertido()
	return q != actual and (lados_vertido.is_empty() or lados_vertido.has(q))


## Gira la tinaja para que vierta hacia `direccion` (la del golpe). Devuelve si ha girado.
func volcar_hacia(direccion: Vector3) -> bool:
	if not _es_tinaja or usado or _llenando:
		return false
	if absf(direccion.x) < 0.01 and absf(direccion.z) < 0.01:
		return false
	var q: Vector2i = Vector2i(signi(roundi(direccion.x)), 0) if absf(direccion.x) >= absf(direccion.z) else Vector2i(0, signi(roundi(direccion.z)))
	if visual != null and is_inside_tree():
		preload("res://presentacion/feedback_objeto_3d.gd").sacudir(visual, 0.05)
	var actual: Vector2i = LADOS[lado] if LADOS.has(lado) else lado_de_vertido()
	if q == actual:
		return false
	if not lados_vertido.is_empty() and not lados_vertido.has(q):
		vuelcos_rechazados += 1
		var lanz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
		if lanz != null and lanz.has_method("avisar"):
			lanz.call("avisar", "Por ese lado no hay cauce")
		return false
	var giro: float = wrapf(atan2(float(q.x), float(q.y)) - atan2(float(actual.x), float(actual.y)), -PI, PI)
	lado = nombre_lado(q)
	vuelcos += 1
	if is_inside_tree():
		Sfx.play(self, "tierra")
		create_tween().tween_property(self, "rotation:y", rotation.y + giro, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		rotation.y += giro
	volcada.emit(lado)
	return true


## --- Puente y placa ---

func tender() -> void:
	if tipo != "puente" or usado:
		return
	usado = true
	_plegado = false
	var tw := create_tween()
	tw.tween_property(self, "rotation:z", 0.0, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(fx.chispazo.bind(global_position + Vector3(S * 0.5, 0.3, 0.0), "rayo"))
	activado.emit("puente", "")



## Algo con peso encima: se hunde y se queda (una vez, como en el 2D).
func pesar() -> void:
	if tipo != "placa" or usado:
		return
	usado = true
	_cedida = false
	var tw := create_tween()
	tw.tween_property(visual, "position:y", _y_placa - HUNDE_PLACA, 0.2)
	_pintar_emision(Color(0.5, 0.9, 0.6), 0.6)
	fx.chispazo(global_position + Vector3(0.0, 0.2, 0.0), "agua")
	activado.emit("placa", "")


## 13/12 (Pablo, revisión de reactivos: «revisar la reactividad al pisado»). La jugadora NO pesa bastante para hundir la placa de PESO (el puzle es traerle
## algo que pese: Bosque_02), pero pisarla ya no es mudo: mientras está encima la placa CEDE un poco y se tiñe tenue; al bajarse vuelve. No emite nada.
## Medido (exp_reactivos_a.gd): el modelo descansaba en y local −0,195, con el disco del centro bajo la hierba (solo se veía el aro), y al «hundirse» iba a −0,06 ABSOLUTO,
## es decir, SUBÍA 13 cm. Ahora descansa en −0,085 (aro, musgo y disco a la vista), cede a −0,105 con la jugadora y se hunde a −0,125 con peso
## (aún a la vista: a −0,155 la hierba ya la tapa casi entera, foto del 14/12).
const ALZA_PLACA: float = 0.11
const CEDE_PLACA: float = 0.02
const HUNDE_PLACA: float = 0.04
var _y_placa: float = 0.0
var _cedida: bool = false
var cedida: bool:
	get: return _cedida

func _ceder_placa(si: bool) -> void:
	if si == _cedida or visual == null or usado:
		return
	_cedida = si
	var tw := create_tween()
	tw.tween_property(visual, "position:y", _y_placa - (CEDE_PLACA if si else 0.0), 0.12)
	_pintar_emision(Color(0.5, 0.9, 0.6), 0.2 if si else 0.0)
	if si:
		Sfx.play(self, "placa_hunde", 0.0, -8.0)


func _jugadora_encima() -> bool:
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), null) if is_inside_tree() else null
	if j == null:
		return false
	var d: Vector3 = j.global_position - global_position
	return absf(d.x) <= S * 0.45 and absf(d.z) <= S * 0.45 and absf(d.y) < 1.0


func _physics_process(delta: float) -> void:
	if _vaiven.size() > 1:
		_mover_vaiven(delta)         # 28/11: solo los braseros con `ruta` (el resto no entra aquí)
		if tipo != "placa":
			return                   # lo de abajo es de la placa (el brasero no monitoriza áreas: get_overlapping_* daría error)
	if usado:
		set_physics_process(false)
		return
	for a in get_overlapping_areas():
		if a.is_in_group(GRUPO_PESO):
			pesar()
			return
	for b in get_overlapping_bodies():
		if b.is_in_group(GRUPO_PESO):
			pesar()
			return
	_ceder_placa(_jugadora_encima())


## 22/12/2026 (se distinguía poco entre los helechos): el seto seco, más pajizo y con hojas ocres en las ramas y a sus pies (`objetos/hojarasca_seto_3d.gd`).
const PAJIZO: Color = Color(1.12, 1.02, 0.8)      ## multiplica el color del modelo
const HOJARASCA = preload("res://objetos/hojarasca_seto_3d.gd")
var _hojarasca: MeshInstance3D = null


func _montar_hojarasca() -> void:
	if visual == null or not HOJARASCA.ACTIVA or not is_inside_tree():
		return
	for m in _mats:
		m[1] = (m[1] as Color) * PAJIZO
	_pintar_tinte(0.0)
	_hojarasca = HOJARASCA.new()
	add_child(_hojarasca)
	_hojarasca.call("preparar", visual, celda.x * 7 + celda.y * 13)


## --- Materiales: cada objeto trae sus copias, para tintar uno sin tocar a los demás ---

func _recoger_materiales() -> void:
	if visual == null:
		return
	var mallas: Array[Node] = visual.find_children("*", "MeshInstance3D", true, false)
	if visual is MeshInstance3D: mallas.append(visual)
	for n in mallas:
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		var originales: Array[Material] = []
		for s in mi.mesh.get_surface_count(): originales.append(mi.get_active_material(s))
		mi.material_override = null   # si queda puesto, tapa las copias de superficie y su disolución
		for s in range(mi.mesh.get_surface_count()):
			var mat: Material = originales[s]
			if mat is StandardMaterial3D:
				var copia: Material = (mat as StandardMaterial3D).duplicate() as Material
				copia = Ocluso3D.convertir(copia)      # con el círculo de transparencia del jugador (si está activo)
				Ocluso3D.poner_caja(copia, mi.mesh)    # V6: la altura de la malla, para que el frente del quemado suba por ella
				mi.set_surface_override_material(s, copia)
				_mats.append([copia, Ocluso3D.color_de(copia)])
			elif Ocluso3D.es_comun(mat):
				var copia: Material = mat.duplicate()
				mi.set_surface_override_material(s,copia)
				_mats.append([copia,Ocluso3D.color_de(copia)])
			else:
				mi.set_surface_override_material(s,mat)
	for n in visual.find_children("*", "SpriteBase3D", true, false):
		_sprites.append([n, (n as SpriteBase3D).modulate])
	if visual is SpriteBase3D:
		_sprites.append([visual, (visual as SpriteBase3D).modulate])


## Tinta todo hacia `hacia` (multiplicando el color original): k = 0 sano … 1 el tinte.
func _pintar_tinte(k: float, hacia: Color = APAGADO) -> void:
	for m in _mats:
		Ocluso3D.poner_color(m[0] as Material, (m[1] as Color).lerp((m[1] as Color) * hacia, k))
	for s in _sprites:
		(s[0] as SpriteBase3D).modulate = (s[1] as Color).lerp((s[1] as Color) * hacia, k)


func _pintar_emision(c: Color, energia: float) -> void:
	for m in _mats:
		Ocluso3D.poner_emision(m[0] as Material, c, energia * mult_emision)


## Lleva el chamuscado (combustibles) o el brillo (tótem) a `destino` en FUNDIDO s.
func _animar_k(destino: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_poner_k, _k, destino, FUNDIDO)


func _poner_k(k: float) -> void:
	_k = k
	if tipo == "totem":
		_pintar_emision(COLOR_ELEMENTO.get(elemento, Color.WHITE), 1.2 * k)
	elif _hay_comun():
		_poner_quemado(k)
	else:
		_pintar_tinte(k, CHAMUSCADO)


## V6: ¿hay algún material común de Ocluso3D en este objeto (y el interruptor está puesto)? Si no, todo se dibuja como antes de V6.
func _hay_comun() -> bool:
	if not Ocluso3D.usar_quemado_disolver:
		return false
	for m in _mats:
		if Ocluso3D.es_comun(m[0] as Material):
			return true
	return false


## `quemado` 0..1 en los materiales comunes; lo que no lo es (sprites, materiales transparentes) conserva el tinte uniforme de antes.
func _poner_quemado(v: float) -> void:
	_quemado_v = v
	if _hojarasca != null:
		_hojarasca.call("tostar", v)
	for m in _mats:
		if Ocluso3D.es_comun(m[0] as Material):
			Ocluso3D.poner_quemado(m[0] as Material, v)
		else:
			Ocluso3D.poner_color(m[0] as Material, (m[1] as Color).lerp((m[1] as Color) * CHAMUSCADO, v))
	for s in _sprites:
		(s[0] as SpriteBase3D).modulate = (s[1] as Color).lerp((s[1] as Color) * CHAMUSCADO, v)


func _poner_disolver(v: float) -> void:
	_disolver_v = v
	if _hojarasca != null:
		_hojarasca.visible = v < 0.35
	for m in _mats:
		Ocluso3D.poner_disolver(m[0] as Material, v)


func _crear_luz(c: Color, energia: float, rango: float, p: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energia
	l.omni_range = rango
	l.position = p
	l.shadow_enabled = false
	add_child(l)
	return l

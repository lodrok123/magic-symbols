class_name GlifoSuelo
extends Node3D

## ᛒ SUELO (18/11/2026, diseño de Pablo). Un hechizo con el glifo `suelo` no viaja: se PLANTA en la casilla del suelo (`Hechizo.suelo`), y qué hace depende
## del ELEMENTO y de lo que haya en esa casilla. La decisión es `decidir_materia(materia, casilla)` (`decidir(elemento, casilla)` es su envoltorio por nombre); todo lo que se pisa, ralentiza o explota es lógica del juego
## (terreno, Combate3D, `Lanzador3D._golpear`) y lo que se ve lo pone `GlifoSueloVfx` (que no decide nada).
## 26/12/2026 · LA TABLA ES POR PROPIEDADES (`Materia`), no por nombre, para que todo elemento (y los que vengan) tenga fila: sólido y frío (hielo) · sólido denso (tierra) · lo demás, que no se sostiene solo.
## Con las 8 runas de hoy da lo mismo que la tabla por nombre de antes. Lo de abajo se lee con los ejemplos de hoy.
##
##   HIELO · casilla de AGUA (líquida, no helada ya)  →  PLATAFORMA DE HIELO: el agua se hiela (`AguaSim3D.helar`, el hielo de siempre) y se pisa mientras dura el hechizo (`persiste` + `permanencia`: 6 s el hielo).
##                                                        Se dibuja con la placa ya hecha (`HieloToy.Figura.SUELO`). Al acabar el tiempo el hielo se suelta solo y el agua vuelve (camino de siempre: `Lanzador3D._derretir`).
##          · cualquier otra casilla de suelo         →  CAPA DE ESCARCHA: hace PATINAR (`Combate3D.patinar`) a los enemigos pequeños y medianos (masa ≤ `Combate3D.MASA_MAX_PATINA`), no a los grandes.
##   TIERRA · casilla de VACÍO (hueco, foso)          →  PLATAFORMA DE TIERRA: la losa de siempre (`Lanzador3D.levantar_plataforma_tierra`), que se pisa mientras dura (`persiste` + `permanencia`: 8 s la tierra).
##          · casilla de AGUA                         →  NADA (la tierra no cuaja: se rechaza antes de cobrar). Salvo las POZAS de la Coca (28/11): tierra + suelo + flecha tiende una losa sobre la poza que alcanza (`plan_tramo`).
##          · cualquier otra casilla de suelo         →  (7/12/2026, Pablo) ESCALÓN PISABLE quieto: el que hacía la tierra sola hasta hoy (`Lanzador3D.levantar_plataforma_tierra`, `ALTO_PLATAFORMA_TIERRA`, pesa en placas). Antes era una
##                                                        CAPA DE TIERRA que ralentizaba; esa capa (`Caso.CAPA_TIERRA`: RALENTIZA con `Combate3D.lento`) queda solo en el TRAMO (tierra + suelo + flecha).
##   DEMÁS elementos (fuego, agua, rayo, magma, viento, naturaleza) →  TRAMPA de un solo uso: un símbolo discreto en el suelo. Cuando un ENEMIGO entra en su casilla se ilumina con el color del elemento y
##                                                        EXPLOTA (`RADIO_TRAMPA_CAS` casillas): el golpe del hechizo (`Lanzador3D._golpear` → `Combate3D.golpe`, con su daño y su estado) a lo que haya, y desaparece. Sin pisar,
##                                                        se va a los `TRAMPA_VIDA_S` s (+ la `permanencia` que sume el hechizo).
## Sobre el vacío o el agua (sin ser plataforma) no se planta nada que no se pueda sostener: no hay trampa ni capa ahí. Un hechizo con ᛒ ignora el resto de formas (barrera, líneas…): ᛒ manda.
## 28/11/2026 (Pablo: «todos los hechizos de base nacen de la jugadora; para que nazca en otro lado tendrías que usar posición»): el suelo se planta en la CASILLA DE LA JUGADORA (a sus pies); solo con el glifo
## `posicion` se planta en la casilla apuntada (con los rechazos de alcance y línea libre de posición). La regla por casilla (`decidir`) no cambia.
## TIERRA + SUELO + FLECHA («suelo + tierra + mover crea suelo pisable en una dirección»): `plan_tramo` tiende suelo desde la casilla de la jugadora (o la apuntada, con posición) en la dirección apuntada (eje dominante, como
## `Lanzador3D.celdas_plataforma_tierra`): las `TRAMO_BASE_CAS` casillas siguientes + 1 por cada línea (cualquier orientación), con tope `TRAMO_MAX_CAS`. En cada casilla manda `decidir`: vacío → losa pisable a la cota del borde,
## suelo firme → capa de tierra que ralentiza, agua o pared → el tramo se corta ahí. La casilla de la jugadora tiene que ser suelo firme (el suelo nace de tierra que existe). Con hielo la flecha se ignora (cuestión abierta).
## 26/12/2026 · EL REGUERO («Suelo = el elemento se queda en la casilla; la Flecha dice hacia dónde avanza»): con un elemento de «lo demás» (fuego, agua, rayo…), Suelo + Flecha planta la TRAMPA de siempre en cada casilla de una
## fila que sale de la jugadora (su casilla no; con Posición, desde la casilla apuntada, que sí cuenta) hacia donde apunta: `REGUERO_BASE_CAS` + 1 por línea, tope `REGUERO_MAX_CAS`; se corta en agua, vacío, pared, cambio de altura o borde del mapa. Crece como el tramo
## (`TRAMO_PASO_S`) y todo el reguero cuenta como UN suelo para `MAX_VIVOS`. Interruptor: `REGUERO` (false = la flecha se ignora y sale una trampa a los pies, como antes).
## 26/12/2026 · SUELO DE VERDAD («la casilla viva es su elemento, quieto en la casilla»): al nacer, la trampa TOCA su casilla como un hechizo de ese elemento, y mientras vive reacciona al contrario. La de agua deja
## la casilla mojada (sin echar agua a la simulación: el suelo se mantiene legible) y conduce el Pulso (`Pulso3D.charcos`) hasta que se seca; la que calienta prende SU casilla de hierba sin contagiar y el agua la apaga con vapor.
## Interruptor: `SUELO_REAL` (false = la trampa es solo un dibujo que explota, como antes).
## 27/12/2026 · LA ESCALERA (MS-1038, Pablo): tierra + suelo + flecha + `altura` (n veces) levanta peldaños de tierra hacia donde se apunta: cada ᛏ es un peldaño, un escalón (`Lanzador3D.ALTO_PLATAFORMA_TIERRA`, 0,52 u) más
## alto que el anterior, así que se sube ANDANDO (`Jugador3D.TOLERANCIA_SUELO` = 0,55; el salto no se toca). Tope `ESCALERA_MAX_PELDANOS` (dos niveles). Cada línea añade una casilla de RELLANO llano a la altura del último
## peldaño (tope `ESCALERA_MAX_CAS`). Cada peldaño son escalones de 0,52 APILADOS (no se estira ninguna pieza). Donde el suelo ya está a esa cota (una cornisa +1 frente al peldaño 2) no se construye y se sigue; agua, lava, pared,
## casilla ocupada, otra plataforma o un suelo que baja cortan la escalera. Sigue siendo un tramo (`es_tramo`): crece igual y caduca igual. No abre la ventana de la losa que te lleva. Interruptor: `ESCALERA` (false = el tramo llano de antes).
## Lo plantado vive en `Lanzador3D._suelos` (como mucho `MAX_VIVOS`: al pasarse se retira lo más antiguo) y avanza con `Lanzador3D._avanzar_caducidades`.

enum Caso { NADA, PLATAFORMA_HIELO, CAPA_HIELO, PLATAFORMA_TIERRA, CAPA_TIERRA, TRAMPA }
const NOMBRES_CASO: PackedStringArray = ["nada", "plataforma_hielo", "capa_hielo", "plataforma_tierra", "capa_tierra", "trampa"]
const CASO_HUNDE: int = 101                    ## 19/12/2026 (tierra_identidad, lámina 0): paso del tramo sobre agua: la losa se hunde (`TierraHundida`) y el tramo acaba ahí
const CASO_PELDANO: int = 102                  ## 27/12 (MS-1038): paso de la escalera (`plan_escalera`): apila escalones de `desde` a `hasta`; fuera de `Caso` como los dos de abajo
const CASO_LAVA: int = 100                    ## 18/12 (MS-480): paso del tramo sobre una casilla de lava (`Lava3D.cubrir_con_tierra`); fuera de `Caso` para no mover NOMBRES_CASO

const MAX_VIVOS: int = 6                       ## trampas, capas y placas de hielo vivas a la vez (el suelo se mantiene legible). Un TRAMO de tierra (suelo + flecha) cuenta como UNO (sus capas comparten `grupo`); las losas no cuentan, como siempre
const TRAMO_BASE_CAS: int = 2                  ## casillas que cubre tierra + suelo + flecha sin líneas (28/11, Pablo)
const TRAMO_MAX_CAS: int = 8                   ## tope del tramo (2 + hasta 6 líneas): un puente de 8 casillas ya cruza cualquier precipicio que genera el mapa (`ancho_precipicio` ≤ 5)
## 26/12/2026 · interruptor de prototipo del REGUERO (como `GlifoSueloVfx.CASILLA_VIVA`): con false, fuego o agua + suelo + flecha hacen lo de antes (la flecha se ignora: una trampa a los pies).
static var REGUERO: bool = true
const REGUERO_BASE_CAS: int = 2                ## 26/12/2026: casillas del reguero sin líneas (las mismas que el tramo de tierra, para que la flecha se lea igual)
const REGUERO_MAX_CAS: int = 5                 ## 26/12/2026: tope del reguero (2 + hasta 3 líneas): más corto que el tramo por legibilidad del suelo, que son trampas encendidas
## 27/12/2026 · interruptor de prototipo de la ESCALERA (ver la cabecera): con false, `altura` no hace nada con Suelo (el tramo llano de siempre).
static var ESCALERA: bool = true
const ESCALERA_MAX_PELDANOS: int = 4           ## 27/12/2026: cuatro peldaños de 0,52 = 2,08 u, unos dos niveles (2,07)
const ESCALERA_MAX_CAS: int = 6                ## 27/12/2026: tope de casillas de la escalera (peldaños + rellano)
const ESCALERA_VIDA_POR_PELDANO_S: float = 2.0 ## 27/12/2026: lo que cada peldaño alarga la vida de TODA la escalera (la tierra dura 8 s: con cuatro peldaños, 16 s). Toda caduca a la vez
## 26/12/2026 · interruptor de prototipo del SUELO DE VERDAD (ver la cabecera): con false, todo como antes.
static var SUELO_REAL: bool = true
## 27/12/2026 (MS-1018) · interruptor de prototipo: fuego, agua… + Suelo + una raya (sin flecha) planta una FILA de casillas vivas: el Haz hacia delante (como el reguero) y el Muro de través. 31/12/2026, Pablo: aceptado y encendido en la ruta. El interruptor se queda para comparar.
static var FILA_CON_RAYA: bool = true
## 27/12/2026 (MS-1018) · interruptor de prototipo: la trampa con Pulso (ᚱ) suelta su onda desde su casilla al explotar. Apagado de serie (antes el Pulso no hacía nada en una trampa).
static var PULSO_AL_SALTAR: bool = false
## 31/12/2026 (Pablo: «Flecha mueve el suelo; Haz y Muro le dan forma») · ENCENDIDO DE SERIE: Pablo jugó ese día sus cuatro salas y lo aceptó. Suelo + Flecha AVANZA (`SueloAvanza`), y Suelo + Haz o Muro sin
## flecha da la forma quieta (fuego, agua… una fila; tierra un tramo, el Muro de través). Manda sobre `REGUERO` y `FILA_CON_RAYA`. La escalera, el hielo, Suelo solo y Posición sin flecha no cambian.
## El interruptor se queda para comparar: apagado, el reguero y el puente quietos de antes.
static var SUELO_AVANZA: bool = true
const REAL_FUEGO_CONTAGIA: bool = false        ## 26/12/2026: la casilla viva que prende hierba arde SOLA («el elemento se queda en la casilla»); true = el fuego salta a las vecinas como cualquier otro
const REAL_TIC_S: float = 0.25                 ## 26/12/2026: cada cuánto mira la casilla viva su suelo (¿la han secado?, ¿la han mojado?)
const QUIMICA_AGUA = preload("res://mundo/quimica_agua_3d.gd")
const FASE_PRENDIENDO: int = 2                 ## `PruebaTest2.Fase.PRENDIENDO` (sin class_name; como `ReaccionesSuelo3D.FASE_ARDIENDO`)
## 28/11 (ronda 4, de la referencia que pasó Pablo en vídeo): el tramo NO sale de golpe, CRECE casilla a casilla desde la jugadora, como un frente: la casilla i sale a los `i × TRAMO_PASO_S` s del lanzamiento (la 0, al
## instante), con el reloj del juego (`Lanzador3D._avanzar_caducidades`: una cola de tramos, sin timers sueltos). Cada losa es su propia pieza, EMERGE desde abajo en `TRAMO_EMERGE_S` s y se pisa desde que se asienta,
## cuando suelta un impacto de tierra (anillo + cascotes: `ImpactoTierraToy` GOLPE); por delante del frente corre una nubecilla de polvo. Duración: cada losa dura lo de siempre CONTADO DESDE QUE SE ASIENTA, así que se
## deshacen en el mismo orden en que salieron (por detrás de la jugadora). Sonido: uno al lanzar y otro al asentarse la última (no uno por losa). Un tramo cuenta como UNO para `MAX_VIVOS`. La previsión sigue pintando todas
## las casillas de una vez (es el aviso). Al llegarle el turno a una casilla se vuelve a mirar si se puede (`paso_tramo`): si entretanto ya no cabe, el resto del tramo se corta.
const TRAMO_PASO_S: float = 0.15               ## retardo entre una casilla del tramo y la siguiente (la referencia: ~0,15-0,18 s por casilla)
const TRAMO_EMERGE_S: float = 0.25             ## lo que tarda una losa en subir y asentarse (hasta entonces no se pisa)
const RELLENO_SIMA_MIN_S: float = 8.0          ## 19/12 (tierra_identidad F2): lo menos que dura la losa con que la piedra o el muro de tierra rellenan una sima (da tiempo a cruzar andando)
const TRAMPA_VIDA_S: float = 20.0             ## lo que espera una trampa sin que nadie la pise
const HumoToy = preload("res://presentacion/vfx/toy/humo_toy.gd")
const VIDA_MIN_S: float = 1.0                  ## una plataforma o capa dura al menos esto (aunque la runa no traiga `persiste`)
const RADIO_TRAMPA_CAS: float = 1.0            ## radio (casillas) de la explosión de la trampa
const LENTO_CAPA_S: float = 0.35               ## `lento` que deja la capa de tierra a quien la pisa (se renueva mientras sigue encima)
const GRACIA_HIELO_S: float = 0.3              ## la placa de hielo no mira si el agua sigue helada hasta pasado esto (la simulación avisa en el siguiente fotograma)
const T_RETIRA_S: float = 1.2                  ## lo que tarda en liberarse el dibujo tras retirar (da tiempo a la rotura de la placa de hielo)

var caso: int = Caso.NADA
var celda: Vector2i = Vector2i.ZERO
var elemento: String = ""
var hechizo: Hechizo = null
var lanz: Lanzador3D = null
var color: Color = Color.WHITE
var vida: float = 0.0                          ## s que dura en total
var resta: float = 0.0                         ## s que le quedan
var activo: bool = true                        ## vivo (false: gastado, caducado, deshecho o desalojado). Lo que no está activo ya no hace nada
var disparada: bool = false                    ## trampa que ha explotado
var grupo: int = 0                             ## 0 = suelo suelto; ≠ 0 = capas de un mismo tramo (cuentan como un solo suelo para `MAX_VIVOS`)
static var _grupos_creados: int = 0
var _t: float = 0.0
var _vfx: Node3D = null
var _lado_m: float = 0.0
var _prev: Dictionary = {}                     ## instance_id del enemigo -> su posición en el último paso (de ahí sale hacia dónde iba)
var _charco: bool = false                      ## 26/12/2026: esta casilla viva sostiene un charco en `Pulso3D.charcos`
var _teme_agua: bool = false                   ## 26/12/2026: casilla viva que calienta: el agua la apaga
var _t_real: float = 0.0                       ## 26/12/2026: reloj de la mirada a su suelo (`REAL_TIC_S`)


# ---------------------------------------------------------------------------------------------------------------- la regla

## ¿Qué pasa con este elemento sobre esta casilla? Una de `Caso`. Estática: se mide sin lanzador. 26/12/2026: envoltorio por NOMBRE de `decidir_materia` (un nombre desconocido cae en la fila «lo demás»).
static func decidir(elemento_: String, c: Vector2i) -> int:
	return decidir_materia(_materia_de_nombre(elemento_), c)


## 26/12/2026 · LA REGLA, por PROPIEDADES (`Materia`) y no por nombre: así cualquier elemento, también uno nuevo, tiene fila sin tocar código.
static func decidir_materia(m: Dictionary, c: Vector2i) -> int:
	if not Terreno3D.en_mapa(c):
		return Caso.NADA
	var agua: bool = Terreno3D.es_agua(c)                  # líquida y no helada (el hielo físico no cuenta como agua)
	var vacio: bool = Terreno3D.es_vacio(c) or (Terreno3D.es_hueco_cauce(c) and not agua)
	if Materia.es_solido(m) and Materia.enfria(m):         # sólido y frío (hielo): hiela el agua o escarcha el suelo
		if agua:
			return Caso.PLATAFORMA_HIELO
		return Caso.NADA if vacio else Caso.CAPA_HIELO
	if Materia.golpea(m):                                  # sólido denso (tierra): losa sobre el vacío, capa o escalón en firme
		if agua:
			return Caso.NADA
		return Caso.PLATAFORMA_TIERRA if vacio else Caso.CAPA_TIERRA
	return Caso.NADA if (agua or vacio) else Caso.TRAMPA    # lo demás no se sostiene solo: trampa en suelo firme


## 26/12/2026: la materia de un elemento por su nombre, sacada de la runa de siempre (el registro nombre → .tres es `Lanzables.RUNAS`). Sin runa con ese nombre, materia neutra: cae en «lo demás».
static func _materia_de_nombre(elemento_: String) -> Dictionary:
	if Lanzables.RUNAS.has(elemento_):
		return Materia.de(load(String(Lanzables.RUNAS[elemento_])) as RuneData)
	return Materia.de(null)


## El color con que se ve el elemento (el del juego: `Combate3D.COLORES`; magma y naturaleza, el de su runa).
static func color_de(h: Hechizo) -> Color:
	return Combate3D.COLORES.get(h.elemento, h.color) as Color


## Segundos que dura lo plantado: la trampa espera `TRAMPA_VIDA_S` + la permanencia del hechizo; una plataforma o una capa, lo que dura el hechizo (`persiste` + `permanencia`).
static func vida_de(caso_: int, h: Hechizo) -> float:
	if caso_ == Caso.TRAMPA:
		return TRAMPA_VIDA_S + h.permanencia
	return maxf(h.persiste + h.permanencia, VIDA_MIN_S)


## La casilla donde se planta: la de la JUGADORA (28/11, Pablo), o la apuntada (`origen`) solo si el hechizo lleva `posicion`.
static func celda_de_plantar(lanzador: Lanzador3D, h: Hechizo, origen: Vector3) -> Vector2i:
	if h.glifos.has("posicion") or lanzador == null or lanzador.jugador == null:
		return Terreno3D.celda_de(origen)
	return Terreno3D.celda_de((lanzador.jugador as Node3D).global_position)


## 6/12/2026 (Pablo, playtest de las salas combinadas: «revisar por qué suelo + tierra no genera el suelo, es necesario flecha + suelo»; referencia: Mystralia O14, la BASE del hechizo de suelo
## «lanza un copo corto y nace UNA losa donde cae»): tierra + suelo SIN flecha pone su suelo en la casilla de DELANTE (hacia donde se apunta), no a los pies: una losa si es vacío, (desde el 7/12/2026) el escalón
## pisable si es suelo firme. Si delante no cabe (pared, agua, otra altura, ya hay losa), se queda a los pies como desde el 28/11. Con flecha sigue siendo el tramo; con posición, la casilla apuntada. Solo la tierra.
static func celda_base(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> Vector2i:
	var pies: Vector2i = celda_de_plantar(lanzador, h, origen)
	if lanzador == null or h == null or h.elemento != "tierra" or not h.suelo or es_tramo(h) or es_avance(h) or h.glifos.has("posicion"):
		return pies
	if Vector2(dir.x, dir.z).length() < 0.001:
		return pies
	var c: Vector2i = pies + paso_de(dir)
	if not Terreno3D.en_mapa(c) or Terreno3D.plataformas_tierra.has(c):
		return pies
	if Lava3D.en(c) != null:
		return c                                                        # 18/12 (MS-480): la lava de delante se cubre de roca

	var caso_: int = decidir("tierra", c)
	if caso_ == Caso.PLATAFORMA_TIERRA:
		return c
	if caso_ == Caso.CAPA_TIERRA and not Terreno3D.bloqueada(c) and is_equal_approx(Terreno3D.y_pies(c), Terreno3D.y_pies(pies)):
		return c
	return pies


## ¿Es tierra + suelo + flecha (el tramo de suelo pisable en una dirección)?
static func es_tramo(h: Hechizo) -> bool:
	if h == null or not h.suelo or h.elemento != "tierra":
		return false
	if not SUELO_AVANZA:
		return h.glifos.has("flecha")
	# 31/12: con la flecha la losa avanza (no es tramo), salvo la escalera; sin flecha, el Haz o el Muro tienden el tramo quieto
	if h.glifos.has("flecha"):
		return ESCALERA and peldanos_de(h) > 0
	return h.glifos_linea() > 0


## 31/12/2026 · ¿Se sostiene solo? No (fuego, agua, rayo…): es lo que puede ir en fila o avanzar como trampa.
static func _sin_sosten(h: Hechizo) -> bool:
	var m: Dictionary = Materia.de(h)
	return not (Materia.es_solido(m) and Materia.enfria(m)) and not Materia.golpea(m)


## 31/12/2026 · ¿AVANZA? Suelo + Flecha con `SUELO_AVANZA` (tierra o lo que no se sostiene; el hielo sigue ignorando la flecha; la escalera es un tramo).
static func es_avance(h: Hechizo) -> bool:
	return SUELO_AVANZA and h != null and h.suelo and h.glifos.has("flecha") and not es_escalera(h) and (h.elemento == "tierra" or _sin_sosten(h))


## 31/12/2026 · El criterio de Muro (el de la fila de través): rayas verticales y al menos tantas como horizontales.
static func de_muro(h: Hechizo) -> bool:
	var verticales: int = int(h.glifos.get("linea_z", 0))
	return verticales > 0 and verticales >= int(h.glifos.get("linea_x", 0))


## 27/12/2026: cuántos peldaños pide el hechizo (uno por glifo `altura`), con tope `ESCALERA_MAX_PELDANOS`.
static func peldanos_de(h: Hechizo) -> int:
	return 0 if h == null else mini(int(h.glifos.get("altura", 0)), ESCALERA_MAX_PELDANOS)


## 27/12/2026: lo que dura la escalera entera: la vida de la tierra + `ESCALERA_VIDA_POR_PELDANO_S` por peldaño (subir cuatro andando se comía 7,6 s de los 8 de la tierra).
static func vida_escalera(h: Hechizo) -> float:
	return vida_de(Caso.PLATAFORMA_TIERRA, h) + ESCALERA_VIDA_POR_PELDANO_S * float(peldanos_de(h))


## 27/12/2026 · ¿Es la ESCALERA? Un tramo con `altura`, con `ESCALERA` encendida.
static func es_escalera(h: Hechizo) -> bool:
	return ESCALERA and es_tramo(h) and h.glifos.has("flecha") and peldanos_de(h) > 0


## Cuántas casillas cubre el tramo: `TRAMO_BASE_CAS` + 1 por línea (cualquier orientación), con tope `TRAMO_MAX_CAS`. La escalera (27/12): una por peldaño + 1 de rellano por línea, tope `ESCALERA_MAX_CAS`.
static func largo_tramo(h: Hechizo) -> int:
	if es_escalera(h):
		return mini(peldanos_de(h) + h.glifos_linea(), ESCALERA_MAX_CAS)
	return mini(TRAMO_BASE_CAS + h.glifos_linea(), TRAMO_MAX_CAS)


## 26/12/2026 · ¿Es un REGUERO? Suelo + flecha con un elemento que no se sostiene solo (ni sólido frío ni sólido denso). Con `REGUERO` apagado nunca. `es_tramo` sigue siendo solo tierra.
## 27/12/2026 (MS-1018): con `FILA_CON_RAYA` también es reguero Suelo + alguna raya SIN flecha (antes la raya no cambiaba nada).
static func es_reguero(h: Hechizo) -> bool:
	if SUELO_AVANZA:
		return h != null and h.suelo and not h.glifos.has("flecha") and h.glifos_linea() > 0 and _sin_sosten(h)
	if not REGUERO or h == null or not h.suelo or not (h.glifos.has("flecha") or (FILA_CON_RAYA and h.glifos_linea() > 0)):
		return false
	var m: Dictionary = Materia.de(h)
	return not (Materia.es_solido(m) and Materia.enfria(m)) and not Materia.golpea(m)


## 27/12/2026 (MS-1018): ¿la fila va DE TRAVÉS, centrada en la casilla de delante (o la apuntada)? Suelo + Muro sin flecha: rayas verticales y al menos tantas como horizontales (el criterio de `muro_geo`).
static func es_de_traves(h: Hechizo) -> bool:
	if SUELO_AVANZA:
		return h != null and not h.glifos.has("flecha") and (es_reguero(h) or es_tramo(h)) and de_muro(h)
	if not FILA_CON_RAYA or not es_reguero(h) or h.glifos.has("flecha"):
		return false
	var verticales: int = int(h.glifos.get("linea_z", 0))
	return verticales > 0 and verticales >= int(h.glifos.get("linea_x", 0))


## ¿Se planta en FILA hacia donde se apunta (tramo de tierra o reguero)? Para los sitios donde valen los dos.
static func es_fila(h: Hechizo) -> bool:
	return es_tramo(h) or es_reguero(h)


## 26/12/2026: cuántas casillas cubre el reguero: `REGUERO_BASE_CAS` + 1 por línea (la misma regla que el tramo), con tope `REGUERO_MAX_CAS`.
static func largo_reguero(h: Hechizo) -> int:
	return mini(REGUERO_BASE_CAS + h.glifos_linea(), REGUERO_MAX_CAS)


## Por qué una casilla NO admite una casilla de reguero cuya salida está a la cota `base` (""= vale). La usan el plan y el paso, para que digan lo mismo.
static func _motivo_casilla_reguero(h: Hechizo, c: Vector2i, base: float) -> String:
	if not Terreno3D.en_mapa(c):
		return "fuera del mapa"
	if decidir_materia(Materia.de(h), c) != Caso.TRAMPA:
		return "no se planta sobre el agua" if Terreno3D.es_agua(c) else "no hay suelo"
	if Terreno3D.plataformas_tierra.has(c):
		return "ya hay una plataforma"                              # como la trampa suelta (`rechazo`): encima de una losa o de un escalón de tierra no se planta
	if Terreno3D.bloqueada(c):
		return "la casilla está ocupada"
	if not is_equal_approx(Terreno3D.y_pies(c), base):
		return "el suelo cambia de altura"
	return ""


## 26/12/2026: el plan de un reguero, con la misma forma que `plan_tramo`: {c0, base, pasos: [{c, caso}], motivo}. La casilla c0 son los pies (NO se planta: la fila empieza delante) o, con posición, la apuntada (SÍ se planta: es la primera). La primera que no vale corta la fila.
static func plan_reguero(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> Dictionary:
	var c0: Vector2i = celda_de_plantar(lanzador, h, origen)
	var plan: Dictionary = {"c0": c0, "base": 0.0, "pasos": [], "motivo": ""}
	if not Terreno3D.en_mapa(c0):
		plan["motivo"] = "fuera del mapa"
		return plan
	var base: float = Terreno3D.y_pies(c0)
	plan["base"] = base
	var paso: Vector2i = paso_de(dir)
	var primero: String = ""
	var desde: int = 0 if h.glifos.has("posicion") else 1      # 26/12/2026: con Posición la casilla apuntada es la PRIMERA del reguero (es donde se señala); sin ella, la de la jugadora no se planta
	if es_de_traves(h):
		return _plan_de_traves(lanzador, h, origen, plan, c0 + paso * desde, paso, base)      # 27/12/2026 (MS-1018)
	for i in range(desde, desde + largo_reguero(h)):
		var c: Vector2i = c0 + paso * i
		var motivo: String = _motivo_casilla_reguero(h, c, base)
		if motivo != "":
			primero = motivo
			break
		(plan["pasos"] as Array).append({"c": c, "caso": Caso.TRAMPA})
	if (plan["pasos"] as Array).is_empty():
		plan["motivo"] = primero if primero != "" else "no hay suelo donde dejar el reguero"
	return plan


## 27/12/2026 (MS-1018) · La fila de través: desde la casilla central crece hacia los dos lados (centro, lado, otro lado…). Con un número par la de más cae al lado más cercano de quien lanza dentro de su casilla
## (con Posición, del punto apuntado dentro de la suya), como el muro (`GeometriaV2.lado_par_muro`). Si una casilla no cabe se corta ESE lado; si no cabe la central, se rechaza con su motivo.
## Cada paso lleva `lado` (0 la central, +1 / −1) para que `_paso_reguero` corte igual al crecer.
static func _plan_de_traves(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, plan: Dictionary, centro: Vector2i, paso: Vector2i, base: float) -> Dictionary:
	var motivo_centro: String = _motivo_casilla_reguero(h, centro, base)
	if motivo_centro != "":
		plan["motivo"] = motivo_centro
		return plan
	var quien: Vector3 = origen
	if not h.glifos.has("posicion") and lanzador != null and lanzador.jugador != null:
		quien = (lanzador.jugador as Node3D).global_position
	var lat := Vector2i(-paso.y, paso.x)
	var signo: int = Lanzador3D.GeometriaV2.lado_par_muro(Vector2(quien.x, quien.z) / Terreno3D.casilla, plan["c0"], lat)
	var n: int = largo_reguero(h)
	if n % 2 == 1:
		signo = 1
	(plan["pasos"] as Array).append({"c": centro, "caso": Caso.TRAMPA, "lado": 0})
	var cortado: Dictionary = {}
	var puestas: int = 1
	for d in range(1, n):
		for s in [signo, -signo]:
			# como `_celdas_muro_rejilla`: a `signo` van n/2 casillas y al otro lado (n−1)/2
			if puestas >= n or d > (n >> 1 if s == signo else (n - 1) >> 1) or cortado.has(s):
				continue
			var c: Vector2i = centro + lat * (s * d)
			if _motivo_casilla_reguero(h, c, base) != "":
				cortado[s] = true
				continue
			(plan["pasos"] as Array).append({"c": c, "caso": Caso.TRAMPA, "lado": s})
			puestas += 1
	return plan


## 31/12/2026: los desvíos laterales de una figura de `n` casillas de través, en orden (0, lado, otro lado…); la de más, al lado más cercano de quien lanza (como `_plan_de_traves`).
static func orden_de_traves(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, c0: Vector2i, paso: Vector2i, n: int) -> Array[int]:
	var res: Array[int] = [0]
	if n <= 1:
		return res
	var quien: Vector3 = origen
	if not h.glifos.has("posicion") and lanzador != null and lanzador.jugador != null:
		quien = (lanzador.jugador as Node3D).global_position
	var signo: int = Lanzador3D.GeometriaV2.lado_par_muro(Vector2(quien.x, quien.z) / Terreno3D.casilla, c0, Vector2i(-paso.y, paso.x))
	if n % 2 == 1:
		signo = 1
	for d in range(1, n):
		for s in [signo, -signo]:
			if res.size() < n and d <= (n >> 1 if s == signo else (n - 1) >> 1):
				res.append(s * d)
	return res


## El paso (1 casilla) del tramo: el eje dominante de `dir` (como `Lanzador3D.celdas_plataforma_tierra`). Sin dirección, hacia el norte del mapa (0, -1).
static func paso_de(dir: Vector3) -> Vector2i:
	var paso := Vector2i(0, -1)
	if absf(dir.x) > absf(dir.z):
		paso = Vector2i(1 if dir.x > 0.0 else -1, 0)
	elif dir.z > 0.0:
		paso.y = 1
	return paso


## Por qué no se puede tender un tramo (o una escalera) DESDE `c0` (""= se puede): el suelo nace de tierra que existe.
static func _motivo_origen_tramo(c0: Vector2i) -> String:
	if not Terreno3D.en_mapa(c0):
		return "fuera del mapa"
	if Terreno3D.es_agua(c0):
		return "el suelo se tiende desde tierra firme, no desde el agua"
	if (Terreno3D.es_vacio(c0) or Terreno3D.es_hueco_cauce(c0)) and not Terreno3D.plataformas_tierra.has(c0):
		return "el suelo se tiende desde tierra firme: aquí no hay suelo"
	return ""


## 27/12/2026 · Qué pasa con la casilla `c` en el peldaño `k` de una escalera que sale de la cota `base`: {motivo, desde}. `motivo` ≠ "" = la escalera se corta ahí. Si no, se apilan los escalones `desde`…`k`;
## `desde` > `k` = no hay nada que levantar (el suelo, o una plataforma, ya está a esa cota) y la escalera sigue. La usan el plan y el paso, para que digan lo mismo.
static func _casilla_peldano(c: Vector2i, base: float, k: int) -> Dictionary:
	var alto: float = Lanzador3D.ALTO_PLATAFORMA_TIERRA
	var objetivo: float = base + alto * float(k)
	var nada: Dictionary = {"motivo": "", "desde": k + 1}
	if not Terreno3D.en_mapa(c):
		return {"motivo": "fuera del mapa", "desde": k + 1}
	if Terreno3D.es_agua(c):
		return {"motivo": "la escalera no se levanta sobre el agua", "desde": k + 1}
	if Lava3D.en(c) != null:
		return {"motivo": "la escalera no se levanta sobre la lava", "desde": k + 1}
	if Terreno3D.plataformas_tierra.has(c):
		return nada if absf(float(Terreno3D.plataformas_tierra[c]) - objetivo) < 0.05 else {"motivo": "ya hay una plataforma", "desde": k + 1}
	var g: float = base                                        # sobre el vacío los peldaños se apilan desde la cota del borde (como la losa; ahí no se mira `bloqueada`)
	if not (Terreno3D.es_vacio(c) or Terreno3D.es_hueco_cauce(c)):
		g = Terreno3D.y_pies(c)
		if Terreno3D.bloqueada(c):
			return {"motivo": "la casilla está ocupada", "desde": k + 1}
		if g > objetivo + 0.05:
			return {"motivo": "hay una pared", "desde": k + 1}
		if g < base - 0.05:
			return {"motivo": "el suelo cambia de altura", "desde": k + 1}
	return {"motivo": "", "desde": roundi((g - base) / alto) + 1}


## 27/12/2026 · El plan de una escalera, con la misma forma que `plan_tramo`; cada paso es {c, caso: CASO_PELDANO, desde, hasta}. La casilla `i` (desde 1) va al peldaño min(i, peldaños): las de más son el rellano.
static func plan_escalera(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> Dictionary:
	var c0: Vector2i = celda_de_plantar(lanzador, h, origen)
	var plan: Dictionary = {"c0": c0, "base": 0.0, "pasos": [], "motivo": _motivo_origen_tramo(c0)}
	if plan["motivo"] != "":
		return plan
	var base: float = Terreno3D.y_pies(c0)
	plan["base"] = base
	var paso: Vector2i = paso_de(dir)
	var primero: String = ""
	for i in range(1, largo_tramo(h) + 1):
		var c: Vector2i = c0 + paso * i
		var k: int = mini(i, peldanos_de(h))
		var casilla: Dictionary = _casilla_peldano(c, base, k)
		if String(casilla["motivo"]) != "":
			primero = String(casilla["motivo"])
			break
		if int(casilla["desde"]) <= k:
			(plan["pasos"] as Array).append({"c": c, "caso": CASO_PELDANO, "desde": int(casilla["desde"]), "hasta": k})
	if (plan["pasos"] as Array).is_empty():
		plan["motivo"] = primero if primero != "" else "no cabe ningún peldaño"
	return plan


## El plan de un tramo: {c0, base, pasos: [{c, caso}], motivo}. `motivo` ≠ "" = no se puede (ninguna casilla, o la de la jugadora no es suelo firme). Solo mira: no construye nada.
static func plan_tramo(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> Dictionary:
	if es_escalera(h):
		return plan_escalera(lanzador, h, origen, dir)      # 27/12 (MS-1038)
	if es_de_traves(h):
		return _plan_tramo_de_traves(lanzador, h, origen, dir)      # 31/12
	var c0: Vector2i = celda_de_plantar(lanzador, h, origen)
	var plan: Dictionary = {"c0": c0, "base": 0.0, "pasos": [], "motivo": _motivo_origen_tramo(c0)}
	if plan["motivo"] != "":
		return plan
	var base: float = Terreno3D.y_pies(c0)
	plan["base"] = base
	var paso: Vector2i = paso_de(dir)
	var primero: String = ""
	for i in range(1, largo_tramo(h) + 1):
		var c: Vector2i = c0 + paso * i
		if not Terreno3D.en_mapa(c):
			primero = primero if primero != "" else "fuera del mapa"
			break
		if Terreno3D.plataformas_tierra.has(c):
			continue                                                # ya hay una losa: se sigue por ella
		# 28/11 (Pablo, la Coca: «tiene que salir con suelo + tierra, no con línea»): una POZA de la Coca (`Lanzador3D.pozas_tapables`) SÍ admite la losa, a la cota de la orilla, y es lo único que la tapa.
		# El agua que hay entre la orilla y una poza que el tramo alcanza se salta (no se construye nada en ella); sin poza por delante, el agua corta el tramo como siempre.
		if lanzador != null and Terreno3D.es_agua(c):
			if lanzador.pozas_tapables.has(c):
				if lanzador._la_coca_ocupa(c):
					primero = primero if primero != "" else "está la Coca"
					break
				(plan["pasos"] as Array).append({"c": c, "caso": Caso.PLATAFORMA_TIERRA})
				continue
			var poza_delante: bool = false
			for j in range(i + 1, largo_tramo(h) + 1):
				poza_delante = poza_delante or lanzador.pozas_tapables.has(c0 + paso * j)
			if poza_delante:
				continue
		if Lava3D.en(c) != null:
			(plan["pasos"] as Array).append({"c": c, "caso": CASO_LAVA})     # 18/12 (MS-480): el tramo cubre la lava de roca, casilla a casilla
			continue
		var caso_: int = decidir("tierra", c)
		if caso_ == Caso.NADA:
			if Terreno3D.es_agua(c):
				# 19/12/2026 (lámina 0 de tierra_identidad): el tramo llega al agua y su losa SE HUNDE a la vista (`TierraHundida`); ahí se acaba. Antes se cortaba en silencio.
				(plan["pasos"] as Array).append({"c": c, "caso": CASO_HUNDE})
				break
			primero = primero if primero != "" else "no hay suelo"
			break
		if caso_ == Caso.PLATAFORMA_TIERRA:
			(plan["pasos"] as Array).append({"c": c, "caso": caso_})          # sobre el vacío no se mira `bloqueada` (hay precipicios marcados como bloqueo: como `celdas_plataforma_tierra`)
			continue
		if Terreno3D.bloqueada(c) or not is_equal_approx(Terreno3D.y_pies(c), base):
			primero = primero if primero != "" else ("la casilla está ocupada" if Terreno3D.bloqueada(c) else "el suelo cambia de altura")
			break
		(plan["pasos"] as Array).append({"c": c, "caso": caso_})
	if (plan["pasos"] as Array).is_empty():
		plan["motivo"] = primero if primero != "" else "no hay dónde tender el suelo"
	return plan


## 31/12/2026: el tramo de tierra DE TRAVÉS (Suelo + Muro), centrado en la casilla de delante. En cada casilla vale lo del tramo (vacío → losa, firme → capa, lava → roca); el agua la hunde y corta ese lado.
static func _plan_tramo_de_traves(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> Dictionary:
	var c0: Vector2i = celda_de_plantar(lanzador, h, origen)
	var plan: Dictionary = {"c0": c0, "base": 0.0, "pasos": [], "motivo": _motivo_origen_tramo(c0)}
	if plan["motivo"] != "":
		return plan
	var base: float = Terreno3D.y_pies(c0)
	plan["base"] = base
	var paso: Vector2i = paso_de(dir)
	var cortados: Dictionary = {}
	for off in orden_de_traves(lanzador, h, origen, c0, paso, largo_tramo(h)):
		var lado: int = signi(off)
		if cortados.has(lado):
			continue
		var c: Vector2i = c0 + paso + Vector2i(-paso.y, paso.x) * off
		var caso_: int = decidir("tierra", c) if Terreno3D.en_mapa(c) else Caso.NADA
		var motivo: String = ""
		if not Terreno3D.en_mapa(c):
			motivo = "fuera del mapa"
		elif Terreno3D.plataformas_tierra.has(c):
			continue
		elif Lava3D.en(c) != null:
			caso_ = CASO_LAVA
		elif caso_ == Caso.NADA and Terreno3D.es_agua(c):
			caso_ = CASO_HUNDE
			if lado != 0:
				cortados[lado] = true
		elif caso_ == Caso.NADA:
			motivo = "no hay suelo"
		elif caso_ == Caso.CAPA_TIERRA and (Terreno3D.bloqueada(c) or not is_equal_approx(Terreno3D.y_pies(c), base)):
			motivo = "la casilla está ocupada" if Terreno3D.bloqueada(c) else "el suelo cambia de altura"
		if motivo != "":
			if lado == 0:
				plan["motivo"] = motivo
				return plan
			cortados[lado] = true
			continue
		(plan["pasos"] as Array).append({"c": c, "caso": caso_, "lado": lado})
	if (plan["pasos"] as Array).is_empty():
		plan["motivo"] = "no hay dónde tender el suelo"
	return plan


## 28/11, del playtest grabado de Pablo en el Lago de la Coca: lanzó tierra + suelo (SIN flecha) ocho veces de pie junto a un hueco de la cola y las ocho se quedó en una capa a sus pies
## (`suelo_plantado … capa_tierra`): no tapó ninguno. Si la casilla de AL LADO, hacia donde apunta, es una poza o un hueco tapable (`Lanzador3D.pozas_tapables`) con agua y sin losa,
## tierra + suelo pone la losa AHÍ (la tapa) en vez de la capa a los pies. Solo esa casilla contigua; para llegar más lejos sigue haciendo falta la flecha (el tramo).
const SIN_TAPA: Vector2i = Vector2i(-9999, -9999)

static func tapa_vecina(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> Vector2i:
	if lanzador == null or h == null or h.elemento != "tierra" or not h.suelo or es_tramo(h) or es_avance(h) or h.glifos.has("posicion") or lanzador.pozas_tapables.is_empty():
		return SIN_TAPA
	if Vector2(dir.x, dir.z).length() < 0.001:
		return SIN_TAPA
	var vecina: Vector2i = celda_de_plantar(lanzador, h, origen) + paso_de(dir)
	if lanzador.pozas_tapables.has(vecina) and Terreno3D.es_agua(vecina) and not Terreno3D.plataformas_tierra.has(vecina):
		return vecina
	return SIN_TAPA


## Por qué NO se puede plantar `h` (""= se puede). Se pregunta antes de cobrar tinta y recarga (`Lanzador3D.rechazo_de_construccion`). `origen` es el punto apuntado (solo cuenta con `posicion`); `dir`, hacia dónde se tiende un tramo.
static func rechazo(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3 = Vector3.ZERO) -> String:
	var c: Vector2i = celda_base(lanzador, h, origen, dir)
	if not Terreno3D.en_mapa(c):
		return "fuera del mapa"
	if es_avance(h):
		return SueloAvanza.rechazo(lanzador, h, origen, dir)      # 31/12
	if es_tramo(h):
		return String(plan_tramo(lanzador, h, origen, dir)["motivo"])
	if es_reguero(h):
		return String(plan_reguero(lanzador, h, origen, dir)["motivo"])
	var tapa: Vector2i = tapa_vecina(lanzador, h, origen, dir)
	if tapa != SIN_TAPA:
		return "está la Coca" if lanzador._la_coca_ocupa(tapa) else ""
	if h.elemento == "tierra" and h.suelo and Lava3D.en(c) != null:
		return ""
	var caso_: int = decidir_materia(Materia.de(h), c)
	if caso_ == Caso.NADA:
		if Terreno3D.es_agua(c):
			return TierraHundida.AVISO if h.elemento == "tierra" else "no se planta sobre el agua"
		return "no hay suelo"
	if Terreno3D.plataformas_tierra.has(c):
		return "ya hay una plataforma"
	if caso_ != Caso.PLATAFORMA_HIELO and caso_ != Caso.PLATAFORMA_TIERRA and Terreno3D.bloqueada(c):
		return "la casilla está ocupada"
	if caso_ == Caso.PLATAFORMA_HIELO and Terreno3D.agua_sim == null:
		return "el agua no se puede helar aquí"
	return ""


## Planta `h` en la casilla de la jugadora (o la apuntada, con posición); tierra + flecha tiende un tramo. Devuelve las casillas que ocupa o 0 si no se pudo (ver `rechazo`).
static func plantar(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3 = Vector3.ZERO) -> int:
	var c: Vector2i = celda_base(lanzador, h, origen, dir)
	var motivo: String = rechazo(lanzador, h, origen, dir)
	if motivo != "":
		PlayLog.event("suelo_rechazado", {"elemento": h.elemento, "celda": [c.x, c.y], "motivo": motivo})
		return 0
	if es_avance(h):
		return SueloAvanza.lanzar(lanzador, h, origen, dir)      # 31/12
	if es_tramo(h):
		return _plantar_tramo(lanzador, h, origen, dir)
	if es_reguero(h):
		return _plantar_reguero(lanzador, h, origen, dir)
	var tapa: Vector2i = tapa_vecina(lanzador, h, origen, dir)
	if tapa != SIN_TAPA:
		var celdas_t: Array[Vector2i] = [tapa]
		var dura_t: float = vida_de(Caso.PLATAFORMA_TIERRA, h)
		lanzador.levantar_plataforma_tierra(celdas_t, dura_t, Terreno3D.y_pies(c), TRAMO_EMERGE_S)       # ronda 4: una losa suelta sale con la misma emersión, anillo y cascotes que las del tramo
		lanzador._sonar_fase_v2("impacto", h.elemento, "abajo", Terreno3D.centro_de(tapa, Terreno3D.y_pies(c)))
		PlayLog.event("suelo_tapa", {"celda": [tapa.x, tapa.y], "desde": [c.x, c.y], "dura": snappedf(dura_t, 0.1)})
		return 1
	var lava: Lava3D = Lava3D.en(c) if (h.elemento == "tierra" and h.suelo) else null
	if lava != null and lava.cubrir_con_tierra(c):
		efecto_asentar(lanzador, c, Terreno3D.y_pies(c))
		lanzador._sonar_fase_v2("impacto", h.elemento, "abajo", Terreno3D.centro_de(c, Terreno3D.y_pies(c)))
		PlayLog.event("suelo_plantado", {"elemento": h.elemento, "caso": "roca_sobre_lava", "celda": [c.x, c.y]})
		return 1
	var caso_: int = decidir_materia(Materia.de(h), c)
	var duracion: float = vida_de(caso_, h)
	var punto: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	for s in lanzador.suelos_vivos():
		if (s as GlifoSuelo).celda == c:
			(s as GlifoSuelo).retirar("sustituido")           # una casilla, un suelo plantado: el nuevo ocupa el lugar del anterior
	var nombre_caso: String = NOMBRES_CASO[caso_]
	match caso_:
		Caso.PLATAFORMA_TIERRA:
			var celdas: Array[Vector2i] = [c]
			lanzador.levantar_plataforma_tierra(celdas, duracion, Terreno3D.alto_suelo, TRAMO_EMERGE_S)
		Caso.CAPA_TIERRA:
			# 7/12/2026 (Pablo): tierra + suelo (sin flecha) sobre suelo FIRME ya no deja una capa que ralentiza: pone el ESCALÓN pisable quieto que hacía la tierra sola hasta hoy (`ALTO_PLATAFORMA_TIERRA`, se pisa
			# desde el primer instante, pesa en las placas y dura lo que dura la tierra). La capa que ralentiza sigue existiendo solo en el tramo (tierra + suelo + flecha: `plan_tramo` / `paso_tramo`).
			var escalon: Array[Vector2i] = [c]
			lanzador.levantar_plataforma_tierra(escalon, duracion)
			nombre_caso = "escalon_tierra"
		Caso.PLATAFORMA_HIELO:
			if not _helar_agua(lanzador, c, duracion):
				PlayLog.event("suelo_rechazado", {"elemento": h.elemento, "celda": [c.x, c.y], "motivo": "poca agua para helar"})
				return 0
			_montar(lanzador, h, c, caso_, duracion)
		_:
			_montar(lanzador, h, c, caso_, duracion)
	lanzador._sonar_fase_v2("impacto", h.elemento, "abajo", punto)
	PlayLog.event("suelo_plantado", {"elemento": h.elemento, "caso": nombre_caso, "celda": [c.x, c.y], "dura": snappedf(duracion, 0.1)})
	return 1


## Tierra + suelo + flecha: el tramo CRECE casilla a casilla (ver la cabecera: `TRAMO_PASO_S`). Aquí solo se decide y se encola (el plan, el cobro y el rechazo no cambian); lo pone `Lanzador3D._avanzar_tramos` con `paso_tramo`.
static func _plantar_tramo(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> int:
	var plan: Dictionary = plan_tramo(lanzador, h, origen, dir)
	var duracion: float = vida_de(Caso.PLATAFORMA_TIERRA, h)
	_grupos_creados += 1
	var c0: Vector2i = plan["c0"]
	var paso: Vector2i = paso_de(dir)
	var tramo: Dictionary = {"h": h, "pasos": plan["pasos"], "i": 0, "t": 0.0, "base": float(plan["base"]), "dura": duracion, "grupo": _grupos_creados,
		"paso": paso, "dir3": Vector3(paso.x, 0.0, paso.y), "polvo": null, "c0": c0}
	if es_de_traves(h):
		tramo["traves"] = true                    # 31/12: cortar un lado no corta el otro
	if es_escalera(h):
		tramo["escalera"] = true                  # 27/12: se decide al lanzar; apagar `ESCALERA` a media subida no cambia lo que ya crece
		duracion = vida_escalera(h)
		tramo["dura"] = duracion
		PlayLog.event("suelo_escalera", {"celda": [c0.x, c0.y], "peldanos": peldanos_de(h), "casillas": (plan["pasos"] as Array).size(), "dura": snappedf(duracion, 0.1)})
	else:
		PlayLog.event("suelo_tramo", {"celda": [c0.x, c0.y], "casillas": (plan["pasos"] as Array).size(), "dura": snappedf(duracion, 0.1)})
	lanzador.iniciar_tramo(tramo)                 # la casilla 0 sale ya; las demás, cada TRAMO_PASO_S
	return (plan["pasos"] as Array).size()


## 26/12/2026 · Fuego o agua + suelo + flecha: se decide aquí y se encola en la misma cola que el tramo (crece casilla a casilla). Todas las trampas comparten `grupo`: cuentan como UN suelo para `MAX_VIVOS`.
static func _plantar_reguero(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> int:
	var plan: Dictionary = plan_reguero(lanzador, h, origen, dir)
	var duracion: float = vida_de(Caso.TRAMPA, h)
	_grupos_creados += 1
	var c0: Vector2i = plan["c0"]
	var paso: Vector2i = paso_de(dir)
	var tramo: Dictionary = {"h": h, "pasos": plan["pasos"], "i": 0, "t": 0.0, "base": float(plan["base"]), "dura": duracion, "grupo": _grupos_creados,
		"paso": paso, "dir3": Vector3(paso.x, 0.0, paso.y), "polvo": null, "c0": c0, "reguero": true}
	PlayLog.event("suelo_reguero", {"elemento": h.elemento, "celda": [c0.x, c0.y], "casillas": (plan["pasos"] as Array).size(), "dura": snappedf(duracion, 0.1)})
	lanzador.iniciar_tramo(tramo)                 # la casilla 0 sale ya; las demás, cada TRAMO_PASO_S
	return (plan["pasos"] as Array).size()


## 26/12/2026: la casilla `tramo["i"]` de un reguero: la trampa de siempre, sin polvo ni anillo de losa (eso es de la tierra). Si ya no cabe, devuelve false y el resto se corta.
static func _paso_reguero(lanzador: Lanzador3D, tramo: Dictionary) -> bool:
	var i: int = int(tramo["i"])
	var c: Vector2i = ((tramo["pasos"] as Array)[i] as Dictionary)["c"]
	var h: Hechizo = tramo["h"]
	var base: float = float(tramo["base"])
	# 27/12/2026 (MS-1018): en la fila de través cortar el resto cortaría también el otro lado: se salta la casilla y se apunta el lado cortado. La central (lado 0) sí corta todo.
	var lado: int = int(((tramo["pasos"] as Array)[i] as Dictionary).get("lado", 0))
	var cortados: Dictionary = tramo.get("cortados", {})
	if cortados.has(lado):
		return true
	if _motivo_casilla_reguero(h, c, base) != "":
		if lado == 0:
			return false
		cortados[lado] = true
		tramo["cortados"] = cortados
		return true
	for s in lanzador.suelos_vivos():
		if (s as GlifoSuelo).celda == c:
			(s as GlifoSuelo).retirar("sustituido")
	_montar(lanzador, h, c, Caso.TRAMPA, float(tramo["dura"]), int(tramo["grupo"]))
	if i == 0 or i == (tramo["pasos"] as Array).size() - 1:
		lanzador._sonar_fase_v2("impacto", h.elemento, "abajo", Terreno3D.centro_de(c, base))      # la primera y la última: no uno por casilla
	return true


## 27/12/2026: la casilla `tramo["i"]` de una escalera: apila escalones de 0,52 (sin emersión: se pisan al instante) hasta su peldaño. Si ya no cabe, devuelve false y el resto se corta.
static func _paso_escalera(lanzador: Lanzador3D, tramo: Dictionary) -> bool:
	var i: int = int(tramo["i"])
	var p: Dictionary = (tramo["pasos"] as Array)[i]
	var c: Vector2i = p["c"]
	var h: Hechizo = tramo["h"]
	var base: float = float(tramo["base"])
	var hasta: int = int(p["hasta"])
	if lanzador.losa_en_camino(c):
		_polvo_frente(lanzador, tramo, c)
		return true
	var casilla: Dictionary = _casilla_peldano(c, base, hasta)
	if String(casilla["motivo"]) != "":
		return false
	for s in lanzador.suelos_vivos():
		if (s as GlifoSuelo).celda == c:
			(s as GlifoSuelo).retirar("sustituido")
	_polvo_frente(lanzador, tramo, c)
	var celdas: Array[Vector2i] = [c]
	# 27/12: toda la escalera caduca a la vez: cada casilla dura lo que falta hasta el final común (el reloj del tramo, `t`, es lo que lleva creciendo; las primeras nacen antes y duran ese poco más)
	var dura: float = float(tramo["dura"]) + float((tramo["pasos"] as Array).size() - 1) * TRAMO_PASO_S - float(tramo["t"])
	for k in range(int(casilla["desde"]), hasta + 1):
		lanzador.levantar_plataforma_tierra(celdas, dura, base + Lanzador3D.ALTO_PLATAFORMA_TIERRA * float(k - 1))
	if i == 0 or i == (tramo["pasos"] as Array).size() - 1:
		lanzador._sonar_fase_v2("impacto", h.elemento, "abajo", Terreno3D.centro_de(c, base))      # la primera y la última: no uno por casilla
	return true


## Pone la casilla `tramo["i"]` del tramo (la llama `Lanzador3D._avanzar_tramos` cuando le toca). Vuelve a mirar si se puede: si ya no cabe (algo la ocupa, el agua la cubre, la Coca emergió),
## devuelve false y el resto del tramo se corta. Una casilla que ya tiene losa (o la está levantando otra) no se repite pero NO corta.
static func paso_tramo(lanzador: Lanzador3D, tramo: Dictionary) -> bool:
	if bool(tramo.get("reguero", false)):
		return _paso_reguero(lanzador, tramo)
	if bool(tramo.get("escalera", false)):
		return _paso_escalera(lanzador, tramo)
	if not bool(tramo.get("traves", false)):
		return _paso_losa(lanzador, tramo)
	# 31/12: de través, cada lado se corta solo
	var q: Dictionary = (tramo["pasos"] as Array)[int(tramo["i"])]
	var lado: int = int(q.get("lado", 0))
	var cortados: Dictionary = tramo.get("cortados", {})
	if cortados.has(lado) or _paso_losa(lanzador, tramo):
		return true
	if lado == 0:
		return int(q["caso"]) == CASO_HUNDE
	cortados[lado] = true
	tramo["cortados"] = cortados
	return true


static func _paso_losa(lanzador: Lanzador3D, tramo: Dictionary) -> bool:
	var i: int = int(tramo["i"])
	var p: Dictionary = (tramo["pasos"] as Array)[i]
	var c: Vector2i = p["c"]
	var h: Hechizo = tramo["h"]
	var ultimo: bool = i == (tramo["pasos"] as Array).size() - 1
	if Terreno3D.plataformas_tierra.has(c) or lanzador.losa_en_camino(c):
		_polvo_frente(lanzador, tramo, c)
		return true
	if int(p["caso"]) == CASO_HUNDE:
		if Terreno3D.es_agua(c):
			TierraHundida.hundir(lanzador, c, Terreno3D.casilla * 0.8, "losa")
		return false                                                    # el agua corta el tramo: no hay nada más allá
	if int(p["caso"]) == CASO_LAVA:
		var lava: Lava3D = Lava3D.en(c)
		if lava != null:
			lava.cubrir_con_tierra(c)
			efecto_asentar(lanzador, c, Terreno3D.y_pies(c))
		_polvo_frente(lanzador, tramo, c)
		if i == 0 or ultimo:
			lanzador._sonar_fase_v2("impacto", h.elemento, "abajo", Terreno3D.centro_de(c, Terreno3D.y_pies(c)))
		return true                                                     # ya enfriada por otra vía: es roca, el tramo sigue
	var base: float = float(tramo["base"])
	var losa: bool = int(p["caso"]) == Caso.PLATAFORMA_TIERRA
	if losa:
		var poza: bool = Terreno3D.es_agua(c) and lanzador.pozas_tapables.has(c) and not lanzador._la_coca_ocupa(c)
		if decidir("tierra", c) != Caso.PLATAFORMA_TIERRA and not poza:
			return false
	else:
		if decidir("tierra", c) == Caso.NADA or Terreno3D.bloqueada(c) or not is_equal_approx(Terreno3D.y_pies(c), base):
			return false
	for s in lanzador.suelos_vivos():
		if (s as GlifoSuelo).celda == c:
			(s as GlifoSuelo).retirar("sustituido")
	_polvo_frente(lanzador, tramo, c)
	if losa:
		var celdas: Array[Vector2i] = [c]
		lanzador.levantar_plataforma_tierra(celdas, float(tramo["dura"]), base, TRAMO_EMERGE_S)
	else:
		_montar(lanzador, h, c, int(p["caso"]), float(tramo["dura"]), int(tramo["grupo"]))
		efecto_asentar(lanzador, c, Terreno3D.y_pies(c))
	if i == 0 or ultimo:
		lanzador._sonar_fase_v2("impacto", h.elemento, "abajo", Terreno3D.centro_de(c, base))        # uno al lanzar y otro con la última casilla: no uno por losa
	return true


## Lo que suelta una losa (o una capa de suelo firme) al asentarse: un ANILLO FINO claro que se abre y se apaga + unos pocos cascotes pequeños (`GlifoSueloVfx.anillo_losa`; ronda 5, antes el GOLPE de `ImpactoTierraToy`,
## un disco con púas más ancho que la losa). `y` = la cota de su cara de arriba.
static func efecto_asentar(lanzador: Lanzador3D, c: Vector2i, y: float) -> void:
	if lanzador == null or lanzador.mundo == null or not is_instance_valid(lanzador.mundo):
		return
	GlifoSueloVfx.anillo_losa(lanzador.mundo, Terreno3D.centro_de(c, y), Terreno3D.casilla)


## La nubecilla de polvo (humo toon de tierra) que corre por DELANTE del frente: una bocanada al llegar el turno de cada casilla, sobre ella y empujada hacia donde va el tramo. Un solo nodo por tramo.
static func _polvo_frente(lanzador: Lanzador3D, tramo: Dictionary, c: Vector2i) -> void:
	if lanzador == null or lanzador.mundo == null or not is_instance_valid(lanzador.mundo):
		return
	var humo: Node3D = tramo["polvo"] as Node3D
	if humo == null or not is_instance_valid(humo):
		humo = HumoToy.new()
		humo.name = "PolvoTramo"
		lanzador.mundo.add_child(humo)
		humo.call("montar", 24, TierraToy.polvo_params(0.5, 1.5, 1.0, Vector3(0.0, 0.25, 0.0), true))
		tramo["polvo"] = humo
	var dir3: Vector3 = tramo["dir3"]
	var base: float = float(tramo["base"])
	humo.call("emitir", Terreno3D.centro_de(c, base + 0.25) + dir3 * Terreno3D.casilla * 0.45, dir3 * 1.6 + Vector3(0.0, 0.3, 0.0), 1.0, 0.9)


## El tramo ha acabado de crecer (o se cortó): el polvo se libera solo un rato después.
static func fin_tramo(tramo: Dictionary) -> void:
	var humo: Node3D = tramo["polvo"] as Node3D
	if humo != null and is_instance_valid(humo) and humo.is_inside_tree():
		var tw: Tween = humo.create_tween()
		tw.tween_interval(2.5)
		tw.tween_callback(humo.queue_free)


## Hiela el agua de la casilla `duracion` s con el hielo de siempre (la simulación lo cuenta y lo suelta). Devuelve si quedó helada.
static func _helar_agua(lanzador: Lanzador3D, c: Vector2i, duracion: float) -> bool:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null:
		return false
	var punto: Vector3 = Terreno3D.centro_de(c, Terreno3D.alto_agua)
	var radio: float = Terreno3D.casilla * ReaccionesAgua3D.RADIO_HIELO
	var efecto: Callable = ReaccionesAgua3D.efecto
	if efecto.is_valid():
		efecto.call("hielo_desde", punto, 0.0, 0.0)
	var n: int = sim.helar(punto, radio, duracion)
	if n > 0 and efecto.is_valid():
		efecto.call("hielo_formado", punto, radio, duracion)
	if efecto.is_valid():
		efecto.call("hielo_cambios", punto, 0.0, 0.0)
	if not sim.casilla_helada(c):
		return false
	lanzador.registrar_hielo_agua(c)            # al soltarse (por tiempo) pasa por `_derretir`: vapor, placa fuera, el agua vuelve a bloquear
	return true


## `dibujo` (31/12): el que ya traía la pieza en marcha (`SueloAvanza`); pasa a ser el de la trampa sin parpadear.
static func _montar(lanzador: Lanzador3D, h: Hechizo, c: Vector2i, caso_: int, duracion: float, grupo_id: int = 0, dibujo: Node3D = null) -> GlifoSuelo:
	var s := GlifoSuelo.new()
	s.grupo = grupo_id
	s.name = "Suelo_%s" % NOMBRES_CASO[caso_]
	s.caso = caso_
	s.celda = c
	s.elemento = h.elemento
	s.hechizo = h
	s.lanz = lanzador
	s.color = color_de(h)
	s.vida = duracion
	s.resta = duracion
	s._lado_m = Terreno3D.casilla
	lanzador.mundo.add_child(s)
	var y: float = (Terreno3D.alto_agua - 0.02) if caso_ == Caso.PLATAFORMA_HIELO else (Terreno3D.y_pies(c) + GlifoSueloVfx.ALTO_CAPA_M)
	s.global_position = Terreno3D.centro_de(c, y)
	if dibujo != null:
		s._vfx = dibujo
		dibujo.reparent(s)
	else:
		s._dibujar()
	lanzador.registrar_suelo(s)
	if caso_ == Caso.TRAMPA and SUELO_REAL:
		s._tocar_suelo()
	return s


## 26/12/2026 · SUELO DE VERDAD: la trampa recién puesta toca su casilla como lo haría un hechizo de su elemento. Lo que moja no echa agua a la simulación (ni charco que corra ni reguero que inunde).
func _tocar_suelo() -> void:
	var m: Dictionary = Materia.de(hechizo)
	var moja_: bool = Materia.moja(m)
	tocar_casilla(lanz, hechizo, celda)
	_teme_agua = Materia.calienta(m)
	if moja_ and Terreno3D.estados.tiene(celda, EstadosSuelo3D.MOJADA):
		# lo mojado dura lo que la casilla viva (en hierba serían 8 s si no)
		Terreno3D.estados.poner(celda, EstadosSuelo3D.MOJADA, true, 1.0, vida)
		_charco = true
		Pulso3D.charcos[celda] = int(Pulso3D.charcos.get(celda, 0)) + 1


## Toca la casilla `c` como un hechizo de su elemento, sin agua en la simulación y sin contagiar el fuego (lo hacen la trampa al nacer y, desde el 31/12, el suelo que avanza al pasar).
static func tocar_casilla(lanzador: Lanzador3D, h: Hechizo, c: Vector2i) -> void:
	var ardia: bool = not _fuego_de_hierba_en(lanzador, c).is_empty()
	if Materia.moja(Materia.de(h)):
		_tocar_sin_agua(lanzador, h.elemento, c)
	else:
		lanzador.marcar_celda(h.elemento, c)
	# El fuego que ha prendido esta casilla no salta a las vecinas: la maqueta solo contagia desde casillas con `contagia`, y la clave se conserva al pasar de prendiendo a ardiendo.
	if not REAL_FUEGO_CONTAGIA and not ardia:
		var d: Dictionary = _fuego_de_hierba_en(lanzador, c)
		if not d.is_empty():
			d["contagia"] = false


## Lo que hace `Lanzador3D.marcar_celda` menos el agua de la simulación (`ReaccionesAgua3D`): la maqueta (hierba, objetos de la casilla) y el estado del suelo, con la misma guarda de altura (H4: el agua solo a nivel 0).
static func _tocar_sin_agua(lanzador: Lanzador3D, elemento_: String, c: Vector2i) -> void:
	if lanzador.mundo == null or not Terreno3D.en_mapa(c) or lanzador._agua_o_hielo_en_altura(elemento_, c):
		return
	var punto: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	if lanzador.mundo.has_method("_al_impactar"):
		lanzador.mundo.call("_al_impactar", elemento_, punto)
	ReaccionesSuelo3D.aplicar(AccionElemental.nueva(elemento_, punto))


## La casilla de hierba de la maqueta que arde en esta casilla (`_hf`, fase prendiendo o ardiendo), o {} si no arde ninguna.
static func _fuego_de_hierba_en(lanzador: Lanzador3D, c: Vector2i) -> Dictionary:
	if lanzador == null or lanzador.mundo == null or not is_instance_valid(lanzador.mundo):
		return {}
	var hf: Variant = lanzador.mundo.get("_hf")
	if not (hf is Dictionary) or not (hf as Dictionary).has(c):
		return {}
	var d: Dictionary = (hf as Dictionary)[c]
	var fase: int = int(d.get("fase", 0))
	return d if (fase == FASE_PRENDIENDO or fase == ReaccionesSuelo3D.FASE_ARDIENDO) else {}


func _casilla_ardiendo() -> bool:
	return not _fuego_de_hierba_en(lanz, celda).is_empty()


## 31/12: la casilla viva que venía andando agacha la hierba de donde se queda (al pasar no la toca).
func agachar_hierba() -> void:
	if not _vfx is GlifoSueloVfx.CasillaViva.Trampa:
		return
	var t: GlifoSueloVfx.CasillaViva.Trampa = _vfx
	t.agacha = GlifoSueloVfx.CasillaViva.AGACHAR.get(elemento, [])
	if t.agacha.is_empty() or t.gastada:
		return
	GlifoSueloVfx.CasillaViva.sujetar_hierba(t)
	if not t.hierba.is_empty():
		t.create_tween().tween_method(t.agachar, 0.0, 1.0, GlifoSueloVfx.CasillaViva.T_AGACHAR_S)


## 26/12/2026: deja de sostener su charco (al explotar, al retirarse y al salir del árbol).
func _soltar_charco() -> void:
	if not _charco:
		return
	_charco = false
	var quedan: int = int(Pulso3D.charcos.get(celda, 0)) - 1
	if quedan > 0:
		Pulso3D.charcos[celda] = quedan
	else:
		Pulso3D.charcos.erase(celda)


func _exit_tree() -> void:
	_soltar_charco()          # cambio de nivel: nada de charcos huérfanos


## 26/12/2026: la mirada de la casilla viva a su suelo. La de agua se retira si ya no está mojada (el fuego la secó, el viento la limpió, el tope de estados la desalojó); la que calienta, si la mojan o la cubre el agua.
## Devuelve true si se ha retirado.
func _mirar_suelo() -> bool:
	if _charco and _casilla_ardiendo():
		# 27/12/2026: en HIERBA el calor no pasa por la tabla de estados (lo suyo es el autómata de la maqueta), así que una casilla viva de agua seguía mojada y conduciendo con la hierba
		# ardiendo debajo (pasa cuando se acaban los 8 s que la hierba mojada no prende). Aquí se aplica la misma fila que en suelo desnudo: el calor seca lo mojado y deja vapor.
		Terreno3D.estados.poner(celda, EstadosSuelo3D.MOJADA, false)
		Terreno3D.estados.poner(celda, EstadosSuelo3D.VAPOR, true)
		retirar("seca")
		return true
	if _charco and not Terreno3D.estados.tiene(celda, EstadosSuelo3D.MOJADA):
		retirar("seca")
		return true
	if _teme_agua and (Terreno3D.estados.tiene(celda, EstadosSuelo3D.MOJADA) or QUIMICA_AGUA.agua_encima(celda)):
		retirar("apagada")
		QUIMICA_AGUA.humear(global_position)        # mira ella la regla `apagar_humea`
		return true
	return false


## Lo que se ve de cada caso (solo dibujo).
func _dibujar() -> void:
	match caso:
		Caso.TRAMPA:
			_vfx = GlifoSueloVfx.trampa(elemento, color, _lado_m * GlifoSueloVfx.LADO_SIMBOLO_CAS)
		Caso.CAPA_HIELO:
			_vfx = GlifoSueloVfx.capa(true, _lado_m * 0.95)
		Caso.CAPA_TIERRA:
			_vfx = GlifoSueloVfx.capa(false, _lado_m * 0.95)
		Caso.PLATAFORMA_HIELO:
			_vfx = GlifoSueloVfx.placa_hielo(_lado_m * 0.95)
	if _vfx == null:
		return
	add_child(_vfx)
	if _vfx is HieloToy:
		(_vfx as HieloToy).lanzar(-1.0)


# ---------------------------------------------------------------------------------------------------------------- la vida

## Un paso de `delta` s (lo da `Lanzador3D._avanzar_caducidades`): lo que hace según el caso y el reloj.
func avanzar(delta: float) -> void:
	if not activo:
		return
	_t += delta
	resta -= delta
	match caso:
		Caso.TRAMPA:
			var dentro: Array = _enemigos_dentro()
			if not dentro.is_empty():
				_explotar(dentro[0] as Node3D)
				return
			_t_real += delta
			if _t_real >= REAL_TIC_S and resta > REAL_TIC_S:      # al final de su vida manda el reloj («caduca»), no el secado
				_t_real = 0.0
				if _mirar_suelo():
					return
		Caso.CAPA_HIELO:
			_patinar()
		Caso.CAPA_TIERRA:
			_ralentizar()
		Caso.PLATAFORMA_HIELO:
			if _t > GRACIA_HIELO_S and not Terreno3D.hielo_fisico(celda):
				retirar("deshecho")          # el fuego lo fundió, o se soltó por tiempo
				return
	if resta <= 0.0:
		retirar("caduca")


## Los enemigos (vivos) cuya casilla es la de este suelo.
func _enemigos_dentro() -> Array:
	if lanz == null or not is_instance_valid(lanz) or not lanz.is_inside_tree():
		return []
	return HechizoVivo.nodos_en(lanz, "combate3d", {celda: true})


## Capa de escarcha: lo pequeño y mediano que la pisa patina hacia donde iba (si no se mueve, hacia su objetivo o hacia donde mira).
func _patinar() -> void:
	var vistos: Dictionary = {}
	for n in _enemigos_dentro():
		var e: Combate3D = n as Combate3D
		if e == null:
			continue
		var id: int = e.get_instance_id()
		vistos[id] = true
		var iba: Vector3 = Vector3.ZERO
		if _prev.has(id):
			iba = e.position - (_prev[id] as Vector3)
		_prev[id] = e.position
		e.patinar(iba)
	for id in _prev.keys():
		if not vistos.has(id):
			_prev.erase(id)


## Capa de tierra: lo que la pisa va más lento (`lento`, el estado de siempre: ×0,6 de velocidad) mientras siga encima.
func _ralentizar() -> void:
	for n in _enemigos_dentro():
		var e: Combate3D = n as Combate3D
		if e == null:
			continue
		if e.lento <= 0.0:
			e.texto("Ralentizado", color, 0.4)
		e.lento = maxf(e.lento, LENTO_CAPA_S)


## La trampa explota: el símbolo se ilumina con el color del elemento, el golpe del hechizo (con su daño y su estado) llega a todo lo que haya en el radio y la trampa se gasta.
func _explotar(pisa: Node3D) -> void:
	disparada = true
	activo = false
	_soltar_pulso()          # 27/12/2026 (MS-1018): ANTES de soltar el charco: la onda se calcula al nacer y sale con su casilla todavía mojada
	_soltar_charco()
	var centro: Vector3 = global_position
	var alcance: float = RADIO_TRAMPA_CAS * Terreno3D.casilla
	var golpeados: int = _golpear_en_area(centro, alcance)
	GlifoSueloVfx.iluminar(_vfx as Node3D, color, _lado_m * GlifoSueloVfx.LADO_SIMBOLO_CAS)
	GlifoSueloVfx.explosion(elemento, Vector3(centro.x, Terreno3D.y_pies(celda), centro.z), alcance, color, lanz.mundo if lanz != null and lanz.mundo != null else get_parent())
	PlayLog.event("suelo_trampa", {"elemento": elemento, "celda": [celda.x, celda.y], "pisa": String(pisa.name) if pisa != null else "", "golpeados": golpeados})
	_liberar_en(T_RETIRA_S)


## 27/12/2026 (MS-1018): la onda del Pulso al explotar la trampa, por el mismo camino que la de un hechizo normal (`HechizoVivo._soltar_pulso`: su elemento, `resuena` casillas, del jugador). En un reguero cada trampa suelta la suya.
func _soltar_pulso() -> void:
	if not PULSO_AL_SALTAR or hechizo == null or lanz == null or not is_instance_valid(lanz) or not lanz.is_inside_tree():
		return
	var alcance: int = int(roundf(hechizo.resuena))
	if alcance <= 0:
		return
	var cont: Node = lanz.mundo if lanz.mundo != null else lanz
	Pulso3D.emitir(cont, [celda], hechizo.elemento, alcance, null, Callable(), true)


## A cada enemigo y objeto reactivo a menos de `alcance` u de `centro` le llega el golpe del hechizo, por el camino normal (`Lanzador3D._golpear` → `Combate3D.golpe(hechizo, dir)`; estados y empuje incluidos).
## Devuelve a cuántos golpeó. Es el mismo reparto que `HechizoVivo._danar_area`.
func _golpear_en_area(centro: Vector3, alcance: float) -> int:
	if lanz == null or hechizo == null or hechizo.fuente == null:
		return 0
	var hd: Hechizo = hechizo.copiar()
	hd.eventos = {}
	var n_golpes: int = 0
	for grupo in ["combate3d", "reactivo3d"]:
		for obj in lanz.get_tree().get_nodes_in_group(grupo):
			if HechizoVivo.fuera_de_juego(obj):
				continue
			var pecho: Vector3 = (obj as Node3D).global_position + Vector3(0.0, HechizoVivo.CENTRO_ENEMIGO_U, 0.0)
			var plano: Vector3 = pecho - centro
			plano.y = 0.0
			if plano.length() > alcance + HechizoVivo.RADIO_ENEMIGO_U or absf(pecho.y - centro.y) > alcance + HechizoVivo.VENTANA_Y_U + HechizoVivo.RADIO_ENEMIGO_U:
				continue
			var radial: Vector3 = plano.normalized() if plano.length() > 0.01 else Vector3(0.0, 0.0, 1.0)
			lanz._golpear(obj, hechizo.fuente, radial, (obj as Node3D).global_position, 0, false, centro, hd)
			n_golpes += 1
	return n_golpes


## Se retira sin explotar (caducó, lo deshizo el fuego, lo sustituyó otro o lo desalojó el tope): lo lógico acaba ya y el dibujo se desvanece (la placa de hielo se rompe).
func retirar(motivo: String = "") -> void:
	if not activo:
		return
	activo = false
	_soltar_charco()
	if _vfx is HieloToy:
		(_vfx as HieloToy).morir()
	elif _vfx != null:
		GlifoSueloVfx.apagar(_vfx)
	PlayLog.event("suelo_retirado", {"elemento": elemento, "caso": NOMBRES_CASO[caso], "celda": [celda.x, celda.y], "motivo": motivo})
	_liberar_en(T_RETIRA_S)


func _liberar_en(segundos: float) -> void:
	if not is_inside_tree():
		queue_free()
		return
	get_tree().create_timer(segundos, false).timeout.connect(queue_free)
## Solo mecanismos que se suscriben explícitamente. Un peso estático no dispara nada.
func contacto_de_rueda(rueda: Node3D, c: Vector2i) -> bool:
	if not activo or disparada or caso != Caso.TRAMPA or elemento != "fuego" or c != celda:
		return false
	_explotar(rueda)
	return true

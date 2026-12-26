class_name GlifoSuelo
extends Node3D

## ᛒ SUELO (18/11/2026, diseño de Pablo). Un hechizo con el glifo `suelo` no viaja: se PLANTA en la casilla del suelo (`Hechizo.suelo`), y qué hace depende
## del ELEMENTO y de lo que haya en esa casilla. La decisión es `decidir(elemento, casilla)`; todo lo que se pisa, ralentiza o explota es lógica del juego (terreno, Combate3D, `Lanzador3D._golpear`) y lo que se ve
## lo pone `GlifoSueloVfx` (que no decide nada).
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
## suelo firme → capa de tierra que ralentiza, agua o pared → el tramo se corta ahí. La casilla de la jugadora tiene que ser suelo firme (el suelo nace de tierra que existe). Para los demás elementos la flecha se IGNORA (cuestión abierta).
## Lo plantado vive en `Lanzador3D._suelos` (como mucho `MAX_VIVOS`: al pasarse se retira lo más antiguo) y avanza con `Lanzador3D._avanzar_caducidades`.

enum Caso { NADA, PLATAFORMA_HIELO, CAPA_HIELO, PLATAFORMA_TIERRA, CAPA_TIERRA, TRAMPA }
const NOMBRES_CASO: PackedStringArray = ["nada", "plataforma_hielo", "capa_hielo", "plataforma_tierra", "capa_tierra", "trampa"]
const CASO_HUNDE: int = 101                    ## 19/12/2026 (tierra_identidad, lámina 0): paso del tramo sobre agua: la losa se hunde (`TierraHundida`) y el tramo acaba ahí
const CASO_LAVA: int = 100                    ## 18/12 (MS-480): paso del tramo sobre una casilla de lava (`Lava3D.cubrir_con_tierra`); fuera de `Caso` para no mover NOMBRES_CASO

const MAX_VIVOS: int = 6                       ## trampas, capas y placas de hielo vivas a la vez (el suelo se mantiene legible). Un TRAMO de tierra (suelo + flecha) cuenta como UNO (sus capas comparten `grupo`); las losas no cuentan, como siempre
const TRAMO_BASE_CAS: int = 2                  ## casillas que cubre tierra + suelo + flecha sin líneas (28/11, Pablo)
const TRAMO_MAX_CAS: int = 8                   ## tope del tramo (2 + hasta 6 líneas): un puente de 8 casillas ya cruza cualquier precipicio que genera el mapa (`ancho_precipicio` ≤ 5)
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


# ---------------------------------------------------------------------------------------------------------------- la regla

## ¿Qué pasa con este elemento sobre esta casilla? Una de `Caso`. Estática: se mide sin lanzador.
static func decidir(elemento_: String, c: Vector2i) -> int:
	if not Terreno3D.en_mapa(c):
		return Caso.NADA
	var agua: bool = Terreno3D.es_agua(c)                  # líquida y no helada (el hielo físico no cuenta como agua)
	var vacio: bool = Terreno3D.es_vacio(c) or (Terreno3D.es_hueco_cauce(c) and not agua)
	match elemento_:
		"hielo":
			if agua:
				return Caso.PLATAFORMA_HIELO
			return Caso.NADA if vacio else Caso.CAPA_HIELO
		"tierra":
			if agua:
				return Caso.NADA
			return Caso.PLATAFORMA_TIERRA if vacio else Caso.CAPA_TIERRA
	return Caso.NADA if (agua or vacio) else Caso.TRAMPA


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
	if lanzador == null or h == null or h.elemento != "tierra" or not h.suelo or es_tramo(h) or h.glifos.has("posicion"):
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
	return h != null and h.suelo and h.elemento == "tierra" and h.glifos.has("flecha")


## Cuántas casillas cubre el tramo: `TRAMO_BASE_CAS` + 1 por línea (cualquier orientación), con tope `TRAMO_MAX_CAS`.
static func largo_tramo(h: Hechizo) -> int:
	return mini(TRAMO_BASE_CAS + h.glifos_linea(), TRAMO_MAX_CAS)


## El paso (1 casilla) del tramo: el eje dominante de `dir` (como `Lanzador3D.celdas_plataforma_tierra`). Sin dirección, hacia el norte del mapa (0, -1).
static func paso_de(dir: Vector3) -> Vector2i:
	var paso := Vector2i(0, -1)
	if absf(dir.x) > absf(dir.z):
		paso = Vector2i(1 if dir.x > 0.0 else -1, 0)
	elif dir.z > 0.0:
		paso.y = 1
	return paso


## El plan de un tramo: {c0, base, pasos: [{c, caso}], motivo}. `motivo` ≠ "" = no se puede (ninguna casilla, o la de la jugadora no es suelo firme). Solo mira: no construye nada.
static func plan_tramo(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> Dictionary:
	var c0: Vector2i = celda_de_plantar(lanzador, h, origen)
	var plan: Dictionary = {"c0": c0, "base": 0.0, "pasos": [], "motivo": ""}
	if not Terreno3D.en_mapa(c0):
		plan["motivo"] = "fuera del mapa"
		return plan
	if Terreno3D.es_agua(c0):
		plan["motivo"] = "el suelo se tiende desde tierra firme, no desde el agua"
		return plan
	if (Terreno3D.es_vacio(c0) or Terreno3D.es_hueco_cauce(c0)) and not Terreno3D.plataformas_tierra.has(c0):
		plan["motivo"] = "el suelo se tiende desde tierra firme: aquí no hay suelo"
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


## 28/11, del playtest grabado de Pablo en el Lago de la Coca: lanzó tierra + suelo (SIN flecha) ocho veces de pie junto a un hueco de la cola y las ocho se quedó en una capa a sus pies
## (`suelo_plantado … capa_tierra`): no tapó ninguno. Si la casilla de AL LADO, hacia donde apunta, es una poza o un hueco tapable (`Lanzador3D.pozas_tapables`) con agua y sin losa,
## tierra + suelo pone la losa AHÍ (la tapa) en vez de la capa a los pies. Solo esa casilla contigua; para llegar más lejos sigue haciendo falta la flecha (el tramo).
const SIN_TAPA: Vector2i = Vector2i(-9999, -9999)

static func tapa_vecina(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> Vector2i:
	if lanzador == null or h == null or h.elemento != "tierra" or not h.suelo or es_tramo(h) or h.glifos.has("posicion") or lanzador.pozas_tapables.is_empty():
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
	if es_tramo(h):
		return String(plan_tramo(lanzador, h, origen, dir)["motivo"])
	var tapa: Vector2i = tapa_vecina(lanzador, h, origen, dir)
	if tapa != SIN_TAPA:
		return "está la Coca" if lanzador._la_coca_ocupa(tapa) else ""
	if h.elemento == "tierra" and h.suelo and Lava3D.en(c) != null:
		return ""
	var caso_: int = decidir(h.elemento, c)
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
	if es_tramo(h):
		return _plantar_tramo(lanzador, h, origen, dir)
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
	var caso_: int = decidir(h.elemento, c)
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
	PlayLog.event("suelo_tramo", {"celda": [c0.x, c0.y], "casillas": (plan["pasos"] as Array).size(), "dura": snappedf(duracion, 0.1)})
	lanzador.iniciar_tramo(tramo)                 # la casilla 0 sale ya; las demás, cada TRAMO_PASO_S
	return (plan["pasos"] as Array).size()


## Pone la casilla `tramo["i"]` del tramo (la llama `Lanzador3D._avanzar_tramos` cuando le toca). Vuelve a mirar si se puede: si ya no cabe (algo la ocupa, el agua la cubre, la Coca emergió),
## devuelve false y el resto del tramo se corta. Una casilla que ya tiene losa (o la está levantando otra) no se repite pero NO corta.
static func paso_tramo(lanzador: Lanzador3D, tramo: Dictionary) -> bool:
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


static func _montar(lanzador: Lanzador3D, h: Hechizo, c: Vector2i, caso_: int, duracion: float, grupo_id: int = 0) -> GlifoSuelo:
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
	s._dibujar()
	lanzador.registrar_suelo(s)
	return s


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
	var centro: Vector3 = global_position
	var alcance: float = RADIO_TRAMPA_CAS * Terreno3D.casilla
	var golpeados: int = _golpear_en_area(centro, alcance)
	GlifoSueloVfx.iluminar(_vfx as Node3D, color, _lado_m * GlifoSueloVfx.LADO_SIMBOLO_CAS)
	GlifoSueloVfx.explosion(elemento, Vector3(centro.x, Terreno3D.y_pies(celda), centro.z), alcance, color, lanz.mundo if lanz != null and lanz.mundo != null else get_parent())
	PlayLog.event("suelo_trampa", {"elemento": elemento, "celda": [celda.x, celda.y], "pisa": String(pisa.name) if pisa != null else "", "golpeados": golpeados})
	_liberar_en(T_RETIRA_S)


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

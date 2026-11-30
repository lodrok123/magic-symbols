extends RefCounted
## (Sin `class_name` a propósito: se usa con `preload("res://mundo/agua_corriente_3d.gd")`, así no depende de que el editor regenere la caché de clases globales.)

## AGUA QUE CORRE (30/11, Pablo: «hay un sfx nuevo para el agua corriendo; intégralo para este caso y en el generador»).
## Decide, para el oído de la jugadora, qué agua de los alrededores CORRE y cuánto. Solo lo que corre suena a río (`Sfx3D.AMBIENTES.agua`);
## una cuenca llena y en calma, una charca o un lago no suenan: antes sonaba cualquier casilla que `Terreno3D.es_agua` diera por agua.
##
## REGLA GENERAL (sale de las LETRAS y de la SIMULACIÓN; no hay listas de niveles ni marcas en el mapa, así que vale igual para los mapas ya exportados):
##   1. RÍO / ARROYO: una masa de casillas `~` (o `b`: el agua sigue pasando bajo un puente) que sea LARGA y ESTRECHA. La simulación no le da corriente a un río
##      (su nivel está fijado: `corriente_en` vale 0), así que se reconoce por su forma: conexa saltando huecos de `SALTO_HUECO` casillas, `LARGO_RIO_MIN` casillas o más de diagonal de su caja y de
##      grosor medio (área / diagonal) `GROSOR_RIO_MAX` o menos. Una charca, un lago o un pozo lleno son compactos y no cumplen. Las casillas que un surtidor o una
##      compuerta abrieron como cuenca (`Terreno3D.cauces_abiertos`) y los canales de ruinas no cuentan como río: son agua de puzle, y solo suenan si fluyen.
##   2. FLUJO: cualquier casilla con agua cuya CORRIENTE de la simulación (`AguaSim3D.corriente_en`) supere `CORRIENTE_QUIETA`: un cauce que se llena o se vacía,
##      un manantial abierto, un aliviadero, el agua que entra por una compuerta, una cascada. La intensidad crece con la corriente hasta `CORRIENTE_PLENA`.
##   3. Una casilla con las dos cosas cuenta la mayor. El resultado NO suma casillas: es el MÁXIMO de (intensidad × cercanía) de las casillas del radio, de modo que un
##      río de 300 casillas suena igual que uno de 10.

const RADIO_CASILLAS: int = 4              ## a cuántas casillas de agua empieza a oírse (el mismo radio que tenía el río de Jugador3D)
const LARGO_RIO_MIN: float = 8.0           ## diagonal mínima (casillas) de la caja de una masa de `~` para ser río y no charca
const GROSOR_RIO_MAX: float = 3.0          ## área / diagonal máximos de un río (un lago de 9 × 4 sale con 3,7; el río del generador, con ~2)
const SALTO_HUECO: int = 2                 ## casillas de distancia (en cada eje) a las que dos `~` siguen siendo la misma masa: el arroyo del generador va a tramos, con huecos de una casilla de orilla
const MAX_MASA: int = 6000                ## tope de casillas que recorre al clasificar una masa (más ya es el mar: se da por no río)
const INTENSIDAD_RIO: float = 1.0          ## intensidad (0-1) de un río o arroyo
const CORRIENTE_QUIETA: float = 0.2        ## u/s por debajo de los cuales el agua ya no corre (queda un vaivén residual de unas décimas; igual que `Compuerta3D`)
const CORRIENTE_PLENA: float = 1.2         ## u/s a los que el agua suena a pleno (igual que `Compuerta3D`)
const INTENSIDAD_FLUJO_MIN: float = 0.4    ## intensidad de un flujo recién superado `CORRIENTE_QUIETA`; sube hasta 1 en `CORRIENTE_PLENA`
const PROF_FLUJO_MIN: float = 0.02         ## u: bajo esta lámina no se oye (el frente fino de un cauce que empieza a llenarse sí cuenta, pero no el barro mojado)
const PITCH_MIN: float = 0.94              ## tono del bucle con intensidad 0 …
const PITCH_MAX: float = 1.06              ## … y con intensidad 1 (más caudal = algo más agudo)
const T_CACHE_S: float = 3.0               ## s que dura la clasificación de las masas (las letras cambian poco: un cauce que se llena, un puente que cae)

static var _rio: Dictionary = {}           ## Vector2i -> bool: ¿esta casilla es de un río? (cache por masa)
static var _t_cache: float = -999.0
static var _id_sim: int = 0


## Olvida la clasificación (un nivel nuevo, o una prueba que cambia letras a mano).
static func olvidar() -> void:
	_rio.clear()
	_t_cache = -999.0


static func _letra_agua(c: Vector2i) -> bool:
	var l: String = Terreno3D.letra_de(c)
	return l == "~" or l == "b"


## ¿Cuenta la casilla para formar un río? Letra de agua y que no sea agua de puzle (cuenca abierta) ni canal de ruinas.
static func _candidata(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and _letra_agua(c) and not Terreno3D.cauces_abiertos.has(c) and not Terreno3D.es_canal_ruinas(c)


## ¿Es `c` una casilla de RÍO o ARROYO por su forma? (ver la cabecera, punto 1). No mira si ahora lleva agua: eso lo mira `intensidad_en`.
static func es_rio(c: Vector2i) -> bool:
	var ahora: float = float(Time.get_ticks_msec()) / 1000.0
	var sim_id: int = Terreno3D.agua_sim.get_instance_id() if Terreno3D.agua_sim != null else 0
	if sim_id != _id_sim or ahora - _t_cache > T_CACHE_S or ahora < _t_cache:
		_rio.clear()
		_id_sim = sim_id
		_t_cache = ahora
	if _rio.has(c):
		return bool(_rio[c])
	if not _candidata(c):
		return false
	var masa: Array = [c]
	var vistas: Dictionary = {c: true}
	var i: int = 0
	var mn := c
	var mx := c
	while i < masa.size() and masa.size() <= MAX_MASA:
		var q: Vector2i = masa[i]
		i += 1
		mn = Vector2i(mini(mn.x, q.x), mini(mn.y, q.y))
		mx = Vector2i(maxi(mx.x, q.x), maxi(mx.y, q.y))
		for dy in range(-SALTO_HUECO, SALTO_HUECO + 1):
			for dx in range(-SALTO_HUECO, SALTO_HUECO + 1):
				var o: Vector2i = q + Vector2i(dx, dy)
				if (dx != 0 or dy != 0) and not vistas.has(o) and _candidata(o):
					vistas[o] = true
					masa.append(o)
	var veredicto: bool = masa.size() <= MAX_MASA and es_forma_de_rio(masa.size(), mx - mn + Vector2i.ONE)
	for q in masa:
		_rio[q] = veredicto
	return veredicto


## El criterio de forma, aparte para poder medirlo: `area` casillas dentro de una caja de `caja` (ancho, alto) casillas.
static func es_forma_de_rio(area: int, caja: Vector2i) -> bool:
	var diagonal: float = Vector2(caja).length()
	return diagonal >= LARGO_RIO_MIN and float(area) / diagonal <= GROSOR_RIO_MAX


## Intensidad (0-1) con la que CORRE el agua en la casilla `c` ahora mismo (0 = quieta o seca): máximo de la de río y la del flujo.
static func intensidad_en(c: Vector2i) -> float:
	if not Terreno3D.en_mapa(c):
		return 0.0
	var sim: AguaSim3D = Terreno3D.agua_sim
	var f: float = 0.0
	if sim != null and not Terreno3D.hielo_fisico(c) and sim.profundidad_casilla(c) >= PROF_FLUJO_MIN:
		var v: float = sim.corriente_en(Terreno3D.centro_de(c, 0.0)).length()
		if v >= CORRIENTE_QUIETA:
			f = lerpf(INTENSIDAD_FLUJO_MIN, 1.0, clampf((v - CORRIENTE_QUIETA) / (CORRIENTE_PLENA - CORRIENTE_QUIETA), 0.0, 1.0))
	var r: float = 0.0
	if _letra_agua(c) and es_rio(c):
		var con_agua: bool = Terreno3D.es_agua(c) or (sim != null and Terreno3D.letra_de(c) == "b" and sim.es_agua_casilla(c) and not Terreno3D.hielo_fisico(c))
		if sim == null:
			con_agua = Terreno3D.es_agua(c)       # sin simulación, la letra manda (como `Terreno3D.es_agua`)
		if con_agua:
			r = INTENSIDAD_RIO
	return maxf(f, r)


## Lo que se oye desde la casilla `c0`: x = volumen lineal 0-1 (intensidad × cercanía; el MÁXIMO de las casillas del radio, no la suma), y = la intensidad de la que gana
## (para el tono). Cercanía = 1 pegada al agua y 0 a `RADIO_CASILLAS + 1` casillas, como el río de siempre.
static func oido(c0: Vector2i) -> Vector2:
	var mejor := Vector2.ZERO
	var tope: float = float(RADIO_CASILLAS) + 1.0
	for dy in range(-RADIO_CASILLAS, RADIO_CASILLAS + 1):
		for dx in range(-RADIO_CASILLAS, RADIO_CASILLAS + 1):
			var cerca: float = 1.0 - Vector2(dx, dy).length() / tope
			if cerca <= 0.0:
				continue
			var c: Vector2i = c0 + Vector2i(dx, dy)
			if not Terreno3D.en_mapa(c):
				continue
			var inten: float = intensidad_en(c)
			if inten <= 0.0:
				continue
			var vol: float = inten * cerca
			if vol > mejor.x:
				mejor = Vector2(vol, inten)
	return mejor


## El tono del bucle para una intensidad dada.
static func tono(intensidad: float) -> float:
	return lerpf(PITCH_MIN, PITCH_MAX, clampf(intensidad, 0.0, 1.0))

## Caminos3D · D2 de docs/PLAN_EOW.md (21/10, Juego): rutas de los enemigos sobre las CASILLAS del mapa.
##
## Por qué casillas y no malla: la navegación de EoW es una rejilla de columnas, y con altura entera A* sobre casillas basta y se recalcula barato
## cuando la magia cambia el terreno (un muro de tierra, un puente de hielo).
##
## CÓMO SE MODELA LA ALTURA (AStarGrid2D no tiene aristas con regla propia, solo casillas sólidas):
##   · La SOLIDEZ por casilla va en el AStarGrid2D nativo: bloqueo de Terreno3D, agua (`es_agua`: de verdad, sin helar) y fuera de mapa. Es la misma regla de
##     quien camina (`Terreno3D.pisable`). Sin diagonales que corten esquinas (DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES).
##   · La ALTURA es una propiedad de la ARISTA (pasar de a a b solo si |nivel(a) - nivel(b)| <= 1), no de la casilla, así que no cabe en la rejilla. Se
##     resuelve en dos tiempos: (1) se pide la ruta al A* nativo (rapidísimo); (2) se comprueba cada paso con `arista_ok`. Si todos valen (lo normal: el
##     terreno casi nunca tiene escalones de 2+), esa es la ruta. Si alguno no vale, se busca con un A* PROPIO pequeño que sí conoce las aristas (más lento,
##     por eso solo se usa cuando hace falta). Si el nativo no halla ruta, tampoco la habrá con la regla de altura (solo la restringe más).
##   · La altura NO se guarda: se lee de Terreno3D al comprobar, así que un cambio de «altura» solo ha de refrescar la solidez de esa casilla (por si pasó
##     a ser sólida o dejó de serlo), no reconstruir nada.
##
## INVALIDACIÓN: escucha `Mundo3D.casilla_cambio` («bloqueo», «altura», «agua», «hielo», «letra») y refresca SOLO esa casilla. Se reconstruye entera al
## cambiar de nivel (otro Mundo3D, otro lado de mapa o otra maqueta) o con `reiniciar()`. Sin Mundo3D en el árbol nadie avisa: en ese caso quien cambie
## el terreno por su cuenta debe llamar a `avisar_cambio(c)` (las pruebas sin mundo lo hacen).
##
## USO: una instancia compartida por nivel (`Caminos3D.compartido()`), no una por goblin. Las funciones estáticas `camino`, `transitable`... la usan.
class_name Caminos3D
extends RefCounted

## Qué avisos de `casilla_cambio` pueden cambiar si una casilla se pisa.
const AVISOS: PackedStringArray = ["bloqueo", "altura", "agua", "hielo", "letra"]
## Diferencia máxima de nivel entre dos casillas vecinas por la que se puede pasar (como el jugador: sube/baja un escalón, no dos).
const SALTO_MAX: int = 1
## Una ruta guardada debe revisarse antes del siguiente paso si ha cambiado
## una superficie de cruce, incluso cuando la ruta anterior estaba vacía.
static var revision_pasos: int = 0
const COSTE_DIAGONAL: float = 1.4142135
## Tope del contador de versión de las marcas del A* propio (Int32); al llegar se vuelven a poner a cero.
const VERSION_MAX: int = 2000000000

static var _yo: Caminos3D = null

var _a: AStarGrid2D = null
var _lado: int = 0
var _id_mundo: int = 0                 ## instance_id del Mundo3D al que escucha (0 = ninguno)
var _id_maqueta: int = 0               ## instance_id de Terreno3D.mundo_s cuando se construyó (otro = otro nivel)
var reconstrucciones: int = 0          ## cuántas veces se ha reconstruido entera (para las pruebas)
var refrescos: int = 0                 ## cuántas casillas se han refrescado por aviso (para las pruebas)
var rutas_propias: int = 0             ## cuántas veces hizo falta el A* propio por una arista de altura

# Espejo y memoria de trabajo del A* propio (se reutilizan entre búsquedas: nada se asigna por consulta).
var _solida := PackedByteArray()       ## 1 = casilla no transitable (la misma verdad que el AStarGrid2D, sin pasar por él)
var _nivel := PackedInt32Array()       ## niveles de tierra volcados de Terreno3D.alturas al empezar cada búsqueda propia
var _g := PackedFloat32Array()
var _padre := PackedInt32Array()
var _marca := PackedInt32Array()       ## == _version si `_g` y `_padre` de la casilla valen en la búsqueda en curso
var _cerrado := PackedInt32Array()     ## == _version si la casilla ya se cerró en la búsqueda en curso
var _h_ids := PackedInt32Array()       ## montículo binario: ids y prioridades en paralelo
var _h_pri := PackedFloat32Array()
var _version: int = 0

# 13/11 (tarea 19) · COMPONENTES CONEXAS con la regla de altura: «sin ruta» al instante. Una consulta sin ruta con alturas hacía que el A* propio recorriera todo lo alcanzable
# antes de rendirse (p99 de varios ms). Aquí cada casilla pisable lleva la etiqueta de su componente (8 vecinas, con la MISMA regla de arista que el A* propio: solidez de la
# vecina, salto de nivel <= SALTO_MAX y, en diagonal, las dos casillas del lado); si origen y destino tienen etiquetas distintas, no hay ruta (ni con la regla nativa, que es
# más laxa). INVALIDACIÓN: cualquier aviso de cambio (`avisar_cambio`) o reconstrucción la deja sucia; se recalcula (~lado² casillas, barato frente a un A* propio entero) solo cuando
# una consulta la necesita: antes de lanzar el A* propio, o cuando el nativo no halló ruta (así las siguientes «sin ruta» ya salen gratis). Las casillas que `camino` solidifica
# un momento por sus obstáculos solo RESTRINGEN, así que unas etiquetas sin ellas siguen valiendo para decir «no hay»; pero no se recalculan mientras estén puestas.
var _comp := PackedInt32Array()        ## etiqueta de componente por casilla (0 = no pisable)
var _comp_limpio: bool = false         ## false = hay que recalcular `_comp` antes de fiarse de ella
var _obstaculos_puestos: bool = false  ## true mientras `camino` tiene casillas solidificadas de más (no se calculan componentes con ellas)
var _cola_comp := PackedInt32Array()   ## cola del recorrido (se reutiliza)
var componentes_calculadas: int = 0    ## cuántas veces se recalcularon (para las pruebas)
var sin_ruta_rapidas: int = 0          ## cuántas consultas se contestaron «sin ruta» por las etiquetas, sin buscar (para las pruebas)


# ---------------------------------------------------------------------------------------------------------------------
#  API estática (la que usa la IA)
# ---------------------------------------------------------------------------------------------------------------------

## La instancia compartida; la reconstruye si el nivel cambió desde la última vez.
static func compartido() -> Caminos3D:
	if _yo == null:
		_yo = Caminos3D.new()
	_yo._asegurar()
	return _yo


## Olvida lo construido (cambio de nivel explícito, o una prueba que monta otro terreno).
static func reiniciar() -> void:
	if _yo != null:
		_yo._desconectar()
	_yo = null


## Ruta de casilla a casilla, INCLUYENDO la de salida y la de llegada (`desde == hasta` → solo esa). Vacía si no hay.
static func camino(desde: Vector2i, hasta: Vector2i, obstaculos: Dictionary = {}) -> Array[Vector2i]:
	var red: Caminos3D = compartido()
	if red._a == null:
		return []
	var cambios: Array[Vector2i] = []
	for c: Vector2i in obstaculos:
		if red._a.region.has_point(c) and not red._a.is_point_solid(c):
			red._a.set_point_solid(c)
			red._solida[c.y * red._lado + c.x] = 1
			cambios.append(c)
	red._obstaculos_puestos = not cambios.is_empty()
	var ruta: Array[Vector2i] = red.buscar(desde, hasta)
	red._obstaculos_puestos = false
	for c in cambios:
		red._a.set_point_solid(c, false)
		red._solida[c.y * red._lado + c.x] = 0
	return ruta


## ¿Se puede estar de pie en esta casilla? (la regla de la IA para andar, sin empuje.)
## 22/10 (cauce hondo): un foso (`Terreno3D.es_cauce_hondo`, 0,94 u de caída) NO se rutea: los goblins lo RODEAN, como el agua. Lo mismo que ya hacen en `_puede_estar`
## (un salto de más de 0,6 u de suelo no se pisa de un paso); así no se tiran al foso en mitad de una persecución. Quien ya esté dentro (empujado) sale, que la casilla de
## salida sí vale (ver `buscar`).
static func transitable(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) \
			and Terreno3D.pisable(c, 99, false, 99, false) \
			and not Terreno3D.es_agua(c) \
			and not Terreno3D.es_cauce_hondo(c)


## ¿Se puede ANDAR en línea recta de `a` a `b`? (distinto de ver: el río o un escalón no cortan la vista pero sí el paso.) Recorre las casillas que atraviesa
## la recta: cada una debe poder pisarse y estar al mismo nivel que la de salida. Las casillas bloqueadas con forma conocida («parcial»: un barril, un arbusto)
## NO cuentan como obstáculo: el goblin las roza deslizando, como siempre, y no merece la pena rodearlas con una ruta.
static func recta_andable(a: Vector3, b: Vector3) -> bool:
	var d: Vector3 = b - a
	d.y = 0.0
	var largo: float = d.length()
	if largo < 0.01:
		return true
	var ini: Vector2i = Terreno3D.celda_de(a)
	var fin: Vector2i = Terreno3D.celda_de(b)
	var nivel: int = Terreno3D.altura_en(ini)
	var previa: Vector2i = ini
	var paso: float = Terreno3D.casilla * 0.25
	var rec: float = paso
	while true:
		var c: Vector2i = fin if rec >= largo else Terreno3D.celda_de(a + d / largo * rec)
		if c != previa:
			if not transitable(c) and not Terreno3D.es_parcial(c):
				return false
			if Terreno3D.altura_en(c) != nivel:
				return false
			previa = c
		if rec >= largo:
			return true
		rec += paso
	return true


## ¿Se puede pasar de `a` a `b` (vecinas, en ocho direcciones)? Solo mira la altura y, en diagonal, que no corte una esquina: la solidez de
## `b` y de las dos casillas del lado la pone `transitable`.
## 22/12/2026 (cuestas): con rampas en el mapa las alturas se cuentan en cuartos de nivel, para que un enemigo suba por la rampa y no por el corte de la terraza.
const Cuestas = preload("res://mundo/cuestas_3d.gd")
static var _salto: int = SALTO_MAX


static func _alto(c: Vector2i) -> int:
	return Cuestas.cuartos(c) if Cuestas.activo else Terreno3D.altura_en(c)


static func arista_ok(a: Vector2i, b: Vector2i) -> bool:
	if absi(_alto(a) - _alto(b)) > _salto:
		return false
	if a.x != b.x and a.y != b.y:
		# Diagonal: el paso por cualquiera de las dos casillas del lado ha de ser también posible (no se rasca una esquina).
		for m: Vector2i in [Vector2i(b.x, a.y), Vector2i(a.x, b.y)]:
			if not transitable(m) \
					or absi(_alto(a) - _alto(m)) > _salto \
					or absi(_alto(m) - _alto(b)) > _salto:
				return false
	return true


# ---------------------------------------------------------------------------------------------------------------------
#  Instancia
# ---------------------------------------------------------------------------------------------------------------------

## Reconstruye la rejilla entera. Cuesta ~lado² comprobaciones de casilla: solo al cambiar de nivel.
func reconstruir() -> void:
	reconstrucciones += 1
	_salto = 2 if Cuestas.activo else SALTO_MAX
	_lado = Terreno3D.lado_del_mapa()
	if _lado <= 0:
		_a = null
		return
	var celdas: int = _lado * _lado
	_solida.resize(celdas)
	_solida.fill(0)
	_nivel.resize(celdas)
	_g.resize(celdas)
	_padre.resize(celdas)
	_marca.resize(celdas)
	_marca.fill(0)
	_cerrado.resize(celdas)
	_cerrado.fill(0)
	_version = 0
	_comp_limpio = false
	var a := AStarGrid2D.new()
	a.region = Rect2i(0, 0, _lado, _lado)
	a.cell_size = Vector2.ONE
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES     # sin cortar esquinas bloqueadas
	a.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	a.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	a.update()
	for y in range(_lado):
		for x in range(_lado):
			if not transitable(Vector2i(x, y)):
				a.set_point_solid(Vector2i(x, y), true)
				_solida[y * _lado + x] = 1
	_a = a


## Refresca SOLO esta casilla. Devuelve true si su solidez cambió.
func avisar_cambio(c: Vector2i) -> bool:
	if _a == null or not _a.region.has_point(c):
		return false
	refrescos += 1
	_comp_limpio = false                       # 13/11: un aviso puede cambiar solidez o altura (y con ellas las componentes), aunque la solidez de esta casilla no cambie
	var solida: bool = not transitable(c)
	if _a.is_point_solid(c) == solida:
		return false
	_a.set_point_solid(c, solida)
	_solida[c.y * _lado + c.x] = 1 if solida else 0
	return true


## Ruta de `desde` a `hasta` (incluidas ambas). Vacía si no hay o si alguna de las dos no se puede pisar... salvo la de salida: quien ya está
## encima (un goblin empujado a una casilla rara) puede salir de ella.
func buscar(desde: Vector2i, hasta: Vector2i) -> Array[Vector2i]:
	var vacia: Array[Vector2i] = []
	if _a == null or not _a.region.has_point(desde) or not _a.region.has_point(hasta) or _a.is_point_solid(hasta):
		return vacia
	if desde == hasta:
		return [desde]
	var salida_solida: bool = _a.is_point_solid(desde)
	# 13/11: con etiquetas al día, otra componente = sin ruta, sin buscar. (Si la salida es sólida no hay etiqueta suya: se busca como siempre.)
	if _comp_limpio and not salida_solida and _comp[desde.y * _lado + desde.x] != _comp[hasta.y * _lado + hasta.x]:
		sin_ruta_rapidas += 1
		return vacia
	if salida_solida:
		_a.set_point_solid(desde, false)
	var p: Array[Vector2i] = _a.get_id_path(desde, hasta)
	if salida_solida:
		_a.set_point_solid(desde, true)
	if p.is_empty():
		_actualizar_componentes()                # el nativo ha recorrido todo lo alcanzable para nada: que la próxima «sin ruta» salga gratis
		return p
	if not _ruta_vale_con_alturas(p):
		_actualizar_componentes()                # el A* propio es lo caro: si las etiquetas dicen que no hay ruta, ni se lanza
		if _comp_limpio and not salida_solida and _comp[desde.y * _lado + desde.x] != _comp[hasta.y * _lado + hasta.x]:
			sin_ruta_rapidas += 1
			return vacia
		rutas_propias += 1
		return _buscar_con_alturas(desde, hasta)
	return p


## Recalcula las etiquetas de componente si están sucias (y no hay obstáculos de `camino` puestos). Recorrido en anchura sobre las casillas pisables con la regla de arista del A* propio.
func _actualizar_componentes() -> void:
	if _comp_limpio or _obstaculos_puestos or _a == null:
		return
	componentes_calculadas += 1
	var lado: int = _lado
	var n: int = lado * lado
	_comp.resize(n)
	_comp.fill(0)
	_volcar_niveles()
	var etiqueta: int = 0
	for s in range(n):
		if _solida[s] == 1 or _comp[s] != 0:
			continue
		etiqueta += 1
		_comp[s] = etiqueta
		_cola_comp.resize(0)
		_cola_comp.append(s)
		var i: int = 0
		while i < _cola_comp.size():
			var u: int = _cola_comp[i]
			i += 1
			var ux: int = u % lado
			var uy: int = u / lado
			var nu: int = _nivel[u]
			for dy in range(-1, 2):
				var vy: int = uy + dy
				if vy < 0 or vy >= lado:
					continue
				for dx in range(-1, 2):
					if dx == 0 and dy == 0:
						continue
					var vx: int = ux + dx
					if vx < 0 or vx >= lado:
						continue
					var v: int = vy * lado + vx
					if _comp[v] != 0 or _solida[v] == 1 or absi(nu - _nivel[v]) > _salto:
						continue
					if dx != 0 and dy != 0:
						var m1: int = uy * lado + vx
						var m2: int = vy * lado + ux
						if _solida[m1] == 1 or _solida[m2] == 1:
							continue
						var n1: int = _nivel[m1]
						var n2: int = _nivel[m2]
						var nv: int = _nivel[v]
						if absi(nu - n1) > _salto or absi(n1 - nv) > _salto or absi(nu - n2) > _salto or absi(n2 - nv) > _salto:
							continue
					_comp[v] = etiqueta
					_cola_comp.append(v)
	_comp_limpio = true


## Vuelca los niveles de tierra de `Terreno3D.alturas` a `_nivel` (lineal por casilla).
func _volcar_niveles() -> void:
	_nivel.fill(0)
	for c: Vector2i in Terreno3D.alturas:
		if c.x >= 0 and c.y >= 0 and c.x < _lado and c.y < _lado:
			_nivel[c.y * _lado + c.x] = _alto(c)
	if Cuestas.activo:
		for c: Vector2i in Cuestas.rampas:
			if c.x >= 0 and c.y >= 0 and c.x < _lado and c.y < _lado:
				_nivel[c.y * _lado + c.x] = _alto(c)


## ¿Vale la ruta del A* nativo con la regla de altura? Mismo criterio que `arista_ok` en cada paso, pero leyendo la solidez del espejo `_solida` (sin recorrer
## Terreno3D por cada lado de diagonal). Sin ninguna altura de tierra en el mapa todo está a nivel 0: solo queda la esquina, que el A* nativo ya no corta.
func _ruta_vale_con_alturas(p: Array[Vector2i]) -> bool:
	if Terreno3D.alturas.is_empty():
		return true
	for i in range(p.size() - 1):
		var a: Vector2i = p[i]
		var b: Vector2i = p[i + 1]
		var na: int = _alto(a)
		var nb: int = _alto(b)
		if absi(na - nb) > _salto:
			return false
		if a.x != b.x and a.y != b.y:
			var m1 := Vector2i(b.x, a.y)
			var m2 := Vector2i(a.x, b.y)
			if _solida[m1.y * _lado + m1.x] == 1 or _solida[m2.y * _lado + m2.x] == 1:
				return false
			var n1: int = _alto(m1)
			var n2: int = _alto(m2)
			if absi(na - n1) > _salto or absi(n1 - nb) > _salto or absi(na - n2) > _salto or absi(n2 - nb) > _salto:
				return false
	return true


## A* propio con la regla de altura en cada arista. Montón binario con ids lineales y/x; ~lado² nodos como mucho. Solo se llama si la ruta nativa
## pisó un escalón de 2+ niveles.
## Optimizado (24/10, D2): sin asignar por búsqueda (g, padre y cerrado se reutilizan con una marca de versión en lugar de rellenarse), solidez desde el espejo
## `_solida`, niveles volcados de `Terreno3D.alturas` a un array lineal (una lectura por casilla de tierra en vez de varias por arista) y bucle con enteros, sin Vector2i.
## Mismo orden de vecinos, mismos costes (float32 en g y en el montón) y mismo desempate que antes: devuelve la MISMA ruta.
func _buscar_con_alturas(desde: Vector2i, hasta: Vector2i) -> Array[Vector2i]:
	var vacia: Array[Vector2i] = []
	var lado: int = _lado
	var n: int = lado * lado
	_version += 1
	if _version >= VERSION_MAX:
		_marca.fill(0)
		_cerrado.fill(0)
		_version = 1
	var ver: int = _version
	_volcar_niveles()
	_h_ids.resize(0)
	_h_pri.resize(0)
	var i0: int = desde.y * lado + desde.x
	var i1: int = hasta.y * lado + hasta.x
	var hx: int = hasta.x
	var hy: int = hasta.y
	_g[i0] = 0.0
	_padre[i0] = -1
	_marca[i0] = ver
	_monton_poner(_h_ids, _h_pri, i0, _octil(desde, hasta))
	while not _h_ids.is_empty():
		var u: int = _monton_sacar(_h_ids, _h_pri)
		if _cerrado[u] == ver:
			continue
		_cerrado[u] = ver
		if u == i1:
			break
		var ux: int = u % lado
		var uy: int = u / lado
		var nu: int = _nivel[u]
		var gu: float = _g[u]
		for dy in range(-1, 2):
			var vy: int = uy + dy
			if vy < 0 or vy >= lado:
				continue
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				var vx: int = ux + dx
				if vx < 0 or vx >= lado:
					continue
				var v: int = vy * lado + vx
				if _solida[v] == 1:
					continue
				var nv: int = _nivel[v]
				if absi(nu - nv) > _salto:
					continue
				var coste: float = 1.0
				if dx != 0 and dy != 0:
					# Diagonal: las dos casillas del lado también han de poder pasarse (no se rasca una esquina).
					var m1: int = uy * lado + vx
					var m2: int = vy * lado + ux
					if _solida[m1] == 1 or _solida[m2] == 1:
						continue
					var n1: int = _nivel[m1]
					var n2: int = _nivel[m2]
					if absi(nu - n1) > _salto or absi(n1 - nv) > _salto or absi(nu - n2) > _salto or absi(n2 - nv) > _salto:
						continue
					coste = COSTE_DIAGONAL
				var ng: float = gu + coste
				if _marca[v] != ver or ng < _g[v]:
					_marca[v] = ver
					_g[v] = ng
					_padre[v] = u
					var ddx: int = absi(vx - hx)
					var ddy: int = absi(vy - hy)
					_monton_poner(_h_ids, _h_pri, v, ng + (float(maxi(ddx, ddy)) + (COSTE_DIAGONAL - 1.0) * float(mini(ddx, ddy))))
	if _marca[i1] != ver or _padre[i1] == -1:
		return vacia
	var ids: PackedInt32Array = PackedInt32Array()
	var k: int = i1
	while k != -1:
		ids.append(k)
		k = _padre[k]
	var r: Array[Vector2i] = []
	r.resize(ids.size())
	for j in range(ids.size()):
		var idc: int = ids[ids.size() - 1 - j]
		r[j] = Vector2i(idc % lado, idc / lado)
	return r


static func _octil(a: Vector2i, b: Vector2i) -> float:
	var dx: int = absi(a.x - b.x)
	var dy: int = absi(a.y - b.y)
	return float(maxi(dx, dy)) + (COSTE_DIAGONAL - 1.0) * float(mini(dx, dy))


static func _monton_poner(ids: PackedInt32Array, pri: PackedFloat32Array, id: int, p: float) -> void:
	ids.append(id)
	pri.append(p)
	var i: int = ids.size() - 1
	while i > 0:
		var padre: int = (i - 1) / 2
		if pri[padre] <= pri[i]:
			break
		var ti: int = ids[i]
		var tp: float = pri[i]
		ids[i] = ids[padre]
		pri[i] = pri[padre]
		ids[padre] = ti
		pri[padre] = tp
		i = padre


static func _monton_sacar(ids: PackedInt32Array, pri: PackedFloat32Array) -> int:
	var r: int = ids[0]
	var ult: int = ids.size() - 1
	ids[0] = ids[ult]
	pri[0] = pri[ult]
	ids.resize(ult)
	pri.resize(ult)
	var i: int = 0
	while true:
		var l: int = 2 * i + 1
		var m: int = i
		if l < ult and pri[l] < pri[m]:
			m = l
		if l + 1 < ult and pri[l + 1] < pri[m]:
			m = l + 1
		if m == i:
			break
		var ti: int = ids[i]
		var tp: float = pri[i]
		ids[i] = ids[m]
		pri[i] = pri[m]
		ids[m] = ti
		pri[m] = tp
		i = m
	return r


# ---------------------------------------------------------------------------------------------------------------------
#  Vigilar el nivel
# ---------------------------------------------------------------------------------------------------------------------

## Reconstruye (y se reengancha a los avisos) si el nivel es otro que el de la última vez.
func _asegurar() -> void:
	var mundo: Mundo3D = Mundo3D.actual
	var id_m: int = mundo.get_instance_id() if mundo != null else 0
	var id_q: int = Terreno3D.mundo_s.get_instance_id() if Terreno3D.mundo_s != null and is_instance_valid(Terreno3D.mundo_s) else 0
	if _a != null and _lado == Terreno3D.lado_del_mapa() and id_m == _id_mundo and id_q == _id_maqueta:
		return
	_desconectar()
	_id_mundo = id_m
	_id_maqueta = id_q
	if mundo != null:
		mundo.casilla_cambio.connect(_al_cambiar)
	reconstruir()


func _desconectar() -> void:
	if _id_mundo != 0 and is_instance_id_valid(_id_mundo):
		var viejo: Object = instance_from_id(_id_mundo)
		if viejo is Mundo3D and (viejo as Mundo3D).casilla_cambio.is_connected(_al_cambiar):
			(viejo as Mundo3D).casilla_cambio.disconnect(_al_cambiar)
	_id_mundo = 0


func _al_cambiar(c: Vector2i, que: String) -> void:
	if AVISOS.has(que):
		if avisar_cambio(c) and que in ["letra","hielo","agua"]:
			revision_pasos += 1

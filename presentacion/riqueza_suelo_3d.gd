extends RefCounted
## RIQUEZA DEL SUELO DE HIERBA (26/11/2026). Pablo: «que el suelo con hierba, cuando se genere, también genere hierba corta, flores pequeñas, etc.
## Es solo para darle riqueza a la escena». Sobre todo suelo de hierba del nivel (letras `.` claro, `,` hierba corta y `v` hierba alta) siembra, por
## LOTES (MultiMesh, los de siempre de la maqueta), y SIN colisión:
##   · matas de hierba corta de varios modelos (papel `hierba_corta` de la tabla: pack Pure Nature, musgo, trébol de Lost Cave…),
##   · flores pequeñas en CORROS: cada mancha de flores lleva sobre todo UN modelo (papel `flor`),
##   · de vez en cuando una roca pequeña, una rama o una raíz caída (papeles `roca` y `tronco`),
##   · y, muy de vez en cuando, un resto de ruina suelto (papel `ruina`): en el BOSQUE enlaza con el bioma de las ruinas; con estilo «ruinas» hay muchos.
## Qué piezas valen y con qué peso: `presentacion/tabla_decorado_bioma.gd`. Qué cantidad: las constantes de aquí (Pablo las afina).
##
## Reglas: nunca sobre caminos `g`, losas `R`, agua, marcadores, piezas de puzle, cofres ni casillas ocupadas (bloqueadas, con runa, con pieza del `.tscn`,
## con algo ya puesto cerca); menos densidad en el CENTRO de los claros (zona de combate) y más en los bordes; manchas por ruido, no confeti
## uniforme; todo determinista: cada casilla y cada mata salen de la semilla del mapa (`semilla_decorado`) y de la posición, igual en cada partida.
## Lo llama `PruebaTest2._sembrar_riqueza_suelo` (interruptor `riqueza_suelo`) antes de construir los lotes. Sin `class_name`: se carga con preload.

const TABLA = preload("res://presentacion/tabla_decorado_bioma.gd")

## --- LA HIERBA CORTA ---
const HIERBA: Dictionary = {
	"tam_mancha": 3.4,        ## casillas: tamaño de las manchas de hierba corta (el ruido de valor; una mancha ≈ 1,5 × esto)
	"umbral": 0.40,           ## por debajo de este valor del ruido no hay matas (claro de tierra pelada); a partir de aquí entran
	"suave": 0.22,            ## de 0 a la densidad plena entre `umbral` y `umbral + suave`
	"por_casilla": 5.0,       ## matas por casilla en el corazón de una mancha, sobre `.` y en el borde del claro
	"zona_modelo": 2.6,       ## casillas: tamaño de la zona donde domina un mismo modelo de mata
	"pureza": 0.65,           ## probabilidad de que una mata sea del modelo que domina su zona (el resto, de cualquiera)
	"escala": Vector2(0.8, 1.3),
	"margen": 0.30,           ## u: distancia mínima al borde con una casilla que no es hierba (camino, agua, piedra…)
	"libre": 0.55,            ## u: distancia mínima a cualquier cosa ya puesta (adornos, piezas, marcadores)
	"modelos": 4,             ## modelos DISTINTOS de mata como mucho en cada trozo de 7×7 casillas (cada uno es un lote, o sea una llamada de dibujo más); 0 = sin límite
	"tope": 1800,             ## matas como mucho en el mapa
}
## --- LAS FLORES ---
const FLOR: Dictionary = {
	"tam_corro": 4.6,         ## casillas: tamaño de los corros de flores
	"umbral": 0.60,           ## solo los corazones de las manchas de ruido llevan flores (más alto = menos corros)
	"suave": 0.14,
	"por_casilla": 4.0,       ## flores por casilla en el corazón de un corro
	"zona_modelo": 5.0,       ## casillas: zona de un mismo modelo de flor (un corro es casi de una sola especie)
	"pureza": 0.85,
	"escala": Vector2(0.85, 1.25),
	"margen": 0.45,
	"libre": 0.35,
	"modelos": 3,             ## ídem para las flores
	"tope": 800,
}
## --- ROCAS PEQUEÑAS Y RAMAS ---
const ROCA: Dictionary = {"prob": 0.035, "tope": 45, "escala": Vector2(0.8, 1.3), "margen": 0.6, "libre": 0.9, "modelos": 2}
const TRONCO: Dictionary = {"prob": 0.030, "tope": 35, "escala": Vector2(0.85, 1.25), "margen": 0.6, "libre": 0.9, "modelos": 2}
## --- RESTOS DE RUINA SUELTOS (Stylescape) ---
## `prob`: probabilidad por casilla de claro de llevar un resto; en el bosque, casi ninguno (enlaza con el bioma ruinas); en el estilo «ruinas», muchos.
const RUINA: Dictionary = {
	"prob_bosque": 0.008, "tope_bosque": 6,
	"prob_ruinas": 0.045, "tope_ruinas": 80,
	"prob_pantano": 0.0, "tope_pantano": 0,
	"escala": Vector2(0.9, 1.1), "margen": 0.7, "libre": 1.1,
	"lejos_de_muro": 1,       ## casillas: en el BOSQUE, ni en las pegadas a un `#` (que no parezcan caídos de la masa de árboles); 0 = en cualquiera. En las ruinas, en cualquiera
}
## --- DÓNDE: más en los bordes de los claros, menos en el centro ---
const DENSIDAD: Dictionary = {
	"borde": 1.0,             ## multiplicador en las casillas pegadas a lo que no es hierba (la masa de árboles, el camino, el agua)
	"centro": 0.35,           ## ídem en el CENTRO del claro (zona de combate: que no se pierda lo que pasa)
	"radio_centro": 3,        ## casillas hasta lo no-hierba a partir de las cuales ya es «centro» (entre 1 y esto, se mezcla)
	# multiplicador por letra: `.` claro · `,` hierba corta (que ya lleva sus briznas) · `v` hierba alta (que la tapa; solo flores sueltas)
	"letra_hierba": {".": 1.0, ",": 0.55, "v": 0.0},
	"letra_flor": {".": 1.0, ",": 0.7, "v": 0.25},
}

## --- ATRACCIÓN (2/12/2026): raíces, ramas y hojarasca A LOS PIES de los árboles del borde, no repartidas al azar por el claro ---
## Cada árbol de una casilla `#` que toca hierba puede llevar una o dos piezas del papel `tronco` en un anillo alrededor de su tronco, del lado de la hierba,
## con la pieza girada hacia fuera del tronco. Si el mapa no tiene árboles (muros que no son masa de árboles), los troncos salen sueltos como antes (`TRONCO`).
const ATRAE: Dictionary = {
	"prob": 0.30,                    ## probabilidad de que un árbol del borde lleve algo a sus pies
	"segundo": 0.35,                 ## probabilidad de que, si lleva, lleve dos
	"dist": Vector2(0.95, 1.7),      ## u: del tronco a la pieza (la hierba empieza a ~1,15 u del centro de la casilla del árbol)
	"abanico": 25.0,                 ## grados: cuánto se abre respecto a la dirección de la casilla de hierba elegida
	"giro_suelto": 20.0,             ## grados: cuánto se desvía la pieza de la línea tronco -> fuera
	"libre": 0.6,                    ## u: distancia mínima a cualquier cosa ya puesta
	"tope": 60,                      ## piezas como mucho en el mapa; si sobran árboles se quedan los de mejor rango (repartidos por todo el mapa, no los del norte)
}
## --- EVITACIÓN SUAVE (2/12/2026): la hierba y las flores no se cortan en seco; se hacen más pequeñas y ralas al acercarse ---
## `borde`: a lo que no es hierba (camino, agua, losas…), medido desde el `margen` de cada capa. `solido`: al contorno de una pieza del juego (cofre, brasero,
## marcador: su casilla entera), de una roca, de un resto de ruina o de un tronco. Los árboles de la masa `#` NO cuentan (el borde del claro es lo más poblado).
const SUAVE: Dictionary = {
	"fundido_borde": 0.7,            ## u a partir del `margen` en las que el efecto se apaga
	"escala_borde": 0.55,            ## tamaño de una mata justo en el margen (1 = sin encoger)
	"densidad_borde": 0.45,          ## parte de las matas que quedan justo en el margen (1 = todas)
	"fundido_solido": 0.8,           ## u a partir del contorno de la pieza
	"escala_solido": 0.6,
	"densidad_solido": 0.5,
	"radio_pieza": 0.5,              ## contorno de una pieza del juego, en casillas (0,5 = su casilla entera)
	"radio_resto": 0.3,              ## u: contorno de una roca, un tronco o un resto de ruina de esta capa
}

var _stats: Dictionary = {}


## Siembra. `m` = la maqueta (PruebaTest2); `S` = lado de la casilla; `y` = altura del suelo (ALTO - HUNDIR); `estilo`; `semilla`; `con_pack`.
## Devuelve las cuentas: {"hierba": n, "flores": n, "rocas": n, "troncos": n, "ruinas": n, "especies": n, "arboles": n, "junto_a_arbol": n, "encogidas": n}.
## DOS PASADAS: primero lo grande (troncos junto a los árboles, rocas, restos de ruina) y después la hierba y las flores, que así lo rodean y se encogen a su lado.
func sembrar(m: Node, S: float, y: float, estilo: String, semilla: int, con_pack: bool) -> Dictionary:
	_stats = {"hierba": 0, "flores": 0, "rocas": 0, "troncos": 0, "ruinas": 0, "especies": 0, "arboles": 0, "junto_a_arbol": 0, "encogidas": 0}
	if estilo == "cueva":
		return _stats
	var filas_hierba: Array = TABLA.filas(estilo, "hierba_corta", con_pack)
	var filas_flor: Array = TABLA.filas(estilo, "flor", con_pack)
	var filas_roca: Array = TABLA.filas(estilo, "roca", con_pack)
	var filas_tronco: Array = TABLA.filas(estilo, "tronco", con_pack)
	var filas_ruina: Array = TABLA.filas(estilo, "ruina", con_pack)
	var ocupado: Dictionary = m._ocupacion_adornos()
	var puzle: Dictionary = {}
	for q in m._celdas_puzle_del_mapa():
		puzle[q] = true
	var lado: int = m._lado
	var dist: Dictionary = _distancias(m, lado)
	var usadas: Dictionary = {}
	var sal: int = 700 + posmod(semilla, 997)
	var tope_ruina: int = int(RUINA["tope_" + _clave_ruina(estilo)])
	var prob_ruina: float = float(RUINA["prob_" + _clave_ruina(estilo)])
	var solidos: Dictionary = _solidos(m, S, puzle)
	# PASADA 1 · lo grande. Los troncos, a los pies de los árboles del borde; si el mapa no tiene árboles, sueltos como antes.
	var con_arboles: bool = not filas_tronco.is_empty() and _troncos_junto_a_arboles(m, S, y, filas_tronco, ocupado, solidos, usadas, puzle, sal + 40)
	for cz in range(lado):
		for cx in range(lado):
			var c := Vector2i(cx, cz)
			var tipo: int = _casilla(m, c, estilo, puzle)
			if tipo == 0:
				continue
			var d: int = int(dist.get(c, 99))
			var centro: float = smoothstep(1.0, float(DENSIDAD["radio_centro"]), float(d))
			if tipo == 1:
				var r: float = m._hash(cx, cz, sal + 20) % 10000 / 10000.0
				if r < float(ROCA["prob"]) * (1.0 - 0.6 * centro) and int(_stats["rocas"]) < int(ROCA["tope"]) and not filas_roca.is_empty():
					_sembrar_uno(m, c, S, y, filas_roca, ROCA, ocupado, solidos, usadas, sal + 21, "rocas")
				elif not con_arboles and r > 1.0 - float(TRONCO["prob"]) * (1.0 - 0.6 * centro) and int(_stats["troncos"]) < int(TRONCO["tope"]) and not filas_tronco.is_empty():
					_sembrar_uno(m, c, S, y, filas_tronco, TRONCO, ocupado, solidos, usadas, sal + 22, "troncos")
			# restos de ruina (Stylescape): no en el centro del claro; cada uno es un nodo, no un lote
			if prob_ruina > 0.0 and int(_stats["ruinas"]) < tope_ruina and not filas_ruina.is_empty() and d >= (0 if estilo == "ruinas" else int(RUINA["lejos_de_muro"])) + 1:
				if m._hash(cx, cz, sal + 30) % 100000 / 100000.0 < prob_ruina:
					_poner_ruina(m, c, S, y, filas_ruina, ocupado, solidos, sal + 31)
	# PASADA 2 · la hierba corta y las flores, alrededor de lo anterior
	for cz in range(lado):
		for cx in range(lado):
			var c2 := Vector2i(cx, cz)
			if _casilla(m, c2, estilo, puzle) != 1:
				continue
			var l: String = m._letra(c2)
			var centro2: float = smoothstep(1.0, float(DENSIDAD["radio_centro"]), float(int(dist.get(c2, 99))))
			var dens_dist: float = lerpf(float(DENSIDAD["borde"]), float(DENSIDAD["centro"]), centro2)
			if int(_stats["hierba"]) < int(HIERBA["tope"]) and not filas_hierba.is_empty():
				var k_h: float = float(DENSIDAD["letra_hierba"][l]) * dens_dist * _mancha(m, c2, sal + 1, HIERBA)
				_sembrar_celda(m, c2, S, y, k_h * float(HIERBA["por_casilla"]), HIERBA, filas_hierba, ocupado, solidos, usadas, sal + 11, "hierba")
			if int(_stats["flores"]) < int(FLOR["tope"]) and not filas_flor.is_empty():
				var k_f: float = float(DENSIDAD["letra_flor"][l]) * dens_dist * _mancha(m, c2, sal + 2, FLOR)
				_sembrar_celda(m, c2, S, y, k_f * float(FLOR["por_casilla"]), FLOR, filas_flor, ocupado, solidos, usadas, sal + 12, "flores")
	_stats["especies"] = usadas.size()
	for id in usadas:
		m._ids_sin_sombra[id] = true
	return _stats


## Qué admite la casilla: 0 = nada · 1 = hierba (todo) · 2 = solo restos de ruina (losa `R` o enlosada del estilo «ruinas»).
func _casilla(m: Node, c: Vector2i, estilo: String, puzle: Dictionary) -> int:
	var l: String = m._letra(c)
	var es_hierba: bool = DENSIDAD["letra_hierba"].has(l)
	# 27/11 (`ruinas_completas`): una casilla con losa entera pintada en el suelo no lleva hierba ni flores, pero sí restos de ruina (escombros, piedras)
	var enlosada: bool = not (m._rc_enlosada as Dictionary).is_empty() and (m._rc_enlosada as Dictionary).has(c)
	if enlosada:
		es_hierba = false
	if not es_hierba and not (estilo == "ruinas" and (l == "R" or enlosada)):
		return 0
	if not _apta(m, c, puzle, enlosada):
		return 0
	return 1 if es_hierba else 2


## Casilla -> Array[Vector3] (x, z, radio del contorno) de lo que la hierba rodea ENCOGIÉNDOSE: las piezas que puso `_poner` fuera de la masa `#`, los marcadores,
## los reactivos y las casillas de las piezas de puzle del .txt. La capa añade después sus rocas, troncos y restos de ruina (`_anotar_solido`).
func _solidos(m: Node, S: float, puzle: Dictionary) -> Dictionary:
	var sol: Dictionary = {}
	var r: float = float(SUAVE["radio_pieza"]) * S
	for reg in m._registro:
		if m._letra((reg as Array)[1]) == "#":
			continue
		var o: Vector3 = ((reg as Array)[2] as Transform3D).origin
		_anotar_solido(sol, o.x, o.z, r, S)
	for c in m._marca_tf:
		var o2: Vector3 = (m._marca_tf[c] as Transform3D).origin
		_anotar_solido(sol, o2.x, o2.z, r, S)
	for rc in m._reactivos:
		if is_instance_valid(rc):
			_anotar_solido(sol, (rc as Node3D).position.x, (rc as Node3D).position.z, r, S)
	for q in puzle:
		_anotar_solido(sol, (float((q as Vector2i).x) + 0.5) * S, (float((q as Vector2i).y) + 0.5) * S, r, S)
	return sol


func _anotar_solido(sol: Dictionary, x: float, z: float, radio: float, S: float) -> void:
	var k := Vector2i(floori(x / S), floori(z / S))
	if not sol.has(k):
		sol[k] = []
	(sol[k] as Array).append(Vector3(x, z, radio))


## ATRACCIÓN: las piezas del papel `tronco` a los pies de los árboles del borde (ver `ATRAE`). false si el mapa no tiene árboles en su masa `#`.
func _troncos_junto_a_arboles(m: Node, S: float, y: float, filas: Array, ocupado: Dictionary, solidos: Dictionary, usadas: Dictionary, puzle: Dictionary, sal: int) -> bool:
	var elegidos: Array = []       # [rango, x, z, casilla del árbol, casillas de hierba vecinas]
	var n_arboles: int = 0
	for reg in m._registro:
		var c: Vector2i = (reg as Array)[1]
		if m._letra(c) != "#" or not TABLA.es_arbol(String((reg as Array)[0])):
			continue
		n_arboles += 1
		var h: int = m._hash(c.x, c.y, sal)
		if float(posmod(h, 10000)) / 10000.0 >= float(ATRAE["prob"]):
			continue
		var vecinas: Array = []
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var q := c + Vector2i(dx, dz)
				if q != c and DENSIDAD["letra_hierba"].has(m._letra(q)) and _apta(m, q, puzle):
					vecinas.append(q)
		if vecinas.is_empty():
			continue
		var o: Vector3 = ((reg as Array)[2] as Transform3D).origin
		elegidos.append([posmod(m._hash(c.x, c.y, sal + 3), 1000003), o.x, o.z, c, vecinas])
	_stats["arboles"] = n_arboles
	if n_arboles == 0:
		return false
	# el tope se reparte por RANGO (un número fijo de cada árbol), no por orden de recorrido: si sobran, se quedan salteados por todo el mapa
	elegidos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and (a[3] as Vector2i) < (b[3] as Vector2i)))
	var rango: Vector2 = ATRAE["dist"]
	for e in elegidos:
		if int(_stats["troncos"]) >= int(ATRAE["tope"]):
			break
		var ca: Vector2i = e[3]
		var tronco := Vector2(float(e[1]), float(e[2]))
		var rng := RandomNumberGenerator.new()
		rng.seed = m._hash(ca.x, ca.y, sal + 7)
		var n: int = 2 if rng.randf() < float(ATRAE["segundo"]) else 1
		for i in range(n):
			var q2: Vector2i = (e[4] as Array)[rng.randi() % (e[4] as Array).size()]
			var hacia: Vector2 = Vector2((float(q2.x) + 0.5) * S, (float(q2.y) + 0.5) * S) - tronco
			var dir: Vector2 = hacia.normalized().rotated(deg_to_rad(rng.randf_range(-float(ATRAE["abanico"]), float(ATRAE["abanico"]))))
			var pt: Vector2 = tronco + dir * rng.randf_range(rango.x, rango.y)
			var giro: float = atan2(dir.x, dir.y) + deg_to_rad(rng.randf_range(-float(ATRAE["giro_suelto"]), float(ATRAE["giro_suelto"])))
			var cp := Vector2i(floori(pt.x / S), floori(pt.y / S))
			if not DENSIDAD["letra_hierba"].has(m._letra(cp)) or not _apta(m, cp, puzle):
				continue
			var p := Vector3(pt.x, y, pt.y)
			if not _lejos(m, p, cp, S, float(TRONCO["margen"])) or _cerca(p, ocupado, S, float(ATRAE["libre"])):
				continue
			var id: String = TABLA.elegir_de(_del_trozo(m, filas, cp, int(TRONCO.get("modelos", 0)), sal), rng.randi())
			if _poner(m, S, id, p, TRONCO, rng, ocupado, usadas, 1.0, giro):
				_anotar_solido(solidos, p.x, p.z, float(SUAVE["radio_resto"]), S)
				_stats["troncos"] = int(_stats["troncos"]) + 1
				_stats["junto_a_arbol"] = int(_stats["junto_a_arbol"]) + 1
	return true


## EVITACIÓN SUAVE: (densidad, escala), las dos de 0 a 1, de una mata en `p` según lo cerca que queda de lo que no es hierba y del contorno de un sólido.
func _suave(m: Node, p: Vector3, c: Vector2i, S: float, aj: Dictionary, solidos: Dictionary) -> Vector2:
	var tb: float = smoothstep(float(aj["margen"]), float(aj["margen"]) + float(SUAVE["fundido_borde"]), _dist_borde(m, p, c, S))
	var ts: float = smoothstep(0.0, float(SUAVE["fundido_solido"]), _dist_solido(p, solidos, S))
	return Vector2(lerpf(float(SUAVE["densidad_borde"]), 1.0, tb) * lerpf(float(SUAVE["densidad_solido"]), 1.0, ts),
		lerpf(float(SUAVE["escala_borde"]), 1.0, tb) * lerpf(float(SUAVE["escala_solido"]), 1.0, ts))


## Distancia de `p` al contorno del sólido más cercano (en su casilla o en las 8 de alrededor); muy grande si no hay ninguno.
func _dist_solido(p: Vector3, solidos: Dictionary, S: float) -> float:
	var k := Vector2i(floori(p.x / S), floori(p.z / S))
	var mejor: float = 1.0e9
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var lista: Variant = solidos.get(k + Vector2i(dx, dz))
			if lista == null:
				continue
			for o in (lista as Array):
				mejor = minf(mejor, Vector2((o as Vector3).x, (o as Vector3).y).distance_to(Vector2(p.x, p.z)) - (o as Vector3).z)
	return mejor


func _clave_ruina(estilo: String) -> String:
	return "ruinas" if estilo == "ruinas" else ("pantano" if estilo == "pantano" else "bosque")


## Cuánta «mancha» hay en la casilla (0..1): ruido de valor de la maqueta (`_vruido`), con el umbral y la suavidad de `ajustes`.
func _mancha(m: Node, c: Vector2i, sal: int, ajustes: Dictionary) -> float:
	var n: float = m._vruido((Vector2(c) + Vector2(0.5, 0.5)) / float(ajustes.get("tam_mancha", ajustes.get("tam_corro", 4.0))), sal)
	n = n * 0.75 + m._vruido((Vector2(c) + Vector2(0.5, 0.5)) / (float(ajustes.get("tam_mancha", ajustes.get("tam_corro", 4.0))) * 0.4), sal + 5) * 0.25
	var u: float = float(ajustes["umbral"])
	return smoothstep(u, u + float(ajustes["suave"]), n)


## ¿Se puede poner decorado suelto en la casilla? Hierba o tierra pisable, sin nada de juego encima.
func _apta(m: Node, c: Vector2i, puzle: Dictionary, enlosada: bool = false) -> bool:
	if m._bloqueadas.has(c) or m._sin_hierba.has(c) or m._celdas_pieza.has(c) or puzle.has(c):
		return false
	if m._germinadas.has(c) or m._junto_a_agua(c):
		return false
	var t: int = m._tipo_suelo(c)
	return t == 0 or m._letra(c) == "R" or enlosada


## Distancia (en casillas, 1 = pegada) de cada casilla de hierba hasta la casilla más cercana que NO es hierba (`#`, camino, agua, losas, marcadores…).
## Se rellena desde el borde hacia dentro; lo que queda a `radio_centro` o más es el «centro» del claro.
func _distancias(m: Node, lado: int) -> Dictionary:
	var dist: Dictionary = {}
	var cola: Array = []
	var tope: int = int(DENSIDAD["radio_centro"])
	for cz in range(lado):
		for cx in range(lado):
			var c := Vector2i(cx, cz)
			if not DENSIDAD["letra_flor"].has(m._letra(c)):
				dist[c] = 0
				cola.append(c)
	var i: int = 0
	while i < cola.size():
		var c2: Vector2i = cola[i]
		i += 1
		var dc: int = int(dist[c2])
		if dc >= tope:
			continue
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c2 + dv
			if q.x < 0 or q.y < 0 or q.x >= lado or q.y >= lado or dist.has(q):
				continue
			dist[q] = dc + 1
			cola.append(q)
	return dist


## `esperado` piezas (entero + probabilidad del resto) repartidas por la casilla `c`, cada una con su modelo (el de la zona o uno cualquiera).
func _sembrar_celda(m: Node, c: Vector2i, S: float, y: float, esperado: float, aj: Dictionary, filas: Array, ocupado: Dictionary, solidos: Dictionary, usadas: Dictionary,
		sal: int, clave: String) -> void:
	if esperado <= 0.02:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = m._hash(c.x, c.y, sal)
	# Los claros entre grupos mantienen legibles los objetos y las orillas.
	var fraga: bool = m.get("nivel") == "Bosque01Prototipo01"
	var centro := Vector2.ZERO
	if fraga:
		var parche := sin(c.x*1.72+c.y*0.52)+cos(c.y*1.55-c.x*0.72)
		if parche < -0.22:
			return
		esperado *= 1.38
		centro = Vector2(rng.randf_range(0.31,0.69),rng.randf_range(0.31,0.69))
	var n: int = int(esperado)
	if rng.randf() < esperado - float(n):
		n += 1
	for i in range(n):
		if int(_stats[clave]) >= int(aj["tope"]):
			return
		var p := Vector3((float(c.x) + rng.randf_range(0.06, 0.94)) * S, y, (float(c.y) + rng.randf_range(0.06, 0.94)) * S)
		if fraga:
			var u := centro + Vector2.from_angle(i*2.4+rng.randf_range(-0.3,0.3))*minf(0.32,0.174*sqrt(float(i)))
			p.x = (c.x+u.x)*S
			p.z = (c.y+u.y)*S
		if not _lejos(m, p, c, S, float(aj["margen"])) or _cerca(p, ocupado, S, float(aj["libre"])):
			continue
		# evitación suave: junto a un camino, al agua o a una pieza, menos matas y más pequeñas
		var sv: Vector2 = _suave(m, p, c, S, aj, solidos)
		if rng.randf() >= sv.x:
			continue
		var lista: Array = _del_trozo(m, filas, c, int(aj.get("modelos", 0)), sal)
		var zk := Vector2i(floori(p.x / (float(aj["zona_modelo"]) * S)), floori(p.z / (float(aj["zona_modelo"]) * S)))
		var domina: String = TABLA.elegir_de(lista, m._hash(zk.x, zk.y, sal + 50))
		var id: String = domina if rng.randf() < float(aj["pureza"]) else TABLA.elegir_de(lista, rng.randi())
		if _poner(m, S, id, p, aj, rng, ocupado, usadas, sv.y):
			_stats[clave] = int(_stats[clave]) + 1
			if sv.y < 0.98:
				_stats["encogidas"] = int(_stats["encogidas"]) + 1


func _sembrar_uno(m: Node, c: Vector2i, S: float, y: float, filas: Array, aj: Dictionary, ocupado: Dictionary, solidos: Dictionary, usadas: Dictionary, sal: int, clave: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = m._hash(c.x, c.y, sal)
	var p := Vector3((float(c.x) + rng.randf_range(0.2, 0.8)) * S, y, (float(c.y) + rng.randf_range(0.2, 0.8)) * S)
	if not _lejos(m, p, c, S, float(aj["margen"])) or _cerca(p, ocupado, S, float(aj["libre"])):
		return
	if _poner(m, S, TABLA.elegir_de(_del_trozo(m, filas, c, int(aj.get("modelos", 0)), sal), rng.randi()), p, aj, rng, ocupado, usadas):
		_anotar_solido(solidos, p.x, p.z, float(SUAVE["radio_resto"]), S)
		_stats[clave] = int(_stats[clave]) + 1


## Las filas de `filas` que valen en el trozo de 7×7 casillas de `c`: como mucho `n` modelos distintos (elegidos por peso según el trozo y la semilla); el mismo
## trozo siempre da los mismos. Cada modelo distinto de un trozo es un lote (una llamada de dibujo) más. n = 0: todas.
var _trozos: Dictionary = {}


func _del_trozo(m: Node, filas: Array, c: Vector2i, n: int, sal: int) -> Array:
	if n <= 0 or filas.size() <= n:
		return filas
	var clave := Vector3i(floori(c.x / 7.0), floori(c.y / 7.0), sal)
	if _trozos.has(clave):
		return _trozos[clave]
	var ids: Dictionary = {}
	var sub: Array = []
	var i: int = 0
	while sub.size() < n and i < n * 6:
		var id: String = TABLA.elegir_de(filas, m._hash(clave.x, clave.y, sal + 90 + i * 17))
		if id != "" and not ids.has(id):
			ids[id] = true
			for f in filas:
				if String(f[0]) == id:
					sub.append(f)
					break
		i += 1
	_trozos[clave] = sub if not sub.is_empty() else filas
	return _trozos[clave]


## Mete una pieza en el lote de su id (la maqueta las dibuja con MultiMesh). false si el modelo no existe en esta máquina.
## `mul` multiplica la escala (evitación suave); `giro` (radianes) fija hacia dónde mira su +Z (atracción); sin él, giro libre.
func _poner(m: Node, S: float, id_pedido: String, p: Vector3, aj: Dictionary, rng: RandomNumberGenerator, ocupado: Dictionary, usadas: Dictionary,
		mul: float = 1.0, giro: float = INF) -> bool:
	if id_pedido == "":
		return false
	var id: String = m._id_real(id_pedido)
	if m._plantilla(id).is_empty():
		return false
	var r: Vector2 = aj["escala"]
	var esc: float = rng.randf_range(r.x, r.y) * mul
	var libre: float = rng.randf() * TAU
	if not m._lotes.has(id):
		m._lotes[id] = []
	(m._lotes[id] as Array).append(Transform3D(Basis(Vector3.UP, libre if is_inf(giro) else giro).scaled(Vector3.ONE * esc), p))
	usadas[id] = true
	var k := Vector2i(floori(p.x / S), floori(p.z / S))
	if not ocupado.has(k):
		ocupado[k] = []
	(ocupado[k] as Array).append(Vector2(p.x, p.z))
	return true


func _poner_ruina(m: Node, c: Vector2i, S: float, y: float, filas: Array, ocupado: Dictionary, solidos: Dictionary, sal: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = m._hash(c.x, c.y, sal)
	var p := Vector3((float(c.x) + rng.randf_range(0.25, 0.75)) * S, y, (float(c.y) + rng.randf_range(0.25, 0.75)) * S)
	if not _lejos(m, p, c, S, float(RUINA["margen"])) or _cerca(p, ocupado, S, float(RUINA["libre"])):
		return
	var id: String = TABLA.elegir_de(filas, rng.randi())
	if id == "":
		return
	var r: Vector2 = RUINA["escala"]
	var esc: float = rng.randf_range(r.x, r.y)
	var giro: float = rng.randf() * TAU
	var nodo: Node3D = m._poner_escena(id, c, Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * esc), p), false)
	if nodo == null:
		return
	var k := Vector2i(floori(p.x / S), floori(p.z / S))
	if not ocupado.has(k):
		ocupado[k] = []
	(ocupado[k] as Array).append(Vector2(p.x, p.z))
	_anotar_solido(solidos, p.x, p.z, float(SUAVE["radio_resto"]), S)
	_stats["ruinas"] = int(_stats["ruinas"]) + 1


## ¿El punto está a `margen` o más de cualquier casilla vecina que no es de hierba/claro (camino, agua, piedra, marcadores…)? Los `#` no cuentan.
func _lejos(m: Node, p: Vector3, c: Vector2i, S: float, margen: float) -> bool:
	return _dist_borde(m, p, c, S) >= margen


## Distancia de `p` (en la casilla `c`) a la casilla vecina más cercana que no es de hierba/claro; muy grande si las 8 lo son. Los `#` no cuentan.
func _dist_borde(m: Node, p: Vector3, c: Vector2i, S: float) -> float:
	var mejor: float = 1.0e9
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var q := c + Vector2i(dx, dz)
			var l: String = m._letra(q)
			if l == "." or l == "," or l == "v" or l == "#":
				continue
			var ex: float = maxf(maxf(float(q.x) * S - p.x, p.x - float(q.x + 1) * S), 0.0)
			var ez: float = maxf(maxf(float(q.y) * S - p.z, p.z - float(q.y + 1) * S), 0.0)
			mejor = minf(mejor, sqrt(ex * ex + ez * ez))
	return mejor


func _cerca(p: Vector3, oc: Dictionary, S: float, radio: float) -> bool:
	var k := Vector2i(floori(p.x / S), floori(p.z / S))
	var q := Vector2(p.x, p.z)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var lista: Variant = oc.get(k + Vector2i(dx, dz))
			if lista == null:
				continue
			for o in (lista as Array):
				if (o as Vector2).distance_to(q) < radio:
					return true
	return false

extends RefCounted
## EXTERIOR DE LAS RUINAS DE INTERIOR (3/12/2026). Pablo: «quiero que rellenes los bordes negros, puedes crear vegetación sutil exterior».
## En las ruinas de interior la masa de muro (`#` que no da a suelo) era un suelo NEGRO sin nada. Ahora es tierra oscura con musgo y, encima,
## vegetación BAJA y apagada del pack Pure Nature (musgo, hierba, helechos, hojarasca, alguna piedra y algún arbusto): lo de fuera de las salas
## se lee como ruina comida por el bosque, sin competir con el suelo jugable.
## Reglas: solo en casillas `#` cuyas ocho vecinas tampoco son suelo (así nada asoma junto a los muros del pack ni tapa una puerta); por manchas de
## ruido, no confeti; todo por LOTES (MultiMesh de la maqueta) y sin colisión; determinista (semilla del mapa + casilla). Escala UNIFORME (regla de
## Pablo: los assets no se deforman). Lo llama `PruebaTest2._sembrar_exterior_ruinas` antes de construir los lotes. Sin `class_name`: preload.

## Suelo de la masa de muro (antes casi negro y sin luz: `OSCURO_INTERIOR`): la HIERBA DEL TERRENO del juego (presentacion/hierba_terreno.gd,
## la que Pablo aceptó el 2/12), oscurecida y algo apagada para que no compita con las salas, y CON luz: el techo le da sombra y los boquetes la
## alumbran. Si la textura no está en esta máquina, un verde musgo liso.
const HierbaTerreno = preload("res://presentacion/hierba_terreno.gd")
const SUELO: Color = Color(0.20, 0.23, 0.15)
const TINTE_TEXTURA: Color = Color(0.58, 0.62, 0.46)     # 7/12 (Pablo: «1 a 6», punto 5: «verde oscuro liso»): antes (0,42; 0,46; 0,36)
const CASILLAS_POR_REPETICION: float = 2.0


static func material_suelo() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ResourceLoader.exists(HierbaTerreno.COLOR):
		mat.albedo_texture = load(HierbaTerreno.COLOR) as Texture2D
		mat.albedo_color = TINTE_TEXTURA
		if ResourceLoader.exists(HierbaTerreno.NORMAL):
			mat.normal_enabled = true
			mat.normal_texture = load(HierbaTerreno.NORMAL) as Texture2D
			mat.normal_scale = 1.2
	else:
		mat.albedo_color = SUELO
	return mat


## Qué se siembra: [id, peso, escala mínima, escala máxima]. Solo plantas bajas (lo alto taparía las salas con la cámara inclinada).
## 3/12, 2.ª pasada: fuera la hierba y el musgo «fantasy forest» y el helecho cyrtomium (salían AZULADOS) y los arbustos (manchas grandes y
## claras, nada sutiles); hierba de monte y de pradera, pequeña, en su lugar.
const PLANTAS: Array = [
	["pn_mountains_grass1", 3.0, 0.5, 0.8],
	["pn_mountains_grass2", 3.0, 0.5, 0.8],
	["pn_mountains_grass3", 2.0, 0.5, 0.8],
	["pn_meadows_grass1", 2.0, 0.5, 0.8],
	["pn_meadows_grass2", 2.0, 0.5, 0.8],
	["pn_mountains_fern1", 2.5, 0.6, 0.9],
	["pn_mountains_fern2", 2.0, 0.6, 0.9],
	["pn_fantasyforest_deadleaves1", 3.0, 0.8, 1.2],
	["pn_fantasyforest_deadleaves2", 3.0, 0.8, 1.2],
	["pn_mountains_pebble1", 2.0, 0.7, 1.2],
	["pn_mountains_pebble2", 2.0, 0.7, 1.2],
]
## 7/12 (tarjeta «Ruinas de interior: huecos verdes con plantas entre salas»): en los HUECOS CERRADOS (masa de muro que no llega al borde del mapa: el espacio
## entre dos salas, dentro de la ruina) el prado con helechos rompía la sensación de interior. Ahí va tierra oscura (`material_hueco`) con hojarasca,
## piedras y cascotes del pack, menos densos; la hierba y los helechos quedan para el exterior (lo que da al borde del mapa).
const PLANTAS_HUECO: Array = [
	["pn_fantasyforest_deadleaves1", 3.0, 0.7, 1.1],
	["pn_fantasyforest_deadleaves2", 3.0, 0.7, 1.1],
	["pn_mountains_pebble1", 2.5, 0.7, 1.2],
	["pn_mountains_pebble2", 2.5, 0.7, 1.2],
	["ss_rubble_02", 1.0, 0.8, 1.1],
]
const MINIMO_HUECO: float = 1.0
const POR_CASILLA_HUECO: float = 3.0
const TIERRA_HUECO: Color = Color(0.34, 0.28, 0.22)     ## tierra parda, algo cálida (la luz de las ruinas es fría). 0,17 salía casi negro bajo el techo: parecía un agujero


## ¿Va con la tierra del hueco esta casilla `#`? Las del hueco y las de la franja junto al muro que tocan un hueco (si no, quedaba un borde verde).
static func en_hueco(huecos: Dictionary, c: Vector2i) -> bool:
	if huecos.is_empty():
		return false
	if huecos.has(c):
		return true
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if huecos.has(c + Vector2i(dx, dy)):
				return true
	return false


## Tierra oscura del suelo de los huecos cerrados (sin textura de hierba).
static func material_hueco() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = TIERRA_HUECO
	return mat


## Las casillas `#` de los huecos cerrados: componentes (4 vecinas) de casillas de MASA (`#` sin suelo en sus ocho vecinas: se avanza solo por masa, no
## por los muros finos, que unen todo con el anillo de fuera) que no tocan el borde del mapa. Vector2i -> true.
static func huecos_cerrados(m: Node) -> Dictionary:
	var res: Dictionary = {}
	var visto: Dictionary = {}
	var lado: int = int(m._lado)
	for yy in range(lado):
		for x in range(m._mapa[yy].length()):
			var c0 := Vector2i(x, yy)
			if visto.has(c0) or not _es_masa(m, c0):
				continue
			var comp: Array = [c0]
			visto[c0] = true
			var abierto: bool = false
			var i: int = 0
			while i < comp.size():
				var c: Vector2i = comp[i]
				i += 1
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = c + d
					if not m._en_mapa(q) or m._letra(q) == " ":
						abierto = true
						continue
					if visto.has(q) or not _es_masa(m, q):
						continue
					visto[q] = true
					comp.append(q)
			if not abierto:
				for c in comp:
					res[c] = true
	return res


const MANCHA: float = 3.0           ## casillas: tamaño de las manchas de vegetación
const UMBRAL: float = 0.22          ## por debajo de este ruido, solo el mínimo
const MINIMO: float = 3.0           ## plantas por casilla en cualquier sitio del exterior (que no queden calvas)
const POR_CASILLA: float = 9.0      ## plantas por casilla en el corazón de una mancha
const TOPE: int = 45000             ## plantas como mucho en el mapa (RuinasGlifos pedía ~15 000; con la densidad del 7/12, unas 35 000)
const HUNDIR: float = 0.03          ## u que se hunde cada planta (que no flote sobre el suelo)


## Siembra en `m._lotes`. `S` lado de casilla, `y` altura del suelo. Devuelve {"plantas": n, "casillas": n, "especies": n}.
func sembrar(m: Node, S: float, y: float, semilla: int) -> Dictionary:
	var tabla: Array = _tabla(m, PLANTAS)
	var tabla_h: Array = _tabla(m, PLANTAS_HUECO)
	var validas: Array = tabla[0]
	var pesos: Array = tabla[1]
	var total: float = float(tabla[2])
	if validas.is_empty():
		return {"plantas": 0, "casillas": 0, "especies": 0}
	var huecos: Dictionary = huecos_cerrados(m)
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla * 31 + 7
	ruido.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
	ruido.frequency = 1.0 / MANCHA
	var n: int = 0
	var casillas: int = 0
	var usadas: Dictionary = {}
	for yy in range(m._lado):
		for x in range(m._mapa[yy].length()):
			var c := Vector2i(x, yy)
			if not _masa(m, c):
				continue
			casillas += 1
			var r: float = (ruido.get_noise_2d(float(x), float(yy)) + 1.0) * 0.5
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(Vector3i(x, yy, semilla))
			var hueco: bool = huecos.has(c) and not (tabla_h[0] as Array).is_empty()
			var cuantas: float = (MINIMO_HUECO + POR_CASILLA_HUECO * clampf((r - UMBRAL) / 0.25, 0.0, 1.0)) if hueco \
				else (MINIMO + POR_CASILLA * clampf((r - UMBRAL) / 0.25, 0.0, 1.0))
			var v_c: Array = tabla_h[0] if hueco else validas
			var p_c: Array = tabla_h[1] if hueco else pesos
			var t_c: float = float(tabla_h[2]) if hueco else total
			var k: int = int(cuantas) + (1 if rng.randf() < cuantas - floorf(cuantas) else 0)
			for i in range(k):
				if n >= TOPE:
					break
				var tirada: float = rng.randf() * t_c
				var j: int = 0
				while j < p_c.size() - 1 and tirada > float(p_c[j]):
					j += 1
				var pl: Array = v_c[j]
				var pos := Vector3((float(x) + rng.randf()) * S, y - HUNDIR, (float(yy) + rng.randf()) * S)
				var esc: float = rng.randf_range(float(pl[1]), float(pl[2]))
				var id: String = String(pl[0])
				if not m._lotes.has(id):
					m._lotes[id] = []
				(m._lotes[id] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * esc), pos))
				usadas[id] = true
				n += 1
	return {"plantas": n, "casillas": casillas, "especies": usadas.size()}


static func _es_masa(m: Node, c: Vector2i) -> bool:
	if not m._en_mapa(c) or m._letra(c) != "#":
		return false
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var q: Vector2i = c + Vector2i(dx, dy)
			if m._en_mapa(q) and m._letra(q) != "#" and m._letra(q) != " ":
				return false
	return true


## [especies válidas [id, esc_min, esc_max], pesos acumulados, total] de una tabla de siembra (sin las que no están en esta máquina).
func _tabla(m: Node, plantas: Array) -> Array:
	var validas: Array = []
	var pesos: Array = []
	var total: float = 0.0
	for p in plantas:
		var id: String = m._id_real(String(p[0]))
		if m._plantilla(id).is_empty():
			continue
		validas.append([id, float(p[2]), float(p[3])])
		total += float(p[1])
		pesos.append(total)
	return [validas, pesos, total]


## Casilla de la masa de muro: `#` sin suelo en ninguna de sus ocho vecinas.
func _masa(m: Node, c: Vector2i) -> bool:
	if m._letra(c) != "#":
		return false
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var q: Vector2i = c + Vector2i(dx, dy)
			if m._en_mapa(q) and m._letra(q) != "#" and m._letra(q) != " ":
				return false
	return true

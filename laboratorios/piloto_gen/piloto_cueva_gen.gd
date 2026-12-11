extends "res://laboratorios/piloto_cueva/piloto_cueva_v5.gd"
## ASPECTO PILOTO PARA CUEVAS GENERADAS (11/12/2026). Pablo: «Sí, sigue», a la tarjeta «Generador: aspecto de cueva (suelo 59, luz tenue, vestido V5, hitos) atado a
## las salas con nombre». Parámetro `aspecto_piloto: true` con estilo «cueva» (ver `aspecto_piloto` en herramientas/generador_mapas/exportador_mapa.gd).
##
## Lo mismo que escenas/cueva_terra_fina.gd (la escena hecha a mano de la Cueva de Terra Fina, que NO se toca), pero SIN coordenadas fijas: lo que allí son constantes
## (SALAS_TF, HITOS_TF, RECORRIDO_TF, POZOS_TF, SUELO_TF, SITIOS_TF) sale aquí del MAPA que se carga (mundo/datos_nivel/mapas/<nivel>.txt), que se lee antes de montar nada:
##   · zonas   = las líneas `; zona x0,y0..x1,y1 <luz> … nombre=<id> [rotulo=…] tema=<tema>` (el generador escribe el tema de cada sala: `_vestir_cueva`);
##   · piezas  = las `; pieza` (puzles, cofres, braseros, salidas…) y sus `celdas=`: ni los focos, ni los hitos, ni el suelo se ponen encima;
##   · focos   = por cada zona con tema, la casilla de suelo junto a una pared, lo más lejos posible de las piezas y de las entradas y salidas de la zona
##               (la antorcha de pie de la sala; de ella reparte V4 el tema por el suelo);
##   · hitos   = «frente» en la sala de mina más grande SIN puzle; «raiz» (barrido) en la sala del inicio; «cristales» en una sala de cristales con sitio lejos de sus piezas.
##               Si no cabe, no se pone (push_warning, no error);
##   · recorrido y pozo de luz en la sala de mina de los hitos; suelo de la prueba 59 (zonas húmedas en rincones y lajas) en salas sin puzle; sitios = entrada, cada sala con rótulo y salida.
## Las salas que llevan un hito se llaman por su tema («mina», «boca», «cristales»); las otras de ese mismo tema llevan un sufijo (`mina_2`…): el piloto reparte los hitos por nombre.
## Azar determinista: el md5 del texto del mapa (misma semilla = mismo resultado).

## Plantas de las zonas húmedas (las de SUELO_TF de escenas/cueva_terra_fina.gd).
const _HUMEDAS_PLANTAS: Array = [
	["lost_fern_a", "helechos_cueva", "lost_wallgrassclump_a", "lost_smallmushrooms_a"],
	["lost_wallgrassclump_b", "lost_roundleaf_cluster", "lost_smallmushrooms_b"],
	["lost_fern_a", "shd_fern_01", "lost_smallmushrooms_c"],
]
const _LEJOS_DE_PIEZA: float = 3.0               ## casillas: lo que se pone «lejos de las piezas» de un puzle
const _MIN_CASILLAS_HITO: int = 12               ## casillas de suelo lejos de las piezas que pide un hito para ponerse
const _MIN_CASILLAS_RAIZ: int = 6                ## la raíz de la boca: la sala del inicio suele ser pequeña

var _g_leido: bool = false
var _g_hecho: bool = false
var _g_cat: Array = []                           ## casillas de las piezas de puzle del catálogo (`cat…_`)
var _g_zona_mina: int = -1
var _g_zona_cristales: int = -1
var _g_zona_inicio: int = -1
var _g_md5: String = ""
var _g_filas: PackedStringArray = PackedStringArray()
var _g_zonas: Array = []                         ## {nombre, tema, rect: Rect2i, rotulo: bool, celdas: Array[Vector2i], puzle: bool}
var _g_piezas: Dictionary = {}                   ## casilla → true (toda `; pieza` salvo las zonas de recolectables)
var _g_inicio: Vector2i = Vector2i(-1, -1)
var _g_salida: Vector2i = Vector2i(-1, -1)
var _g_dado := RandomNumberGenerator.new()
var _g_focos: Array = []                         ## [nombre de sala, casilla]
var _g_hitos: Array = []                         ## [sala, tipo, variante]
var _g_recorrido: Array = []
var _g_pozos: Array = []
var _g_suelo: Dictionary = {}
var _g_sitios: Array = []


func _ready() -> void:
	_g_preparar()
	var reglas: Node = get_node_or_null("Reglas")
	if reglas != null:
		reglas.set("SITIOS", _g_sitios)
		reglas.set("lab_config", _g_suelo)
	super()
	# Las zonas del mapa (`; zona … cueva`) ponían la luz azul «cueva» al entrar en cada sala, encima de la del piloto. Se quedan sin luz (conservan nombre y rótulo).
	var z: Node = get_node_or_null("Zonas3D")
	if z != null:
		for zona in z.get("zonas"):
			zona["luz"] = ""
		z.set("_defecto", "")
	print("GEN-CUEVA: %d zonas con tema, %d focos, hitos %s, recorrido %s, %d pozos, %d sitios" % [_g_zonas.size(), _g_focos.size(), str(_g_hitos), str(_g_recorrido), _g_pozos.size(), _g_sitios.size()])


# ---------------------------------------------------------------------------------------------------------------------
#  Ganchos del piloto
# ---------------------------------------------------------------------------------------------------------------------

func _pc_focos() -> Array:
	_g_preparar()
	return _g_focos


func _pc_hitos() -> Array:
	_g_preparar()
	return _g_hitos


func _pc_recorrido() -> Array:
	_g_preparar()
	return _g_recorrido


func _pc_pozos() -> Array:
	_g_preparar()
	return _g_pozos


func _pc_pozos_v3() -> Array:
	return []


## 11/12 (recorrido nuevo de Terra Fina): las salas del tema `obra` (la obra moura del camino principal) se llaman «obra» y llevan las viñetas del santuario (lajas hundidas y rocas), sin
## cristales: la luz y el reparto de focos son los del resto (el foco de cada sala sale del mapa). Ver `CUEVA_PALETAS["obra"]` en herramientas/generador_mapas/generador_mazmorra.gd.
func _v4_temas() -> Dictionary:
	var t: Dictionary = super()
	t["obra"] = {"laja": 4, "rocas": 2}
	return t


# ---------------------------------------------------------------------------------------------------------------------
#  Sitio para cada hito
# ---------------------------------------------------------------------------------------------------------------------

## El vestido base pone plantas y piedras en casi todas las casillas pegadas a la pared; el piloto V5 no pone un hito donde hay atrezo (`_v4_atrezo`). Aquí, antes de que V5
## elija, se busca con el mismo criterio que él (pared al norte, sitio delante, lejos de las piezas) pero IGNORANDO el atrezo, y se quita el atrezo del trozo de suelo de delante.
## Solo se quita decorado (plantas, piedras, aperos sueltos): no cambia por dónde se pasa.
func _v4_antes_de_vestir() -> void:
	for h in _pc_hitos():
		var c: Vector2i = _g_sitio_hito(String(h[0]))
		if c.x < 0:
			push_warning("piloto_cueva_gen: sin sitio para el hito %s/%s (ninguna pared al norte con sitio delante, lejos de las piezas): no se pone" % [h[0], h[1]])
			continue
		var quitadas: int = _g_despejar(Rect2i(c.x - 2, c.y - 1, 5, 5))
		if quitadas > 0:
			print("GEN-CUEVA: hito %s/%s: %d piezas de atrezo quitadas del sitio %s" % [h[0], h[1], quitadas, str(c)])
	super()


func _g_libre_sin_atrezo(c: Vector2i) -> bool:
	return _pc_suelo(c) and not _pc_agua(c) and not _v2_ocupadas.has(c) and not _v3_piezas.has(c)


func _g_sitio_hito(sala: String) -> Vector2i:
	var medio := Vector2.ZERO
	var n: int = 0
	for c in _v4_sala:
		if String(_v4_sala[c]) == sala:
			medio += Vector2(c)
			n += 1
	if n == 0:
		return Vector2i(-1, -1)
	medio /= float(n)
	var mejor := Vector2i(-1, -1)
	var mejor_p: float = 1e9
	for c in _v4_sala:
		if String(_v4_sala[c]) != sala or _v4_pared(c) != 1 or not _g_libre_sin_atrezo(c):
			continue
		if _v5_hacia_muro(c).y > -0.7:
			continue
		var hueco: int = 0
		for k in [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(1, 2), Vector2i(-1, 2)]:
			hueco += 1 if _g_libre_sin_atrezo(c + k) else 0
		if hueco < 6 or not _g_libre_sin_atrezo(c + Vector2i(0, 1)) or not _g_libre_sin_atrezo(c + Vector2i(0, 2)):
			continue
		var p: float = Vector2(c).distance_to(medio) - float(hueco) * 0.6
		if p < mejor_p:
			mejor_p = p
			mejor = c
	return mejor


## Quita el atrezo de las casillas del rectángulo (lo libera y lo saca de la lista de Reglas y de `_v4_atrezo`).
func _g_despejar(r: Rect2i) -> int:
	var lista: Array = _pc_reglas.get("atrezo")
	var n: int = 0
	for i in range(lista.size() - 1, -1, -1):
		var c: Vector2i = lista[i][2]
		if not r.has_point(c):
			continue
		var nd: Node = lista[i][0] as Node
		if nd != null and is_instance_valid(nd):
			nd.queue_free()
		lista.remove_at(i)
		n += 1
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			_v4_atrezo.erase(Vector2i(x, y))
	return n


# ---------------------------------------------------------------------------------------------------------------------
#  Lectura del mapa
# ---------------------------------------------------------------------------------------------------------------------

func _g_letra(c: Vector2i) -> String:
	if c.y < 0 or c.y >= _g_filas.size() or c.x < 0 or c.x >= _g_filas[c.y].length():
		return "#"
	return _g_filas[c.y][c.x]


func _g_suelo_en(c: Vector2i) -> bool:
	return ".gSTRWAG".contains(_g_letra(c))


## Casilla de suelo pisable y libre (sin pieza).
func _g_libre(c: Vector2i) -> bool:
	return ".g".contains(_g_letra(c)) and not _g_piezas.has(c)


func _g_a_pared(c: Vector2i) -> bool:
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		if _g_letra(c + d) == "#":
			return true
	return false


func _g_dist_pieza(c: Vector2i) -> float:
	var m: float = 1e9
	for q in _g_piezas:
		m = minf(m, Vector2(c).distance_to(Vector2(q)))
	return m


func _g_leer() -> void:
	if _g_leido:
		return
	_g_leido = true
	var texto: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % nivel)
	_g_md5 = texto.md5_text()
	_g_dado.seed = _g_md5.substr(0, 12).hex_to_int()
	for cruda in texto.split("\n"):
		var linea: String = String(cruda).rstrip("\r")
		if linea == "":
			continue
		if not linea.begins_with(";"):
			_g_filas.append(linea)
			continue
		var t: PackedStringArray = linea.substr(1).strip_edges().split(" ", false)
		if t.size() >= 3 and t[0] == "zona" and linea.contains(" tema="):
			var rr: PackedStringArray = t[1].replace("..", ",").split(",", false)
			if rr.size() == 4:
				var z: Dictionary = {"nombre": "", "tema": "", "rotulo": false, "puzle": false, "celdas": [],
					"rect": Rect2i(rr[0].to_int(), rr[1].to_int(), rr[2].to_int() - rr[0].to_int() + 1, rr[3].to_int() - rr[1].to_int() + 1)}
				for k in t:
					if k.begins_with("nombre="):
						z["nombre"] = k.substr(7)
					elif k.begins_with("tema="):
						z["tema"] = k.substr(5)
					elif k.begins_with("rotulo="):
						z["rotulo"] = true
				if String(z["tema"]) != "":
					_g_zonas.append(z)
		elif t.size() >= 5 and t[0] == "pieza" and t[2] != "zona_recolectables" and t[3].is_valid_int() and t[4].is_valid_int():
			var c := Vector2i(t[3].to_int(), t[4].to_int())
			_g_piezas[c] = true
			if t[2] == "salida":
				_g_salida = c
			for k in range(5, t.size()):
				if String(t[k]).begins_with("celdas="):
					for par in String(t[k]).substr(7).split(";", false):
						var xy: PackedStringArray = String(par).split(",", false)
						if xy.size() == 2 and xy[0].is_valid_int() and xy[1].is_valid_int():
							_g_piezas[Vector2i(xy[0].to_int(), xy[1].to_int())] = true
			if t[1].begins_with("cat") and t[1].contains("_"):
				_g_cat.append(c)
	for y in range(_g_filas.size()):
		for x in range(_g_filas[y].length()):
			if _g_filas[y][x] == "S":
				_g_inicio = Vector2i(x, y)
	for z2 in _g_zonas:
		for cc in _g_cat:
			if (z2["rect"] as Rect2i).has_point(cc):
				z2["puzle"] = true
	# Casillas de cada zona: la última declarada manda, como en Zonas3D.
	var dueno: Dictionary = {}
	for i in range(_g_zonas.size()):
		var r: Rect2i = _g_zonas[i]["rect"]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				dueno[Vector2i(x, y)] = i
	for c in dueno:
		if _g_suelo_en(c):
			(_g_zonas[int(dueno[c])]["celdas"] as Array).append(c)
	for z3 in _g_zonas:
		(z3["celdas"] as Array).sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))


# ---------------------------------------------------------------------------------------------------------------------
#  Anclas sacadas del mapa
# ---------------------------------------------------------------------------------------------------------------------

func _g_preparar() -> void:
	if _g_hecho:
		return
	_g_hecho = true
	_g_leer()
	if _g_zonas.is_empty():
		push_warning("piloto_cueva_gen: el mapa %s no trae zonas con `tema=` (¿sin `aspecto_piloto` al generarlo?): sin focos ni hitos" % nivel)
	_g_nombres_y_focos()
	_g_hitos_y_recorrido()
	_g_suelo_de_prueba()
	_g_sitios_de_sala()


func _g_celdas_lejos(z: Dictionary, lejos: float = _LEJOS_DE_PIEZA) -> Array:
	var res: Array = []
	for c in (z["celdas"] as Array):
		if _g_libre(c) and _g_dist_pieza(c) >= lejos:
			res.append(c)
	return res


## Nombre de cada sala para el piloto (ver la cabecera) y su foco: la casilla junto a una pared lo más lejos posible de las piezas y de las entradas y salidas.
func _g_nombres_y_focos() -> void:
	var z_inicio: int = -1
	var mejor_mina: int = -1
	var mejor_cristales: int = -1
	for i in range(_g_zonas.size()):
		var z: Dictionary = _g_zonas[i]
		if (z["celdas"] as Array).has(_g_inicio) and z_inicio < 0:
			z_inicio = i
	# La sala de mina más grande SIN puzle; la de cristales con más sitio lejos de sus piezas (mejor sin puzle).
	for i in range(_g_zonas.size()):
		var z2: Dictionary = _g_zonas[i]
		if String(z2["tema"]) == "mina" and not bool(z2["puzle"]):
			if mejor_mina < 0 or (z2["celdas"] as Array).size() > (_g_zonas[mejor_mina]["celdas"] as Array).size():
				mejor_mina = i
		elif String(z2["tema"]) == "cristales":
			var n2: int = _g_celdas_lejos(z2).size() - (1000 if bool(z2["puzle"]) else 0)
			if mejor_cristales < 0 or n2 > _g_celdas_lejos(_g_zonas[mejor_cristales]).size() - (1000 if bool(_g_zonas[mejor_cristales]["puzle"]) else 0):
				mejor_cristales = i
	var sufijo: Dictionary = {}
	for i in range(_g_zonas.size()):
		var z3: Dictionary = _g_zonas[i]
		var tema: String = String(z3["tema"])
		var nombre: String = tema
		if (tema == "boca" and i != z_inicio) or (tema == "mina" and i != mejor_mina) or (tema == "cristales" and i != mejor_cristales):
			sufijo[tema] = int(sufijo.get(tema, 1)) + 1
			nombre = "%s_%d" % [tema, int(sufijo[tema])]
		elif tema == "boca" and z_inicio < 0:
			nombre = "boca_sin_inicio"
		z3["sala"] = nombre
		var foco: Vector2i = _g_foco_de(z3)
		if foco.x < 0:
			push_warning("piloto_cueva_gen: la zona %s no tiene casilla para su foco" % String(z3["nombre"]))
			continue
		_g_focos.append([nombre, foco])
	_g_zona_mina = mejor_mina
	_g_zona_cristales = mejor_cristales
	_g_zona_inicio = z_inicio


func _g_foco_de(z: Dictionary) -> Vector2i:
	var celdas: Array = z["celdas"]
	if celdas.is_empty():
		return Vector2i(-1, -1)
	var r: Rect2i = z["rect"]
	# Entradas y salidas de la zona: casillas con una vecina de suelo fuera de ella (y el inicio y la salida del nivel).
	var accesos: Array = []
	for c in celdas:
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var q: Vector2i = c + d
			if not r.has_point(q) and _g_suelo_en(q):
				accesos.append(c)
				break
	for extra in [_g_inicio, _g_salida]:
		if r.has_point(extra):
			accesos.append(extra)
	var mejor := Vector2i(-1, -1)
	var mejor_p: float = -1.0
	for pasada in range(2):                         # primero junto a una pared; si no hay, cualquiera
		for c in celdas:
			if not _g_libre(c) or (pasada == 0 and not _g_a_pared(c)):
				continue
			var d_min: float = _g_dist_pieza(c)
			for a in accesos:
				d_min = minf(d_min, Vector2(c).distance_to(Vector2(a)))
			if d_min > mejor_p:
				mejor_p = d_min
				mejor = c
		if mejor.x >= 0:
			break
	return mejor


func _g_hitos_y_recorrido() -> void:
	# «frente» en la sala de mina más grande sin puzle; su recorrido y su pozo de luz.
	if _g_zona_mina >= 0 and not bool(_g_zonas[_g_zona_mina]["puzle"]) and _g_celdas_lejos(_g_zonas[_g_zona_mina]).size() >= _MIN_CASILLAS_HITO:
		_g_hitos.append(["mina", "frente", ""])
		_g_recorrido.append("mina")
		var zm: Dictionary = _g_zonas[_g_zona_mina]
		var centro := Vector2.ZERO
		for c in (zm["celdas"] as Array):
			centro += Vector2(c)
		centro /= float(maxi((zm["celdas"] as Array).size(), 1))
		var mejor := Vector2i(-1, -1)
		var mejor_d: float = 1e9
		for c in (zm["celdas"] as Array):
			var ancha: bool = true
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					ancha = ancha and _g_suelo_en(c + Vector2i(dx, dy))
			if ancha and _g_dist_pieza(c) >= _LEJOS_DE_PIEZA and Vector2(c).distance_to(centro) < mejor_d:
				mejor_d = Vector2(c).distance_to(centro)
				mejor = c
		if mejor.x >= 0:
			_g_pozos.append([float(mejor.x) + 0.5, float(mejor.y) + 0.5, 1.5])
	else:
		push_warning("piloto_cueva_gen: sin sala de mina libre (sin puzle y con sitio): sin frente, recorrido ni pozo de luz")
	# «raiz» en la sala del inicio.
	if _g_zona_inicio >= 0 and _g_celdas_lejos(_g_zonas[_g_zona_inicio], 1.5).size() >= _MIN_CASILLAS_RAIZ:
		_g_hitos.append(["boca", "raiz", "barrido"])
	else:
		push_warning("piloto_cueva_gen: la sala del inicio no tiene sitio para la raíz: sin ese hito")
	# «cristales» en una sala de cristales con sitio lejos de sus piezas.
	if _g_zona_cristales >= 0 and _g_celdas_lejos(_g_zonas[_g_zona_cristales]).size() >= _MIN_CASILLAS_HITO:
		_g_hitos.append(["cristales", "cristales", ""])
	else:
		push_warning("piloto_cueva_gen: ninguna sala de cristales con sitio lejos de sus piezas: sin ese hito")


## Suelo de la prueba 59 (escenas/cueva_suelo_lab.gd): zonas húmedas en 2-3 rincones y 2 lajas fijas, en salas sin puzle; sin tramo de rampa (no hay agua que sirva).
func _g_suelo_de_prueba() -> void:
	var libres: Array = []                          # zonas sin puzle con algo de sitio
	for z in _g_zonas:
		if not bool(z["puzle"]) and (z["celdas"] as Array).size() >= 12:
			libres.append(z)
	var orden: Array = libres.duplicate()
	for i in range(orden.size() - 1, 0, -1):
		var j: int = _g_dado.randi_range(0, i)
		var tmp: Variant = orden[i]
		orden[i] = orden[j]
		orden[j] = tmp
	var humedas: Array = []
	var usadas: Dictionary = {}
	for z in orden:
		if humedas.size() >= 3:
			break
		var rincon := Vector2i(-1, -1)
		var mejor: float = -1.0
		for c in (z["celdas"] as Array):
			if not _g_libre(c):
				continue
			var n: int = 0
			var m_h: int = 0
			var m_v: int = 0
			for d in [Vector2i(0, -1), Vector2i(0, 1)]:
				m_v += 1 if _g_letra(c + d) == "#" else 0
			for d in [Vector2i(-1, 0), Vector2i(1, 0)]:
				m_h += 1 if _g_letra(c + d) == "#" else 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					n += 1 if _g_suelo_en(c + Vector2i(dx, dy)) else 0
			if m_h == 1 and m_v == 1 and n >= 4 and _g_dist_pieza(c) >= _LEJOS_DE_PIEZA:
				var p: float = _g_dist_pieza(c)
				if p > mejor:
					mejor = p
					rincon = c
		if rincon.x < 0:
			continue
		var hacia := Vector2(-1.0 if _g_letra(rincon + Vector2i(-1, 0)) == "#" else 1.0, -1.0 if _g_letra(rincon + Vector2i(0, -1)) == "#" else 1.0)
		var centro := Vector2(rincon) + Vector2(0.5, 0.5) - hacia * 0.4        # algo hacia dentro de la sala, como la zona del rincón noroeste de SUELO_TF
		var semiejes := Vector2(1.7, 0.9) if humedas.size() % 2 == 0 else Vector2(0.8, 1.7)
		var plantas: Array = _HUMEDAS_PLANTAS[humedas.size() % _HUMEDAS_PLANTAS.size()]
		humedas.append([centro, semiejes, 0.0, plantas])
		usadas[rincon] = true
	var lajas: Array = []
	for z in orden:
		if lajas.size() >= 2:
			break
		var candidatas: Array = []
		for c in (z["celdas"] as Array):
			if _g_libre(c) and _g_a_pared(c) and _g_dist_pieza(c) >= _LEJOS_DE_PIEZA and not usadas.has(c):
				candidatas.append(c)
		if candidatas.is_empty():
			continue
		var c2: Vector2i = candidatas[_g_dado.randi_range(0, candidatas.size() - 1)]
		lajas.append(c2)
		usadas[c2] = true
	_g_suelo = {"ZONAS_HUMEDAS": humedas, "LAJAS_FIJAS": lajas, "TRAMO_SUELO": Vector2i(-50, -50)}
	if humedas.is_empty():
		push_warning("piloto_cueva_gen: ninguna sala sin puzle con rincón libre: sin zonas húmedas")


## Salas para Ctrl+1…9 y las capturas: la entrada, cada sala con rótulo y la salida.
func _g_sitios_de_sala() -> void:
	if _g_inicio.x >= 0:
		_g_sitios.append(["entrada", _g_inicio])
	for z in _g_zonas:
		if not bool(z["rotulo"]):
			continue
		var destino := Vector2i(-1, -1)
		var centro := Vector2.ZERO
		for c in (z["celdas"] as Array):
			centro += Vector2(c)
		centro /= float(maxi((z["celdas"] as Array).size(), 1))
		var mejor_d: float = 1e9
		for c in (z["celdas"] as Array):
			if _g_libre(c) and Vector2(c).distance_to(centro) < mejor_d:
				mejor_d = Vector2(c).distance_to(centro)
				destino = c
		if destino.x >= 0:
			_g_sitios.append([String(z["nombre"]), destino])
	if _g_salida.x >= 0:
		_g_sitios.append(["salida", _g_salida])

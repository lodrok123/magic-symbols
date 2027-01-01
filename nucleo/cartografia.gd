class_name Cartografia
extends RefCounted
## EL MAPA QUE SE DIBUJA ANDANDO (13/11/2026, Pablo). Mid cartografía las casillas que ve a su alrededor y marca por dónde pasa.
## Se desbloquea con el encargo de Marimanta (EncargoMarimanta.RECIBIDO): antes, la pestaña Mapa sale cerrada y no se registra nada.
## El 45 % de Bosque 02 cartografiado cumple el primer objetivo del encargo.
##
## Datos del nivel actual (los pone el nivel al montarse con `preparar`): sus letras, sus salidas y la casilla de Mid.
## Lo descubierto se guarda en flags (cadena hexadecimal, un bit por casilla), así sobrevive al viaje y al guardado:
##   mapa.<nivel>.visto     casillas cartografiadas          mapa.<nivel>.ruta   casillas pisadas (la ruta que se marca)
##   mapa.<nivel>.porcentaje  entero 0..100 (lo leen Monte Sumicio y el diario sin tener las letras del nivel)

const RADIO_VISTA := 2.6            ## casillas que se cartografían alrededor de Mid
const META := 45                    ## % de Bosque 02 que pide el encargo (60 hasta el 11/12; MS-362, Pablo: B)
const NIVEL_ENCARGO := "BosqueProto02"      ## 16/12 (ruta de la demo): el Bosque 02 de la ruta (era Bosque_02, que ya no está en ella). Cambiar con el Bosque 02 oficial
const NO_CUENTA := "# "             ## letras que no son terreno de la zona (árbol/roca del anillo y fuera del mapa)

static var nivel := ""
static var letras: PackedStringArray = []
static var salidas: Array = []      ## [{"celda": Vector2i, "nombre": String}]
static var jugador := Vector2i(-1, -1)
static var _visto := PackedByteArray()
static var _ruta := PackedByteArray()
static var _total := 0
static var _vistas := 0


## 3/12/2026 (Pablo, en las ruinas: «me he perdido… cartografía el mapa»): en las ruinas de interior el mapa va LIBRE, sin el encargo de
## Marimanta. Lo pone la maqueta al montar cada nivel (true en ruinas de interior, false en el resto: el bosque sigue con su encargo).
static var libre: bool = false


## 22/12/2026 (Pablo: «que el mapa sea natural; créalo de base para cuando Marimanta te da la habilidad»): el mapa vale para CUALQUIER nivel con mapa de letras,
## no solo para el bosque del encargo. Antes de Marimanta no se apunta nada; desde que lo enseña, cada nivel que se pisa se dibuja (lo engancha la maqueta).
## `bioma` dice cómo se dibuja la masa «#»: árboles en el bosque, rayado de roca en la cueva, muros en las ruinas. Sale de la primera línea `; zona` del mapa.
const SIN_MAPA: Array = ["MonteSumicio"]        ## su mapa de letras es solo la planta de referencia (se edita en la escena): allí se sigue viendo la Fraga
static var bioma: String = "bosque"
static var lugares: Array = []                  ## [{"zona": Rect2i, "nombre": String}]: los rótulos del nivel que merecen nombre en el mapa


static func desbloqueado() -> bool:
	return libre or EncargoMarimanta.recibido()


static func ancho() -> int:
	return letras[0].length() if letras.size() > 0 else 0


static func alto() -> int:
	return letras.size()


static func _clave(n: String, que: String) -> String:
	return "mapa.%s.%s" % [n.to_lower(), que]


## El nivel se presenta: sus filas de letras y sus salidas. Recupera lo que ya estaba cartografiado.
static func preparar(p_nivel: String, p_letras: PackedStringArray, p_salidas: Array = []) -> void:
	nivel = p_nivel
	letras = p_letras
	salidas = p_salidas
	bioma = "bosque"
	lugares = []
	jugador = Vector2i(-1, -1)
	var n := ancho() * alto()
	_visto = _leer(_clave(nivel, "visto"), n)
	_ruta = _leer(_clave(nivel, "ruta"), n)
	_total = 0
	_vistas = 0
	for y in range(alto()):
		for x in range(ancho()):
			if cuenta(Vector2i(x, y)):
				_total += 1
				if _bit(_visto, x, y):
					_vistas += 1


## Prepara un nivel hecho con mapa de letras (`mundo/datos_nivel/mapas/<nivel>.txt`): sus filas y sus salidas (`; pieza … salida X Y a=Nivel:entrada`).
static func preparar_desde_mapa(p_nivel: String) -> bool:
	var ruta := HorneadorNivel.ruta_mapa(p_nivel)
	if ruta == "" or not FileAccess.file_exists(ruta):
		return false
	var filas := PackedStringArray()
	var sal: Array = []
	var lug: Array = []
	var bio: String = ""
	for l in FileAccess.get_file_as_string(ruta).replace("\r", "").split("\n"):
		if l.begins_with(";"):
			var t := l.split(" ", false)
			if t.size() >= 7 and t[1] == "pieza" and t[3] == "salida":
				for p in t:
					if p.begins_with("a="):
						var destino := p.trim_prefix("a=").get_slice(":", 0)
						sal.append({"celda": Vector2i(int(t[4]), int(t[5])), "nombre": nombre_de(destino)})
			elif t.size() >= 4 and t[1] == "zona":
				if bio == "":
					bio = t[3]                 # la primera zona es la del nivel entero
				else:
					_apuntar_lugar(lug, t)
		elif l != "" and filas.size() < 400:
			filas.append(l)
	preparar(p_nivel, filas, sal)
	bioma = bio if bio in ["cueva", "ruinas"] else "bosque"
	lugares = lug
	return true


## Un rótulo del mapa (`; zona x0,y0..x1,y1 tipo nombre=… rotulo=…`). Fuera las salas de puzle (`pz_…`: su rótulo cuenta la solución), la entrada y los pasos a
## otro nivel (ya llevan el nombre de su salida) y los repetidos.
static func _apuntar_lugar(lista: Array, t: PackedStringArray) -> void:
	var rotulo: String = ""
	for p in t:
		if p.begins_with("nombre=pz_"):
			return
		if p.begins_with("rotulo=") or p.begins_with("titulo="):
			rotulo = p.get_slice("=", 1).replace("_", " ")
	if rotulo == "" or rotulo.begins_with("La entrada") or rotulo.begins_with("El paso a"):
		return
	for l in lista:
		if String(l["nombre"]) == rotulo:
			return
	var a: PackedStringArray = t[2].get_slice("..", 0).split(",")
	var b: PackedStringArray = t[2].get_slice("..", 1).split(",")
	if a.size() == 2 and b.size() == 2:
		var p0 := Vector2i(int(a[0]), int(a[1]))
		lista.append({"zona": Rect2i(p0, Vector2i(int(b[0]), int(b[1])) - p0 + Vector2i.ONE), "nombre": rotulo})


const NOMBRES: Dictionary = {"MonteSumicio": "Monte Sumicio", "Cueva": "La Cueva", "Cueva_Terrafina": "Cueva de Terra Fina", "Bosque01Prototipo01": "Bosque 01",
	"BosqueProto01": "Bosque 01", "BosqueProto02": "Bosque 02", "Bosque02Prototipo01": "Bosque 02", "BosqueCabana": "Senda del guardabosques",
	"PtCanouroJefe": "Cueva del Canouro", "Ruinas_01": "Gondemunde",
	"GondCasas": "Casas de Gondemunde", "GondPrision": "Prisión Moura", "GondTorre": "Torre de Hedra", "GondLadera": "La ladera", "GondTerrazas": "Las terrazas secas"}


## El nombre que se lee en el mapa (el del nivel o el de una salida).
static func nombre_de(n: String) -> String:
	return String(NOMBRES.get(n, n.replace("_", " ")))


## ¿Se ha visto bastante de un lugar como para ponerle nombre? (un tercio de lo que se pisa en él)
static func lugar_visto(zona: Rect2i) -> bool:
	var total: int = 0
	var vistas: int = 0
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			var c := Vector2i(x, y)
			if cuenta(c):
				total += 1
				if visto(c):
					vistas += 1
	return total > 0 and vistas * 3 >= total


static func letra(c: Vector2i) -> String:
	if c.y < 0 or c.y >= alto() or c.x < 0 or c.x >= letras[c.y].length():
		return " "
	return letras[c.y][c.x]


static func cuenta(c: Vector2i) -> bool:
	return not NO_CUENTA.contains(letra(c))


static func visto(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < ancho() and c.y < alto() and _bit(_visto, c.x, c.y)


static func pisado(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < ancho() and c.y < alto() and _bit(_ruta, c.x, c.y)


## Mid está en `c`: cartografía su alrededor y marca la ruta. Devuelve true si descubrió algo nuevo.
static func registrar(c: Vector2i) -> bool:
	jugador = c
	if not desbloqueado() or alto() == 0:
		return false
	var nuevo := false
	var r := int(ceil(RADIO_VISTA))
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var v := c + Vector2i(dx, dy)
			if Vector2(dx, dy).length() > RADIO_VISTA or v.x < 0 or v.y < 0 or v.x >= ancho() or v.y >= alto():
				continue
			if not _bit(_visto, v.x, v.y):
				_poner_bit(false, v.x, v.y)
				nuevo = true
				if cuenta(v):
					_vistas += 1
	var ruta_nueva := false
	if cuenta(c) and not _bit(_ruta, c.x, c.y):
		_poner_bit(true, c.x, c.y)
		ruta_nueva = true
	if nuevo:
		Flags.i().poner(_clave(nivel, "visto"), _visto.hex_encode())
		Flags.i().poner(_clave(nivel, "porcentaje"), maxi(1, porcentaje()) if _vistas > 0 else 0)
	if ruta_nueva:
		Flags.i().poner(_clave(nivel, "ruta"), _ruta.hex_encode())
	return nuevo


## % cartografiado del nivel actual (0..100).
static func porcentaje() -> int:
	return int(floor(100.0 * _vistas / _total)) if _total > 0 else 0


## % guardado de cualquier nivel (aunque no sea el actual).
static func porcentaje_de(n: String) -> int:
	if n == nivel and _total > 0:
		return porcentaje()
	return int(Flags.i().valor(_clave(n, "porcentaje"), 0))


static func _leer(clave: String, n: int) -> PackedByteArray:
	var b := PackedByteArray()
	var hex := String(Flags.i().valor(clave, ""))
	if hex != "" and hex.length() % 2 == 0:
		b = hex.hex_decode()
	b.resize((n + 7) / 8)
	return b


static func _bit(b: PackedByteArray, x: int, y: int) -> bool:
	var i := y * ancho() + x
	return i >= 0 and i / 8 < b.size() and (b[i / 8] >> (i % 8)) & 1 == 1


## Los PackedByteArray van por copia: se escribe en el estático que toque (`ruta` = el de las casillas pisadas).
static func _poner_bit(ruta: bool, x: int, y: int) -> void:
	var i := y * ancho() + x
	if ruta:
		_ruta[i / 8] = _ruta[i / 8] | (1 << (i % 8))
	else:
		_visto[i / 8] = _visto[i / 8] | (1 << (i % 8))

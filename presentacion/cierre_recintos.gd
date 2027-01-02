extends RefCounted
## CERRAR LOS RODEOS de las puertas de un bosque de letras (02/01/2027). En los niveles horneados la solidez sale de las piezas (`Terreno3D.FuenteNodos`):
## una casilla `#` solo frena donde hay cuerpo, y entre árboles se cruzaba la masa aunque delante se viera el seto del borde. Con la línea
## `; cierra_recintos si` en el mapa:
##   · el RECINTO que guarda cada puerta (por letras, con todas las puertas y cerrojos cerrados: la sala del cerrojo; en una `puerta`, el lado que no
##     se alcanza desde el inicio) frena a la jugadora en la línea de cada cara `#` que da a él, y solo donde esa cara lleva seto dibujado;
##   · a los lados de cada arco, matas y seto adelantados hasta detrás de su canto, y círculos desde el poste que dejan `PASO` u de paso.
## Son `Terreno3D.jambas` (solo la jugadora): hechizos, flechas, enemigos y rutas no cambian. Las `#` de `; muros_ruina` no se tocan (muro fino, con su modelo).
## Lo usa la maqueta: `_cierre_borde` apunta cada cara dibujada (`apuntar_cara`) y pide el relleno (`relleno_de`); `huellas_muros` llama a `poner`.

const PASO := 1.2             ## u de paso entre los dos postes de un arco: con 0,88 (lo que se ve entre las basas) el centro solo tenía ±0,14 u y se enganchaba
const BOLA := 0.1             ## radio de los círculos de los postes
const HONDOS: Array = [-0.23, -0.115, 0.0, 0.115, 0.23]      ## u a lo largo del paso (el arco tiene 0,69 u de grueso)
const ALCANCE_RELLENO := 0.7  ## u desde el centro de la puerta hasta donde llega el relleno: detrás del canto exterior del arco (0,80-0,86 u)
const METE := 0.05            ## u que los círculos de una cara quedan detrás de su línea
const DIRS: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var activo: bool = false
var puertas: Dictionary = {}      ## casilla de puerta o cerrojo -> {arco: bool, lado: Vector2i}
var caras: Dictionary = {}        ## casilla `#` -> {dirección hacia el suelo: true} (las que llevan seto)
var recinto: Dictionary = {}      ## casillas de suelo que guardan las puertas
var selladas: Array = []          ## [casilla de suelo, dirección] de cada cara cerrada
var sin_seto: Array = []          ## lo mismo, de caras del recinto sin seto dibujado (no se cierran)
var dudas: PackedStringArray = []
var circulos: Array = []          ## Vector3(x, z, radio) puestos en `Terreno3D.jambas`
var _inicio := Vector2i(-1, -1)
var _cerrojos: Array = []         ## {celdas, sala: Rect2i}
var _sueltas: Array = []          ## casillas de las piezas `puerta`


## Lee el mapa. Las letras dicen qué es puerta, a qué sala da y dónde se empieza.
func leer(ruta: String, filas: Array) -> void:
	if ruta == "" or not FileAccess.file_exists(ruta):
		return
	var piezas: Array = []
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if not linea.strip_edges().begins_with(";") or t.is_empty():
			continue
		if t[0] == "cierra_recintos":
			activo = t.size() < 2 or t[1] != "no"
		elif t[0] == "pieza" and t.size() >= 5 and (t[2] == "puerta" or t[2] == "cerrojo"):
			piezas.append(t)
	if not activo:
		return
	for y in range(filas.size()):
		var x: int = String(filas[y]).find("S")
		if x >= 0:
			_inicio = Vector2i(x, y)
	for t: PackedStringArray in piezas:
		var claves: Dictionary = {}
		for k in range(5, t.size()):
			var par: PackedStringArray = t[k].split("=")
			if par.size() == 2:
				claves[par[0]] = par[1]
		var celdas: Array = [Vector2i(int(t[3]), int(t[4]))]
		if claves.has("celdas"):
			celdas = []
			for s in String(claves["celdas"]).split("+"):
				celdas.append(_casilla(s))
		for c: Vector2i in celdas:
			puertas[c] = {"arco": claves.get("modelo", "") != "reja", "lado": _lado(filas, c)}
		if t[2] == "puerta":
			_sueltas.append(celdas[0])
		elif claves.has("sala"):
			var r: PackedStringArray = String(claves["sala"]).split("..")
			var a: Vector2i = _casilla(r[0])
			_cerrojos.append({"celdas": celdas, "sala": Rect2i(a, _casilla(r[1]) - a + Vector2i.ONE)})
		else:
			dudas.append("cerrojo %s sin sala=" % t[1])


func _casilla(s: String) -> Vector2i:
	return Vector2i(int(s.get_slice(",", 0)), int(s.get_slice(",", 1)))


func _letra(filas: Array, c: Vector2i) -> String:
	if c.y < 0 or c.y >= filas.size() or c.x < 0 or c.x >= String(filas[c.y]).length():
		return "#"
	return String(filas[c.y])[c.x]


## Hacia dónde quedan los lados de la puerta (el mismo criterio con que se gira en `PuertaPuzle.preparar`).
func _lado(filas: Array, c: Vector2i) -> Vector2i:
	return Vector2i(0, 1) if _letra(filas, c + Vector2i(0, -1)) == "#" and _letra(filas, c + Vector2i(0, 1)) == "#" else Vector2i(1, 0)


func apuntar_cara(c: Vector2i, d: Vector2i) -> void:
	if not caras.has(c):
		caras[c] = {}
	caras[c][d] = true


## ¿Va relleno en la cara `d` de la casilla `c`? Sí, si da a una puerta con arco por uno de sus lados.
func relleno_de(c: Vector2i, d: Vector2i) -> bool:
	var p: Dictionary = puertas.get(c + d, {})
	return not p.is_empty() and p.arco and (d == p.lado or d == -(p.lado as Vector2i))


## Casillas que no son `#` unidas a `semillas` sin pisar `tapadas`.
func _inundar(filas: Array, semillas: Array, tapadas: Dictionary) -> Dictionary:
	var vistas: Dictionary = {}
	var cola: Array = []
	for c: Vector2i in semillas:
		if not tapadas.has(c) and not _letra(filas, c) in ["#", " "]:
			vistas[c] = true
			cola.append(c)
	var i := 0
	while i < cola.size():
		var c: Vector2i = cola[i]
		i += 1
		for d: Vector2i in DIRS:
			var q: Vector2i = c + d
			if vistas.has(q) or tapadas.has(q) or _letra(filas, q) in ["#", " "]:
				continue
			vistas[q] = true
			cola.append(q)
	return vistas


func _calcular_recinto(filas: Array) -> void:
	recinto.clear()
	var semillas: Array = []
	for k: Dictionary in _cerrojos:
		var mias := 0
		for c: Vector2i in k.celdas:
			for d: Vector2i in DIRS:
				if (k.sala as Rect2i).has_point(c + d) and not puertas.has(c + d) and not _letra(filas, c + d) in ["#", " "]:
					semillas.append(c + d)
					mias += 1
		if mias == 0:
			dudas.append("cerrojo en %s: ninguna puerta da a su sala" % str(k.celdas))
	for c: Vector2i in _sueltas:
		var sola: Dictionary = {c: true}          # con las demás abiertas: así se sabe qué queda detrás de ESTA
		var desde: Dictionary = _inundar(filas, [_inicio], sola)
		var detras: Array = []
		for d: Vector2i in DIRS:
			if not _letra(filas, c + d) in ["#", " "] and not desde.has(c + d):
				detras.append(c + d)
		if detras.is_empty():
			dudas.append("puerta %d,%d: por letras se llega a sus dos lados; se cierran los dos" % [c.x, c.y])
			for d: Vector2i in DIRS:
				detras.append(c + d)
		semillas.append_array(detras)
	recinto = _inundar(filas, semillas, puertas)


## Pone el cierre en `Terreno3D.jambas` (que `calcular_huellas` acaba de vaciar). `en_muros_ruina` = Callable(casilla) -> bool.
func poner(filas: Array, en_muros_ruina: Callable) -> void:
	if not activo:
		return
	_calcular_recinto(filas)
	selladas.clear()
	sin_seto.clear()
	circulos.clear()
	var S: float = Terreno3D.casilla
	var suelo: Dictionary = recinto.duplicate()
	suelo.merge(puertas)
	var puestos: Dictionary = {}
	for q: Vector2i in suelo:
		for d: Vector2i in DIRS:
			var c: Vector2i = q + d
			if _letra(filas, c) != "#" or bool(en_muros_ruina.call(c)):
				continue
			if not (caras.get(c, {}) as Dictionary).has(-d):
				sin_seto.append([q, d])
				continue
			selladas.append([q, d])
			var medio: Vector3 = Terreno3D.centro_de(q, 0.0) + Vector3(d.x, 0, d.y) * (S * 0.5 + METE)
			var largo := Vector3(-d.y, 0, d.x)
			for i in range(11):
				var p: Vector3 = medio + largo * clampf((i / 10.0 - 0.5) * S, -S * 0.5 + 0.02, S * 0.5 - 0.02)
				var clave := Vector2i(roundi(p.x * 100.0), roundi(p.z * 100.0))
				if not puestos.has(clave):
					puestos[clave] = true
					circulos.append(Vector3(p.x, p.z, 0.0))
	for c: Vector2i in puertas:
		if not puertas[c].arco:
			continue
		var lado: Vector2i = puertas[c].lado
		var lat := Vector3(lado.x, 0, lado.y)
		var eje := Vector3(lado.y, 0, lado.x)
		for sg: int in [-1, 1]:
			if _letra(filas, c + lado * sg) != "#":
				continue
			for hondo: float in HONDOS:
				var s: float = PASO * 0.5 + BOLA
				while s < S * 0.5 + BOLA:
					var p: Vector3 = Terreno3D.centro_de(c, 0.0) + eje * hondo + lat * (s * sg)
					circulos.append(Vector3(p.x, p.z, BOLA))
					s += 0.18
	for circulo: Vector3 in circulos:
		_apuntar(circulo, true)


## Quita los círculos (para la prueba, que comprueba que sin ellos se rodea).
func quitar() -> void:
	for circulo: Vector3 in circulos:
		_apuntar(circulo, false)
	circulos.clear()


## Un círculo se apunta en cada casilla desde la que se puede tocar (`choca_jamba` solo mira la del centro de la jugadora).
func _apuntar(circulo: Vector3, si: bool) -> void:
	var alcance: float = circulo.z + Terreno3D.MARGEN_HUELLA
	var vistas: Dictionary = {}
	for dx: float in [-alcance, alcance]:
		for dz: float in [-alcance, alcance]:
			var c: Vector2i = Terreno3D.celda_de(Vector3(circulo.x + dx, 0.0, circulo.y + dz))
			if vistas.has(c):
				continue
			vistas[c] = true
			if si:
				if not Terreno3D.jambas.has(c):
					Terreno3D.jambas[c] = []
				(Terreno3D.jambas[c] as Array).append(circulo)
			elif Terreno3D.jambas.has(c):
				(Terreno3D.jambas[c] as Array).erase(circulo)
				if (Terreno3D.jambas[c] as Array).is_empty():
					Terreno3D.jambas.erase(c)

extends SceneTree
## FOTO CORTA DE LAS RECETAS DE LA DEMO (24/12), sin ventana (casi medio minuto es Godot cargando las clases del juego):
##   godot --headless --path . --script res://herramientas/prueba_recetas_demo.gd
##   godot --headless --path . --script res://herramientas/prueba_recetas_demo.gd -- --regenerar     (reescribe la foto; hazlo A PROPÓSITO y anótalo en docs/DIARIO.md)
## Solo lo que se puede lanzar en la demo (fuego, agua y tierra) y solo lo que NOTA quien juega (una columna por cosa). Tres partes:
##   A) FOTO: se compara con `herramientas/recetas_demo.tsv`. El informe va AGRUPADO por columna y por «antes -> ahora».
##   B) DECISIONES: afirmaciones escritas a mano, con su fecha. NO se regeneran.
##   C) REGLAS GENERALES para todas las combinaciones de 0 a 6 glifos.
## `FALLOS: n` = grupos distintos de A y de C más las decisiones de B que no se cumplen. Lo que ya se sabe y espera a Pablo va en `PENDIENTES`: se enseña y no cuenta,
## pero si cambia o se arregla sin quitarlo de la lista vuelve a ser FALLO.
## La columna `mudos` de la foto: glifos de la receta que, quitando UNO, no cambian ninguna columna de efecto (todas menos daño, tinta y recarga).

const RUTA: String = "res://herramientas/recetas_demo.tsv"
const ELEMENTOS: PackedStringArray = ["fire", "water", "earth"]
const GLIFOS: PackedStringArray = ["flecha", "linea_x", "linea_z", "raido", "suelo", "rebote", "buscar", "retardo"]
const POSICION: String = "posicion"                 ## experimental, en su propia sección
const MAX_GLIFOS_FOTO: int = 4
const MAX_GLIFOS_POSICION: int = 3                  ## los que acompañan a `posicion`
const MAX_LINEAS_INFORME: int = 36
const COLUMNAS_ID: PackedStringArray = ["seccion", "elemento", "receta"]
const COLUMNAS: PackedStringArray = ["figura", "nace_en", "vuelo", "alcance_haz", "calor_haz", "ancho", "alto", "fondo", "casillas", "dura", "carga", "rebotes", "busca",
	"pulso", "pulso_cuando", "solidez", "empuje", "fuerza_golpe", "deja", "toque", "piedra", "puente", "hijo", "dano", "tinta", "recarga", "mudos"]
const NO_SON_EFECTO: PackedStringArray = ["dano", "tinta", "recarga", "mudos"]
## Puntos dentro de la casilla desde los que se mide un ancho: en el centro exacto salen casos que jugando casi no se dan.
const PUNTOS: Array[Vector2] = [Vector2(10.5, 10.5), Vector2(10.35, 10.6), Vector2(10.7, 10.25)]
## Fallos conocidos (24/12/2026) que no se arreglan aquí porque cambiarían un hechizo: texto exacto -> por qué. El texto lleva la cuenta: si cambia un solo caso, deja de coincidir y salta.
const PENDIENTES: Dictionary = {
	"17/12 · muro: linea_z ×2 mide 2 casillas de ancho · 1 de 3 casos (tierra)": "el muro de tierra nace en el punto y usa la elipse, no la rejilla (Hechizo.es_muro, GeometriaV2.celdas)",
	"17/12 · muro: linea_z ×3 mide 3 casillas de ancho · 1 de 3 casos (tierra)": "lo mismo",
	"añadir flecha abarata la tinta · 102 recetas (agua, tierra)": "muro + raido paga un recargo de pulso continuo que se pierde al viajar (Dano.es_continuo)",
	"añadir suelo abarata la tinta · 102 recetas (agua, tierra)": "el mismo recargo se pierde al dejar de ser muro",
}

var _runas: Dictionary = {}                          ## elemento de la runa -> RuneData
var _nombres: Dictionary = {}                        ## elemento de la runa -> nombre en castellano
var _grupos: Dictionary = {}                         ## clave del grupo -> {titulo, n, elementos, comunes, ejemplos}
var _fallos_decision: int = 0
var _pendientes_vistos: Dictionary = {}              ## textos de `PENDIENTES` que siguen igual
var _hechos: Dictionary = {}                         ## "elemento receta" -> Hechizo ya construido


func _initialize() -> void:
	await process_frame
	var inicio: int = Time.get_ticks_msec()
	# 30/12: R3 (`AGUA_VALE`) viene encendida y cambia solo el daño del agua; la foto es la de antes (la tabla nueva del agua la mira `prueba_dano_tinta`). Si se regenera la foto, quitar esto.
	load("res://nucleo/balance_combate.gd").AGUA_VALE = false
	for e in ELEMENTOS:
		_runas[e] = load("res://nucleo/%s_rune.tres" % e) as RuneData
		_nombres[e] = Objetos.elemento_de(_runas[e] as RuneData)
	var filas: Array = _hacer_foto()
	if OS.get_cmdline_user_args().has("--regenerar"):
		_escribir_foto(filas)
		print("foto escrita: %s · %d líneas · %.0f KB · %.1f s" % [RUTA, filas.size(), float(FileAccess.get_file_as_bytes(RUTA).size()) / 1024.0, _segundos(inicio)])
		print("FALLOS: 0")
		quit(0)
		return
	var fallos: int = 0
	print("A) FOTO · %d líneas" % filas.size())
	fallos += _comparar_foto(filas)
	print("B) DECISIONES")
	_decisiones()
	fallos += _fallos_decision
	print("C) REGLAS GENERALES")
	fallos += _reglas_generales()
	for texto in PENDIENTES:
		if not _pendientes_vistos.has(texto):
			fallos += 1
			print("  FALLO ya no sale el pendiente «%s»: si se ha arreglado, quítalo de PENDIENTES" % texto)
	print("PENDIENTES: %d (conocidos, no cuentan)" % _pendientes_vistos.size())
	print("tiempo: %.1f s" % _segundos(inicio))
	if fallos > 0:
		print("Si el cambio es una decisión: regenera la foto (-- --regenerar) y anótalo en docs/DIARIO.md.")
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)


func _segundos(desde: int) -> float:
	return float(Time.get_ticks_msec() - desde) / 1000.0


# --- Construir como lo hace el juego ---

## Lo mismo que `Lanzador3D.receta_de_ficha`: construir y, sin ningún glifo, fuego y agua salen como toque básico.
## Las recetas sin orden se guardan para construirlas una sola vez (nadie las modifica).
func _construir(e: String, contadores: Dictionary, orden: Array = []) -> Hechizo:
	if not orden.is_empty():
		return _construir_de_cero(e, contadores, orden)
	var clave: String = "%s %s" % [e, _texto_receta(contadores)]
	if not _hechos.has(clave):
		_hechos[clave] = _construir_de_cero(e, contadores)
	return _hechos[clave] as Hechizo


func _construir_de_cero(e: String, contadores: Dictionary, orden: Array = []) -> Hechizo:
	var h: Hechizo = Hechizo.construir(_runas[e] as RuneData, contadores, 1.0, false, orden)
	if h != null and Hechizo.es_toque_de(String(_nombres[e]), _total(contadores)):
		h.como_toque()
	return h


func _total(contadores: Dictionary) -> int:
	var n: int = 0
	for k in contadores:
		n += int(contadores[k])
	return n


func _contar(lista: Array) -> Dictionary:
	var c: Dictionary = {}
	for g in lista:
		c[g] = int(c.get(g, 0)) + 1
	return c


## Todas las combinaciones con repetición de 0 a `restante` glifos (sin las que mezclan dos formas que chocan).
func _combos(restante: int, desde: int, actual: Array, salida: Array) -> void:
	salida.append(actual.duplicate())
	if restante == 0:
		return
	for i in range(desde, GLIFOS.size()):
		var choca: bool = false
		for g in actual:
			choca = choca or Sigils.formas_chocan(String(g), GLIFOS[i])
		if choca:
			continue
		actual.append(GLIFOS[i])
		_combos(restante - 1, i, actual, salida)
		actual.pop_back()


func _texto_receta(contadores: Dictionary) -> String:
	var partes: PackedStringArray = []
	for g in [POSICION] + Array(GLIFOS):
		var n: int = int(contadores.get(g, 0))
		if n == 1:
			partes.append(String(g))
		elif n > 1:
			partes.append("%s ×%d" % [g, n])
	return "sin glifos" if partes.is_empty() else " + ".join(partes)


# --- Las columnas ---

func _num(v: float) -> String:
	var t: String = "%.2f" % v
	t = t.rstrip("0").rstrip(".")
	return "0" if t == "-0" else t


func _si(v: bool) -> String:
	return "sí" if v else "no"


func _casillas(h: Hechizo) -> int:
	var cas: float = Terreno3D.casilla
	return Lanzador3D.GeometriaV2.celdas(h.geo(), PUNTOS[1] * cas, Vector2.RIGHT, cas).size()


## Cuántas casillas mide a lo ancho (de través al tiro, que aquí va hacia +x) desde cada uno de los `PUNTOS`.
func _anchos_en_casillas(h: Hechizo) -> Array[int]:
	var cas: float = Terreno3D.casilla
	var salida: Array[int] = []
	for punto in PUNTOS:
		var lados: Dictionary = {}
		for c in Lanzador3D.GeometriaV2.celdas(h.geo(), punto * cas, Vector2.RIGHT, cas):
			lados[(c as Vector2i).y] = true
		salida.append(lados.size())
	return salida


## Lo que nota quien juega. `hijo` = el texto de lo que nace al impactar.
func _columnas(h: Hechizo) -> Dictionary:
	var nace: String = "punto" if h.en_punto else "jugadora"
	if h.suelo:
		nace = "suelo+punto" if h.en_punto else "suelo"
	var pulsa: bool = h.glifos.has("raido")
	return {
		"figura": h.figura(), "nace_en": nace, "vuelo": _num(h.distancia_max), "alcance_haz": _num(h.alcance_haz),
		"calor_haz": _num(1.0 + Hechizo.HAZ_CALOR_POR_GLIFO * float(maxi(h.glifos_linea() - 1, 0))) if h.haz else "0",
		"ancho": _num(2.0 * h.semieje_x), "alto": _num(2.0 * h.semieje_y), "fondo": _num(2.0 * h.semieje_z),
		"casillas": "-" if (h.haz or h.proyectil) else str(_casillas(h)),
		"dura": _num(h.persiste + h.permanencia), "carga": _num(h.retardo), "rebotes": str(h.rebotes), "busca": _num(h.busca),
		"pulso": _num(h.resuena), "pulso_cuando": h.momento_de("raido") if pulsa else "-", "solidez": _num(h.solidez),
		"empuje": _num(h.empuje), "fuerza_golpe": _num(h.fuerza_golpe), "deja": h.deja if h.deja != "" else "-",
		"toque": _si(h.toque), "piedra": _si(h.es_piedra_tierra()), "puente": str(h.longitud_plataforma_tierra()),
		"hijo": "-" if h.hijo_siguiente.is_empty() else _texto_receta(h.hijo_siguiente["glifos"] as Dictionary),
		"dano": _num(h.dano * h.potencia), "tinta": _num(h.coste_tinta), "recarga": _num(h.recarga), "mudos": "-",
	}


func _mismo_efecto(a: Dictionary, b: Dictionary) -> bool:
	for col in COLUMNAS:
		if not NO_SON_EFECTO.has(col) and a[col] != b[col]:
			return false
	return true


func _fila(seccion: String, e: String, receta: String, glifos: Array, columnas: Dictionary) -> Dictionary:
	var f: Dictionary = columnas.duplicate()
	f["seccion"] = seccion
	f["elemento"] = String(_nombres[e])
	f["receta"] = receta
	f["_glifos"] = glifos
	return f


## Una receta sin orden de dibujo, con su columna `mudos`.
func _fila_suelta(seccion: String, e: String, contadores: Dictionary) -> Dictionary:
	var col: Dictionary = _columnas(_construir(e, contadores))
	var mudos: PackedStringArray = []
	for g in contadores:
		var menos: Dictionary = contadores.duplicate()
		menos[g] = int(menos[g]) - 1
		if int(menos[g]) == 0:
			menos.erase(g)
		if _mismo_efecto(col, _columnas(_construir(e, menos))):
			mudos.append(String(g))
	col["mudos"] = "-" if mudos.is_empty() else ",".join(mudos)
	return _fila(seccion, e, _texto_receta(contadores), contadores.keys(), col)


## Una página «al impactar» (con orden de dibujo): la fila del padre y la del hijo.
func _filas_impacto(e: String, orden: Array) -> Array:
	var contadores: Dictionary = _contar(orden)
	var h: Hechizo = _construir(e, contadores, orden)
	var col: Dictionary = _columnas(h)
	var mudos: PackedStringArray = []
	for g in contadores:
		var menos_orden: Array = orden.duplicate()
		menos_orden.remove_at(menos_orden.find(g))
		if _mismo_efecto(col, _columnas(_construir(e, _contar(menos_orden), menos_orden))):
			mudos.append(String(g))
	col["mudos"] = "-" if mudos.is_empty() else ",".join(mudos)
	var texto: String = " → ".join(PackedStringArray(orden))
	var filas: Array = [_fila("al impactar", e, texto, contadores.keys(), col)]
	if not h.hijo_siguiente.is_empty():
		# Igual que `HechizoVivo._hijo_de_pagina`: se construye desde sus glifos y hereda la potencia del padre.
		var hijo: Hechizo = Hechizo.construir(h.fuente, h.hijo_siguiente["glifos"] as Dictionary, h.calidad, false, h.hijo_siguiente["orden"] as Array)
		hijo.potencia = h.potencia
		filas.append(_fila("al impactar", e, texto + " (hijo)", contadores.keys(), _columnas(hijo)))
	return filas


func _hacer_foto() -> Array:
	var base: Array = []
	_combos(MAX_GLIFOS_FOTO, 0, [], base)
	var con_posicion: Array = []
	_combos(MAX_GLIFOS_POSICION, 0, [], con_posicion)
	var filas: Array = []
	for e in ELEMENTOS:
		for combo in base:
			filas.append(_fila_suelta("glifos", e, _contar(combo)))
	for e in ELEMENTOS:
		for combo in con_posicion:
			filas.append(_fila_suelta("posicion", e, _contar([POSICION] + (combo as Array))))
	for e in ELEMENTOS:
		for prefijo in [["flecha"], ["flecha", "flecha"]]:
			for extra in ["", "rebote", "buscar"]:
				for x in ["flecha", "linea_x", "linea_z"]:
					var orden: Array = (prefijo as Array).duplicate()
					if extra != "":
						orden.append(extra)
					orden.append("retardo")
					orden.append(x)
					filas.append_array(_filas_impacto(e, orden))
	return filas


# --- A) La foto ---

func _escribir_foto(filas: Array) -> void:
	var todas: PackedStringArray = COLUMNAS_ID + COLUMNAS
	var lineas: PackedStringArray = ["\t".join(todas)]
	for f in filas:
		var celdas: PackedStringArray = []
		for col in todas:
			celdas.append(String(f[col]))
		lineas.append("\t".join(celdas))
	var archivo: FileAccess = FileAccess.open(RUTA, FileAccess.WRITE)
	if archivo == null:
		print("FALLO: no se puede escribir %s (error %d)" % [RUTA, FileAccess.get_open_error()])
		print("FALLOS: 1")
		quit(1)
		return
	archivo.store_string("\n".join(lineas) + "\n")
	archivo.close()


## clave «seccion|elemento|receta» -> fila. Vacío si la foto no existe o no se entiende.
func _leer_foto() -> Dictionary:
	if not FileAccess.file_exists(RUTA):
		return {}
	var lineas: PackedStringArray = FileAccess.get_file_as_string(RUTA).split("\n", false)
	if lineas.size() < 2:
		return {}
	var cabecera: PackedStringArray = lineas[0].trim_suffix("\r").split("\t")
	for col in COLUMNAS_ID:
		if not cabecera.has(col):
			return {}
	var foto: Dictionary = {}
	for i in range(1, lineas.size()):
		var celdas: PackedStringArray = lineas[i].trim_suffix("\r").split("\t")
		if celdas.size() != cabecera.size():
			return {}
		var f: Dictionary = {}
		for j in range(cabecera.size()):
			f[cabecera[j]] = celdas[j]
		foto[_clave(f)] = f
	return foto


func _clave(f: Dictionary) -> String:
	return "%s|%s|%s" % [f["seccion"], f["elemento"], f["receta"]]


## Los glifos de una fila de la foto que ya no se genera (se sacan de su texto).
func _glifos_del_texto(receta: String) -> Array:
	var salida: Array = []
	for trozo in receta.trim_suffix(" (hijo)").replace("→", "+").split("+"):
		var g: String = trozo.strip_edges().get_slice(" ", 0)
		if (g == POSICION or GLIFOS.has(g)) and not salida.has(g):
			salida.append(g)
	return salida


func _comparar_foto(filas: Array) -> int:
	var foto: Dictionary = _leer_foto()
	if foto.is_empty():
		print("  FALLO: la foto %s no existe o no se lee (solo se escribe con -- --regenerar)" % RUTA)
		return 1
	_grupos.clear()
	var vistas: Dictionary = {}
	for f in filas:
		var clave: String = _clave(f)
		vistas[clave] = true
		if not foto.has(clave):
			_apuntar("nuevas|" + String(f["seccion"]), "recetas NUEVAS en «%s»" % f["seccion"], f["elemento"], f["receta"], f["_glifos"])
			continue
		var antes: Dictionary = foto[clave]
		for col in COLUMNAS:
			var viejo: String = String(antes.get(col, "(sin columna)"))
			var nuevo: String = String(f[col])
			if viejo != nuevo:
				_apuntar("%s|%s|%s" % [col, viejo, nuevo], "%s: %s -> %s" % [col, viejo, nuevo], f["elemento"], f["receta"], f["_glifos"])
	for clave in foto:
		if not vistas.has(clave):
			var v: Dictionary = foto[clave]
			_apuntar("faltan|" + String(v["seccion"]), "recetas que YA NO SALEN en «%s»" % v["seccion"], String(v["elemento"]), String(v["receta"]), _glifos_del_texto(String(v["receta"])))
	return _informe()


func _apuntar(clave: String, titulo: String, elemento: String, receta: String, glifos: Array) -> void:
	if not _grupos.has(clave):
		_grupos[clave] = {"titulo": titulo, "n": 0, "elementos": [], "comunes": glifos.duplicate(), "ejemplos": []}
	var g: Dictionary = _grupos[clave]
	g["n"] = int(g["n"]) + 1
	if not (g["elementos"] as Array).has(elemento):
		(g["elementos"] as Array).append(elemento)
	g["comunes"] = (g["comunes"] as Array).filter(func(x: Variant) -> bool: return glifos.has(x))
	if (g["ejemplos"] as Array).size() < 2:
		(g["ejemplos"] as Array).append("«%s: %s»" % [elemento, receta])


## Imprime los grupos apuntados (de más recetas a menos) y devuelve cuántos son.
func _informe() -> int:
	var lista: Array = _grupos.values().filter(func(g: Dictionary) -> bool:
		return not _es_pendiente("%s · %d recetas (%s)" % [g["titulo"], g["n"], ", ".join(PackedStringArray(g["elementos"] as Array))]))
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["n"]) != int(b["n"]):
			return int(a["n"]) > int(b["n"])
		return String(a["titulo"]) < String(b["titulo"]))
	for i in range(mini(lista.size(), MAX_LINEAS_INFORME)):
		var g: Dictionary = lista[i]
		var comunes: String = "-" if (g["comunes"] as Array).is_empty() else ", ".join(PackedStringArray(g["comunes"] as Array))
		print("  FALLO %s · %d recetas (%s) · todas llevan: %s · p. ej. %s" % [g["titulo"], g["n"], ", ".join(PackedStringArray(g["elementos"] as Array)), comunes, ", ".join(PackedStringArray(g["ejemplos"] as Array))])
	if lista.size() > MAX_LINEAS_INFORME:
		print("  … y %d grupos más" % (lista.size() - MAX_LINEAS_INFORME))
	if lista.is_empty():
		print("  bien: sin diferencias")
	return lista.size()


# --- B) Decisiones escritas a mano (no se regeneran) ---

func _ok(texto: String, cumple: bool, detalle: String = "") -> void:
	if cumple:
		print("  bien  %s" % texto)
		return
	_fallos_decision += 1
	print("  FALLO %s · %s" % [texto, detalle])


## ¿Es un fallo ya conocido? Lo enseña con su motivo y lo da por visto.
func _es_pendiente(texto: String) -> bool:
	if not PENDIENTES.has(texto):
		return false
	_pendientes_vistos[texto] = true
	print("  PENDIENTE %s · %s" % [texto, PENDIENTES[texto]])
	return true


## `mal` es la lista de casos que no cumplen.
func _ok_casos(texto: String, mal: PackedStringArray, mirados: int) -> void:
	_ok(texto, mal.is_empty() and mirados > 0, "%d de %d casos; p. ej. %s" % [mal.size(), mirados, " · ".join(mal.slice(0, 3))])


func _decisiones() -> void:
	var todos: Array = []
	_combos(Hechizo.MAX_GLIFOS, 0, [], todos)
	var mal: PackedStringArray = []
	var n: int = 0
	for e in ELEMENTOS:
		for k in range(1, Hechizo.MAX_GLIFOS + 1):
			var h: Hechizo = _construir(e, {"flecha": k})
			n += 1
			if not is_equal_approx(h.distancia_max, float(mini(3 + k, 8))):
				mal.append("%s flecha ×%d vuela %s" % [_nombres[e], k, _num(h.distancia_max)])
	_ok_casos("18/12 · la flecha vuela 4, +1 por flecha, tope 8", mal, n)

	mal = []
	n = 0
	var mal_haz: PackedStringArray = []
	var haces: int = 0
	var mal_carga: PackedStringArray = []
	var cargas: int = 0
	var mal_suelo: PackedStringArray = []
	var suelos: int = 0
	for e in ELEMENTOS:
		for k in range(1, Hechizo.MAX_GLIFOS + 1):
			if not _construir(e, {"linea_x": k}).haz:
				mal_haz.append("%s linea_x ×%d no es haz" % [_nombres[e], k])
		for combo in todos:
			var c: Dictionary = _contar(combo)
			var h: Hechizo = _construir(e, c)
			var texto: String = "%s %s" % [_nombres[e], _texto_receta(c)]
			var rebotes: int = int(c.get("rebote", 0))
			if rebotes > 0:
				var sin: Dictionary = c.duplicate()
				sin.erase("rebote")
				var d0: float = _construir(e, sin).distancia_max
				if d0 > 0.0:
					n += 1
					if not is_equal_approx(h.distancia_max, minf(d0 + float(rebotes), 8.0)):
						mal.append("%s: %s (sin rebote %s)" % [texto, _num(h.distancia_max), _num(d0)])
			if h.haz:
				haces += 1
				if not is_equal_approx(h.alcance_haz, 4.0):
					mal_haz.append("%s mide %s" % [texto, _num(h.alcance_haz)])
			if c.has("retardo"):
				cargas += 1
				if not is_equal_approx(h.retardo, float(mini(int(c["retardo"]), 3))):
					mal_carga.append("%s: %s s" % [texto, _num(h.retardo)])
			if String(_nombres[e]) == "tierra" and c.has("suelo") and combo.size() < Hechizo.MAX_GLIFOS:
				suelos += 1
				var con: Dictionary = c.duplicate()
				con[POSICION] = 1
				if h.en_punto:
					mal_suelo.append("%s nace en el punto sin posicion" % texto)
				if not _construir(e, con).en_punto:
					mal_suelo.append("%s + posicion no nace en el punto" % texto)
	_ok_casos("17/12 · cada rebote suma 1 de vuelo a lo que vuela (tope 8)", mal, n)
	_ok_casos("18/12 · el haz mide 4 lleve las líneas que lleve", mal_haz, haces)

	for k in range(1, 4):
		mal = []
		for e in ELEMENTOS:
			var h: Hechizo = _construir(e, {"linea_z": k})
			var anchos: Array[int] = _anchos_en_casillas(h)
			if anchos.any(func(a: int) -> bool: return a != k):
				mal.append(String(_nombres[e]))
				print("        %s linea_z ×%d: %s casillas según el punto" % [_nombres[e], k, anchos])
		var regla: String = "17/12 · muro: linea_z ×%d mide %d casillas de ancho" % [k, k]
		if not _es_pendiente("%s · %d de %d casos (%s)" % [regla, mal.size(), ELEMENTOS.size(), ", ".join(mal)]):
			_ok_casos(regla, mal, ELEMENTOS.size())

	_ok_casos("28/11 · tierra + suelo no nace en el punto apuntado salvo con posicion", mal_suelo, suelos)
	for e in ELEMENTOS:
		var solo: Hechizo = _construir(e, {})
		if String(_nombres[e]) == "tierra":
			_ok("7/12 · tierra sin glifos = piedra", solo.es_piedra_tierra() and not solo.toque, "piedra %s, toque %s" % [_si(solo.es_piedra_tierra()), _si(solo.toque)])
		else:
			_ok("7/12 · %s sin glifos = toque" % _nombres[e], solo.toque and not solo.es_piedra_tierra(), "toque %s" % _si(solo.toque))
	_ok("22/12 · haz y muro chocan", Sigils.formas_chocan("linea_x", "linea_z") and Sigils.formas_chocan("linea_z", "linea_x"), "no chocan")
	_ok("22/12 · repetir la misma forma no choca", not Sigils.formas_chocan("linea_x", "linea_x") and not Sigils.formas_chocan("linea_z", "linea_z"), "chocan")
	_ok("22/12 · máximo 6 glifos", Hechizo.MAX_GLIFOS == 6, "MAX_GLIFOS = %d" % Hechizo.MAX_GLIFOS)
	_ok_casos("carga · 1 s por glifo hasta 3", mal_carga, cargas)


# --- C) Reglas generales ---

func _incumple(regla: String, e: String, contadores: Dictionary) -> void:
	_apuntar(regla, regla, String(_nombres[e]), _texto_receta(contadores), contadores.keys())


func _numeros_malos(campo: String, v: Variant, e: String, c: Dictionary) -> void:
	if v is float or v is int:
		var x: float = float(v)
		if not is_finite(x):
			_incumple("%s no es finito" % campo, e, c)
		elif x < 0.0 and campo != "temperatura" and campo != "aceleracion":       # estos dos llevan signo
			_incumple("%s es negativo" % campo, e, c)
	elif v is Array:
		for x in v:
			_numeros_malos(campo, x, e, c)


func _reglas_generales() -> int:
	_grupos.clear()
	var todos: Array = []
	_combos(Hechizo.MAX_GLIFOS, 0, [], todos)
	var probadas: int = 0
	for e in ELEMENTOS:
		var tintas: Dictionary = {}              ## texto de la receta -> tinta
		for combo in todos:
			var c: Dictionary = _contar(combo)
			var h: Hechizo = _construir(e, c)
			probadas += 1
			if h == null:
				_incumple("construir devuelve null", e, c)
				continue
			if not h.ignorados.is_empty():
				_incumple("glifos ignorados", e, c)
			tintas[_texto_receta(c)] = h.coste_tinta
			if not (is_finite(h.coste_tinta) and h.coste_tinta > 0.0):
				_incumple("tinta no es mayor que 0", e, c)
			var d: Dictionary = h.a_diccionario()
			for campo in d:
				if campo != "origen" and campo != "glifos":
					_numeros_malos(String(campo), d[campo], e, c)
			for s in [h.semieje_x, h.semieje_z]:
				if s < h.grosor_min - 0.0001 or s > Hechizo.LIM_SEMIEJE_HORIZONTAL + 0.0001:
					_incumple("semieje horizontal fuera de límites", e, c)
			if h.semieje_y < h.grosor_min - 0.0001 or h.semieje_y > Hechizo.LIM_SEMIEJE_ALTO + 0.0001:
				_incumple("semieje alto fuera de límites", e, c)
			if h.elevacion > Hechizo.LIM_ELEVACION:
				_incumple("pasa LIM_ELEVACION", e, c)
			if h.distancia_max > Hechizo.LIM_DISTANCIA:
				_incumple("pasa LIM_DISTANCIA", e, c)
			if h.persiste + h.permanencia > Hechizo.LIM_VIDA_S + 0.0001:
				_incumple("pasa LIM_VIDA_S", e, c)
			if h.copias < 1 or h.copias > Hechizo.LIM_COPIAS:
				_incumple("copias fuera de límites", e, c)
			# El orden en que llegan los contadores no cambia nada (muestra: una de cada siete recetas).
			if probadas % 7 == 0 and c.size() > 1:
				var claves: Array = c.keys()
				claves.reverse()
				var al_reves: Dictionary = {}
				for k in claves:
					al_reves[k] = c[k]
				var otro: Dictionary = _construir_de_cero(e, al_reves).a_diccionario()
				for campo in d:
					if campo != "origen" and otro[campo] != d[campo]:
						_incumple("el orden de los contadores cambia %s" % campo, e, c)
		# Añadir un glifo nunca abarata.
		for combo in todos:
			if combo.size() >= Hechizo.MAX_GLIFOS:
				continue
			var c: Dictionary = _contar(combo)
			for g in GLIFOS:
				var mas: Dictionary = c.duplicate()
				mas[g] = int(mas.get(g, 0)) + 1
				var texto: String = _texto_receta(mas)
				if tintas.has(texto) and float(tintas[texto]) < float(tintas[_texto_receta(c)]) - 0.0001:
					_incumple("añadir %s abarata la tinta" % g, e, c)
	print("  %d recetas probadas (0 a %d glifos)" % [probadas, Hechizo.MAX_GLIFOS])
	return _informe()

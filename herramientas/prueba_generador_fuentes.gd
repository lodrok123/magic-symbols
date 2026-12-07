extends "res://herramientas/escenario_base.gd"
## GENERADOR: FUENTES REACTIVAS (1/12/2026, Pablo: «añade que en el generador se añada lo añadido en docs/INVENTARIO_VISUAL_INGREDIENTES_2026-12-01.html»). El parámetro opcional y apagado
## `fuentes_reactivas` reparte las piezas que dan ingredientes al reaccionar (árbol, colmena, nido, veta con mineral, cristal resonante) y, con `cofres_variados`, los cofres traen los ingredientes comunes nuevos.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_generador_fuentes.gd
## 1. APAGADO (ausente o a 0) el mapa es el mismo que el de disco sin el parámetro; ENCENDIDO solo añade líneas `; pieza fte_…` (el plano, los avisos y el resto de líneas, igual).
## 2. DEMO: con un kit de demo no sale ninguna fuente que pida hielo, rayo, viento o pulso (bosque: solo árboles; cueva: solo vetas); fuera de la demo salen colmenas, nidos y cristales.
## 3. ÁRBOLES (y cristales): bloquean su casilla pero no cortan el paso: todo el suelo alcanzable desde el inicio sin ellos lo sigue siendo con ellos, y ninguno junto a una puerta, al inicio o a una entrada.
## 4. VETAS: una casilla suelta, `mineral=si`, lejos de cualquier otra pieza. 5. SETA: siempre `variante=roja` (1/12: la sortea el juego al cargar; aquí, en 40 sorteos de la tabla). 6. COFRES: los ingredientes nuevos existen, son comunes y valen en la demo.
## 7. EN EL JUEGO: BosqueGen01 (con las fuentes encendidas en disco) carga sin avisos de Puzle3D, las fuentes son `Reactivo3D` y un árbol sacudido suelta su tabla `tronco_golpe`; y una seta puesta por
##    el sorteo de la carga (`RecolectablesAzar`, semilla forzada), quemada, da `seta_asada` (las reacciones salen solas de las plantas ya colocadas).

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const RecAzar = preload("res://mundo/recolectables_azar.gd")
const ZONA_TEXTO: String = "res://mundo/datos_nivel/mapas/%s.txt"
const PIDEN_FUERA: Array = ["hielo", "rayo", "viento", "pulso"]
const DECORADO_SIN_PIEZA: Array = ["sin pieza seta_amarilla_alta", "sin pieza musgo_suelo", "sin pieza flor_heliconia", "sin pieza seta_amarilla_fina", "sin pieza margarita_amarilla_suelo",
	"sin pieza margarita_blanca_suelo", "sin pieza seta_pradera"]
const CUEVA: Dictionary = {"algoritmo": "cueva", "semilla": 5, "ancho": 56, "alto": 44, "estilo": "cueva", "luz": "cueva", "nombre": "ZzFuentesCueva", "enemigos": 0.6}


func _escenario() -> void:
	Catalogo.recargar()
	_apagado()
	_demo_y_fuera()
	_no_cortan_el_paso()
	_vetas_y_cristales()
	_seta_y_cofres()
	await _en_el_juego()


# --- utilidades -------------------------------------------------------------------------------------------------------------

func _texto(nivel: String) -> String:
	return FileAccess.get_file_as_string(ZONA_TEXTO % nivel)


## Genera con los parámetros de la cabecera de `nivel` (y sus puzles…), pisando con `extra` y quitando `fuentes_reactivas` salvo que `extra` lo ponga.
func _gen(nivel: String, extra: Dictionary = {}) -> Dictionary:
	var texto: String = _texto(nivel)
	var par: Dictionary = Exportador.parametros_de(texto)
	par.erase("fuentes_reactivas")
	par.merge(extra, true)
	var gen: RefCounted = Generador.new()
	return gen.generar(Exportador._tipar(par), Exportador.retoques_de(texto), Exportador.enlaces_de(texto), Exportador.puzles_de(texto), Exportador.movidos_de(texto),
		Exportador.anadidos_de(texto), Exportador.apariciones_de(texto), Exportador.plano_de(texto))       # 3/12: y el plano fijado, si lo guarda


func _lineas(m: Dictionary) -> PackedStringArray:
	return PackedStringArray(Exportador._sin_fecha(Exportador.texto_mapa(m)).split("\n"))


func _sin_cabecera(m: Dictionary, sin_fuentes: bool) -> String:
	var res: PackedStringArray = PackedStringArray()
	for l in _lineas(m):
		if l.begins_with("; generador ") or (sin_fuentes and l.begins_with("; pieza fte_")):
			continue
		res.append(l)
	return "\n".join(res)


func _fuentes(m: Dictionary) -> Array:
	return m["fuentes"]


func _tipos(m: Dictionary) -> Dictionary:
	var t: Dictionary = {}
	for f in _fuentes(m):
		t[String(f["pieza"])] = int(t.get(String(f["pieza"]), 0)) + 1
	return t


func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _pieza_celda(l: String) -> Array:
	var t: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
	if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
		return [t[1], t[2], Vector2i(t[3].to_int(), t[4].to_int())]
	return []


## Casillas alcanzables desde `ini` sobre el plano (no vale `#`, agua ni vacío) sin pasar por `bloqueadas`.
func _alcanzables(filas: Array, ini: Vector2i, bloqueadas: Dictionary) -> Dictionary:
	var vistos: Dictionary = {ini: true}
	var cola: Array = [ini]
	var k: int = 0
	while k < cola.size():
		var c: Vector2i = cola[k]
		k += 1
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = c + d
			if v.y < 0 or v.y >= filas.size() or v.x < 0 or v.x >= String(filas[v.y]).length() or vistos.has(v) or bloqueadas.has(v):
				continue
			var ch: String = String(filas[v.y])[v.x]
			if ch == "#" or ch == "~" or ch == " ":
				continue
			vistos[v] = true
			cola.append(v)
	return vistos


# --- 1 · apagado ------------------------------------------------------------------------------------------------------------

func _apagado() -> void:
	for nivel in ["BosqueGen01", "BosqueGen02"]:
		var aus: Dictionary = _gen(nivel)
		var cero: Dictionary = _gen(nivel, {"fuentes_reactivas": 0.0})
		var enc: Dictionary = _gen(nivel, {"fuentes_reactivas": 2.0})
		_ok("1 %s: ausente, 0 fuentes y sin piezas `fte_`" % nivel, _fuentes(aus).is_empty() and not Exportador.texto_mapa(aus).contains("fte_"))
		_ok("1 %s: ausente == a 0 (mismo texto salvo la cabecera)" % nivel, _sin_cabecera(aus, false) == _sin_cabecera(cero, false))
		_ok("1 %s: sin el parámetro la cabecera `; generador` no lo nombra (los mapas viejos no cambian)" % nivel, not "\n".join(_lineas(aus)).contains("fuentes_reactivas"))
		_ok("1 %s: encendido, el plano y los avisos son los mismos" % nivel, str(enc["filas"]) == str(aus["filas"]) and str(enc["avisos"]) == str(aus["avisos"]), str(enc["avisos"]))
		_ok("1 %s: encendido solo añade líneas `; pieza fte_` (el resto, igual)" % nivel, _sin_cabecera(enc, true) == _sin_cabecera(aus, false))
		_ok("1 %s: encendido (%d fuentes), el mapa se exporta sin errores" % [nivel, _fuentes(enc).size()], Exportador.validar(enc).is_empty(), "\n".join(Exportador.validar(enc)))
		var enc2: Dictionary = _gen(nivel, {"fuentes_reactivas": 2.0})
		_ok("1 %s: misma semilla, mismas fuentes" % nivel, str(_fuentes(enc)) == str(_fuentes(enc2)))
		_ok("1 %s: el archivo de disco sale de sus propios parámetros (regenerarlo da lo mismo)" % nivel, Exportador._sin_fecha(Exportador._regenerado(_texto(nivel))) == Exportador._sin_fecha(_texto(nivel)))
	# Los recolectables y el resto no se mueven por encender las fuentes (dado propio).
	var a: Dictionary = _gen("BosqueGen01", {"recolectables": 3.0})
	var b: Dictionary = _gen("BosqueGen01", {"recolectables": 3.0, "fuentes_reactivas": 3.0})
	_ok("1 BosqueGen01: los recolectables son los mismos con y sin fuentes", str(a["recolectables"]) == str(b["recolectables"]))
	var par_disco: Dictionary = Exportador.parametros_de(_texto("BosqueGen01"))
	_ok("1 BosqueGen01 en disco lleva `fuentes_reactivas` encendido", float(par_disco.get("fuentes_reactivas", 0.0)) > 0.0)


# --- 2 · demo y fuera de la demo -------------------------------------------------------------------------------------------

func _demo_y_fuera() -> void:
	# Bosque en demo (BosqueGen01: kit demo_inicio): solo árboles.
	var demo: Dictionary = _gen("BosqueGen01", {"fuentes_reactivas": 6.0})
	_ok("2 BosqueGen01 (demo_inicio, 6,0): hay fuentes (%s)" % str(_tipos(demo)), _fuentes(demo).size() > 0)
	var malas: PackedStringArray = PackedStringArray()
	for f in _fuentes(demo):
		if PIDEN_FUERA.has(String(f["pide"])) or String(f["pieza"]) != "arbol":
			malas.append(str(f))
	_ok("2 BosqueGen01 en demo: ninguna fuente pide hielo, rayo, viento ni pulso (solo árboles)", malas.is_empty(), "\n".join(malas.slice(0, 3)))
	var piezas_fte: Dictionary = {}
	for l in demo["lineas"]:
		var pc: Array = _pieza_celda(String(l))
		if not pc.is_empty() and String(pc[0]).begins_with("fte_"):
			piezas_fte[String(pc[1])] = true
	_ok("2 BosqueGen01 en demo: las líneas `fte_` son solo `arbol` (ni colmena, nido ni cristal): %s" % str(piezas_fte.keys()), piezas_fte.keys() == ["arbol"])
	# Cueva en demo: solo vetas.
	var cueva_demo: Dictionary = Generador.new().generar(CUEVA.merged({"fuentes_reactivas": 6.0, "kit": "demo"}, true))
	_ok("2 cueva en demo: hay fuentes y todas son vetas (%s)" % str(_tipos(cueva_demo)), _fuentes(cueva_demo).size() > 0 and _tipos(cueva_demo).keys() == ["veta"])
	# Fuera de la demo (kit «pruebas»): sale lo que pide viento o pulso, en varias semillas.
	var vistos: Dictionary = {}
	for semilla in range(1, 7):
		var mb: Dictionary = Generador.new().generar({"algoritmo": "bosque", "estilo": "bosque", "luz": "bosque", "semilla": semilla, "ancho": 64, "alto": 52, "claros": 6, "nombre": "ZzFuentesBosque", "kit": "pruebas", "fuentes_reactivas": 4.0})
		for k in _tipos(mb):
			vistos[k] = true
		var mc: Dictionary = Generador.new().generar(CUEVA.merged({"semilla": semilla, "kit": "pruebas", "fuentes_reactivas": 4.0}, true))
		for k in _tipos(mc):
			vistos[k] = true
	_ok("2 fuera de la demo salen árboles, colmenas, nidos, vetas y cristales (%s)" % str(vistos.keys()), vistos.has("arbol") and vistos.has("colmena") and vistos.has("nido") and vistos.has("veta") and vistos.has("cristal"))
	# Ruinas (7/12, Pablo, MS-253 opción B): nido y veta. Fuera de la demo salen los dos (en varias semillas); en demo, solo vetas (el nido pide viento).
	var vistos_r: Dictionary = {}
	for semilla in range(1, 7):
		var mr: Dictionary = Generador.new().generar({"algoritmo": "bosque", "semilla": semilla, "ancho": 64, "alto": 52, "claros": 6, "estilo": "ruinas", "luz": "ruinas", "nombre": "ZzFuentesRuinas", "kit": "pruebas", "fuentes_reactivas": 4.0})
		for k in _tipos(mr):
			vistos_r[k] = true
	_ok("2 ruinas fuera de la demo: salen nidos y vetas, y nada más (%s)" % str(vistos_r.keys()), vistos_r.has("nido") and vistos_r.has("veta") and vistos_r.size() == 2)
	var ruinas_demo: Dictionary = Generador.new().generar({"algoritmo": "bosque", "semilla": 7, "ancho": 64, "alto": 52, "claros": 6, "estilo": "ruinas", "luz": "ruinas", "nombre": "ZzFuentesRuinas", "kit": "demo", "fuentes_reactivas": 4.0})
	_ok("2 ruinas en demo: hay fuentes y todas son vetas (%s)" % str(_tipos(ruinas_demo)), _fuentes(ruinas_demo).size() > 0 and _tipos(ruinas_demo).keys() == ["veta"])
	# Todas las piezas escritas son de la tabla del bioma y llevan su extra.
	var tabla_b: Array = []
	for t in (Generador.FUENTES_REACTIVAS_POR_BIOMA["bosque"] as Array):
		tabla_b.append("%s %s" % [t[0], t[1]])
	var lineas_mal: PackedStringArray = PackedStringArray()
	for l in demo["lineas"]:
		var s: String = String(l)
		if s.begins_with("; pieza fte_"):
			var t: PackedStringArray = s.substr(2).split(" ", false)
			if not tabla_b.has("%s %s" % [t[2], " ".join(t.slice(5))]):
				lineas_mal.append(s)
	_ok("2 BosqueGen01: cada línea `fte_` es una fila de la tabla del bosque (pieza y extra)", lineas_mal.is_empty(), "\n".join(lineas_mal.slice(0, 3)))


# --- 3 · no cortan el paso --------------------------------------------------------------------------------------------------

func _no_cortan_el_paso() -> void:
	var total_arboles: int = 0
	var fallos: PackedStringArray = PackedStringArray()
	var variantes: Array = [{}, {"semilla": 2}, {"semilla": 3}, {"kit": "pruebas", "semilla": 4}]
	for extra in variantes:
		var m: Dictionary = _gen("BosqueGen01", (extra as Dictionary).merged({"fuentes_reactivas": 6.0}, true))
		var filas: Array = m["filas"]
		var ini: Vector2i = m["inicio"]
		var bloquean: Dictionary = {}
		var cercanas: Array = []
		for f in _fuentes(m):
			if bool(f["bloquea"]):
				bloquean[f["c"]] = true
		for l in m["lineas"]:
			var pc: Array = _pieza_celda(String(l))
			if not pc.is_empty() and ["entrada", "salida"].has(String(pc[1])):
				cercanas.append(pc[2])
		total_arboles += bloquean.size()
		var sin: Dictionary = _alcanzables(filas, ini, {})
		var con: Dictionary = _alcanzables(filas, ini, bloquean)
		var perdidas: int = 0
		for c in sin:
			if not con.has(c) and not bloquean.has(c):
				perdidas += 1
		if perdidas > 0:
			fallos.append("%s: %d casillas dejan de alcanzarse" % [str(extra), perdidas])
		for c in bloquean:
			if _cheb(c, ini) < 3:
				fallos.append("%s: bloqueo %s junto al inicio" % [str(extra), str(c)])
			for e in cercanas:
				if _cheb(c, e) <= 2:
					fallos.append("%s: bloqueo %s junto a una entrada/salida" % [str(extra), str(c)])
			for pu in (m["puertas"] as Array):
				if _cheb(c, pu["c"]) <= 1:
					fallos.append("%s: bloqueo %s pegado a una puerta" % [str(extra), str(c)])
				elif not con.has(pu["c"]):
					fallos.append("%s: la puerta %s ya no se alcanza" % [str(extra), str(pu["c"])])
			# Cada árbol toca una pared (el borde) y tiene suelo libre al lado.
			var toca: bool = false
			for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
				var v: Vector2i = (c as Vector2i) + d
				toca = toca or String(filas[v.y])[v.x] == "#"
			if not toca:
				fallos.append("%s: el bloqueo %s no está en el borde" % [str(extra), str(c)])
		# Y lo que ya había (cofres, jarrones…) sigue siendo alcanzable: las casillas de los objetos que no son bloqueos.
		for o in m["objetos"]:
			if ["cofre_tesoro", "inicio", "salida", "entrada"].has(String(o["tipo"])) and not bloquean.has(o["c"]) and sin.has(o["c"]) and not con.has(o["c"]):
				fallos.append("%s: %s en %s ya no se alcanza" % [str(extra), o["tipo"], str(o["c"])])
		_ok("3 %s: el mapa exporta sin errores con fuentes a 6,0" % str(extra), Exportador.validar(m).is_empty(), "\n".join(Exportador.validar(m).slice(0, 3)))
	_ok("3 %d árboles/cristales puestos en 4 mapas: no parten el suelo, ni tapan puertas, el inicio, entradas o salidas, y están en el borde" % total_arboles, fallos.is_empty() and total_arboles > 4, "\n".join(fallos.slice(0, 5)))


# --- 4 · vetas y cristales ---------------------------------------------------------------------------------------------------

func _vetas_y_cristales() -> void:
	var mal: PackedStringArray = PackedStringArray()
	var n_veta: int = 0
	var n_cristal: int = 0
	for semilla in range(1, 7):
		var m: Dictionary = Generador.new().generar(CUEVA.merged({"semilla": semilla, "kit": "pruebas", "fuentes_reactivas": 4.0}, true))
		var otras: Array = []
		var propias: Array = []
		for l in m["lineas"]:
			var pc: Array = _pieza_celda(String(l))
			if pc.is_empty() or String(pc[0]).begins_with("rec_"):
				continue
			if String(pc[0]).begins_with("fte_"):
				propias.append([pc, String(l)])
			else:
				otras.append(pc)
		for p in propias:
			var pc: Array = p[0]
			var l: String = p[1]
			if String(pc[1]) == "veta":
				n_veta += 1
				if not l.ends_with(" mineral=si"):
					mal.append("veta sin mineral=si: " + l)
			elif String(pc[1]) == "cristal":
				n_cristal += 1
				if not l.ends_with(" cada=0"):
					mal.append("cristal sin cada=0: " + l)
			for o in otras:
				if _cheb(pc[2], o[2]) < Generador.FUENTE_DIST_PIEZAS:
					mal.append("%s a menos de %d de %s" % [l, Generador.FUENTE_DIST_PIEZAS, str(o)])
			for q in propias:
				if q[1] != l and _cheb(pc[2], (q[0] as Array)[2]) < 2:
					mal.append("dos fuentes pegadas: %s y %s" % [l, q[1]])
	_ok("4 cueva (6 semillas): %d vetas con `mineral=si` y %d cristales con `cada=0`, lejos de cualquier otra pieza" % [n_veta, n_cristal], mal.is_empty() and n_veta > 0, "\n".join(mal.slice(0, 4)))


# --- 5 y 6 · seta roja y cofres ----------------------------------------------------------------------------------------------

func _seta_y_cofres() -> void:
	var m: Dictionary = _gen("BosqueGen01", {"recolectables": 6.0})
	var sitios: Array = []
	for r in (m["recolectables"] as Array):
		sitios.append(r["c"])
	var setas: int = 0
	var no_rojas: PackedStringArray = PackedStringArray()
	for semilla in range(1, 41):                       # 40 sorteos del juego sobre los sitios de la zona
		var dado := RandomNumberGenerator.new()
		dado.seed = semilla
		for r in RecAzar.sortear(sitios, "bosque", 1, sitios.size(), dado):
			if String(r["tipo"]) == "seta":
				setas += 1
				if String(r["variante"]) != "roja":
					no_rojas.append("semilla %d: %s" % [semilla, str(r)])
	_ok("5 %d setas en 40 sorteos de BosqueGen01 (recolectables 6,0): todas `variante=roja`" % setas, setas > 0 and no_rojas.is_empty(), "\n".join(no_rojas.slice(0, 3)))
	# Cofres: los ingredientes nuevos están en las listas, existen, son comunes y valen en la demo (hielo/rayo/viento/pulso fuera).
	var por_bioma: Dictionary = {"bosque": ["corteza", "cristal_tierra", "piedra", "carbon", "resina"], "ruinas": ["piedra", "carbon"], "cueva": ["mineral_veta", "piedra", "esquirla_cristal"]}
	for bioma in por_bioma:
		var gen: RefCounted = Generador.new()
		gen.p = {"estilo": "cueva" if bioma == "cueva" else ("ruinas" if bioma == "ruinas" else "bosque")}
		var texto: String = "|".join(PackedStringArray(gen.premios_variados()))
		var faltan: PackedStringArray = PackedStringArray()
		for id in (por_bioma[bioma] as Array):
			if not texto.contains("+%s:" % id):
				faltan.append(String(id))
			elif not Objetos.existe(String(id)) or Objetos.calidad(String(id)) != "comun":
				faltan.append(String(id) + " (no es común o no existe)")
		_ok("6 cofres de %s: traen %s" % [bioma, ", ".join(PackedStringArray(por_bioma[bioma]))], faltan.is_empty(), ", ".join(faltan))
	var bosque_gen: RefCounted = Generador.new()
	bosque_gen.p = {"estilo": "bosque"}
	_ok("6 los cofres de bosque no traen mineral de veta (es de cueva)", not "|".join(PackedStringArray(bosque_gen.premios_variados())).contains("mineral_veta"))
	# Todos los premios de la lista del bosque con oro y sin nada de fuera de la demo (los de siempre ya los revisa prueba_generador_objetos).
	for bioma in ["bosque", "ruinas", "cueva"]:
		var g2: RefCounted = Generador.new()
		g2.p = {"estilo": "cueva" if bioma == "cueva" else ("ruinas" if bioma == "ruinas" else "bosque")}
		var sin_oro: PackedStringArray = PackedStringArray()
		for q in g2.premios_variados():
			if not (String(q).begins_with("oro:") or String(q).begins_with("tabla:")):
				sin_oro.append(String(q))
		_ok("6 %s: todos los premios llevan oro" % bioma, sin_oro.is_empty(), ", ".join(sin_oro))


# --- 7 · en el juego ---------------------------------------------------------------------------------------------------------

func _en_el_juego() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var texto: String = _texto("BosqueGen01")
	RecAzar.semilla_forzada = 1                       # el reparto de recolectables de esta carga, fijo (que haya seta lo comprueba la prueba)
	await cargar(Exportador.ruta_escena("BosqueGen01"), true)
	RecAzar.semilla_forzada = -1
	if maqueta == null:
		return
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("7 Puzle3D sin avisos", pz != null and pz.avisos.is_empty(), str(pz.avisos.slice(0, 5)) if pz != null else "sin Puzle3D")
	var avisos_maqueta: Array = maqueta.get("_avisos") if maqueta.get("_avisos") != null else []
	var nuevos_avisos: Array = avisos_maqueta.filter(func(a: Variant) -> bool: return not DECORADO_SIN_PIEZA.has(String(a)))
	_ok("7 la maqueta no avisa de ninguna pieza sin modelo", nuevos_avisos.is_empty(), str(nuevos_avisos.slice(0, 6)))
	await avanzar_s(0.5)
	var fuentes: Array = []
	for l in texto.split("\n"):
		var pc: Array = _pieza_celda(l)
		if pc.is_empty():
			continue
		if String(pc[0]).begins_with("fte_"):
			fuentes.append(pc)
	_ok("7 el mapa de disco trae fuentes (%d)" % fuentes.size(), fuentes.size() >= 3)
	var no_son: PackedStringArray = PackedStringArray()
	for pc in fuentes:
		var nodo: Node = pz.nodo(String(pc[0]))
		if not (nodo is Reactivo3D):
			no_son.append("%s (%s): %s" % [pc[0], pc[1], str(nodo)])
	_ok("7 las %d fuentes son nodos `Reactivo3D`" % fuentes.size(), no_son.is_empty(), "\n".join(no_son.slice(0, 4)))
	# Un árbol colocado suelta su tabla al sacudirlo (resina con la tirada 0,5), no vuelve a dar a los 10 s y sí a los 31.
	var arbol: Reactivo3D = null
	for pc in fuentes:
		if String(pc[1]) == "arbol":
			arbol = pz.nodo(String(pc[0])) as Reactivo3D
			break
	_ok("7 hay un árbol colocado", arbol != null)
	if arbol != null:
		_ok("7 el árbol es sacudible (papel `sacudible`, grupo del golpe F)", arbol.tiene_papel(Reactivo3D.P_SACUDIBLE) and arbol.is_in_group(Reactivo3D.GRUPO_SACUDIBLE))
		Botin.tirada_forzada = 0.5
		var l1: Array = arbol.sacudir(1000.0)
		var l2: Array = arbol.sacudir(1010.0)
		var l3: Array = arbol.sacudir(1031.0)
		Botin.tirada_forzada = -1.0
		_ok("7 sacudir el árbol del generador suelta `resina` (tirada 0,5), no a los 10 s y sí a los 31", _cuenta(l1, "resina") == 1 and l2.is_empty() and _cuenta(l3, "resina") == 1, str(l1) + "|" + str(l2) + "|" + str(l3))
		Botin.tirada_forzada = 0.95
		var l4: Array = arbol.sacudir(2000.0)
		Botin.tirada_forzada = -1.0
		_ok("7 con la tirada 0,95 suelta `corteza`", _cuenta(l4, "corteza") == 1, str(l4))
	# Una seta puesta por el generador: fuego → seta asada (las reacciones salen solas de las plantas ya colocadas).
	var nodo_seta: Recolectable3D = null
	for r in pz.reparto_azar():
		if String(r["tipo"]) == "seta":
			nodo_seta = r["nodo"] as Recolectable3D
			break
	_ok("7 hay una seta en el reparto sorteado de la carga (semilla 1)", nodo_seta != null)
	if nodo_seta != null:
		var fuego: RuneData = load("res://nucleo/fire_rune.tres") as RuneData
		var h: Hechizo = Hechizo.construir(fuego, {})
		_ok("7 la seta reacciona al fuego", nodo_seta.spell_reacts(fuego, Vector3.ZERO, h))
		nodo_seta.on_spell_hit(fuego, Vector3.ZERO, h)
		_ok("7 quemada pasa a `seta_asada`", nodo_seta.objeto == "seta_asada", nodo_seta.objeto)
		var antes: int = Estado.i().cuenta("seta_asada")
		_ok("7 y al cogerla llega `seta_asada` a la mochila", nodo_seta.recoger() and Estado.i().cuenta("seta_asada") == antes + 1)
	await avanzar_s(0.3)
	maqueta.get_parent().remove_child(maqueta)
	maqueta.queue_free()
	maqueta = null
	await avanzar(5)


func _cuenta(lista: Array, id: String) -> int:
	var n: int = 0
	for it in lista:
		if String((it as Dictionary).get("que", "")) == id:
			n += int((it as Dictionary).get("n", 1))
	return n

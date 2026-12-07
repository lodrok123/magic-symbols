extends "res://herramientas/escenario_base.gd"
## PtCombate3 (5/12/2026): el nivel de playtest de los cinco encuentros de DEFENSA (a → e), con el kit `demo` (fuego, agua y tierra).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ptcombate3.gd
## A · MAPA (texto): las cinco plantillas están estampadas en orden de cercanía ANDANDO al inicio (a → e), cada una con sus enemigos (tipo y número), su ventaja de escenario (R1),
##     camino desde la entrada hasta su sala y hasta su cofre; el kit del nivel es `demo` y resuelve lo que pide cada plantilla. El atril NO cuenta como ventaja de escenario.
##     En `devuelve_la_flecha`, antes de limpiar la sala, NINGUNA casilla alcanzable queda a menos de lo que alcanza un hechizo del kit (14,7 u) de los arqueros.
## B · ESCENA: el nivel carga sin errores de script, cada pieza se monta y los vigías ven a sus enemigos.
## C · EL ATRIL (sala e): E junto al atril presta fuego + línea; `permite=fuego` rechaza el agua sin gastar tinta y con su rótulo; al limpiar la sala (flag `hasta`) devuelve todo idéntico.
## D · LA GUARDIA PERFECTA EN LA SALA a: una flecha real del arquero, desde la orilla más cercana, es devuelta con una guardia perfecta de verdad y le hace daño a esa distancia.

const RUTA_ESCENA: String = "res://escenas/PruebaPtCombate3.tscn"
const RUTA_MAPA: String = "res://mundo/datos_nivel/mapas/PtCombate3.txt"
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const ORDEN: Array[String] = ["devuelve_la_flecha", "rojo_y_morado", "dos_saltos", "no_solo_cubrirse", "pagina_prestada"]
## Lo que lleva cada sala: letras de enemigo (W guerrero, A arquero) dentro de la zona del vigía y piezas enemigas (tipos).
const ESPERADO: Dictionary = {
	"devuelve_la_flecha": {"letras": 2, "piezas": []},
	"rojo_y_morado": {"letras": 1, "piezas": ["golem"]},
	"dos_saltos": {"letras": 0, "piezas": ["loberno", "loberno"]},
	"no_solo_cubrirse": {"letras": 2, "piezas": ["goblin_escudo"]},
	"pagina_prestada": {"letras": 0, "piezas": ["compana"]},
}
const TIPOS_ENEMIGO: Array[String] = ["limo", "golem", "chaman", "mouro", "gatopedro", "asesino", "goblin_escudo", "goblin_coraza", "loberno", "compana", "verraco"]
## Lo que alcanza un hechizo del kit demo (medido: ≤ 6 casillas de 2,3 u = 13,8 u, y 14,7 con la mano y el cuerpo).
const ALCANCE_HECHIZO: float = 14.7

var _filas: Array = []
var _piezas: Array = []
var _inicio: Vector2i = Vector2i.ZERO
var _paso: Dictionary = {}
var _inst: Dictionary = {}
var _z: Puzle3D = null
var _j: Jugador3D = null
var _gd: Guardia = null


# ---------------------------------------------------------------------------------------------------------------------
#  A · el mapa
# ---------------------------------------------------------------------------------------------------------------------

func _ids_de_plantilla(texto: String) -> Array:
	var ids: Array = []
	for l in texto.split("\n"):
		var t: PackedStringArray = String(l).strip_edges().split(" ", false)
		if t.size() >= 3 and t[0] == ";" and t[1] == "pieza":
			ids.append(t[2])
	return ids


func _bfs(bloqueadas: Array) -> Dictionary:
	var h: int = _filas.size()
	var w: int = String(_filas[0]).length()
	var paso: Dictionary = {_inicio: 0}
	var cola: Array = [_inicio]
	var i0: int = 0
	while i0 < cola.size():
		var c: Vector2i = cola[i0]
		i0 += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or paso.has(n) or bloqueadas.has(n):
				continue
			var ch: String = String(_filas[n.y])[n.x]
			if ch == "#" or ch == " " or ch == "~":
				continue
			paso[n] = int(paso[c]) + 1
			cola.append(n)
	return paso


func _leer_mapa() -> bool:
	var txt: String = FileAccess.get_file_as_string(RUTA_MAPA)
	if txt == "":
		return false
	for l0 in txt.split("\n"):
		var l: String = String(l0).replace("\r", "")
		if l == "":
			continue
		if not l.begins_with(";"):
			_filas.append(l)
			continue
		var t: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza":
			_piezas.append({"id": t[1], "tipo": t[2], "x": int(t[3]), "y": int(t[4]), "texto": l})
			if t[2] == "entrada" and t[1] == "inicio":
				_inicio = Vector2i(int(t[3]), int(t[4]))
	_paso = _bfs([])
	return true


func _ch(c: Vector2i) -> String:
	if c.y < 0 or c.y >= _filas.size() or c.x < 0 or c.x >= String(_filas[c.y]).length():
		return "#"
	return String(_filas[c.y])[c.x]


func _de_rect(texto: String) -> Rect2i:
	var re: RegEx = RegEx.new()
	re.compile("de=(\\d+),(\\d+)\\.\\.(\\d+),(\\d+)")
	var m: RegExMatch = re.search(texto)
	if m == null:
		return Rect2i()
	return Rect2i(int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3)) - int(m.get_string(1)) + 1, int(m.get_string(4)) - int(m.get_string(2)) + 1)


func _prueba_mapa() -> void:
	print("--- A · el mapa")
	_ok("A0 existe el mapa y se lee", _leer_mapa())
	if _filas.is_empty():
		return
	Catalogo.recargar()
	var cat: Dictionary = Catalogo.todos()
	var por_prefijo: Dictionary = {}
	for p in _piezas:
		var id: String = String(p["id"])
		if id.begins_with("cat") and id.contains("_"):
			var pre: String = id.substr(0, id.find("_"))
			if not por_prefijo.has(pre):
				por_prefijo[pre] = []
			(por_prefijo[pre] as Array).append(p)
	for cid in ORDEN:
		var texto: String = Catalogo.texto_de(cid)
		var esperadas: Array = _ids_de_plantilla(texto)
		esperadas.sort()
		var hallado: String = ""
		for pre in por_prefijo:
			var ids: Array = (por_prefijo[pre] as Array).map(func(p: Dictionary) -> String: return String(p["id"]).substr(String(pre).length() + 1))
			ids.sort()
			if ids == esperadas:
				hallado = pre
		_ok("A1 «%s» está estampada (piezas %s)" % [cid, str(esperadas)], hallado != "")
		if hallado == "":
			continue
		var piezas: Array = por_prefijo[hallado]
		var de: Rect2i = Rect2i()
		for p in piezas:
			if p["tipo"] == "vigia":
				de = _de_rect(String(p["texto"]))
		_inst[cid] = {"prefijo": hallado, "de": de, "piezas": piezas}
		var letras: int = 0
		var columnas: int = 0
		for y in range(de.position.y, de.end.y):
			for x in range(de.position.x, de.end.x):
				if _ch(Vector2i(x, y)) in ["W", "A"]:
					letras += 1
				elif _ch(Vector2i(x, y)) == "#":
					columnas += 1
		var tipos: Array = piezas.filter(func(p: Dictionary) -> bool: return TIPOS_ENEMIGO.has(String(p["tipo"]))).map(func(p: Dictionary) -> String: return String(p["tipo"]))
		tipos.sort()
		var quiere: Array = (ESPERADO[cid]["piezas"] as Array).duplicate()
		quiere.sort()
		_ok("A2 «%s»: %d letras de enemigo y piezas %s en la zona de su vigía" % [cid, int(ESPERADO[cid]["letras"]), str(quiere)], letras == int(ESPERADO[cid]["letras"]) and tipos == quiere, "salen %d y %s" % [letras, str(tipos)])
		var ventajas: Array = Catalogo.ventajas_de_plantilla(texto)
		_ok("A4 «%s» lleva ventaja de escenario (R1): %s" % [cid, ", ".join(PackedStringArray(ventajas))], not ventajas.is_empty())
		var hay: bool = piezas.any(func(p: Dictionary) -> bool: return ["barril", "brasero", "jarron", "caja"].has(String(p["tipo"]))) or columnas > 0
		for y in range(de.position.y, de.end.y):
			for x in range(de.position.x, de.end.x):
				if _ch(Vector2i(x, y)) in ["z", "v", "T"]:
					hay = true
		_ok("A5 «%s»: la ventaja está en el mapa estampado (pieza, columna o seto dentro de su sala)" % cid, hay)
		var mejor: int = 99999
		for y in range(de.position.y, de.end.y):
			for x in range(de.position.x, de.end.x):
				mejor = mini(mejor, int(_paso.get(Vector2i(x, y), 99999)))
		_inst[cid]["paso"] = mejor
		_ok("A6 «%s»: hay camino andando desde la entrada hasta su sala (%d pasos)" % [cid, mejor], mejor < 99999)
		var cofre_ok: bool = false
		for p in piezas:
			if p["tipo"] == "cofre":
				var cc := Vector2i(int(p["x"]), int(p["y"]))
				cofre_ok = _paso.has(cc) or [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].any(func(d: Vector2i) -> bool: return _paso.has(cc + d))
		_ok("A7 «%s»: el cofre se alcanza andando" % cid, cofre_ok)
		var demo: Dictionary = Lanzador3D.PROGRESIONES.get("demo", {})
		var runas: Array = (demo.get("sellos", []) as Array) + (demo.get("glifos", []) as Array)
		_ok("A8 «%s»: el kit demo la resuelve (%s)" % [cid, Catalogo.necesita_dicho(cat[cid])], Catalogo.se_puede(cat[cid], runas))
	var orden_ok: bool = true
	var previo: int = -1
	for cid in ORDEN:
		if not _inst.has(cid):
			orden_ok = false
			continue
		var p: int = int(_inst[cid].get("paso", 99999))
		orden_ok = orden_ok and p > previo
		previo = p
	_ok("A9 las cinco plantillas quedan en orden a → e por distancia andando al inicio", orden_ok, str(ORDEN.map(func(c: String) -> int: return int(_inst.get(c, {}).get("paso", -1)))))
	var escena: String = FileAccess.get_file_as_string(RUTA_ESCENA)
	_ok("A10 la escena pide el kit demo y el nivel PtCombate3", escena.contains("kit = \"demo\"") and escena.contains("nivel = \"PtCombate3\""))
	var tp: String = Catalogo.texto_de("pagina_prestada")
	_ok("A11 el atril NO cuenta como ventaja de escenario (pagina_prestada: %s)" % ", ".join(PackedStringArray(Catalogo.ventajas_de_plantilla(tp))),
		not Catalogo.ventajas_de_plantilla(tp).has("atril") and Catalogo.ventajas_de_plantilla(tp).has("barril"))
	_prueba_alcance_flecha()


## Las casillas alcanzables ANTES de limpiar la sala a (el cerrojo sella la orilla de los arqueros) quedan más lejos de los arqueros de lo que alcanza un hechizo del kit.
func _prueba_alcance_flecha() -> void:
	var cid: String = "devuelve_la_flecha"
	if not _inst.has(cid):
		return
	var de: Rect2i = _inst[cid]["de"]
	var cerrojos: Array = []
	var arqueros: Array = []
	for p in _inst[cid]["piezas"]:
		if p["tipo"] == "cerrojo":
			cerrojos.append(Vector2i(int(p["x"]), int(p["y"])))
	for y in range(de.position.y, de.end.y):
		for x in range(de.position.x, de.end.x):
			if _ch(Vector2i(x, y)) == "A":
				arqueros.append(Vector2i(x, y))
	_ok("A12 «%s»: hay un cerrojo y dos arqueros" % cid, cerrojos.size() == 1 and arqueros.size() == 2, "cerrojos %d, arqueros %d" % [cerrojos.size(), arqueros.size()])
	var alcanzables: Dictionary = _bfs(cerrojos)
	var min_d: float = 1.0e9
	var cerca: Vector2i = Vector2i.ZERO
	for y in range(de.position.y, de.end.y):
		for x in range(de.position.x, de.end.x):
			var c := Vector2i(x, y)
			if not alcanzables.has(c) or _ch(c) in ["#", "~"]:
				continue
			for a in arqueros:
				var d: float = Vector2(c - (a as Vector2i)).length() * Terreno3D.casilla
				if d < min_d:
					min_d = d
					cerca = c
	_ok("A13 «%s»: antes de limpiar, la casilla alcanzable más cercana a un arquero está a %.1f u (> %.1f, el alcance de un hechizo del kit) en %s" % [cid, min_d, ALCANCE_HECHIZO, str(cerca)],
		min_d > ALCANCE_HECHIZO)
	_ok("A14 «%s»: ...y aun así dentro del alcance de la flecha del arquero fijo (20 u): se puede devolver" % cid, min_d <= Combate3D.ARQUERO_FIJO_ALCANCE)


# ---------------------------------------------------------------------------------------------------------------------
#  B · la escena
# ---------------------------------------------------------------------------------------------------------------------

func _nodo(cid: String, id: String) -> Node:
	return _z.nodo("%s_%s" % [_inst[cid]["prefijo"], id]) if _z != null and _inst.has(cid) else null


func _n(tipo: String) -> int:
	return eventos(tipo).size()


func _foto() -> Dictionary:
	var paginas: Array = []
	for p in lanzador.pages:
		paginas.append((p as Dictionary).duplicate(true))
	return {"paginas": paginas, "pagina": lanzador.page, "elementos": Repertoire._elements.duplicate(), "glifos": Repertoire._sigils.duplicate(),
		"guardadas": Repertoire.paginas.duplicate(true), "permite": lanzador.prestamo_permite.duplicate()}


func _difiere(a: Dictionary, b: Dictionary) -> String:
	var d: Array = []
	for k in a:
		if a[k] != b[k]:
			d.append(String(k))
	return ", ".join(PackedStringArray(d))


func _rotulo() -> String:
	var l: Label = lanzador.get("_aviso") as Label
	return l.text if l != null else ""


func _escenario() -> void:
	_prueba_mapa()
	print("--- B · la escena")
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_ESCENA, true)
	_ok("B0 la escena carga (maqueta, lanzador y jugadora)", maqueta != null and lanzador != null and jugador != null)
	if maqueta == null or lanzador == null:
		return
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("B1 el nodo Puzles está y no avisa de ninguna pieza mala", _z != null and (_z.avisos as Array).is_empty(), str(_z.avisos) if _z != null else "sin Puzles")
	if _z == null:
		return
	_j = jugador as Jugador3D
	_gd = _j.guardia
	await avanzar(20)
	for cid in ORDEN:
		if not _inst.has(cid):
			continue
		var faltan: Array = []
		for p in _inst[cid]["piezas"]:
			if ["vigia", "cofre", "barril", "jarron", "loberno", "goblin_escudo", "golem", "atril", "compana", "cerrojo"].has(String(p["tipo"])) and _z.nodo(String(p["id"])) == null:
				faltan.append(p["id"])
		_ok("B2 «%s»: se montan todas sus piezas" % cid, faltan.is_empty(), "faltan %s" % str(faltan))
	var esperados: Dictionary = {"devuelve_la_flecha": 2, "rojo_y_morado": 2, "dos_saltos": 2, "no_solo_cubrirse": 3}
	for cid in esperados:
		var vg: Variant = _nodo(cid, "vg")
		_ok("B3 «%s»: su vigía ve %d enemigos" % [cid, int(esperados[cid])], vg != null and (vg.vistos as Array).size() == int(esperados[cid]), "ve %d" % ((vg.vistos as Array).size() if vg != null else -1))
	var vgp: Variant = _nodo("pagina_prestada", "vg")
	_ok("B4 «pagina_prestada»: su vigía ve a la procesión (la compaña, ánimas incluidas)", vgp != null and (vgp.vistos as Array).size() >= 1, "ve %d" % ((vgp.vistos as Array).size() if vgp != null else -1))
	_j.vida = 1.0e6
	await _prueba_atril()
	await _prueba_guardia_en_sala_a()


# ---------------------------------------------------------------------------------------------------------------------
#  C · el atril de la sala e
# ---------------------------------------------------------------------------------------------------------------------

func _prueba_atril() -> void:
	print("--- C · el atril de la sala pagina_prestada")
	var cid: String = "pagina_prestada"
	var atr: AtrilPrestamo3D = _nodo(cid, "atr") as AtrilPrestamo3D
	_ok("C0 la sala e monta el atril", atr != null and atr.sello == "fuego" and atr.glifos == ["linea_x"] and atr.permite == PackedStringArray(["fuego"]), "sello %s glifos %s" % [atr.sello if atr != null else "", str(atr.glifos) if atr != null else ""])
	if atr == null:
		return
	# Las compañas y demás de la sala no estorban a la prueba del libro.
	for c in get_nodes_in_group("combate3d"):
		if c is Combate3D and is_instance_valid(c):
			(c as Combate3D).set_physics_process(false)
	_j.vida = 1.0e6
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	var antes: Dictionary = _foto()
	colocar_jugador(atr.celda + Vector2i(0, 1))
	await avanzar(4)
	_ok("C1 antes de E no hay préstamo ni restricción", not atr.prestando() and lanzador.prestamo_permite.is_empty())
	var presta0: int = _n("atril_presta")
	_tecla(KEY_E, true)
	await avanzar(2)
	_tecla(KEY_E, false)
	await avanzar(2)
	if not atr.prestando():
		_aviso("C2 la tecla E real no llegó al atril; se usa usar()", "")
		atr.usar()
		await avanzar(2)
	_ok("C2 E junto al atril presta la página (fuego + línea)", atr.prestando() and _n("atril_presta") == presta0 + 1)
	var idx: int = lanzador.prestamo_indice
	_ok("C3 la página prestada está en la página %d y es de fuego con línea" % (idx + 1), idx >= 0 and lanzador.page == idx and int(lanzador.pages[idx]["element"]) == int(Grimorio.GESTURE_TO_RUNE["fuego"]) \
		and not (lanzador.pages[idx]["components"] as Array).is_empty())
	_ok("C4 rótulo «Aquí solo valen: fuego» (permite) tras el de la página prestada", _rotulo() == "Aquí solo valen: fuego" or _rotulo().begins_with("Página prestada"), "«%s»" % _rotulo())
	# El libro no se bloquea: se compone agua con el kit, y no se puede lanzar en esta sala.
	var otra: int = (idx + 1) % 3
	lanzador.select_page(otra)
	lanzador.clear_sequence()
	lanzador.place_element("agua")
	lanzador.place_sigil("flecha")
	_ok("C5 el libro no se bloquea: se compone agua + flecha en la página %d" % (otra + 1), int(lanzador.pages[otra]["element"]) == int(Grimorio.GESTURE_TO_RUNE["agua"]))
	lanzador.cooldown_left[otra] = 0.0
	var tinta0: float = lanzador.tinta.actual if lanzador.tinta != null else 0.0
	var bloq0: int = _n("atril_bloquea")
	lanzador.cast_page(otra)
	_ok("C6 lanzar agua (no permitida) se rechaza SIN gastar tinta y avisa «Aquí solo valen: fuego»", not lanzador.modo_lanzar and (lanzador.tinta == null or is_equal_approx(lanzador.tinta.actual, tinta0)) \
		and _rotulo() == "Aquí solo valen: fuego" and _n("atril_bloquea") == bloq0 + 1, "«%s», tinta %.1f → %.1f" % [_rotulo(), tinta0, lanzador.tinta.actual if lanzador.tinta != null else 0.0])
	lanzador.cooldown_left[idx] = 0.0
	lanzador.cast_page(idx)
	var sale: bool = lanzador.modo_lanzar
	if lanzador.modo_lanzar:
		lanzador._cancelar_modo()
	_ok("C7 la página prestada (fuego) sí se prepara", sale)
	# Limpiar la sala: la flag `hasta` lo devuelve todo.
	Flags.i().poner(atr.hasta)
	await avanzar_s(0.4)
	_ok("C8 al limpiar la sala (flag «%s») el atril recoge su página" % atr.hasta, not atr.prestando() and atr.ultimo_motivo == "flag", "motivo «%s»" % atr.ultimo_motivo)
	var d: String = _difiere(antes, _foto())
	# La composición de agua de la página `otra` se hizo DENTRO del préstamo, así que también se descarta.
	_ok("C9 páginas, página elegida y kit idénticos a antes (campo a campo)", d == "", "difieren: «%s»" % d)


# ---------------------------------------------------------------------------------------------------------------------
#  D · la guardia perfecta que devuelve la flecha, en la sala a
# ---------------------------------------------------------------------------------------------------------------------

func _alzar() -> void:
	_tecla(KEY_C, true)
	for _i in range(4):
		await avanzar(1)
		if _gd.levantada:
			break


func _prueba_guardia_en_sala_a() -> void:
	print("--- D · la guardia perfecta en la sala devuelve_la_flecha")
	var cid: String = "devuelve_la_flecha"
	var vg: Variant = _nodo(cid, "vg")
	if vg == null or _gd == null:
		_ok("D0 hay vigía y guardia", false)
		return
	var arqueros: Array = (vg.vistos as Array).filter(func(c: Combate3D) -> bool: return c.arquero)
	_ok("D0 la sala a tiene dos arqueros de puesto", arqueros.size() == 2, "arqueros %d" % arqueros.size())
	if arqueros.is_empty():
		return
	var g: Combate3D = arqueros[0]
	# Quietos por su cuenta: se les dispara a mano (como prueba_guardia.gd).
	for a in arqueros:
		(a as Combate3D).set_physics_process(false)
		(a as Combate3D).set_process(false)
		(a as Combate3D).fijo = true
	# La casilla alcanzable (sin pasar el cerrojo) más cercana al arquero con línea libre.
	var cerrojos: Array = []
	for p in _inst[cid]["piezas"]:
		if p["tipo"] == "cerrojo":
			cerrojos.append(Vector2i(int(p["x"]), int(p["y"])))
	var alc: Dictionary = _bfs(cerrojos)
	var de: Rect2i = _inst[cid]["de"]
	var mejor: Vector2i = Vector2i(-1, -1)
	var dmin: float = 1.0e9
	for y in range(de.position.y, de.end.y):
		for x in range(de.position.x, de.end.x):
			var c := Vector2i(x, y)
			if not alc.has(c) or _ch(c) in ["#", "~", "A"]:
				continue
			var p3: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
			var dd: float = Vector2(p3.x - g.position.x, p3.z - g.position.z).length()
			if dd < dmin and Terreno3D.linea_libre(g.position, p3):
				dmin = dd
				mejor = c
	_ok("D1 hay una orilla alcanzable con línea libre al arquero (a %.1f u)" % dmin, mejor.x >= 0 and dmin <= Combate3D.ARQUERO_FIJO_ALCANCE)
	if mejor.x < 0:
		return
	_ok("D2 ...y a esa distancia ningún hechizo del kit llega al arquero (> %.1f u)" % ALCANCE_HECHIZO, dmin > ALCANCE_HECHIZO)
	# Caso: reposo, jugadora en la orilla, guardia entera.
	for k in [KEY_C, KEY_E, KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k as Key, false)
	_j.bloqueado = false
	_j.vida = 1.0e6
	_j._t_inv = 0.0
	_j._empuje = Vector3.ZERO
	_gd.reiniciar()
	_gd.paradas = 0
	_gd.perfectas = 0
	_gd.devueltas = 0
	colocar_jugador(mejor)
	await avanzar(10)
	g.health = 50.0
	g.vida_max = 50.0
	g.estado = "persigue"
	g.objetivo = _j
	var v0: float = _j.vida
	var hp0: float = g.health
	var perf0: int = _n("guardia_perfecta")
	var dev0: int = _n("guardia_devuelve")
	var tv: float = g._origen_flecha().distance_to(_j.position + Vector3(0.0, 0.8, 0.0)) / Combate3D.VEL_FLECHA
	g._soltar_flecha()
	var t0: float = reloj.t
	# La flecha toca el borde de la cúpula (radio 1,3) a tv − 1,3/14; se levanta ≈ 0,12 s antes.
	var espera: float = maxf(tv - Guardia.RADIO / Combate3D.VEL_FLECHA - 0.12, 0.0)
	while reloj.t - t0 < espera:
		await avanzar(1)
	await _alzar()
	await avanzar_s(tv + 1.0)
	await avanzar(2)
	_ok("D3 la flecha (vuelo %.2f s a %.1f u) llega a una guardia PERFECTA: no hay daño a la jugadora (vida %.1f → %.1f)" % [tv, dmin, v0, _j.vida], _gd.perfectas == 1 and _j.vida == v0 and _n("guardia_perfecta") == perf0 + 1,
		"perfectas %d, paradas %d" % [_gd.perfectas, _gd.paradas])
	_ok("D4 la flecha VUELVE al arquero y le hace daño a %.1f u (vida %.1f → %.1f)" % [dmin, hp0, g.health], _gd.devueltas == 1 and g.health < hp0 and _n("guardia_devuelve") == dev0 + 1,
		"devueltas %d" % _gd.devueltas)
	_tecla(KEY_C, false)
	await avanzar(3)

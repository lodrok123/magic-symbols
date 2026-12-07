extends "res://herramientas/escenario_base.gd"
## PtCombate4 (6/12/2026): el nivel de playtest de los tres encuentros de JARRONES CARGADOS (a → c), con el kit `demo` (fuego, agua y tierra).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ptcombate4.gd
## A · MAPA (texto): las tres plantillas están estampadas en orden de cercanía ANDANDO al inicio, con sus enemigos, sus jarrones con su contenido (`contenido=`), su ventaja de escenario (R1),
##     camino hasta su sala y su cofre; el kit demo las resuelve; el jarrón suelto que puso el generador no lleva contenido.
## B · ESCENA: el nivel carga sin errores de script, cada pieza se monta, los jarrones traen su contenido y su marca, no sueltan botín, y los vigías ven a sus enemigos.
## C · FUNCIONAL EN EL NIVEL REAL: un jarrón de resina lanzado a un guerrero de la sala a (daño + aturdimiento + evento); el jarrón de agua lanzado a la costra de brasa REAL de la sala b la rompe;
##     el humo y la baba de la sala c ciegan y pegan al guerrero.
## D · EL ATRIL (sala b): `permite=fuego,tierra` restringe el libro al entrar en la sala; el agua se rechaza sin gastar tinta y con su rótulo; al limpiar la sala lo devuelve todo.

const RUTA_ESCENA: String = "res://escenas/PruebaPtCombate4.tscn"
const RUTA_MAPA: String = "res://mundo/datos_nivel/mapas/PtCombate4.txt"
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const ORDEN: Array[String] = ["jarra_de_resina", "agua_en_tinajas", "humo_y_baba"]
## Lo que lleva cada sala: letras de enemigo (W guerrero, A arquero) dentro de la zona del vigía y piezas enemigas (tipos).
const ESPERADO: Dictionary = {
	"jarra_de_resina": {"letras": 3, "piezas": []},
	"agua_en_tinajas": {"letras": 1, "piezas": ["goblin_coraza"]},
	"humo_y_baba": {"letras": 3, "piezas": []},
}
## Los contenidos de los jarrones de cada sala (ordenados).
const CONTENIDOS: Dictionary = {
	"jarra_de_resina": ["resina", "resina"],
	"agua_en_tinajas": ["agua", "agua", "agua"],
	"humo_y_baba": ["baba", "humo"],
}
const VISTOS: Dictionary = {"jarra_de_resina": 3, "agua_en_tinajas": 2, "humo_y_baba": 3}
const TIPOS_ENEMIGO: Array[String] = ["limo", "golem", "chaman", "mouro", "gatopedro", "asesino", "goblin_escudo", "goblin_coraza", "loberno", "compana", "verraco"]

var _filas: Array = []
var _piezas: Array = []
var _inicio: Vector2i = Vector2i.ZERO
var _paso: Dictionary = {}
var _inst: Dictionary = {}
var _z: Puzle3D = null
var _j: Jugador3D = null
var _creados: Array = []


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


func _contenido_de(texto: String) -> String:
	var re: RegEx = RegEx.new()
	re.compile("contenido=(\\w+)")
	var m: RegExMatch = re.search(texto)
	return m.get_string(1) if m != null else ""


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
			var cs: Array = (por_prefijo[pre] as Array).filter(func(p: Dictionary) -> bool: return p["tipo"] == "jarron").map(func(p: Dictionary) -> String: return _contenido_de(String(p["texto"])))
			cs.sort()
			var qc: Array = (CONTENIDOS[cid] as Array).duplicate()
			qc.sort()
			if ids == esperadas and cs == qc:        # las salas a y c comparten ids: se distinguen por el contenido de sus jarrones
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
		var conts: Array = piezas.filter(func(p: Dictionary) -> bool: return p["tipo"] == "jarron").map(func(p: Dictionary) -> String: return _contenido_de(String(p["texto"])))
		conts.sort()
		var quiere_c: Array = (CONTENIDOS[cid] as Array).duplicate()
		quiere_c.sort()
		_ok("A3 «%s»: sus jarrones llevan %s" % [cid, str(quiere_c)], conts == quiere_c, "salen %s" % str(conts))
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
	_ok("A9 las tres plantillas quedan en orden a → c por distancia andando al inicio", orden_ok, str(ORDEN.map(func(c: String) -> int: return int(_inst.get(c, {}).get("paso", -1)))))
	var escena: String = FileAccess.get_file_as_string(RUTA_ESCENA)
	_ok("A10 la escena pide el kit demo y el nivel PtCombate4", escena.contains("kit = \"demo\"") and escena.contains("nivel = \"PtCombate4\""))
	var sueltos: Array = _piezas.filter(func(p: Dictionary) -> bool: return p["tipo"] == "jarron" and not String(p["id"]).begins_with("cat"))
	_ok("A11 los jarrones que no son de una plantilla (relleno del generador) no llevan contenido", sueltos.all(func(p: Dictionary) -> bool: return _contenido_de(String(p["texto"])) == ""), "%d sueltos" % sueltos.size())
	var sin_botin: bool = true
	for cid in ORDEN:
		for p in Catalogo.texto_de(cid).split("\n"):
			if String(p).contains(" jarron ") and String(p).contains("botin="):
				sin_botin = false
	_ok("A12 ninguna plantilla pide botín en sus jarrones cargados", sin_botin)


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
	await avanzar(20)
	for cid in ORDEN:
		if not _inst.has(cid):
			continue
		var faltan: Array = []
		for p in _inst[cid]["piezas"]:
			if ["vigia", "cofre", "jarron", "goblin_coraza", "atril"].has(String(p["tipo"])) and _z.nodo(String(p["id"])) == null:
				faltan.append(p["id"])
		_ok("B2 «%s»: se montan todas sus piezas" % cid, faltan.is_empty(), "faltan %s" % str(faltan))
		var vg: Variant = _nodo(cid, "vg")
		_ok("B3 «%s»: su vigía ve %d enemigos" % [cid, int(VISTOS[cid])], vg != null and (vg.vistos as Array).size() == int(VISTOS[cid]), "ve %d" % ((vg.vistos as Array).size() if vg != null else -1))
		var raros: Array = []
		for p in _inst[cid]["piezas"]:
			if p["tipo"] != "jarron":
				continue
			var r: Rompible3D = _z.nodo(String(p["id"])) as Rompible3D
			var quiere: String = _contenido_de(String(p["texto"]))
			if r == null or r.contenido != quiere or r.botin != "nada" or r.get_node_or_null("marca_contenido") == null:
				raros.append(String(p["id"]))
		_ok("B4 «%s»: cada jarrón trae su contenido, su marca y ningún botín" % cid, raros.is_empty(), "mal: %s" % str(raros))
	_j.vida = 1.0e6
	await _prueba_funcional()
	await _prueba_atril()


# ---------------------------------------------------------------------------------------------------------------------
#  C · lo funcional en el nivel real
# ---------------------------------------------------------------------------------------------------------------------

## Tira el jarrón real `r` contra `punto` como si lo hubiera lanzado la jugadora (el mismo camino que `CargarObjeto3D._volar`).
func _tirar(r: Rompible3D, punto: Vector3) -> void:
	r.al_coger()
	_j.carga._aterrizar({"objeto": r, "tipo": "jarron", "datos": CargarObjeto3D.COGIBLES["jarron"], "dir": Vector3.RIGHT, "origen": punto - Vector3(3.0, 0.0, 0.0)}, punto)


func _un_guerrero(cid: String) -> Combate3D:
	var vg: Variant = _nodo(cid, "vg")
	if vg == null:
		return null
	for e in (vg.vistos as Array):
		if e is Combate3D and not (e as Combate3D).arquero and not (e as Combate3D).muerto:
			return e as Combate3D
	return null


func _prueba_funcional() -> void:
	print("--- C · los jarrones cargados en el nivel real")
	# --- sala a: resina lanzada a un guerrero ---
	var ga: Combate3D = _un_guerrero("jarra_de_resina")
	var ra: Rompible3D = _nodo("jarra_de_resina", "ja1") as Rompible3D
	_ok("C0 hay un guerrero en la sala a y su jarrón de resina", ga != null and ra != null and ra.contenido == "resina")
	if ga != null and ra != null:
		ga.health = 200.0
		ga.vida_max = 200.0
		var h0: float = ga.health
		var n0: int = eventos("jarron_cargado").size()
		_tirar(ra, ga.global_position)
		await avanzar(3)
		var ev: Array = eventos("jarron_cargado")
		_ok("C1 la resina lanzada rompe el jarrón y suelta su contenido UNA vez (evento «jarron_cargado», causa lanzado)", ra.roto_ya and ra.efecto_aplicado == 1 and ev.size() == n0 + 1 \
			and String((ev[ev.size() - 1] as Dictionary).get("contenido", "")) == "resina" and String((ev[ev.size() - 1] as Dictionary).get("causa", "")) == "lanzado")
		_ok("C2 el guerrero recibe el fuego de la resina y el golpe (vida %.0f → %.0f)" % [h0, ga.health], ga.health < h0 - 9.0)
		_ok("C3 y queda aturdido (stun %.2f s)" % ga.stun_timer, ga.stun_timer > 0.3 and ga.stun_timer <= CargarObjeto3D.ATURDE_LANZADO + 0.001)
		_ok("C4 sin botín (el jarrón de la plantilla no suelta nada)", ra.soltado.is_empty())
	# --- sala b: el agua de un jarrón rompe la costra de brasa real ---
	var k1: Combate3D = _nodo("agua_en_tinajas", "k1") as Combate3D
	var rb: Rompible3D = _nodo("agua_en_tinajas", "ja3") as Rompible3D
	_ok("C5 el goblin de coraza de la sala b lleva la costra de brasa entera", k1 != null and k1.coraza != null and k1.coraza.estado == "entera", "coraza %s" % (k1.coraza.estado if k1 != null and k1.coraza != null else "-"))
	if k1 != null and k1.coraza != null and rb != null:
		_tirar(rb, k1.global_position)
		await avanzar(6)
		_ok("C6 el agua de un jarrón lanzado rompe de verdad la costra de brasa (%s)" % k1.coraza.estado, k1.coraza.estado == "rota")
	# --- sala c: humo y baba ---
	var gc: Combate3D = _un_guerrero("humo_y_baba")
	var rh: Rompible3D = _nodo("humo_y_baba", "ja1") as Rompible3D
	var rba: Rompible3D = _nodo("humo_y_baba", "ja2") as Rompible3D
	_ok("C7 hay un guerrero en la sala c y sus jarrones de humo y de baba", gc != null and rh != null and rba != null and rh.contenido == "humo" and rba.contenido == "baba")
	if gc != null and rh != null and rba != null:
		_tirar(rh, gc.global_position)
		await avanzar(3)
		_ok("C8 el humo lanzado al guerrero le hace perder de vista a la jugadora (cegado %.2f s)" % gc.cegado, rh.efecto_aplicado == 1 and gc.cegado > 2.0)
		var cel: Vector2i = Terreno3D.celda_de(gc.global_position)
		_tirar(rba, gc.global_position)
		await avanzar(3)
		var pegajosas: int = 0
		for dd in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if Terreno3D.estados != null and Terreno3D.estados.tiene(cel + (dd as Vector2i), EstadosSuelo3D.PEGAJOSA):
				pegajosas += 1
		_ok("C9 la baba deja pegajosa la casilla del guerrero y sus vecinas libres (%d casillas)" % pegajosas, rba.efecto_aplicado == 1 and pegajosas >= 3 and pegajosas == int(rba.efecto_ultimo.get("casillas", -1)))


# ---------------------------------------------------------------------------------------------------------------------
#  D · el atril de la sala b
# ---------------------------------------------------------------------------------------------------------------------

func _prueba_atril() -> void:
	print("--- D · el atril de la sala agua_en_tinajas")
	var cid: String = "agua_en_tinajas"
	var atr: AtrilPrestamo3D = _nodo(cid, "atr") as AtrilPrestamo3D
	_ok("D0 la sala b monta el atril con permite = fuego, tierra", atr != null and atr.permite == PackedStringArray(["fuego", "tierra"]), "permite %s" % str(atr.permite if atr != null else "-"))
	if atr == null:
		return
	for c in get_nodes_in_group("combate3d"):
		if c is Combate3D and is_instance_valid(c):
			(c as Combate3D).set_physics_process(false)
	_j.vida = 1.0e6
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	var antes: Dictionary = _foto()
	var de: Rect2i = _inst[cid]["de"]
	colocar_jugador(Vector2i(de.position.x + 2, de.end.y - 2))
	await avanzar(10)
	_ok("D1 al entrar en la sala el atril restringe el libro a fuego y tierra", atr.prestando() and ",".join(PackedStringArray(lanzador.prestamo_permite)) == "fuego,tierra", "permite %s" % str(lanzador.prestamo_permite))
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("agua")
	lanzador.place_sigil("flecha")
	lanzador.cooldown_left[0] = 0.0
	var tinta0: float = lanzador.tinta.actual if lanzador.tinta != null else 0.0
	var bloq0: int = _n("atril_bloquea")
	lanzador.cast_page(0)
	_ok("D2 lanzar agua con el libro se rechaza SIN gastar tinta y con el rótulo «Aquí solo valen: fuego, tierra»", not lanzador.modo_lanzar and (lanzador.tinta == null or is_equal_approx(lanzador.tinta.actual, tinta0)) \
		and _rotulo() == "Aquí solo valen: fuego, tierra" and _n("atril_bloquea") == bloq0 + 1, "«%s» · bloqueos %d → %d" % [_rotulo(), bloq0, _n("atril_bloquea")])
	Flags.i().poner(atr.hasta)
	await avanzar_s(0.4)
	_ok("D3 al limpiar la sala (flag «%s») el atril lo devuelve" % atr.hasta, not atr.prestando() and lanzador.prestamo_permite.is_empty(), "motivo «%s»" % atr.ultimo_motivo)
	var d: String = _difiere(antes, _foto())
	_ok("D4 páginas, página elegida y kit idénticos a antes (campo a campo)", d == "", "difieren: «%s»" % d)

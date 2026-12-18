extends SceneTree
## Prueba de la FASE 2 del generador de mapas (3/12/2026, docs/ANALISIS_GENERADOR_2026-12-02.md, «el recorrido lo dibuja Pablo»), sin ventana y sin escribir
## nada en el repo (solo genera texto; no carga escenas):
##   godot --headless --path . --script res://herramientas/prueba_generador_recorrido.gd
## A · Varias recetas (lineal, con rama, con bucle, con lugar, con llave y barrera) × varias semillas: cada nodo tiene su sala con el id de su posición; cada
##     unión existe como puerta o pasillo; el mapa pasa `Exportador.validar`; jugándolo con un relleno por inundación que abre cada cierre cuando se llega a lo
##     que lo abre, se acaba todo abierto y nada queda detrás de su propia llave; `dependencias()` y `orden_recorrido()` cuadran con eso.
## B · Cambiar la semilla cambia la disposición pero no el grafo ni la plantilla de los nodos fijados.
## C · Recetas mal hechas: el error esperado, sin reventar.
## D · El lugar `desde_mapa`: casilla a casilla igual al mapa de origen desplazado, su anillo de pared (salvo las puertas) y cada línea trasladada dentro de su marco.
## E · Plano congelado: lo mismo con `foto_plano()`, también tras pasar por el .txt del exportador.
## F · Sin receta nada cambia: un lugar en el catálogo no entra en el reparto automático; un lugar puesto a mano (sin receta) se estampa y no se repite.
## G · La sala del rostro (10/12, segundo lugar): en el catálogo, se recorta bien, y una receta inicio → lugar → tesoro, en cueva y en ruinas, da un mapa válido con la pieza `rostro`.
## H · La vena recta (10/12, la sala del haz): lo mismo con `lugar_sala_haz`, y la vena, el tintero y la fila de setos (`rebrota=` con `ventana=3`) llegan al mapa generado.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const SEMILLAS: Array[int] = [1, 2, 3, 7, 11]
const BASE: Dictionary = {"algoritmo": "recorrido", "ancho": 0, "alto": 0, "estilo": "ruinas", "luz": "ruinas", "kit": "demo", "nombre": "PruebaRecorrido",
	"puzles": 0, "enemigos": 1.0, "solo_aceptados": true}

var _fallos: int = 0
var _hechas: int = 0


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	var recetas: Dictionary = _recetas()
	for nombre in recetas:
		for s in SEMILLAS:
			_receta_buena(String(nombre), recetas[nombre], s)
		_semilla_no_cambia_grafo(String(nombre), recetas[nombre])
		_plano_congelado(String(nombre), recetas[nombre])
	_recetas_malas()
	_lugar_trasladado()
	_sin_receta()
	_lugar_sala_cara()
	_lugar_sala_haz()
	_formato_archivo()
	print("%d comprobaciones en %d ms" % [_hechas, Time.get_ticks_msec() - t0])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _ok(cond: bool, que: String) -> void:
	_hechas += 1
	if cond:
		print("OK " + que)
	else:
		_fallos += 1
		print("FALLO " + que)


func _recetas() -> Dictionary:
	return {
		"lineal": {"nodos": [{"id": "inicio", "tipo": "inicio"}, {"id": "a", "tipo": "libre"}, {"id": "pz", "tipo": "puzle", "plantilla": "braseros_premio"},
			{"id": "pelea", "tipo": "combate"}, {"id": "tesoro", "tipo": "tesoro"}],
			"uniones": [{"de": "inicio", "a": "a"}, {"de": "a", "a": "pz"}, {"de": "pz", "a": "pelea", "cierre": "cerrojo"}, {"de": "pelea", "a": "tesoro"}]},
		"rama": {"nodos": [{"id": "inicio", "tipo": "inicio"}, {"id": "cruce", "tipo": "libre", "tam": [6, 6]}, {"id": "pasillo", "tipo": "pasillo"},
			{"id": "tesoro", "tipo": "tesoro"}, {"id": "fuera", "tipo": "salida", "a": "Bosque_02:desde_ruinas", "llegada": "desde_bosque"}],
			"uniones": [{"de": "inicio", "a": "cruce"}, {"de": "cruce", "a": "pasillo"}, {"de": "pasillo", "a": "fuera", "cierre": "precipicio"},
				{"de": "cruce", "a": "tesoro", "cierre": "llave"}]},
		"bucle": {"nodos": [{"id": "inicio", "tipo": "inicio", "tam": [5, 5]}, {"id": "a", "tipo": "libre", "tam": [5, 5]}, {"id": "b", "tipo": "libre", "tam": [5, 5]},
			{"id": "c", "tipo": "tesoro", "tam": [5, 5]}],
			"uniones": [{"de": "inicio", "a": "a"}, {"de": "a", "a": "b"}, {"de": "b", "a": "c"}, {"de": "c", "a": "inicio"}]},
		"lugar": {"nodos": [{"id": "inicio", "tipo": "inicio"}, {"id": "p", "tipo": "puzle", "filtro": {"necesita": "fuego", "tipo": "salida"}},
			{"id": "carcel", "tipo": "lugar", "plantilla": "lugar_carcel_sumicia"}, {"id": "t", "tipo": "tesoro"}],
			"uniones": [{"de": "inicio", "a": "p"}, {"de": "p", "a": "carcel", "cierre": "barrera"}, {"de": "carcel", "a": "t"}]},
		"llave_y_barrera": Exportador.leer_receta("prueba_carcel"),
	}


func _gen(par: Dictionary, plano: Dictionary = {}, puzles_mano: Dictionary = {}) -> Array:
	var g: RefCounted = Generador.new()
	var m: Dictionary = g.generar(par.duplicate(true), {}, {}, puzles_mano, {}, [], [], plano)
	return [g, m]


func _par(receta: Dictionary, semilla: int) -> Dictionary:
	var par: Dictionary = BASE.duplicate(true)
	par["receta"] = receta.duplicate(true)
	par["semilla"] = semilla
	return par


## A · Una receta buena con una semilla.
func _receta_buena(nombre: String, receta: Dictionary, semilla: int) -> void:
	var que: String = "%s s%d" % [nombre, semilla]
	if receta.is_empty():
		_ok(false, "%s: la receta no se ha podido leer" % que)
		return
	var r: Array = _gen(_par(receta, semilla))
	var g: RefCounted = r[0]
	var m: Dictionary = r[1]
	_ok((m["errores"] as PackedStringArray).is_empty(), "%s: sin errores %s" % [que, str(m["errores"])])
	var val: PackedStringArray = Exportador.validar(m)
	_ok(val.is_empty(), "%s: pasa Exportador.validar %s" % [que, str(val)])
	var an: Dictionary = Generador.analizar_receta(receta)
	var nodos: Array = an["nodos"]
	# Cada nodo, su sala con el id de su posición.
	var bien: bool = true
	for nd in nodos:
		var s: Dictionary = g._sala_por_id(int(nd["i"]))
		bien = bien and not s.is_empty() and String(s.get("nodo", "")) == String(nd["id"])
	_ok(bien, "%s: cada nodo tiene su sala con el id de su posición" % que)
	# Cada unión, puerta o pasillo que une de verdad sus dos salas.
	var unidas: bool = true
	for u in an["uniones"]:
		unidas = unidas and _union_existe(g, m, int(u["k"]), int(u["i_de"]), int(u["i_a"]))
	_ok(unidas, "%s: cada unión existe como puerta o pasillo entre sus dos salas" % que)
	# Plantillas fijadas en su nodo.
	var fijas: bool = true
	for nd in nodos:
		if ["puzle", "lugar"].has(String(nd["tipo"])) and String(nd["plantilla"]) != "":
			fijas = fijas and String((m["puzles"] as Dictionary).get(int(nd["i"]), "")) == String(nd["plantilla"])
	_ok(fijas, "%s: cada nodo con plantilla la lleva" % que)
	# Jugar con inundación: se abre cada cierre al llegar a lo que lo abre.
	var juego: Dictionary = _jugar(g, m)
	_ok(bool(juego["todo"]), "%s: jugando se abre todo (%s)" % [que, str(juego["cerradas"])])
	var orden_ok: bool = true
	for u in an["uniones"]:
		if not ["llave", "barrera"].has(String(u["cierre"])):
			continue
		var tarde: int = g._rec_tarde(u)
		var ra: int = int((juego["ronda"] as Dictionary).get(int(u["i_abre"]), 999))
		var rt: int = int((juego["ronda"] as Dictionary).get(tarde, 999))
		orden_ok = orden_ok and ra < rt
	_ok(orden_ok, "%s: nada queda detrás de su propia llave o barrera (lo que la abre se alcanza antes)" % que)
	# dependencias() y orden_recorrido()
	var dep: Dictionary = g.dependencias()
	var dep_ok: bool = (dep["nodos"] as Array).size() == nodos.size() and (dep["uniones"] as Array).size() == (an["uniones"] as Array).size()
	for d in dep["uniones"]:
		dep_ok = dep_ok and bool(d["ok"])
	for i in range((dep["nodos"] as Array).size()):
		dep_ok = dep_ok and int(dep["nodos"][i]["sala"]) == i
	_ok(dep_ok, "%s: dependencias() da todos los nodos con su sala y todas las uniones puestas y bien" % que)
	var orden: Array = g.orden_recorrido()
	var ord_ok: bool = orden.size() == nodos.size() and String(orden[0]) == String(nodos[int(an["inicio"])]["id"])
	for u in an["uniones"]:
		if ["llave", "barrera"].has(String(u["cierre"])):
			ord_ok = ord_ok and orden.find(String(u["abre"])) < orden.find(String(nodos[g._rec_tarde(u)]["id"]))
	_ok(ord_ok, "%s: orden_recorrido() empieza en el inicio y pone lo que abre antes de lo que queda detrás %s" % [que, str(orden)])


## ¿La unión k une de verdad las salas a y b? Con sus puertas (las que llevan `u` = k), por las salas que tocan (pasillos incluidos).
func _union_existe(g: RefCounted, m: Dictionary, k: int, a: int, b: int) -> bool:
	var pls: Array = []
	for pu in g.puertas:
		if int(pu.get("u", -1)) == k:
			pls.append(pu)
	if pls.is_empty():
		return false
	var filas: PackedStringArray = m["filas"]
	for pu in pls:
		var c: Vector2i = pu["c"]
		if filas[c.y][c.x] == "#":
			return false
		var s_pu: Array = pu["salas"]
		for sid in s_pu:
			var r: Rect2i = g._sala_por_id(int(sid))["rect"]
			var toca: bool = false
			for d in Generador.DIRS:
				toca = toca or r.has_point(c + d)
			if not toca:
				return false
	var visto: Dictionary = {a: true}
	var cambio: bool = true
	while cambio:
		cambio = false
		for pu in pls:
			var ss: Array = pu["salas"]
			if ss.size() == 2 and visto.has(int(ss[0])) != visto.has(int(ss[1])):
				visto[int(ss[0])] = true
				visto[int(ss[1])] = true
				cambio = true
	return visto.has(b)


## El mapa jugado en abstracto, SIN usar `_resoluble` del generador: lo que bloquea son las barreras (puertas y puentes) y la puerta con llave; el
## precipicio se cruza (el puente de tierra está en el kit). En cada ronda se inunda desde el inicio y se abre cada cierre cuyo activador (o cofre de la
## llave) se alcanza. {todo, cerradas, ronda: {sala: la ronda en que se pisa su suelo por primera vez}}.
func _jugar(g: RefCounted, m: Dictionary) -> Dictionary:
	var filas: PackedStringArray = m["filas"]
	var w: int = int(m["ancho"])
	var h: int = int(m["alto"])
	var cierres: Array = []
	for b in g._barreras:
		var act: Dictionary = g._activadores.get(String(b["act"]), {})
		cierres.append({"id": String(b["id"]), "celdas": b["celdas"], "abre": act.get("celdas", [])})
	if not (g._llave_barrera as Dictionary).is_empty():
		cierres.append({"id": "llave", "celdas": g._llave_barrera["celdas"], "abre": g._llave_barrera["act_celdas"]})
	var cruzables: Dictionary = {}
	for c in m["cruzables"]:
		cruzables[c] = true
	var abiertos: Dictionary = {}
	var ronda_sala: Dictionary = {}
	for ronda in range(cierres.size() + 2):
		var bloq: Dictionary = {}
		for ci in cierres:
			if not abiertos.has(ci["id"]):
				for c in ci["celdas"]:
					bloq[c] = true
		var visto: Dictionary = {m["inicio"]: true}
		var cola: Array = [m["inicio"]]
		var k: int = 0
		while k < cola.size():
			var c0: Vector2i = cola[k]
			k += 1
			for d in Generador.DIRS:
				var v: Vector2i = c0 + d
				if v.x < 0 or v.y < 0 or v.x >= w or v.y >= h or visto.has(v) or bloq.has(v):
					continue
				var ch: String = filas[v.y][v.x]
				if ch == "#" or (ch == "~" and not cruzables.has(v)):
					continue
				visto[v] = true
				cola.append(v)
		for s in g._vivas():
			if ronda_sala.has(int(s["id"])):
				continue
			for c in g._celdas_sala(s):
				if visto.has(c):
					ronda_sala[int(s["id"])] = ronda
					break
		var cambio: bool = false
		for ci in cierres:
			if abiertos.has(ci["id"]):
				continue
			var llega: bool = false
			for c in ci["abre"]:
				for d in [Vector2i.ZERO] + Array(Generador.DIRS):
					llega = llega or visto.has((c as Vector2i) + d)
			if llega:
				abiertos[ci["id"]] = true
				cambio = true
		if not cambio:
			break
	var cerradas: Array = []
	for ci in cierres:
		if not abiertos.has(ci["id"]):
			cerradas.append(ci["id"])
	return {"todo": cerradas.is_empty(), "cerradas": cerradas, "ronda": ronda_sala}


## B · Otra semilla: otra disposición, el mismo grafo y las mismas plantillas fijadas.
func _semilla_no_cambia_grafo(nombre: String, receta: Dictionary) -> void:
	if receta.is_empty():
		return
	var disp: Dictionary = {}
	var grafo: Dictionary = {}
	var fijas: Dictionary = {}
	for s in SEMILLAS:
		var r: Array = _gen(_par(receta, s))
		var g: RefCounted = r[0]
		var m: Dictionary = r[1]
		var rects: Array = []
		var n: int = (receta["nodos"] as Array).size()
		for i in range(n):
			rects.append(str(g._sala_por_id(i).get("rect", Rect2i())))
		disp[" ".join(PackedStringArray(rects))] = true
		var pares: Array = []
		for u in g.dependencias()["uniones"]:
			pares.append("%s-%s-%s-%s" % [u["de"], u["a"], u["cierre"], u["abre"]])
		grafo[" ".join(PackedStringArray(pares))] = true
		var pl: Array = []
		for nd in receta["nodos"]:
			if String(nd.get("plantilla", "")) != "":
				pl.append(String((m["puzles"] as Dictionary).get(int((receta["nodos"] as Array).find(nd)), "")))
		fijas[" ".join(PackedStringArray(pl))] = true
	_ok(disp.size() > 1, "%s: con %d semillas salen %d disposiciones distintas" % [nombre, SEMILLAS.size(), disp.size()])
	_ok(grafo.size() == 1, "%s: el grafo (uniones, cierres y quién abre) no cambia con la semilla" % nombre)
	_ok(fijas.size() == 1, "%s: la plantilla de los nodos fijados no cambia con la semilla" % nombre)


## E · Plano congelado: el mismo mapa desde `foto_plano()`, directo y tras el ida y vuelta por el .txt.
func _plano_congelado(nombre: String, receta: Dictionary) -> void:
	if receta.is_empty():
		return
	var par: Dictionary = _par(receta, 3)
	var r1: Array = _gen(par)
	var m1: Dictionary = r1[1]
	var plano: Dictionary = r1[0].foto_plano()
	_ok(String(plano.get("algoritmo", "")) == "recorrido", "%s: foto_plano() es del algoritmo recorrido" % nombre)
	var r2: Array = _gen(par, plano)
	var m2: Dictionary = r2[1]
	_ok((m2["errores"] as PackedStringArray).is_empty() and _texto(m1) == _texto(m2), "%s: con el plano congelado sale el mismo mapa %s" % [nombre, str(m2["errores"])])
	m1["plano"] = plano
	var m3: Dictionary = Exportador.generar_desde_texto(Exportador.texto_mapa(m1))
	_ok(not m3.is_empty() and (m3["errores"] as PackedStringArray).is_empty() and _texto(m3) == _texto(m2), "%s: y también desde el .txt (receta y plano en el archivo)" % nombre)
	# Con el plano congelado, otra semilla no mueve las salas.
	var par4: Dictionary = par.duplicate(true)
	par4["semilla"] = 99
	var r4: Array = _gen(par4, plano)
	var igual: bool = true
	for i in range((receta["nodos"] as Array).size()):
		igual = igual and r4[0]._sala_por_id(i).get("rect") == r1[0]._sala_por_id(i).get("rect")
	_ok(igual and (r4[1]["errores"] as PackedStringArray).is_empty(), "%s: con el plano congelado otra semilla no mueve ninguna sala %s %s" % [nombre, str(igual), str(r4[1]["errores"])])


func _texto(m: Dictionary) -> String:
	var l: PackedStringArray = PackedStringArray()
	for linea in Exportador._sin_fecha(Exportador.texto_mapa(m)).split("\n"):
		if not String(linea).begins_with("; plano ") and not String(linea).begins_with("; generador "):
			l.append(linea)
	return "\n".join(l)


## C · Recetas mal hechas.
func _recetas_malas() -> void:
	var ini: Dictionary = {"id": "inicio", "tipo": "inicio"}
	var casos: Array = [
		["dos inicios", {"nodos": [ini, {"id": "otro", "tipo": "inicio"}], "uniones": [{"de": "inicio", "a": "otro"}]}, "solo puede haber uno"],
		["sin inicio", {"nodos": [{"id": "a", "tipo": "libre"}], "uniones": []}, "no tiene nodo de inicio"],
		["nodo suelto", {"nodos": [ini, {"id": "a", "tipo": "libre"}, {"id": "suelto", "tipo": "libre"}], "uniones": [{"de": "inicio", "a": "a"}]}, "«suelto» no está unido al inicio"],
		["plantilla desconocida", {"nodos": [ini, {"id": "p", "tipo": "puzle", "plantilla": "no_existe_esta"}], "uniones": [{"de": "inicio", "a": "p"}]}, "no está en el catálogo"],
		["lugar que no es lugar", {"nodos": [ini, {"id": "l", "tipo": "lugar", "plantilla": "braseros_premio"}], "uniones": [{"de": "inicio", "a": "l"}]}, "no es de tipo lugar"],
		["lugar repetido", {"nodos": [ini, {"id": "l1", "tipo": "lugar", "plantilla": "lugar_carcel_sumicia"}, {"id": "l2", "tipo": "lugar", "plantilla": "lugar_carcel_sumicia"}],
			"uniones": [{"de": "inicio", "a": "l1"}, {"de": "l1", "a": "l2"}]}, "un lugar no se repite"],
		["unión a un nodo que no existe", {"nodos": [ini], "uniones": [{"de": "inicio", "a": "nadie"}]}, "no es ningún nodo"],
		["llave detrás de su puerta", {"nodos": [ini, {"id": "a", "tipo": "libre"}, {"id": "b", "tipo": "libre"}],
			"uniones": [{"de": "inicio", "a": "a", "cierre": "llave", "abre": "b"}, {"de": "a", "a": "b"}]}, "queda DETRÁS"],
		["activador detrás de la llave que abre su barrera", {"nodos": [ini, {"id": "a", "tipo": "libre"}, {"id": "p", "tipo": "puzle", "plantilla": "braseros_puerta"}],
			"uniones": [{"de": "inicio", "a": "a", "cierre": "barrera", "abre": "p"}, {"de": "a", "a": "p", "cierre": "llave", "abre": "a"}]}, "queda DETRÁS"],
		["barrera que abre un nodo sin activador", {"nodos": [ini, {"id": "a", "tipo": "libre"}, {"id": "b", "tipo": "libre"}],
			"uniones": [{"de": "inicio", "a": "a"}, {"de": "a", "a": "b", "cierre": "barrera", "abre": "a"}]}, "no es un puzle cuya plantilla acabe en activador"],
		["barrera sin abre y sin activador antes", {"nodos": [ini, {"id": "a", "tipo": "libre"}], "uniones": [{"de": "inicio", "a": "a", "cierre": "barrera"}]}, "no tiene quien la abra"],
		["cierre desconocido", {"nodos": [ini, {"id": "a", "tipo": "libre"}], "uniones": [{"de": "inicio", "a": "a", "cierre": "candado"}]}, "cierre desconocido"],
		["no es un diccionario", {"nodos": "esto no", "uniones": []}, "no tiene nodos"],
	]
	for caso in casos:
		var an: Dictionary = Generador.analizar_receta(caso[1])
		var r: Array = _gen(_par(caso[1], 1))
		var m: Dictionary = r[1]
		var todo: String = "\n".join(m["errores"])
		_ok(not bool(an["valida"]) and "\n".join(an["errores"]).contains(String(caso[2])) and todo.contains(String(caso[2])) and (m["filas"] as PackedStringArray).size() > 0,
			"receta mal («%s»): da el error esperado y no revienta: %s" % [caso[0], str(an["errores"])])
	# Que no cabe: en un mapa fijo de 15 × 15, cinco salas grandes; y un nodo que no cabe junto a su vecino (tres puzles que entran por el sur, pegados a un inicio de 3 × 3).
	var grande: Dictionary = {"nodos": [ini, {"id": "a", "tipo": "libre", "tam": [9, 9]}, {"id": "b", "tipo": "libre", "tam": [9, 9]}, {"id": "c", "tipo": "libre", "tam": [9, 9]}],
		"uniones": [{"de": "inicio", "a": "a"}, {"de": "a", "a": "b"}, {"de": "b", "a": "c"}]}
	var par: Dictionary = _par(grande, 1)
	par["ancho"] = 15
	par["alto"] = 15
	var mg: Dictionary = _gen(par)[1]
	_ok("\n".join(mg["errores"]).contains("no cabe en 15 × 15"), "receta que no cabe en el mapa fijo: lo dice %s" % str(mg["errores"]))
	var apretado: Dictionary = {"nodos": [{"id": "inicio", "tipo": "inicio", "tam": [3, 3]}, {"id": "p1", "tipo": "puzle", "plantilla": "braseros_premio"},
		{"id": "p2", "tipo": "puzle", "plantilla": "contrafuego"}, {"id": "p3", "tipo": "puzle", "plantilla": "barril_muro"}],
		"uniones": [{"de": "inicio", "a": "p1"}, {"de": "inicio", "a": "p2"}, {"de": "inicio", "a": "p3"}]}
	var pa: Dictionary = _par(apretado, 1)
	pa["pasillos"] = 0
	var ma: Dictionary = _gen(pa)[1]
	_ok("\n".join(ma["errores"]).contains("no cabe junto a «inicio»"), "un nodo que no cabe junto a su vecino: dice cuál %s" % str(ma["errores"]))


## D · El lugar desde mapa: casilla a casilla, anillo de pared y líneas dentro del marco.
func _lugar_trasladado() -> void:
	var cat: Dictionary = Catalogo.todos()
	_ok(cat.has("lugar_carcel_sumicia") and Catalogo.es_lugar(cat["lugar_carcel_sumicia"]), "la plantilla lugar_carcel_sumicia está en el catálogo y es un lugar")
	var e: Dictionary = Catalogo.resolver_lugar(cat["lugar_carcel_sumicia"])
	_ok(String(e["error"]) == "" and e["origen"] == Vector2i(1, 1) and int(e["ancho"]) == 18 and int(e["alto"]) == 6 and e["entrada_c"] == Vector2i(0, 5),
		"la cárcel se recorta a 18 × 6 desde (1,1) y su S queda de entrada en (0,5) %s %s %d×%d" % [str(e["origen"]), str(e["entrada_c"]), int(e["ancho"]), int(e["alto"])])
	var origen: PackedStringArray = PackedStringArray()
	for l in FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/CarcelSumicia.txt").split("\n"):
		if l.strip_edges() != "" and not l.begins_with(";"):
			origen.append(l.replace("\r", ""))
	for s in SEMILLAS:
		var r: Array = _gen(_par(_recetas()["llave_y_barrera"], s))
		var g: RefCounted = r[0]
		var m: Dictionary = r[1]
		var lug: Array = m["lugares"]
		if lug.size() != 1:
			_ok(false, "s%d: el mapa lleva un lugar (lleva %d)" % [s, lug.size()])
			continue
		var d: Vector2i = lug[0]["desplaza"]
		var marco: Rect2i = lug[0]["marco"]
		var filas: PackedStringArray = m["filas"]
		var iguales: bool = true
		var anillo: bool = true
		var puertas: Dictionary = {}
		for pu in g.puertas:
			puertas[pu["c"]] = true
		for y in range(0, 8):
			for x in range(0, 20):
				var c: Vector2i = Vector2i(x, y) + d
				var esperado: String = origen[y][x] if x < origen[y].length() else "#"
				var hay: String = filas[c.y][c.x]
				if x == 0 or y == 0 or x == 19 or y == 7:
					anillo = anillo and (hay == "#" or puertas.has(c))
				else:
					iguales = iguales and hay == ("." if esperado == "S" else esperado)
		_ok(iguales, "s%d: el plano de la cárcel, casilla a casilla, es el de CarcelSumicia.txt desplazado %s" % [s, str(d)])
		_ok(anillo, "s%d: el anillo de la cárcel es pared salvo sus puertas" % s)
		# Las líneas que vienen del lugar: todas dentro del marco.
		var inst: String = String(lug[0]["inst"])
		var dentro: bool = true
		var n_lugar: int = 0
		for l in m["lineas"]:
			var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
			var cs: Array = []
			match t[0]:
				"pieza":
					if t[1].begins_with(inst + "_"):
						cs.append(Vector2i(t[3].to_int(), t[4].to_int()))
				"atrezo", "ss":
					cs.append(Vector2i(t[2].to_int(), t[3].to_int()))
				"techo":
					cs.append(Vector2i(t[1].to_int(), t[2].to_int()))
					cs.append(Vector2i(t[3].to_int(), t[4].to_int()))
				"boquete":
					cs.append(Vector2i(int(floor(t[1].to_float() + 0.5)), int(floor(t[2].to_float() + 0.5))))
				"zona":
					var ab: PackedStringArray = t[1].split("..")
					for par_c in ab:
						var xy: PackedStringArray = par_c.split(",")
						cs.append(Vector2i(xy[0].to_int(), xy[1].to_int()))
			if not cs.is_empty():
				n_lugar += 1
			for c in cs:
				dentro = dentro and marco.has_point(c)
		var trasladables: int = 0
		for l in e["lineas"]:
			if not String(l).begins_with("; puzle"):
				trasladables += 1
		_ok(dentro and n_lugar == trasladables, "s%d: las %d líneas con casillas de la cárcel caen dentro de su marco %s (trasladadas %d)" % [s, trasladables, str(marco), n_lugar])
		# Comprobación cruzada de unas cuantas líneas concretas.
		var texto: String = "\n".join(m["lineas"])
		var reja: String = "; pieza %s_reja_celda2 puerta %d %d modelo=reja" % [inst, 10 + d.x, 4 + d.y]
		var regla: String = "; puzle %s_abre_celda2 cuando=%s_ant_celda.encendido hace=%s_reja_celda2.abrir" % [inst, inst, inst]
		var cofre: String = "abierto=pruebarecorrido.%s.celda2.cofre" % inst
		var cadena: String = "; atrezo sh_cadena %d %d dz=0.32 dy=0.75 dx=-0.3" % [4 + d.x, 0 + d.y]
		_ok(texto.contains(reja) and texto.contains(regla) and texto.contains(cofre) and texto.contains(cadena),
			"s%d: la reja, su regla con los ids prefijados, la flag del cofre en este nivel y una cadena del muro, trasladadas" % s)
		var techo_ok: bool = texto.contains("; techo %d %d %d %d" % [marco.position.x, marco.position.y, marco.end.x - 1, marco.end.y - 1])
		_ok(techo_ok, "s%d: el techo (que en el mapa de origen se pasaba del borde) queda recortado al marco del lugar" % s)


## G · La sala del rostro de Giamonios (10/12/2026): el segundo lugar único, primera pasada. Mismas comprobaciones que la cárcel, y la pieza `rostro` en el mapa generado.
func _lugar_sala_cara() -> void:
	var cat: Dictionary = Catalogo.todos()
	_ok(cat.has("lugar_sala_cara") and Catalogo.es_lugar(cat["lugar_sala_cara"]), "la plantilla lugar_sala_cara está en el catálogo y es un lugar")
	if not cat.has("lugar_sala_cara"):
		return
	var e: Dictionary = Catalogo.resolver_lugar(cat["lugar_sala_cara"])
	_ok(String(e["error"]) == "" and e["origen"] == Vector2i(1, 1) and int(e["ancho"]) == 9 and int(e["alto"]) == 5 and e["entrada_c"] == Vector2i(0, 3),
		"la sala se recorta a 9 × 5 desde (1,1) y su S queda de entrada en (0,3) %s %s %d×%d" % [str(e["origen"]), str(e["entrada_c"]), int(e["ancho"]), int(e["alto"])])
	_ok(Catalogo.entradas(e) == ["o"] and (e["bocas"] as Array) == ["n"], "entra por el oeste y sale por el norte %s %s" % [str(Catalogo.entradas(e)), str(e["bocas"])])
	var hay_rostro: bool = false
	for l in e["lineas"]:
		hay_rostro = hay_rostro or String(l).begins_with("; pieza rostro rostro ")
	_ok(hay_rostro, "el lugar trae la pieza `rostro` de su mapa de origen")
	var receta: Dictionary = {"nodos": [{"id": "inicio", "tipo": "inicio"}, {"id": "cara", "tipo": "lugar", "plantilla": "lugar_sala_cara"}, {"id": "tesoro", "tipo": "tesoro"}],
		"uniones": [{"de": "inicio", "a": "cara"}, {"de": "cara", "a": "tesoro"}]}
	var origen: PackedStringArray = PackedStringArray()
	for l in FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/SalaCaraGiamonios.txt").split("\n"):
		if l.strip_edges() != "" and not l.begins_with(";"):
			origen.append(l.replace("\r", ""))
	for estilo in ["cueva", "ruinas"]:
		for s in SEMILLAS:
			var par: Dictionary = _par(receta, s)
			par["estilo"] = estilo
			par["luz"] = estilo
			var r: Array = _gen(par)
			var g: RefCounted = r[0]
			var m: Dictionary = r[1]
			var que: String = "sala_cara %s s%d" % [estilo, s]
			_ok((m["errores"] as PackedStringArray).is_empty(), "%s: sin errores %s" % [que, str(m["errores"])])
			var val: PackedStringArray = Exportador.validar(m)
			_ok(val.is_empty(), "%s: pasa Exportador.validar %s" % [que, str(val)])
			var lug: Array = m["lugares"]
			if lug.size() != 1 or String(lug[0]["plantilla"]) != "lugar_sala_cara":
				_ok(false, "%s: el mapa lleva un único lugar, la sala del rostro (lleva %d)" % [que, lug.size()])
				continue
			var d: Vector2i = lug[0]["desplaza"]
			var inst: String = String(lug[0]["inst"])
			var filas: PackedStringArray = m["filas"]
			var iguales: bool = true
			var anillo: bool = true
			var puertas: Dictionary = {}
			for pu in g.puertas:
				puertas[pu["c"]] = true
			for y in range(0, 7):
				for x in range(0, 11):
					var c: Vector2i = Vector2i(x, y) + d
					var esperado: String = origen[y][x] if x < origen[y].length() else "#"
					var hay: String = filas[c.y][c.x]
					if x == 0 or y == 0 or x == 10 or y == 6:
						anillo = anillo and (hay == "#" or puertas.has(c))
					else:
						iguales = iguales and hay == ("." if esperado == "S" else esperado)
			_ok(iguales, "%s: el plano de la sala, casilla a casilla, es el de SalaCaraGiamonios.txt desplazado %s" % [que, str(d)])
			_ok(anillo, "%s: el anillo de la sala es pared salvo sus puertas" % que)
			var texto: String = "\n".join(m["lineas"])
			var rostro: String = "; pieza %s_rostro rostro %d %d dx=0.5" % [inst, 5 + d.x, 2 + d.y]
			_ok(texto.contains(rostro), "%s: el mapa lleva la pieza `rostro` trasladada («%s»)" % [que, rostro])
			_ok(texto.contains("modelo=legendario abierto=%s.%s.legendario.cofre" % ["pruebarecorrido", inst]) and not texto.contains("glifo="), "%s: el cofre legendario va sin glifo y con su flag en este nivel" % que)
			var atrezo: int = 0
			for l in m["lineas"]:
				atrezo += 1 if String(l).begins_with("; atrezo lost_flatstone") else 0
			_ok(atrezo == 51, "%s: las 51 losas del enlosado van como atrezo (%d)" % [que, atrezo])
			_ok(Exportador.texto_escena(m).contains("atrezo_en_cueva = true"), "%s: la escena pide `atrezo_en_cueva` (su `; pide_escena`)" % que)


## H · La vena recta (10/12/2026): el tercer lugar único (la sala del haz), primera pasada. Mismas comprobaciones que G, y las piezas `vena`, `tintero` y los nueve setos en el mapa generado.
func _lugar_sala_haz() -> void:
	var cat: Dictionary = Catalogo.todos()
	_ok(cat.has("lugar_sala_haz") and Catalogo.es_lugar(cat["lugar_sala_haz"]), "la plantilla lugar_sala_haz está en el catálogo y es un lugar")
	if not cat.has("lugar_sala_haz"):
		return
	var e: Dictionary = Catalogo.resolver_lugar(cat["lugar_sala_haz"])
	_ok(String(e["error"]) == "" and e["origen"] == Vector2i(2, 1) and int(e["ancho"]) == 14 and int(e["alto"]) == 8 and e["entrada_c"] == Vector2i(11, 7),
		"la sala se recorta a 14 × 8 desde (2,1) y su S queda de entrada en (11,7) %s %s %d×%d" % [str(e["origen"]), str(e["entrada_c"]), int(e["ancho"]), int(e["alto"])])
	_ok(Catalogo.entradas(e) == ["s"] and (e["bocas"] as Array) == ["n"], "entra por el sur y sale por el norte %s %s" % [str(Catalogo.entradas(e)), str(e["bocas"])])
	var hay_vena: bool = false
	var hay_tintero: bool = false
	var setos: int = 0
	for l in e["lineas"]:
		hay_vena = hay_vena or String(l).begins_with("; pieza vena vena ")
		hay_tintero = hay_tintero or String(l).begins_with("; pieza tintero tintero ")
		setos += 1 if String(l).contains(" seto ") and String(l).contains("rebrota=raices_vena ventana=0.8") else 0
	_ok(hay_vena and hay_tintero and setos == 2, "el lugar trae la vena, el tintero y los dos setos de la familia (%d)" % setos)      # 17/12: dos raíces (tercer playtest)
	var receta: Dictionary = {"nodos": [{"id": "inicio", "tipo": "inicio"}, {"id": "vena", "tipo": "lugar", "plantilla": "lugar_sala_haz"}, {"id": "tesoro", "tipo": "tesoro"}],
		"uniones": [{"de": "inicio", "a": "vena"}, {"de": "vena", "a": "tesoro"}]}
	var origen: PackedStringArray = PackedStringArray()
	var atrezo_origen: int = 0
	for l in FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/SalaVenaRecta.txt").split("\n"):
		if l.strip_edges() != "" and not l.begins_with(";"):
			origen.append(l.replace("\r", ""))
		elif l.begins_with("; atrezo "):
			atrezo_origen += 1
	for estilo in ["cueva", "ruinas"]:
		for s in SEMILLAS:
			var par: Dictionary = _par(receta, s)
			par["estilo"] = estilo
			par["luz"] = estilo
			var r: Array = _gen(par)
			var g: RefCounted = r[0]
			var m: Dictionary = r[1]
			var que: String = "sala_haz %s s%d" % [estilo, s]
			_ok((m["errores"] as PackedStringArray).is_empty(), "%s: sin errores %s" % [que, str(m["errores"])])
			var val: PackedStringArray = Exportador.validar(m)
			_ok(val.is_empty(), "%s: pasa Exportador.validar %s" % [que, str(val)])
			var lug: Array = m["lugares"]
			if lug.size() != 1 or String(lug[0]["plantilla"]) != "lugar_sala_haz":
				_ok(false, "%s: el mapa lleva un único lugar, la sala del haz (lleva %d)" % [que, lug.size()])
				continue
			var d: Vector2i = lug[0]["desplaza"]
			var inst: String = String(lug[0]["inst"])
			var filas: PackedStringArray = m["filas"]
			var iguales: bool = true
			var anillo: bool = true
			var puertas: Dictionary = {}
			for pu in g.puertas:
				puertas[pu["c"]] = true
			# El marco de la sala en el mapa de origen: x 1..16, y 0..9 (el recorte 2..15 × 1..8 más su anillo).
			for y in range(0, 10):
				for x in range(1, 17):
					var c: Vector2i = Vector2i(x, y) + d
					var esperado: String = origen[y][x] if x < origen[y].length() else "#"
					var hay: String = filas[c.y][c.x]
					if x == 1 or y == 0 or x == 16 or y == 9:
						anillo = anillo and (hay == "#" or puertas.has(c))
					else:
						iguales = iguales and hay == ("." if esperado == "S" else esperado)
			_ok(iguales, "%s: el plano de la sala, casilla a casilla, es el de SalaVenaRecta.txt desplazado %s" % [que, str(d)])
			_ok(anillo, "%s: el anillo de la sala es pared salvo sus puertas" % que)
			var texto: String = "\n".join(m["lineas"])
			var vena: String = "; pieza %s_vena vena %d %d largo=12 dir=e" % [inst, 2 + d.x, 4 + d.y]
			var tintero: String = "; pieza %s_tintero tintero %d %d vena=%s_vena glifo=haz abierto=%s.%s.tintero.escrito" % [inst, 14 + d.x, 4 + d.y, inst, "pruebarecorrido", inst]
			_ok(texto.contains(vena), "%s: el mapa lleva la vena trasladada («%s»)" % [que, vena])
			_ok(texto.contains(tintero), "%s: el tintero apunta a SU vena (con el prefijo de la sala), da el haz (10/12: ᛁ partida) y su flag va en este nivel" % que)
			var raices: int = 0
			for i in range(2):
				raices += 1 if texto.contains("; pieza %s_raiz_%d seto %d %d rebrota=raices_vena ventana=0.8" % [inst, i + 1, 2 + i + d.x, 2 + d.y]) else 0
			_ok(raices == 2, "%s: los dos setos de la fila, trasladados y con su familia y su ventana (%d)" % [que, raices])
			var atrezo: int = 0
			for l in m["lineas"]:
				atrezo += 1 if String(l).begins_with("; atrezo ") else 0
			_ok(atrezo == atrezo_origen and atrezo > 0, "%s: todo el atrezo de la sala va como `; atrezo` (%d de %d)" % [que, atrezo, atrezo_origen])
			_ok(Exportador.texto_escena(m).contains("atrezo_en_cueva = true"), "%s: la escena pide `atrezo_en_cueva` (su `; pide_escena`)" % que)


## F · Sin receta: un lugar no entra en el reparto automático, y puesto a mano se estampa una sola vez.
func _sin_receta() -> void:
	var par: Dictionary = {"algoritmo": "pagina", "semilla": 4, "ancho": 60, "alto": 50, "n_salas": 9, "lado_min": 6, "lado_max": 12, "puzles": 12, "estilo": "ruinas"}
	var m: Dictionary = _gen(par)[1]
	var hay_lugar: bool = false
	for sid in m["puzles"]:
		hay_lugar = hay_lugar or String(m["puzles"][sid]).begins_with("lugar_")
	_ok(not hay_lugar, "sin receta, el reparto automático (12 puzles) no pone ningún lugar")
	var g: RefCounted = Generador.new()
	var cat: Dictionary = Catalogo.todos()
	var vale: bool = false
	g.p = Generador.parametros_defecto()
	vale = g._vale_plantilla(cat["lugar_carcel_sumicia"])
	_ok(not vale, "un lugar nunca pasa `_vale_plantilla` (así no cambia el barajado de los repartos de siempre)")
	# A mano, en una sala grande: se estampa; dos veces, la segunda no.
	var pm: Dictionary = {"algoritmo": "pagina", "semilla": 2, "ancho": 70, "alto": 60, "n_salas": 6, "estilo": "ruinas", "barreras": 0, "tesoro": false, "salas_grandes": "22x10;22x10"}
	var r: Array = _gen(pm)
	var mano: Dictionary = {}
	for s in r[1]["salas"]:
		if String(s["rol"]) == "grande" and mano.size() < 2:
			mano[int(s["id"])] = "lugar_carcel_sumicia"
	if mano.size() < 2:
		_ok(false, "no hay dos salas donde probar el lugar a mano")
		return
	var r2: Array = _gen(pm, {}, mano)
	var m2: Dictionary = r2[1]
	var puestos: int = 0
	for sid in m2["puzles"]:
		if String(m2["puzles"][sid]) == "lugar_carcel_sumicia":
			puestos += 1
	_ok(puestos == 1 and (m2["lugares"] as Array).size() == 1, "a mano, sin receta: el lugar se estampa en una sala y en la segunda no (no se repite): %d" % puestos)
	var huerfano: bool = false
	for hf in m2["huerfanos"]:
		huerfano = huerfano or String(hf.get("motivo", "")).contains("no se repite")
	_ok(huerfano, "el segundo queda en `huerfanos` diciendo que un lugar no se repite %s" % str(m2["huerfanos"]))


## El archivo de receta: leer, escribir (en una carpeta temporal no: en la de recetas, con un nombre de prueba que se borra) y el `; generador` del .txt.
func _formato_archivo() -> void:
	var rec: Dictionary = Exportador.leer_receta("prueba_carcel")
	_ok(not rec.is_empty() and Generador.analizar_receta(rec)["valida"], "recetas/prueba_carcel.json se lee y es válida")
	_ok(Exportador.recetas().has("prueba_carcel"), "Exportador.recetas() la lista")
	var nombre: String = "zz_prueba_borrar"
	_ok(Exportador.escribir_receta(nombre, rec) == "" and Exportador.leer_receta(nombre) == rec, "escribir_receta y leer_receta dan la misma receta")
	DirAccess.remove_absolute(Exportador.ruta_receta(nombre))
	var m: Dictionary = _gen(_par(rec, 5))[1]
	var par: Dictionary = Exportador.parametros_de(Exportador.texto_mapa(m))
	_ok(par.get("receta") is Dictionary and Generador.analizar_receta(par["receta"])["valida"] and int(par.get("v", 0)) == 2,
		"la receta viaja en la línea `; generador` del .txt (y fuerza v = 2)")
	# Una receta con `tam` (números) vuelve del .txt con enteros: el texto regenerado es el mismo, línea `; generador` incluida (si no, el exportador lo tomaría por retocado).
	var mb: Dictionary = _gen(_par(_recetas()["bucle"], 2))[1]
	var tb: String = Exportador.texto_mapa(mb)
	var rb: Dictionary = Exportador.generar_desde_texto(tb)
	_ok(not rb.is_empty() and Exportador._sin_fecha(Exportador.texto_mapa(rb)) == Exportador._sin_fecha(tb), "un mapa con receta (con `tam`) se regenera desde su .txt con el mismo texto")
	var esc: String = Exportador.texto_escena(m)
	_ok(esc.contains("ruinas_completas = true"), "la escena pide lo que el lugar declara con `; pide_escena` (ruinas_completas)")

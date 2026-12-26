extends SceneTree
## Prueba de la FASE 3 del generador de mapas (3/12/2026, docs/ANALISIS_GENERADOR_2026-12-02.md, «plantillas que rinden más»), sin ventana. Solo genera
## texto; lo que escribe (la prueba de `guardar`) va a user://, nunca al catálogo de verdad, y las plantillas de prueba se meten EN MEMORIA y se quitan al acabar.
##   godot --headless --path . --script res://herramientas/prueba_generador_plantillas.gd
## A · Espejo: cada plantilla que se refleja sola, estampada normal y reflejada en la MISMA sala de un mapa pequeño: el plano y cada coordenada de cada línea
##     son exactamente el espejo (comprobado aquí casilla a casilla, sin usar la tabla del catálogo), sin errores nuevos de `Exportador.validar`.
## B · La decisión es estable (misma semilla, mismo espejo; otra tirada de OTRA sala no lo cambia), sale reflejada más o menos la mitad, y `espejos` la fuerza.
## C · `; entrada e` (plantilla en memoria): solo cae en salas con puerta al este o, reflejada, al oeste; con `; espejo no`, solo al este.
## D · `; peso`: a lo largo de muchas semillas, peso 2 gana el doble; cambiar un peso no cambia las salas donde esa plantilla ni gana ni ganaba; con pesos 1, el
##     orden de siempre.
## E · Dificultad: filtro global (`dificultad`, `solo_con_dificultad`) y de nodo de la receta.
## F · `alternativas_detalle` y `alternativas_para`: coherentes entre sí y con lo que de verdad cabe.
## G · `analizar_texto`: cada tipo de error con un texto de ejemplo. H · `guardar` en una carpeta temporal. I · `mapa_de_plantilla`.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
## Claves con coordenadas (las que traslada el generador) cuyo orden cuenta, por tipo; las demás se comparan como conjunto.
const ORDENADAS: Dictionary = {"manantial": ["celdas"], "puente": ["celdas"], "estatuas": ["celdas"], "secuencia": ["de"], "mural": ["de"], "balsa": ["ruta"], "brasero": ["ruta", "figuras", "molde"]}
const CON_CASILLAS: Array[String] = ["celdas", "de", "sala", "en", "camino", "canal", "bloque", "rieles", "ruta", "enlaces", "figuras", "molde", "plato", "cornisa"]
const DIRECCIONES: Array[String] = ["mira", "dir", "cae", "sentido", "a", "b", "tronco", "cuenco", "sombra"]

var _fallos: int = 0
var _hechas: int = 0
var _metidas: Array = []          ## ids de plantillas metidas en memoria (se quitan al acabar)


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	Catalogo.recargar()
	_espejo_fuerte()
	_espejo_estable()
	_entradas()
	_pesos()
	_dificultad()
	_alternativas()
	_analizar()
	_guardar()
	_mapa_de_plantilla()
	for id in _metidas:
		Catalogo.todos().erase(id)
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


func _meter(id: String, texto: String) -> Dictionary:
	var e: Dictionary = Catalogo.leer_texto(texto, id)
	Catalogo.todos()[id] = e
	_metidas.append(id)
	return e


func _par(semilla: int, extra: Dictionary = {}) -> Dictionary:
	var par: Dictionary = Generador.parametros_prueba("PruebaPlantillas", "pruebas", 1, {"v": 2, "n_salas": 2, "ancho": 36, "alto": 30})
	par["semilla"] = semilla
	par.merge(extra, true)
	return par


# --- A · Espejo, fuerte ------------------------------------------------------------------------------------------------

func _espejo_fuerte() -> void:
	var cat: Dictionary = Catalogo.todos()
	var ids: Array = cat.keys()
	ids.sort()
	var probadas: int = 0
	var sin_sitio: PackedStringArray = PackedStringArray()
	for cid in ids:
		var e: Dictionary = cat[cid]
		if not Catalogo.se_puede_reflejar(e):
			continue
		var r: String = _espejo_de(String(cid), e)
		if r == "sin sitio":
			sin_sitio.append(String(cid))
		else:
			probadas += 1
			_ok(r == "", "A %s: reflejada es el espejo exacto de la normal%s" % [cid, "" if r == "" else ": " + r])
	_ok(sin_sitio.is_empty(), "A: todas las plantillas reflejables se han podido probar (sin sitio: %s)" % ", ".join(sin_sitio))
	print("A: %d plantillas reflejables probadas" % probadas)


## "" si la reflejada es el espejo exacto; "sin sitio" si no se encontró una sala donde quepan las dos; si no, qué no cuadra.
func _espejo_de(cid: String, e: Dictionary) -> String:
	var tw0: int = int(e["ancho"])
	var th0: int = int(e["alto"])
	for semilla in range(1, 31):
		var base_par: Dictionary = _par(semilla, {"ancho": maxi(36, tw0 * 2 + 14), "alto": maxi(30, th0 * 2 + 14)})
		var base: Dictionary = Generador.new().generar(base_par)
		if not (base["errores"] as PackedStringArray).is_empty():
			continue
		var libres: Array = (base["salas"] as Array).filter(func(s: Dictionary) -> bool: return String(s["rol"]) == "")
		for s in libres:
			var sid: int = int(s["id"])
			var gn: RefCounted = Generador.new()
			var pn: Dictionary = base_par.duplicate(true)
			pn["espejos"] = {str(sid): false}
			var mn: Dictionary = gn.generar(pn, {}, {}, {sid: cid})
			if String((mn["puzles"] as Dictionary).get(sid, "")) != cid:
				continue
			var gr: RefCounted = Generador.new()
			var pr: Dictionary = base_par.duplicate(true)
			pr["espejos"] = {str(sid): true}
			var mr: Dictionary = gr.generar(pr, {}, {}, {sid: cid})
			if String((mr["puzles"] as Dictionary).get(sid, "")) != cid:
				continue
			return _comparar_espejo(gn, mn, gr, mr, sid, e)
	return "sin sitio"


func _comparar_espejo(gn: RefCounted, mn: Dictionary, gr: RefCounted, mr: Dictionary, sid: int, e: Dictionary) -> String:
	var sn: Dictionary = gn._sala_por_id(sid)
	var sr: Dictionary = gr._sala_por_id(sid)
	if bool(sn.get("espejo", true)) or not bool(sr.get("espejo", false)):
		return "la sala no dice bien si va reflejada (normal %s, reflejada %s)" % [str(sn.get("espejo")), str(sr.get("espejo"))]
	if not bool((mr["espejos"] as Dictionary).get(sid, false)) or bool((mn["espejos"] as Dictionary).get(sid, true)):
		return "el resultado `espejos` no lo dice"
	var zn: Rect2i = sn["zona_cat"]
	var zr: Rect2i = sr["zona_cat"]
	if zn.size != zr.size:
		return "la zona estampada mide distinto (%s y %s)" % [zn.size, zr.size]
	var tw: int = zn.size.x
	# Filas: cada casilla escrita por la plantilla.
	for y in range(zn.size.y):
		for x in range(tw):
			var a: String = String(mn["filas"][zn.position.y + y])[zn.position.x + x]
			var b: String = String(mr["filas"][zr.position.y + y])[zr.position.x + tw - 1 - x]
			if a != b:
				return "la casilla (%d, %d) de la plantilla es «%s» y su espejo «%s»" % [x, y, a, b]
	# Líneas de la plantilla (las de su instancia), una a una por id.
	var inst: String = String(sn["inst"]) + "_"
	var ln: Dictionary = _lineas_de(mn, inst)
	var lr: Dictionary = _lineas_de(mr, inst)
	if ln.size() != lr.size() or ln.is_empty() != ((e["lineas"] as Array).is_empty() and (e["lineas_cueva"] as Array).is_empty()):
		return "no salen las mismas líneas (%d y %d)" % [ln.size(), lr.size()]
	for k in ln:
		if not lr.has(k):
			return "falta la línea %s en la reflejada" % k
		var mal: String = _linea_espejo(ln[k], lr[k], zn.position, zr.position, tw)
		if mal != "":
			return "%s: %s" % [k, mal]
	var vn: int = Exportador.validar(mn).size()
	var vr: int = Exportador.validar(mr).size()
	if vr > vn:
		return "Exportador.validar da %d errores reflejada y %d normal: %s" % [vr, vn, str(Exportador.validar(mr))]
	# `; cofre_salida`, reflejado.
	var hueco: Vector2i = e["cofre_salida"]
	if hueco.x >= 0 and Generador.cofre_de_plantilla(mr, sr, String(e["id"])) != zr.position + Vector2i(tw - 1 - hueco.x, hueco.y):
		return "el cofre de salida no cae en el espejo de `; cofre_salida`"
	return ""


func _lineas_de(m: Dictionary, inst: String) -> Dictionary:
	var res: Dictionary = {}
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 2 and (t[0] == "pieza" or t[0] == "puzle") and t[1].begins_with(inst):
			res[t[0] + " " + t[1]] = t
	return res


## "" si la línea reflejada `r` es el espejo de la normal `n` (zonas en `on` y `orr`, ancho `tw`).
func _linea_espejo(n: PackedStringArray, r: PackedStringArray, on: Vector2i, orr: Vector2i, tw: int) -> String:
	var es_pieza: bool = n[0] == "pieza"
	var desde: int = 2
	if es_pieza:
		if n[2] != r[2]:
			return "otro tipo"
		var xn: int = n[3].to_int() - on.x
		var xr: int = r[3].to_int() - orr.x
		if xr != tw - 1 - xn or n[4].to_int() - on.y != r[4].to_int() - orr.y:
			return "la casilla de la pieza no es el espejo (%s,%s → %s,%s)" % [n[3], n[4], r[3], r[4]]
		desde = 5
	var cn: Dictionary = _claves(n, desde)
	var cr: Dictionary = _claves(r, desde)
	for k in cn:
		if not cr.has(k):
			return "falta la clave «%s»" % k
		var vn: String = cn[k]
		var vr: String = cr[k]
		if CON_CASILLAS.has(k) or vn.contains("casilla("):
			var orden: bool = es_pieza and (ORDENADAS.get(n[2], []) as Array).has(k)
			var a: Array = _casillas(vn, on, tw, true)
			var b: Array = _casillas(vr, orr, tw, false)
			if not orden:
				a.sort()
				b.sort()
			if a != b:
				return "«%s» no es el espejo (%s → %s)" % [k, vn, vr]
			# lo que no son casillas (p. ej. `casilla(` dentro de una condición) tiene que ser igual
			if _sin_casillas(vn) != _sin_casillas(vr):
				return "«%s» cambia algo que no son casillas" % k
		elif es_pieza and DIRECCIONES.has(k):
			if vr != Catalogo.lado_reflejado(vn):
				return "la dirección «%s=%s» reflejada es «%s»" % [k, vn, vr]
		elif k == "giro":
			if not is_equal_approx(vr.to_float(), -vn.to_float()):
				return "el giro %s reflejado es %s" % [vn, vr]
		elif vn != vr:
			return "«%s» cambia de %s a %s" % [k, vn, vr]
	for k in cr:
		if not cn.has(k) and not (es_pieza and DIRECCIONES.has(k) and (cr[k] == "o" or cr[k] == "e")):
			return "sobra la clave «%s»" % k
	return ""


func _claves(t: PackedStringArray, desde: int) -> Dictionary:
	var res: Dictionary = {}
	for i in range(desde, t.size()):
		var kv: PackedStringArray = t[i].split("=", true, 1)
		res[kv[0]] = kv[1] if kv.size() == 2 else ""
	return res


## Las casillas de un valor (rangos desplegados, en el orden del juego), en coordenadas de la plantilla; las de la normal, reflejadas.
func _casillas(v: String, o: Vector2i, tw: int, reflejar: bool) -> Array:
	var res: Array = []
	var er: RegEx = RegEx.create_from_string("(\\d+),(\\d+)\\.\\.(\\d+),(\\d+)|(\\d+),(\\d+)")
	for m in er.search_all(v):
		var pts: Array = []
		if m.get_string(1) != "":
			var a: Vector2i = Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int())
			var b: Vector2i = Vector2i(m.get_string(3).to_int(), m.get_string(4).to_int())
			for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					pts.append(Vector2i(x, y))
		else:
			pts.append(Vector2i(m.get_string(5).to_int(), m.get_string(6).to_int()))
		for c in pts:
			var l: Vector2i = (c as Vector2i) - o
			res.append(Vector2i(tw - 1 - l.x, l.y) if reflejar else l)
	return res


func _sin_casillas(v: String) -> String:
	return RegEx.create_from_string("\\d+,\\d+(\\.\\.\\d+,\\d+)?").sub(v, "#", true).replace("#+", "").replace("+#", "")


# --- B · Espejo: decisión estable y forzada ----------------------------------------------------------------------------

func _espejo_estable() -> void:
	var si: int = 0
	var total: int = 0
	var estable: bool = true
	var tirada_ajena: bool = true
	var forzado: bool = true
	for semilla in range(1, 13):
		var par: Dictionary = {"algoritmo": "pagina", "semilla": semilla, "v": 2, "puzles": 4, "kit": "pruebas", "n_salas": 9, "estilo": "cueva"}
		var g1: RefCounted = Generador.new()
		var m1: Dictionary = g1.generar(par.duplicate(true))
		var m2: Dictionary = Generador.new().generar(par.duplicate(true))
		estable = estable and str(m1["espejos"]) == str(m2["espejos"])
		var esp: Dictionary = m1["espejos"]
		for sid in esp:
			total += 1
			si += 1 if bool(esp[sid]) else 0
		if esp.size() >= 2:
			var salas: Array = esp.keys()
			# Otra tirada de la sala B: la sala A, si sigue con su plantilla, sigue igual de reflejada.
			var p3: Dictionary = par.duplicate(true)
			p3["tiradas"] = {str(int(salas[1])): 5}
			var m3: Dictionary = Generador.new().generar(p3)
			var a: int = int(salas[0])
			if String((m3["puzles"] as Dictionary).get(a, "")) == String((m1["puzles"] as Dictionary)[a]):
				tirada_ajena = tirada_ajena and bool((m3["espejos"] as Dictionary).get(a, false)) == bool(esp[a])
			# Forzar la sala A al revés de lo que salió (si su plantilla se puede reflejar).
			var cid: String = String((m1["puzles"] as Dictionary)[a])
			if Catalogo.se_puede_reflejar(Catalogo.todos()[cid]):
				var p4: Dictionary = par.duplicate(true)
				p4["espejos"] = {str(a): not bool(esp[a])}
				var m4: Dictionary = Generador.new().generar(p4)
				if String((m4["puzles"] as Dictionary).get(a, "")) == cid:
					forzado = forzado and bool((m4["espejos"] as Dictionary).get(a, false)) == (not bool(esp[a]))
	_ok(estable, "B: misma semilla, mismas salas reflejadas")
	_ok(tirada_ajena, "B: otra tirada de una sala no cambia el espejo de otra que conserva su plantilla")
	_ok(forzado, "B: `espejos` fuerza la orientación")
	_ok(total >= 20 and si >= total * 0.25 and si <= total * 0.75, "B: sale reflejada más o menos la mitad (%d de %d)" % [si, total])
	# Una que no se puede reflejar no se refleja aunque se fuerce.
	var g5: RefCounted = Generador.new()
	var p5: Dictionary = _par(3)
	g5.generar(p5)
	var m5: Dictionary = {}
	for semilla in range(1, 20):
		var pp: Dictionary = _par(semilla, {"espejos": {"0": true, "1": true, "2": true}})
		var base: Dictionary = Generador.new().generar(pp)
		for s in base["salas"]:
			if String(s["rol"]) == "":
				var m: Dictionary = Generador.new().generar(pp, {}, {}, {int(s["id"]): "prisma_rojo_azul"})
				if String((m["puzles"] as Dictionary).get(int(s["id"]), "")) == "prisma_rojo_azul":
					m5 = m
					_ok(not bool((m["espejos"] as Dictionary).get(int(s["id"]), true)) and "\n".join(m["avisos"]).contains("no se refleja aunque se pide"),
						"B: el prisma (no reflejable) no se refleja aunque se fuerce, y se avisa")
					break
		if not m5.is_empty():
			break
	_ok(not m5.is_empty(), "B: se ha podido probar el prisma forzado")


# --- C · Entradas -------------------------------------------------------------------------------------------------------

const PLANTILLA_E: String = "; catalogo prueba_entrada_e\n; titulo Prueba entrada este\n; tipo premio\n; entrada e\n; peso 500\n...\n...\n; pieza cofre cofre 1 0 da=oro:10\n"


func _entradas() -> void:
	_meter("prueba_entrada_e", PLANTILLA_E)
	var vistas: int = 0
	var bien: bool = true
	var refl: int = 0
	var detalle: String = ""
	for semilla in range(1, 41):
		var g: RefCounted = Generador.new()
		var m: Dictionary = g.generar({"algoritmo": "pagina", "semilla": semilla, "v": 2, "puzles": 6, "kit": "pruebas", "n_salas": 9, "estilo": "cueva"})
		for sid in m["puzles"]:
			if String(m["puzles"][sid]) != "prueba_entrada_e":
				continue
			vistas += 1
			var s: Dictionary = g._sala_por_id(int(sid))
			var lados: Array = g.lados_de_sala(s)
			var esp: bool = bool(s.get("espejo", false))
			refl += 1 if esp else 0
			var vale: bool = lados.has("o") if esp else lados.has("e")
			if not vale:
				detalle = "semilla %d sala %d: lados %s, reflejada %s" % [semilla, int(sid), str(lados), str(esp)]
			bien = bien and vale
		# Ninguna sala sin puerta al este ni al oeste se la queda (con peso 500 la querrían casi todas).
		for s in m["salas"]:
			var l2: Array = g.lados_de_sala(s)
			if String(m["puzles"].get(int(s["id"]), "")) == "prueba_entrada_e" and not (l2.has("e") or l2.has("o")):
				bien = false
	_ok(vistas >= 10, "C: la plantilla con `; entrada e` sale en bastantes salas (%d)" % vistas)
	_ok(bien, "C: solo cae en salas con puerta al este o, reflejada, al oeste %s" % detalle)
	_ok(refl > 0 and refl < vistas, "C: unas veces normal y otras reflejada (%d de %d reflejadas)" % [refl, vistas])
	# Con `; espejo no`: solo al este.
	Catalogo.todos().erase("prueba_entrada_e")
	_meter("prueba_entrada_e_no", PLANTILLA_E.replace("prueba_entrada_e", "prueba_entrada_e_no") + "; espejo no\n")
	var bien2: bool = true
	var vistas2: int = 0
	for semilla in range(1, 31):
		var g2: RefCounted = Generador.new()
		var m2: Dictionary = g2.generar({"algoritmo": "pagina", "semilla": semilla, "v": 2, "puzles": 6, "kit": "pruebas", "n_salas": 9, "estilo": "cueva"})
		for sid in m2["puzles"]:
			if String(m2["puzles"][sid]) == "prueba_entrada_e_no":
				vistas2 += 1
				var s2: Dictionary = g2._sala_por_id(int(sid))
				bien2 = bien2 and g2.lados_de_sala(s2).has("e") and not bool(s2.get("espejo", false))
	_ok(vistas2 > 0 and bien2, "C: con `; espejo no` solo cae en salas con puerta al este (%d)" % vistas2)
	Catalogo.todos().erase("prueba_entrada_e_no")
	# Con v1 la directiva no cuenta (los mapas de siempre no cambian): la plantilla se reparte sin mirar puertas... y no se refleja nunca.
	_meter("prueba_entrada_e", PLANTILLA_E)
	var g3: RefCounted = Generador.new()
	var m3: Dictionary = g3.generar({"algoritmo": "pagina", "semilla": 4, "puzles": 6, "kit": "pruebas", "n_salas": 9, "estilo": "cueva"})
	var ninguna: bool = true
	for sid in m3["espejos"]:
		ninguna = ninguna and not bool(m3["espejos"][sid])
	_ok(ninguna, "C: con v1 no se refleja nada")
	Catalogo.todos().erase("prueba_entrada_e")


# --- D · Pesos -----------------------------------------------------------------------------------------------------------

func _pesos() -> void:
	var ids: Array = []
	for i in range(10):
		var id: String = "prueba_peso_%d" % i
		_meter(id, "; catalogo %s\n; titulo p\n...\n" % id)
		ids.append(id)
	# Con todos los pesos a 1: el orden de siempre (el hash entero).
	var igual: bool = true
	for semilla in range(200):
		var a: Array = Generador._plantillas_por_puntuacion(ids, semilla)
		var b: Array = ids.duplicate()
		b.sort_custom(func(x: Variant, y: Variant) -> bool:
			var hx: int = Generador._h("%d|%s" % [semilla, String(x)])
			var hy: int = Generador._h("%d|%s" % [semilla, String(y)])
			return hx > hy or (hx == hy and String(x) < String(y)))
		igual = igual and a == b
	_ok(igual, "D: con todos los pesos a 1, el orden es el de antes")
	Catalogo.todos()[ids[0]]["peso"] = 2.0
	var gana: Dictionary = {}
	var n: int = 8000
	var antes: Array = []
	for semilla in range(n):
		var w: String = String(Generador._plantillas_por_puntuacion(ids, semilla)[0])
		gana[w] = int(gana.get(w, 0)) + 1
		antes.append(w)
	var otras: float = 0.0
	for id in ids.slice(1):
		otras += float(gana.get(id, 0))
	otras /= 9.0
	var razon: float = float(gana.get(ids[0], 0)) / maxf(1.0, otras)
	_ok(razon > 1.75 and razon < 2.25, "D: peso 2 gana el doble que peso 1 a la larga (%.2f veces, %d semillas)" % [razon, n])
	# Cambiar el peso de la 3: las salas donde ni gana ni ganaba no cambian.
	Catalogo.todos()[ids[3]]["peso"] = 3.0
	var ajenas: bool = true
	var cambian: int = 0
	for semilla in range(n):
		var w2: String = String(Generador._plantillas_por_puntuacion(ids, semilla)[0])
		if w2 != antes[semilla]:
			cambian += 1
			ajenas = ajenas and (w2 == ids[3] or antes[semilla] == ids[3])
	_ok(ajenas and cambian > 0, "D: cambiar el peso de una plantilla solo cambia las salas donde gana o ganaba (%d cambian)" % cambian)
	for id in ids:
		Catalogo.todos().erase(id)


# --- E · Dificultad ------------------------------------------------------------------------------------------------------

func _dificultad() -> void:
	var d1: Dictionary = _meter("prueba_dif_1", "; catalogo prueba_dif_1\n; dificultad 1\n...\n")
	var d3: Dictionary = _meter("prueba_dif_3", "; catalogo prueba_dif_3\n; dificultad 3\n...\n")
	var d5: Dictionary = _meter("prueba_dif_5", "; catalogo prueba_dif_5\n; dificultad 5\n...\n")
	var d0: Dictionary = _meter("prueba_dif_0", "; catalogo prueba_dif_0\n...\n")
	_ok(int(d3["dificultad"]) == 3 and int(d0["dificultad"]) == 0, "E: `; dificultad` se lee (3; sin la línea, 0)")
	var g: RefCounted = Generador.new()
	g.generar(_par(1, {"dificultad": [2, 4]}))
	_ok(not g._vale_plantilla(d1) and g._vale_plantilla(d3) and not g._vale_plantilla(d5) and g._vale_plantilla(d0), "E: filtro global [2, 4]: pasa la 3 y la que no declara")
	g.generar(_par(1, {"dificultad": [2, 4], "solo_con_dificultad": true}))
	_ok(g._vale_plantilla(d3) and not g._vale_plantilla(d0), "E: con `solo_con_dificultad`, la que no declara no pasa")
	g.generar(_par(1, {"dificultad": 5}))
	_ok(g._vale_plantilla(d5) and not g._vale_plantilla(d3), "E: filtro global con un número (5)")
	var p1: Dictionary = _par(1, {"dificultad": [2, 4]})
	p1.erase("v")
	g.generar(p1)
	_ok(g._vale_plantilla(d1), "E: con v1 el filtro global no cuenta")
	# Nodo de la receta.
	g.generar(_par(1))
	var c3: Array = g._rec_candidatas_filtro({"i": 0, "filtro": {"dificultad": 3}}, {})
	_ok(c3.has("prueba_dif_3") and c3.has("prueba_dif_0") and not c3.has("prueba_dif_1") and not c3.has("prueba_dif_5"), "E: filtro de nodo {dificultad: 3}")
	var c24: Array = g._rec_candidatas_filtro({"i": 0, "filtro": {"dificultad": [4, 5], "solo_con_dificultad": true}}, {})
	_ok(c24.has("prueba_dif_5") and not c24.has("prueba_dif_0") and not c24.has("prueba_dif_3"), "E: filtro de nodo [4, 5] solo con dificultad")
	var rec: Dictionary = {"nodos": [{"id": "i", "tipo": "inicio"}, {"id": "p", "tipo": "puzle", "filtro": {"dificultad": [2, 3]}}], "uniones": [{"de": "i", "a": "p"}]}
	var an: Dictionary = Generador.analizar_receta(rec)
	_ok(bool(an["valida"]) and not str(an["avisos"]).contains("dificultad"), "E: la receta con dificultad ya no avisa")
	rec["nodos"][1]["filtro"] = {"dificultad": "difícil"}
	_ok(not bool(Generador.analizar_receta(rec)["valida"]), "E: una dificultad que no es número ni rango es un error de la receta")
	for id in ["prueba_dif_1", "prueba_dif_3", "prueba_dif_5", "prueba_dif_0"]:
		Catalogo.todos().erase(id)


# --- F · Alternativas -----------------------------------------------------------------------------------------------------

func _alternativas() -> void:
	var probadas: int = 0
	for semilla in [2, 5]:
		var par: Dictionary = {"algoritmo": "pagina", "semilla": semilla, "v": 2, "puzles": 3, "kit": "pruebas", "n_salas": 8, "estilo": "cueva"}
		var g: RefCounted = Generador.new()
		var m: Dictionary = g.generar(par)
		var puestos: Dictionary = m["puzles"]
		if puestos.size() < 2:
			continue
		var sid: int = int(puestos.keys()[0])
		var det: Array = g.alternativas_detalle(sid)
		var para: Array = g.alternativas_para(sid)
		var libres: Array = []
		var usadas_bien: bool = true
		var campos: bool = true
		for d in det:
			campos = campos and (d as Dictionary).has_all(["id", "titulo", "validacion", "tipo", "dificultad", "tam", "espejo", "necesita", "usada_en"])
			if int(d["usada_en"]) < 0:
				libres.append(String(d["id"]))
			else:
				usadas_bien = usadas_bien and String(puestos.get(int(d["usada_en"]), "")) == String(d["id"]) and int(d["usada_en"]) != sid
		_ok(not det.is_empty() and campos, "F s%d: alternativas_detalle da %d plantillas con todos sus campos" % [semilla, det.size()])
		_ok(libres == para, "F s%d: alternativas_para es alternativas_detalle sin las usadas" % semilla)
		_ok(usadas_bien, "F s%d: `usada_en` señala la sala que de verdad la lleva" % semilla)
		var otras_usadas: Array = []
		for k in puestos:
			if int(k) != sid:
				otras_usadas.append(String(puestos[k]))
		var ninguna_usada: bool = true
		for id in para:
			ninguna_usada = ninguna_usada and not otras_usadas.has(id)
		_ok(ninguna_usada, "F s%d: alternativas_para no da ninguna que ya use otra sala" % semilla)
		# Las tres primeras caben de verdad (puestas a mano en esa sala).
		var caben: bool = true
		for id in para.slice(0, 3):
			var m2: Dictionary = Generador.new().generar(par, {}, {}, {sid: id})
			caben = caben and String((m2["puzles"] as Dictionary).get(sid, "")) == String(id)
			if String((m2["puzles"] as Dictionary).get(sid, "")) == String(id):
				caben = caben and bool((m2["espejos"] as Dictionary).get(sid, false)) == bool(det[det.map(func(d): return d["id"]).find(id)]["espejo"])
		_ok(caben, "F s%d: las primeras alternativas caben de verdad en la sala (y con el espejo anunciado)" % semilla)
		# Y en el orden de la puntuación estable.
		var orden: Array = Generador._plantillas_por_puntuacion(det.map(func(d): return d["id"]), g._semilla_sala("puzles", sid))
		_ok(orden == det.map(func(d): return d["id"]), "F s%d: ordenadas por la puntuación estable" % semilla)
		probadas += 1
	_ok(probadas > 0, "F: se han podido probar las alternativas")


# --- G · analizar_texto --------------------------------------------------------------------------------------------------

func _analizar() -> void:
	var buena: String = "; catalogo prueba_buena\n; titulo Buena\n; tipo premio\n; dificultad 2\n; peso 1.5\n; espejo auto\n#.#\n...\n; pieza cofre cofre 1 1 da=oro:10\n; puzle abre cuando=cofre.abierto hace=flag.poner($NIVEL.$ID.hecho)\n"
	var a: Dictionary = Catalogo.analizar_texto(buena)
	_ok((a["errores"] as PackedStringArray).is_empty() and (a["avisos"] as PackedStringArray).is_empty(), "G: una plantilla buena no da nada %s %s" % [str(a["errores"]), str(a["avisos"])])
	_ok(int(a["dificultad"]) == 2 and is_equal_approx(float(a["peso"]), 1.5), "G: devuelve lo mismo que el lector (dificultad, peso)")
	var casos: Array = [
		["símbolo desconocido", "...\n.Q.\n", "AVISO", "símbolo desconocido", 2],
		["filas de ancho desigual", "...\n..\n", "AVISO", "ancho desigual", 2],
		["pieza fuera del plano", "...\n...\n; pieza c cofre 7 1 da=oro:1\n", "ERROR", "fuera del plano", 3],
		["pieza sobre pared", "#..\n...\n; pieza c cofre 0 0 da=oro:1\n", "ERROR", "sobre una pared", 3],
		["id repetido", "...\n...\n; pieza c cofre 0 0 da=oro:1\n; pieza c cofre 1 1 da=oro:1\n", "ERROR", "repetido", 4],
		["regla que cita una pieza que no existe", "...\n; pieza c cofre 0 0 da=oro:1\n; puzle r cuando=nadie.pulsado hace=c.abrir\n", "ERROR", "nadie", 3],
		["tipo de pieza desconocido", "...\n; pieza c cosa 0 0\n", "ERROR", "tipo desconocido", 2],
		["clave inválida", "...\n; pieza c cofre 0 0 da=oro:1 color=rojo\n", "ERROR", "color", 2],
		["directiva desconocida", "; tpo premio\n...\n", "AVISO", "directiva desconocida", 1],
		["valor inválido: tipo", "; tipo raro\n...\n", "ERROR", "tipo raro", 1],
		["valor inválido: dificultad", "; dificultad 9\n...\n", "ERROR", "dificultad", 1],
		["valor inválido: peso", "; peso -1\n...\n", "ERROR", "peso", 1],
		["valor inválido: espejo", "; espejo quizas\n...\n", "ERROR", "espejo", 1],
		["valor inválido: entrada", "; entrada x\n...\n", "ERROR", "entrada", 1],
		["runa que no existe", "; necesita fuego+magia\n...\n", "ERROR", "magia", 1],
		["sin plano", "; catalogo x\n; titulo x\n", "ERROR", "no tiene plano", 0],
		["cofre_salida fuera de suelo", "; cofre_salida 0 0\n#..\n...\n", "ERROR", "cofre_salida", 1],
	]
	for c in casos:
		var r: Dictionary = Catalogo.analizar_texto(String(c[1]))
		var hay: bool = false
		for h in r["hallazgos"]:
			hay = hay or (String(h["gravedad"]) == String(c[2]) and String(h["texto"]).contains(String(c[3])) and int(h["linea"]) == int(c[4]))
		_ok(hay, "G: %s → %s en la línea %d %s" % [c[0], c[2], int(c[4]), str(r["hallazgos"]) if not hay else ""])
	# Un comentario normal no es una directiva desconocida.
	var com: Dictionary = Catalogo.analizar_texto("; La placa va a la izquierda\n; una vez abierta, se queda\n...\n")
	_ok((com["avisos"] as PackedStringArray).is_empty(), "G: los comentarios normales no avisan %s" % str(com["avisos"]))
	# Todas las plantillas del catálogo se pueden analizar (sin reventar).
	var n: int = 0
	for id in Catalogo.todos():
		if Catalogo.analizar_texto(Catalogo.texto_de(String(id))).has("hallazgos"):
			n += 1
	_ok(n == Catalogo.todos().size(), "G: se analizan las %d plantillas del catálogo" % n)
	_ok(Catalogo.texto_de("braseros_premio").contains("; catalogo braseros_premio"), "G: texto_de da el .txt tal cual")


# --- H · guardar ------------------------------------------------------------------------------------------------------------

func _guardar() -> void:
	var dir: String = "user://prueba_plantillas_%d/" % Time.get_ticks_usec()
	var copias: String = dir + "copias/"
	DirAccess.make_dir_recursive_absolute(dir)
	var antes_c: String = Catalogo.carpeta
	var antes_k: String = Catalogo.dir_copias
	Catalogo.carpeta = dir
	Catalogo.dir_copias = copias
	var v1: String = "; catalogo tmp_guardar\n; titulo Primera\n...\n...\n"
	var f: FileAccess = FileAccess.open(dir + "tmp_guardar.txt", FileAccess.WRITE)
	f.store_string(v1)
	f.close()
	Catalogo.recargar()
	_ok(Catalogo.todos().has("tmp_guardar") and Catalogo.todos().size() == 1, "H: el catálogo de prueba está en la carpeta temporal")
	var r: String = Catalogo.guardar("tmp_guardar", v1.replace("Primera", "Segunda"))
	_ok(r == "", "H: guardar una plantilla buena (%s)" % r)
	_ok(String(Catalogo.todos()["tmp_guardar"]["titulo"]) == "Segunda", "H: tras guardar, el catálogo está recargado")
	var hay_copia: bool = false
	for fc in DirAccess.get_files_at(copias):
		hay_copia = hay_copia or FileAccess.get_file_as_string(copias + fc) == v1
	_ok(hay_copia, "H: guarda copia de la versión anterior")
	var mala: String = "; catalogo tmp_guardar\n; titulo Tercera\n; tipo raro\n...\n"
	var r2: String = Catalogo.guardar("tmp_guardar", mala)
	_ok(r2 != "" and r2.contains("tipo") and FileAccess.get_file_as_string(dir + "tmp_guardar.txt").contains("Segunda"), "H: con errores no escribe y dice el primero (%s)" % r2)
	_ok(Catalogo.guardar("tmp_guardar", v1.replace("tmp_guardar", "otro")) != "", "H: un `; catalogo` que dice otro id no se guarda")
	_ok(Catalogo.guardar("tmp guardar", v1) != "", "H: un id con espacios no se guarda")
	_ok(Catalogo.guardar("tmp_nueva", "; catalogo tmp_nueva\n...\n") == "" and Catalogo.todos().has("tmp_nueva"), "H: guardar una plantilla nueva (sin copia: no había anterior)")
	# Limpiar y volver al catálogo de verdad.
	for fc in DirAccess.get_files_at(copias):
		DirAccess.remove_absolute(copias + fc)
	DirAccess.remove_absolute(copias)
	for fc in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + fc)
	DirAccess.remove_absolute(dir)
	Catalogo.carpeta = antes_c
	Catalogo.dir_copias = antes_k
	Catalogo.recargar()
	_ok(Catalogo.todos().size() > 50 and not Catalogo.todos().has("tmp_guardar"), "H: el catálogo de verdad vuelve, sin tocar")


# --- I · mapa_de_plantilla ---------------------------------------------------------------------------------------------------

func _mapa_de_plantilla() -> void:
	var cat: Dictionary = Catalogo.todos()
	var ids: Array = cat.keys()
	ids.sort()
	var por_tipo: Dictionary = {}
	for cid in ids:
		var e: Dictionary = cat[cid]
		var tipo: String = String(e["tipo"])
		if Catalogo.es_lugar(e) or bool(e["solo_mano"]) or (por_tipo.get(tipo, []) as Array).size() >= 2:
			continue
		if not por_tipo.has(tipo):
			por_tipo[tipo] = []
		(por_tipo[tipo] as Array).append(String(cid))
	for tipo in por_tipo:
		for cid in por_tipo[tipo]:
			var m: Dictionary = Generador.new().mapa_de_plantilla(String(cid))
			var info: Dictionary = m["plantilla"]
			var val: PackedStringArray = Exportador.validar(m)
			_ok(int(info["sala"]) >= 0 and String((m["puzles"] as Dictionary).get(int(info["sala"]), "")) == cid and val.is_empty(),
				"I %s (%s): mapa válido con la plantilla en su sala %s %s" % [cid, tipo, String(info["error"]), str(val)])
			if String(tipo) == "salida":
				_ok((m["anadidos"] as Array).size() == 1, "I %s: lleva su cofre común (tipo salida)" % cid)
	# Reflejada, y con otro estilo.
	var mr: Dictionary = Generador.new().mapa_de_plantilla("braseros_premio", {"espejo": true, "estilo": "ruinas", "kit": "demo"})
	_ok(bool(mr["plantilla"]["espejo"]) and Exportador.validar(mr).is_empty() and String(mr["parametros"]["estilo"]) == "ruinas", "I: reflejada y en ruinas")
	# Con un texto en memoria (sin guardar): el catálogo no cambia.
	var texto: String = Catalogo.texto_de("braseros_premio").replace("; catalogo braseros_premio", "; catalogo vista_previa_prueba")
	var n_antes: int = cat.size()
	var mt: Dictionary = Generador.new().mapa_de_plantilla("vista_previa_prueba", {"texto": texto})
	_ok(int(mt["plantilla"]["sala"]) >= 0 and Exportador.validar(mt).is_empty(), "I: con un texto en memoria sale el mapa %s" % String(mt["plantilla"]["error"]))
	_ok(Catalogo.todos().size() == n_antes and not Catalogo.todos().has("vista_previa_prueba"), "I: el catálogo queda como estaba")
	var mm: Dictionary = Generador.new().mapa_de_plantilla("vista_previa_mala", {"texto": "; tipo raro\n...\n"})
	_ok(String(mm["plantilla"]["error"]).contains("errores") and not Exportador.validar(mm).is_empty(), "I: un texto con errores da el motivo y no se exporta")
	var mn: Dictionary = Generador.new().mapa_de_plantilla("no_existe_esta")
	_ok(int(mn["plantilla"]["sala"]) == -1 and not (mn["errores"] as PackedStringArray).is_empty(), "I: una plantilla que no existe da el motivo")

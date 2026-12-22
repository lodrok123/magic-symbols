extends SceneTree
## Prueba de los RETOQUES MENORES y las FACETAS del generador (3/12/2026, docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md, pasos 4 y 5), sin ventana y sin
## escribir nada en el repo (la copia de la hoja y del catálogo va a user://):
##   godot --headless --path . --script res://herramientas/prueba_generador_retoques.gd
## A · Pieza de puzle (`piezas_mano`): mover dentro de su sala y cambiar claves; guardado, exportado y vuelto a abrir; con el plano fijado y otra tirada de
##     enemigos; clave o valor fuera del esquema de escenas/puzle.gd, fuera de su sala o rompiendo un área (rieles) se rechaza con motivo; una cita `de=` de la
##     misma plantilla sigue a la pieza; si su puzle desaparece, a `huerfanos`.
## B · Quitar (`quitados`): jarrón, enemigo, sitio de recolectable; el último enemigo de un vigía, un cerrojo o una pieza no; huérfano si ya no está.
## C · Premios (`premios`): tesoro, llave y épico de campamento; premio no admitido, cofre de plantilla y cofre que ya no está van a `huerfanos`.
## D · Pincel de terreno (`g R , v` en `retoques`): manda sobre el terreno automático y sobre el suelo del bosque; con algo encima, huérfano.
## E · Nombres de sala (`nombres_salas`, y `titulos_claros` de los mapas viejos): rótulo al entrar; sala que no existe, huérfano.
## F · `origen_de` y `enlaces_de` en un caso de cada clase.
## G · Facetas del catálogo: familia de plantillas comprobadas a mano, elementos, bioma, dificultad; `valores_de_faceta` cuenta todas.
## H · `tools/validacion_puzles.py sincronizar` sobre una COPIA: escribe dificultad y bioma y no cambia ninguna otra línea.

const Gen = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
## El mapa de casi todas las pruebas: salas, v2, tres puzles repartidos, tesoro con llave, vigías.
const BASE: Dictionary = {"algoritmo": "salas", "semilla": 7, "v": 2, "puzles": 3, "ancho": 50, "alto": 40, "nombre": "PruebaRetoques"}
const ENEMIGOS: Array[String] = ["guerrero", "arquero", "limo", "golem", "chaman", "mouro"]

var _fallos: int = 0
var _hechas: int = 0


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	_a_piezas()
	_b_quitados()
	_c_premios()
	_d_pincel()
	_e_nombres()
	_f_origen_y_enlaces()
	_g_facetas()
	_h_sincronizar()
	print("%d comprobaciones en %d ms" % [_hechas, Time.get_ticks_msec() - t0])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _ok(cond: bool, que: String, detalle: String = "") -> void:
	_hechas += 1
	if cond:
		print("OK " + que)
	else:
		_fallos += 1
		print("FALLO " + que + ("" if detalle == "" else " · " + detalle))


func _gen(par: Dictionary, retoques: Dictionary = {}, puzles_mano: Dictionary = {}, movidos: Dictionary = {}, anadidos: Array = [], plano: Dictionary = {}) -> Array:
	var g: RefCounted = Gen.new()
	var m: Dictionary = g.generar(par.duplicate(true), retoques, {}, puzles_mano, movidos, anadidos, [], plano)
	return [g, m]


func _con(extra: Dictionary, base: Dictionary = BASE) -> Dictionary:
	var par: Dictionary = base.duplicate(true)
	par.merge(extra.duplicate(true), true)
	return par


## Guardar y volver a abrir: el .txt exportado, leído con todo lo que guarda. [mapa leído, ¿el texto vuelve igual?]
func _ida_y_vuelta(m: Dictionary) -> Array:
	var texto: String = Exportador.texto_mapa(m)
	var m2: Dictionary = Exportador.generar_desde_texto(texto)
	return [m2, not m2.is_empty() and Exportador._sin_fecha(Exportador.texto_mapa(m2)) == Exportador._sin_fecha(texto), texto]


## Con el plano fijado (el de `g`) y otra tirada de los enemigos.
func _otra_tirada(g: RefCounted, par: Dictionary, retoques: Dictionary = {}, puzles_mano: Dictionary = {}) -> Array:
	var p2: Dictionary = par.duplicate(true)
	p2["semillas"] = {"enemigos": 11}
	return _gen(p2, retoques, puzles_mano, {}, [], g.foto_plano())


func _linea(m: Dictionary, id: String) -> PackedStringArray:
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[1] == id:
			return t
	return PackedStringArray()


func _en(t: PackedStringArray) -> Vector2i:
	return Vector2i(t[3].to_int(), t[4].to_int()) if t.size() >= 5 else Vector2i(-1, -1)


func _clave(t: PackedStringArray, k: String) -> String:
	for i in range(5, t.size()):
		if t[i].begins_with(k + "="):
			return t[i].substr(k.length() + 1)
	return ""


func _huerfano(m: Dictionary, tipo: String, clave: String, trozo: String = "") -> Dictionary:
	for h in m["huerfanos"]:
		if String(h["tipo"]) == tipo and String(h["clave"]) == clave and (trozo == "" or String(h["motivo"]).contains(trozo)):
			return h
	return {}


func _letra(m: Dictionary, c: Vector2i) -> String:
	return String((m["filas"] as PackedStringArray)[c.y])[c.x]


## Casillas de suelo liso (`.`) dentro de `r` sin objeto ni pieza encima, de la más cercana a `cerca` a la más lejana.
func _libres(m: Dictionary, r: Rect2i, cerca: Vector2i) -> Array:
	var tomadas: Dictionary = {}
	for o in m["objetos"]:
		tomadas[o["c"]] = true
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza":
			tomadas[Vector2i(t[3].to_int(), t[4].to_int())] = true
	var res: Array = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c: Vector2i = Vector2i(x, y)
			if _letra(m, c) == "." and not tomadas.has(c):
				res.append(c)
	res.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - cerca).length_squared() < (b - cerca).length_squared())
	return res


func _rect_sala(m: Dictionary, sid: int) -> Rect2i:
	for s in m["salas"]:
		if int(s["id"]) == sid:
			return s["rect"]
	return Rect2i()


## Una sala libre del mapa base donde cabe la plantilla `cid` (de `alternativas_para`). -1 si ninguna.
func _sala_para(g: RefCounted, m: Dictionary, cid: String, menos: Array = []) -> int:
	for s in m["salas"]:
		var sid: int = int(s["id"])
		if String(s["rol"]) == "" and not menos.has(sid) and (g.alternativas_para(sid) as Array).has(cid):
			return sid
	return -1


# =====================================================================================================================

func _a_piezas() -> void:
	var r0: Array = _gen(BASE)
	var g0: RefCounted = r0[0]
	var m0: Dictionary = r0[1]
	_ok((m0["errores"] as PackedStringArray).is_empty() and (m0["huerfanos"] as Array).is_empty(), "A0 el mapa base sale sin errores ni huérfanos")
	# Una placa de un puzle repartido.
	var pid: String = ""
	for l in m0["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[1].begins_with("cats") and t[2] == "pulsador":
			pid = t[1]
			break
	_ok(pid != "", "A0 hay una placa de puzle para retocar (%s)" % pid)
	if pid == "":
		return
	var info: Dictionary = g0.claves_de_pieza(pid)
	_ok(String(info.get("tipo", "")) == "pulsador" and (info["esquema"] as Dictionary).has("peso") and bool(info["retocable"]),
		"A1 claves_de_pieza da tipo, claves y el esquema de escenas/puzle.gd: %s" % str(info.get("esquema", {})))
	var de: Vector2i = info["en"]
	var sid: int = int(info["sala"])
	var libres: Array = _libres(m0, _rect_sala(m0, sid), de)
	_ok(not libres.is_empty(), "A1 hay sitio libre en la sala %d" % sid)
	if libres.is_empty():
		return
	var a: Vector2i = libres[0]
	var pm: Dictionary = {pid: {"en": [a.x, a.y], "claves": {"peso": 2}}}
	var r1: Array = _gen(_con({"piezas_mano": pm}))
	var g1: RefCounted = r1[0]
	var m1: Dictionary = r1[1]
	var t1: PackedStringArray = _linea(m1, pid)
	_ok(_en(t1) == a and _clave(t1, "peso") == "2" and (m1["piezas_hechas"] as Dictionary).has(pid) and _huerfano(m1, "pieza", pid).is_empty(),
		"A2 la pieza se mueve de %s a %s y lleva peso=2" % [de, a], " ".join(t1))
	_ok(g1.origen_de(pid) == "a mano: pieza retocada", "A2 origen_de(pieza retocada) = «%s»" % g1.origen_de(pid))
	var iv: Array = _ida_y_vuelta(m1)
	var t2: PackedStringArray = _linea(iv[0], pid)
	_ok(bool(iv[1]) and _en(t2) == a and _clave(t2, "peso") == "2" and String(iv[2]).contains("\"piezas_mano\""), "A3 guardado y vuelto a abrir: igual (texto idéntico)")
	var r3: Array = _otra_tirada(g1, _con({"piezas_mano": pm}))
	var t3: PackedStringArray = _linea(r3[1], pid)
	_ok(_en(t3) == a and _clave(t3, "peso") == "2", "A4 con el plano fijado y otra tirada de enemigos sigue retocada")
	# Rechazos con motivo.
	var r4: Array = _gen(_con({"piezas_mano": {pid: {"claves": {"nada": "1"}}}}))
	_ok(not _huerfano(r4[1], "pieza", pid, "no tiene la clave").is_empty() and _clave(_linea(r4[1], pid), "nada") == "", "A5 una clave que la pieza no tiene se rechaza",
		str(r4[1]["huerfanos"]))
	var r5: Array = _gen(_con({"piezas_mano": {pid: {"claves": {"modo": "lava"}}}}))
	_ok(not _huerfano(r5[1], "pieza", pid, "tiene que ser uno de").is_empty() and _clave(_linea(r5[1], pid), "modo") != "lava", "A5 un valor fuera de su lista se rechaza",
		str(r5[1]["huerfanos"]))
	var r6: Array = _gen(_con({"piezas_mano": {pid: {"en": [1, 1]}}}))
	_ok(not _huerfano(r6[1], "pieza", pid, "fuera de su sala").is_empty() and _en(_linea(r6[1], pid)) == de, "A6 fuera de su sala se rechaza y la pieza se queda", str(r6[1]["huerfanos"]))
	# Un área que no la seguiría: la vagoneta y sus rieles.
	var sv: int = _sala_para(g0, m0, "vagoneta_curva")
	_ok(sv >= 0, "A7 la vagoneta de la curva cabe en alguna sala (%d)" % sv)
	if sv >= 0:
		var ra: Array = _gen(BASE, {}, {sv: "vagoneta_curva"})
		var vid: String = "cats%d_vag" % sv
		var tv: PackedStringArray = _linea(ra[1], vid)
		var fuera: Array = _libres(ra[1], _rect_sala(ra[1], sv), _en(tv)).filter(func(c: Vector2i) -> bool: return c.y != _en(tv).y and c.x != _en(tv).x)
		if not tv.is_empty() and not fuera.is_empty():
			var fc: Vector2i = fuera[0]
			var rb: Array = _gen(_con({"piezas_mano": {vid: {"en": [fc.x, fc.y]}}}), {}, {sv: "vagoneta_curva"})
			_ok(not _huerfano(rb[1], "pieza", vid, "rieles").is_empty() and _en(_linea(rb[1], vid)) == _en(tv), "A7 sacar la vagoneta de sus rieles se rechaza con motivo",
				str(rb[1]["huerfanos"]))
		else:
			_ok(false, "A7 vagoneta puesta y sitio fuera de sus rieles", " ".join(tv))
	# Una cita que la sigue: el contador del relé cita a los braseros `a` y `d`.
	var sr: int = _sala_para(g0, m0, "rele_braseros", [sv])
	_ok(sr >= 0, "A8 el relé de braseros cabe en alguna sala (%d)" % sr)
	if sr >= 0:
		var rc: Array = _gen(BASE, {}, {sr: "rele_braseros"})
		var aid: String = "cats%d_a" % sr
		var ta: PackedStringArray = _linea(rc[1], aid)
		var viejo: Vector2i = _en(ta)
		var sitio: Array = _libres(rc[1], _rect_sala(rc[1], sr), viejo + Vector2i(0, 1))
		if not ta.is_empty() and not sitio.is_empty():
			var nuevo: Vector2i = sitio[0]
			var rd: Array = _gen(_con({"piezas_mano": {aid: {"en": [nuevo.x, nuevo.y]}}}), {}, {sr: "rele_braseros"})
			var de_txt: String = _clave(_linea(rd[1], "cats%d_luces" % sr), "de")
			_ok(_en(_linea(rd[1], aid)) == nuevo and de_txt.contains("%d,%d" % [nuevo.x, nuevo.y]) and not de_txt.contains("%d,%d" % [viejo.x, viejo.y]),
				"A8 el contador del relé sigue al brasero movido (de=%s)" % de_txt, str(rd[1]["huerfanos"]))
			_ok(_letra(rd[1], nuevo) == "T" and _letra(rd[1], viejo) != "T", "A8 la T del brasero va con su pieza")
		else:
			_ok(false, "A8 relé puesto y sitio libre", " ".join(ta))
	# Su puzle desaparece (la sala, vacía): huérfano.
	var r7: Array = _gen(_con({"piezas_mano": pm, "salas_vacias": [sid]}))
	_ok(not _huerfano(r7[1], "pieza", pid, "ya no está").is_empty(), "A9 con la sala vacía, el retoque de la pieza va a huérfanos", str(r7[1]["huerfanos"]))
	# Sin claves nuevas, el mapa no cambia (lo vigila también prueba_generador_regresion).
	var r8: Array = _gen(_con({"piezas_mano": {}, "quitados": [], "premios": {}, "nombres_salas": {}}))
	_ok(Exportador._sin_fecha(Exportador.texto_mapa(r8[1])) == Exportador._sin_fecha(Exportador.texto_mapa(m0)), "A10 con las claves vacías el texto es el de siempre")


func _b_quitados() -> void:
	var r0: Array = _gen(BASE)
	var g0: RefCounted = r0[0]
	var m0: Dictionary = r0[1]
	# Las áreas de los vigías: un enemigo dentro no es «suelto».
	var areas: Array = []
	for l in m0["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] == "vigia":
			areas.append([t[1], Gen._celdas_txt(_clave(t, "de"))])
	var jarron: Dictionary = {}
	var suelto: Dictionary = {}
	var vigiados: Array = []
	for o in m0["objetos"]:
		if String(o["tipo"]) == "jarron" and jarron.is_empty():
			jarron = o
		if ENEMIGOS.has(String(o["tipo"])):
			var dentro: bool = false
			for ar in areas:
				dentro = dentro or (ar[1] as Array).has(o["c"])
			if not dentro and suelto.is_empty():
				suelto = o
	for ar in areas:
		var en_area: Array = (m0["objetos"] as Array).filter(func(o: Dictionary) -> bool: return ENEMIGOS.has(String(o["tipo"])) and (ar[1] as Array).has(o["c"]) and String(g0.id_estable(o)).contains(":"))          # los que pone el generador («x,y:tipo»); los de una plantilla de puzle llevan su id y no se quitan sueltos
		if en_area.size() >= 2 and vigiados.is_empty():
			vigiados = en_area
	_ok(not jarron.is_empty() and not suelto.is_empty() and not vigiados.is_empty(), "B0 hay un jarrón, un enemigo suelto y un vigía con dos o más")
	if jarron.is_empty() or suelto.is_empty() or vigiados.is_empty():
		return
	var jid: String = g0.id_estable(jarron)
	var eid: String = g0.id_estable(suelto)
	var ids_v: Array = vigiados.map(func(o: Dictionary) -> String: return g0.id_estable(o))
	var quit: Array = [jid, eid] + ids_v + ["11,6:cerrojo", "cats3_placa", "99,99:jarron"]
	var r1: Array = _gen(_con({"quitados": quit}))
	var g1: RefCounted = r1[0]
	var m1: Dictionary = r1[1]
	var jc: Vector2i = jarron["c"]
	var hay_linea_jarron: bool = false
	for l in m1["lineas"]:
		hay_linea_jarron = hay_linea_jarron or (String(l).contains(" jarron %d %d " % [jc.x, jc.y]))
	_ok(not hay_linea_jarron and (m1["objetos"] as Array).filter(func(o: Dictionary) -> bool: return (o["c"] as Vector2i) == jc and String(o["tipo"]) == "jarron").is_empty()
		and (m1["quitados_hechos"] as Array).has(jid), "B1 el jarrón %s se quita (dibujo y línea)" % jid)
	_ok(not "WA".contains(_letra(m1, suelto["c"])) and (m1["quitados_hechos"] as Array).has(eid), "B2 el enemigo suelto %s se quita (letra «%s»)" % [eid, _letra(m1, suelto["c"])])
	var ult: String = String(ids_v.back())
	_ok(not _huerfano(m1, "quitado", ult, "último enemigo").is_empty() and (m1["quitados_hechos"] as Array).has(String(ids_v[0])),
		"B3 del vigía se quitan todos menos el último (%s se rechaza)" % ult, str(m1["huerfanos"]))
	_ok(not _huerfano(m1, "quitado", "11,6:cerrojo", "no se puede quitar").is_empty() and not _huerfano(m1, "quitado", "cats3_placa").is_empty(),
		"B4 un cerrojo y una pieza de puzle no se quitan (huérfanos con motivo)")
	_ok(not _huerfano(m1, "quitado", "99,99:jarron", "ya no hay").is_empty(), "B4 lo que no está va a huérfanos")
	_ok(g1.origen_de(jid) == "a mano: quitado" and g0.origen_de(jid) == "automático", "B5 origen_de del jarrón: automático y, quitado, «a mano: quitado»")
	var iv: Array = _ida_y_vuelta(m1)
	_ok(bool(iv[1]) and ((iv[0] as Dictionary)["quitados_hechos"] as Array).has(jid), "B6 guardado y vuelto a abrir: igual")
	var r2: Array = _otra_tirada(g1, _con({"quitados": [jid]}))
	_ok(((r2[1] as Dictionary)["quitados_hechos"] as Array).has(jid), "B7 con el plano fijado y otra tirada de enemigos el jarrón sigue quitado")
	var sj: int = g0.sala_en(jc)
	var r3: Array = _gen(_con({"quitados": [jid], "salas_vacias": [sj]}))
	_ok(not _huerfano(r3[1], "quitado", jid).is_empty(), "B8 con su sala vacía, el jarrón quitado va a huérfanos")
	# Un sitio de recolectable.
	var pr: Dictionary = _con({"recolectables": 1.0})
	var r4: Array = _gen(pr)
	var rec: Dictionary = {}
	for o in r4[1]["objetos"]:
		if String(o["tipo"]) == "recolectable":
			rec = o
			break
	_ok(not rec.is_empty(), "B9 el mapa con recolectables tiene sitios")
	if not rec.is_empty():
		var rid: String = r4[0].id_estable(rec)
		var r5: Array = _gen(_con({"quitados": [rid]}, pr))
		var txt: String = "%d,%d" % [(rec["c"] as Vector2i).x, (rec["c"] as Vector2i).y]
		var sigue: bool = false
		for l in r5[1]["lineas"]:
			sigue = sigue or (String(l).contains("zona_recolectables") and (String(l).contains("sitios=" + txt + "+") or String(l).contains("+" + txt + "+") or String(l).ends_with("+" + txt) or String(l).ends_with("=" + txt)))
		_ok(not sigue and ((r5[1] as Dictionary)["quitados_hechos"] as Array).has(rid), "B9 el sitio %s sale de su zona de recolectables" % rid)


func _c_premios() -> void:
	var r0: Array = _gen(BASE)
	var g0: RefCounted = r0[0]
	var pos: Array = g0.premios_posibles("tesoro")
	var hay: bool = false
	for d in pos:
		hay = hay or String(d["premio"]) == "oro:30"
	_ok(hay and (g0.premios_posibles("cats3_cofre") as Array).is_empty(), "C1 premios_posibles: el tesoro admite oro:30 (%d premios); un cofre de plantilla, ninguno" % pos.size())
	var pr: Dictionary = {"tesoro": "oro:30", "cofre_llave": "oro:45", "cats3_cofre": "oro:20", "cofre_falso": "oro:20"}
	var r1: Array = _gen(_con({"premios": pr}))
	var m1: Dictionary = r1[1]
	_ok(_clave(_linea(m1, "tesoro"), "da") == "oro:30" and _clave(_linea(m1, "cofre_llave"), "da") == "oro:45", "C2 el tesoro da oro:30 y el cofre de la llave oro:45")
	_ok(r1[0].origen_de("tesoro") == "a mano: premio", "C2 origen_de(tesoro) = «a mano: premio»")
	_ok(not _huerfano(m1, "premio", "cats3_cofre", "plantilla").is_empty() and not _huerfano(m1, "premio", "cofre_falso", "ya no está").is_empty(),
		"C3 cofre de plantilla y cofre que no está: huérfanos con motivo")
	var r2: Array = _gen(_con({"premios": {"tesoro": "nada:1"}}))
	_ok(not _huerfano(r2[1], "premio", "tesoro", "no es un premio").is_empty() and _clave(_linea(r2[1], "tesoro"), "da") == "oro:60+pocion:1", "C4 un premio que no está en la lista se rechaza")
	var iv: Array = _ida_y_vuelta(m1)
	_ok(bool(iv[1]) and _clave(_linea(iv[0], "tesoro"), "da") == "oro:30", "C5 guardado y vuelto a abrir: igual")
	var r3: Array = _otra_tirada(r1[0], _con({"premios": pr}))
	_ok(_clave(_linea(r3[1], "tesoro"), "da") == "oro:30", "C6 con el plano fijado y otra tirada sigue")
	var r4: Array = _gen(_con({"premios": {"tesoro": "oro:30"}, "tesoro": false}))
	_ok(not _huerfano(r4[1], "premio", "tesoro").is_empty(), "C7 sin tesoro, su premio va a huérfanos")
	# El épico de un campamento.
	var pc: Dictionary = _con({"campamentos": 1, "semilla": 4, "ancho": 60, "alto": 50})
	var r5: Array = _gen(pc)
	var ep: Array = r5[0].premios_posibles("camp1_cofre")
	if ep.is_empty():
		_ok(false, "C8 el mapa de prueba tiene campamento con cofre épico (camp1_cofre)")
		return
	var otro: String = ""
	for d in ep:
		if String(d["premio"]) != _clave(_linea(r5[1], "camp1_cofre"), "da"):
			otro = String(d["premio"])
	var r6: Array = _gen(_con({"premios": {"camp1_cofre": otro}}, pc))
	_ok(_clave(_linea(r6[1], "camp1_cofre"), "da") == otro, "C8 el cofre épico del campamento da «%s»" % otro)


func _d_pincel() -> void:
	var r0: Array = _gen(BASE)
	var m0: Dictionary = r0[1]
	var pasillo: Vector2i = Vector2i(-1, -1)
	var sala: Vector2i = Vector2i(-1, -1)
	var muro: Vector2i = Vector2i(-1, -1)
	var ini: Vector2i = m0["inicio"]
	var filas: PackedStringArray = m0["filas"]
	for y in range(2, filas.size() - 2):
		for x in range(2, filas[y].length() - 2):
			var c: Vector2i = Vector2i(x, y)
			var l: String = filas[y][x]
			if l == "g" and pasillo.x < 0:
				pasillo = c
			elif l == "." and sala.x < 0 and _libres(m0, Rect2i(c, Vector2i.ONE), c).size() == 1:
				sala = c
			elif l == "#" and muro.x < 0 and filas[y][x - 1] == "#" and filas[y][x + 1] == "." and filas[y - 1][x] == "#" and filas[y + 1][x] == "#":
				muro = c
	_ok(pasillo.x >= 0 and sala.x >= 0 and muro.x >= 0, "D0 hay pasillo con tierra, suelo de sala y un muro junto a suelo")
	var ret: Dictionary = {pasillo: "R", sala: ",", muro: "v", ini: "g"}
	var r1: Array = _gen(BASE, ret)
	var m1: Dictionary = r1[1]
	_ok(_letra(m1, pasillo) == "R" and _letra(m1, sala) == "," and _letra(m1, muro) == "v", "D1 losa sobre el camino automático, hierba en la sala y hierba alta sobre un muro (%s %s %s)" % [
		_letra(m1, pasillo), _letra(m1, sala), _letra(m1, muro)])
	_ok(not _huerfano(m1, "pincel", "%d,%d" % [ini.x, ini.y], "algo encima").is_empty() and _letra(m1, ini) == "S", "D2 pintar sobre la S: huérfano y la S se queda")
	_ok(r1[0].origen_de(sala) == "a mano: pincel" and r0[0].origen_de(sala) == "automático", "D3 origen_de(casilla pintada) = «a mano: pincel»")
	var iv: Array = _ida_y_vuelta(m1)
	_ok(bool(iv[1]) and _letra(iv[0], sala) == "," and _letra(iv[0], pasillo) == "R" and String(iv[2]).contains("%d,%d," % [sala.x, sala.y]), "D4 guardado y vuelto a abrir: igual")
	var r2: Array = _otra_tirada(r1[0], BASE, ret)
	_ok(_letra(r2[1], sala) == "," and _letra(r2[1], pasillo) == "R", "D5 con el plano fijado y otra tirada sigue pintado")
	# Bosque: el suelo del bosque (hierba, camino) se pinta antes; manda lo pintado a mano.
	var pb: Dictionary = {"algoritmo": "bosque", "semilla": 3, "v": 2, "nombre": "PruebaRetoquesBosque"}
	var rb: Array = _gen(pb)
	var c_b: Vector2i = Vector2i(-1, -1)
	var c_c: Vector2i = Vector2i(-1, -1)
	var fb: PackedStringArray = rb[1]["filas"]
	for y in range(fb.size()):
		for x in range(fb[y].length()):
			if fb[y][x] == "," and c_b.x < 0:
				c_b = Vector2i(x, y)
			elif fb[y][x] == "g" and c_c.x < 0:
				c_c = Vector2i(x, y)
	_ok(c_b.x >= 0 and c_c.x >= 0, "D6 el bosque tiene hierba y camino")
	var rb2: Array = _gen(pb, {c_b: "R", c_c: "v"})
	_ok(_letra(rb2[1], c_b) == "R" and _letra(rb2[1], c_c) == "v", "D6 en el bosque manda el pincel: losa sobre hierba y hierba alta sobre camino")


func _e_nombres() -> void:
	var r0: Array = _gen(BASE)
	var m0: Dictionary = r0[1]
	var sid: int = -1
	for s in m0["salas"]:
		if String(s["rol"]) == "" and sid < 0:
			sid = int(s["id"])
	var r1: Array = _gen(_con({"nombres_salas": {str(sid): "Sala de la guardia", "99": "Sala fantasma"}}))
	var m1: Dictionary = r1[1]
	var zonas: Array = (m1["lineas"] as Array).filter(func(l: String) -> bool: return l.begins_with("; zona ") and l.contains("nombre="))
	_ok(zonas.size() == 1 and String(zonas[0]).contains("rotulo=Sala_de_la_guardia") and String(zonas[0]).contains("nombre=claro_%d" % sid),
		"E1 sin `rotulos_claros`, solo la sala con nombre lleva su rótulo", str(zonas))
	_ok(not _huerfano(m1, "nombre", "99").is_empty() and String((m1["nombres_salas"] as Dictionary).get(sid, "")) == "Sala de la guardia", "E2 la sala 99 no existe: huérfano")
	var r2: Array = _gen(_con({"nombres_salas": {str(sid): "Sala de la guardia"}, "rotulo": false}))
	_ok((r2[1]["lineas"] as Array).filter(func(l: String) -> bool: return l.contains("rotulo=Sala_de")).is_empty(), "E3 un mapa sin rótulo no lleva el de la sala")
	var otra: int = -1
	for s in m0["salas"]:
		if int(s["id"]) != sid and otra < 0:
			otra = int(s["id"])
	var r3: Array = _gen(_con({"rotulos_claros": true, "titulos_claros": "%d=Viejo;%d=Otro" % [sid, otra], "nombres_salas": {str(sid): "Nuevo"}}))
	var txt: String = "\n".join(r3[1]["lineas"])
	_ok(txt.contains("rotulo=Nuevo") and not txt.contains("rotulo=Viejo") and txt.contains("rotulo=Otro"), "E4 `nombres_salas` manda sobre `titulos_claros`, que sigue valiendo para las demás")
	var iv: Array = _ida_y_vuelta(m1)
	_ok(bool(iv[1]) and "\n".join(iv[0]["lineas"]).contains("rotulo=Sala_de_la_guardia"), "E5 guardado y vuelto a abrir: igual")
	_ok(r1[0].origen_de("sala:%d" % sid) == "a mano: nombre", "E6 origen_de(sala con nombre) = «a mano: nombre»")


func _f_origen_y_enlaces() -> void:
	var r0: Array = _gen(BASE)
	var g0: RefCounted = r0[0]
	var m0: Dictionary = r0[1]
	var enem: Dictionary = {}
	for o in m0["objetos"]:
		if String(o["tipo"]) == "guerrero" and enem.is_empty():
			enem = o
	var eid: String = g0.id_estable(enem)
	_ok(g0.origen_de(eid) == "automático" and g0.origen_de(enem["c"]) == "automático", "F1 un goblin del generador: automático (por id y por casilla)")
	var c: Vector2i = enem["c"]
	var libre: Array = _libres(m0, Rect2i(c - Vector2i(3, 3), Vector2i(7, 7)), c)
	var r1: Array = _gen(BASE, {}, {}, {c: libre[0]}, [{"que": "enemigo", "tipo": "limo", "c": libre[1]}])
	var g1: RefCounted = r1[0]
	_ok(g1.origen_de(eid) == "a mano: movido", "F2 movido: «%s»" % g1.origen_de(eid))
	_ok(g1.origen_de("a0") == "a mano: añadido", "F3 añadido: «%s»" % g1.origen_de("a0"))
	var sv: int = _sala_para(g0, m0, "vagoneta_curva")
	var r2: Array = _gen(BASE, {}, {sv: "vagoneta_curva"})
	_ok(r2[0].origen_de("cats%d_vag" % sv) == "a mano: sala (puzle puesto a mano)", "F4 pieza de un puzle puesto a mano: «%s»" % r2[0].origen_de("cats%d_vag" % sv))
	var pf: String = ""
	var sp: int = -1
	for s in m0["salas"]:
		if String(s["rol"]) == "puzle" and sp < 0:
			sp = int(s["id"])
	var r3: Array = _gen(_con({"salas_fijas": {str(sp): g0.fijar_sala(sp)}}))
	_ok(r3[0].origen_de("sala:%d" % sp) == "a mano: sala fijada", "F5 sala fijada: «%s»" % r3[0].origen_de("sala:%d" % sp))
	_ok(g0.origen_de("sala:%d" % sp) == "automático", "F5 la misma sala sin fijar: automático")
	# Receta (si hay alguna guardada).
	var recetas: PackedStringArray = Exportador.recetas()
	if recetas.is_empty():
		print("AVISO F6 no hay recetas guardadas: no se comprueba el origen «receta»")
	else:
		# 5/12: la receta pequeña de ejemplo si está (la primera por orden alfabético es ahora «densa_ruinasAlternativasA», de 30 salas, que no cabe en un mapa de serie).
		var nombre_rec: String = "ejemplo_ruinas" if recetas.has("ejemplo_ruinas") else recetas[0]
		var rr: Array = []
		for semilla in range(1, 30):                   # la primera semilla con la que la receta cabe (si no cabe, no manda y todo es automático)
			rr = _gen({"algoritmo": "recorrido", "semilla": semilla, "receta": Exportador.leer_receta(nombre_rec), "nombre": "PruebaRetoquesReceta"})
			if (rr[1]["errores"] as PackedStringArray).is_empty():
				break
		var de_rec: String = ""
		for nd in rr[0].dependencias()["nodos"]:
			if ["puzle", "lugar", "combate", "tesoro"].has(String(nd["tipo"])) and de_rec == "":
				de_rec = rr[0].origen_de("sala:%d" % int(nd["sala"]))
		_ok(de_rec == "receta", "F6 una sala con papel de la receta («%s»): «%s»" % [nombre_rec, de_rec])
	# Enlaces: un cofre de puzle que aparece al resolverlo, el cofre de la llave, un goblin de una sala con vigía y el puente de una barrera.
	var cofre_ap: String = ""
	for l in m0["lineas"]:
		if String(l).contains(" cofre ") and String(l).contains("aparece_si=flag.") and String(l).contains("; pieza cats") and cofre_ap == "":
			cofre_ap = String(l).split(" ")[2]
	var e1: Array = g0.enlaces_de(cofre_ap)
	_ok(e1.any(func(e: Dictionary) -> bool: return e["sentido"] == "entra" and e["tipo"] == "aparece" and String(e["otro"]).begins_with(cofre_ap.get_slice("_", 0))),
		"F7 enlaces_de(%s): aparece al resolver su puzle" % cofre_ap, str(e1))
	var e2: Array = g0.enlaces_de("cofre_llave")
	_ok(e2.any(func(e: Dictionary) -> bool: return e["sentido"] == "sale" and e["otro"] == "puerta_tesoro" and e["tipo"] == "abre")
		and e2.any(func(e: Dictionary) -> bool: return e["sentido"] == "entra" and String(e["otro"]).begins_with("vigia_")), "F8 cofre de la llave: abre la puerta del tesoro y aparece con su vigía", str(e2))
	var vig: String = ""
	var gob: String = ""
	for l in m0["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] == "vigia" and vig == "":
			var area: Array = Gen._celdas_txt(_clave(t, "de"))
			for o in m0["objetos"]:
				if ENEMIGOS.has(String(o["tipo"])) and area.has(o["c"]) and gob == "":
					vig = t[1]
					gob = g0.id_estable(o)
	var e3: Array = g0.enlaces_de(gob)
	_ok(e3.any(func(e: Dictionary) -> bool: return e["sentido"] == "sale" and e["otro"] == vig and e["tipo"] == "cuenta"), "F9 el goblin %s lo cuenta %s" % [gob, vig], str(e3))
	var puente: String = ""
	for l in m0["lineas"]:
		if String(l).begins_with("; pieza puente_"):
			puente = String(l).split(" ")[2]
	if puente == "":
		print("AVISO F10 el mapa base no tiene barrera de puente")
	else:
		var e4: Array = g0.enlaces_de(puente)
		_ok(e4.any(func(e: Dictionary) -> bool: return e["sentido"] == "entra" and e["tipo"] == "abre" and String(e["otro"]).begins_with("cats")), "F10 %s lo abre un puzle" % puente, str(e4))


func _g_facetas() -> void:
	var cat: Dictionary = Catalogo.todos()
	# Familias comprobadas a mano en los .txt (3/12): sus tipos de pieza y letras.
	var esperadas: Dictionary = {
		"braseros_premio": ["braseros"],                                         # contador + T T T
		"vagoneta_curva": ["placas", "vagonetas"],                               # vagoneta, pulsador, cofre
		"cristal_receptor": ["cristales/receptores"],                            # cristal, veta, receptor
		"emboscada_goblins": ["barriles", "enemigos/combate"],                   # vigía, cerrojo, cofre + W; 5/12: + barril (regla R1, ventaja de escenario)
		"charca_helada": ["agua/cauce"],                                         # sin piezas, ~ en el plano
		"rio_lava": ["lava"],                                                    # lava + R (losa: no da familia)
		"puente_raices": ["agua/cauce", "puentes/cuerdas", "raíces/naturaleza"],  # bancal, puente + ~
		"setas_veneno": ["trampas"],                                             # respiradero, cofre
		"pista_dos_piedras": ["empuje/bloques", "placas", "puertas/rejas"],      # bloque, pulsador, puerta, cofre
		"barril_muro": ["barriles", "muros rompibles"],                          # barril, muro, cofre
		"hielo_pista": ["empuje/bloques", "hielo", "placas"],                    # bloque material=hielo, pulsador
		"muestrario_cueva_kit": ["muestrario"],
	}
	for cid in esperadas:
		if not cat.has(cid):
			_ok(false, "G1 la plantilla %s está en el catálogo" % cid)
			continue
		var fam: Array = (Catalogo.facetas(cat[cid])["familia"] as Array).duplicate()
		fam.sort()
		_ok(fam == esperadas[cid], "G1 familia de %s: %s" % [cid, str(fam)], "esperaba %s" % str(esperadas[cid]))
	var el: Callable = func(cid: String) -> Array:
		var a: Array = (Catalogo.facetas(cat[cid])["elementos"] as Array).duplicate()
		a.sort()
		return a
	_ok(el.call("braseros_premio") == ["fuego"] and el.call("dos_placas_cofre") == ["ninguno"] and el.call("rg_guardian_oficio") == ["ninguno"]
		and el.call("geoda_columna") == ["agua", "fuego", "tierra"], "G2 elementos: fuego · ninguno («-») · ninguno (rg_guardian_oficio: `; necesita -`; hasta el 7/12 llevaba `- | tierra+fuego+flecha`, que el comprobador rechaza) · los tres")
	var fb: Dictionary = Catalogo.facetas(cat["braseros_premio"])
	_ok(fb["tamano"] == [5, 3] and fb["bioma"] == [Catalogo.SIN_INDICAR] and fb["dificultad"] == Catalogo.SIN_INDICAR and fb["validacion"] == "aceptado" and fb["tipo"] == "premio"
		and fb["solo_mano"] == "no" and fb["lugar"] == "no", "G3 braseros_premio: 5×3, bioma y dificultad sin indicar, aceptado, premio", str(fb))
	_ok(Catalogo.facetas(cat["fuga_reja_reloj"])["bioma"] == ["cueva"] and Catalogo.facetas(cat["muestrario_cueva_kit"])["solo_mano"] == "si", "G3 bioma de `; bioma` y solo_mano")
	if cat.has("lugar_carcel_sumicia"):
		var fl: Dictionary = Catalogo.facetas(cat["lugar_carcel_sumicia"])
		print("     lugar_carcel_sumicia: %s" % str(fl))
		_ok(fl["lugar"] == "si" and int(fl["tamano"][0]) > 0, "G4 el lugar trae su tamaño de su mapa de origen")
	var total: int = cat.size()
	for nombre in Catalogo.FACETAS:
		var v: Dictionary = Catalogo.valores_de_faceta(nombre)
		var suma: int = 0
		for k in v:
			suma += int(v[k])
		if Catalogo.FACETAS_DE_VARIOS.has(nombre):
			var todas: bool = true
			for cid in cat:
				todas = todas and not (Catalogo.facetas(cat[cid])[nombre] as Array).is_empty()
			_ok(suma >= total and todas, "G5 «%s»: toda plantilla tiene al menos un valor (%d recuentos para %d plantillas)" % [nombre, suma, total])
		else:
			_ok(suma == total, "G5 «%s» suma las %d plantillas" % [nombre, total], str(v))
	var vd: Dictionary = Catalogo.valores_de_faceta("dificultad")
	_ok(int(vd.get(Catalogo.SIN_INDICAR, 0)) > 0, "G6 las plantillas sin dificultad salen en «sin indicar» (%d): el filtro «solo con dificultad» lo ve antes de vaciar la lista" % int(vd.get(Catalogo.SIN_INDICAR, 0)))
	var vf: Dictionary = Catalogo.valores_de_faceta("familia")
	var n_br: int = 0
	for cid in cat:
		n_br += 1 if Catalogo.pasa_facetas(cat[cid], {"familia": ["braseros"]}) else 0
	_ok(n_br == int(vf.get("braseros", -1)), "G7 pasa_facetas cuenta lo mismo que valores_de_faceta (braseros: %d)" % n_br)
	var claves: Array = vf.keys()
	claves.sort_custom(func(a: String, b: String) -> bool: return int(vf[a]) > int(vf[b]) or (int(vf[a]) == int(vf[b]) and a < b))
	var txt: PackedStringArray = PackedStringArray()
	for k in claves:
		txt.append("%s %d" % [k, int(vf[k])])
	print("     familias: " + " · ".join(txt))


func _h_sincronizar() -> void:
	var tmp: String = ProjectSettings.globalize_path("user://prueba_retoques_sincronizar")
	var cat_tmp: String = tmp + "/catalogo"
	DirAccess.make_dir_recursive_absolute(cat_tmp)
	for f in DirAccess.get_files_at(cat_tmp):
		DirAccess.remove_absolute(cat_tmp + "/" + f)
	var cat_real: String = ProjectSettings.globalize_path(Catalogo.CARPETA)
	var archivos: PackedStringArray = DirAccess.get_files_at(cat_real)
	for f in archivos:
		if String(f).ends_with(".txt"):
			DirAccess.copy_absolute(cat_real + f, cat_tmp + "/" + f)
	var hoja: String = tmp + "/hoja.xlsx"
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://docs/BD_INTERACTUABLES.xlsx"), hoja)
	# Lo que «decide Pablo» en la copia: dos válidas, un «varios», un bioma que no existe y una dificultad fuera de rango.
	var py: String = tmp + "/rellenar.py"
	var fpy: FileAccess = FileAccess.open(py, FileAccess.WRITE)
	fpy.store_string("import openpyxl, sys\nwb = openpyxl.load_workbook(sys.argv[1])\nws = wb['Puzzles']\ncol = {str(c.value): c.column for c in ws[1]}\n" +
		"pon = {'cat_braseros_premio': ('dificultad', 3), 'cat_vagoneta_curva': ('bioma', 'ruinas, cueva'), 'cat_dos_riegos': ('bioma', 'varios'),\n" +
		"       'cat_placa_isla': ('bioma', 'lava'), 'cat_contrafuego': ('dificultad', 9)}\n" +
		"for r in range(2, ws.max_row + 1):\n    fid = str(ws.cell(r, 1).value)\n    if fid in pon:\n        ws.cell(r, col[pon[fid][0]]).value = pon[fid][1]\nwb.save(sys.argv[1])\n")
	fpy.close()
	var salida: Array = []
	var c1: int = OS.execute("python", [py, hoja], salida, true)
	_ok(c1 == 0, "H0 la copia de la hoja lleva las decisiones de prueba", "\n".join(PackedStringArray(salida)))
	salida = []
	var c2: int = OS.execute("python", [ProjectSettings.globalize_path("res://tools/validacion_puzles.py"), "sincronizar", "--hoja", hoja, "--catalogo", cat_tmp], salida, true)
	var dicho: String = "\n".join(PackedStringArray(salida))
	_ok(c2 == 0 and dicho.contains("AVISO cat_placa_isla") and dicho.contains("AVISO cat_contrafuego"), "H1 sincronizar corre sobre la copia y avisa de lo que no vale", dicho)
	var esperado: Dictionary = {"braseros_premio": "; dificultad 3", "vagoneta_curva": "; bioma ruinas cueva", "dos_riegos": "; bioma bosque cueva pantano ruinas"}
	var otros: PackedStringArray = PackedStringArray()
	for f in archivos:
		if not String(f).ends_with(".txt"):
			continue
		var viejo: PackedStringArray = FileAccess.get_file_as_string(cat_real + f).split("\n")
		var nuevo: PackedStringArray = FileAccess.get_file_as_string(cat_tmp + "/" + f).split("\n")
		var id: String = String(f).get_basename()
		if esperado.has(id):
			# Diff de líneas: el nuevo es el viejo con UNA línea más (la esperada), y nada más cambia.
			var sin: PackedStringArray = nuevo.duplicate()
			var k: int = sin.find(String(esperado[id]))
			if k >= 0:
				sin.remove_at(k)
			_ok(k >= 0 and sin == viejo, "H2 %s: solo se añade «%s»" % [id, esperado[id]], "\n".join(nuevo))
		elif nuevo != viejo:
			otros.append(id)
	_ok(otros.is_empty(), "H3 ninguna otra plantilla cambia (%d archivos comparados línea a línea)" % archivos.size(), ", ".join(otros))
	# Otra vez: no cambia nada (ya está escrito).
	salida = []
	OS.execute("python", [ProjectSettings.globalize_path("res://tools/validacion_puzles.py"), "sincronizar", "--hoja", hoja, "--catalogo", cat_tmp], salida, true)
	_ok("\n".join(PackedStringArray(salida)).contains("0 plantillas cambiadas"), "H4 sincronizar otra vez no cambia nada", "\n".join(PackedStringArray(salida)))
	Catalogo.carpeta = Catalogo.CARPETA

extends RefCounted
## LA LÓGICA DEL COMPROBADOR ESTÁTICO DE PLANTILLAS (3/12/2026). Sacada de herramientas/comprobar_plantillas.gd sin cambiar nada para que el script (consola)
## y la herramienta visual (botón «Comprobar plantillas» de la pestaña Puzles) hagan EXACTAMENTE la misma comprobación. Lo que mira, en el script.
## Uso: `var r: Dictionary = Comprobador.new().comprobar_catalogo()` → {n, ids, hallazgos: [{plantilla, linea, gravedad, texto, clase}],
## cuenta: {ERROR, AVISO, NOTA}, clases: {"GRAVEDAD · clase": n}, espejo_n, espejo_txt}. `comprobar(cid, texto)` añade los de una plantilla a `hallazgos`.

const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
## Piezas que impiden pasar por su casilla y qué hace falta para cruzarla (para clasificar lo inalcanzable).
const CIERRAN: Dictionary = {
	"puerta": "una puerta", "compuerta": "una compuerta", "cerrojo": "un cerrojo", "pared_hueca": "una pared hueca",
	"muro": "un muro que se rompe", "roca_empujable": "una roca que se empuja", "bloque": "un bloque que se empuja", "barril": "un barril",
	"vagoneta": "una vagoneta", "columna": "una columna que cae", "lava": "lava que se enfría", "puente": "un puente que se tiende",
	"cristal": "un cristal", "prisma": "un prisma", "geoda": "una geoda", "molino": "un molino", "estatuas": "estatuas",
}

var hallazgos: Array = []          ## {plantilla, linea, gravedad, texto, clase}


## Todo el catálogo (recargado del disco), en orden de id.
func comprobar_catalogo() -> Dictionary:
	hallazgos = []
	Catalogo.recargar()
	var cat: Dictionary = Catalogo.todos()
	var ids: Array = cat.keys()
	ids.sort()
	for cid in ids:
		comprobar(String(cid), Catalogo.texto_de(String(cid)))
	var cuenta: Dictionary = {"ERROR": 0, "AVISO": 0, "NOTA": 0}
	var clases: Dictionary = {}
	for h in hallazgos:
		cuenta[h["gravedad"]] = int(cuenta[h["gravedad"]]) + 1
		var k: String = "%s · %s" % [h["gravedad"], h["clase"]]
		clases[k] = int(clases.get(k, 0)) + 1
	# El espejo (fase 3): cuántas se reflejan solas y, las que no, por qué.
	var refl: int = 0
	var no_refl: PackedStringArray = PackedStringArray()
	for cid in ids:
		var e: Dictionary = cat[cid]
		if Catalogo.se_puede_reflejar(e):
			refl += 1
		else:
			no_refl.append("%s: %s" % [cid, "`; espejo no`" if String(e["espejo"]) == "no" else "; ".join(PackedStringArray(e["espejo_motivos"]))])
	return {"n": ids.size(), "ids": ids, "hallazgos": hallazgos, "cuenta": cuenta, "clases": clases, "espejo_n": refl, "espejo_txt": no_refl}


func _h(cid: String, n: int, gravedad: String, texto: String, clase: String) -> void:
	hallazgos.append({"plantilla": cid, "linea": n, "gravedad": gravedad, "texto": texto, "clase": clase})


func comprobar(cid: String, texto: String) -> void:
	var a: Dictionary = Catalogo.analizar_texto(texto)
	for h in a["hallazgos"]:
		_h(cid, int(h["linea"]), String(h["gravedad"]), String(h["texto"]), clase_de(String(h["texto"])))
	if Catalogo.es_lugar(a) and String(a["desde_mapa"]) != "":
		return                                         # el plano de un lugar `desde_mapa` es el de su mapa: lo comprueba su propio nivel
	var lineas: PackedStringArray = texto.split("\n")
	var tw: int = Catalogo.ancho_de_prueba(a)
	var th: int = int(a["alto"])
	var filas: Array = Catalogo._filas_estiradas(a, tw)
	if filas.is_empty():
		return
	# Las piezas, ya con los comodines: casilla → [tipo, id, línea, línea entera].
	var piezas: Array = []
	var por_id: Dictionary = {}
	for i in range(lineas.size()):
		var l: String = String(lineas[i]).replace("\r", "")
		if not l.begins_with("; pieza "):
			continue
		var t: PackedStringArray = Catalogo._con_comodines(l, tw, th, false).substr(1).strip_edges().split(" ", false)
		if t.size() < 5 or not t[3].is_valid_int() or not t[4].is_valid_int():
			continue
		var pz: Dictionary = {"id": t[1], "tipo": t[2], "c": Vector2i(t[3].to_int(), t[4].to_int()), "n": i + 1, "t": t}
		piezas.append(pz)
		por_id[t[1]] = pz
	_alcance(cid, a, filas, tw, th, piezas)
	_sala_a_la_vista(cid, piezas)
	# `; cofre_salida` en suelo libre.
	var cs: Vector2i = a["cofre_salida"]
	if cs.x >= 0 and cs.x < tw and cs.y >= 0 and cs.y < th:
		for pz in piezas:
			if pz["c"] == cs:
				_h(cid, Catalogo._linea_de(lineas, "cofre_salida"), "AVISO", "`; cofre_salida %d %d` cae encima de la pieza «%s» (el generador lo moverá al suelo libre más cercano)" % [cs.x, cs.y, pz["id"]], "cofre_salida sobre una pieza")
		var ch: String = String(filas[cs.y])[cs.x]
		if ch != "." and ch != "#" and ch != " ":
			_h(cid, Catalogo._linea_de(lineas, "cofre_salida"), "AVISO", "`; cofre_salida %d %d` cae en una casilla «%s», no en suelo «.»" % [cs.x, cs.y, ch], "cofre_salida sobre una letra")
	# Activador reconocible.
	if String(a["tipo"]) == "salida" or bool(a["barrera"]):
		var act: String = String(a["activa"])
		var n_act: int = Catalogo._linea_de(lineas, "activa")
		if not act.contains("."):
			_h(cid, Catalogo._linea_de(lineas, "tipo"), "ERROR", "es `tipo salida`%s y no dice su activador (`; activa <pieza>.<señal>`)" % (" con `barrera si`" if bool(a["barrera"]) else ""), "salida sin activador")
		else:
			var pid: String = act.split(".")[0]
			var senal: String = act.split(".")[1]
			if not por_id.has(pid):
				_h(cid, n_act, "ERROR", "`; activa %s`: no hay ninguna pieza «%s»" % [act, pid], "activador que no existe")
			else:
				var tipo: String = String(por_id[pid]["tipo"])
				var conocidas: Variant = Puzle3D.SENALES.get(tipo, null)
				if conocidas == null:
					_h(cid, n_act, "AVISO", "`; activa %s`: el juego no conoce señales de una pieza «%s»" % [act, tipo], "activador sin señales conocidas")
				elif not _tiene_senal(conocidas, senal):
					_h(cid, n_act, "ERROR", "`; activa %s`: una pieza «%s» no da la señal «%s» (da: %s)" % [act, tipo, senal, str(conocidas)], "señal que la pieza no da")
			if bool(a["barrera"]) and String(a["tipo"]) != "salida":
				_h(cid, Catalogo._linea_de(lineas, "barrera"), "ERROR", "`; barrera si` solo vale con `; tipo salida`", "barrera sin tipo salida")


## 11/12 (MS-341, Pablo: «los enemigos deben ser visibles para fomentar la preparación salvo casos especiales»). La cámara normal enseña unas 4,6 × 3,7
## casillas (herramientas/medir_vista_sala.gd). Regla para las salas NUEVAS: unas 5 × 4, o los enemigos a 2-3 filas de la entrada. Una sala de vigía más
## grande se avisa como NOTA: no está mal (sus enemigos salen al encuentro de serie, `sale`), pero desde la entrada no se ve entera.
const SALA_VISTA_MAX := Vector2i(5, 4)

func _sala_a_la_vista(cid: String, piezas: Array) -> void:
	var re: RegEx = RegEx.create_from_string("^de=(-?\\d+),(-?\\d+)\\.\\.(-?\\d+),(-?\\d+)$")
	for pz in piezas:
		if String(pz["tipo"]) != "vigia":
			continue
		for tok in (pz["t"] as PackedStringArray):
			var m: RegExMatch = re.search(String(tok))
			if m == null:
				continue
			var tam := Vector2i(absi(m.get_string(3).to_int() - m.get_string(1).to_int()) + 1, absi(m.get_string(4).to_int() - m.get_string(2).to_int()) + 1)
			if tam.x > SALA_VISTA_MAX.x or tam.y > SALA_VISTA_MAX.y:
				_h(cid, int(pz["n"]), "NOTA", "sala de combate de %d × %d casillas: desde la entrada no se ve entera (la cámara enseña ~4,6 × 3,7). En salas nuevas: unas %d × %d o los enemigos a 2-3 filas de la entrada; esta ya sale al encuentro (`sale`, de serie)" % [tam.x, tam.y, SALA_VISTA_MAX.x, SALA_VISTA_MAX.y], "sala de combate que no se ve entera")


func _tiene_senal(conocidas: Variant, senal: String) -> bool:
	if conocidas is Dictionary:
		return (conocidas as Dictionary).has(senal)
	if conocidas is Array or conocidas is PackedStringArray:
		return Array(conocidas).has(senal)
	return String(conocidas) == senal


## Andando por el suelo desde la entrada, ¿se llega a cada pieza y a cada letra? Lo que no, se clasifica.
func _alcance(cid: String, a: Dictionary, filas: Array, tw: int, th: int, piezas: Array) -> void:
	var cierra: Dictionary = {}                    # casilla → qué la cierra (de CIERRAN, o la letra)
	for pz in piezas:
		var tipo: String = String(pz["tipo"])
		if not CIERRAN.has(tipo):
			continue
		if tipo == "compuerta" and " ".join(pz["t"]).contains("abierta=si"):
			continue
		if tipo == "cerrojo":
			continue                                   # nace abierto: se cierra al entrar en la sala
		var celdas: Array = [pz["c"]]
		for k in range(5, (pz["t"] as PackedStringArray).size()):
			var kv: PackedStringArray = String(pz["t"][k]).split("=", true, 1)
			if kv.size() == 2 and kv[0] == "celdas" and (tipo == "lava" or tipo == "puente"):
				var lc: Array = Puzle3D._lista_celdas(kv[1])
				if bool(lc[0]):
					celdas = lc[1]
		for c in celdas:
			cierra[c] = CIERRAN[tipo]
	var pisa: Callable = func(c: Vector2i, abrir: bool) -> bool:
		if c.x < 0 or c.y < 0 or c.x >= tw or c.y >= th:
			return false
		var ch: String = String(filas[c.y])[c.x]
		if ch == "#" or ch == " ":
			return false
		if cierra.has(c) or ch == "~" or ch == "c" or ch == "T" or ch == "z":
			return abrir
		return true
	# La entrada: la fila de abajo (o los bordes de `; entrada`).
	var inicio: Array = []
	for lado in Catalogo.entradas(a):
		for o in range(tw if (lado == "n" or lado == "s") else th):
			var c: Vector2i = {"n": Vector2i(o, 0), "s": Vector2i(o, th - 1), "o": Vector2i(0, o), "e": Vector2i(tw - 1, o)}[lado]
			if pisa.call(c, false):
				inicio.append(c)
	if inicio.is_empty():
		_h(cid, 0, "AVISO", "no hay suelo libre en el borde de entrada (%s): no se puede mirar el alcance" % " ".join(PackedStringArray(Catalogo.entradas(a))), "sin suelo en la entrada")
		return
	var solo_suelo: Dictionary = _inundar(inicio, pisa, false)
	var abriendo: Dictionary = _inundar(inicio, pisa, true)
	var metas: Array = []                           # [casilla, qué es, línea]
	for pz in piezas:
		if String(pz["tipo"]) in ["vigia"]:
			continue                                   # el vigía no ocupa sitio: su x,y es una referencia
		metas.append([pz["c"], "la pieza «%s» (%s)" % [pz["id"], pz["tipo"]], int(pz["n"])])
	for y in range(th):
		for x in range(tw):
			var ch: String = String(filas[y])[x]
			if not ".#~c ".contains(ch):
				metas.append([Vector2i(x, y), "la letra «%s» en (%d, %d)" % [ch, x, y], 0])
	for m in metas:
		var c: Vector2i = m[0]
		if _llega(solo_suelo, c):
			continue
		if _llega(abriendo, c):
			var que: Dictionary = _que_cruza(inicio, pisa, cierra, filas, c)
			_h(cid, int(m[2]), "NOTA", "%s se alcanza cruzando %s" % [m[1], ", ".join(PackedStringArray(que.keys()))], "alcance: cruzando " + ", ".join(PackedStringArray(que.keys())))
		else:
			_h(cid, int(m[2]), "AVISO", "a %s no se llega andando ni abriendo o cruzando lo que la plantilla sabe abrir (¿se le dispara desde lejos?)" % m[1], "alcance: no se llega ni abriendo")


func _llega(visto: Dictionary, c: Vector2i) -> bool:
	if visto.has(c):
		return true
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		if visto.has(c + d):
			return true
	return false


func _inundar(inicio: Array, pisa: Callable, abrir: bool) -> Dictionary:
	var visto: Dictionary = {}
	var cola: Array = []
	for c in inicio:
		visto[c] = true
		cola.append(c)
	var k: int = 0
	while k < cola.size():
		var c: Vector2i = cola[k]
		k += 1
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = c + d
			if not visto.has(v) and pisa.call(v, abrir):
				visto[v] = true
				cola.append(v)
	return visto


## Lo que hay que cruzar para llegar a `meta` (camino más corto dejando cruzarlo todo; se apunta qué cierra cada casilla cerrada del camino).
func _que_cruza(inicio: Array, pisa: Callable, cierra: Dictionary, filas: Array, meta: Vector2i) -> Dictionary:
	var padre: Dictionary = {}
	var cola: Array = []
	for c in inicio:
		padre[c] = c
		cola.append(c)
	var k: int = 0
	var fin: Vector2i = Vector2i(-1, -1)
	while k < cola.size() and fin.x < 0:
		var c: Vector2i = cola[k]
		k += 1
		for d in [Vector2i.ZERO, Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			if c + d == meta:
				fin = c
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = c + d
			if not padre.has(v) and pisa.call(v, true):
				padre[v] = c
				cola.append(v)
	var res: Dictionary = {}
	var p: Vector2i = fin
	while p.x >= 0 and padre.has(p) and padre[p] != p:
		var ch: String = String(filas[p.y])[p.x]
		if cierra.has(p):
			res[String(cierra[p])] = true
		elif ch == "~":
			res["agua"] = true
		elif ch == "c":
			res["un cauce"] = true
		elif ch == "T":
			res["un brasero"] = true
		elif ch == "z":
			res["un seto"] = true
		p = padre[p]
	if res.is_empty():
		res["algo"] = true
	return res


## Una etiqueta corta para agrupar los hallazgos de `analizar_texto` en el resumen.
static func clase_de(t: String) -> String:
	for par in [["el juego no la acepta", "el juego no acepta la línea"], ["(estilo cueva)", "el juego no acepta la línea (cueva)"], ["símbolo desconocido", "símbolo desconocido"],
			["ancho desigual", "filas de ancho desigual"], ["fuera del plano", "fuera del plano"], ["sobre una pared", "pieza sobre pared"], ["trampa de pared", "trampa fuera de muro"],
			["hueco «no tocar»", "pieza en hueco «no tocar»"], ["directiva desconocida", "directiva desconocida"], ["no es una runa", "runa que no existe"],
			["cofre_salida", "cofre_salida"], ["«S»", "S en la plantilla"], ["sin `; activa", "salida sin activa"], ["no tiene plano", "sin plano"]]:
		if t.contains(String(par[0])):
			return String(par[1])
	return "valor de directiva"

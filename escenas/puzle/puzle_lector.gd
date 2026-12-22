# Puzle3D, capa 4 de 6: el lector estático del texto del puzle (parsear, _leer_*, _valor, _resolver…) y los ayudantes estáticos.
extends "res://escenas/puzle/puzle_clases.gd"

## El nodo que anda del jugador, como lo busca Pulsador3D en modo presencia: el Lanzador3D (grupos «spellcaster» / «player») sabe su `jugador`, y el
## muñeco `pj` es el que se mueve de verdad. Sin lanzador, el `_jugador` de la maqueta. null si no hay jugador.
static func jugador_nodo(arbol: SceneTree, p_mundo: Variant) -> Node3D:
	for grupo in ["spellcaster", "player"]:
		var lanz: Node = arbol.get_first_node_in_group(grupo)
		if lanz != null and lanz.get("jugador") != null:
			var j: Node3D = lanz.get("jugador") as Node3D
			return (j.get("pj") as Node3D) if j.get("pj") != null else j
	if p_mundo is Object:
		var mj: Variant = (p_mundo as Object).get("_jugador")
		if mj is Node3D:
			return mj as Node3D
	return null

static func runa(etiquetas: Array) -> RuneData:
	var r := RuneData.new()
	var t: Array[String] = []
	for e in etiquetas:
		t.append(String(e))
	r.tags = t
	return r


# ---------------------------------------------------------------------------------------------------------------------
#  Leer la gramática (sin mundo: se prueba con texto)
# ---------------------------------------------------------------------------------------------------------------------

## Devuelve {"piezas": Array[Pieza], "reglas": Array[Dictionary], "avisos": Array[String]}. Solo valen las líneas correctas.
static func parsear(texto: String) -> Dictionary:
	var piezas: Array = []
	var crudas: Array = []
	var avisos: Array = []
	var por_id: Dictionary = {}
	var n: int = 0
	for linea in texto.split("\n"):
		n += 1
		var l: String = String(linea).replace("\r", "").replace("\t", " ")
		if not l.begins_with(";"):
			continue
		var p: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
		if p.is_empty():
			continue
		if p[0] == "pieza":
			var pz: Pieza = _leer_pieza(p, n, l, por_id, avisos)
			if pz != null:
				piezas.append(pz)
				por_id[pz.id] = pz
		elif p[0] == "puzle":
			var r: Dictionary = _leer_regla(p, n, l, avisos)
			if not r.is_empty():
				crudas.append(r)
	# Las claves «id» (rele=, sostiene=) apuntan a otra pieza: ya están todas leídas, se comprueba aquí. Si no existe, se quita la clave
	# (la pieza sigue, sin esa relación) y sale el aviso.
	for pz in piezas:
		var claves_pz: Dictionary = CLAVES[(pz as Pieza).tipo]
		for k in claves_pz:
			if String(claves_pz[k]) == "id" and (pz as Pieza).p.has(k) and not por_id.has((pz as Pieza).p[k]):
				_aviso_linea(avisos, (pz as Pieza).n, "pieza %s %s" % [(pz as Pieza).id, (pz as Pieza).tipo], "%s=%s: no hay ninguna pieza «%s»" % [k, (pz as Pieza).p[k], (pz as Pieza).p[k]])
				(pz as Pieza).p.erase(k)
	# C3: las claves «expr» (aparece_si=) son condiciones como las de si=: se leen aquí, con todas las piezas ya conocidas. Una pieza con una condición
	# MALA se descarta entera (un cofre que apareciera cuando no toca, o nunca, sería peor que un aviso; igual que una regla con `si=` roto).
	var descartadas: Array = []
	for pz in piezas:
		var claves_e: Dictionary = CLAVES[(pz as Pieza).tipo]
		for k in claves_e:
			if String(claves_e[k]) == "expr" and (pz as Pieza).p.has(k):
				var ex: Array = _leer_si(String((pz as Pieza).p[k]), por_id, (pz as Pieza).n, "pieza %s %s" % [(pz as Pieza).id, (pz as Pieza).tipo], avisos)
				if ex.is_empty():
					descartadas.append(pz)
				else:
					(pz as Pieza).exprs[k] = ex
	for pz in descartadas:
		piezas.erase(pz)
		por_id.erase((pz as Pieza).id)
	var reglas: Array = []
	var nombres: Dictionary = {}
	for r in crudas:
		var rr: Dictionary = r
		if nombres.has(rr["nombre"]):
			_aviso_linea(avisos, int(rr["n"]), String(rr["linea"]), "nombre de puzle repetido «%s» (ya está en la línea %d)" % [rr["nombre"], nombres[rr["nombre"]]])
			continue
		if _resolver(rr, por_id, avisos):
			nombres[rr["nombre"]] = int(rr["n"])
			reglas.append(rr)
	return {"piezas": piezas, "reglas": reglas, "avisos": avisos}

static func _aviso_linea(avisos: Array, n: int, linea: String, msg: String) -> void:
	avisos.append("línea %d: %s  [%s]" % [n, msg, linea.strip_edges()])

static func _ruta_pieza_arte(id: String) -> String:
	# 27/11: también las `ss_*` del pack Stylescape: Ruins (arte/stylescape/piezas) pueden ir de `decorado` (las salas muestrario y los niveles de revisión de assets)
	return (RUTA_PIEZAS_LOSTCAVE if id.begins_with("lost_") else (RUTA_PIEZAS_STYLESCAPE if id.begins_with("ss_") else RUTA_PIEZAS_ARTE)) + id + ".tscn"

## ¿Existe la escena `arte/piezas/<id>.tscn` (o `arte/lostcave/piezas/lost_*.tscn`)? (decorado con una pieza que no es de la lista cerrada de CLAVES).
static func _pieza_arte_existe(id: String) -> bool:
	return _id_valido(id) and ResourceLoader.exists(_ruta_pieza_arte(id))

static func _id_valido(s: String) -> bool:
	if s == "":
		return false
	for i in range(s.length()):
		var ch: String = s[i]
		var ok: bool = (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_"
		if not ok:
			return false
	return true

static func _leer_pieza(p: PackedStringArray, n: int, l: String, por_id: Dictionary, avisos: Array) -> Pieza:
	if p.size() < 5:
		_aviso_linea(avisos, n, l, "pieza incompleta: se escribe «pieza <id> <tipo> <x> <y> [clave=valor …]»")
		return null
	var id: String = p[1]
	var tipo: String = String(ALIAS_TIPO.get(p[2], p[2]))      # 18/11: `seta_veneno` es el `respiradero` (misma clase, mismas claves)
	if not _id_valido(id):
		_aviso_linea(avisos, n, l, "id no válido «%s» (letras, cifras y «_»)" % id)
		return null
	if por_id.has(id):
		_aviso_linea(avisos, n, l, "id repetido «%s» (ya está en la línea %d)" % [id, (por_id[id] as Pieza).n])
		return null
	if id == ID_FLAG or id == ID_ZONA or id == TERMINO_TENER:
		_aviso_linea(avisos, n, l, "«%s» es una palabra reservada (las flags, la zona y la bolsa): ponle otro id a la pieza" % id)
		return null
	if not CLAVES.has(tipo):
		_aviso_linea(avisos, n, l, "tipo desconocido «%s» (valen: %s)" % [tipo, ", ".join(CLAVES.keys())])
		return null
	if not p[3].is_valid_int() or not p[4].is_valid_int():
		_aviso_linea(avisos, n, l, "la casilla tiene que ser dos enteros (x y): «%s %s»" % [p[3], p[4]])
		return null
	var pz := Pieza.new()
	pz.id = id
	pz.tipo = tipo
	pz.celda = Vector2i(int(p[3]), int(p[4]))
	pz.n = n
	var claves: Dictionary = CLAVES[tipo]
	var bien: bool = true
	for i in range(5, p.size()):
		var kv: PackedStringArray = p[i].split("=", true, 1)
		if kv.size() != 2 or kv[0] == "":
			_aviso_linea(avisos, n, l, "«%s» no es clave=valor" % p[i])
			bien = false
			continue
		if not claves.has(kv[0]):
			_aviso_linea(avisos, n, l, "la pieza «%s» no tiene la clave «%s» (valen: %s)" % [tipo, kv[0], ", ".join(claves.keys()) if not claves.is_empty() else "ninguna"])
			bien = false
			continue
		var v: Array = _valor(String(claves[kv[0]]), kv[1])
		if not bool(v[0]):
			_aviso_linea(avisos, n, l, "%s=%s: %s" % [kv[0], kv[1], v[2]])
			bien = false
			continue
		pz.p[kv[0]] = v[1]
	var fijas: Dictionary = VARIANTE_CLAVES.get(p[2], {})
	for k in fijas:
		if pz.p.has(k) and String(pz.p[k]) != String(fijas[k]):
			_aviso_linea(avisos, n, l, "«%s» ya lleva %s=%s: no se le puede poner %s=%s" % [p[2], k, fijas[k], k, pz.p[k]])
			bien = false
		pz.p[k] = fijas[k]
	if bien and tipo == "bancal" and not pz.p.has("flag"):
		_aviso_linea(avisos, n, l, "el bancal necesita flag=<nivel.sala.hecho>")
		return null
	return pz if bien else null

## Convierte el texto de una clave según su tipo. Devuelve [ok, valor, error].
static func _valor(tipo: String, t: String) -> Array:
	if tipo == "f":
		if not t.is_valid_float():
			return [false, null, "tiene que ser un número"]
		return [true, float(t), ""]
	if tipo == "b":
		var m: String = t.to_lower()
		if m in ["si", "sí", "true", "1"]:
			return [true, true, ""]
		if m in ["no", "false", "0"]:
			return [true, false, ""]
		return [false, null, "tiene que ser si o no"]
	if tipo == "fijo":
		var m2: String = t.to_lower()
		if m2 in ["si", "sí", "true"]:
			return [true, true, ""]
		if not t.is_valid_float():
			return [false, null, "tiene que ser un número o si"]
		return [true, float(t), ""]
	if tipo == "celdas":
		return _lista_celdas(t)
	if tipo == "flag":
		if not Flags.nombre_valido(t):
			return [false, null, "tiene que ser un nombre de flag (nivel.sala.hecho)"]
		return [true, t, ""]
	if tipo == "expr":
		return [true, t, ""]                    # el texto; se lee como expresión cuando ya están todas las piezas (ver parsear)
	if tipo == "glifo":
		if not GestureLibrary.SIGILS.has(t):
			return [false, null, "tiene que ser un glifo del libro (GestureLibrary.SIGILS: flecha, barrera, raido…)"]
		return [true, t, ""]
	if tipo == "sello":
		if not GestureLibrary.ELEMENTS.has(t):
			return [false, null, "tiene que ser un sello (elemento) del libro (GestureLibrary.ELEMENTS: fuego, agua, tierra…)"]
		return [true, t, ""]
	if tipo == "botin":
		if not Rompible3D.botin_valido(t):
			return [false, null, "tiene que ser oro, pocion, nada o un objeto de Objetos.DATOS"]
		return [true, t, ""]
	if tipo == "da":
		# «<objeto>:<n>[+<objeto>:<n>…]»; `oro` es oro. Devuelve [{que, n}].
		var lista: Array = []
		for trozo in t.split("+", false):
			var kv: PackedStringArray = String(trozo).split(":")
			if kv.size() == 2 and kv[0] == "tabla":
				# F1: `tabla:<id>` = una tirada de `botin_tablas.tsv` al abrirse (varias se suman con «+»).
				if not Botin.existe(kv[1]):
					return [false, null, "la tabla «%s» no existe en nucleo/datos/botin_tablas.tsv" % kv[1]]
				lista.append({"tabla": kv[1]})
				continue
			if kv.size() != 2 or not kv[1].is_valid_int() or int(kv[1]) <= 0 or not (kv[0] == "oro" or Objetos.existe(kv[0])):
				return [false, null, "«%s» no es <objeto>:<n> (oro u objeto de Objetos.DATOS; n entero > 0) ni tabla:<id>, unidos con «+»" % trozo]
			lista.append({"que": kv[0], "n": int(kv[1])})
		if lista.is_empty():
			return [false, null, "lista vacía"]
		return [true, lista, ""]
	if tipo == "secuencia":
		# «fuego,hielo,fuego»: una lista de elementos separados por comas (las estatuas del secreto). Devuelve [String].
		var elementos: Array = []
		for e in t.split(",", false):
			if not EstatuasPulso3D.ELEMENTOS_VALIDOS.has(String(e)):
				return [false, null, "«%s» no es un elemento (valen: %s)" % [e, ", ".join(EstatuasPulso3D.ELEMENTOS_VALIDOS)]]
			elementos.append(String(e))
		if elementos.is_empty():
			return [false, null, "lista vacía"]
		return [true, elementos, ""]
	if tipo == "nombre":
		if not _id_valido(t):
			return [false, null, "tiene que ser un nombre (letras, cifras y «_»)"]
		return [true, t, ""]
	if tipo == "texto":
		return [true, t.replace("_", " "), ""]      # 19/12: frases de Habla3D: «_» = espacio (en la línea, los espacios separan claves)
	if tipo == "destino":
		var pd: PackedStringArray = Niveles.partir(t)
		if pd.is_empty() or not _id_valido(pd[0]) or not _id_valido(pd[1]):
			return [false, null, "tiene que ser <Nivel>:<entrada> (letras, cifras y «_» a cada lado de los dos puntos)"]
		return [true, t, ""]
	if tipo == "id":
		if not _id_valido(t):
			return [false, null, "tiene que ser el id de otra pieza (letras, cifras y «_»)"]
		return [true, t, ""]
	if tipo == "par":
		# «2.0,1.5»: dos números separados por coma (el ciclo de la trampa dragón: encendida, apagada). Devuelve [float, float].
		var dos: PackedStringArray = t.split(",")
		if dos.size() != 2 or not dos[0].is_valid_float() or not dos[1].is_valid_float() or float(dos[0]) < 0.0 or float(dos[1]) < 0.0:
			return [false, null, "tiene que ser «<s>,<s>» (dos números ≥ 0 separados por coma, p. ej. 2.0,1.5)"]
		return [true, [float(dos[0]), float(dos[1])], ""]
	if tipo.begins_with("decorado:"):
		# 7/11: los modelos de siempre (lista cerrada) o el id de CUALQUIER pieza que exista en arte/piezas (p. ej. las prov_* del pack Fantasy Provencal). Un id inventado sigue avisando.
		var vale_d: PackedStringArray = tipo.substr(9).split("|")
		if not (t in vale_d) and not _pieza_arte_existe(t):
			return [false, null, "tiene que ser uno de: %s, o el id de una pieza de arte/piezas (p. ej. prov_barrel)" % ", ".join(vale_d)]
		return [true, t, ""]
	if tipo == "pagina_atril":
		# 5/12: «fuego+linea_x»: el sello y los glifos de la página que presta un atril (`AtrilPrestamo3D`), con la escritura de dentro del juego (linea_x, linea_z, raido…). Devuelve el texto.
		var problema: String = AtrilPrestamo3D.problema_de(t)
		if problema != "" or t == "":
			return [false, null, problema if problema != "" else "lista vacía"]
		return [true, t, ""]
	if tipo == "sellos":
		# 5/12: «fuego,agua»: los sellos que `permite=` deja lanzar en una sala. Devuelve [String].
		var sellos_ok: Array = []
		for e2 in t.split(",", false):
			if not GestureLibrary.ELEMENTS.has(String(e2)):
				return [false, null, "«%s» no es un sello (fuego, agua, tierra…)" % e2]
			sellos_ok.append(String(e2))
		if sellos_ok.is_empty():
			return [false, null, "lista vacía"]
		return [true, sellos_ok, ""]
	if tipo == "receta":
		# 26/11: «tierra+barrera»: sellos y glifos del libro unidos con «+» (la pista de qué hechizo pide una placa). Devuelve [String].
		var partes: Array = []
		for r in t.split("+", false):
			if not (GestureLibrary.ELEMENTS.has(String(r)) or GestureLibrary.SIGILS.has(String(r))):
				return [false, null, "«%s» no es un sello ni un glifo del libro (fuego, agua, tierra, flecha, barrera…)" % r]
			partes.append(String(r))
		if partes.is_empty():
			return [false, null, "lista vacía"]
		return [true, partes, ""]
	if tipo.begins_with("s:"):
		var vale: PackedStringArray = tipo.substr(2).split("|")
		if not (t in vale):
			return [false, null, "tiene que ser uno de: %s" % ", ".join(vale)]
		return [true, t, ""]
	return [false, null, "tipo de valor desconocido"]

## «x,y» o «x0,y0..x1,y1», unidos con «+». Devuelve [ok, Array[Vector2i], error].
static func _lista_celdas(t: String) -> Array:
	var res: Array = []
	for trozo in t.split("+", false):
		var ext: PackedStringArray = String(trozo).split("..")
		if ext.size() > 2:
			return [false, null, "«%s» no es x,y ni x0,y0..x1,y1" % trozo]
		var a: Variant = _punto(ext[0])
		var b: Variant = a if ext.size() == 1 else _punto(ext[1])
		if a == null or b == null:
			return [false, null, "«%s» no es x,y ni x0,y0..x1,y1" % trozo]
		var pa: Vector2i = a
		var pb: Vector2i = b
		for y in range(mini(pa.y, pb.y), maxi(pa.y, pb.y) + 1):
			for x in range(mini(pa.x, pb.x), maxi(pa.x, pb.x) + 1):
				res.append(Vector2i(x, y))
	if res.is_empty():
		return [false, null, "lista vacía"]
	return [true, res, ""]

static func _punto(t: String) -> Variant:
	var xy: PackedStringArray = t.split(",")
	if xy.size() != 2 or not xy[0].is_valid_int() or not xy[1].is_valid_int():
		return null
	return Vector2i(int(xy[0]), int(xy[1]))

static func _leer_regla(p: PackedStringArray, n: int, l: String, avisos: Array) -> Dictionary:
	var nombre: String = ""
	var cuando: String = ""
	var si: String = ""
	var hace: Array = []
	var bien: bool = true
	for i in range(1, p.size()):
		var t: String = p[i]
		var kv: PackedStringArray = t.split("=", true, 1)
		if kv.size() == 1:
			if nombre == "":
				nombre = t
			else:
				_aviso_linea(avisos, n, l, "sobra «%s»" % t)
				bien = false
			continue
		match kv[0]:
			"cuando":
				if cuando != "":
					_aviso_linea(avisos, n, l, "dos «cuando=»: un puzle tiene un solo disparador")
					bien = false
				cuando = kv[1]
			"si":
				if si != "":
					_aviso_linea(avisos, n, l, "dos «si=»")
					bien = false
				si = kv[1]
			"hace", "y":
				hace.append(kv[1])
			_:
				_aviso_linea(avisos, n, l, "clave desconocida «%s» (valen: cuando, si, hace, y)" % kv[0])
				bien = false
	if nombre == "" or not _id_valido(nombre):
		_aviso_linea(avisos, n, l, "falta el nombre del puzle (o no es válido): «puzle <nombre> cuando=… hace=…»")
		bien = false
	if cuando == "":
		_aviso_linea(avisos, n, l, "falta «cuando=<id>[.<señal>]»")
		bien = false
	if hace.is_empty():
		_aviso_linea(avisos, n, l, "falta «hace=<id>.<acción>»")
		bien = false
	if not bien:
		return {}
	return {"nombre": nombre, "cuando": cuando, "si": si, "hace": hace, "n": n, "linea": l, "veces": 0, "ignoradas": 0}

## Comprueba que cada referencia de la regla existe y es válida; si sí, la deja lista (ids, señal, acciones con argumentos).
static func _resolver(r: Dictionary, por_id: Dictionary, avisos: Array) -> bool:
	var n: int = int(r["n"])
	var l: String = String(r["linea"])
	# cuando=flag.<nombre> (C1): salta cuando la flag se pone.
	r["cuando_flag"] = ""
	if String(r["cuando"]).begins_with(ID_FLAG + "."):
		var nf: String = String(r["cuando"]).substr(ID_FLAG.length() + 1)
		if not Flags.nombre_valido(nf):
			_aviso_linea(avisos, n, l, "cuando=%s: «%s» no es un nombre de flag (nivel.sala.hecho)" % [r["cuando"], nf])
			return false
		r["cuando_id"] = ID_FLAG
		r["senal"] = "puesta"
		r["cuando_flag"] = nf
	else:
		if not _resolver_cuando(r, por_id, avisos):
			return false
	# C2: plantilla `$n` / `$id` / `$x` / `$y` en si= y hace=/y=, con los datos de la pieza que dispara (ya resuelta arriba).
	if not _aplicar_plantilla(r, por_id, avisos):
		return false
	# si
	r["si_id"] = ""
	r["si_cond"] = ""
	r["si_expr"] = []
	if String(r["si"]) != "":
		var expr: Array = _leer_si(String(r["si"]), por_id, n, l, avisos)
		if expr.is_empty():
			return false
		r["si_expr"] = expr
		# Compatibilidad: una sola condición de pieza sigue quedando en si_id / si_cond, como antes.
		if expr.size() == 1 and (expr[0] as Array).size() == 1:
			var t0: Dictionary = expr[0][0]
			if String(t0["tipo"]) == "pieza" and not bool(t0["neg"]):
				r["si_id"] = t0["id"]
				r["si_cond"] = t0["cond"]
	# hace / y
	var acciones: Array = []
	for txt in (r["hace"] as Array):
		var a: Dictionary = _leer_accion(String(txt), por_id, n, l, avisos)
		if a.is_empty():
			return false
		acciones.append(a)
	r["acciones"] = acciones
	return true

## C2: sustituye `$…` en el `si` y en cada `hace`/`y` por datos de la pieza que dispara (`cuando=`). Se hace al LEER (texto → texto),
## antes de resolver ids y condiciones, así que `$1` puede ser un id: `hace=$1.abrir`. Sin `$` no toca nada (compatibilidad total).
## Fichas: `$id` (id del disparador) · `$x` `$y` (su casilla) · `$1`, `$2`… (los valores de sus claves en el orden en que se escribieron
## en su línea `pieza`; un sí/no sale «si»/«no»; una lista de casillas, su primera casilla «x,y»).
static func _aplicar_plantilla(r: Dictionary, por_id: Dictionary, avisos: Array) -> bool:
	var n: int = int(r["n"])
	var l: String = String(r["linea"])
	var textos: Array = [String(r["si"])] + (r["hace"] as Array)
	var hay: bool = false
	for tx in textos:
		if String(tx).contains("$"):
			hay = true
	if not hay:
		return true
	var fuente: Pieza = por_id.get(String(r["cuando_id"]), null)
	if fuente == null:
		_aviso_linea(avisos, n, l, "«$» en la regla: solo vale si `cuando=` es una pieza (con flag.<nombre> no hay claves que leer)")
		return false
	var valores: Array = []
	for k in fuente.p:
		valores.append(_texto_valor(fuente.p[k]))
	var nuevo: Array = []
	for tx in textos:
		var res: Variant = _sustituir(String(tx), fuente, valores, n, l, avisos)
		if res == null:
			return false
		nuevo.append(String(res))
	r["si"] = String(nuevo[0])
	r["hace"] = nuevo.slice(1)
	return true

static func _texto_valor(v: Variant) -> String:
	if v is bool:
		return "si" if v else "no"
	if v is Array:
		var c: Vector2i = (v as Array)[0]
		return "%d,%d" % [c.x, c.y]
	if v is float:
		return String.num(v)
	return str(v)

static func _sustituir(t: String, fuente: Pieza, valores: Array, n: int, l: String, avisos: Array) -> Variant:
	var res: String = ""
	var i: int = 0
	while i < t.length():
		var ch: String = t[i]
		if ch != "$":
			res += ch
			i += 1
			continue
		# El nombre es todo-cifras ($12) o todo-letras ($id); lo siguiente ya es texto normal ($1.abrir, $x,$y).
		var j: int = i + 1
		var cifras: bool = j < t.length() and t[j] >= "0" and t[j] <= "9"
		while j < t.length() and ((t[j] >= "0" and t[j] <= "9") if cifras else ((t[j] >= "a" and t[j] <= "z") or (t[j] >= "A" and t[j] <= "Z") or t[j] == "_")):
			j += 1
		var nom: String = t.substr(i + 1, j - i - 1)
		if nom == "id":
			res += fuente.id
		elif nom == "x":
			res += str(fuente.celda.x)
		elif nom == "y":
			res += str(fuente.celda.y)
		elif nom.is_valid_int() and int(nom) >= 1 and int(nom) <= valores.size():
			res += String(valores[int(nom) - 1])
		else:
			_aviso_linea(avisos, n, l, "«$%s»: no existe (vale $id, $x, $y y $1…$%d: las claves de la pieza «%s», en el orden en que las escribiste)" % [nom, valores.size(), fuente.id])
			return null
		i = j
	return res

## `cuando=<id>[.<señal>]` de una pieza. Deja cuando_id y senal.
static func _resolver_cuando(r: Dictionary, por_id: Dictionary, avisos: Array) -> bool:
	var n: int = int(r["n"])
	var l: String = String(r["linea"])
	var cw: PackedStringArray = String(r["cuando"]).split(".")
	if cw.size() > 2 or not por_id.has(cw[0]):
		_aviso_linea(avisos, n, l, "cuando=%s: no hay ninguna pieza «%s»" % [r["cuando"], cw[0]])
		return false
	var fuente: Pieza = por_id[cw[0]]
	if not SENALES.has(fuente.tipo):
		_aviso_linea(avisos, n, l, "cuando=%s: una pieza «%s» no emite señales" % [r["cuando"], fuente.tipo])
		return false
	var senal: String = cw[1] if cw.size() == 2 else String(SENAL_DEFECTO[fuente.tipo])
	if not (SENALES[fuente.tipo] as Dictionary).has(senal):
		_aviso_linea(avisos, n, l, "cuando=%s: «%s» no emite «%s» (emite: %s)" % [r["cuando"], fuente.tipo, senal, ", ".join((SENALES[fuente.tipo] as Dictionary).keys())])
		return false
	r["cuando_id"] = fuente.id
	r["senal"] = senal
	return true

## `si=`: devuelve la expresión como lista de grupos O, cada uno una lista de términos Y (vacía = error, ya avisado).
## Un término: {"neg": bool, "tipo": "pieza"|"flag", …} (pieza: id, cond · flag: nombre).
## C2: «|» separa los grupos O y «+» los términos Y de cada grupo (Y antes que O, sin paréntesis). Si CUALQUIER trozo está mal, toda la
## condición se descarta (devuelve vacío) y la regla se ignora con su aviso: una condición a medias abriría puertas que no toca.
static func _leer_si(t: String, por_id: Dictionary, n: int, l: String, avisos: Array) -> Array:
	var expr: Array = []
	for g in t.split("|", true):
		var grupo: Array = []
		for trozo in String(g).split("+", true):
			if String(trozo) == "":
				_aviso_linea(avisos, n, l, "si=%s: hay un «+» o «|» sin condición al lado (a+b, a|b; no «a+», «+b» ni «a||b»)" % t)
				return []
			var termino: Dictionary = _leer_termino(String(trozo), por_id, n, l, avisos)
			if termino.is_empty():
				return []
			grupo.append(termino)
		expr.append(grupo)
	return expr

## Un término de condición: `<id>.<cond>`, `flag.<nombre>` o `casilla(x,y).<estado>`, con un «!» delante para negarlo.
static func _leer_termino(t: String, por_id: Dictionary, n: int, l: String, avisos: Array) -> Dictionary:
	if t.begins_with("!"):
		var resto: String = t.substr(1)
		if resto == "" or resto.begins_with("!"):
			_aviso_linea(avisos, n, l, "si=…%s…: el «!» va delante de UNA condición (!a.abierta); no vale solo ni doble" % t)
			return {}
		var interno: Dictionary = _leer_termino(resto, por_id, n, l, avisos)
		if not interno.is_empty():
			interno["neg"] = true
		return interno
	if t.begins_with(TERMINO_CASILLA + "("):
		return _leer_casilla(t, n, l, avisos)
	if t.begins_with(ID_FLAG + "."):
		var nf: String = t.substr(ID_FLAG.length() + 1)
		if not Flags.nombre_valido(nf):
			_aviso_linea(avisos, n, l, "si=%s: «%s» no es un nombre de flag (nivel.sala.hecho)" % [t, nf])
			return {}
		return {"neg": false, "tipo": "flag", "nombre": nf}
	if t.begins_with(TERMINO_TENER + "."):
		var ob: String = t.substr(TERMINO_TENER.length() + 1)
		if not Objetos.existe(ob):
			_aviso_linea(avisos, n, l, "si=%s: «%s» no es un objeto de Objetos.DATOS (se escribe tener.<objeto>, por ejemplo tener.llave)" % [t, ob])
			return {}
		return {"neg": false, "tipo": "tener", "objeto": ob}
	var sw: PackedStringArray = t.split(".")
	if sw.size() != 2 or not por_id.has(sw[0]):
		_aviso_linea(avisos, n, l, "si=%s: tiene que ser <id>.<condición> de una pieza que existe" % t)
		return {}
	var pc: Pieza = por_id[sw[0]]
	if not CONDICIONES.has(pc.tipo) or not (CONDICIONES[pc.tipo] as Dictionary).has(sw[1]):
		_aviso_linea(avisos, n, l, "si=%s: una pieza «%s» no tiene la condición «%s»%s" % [t, pc.tipo, sw[1], (" (tiene: %s)" % ", ".join((CONDICIONES[pc.tipo] as Dictionary).keys())) if CONDICIONES.has(pc.tipo) else ""])
		return {}
	return {"neg": false, "tipo": "pieza", "id": pc.id, "cond": sw[1]}

## `casilla(x,y).<estado>`: la coma de dentro del paréntesis no separa nada (los separadores de términos son «+» y «|»).
static func _leer_casilla(t: String, n: int, l: String, avisos: Array) -> Dictionary:
	var ip: int = t.find(")")
	if ip < 0 or t.substr(ip + 1, 1) != ".":
		_aviso_linea(avisos, n, l, "si=%s: se escribe casilla(x,y).<estado>, por ejemplo casilla(3,4).mojada" % t)
		return {}
	var xy: PackedStringArray = t.substr(TERMINO_CASILLA.length() + 1, ip - TERMINO_CASILLA.length() - 1).split(",")
	if xy.size() != 2 or not xy[0].strip_edges().is_valid_int() or not xy[1].strip_edges().is_valid_int():
		_aviso_linea(avisos, n, l, "si=%s: la casilla tiene que ser dos enteros, casilla(x,y)" % t)
		return {}
	var estado: String = t.substr(ip + 2)
	if not (estado in ESTADOS_CASILLA):
		_aviso_linea(avisos, n, l, "si=%s: estado de casilla desconocido «%s» (valen: %s)" % [t, estado, ", ".join(ESTADOS_CASILLA)])
		return {}
	return {"neg": false, "tipo": "casilla", "celda": Vector2i(int(xy[0]), int(xy[1])), "estado": estado}

static func _leer_accion(t: String, por_id: Dictionary, n: int, l: String, avisos: Array) -> Dictionary:
	var ref: String = t
	var args: Array = []
	var ip: int = t.find("(")
	# flag.poner(<nombre>) / flag.quitar(<nombre>) (C1): el argumento es un nombre, no un número.
	if t.begins_with(ID_FLAG + "."):
		var acc: String = t.substr(ID_FLAG.length() + 1, (ip if ip >= 0 else t.length()) - ID_FLAG.length() - 1)
		if not (acc in ACCIONES_FLAG):
			_aviso_linea(avisos, n, l, "hace=%s: las flags saben %s" % [t, ", ".join(ACCIONES_FLAG)])
			return {}
		if ip < 0 or not t.ends_with(")"):
			_aviso_linea(avisos, n, l, "hace=%s: se escribe flag.%s(<nivel.sala.hecho>)" % [t, acc])
			return {}
		var nf: String = t.substr(ip + 1, t.length() - ip - 2).strip_edges()
		if not Flags.nombre_valido(nf):
			_aviso_linea(avisos, n, l, "hace=%s: «%s» no es un nombre de flag (nivel.sala.hecho)" % [t, nf])
			return {}
		return {"id": ID_FLAG, "accion": acc, "args": [], "nombre": nf}
	# zona.poner(<estado>[,<segundos>]) / zona.quitar(<estado>) (F4): el primer argumento es un nombre de estado, el segundo un número.
	if t.begins_with(ID_ZONA + "."):
		var accz: String = t.substr(ID_ZONA.length() + 1, (ip if ip >= 0 else t.length()) - ID_ZONA.length() - 1)
		if not (accz in ACCIONES_ZONA):
			_aviso_linea(avisos, n, l, "hace=%s: la zona sabe %s" % [t, ", ".join(ACCIONES_ZONA)])
			return {}
		if ip < 0 or not t.ends_with(")"):
			_aviso_linea(avisos, n, l, "hace=%s: se escribe zona.%s(<estado>%s)" % [t, accz, ",<segundos>" if accz == "poner" else ""])
			return {}
		var az: PackedStringArray = t.substr(ip + 1, t.length() - ip - 2).split(",")
		var estz: String = az[0].strip_edges()
		if BD.estado_mundo(estz).is_empty() or estz == "veneno":
			_aviso_linea(avisos, n, l, "hace=%s: «%s» no es un estado del mundo que se pueda poner (estados_mundo.tsv; el veneno es de las nubes)" % [t, estz])
			return {}
		if az.size() > (2 if accz == "poner" else 1) or (az.size() == 2 and not az[1].strip_edges().is_valid_float()):
			_aviso_linea(avisos, n, l, "hace=%s: argumentos no válidos (zona.poner(<estado>,<segundos>) o zona.quitar(<estado>))" % t)
			return {}
		return {"id": ID_ZONA, "accion": accz, "args": [float(az[1])] if az.size() == 2 else [], "estado": estz}
	if ip >= 0:
		if not t.ends_with(")"):
			_aviso_linea(avisos, n, l, "hace=%s: falta el «)»" % t)
			return {}
		ref = t.substr(0, ip)
		var dentro: String = t.substr(ip + 1, t.length() - ip - 2)
		for a in dentro.split(",", false):
			var s: String = String(a).strip_edges()
			if not s.is_valid_float():
				_aviso_linea(avisos, n, l, "hace=%s: el argumento «%s» no es un número" % [t, s])
				return {}
			args.append(float(s))
	var w: PackedStringArray = ref.split(".")
	if w.size() != 2 or not por_id.has(w[0]):
		_aviso_linea(avisos, n, l, "hace=%s: no hay ninguna pieza «%s» (se escribe <id>.<acción>)" % [t, w[0]])
		return {}
	var pz: Pieza = por_id[w[0]]
	if not ACCIONES.has(pz.tipo) or not (ACCIONES[pz.tipo] as Dictionary).has(w[1]):
		_aviso_linea(avisos, n, l, "hace=%s: una pieza «%s» no sabe «%s»%s" % [t, pz.tipo, w[1], (" (sabe: %s)" % ", ".join((ACCIONES[pz.tipo] as Dictionary).keys())) if ACCIONES.has(pz.tipo) else " (no tiene acciones)"])
		return {}
	var maximo: int = int((ACCIONES[pz.tipo] as Dictionary)[w[1]])
	if args.size() > maximo:
		_aviso_linea(avisos, n, l, "hace=%s: «%s» admite como mucho %d argumento(s)" % [t, w[1], maximo])
		return {}
	return {"id": pz.id, "accion": w[1], "args": args}


# ---------------------------------------------------------------------------------------------------------------------
#  Montar las piezas
# ---------------------------------------------------------------------------------------------------------------------

## Un árbol de primitivas (tronco y copa) para la pieza `arbol` cuando la maqueta no tiene modelo.
static func _arbol_primitivo() -> Node3D:
	var raiz := Node3D.new()
	var tronco := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.18
	cil.bottom_radius = 0.26
	cil.height = 1.6
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.4, 0.28, 0.18)
	cil.material = mt
	tronco.mesh = cil
	tronco.position = Vector3(0.0, 0.8, 0.0)
	raiz.add_child(tronco)
	var copa := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 0.9
	es.height = 1.5
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.36, 0.62, 0.34)
	es.material = mc
	copa.mesh = es
	copa.position = Vector3(0.0, 2.1, 0.0)
	raiz.add_child(copa)
	return raiz

## Avisa de un logro (ver arriba). `nodo` = la pieza que lo origina: de ella sale el punto (1 u por encima de su base) para destello y sonido.
static func _logro(nombre: String, nodo: Node = null) -> void:
	if silencio_logros:
		return
	var f: int = Engine.get_process_frames()
	var repetido: bool = _logro_en.has(nombre) and f - int(_logro_en[nombre]) <= VENTANA_LOGRO
	_apuntar_logro(nombre, nodo, repetido)
	if repetido:
		return
	_logro_en[nombre] = f
	var punto: Vector3 = Vector3.ZERO
	if nodo is Node3D:
		var n3: Node3D = nodo as Node3D
		punto = (n3.global_position if n3.is_inside_tree() else n3.position) + Vector3(0.0, 1.0, 0.0)
	Mundo3D.avisar_logro(nombre, punto, nodo)

## 22/12/2026 (playtest, regla 3): el diario apunta cada logro (también el repetido, marcado) para saber CÓMO se resolvió cada sala; lo lee metricas_partida.py.
## `sala` = la zona donde está la PIEZA: el campo `zona` de siempre es la de la jugadora, que muchas veces lo resuelve desde fuera. Solo se mira al haber logro, nada por fotograma.
static func _apuntar_logro(nombre: String, nodo: Node, repetido: bool) -> void:
	# Las rejas de un cerrojo se llaman «puerta_x_y» en todos los niveles: vale más el nombre del cerrojo.
	var pieza: Node = nodo.get_parent() if nodo is PuertaPuzle and nodo.get_parent() is CerrojoPuzle else nodo
	var datos: Dictionary = {"senal": nombre, "pieza": String(pieza.name) if pieza != null else "", "nivel": "", "sala": "", "repetido": repetido}
	var maqueta: Node = PlayLog3D.instancia.mundo if is_instance_valid(PlayLog3D.instancia) else null
	if is_instance_valid(maqueta):
		datos["nivel"] = str(maqueta.get("nivel")) if maqueta.get("nivel") != null else ""
		var zonas: Zonas3D = maqueta.get_node_or_null("Zonas3D") as Zonas3D
		if zonas != null and nodo is Node3D and nodo.is_inside_tree():
			var sala: Dictionary = zonas.zona_en(Terreno3D.celda_de((nodo as Node3D).global_position))
			datos["sala"] = String(sala.get("nombre", ""))
			var pesa: Dictionary = _lo_que_pesa(maqueta.get("_props") as Node, nodo.get_tree(), zonas, sala) if not repetido and not sala.is_empty() else {}
			if not pesa.is_empty():
				datos["pesa"] = pesa
	PlayLog.event("puzle_logro", datos)

## Qué hay encima de cada placa pisada de la sala: {placa: [lo que pesa]}. Empujar una roca andando no lo apunta ningún otro evento.
static func _lo_que_pesa(piezas: Node, arbol: SceneTree, zonas: Zonas3D, sala: Dictionary) -> Dictionary:
	var res: Dictionary = {}
	if piezas == null:
		return res
	var placas: Dictionary = {}                      # casilla -> nombre de la placa
	for n in piezas.get_children():                  # las piezas cuelgan todas de `_props` (`_contenedor`): sin recorrer el árbol entero
		var pu: Pulsador3D = n as Pulsador3D
		if pu != null and pu.modo == "presencia" and pu.activo and is_same(zonas.zona_en(pu.celda), sala):
			for c in [pu.celda] + pu.bandeja:
				placas[c] = String(pu.name)
	if placas.is_empty():
		return res
	var vistos: Array = []
	for grupo in ["peso", "barriles_polvora", "rompible", "combate3d", "verraco"]:
		for n in arbol.get_nodes_in_group(grupo):
			if not n is Node3D or n in vistos or n.get("roto_ya") == true or n.get("explotado") == true or n.get("en_brazos") == true or n.get("muerto") == true:
				continue
			vistos.append(n)
			if grupo == "rompible" and n is Rompible3D and (n as Rompible3D).tipo == "jarron" and (n as Rompible3D).contenido == "":
				continue                                 # un jarrón vacío no pesa (Peso3D)
			var c: Vector2i = Terreno3D.celda_de((n as Node3D).global_position)
			if placas.has(c):
				var guion: Script = n.get_script() as Script
				var clase: String = String(guion.get_global_name()) if guion != null else ""
				var que: String = String(n.get("tipo")) if grupo == "rompible" else (clase if clase != "" else String(n.name))
				(res.get_or_add(placas[c], []) as Array).append(que)
	var j: Node3D = jugador_nodo(arbol, null)
	if j != null and placas.has(Terreno3D.celda_de(j.global_position)):
		(res.get_or_add(placas[Terreno3D.celda_de(j.global_position)], []) as Array).append("jugadora")
	return res

## El lado (n, e, s, o como Vector2i) en el que queda `c` visto desde `origen`; ZERO si es la misma casilla.
static func _lado_hacia(origen: Vector2i, c: Vector2i) -> Vector2i:
	var d: Vector2i = c - origen
	if d == Vector2i.ZERO:
		return Vector2i.ZERO
	return Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))

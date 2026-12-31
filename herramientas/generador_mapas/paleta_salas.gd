extends RefCounted
## SALAS DE ENEMIGOS (29/12/2026): la PALETA del editor visual y las operaciones sobre el TEXTO de una plantilla `; tipo combate`.
## El texto sigue siendo la fuente de verdad: cada operación recibe el texto y devuelve otro. Aquí no hay ventana ni nodos (se prueba en
## `herramientas/prueba_editor_salas.gd`); la interfaz está en `modo_salas.gd`.
## En una casilla hay UN elemento: una letra del plano (muro, agua, seto, goblin…) o las piezas que caen en ella (el vigía no cuenta: es invisible).
## La excepción es la ASPILLERA, que son las dos cosas a la vez: el seto en el plano y dos trozos de muro
## con una rendija como pieza (`rendija=si`). Quemado el seto queda solo la pieza y sigue siendo una aspillera.
## Tras cada operación `limpiar` rehace solo el vigía, la regla del jabalí, el `aparece_si` del cofre y `; resuelto`.

const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")

const ESTILOS: Array[String] = ["cueva", "bosque", "ruinas"]
const ANCHO_MIN: int = 7
const ALTO_MIN: int = 5
const PREMIO: String = "oro:40+tonico_tinta:1"
const MODELO_PARAPETO: String = "modelo=ss_wall_half_04 dy=-0.16 dz=-0.38 pretil=si"
const MODELO_MURETE: String = "modelo=ss_wall_dmg_02 bajo=si"
const MODELO_ASPILLERA: String = "modelo=ss_wall_dmg_04_half_01 dx=0.289 dz=-0.38 rendija=si"

## La paleta, por grupos y en orden. `letra`: se escribe en el plano · `pieza` (+ `claves`): línea `; pieza` · `pref`: cómo empieza su id ·
## `icono`: la clave de icono del generador ("" = dibujo propio de `modo_salas.gd`) · `arrastra`: se pinta arrastrando.
const PALETA: Array = [
	{"id": "mover", "nombre": "Mover", "grupo": "Herramientas"},
	{"id": "borrar", "nombre": "Borrar", "grupo": "Herramientas"},
	{"id": "puesto", "nombre": "Puesto", "grupo": "Herramientas"},
	{"id": "muro", "nombre": "Muro", "grupo": "Terreno", "letra": "#", "arrastra": true},
	{"id": "suelo", "nombre": "Suelo", "grupo": "Terreno", "letra": ".", "arrastra": true},
	{"id": "agua", "nombre": "Agua", "grupo": "Terreno", "letra": "~", "arrastra": true},
	{"id": "sima", "nombre": "Sima", "grupo": "Terreno", "letra": "_", "arrastra": true},
	{"id": "seto", "nombre": "Seto", "grupo": "Cobertura", "letra": "z", "arrastra": true},
	{"id": "parapeto", "nombre": "Parapeto", "grupo": "Cobertura", "pieza": "decorado", "claves": MODELO_PARAPETO, "pref": "par", "arrastra": true},
	{"id": "murete", "nombre": "Murete bajo", "grupo": "Cobertura", "pieza": "decorado", "claves": MODELO_MURETE, "pref": "mur", "arrastra": true},
	{"id": "aspillera", "nombre": "Aspillera", "grupo": "Cobertura", "letra": "z", "pieza": "decorado", "claves": MODELO_ASPILLERA, "pref": "asp"},
	{"id": "guerrero", "nombre": "Guerrero", "grupo": "Enemigos", "letra": "W", "icono": "guerrero"},
	{"id": "arquero", "nombre": "Arquero", "grupo": "Enemigos", "letra": "A", "icono": "arquero"},
	{"id": "hondero", "nombre": "Hondero", "grupo": "Enemigos", "pieza": "hondero", "pref": "h", "icono": "hondero"},
	{"id": "goblin_escudo", "nombre": "Con escudo", "grupo": "Enemigos", "pieza": "goblin_escudo", "pref": "esc", "icono": "goblin_escudo"},
	{"id": "chaman", "nombre": "Chamán", "grupo": "Enemigos", "pieza": "chaman", "pref": "cham", "icono": "chaman"},
	{"id": "asesino", "nombre": "Asesino", "grupo": "Enemigos", "pieza": "asesino", "pref": "ase", "icono": "asesino"},
	{"id": "limo", "nombre": "Limo", "grupo": "Enemigos", "pieza": "limo", "pref": "li", "icono": "limo"},
	{"id": "limo_fuego", "nombre": "Limo fuego", "grupo": "Enemigos", "pieza": "limo", "claves": "elemento=fuego", "pref": "lif", "icono": "limo_fuego"},
	{"id": "limo_agua", "nombre": "Limo agua", "grupo": "Enemigos", "pieza": "limo", "claves": "elemento=agua", "pref": "lia", "icono": "limo_agua"},
	{"id": "loberno", "nombre": "Loberno", "grupo": "Enemigos", "pieza": "loberno", "pref": "lob", "icono": "loberno"},
	{"id": "jabali", "nombre": "Jabalí madera", "grupo": "Enemigos", "pieza": "verraco", "claves": "mira=s vida=90 barda=madera", "pref": "jabali", "icono": "verraco_madera"},
	{"id": "golem", "nombre": "Gólem", "grupo": "Enemigos", "pieza": "golem", "pref": "gol", "icono": "golem"},
	{"id": "brasero", "nombre": "Brasero", "grupo": "Otros", "pieza": "brasero", "claves": "$MODELO", "pref": "br", "icono": "brasero"},
	{"id": "barril", "nombre": "Barril", "grupo": "Otros", "pieza": "barril", "pref": "bar", "icono": "barril"},
	{"id": "jarron", "nombre": "Jarrón", "grupo": "Otros", "pieza": "jarron", "pref": "jar", "icono": "jarron"},
	{"id": "cofre", "nombre": "Cofre", "grupo": "Otros", "pieza": "cofre", "pref": "cofre", "icono": "cofre_comun"},
]
## Piezas que cuenta un vigía (son Combate3D). El jabalí (`verraco`) no.
const CUENTA_EL_VIGIA: Array[String] = ["hondero", "goblin", "goblin_escudo", "goblin_coraza", "chaman", "druida", "asesino", "limo", "loberno", "golem", "mouro", "gatopedro", "compana", "elemental_jefe"]
## Claves cuyo valor lleva casillas (las mismas que traslada el generador).
const CLAVES_CELDAS: Array[String] = ["celdas", "de", "sala", "en", "camino", "canal", "bloque", "rieles", "ruta", "enlaces", "figuras", "molde", "plato", "cornisa", "bandeja", "tendida", "puestos", "reto_en", "raices"]


static func ficha(pid: String) -> Dictionary:
	for f in PALETA:
		if String(f["id"]) == pid:
			return f
	return {}


# --- Leer ----------------------------------------------------------------------------------------------------------

static func _lineas(t: String) -> Array:
	return Array(t.replace("\r", "").split("\n"))


static func _texto(l: Array) -> String:
	return "\n".join(PackedStringArray(l))


static func _es_fila(l: String) -> bool:
	return l.strip_edges() != "" and not l.begins_with(";")


## Los índices de las líneas que son filas del plano.
static func _indices_filas(l: Array) -> Array:
	var res: Array = []
	for i in range(l.size()):
		if _es_fila(String(l[i])):
			res.append(i)
	return res


static func filas(t: String) -> Array:
	var l: Array = _lineas(t)
	var res: Array = []
	var w: int = 0
	for i in _indices_filas(l):
		res.append(String(l[i]))
		w = maxi(w, String(l[i]).length())
	for i in range(res.size()):
		res[i] = String(res[i]) + " ".repeat(w - String(res[i]).length())
	return res


static func tam(t: String) -> Vector2i:
	var f: Array = filas(t)
	return Vector2i(String(f[0]).length() if not f.is_empty() else 0, f.size())


static func letra_en(t: String, c: Vector2i) -> String:
	var f: Array = filas(t)
	if c.y < 0 or c.y >= f.size() or c.x < 0 or c.x >= String(f[c.y]).length():
		return ""
	return String(f[c.y])[c.x]


## Las palabras de una línea `;` sin el «;» ([] si no es un comentario).
static func _palabras(l: String) -> PackedStringArray:
	return l.substr(1).strip_edges().split(" ", false) if l.begins_with(";") else PackedStringArray()


## Las piezas del texto: [{n (línea), base (1 si es `; cueva pieza`), id, tipo, c, claves}]. Los comodines se valoran con el tamaño del plano.
static func piezas(t: String) -> Array:
	var l: Array = _lineas(t)
	var tm: Vector2i = tam(t)
	var res: Array = []
	for i in range(l.size()):
		var w: PackedStringArray = _palabras(String(l[i]))
		if w.is_empty():
			continue
		var base: int = 1 if w[0] == "cueva" else 0
		if w.size() < base + 5 or w[base] != "pieza":
			continue
		var x: String = Catalogo._con_comodines(w[base + 3], tm.x, tm.y, false)
		var y: String = Catalogo._con_comodines(w[base + 4], tm.x, tm.y, false)
		if not x.is_valid_int() or not y.is_valid_int():
			continue
		var claves: Dictionary = {}
		for k in range(base + 5, w.size()):
			var kv: PackedStringArray = w[k].split("=", true, 1)
			claves[kv[0]] = kv[1] if kv.size() == 2 else ""
		res.append({"n": i, "base": base, "id": w[base + 1], "tipo": w[base + 2], "c": Vector2i(x.to_int(), y.to_int()), "claves": claves})
	return res


static func piezas_en(t: String, c: Vector2i) -> Array:
	return piezas(t).filter(func(p: Dictionary) -> bool: return p["c"] == c and String(p["tipo"]) != "vigia")


## El id de la paleta de una pieza (su tipo, si la paleta no la tiene).
static func id_de_pieza(p: Dictionary) -> String:
	var tipo: String = String(p["tipo"])
	var cl: Dictionary = p["claves"]
	match tipo:
		"decorado":
			if String(cl.get("pretil", "")) == "si":
				return "parapeto"
			if String(cl.get("rendija", "")) == "si":
				return "aspillera"
			return "murete" if String(cl.get("bajo", "")) == "si" else "decorado"
		"verraco":
			return "jabali"
		"limo":
			var el: String = String(cl.get("elemento", ""))
			return "limo_" + el if el == "fuego" or el == "agua" else "limo"
	return tipo


## Qué hay en la casilla: un id de la paleta, el tipo de una pieza que no está en ella, o "" (fuera del plano o «no tocar»).
static func elemento_en(t: String, c: Vector2i) -> String:
	var ps: Array = piezas_en(t, c)
	if not ps.is_empty():
		# Parapeto y murete mandan sobre las medias piezas sueltas de la misma casilla (PtHondero junta dos).
		for p in ps:
			var pid: String = id_de_pieza(p)
			if pid != "decorado":
				return pid
		return "decorado"
	var ch: String = letra_en(t, c)
	if ch == "" or ch == " ":
		return ""
	for f in PALETA:
		if String(f.get("letra", "")) == ch:
			return String(f["id"])
	return "letra " + ch


## Las casillas de `puestos=` de una pieza, en orden.
static func puestos_de(p: Dictionary) -> Array:
	var res: Array = []
	for s in String((p["claves"] as Dictionary).get("puestos", "")).split("+", false):
		var xy: PackedStringArray = s.split(",")
		if xy.size() == 2 and xy[0].is_valid_int() and xy[1].is_valid_int():
			res.append(Vector2i(xy[0].to_int(), xy[1].to_int()))
	return res


static func honderos(t: String) -> Array:
	return piezas(t).filter(func(p: Dictionary) -> bool: return String(p["tipo"]) == "hondero")


static func estilo_de(t: String) -> String:
	for l in _lineas(t):
		var w: PackedStringArray = _palabras(String(l))
		if w.size() >= 2 and w[0] == "bioma":
			return w[1]
	return "bosque"


# --- Escribir ------------------------------------------------------------------------------------------------------

static func _poner_letra(t: String, c: Vector2i, ch: String) -> String:
	var l: Array = _lineas(t)
	var ind: Array = _indices_filas(l)
	var tm: Vector2i = tam(t)
	if c.x < 0 or c.y < 0 or c.x >= tm.x or c.y >= tm.y:
		return t
	var fila: String = String(l[ind[c.y]])
	fila += " ".repeat(maxi(0, c.x + 1 - fila.length()))
	l[ind[c.y]] = fila.substr(0, c.x) + ch + fila.substr(c.x + 1)
	return _texto(l)


## Añade `nueva` detrás de la última línea que empiece por `; <clave>`, o al final.
static func _anadir(t: String, nueva: String, clave: String = "pieza") -> String:
	var l: Array = _lineas(t)
	var tras: int = -1
	for i in range(l.size()):
		var w: PackedStringArray = _palabras(String(l[i]))
		if not w.is_empty() and w[0] == clave:
			tras = i
	if tras < 0:
		while not l.is_empty() and String(l[-1]).strip_edges() == "":
			l.pop_back()
		l.append(nueva)
		l.append("")
	else:
		l.insert(tras + 1, nueva)
	return _texto(l)


static func _quitar_lineas(t: String, ns: Array) -> String:
	var l: Array = _lineas(t)
	ns = ns.duplicate()
	ns.sort()
	ns.reverse()
	for n in ns:
		l.remove_at(int(n))
	return _texto(l)


## Cambia (o quita, con valor null) claves de la línea `n` de una pieza.
static func _poner_claves(t: String, n: int, cambios: Dictionary) -> String:
	var l: Array = _lineas(t)
	var w: PackedStringArray = _palabras(String(l[n]))
	var base: int = 1 if w[0] == "cueva" else 0
	var res: PackedStringArray = w.slice(0, base + 5)
	var hechas: Dictionary = {}
	for k in range(base + 5, w.size()):
		var clave: String = w[k].split("=", true, 1)[0]
		if cambios.has(clave):
			hechas[clave] = true
			if cambios[clave] != null:
				res.append(clave + "=" + String(cambios[clave]))
		else:
			res.append(w[k])
	for clave in cambios:
		if not hechas.has(clave) and cambios[clave] != null:
			res.append(String(clave) + "=" + String(cambios[clave]))
	l[n] = "; " + " ".join(res)
	return _texto(l)


static func _poner_casilla(t: String, n: int, c: Vector2i) -> String:
	var l: Array = _lineas(t)
	var w: PackedStringArray = _palabras(String(l[n]))
	var base: int = 1 if w[0] == "cueva" else 0
	w[base + 3] = str(c.x)
	w[base + 4] = str(c.y)
	l[n] = "; " + " ".join(w)
	return _texto(l)


static func id_libre(t: String, pref: String) -> String:
	var usados: Dictionary = {}
	for p in piezas(t):
		usados[String(p["id"])] = true
	if pref == "cofre" and not usados.has("cofre"):
		return "cofre"
	var k: int = 1
	while usados.has(pref + str(k)):
		k += 1
	return pref + str(k)


## Quita las piezas de `ps` y las reglas `; puzle` que las citen.
static func _quitar_piezas(t: String, ps: Array) -> String:
	if ps.is_empty():
		return t
	var ns: Array = []
	var ids: Array = []
	for p in ps:
		ns.append(int(p["n"]))
		ids.append(String(p["id"]))
	var l: Array = _lineas(t)
	for i in range(l.size()):
		var w: PackedStringArray = _palabras(String(l[i]))
		if w.is_empty() or w[0] != "puzle":
			continue
		for id in ids:
			if RegEx.create_from_string("[= ,+]" + String(id) + "\\.").search(String(l[i])) != null:
				ns.append(i)
				break
	return _quitar_lineas(t, ns)


## Deja la casilla en suelo, sin piezas (sin limpieza automática).
static func _vaciar(t: String, c: Vector2i) -> String:
	if letra_en(t, c) == "":
		return t
	return _poner_letra(_quitar_piezas(t, piezas_en(t, c)), c, ".")


static func borrar(t: String, c: Vector2i) -> String:
	var antes: String = elemento_en(t, c)
	if antes == "suelo" or letra_en(t, c) == "":
		return t
	return limpiar(_vaciar(t, c))


## Pone el elemento `pid` de la paleta en `c`, sustituyendo lo que hubiera.
static func poner(t: String, c: Vector2i, pid: String) -> String:
	var f: Dictionary = ficha(pid)
	if f.is_empty() or letra_en(t, c) == "":
		return t
	# Repetir lo que ya hay no hace nada; a una aspillera sin su seto sí se le vuelve a poner.
	if elemento_en(t, c) == pid and not (f.has("letra") and f.has("pieza") and letra_en(t, c) != String(f["letra"])):
		return t
	var r: String = _vaciar(t, c)
	if not f.has("letra") and not f.has("pieza"):
		return t
	if f.has("letra"):
		r = _poner_letra(r, c, String(f["letra"]))
	if f.has("pieza"):          # la aspillera escribe las dos
		var id: String = id_libre(r, String(f["pref"]))
		var linea: String = "; pieza %s %s %d %d" % [id, f["pieza"], c.x, c.y]
		var claves: String = String(f.get("claves", ""))
		if pid == "hondero":
			claves = "puestos=%d,%d" % [c.x, c.y]
		elif pid == "cofre":
			claves = "abierto=$NIVEL.$ID.%s da=%s" % [id, PREMIO]
		if claves != "":
			linea += " " + claves
		r = _anadir(r, linea)
	return limpiar(r)


## Lleva lo que hay en `a` a `b`, con las casillas de sus claves. Los puestos de un hondero se quedan, salvo el que era su propia casilla.
static func mover(t: String, a: Vector2i, b: Vector2i) -> String:
	var que: String = elemento_en(t, a)
	if a == b or que == "" or que == "suelo" or letra_en(t, b) == "":
		return t
	var r: String = _vaciar(t, b)
	var ps: Array = piezas_en(r, a)
	if ps.is_empty():
		var ch: String = letra_en(r, a)
		return limpiar(_poner_letra(_poner_letra(r, b, ch), a, "."))
	var f: Dictionary = ficha(que)
	if f.has("letra") and f.has("pieza") and letra_en(r, a) == String(f["letra"]):          # su letra del plano se va con las piezas
		r = _poner_letra(_poner_letra(r, b, letra_en(r, a)), a, ".")
	var d: Vector2i = b - a
	for p in ps:
		var n: int = int(p["n"])
		var cambios: Dictionary = {}
		for k in p["claves"]:
			if k == "puestos":
				var nuevos: Array = []
				for q in puestos_de(p):
					var q2: Vector2i = b if q == a else q
					if not nuevos.has(q2):
						nuevos.append(q2)
				cambios[k] = _celdas_txt(nuevos)
			elif CLAVES_CELDAS.has(k):
				cambios[k] = _mapear_celdas(String(p["claves"][k]), func(q: Vector2i) -> Vector2i: return q + d)
		r = _poner_casilla(r, n, b)
		if not cambios.is_empty():
			r = _poner_claves(r, n, cambios)
	return limpiar(r)


static func _celdas_txt(cs: Array) -> String:
	var res: PackedStringArray = PackedStringArray()
	for c in cs:
		res.append("%d,%d" % [c.x, c.y])
	return "+".join(res)


static func _mapear_celdas(v: String, f: Callable) -> String:
	var re: RegEx = RegEx.create_from_string("(-?\\d+),(-?\\d+)")
	var res: String = ""
	var desde: int = 0
	for m in re.search_all(v):
		var q: Vector2i = f.call(Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int()))
		res += v.substr(desde, m.get_start() - desde) + "%d,%d" % [q.x, q.y]
		desde = m.get_end()
	return res + v.substr(desde)


# --- Los puestos del hondero ----------------------------------------------------------------------------------------

## Añade o quita el puesto `c` del hondero `hid` ("" = el último). El último puesto que quede no se quita.
static func alternar_puesto(t: String, c: Vector2i, hid: String = "") -> String:
	var h: Dictionary = _hondero(t, hid)
	if h.is_empty() or letra_en(t, c) == "":
		return t
	var ps: Array = puestos_de(h)
	if ps.has(c):
		if ps.size() <= 1:
			return t
		ps.erase(c)
	else:
		ps.append(c)
	return _poner_claves(t, int(h["n"]), {"puestos": _celdas_txt(ps)})


static func mover_puesto(t: String, hid: String, a: Vector2i, b: Vector2i) -> String:
	var h: Dictionary = _hondero(t, hid)
	if h.is_empty() or a == b or letra_en(t, b) == "":
		return t
	var ps: Array = puestos_de(h)
	var i: int = ps.find(a)
	if i < 0:
		return t
	if ps.has(b):
		ps.remove_at(i)
	else:
		ps[i] = b
	return _poner_claves(t, int(h["n"]), {"puestos": _celdas_txt(ps)})


static func _hondero(t: String, hid: String) -> Dictionary:
	var hs: Array = honderos(t)
	for h in hs:
		if String(h["id"]) == hid:
			return h
	return hs[-1] if not hs.is_empty() else {}


# --- Tamaño ---------------------------------------------------------------------------------------------------------

## La línea del plano que se añade o se quita por el lado `lado` (arriba | abajo | izquierda | derecha): [es_columna, índice].
static func _linea_de_lado(t: String, lado: String, anadir: bool) -> Array:
	var tm: Vector2i = tam(t)
	match lado:
		"arriba":
			return [false, 1]
		"abajo":
			return [false, tm.y - 1 if anadir else tm.y - 2]
		"izquierda":
			return [true, 2]
	return [true, tm.x - 2 if anadir else tm.x - 3]


## Una fila o columna más, por dentro del borde de ese lado. Las piezas y sus listas de casillas se desplazan.
static func crecer(t: String, lado: String) -> String:
	var tm: Vector2i = tam(t)
	if tm.x < 4 or tm.y < 2:
		return t
	var ls: Array = _linea_de_lado(t, lado, true)
	var columna: bool = ls[0]
	var k: int = ls[1]
	var f: Array = filas(t)
	var nuevas: Array = []
	if columna:
		for y in range(f.size()):
			var fila: String = f[y]
			var ch: String = fila[mini(k, fila.length() - 1)] if y == 0 or y == f.size() - 1 else "."
			nuevas.append(fila.substr(0, k) + ch + fila.substr(k))
	else:
		var vecina: String = f[mini(k, f.size() - 1)]
		var nueva: String = ""
		for x in range(tm.x):
			nueva += vecina[x] if x < 2 or x >= tm.x - 2 else "."
		nuevas = f.duplicate()
		nuevas.insert(k, nueva)
	var r: String = _desplazar(t, columna, k, 1)
	return limpiar(_cambiar_filas(r, nuevas))


## Lo que hay en la línea que se quitaría (vacío = se puede quitar sin avisar).
static func contenido_de_linea(t: String, lado: String) -> Array:
	var tm: Vector2i = tam(t)
	var ls: Array = _linea_de_lado(t, lado, false)
	var columna: bool = ls[0]
	var k: int = ls[1]
	var res: Array = []
	var largo: int = tm.y if columna else tm.x
	for i in range(largo):
		var c: Vector2i = Vector2i(k, i) if columna else Vector2i(i, k)
		# Las paredes del borde no cuentan.
		var borde: bool = (i == 0 or i == largo - 1) if columna else (i < 2 or i >= largo - 2)
		var que: String = elemento_en(t, c)
		if que == "" or que == "suelo" or (borde and que == "muro"):
			continue
		var f: Dictionary = ficha(que)
		res.append(String(f.get("nombre", que)))
	for h in honderos(t):
		for q in puestos_de(h):
			if (q.x if columna else q.y) == k:
				res.append("Puesto del hondero")
	return res


static func se_puede_encoger(t: String, lado: String) -> bool:
	var tm: Vector2i = tam(t)
	return tm.x > ANCHO_MIN if lado == "izquierda" or lado == "derecha" else tm.y > ALTO_MIN


## Quita una fila o columna por ese lado, con lo que haya en ella.
static func encoger(t: String, lado: String) -> String:
	if not se_puede_encoger(t, lado):
		return t
	var ls: Array = _linea_de_lado(t, lado, false)
	var columna: bool = ls[0]
	var k: int = ls[1]
	var fuera: Array = piezas(t).filter(func(p: Dictionary) -> bool: return String(p["tipo"]) != "vigia" and ((p["c"].x if columna else p["c"].y) == k))
	var r: String = _quitar_piezas(t, fuera)
	var f: Array = filas(r)
	var nuevas: Array = []
	for y in range(f.size()):
		if columna:
			nuevas.append(String(f[y]).substr(0, k) + String(f[y]).substr(k + 1))
		elif y != k:
			nuevas.append(f[y])
	r = _desplazar(r, columna, k, -1)
	return limpiar(_cambiar_filas(r, nuevas))


static func _cambiar_filas(t: String, nuevas: Array) -> String:
	var l: Array = _lineas(t)
	var ind: Array = _indices_filas(l)
	var sitio: int = int(ind[0])
	ind.reverse()
	for i in ind:
		l.remove_at(int(i))
	for i in range(nuevas.size()):
		l.insert(sitio + i, nuevas[i])
	return _texto(l)


## Las coordenadas del texto tras añadir (paso 1) o quitar (paso -1) la línea `k` (columna o fila).
static func _desplazar(t: String, columna: bool, k: int, paso: int) -> String:
	var l: Array = _lineas(t)
	var mover_v: Callable = func(v: int, fin: bool) -> int:
		if paso > 0:
			return v + 1 if v >= k else v
		return v - 1 if v > k or (fin and v == k) else v
	var eje: int = 0 if columna else 1
	for i in range(l.size()):
		var w: PackedStringArray = _palabras(String(l[i]))
		if w.is_empty():
			continue
		var base: int = 1 if w[0] == "cueva" and w.size() > 1 else 0
		var que: String = w[base]
		if (que == "pieza" and w.size() >= base + 5) or (que == "puzle" and w.size() >= 2):
			var desde: int = 2
			if que == "pieza":
				desde = base + 5
				var j: int = base + 3 + eje
				if w[j].is_valid_int():
					w[j] = str(mover_v.call(w[j].to_int(), false))
			for n in range(desde, w.size()):
				var kv: PackedStringArray = w[n].split("=", true, 1)
				if kv.size() != 2:
					continue
				if CLAVES_CELDAS.has(kv[0]):
					w[n] = kv[0] + "=" + _desplazar_lista(kv[1], eje, k, paso, mover_v)
				elif kv[1].contains("casilla("):
					w[n] = kv[0] + "=" + _mapear_celdas(kv[1], func(q: Vector2i) -> Vector2i:
						q[eje] = mover_v.call(q[eje], false)
						return q)
		elif que == "cofre_salida" and w.size() >= 3:
			if w[1 + eje].is_valid_int():
				w[1 + eje] = str(mover_v.call(w[1 + eje].to_int(), false))
		elif ["muros_ruina", "rampa", "desnivel"].has(que) and w.size() >= 5:
			if w[1 + eje].is_valid_int() and w[3 + eje].is_valid_int():
				w[1 + eje] = str(mover_v.call(w[1 + eje].to_int(), false))
				w[3 + eje] = str(mover_v.call(w[3 + eje].to_int(), true))
		else:
			continue
		l[i] = "; " + " ".join(w)
	return _texto(l)


## «x,y+x0,y0..x1,y1» desplazado: al quitar una línea, los puntos de ella se van y los tramos se acortan.
static func _desplazar_lista(v: String, eje: int, k: int, paso: int, mover_v: Callable) -> String:
	var res: PackedStringArray = PackedStringArray()
	for trozo in v.split("+", false):
		var ext: PackedStringArray = trozo.split("..")
		var a: Variant = Catalogo._punto_txt(ext[0])
		var b: Variant = Catalogo._punto_txt(ext[ext.size() - 1])
		if a == null or b == null:
			res.append(trozo)
			continue
		var pa: Vector2i = a
		var pb: Vector2i = b
		if ext.size() == 1:
			if paso < 0 and pa[eje] == k:
				continue
			pa[eje] = mover_v.call(pa[eje], false)
			res.append("%d,%d" % [pa.x, pa.y])
		else:
			pa[eje] = mover_v.call(pa[eje], false)
			pb[eje] = mover_v.call(pb[eje], true)
			if pb[eje] >= pa[eje]:
				res.append("%d,%d..%d,%d" % [pa.x, pa.y, pb.x, pb.y])
	return "+".join(res)


# --- Limpieza automática ---------------------------------------------------------------------------------------------

static func hay_enemigos(t: String) -> bool:
	return _hay_para_vigia(t) or not _jabalies(t).is_empty()


static func _hay_para_vigia(t: String) -> bool:
	for f in filas(t):
		if String(f).contains("W") or String(f).contains("A"):
			return true
	return piezas(t).any(func(p: Dictionary) -> bool: return CUENTA_EL_VIGIA.has(String(p["tipo"])))


static func _jabalies(t: String) -> Array:
	return piezas(t).filter(func(p: Dictionary) -> bool: return String(p["tipo"]) == "verraco")


## Rehace el vigía, la regla de cada jabalí, la condición de los cofres y `; resuelto` según lo que hay puesto.
static func limpiar(t: String) -> String:
	var tm: Vector2i = tam(t)
	if tm.x == 0:
		return t
	var r: String = t
	# 0. Un hondero sin puestos (se le han quitado al encoger) vuelve a tener el suyo.
	for h in honderos(r):
		if puestos_de(h).is_empty():
			r = _poner_claves(r, int(h["n"]), {"puestos": _celdas_txt([h["c"]])})
	# 1. Las reglas de jabalí de antes fuera (guardando su bandera).
	var re_jab: RegEx = RegEx.create_from_string("^;\\s*puzle\\s+\\S+\\s+cuando=([A-Za-z0-9_]+)\\.derrotado\\s+hace=flag\\.poner\\(\\$NIVEL\\.\\$ID\\.([A-Za-z0-9_]+)\\)\\s*$")
	var ids: Dictionary = {}
	for p in piezas(r):
		ids[String(p["id"])] = String(p["tipo"])
	var banderas: Dictionary = {}
	var fuera: Array = []
	var l: Array = _lineas(r)
	for i in range(l.size()):
		var m: RegExMatch = re_jab.search(String(l[i]))
		if m != null and String(ids.get(m.get_string(1), "verraco")) == "verraco":
			banderas[m.get_string(1)] = m.get_string(2)
			fuera.append(i)
	r = _quitar_lineas(r, fuera)
	# 2. El vigía.
	var vgs: Array = piezas(r).filter(func(p: Dictionary) -> bool: return String(p["tipo"]) == "vigia")
	var vg_id: String = ""
	var vg_flag: String = ""
	if _hay_para_vigia(r):
		var sala: String = "0,0..%d,%d" % [tm.x - 1, tm.y - 1]
		if vgs.is_empty():
			var c: Vector2i = _casilla_libre(r, Vector2i(-1, -1))
			vg_id = id_libre(r, "vg") if ids.has("vg") else "vg"
			vg_flag = "$NIVEL.$ID.limpio"
			r = _anadir(r, "; pieza %s vigia %d %d de=%s flag=%s" % [vg_id, c.x, c.y, sala, vg_flag])
		else:
			var v: Dictionary = vgs[0]
			vg_id = String(v["id"])
			vg_flag = String((v["claves"] as Dictionary).get("flag", "$NIVEL.$ID.limpio"))
			r = _poner_claves(r, int(v["n"]), {"de": sala, "flag": vg_flag})
			var libre: Vector2i = _casilla_libre(r, v["c"])
			if libre != v["c"]:
				r = _poner_casilla(r, int(v["n"]), libre)
	elif not vgs.is_empty():
		r = _quitar_piezas(r, vgs)
	# 3. Una regla por jabalí.
	var condiciones: PackedStringArray = PackedStringArray()
	if vg_flag != "":
		condiciones.append("flag." + vg_flag)
	var jabs: Array = _jabalies(r)
	for j in jabs:
		var id: String = String(j["id"])
		var bandera: String = String(banderas.get(id, "jab_" + id))
		r = _anadir(r, "; puzle gana_%s cuando=%s.derrotado hace=flag.poner($NIVEL.$ID.%s)" % [id, id, bandera], "puzle")
		condiciones.append("flag.$NIVEL.$ID." + bandera)
	# 4. Los cofres: aparecen (o se abren) al limpiar. Los que piden otra cosa (una llave, un objeto) no se tocan.
	var cond: Variant = "+".join(condiciones) if not condiciones.is_empty() else null
	for p in piezas(r):
		if String(p["tipo"]) != "cofre":
			continue
		var cl: Dictionary = p["claves"]
		var clave: String = "abre_si" if cl.has("abre_si") else "aparece_si"
		var antes: String = String(cl.get(clave, ""))
		if antes != "" and RegEx.create_from_string("^flag\\.\\$NIVEL\\.\\$ID\\.\\w+(\\+flag\\.\\$NIVEL\\.\\$ID\\.\\w+)*$").search(antes) == null:
			continue
		r = _poner_claves(r, int(p["n"]), {clave: cond})
	# 5. `; resuelto`.
	var resuelto: String = vg_id + ".todos_derrotados" if vg_id != "" else (String(jabs[0]["id"]) + ".derrotado" if not jabs.is_empty() else "")
	return _poner_directiva(r, "resuelto", resuelto)


## La casilla preferida si es suelo sin nada; si no, la primera que lo sea.
static func _casilla_libre(t: String, preferida: Vector2i) -> Vector2i:
	if elemento_en(t, preferida) == "suelo":
		return preferida
	var tm: Vector2i = tam(t)
	for y in range(tm.y):
		for x in range(tm.x):
			if elemento_en(t, Vector2i(x, y)) == "suelo":
				return Vector2i(x, y)
	return preferida if preferida.x >= 0 else Vector2i.ZERO


## Pone (o quita, con "") la línea `; <clave> <valor>`.
static func _poner_directiva(t: String, clave: String, valor: String) -> String:
	var l: Array = _lineas(t)
	for i in range(l.size()):
		var w: PackedStringArray = _palabras(String(l[i]))
		if not w.is_empty() and w[0] == clave:
			if valor == "":
				l.remove_at(i)
			else:
				l[i] = "; %s %s" % [clave, valor]
			return _texto(l)
	if valor == "":
		return t
	var sitio: int = 0
	for i in range(l.size()):
		var w: PackedStringArray = _palabras(String(l[i]))
		if not w.is_empty() and ["catalogo", "titulo", "tipo", "necesita", "validacion"].has(w[0]):
			sitio = i + 1
	l.insert(sitio, "; %s %s" % [clave, valor])
	return _texto(l)


static func con_estilo(t: String, estilo: String) -> String:
	return _poner_directiva(t, "bioma", estilo)


# --- Avisos en lenguaje llano (no impiden guardar) --------------------------------------------------------------------

## ¿Se puede andar por la casilla?
static func pisable(t: String, c: Vector2i) -> bool:
	var ch: String = letra_en(t, c)
	if ch == "" or "#~_zT".contains(ch):
		return false
	return not piezas_en(t, c).any(func(p: Dictionary) -> bool: return ["decorado", "barril", "jarron", "brasero", "cofre"].has(String(p["tipo"])))


static func cubre(t: String, c: Vector2i) -> bool:
	var ch: String = letra_en(t, c)
	return ch == "#" or ch == "z" or piezas_en(t, c).any(func(p: Dictionary) -> bool: return String(p["tipo"]) == "decorado")


static func _camino(t: String, a: Vector2i, b: Vector2i) -> bool:
	var vistos: Dictionary = {a: true}
	var cola: Array = [a]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_back()
		if c == b:
			return true
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var v: Vector2i = c + d
			if not vistos.has(v) and pisable(t, v):
				vistos[v] = true
				cola.append(v)
	return false


static func _recta_libre(t: String, a: Vector2i, b: Vector2i) -> bool:
	var pasos: int = maxi(1, int(Vector2(b - a).length() * 4.0))
	for i in range(pasos + 1):
		var p: Vector2 = Vector2(a).lerp(Vector2(b), float(i) / pasos)
		if not pisable(t, Vector2i(p.round())):
			return false
	return true


static func avisos(t: String) -> Array:
	var res: Array = []
	if not hay_enemigos(t):
		res.append("La sala no tiene enemigos.")
	var hs: Array = honderos(t)
	for k in range(hs.size()):
		var quien: String = "El hondero" if hs.size() == 1 else "El hondero %d" % (k + 1)
		var ps: Array = puestos_de(hs[k])
		if ps.size() < 2:
			res.append("%s tiene un solo puesto: no se moverá. Añade otro con «Puesto»." % quien)
		var buenos: Array = []
		for i in range(ps.size()):
			if not pisable(t, ps[i]):
				var encima: Dictionary = ficha(elemento_en(t, ps[i]))
				if String(encima.get("grupo", "")) in ["Cobertura", "Enemigos", "Otros"]:
					var articulo: String = "una" if String(encima["id"]) == "aspillera" else "un"
					res.append("%s: el puesto %d está ocupado por %s %s." % [quien, i + 1, articulo, String(encima["nombre"]).to_lower()])
				else:
					res.append("%s: el puesto %d no está sobre suelo." % [quien, i + 1])
				continue
			buenos.append(i)
			if not cubre(t, ps[i] + Vector2i.DOWN):
				res.append("%s: el puesto %d no tiene cobertura justo debajo (seto, parapeto, murete, aspillera o muro)." % [quien, i + 1])
		for a in range(buenos.size()):
			for b in range(a + 1, buenos.size()):
				var i: int = buenos[a]
				var j: int = buenos[b]
				if not _camino(t, ps[i], ps[j]):
					res.append("%s: no hay camino andando del puesto %d al %d." % [quien, i + 1, j + 1])
				elif not _recta_libre(t, ps[i], ps[j]):
					res.append("%s: entre los puestos %d y %d hay algo en medio; corre en línea recta y puede atascarse." % [quien, i + 1, j + 1])
	return res


# --- Salas nuevas ----------------------------------------------------------------------------------------------------

static func _cabecera(id: String, titulo: String) -> Array:
	return ["; catalogo " + id, "; titulo " + titulo, "; tipo combate", "; necesita -", "; validacion pendiente", "; solo_mano si", "; espejo si", "; bioma bosque"]


static func _titulo(id: String) -> String:
	return id.replace("_", " ").capitalize()


## Sala vacía de 13 × 9: dos de pared a cada lado, una arriba y la antesala abajo.
static func base_vacia(id: String) -> String:
	var l: Array = _cabecera(id, _titulo(id))
	l.append("#############")
	for _y in range(7):
		l.append("##.........##")
	l.append(".............")
	l.append("; muros_ruina 0 0 12 8")
	return _texto(l) + "\n"


## «El hondero tras la aspillera»: la sala de PtHondero que Pablo aceptó, pasada a plantilla (una columna y dos filas menos de borde).
## El puesto del centro es una ASPILLERA entre dos parapetos, tapada por un seto. Quemado el seto entra el tiro recto, pero ella no cabe.
static func base_hondero(id: String) -> String:
	var l: Array = _cabecera(id, "El hondero tras la aspillera")
	l.append_array(["#################", "##.............##", "##......z......##", "##.............##", "##.............##", "##.............##",
		"##.............##", ".................", "; muros_ruina 0 0 16 7", "; pieza h1 hondero 3 1 puestos=3,1+8,1+13,1"])
	for x in [2, 3, 4, 7, 9, 12, 13, 14]:
		l.append("; pieza p%d decorado %d 2 %s" % [x, x, MODELO_PARAPETO])
	for x in [5, 6, 10, 11]:
		l.append("; pieza b%da decorado %d 2 modelo=ss_wall_half_04 escala=0.5 dx=-0.25 dz=-0.38 bajo=si" % [x, x])
		l.append("; pieza b%db decorado %d 2 modelo=ss_wall_half_04 escala=0.5 dx=0.25 dz=-0.38" % [x, x])
	l.append("; pieza asp1 decorado 8 2 " + MODELO_ASPILLERA)
	l.append("; pieza cofre cofre 8 4 abierto=$NIVEL.$ID.cofre da=" + PREMIO)
	return limpiar(_texto(l) + "\n")

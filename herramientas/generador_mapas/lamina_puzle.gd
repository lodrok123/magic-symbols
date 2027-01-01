extends RefCounted
## 10/12 · LÁMINA DE UN PUZLE DEL CATÁLOGO. Pablo diseña un concepto como plantilla (`catalogo/<id>.txt`) más una lámina a mano (plano, tres pasos, vista del juego) para juzgar de un vistazo
## si el concepto es bueno antes de jugarlo. Esto hace lo mismo SOLO, como primer filtro rápido (no sustituye a las suyas): el plano y el texto salen de la plantilla y la vista de la derecha es
## una CAPTURA REAL del juego (la plantilla puesta por el generador, las piezas de verdad y Mid a la entrada). Lo común (leer la plantilla y dibujar) vive aquí; la captura, en
## `herramientas/lamina_puzle.gd`:
##   godot --path . --script res://herramientas/lamina_puzle.gd -- <id> [<id>…]        (con VENTANA: tiene que renderizar)
## Escribe `docs/laminas_puzles/<id>_juego.png` (620 × 620, la captura) y `docs/laminas_puzles/<id>.png` (1800 × 720, la lámina).
##
## Lo que lee de la plantilla (todo opcional salvo el plano):
##   ; titulo · ; tipo · ; dificultad · ; pide · ; necesita · ; validacion · ; entrada (lado de la puerta, de serie s)
##   ; paso <n> <título> | <texto>     (NUEVA, hasta tres) los pasos de la columna central. Sin ellas se deducen de la solución.
##   ; prueba solucion A: …            la ruta del plano: `cruza a:b a c:d` (andar, línea de rayas), `desde x:y` (dónde se para a tirar), `golpe <elem> <pieza|x:y>` (flecha continua con el número
##                                     del disparo), `empuja <pieza> <dir> <n>` (flecha continua gris) y `abre <cofre>`. Lo que no se entiende (esperas, `nunca`, `reposo`…) se salta sin decir nada.

const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const EditorPlantilla = preload("res://herramientas/generador_mapas/editor_plantilla.gd")
const Paleta = preload("res://herramientas/generador_mapas/paleta_salas.gd")

const DIR: String = "res://docs/laminas_puzles/"
const TAM_LAMINA: Vector2i = Vector2i(1800, 720)
const TAM_JUEGO: int = 620

const DIRS: Dictionary = {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "o": Vector2i(-1, 0)}
const NOMBRE_LADO: Dictionary = {"n": "NORTE", "s": "SUR", "e": "ESTE", "o": "OESTE"}
const NOMBRE_DIR: Dictionary = {"n": "al norte", "s": "al sur", "e": "al este", "o": "al oeste"}
const COLOR_ELEMENTO: Dictionary = {"fuego": Color("ff8538"), "agua": Color("5cb8ff"), "tierra": Color("c49a5a"), "aire": Color("d6f0e8"), "hielo": Color("a8e6ff"), "rayo": Color("6aa7ff"),
	"luz": Color("fff0a0"), "sombra": Color("a78bd8")}


# ---------------------------------------------------------------------------------------------------------------------
#  Rutas y existencia (lo que usan la biblioteca y el editor)
# ---------------------------------------------------------------------------------------------------------------------

static func ruta_lamina(id: String) -> String:
	return DIR + id + ".png"


static func ruta_juego(id: String) -> String:
	return DIR + id + "_juego.png"


## La ruta de la lámina de `id` SOLO si el archivo existe ("" si no).
static func lamina_si_existe(id: String) -> String:
	var r: String = ruta_lamina(id)
	return r if id != "" and FileAccess.file_exists(r) else ""


## La lámina de `id` como textura reducida a `ancho` píxeles (la carga a petición y la guarda en una caché por ruta + fecha del archivo: una lámina rehecha se recarga sola). null si no existe.
static var _cache: Dictionary = {}

static func textura(id: String, ancho: int = 560) -> Texture2D:
	var r: String = lamina_si_existe(id)
	if r == "":
		return null
	var clave: String = "%s|%d" % [r, ancho]
	var fecha: int = FileAccess.get_modified_time(r)
	var c: Variant = _cache.get(clave)
	if c != null and int((c as Array)[0]) == fecha:
		return (c as Array)[1] as Texture2D
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(r))
	if img == null or img.is_empty():
		return null
	if img.get_width() > ancho:
		img.resize(ancho, maxi(1, int(round(float(img.get_height()) * ancho / img.get_width()))), Image.INTERPOLATE_LANCZOS)
	var t: ImageTexture = ImageTexture.create_from_image(img)
	_cache[clave] = [fecha, t]
	return t


# ---------------------------------------------------------------------------------------------------------------------
#  Las SALAS DE ENEMIGOS del editor visual (29/12): su lámina enseña lo que hay, no una solución. Las demás láminas no cambian.
# ---------------------------------------------------------------------------------------------------------------------

## `; tipo combate` + `; solo_mano si`.
static func es_sala(e: Dictionary) -> bool:
	return Catalogo.es_combate(e) and bool(e.get("solo_mano", false))


## La línea de «Runas» del pie ("" en las salas de enemigos: no se resuelven con una runa ni empujando).
static func linea_runas(e: Dictionary) -> String:
	if es_sala(e):
		return ""
	var nec: String = Catalogo.necesita_dicho(e)
	return "Runas: " + (nec if nec != "" else "ninguna (se resuelve empujando)")


## Lo que hace cada cobertura, para la leyenda.
const LEYENDA_COBERTURA: Dictionary = {"seto": "para las flechas; el fuego lo quema", "parapeto": "para las flechas", "murete": "no se cruza; los hechizos pasan por encima",
	"aspillera": "la tapa un seto; quemado, los hechizos pasan y ella no cabe"}


## Dónde empieza cada enemigo: [[pid, casilla]].
static func enemigos_en(t: String) -> Array:
	var res: Array = []
	var tm: Vector2i = Paleta.tam(t)
	for y in range(tm.y):
		for x in range(tm.x):
			var pid: String = Paleta.elemento_en(t, Vector2i(x, y))
			if String(Paleta.ficha(pid).get("grupo", "")) == "Enemigos":
				res.append([pid, Vector2i(x, y)])
	return res


## Lo que la columna central dice de una sala, sacado de su texto: {enemigos, cobertura, otros: [{pid, nombre, n}], puestos: bool, notas: [líneas]}.
## El vigía no sale (es invisible). `notas` son los comentarios sueltos de quien hizo la sala.
static func datos_sala(t: String) -> Dictionary:
	var cuenta: Dictionary = {}
	var orden: Array = []
	var tm: Vector2i = Paleta.tam(t)
	for y in range(tm.y):
		for x in range(tm.x):
			var pid: String = Paleta.elemento_en(t, Vector2i(x, y))
			if pid == "" or pid == "muro" or pid == "suelo":
				continue
			if not cuenta.has(pid):
				orden.append(pid)
			cuenta[pid] = int(cuenta.get(pid, 0)) + 1
	var res: Dictionary = {"enemigos": [], "cobertura": [], "otros": [], "puestos": not Paleta.honderos(t).is_empty(), "notas": []}
	for f in Paleta.PALETA:                                   # en el orden de la paleta
		var pid: String = f["id"]
		if not cuenta.has(pid):
			continue
		var clave: String = "enemigos" if f["grupo"] == "Enemigos" else ("cobertura" if f["grupo"] == "Cobertura" else "otros")
		(res[clave] as Array).append({"pid": pid, "nombre": String(f["nombre"]), "n": int(cuenta[pid])})
	for pid in orden:
		if Paleta.ficha(pid).is_empty():
			(res["otros"] as Array).append({"pid": pid, "nombre": "Otra pieza: " + String(pid), "n": int(cuenta[pid])})
	for p in Paleta.piezas(t):
		if String(p["tipo"]) == "cofre" and (p["claves"] as Dictionary).has("aparece_si"):
			for o in res["otros"]:
				if o["pid"] == "cofre":
					o["nombre"] = "Cofre (sale al vencerlos)"
	for l in t.replace("\r", "").split("\n"):
		if not l.begins_with(";"):
			continue
		var cuerpo: String = l.substr(1).strip_edges()
		if cuerpo == "" or "=-#·*".contains(cuerpo[0]) or Catalogo.DIRECTIVAS.has(cuerpo.get_slice(" ", 0).trim_suffix(":").to_lower()):
			continue
		(res["notas"] as Array).append(cuerpo)
	return res


# ---------------------------------------------------------------------------------------------------------------------
#  Leer la plantilla
# ---------------------------------------------------------------------------------------------------------------------

## Un número o una suma/resta sencilla («5-1», que sale de `$XC-1`). null si no se entiende.
static func _entero(s: String) -> Variant:
	if s.is_valid_int():
		return s.to_int()
	var ex: Expression = Expression.new()
	if s == "" or ex.parse(s) != OK:
		return null
	var v: Variant = ex.execute([], null, false)
	return int(v) if (v is int or v is float) and not ex.has_execute_failed() else null


## «x:y» (con comodines ya puestos) → Vector2i, o null.
static func casilla(t: String) -> Variant:
	var p: PackedStringArray = t.split(":")
	if p.size() != 2:
		return null
	var x: Variant = _entero(p[0])
	var y: Variant = _entero(p[1])
	return Vector2i(int(x), int(y)) if x != null and y != null else null


static func _comodines(s: String, tw: int, th: int) -> String:
	return s.replace("$XC-1", str(int((tw - 1) * 0.5) - 1)).replace("$XC+1", str(int((tw - 1) * 0.5) + 1)).replace("$XC", str(int((tw - 1) * 0.5))).replace("$X1", str(tw - 1)).replace("$Y1", str(th - 1))


## Las casillas de una lista `celdas=x,y+x,y` (también rangos `x,y..x,y`).
static func _lista_celdas(v: String) -> Array:
	var res: Array = []
	for parte in v.split("+", false):
		var ab: PackedStringArray = parte.split("..")
		var a: PackedStringArray = ab[0].split(",")
		var b: PackedStringArray = (ab[1] if ab.size() > 1 else ab[0]).split(",")
		if a.size() < 2 or b.size() < 2 or not (a[0].is_valid_int() and a[1].is_valid_int() and b[0].is_valid_int() and b[1].is_valid_int()):
			continue
		for y in range(a[1].to_int(), b[1].to_int() + 1):
			for x in range(a[0].to_int(), b[0].to_int() + 1):
				res.append(Vector2i(x, y))
	return res


## Las piezas de la plantilla: [{id, tipo, x, y, celdas: Array[Vector2i], par: Dictionary}] (casillas locales; solo las que tienen casilla numérica).
static func piezas(e: Dictionary, tw: int, th: int) -> Array:
	var res: Array = []
	for l in e.get("lineas", []):
		var t: PackedStringArray = Catalogo._con_comodines(String(l), tw, th, false).substr(1).strip_edges().split(" ", false)
		if t.size() < 5 or t[0] != "pieza" or not t[3].is_valid_int() or not t[4].is_valid_int():
			continue
		var par: Dictionary = {}
		var celdas: Array = []
		for k in range(5, t.size()):
			var kv: PackedStringArray = t[k].split("=", true, 1)
			if kv.size() == 2:
				par[kv[0]] = kv[1]
				if kv[0] == "celdas":
					celdas = _lista_celdas(kv[1])
		res.append({"id": t[1], "tipo": t[2], "x": t[3].to_int(), "y": t[4].to_int(), "celdas": celdas, "par": par})
	return res


## El lado de la entrada de la plantilla (`; entrada`, de serie «s»).
static func lado_entrada(e: Dictionary) -> String:
	var l: Array = e.get("entrada", [])
	return String(l[0]) if not l.is_empty() else "s"


## La casilla local donde se para Mid al entrar: la del medio del borde de la entrada, DENTRO del plano; si hay una pieza encima (o es pared o vacío) se da un paso hacia fuera, que es el
## suelo de la antesala (justo donde empiezan las soluciones de `eco_gemelo`: `cruza 1:3 a 1:0`).
static func casilla_entrada(e: Dictionary, tw: int, th: int) -> Vector2i:
	var lado: String = lado_entrada(e)
	var d: Vector2i = DIRS[lado]
	var c: Vector2i = Vector2i(int((tw - 1) * 0.5), th - 1)
	match lado:
		"n":
			c = Vector2i(int((tw - 1) * 0.5), 0)
		"e":
			c = Vector2i(tw - 1, int((th - 1) * 0.5))
		"o":
			c = Vector2i(0, int((th - 1) * 0.5))
	var filas: Array = Catalogo._filas_estiradas(e, tw)
	var ocupadas: Dictionary = {}
	for p in piezas(e, tw, th):
		if String(p["tipo"]) == "secuencia":
			continue                                        # la clave oculta no ocupa la casilla a la vista
		ocupadas[Vector2i(int(p["x"]), int(p["y"]))] = true
		for cc in (p["celdas"] as Array):
			ocupadas[cc] = true
	var interior: Callable = func(q: Vector2i) -> bool:
		if q.x < 0 or q.y < 0 or q.y >= filas.size() or q.x >= String(filas[q.y]).length():
			return false
		return String(filas[q.y])[q.x] != "#" and String(filas[q.y])[q.x] != " "
	if bool(interior.call(c)) and not ocupadas.has(c):
		return c
	return c + d


## Los pasos de la lámina (`; paso <n> <título> | <texto>`): [[título, texto]] ordenados por n. Los lee `Catalogo.leer_texto` (clave `pasos`); este los devuelve de una plantilla.
static func pasos_de(e: Dictionary) -> Array:
	return (e.get("pasos", []) as Array).duplicate()


## La primera solución de las `; prueba solucion …` (el texto tras los «:» del nombre) o "" si no hay.
static func texto_solucion(e: Dictionary) -> String:
	for t in e.get("pruebas", []):
		var s: String = String(t)
		var i: int = s.find(":")
		if i > 0 and s.substr(0, i).strip_edges().begins_with("solucion"):
			return s.substr(i + 1).strip_edges()
	return ""


const BLOQUEAN: Array[String] = ["cofre", "mural", "roca", "roca_empujable", "receptor", "puerta", "reja", "brasero", "bloque", "columna", "estatua"]
const NOMBRE_GLIFO: Dictionary = {"flecha": "Flecha", "linea_x": "Haz", "linea_z": "Muro", "haz": "Haz", "muro": "Muro", "linea": "Haz", "raido": "Pulso", "barrera": "Barrera", "pulso": "Crecer", "retardo": "Carga"}
## [artículo, singular, plural] de lo que se nombra en los textos de la lámina.
const NOMBRES: Dictionary = {"brasero": ["el", "brasero", "los braseros"], "cofre": ["el", "cofre", "los cofres"], "mural": ["el", "mural", "los murales"], "placa": ["la", "placa", "las placas"],
	"roca": ["la", "roca", "las rocas"], "receptor": ["el", "receptor", "los receptores"], "reja": ["la", "reja", "las rejas"], "puerta": ["la", "puerta", "las puertas"],
	"veta": ["la", "veta", "las vetas"], "raiz": ["la", "raíz", "las raíces"], "bancal": ["el", "bancal", "los bancales"], "puente": ["el", "puente", "los puentes"]}


## El nombre de un glifo como lo ve la jugadora (`Sigils.NOMBRE_VISIBLE` y el libro: raido = Pulso, linea = Haz…). «flecha+raido» → «Flecha + Pulso».
static func nombre_glifos(g: String) -> String:
	var res: PackedStringArray = PackedStringArray()
	for x in g.split("+", false):
		res.append(String(NOMBRE_GLIFO.get(x, x.replace("_", " ").capitalize())))
	return " + ".join(res)


## El tipo «de jugadora» de una pieza: pulsador → placa, roca_empujable → roca, puerta con modelo reja → reja, bancal con modelo surco → raíz.
static func canon(p: Dictionary) -> String:
	var t: String = String(p["tipo"])
	var par: Dictionary = p.get("par", {})
	match t:
		"pulsador":
			return "placa"
		"roca_empujable":
			return "roca"
		"puerta":
			return "reja" if String(par.get("modelo", "")) == "reja" else "puerta"
		"bancal":
			return "raiz" if String(par.get("modelo", "")) == "surco" else "bancal"
	return t


static func _nombre(k: String) -> Array:
	if NOMBRES.has(k):
		return NOMBRES[k]
	var base: String = k.split("_")[0]
	return ["la" if FEMENINOS.has(base) else "el", base, base + "s"]


const FEMENINOS: Array[String] = ["roca", "puerta", "reja", "veta", "palanca", "cuerda", "balsa", "compuerta", "vagoneta", "trampa", "tinaja", "columna", "losa", "plataforma", "raiz", "rampa", "placa"]


## La pieza (no oculta) que hay en la casilla `c` (o que la cubre con `celdas`), o null.
static func pieza_en(ps: Array, c: Vector2i) -> Variant:
	for p in ps:
		if String(p["tipo"]) == "secuencia":
			continue
		if Vector2i(int(p["x"]), int(p["y"])) == c or (p["celdas"] as Array).has(c):
			return p
	return null


## Lo que hay en la casilla: el tipo de jugadora de la pieza, «brasero» si es la letra T del plano, o "".
static func clase_en(e: Dictionary, tw: int, th: int, ps: Array, c: Vector2i) -> String:
	var p: Variant = pieza_en(ps, c)
	if p != null:
		return canon(p)
	var filas: Array = Catalogo._filas_estiradas(e, tw)
	if c.y >= 0 and c.y < filas.size() and c.x >= 0 and c.x < String(filas[c.y]).length() and String(filas[c.y])[c.x] == "T":
		return "brasero"
	return ""


## Dónde cae una casilla en la sala: {lat: -1 izquierda | 0 | 1 derecha, ver: -1 fondo (norte) | 0 | 1 delante (sur)}.
static func rel(c: Vector2i, tw: int, th: int) -> Dictionary:
	var fx: float = (float(c.x) + 0.5) / float(maxi(tw, 1))
	var fy: float = (float(c.y) + 0.5) / float(maxi(th, 1))
	return {"lat": -1 if fx < 0.36 else (1 if fx > 0.64 else 0), "ver": -1 if fy < 0.25 else (1 if fy > 0.85 else 0)}


## «derecha», «fondo», «fondo a la izquierda», «centro».
static func rel_corto(c: Vector2i, tw: int, th: int) -> String:
	var r: Dictionary = rel(c, tw, th)
	var lat: String = "a la izquierda" if int(r["lat"]) < 0 else ("a la derecha" if int(r["lat"]) > 0 else "")
	var ver: String = "fondo" if int(r["ver"]) < 0 else ("delante" if int(r["ver"]) > 0 else "")
	if ver != "" and lat != "":
		return "%s %s" % [ver, lat]
	if lat != "":
		return lat.trim_prefix("a la ")
	return ver if ver != "" else "centro"


## «de la izquierda», «del fondo»… para distinguir una de varias piezas iguales.
static func rel_de(c: Vector2i, tw: int, th: int) -> String:
	var r: Dictionary = rel(c, tw, th)
	if int(r["lat"]) != 0:
		return "de la izquierda" if int(r["lat"]) < 0 else "de la derecha"
	if int(r["ver"]) != 0:
		return "del fondo" if int(r["ver"]) < 0 else "de delante"
	return "del centro"


## «la placa de la izquierda» (con el apellido solo si hay otra igual en la plantilla).
static func desc_objeto(e: Dictionary, tw: int, th: int, ps: Array, clase: String, c: Vector2i) -> String:
	var n: Array = _nombre(clase)
	var cuantas: int = 0
	for p in ps:
		if String(p["tipo"]) != "secuencia" and canon(p) == clase:
			cuantas += 1
	if clase == "brasero":
		var filas: Array = Catalogo._filas_estiradas(e, tw)
		for y in range(filas.size()):
			for x in range(String(filas[y]).length()):
				if String(filas[y])[x] == "T" and pieza_en(ps, Vector2i(x, y)) == null:
					cuantas += 1
	var s: String = "%s %s" % [n[0], n[1]]
	if cuantas > 1:
		s += " " + rel_de(c, tw, th)
	return s


## «a el mural» → «al mural»; «a la raíz»; «a los braseros».
static func _a(destino: String) -> String:
	return ("al " + destino.substr(3)) if destino.begins_with("el ") else ("a " + destino)


static func _lista_y(items: PackedStringArray) -> String:
	if items.size() <= 1:
		return "".join(items)
	var ult: String = items[items.size() - 1]
	return ", ".join(items.slice(0, items.size() - 1)) + (" e " if ult.begins_with("i") or ult.begins_with("hi") else " y ") + ult


## ¿Puede pisar `c` la jugadora? (`bloq`: casillas con una pieza que estorba, ya al día con lo empujado.)
static func _libre(filas: Array, ps: Array, bloq: Dictionary, c: Vector2i) -> bool:
	if bloq.has(c):
		return false
	if c.y < 0 or c.y >= filas.size() or c.x < 0 or c.x >= String(filas[c.y]).length():
		return true                                          # fuera del plano: la antesala
	var ch: String = String(filas[c.y])[c.x]
	if ch == "#" or ch == " " or ch == "T":
		return false
	if ch == "~" or ch == "c":
		var p: Variant = pieza_en(ps, c)
		return p != null and String(p["tipo"]) == "puente"
	return true


## El camino de `a` a `b` por casillas (cuatro direcciones, pocos giros, sin pisar lo que estorba y evitando lo ya dibujado): [casillas de a a b]. Si no hay, [a, b].
static func camino(a: Vector2i, b: Vector2i, filas: Array, ps: Array, bloq: Dictionary, usadas: Dictionary, th: int, tw: int) -> Array:
	if a == b:
		return [a]
	var dirs: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var lo: Vector2i = Vector2i(mini(mini(a.x, b.x), 0) - 1, mini(mini(a.y, b.y), 0) - 1)
	var hi: Vector2i = Vector2i(maxi(maxi(a.x, b.x), tw - 1) + 1, maxi(maxi(a.y, b.y), th - 1) + 1)
	var coste: Dictionary = {}
	var previo: Dictionary = {}
	var abiertos: Array = [[0.0, a, -1]]
	coste[[a, -1]] = 0.0
	var fin: Variant = null
	while not abiertos.is_empty():
		var mi: int = 0
		for i in range(abiertos.size()):
			if float(abiertos[i][0]) < float(abiertos[mi][0]):
				mi = i
		var cur: Array = abiertos.pop_at(mi)
		var c: Vector2i = cur[1]
		var d0: int = cur[2]
		if float(cur[0]) > float(coste.get([c, d0], INF)) + 0.0001:
			continue
		if c == b:
			fin = [c, d0]
			break
		for di in range(4):
			var n: Vector2i = c + dirs[di]
			if n.x < lo.x or n.y < lo.y or n.x > hi.x or n.y > hi.y:
				continue
			if n != b and not _libre(filas, ps, bloq, n):
				continue
			var k: float = 1.0 + (0.6 if d0 >= 0 and d0 != di else 0.0) + (1.2 if usadas.has(n) else 0.0) + (0.5 if n.x < 0 or n.y < 0 or n.x >= tw or n.y >= th else 0.0)
			var nc: float = float(cur[0]) + k
			if nc < float(coste.get([n, di], INF)):
				coste[[n, di]] = nc
				previo[[n, di]] = [c, d0]
				abiertos.append([nc, n, di])
	if fin == null:
		return [a, b]
	var res: Array = [b]
	var s: Array = fin
	while previo.has(s):
		s = previo[s]
		res.push_front(s[0])
	return res


## LA RUTA de la solución en casillas locales. Devuelve {acciones: [...], trazos: [...], inicio: Vector2i, fin: Vector2i}:
##   acciones: [{k: golpe|cruza|empuja|abre, …}] en el orden de la solución (para deducir los pasos del texto).
##   trazos:   [{t: anda|hechizo|empuje|abre, a, b, elem, n, puntos}] lo que se dibuja: `anda` = el camino REAL de la jugadora por casillas (`puntos`; los «cruza a:b a c:d» son
##             un solo tramo desde donde estaba, porque el `a` solo es el sitio de partida de la prueba), `hechizo` y `empuje` = flechas rectas, `abre` = el cofre. `n` = el número del disparo
##             dentro de su GRUPO (disparos seguidos al mismo tipo de objetivo; 0 si el grupo es de uno solo).
## Lo que no se puede leer (casilla mal escrita, pieza que no existe, pasos de espera…) se salta.
static func ruta(e: Dictionary, tw: int, th: int) -> Dictionary:
	var res: Dictionary = {"acciones": [], "trazos": [], "inicio": casilla_entrada(e, tw, th), "fin": casilla_entrada(e, tw, th)}
	var texto: String = _comodines(texto_solucion(e), tw, th)
	if texto == "":
		return res
	var ps: Array = piezas(e, tw, th)
	var filas: Array = Catalogo._filas_estiradas(e, tw)
	var pos_pieza: Dictionary = {}                     # id → casilla actual (las rocas se mueven al empujarlas)
	for p in ps:
		pos_pieza[String(p["id"])] = Vector2i(int(p["x"]), int(p["y"]))
	var st: Dictionary = {"pos": res["inicio"]}                # (en un diccionario: las lambdas copian las variables locales)
	var acc: Array = res["acciones"]
	var tr: Array = res["trazos"]
	var usadas: Dictionary = {st["pos"]: true}
	var objetivo: Callable = func(t: String) -> Variant:
		var c: Variant = casilla(t)
		if c != null:
			return c
		return pos_pieza.get(t)
	var andar: Callable = func(hasta: Vector2i) -> void:
		if hasta == st["pos"]:
			return
		var bloq: Dictionary = {}
		for p in ps:
			if BLOQUEAN.has(String(p["tipo"])):
				bloq[pos_pieza[String(p["id"])]] = true
		var pts: Array = camino(st["pos"], hasta, filas, ps, bloq, usadas, th, tw)
		for q in pts:
			usadas[q] = true
		tr.append({"t": "anda", "a": st["pos"], "b": hasta, "elem": "", "n": 0, "puntos": pts})
		st["pos"] = hasta
	for parte in texto.split("|"):
		var p: String = parte.strip_edges()
		var t: PackedStringArray = p.split(" ", false)
		if t.is_empty():
			continue
		match t[0]:
			"golpe":
				for g in p.substr(5).split(","):
					var w: PackedStringArray = g.strip_edges().split(" ", false)
					if w.size() < 2:
						continue
					var blanco: Variant = objetivo.call(w[1])
					var desde: Variant = null
					var glifos: String = ""
					var k: int = 2
					while k < w.size():
						if w[k] == "con" and k + 1 < w.size():
							glifos = w[k + 1]
							k += 2
						elif w[k] == "desde" and k + 1 < w.size():
							desde = casilla(w[k + 1])
							k += 2
						else:
							k += 1
					if blanco == null:
						continue
					if desde != null:
						andar.call(desde)
					tr.append({"t": "hechizo", "a": st["pos"], "b": blanco, "elem": w[0], "n": 0})
					acc.append({"k": "golpe", "elem": w[0], "obj": w[1], "celda": blanco, "desde": st["pos"], "glifos": glifos, "clase": clase_en(e, tw, th, ps, blanco)})
			"cruza":
				if t.size() >= 4:
					var b: Variant = casilla(t[3])
					if casilla(t[1]) != null and b != null:
						andar.call(b)
						acc.append({"k": "cruza", "a": casilla(t[1]), "b": b})
			"empuja":
				if t.size() >= 3 and pos_pieza.has(t[1]) and DIRS.has(t[2]):
					var veces: int = t[3].to_int() if t.size() >= 4 and t[3].is_valid_int() else 1
					var d: Vector2i = DIRS[t[2]]
					var de: Vector2i = pos_pieza[t[1]]
					andar.call(de - d)
					var a2: Vector2i = de + d * veces
					tr.append({"t": "empuje", "a": de, "b": a2, "elem": "", "n": 0})
					pos_pieza[t[1]] = a2
					st["pos"] = a2 - d
					usadas[st["pos"]] = true
					acc.append({"k": "empuja", "id": t[1], "dir": t[2], "n": veces, "de": de, "a": a2})
			"abre":
				if t.size() >= 2 and pos_pieza.has(t[1]):
					var desde_a: Variant = null
					for k2 in range(2, t.size() - 1):
						if t[k2] == "desde":
							desde_a = casilla(t[k2 + 1])
					if desde_a != null:
						andar.call(desde_a)
					tr.append({"t": "abre", "a": st["pos"], "b": pos_pieza[t[1]], "elem": "", "n": 0})
					acc.append({"k": "abre", "id": t[1], "celda": pos_pieza[t[1]], "clase": canon(_pieza_de(ps, t[1]))})
	res["fin"] = st["pos"]
	# números: cada grupo de disparos seguidos al mismo tipo de objetivo (y de más de uno) se numera aparte desde 1
	var i: int = 0
	var cuenta: int = 0
	var ultimo: String = ""
	var grupo: Array = []
	var cerrar: Callable = func() -> void:
		if grupo.size() > 1:
			for k3 in range(grupo.size()):
				grupo[k3]["n"] = k3 + 1
		grupo.clear()
	for tz in tr:
		if String(tz["t"]) != "hechizo":
			continue
		var clase: String = clase_en(e, tw, th, ps, tz["b"])
		if clase == "" or clase != ultimo:
			cerrar.call()
		ultimo = clase
		grupo.append(tz)
	cerrar.call()
	return res


# ---------------------------------------------------------------------------------------------------------------------
#  Los textos de la columna central (sin coordenadas ni ids internos: piezas y glifos por su nombre, sitios por su lugar en la sala)
# ---------------------------------------------------------------------------------------------------------------------

static func _pieza_de(ps: Array, id: String) -> Dictionary:
	for p in ps:
		if String((p as Dictionary)["id"]) == id:
			return p
	return {"tipo": id, "par": {}}


const NUM_PALABRA: Array[String] = ["cero", "una", "dos", "tres", "cuatro", "cinco"]


static func _dir_dicha(d: String) -> String:
	return {"e": "a la derecha", "o": "a la izquierda", "n": "hacia el fondo", "s": "hacia ti"}.get(d, "")


static func _clave_grupo(a: Dictionary) -> String:
	match String(a["k"]):
		"golpe":
			return "golpe:%s:%s:%s" % [String(a["elem"]), String(a["glifos"]), String(a["clase"])]
		"empuja":
			return "empuja:%s" % String(a["id"])
	return String(a["k"])


static func _paso_de_grupo(g: Array, e: Dictionary, tw: int, th: int, ps: Array) -> Array:
	var a: Dictionary = g[0]
	match String(a["k"]):
		"golpe":
			var glifos: String = (" con %s" % nombre_glifos(String(a["glifos"]))) if String(a["glifos"]) != "" else ""
			var clase: String = String(a["clase"])
			var n: Array = _nombre(clase) if clase != "" else ["", "", ""]
			var enciende: bool = String(a["elem"]) == "fuego" and clase == "brasero"
			if g.size() == 1:
				if clase == "":
					return ["Lanza %s%s hacia %s" % [String(a["elem"]), glifos, rel_corto(a["celda"], tw, th)], ""]
				var d: String = desc_objeto(e, tw, th, ps, clase, a["celda"])
				return [("Enciende %s" % d) if enciende else ("Lanza %s%s %s" % [String(a["elem"]), glifos, _a(d)]), ""]
			var sitios: PackedStringArray = PackedStringArray()
			for x in g:
				sitios.append(rel_corto(x["celda"], tw, th))
			var que: String = String(n[2]) if clase != "" else "los blancos"
			var titulo: String = ("Enciende %s" % que) if enciende else ("Lanza %s%s %s" % [String(a["elem"]), glifos, _a(que)])
			return [titulo, "En este orden: %s." % _lista_y(sitios)]
		"cruza":
			var b: Vector2i = g[g.size() - 1]["b"]
			var cl: String = clase_en(e, tw, th, ps, b)
			if cl == "placa":
				return ["Pisa %s" % desc_objeto(e, tw, th, ps, cl, b), ""]
			if cl != "":
				return ["Cruza hasta %s" % desc_objeto(e, tw, th, ps, cl, b), ""]
			for d4 in DIRS.values():
				var cv: String = clase_en(e, tw, th, ps, b + d4)
				if cv != "" and cv != "placa":
					return ["Cruza hasta junto %s" % _a(desc_objeto(e, tw, th, ps, cv, b + d4)), ""]
			return ["Cruza hasta %s" % ("el " + rel_corto(b, tw, th) if rel_corto(b, tw, th) in ["fondo", "centro"] else rel_corto(b, tw, th)), ""]
		"empuja":
			var tr: PackedStringArray = PackedStringArray()
			for x in g:
				var nn: int = int(x["n"])
				tr.append("%s %s%s" % [String(NUM_PALABRA[nn]) if nn < NUM_PALABRA.size() else str(nn), "casilla" if nn == 1 else "casillas", " " + _dir_dicha(String(x["dir"]))])
			var nom: Array = _nombre(canon(_pieza_de(ps, String(a["id"]))))
			var lista: String = _lista_y(tr)
			return ["Empuja %s %s" % [nom[0], nom[1]], lista.substr(0, 1).to_upper() + lista.substr(1) + "."]
		"abre":
			var ca: String = String(a["clase"])
			return ["Abre %s" % desc_objeto(e, tw, th, ps, ca, a["celda"]), ""]
	return ["", ""]


## Hasta tres pasos [[título, texto]]. Con líneas `; paso`, esas. Sin ellas, la solución: las acciones seguidas del mismo tipo forman un paso («Enciende los braseros — En este orden:
## derecha, fondo e izquierda»); si salen más de tres, se juntan los vecinos (el título es el del primero).
static func pasos(e: Dictionary, tw: int, th: int) -> Array:
	var dados: Array = pasos_de(e)
	if not dados.is_empty():
		return dados.slice(0, 3)
	var acciones: Array = ruta(e, tw, th)["acciones"]
	if acciones.is_empty():
		return []
	var ps: Array = piezas(e, tw, th)
	var grupos: Array = []
	for a in acciones:
		if not grupos.is_empty() and _clave_grupo(grupos[grupos.size() - 1][0]) == _clave_grupo(a):
			(grupos[grupos.size() - 1] as Array).append(a)
		else:
			grupos.append([a])
	var pasos_g: Array = []
	for g in grupos:
		pasos_g.append(_paso_de_grupo(g, e, tw, th, ps))
	if pasos_g.size() <= 3:
		return pasos_g
	var res: Array = []
	var n: int = pasos_g.size()
	var desde: int = 0
	for i in range(3):
		var hasta: int = desde + int(ceil(float(n - desde) / float(3 - i)))
		var tit: String = String(pasos_g[desde][0])
		var resto: PackedStringArray = PackedStringArray()
		if String(pasos_g[desde][1]) != "":
			resto.append(String(pasos_g[desde][1]).trim_suffix("."))
		for k in range(desde + 1, hasta):
			resto.append(String(pasos_g[k][0]))
		res.append([tit, ". ".join(resto) + ("." if not resto.is_empty() else "")])
		desde = hasta
	return res


## Divide `texto` en líneas de como mucho `ancho` px con `fuente` a tamaño `tam`.
static func envolver(texto: String, fuente: Font, tam: int, ancho: float) -> PackedStringArray:
	var res: PackedStringArray = PackedStringArray()
	var actual: String = ""
	for pal in texto.split(" ", false):
		var prueba: String = pal if actual == "" else actual + " " + pal
		if actual != "" and fuente.get_string_size(prueba, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho:
			res.append(actual)
			actual = pal
		else:
			actual = prueba
	if actual != "":
		res.append(actual)
	return res


# ---------------------------------------------------------------------------------------------------------------------
#  El dibujo (un Control: se pinta dentro de un SubViewport de 1800 × 720 y se guarda)
# ---------------------------------------------------------------------------------------------------------------------

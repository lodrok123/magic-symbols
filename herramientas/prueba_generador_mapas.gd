extends SceneTree
## Prueba del GENERADOR DE MAPAS (17/11/2026), sin ventana y sin escribir nada en el repo:
##   godot --headless --path . --script res://herramientas/prueba_generador_mapas.gd
## 1. Los tres algoritmos, con 40 semillas cada uno y sus valores por defecto: el mapa pasa `ExportadorMapa.validar` (un solo inicio, borde de
##    pared, todo lo que se pisa se alcanza desde el inicio, piezas sobre suelo y con id único).
## 2. Variantes de parámetros que fuerzan los casos raros (formas, pasillo de 1 y de 3, sin podar, cueva muy cerrada, mucha agua, sin simetría…).
## 3. Misma semilla = mismo mapa; semillas distintas = mapas distintos.
## 4. La TIERRA es una sola pieza aun contando lo que bloquea (cofres, jarrones, braseros): un enemigo que no nada llega a todas partes.
## 5. La llave del tesoro se alcanza sin cruzar la puerta que abre.
## 6. Los retoques a mano se aplican y el mapa sigue siendo válido aunque partan el mapa en dos.
## 7. El texto exportado: las filas son lo primero, la cabecera lleva los parámetros y de ellos vuelve a salir el mismo mapa; la escena nombra el nivel.
## 8. Nombres de nivel: se rechazan los que no valen y no se pisa un mapa hecho a mano (Cueva).

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const CamaraSalas = preload("res://presentacion/camara_salas.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const SEMILLAS: int = 40
const VARIANTES: Array = [
	{"algoritmo": "salas", "forma": "caja"}, {"algoritmo": "salas", "forma": "cruz"}, {"algoritmo": "salas", "forma": "redonda", "ancho": 50, "alto": 50},
	{"algoritmo": "salas", "ancho_pasillo": 1, "callejones": 0, "recto": 0}, {"algoritmo": "salas", "ancho_pasillo": 3, "ancho": 60, "alto": 50},
	{"algoritmo": "salas", "reparto": "densas", "puertas": 150}, {"algoritmo": "salas", "sala_min": 5, "sala_max": 8, "ancho": 20, "alto": 20},
	{"algoritmo": "salas", "puertas": 0, "callejones": 100, "charcas": 100, "salas_cerradas": 100, "enemigos": 3.0, "jarrones": 4.0, "braseros": 3.0},
	{"algoritmo": "salas", "tesoro": false}, {"algoritmo": "salas", "llave": false, "enemigos": 0.0}, {"algoritmo": "salas", "ancho": 12, "alto": 12},
	{"algoritmo": "cueva", "relleno": 55}, {"algoritmo": "cueva", "relleno": 35, "agua": 40}, {"algoritmo": "cueva", "suavizados": 0, "region_min": 1},
	{"algoritmo": "cueva", "ancho": 90, "alto": 70, "agua": 20}, {"algoritmo": "cueva", "silueta": 0}, {"algoritmo": "cueva", "silueta": 100, "relleno": 50}, {"algoritmo": "cueva", "ancho": 12, "alto": 12},
	{"algoritmo": "pagina", "simetria": false, "bucles": 100}, {"algoritmo": "pagina", "n_salas": 30, "ancho": 70, "alto": 60, "pasillos": 60},
	{"algoritmo": "pagina", "n_salas": 40, "ancho": 15, "alto": 15}, {"algoritmo": "pagina", "lado_min": 2, "lado_max": 3, "salas_cerradas": 100, "charcas": 100},
	{"algoritmo": "pagina", "salida_a": "Bosque_02:boca_cueva", "estilo": "bosque", "luz": "bosque"},
	{"algoritmo": "cueva", "metodo": "automata"}, {"algoritmo": "cueva", "octavas": 6, "tamano_sala": 6.0}, {"algoritmo": "cueva", "octavas": 1, "tamano_sala": 30.0, "silueta": 100},
	{"algoritmo": "salas", "salida_a": "Bosque_02:boca_cueva, MonteSumicio:inicio, Cueva:desde_bosque"}, {"algoritmo": "cueva", "salida_a": "A:b,C:d;E:f G:h"},
	{"algoritmo": "pagina", "n_salas": 3, "salida_a": "A:b,C:d,E:f,G:h,I:j"},
	{"algoritmo": "salas", "puzles": 4}, {"algoritmo": "pagina", "puzles": 6, "barreras": 4}, {"algoritmo": "cueva", "puzles": 3},
	# 24/11: el bosque abierto.
	{"algoritmo": "bosque", "rio": "eo", "ancho_rio": 4}, {"algoritmo": "bosque", "rio": "no", "apertura": 0, "claros": 0},
	{"algoritmo": "bosque", "apertura": 100, "hierba_alta": 60, "sinuosidad": 100, "bucles_claros": 100, "ancho_camino": 1},
	{"algoritmo": "bosque", "ancho": 16, "alto": 16}, {"algoritmo": "bosque", "ancho_camino": 4, "tamano_claro": 8, "ancho": 90, "alto": 80, "claros": 12},
	{"algoritmo": "bosque", "salida_a": "A:b,C:d,E:f,G:h", "lados_salida": "s,o,n,e", "paso_tierra": 3, "ancho": 60, "alto": 50},
	{"algoritmo": "bosque", "salida_a": "A:b,C:d", "lados_salida": "x,,", "paso_tierra": 1}, {"algoritmo": "bosque", "barreras": 4, "puzles": 3, "campamentos": 1},
]

var _fallos: int = 0
var _hechas: int = 0


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	_por_defecto()
	_variantes()
	_reproducible()
	_retoques()
	_texto()
	_nombres()
	_enlaces_a_mano()
	_catalogo()
	_mover_elementos()
	_anadir_enemigos_y_cofres()
	_cofres_que_aparecen()
	_salidas_a_mano()
	_camara_por_sala()
	_campamentos()
	_bosque()
	_barrera_precipicio()
	_plantillas_cauce()
	print("%d comprobaciones en %d ms" % [_hechas, Time.get_ticks_msec() - t0])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## 17 · EL BOSQUE ABIERTO (24/11, Pablo: «primera pasada de los bosques con el generador, como espacio abierto»). Con la forma del Bosque 01
## nuevo (cuatro salidas: s, o, s, e; paso de tierra en la segunda) y 25 semillas:
##   · válido y de una pieza (lo mira `_revisar`), sin cerrojos ni salas de cámara;
##   · cada salida pegada a SU borde (la casilla de la salida está en la fila o columna 1 de ese lado), con su llegada al lado;
##   · el suelo del bosque: camino de tierra (g), hierba corta (,), hierba alta (v) y el río (~) de norte a sur con algún vado de piedras (R);
##   · el paso de tierra: un precipicio (casillas « » sin suelo) en el camino de esa salida; SIN cruzarlo no se llega a la salida desde el
##     inicio y con el puente sí (andando: el agua no se nada), y hay un tramo de 2 de vacío entre suelo y suelo donde tender el puente;
##   · los parámetros raros (lado que no existe, paso de tierra en la salida 1) avisan y no rompen nada.
func _bosque() -> void:
	var antes: int = _fallos
	var con_vado: int = 0
	var muros: int = 0
	for semilla in range(1, 26):
		var par: Dictionary = {"algoritmo": "bosque", "semilla": semilla, "ancho": 48, "alto": 42, "nombre": "PruebaBosque",
			"salida_a": "CuevaTerrafina:a_bosque=desde_cueva, Precipicio:inicio, Ruinas:inicio, Bosque_02:desde_bosque01",
			"lados_salida": "s, o, s, e", "paso_tierra": 2, "estilo": "bosque", "luz": "bosque"}
		var m: Dictionary = _revisar(par)
		var quien: String = "bosque semilla %d" % semilla
		var filas: PackedStringArray = m["filas"]
		var w: int = int(m["ancho"])
		var h: int = int(m["alto"])
		var txt: String = "\n".join(m["lineas"])
		_ok(not txt.contains(" cerrojo ") and (m["salas_camara"] as Array).is_empty(), "el bosque no tiene cerrojos ni salas de cámara: " + quien)
		# Las salidas en su borde.
		var lados: Array = ["s", "o", "s", "e"]
		for k in range(4):
			var sal: Vector2i = Vector2i(-1, -1)
			for linea in m["lineas"]:
				var t: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
				if t.size() >= 5 and t[1] == "a_salida_%d" % (k + 1):
					sal = Vector2i(t[3].to_int(), t[4].to_int())
			var en_borde: bool = {"s": sal.y == h - 2, "o": sal.x == 1, "n": sal.y == 1, "e": sal.x == w - 2}[lados[k]]
			_ok(sal.x >= 0 and en_borde, "la salida %d va pegada a su borde (%s): %s" % [k + 1, lados[k], quien], str(sal))
		# 24/11: cada llegada (y la S, que es la de la primera salida) junto a una salida: se entra por donde se viene.
		var sal_c: Array = []
		var lleg_c: Array = []
		for linea in m["lineas"]:
			var tl: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
			if tl.size() >= 5 and tl[0] == "pieza" and (tl[2] == "salida" or tl[2] == "entrada"):
				(sal_c if tl[2] == "salida" else lleg_c).append(Vector2i(tl[3].to_int(), tl[4].to_int()))
		for lc in lleg_c:
			var cerca: int = 999
			for sc in sal_c:
				cerca = mini(cerca, absi((lc as Vector2i).x - (sc as Vector2i).x) + absi((lc as Vector2i).y - (sc as Vector2i).y))
			_ok(cerca >= 2 and cerca <= 4, "la llegada está junto a su salida (2 a 4 casillas): " + quien, "%s a %d" % [str(lc), cerca])
		# El suelo del bosque.
		var todo: String = "".join(filas)
		_ok(todo.contains("g") and todo.contains(",") and todo.contains("v") and todo.contains("~"), "hay camino, hierba corta, hierba alta y río: " + quien)
		con_vado += 1 if todo.contains("R") else 0
		# El paso de tierra: un precipicio (casillas « », sin suelo) con suelo firme a los dos lados del camino.
		var hueco: Dictionary = {}
		for c in m["precipicio"]:
			hueco[c] = true
			_ok(filas[(c as Vector2i).y][(c as Vector2i).x] == " ", "el precipicio sale en el plano como espacio: " + quien, str(c))
		muros += hueco.size()
		_ok(not hueco.is_empty(), "hay precipicio en el paso de tierra: " + quien)
		_ok(Exportador.validar(m).is_empty(), "el mapa con precipicio pasa la validación del exportador: " + quien, str(Exportador.validar(m)))
		var sal2: Vector2i = Vector2i(-1, -1)
		for linea in m["lineas"]:
			var t3: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
			if t3.size() >= 5 and t3[1] == "a_salida_2":
				sal2 = Vector2i(t3[3].to_int(), t3[4].to_int())
		var ini: Vector2i = m["inicio"]
		var puentes: Dictionary = {}                  # los puentes de las barreras se cruzan (los tiende su activador)
		for c in m["cruzables"]:
			puentes[c] = true
		_ok(not _se_llega(filas, ini, sal2, hueco, puentes), "sin puente no se cruza el precipicio hasta la salida del paso de tierra: " + quien)
		_ok(_se_llega(filas, ini, sal2, {}, puentes), "con el puente, sí: " + quien)
		# Desde algún borde del precipicio se tiende en línea recta un puente de `ancho_precipicio` casillas sobre el vacío que llega a suelo.
		var tendible: bool = false
		for c in hueco:
			for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
				var borde: Vector2i = (c as Vector2i) - d
				if hueco.has(borde) or filas[borde.y][borde.x] == "#" or filas[borde.y][borde.x] == "~":
					continue
				var fin: Vector2i = (c as Vector2i) + d * 2
				var todo_hueco: bool = hueco.has((c as Vector2i) + d)
				if todo_hueco and not hueco.has(fin) and filas[fin.y][fin.x] != "#" and filas[fin.y][fin.x] != "~":
					tendible = true
		_ok(tendible, "hay un tramo de 2 casillas de vacío entre suelo y suelo para el puente: " + quien)
		_ok(Exportador.texto_mapa(m).contains("; PASO DE TIERRA:"), "el .txt explica el paso de tierra: " + quien)
	_ok(con_vado >= 15, "el río suele tener vados donde lo cruza un camino", "%d de 25" % con_vado)
	# Parámetros raros: avisan sin romper.
	var raro: Dictionary = _revisar({"algoritmo": "bosque", "semilla": 4, "salida_a": "A:b,C:d", "lados_salida": "x,,", "paso_tierra": 1})
	var avisa: bool = false
	for a in raro["avisos"]:
		avisa = avisa or String(a).begins_with("El paso de tierra pide la salida número 1")
	_ok(avisa and (raro["precipicio"] as Array).is_empty(), "el paso de tierra en la salida 1 avisa y no se pone")
	_resumen("17 bosque abierto: 25 mapas con salidas en su borde, río (%d con vado) y paso de tierra (%d casillas de precipicio)" % [con_vado, muros], antes)


## 18 · El PRECIPICIO como barrera (24/11, Pablo: «mételo como un puente más»), en los cuatro algoritmos, pidiendo solo precipicios:
##   · cada uno sale en el plano como espacio, el mapa es válido y no lleva activador ni reglas (no hay `puzle abre_precipicio_*`);
##   · corta de verdad (sin cruzarlo, hay suelo al que no se llega) y en alguna línea recta hay `hondo` casillas de vacío entre suelo y suelo
##     (donde nace el puente y donde llega);
##   · con los valores de serie (todos los tipos permitidos) también salen precipicios entre las demás barreras.
func _barrera_precipicio() -> void:
	var antes: int = _fallos
	var cuenta: Dictionary = {}
	for alg in ["salas", "cueva", "pagina", "bosque"]:
		cuenta[alg] = 0
		for semilla in range(1, 13):
			var m: Dictionary = _revisar({"algoritmo": alg, "semilla": semilla, "barreras": 3, "b_braseros": false, "b_placa": false, "b_puente": false, "b_precipicio": true})
			var quien: String = "%s semilla %d" % [alg, semilla]
			var filas: PackedStringArray = m["filas"]
			_ok(not "\n".join(m["lineas"]).contains("abre_precipicio"), "el precipicio no lleva reglas de activador: " + quien)
			for bp in m["barreras_precipicio"]:
				cuenta[alg] = int(cuenta[alg]) + 1
				var hueco: Dictionary = {}
				for c in bp["celdas"]:
					hueco[c] = true
					_ok(filas[(c as Vector2i).y][(c as Vector2i).x] == " ", "el precipicio sale como espacio: " + quien, str(c))
				# Corta: sin cruzarlo, desde el inicio no se llega a todo el suelo.
				var otros: Dictionary = {}                 # los demás precipicios se cruzan (este es el que se mira)
				var todos: Dictionary = {}
				for c in m["precipicio"]:
					todos[c] = true
					if not hueco.has(c):
						otros[c] = true
				var sin_cruzar: int = _cuantas_alcanza(filas, m["inicio"], hueco, _cruzables(m), otros)
				var cruzando: int = _cuantas_alcanza(filas, m["inicio"], {}, _cruzables(m), todos)
				_ok(sin_cruzar < cruzando, "el precipicio corta el mapa: " + quien, "%d sin cruzar, %d cruzando" % [sin_cruzar, cruzando])
				# Se tiende: `hondo` de vacío en línea recta entre suelo y suelo.
				var hondo: int = int(bp["hondo"])
				var tendible: bool = false
				for c in hueco:
					for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
						var borde: Vector2i = (c as Vector2i) - d
						var fin: Vector2i = (c as Vector2i) + d * hondo
						var ok: bool = not hueco.has(borde) and ".gR,v".contains(filas[borde.y][borde.x]) and ".gR,v".contains(filas[fin.y][fin.x])
						for k in range(hondo):
							ok = ok and hueco.has((c as Vector2i) + d * k)
						tendible = tendible or ok
				_ok(tendible, "hay %d de vacío en línea recta entre suelo y suelo: %s" % [hondo, quien])
		_ok(int(cuenta[alg]) > 0, "salen precipicios en «%s»" % alg, str(cuenta[alg]))
	var de_serie: int = 0
	for semilla in range(1, 21):
		de_serie += (Generador.new().generar({"algoritmo": "salas", "semilla": semilla})["barreras_precipicio"] as Array).size()
	_ok(de_serie > 0, "con los valores de serie también salen precipicios", str(de_serie))
	_resumen("18 precipicio como barrera: %s (y %d de serie en 20 mapas de salas)" % [str(cuenta), de_serie], antes)


## Cuántas casillas se alcanzan andando desde `a`. Pared y agua no se cruzan (salvo las de `puentes`); el vacío solo el de `tendidos`
## (los precipicios con su puente puesto); `cerradas`, nunca.
func _cuantas_alcanza(filas: PackedStringArray, a: Vector2i, cerradas: Dictionary, puentes: Dictionary, tendidos: Dictionary) -> int:
	var visto: Dictionary = {a: true}
	var cola: Array = [a]
	var k: int = 0
	while k < cola.size():
		var c: Vector2i = cola[k]
		k += 1
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = c + d
			if v.x < 0 or v.y < 0 or v.y >= filas.size() or v.x >= filas[v.y].length() or visto.has(v) or cerradas.has(v):
				continue
			var ch: String = filas[v.y][v.x]
			if ch == "#" or (ch == "~" and not puentes.has(v)) or (ch == " " and not tendidos.has(v)):
				continue
			visto[v] = true
			cola.append(v)
	return visto.size()


func _cruzables(m: Dictionary) -> Dictionary:
	var r: Dictionary = {}
	for c in m["cruzables"]:
		r[c] = true
	return r


## ¿Se llega andando de `a` a `b`? Pared y agua no se cruzan (salvo el agua de `puentes`); `cerradas`, tampoco.
func _se_llega(filas: PackedStringArray, a: Vector2i, b: Vector2i, cerradas: Dictionary, puentes: Dictionary = {}) -> bool:
	if a.x < 0 or b.x < 0:
		return false
	var visto: Dictionary = {a: true}
	var cola: Array = [a]
	var k: int = 0
	while k < cola.size():
		var c: Vector2i = cola[k]
		k += 1
		if c == b:
			return true
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = c + d
			if v.x < 0 or v.y < 0 or v.y >= filas.size() or v.x >= filas[v.y].length() or visto.has(v) or cerradas.has(v):
				continue
			if filas[v.y][v.x] == "#" or (filas[v.y][v.x] == "~" and not puentes.has(v)):
				continue
			visto[v] = true
			cola.append(v)
	return false


## 16 · Campamentos goblin (22/11, Pablo: «sala campamento»). Con `campamentos` = 1 y 2 en «salas» y «pagina» (la «cueva» no tiene salas de 7 × 6):
## el mapa sigue siendo válido y de una pieza (la empalizada cuenta como pared); cada campamento tiene empalizada SOLO en el borde de su sala, al menos una
## puerta goblin en ese borde, gente dentro (lo mira el vigía), un cofre épico que aparece con la flag de su vigía, la zona de fuego, y NINGÚN cerrojo.
func _campamentos() -> void:
	var antes: int = _fallos
	var puestos: int = 0
	for alg in ["salas", "pagina"]:
		for semilla in range(1, 16):
			for n_camp in [1, 2]:
				var m: Dictionary = _revisar({"algoritmo": alg, "semilla": semilla, "campamentos": n_camp})
				var quien: String = "%s semilla %d campamentos %d" % [alg, semilla, n_camp]
				var filas: PackedStringArray = m["filas"]
				var txt: String = "\n".join(m["lineas"])
				for linea in m["lineas"]:
					var t: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
					if t.size() < 5 or t[2] != "vigia" or not t[1].begins_with("camp"):
						continue
					puestos += 1
					var num: String = t[1].trim_prefix("camp").trim_suffix("_vigia")
					var de: String = ""
					var flag: String = ""
					for k in t:
						if k.begins_with("de="):
							de = k.substr(3)
						if k.begins_with("flag="):
							flag = k.substr(5)
					var rr: PackedStringArray = de.replace("..", ",").split(",")
					var r := Rect2i(rr[0].to_int(), rr[1].to_int(), rr[2].to_int() - rr[0].to_int() + 1, rr[3].to_int() - rr[1].to_int() + 1)
					var x_fuera: int = 0
					var y_borde: int = 0
					for y in range(r.position.y, r.end.y):
						for x in range(r.position.x, r.end.x):
							var borde: bool = x == r.position.x or x == r.end.x - 1 or y == r.position.y or y == r.end.y - 1
							if filas[y][x] == "x" and not borde:
								x_fuera += 1
							if filas[y][x] == "y" and borde:
								y_borde += 1
					_ok(x_fuera == 0, "la empalizada del campamento %s va solo por el borde de su sala: %s" % [num, quien])
					_ok(y_borde >= 1, "el campamento %s tiene al menos una puerta goblin en su borde: %s" % [num, quien], str(y_borde))
					_ok(txt.contains("camp%s_cofre cofre" % num) and txt.contains("modelo=epico aparece_si=flag.%s" % flag), "el cofre épico del campamento %s aparece al limpiarlo: %s" % [num, quien])
					_ok(txt.contains("; zona %s fuego" % de) and txt.contains("id=campamento_%s" % num), "el campamento %s lleva su zona de fuego: %s" % [num, quien])
					_ok(not txt.contains("sala=%s hasta" % de), "el campamento %s no se cierra con cerrojo: %s" % [num, quien])
	_ok(puestos >= 20, "salen campamentos en muchos mapas (2 algoritmos × 15 semillas × 1-2 pedidos)", "%d campamentos" % puestos)
	var sin: Dictionary = Generador.new().generar({"algoritmo": "salas", "semilla": 3})
	_ok(not "\n".join(sin["lineas"]).contains("campamento"), "con campamentos = 0 (de serie) el mapa no cambia: no hay ninguno")
	_resumen("16 · campamentos goblin", antes)


## 15 · Cámara por sala (20/11): una línea `; camara` por sala (caja de su suelo, sin muros dentro del borde), que CamaraSalas
## vuelve a leer igual; la escena la enciende; en «cueva» no hay salas; las salas pequeñas avisan.
func _camara_por_sala() -> void:
	var antes: int = _fallos
	var n_salas: int = 0
	var n_avisos: int = 0
	for alg in ["salas", "pagina", "cueva"]:
		for s in range(1, 13):
			var m: Dictionary = Generador.new().generar({"algoritmo": alg, "semilla": s})
			var quien: String = "%s semilla %d" % [alg, s]
			var cam: Array = m["salas_camara"]
			var filas: PackedStringArray = m["filas"]
			if alg == "cueva":
				_ok(cam.is_empty(), "la cueva no tiene salas de cámara: " + quien)
			else:
				_ok(cam.size() == int(m["stats"]["salas"]), "una sala de cámara por sala: " + quien, "%d de %d" % [cam.size(), int(m["stats"]["salas"])])
			for r in cam:
				var rc: Rect2i = r
				n_salas += 1
				_ok(Rect2i(0, 0, int(m["ancho"]), int(m["alto"])).encloses(rc), "la sala de cámara cabe en el mapa: " + quien, str(rc))
				# Cada lado de la caja toca suelo (la caja no es más grande que el suelo de la sala).
				var lados: Array = [false, false, false, false]
				for y in range(rc.position.y, rc.end.y):
					for x in range(rc.position.x, rc.end.x):
						if filas[y][x] != "#":
							lados[0] = lados[0] or x == rc.position.x
							lados[1] = lados[1] or x == rc.end.x - 1
							lados[2] = lados[2] or y == rc.position.y
							lados[3] = lados[3] or y == rc.end.y - 1
				_ok(not lados.has(false), "la caja de la sala de cámara se ajusta a su suelo: " + quien, str(rc))
				if CamaraSalas.zoom_que_cabe_en(rc.size, 2.3) < 4.0:
					n_avisos += 1
					var avisada: bool = false
					for a in m["avisos"]:
						avisada = avisada or String(a).begins_with("Sala de %d×%d en %d,%d" % [rc.size.x, rc.size.y, rc.position.x, rc.position.y])
					_ok(avisada, "la sala pequeña sale en los avisos: " + quien, str(rc))
			var txt: String = Exportador.texto_mapa(m)
			var leidas: Array[Rect2i] = CamaraSalas.leer(txt)
			_ok(leidas.size() == cam.size(), "el mapa exportado lleva sus líneas ; camara: " + quien, "%d de %d" % [leidas.size(), cam.size()])
			for i in range(mini(leidas.size(), cam.size())):
				_ok(leidas[i] == cam[i], "la línea ; camara se lee igual: " + quien, "%s / %s" % [leidas[i], cam[i]])
			_ok(Exportador.texto_escena(m).contains("camara_por_sala = true"), "la escena enciende la cámara por sala: " + quien)
	var sin: Dictionary = Generador.new().generar({"algoritmo": "salas", "semilla": 3, "camara_sala": false})
	_ok((sin["salas_camara"] as Array).is_empty() and not Exportador.texto_escena(sin).contains("camara_por_sala"), "sin la casilla no hay cámara por sala")
	# El zoom que cabe sin cámara: 16:9 a 30°, una sala de 5×4 casillas de 2,3 → min(11,5/1,78; 10,9·0,5)·0,98.
	_ok(absf(CamaraSalas.zoom_que_cabe_en(Vector2i(5, 4), 2.3) - 5.35) < 0.02, "zoom que cabe en 5×4", str(CamaraSalas.zoom_que_cabe_en(Vector2i(5, 4), 2.3)))
	_resumen("cámara por sala: %d salas en 36 mapas, %d obligan a acercar por debajo de 4" % [n_salas, n_avisos], antes)


## 17 · Plantillas con cauce (23/11): `estira x` con cabeza fija, `$XC`, la letra `c` y las coordenadas de `ruta=` / `enlaces=`. Para varias semillas de «salas» y
## «pagina», cada plantilla nueva se pone a mano en una sala libre y se mira, en el plano y en las líneas del mapa, que lo trasladado cae donde debe.
func _plantillas_cauce() -> void:
	var antes: int = _fallos
	# La gramática, sin mapa: la cabeza fija, una letra por fila y los espacios del final.
	var e: Dictionary = Catalogo.leer_texto("; estira x\n.\nccc\n##c\n")
	_ok(String(e["filas"][1]).rstrip(" ") == "ccc" and String(e["filas"][0]).rstrip(" ") == "." and int(e["ancho"]) == 3, "leer_texto rellena las filas hasta el ancho (3)", str(e["filas"]))
	var puestos: Dictionary = {"puente_aliviadero": 0, "cofre_balsa": 0, "veta_dos_caminos": 0, "charca_helada": 0, "rio_lava": 0}
	for cid in puestos:
		_ok(Catalogo.todos().has(cid), "el catálogo trae «%s»" % cid)
	for alg in ["salas", "pagina"]:
		for semilla in range(1, 9):
			var par: Dictionary = {"algoritmo": alg, "semilla": semilla, "nombre": "PruebaCat"}
			var base: Dictionary = Generador.new().generar(par)
			for cid in puestos:
				for sala in base["salas"]:
					if String(sala["rol"]) == "inicio":
						continue
					var m: Dictionary = _revisar(par, {}, {int(sala["id"]): cid})
					if (m["puzles"] as Dictionary).get(int(sala["id"]), "") != cid:
						continue
					puestos[cid] += 1
					var quien: String = "%s en %s semilla %d" % [cid, alg, semilla]
					_comprobar_plantilla(cid, m, sala["rect"], quien)
					break
	for cid in puestos:
		_ok(int(puestos[cid]) >= 4, "«%s» se pone a mano en al menos 4 de 16 mapas" % cid, "%d" % puestos[cid])
	# `ancho_min`: la acequia no entra en una sala estrecha y lo dice.
	var rechazos: int = 0
	for semilla in range(1, 9):
		var par2: Dictionary = {"algoritmo": "pagina", "semilla": semilla, "lado_min": 2, "lado_max": 3, "pasillos": 0, "n_salas": 6}
		var base2: Dictionary = Generador.new().generar(par2)
		for sala in base2["salas"]:
			if String(sala["rol"]) == "inicio" or (sala["rect"] as Rect2i).size.x >= 5:
				continue
			var m2: Dictionary = Generador.new().generar(par2, {}, {}, {int(sala["id"]): "puente_aliviadero"})
			if (m2["puzles"] as Dictionary).has(int(sala["id"])):
				continue
			rechazos += 1
			_ok("\n".join(m2["avisos"]).contains("puente_aliviadero"), "una sala estrecha rechaza la acequia y lo dice: semilla %d" % semilla, "\n".join(m2["avisos"]))
			break
	_ok(rechazos >= 1, "alguna sala estrecha rechazó la acequia (ancho_min 5)", "%d" % rechazos)
	_resumen("17 · plantillas con cauce (puente_aliviadero, cofre_balsa, veta_dos_caminos): %s" % str(puestos), antes)


## Una línea `; pieza <nombre>` del mapa, partida en palabras (vacía si no está).
func _linea_pieza(m: Dictionary, nombre: String) -> PackedStringArray:
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[1] == nombre:
			return t
	return PackedStringArray()


func _clave(t: PackedStringArray, k: String) -> String:
	for i in range(5, t.size()):
		if t[i].begins_with(k + "="):
			return t[i].substr(k.length() + 1)
	return ""


## Las casillas de una lista `x,y`, `x0,y0..x1,y1` y `+` (como las de las piezas).
func _casillas(lista: String) -> Array:
	var res: Array = []
	for trozo in lista.split("+", false):
		if trozo.contains(".."):
			var ab: PackedStringArray = trozo.replace("..", ",").split(",")
			for y in range(ab[1].to_int(), ab[3].to_int() + 1):
				for x in range(ab[0].to_int(), ab[2].to_int() + 1):
					res.append(Vector2i(x, y))
		else:
			var xy: PackedStringArray = trozo.split(",")
			res.append(Vector2i(xy[0].to_int(), xy[1].to_int()))
	return res


func _comprobar_plantilla(cid: String, m: Dictionary, rect_sala: Rect2i, quien: String) -> void:
	var filas: PackedStringArray = m["filas"]
	var txt: String = "\n".join(m["lineas"])
	_ok(not txt.contains("$"), "sin comodines sin sustituir: " + quien)
	for o in m["objetos"]:
		_ok(String(o.get("txt", "")) != "c", "la letra c no deja un icono «?» por casilla: " + quien)
	var letra: Callable = func(c: Vector2i) -> String: return filas[c.y][c.x] if c.y >= 0 and c.y < filas.size() and c.x >= 0 and c.x < filas[c.y].length() else "?"
	match cid:
		"charca_helada", "rio_lava":
			# Las plantillas de una letra por fila salen como siempre: una fila entera de «~» (o «R») del ancho de la sala.
			var ch: String = "~" if cid == "charca_helada" else "R"
			var hay: bool = false
			for y in range(rect_sala.position.y, rect_sala.end.y):
				hay = hay or filas[y].substr(rect_sala.position.x, rect_sala.size.x) == ch.repeat(rect_sala.size.x)
			_ok(hay, "la franja de una letra por fila cubre el ancho de la sala: " + quien)
		"puente_aliviadero":
			var d: PackedStringArray = _linea_pieza(m, "cat1_desague")
			var tp: PackedStringArray = _linea_pieza(m, "cat1_tapon")
			var ca: PackedStringArray = _linea_pieza(m, "cat1_cauce")
			var pu: PackedStringArray = _linea_pieza(m, "cat1_puente")
			var cu: PackedStringArray = _linea_pieza(m, "cat1_cuerda")
			_ok(d.size() > 0 and tp.size() > 0 and ca.size() > 0 and pu.size() > 0 and cu.size() > 0, "salen las cinco piezas con el prefijo cat1_: " + quien, txt)
			if d.size() == 0 or tp.size() == 0 or ca.size() == 0 or pu.size() == 0 or cu.size() == 0:
				return
			var x0: int = d[3].to_int()
			var y2: int = d[4].to_int()                              # la fila del desagüe y el tapón (la de abajo del cauce)
			var y1: int = y2 - 1
			var tw: int = rect_sala.size.x
			_ok(x0 == rect_sala.position.x and tp[3].to_int() == x0 + 1 and tp[4].to_int() == y2, "cabeza fija: desagüe en x0 y tapón en x1 (%d,%d / %d,%d): %s" % [x0, y2, tp[3].to_int(), tp[4].to_int(), quien])
			var celdas_c: Array = _casillas(_clave(ca, "celdas"))
			_ok(celdas_c.size() == 2 * (tw - 2) and celdas_c[0] == Vector2i(x0 + 2, y1) and celdas_c.back() == Vector2i(x0 + tw - 1, y2), "el cauce va de x2 a $X1 en dos filas: %s" % quien, str(celdas_c.size()))
			var xc: int = x0 + int((tw - 1) * 0.5)
			_ok(pu[3].to_int() == xc and cu[3].to_int() == xc and cu[4].to_int() == y2 + 1 and _casillas(_clave(pu, "celdas")) == [Vector2i(xc, y1), Vector2i(xc, y2)],
				"el puente en la columna central $XC y su cuerda en la orilla sur, en la cabecera: " + quien, txt)
			_ok(xc >= x0 + 2, "el puente queda fuera del desagüe y el tapón: " + quien)
			var bien_plano: bool = true
			for c in celdas_c:
				bien_plano = bien_plano and letra.call(c) == "c"
			for x in range(x0, x0 + tw):
				bien_plano = bien_plano and letra.call(Vector2i(x, y2)) == "c"
			for yy in [y1 - 1, y1]:
				bien_plano = bien_plano and letra.call(Vector2i(x0, yy)) == "#" and letra.call(Vector2i(x0 + 1, yy)) == "#"
			_ok(bien_plano, "el plano trae el cauce (c) en las casillas de la cuenca y las paredes dobles sobre el desagüe: " + quien)
		"cofre_balsa":
			var fo: PackedStringArray = _linea_pieza(m, "cat1_foso")
			var ba: PackedStringArray = _linea_pieza(m, "cat1_balsa")
			var co: PackedStringArray = _linea_pieza(m, "cat1_cofre")
			var tp2: PackedStringArray = _linea_pieza(m, "cat1_tapon")
			var de2: PackedStringArray = _linea_pieza(m, "cat1_desague")
			_ok(fo.size() > 0 and ba.size() > 0 and co.size() > 0 and tp2.size() > 0 and de2.size() > 0, "salen las piezas con el prefijo cat1_: " + quien, txt)
			if fo.size() == 0 or ba.size() == 0 or co.size() == 0 or tp2.size() == 0 or de2.size() == 0:
				return
			var o: Vector2i = Vector2i(fo[3].to_int() - 3, fo[4].to_int() - 2)          # la esquina de la plantilla
			var ruta: Array = _casillas(_clave(ba, "ruta"))
			_ok(ruta == [o + Vector2i(4, 2), o + Vector2i(3, 2), o + Vector2i(3, 3), o + Vector2i(3, 4)], "la ruta de la balsa está trasladada a la plantilla: %s" % quien, str(ruta))
			_ok(Vector2i(ba[3].to_int(), ba[4].to_int()) == o + Vector2i(5, 2) and Vector2i(co[3].to_int(), co[4].to_int()) == o + Vector2i(5, 2), "balsa y cofre están en el reposo (5,2): " + quien)
			_ok(_clave(ba, "cofre") == "cat1_cofre", "la balsa lleva el cofre de la instancia: " + quien, _clave(ba, "cofre"))
			_ok(_clave(co, "abierto").ends_with(".cat1.cofre") and not _clave(co, "abierto").contains("$"), "la flag del cofre lleva el id de la instancia: " + quien, _clave(co, "abierto"))
			_ok(txt.contains("cuando=cat1_riego.pulsado hace=cat1_manantial.abrir_cauce(0.6,20)"), "la regla de riego usa los ids de la instancia y deja sus argumentos: " + quien, txt)
			var bien: bool = true
			for c in _casillas(_clave(fo, "celdas")) + ruta + [Vector2i(tp2[3].to_int(), tp2[4].to_int())]:
				bien = bien and letra.call(c) == "c"
			_ok(bien, "el foso, la ruta y el tapón caen sobre casillas c del plano: " + quien)
			_ok(letra.call(Vector2i(de2[3].to_int(), de2[4].to_int())) == "c" and letra.call(o + Vector2i(3, 5)) == ".", "el desagüe es una c y la orilla (3,5) suelo: " + quien)
		"veta_dos_caminos":
			var co2: PackedStringArray = _linea_pieza(m, "cat1_corta")
			var la: PackedStringArray = _linea_pieza(m, "cat1_larga")
			var pr: PackedStringArray = _linea_pieza(m, "cat1_prisma")
			var re: PackedStringArray = _linea_pieza(m, "cat1_receptor")
			var cr: PackedStringArray = _linea_pieza(m, "cat1_cristal")
			_ok(co2.size() > 0 and la.size() > 0 and pr.size() > 0 and re.size() > 0 and cr.size() > 0, "salen las cinco piezas con el prefijo cat1_: " + quien, txt)
			if co2.size() == 0 or la.size() == 0 or pr.size() == 0 or re.size() == 0 or cr.size() == 0:
				return
			var o2: Vector2i = Vector2i(cr[3].to_int() - 2, cr[4].to_int() - 5)
			var celdas_corta: Array = _casillas(_clave(co2, "celdas"))
			_ok(_casillas(_clave(co2, "enlaces")) == [o2 + Vector2i(5, 5)], "el hueco de la veta corta se traslada a (5,5) de la plantilla: %s" % quien, _clave(co2, "enlaces"))
			_ok(celdas_corta.has(o2 + Vector2i(4, 5)) and celdas_corta.has(o2 + Vector2i(6, 5)) and not celdas_corta.has(o2 + Vector2i(5, 5)), "la veta corta tiene su hueco sin losa: " + quien)
			_ok(Vector2i(pr[3].to_int(), pr[4].to_int()) == o2 + Vector2i(2, 1) and Vector2i(re[3].to_int(), re[4].to_int()) == o2 + Vector2i(8, 5), "prisma en la esquina (2,1) y receptor en (8,5): " + quien)
			_ok(_clave(re, "flag").ends_with(".cat1.hecho") and not _clave(re, "flag").contains("$"), "la flag del receptor lleva el id de la instancia: " + quien, _clave(re, "flag"))
			_ok(_clave(pr, "dir") == "n" and letra.call(o2 + Vector2i(2, 0)) == "#", "el prisma nace mirando a la pared: " + quien)
			_ok((m["activadores"] as Array).has("cat1_receptor"), "el receptor cuenta como activador de la salida: " + quien, str(m["activadores"]))

func _ok(bien: bool, texto: String, info: String = "") -> void:
	_hechas += 1
	if not bien:
		_fallos += 1
		print("FALLO " + texto + "  " + info)


func _resumen(texto: String, antes: int) -> void:
	print(("OK    " if _fallos == antes else "FALLO ") + texto)


## Todas las comprobaciones de un mapa. Devuelve el mapa.
func _revisar(par: Dictionary, retoques: Dictionary = {}, puzles: Dictionary = {}, movidos: Dictionary = {}, anadidos: Array = []) -> Dictionary:
	var m: Dictionary = Generador.new().generar(par, retoques, {}, puzles, movidos, anadidos)
	var quien: String = "%s semilla %d %s" % [String(m["parametros"]["algoritmo"]), int(m["parametros"]["semilla"]), str(par)]
	var err: PackedStringArray = Exportador.validar(m)
	_ok(err.is_empty(), "validar: " + quien, "; ".join(err))
	if not err.is_empty():
		return m
	var filas: PackedStringArray = m["filas"]
	var w: int = int(m["ancho"])
	var h: int = int(m["alto"])
	_ok(w <= 120 and h <= 120 and w >= 12 and h >= 12, "tamaño dentro de límites: " + quien, "%d × %d" % [w, h])
	# 4 · Tierra de una pieza contando los bloqueos.
	var bloquea: Dictionary = {}
	var puentes: Dictionary = {}
	var puerta_llave: Vector2i = Vector2i(-1, -1)
	var cofre_llave: Vector2i = Vector2i(-1, -1)
	for o in m["objetos"]:
		match String(o["tipo"]):
			"cofre_tesoro", "cofre_llave", "jarron", "brasero", "cofre_comun", "cofre_epico", "cofre_legendario", "torre_goblin", "tienda_goblin", "estandarte_goblin":
				bloquea[o["c"]] = true                # el bloque no: se empuja, y su pista (lo que hay detrás de él) se pisa al empujarlo
			_:
				pass
		if String(o["tipo"]) == "puerta_llave":
			puerta_llave = o["c"]
		if String(o["tipo"]) == "cofre_llave":
			cofre_llave = o["c"]
	for cz in m["cruzables"]:                  # agua con puente o de un puzle de paso: cuenta como tierra (se cruza al resolverlo)
		puentes[cz] = true
	var tierra: int = 0
	for y in range(h):
		for x in range(w):
			if filas[y][x] != "#" and filas[y][x] != "x" and (filas[y][x] != "~" or puentes.has(Vector2i(x, y))) and not bloquea.has(Vector2i(x, y)):
				tierra += 1
	var filas_puente: PackedStringArray = filas.duplicate()
	for c in puentes:
		filas_puente[c.y] = filas_puente[c.y].substr(0, c.x) + "." + filas_puente[c.y].substr(c.x + 1)
	var alcanzo: Dictionary = _relleno(filas_puente, m["inicio"], bloquea, true)
	# Barreras: sin errores, cada una con su vínculo, y cada puente sobre agua.
	_ok((m["errores"] as PackedStringArray).is_empty(), "el generador no da errores de barreras: " + quien, "; ".join(m["errores"]))
	var n_enlaces: int = 0
	for en in m["enlaces"]:
		if not bool(en["fijo"]):
			n_enlaces += 1
			_ok((en["de"] as Vector2i).x >= 0, "la barrera %s tiene activador: %s" % [String(en["a_id"]), quien])
			_ok(String(en["de_id"]).begins_with("cat"), "el activador de %s sale del catálogo: %s" % [String(en["a_id"]), quien], String(en["de_id"]))
	# Regla de la Sala del Empuje: todo bloque vive en una pista de una casilla cerrada por paredes (no se puede arrinconar).
	for l in m["lineas"]:
		var tl: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if tl.size() >= 5 and tl[0] == "pieza" and tl[2] == "bloque":
			var bx: int = tl[3].to_int()
			var by: int = tl[4].to_int()
			# La pista va de abajo arriba (paredes a izquierda y derecha): tumbada, la pared de delante la tapa en el juego.
			_ok(filas[by][bx - 1] == "#" and filas[by][bx + 1] == "#",
				"el bloque %s está en una pista vertical cerrada por paredes: %s" % [tl[1], quien], "(%d, %d)" % [bx, by])
			# Dentro de la pista no hay nada más (un goblin entre el bloque y la placa lo pararía); arriba acaba en pared y abajo está abierta.
			for paso_y in [-1, 1]:
				var y: int = by + int(paso_y)
				while y > 0 and y < h - 1 and filas[y][bx] != "#" and filas[y][bx - 1] == "#" and filas[y][bx + 1] == "#":
					_ok(".gR".contains(filas[y][bx]), "la pista del bloque %s está despejada: %s" % [tl[1], quien], "(%d, %d) = %s" % [bx, y, filas[y][bx]])
					y += int(paso_y)
				_ok((filas[y][bx] == "#") == (int(paso_y) < 0), "la pista del bloque %s se cierra arriba y se abre abajo: %s" % [tl[1], quien], "(%d, %d) = %s" % [bx, y, filas[y][bx]])
	_ok(n_enlaces == int(m["barreras"]), "un vínculo por barrera: " + quien, "%d vínculos, %d barreras" % [n_enlaces, int(m["barreras"])])
	for c in puentes:
		_ok(filas[c.y][c.x] == "~", "el puente está sobre agua: " + quien)
	_ok(alcanzo.size() == tierra, "la tierra es una sola pieza (con bloqueos): " + quien, "%d de %d" % [alcanzo.size(), tierra])
	# 5 · La llave, sin cruzar su puerta.
	_ok((puerta_llave.x >= 0) == (cofre_llave.x >= 0), "puerta con llave y cofre de la llave van juntos: " + quien)
	if puerta_llave.x >= 0 and cofre_llave.x >= 0:
		var sin: Dictionary = _relleno(filas, m["inicio"], {puerta_llave: true}, false)
		var junto: bool = false
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			junto = junto or sin.has(cofre_llave + d)
		_ok(junto, "la llave se alcanza sin cruzar la puerta del tesoro: " + quien)
		var tesoro: Vector2i = Vector2i(-1, -1)
		for o in m["objetos"]:
			if String(o["tipo"]) == "cofre_tesoro":
				tesoro = o["c"]
		_ok(tesoro.x >= 0 and not sin.has(tesoro), "el tesoro queda detrás de la puerta con llave: " + quien)
	# Cada vigía tiene enemigos dentro de su zona; cada cerrojo, su vigía y su regla.
	var txt: String = "\n".join(m["lineas"])
	for linea in m["lineas"]:
		var t: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
		# Puzle3D solo acepta flags de tres partes (nivel.sala.hecho): lo cazó escenario_generador_mapas con la escena de verdad.
		for k in t:
			for clave in ["llave=", "abierto=", "flag=", "hasta=", "aparece_si=flag."]:
				if k.begins_with(clave):
					_ok(k.substr(clave.length()).split(".").size() == 3, "la flag de «%s» tiene tres partes: %s" % [k, quien])
		if t.size() >= 5 and t[2] == "vigia":
			var de: String = ""
			for k in t:
				if k.begins_with("de="):
					de = k.substr(3)
			var r: PackedStringArray = de.replace("..", ",").split(",")
			var n: int = 0
			if r.size() == 4:
				for y in range(r[1].to_int(), r[3].to_int() + 1):
					for x in range(r[0].to_int(), r[2].to_int() + 1):
						if filas[y][x] == "W" or filas[y][x] == "A":
							n += 1
				# 30/11 (salas de combate del catálogo): también cuentan los enemigos por PIEZA (limo, chamán…) cuya casilla cae en la zona.
				for l2 in m["lineas"]:
					var t2: PackedStringArray = String(l2).substr(1).strip_edges().split(" ", false)
					if t2.size() >= 5 and t2[0] == "pieza" and ["limo", "chaman", "gatopedro", "mouro", "golem"].has(t2[2]) and t2[3].to_int() >= r[0].to_int() and t2[3].to_int() <= r[2].to_int() and t2[4].to_int() >= r[1].to_int() and t2[4].to_int() <= r[3].to_int():
						n += 1
			_ok(n > 0, "el vigía %s tiene enemigos en su zona: %s" % [t[1], quien])
		if t.size() >= 5 and t[2] == "cerrojo":
			# 30/11: el cerrojo tiene una regla `cuando=<vigía>.todos_derrotados hace=<él>.abrir` y ese vigía existe (sirve igual para `cerrojo_N`/`vigia_N` del generador que para el `cat<n>_cj`/`cat<n>_vg` de una plantilla).
			var regla_ok: bool = false
			for l3 in m["lineas"]:
				var t3: PackedStringArray = String(l3).substr(1).strip_edges().split(" ", false)
				if t3.size() >= 4 and t3[0] == "puzle" and t3.has("hace=%s.abrir" % t[1]):
					for k3 in t3:
						if k3.begins_with("cuando=") and k3.ends_with(".todos_derrotados") and txt.contains("pieza %s vigia" % k3.substr(7).trim_suffix(".todos_derrotados")):
							regla_ok = true
			_ok(regla_ok, "el cerrojo %s tiene vigía y regla que lo abre: %s" % [t[1], quien])
	return m


## Casillas alcanzables desde `desde`. `solo_tierra`: el agua no se cruza.
func _relleno(filas: PackedStringArray, desde: Vector2i, bloquea: Dictionary, solo_tierra: bool) -> Dictionary:
	var visto: Dictionary = {desde: true}
	var cola: Array = [desde]
	var k: int = 0
	while k < cola.size():
		var c: Vector2i = cola[k]
		k += 1
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = c + d
			if v.y < 0 or v.y >= filas.size() or v.x < 0 or v.x >= filas[v.y].length() or visto.has(v) or bloquea.has(v):
				continue
			var ch: String = filas[v.y][v.x]
			if ch == "#" or ch == "x" or (solo_tierra and ch == "~"):          # 22/11: la empalizada del campamento es pared
				continue
			visto[v] = true
			cola.append(v)
	return visto


func _por_defecto() -> void:
	for alg in Generador.ALGORITMOS:
		var antes: int = _fallos
		var salas: int = 0
		var enemigos: int = 0
		var con_llave: int = 0
		var ms: int = Time.get_ticks_msec()
		for s in range(1, SEMILLAS + 1):
			var m: Dictionary = _revisar({"algoritmo": alg, "semilla": s})
			salas += int(m["stats"]["salas"])
			enemigos += int(m["stats"]["enemigos"])
			if "\n".join(m["lineas"]).contains("puerta_tesoro"):
				con_llave += 1
			_ok(int(m["stats"]["salas"]) >= 2, "al menos dos salas: %s semilla %d" % [alg, s])
		_resumen("1 «%s»: %d semillas válidas (media %.1f salas, %.1f enemigos; %d con puerta de llave; %d ms por mapa)" % [alg, SEMILLAS, salas / float(SEMILLAS),
			enemigos / float(SEMILLAS), con_llave, (Time.get_ticks_msec() - ms) / SEMILLAS], antes)


func _variantes() -> void:
	var antes: int = _fallos
	for v in VARIANTES:
		for s in range(1, 9):
			var par: Dictionary = (v as Dictionary).duplicate()
			par["semilla"] = s * 101
			_revisar(par)
	_resumen("2 %d variantes de parámetros × 8 semillas, todas válidas" % VARIANTES.size(), antes)


func _reproducible() -> void:
	var antes: int = _fallos
	for alg in Generador.ALGORITMOS:
		var a: Dictionary = Generador.new().generar({"algoritmo": alg, "semilla": 12345})
		var b: Dictionary = Generador.new().generar({"algoritmo": alg, "semilla": 12345})
		var c: Dictionary = Generador.new().generar({"algoritmo": alg, "semilla": 12346})
		_ok("\n".join(a["filas"]) == "\n".join(b["filas"]) and "\n".join(a["lineas"]) == "\n".join(b["lineas"]), "misma semilla, mismo mapa: " + alg)
		_ok("\n".join(a["filas"]) != "\n".join(c["filas"]), "otra semilla, otro mapa: " + alg)
	_resumen("3 misma semilla = mismo mapa; otra semilla = otro mapa", antes)


func _retoques() -> void:
	var antes: int = _fallos
	for alg in Generador.ALGORITMOS:
		var base: Dictionary = Generador.new().generar({"algoritmo": alg, "semilla": 5})
		var w: int = int(base["ancho"])
		var h: int = int(base["alto"])
		# Un muro vertical por el centro (parte el mapa), agua en una fila y suelo en una esquina.
		var ret: Dictionary = {}
		for y in range(h):
			ret[Vector2i(w / 2, y)] = "#"
		for x in range(1, w / 2 - 1):
			ret[Vector2i(x, h / 2)] = "~"
		ret[Vector2i(0, 0)] = "."
		var m: Dictionary = _revisar({"algoritmo": alg, "semilla": 5}, ret)
		var filas: PackedStringArray = m["filas"]
		var muro: bool = true
		for y in range(h):
			muro = muro and filas[y][w / 2] == "#"
		_ok(muro, "el muro pintado a mano está en el mapa: " + alg)
		_ok(filas[0][0] == "#", "el borde no se puede abrir pintando: " + alg)
	_resumen("6 los retoques a mano se aplican y el mapa sigue siendo válido", antes)


## 9 · Enlazar a mano: soltar una barrera da error y no se exporta; darle la vuelta a dos enlaces o bien vale o bien da el error de «sin solución»,
## pero nunca un mapa válido que no se pueda completar; y el enlace a mano se guarda en el .txt y vuelve a salir.
func _enlaces_a_mano() -> void:
	var antes: int = _fallos
	var probados: int = 0
	for alg in Generador.ALGORITMOS:
		for s in range(1, 30):
			var par: Dictionary = {"algoritmo": alg, "semilla": s, "barreras": 3, "nombre": "PruebaEnlaces"}
			var m: Dictionary = Generador.new().generar(par)
			var barreras: Array = []
			for en in m["enlaces"]:
				if not bool(en["fijo"]):
					barreras.append(en)
			if barreras.is_empty():
				continue
			probados += 1
			var suelta: Dictionary = Generador.new().generar(par, {}, {String(barreras[0]["a_id"]): ""})
			var err: PackedStringArray = Exportador.validar(suelta)
			_ok(not err.is_empty() and "; ".join(err).contains(String(barreras[0]["a_id"])), "soltar %s da error: %s semilla %d" % [String(barreras[0]["a_id"]), alg, s], "; ".join(err))
			_ok(not bool(Exportador.exportar(suelta)["ok"]), "con una barrera suelta no se exporta: %s semilla %d" % [alg, s])
			_ok(not "\n".join(suelta["lineas"]).contains("hace=%s." % String(barreras[0]["a_id"])), "la barrera suelta no tiene regla: %s semilla %d" % [alg, s])
			if barreras.size() >= 2:
				var cruce: Dictionary = {String(barreras[0]["a_id"]): String(barreras[1]["de_id"]), String(barreras[1]["a_id"]): String(barreras[0]["de_id"])}
				var mc: Dictionary = Generador.new().generar(par, {}, cruce)
				var txt: String = "\n".join(mc["lineas"])
				_ok(txt.contains("cuando=%s." % String(barreras[1]["de_id"])) and txt.contains("cuando=%s." % String(barreras[0]["de_id"])), "el cruce de enlaces sale en las reglas: %s semilla %d" % [alg, s])
				_ok(Exportador.enlaces_de(Exportador.texto_mapa(mc)) == cruce, "los enlaces a mano se guardan en el .txt: %s semilla %d" % [alg, s])
				_ok(Exportador._sin_fecha(Exportador._regenerado(Exportador.texto_mapa(mc))) == Exportador._sin_fecha(Exportador.texto_mapa(mc)), "y de ahí vuelve a salir el mismo archivo: %s semilla %d" % [alg, s])
	_ok(probados >= 30, "hay mapas con barreras para probar", "%d" % probados)
	_resumen("9 enlazar a mano: lo suelto da error y no se exporta; los cambios se guardan (%d mapas)" % probados, antes)


## Cuántos objetos hay de cada tipo y cuántas letras de cada clase: mover no crea ni destruye nada.
func _censo(m: Dictionary) -> Dictionary:
	var res: Dictionary = {}
	for o in m["objetos"]:
		res[String(o["tipo"])] = int(res.get(String(o["tipo"]), 0)) + 1
	for fila in m["filas"]:
		for ch in ["S", "W", "A", "T"]:
			res["letra " + String(ch)] = int(res.get("letra " + String(ch), 0)) + String(fila).count(String(ch))
	return res


## 11 · Mover elementos a mano: cada tipo movible se lleva a un sitio bueno (queda justo ahí), a una pared (queda en el suelo válido
## más cercano), a la otra punta del mapa y encima de otra cosa. En todos los casos el mapa pasa TODAS las comprobaciones de siempre
## (válido, tierra de una pieza, llave alcanzable, barreras con solución), no aparece ni desaparece nada, y lo movido se guarda en el .txt.
func _mover_elementos() -> void:
	var antes: int = _fallos
	var probados: Dictionary = {}
	var exactos: int = 0
	var ajustados: int = 0
	var rechazados: int = 0
	for alg in Generador.ALGORITMOS:
		for s in range(1, 7):
			var par: Dictionary = {"algoritmo": alg, "semilla": s, "nombre": "PruebaMover", "barreras": 2, "salida_a": "Cueva:desde_bosque, MonteSumicio:inicio"}
			var base: Dictionary = Generador.new().generar(par)
			var filas: PackedStringArray = base["filas"]
			var w: int = int(base["ancho"])
			var h: int = int(base["alto"])
			var ocupadas: Dictionary = {}
			for o in base["objetos"]:
				ocupadas[o["c"]] = true
			var visto_tipo: Dictionary = {}
			for o in base["objetos"]:
				var tipo: String = String(o["tipo"])
				if not Generador.MOVIBLES.has(tipo) or String(o["id"]).begins_with("cat") or visto_tipo.has(tipo):
					continue
				visto_tipo[tipo] = true
				probados[tipo] = true
				var de: Vector2i = o["c"]
				# Destinos: el vecino libre más cercano, una pared pegada, la esquina opuesta del mapa y la casilla de otro objeto.
				var destinos: Array = [Vector2i(0, 0), Vector2i(w - 1 - de.x, h - 1 - de.y)]
				for r in range(1, 5):
					for d in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
						var c: Vector2i = de + d
						if c.x > 0 and c.y > 0 and c.x < w - 1 and c.y < h - 1 and filas[c.y][c.x] == "." and not ocupadas.has(c) and destinos.size() < 3:
							destinos.append(c)
				for otro in base["objetos"]:
					if (otro["c"] as Vector2i) != de and destinos.size() < 4:
						destinos.append(otro["c"])
				for a in destinos:
					var m: Dictionary = _revisar(par, {}, {}, {de: a})
					var quien: String = "%s semilla %d, %s de %s a %s" % [alg, s, tipo, de, a]
					_ok(_censo(m) == _censo(base), "mover no crea ni destruye nada: " + quien, "%s / %s" % [_censo(m), _censo(base)])
					var hechos: Dictionary = m["movidos"]
					if hechos.has(de):
						var fin: Vector2i = hechos[de]
						var esta: bool = false
						for o2 in m["objetos"]:
							esta = esta or ((o2["c"] as Vector2i) == fin and String(o2["tipo"]) == tipo)
						_ok(esta, "el elemento está donde dice que ha quedado: " + quien, str(fin))
						_ok(m["filas"][fin.y][fin.x] != "#" and m["filas"][fin.y][fin.x] != "~", "y ha quedado en suelo: " + quien, m["filas"][fin.y][fin.x])
						if fin == (a as Vector2i):
							exactos += 1
						else:
							ajustados += 1
							_ok("\n".join(m["avisos"]).contains("ha quedado en"), "si el sitio se ajusta, se avisa: " + quien)
						var texto: String = Exportador.texto_mapa(m)
						_ok(Exportador.movidos_de(texto) == hechos, "lo movido se guarda en el .txt: " + quien)
						_ok(Exportador._sin_fecha(Exportador._regenerado(texto)) == Exportador._sin_fecha(texto), "y de ahí vuelve a salir el mismo archivo: " + quien)
					else:
						rechazados += 1
						_ok("\n".join(m["avisos"]).contains("No se ha podido mover"), "si no se puede mover, se avisa: " + quien, "\n".join(m["avisos"]))
						_ok(m["filas"] == base["filas"], "y el mapa queda como estaba: " + quien)
	# Los que el generador reparte solo (limos, gólem, cofres por calidad… solo existen añadidos a mano: sección 12).
	for tipo in ["guerrero", "arquero", "brasero", "jarron", "cofre_tesoro", "cofre_llave", "salida", "entrada", "inicio"]:
		_ok(probados.has(tipo), "se ha probado a mover un «%s»" % tipo)
	_ok(exactos > 50 and ajustados > 50, "hay casos de sitio exacto y de sitio ajustado", "%d exactos, %d ajustados, %d rechazados" % [exactos, ajustados, rechazados])
	# Un movimiento que apunta a una casilla donde ya no hay nada se descarta con aviso y no rompe.
	var huerfano: Dictionary = _revisar({"algoritmo": "salas", "semilla": 3, "nombre": "PruebaMover"}, {}, {}, {Vector2i(0, 0): Vector2i(5, 5)})
	_ok((huerfano["movidos"] as Dictionary).is_empty() and "\n".join(huerfano["avisos"]).contains("ya no hay nada"), "un movimiento sin elemento se descarta con aviso")
	_resumen("11 mover elementos a mano: %d en su sitio, %d ajustados al válido más cercano, %d rechazados" % [exactos, ajustados, rechazados], antes)


## 12 · Enemigos y cofres añadidos a mano: uno de cada tipo de enemigo y cofres de cada calidad y premio, pedidos en suelo libre, en
## paredes y en la esquina del mapa. El mapa pasa TODAS las comprobaciones de siempre; lo que se pone queda en suelo; cada cofre lleva
## su recompensa (la del común, sorteada de su bolsa y siempre la misma para el mismo mapa); y lo añadido se guarda en el .txt.
func _anadir_enemigos_y_cofres() -> void:
	var antes: int = _fallos
	var puestos: int = 0
	var ajustados: int = 0
	var premios_comunes: Dictionary = {}
	for alg in Generador.ALGORITMOS:
		for s in range(1, 5):
			var par: Dictionary = {"algoritmo": alg, "semilla": s, "nombre": "PruebaAnadir", "barreras": 2, "estilo": "bosque", "luz": "bosque"}
			var base: Dictionary = Generador.new().generar(par)
			var w: int = int(base["ancho"])
			var h: int = int(base["alto"])
			var ocupadas: Dictionary = {}
			for o in base["objetos"]:
				ocupadas[o["c"]] = true
			var libres: Array = []
			var paredes: Array = [Vector2i(0, 0)]
			for y in range(1, h - 1):
				for x in range(1, w - 1):
					var c: Vector2i = Vector2i(x, y)
					if base["filas"][y][x] == "." and not ocupadas.has(c) and (x * 3 + y * 7) % 5 == 0:
						libres.append(c)
					elif base["filas"][y][x] == "#" and (x * 5 + y * 3) % 31 == 0:
						paredes.append(c)
			var sitios: Array = libres + paredes
			var anad: Array = []
			var k: int = 0
			for tipo in Generador.ORDEN_ENEMIGOS:
				anad.append({"que": "enemigo", "tipo": tipo, "c": sitios[(k * 7) % sitios.size()]})
				k += 1
			for calidad in Generador.ORDEN_COFRES:
				var premios = Generador.COFRES[calidad]["premios"]
				if premios is Dictionary:
					for pr in premios:
						anad.append({"que": "cofre", "tipo": calidad, "premio": pr, "c": sitios[(k * 7) % sitios.size()]})
						k += 1
				else:
					for _i in range(5):
						anad.append({"que": "cofre", "tipo": calidad, "c": sitios[(k * 7) % sitios.size()]})
						k += 1
			anad.append({"que": "enemigo", "tipo": "no_existe", "c": sitios[0]})
			var m: Dictionary = _revisar(par, {}, {}, {}, anad)
			var quien: String = "%s semilla %d" % [alg, s]
			var hechos: Array = m["anadidos"]
			var avisos: String = "\n".join(m["avisos"])
			_ok(avisos.contains("no se reconoce"), "un añadido de tipo desconocido se descarta con aviso: " + quien)
			# 7/12: la Coca sin agua honda cerca se rechaza con otro aviso («necesita AGUA HONDA…»), no con «No se ha podido poner».
			_ok(hechos.size() + avisos.count("No se ha podido poner") + avisos.count("necesita AGUA HONDA") == anad.size() - 1, "todo lo pedido o se pone o se avisa de que no: " + quien, "%d puestos de %d" % [hechos.size(), anad.size() - 1])
			var lineas: String = "\n".join(m["lineas"])
			for a in hechos:
				puestos += 1
				var c2: Vector2i = a["c"]
				# 7/12: las trampas de pared (flechas y dragón) van METIDAS en un muro, con suelo delante (3/12); la Coca, en agua honda. Todo lo demás, en suelo.
				var en_muro: bool = String(a["tipo"]) == "trampa_flechas" or String(a["tipo"]) == "trampa_dragon"
				var car: String = String(m["filas"][c2.y][c2.x])
				if en_muro:
					_ok(car == "#", "las trampas de pared quedan en un muro: " + quien, "%s en %s (%s)" % [a["tipo"], c2, car])
				elif String(a["tipo"]) == "coca":
					_ok(car == "~", "la Coca queda en agua: " + quien, "%s en %s (%s)" % [a["tipo"], c2, car])
				else:
					_ok(car != "#" and car != "~", "lo añadido queda en suelo: " + quien, "%s en %s" % [a["tipo"], c2])
				var esta: bool = false
				for o2 in m["objetos"]:
					esta = esta or ((o2["c"] as Vector2i) == c2 and o2.has("anadido"))
				_ok(esta, "y se dibuja donde dice: " + quien, str(c2))
				if String(a["que"]) == "cofre":
					var def: Dictionary = Generador.COFRES[String(a["tipo"])]
					_ok(lineas.contains(" cofre %d %d" % [c2.x, c2.y]) and String(a["da"]) != "", "el cofre tiene su línea y su recompensa: " + quien, str(a))
					if String(a["tipo"]) == "comun":
						_ok((def["premios"] as Array).has(String(a["da"])), "el premio del común sale de su bolsa: " + quien, String(a["da"]))
						premios_comunes[String(a["da"])] = true
					else:
						_ok((def["premios"] as Dictionary).has(String(a["premio"])), "el épico y el legendario llevan el premio pedido: " + quien, str(a))
				elif String(a["tipo"]) == "mouro":
					# 21/11: el mouro generado lleva su mámoa al lado, enlazada (sin ella sería un enemigo normal).
					var con_tumba: bool = lineas.contains(" mouro %d %d mamoa=mamoa_m" % [c2.x, c2.y]) and lineas.contains(" mamoa ")
					var avisado: bool = avisos.contains("El mouro de (%d, %d) no tiene sitio para su mámoa" % [c2.x, c2.y])
					_ok(con_tumba or avisado, "el mouro sale con su mámoa enlazada (o se avisa de que no cabe): " + quien)
			ajustados += avisos.count("era el sitio válido más cercano")
			# Lo mismo dos veces da lo mismo (el sorteo de los comunes no cambia de una vez a otra) y vuelve del .txt.
			var otra: Dictionary = Generador.new().generar(par, {}, {}, {}, {}, anad)
			_ok(otra["filas"] == m["filas"] and otra["lineas"] == m["lineas"], "añadir lo mismo dos veces da el mismo mapa: " + quien)
			var texto: String = Exportador.texto_mapa(m)
			_ok(Exportador.anadidos_de(texto).size() == hechos.size(), "lo añadido se guarda en el .txt: " + quien)
			_ok(Exportador._sin_fecha(Exportador._regenerado(texto)) == Exportador._sin_fecha(texto), "y de ahí vuelve a salir el mismo archivo: " + quien)
	_ok(puestos > 200 and ajustados > 20, "se han puesto muchos, y algunos ajustados de sitio", "%d puestos, %d ajustados" % [puestos, ajustados])
	_ok(premios_comunes.size() >= 5, "los cofres comunes sortean premios distintos", str(premios_comunes.keys()))
	_resumen("12 enemigos y cofres añadidos a mano: %d puestos, %d ajustados de sitio, %d premios distintos en los comunes" % [puestos, ajustados, premios_comunes.size()], antes)


## 13 · Cofres que aparecen al caer enemigos: el enlace escribe un vigía con las casillas de sus enemigos y la condición en el cofre;
## sigue al enemigo cuando se mueve; un extremo que no existe se descarta con aviso; el cofre de la llave no se enlaza; y se guarda en el .txt.
## (Que el cofre aparezca de verdad al caer cada tipo de enemigo se comprobó en el juego: DIARIO, 18/11.)
func _cofres_que_aparecen() -> void:
	var antes: int = _fallos
	var enlazados: int = 0
	for alg in Generador.ALGORITMOS:
		for s in range(1, 5):
			var par: Dictionary = {"algoritmo": alg, "semilla": s, "nombre": "PruebaAparece", "barreras": 2}
			var base: Dictionary = Generador.new().generar(par)
			var quien: String = "%s semilla %d" % [alg, s]
			var goblins: Array = []
			var tesoro: Vector2i = Vector2i(-1, -1)
			var llave: Vector2i = Vector2i(-1, -1)
			var ocupadas: Dictionary = {}
			for o in base["objetos"]:
				ocupadas[o["c"]] = true
				if String(o["tipo"]) == "guerrero" or String(o["tipo"]) == "arquero":
					goblins.append(o["c"])
				elif String(o["tipo"]) == "cofre_tesoro":
					tesoro = o["c"]
				elif String(o["tipo"]) == "cofre_llave":
					llave = o["c"]
			if goblins.size() < 2 or tesoro.x < 0:
				continue
			var libres: Array = []
			for y in range(1, int(base["alto"]) - 1):
				for x in range(1, int(base["ancho"]) - 1):
					if base["filas"][y][x] == "." and not ocupadas.has(Vector2i(x, y)) and (x + y * 3) % 7 == 0:
						libres.append(Vector2i(x, y))
			var g0: Vector2i = goblins[0]
			var g1: Vector2i = goblins[1]
			var anad: Array = [{"que": "enemigo", "tipo": "limo", "c": libres[0]}, {"que": "cofre", "tipo": "comun", "c": libres[1]}]
			var apar: Array = [{"cofre": "%d,%d" % [tesoro.x, tesoro.y], "enemigos": ["%d,%d" % [g0.x, g0.y], "%d,%d" % [g1.x, g1.y]]},
				{"cofre": "a1", "enemigos": ["a0"]}, {"cofre": "a7", "enemigos": ["a0"]}, {"cofre": "a1", "enemigos": ["0,0"]}]
			if llave.x >= 0:
				apar.append({"cofre": "%d,%d" % [llave.x, llave.y], "enemigos": ["a0"]})
			# Con el primer goblin movido a otra casilla: el enlace tiene que nombrar la casilla NUEVA.
			var movidos: Dictionary = {g0: libres[2]}
			var m: Dictionary = Generador.new().generar(par, {}, {}, {}, movidos, anad, apar)
			_ok((Exportador.validar(m) as PackedStringArray).is_empty(), "el mapa con cofres enlazados es válido: " + quien, str(Exportador.validar(m)))
			var hechas: Array = m["apariciones"]
			_ok(hechas.size() == 2, "valen el enlace del tesoro y el del cofre añadido; los imposibles se descartan: " + quien, str(hechas))
			var avisos: String = "\n".join(m["avisos"])
			_ok(avisos.contains("ya no está en el mapa"), "un extremo que no existe se descarta con aviso: " + quien)
			var lineas: String = "\n".join(m["lineas"])
			if hechas.size() == 2:
				enlazados += 2
				var g0_fin: Vector2i = (m["movidos"] as Dictionary).get(g0, g0)
				_ok(lineas.contains("de=%d,%d+%d,%d flag=" % [g0_fin.x, g0_fin.y, g1.x, g1.y]), "el vigía del tesoro nombra a sus dos goblins, el movido en su casilla nueva: " + quien, "%s y %s" % [g0_fin, g1])
				_ok(lineas.contains("; pieza tesoro cofre") and lineas.contains("da=oro:60+pocion:1 aparece_si=flag.pruebaaparece.tesoro.aparece"), "el cofre del tesoro lleva su condición de aparecer: " + quien)
				_ok(lineas.count(" vigia_ap") == 2 and lineas.count(".aparece") == 4, "un vigía y una condición por enlace: " + quien, "%d vigías" % lineas.count(" vigia_ap"))
				var flechas: int = 0
				for en in m["enlaces"]:
					flechas += 1 if bool(en.get("aparece", false)) else 0
				_ok(flechas == 3, "una flecha por enemigo enlazado: " + quien, str(flechas))
			if llave.x >= 0:
				_ok(lineas.count("; pieza cofre_llave cofre") == 1 and not lineas.contains("cofre_llave.aparece"), "el cofre de la llave no se enlaza: " + quien)
			var texto: String = Exportador.texto_mapa(m)
			_ok(Exportador.apariciones_de(texto).size() == hechas.size(), "los enlaces se guardan en el .txt: " + quien)
			_ok(Exportador._sin_fecha(Exportador._regenerado(texto)) == Exportador._sin_fecha(texto), "y de ahí vuelve a salir el mismo archivo: " + quien)
	_ok(enlazados >= 12, "hay mapas con cofres enlazados para probar", str(enlazados))
	_resumen("13 cofres que aparecen al caer enemigos: %d enlaces en mapas de los tres algoritmos" % enlazados, antes)


## 14 · Salidas añadidas a mano: de 1 a 4 casillas, al pisar o con E, con marca o sin ella, con nombre de llegada o sin él, pedidas
## en suelo y en paredes. Cada una queda en casillas de suelo seguidas con su llegada pegada (y no encima); la línea dice lo pedido;
## un destino mal escrito o un nombre de llegada repetido se avisan; y se guardan en el .txt.
## (Que al pisarla o al pulsar E empiece el viaje se comprobó en el juego: DIARIO, 18/11.)
func _salidas_a_mano() -> void:
	var antes: int = _fallos
	var puestas: int = 0
	var accesos_boca: int = 0
	for alg in Generador.ALGORITMOS:
		for s in range(1, 5):
			var par: Dictionary = {"algoritmo": alg, "semilla": s, "nombre": "PruebaSalidas", "barreras": 2}
			var base: Dictionary = Generador.new().generar(par)
			var w: int = int(base["ancho"])
			var h: int = int(base["alto"])
			var quien: String = "%s semilla %d" % [alg, s]
			var sitios: Array = []
			for y in range(1, h - 1):
				for x in range(1, w - 1):
					if (x * 7 + y * 11) % 53 == 0:
						sitios.append(Vector2i(x, y))             # suelo o pared, lo que caiga
			var anad: Array = []
			for k in range(8):
				anad.append({"que": "salida", "tipo": "Cueva:desde_bosque", "modo": "usar" if k % 2 == 1 else "pisar", "ancho": 1 + k % 4, "marca": k % 3 != 0,
					"llegada": ("puerta_%d" % k) if k < 4 else "", "acceso": ["", "sendero", "boca"][k % 3], "c": sitios[(k * 3) % sitios.size()]})
			anad.append({"que": "salida", "tipo": "sin_dos_puntos", "c": sitios[0]})
			anad.append({"que": "salida", "tipo": "Cueva:desde_bosque", "llegada": "puerta_0", "c": sitios[1]})       # nombre repetido
			anad.append({"que": "salida", "tipo": "Cueva:desde_bosque", "llegada": "con espacio", "c": sitios[2]})    # nombre que no vale
			var m: Dictionary = _revisar(par, {}, {}, {}, anad)
			var avisos: String = "\n".join(m["avisos"])
			_ok(avisos.contains("no dice a dónde va"), "una salida sin destino se descarta con aviso: " + quien)
			_ok(avisos.count("no vale") >= 1, "un nombre de llegada repetido o mal escrito se avisa: " + quien, avisos)
			var lineas: String = "\n".join(m["lineas"])
			var nombres: Dictionary = {}
			for a in m["anadidos"]:
				puestas += 1
				var celdas: Array = a["celdas"]
				var e: Vector2i = a["entrada"]
				_ok(celdas.size() == int(a["ancho"]), "la salida ocupa las casillas pedidas: " + quien, str(a))
				var seguidas: bool = true
				var pegada: bool = false
				for i in range(celdas.size()):
					var c: Vector2i = celdas[i]
					seguidas = seguidas and m["filas"][c.y][c.x] != "#" and m["filas"][c.y][c.x] != "~" and (i == 0 or (c - (celdas[i - 1] as Vector2i)).length_squared() == 1)
					pegada = pegada or (c - e).length_squared() == 1
				_ok(seguidas, "sus casillas son suelo y van seguidas: " + quien, str(celdas))
				_ok(pegada and not celdas.has(e) and m["filas"][e.y][e.x] != "#", "su llegada está pegada a ella, en suelo y no encima: " + quien, "%s / %s" % [celdas, e])
				# El acceso: las losas del sendero son suelo con la letra R; una boca ocupa una casilla y entra hacia arriba (la salida, encima de su llegada).
				for lo in a["losas"]:
					_ok(m["filas"][lo.y][lo.x] == "R", "las losas del acceso son losas en el plano: " + quien, "%s = %s" % [lo, m["filas"][lo.y][lo.x]])
				_ok(String(a["acceso"]) == "" or not (a["losas"] as Array).is_empty(), "un acceso con sendero o boca pinta alguna losa: " + quien, str(a))
				_ok(String(a["acceso"]) != "" or (a["losas"] as Array).is_empty(), "una salida «tal cual» no pinta losas: " + quien)
				if String(a["acceso"]) == "boca":
					accesos_boca += 1
					_ok(celdas.size() == 1 and (celdas[0] as Vector2i) == e + Vector2i(0, -1), "la boca entra hacia arriba: la salida queda encima de su llegada: " + quien, "%s / %s" % [celdas, e])
					_ok(base["filas"][(celdas[0] as Vector2i).y][(celdas[0] as Vector2i).x] == "#", "y está excavada en lo que era pared: " + quien)
				_ok(not nombres.has(String(a["llegada"])), "cada llegada tiene un nombre distinto: " + quien, String(a["llegada"]))
				nombres[String(a["llegada"])] = true
				_ok(lineas.contains("; pieza %s entrada %d %d" % [String(a["llegada"]), e.x, e.y]), "la llegada tiene su línea: " + quien, String(a["llegada"]))
				var c0: Vector2i = celdas[0]
				var mia: String = ""
				for l in m["lineas"]:
					if String(l).contains(" salida %d %d a=Cueva:desde_bosque" % [c0.x, c0.y]):
						mia = String(l)
				_ok(mia != "" and mia.contains(" modo=usar") == (String(a["modo"]) == "usar") and mia.contains(" marca=no") == (not bool(a["marca"])) and mia.contains(" celdas=") == (int(a["ancho"]) > 1),
					"la línea de la salida dice el modo, la marca y las casillas pedidas: " + quien, mia)
			var texto: String = Exportador.texto_mapa(m)
			_ok(Exportador.anadidos_de(texto).size() == (m["anadidos"] as Array).size(), "las salidas se guardan en el .txt: " + quien)
			_ok(Exportador._sin_fecha(Exportador._regenerado(texto)) == Exportador._sin_fecha(texto), "y de ahí vuelve a salir el mismo archivo: " + quien)
	_ok(puestas >= 60, "se han puesto muchas salidas", str(puestas))
	_ok(accesos_boca >= 8, "varias de ellas con boca en la pared", str(accesos_boca))
	_resumen("14 salidas añadidas a mano: %d puestas en mapas de los tres algoritmos, %d con boca en la pared" % [puestas, accesos_boca], antes)


## 10 · Catálogo de puzles: cada plantilla se puede poner a mano en alguna sala y el mapa sigue siendo válido; sus líneas salen con el
## prefijo de la instancia y dentro del mapa; si no cabe, avisa y no rompe nada; en salas pequeñas el suelo se ajusta (se excava);
## los puzles a mano se guardan en el .txt.
func _catalogo() -> void:
	var antes: int = _fallos
	var cat: Dictionary = Catalogo.todos()
	_ok(cat.size() >= 4, "el catálogo carga sus plantillas", str(cat.keys()))
	for cid in cat:
		# Ninguna pared de la plantilla queda de punta (suelo por tres lados si la plantilla va en medio de una sala): en el juego esa
		# casilla es una pieza de esquina estrecha que deja un hueco visible (playtest de Pablo, 17/11).
		var fp: Array = cat[cid]["filas"]
		for y in range(fp.size()):
			for x in range(String(fp[y]).length()):
				if String(fp[y])[x] != "#":
					continue
				var abiertos: int = 0
				for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
					var q: Vector2i = Vector2i(x, y) + d
					if q.y < 0 or q.y >= fp.size() or q.x < 0 or q.x >= String(fp[q.y]).length() or String(fp[q.y])[q.x] != "#":
						abiertos += 1
				_ok(abiertos <= 2, "ninguna pared de «%s» queda de punta" % cid, "(%d, %d) con %d lados abiertos" % [x, y, abiertos])
		# 27/11: las plantillas `; solo_mano si` (las SALAS MUESTRARIO de piezas, de 28 a 44 casillas de ancho) no caben en los mapas de 40 × 34 de esta prueba y solo se ponen a mano en los niveles de
		# revisión de assets: su colocación (y que el mapa siga válido) la comprueba `prueba_niveles_cueva_ruinas.gd` con los niveles de verdad. Aquí solo se les pide lo de arriba (paredes sin punta).
		if bool((cat[cid] as Dictionary).get("solo_mano", false)):
			continue
		var puestos: int = 0
		for alg in ["salas", "pagina"]:
			for s in range(1, 9):
				var par: Dictionary = {"algoritmo": alg, "semilla": s, "nombre": "PruebaCat"}
				var base: Dictionary = Generador.new().generar(par)
				for sala in base["salas"]:
					if String(sala["rol"]) == "inicio":
						continue
					var m: Dictionary = _revisar(par, {}, {int(sala["id"]): cid})
					if (m["puzles"] as Dictionary).get(int(sala["id"]), "") != cid:
						continue
					puestos += 1
					var txt: String = "\n".join(m["lineas"])
					_ok(txt.contains("cat1_") or (cat[cid]["lineas"] as Array).is_empty(), "las piezas de «%s» llevan el prefijo de la instancia" % cid)
					_ok(not txt.contains("$"), "no queda ningún comodín sin sustituir en «%s»" % cid, txt)
					_ok(Exportador.puzles_de(Exportador.texto_mapa(m)) == {int(sala["id"]): cid}, "el puzle a mano se guarda en el .txt: " + cid)
					break
		# Las plantillas muy anchas (molino_paso_bajo mide 15) solo caben en las pocas salas generadas que llegan a ese ancho: para ellas basta con que
		# aparezcan en 2 de 16 mapas (con los anchos de sala por defecto casi ninguna sala las admite; no es un fallo de la plantilla).
		# 27/11: lo mismo para las plantillas que dicen en su `; prueba mapa` que necesitan un mapa más grande que el de 40 × 34 de esta prueba (las de ruinas y cueva de 9 a 12 casillas de ancho: caben
		# en 4 a 7 de los 16 mapas, y se prueban puestas y jugadas en mapas grandes con `comprobar_puzles_agua.gd` y `prueba_niveles_cueva_ruinas.gd`).
		var min_mapas: int = 2 if (int(cat[cid]["ancho"]) >= 14 or not (cat[cid]["mapa"] as Dictionary).is_empty()) else 8
		_ok(puestos >= min_mapas, "«%s» se puede poner en al menos %d de 16 mapas" % [cid, min_mapas], "%d" % puestos)
	# Salas pequeñas (2-3 casillas): la plantilla de 5 × 3 no cabe y el suelo se ajusta.
	# 24/11: con más plantillas de activador de barrera, el mapa de base cambia y alguna sala ya es lo bastante grande: puesto sin excavar
	# también vale. Lo que se pide es que se ponga casi siempre y que, en la mayoría, haya hecho falta excavar.
	var puestos2: int = 0
	var excavados: int = 0
	for s in range(1, 13):
		var par2: Dictionary = {"algoritmo": "pagina", "semilla": s, "lado_min": 2, "lado_max": 3, "pasillos": 0, "n_salas": 6}
		var base2: Dictionary = Generador.new().generar(par2)
		for sala in base2["salas"]:
			if String(sala["rol"]) == "inicio":
				continue
			var m2: Dictionary = _revisar(par2, {}, {int(sala["id"]): "braseros_premio"})
			if (m2["puzles"] as Dictionary).has(int(sala["id"])):
				puestos2 += 1
				excavados += 1 if "\n".join(m2["filas"]).count("#") < "\n".join(base2["filas"]).count("#") else 0
				break
			else:
				_ok("\n".join(m2["avisos"]).contains("braseros_premio"), "si no cabe ni excavando, lo dice: semilla %d" % s, "\n".join(m2["avisos"]))
	_ok(puestos2 >= 8, "el puzle se pone en salas pequeñas en casi todas las semillas", "%d de 12" % puestos2)
	_ok(excavados >= 6, "en la mayoría hace falta excavar roca (autoajuste del suelo)", "%d de 12" % excavados)
	var no: Dictionary = _revisar({"algoritmo": "salas", "semilla": 2}, {}, {999: "rio_lava", 1: "no_existe"})
	_ok((no["avisos"] as PackedStringArray).size() >= 2 and (no["puzles"] as Dictionary).is_empty(), "una sala o un puzle que no existen avisan y no rompen", "\n".join(no["avisos"]))
	_resumen("10 catálogo de puzles: %d plantillas, a mano, con autoajuste del suelo" % cat.size(), antes)


func _texto() -> void:
	var antes: int = _fallos
	for alg in Generador.ALGORITMOS:
		var ret: Dictionary = {Vector2i(3, 3): ".", Vector2i(4, 3): "~"} if alg == "cueva" else {}
		var m: Dictionary = Generador.new().generar({"algoritmo": alg, "semilla": 77, "nombre": "PruebaTexto"}, ret)
		var txt: String = Exportador.texto_mapa(m)
		var lineas: PackedStringArray = txt.split("\n")
		var bien: bool = true
		for y in range(int(m["alto"])):
			bien = bien and lineas[y] == (m["filas"] as PackedStringArray)[y]
		_ok(bien, "las filas del plano son las primeras líneas del .txt: " + alg)
		var comentarios: bool = true
		for y in range(int(m["alto"]), lineas.size()):
			comentarios = comentarios and (lineas[y] == "" or lineas[y].begins_with(";"))
		_ok(comentarios, "todo lo demás son líneas «;»: " + alg)
		_ok(txt.contains(Exportador.MARCA) and txt.contains("; zona 1,1.."), "lleva la marca del generador y la zona: " + alg)
		var par: Dictionary = Exportador.parametros_de(txt)
		_ok(int(par.get("semilla", -1)) == 77 and String(par.get("algoritmo", "")) == alg, "la cabecera guarda los parámetros: " + alg)
		_ok(Exportador.retoques_de(txt).size() == ret.size(), "la cabecera guarda los retoques: " + alg)
		_ok(Exportador._sin_fecha(Exportador._regenerado(txt)) == Exportador._sin_fecha(txt), "de la cabecera vuelve a salir el mismo archivo: " + alg)
		var esc: String = Exportador.texto_escena(m)
		_ok(esc.contains("nivel = \"PruebaTexto\"") and esc.contains("res://escenas/puzle.gd") and esc.contains(Exportador.MARCA_ESCENA), "la escena nombra el nivel y cuelga Puzles: " + alg)
		_ok(esc.contains("arqueros = true") == bool(m["arqueros"]), "la escena pide arqueros solo si hay letras A: " + alg)
	_resumen("7 el texto exportado (plano, cabecera, parámetros, escena)", antes)


func _nombres() -> void:
	var antes: int = _fallos
	for malo in ["", "con espacio", "ñandú", "9nueve", "a.b", "a/b"]:
		_ok(Exportador.nombre_valido(malo) != "", "nombre rechazado: «%s»" % malo)
	for bueno in ["MazmorraGen", "Cripta_02", "x"]:
		_ok(Exportador.nombre_valido(bueno) == "", "nombre aceptado: «%s»" % bueno)
	var est: Dictionary = Exportador.estado_destino("cueva")
	_ok(String(est["mapa"]).ends_with("Cueva.txt") and not bool(est["mapa_nuestro"]), "«cueva» se reconoce como el mapa hecho a mano Cueva.txt", str(est))
	var m: Dictionary = Generador.new().generar({"nombre": "Cueva"})
	var res: Dictionary = Exportador.exportar(m)
	_ok(not bool(res["ok"]) and (res["escritos"] as Array).is_empty(), "exportar sobre un mapa hecho a mano se niega y no escribe nada", String(res["error"]))
	_resumen("8 nombres de nivel y protección de los mapas hechos a mano", antes)

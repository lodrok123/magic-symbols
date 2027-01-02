extends "res://herramientas/medir_huecos_puertas.gd"
## 02/01/2027 · CERRAR LOS RODEOS del Bosque 01 (`presentacion/cierre_recintos.gd`, línea `; cierra_recintos si` del mapa):
##   1 · las siete puertas CERRADAS no se rodean (inundación de 9 casillas a cada lado, paso 0,15);
##   2 · abiertas, las siete se cruzan andando con las teclas en los dos sentidos, por el medio y un poco a cada lado;
##   3 · ningún círculo cae en una `#` de `; muros_ruina` ni en suelo lejos del borde, y cada cara cerrada tiene su seto dibujado;
##   4 · con todo abierto, a las casillas de suelo a las que se llegaba sin el cierre se sigue llegando, y a las piezas (usar, pisar, recoger) igual;
##   5 · otro bosque (BosqueProto02) queda sin círculos.
##   powershell -File tools\gd_claude.ps1 prueba_cierre_recintos
## Con `-Extra "romper"` se quita el cierre antes de medir: TIENE que fallar. Acaba con «FALLOS: n».

const CUALES: Array = ["cerrojo_7_puerta_18_44", "cerrojo_7_puerta_22_35", "cerrojo_7_puerta_14_35", "cerrojo_13_puerta_16_17", "cerrojo_13_puerta_25_9", "cats9_puerta", "cats11_puerta"]
const Cuestas = preload("res://mundo/cuestas_3d.gd")
const P := 0.15
const LIM := 9            ## casillas a cada lado de la puerta
const P_NIVEL := 0.23     ## paso de la inundación del nivel entero
const ABREN: Array = ["puerta", "cerrojo", "seto", "muro", "barril", "puente", "compuerta", "veta"]      ## piezas cuya casilla se da por abierta
const SE_ALCANZAN: Array = ["cofre", "brasero", "jarron", "pulsador", "nota", "cuerda", "barril", "zona_recolectables", "entrada", "salida", "receptor"]
const ALCANCE := 3.2      ## u a la que vale E (`PuertaPuzle.ALCANCE_USAR`)

var cierre: RefCounted = null


func _escenario() -> void:
	nivel = "Bosque01Prototipo01"
	Engine.set_meta("lab_sin_raton", true)
	LuzTitila3D.activo = false
	await _cargar()
	if jugador == null:
		return
	cierre = maqueta.get("cierre_recintos")
	_ok("0 el nivel lleva el cierre", cierre != null and cierre.activo and not cierre.circulos.is_empty(),
		"" if cierre == null else "%d círculos, %d caras" % [cierre.circulos.size(), cierre.selladas.size()])
	if cierre == null:
		return
	for s in cierre.dudas:
		print("DUDA|%s" % s)
	var sueltas: Dictionary = {}
	for par in cierre.sin_seto:
		var c: Vector2i = par[0] + par[1]
		sueltas["%d,%d" % [c.x, c.y]] = true
	print("SIN SETO (no se cierran): %s" % " ".join(PackedStringArray(sueltas.keys())))
	var romper: bool = OS.get_cmdline_user_args().has("romper")
	_buscar_puertas()
	var mias: Array = puertas.filter(func(d): return String(d.id) in CUALES)
	_ok("0 están las siete puertas", mias.size() == CUALES.size(), "%d" % mias.size())
	var inicio: Vector2i = Terreno3D.celda_de(jugador.position)
	var arranque: Vector3 = jugador.position
	await _cerrar_todas()
	_comprobar_circulos()
	_comprobar_relleno(mias)
	if romper:
		cierre.quitar()
	# 1 · cerradas
	jugador.set("en_suelo", true)
	for d in mias:
		_situar(d)
		_lado_llegada(d, inicio)
		var r: String = _busca(d)
		_ok("1 %s cerrada no se rodea" % d.id, r.begins_with("CERRADA"), r)
		await process_frame
	# 4 · el nivel entero, con todo abierto
	for d in puertas:
		if d.has("cerrojo"):
			d.cerrojo.set_process(false)
			d.cerrojo.call("_poner", true)
		elif d.grupo == "puerta":
			d.nodo.call("poner", true)
	await avanzar(40)
	await _comprobar_nivel(arranque, romper)
	# 2 · abiertas, andando
	jugador.position = arranque
	await avanzar(5)
	_w = await _empuje(KEY_W)
	_d = await _empuje(KEY_D)
	Jugador3D.MARCHA_GIRO_PARADO = false
	Jugador3D.MARCHA_VUELTA_CURVA = false
	var S: float = Terreno3D.casilla
	for d in mias:
		var lat: Vector3 = (d.normal as Vector3).cross(Vector3.UP).normalized()
		var mal := PackedStringArray()
		var rodea := PackedStringArray()
		for sentido: float in [1.0, -1.0]:
			var nombre: String = "ida" if sentido > 0.0 else "vuelta"
			var fwd: Vector3 = (d.normal as Vector3) * sentido
			# recto por el arco, por el medio y un poco a cada lado: sin engancharse en los postes
			for lado: float in [0.0, -0.25, 0.25]:
				var desde: Vector3 = (d.centro as Vector3) - fwd * S * 0.47 + lat * lado
				var r: String = await _andar(d, fwd, [desde, (d.centro as Vector3) + fwd * S * 0.47 + lat * lado])
				if r != "":
					mal.append("%s %+.2f %s" % [nombre, lado, r])
			# de casilla a casilla, sin salir del pasillo: puede haber piedras del propio nivel que rodear
			var camino: Array = _camino(d, fwd, lat)
			var r2: String = "sin camino" if camino.is_empty() else await _andar(d, fwd, camino)
			if r2 != "":
				rodea.append("%s %s" % [nombre, r2])
		_ok("2 %s abierta se cruza por el arco en los dos sentidos" % d.id, mal.is_empty(), "; ".join(mal))
		_ok("2 %s abierta se va de un lado a otro en los dos sentidos" % d.id, rodea.is_empty(), "; ".join(rodea))
	# 5 · otro bosque
	maqueta.queue_free()
	await avanzar(10)
	nivel = "BosqueProto02"
	await _cargar()
	var otro: RefCounted = maqueta.get("cierre_recintos")
	_ok("5 BosqueProto02 queda sin círculos nuevos", jugador != null and (otro == null or (not otro.activo and otro.circulos.is_empty())))


func _cargar() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var ruta: String = String(Niveles.ESCENAS[nivel])
	var tmp: Node = (load(ruta) as PackedScene).instantiate()
	var usar: bool = bool(tmp.get("usar_escena")) if "usar_escena" in tmp else false
	tmp.free()
	await cargar(ruta, usar)
	if jugador == null:
		_ok("hay jugadora", false)
		return
	Niveles.en_curso = true        # que pisar una salida no cambie de nivel a media prueba
	for n in get_nodes_in_group("combate3d"):
		n.set("quieto", true)
	await avanzar(60)


func _comprobar_circulos() -> void:
	var S: float = Terreno3D.casilla
	var en_muro := PackedStringArray()
	var lejos := PackedStringArray()
	for h: Vector3 in cierre.circulos:
		var p := Vector3(h.x, 0.0, h.y)
		var c: Vector2i = Terreno3D.celda_de(p)
		if bool(maqueta.call("_en_muros_ruina", c)) and Terreno3D.letra_de(c) == "#":
			en_muro.append("%d,%d" % [c.x, c.y])
		if cierre.puertas.has(c):
			continue
		var cerca := false
		for d: Vector2i in cierre.DIRS:
			if Terreno3D.letra_de(c + d) != "#" and (Vector2(d) * (S * 0.5) - Vector2(p.x, p.z) + Vector2((c.x + 0.5) * S, (c.y + 0.5) * S)).dot(Vector2(d)) <= 0.1:
				cerca = true
		if Terreno3D.letra_de(c) != "#" or not cerca:
			lejos.append("%d,%d" % [c.x, c.y])
	_ok("3 ningún círculo en una `#` de muros_ruina", en_muro.is_empty(), " ".join(en_muro))
	_ok("3 ningún círculo en suelo lejos del borde", lejos.is_empty(), " ".join(lejos.slice(0, 12)))
	var setos: Array = maqueta.get("_setos")
	var sin := PackedStringArray()
	for par in cierre.selladas:
		var c: Vector2i = par[0] + par[1]
		var linea: Vector3 = Terreno3D.centro_de(par[0], 0.0) + Vector3(par[1].x, 0, par[1].y) * (S * 0.5)
		var hay := false
		for t: Transform3D in setos:
			var v := Vector2(t.origin.x - linea.x, t.origin.z - linea.z)
			if v.length() < S * 0.5 + 0.1 and Terreno3D.celda_de(t.origin) == c:
				hay = true
				break
		if not hay:
			sin.append("%d,%d" % [c.x, c.y])
	_ok("3 cada cara cerrada tiene su seto dibujado", sin.is_empty() and not cierre.selladas.is_empty(), " ".join(sin.slice(0, 12)))


## A cada lado de cada arco, un bulto de seto cuyo frente llega hasta detrás del canto exterior de su piedra.
func _comprobar_relleno(mias: Array) -> void:
	var setos: Array = maqueta.get("_setos")
	_ok("3 los bultos de seto siguen yendo de tres en tres (si no, el acabado deja el bosque sin hojas)", setos.size() % 3 == 0, "%d" % setos.size())
	for d in mias:
		var n: Node3D = d.nodo
		var c: Vector2i = n.get("celda")
		var centro: Vector3 = Terreno3D.centro_de(c, 0.0)
		var lado: Vector2i = cierre.puertas[c].lado
		var lat := Vector3(lado.x, 0, lado.y)
		var canto := 0.0
		for m in _mallas(n.find_child("marco", true, false)):
			for v in m.mesh.get_faces():
				canto = maxf(canto, absf(((m.global_transform * v) - centro).dot(lat)))
		var frentes := PackedStringArray()
		var bien := true
		for sg: float in [-1.0, 1.0]:
			var frente := 9.0
			for t: Transform3D in setos:
				var v: Vector3 = t.origin - centro
				var a: float = v.dot(lat) * sg
				if a > 0.0 and a < Terreno3D.casilla and absf(v.dot(lat.cross(Vector3.UP))) < 0.3:
					var medio: float = Vector3(t.basis.x.dot(lat), t.basis.y.dot(lat), t.basis.z.dot(lat)).length()
					frente = minf(frente, a - medio)
			frentes.append("%.2f" % frente)
			bien = bien and frente < canto - 0.05 and frente > 0.55
		_ok("3 %s: el seto llega detrás del canto del arco (%.2f)" % [d.id, canto], bien, " ".join(frentes))


## Inundación desde delante de la puerta hasta justo detrás, con la colisión de andar.
func _busca(d: Dictionary) -> String:
	var S: float = Terreno3D.casilla
	var fwd: Vector3 = d.normal
	var lat: Vector3 = fwd.cross(Vector3.UP).normalized()
	var lim: int = int(S * LIM / P)
	var visto: Dictionary = {}
	var cola: Array = []
	var antes: Vector3 = jugador.position
	for k in range(0, 8):
		for signo in [1, -1]:
			var q := Vector2i(-int(S * 0.75 / P), k * signo)
			var p: Vector3 = _punto(d, fwd, lat, q, P)
			jugador.position = p
			if cola.is_empty() and jugador.call("_puede_estar", p):
				visto[q] = p
				cola.append(q)
	var i := 0
	while i < cola.size():
		var q: Vector2i = cola[i]
		i += 1
		if q.x * P >= S * 0.6 and q.x * P <= S * 0.95 and absf(q.y * P) <= S * 0.35:
			jugador.position = antes
			var c: Vector2i = Terreno3D.celda_de(visto[q])
			return "SE RODEA (llega a %d,%d tras %d puntos)" % [c.x, c.y, i]
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var w: Vector2i = q + v
			if visto.has(w) or absi(w.x) > lim or absi(w.y) > lim:
				continue
			var p: Vector3 = _punto(d, fwd, lat, w, P)
			var pos: Vector3 = visto[q]
			var pasa := true
			for k in range(1, 4):
				jugador.position = pos
				var sig: Vector3 = (visto[q] as Vector3).lerp(p, k / 3.0)
				if not jugador.call("_puede_estar", sig):
					pasa = false
					break
				pos = sig
			if pasa:
				visto[w] = p
				cola.append(w)
	jugador.position = antes
	if cola.is_empty():
		return "sin sitio delante"
	return "CERRADA (%d puntos)" % cola.size()


## Todo el nivel desde `arranque`: los puntos a los que se llega. Las casillas de `abre` se pasan sin preguntar.
func _inundar(arranque: Vector3, abre: Dictionary) -> Array:
	var vistos: Dictionary = {Vector2i.ZERO: true}
	var claves: Array = [Vector2i.ZERO]
	var cola: Array = [arranque]
	var i := 0
	while i < cola.size():
		var q: Vector3 = cola[i]
		var kq: Vector2i = claves[i]
		i += 1
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k: Vector2i = kq + v
			if vistos.has(k):
				continue
			var p := Vector3(arranque.x + k.x * P_NIVEL, q.y, arranque.z + k.y * P_NIVEL)
			var c: Vector2i = Terreno3D.celda_de(p)
			var l: String = Terreno3D.letra_de(c)
			if l == "#" or l == " " or (l == "~" and not abre.has(c)):
				continue                 # las `#` no cuentan: lo que se pierde por ellas es el rodeo
			p.y = Cuestas.y_en(p)
			var vale: bool = abre.has(c) and Terreno3D.bloqueada(c)
			if not vale:
				jugador.position = q
				vale = bool(jugador.call("_puede_estar", p))
			if vale:
				vistos[k] = true
				claves.append(k)
				cola.append(p)
	jugador.position = arranque
	return cola


func _comprobar_nivel(arranque: Vector3, romper: bool) -> void:
	var S: float = Terreno3D.casilla
	var abre: Dictionary = {}
	var piezas: Array = []            ## [id, casilla]
	var ruta: String = HorneadorNivel.ruta_mapa(nivel)
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() < 5 or t[0] != "pieza" or not t[3].is_valid_int():
			continue
		var celdas: Array = [Vector2i(int(t[3]), int(t[4]))]
		for k in range(5, t.size()):
			if t[k].begins_with("celdas=") or t[k].begins_with("sitios="):
				for s in t[k].get_slice("=", 1).split("+"):
					celdas.append(Vector2i(int(s.get_slice(",", 0)), int(s.get_slice(",", 1))))
		if ABREN.has(t[2]):
			for c in celdas:
				abre[c] = true
		if SE_ALCANZAN.has(t[2]):
			for c in celdas:
				piezas.append([t[1], c])
	var filas: Array = maqueta.get("_mapa")
	for y in range(filas.size()):
		for x in range(String(filas[y]).length()):
			var l: String = String(filas[y])[x]
			if l != "#" and l != "~" and l != " " and not ".,gvRSmT".contains(l):
				abre[Vector2i(x, y)] = true
	jugador.set("en_suelo", true)
	var con: Array = _inundar(arranque, abre)
	await process_frame
	cierre.quitar()
	var sin: Array = _inundar(arranque, abre)
	if not romper:
		cierre.poner(filas, Callable(maqueta, "_en_muros_ruina"))
	await process_frame
	var en_con: Dictionary = {}
	for p: Vector3 in con:
		en_con[Terreno3D.celda_de(p)] = true
	var perdidas: Dictionary = {}
	var en_sin: Dictionary = {}
	for p: Vector3 in sin:
		var c: Vector2i = Terreno3D.celda_de(p)
		en_sin[c] = true
		if not en_con.has(c):
			perdidas["%d,%d" % [c.x, c.y]] = true
	print("NIVEL: %d casillas sin el cierre, %d con él" % [en_sin.size(), en_con.size()])
	_ok("4 se sigue llegando a todas las casillas de suelo", perdidas.is_empty() and en_sin.size() > 500, " ".join(PackedStringArray(perdidas.keys()).slice(0, 30)))
	var fuera := PackedStringArray()
	var ya := PackedStringArray()
	for par in piezas:
		var o: Vector3 = Terreno3D.centro_de(par[1], 0.0)
		var a := INF
		var b := INF
		for p: Vector3 in sin:
			a = minf(a, Vector2(p.x - o.x, p.z - o.z).length())
		for p: Vector3 in con:
			b = minf(b, Vector2(p.x - o.x, p.z - o.z).length())
		if a > ALCANCE:
			ya.append("%s %d,%d" % [par[0], par[1].x, par[1].y])
		elif b > maxf(a + 0.3, S * 0.5 + 0.4):
			fuera.append("%s %d,%d (%.1f -> %.1f u)" % [par[0], par[1].x, par[1].y, a, b])
	if not ya.is_empty():
		print("YA SIN ALCANCE sin el cierre: %s" % "; ".join(ya))
	_ok("4 ninguna pieza (usar, pisar, recoger) queda fuera de alcance: %d miradas" % piezas.size(), fuera.is_empty() and not piezas.is_empty(), "; ".join(fuera))


## Camino de puntos desde la casilla de antes a la de después de la puerta, sin salir de la anchura de una casilla. Vacío si no lo hay.
func _camino(d: Dictionary, fwd: Vector3, lat: Vector3) -> Array:
	var S: float = Terreno3D.casilla
	var antes: Vector3 = jugador.position
	var padre: Dictionary = {}
	var visto: Dictionary = {}
	var cola: Array = []
	var medio: int = int(S * 0.47 / P)
	for k in range(-medio, medio + 1):
		var q := Vector2i(-int(S * 0.85 / P), k)
		var p: Vector3 = (d.centro as Vector3) + fwd * (q.x * P) + lat * (q.y * P)
		p.y = Cuestas.y_en(p)
		jugador.position = p
		if jugador.call("_puede_estar", p):
			visto[q] = p
			cola.append(q)
	var i := 0
	var meta := Vector2i.MAX
	while i < cola.size():
		var q: Vector2i = cola[i]
		i += 1
		if q.x * P >= S * 0.85:
			meta = q
			break
		for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0)]:
			var w: Vector2i = q + v
			if visto.has(w) or absi(w.y) > medio or absi(w.x) > int(S / P):
				continue
			var p: Vector3 = (d.centro as Vector3) + fwd * (w.x * P) + lat * (w.y * P)
			p.y = Cuestas.y_en(p)
			jugador.position = visto[q]
			if jugador.call("_puede_estar", p):
				visto[w] = p
				padre[w] = q
				cola.append(w)
	jugador.position = antes
	var camino: Array = []
	while meta != Vector2i.MAX:
		camino.push_front(visto[meta])
		meta = padre.get(meta, Vector2i.MAX)
	return camino


## Anda con las teclas por `camino`. "" si llega al final.
func _andar(d: Dictionary, fwd: Vector3, camino: Array) -> String:
	var desde: Vector3 = camino[0]
	desde.y = Cuestas.y_en(desde)
	_poner(desde, fwd)
	await avanzar(12)
	var fin: Vector3 = camino[camino.size() - 1]
	var t0: float = reloj.t
	var llego := false
	var i := 0
	var quieta := 0
	var mirada: Vector3 = jugador.position
	var t_mira: float = reloj.t
	while reloj.t - t0 < 12.0:
		if Vector2(fin.x - jugador.position.x, fin.z - jugador.position.z).dot(Vector2(fwd.x, fwd.z)) < 0.25:
			llego = true
			break
		while i < camino.size() - 1 and Vector2(camino[i].x - jugador.position.x, camino[i].z - jugador.position.z).length() < 0.35:
			i += 1
		var b := Vector2(camino[i].x - jugador.position.x, camino[i].z - jugador.position.z)
		# atascada en la esquina de una piedra: un toque en cada eje, como haría quien juega (como en `_andando` del padre)
		if reloj.t - t_mira > 0.5:
			quieta = quieta + 1 if mirada.distance_to(jugador.position) < 0.08 else 0
			mirada = jugador.position
			t_mira = reloj.t
		if quieta > 0:
			var lejos: Vector3 = camino[mini(i + 3 * quieta, camino.size() - 1)]
			var c := Vector2(lejos.x - jugador.position.x, lejos.z - jugador.position.z)
			b = Vector2(c.x, 0.0) if quieta % 2 == 1 else Vector2(0.0, c.y)
		_tecla(KEY_W, b.dot(_w) > 0.38 * b.length())
		_tecla(KEY_S, b.dot(_w) < -0.38 * b.length())
		_tecla(KEY_D, b.dot(_d) > 0.38 * b.length())
		_tecla(KEY_A, b.dot(_d) < -0.38 * b.length())
		await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	await avanzar(3)
	if llego:
		return ""
	return "se queda a (%.2f, %.2f) de la puerta" % [jugador.position.x - d.centro.x, jugador.position.z - d.centro.z]

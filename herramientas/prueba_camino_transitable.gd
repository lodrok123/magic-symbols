extends "res://herramientas/base_nivel_andado.gd"
## EL CAMINO SE ANDA DE PRINCIPIO A FIN CON LAS COLISIONES DE VERDAD (17/12/2026, Pablo, tras quedarse encerrado en el corro de la laxe del Bosque 01:
## «para evitar este problema, diseña una prueba al hornear el nivel de que el camino sea transitable de principio al final»).
##
## Por qué hace falta. Lo que ya comprobaba el horneado (el generador, `_bfs` de las pruebas de nivel) va por CASILLAS: dice que se llega, pero no mira los
## modelos ni las franjas anti-colarse con los que choca de verdad la jugadora. En la laxe la rejilla decía «se pasa» y en el juego no se pasaba.
##
## Qué hace, con la escena de verdad y sin ventana:
##   1. Carga el nivel y da por RESUELTOS los puzles: las casillas que cierra una pieza (setos, puertas, cerrojos, barreras, puentes…) se abren, igual que el
##      `_bfs(abierto)` de las pruebas de nivel. Lo que se prueba es el mapa, no los puzles.
##   2. Recorre el suelo por una rejilla fina (PASO u) desde donde aparece la jugadora, dando cada paso con la MISMA pregunta que hace el juego para moverla
##      (`Jugador3D._puede_estar`, con la jugadora en el punto de partida del paso): modelos, formas de los objetos, franjas anti-colarse, escalones y agua.
##   3. FALLA si no se llega así a una salida del nivel, a un claro con nombre (zona) o junto a un cofre. AVISA (no falla) de las casillas sueltas que la
##      rejilla da por pisables y a pie no se pisan (un rincón tapado por un árbol), con dónde están.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_camino_transitable.gd -- Bosque01Prototipo01 [OtroNivel …]
## Lo lanza solo `Lotes.exportar_lote` al escribir un nivel (ver `Lotes.comprobar_camino`). Acaba con «FALLOS: n».

const Cuestas = preload("res://mundo/cuestas_3d.gd")   ## 30/12/2026: la altura de los pies en una rampa, la misma cuenta que el juego
const PASO: float = 0.25                 ## u entre puntos de la rejilla fina (el cuerpo mide 0,5 u: un hueco por el que no cabe tampoco cabe aquí)
const DIRS: Array = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
## Las piezas que CIERRAN un paso hasta que se resuelve su puzle (se queman, se abren, se rompen, se empujan, se tienden). Solo esas se dan por abiertas.
## El resto (decorado, braseros, cofres, contadores, tótems…) se queda como en el juego: es justo lo que encerró a Pablo en la laxe (17/12), y el `_bfs(abierto)`
## de las pruebas de nivel, que abre cualquier `; pieza`, no lo veía. Un tipo nuevo que cierre pasos se añade aquí (si falta, la prueba falla: se nota).
const CIERRAN: PackedStringArray = ["seto", "puerta", "cerrojo", "puente", "puente_tablas", "muro", "pared_hueca", "roca_empujable", "bloque", "barril", "caja",
	"arbol", "raiz", "ramas", "veta", "compuerta", "cuenca", "lava", "basalto", "mecanismo", "vagoneta", "tinaja", "tinaja_fragil", "jarron", "estalagmita",
	"geoda", "viga_baja", "vado", "balsa", "nube_veneno", "baba", "colmena", "columna", "tronco_resina", "cristal_escarcha", "manantial", "alga", "nenufar",
	"pasarela_raices"]      # 30/12/2026: sus tablas se pisan y sus raíces tapan la puerta hasta que arden (objetos/pasarela_raices_3d.gd)


func _escenario() -> void:
	var nombres: Array = []
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("-"):
			nombres.append(a)
	if nombres.is_empty():
		_saltar_prueba("prueba_camino_transitable pide el nivel como argumento (-- <Nivel>): la lanzan Lotes.comprobar_camino y las pruebas de ruta")
		return
	for n in nombres:
		await _comprobar(String(n))


func _comprobar(nombre: String) -> void:
	print("")
	print("##### camino transitable: %s" % nombre)
	if not Niveles.existe(nombre) and not ResourceLoader.exists(Exportador.ruta_escena(nombre)):
		_ok("0 %s existe" % nombre, false)
		return
	Partida.carpeta = CARPETA
	Flags.nuevo()
	Estado.nuevo()
	_antes_de_cargar(nombre)
	# 17/12: si el nivel está HORNEADO (Nivel_<Nombre>.tscn, el editable de Godot), se prueba ese, que es el que abre el juego y el que lleva el
	# ajuste fino a mano; si no, las letras. (`cargar` del armazón usa las letras a propósito; aquí lo que importa es lo que se juega.)
	var horneado: bool = HorneadorNivel.existe_nivel(nombre)
	print("      se prueba: %s" % (HorneadorNivel.ruta(nombre) + " (horneado, el que abre el juego)" if horneado else "las letras de " + Exportador.ruta_mapa(nombre)))
	await cargar(Exportador.ruta_escena(nombre), horneado)
	await _preparar_nivel(nombre)
	if maqueta == null or jugador == null:
		return
	if _m.is_empty():
		_m = _mapa_a_mano(nombre)               # 21/12: un nivel hecho a mano (sin parámetros de generador), p. ej. TransitoPantano
	_ok("0 %s: carga del horneado (modo nivel)" % nombre, not horneado or bool(maqueta.get("_modo_nivel")), str(maqueta.get("_avisos")))
	await avanzar_s(1.0)
	var ms: int = Time.get_ticks_msec()
	var inicio: Vector2i = celda_jugador()
	var generador: Dictionary = _bfs(inicio, true)      # lo que da por alcanzable el generador (cualquier pieza abierta): el objetivo
	var abiertas: Dictionary = _rejilla_abierta(inicio)
	# 01/01/2027: `_bfs(…, true)` solo abre la casilla PROPIA de cada pieza. Lo que una pieza de CIERRAN cierra además con `celdas=` se quedaba fuera del
	# objetivo: en el Bosque 01 el cerrojo_13 cierra también (25,9), el pasillo a la salida a_salida_2, y la prueba decía «el plano no tiene camino» de una
	# salida a la que se llega. Se suma lo que alcanza la rejilla abierta, que sí lee `celdas=`: hay más que andar, no menos.
	for c in abiertas:
		if not generador.has(c):
			generador[c] = abiertas[c]
	var previo: Dictionary = generador                  # por dónde se anda: lo que decide si se pasa es la colisión de verdad, no la rejilla
	# 1 · los puzles, resueltos: solo lo que cierra un paso de puzle (CIERRAN) se libera; el decorado, los braseros, los cofres… siguen como en el juego
	var puertas: Dictionary = {}
	for c in abiertas:
		if not _pisable(c):
			puertas[c] = true
			if Terreno3D.bloqueada(c):
				Terreno3D.liberar_celda(c)
	# Las formas de los objetos se buscan la primera vez que se pregunta por la casilla y se reintentan unos fotogramas después: se piden todas y se espera.
	for c in previo:
		Terreno3D.es_parcial(c, true)
		Terreno3D.es_parcial(c + Vector2i(1, 0), true)
		Terreno3D.es_parcial(c + Vector2i(0, 1), true)
	await avanzar(260)
	# 2 · la rejilla fina, con la pregunta del juego
	var p0: Vector3 = jugador.position
	var guardada: Vector3 = p0
	var vistos: Dictionary = {_k(p0): true}
	var cola: Array = [p0]
	var pisadas: Dictionary = {Terreno3D.celda_de(p0): true}
	var i: int = 0
	while i < cola.size():
		var q: Vector3 = cola[i]
		i += 1
		for d in DIRS:
			var p := Vector3(q.x + (d as Vector2).x * PASO, q.y, q.z + (d as Vector2).y * PASO)
			var k: Vector2i = _k(p)
			if vistos.has(k):
				continue
			var c: Vector2i = Terreno3D.celda_de(p)
			if not previo.has(c):
				vistos[k] = true                    # ni la rejilla llega: no es camino
				continue
			p.y = _altura_pies(p)                      # 30/12/2026: con la cuesta, como el juego; con la altura de la casilla no se subía ninguna rampa
			var vale: bool = puertas.has(c)
			if not vale:
				jugador.position = q
				vale = bool(jugador.call("_puede_estar", p))
			if vale:
				vistos[k] = true
				pisadas[c] = true
				cola.append(p)
	jugador.position = guardada
	print("      %d casillas de camino por la rejilla · %d pisadas a pie · %d puntos andados (%d ms)" % [previo.size(), pisadas.size(), cola.size(), Time.get_ticks_msec() - ms])
	# 3 · a dónde hay que llegar
	var sin_llegar: Array = []
	for o in _m["objetos"]:
		var t: String = String(o["tipo"])
		if t == "salida" or t == "cofre":
			var co: Vector2i = o["c"]
			if generador.has(co) or _junto(generador, co):
				if not (pisadas.has(co) or _junto(pisadas, co)):
					sin_llegar.append("%s %s en %s" % [t, String(o.get("id", "")), str(co)])
			elif t == "salida":                          # 26/12: a una salida hay que llegar SIEMPRE, también si el propio plano la deja aislada
				sin_llegar.append("salida %s en %s (el plano no tiene camino)" % [String(o.get("id", "")), str(co)])
	for z in _m["lineas"]:
		var tz: PackedStringArray = String(z).substr(1).strip_edges().split(" ", false)
		if tz.size() >= 3 and tz[0] == "zona" and String(z).contains("nombre="):
			var r: PackedStringArray = tz[1].split("..")
			var a: PackedStringArray = r[0].split(",")
			var b: PackedStringArray = r[1].split(",")
			var en_rejilla: bool = false
			var a_pie: bool = false
			for y in range(a[1].to_int(), b[1].to_int() + 1):
				for x in range(a[0].to_int(), b[0].to_int() + 1):
					en_rejilla = en_rejilla or generador.has(Vector2i(x, y))
					a_pie = a_pie or pisadas.has(Vector2i(x, y))
			if en_rejilla and not a_pie:
				var nom: String = ""
				for kz in tz:
					if kz.begins_with("nombre="):
						nom = kz.substr(7)
				sin_llegar.append("zona %s" % nom)
	_ok("1 %s: a pie (colisiones de verdad, puzles resueltos) se llega a cada salida, cofre y claro que el generador da por alcanzable" % nombre, sin_llegar.is_empty(), str(sin_llegar))
	if not sin_llegar.is_empty():
		# Dónde se corta: las casillas pisadas a pie que tocan una casilla del generador sin pisar (el borde del atasco), las 12 primeras.
		var borde: Array = []
		for c in pisadas:
			for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
				if generador.has(c + d) and not pisadas.has(c + d) and not puertas.has(c + d) and not borde.has(c):
					borde.append(c)
		borde.sort()
		print("      se corta junto a: %s" % str(borde.slice(0, 12)))
		# 01/01/2027: si es el PLANO el que no llega, lo de arriba sale vacío y no decía dónde. Se enseñan las casillas de suelo (ni pared ni agua) que tocan
		# lo alcanzado y se quedan fuera: ahí está el corte, con su letra y con lo que dice el terreno de ellas.
		var filas: PackedStringArray = _m["filas"]
		var corte: Array = []
		var desde_donde: Dictionary = {}                 # casilla del corte -> la alcanzada que la toca
		for c in generador:
			for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
				var v: Vector2i = (c as Vector2i) + d
				if generador.has(v) or corte.has(v) or v.x < 1 or v.y < 1 or v.x >= int(_m["ancho"]) - 1 or v.y >= int(_m["alto"]) - 1:
					continue
				if filas[v.y][v.x] != "#" and filas[v.y][v.x] != "~":
					corte.append(v)
					desde_donde[v] = c
		corte.sort()
		var dicho: PackedStringArray = []
		var p_antes: Vector3 = jugador.position
		for v in corte:
			# ¿Y a pie? Se pregunta al juego si la jugadora cabe en el centro de esa casilla viniendo de la de al lado: si cabe, lo que corta es la cuenta
			# por casillas (algo la da por ocupada entera) y no una pared de verdad.
			var de: Vector3 = Terreno3D.centro_de(desde_donde[v])
			de.y = _altura_pies(de)
			var a: Vector3 = Terreno3D.centro_de(v)
			a.y = _altura_pies(a)
			jugador.position = de
			var cabe: bool = bool(jugador.call("_puede_estar", a))
			dicho.append("%s letra «%s»%s%s, a pie %s, la ocupa: %s" % [str(v), filas[(v as Vector2i).y][(v as Vector2i).x], ", bloqueada" if Terreno3D.bloqueada(v) else "",
				"" if _pisable(v) else ", no se pisa", "SÍ se entra" if cabe else "tampoco", _quien_ocupa(v)])
		jugador.position = p_antes
		print("      el plano se corta en %d casillas:" % corte.size())
		for texto in dicho:
			print("        " + texto)
	# Casillas sueltas que la rejilla pisa y a pie no: aviso, con dónde (las 12 primeras de cada grupo).
	var sueltas: Array = []
	for c in previo:
		if not puertas.has(c) and not pisadas.has(c):
			sueltas.append(c)
	sueltas.sort()
	if not sueltas.is_empty():
		print("AVISO %s: %d casillas que la rejilla da por pisables no se pisan a pie: %s" % [nombre, sueltas.size(), str(sueltas.slice(0, 24))])
		if OS.get_cmdline_user_args().has("--todas"):
			print("      todas: %s" % str(sueltas))
	_borrar_carpeta()
	maqueta.queue_free()
	maqueta = null
	await avanzar(6)


## Qué sólido toca el centro de la casilla `v`: la misma caja con la que el terreno decide que una casilla cuenta como bloqueada ENTERA
## (`Terreno3D.FuenteNodos.reconstruir`, la mitad central). Da el camino de cada nodo dentro de la maqueta, para ir a buscarlo en el nivel.
func _quien_ocupa(v: Vector2i) -> String:
	var caja := BoxShape3D.new()
	var lado: float = Terreno3D.casilla * Terreno3D.FuenteNodos.FRACCION_CENTRO
	caja.size = Vector3(lado, 4.0, lado)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = caja
	q.collision_mask = Terreno3D.CAPA_SOLIDO
	q.transform = Transform3D(Basis(), Terreno3D.centro_de(v, Terreno3D.FuenteNodos.suelo_de(v) + 2.0))
	var nombres: PackedStringArray = []
	for r in maqueta.get_world_3d().direct_space_state.intersect_shape(q, 4):
		var n: Node = (r as Dictionary).get("collider") as Node
		if n != null:
			nombres.append(str(maqueta.get_path_to(n)) if maqueta.is_ancestor_of(n) else str(n.get_path()))
	return "nada con colisión (bloqueo puesto por código)" if nombres.is_empty() else ", ".join(nombres)


## La altura de los pies en `p`. `-sin-cuestas` en la línea de órdenes vuelve a la cuenta vieja: la prueba de que una rampa sin su cuesta sale en FALLO.
func _altura_pies(p: Vector3) -> float:
	return Terreno3D.y_pies(Terreno3D.celda_de(p)) if OS.get_cmdline_user_args().has("-sin-cuestas") else Cuestas.y_en(p)


## 30/12/2026 · Gancho: lo que la partida trae puesto al llegar a este nivel (flags). Va tras `Flags.nuevo()` y antes de montar, que si no se borraba. Vacío aquí.
func _antes_de_cargar(_nombre: String) -> void:
	pass


## Las casillas que abre una `; pieza` de CIERRAN (partida en `t`): la suya, las de `celdas=` y, en la pasarela, las de `raices=`. Con el lector del puzle
## (30/12/2026: antes solo se leían «x,y» sueltos y un rango `a,b..c,d` se perdía sin decirlo).
func _celdas_que_abre(t: PackedStringArray) -> Array:
	var r: Array = [Vector2i(t[3].to_int(), t[4].to_int())]
	for k in range(5, t.size()):
		if t[k].begins_with("celdas=") or (t[2] == "pasarela_raices" and t[k].begins_with("raices=")):
			var leidas: Array = Puzle3D._lista_celdas(t[k].get_slice("=", 1))
			if bool(leidas[0]):
				r.append_array(leidas[1])
	return r


## Como `_bfs(desde, true)`, pero solo abre las casillas de las piezas de CIERRAN (y las de un puente, y el suelo con letra propia de los puzles: zarzas `z`,
## cauces…). Devuelve casilla → anterior.
func _rejilla_abierta(desde: Vector2i) -> Dictionary:
	var abre: Dictionary = {}
	for linea in _m["lineas"]:
		var t: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int() and CIERRAN.has(t[2]):
			for q in _celdas_que_abre(t):
				abre[q] = true
	var filas: PackedStringArray = _m["filas"]
	var previo: Dictionary = {desde: desde}
	var cola: Array = [desde]
	var k: int = 0
	while k < cola.size():
		var c: Vector2i = cola[k]
		k += 1
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = c + d
			if previo.has(v) or v.x < 1 or v.y < 1 or v.x >= int(_m["ancho"]) - 1 or v.y >= int(_m["alto"]) - 1:
				continue
			var vale: bool = _pisable(v)
			var l: String = filas[v.y][v.x]
			if not vale and l != "#" and l != "~" and (abre.has(v) or not ".,gvRSmT".contains(l)):
				vale = true
			if not vale and abre.has(v):
				vale = true                       # el puente sobre el agua
			if vale:
				previo[v] = c
				cola.append(v)
	return previo


## 21/12 · El mapa de un nivel HECHO A MANO con lo mínimo que usa esta prueba (`filas`, `lineas`, `ancho`, `alto` y los `objetos` salida y cofre con su casilla): la rejilla de
## letras, las líneas «;» y las piezas `salida`/`cofre` (y la línea `; final x y`, que cuenta como una salida). El generador (`Exportador.generar_desde_texto`) solo entiende los mapas que él escribió y da {} con estos.
func _mapa_a_mano(nombre: String) -> Dictionary:
	var filas: PackedStringArray = PackedStringArray()
	var lineas: Array = []
	var objetos: Array = []
	for l in FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre)).split("\n"):
		var linea: String = String(l).strip_edges(false, true)
		if linea.begins_with(";"):
			lineas.append(linea)
			var t: PackedStringArray = linea.substr(1).strip_edges().split(" ", false)
			if t.size() >= 5 and t[0] == "pieza" and (t[2] == "salida" or t[2] == "cofre") and t[3].is_valid_int() and t[4].is_valid_int():
				objetos.append({"tipo": t[2], "id": t[1], "c": Vector2i(t[3].to_int(), t[4].to_int())})
			elif t.size() >= 3 and t[0] == "final" and t[1].is_valid_int() and t[2].is_valid_int():      # `; final x y`: el punto al que hay que llegar (el borde de la ciénaga)
				objetos.append({"tipo": "salida", "id": "final", "c": Vector2i(t[1].to_int(), t[2].to_int())})
		elif linea != "" and lineas.is_empty():
			filas.append(linea)
	return {"filas": filas, "lineas": lineas, "objetos": objetos, "ancho": filas[0].length() if filas.size() > 0 else 0, "alto": filas.size()}


func _k(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / PASO), roundi(p.z / PASO))


func _junto(b: Dictionary, c: Vector2i) -> bool:
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		if b.has(c + d):
			return true
	return false

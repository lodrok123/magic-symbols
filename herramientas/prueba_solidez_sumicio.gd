extends "res://herramientas/prueba_colisiones_mapa.gd"
## SOLIDEZ DE MONTE SUMICIO (21/12/2026). Pablo (17/12): «no hagas colisiones por grid»: cada cosa choca con su modelo.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_solidez_sumicio.gd
##   … -- volcado        solo mide y enseña (cuerpos, bloqueos de antes, muro invisible); no afirma nada
##
## Qué mira. Carga PruebaMonteSumicio con la solidez por colisión real y comprueba:
##   1. BLOQUEOS DE ANTES (`_bloqueadas`, que `monte_sumicio_mundo._activar_solidez_por_nodos` traspasa a la fuente): cada uno que bloquea la casilla entera ha
##      de tener un MOTIVO que no es un objeto (borde del mapa, vacío, agua, pared de terreno, desnivel, muro del interior de una casa). Un objeto (pieza o nodo
##      con `celda`) detrás de un bloqueo de casilla entera, o un bloqueo sin objeto ni motivo, es un FALLO.
##   2. MURO INVISIBLE (la medida de `prueba_colisiones_mapa`, con el suelo bien puesto en Sumicio: el suelo está a 2-3 u y la prueba general medía la franja
##      del cuerpo a la altura del suelo base). Falla por encima de INVISIBLE_MAX_U2.
##   3. Los interiores que no se ven no chocan fuera: ningún cuerpo sólido visible-o-no de un interior toca el pueblo.
##   4. A pie, desde donde aparece la jugadora: no se llega al borde del mapa ni a nada fuera del pueblo, y se llega a lo de siempre (salidas, cofres, Marimanta…).

const RUTA: String = "res://escenas/PruebaMonteSumicio.tscn"
const INVISIBLE_MAX_U2: float = 5.0        ## área de muro invisible que se tolera en el pueblo (picos del casco convexo, redondeo de la rejilla)
const SIN_MODELO_MAX_U2: float = 5.0       ## y de planta de cascos de choque sin modelo debajo (a 0,1 u a la redonda)

var _mundo: Node3D = null
var _inv_puntos: int = 0
var _inv_puntos_interior: int = 0
var _inv_grupos: Dictionary = {}
var _exceso_pueblo: float = 0.0


func _escenario() -> void:
	var volcado: bool = OS.get_cmdline_user_args().has("volcado")
	var t0: int = Time.get_ticks_msec()
	await cargar(RUTA, true)
	var n_esp: int = 0
	while n_esp < 240 and not (Terreno3D.fuente is Terreno3D.FuenteNodos):
		await process_frame
		n_esp += 1
	print("      montaje + solidez por nodos: %d ms de pared (%d fotogramas de espera)" % [Time.get_ticks_msec() - t0, n_esp])
	_mundo = maqueta as Node3D
	_ok("la solidez es por colisión real", Terreno3D.fuente is Terreno3D.FuenteNodos)
	if not (Terreno3D.fuente is Terreno3D.FuenteNodos):
		return
	await avanzar(10)
	if OS.get_cmdline_user_args().has("fantasmas"):
		_diagnosticar_fantasmas()
		return
	var res: Dictionary = _clasificar()
	_imprimir(res)
	_planta_lotes()
	_planta_mallas(maqueta)
	_inventario_cuerpos()
	_muestrear("MonteSumicio")
	print("      MURO INVISIBLE en el pueblo (las salas ocultas no cuentan): %d puntos = %.1f u²" % [_inv_puntos, _inv_puntos * PASO * PASO])
	_medir_interiores_a_la_vista()
	if volcado:
		return
	_afirmar(res)
	_cuerpos_de_interior_fuera()
	await _prueba_a_pie()
	_prueba_interiores()


## Diagnóstico (argumento `fantasmas`): sigue casos concretos del CSV de `prueba_fantasmas_hechizos` (mismo mapa): por cada causa, los primeros CASOS lanzados desde el pueblo,
## con lo que sabe la solidez de la casilla donde murió el hechizo y los cuerpos que hay en su caja (nombre, altura, ruta).
const CASOS_POR_CAUSA: int = 10

func _diagnosticar_fantasmas() -> void:
	var ruta: String = "user://fantasmas_hechizos/PruebaMonteSumicio.csv"
	var fa: FileAccess = FileAccess.open(ruta, FileAccess.READ)
	if fa == null:
		print("      sin CSV de fantasmas en %s" % ruta)
		return
	fa.get_line()
	var por_causa: Dictionary = {}
	while not fa.eof_reached():
		var f: PackedStringArray = fa.get_line().split(";")
		if f.size() < 11 or int(f[3]) >= 50:
			continue
		var causa: String = f[1].replace(" (rebote)", "")
		var cx: int = int(f[7])
		var cy: int = int(f[8])
		var zona: String = "borde/vacío" if (cx >= 24 or cy <= 0 or cy >= 58) else "pueblo"
		var clave: String = "%s · %s" % [causa, zona]
		if not por_causa.has(clave):
			por_causa[clave] = []
		if (por_causa[clave] as Array).size() < CASOS_POR_CAUSA:
			(por_causa[clave] as Array).append(f)
	_clasificar_fantasmas_por_casilla_destino(ruta)
	var fn := Terreno3D.fuente as Terreno3D.FuenteNodos
	var espacio: PhysicsDirectSpaceState3D = _mundo.get_world_3d().direct_space_state
	var caja := BoxShape3D.new()
	caja.size = Vector3(Terreno3D.casilla * 0.9, 8.0, Terreno3D.casilla * 0.9)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = caja
	q.collision_mask = Terreno3D.CAPA_SOLIDO
	for clave in por_causa:
		print("  == %s" % clave)
		if String(clave).ends_with("borde/vacío"):
			continue
		for f2 in (por_causa[clave] as Array):
			var c := Vector2i(int(f2[7]), int(f2[8]))
			var desde := Vector2i(int(f2[2]), int(f2[3]))
			q.transform = Transform3D(Basis(), Terreno3D.centro_de(c, Terreno3D.y_pies(c) + 3.0))
			var nombres: PackedStringArray = []
			for h in espacio.intersect_shape(q, 8):
				var co := h["collider"] as CollisionObject3D
				var ry: Vector2 = _rango_y(co)
				nombres.append("%s y%.1f..%.1f" % [str(co.get_path()).trim_prefix("/root/PruebaMonteSumicio/"), ry.x, ry.y])
			print("   (%d,%d)→ %s «%s» desde %s: y_pies %.2f (origen %.2f) alt %d · bloq %s extras %s cubiertas %s celdas %s formas %d parcial %s · cuerpos %s" % [desde.x, desde.y, str(c),
				Terreno3D.letra_de(c), str(desde), Terreno3D.y_pies(c), Terreno3D.y_pies(desde), Terreno3D.altura_en(c), str(Terreno3D.bloqueada(c)), str(fn.extras.has(c)),
				str(fn.cubiertas.has(c)), str(fn.celdas.has(c)), fn._formas_de(c).size(), str(fn.es_parcial(c, true)), ", ".join(nombres)])


## Cada fantasma del CSV acaba en la casilla `cx,cy` y lo que lo para es la SIGUIENTE en su rumbo. Se cuenta, por lo que es esa casilla, cuántos son vacío, borde, terreno alto (un
## escalón o acantilado del relieve: `altura_en ≥ 1`, sin modelo en la lista de piezas porque es el propio terreno), un cuerpo o nada de eso («otro»).
func _clasificar_fantasmas_por_casilla_destino(ruta: String) -> void:
	var fa: FileAccess = FileAccess.open(ruta, FileAccess.READ)
	fa.get_line()
	var cuentas: Dictionary = {}
	var otros: Array = []
	var cas: float = Terreno3D.casilla
	while not fa.eof_reached():
		var f: PackedStringArray = fa.get_line().split(";")
		if f.size() < 11:
			continue
		var desde_sala: bool = int(f[3]) >= 50
		var dir := Vector3(cos(deg_to_rad(float(f[4]) + 4.0)), 0.0, sin(deg_to_rad(float(f[4]) + 4.0)))
		var p := Vector3(float(f[5]), 0.0, float(f[6]))
		var c: Vector2i = Terreno3D.celda_de(p)
		var s: float = 0.0
		while Terreno3D.celda_de(p + dir * s) == c and s < cas:
			s += 0.05
		var cn: Vector2i = Terreno3D.celda_de(p + dir * (s + 0.01))
		var tipo: String
		if not Terreno3D.en_mapa(cn):
			tipo = "fuera del mapa"
		elif Terreno3D.es_vacio(cn):
			tipo = "vacío pintado"
		elif Terreno3D.bloqueada(cn):
			tipo = "cuerpo o bloqueo"
		elif Terreno3D.altura_en(cn) >= 1:
			tipo = "terreno alto (altura_en ≥ 1)"
		else:
			tipo = "otro"
			if otros.size() < 12 and not desde_sala:
				otros.append("%s (%s→%s «%s») desde (%s,%s) motivo %s" % [str(cn), str(c), str(cn), Terreno3D.letra_de(cn), f[2], f[3], f[1]])
		var clave: String = "%s · %s" % ["desde una sala oculta" if desde_sala else "desde el pueblo", tipo]
		cuentas[clave] = int(cuentas.get(clave, 0)) + 1
	for k in cuentas:
		print("   FANTASMAS %s: %d" % [k, cuentas[k]])
	for o in otros:
		print("   OTRO: %s" % o)


## Solo informa (dentro de los interiores todo sigue como estaba): el muro invisible de las salas con su modelo a la vista, no oculto como en el juego fuera de la visita.
func _medir_interiores_a_la_vista() -> void:
	var ints: Array = _interiores()
	for sala in ints:
		sala.show()
	_vis.clear()
	_macizo.clear()
	_inst.clear()
	_planta_lotes()
	_planta_mallas(maqueta)
	var pueblo: int = _inv_puntos
	_inv_puntos = 0
	_inv_puntos_interior = 0
	_muestrear("MonteSumicio_interiores")
	print("      MURO INVISIBLE dentro de las salas (con su modelo a la vista): %.1f u² · en el pueblo con ellas a la vista: %.1f u²" % [_inv_puntos_interior * PASO * PASO,
		_inv_puntos * PASO * PASO])
	_inv_puntos = pueblo
	for sala in ints:
		sala.hide()


## Cuenta los puntos en vez de fallar (la exigencia es el área total, `INVISIBLE_MAX_U2`).
func _volcar(nivel: String, tipo: String, grupos: Dictionary, texto_sobra: String) -> void:
	if tipo != "MURO INVISIBLE":
		return
	var claves: Array = grupos.keys()
	claves.sort_custom(func(a, b): return int(grupos[a]["n"]) > int(grupos[b]["n"]))
	var ints: Array = _interiores()
	for k in claves:
		# Los puntos de las salas de los interiores (ocultas: sus modelos no cuentan como «se ve») van aparte: dentro mandan sus muros.
		for c in (grupos[k]["celdas"] as Dictionary):
			var n_c: int = int((grupos[k]["celdas"] as Dictionary)[c])
			var dentro: bool = false
			for i in ints:
				dentro = dentro or i.contiene(c)
			if dentro:
				_inv_puntos_interior += n_c
			else:
				_inv_puntos += n_c
	for i in range(mini(GRUPOS_MAX, claves.size())):
		var g: Dictionary = grupos[claves[i]]
		var celdas: Array = (g["celdas"] as Dictionary).keys()
		celdas.sort_custom(func(a, b): return int(g["celdas"][a]) > int(g["celdas"][b]))
		var donde: String = ""
		for j in range(mini(6, celdas.size())):
			donde += "(%d,%d) " % [(celdas[j] as Vector2i).x, (celdas[j] as Vector2i).y]
		print("      invisible: %s · %d puntos (%.2f u²) · sobra hasta %.2f · %s" % [claves[i], int(g["n"]), int(g["n"]) * PASO * PASO, float(g["sobra"]), donde])
	_inv_grupos = grupos


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	if nombre.contains("se choca donde hay modelo"):
		return                                     # lo dice la prueba general; aquí manda INVISIBLE_MAX_U2
	super._ok(nombre, bien, info)


# ---------------------------------------------------------------------------------------------------------------------
#  Quién puso cada bloqueo
# ---------------------------------------------------------------------------------------------------------------------

func _interiores() -> Array:
	var res: Array = []
	var raiz := _mundo.get_node_or_null("Interiores")
	if raiz != null:
		for h in raiz.get_children():
			if h.has_method("contiene"):
				res.append(h)
	return res


## Casillas de piezas del nivel que dijeron «bloqueo yo» (`bloquea_casilla`) y las de los objetos del mundo con `celda`.
func _casillas_objeto() -> Dictionary:
	var res: Dictionary = {}
	for n in _mundo.find_children("*", "Node3D", true, false):
		if n.has_meta("bloquea_casilla"):
			res[Terreno3D.celda_de((n as Node3D).global_position)] = String(n.name)
		var ce: Variant = n.get("celda")
		if ce is Vector2i:
			res[ce] = String(n.name)
	return res


func _desnivel(c: Vector2i) -> bool:
	var h: int = Terreno3D.altura_en(c)
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var v: Vector2i = c + d
		if Terreno3D.en_mapa(v) and not Terreno3D.es_vacio(v) and absi(Terreno3D.altura_en(v) - h) >= 1:
			return true
	return false


## {categoria: [casillas]} de los bloqueos de antes. «con_forma»: los que chocan con su objeto; el resto, de casilla entera, por su motivo.
func _clasificar() -> Dictionary:
	var f := Terreno3D.fuente as Terreno3D.FuenteNodos
	var antes: Dictionary = _mundo.get("_bloqueadas")
	var lado: int = int(_mundo.get("_lado"))
	var ints: Array = _interiores()
	var objetos: Dictionary = _casillas_objeto()
	var res: Dictionary = {"con_forma": [], "borde": [], "vacio": [], "agua": [], "pared": [], "desnivel": [], "interior": [], "con_objeto": [], "sin_motivo": [],
		"total": antes.size()}
	for c in antes:
		var ce: Vector2i = c
		var forma: bool = not f.extras.has(ce) or not f._formas_de(ce).is_empty()
		if forma:
			(res["con_forma"] as Array).append(ce)
			continue
		var cat: String = "sin_motivo"
		var en_int: bool = false
		for i in ints:
			if i.contiene(ce):
				en_int = true
		var l: String = Terreno3D.letra_de(ce)
		if en_int:
			cat = "interior"
		elif ce.x <= 0 or ce.y <= 0 or ce.x >= lado - 1 or ce.y >= lado - 1:
			cat = "borde"
		elif l.strip_edges().is_empty() or Terreno3D.es_vacio(ce):
			cat = "vacio"
		elif l == "~" or Terreno3D.es_agua(ce):
			cat = "agua"
		elif l == "#":
			cat = "pared"
		elif objetos.has(ce):
			cat = "con_objeto"
		elif _desnivel(ce):
			cat = "desnivel"
		(res[cat] as Array).append(ce)
	return res


func _imprimir(res: Dictionary) -> void:
	print("")
	print("      BLOQUEOS DE ANTES: %d · con la forma de su objeto: %d" % [int(res["total"]), (res["con_forma"] as Array).size()])
	for k in ["borde", "vacio", "agua", "pared", "desnivel", "interior", "con_objeto", "sin_motivo"]:
		var lista: Array = res[k]
		var muestra: String = ""
		for i in range(mini(8, lista.size())):
			muestra += "(%d,%d) " % [(lista[i] as Vector2i).x, (lista[i] as Vector2i).y]
		print("        %-12s %5d  %s" % [k, lista.size(), muestra])


## Todos los cuerpos de la capa de lo sólido agrupados por quién los cuelga (el nodo más cercano con nombre propio), con su planta y si se ven.
func _inventario_cuerpos() -> void:
	var grupos: Dictionary = {}
	for n in _mundo.find_children("*", "CollisionObject3D", true, false):
		var co: CollisionObject3D = n as CollisionObject3D
		if (co.collision_layer & Terreno3D.CAPA_SOLIDO) == 0:
			continue
		var raiz: Node = co.get_parent()
		var clave: String = String(co.name)
		if raiz != null:
			clave = "%s/%s" % [String(raiz.get_parent().name) if raiz.get_parent() != null else "", String(raiz.name)]
		clave = _sin_numeros(clave)
		var area: float = 0.0
		var exceso: float = 0.0
		var n_formas: int = 0
		for hull in _poligonos_de(co):
			var a2: float = 0.0
			for i in range((hull as PackedVector2Array).size() - 1):
				a2 += hull[i].x * hull[i + 1].y - hull[i + 1].x * hull[i].y
			area += absf(a2) * 0.5
			exceso += _sin_modelo(hull)
			n_formas += 1
		if not grupos.has(clave):
			grupos[clave] = {"n": 0, "formas": 0, "area": 0.0, "exceso": 0.0, "visible": 0, "ej": ""}
		var g: Dictionary = grupos[clave]
		g["n"] = int(g["n"]) + 1
		g["formas"] = int(g["formas"]) + n_formas
		g["area"] = float(g["area"]) + area
		g["exceso"] = float(g["exceso"]) + exceso
		if co.is_visible_in_tree():
			g["visible"] = int(g["visible"]) + 1
		if String(g["ej"]) == "":
			var c: Vector2i = Terreno3D.celda_de(co.global_position)
			g["ej"] = "(%d,%d) %s" % [c.x, c.y, str(co.get_path()).right(70)]
	var claves: Array = grupos.keys()
	claves.sort_custom(func(a, b): return float(grupos[a]["exceso"]) > float(grupos[b]["exceso"]))
	print("")
	print("      CUERPOS SÓLIDOS por grupo: cuerpos · formas · planta de cascos (u²) · de ella, sin modelo debajo (u²) · visibles")
	_exceso_pueblo = 0.0
	for k in claves:
		var g: Dictionary = grupos[k]
		if int(g["visible"]) > 0:
			_exceso_pueblo += float(g["exceso"])
		print("        %-42s %4d %5d %8.1f %8.1f %4d  %s" % [String(k).left(42), int(g["n"]), int(g["formas"]), float(g["area"]), float(g["exceso"]), int(g["visible"]), g["ej"]])
	print("      CASCOS SIN MODELO DEBAJO en el pueblo (cuerpos visibles): %.1f u²" % _exceso_pueblo)


## Los cascos en planta (polígonos convexos cerrados, mundo) de las formas de un cuerpo sólido.
func _poligonos_de(co: CollisionObject3D) -> Array:
	var res: Array = []
	for cs in co.find_children("*", "CollisionShape3D", false, false):
		var s: CollisionShape3D = cs as CollisionShape3D
		var pts := PackedVector2Array()
		if s.shape is ConvexPolygonShape3D:
			for v in (s.shape as ConvexPolygonShape3D).points:
				var w: Vector3 = s.global_transform * v
				pts.append(Vector2(w.x, w.z))
		elif s.shape is BoxShape3D:
			var sz: Vector3 = (s.shape as BoxShape3D).size * 0.5
			for sx in [-1.0, 1.0]:
				for sz2 in [-1.0, 1.0]:
					var w2: Vector3 = s.global_transform * Vector3(sx * sz.x, 0, sz2 * sz.z)
					pts.append(Vector2(w2.x, w2.z))
		elif s.shape is CylinderShape3D:
			var r: float = (s.shape as CylinderShape3D).radius
			for k in range(12):
				var a: float = TAU * k / 12.0
				var w3: Vector3 = s.global_transform * Vector3(cos(a) * r, 0, sin(a) * r)
				pts.append(Vector2(w3.x, w3.z))
		if pts.size() >= 3:
			var hull: PackedVector2Array = Geometry2D.convex_hull(pts)
			if hull.size() >= 4:
				res.append(hull)
	return res


## Altura (mínima, máxima) en el mundo de todo lo que cubren las formas de un cuerpo.
func _rango_y(co: CollisionObject3D) -> Vector2:
	var lo: float = INF
	var hi: float = -INF
	for cs in co.find_children("*", "CollisionShape3D", false, false):
		var s: CollisionShape3D = cs as CollisionShape3D
		var pts: Array = []
		if s.shape is ConvexPolygonShape3D:
			pts = Array((s.shape as ConvexPolygonShape3D).points)
		elif s.shape is BoxShape3D:
			var h: Vector3 = (s.shape as BoxShape3D).size * 0.5
			pts = [Vector3(0, -h.y, 0), Vector3(0, h.y, 0)]
		elif s.shape is CylinderShape3D:
			var hh: float = (s.shape as CylinderShape3D).height * 0.5
			pts = [Vector3(0, -hh, 0), Vector3(0, hh, 0)]
		for v in pts:
			var w: Vector3 = s.global_transform * (v as Vector3)
			lo = minf(lo, w.y)
			hi = maxf(hi, w.y)
	return Vector2(lo, hi)


## Área (u²) de un casco en planta que no tiene ningún modelo visible a la altura del cuerpo en 0,1 u a la redonda (la `_vis` de la prueba general).
func _sin_modelo(hull: PackedVector2Array) -> float:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in hull:
		lo = lo.min(q)
		hi = hi.max(q)
	var res: float = 0.0
	var paso: float = CELDA
	var y: float = lo.y + paso * 0.5
	while y < hi.y:
		var x: float = lo.x + paso * 0.5
		while x < hi.x:
			if Geometry2D.is_point_in_polygon(Vector2(x, y), hull):
				var k0: Vector2i = _fina(Vector3(x, 0.0, y))
				var hay: bool = false
				for dz in range(-1, 2):
					for dx in range(-1, 2):
						if _vis.has(k0 + Vector2i(dx, dz)):
							hay = true
				if not hay:
					res += paso * paso
			x += paso
		y += paso
	return res


func _sin_numeros(s: String) -> String:
	var r: String = ""
	var en_num: bool = false
	for i in range(s.length()):
		var ch: String = s[i]
		if ch.is_valid_int() or ch == "@":
			if not en_num:
				r += "#"
			en_num = true
		else:
			en_num = false
			r += ch
	return r


func _afirmar(res: Dictionary) -> void:
	for k in ["con_objeto", "sin_motivo"]:
		_ok("ningún bloqueo de casilla entera «%s»" % k, (res[k] as Array).is_empty(), "%d" % (res[k] as Array).size())
	var u2: float = _inv_puntos * PASO * PASO
	_ok("muro invisible en el pueblo ≤ %.0f u²" % INVISIBLE_MAX_U2, u2 <= INVISIBLE_MAX_U2, "%.1f u²" % u2)
	_ok("cascos de choque sin modelo debajo en el pueblo ≤ %.0f u²" % SIN_MODELO_MAX_U2, _exceso_pueblo <= SIN_MODELO_MAX_U2, "%.1f u²" % _exceso_pueblo)


# ---------------------------------------------------------------------------------------------------------------------
#  A pie
# ---------------------------------------------------------------------------------------------------------------------

const PASO_PIE: float = 0.25                 ## u entre puntos de la rejilla fina (el cuerpo mide 0,5: lo que no cabe aquí tampoco cabe andando)
const ALCANCE_META_U: float = 1.8            ## a cuánto de un sitio ha de llegar a pie la jugadora para «llegar»
const MARGEN_DENTRO_U: float = 0.2           ## «bien dentro» de un cuerpo: a más de esto de su borde
const ALTO_CUERPO_U: float = 1.6             ## alto de la jugadora: un cuerpo que empieza más arriba que esto sobre sus pies no le estorba
const ALTO_PASO_U: float = 0.3               ## lo que no sube más que esto sobre los pies no es un obstáculo (se pisa por encima: el remate de una peña, un banco bajo)
const TOPE_PUNTOS: int = 600000            ## una rejilla que pasa de esto no tiene fin: algo la deja salir del mapa
const MIN_CASILLAS_SALA: int = 8             ## casillas que se han de pisar dentro de una sala para decir que se anda
const DIRS: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## Los cuerpos que no se pueden atravesar andando (casas, obrador, torre, empalizada, peñas del cerro, cercas de los corrales, atrezo y vegetación con choque).
const SOLIDOS_DEL_PUEBLO: PackedStringArray = ["/Pallozas/", "/Piezas/TorreVerde", "/Piezas/Obrador", "EmpalizadaCircular", "/Escalinata/", "/Corrales/", "/AtrezoSH/",
	"/Vegetacion/", "/Arboles/"]


func _meta_llega(vistos: Dictionary, inicio: Vector3, p: Vector3) -> bool:
	var r: int = int(ceil(ALCANCE_META_U / PASO_PIE))
	var i0: int = roundi((p.x - inicio.x) / PASO_PIE)
	var j0: int = roundi((p.z - inicio.z) / PASO_PIE)
	for dj in range(-r, r + 1):
		for di in range(-r, r + 1):
			if Vector2(di, dj).length() * PASO_PIE <= ALCANCE_META_U and vistos.has(Vector2i(i0 + di, j0 + dj)):
				return true
	return false


## Todos los puntos de la rejilla (clave = pasos desde `inicio`) a los que se llega andando desde `inicio`, con la pregunta que hace el juego para mover a la jugadora
## (`Jugador3D._puede_estar`, con ella en el punto de partida de cada paso). La jugadora vuelve a su sitio al acabar.
func _inundar(inicio: Vector3) -> Dictionary:
	var guardada: Vector3 = jugador.position
	var vistos: Dictionary = {Vector2i.ZERO: true}
	var cola: Array = [Vector2i.ZERO]
	var i: int = 0
	while i < cola.size() and cola.size() < TOPE_PUNTOS:
		var k: Vector2i = cola[i]
		i += 1
		var q := Vector3(inicio.x + k.x * PASO_PIE, inicio.y, inicio.z + k.y * PASO_PIE)
		var cq: Vector2i = Terreno3D.celda_de(q)
		q.y = Terreno3D.y_superficie(q) if Terreno3D.en_mapa(cq) else inicio.y
		for d in DIRS:
			var kk: Vector2i = k + (d as Vector2i)
			if vistos.has(kk):
				continue
			var p := Vector3(inicio.x + kk.x * PASO_PIE, q.y, inicio.z + kk.y * PASO_PIE)
			var c: Vector2i = Terreno3D.celda_de(p)
			if Terreno3D.en_mapa(c):
				p.y = Terreno3D.y_superficie(p)
			jugador.position = q
			if bool(jugador.call("_puede_estar", p)):
				vistos[kk] = true
				cola.append(kk)
	jugador.position = guardada
	return vistos


## Dentro de cada interior (ocultos hasta entrar), con la jugadora puesta en su entrada: se anda por la sala, se llega a su puerta y no se sale de ella.
func _prueba_interiores() -> void:
	for sala in _interiores():
		var nombre: String = String(sala.name)
		var ent: Vector2i = sala.centro + sala.entrada
		var inicio: Vector3 = Terreno3D.centro_de(ent, Terreno3D.y_pies(ent))
		var vistos: Dictionary = _inundar(inicio)
		var celdas: Dictionary = {}
		var fuera: Array = []
		for k in vistos:
			var c: Vector2i = Terreno3D.celda_de(Vector3(inicio.x + (k as Vector2i).x * PASO_PIE, 0.0, inicio.z + (k as Vector2i).y * PASO_PIE))
			celdas[c] = true
			if not sala.contiene(c) and not fuera.has(c):
				fuera.append(c)
		var cruces: int = 0
		for k2 in vistos:
			var pk := Vector3(inicio.x + (k2 as Vector2i).x * PASO_PIE, 0.0, inicio.z + (k2 as Vector2i).y * PASO_PIE)
			if sala.contiene(Terreno3D.celda_de(pk)):
				continue
			for d2 in DIRS:
				var k3: Vector2i = (k2 as Vector2i) + (d2 as Vector2i)
				var pd := Vector3(inicio.x + k3.x * PASO_PIE, 0.0, inicio.z + k3.y * PASO_PIE)
				if vistos.has(k3) and sala.contiene(Terreno3D.celda_de(pd)) and cruces < 4:
					cruces += 1
					print("      CRUCE %s: de dentro (%.2f, %.2f) casilla %s a fuera (%.2f, %.2f) casilla %s · centro de la sala %s" % [nombre, pd.x, pd.z, str(Terreno3D.celda_de(pd)), pk.x, pk.z,
						str(Terreno3D.celda_de(pk)), str(sala.centro)])
		var puerta: Vector2i = sala.centro + sala.salida
		var llega: bool = _meta_llega(vistos, inicio, Terreno3D.centro_de(puerta, 0.0))
		_ok("interior %s: dentro se anda (%d casillas) y se llega a su puerta" % [nombre, celdas.size()], celdas.size() >= MIN_CASILLAS_SALA and llega, "casillas %d · puerta %s" % [celdas.size(), str(llega)])
		_ok("interior %s: desde dentro no se pisa nada fuera de su sala" % nombre, fuera.is_empty(), "%d casillas fuera: %s" % [fuera.size(), str(fuera.slice(0, 6))])


## DESNIVELES: donde una casilla pisada limita con otra libre que no se pisa porque queda más de medio escalón por encima o por debajo, el límite va en la línea del
## escalón que se ve (el borde de la casilla), no antes: la jugadora llega a un cuerpo (RADIO_CUERPO) del borde. Mide, para cada par de casillas así, lo más cerca del borde
## que se llega y lo compara con RADIO_CUERPO + una casilla de la rejilla.
func _limites_de_desniveles(vistos: Dictionary, inicio: Vector3) -> void:
	var cas: float = Terreno3D.casilla
	var por_celda: Dictionary = {}                 # casilla -> [x mínima, x máxima, z mínima, z máxima] de los puntos pisados en ella
	for k in vistos:
		var x: float = inicio.x + (k as Vector2i).x * PASO_PIE
		var z: float = inicio.z + (k as Vector2i).y * PASO_PIE
		var c: Vector2i = Terreno3D.celda_de(Vector3(x, 0.0, z))
		if not por_celda.has(c):
			por_celda[c] = [x, x, z, z]
		else:
			var e: Array = por_celda[c]
			e[0] = minf(float(e[0]), x)
			e[1] = maxf(float(e[1]), x)
			e[2] = minf(float(e[2]), z)
			e[3] = maxf(float(e[3]), z)
	var pares: int = 0
	var lejos: Array = []
	var peor: float = 0.0
	for c in por_celda:
		var e2: Array = por_celda[c]
		for d in DIRS:
			var b: Vector2i = (c as Vector2i) + (d as Vector2i)
			if por_celda.has(b) or not Terreno3D.en_mapa(b) or Terreno3D.es_vacio(b) or Terreno3D.bloqueada(b) or Terreno3D.es_agua(b):
				continue
			if absf(Terreno3D.y_pies(b) - Terreno3D.y_pies(c)) < 0.5:
				continue
			var hueco: float
			if d.x > 0:
				hueco = (float((c as Vector2i).x + 1) * cas) - float(e2[1])
			elif d.x < 0:
				hueco = float(e2[0]) - float((c as Vector2i).x) * cas
			elif d.y > 0:
				hueco = (float((c as Vector2i).y + 1) * cas) - float(e2[3])
			else:
				hueco = float(e2[2]) - float((c as Vector2i).y) * cas
			pares += 1
			peor = maxf(peor, hueco)
			if hueco > Terreno3D.FuenteSolidez.RADIO_CUERPO + PASO_PIE + 0.01:
				lejos.append("%s→%s %.2f · para: %s" % [str(c), str(b), hueco, _que_para(c, d, vistos, inicio)])
	print("      DESNIVELES que no se suben: %d pares de casillas, hueco máximo entre lo pisado y el borde de la casilla %.2f u (cuerpo %.2f + rejilla %.2f)" % [pares, peor,
		Terreno3D.FuenteSolidez.RADIO_CUERPO, PASO_PIE])
	_ok("los desniveles bloquean en el borde de su casilla (el escalón que se ve): hueco ≤ %.2f u en %d pares" % [Terreno3D.FuenteSolidez.RADIO_CUERPO + PASO_PIE, pares], lejos.is_empty(),
		str(lejos.slice(0, 8)))


## Para el detalle de un desnivel que falla: qué no deja dar el paso siguiente desde los puntos pisados de `c` más pegados a su borde hacia `d`.
func _que_para(c: Vector2i, d: Vector2i, vistos: Dictionary, inicio: Vector3) -> String:
	var orilla: Array = []
	var mejor: float = -INF
	for k in vistos:
		var q := Vector3(inicio.x + (k as Vector2i).x * PASO_PIE, 0.0, inicio.z + (k as Vector2i).y * PASO_PIE)
		if Terreno3D.celda_de(q) != c:
			continue
		var avance: float = q.x * d.x + q.z * d.y
		if avance > mejor + 0.01:
			mejor = avance
			orilla = [q]
		elif avance > mejor - 0.01:
			orilla.append(q)
	var causas: Dictionary = {}
	var guardada: Vector3 = jugador.position
	for q0 in orilla:
		var q2: Vector3 = q0
		q2.y = Terreno3D.y_superficie(q2)
		var p: Vector3 = q2 + Vector3(d.x, 0.0, d.y) * PASO_PIE
		p.y = Terreno3D.y_superficie(p)
		jugador.position = q2
		causas[_por_que_no(p)] = true
	jugador.position = guardada
	return " / ".join(PackedStringArray(causas.keys()))


## Por qué la jugadora (donde está) no puede ponerse en `p`, en el orden en que lo mira `Jugador3D._puede_estar`.
func _por_que_no(p: Vector3) -> String:
	var cp: Vector2i = Terreno3D.celda_de(p)
	if Terreno3D.es_parcial(cp, true) and Terreno3D.choca_huella(cp, p):
		return "choca en %s con %s" % [str(cp), _quien(cp, p)]
	if not bool(jugador.call("_puede_estar_centro", p)):
		return "el centro no entra en %s «%s» (altura %d, bloqueada %s)" % [str(cp), Terreno3D.letra_de(cp), Terreno3D.altura_en(cp), str(Terreno3D.bloqueada(cp))]
	for off in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var lado: Vector3 = p + (off as Vector3) * Terreno3D.FuenteSolidez.RADIO_CUERPO
		var cl: Vector2i = Terreno3D.celda_de(lado)
		if cl != Terreno3D.celda_de(jugador.position) and bool(jugador.call("_es_pared", lado, p)):
			return "el costado del cuerpo da en la pared de %s «%s» (altura %d, bloqueada %s)" % [str(cl), Terreno3D.letra_de(cl), Terreno3D.altura_en(cl), str(Terreno3D.bloqueada(cl))]
	return "nada (se puede dar el paso)" if bool(jugador.call("_puede_estar", p)) else "sin causa identificada"


## Los cuerpos físicos y las formas de objeto con los que se choca en `p`, casilla `c`.
func _quien(c: Vector2i, p: Vector3) -> String:
	var fn := Terreno3D.fuente as Terreno3D.FuenteNodos
	var nombres: Dictionary = {}
	var bola := SphereShape3D.new()
	bola.radius = Terreno3D.FuenteSolidez.RADIO_CUERPO
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	q.collision_mask = Terreno3D.CAPA_SOLIDO
	q.transform = Transform3D(Basis(), Vector3(p.x, Terreno3D.FuenteNodos.suelo_de(c) + 0.6, p.z))
	for h in _mundo.get_world_3d().direct_space_state.intersect_shape(q, 8):
		var co := h["collider"] as CollisionObject3D
		nombres["cuerpo %s (visible %s)" % [str(co.get_path()).trim_prefix("/root/PruebaMonteSumicio/"), str(co.is_visible_in_tree())]] = true
	for f in fn._formas_de(c):
		var n: Node3D = (f["ref"] as WeakRef).get_ref() as Node3D
		if n != null and fn._toca_poligono(Vector2(p.x, p.z), f["poli"]):
			nombres["forma de %s (visible %s)" % [str(n.get_path()).trim_prefix("/root/PruebaMonteSumicio/"), str(n.is_visible_in_tree())]] = true
	return ", ".join(PackedStringArray(nombres.keys())) if not nombres.is_empty() else "ninguna forma: casilla entera (letra «%s», extras %s)" % [Terreno3D.letra_de(c), str(fn.extras.has(c))]


## Los cuerpos de las salas de interior (ocultas) no tocan el pueblo: ninguno tiene su planta fuera de la sala que lo lleva (con una casilla de margen).
func _cuerpos_de_interior_fuera() -> void:
	var fuera: Dictionary = {}
	var raiz := _mundo.get_node("Interiores")
	for sala in _interiores():
		var area := Rect2i(sala.centro - Vector2i(4, 4), Vector2i(9, 9))
		for n in sala.find_children("*", "CollisionObject3D", true, false):
			var co: CollisionObject3D = n as CollisionObject3D
			if (co.collision_layer & Terreno3D.CAPA_SOLIDO) == 0:
				continue
			for hull in _poligonos_de(co):
				for v in (hull as PackedVector2Array):
					if not area.has_point(Terreno3D.celda_de(Vector3(v.x, 0.0, v.y))):
						fuera[String(sala.name)] = int(fuera.get(String(sala.name), 0)) + 1
	_ok("los cuerpos de los interiores ocultos no llegan al pueblo (%d salas bajo %s)" % [_interiores().size(), raiz.name], fuera.is_empty(), str(fuera))


## Desde donde aparece la jugadora, con la cancela abierta (puzles resueltos), recorre el suelo con la pregunta del juego (`Jugador3D._puede_estar`).
func _prueba_a_pie() -> void:
	var maq := _mundo.get_node("Maqueta")
	maq.call("abrir_porton", false)
	# 01/01/2027: la peña de la lección de agua es otro paso que se abre jugando. Con ella entera el lado este no se anda, y sus casillas, separadas del pueblo por la empalizada,
	# se contaban como «desnivel que no se sube». Que la peña cierre y se parta con los hechizos lo mide prueba_leccion_agua.
	var leccion: Node = _mundo.get_node_or_null("LeccionAguaExterior")
	if leccion != null and is_instance_valid(leccion.pena) and not leccion.pena.roto_ya:
		leccion.pena.calentar()
		leccion.pena.romper()
		await avanzar(60)
	await avanzar(12)
	var inicio: Vector3 = jugador.position
	var ms: int = Time.get_ticks_msec()
	var vistos: Dictionary = _inundar(inicio)
	print("      A pie: %d puntos andados (rejilla %.2f u) en %d ms" % [vistos.size(), PASO_PIE, Time.get_ticks_msec() - ms])
	_ok("la rejilla a pie se acaba (no hay camino sin fin)", vistos.size() < TOPE_PUNTOS)
	_limites_de_desniveles(vistos, inicio)
	# 1 · no se sale del mapa ni se llega a otra cosa que el pueblo
	var lado: int = int(_mundo.get("_lado"))
	var ints: Array = _interiores()
	var fuera: Array = []
	var superficie: Dictionary = {}
	for k in vistos:
		var p2 := Vector3(inicio.x + (k as Vector2i).x * PASO_PIE, 0.0, inicio.z + (k as Vector2i).y * PASO_PIE)
		var c2: Vector2i = Terreno3D.celda_de(p2)
		superficie[c2] = true
		var malo: bool = not Terreno3D.en_mapa(c2) or Terreno3D.es_vacio(c2)
		for sala in ints:
			malo = malo or sala.contiene(c2)
		if malo and not fuera.has(c2):
			fuera.append(c2)
	_ok("a pie no se sale del mapa, no se pisa el vacío ni se entra en una sala de interior (%d casillas del pueblo pisadas)" % superficie.size(), fuera.is_empty(), str(fuera.slice(0, 12)))
	# 2 · se llega a todo lo de antes
	var metas: Dictionary = {
		"guardia": (maq.get("guardia") as Node3D).global_position,
		"Caco (obrador)": (maq.get("caco") as Node3D).global_position,
		"inicio": (maq.get("inicio") as Node3D).global_position,
	}
	var torre: Node3D = maq.get("torre")
	metas["puerta de la Torre Verde"] = maq.call("bisagra", torre).global_position
	var casas: Array = maq.call("casas")
	for n in range(casas.size()):
		metas["puerta de la palloza %d (%s)" % [n, String((casas[n] as Node3D).name)]] = maq.call("bisagra", casas[n]).global_position
	var sf: Node = maq.get("salida_fraga")
	if sf != null:
		var cs: Array = sf.get("celdas") if sf.get("celdas") != null else []
		if not cs.is_empty():
			metas["salida a la Fraga (Bosque 02)"] = Terreno3D.centro_de(cs[0], 0.0)
	var cg: Vector2i = maq.get("celda_guardabosques")
	if cg.x >= 0:
		metas["salida al Guardabosques"] = Terreno3D.centro_de(cg, 0.0)
	var sin_llegar: Array = []
	for nombre in metas:
		var m: Vector3 = metas[nombre]
		if not _meta_llega(vistos, inicio, m):
			sin_llegar.append(nombre)
	_ok("a pie se llega a lo de siempre (%d sitios: puertas, guardia, Caco, Marimanta, cofre, las dos salidas)" % metas.size(), sin_llegar.is_empty(), str(sin_llegar))
	# 3 · no se atraviesa nada macizo: ningún punto andado bien dentro del cuerpo de una casa, la empalizada, la torre, las peñas del cerro…
	var dentro: Dictionary = {}
	var ejemplo: Dictionary = {}
	for n in _mundo.find_children("*", "CollisionObject3D", true, false):
		var co: CollisionObject3D = n as CollisionObject3D
		if (co.collision_layer & Terreno3D.CAPA_SOLIDO) == 0 or not co.is_visible_in_tree():
			continue
		var ruta: String = str(co.get_path())
		var vale: bool = false
		for t in SOLIDOS_DEL_PUEBLO:
			vale = vale or ruta.contains(t)
		if not vale or ruta.contains("/Interiores/"):
			continue
		var ry: Vector2 = _rango_y(co)
		for hull in _poligonos_de(co):
			for nucleo in Geometry2D.offset_polygon(hull as PackedVector2Array, -MARGEN_DENTRO_U):
				var lo := Vector2(INF, INF)
				var hi := Vector2(-INF, -INF)
				for v in (nucleo as PackedVector2Array):
					lo = lo.min(v)
					hi = hi.max(v)
				var j0: int = ceili((lo.y - inicio.z) / PASO_PIE)
				var j1: int = floori((hi.y - inicio.z) / PASO_PIE)
				var i0: int = ceili((lo.x - inicio.x) / PASO_PIE)
				var i1: int = floori((hi.x - inicio.x) / PASO_PIE)
				for jj in range(j0, j1 + 1):
					for ii in range(i0, i1 + 1):
						if vistos.has(Vector2i(ii, jj)) and Geometry2D.is_point_in_polygon(Vector2(inicio.x + ii * PASO_PIE, inicio.z + jj * PASO_PIE), nucleo):
							# Solo cuenta si los pies están a la altura del cuerpo (las peñas del cerro cuelgan de terrazas más altas que el camino de debajo).
							var pie_y: float = Terreno3D.y_superficie(Vector3(inicio.x + ii * PASO_PIE, 0.0, inicio.z + jj * PASO_PIE))
							if ry.y < pie_y + ALTO_PASO_U or ry.x > pie_y + ALTO_CUERPO_U:
								continue
							var nom: String = String(co.get_parent().name) if co.get_parent() != null else String(co.name)
							dentro[nom] = int(dentro.get(nom, 0)) + 1
							if not ejemplo.has(nom):
								ejemplo[nom] = "%s y %.2f..%.2f · pies %.2f en (%.2f, %.2f)" % [co.get_path(), ry.x, ry.y, pie_y, inicio.x + ii * PASO_PIE, inicio.z + jj * PASO_PIE]
	_ok("a pie no se atraviesa ninguna casa, la empalizada, la torre, las peñas ni las cercas", dentro.is_empty(), str(dentro))
	for nom2 in ejemplo:
		print("      ej. %s: %s" % [nom2, ejemplo[nom2]])

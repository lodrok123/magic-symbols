extends "res://herramientas/escenario_base.gd"
## Qué puertas dejan hueco a los lados. No cambia nada del juego: carga un nivel, cierra cada puerta y mide.
##   powershell -File tools\gd_claude.ps1 medir_huecos_puertas -Ventana -Extra "nivel=Cueva_Terrafina"
## Opciones: `nivel=<nivel de Niveles.ESCENAS, TutorialTerraFinaCasa, TutorialTerraFinaPlaza o PrototipoTerraFinaUnida>`, `sinfotos`, `todas` (foto de todas).
## Salida: output/huecos_puertas/<nivel>.json y <nivel>_<id>.jpg (de frente desde el lado de llegada | cámara de salida).
## Medida: con la puerta cerrada, rayos contra las mallas VISIBLES (MultiMesh abiertos) a 0,2 / 0,6 / 1,0 / 1,4 u, cada 0,05 u a lo ancho,
## perpendiculares y a ±30°. Hueco de un lado = el tramo seguido más ancho que deja pasar el rayo por fuera de la hoja.
## Colarse: relleno por inundación con `Jugador3D._puede_estar` (la colisión con la que se anda) en una ventana alrededor de la puerta.

const DIR := "res://output/huecos_puertas/"
const ALTURAS: Array = [0.2, 0.6, 1.0, 1.4]
const PASO := 0.05
const LARGO := 1.3                ## u a cada lado del plano de la puerta (más que media casilla, para no empezar dentro de la roca de al lado)
const CORTO := 0.9                ## dentro de la casilla de la puerta basta con cruzar esto: lo que haya más allá ya se ve por la rendija
const OTRAS := {"TutorialTerraFinaCasa": "res://escenas/TutorialTerraFinaCasa.tscn", "TutorialTerraFinaPlaza": "res://escenas/TutorialTerraFinaPlaza.tscn",
	"PrototipoTerraFinaUnida": "res://escenas/PrototipoTerraFinaUnida.tscn"}
const FUERA: Array = ["hierba", "grass", "pasto", "sombra_contacto", "particul", "niebla", "bruma", "decal", "motas", "luciernaga", "god_ray", "rayo_de_luz", "haz_de_luz", "polvo"]

var nivel := ""
var puertas: Array = []
var _w := Vector2.ZERO      # hacia dónde llevan W y D (para andar de verdad)
var _d := Vector2.ZERO
var notas: Array = []


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("nivel="):
			nivel = a.trim_prefix("nivel=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1440, 810)
	LuzTitila3D.activo = false
	Flags.nuevo()
	Estado.nuevo()
	var ruta: String = String(OTRAS.get(nivel, Niveles.ESCENAS.get(nivel, "")))
	if ruta == "":
		_ok("el nivel existe", false, nivel)
		return
	var tmp: Node = (load(ruta) as PackedScene).instantiate()
	var usar: bool = bool(tmp.get("usar_escena")) if "usar_escena" in tmp else false
	tmp.free()
	await cargar(ruta, usar)
	if jugador == null:
		_ok("hay jugadora", false)
		return
	Niveles.en_curso = true        # que pisar una salida no cambie de nivel a media medida
	var muros: Node = maqueta.find_child("MurosPiezas", true, false)
	if muros != null:
		for i in 6000:
			if bool(muros.get("listo")):
				break
			await process_frame
	for n in get_nodes_in_group("combate3d"):
		n.set("quieto", true)
	await avanzar(90)
	_buscar_puertas()
	print("PUERTAS %s: %d" % [nivel, puertas.size()])
	var inicio: Vector2i = Terreno3D.celda_de(jugador.position)
	await _cerrar_todas()
	_w = await _empuje(KEY_W)
	_d = await _empuje(KEY_D)
	var salida: Array = []
	for d in puertas:
		var solas: Array = Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("solo="))
		if not solas.is_empty() and not ("solo=" + String(d.id)) in solas:
			continue
		var r: Dictionary = await _medir(d, inicio)
		salida.append(r)
		var alturas := PackedStringArray()
		for fila in r.por_altura:
			alturas.append("%.2f/%.2f" % [fila.izq, fila.der])
		print("ALTURAS|%s|%s|%s|abierta %s, se abrió al acercarse %s, sin llegada %s" % [nivel, r.id, " ".join(alturas), r.abierta_al_medir, r.se_abrio_al_acercarse, r.sin_llegada])
		print("TABLA|%s|%s|%s|%s|%s|hoja %.2f|marco %.2f|izq %.2f%s|der %.2f%s|diag izq %.2f der %.2f|rendija %.2f|colarse %s|andando %s|%s" % [nivel, r.id, r.casilla, r.grupo, r.tipo, r.hoja, r.marco,
			r.izq, "+" if r.izq_abierto else "", r.der, "+" if r.der_abierto else "", r.diag_izq, r.diag_der, r.rendija, r.colarse, r.andando, r.get("foto", "")])
	var f := FileAccess.open(DIR + nivel + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"nivel": nivel, "casilla": Terreno3D.casilla, "puertas": salida, "notas": notas}, "\t"))
	f.close()
	for s in notas:
		print("NOTA|%s|%s" % [nivel, s])
	_ok("medidas %d puertas" % salida.size(), true)


# ------------------------------------------------------------------------------------------------ qué es una puerta

func _params_mapa() -> Dictionary:
	var mapa: String = String(maqueta.get("nivel")) if maqueta.get("nivel") != null else nivel
	var r: Dictionary = {}
	for m in [nivel, mapa]:
		var ruta := "res://mundo/datos_nivel/mapas/%s.txt" % m
		if not FileAccess.file_exists(ruta):
			continue
		for linea in FileAccess.get_file_as_string(ruta).split("\n"):
			var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
			if t.size() >= 4 and t[0] == "pieza":
				r[t[1]] = " ".join(t.slice(5))
	return r


func _nueva(id: String, grupo: String, tipo: String, nodo: Node3D, hoja: Array) -> Dictionary:
	var d := {"id": id, "grupo": grupo, "tipo": tipo, "nodo": nodo, "hojas": hoja}
	puertas.append(d)
	return d


func _buscar_puertas() -> void:
	var params := _params_mapa()
	var vistos: Dictionary = {}
	for n in root.find_children("*", "Node3D", true, false):
		if "_puertas" in n and "hasta" in n and n.get("_puertas") is Array:
			for pu in n.get("_puertas"):
				vistos[pu] = true
				var d := _nueva("%s_%s" % [n.name, pu.name], "puerta", "cerrojo (losa/madera)", pu, [pu.get("_losa")])
				d["cerrojo"] = n
	for n in root.find_children("*", "Node3D", true, false):
		if vistos.has(n):
			continue
		if n.has_method("configurar_llave") and "_losa" in n:
			var p: String = String(params.get(String(n.name), ""))
			var tipo := "madera"
			if p.contains("modelo=reja"):
				tipo = "reja"
			elif String(n.get("llave")) != "" or p.contains("modelo=llave"):
				tipo = "llave"
			elif n.find_child("marco", false, false) == null:
				tipo = "losa"
			_nueva(String(n.name), "puerta", tipo, n, [n.get("_losa")])
		elif n is Compuerta3D:
			_nueva(String(n.name), "compuerta", "compuerta " + (n.modelo if n.modelo != "" else "losa"), n, [n])
		elif n is MuroAgrietado3D and String(n.modelo_id).contains("columna"):
			notas.append("%s: columna que se tumba (no es un paso cerrado), no se mide" % n.name)
		elif n is MuroAgrietado3D:
			_nueva(String(n.name), "muro", n.modelo_id, n, [n])
	_puertas_por_codigo()


func _puertas_por_codigo() -> void:
	if nivel == "MonteSumicio":
		var cancela := maqueta.find_child("Cancela", true, false) as Node3D
		if cancela != null:
			var d := _nueva("cancela", "código", "cancela de la empalizada", cancela, [cancela])
			d["normal"] = cancela.global_basis.z
			d["centro"] = cancela.global_position
		var pueblo: Node = maqueta
		for n in root.find_children("*", "Node3D", true, false):
			if n.has_method("casas") and n.has_method("bisagra"):
				pueblo = n
				break
		var casas: Array = pueblo.call("casas") if pueblo.has_method("casas") else []
		var torre: Variant = pueblo.get("torre")
		if torre != null:
			casas.append(torre)
		for casa in casas:
			var hoja: Node3D = casa.get_node_or_null("Puerta") as Node3D
			if hoja == null:
				hoja = casa.get_node_or_null("Modelo/Puerta") as Node3D
			if hoja == null:
				notas.append("%s: sin nodo de puerta propio, no se mide" % casa.name)
				continue
			var d := _nueva("casa_" + String(casa.name), "código", "puerta de casa", hoja, [hoja])
			d["normal"] = casa.global_basis.z
	var obras := root.find_child("PuertaTorre", true, false) as Node3D
	if obras != null:
		var hoja := obras.get_node_or_null("Hoja") as Node3D
		var d := _nueva("puerta_torre_hedra", "código", "puerta de la Torre de Hedra", obras, [hoja])
		d["normal"] = obras.global_basis.z
	if root.find_child("HojaOeste", true, false) != null:
		notas.append("portón del sello (HojaOeste/HojaEste): se abre solo al acercarse a 5 u; nunca se ve cerrado de cerca ni cierra el paso, no se mide")
	if "_portones" in maqueta and not (maqueta.get("_portones") as Array).is_empty():
		var hs: Array = maqueta.get("_portones")
		var d := _nueva("reja_plaza", "código", "cancela de madera doble", hs[0], hs)
		var lat: Vector3 = (hs[1] as Node3D).global_position - (hs[0] as Node3D).global_position
		d["normal"] = lat.normalized().cross(Vector3.UP)
		d["semilla"] = maqueta.call("suelo", 13.0, 13.0)        # la plaza, delante de la reja
	if "_tablones" in maqueta and maqueta.get("_tablones") != null:
		var t: Node3D = maqueta.get("_tablones")
		var d := _nueva("tablones_tunel", "código", "tablones del Túnel de los custodios", t, [t])
		d["normal"] = t.global_basis.z
		var boca: Vector2 = maqueta.get("_boca")
		d["semilla"] = maqueta.call("suelo", boca.x, boca.y + 1.8)   # delante de la boca del túnel
	if nivel == "PuestoLeonardo":
		notas.append("cabañas del puesto (entrar con E): la hoja va fundida en el modelo, sin nodo propio; no se miden")


func _cerrar_todas() -> void:
	for d in puertas:
		var n: Node = d.nodo
		if d.has("cerrojo"):
			d.cerrojo.call("_poner", false)
		elif d.grupo == "compuerta" and bool(n.get("abierta")):
			n.call("cerrar")
		elif d.grupo == "puerta" and bool(n.get("abierta")):
			n.call("poner", false)
	await avanzar(120)


func _esta_abierta(d: Dictionary) -> bool:
	return d.grupo != "código" and d.grupo != "muro" and d.has("nodo") and bool(d.nodo.get("abierta"))


func _cerrar(d: Dictionary) -> void:
	if d.grupo == "compuerta":
		d.nodo.call("cerrar")
	else:
		d.nodo.call("poner", false)
	await avanzar(100)


## Si al acercar a la jugadora la puerta se ha abierto (una placa a ese lado), se la lleva lejos y se vuelve a cerrar.
func _recerrar(d: Dictionary, inicio: Vector2i) -> void:
	if not _esta_abierta(d):
		return
	d["reabierta"] = true
	_poner(Terreno3D.centro_de(inicio, Terreno3D.y_pies(inicio)), d.normal)
	await avanzar(20)
	await _cerrar(d)


# ------------------------------------------------------------------------------------------------ mallas

func _mallas(n: Node) -> Array:
	if n == null or not is_instance_valid(n):
		return []
	var r: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		r.append(n)
	return r.filter(func(m): return m.mesh != null and m.is_visible_in_tree())


func _caja_de(nodos: Array) -> AABB:
	var caja := AABB()
	var hay := false
	for n in nodos:
		for m in _mallas(n):
			var b: AABB = m.global_transform * m.get_aabb()
			caja = b if not hay else caja.merge(b)
			hay = true
	return caja


func _vale(n: Node) -> bool:
	var camino := String(n.get_path()).to_lower()
	for f in FUERA:
		if camino.contains(f):
			return false
	var gi := n as GeometryInstance3D
	if gi.transparency >= 0.99 or gi.visibility_range_begin > 0.0:
		return false
	var m: Material = gi.material_override
	if m is ShaderMaterial and m.shader != null and m.shader.code.contains("blend_add"):
		return false
	if m is BaseMaterial3D and (m.blend_mode == BaseMaterial3D.BLEND_MODE_ADD or (m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and m.albedo_color.a < 0.9)):
		return false
	return true


func _de_personaje(n: Node) -> bool:
	var pj: Node = jugador.get("pj") as Node
	if jugador == n or jugador.is_ancestor_of(n) or (pj != null and (pj == n or pj.is_ancestor_of(n))):
		return true
	var p := n.get_parent()
	while p != null:
		if p is Combate3D or p is Pj3D:
			return true
		p = p.get_parent()
	return false


## Los triángulos visibles (en unidades del juego) que tocan `zona`.
func _caras(zona: AABB) -> PackedVector3Array:
	var caras := PackedVector3Array()
	var lista: Array = []
	for m in root.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null and m.is_visible_in_tree() and _vale(m) and not _de_personaje(m) and (m.global_transform * m.get_aabb()).intersects(zona):
			lista.append([m.mesh, m.global_transform])
	for m in root.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = m.multimesh
		if mm == null or mm.mesh == null or not m.is_visible_in_tree() or not _vale(m):
			continue
		var total: int = mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		var caja: AABB = mm.mesh.get_aabb()
		for i in total:
			var tf: Transform3D = m.global_transform * mm.get_instance_transform(i)
			if (tf * caja).intersects(zona):
				lista.append([mm.mesh, tf])
	var cache: Dictionary = {}
	for par in lista:
		var malla: Mesh = par[0]
		if not cache.has(malla):
			cache[malla] = malla.get_faces()
		var v: PackedVector3Array = (par[1] as Transform3D) * (cache[malla] as PackedVector3Array)
		for i in range(0, v.size() - 2, 3):
			var a := v[i]
			var b := v[i + 1]
			var c := v[i + 2]
			if AABB(a.min(b).min(c), a.max(b).max(c) - a.min(b).min(c)).grow(0.001).intersects(zona):
				caras.append(a)
				caras.append(b)
				caras.append(c)
	return caras


# ------------------------------------------------------------------------------------------------ geometría de cada puerta

func _situar(d: Dictionary) -> void:
	var n: Node3D = d.nodo
	var S: float = Terreno3D.casilla
	var caja := _caja_de(d.hojas)
	var centro: Vector3
	var normal: Vector3
	var suelo_y: float
	if d.grupo != "código":
		var c: Vector2i = n.get("celda") if "celda" in n else Terreno3D.celda_de(n.global_position)
		d["celda"] = c
		centro = Terreno3D.centro_de(c, 0.0)
		suelo_y = Terreno3D.y_pies(c)
		if d.grupo == "puerta":
			normal = n.global_basis.z
		else:
			var pared_x: int = int(Terreno3D.celda_solida(c + Vector2i(-1, 0), 0)) + int(Terreno3D.celda_solida(c + Vector2i(1, 0), 0))
			var pared_z: int = int(Terreno3D.celda_solida(c + Vector2i(0, -1), 0)) + int(Terreno3D.celda_solida(c + Vector2i(0, 1), 0))
			if pared_x > pared_z:
				normal = Vector3(0, 0, 1)
			elif pared_z > pared_x:
				normal = Vector3(1, 0, 0)
			else:
				normal = Vector3(1, 0, 0) if caja.size.x < caja.size.z else Vector3(0, 0, 1)
				d["ambigua"] = true
	else:
		centro = d.get("centro", caja.get_center())
		suelo_y = caja.position.y
		normal = d.normal
		d["celda"] = Terreno3D.celda_de(centro)
	normal.y = 0.0
	normal = normal.normalized()
	centro.y = suelo_y
	d["centro"] = centro
	d["normal"] = normal


## El lado por el que se llega: el que se alcanza andando por casillas desde donde empieza el nivel, con esta puerta cerrada y las demás abiertas.
func _lado_llegada(d: Dictionary, inicio: Vector2i) -> void:
	var abiertas: Dictionary = {}
	for o in puertas:
		if o != d and o.has("celda"):
			abiertas[o.celda] = true
	var propia: Vector2i = d.celda
	var dist: Dictionary = {inicio: 0}
	var cola: Array = [inicio]
	var i := 0
	while i < cola.size() and cola.size() < 30000:
		var c: Vector2i = cola[i]
		i += 1
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + v
			if dist.has(q) or q == propia or not Terreno3D.en_mapa(q):
				continue
			if not abiertas.has(q) and Terreno3D.letra_de(q) == "#":
				continue
			dist[q] = int(dist[c]) + 1
			cola.append(q)
	var nor: Vector3 = d.normal
	var S: float = Terreno3D.casilla
	var menos: int = int(dist.get(Terreno3D.celda_de(d.centro - nor * S), 1000000))
	var mas: int = int(dist.get(Terreno3D.celda_de(d.centro + nor * S), 1000000))
	if mas < menos:
		d["normal"] = -nor
	elif mas == menos:
		d["sin_llegada"] = true

# ------------------------------------------------------------------------------------------------ medida

func _medir(d: Dictionary, inicio: Vector2i) -> Dictionary:
	_situar(d)
	_lado_llegada(d, inicio)
	var S: float = Terreno3D.casilla
	var fwd: Vector3 = d.normal
	var lat: Vector3 = fwd.cross(Vector3.UP).normalized()      # a la derecha de quien llega
	var centro: Vector3 = d.centro
	# la jugadora, al lado de llegada: algunos niveles esconden secciones según dónde esté
	var desde: Vector3 = _sitio(d, -S)
	_poner(desde, fwd)
	await avanzar(45)
	await _recerrar(d, inicio)
	var hl := INF
	var hr := -INF
	var ancho_hoja := 0.0
	for h in d.hojas:
		for m in _mallas(h):
			var ab: AABB = m.get_aabb()
			for k in 8:
				var p: Vector3 = m.global_transform * ab.get_endpoint(k)
				var s: float = (p - centro).dot(lat)
				hl = minf(hl, s)
				hr = maxf(hr, s)
	if hl == INF:
		hl = -S * 0.45
		hr = S * 0.45
		notas.append("%s: sin malla de hoja visible; se toma 0,9 casillas" % d.id)
	ancho_hoja = hr - hl
	d["media_hoja"] = ancho_hoja * 0.5
	var ancho_marco := 0.0
	var marco: Node = (d.nodo as Node).find_child("*marco*", true, false)
	if marco != null:
		var cm := _caja_de([marco])
		ancho_marco = absf(cm.size.x * lat.x) + absf(cm.size.z * lat.z)
	var medio: float = maxf(S * 0.5, maxf(absf(hl), absf(hr))) + 0.5
	var zona := AABB(centro - Vector3(medio + 2.0, 0.5, medio + 2.0), Vector3((medio + 2.0) * 2.0, 2.6, (medio + 2.0) * 2.0))
	var caras := _caras(zona)
	var tm: TriangleMesh = null
	if caras.size() >= 3:
		tm = TriangleMesh.new()
		tm.create_from_faces(caras)
	var pasos: int = int(ceil(medio / PASO))
	var peor := {"izq": 0.0, "der": 0.0, "diag_izq": 0.0, "diag_der": 0.0, "rendija": 0.0}
	var abierto := {"izq": false, "der": false}
	var por_altura: Array = []
	for h in ALTURAS:
		var fila := {"h": h}
		for ang in [0.0, -30.0, 30.0]:
			var a: float = deg_to_rad(ang)
			var dir: Vector3 = fwd * cos(a) + lat * sin(a)
			var largo: float = LARGO / cos(a)
			var corto: float = CORTO / cos(a)
			var maxr := {"izq": 0.0, "der": 0.0, "rendija": 0.0}
			var tramo: Array = []
			for i in range(-pasos, pasos + 2):
				var s: float = i * PASO
				var p: Vector3 = centro + lat * s + Vector3.UP * h
				var pasa: bool = i <= pasos and (tm == null or tm.intersect_segment(p - dir * largo, p + dir * largo).is_empty()
					or (absf(s) <= S * 0.5 and tm.intersect_segment(p - dir * corto, p + dir * corto).is_empty()))
				if pasa:
					tramo.append(s)
					if ang == 0.0 and (i == -pasos or i == pasos):
						abierto["izq" if i < 0 else "der"] = true
				elif not tramo.is_empty():
					var s0: float = tramo[0]
					var s1: float = tramo[-1]
					var k := "rendija"
					if s0 < hl - 0.04 or s1 > hr + 0.04:
						k = "izq" if (s0 + s1) * 0.5 < (hl + hr) * 0.5 else "der"
					maxr[k] = maxf(maxr[k], tramo.size() * PASO)
					tramo = []
			if ang == 0.0:
				for k in maxr:
					peor[k] = maxf(peor[k], maxr[k])
				fila["izq"] = snappedf(maxr.izq, 0.01)
				fila["der"] = snappedf(maxr.der, 0.01)
			else:
				peor["diag_izq"] = maxf(peor.diag_izq, maxr.izq)
				peor["diag_der"] = maxf(peor.diag_der, maxr.der)
		por_altura.append(fila)
	if OS.get_cmdline_user_args().has("detalle=" + String(d.id)):
		_detalle(d, fwd, lat, centro, medio, tm)
	await _recerrar(d, inicio)
	var colarse: String = _colarse(d)
	if OS.get_cmdline_user_args().has("global") and d.grupo == "código":
		colarse = _desde_el_arranque(d, inicio)
		print("GLOBAL|%s|%s|%s" % [nivel, d.id, colarse])
		colarse = "no"
	var andando := "-"
	if colarse.begins_with("SÍ"):
		andando = await _andando(d, inicio)
		await _foto_paso(d)
	var tipo: String = d.tipo
	var r := {"id": d.id, "grupo": d.grupo, "tipo": tipo, "casilla": "(%d,%d)" % [d.celda.x, d.celda.y], "paso": "E-O" if absf(fwd.x) > absf(fwd.z) else "N-S",
		"hoja": ancho_hoja, "marco": ancho_marco, "izq": snappedf(peor.izq, 0.01), "der": snappedf(peor.der, 0.01), "diag_izq": snappedf(peor.diag_izq, 0.01),
		"diag_der": snappedf(peor.diag_der, 0.01), "rendija": snappedf(peor.rendija, 0.01), "izq_abierto": abierto.izq, "der_abierto": abierto.der,
		"por_altura": por_altura, "colarse": colarse, "andando": andando, "sin_llegada": d.has("sin_llegada"), "abierta_al_medir": _esta_abierta(d), "se_abrio_al_acercarse": d.has("reabierta"), "triangulos": caras.size() / 3}
	var hueco: float = maxf(peor.izq, maxf(peor.der, maxf(peor.diag_izq, peor.diag_der)))
	var args := OS.get_cmdline_user_args()
	if not args.has("sinfotos") and (hueco >= 0.15 or args.has("todas") or andando.begins_with("SÍ")):
		r["foto"] = await _foto(d)
	return r


## Un sitio pisable a unas `dist` u de la puerta por el lado de llegada (negativo) que no sea una salida.
func _sitio(d: Dictionary, dist: float) -> Vector3:
	var p: Vector3 = d.centro + d.normal * dist
	var c: Vector2i = Terreno3D.celda_de(p)
	p.y = Terreno3D.y_pies(c) if d.grupo != "código" else d.centro.y
	return p


func _poner(p: Vector3, mira: Vector3) -> void:
	var pj: Node3D = jugador.get("pj") as Node3D
	jugador.position = p
	if pj != null:
		pj.position = p
	var mj: Variant = maqueta.get("_jugador")
	if mj is Node3D:
		mj.position = p


# ------------------------------------------------------------------------------------------------ colarse

## Con la puerta cerrada, ¿se llega desde delante de ella hasta JUSTO DETRÁS (a su espalda, centrado) sin salir de una ventana de 5 casillas? Con la colisión de andar de
## verdad. Cruzar su plano lejos (por fuera de un recinto que sigue cerrado) no cuenta.
func _colarse(d: Dictionary) -> String:
	var S: float = Terreno3D.casilla
	var fwd: Vector3 = d.normal
	var lat: Vector3 = fwd.cross(Vector3.UP).normalized()
	var antes: Vector3 = jugador.position
	var suelo_antes: bool = jugador.get("en_suelo")
	jugador.set("en_suelo", true)
	var paso := 0.1
	var lim: int = int(ceil(S * 2.5 / paso))
	var visto: Dictionary = {}
	var padre: Dictionary = {}
	var cola: Array = []
	# se sale de delante de la puerta: el sitio pisable más centrado
	for atras in [0.75, 0.55, 0.95]:
		for k in range(0, int(S * 0.6 / paso) + 1):
			for signo in [1, -1]:
				var q := Vector2i(-int(S * atras / paso), k * signo)
				var p: Vector3 = _punto(d, fwd, lat, q, paso)
				jugador.position = p
				if cola.is_empty() and jugador.call("_puede_estar", p):
					visto[q] = p
					cola.append(q)
	var i := 0
	var meta := Vector2i.MAX
	while i < cola.size():
		var q: Vector2i = cola[i]
		i += 1
		if q.x * paso >= S * 0.6 and q.x * paso <= S * 0.85 and absf(q.y * paso) <= S * 0.35:        # la casilla de detrás, no más allá
			meta = q
			break
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var w: Vector2i = q + v
			if visto.has(w) or absi(w.y) > lim or absi(w.x) > lim:
				continue
			var p: Vector3 = _punto(d, fwd, lat, w, paso)
			# de 2,5 en 2,5 cm, como al andar: sin saltarse nada fino entre dos puntos de la rejilla
			var pos: Vector3 = visto[q]
			var pasa := true
			for k in range(1, 5):
				jugador.position = pos
				var sig: Vector3 = (visto[q] as Vector3).lerp(Vector3(p.x, (visto[q] as Vector3).y, p.z), k / 4.0)
				sig.y = pos.y
				if not jugador.call("_puede_estar", sig):
					pasa = false
					break
				pos = sig
				if d.grupo != "código":
					pos.y = Terreno3D.y_pies(Terreno3D.celda_de(pos))
			if not pasa:
				continue
			visto[w] = pos
			padre[w] = q
			cola.append(w)
	jugador.position = antes
	jugador.set("en_suelo", suelo_antes)
	if cola.is_empty():
		return "sin sitio delante"
	if meta == Vector2i.MAX:
		var cerca := 1e9                          # ¿pasó del plano de la puerta por un lado, sin poder volver a su espalda?
		for q in visto:
			if q.x * paso >= S * 0.6:
				cerca = minf(cerca, absf(q.y * paso))
		return "no" if cerca > 1e8 else "no (pasa de su plano a %.1f u del centro, sin llegar a su espalda)" % cerca
	var camino: Array = []
	var x: Vector2i = meta
	var cruce: Vector2i = meta
	while padre.has(x):
		camino.push_front(visto[x])
		if x.x >= 0:
			cruce = x
		x = padre[x]
	d["camino"] = camino
	var c: Vector2i = Terreno3D.celda_de(visto[cruce])
	var lado: float = cruce.y * paso
	return "SÍ: cruza a %+.2f u del centro, por (%d,%d) '%s', andando %.1f u" % [lado, c.x, c.y, Terreno3D.letra_de(c), camino.size() * paso]

func _punto(d: Dictionary, fwd: Vector3, lat: Vector3, q: Vector2i, paso: float) -> Vector3:
	var p: Vector3 = d.centro + fwd * (q.x * paso) + lat * (q.y * paso)
	if d.grupo != "código":
		p.y = Terreno3D.y_pies(Terreno3D.celda_de(p))
	return p


## Lo mismo andando con las teclas: se sigue el camino del relleno desde delante hasta detrás.
func _andando(d: Dictionary, inicio: Vector2i) -> String:
	if _w.length() < 0.1 or _d.length() < 0.1:
		return "sin poder andar"
	var camino: Array = d.get("camino", [])
	if camino.size() < 2:
		return "sin camino"
	var giro_parado: bool = Jugador3D.MARCHA_GIRO_PARADO
	var vuelta_curva: bool = Jugador3D.MARCHA_VUELTA_CURVA
	Jugador3D.MARCHA_GIRO_PARADO = false
	Jugador3D.MARCHA_VUELTA_CURVA = false
	_poner(camino[0], d.normal)
	await avanzar(20)
	if _esta_abierta(d):
		await _recerrar(d, inicio)
		_poner(camino[0], d.normal)
		await avanzar(5)
	var fin: Vector3 = camino[camino.size() - 1]
	var i := 0
	var t0: float = reloj.t
	var llego := false
	var antes: Vector3 = jugador.position
	var quieta := 0
	var t_mira: float = reloj.t
	while reloj.t - t0 < 45.0 and is_instance_valid(jugador):
		if Vector2(fin.x - jugador.position.x, fin.z - jugador.position.z).length() < 0.5:
			llego = true
			break
		while i < camino.size() - 1 and Vector2(camino[i].x - jugador.position.x, camino[i].z - jugador.position.z).length() < 0.3:
			i += 1
		var b := Vector2(camino[i].x - jugador.position.x, camino[i].z - jugador.position.z)
		# atascada en una esquina: un toque en cada eje, como haría quien juega
		if reloj.t - t_mira > 0.5:
			quieta = quieta + 1 if antes.distance_to(jugador.position) < 0.08 else 0
			antes = jugador.position
			t_mira = reloj.t
		if quieta > 0:
			var lejos: Vector3 = camino[mini(i + 5 * quieta, camino.size() - 1)]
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
	Jugador3D.MARCHA_GIRO_PARADO = giro_parado
	Jugador3D.MARCHA_VUELTA_CURVA = vuelta_curva
	if llego and not _esta_abierta(d):
		return "SÍ (con las teclas)"
	var atasco := "teclas: se queda en %d de %d, a (%.2f, %.2f) del punto" % [i, camino.size(), camino[i].x - jugador.position.x, camino[i].z - jugador.position.z]
	# el mismo camino a pasos de un fotograma con la función que mueve al andar (`_mover_con_choque`), sin el volante de las teclas
	_poner(camino[0], d.normal)
	await avanzar(3)
	jugador.set("en_suelo", true)
	var pos: Vector3 = camino[0]
	var j := 1
	while j < camino.size():
		var hacia := Vector3(camino[j].x - pos.x, 0.0, camino[j].z - pos.z)
		if hacia.length() < 0.005:
			j += 1
			continue
		jugador.position = pos
		jugador.call("_mover_con_choque", hacia.limit_length(0.04))
		if Vector2(jugador.position.x - pos.x, jugador.position.z - pos.z).length() < 0.001:
			atasco += "; a pasos se para en %d" % j
			break
		pos = jugador.position
		pos.y = Terreno3D.y_pies(Terreno3D.celda_de(pos)) if d.grupo != "código" else pos.y
	var llega: bool = Vector2(fin.x - pos.x, fin.z - pos.z).length() < 0.3 and not _esta_abierta(d)
	return "%s (a pasos con la colisión de andar; %s)" % ["SÍ" if llega else "no", atasco]

## `global`: relleno con la colisión de andar desde donde aparece la jugadora, por todo el nivel y con la puerta cerrada. Dice si se llega detrás de ella y por dónde
## se cruza su plano (para las puertas puestas por código, cuyas barreras no van por casillas).
func _desde_el_arranque(d: Dictionary, inicio: Vector2i) -> String:
	var fwd: Vector3 = d.normal
	var lat: Vector3 = fwd.cross(Vector3.UP).normalized()
	var antes: Vector3 = jugador.position
	var paso := 0.15
	var o: Vector3 = d.get("semilla", Terreno3D.centro_de(inicio, Terreno3D.y_pies(inicio)))
	if ((o - (d.centro as Vector3)).dot(fwd)) > 0.0:
		fwd = -fwd
		lat = fwd.cross(Vector3.UP).normalized()
	o.y = Terreno3D.y_pies(Terreno3D.celda_de(o))
	var visto: Dictionary = {Vector2i.ZERO: o}
	var padre: Dictionary = {}
	var cola: Array = [Vector2i.ZERO]
	var i := 0
	var delante := false
	var detras := Vector2i.MAX
	jugador.set("en_suelo", true)
	while i < cola.size() and cola.size() < 250000:
		var q: Vector2i = cola[i]
		i += 1
		var rel: Vector3 = (visto[q] as Vector3) - (d.centro as Vector3)
		var n: float = rel.x * fwd.x + rel.z * fwd.z
		var l: float = rel.x * lat.x + rel.z * lat.z
		if absf(l) < float(d.media_hoja) and n < -0.3 and n > -2.0:
			delante = true
		if absf(l) < float(d.media_hoja) and n > 0.4 and n < 2.0:
			detras = q
			break
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var w: Vector2i = q + v
			if visto.has(w):
				continue
			var p: Vector3 = o + Vector3(w.x * paso, 0.0, w.y * paso)
			jugador.position = visto[q]
			p.y = (visto[q] as Vector3).y
			if not jugador.call("_puede_estar", p):
				continue
			p.y = Terreno3D.y_pies(Terreno3D.celda_de(p))
			visto[w] = p
			padre[w] = q
			cola.append(w)
	jugador.position = antes
	if detras == Vector2i.MAX:
		return "no se llega detrás (delante %s, %d puntos andados)" % ["sí" if delante else "no", visto.size()]
	var x: Vector2i = detras
	var cruce := INF
	while padre.has(x):
		var y: Vector2i = padre[x]
		var a: float = ((visto[x] as Vector3) - (d.centro as Vector3)).dot(fwd)
		var b: float = ((visto[y] as Vector3) - (d.centro as Vector3)).dot(fwd)
		if signf(a) != signf(b):
			cruce = ((visto[x] as Vector3) - (d.centro as Vector3)).dot(lat)
		x = y
	return "SE LLEGA detrás; cruza el plano de la puerta a %+.2f u de su centro (delante %s)" % [cruce, "sí" if delante else "no"]


# ------------------------------------------------------------------------------------------------ fotos

func _sin_interfaz(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			h.visible = false
		else:
			_sin_interfaz(h)


## Dos vistas: una cámara propia de frente desde el lado de llegada (a la altura de la de juego) y la cámara de la partida con la jugadora en ese lado.
func _foto(d: Dictionary) -> String:
	var S: float = Terreno3D.casilla
	_sin_interfaz(root)
	var fwd: Vector3 = d.normal
	_poner(_sitio(d, -S * 0.9), fwd)
	await avanzar(60)
	if _esta_abierta(d):
		await _cerrar(d)
	var juego: Camera3D = root.get_camera_3d()
	var trozos: Array = []
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 45.0
	if juego != null and juego.environment != null:
		cam.environment = juego.environment
	cam.global_position = d.centro - fwd * 3.9 + Vector3.UP * 3.0
	cam.look_at(d.centro + Vector3.UP * 0.9)
	for c in [cam, juego]:
		if c == null:
			continue
		c.current = true
		await avanzar(6)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var pto: Vector2 = c.unproject_position(d.centro + Vector3.UP * 0.9)
		pto *= Vector2(img.get_size()) / root.get_visible_rect().size
		var tam := Vector2i(640, 460)
		var org := Vector2i(clampi(int(pto.x) - tam.x / 2, 0, img.get_width() - tam.x), clampi(int(pto.y) - tam.y / 2, 0, img.get_height() - tam.y))
		trozos.append(img.get_region(Rect2i(org, tam)))
	cam.queue_free()
	var hoja := Image.create(648 * trozos.size(), 460, false, trozos[0].get_format())
	hoja.fill(Color.WHITE)
	for i in trozos.size():
		hoja.blit_rect(trozos[i], Rect2i(0, 0, 640, 460), Vector2i(648 * i, 0))
	var nombre := "%s_%s.jpg" % [nivel, d.id]
	hoja.save_jpg(DIR + nombre, 0.9)
	return nombre

## Desde arriba: el camino por el que se cuela (bolas rojas), con la puerta cerrada, y las casillas por las que pasa.
func _foto_paso(d: Dictionary) -> void:
	var camino: Array = d.get("camino", [])
	if camino.is_empty():
		return
	var celdas: Array = []
	for q in camino:
		var c: Vector2i = Terreno3D.celda_de(q)
		var txt := "(%d,%d)%s" % [c.x, c.y, Terreno3D.letra_de(c)]
		if celdas.is_empty() or celdas[-1] != txt:
			celdas.append(txt)
	print("CAMINO|%s|%s|%s" % [nivel, d.id, " ".join(celdas)])
	var roja := StandardMaterial3D.new()
	roja.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	roja.albedo_color = Color(1, 0.1, 0.1)
	roja.no_depth_test = true
	var bola := SphereMesh.new()
	bola.radius = 0.09
	bola.height = 0.18
	bola.material = roja
	var puestas: Array = []
	for i in range(0, camino.size(), 2):
		var m := MeshInstance3D.new()
		m.mesh = bola
		root.add_child(m)
		m.global_position = camino[i] + Vector3.UP * 0.2
		puestas.append(m)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 50.0
	var fwd: Vector3 = d.normal
	cam.global_position = (d.centro as Vector3) - fwd * 2.5 + Vector3.UP * 12.0
	cam.look_at((d.centro as Vector3), fwd)
	cam.current = true
	await avanzar(6)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(900, int(900.0 * img.get_height() / img.get_width()))
	img.save_jpg(DIR + "%s_%s_paso.jpg" % [nivel, d.id], 0.9)
	for m in puestas:
		m.queue_free()
	cam.queue_free()


## `detalle=<id>`: los tramos que pasan a cada altura y qué malla corta cada muestra (para entender una medida).
func _detalle(d: Dictionary, fwd: Vector3, lat: Vector3, centro: Vector3, medio: float, tm: TriangleMesh) -> void:
	for h in [0.6, 1.4]:
		var s: float = -medio
		while s <= medio + 0.001:
			var p: Vector3 = centro + lat * s + Vector3.UP * h
			var corta: Array = []
			for m in root.find_children("*", "MeshInstance3D", true, false):
				if m.mesh == null or not m.is_visible_in_tree() or not _vale(m) or _de_personaje(m):
					continue
				var caja: AABB = m.global_transform * m.get_aabb()
				if caja.intersects_segment(p - fwd * LARGO, p + fwd * LARGO) == null:
					continue
				var otro := TriangleMesh.new()
				if not otro.create_from_faces((m.global_transform as Transform3D) * (m.mesh.get_faces() as PackedVector3Array)):
					continue
				var hit: Dictionary = otro.intersect_segment(p - fwd * LARGO, p + fwd * LARGO)
				if not hit.is_empty():
					corta.append("%s/%s@%+.2f" % [m.get_parent().name, m.name, (Vector3(hit.position) - centro).dot(fwd)])
			print("DETALLE|%s|h %.1f|s %+.2f|%s" % [d.id, h, s, ", ".join(corta.slice(0, 5))])
			s += 0.1
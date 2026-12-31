extends Node

## 22/12/2026 · CUESTAS (Pablo: «Prepara los sistemas y el terreno para aprovechar desniveles y rampas»). Terrazas y rampas escritas en el mapa, y lo que hace el peso en ellas.
## Un mapa las lleva así (casillas, los dos extremos incluidos); sin estas líneas no cambia NADA en ningún nivel (`activo` = false):
##   ; desnivel x0 y0 x1 y1 [n]           terraza a +n (1 si no se dice)
##   ; caidas                             (solo hace falta si el mapa no lleva las otras dos) rocas y barriles caen por los bordes de cualquier terraza
##   ; rampa x0 y0 x1 y1 <n|s|e|o> [n]    cuesta que SUBE hacia ese lado, de +n (0) a +n+1, repartida en todas las casillas del rectángulo (2 casillas = 13°, 1 = 24°)
## Terreno: la terraza es una casilla con altura (`Terreno3D.fijar_altura`, como en Terra Fina); la rampa es una casilla de la altura de abajo con el suelo inclinado
## (`Terreno3D.perfil_relieve`), así que se anda sin saltar, los hechizos la siguen y no se puede entrar en ella por el lado alto.
## Dibujo: la tapa y la cuesta llevan el material del suelo; el corte, la roca del acabado de alturas aceptado el 8/12 (`ParedAltura3D`). El decorado y la hierba suben con el suelo.
## Peso: lo redondo (`rodar_3d.gd`) coge velocidad bajando y la pierde subiendo; lo que está en una rampa y se queda sin nada que lo sujete se va cuesta abajo solo
## (barriles y rocas: `_vigilar`). Una roca pequeña sube empujada; la mediana y el bloque, no (`bloque_empujable_3d.gd`).
## Se usa con `preload` (sin class_name). `prueba_test2.gd`: `leer` → `subir_decorado` (antes de los lotes) → `montar` (tras la jugadora).

const Choques = preload("res://nucleo/choques_3d.gd")
const ESCALON: float = 0.25                 ## u: por debajo de esto dos suelos son el mismo (se anda, se rueda y se empuja)
const G: float = 17.4                       ## u/s²: subir un nivel (1,035 u) cuesta 36 (u/s)² y bajarlo los devuelve. Un golpe F (5 u/s) no lo sube; un golpe más una bajada, sí
const PESO_SUBE: int = 1                    ## lo más pesado que ella sube empujando
const T_VIGILAR: float = 0.2
const DIV: int = 4                          ## tiras por casilla de la malla de la cuesta
const DIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]
const LADOS: Dictionary = {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "o": Vector2i(-1, 0)}

static var activo: bool = false
static var caidas: bool = false             ## las rocas y los barriles caen por un borde: con rampas o terrazas en el mapa, o con `; caidas` (terrazas hechas de otra manera)
static var terrazas: Dictionary = {}        ## Vector2i -> niveles
static var limpias: Dictionary = {}             ## casillas sin hierba (`_leer_limpias`)
static var rampas: Dictionary = {}          ## Vector2i -> [hacia dónde sube, u que ha subido en su borde bajo, u en su borde alto, nivel de abajo]
static var _actual: Node = null

var m: Node3D = null
var _t: float = 0.0
var _asentado: bool = false


# ---------------------------------------------------------------------------------------------------------------------
#  Datos
# ---------------------------------------------------------------------------------------------------------------------

## Lee las líneas del mapa `ruta`. true si trae alguna.
static func leer(ruta: String) -> bool:
	limpiar()
	if ruta == "" or not FileAccess.file_exists(ruta):
		return false
	leer_texto(FileAccess.get_file_as_string(ruta))
	return activo


static func leer_texto(texto: String) -> void:
	for linea in texto.split("\n"):
		if not linea.begins_with(";"):
			continue
		var t: PackedStringArray = linea.substr(1).strip_edges().split(" ", false)
		if t.size() > 0 and t[0] == "caidas":
			caidas = true
		if t.size() > 4 and t[0] == "pieza":
			_leer_limpias(t)
		if t.size() < 5 or not (t[0] == "desnivel" or t[0] == "rampa" or t[0] == "limpia"):
			continue
		var r := Rect2i(mini(t[1].to_int(), t[3].to_int()), mini(t[2].to_int(), t[4].to_int()), absi(t[3].to_int() - t[1].to_int()) + 1, absi(t[4].to_int() - t[2].to_int()) + 1)
		if t[0] == "limpia":          # 31/12: `; limpia x0 y0 x1 y1`, casillas sin hierba (una sima en mitad del bosque)
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					limpias[Vector2i(x, y)] = true
		elif t[0] == "desnivel":
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					terrazas[Vector2i(x, y)] = maxi(1, t[5].to_int()) if t.size() > 5 else 1
		elif t.size() > 5 and LADOS.has(t[5]):
			var d: Vector2i = LADOS[t[5]]
			var largo: int = r.size.x if d.x != 0 else r.size.y
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					var k: int = x - r.position.x if d.x > 0 else (r.end.x - 1 - x if d.x < 0 else (y - r.position.y if d.y > 0 else r.end.y - 1 - y))
					rampas[Vector2i(x, y)] = [d, Terreno3D.ALTO_NIVEL * float(k) / float(largo), Terreno3D.ALTO_NIVEL * float(k + 1) / float(largo),
						maxi(0, t[6].to_int()) if t.size() > 6 else 0]
	for c in rampas:
		terrazas.erase(c)
	activo = not (terrazas.is_empty() and rampas.is_empty())
	caidas = caidas or activo


## Casillas de una báscula (`bandeja=`) o de un ascensor de contrapeso y su plato: ahí no crece hierba (asomaba entre los tablones).
static func _leer_limpias(t: PackedStringArray) -> void:
	if t[2] == "ascensor":
		limpias[Vector2i(t[3].to_int(), t[4].to_int())] = true
	for k in t:
		if not (k.begins_with("bandeja=") or (t[2] == "ascensor" and k.begins_with("plato="))):
			continue
		var e: PackedStringArray = k.get_slice("=", 1).split("..")
		var a := Vector2i(e[0].get_slice(",", 0).to_int(), e[0].get_slice(",", 1).to_int())
		var b := Vector2i(e[-1].get_slice(",", 0).to_int(), e[-1].get_slice(",", 1).to_int())
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
				limpias[Vector2i(x, y)] = true


static func limpiar() -> void:
	limpias.clear()
	activo = false
	caidas = false
	terrazas.clear()
	rampas.clear()


static func sin_plantas(c: Vector2i) -> bool:
	return activo and (rampas.has(c) or limpias.has(c))


## ¿Crece hierba en esta casilla? En el suelo llano y en lo alto de una terraza del mapa; no en una cuesta ni en otra altura (22/12: las terrazas salían peladas en mitad del bosque).
static func siembra(c: Vector2i) -> bool:
	return not sin_plantas(c) and (terrazas.has(c) or absf(Terreno3D.y_pies(c) - 1.035) <= 0.01)


static func es_rampa(c: Vector2i) -> bool:
	return rampas.has(c)


## Hacia dónde SUBE la rampa de esta casilla (ZERO si no lo es).
static func subida(c: Vector2i) -> Vector2i:
	return rampas[c][0] if rampas.has(c) else Vector2i.ZERO


## Lo que sube el suelo en `p` por la cuesta, sobre el nivel de su casilla (lo lee `Terreno3D.perfil_relieve`). 0 fuera de las rampas.
static func altura(p: Vector3) -> float:
	var r: Variant = rampas.get(Terreno3D.celda_de(p))
	if r == null:
		return 0.0
	var d: Vector2i = r[0]
	var s: float = Terreno3D.casilla
	var f: float = fposmod(p.x, s) / s if d.x != 0 else fposmod(p.z, s) / s
	if d.x < 0 or d.y < 0:
		f = 1.0 - f
	return lerpf(float(r[1]), float(r[2]), f)


## El suelo en `p`: el de su casilla más la cuesta. En un nivel sin cuestas, `Terreno3D.y_pies`.
static func y_en(p: Vector3) -> float:
	return Terreno3D.y_pies(Terreno3D.celda_de(p)) + altura(p)


static func y_centro(c: Vector2i) -> float:
	return Terreno3D.y_pies(c) + altura(Terreno3D.centro_de(c))


## El suelo de la casilla `c` en el medio de su lado `d`.
static func y_lado(c: Vector2i, d: Vector2i) -> float:
	return Terreno3D.y_pies(c) + altura(Terreno3D.centro_de(c) + Vector3(d.x, 0.0, d.y) * Terreno3D.casilla * 0.499)


## Lo que sube (+) o baja (−) el suelo de golpe al pasar de `desde` a su vecina `c`. Casi 0 = se pasa rodando.
static func escalon(desde: Vector2i, c: Vector2i) -> float:
	var d: Vector2i = c - desde
	return y_lado(c, -d) - y_lado(desde, d)


## Cuánto levanta el mapa el suelo dibujado en `p` (terraza y cuesta). Para la hierba y el decorado; vale antes de fijar las alturas.
static func alza(p: Vector3) -> float:
	var c: Vector2i = Terreno3D.celda_de(p)
	if rampas.has(c):
		return float(rampas[c][3]) * Terreno3D.ALTO_NIVEL + altura(p)
	return float(terrazas.get(c, 0)) * Terreno3D.ALTO_NIVEL


## El nivel de la casilla para buscar camino, en cuartos: entre dos vecinas se pasa andando si no se llevan más de 2 (`Caminos3D`). Así un enemigo sube por la rampa y no por el corte.
static func cuartos(c: Vector2i) -> int:
	if rampas.has(c):
		var r: Array = rampas[c]
		return int(r[3]) * 4 + roundi((float(r[1]) + float(r[2])) * 2.0 / Terreno3D.ALTO_NIVEL)
	return Terreno3D.altura_en(c) * 4


# ---------------------------------------------------------------------------------------------------------------------
#  Montaje
# ---------------------------------------------------------------------------------------------------------------------

## Sube con el suelo lo que la maqueta ya ha colocado a ras: los lotes de decorado, sus sombras de contacto y las piezas sueltas.
static func subir_decorado(maqueta: Node3D) -> void:
	if not activo:
		return
	var lotes: Dictionary = maqueta.get("_lotes")
	for id in lotes:
		lotes[id] = _subidas(lotes[id] as Array)
	var sombras: Array = maqueta.get("_sombras")
	for i in range(sombras.size()):
		var t: Transform3D = sombras[i]
		t.origin.y += alza(t.origin)
		sombras[i] = t
	for n in (maqueta.get("_props") as Node).get_children():
		if n is MultiMeshInstance3D:
			if String(n.name).begins_with("rc_"):
				_subir_losas((n as MultiMeshInstance3D).multimesh)
		elif n is Node3D and _es_cascote(n as Node3D):
			n.queue_free()          # rodando por la terraza, una caja de adorno (no choca) parece que va a parar el barril
		elif n is Node3D:
			(n as Node3D).position.y += alza((n as Node3D).position)


## Ruinas: caja, cascote o piedra suelta del vestido (`paredes_stylescape.adornos_suelo`) en una terraza o una rampa.
static func _es_cascote(n: Node3D) -> bool:
	var id: String = n.scene_file_path.get_file()
	if not (id.begins_with("ss_crate") or id.begins_with("ss_rubble") or id.begins_with("ss_stone")):
		return false
	var c: Vector2i = Terreno3D.celda_de(n.position)
	return rampas.has(c) or terrazas.has(c)


## Ruinas: las losas del pack (una por casilla, `RuinasCompletas._losas_por_lotes`) suben a su terraza o se tumban sobre su cuesta. Se inclinan sin estirarse en planta: el dibujo casa con el del llano.
static func _subir_losas(mm: MultiMesh) -> void:
	for i in mm.instance_count:
		var t: Transform3D = mm.get_instance_transform(i)
		var c: Vector2i = Terreno3D.celda_de(t.origin)
		if not rampas.has(c) and not terrazas.has(c):
			continue
		var y: float = alza(t.origin)
		if rampas.has(c):
			var d: Vector2i = rampas[c][0]
			var pend: float = (float(rampas[c][2]) - float(rampas[c][1])) / Terreno3D.casilla
			t.basis = Basis(Vector3(1.0, float(d.x) * pend, 0.0), Vector3.UP, Vector3(0.0, float(d.y) * pend, 1.0)) * t.basis
		t.origin.y += y
		mm.set_instance_transform(i, t)


static func _subidas(ts: Array) -> Array:
	for i in range(ts.size()):
		var t: Transform3D = ts[i]
		t.origin.y += alza(t.origin)
		ts[i] = t
	return ts


## Fija las alturas del nivel y dibuja el terreno. Después de `Jugador3D.montar` (que reinicia `Terreno3D`) y antes de que se coloquen los puzles.
static func montar(maqueta: Node3D) -> Node:
	if not activo:
		return null
	var n: Node = (load("res://mundo/cuestas_3d.gd") as GDScript).new()
	n.name = "Cuestas"
	n.set("m", maqueta)
	_actual = n
	maqueta.add_child(n)
	n.call("_construir")
	return n


func _exit_tree() -> void:
	if _actual != self:
		return                                   # ya hay otro nivel montado
	_actual = null
	Terreno3D.perfil_relieve = Callable()
	Terreno3D.terrazas_suelo = {}
	Jugador3D.tope_niveles_nivel = 0
	limpiar()


func _construir() -> void:
	var tope: int = 1
	for c in terrazas:
		Terreno3D.fijar_altura(c, int(terrazas[c]))
		tope = maxi(tope, int(terrazas[c]))
	for c in rampas:
		if int(rampas[c][3]) > 0:
			Terreno3D.fijar_altura(c, int(rampas[c][3]))
		tope = maxi(tope, int(rampas[c][3]) + 1)
	Jugador3D.tope_niveles_nivel = tope
	Jugador3D.sube_saltando_nivel = false
	Terreno3D.perfil_relieve = altura
	var suelos: Dictionary = terrazas.duplicate()
	for c in rampas:
		if int(rampas[c][3]) > 0:
			suelos[c] = int(rampas[c][3])
	Terreno3D.terrazas_suelo = suelos
	_dibujar()
	var j: Node3D = m.get("_jugador") as Node3D
	if j != null:
		j.position.y += alza(j.position)


# ---------------------------------------------------------------------------------------------------------------------
#  Peso en la cuesta
# ---------------------------------------------------------------------------------------------------------------------

## La mancha redonda de debajo de los pies, tumbada sobre la cuesta (plana, media mancha se hundía en ella).
func _inclinar_sombras() -> void:
	var quienes: Array = get_tree().get_nodes_in_group("combate3d")
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	if lz != null and lz.get("jugador") != null:
		quienes.append(lz.get("jugador"))
	for q in quienes:
		if not is_instance_valid(q) or not is_instance_valid(q.get("pj")):
			continue
		var s: Variant = (q.get("pj") as Node).get("_sombra")
		if not is_instance_valid(s):
			continue
		var mancha: Node3D = s as Node3D
		var c: Vector2i = Terreno3D.celda_de(mancha.global_position)
		var en_cuesta: bool = rampas.has(c)
		if not en_cuesta and not mancha.has_meta("cuesta"):
			continue
		var n := Vector3.UP
		if en_cuesta:
			var pend: float = (float(rampas[c][2]) - float(rampas[c][1])) / Terreno3D.casilla
			n = Vector3(-float(subida(c).x) * pend, 1.0, -float(subida(c).y) * pend).normalized()
			mancha.set_meta("cuesta", true)
		else:
			mancha.remove_meta("cuesta")
		mancha.global_basis = Basis(Quaternion(Vector3.UP, n)) * Basis.from_scale(mancha.global_basis.get_scale())


## El margen de la sombra del sol está puesto para suelo llano: en una cuesta la sombra de la jugadora salía agujereada. Con menos margen, entera (medido: sin manchas en lo llano).
func _afinar_sol() -> void:
	for n in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		var sol := n as DirectionalLight3D
		if sol.shadow_enabled:
			sol.shadow_bias = minf(sol.shadow_bias, 0.02)
			sol.shadow_normal_bias = minf(sol.shadow_normal_bias, 0.6)


func _process(delta: float) -> void:
	_inclinar_sombras()
	_t -= delta
	if _t > 0.0:
		return
	_t = T_VIGILAR
	if not _asentado:
		_asentado = true
		_afinar_sol()
		_asentar()
	_vigilar()


## Lo que el nivel ha puesto en una rampa (un seto, un jarrón) nace a la altura de su casilla, hundido en la cuesta: se sube a la del suelo inclinado.
func _asentar() -> void:
	for grupo in ["reactivo3d", "rompible"]:
		for n in get_tree().get_nodes_in_group(grupo):
			var n3 := n as Node3D
			if n3 == null or not rampas.has(Terreno3D.celda_de(n3.global_position)):
				continue
			var c: Vector2i = Terreno3D.celda_de(n3.global_position)
			if absf(n3.global_position.y - Terreno3D.y_pies(c)) < 0.05:
				n3.global_position.y = y_centro(c)
	# Los enemigos nacen a ras del suelo de abajo y, dormidos por lejanía, no subían a su terraza hasta despertar.
	for n in get_tree().get_nodes_in_group("combate3d"):
		var e := n as Combate3D
		if e != null and not e.muerto and (terrazas.has(Terreno3D.celda_de(e.position)) or rampas.has(Terreno3D.celda_de(e.position))):
			e.position.y = maxf(e.position.y, y_en(e.position))


## Lo que está parado en una rampa se va cuesta abajo en cuanto no tiene nada delante que lo sujete.
func _vigilar() -> void:
	for n in get_tree().get_nodes_in_group("barriles_polvora"):
		var b := n as Barril3D
		if b == null or not is_instance_valid(b) or b.explotado or b.en_brazos or b._sin_celda or not rampas.has(b.celda):
			continue
		(load("res://objetos/rodar_3d.gd") as GDScript).call("soltar", b, -subida(b.celda))
	for n in get_tree().get_nodes_in_group("empujable"):
		var r := n as BloqueEmpujable3D
		if r != null and is_instance_valid(r) and not r.moviendo and rampas.has(r.celda) and not _calzada(r.celda - subida(r.celda)):
			r.empujar(-subida(r.celda))


## Un jarrón o una caja enteros sujetan una roca parada (empujándola sí los rompe: `Choques.ROMPE`).
func _calzada(c: Vector2i) -> bool:
	for n in get_tree().get_nodes_in_group("rompible"):
		if n is Rompible3D and is_instance_valid(n) and not (n as Rompible3D).roto_ya and not (n as Rompible3D).en_brazos and (n as Rompible3D).celda == c:
			return true
	return false


# ---------------------------------------------------------------------------------------------------------------------
#  Dibujo
# ---------------------------------------------------------------------------------------------------------------------

## Los cortes del terreno: el lado de una casilla alta que da a una vecina más baja. El borde alto de una rampa no es un corte.
static func bordes() -> Array:
	var res: Array = []
	for c in terrazas:
		for v in DIRS:
			var q: Vector2i = (c as Vector2i) + v
			var n: int = int(terrazas[c])
			var nq: int = int(rampas[q][3]) if rampas.has(q) else int(terrazas.get(q, 0))
			if not Terreno3D.en_mapa(q) or nq >= n:
				continue
			if rampas.has(q) and subida(q) == -v and nq == n - 1 and float(rampas[q][2]) > Terreno3D.ALTO_NIVEL - 0.01:
				continue
			res.append({"c": c, "v": v, "y_alto": Terreno3D.alto_suelo + float(n) * Terreno3D.ALTO_NIVEL, "y_bajo": Terreno3D.alto_suelo + float(nq) * Terreno3D.ALTO_NIVEL})
	return res


func _dibujar() -> void:
	var s: float = Terreno3D.casilla
	var mat: Material = m.get("_mat_suelo") as Material
	var lados: Array = bordes()
	var salientes: Dictionary = {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in ContornoAltura.esquinas(lados, s):
		if String(e["tipo"]) == "saliente":
			if not salientes.has(e["celda"]):
				salientes[e["celda"]] = []
			(salientes[e["celda"]] as Array).append(e)
		else:                                    # rincón: un parche de tapa sobre la casilla baja, hasta la pared redondeada
			var arco: PackedVector2Array = e["arco"]
			var y: float = float(e["y_alto"])
			for i in arco.size() - 1:
				_tri(st, _v3(e["vertice"], y), _v3(arco[i], y), _v3(arco[i + 1], y))
	for c in terrazas:
		_tapa(st, c, Terreno3D.alto_suelo + float(terrazas[c]) * Terreno3D.ALTO_NIVEL, salientes.get(c, []))
	for c in rampas:
		_cuesta(st, c)
	_malla("Tapa", st, mat)
	var estilo: String = str(m.get("estilo"))        # str(): un mundo sin `estilo` da null y String(null) revienta
	var pared := ParedAltura3D.new()
	pared.name = "Pared"
	add_child(pared)
	pared.construir(lados, estilo if estilo in ParedAltura3D.BIOMAS else "bosque", mat, Terreno3D.alto_suelo, Terreno3D.ALTO_NIVEL, s)
	if estilo == "ruinas":
		_piedra_de_ruina(pared)
	var st_flanco := SurfaceTool.new()
	st_flanco.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in rampas:
		_flancos(st_flanco, c)
		_piedras_de_flanco(pared, c)
	_malla("Flancos", st_flanco, pared.mat_pared)


## Con la luz de las ruinas, el ladrillo del corte salía casi blanco y liso, y los sillares, pardos: aquí van con el gris de los muros de la sala.
static func _piedra_de_ruina(pared: ParedAltura3D) -> void:
	pared.mat_pared.set_shader_parameter("tinte", Vector3(0.48, 0.54, 0.84))
	pared.mat_pared.set_shader_parameter("contraste", 3.4)
	pared.mat_pared.set_shader_parameter("musgo", 0.08)
	pared.mat_pieza.set_shader_parameter("tinte", Vector3(1.10, 1.18, 1.22))


func _malla(nombre: String, st: SurfaceTool, mat: Material) -> void:
	var malla: ArrayMesh = st.commit()
	if malla.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = malla
	mi.material_override = mat
	add_child(mi)


static func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Un triángulo que mira hacia arriba (o hacia `n`), con el color y los UV2 que el material del suelo entiende como «esta casilla».
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3 = Vector3.UP, colores: Array = []) -> void:
	var vs: Array = [a, b, c]
	var cs: Array = colores if colores.size() == 3 else [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)]
	if (b - a).cross(c - a).dot(n) > 0.0:
		vs = [a, c, b]
		cs = [cs[0], cs[2], cs[1]]
	for k in 3:
		st.set_color(cs[k])
		st.set_normal(n)
		st.add_vertex(vs[k])


## La tapa de una casilla de terraza: por cuadrantes, para quitar la punta de las esquinas redondeadas.
func _tapa(st: SurfaceTool, c: Vector2i, y: float, arcos: Array) -> void:
	var s: float = Terreno3D.casilla
	var o := Vector2(c) * s
	var centro: Vector2 = o + Vector2.ONE * s * 0.5
	for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var v: Vector2 = o + (q as Vector2) * s
		var lista: Array[Vector2] = [Vector2(centro.x, v.y), v, Vector2(v.x, centro.y)]
		for e in arcos:
			if (e["vertice"] as Vector2).distance_to(v) > 0.01:
				continue
			var arco: PackedVector2Array = (e["arco"] as PackedVector2Array).duplicate()
			if absf(arco[0].y - v.y) > 0.01:         # el arco tiene que empezar en el lado horizontal
				arco.reverse()
			lista = [Vector2(centro.x, v.y)]
			for p in arco:
				lista.append(p)
			lista.append(Vector2(v.x, centro.y))
		for i in lista.size() - 1:
			_tri(st, _v3(centro, y), _v3(lista[i], y), _v3(lista[i + 1], y))


## El plano inclinado de una casilla de rampa.
func _cuesta(st: SurfaceTool, c: Vector2i) -> void:
	var s: float = Terreno3D.casilla
	var o := Vector3(float(c.x) * s, 0.0, float(c.y) * s)
	var base: float = Terreno3D.alto_suelo + float(rampas[c][3]) * Terreno3D.ALTO_NIVEL
	var d: Vector2i = rampas[c][0]
	var pend: float = (float(rampas[c][2]) - float(rampas[c][1])) / s
	var n: Vector3 = Vector3(-float(d.x) * pend, 1.0, -float(d.y) * pend).normalized()
	for i in DIV:
		for j in DIV:
			var ps: Array = []
			for q in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				var f: Vector2 = (q as Vector2) / float(DIV)
				ps.append(o + Vector3(f.x * s, base + _y_local(c, f), f.y * s))
			_tri(st, ps[0], ps[1], ps[2], n)
			_tri(st, ps[0], ps[2], ps[3], n)


## Lo que ha subido la cuesta en el punto `f` (0…1, 0…1) de la casilla.
static func _y_local(c: Vector2i, f: Vector2) -> float:
	var d: Vector2i = rampas[c][0]
	var k: float = f.x if d.x != 0 else f.y
	return lerpf(float(rampas[c][1]), float(rampas[c][2]), 1.0 - k if d.x < 0 or d.y < 0 else k)


## Piedras sueltas al pie de los costados: tapan el filo de la cuña, como los bolos de las paredes de alrededor.
func _piedras_de_flanco(pared: ParedAltura3D, c: Vector2i) -> void:
	var s: float = Terreno3D.casilla
	var base: float = Terreno3D.alto_suelo + float(rampas[c][3]) * Terreno3D.ALTO_NIVEL
	for v in DIRS:
		var q: Vector2i = c + v
		if absi(v.x) == absi(subida(c).x) or not Terreno3D.en_mapa(q) or terrazas.has(q) or rampas.has(q):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = absi(c.x * 73856093 ^ c.y * 19349663 ^ (v.x + 2) * 83492791 ^ (v.y + 2) * 2654435)
		var alto: float = (float(rampas[c][1]) + float(rampas[c][2])) * 0.5
		var fraga: bool = m.get("nivel")=="Bosque01Prototipo01"
		var cuantos := 5 if fraga else 2
		for k in cuantos:
			var p: Node3D = pared._pieza(ParedAltura3D.BOLOS[rng.randi() % ParedAltura3D.BOLOS.size()])
			if p == null:
				return
			var largo: float = (float(k) + rng.randf_range(0.2, 0.8)) / float(cuantos) - 0.5
			p.position = Vector3((float(c.x) + 0.5) * s, base - 0.05, (float(c.y) + 0.5) * s) + Vector3(v.x, 0.0, v.y) * (s * 0.5 + rng.randf_range(0.1, 0.28)) + Vector3(subida(c).x, 0.0, subida(c).y) * largo * s
			p.rotation.y = rng.randf() * TAU
			p.scale = Vector3.ONE * lerpf(0.28, 0.62, clampf(alto / Terreno3D.ALTO_NIVEL, 0.0, 1.0)) * rng.randf_range(0.85, 1.15)
			if fraga:
				var h := lerpf(float(rampas[c][1]),float(rampas[c][2]),largo+0.5)
				p.scale *= 1.2 + clampf(h,0,1)*1.1
				p.position += Vector3(v.x,0,v.y)*h*0.18
				p.rotation.z = rng.randf_range(-0.2,0.2)



## Los costados de la rampa que quedan al aire: roca hasta el suelo de al lado.
func _flancos(st: SurfaceTool, c: Vector2i) -> void:
	var s: float = Terreno3D.casilla
	var base: float = Terreno3D.alto_suelo + float(rampas[c][3]) * Terreno3D.ALTO_NIVEL
	for v in DIRS:
		if v == -subida(c):
			continue
		var q: Vector2i = c + v
		if not Terreno3D.en_mapa(q) or terrazas.has(q) or (rampas.has(q) and absf(escalon(c, q)) < 0.01):
			continue
		var t := Vector2(-v.y, v.x)
		var medio: Vector2 = Vector2(0.5, 0.5) + Vector2(v) * 0.5
		var n := Vector3(v.x, 0.0, v.y)
		for i in DIV:
			var fa: Vector2 = medio + t * (float(i) / DIV - 0.5)
			var fb: Vector2 = medio + t * (float(i + 1) / DIV - 0.5)
			var ya: float = _y_local(c, fa)
			var yb: float = _y_local(c, fb)
			var pa: Vector2 = (Vector2(c) + fa) * s
			var pb: Vector2 = (Vector2(c) + fb) * s
			if m.get("nivel") == "Bosque01Prototipo01":
				# Talud irregular, enrasado con el perfil superior. El borde físico sigue en la cresta.
				var exterior := Vector2(v)
				var aan := pa + exterior * minf(0.60,ya*0.64)*(0.79+0.14*sin(pa.x*4.2+pa.y*3.1))
				var bbn := pb + exterior * minf(0.60,yb*0.64)*(0.79+0.14*sin(pb.x*4.2+pb.y*3.1))
				var normal := (n+Vector3.UP*0.54).normalized()
				_tri(st,_v3(aan,base-0.025),_v3(bbn,base-0.025),_v3(pb,base+yb),normal,[Color.BLACK,Color.BLACK,Color.RED])
				_tri(st,_v3(aan,base-0.025),_v3(pb,base+yb),_v3(pa,base+ya),normal,[Color.BLACK,Color.RED,Color.RED])
			var arriba := Color(1, 0, 0)
			var abajo := Color(0, 0, 0)
			_tri(st, _v3(pa, base), _v3(pb, base), _v3(pb, base + yb), n, [abajo, abajo, arriba])
			_tri(st, _v3(pa, base), _v3(pb, base + yb), _v3(pa, base + ya), n, [abajo, arriba, arriba])

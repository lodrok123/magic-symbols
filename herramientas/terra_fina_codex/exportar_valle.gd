extends RefCounted
## Recoge de la maqueta de Codex (la zona 0 ya construida, sin juntar) TODO el valle y lo guarda en res://arte/terra_fina_pueblo/valle_*.scn,
## mide dónde puede estar Mid (valle_suelo.res) y escribe el mapa de letras del nivel. NO se lanza solo: lo llama la copia parcheada de
## `valle.gd` que escribe `exportar_valle.py`. Todo queda en las coordenadas de la maqueta; el nivel escala la raíz a 1/2,2.
##
## El suelo se mide con la cápsula de la maqueta (`apoyo_vi`), por inundación en una rejilla de 0,25 m desde la puerta de la ciudad y la
## entrada sur, pasando de un nodo al vecino con los subpasos de `andar_vi` y sin deslizar.

## Puertas, ventanas, balcones y demás piezas de Meshy que van en lugar de las cajas de la maqueta.
const PiezasMeshy := preload("res://herramientas/terra_fina_codex/piezas_meshy.gd")
const CARPETA := "res://arte/terra_fina_pueblo/"
const MAPA := "res://mundo/datos_nivel/mapas/TerraFinaValle.txt"
const NOMBRES: Array[String] = ["aldea", "naturaleza", "titan", "horizonte"]
## La maqueta va a 1/2,2 y la casilla del juego mide 2,3 u.
const ESCALA := 1.0 / 2.2
const CASILLA := 2.3
## Tamaño de los trozos en que se junta (para que la cámara descarte lo que no ve).
const TROZO := 14.0
## Una malla con estos triángulos o más, repetida 3 veces o más, va instanciada (MultiMesh) en vez de copiada.
const TRIS_INSTANCIA := 200
const VECES_INSTANCIA := 3
## Rejilla del suelo (maqueta).
const PASO := 0.25
const X0 := -37.0
const Z0 := -21.0
const ANCHO := 297          ## hasta x = 37
const FONDO := 185          ## hasta z = 25
const SEMILLAS: Array[Vector2] = [Vector2(19.0, 15.0), Vector2(4.0, 17.8)]
const INICIO := Vector2(4.0, 17.8)
const NADA := -1000.0
## Entre dos vecinos con más salto que este se comprueba que de verdad se pase andando: si no, es un borde.
const CORTE := 0.3
const PLANTAS: Array[String] = ["arbol", "arbusto", "helecho", "flores", "hierba", "planta", "musgo", "juncos", "nenufar", "sauce", "roca", "raices", "Risco", "setas"]

var _app: Object
var _materiales: Dictionary = {}        ## [material, suelta] -> material propio
var _por_clave: Dictionary = {}
var _piezas: Dictionary = {}            ## [destino, tapa, malla, superficie, material, sombra] -> Array de {t, caja}
var _lotes: Dictionary = {}             ## [destino, tapa] -> {[material, sombra, trozo] -> lote}
var _raices: Dictionary = {}
var _tapas_nodos: Dictionary = {}
var _cuenta: Dictionary = {}
var _tris_fuente: Dictionary = {}


func exportar(app: Object, world: Node3D) -> void:
	_app = app
	for i in 4:
		await app.physics_frame
	var suelo := _medir_suelo()
	if suelo.is_empty():
		return
	_guardar_suelo(suelo)
	_escribir_mapa(suelo)
	if OS.has_environment("TF_SOLO_SUELO"):
		print("EXPORTADO_VALLE")
		return
	app.spores()
	for nombre in NOMBRES:
		var r := Node3D.new()
		r.name = "Valle" + nombre.capitalize()
		_raices[nombre] = r
	for hijo in world.get_children():
		_recoger(hijo, Transform3D.IDENTITY, "", false)
	_repartir()
	for clave in _lotes:
		var nombre: String = clave[0]
		var raiz: Node3D = _raices[nombre]
		_montar(_lotes[clave], _donde(nombre, clave[1]), raiz)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA))
	for nombre in NOMBRES:
		var raiz: Node3D = _raices[nombre]
		var escena := PackedScene.new()
		var err := escena.pack(raiz)
		var ruta: String = CARPETA + "valle_" + nombre + ".scn"
		if err == OK:
			err = ResourceSaver.save(escena, ruta, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			push_error("No se pudo guardar " + ruta + ": " + error_string(err))
			return
		print("GUARDADO ", ruta, " · ", _medir(raiz), " · ", "%.2f MB" % (float(FileAccess.open(ruta, FileAccess.READ).get_length()) / 1048576.0))
	print("piezas: ", _cuenta, " · materiales: ", _por_clave.size())
	PiezasMeshy.imprimir()
	for r in _raices.values():
		(r as Node).free()
	print("EXPORTADO_VALLE")


# ---------------------------------------------------------------- suelo

func _es_rio(x: float, z: float) -> bool:
	if _app.bank_range(x, z) >= -0.1:
		return false
	var en_puente := absf(x + 8.0) < 3.8 and (absf(z - 1.0) < 2.33 or absf(z - 16.0) < 2.33)
	return not en_puente


func _xz(n: Vector2i) -> Vector2:
	return Vector2(X0 + n.x * PASO, Z0 + n.y * PASO)


func _nodo(p: Vector2) -> Vector2i:
	return Vector2i(roundi((p.x - X0) / PASO), roundi((p.y - Z0) / PASO))


func _medir_suelo() -> Dictionary:
	var altura: Dictionary = {}          ## Vector2i -> y del apoyo
	var cola: Array[Vector2i] = []
	for s: Vector2 in SEMILLAS:
		var n := _nodo(s)
		var p := _xz(n)
		var q: Vector3 = _app.asentar_vi(Vector3(p.x, _app.grade(p.x, p.y), p.y), 1.1, 0.86, 1.1)
		if not q.is_finite():
			push_error("La semilla %s no tiene apoyo: la física no responde" % s)
			return {}
		n = _nodo(Vector2(q.x, q.z))
		var p2 := _xz(n)
		var q2: Vector3 = _app.apoyo_vi(Vector3(p2.x, q.y, p2.y))
		print("semilla ", s, " apoyo ", q, " -> nodo ", p2, " ", q2)
		if q2.is_finite() and not altura.has(n):
			altura[n] = q2.y
			cola.append(n)
	var dobles: Dictionary = {}
	var rio := 0
	var i := 0
	var t0 := Time.get_ticks_msec()
	while i < cola.size():
		var a := cola[i]
		i += 1
		var pa := _xz(a)
		var origen := Vector3(pa.x, altura[a], pa.y)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var b := a + d
			if b.x < 0 or b.y < 0 or b.x >= ANCHO or b.y >= FONDO:
				continue
			var pb := _xz(b)
			if _es_rio(pb.x, pb.y):
				rio += 1
				continue
			if altura.has(b) and absf(float(altura[b]) - origen.y) <= 0.5:
				continue
			var q: Vector3 = _app.andar_vi(origen, Vector3(pb.x - pa.x, 0.0, pb.y - pa.y), false)
			if absf(q.x - pb.x) > 0.002 or absf(q.z - pb.y) > 0.002:
				continue
			if altura.has(b):
				if absf(float(altura[b]) - q.y) > 0.5:
					dobles[b] = [altura[b], q.y]
				continue
			altura[b] = q.y
			cola.append(b)
	print("inundación: %d nodos en %d ms · %d intentos al río excluidos · %d sitios a dos alturas" % [altura.size(), Time.get_ticks_msec() - t0, rio, dobles.size()])
	var lista := dobles.keys()
	for k in mini(lista.size(), 12):
		print("  dos alturas en ", _xz(lista[k]), ": ", dobles[lista[k]])
	_contar_dobles(lista)

	# Los cortes: dos vecinos pisables a distinta cota entre los que no se puede andar (se está arriba de un borde y abajo, al pie) no se
	# pueden unir con una pendiente. Se quita el de arriba.
	var fuera: Dictionary = {}
	for n: Vector2i in altura:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
			var v := n + d
			if altura.has(v) and absf(float(altura[n]) - float(altura[v])) > CORTE and not _anda(altura, n, v) and not _anda(altura, v, n):
				fuera[n if float(altura[n]) > float(altura[v]) else v] = true
	var quitados := fuera.size()
	for n: Vector2i in fuera:
		altura.erase(n)
	# Y lo que se quede descolgado.
	var unidos: Dictionary = {}
	var semilla := _nodo(INICIO)
	if not altura.has(semilla):
		push_error("La entrada sur no es pisable")
		return {}
	unidos[semilla] = altura[semilla]
	var cola2: Array[Vector2i] = [semilla]
	i = 0
	while i < cola2.size():
		var a := cola2[i]
		i += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var b := a + d
			if altura.has(b) and not unidos.has(b) and (absf(float(altura[b]) - float(altura[a])) <= CORTE or _anda(altura, a, b) or _anda(altura, b, a)):
				unidos[b] = altura[b]
				cola2.append(b)
	print("cortes de borde: %d nodos quitados · descolgados: %d · quedan %d" % [quitados, altura.size() - unidos.size(), unidos.size()])
	var sueltos: Dictionary = {}
	for n: Vector2i in altura:
		if not unidos.has(n):
			var k := Vector2i(floori(_xz(n).x / 6.0), floori(_xz(n).y / 6.0))
			sueltos[k] = int(sueltos.get(k, 0)) + 1
	for k: Vector2i in sueltos:
		if int(sueltos[k]) > 40:
			print("  descolgado cerca de x=%d z=%d: %d nodos" % [k.x * 6 + 3, k.y * 6 + 3, sueltos[k]])
	return unidos


## ¿Se llega andando del nodo `a` al `b` (vecinos)?
func _anda(altura: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	var pa := _xz(a)
	var pb := _xz(b)
	var q: Vector3 = _app.andar_vi(Vector3(pa.x, altura[a], pa.y), Vector3(pb.x - pa.x, 0.0, pb.y - pa.y), false)
	return absf(q.x - pb.x) < 0.002 and absf(q.z - pb.y) < 0.002 and absf(q.y - float(altura[b])) < 0.2


func _contar_dobles(lista: Array) -> void:
	var zonas: Dictionary = {}
	for n: Vector2i in lista:
		var k := Vector2i(floori(_xz(n).x / 4.0), floori(_xz(n).y / 4.0))
		zonas[k] = int(zonas.get(k, 0)) + 1
	for k: Vector2i in zonas:
		print("  dos alturas cerca de x=%d z=%d: %d nodos" % [k.x * 4 + 2, k.y * 4 + 2, zonas[k]])


func _caja_suelo(suelo: Dictionary) -> Array:
	var lo := Vector2(1e9, 1e9)
	var hi := -lo
	var ymin := 1e9
	var ymax := -1e9
	for n: Vector2i in suelo:
		lo = lo.min(_xz(n))
		hi = hi.max(_xz(n))
		ymin = minf(ymin, suelo[n])
		ymax = maxf(ymax, suelo[n])
	return [lo, hi, ymin, ymax]


## Dónde cae en el juego el (0, 0) de la maqueta, y el lado del mapa: lo pisable, centrado, con una casilla de orla.
func _encaje(suelo: Dictionary) -> Array:
	var caja := _caja_suelo(suelo)
	var lo: Vector2 = caja[0]
	var hi: Vector2 = caja[1]
	var tam := (hi - lo) * ESCALA
	var lado := ceili(maxf(tam.x, tam.y) / CASILLA) + 3
	var origen := Vector2(lado * CASILLA, lado * CASILLA) * 0.5 - (lo + hi) * 0.5 * ESCALA
	return [origen, lado]


func _guardar_suelo(suelo: Dictionary) -> void:
	var caja := _caja_suelo(suelo)
	var alturas := PackedFloat32Array()
	alturas.resize(ANCHO * FONDO)
	alturas.fill(NADA)
	for n: Vector2i in suelo:
		alturas[n.y * ANCHO + n.x] = float(suelo[n]) - 0.006      # la cápsula apoya 6 mm por encima
	var res := Resource.new()
	res.set_meta("x0", X0)
	res.set_meta("z0", Z0)
	res.set_meta("paso", PASO)
	res.set_meta("ancho", ANCHO)
	res.set_meta("fondo", FONDO)
	res.set_meta("alturas", alturas)
	res.set_meta("minima", float(caja[2]) - 0.006)
	res.set_meta("origen", _encaje(suelo)[0])
	var err := ResourceSaver.save(res, CARPETA + "valle_suelo.res", ResourceSaver.FLAG_COMPRESS)
	print("SUELO: %d nodos pisables · x %.2f..%.2f · z %.2f..%.2f · cota %.3f..%.3f · guardado %s" % [suelo.size(), caja[0].x, caja[1].x,
		caja[0].y, caja[1].y, caja[2], caja[3], error_string(err)])
	_plano(suelo, caja)


## Plano a 1 m: la cota en cifras (0-9, A = 10, B = 11…); punto = no se pisa.
func _plano(suelo: Dictionary, caja: Array) -> void:
	var lo: Vector2 = caja[0]
	var hi: Vector2 = caja[1]
	print("PLANO (1 m; la cifra es la cota; norte arriba; x de %d a %d)" % [floori(lo.x), ceili(hi.x)])
	var por_metro: Dictionary = {}
	for n: Vector2i in suelo:
		var p := _xz(n)
		var k := Vector2i(roundi(p.x), roundi(p.y))
		por_metro[k] = maxf(float(por_metro.get(k, -10.0)), float(suelo[n]))
	for z in range(floori(lo.y), ceili(hi.y) + 1):
		var fila := ""
		for x in range(floori(lo.x), ceili(hi.x) + 1):
			var k := Vector2i(x, z)
			if por_metro.has(k):
				fila += "0123456789ABCDEF"[clampi(roundi(por_metro[k]), 0, 15)]
			else:
				fila += "."
		print("z %4d  %s" % [z, fila])


func _escribir_mapa(suelo: Dictionary) -> void:
	var encaje := _encaje(suelo)
	var origen: Vector2 = encaje[0]
	var lado: int = encaje[1]
	var filas: Array[PackedByteArray] = []
	for y in lado:
		var f := PackedByteArray()
		f.resize(lado)
		f.fill("#".unicode_at(0))
		filas.append(f)
	for n: Vector2i in suelo:
		var m := origen + _xz(n) * ESCALA
		for dx: float in [-0.35, 0.0, 0.35]:
			for dz: float in [-0.35, 0.0, 0.35]:
				var c := Vector2i(floori((m.x + dx) / CASILLA), floori((m.y + dz) / CASILLA))
				if c.x >= 0 and c.y >= 0 and c.x < lado and c.y < lado:
					filas[c.y][c.x] = "R".unicode_at(0)
	var casilla := func(p: Vector2) -> Vector2i:
		var m := origen + p * ESCALA
		return Vector2i(floori(m.x / CASILLA), floori(m.y / CASILLA))
	var s: Vector2i = casilla.call(INICIO)
	filas[s.y][s.x] = "S".unicode_at(0)
	# La puerta de la ciudad y la llegada desde ella (lo afina el guion del nivel).
	var puerta: Vector2i = casilla.call(Vector2(19.0, 14.0))
	var llegada: Vector2i = casilla.call(Vector2(19.0, 15.0))
	var texto := PackedStringArray([
		"; Terra Fina, el valle de Giamonios (la zona exterior de la maqueta de Codex). Escena: escenas/PrototipoTerraFinaValle.tscn.",
		"; ESCRITO POR herramientas/terra_fina_codex/exportar_valle.gd: no lo edites a mano.",
		"; Solo dice lo PISABLE: R = suelo, S = la jugadora, # = fuera. Las casillas sobran a propósito: dónde se para Mid lo dicen",
		"; la rejilla medida (arte/terra_fina_pueblo/valle_suelo.res) y sus barreras (escenas/terra_fina_valle.gd).",
		"; material 0,0..%d,%d roca" % [lado - 1, lado - 1],
		"; La bajada a la Mourindade (casa-cantera del sureste; con E también vale). Sale al marco «Subida a Terra Fina» de la plaza.",
		"; pieza ciudad entrada %d %d mira=s" % [llegada.x, llegada.y],
		"; pieza a_ciudad salida %d %d a=TerraFinaPlaza:valle modo=usar celdas=%d,%d marca=no alcance=1.6" % [puerta.x, puerta.y, puerta.x, puerta.y],
	])
	for f in filas:
		texto.append(f.get_string_from_ascii())
	var archivo := FileAccess.open(MAPA, FileAccess.WRITE)
	archivo.store_string("\n".join(texto) + "\n")
	archivo.close()
	print("MAPA: %d x %d · origen %s · inicio %s · puerta %s · llegada %s" % [lado, lado, origen, s, puerta, llegada])
	for f in filas:
		print("  ", f.get_string_from_ascii())


# ---------------------------------------------------------------- geometría

func _destino(n: MeshInstance3D, caja: AABB, material: Material, titan: bool) -> String:
	if titan:
		return "titan"
	var c := caja.get_center()
	if absf(c.x) > 34.0 or c.z < -30.0:
		return "horizonte"
	var id := String(n.get_meta("asset_vi", ""))
	for p in PLANTAS:
		if p in id:
			return "naturaleza"
	if material != null and (material == _app.water or material == _app.rushing):
		return "naturaleza"
	return "aldea"


func _donde(nombre: String, tapa: bool) -> Node3D:
	var raiz: Node3D = _raices[nombre]
	if not tapa:
		return raiz
	if not _tapas_nodos.has(nombre):
		var t := Node3D.new()
		t.name = "Tapas"
		raiz.add_child(t)
		t.owner = raiz
		_tapas_nodos[nombre] = t
	return _tapas_nodos[nombre]


func _recoger(nodo: Node, padre: Transform3D, valle: String, tapa: bool) -> void:
	if not (nodo is Node3D):
		return
	var n3 := nodo as Node3D
	var t: Transform3D = padre * n3.transform
	tapa = tapa or nodo in _app.hideables or nodo.has_meta("grupo_vi")
	if nodo.has_meta("valle"):
		valle = String(nodo.get_meta("valle"))
	if nodo.scene_file_path.begins_with("res://arte/modelos/"):
		var npc := (load(nodo.scene_file_path) as PackedScene).instantiate() as Node3D
		var donde: Node3D = _raices["aldea"]
		npc.name = "Vecino_%d" % donde.get_child_count()
		npc.transform = t
		donde.add_child(npc)
		npc.owner = donde
		_cuenta["vecinos"] = int(_cuenta.get("vecinos", 0)) + 1
		return
	if not n3.visible:
		return
	if nodo.has_meta("pieza_meshy"):
		PiezasMeshy.colocar(n3, t, _donde("aldea", tapa), _raices["aldea"] if tapa else null)
		return
	if nodo is OmniLight3D:
		var luz := (nodo as OmniLight3D).duplicate() as OmniLight3D
		luz.transform = t
		(_raices["aldea"] as Node3D).add_child(luz)
		luz.owner = _raices["aldea"]
		_cuenta["luces"] = int(_cuenta.get("luces", 0)) + 1
	elif nodo is MultiMeshInstance3D:
		var mi := nodo as MultiMeshInstance3D
		var copia := MultiMeshInstance3D.new()
		copia.name = "Motas"
		copia.multimesh = mi.multimesh
		copia.material_override = _material_propio(mi.material_override, true)
		copia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copia.transform = t
		(_raices["naturaleza"] as Node3D).add_child(copia)
		copia.owner = _raices["naturaleza"]
	elif nodo is MeshInstance3D and (nodo as MeshInstance3D).mesh != null:
		var mi := nodo as MeshInstance3D
		var malla := mi.mesh
		var caja: AABB = t * malla.get_aabb()
		var es_titan := valle == "titan"
		for s in malla.get_surface_count():
			var mat: Material = mi.material_override
			if mat == null:
				mat = mi.get_surface_override_material(s)
			if mat == null:
				mat = malla.surface_get_material(s)
			var destino := _destino(mi, caja, mi.material_override, es_titan)
			var clave := [destino, tapa and destino != "titan", malla, s, mat, mi.cast_shadow]
			if not _piezas.has(clave):
				_piezas[clave] = []
			(_piezas[clave] as Array).append({"t": t, "c": caja.get_center()})
	for hijo in nodo.get_children():
		_recoger(hijo, t, valle, tapa)


func _datos(malla: Mesh, s: int) -> Array:
	var clave := [malla, s]
	if not _tris_fuente.has(clave):
		var a: Array = (malla as PrimitiveMesh).get_mesh_arrays() if malla is PrimitiveMesh else malla.surface_get_arrays(s)
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			idx = a[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			for i in idx.size():
				idx[i] = i
		a[Mesh.ARRAY_INDEX] = idx
		_tris_fuente[clave] = a
	return _tris_fuente[clave]


## Lo repetido y pesado, instanciado; lo demás, junto por material y trozo.
func _repartir() -> void:
	var instancias := 0
	var copiadas := 0
	for clave in _piezas:
		var destino: String = clave[0]
		var tapa: bool = clave[1]
		var malla: Mesh = clave[2]
		var s: int = clave[3]
		var mat: Material = clave[4]
		var sombra: int = clave[5]
		var usos: Array = _piezas[clave]
		var a := _datos(malla, s)
		var tris := (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var instanciar := tris >= TRIS_INSTANCIA and usos.size() >= VECES_INSTANCIA
		var por_trozo: Dictionary = {}
		var sueltos: Array = []
		for u: Dictionary in usos:
			if instanciar and (u["t"] as Transform3D).basis.determinant() > 0.0:
				var c: Vector3 = u["c"]
				var k := Vector2i(floori(c.x / TROZO), floori(c.z / TROZO))
				if not por_trozo.has(k):
					por_trozo[k] = []
				(por_trozo[k] as Array).append(u["t"])
			else:
				sueltos.append(u)
		var una: Mesh = null
		for k: Vector2i in por_trozo:
			if una == null:
				if malla is ArrayMesh and malla.get_surface_count() == 1:
					una = malla
				else:
					var nueva := ArrayMesh.new()
					var copia: Array = a.duplicate()
					nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, copia)
					una = nueva
			var lista: Array = por_trozo[k]
			var buffer := PackedFloat32Array()
			buffer.resize(lista.size() * 12)
			for i in lista.size():
				var t: Transform3D = lista[i]
				var b := t.basis
				var f := [b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z]
				for j in 12:
					buffer[i * 12 + j] = f[j]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = una
			mm.instance_count = lista.size()
			mm.buffer = buffer
			var nodo := MultiMeshInstance3D.new()
			var donde := _donde(destino, tapa)
			nodo.name = "Grupo_%d_%d_%d" % [k.x + 40, k.y + 40, donde.get_child_count()]
			nodo.multimesh = mm
			nodo.material_override = _material_propio(mat, true)
			nodo.cast_shadow = sombra as GeometryInstance3D.ShadowCastingSetting
			donde.add_child(nodo)
			nodo.owner = _raices[destino]
			instancias += lista.size()
		if sueltos.is_empty():
			continue
		var propio := _material_propio(mat, false)
		if not _lotes.has([destino, tapa]):
			_lotes[[destino, tapa]] = {}
		for u: Dictionary in sueltos:
			var c: Vector3 = u["c"]
			var trozo := Vector2i(floori(c.x / TROZO), floori(c.z / TROZO))
			_anadir(_lotes[[destino, tapa]], [propio, sombra, trozo], a, u["t"])
			copiadas += 1
	_cuenta["instancias"] = instancias
	_cuenta["copiadas"] = copiadas


func _anadir(lotes: Dictionary, clave: Array, a: Array, t: Transform3D) -> void:
	if not lotes.has(clave):
		lotes[clave] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "t": PackedFloat32Array(), "i": PackedInt32Array(), "con_color": false, "con_uv": false, "con_tan": false}
	var lote: Dictionary = lotes[clave]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var nor := PackedVector3Array()
	if a[Mesh.ARRAY_NORMAL] != null:
		nor = a[Mesh.ARRAY_NORMAL]
	var col := PackedColorArray()
	if a[Mesh.ARRAY_COLOR] != null:
		col = a[Mesh.ARRAY_COLOR]
	var uv := PackedVector2Array()
	if a[Mesh.ARRAY_TEX_UV] != null:
		uv = a[Mesh.ARRAY_TEX_UV]
	var tg := PackedFloat32Array()
	if a[Mesh.ARRAY_TANGENT] != null:
		tg = a[Mesh.ARRAY_TANGENT]
	lote["con_color"] = lote["con_color"] or not col.is_empty()
	lote["con_uv"] = lote["con_uv"] or not uv.is_empty()
	lote["con_tan"] = lote["con_tan"] or not tg.is_empty()
	var base := t.basis
	var normales := base.inverse().transposed()
	var espejo := base.determinant() < 0.0
	var lv: PackedVector3Array = lote["v"]
	var ln: PackedVector3Array = lote["n"]
	var lc: PackedColorArray = lote["c"]
	var lu: PackedVector2Array = lote["uv"]
	var lt: PackedFloat32Array = lote["t"]
	var li: PackedInt32Array = lote["i"]
	var desde := lv.size()
	for i in v.size():
		lv.append(t * v[i])
		ln.append((normales * nor[i]).normalized() if not nor.is_empty() else Vector3.UP)
		lc.append(col[i] if not col.is_empty() else Color.WHITE)
		lu.append(uv[i] if not uv.is_empty() else Vector2.ZERO)
		if tg.is_empty():
			lt.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 1.0]))
		else:
			var tan := (base * Vector3(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2])).normalized()
			lt.append_array(PackedFloat32Array([tan.x, tan.y, tan.z, tg[i * 4 + 3] * (-1.0 if espejo else 1.0)]))
	for k in range(0, idx.size(), 3):
		li.append(desde + idx[k])
		li.append(desde + idx[k + (2 if espejo else 1)])
		li.append(desde + idx[k + (1 if espejo else 2)])
	lote["v"] = lv
	lote["n"] = ln
	lote["c"] = lc
	lote["uv"] = lu
	lote["t"] = lt
	lote["i"] = li


## Un nodo por trozo (con una superficie por material), y aparte lo que no da sombra.
func _montar(lotes: Dictionary, raiz: Node3D, duena: Node3D) -> void:
	var nodos: Dictionary = {}
	for clave in lotes:
		var donde := [clave[1], clave[2]]
		if not nodos.has(donde):
			nodos[donde] = []
		(nodos[donde] as Array).append([clave[0], lotes[clave]])
	for donde in nodos:
		var malla: ArrayMesh = null
		var n_nodo := 0
		for par in (nodos[donde] as Array):
			if malla == null or malla.get_surface_count() >= 250:
				malla = ArrayMesh.new()
				var mi := MeshInstance3D.new()
				var k: Vector2i = donde[1]
				mi.name = "Trozo_%d_%d_%d_%d" % [k.x + 40, k.y + 40, int(donde[0]), n_nodo]
				mi.mesh = malla
				mi.cast_shadow = int(donde[0]) as GeometryInstance3D.ShadowCastingSetting
				raiz.add_child(mi)
				mi.owner = duena
				n_nodo += 1
			var lote: Dictionary = par[1]
			var a: Array = []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = lote["v"]
			a[Mesh.ARRAY_NORMAL] = lote["n"]
			if lote["con_color"]:
				a[Mesh.ARRAY_COLOR] = lote["c"]
			if lote["con_uv"]:
				a[Mesh.ARRAY_TEX_UV] = lote["uv"]
			if lote["con_tan"]:
				a[Mesh.ARRAY_TANGENT] = lote["t"]
			a[Mesh.ARRAY_INDEX] = lote["i"]
			malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			malla.surface_set_material(malla.get_surface_count() - 1, par[0])


## Copia propia del material (sin ruta de recurso ajena) y una sola por aspecto: la maqueta crea un Shader nuevo por cada color.
## El ruido de la maqueta va en coordenadas de MUNDO: en las mallas juntadas los vértices ya son los de la maqueta (`wp=VERTEX`); en las
## instanciadas (`suelta`) se toma la posición de mundo y se deshace la escala del nivel.
func _material_propio(m: Material, suelta: bool) -> Material:
	if m == null:
		return null
	var par := [m, suelta]
	if _materiales.has(par):
		return _materiales[par]
	var huella := ""
	var codigo := ""
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		codigo = sm.shader.code.replace("wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;", "wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz*2.2;" if suelta else "wp=VERTEX;")
		huella = codigo
		for u in sm.shader.get_shader_uniform_list():
			huella += "|%s=%s" % [u["name"], str(sm.get_shader_parameter(u["name"]))]
	else:
		for p in m.get_property_list():
			if (int(p["usage"]) & PROPERTY_USAGE_STORAGE) != 0 and not String(p["name"]).begins_with("resource_") and p["name"] != "script":
				huella += "|%s=%s" % [p["name"], str(m.get(p["name"]))]
	if not _por_clave.has(huella):
		var copia: Material
		if m is ShaderMaterial:
			var shader := Shader.new()
			shader.code = _a_lineal(codigo)
			var nuevo := ShaderMaterial.new()
			nuevo.shader = shader
			for u in (m as ShaderMaterial).shader.get_shader_uniform_list():
				var valor: Variant = (m as ShaderMaterial).get_shader_parameter(u["name"])
				# Sin `source_color` el uniforme es un vector: un Color se perdería al guardar.
				if valor is Color and shader.code.contains("uniform vec3 %s;" % u["name"]):
					valor = Vector3((valor as Color).r, (valor as Color).g, (valor as Color).b)
				nuevo.set_shader_parameter(u["name"], valor)
			copia = nuevo
		else:
			copia = m.duplicate() as Material
		copia.resource_name = "tfv_%03d" % _por_clave.size()
		_por_clave[huella] = copia
	_materiales[par] = _por_clave[huella]
	return _por_clave[huella]


## La maqueta se pintó con el renderizador de compatibilidad, donde los colores escritos en los sombreadores son los de pantalla; el juego
## (Forward+) los toma como lineales y todo salía lavado. Los sombreadores que no lo tratan ya (`OUTPUT_IS_SRGB`) hacen su cuenta con los
## colores tal cual (sin `source_color`) y al final la pasan a lineal.
func _a_lineal(codigo: String) -> String:
	if codigo.contains("OUTPUT_IS_SRGB"):
		return codigo
	var c := codigo.replace(" : source_color,", " : ").replace(" : source_color;", ";")
	var fin := c.rfind("}")
	return c.substr(0, fin) + "\n ALBEDO=pow(max(ALBEDO,vec3(0.)),vec3(2.2));\n EMISSION=pow(max(EMISSION,vec3(0.)),vec3(2.2));\n}" + c.substr(fin + 1)


func _medir(raiz: Node) -> String:
	var tris := 0
	var dibujados := 0
	var superficies := 0
	var mallas := raiz.find_children("*", "MeshInstance3D", true, false)
	for m in mallas:
		var malla: Mesh = (m as MeshInstance3D).mesh
		if malla == null:
			continue
		for s in malla.get_surface_count():
			superficies += 1
			var a := malla.surface_get_arrays(s)
			var t := (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			tris += t
			dibujados += t
	var grupos := raiz.find_children("*", "MultiMeshInstance3D", true, false)
	for g in grupos:
		var mm: MultiMesh = (g as MultiMeshInstance3D).multimesh
		superficies += 1
		var a: Array = (mm.mesh as PrimitiveMesh).get_mesh_arrays() if mm.mesh is PrimitiveMesh else mm.mesh.surface_get_arrays(0)
		var idx: Variant = a[Mesh.ARRAY_INDEX]
		var t := ((idx as PackedInt32Array).size() if idx != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		dibujados += t * mm.instance_count
	return "%d mallas, %d grupos instanciados, %d superficies, %d triángulos copiados, %d con instancias" % [mallas.size(), grupos.size(), superficies, tris, dibujados]

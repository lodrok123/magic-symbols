extends RefCounted
## Recoge de la maqueta de Codex (ya construida, sin juntar) la Mourindade (plaza alta, barrio bajo, fondo y cierre), junta las mallas por
## material y las guarda en res://arte/terra_fina_pueblo/. NO se lanza solo: lo llama la copia parcheada de `valle.gd` que escribe `exportar.py`.
##
## También la casa de Mid por dentro (puerta 29): `casa_mid_interior.scn`, sin juntar mallas (llamas y telas se mueven en coordenadas propias).
## Todo queda en las coordenadas de la maqueta (Mid = 1,65); el nivel escala la raíz a 1/1,65.

## Puertas, ventanas, balcones y demás piezas de Meshy que van en lugar de las cajas de la maqueta.
const PiezasMeshy := preload("res://herramientas/terra_fina_codex/piezas_meshy.gd")
const CARPETA := "res://arte/terra_fina_pueblo/"
const PUERTA_MID := 29
## Caja de la plaza (unidades de la maqueta), por el CENTRO de cada pieza (o de cada triángulo en las grandes).
const PLAZA_X := 27.6
const PLAZA_Z := Vector2(-14.6, 4.0)
const PLAZA_Y := Vector2(1.2, 11.2)
## Caja del fondo: la roca, la cascada, el río de abajo y la primera galería. Las dos de arriba quedan fuera.
const FONDO_X := 31.0
const FONDO_Z := Vector2(-60.0, 4.0)
const FONDO_Y := Vector2(-6.0, 13.6)
## Caja del barrio bajo (terraza, puente bajo, casas-cueva del talud, mercado y hogar común): lo que no es galería, al sur de la plaza.
const BAJA_Z := Vector2(4.0, 27.0)
const BAJA_Y := Vector2(-2.0, 11.2)
## El cierre (`mourindade_cierre.scn`, solo se ve): todo lo demás que rodea la ciudad y empieza por debajo de la segunda galería:
## galerías y roca del sur, paredes de este y oeste y la roca de continuidad bajo el paseo.
const CIERRE_X := 50.0
const CIERRE_Z := Vector2(-25.0, 50.0)
const CIERRE_TOPE := 13.6
## Escalera y terraza: el centro (|x|) de las dos escaleras de la plaza alta y por dónde bajan.
const ESCALERA_X := 5.46
const ESCALERA_Z := Vector2(-1.35, 5.65)
const NOMBRES: Array[String] = ["plaza", "fondo", "baja", "cierre"]
## A partir de este tamaño en planta una malla no se decide por su centro: se reparte triángulo a triángulo.
const GRANDE := 8.0
## Ancho de los trozos en que se junta (para que la cámara descarte lo que no ve).
const TROZO := 14.0

var _app: Object
var _materiales: Dictionary = {}          ## material original -> material propio
var _por_clave: Dictionary = {}           ## huella del material -> material propio
var _lotes: Dictionary = {"plaza": {}, "fondo": {}, "baja": {}, "cierre": {}, "tapa": {}}
var _raices: Dictionary = {}
var _faroles: Dictionary = {"plaza": PackedVector3Array(), "baja": PackedVector3Array()}
var _puente: Array = []                   ## triángulos (mundo) de los puentes, para su perfil
var _pisos: Array = []                    ## triángulos (mundo) de escaleras y terraza baja, para sus alturas
var _cuenta: Dictionary = {"plaza": 0, "fondo": 0, "baja": 0, "cierre": 0, "tapa": 0, "fuera": 0}
## Lo que la maqueta esconde cuando tapa a Mid (casas y rocas del talud, toldos, boca del túnel): va entero al nodo `Tapas` del barrio bajo,
## y el nivel le pone la transparencia alrededor de la jugadora.
var _tapas: int = 0
var _piezas_tapa: Array = []              ## [nodo, transformación] de las piezas de Meshy que van en Tapas
var _tapa := ""                            ## "tapa" mientras se recoge una de ellas
var _empedrado_bajo: Material              ## el del barrio bajo, en vez de la tierra pelada de la maqueta


func exportar(app: Object, world: Node3D) -> void:
	_app = app
	if OS.has_environment("TF_SOLO_INTERIOR"):
		exportar_interior(app)
		return
	for nombre in NOMBRES:
		var r := Node3D.new()
		r.name = "Mourindade" + nombre.capitalize()
		_raices[nombre] = r
	_cerrar_tunel(app)
	for hijo in world.get_children():
		_recoger(hijo, Transform3D.IDENTITY, false)
	for nombre in NOMBRES:
		_montar(nombre, _raices[nombre])
	var tapa := Node3D.new()
	tapa.name = "Tapas"
	(_raices["baja"] as Node3D).add_child(tapa)
	tapa.owner = _raices["baja"]
	_montar("tapa", tapa, _raices["baja"])
	for par: Array in _piezas_tapa:
		PiezasMeshy.colocar(par[0], par[1], tapa, _raices["baja"])
	var plaza: Node3D = _raices["plaza"]
	plaza.set_meta("faroles", _faroles["plaza"])
	plaza.set_meta("puente_perfil", _perfil_puente(-5.02))
	var baja: Node3D = _raices["baja"]
	baja.set_meta("faroles", _faroles["baja"])
	baja.set_meta("puente_perfil", _perfil_puente(9.98))
	var suelo := _suelo_bajo()
	baja.set_meta("suelo_bajo", suelo)
	baja.set_meta("escalera_perfil", _perfil_escalera(suelo))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA))
	for nombre in NOMBRES:
		var raiz: Node3D = _raices[nombre]
		var escena := PackedScene.new()
		var err := escena.pack(raiz)
		var ruta: String = CARPETA + "mourindade_" + nombre + ".scn"
		if err == OK:
			err = ResourceSaver.save(escena, ruta, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			push_error("No se pudo guardar " + ruta + ": " + error_string(err))
			return
		print("GUARDADO ", ruta, " · ", _medir(raiz), " · ", "%.2f MB" % (float(FileAccess.open(ruta, FileAccess.READ).get_length()) / 1048576.0))
	print("faroles: ", (_faroles["plaza"] as PackedVector3Array).size(), " + ", (_faroles["baja"] as PackedVector3Array).size(), " · tapas: ", _tapas, " · piezas: ", _cuenta, " · materiales: ", _por_clave.size())
	print("suelo bajo: %.3f · puente bajo: %s" % [suelo, str(baja.get_meta("puente_perfil"))])
	print("escalera: ", baja.get_meta("escalera_perfil"))
	PiezasMeshy.imprimir()
	print("EXPORTADO")
	for r in _raices.values():
		(r as Node).free()
	if not OS.has_environment("TF_SIN_INTERIOR"):
		exportar_interior(app)


## El «Túnel de los custodios» no lleva a ningún sitio: se cierra la boca con una puerta de tablones y herrajes, hecha con las piezas
## de la maqueta, y un derrumbe de roca a sus pies. Va dentro de la misma tapa que la boca.
func _cerrar_tunel(app: Object) -> void:
	var madera := ["5a3820", "684227", "4e301c"]
	var piezas: Array = []
	for i in 9:
		var alto := 2.35 + 0.45 * sin(PI * (i + 0.5) / 9.0) - (0.08 if i % 2 == 1 else 0.0)
		piezas.append(app.box(20.25 + i * 0.3, alto * 0.5, 9.2, 0.28, alto, 0.14, madera[i % 3]))
	for y: float in [0.55, 1.85]:
		piezas.append(app.box(21.45, y, 9.3, 2.75, 0.16, 0.08, "2c2a28"))
		for i in 6:
			piezas.append(app.box(20.35 + i * 0.44, y, 9.36, 0.07, 0.07, 0.05, "8a857c"))
	for r: Array in [[20.25, 9.5, 1.0, 0.7], [21.2, 9.65, 0.7, 0.45], [22.5, 9.5, 1.2, 0.85]]:
		piezas.append(app.rock(r[0], 0.0, r[1], r[2], r[3], r[2] * 0.7))
	app.hideables.append_array(piezas)
	# El río sale de la ciudad por una boca de cueva en la roca del sur, no por una rendija con el fondo detrás.
	app.use_mesh("meshy/piezas/boca_cueva", 0.0, -1.8, 25.6, 9.0, 6.2, 3.2, PI)


## Levanta la sala igual que `entrar_vi` al cruzar la puerta 29 y la guarda tal cual.
func exportar_interior(app: Object) -> void:
	var d: Dictionary = app.portales_vi[PUERTA_MID]
	print("puerta ", PUERTA_MID, ": zona ", d.zona, " tipo ", d.tipo, " en ", d.p, " · ", d.nombre)
	if int(d.tipo) != 0 or String(d.nombre) != "Casa de Mid" or absf((d.p as Vector3).x + 11.45) > 0.3:
		push_error("La puerta %d de la maqueta ya no es la de la casa de Mid" % PUERTA_MID)
		return
	for hijo in (app.roots[2] as Node).get_children():
		hijo.free()
	app.part = 2
	app.world = app.roots[2]
	app.puerta_actual = PUERTA_MID
	seed(5989 + PUERTA_MID)
	app.interior_vi(d.tipo, PUERTA_MID)
	app.fondo_sala_vi(d)
	var raiz := Node3D.new()
	raiz.name = "CasaMid"
	_materiales.clear()
	_por_clave.clear()
	for hijo in (app.roots[2] as Node).get_children():
		_copiar(hijo, Transform3D.IDENTITY, raiz)
	var escena := PackedScene.new()
	var ruta: String = CARPETA + "casa_mid_interior.scn"
	var err := escena.pack(raiz)
	if err == OK:
		err = ResourceSaver.save(escena, ruta, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("No se pudo guardar " + ruta + ": " + error_string(err))
		return
	print("GUARDADO ", ruta, " · ", _medir(raiz), " · ", "%.2f MB" % (float(FileAccess.open(ruta, FileAccess.READ).get_length()) / 1048576.0))
	raiz.free()
	print("EXPORTADO_INTERIOR")


## Copia suelta de cada malla y luz, con su transformación. El fondo negro de 120 u de la maqueta se queda fuera (lo pone el nivel).
func _copiar(nodo: Node, padre: Transform3D, raiz: Node3D) -> void:
	if not (nodo is Node3D):
		return
	var t: Transform3D = padre * (nodo as Node3D).transform
	var copia: Node3D = null
	if nodo is OmniLight3D:
		copia = (nodo as OmniLight3D).duplicate() as OmniLight3D
	elif nodo is MeshInstance3D and (nodo as MeshInstance3D).mesh != null and (nodo as MeshInstance3D).visible:
		var mi := nodo as MeshInstance3D
		var caja: AABB = t * mi.mesh.get_aabb()
		if caja.size.x < 60.0:
			var nuevo := MeshInstance3D.new()
			nuevo.mesh = mi.mesh
			nuevo.cast_shadow = mi.cast_shadow
			if mi.material_override != null:
				nuevo.material_override = _material_propio(mi.material_override, true)
			else:
				for s in mi.mesh.get_surface_count():
					var m: Material = mi.get_surface_override_material(s)
					if m != null:
						nuevo.set_surface_override_material(s, _material_propio(m, true))
			copia = nuevo
			var id := String(mi.get_meta("asset_vi", ""))
			if id != "":
				var juego := caja.size / 1.65
				print("MUEBLE %s · %.2f × %.2f × %.2f u (ancho × alto × fondo) en maqueta %s" % [id, juego.x, juego.y, juego.z, str(caja.get_center().snappedf(0.01))])
	if copia != null:
		copia.name = "N%03d" % raiz.get_child_count()
		copia.transform = t
		raiz.add_child(copia)
		copia.owner = raiz
	for hijo in nodo.get_children():
		_copiar(hijo, t, raiz)


func _medir(raiz: Node) -> String:
	var nodos := raiz.find_children("*", "", true, false).size() + 1
	var mallas := raiz.find_children("*", "MeshInstance3D", true, false)
	var tris := 0
	var superficies := 0
	for m in mallas:
		var malla: Mesh = (m as MeshInstance3D).mesh
		if malla == null:
			continue
		for s in malla.get_surface_count():
			superficies += 1
			var a := malla.surface_get_arrays(s)
			var idx: Variant = a[Mesh.ARRAY_INDEX]
			tris += ((idx as PackedInt32Array).size() if idx != null and (idx as PackedInt32Array).size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return "%d nodos, %d mallas, %d superficies, %d triángulos" % [nodos, mallas.size(), superficies, tris]


func _destino(c: Vector3, galeria: bool) -> String:
	if not galeria and absf(c.x) <= PLAZA_X and c.z >= PLAZA_Z.x and c.z <= PLAZA_Z.y and c.y >= PLAZA_Y.x and c.y <= PLAZA_Y.y:
		return "plaza"
	if absf(c.x) <= FONDO_X and c.z >= FONDO_Z.x and c.z <= FONDO_Z.y and c.y >= FONDO_Y.x and c.y <= FONDO_Y.y:
		return "fondo"
	if not galeria and absf(c.x) <= PLAZA_X and c.z > BAJA_Z.x and c.z <= BAJA_Z.y and c.y >= BAJA_Y.x and c.y <= BAJA_Y.y:
		return "baja"
	return ""


## ¿Cabe en el cierre lo que no ha entrado en ninguna caja? `bajo` = la cota más baja de la pieza entera.
func _en_cierre(c: Vector3, bajo: float) -> bool:
	return bajo < CIERRE_TOPE and absf(c.x) <= CIERRE_X and c.z >= CIERRE_Z.x and c.z <= CIERRE_Z.y


func _recoger(nodo: Node, padre: Transform3D, galeria: bool) -> void:
	if not (nodo is Node3D):
		return
	if _tapa == "" and nodo in _app.hideables:
		_tapa = "tapa"
		_tapas += 1
		_recoger(nodo, padre, galeria)
		_tapa = ""
		return
	var n3 := nodo as Node3D
	var t: Transform3D = padre * n3.transform
	galeria = galeria or nodo.has_meta("galeria_tf")
	if nodo.scene_file_path.begins_with("res://arte/modelos/"):
		_vecino(n3, t, galeria)
		return
	if nodo.has_meta("pieza_meshy"):
		_pieza(n3, t, galeria)
		return
	if nodo is OmniLight3D:
		var d := _destino(t.origin, galeria)
		if _tapa != "":
			d = "baja"          # las luces no se esconden con su casa
		elif d == "" and _en_cierre(t.origin, t.origin.y):
			d = "cierre"
		if d != "":
			var luz := (nodo as OmniLight3D).duplicate() as OmniLight3D
			luz.transform = t
			(_raices[d] as Node3D).add_child(luz)
			luz.owner = _raices[d]
	elif nodo is MeshInstance3D:
		_malla(nodo as MeshInstance3D, t, galeria)
	for hijo in nodo.get_children():
		_recoger(hijo, t, galeria)


func _vecino(n: Node3D, t: Transform3D, galeria: bool) -> void:
	var d := _destino(t.origin + Vector3.UP, galeria)
	if d != "plaza" and d != "baja":
		return
	var npc := (load(n.scene_file_path) as PackedScene).instantiate() as Node3D
	npc.name = "Vecino_%d" % (_raices[d] as Node).get_child_count()
	npc.transform = t
	(_raices[d] as Node3D).add_child(npc)
	npc.owner = _raices[d]


## Una pieza de Meshy va a la escena que le tocaría a la caja que sustituye; las de lo que se abre delante de Mid, a Tapas.
func _pieza(n: Node3D, t: Transform3D, galeria: bool) -> void:
	if _tapa != "":
		_piezas_tapa.append([n, t])
		return
	var c := t.origin + Vector3.UP * 0.5
	var d := _destino(c, galeria)
	if d == "" and _en_cierre(c, t.origin.y):
		d = "cierre"
	if d == "":
		_cuenta["fuera"] += 1
		return
	PiezasMeshy.colocar(n, t, _raices[d])


func _malla(mi: MeshInstance3D, t: Transform3D, galeria: bool) -> void:
	var malla: Mesh = mi.mesh
	if malla == null or not mi.visible:
		return
	var caja: AABB = t * malla.get_aabb()
	var centro := caja.get_center()
	var grande := caja.size.x > GRANDE or caja.size.z > GRANDE
	# El telón de roca del fondo del cañón: está fuera de la caja en altura, pero es lo que cierra la vista.
	var telon := caja.size.x > 25.0 and centro.z < -30.0
	var destino := "fondo" if telon else _destino(centro, galeria)
	var id := String(mi.get_meta("asset_vi", ""))
	var bajo := caja.position.y
	# La maqueta deja el barrio bajo en tierra entre calle y calle, y con la cámara A se ve pelado: va empedrado, con su mismo empedrado.
	var tinte: Variant = (mi.material_override as ShaderMaterial).get_shader_parameter("tint") if mi.material_override is ShaderMaterial else null
	var es_tierra: bool = mi.has_meta("fis") and tinte is Color and (tinte as Color).is_equal_approx(Color("665849"))
	if _tapa != "":
		destino = "tapa"
		grande = false
		telon = false
	elif not grande and destino == "" and _en_cierre(centro, bajo):
		destino = "cierre"
	if id.begins_with("TF04_Farol") and (destino == "plaza" or destino == "baja" or _tapa != ""):
		var lista := "plaza" if destino == "plaza" else "baja"
		var f: PackedVector3Array = _faroles[lista]
		if f.is_empty() or f[f.size() - 1].distance_to(centro) > 0.4:
			f.append(centro)
			_faroles[lista] = f
	# Escaleras (las losas de los dos lados) y terraza baja: de aquí salen las alturas que pisa la jugadora.
	var junto_escalera := _tapa == "" and not galeria and caja.end.z > ESCALERA_Z.x - 0.3 and caja.position.z < 19.5 and caja.position.y < 6.0 and caja.size.y < 9.0
	if not grande and destino == "":
		_cuenta["fuera"] += 1
		return
	var base: Basis = t.basis
	var normales: Basis = base.inverse().transposed()
	var espejo := base.determinant() < 0.0
	for s in malla.get_surface_count():
		var mat: Material = mi.material_override
		if mat == null:
			mat = mi.get_surface_override_material(s)
		if mat == null:
			mat = malla.surface_get_material(s)
		var propio: Material = _material_propio(mat)
		var a: Array = (malla as PrimitiveMesh).get_mesh_arrays() if malla is PrimitiveMesh else malla.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			idx = a[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx.resize(v.size())
			for i in v.size():
				idx[i] = i
		var w := PackedVector3Array()
		w.resize(v.size())
		for i in v.size():
			w[i] = t * v[i]
		if id == "Puente":
			for i in idx:
				_puente.append(w[i])
		if junto_escalera:
			for i in range(0, idx.size(), 3):
				var m3: Vector3 = (w[idx[i]] + w[idx[i + 1]] + w[idx[i + 2]]) / 3.0
				if absf(m3.x) > 3.0 and absf(m3.x) < 20.0 and m3.z > -1.8 and m3.z < 19.5 and m3.y > -0.6 and m3.y < 5.4:
					_pisos.append_array([w[idx[i]], w[idx[i + 1]], w[idx[i + 2]]])
		# Triángulos que van a cada destino.
		var reparto: Dictionary = {}
		if not grande or telon:
			reparto[destino] = idx
		else:
			# Triángulo a triángulo, cada uno a un solo sitio. (Un PackedArray sacado de un diccionario es una copia: se vuelve a guardar.)
			for i in range(0, idx.size(), 3):
				var medio: Vector3 = (w[idx[i]] + w[idx[i + 1]] + w[idx[i + 2]]) / 3.0
				var d := _destino(medio, galeria)
				if d == "" and _en_cierre(medio, bajo):
					d = "cierre"
				if d == "":
					continue
				var lote_d: PackedInt32Array = reparto.get(d, PackedInt32Array())
				lote_d.append_array(PackedInt32Array([idx[i], idx[i + 1], idx[i + 2]]))
				reparto[d] = lote_d
		for d in reparto:
			var tri: PackedInt32Array = reparto[d]
			if d == "" or tri.is_empty():
				continue
			_cuenta[String(d)] += 1
			var con := propio
			if es_tierra and d == "baja":
				if _empedrado_bajo == null:
					_empedrado_bajo = _material_propio(_app.paving("7a664c", true))
				con = _empedrado_bajo
			_anadir(String(d), con, mi.cast_shadow, floori(centro.x / TROZO), a, w, normales, base, espejo, tri)


func _anadir(destino: String, mat: Material, sombra: int, trozo: int, a: Array, w: PackedVector3Array, normales: Basis, base: Basis, espejo: bool, tri: PackedInt32Array) -> void:
	var clave := [mat, sombra, trozo]
	var lotes: Dictionary = _lotes[destino]
	if not lotes.has(clave):
		lotes[clave] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "t": PackedFloat32Array(), "i": PackedInt32Array(), "con_color": false}
	var lote: Dictionary = lotes[clave]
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
	if not col.is_empty():
		lote["con_color"] = true
	var nuevos: Dictionary = {}
	var lv: PackedVector3Array = lote["v"]
	var ln: PackedVector3Array = lote["n"]
	var lc: PackedColorArray = lote["c"]
	var lu: PackedVector2Array = lote["uv"]
	var lt: PackedFloat32Array = lote["t"]
	var li: PackedInt32Array = lote["i"]
	for k in range(0, tri.size(), 3):
		var orden := [0, 2, 1] if espejo else [0, 1, 2]
		for q in orden:
			var i := tri[k + q]
			if not nuevos.has(i):
				nuevos[i] = lv.size()
				lv.append(w[i])
				ln.append((normales * nor[i]).normalized() if not nor.is_empty() else Vector3.UP)
				lc.append(col[i] if not col.is_empty() else Color.WHITE)
				lu.append(uv[i] if not uv.is_empty() else Vector2.ZERO)
				if tg.is_empty():
					lt.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 1.0]))
				else:
					var tan := (base * Vector3(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2])).normalized()
					lt.append_array(PackedFloat32Array([tan.x, tan.y, tan.z, tg[i * 4 + 3] * (-1.0 if espejo else 1.0)]))
			li.append(nuevos[i])
	lote["v"] = lv
	lote["n"] = ln
	lote["c"] = lc
	lote["uv"] = lu
	lote["t"] = lt
	lote["i"] = li


## Un nodo por trozo (con una superficie por material), y aparte lo que no da sombra.
func _montar(nombre: String, raiz: Node3D, duena: Node3D = null) -> void:
	if duena == null:
		duena = raiz
	var nodos: Dictionary = {}
	var lotes: Dictionary = _lotes[nombre]
	for clave in lotes:
		var lote: Dictionary = lotes[clave]
		var donde := [clave[1], clave[2]]
		if not nodos.has(donde):
			nodos[donde] = []
		(nodos[donde] as Array).append([clave[0], lote])
	for donde in nodos:
		var malla: ArrayMesh = null
		var n_nodo := 0
		for par in (nodos[donde] as Array):
			if malla == null or malla.get_surface_count() >= 250:
				malla = ArrayMesh.new()
				var mi := MeshInstance3D.new()
				mi.name = "Trozo_%d_%d_%d" % [int(donde[1]) + 8, int(donde[0]), n_nodo]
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
			a[Mesh.ARRAY_TEX_UV] = lote["uv"]
			a[Mesh.ARRAY_TANGENT] = lote["t"]
			a[Mesh.ARRAY_INDEX] = lote["i"]
			malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			malla.surface_set_material(malla.get_surface_count() - 1, par[0])


## Copia propia del material (sin ruta de recurso ajena) y una sola por aspecto: la maqueta crea un Shader nuevo por cada color.
func _material_propio(m: Material, suelta: bool = false) -> Material:
	if m == null:
		return null
	if _materiales.has(m):
		return _materiales[m]
	var huella := ""
	var codigo := ""
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		# El ruido de la maqueta va en coordenadas de MUNDO. Como el trozo entra escalado y desplazado, se pasa a las del modelo:
		# las mallas juntadas guardan los vértices en coordenadas de la maqueta, así que el dibujo sale igual que allí.
		# En las mallas sueltas (el interior) se queda la posición de mundo, deshecha la escala para que el grano salga como allí.
		codigo = sm.shader.code.replace("wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;", "wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz*1.65;" if suelta else "wp=VERTEX;")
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
			shader.code = codigo
			var nuevo := ShaderMaterial.new()
			nuevo.shader = shader
			for u in (m as ShaderMaterial).shader.get_shader_uniform_list():
				nuevo.set_shader_parameter(u["name"], (m as ShaderMaterial).get_shader_parameter(u["name"]))
			copia = nuevo
		else:
			copia = m.duplicate() as Material
		copia.resource_name = "tf_%03d" % _por_clave.size()
		_por_clave[huella] = copia
	_materiales[m] = _por_clave[huella]
	return _por_clave[huella]


## Altura de la cara de arriba de un puente a lo largo de x (en la `z` dada), para que la jugadora suba por el arco.
func _perfil_puente(z: float) -> PackedVector2Array:
	var res := PackedVector2Array()
	for k in range(-16, 17):
		var x := float(k) * 0.25
		var alto := _golpe(_puente, x, z, 30.0, -30.0)
		if alto > -100.0:
			res.append(Vector2(x, alto))
	return res


## La cota más alta de los triángulos `tris` bajo (x, z) entre `desde` y `hasta`. -1000 si no hay.
func _golpe(tris: Array, x: float, z: float, desde: float, hasta: float) -> float:
	var alto := -1000.0
	for i in range(0, tris.size(), 3):
		var golpe: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, desde, z), Vector3.DOWN, tris[i], tris[i + 1], tris[i + 2])
		if golpe != null and (golpe as Vector3).y >= hasta:
			alto = maxf(alto, (golpe as Vector3).y)
	return alto


## El empedrado de la terraza baja: la mediana de muchos puntos.
func _suelo_bajo() -> float:
	var alturas: Array[float] = []
	for x: float in [-18.0, -15.0, -9.0, -6.0, -4.6, 4.6, 6.0, 9.0, 15.0, 18.0]:
		for z: float in [6.6, 9.0, 11.5, 14.0, 16.0, 18.0]:
			var y := _golpe(_pisos, x, z, 0.5, -0.5)
			if y > -100.0:
				alturas.append(y)
	alturas.sort()
	return alturas[alturas.size() / 2] if not alturas.is_empty() else 0.0


## (z, y) de las escaleras, medido en el centro de cada peldaño en las dos (la más alta de tres líneas, por las juntas entre losas).
func _perfil_escalera(suelo: float) -> PackedVector2Array:
	var res := PackedVector2Array([Vector2(ESCALERA_Z.x, _app.grade(ESCALERA_X, ESCALERA_Z.x) + 0.03)])
	var z := ESCALERA_Z.x + 0.125
	while z < ESCALERA_Z.y:
		var g: float = _app.grade(ESCALERA_X, z)
		var alto := -1000.0
		for x: float in [-ESCALERA_X - 0.3, -ESCALERA_X, -ESCALERA_X + 0.3, ESCALERA_X - 0.3, ESCALERA_X, ESCALERA_X + 0.3]:
			alto = maxf(alto, _golpe(_pisos, x, z, g + 0.3, g - 0.4))
		if alto > -100.0:
			res.append(Vector2(z, maxf(alto, suelo)))
		z += 0.25
	res.append(Vector2(ESCALERA_Z.y + 0.25, suelo))
	return res

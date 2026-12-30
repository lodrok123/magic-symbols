extends RefCounted
## Recoge de la maqueta de Codex (ya construida, sin juntar) la plaza alta de la Mourindade y su fondo, junta las mallas por material
## y las guarda en res://arte/terra_fina_pueblo/. NO se lanza solo: lo llama la copia parcheada de `valle.gd` que escribe `exportar.py`.
##
## También la casa de Mid por dentro (puerta 29): `casa_mid_interior.scn`, sin juntar mallas (llamas y telas se mueven en coordenadas propias).
## Todo queda en las coordenadas de la maqueta (Mid = 1,65); el nivel escala la raíz a 1/1,65.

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
## El talud al sur de la plaza alta, que en la maqueta se ve pelado desde la cámara A (no se pisa). Se siembra con piezas de la propia
## maqueta, a escala UNIFORME, y nada asoma por encima de SUR_TOPE (se hunde lo que haga falta).
## [pieza, ancho mínimo, ancho máximo, peso]
const SUR_PIEZAS := [
	["roca_musgosa", 1.5, 2.7, 3], ["helecho_ancho", 1.0, 1.6, 3], ["arbusto", 1.0, 1.7, 2], ["arbusto_flores", 0.9, 1.4, 1],
	["helechos_cueva", 1.0, 1.5, 2], ["setas_azules", 0.8, 1.3, 1],
]
const SUR_TOPE := 4.95
## A partir de este tamaño en planta una malla no se decide por su centro: se reparte triángulo a triángulo.
const GRANDE := 8.0
## Ancho de los trozos en que se junta (para que la cámara descarte lo que no ve).
const TROZO := 14.0

var _app: Object
var _materiales: Dictionary = {}          ## material original -> material propio
var _por_clave: Dictionary = {}           ## huella del material -> material propio
var _lotes: Dictionary = {"plaza": {}, "fondo": {}}
var _raices: Dictionary = {}
var _faroles := PackedVector3Array()
var _puente: Array = []                   ## triángulos (mundo) del puente, para su perfil
var _cuenta: Dictionary = {"plaza": 0, "fondo": 0, "fuera": 0}


func exportar(app: Object, world: Node3D) -> void:
	_app = app
	if OS.has_environment("TF_SOLO_INTERIOR"):
		exportar_interior(app)
		return
	for nombre in ["plaza", "fondo"]:
		var r := Node3D.new()
		r.name = "Mourindade" + String(nombre).capitalize()
		_raices[nombre] = r
	_sembrar_sur(app)
	for hijo in world.get_children():
		_recoger(hijo, Transform3D.IDENTITY, false)
	for nombre in ["plaza", "fondo"]:
		_montar(nombre)
	var plaza: Node3D = _raices["plaza"]
	plaza.set_meta("faroles", _faroles)
	plaza.set_meta("puente_perfil", _perfil_puente())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA))
	for nombre in ["plaza", "fondo"]:
		var raiz: Node3D = _raices[nombre]
		var escena := PackedScene.new()
		var err := escena.pack(raiz)
		var ruta: String = CARPETA + "mourindade_" + String(nombre) + ".scn"
		if err == OK:
			err = ResourceSaver.save(escena, ruta, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			push_error("No se pudo guardar " + ruta + ": " + error_string(err))
			return
		print("GUARDADO ", ruta, " · ", _medir(raiz), " · ", "%.2f MB" % (float(FileAccess.open(ruta, FileAccess.READ).get_length()) / 1048576.0))
	print("faroles: ", _faroles.size(), " · piezas: ", _cuenta, " · materiales: ", _por_clave.size())
	print("EXPORTADO")
	for r in _raices.values():
		(r as Node).free()
	exportar_interior(app)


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


func _sembrar_sur(app: Object) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 1230
	var bolsa: Array = []
	for pieza: Array in SUR_PIEZAS:
		for _i in int(pieza[3]):
			bolsa.append(pieza)
	for lado: float in [-1.0, 1.0]:
		# Entre la escalera (|x| < 7,4) y el final de la plaza.
		var x := 8.2
		while x < 26.5:
			var z := -0.5
			while z < 3.6:
				var pieza: Array = bolsa[azar.randi_range(0, bolsa.size() - 1)]
				var px := lado * (x + azar.randf_range(-0.6, 0.6))
				var pz := z + azar.randf_range(-0.35, 0.35)
				var ancho := azar.randf_range(pieza[1], pieza[2])
				var obj: MeshInstance3D = app.use_mesh("meshy/piezas/" + String(pieza[0]), px, app.grade(px, pz) - 0.3, pz, ancho, 0.0, 0.0, azar.randf_range(0.0, TAU))
				var caja: AABB = obj.transform * obj.mesh.get_aabb()
				obj.position.y -= maxf(0.0, caja.end.y - SUR_TOPE)
				z += 1.35
			x += 1.75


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
	return ""


func _recoger(nodo: Node, padre: Transform3D, galeria: bool) -> void:
	if not (nodo is Node3D):
		return
	# Lo que la maqueta esconde cuando tapa a Mid (casas del primer plano, toldos, la boca sur) es de fuera del trozo.
	if nodo in _app.hideables:
		return
	var n3 := nodo as Node3D
	var t: Transform3D = padre * n3.transform
	galeria = galeria or nodo.has_meta("galeria_tf")
	if nodo.scene_file_path.begins_with("res://arte/modelos/"):
		_vecino(n3, t, galeria)
		return
	if nodo is OmniLight3D:
		var d := _destino(t.origin, galeria)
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
	if d != "plaza":
		return
	var npc := (load(n.scene_file_path) as PackedScene).instantiate() as Node3D
	npc.name = "Vecino_%d" % (_raices[d] as Node).get_child_count()
	npc.transform = t
	(_raices[d] as Node3D).add_child(npc)
	npc.owner = _raices[d]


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
	if id.begins_with("TF04_Farol") and destino == "plaza":
		if _faroles.is_empty() or _faroles[_faroles.size() - 1].distance_to(centro) > 0.4:
			_faroles.append(centro)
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
		# Triángulos que van a cada destino.
		var reparto: Dictionary = {}
		if not grande or telon:
			reparto[destino] = idx
		else:
			# En dos variables: un PackedArray sacado de un diccionario es una copia y lo añadido se perdería.
			var a_plaza := PackedInt32Array()
			var a_fondo := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				var medio: Vector3 = (w[idx[i]] + w[idx[i + 1]] + w[idx[i + 2]]) / 3.0
				var d := _destino(medio, galeria)
				if d == "plaza":
					a_plaza.append_array(PackedInt32Array([idx[i], idx[i + 1], idx[i + 2]]))
				elif d == "fondo":
					a_fondo.append_array(PackedInt32Array([idx[i], idx[i + 1], idx[i + 2]]))
			reparto = {"plaza": a_plaza, "fondo": a_fondo}
		for d in reparto:
			var tri: PackedInt32Array = reparto[d]
			if d == "" or tri.is_empty():
				continue
			_cuenta[d] += 1
			_anadir(String(d), propio, mi.cast_shadow, floori(centro.x / TROZO), a, w, normales, base, espejo, tri)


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
func _montar(nombre: String) -> void:
	var raiz: Node3D = _raices[nombre]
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
				mi.owner = raiz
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


## Altura de la cara de arriba del puente a lo largo de x (en z = -5), para que la jugadora suba por el arco.
func _perfil_puente() -> PackedVector2Array:
	var res := PackedVector2Array()
	for k in range(-16, 17):
		var x := float(k) * 0.25
		var alto := -100.0
		for i in range(0, _puente.size(), 3):
			var golpe: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 30.0, -5.02), Vector3.DOWN, _puente[i], _puente[i + 1], _puente[i + 2])
			if golpe != null:
				alto = maxf(alto, (golpe as Vector3).y)
		if alto > -100.0:
			res.append(Vector2(x, alto))
	return res

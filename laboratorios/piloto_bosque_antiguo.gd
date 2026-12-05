extends "res://laboratorios/piloto_arte_entorno.gd"
## Segunda dirección: bosque antiguo, taludes de musgo y santuario de piedra.
## Recursos de Fantasy Forest / Meadows / Stylescape HD / Lost Cave, sin cambiar el agua.

const RUTA_BOSQUE: Array[Vector2] = [Vector2(6.5, 19.5), Vector2(8.7, 17.7), Vector2(9.7, 15.5), Vector2(11.6, 13.4), Vector2(12.5, 12.4), Vector2(12.5, 9.3), Vector2(12, 7), Vector2(12, 4)]
const MONTICULOS: Array[Vector4] = [Vector4(5.2,16.3,3.8,0.38), Vector4(11.9,17.1,3.3,0.32), Vector4(6.1,14.1,2.8,0.26), Vector4(14.3,15.5,3.6,0.35), Vector4(19.4,17.2,3.4,0.38), Vector4(23,15.8,4.0,0.30), Vector4(25.7,14.2,3.0,0.26), Vector4(23,4.7,4.0,0.40), Vector4(5.7,5.0,3.5,0.32), Vector4(19.2,6.7,3.5,0.34)]
const ACABADO: Dictionary = {
	"tinte_hierba": Vector3(0.50, 0.63, 0.51), "contraste_hierba": 0.18, "sat_hierba": 0.72,
	"relieve_hierba_tex": 0.14, "relieve_hierba_k": 0.10,
	"macro_hierba": 0.65, "macro_escala": 0.70,
	"macro_oscuro": Vector3(0.84, 0.90, 0.82), "macro_claro": Vector3(1.04, 1.06, 0.94),
	"zona_frio": Vector3(0.57, 0.74, 0.71), "zona_sol": Vector3(1.03, 1.02, 0.94),
	"fuerza_corro": 0.0, "fuerza_calva": 0.0, "tinte_arena": Vector3(0.68, 0.76, 0.62),
}
var _materiales_bosque: Dictionary = {}
var _colisiones_bosque: Node3D
var _roquedos: Array[Vector3] = [] # x, z, radio del pie; alimenta manchas y exclusión de hierba.
var _claros_bosque: Array[Vector3] = []
var _revision_solidez := 0
var _suelo_fondo_bosque: Material
var _realces_base: Dictionary = {}
var _bloqueos_anadidos: Dictionary = {}

func _ready() -> void:
	super._ready()
	_rotulo_piloto.text = "BOSQUE ANTIGUO · V2\nCtrl+F1 comparar · Ctrl+1..5 visitar · Ins cámara"
	call_deferred("_refrescar_solidez", _revision_solidez)

func _guardar_base() -> void:
	super._guardar_base()
	_realces_base = Terreno3D.realces.duplicate(true)
	_registrar_monticulos(true)
	for k in ACABADO:
		if not _params_originales.has(k):
			_params_originales[k] = _mat_suelo.get_shader_parameter(k)
	_colisiones_bosque = Node3D.new()
	_colisiones_bosque.name = "ColisionesBosqueAntiguo"
	add_child(_colisiones_bosque)
	# Retirar los adornos dispersos del claro; la composición nueva coloca sus propios grupos.
	for n in _props.get_children():
		if n is MultiMeshInstance3D and not _ocultos.has(n):
			var nombre := String(n.name)
			for id in ["seta", "flor", "musgo", "pn_", "shd_", "hoja"]:
				if nombre.begins_with("lote_" + id):
					_ocultos.append(n)
					break

func _distancia_ruta(p: Vector2) -> float:
	var distancia := 10000.0
	for i in RUTA_BOSQUE.size() - 1:
		var a := RUTA_BOSQUE[i] * S
		var ab := (RUTA_BOSQUE[i + 1] - RUTA_BOSQUE[i]) * S
		distancia = minf(distancia, p.distance_to(a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0, 1)))
	return distancia

func _bosque_piloto() -> void:
	# Borde escalonado y asimétrico; no una especie y una escala repetidas por casilla.
	for x in range(1, 30, 2):
		for y in [0.25, 21.7]:
			var q: Vector2 = Vector2(x + _rng.randf_range(-0.25, 0.4), y)
			_arbol(q, _rng.randi_range(1, 4), _rng.randf_range(8.0, 11.5))
			var afuera := (q - Vector2(15, 11)).normalized()
			_arbol(q + afuera * 2.3 + Vector2(_rng.randf_range(-0.7, 0.7), 0), _rng.randi_range(1, 4), _rng.randf_range(10, 14), false)
	for y in range(2, 21, 2):
		if y in [10, 11]:
			continue
		for x in [0.3, 29.5]:
			_arbol(Vector2(x, y + _rng.randf_range(-0.35, 0.35)), _rng.randi_range(1, 4), _rng.randf_range(8.5, 12.5))
			_arbol(Vector2(x + (-2.0 if x < 15 else 2.0), y - 0.3), _rng.randi_range(1, 4), _rng.randf_range(10, 14), false)
	# Troncos de primer y segundo plano que crean bolsas de bosque dentro del antiguo vacío.
	for dato in [
		[Vector2(5.2, 16.3), 1, 9.8], [Vector2(14.8, 17.6), 3, 9.0],
		[Vector2(18.9, 14.8), 2, 10.2], [Vector2(25.7, 17.9), 4, 10.5],
		[Vector2(22.7, 20.0), 1, 9.8], [Vector2(9.0, 19.8), 4, 8.0],
		[Vector2(5.5, 8.2), 3, 10.4], [Vector2(18.3, 4.7), 1, 11.2],
		[Vector2(23.0, 2.1), 2, 10.3], [Vector2(27.2, 5.2), 3, 10.5],
		[Vector2(20.3, 2.5), 4, 8.8], [Vector2(26.0, 7.6), 1, 9.0],
		[Vector2(11.9, 17.1), 2, 6.8],
	]:
		_arbol(dato[0], dato[1], dato[2])
	# Recinto sólido del mapa: conservar la correspondencia visual y variar los fustes.
	for y in range(1, 21):
		for x in range(1, 29):
			if _letra(Vector2i(x, y)) == "#":
				_arbol(Vector2(x + 0.5, y + 0.5), 2 if (x + y) % 2 == 0 else 4, _rng.randf_range(6.0, 7.5), false)
	_claros_bosque = [Vector3(8.5 * S, 17 * S, 3.2), Vector3(22.8 * S, 15.8 * S, 4.0), Vector3(24 * S, 4.7 * S, 2.5)]

func _arbol(q: Vector2, variante: int, alto: float, colision: bool = true, y: float = ALTO) -> void:
	var p := q * S
	_arboles_piloto.append(p)
	var ruta := PN + "pn_fantasyforest_bigtree%d.tscn" % variante
	var perimetro := q.x < 1.5 or q.x > 28.5 or q.y < 1.5 or q.y > 20.5
	if perimetro and variante != 1:
		ruta = PN + ("pn_meadows_oak3.tscn" if variante % 2 == 0 else "pn_meadows_elm2.tscn")
	_asset(ruta, Vector3(p.x, y - 0.12, p.y), alto, "arbol")
	if colision and q.x > 1 and q.x < 29 and q.y > 1 and q.y < 21:
		_colision_tronco(Vector3(p.x, y, p.y), alto * 0.075)
	# Hojarasca, raíces y musgo conectan el pie del árbol con el suelo.
	if q.x > 0.5 and q.x < 29.5 and q.y > 1 and q.y < 20.5 and absf(y - ALTO) < 0.1:
		_pieza_bosque(PN + "pn_fantasyforest_deadleaves2.tscn", Vector3(p.x, y + 0.012, p.y), 1.7, "hojas", true)
		if _distancia_ruta(p) > 3.0:
			_asset(PN + "pn_fantasyforest_smallroot%d.tscn" % _rng.randi_range(1, 2), Vector3(p.x + 0.65, y - 0.05, p.y + 0.2), 0.48, "madera")

func _talud_piloto() -> void:
	# La tapa conserva su cota jugable. La masa visible la forman rocas del pack con musgo pintado.
	_tapa_organica()
	for dato in [
		[Vector2(8.4, 6.25), 1, 2.25], [Vector2(10.0, 6.5), 3, 1.85],
		[Vector2(14.2, 6.5), 2, 2.05], [Vector2(15.7, 6), 4, 2.4],
		[Vector2(7.9, 4.5), 5, 2.8], [Vector2(16.1, 4.3), 1, 2.8],
		[Vector2(8.8, 2.8), 2, 3.2], [Vector2(10.0, 1.8), 3, 2.4],
		[Vector2(15.8, 2.0), 4, 2.8], [Vector2(16.4, 3), 5, 2.6],
	]:
		_roca(dato[0], dato[1], dato[2], ALTO - 0.25, true)
	# Arboleda que enmarca el santuario desde ambos lados del ascenso.
	_arbol(Vector2(8.8, 3.8), 1, 10.2, true, ALTO + 2.0 * Terreno3D.ALTO_NIVEL)
	_arbol(Vector2(15.8, 4.3), 3, 9.5, true, ALTO + 2.0 * Terreno3D.ALTO_NIVEL)
	var superior := ALTO + 2.0 * Terreno3D.ALTO_NIVEL
	var arco := _asset("res://arte/lostcave/piezas/lost_shrinearch.tscn", Vector3(12.15 * S, superior - 0.03, 3.25 * S), 3.3, "roca")
	if arco != null:
		arco.rotation.y = 0
	_asset("res://arte/piezas/estatua_piedra.tscn", Vector3(12.15 * S, superior, 3.3 * S), 1.15, "roca")
	for q in [Vector2(10.6, 4), Vector2(13.8, 4), Vector2(9.4, 5.8), Vector2(15.1, 5.5)]:
		_grupo_elevado(q * S, superior, 1.1)
	for q in [Vector2(10.2, 8.9), Vector2(14.0, 8.7)]:
		var p: Vector2 = q * S
		var farol := _asset("res://arte/fantasy_env/piezas/fe_streetlight_01a.tscn", Vector3(p.x, ALTO - 0.04, p.y), 1.55, "madera")
		if farol != null:
			farol.rotation.y = PI if q.x > 12 else 0.0
	for q in [Vector2(9.5, 7.4), Vector2(14.8, 7.5)]:
		_grupo(q * S, 1.05, false)
	var escalera := get_node_or_null("EscalerasLab")
	if escalera != null:
		for obj in escalera.find_children("*", "MeshInstance3D", true, false):
			var mi := obj as MeshInstance3D
			if mi.mesh is BoxMesh or mi.mesh is PlaneMesh:
				continue
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i)
				if mat is StandardMaterial3D and String(mat.resource_path).contains("Stair"):
					_materiales_escalera[[mi, i]] = [mi.get_surface_override_material(i), _piedra_pintada(mat)]

func _tapa_organica() -> void:
	super._tapa_organica()
	for nombre in ["CespedTaludOrganico", "FaldaTaludContinua"]:
		var mi := _vestido.get_node_or_null(nombre) as MeshInstance3D
		if mi != null:
			var st := SurfaceTool.new()
			st.create_from(mi.mesh, 0)
			st.generate_tangents()
			mi.mesh = st.commit()

func _ribera_y_apoyos() -> void:
	# Agrupaciones asimétricas sobre el margen seco; no se añade geometría al cauce o al fondo.
	for q in [Vector2(3.2, 9.15), Vector2(6.4, 12.85), Vector2(9.4, 9.0), Vector2(17, 12.9), Vector2(20.5, 9.2), Vector2(25.7, 12.8), Vector2(28, 9.1)]:
		_roca(q, _rng.randi_range(1, 5), _rng.randf_range(0.5, 0.95), ALTO - 0.12, false)
		_grupo(q * S + Vector2(0, -0.5 if q.y < 10 else 0.5), 0.9, false)
	for q in [Vector2(11.35, 12.35), Vector2(13.6, 12.5), Vector2(11.2, 9.4), Vector2(13.7, 9.2)]:
		_roca(q, 4, 0.45, ALTO - 0.16, false)
	# Restos de calzada, con una escala intermedia que conecta tierra, puente y peldaños.
	for i in range(3, 12):
		var t := float(i - 3) / 8.0
		var p := (RUTA_BOSQUE[1].lerp(RUTA_BOSQUE[3], t)) * S
		p += Vector2(_rng.randf_range(-0.28, 0.28), _rng.randf_range(-0.2, 0.2))
		_pieza_bosque(SH + "shd_cobblestone_base_floor_broken_01.tscn", Vector3(p.x, ALTO - 0.035, p.y), _rng.randf_range(0.45, 0.8), "roca", true)

func _grupos_vegetales() -> void:
	# Roquedos de tamaño suficiente para dividir el claro en espacios reconocibles.
	for dato in [
		[Vector2(4.2, 17.9), 2, 1.4], [Vector2(6.1, 14.1), 1, 1.35],
		[Vector2(14.3, 15.5), 4, 1.65], [Vector2(16.8, 18.7), 5, 1.5],
		[Vector2(11.4, 16.3), 3, 1.1],
		[Vector2(19.4, 17.2), 3, 1.8], [Vector2(25.7, 14.2), 1, 1.65],
		[Vector2(21.3, 5.5), 2, 1.45], [Vector2(26.1, 3.0), 3, 1.9],
		[Vector2(5.7, 5.0), 5, 1.7], [Vector2(3.7, 7.0), 4, 1.3],
	]:
		_roca(dato[0], dato[1], dato[2], ALTO - 0.18, true)
		_grupo(dato[0] * S + Vector2(1.0, 0.5), 1.35, false)
	# Corros grandes: familias coherentes, no pequeñas piezas distribuidas de forma uniforme.
	for q in [Vector2(5, 18.3), Vector2(6.5, 16), Vector2(6.8, 13.3), Vector2(14.8, 13.5), Vector2(13.8, 18.5), Vector2(17, 16), Vector2(20, 19), Vector2(24, 18.7), Vector2(26.3, 16), Vector2(19.5, 4), Vector2(22.3, 6.8), Vector2(25.5, 6.5), Vector2(26.5, 2.4), Vector2(6.8, 8.7)]:
		_grupo(q * S, _rng.randf_range(1.1, 1.65), false)
	for p in _arboles_piloto:
		var hacia_dentro := (Vector2(15 * S, 11 * S) - p).normalized()
		var centro := p + hacia_dentro * 1.6
		if _seguro(centro, 2.0):
			_grupo(centro, _rng.randf_range(1.0, 1.5), false)
	# Madera y setas en puntos húmedos, con base de hojas y helechos.
	for q in [Vector2(17.7, 15.9), Vector2(22.6, 2.7), Vector2(5.7, 14.6)]:
		_pieza_bosque(SH + "shd_fallenlog_02.tscn", Vector3(q.x * S, ALTO - 0.08, q.y * S), 2.5, "madera", true)
		_asset(PN + "pn_fantasyforest_mushroomsstack_7.tscn", Vector3(q.x * S + 0.4, ALTO + 0.04, q.y * S), 0.32, "seta")

func _roca(q: Vector2, variante: int, alto: float, y: float, solida: bool) -> void:
	var p := q * S
	var n := _asset(PN + "pn_fantasyforest_mossyrock_%d.tscn" % variante, Vector3(p.x, y, p.y), alto, "roca")
	if n == null:
		return
	var caja := _caja(n, Transform3D.IDENTITY)
	var radio := minf(maxf(caja.size.x, caja.size.z) * 0.38, alto * 1.2)
	_roquedos.append(Vector3(p.x, p.y, radio))
	if solida:
		_colision_roca(p, y, radio * 0.85, alto)
	# Plantas bajas recubren la base, pero no la lectura de la silueta.
	if alto < 2.0:
		for i in 3:
			var a := _rng.randf() * TAU
			var pp := p + Vector2(cos(a), sin(a)) * radio * 0.9
			if _seguro(pp, 1.5):
				_asset(PN + "pn_fantasyforest_largefern3.tscn", Vector3(pp.x, ALTO - 0.04, pp.y), 0.48, "planta")

func _grupo(p: Vector2, escala: float, con_roca: bool) -> void:
	if not _seguro(p, 1.3):
		return
	_plantas.append(p)
	if con_roca:
		_roca(p / S, _rng.randi_range(1, 5), 0.7 * escala, ALTO - 0.12, false)
	for i in 7:
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * 1.35 * escala
		var pp := p + Vector2(cos(a), sin(a)) * d
		if _seguro(pp, 1.35):
			_asset(PN + "pn_fantasyforest_largefern%d.tscn" % (2 if i % 2 else 3), Vector3(pp.x, ALTO - 0.02, pp.y), _rng.randf_range(0.33, 0.70) * escala, "planta")
	if _seguro(p, 2.3):
		_asset(PN + "pn_fantasyforest_bush%d.tscn" % _rng.randi_range(1, 3), Vector3(p.x, ALTO - 0.05, p.y), _rng.randf_range(0.6, 1.0) * escala, "arbusto")
	for i in 8:
		var pp := p + Vector2(_rng.randf_range(-1.9, 1.9), _rng.randf_range(-1.9, 1.9)) * escala
		if _seguro(pp, 1.25):
			_asset(PN + "pn_fantasyforest_grass%d.tscn" % (2 if i % 2 else 3), Vector3(pp.x, ALTO - 0.02, pp.y), _rng.randf_range(0.18, 0.35) * escala, "hierba")
	for i in 3:
		var pp := p + Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.5, 1.5)) * escala
		if _seguro(pp, 1.5):
			_asset(SH + ("shd_flower_white_04.tscn" if i % 2 else "shd_flower_pink_03.tscn"), Vector3(pp.x, ALTO - 0.015, pp.y), 0.25 * escala, "flor")
	if _rng.randf() < 0.35:
		_asset(PN + "pn_fantasyforest_smallmushroom_3.tscn", Vector3(p.x + 0.2, ALTO - 0.01, p.y - 0.3), 0.22, "seta")
	_pieza_bosque(PN + "pn_fantasyforest_deadleaves3.tscn", Vector3(p.x, ALTO + 0.008, p.y), 1.7 * escala, "hojas", true)

func _grupo_elevado(p: Vector2, y: float, escala: float) -> void:
	for i in 6:
		var pp := p + Vector2(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.8, 0.8)) * escala
		_asset(PN + "pn_fantasyforest_largefern2.tscn", Vector3(pp.x, y - 0.02, pp.y), _rng.randf_range(0.30, 0.55) * escala, "planta")
	_asset(PN + "pn_fantasyforest_bush2.tscn", Vector3(p.x, y - 0.05, p.y), 0.65 * escala, "arbusto")

func _asset(ruta: String, p: Vector3, alto: float, tipo: String) -> Node3D:
	return _pieza_bosque(ruta, p, alto, tipo, false)

func _pieza_bosque(ruta: String, p: Vector3, tam: float, tipo: String, ancho: bool) -> Node3D:
	if not ResourceLoader.exists(ruta):
		push_error("Bosque antiguo: falta " + ruta)
		return null
	if not _escenas_piloto.has(ruta):
		_escenas_piloto[ruta] = load(ruta)
	var n := (_escenas_piloto[ruta] as PackedScene).instantiate() as Node3D
	_vestido.add_child(n)
	var caja := _caja(n, Transform3D.IDENTITY)
	var dimension := maxf(caja.size.x, caja.size.z) if ancho else caja.size.y
	if dimension < 0.0001:
		n.queue_free()
		return null
	var factor := tam / dimension
	n.scale = Vector3.ONE * factor
	n.rotation.y = _rng.randf() * TAU
	var ancla := Vector3(caja.get_center().x, caja.position.y, caja.get_center().z)
	if tipo == "arbol":
		ancla = Vector3(0, caja.position.y, 0)
	n.position = p - n.basis * ancla
	if absf(p.y - ALTO) < 0.5:
		n.position.y += _altura_monticulo(Vector2(p.x, p.z))
	if tipo == "arbol":
		n.position.y -= tam * (0.13 if ruta.contains("fantasyforest") else 0.035)
	for obj in n.find_children("*", "CollisionObject3D", true, false):
		(obj as CollisionObject3D).collision_layer = 0
		(obj as CollisionObject3D).collision_mask = 0
	for obj in n.find_children("*", "MeshInstance3D", true, false):
		var mi := obj as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var original := mi.get_active_material(i)
			if original is StandardMaterial3D:
				mi.set_surface_override_material(i, _material_bosque(original, tipo))
	return n

func _material_bosque(original: StandardMaterial3D, tipo: String) -> Material:
	var clave := original.resource_path + "/" + original.resource_name + "/" + tipo
	if _materiales_bosque.has(clave):
		return _materiales_bosque[clave]
	var mat: Material
	if tipo == "roca":
		mat = _piedra_pintada(original)
	elif original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and tipo not in ["flor", "seta", "hojas"]:
		var hojas := ShaderMaterial.new()
		hojas.shader = load("res://laboratorios/bosque_follaje.gdshader")
		hojas.set_shader_parameter("textura", original.albedo_texture)
		if tipo in ["hierba", "planta"]:
			hojas.set_shader_parameter("verde_bajo", Vector3(0.018, 0.050, 0.012))
			hojas.set_shader_parameter("verde_alto", Vector3(0.075, 0.14, 0.032))
			hojas.set_shader_parameter("normal_suave", 0.28)
			hojas.set_shader_parameter("movimiento", 0.012)
		mat = hojas
	elif tipo in ["arbol", "madera"]:
		var corteza := ShaderMaterial.new()
		corteza.shader = load("res://laboratorios/bosque_corteza.gdshader")
		corteza.set_shader_parameter("textura", original.albedo_texture)
		corteza.set_shader_parameter("normal_tex", original.normal_texture)
		corteza.set_shader_parameter("usa_normal", original.normal_enabled and original.normal_texture != null)
		mat = corteza
	else:
		var copia := original.duplicate() as StandardMaterial3D
		copia.roughness = 1.0
		copia.metallic_specular = 0.08
		copia.normal_scale = 0.5
		if tipo == "hojas":
			copia.albedo_color = Color(0.40, 0.45, 0.30)
		elif tipo == "flor":
			copia.albedo_color = Color(0.67, 0.66, 0.60)
		mat = copia
	_materiales_bosque[clave] = mat
	return mat

func _piedra_pintada(mat: StandardMaterial3D) -> ShaderMaterial:
	var nueva := ShaderMaterial.new()
	nueva.shader = load("res://laboratorios/bosque_piedra.gdshader")
	nueva.set_shader_parameter("textura", mat.albedo_texture)
	nueva.set_shader_parameter("normal_tex", mat.normal_texture)
	nueva.set_shader_parameter("usa_normal", mat.normal_enabled and mat.normal_texture != null)
	nueva.set_shader_parameter("textura_musgo", load("res://arte/pure_nature/texturas/PureNature_FantasyForest__T_Moss01_a.png"))
	nueva.set_shader_parameter("musgo_pintado", 0.0)
	nueva.set_shader_parameter("musgo", 0.95 if mat.resource_name.contains("Stones") else 0.72)
	if mat.resource_name.contains("Stair") or mat.resource_name.contains("Cobblestone"):
		nueva.set_shader_parameter("musgo", 0.22)
	nueva.set_shader_parameter("labio", 1.0 if mat.resource_name.contains("Cliff") else 0.0)
	return nueva

func _suelo_piloto() -> void:
	super._suelo_piloto()
	var sh := _mat_suelo.shader
	var codigo := sh.code
	var inicio := codigo.find("vec4 pz = texture(piloto_zonas")
	var fin := codigo.find("vec4 e = texture(estado_juego", inicio)
	assert(inicio >= 0 and fin > inicio)
	var mezcla := """vec4 pz = texture(piloto_zonas, c / lado);
	float ruido_bosque = texture(campo, c / lado * 12.0 + vec2(0.17, 0.43)).a;
	float detalle_bosque = texture(campo, c / lado * 58.0).b;
	vec3 manto = mix(vec3(0.085, 0.15, 0.055), vec3(0.15, 0.21, 0.08), smoothstep(0.15, 0.82, ruido_bosque));
	col = mix(col, mix(col, manto, 0.40), w.r * piloto_fuerza);
	col = mix(col, col * vec3(0.55, 0.68, 0.55), pz.g * w.r * piloto_fuerza * 0.70);
	vec3 humus = mix(vec3(0.082, 0.075, 0.039), vec3(0.15, 0.135, 0.065), detalle_bosque);
	col = mix(col, humus, pz.g * w.r * piloto_fuerza * 0.26);
	vec3 tierra_bosque = mix(mt(t, m) * vec3(0.44, 0.50, 0.40), vec3(0.20, 0.155, 0.085), 0.68);
	float borde_senda = smoothstep(0.14, 0.88, pz.r + (detalle_bosque - 0.5) * 0.28);
	col = mix(col, tierra_bosque, borde_senda * w.r * piloto_fuerza * 0.94);
	"""
	codigo = codigo.substr(0, inicio) + mezcla + codigo.substr(fin)
	# Profundidad en las sombras SOLO del terreno terrestre: el global compartido con el agua no cambia.
	codigo = codigo.replace("global uniform vec4 amb_sombra;", "global uniform vec4 amb_sombra;\nuniform vec3 sombra_bosque = vec3(0.045, 0.075, 0.080);")
	codigo = codigo.replace("mix(amb_sombra.rgb, vec3(1.0), luz)", "mix(mix(amb_sombra.rgb, sombra_bosque, piloto_fuerza), vec3(1.0), luz)")
	sh.code = codigo
	# Añadir contacto bajo las masas de roca y las matas, no manchas sin relación con las piezas.
	var tex := _mat_suelo.get_shader_parameter("piloto_zonas") as ImageTexture
	var img := tex.get_image()
	for iz in img.get_height():
		for ix in img.get_width():
			var p := Vector2((ix + 0.5) / 8.0, (iz + 0.5) / 8.0) * S
			var color := img.get_pixel(ix, iz)
			var ondula := _vruido(p / 1.8, 805)
			color.r = 1.0 - smoothstep(0.35 + ondula * 0.15, 0.95 + ondula * 0.20, _distancia_ruta(p))
			for r in _roquedos:
				var d := p.distance_to(Vector2(r.x, r.y))
				if d < r.z + 1.4:
					color.g = maxf(color.g, 1.0 - smoothstep(r.z * 0.5, r.z + 1.4, d))
			img.set_pixel(ix, iz, color)
	tex.update(img)
	_suelo_fondo_bosque = _mat_suelo

func _fondo_terrestre() -> void:
	super._fondo_terrestre()
	_modelar_monticulos()
	# Copas medias cierran los huecos entre los grandes troncos y el horizonte plano.
	for x in range(1, 30, 2):
		for y in [-1.4, 22.8]:
			_asset(PN + "pn_meadows_oak%d.tscn" % (3 if x % 3 else 4), Vector3((x + 0.8) * S, ALTO - 0.12, y * S), _rng.randf_range(5.0, 6.5), "arbol")
	for q in [Vector2(21.2, 3.8), Vector2(26.5, 5.7), Vector2(3.4, 18.5), Vector2(17, 18.8)]:
		_asset(PN + "pn_meadows_oak4.tscn", Vector3(q.x * S, ALTO - 0.12, q.y * S), 5.2, "arbol")

func _hierba_piloto() -> void:
	_hierba_nueva = load("res://laboratorios/bosque_hierba_relieve.gd").new()
	_hierba_nueva.name = "HierbaBosqueAntiguo"
	_hierba_nueva.brillo = 0.8
	_hierba_nueva.albedos_eow = false
	_hierba_nueva.color_base = Color(0.24, 0.36, 0.17)
	_hierba_nueva.color_punta = Color(0.44, 0.55, 0.26)
	_hierba_nueva.atlas_tarjetas = ""
	_hierba_nueva.densidad = 13.0
	_hierba_nueva.flores_por_unidad = 0.02
	_hierba_nueva.semilla = 51226
	_hierba_nueva.casilla = S
	add_child(_hierba_nueva)
	_hierba_nueva.sembrar(Rect2(0, 0, _lado * S, 22 * S), ALTO, _peso_piloto, true, _altura_piloto)
	_hierba_nueva.set_estado(Mundo3D.textura_estados(), _tex_pisado, S, float(_lado))
	_hierba_nueva.poner_recibe_sombra(true)
	_hierba_nueva.set_radio(4)
	_hierba_nueva.actualizar(_jugador.position, true)

func _peso_piloto(x: float, z: float) -> float:
	var p := Vector2(x, z)
	if not _seguro(p, 0.62):
		return 0.0
	for r in _roquedos:
		if p.distance_to(Vector2(r.x, r.y)) < r.z * 0.75:
			return 0.0
	var n := _vruido(p / 2.0, 821)
	var peso := lerpf(0.40, 0.98, smoothstep(0.16, 0.80, n))
	for c in _claros_bosque:
		peso *= lerpf(0.48, 1.0, smoothstep(c.z * 0.5, c.z, p.distance_to(Vector2(c.x, c.y))))
	return peso * smoothstep(0.62, 1.3, _distancia_ruta(p))

func _altura_piloto(x: float, z: float) -> float:
	return lerpf(0.42, 0.72, _vruido(Vector2(x, z) / 1.8, 823))

func _colision_tronco(p: Vector3, radio: float) -> void:
	var forma := CylinderShape3D.new()
	forma.radius = radio
	forma.height = 3.0
	var y := _altura_monticulo(Vector2(p.x, p.z)) if p.y < ALTO + 0.5 else 0.0
	_cuerpo(p + Vector3.UP * (1.5 + y), forma)

func _colision_roca(p: Vector2, y: float, radio: float, alto: float) -> void:
	var forma := CylinderShape3D.new()
	forma.radius = maxf(radio, 0.2)
	forma.height = maxf(alto, 0.3)
	_cuerpo(Vector3(p.x, y + alto * 0.5 + _altura_monticulo(p), p.y), forma)

func _altura_monticulo(p: Vector2) -> float:
	var altura := 0.0
	for m in MONTICULOS:
		var d := p.distance_to(Vector2(m.x, m.y) * S)
		var k := clampf((m.z - d) / (m.z * Terreno3D.REALCE_BORDE), 0.0, 1.0)
		altura = maxf(altura, m.w * k * k * (3.0 - 2.0 * k))
	return altura

func _registrar_monticulos(activos: bool) -> void:
	Terreno3D.realces = _realces_base.duplicate(true)
	if not activos:
		return
	for m in MONTICULOS:
		var p := Vector2(m.x, m.y) * S
		var r := Vector4(p.x, p.y, m.z, m.w)
		var centro := Vector2i(floori(m.x), floori(m.y))
		var alcance := ceili(m.z / S) + 1
		for dz in range(-alcance, alcance + 1):
			for dx in range(-alcance, alcance + 1):
				var c := centro + Vector2i(dx, dz)
				if not Terreno3D.realces.has(c):
					Terreno3D.realces[c] = []
				(Terreno3D.realces[c] as Array).append(r)

func _modelar_monticulos() -> void:
	for m in MONTICULOS:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var centro := Vector2(m.x, m.y) * S
		for anillo in 10:
			for i in 40:
				var a := TAU * float(i) / 40.0
				var b := TAU * float(i + 1) / 40.0
				var r0 := m.z * float(anillo) / 10.0
				var r1 := m.z * float(anillo + 1) / 10.0
				var p0 := centro + Vector2(cos(a), sin(a)) * r0
				var p1 := centro + Vector2(cos(b), sin(b)) * r0
				var p2 := centro + Vector2(cos(a), sin(a)) * r1
				var p3 := centro + Vector2(cos(b), sin(b)) * r1
				for pp in [p0,p1,p2,p1,p3,p2]:
					var p: Vector2 = pp
					var h := _altura_monticulo(p)
					var nx := (_altura_monticulo(p + Vector2(0.04,0)) - h) / 0.04
					var nz := (_altura_monticulo(p + Vector2(0,0.04)) - h) / 0.04
					st.set_normal(Vector3(-nx,1,-nz).normalized())
					st.set_uv(p / S)
					st.add_vertex(Vector3(p.x,ALTO + h + 0.004,p.y))
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _mat_suelo
		mi.name = "SueloConRelieve"
		_vestido.add_child(mi)

func _cuerpo(p: Vector3, forma: Shape3D) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	cuerpo.position = p
	var col := CollisionShape3D.new()
	col.shape = forma
	cuerpo.add_child(col)
	_colisiones_bosque.add_child(cuerpo)

func poner_piloto(si: bool) -> void:
	super.poner_piloto(si)
	for k in ACABADO:
		_mat_suelo.set_shader_parameter(k, ACABADO[k] if si else _params_originales[k])
	_registrar_monticulos(si)
	_registrar_bloqueos(si)
	if _colisiones_bosque != null:
		for cuerpo in _colisiones_bosque.get_children():
			(cuerpo as StaticBody3D).collision_layer = Terreno3D.CAPA_SOLIDO if si else 0
	_revision_solidez += 1
	call_deferred("_refrescar_solidez", _revision_solidez)
	if si:
		_rotulo_piloto.text = "BOSQUE ANTIGUO · V2\nCtrl+F1 comparar · Ctrl+1..5 visitar · Ins cámara"

func _refrescar_solidez(revision: int) -> void:
	await get_tree().physics_frame
	if revision == _revision_solidez:
		if Terreno3D.fuente is Terreno3D.FuenteNodos:
			(Terreno3D.fuente as Terreno3D.FuenteNodos).reconstruir()
		_registrar_monticulos(piloto_activo)
		_registrar_bloqueos(piloto_activo)

func _registrar_bloqueos(activos: bool) -> void:
	# LabCamaraA usa casillas. Añadir también sus huellas, sin cambiar la fuente del juego ni las paredes.
	for c in _bloqueos_anadidos:
		_bloqueadas.erase(c)
		if _bloqueos_anadidos[c] == null:
			Terreno3D.huellas.erase(c)
		else:
			Terreno3D.huellas[c] = _bloqueos_anadidos[c]
	_bloqueos_anadidos.clear()
	if not activos or not Terreno3D.fuente is Terreno3D.FuenteCasillas:
		return
	for cuerpo in _colisiones_bosque.get_children():
		var forma := (cuerpo.get_child(0) as CollisionShape3D).shape as CylinderShape3D
		var p: Vector3 = cuerpo.position
		var radio := forma.radius
		var c0 := Vector2i(floori((p.x - radio) / S), floori((p.z - radio) / S))
		var c1 := Vector2i(floori((p.x + radio) / S), floori((p.z + radio) / S))
		for z in range(c0.y, c1.y + 1):
			for x in range(c0.x, c1.x + 1):
				var c := Vector2i(x,z)
				if not _en_mapa(c) or (_bloqueadas.has(c) and not _bloqueos_anadidos.has(c)):
					continue
				if not _bloqueos_anadidos.has(c):
					_bloqueos_anadidos[c] = (Terreno3D.huellas[c] as Array).duplicate() if Terreno3D.huellas.has(c) else null
					Terreno3D.huellas[c] = (Terreno3D.huellas[c] as Array).duplicate() if Terreno3D.huellas.has(c) else []
				_bloqueadas[c] = true
				(Terreno3D.huellas[c] as Array).append(Vector3(p.x,p.z,radio))

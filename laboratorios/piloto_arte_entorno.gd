extends "res://laboratorios/lab_camara_perspectiva_3d.gd"
## Piloto independiente: mismo mapa, agua, colisiones y cámara del laboratorio A.
## Tiny Glade: continuidad de materiales. Kena: masas de bosque y recorrido hacia un hito.
## Ctrl+F1 compara el acabado. Ctrl+1..5 visita claro, puente, escalera, bosque y santuario.

const PN := "res://arte/pure_nature/juego/"
const SH := "res://arte/stylescape_hd/piezas/"
const RUTA: Array[Vector2] = [Vector2(6.5, 19.5), Vector2(8.5, 17.8), Vector2(10.3, 15.5), Vector2(12.5, 13.4), Vector2(12.5, 9.4), Vector2(12.0, 7.0), Vector2(12.0, 4.0)]
const VISTAS: Array = [[Vector2i(8, 17), 0.0], [Vector2i(12, 12), 0.0], [Vector2i(12, 9), 0.0], [Vector2i(24, 4), 0.0], [Vector2i(12, 5), 0.0]]
const AJUSTES: Dictionary = {
	"tinte_hierba": Vector3(0.58, 0.68, 0.61), "contraste_hierba": 0.48, "sat_hierba": 0.74,
	"relieve_hierba_tex": 0.40, "macro_hierba": 0.8, "macro_escala": 0.40,
	"macro_oscuro": Vector3(0.73, 0.84, 0.77), "macro_claro": Vector3(1.05, 1.08, 0.91),
	"zona_frio": Vector3(0.68, 0.80, 0.76), "zona_sol": Vector3(1.03, 1.02, 0.94),
	"zona_sendero": Vector3(0.92, 0.89, 0.79), "relieve_hierba_k": 0.28,
}
var piloto_activo := true
var _vestido: Node3D
var _hierba_original: Hierba3D
var _hierba_nueva: Hierba3D
var _ocultos: Array[Node3D] = []
var _params_originales: Dictionary = {}
var _paredes_originales: Dictionary = {}
var _tapas_originales: Array[Node3D] = []
var _materiales_piloto: Dictionary = {}
var _escenas_piloto: Dictionary = {}
var _materiales_escalera: Dictionary = {}
var _plantas: Array[Vector2] = []
var _arboles_piloto: Array[Vector2] = []
var _rng := RandomNumberGenerator.new()
var _rotulo_piloto: Label
var _capapiloto: CanvasLayer

func _ready() -> void:
	super._ready()
	_rng.seed = 5122026
	_vestido = Node3D.new()
	_vestido.name = "VestidoPiloto"
	add_child(_vestido)
	_guardar_base()
	_bosque_piloto()
	_talud_piloto()
	_ribera_y_apoyos()
	_grupos_vegetales()
	_fondo_terrestre()
	_agrupar_assets()
	_suelo_piloto()
	_hierba_piloto()
	_rotulo()
	poner_piloto(true)
	print("PILOTO ARTE: %d árboles, %d grupos vegetales; agua y luz global originales" % [_arboles_piloto.size(), _plantas.size()])

func _guardar_base() -> void:
	_hierba_original = _hierba
	for k in AJUSTES:
		_params_originales[k] = _mat_suelo.get_shader_parameter(k)
	for n in _props.get_children():
		if n is MultiMeshInstance3D:
			var nombre := String(n.name)
			for id in ["pino", "arbol", "sauce", "arbusto", "helecho", "flor", "margarita", "ramas", "raices", "roca", "piedra", "laja_piedra"]:
				if nombre.begins_with("lote_" + id):
					_ocultos.append(n)
	var borde := get_node_or_null("ArteBordeBosque")
	if borde is Node3D:
		_ocultos.append(borde)
	var escalera := get_node_or_null("EscalerasLab")
	if escalera != null:
		for n in escalera.get_children():
			if n is MeshInstance3D and n.mesh is BoxMesh:
				_paredes_originales[n] = n.material_override
			elif n is MeshInstance3D and n.mesh is PlaneMesh:
				_tapas_originales.append(n)
			elif n is BordePiedras3D or (n is Node3D and not n is MeshInstance3D and n.get_child_count() > 0):
				# Conservar el modelo de peldaños; retirar raíces colgantes y helechos de la revisión previa.
				if n is BordePiedras3D or not String(n.name).begins_with("lost_stair"):
					_ocultos.append(n)

func _suelo_piloto() -> void:
	# Shader exclusivo de esta escena. No se toca el shader cacheado ni el material del agua.
	var sh := Shader.new()
	var codigo: String = _mat_suelo.shader.code
	codigo = codigo.replace("shader_type spatial;", "shader_type spatial;\nuniform sampler2D piloto_zonas : hint_default_black, filter_linear, repeat_disable;\nuniform float piloto_fuerza = 0.0;")
	# La mezcla artística va ANTES de quemado, mojado y hielo: sus señales jugables mandan.
	var mezcla := """vec4 pz = texture(piloto_zonas, c / lado);
	col = mix(col, col * vec3(0.64, 0.76, 0.66), pz.g * w.r * piloto_fuerza * 0.62);
	vec3 tierra_pintada = mix(mt(t, m) * vec3(0.58, 0.68, 0.65), vec3(0.22, 0.18, 0.115), 0.52);
	col = mix(col, tierra_pintada, pz.r * w.r * piloto_fuerza * 0.88);
	col = mix(col, col * vec3(0.80, 0.90, 0.74), pz.b * w.r * piloto_fuerza * 0.35);
	vec4 e = texture(estado_juego, uvm);"""
	codigo = codigo.replace("vec4 e = texture(estado_juego, uvm);", mezcla)
	sh.code = codigo
	_mat_suelo.shader = sh
	var n := _lado * 8
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for iz in n:
		for ix in n:
			var p := Vector2((ix + 0.5) / 8.0, (iz + 0.5) / 8.0) * S
			var d := _distancia_ruta(p)
			var ondula := _vruido(p / 1.8, 805)
			var senda := 1.0 - smoothstep(0.65 + ondula * 0.35, 1.5 + ondula * 0.55, d)
			var borde := minf(minf(p.x, _lado * S - p.x), minf(p.y, 22.0 * S - p.y))
			var humus := 1.0 - smoothstep(1.5, 5.3, borde)
			for a in _arboles_piloto:
				if absf(p.x - a.x) < 4.5 and absf(p.y - a.y) < 4.5:
					humus = maxf(humus, 1.0 - smoothstep(0.8, 4.2, p.distance_to(a)))
			var musgo := 1.0 - smoothstep(0.8, 3.2, absf(p.y - 7.0 * S))
			img.set_pixel(ix, iz, Color(senda, humus, musgo, 1.0))
	_mat_suelo.set_shader_parameter("piloto_zonas", ImageTexture.create_from_image(img))

func _distancia_ruta(p: Vector2) -> float:
	var d := 10000.0
	for i in range(RUTA.size() - 1):
		var a := RUTA[i] * S
		var b := RUTA[i + 1] * S
		var ab := b - a
		d = minf(d, p.distance_to(a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)))
	return d

func _seguro(p: Vector2, margen: float = 1.7) -> bool:
	var c := Vector2i(floori(p.x / S), floori(p.y / S))
	if not _en_mapa(c) or not ".,".contains(_letra(c)) or Terreno3D.altura_en(c) != 0:
		return false
	if _distancia_ruta(p) < margen or _casillas_escalera().has(c):
		return false
	# Mantener libre el pie entero de la escalera y ambos accesos al puente.
	if p.x > 10.8 * S and p.x < 13.5 * S and p.y > 6.5 * S and p.y < 13.5 * S:
		return false
	return true

func _bosque_piloto() -> void:
	# Sustituir visualmente la fila de pinos por robles, con una segunda masa detrás.
	var muestras: Array[Vector2] = []
	for x in range(1, 29, 2):
		muestras.append(Vector2(x + 0.3, 0.45))
		muestras.append(Vector2(x + 0.7, 21.6))
	for y in range(2, 21, 2):
		if y not in [10, 11]:
			muestras.append(Vector2(0.35, y + 0.4))
			muestras.append(Vector2(29.35, y + 0.1))
	for q in muestras:
		var p: Vector2 = q * S
		_arboles_piloto.append(p)
		var ruta := PN + ("pn_meadows_oak3.tscn" if _rng.randf() < 0.65 else "pn_meadows_oak4.tscn")
		_asset(ruta, Vector3(p.x, ALTO - 0.12, p.y), _rng.randf_range(4.5, 6.2), "arbol")
		var fuera := (q - Vector2(15, 11)).normalized()
		var pp := p + fuera * _rng.randf_range(2.4, 4.3)
		_asset(PN + "pn_meadows_oak5.tscn", Vector3(pp.x, ALTO - 0.4, pp.y), _rng.randf_range(5.8, 7.8), "arbol")
	# Recinto: cada casilla sólida mantiene un árbol visible.
	for y in range(1, 21):
		for x in range(1, 29):
			var c := Vector2i(x, y)
			if _letra(c) == "#":
				var p := Terreno3D.centro_de(c, ALTO - 0.25)
				_arboles_piloto.append(Vector2(p.x, p.z))
				_asset(PN + "pn_meadows_oak3.tscn", p, 4.4, "arbol")

func _talud_piloto() -> void:
	for q in [Vector2(8.6, 6.4), Vector2(10.0, 6.45), Vector2(14.4, 6.4), Vector2(15.6, 5.7), Vector2(15.7, 4.3), Vector2(8.1, 4.4), Vector2(9, 3.2), Vector2(11, 3.2), Vector2(13, 3.2), Vector2(15, 3.2)]:
		var p: Vector2 = q * S
		_asset(SH + "shd_cliff_01.tscn", Vector3(p.x, ALTO - 0.20, p.y), _rng.randf_range(1.65, 1.85), "roca")
		_asset(PN + "pn_meadows_bush1.tscn", Vector3(p.x + 0.1, ALTO + 2.0 * Terreno3D.ALTO_NIVEL - 0.06, p.y - 0.65), 0.55, "planta")
	# Un hito al final del recorrido, sobre la plataforma ya transitable.
	_asset("res://arte/piezas/estatua_piedra.tscn", Vector3(12.2 * S, ALTO + 2.0 * Terreno3D.ALTO_NIVEL, 3.8 * S), 1.8, "roca")
	for q in [Vector2(9, 6), Vector2(15, 6), Vector2(8, 4)]:
		_asset(PN + "pn_fantasyforest_bigroots_1.tscn", Vector3(q.x * S, ALTO + 1.0, q.y * S), 1.2, "madera")
	for q in [Vector2(8.7, 3.8), Vector2(9.7, 6.3), Vector2(14.6, 6.2), Vector2(15.1, 4.0)]:
		var p := Vector3(q.x * S, ALTO + 2.0 * Terreno3D.ALTO_NIVEL - 0.025, q.y * S)
		for i in 4:
			var desplazamiento := Vector3(_rng.randf_range(-0.65, 0.65), 0, _rng.randf_range(-0.65, 0.65))
			_asset(PN + "pn_fantasyforest_largefern2.tscn", p + desplazamiento, _rng.randf_range(0.25, 0.40), "planta")
			_asset(PN + "pn_meadows_grassmeadows2.tscn", p + desplazamiento * 1.8, _rng.randf_range(0.16, 0.26), "planta")
	_tapa_organica()
	# Los peldaños comparten familia de piedra sin alterar su malla o colisión.
	var escalera := get_node_or_null("EscalerasLab")
	if escalera != null:
		for obj in escalera.find_children("*", "MeshInstance3D", true, false):
			var mi := obj as MeshInstance3D
			if mi.mesh is BoxMesh or mi.mesh is PlaneMesh:
				continue
			for i in mi.mesh.get_surface_count():
				var original := mi.get_active_material(i)
				if original is StandardMaterial3D and String(original.resource_path).contains("Stair"):
					_materiales_escalera[[mi, i]] = [mi.get_surface_override_material(i), _piedra_pintada(original)]

func _ribera_y_apoyos() -> void:
	# Solo piezas sobre tierra seca. No se toca OrillaNatural, lecho ni AguaFisica.
	for x in range(2, 29, 2):
		if x in [10, 12, 14]:
			continue
		for y in [9.25, 12.75]:
			var p := Vector2((x + _rng.randf_range(-0.3, 0.3)) * S, y * S)
			if not _seguro(p, 2.0):
				continue
			_grupo(p, 0.7, false)
	for q in [Vector2(11.45, 12.3), Vector2(13.45, 12.3), Vector2(11.45, 9.5), Vector2(13.45, 9.5)]:
		_asset(SH + "shd_forestrock_01.tscn", Vector3(q.x * S, ALTO - 0.13, q.y * S), 0.45, "roca")
	# Losas semienterradas marcan la aproximación sin tapizar el claro.
	for i in range(3, 10):
		var a := RUTA[1] * S
		var b := RUTA[3] * S
		var pp := a.lerp(b, float(i - 3) / 7.0)
		pp += Vector2(_rng.randf_range(-0.22, 0.22), _rng.randf_range(-0.22, 0.22))
		_asset(SH + "shd_rock_01.tscn", Vector3(pp.x, ALTO - 0.13, pp.y), 0.17, "roca")

func _grupos_vegetales() -> void:
	# Grupos compuestos, colocados por función del lugar y no una especie por casilla.
	for q in [Vector2(6.3, 18), Vector2(7.5, 15.5), Vector2(9.2, 13.3), Vector2(16.5, 8), Vector2(19, 16.7), Vector2(23, 18.3), Vector2(25.5, 15), Vector2(23.5, 5), Vector2(20.3, 2.1), Vector2(4, 3), Vector2(7, 8.5)]:
		var p: Vector2 = q * S
		if _seguro(p):
			_grupo(p, _rng.randf_range(0.85, 1.4), true)
	for a in _arboles_piloto:
		var centro := a + (Vector2(15 * S, 11 * S) - a).normalized() * 2.2
		if _seguro(centro):
			_grupo(centro, 0.9, _rng.randf() > 0.65)
	_asset(SH + "shd_fallenlog_01.tscn", Vector3(21.3 * S, ALTO - 0.06, 3.0 * S), 0.55, "madera")

func _grupo(p: Vector2, escala: float, con_roca: bool) -> void:
	_plantas.append(p)
	if con_roca:
		_asset(SH + "shd_forestrock_01.tscn", Vector3(p.x, ALTO - 0.15, p.y), 0.65 * escala, "roca")
	for i in 4:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(0.45, 1.35) * escala
		var pp := p + Vector2(cos(a), sin(a)) * d
		if _seguro(pp, 1.4):
			_asset(PN + "pn_fantasyforest_largefern2.tscn", Vector3(pp.x, ALTO - 0.04, pp.y), _rng.randf_range(0.24, 0.48) * escala, "planta")
	if _seguro(p + Vector2(0.7, 0.1)):
		_asset(PN + "pn_meadows_bush1.tscn", Vector3(p.x + 0.7, ALTO - 0.08, p.y + 0.1), 0.65 * escala, "planta")
	for i in 3:
		var pp := p + Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.5, 1.5)) * escala
		if _seguro(pp):
			_asset(SH + "shd_flower_white_04.tscn", Vector3(pp.x, ALTO - 0.015, pp.y), 0.18 * escala, "flor")
	for i in 8:
		var pp := p + Vector2(_rng.randf_range(-1.6, 1.6), _rng.randf_range(-1.6, 1.6)) * escala
		if _seguro(pp, 1.35):
			_asset(PN + "pn_meadows_grassmeadows2.tscn", Vector3(pp.x, ALTO - 0.03, pp.y), _rng.randf_range(0.16, 0.28) * escala, "planta")

func _asset(ruta: String, p: Vector3, alto: float, tipo: String) -> Node3D:
	if not ResourceLoader.exists(ruta):
		push_error("Piloto: falta " + ruta)
		return null
	if not _escenas_piloto.has(ruta):
		_escenas_piloto[ruta] = load(ruta)
	var n := (_escenas_piloto[ruta] as PackedScene).instantiate() as Node3D
	_vestido.add_child(n)
	var caja := _caja(n, Transform3D.IDENTITY)
	if caja.size.y <= 0.0001:
		n.queue_free()
		return null
	var esc := alto / caja.size.y
	n.scale = Vector3.ONE * esc
	n.position = p - Vector3(0, caja.position.y * esc, 0)
	if tipo == "arbol":
		n.position.y -= 0.55
	n.rotation.y = _rng.randf() * TAU
	for obj in n.find_children("*", "MeshInstance3D", true, false):
		var mesh := obj as MeshInstance3D
		for i in mesh.mesh.get_surface_count():
			var original := mesh.get_active_material(i)
			if original is StandardMaterial3D:
				var clave := original.resource_path + "/" + original.resource_name + "/" + tipo
				if not _materiales_piloto.has(clave):
					var mat := original.duplicate() as StandardMaterial3D
					mat.roughness = 1.0
					mat.metallic_specular = 0.12
					mat.normal_scale = 0.35
					var hojas := mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
					if hojas:
						mat.albedo_color = Color(0.30, 0.39, 0.19) if tipo != "flor" else Color(0.77, 0.74, 0.62)
						mat.cull_mode = BaseMaterial3D.CULL_DISABLED
						mat.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
					elif tipo == "roca":
						mat.albedo_color *= Color(0.65, 0.73, 0.61)
					elif tipo == "arbol" or tipo == "madera":
						mat.albedo_color *= Color(0.72, 0.69, 0.58)
					_materiales_piloto[clave] = mat
					if tipo == "roca":
						_materiales_piloto[clave] = _piedra_pintada(mat)
				mesh.set_surface_override_material(i, _materiales_piloto[clave])
	return n

func _piedra_pintada(mat: StandardMaterial3D) -> ShaderMaterial:
	var pintada := ShaderMaterial.new()
	pintada.shader = load("res://laboratorios/piloto_piedra.gdshader")
	pintada.set_shader_parameter("textura", mat.albedo_texture)
	pintada.set_shader_parameter("normal_tex", mat.normal_texture)
	pintada.set_shader_parameter("usa_normal", mat.normal_enabled and mat.normal_texture != null)
	pintada.set_shader_parameter("musgo_labio", 1.0 if mat.resource_name.contains("Cliff") else 0.0)
	return pintada

func _hierba_piloto() -> void:
	_hierba_nueva = load("res://laboratorios/piloto_hierba.gd").new()
	_hierba_nueva.name = "HierbaPiloto"
	_hierba_nueva.brillo = 0.80
	_hierba_nueva.albedos_eow = false
	_hierba_nueva.color_base = Color(0.25, 0.36, 0.15)
	_hierba_nueva.color_punta = Color(0.38, 0.50, 0.23)
	_hierba_nueva.atlas_tarjetas = ""
	_hierba_nueva.densidad = 9.5
	_hierba_nueva.flores_por_unidad = 0.025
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
	if not _seguro(p, 0.85):
		return 0.0
	var n := _vruido(p / 3.8, 821)
	var v := smoothstep(0.24, 0.68, n) * 0.95
	return v * smoothstep(0.85, 2.1, _distancia_ruta(p))

func _altura_piloto(x: float, z: float) -> float:
	return lerpf(0.48, 0.78, _vruido(Vector2(x, z) / 2.8, 823))

func _tapa_organica() -> void:
	var puntos: Array[Vector3] = []
	var esquinas: Array[Vector2] = [Vector2(8, 3), Vector2(16, 3), Vector2(16, 7), Vector2(8, 7)]
	var alto := ALTO + 2.0 * Terreno3D.ALTO_NIVEL + 0.008
	for lado in 4:
		var a := esquinas[lado] * S
		var b := esquinas[(lado + 1) % 4] * S
		for i in 12:
			var p := a.lerp(b, float(i) / 12.0)
			var normal := Vector2(-(b - a).y, (b - a).x).normalized()
			var oscila := sin(float(i) * 2.3 + lado) * 0.23
			if p.x > 11.0 * S and p.x < 13.0 * S and lado == 2:
				oscila = 0.0
			p += normal * oscila
			puntos.append(Vector3(p.x, alto, p.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centro := Vector3(12 * S, alto, 5 * S)
	for i in puntos.size():
		for p in [centro, puntos[(i + 1) % puntos.size()], puntos[i]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x, p.z) / S)
			st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.name = "CespedTaludOrganico"
	mi.mesh = st.commit()
	mi.material_override = _mat_suelo
	_vestido.add_child(mi)
	# Falda continua: el césped termina sobre roca, sin huecos entre los bolos de apoyo.
	var falda := SurfaceTool.new()
	falda.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in puntos.size():
		var a := puntos[i]
		var b := puntos[(i + 1) % puntos.size()]
		if a.z > 6.8 * S and b.z > 6.8 * S and minf(a.x, b.x) < 13.0 * S and maxf(a.x, b.x) > 11.0 * S:
			continue
		var na := Vector3(a.x - centro.x, 0, a.z - centro.z).normalized()
		var nb := Vector3(b.x - centro.x, 0, b.z - centro.z).normalized()
		var abajo_a := Vector3(a.x, ALTO - 0.08, a.z) + na * 0.30
		var abajo_b := Vector3(b.x, ALTO - 0.08, b.z) + nb * 0.30
		for p in [a, b, abajo_a, b, abajo_b, abajo_a]:
			falda.set_uv(Vector2((p.x + p.z) * 0.35, p.y * 0.35))
			falda.add_vertex(p)
	falda.generate_normals()
	var lateral := MeshInstance3D.new()
	lateral.name = "FaldaTaludContinua"
	lateral.mesh = falda.commit()
	var mat := load("res://arte/stylescape_hd/materiales/StylescapeHD__MI_Cliff.tres") as StandardMaterial3D
	lateral.material_override = _piedra_pintada(mat)
	_vestido.add_child(lateral)

func _fondo_terrestre() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.24, 0.31, 0.16)
	material.roughness = 1.0
	# Suelo de fondo SOLO fuera del mapa. Las franjas laterales dejan libre la salida del río.
	for r in [Rect2(-15, -16, 100, 16), Rect2(-15, 22 * S, 100, 16), Rect2(-15, 0, 15, 10 * S), Rect2(-15, 12 * S, 15, 10 * S), Rect2(30 * S, 0, 15, 10 * S), Rect2(30 * S, 12 * S, 15, 10 * S)]:
		var pm := PlaneMesh.new()
		pm.size = r.size
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = material
		mi.position = Vector3(r.get_center().x, ALTO + 0.005, r.get_center().y)
		_vestido.add_child(mi)

func _agrupar_assets() -> void:
	var grupos: Dictionary = {}
	var originales := _vestido.get_children()
	for raiz in originales:
		if raiz is MeshInstance3D:
			continue
		for obj in raiz.find_children("*", "MeshInstance3D", true, false):
			var mi := obj as MeshInstance3D
			var mats: Array = []
			# Lotes por zona, para que una hoja visible no fuerce a dibujar el bosque entero.
			var origen := mi.global_position
			var zona := Vector2i(floori(origen.x / (6.0 * S)), floori(origen.z / (6.0 * S)))
			var clave := mi.mesh.resource_path + "/" + str(zona)
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i)
				mats.append(mat)
				clave += "/" + str(mat.get_instance_id() if mat != null else 0)
			if not grupos.has(clave):
				var malla := mi.mesh.duplicate() as Mesh
				for i in mats.size():
					malla.surface_set_material(i, mats[i])
				grupos[clave] = {"mesh": malla, "transforms": []}
			(grupos[clave]["transforms"] as Array).append(mi.global_transform)
		raiz.queue_free()
	for clave in grupos:
		var g: Dictionary = grupos[clave]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = g["mesh"]
		mm.instance_count = g["transforms"].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, g["transforms"][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "piloto_lote_%d" % _vestido.get_child_count()
		mi.multimesh = mm
		_vestido.add_child(mi)
	print("PILOTO: decorado agrupado en %d lotes" % grupos.size())

func poner_piloto(si: bool) -> void:
	piloto_activo = si
	_vestido.visible = si
	for n in _ocultos:
		n.visible = not si
	for n in _paredes_originales:
		(n as MeshInstance3D).visible = not si
	for n in _tapas_originales:
		n.visible = not si
	for par in _materiales_escalera:
		(par[0] as MeshInstance3D).set_surface_override_material(par[1], _materiales_escalera[par][1 if si else 0])
	for k in AJUSTES:
		_mat_suelo.set_shader_parameter(k, AJUSTES[k] if si else _params_originales[k])
	_mat_suelo.set_shader_parameter("piloto_fuerza", 1.0 if si else 0.0)
	_hierba_original.visible = not si
	_hierba_nueva.visible = si
	_hierba = _hierba_nueva if si else _hierba_original
	_rotulo_piloto.text = "PILOTO · Tiny Glade / Kena" if si else "BASE · laboratorio anterior"
	_rotulo_piloto.text += "\nCtrl+F1 comparar · Ctrl+1..5 visitar · Ins cámara · Esc cursor"

func _rotulo() -> void:
	_capapiloto = CanvasLayer.new()
	_capapiloto.name = "HudPilotoArte"
	_capapiloto.layer = 46
	add_child(_capapiloto)
	_rotulo_piloto = Label.new()
	_rotulo_piloto.position = Vector2(18, 150)
	_rotulo_piloto.add_theme_font_size_override("font_size", 16)
	_rotulo_piloto.add_theme_color_override("font_shadow_color", Color.BLACK)
	_rotulo_piloto.add_theme_constant_override("shadow_offset_x", 2)
	_rotulo_piloto.add_theme_constant_override("shadow_offset_y", 2)
	_capapiloto.add_child(_rotulo_piloto)

func visitar(indice: int) -> void:
	var vista: Array = VISTAS[indice % VISTAS.size()]
	var p := Terreno3D.centro_de(vista[0], Terreno3D.y_pies(vista[0]))
	_jugador.position = p
	var lanzador := get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if lanzador != null and lanzador.jugador != null:
		lanzador.jugador.position = p
	_giro_cam = vista[1]
	_camara_salto = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed:
		if event.keycode == KEY_F1:
			poner_piloto(not piloto_activo)
			get_viewport().set_input_as_handled()
			return
		elif event.keycode >= KEY_1 and event.keycode <= KEY_5:
			visitar(int(event.keycode - KEY_1))
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)



extends "res://laboratorios/piloto_v8/piloto_arte_v8.gd"
## Prueba V9: mismo mapa, relieve, juego y luz de V8. Matorral de hoja ancha, hierba curva y ribera terrestre integrada.
## El material/sol/simulación/lecho del agua no cambian. Las sombras originales de los arbustos se conservan solo para el agua.
const MATORRAL_V9 = preload("res://laboratorios/piloto_v9/matorral_v9.gd")
const HIERBA_V9 = preload("res://laboratorios/piloto_v9/hierba_v9.gd")
const ZONA_V9 := Rect2(8.0, 15.0, 16.0, 22.0) # casillas: entrada → paso → puente → orilla norte
var _mallas_matorral_v9: Dictionary = {}
var _mat_matorral_v9: ShaderMaterial
var _pies_matorral_v9: Array[Vector3] = []
var _ribera_v9 := 0


func _ready() -> void:
	super._ready()
	print("V9: %d arbustos con hojas, %d piezas de ribera terrestre" % [_pies_matorral_v9.size(), _ribera_v9])


func _arbol_propio(nombre: String, p: Vector3, alto: float, familia: String, giro: float, alto_modelo: float = 10.0) -> Node3D:
	var n := super._arbol_propio(nombre, p, alto, familia, giro, alto_modelo)
	if n == null or familia != "arbusto":
		return n
	# Mismo pie, giro y escala uniforme que V8; no se consume su RNG ni se modifica una malla del pack.
	for obj in n.find_children("*", "MeshInstance3D", true, false):
		var mi := obj as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			mi.mesh = null # El agrupador no conserva visible=false: una malla nula sí se excluye.
	var variante := posmod(hash(Vector2i(roundi(p.x * 10.0), roundi(p.z * 10.0))), 6)
	if not _mallas_matorral_v9.has(variante):
		_mallas_matorral_v9[variante] = MATORRAL_V9.crear(variante)
	if _mat_matorral_v9 == null:
		_mat_matorral_v9 = ShaderMaterial.new()
		_mat_matorral_v9.shader = load("res://laboratorios/piloto_v9/matorral_v9.gdshader")
		_mat_matorral_v9.set_shader_parameter("ruido", _tex_ruido)
		# 10/12: el matorral lleva su propio cielo azul; entra en la luz blanca de la V8 (Ctrl+F3) como el resto.
		_mats_luz.append(_mat_matorral_v9)
		if luz_blanca and piloto_activo:
			_luz_blanca_en(_mat_matorral_v9)
	var hojas := MeshInstance3D.new()
	hojas.name = "HojasV9"
	hojas.mesh = _mallas_matorral_v9[variante]
	hojas.material_override = _mat_matorral_v9
	hojas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	n.add_child(hojas)
	_pies_matorral_v9.append(Vector3(p.x, p.z, alto))
	return n


func _agrupar() -> void:
	super._agrupar()
	for obj in _v4.get_children():
		if not obj is MultiMeshInstance3D:
			continue
		var mi := obj as MultiMeshInstance3D
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			mi.layers = CAPA_SOLO_AGUA
		elif mi.multimesh.mesh.surface_get_material(0) == _mat_matorral_v9:
			mi.layers = CAPA_DOSEL # El sol del agua excluye esta capa; el terrestre sí la ve.


func _luz_tarde() -> void:
	super._luz_tarde()
	# Las sombras antiguas conservan el agua, sin oscurecer por dentro las nuevas masas.
	_sol_tarde.shadow_caster_mask = _sol_tarde.shadow_caster_mask & ~CAPA_SOLO_AGUA


func _imagen_zonas() -> Image:
	var img := super._imagen_zonas()
	# Musgo y humus bajo los nuevos grupos; el canal R del sendero conserva V8.
	var px := float(PX_ZONAS) / S
	for pie in _pies_matorral_v9:
		var p := Vector2(pie.x, pie.y)
		if not ZONA_V9.has_point(p / S):
			continue
		var radio := clampf(pie.z * 0.8, 0.65, 1.8)
		var centro := p * px
		var r := ceili(radio * px)
		for y in range(maxi(0, int(centro.y) - r), mini(img.get_height(), int(centro.y) + r + 1)):
			for x in range(maxi(0, int(centro.x) - r), mini(img.get_width(), int(centro.x) + r + 1)):
				var peso := 1.0 - smoothstep(0.2, 1.0, Vector2(x, y).distance_to(centro) / maxf(float(r), 1.0))
				var col := img.get_pixel(x, y)
				img.set_pixel(x, y, Color(col.r, maxf(col.g, peso * 0.6), maxf(col.b, peso * 0.55), col.a))
	return img


func _componer() -> void:
	super._componer()
	var estado := _rng.state
	var local := RandomNumberGenerator.new()
	local.seed = 912053
	# Conjuntos desiguales sobre TIERRA, lejos del eje del puente y fuera de las huellas de puzle.
	for sitio in [Vector2(10.5, 22.5), Vector2(13.2, 22.6), Vector2(20.5, 22.6), Vector2(14.1, 16.4), Vector2(21.3, 16.4), Vector2(24.5, 16.4)]:
		for i in 12:
			var q: Vector2 = sitio * S + Vector2(local.randfn(0.0, 0.85), local.randfn(0.0, 0.38))
			var c := Vector2i(floori(q.x / S), floori(q.y / S))
			var d := _dist_agua(q)
			if not _libre(q, 1.45) or _en_puzle(c) or d < 0.30 or d > 2.0:
				continue
			var roca := i % 3 == 0
			var tam := local.randf_range(0.22, minf(0.55, d * 0.6)) if roca else local.randf_range(0.22, 0.42)
			var ruta := SH + "shd_forestrock_0%d.tscn" % local.randi_range(1, 5) if roca else SH + "shd_fern_01.tscn"
			var n := _v4_pieza(ruta, Vector3(q.x, _y_suelo(q) - 0.025, q.y), tam, "roca" if roca else "helecho")
			if n != null:
				# No se añaden sombras nuevas al agua en este ensayo.
				for obj in n.find_children("*", "MeshInstance3D", true, false):
					(obj as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_ribera_v9 += 1
	_rng.state = estado


func _suelo_v4() -> void:
	super._suelo_v4()
	var ancla := "vec4 e = texture(estado_juego, uvm);"
	assert(_shader_v4.code.contains(ancla))
	var codigo := _shader_v4.code.replace("shader_type spatial;", "shader_type spatial;\nuniform vec4 v9_zona;")
	codigo = codigo.replace(ancla, """// V9: margen terrestre moteado en grupos amplios; intacto por debajo y a ras del agua.
	vec2 v9_p = pm_real;
	float v9_m = smoothstep(v9_zona.x, v9_zona.x + 2.0, v9_p.x) * (1.0 - smoothstep(v9_zona.z - 2.0, v9_zona.z, v9_p.x));
	v9_m *= smoothstep(v9_zona.y, v9_zona.y + 2.0, v9_p.y) * (1.0 - smoothstep(v9_zona.w - 2.0, v9_zona.w, v9_p.y));
	float v9_seco = smoothstep(v4_y_agua + 0.005, v4_y_agua + 0.040, pm.y) * v4_f * v9_m;
	vec3 v9_limo = mix(vec3(0.25, 0.23, 0.16), vec3(0.37, 0.37, 0.22), vn.r);
	float v9_hierba_orilla = smoothstep(0.37, 0.68, vn.g * 0.72 + vf.r * 0.28);
	v9_limo = mix(v9_limo, vec3(0.23, 0.34, 0.14), v9_hierba_orilla * 0.65);
	float v9_orilla_sur = exp(-pow((v9_p.y - 50.6) / 1.65, 2.0));
	float v9_orilla_norte = exp(-pow((v9_p.y - 39.1) / 1.65, 2.0));
	col = mix(col, v9_limo, max(v9_orilla_sur, v9_orilla_norte) * v9_seco * 0.48 * (1.0 - v4_senda * 0.85));
	""" + ancla)
	_shader_v4.code = codigo
	_mat_suelo.set_shader_parameter("v9_zona", Vector4(ZONA_V9.position.x * S, ZONA_V9.position.y * S, ZONA_V9.end.x * S, ZONA_V9.end.y * S))


func _v4_hierba() -> void:
	_registrar_monticulos(true)
	_hierba_v4 = HIERBA_V9.new()
	_hierba_v4.name = "HierbaV9"
	_hierba_v4.brillo = 1.0
	_hierba_v4.albedos_eow = false
	_hierba_v4.color_base = Color(0.23, 0.35, 0.13)
	_hierba_v4.color_punta = Color(0.48, 0.60, 0.24)
	_hierba_v4.atlas_tarjetas = ""
	_hierba_v4.densidad = 56.0
	_hierba_v4.flores_por_unidad = 0.0
	_hierba_v4.semilla = 512203
	_hierba_v4.casilla = S
	add_child(_hierba_v4)
	_hierba_v4.sembrar(Rect2(0, 0, _lado * S, _lado * S), ALTO, _peso_hierba_v4, true, _alto_hierba_v4)
	_hierba_v4.set_estado(Mundo3D.textura_estados(), _tex_pisado, S, float(_lado))
	_hierba_v4.poner_recibe_sombra(true)
	_hierba_v4.set_radio(4)
	var mm: ShaderMaterial = _hierba_v4.get("_mat_matojo")
	if mm != null and mm.shader != null:
		var sh := Shader.new()
		sh.code = mm.shader.code.replace("void fragment() {", "void fragment() {\n\tAO = 0.80;\n\tAO_LIGHT_AFFECT = 0.0;")
		mm.shader = sh
	_hierba_v4.actualizar(_jugador.position, true)


func _alto_hierba_v4(x: float, z: float) -> float:
	var base := super._alto_hierba_v4(x, z)
	return base * (0.94 if ZONA_V9.has_point(Vector2(x, z) / S) else 1.0)


func poner_piloto(si: bool) -> void:
	super.poner_piloto(si)
	if _rotulo_v4 != null:
		_rotulo_v4.text = ("PILOTO V9 · hojas, hierba curva y ribera terrestre" if si else "BASE · laboratorio sin vestir") + "\nCtrl+F1 base · Ctrl+1..7 visitar · Ins cámara · Esc cursor"

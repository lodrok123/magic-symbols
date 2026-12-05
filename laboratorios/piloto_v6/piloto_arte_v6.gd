extends "res://laboratorios/piloto_v5/piloto_arte_v5.gd"
## V6: cubierta baja del pack y ribera menos oscura y angulosa. El lecho y el agua conservan sus recursos.
const ORILLA_SUAVE = preload("res://laboratorios/piloto_v6/orilla_suave.gd")


func _material(original: BaseMaterial3D, tipo: String, ruta: String, mi: MeshInstance3D, caja: AABB) -> Material:
	var mat := super._material(original, tipo, ruta, mi, caja)
	if (ruta.contains("HierbaBajaPN") or ruta.contains("shd_mossy_grass")) and mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		sm.shader = load("res://laboratorios/piloto_v6/cubierta_baja.gdshader")
		sm.set_shader_parameter("esferica", 1.0)
		sm.set_shader_parameter("tono_sombra", Color(0.22, 0.34, 0.18))
		sm.set_shader_parameter("tono_medio", Color(0.42, 0.55, 0.29))
		sm.set_shader_parameter("tono_luz", Color(0.62, 0.68, 0.39))
	return mat


func _montar_orilla_natural(bordes: Array, mat_lado: Material, y_bajo: float) -> void:
	super._montar_orilla_natural(bordes, mat_lado, y_bajo)
	if _orilla_natural == null:
		return
	var mat_talud: Material = _mat_lecho_agua if (_mat_lecho_agua != null and agua_filtro) else mat_lado
	var resultado: Dictionary = ORILLA_SUAVE.construir(bordes, S, ALTO_AGUA, _mat_suelo, mat_talud)
	if resultado.malla != null:
		_orilla_natural.mesh = _normales_continuas(resultado.malla)
		orilla_natural_medida.tris = resultado.tris
	if _orilla_cantos != null and resultado.cantos != null:
		_orilla_cantos.multimesh = resultado.cantos


func _normales_continuas(malla: ArrayMesh) -> ArrayMesh:
	# Las costuras de UV2 no deben convertirse en aristas de iluminación entre tramos.
	var sumas: Dictionary = {}
	for s in malla.get_surface_count():
		var a := malla.surface_get_arrays(s)
		var puntos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normales: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in puntos.size():
			if puntos[i].y < ALTO_AGUA - 0.24:
				continue
			var clave := puntos[i].snapped(Vector3.ONE * 0.0001)
			sumas[clave] = (sumas.get(clave, Vector3.ZERO) as Vector3) + normales[i]
	var nueva := ArrayMesh.new()
	for s in malla.get_surface_count():
		var a := malla.surface_get_arrays(s)
		var puntos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normales: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in puntos.size():
			var clave := puntos[i].snapped(Vector3.ONE * 0.0001)
			if puntos[i].y >= ALTO_AGUA - 0.24 and sumas.has(clave):
				normales[i] = (sumas[clave] as Vector3).normalized()
		a[Mesh.ARRAY_NORMAL] = normales
		nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		nueva.surface_set_material(s, malla.surface_get_material(s))
	return nueva


func _suelo_v4() -> void:
	super._suelo_v4()
	var codigo := _shader_v4.code
	# Las correcciones del vestido anterior oscurecían también toda la arena seca.
	var oscuro := "* vec3(0.60, 0.58, 0.50) * mix(vec3(0.72, 0.76, 0.66), vec3(1.0, 0.98, 0.92), vf.g)"
	assert(codigo.contains(oscuro))
	codigo = codigo.replace(oscuro, "* vec3(0.97, 0.94, 0.86) * mix(vec3(0.90, 0.91, 0.85), vec3(1.0, 0.99, 0.95), vf.g)")
	codigo = codigo.replace("(w.r * 0.85 + w.g * 0.6)", "(w.r * 0.85 + w.g * 0.12)")
	codigo = codigo.replace("v4_humus * vec3(0.86, 1.08, 0.90), 0.50", "v4_humus * vec3(1.12, 1.10, 0.98), 0.18")
	_shader_v4.code = codigo


func _componer() -> void:
	super._componer()
	var estado := _rng.state
	_rng.seed = 612006
	var total := 0
	# Matas anchas de porte natural bajo, normalizadas por anchura en lugar de por altura.
	for i in 950:
		var q := Vector2(_rng.randf_range(1.0, _lado - 1.0), _rng.randf_range(1.0, _lado - 1.0)) * S
		var c := Vector2i(floori(q.x / S), floori(q.y / S))
		if not _en_mapa(c) or not ".,".contains(_letra(c)) or _casillas_escalera().has(c):
			continue
		var d := _dist_senda(q)
		if d < 0.95 or _dist_agua(q) < 2.0 or _vruido(q / 2.7, 612) < 0.46:
			continue
		if Terreno3D.altura_en(c) == 2 and q.distance_to(ALTAR * S) < 4.0:
			continue
		var ruta: String = [SH + "shd_mossy_grass_01.tscn", "res://laboratorios/piloto_v6/HierbaBajaPN.tscn"][_rng.randi() % 2]
		var n := _v4_pieza(ruta, Vector3(q.x, _y_suelo(q) - 0.012, q.y), _rng.randf_range(0.55, 1.05), "hierba", true)
		if n != null:
			n.scale.y *= 0.55
			n.basis = Basis(Quaternion(Vector3.UP, normal_suelo(q))) * n.basis
			total += 1
	_rng.state = estado
	print("V6: %d matas de cubierta baja" % total)


func poner_piloto(si: bool) -> void:
	super.poner_piloto(si)
	if _rotulo_v4 != null:
		_rotulo_v4.text = ("PILOTO DE ARTE V6 · cubierta baja y orilla suave" if si else "BASE · laboratorio sin vestir") + "\nCtrl+F1 comparar · Ctrl+1..7 visitar · Ins cámara · Esc cursor"


func _ready() -> void:
	super._ready()
	poner_piloto(true)

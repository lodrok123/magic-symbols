extends SceneTree
## PRUEBA de los enganches de animación del 15/12/2026 (bloques A y B de docs/ANIMACIONES_PENDIENTES_2026-12-15.md). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_enganches_animacion.gd
## Comprueba: golpe grande de la jugadora (clip en el sitio, cadera sin desplazamiento horizontal), clips kim_* cargados, puño derecho del chamán cerrado,
## Idle de la moura amortiguado y clip de hocicar del jabalí presente en su modelo.

var _fallos: int = 0


func _initialize() -> void:
	preload("res://herramientas/modelo_asesino_prueba.gd").poner()
	_correr()


func _ok(cond: bool, texto: String) -> void:
	print(("BIEN  " if cond else "MAL   ") + texto)
	if not cond:
		_fallos += 1


func _pj(id: String) -> Pj3D:
	var p := Pj3D.new()
	root.add_child(p)
	p.cargar(id)
	return p


func _correr() -> void:
	Estado.nuevo()
	var j: Pj3D = _pj("jugadora_intermedia")
	for i in 5:
		await process_frame
	# Golpe grande
	_ok(j._ap != null and j._ap.has_animation(Pj3D.CLIP_GOLPE_GRANDE), "la jugadora tiene Mixamo_GolpeGrande")
	var hecho: bool = j.jugar_golpe_grande()
	_ok(hecho and j.animacion_actual == "hit_grande", "jugar_golpe_grande lo reproduce (animacion_actual = %s)" % j.animacion_actual)
	if j._ap.has_animation(Pj3D.CLIP_GOLPE_GRANDE_SITIO):
		var an: Animation = j._ap.get_animation(Pj3D.CLIP_GOLPE_GRANDE_SITIO)
		var orig: Animation = j._ap.get_animation(Pj3D.CLIP_GOLPE_GRANDE)
		_ok(_recorrido_cadera(an) < 0.02 * maxf(_recorrido_cadera(orig), 0.001) + 0.0001, "la copia en el sitio no desplaza la cadera en el suelo (%.4f frente a %.4f del original)" % [_recorrido_cadera(an), _recorrido_cadera(orig)])
	else:
		_ok(false, "existe la copia en el sitio")
	Pj3D.golpe_grande_clip = false
	_ok(not j.jugar_golpe_grande(), "con golpe_grande_clip = false no se usa")
	Pj3D.golpe_grande_clip = true
	_ok(j.clip_de("hit") != "" and j.clip_de("hit") != Pj3D.CLIP_GOLPE_GRANDE_SITIO and j.clip_de("hit") != Pj3D.CLIP_GOLPE_GRANDE, "el rol hit sigue en su clip de siempre (%s)" % j.clip_de("hit"))
	for c in ["kim_sentarse", "kim_sentada", "kim_tumbada", "kim_llorar", "kim_asustarse", "kim_reir"]:
		_ok(j._ap.has_animation(c), "clip %s cargado" % c)
	# 16/12 · Kimodo tanda 1 (los «v2» aprobados)
	_ok(j.clip_de("aturdido") == "kim_aturdido", "la jugadora tiene el tambaleo de aturdida (%s)" % j.clip_de("aturdido"))
	_ok(j._ap.has_animation("kim_aturdido") and j._ap.get_animation("kim_aturdido").loop_mode == Animation.LOOP_LINEAR, "kim_aturdido va en bucle")
	var esperado: Dictionary = {
		"goblin_warrior_chibi": {"hit": "kim_golpe", "mano_quemada": "kim_quemarse", "quemarse": "kim_quemarse", "aturdido": "kim_aturdido"},
		"goblin_archer_chibi": {"mano_quemada": "kim_quemarse", "quemarse": "kim_quemarse", "aturdido": "kim_aturdido", "attack": "TensarSostenido"},
		"goblin_asesino": {"hit": "kim_golpe", "death": "kim_morir", "quemarse": "kim_quemarse", "aturdido": "kim_aturdido", "attack": "PunaladaDoble"},
	}
	for gid in esperado:
		var g: Pj3D = _pj(gid)
		for i in 5:
			await process_frame
		for rol in esperado[gid]:
			_ok(g.clip_de(rol).to_lower() == String(esperado[gid][rol]).to_lower(), "%s: rol %s -> %s (esperado %s)" % [gid, rol, g.clip_de(rol), esperado[gid][rol]])
		if g._ap != null and g._ap.has_animation("kim_quemarse"):
			var q: Animation = g._ap.get_animation("kim_quemarse")
			_ok(absf(q.length - 1.5) < 0.05, "%s: kim_quemarse recortado a 1,5 s (%.2f)" % [gid, q.length])
		if g._ap != null and g._ap.has_animation("kim_golpe"):
			_ok(_recorrido_cadera(g._ap.get_animation("kim_golpe")) < 0.25 * g.alto_esqueleto() if g.has_method("alto_esqueleto") else true, "%s: kim_golpe casi en el sitio (%.3f)" % [gid, _recorrido_cadera(g._ap.get_animation("kim_golpe"))])
		g.queue_free()
	_ok(ArbolAnimPj.ESTADOS_REDUCIDO.has("quemarse") and ArbolAnimPj.ESTADOS_REDUCIDO.has("aturdido"), "el grafo de los enemigos admite quemarse y aturdido")
	# Chamán: puño derecho
	var ch: Pj3D = _pj("goblin_chaman")
	for i in 5:
		await process_frame
	var sk: Skeleton3D = ch.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var dedo: int = sk.find_bone("mixamorig_RightHandIndex1")
	var dedo_i: int = sk.find_bone("mixamorig_LeftHandIndex1")
	_ok(dedo >= 0, "el chamán tiene dedos (mixamorig_RightHandIndex1)")
	if dedo >= 0 and dedo_i >= 0 and ch._ap != null and ch._ap.has_animation("lanzar"):
		var an_l: Animation = ch._ap.get_animation("lanzar")
		# Se compara con el reposo del GLB sin tocar (Pj3D cierra los dedos girando el reposo: MANO_RELAJADA).
		var crudo: Node = (load("res://arte/modelos/%s.glb" % AnimacionesChaman.GLB) as PackedScene).instantiate()
		var sk0: Skeleton3D = crudo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var cierre_d: float = rad_to_deg(_giro(an_l, "mixamorig_RightHandIndex1").angle_to(sk0.get_bone_rest(sk0.find_bone("mixamorig_RightHandIndex1")).basis.get_rotation_quaternion()))
		var cierre_i: float = rad_to_deg(_giro(an_l, "mixamorig_LeftHandIndex1").angle_to(sk0.get_bone_rest(sk0.find_bone("mixamorig_LeftHandIndex1")).basis.get_rotation_quaternion()))
		crudo.free()
		_ok(cierre_d > 40.0 and cierre_i < 5.0, "en «lanzar» el índice derecho va cerrado (%.1f°) y el izquierdo no (%.1f°)" % [cierre_d, cierre_i])
	# Moura
	var mo: Pj3D = _pj("moura_viajera")
	for i in 5:
		await process_frame
	_ok(mo._ap != null and mo._ap.has_animation("Idle") and mo._ap.get_animation("Idle").has_meta("revision_npc"), "el Idle de la moura es el corregido")
	# Jabalí
	var esc: PackedScene = load(Verraco3D.RUTA_MODELO) as PackedScene
	if esc != null:
		var m: Node = esc.instantiate()
		var aps: Array[Node] = m.find_children("*", "AnimationPlayer", true, false)
		_ok(not aps.is_empty() and (aps[0] as AnimationPlayer).has_animation(String(Verraco3D.CLIPS["pasta"])), "el jabalí trae el clip «%s»" % Verraco3D.CLIPS["pasta"])
		m.free()
	else:
		_ok(false, "se carga el modelo del jabalí")
	print("RESULTADO: %s (%d fallos)" % ["BIEN" if _fallos == 0 else "MAL", _fallos])
	print("FALLOS: %d" % _fallos)     # la línea que lee el corredor: sin ella la daba por SIN RESULTADO aunque pasara
	quit(0 if _fallos == 0 else 1)


## Lo que se aleja la cadera de su primer fotograma en el plano del suelo (máximo, unidades del esqueleto).
func _recorrido_cadera(an: Animation) -> float:
	var maximo: float = 0.0
	for t in an.get_track_count():
		if an.track_get_type(t) != Animation.TYPE_POSITION_3D or not String(an.track_get_path(t)).ends_with("mixamorig_Hips"):
			continue
		var p0: Vector3 = an.track_get_key_value(t, 0)
		for k in an.track_get_key_count(t):
			var d: Vector3 = (an.track_get_key_value(t, k) as Vector3) - p0
			maximo = maxf(maximo, Vector2(d.x, d.z).length())
	return maximo


func _giro(an: Animation, hueso: String, _reposo: bool = false, sk: Skeleton3D = null) -> Quaternion:
	if _reposo and sk != null:
		return sk.get_bone_rest(sk.find_bone(hueso)).basis.get_rotation_quaternion()
	for t in an.get_track_count():
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(an.track_get_path(t)).ends_with(":" + hueso):
			return an.track_get_key_value(t, 0)
	return Quaternion.IDENTITY

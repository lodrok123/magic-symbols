extends SceneTree
## MEDIDAS del clip «clavar» del chamán (AnimacionesChaman): por instante, dónde quedan hombros, codos, muñecas, la punta y el orbe del bastón respecto al cuerpo, y cuánto
## se quedan cortas las manos de donde las pide el clip. Sin ventana:
##   godot --headless --path . --script res://herramientas/medidas_clavar_chaman.gd -- [clip]     (por defecto clavar)
## Ejes del modelo: Y arriba, +Z delante, +X su izquierda. Unidades del modelo (0,95 de alto).

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var clip: String = a[0] if a.size() > 0 else "clavar"
	var esc: Node = (load("res://arte/modelos/%s.glb" % AnimacionesChaman.GLB) as PackedScene).instantiate()
	root.add_child(esc)
	var sk: Skeleton3D = esc.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var rig := AnimacionesChaman._Rig.new(sk)
	var f: Callable = {"clavar": AnimacionesChaman._estado_clavar, "lanzar": AnimacionesChaman._estado_lanzar, "trazar": AnimacionesChaman._estado_trazar_t}[clip]
	var dur: float = {"clavar": AnimacionesChaman.DUR_CLAVAR, "lanzar": AnimacionesChaman.DUR_LANZAR, "trazar": AnimacionesChaman.DUR_TRAZAR}[clip]
	print("REPOSO hombro_d=%s hombro_i=%s cabeza=%s cadera=%s brazo=%.3f antebrazo=%.3f" % [_v(rig.rest_go[rig.ix["RightArm"]]), _v(rig.rest_go[rig.ix["LeftArm"]]),
		_v(rig.rest_go[rig.ix["Head"]]), _v(rig.rest_go[rig.ix["Hips"]]),
		(rig.rest_go[rig.ix["RightForeArm"]] - rig.rest_go[rig.ix["RightArm"]]).length(), (rig.rest_go[rig.ix["RightHand"]] - rig.rest_go[rig.ix["RightForeArm"]]).length()])
	print("BASTON pos=%s agarre=%.3f escala=%.3f" % [_v(Equipo3D.BASTON_CHAMAN_POS), Equipo3D.BASTON_CHAMAN_AGARRE, Equipo3D.BASTON_CHAMAN_ESCALA])
	var n: int = 10
	for k in range(n + 1):
		var t: float = dur * float(k) / float(n)
		var est: Dictionary = f.call(t)
		var r: Array = rig.resolver(est)
		var go: Array = r[1]
		var gb: Array = r[0]
		var res: Dictionary = r[3]
		var punta: Vector3 = est["punta"]
		var d: Vector3 = (est["d"] as Vector3).normalized()
		print("t=%.2f incl=%5.1f punta=%s orbe=%s | hombroD=%s codoD=%s manoD=%s cortaD=%.3f | hombroI=%s codoI=%s manoI=%s cortaI=%.3f | cabeza=%s pecho=%s" % [t, float(est.get("incl", 0.0)),
			_v(punta), _v(punta + d * Equipo3D.BASTON_CHAMAN_ESCALA * 0.88),
			_v(go[rig.ix["RightArm"]]), _v(go[rig.ix["RightForeArm"]]), _v(go[rig.ix["RightHand"]]), float(res["res_d"]),
			_v(go[rig.ix["LeftArm"]]), _v(go[rig.ix["LeftForeArm"]]), _v(go[rig.ix["LeftHand"]]), float(res["res_i"]),
			_v(go[rig.ix["Head"]]), _v(go[rig.ix["Spine2"]])])
	quit()


func _v(v: Vector3) -> String:
	return "(%.2f,%.2f,%.2f)" % [v.x, v.y, v.z]

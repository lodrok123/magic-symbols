extends SceneTree
## Sonda (3/12): qué clip de andar tiene jugadora_intermedia y cuánto abre las piernas (giro máximo del muslo respecto a su media en el ciclo).
##   tools/Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/sonda_zancada_intermedia.gd


func _initialize() -> void:
	var pj := Pj3D.new()
	root.add_child(pj)
	pj.cargar("jugadora_intermedia")
	await process_frame
	var ap: AnimationPlayer = pj.get("_ap") as AnimationPlayer
	for rol in ["walk", "run"]:
		var nombre: String = pj.clip_de(rol)
		var an: Animation = ap.get_animation(nombre)
		var t: int = an.find_track(NodePath("%s:mixamorig_LeftUpLeg" % _ruta_sk(ap, pj)), Animation.TYPE_ROTATION_3D)
		var maximo := 0.0
		if t >= 0:
			var q0: Quaternion = an.track_get_key_value(t, 0)
			for i in an.track_get_key_count(t):
				for j in an.track_get_key_count(t):
					var a: Quaternion = an.track_get_key_value(t, i)
					var b: Quaternion = an.track_get_key_value(t, j)
					maximo = maxf(maximo, rad_to_deg(a.angle_to(b)))
		print("SONDA %s -> %s pista_muslo=%d factor_zancada=%s abertura_muslo=%.1f°" % [rol, nombre, t, an.has_meta("factor_zancada"), maximo])
	quit(0)


func _ruta_sk(ap: AnimationPlayer, pj: Node) -> String:
	var sk: Skeleton3D = pj.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	return str(ap.get_node(ap.root_node).get_path_to(sk))

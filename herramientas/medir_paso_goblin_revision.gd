extends SceneTree
func _initialize() -> void:
	call_deferred("_medir")
func _medir() -> void:
	var pj := Pj3D.new()
	root.add_child(pj)
	pj.cargar("goblin_warrior_chibi")
	pj.set_process(false)
	pj.arbol().active = false
	pj.arbol().set_process(false)
	pj._ap.active = true
	pj._ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sk := pj._esqueleto()
	for rol in ["walk", "run", "walk02"]:
		var clip := pj.clip_de(rol)
		var dur := pj.duracion(rol)
		var series: Array = []
		for i in range(241):
			pj._ap.play(clip)
			pj._ap.seek(dur * i / 240.0, true)
			pj._ap.pause()
			sk.force_update_all_bone_transforms()
			var puntos: Array = []
			for lado in ["Left", "Right"]:
				puntos.append(sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + lado + "Foot")).origin)
			series.append(puntos)
		var zancadas: Array = []
		for lado in range(2):
			var minimo: float = INF
			var maximo: float = -INF
			for puntos in series:
				minimo = minf(minimo, puntos[lado].y)
				maximo = maxf(maximo, puntos[lado].y)
			var velocidades: Array = []
			for i in range(1, 240):
				if series[i][lado].y <= minimo + (maximo - minimo) * 0.25:
					var d: Vector3 = (series[i + 1][lado] - series[i - 1][lado]) / (2 * dur / 240)
					d.y = 0
					velocidades.append(d.length())
			velocidades.sort()
			zancadas.append(velocidades[velocidades.size() / 2] * dur)
		print(rol, " ", clip, " dur=", dur, " zancada=", (zancadas[0] + zancadas[1]) / 2.0)
	pj.queue_free()
	await process_frame
	quit()

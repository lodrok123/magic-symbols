extends SceneTree
## MIDE EL EMPUJE DE BLENDER EN EL JUEGO (9/12, pasada 2): con Pj3D real y su árbol de animación (mezclas de entrada y salida incluidas), cuánto se mueven los pies en el MUNDO desde idle,
## por el lanzamiento (x_mano con CastPoints.EMPUJE_BLENDER) y de vuelta a idle. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_empuje_juego.gd

func _initialize() -> void:
	_correr()


func _correr() -> void:
	var pj := Pj3D.new()
	root.add_child(pj)
	pj.cargar("jugadora_intermedia")
	pj.grafo = ArbolAnimPj.GRAFO_HEROE
	pj.set_alto(1.0)
	for i in 5:
		await process_frame
	var sk: Skeleton3D = pj.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	pj.jugar("idle")
	for i in 20:
		await process_frame
	var huesos: Array = ["mixamorig_LeftFoot", "mixamorig_RightFoot", "mixamorig_LeftToeBase", "mixamorig_RightToeBase"]
	var p0: Dictionary = _pies(sk, huesos)
	var alto: float = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_HeadTop_End")).origin).y - pj.global_position.y
	var dur: float = pj.lanzar("proyectil", "fire", "x_mano")
	print("lanzar() devuelve %.3f s · instante a %.3f s · alto del personaje en el mundo %.2f u" % [dur, pj.tiempo_instante(), alto])
	var serie: Array = []
	var t: float = 0.0
	var t_disp: float = -1.0
	while t < dur + 0.02:
		await process_frame
		t += 1.0 / 30.0
		serie.append(_pies(sk, huesos))
		if t_disp < 0.0 and pj.paso_instante():
			t_disp = t
	pj.soltar_lanzar()
	var fin_lanzar: int = serie.size()
	for i in 24:
		await process_frame
		serie.append(_pies(sk, huesos))
	print("el disparo (paso_instante) se ve a los %.3f s" % t_disp)
	for h in huesos:
		var dm_l: float = 0.0
		var dm_s: float = 0.0
		for k in range(serie.size()):
			var d: float = Vector2(((serie[k] as Dictionary)[h] as Vector3).x - ((p0 as Dictionary)[h] as Vector3).x, ((serie[k] as Dictionary)[h] as Vector3).z - ((p0 as Dictionary)[h] as Vector3).z).length()
			if k < fin_lanzar:
				dm_l = maxf(dm_l, d)
			else:
				dm_s = maxf(dm_s, d)
		var df: float = Vector2(((serie.back() as Dictionary)[h] as Vector3).x - ((p0 as Dictionary)[h] as Vector3).x, ((serie.back() as Dictionary)[h] as Vector3).z - ((p0 as Dictionary)[h] as Vector3).z).length()
		print("%-24s desplazamiento horizontal máx. durante el lanzamiento %.1f cm (%.1f %% del alto) · durante la vuelta a idle %.1f cm · al final %.2f cm" % [h, dm_l * 100.0, dm_l / alto * 100.0, dm_s * 100.0, df * 100.0])
	# deriva de cada pie solo en el tramo plantado (f7–f14 del clip ≈ de 0,23 s a 0,47 s del clip, a la velocidad de juego): se anota el recorrido entre fotogramas consecutivos
	var mx_paso: float = 0.0
	for k in range(maxi(int(t_disp * 30.0) - 1, 1), mini(int(t_disp * 30.0) + 8, serie.size() - 1)):
		var a: Vector3 = (serie[k] as Dictionary)["mixamorig_LeftFoot"]
		var b: Vector3 = (serie[k + 1] as Dictionary)["mixamorig_LeftFoot"]
		mx_paso = maxf(mx_paso, Vector2(a.x - b.x, a.z - b.z).length())
	print("pie izquierdo (el clavado): mayor salto entre fotogramas alrededor del disparo %.2f cm" % (mx_paso * 100.0))
	quit()


func _pies(sk: Skeleton3D, huesos: Array) -> Dictionary:
	var r: Dictionary = {}
	for h in huesos:
		r[h] = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(h)).origin
	return r

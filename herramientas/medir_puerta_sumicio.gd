extends SceneTree
## Medida (31/12): sitios de la cancela y de la escolta de Monte Sumicio, y la zancada del Walking de Tipi.
##   godot --headless --path . --script res://herramientas/medir_puerta_sumicio.gd

var _f := 0


func _initialize() -> void:
	Partida.carpeta = "user://medir_puerta_sumicio"
	Flags.nuevo()
	Misiones.nuevo()
	change_scene_to_file("res://escenas/PruebaMonteSumicio.tscn")


func _process(_d: float) -> bool:
	_f += 1
	if _f < 90:
		return false
	var maq: Node3D = current_scene.get_node("Maqueta")
	print("guardia ", maq.guardia.global_position, " porton ", maq.porton.global_position, " casilla ", Terreno3D.casilla)
	print("anillo ", maq._anillo)
	var c := maq.find_child("Cancela", true, false) as Node3D
	print("cancela ", c.global_position, " giro ", rad_to_deg(c.rotation.y), " X ", c.global_basis.x, " Z(dentro) ", c.global_basis.z)
	print("inicio ", maq.inicio.global_position)
	for p in maq.escolta.get_children():
		print("escolta ", p.name, " ", p.global_position)
	print("puerta torre ", current_scene.get_node("Visita")._puerta_torre.global_position)
	for dz in [-3, -2, -1, 0, 1, 2]:
		var fila := ""
		for dx in [-2, -1, 0, 1, 2]:
			var q: Vector3 = c.global_position + c.global_basis.x * dx * 1.2 - c.global_basis.z * dz * 1.2
			fila += "%.2f  " % Terreno3D.y_pies(Terreno3D.celda_de(q))
		print("suelo fuera dz=", dz, ": ", fila)
	_zancada()
	_apoyo()
	quit()
	return true


func _zancada() -> void:
	var g := (load("res://arte/porton_fraga/tipi.glb") as PackedScene).instantiate() as Node3D
	root.add_child(g)
	var ap := g.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var sk := g.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	print("clips ", ap.get_animation_list())
	var huesos: Array = []
	for i in sk.get_bone_count():
		huesos.append(sk.get_bone_name(i))
	print("huesos ", huesos)
	var a_g := g.global_transform.affine_inverse() * sk.global_transform
	for n in huesos:
		var s := String(n).to_lower()
		if s.contains("foot") or s.contains("toe") or s.contains("hips"):
			print("reposo ", n, " ", a_g * sk.get_bone_global_rest(sk.find_bone(n)).origin)
	for clip in ["Walking", "Running"]:
		var an := ap.get_animation(clip)
		print(clip, " dura ", an.length, " bucle ", an.loop_mode)
		ap.play(clip)
		var pies: Array = []
		for n in huesos:
			var s := String(n).to_lower()
			if (s.contains("toe") or s.contains("foot")) and not s.contains("end"):
				pies.append(n)
		var muestras := {}
		var N := 48
		for k in N:
			ap.seek(an.length * k / N, true)
			sk.force_update_all_bone_transforms()
			for n in pies + ["Hips", "mixamorig_Hips", "mixamorig:Hips"]:
				var i := sk.find_bone(n)
				if i < 0:
					continue
				if not muestras.has(n):
					muestras[n] = []
				muestras[n].append(a_g * sk.get_bone_global_pose(i).origin)
		for n in muestras:
			var m: Array = muestras[n]
			var mn: Vector3 = m[0]
			var mx: Vector3 = m[0]
			for p in m:
				mn = mn.min(p)
				mx = mx.max(p)
			# Velocidad del pie mientras apoya (cerca de su punto más bajo).
			var v := []
			for k in N:
				var p: Vector3 = m[k]
				var q: Vector3 = m[(k + 1) % N]
				if p.y < mn.y + (mx.y - mn.y) * 0.18 and q.y < mn.y + (mx.y - mn.y) * 0.18:
					v.append((q - p) / (an.length / N))
			var media := Vector3.ZERO
			for x in v:
				media += x
			if not v.is_empty():
				media /= v.size()
			print("  ", n, " min ", mn, " max ", mx, " apoyos ", v.size(), " vel ", media)


## El pie plantado es el dedo más bajo en cada instante: su velocidad hacia atrás es lo que avanza el cuerpo.
func _apoyo() -> void:
	var g := (load("res://arte/porton_fraga/tipi.glb") as PackedScene).instantiate() as Node3D
	root.add_child(g)
	var ap := g.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var sk := g.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var a_g := g.global_transform.affine_inverse() * sk.global_transform
	for clip in ["Walking", "Running"]:
		var an := ap.get_animation(clip)
		ap.play(clip)
		var N := 124
		var pos := []
		for k in N + 1:
			ap.seek(fmod(an.length * k / N, an.length), true)
			sk.force_update_all_bone_transforms()
			pos.append([a_g * sk.get_bone_global_pose(sk.find_bone("mixamorig_LeftToeBase")).origin,
				a_g * sk.get_bone_global_pose(sk.find_bone("mixamorig_RightToeBase")).origin])
		var vs := []
		for k in N:
			var i := 0 if pos[k][0].y < pos[k][1].y else 1
			vs.append((pos[k + 1][i].z - pos[k][i].z) / (an.length / N))
		vs.sort()
		var total := 0.0
		for x in vs:
			total += x
		print("APOYO ", clip, ": media ", total / N, " mediana ", vs[N / 2], " u/s a escala 1")
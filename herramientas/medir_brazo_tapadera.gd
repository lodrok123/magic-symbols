extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · Vuelca el brazo izquierdo del goblin de la tapadera, con sus posturas puestas, EN EL ESPACIO DEL ESCUDO (unidades de la pieza, las de
## herramientas/blender/tapadera/modelo.py). De aquí salen la correa, la hebilla y el mango a su medida: repetirlo si cambia el modelo del goblin.
## Deja output/guerrero_tapadera/brazo.json: {clip: {hueso: [[x, y, z], …]}, …}
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 medir_brazo_tapadera

const SALIDA: String = "res://output/guerrero_tapadera/brazo.json"


class Espia extends SkeletonModifier3D:
	var poses: Array[Transform3D] = []
	var mundo: Transform3D
	func _process_modification_with_delta(_delta: float) -> void:
		var sk: Skeleton3D = get_skeleton()
		poses.resize(sk.get_bone_count())
		for i in sk.get_bone_count():
			poses[i] = sk.get_bone_global_pose(i)
		mundo = sk.global_transform


func _escenario() -> void:
	var filas: PackedStringArray = []
	for _y in range(6):
		filas.append("......")
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.cargar_datos(filas, {})
	Terreno3D.activar_fuente_casillas()
	var mundo := Mundo3D.new()
	root.add_child(mundo)
	var p := Vector3(3.0, 0.0, 3.0)
	var modelo := Pj3D.new()
	mundo.add_child(modelo)
	modelo.cargar("goblin_tapadero")
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	modelo.set_alto(0.85)
	modelo.position = p
	var g: Combate3D = Combate3D.equipar(modelo, mundo, null, null)
	g.altura = 0.85
	g.quieto = true
	g.position = p
	g.mirada = Vector3(0, 0, 1)
	modelo.mirar(Vector3(0, 0, 1), 1.0)
	g.set_physics_process(false)
	g.set_process(false)
	Escudo3D.equipar(g, true, "metal")
	g.escudo.set_physics_process(false)
	var sk: Skeleton3D = modelo._esqueleto()
	var espia := Espia.new()
	sk.add_child(espia)
	modelo.arbol().active = false
	modelo._ap.active = true

	var salida: Dictionary = {}
	var clips: Dictionary = {
		"idle": modelo.clip_de("idle"), "andar": modelo.clip_de("walk"), "correr": modelo.clip_de("run"), "ataque": modelo.clip_de("attack"),
		"golpe": String(Escudo3D.ANIM_GOLPE["metal"]), "aguanta": String(Escudo3D.ANIM_AGUANTA["metal"]), "quema": modelo.clip_de(Escudo3D.ROL_MANO_QUEMADA)}
	for nombre in clips:
		var clip: String = clips[nombre]
		if not modelo._ap.has_animation(clip):
			continue
		modelo._ap.play(clip)
		modelo._ap.seek(modelo._ap.get_animation(clip).length * 0.4, true)
		modelo._ap.pause()
		for _i in 15:
			await process_frame
		salida[nombre] = _brazo(sk, espia, g.escudo)
	# El disco contra el cuerpo en los gestos sin postura de guardia: cuánto asoma tronco, cabeza o muslo por delante de la cara (u del mundo).
	var gestos: Dictionary = {
		"quemandose": modelo.clip_de(Escudo3D.ROL_MANO_QUEMADA), "respingo": Escudo3D.CLIP_QUEMA, "golpe_recibido": modelo.clip_de("hit")}
	for con in [false, true]:
		g.escudo.agarre._aj = g.escudo.agarre._aj.duplicate()
		g.escudo.agarre._aj["porta_quemandose"] = con
		for nombre in gestos:
			var clip: String = gestos[nombre]
			var largo: float = modelo._ap.get_animation(clip).length
			var peor: float = 0.0
			var cuando: float = 0.0
			for i in 20:
				modelo._ap.play(clip)
				modelo._ap.seek(largo * i / 20.0, true)
				modelo._ap.pause()
				for _k in 8:
					await process_frame
				var d: float = _asoma(sk, espia, g.escudo)
				if d > peor:
					peor = d
					cuando = i / 20.0
			print("DISCO %-15s %s: asoma %.3f u (en %.2f del clip)" % [nombre, "en guardia" if con else "con el brazo del clip", peor, cuando])
	var f := FileAccess.open(SALIDA, FileAccess.WRITE)
	f.store_string(JSON.stringify(salida))
	f.close()
	_ok("brazo volcado", salida.size() >= 5, "%d posturas" % salida.size())
	mundo.queue_free()
	await process_frame


## Los vértices del brazo izquierdo (por su hueso de más peso), con su piel puesta, en el espacio del escudo.
func _brazo(sk: Skeleton3D, espia: Espia, e: Escudo3D) -> Dictionary:
	var al_escudo: Transform3D = e.global_transform.affine_inverse() * espia.mundo
	var sale: Dictionary = {}
	for mi in sk.find_children("*", "MeshInstance3D", false, false):
		var skin: Skin = (mi as MeshInstance3D).skin
		if skin == null:
			continue
		var hueso_de: PackedInt32Array = []
		for bi in skin.get_bind_count():
			var nom: String = String(skin.get_bind_name(bi))
			hueso_de.append(sk.find_bone(nom) if nom != "" else skin.get_bind_bone(bi))
		for sup in (mi as MeshInstance3D).mesh.get_surface_count():
			var arr: Array = (mi as MeshInstance3D).mesh.surface_get_arrays(sup)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var pe: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var por: int = bo.size() / v.size()
			for k in v.size():
				var mayor: int = 0
				for j in por:
					if pe[k * por + j] > pe[k * por + mayor]:
						mayor = j
				var dom: String = sk.get_bone_name(hueso_de[bo[k * por + mayor]]).trim_prefix("mixamorig_")
				if not (dom.begins_with("LeftHand") or dom in ["LeftForeArm", "LeftArm"]):
					continue
				var q := Vector3.ZERO
				var suma: float = 0.0
				for j in por:
					var w: float = pe[k * por + j]
					if w <= 0.001:
						continue
					var bi: int = bo[k * por + j]
					q += (espia.poses[hueso_de[bi]] * (skin.get_bind_pose(bi) * v[k])) * w
					suma += w
				var l: Vector3 = al_escudo * (q / suma)
				if not sale.has(dom):
					sale[dom] = []
				sale[dom].append([snappedf(l.x, 0.0001), snappedf(l.y, 0.0001), snappedf(l.z, 0.0001)])
	return sale


## Cuánto asoma (u) el cuerpo por delante de la cara de fuera del disco, dentro de su radio: la misma cuenta que prueba_agarre_escudo.
func _asoma(sk: Skeleton3D, espia: Espia, e: Escudo3D) -> float:
	var al_escudo: Transform3D = e.global_transform.affine_inverse() * espia.mundo
	var peor: float = 0.0
	for mi in sk.find_children("*", "MeshInstance3D", false, false):
		var skin: Skin = (mi as MeshInstance3D).skin
		if skin == null:
			continue
		for sup in (mi as MeshInstance3D).mesh.get_surface_count():
			var arr: Array = (mi as MeshInstance3D).mesh.surface_get_arrays(sup)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var pe: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var por: int = bo.size() / v.size()
			for k in range(0, v.size(), 9):
				var q := Vector3.ZERO
				var suma: float = 0.0
				var mayor: float = 0.0
				var dom: String = ""
				for j in por:
					var w: float = pe[k * por + j]
					if w <= 0.001:
						continue
					var bi: int = bo[k * por + j]
					var nom: String = String(skin.get_bind_name(bi))
					var h: int = sk.find_bone(nom) if nom != "" else skin.get_bind_bone(bi)
					q += (espia.poses[h] * (skin.get_bind_pose(bi) * v[k])) * w
					suma += w
					if w > mayor:
						mayor = w
						dom = sk.get_bone_name(h).trim_prefix("mixamorig_")
				if not dom in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftUpLeg", "RightUpLeg"]:
					continue
				var l: Vector3 = al_escudo * (q / suma)
				var radio: float = Vector2(l.x, l.y).length()
				if radio >= 0.27:
					continue
				var cara: float = maxf(0.0, -0.01 + 0.044 * sqrt(maxf(0.0, 1.0 - radio * radio / 0.0676)))
				peor = maxf(peor, (l.z - (cara if dom != "Head" else 0.0)) * Escudo3D.ESCALA_EN_BRAZO)
	return peor

extends SceneTree
## MEDIDA de los giros de las dagas del goblin asesino (Equipo3D.DAGA_GIRO_*) para el modelo que haya en arte/modelos/goblin_asesino.glb (u otro: modelo_asesino_prueba.gd).
## Regla (la de Equipo3D): en el instante de SU corte (AtaqueDoble.CORTES) cada daga apunta hacia delante (+Y de la pieza → +Z del personaje), con el
## ancho de la hoja en horizontal (X de la pieza → X del personaje). La curva (derecha) tiene el filo en -X; la recta (izquierda) lo tiene a los dos lados.
## giro = (base del hueso de la mano en el corte)⁻¹ · giro(+90° en X), en grados con el orden YXZ de Node3D.rotation_degrees. Imprime las constantes.
##   godot --headless --path . --script res://herramientas/medir_dagas_asesino.gd

const ID: String = "goblin_asesino"


func _initialize() -> void:
	Estado.nuevo()
	await process_frame
	preload("res://herramientas/modelo_asesino_prueba.gd").poner()
	var mundo := Node3D.new()
	root.add_child(mundo)
	var p := Pj3D.new()
	mundo.add_child(p)
	if not p.cargar(ID):
		print("ERROR no carga ", ID)
		quit(1)
		return
	p.set_alto(0.85)
	await process_frame
	var sk: Skeleton3D = p.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ap: AnimationPlayer = p._ap
	var an: Animation = ap.get_animation(p.clip_de("ataque_cruzado"))
	var deseada := Basis(Vector3.RIGHT, PI / 2.0)
	for par in [["RightHand", AtaqueDoble.T_CORTE_DERECHO], ["LeftHand", AtaqueDoble.T_CORTE_IZQUIERDO]]:
		if p._arbol != null:
			p._arbol.active = false
		ap.active = true
		ap.play(ap.find_animation(an))
		ap.seek(float(par[1]) * an.length, true)
		ap.pause()
		sk.force_update_all_bone_transforms()
		await process_frame
		var i: int = sk.find_bone("mixamorig_" + String(par[0]))
		var mano: Basis = (sk.global_transform * sk.get_bone_global_pose(i)).basis.orthonormalized()
		var giro: Basis = mano.inverse() * deseada
		var e: Vector3 = giro.get_euler(EULER_ORDER_YXZ) * (180.0 / PI)
		var largo_hueso: float = sk.get_bone_rest(sk.find_bone("mixamorig_" + String(par[0]) + "Middle1")).origin.length() \
			if sk.find_bone("mixamorig_" + String(par[0]) + "Middle1") >= 0 else -1.0
		print("%s  corte %.2f  giro = Vector3(%.1f, %.1f, %.1f)   (muñeca → nudillo medio %.3f)" % [par[0], float(par[1]), e.x, e.y, e.z, largo_hueso])
	quit(0)

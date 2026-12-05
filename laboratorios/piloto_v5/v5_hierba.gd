extends "res://laboratorios/piloto_v4/v4_hierba.gd"
## La forma y los estados de V4, con la altura base de cada terraza y el perfil continuo.
func _multimalla(malla: Mesh, trs: Array[Transform3D], tintes: PackedColorArray, padre: Node3D, nombre: String) -> void:
	for i in trs.size():
		var t := trs[i]
		t.origin.y = Terreno3D.y_pies(Terreno3D.celda_de(t.origin))
		trs[i] = t
	# V4 suma realce_en una sola vez (perfil continuo y piedras pisables).
	super._multimalla(malla, trs, tintes, padre, nombre)

extends "res://laboratorios/piloto_hierba.gd"
## La siembra conserva las respuestas jugables y apoya cada mata sobre los realces del piloto.
func _multimalla(malla: Mesh, trs: Array[Transform3D], tintes: PackedColorArray, padre: Node3D, nombre: String) -> void:
	for i in trs.size():
		var t := trs[i]
		t.origin.y += Terreno3D.realce_en(t.origin)
		trs[i] = t
	super._multimalla(malla, trs, tintes, padre, nombre)

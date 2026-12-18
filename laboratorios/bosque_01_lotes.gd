extends "res://presentacion/prueba_test2.gd"
## Las variantes de una misma zona pueden compartir nombre y Godot las renombra.
## Identificar cada MultiMesh por su modelo, incluidas las copias de sombra.
func _transformar_vista(id: String, mm: MultiMesh, indice: int, colocacion: Transform3D, local: Transform3D) -> void:
	if indice == 0:
		mm.set_meta("modelo_bosque",id)
	super._transformar_vista(id,mm,indice,colocacion,local)

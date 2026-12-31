extends "res://herramientas/prueba_canouro_v2.gd"
## temporal (balance 28/12): la misma prueba sin el dormido de enemigos lejanos
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_zz_canouro_dormir.gd

func _init() -> void:
	Combate3D.DORMIR_LEJANOS = false

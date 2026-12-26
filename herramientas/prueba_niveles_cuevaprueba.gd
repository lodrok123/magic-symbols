extends "res://herramientas/prueba_niveles_cueva_ruinas.gd"
## CuevaPrueba (nivel de revisión de assets de la cueva, 27/11/2026) con las MISMAS comprobaciones y el mismo recorrido a pie que en prueba_niveles_cueva_ruinas.gd.
## 20/12 (MS-489): va aparte porque los tres niveles seguidos pasaban de los 1800 s con los que la batería corta cada prueba (ver NIVELES_ESTA_PRUEBA allí).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_niveles_cuevaprueba.gd [-- rapido]
## Acaba con «FALLOS: n».


func _niveles() -> Array:
	return ["CuevaPrueba"]

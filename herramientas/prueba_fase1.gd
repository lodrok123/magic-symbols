extends SceneTree

func _initialize() -> void:
	var errores: int = 0
	var rutas := Niveles.escenas_validacion()
	if rutas.size() != Niveles.niveles_validacion().size() or rutas.is_empty():
		errores += 1
	for ruta in rutas:
		if not ResourceLoader.exists(ruta):
			errores += 1
	PlayLog3D.reiniciar()
	for i in range(29):
		PlayLog3D.manifestaciones(1, "x_mano", "agua" if i < 20 else "fuego", ["linea_x", "linea_x"] if i < 16 else ["flecha"])
	if PlayLog3D.por_forma != {"haz": 16, "flecha": 13} or PlayLog3D.por_forma_interna != {"x_mano": 29}:
		errores += 1
	PlayLog3D.reiniciar()
	if not PlayLog3D.por_forma.is_empty() or not PlayLog3D.por_forma_interna.is_empty():
		errores += 1
	print("FALLOS: ", errores)
	quit(1 if errores else 0)

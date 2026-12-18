extends SceneTree

func _initialize() -> void:
	var archivo := FileAccess.open("res://herramientas/paquete_fisica/GODOT-LICENCIAS.txt", FileAccess.WRITE)
	if archivo == null:
		quit(1)
		return
	archivo.store_line(Engine.get_license_text())
	for componente in Engine.get_copyright_info():
		archivo.store_line("\n" + str(componente.name))
		for parte in componente.parts:
			archivo.store_line("\n".join(parte.copyright))
			archivo.store_line(str(parte.license))
	var todas := Engine.get_license_info()
	for clave in todas:
		archivo.store_line("\n" + str(clave))
		archivo.store_line(todas[clave])
	archivo.close()
	quit()

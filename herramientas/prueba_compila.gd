extends SceneTree
## prueba_compila.gd — carga TODOS los scripts .gd del proyecto y dice cuáles no compilan.
## Es la primera prueba de la batería rápida (tools\pruebas_rapidas.cmd): un script que no compila
## rompe a todos los que lo nombran, y en la batería completa eso se ve tarde y disfrazado de otros fallos.
##
## Uso:   Godot --headless --path . --script res://herramientas/prueba_compila.gd
##        ... -- carpeta1 carpeta2      solo esas carpetas (por defecto, las del juego, laboratorios y herramientas)
## Resultado: una línea «FALLO <ruta>» por script que no carga o no compila, y «FALLOS: N» al final.

const CARPETAS: Array[String] = ["nucleo", "mundo", "magia", "jugador", "enemigos", "objetos", "presentacion", "escenas", "arte", "laboratorios", "herramientas"]


func _initialize() -> void:
	var carpetas: Array[String] = []
	for a: String in OS.get_cmdline_user_args():
		carpetas.append(a)
	if carpetas.is_empty():
		carpetas = CARPETAS
	var rutas: Array[String] = []
	for c: String in carpetas:
		_listar("res://" + c, rutas)
	rutas.sort()
	var fallos: int = 0
	var t0: int = Time.get_ticks_msec()
	for r: String in rutas:
		var s: GDScript = ResourceLoader.load(r, "", ResourceLoader.CACHE_MODE_REUSE) as GDScript
		if s == null or not s.can_instantiate():
			fallos += 1
			print("FALLO ", r, (": no carga" if s == null else ": no compila"))
	print("prueba_compila: %d scripts en %.1f s" % [rutas.size(), float(Time.get_ticks_msec() - t0) / 1000.0])
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)


func _listar(carpeta: String, rutas: Array[String]) -> void:
	var d: DirAccess = DirAccess.open(carpeta)
	if d == null:
		return
	if d.file_exists(".gdignore"):
		return
	for sub: String in d.get_directories():
		if not sub.begins_with("."):
			_listar(carpeta + "/" + sub, rutas)
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			rutas.append(carpeta + "/" + f)

extends SceneTree
## Lista LO QUE FALTA de cada nivel de la ruta (o de los que se le pidan). Vale --headless:
##   godot --headless --path . --script res://herramientas/informe_nivel.gd -- [Nivel …]
## Mira el esqueleto, la ruta (nucleo/niveles.gd), el mapa y docs/esquemas/<Nivel>.md. Guarda el texto en Resultados/informe_niveles.txt.
## No juzga si el nivel es divertido ni si está terminado: solo lo que se puede leer en esos archivos.

const Esqueleto = preload("res://herramientas/generador_mapas/esqueleto.gd")
const Niveles = preload("res://nucleo/niveles.gd")
const SALIDA: String = "res://Resultados/informe_niveles.txt"

var _lineas: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	var niveles: Array = Array(OS.get_cmdline_user_args())
	if niveles.is_empty():
		for tramo in Niveles.RUTA_DEMO:
			niveles.append(String(tramo[0]))
		var ultimo: String = String(Niveles.RUTA_DEMO[Niveles.RUTA_DEMO.size() - 1][2]).get_slice(":", 0)
		if not niveles.has(ultimo):
			niveles.append(ultimo)
	_decir("LO QUE HACE FALTA, por nivel")
	for n in niveles:
		_nivel(String(n))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA.get_base_dir()))
	var f: FileAccess = FileAccess.open(SALIDA, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_lineas) + "\n")
	quit(0 if f != null else 1)


func _decir(t: String) -> void:
	_lineas.append(t)
	print(t)


func _nivel(n: String) -> void:
	_decir("")
	_decir("== %s" % n)
	var faltan: PackedStringArray = PackedStringArray()
	if not Niveles.ESCENAS.has(n):
		faltan.append("No está en Niveles.ESCENAS (nucleo/niveles.gd).")
	elif not ResourceLoader.exists(String(Niveles.ESCENAS[n])):
		faltan.append("No existe su escena %s." % Niveles.ESCENAS[n])
	if not FileAccess.file_exists("res://mundo/datos_nivel/mapas/%s.txt" % n):
		faltan.append("No hay mapa mundo/datos_nivel/mapas/%s.txt." % n)
	_esqueleto(n, faltan)
	_esquema(n, faltan)
	if faltan.is_empty():
		_decir("  Nada pendiente en lo que se comprueba.")
	for t in faltan:
		_decir("  - " + t)


func _esqueleto(n: String, faltan: PackedStringArray) -> void:
	var ruta: String = Esqueleto.ruta_archivo(n)
	if not FileAccess.file_exists(ruta):
		faltan.append("No hay esqueleto (créalo con ESQUEMAS.cmd %s)." % n)
		return
	var esq: Dictionary = Esqueleto.leer(n)
	for e in (esq["errores"] as PackedStringArray):
		faltan.append("Error en el esqueleto: " + e)
	if not (esq["errores"] as PackedStringArray).is_empty():
		return
	for a in (Esqueleto.comprobar(esq)["textos"] as PackedStringArray):
		faltan.append("Aviso del esqueleto: " + a)
	if FileAccess.get_file_as_string(ruta).contains("BORRADOR"):
		faltan.append("El esqueleto sigue en BORRADOR: faltan sus hitos y sus tiempos.")
	var con_papeles: bool = false
	var destino_salida: String = ""
	for b in (esq["bloques"] as Array):
		if String(b["tipo"]) == "tramo" and not (b["papeles"] as Array).is_empty():
			con_papeles = true
		if String(b["tipo"]) == "salida":
			destino_salida = String(b["a"])
	if not con_papeles:
		faltan.append("El esqueleto no dice qué se enseña (ningún tramo tiene glifo y papeles).")
	for tramo in Niveles.RUTA_DEMO:
		if String(tramo[0]) == n and destino_salida != String(tramo[2]):
			faltan.append("La salida del esqueleto («%s») no es la de la ruta («%s»)." % [destino_salida, tramo[2]])


## Lo apuntado a mano en docs/esquemas/<Nivel>.md bajo «Por decidir» y «Ideas y cambios».
func _esquema(n: String, faltan: PackedStringArray) -> void:
	var ruta: String = "res://docs/esquemas/%s.md" % n
	if not FileAccess.file_exists(ruta):
		faltan.append("No hay diagrama de salas en docs/esquemas/%s.md." % n)
		return
	var seccion: String = ""
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		var l: String = String(linea).strip_edges()
		if l.begins_with("## "):
			var t: String = l.substr(3)
			seccion = "Por decidir" if t.begins_with("Por decidir") else ("Cambio pedido" if t.begins_with("Ideas y cambios") else "")
		elif seccion != "" and l.begins_with("- ") and l.length() > 2:
			faltan.append("%s: %s" % [seccion, l.substr(2)])

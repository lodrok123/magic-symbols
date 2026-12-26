extends RefCounted
## Anota cada intento (una variante, desde que se reinicia hasta que se cierra) y lo guarda en JSON Lines.

var ruta: String = "user://pruebas_posicion/registro.jsonl"
var lineas: Array[Dictionary] = []
var intento: Dictionary = {}
var _marca: Dictionary = {}                       ## cómo iba el intento al resolver el reto anterior
var _empezado: bool = false                       ## el reloj arranca con la primera acción, no al abrir la sala


func cargar() -> void:
	lineas.clear()
	if not FileAccess.file_exists(ruta):
		return
	for texto in FileAccess.get_file_as_string(ruta).split("\n", false):
		var v: Variant = JSON.parse_string(texto)
		if v is Dictionary:
			lineas.append(v)


func abrir(variante: String) -> void:
	cerrar()
	_empezado = false
	_marca = {"segundos": 0.0, "lanzamientos": 0, "rechazos": {}, "tinta": 0.0}
	intento = {"variante": variante, "segundos": 0.0, "lanzamientos": 0, "rechazos": {}, "tinta": 0.0, "resueltos": []}


func pasa(dt: float) -> void:
	if _empezado and not intento.is_empty():
		intento["segundos"] += dt


func empezar() -> void:
	_empezado = true


## Un lanzamiento con carga que al nacer ya no cabía: se devuelve y cuenta como rechazo.
func anulado(tinta: float, motivo: String) -> void:
	intento["lanzamientos"] -= 1
	intento["tinta"] -= tinta
	rechazo(motivo)


func lanzamiento(tinta: float) -> void:
	intento["lanzamientos"] += 1
	intento["tinta"] += tinta


func rechazo(motivo: String) -> void:
	var r: Dictionary = intento["rechazos"]
	r[motivo] = int(r.get(motivo, 0)) + 1


func resuelto(reto: String, receta: String) -> void:
	if (intento["resueltos"] as Array).has(reto):
		return
	(intento["resueltos"] as Array).append(reto)
	# Solo lo gastado en ESTE reto: si no, el tercero cargaría con lo de los dos primeros y las variantes no se podrían comparar.
	var linea: Dictionary = intento.duplicate(true)
	for campo in ["segundos", "lanzamientos", "tinta"]:
		linea[campo] -= _marca[campo]
	for m in _marca["rechazos"]:
		linea["rechazos"][m] -= _marca["rechazos"][m]
		if int(linea["rechazos"][m]) == 0:
			(linea["rechazos"] as Dictionary).erase(m)
	_marca = intento.duplicate(true)
	linea.merge({"clase": "reto", "reto": reto, "receta": receta}, true)
	_guardar(linea)


## Cierra el intento; los que no tocaron nada no se guardan.
func cerrar() -> void:
	if not intento.is_empty() and (int(intento["lanzamientos"]) > 0 or not (intento["rechazos"] as Dictionary).is_empty()):
		var linea: Dictionary = intento.duplicate(true)
		linea["clase"] = "cierre"
		_guardar(linea)
	intento = {}


func _guardar(linea: Dictionary) -> void:
	linea["fecha"] = Time.get_datetime_string_from_system()
	lineas.append(linea)
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var f: FileAccess = FileAccess.open(ruta, FileAccess.READ_WRITE if FileAccess.file_exists(ruta) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(JSON.stringify(linea))


## La última vez que se resolvió ese reto en esa variante ({} si nunca).
func ultimo(variante: String, reto: String) -> Dictionary:
	for i in range(lineas.size() - 1, -1, -1):
		var l: Dictionary = lineas[i]
		if l.get("clase") == "reto" and l.get("variante") == variante and l.get("reto") == reto:
			return l
	return {}


## El texto de una casilla de la tabla comparativa.
func resumen(variante: String, reto: String) -> String:
	var l: Dictionary = ultimo(variante, reto)
	if l.is_empty():
		return "sin resolver"
	var rechazos := PackedStringArray()
	for m in (l["rechazos"] as Dictionary):
		rechazos.append("%s ×%d" % [m, int(l["rechazos"][m])])
	return "%.0f s · %d lanz. · %d tinta\n%s\n%s" % [l["segundos"], int(l["lanzamientos"]), roundi(l["tinta"]), l["receta"],
		"sin rechazos" if rechazos.is_empty() else ", ".join(rechazos)]

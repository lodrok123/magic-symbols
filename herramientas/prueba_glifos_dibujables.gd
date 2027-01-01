extends SceneTree
## GLIFOS DIBUJABLES (24/10, auditoría de Hechizo, propuesta 4): todo glifo que el jugador puede tener (activo en algún kit o
## conseguible en un cofre) y todo elemento jugable debe poder TRAZARSE: tener su trazo en la tabla de `TrazosRectos`.
## Fallo que evita: un glifo que se concede en un cofre pero no se puede dibujar porque no tiene trazo (el jugador lo ve en el libro y no hay manera de escribirlo).
## 27/12/2026: antes contaba muestras de gesture_library.tres y medía la tasa del $P, que desde el 5/11 (trazos rectos) solo queda de respaldo para sellos SIN trazo (grimorio.gd).
## Que cada trazo se reconozca y no choque con los demás lo mide `prueba_trazos_rectos`.
## Sin ventana y rápida:  godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_glifos_dibujables.gd

const ARCHIVO_COFRES: String = "res://mundo/datos_nivel/mapas/"
## Nombres que se dibujan con la raya sola (no está en SELLOS: la resuelve `Grimorio._is_straight` antes); haz y muro son sus dos orientaciones (10/12/2026).
const DE_LA_RAYA: PackedStringArray = ["haz", "muro", "linea", "linea_x", "linea_z"]

var _fallos: int = 0
var _avisos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _aviso(texto: String) -> void:
	print("AVISO " + texto)
	_avisos += 1


## Qué glifos da cada kit del Lanzador y qué cofres legendarios los conceden. Devuelve {glifo: [procedencias]}.
func _procedencias_glifos() -> Dictionary:
	var res: Dictionary = {}
	var prog: Dictionary = load("res://magia/lanzador_3d.gd").PROGRESIONES
	for kit in prog:
		for g in prog[kit]["glifos"]:
			if not res.has(g):
				res[g] = []
			res[g].append("kit " + String(kit))
	# Cofres: líneas «glifo=<id>» de los mapas (escenas/puzle.gd las convierte en Repertoire.conseguir_sigil).
	var rx := RegEx.new()
	rx.compile("glifo=(\\w+)")
	var dir := DirAccess.open(ARCHIVO_COFRES)
	if dir != null:
		for f in dir.get_files():
			if not f.ends_with(".txt"):
				continue
			var texto: String = FileAccess.get_file_as_string(ARCHIVO_COFRES + f)
			for m in rx.search_all(texto):
				var g: String = m.get_string(1)
				if not res.has(g):
					res[g] = []
				res[g].append("cofre " + f.get_basename())
	return res


## Con qué entrada de `TrazosRectos.SELLOS` se dibuja un glifo («» si no tiene trazo); un alias (levitacion) se traza como su glifo (altura).
func _trazo_de(glifo: String) -> String:
	if DE_LA_RAYA.has(glifo):
		return "raya"
	var nombre: String = Sigils.glifo_v2(glifo)
	return nombre if TrazosRectos.SELLOS.has(nombre) else ""


func _initialize() -> void:
	await process_frame
	var procedencias: Dictionary = _procedencias_glifos()
	_ok("0 se encontraron glifos de kits y cofres", procedencias.size() >= 8, "%d glifos" % procedencias.size())

	print("--- GLIFOS (kit / cofre) ---")
	var nombres: Array = procedencias.keys()
	nombres.sort()
	for g in nombres:
		var glifo: String = String(g)
		_ok("glifo %s tiene trazo" % glifo, _trazo_de(glifo) != "", "se consigue en: " + ", ".join(PackedStringArray(procedencias[g])))

	print("--- ELEMENTOS ---")
	for e in GestureLibrary.ELEMENTS:
		_ok("elemento %s tiene trazo" % e, TrazosRectos.ELEMENTOS.has(e))

	# Un sello de uso «sello» en la BIBLIA que ningún kit ni cofre da: existe pero el jugador nunca lo tiene.
	for g in GestureLibrary.BIBLIA:
		if String(GestureLibrary.BIBLIA[g]["uso"]) == "sello" and GestureLibrary.SIGILS.has(g) and not procedencias.has(g):
			_aviso("«%s» es un sello de la BIBLIA pero no está en ningún kit ni se consigue en ningún cofre (no se puede tener)" % g)

	print("FALLOS: %d   AVISOS: %d" % [_fallos, _avisos])
	quit(1 if _fallos > 0 else 0)

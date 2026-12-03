extends SceneTree
## REGRESIÓN DEL GENERADOR DE MAPAS (2/12/2026, fase 1 de docs/ANALISIS_GENERADOR_2026-12-02.md). Condición nº 1 de la fase: con los parámetros de
## hoy, `generar()` tiene que dar EXACTAMENTE el mismo texto que antes de los cambios (dados por etapa, plano congelado…), bit a bit.
##   godot --headless --path . --script res://herramientas/prueba_generador_regresion.gd                 compara con las huellas guardadas
##   godot --headless --path . --script res://herramientas/prueba_generador_regresion.gd -- --grabar     graba las huellas de hoy (hacerlo ANTES de tocar el generador)
## Recorre todos los `.txt` de mundo/datos_nivel/mapas/ con la marca del generador y una línea `; generador {…}`, los regenera con sus propios
## parámetros y retoques (como `ExportadorMapa._regenerado`) y guarda el md5 del texto sin la línea de la fecha. Solo genera TEXTO: no carga escenas
## (los mapas de ruinas grandes solo pesan al cargar la escena).
## Ojo: el texto también depende del catálogo de plantillas (reparto automático de puzles) y de otras tablas del juego. Por eso se guarda además una
## huella del catálogo: si al comparar ha cambiado, se dice, porque un fallo entonces puede no ser culpa del generador.

const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const DIR_MAPAS: String = "res://mundo/datos_nivel/mapas/"
const DIR_CATALOGO: String = "res://herramientas/generador_mapas/catalogo/"
const HUELLAS: String = "res://herramientas/generador_mapas/regresion_huellas.json"

var _fallos: int = 0


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	var grabar: bool = OS.get_cmdline_user_args().has("--grabar")
	var huellas: Dictionary = {}
	var archivos: Array = Array(DirAccess.get_files_at(DIR_MAPAS))
	archivos.sort()
	for f in archivos:
		if not String(f).ends_with(".txt"):
			continue
		var texto: String = FileAccess.get_file_as_string(DIR_MAPAS + String(f))
		if not texto.contains(Exportador.MARCA) or Exportador.parametros_de(texto).is_empty():
			continue
		var nuevo: String = Exportador._regenerado(texto)
		if nuevo == "":
			_fallos += 1
			print("FALLO %s: no se ha podido regenerar (¿el generador o algo que carga no compila?)" % f)
			continue
		huellas[String(f)] = Exportador._sin_fecha(nuevo).md5_text()
	var cat: String = _huella_catalogo()
	if grabar and _fallos > 0:
		print("No se graba nada: hay mapas que no se han podido regenerar.")
		print("FALLOS: %d" % _fallos)
		quit(1)
		return
	if grabar:
		var fa: FileAccess = FileAccess.open(HUELLAS, FileAccess.WRITE)
		fa.store_string(JSON.stringify({"catalogo": cat, "mapas": huellas}, "\t", true) + "\n")
		fa.close()
		print("Grabadas %d huellas en %s (%d ms)." % [huellas.size(), HUELLAS, Time.get_ticks_msec() - t0])
		print("FALLOS: 0")
		quit(0)
		return
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(HUELLAS))
	if not j is Dictionary:
		print("FALLO no hay huellas grabadas en %s: lanza antes con -- --grabar" % HUELLAS)
		print("FALLOS: 1")
		quit(1)
		return
	var guardadas: Dictionary = (j as Dictionary).get("mapas", {})
	if String((j as Dictionary).get("catalogo", "")) != cat:
		print("AVISO el catálogo de plantillas ha cambiado desde que se grabaron las huellas: un fallo en un mapa con puzles repartidos solos puede venir de ahí.")
	for f in guardadas:
		if not huellas.has(f):
			print("AVISO %s ya no está (o ya no es un mapa generado): no se compara." % f)
			continue
		if String(guardadas[f]) == String(huellas[f]):
			print("OK %s" % f)
		else:
			_fallos += 1
			print("FALLO %s: el texto regenerado ha cambiado" % f)
	for f in huellas:
		if not guardadas.has(f):
			print("AVISO %s es nuevo (no tiene huella grabada)." % f)
	print("%d mapas en %d ms" % [guardadas.size(), Time.get_ticks_msec() - t0])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _huella_catalogo() -> String:
	var archivos: Array = Array(DirAccess.get_files_at(DIR_CATALOGO))
	archivos.sort()
	var todo: String = ""
	for f in archivos:
		if String(f).ends_with(".txt"):
			todo += String(f) + "\n" + FileAccess.get_file_as_string(DIR_CATALOGO + String(f)) + "\n"
	return todo.md5_text()

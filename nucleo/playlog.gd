class_name PlayLog
extends RefCounted

## EL DIARIO DE LA PARTIDA, PARA LAS PRUEBAS.
##
## Escribe una línea por suceso en un archivo (formato JSON Lines: un objeto por
## línea), así que se puede abrir con cualquier editor, o cargar en una hoja de
## cálculo o en Python, sin tener que mirar jugar a nadie para saber qué pasó.
##
## QUÉ SE APUNTA (campo "evento"):
##   inicio_partida     cada vez que arranca el nivel (también al reiniciar con R)
##   trazo              un trazo reconocido: tipo, nombre, margen, calidad
##   fallo              un trazo NO reconocido: lo que se parecía y su rival
##   cast               una página lanzada: página, elemento, glifos, calidad
##   cast_bloqueado     se intentó lanzar con la página recargando
##   voltereta          el jugador rueda
##   zona               cambio de zona (con el tiempo pasado en la anterior); `zona` (el campo de TODO evento) es la zona donde está el jugador, la pone Zonas3D
##   rotulo_zona        el rótulo de la primera entrada a una zona
##   inicio_nivel       se cargó otro nivel por una salida (Niveles): el reloj y la partida siguen
##   transicion         una salida usada: de dónde a dónde
##   rompible_roto      un jarrón o una caja rota: zona, botín soltado
##   tiempo_por_zona    el resumen de segundos por zona (al morir, ganar o salir)
##   tarea              una tarea del nivel hecha
##   runas              runas nuevas conseguidas
##   muerte, victoria
##
## El tiempo "t" es en segundos de reloj desde que arrancó la partida (cuenta
## también con el libro abierto); "tiempo_por_zona" cuenta solo tiempo de juego.
##
## DÓNDE ESTÁ EL ARCHIVO: se imprime en la consola al empezar. En Windows suele
## ser %APPDATA%\Godot\app_userdata\<nombre del proyecto>\playtest_logs\
##
## Se usa desde cualquier sitio, sin tener que pasarlo de mano en mano:
##     PlayLog.event("cast", {"pagina": 1})

const CARPETA: String = "user://playtest_logs"

## La zona en la que está el jugador; la fija el nivel.
static var zona: String = ""

## Quién sabe volcar el resumen de tiempos (el nivel). Se avisa al morir o ganar.
static var volcado: Callable = Callable()

static var _file: FileAccess = null
static var _inicio_ms: int = 0
static var _partida: int = 0


## Lo pone `Niveles` justo antes de cargar otro nivel: el siguiente `nueva_partida` es el MISMO recorrido (sigue el reloj y la cuenta de partidas).
static var viaje_en_curso: bool = false

## Llamar al arrancar el nivel.
static func nueva_partida() -> void:
	zona = ""
	if viaje_en_curso:
		viaje_en_curso = false
		event("inicio_nivel")
		return
	_partida += 1
	_inicio_ms = Time.get_ticks_msec()
	event("inicio_partida")


static func t() -> float:
	return float(Time.get_ticks_msec() - _inicio_ms) / 1000.0


static func event(tipo: String, datos: Dictionary = {}) -> void:
	_abrir()
	if _file == null:
		return
	var linea: Dictionary = {"t": snappedf(t(), 0.01), "partida": _partida,
		"zona": zona, "evento": tipo}
	linea.merge(datos, true)
	_file.store_line(JSON.stringify(linea))
	_file.flush()


## 01/01/2027: la receta de un hechizo para el registro: los nombres de sus glifos (repetidos si hay varios). La usa quien apunta un golpe, para saber con qué se golpeó.
static func glifos_de(hechizo: Object) -> Array:
	var out: Array = []
	var contadores: Dictionary = hechizo.get("glifos")
	for g: Variant in contadores:
		for i: int in int(contadores[g]):
			out.append(String(g))
	return out

## Pide al nivel que escriba su resumen de tiempos (si lo hay).
static func volcar() -> void:
	if volcado.is_valid():
		volcado.call()


static func _abrir() -> void:
	if _file != null:
		return
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var marca: String = Time.get_datetime_string_from_system().replace(":", "-")
	var ruta: String = "%s/run_%s.jsonl" % [CARPETA, marca]
	if FileAccess.file_exists(ruta):
		ruta = "%s/run_%s_%d.jsonl" % [CARPETA, marca, OS.get_process_id()]      # 27/12/2026: dos copias arrancadas en el mismo segundo escribían en el mismo archivo y se lo estropeaban
	_file = FileAccess.open(ruta, FileAccess.WRITE)
	if _file == null:
		push_warning("PlayLog: no se pudo abrir %s" % ruta)
		return
	print("Diario de la prueba: ", ProjectSettings.globalize_path(ruta))

extends "res://herramientas/prueba_niveles_cueva_ruinas.gd"
## Cueva_Terrafina rehecha como pasillo con ramales (7/12/2026, lote `cueva_terrafina`). Sin ventana, con la escena de verdad: carga sin avisos, cada
## `; pieza` existe, suelo/paredes/colisión como en el mapa, y desde la entrada se llega ANDANDO a cada sala (contando lo que abre cada puzle).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cueva_terrafina.gd [-- rapido]
## Acaba con «FALLOS: n».
const NIVEL: String = "Cueva_Terrafina"


func _escenario() -> void:
	Partida.carpeta = CARPETA
	kit_de_pruebas = false
	avisos_permitidos = ["la cámara tendrá que acercarse al máximo"]          # los pasillos estrechos del recorrido (como en las cuevas de revisión)
	Flags.nuevo()
	Estado.nuevo()
	var rapido: bool = OS.get_cmdline_user_args().has("rapido")
	_ok("0 existen el mapa y la escena", FileAccess.file_exists(Exportador.ruta_mapa(NIVEL)) and FileAccess.file_exists(Exportador.ruta_escena(NIVEL)))
	await _cargar_nivel(NIVEL)
	await _comprobar_estatico()
	await _comparar_colision(NIVEL)
	await _recorrer(not rapido)
	await _descargar()
	_borrar_carpeta()

extends SceneTree
## 3/12/2026 (fase 2 del generador): exporta el nivel de prueba RecorridoCarcel desde la receta herramientas/generador_mapas/recetas/prueba_carcel.json
## (inicio → puzle de fuego que abre una barrera → la cárcel sumicia, lugar único sacado de CarcelSumicia.txt → cuerpo de guardia → puzle de fuego → tesoro
## tras una puerta con llave, cuyo cofre aparece al limpiar el cuerpo de guardia). Escribe con el exportador:
##   mundo/datos_nivel/mapas/RecorridoCarcel.txt   y   escenas/PruebaRecorridoCarcel.tscn
## y comprueba, sin cargar la escena, que el texto pasa `Exportador.validar` y que el lector del juego (HorneadorNivel.leer_mapa) lo lee igual.
##   godot --headless --path . --script res://herramientas/generar_recorrido_carcel.gd
## Volver a lanzarlo con la cárcel cambiada trae su versión de hoy (el lugar se lee del mapa de origen al generar).

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const PARAMETROS: Dictionary = {"algoritmo": "recorrido", "semilla": 1, "ancho": 0, "alto": 0, "nombre": "RecorridoCarcel", "estilo": "ruinas", "luz": "mazmorra",
	"kit": "demo", "solo_aceptados": true, "puzles": 0, "enemigos": 1.0, "titulo_nivel": "Cárcel sumicia (recorrido)"}


func _initialize() -> void:
	var fallos: int = 0
	var par: Dictionary = PARAMETROS.duplicate(true)
	par["receta"] = Exportador.leer_receta("prueba_carcel")
	var m: Dictionary = Generador.new().generar(par)
	var err: PackedStringArray = Exportador.validar(m)
	print("Mapa %d × %d, %d salas, errores: %s, avisos: %s" % [int(m["ancho"]), int(m["alto"]), (m["salas"] as Array).size(), str(err), str(m["avisos"])])
	if not err.is_empty():
		print("FALLOS: 1")
		quit(1)
		return
	var res: Dictionary = Exportador.exportar(m)
	print("Exportar: %s" % str(res))
	if not bool(res["ok"]):
		print("FALLOS: 1")
		quit(1)
		return
	# El lector del juego, sin instanciar el nivel.
	var tam: Array = []
	var filas: PackedStringArray = HorneadorNivel.leer_mapa("RecorridoCarcel", tam)
	var igual: bool = tam.size() == 2 and int(tam[0]) == int(m["ancho"]) and int(tam[1]) == int(m["alto"])
	for y in range(int(m["alto"])):
		igual = igual and y < filas.size() and filas[y].substr(0, int(m["ancho"])) == String(m["filas"][y])
	print(("OK" if igual else "FALLO") + " HorneadorNivel.leer_mapa lee el plano igual (%s)" % str(tam))
	fallos += 0 if igual else 1
	var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa("RecorridoCarcel"))
	var regenerado: Dictionary = Exportador.generar_desde_texto(texto)
	var mismo: bool = not regenerado.is_empty() and Exportador._sin_fecha(Exportador.texto_mapa(regenerado)) == Exportador._sin_fecha(texto)
	print(("OK" if mismo else "FALLO") + " el .txt se regenera igual desde su línea `; generador` (receta incluida)")
	fallos += 0 if mismo else 1
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)

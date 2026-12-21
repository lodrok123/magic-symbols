extends "res://herramientas/prueba_niveles_cueva_ruinas.gd"
## Cueva_Terrafina rehecha como pasillo con ramales (7/12/2026, lote `cueva_terrafina`). Sin ventana, con la escena de verdad: carga sin avisos, cada
## `; pieza` existe, suelo/paredes/colisión como en el mapa, y desde la entrada se llega ANDANDO a cada sala (contando lo que abre cada puzle).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cueva_terrafina.gd [-- rapido]
## Acaba con «FALLOS: n».
##
## 20/12/2026: el mapa ya NO se compara con lo que regenera el generador. Desde el 19/12 (decisión de Pablo) la sala de la salida es la arena del Xigantón,
## hecha A MANO en el .txt (71,3..80,12), y el mapa no se debe regenerar (la receta `cueva_terrafina` no tiene ese jefe); antes, el 16/12, ya se había quitado
## a mano la salida de vuelta a TerraFina. Comparar con el mapa regenerado daba fallos falsos (la arena «faltaba», la salida quitada «sobraba») y, peor, todas
## las comprobaciones de suelo, piezas y recorrido miraban un plano que no es el del juego. Ahora el plano y las piezas salen del .txt tal como está; del
## generador solo se usan las salas (los claros del recorrido) y sus errores y avisos. Lo propio de la arena lo prueba prueba_xiganton_cueva_ruta.gd.
const NIVEL: String = "Cueva_Terrafina"
const ARENA_A_MANO := Rect2i(71, 3, 10, 10)


func _escenario() -> void:
	Partida.carpeta = CARPETA
	kit_de_pruebas = false
	avisos_permitidos = ["la cámara tendrá que acercarse al máximo"]          # los pasillos estrechos del recorrido (como en las cuevas de revisión)
	mapa_a_mano = "retocado a mano: arena del Xigantón del 19/12 en %d,%d..%d,%d y salida a TerraFina quitada el 16/12; no se regenera" % [ARENA_A_MANO.position.x, ARENA_A_MANO.position.y, ARENA_A_MANO.end.x - 1, ARENA_A_MANO.end.y - 1]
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


## El mapa del nivel: el plano (filas) y las líneas (`; pieza`, `; puzle`, `; zona`…) del .txt TAL COMO ESTÁ, no los regenerados. Los objetos (lo que ocupa
## una casilla y las salidas) salen de sus `; pieza`. Del mapa regenerado quedan las salas, las estadísticas y los errores y avisos del generador.
func _mapa_de(nombre: String) -> Dictionary:
	var m: Dictionary = super(nombre)
	var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre))
	var filas := PackedStringArray()
	var lineas := PackedStringArray()
	for l in texto.split("\n"):
		var s: String = String(l).trim_suffix("\r")
		if s.begins_with(";"):
			lineas.append(s)
		elif s != "":
			filas.append(s)
	var objetos: Array = []
	for s in lineas:
		var t: PackedStringArray = s.substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			objetos.append({"c": Vector2i(t[3].to_int(), t[4].to_int()), "tipo": t[2], "id": t[1]})
	# Lo que cambia respecto al regenerado fuera de la arena (solo se informa: los retoques del 16/12 también están fuera de ella).
	var filas_gen: PackedStringArray = m["filas"]
	var distintas_fuera: int = 0
	for y in range(mini(filas.size(), filas_gen.size())):
		for x in range(mini(filas[y].length(), filas_gen[y].length())):
			if filas[y][x] != filas_gen[y][x] and not ARENA_A_MANO.grow(1).has_point(Vector2i(x, y)):
				distintas_fuera += 1
	print("      %s: plano del .txt (%d × %d); frente al regenerado cambian %d casillas fuera de la arena hecha a mano" % [nombre, filas[0].length() if not filas.is_empty() else 0, filas.size(), distintas_fuera])
	m["filas"] = filas
	m["lineas"] = lineas
	m["objetos"] = objetos
	return m

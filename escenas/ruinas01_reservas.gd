extends Node
## 21/12/2026 · Casillas sin hierba ni decorado suelto en Ruinas 01 (bloque 2 de la ruta). El motor las lee del nodo «Reglas» del nivel (`celdas_reservadas_decorado`, presentacion/prueba_test2.gd):
## aquí son las salas de la torre (filas 33 en adelante del mapa): son de piedra por dentro y la hierba y las matas verdes que salían entre las losas no pintan nada ahí.
const FILA_TORRE: int = 33      ## primera fila del mapa que es torre por dentro (ver escenas/gondemunde_torre.gd, SALAS)
const FILA_ULTIMA: int = 54
const COLUMNA_ULTIMA: int = 14
const CELDA_COLUMNAS: Vector2i = Vector2i(11, 13)      ## columnas del mapa de la quinta celda (la cárcel es de losa: sin matas)
const CELDA_FILAS: Vector2i = Vector2i(6, 10)


func celdas_reservadas_decorado() -> Array:
	var r: Array = []
	for y in range(FILA_TORRE, FILA_ULTIMA + 1):
		for x in range(COLUMNA_ULTIMA + 1):
			r.append(Vector2i(x, y))
	for y in range(CELDA_FILAS.x, CELDA_FILAS.y + 1):
		for x in range(CELDA_COLUMNAS.x, CELDA_COLUMNAS.y + 1):
			r.append(Vector2i(x, y))
	return r

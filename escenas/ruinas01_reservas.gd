extends Node
## 21/12/2026 · Casillas sin hierba ni decorado suelto en Ruinas 01. El motor las lee del nodo «Reglas» del nivel (`celdas_reservadas_decorado`, presentacion/prueba_test2.gd):
## aquí es la quinta celda (la cárcel es de losa: sin matas). 22/12: las salas de la torre ya no están en este mapa.
const CELDA_COLUMNAS: Vector2i = Vector2i(11, 14)
const CELDA_FILAS: Vector2i = Vector2i(6, 10)


func celdas_reservadas_decorado() -> Array:
	var r: Array = []
	for y in range(CELDA_FILAS.x, CELDA_FILAS.y + 1):
		for x in range(CELDA_COLUMNAS.x, CELDA_COLUMNAS.y + 1):
			r.append(Vector2i(x, y))
	return r

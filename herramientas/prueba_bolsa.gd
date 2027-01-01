extends SceneTree

## PRUEBA DE LA BOLSA (Fase 14.3, 16/10, Juego): el orden de la mochila, sin ventana. `tools\prueba_una.cmd prueba_bolsa`.
## 27/12/2026: la bolsa dibujada (BolsaUI como nodo) ya no se monta, la sustituye el menú con pestañas (lanzador_datos.gd, lanzador_interfaz.gd) y la
## mochila tiene 24 huecos desde el 14/11 (la rejilla la vigila prueba_inventario_venta_almacen). Lo vivo es `BolsaUI.ordenar`, que usa el menú.

var fallos: int = 0


func _ok(cond: bool, msg: String) -> void:
	if cond:
		print("  OK  ", msg)
	else:
		fallos += 1
		print("  FALLO  ", msg)


func _init() -> void:
	print("== Orden por categoría")
	var items: Dictionary = {"pocion": 12, "seta": 2, "lavanda": 1, "llave": 1, "baya": 3, "helecho": 1}
	var pilas: Array = BolsaUI.ordenar(items)
	var ids: Array = []
	for p in pilas:
		ids.append(p[0])
	_ok(ids == ["baya", "helecho", "lavanda", "seta", "pocion", "pocion", "llave"], "componentes por nombre, luego pociones, al final la llave: %s" % str(ids))
	_ok(pilas[4][1] == 9 and pilas[5][1] == 3, "12 pociones son una pila de 9 y otra de 3")
	_ok(Objetos.categoria("pocion") == "pociones" and Objetos.categoria("llave") == "clave" and Objetos.categoria("seta") == "componentes", "categorías de Objetos")
	_ok(Objetos.cura("pocion") and not Objetos.cura("seta"), "solo la poción cura")
	_ok(BolsaUI.ordenar({}).is_empty(), "una mochila vacía no da pilas")

	print("FALLOS: ", fallos)
	quit(1 if fallos > 0 else 0)

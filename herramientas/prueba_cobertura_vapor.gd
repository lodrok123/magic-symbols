extends SceneTree
## R1 · pantalla de vapor: las funciones PURAS de `CoberturaVapor` (tramos, casillas) con casilla = 2,3. Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_cobertura_vapor.gd
## No lee el mundo ni usa la opción `activa`: eso lo prueba `escenario_r0.gd` en el Bosque 02.

const S: float = 2.3

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


## Centro de la casilla (x, y) a la altura 0.
func _c(x: int, y: int) -> Vector3:
	return Vector3((float(x) + 0.5) * S, 0.0, (float(y) + 0.5) * S)


func _nube(x0: int, y0: int, x1: int, y1: int) -> Array:
	var res: Array = []
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			res.append(Vector2i(x, y))
	return res


func _cerca(a: float, b: float, tol: float = 0.01) -> bool:
	return absf(a - b) <= tol


func _initialize() -> void:
	# 1 sin celdas
	_ok("1 sin celdas: 0 casillas", CoberturaVapor.casillas(_c(0, 5), _c(10, 5), [], S) == 0.0)

	# 2 nube 3x3 (celdas 4..6) entre a (celda 0) y b (celda 10), por la fila central
	var nube: Array = _nube(4, 4, 6, 6)
	var r: float = CoberturaVapor.casillas(_c(0, 5), _c(10, 5), nube, S)
	_ok("2 nube 3x3 por la fila central: 3,0 casillas", _cerca(r, 3.0), "%.4f" % r)
	_ok("2 tres tramos (una celda por casilla de la fila)", CoberturaVapor.tramos(_c(0, 5), _c(10, 5), nube, S).size() == 3)

	# 3 una celda entera en horizontal; y en diagonal por el centro
	r = CoberturaVapor.casillas(_c(0, 5), _c(10, 5), [Vector2i(5, 5)], S)
	_ok("3 una celda atravesada entera en horizontal: 1,0 (cumple el umbral)", _cerca(r, 1.0) and r >= CoberturaVapor.UMBRAL_CASILLAS, "%.4f" % r)
	r = CoberturaVapor.casillas(_c(0, 0), _c(10, 10), [Vector2i(5, 5)], S)
	_ok("3 una celda atravesada en diagonal por el centro: √2", _cerca(r, sqrt(2.0)), "%.4f" % r)

	# 4 roce de esquina: el segmento x + z = 4S pasa por el vértice (2S, 2S) y solo lo tocan las celdas (1,1) y (2,2)
	var a: Vector3 = Vector3(0.0, 0.0, 4.0 * S)
	var b: Vector3 = Vector3(4.0 * S, 0.0, 0.0)
	r = CoberturaVapor.casillas(a, b, [Vector2i(1, 1), Vector2i(2, 2)], S)
	_ok("4 roce de esquina (pasa por un vértice de la celda): 0", _cerca(r, 0.0, 0.0005), "%.6f" % r)
	r = CoberturaVapor.casillas(a, b, [Vector2i(1, 2)], S)
	_ok("4 (control) la celda que SÍ atraviesa por la diagonal: √2", _cerca(r, sqrt(2.0)), "%.4f" % r)

	# 5 nube lateral que el segmento no toca
	r = CoberturaVapor.casillas(_c(0, 5), _c(10, 5), _nube(4, 7, 6, 9), S)
	_ok("5 nube lateral que no toca: 0", r == 0.0, "%.4f" % r)
	r = CoberturaVapor.casillas(_c(0, 5), _c(10, 5), _nube(4, 4, 6, 4), S)
	_ok("5 nube pegada pero fuera (fila de al lado): 0", _cerca(r, 0.0, 0.0005), "%.4f" % r)

	# 6 recorte parcial: el segmento corta un rincón de la celda (5,5): entra por el borde izquierdo a 0,25 de altura y sale por el borde de arriba, a 30°. Dentro mide 0,5 casillas.
	var dir: Vector3 = Vector3(cos(deg_to_rad(30.0)), 0.0, -0.5)
	var entra: Vector3 = Vector3(5.0 * S, 0.0, 5.25 * S)
	a = entra - dir * S                               # celda (4,5)
	b = entra + dir * S                               # celda (5,4)
	r = CoberturaVapor.casillas(a, b, [Vector2i(5, 5)], S)
	_ok("6 recorte parcial (rincón de la celda): 0,5", _cerca(r, 0.5), "%.4f" % r)

	# 7 la celda de a y la de b no cuentan aunque tengan vapor
	a = _c(2, 5)
	b = _c(9, 5)
	r = CoberturaVapor.casillas(a, b, [Vector2i(2, 5), Vector2i(9, 5)], S)
	_ok("7 la celda de a y la de b con vapor: 0", r == 0.0, "%.4f" % r)
	r = CoberturaVapor.casillas(a, b, [Vector2i(2, 5), Vector2i(9, 5), Vector2i(5, 5)], S)
	_ok("7 con una celda intermedia además: solo ella (1,0)", _cerca(r, 1.0), "%.4f" % r)

	# 8 simetría
	a = Vector3(1.3, 0.0, 17.9)
	b = Vector3(26.1, 0.0, 9.4)
	var n2: Array = _nube(3, 4, 9, 8)
	var ab: float = CoberturaVapor.casillas(a, b, n2, S)
	var ba: float = CoberturaVapor.casillas(b, a, n2, S)
	_ok("8 simetría casillas(a,b) == casillas(b,a)", _cerca(ab, ba, 0.0001) and ab > 0.0, "%.5f %.5f" % [ab, ba])

	# 9 a == b
	r = CoberturaVapor.casillas(_c(5, 5), _c(5, 5), _nube(3, 3, 7, 7), S)
	_ok("9 a == b: 0 sin errores", r == 0.0)
	r = CoberturaVapor.casillas(Vector3(3.0, 0.0, 3.0), Vector3(3.0, 5.0, 3.0), _nube(0, 0, 3, 3), S)
	_ok("9 mismo punto con distinta altura: 0", r == 0.0)

	# la altura no cuenta
	r = CoberturaVapor.casillas(Vector3(_c(0, 5).x, 7.0, _c(0, 5).z), Vector3(_c(10, 5).x, -3.0, _c(10, 5).z), nube, S)
	_ok("10 la altura no cuenta (solo XZ): 3,0", _cerca(r, 3.0), "%.4f" % r)

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

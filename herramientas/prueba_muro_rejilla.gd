extends SceneTree
## 17/12/2026 (Pablo: «el muro debe tener más impacto a lo ancho, me ha costado mucho prender fuego a los 3 setos a la vez»): el muro va a la rejilla
## (`Lanzador3D.GeometriaV2._celdas_muro_rejilla`). Comprueba que un muro de fuego de 3 ᛁ tiene 3 casillas de la fila de delante estando la jugadora en
## CUALQUIER punto de su casilla (antes, solo bien centrada), que 1 ᛁ da 1 casilla y que no incluye nunca la casilla de quien lanza.
##   godot --headless --path . --script res://herramientas/prueba_muro_rejilla.gd
## Acaba con «FALLOS: n».

var fallos: int = 0


func _ok(nombre: String, cond: bool, extra: String = "") -> void:
	print(("OK    " if cond else "FALLO ") + nombre + ("  " + extra if extra != "" else ""))
	if not cond:
		fallos += 1


func _g(n: int) -> Dictionary:
	return {"x": Sigils.semieje_horizontal_v2(n, Sigils.PASO_FONDO_V2), "y": 0.4, "z": Sigils.RADIO_BASE_V2, "props": {}, "muro_geo": true, "muro": true}


func _init() -> void:
	var cas: float = 1.0
	var c0 := Vector2i(3, 2)
	var esperadas3: Array = [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)]
	var malas: Array = []
	for fx in [0.05, 0.25, 0.5, 0.75, 0.95]:
		for fy in [0.05, 0.25, 0.5, 0.75, 0.95]:
			var o := Vector2(3.0 + fx, 2.0 + fy)
			for dx in [-0.25, 0.0, 0.25]:             # algo torcido hacia el norte
				var cs: Array = Lanzador3D.GeometriaV2.celdas(_g(3), o, Vector2(dx, -1.0).normalized(), cas)
				cs.sort()
				if cs != esperadas3:
					malas.append("%s %s → %s" % [str(o), str(dx), str(cs)])
	_ok("3 ᛁ: las 3 casillas de la fila de delante desde cualquier punto de la casilla", malas.is_empty(), str(malas.slice(0, 4)))
	var uno: Array = Lanzador3D.GeometriaV2.celdas(_g(1), Vector2(3.8, 2.8), Vector2(0, -1), cas)
	_ok("1 ᛁ: una casilla, la de delante", uno == [Vector2i(3, 1)], str(uno))
	var cinco: Array = Lanzador3D.GeometriaV2.celdas(_g(6), Vector2(3.5, 2.5), Vector2(1, 0), cas)
	# 20/12/2026 (Pablo: muros de 2 glifos y «hacia el lado más cercano»): tantas casillas como rayas; con un número par, la de más hacia el lado más cercano (en el centro exacto, +lat).
	_ok("6 ᛁ: seis casillas (semieje 1,85) en la columna x=4", cinco.size() == 6 and cinco.has(Vector2i(4, 0)) and cinco.has(Vector2i(4, 5)), str(cinco))
	var dos_oeste: Array = Lanzador3D.GeometriaV2.celdas(_g(2), Vector2(3.3, 2.5), Vector2(0, -1), cas)
	dos_oeste.sort()
	_ok("2 ᛁ: dos casillas, la de más hacia el lado más cercano (oeste)", dos_oeste == [Vector2i(2, 1), Vector2i(3, 1)], str(dos_oeste))
	var dos_este: Array = Lanzador3D.GeometriaV2.celdas(_g(2), Vector2(3.7, 2.5), Vector2(0, -1), cas)
	dos_este.sort()
	_ok("2 ᛁ: dos casillas, la de más hacia el lado más cercano (este)", dos_este == [Vector2i(3, 1), Vector2i(4, 1)], str(dos_este))
	_ok("nunca la casilla de quien lanza", not uno.has(c0))
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)

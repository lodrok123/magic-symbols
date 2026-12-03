extends SceneTree
## ESTELA EN V (3/12/2026), sin ventana: lo que guarda AguaOndas3D y cuándo la jugadora deja estela en vez de anillos.
##   godot --headless --path . --script res://herramientas/prueba_estela_agua.gd
## Termina con «FALLOS: n».

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _esperar(ms: int) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		await process_frame


func _initialize() -> void:
	await process_frame
	var o := AguaOndas3D.new()
	root.add_child(o)
	await process_frame
	# 1. Despacio no hay estela; deprisa sí, un punto cada ESTELA_CADA_S y como mucho 8 (7 guardados + el de ahora).
	o.estela(1, Vector3(0, 0, 0), Vector3(0.3, 0, 0), 1)
	_ok("1 por debajo de %.1f u/s no hay estela" % AguaOndas3D.ESTELA_VEL_MIN, (o.datos_estela()["cuantos"] as Vector2i) == Vector2i.ZERO)
	var x: float = 0.0
	for _i in 60:
		x += 0.05
		o.estela(1, Vector3(x, 0, 0), Vector3(3, 0, 0), 1)
		await process_frame
	var d: Dictionary = o.datos_estela()
	var n: int = (d["cuantos"] as Vector2i).x
	_ok("1 andando deja estela (2-8 puntos)", n >= 2 and n <= 8, "puntos %d" % n)
	var p0: Vector4 = (d["pts"] as Array)[0]
	_ok("1 el primer punto es el de ahora (edad 0, rumbo hacia +x)", is_zero_approx(p0.z) and absf(p0.w) < 0.01, str(p0))
	var p_ult: Vector4 = (d["pts"] as Array)[n - 1]
	_ok("1 los puntos envejecen hacia atrás", p_ult.z > p0.z and p_ult.x < p0.x, str(p_ult))
	# (la cola de impulsos ya la ha gastado `_paso`; cada impulso deja además su eco en CPU)
	_ok("1 y suelta ondas pequeñas al recorrer (una cada %.2f u: ~6 en 3 u)" % AguaOndas3D.ESTELA_ONDA_CADA_U, AguaOndas3D._ecos.size() >= 4 and AguaOndas3D._ecos.size() <= 8, "%d ecos" % AguaOndas3D._ecos.size())
	# 2. Prioridad: con tres que se mueven, la jugadora (prioridad 1) va primera aunque otro sea más reciente.
	o.estela(2, Vector3(5, 0, 5), Vector3(1, 0, 0), 0)
	o.estela(3, Vector3(8, 0, 8), Vector3(1, 0, 0), 0)
	await process_frame
	o.estela(3, Vector3(8.2, 0, 8), Vector3(1, 0, 0), 0)
	d = o.datos_estela()
	var c: Vector2i = d["cuantos"]
	_ok("2 caben dos estelas", c.x > 0 and c.y > 0, str(c))
	_ok("2 la primera es la de la jugadora", absf(((d["pts"] as Array)[0] as Vector4).x - x) < 0.01)
	# 3. Caducan: sin moverse, en ESTELA_VIDA_S + algo no queda nada.
	await _esperar(int(AguaOndas3D.ESTELA_VIDA_S * 1000.0) + 300)
	_ok("3 la estela se borra sola", (o.datos_estela()["cuantos"] as Vector2i) == Vector2i.ZERO)
	# 4. La jugadora: moviéndose por el agua, el paso no suelta anillo; quieta, sí.
	var e := Caminar3D.EstCam.new()
	e.vel_agua = Vector3(3, 0, 0)
	_ok("4 moviéndose a 3 u/s: estela, sin anillo de paso", Caminar3D._con_estela(e))
	e.vel_agua = Vector3(0.2, 0, 0)
	_ok("4 quieta: anillo de paso como siempre", not Caminar3D._con_estela(e))
	Caminar3D.ESTELA_AGUA = false
	e.vel_agua = Vector3(3, 0, 0)
	_ok("4 con ESTELA_AGUA = false: anillos como antes", not Caminar3D._con_estela(e))
	Caminar3D.ESTELA_AGUA = true
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

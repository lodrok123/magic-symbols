extends "res://herramientas/prueba_haz_corte_enemigos.gd"
## --headless --fixed-fps 60 --script res://herramientas/prueba_contacto_formas.gd
func _initialize() -> void:
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	await process_frame
	for el in ELEMENTOS:
		_runas[el] = load("res://nucleo/%s_rune.tres" % ELEMENTOS[el])
	_montar()
	var enemigo := _enemigo(Vector2i(4, 8))
	enemigo.position.z += 0.24
	enemigo._col.scale = Vector3.ONE * 1.5
	var radio := (enemigo._col.shape as CapsuleShape3D).radius * 1.5
	var frente := enemigo.global_position.x - sqrt(radio * radio - 0.24 * 0.24)
	_lanzar(_hz("agua", {"linea_x": 3}))
	var haz: Dictionary = _vol()["haz"]
	_ok("Haz lateral sobre cápsula escalada", absf(haz.hasta.x - frente) < 0.001 and _hay_corte(_vol()))
	_montar()
	enemigo = _enemigo(Vector2i(4, 8))
	enemigo.position.x = _origen().x + 0.45
	_lanzar(_hz("agua", {"linea_x": 3}))
	haz = _vol()["haz"]
	_ok("Haz a quemarropa hacia delante", haz.hasta.x - haz.desde.x >= 0.299 and _hay_corte(_vol()))
	_montar()
	enemigo = _enemigo(Vector2i(4, 8))
	var flecha := _hz("fuego", {"flecha": 1}).con({"gravedad": 0.0})
	var extras: Array = []
	_l.vfx_hechizo.connect(func(nombre, q, _el):
		if nombre == "prueba_contacto":
			extras.append(q))
	var hv := _lanzar(flecha.copiar().con({"efecto_impacto": "prueba_contacto"}))
	var eventos: Array = []
	hv.terminado.connect(func(c, q, n, _m): eventos.append([c,q,n]))
	var centro := enemigo._col.global_position
	hv.p = centro - Vector3.RIGHT
	hv.v = Vector3.RIGHT * 10
	hv.paso(0.105)
	_ok("Flecha sin Buscar, un impacto en la cara de entrada", eventos.size() == 1 and eventos[0][0] == "golpe" and absf(eventos[0][1].x - centro.x + 0.32) < 0.002 and eventos[0][2].x < -0.99, str(eventos))
	_ok("El efecto adicional coincide con el impacto final", extras.size() == 1 and eventos.size() == 1 and extras[0].is_equal_approx(eventos[0][1]), str(extras))
	_montar()
	eventos.clear()
	hv = _lanzar(flecha)
	hv.terminado.connect(func(c, q, n, _m): eventos.append([c,q,n]))
	var suelo := Terreno3D.y_pies(SALIDA)
	hv.p.y = suelo + 0.55
	var inicio := hv.p
	hv.v = Vector3(5, -10, 0)
	hv.paso(0.1)
	_ok("Cruce con el suelo dentro del paso", eventos.size() == 1 and eventos[0][0] == "suelo" and absf(eventos[0][1].y - suelo) < 0.001 and absf(eventos[0][1].x - inicio.x - 0.25) < 0.002 and eventos[0][2] == Vector3.UP, str(eventos))
	_montar()
	eventos.clear()
	_m._bloqueadas[Vector2i(4,8)] = true
	hv = _lanzar(flecha.copiar().con({"rebotes": 1}))
	hv.rebotado.connect(func(q, n): eventos.append([q,n]))
	var borde := 4 * Terreno3D.casilla
	hv.p.x = borde - 0.12
	hv.v = Vector3(3, 0, 6)
	hv.paso(0.1)
	_ok("Rebote oblicuo en el borde, normal perpendicular y salida tangencial conservada", eventos.size() == 1 and absf(eventos[0][0].x - borde) < 0.002 and eventos[0][1] == Vector3.LEFT and hv.v.is_equal_approx(Vector3(-3,0,6)), str(eventos))
	_montar()
	eventos.clear()
	var origen_x := _origen().x
	Terreno3D.perfil_relieve = func(q: Vector3) -> float: return 0.5 * (q.x - origen_x)
	hv = _lanzar(flecha)
	hv.terminado.connect(func(c, q, n, _m): eventos.append([c,q,n]))
	hv.p.y = suelo + 0.25
	hv.v = Vector3.RIGHT * 6
	hv.paso(0.1)
	_ok("El impacto sigue la ladera y apunta hacia fuera", eventos.size() == 1 and eventos[0][0] == "suelo" and absf(eventos[0][1].y - suelo - 0.2) < 0.002 and eventos[0][2].dot(Vector3(-0.5, 1, 0).normalized()) > 0.999, str(eventos))
	Terreno3D.perfil_relieve = Callable()
	_montar()
	eventos.clear()
	var celda := Vector2i(4,8)
	_m._bloqueadas[celda] = true
	var x := borde + 0.55
	var z := _origen().z
	var casco := PackedVector2Array([Vector2(x,z-0.6),Vector2(x+0.3,z-0.6),Vector2(x+0.3,z+0.6),Vector2(x,z+0.6),Vector2(x,z-0.6)])
	Terreno3D.huellas_poli[celda] = [casco]
	hv = _lanzar(flecha)
	hv.terminado.connect(func(c, q, n, _m): eventos.append([c,q,n]))
	hv.v = Vector3.RIGHT * 6
	for i in range(25):
		if not hv.activo:
			break
		hv.paso(1.0 / 60.0)
	_ok("La chispa llega a la cara del decorado", eventos.size() == 1 and eventos[0][0] == "muro" and absf(eventos[0][1].x - x) < 0.002 and eventos[0][2].x < -0.99, str(eventos))
	_volumenes.clear()
	_lanzar(_hz("agua", {"linea_x": 1}))
	haz = _vol()["haz"]
	_ok("El haz y su choque llegan al mismo contorno", absf(haz.hasta.x - x) < 0.002 and haz.choques.size() > 0 and absf(haz.choques[0].punto.x - x) < 0.002, str(haz))
	Terreno3D.huellas_poli.erase(celda)
	print("FALLOS: ", _fallos)
	quit(int(_fallos > 0))



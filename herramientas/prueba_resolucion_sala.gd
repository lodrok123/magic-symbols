extends SceneTree
## 22/12/2026 (Pablo eligió la B, arpa y flauta): una nota por enemigo vencido, la melodía con el último, la reja cuando ha resuelto y la corta para los puzles.
## 2/1/2027 (Pablo): sala y puzle suenan con el sonido sutil de `nivel_completado`, y vencer a un enemigo no suena (ni su nota ni las cuerdas del enemigo suelto). Lo del 22/12 sigue
## detrás de `Logros3D.NOTA_POR_ENEMIGO` y `SONIDO_ENEMIGO_SUELTO`, y aquí se comprueba de las dos maneras.
##   godot --headless --path . --script res://herramientas/prueba_resolucion_sala.gd

const CELDA := Vector2i(3, 3)
var _fallos: int = 0
var _mundo := Node3D.new()


func _ok(que: String, bien: bool, detalle: String = "") -> void:
	print(("ok     " if bien else "FALLO  ") + que + ("  [" + detalle + "]" if detalle != "" else ""))
	if not bien:
		_fallos += 1


func _s(t: float) -> void:
	await create_timer(t, true, false, true).timeout


func _limpio() -> void:
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	Logros3D._ms_sala = -99999
	Logros3D._ms_puzle = -99999
	Logros3D._ms_nota = -99999
	Logros3D._n_nota = 0


func _initialize() -> void:
	await process_frame
	root.add_child(_mundo)
	var cam := Camera3D.new()
	_mundo.add_child(cam)
	cam.current = true
	Sfx.REGISTRAR = true
	for n in ["resolucion_sala", "resolucion_puzle", "nota_caida_0", "nota_caida_1", "nota_caida_2", "nota_caida_3", "nota_caida_4"]:
		_ok("0 «%s» está en el catálogo, importado y con tono fijo" % n, Sfx.CATALOGO.has(n) and load(Sfx.CARPETA + String(Sfx.CATALOGO[n]["f"][0])) is AudioStream and float(Sfx.CATALOGO[n]["tono"]) == 0.0)

	for n in ["resolucion_sala", "resolucion_puzle"]:
		_ok("0 «%s» es el mismo sonido que «nivel_completado», a su mismo nivel" % n, Sfx.archivos_de(Sfx.CATALOGO[n]) == Sfx.archivos_de(Sfx.CATALOGO["nivel_completado"]) and Sfx.db_de(n) == Sfx.db_de("nivel_completado"), str(Sfx.archivos_de(Sfx.CATALOGO[n])))
	_ok("0 de serie, vencer a un enemigo no suena", not Logros3D.NOTA_POR_ENEMIGO and not Logros3D.SONIDO_ENEMIGO_SUELTO)

	# 1. Notas: de serie, ninguna; encendidas, en orden, y varios a la vez en arpegio.
	_limpio()
	for i in 5:
		await process_frame                      # las cargas de arriba dejan un fotograma largo, que haría saltar los tres temporizadores a la vez
	for i in 3:
		Logros3D.nota_caida(_mundo)
	await _s(0.45)
	_ok("1 de serie, un enemigo que cae no da ninguna nota", Sfx.CONTEO.is_empty(), str(Sfx.CONTEO))
	_limpio()
	Logros3D.NOTA_POR_ENEMIGO = true
	for i in 3:
		Logros3D.nota_caida(_mundo)
	_ok("1 la nota no pisa la muerte: tarda un poco", Sfx.CONTEO.is_empty(), str(Sfx.CONTEO))
	await _s(0.15)
	_ok("1 tres a la vez no suenan de golpe", Sfx.veces("nota_caida_0") == 1 and Sfx.veces("nota_caida_2") == 0, str(Sfx.CONTEO))
	await _s(0.3)
	_ok("1 y suenan las tres, cada una la suya", Sfx.veces("nota_caida_0") == 1 and Sfx.veces("nota_caida_1") == 1 and Sfx.veces("nota_caida_2") == 1, str(Sfx.CONTEO))
	Logros3D.NOTA_POR_ENEMIGO = false

	# 2. Sala: respiro, una sola melodía aunque la pidan dos, también a cámara lenta.
	_limpio()
	Engine.time_scale = 0.3
	Logros3D.sonar_sala(_mundo, false)
	Logros3D.sonar_sala(_mundo, true)
	_ok("2 hay respiro antes de la melodía y la reja tiene que esperar", Sfx.CONTEO.is_empty() and Logros3D.espera_reja() == Logros3D.ESPERA_REJA)
	await _s(0.6)
	Engine.time_scale = 1.0
	_ok("2 suena la melodía una vez, sin las cuerdas, y la cámara lenta no la retrasa", Sfx.veces("resolucion_sala") == 1 and Sfx.veces("sala_limpia") == 0, str(Sfx.CONTEO))
	Logros3D.sonar_sala(_mundo, true)
	Logros3D.reproducir("puzle_resuelto", Vector3.ZERO, null, _mundo)
	await _s(0.6)
	_ok("2 ni otra sala ni un puzle la pisan mientras suena", Sfx.veces("resolucion_sala") == 1 and Sfx.veces("resolucion_puzle") == 0, str(Sfx.CONTEO))

	# 3. Un enemigo suelto: de serie no suena; encendido, las cuerdas. La reja no espera en ningún caso.
	_limpio()
	_ok("3 de serie, un enemigo suelto no pide sonido", not Logros3D.sonar_sala(_mundo, false))
	_ok("3 ni hace esperar a ninguna reja", Logros3D.espera_reja() == 0.0)
	await _s(0.6)
	_ok("3 y no suena nada", Sfx.CONTEO.is_empty(), str(Sfx.CONTEO))
	_limpio()
	Logros3D.SONIDO_ENEMIGO_SUELTO = true
	Logros3D.sonar_sala(_mundo, false)
	_ok("3 encendido, tampoco hace esperar a ninguna reja", Logros3D.espera_reja() == 0.0)
	await _s(0.6)
	_ok("3 y da las cuerdas, no la melodía", Sfx.veces("sala_limpia") == 1 and Sfx.veces("resolucion_sala") == 0, str(Sfx.CONTEO))
	Logros3D.SONIDO_ENEMIGO_SUELTO = false

	# 4. Puzle: melodía la primera vez que lo da cada pieza.
	_limpio()
	var pieza := Node3D.new()
	_mundo.add_child(pieza)
	Logros3D.reproducir("puzle_resuelto", Vector3.ZERO, pieza, _mundo)
	_ok("4 un puzle da la melodía corta", Sfx.veces("resolucion_puzle") == 1, str(Sfx.CONTEO))
	Logros3D._ms_puzle = -99999
	Logros3D.reproducir("puzle_resuelto", Vector3.ZERO, pieza, _mundo)
	_ok("4 la misma pieza otra vez: el sonido breve", Sfx.veces("resolucion_puzle") == 1 and Sfx.veces("puzle_resuelto") == 1, str(Sfx.CONTEO))

	# 5. El cerrojo: lo que se guarda no espera; la reja, sí.
	_limpio()
	var filas: PackedStringArray = []
	for y in 8:
		filas.append("........")
	Terreno3D.cargar_datos(filas, {})
	Terreno3D.activar_fuente_casillas()
	var cj := Puzle3D.CerrojoPuzle.new()
	_mundo.add_child(cj)
	cj.preparar([CELDA], [], "", _mundo)
	cj.cerrar()
	Logros3D.sonar_sala(_mundo, true)
	cj.abrir()
	_ok("5 al resolver la sala queda vencida ya, con la reja aún cerrada", cj.vencido and cj.cerrado and Terreno3D.bloqueada(CELDA))
	await _s(Logros3D.ESPERA_REJA - 0.5)
	_ok("5 sigue cerrada mientras suena el arpegio", cj.cerrado)
	await _s(0.9)
	_ok("5 y se abre después, con el paso libre", not cj.cerrado and not Terreno3D.bloqueada(CELDA))
	_limpio()
	cj.cerrar()
	cj.abrir()
	_ok("5 sin sala recién resuelta, se abre al momento", not cj.cerrado)

	# 6. Cambiar de nivel durante el respiro: ni error ni sonido, y la siguiente sala suena.
	_limpio()
	var otro := Node3D.new()
	root.add_child(otro)
	Logros3D.sonar_sala(otro, true)
	otro.free()
	await _s(0.6)
	_ok("6 si el nivel se va durante el respiro, no suena nada", Sfx.CONTEO.is_empty() and not Logros3D._sala_pendiente, str(Sfx.CONTEO))

	Logros3D.restaurar_tiempo()
	print("FALLOS: ", _fallos)
	quit(1 if _fallos > 0 else 0)

extends "res://herramientas/escenario_base.gd"
## El tutorial de Terra Fina de principio a fin, con teclas y ratón: ningún paso avanza sin su acción; la valla para andando y corriendo y
## deja pasar saltando; no se lanza; el libro solo se abre en su paso; el final viaja a la cueva con fuego y flecha; la carpeta se devuelve.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_tutorial_terrafina -Segundos 600
## Para comprobar que la prueba se entera cuando algo se rompe (tiene que FALLAR):
##   ... -Extra "--romper=valla"      (o libro, carpeta)
## Y como lo abre el .cmd: -Extra "partidas=aparte".
## captura_tutorial_terrafina.gd hace el mismo recorrido con ventana y saca una foto por paso.

const CASA := "res://escenas/TutorialTerraFinaCasa.tscn"
const Tut := preload("res://escenas/tutorial_terrafina.gd")

var _romper := ""


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--romper="):
			_romper = a.substr(9)
			print("      ROTO A PROPÓSITO: ", _romper)
	Engine.set_meta("lab_sin_raton", true)
	_preparar_carpeta()
	var carpeta := Partida.carpeta
	Flags.nuevo()
	Estado.nuevo()
	Repertoire.paginas = []
	root.size = Vector2i(1280, 720)
	await cargar(CASA)
	if jugador == null:
		return
	kit_de_pruebas = false
	reloj.process_mode = Node.PROCESS_MODE_ALWAYS      # la Bolsa y el libro paran el árbol: sin esto, esperar no acaba nunca
	await _casa()
	await _plaza()
	await _final(carpeta)


## En headless no se autoguarda: se deja la de siempre para ver que se devuelve. Las capturas la cambian.
func _preparar_carpeta() -> void:
	Partida.carpeta = Partida.CARPETA_DEFECTO


func _foto(_nombre: String) -> void:
	await process_frame


## ---- Casa ----

func _casa() -> void:
	await avanzar_s(0.6)
	_ok("casa: empieza presentando a Mid y quieta", _paso() == "intro1" and jugador.bloqueado, _paso())
	await _foto("01_casa_quien_es_mid")
	await avanzar_s(0.5)
	_ok("casa: sin pulsar interactuar no pasa de la presentación", _paso() == "intro1")
	await _interactuar()
	await avanzar_s(0.4)
	await _interactuar()
	await avanzar_s(0.4)
	_ok("casa: dos pulsaciones y a la mesa", _paso() == "mesa" and not jugador.bloqueado, _paso())
	await _interactuar()
	_ok("casa: lejos de la mesa, interactuar no abre el libro", _paso() == "mesa")
	await _andar_a(Vector2(3.6, 0.2), 10.0)
	await avanzar_s(0.4)
	await _foto("02_casa_junto_a_la_mesa")
	await _interactuar()
	await avanzar_s(0.6)
	var libro: LibroRojo = lanzador.libro_rojo
	_ok("casa: en la mesa se abre el libro verde, con la guía del sello", _paso() == "sello" and libro.abierto and libro.estilo == "verde" and maqueta.get("calco") != null, "%s, %s" % [_paso(), libro.estilo])
	_ok("casa: en la ciudad el pie del libro no promete lanzar", libro.texto_pie().ends_with("o Esc cierra") and not libro.texto_pie().contains("lanza"), libro.texto_pie())
	await avanzar_s(1.0)
	_ok("casa: sin dibujar no avanza", _paso() == "sello" and libro._simbolo_actual_de("nucleo") == "")
	await _foto("03_casa_dibujar_sello")
	await _garabato()
	await avanzar_s(4.0)
	_ok("casa: un trazo mal hecho no escribe nada, se borra solo y se repite", _paso() == "sello" and libro._trazos.is_empty() and libro._simbolo_actual_de("nucleo") == "")
	await _pulsar(KEY_T)
	await avanzar_s(0.4)
	_ok("casa: cerrar el libro a medias vuelve a la mesa, sin apuntar", _paso() == "mesa" and not libro.abierto and not paused and not lanzador.modo_lanzar and not jugador.bloqueado, _paso())
	await _interactuar()
	await avanzar_s(0.6)
	_ok("casa: y se vuelve a abrir", _paso() == "sello" and libro.abierto, _paso())
	await _dibujar(true)
	await avanzar_s(1.8)
	_ok("casa: dibujado el sello con el ratón, queda escrito y toca el glifo", _paso() == "glifo" and libro._simbolo_actual_de("nucleo") == "fuego", "%s, %s" % [_paso(), libro.aviso])
	_ok("casa: tras el sello el libro queda limpio, sin nada rechazado", libro.aviso == "" and libro._trazos.is_empty(), libro.aviso)
	await _foto("05_casa_dibujar_glifo")
	await _dibujar(false)
	await avanzar_s(1.8)
	_ok("casa: dibujado el glifo, explica cómo se lanza", _paso() == "lanzar", "%s, %s" % [_paso(), libro.aviso])
	_ok("casa: la página 1 queda con fuego y flecha", _pagina_fuego_flecha() and libro._simbolo_actual_de("hueco:0") == "flecha", str(Repertoire.paginas.slice(0, 1)))
	await _foto("06_casa_como_se_lanza")
	await _interactuar()
	await avanzar_s(0.3)
	_ok("casa: se cierra el libro y entra el gatipedro", _paso() == "robo" and not libro.abierto and not paused, _paso())
	await _no_lanza("casa")
	# La E lo escribe sola (se comprueba en una página en blanco, sin tocar el paso).
	lanzador.clear_sequence()
	maqueta.set_meta("libro_permitido", true)
	libro.abrir()
	var calco: Object = maqueta.get("tutorial").call("poner_calco", libro)
	calco.call("pedir", "fuego", true, Color.RED)
	await _interactuar()
	await avanzar_s(1.0)
	calco.call("pedir", "flecha", false, Color.RED)
	await _interactuar()
	await avanzar_s(1.0)
	_ok("casa: la tecla de interactuar escribe sello y glifo", libro._simbolo_actual_de("nucleo") == "fuego" and libro._simbolo_actual_de("hueco:0") == "flecha" and lanzador.page == 0, libro.aviso)
	libro.cerrar(false)
	(calco as Node).get_parent().queue_free()
	maqueta.remove_meta("libro_permitido")
	await avanzar_s(0.5)
	await _foto("07_casa_el_gato_roba")
	await _esperar(func() -> bool: return _paso() == "puerta", 12.0)
	_ok("casa: se va con las bayas y toca salir", _paso() == "puerta", _paso())
	await _foto("08_casa_seguirle")
	await avanzar_s(0.5)
	_ok("casa: sin llegar a la puerta no se sale", _paso() == "puerta" and not Niveles.en_curso)
	await _andar_a(Vector2(0.0, 2.6), 10.0)
	await _andar_a(Vector2(0.0, 4.5), 6.0)
	await _llegar_a("TerraFinaPlaza")


## ---- Plaza ----

func _plaza() -> void:
	await avanzar_s(0.8)
	var gato: Object = maqueta.get("gato")
	_ok("plaza: el gato espera con las bayas", _paso() == "seguir" and gato != null and gato.get("carga") != null and not gato.call("andando"), _paso())
	await _foto("09_plaza_el_gato_espera")
	await avanzar_s(0.8)
	_ok("plaza: si Mid no se acerca, no se mueve", _paso() == "seguir" and not gato.call("andando"))
	if _romper == "valla":
		Terreno3D.jambas_bajas.clear()
	await _andar_a(Vector2(-9.0, -6.6), 8.0)
	await _esperar(func() -> bool: return _paso() == "saltar" and not gato.call("andando"), 10.0)
	_ok("plaza: al acercarse huye y salta la valla", _paso() == "saltar", _paso())
	# La valla: andando y corriendo no se pasa; saltando, sí.
	for correr: bool in [false, true]:
		_poner(Vector2(-5.4, -2.6))
		await avanzar(8)
		_tecla(KEY_SHIFT, correr)
		await _andar_a(Vector2(-5.4, 3.0), 3.0)
		_tecla(KEY_SHIFT, false)
		await avanzar(5)
		var z := _en().y
		_ok("valla: %s no se pasa" % ("corriendo" if correr else "andando"), z < -0.4 and _paso() == "saltar", "z = %.2f, paso %s" % [z, _paso()])
	await _foto("10_plaza_la_valla")
	for x: float in [-6.9, -4.0]:
		_poner(Vector2(x, -2.4))
		await avanzar(5)
		await _andar_a(Vector2(x, 3.0), 3.0)
		_ok("valla: por el lado x = %.1f tampoco se rodea" % x, _en().y < -0.4, str(_en()))
	_poner(Vector2(-5.4, -2.2))
	await avanzar(8)
	_tecla(KEY_S, true)
	await _esperar(func() -> bool: return _en().y > -1.35, 3.0)
	_tecla(KEY_SPACE, true)
	await avanzar_s(0.2)
	await _foto("11_plaza_saltando")
	await avanzar_s(0.7)
	_tecla(KEY_SPACE, false)
	_tecla(KEY_S, false)
	await avanzar_s(0.5)
	# Pasada la valla, el gato (que esperaba al pie) sigue solo.
	_ok("valla: saltando sí se pasa", _en().y > 0.4 and _paso() in ["ir_hogar", "rodar"], "z = %.2f, paso %s" % [_en().y, _paso()])
	await _no_lanza("plaza")
	await _pulsar(KEY_T)
	_ok("libro: antes de su paso no se abre", not lanzador.libro_nuevo_abierto() and not paused)

	# El hogar y el círculo de sueño.
	_poner(Vector2(-5.4, 7.0))
	await avanzar(10)
	await _andar_a(Vector2(-6.4, 12.6), 8.0)
	await _esperar(func() -> bool: return _paso() == "rodar", 5.0)
	_ok("plaza: sigue hasta el hogar y toca rodar", _paso() == "rodar", _paso())
	await _esperar(func() -> bool: return maqueta.get("_circulo") != null, 10.0)
	_ok("rodar: al acercarse sale el círculo con aviso", maqueta.get("_circulo") != null)
	await avanzar_s(0.8)
	await _foto("12_plaza_circulo_de_sueno")
	await _esperar(func() -> bool: return maqueta.get("_circulo") == null, 4.0)
	_ok("rodar: sin rodar no avanza ni hace daño", _paso() == "rodar" and jugador.vida >= 9998.0)
	await _esperar(func() -> bool: return maqueta.get("_circulo") != null, 6.0)
	_ok("rodar: y lo repite", maqueta.get("_circulo") != null)
	# Saliendo andando (sin rodar) tampoco vale.
	await _andar_a(Vector2(-6.4, 16.0), 1.4)
	await _esperar(func() -> bool: return maqueta.get("_circulo") == null, 4.0)
	_ok("rodar: salir andando no cuenta", _paso() == "rodar", _paso())
	await _andar_a(Vector2(-6.4, 13.2), 5.0)
	await _esperar(func() -> bool: return maqueta.get("_circulo") != null, 8.0)
	await avanzar_s(0.7)
	_tecla(KEY_S, true)
	_tecla(KEY_CTRL, true)
	await avanzar_s(0.25)
	await _foto("13_plaza_rodando")
	_tecla(KEY_CTRL, false)
	await avanzar_s(0.5)
	_tecla(KEY_S, false)
	await _esperar(func() -> bool: return maqueta.get("_circulo") == null, 4.0)
	await avanzar_s(0.3)
	_ok("rodar: rodando fuera se supera", _paso() == "ir_mercado", "%s, %s" % [_paso(), _en()])

	# Puente bajo, mercado y palanca.
	await _esperar(func() -> bool: return not gato.call("andando"), 12.0)
	_poner(Vector2(-4.5, 10.2))
	await avanzar(10)
	await _andar_a(Vector2(4.5, 10.2), 10.0)
	await _andar_a(Vector2(7.6, 12.0), 6.0)
	await _esperar(func() -> bool: return _paso() == "palanca" and not gato.call("andando"), 10.0)
	_ok("plaza: pasa el puente bajo y el gato se cuela tras la reja", _paso() == "palanca" and _en_de(gato.get("pj").position).x > 15.0, _paso())
	_poner(Vector2(12.6, 13.0))
	await avanzar(8)
	await _andar_a(Vector2(18.0, 13.0), 4.0)
	_ok("reja: cerrada no se pasa", _en().x < 14.8, str(_en()))
	await _foto("14_plaza_la_reja")
	await _interactuar()
	_ok("palanca: lejos de ella, interactuar no hace nada", _paso() == "palanca")
	await _andar_a(Vector2(13.4, 14.8), 6.0)
	await avanzar_s(0.3)
	await _foto("15_plaza_la_palanca")
	await _interactuar()
	await avanzar_s(1.2)
	_ok("palanca: junto a ella abre el paso", _paso() == "ir_tunel", _paso())
	await _andar_a(Vector2(13.6, 13.0), 5.0)
	await _andar_a(Vector2(17.4, 13.0), 8.0)
	_ok("reja: abierta se pasa", _en().x > 16.0, str(_en()))
	await _esperar(func() -> bool: return _paso() == "recoger", 8.0)
	_ok("túnel: el gato suelta las bayas", _paso() == "recoger" and gato.get("carga") == null, _paso())
	var bayas: Node3D = maqueta.get("_bayas")
	var b := _en_de(bayas.global_position)
	var antes := Estado.i().cuenta("baya")
	await avanzar_s(0.3)
	_ok("recoger: sin interactuar no se recogen", _paso() == "recoger" and Estado.i().cuenta("baya") == antes)
	await _andar_a(b + Vector2(-0.8, 0.3), 5.0)
	await avanzar_s(0.3)
	await _foto("16_plaza_recoger")
	await _interactuar()
	await avanzar_s(0.3)
	_ok("recoger: a la Bolsa", _paso() == "bolsa" and Estado.i().cuenta("baya") == antes + 3, "%s, %d" % [_paso(), Estado.i().cuenta("baya")])
	await _foto("17_plaza_abre_la_bolsa")

	# Bolsa y libro.
	await _pulsar(KEY_T)
	_ok("libro: con la Bolsa pendiente tampoco se abre", not lanzador.libro_nuevo_abierto() and _paso() == "bolsa")
	await _pulsar(KEY_I)
	_ok("bolsa: se abre y pasa al libro", lanzador.menu.abierta and _paso() == "libro", _paso())
	await _foto("18_plaza_la_bolsa")
	await _pulsar(KEY_I)
	await avanzar_s(0.5)
	_ok("libro: cerrar la Bolsa no basta", _paso() == "libro" and not lanzador.menu.abierta)
	if _romper == "libro":
		maqueta.remove_meta("libro_permitido")
	await _foto("19_plaza_abre_el_libro")
	await _pulsar(KEY_T)
	await avanzar_s(0.4)
	_ok("libro: en su paso sí se abre", lanzador.libro_nuevo_abierto())
	await _foto("20_plaza_el_libro")
	var tinta: float = lanzador.tinta.actual
	await _pulsar(KEY_T)
	await avanzar_s(0.5)
	_ok("libro: cerrarlo no lanza", not lanzador.libro_nuevo_abierto() and float(lanzador.cooldown_left[0]) == 0.0 and lanzador.tinta.actual >= tinta - 0.01)
	_ok("libro: cerrarlo con T no deja a Mid apuntando ni quieta", not lanzador.modo_lanzar and not jugador.bloqueado, "apunta %s, quieta %s" % [lanzador.modo_lanzar, jugador.bloqueado])
	_ok("libro: y toca apartar los tablones", _paso() == "tablones", _paso())
	await _pulsar(KEY_T)
	_ok("libro: después ya no se abre", not lanzador.libro_nuevo_abierto())


## ---- Final ----

func _final(carpeta: String) -> void:
	var boca: Vector2 = maqueta.get("_boca")
	await _andar_a(Vector2(18.4, 11.0), 6.0)
	await _andar_a(Vector2(boca.x, boca.y + 1.5), 8.0)
	await _andar_a(Vector2(boca.x, boca.y - 0.5), 3.0)
	_ok("entrada: tapiada no se entra", _en().y > boca.y + 0.5 and absf(_en().x - boca.x) < 0.8 and _paso() == "tablones", "%s, boca %s" % [_en(), boca])
	await avanzar_s(0.3)
	await _foto("21_plaza_la_entrada_tapiada")
	var raiz: Node3D = maqueta.get("_raiz_tf")
	var bajo := raiz.find_child("MourindadeBaja", true, false) as Node3D
	var restos: ArrayMesh = maqueta.get_script().recortar(bajo, raiz, AABB(Vector3(boca.x - 1.1, -0.1, boca.y - 0.1), Vector3(2.2, 3.1, 0.2)), false)
	var altos := 0                       # hojas y piedras quedan; un tablón mide más de metro y medio
	for s in restos.get_surface_count():
		var v: PackedVector3Array = restos.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		var abajo := INF
		var arriba := -INF
		for q in v:
			abajo = minf(abajo, q.y)
			arriba = maxf(arriba, q.y)
		altos += 1 if arriba - abajo > 1.5 else 0
	_ok("entrada: no queda ningún tablón en el hueco (se apartan todos)", altos == 0, "%d superficies altas" % altos)
	await _interactuar()
	await avanzar_s(1.2)
	_ok("entrada: apartados los tablones, el gato se cuela", _paso() == "entrar", _paso())
	await _foto("22_plaza_la_entrada_abierta")
	if _romper == "carpeta":
		maqueta.get("tutorial").set("carpeta_antes", "user://rota/")
	Repertoire.paginas = []          # la entrada la vuelve a escribir: se llega con ella aunque se haya borrado
	await _andar_a(Vector2(boca.x, boca.y - 0.5), 6.0)
	await _llegar_a("Cueva_Terrafina")
	await avanzar_s(1.0)
	_ok("cueva: fuego y flecha escritos", _pagina_fuego_flecha() and int(lanzador.pages[0].element) != int(Runes.Type.NONE), str(Repertoire.paginas.slice(0, 1)))
	_ok("cueva: se puede lanzar (ya no es ciudad)", not lanzador.sin_hechizos())
	# Con `partidas=aparte` (lo que pasa el .cmd) en la cueva se sigue en la carpeta del tutorial, no en las partidas de verdad.
	var esperada: String = Tut.PARTIDAS_PRUEBA if OS.get_cmdline_user_args().has("partidas=aparte") else carpeta
	_ok("la carpeta de partidas no se queda cambiada", Partida.carpeta == esperada, "%s (se esperaba %s)" % [Partida.carpeta, esperada])
	await _foto("23_cueva_llegada")


## ---- Ayudas ----

func _paso() -> String:
	var t: Object = maqueta.get("tutorial") if is_instance_valid(maqueta) else null
	return String(t.get("paso")) if t != null else ""


func _pagina_fuego_flecha() -> bool:
	if Repertoire.paginas.is_empty():
		return false
	var p := str(Repertoire.paginas[0])
	return p.contains("fuego") and p.contains("flecha")


func _pulsar(tecla: Key) -> void:
	_tecla(tecla, true)
	await process_frame
	await process_frame
	_tecla(tecla, false)
	await avanzar(8)


func _interactuar() -> void:
	await _pulsar(KEY_E)


func _esperar(que: Callable, max_s: float) -> void:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s and not bool(que.call()):
		await process_frame


func _en_de(p: Vector3) -> Vector2:
	var cero: Vector3 = maqueta.call("punto_maqueta", 0.0, 0.0)
	var k: float = (maqueta.call("punto_maqueta", 1.0, 0.0) as Vector3).x - cero.x
	return Vector2((p.x - cero.x) / k, (p.z - cero.z) / k)


func _en() -> Vector2:
	return _en_de(jugador.position)


func _poner(m: Vector2) -> void:
	var p: Vector3 = maqueta.call("punto_maqueta", m.x, m.y)
	p.y += Terreno3D.relieve_terreno_en(p)
	(jugador.get("pj") as Node3D).position = p
	jugador.position = p
	maqueta.set("_camara_salto", true)


## Anda con las teclas hacia un punto (metros de la maqueta o de la sala).
func _andar_a(m: Vector2, max_s: float) -> void:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s and not Niveles.en_curso:
		var d := m - _en()
		if d.length() < 0.25:
			break
		_tecla(KEY_W, d.y < -0.15)
		_tecla(KEY_S, d.y > 0.15)
		_tecla(KEY_A, d.x < -0.15)
		_tecla(KEY_D, d.x > 0.15)
		await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	await avanzar(2)


func _llegar_a(nivel: String) -> void:
	var t0 := Time.get_ticks_msec()
	while not Niveles.en_curso and Time.get_ticks_msec() - t0 < 5000:
		await process_frame
	_ok("empieza el viaje a " + nivel, Niveles.en_curso)
	while Niveles.en_curso and Time.get_ticks_msec() - t0 < 180000:
		await process_frame
	var llegado := false
	for hijo in root.get_children():
		if not hijo.is_queued_for_deletion() and "nivel" in hijo and String(hijo.get("nivel")) == nivel:
			maqueta = hijo
			lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
			jugador = lanzador.jugador
			jugador.vida = 9999.0
			llegado = true
	_ok("se llega a " + nivel, llegado)
	await avanzar_s(1.0)


## El ratón repasa la guía sobre el libro verde. Del sello saca la foto a medio trazo.
func _dibujar(foto_a_medias: bool) -> void:
	var calco: Object = maqueta.get("calco")
	if calco == null:
		return
	if foto_a_medias:
		# La foto, con un trazo a medias que luego se tira: mientras se saca, el ratón de verdad puede meter puntos.
		var primera: PackedVector2Array = calco.call("trazos")[0]
		_raton_boton(calco.call("en_pantalla", primera[0]), true)
		for i in range(1, primera.size() * 2 / 3):
			_raton_mueve(calco.call("en_pantalla", primera[i]))
			await process_frame
		await _foto("04_casa_sello_a_medias")
		var lib: Object = calco.get("libro")
		lib.set("_dibujando", false)                      # soltarlo lo daría por bueno: dos tercios del «<» ya son fuego
		lib.set("_trazo", PackedVector2Array())
		lib.call("_borrar_trazo")
		_raton_boton(calco.call("en_pantalla", primera[0]), false)
		await avanzar(3)
	for linea: PackedVector2Array in calco.call("trazos"):
		_raton_boton(calco.call("en_pantalla", linea[0]), true)
		for i in range(1, linea.size()):
			_raton_mueve(calco.call("en_pantalla", linea[i]))
		_raton_boton(calco.call("en_pantalla", linea[linea.size() - 1]), false)      # todo en el mismo fotograma: nada se cuela
		await process_frame


func _raton_mueve(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(ev, true)


## Una raya suelta que no es ninguna runa de fuego.
func _garabato() -> void:
	var calco: Object = maqueta.get("calco")
	var z: Dictionary = calco.get("libro").call("zona_trazado")
	var c: Vector2 = z["centro"]
	var r: float = z["radio"]
	var puntos: Array = [c + Vector2(-r, -r) * 0.5, c + Vector2(r, -r) * 0.5, c + Vector2(-r, r) * 0.5, c + Vector2(r, r) * 0.5, c + Vector2(-r, -r) * 0.4]
	_raton_boton(calco.call("en_pantalla", puntos[0]), true)
	for i in range(1, puntos.size()):
		for k in range(1, 11):
			var ev := InputEventMouseMotion.new()
			ev.position = calco.call("en_pantalla", (puntos[i - 1] as Vector2).lerp(puntos[i], float(k) / 10.0))
			ev.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(ev, true)
			await process_frame
	_raton_boton(calco.call("en_pantalla", puntos[puntos.size() - 1]), false)
	await process_frame


func _raton_boton(pos: Vector2, pulsado: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = pos
	ev.pressed = pulsado
	root.push_input(ev, true)


func _no_lanza(donde: String) -> void:
	var tinta: float = lanzador.tinta.actual
	_tecla(KEY_1, true)
	await avanzar(8)
	var apuntando: bool = lanzador.modo_lanzar or lanzador.conjurando
	_raton_boton(Vector2(760, 300), true)
	await avanzar(2)
	_raton_boton(Vector2(760, 300), false)
	_tecla(KEY_1, false)
	await avanzar(8)
	_ok("%s: no se puede lanzar" % donde, not apuntando and float(lanzador.cooldown_left[0]) == 0.0 and lanzador.tinta.actual >= tinta - 0.01)

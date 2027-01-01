extends "res://herramientas/prueba_haz_sostenido.gd"
## Bosque 03. Se apunta desde el sur, se lanza en rápido y se abre y lee con E.
const NIVEL := "res://escenas/PruebaBosqueCabana.tscn"
const ABIERTO := "bosquecabana.arcon.cofre"
const LEIDO := "bosquecabana.leonardo.papel4"

func _apuntar_este() -> void:
	_raton(_pantalla_de(jugador.position + Vector3.FORWARD * 2.5 * Terreno3D.casilla))

func _interactuar() -> void:
	_tecla(KEY_E, true)
	await avanzar(2)
	_tecla(KEY_E, false)
	await avanzar(2)

func _visitar() -> Puzle3D.CofrePuzle:
	await cargar(NIVEL, true)
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()
	colocar_jugador(Vector2i(32, 46))      # 29/12/2026: a 2 casillas, el alcance del haz
	await avanzar(40)
	var pz := maqueta.get_node("Puzles") as Puzle3D
	for id in ["b3_colmena_i", "b3_colmena_d"]:
		_ok("El banco ya está vacío", pz.nodo(id) != null and pz.nodo(id).estado == "vacia")
	return pz.nodo("b3_arcon_cera") as Puzle3D.CofrePuzle

func _recargar() -> Puzle3D.CofrePuzle:
	_ok("Se escribe la partida de prueba", Partida.guardar(1, {"nivel": "BosqueCabana"}))
	maqueta.queue_free()
	await avanzar(5)
	Flags.nuevo()
	Estado.nuevo()
	_ok("Se lee el archivo de la ranura de prueba", not Partida.cargar(1).is_empty())
	return await _visitar()

func _escenario() -> void:
	await _probar_arcon()
	# El nivel precarga las salidas en segundo plano. Evitar cerrar Godot en mitad de la lectura.
	var limite := Time.get_ticks_msec() + 30000
	while Niveles._precarga_en_marcha and Time.get_ticks_msec() < limite:
		await process_frame

func _probar_arcon() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Partida.carpeta = "user://prueba_arcon_cera"
	kit_de_pruebas = false
	var cf := await _visitar()
	_ok("Arcón y cera presentes", cf != null and cf.cera != null)
	if cf == null or cf.cera == null:
		return
	var antes := Estado.i().cuenta("panal")
	print("Medidas del arcón cerrado: ", Pieza3D._caja(cf.modelo, Transform3D.IDENTITY))
	if "doble" in OS.get_cmdline_user_args():
		# La ruta solo exige una línea. Aquí se comprueba la mejora con dos.
		Repertoire.activate_all()
		Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 3)
		_preparar("fuego", ["linea_x", "linea_x"])
		_ok("Se lanza el haz doble", await _lanzar_haz())
		await _sostener(0.55)
		_ok("Dos líneas dan dosis y media (29/12/2026: ×1,5 con el haz de 2 casillas) sin llegar aún al umbral", cf.cera.calor > 0.75 and cf.cera.calor < 1.1, str(cf.cera.calor))
		await avanzar_s(0.5)
		_tecla(KEY_1, false)
		await avanzar(3)
		_ok("El doble funde antes que el sencillo (1,5 s)", cf.cera.fundida and cf.es_cerrado and Estado.i().cuenta("panal") == antes)
		return
	_ok("Sellado, sin papel ni apertura por acción", cf.es_cerrado and not cf.abrir() and cf.papel == null)
	var flecha := Hechizo.new()
	flecha.elemento = "fuego"
	flecha.glifos = {"flecha": 1}
	cf.cera.on_spell_hit(null, Vector3.FORWARD, flecha)
	_ok("El impacto de flecha no aporta calor", cf.cera.calor == 0.0 and not cf.cera.spell_reacts(null, Vector3.FORWARD, flecha))
	cf.cera.calentar(3.0, "agua")
	_ok("Solo sirve el fuego", cf.cera.calor == 0.0)
	_preparar("fuego", ["linea_x"])
	var prevista := false
	if await _lanzar_haz():
		var hs := lanzador._haz_sost
		for e in PrevisionHechizo.prever(lanzador, hs.datos, hs.origen, hs.dir):
			if e.get("nodo") == cf.cera and e.reaccion == "calienta_cera":
				prevista = true
	_ok("El haz de la ruta indica que se puede calentar el cierre", prevista)
	# 01/01/2027: decisión del 30/12 (chorro mantenido, `Hechizo.HAZ_MANTENIDO`): un toque suelto calienta `HAZ_CALIENTA_S` (antes no calentaba).
	# Se lee 0,2 s después del último calor, dentro de la espera del sello: el calor tiene que ser el entero (una ᛁ, ×1).
	var toque: float = Hechizo.HAZ_CALIENTA_S
	var espera: float = cf.cera.ESPERA
	var enfria: float = cf.cera.ENFRIAMIENTO
	var dos_fot := 2.0 / 30.0
	await avanzar_s(toque + espera * 0.5)
	_ok("Un toque suelto calienta HAZ_CALIENTA_S y no funde", absf(cf.cera.calor - toque) < 0.001 and not cf.cera.fundida and cf.es_cerrado, str(cf.cera.calor))
	# 01/01/2027 (30/12): ese calor se enfría como cualquier otro: espera del sello y su ritmo, hasta 0.
	await avanzar_s(0.8)
	var a_medias: float = toque - enfria * (espera * 0.5 + 0.8 - espera)
	_ok("El calor del toque se enfría con la espera y el ritmo del sello", absf(cf.cera.calor - a_medias) <= enfria * dos_fot + 0.001, str([cf.cera.calor, a_medias]))
	await avanzar_s(a_medias / enfria + 0.1)
	_ok("Tras el toque vuelve a 0", cf.cera.calor == 0.0, str(cf.cera.calor))
	_preparar("fuego", ["linea_x"])
	_ok("Se lanza el segundo haz", await _lanzar_haz())
	_ok("Se sostiene", await _sostener(0.0))
	# 01/01/2027 (30/12): al sostener, lo que había del toque antes de volver a pulsar se queda y los `HAZ_CALIENTA_S` restantes ya no suman: calor = previo + tiempo sostenido.
	var previo: float = cf.cera.calor - float(lanzador._haz_sost.get("t", -1.0))
	# Salen dos fotogramas justos (0,0667); el tope es de tres para que un fotograma de más al entregar la tecla no la haga fallar. A doble ritmo serían 0,133: falla igual.
	_ok("Antes de sostener solo entran unos fotogramas del toque", previo > 0.001 and previo <= 3.0 / 30.0 + 0.001, str(previo))
	await avanzar_s(0.55)
	var al_soltar := cf.cera.calor
	_tecla(KEY_1, false)
	await avanzar(2)  # parse_input_event entrega la liberación al procesar la cola.
	var parcial := cf.cera.calor
	# 01/01/2027 (30/12): al tiempo sostenido se le suma solo lo que el toque calentó antes de volver a pulsar.
	_ok("Al terminar solo cuenta el tiempo sostenido (más el arranque del toque)", lanzador._haz_sost.is_empty() and absf(float(_ultimo_fin().get("s", -1.0)) + previo - parcial) < 0.006, str([previo, al_soltar, parcial, _ultimo_fin()]))
	await avanzar_s(0.2)
	_ok("Sostén breve, sin fusión y con margen al soltar", parcial > 0.45 and parcial < 0.8 and is_equal_approx(parcial, cf.cera.calor) and not cf.abrir(), str(parcial))
	await avanzar_s(0.5)
	_ok("La cera se enfría al interrumpir", cf.cera.calor > 0 and cf.cera.calor < parcial)
	await avanzar_s(1.5)
	_ok("Vuelve a estar fría", cf.cera.calor == 0.0)
	_preparar("fuego", ["linea_x"])
	_ok("Se lanza el tercer haz", await _lanzar_haz())
	await _sostener(1.3)
	_ok("Antes del umbral sigue sellado", not cf.sellado_cumplido() and cf.cera.calor >= 1.25, str(cf.cera.calor))
	await avanzar_s(0.3)
	_tecla(KEY_1, false)
	await avanzar(3)
	_ok("Fusión permanente sin cobrar a distancia", cf.cera.fundida and cf.es_cerrado and Flags.i().tiene(ABIERTO + ".cera") and not Flags.i().tiene(ABIERTO) and Estado.i().cuenta("panal") == antes)
	if not cf.cera.fundida:
		return
	cf = await _recargar()
	_ok("Al volver solo queda el charco y el premio está pendiente", cf.cera.fundida and cf.cera._charco.visible and not cf.cera._capa.visible and cf.es_cerrado and cf.papel == null)
	colocar_jugador(Vector2i(32, 45))
	await avanzar(10)
	var cap := Estado.i().capacidad
	Estado.i().capacidad = 0
	await _interactuar()
	_ok("Una mochila llena deja el premio en el arcón", not cf._abriendo and cf.es_cerrado and not Flags.i().tiene(ABIERTO))
	Estado.i().capacidad = cap
	await _interactuar()
	await avanzar_s(2.0)
	_ok("E abre y da un único panal", cf.es_abierto and Flags.i().tiene(ABIERTO) and not cf.abrir() and Estado.i().cuenta("panal") == antes + 1)
	_ok("Papel disponible, todavía sin leer", cf.papel != null and not Flags.i().tiene(LEIDO))
	if cf.papel == null:
		return
	await _interactuar()
	_ok("E lee el cuarto papel de Leonardo", Flags.i().tiene(LEIDO) and cf.papel.ultimo.contains("bajo el castaño"))
	cf = await _recargar()
	_ok("Segunda visita sin duplicar el botín", cf.es_abierto and cf.papel != null and Flags.i().tiene(LEIDO) and not cf.abrir() and Estado.i().cuenta("panal") == antes + 1)


extends "res://herramientas/prueba_glifos_ganados.gd"

func _escenario() -> void:
	kit_de_pruebas = false
	Partida.carpeta = "user://fraga_secretos_" + str(Time.get_ticks_usec()) + "/"
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	Partida.nueva()
	if not await _entrar_en("Bosque01Prototipo01"):
		_ok("carga",false)
		return
	_sin_enemigos()
	var pz := maqueta.get_node("Puzles") as Puzle3D
	_ok("Pulso no regalado", not Repertoire.sigil_active("raido"))
	var salida := pz.nodo("a_salida_2") as SalidaNivel3D
	if HiloDemo.acaba_en(HiloDemo.FIN_FRAGA):
		_ok("no omitir la campana",salida.requisito.is_valid() and not salida.requisito.call())
	for caso in CASOS:
		if caso.nombre in ["pulso","rebote"]:
			_ok("ceremonia " + caso.nombre, await _coger_cofre(caso))
			_ok("persistencia " + caso.nombre, _ganado(caso))
	if HiloDemo.acaba_en(HiloDemo.FIN_FRAGA):
		_ok("dos secretos abren el paso",salida.requisito.is_valid() and salida.requisito.call())
	var eco := pz.nodo("fr_eco")
	_ok("receptor en reposo", not eco.activo)
	colocar_jugador(Vector2i(27,70))
	_ok("pulso local", lanzar("fuego",["raido"],Vector3.FORWARD))
	await avanzar_s(2.0)
	_ok("campana", eco.activo and not pz.nodo("cats11_cofre").es_oculto)
	colocar_jugador(Vector2i(10,26))
	var farol := pz.nodo("cats10_br_capilla")
	for offset in [0.0, -0.25, 0.25, -0.5, 0.5]:
		lanzador.tinta.actual = lanzador.tinta.maxima
		lanzar("fuego",["flecha","flecha","rebote"],Vector3(-5,0,-3+offset))
		await avanzar_s(1.5)
		if farol.is_lit:
			print("LAXE: ", offset)
			break
	_ok("laxe desde la cara oeste",farol.is_lit)

extends "res://herramientas/escenario_base.gd"
## Prueba los archivos entregados: reproducibilidad, 30 salas, contratos de
## piezas, destinos del selector y repertorio real en las tres alas nuevas.
const G = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const E = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const ORIGINALES = preload("res://herramientas/generar_ruinas_glifos.gd")

func _escenario() -> void:
	kit_de_pruebas = false
	Partida.carpeta = "user://prueba_30_ruinas/"
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://mundo/datos_nivel/ruinas_alternativas.json"))
	var ids: Dictionary = {}
	var alternativas: int = 0
	for id in ORIGINALES.SALAS_GLIFOS: ids[id] = true
	for ala in config["alas"]:
		for sala in ala["salas"]:
			_ok("id nuevo y unico " + sala["id"], not ids.has(sala["id"]))
			ids[sala["id"]] = true
			_ok("dos o mas soluciones " + sala["id"], sala["soluciones"].size() >= 2)
			alternativas += sala["soluciones"].size()
	_ok("treinta salas distintas", ids.size() == 30)
	_ok("al menos 42 alternativas nuevas", alternativas >= 42, str(alternativas))
	for ala in config["alas"]:
		var filtros: PackedStringArray = OS.get_cmdline_user_args()
		if not filtros.is_empty() and not filtros.has("ala=" + String(ala["nombre"]).right(1)): continue
		Flags.nuevo()
		Estado.nuevo()
		var nombre: String = ala["nombre"]
		var texto: String = FileAccess.get_file_as_string(E.ruta_mapa(nombre))
		var mapa: Dictionary = G.new().generar(E._tipar(E.parametros_de(texto)), E.retoques_de(texto), E.enlaces_de(texto), E.puzles_de(texto), E.movidos_de(texto), E.anadidos_de(texto), E.apariciones_de(texto))
		_ok(nombre + " se reproduce con el generador", E._sin_fecha(texto) == E._sin_fecha(E.texto_mapa(mapa)))
		_ok(nombre + " contiene siete plantillas", mapa["puzles"].size() == 7)
		_ok(nombre + " estilo ruinas", mapa["parametros"]["estilo"] == "ruinas" and mapa["parametros"]["algoritmo"] == "pagina")
		await cargar(E.ruta_escena(nombre), false)
		var pz: Puzle3D = maqueta.get_node("Puzles")
		var control: Node = maqueta.get_node("RuinasAlternativas")
		await avanzar(8)
		_ok(nombre + " monta sin avisos de piezas", pz.avisos.is_empty(), str(pz.avisos))
		_ok(nombre + " selector listo", control.listo and control.destinos.size() == 7)
		_ok(nombre + " solo tres sellos", Repertoire.active_elements() == PackedStringArray(["fuego", "agua", "tierra"]))
		var glifos: PackedStringArray = Repertoire.active_sigils()
		_ok(nombre + " seis glifos de demo", glifos.size() == 6 and glifos.has("rebote") and glifos.has("buscar") and glifos.has("raido") and glifos.has("suelo") and glifos.has("linea") and glifos.has("flecha"), str(glifos))
		for destino in control.destinos:
			var celda: Vector2i = destino["celda"]
			_ok("entrada firme %d" % int(destino["numero"]), not Terreno3D.es_vacio(celda) and not Terreno3D.bloqueada(celda), str(celda))
			control.ir_a(celda)
			_ok("selector llega a %d" % int(destino["numero"]), celda_jugador() == celda)
		maqueta.get_parent().remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
		lanzador = null
		jugador = null
		await avanzar(12)
	Partida.carpeta = Partida.CARPETA_DEFECTO

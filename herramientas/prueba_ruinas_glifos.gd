extends "res://herramientas/escenario_base.gd"
## Carga el nivel RuinasGlifos generado de verdad y prueba lo que es del NIVEL:
## que se reproduce desde el generador, monta sus piezas sin avisos, el repertorio de
## la demo y el selector de salas. 2/12/2026: las soluciones de cada sala (varias por
## sala, con hechizos reales) las prueba prueba_soluciones_ruinas.gd sobre rg_*.
## godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ruinas_glifos.gd

const G = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const E = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const R = preload("res://herramientas/generar_ruinas_glifos.gd")
const CONTROL = preload("res://escenas/ruinas_glifos_control.gd")

func _escenario() -> void:
	kit_de_pruebas = false
	Partida.carpeta = "user://prueba_ruinas_glifos/"
	Flags.nuevo()
	Estado.nuevo()
	var texto: String = FileAccess.get_file_as_string(E.ruta_mapa("RuinasGlifos"))
	_ok("existe el nivel generado", not texto.is_empty())
	if texto.is_empty(): return
	var mapa: Dictionary = G.new().generar(E._tipar(E.parametros_de(texto)), E.retoques_de(texto), E.enlaces_de(texto), E.puzles_de(texto), E.movidos_de(texto), E.anadidos_de(texto), E.apariciones_de(texto))
	R.adaptar_huecos(mapa)
	_ok("el mapa se reproduce desde el generador de ruinas", E._sin_fecha(texto) == E._sin_fecha(E.texto_mapa(mapa)))
	_ok("nueve plantillas conservadas en puzles_mano", mapa["puzles"].size() == 9)
	_ok("estilo y algoritmo de ruinas", mapa["parametros"]["estilo"] == "ruinas" and mapa["parametros"]["algoritmo"] == "pagina")
	await cargar(E.ruta_escena("RuinasGlifos"), false)
	var pz: Puzle3D = maqueta.get_node("Puzles")
	var control: Node = maqueta.get_node("RuinasGlifos")
	await avanzar(10)
	_ok("piezas y reglas sin avisos", pz.avisos.is_empty(), str(pz.avisos))
	_ok("control local listo", control.listo)
	var mecanismos: Dictionary = {}
	for pieza in pz.piezas():
		if pieza.tipo == "mecanismo" and is_instance_valid(pieza.nodo): mecanismos[String(pieza.nodo.get("tipo"))] = true
	_ok("los cuatro mecanismos estan montados como piezas", mecanismos.size() == 4, str(mecanismos.keys()))
	_ok("solo tres sellos", Repertoire.active_elements().size() == 3)
	var glifos: PackedStringArray = Repertoire.active_sigils()
	_ok("los seis glifos de la demo", glifos.size() == 6 and glifos.has("rebote") and glifos.has("buscar") and glifos.has("raido") and glifos.has("suelo") and not glifos.has("barrera"), str(glifos))
	_ok("seis huecos por pagina", Repertoire.max_sigils_per_page == 6)
	# Cada boton del selector lleva a una casilla de suelo de su sala.
	for destino in CONTROL.DESTINOS:
		var hallada: bool = false
		for pieza in pz.piezas():
			if not String(pieza.id).contains("_"): continue
			if String(pieza.id).substr(String(pieza.id).find("_")) != String(destino[1]): continue
			var c: Vector2i = pieza.celda + destino[2]
			hallada = true
			_ok("selector «%s» cae en suelo libre" % destino[0], Terreno3D.en_mapa(c) and not Terreno3D.bloqueada(c) and not Terreno3D.es_vacio(c) and Terreno3D.letra_de(c) != "#", str(c))
		_ok("selector «%s» encuentra su sala" % destino[0], hallada)
	Partida.carpeta = Partida.CARPETA_DEFECTO
	maqueta.queue_free()
	await avanzar(5)

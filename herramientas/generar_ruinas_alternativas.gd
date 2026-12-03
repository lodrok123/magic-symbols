extends "res://herramientas/escenario_base.gd"
## Tres alas de siete salas (RuinasAlternativasA/B/C). Se mantienen los planos del generador de ruinas y sus instancias del catálogo; cada ala se carga por
## separado para acotar memoria.
## 3/12 (fase 4 del generador): parámetros, salas (ordenadas de la plantilla más grande a la más pequeña) y colocación son DATOS en
## herramientas/generador_mapas/lotes/ruinas_alternativas.json; este script es un envoltorio fino de `Lotes.exportar_lote("ruinas_alternativas")`. El nodo
## `RuinasAlternativas` de la escena es un post-paso del lote; sus `destinos` (la casilla de entrada de cada sala en ESTE mapa) los calcula el código
## registrado «destinos_alternativas» (lotes.gd) con mundo/datos_nivel/ruinas_alternativas.json.
## Primero: python tools/preparar_ruinas_variantes.py
##   godot --headless --path . --script res://herramientas/generar_ruinas_alternativas.gd -- sin_cargar [ala=A] [buscar]

const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const LOTE: String = "ruinas_alternativas"


func _escenario() -> void:
	var filtro: String = ""
	var cargar_alas: bool = true
	var opciones: Dictionary = {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ala="): filtro = arg.substr(4)
		if arg == "sin_cargar": cargar_alas = false
		if arg == "buscar": opciones["buscar"] = true
	var lote: Dictionary = Lotes.leer_lote(LOTE)
	for e in lote.get("niveles", []):
		var nombre: String = String(e["nombre"])
		if filtro != "" and not nombre.ends_with(filtro): continue
		opciones["solo"] = nombre
		var r: Dictionary = Lotes.exportar_lote(LOTE, opciones)
		var inf: Dictionary = (r["niveles"] as Array)[0] if not (r["niveles"] as Array).is_empty() else {}
		_ok(nombre + ": caben las siete salas y se exporta", bool(r["ok"]) and not inf.is_empty(), str(r["errores"]))
		if inf.is_empty() or (inf["mapa"] as Dictionary).is_empty(): continue
		var destinos: Array = (inf["nodos"] as Array)[0]["propiedades"]["destinos"] if not (inf["nodos"] as Array).is_empty() else []
		print(nombre, " ", inf["estado"], " SEMILLA ", inf["mapa"]["parametros"]["semilla"], " SALAS ", destinos.size())
		if cargar_alas:
			var ruta: String = Exportador.ruta_escena(nombre)
			await cargar(ruta, false)
			var pz: Puzle3D = maqueta.get_node("Puzles")
			_ok(nombre + ": sin avisos de piezas", pz.avisos.is_empty(), str(pz.avisos))
			maqueta.get_parent().remove_child(maqueta)
			maqueta.queue_free()
			maqueta = null
			await avanzar(8)

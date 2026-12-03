extends "res://herramientas/escenario_base.gd"
## Nivel aislado de los nueve diseños (RuinasGlifos). Usa el generador pagina con estilo ruinas, sus plantillas, su buscador de salas y su exportador.
## 3/12 (fase 4 del generador): los parámetros, la lista de salas y la colocación son DATOS en herramientas/generador_mapas/lotes/ruinas_glifos.json; este script
## es un envoltorio fino de `Lotes.exportar_lote("ruinas_glifos")`. Los dos pasos que hacía después de generar son post-pasos del lote: «adaptar_huecos» (mapa,
## código en lotes.gd) y el nodo de control `RuinasGlifos` (escenas/ruinas_glifos_control.gd) en la escena (`post_escena`, datos). Antes ese nodo se metía
## parcheando la .tscn y una exportación desde la herramienta lo perdía; ahora el exportador conserva los nodos añadidos.
##   godot --headless --path . --script res://herramientas/generar_ruinas_glifos.gd [-- sin_cargar] [-- buscar] [-- semilla=N]
## `semilla=N` prueba esa semilla (recolocando) SIN cambiar el lote; `buscar` busca otra y la guarda en el lote. Ojo: cargar la escena gasta mucha memoria.

const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const LOTE: String = "ruinas_glifos"
const NOMBRE_GLIFOS: String = "RuinasGlifos"
const CONTROL: String = "res://escenas/ruinas_glifos_control.gd"
## Las nueve salas (las lee prueba_prototipo_30_ruinas.gd): salen del lote.
static var SALAS_GLIFOS: Array = _salas_del_lote()


static func _salas_del_lote() -> Array:
	for e in Lotes.leer_lote(LOTE).get("niveles", []):
		if String(e["nombre"]) == NOMBRE_GLIFOS:
			if e.has("colocar"):
				return (e.get("colocar", {}) as Dictionary).get("puzles", [])
			# 3/12 (salas a medida): sin receta de colocación, las plantillas de los nodos de puzle de su receta de recorrido
			var res: Array = []
			var rec: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://herramientas/generador_mapas/recetas/%s.json" % String(e.get("receta_de", ""))))
			if rec is Dictionary:
				for n in rec.get("nodos", []):
					if String(n.get("tipo", "")) == "puzle" and n.has("plantilla"):
						res.append(String(n["plantilla"]))
			return res
	return []


func _escenario() -> void:
	var cargar_escena: bool = true
	var semilla: int = 0
	var opciones: Dictionary = {}
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("semilla="): semilla = int(argumento.substr(8))
		if argumento == "buscar": opciones["buscar"] = true
		if argumento == "sin_cargar": cargar_escena = false
	var inf: Dictionary = {}
	if semilla > 0:
		# Una semilla de prueba: se coloca y se exporta, pero el lote no cambia.
		Catalogo.recargar()
		var lote: Dictionary = Lotes.leer_lote(LOTE)
		var entrada: Dictionary = (lote["niveles"] as Array)[0]
		(entrada["parametros"] as Dictionary)["semilla"] = semilla
		inf = Lotes.construir(entrada, lote, {"recolocar": true})
		if String(inf["estado"]) != "error":
			var w: Dictionary = Lotes.escribir_nivel(inf)
			_ok("se exportan mapa y escena de ruinas", bool(w["ok"]), str(w))
	else:
		var r: Dictionary = Lotes.exportar_lote(LOTE, opciones)
		_ok("se exportan mapa y escena de ruinas", bool(r["ok"]), str(r["errores"]))
		inf = (r["niveles"] as Array)[0] if not (r["niveles"] as Array).is_empty() else {}
	_ok("el generador coloca las nueve salas", not inf.is_empty() and String(inf["estado"]) != "error", String(inf.get("error", "")))
	if inf.is_empty() or (inf["mapa"] as Dictionary).is_empty(): return
	print("ESTADO: ", inf["estado"], " ", str(inf["resumen"]))
	print("SEMILLA ELEGIDA: ", inf["mapa"]["parametros"]["semilla"])
	for sid in inf["mapa"]["puzles"]: print("SALA ", sid, ": ", inf["mapa"]["puzles"][sid])
	if cargar_escena:
		var ruta: String = Exportador.ruta_escena(NOMBRE_GLIFOS)
		await cargar(ruta, false)
		var pz: Puzle3D = maqueta.get_node("Puzles")
		_ok("las piezas y reglas se montan sin avisos", pz.avisos.is_empty(), str(pz.avisos))


## Los espacios de una plantilla significan «no tocar» (ver `Lotes.adaptar_huecos`). Se queda aquí porque captura_ruinas_glifos.gd y prueba_ruinas_glifos.gd la usan.
static func adaptar_huecos(m: Dictionary) -> void:
	Lotes.adaptar_huecos(m)

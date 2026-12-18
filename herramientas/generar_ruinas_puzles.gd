extends SceneTree
## 16/12/2026 · Mazmorra de ruinas con los puzles de hoy (PtRuinasPuzles, lote ruinas_puzles): agua con surco y T, brasero sin línea, placa
## de peso con cuerda y los cinco de la pieza lógica, una sala cada uno. Mismo montaje que generar_logica_demo.gd.
## Sin --exportar, comprueba el montaje sin escribir niveles.
##   godot --headless --path . --script res://herramientas/generar_ruinas_puzles.gd [-- --exportar]
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const PLANTILLAS: Array = ["rv_pila_dos_rejas", "cb_fuego_y_agua", "rv_peso_largo", "pe_cubo_al_vacio", "lg_o", "lg_no", "lg_memoria", "lg_reloj", "lg_orden"]


func _initialize() -> void:
	var exportar: bool = OS.get_cmdline_user_args().has("--exportar")
	var resultado: Dictionary = Lotes.exportar_lote("ruinas_puzles", {"escribir": exportar})
	if exportar and resultado["ok"]:
		var error: String = _rotular()
		if error != "":
			resultado["errores"].append(error)
			resultado["ok"] = false
	for nivel in resultado["niveles"]: print(nivel["nombre"], ": ", nivel["estado"], " ", nivel["error"])
	for error in resultado["errores"]: print("FALLO: ", error)
	print("ARCHIVOS ESCRITOS: ", (resultado["escritos"] as Array).size())
	print("TOTAL DE FALLOS: ", (resultado["errores"] as Array).size())
	quit(0 if resultado["ok"] else 1)


## Rótulos de Alt + número: el origen de cada sala sale de la primera pieza exportada (`; pieza cats<N>_<id> <tipo> x y`) y de su
## posición en la plantilla.
func _rotular() -> String:
	var ruta: String = "res://mundo/datos_nivel/mapas/PtRuinasPuzles.txt"
	var texto: String = FileAccess.get_file_as_string(ruta)
	var total: int = 0
	for i in range(PLANTILLAS.size()):
		var plantilla: String = FileAccess.get_file_as_string("res://herramientas/generador_mapas/catalogo/%s.txt" % PLANTILLAS[i])
		var titulo: String = PLANTILLAS[i]
		var ancho: int = 3
		var alto: int = 3
		var m_t: RegExMatch = RegEx.create_from_string("(?m)^; titulo (.+)$").search(plantilla)
		if m_t != null: titulo = m_t.get_string(1).strip_edges()
		var origen := Vector2i.ZERO
		var encontrado: bool = false
		for m in RegEx.create_from_string("(?m)^; pieza (\\w+) \\w+ (\\d+) (\\d+)").search_all(plantilla):
			var patron := RegEx.create_from_string("(?m)^; pieza cats%d_%s \\w+ (\\d+) (\\d+)" % [i + 1, m.get_string(1)])
			var e: RegExMatch = patron.search(texto)
			if e == null: continue
			origen = Vector2i(e.get_string(1).to_int() - m.get_string(2).to_int(), e.get_string(2).to_int() - m.get_string(3).to_int())
			encontrado = true
			break
		if not encontrado: return "No se encuentra el anclaje exportado de " + PLANTILLAS[i]
		var fin := origen + Vector2i(ancho - 1, alto - 1)
		var rotulo: String = titulo.replace(" ", "_").replace(",", "")
		texto += "; zona %d,%d..%d,%d mazmorra_techada mezcla=0.5 nombre=pt_%s rotulo=%d._%s\n" % [origen.x, origen.y, fin.x, fin.y, PLANTILLAS[i], i + 1, rotulo]
		total += 1
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null: return "No se puede escribir " + ruta
	archivo.store_string(texto)
	print("SALAS ROTULADAS PARA ALT + NUMERO: ", total)
	return ""

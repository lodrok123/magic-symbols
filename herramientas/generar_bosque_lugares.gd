extends SceneTree
## 12/12/2026 · BOSQUE DE PRUEBA DE LOS LUGARES ÚNICOS: BosqueLugares01. Es el plano de BosqueProto02 (mismos parámetros y semilla) con los nueve lugares únicos del
## bosque puestos a mano en sus claros (`; puzles sala>lugar_…`) en vez de sus puzles. Sirve para comprobar que el generador los estampa en un bosque y para jugarlos
## seguidos (escenas/PruebaBosqueLugares01.tscn). No es un nivel de la ruta.
##   godot --headless --path . --script res://herramientas/generar_bosque_lugares.gd
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")

const ORIGEN: String = "BosqueProto02"
const NOMBRE: String = "BosqueLugares01"
## sala → lugar. 12/12 (tarde): la boca de los túneles va en el claro de inicio (0) y el portón de leño en el de la segunda salida (1): son la llegada y la salida
## del bosque, y dicen ellos dónde se llega y dónde está la salida (`; llegada` y `; salida_en` de su plantilla; `_lugar_con_papel` en el generador).
const LUGARES: Dictionary = {0: "lugar_boca_tuneles", 2: "lugar_raiz_sangra", 3: "lugar_laxe_laberinto", 4: "lugar_foxo_lobo", 6: "lugar_cortin", 8: "lugar_muino_ribera",
	9: "lugar_apostadero_biosbardo", 10: "lugar_fuente_peto", 1: "lugar_porton_leno"}


func _initialize() -> void:
	var p: Dictionary = Exportador.parametros_de(FileAccess.get_file_as_string(Exportador.ruta_mapa(ORIGEN)))
	p["nombre"] = NOMBRE
	p["titulo_nivel"] = "Bosque de los lugares (prueba)"
	p["sala_jefe"] = ""
	p["campamentos"] = 0
	var trozos: PackedStringArray = []
	for s in LUGARES:
		trozos.append("%d>%s" % [int(s), String(LUGARES[s])])
	var m: Dictionary = Exportador.generar_desde_texto("; generador %s\n; puzles %s\n" % [JSON.stringify(p), " ".join(trozos)])
	var puestos: Dictionary = m.get("puzles", {})
	var fallos: int = 0
	for s in LUGARES:
		var ok: bool = String(puestos.get(s, puestos.get(str(s), ""))) == String(LUGARES[s])
		print("%s sala %d: %s" % ["OK   " if ok else "FALLO", int(s), String(LUGARES[s])])
		fallos += 0 if ok else 1
	for a in m.get("avisos", []):
		print("aviso: ", String(a).left(260))
	for h in m.get("huerfanos", []):
		print("huérfano: ", str(h).left(260))
	if fallos == 0:
		var r: Dictionary = Exportador.exportar(m, true)
		print("exportado: ", str(r).left(400))
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)

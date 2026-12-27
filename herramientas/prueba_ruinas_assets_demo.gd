extends SceneTree
## Contrato de preparación para el generador. No simula una solución ni certifica dificultad.
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
var comprobaciones: int = 0
var fallos: int = 0


func _ok(nombre: String, condicion: bool, detalle: String = "") -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		print("FALLO: ", nombre, " ", detalle)


func _initialize() -> void:
	call_deferred("_probar")


func _probar() -> void:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://herramientas/generador_mapas/propuestas/ruinas_assets_demo_2026-12-06.json"))
	_ok("10 propuestas", datos["salas"].size() == 10)
	_ok("nueve modelos reales", datos["assets"].size() == 9)
	for a in datos["assets"]:
		_ok(String(a["nombre"]) + " GLB cargable", load("res://" + String(a["ruta"])) is PackedScene)
	var glifos: Array = Lanzador3D.glifos_del_kit("demo")
	# 27/12/2026: «línea» son dos glifos, Haz y Muro (Pablo, 10/12; DECISIONES_VIGENTES).
	_ok("glifos efectivos", glifos == ["flecha", "haz", "muro", "raido", "suelo"], str(glifos))
	var runas: Array = ["fuego", "agua", "tierra"] + glifos
	Catalogo.recargar()
	var ids: Dictionary = {}
	var compactas: int = 0
	for s in datos["salas"]:
		var id: String = s["id"]
		_ok(id + " único", not ids.has(id))
		ids[id] = true
		var texto: String = FileAccess.get_file_as_string("res://" + String(s["ruta"]))
		var e: Dictionary = Catalogo.analizar_texto(texto)
		_ok(id + " catálogo válido", (e["errores"] as PackedStringArray).is_empty(), str(e["errores"]))
		_ok(id + " no entra al azar", not Catalogo.vale_en_estilo(e, "ruinas"))
		_ok(id + " pendiente", String(e["validacion"]) == "pendiente")
		_ok(id + " kit demo suficiente", Catalogo.se_puede(e, runas), String(s["necesita"]))
		_ok(id + " sin glifos de otro kit", not String(s["necesita"]).contains("rebote") and not String(s["necesita"]).contains("buscar") and not String(s["necesita"]).contains("barrera") and not String(s["necesita"]).contains("altura"))
		if s["compacta"]:
			compactas += 1
			_ok(id + " no excede 3 x 3", int(s["ancho"]) <= 3 and int(s["alto"]) <= 3)
		var mapa: Dictionary = Generador.new().mapa_de_plantilla(id, {"kit":"demo", "estilo":"ruinas", "espejo":false})
		_ok(id + " estampado nativo", String(mapa["plantilla"]["error"]) == "" and (mapa["errores"] as PackedStringArray).is_empty(), str(mapa["errores"]))
		Lotes.adaptar_huecos(mapa)
		var parsed: Dictionary = Puzle3D.parsear(Exportador.texto_mapa(mapa))
		_ok(id + " reglas exportadas resolubles", (parsed["avisos"] as Array).is_empty(), str(parsed["avisos"]))
		print("PLANTILLA ", id, ": ", s["ancho"], "x", s["alto"], " · ", s["familia"])
	_ok("6 compactas", compactas == 6)
	var lote: Dictionary = Lotes.leer_lote("ruinas_assets_demo")
	_ok("dos grupos de revisión", lote["niveles"].size() == 2)
	for nivel in lote["niveles"]:
		var info: Dictionary = Lotes.construir(nivel, lote, {"escribir":false})
		_ok(String(nivel["nombre"]) + " receta construible", String(info["estado"]) != "error" and not (info["mapa"] as Dictionary).is_empty(), String(info["error"]))
		if not (info["mapa"] as Dictionary).is_empty():
			var mapa: Dictionary = info["mapa"]
			var pz: Dictionary = Puzle3D.parsear(Exportador.texto_mapa(mapa))
			_ok(String(nivel["nombre"]) + " reglas del recorrido", (pz["avisos"] as Array).is_empty(), str(pz["avisos"]))
	print("COMPROBACIONES: ", comprobaciones)
	print("TOTAL DE FALLOS: ", fallos)
	quit(0 if fallos == 0 else 1)

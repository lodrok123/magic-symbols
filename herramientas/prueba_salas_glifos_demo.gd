extends SceneTree
## Comprueba intención declarada frente al kit real y 48 estampados nativos.
## No derrota enemigos por código ni presenta la validación espacial como balance.
## Ejecutar tras generar_salas_glifos_demo.gd -- --exportar.
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
var fallos: int = 0
var comprobaciones: int = 0


func _initialize() -> void:
	call_deferred("_probar")


func _ok(nombre: String, condicion: bool, detalle: String = "") -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		print("FALLO: ", nombre, " ", detalle)


func _probar() -> void:
	# Oráculo explícito: no derivar la expectativa con la función que estamos probando.
	var ruta_base: String = "; pieza fila compana 3 3 animas=3 camino=3,3+9,3+9,4+3,4"
	var ruta_espejo: String = "; pieza fila compana 9 3 animas=3 camino=9,3+3,3+3,4+9,4"
	_ok("la ruta de la Compaña conserva el orden", Catalogo.reflejar_linea(ruta_base, 13) == ruta_espejo)
	_ok("doble espejo restaura la ruta", Catalogo.reflejar_linea(ruta_espejo, 13) == ruta_base)
	_ok("el mouro conserva el id de su tumba", Catalogo.reflejar_linea("; pieza espectro mouro 4 3 mamoa=tumba quieto=si", 13) == "; pieza espectro mouro 8 3 mamoa=tumba quieto=si")
	_ok("la mámoa se refleja con su estado", Catalogo.reflejar_linea("; pieza tumba mamoa 4 2 tapada=si", 13) == "; pieza tumba mamoa 8 2 tapada=si")
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://herramientas/generador_mapas/salas_glifos_demo.json"))
	var salas: Array = datos["salas"]
	_ok("24 salas distintas", salas.size() == 24)
	var ids: Dictionary = {}
	for s in salas:
		var id: String = String(s["id"])
		_ok(id + " no repetida", not ids.has(id))
		ids[id] = true
		var texto: String = FileAccess.get_file_as_string("res://" + String(s["ruta_catalogo"]))
		var e: Dictionary = Catalogo.analizar_texto(texto)
		_ok(id + " formato nativo", (e["errores"] as PackedStringArray).is_empty(), str(e["errores"]))
		_ok(id + " pendiente y combate", String(e["validacion"]) == "pendiente" and Catalogo.es_combate(e))
		_ok(id + " ventaja de escenario", not Catalogo.ventajas_de_plantilla(texto).is_empty())
		var apoyo: Dictionary = s["apoyos"]
		_ok(id + " dos apoyos opcionales", bool(apoyo["opcional"]) and (apoyo["piezas"] as Array).size() == 2)
		_ok(id + " uso y coste explicados", String(apoyo["uso"]) != "" and String(apoyo["coste"]) != "")
		_ok(id + " apoyo no enlazado al premio", not texto.contains("; puzle ") and texto.contains("; resuelto vg.todos_derrotados"))
		var kit: String = String(s["kit"])
		var ruta_escena: String = "res://escenas/PruebaPtGlifos" + id.substr(2) + ".tscn"
		var empaquetada: PackedScene = load(ruta_escena) as PackedScene
		_ok(id + " escena exportada cargable", empaquetada != null, ruta_escena)
		if empaquetada != null:
			var escena: Node = empaquetada.instantiate()
			_ok(id + " kit y nodos de prueba", String(escena.get("kit")) == kit and escena.has_node("Puzles") and escena.has_node("AtajosPlaytest"))
			escena.free()
		var runas: Array = (Lanzador3D.PROGRESIONES[kit]["sellos"] as Array) + Lanzador3D.glifos_del_kit(kit)
		_ok(id + " resoluble con su kit", Catalogo.se_puede(e, runas), str(runas))
		var recetas: String = String(s["receta"])
		for prohibido in ["barrera", "altura", "levitacion", "hielo", "viento", "rayo", "permanencia", "perforar", "retorno", "repeticion", "posicion"]:
			_ok(id + " receta sin " + prohibido, not recetas.contains(prohibido))
		var objetivos: Dictionary = {"línea horizontal": ["linea"], "línea vertical": ["linea"], "pulso": ["raido"], "suelo": ["suelo"], "rebote": ["rebote"], "buscar": ["buscar"], "rebote y buscar": ["rebote", "buscar"]}
		for g in objetivos[String(s["objetivo"])]:
			_ok(id + " glifo objetivo disponible", runas.has(g), String(g))
		_ok(id + " reflejo admitido", Catalogo.se_puede_reflejar(e), str(Catalogo.espejo_motivos(e)))
		for espejo in [false, true]:
			var m: Dictionary = Generador.new().mapa_de_plantilla(id, {"kit": kit, "espejo": espejo})
			_ok(id + " estampado " + str(espejo), String(m["plantilla"]["error"]) == "" and (m["errores"] as PackedStringArray).is_empty(), str(m["errores"]))
			_ok(id + " reflejo aplicado", bool(m["plantilla"]["espejo"]) == espejo)
			_ok(id + " sin huérfanos", (m.get("huerfanos", []) as Array).is_empty(), str(m.get("huerfanos", [])))
			# Ida y vuelta real por el formato exportado, con las piezas prefijadas.
			var txt: String = Exportador.texto_mapa(m)
			var parseado: Dictionary = Puzle3D.parsear(txt)
			_ok(id + " piezas exportadas válidas", (parseado["avisos"] as Array).is_empty(), str(parseado["avisos"]))
		print("SALA ", id, ": base y reflejo comprobados")
	print("COMPROBACIONES: ", comprobaciones)
	print("TOTAL DE FALLOS: ", fallos)
	quit(0 if fallos == 0 else 1)

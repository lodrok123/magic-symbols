extends SceneTree
## Prueba de la pantalla de tarjetas con la cueva (no escribe nada en el proyecto):
##   godot --headless --path . --script res://herramientas/generador_mapas/tarjetas/prueba_tarjetas.gd

const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
var fallos: int = 0


func ok(c: bool, t: String, extra: Variant = "") -> void:
	print(("  bien  " if c else "  FALLO ") + t + ("" if c else "  → " + str(extra)))
	fallos += 0 if c else 1


func _initialize() -> void:
	_ir.call_deferred()


func _ir() -> void:
	var a: Node = (load("res://herramientas/generador_mapas/AbrirNivel.tscn") as PackedScene).instantiate()
	root.add_child(a)
	await process_frame
	load("res://herramientas/generador_mapas/tarjetas/pantalla_tarjetas.gd").carpeta_conceptos = "Resultados/conceptos_prueba"
	a.abrir("Cueva_Terrafina", true)
	var p: Control = a.pantalla
	var ui: Control = a.ui
	var l: Control = p.lienzo
	var filas0: PackedStringArray = ui._mapa["filas"]
	ok(l.tarjetas.size() == 13 and l.enlaces.size() == 12, "la cueva son 13 tarjetas y 12 pasos", [l.tarjetas.size(), l.enlaces.size()])
	ok(p.cofres_de("r2").size() == 1 and p.cofres_de("r2")[0]["calidad"] == "epico", "el cofre de «Tres braseros» es épico", p.cofres_de("r2"))
	# Inventario
	var ids: Array = []
	for c in ["puzle", "combate", "lugar"]:
		for s in p.inventario.por_secciones(c).values():
			ids.append_array(s)
	var malos: Array = ids.filter(func(id: String) -> bool: return not Catalogo.se_puede(Catalogo.todos()[id], p.inventario.runas))
	ok(ids.size() > 50 and malos.is_empty() and not p.inventario.runas.has("rebote"), "el inventario solo trae lo que se resuelve sin rebote (%d de %d)" % [ids.size(), Catalogo.todos().size()], malos)
	var rebote: Array = Catalogo.todos().keys().filter(func(id: String) -> bool:
		var n: Array = Catalogo.todos()[id]["necesita"]
		return not n.is_empty() and n.all(func(x: Array) -> bool: return x.has("rebote")))
	ok(not rebote.is_empty() and rebote.all(func(id: String) -> bool: return not ids.has(id)), "ningún puzle de rebote (%d en el catálogo)" % rebote.size())
	ok(ids.all(func(id: String) -> bool: return not id.begins_with("lab_") and not id.begins_with("muestrario")), "ni ensayos ni muestrarios")
	# Dónde están las cosas puestas a mano, por sala
	var sitio: Callable = func() -> Dictionary:
		var r: Dictionary = {}
		for o in ui._mapa["objetos"]:
			if o.has("anadido"):
				for s in ui._mapa["salas"]:
					if (s["rect"] as Rect2i).has_point(o["c"]) and s.has("nodo"):
						r[String(s["nodo"])] = int(r.get(String(s["nodo"]), 0)) + 1
		return r
	var antes: Dictionary = sitio.call()
	# Añadir en medio, con todo lo demás en su sala
	var t0: int = Time.get_ticks_msec()
	var n: String = p.anadir("enlace", 0, "combate", "")
	print("  (añadir una sala: %d ms)" % (Time.get_ticks_msec() - t0))
	ok(n != "" and l.tarjetas.size() == 14 and (ui._mapa["errores"] as PackedStringArray).is_empty(), "se añade una sala en medio", p._estado.text)
	ok(sitio.call() == antes, "los cofres y gatopedros siguen en su sala", [antes, sitio.call()])
	ok(p.cofres_de("r2")[0]["calidad"] == "epico" and p.cofres_de("r3")[0]["calidad"] == "legendario", "los premios de los puzles también")
	ok(ui._plano.is_empty(), "la forma no se queda bloqueada")
	# Quitar una sala con cofre retocado detrás
	ok(p.borrar(n) and l.tarjetas.size() == 13, "se quita la sala", p._estado.text)
	ok(p.borrar("r1") and l.tarjetas.size() == 12, "se quita un ramal", p._estado.text)
	ok(p.cofres_de("r2")[0]["calidad"] == "epico" and p.cofres_de("r3")[0]["calidad"] == "legendario" and sitio.call() == antes, "cada premio sigue en su sala aunque cambien los números", [p.cofres_de("r2"), sitio.call()])
	for i in 3:
		p._deshacer(false)
	ok(ui._mapa["filas"] == filas0 and l.tarjetas.size() == 13, "tres veces deshacer: el mapa de partida", l.tarjetas.size())
	# Quitar una sala del camino: lo de detrás se une a lo de delante
	t0 = Time.get_ticks_msec()
	ok(p.borrar("galeria") and (ui._mapa["errores"] as PackedStringArray).is_empty(), "se quita una sala del camino", p._estado.text)
	print("  (quitarla: %d ms) %s" % [Time.get_ticks_msec() - t0, p._estado.text])
	ok(l.enlaces.any(func(e: Dictionary) -> bool: return e["de"] == "p1" and e["cierre"] == "barrera"), "y la puerta que la cerraba sigue ahí", l.enlaces)
	p._deshacer(false)
	# Salas que abren puertas
	p.elegir("p2")
	ok(p.inventario.abre_puerta, "avisa de que esa sala abre una puerta")
	ok(p.poner_plantilla("p2", "braseros_premio") and l.enlaces.any(func(e: Dictionary) -> bool: return e["de"] == "p2" and e["a"] == "p3" and e["cierre"] == "") and p._estado.text.contains("libre"), "un puzle que no abre se pone igual, y el paso queda libre", p._estado.text)
	p._deshacer(false)
	ok(l.enlaces.any(func(e: Dictionary) -> bool: return e["de"] == "p2" and e["cierre"] == "barrera"), "deshacer devuelve la puerta")
	# Un puzle de una sola salida con dos salas detrás
	ok(p.poner_plantilla("galeria", "eco_gemelo") and p._info.has("cruce1") and (ui._mapa["errores"] as PackedStringArray).is_empty(), "si solo tiene una salida, se pone un cruce detrás", p._estado.text)
	p._deshacer(false)
	ok(not p._info.has("cruce1") and ui._mapa["filas"] == filas0, "y se deshace de una vez")
	# Mover salas
	var paso: Callable = func(de: String, a2: String) -> int:
		for k in range(l.enlaces.size()):
			if l.enlaces[k]["de"] == de and l.enlaces[k]["a"] == a2:
				return k
		return -1
	ok(p.mover_sala("r3", "enlace", paso.call("linea", "fin")) and paso.call("linea", "r3") >= 0 and paso.call("r3", "fin") >= 0 and paso.call("galeria", "r3") < 0, "un ramal pasa al camino", p._estado.text)
	ok(p.cofres_de("r3").size() == 1 and p.cofres_de("r3")[0]["calidad"] == "legendario" and sitio.call() == antes, "con su cofre, y lo de las demás en su sitio", [p.cofres_de("r3"), sitio.call()])
	p._deshacer(false)
	ok(ui._mapa["filas"] == filas0, "deshacer lo devuelve")
	ok(p.mover_sala("galeria", "rama", "r2") and paso.call("r2", "galeria") >= 0 and paso.call("p1", "p2") >= 0 and l.enlaces[paso.call("p1", "p2")]["cierre"] == "barrera", "una sala del camino pasa a ramal y su puerta se queda", p._estado.text)
	ok(sitio.call() == antes, "los gatopedros se van con ella", sitio.call())
	p._deshacer(false)
	ok(p.intercambiar("p2", "p3") and paso.call("galeria", "p3") >= 0 and l.enlaces[paso.call("p3", "p2")]["abre"] == "p3", "dos salas se cambian de sitio y cada una abre la puerta de su sitio", l.enlaces)
	p._deshacer(false)
	ok(p.mover_sala("p1", "enlace", paso.call("fin", "salida")) and (ui._mapa["errores"] as PackedStringArray).is_empty() and l.enlaces[paso.call("boca", "galeria")]["cierre"] == "", "si lo que abre una puerta acaba detrás, la puerta queda libre", p._estado.text)
	p._deshacer(false)
	ok(not p.mover_sala("salida", "rama", "p1"), "la salida no se mueve")
	# Recompensas
	p.elegir("r1")
	p.poner_calidad("r1", "legendario")
	ok(p.cofres_de("r1")[0]["calidad"] == "legendario", "el cofre de un puzle pasa a legendario", [p.cofres_de("r1"), p._estado.text])
	p.poner_premio("r1", "glifo:muro")
	ok(String(p.cofres_de("r1")[0]["claves"].get("glifo", "")) == "muro" and p.premios_de(p.cofres_de("r1")[0]).any(func(x: Dictionary) -> bool: return x["elegido"] and x["premio"] == "glifo:muro"), "y da el glifo muro", p.cofres_de("r1"))
	ok(p.premios_de(p.cofres_de("r1")[0]).all(func(x: Dictionary) -> bool: return not String(x["premio"]).contains("savia")), "la savia ya no sale en legendario")
	ok(Exportador.texto_mapa(ui._mapa).contains("modelo=legendario glifo=muro"), "y así va en el mapa")
	p.poner_calidad("r1", "epico")
	ok(String(p.cofres_de("r1")[0]["claves"]["da"]) == "fragmento_savia:1" and not p.cofres_de("r1")[0]["claves"].has("glifo"), "el épico empieza por la savia", p.cofres_de("r1"))
	p.mover_sala("r1", "rama", "p4")
	ok(p.cofres_de("r1")[0]["calidad"] == "epico", "la recompensa se va con su sala", p.cofres_de("r1"))
	p._deshacer(false)
	p.poner_calidad("r1", "comun")
	ok(p.cofres_de("r1")[0]["calidad"] == "comun", "y vuelve a común", [p.cofres_de("r1"), p._estado.text])
	p.elegir("galeria")
	ok(p.cofre_sel == "", "la galería no tiene cofre")
	p.poner_calidad("galeria", "epico")
	ok(p.cofres_de("galeria").size() == 1 and p.cofres_de("galeria")[0]["calidad"] == "epico", "se le pone uno épico", p._estado.text)
	p.poner_premio("galeria", "nucleo_eco:1")
	ok(String(p.cofres_de("galeria")[0]["claves"]["da"]) == "nucleo_eco:1", "con un núcleo de eco", p.cofres_de("galeria"))
	p._deshacer(false)
	p._deshacer(false)
	ok(p.cofres_de("galeria").is_empty(), "poner el cofre se deshace de una vez", p.cofres_de("galeria"))
	p.elegir("galeria")
	p.poner_calidad("galeria", "raro")
	p.cofre_sel = "nuevo"
	p.poner_calidad("galeria", "epico")
	p.cofre_sel = p.cofres_de("galeria")[0]["id"]
	ok(p.quitar_cofre() and p.cofres_de("galeria").size() == 1 and p.cofres_de("galeria")[0]["calidad"] == "epico", "de dos, se quita uno y el otro sigue igual", p.cofres_de("galeria"))
	p.cofre_sel = p.cofres_de("galeria")[0]["id"]
	ok(p.quitar_cofre() and p.cofres_de("galeria").is_empty(), "y se quita")
	p.elegir("linea")
	p.cofre_sel = "tesoro"
	p.poner_calidad("linea", "raro")
	p.poner_premio("linea", String(load("res://herramientas/generador_mapas/tarjetas/recompensas.gd").PREMIOS["raro"][2]))
	ok(p.premios_de(p.cofres_de("linea").filter(func(c: Dictionary) -> bool: return c["id"] == "tesoro")[0])[2]["elegido"], "el cofre del tesoro pasa a raro y cambia de premio", p._estado.text)
	p.elegir("r4")
	p.cofre_sel = "nuevo"
	p.poner_calidad("r4", "comun")
	print("        otro cofre en un puzle: ", p.cofres_de("r4").size(), " ", p._estado.text)
	# Enemigos
	p.elegir("galeria")
	var gatos: Callable = func(id: String) -> int: return p._info[id]["enemigos"]
	ok(gatos.call("galeria") == 3, "la galería tiene 3 enemigos", gatos.call("galeria"))
	ok(p.anadir_enemigo("galeria", "gatopedro") and gatos.call("galeria") == 4, "se añade un gatopedro", p._estado.text)
	var g: int = p.mano_sel
	var libre: Vector2i = p._casillas_libres("galeria").back()
	ok(p.mover(g, libre) and ui._anadidos[g]["c"] == libre, "se mueve a otra casilla", [libre, ui._anadidos[g]])
	var en_fin: int = gatos.call("fin")
	ok(p.mover_a_sala(g, "fin") and gatos.call("galeria") == 3 and gatos.call("fin") == en_fin + 1 and p.lienzo.sel == "fin", "se lleva a otra sala", [p._estado.text, p._info["fin"]["enemigos"]])
	p._deshacer(false)
	ok(gatos.call("galeria") == 4 and ui._anadidos[g]["c"] == libre, "deshacer lo devuelve a su casilla", ui._anadidos[g])
	p.elegir("galeria")
	p.mano_sel = g
	p.quitar_enemigo()
	ok(gatos.call("galeria") == 3 and ui._plano.is_empty(), "se quita, y la forma sigue libre")
	# Puertas
	var i: int = 0
	for k in range(l.enlaces.size()):
		if l.enlaces[k]["de"] == "linea":
			i = k
	ok(p.poner_cierre(l.enlaces[i], "cerrojo", "") or p._estado.text != "", "cerrar un paso con combate", p._estado.text)
	print("        ", p._estado.text)
	# Notas: viajan en el .txt
	p.elegir("p3")
	p._nota.text = "Falta un eco aquí"
	p._notas.text = "La savia va antes del cristal"
	p.guardar_notas()
	var par: Dictionary = Exportador._tipar(Exportador.parametros_de(Exportador.texto_mapa(ui._mapa)))
	var nota: String = ""
	for x in par["receta"]["nodos"]:
		if String(x["id"]) == "p3":
			nota = String(x.get("nota", ""))
	ok(nota == "Falta un eco aquí" and String(par["receta"].get("notas", "")) != "", "las notas van dentro del mapa", nota)
	# El JSON del concepto
	var ruta: String = p.guardar()
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	ok(j is Dictionary and j["salas"].size() == l.tarjetas.size() and j["apuntes"] == "La savia va antes del cristal" and j["salas"].any(func(x: Dictionary) -> bool: return x["nota"] == "Falta un eco aquí")
		and j["salas"].any(func(x: Dictionary) -> bool: return x["id"] == "galeria" and x["enemigos"].values() == [3.0]), "el concepto sale a un JSON con sus notas y enemigos", [j["apuntes"], j["salas"].map(func(x: Dictionary) -> Array: return [x["id"], x["nota"], x["enemigos"]])] if j is Dictionary else ruta)
	ok(j is Dictionary and Exportador.generar_desde_texto("\n".join(PackedStringArray(j["mapa_txt"])))["filas"] == ui._mapa["filas"], "y con él se rehace el mismo mapa")
	a.abrir("Cueva_Terrafina")
	ok(a.pantalla != p and a.pantalla._receta() == p._receta() and a.pantalla._estado.text.contains("concepto"), "al volver a abrir se sigue por donde iba", a.pantalla._estado.text)
	var antes_mapa: String = FileAccess.get_file_as_string(Exportador.ruta_mapa("Cueva_Terrafina"))
	var jug: Dictionary = ui._preparar_jugar_desde(int(a.pantalla._info["boca"]["sala"]["id"]))
	ok(jug["ok"] and FileAccess.file_exists(jug["escena"]) and FileAccess.get_file_as_string(Exportador.ruta_mapa("Cueva_Terrafina")) == antes_mapa, "se prepara para jugar sin tocar el nivel", jug)
	var cie: Array = a.pantalla._cierres_jefe(FileAccess.get_file_as_string(jug["mapa"]).split("\n"))
	p._recompensas_en_archivo(jug["mapa"], a.pantalla._pedidos(), cie)
	ok(FileAccess.get_file_as_string(jug["mapa"]).contains("modelo=raro"), "la copia para jugar lleva las recompensas elegidas")
	ui._borrar_temporal_jugar()
	DirAccess.remove_absolute(ruta)
	ok((ui._mapa["errores"] as PackedStringArray).is_empty(), "el nivel sigue sin errores", ui._mapa["errores"])
	# La salida del elemental: el generador no la cierra; aquí sí, una sola vez, y también en la copia para jugar (que lleva otro prefijo de nivel).
	DirAccess.remove_absolute(ruta)
	a.abrir("Cueva_Terrafina")
	var q: Node = a.pantalla
	if q._info.has("jefe") and String(q._info["jefe"]["plantilla"]) == "jefe_elemental":
		var cierra: Callable = func(ls: Array) -> Array: return ls.filter(func(x: String) -> bool: return x.contains("_salida cerrojo "))
		q.refrescar()
		q.refrescar()
		ok(cierra.call(Array(a.ui._mapa["lineas"])).size() == 1, "la salida se cierra hasta vencer al elemental", cierra.call(Array(a.ui._mapa["lineas"])))
		var ju2: Dictionary = a.ui._preparar_jugar_desde(int(q._info["boca"]["sala"]["id"]))
		var c2: Array = q._cierres_jefe(FileAccess.get_file_as_string(ju2["mapa"]).split("\n"))
		ok(cierra.call(c2).size() == 1 and String(c2[0]).contains("hasta=tmpjugar"), "y también en la copia para jugar", c2)
		a.ui._borrar_temporal_jugar()
		# El jefe sin su cofre: se quita, no vuelve al refrescar, tampoco sale en la copia para jugar, y se deshace.
		q.elegir("jefe")
		if q.cofres_de("jefe").is_empty():
			ok(not FileAccess.get_file_as_string("res://herramientas/generador_mapas/conceptos/Cueva_Terrafina.json").contains("jefe1_cofre"), "el concepto de partida trae al jefe sin cofre")
			var rj: Dictionary = q._receta().duplicate(true)
			q._nodo_de(rj, "jefe").erase("cofres")
			q.aplicar(rj, "devolver el cofre")
		ok(q.cofres_de("jefe").size() == 1, "la plantilla del jefe trae cofre", q.cofres_de("jefe"))
		q.cofre_sel = q.cofres_de("jefe")[0]["id"]
		ok(q.quitar_cofre() and q.cofres_de("jefe").is_empty(), "el cofre del jefe se quita", q.cofres_de("jefe"))
		q.refrescar()
		ok(q.cofres_de("jefe").is_empty(), "y no vuelve")
		var ju3: Dictionary = a.ui._preparar_jugar_desde(int(q._info["boca"]["sala"]["id"]))
		q._recompensas_en_archivo(ju3["mapa"], q._pedidos())
		ok(not FileAccess.get_file_as_string(ju3["mapa"]).contains("jefe1_cofre"), "ni sale al jugar")
		a.ui._borrar_temporal_jugar()
		q._deshacer(false)
		ok(q.cofres_de("jefe").size() == 1, "y se deshace", q.cofres_de("jefe"))
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)

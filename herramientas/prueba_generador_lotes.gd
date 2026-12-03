extends SceneTree
## PRUEBA DE LOS LOTES DE NIVELES (3/12/2026, fase 4 del generador: «una sola fuente de verdad»; herramientas/generador_mapas/lotes.gd).
##   godot --headless --path . --script res://herramientas/prueba_generador_lotes.gd
## Solo genera TEXTO en memoria (no carga escenas: las ruinas grandes pesan 8-9 GB al cargarlas) y no escribe en mapas/ ni en escenas/. Comprueba:
##   A · cada nivel de cada lote produce los .txt y .tscn que hay en disco: «puro» (el lote solo, como lo haría hoy el script) y «con su .txt» (lo que hace
##       `exportar_lote`: los retoques del .txt encima). Las diferencias que ya había entre el código y el disco se conocen por NOMBRE (DIFERENCIAS_PREVIAS):
##       se listan y, si una desaparece, es un fallo (para quitarla de la lista);
##   B · un nivel retocado en la herramienta (casilla pintada y un enemigo añadido) conserva sus retoques al regenerar su lote;
##   C · un parámetro del lote cambiado gana; si es de forma, lo pintado sale como huérfano (y no se aplica); un nivel sin la marca no se toca;
##   D · `regenerar_todos` en modo comprobar no escribe nada (huellas md5 y fechas de mapas/ y escenas/ antes y después);
##   E · la escena conserva un nodo añadido a mano (el caso real de PruebaRuinasGlifos.tscn) y no se reescribe si no es seguro.

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")

## Diferencias entre lo que produce HOY el código (el lote; antes, el script) y lo que hay en disco, encontradas al pasar las tablas a lotes (3/12). NO se
## arreglan (cambiarían niveles que ya existen): se listan. Clave: "<Nivel>:<txt|escena>:<puro|fusion>" → por qué.
const DIFERENCIAS_PREVIAS: Dictionary = {
	# Las escenas de ruinas exportadas antes del 2/12 no llevan `ruinas_interior = true` ni `camara_zona_muerta` (el exportador los pone desde el 2/12).
	"RuinasPrueba:escena:puro": "escena del 27/11, sin ruinas_interior ni camara_zona_muerta",
	"RuinasPrueba:escena:fusion": "escena del 27/11, sin ruinas_interior ni camara_zona_muerta",
	"RuinasPruebaMuestrario:escena:puro": "escena del 27/11, sin ruinas_interior ni camara_zona_muerta",
	"RuinasPruebaMuestrario:escena:fusion": "escena del 27/11, sin ruinas_interior ni camara_zona_muerta",
	"PtTabiquesRuinas:escena:puro": "escena del 28/11, sin ruinas_interior ni camara_zona_muerta",
	"PtTabiquesRuinas:escena:fusion": "escena del 28/11, sin ruinas_interior ni camara_zona_muerta",
	# BASE de generar_niveles_bosque.gd lleva desde el 30/11-1/12 recolectables, jarrones_zona, cofres_variados y fuentes_reactivas; solo BosqueGen01 se
	# volvió a exportar. Los otros cuatro, regenerados hoy, ganarían recolectables, fuentes y cofres variados (y otro reparto de contenido).
	"BosqueGen02:txt:puro": "sin los parámetros de objetos del 30/11 (recolectables…)",
	"BosqueGen02:txt:fusion": "sin los parámetros de objetos del 30/11 (recolectables…)",
	"BosqueCabana:txt:puro": "sin los parámetros de objetos del 30/11 (recolectables…)",
	"BosqueCabana:txt:fusion": "sin los parámetros de objetos del 30/11 (recolectables…)",
	"BosqueProto01:txt:puro": "sin los parámetros de objetos del 30/11 (recolectables…)",
	"BosqueProto01:txt:fusion": "sin los parámetros de objetos del 30/11 (recolectables…)",
	"BosqueProto02:txt:puro": "sin los parámetros de objetos del 30/11 (recolectables…)",
	"BosqueProto02:txt:fusion": "sin los parámetros de objetos del 30/11 (recolectables…)",
	# Niveles Pt exportados el 26/11, antes de que `parametros_defecto()` tuviera cabana, cabana_en, rotulos_claros y titulos_claros: hoy su línea
	# `; generador` los llevaría (y PtFuego2, además, `modelo=cueva` en dos braseros).
	"PtFuego:txt:puro": "`; generador` sin cabana/cabana_en/rotulos_claros/titulos_claros",
	"PtFuego:txt:fusion": "`; generador` sin cabana/cabana_en/rotulos_claros/titulos_claros",
	"PtVagonetas:txt:puro": "`; generador` sin los parámetros de serie del 26/11",
	"PtVagonetas:txt:fusion": "`; generador` sin los parámetros de serie del 26/11",
	"PtEmpujePulso:txt:puro": "`; generador` sin los parámetros de serie del 26/11",
	"PtEmpujePulso:txt:fusion": "`; generador` sin los parámetros de serie del 26/11",
	"PtFuego2:txt:puro": "`; generador` sin los parámetros de serie del 26/11; braseros sin modelo=cueva",
	"PtFuego2:txt:fusion": "`; generador` sin los parámetros de serie del 26/11; braseros sin modelo=cueva",
	"PtAgua2:txt:puro": "`; generador` sin los parámetros de serie del 26/11",
	"PtAgua2:txt:fusion": "`; generador` sin los parámetros de serie del 26/11",
	"PtTierra2:txt:puro": "`; generador` sin los parámetros de serie del 26/11",
	"PtTierra2:txt:fusion": "`; generador` sin los parámetros de serie del 26/11",
	"PtJefeCueva:txt:puro": "`; generador` sin los parámetros de serie del 26/11",
	"PtJefeCueva:txt:fusion": "`; generador` sin los parámetros de serie del 26/11",
	"PtJefeBosque:txt:puro": "`; generador` sin los parámetros de serie del 26/11",
	"PtJefeBosque:txt:fusion": "`; generador` sin los parámetros de serie del 26/11",
	"PtHielo:txt:puro": "`; generador` sin los parámetros de serie del 26/11",
	"PtHielo:txt:fusion": "`; generador` sin los parámetros de serie del 26/11",
	# GRUPOS de generar_playtest_puzles.gd pasó estos cuatro al kit «proto_bosques» el 30/11 y no se volvieron a exportar (en disco: kit «pruebas»).
	"PtNuevos1:txt:puro": "kit «pruebas» en disco, «proto_bosques» en la tabla desde el 30/11",
	"PtNuevos1:txt:fusion": "kit «pruebas» en disco, «proto_bosques» en la tabla desde el 30/11",
	"PtNuevos2:txt:puro": "kit «pruebas» en disco, «proto_bosques» en la tabla desde el 30/11",
	"PtNuevos2:txt:fusion": "kit «pruebas» en disco, «proto_bosques» en la tabla desde el 30/11",
	"PtTabiques:txt:puro": "kit «pruebas» en disco, «proto_bosques» en la tabla desde el 30/11",
	"PtTabiques:txt:fusion": "kit «pruebas» en disco, «proto_bosques» en la tabla desde el 30/11",
	"PtTabiquesRuinas:txt:puro": "kit «pruebas» en disco, «proto_bosques» en la tabla desde el 30/11",
	"PtTabiquesRuinas:txt:fusion": "kit «pruebas» en disco, «proto_bosques» en la tabla desde el 30/11",
}

var _fallos: int = 0
var _previas_vistas: Dictionary = {}


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	if bien:
		print("OK ", nombre)
	else:
		_fallos += 1
		print("FALLO ", nombre, (" · " + info) if info != "" else "")


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	_seccion_a()
	_seccion_b_c()
	_seccion_e()
	_seccion_d()
	for k in DIFERENCIAS_PREVIAS:
		if not _previas_vistas.has(k):
			_ok("la diferencia previa «%s» sigue existiendo" % k, false, "ya no difiere (o no se ha mirado): quitarla de DIFERENCIAS_PREVIAS")
	print("%d ms" % (Time.get_ticks_msec() - t0))
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## Compara y apunta: con diferencia previa conocida, se espera que difiera.
func _comparar(nivel: String, que: String, modo: String, igual: bool, detalle: String) -> void:
	var k: String = "%s:%s:%s" % [nivel, que, modo]
	if DIFERENCIAS_PREVIAS.has(k):
		_previas_vistas[k] = true
		_ok("%s: %s %s difiere del disco como ya se sabía (%s)" % [nivel, que, modo, String(DIFERENCIAS_PREVIAS[k])], not igual, "ahora es igual")
		if not igual:
			print("    · ", detalle)
	else:
		_ok("%s: %s %s = disco" % [nivel, que, modo], igual, detalle)


func _seccion_a() -> void:
	print("--- A · cada lote produce lo que hay en disco")
	var lotes: PackedStringArray = Lotes.lotes()
	_ok("hay seis lotes (%s)" % ", ".join(lotes), lotes.size() == 6)
	for nl in lotes:
		var lote: Dictionary = Lotes.leer_lote(nl)
		for entrada in lote["niveles"]:
			var nombre: String = String(entrada["nombre"])
			var est: Dictionary = Exportador.estado_destino(nombre)
			var txt: String = FileAccess.get_file_as_string(String(est["mapa"])) if String(est["mapa"]) != "" else ""
			var esc: String = FileAccess.get_file_as_string(String(est["escena"])) if String(est["escena"]) != "" else ""
			if txt == "" or esc == "":
				_ok("%s: existe en disco" % nombre, false)
				continue
			# Puro: el lote solo, sin .txt ni escena de antes (lo que haría hoy el script de antes).
			var p: Dictionary = Lotes.construir(entrada, lote, {"texto_txt": "", "texto_escena": ""})
			_ok("%s: el lote se construye" % nombre, String(p["estado"]) == "nuevo", String(p["error"]))
			if String(p["estado"]) != "nuevo":
				continue
			_comparar(nombre, "txt", "puro", Exportador._sin_fecha(String(p["texto"])) == Exportador._sin_fecha(txt), " | ".join(PackedStringArray(Lotes.resumen_cambios(txt, String(p["texto"]), p["mapa"]))))
			_comparar(nombre, "escena", "puro", Exportador._normalizada(String(p["escena"])) == Exportador._normalizada(esc), Lotes._resumen_escena(esc, String(p["escena"])))
			# Con su .txt y su escena (lo que hace `exportar_lote`): byte a byte (el .txt sin la línea de la fecha).
			var f: Dictionary = Lotes.construir(entrada, lote)
			_comparar(nombre, "txt", "fusion", String(f["estado"]) != "error" and Exportador._sin_fecha(String(f["texto"])) == Exportador._sin_fecha(txt), String(f["error"]) + " ".join(PackedStringArray(f["resumen"])))
			_comparar(nombre, "escena", "fusion", String(f["escena"]) == esc, Lotes._resumen_escena(esc, String(f["escena"])))
			if not (f["retoques"] as Array).is_empty():
				print("    · %s: capas que vienen del .txt (retocadas o distintas de lo que da el lote hoy): %s" % [nombre, ", ".join(PackedStringArray(f["retoques"]))])
			if not (f["huerfanos"] as Array).is_empty():
				print("    · %s: huérfanos %s" % [nombre, str(f["huerfanos"])])
	# exportar_lote sin escribir: los mismos informes.
	var r: Dictionary = Exportador.exportar_lote("recorrido_carcel", {"escribir": false})
	_ok("exportar_lote(recorrido_carcel, sin escribir): igual y sin escribir nada", bool(r["ok"]) and (r["niveles"] as Array).size() == 1 and String(r["niveles"][0]["estado"]) == "igual" and (r["escritos"] as Array).is_empty(), str(r["errores"]))


## Un nivel pequeño de prueba que no existe en disco (todo en memoria).
const NIVEL_TMP: String = "LoteTmpPrueba"


func _lote_tmp(par: Dictionary) -> Dictionary:
	return {"lote": "tmp", "comun": {}, "niveles": [{"nombre": NIVEL_TMP, "parametros": par}]}


## Una casilla de suelo «.» con sus 8 vecinas también «.» y sin pieza (para pintarla de agua sin romper nada).
func _casilla_libre(m: Dictionary) -> Vector2i:
	var ocupadas: Dictionary = {}
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).split(" ", false)
		if t.size() >= 5 and t[1] == "pieza" and t[3].is_valid_int():
			ocupadas[Vector2i(t[3].to_int(), t[4].to_int())] = true
	var f: PackedStringArray = m["filas"]
	for y in range(2, f.size() - 2):
		for x in range(2, f[y].length() - 2):
			var vale: bool = true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					vale = vale and f[y + dy][x + dx] == "." and not ocupadas.has(Vector2i(x + dx, y + dy))
			if vale:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _seccion_b_c() -> void:
	print("--- B · un nivel retocado conserva sus retoques al regenerar su lote (BosqueGen01, en memoria)")
	var hb: Dictionary = Lotes.buscar_nivel("BosqueGen01")
	var lote_b: Dictionary = Lotes.leer_lote(String(hb["lote"]))
	var e_b: Dictionary = hb["entrada"]
	var base: Dictionary = Lotes.construir(e_b, lote_b)
	_ok("B BosqueGen01 sale igual que en disco", String(base["estado"]) == "igual", String(base["estado"]) + " " + str(base["resumen"]))
	var mb: Dictionary = base["mapa"]
	var c: Vector2i = _casilla_libre(mb)
	_ok("B hay una casilla libre para pintar", c.x >= 0)
	# El «retoque en la herramienta»: lo mismo que el lote + una casilla pintada de agua + un goblin añadido a mano (como `exportar` desde la interfaz).
	var col: Dictionary = Lotes.colocado(e_b)
	var an: Array = (col["anadidos"] as Array).duplicate(true)
	var c2: Vector2i = _casilla_libre_lejos(mb, c)
	an.append({"que": "enemigo", "tipo": "guerrero", "c": c2})
	var mr: Dictionary = Generador.new().generar(mb["parametros"], {c: "~"}, {}, col["puzles_mano"], {}, an, col["apariciones"])
	_ok("B el mapa retocado es válido", Exportador.validar(mr).is_empty(), str(Exportador.validar(mr)))
	var retocado: String = Exportador.texto_mapa(mr)
	var esc: String = FileAccess.get_file_as_string(Exportador.ruta_escena("BosqueGen01"))
	var r: Dictionary = Lotes.construir(e_b, lote_b, {"texto_txt": retocado, "texto_escena": esc})
	_ok("B regenerar el lote no cambia el .txt retocado (estado igual)", String(r["estado"]) == "igual", String(r["estado"]) + " " + str(r["resumen"]) + String(r["error"]))
	_ok("B la casilla pintada sigue pintada", String(r["mapa"]["filas"][c.y])[c.x] == "~" and String(r["texto"]).contains("; retoques %d,%d~" % [c.x, c.y]))
	_ok("B el goblin añadido sigue (capa «anadidos» del .txt)", (r["retoques"] as Array).has("anadidos") and (r["retoques"] as Array).has("casillas") and String(r["texto"]).contains("enemigo|guerrero||%d,%d" % [c2.x, c2.y]), str(r["retoques"]))

	print("--- C · un parámetro del lote cambiado gana; lo que no encaja sale como huérfano; lo hecho a mano no se toca")
	# C1 · parámetro de contenido (no de forma): gana el del lote y los retoques siguen.
	var e_c: Dictionary = e_b.duplicate(true)
	(e_c["parametros"] as Dictionary)["enemigos"] = 0.9
	var r1: Dictionary = Lotes.construir(e_c, lote_b, {"texto_txt": retocado, "texto_escena": esc})
	var cambio: bool = false
	for pc in r1["parametros_cambiados"]:
		cambio = cambio or String(pc["clave"]) == "enemigos"
	_ok("C1 enemigos 0.5 → 0.9 en el lote: gana el lote y se dice", cambio and float(r1["mapa"]["parametros"]["enemigos"]) == 0.9, str(r1["parametros_cambiados"]))
	_ok("C1 los retoques siguen (casilla y goblin) y no hay huérfanos", String(r1["mapa"]["filas"][c.y])[c.x] == "~" and String(r1["texto"]).contains("enemigo|guerrero||") and (r1["huerfanos"] as Array).is_empty(), str(r1["huerfanos"]))
	_ok("C1 estado «cambia» con resumen", String(r1["estado"]) == "cambia" and not (r1["resumen"] as Array).is_empty(), String(r1["estado"]))
	# C2 · parámetro de FORMA en un nivel pequeño sin receta de colocación: lo pintado sale como huérfano (y no se aplica); los parámetros por sala se llevan.
	var par: Dictionary = {"algoritmo": "salas", "semilla": 3, "ancho": 40, "alto": 34, "enemigos": 1.0, "barreras": 0}
	var lt: Dictionary = _lote_tmp(par)
	var p0: Dictionary = Lotes.construir(lt["niveles"][0], lt, {"texto_txt": "", "texto_escena": ""})
	_ok("C2 el nivel de prueba se construye", String(p0["estado"]) == "nuevo", String(p0["error"]))
	var m0: Dictionary = p0["mapa"]
	var c3: Vector2i = _casilla_libre(m0)
	var mr2: Dictionary = Generador.new().generar(m0["parametros"], {c3: "~"})
	var ret2: String = Exportador.texto_mapa(mr2)
	var igual2: Dictionary = Lotes.construir(lt["niveles"][0], lt, {"texto_txt": ret2, "texto_escena": String(p0["escena"])})
	_ok("C2 sin cambios en el lote, el retoque se queda (igual)", String(igual2["estado"]) == "igual" and (igual2["retoques"] as Array).has("casillas"), String(igual2["estado"]) + str(igual2["resumen"]))
	var lt2: Dictionary = _lote_tmp({"algoritmo": "salas", "semilla": 4, "ancho": 40, "alto": 34, "enemigos": 1.0, "barreras": 0})
	var r2: Dictionary = Lotes.construir(lt2["niveles"][0], lt2, {"texto_txt": ret2, "texto_escena": ""})
	var huerf: bool = false
	for h in r2["huerfanos"]:
		huerf = huerf or (String(h["tipo"]) == "casillas" and String(h["valor"]).contains("%d,%d>~" % [c3.x, c3.y]))
	_ok("C2 semilla 3 → 4 en el lote: gana el lote (semilla 4)", int(r2["mapa"]["parametros"]["semilla"]) == 4)
	_ok("C2 la casilla pintada sale como HUÉRFANA (no se tira en silencio) y el estado es «huerfanos»", huerf and String(r2["estado"]) == "huerfanos", str(r2["huerfanos"]))
	_ok("C2 y no se aplica sobre el plano nuevo", not String(r2["texto"]).contains("; retoques "))
	# C3 · un .txt sin la marca del generador (adoptado como hecho a mano) no se toca.
	var a_mano: String = ret2.replace("GENERADO", "Adoptado")
	var r3: Dictionary = Lotes.construir(lt["niveles"][0], lt, {"texto_txt": a_mano, "texto_escena": ""})
	_ok("C3 sin la marca: estado «a_mano», sin mapa ni texto", String(r3["estado"]) == "a_mano" and (r3["mapa"] as Dictionary).is_empty() and String(r3["texto"]) == "", String(r3["estado"]))
	# C4 · con `recolocar`, la capa de puzles retocada en el .txt sale como huérfana y manda la receta (RuinasPruebaMuestrario: 2 muestrarios, rápido).
	var hm: Dictionary = Lotes.buscar_nivel("RuinasPruebaMuestrario")
	var lm: Dictionary = Lotes.leer_lote(String(hm["lote"]))
	var em: Dictionary = hm["entrada"]
	var txt_m: String = FileAccess.get_file_as_string(Exportador.ruta_mapa("RuinasPruebaMuestrario"))
	var colm: Dictionary = Lotes.colocado(em)
	var pz_cambiado: Dictionary = {}
	for k in colm["puzles_mano"]:
		pz_cambiado[k] = colm["puzles_mano"][k]
	var ks: Array = pz_cambiado.keys()
	if ks.size() == 2:
		var tmp: String = pz_cambiado[ks[0]]
		pz_cambiado[ks[0]] = pz_cambiado[ks[1]]
		pz_cambiado[ks[1]] = tmp
	var lin_vieja: String = Lotes._capas(txt_m)["puzles"]
	var lin_nueva: String = "; puzles " + " ".join(PackedStringArray(ks.map(func(k: Variant) -> String: return "%d>%s" % [int(k), String(pz_cambiado[k])])))
	var txt_m2: String = txt_m.replace(lin_vieja, lin_nueva)
	var r4: Dictionary = Lotes.construir(em, lm, {"texto_txt": txt_m2, "texto_escena": FileAccess.get_file_as_string(Exportador.ruta_escena("RuinasPruebaMuestrario"))})
	_ok("C4 los puzles retocados en el .txt mandan", (r4["retoques"] as Array).has("puzles") and String(r4["texto"]).contains(lin_nueva), str(r4["retoques"]) + " " + String(r4["error"]))
	var r5: Dictionary = Lotes.construir(em, lm, {"texto_txt": txt_m2, "texto_escena": "", "recolocar": true})
	var h5: bool = false
	for h in r5["huerfanos"]:
		h5 = h5 or (String(h["tipo"]) == "capa" and String(h["clave"]) == "puzles")
	_ok("C4 con recolocar manda la receta y los puzles del .txt salen como huérfanos", h5 and bool(r5["recolocado"]) and String(r5["texto"]).contains(lin_vieja), str(r5["huerfanos"]) + String(r5["error"]))


func _casilla_libre_lejos(m: Dictionary, lejos_de: Vector2i) -> Vector2i:
	var ocupadas: Dictionary = {}
	for o in m["objetos"]:
		ocupadas[o["c"]] = true
	var f: PackedStringArray = m["filas"]
	for y in range(f.size() - 3, 2, -1):
		for x in range(f[y].length() - 3, 2, -1):
			if f[y][x] == "." and not ocupadas.has(Vector2i(x, y)) and Vector2i(x, y).distance_to(lejos_de) > 6 and Vector2i(x, y) != (m["inicio"] as Vector2i):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _huellas() -> Dictionary:
	var res: Dictionary = {}
	for dir in [Exportador.DIR_MAPAS, Exportador.DIR_ESCENAS]:
		for f in DirAccess.get_files_at(dir):
			var ruta: String = String(dir) + String(f)
			if String(f).ends_with(".txt") or String(f).ends_with(".tscn"):
				res[ruta] = "%s %d" % [FileAccess.get_md5(ruta), FileAccess.get_modified_time(ruta)]
	return res


func _seccion_d() -> void:
	print("--- D · regenerar_todos en modo comprobar no escribe nada")
	var antes: Dictionary = _huellas()
	var t0: int = Time.get_ticks_msec()
	var r: Dictionary = Exportador.regenerar_todos({"escribir": false, "sin_informe": true})
	var despues: Dictionary = _huellas()
	var distintos: PackedStringArray = PackedStringArray()
	for k in despues:
		if String(antes.get(k, "")) != String(despues[k]):
			distintos.append(String(k).get_file())
	for k in antes:
		if not despues.has(k):
			distintos.append(String(k).get_file() + " (borrado)")
	_ok("D mapas/ y escenas/ siguen igual (%d archivos; %d ms)" % [despues.size(), Time.get_ticks_msec() - t0], distintos.is_empty(), ", ".join(distintos))
	_ok("D recorre los niveles generados (%d) y no escribe" % (r["niveles"] as Array).size(), (r["niveles"] as Array).size() >= 30 and (r["escritos"] as Array).is_empty())
	var errores: PackedStringArray = PackedStringArray()
	for inf in r["niveles"]:
		if String(inf["estado"]) == "error":
			errores.append("%s: %s" % [String(inf["nombre"]), String(inf["error"])])
	_ok("D ningún nivel da error", errores.is_empty(), "; ".join(errores))
	print("    · cuenta: ", str(r["cuenta"]))


func _seccion_e() -> void:
	print("--- E · la escena conserva lo añadido a mano")
	var hg: Dictionary = Lotes.buscar_nivel("RuinasGlifos")
	var lg: Dictionary = Lotes.leer_lote(String(hg["lote"]))
	var p: Dictionary = Lotes.construir(hg["entrada"], lg)
	var esc: String = FileAccess.get_file_as_string(Exportador.ruta_escena("RuinasGlifos"))
	# Lo que haría el botón «Exportar» de la herramienta (sin el post-paso del lote): antes perdía el nodo de control.
	var sin_post: Dictionary = Exportador.escena_final(p["mapa"], [], esc)
	_ok("E PruebaRuinasGlifos.tscn exportada desde la herramienta conserva el nodo «RuinasGlifos» y su ext_resource", bool(sin_post["seguro"]) and (sin_post["conservados"] as PackedStringArray).has("RuinasGlifos") and String(sin_post["texto"]).contains("[node name=\"RuinasGlifos\" type=\"Node3D\" parent=\".\"]") and String(sin_post["texto"]).contains("ruinas_glifos_control.gd"), str(sin_post["avisos"]))
	_ok("E … y sale byte a byte igual que la de disco", String(sin_post["texto"]) == esc)
	var solo_gen: String = Exportador.texto_escena(p["mapa"])
	_ok("E (sin conservar, la escena generada no lo tendría)", not solo_gen.contains("RuinasGlifos\" type=\"Node3D\" parent"))
	# Un nodo nuevo a mano, con un script propio y un id que choca con los del exportador: se lleva con el id cambiado.
	var a_mano: String = esc.rstrip("\n") + "\n\n[ext_resource type=\"Script\" path=\"res://escenas/atajos_playtest.gd\" id=\"1_poc\"]\n\n[node name=\"MiNodo\" type=\"Node\" parent=\"Puzles\"]\nscript = ExtResource(\"1_poc\")\nvalor = 3\n"
	var f2: Dictionary = Exportador.escena_final(p["mapa"], [], a_mano)
	_ok("E un nodo a mano bajo «Puzles» con id repetido se conserva con otro id", bool(f2["seguro"]) and String(f2["texto"]).contains("[node name=\"MiNodo\" type=\"Node\" parent=\"Puzles\"]") and String(f2["texto"]).contains("path=\"res://escenas/atajos_playtest.gd\" id=\"1_poc_m\"") and String(f2["texto"]).contains("script = ExtResource(\"1_poc_m\")\nvalor = 3"), String(f2["texto"]).substr(0, 0) + str(f2["avisos"]))
	# Lo que no se sabe conservar: no se reescribe.
	var raro: String = esc.rstrip("\n") + "\n\n[sub_resource type=\"BoxMesh\" id=\"BoxMesh_1\"]\n\n[node name=\"Caja\" type=\"MeshInstance3D\" parent=\".\"]\nmesh = SubResource(\"BoxMesh_1\")\n"
	var f3: Dictionary = Exportador.escena_final(p["mapa"], [], raro)
	_ok("E con un sub_resource a mano no es seguro: se devuelve la vieja tal cual y se avisa", not bool(f3["seguro"]) and String(f3["texto"]) == raro and not (f3["avisos"] as PackedStringArray).is_empty(), str(f3["avisos"]))
	# Copias fuera de mapas/.
	var dir_tmp: String = "res://output/prueba_lotes_tmp/"
	var cp: String = Exportador.copiar_a(dir_tmp, "PruebaX.tscn", "hola")
	var cp2: String = Exportador.copiar_a(dir_tmp, "PruebaX.tscn", "adios")
	_ok("E copiar_a guarda la copia y no pisa otra del mismo día", cp == dir_tmp + "PruebaX.tscn" and cp2 != cp and FileAccess.get_file_as_string(cp) == "hola" and FileAccess.get_file_as_string(cp2) == "adios", cp + " " + cp2)
	for f in DirAccess.get_files_at(dir_tmp):
		DirAccess.remove_absolute(dir_tmp + String(f))
	DirAccess.remove_absolute(dir_tmp)

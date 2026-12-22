extends SceneTree
## REGLA R1 · VENTAJA DE ESCENARIO (Pablo, 5/12/2026): todo combate lleva en su sala al menos un elemento que la jugadora puede usar a su favor.
##   godot --headless --path . --script res://herramientas/prueba_ventaja_escenario.gd
## Solo genera TEXTO (no carga escenas). Salida `OK …` / `FALLO …` / `AVISO …` y `FALLOS: N`.
## 1 · CATÁLOGO: cada plantilla `; tipo combate` lleva alguna ventaja de la tabla `Catalogo.VENTAJAS_DE_ESCENARIO` (lista cuáles) y `analizar_texto` no le da ningún error.
## 2 · La comprobación sabe fallar: una plantilla de combate sin ninguna da el ERROR de R1; con un barril, no; las columnas y los setos cuentan.
## 3 · GENERADOR: en un mapa nuevo (`ventaja_escenario` encendido), cada sala de relleno con enemigos lleva un barril o jarrón de la tabla del bioma, que no corta el paso
##     (pasa `Exportador.validar`); con `ventaja_escenario` en false, o apagado en la receta, no se añade ninguno.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const ESTILOS: Array[String] = ["cueva", "bosque", "pantano", "ruinas"]
const SEMILLAS: Array[int] = [11, 23, 37]

var _fallos: int = 0


func _ok(cond: bool, que: String, detalle: String = "") -> void:
	if cond:
		print("OK " + que)
	else:
		_fallos += 1
		print("FALLO " + que + ("" if detalle == "" else "  [" + detalle + "]"))


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	_catalogo()
	_la_prueba_sabe_fallar()
	_generador()
	print("%d ms" % (Time.get_ticks_msec() - t0))
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _catalogo() -> void:
	print("--- 1 · catálogo")
	Catalogo.recargar()
	var cat: Dictionary = Catalogo.todos()
	var n: int = 0
	for id in cat:
		var e: Dictionary = cat[id]
		var an: Dictionary = Catalogo.analizar_texto(Catalogo.texto_de(String(id)))
		var r1: bool = false
		for er in an["errores"]:
			r1 = r1 or String(er).contains("R1")
		if not Catalogo.es_combate(e):
			_ok(not r1, "«%s» (no es de combate) no se juzga por R1" % id)
			continue
		n += 1
		var v: Array = Catalogo.ventajas_de_plantilla(Catalogo.texto_de(String(id)))
		_ok(not v.is_empty() and not r1, "combate «%s» cumple R1: %s" % [id, ", ".join(PackedStringArray(v)) if not v.is_empty() else "NINGUNA"])
		_ok((an["errores"] as PackedStringArray).is_empty(), "combate «%s» sin errores de plantilla" % id, "; ".join(an["errores"]))
	_ok(n >= 14, "hay al menos 14 plantillas de combate (%d)" % n)


func _la_prueba_sabe_fallar() -> void:
	print("--- 2 · la comprobación falla cuando debe")
	var base: String = "; catalogo zz_r1\n; titulo ZZ\n; tipo combate\n; necesita fuego+flecha\n; resuelto vg.todos_derrotados\n#########\n##.....##\n##.W.W.##\n##.....##\n##.....##\n.........\n; pieza vg vigia 2 1 de=2,1..6,4 flag=$NIVEL.$ID.limpio\n"
	var sin: Dictionary = Catalogo.analizar_texto(base)
	_ok(String("|".join(sin["errores"])).contains("R1"), "sin ventaja → ERROR de R1", str(sin["errores"]))
	_ok(Catalogo.ventajas_de_plantilla(base + "; pieza b1 barril 5 4\n") == ["barril"], "con un barril cuenta")
	_ok(not String("|".join(Catalogo.analizar_texto(base + "; pieza b1 barril 5 4\n")["errores"])).contains("R1"), "con un barril no da el error de R1")
	var con_setos: String = base.replace("##.....##\n##.W.W.##", "##.zzz.##\n##.W.W.##")
	_ok(Catalogo.ventajas_de_plantilla(con_setos).has("seto (z)"), "los setos secos cuentan", str(Catalogo.ventajas_de_plantilla(con_setos)))
	var con_col: String = base.replace("##.....##\n##.....##\n.........", "##.##..##\n##.##..##\n.........")
	_ok(Catalogo.ventajas_de_plantilla(con_col).has("columna"), "una columna dentro de la sala cuenta", str(Catalogo.ventajas_de_plantilla(con_col)))
	# Las paredes de la entrada (los «####.####» de la emboscada) no son columnas.
	var puerta: String = base.replace("##.....##\n.........", "####.####\n.........")
	_ok(Catalogo.ventajas_de_plantilla(puerta).is_empty(), "un tabique de la puerta no cuenta como columna", str(Catalogo.ventajas_de_plantilla(puerta)))
	# 22/12: la sima cuenta en cualquier bioma (un enemigo empujado cae), dentro o pegada a la sala; una sima que la sala no toca, no.
	var con_sima: String = base.replace("##.....##\n##.W.W.##", "##_...##\n##.W.W.##")
	_ok(Catalogo.ventajas_de_plantilla(con_sima).has("sima (_)"), "una sima dentro de la sala cuenta", str(Catalogo.ventajas_de_plantilla(con_sima)))
	var pegada: String = base.replace("#########\n##.....##\n##.W", "##_____##\n##.....##\n##.W")
	_ok(Catalogo.ventajas_de_plantilla(pegada) == ["sima (_)"], "y pegada a la zona del vigía, también", str(Catalogo.ventajas_de_plantilla(pegada)))
	var lejos: String = base.replace("vg.todos_derrotados\n#########\n", "vg.todos_derrotados\n##_____##\n#########\n").replace("de=2,1..6,4", "de=2,2..6,5")
	_ok(Catalogo.ventajas_de_plantilla(lejos).is_empty(), "detrás de un muro, no", str(Catalogo.ventajas_de_plantilla(lejos)))
	# El trampa_dragon no vale en el bosque (solo en las ruinas).
	var dragon: String = base + "; bioma bosque\n; pieza d trampa_dragon 4 0 mira=s\n"
	_ok(Catalogo.ventajas_de_plantilla(dragon).is_empty(), "la trampa de dragón no es ventaja en el bosque")
	_ok(Catalogo.ventajas_de_plantilla(dragon.replace("bioma bosque", "bioma ruinas")) == ["trampa_dragon"], "…pero sí en las ruinas")


func _par(estilo: String, semilla: int, extra: Dictionary = {}) -> Dictionary:
	var par: Dictionary = Generador.parametros_defecto()
	par.merge(Generador.extras_mapa_nuevo(), true)
	par.merge({"algoritmo": "salas", "estilo": estilo, "semilla": semilla, "nombre": "ZzVentaja", "luz": estilo if Exportador.LUCES.has(estilo) else "cueva", "enemigos": 2.0}, true)
	par.merge(extra, true)
	return par


func _contar(m: Dictionary) -> Dictionary:
	var salas_enem: int = 0
	var con_ventaja: int = 0
	var anadidas: int = 0
	for s in m["salas"]:
		var rol: String = String(s["rol"])
		if rol == "puzle" or rol == "campamento" or rol == "jefe" or rol == "cabana" or int(s["enemigos"]) == 0:
			continue
		salas_enem += 1
		var r: Rect2i = s["rect"]
		var hay: bool = false
		for o in m["objetos"]:
			if not r.has_point(o["c"]) or not ["barril", "jarron", "brasero"].has(String(o["tipo"])):
				continue
			hay = true                         # (una sala que ya trae un brasero no recibe otra: ya tiene ventaja)
			if String(o["id"]).begins_with("ventaja_"):
				anadidas += 1
		if hay:
			con_ventaja += 1
		else:
			print("    · sala %d sin ventaja: rol «%s», %d enemigos, %dx%d, dist %d" % [int(s["id"]), rol, int(s["enemigos"]), r.size.x, r.size.y, int(s.get("dist", -1))])
	return {"salas": salas_enem, "con": con_ventaja, "anadidas": anadidas}


func _generador() -> void:
	print("--- 3 · generador")
	for estilo in ESTILOS:
		var salas: int = 0
		var con: int = 0
		var apagadas: int = 0
		var invalidos: int = 0
		for sem in SEMILLAS:
			var m: Dictionary = Generador.new().generar(_par(estilo, sem).duplicate(true), {}, {}, {}, {}, [])
			var c: Dictionary = _contar(m)
			salas += int(c["salas"])
			con += int(c["con"])
			var m0: Dictionary = Generador.new().generar(_par(estilo, sem, {"ventaja_escenario": false}).duplicate(true), {}, {}, {}, {}, [])
			apagadas += int(_contar(m0)["anadidas"])
			var val: Array = Exportador.validar(m)
			for v in val:
				if String(v).begins_with("ERROR") or String(v).contains("no se monta"):
					invalidos += 1
					print("  validar: ", v)
		_ok(salas > 0, "%s: hay salas de relleno con enemigos (%d)" % [estilo, salas])
		_ok(con == salas, "%s: todas las salas con enemigos llevan ventaja (%d de %d)" % [estilo, con, salas])
		_ok(apagadas == 0, "%s: con `ventaja_escenario` en false no se añade ninguna" % estilo, str(apagadas))
		_ok(invalidos == 0, "%s: el mapa con ventajas sigue validando" % estilo)
	# El mismo mapa con y sin ventaja: lo demás (enemigos y su sitio) no cambia.
	var a: Dictionary = Generador.new().generar(_par("bosque", 11).duplicate(true), {}, {}, {}, {}, [])
	var b: Dictionary = Generador.new().generar(_par("bosque", 11, {"ventaja_escenario": false}).duplicate(true), {}, {}, {}, {}, [])
	var ea: int = 0
	var eb: int = 0
	for o in a["objetos"]:
		ea += 1 if Generador.TIPOS_ENEMIGO.has(String(o["tipo"])) else 0
	for o in b["objetos"]:
		eb += 1 if Generador.TIPOS_ENEMIGO.has(String(o["tipo"])) else 0
	_ok(ea == eb, "con y sin ventaja salen los mismos enemigos (%d y %d)" % [ea, eb])
	# Receta: la clave de la raíz manda.
	var rec: Dictionary = {"nodos": [{"id": "inicio", "tipo": "inicio"}, {"id": "a", "tipo": "libre"}, {"id": "pelea", "tipo": "combate"}, {"id": "b", "tipo": "libre", "tam": [8, 7]}],
		"uniones": [{"de": "inicio", "a": "a"}, {"de": "a", "a": "pelea"}, {"de": "pelea", "a": "b"}]}
	var con_rec: Dictionary = _par("bosque", 11, {"algoritmo": "recorrido", "receta": rec.duplicate(true), "ancho": 0, "alto": 0, "tamano_auto": true})
	var m1: Dictionary = Generador.new().generar(con_rec.duplicate(true), {}, {}, {}, {}, [])
	var rec_off: Dictionary = rec.duplicate(true)
	rec_off["ventaja_escenario"] = false
	var m2: Dictionary = Generador.new().generar(_par("bosque", 11, {"algoritmo": "recorrido", "receta": rec_off, "ancho": 0, "alto": 0, "tamano_auto": true}), {}, {}, {}, {}, [])
	var c1: Dictionary = _contar(m1)
	_ok(int(c1["salas"]) > 0 and int(c1["con"]) == int(c1["salas"]), "receta (recorrido): la sala de combate de relleno lleva ventaja (%d de %d)" % [c1["con"], c1["salas"]])
	_ok(int(_contar(m2)["anadidas"]) == 0, "receta con `\"ventaja_escenario\": false`: ninguna")

extends SceneTree
## LOOT POR BIOMA CONECTADO AL JUEGO (10/12/2026; nucleo/datos/loot_biomas_prototipo.tsv).
##   1 · `BD` carga las 12 tablas `loot_<bioma>_enemigos_<especie>` y `loot_<bioma>_suelo` (solo filas de economía: ninguna `recogible_vida` ni `recogible_tinta`) y `Botin.validar` no da errores
##   2 · `Botin.tabla_enemigo(especie, bioma)`: la del bioma si existe y, si no, la de siempre
##   3 · el suelo: las tablas de piezas de bosque y ruinas salen del TSV (cada objeto con planta, su pieza; los demás, a la pieza `rebusca`) y conservan sus pesos
##   4 · con muchas tiradas, los objetos finales (pieza → su objeto; rebusca → su tirada) se parecen a los pesos del TSV
##   5 · la rebusca solo da objetos de `restos_suelo`; es un Recolectable3D que tira al montarse y al rebrotar, no se transforma y mete lo tirado en la mochila
##   6 · cueva y pantano no cambian; `tabla`, `tipos` y `tipo_al_azar` mantienen su firma
##   7 · un enemigo que muere en una zona de ruinas / bosque tira la tabla de su bioma (y el elemental, la de siempre)
##   godot --headless --path . --script res://herramientas/prueba_loot_biomas.gd

const RecAzar = preload("res://mundo/recolectables_azar.gd")
const BIOMAS_TABLAS: Array = [
	"loot_bosque_enemigos_goblin", "loot_bosque_enemigos_limo", "loot_bosque_enemigos_chaman", "loot_bosque_enemigos_loberno", "loot_bosque_enemigos_canouro",
	"loot_ruinas_enemigos_goblin", "loot_ruinas_enemigos_limo", "loot_ruinas_enemigos_chaman", "loot_ruinas_enemigos_golem", "loot_ruinas_enemigos_mouro",
	"loot_bosque_suelo", "loot_ruinas_suelo"]
const TIRADAS: int = 30000

var _fallos: int = 0


func _initialize() -> void:
	_probar()
	print("FALLOS: %d" % _fallos)
	quit(0 if _fallos == 0 else 1)


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	if not bien:
		_fallos += 1
	print(("OK    " if bien else "FALLO ") + nombre + ("  " + info if info != "" else ""))


func _probar() -> void:
	BD.recargar()
	RecAzar.limpiar_cache()
	_ok("0 la BD carga sin errores", BD.errores().is_empty(), str(BD.errores()))
	_tablas_y_validar()
	_tabla_enemigo()
	_tablas_de_piezas()
	_distribucion()
	_rebusca()
	_sin_cambios()
	_combate()
	_parser()


# --- 1 ---------------------------------------------------------------------------------------------------------------------

func _tablas_y_validar() -> void:
	var faltan: Array = []
	var con_vida_tinta: Array = []
	var errores: Array = []
	for t in BIOMAS_TABLAS:
		var filas: Array = BD.tabla(t)
		if filas.is_empty():
			faltan.append(t)
		for f in filas:
			var o: String = String((f as Dictionary)["objeto"])
			if o == "recogible_vida" or o == "recogible_tinta":
				con_vida_tinta.append("%s:%s" % [t, o])
		var v: Dictionary = Botin.validar(t)
		for e in (v["errores"] as Array):
			errores.append("%s: %s" % [t, e])
	_ok("1 BD tiene las 12 tablas de bioma", faltan.is_empty(), str(faltan))
	_ok("1 ninguna lleva filas recogible_vida ni recogible_tinta (las suelta Combate3D._soltar_recogibles)", con_vida_tinta.is_empty(), str(con_vida_tinta))
	_ok("1 Botin.validar da 0 errores en las 12", errores.is_empty(), str(errores))
	var tira_bien: bool = true
	for t in BIOMAS_TABLAS:
		for r in Botin.tirar(t):
			if not Objetos.existe(String((r as Dictionary)["que"])):
				tira_bien = false
				print("      objeto desconocido en %s: %s" % [t, str(r)])
	_ok("1 y todo lo que sueltan es un objeto del juego", tira_bien)


# --- 2 ---------------------------------------------------------------------------------------------------------------------

func _tabla_enemigo() -> void:
	_ok("2 goblin + ruinas = loot_ruinas_enemigos_goblin", Botin.tabla_enemigo("goblin", "ruinas") == "loot_ruinas_enemigos_goblin")
	_ok("2 goblin + bosque = loot_bosque_enemigos_goblin", Botin.tabla_enemigo("goblin", "bosque") == "loot_bosque_enemigos_goblin")
	_ok("2 golem + bosque = golem (no hay tabla de gólem en el bosque)", Botin.tabla_enemigo("golem", "bosque") == "golem")
	_ok("2 elemental + ruinas = elemental", Botin.tabla_enemigo("elemental", "ruinas") == "elemental")
	_ok("2 goblin + cueva = goblin", Botin.tabla_enemigo("goblin", "cueva") == "goblin")
	_ok("2 loberno + ruinas = loberno (el loberno solo vive en el bosque)", Botin.tabla_enemigo("loberno", "ruinas") == "loberno")


# --- 3 ---------------------------------------------------------------------------------------------------------------------

func _pesos_tabla(bioma: String) -> Dictionary:
	var r: Dictionary = {}
	for f in RecAzar.tabla(bioma):
		r[String((f as Array)[0])] = int((f as Array)[1])
	return r


func _tablas_de_piezas() -> void:
	for bioma in ["bosque", "ruinas"]:
		var filas: Array = BD.tabla("loot_%s_suelo" % bioma)
		var por_pieza: Dictionary = {}
		var restos_peso: int = 0
		var mal_pieza: Array = []
		for f in filas:
			var o: String = String((f as Dictionary)["objeto"])
			var p: int = roundi(float((f as Dictionary)["peso"]))
			var pieza: String = RecAzar.pieza_de_objeto(o)
			if pieza == "":
				restos_peso += p
			else:
				por_pieza[pieza] = int(por_pieza.get(pieza, 0)) + p
				if String((Objetos.PLANTAS[pieza] as Dictionary)["base"]) != o or ["alga", "seta_resonante"].has(pieza):
					mal_pieza.append(o)
		if restos_peso > 0:
			por_pieza[RecAzar.REBUSCA] = restos_peso
		var t: Dictionary = _pesos_tabla(bioma)
		_ok("3 %s: la tabla de piezas tiene los pesos del TSV" % bioma, t == por_pieza and mal_pieza.is_empty(), "%s  <>  %s" % [str(t), str(por_pieza)])
		var total_tsv: int = 0
		var total_t: int = 0
		for f in filas:
			total_tsv += roundi(float((f as Dictionary)["peso"]))
		for k in t:
			total_t += int(t[k])
		_ok("3 %s: el peso total (%d) es el del TSV (%d)" % [bioma, total_t, total_tsv], total_t == total_tsv)
		var tipos: Array = RecAzar.tipos(bioma)
		for p in tipos:
			if p != RecAzar.REBUSCA and not Puzle3D.CLAVES.has(String(p)):
				_ok("3 %s: la pieza «%s» no es una pieza de mapa" % [bioma, p], false)
	var bosque: Dictionary = _pesos_tabla("bosque")
	var rest_b: Array = RecAzar.restos_suelo("bosque")
	_ok("3 bosque: la rebusca solo lleva la pluma (peso 2)", rest_b.size() == 1 and String((rest_b[0] as Dictionary)["objeto"]) == "pluma" and int(bosque.get(RecAzar.REBUSCA, 0)) == 2, str(rest_b))
	_ok("3 bosque: la raíz hinchada ya no está en el suelo; la raíz sí (peso 4) y el bejín (5)", not bosque.has("raiz_hinchada") and int(bosque.get("raiz", 0)) == 4 and int(bosque.get("bejin", 0)) == 5, str(bosque))
	var ruinas: Dictionary = _pesos_tabla("ruinas")
	var rest_r: Array = RecAzar.restos_suelo("ruinas")
	var objs_r: Array = []
	for r in rest_r:
		objs_r.append(String((r as Dictionary)["objeto"]))
	objs_r.sort()
	_ok("3 ruinas: la rebusca = esquirla + mineral + seda (peso 52)", objs_r == ["esquirla_cristal", "mineral_veta", "seda"] and int(ruinas.get(RecAzar.REBUSCA, 0)) == 52, "%s %s" % [str(objs_r), str(ruinas)])
	_ok("3 ruinas: ramas 12 · seta 10 · flor 8 · tronco_resina 8 · flor_silvestre 6 · bayas 4 · bejin 5",
		int(ruinas.get("ramas", 0)) == 12 and int(ruinas.get("seta", 0)) == 10 and int(ruinas.get("flor", 0)) == 8 and int(ruinas.get("tronco_resina", 0)) == 8
		and int(ruinas.get("flor_silvestre", 0)) == 6 and int(ruinas.get("bayas", 0)) == 4 and int(ruinas.get("bejin", 0)) == 5, str(ruinas))
	_ok("3 ni alga, ni basalto, ni colmena, ni nido en las tablas de suelo", not (bosque.has("alga") or ruinas.has("alga") or bosque.has("basalto") or ruinas.has("basalto") or bosque.has("colmena") or bosque.has("nido")))
	_ok("3 `tipos` sigue devolviendo los nombres de pieza (bosque incluye la rebusca)", RecAzar.tipos("bosque").has(RecAzar.REBUSCA) and RecAzar.tipos("bosque").has("seta"))


# --- 4 ---------------------------------------------------------------------------------------------------------------------

func _distribucion() -> void:
	for bioma in ["bosque", "ruinas"]:
		var dado := RandomNumberGenerator.new()
		dado.seed = 20261210
		var cuentas: Dictionary = {}
		for _i in range(TIRADAS):
			var pieza: String = RecAzar.tipo_al_azar(bioma, dado)
			var obj: String
			if pieza == RecAzar.REBUSCA:
				obj = String(RecAzar.tirar_rebusca(bioma, dado).get("objeto", ""))
			else:
				obj = String((Objetos.PLANTAS[pieza] as Dictionary)["base"])
			cuentas[obj] = int(cuentas.get(obj, 0)) + 1
		var total: float = 0.0
		var esperado: Dictionary = {}
		for f in BD.tabla("loot_%s_suelo" % bioma):
			var w: float = roundi(float((f as Dictionary)["peso"]))
			esperado[String((f as Dictionary)["objeto"])] = w
			total += w
		var peor: float = 0.0
		var peor_obj: String = ""
		for o in esperado:
			var d: float = absf(float(cuentas.get(o, 0)) / float(TIRADAS) - float(esperado[o]) / total)
			if d > peor:
				peor = d
				peor_obj = String(o)
		var sobran: Array = []
		for o in cuentas:
			if not esperado.has(o):
				sobran.append(o)
		_ok("4 %s: %d tiradas se parecen a los pesos del TSV (peor desvío %.3f en %s, tolerancia 0,015)" % [bioma, TIRADAS, peor, peor_obj], peor < 0.015 and sobran.is_empty(), str(sobran))


# --- 5 ---------------------------------------------------------------------------------------------------------------------

func _rebusca() -> void:
	for bioma in ["bosque", "ruinas"]:
		var permitidos: Dictionary = {}
		for r in RecAzar.restos_suelo(bioma):
			permitidos[String((r as Dictionary)["objeto"])] = r
		var dado := RandomNumberGenerator.new()
		dado.seed = 7
		var fuera: Array = []
		var vistos: Dictionary = {}
		for _i in range(2000):
			var t: Dictionary = RecAzar.tirar_rebusca(bioma, dado)
			var o: String = String(t.get("objeto", ""))
			vistos[o] = true
			if not permitidos.has(o) or int(t["n"]) < int((permitidos[o] as Dictionary)["min"]) or int(t["n"]) > int((permitidos[o] as Dictionary)["max"]):
				fuera.append(t)
		_ok("5 %s: la rebusca solo da objetos de restos_suelo, con su cantidad min..max, y salen todos" % bioma, fuera.is_empty() and vistos.size() == permitidos.size(), "%s · vistos %s" % [str(fuera.slice(0, 3)), str(vistos.keys())])
	_ok("5 sin tabla de suelo (cueva) la rebusca no da nada", RecAzar.restos_suelo("cueva").is_empty() and RecAzar.tirar_rebusca("cueva").is_empty())
	# El Recolectable3D (con un suelo mínimo cargado: `preparar` pone la planta a la altura de su casilla)
	var filas: PackedStringArray = []
	for _y in range(10):
		filas.append("..........")
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.cargar_datos(filas, {})
	Estado.nuevo()
	var r := Recolectable3D.new()
	r.bioma = "ruinas"
	r.preparar(Vector2i(3, 4), "", 30.0, null, RecAzar.REBUSCA)
	var objs_r: Array = []
	for x in RecAzar.restos_suelo("ruinas"):
		objs_r.append(String((x as Dictionary)["objeto"]))
	_ok("5 la rebusca, al montarse, ya sabe qué da (de los restos de ruinas) y cuánto", objs_r.has(r.objeto) and r.cantidad >= 1, "%s x%d" % [r.objeto, r.cantidad])
	_ok("5 y no es la `base` de ninguna planta (no hay fila en Objetos.PLANTAS)", not Objetos.PLANTAS.has(RecAzar.REBUSCA))
	_ok("5 no se transforma con elementos (spell_reacts = false)", not r.spell_reacts(RuneData.new()))
	var obj0: String = r.objeto
	var n0: int = r.cantidad
	var antes: int = Estado.i().cuenta(obj0)
	_ok("5 recoger la mete en la mochila (objeto y cantidad conocidos antes)", r.recoger() and Estado.i().cuenta(obj0) == antes + n0 and r.recogido_ya, "%s x%d" % [obj0, n0])
	# rebrota: tira otra vez (con semilla forzada la tirada cambia con el nº de tirada; sin ella, azar)
	var distintos: bool = false
	for _i in range(40):
		r._tirar_rebusca()
		if r.objeto != obj0:
			distintos = true
	_ok("5 cada tirada es nueva (al rebrotar puede salir otro objeto)", distintos and objs_r.has(r.objeto))
	r.recogido_ya = true
	r._rebrotando = true
	r.rebrota = 1.0
	r._t = 0.0
	r._process(2.0)
	_ok("5 al rebrotar vuelve a estar disponible con una tirada de los restos", not r.recogido_ya and objs_r.has(r.objeto) and r.cantidad >= 1, "%s x%d" % [r.objeto, r.cantidad])
	_ok("5 su modelo es una pieza del decorado sin teñir (ruinas: rocas pequeñas; bosque: montón de hojas)", r._id_visual() == "rocas_pequenas" and ResourceLoader.exists("res://arte/piezas/rocas_pequenas.tscn") and ResourceLoader.exists("res://arte/piezas/hojas_monton.tscn")
		and String(Recolectable3D.VISUAL_REBUSCA["bosque"]) == "hojas_monton" and not Recolectable3D.VISUAL_PLANTA.has(RecAzar.REBUSCA))
	r.free()
	var vacia := Recolectable3D.new()
	vacia.bioma = "cueva"
	vacia.preparar(Vector2i(1, 1), "", 0.0, null, RecAzar.REBUSCA)
	_ok("5 una rebusca en un bioma sin restos no se puede coger (objeto vacío)", vacia.objeto == "" and not vacia.recoger())
	vacia.free()


# --- 6 ---------------------------------------------------------------------------------------------------------------------

func _sin_cambios() -> void:
	_ok("6 la cueva sigue con su tabla de código", RecAzar.tabla("cueva") == RecAzar.POR_BIOMA["cueva"])
	_ok("6 el pantano sigue con su tabla de código", RecAzar.tabla("pantano") == RecAzar.POR_BIOMA["pantano"])
	_ok("6 un bioma sin tabla ni suelo sigue con la del bosque de código", RecAzar.tabla("desierto") == RecAzar.TABLA_BOSQUE)
	_ok("6 POR_BIOMA (que lee el generador de mapas) no se toca", RecAzar.POR_BIOMA["bosque"] == RecAzar.TABLA_BOSQUE and RecAzar.POR_BIOMA["ruinas"] == RecAzar.TABLA_BOSQUE)
	var dado := RandomNumberGenerator.new()
	dado.seed = 5
	var vale: bool = true
	for b in ["cueva", "pantano", "bosque", "ruinas"]:
		for _i in range(200):
			vale = vale and RecAzar.tipos(b).has(RecAzar.tipo_al_azar(b, dado))
	_ok("6 tipo_al_azar sale siempre de `tipos(bioma)`", vale)
	var sitios: Array = [Vector2i(2, 2), Vector2i(6, 2), Vector2i(10, 2), Vector2i(2, 8), Vector2i(8, 8)]
	var rep: Array = RecAzar.sortear(sitios, "ruinas", 3, 5, RecAzar.nuevo_dado("x"))
	var bien: bool = rep.size() >= 3
	for r in rep:
		bien = bien and RecAzar.tipos("ruinas").has(String((r as Dictionary)["tipo"]))
	_ok("6 sortear sigue funcionando con la tabla del suelo", bien, str(rep))


# --- 7 ---------------------------------------------------------------------------------------------------------------------

## Un «mundo» mínimo: un Node3D con la `zona_luz` que `Rompible3D.zona_de` lee cuando no hay Zonas3D.
func _mundo(zona: String) -> Node3D:
	var s := GDScript.new()
	s.source_code = "extends Node3D\nvar zona_luz: String = \"%s\"\n" % zona
	s.reload()
	var m := Node3D.new()
	m.set_script(s)
	root.add_child(m)
	return m


func _combate() -> void:
	_ok("7 Rompible3D.zona_de sin mundo es «bosque»", Rompible3D.zona_de(null, Vector2i.ZERO) == "bosque")
	var casos: Array = [
		["goblin", "ruinas", "loot_ruinas_enemigos_goblin"], ["goblin", "bosque", "loot_bosque_enemigos_goblin"], ["golem", "ruinas", "loot_ruinas_enemigos_golem"],
		["golem", "bosque", "golem"], ["elemental", "ruinas", "elemental"], ["goblin", "cueva", "goblin"], ["mouro", "ruinas", "loot_ruinas_enemigos_mouro"]]
	for c in casos:
		var m: Node3D = _mundo(String(c[1]))
		var e := Combate3D.new()
		e.tabla_botin = String(c[0])
		e.oro = 0
		e.suelta_recogibles = false              # la vida y la tinta no son de esta prueba
		m.add_child(e)
		e.position = Vector3(5.0, 0.0, 5.0)
		e.mundo = m
		e._soltar_botin()
		_ok("7 %s muriendo en «%s» tira «%s»" % [c[0], c[1], c[2]], e.tabla_botin_usada == String(c[2]), e.tabla_botin_usada)
		var ids: Array = []
		for it in e.botin_soltado:
			ids.append(String((it as Dictionary)["que"]))
		var limpio: bool = not ids.has("recogible_vida") and not ids.has("recogible_tinta")
		_ok("7 %s en «%s»: lo soltado no incluye recogibles de vida ni tinta" % [c[0], c[1]], limpio, str(ids))
		m.free()
	# Sin mundo (un enemigo suelto): «bosque», como antes
	var solo := Combate3D.new()
	solo.tabla_botin = "goblin"
	solo._soltar_botin()
	_ok("7 sin mundo, el bioma es «bosque»: tabla del bosque", solo.tabla_botin_usada == "loot_bosque_enemigos_goblin", solo.tabla_botin_usada)
	solo.free()


func _parser() -> void:
	var p: Dictionary = Puzle3D.parsear("; pieza r1 rebusca 3 4 bioma=ruinas\n; pieza r2 rebusca 5 4")
	_ok("7 Puzle3D lee `rebusca bioma=ruinas` sin avisos", (p["avisos"] as Array).is_empty() and (p["piezas"] as Array).size() == 2, str(p["avisos"]))

extends "res://herramientas/escenario_base.gd"
## NIVELES DE PLAYTEST DE LOS PUZLES DEL CATÁLOGO (24/11/2026). Pablo: «crea semillas con los puzles a validar; conforme los playtestee te digo si hay
## ajustes o si están aceptados; una vez aceptados ya los usaremos en mapas oficiales».
## Cada grupo es un mapa «página» con sus puzles uno por sala y EN ORDEN desde el inicio; a cada puzle «salida» se le enlaza un cofre común; cada sala lleva una
## zona con RÓTULO al entrar («3 · Vagoneta por la curva») y nombre `pt_<puzle>`; la escena lleva los atajos de playtest (Alt + número).
## 3/12 (fase 4 del generador): la tabla GRUPOS que había aquí es ahora DATOS, herramientas/generador_mapas/lotes/playtest_puzles.json (kit, puzles en orden,
## parámetros extra, la semilla elegida y la colocación), y este script es un envoltorio fino de `Lotes.exportar_lote("playtest_puzles")`. Las zonas con
## rótulo son el post-paso de mapa «zonas_playtest» (código, lotes.gd) y el nodo AtajosPlaytest es un post-paso de escena (datos). Los retoques hechos en el
## generador se conservan y los niveles iguales no se reescriben. Después carga cada escena, comprueba Puzle3D y los atajos y escribe docs/PLAYTEST_PUZLES.md.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/generar_playtest_puzles.gd
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/generar_playtest_puzles.gd -- solo=PtNuevos1     (solo ese grupo; NO reescribe el documento)
##   … -- recolocar | -- buscar     (vuelve a colocar con la receta del lote; `buscar` además busca la primera semilla desde 1, como hacía el script)

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const LOTE: String = "playtest_puzles"
const DOC: String = "res://docs/PLAYTEST_PUZLES.md"
const SEMILLAS_MAX: int = 400

var _filas: Array = []          ## para el inventario: [mapa, orden, puzle, sala]
var _jefes: Array = []


func _escenario() -> void:
	var solo: String = ""
	var opciones: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.substr(5)
		elif a == "buscar" or a == "recolocar":
			opciones[a] = true
	var lote: Dictionary = Lotes.leer_lote(LOTE)
	if solo != "":
		_ok("solo=%s: es un grupo conocido" % solo, (lote.get("niveles", []) as Array).any(func(g: Dictionary) -> bool: return String(g["nombre"]) == solo))
	opciones["solo"] = solo
	var r: Dictionary = Lotes.exportar_lote(LOTE, opciones)
	for e in r["errores"]:
		_ok("lote %s" % LOTE, false, String(e))
	for inf in r["niveles"]:
		await _grupo(inf, _entrada(lote, String(inf["nombre"])))
	if solo == "":
		_escribir_doc(lote)
	else:
		print("solo=%s: documento sin tocar (docs/PLAYTEST_PUZLES.md)" % solo)


func _entrada(lote: Dictionary, nombre: String) -> Dictionary:
	for e in lote.get("niveles", []):
		if String(e["nombre"]) == nombre:
			return e
	return {}


func _grupo(inf: Dictionary, entrada: Dictionary) -> void:
	var nombre: String = String(inf["nombre"])
	var lista: Array = (entrada.get("colocar", {}) as Dictionary).get("puzles", [])
	var mapa: Dictionary = inf["mapa"]
	_ok("%s: caben sus %d puzles en orden y se exporta (%s)" % [nombre, lista.size(), String(inf["estado"])], not mapa.is_empty(), String(inf["error"]))
	if mapa.is_empty():
		return
	for l in inf["resumen"]:
		print("  %s · %s" % [nombre, String(l)])
	var extra: Dictionary = entrada.get("parametros", {})
	if extra.has("sala_jefe"):
		var hay: bool = false
		for v in (mapa["puzles"] as Dictionary).values():
			hay = hay or String(v).begins_with("jefe_")
		_ok("%s: tiene la sala del jefe" % nombre, hay, "\n".join(mapa["avisos"]))
		_jefes.append([nombre, String(extra["sala_jefe"]), int(mapa["parametros"]["semilla"])])
	# El orden de las salas (para el documento): el mismo que las zonas con rótulo.
	var salas: Dictionary = {}
	for s in mapa["salas"]:
		salas[int(s["id"])] = s
	var elegido: Dictionary = mapa.get("puzles_mano", {})
	var orden: Array = elegido.keys().filter(func(k: Variant) -> bool: return salas.has(int(k)))
	orden.sort_custom(func(a, b) -> bool: return int(salas[a]["dist"]) < int(salas[b]["dist"]))
	var n: int = 0
	for sid in orden:
		n += 1
		_filas.append([nombre, n, String(elegido[sid]), int(sid)])
	await cargar(Exportador.ruta_escena(nombre), true)
	if maqueta != null:
		var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
		_ok("%s: Puzle3D sin avisos" % nombre, pz != null and pz.avisos.is_empty(), str(pz.avisos) if pz != null else "sin Puzle3D")
		var at: AtajosPlaytest = maqueta.get_node_or_null("AtajosPlaytest") as AtajosPlaytest
		await avanzar(3)
		if not lista.is_empty():
			_ok("%s: atajos a sus %d salas (Alt + número)" % [nombre, lista.size()], at != null and at.salas.size() == lista.size(), str(at.salas.size()) if at != null else "sin atajos")
			if at != null:
				for s in at.salas:
					var fue: bool = at.ir_a(int(s["n"]))
					await avanzar(2)
					_ok("%s: Alt+%d lleva a la sala «%s»" % [nombre, int(s["n"]), String(s["titulo"])], fue and (s["rect"] as Rect2i).has_point(celda_jugador()), str(celda_jugador()))
		maqueta.get_parent().remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
		await avanzar(5)


func _escribir_doc(lote: Dictionary) -> void:
	var cat: Dictionary = Catalogo.todos()
	var t: PackedStringArray = PackedStringArray()
	t.append("# Playtest de los puzles del catálogo (24/11/2026)")
	t.append("")
	t.append("Niveles de prueba hechos con el generador (`herramientas/generar_playtest_puzles.gd`), uno por grupo de puzles. Cada puzle va en su sala, en ORDEN")
	t.append("desde el inicio, con un rótulo al entrar («3 · Vagoneta por la curva»); los que no tienen premio propio llevan un cofre común que aparece")
	t.append("al resolverlos. Sin enemigos ni nada más que los puzles. Se abren con el generador («Abrir mapa generado») o directamente (comandos abajo).")
	t.append("")
	t.append("**Para no buscar las salas:** a la derecha de la pantalla sale la lista de salas del nivel (▶ = en la que estás). **Alt + número** (o el número del")
	t.append("teclado numérico) te lleva a la entrada de esa sala (`escenas/atajos_playtest.gd`). Alt + número también cambia de página del libro: no estorba.")
	t.append("")
	t.append("**Cómo se valida:** Pablo los juega y dice, por puzle, *aceptado* o *ajustes* (y qué). Claude lo apunta en su `.txt` (`; validacion`, `; nota_playtest`)")
	t.append("y en la hoja maestra (pestaña Puzzles, filas `cat_<id>`). En el generador, el estado sale delante de cada puzle (○ pendiente · ✎ ajustes · ✔ aceptado ·")
	t.append("✖ rechazado) y la casilla **«Solo puzles aceptados»** (pestaña Mapa) hace que en los mapas oficiales solo se repartan los aceptados.")
	t.append("")
	for gr in lote.get("niveles", []):
		var nombre: String = String(gr["nombre"])
		t.append("## %s · %s" % [nombre, String(gr.get("titulo", ""))])
		t.append("")
		t.append("Kit «%s». Abrir:" % String(gr.get("kit", "")))
		t.append("```")
		t.append("E:\\magic-symbols\\tools\\Godot_v4.7.2-stable_win64.exe --path E:\\magic-symbols res://escenas/Prueba%s.tscn" % nombre)
		t.append("```")
		t.append("")
		var hay: bool = false
		for f in _filas:
			if String(f[0]) != nombre:
				continue
			if not hay:
				t.append("| Orden | Sala | Puzle | Necesita | Estado |")
				t.append("|---|---|---|---|---|")
				hay = true
			var e: Dictionary = cat[String(f[2])]
			var nec: String = Catalogo.necesita_dicho(e)
			t.append("| %d | %d | **%s** (`%s`) | %s | %s |" % [int(f[1]), int(f[3]), String(e["titulo"]), String(f[2]), nec if nec != "" else "empujar", String(e["validacion"])])
		for j in _jefes:
			if String(j[0]) == nombre:
				t.append("Sala del jefe: **%s** (la sala grande más lejana del inicio), y un campamento goblin. Semilla %d." % [String(Generador.JEFES[String(j[1])]["titulo"]), int(j[2])])
		t.append("")
	t.append("## Inventario completo")
	t.append("")
	t.append("| Puzle | Tipo | Necesita | Nivel de playtest | Estado |")
	t.append("|---|---|---|---|---|")
	var ids: Array = cat.keys()
	ids.sort()
	for cid in ids:
		var e2: Dictionary = cat[cid]
		var donde: String = "—"
		for f in _filas:
			if String(f[2]) == String(cid):
				donde = "%s · %d" % [String(f[0]), int(f[1])]
		var nec2: String = Catalogo.necesita_dicho(e2)
		t.append("| %s (`%s`) | %s | %s | %s | %s |" % [String(e2["titulo"]), String(cid), String(e2["tipo"]), nec2 if nec2 != "" else "empujar", donde, String(e2["validacion"])])
	for jid in Generador.JEFES:
		var donde_j: String = "—"
		for j in _jefes:
			if String(j[1]) == String(jid):
				donde_j = String(j[0])
		t.append("| %s (`%s`) | sala de enemigos | — | %s | pendiente |" % [String(Generador.JEFES[jid]["titulo"]), String(jid), donde_j])
	t.append("| %s (`%s`) | sala de enemigos | — | PtJefeCueva, PtJefeBosque | pendiente |" % [Generador.CAMPAMENTO_TITULO, Generador.CAMPAMENTO])
	var f2: FileAccess = FileAccess.open(DOC, FileAccess.WRITE)
	f2.store_string("\n".join(t) + "\n")
	f2.close()
	print("inventario: ", DOC)

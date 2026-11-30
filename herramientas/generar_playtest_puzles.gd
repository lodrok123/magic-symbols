extends "res://herramientas/escenario_base.gd"
## NIVELES DE PLAYTEST DE LOS PUZLES DEL CATÁLOGO (24/11/2026). Pablo: «crea semillas con los puzles a validar; conforme los playtestee te digo si hay
## ajustes o si están aceptados; una vez aceptados ya los usaremos en mapas oficiales».
## Para cada grupo de GRUPOS busca una semilla del algoritmo «página» en la que quepan todos sus puzles, uno por sala y EN ORDEN desde el inicio (sala 1 la
## más cercana). A cada puzle de tipo «salida» (un activador, sin premio propio) le enlaza un cofre común en su sala para que se vea que está resuelto.
## Cada sala lleva una zona con RÓTULO al entrar («3 · Vagoneta por la curva») y nombre `pt_<puzle>` (sale en el diario de partida: PlayLog.zona).
## Sin enemigos, braseros sueltos, jarrones ni barreras: solo los puzles. Exporta mapas/<Nombre>.txt y escenas/Prueba<Nombre>.tscn, los carga y
## comprueba que Puzle3D no da avisos. Escribe el inventario en docs/PLAYTEST_PUZLES.md.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/generar_playtest_puzles.gd
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/generar_playtest_puzles.gd -- solo=PtNuevos1     (28/11: solo ese grupo; NO reescribe el documento ni toca los demás niveles)
## Rehacerlo cambia los mapas (y pierde lo que se haya retocado a mano en ellos).

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const DOC: String = "res://docs/PLAYTEST_PUZLES.md"
const SEMILLAS_MAX: int = 400

## nombre, título, kit, puzles en orden (o jefe/campamento), parámetros extra.
const GRUPOS: Array = [
	["PtFuego", "Fuego", "demo", ["braseros_puerta", "braseros_premio", "rele_braseros", "contrafuego", "barril_muro", "cristal_receptor"], {}],
	["PtVagonetas", "Vagonetas", "demo", ["vagoneta_pista", "vagoneta_curva", "vagoneta_boton", "vagoneta_aguja"], {}],
	["PtAguaTierra", "Agua y tierra", "demo", ["riega_pulsador", "puente_cuerda", "rio_lava", "escondite_muro", "hielo_pista", "balanza_rocas", "presa_barril"], {}],
	["PtEmpujePulso", "Empuje y pulso", "demo", ["piedra_pista", "piedra_premio", "pared_hueca_nicho", "prisma_rojo_azul", "estatuas_sellos"], {}],
	# 26/11 (catálogo variado: 13 plantillas nuevas + las 5 de agua de la fusión). Solo lo que se resuelve con fuego, agua y tierra y los glifos de la demo.
	["PtFuego2", "Fuego 2 (chorros, setas, mural)", "demo", ["dragon_brasero", "gotera_brasero", "setas_veneno", "geoda_columna", "braseros_orden", "choque_termico", "veta_dos_caminos"], {}],
	["PtAgua2", "Agua 2 (riegos, lava, balsa, puentes)", "demo", ["dos_riegos", "lava_roca_peso", "dragon_seto_cofre", "puente_raices", "cofre_balsa", "puente_aliviadero"], {}],
	# (los grandes primero: la colocación es «la primera sala libre donde cabe», sin marcha atrás)
	["PtTierra2", "Tierra 2 (escudo, isla, presa, molinos)", "demo", ["molino_paso_bajo", "escudo_flechas", "placa_isla", "retener_cuenca", "molino_hielo"], {}],
	["PtJefeCueva", "Jefe de la cueva", "demo", [], {"sala_jefe": "jefe_golem", "campamentos": 1, "n_salas": 6}],
	["PtJefeBosque", "Jefe del bosque", "demo", [], {"algoritmo": "bosque", "estilo": "bosque", "luz": "bosque", "sala_jefe": "jefe_elemental", "campamentos": 1, "claros": 5, "ancho": 50, "alto": 44}],
	["PtHielo", "Hielo (fuera de la demo)", "pruebas", ["charca_helada"], {}],
	# 28/11 (seis plantillas nuevas: rebote, rocas, seto, reja, chorro y dos pistas). Kit "proto_bosques" desde el 30/11 (antes "pruebas"): el kit "demo" no tiene rebote, y con "pruebas" se podía resolver con lo que la demo no da. "lado_max": 16 porque el plano del rebote mide 15 de ancho (el reparto de las salas es de 11 como mucho).
	["PtNuevos1", "Nuevos 1 · bosques (rebote y empujar)", "proto_bosques", ["rebote_brasero_pared", "roca_tras_seto", "peso_y_brasero", "rocas_dos_placas", "roca_tapa_chorro", "pista_dos_piedras"], {"lado_max": 16}],
	# 28/11: el farol que no para (brasero con `ruta`, hay que usar ᚨ buscar). Kit "proto_bosques" desde el 30/11: el kit "demo" no tiene buscar.
	["PtNuevos2", "Nuevos 2 · buscar", "proto_bosques", ["buscar_farol_movil"], {}],
	# 28/11 (idea de Pablo: «muros gruesos para el límite del mapa y finos para el entrenivel»): seis puzles variados de tamaño en salas ADOSADAS, separadas por tabiques de una casilla (prueba de concepto; ver `muros_interiores` en el generador).
	["PtTabiques", "Prueba · muros finos entre salas", "proto_bosques", ["braseros_premio", "pista_dos_piedras", "rele_braseros", "contrafuego", "peso_y_brasero", "buscar_farol_movil"],
		{"lado_max": 16, "muros_interiores": "finos", "tamano": "auto", "n_salas": 8}],
	# 28/11 (segunda tanda): lo mismo en RUINAS (muros finos del pack Stylescape). `barril_muro` y `vagoneta_pista` traen sus propias paredes gruesas; ver el informe.
	["PtTabiquesRuinas", "Prueba · muros finos en ruinas", "proto_bosques", ["barril_muro", "vagoneta_pista", "braseros_puerta", "rele_braseros", "pista_dos_piedras", "contrafuego"],
		{"estilo": "ruinas", "luz": "ruinas", "muros_interiores": "finos", "tamano": "auto", "n_salas": 8}],
	# 30/11 (Pablo: «generar salas de combate como un puzzle más»): las seis SALAS DE COMBATE del catálogo (`; tipo combate`), una por sala y de menos a más dura desde el inicio. Kit «proto_bosques» (fuego, agua, flecha, línea,
	# rebote y buscar; sin barrera ni altura): todas se ganan con fuego + flecha. Los enemigos y el vigía vienen en las propias plantillas (la base de este generador no pone ninguno); el premio aparece al limpiar cada sala.
	["PtCombate1", "Combate 1 · seis salas de combate", "proto_bosques", ["arena_reactiva", "emboscada_goblins", "limos_entre_columnas", "guardia_del_cofre", "arqueros_a_cubierto", "ruinas_trampa_viva"], {"lado_max": 11}],
]

var _filas: Array = []          ## para el inventario: [mapa, orden, puzle, sala]
var _jefes: Array = []


func _escenario() -> void:
	Catalogo.recargar()
	# 28/11: -- solo=<Nombre> genera solo ese grupo (para no pisar los retoques a mano de los demás niveles) y no reescribe el documento.
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.substr(5)
	if solo != "":
		_ok("solo=%s: es un grupo conocido" % solo, GRUPOS.any(func(g: Array) -> bool: return String(g[0]) == solo))
	for gr in GRUPOS:
		if solo != "" and String(gr[0]) != solo:
			continue
		await _grupo(gr)
	if solo == "":
		_escribir_doc()
	else:
		print("solo=%s: documento sin tocar (docs/PLAYTEST_PUZLES.md)" % solo)


func _base(gr: Array) -> Dictionary:
	var par: Dictionary = {"algoritmo": "pagina", "semilla": 1, "nombre": String(gr[0]), "kit": String(gr[2]), "estilo": "cueva", "luz": "cueva", "paredes": "kit",
		"ancho": 56, "alto": 46, "n_salas": (gr[3] as Array).size() + 3, "lado_min": 7, "lado_max": 11, "simetria": false, "pasillos": 20, "bucles": 10,
		"enemigos": 0.0, "arqueros": 0, "jarrones": 0.0, "braseros": 0.0, "charcas": 0, "tesoro": false, "llave": false, "salas_cerradas": 0,
		"puzles": 0, "barreras": 0, "campamentos": 0, "sala_jefe": "no", "rotulo": true}
	par.merge(gr[4] as Dictionary, true)
	# 28/11: "tamano": "auto" = ancho × alto salen de las salas pedidas y los planos de sus puzles (`Generador.tamano_para`), sin afinarlos a mano.
	if String(par.get("tamano", "")) == "auto":
		var planos: Array = []
		for cid in gr[3]:
			var e: Dictionary = Catalogo.todos().get(cid, {})
			if not e.is_empty():
				planos.append(Vector2i(int(e["ancho"]), int(e["alto"])))
		var t: Vector2i = Generador.tamano_para(int(par["n_salas"]), planos, int(par["lado_min"]))
		par["ancho"] = t.x
		par["alto"] = t.y
	return par


func _grupo(gr: Array) -> void:
	var nombre: String = gr[0]
	var lista: Array = gr[3]
	var par: Dictionary = _base(gr)
	var elegido: Dictionary = {}
	var mapa: Dictionary = {}
	for semilla in range(1, SEMILLAS_MAX):
		par["semilla"] = semilla
		var r: Array = _colocar(par, lista)
		if not r.is_empty():
			elegido = r[0]
			mapa = r[1]
			break
	_ok("%s: caben sus %d puzles en orden (semilla %d)" % [nombre, lista.size(), int(par["semilla"])], not mapa.is_empty())
	if mapa.is_empty():
		return
	if (gr[4] as Dictionary).has("sala_jefe"):
		var hay: bool = false
		for v in (mapa["puzles"] as Dictionary).values():
			hay = hay or String(v).begins_with("jefe_")
		_ok("%s: tiene la sala del jefe" % nombre, hay, "\n".join(mapa["avisos"]))
		_jefes.append([nombre, String((gr[4] as Dictionary)["sala_jefe"]), int(par["semilla"])])
	# Rótulos y nombres de zona, en orden.
	var salas: Dictionary = {}
	for s in mapa["salas"]:
		salas[int(s["id"])] = s
	var orden: Array = elegido.keys()
	orden.sort_custom(func(a, b) -> bool: return int(salas[a]["dist"]) < int(salas[b]["dist"]))
	var n: int = 0
	var lineas = mapa["lineas"]                    # un PackedStringArray: se añade y se vuelve a guardar (con `as Array` se añadía a una copia)
	for sid in orden:
		n += 1
		var cid: String = String(elegido[sid])
		var r: Rect2i = salas[sid]["rect"]
		var t: String = "%d._%s" % [n, String(Catalogo.todos()[cid]["titulo"]).replace(":", "").replace("(", "").replace(")", "").replace(",", "").replace(" ", "_")]
		lineas.append("; zona %d,%d..%d,%d %s mezcla=0.5 nombre=pt_%s rotulo=%s" % [r.position.x, r.position.y, r.end.x - 1, r.end.y - 1, String(par["luz"]), cid, t])
		_filas.append([nombre, n, cid, int(sid)])
	mapa["lineas"] = lineas
	var res: Dictionary = Exportador.exportar(mapa)
	_ok("%s: se exporta" % nombre, bool(res["ok"]), str(res))
	_poner_atajos(Exportador.ruta_escena(nombre))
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


## Añade a la escena exportada el nodo de los atajos de playtest (escenas/atajos_playtest.gd: lista de salas y Alt + número para ir a cada una).
func _poner_atajos(ruta: String) -> void:
	var t: String = FileAccess.get_file_as_string(ruta)
	if t.contains("atajos_playtest.gd"):
		return
	var i: int = t.find("\n[node ")
	t = t.substr(0, i) + "\n[ext_resource type=\"Script\" path=\"res://escenas/atajos_playtest.gd\" id=\"9_atajos\"]" + t.substr(i)
	t = t.rstrip("\n") + "\n\n[node name=\"AtajosPlaytest\" type=\"Node\" parent=\".\"]\nscript = ExtResource(\"9_atajos\")\n"
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	f.store_string(t)
	f.close()


## Pone los puzles de `lista` en salas libres, en orden de cercanía al inicio. Devuelve [sala → puzle, mapa final] o [] si no caben todos.
func _colocar(par: Dictionary, lista: Array) -> Array:
	var base: Dictionary = Generador.new().generar(par)
	if not (base["errores"] as Array).is_empty():
		return []
	var libres: Array = (base["salas"] as Array).filter(func(s: Dictionary) -> bool: return String(s["rol"]) == "")
	libres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["dist"]) < int(b["dist"]))
	var asign: Dictionary = {}
	for cid in lista:
		var puesto: bool = false
		for s in libres:
			var sid: int = int(s["id"])
			if asign.has(sid):
				continue
			var prueba: Dictionary = asign.duplicate()
			prueba[sid] = cid
			var m: Dictionary = Generador.new().generar(par, {}, {}, prueba)
			var todos: bool = true
			for k in prueba:
				todos = todos and String((m["puzles"] as Dictionary).get(k, "")) == String(prueba[k])
			if todos:
				asign = prueba
				puesto = true
				break
		if not puesto:
			return []
	# Un cofre común enlazado a cada puzle de tipo «salida» (no tiene premio propio).
	var anadidos: Array = []
	var apariciones: Array = []
	var m0: Dictionary = Generador.new().generar(par, {}, {}, asign)
	var salas: Dictionary = {}
	for s in m0["salas"]:
		salas[int(s["id"])] = s
	for sid in asign:
		if String(Catalogo.todos()[asign[sid]]["tipo"]) == "salida":
			var r: Rect2i = salas[sid]["rect"]
			apariciones.append({"cofre": "a%d" % anadidos.size(), "enemigos": ["pz%d" % int(sid)]})
			var dentro: Vector2i = _cofre_de_plantilla(m0, salas[sid], String(asign[sid]))
			if dentro.x >= 0:
				anadidos.append({"que": "cofre", "tipo": "comun", "premio": "", "c": dentro, "forzar": true})
			else:
				anadidos.append({"que": "cofre", "tipo": "comun", "premio": "", "c": _junto_al_activador(m0, salas[sid], String(asign[sid]), r)})
	var m2: Dictionary = Generador.new().generar(par, {}, {}, asign, {}, anadidos, apariciones)
	for k in asign:
		if String((m2["puzles"] as Dictionary).get(k, "")) != String(asign[k]):
			return []
	if (m2["anadidos"] as Array).size() != anadidos.size() or (m2["apariciones"] as Array).size() != apariciones.size() or not (m2["errores"] as Array).is_empty():
		return []
	return [asign, m2]


## Dónde se pide el cofre común de un puzle «salida»: en la casilla de la pieza que da la señal (el receptor, el tótem…); el generador lo deja en
## el suelo libre más cercano que no corte el paso. 24/11, playtest del puzle 6 (cristal y receptor): antes iba a la esquina de abajo a la izquierda
## de la sala, que en las plantillas con muro propio queda FUERA del muro, y no se veía al resolverlo. Sin pieza conocida, la esquina de antes.
func _junto_al_activador(m: Dictionary, sala: Dictionary, cid: String, r: Rect2i) -> Vector2i:
	var res: String = String(Catalogo.todos().get(cid, {}).get("resuelto", ""))
	if sala.has("inst") and res.contains("."):
		var pieza: String = String(sala["inst"]) + "_" + res.split(".")[0]
		for o in m["objetos"]:
			if String(o.get("id", "")) == pieza:
				return o["c"]
	return Vector2i(r.position.x + 1, r.end.y - 2)


## La casilla `; cofre_salida x y` de la plantilla, ya en el mapa: el origen de la plantilla sale de la pieza que da la señal (su casilla en el
## mapa menos la suya en la plantilla). (-1, -1) si la plantilla no la tiene o no se encuentra la pieza.
func _cofre_de_plantilla(m: Dictionary, sala: Dictionary, cid: String) -> Vector2i:
	var e: Dictionary = Catalogo.todos().get(cid, {})
	var hueco: Vector2i = e.get("cofre_salida", Vector2i(-1, -1))
	var res: String = String(e.get("resuelto", ""))
	if hueco.x < 0 or not sala.has("inst") or not res.contains("."):
		return Vector2i(-1, -1)
	var local_id: String = res.split(".")[0]
	var local: Vector2i = Vector2i(-1, -1)
	for l in e["lineas"]:
		var p: PackedStringArray = String(l).split(" ", false)
		if p.size() >= 5 and p[1] == "pieza" and p[2] == local_id:
			local = Vector2i(p[4].to_int(), p[5].to_int()) if p.size() >= 6 else Vector2i(-1, -1)
	var pieza: String = String(sala["inst"]) + "_" + local_id
	for l in m["lineas"]:
		var q: PackedStringArray = String(l).split(" ", false)
		if q.size() >= 6 and q[1] == "pieza" and q[2] == pieza and local.x >= 0:
			return Vector2i(q[4].to_int(), q[5].to_int()) - local + hueco
	return Vector2i(-1, -1)


func _escribir_doc() -> void:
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
	for gr in GRUPOS:
		var nombre: String = gr[0]
		t.append("## %s · %s" % [nombre, String(gr[1])])
		t.append("")
		t.append("Kit «%s». Abrir:" % String(gr[2]))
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

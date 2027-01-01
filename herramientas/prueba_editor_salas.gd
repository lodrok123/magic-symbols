extends "res://herramientas/escenario_base.gd"
## PRUEBA del editor visual de SALAS DE ENEMIGOS (29/12/2026): las operaciones de `paleta_salas.gd` sobre el texto, el modo del editor de plantillas
## (ratón, deshacer, teclas, guardar en una carpeta temporal) y la sala del hondero jugada en el juego (tira, cambia de puesto, vigía, cofre, reintento).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_editor_salas.gd
## `-- salas` comprueba además el arranque de `tools\hacer_salas.cmd` · `-- parte=1` solo el editor · `-- parte=2` solo el juego. No deja nada en `catalogo/` ni niveles temporales.

const Paleta = preload("res://herramientas/generador_mapas/paleta_salas.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Lamina = preload("res://herramientas/generador_mapas/lamina_puzle.gd")
const ESCENA_UI: String = "res://herramientas/generador_mapas/GeneradorMapas.tscn"
const NIVEL: String = "TmpSalasPrueba"
const DIR_TMP: String = "user://tmp_salas/"


func _escenario() -> void:
	var parte: int = 0
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("parte="):
			parte = int(String(a).get_slice("=", 1))
	if parte == 0 or parte == 1:
		_operaciones()
		_reflejo()
		_lamina()
		await _editor()
	if parte == 0 or parte == 2:
		await _juego()


# --- 1. Las operaciones sobre el texto ----------------------------------------------------------------------------------

func _errores(t: String) -> Array:
	return Array(Catalogo.analizar_texto(t)["errores"])


## Los errores que no son «falta una ventaja de escenario» (R1), que una sala a medio montar puede tener.
func _malos(t: String) -> Array:
	return _errores(t).filter(func(e: String) -> bool: return not e.contains("R1 ("))


func _pieza(t: String, tipo: String) -> Dictionary:
	for p in Paleta.piezas(t):
		if String(p["tipo"]) == tipo:
			return p
	return {}


func _puestos(t: String) -> Array:
	var h: Array = Paleta.honderos(t)
	return Paleta.puestos_de(h[0]) if not h.is_empty() else []


func _operaciones() -> void:
	var v: String = Paleta.base_vacia("tmp_sala")
	_ok("vacía: 13 × 9, sin vigía y sin más error que la ventaja que falta", Paleta.tam(v) == Vector2i(13, 9) and _malos(v).is_empty() and _pieza(v, "vigia").is_empty(), str(_errores(v)))
	_ok("vacía: avisa de que no hay enemigos", Paleta.avisos(v).any(func(a: String) -> bool: return a.contains("no tiene enemigos")))
	_ok("vacía: es de combate, pendiente, solo a mano y de bosque", v.contains("; tipo combate") and v.contains("; validacion pendiente") and v.contains("; solo_mano si") and Paleta.estilo_de(v) == "bosque")
	_ok("el reparto automático no la elige", not Catalogo.vale_en_estilo(Catalogo.leer_texto(v), "bosque"))

	# Cada pincel.
	var c := Vector2i(6, 3)
	for f in Paleta.PALETA:
		if not (f.has("letra") or f.has("pieza")):
			continue
		var pid: String = f["id"]
		var base: String = v if pid != "suelo" else Paleta.poner(v, c, "muro")
		var t: String = Paleta.poner(base, c, pid)
		var escrito: bool = true
		if f.has("letra"):
			escrito = Paleta.letra_en(t, c) == String(f["letra"])
		if f.has("pieza"):          # la aspillera escribe las dos
			var ps: Array = Paleta.piezas_en(t, c)
			escrito = escrito and ps.size() == 1 and String(ps[0]["tipo"]) == String(f["pieza"])
		_ok("pincel %s: escribe lo suyo, sin errores" % pid, Paleta.elemento_en(t, c) == pid and escrito and _malos(t).is_empty(), "%s %s" % [Paleta.elemento_en(t, c), str(_malos(t))])

	# Sustituir y borrar.
	var s: String = Paleta.poner(Paleta.poner(Paleta.poner(v, c, "guerrero"), c, "chaman"), c, "barril")
	_ok("sustituir: en la casilla queda solo lo último", Paleta.elemento_en(s, c) == "barril" and Paleta.piezas_en(s, c).size() == 1 and _pieza(s, "chaman").is_empty() and not "".join(PackedStringArray(Paleta.filas(s))).contains("W"))
	_ok("sustituir: el vigía se va con los enemigos", _pieza(s, "vigia").is_empty())
	var b: String = Paleta.borrar(s, c)
	_ok("borrar: queda suelo", Paleta.elemento_en(b, c) == "suelo" and Paleta.piezas_en(b, c).is_empty() and _malos(b).is_empty())

	# Limpieza automática.
	var g: String = Paleta.poner(Paleta.poner(v, c, "guerrero"), Vector2i(4, 4), "cofre")
	var vg: Dictionary = _pieza(g, "vigia")
	_ok("con un goblin: hay vigía de toda la sala y el cofre aparece al limpiar", not vg.is_empty() and String(vg["claves"]["de"]) == "0,0..12,8"
		and String(_pieza(g, "cofre")["claves"].get("aparece_si", "")) == "flag.$NIVEL.$ID.limpio" and g.contains("; resuelto vg.todos_derrotados"))
	_ok("el vigía no está encima de nada", Paleta.elemento_en(g, vg["c"]) == "suelo")
	_ok("poner un muro encima del vigía lo cambia de sitio", _malos(Paleta.poner(g, vg["c"], "muro")).is_empty())
	var sin: String = Paleta.borrar(g, c)
	_ok("sin enemigos: se va el vigía y el cofre queda a la vista", _pieza(sin, "vigia").is_empty() and not _pieza(sin, "cofre")["claves"].has("aparece_si") and not sin.contains("; resuelto") and _malos(sin).is_empty(), str(_malos(sin)))
	var j: String = Paleta.poner(Paleta.poner(Paleta.poner(v, c, "jabali"), Vector2i(4, 4), "cofre"), Vector2i(8, 4), "barril")
	var id_j: String = _pieza(j, "verraco")["id"]
	_ok("solo jabalí: sin vigía, con su regla y el cofre tras él", _pieza(j, "vigia").is_empty() and j.contains("cuando=%s.derrotado hace=flag.poner($NIVEL.$ID.jab_%s)" % [id_j, id_j])
		and String(_pieza(j, "cofre")["claves"]["aparece_si"]) == "flag.$NIVEL.$ID.jab_" + id_j and _errores(j).is_empty(), str(_errores(j)))
	var jg: String = Paleta.poner(j, Vector2i(3, 2), "arquero")
	_ok("jabalí y arquero: el cofre pide las dos cosas", String(_pieza(jg, "cofre")["claves"]["aparece_si"]) == "flag.$NIVEL.$ID.limpio+flag.$NIVEL.$ID.jab_" + id_j and _errores(jg).is_empty(), str(_errores(jg)))
	var sj: String = Paleta.borrar(jg, c)
	_ok("quitar el jabalí quita su regla", not sj.contains("cuando=%s." % id_j) and String(_pieza(sj, "cofre")["claves"]["aparece_si"]) == "flag.$NIVEL.$ID.limpio" and _errores(sj).is_empty())

	# La base del hondero.
	var h: String = Paleta.base_hondero("tmp_hondero")
	var ps0: Array = [Vector2i(3, 1), Vector2i(8, 1), Vector2i(13, 1)]
	_ok("base del hondero: 0 errores y 0 avisos", _errores(h).is_empty() and Paleta.avisos(h).is_empty(), "%s %s" % [str(_errores(h)), str(Paleta.avisos(h))])
	_ok("base del hondero: tres puestos, vigía y cofre", _puestos(h) == ps0 and not _pieza(h, "vigia").is_empty() and _pieza(h, "cofre")["claves"].has("aparece_si"))
	var nuevo_h: String = Paleta.poner(v, c, "hondero")
	_ok("al poner un hondero, su puesto es su casilla (y avisa de que es el único)", _puestos(nuevo_h) == [c] and Paleta.avisos(nuevo_h).any(func(a: String) -> bool: return a.contains("un solo puesto")))
	var dos: String = Paleta.alternar_puesto(nuevo_h, Vector2i(9, 3))
	_ok("puesto: se añade", _puestos(dos) == [c, Vector2i(9, 3)] and _malos(dos).is_empty())
	_ok("aviso: puesto sin cobertura", Paleta.avisos(dos).any(func(a: String) -> bool: return a.contains("no tiene cobertura")))
	_ok("aviso: puesto sin suelo", Paleta.avisos(Paleta.poner(dos, Vector2i(9, 3), "muro")).any(func(a: String) -> bool: return a.contains("no está sobre suelo")))
	var tapiado: String = dos
	for y in range(1, 9):
		tapiado = Paleta.poner(tapiado, Vector2i(8, y), "muro")
	tapiado = Paleta.poner(tapiado, Vector2i(8, 0), "muro")
	_ok("aviso: puestos sin camino", Paleta.avisos(tapiado).any(func(a: String) -> bool: return a.contains("no hay camino")), str(Paleta.avisos(tapiado)))
	_ok("puesto: se quita, y el último no", _puestos(Paleta.alternar_puesto(dos, c)) == [Vector2i(9, 3)] and _puestos(Paleta.alternar_puesto(nuevo_h, c)) == [c])
	_ok("un puesto se puede arrastrar", _puestos(Paleta.mover_puesto(h, "h1", Vector2i(8, 1), Vector2i(9, 4))) == [ps0[0], Vector2i(9, 4), ps0[2]])

	# Mover.
	var mh: String = Paleta.mover(h, Vector2i(3, 1), Vector2i(4, 4))
	_ok("mover el hondero: va él y su puesto; los otros se quedan", _pieza(mh, "hondero")["c"] == Vector2i(4, 4) and _puestos(mh) == [Vector2i(4, 4), ps0[1], ps0[2]] and _errores(mh).is_empty(), str(_puestos(mh)))
	var ms: String = Paleta.mover(Paleta.poner(h, Vector2i(6, 4), "seto"), Vector2i(6, 4), Vector2i(8, 5))
	_ok("mover un seto: deja suelo", Paleta.elemento_en(ms, Vector2i(6, 4)) == "suelo" and Paleta.elemento_en(ms, Vector2i(8, 5)) == "seto")
	var mm: String = Paleta.mover(h, Vector2i(5, 2), Vector2i(5, 5))
	_ok("mover el murete lleva sus dos mitades", Paleta.piezas_en(mm, Vector2i(5, 5)).size() == 2 and Paleta.piezas_en(mm, Vector2i(5, 2)).is_empty())
	var sobre: String = Paleta.mover(Paleta.poner(Paleta.poner(v, c, "guerrero"), Vector2i(3, 3), "barril"), c, Vector2i(3, 3))
	_ok("mover encima de otra cosa la sustituye", Paleta.elemento_en(sobre, Vector2i(3, 3)) == "guerrero" and _pieza(sobre, "barril").is_empty() and Paleta.elemento_en(sobre, c) == "suelo")
	var con_celdas: String = Paleta.poner(v, c, "guerrero") + "; pieza cj cerrojo 2 5 celdas=2,5+3,5 sala=1,1..11,7\n"
	var mc: String = Paleta.mover(con_celdas, Vector2i(2, 5), Vector2i(4, 5))
	_ok("mover una pieza lleva sus casillas", String(_pieza(mc, "cerrojo")["claves"]["celdas"]) == "4,5+5,5" and _pieza(mc, "cerrojo")["c"] == Vector2i(4, 5), str(_pieza(mc, "cerrojo")))

	# La aspillera: seto en el plano y muro con rendija como pieza, en la misma casilla.
	var tronera: Vector2i = Vector2i(8, 2)
	_ok("base del hondero: el puesto del centro es una aspillera", Paleta.elemento_en(h, tronera) == "aspillera" and Paleta.letra_en(h, tronera) == "z" and Paleta.piezas_en(h, tronera).size() == 1 and String(Paleta.piezas_en(h, tronera)[0]["claves"].get("rendija", "")) == "si")
	var asp: String = Paleta.poner(v, c, "aspillera")
	_ok("aspillera: seto y rendija, sin errores", Paleta.letra_en(asp, c) == "z" and Paleta.piezas_en(asp, c).size() == 1 and String(Paleta.piezas_en(asp, c)[0]["claves"].get("rendija", "")) == "si" and not Paleta.piezas_en(asp, c)[0]["claves"].has("bajo")
		and Paleta.elemento_en(asp, c) == "aspillera" and _malos(asp).is_empty(), str(_malos(asp)))
	_ok("aspillera: cubre y no se pisa", Paleta.cubre(asp, c) and not Paleta.pisable(asp, c))
	_ok("murete sin seto es murete, y seto solo es seto", Paleta.elemento_en(Paleta.poner(v, c, "murete"), c) == "murete" and Paleta.elemento_en(Paleta.poner(v, c, "seto"), c) == "seto")
	var masp: String = Paleta.mover(asp, c, Vector2i(3, 3))
	_ok("mover la aspillera lleva el seto y la rendija", Paleta.elemento_en(masp, Vector2i(3, 3)) == "aspillera" and Paleta.elemento_en(masp, c) == "suelo"
		and Paleta.letra_en(masp, c) == "." and Paleta.piezas_en(masp, c).is_empty() and _malos(masp).is_empty(), str(_malos(masp)))
	var basp: String = Paleta.borrar(asp, c)
	_ok("borrar la aspillera quita las dos cosas", Paleta.letra_en(basp, c) == "." and Paleta.piezas_en(basp, c).is_empty())
	var a_seto: String = Paleta.poner(asp, c, "seto")
	_ok("un seto encima la sustituye: sin murete", Paleta.elemento_en(a_seto, c) == "seto" and Paleta.piezas_en(a_seto, c).is_empty())
	var a_murete: String = Paleta.poner(asp, c, "murete")
	_ok("un murete encima la sustituye: sin seto", Paleta.elemento_en(a_murete, c) == "murete" and Paleta.letra_en(a_murete, c) == "." and Paleta.piezas_en(a_murete, c).size() == 1)
	var abierta: String = Paleta._poner_letra(asp, c, ".")
	_ok("sin seto sigue siendo aspillera: cubre y no se pisa", Paleta.elemento_en(abierta, c) == "aspillera" and Paleta.cubre(abierta, c) and not Paleta.pisable(abierta, c))
	var mab: String = Paleta.mover(abierta, c, Vector2i(3, 3))
	_ok("mover una abierta no le pone seto", Paleta.elemento_en(mab, Vector2i(3, 3)) == "aspillera" and Paleta.letra_en(mab, Vector2i(3, 3)) == "." and Paleta.elemento_en(mab, c) == "suelo")
	var tapada: String = Paleta.poner(abierta, c, "aspillera")
	_ok("pintar aspillera sobre una abierta le devuelve el seto, sin doblar la pieza", Paleta.letra_en(tapada, c) == "z" and Paleta.piezas_en(tapada, c).size() == 1)
	var en_puesto: String = Paleta.alternar_puesto(Paleta.poner(v, c, "hondero"), Vector2i(3, 3))
	en_puesto = Paleta.poner(en_puesto, Vector2i(3, 3), "aspillera")
	_ok("aviso: un puesto sobre una aspillera dice que está ocupado", Paleta.avisos(en_puesto).any(func(a: String) -> bool: return a.contains("ocupado por una aspillera")), str(Paleta.avisos(en_puesto)))

	# Crecer y encoger.
	for lado in ["arriba", "abajo", "izquierda", "derecha"]:
		var t: String = Paleta.crecer(h, lado)
		var dt: Vector2i = Vector2i(1, 0) if lado == "izquierda" else (Vector2i(0, 1) if lado == "arriba" else Vector2i.ZERO)
		var tam: Vector2i = Vector2i(17, 8) + (Vector2i(1, 0) if lado == "izquierda" or lado == "derecha" else Vector2i(0, 1))
		var esperados: Array = ps0.map(func(q: Vector2i) -> Vector2i: return q + dt)
		_ok("crecer %s: tamaño, hondero, puestos y aspillera en su sitio" % lado, Paleta.tam(t) == tam and _pieza(t, "hondero")["c"] == ps0[0] + dt and _puestos(t) == esperados
			and Paleta.elemento_en(t, Vector2i(8, 2) + dt) == "aspillera" and Paleta.elemento_en(t, Vector2i(12, 2) + dt) == "parapeto" and _errores(t).is_empty(), "%s %s %s" % [Paleta.tam(t), str(_puestos(t)), str(_errores(t))])
		var vacio: Array = Paleta.contenido_de_linea(t, lado)
		_ok("crecer %s: la línea nueva está vacía y al quitarla vuelve el plano" % lado, vacio.is_empty() and Paleta.filas(Paleta.encoger(t, lado)) == Paleta.filas(h) and _puestos(Paleta.encoger(t, lado)) == ps0, str(vacio))
	_ok("encoger avisa de lo que se perdería", not Paleta.contenido_de_linea(h, "arriba").is_empty())
	var en: String = Paleta.encoger(h, "arriba")          # fuera la fila del hondero y sus puestos
	_ok("encoger con cosas: se van y el texto sigue valiendo", _pieza(en, "hondero").is_empty() and Paleta.tam(en) == Vector2i(17, 7) and _malos(en).is_empty(), str(_malos(en)))
	var peq: String = v
	for k in range(12):
		peq = Paleta.encoger(Paleta.encoger(peq, "derecha"), "abajo")
	_ok("hay un tamaño mínimo", Paleta.tam(peq) == Vector2i(Paleta.ANCHO_MIN, Paleta.ALTO_MIN), str(Paleta.tam(peq)))
	_ok("el estilo se guarda en `; bioma`", Paleta.estilo_de(Paleta.con_estilo(h, "ruinas")) == "ruinas" and Paleta.con_estilo(h, "ruinas").count("; bioma") == 1)


# --- 2. Reflejo, vista previa y exportación -----------------------------------------------------------------------------

func _reflejo() -> void:
	var h: String = Paleta.base_hondero("tmp_hondero")
	for espejo in [false, true]:
		var m: Dictionary = Generador.new().mapa_de_plantilla("tmp_hondero", {"texto": h, "espejo": espejo, "estilo": "bosque"})
		var cual: String = "reflejada" if espejo else "derecha"
		var info: Dictionary = m.get("plantilla", {})
		var bien: bool = String(info.get("error", "")) == "" and (m["errores"] as PackedStringArray).is_empty()
		_ok("base del hondero %s: cabe en la vista previa" % cual, bien and bool(info.get("espejo", false)) == espejo, str(info))
		if not bien:
			continue
		var c: Vector2i = Vector2i(-1, -1)
		for o in m["objetos"]:
			if String(o["tipo"]) == "hondero":
				c = o["c"]
		var linea: String = ""
		for l in m["lineas"]:
			if String(l).contains(" hondero "):
				linea = l
		var x0: Array = [13, 8, 3] if espejo else [3, 8, 13]          # los puestos en la plantilla (17 de ancho), en su orden
		var sitio: Vector2i = c - Vector2i(13 if espejo else 3, 1)
		var esperado: String = "puestos=%d,%d+%d,%d+%d,%d" % [sitio.x + x0[0], sitio.y + 1, sitio.x + x0[1], sitio.y + 1, sitio.x + x0[2], sitio.y + 1]
		if espejo:
			esperado = "puestos=%d,%d+%d,%d+%d,%d" % [sitio.x + 13, sitio.y + 1, sitio.x + 8, sitio.y + 1, sitio.x + 3, sitio.y + 1]
		var texto_mapa: String = "\n".join(PackedStringArray(m["lineas"]))
		var tronera: Vector2i = sitio + Vector2i(8, 2)
		_ok("base del hondero %s: la aspillera sale con su rendija" % cual, texto_mapa.contains(" decorado %d %d modelo=ss_wall_dmg_04_half_01" % [tronera.x, tronera.y]), texto_mapa)
		_ok("base del hondero %s: los puestos se trasladan%s" % [cual, " y se reflejan" if espejo else ""], c.x >= 0 and linea.contains(esperado), "%s · se esperaba %s" % [linea, esperado])
	var con_decorado: String = "; catalogo x\n; espejo si\n....\n; pieza d decorado 1 0 modelo=ss_wall_half_04 dx=-0.25\n"
	_ok("reflejar un decorado cambia `dx` de signo", Catalogo.reflejar_linea("; pieza d decorado 1 0 modelo=ss_wall_half_04 dx=-0.25", 4) == "; pieza d decorado 2 0 modelo=ss_wall_half_04 dx=0.25")
	var auto: Dictionary = Catalogo.leer_texto(con_decorado.replace("; espejo si\n", ""))
	_ok("sin `; espejo si`, un decorado sigue sin reflejarse solo (mapas de antes)", not Catalogo.se_puede_reflejar(auto))


# --- La lámina de una sala (sobre los datos, sin ventana) ---------------------------------------------------------------

func _lamina() -> void:
	var h: String = Paleta.poner(Paleta.poner(Paleta.base_hondero("tmp_hondero"), Vector2i(8, 6), "guerrero"), Vector2i(4, 4), "seto") + "; Ojo con el muro de la izquierda.\n"
	var e: Dictionary = Catalogo.leer_texto(h, "tmp_hondero")
	var d: Dictionary = Lamina.datos_sala(h)
	var quien: Array = (d["enemigos"] as Array).map(func(f: Dictionary) -> String: return "%d %s" % [f["n"], f["pid"]])
	_ok("lámina: es una sala, con sus enemigos contados", Lamina.es_sala(e) and quien == ["1 guerrero", "1 hondero"], str(quien))
	_ok("lámina: cobertura y otros, con sus nombres", (d["cobertura"] as Array).map(func(f: Dictionary) -> String: return f["pid"]) == ["seto", "parapeto", "murete", "aspillera"] and (d["otros"] as Array).size() == 1 and bool(d["puestos"]), str(d))
	var cuantas: Array = (d["cobertura"] as Array).map(func(f: Dictionary) -> int: return f["n"])
	_ok("lámina: la aspillera cuenta una vez, no como seto y murete", cuantas == [1, 8, 4, 1], str(d["cobertura"]))
	_ok("lámina: leyenda de la aspillera", String(Lamina.LEYENDA_COBERTURA.get("aspillera", "")) == "la tapa un seto; quemado, los hechizos pasan y ella no cabe")
	_ok("lámina: sale lo que se ha escrito a mano", d["notas"] == ["Ojo con el muro de la izquierda."], str(d["notas"]))
	_ok("lámina: se señala dónde empieza cada enemigo", Lamina.enemigos_en(h) == [["hondero", Vector2i(3, 1)], ["guerrero", Vector2i(8, 6)]], str(Lamina.enemigos_en(h)))
	_ok("lámina: el vigía no sale", h.contains(" vigia ") and not str(d).to_lower().contains("vig"))
	_ok("lámina: sin línea de runas", Lamina.linea_runas(e) == "")
	var normal: Dictionary = Catalogo.todos()["tres_brasas"]
	_ok("lámina: las demás siguen igual", not Lamina.es_sala(normal) and Lamina.linea_runas(normal).begins_with("Runas: "))
	_ok("aviso: un puesto sobre un cofre dice que está ocupado", Paleta.avisos(Paleta.alternar_puesto(h, Vector2i(8, 4))).any(func(a: String) -> bool: return a.contains("ocupado por un cofre")), str(Paleta.avisos(Paleta.alternar_puesto(h, Vector2i(8, 4)))))


# --- 3. El editor -------------------------------------------------------------------------------------------------------

func _editor() -> void:
	var carpeta_antes: String = Catalogo.carpeta
	var ui: Control = (load(ESCENA_UI) as PackedScene).instantiate()
	root.add_child(ui)
	await avanzar(3)
	if OS.get_cmdline_user_args().has("salas"):          # lo que hace tools\hacer_salas.cmd
		_ok("con `-- salas` la herramienta se abre ya en el modo de salas", (ui.get("_editor_pl") as Control).visible and ui.get("_editor_pl").salas.activo)
	ui.call("abrir_salas")
	await avanzar(2)
	var ed: Variant = ui.get("_editor_pl")
	var s: Variant = ed.salas
	_ok("abrir directo: el editor en modo salas con una sala nueva del hondero", ed.visible and s.activo and ed.nueva and String(ed.id).begins_with("sala_hondero") and not Paleta.honderos(ed.codigo.text).is_empty(), ed.id)
	_ok("se ve la paleta y la sala, no el texto ni el mapa", s.lienzo.visible and not ed.codigo.visible and not ed.vista.visible and ed.errores().is_empty(), str(ed.errores()))
	var original: String = ed.codigo.text
	var c := Vector2i(5, 4)
	var marcados: Array = []
	for pid in s._botones:
		s.elegir(pid)
		var on: Array = s._botones.keys().filter(func(k: Variant) -> bool: return (s._botones[k] as Button).button_pressed)
		if on != [pid]:
			marcados.append([pid, on])
	_ok("al elegir una herramienta queda marcado solo su botón", marcados.is_empty() and s._botones.size() > 20, str(marcados))
	s.elegir("guerrero")
	s.pulsar(c)
	s.soltar(c)
	_ok("clic pone", Paleta.elemento_en(ed.codigo.text, c) == "guerrero")
	s.deshacer()
	_ok("deshacer lo de ratón deja el texto exacto", ed.codigo.text == original)
	s.rehacer()
	_ok("rehacer", Paleta.elemento_en(ed.codigo.text, c) == "guerrero")
	var antes: String = ed.codigo.text
	s.elegir("muro")
	s.pulsar(Vector2i(4, 5))
	s.arrastrar(Vector2i(5, 5))
	s.arrastrar(Vector2i(6, 5))
	s.soltar(Vector2i(6, 5))
	_ok("arrastrar pinta", [4, 5, 6].all(func(x: int) -> bool: return Paleta.elemento_en(ed.codigo.text, Vector2i(x, 5)) == "muro"))
	_tecla_ui(s, KEY_Z, true)
	_ok("Ctrl+Z: el trazo entero es un paso", ed.codigo.text == antes)
	_tecla_ui(s, KEY_Y, true)
	_ok("Ctrl+Y lo repone", Paleta.elemento_en(ed.codigo.text, Vector2i(6, 5)) == "muro")
	s.elegir("mover")
	s.pulsar(c)
	s.arrastrar(Vector2i(7, 4))
	s.soltar(Vector2i(7, 4))
	_ok("«Mover»: arrastrar lleva el elemento", Paleta.elemento_en(ed.codigo.text, Vector2i(7, 4)) == "guerrero" and Paleta.elemento_en(ed.codigo.text, c) == "suelo")
	s.pulsar(Vector2i(7, 4))
	s.soltar(Vector2i(7, 4))
	_tecla_ui(s, KEY_DELETE, false)
	_ok("Supr quita lo elegido", Paleta.elemento_en(ed.codigo.text, Vector2i(7, 4)) == "suelo")
	s.elegir("puesto")
	s.pulsar(Vector2i(10, 4))
	s.soltar(Vector2i(10, 4))
	_ok("«Puesto» añade uno al hondero, con su aviso de cobertura", _puestos(ed.codigo.text).size() == 4 and Paleta.avisos(ed.codigo.text).size() > 0)
	s.pulsar(Vector2i(10, 4))
	s.soltar(Vector2i(10, 4))
	_ok("y lo quita", _puestos(ed.codigo.text).size() == 3)
	s.elegir("borrar")
	s.pulsar(Vector2i(8, 2))
	s.soltar(Vector2i(8, 2))
	_ok("«Borrar» quita el seto", Paleta.elemento_en(ed.codigo.text, Vector2i(8, 2)) == "suelo")
	s.deshacer()
	s.poner_estilo("ruinas")
	_ok("el selector de estilo escribe `; bioma`", Paleta.estilo_de(ed.codigo.text) == "ruinas" and ed.call("_opciones_estilo", {})["estilo"] == "ruinas")
	s.poner_estilo("bosque")

	# Ver en el mapa y probar.
	s._cb_mapa.button_pressed = true
	await avanzar(2)
	_ok("«Ver en el mapa»: la vista previa lo tiene", ed.vista.visible and String((ed.mapa.get("plantilla", {}) as Dictionary).get("error", "x")) == "" and String((ed.mapa["parametros"] as Dictionary)["estilo"]) == "bosque", str(ed.mapa.get("plantilla", {})))
	s._cb_mapa.button_pressed = false
	s._cb_texto.button_pressed = true
	_ok("«Ver el texto» enseña el texto de siempre", ed.codigo.visible)
	s._cb_texto.button_pressed = false

	# «Probar» sale con la cámara de juego.
	var pr: Dictionary = ed.preparar_prueba()
	_ok("«Probar» desde el modo de salas exporta con la cámara A", bool(pr["ok"]) and FileAccess.get_file_as_string(String(pr["escena"])).contains("camara_perspectiva_3d.gd"), str(pr.get("error", "")))
	ed.borrar_temporales()

	# Guardar, en una carpeta temporal.
	DirAccess.make_dir_recursive_absolute(DIR_TMP)
	var copias_antes: String = Catalogo.dir_copias
	Catalogo.carpeta = DIR_TMP
	Catalogo.dir_copias = DIR_TMP + "copias/"
	Catalogo.recargar()
	var r: String = ed.guardar()
	var e: Dictionary = Catalogo.todos().get(ed.id, {})
	_ok("se guarda como sala de combate que no se reparte sola", r == "" and Catalogo.es_combate(e) and bool(e.get("solo_mano", false)), r)
	_ok("la familia es la de combate", not e.is_empty() and (Catalogo.facetas(e)["familia"] as Array).has("enemigos/combate"))
	for f in DirAccess.get_files_at(DIR_TMP):
		DirAccess.remove_absolute(DIR_TMP + f)
	Catalogo.carpeta = carpeta_antes
	Catalogo.dir_copias = copias_antes
	Catalogo.recargar()

	ui.call("_editar_plantilla", "arqueros_a_cubierto")
	await avanzar(2)
	if ed.id != "arqueros_a_cubierto":
		ed.modo_salas(false)
		ed.abrir("arqueros_a_cubierto")
	_ok("el editor de siempre sigue: texto y pinceles, sin paleta", not s.activo and ed.codigo.visible and ed.vista.visible and not s.lienzo.visible and ed.codigo.text == Catalogo.texto_de("arqueros_a_cubierto"))
	ed.modo_salas(true)
	_ok("y se puede pasar al modo con el botón sin tocar el texto", s.lienzo.visible and ed.codigo.text == Catalogo.texto_de("arqueros_a_cubierto") and not ed.hay_cambios())
	ui.queue_free()
	await avanzar(3)


func _tecla_ui(s: Node, k: Key, ctrl: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.ctrl_pressed = ctrl
	ev.pressed = true
	s._unhandled_key_input(ev)


# --- 4. En el juego -----------------------------------------------------------------------------------------------------

func _juego() -> void:
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1600, 900)
	var h: String = Paleta.base_hondero("tmp_hondero")
	var m: Dictionary = Generador.new().mapa_de_plantilla("tmp_hondero", {"texto": h, "estilo": "bosque"})
	var sitio: Vector2i = Vector2i(-1, -1)
	for o in m["objetos"]:
		if String(o["tipo"]) == "hondero":
			sitio = (o["c"] as Vector2i) - Vector2i(3, 1)
	var par: Dictionary = (m["parametros"] as Dictionary).duplicate(true)
	par["nombre"] = NIVEL
	par["camara_a"] = true                              # la que pone «Probar» en el modo de salas
	m["parametros"] = par
	var res: Dictionary = Exportador.exportar(m)
	_ok("la base del hondero se exporta", bool(res["ok"]) and sitio.x >= 0, str(res.get("error", "")))
	if bool(res["ok"]) and sitio.x >= 0:
		await _jugar(sitio)
	for ruta in [Exportador.ruta_mapa(NIVEL), Exportador.ruta_escena(NIVEL)]:
		for f in [ruta, ruta + ".uid"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _hondero() -> Combate3D:
	for n in get_nodes_in_group("combate3d"):
		if not (n as Combate3D).muerto and not n.is_queued_for_deletion() and (n as Node).has_node("HonderoIA"):
			return n
	return null


func _buscar(n: Node, propiedad: String) -> Node:
	if propiedad in n:
		return n
	for h in n.get_children():
		var r: Node = _buscar(h, propiedad)
		if r != null:
			return r
	return null


## Avanza hasta `cond` o `tope` s sin dejar que ella muera.
func _esperar(cond: Callable, tope: float) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < tope:
		if cond.call():
			return true
		jugador.vida = 100.0
		await process_frame
	return cond.call()


func _jugar(sitio: Vector2i) -> void:
	await cargar(Exportador.ruta_escena(NIVEL), true)
	if lanzador == null:
		return
	lanzador.tinta = null
	var g: Combate3D = _hondero()
	_ok("en el juego nace el hondero", g != null)
	if g == null:
		return
	var ia: Node = g.get_node("HonderoIA")
	var puestos: Array = [sitio + Vector2i(3, 1), sitio + Vector2i(8, 1), sitio + Vector2i(13, 1)]
	_ok("con sus tres puestos, trasladados", Array(ia.puestos) == puestos, "%s / %s" % [str(ia.puestos), str(puestos)])
	_ok("cada puesto tiene cobertura que para el paso", puestos.all(func(p: Vector2i) -> bool: return ia.cubierto(p)), str(puestos.map(func(p: Vector2i) -> bool: return ia.cubierto(p))))
	var tronera: Vector2i = sitio + Vector2i(8, 2)
	_ok("la aspillera nace tapada: sólida y sin paso", Terreno3D.celda_solida(tronera, 0) and Terreno3D.bloqueada(tronera), "%s %s" % [Terreno3D.celda_solida(tronera, 0), Terreno3D.bloqueada(tronera)])
	var vg: Node = _buscar(maqueta, "originales")
	var cofre: Node = _buscar(maqueta, "reto_en")
	_ok("hay vigía y cofre", vg != null and cofre != null)
	if vg == null or cofre == null:
		return
	colocar_jugador(sitio + Vector2i(5, 5))          # el primer puesto a la vista: fuera de pantalla no tira (como el arquero)
	_ok("el vigía lo cuenta", await _esperar(func() -> bool: return (vg.get("vistos") as Array).has(g), 4.0), str((vg.get("vistos") as Array).size()))
	_ok("el cofre no está todavía", bool(cofre.get("es_oculto")))
	var visitados: Dictionary = {}
	var apunta: Callable = func() -> bool:
		if ia.fase == 0 or ia.fase == 1:
			visitados[ia.puesto] = true
		return ia.lanzadas >= 4 and visitados.size() >= 2
	var bien: bool = await _esperar(apunta, 40.0)
	_ok("tira piedras", ia.lanzadas >= 2, "%d piedras" % ia.lanzadas)
	_ok("y cambia de puesto, sin salirse de ellos", bien and visitados.keys().all(func(p: Vector2i) -> bool: return puestos.has(p)) and not g.saliendo, "visitados %s; último motivo «%s»; vigía salido %s" % [str(visitados.keys()), ia.ultimo_motivo, vg.get("_salido")])
	# Reintento: ella muere y el encuentro se repone.
	g.health -= 5.0                                   # la pelea ha empezado: es cuando el reintento repone
	await _esperar(func() -> bool: return bool(vg.get("empezado")), 3.0)
	var cambios: Dictionary = vg.call("reiniciar", maqueta as Node3D, jugador as Jugador3D, lanzador)
	await avanzar(5)
	g = _hondero()
	_ok("al reintentar vuelve siendo hondero, con sus puestos", not cambios.is_empty() and g != null and Array(g.get_node("HonderoIA").puestos) == puestos and g.nombre == "Goblin hondero", "%d repuestos" % cambios.size())
	if g == null:
		return
	await _esperar(func() -> bool: return (vg.get("vistos") as Array).has(g), 4.0)
	g.health = 0.0
	g._morir()
	_ok("derrotado: el vigía cierra el encuentro", await _esperar(func() -> bool: return bool(vg.get("completo")), 6.0))
	_ok("y el cofre aparece", await _esperar(func() -> bool: return not bool(cofre.get("es_oculto")), 4.0))

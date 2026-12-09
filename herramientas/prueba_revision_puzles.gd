extends "res://herramientas/escenario_base.gd"
## Prueba del panel de revisión de puzles en el juego (8/12/2026): `escenas/revision_puzles.gd` + los cambios de `escenas/atajos_playtest.gd`.
## Carga PruebaPtLineaCueva (2 salas), redirige las revisiones a user://prueba_revisiones.jsonl y recorre: Intro abre y pausa, guardar sin decisión /
## «a cambiar» sin comentario falla, guardar bien escribe la línea, la lista marca ✎, Esc no escribe, Intro con el árbol pausado no abre y Alt+0
## (`siguiente_pendiente`) salta a la siguiente sala sin revisar. Al final (15-17), `tools/validacion_puzles.py importar` sobre copias de la hoja y el catálogo.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_revision_puzles.gd
## La captura real de pantalla NO se prueba aquí (en headless no hay imagen): se comprueba que se sigue sin ella y que el campo `captura` queda vacío.

const RUTA_PRUEBA: String = "user://prueba_revisiones.jsonl"
const CARPETA_PRUEBA: String = "user://prueba_revisiones_png"


func _escenario() -> void:
	_limpiar()
	await cargar("res://escenas/PruebaPtLineaCueva.tscn")
	var at: AtajosPlaytest = maqueta.get_node_or_null("AtajosPlaytest") as AtajosPlaytest
	_ok("1 la escena trae AtajosPlaytest con 2 salas", at != null and at.salas.size() == 2, "salas=%d" % (at.salas.size() if at != null else -1))
	if at == null or at.revision == null:
		_ok("1 AtajosPlaytest crea el RevisionPuzles", false)
		return
	var rev: RevisionPuzles = at.revision
	rev.ruta_revisiones = RUTA_PRUEBA
	rev.carpeta_capturas = CARPETA_PRUEBA
	at.refrescar_estados()
	var id1: String = String(at.salas[0]["nombre"]).trim_prefix("pt_")
	var id2: String = String(at.salas[1]["nombre"]).trim_prefix("pt_")

	# --- Intro abre y pausa
	_ok("2 ir_a(1) lleva a la sala 1", at.ir_a(1))
	await avanzar(3)
	_ok("2 la sala actual es la 1", int(at.sala_actual().get("n", -1)) == 1)
	_tecla_pulsada(KEY_ENTER)
	await avanzar(3)
	_ok("3 Intro (evento simulado) abre el panel", rev.esta_abierto())
	_ok("3 y pausa el árbol", paused)
	var cab: String = rev._cab.text
	_ok("3 la cabecera dice el número, el título y el id", cab.begins_with("1. ") and cab.ends_with(id1), cab)
	_ok("3 el estado actual sale del .txt", rev._estado.text.begins_with("Estado actual: "), rev._estado.text.replace("\n", " / "))

	# --- validaciones
	_ok("4 guardar sin decisión -> false", not rev.guardar() and rev.esta_abierto())
	_ok("4 ... con aviso en el panel", rev._mensaje.text != "")
	_tecla_pulsada(KEY_2)
	await avanzar(2)
	_ok("5 la tecla 2 elige «A cambiar»", rev._decision == "cambiar")
	_ok("5 «a cambiar» sin comentario -> false", not rev.guardar() and rev.esta_abierto())
	_ok("5 sin escribir nada en el jsonl", _lineas().size() == 0)
	# 8/12 (Pablo: «M e I no escriben»): las letras que son teclas del juego (M = mapa, I = mochila, J = misiones) escriben en la caja y no abren menús.
	_ok("5b la caja de comentario tiene el foco", rev._caja.has_focus())
	for c in "mi mapa":
		_letra(c)
	await avanzar(2)
	_ok("5b «mi mapa» se escribe entero (M, I, A, P)", rev._caja.text == "mi mapa", "«%s»" % rev._caja.text)
	var menu: Node = find_child_any("MenuPestanas")
	_ok("5b y no se abre el libro ni la bolsa", menu == null or not bool(menu.get("abierta")), str(menu))
	_ok("5b el panel sigue abierto", rev.esta_abierto())
	# 8/12 (Pablo: «revisa si hay más teclas que den error»): TODAS las letras, números, la ñ, los acentos y los signos de un comentario normal.
	var muestra: String = "abcdefghijklmnopqrstuvwxyz ñ áéíóú ü 0123456789 ABCDEFGHIJKLMNOPQRSTUVWXYZ Ñ .,;:¿?¡!()-_'\"/+*=<>@#%&"
	rev._caja.text = ""
	for c in muestra:
		_letra(c)
	await avanzar(2)
	var faltan: String = ""
	var escrito: String = rev._caja.text
	for i in range(muestra.length()):
		if not escrito.contains(muestra[i]) and not faltan.contains(muestra[i]):
			faltan += muestra[i]
	print("escrito: «%s»" % escrito)
	_ok("5c se escriben todas las letras, números y signos", escrito == muestra, "faltan: «%s»" % faltan)
	_ok("5c y el panel sigue abierto (ninguna tecla lo cierra ni guarda)", rev.esta_abierto())
	_ok("5c y no se abre ningún menú", menu == null or not bool(menu.get("abierta")))
	# Las teclas de editar (no escriben carácter): borrar, Supr, Intro (salto de línea), flechas, Inicio/Fin, Ctrl+Z.
	rev._caja.text = ""
	for c in "hola":
		_letra(c)
	for t in [KEY_BACKSPACE, KEY_ENTER, KEY_HOME, KEY_RIGHT]:
		_tecla_editar(t)
	_letra("X")
	_tecla_editar(KEY_END)
	_tecla_editar(KEY_LEFT)
	_tecla_editar(KEY_DELETE)
	_tecla_editar(KEY_UP)
	_letra("1")
	await avanzar(2)
	var tras: String = rev._caja.text
	print("tras editar: «%s»" % tras.replace("\n", "⏎"))
	# hola →(borrar) hol →(Intro) hol⏎| →(Inicio, →: nada más) →X hol⏎X →(Fin, ←) hol⏎|X →(Supr) hol⏎ →(↑) |hol⏎ →1 1hol⏎
	_ok("5d borrar, Supr, Intro, flechas e Inicio/Fin funcionan en la caja", tras == "1hol\n", tras.replace("\n", "⏎"))
	_ok("5d Intro en la caja hace salto de línea y no guarda", rev.esta_abierto())
	_tecla_editar(KEY_Z, true)
	await avanzar(1)
	_ok("5d Ctrl+Z deshace", rev._caja.text != tras, rev._caja.text.replace("\n", "⏎"))
	rev.poner_comentario("Las raíces tardan demasiado")
	_ok("6 «a cambiar» con comentario -> true", rev.guardar())
	_ok("6 cierra el panel y despausa", not rev.esta_abierto() and not paused)
	var ls: Array = _lineas()
	_ok("7 una línea en el jsonl", ls.size() == 1, str(ls.size()))
	if ls.size() == 1:
		var d: Dictionary = ls[0]
		_ok("7 campos: puzle, sala, nivel, decisión, comentario", String(d.get("puzle", "")) == id1 and int(d.get("sala", 0)) == 1 and String(d.get("nivel", "")) == "PtLineaCueva"
			and String(d.get("decision", "")) == "cambiar" and String(d.get("comentario", "")) == "Las raíces tardan demasiado", JSON.stringify(d))
		_ok("7 fecha, título, celda y captura presentes", String(d.get("fecha", "")).length() == 19 and String(d.get("titulo", "")) != "" and (d.get("celda", []) as Array).size() == 2
			and d.has("captura"), JSON.stringify(d))
		_ok("7 la celda es la de la jugadora", int(d["celda"][0]) == celda_jugador().x and int(d["celda"][1]) == celda_jugador().y, str(d["celda"]))
	_ok("7 el diario de PlayLog recoge revision_puzle", eventos("revision_puzle").size() >= 1)

	# --- la lista de salas
	at._pintar()
	var lineas_lista: PackedStringArray = at._hud.text.split("\n")
	_ok("8 la cabecera de la lista dice Intro y Alt+0", lineas_lista[0].contains("Intro = revisar") and lineas_lista[0].contains("Alt+0 = siguiente pendiente"), lineas_lista[0])
	_ok("8 la sala 1 lleva ✎", at.estado_de(at.salas[0]) == "ajustes" and lineas_lista[1].contains("✎"), lineas_lista[1])
	var est2: String = String(RevisionPuzles.leer_plantilla(id2)["estado"])
	_ok("8 la sala 2 sigue como su .txt (✎ solo si su plantilla está «a cambiar»)", lineas_lista[2].contains("✎") == (est2 == "ajustes"), "%s · %s" % [est2, lineas_lista[2]])

	# --- Esc cancela
	_tecla_pulsada(KEY_ENTER)
	await avanzar(3)
	_ok("9 Intro vuelve a abrir", rev.esta_abierto())
	_ok("9 la cabecera enseña la revisión sin pasar a la hoja", rev._estado.text.contains("Revisión sin pasar a la hoja: A cambiar · Las raíces tardan demasiado"), rev._estado.text.replace("\n", " / "))
	rev.elegir("aceptado")
	_tecla_pulsada(KEY_ESCAPE)
	await avanzar(2)
	_ok("9 Esc cierra sin guardar y despausa", not rev.esta_abierto() and not paused)
	_ok("9 sin línea nueva", _lineas().size() == 1)

	# --- con otro menú pausando, Intro no abre
	paused = true
	_tecla_pulsada(KEY_ENTER)
	await avanzar(3)
	_ok("10 con el árbol pausado por otro menú, Intro no abre", not rev.esta_abierto())
	paused = false

	# --- Alt+0: siguiente pendiente
	_ok("11 siguiente_pendiente desde la 1 (a cambiar) va a la 2 (pendiente)", at.siguiente_pendiente())
	await avanzar(3)
	_ok("11 ... y la jugadora está en la sala 2", int(at.sala_actual().get("n", -1)) == 2, str(at.sala_actual().get("n", -1)))
	_tecla_pulsada(KEY_ENTER)
	await avanzar(3)
	rev.elegir("aceptado")
	_ok("12 guardar «aceptado» sin comentario -> true", rev.guardar())
	_ok("12 la sala 2 lleva ✔", at.estado_de(at.salas[1]) == "aceptado")
	_ok("12 desde la 2 da la vuelta y va a la 1 (a cambiar)", at.siguiente_pendiente())
	await avanzar(3)
	_ok("12 ... la jugadora está en la sala 1", int(at.sala_actual().get("n", -1)) == 1)
	_tecla_pulsada(KEY_ENTER)
	await avanzar(3)
	rev.elegir("rechazado")
	_ok("13 guardar «rechazado» -> true", rev.guardar())
	_ok("13 sin salas por revisar, siguiente_pendiente -> false", not at.siguiente_pendiente())
	_ok("13 tres líneas en el jsonl", _lineas().size() == 3, str(_lineas().size()))

	# --- ya importadas no tapan el estado del .txt
	var f: FileAccess = FileAccess.open("user://revisiones_importadas.txt", FileAccess.WRITE)
	for d2 in _lineas():
		f.store_line("%s|%s" % [d2["fecha"], d2["puzle"]])
	f.close()
	at.refrescar_estados()
	_ok("14 con todo importado, el estado vuelve al del .txt", at.estado_de(at.salas[0]) == String(RevisionPuzles.leer_plantilla(id1)["estado"])
		and at.estado_de(at.salas[1]) == String(RevisionPuzles.leer_plantilla(id2)["estado"]))
	_limpiar()
	_importar()


## 15-17 · `tools/validacion_puzles.py importar` sobre COPIAS de la hoja y del catálogo (nunca los de verdad): pasa las tres decisiones a la hoja y a
## sus .txt, y NINGUNA otra plantilla cambia (8/12: las salas cb_* aceptadas en su .txt pero vacías en la hoja no deben volver a «pendiente»).
func _importar() -> void:
	var tmp: String = ProjectSettings.globalize_path("user://prueba_revision_importar")
	var cat_tmp: String = tmp + "/catalogo"
	DirAccess.make_dir_recursive_absolute(cat_tmp)
	for f in DirAccess.get_files_at(tmp):
		DirAccess.remove_absolute(tmp + "/" + f)
	for f in DirAccess.get_files_at(cat_tmp):
		DirAccess.remove_absolute(cat_tmp + "/" + f)
	var cat_real: String = ProjectSettings.globalize_path("res://herramientas/generador_mapas/catalogo/")
	var archivos: PackedStringArray = DirAccess.get_files_at(cat_real)
	for f in archivos:
		if String(f).ends_with(".txt"):
			DirAccess.copy_absolute(cat_real + f, cat_tmp + "/" + f)
	var hoja: String = tmp + "/hoja.xlsx"
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://docs/BD_INTERACTUABLES.xlsx"), hoja)
	var rev: String = tmp + "/revisiones.jsonl"
	var decisiones: Array = [["haz_fila_braseros", "aceptado", ""], ["muro_fuego_raices", "cambiar", "Falta pista\nsegunda línea"], ["braseros_orden", "rechazado", "Confuso"]]
	var fr: FileAccess = FileAccess.open(rev, FileAccess.WRITE)
	for k in decisiones.size():
		fr.store_line(JSON.stringify({"fecha": "2026-12-08 10:0%d:00" % k, "puzle": decisiones[k][0], "decision": decisiones[k][1], "comentario": decisiones[k][2], "captura": ""}))
	fr.close()
	var orden: Array = [ProjectSettings.globalize_path("res://tools/validacion_puzles.py"), "importar", "--hoja", hoja, "--catalogo", cat_tmp, "--revisiones", rev]
	var salida: Array = []
	var c: int = OS.execute("python", ["-X", "utf8"] + orden, salida, true)
	var dicho: String = "\n".join(PackedStringArray(salida))
	_ok("15 importar corre sobre la copia e importa 3", c == 0 and dicho.contains("3 revisiones importadas") and dicho.contains("A cambiar (1)"), dicho)
	var esperado: Dictionary = {"haz_fila_braseros": ["; validacion aceptado"], "muro_fuego_raices": ["; validacion ajustes", "; nota_playtest Falta pista", "; nota_playtest segunda línea"],
		"braseros_orden": ["; validacion rechazado", "; nota_playtest Confuso"]}
	var otros: PackedStringArray = PackedStringArray()
	for f in archivos:
		if not String(f).ends_with(".txt"):
			continue
		var id: String = String(f).get_basename()
		var viejo: String = FileAccess.get_file_as_string(cat_real + f)
		var nuevo: String = FileAccess.get_file_as_string(cat_tmp + "/" + f)
		if esperado.has(id):
			var lineas: Array = Array(nuevo.split("\n")).filter(func(l: String) -> bool: return l.begins_with("; validacion") or l.begins_with("; nota_playtest"))
			_ok("16 %s: %s" % [id, " / ".join(esperado[id])], lineas == esperado[id], str(lineas))
		elif nuevo != viejo:
			otros.append(id)
	_ok("16 ninguna otra plantilla cambia, tampoco las cb_* (%d comparadas)" % archivos.size(), otros.is_empty(), ", ".join(otros))
	# La hoja copia: decisión, nota y verificado de las tres filas.
	var py: String = tmp + "/leer.py"
	var fpy: FileAccess = FileAccess.open(py, FileAccess.WRITE)
	fpy.store_string("import openpyxl, sys\nws = openpyxl.load_workbook(sys.argv[1])['Puzzles']\ncol = {str(c.value): i for i, c in enumerate(ws[1])}\n" +
		"for r in ws.iter_rows(values_only=True):\n    if r[0] in ('cat_haz_fila_braseros', 'cat_muro_fuego_raices', 'cat_braseros_orden'):\n" +
		"        print('%s|%s|%s|%s' % (r[0], r[col['decision_pablo']], ascii(r[col['nota_pablo']]), r[col['verificado']]))\n")   # ascii(): OS.execute lee la salida sin UTF-8
	fpy.close()
	salida = []
	OS.execute("python", ["-X", "utf8", py, hoja], salida, true)
	var hoja_dice: String = "\n".join(PackedStringArray(salida))
	_ok("16 hoja: Aceptar / vacía + nota / Rechazar, y «Pablo (visto)»", hoja_dice.contains("cat_haz_fila_braseros|Aceptar|None|Pablo (visto)")
		and hoja_dice.contains("cat_muro_fuego_raices|None|'Falta pista\\nsegunda l\\xednea'|Pablo (visto)") and hoja_dice.contains("cat_braseros_orden|Rechazar|'Confuso'|Pablo (visto)"), hoja_dice)
	salida = []
	OS.execute("python", ["-X", "utf8"] + orden, salida, true)
	_ok("17 importar otra vez no importa nada", "\n".join(PackedStringArray(salida)).contains("Nada nuevo que importar"), "\n".join(PackedStringArray(salida)))
	_ok("17 las importadas se anotan junto al jsonl de prueba", FileAccess.file_exists(tmp + "/revisiones_importadas.txt"))


func _tecla_pulsada(tecla: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = tecla
		ev.physical_keycode = tecla
		ev.pressed = p
		Input.parse_input_event(ev)


## Una letra tal y como la manda el teclado: con su tecla y su carácter.
func _letra(c: String) -> void:
	var tecla: Key = KEY_SPACE if c == " " else OS.find_keycode_from_string(c.to_upper())
	if tecla == KEY_NONE:
		tecla = c.to_upper().unicode_at(0) as Key            # lo que manda Godot para las teclas sin nombre (ñ, ¡, ¿…): su carácter
	var mayus: bool = c != c.to_lower()
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = tecla
		ev.physical_keycode = tecla
		ev.unicode = c.unicode_at(0) if p else 0
		ev.shift_pressed = mayus
		ev.pressed = p
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func _tecla_editar(tecla: Key, ctrl: bool = false) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = tecla
		ev.physical_keycode = tecla
		ev.ctrl_pressed = ctrl
		ev.unicode = (tecla if tecla == KEY_Z and not ctrl else 0)
		ev.pressed = p
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func find_child_any(nombre: String) -> Node:
	for n in root.find_children("*", "", true, false):
		if String(n.name) == nombre or (n.get_script() != null and String((n.get_script() as Script).resource_path).get_file().get_basename() == "menu_pestanas"):
			return n
	return null


func _lineas() -> Array:
	var res: Array = []
	if not FileAccess.file_exists(RUTA_PRUEBA):
		return res
	for l in FileAccess.get_file_as_string(RUTA_PRUEBA).split("\n"):
		if String(l).strip_edges() != "":
			res.append(JSON.parse_string(l))
	return res


func _limpiar() -> void:
	for r in [RUTA_PRUEBA, "user://revisiones_importadas.txt"]:
		if FileAccess.file_exists(r):
			DirAccess.remove_absolute(r)
	if DirAccess.dir_exists_absolute(CARPETA_PRUEBA):
		for f in DirAccess.get_files_at(CARPETA_PRUEBA):
			DirAccess.remove_absolute(CARPETA_PRUEBA + "/" + f)
		DirAccess.remove_absolute(CARPETA_PRUEBA)

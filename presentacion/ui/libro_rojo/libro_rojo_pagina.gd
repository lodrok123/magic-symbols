# LibroRojo, capa 2 de 10: la página y sus runas: catálogo y fichas, sellos, huecos, anidación, destino elegido y orden de los glifos.
extends "res://presentacion/ui/libro_rojo/libro_rojo_datos.gd"

## 8/12/2026 (Pablo: «barrera va a dejar de usarse»): en la demo el catálogo no enseña los glifos que la demo ya no entrega (`Repertoire.GLIFOS_FUERA_DE_DEMO`:
## barrera y altura, interruptor `DEMO_SIN_BARRERA_NI_ALTURA` del 28/11). En el lab (fuera de la demo) se ve todo, porque su código sigue vivo.
## 26/12/2026: lo que no tiene trazo no se enseña en ningún libro (la barrera, desde que el rombo es de Posición: `_con_trazo`).
func familia_catalogo(familia: Array) -> Array:
	var dibujables: Array = _con_trazo(familia)
	if not modo_demo or not Repertoire.DEMO_SIN_BARRERA_NI_ALTURA:
		return dibujables
	return dibujables.filter(func(g: Variant) -> bool: return not Repertoire.GLIFOS_FUERA_DE_DEMO.has(String(g)))

func _con_trazo(familia: Array) -> Array:
	return familia.filter(func(g: Variant) -> bool: return TrazosRectos.tiene_trazo(String(g), FAMILIA_SELLOS.has(String(g))))

## Los textos de la ficha (frase, con qué vale, verbo) viven en `FichasGlifo` (23/11): son PROVISIONALES y los decide Pablo. Aquí solo van estos dos envoltorios.
## `ficha_de` devuelve [frase (una sola, la misma de la lámina), con qué vale].
static func ficha_de(id: String) -> Array:
	return [FichasGlifo.frase(id), FichasGlifo.bases(id)]

## El nombre-verbo de una runa (las notas y el catálogo); un id sin ficha se devuelve igual.
static func verbo_de(id: String) -> String:
	return FichasGlifo.verbo(id)

func caster() -> Grimorio:
	return get_tree().get_first_node_in_group("spellcaster") as Grimorio if is_inside_tree() else null


# ---------------------------------------------------------------------------------------------------------------------
#  Abrir y cerrar
# ---------------------------------------------------------------------------------------------------------------------

## ¿Lo monta el lanzador en un nivel (con `accion_abrir`) y no el lab?
func en_juego() -> bool:
	return accion_abrir != ""

## La hoja de las notas que toca según el destino: núcleo → sellos, hueco → glifos, enlace (condición) → unión.
func tab_notas() -> String:
	if destino == "condicion":
		return "union"
	return "sellos" if familia_esperada() == "sello" else "glifos"

## Lo que el personaje tiene apuntado en una hoja: los símbolos conocidos de esa familia, en el orden de la familia.
## 22/12/2026: los glifos salen agrupados por categoría (`grupos_de_tab`), así que esta lista ya va en ese orden: Forma · Lugar · Viaje · Tiempo · Eco.
func ids_de_tab(tab: String) -> Array:
	var salida: Array = []
	for g in grupos_de_tab(tab):
		salida.append_array(g[1] as Array)
	return salida

## 22/12/2026 (Pablo: «una sola forma por hechizo»; categorías de `Sigils.CATEGORIAS`): lo que se apunta en una hoja, agrupado como [[rótulo, [ids]], …]. Sellos: un solo grupo sin
## rótulo. Glifos: una categoría por grupo, en el orden de la tabla, y sin las categorías donde no se conoce nada; lo que la tabla no clasifica va al final bajo «Otros» (hoy nada: la barrera ya no tiene trazo).
## `completo` = también los que faltan de cada categoría con algo conocido (el catálogo los enseña con candado).
func grupos_de_tab(tab: String, completo: bool = false) -> Array:
	if tab == "sellos":
		var sellos: Array = FAMILIA_SELLOS.filter(func(id: Variant) -> bool: return conocido(String(id)))
		return [["", sellos]] if not sellos.is_empty() else []
	if tab != "glifos":
		return []
	var fuente: Array = familia_catalogo(FAMILIA_FORMA + FAMILIA_POTENCIA)
	var tabla: Array = []
	for c in Sigils.CATEGORIAS:
		tabla.append([String(c["titulo"]), c["glifos"]])
	tabla.append(["Otros", fuente.filter(func(id: Variant) -> bool: return Sigils.categoria_de(String(id)) == "")])
	var salida: Array = []
	for c in tabla:
		var ids: Array = (c[1] as Array).filter(func(id: Variant) -> bool: return fuente.has(String(id)))
		var conocidos: Array = ids.filter(func(id: Variant) -> bool: return conocido(String(id)))
		if conocidos.is_empty():
			continue
		salida.append([String(c[0]), ids if completo else conocidos])
	return salida

## Las hojas de las notas [id, título] en el orden de las pestañas. En la demo no hay hoja «Unión» (no hay reacciones ni anidación).
func hojas_notas() -> Array:
	var salida: Array = [["sellos", "Sellos"]]
	if not modo_demo:
		salida.append(["union", "Unión"])
	salida.append(["glifos", "Glifos"])
	if not Repertoire.recordados.is_empty():
		salida.append(["tuyos", "Tus hechizos"])
	return salida

## Lo que puede llegar a tener el personaje en una hoja: todo el catálogo en el lab; en la demo solo lo que la demo entrega (3 sellos y sus glifos), para que el
## «N por descubrir» no cuente viento, rayo, hielo ni glifos que la demo no da.
func universo_de_tab(tab: String) -> Array:
	var fuente: Array = _con_trazo(FAMILIA_SELLOS if tab == "sellos" else (FAMILIA_FORMA + FAMILIA_POTENCIA if tab == "glifos" else []))
	if not modo_demo:
		return fuente
	var permitidos: Array = UNIVERSO_DEMO_SELLOS if tab == "sellos" else UNIVERSO_DEMO_GLIFOS
	return fuente.filter(func(id: Variant) -> bool: return permitidos.has(String(id)))

func por_descubrir(tab: String) -> int:
	var n: int = 0
	for id in universo_de_tab(tab):
		if not conocido(String(id)):
			n += 1
	return n

func _ficha() -> Dictionary:
	var c: Grimorio = caster()
	if c == null or c.pages.is_empty():
		return {}
	return c.pages[c.page]

func _pagina_tiene_dos_sellos() -> bool:
	var f: Dictionary = _ficha()
	return not f.is_empty() and int(f.get("element2", Runes.Type.NONE)) != Runes.Type.NONE

## El glifo de cada hueco abierto: [{i, nombre}] con nombre "" si está vacío. Un glifo cuyo sector no es de la corona (una página del libro «bosque») ocupa el primer hueco libre.
func glifos_en_huecos() -> Array:
	var n: int = Grimorio.huecos_abiertos()
	var salida: Array = []
	for i in range(n):
		salida.append({"i": i, "nombre": ""})
	var f: Dictionary = _ficha()
	if f.is_empty():
		return salida
	var sueltos: Array = []
	for comp in (f["components"] as Array):
		var sig: Array = comp["sigils"]
		if sig.is_empty():
			continue
		var puesto: bool = false
		for i in range(n):
			if (comp["direction"] as Vector2).is_equal_approx(Grimorio.dir_corona(i)) and String(salida[i]["nombre"]) == "":
				salida[i]["nombre"] = String(sig[0])
				salida[i]["dir"] = comp["direction"]
				puesto = true
				break
		if not puesto:
			sueltos.append([String(sig[0]), comp["direction"]])
	for s in sueltos:
		for i in range(n):
			if String(salida[i]["nombre"]) == "":
				salida[i]["nombre"] = s[0]
				salida[i]["dir"] = s[1]
				break
	return salida

func n_glifos_principal() -> int:
	var n: int = 0
	for g in glifos_en_huecos():
		if String(g["nombre"]) != "":
			n += 1
	return n


# --- Anidación: el hijo vive en la página (`hijo` = {elemento, glifos[6]}, `condicion`), lo guarda el Grimorio como `nombre` y `elemento2` ---

func hijo() -> Dictionary:
	var f: Dictionary = _ficha()
	if f.is_empty():
		return {}
	if not (f.get("hijo") is Dictionary):
		f["hijo"] = {"elemento": "", "glifos": ["", "", "", "", "", ""]}
	var h: Dictionary = f["hijo"]
	if not (h.get("glifos") is Array) or (h["glifos"] as Array).size() < Grimorio.CORONA_ANGULOS.size():
		var gs: Array = ["", "", "", "", "", ""]
		for k in range(mini((h.get("glifos", []) as Array).size(), gs.size())):
			gs[k] = String(h["glifos"][k])
		h["glifos"] = gs
	return h

func n_glifos_hijo() -> int:
	var n: int = 0
	for g in (hijo().get("glifos", []) as Array):
		if String(g) != "":
			n += 1
	return n

## El tope compartido de la anidación: 6 glifos EN TOTAL entre principal e hijo (los huecos que tenga la página).
func tope_total() -> int:
	return Grimorio.huecos_abiertos()

func n_glifos_total() -> int:
	return n_glifos_principal() + n_glifos_hijo()

func condicion() -> String:
	var f: Dictionary = _ficha()
	return String(f.get("condicion", "al_impactar")) if not f.is_empty() else "al_impactar"

func texto_condicion(id: String = "") -> String:
	var c: String = condicion() if id == "" else id
	for par in CONDICIONES:
		if String(par[0]) == c:
			return String(par[1])
	return c

func siguiente_condicion() -> void:
	var f: Dictionary = _ficha()
	if f.is_empty():
		return
	var i: int = 0
	for k in range(CONDICIONES.size()):
		if String(CONDICIONES[k][0]) == condicion():
			i = k
	f["condicion"] = String(CONDICIONES[(i + 1) % CONDICIONES.size()][0])
	_guardar_pagina()

func _guardar_pagina() -> void:
	var c: Grimorio = caster()
	if c != null:
		c.volcar_paginas()
	queue_redraw()

func _foto_pagina() -> String:
	var f: Dictionary = _ficha()
	return "" if f.is_empty() else "%s|%s|%s" % [str(f["element"]), str(f.get("element2", 0)), str(f["components"])]

func sector_de_destino() -> Vector2:
	if destino.begins_with("hueco:"):
		return Grimorio.dir_corona(int(destino.substr(6)))
	return Vector2.ZERO

func elegir_destino(d: String) -> void:
	if modo_demo and (d == "nucleo2" or d == "condicion" or d.begins_with("hijo_")):
		return                                   # la demo no combina sellos ni anida
	destino = d
	_borrar_trazo()
	queue_redraw()

## Quita lo dibujado y lo que se decía de ello.
func _borrar_trazo() -> void:
	_trazos.clear()
	_trazo_rechazado = false
	_explicacion = {}
	aviso = ""

func es_destino_hijo() -> bool:
	return destino.begins_with("hijo_")

## Lo que se espera dibujar: «sello» en los núcleos, «glifo» en los huecos, «» en la condición (se elige con clic, no se dibuja).
func familia_esperada() -> String:
	if destino == "condicion":
		return ""
	return "glifo" if destino.begins_with("hueco:") or destino.begins_with("hijo_hueco:") else "sello"

## 29/12/2026: la cabecera de la página izquierda dice qué HACER. En la anidación y al combinar, la de antes.
func titulo_trazado() -> String:
	var fam: String = familia_esperada()
	if fam == "":
		return texto_destino()
	if not RELLENO_INTELIGENTE or ver_anidacion or not (destino == "nucleo" or destino.begins_with("hueco:")):
		return "%s · dibuja un %s" % [texto_destino(), fam]
	if destino == "nucleo":
		return "Dibuja el sello" if _simbolo_actual_de("nucleo") == "" else "Sello escrito · dibuja otro para cambiarlo"
	var i: int = int(destino.substr(6))
	if _simbolo_actual_de(destino) != "":
		return "Hueco %d ocupado · clic derecho lo borra" % (i + 1)
	return "Dibuja un glifo · hueco %d de %d" % [i + 1, Grimorio.huecos_abiertos()]

## Qué círculo y qué hueco se rellena, para la cabecera de la página izquierda.
func texto_destino() -> String:
	var circulo: String = ""
	if ver_anidacion:
		circulo = "Hijo · " if es_destino_hijo() else "Principal · "
	match destino:
		"nucleo":
			return circulo + "sello"
		"nucleo2":
			return "Segundo sello (se combina)"
		"hijo_nucleo":
			return circulo + "sello"
		"condicion":
			return "Condición: %s (clic en el rombo para cambiarla)" % texto_condicion()
	if destino.begins_with("hijo_hueco:"):
		return circulo + "hueco %d" % (int(destino.substr(11)) + 1)
	if destino.begins_with("hueco:"):
		return circulo + "hueco %d" % (int(destino.substr(6)) + 1)
	return destino


# ---------------------------------------------------------------------------------------------------------------------
#  El gesto: se dibuja a la izquierda, se rectifica a la escala de la zona y se reconoce
# ---------------------------------------------------------------------------------------------------------------------

## Las entradas de un vocabulario de `TrazosRectos` que la jugadora ya tiene.
static func conocidos_de(voc: Dictionary) -> Array:
	return voc.keys().filter(func(n: Variant) -> bool: return conocido(String(n)))

## La chuleta mínima: los últimos 4 símbolos escritos o practicados (el más reciente primero). Se guarda el id del repertorio (linea_x → linea).
func anotar_reciente(simbolo: String) -> void:
	if simbolo == "":
		return
	var id: String = simbolo if GestureLibrary.ELEMENTS.has(simbolo) else Sigils.repertorio_de(simbolo)
	recientes.erase(id)
	recientes.push_front(id)
	while recientes.size() > 4:
		recientes.pop_back()

## ¿Se tiene ya este símbolo? (sello o glifo activo; `altura` también vale como `levitacion`).
static func conocido(id: String) -> bool:
	if FAMILIA_SELLOS.has(id) or GestureLibrary.ELEMENTS.has(id):
		return Repertoire.element_active(id)
	return Repertoire.sigil_active(id) or (id == "altura" and Repertoire.sigil_active("levitacion"))

## Lo que ahora hay escrito en el destino: el nombre del elemento (núcleos) o del glifo (hueco).
func _simbolo_en_destino() -> String:
	var c: Grimorio = caster()
	var f: Dictionary = _ficha()
	if c == null or f.is_empty():
		return ""
	if destino == "nucleo":
		return c._gesture_name_of(f["element"])
	if destino == "nucleo2":
		return c._gesture_name_of(f["element2"])
	var i: int = int(destino.substr(6))
	for g in glifos_en_huecos():
		if int(g["i"]) == i:
			return String(g["nombre"])
	return ""

## 29/12/2026: el primer hueco de la corona sin glifo (-1 = no queda ninguno).
func primer_hueco_libre() -> int:
	for g in glifos_en_huecos():
		if String(g["nombre"]) == "":
			return int(g["i"])
	return -1

func _siguiente_hueco_libre() -> void:
	if es_destino_hijo():
		var gs: Array = hijo()["glifos"]
		for k in range(Grimorio.huecos_abiertos()):
			if String(gs[k]) == "":
				destino = "hijo_hueco:%d" % k
				return
		return
	for g in glifos_en_huecos():
		if String(g["nombre"]) == "":
			destino = "hueco:%d" % int(g["i"])
			return

## §17.1 · ORDEN DE LOS HUECOS: los glifos de la página pasan al orden de la corona (de arriba en el sentido del reloj). Lo que se lanza lee ese orden (ráfaga, disparador).
func reordenar_por_huecos() -> void:
	var c: Grimorio = caster()
	var f: Dictionary = _ficha()
	if c == null or f.is_empty():
		return
	var comps: Array = f["components"]
	comps.sort_custom(func(a, b) -> bool: return _indice_corona(a["direction"]) < _indice_corona(b["direction"]))
	c.resumen_pagina(c.page)                    # la clave cambió: rehace el Hechizo y guarda la página

static func _indice_corona(dir: Vector2) -> int:
	for i in range(Grimorio.CORONA_ANGULOS.size()):
		if dir.is_equal_approx(Grimorio.dir_corona(i)):
			return i
	return 99

func cambiar_orden(por_huecos: bool) -> void:
	orden_por_huecos = por_huecos
	if por_huecos:
		reordenar_por_huecos()
	queue_redraw()

## Deja la página con un solo sello (quita el segundo y vuelve al libro de antes).
func separar_sellos() -> void:
	var f: Dictionary = _ficha()
	if f.is_empty():
		return
	f["element2"] = Runes.Type.NONE
	f["element2_q"] = 1.0
	Repertoire.libro = _libro_previo if _libro_previo != "avanzado" else "bosque"
	_t_combinar = -1.0
	var c: Grimorio = caster()
	if c != null:
		c.resumen_pagina(c.page)
	if destino == "nucleo2":
		destino = "nucleo"
	queue_redraw()

## §10 · MOVER un glifo de un círculo a otro (anidación): el del hueco elegido pasa al primer hueco libre del otro círculo. El total no cambia.
## Devuelve true si se movió.
func mover_glifo_al_otro_circulo() -> bool:
	var c: Grimorio = caster()
	if c == null or not ver_anidacion:
		return false
	var h: Dictionary = hijo()
	var gs: Array = h["glifos"]
	if destino.begins_with("hueco:"):
		var i: int = int(destino.substr(6))
		var nombre: String = ""
		for g in glifos_en_huecos():
			if int(g["i"]) == i:
				nombre = String(g["nombre"])
		if nombre == "":
			return false
		for k in range(Grimorio.huecos_abiertos()):
			if String(gs[k]) == "":
				c.quitar_glifo_hueco(i)
				gs[k] = nombre
				destino = "hijo_hueco:%d" % k
				_guardar_pagina()
				return true
		return false
	if destino.begins_with("hijo_hueco:"):
		var k2: int = int(destino.substr(11))
		var nombre2: String = String(gs[k2])
		if nombre2 == "":
			return false
		for g in glifos_en_huecos():
			if String(g["nombre"]) == "":
				var antes: String = _foto_pagina()
				c.add_sigil(Grimorio.dir_corona(int(g["i"])), nombre2)
				if _foto_pagina() == antes:
					return false
				gs[k2] = ""
				destino = "hueco:%d" % int(g["i"])
				_guardar_pagina()
				return true
	return false


# ---------------------------------------------------------------------------------------------------------------------
#  Tinta: el símbolo se escribe trazo a trazo
# ---------------------------------------------------------------------------------------------------------------------

## Polilíneas (en [-0,5, 0,5]²) de un símbolo: la GUÍA de `TrazosRectos` (la misma del libro de siempre), centrada en el origen. [] si no tiene trazo.
static func polilineas(nombre: String) -> Array:
	var texto: String = TrazosRectos.texto_guia(nombre, GestureLibrary.ELEMENTS.has(nombre))
	if texto == "":
		texto = "R" if nombre == "linea_x" else ("D" if nombre == "linea_z" else "")
	if texto == "":
		return []
	var salida: Array = []
	for linea in TrazosRectos.guia_polilineas(texto):
		var n := PackedVector2Array()
		for q in (linea as PackedVector2Array):
			n.append(q - Vector2(0.5, 0.5))
		salida.append(n)
	return salida

func _textura_de(nombre: String) -> Texture2D:
	var c: Grimorio = caster()
	if c != null and GestureLibrary.ELEMENTS.has(nombre):
		var tipo: Variant = Grimorio.GESTURE_TO_RUNE.get(nombre)
		var rd: RuneData = c.rune_database.get(tipo) as RuneData if tipo != null else null
		return rd.glyph if rd != null else null
	return Sigils.GLYPHS.get(Sigils.repertorio_de(nombre)) as Texture2D

func _simbolo_actual_de(d: String) -> String:
	var c: Grimorio = caster()
	var f: Dictionary = _ficha()
	if c == null or f.is_empty():
		return ""
	match d:
		"nucleo":
			return c._gesture_name_of(f["element"])
		"nucleo2":
			return c._gesture_name_of(f["element2"])
		"hijo_nucleo":
			return String(hijo().get("elemento", ""))
	if d.begins_with("hijo_hueco:"):
		return String((hijo()["glifos"] as Array)[int(d.substr(11))])
	if d.begins_with("hueco:"):
		var i: int = int(d.substr(6))
		for g in glifos_en_huecos():
			if int(g["i"]) == i:
				return String(g["nombre"])
	return ""

func _nombre_simbolo(n: String) -> String:
	return n.capitalize() if GestureLibrary.ELEMENTS.has(n) else Sigils.nombre_visible(n)

func texto_capacidad() -> String:
	var cap_s: String = str(Repertoire.max_elementos) if Repertoire.max_elementos > 0 else "∞"
	var cap_g: String = str(Repertoire.max_glifos) if Repertoire.max_glifos > 0 else "∞"
	return "sellos %d/%s · glifos %d/%s" % [Repertoire.active_elements().size(), cap_s, Repertoire.active_sigils().size(), cap_g]

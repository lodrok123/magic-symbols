class_name Controles
extends RefCounted

## B1 (tercera tanda, 2/11): las teclas del juego como ACCIONES del InputMap (definidas en project.godot [input]) y su remapeo.
## El código de juego pregunta por la acción (`event.is_action("mochila")`, `Input.is_action_pressed("correr")`), no por la tecla; así el menú Controles puede cambiarlas.
## Las teclas de depuración y laboratorio (F1-F12, laboratorios/, herramientas/) siguen con `KEY_` y NO están aquí. Ratón: apuntar (clic derecho) y lanzar (clic izquierdo) no se remapean.
## 7/12: la guardia (única acción con «raton») admite además un botón de ratón en el remapeo (`remapear_raton`): derecho, central o laterales; se guarda en «guardia_raton».
## Las acciones FIJAS existen en el InputMap pero no se listan ni se remapean: `pausa` (Escape cancela y cierra en todas partes) y `pestana_anterior/siguiente` (Q/E dentro de la mochila).
## Remapeo: una acción con dos teclas de fábrica (mover: WASD y flechas) conserva la segunda; elegir una tecla que ya usa OTRA acción las INTERCAMBIA (la otra recibe la antigua principal).
## Guardado: `user://ajustes.cfg` (`MenuPausa.RUTA_AJUSTES`), sección [controles], solo las acciones que difieren de fábrica; `MenuPausa.cargar_ajustes()` lo aplica al arrancar.

## Las acciones que ve y remapea la jugadora, en el orden de la pantalla. «teclas»: las de fábrica (la primera es la principal).
const ACCIONES: Array = [
	{"id": "mover_adelante", "texto": "Mover arriba", "teclas": [KEY_W, KEY_UP]},
	{"id": "mover_atras", "texto": "Mover abajo", "teclas": [KEY_S, KEY_DOWN]},
	{"id": "mover_izquierda", "texto": "Mover a la izquierda", "teclas": [KEY_A, KEY_LEFT]},
	{"id": "mover_derecha", "texto": "Mover a la derecha", "teclas": [KEY_D, KEY_RIGHT]},
	{"id": "correr", "texto": "Correr", "teclas": [KEY_SHIFT]},
	{"id": "saltar", "texto": "Saltar", "teclas": [KEY_SPACE]},
	{"id": "voltereta", "texto": "Voltereta", "teclas": [KEY_CTRL]},
	{"id": "golpe", "texto": "Golpe cuerpo a cuerpo", "teclas": [KEY_F]},
	{"id": "guardia", "texto": "Guardia (mantener)", "teclas": [KEY_C], "raton": [MOUSE_BUTTON_RIGHT]},     # 5/12: «raton» = botones de ratón de fábrica; 7/12: solo las acciones con «raton» admiten un botón en el remapeo (`remapear_raton`)
	{"id": "interactuar", "texto": "Interactuar", "teclas": [KEY_E]},
	{"id": "usar_consumible", "texto": "Usar consumible", "teclas": [KEY_Q]},
	{"id": "cambiar_consumible", "texto": "Cambiar consumible", "teclas": [KEY_R]},
	{"id": "lanzar_objeto", "texto": "Lanzar objeto de la rueda", "teclas": [KEY_G]},     # 10/11: lanza el lanzable elegido hacia el ratón (`Lanzables`)
	{"id": "mochila", "texto": "Mochila", "teclas": [KEY_I]},
	{"id": "equipo", "texto": "Vestuario y brazal", "teclas": [KEY_B]},
	{"id": "misiones", "texto": "Misiones", "teclas": [KEY_J]},
	{"id": "mapa", "texto": "Mapa", "teclas": [KEY_M]},           # 2/12 (interfaz, tanda 3): abre el libro en su página de Mapa
	{"id": "libro", "texto": "Libro de hechizos", "teclas": [KEY_T, KEY_H]},     # 4/12 (Pablo): T y H abren el libro (project.godot lo lleva así)
	{"id": "pagina_1", "texto": "Hechizo / página 1", "teclas": [KEY_1]},
	{"id": "pagina_2", "texto": "Hechizo / página 2", "teclas": [KEY_2]},
	{"id": "pagina_3", "texto": "Hechizo / página 3", "teclas": [KEY_3]},
	{"id": "pagina_4", "texto": "Hechizo / página 4", "teclas": [KEY_4]},      # 29/12/2026: la cuarta página de la demo
]
## 29/12/2026: cuántas acciones `pagina_N` hay (las teclas de página). El libro puede tener más páginas que teclas (`Grimorio.PAGES`): las teclas lanzan las del
## capítulo abierto (`Grimorio.pagina_de_tecla`). Tiene que valer lo mismo que `Grimorio.TECLAS_PAGINA` (lo comprueba herramientas/prueba_libro_gamefeel.gd).
const TECLAS_PAGINA: int = 4


## La tecla de página (0 = `pagina_1`) a la que corresponde el evento, o -1 si no es ninguna. Un solo sitio para los tres que lo preguntaban con `range(3)`
## (`Spellbook`, `LibroRojo` abierto y `LibroRojo` grabando): al añadir la cuarta, uno de los tres se habría quedado atrás.
static func tecla_pagina_de(ev: InputEvent) -> int:
	for i in range(TECLAS_PAGINA):
		var id: String = "pagina_%d" % (i + 1)
		if InputMap.has_action(id) and ev.is_action(id):
			return i
	return -1
const FIJAS: Array = [
	{"id": "pausa", "texto": "Pausa / cancelar", "teclas": [KEY_ESCAPE]},
	{"id": "pestana_anterior", "texto": "Pestaña anterior", "teclas": [KEY_Q]},
	{"id": "pestana_siguiente", "texto": "Pestaña siguiente", "teclas": [KEY_E]},
]
const SECCION: String = "controles"


## Las ids de las acciones remapeables.
static func ids() -> Array:
	var r: Array = []
	for d in ACCIONES:
		r.append(String(d["id"]))
	return r


static func texto(id: String) -> String:
	for d in ACCIONES:
		if String(d["id"]) == id:
			return String(d["texto"])
	return id


static func de_fabrica(id: String) -> Array:
	for d in ACCIONES + FIJAS:
		if String(d["id"]) == id:
			return (d["teclas"] as Array).duplicate()
	return []


## Asegura que cada acción existe (project.godot ya las define; esto cubre un arranque sin ellas) y que tiene alguna tecla.
static func registrar() -> void:
	for d in ACCIONES + FIJAS:
		var id: String = String(d["id"])
		if not InputMap.has_action(id):
			InputMap.add_action(id)
		if InputMap.action_get_events(id).is_empty():
			poner_teclas(id, d["teclas"] as Array)


## Los códigos de tecla de la acción (solo teclado), en el orden del InputMap.
static func teclas(id: String) -> Array:
	var r: Array = []
	if not InputMap.has_action(id):
		return r
	for ev in InputMap.action_get_events(id):
		var k := ev as InputEventKey
		if k == null:
			continue
		r.append(int(k.keycode) if k.keycode != KEY_NONE else int(k.physical_keycode))
	return r


## Sustituye las teclas de la acción. Los eventos llevan `keycode` (no `physical_keycode`), como los de project.godot.
## 5/12: los BOTONES DE RATÓN de la acción (campo «raton» de ACCIONES, p. ej. el clic derecho de la guardia) se conservan: si ya tenía alguno se queda tal cual; si no, se ponen los de fábrica.
static func poner_teclas(id: String, codigos: Array) -> void:
	if not InputMap.has_action(id):
		InputMap.add_action(id)
	var botones: Array = botones_raton(id)
	InputMap.action_erase_events(id)
	for c in codigos:
		var ev := InputEventKey.new()
		ev.keycode = int(c) as Key
		InputMap.action_add_event(id, ev)
	if botones.is_empty():
		botones = botones_de_fabrica(id)
	for b in botones:
		var mb := InputEventMouseButton.new()
		mb.button_index = int(b) as MouseButton
		mb.pressed = true
		InputMap.action_add_event(id, mb)


## Los botones de ratón (MOUSE_BUTTON_*) que la acción tiene ahora en el InputMap.
static func botones_raton(id: String) -> Array:
	var r: Array = []
	if not InputMap.has_action(id):
		return r
	for ev in InputMap.action_get_events(id):
		var mb := ev as InputEventMouseButton
		if mb != null:
			r.append(int(mb.button_index))
	return r


## Los botones de ratón de fábrica de la acción (campo «raton» de ACCIONES; vacío si no lleva).
static func botones_de_fabrica(id: String) -> Array:
	for d in ACCIONES + FIJAS:
		if String(d["id"]) == id:
			return (d.get("raton", []) as Array).duplicate()
	return []


static func nombre_boton(b: int) -> String:
	match b:
		MOUSE_BUTTON_LEFT: return "Clic izq."
		MOUSE_BUTTON_RIGHT: return "Clic der."
		MOUSE_BUTTON_MIDDLE: return "Clic central"
		MOUSE_BUTTON_XBUTTON1: return "Ratón lateral 1"
		MOUSE_BUTTON_XBUTTON2: return "Ratón lateral 2"
	return "Ratón %d" % b


## 7/12: ¿Admite la acción un botón de ratón en el remapeo? Solo las que llevan «raton» de fábrica (la guardia).
static func admite_raton(id: String) -> bool:
	for d in ACCIONES:
		if String(d["id"]) == id:
			return d.has("raton")
	return false


## 7/12: ¿Se puede asignar ese botón? No el izquierdo (lanza y apunta) ni la rueda (4-7: son golpes sueltos, no se pueden mantener).
static func boton_asignable(b: int) -> bool:
	return b == MOUSE_BUTTON_RIGHT or b == MOUSE_BUTTON_MIDDLE or b == MOUSE_BUTTON_XBUTTON1 or b == MOUSE_BUTTON_XBUTTON2


## 7/12: sustituye los botones de ratón de la acción por `botones` (las teclas se quedan como están).
static func poner_botones(id: String, botones: Array) -> void:
	if not InputMap.has_action(id):
		InputMap.add_action(id)
	for ev in InputMap.action_get_events(id):
		if ev is InputEventMouseButton:
			InputMap.action_erase_event(id, ev)
	for b in botones:
		var mb := InputEventMouseButton.new()
		mb.button_index = int(b) as MouseButton
		mb.pressed = true
		InputMap.action_add_event(id, mb)


## 7/12: pone el botón de ratón `boton` en la acción `id` (sustituye al que tuviera; las teclas no cambian). Si otra acción que admite ratón lo usaba, las intercambia.
## Devuelve {"ok": bool, "intercambio": id de la otra acción o ""}, como `remapear`. No guarda en disco.
static func remapear_raton(id: String, boton: int) -> Dictionary:
	if not ids().has(id) or not admite_raton(id) or not boton_asignable(boton):
		return {"ok": false, "intercambio": ""}
	var propios: Array = botones_raton(id)
	if propios == [boton]:
		return {"ok": true, "intercambio": ""}
	var otra: String = ""
	for d in ACCIONES:
		var o: String = String(d["id"])
		if o != id and botones_raton(o).has(boton):
			otra = o
			break
	if otra != "":
		var suyos: Array = []
		for b in botones_raton(otra):
			if int(b) != boton:
				suyos.append(int(b))
		if not propios.is_empty() and not suyos.has(int(propios[0])):
			suyos.append(int(propios[0]))
		poner_botones(otra, suyos)
	poner_botones(id, [boton])
	return {"ok": true, "intercambio": otra}


## ¿Qué acción REMAPEABLE (distinta de `excepto`) usa esa tecla? "" si ninguna.
static func accion_de_tecla(codigo: int, excepto: String = "") -> String:
	for d in ACCIONES:
		var id: String = String(d["id"])
		if id != excepto and teclas(id).has(codigo):
			return id
	return ""


## Nombre legible de una tecla.
static func nombre_tecla(codigo: int) -> String:
	if codigo == KEY_NONE:
		return "—"
	return OS.get_keycode_string(codigo as Key)


## Todas las teclas de la acción como texto: «W / ↑».
static func texto_teclas(id: String) -> String:
	var partes: PackedStringArray = []
	for c in teclas(id):
		partes.append(nombre_tecla(int(c)))
	for b in botones_raton(id):
		partes.append(nombre_boton(int(b)))                  # 5/12: «C / Clic der.»
	return " / ".join(partes) if not partes.is_empty() else "—"


## ¿Se puede asignar esta tecla? No las F1-F12 (depuración), ni Escape (cancela), Enter ni Intro del teclado (aceptan en los menús).
static func asignable(codigo: int) -> bool:
	if codigo == KEY_NONE or codigo == KEY_ESCAPE or codigo == KEY_ENTER or codigo == KEY_KP_ENTER:
		return false
	return not (codigo >= KEY_F1 and codigo <= KEY_F12)


## Pone `codigo` como tecla principal de `id`. Si otra acción remapeable la usaba, las intercambia (esa recibe la principal antigua de `id`).
## Devuelve {"ok": bool, "intercambio": id de la otra acción o ""}. No guarda en disco (eso lo hace quien llama, con `MenuPausa.guardar_ajustes()`).
static func remapear(id: String, codigo: int) -> Dictionary:
	if not ids().has(id) or not asignable(codigo):
		return {"ok": false, "intercambio": ""}
	var propias: Array = teclas(id)
	var antigua: int = int(propias[0]) if not propias.is_empty() else KEY_NONE
	if propias.has(codigo) and int(propias[0]) == codigo:
		return {"ok": true, "intercambio": ""}
	var otra: String = accion_de_tecla(codigo, id)
	var nuevas: Array = [codigo]
	for c in propias:
		if int(c) != codigo and int(c) != antigua:
			nuevas.append(int(c))               # la segunda tecla de fábrica (flechas) se conserva
	if otra != "":
		var suyas: Array = []
		for c in teclas(otra):
			var cc: int = antigua if int(c) == codigo else int(c)
			if cc != KEY_NONE and not suyas.has(cc):
				suyas.append(cc)
		nuevas.erase(antigua)
		poner_teclas(otra, suyas)
	poner_teclas(id, nuevas)
	return {"ok": true, "intercambio": otra}


## Vuelve todas las acciones a las teclas de fábrica.
static func restaurar() -> void:
	for d in ACCIONES + FIJAS:
		poner_teclas(String(d["id"]), d["teclas"] as Array)
		poner_botones(String(d["id"]), botones_de_fabrica(String(d["id"])))      # 7/12: también el botón de ratón remapeado


## ¿Difiere la acción de su configuración de fábrica? (teclas o, en las que admiten ratón, el botón)
static func modificada(id: String) -> bool:
	return teclas(id) != de_fabrica(id) or raton_modificado(id)


## 7/12: ¿Tiene la acción otros botones de ratón que los de fábrica? Solo cuenta en las que admiten ratón.
static func raton_modificado(id: String) -> bool:
	return admite_raton(id) and botones_raton(id) != botones_de_fabrica(id)


## Clave del botón de ratón de `id` en la sección [controles] («guardia_raton»).
static func clave_raton(id: String) -> String:
	return id + "_raton"


## Escribe la sección [controles] en `c` (solo lo que difiere de fábrica; borra lo anterior). 7/12: el botón de ratón va aparte, en «<id>_raton».
static func escribir(c: ConfigFile) -> void:
	if c.has_section(SECCION):
		c.erase_section(SECCION)
	for id in ids():
		if teclas(id) != de_fabrica(id):
			c.set_value(SECCION, id, teclas(id))
		if raton_modificado(id):
			c.set_value(SECCION, clave_raton(id), botones_raton(id))


## Aplica la sección [controles] de `c` (si la hay). Ignora lo que no sea una lista de teclas asignables.
static func leer(c: ConfigFile) -> void:
	registrar()
	if not c.has_section(SECCION):
		return
	for id in ids():
		if admite_raton(id) and c.has_section_key(SECCION, clave_raton(id)):         # 7/12: el botón de ratón remapeado (solo botones asignables)
			var vr: Variant = c.get_value(SECCION, clave_raton(id))
			var botones: Array = []
			if vr is Array:
				for x in (vr as Array):
					if (x is int) and boton_asignable(int(x)) and not botones.has(int(x)):
						botones.append(int(x))
			if not botones.is_empty():
				poner_botones(id, botones)
		if not c.has_section_key(SECCION, id):
			continue
		var v: Variant = c.get_value(SECCION, id)
		if not (v is Array):
			continue
		var codigos: Array = []
		for x in (v as Array):
			if (x is int) and asignable(int(x)):
				codigos.append(int(x))
		if not codigos.is_empty():
			poner_teclas(id, codigos)
	# Los ajustes anteriores a Equipo podían asignar B a otra acción.
	if not c.has_section_key(SECCION,"equipo") and accion_de_tecla(KEY_B,"equipo")!="":
		for alternativa in [KEY_K,KEY_N,KEY_U,KEY_O,KEY_P,KEY_Y]:
			if accion_de_tecla(alternativa)=="":
				poner_teclas("equipo",[alternativa])
				break

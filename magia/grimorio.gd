## Grimorio · las TRES PÁGINAS del libro de hechizos: qué elemento y qué glifos lleva cada una, la recarga, el reconocimiento de lo
## que se dibuja y los avisos al jugador (M4 de ARQUITECTURA_MODULAR.md, 13/10). Es la parte «de libro» del antiguo spellcaster.gd.
##
## Qué cambió respecto a spellcaster.gd: ya no es Node2D (extiende Node3D, para que el lanzador 3D no cuelgue un nodo 2D de un
## mundo 3D), y se retiró lo que solo era del 2D: el apuntado con el ratón en pantalla (`_live_aim`, `_cast_direction`,
## `remember_aim` con ratón), `cast_page` del 2D (la implementa Lanzador3D, que la sobrescribía entera), `_set_tipo_cast` y
## `_play_cast_animation`. Todo lo demás (páginas, glifos, deshacer, plantillas $P, conteo de esquinas de emergencia) es igual, línea por línea.
##
## Por qué hereda y no es un RefCounted suelto: el libro (spellbook.gd, page_hud.gd, rune_palette.gd; del Pipeline) lo encuentra por el
## grupo «spellcaster» y le lee `pages`, `page`, `cooldown_left`… como miembros. Pasar a composición obligaría a cambiar esas tres interfaces.
class_name Grimorio
extends Node3D

## 1/12/2026 · regla del mundo «rayo o muro» (`Sigils.LINEAS_SIN_MEZCLA`): se escribió la ᛁ contraria y el libro borró todas las ᛁ de la página.
## `sectores` = los huecos que se vaciaron (Vector2) y `nuevo` = la ᛁ que no llegó a entrar (con su hueco en `sector_nuevo`). Para el VFX sutil del libro (aún sin hacer).
signal lineas_anuladas(sectores: Array, nuevo: String, sector_nuevo: Vector2)

# El enum de tipos de runa ahora vive en runes.gd (clase Runes),
# para que otros scripts (RuneData, Enemy, Spell, futuros objetos
# del mundo) puedan usarlo sin depender de este nodo.

## El trazo que se está reconociendo ahora mismo. Lo rellena el grimorio
## a través de add_stroke(); este nodo ya no captura ratón.
var stroke_points: Array[Vector2] = []
var guardar_paginas: bool = true
var sellos_por_pagina: int = 2

# Conteo de esquinas: el reconocedor ANTIGUO, y solo de emergencia.
#
# Ya no pretende acertar: con seis elementos y formas nuevas, contar
# esquinas no distingue un rayo de una tierra. Su único trabajo es que
# el juego arranque y se deje jugar con la biblioteca vacía, el rato
# que tardes en grabar las plantillas. En cuanto haya una sola muestra
# de cualquier elemento, deja de usarse.
#   0-1 esquinas -> AGUA
#   2-3 esquinas -> FUEGO
#   4 o más      -> VIENTO
const CORNER_ANGLE_THRESHOLD: float = 40.0
const CIRCLE_MAX_CORNERS: int = 1
const TRIANGLE_MAX_CORNERS: int = 3

# La "base de datos" de elementos: qué RuneData corresponde a cada
# forma reconocida. Añadir un elemento nuevo el día de mañana es
# crear su .tres y añadir una línea aquí, nada más.
const FIRE_RUNE: RuneData = preload("res://nucleo/fire_rune.tres")
const WATER_RUNE: RuneData = preload("res://nucleo/water_rune.tres")
const WIND_RUNE: RuneData = preload("res://nucleo/wind_rune.tres")
const EARTH_RUNE: RuneData = preload("res://nucleo/earth_rune.tres")
const LIGHTNING_RUNE: RuneData = preload("res://nucleo/lightning_rune.tres")
const ICE_RUNE: RuneData = preload("res://nucleo/ice_rune.tres")

var rune_database: Dictionary = {
	Runes.Type.SHAPE_TRIANGLE: FIRE_RUNE,
	Runes.Type.SHAPE_CIRCLE: WATER_RUNE,
	Runes.Type.SHAPE_LINES: WIND_RUNE,
	Runes.Type.SHAPE_ARC: EARTH_RUNE,
	Runes.Type.ELEMENT_LIGHTNING: LIGHTNING_RUNE,
	Runes.Type.ELEMENT_ICE: ICE_RUNE,
}

## Cuánto tiene que irse un trazo hacia fuera o hacia dentro para contar
## como flecha o pilar en vez de barrera. Con 0.45, un trazo tiene que
## desviarse más de unos 63° de la tangente para dejar de ser barrera.
const ALIGNMENT_THRESHOLD: float = 0.45

## --- El hechizo que se está componiendo ---
## Ya no es una secuencia de dos runas, sino dos cosas independientes:
## QUÉ elemento (un solo trazo cerrado) y HACIA DÓNDE (un trazo recto
## por cada dirección, tantos como quieras). Dibujar cuatro trazos en
## cuatro sectores del círculo lanza cuatro proyectiles a la vez.
## --- LAS PÁGINAS DEL GRIMORIO ---
##
## Un mago con un solo hechizo listo no tiene decisiones: tiene el
## hechizo. Con tres preparados, entrar en una sala es elegir con qué
## entras, y eso convierte el libro en PREPARACIÓN y la partida en
## EJECUCIÓN — dos ritmos distintos, que es justo lo que le faltaba a un
## juego donde abrir el libro detiene el tiempo.
##
## Las páginas NO se gastan al usarse. Podrían, y sería más "táctico",
## pero aquí solo añadiría ir y venir: el libro para el tiempo, así que
## rehacer un hechizo gastado no cuesta riesgo, cuesta tedio. Un hechizo
## preparado es una herramienta en el cinturón, no una poción. (Si algún
## día se quiere lo contrario, es vaciar la página en cast_page.)
##
## 29/12/2026 (Pablo: «4 páginas en la demo cerca del final; escalarlo a al menos 16»): `PAGES` ya no es «las tres páginas» sino el TOPE del libro. Cuántas se
## TIENEN lo dice `Repertoire.pages_available(PAGES)` (la progresión, las hojas de grimorio y el tope de la ruta); todo lo que va por página (fichas, recarga,
## resumen) se crea con este tamaño en `_ready`, sin listas de tres escritas a mano. Las alternativas para manejar 16 páginas con cuatro teclas están en
## docs/PAGINAS_LIBRO_ESCALADO_2026-12-29.md; lo montado es la de base: CAPÍTULOS de `TECLAS_PAGINA` páginas (ver `capitulo`).
const PAGES: int = 16
## Páginas que se lanzan con tecla propia (`pagina_1`…`pagina_4`, `Controles.TECLAS_PAGINA`): con más páginas que teclas, las teclas son las del CAPÍTULO de la
## página abierta (páginas 1-4, 5-8…). Con 4 páginas o menos solo hay un capítulo y nada cambia.
const TECLAS_PAGINA: int = 4

## En cuál se está dibujando ahora mismo.
var page: int = 0

## Tres fichas iguales. Cada una es un hechizo entero: su elemento, sus
## componentes y su propio historial de deshacer.
##
## El historial VA POR PÁGINA y no es un detalle: con uno compartido,
## deshacer después de cambiar de página borraría un trazo de la página
## de al lado, y el jugador vería desaparecer algo que no estaba mirando.
var pages: Array = []


## --- El hechizo que se está componiendo ---
##
## Estas tres siguen existiendo con el mismo nombre y el mismo
## significado que siempre, pero ya no guardan nada: son una VENTANA a la
## página activa. Todo el código que las usaba —el grimorio al pintar, la
## receta al construir, deshacer— funciona igual sin enterarse de que
## ahora hay tres. Esa es la razón de hacerlo con propiedades y no
## renombrando medio archivo.
var current_element: Runes.Type:
	get:
		return pages[page]["element"]
	set(value):
		pages[page]["element"] = value

## Cada entrada es {"direction": Vector2, "sigils": Array}.
## Un hechizo son N componentes, no una pareja fija de runas.
var current_components: Array:
	get:
		return pages[page]["components"]

## Qué hizo cada trazo, en orden, para poder deshacerlo.
##
## Guardar "qué cambió" y no solo "qué había" es lo que permite que
## deshacer funcione bien al rectificar el elemento: si dibujas fuego,
## luego agua y luego deshaces, vuelve a ser fuego — no se queda sin
## elemento. Cada entrada apunta el valor ANTERIOR.
var undo_history: Array:
	get:
		return pages[page]["undo"]

const MIN_STROKE_LENGTH: float = 40.0

## --- RECARGA POR PÁGINA ---
##
## Lanzar una página la deja recargando: lo que tarda lo dicen sus sellos
## (Sigils, "cooldown"; con varios manda el mayor). Un hechizo potente no puede
## ser gratis: una flecha se repite enseguida, un muro no. El libro y la
## interfaz la enseñan en las pestañas de las páginas.
var cooldown_left: Array = []           ## una entrada por página (PAGES); se rellenan en `_ready`
var cooldown_total: Array = []

## --- AVISO DE LO QUE SALIÓ MAL ---
##
## Un rechazo que solo sale por consola no lo ve quien juega. Aquí se guarda el
## texto y el instante (en tiempo REAL, para que se vea con el libro abierto, que
## tiene el juego parado) hasta el que el libro debe enseñarlo.
var feedback_text: String = ""
var feedback_until: int = 0
## 7/12/2026: cuántos avisos ha dado (`_feedback`). Para saber si una acción dejó aviso hay que mirar ESTO, no `feedback_until`: dos avisos en el mismo milisegundo
## (dos rechazos seguidos sin ventana) dejan el mismo `feedback_until` y parecía que el segundo no había avisado (el libro rojo sonaba entonces un segundo `sello_no`).
var avisos_dados: int = 0

## Lo último que se reconoció en el trazo, para poder decir "se parece a X".
var _parecido: String = ""
var _calidad_elemento: float = 1.0

## Un glifo se compara también girado según su sector (ver _reconocer_glifo). Solo vale para el $P: con TRAZOS RECTOS no se gira.
const ROTAR_POR_SECTOR: bool = true

## CÓMO SE RECONOCE LO QUE SE DIBUJA (5/11, Pablo):
##   "rectos"     (por defecto) cada glifo/elemento es una secuencia corta de tramos rectos en 8 direcciones (TrazosRectos): no hay
##                plantillas que grabar y las direcciones se leen respecto a la página.
##   "plantillas" el $P de siempre (GestureRecognizer + GestureLibrary), que no se ha borrado. Es lo que usan los sellos sin entrada
##                en la tabla de trazos (levitacion, amplificar, retardo, atraccion, espejo) cuando el método es "rectos".
## Para volver al $P basta con poner "plantillas" aquí (o en una prueba, antes de dibujar). La raya de un solo trazo (`linea`) no depende de esto.
static var METODO_TRAZO: String = "rectos"


## Este nodo ya no escucha el ratón. Desde que existe el grimorio, quien
## captura el trazo es la interfaz del libro (spellbook.gd) y este script
## se queda con lo que de verdad le toca: reconocer qué runa era y
## resolver el hechizo. El libro lo encuentra por este grupo.
func _ready() -> void:
	add_to_group("spellcaster")

	# Las páginas se crean aquí y no en la declaración porque las tres
	# propiedades de arriba leen pages[page]: si alguien preguntara antes
	# de esto, se encontraría una lista vacía.
	cooldown_left.resize(PAGES)
	cooldown_left.fill(0.0)
	cooldown_total.resize(PAGES)
	cooldown_total.fill(0.0)
	olvidar_resumenes()
	for i in range(PAGES):
		pages.append({
			"element": Runes.Type.NONE,
			"element_q": 1.0,
			# Libro AVANZADO (6/11/2026): el segundo sello de la página y qué medallón (1 o 2) es el MÁS ANTIGUO, el que sustituye un tercer sello. El libro de siempre
			# no los toca: element2 se queda en NONE y todo lo que los lee los ignora.
			"element2": Runes.Type.NONE,
			"element2_q": 1.0,
			"element_viejo": 1,
			"components": [],
			"undo": [],
		})
	# Las páginas guardadas (partida cargada, cambio de nivel, cambio de libro) se leen aquí: antes `Repertoire.paginas` se guardaba pero nadie lo devolvía al libro y la
	# partida cargada abría las tres páginas en blanco.
	if guardar_paginas:
		cargar_paginas()
		Repertoire.avisos.libro_cambiado.connect(_al_cambiar_libro)


func _exit_tree() -> void:
	# Repertoire.avisos es estático y sobrevive a este nodo: sin soltarlo, el siguiente cambio de libro llamaría a un Grimorio que ya no está.
	if Repertoire.avisos.libro_cambiado.is_connected(_al_cambiar_libro):
		Repertoire.avisos.libro_cambiado.disconnect(_al_cambiar_libro)


## --- GUARDADO DE LAS PÁGINAS (libro avanzado fase 2, 6/11/2026) ---
## El orden de apertura de los huecos de glifo de los libros de sectores (el mismo `orden_huecos` de `Spellbook.LIBROS`; `prueba_libro_guardado` comprueba que no se separen).
## Un libro que no está aquí (el de siempre) abre los ocho sectores por orden.
const ORDEN_HUECOS_LIBRO: Dictionary = {"bosque": [2, 3, 1]}
var _cargando: bool = false
## 5/12/2026 · ATRIL DE PRÉSTAMO (objetos/atril_prestamo_3d.gd): true mientras hay un préstamo. Una de las páginas es la prestada y lo que se componga con lo prestado se descarta al acabar,
## así que NO se guarda nada en `Repertoire.paginas` (la foto de antes del préstamo es lo que queda guardado).
var prestamo_en_curso: bool = false


## Pasa las páginas del Grimorio a `Repertoire.paginas` (elemento, elemento2 y glifos EN ORDEN DE DIBUJO: el sector ya no importa). Se llama solo cuando una página cambia.
func volcar_paginas() -> void:
	if _cargando or not guardar_paginas or prestamo_en_curso:
		return
	var lista: Array = []
	for i in range(mini(PAGES, pages.size())):
		var p: Dictionary = pages[i]
		var glifos: Array = []
		for c in (p["components"] as Array):
			for s in (c["sigils"] as Array):
				glifos.append(String(s))
		var d: Dictionary = {"elemento": _gesture_name_of(p["element"]), "glifos": glifos}
		var e2: String = _gesture_name_of(p["element2"])
		if es_avanzado() and e2 != "":
			d["elemento2"] = e2
		# H16 (22/11): solo se guarda el nombre que puso la jugadora; el automático se rehace de la receta (una partida vieja, sin la clave, lo recibe igual).
		if bool(p.get("nombre_propio", false)) and String(p.get("nombre", "")) != "":
			d["nombre"] = String(p["nombre"])
			d["nombre_propio"] = true
		# Libro rojo de prueba (22/11): la anidación EDITABLE (H12, no se lanza aún): el sello y los glifos del hijo y la condición. Una página sin ellos no gana las claves.
		if p.get("hijo") is Dictionary and (String((p["hijo"] as Dictionary).get("elemento", "")) != "" or ((p["hijo"] as Dictionary).get("glifos", []) as Array).any(func(g): return String(g) != "")):
			d["hijo"] = (p["hijo"] as Dictionary).duplicate(true)
			d["condicion"] = String(p.get("condicion", "al_impactar"))
		var letras: Dictionary = _letras_guardables(p, String(d["elemento"]), String(d.get("elemento2", "")))
		if not letras.is_empty():
			d["letras"] = letras
		lista.append(d)
	# 29/12: con 16 de tope no se guardan trece páginas en blanco: fuera las vacías del final, dejando como poco las tres de siempre (la forma que ya tenían las partidas).
	while lista.size() > Repertoire.PAGINAS_SIN_PROGRESION and _pagina_guardada_vacia(lista[lista.size() - 1]):
		lista.pop_back()
	Repertoire.paginas = lista


static func _pagina_guardada_vacia(d: Dictionary) -> bool:
	return String(d.get("elemento", "")) == "" and (d.get("glifos", []) as Array).is_empty() and not d.has("elemento2") and not d.has("nombre") and not d.has("hijo") and not d.has("letras")


## Tira los resúmenes cacheados de todas las páginas (se rehacen al pedirlos). Lo usan la carga de páginas y el atril de préstamo.
func olvidar_resumenes() -> void:
	_resumenes.resize(PAGES)
	for i in range(PAGES):
		_resumenes[i] = {}


## --- CAPÍTULOS (29/12/2026): cómo se lanzan más páginas que teclas ---
## El libro se parte en capítulos de `TECLAS_PAGINA` páginas. Las teclas 1-4 (y el HUD) son las del capítulo de la página ABIERTA: abrir la página 7 deja «en el cinto»
## las páginas 5-8. Con 4 páginas o menos hay un solo capítulo y es exactamente lo de antes.
func capitulo() -> int:
	return page / TECLAS_PAGINA


## Cuántos capítulos hay con las páginas que se tienen (como poco 1).
static func capitulos() -> int:
	return maxi(1, int(ceil(float(Repertoire.pages_available(PAGES)) / float(TECLAS_PAGINA))))


## La página (índice) que lanza la tecla número `k` (0 = la primera): la del capítulo abierto. -1 si esa página no se tiene.
func pagina_de_tecla(k: int) -> int:
	if k < 0 or k >= TECLAS_PAGINA:
		return -1
	var i: int = capitulo() * TECLAS_PAGINA + k
	return i if i < Repertoire.pages_available(PAGES) else -1


## La tecla (0-3) de la página `i`, o -1 si no es del capítulo abierto.
func tecla_de_pagina(i: int) -> int:
	return i - capitulo() * TECLAS_PAGINA if i >= 0 and i / TECLAS_PAGINA == capitulo() else -1


## Lo que hay que pulsar para lanzar la página `i` («2», o la tecla que la jugadora haya puesto). "" si esa página no es del capítulo abierto.
func texto_tecla_de_pagina(i: int) -> String:
	var k: int = tecla_de_pagina(i)
	return Controles.texto_teclas("pagina_%d" % (k + 1)) if k >= 0 else ""


## --- LA LETRA DE LA JUGADORA (21/12/2026, tanda 2 de PROPUESTA_DIBUJO_SATISFACTORIO) ---
## Cada sello y cada glifo escritos en el libro verde se quedan en su hueco con el trazo de la jugadora (enderezado) y no con la runa de imprenta. Es solo dibujo: el hechizo no lo mira y no
## entra en la clave del resumen. En la página: `letras` = {clave: {s: símbolo, t: [[x, y, x, y…]] con el lado mayor de 1}}, con clave «sello», «sello2» o la dirección del glifo. Una letra
## cuyo símbolo ya no es el que hay escrito no se pinta (sale la runa de siempre). En `Repertoire.paginas` va por orden de glifo, porque al cargar los huecos se vuelven a repartir.

## Tono del `sello_ok` del próximo trazo aceptado (0 = el de siempre). Lo pone el libro: cada glifo de la página suena una nota más arriba.
var tono_acierto: float = 0.0


static func clave_letra(dir: Vector2) -> String:
	return "%d,%d" % [roundi(dir.x * 100.0), roundi(dir.y * 100.0)]


func poner_letra(clave: String, simbolo: String, trazos: Array) -> void:
	var p: Dictionary = pages[page]
	if not (p.get("letras") is Dictionary):
		p["letras"] = {}
	(p["letras"] as Dictionary)[clave] = {"s": simbolo, "t": trazos}
	volcar_paginas()


## La letra guardada de `clave` si es la de `simbolo`; [] si no hay (se pinta la runa de imprenta).
func letra(clave: String, simbolo: String, indice: int = -1) -> Array:
	return _letra_en(pages[page if indice < 0 else indice], clave, simbolo)


static func _letra_en(p: Dictionary, clave: String, simbolo: String) -> Array:
	var letras: Variant = p.get("letras")
	if simbolo == "" or not (letras is Dictionary) or not (letras as Dictionary).has(clave):
		return []
	var l: Dictionary = letras[clave]
	return l["t"] as Array if String(l["s"]) == simbolo else []


static func _letras_guardables(p: Dictionary, e1: String, e2: String) -> Dictionary:
	var res: Dictionary = {}
	for par in [["sello", e1], ["sello2", e2]]:
		var t: Array = _letra_en(p, String(par[0]), String(par[1]))
		if not t.is_empty():
			res[par[0]] = t.duplicate(true)
	var glifos: Array = []
	var alguna: bool = false
	for c in (p["components"] as Array):
		for s in (c["sigils"] as Array):
			var t: Array = _letra_en(p, clave_letra(c["direction"]), String(s))
			alguna = alguna or not t.is_empty()
			glifos.append(t.duplicate(true))
	if alguna:
		res["glifos"] = glifos
	return res


## H16 (22/11): el nombre de la página `indice` (-1 = la activa): el que puso la jugadora o, si no, el automático de su receta (`NombreHechizo`). "" si está vacía.
func nombre_pagina(indice: int = -1) -> String:
	var i: int = page if indice < 0 else indice
	if i < 0 or i >= PAGES or i >= pages.size():
		return ""
	var p: Dictionary = pages[i]
	if bool(p.get("nombre_propio", false)) and String(p.get("nombre", "")) != "":
		return String(p["nombre"])
	var r: Dictionary = resumen_pagina(i)
	return NombreHechizo.automatico(r.get("hechizo") as Hechizo) if not r.is_empty() else ""


## H16: la jugadora pone nombre a la página `indice`. Vacío (o solo espacios) vuelve al automático. Se recorta a `NombreHechizo.LARGO_MAX`. Se guarda en el acto.
func renombrar_pagina(indice: int, texto: String) -> void:
	if indice < 0 or indice >= PAGES or indice >= pages.size():
		return
	var limpio: String = NombreHechizo.limpiar(texto)
	var p: Dictionary = pages[indice]
	if limpio == "":
		p.erase("nombre")
		p.erase("nombre_propio")
	else:
		p["nombre"] = limpio
		p["nombre_propio"] = true
	volcar_paginas()


## H16: ¿el nombre de la página lo puso la jugadora?
func nombre_es_propio(indice: int) -> bool:
	return indice >= 0 and indice < pages.size() and bool((pages[indice] as Dictionary).get("nombre_propio", false))


## Rehace las páginas desde `Repertoire.paginas`: elemento → sello 1, elemento2 → sello 2 (solo en el avanzado) y los glifos, por orden, en los huecos que tenga el libro activo
## (la corona del avanzado; `ORDEN_HUECOS_LIBRO` en los de sectores). Lo que sobre se apila en el último hueco antes que perderse. Las páginas que `paginas` no trae no se tocan.
func cargar_paginas() -> void:
	_cargando = true
	var limite: int = limite_glifos()
	for i in range(mini(PAGES, mini(pages.size(), Repertoire.paginas.size()))):
		var src: Dictionary = Repertoire.paginas[i]
		var p: Dictionary = pages[i]
		(p["components"] as Array).clear()
		(p["undo"] as Array).clear()
		var e1: String = String(src.get("elemento", ""))
		var e2: String = String(src.get("elemento2", "")) if es_avanzado() else ""
		if e1 == "" and e2 != "":
			e1 = e2
			e2 = ""
		p["element"] = GESTURE_TO_RUNE.get(e1, Runes.Type.NONE) if e1 != "" else Runes.Type.NONE
		p["element2"] = GESTURE_TO_RUNE.get(e2, Runes.Type.NONE) if e2 != "" else Runes.Type.NONE
		p["element_q"] = 1.0
		p["element2_q"] = 1.0
		p["element_viejo"] = 1
		# H16: el nombre propio guardado; sin él, el automático.
		if bool(src.get("nombre_propio", false)) and String(src.get("nombre", "")) != "":
			p["nombre"] = NombreHechizo.limpiar(String(src["nombre"]))
			p["nombre_propio"] = true
		else:
			p.erase("nombre")
			p.erase("nombre_propio")
		# Libro rojo de prueba: la anidación editable guardada.
		if src.get("hijo") is Dictionary:
			p["hijo"] = (src["hijo"] as Dictionary).duplicate(true)
			p["condicion"] = String(src.get("condicion", "al_impactar"))
		else:
			p.erase("hijo")
			p.erase("condicion")
		var guardadas: Dictionary = src["letras"] if src.get("letras") is Dictionary else {}
		var letras_glifos: Array = guardadas["glifos"] if guardadas.get("glifos") is Array else []
		var letras: Dictionary = {}
		for par in [["sello", e1], ["sello2", e2]]:
			if guardadas.get(par[0]) is Array and String(par[1]) != "":
				letras[par[0]] = {"s": String(par[1]), "t": (guardadas[par[0]] as Array).duplicate(true)}
		var n: int = 0
		for g in (src.get("glifos", []) as Array):
			if n >= limite:
				break
			var comp: Dictionary = _component_en(p, _sector_de_orden(n))
			(comp["sigils"] as Array).append(String(g))
			(comp["quality"] as Array).append(1.0)
			if n < letras_glifos.size() and letras_glifos[n] is Array and not (letras_glifos[n] as Array).is_empty():
				letras[clave_letra(comp["direction"])] = {"s": String(g), "t": (letras_glifos[n] as Array).duplicate(true)}
			n += 1
		if letras.is_empty():
			p.erase("letras")
		else:
			p["letras"] = letras
	olvidar_resumenes()
	_cargando = false


## El «sector» del glifo número `n` (en orden de dibujo) según el libro activo.
func _sector_de_orden(n: int) -> Vector2:
	if es_avanzado():
		return dir_corona(mini(n, CORONA_ANGULOS.size() - 1))
	var orden: Array = ORDEN_HUECOS_LIBRO.get(Repertoire.libro, [0, 1, 2, 3, 4, 5, 6, 7])
	var k: int = int(orden[mini(n, orden.size() - 1)])
	var angulo: float = TAU / float(HUECOS) * float(k)
	return Vector2(cos(angulo), sin(angulo))


## `_component_at` pero sobre una página cualquiera (no solo la activa).
func _component_en(p: Dictionary, sector: Vector2) -> Dictionary:
	for component in (p["components"] as Array):
		if (component["direction"] as Vector2).is_equal_approx(sector):
			return component
	var creado: Dictionary = {"direction": sector, "sigils": [], "quality": []}
	(p["components"] as Array).append(creado)
	return creado


## Cambio de libro (`Repertoire.cambiar_libro`): las páginas se conservan, se vuelven a colocar en los huecos del libro nuevo.
func _al_cambiar_libro() -> void:
	cargar_paginas()


func _process(delta: float) -> void:
	# Con el libro abierto el árbol está parado y esto no corre: la recarga
	# cuenta tiempo de juego, no tiempo de preparación.
	for i in range(PAGES):
		if cooldown_left[i] > 0.0:
			cooldown_left[i] = maxf(0.0, cooldown_left[i] - delta)


## Cuánto le queda a la recarga de una página, de 1 (recién lanzada) a 0 (lista).
func page_cooldown_fraction(indice: int) -> float:
	if indice < 0 or indice >= PAGES or cooldown_total[indice] <= 0.0:
		return 0.0
	return clampf(cooldown_left[indice] / cooldown_total[indice], 0.0, 1.0)


func _feedback(texto: String, segundos: float = 1.4) -> void:
	feedback_text = texto
	feedback_until = Time.get_ticks_msec() + int(segundos * 1000.0)
	avisos_dados += 1


## --- H7 (29/10, PLAN_SISTEMA_HECHIZOS §3): LO QUE EL LIBRO SABE DE LA PÁGINA SIN LANZARLA ---
##
## Cada vez que cambia la composición de una página (trazo aceptado, deshacer, vaciar, otro elemento, cambiar de página) se construye su `Hechizo` con la MISMA fusión de sectores y calidad que el
## lanzamiento (`Lanzador3D.receta_de_ficha`) y se guarda, por página: el `resumen()`, la `diferencia()` con el estado anterior de ESA página (lo que aportó el último glifo), su frase y los avisos
## (los mismos textos de `_preparar_pagina`: `Lanzador3D.avisos_de`). Si la ficha no cambió desde la última vez no se construye nada: dibujar el libro cada fotograma sale gratis.
var _resumenes: Array = []              ## una entrada por página (`olvidar_resumenes`)


## Lo que el libro enseña de la página `indice` (-1 = la activa): {clave, hechizo, rune, elemento, resumen, tinta_prevista, diferencia, frases, texto, glifos, avisos, notas, vacia}.
func resumen_pagina(indice: int = -1) -> Dictionary:
	var i: int = page if indice < 0 else indice
	if i < 0 or i >= PAGES or i >= pages.size():
		return {}
	_actualizar_resumen(i)
	return _resumenes[i]


func _clave_ficha(ficha: Dictionary) -> String:
	# Con dos sellos la clave tiene que cambiar al cambiar el segundo: si no, el resumen cacheado seguiría diciendo «Fuego» tras añadir el agua.
	return "%s|%s|%s|%s|%s" % [str(ficha["element"]), str(ficha.get("element_q", 1.0)), str(ficha.get("element2", Runes.Type.NONE)), str(ficha.get("element2_q", 1.0)), str(ficha["components"])]


## ¿El libro activo es el AVANZADO (dos sellos por página, dos zonas de dibujo)? Solo ese guarda `element2`; el de siempre queda como estaba.
static func es_avanzado() -> bool:
	return Repertoire.libro == "avanzado"


## La runa con que se LANZA una ficha: la del sello 1 (libro de siempre o un solo sello), el derivado si la pareja reacciona (`CombosSellos`), o null si se anulan.
## Devuelve {rune, estado, id, nombre}: `estado` = CombosSellos.SIN_PAREJA / REACCION / SE_ANULAN / SIN_REACCION; `id` = el derivado ("" si no hay);
## `nombre` = lo que enseña el libro («Magma», «Se anulan», «Fuego»; "" sin elemento). Un `element2` suelto en una ficha NO manda si el libro activo
## no es el avanzado: así una prueba o un cambio de libro no pueden dejar una página de «bosque» con un sello fantasma.
func rune_de_ficha(ficha: Dictionary) -> Dictionary:
	var primera: RuneData = rune_database.get(ficha["element"])
	var salida: Dictionary = {"rune": primera, "estado": CombosSellos.SIN_PAREJA, "id": "", "nombre": "" if primera == null else primera.display_name}
	if not es_avanzado():
		return salida
	var par: Dictionary = CombosSellos.de_ficha(ficha)
	salida["estado"] = par["estado"]
	match String(par["estado"]):
		CombosSellos.REACCION:
			salida["rune"] = par["rune"]
			salida["id"] = par["id"]
			salida["nombre"] = (par["rune"] as RuneData).display_name
		CombosSellos.SE_ANULAN:
			salida["rune"] = null
			salida["nombre"] = "Se anulan"
	return salida


## ¿Los dos sellos de esa página se anulan (fuego + agua, tierra + viento)? La pestaña y el HUD la pintan apagada.
func pagina_anulada(indice: int) -> bool:
	if indice < 0 or indice >= PAGES or indice >= pages.size():
		return false
	return String(rune_de_ficha(pages[indice])["estado"]) == CombosSellos.SE_ANULAN


func _actualizar_resumen(i: int) -> void:
	if i < 0 or i >= PAGES or i >= pages.size():
		return
	var ficha: Dictionary = pages[i]
	var clave: String = _clave_ficha(ficha)
	var previo: Dictionary = _resumenes[i]
	if previo.is_empty() or String(previo["clave"]) != clave:
		volcar_paginas()          # la página cambió: se guarda en Repertoire.paginas (la caché ya la hace gratis cuando no cambió)
	var pareja: Dictionary = rune_de_ficha(ficha)          # libro avanzado: la runa con que se lanza (derivado), no el sello 1
	var rune: RuneData = pareja["rune"]
	var t: Tinta = get("tinta") as Tinta         # solo el lanzador del juego tiene tinta
	var sello: String = "" if t == null else "%d|%d|%s" % [int(ceil(t.actual)), t.frascos, t.pigmento]
	if not previo.is_empty() and String(previo["clave"]) == clave:
		if String(previo["sello"]) != sello and previo["hechizo"] != null:
			# La página es la misma pero ha cambiado la tinta (se gasta, se recupera, otro pigmento): solo se rehacen la tinta prevista y los avisos. La diferencia con el glifo anterior se conserva.
			previo["sello"] = sello
			previo["tinta_prevista"] = Lanzador3D.tinta_prevista(previo["hechizo"], rune, t)
			previo["avisos"] = _avisos_de_pagina(i, ficha, rune, previo["hechizo"], previo["ignorados"], t)
		return
	var montada: Dictionary = Lanzador3D.receta_de_ficha(ficha, rune, t)
	var h: Hechizo = montada["hechizo"]
	var elemento: String = Objetos.elemento_de(rune)
	var vacia: bool = rune == null and (ficha["components"] as Array).is_empty() and String(pareja["estado"]) != CombosSellos.SE_ANULAN
	var anterior: Hechizo = previo.get("hechizo") as Hechizo
	if anterior == null:
		anterior = Lanzador3D.receta_de_ficha({"element": Runes.Type.NONE, "element_q": 1.0, "components": []}, null)["hechizo"]
	var cambio_elemento: bool = String(previo.get("elemento", "")) != elemento
	# 7/12/2026 (Pablo, D02): el TOQUE BÁSICO (fuego o agua sin glifos) tiene otro tamaño y otra tinta que el hechizo base, pero eso no es «lo que cambió un glifo»: ni se explica como cambio ni
	# se usa de punto de partida (el primer glifo se compara con la receta base de siempre).
	if anterior != null and anterior.toque and rune != null:
		anterior = (Lanzador3D.Receta3D.new(Vector2.RIGHT)).hechizo(rune)
	var dif: Array = [] if (h == null or cambio_elemento or h.toque) else h.diferencia(anterior)
	var frases: Array = Hechizo.frases_cambio(dif)
	var texto: String = Hechizo.texto_cambio(dif)
	if cambio_elemento and rune != null:
		texto = "Elemento: %s" % rune.display_name
	var glifos: Array = []
	for d in dif:
		var g: String = String((d as Dictionary)["glifo"])
		if g != "" and not glifos.has(g):
			glifos.append(g)
	var ignorados: PackedStringArray = (montada["receta"] as RefCounted).get("ignorados")
	var avisos: Array[String] = _avisos_de_pagina(i, ficha, rune, h, ignorados, t)
	# Libro avanzado: el título de la página con dos sellos, «Magma · flecha ×2» (o «Se anulan»). Con un solo sello queda "" y el libro no pinta nada de más.
	var estado_pareja: String = String(pareja["estado"])
	var titulo: String = ""
	if estado_pareja != CombosSellos.SIN_PAREJA:
		var partes: PackedStringArray = PackedStringArray([String(pareja["nombre"])])
		var cuentas: Dictionary = {}
		for g in (montada["glifos"] as Array):
			var nombre_g: String = Sigils.nombre_visible(String(g))
			cuentas[nombre_g] = int(cuentas.get(nombre_g, 0)) + 1
		if estado_pareja != CombosSellos.SE_ANULAN:
			for nombre_g in cuentas:
				partes.append(String(nombre_g) if int(cuentas[nombre_g]) == 1 else "%s ×%d" % [nombre_g, int(cuentas[nombre_g])])
		titulo = " · ".join(partes)       # («Se anulan» y «Sin reacción» como aviso los pone `_avisos_de_pagina`)
	_resumenes[i] = {"clave": clave, "sello": sello, "ignorados": ignorados, "hechizo": h, "rune": rune, "elemento": elemento, "resumen": h.resumen() if h != null else {},
		"tinta_prevista": Lanzador3D.tinta_prevista(h, rune, t) if h != null else 0.0, "diferencia": dif, "frases": frases, "texto": texto, "glifos": glifos,
		"avisos": avisos, "notas": Lanzador3D.notas_de(h), "vacia": vacia,
		"pareja": estado_pareja, "nombre": String(pareja["nombre"]), "titulo": titulo,
		"orden_glifos": h.orden_glifos.duplicate() if h != null else []}      # C2: el orden de dibujo (flecha antes de repetición = ráfaga); la clave de la ficha ya lo distingue


## Los avisos de una página: lo que falta (elemento, glifos; con el texto de `cast_page`) y los de `Lanzador3D.avisos_de` (altura, sin uso, tinta). Una página sin nada dibujado no avisa de nada.
func _avisos_de_pagina(i: int, ficha: Dictionary, rune: RuneData, h: Hechizo, ignorados: PackedStringArray, t: Tinta) -> Array[String]:
	var avisos: Array[String] = []
	# Libro avanzado: dos opuestos no son «sin elemento», son una página que no se lanza; y una pareja fuera de la tabla avisa de que se lanza el sello 1.
	var estado_pareja: String = String(rune_de_ficha(ficha)["estado"])
	if estado_pareja == CombosSellos.SE_ANULAN:
		avisos.append("Se anulan")
		return avisos
	if estado_pareja == CombosSellos.SIN_REACCION:
		avisos.append("Sin reacción")
	if rune == null and (ficha["components"] as Array).is_empty():
		return avisos
	if rune == null:
		avisos.append("Sin elemento")
	elif (ficha["components"] as Array).is_empty() and Objetos.elemento_de(rune) != "tierra" and not Hechizo.es_toque_de(Objetos.elemento_de(rune), 0):      # 7/12/2026 (Pablo, D02): fuego y agua sin glifos son un toque básico, no un fallo
		avisos.append("A la página %d le falta algún glifo" % (i + 1))
	avisos.append_array(Lanzador3D.avisos_de(h, rune, ignorados, t))
	return avisos


## --- Interfaz pública, la que usa el grimorio ---

## Recibe un trazo ya capturado y el SECTOR del círculo donde se dibujó,
## ya convertido en vector unitario por el grimorio (que es quien conoce
## la geometría del libro; aquí solo nos llega "hacia allá", o ZERO si
## se dibujó sobre el núcleo).
##
## LO QUE DECIDE EL SIGNIFICADO ES DÓNDE SE DIBUJA, NO QUÉ FORMA TIENE:
##   - en el NÚCLEO  -> es el elemento
##   - en un SECTOR  -> es un componente, en la dirección de ese sector
##
## Antes lo decidía la forma (cerrada = elemento, recta = patrón), y eso
## dejaba fuera cualquier gesto abierto: un semicírculo no se cierra, así
## que jamás habría podido ser un elemento. Mirar la posición en vez de
## la forma libera por completo el vocabulario de gestos, y de paso
## elimina una heurística frágil.
## Recibe un GESTO COMPLETO: una lista de trazos, porque un sello puede
## necesitar varios (un palo y una base, dos arcos, tres líneas).
func add_gesture(strokes: Array, sector: Vector2) -> void:
	if strokes.is_empty():
		return

	stroke_points.clear()
	for p in strokes[0]:
		stroke_points.append(p)

	# Un gesto de varios trazos nunca es "demasiado corto": el trazo
	# suelto y minúsculo sí, pero tres líneas cortas son un gesto válido.
	if strokes.size() == 1 and _get_total_length() < MIN_STROKE_LENGTH:
		print("Trazo demasiado corto, ignorado")
		Sfx.play(self, "sello_no")                      # 31/10 (tarea U1): antes era un rechazo mudo
		_feedback("Trazo demasiado corto")
		return

	if sector == Vector2.ZERO:
		_add_element(strokes)
	else:
		# TODO GESTO DE SECTOR PASA POR EL $P, tenga un trazo o siete.
		#
		# Antes solo pasaban los de varios trazos, y esa condición era el
		# bug: el rombo, la levitación y la barrera se dibujan DE UN SOLO
		# TRAZO, así que jamás llegaban al reconocedor. Caían directos al
		# atajo del producto escalar, que solo sabe devolver tres cosas, y
		# de ahí que en la partida todo saliera flecha o pilar. No es que
		# los reconociera mal: es que ni los miraba.
		#
		# Medido sobre las plantillas ya grabadas, los seis sellos se
		# distinguen entre sí SIN UNA SOLA CONFUSIÓN (margen mediano del
		# 50% al 324%, muy por encima del corte del 30%). La puntería
		# estaba; lo que faltaba era dejarla trabajar.
		_add_sigil_gesture(strokes, sector)


## Un sello se compara SOLO contra sellos, nunca contra los elementos.
func _add_sigil_gesture(strokes: Array, sector: Vector2) -> void:
	var con_rectos: bool = METODO_TRAZO == "rectos"
	if not con_rectos and not gesture_library.has_any(GestureLibrary.SIGILS):
		print("Aún no hay sellos grabados.")
		_add_component(sector)
		return

	# 18/10 (diario 156): lo que ya hacía Spellcaster (el 2D) y esta clase, la del juego 3D, no tenía. UNA raya de UN trazo es el sello `linea` (ᛁ) sin
	# pasar por el $P, si el jugador lo conoce; si no lo conoce, sigue siendo el atajo de siempre (componente sin sello). Entra como `linea_x` o
	# `linea_z` (`_nombre_linea`): sin eso la receta V2 no vería nunca ᛁ (`Receta3D` solo conoce las dos lecturas) y el libro no tendría qué enseñar.
	if strokes.size() == 1 and _is_straight(strokes):
		# 10/12/2026: ᛁ se partió en Haz (horizontal) y Muro (vertical). Con alguno de los dos, la raya entra con su orientación y `add_sigil` rechaza, con aviso, la que aún no se conoce.
		if Repertoire.linea_activa() and Sigils.is_known("linea"):
			var nombre_raya: String = _nombre_linea()
			if Repertoire.sigil_active(Sigils.repertorio_de(nombre_raya)):
				Sfx.play(self, "sello_ok", tono_acierto)
			PlayLog.event("trazo", {"tipo": "glifo", "nombre": "linea", "margen": 9.99, "calidad": 1.0, "girado": false, "raya": true})
			add_sigil(sector, nombre_raya, 1.0)
		else:
			_add_component(sector)
		return

	var result: Dictionary = _reconocer_glifo_rectos(strokes) if con_rectos else _reconocer_glifo(strokes, sector)
	var metodo: String = String(result.get("metodo", "plantillas"))

	# Se imprime también el RIVAL. Un rechazo sin rival no se puede
	# arreglar: "barrera al 4%" parece mala suerte, y "barrera contra
	# rombo al 4%" dice exactamente qué hay que tocar.
	if metodo == "rectos":
		print("[rectos sello] leído ", result.get("secuencia", ""), " -> ", result["name"], " vs ", result["second_name"],
			"  desviación ", result.get("desviacion", 0), "" if result["accepted"] else "  -> RECHAZADO")
	else:
		print("[$P sello] ", result["name"], " vs ", result["second_name"],
			"  margen ", "%.0f%%" % (100.0 * minf(result["margin"], 9.99)),
			"" if result["accepted"] else "  -> RECHAZADO",
			"  (girado)" if result.get("girado", false) else "")

	if result["accepted"] and Sigils.is_known(result["name"]):
		# Un sello reconocido pero no activo se rechaza AQUÍ, antes del
		# sonido de acierto: si no, sonaría "ok" y a continuación "no".
		if not Repertoire.sigil_active(result["name"]):
			_refuse_locked("sello", result["name"])
			return
		Sfx.play(self, "sello_ok", tono_acierto)
		PlayLog.event("trazo", {"tipo": "glifo", "nombre": result["name"],
			"margen": snappedf(result["margin"], 0.01),
			"calidad": snappedf(result.get("quality", 1.0), 0.01),
			"girado": result.get("girado", false), "metodo": metodo})
		# Si el $P reconoce `linea` (plantilla grabada), entra también con su orientación: `linea` a secas no existe en la receta V2.
		add_sigil(sector, _nombre_linea() if String(result["name"]) == "linea" else String(result["name"]), result.get("quality", 1.0))
		return

	# EL ATAJO YA NO ES LA RED DE SEGURIDAD DE TODO.
	#
	# Que un sello rechazado se convirtiera calladamente en una flecha era
	# cómodo y era mentira: el juego respondía con total seguridad —"Sello
	# 'flecha'"— a un gesto que no había entendido, así que nunca te
	# enterabas de que había que repetirlo. Y encima premiaba el fallo con
	# el sello más potente, que es exactamente al revés de lo que enseña
	# un buen reconocedor.
	#
	# El atajo sigue existiendo, porque una raya recta ES el azúcar
	# deliberado del trazo simple. Pero solo para eso: para una raya.
	# Cualquier otra cosa rechazada se dice en voz alta.
	if _is_straight(strokes):
		_add_component(sector)
	else:
		Sfx.play(self, "sello_no")
		print("No he reconocido ese sello. Vuelve a dibujarlo.")
		_feedback("No reconocido · se parece a: %s" % _nombre_visible(result["name"]))
		PlayLog.event("fallo", {"tipo": "glifo", "parece": result["name"],
			"rival": result["second_name"], "margen": snappedf(result["margin"], 0.01), "metodo": metodo})


## Reconoce un glifo por TRAZOS RECTOS (TrazosRectos.SELLOS). Sin girar por sector: las direcciones se leen respecto a la página.
## Los sellos sin entrada en la tabla (levitacion, amplificar, retardo, atraccion, espejo) siguen por el $P: si los rectos no
## aceptan nada y hay plantillas grabadas de esos sellos, se prueba el $P SOLO contra ellos.
func _reconocer_glifo_rectos(strokes: Array) -> Dictionary:
	var r: Dictionary = TrazosRectos.reconocer(strokes, TrazosRectos.SELLOS)
	r["metodo"] = "rectos"
	r["girado"] = false
	if r["accepted"]:
		return r
	var plantillas: Dictionary = {}
	var activos: PackedStringArray = []
	for nombre in GestureLibrary.SIGILS:
		if TrazosRectos.SELLOS.has(nombre) or nombre == "linea":
			continue
		var propias: Dictionary = gesture_library.templates_for(PackedStringArray([nombre]))
		if propias.has(nombre) and not (propias[nombre] as Array).is_empty():
			plantillas[nombre] = propias[nombre]
			if Repertoire.sigil_active(nombre):
				activos.append(nombre)
	if plantillas.size() < 2:
		return r
	var p: Dictionary = GestureRecognizer.recognize(strokes, plantillas, activos)
	if not p["accepted"]:
		return r
	p["metodo"] = "plantillas"
	p["girado"] = false
	return p


## Nombre con el que se registra la raya sola: según cómo se dibujó respecto a la PÁGINA, horizontal -> `linea_x` (ancho), vertical -> `linea_z`
## (profundidad); ver Sigils.orientacion_linea. Se mide sobre `stroke_points` tal cual: la raya queda FUERA del giro hacia el centro
## (GestureLibrary.giro_glifo), que cambiaría la orientación que el jugador dibujó. Misma función que en spellcaster.gd.
func _nombre_linea() -> String:
	if stroke_points.size() < 2:
		return "linea"
	return Sigils.orientacion_linea(stroke_points[0], stroke_points[stroke_points.size() - 1])


## Reconoce un glifo dibujado en un sector. Con ROTAR_POR_SECTOR se prueba también
## el trazo GIRADO como si el sector fuera el de la derecha, y se queda lo que
## mejor se reconozca: así una flecha dibujada "hacia fuera" en cualquier sector
## vale, y las plantillas grabadas en otro sector siguen valiendo.
func _reconocer_glifo(strokes: Array, sector: Vector2) -> Dictionary:
	var plantillas: Dictionary = gesture_library.templates_for(GestureLibrary.SIGILS)
	var activos: PackedStringArray = Repertoire.active_sigils_gestos()
	var directo: Dictionary = GestureRecognizer.recognize(strokes, plantillas, activos)

	if not ROTAR_POR_SECTOR or absf(sector.angle()) < 0.01:
		return directo

	var giro: float = -sector.angle()
	var girados: Array = []
	for trazo in strokes:
		var nuevo: Array = []
		for punto in trazo:
			nuevo.append((punto as Vector2).rotated(giro))
		girados.append(nuevo)

	var girado: Dictionary = GestureRecognizer.recognize(girados, plantillas, activos)
	girado["girado"] = true

	var mejor_girado: bool = false
	if girado["accepted"] and not directo["accepted"]:
		mejor_girado = true
	elif girado["accepted"] == directo["accepted"] and girado["margin"] > directo["margin"]:
		mejor_girado = true
	return girado if mejor_girado else directo


## Nombre de un gesto para enseñarlo; vacío si no hay ninguno.
func _nombre_visible(nombre: String) -> String:
	return Sigils.nombre_visible(nombre) if nombre != "" else "?"


## ¿Es el gesto una simple raya?
##
## Se mide comparando el RECORRIDO con la distancia de punta a punta: una
## línea recta vale 1.0 y cualquier símbolo se dispara enseguida. Medido
## sobre las plantillas ya grabadas, el sello más recto que existe da 1.18
## y las medianas van de 1.74 a 15.87, así que el corte en 1.25 separa sin
## rozar a nadie. Un trazo hecho a pulso ronda 1.02-1.10.
const STRAIGHT_RATIO: float = 1.25


func _is_straight(strokes: Array) -> bool:
	if strokes.size() != 1:
		return false

	var recorrido: float = _get_total_length()
	var punta_a_punta: float = stroke_points[0].distance_to(stroke_points[-1])
	if punta_a_punta < 1.0:
		return false

	return recorrido / punta_a_punta <= STRAIGHT_RATIO


func _add_element(strokes: Array) -> void:
	_parecido = ""
	_calidad_elemento = 1.0
	var rune: Runes.Type = _recognize_shape(strokes)

	if rune == Runes.Type.NONE:
		Sfx.play(self, "sello_no")
		print("No he reconocido esa forma.")
		if _parecido != "":
			_feedback("No reconocido · se parece a: %s" % _parecido)
		return

	# SE RECONOCE CONTRA TODAS LAS PLANTILLAS Y SE FILTRA DESPUÉS, no al
	# revés. Filtrar antes dejaría al reconocedor comparando contra una o
	# dos plantillas (con una sola ni siquiera funciona: pide al menos dos)
	# y cualquier garabato acabaría siendo "el elemento que sí tienes".
	# Reconociendo entre todas, un gesto parecido a una runa aún bloqueada
	# FALLA en vez de convertirse en otra, que es lo que pide el diseño.
	var gesture_name: String = _gesture_name_of(rune)
	if not Repertoire.element_active(gesture_name):
		_refuse_locked("elemento", gesture_name)
		return

	# Un elemento nuevo sustituye al anterior: solo hay uno por hechizo,
	# y así rectificar es simplemente volver a dibujarlo.
	# (Libro avanzado: hay dos medallones y el tercero sustituye al más antiguo; lo resuelve `_poner_sello`.)
	Sfx.play(self, "sello_ok", tono_acierto)
	_poner_sello(rune, _calidad_elemento)
	PlayLog.event("trazo", {"tipo": "elemento", "nombre": gesture_name,
		"calidad": snappedf(_calidad_elemento, 0.01), "metodo": METODO_TRAZO})
	print("Elemento: ", rune_database[rune].display_name)
	_actualizar_resumen(page)


## Pone un sello en la página activa y apunta cómo deshacerlo. Libro de siempre: sustituye al único (como hacía `_add_element`).
## Libro AVANZADO (dos medallones): el primero va al 1, el segundo al 2 y el tercero SUSTITUYE AL MÁS ANTIGUO (`element_viejo`), no siempre al 1:
## con fuego, agua, tierra la página queda tierra + agua, y un cuarto sello (viento) sustituiría al agua, que ya es el más viejo.
## El historial guarda una FOTO de los dos medallones: con solo el valor anterior del 1, deshacer un tercer sello dejaría el medallón 2 mal.
func _poner_sello(rune: Runes.Type, calidad: float) -> void:
	var p: Dictionary = pages[page]
	var foto: Dictionary = {"kind": "element", "previous": p["element"], "previous_q": p["element_q"]}
	if not es_avanzado() or sellos_por_pagina == 1:
		undo_history.append(foto)
		current_element = rune
		p["element_q"] = calidad
		return
	foto["previous2"] = p["element2"]
	foto["previous2_q"] = p["element2_q"]
	foto["previous_viejo"] = p["element_viejo"]
	undo_history.append(foto)
	if p["element"] == Runes.Type.NONE:
		p["element"] = rune
		p["element_q"] = calidad
		p["element_viejo"] = 1
	elif p["element2"] == Runes.Type.NONE:
		p["element2"] = rune
		p["element2_q"] = calidad
		p["element_viejo"] = 1
	elif int(p["element_viejo"]) == 1:
		p["element"] = rune
		p["element_q"] = calidad
		p["element_viejo"] = 2
	else:
		p["element2"] = rune
		p["element2_q"] = calidad
		p["element_viejo"] = 1
	# Dos sellos que reaccionan descubren su runa derivada: se pinta en color en la página derecha y la mano la escribe. Va aquí y no al lanzar porque `_preparar_pagina`
	# vive en Lanzador3D y la reacción ya se ve al cerrar el segundo sello. Deshacer no la «des-descubre»: lo aprendido, aprendido.
	var pareja: Dictionary = CombosSellos.de_ficha(p)
	if String(pareja["estado"]) == CombosSellos.REACCION:
		Repertoire.descubrir_derivado(String(pareja["id"]))


## El nombre del gesto de un elemento (la clave de Repertoire) a partir
## de su tipo. Es GESTURE_TO_RUNE al revés; vacío si no está.
func _gesture_name_of(rune: Runes.Type) -> String:
	for gesture_name in GESTURE_TO_RUNE:
		if GESTURE_TO_RUNE[gesture_name] == rune:
			return gesture_name
	return ""


## Se dice en voz alta, con sonido de rechazo. Que una runa bloqueada no
## haga NADA sin avisar es el peor caso: el jugador creería que ha dibujado
## mal y seguiría intentándolo. Así sabe que es la runa, no su pulso.
func _refuse_locked(kind: String, gesture_name: String) -> void:
	Sfx.play(self, "sello_no")
	print("Aún no conoces ese ", kind, ": '", gesture_name, "'.")
	var linea: String = Sigils.aviso_linea_desconocida(gesture_name)          # 10/12: «Aún no conoces el Muro» / «el Haz»
	_feedback(linea if linea != "" else "Aún no conoces '%s'" % gesture_name)
	PlayLog.event("fallo", {"tipo": "bloqueado", "parece": gesture_name})


## Un trazo recto en un sector es el atajo del sello equivalente: el
## trazo es azúcar, el sello es el lenguaje. Por eso lo primero que se
## hace es traducirlo a un nombre de sello y a partir de ahí los dos
## caminos son el mismo.
func _add_component(sector: Vector2) -> void:
	var pattern: Runes.Pattern = _pattern_of_stroke(sector)
	add_sigil(sector, Sigils.PATTERN_AS_SIGIL[pattern])


## 22/12/2026 (Pablo: un hechizo lleva 6 glifos como máximo): sin tope de huecos (0) o con uno mayor, manda `Hechizo.MAX_GLIFOS`. Ya no hay tope de glifos CONOCIDOS, así que este es el único
## techo: vale igual al dibujar, al equipar un glifo nuevo y al cargar una partida.
static func limite_glifos() -> int:
	return Hechizo.MAX_GLIFOS if Repertoire.max_sigils_per_page <= 0 else mini(Repertoire.max_sigils_per_page, Hechizo.MAX_GLIFOS)


## Añade un sello a un sector. Si ese sector ya tenía algo dibujado, el
## sello se SUMA a lo que hubiera: así es como se combinan.
##
## EL FILTRO DE EJE SE APLICA AQUÍ y no en cada sitio que añade sellos,
## porque aquí pasan los dos caminos —el $P y el atajo de la raya— y una
## regla que se pueda esquivar por uno de los dos no es una regla.
func add_sigil(sector: Vector2, sigil_name: String, calidad: float = 1.0) -> void:
	# LAS RUNAS INACTIVAS NO PASAN. Va aquí y no solo en el reconocedor
	# porque por esta función entran los dos caminos (el $P y la raya
	# recta), y una regla que se pueda esquivar por uno de los dos no es
	# una regla. Es la misma razón por la que vive aquí el filtro de eje.
	# 18/10: se pregunta por el sello del REPERTORIO (`linea_x` y `linea_z` son los dos usos del mismo sello `linea`; en el resto es el mismo nombre).
	if not Repertoire.sigil_active(Sigils.repertorio_de(sigil_name)):
		_refuse_locked("sello", sigil_name)
		return

	# Con el ratón apuntando, el sector ya no dice hacia dónde sale el hechizo,
	# así que "una flecha vuela plana" no tiene con qué comprobarse: la
	# restricción de eje solo existe cuando manda el sector.
	# Libro avanzado: el glifo se coloca solo en un hueco de la corona; ese «sector» no es una dirección de disparo y no puede vetar la flecha.
	if not Repertoire.aim_with_mouse and not es_avanzado() and not Sigils.allowed_on(sigil_name, sector):
		print("'", sigil_name, "' no vale hacia ahí: una flecha vuela plana.",
			" Prueba con levitación, barrera o pilar.")
		Sfx.play(self, "sello_no")                      # 31/10 (tarea U1): antes era un rechazo mudo
		_feedback("'%s' no vale hacia ahí" % sigil_name)
		return

	# EL PRESUPUESTO DE SELLOS. Se comprueba después del eje a propósito: si
	# el sello no valía hacia ahí, ese es el motivo que hay que decir.
	var limite: int = limite_glifos()
	if sigils_used() >= limite:
		Sfx.play(self, "sello_no")
		print("Ya has usado los ", limite, " glifos de esta página.",
			" Quita uno (clic derecho sobre él) si quieres cambiarlo.")
		_feedback("Página llena: %d glifos" % limite)
		return

	# LA REGLA DEL LIBRO (3.1, DISENO_FUTURO §3): con el raton apuntando, UN GLIFO POR SECTOR.
	# El sector es un hueco: ocupado, el segundo trazo se rechaza con aviso, no en silencio.
	# (Sin raton cada sector sigue siendo un componente y los sellos se suman, como siempre.)
	# (Libro avanzado: cada glifo ocupa un hueco de la corona aunque no se apunte con el ratón.)
	if (Repertoire.aim_with_mouse or es_avanzado()) and _sector_ocupado(sector):
		Sfx.play(self, "sello_no")
		var puesto: String = String(_component_at(sector)["sigils"][0])
		print("Hueco ocupado: ya hay '", puesto, "' ahi. Borra con clic derecho o usa otro sector.")
		_feedback("Hueco ocupado: ya hay '%s'" % puesto)
		PlayLog.event("fallo", {"tipo": "hueco_ocupado", "nuevo": sigil_name, "ocupado": puesto})
		return

	# REGLA DEL MUNDO «rayo o muro» (1/12/2026, Pablo): la ᛁ contraria a las que ya hay borra todas las ᛁ de la página y no entra. Va después de los
	# rechazos de siempre: si el hueco estaba ocupado o la página llena, ese es el motivo y no se borra nada.
	if _hay_forma_que_choca(sigil_name):
		_anular_lineas(sigil_name, sector)
		return

	var component := _component_at(sector)
	component["sigils"].append(sigil_name)
	component["quality"].append(clampf(calidad, 0.0, 1.0))

	undo_history.append({"kind": "sigil", "direction": sector})
	print("Sello '", sigil_name, "' hacia ", sector,
		"  ->  ", component["sigils"])
	_actualizar_resumen(page)


## ¿La página activa lleva algún glifo de Forma que choca con `nombre` (regla «una sola forma por hechizo», `Sigils.formas_chocan`)?
## 22/12/2026: antes solo miraba la ᛁ contraria; ahora lee la tabla de categorías.
func _hay_forma_que_choca(nombre: String) -> bool:
	for component in current_components:
		for s in (component["sigils"] as Array):
			if Sigils.formas_chocan(String(s), nombre):
				return true
	return false


## 10/12/2026: cuántas veces ha borrado el libro las líneas de una página por la regla «Haz o Muro» (el libro rojo lo mira para enseñar el aviso aunque la página haya cambiado).
var anulaciones_lineas: int = 0


## Regla «Haz o Muro» (antes «rayo o muro»): quita de la página activa TODAS las ᛁ (las dos orientaciones) con su calidad y su paso de deshacer; la nueva (`nuevo`) no se escribe.
## Rechazo sutil: el sonido de pasar página (no el «sello_no» de un error), el aviso `Sigils.AVISO_LINEAS_SIN_MEZCLA` en el libro y la señal `lineas_anuladas` para el VFX.
func _anular_lineas(nuevo: String, sector_nuevo: Vector2) -> void:
	var vaciados: Array = []
	var quitados: Array = []
	for component in current_components.duplicate():
		var sellos: Array = component["sigils"]
		var calidades: Array = component["quality"]
		var n_quitados: int = 0
		for k in range(sellos.size() - 1, -1, -1):
			if Sigils.formas_chocan(String(sellos[k]), nuevo):          # 22/12/2026: antes «es una ᛁ»; ahora, «choca con la forma nueva»
				quitados.append(String(sellos[k]))
				sellos.remove_at(k)
				if k < calidades.size():
					calidades.remove_at(k)
				n_quitados += 1
		if n_quitados == 0:
			continue
		var dir: Vector2 = component["direction"]
		vaciados.append(dir)
		# El historial de deshacer quita «el último sello de su sector»: se le retiran tantos pasos de ese sector como sellos se han ido, empezando por los más recientes.
		var hist: Array = undo_history
		for k in range(hist.size() - 1, -1, -1):
			if n_quitados == 0:
				break
			var paso: Dictionary = hist[k]
			if String(paso.get("kind", "")) == "sigil" and (paso["direction"] as Vector2).is_equal_approx(dir):
				hist.remove_at(k)
				n_quitados -= 1
		if sellos.is_empty():
			current_components.erase(component)
	Sfx.play_ui("pagina", DB_DESHACER)
	anulaciones_lineas += 1
	_feedback(Sigils.AVISO_LINEAS_SIN_MEZCLA, 2.2)          # 10/12: dice por qué se borró (Haz y Muro son dos glifos, pero en una página solo cabe una geometría)
	print("Regla «rayo o muro»: '", nuevo, "' choca con ", quitados, "; se borran las líneas de la página.")
	PlayLog.event("fallo", {"tipo": "lineas_anuladas", "nuevo": nuevo, "borrados": quitados})
	_actualizar_resumen(page)
	lineas_anuladas.emit(vaciados, nuevo, sector_nuevo)


## --- PONER RUNAS DIRECTAMENTE (pruebas) ---
##
## Lo que hace el reconocedor al aceptar un trazo, sin el trazo. Lo usa la paleta de
## pruebas (rune_palette.gd). Pasa por los mismos filtros: runa activa, límite de
## sellos por página, deshacer.
func place_element(gesture_name: String) -> void:
	if not GESTURE_TO_RUNE.has(gesture_name):
		return
	if not Repertoire.element_active(gesture_name):
		_refuse_locked("elemento", gesture_name)
		return
	Sfx.play(self, "sello_ok")
	_poner_sello(GESTURE_TO_RUNE[gesture_name], 1.0)
	print("Elemento (paleta): ", gesture_name)
	_actualizar_resumen(page)


## Sin ratón, todos los glifos puestos así van al mismo sector (la derecha). Con el ratón
## apuntando el sector es un hueco y rige un glifo por sector: cada uno va al primer hueco libre.
func place_sigil(sigil_name: String) -> void:
	# Con el raton, un glifo por sector: la paleta va ocupando el primer hueco libre.
	var hueco: Vector2 = Vector2.RIGHT
	if Repertoire.aim_with_mouse or es_avanzado():
		hueco = _primer_hueco_libre()
	add_sigil(hueco, sigil_name, 1.0)


## Los sectores del libro: ocho, el primero a la derecha (los mismos que calcula Spellbook).
const HUECOS: int = 8

## Libro AVANZADO: los 6 huecos de glifo de la corona del círculo mágico, como ángulos en grados (0 = derecha, sentido horario en pantalla; −90 = arriba).
## Su «sector» es la dirección unitaria de cada ángulo y SOLO sirve para saber qué hueco está ocupado: no cambia el hechizo. El libro dibuja cada hueco en
## su posición (`LIBROS["avanzado"]` de spellbook.gd) a partir de estos mismos ángulos, para que el hueco que dice el código y el que ve el jugador no puedan separarse.
const CORONA_ANGULOS: Array = [-90.0, -30.0, 30.0, 90.0, 150.0, 210.0]


## La dirección unitaria del hueco `i` de la corona del libro avanzado.
static func dir_corona(i: int) -> Vector2:
	var a: float = deg_to_rad(float(CORONA_ANGULOS[clampi(i, 0, CORONA_ANGULOS.size() - 1)]))
	return Vector2(cos(a), sin(a))


func _sector_ocupado(sector: Vector2) -> bool:
	for component in current_components:
		if component["direction"].is_equal_approx(sector) and not component["sigils"].is_empty():
			return true
	return false


## El primer sector sin glifo; si estan todos llenos, la derecha (add_sigil lo rechazara).
func _primer_hueco_libre() -> Vector2:
	if es_avanzado():
		for i in range(huecos_abiertos()):
			if not _sector_ocupado(dir_corona(i)):
				return dir_corona(i)
		return dir_corona(CORONA_ANGULOS.size() - 1)       # todos llenos: `add_sigil` lo rechaza («Página llena» u «Hueco ocupado»)
	for i in range(HUECOS):
		var angulo: float = TAU / float(HUECOS) * float(i)
		var dir := Vector2(cos(angulo), sin(angulo))
		if not _sector_ocupado(dir):
			return dir
	return Vector2.RIGHT


## Cuántos sellos lleva la PÁGINA ACTIVA en total, sumando todos los
## sectores. Lo usa el libro para enseñar el contador.
func sigils_used() -> int:
	var total: int = 0
	for component in current_components:
		total += component["sigils"].size()
	return total


## Busca el componente de ese sector, o lo crea si es el primero que
## cae ahí. Los sellos del mismo sector modifican el mismo componente;
## los de sectores distintos son componentes independientes.
func _component_at(sector: Vector2) -> Dictionary:
	for component in current_components:
		if component["direction"].is_equal_approx(sector):
			return component

	var created := {"direction": sector, "sigils": [], "quality": []}
	current_components.append(created)
	return created


## Qué patrón pide un trazo recto, según hacia dónde va EN RELACIÓN a su
## sector. No hacen falta símbolos nuevos ni tocar el reconocedor: la
## información ya estaba en el trazo, solo había que leerla.
##
##   hacia fuera (alejándose del centro) -> FLECHA
##   hacia dentro (volviendo al centro)  -> PILAR
##   de lado (cruzando el sector)        -> BARRERA
##
## El producto escalar mide justo eso: vale 1 si el trazo va exactamente
## hacia fuera, -1 si va exactamente hacia dentro, y 0 si es perpendicular.
func _pattern_of_stroke(sector: Vector2) -> Runes.Pattern:
	var stroke_direction: Vector2 = (stroke_points[-1] - stroke_points[0]).normalized()
	var alignment: float = stroke_direction.dot(sector)

	if alignment > ALIGNMENT_THRESHOLD:
		return Runes.Pattern.ARROW
	elif alignment < -ALIGNMENT_THRESHOLD:
		return Runes.Pattern.PILLAR

	return Runes.Pattern.BARRIER


## El elemento elegido, o null si aún no hay ninguno. Devuelve el
## RuneData completo, no el tipo: así el libro puede pintar su color y su
## nombre sin conocer la lista de elementos que existen.
func current_element_data() -> RuneData:
	if current_element == Runes.Type.NONE:
		return null
	return rune_database.get(current_element)


## Los componentes dibujados hasta ahora. El grimorio los usa para pintar
## el glifo que toca en cada sector ocupado.
func components() -> Array:
	return current_components


## 10/11: cuántos huecos de la corona están ABIERTOS en el libro avanzado (los primeros N, en el orden de CORONA_ANGULOS). Los demás se ven tapados y no admiten
## glifo. Sale de la progresión (`Repertoire.max_sigils_per_page`, que fija el libro y suben los engarces: `Mejoras`); 0 = sin límite, los seis.
static func huecos_abiertos() -> int:
	var n: int = Repertoire.max_sigils_per_page
	return CORONA_ANGULOS.size() if n <= 0 else clampi(n, 0, CORONA_ANGULOS.size())


## 10/11: quita el glifo del hueco `i` de la corona (libro avanzado), sea el último puesto o no. Lo que se deshaga después ya no lo cuenta. Devuelve si había algo.
func quitar_glifo_hueco(i: int) -> bool:
	if i < 0 or i >= CORONA_ANGULOS.size():
		return false
	var dir: Vector2 = dir_corona(i)
	for component in current_components:
		if (component["direction"] as Vector2).is_equal_approx(dir) and not (component["sigils"] as Array).is_empty():
			current_components.erase(component)
			var hist: Array = undo_history                # la de la página (propiedad sin setter): se limpia en su sitio
			for k in range(hist.size() - 1, -1, -1):
				var paso: Dictionary = hist[k]
				if String(paso.get("kind", "")) == "sigil" and (paso["direction"] as Vector2).is_equal_approx(dir):
					hist.remove_at(k)
			# 29/12/2026 (Pablo: «sonido sutil de borrado al borrar un glifo»): el raspador sobre el pergamino en vez de la hoja que se vuelve (ese sigue siendo «deshacer»).
			if Sfx.CATALOGO.has(SONIDO_QUITAR_GLIFO):
				Sfx.play_ui(SONIDO_QUITAR_GLIFO)
			else:
				Sfx.play_ui("pagina", DB_DESHACER)
			_actualizar_resumen(page)
			return true
	return false


## 31/12: el sello ganado en un cofre queda escrito en la primera página LIBRE (sin nada escrito por ella) y esa página queda seleccionada. Nunca pisa una página suya.
## Devuelve el índice, o -1 si no hay ninguna libre (no se toca nada).
func equipar_sello_nuevo(id: String) -> int:
	if not GESTURE_TO_RUNE.has(id) or not Repertoire.element_active(id):
		return -1
	for k in range(mini(PAGES, mini(pages.size(), Repertoire.pages_available(PAGES)))):
		if not pagina_libre(k):
			continue
		select_page(k)
		if page != k:
			continue
		_poner_sello(GESTURE_TO_RUNE[id], 1.0)
		_actualizar_resumen(k)
		return k
	return -1


## ¿No hay en esta página nada escrito: ni sello, ni glifos, ni réplica, ni nombre puesto por ella?
func pagina_libre(k: int) -> bool:
	var p: Dictionary = pages[k]
	if p["element"] != Runes.Type.NONE or p.get("element2", Runes.Type.NONE) != Runes.Type.NONE or bool(p.get("nombre_propio", false)):
		return false
	for c in (p["components"] as Array):
		if not (c["sigils"] as Array).is_empty():
			return false
	var hijo: Variant = p.get("hijo")                     # (las `letras` sueltas no se ven sin su símbolo: no cuentan)
	return not (hijo is Dictionary and (String((hijo as Dictionary).get("elemento", "")) != "" or ((hijo as Dictionary).get("glifos", []) as Array).any(func(g): return String(g) != "")))


## H6 (23/11, «como Zelda»): el glifo que se ACABA de conseguir se deja escrito en una página, listo para usar, y esa página queda seleccionada. Devuelve el índice de la página o -1.
## Primero busca una página SIN glifos (vacía o solo con sello) y le escribe sello + este glifo solo (el sello de la página, o el de la activa, o el primero que se tenga). Si no hay, elige la ACTIVA si tiene sello y un hueco libre; si no, la primera página (entre las que tienes) con sello y hueco libre. Va por `add_sigil`, el mismo camino que el trazo del libro,
## así que respeta el presupuesto de glifos por página (`Repertoire.max_sigils_per_page`), los huecos del libro activo, el nombre automático (H16) y el guardado (`volcar_paginas`).
## Si no cabe en ninguna NO toca nada (ni siquiera la página seleccionada): quien lo llama avisa «Escríbelo en el libro». No toca `Repertoire._por_escribir`: el libro sigue anotando el glifo.
func equipar_glifo_nuevo(id: String) -> int:
	var nombre: String = {"linea": "linea_x", "haz": "linea_x", "muro": "linea_z"}.get(id, id)          # `haz` y `muro` son ids del repertorio; en las páginas van como su orientación (`linea`, el alias antiguo, como el haz)
	if not Repertoire.sigil_active(Sigils.repertorio_de(nombre)):
		return -1
	var disponibles: int = mini(PAGES, mini(pages.size(), Repertoire.pages_available(PAGES)))
	var orden: Array = []
	if page >= 0 and page < disponibles:
		orden.append(page)
	for k in range(disponibles):
		if k != page:
			orden.append(k)
	# a) Una página SIN glifos (vacía o solo con sello) estrena su propio botón con la receta más simple: sello + este glifo solo (como Zelda pone el objeto nuevo en un botón libre).
	var sello_prestado: Runes.Type = Runes.Type.NONE
	if page >= 0 and page < pages.size():
		sello_prestado = pages[page]["element"]
	if sello_prestado == Runes.Type.NONE:
		for e in Repertoire.active_elements():
			if GESTURE_TO_RUNE.has(String(e)):
				sello_prestado = GESTURE_TO_RUNE[String(e)]
				break
	for k in range(disponibles):
		var pk: Dictionary = pages[k]
		var con_glifos: bool = false
		for c in (pk["components"] as Array):
			if not (c["sigils"] as Array).is_empty():
				con_glifos = true
		if con_glifos or (pk["element"] == Runes.Type.NONE and sello_prestado == Runes.Type.NONE):
			continue
		var antes_a: int = page
		select_page(k)
		if page != k:
			continue
		var puso_sello: bool = false
		if pk["element"] == Runes.Type.NONE:
			_poner_sello(sello_prestado, 1.0)
			puso_sello = true
		var hueco_a: Variant = _hueco_para_glifo_nuevo(k)
		if hueco_a != null:
			add_sigil(hueco_a as Vector2, nombre, 1.0)
			if sigils_used() > 0:
				return k
		if puso_sello:
			pk["element"] = Runes.Type.NONE
			(pk["undo"] as Array).clear()
			_actualizar_resumen(k)
		select_page(antes_a)
	for k in orden:
		var hueco: Variant = _hueco_para_glifo_nuevo(int(k))
		if hueco == null:
			continue
		var antes: int = page
		select_page(int(k))
		if page != int(k):
			continue
		if _hay_forma_que_choca(nombre):
			select_page(antes)                    # regla «rayo o muro»: escribir aquí la ᛁ nueva borraría las del jugador; se prueba la siguiente página
			continue
		var usados: int = sigils_used()
		add_sigil(hueco as Vector2, nombre, 1.0)
		if sigils_used() > usados:
			return int(k)
		select_page(antes)                    # no entró (un filtro que no se vio desde fuera): se deja como estaba y se prueba la siguiente
	return -1


## El sector libre donde `equipar_glifo_nuevo` pone un glifo en la página `i` (los mismos huecos, y en el mismo orden, que `cargar_paginas`), o null si no tiene sello o no cabe.
func _hueco_para_glifo_nuevo(i: int) -> Variant:
	var p: Dictionary = pages[i]
	if p["element"] == Runes.Type.NONE or pagina_anulada(i):
		return null
	var usados: int = 0
	for c in (p["components"] as Array):
		usados += (c["sigils"] as Array).size()
	if usados >= limite_glifos():
		return null
	if not (Repertoire.aim_with_mouse or es_avanzado()):
		return Vector2.RIGHT                  # sin ratón todos los glifos van al mismo sector (como `place_sigil`)
	var n_huecos: int = huecos_abiertos() if es_avanzado() else (ORDEN_HUECOS_LIBRO.get(Repertoire.libro, [0, 1, 2, 3, 4, 5, 6, 7]) as Array).size()
	for n in range(n_huecos):
		var s: Vector2 = _sector_de_orden(n)
		var libre: bool = true
		for c in (p["components"] as Array):
			if (c["direction"] as Vector2).is_equal_approx(s) and not (c["sigils"] as Array).is_empty():
				libre = false
		if libre:
			return s
	return null


## Volumen (dB) del «pagina» al deshacer y del «barrido» al vaciar la página (tarea U1).
static var DB_DESHACER: float = -14.0
## Lo que suena al quitar UN glifo de su hueco (clic derecho en el libro). «borrar» = el raspador (audio/gen_sfx_borrar.py), a su nivel de catálogo; «pagina» = como antes del 29/12.
static var SONIDO_QUITAR_GLIFO: String = "borrar"
static var DB_VACIAR: float = -12.0


## Deshace el último trazo que tuvo efecto. Los trazos que no llegaron a
## contar (demasiado cortos, o hechos sobre el núcleo sin sector) no
## entran en el historial, así que deshacer nunca "gasta" un turno en
## algo que el jugador no vio pasar.
func undo_last() -> void:
	if undo_history.is_empty():
		print("No hay nada que deshacer.")
		return

	var last: Dictionary = undo_history.pop_back()
	Sfx.play_ui("pagina", DB_DESHACER)                  # 31/10 (tarea U1): una página que se vuelve, suave

	match last["kind"]:
		"element":
			current_element = last["previous"]
			pages[page]["element_q"] = last.get("previous_q", 1.0)
			# Libro avanzado: la foto trae también el segundo medallón y cuál era el más antiguo (en el de siempre no existen estas claves).
			if last.has("previous2"):
				pages[page]["element2"] = last["previous2"]
				pages[page]["element2_q"] = last.get("previous2_q", 1.0)
				pages[page]["element_viejo"] = int(last.get("previous_viejo", 1))
			print("Deshecho el elemento.")
		"sigil":
			# Se quita el último sello de SU sector, no el último
			# componente: si tenías dos sellos apilados ahí, deshacer
			# debe quitar uno, no el montón entero.
			var component := _component_at(last["direction"])
			component["sigils"].pop_back()
			if not component["quality"].is_empty():
				component["quality"].pop_back()
			if component["sigils"].is_empty():
				current_components.erase(component)
			print("Deshecho un sello.")
	_actualizar_resumen(page)


## Vacía LA PÁGINA ACTIVA, no las tres. Borrar las otras dos por
## equivocación sería el peor error posible de esta pantalla: se pierde
## trabajo que el jugador no estaba ni mirando.
func clear_sequence() -> void:
	if current_element != Runes.Type.NONE or not current_components.is_empty():
		Sfx.play_ui("barrido", DB_VACIAR)               # 31/10 (tarea U1): solo si había algo que barrer
	current_element = Runes.Type.NONE
	pages[page]["element_q"] = 1.0
	pages[page]["element2"] = Runes.Type.NONE           # libro avanzado: los DOS medallones, no solo el primero
	pages[page]["element2_q"] = 1.0
	pages[page]["element_viejo"] = 1
	current_components.clear()
	undo_history.clear()
	stroke_points.clear()
	pages[page].erase("letras")
	_actualizar_resumen(page)


## --- Pasar página ---

func select_page(indice: int) -> void:
	if indice < 0 or indice >= PAGES or indice == page:
		return
	page = indice
	stroke_points.clear()
	_actualizar_resumen(page)


## ¿Tiene esta página algo dibujado? Lo usa el libro para pintar las
## pestañas, y quien pregunta no debería tener que saber que una página
## es un diccionario.
func page_ready(indice: int) -> bool:
	if indice < 0 or indice >= PAGES:
		return false
	var p: Dictionary = pages[indice]
	if pagina_anulada(indice):
		return false          # dos opuestos: la pestaña no se pinta como lista, no se puede lanzar
	if p["element"] == Runes.Type.NONE:
		return false
	var rune: RuneData = rune_de_ficha(p)["rune"]
	return not p["components"].is_empty() or (rune != null and (Objetos.elemento_de(rune) == "tierra" or Hechizo.es_toque_de(Objetos.elemento_de(rune), 0)))      # 7/12/2026 (Pablo, D02): fuego y agua solos (toque básico) también se lanzan


## El elemento de una página cualquiera, para pintar su pestaña del color
## que le toca.
func page_element_data(indice: int) -> RuneData:
	if indice < 0 or indice >= PAGES:
		return null
	var tipo: Runes.Type = pages[indice]["element"]
	if tipo == Runes.Type.NONE:
		return null
	# Libro avanzado: la pestaña y el HUD pintan el color del DERIVADO (magma naranja oscuro...), y apagada (null) si los sellos se anulan.
	return rune_de_ficha(pages[indice])["rune"]


## Al cerrar el libro se lanza la página en la que estabas. (El apuntado con ratón del 2D se retiró en M4: en 3D
## apunta Lanzador3D, que reescribe esto.)
func cast_current() -> void:
	cast_page(page)


## El libro avisa justo ANTES de abrirse. Aquí no hace nada; Lanzador3D lo usa para el tiempo lento del libro.
func remember_aim() -> void:
	pass


## Lanza una página cualquiera, esté el libro abierto o cerrado. LA IMPLEMENTA Lanzador3D (el grimorio solo guarda las páginas).
## La página no se borra al lanzarla: un hechizo preparado es algo que llevas encima, no de un solo uso.
func cast_page(_indice: int) -> void:
	pass


## --- Reconocimiento (interno) ---

func _count_corners() -> int:
	var corners: int = 0

	if stroke_points.size() < 3:
		return 0

	for i in range(1, stroke_points.size() - 1):
		var prev_segment: Vector2 = stroke_points[i] - stroke_points[i - 1]
		var next_segment: Vector2 = stroke_points[i + 1] - stroke_points[i]

		if prev_segment.length() < 1.0 or next_segment.length() < 1.0:
			continue

		var angle_diff: float = rad_to_deg(prev_segment.angle_to(next_segment))
		if abs(angle_diff) > CORNER_ANGLE_THRESHOLD:
			corners += 1

	return corners





## --- Reconocimiento por plantillas ($P) ---

## Se pide a GestureLibrary en vez de precargarla: ver get_shared().
var gesture_library: GestureLibrary = GestureLibrary.get_shared()

## Qué runa es cada gesto grabado. El nombre del gesto es un texto
## porque la biblioteca no sabe nada del juego: solo guarda formas. Esta
## tabla es el único sitio donde "el gesto llamado fuego" se convierte
## en "el elemento fuego".
##
## Sigue haciendo falta aunque ahora los nombres coincidan: la
## biblioteca guarda textos y el juego usa el enum, y el enum no se
## puede reordenar (los .tres guardan el número). Es la junta entre las
## dos piezas, y por eso es mejor que sea explícita.
const GESTURE_TO_RUNE: Dictionary = {
	"fuego": Runes.Type.SHAPE_TRIANGLE,
	"agua": Runes.Type.SHAPE_CIRCLE,
	"viento": Runes.Type.SHAPE_LINES,
	"tierra": Runes.Type.SHAPE_ARC,
	"rayo": Runes.Type.ELEMENT_LIGHTNING,
	"hielo": Runes.Type.ELEMENT_ICE,
}


## Un gesto del núcleo se compara SOLO contra los elementos, nunca
## contra los sellos. Cada gesto añadido es un competidor más para todos
## los demás, así que sin esta separación el reconocimiento de los
## elementos se degradaría según fueras inventando sellos.
func _recognize_with_templates(strokes: Array) -> Runes.Type:
	var result: Dictionary = GestureRecognizer.recognize(
		strokes, gesture_library.templates_for(GestureLibrary.ELEMENTS),
		Repertoire.active_elements())

	_parecido = result.get("name", "")
	_calidad_elemento = result.get("quality", 1.0)

	# Quedarse sin plantillas NO es fallar la puntería, y decir "no te he
	# entendido" cuando el problema es que la biblioteca está a medias
	# manda a buscar por el sitio equivocado.
	if result.get("needs_more_samples", false):
		_parecido = ""
		_warn_missing_templates()
		return Runes.Type.NONE

	print("[$P] ", result["name"], " vs ", result["second_name"],
		"  parecido ", "%.2f" % result["score"],
		"  margen ", "%.0f%%" % (100.0 * minf(result["margin"], 9.99)),
		"" if result["accepted"] else "  -> RECHAZADO")

	if not result["accepted"]:
		PlayLog.event("fallo", {"tipo": "elemento", "parece": result["name"],
			"rival": result["second_name"], "margen": snappedf(result["margin"], 0.01)})
		return Runes.Type.NONE

	return GESTURE_TO_RUNE.get(result["name"], Runes.Type.NONE)


## El elemento por TRAZOS RECTOS: compite solo con los elementos de la tabla (TrazosRectos.ELEMENTOS). Como con el $P, se reconoce
## entre todos y el filtro de «aún no lo conoces» lo pone después `_add_element`.
func _recognize_rectos(strokes: Array) -> Runes.Type:
	var r: Dictionary = TrazosRectos.reconocer(strokes, TrazosRectos.ELEMENTOS)
	_parecido = "" if r["sin_trazo"] else String(r["name"])
	_calidad_elemento = r["quality"] if r["accepted"] else 1.0
	print("[rectos] leído ", r["secuencia"], " -> ", r["name"], " vs ", r["second_name"],
		"  desviación ", r["desviacion"], "" if r["accepted"] else "  -> RECHAZADO")
	if not r["accepted"]:
		PlayLog.event("fallo", {"tipo": "elemento", "parece": r["name"], "rival": r["second_name"],
			"margen": snappedf(r["margin"], 0.01), "metodo": "rectos"})
		return Runes.Type.NONE
	return GESTURE_TO_RUNE.get(r["name"], Runes.Type.NONE)


## Dice QUÉ falta, no solo que algo falla. Un mensaje que enumera los
## elementos sin grabar ahorra el rato de buscar el fallo donde no está.
func _warn_missing_templates() -> void:
	var faltan: PackedStringArray = []
	for nombre in GestureLibrary.ELEMENTS:
		if gesture_library.sample_count(nombre) == 0:
			faltan.append(nombre)

	print("No se puede reconocer: hacen falta al menos DOS elementos")
	print("  grabados para poder distinguirlos. Sin grabar: ",
		", ".join(faltan))
	print("  Abre el libro con T o H, pulsa G y dibuja cada uno.")


## Qué forma es el gesto dibujado en el núcleo.
##
## Si ya hay plantillas de elementos, manda el $P. Si no, se recurre al
## conteo de esquinas, que es lo que permite grabarlas sin que el juego
## se quede mientras tanto sin reconocer nada.
func _recognize_shape(strokes: Array) -> Runes.Type:
	if METODO_TRAZO == "rectos":
		return _recognize_rectos(strokes)
	if gesture_library.has_any(GestureLibrary.ELEMENTS):
		return _recognize_with_templates(strokes)

	return _recognize_by_corners()


## --- Reconocimiento antiguo, por conteo de esquinas ---
## Solo se usa mientras la biblioteca de gestos esté vacía. No sabe
## reconocer el semicírculo (tierra): un trazo abierto no tiene esquinas
## que contar. En cuanto grabes plantillas, deja de usarse.
func _recognize_by_corners() -> Runes.Type:
	var corners: int = _count_corners()
	print("[esquinas] detectadas: ", corners)

	if corners <= CIRCLE_MAX_CORNERS:
		return Runes.Type.SHAPE_CIRCLE
	elif corners <= TRIANGLE_MAX_CORNERS:
		return Runes.Type.SHAPE_TRIANGLE

	return Runes.Type.SHAPE_LINES


func _get_total_length() -> float:
	var total: float = 0.0
	for i in range(stroke_points.size() - 1):
		total += stroke_points[i].distance_to(stroke_points[i + 1])
	return total

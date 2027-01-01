class_name Repertoire
extends RefCounted

## LAS RUNAS ACTIVAS: lo que el jugador PUEDE usar ahora mismo.
##
## Hay dos listas, elementos y sellos, y una sola regla: lo que no está
## en ellas no se puede usar ni se ve. Ni se dibuja en la chuleta del
## libro, ni se acepta al reconocerlo, ni se lanza aunque una página lo
## lleve dentro.
##
## POR QUÉ ES UN ARCHIVO APARTE y no un `if` en cada sitio. Antes, retirar
## una runa (pilar, tiempo) era borrarle el glifo y esperar que nada más
## la mencionara: funcionaba por casualidad. Ahora es UN dato que decide
## tres cosas distintas —qué enseña el libro, qué acepta el Spellcaster y
## qué lanza una página— y ninguna de las tres sabe de las otras.
##
## Y ES LA BASE DE LA PROGRESIÓN. Desbloquear una runa es `unlock_element`
## o `unlock_sigil`, y bloquearla, lo contrario. Un nivel que enseña el
## agua en su segunda sala no necesita código nuevo: la llama al entrar.
##
## Los nombres son los de los gestos (los mismos de GestureLibrary y de
## Sigils): "fuego", "flecha"... Un nombre que no exista se avisa por
## consola en vez de ignorarse, porque una errata aquí no falla, deja
## una runa muerta sin decir por qué.

## El conjunto del micronivel (P0): 4 elementos x 2 sellos. Es también lo
## que hay activo si nadie toca nada, que es el alcance congelado del test.
const P0_ELEMENTS: PackedStringArray = ["fuego", "agua", "viento", "rayo"]
const P0_SIGILS: PackedStringArray = ["flecha", "barrera"]

## 28/11/2026 (Pablo: «barrera y altura quedan fuera de la demo; los muros salen del glifo línea»). UN SOLO INTERRUPTOR, REVERSIBLE: con `true`, en los kits de la demo (`KITS_DE_DEMO`) la jugadora NO recibe los glifos
## de `GLIFOS_FUERA_DE_DEMO` por ningún camino (kit de inicio, cofres, tiendas, partida cargada): `unlock_sigil` los rechaza (devuelve false, como un glifo que ya se tiene). Con `false` todo vuelve a como era.
## El CÓDIGO de la barrera y de la altura NO se toca (enemigos, pruebas, laboratorios y niveles a mano lo siguen usando; los kits «pruebas», «todo», «barrera»…, no son de demo). El muro sale de ᛁ vertical con
## `Hechizo.MURO_POR_GEOMETRIA` (encendido de serie): lo que pedía «barrera» se pide ahora con «línea vertical».
static var DEMO_SIN_BARRERA_NI_ALTURA: bool = true
const GLIFOS_FUERA_DE_DEMO: PackedStringArray = ["barrera", "altura", "levitacion"]      # `levitacion` es el alias de `altura`
const KITS_DE_DEMO: PackedStringArray = ["demo", "demo_inicio", "proto_bosques"]
## true mientras el repertorio montado es de un kit de demo (lo pone `Lanzador3D.aplicar_progresion`).
static var kit_de_demo: bool = false
## 7/12/2026 (MS-75): con un kit de demo no hay teclas de prueba (paleta F1, F2-F12 de la maqueta, F7 pigmento, F11 invocar, P/K/B/N…). Con `true` vuelven.
static var DEPURACION_EN_DEMO: bool = false


## ¿Responden ahora las teclas de prueba? Sí fuera de los kits de demo, o si `DEPURACION_EN_DEMO`.
## 18/12/2026 (MS-76): en la build de la demo (preset «Windows (demo)», característica `demo`) nunca, en ningún nivel.
static func teclas_de_prueba() -> bool:
	if OS.has_feature("demo"):
		return false
	return DEPURACION_EN_DEMO or not kit_de_demo


## ¿Este glifo está fuera de la demo (y por tanto no se entrega) con el repertorio de ahora?
static func fuera_de_demo(sigil_name: String) -> bool:
	return DEMO_SIN_BARRERA_NI_ALTURA and kit_de_demo and GLIFOS_FUERA_DE_DEMO.has(sigil_name)


## Los glifos de un kit sin los que la demo no entrega (o tal cual si no es un kit de demo o el interruptor está apagado).
static func glifos_de_kit(nombre_kit: String, glifos: Array) -> Array:
	if not DEMO_SIN_BARRERA_NI_ALTURA or not KITS_DE_DEMO.has(nombre_kit):
		return glifos
	return glifos.filter(func(g: Variant) -> bool: return not GLIFOS_FUERA_DE_DEMO.has(String(g)))


static var _elements: PackedStringArray = PackedStringArray(["fuego", "agua", "viento", "rayo"])
static var _sigils: PackedStringArray = PackedStringArray(["flecha", "barrera"])


## CUÁNTOS SELLOS CABEN EN UNA PÁGINA (0 = sin límite).
##
## Es un tope de PRESUPUESTO, no de sectores: cuenta los sellos dibujados en
## total, estén en el mismo sector o en varios. Existe porque sin él la
## respuesta a cualquier problema es llenar el círculo de flechas, y eso no
## enseña nada del lenguaje. Con 2 hay que ELEGIR: dos flechas, flecha y
## barrera, o una sola y guardar el hueco.
##
## Empieza en 0 y lo fija cada nivel al arrancar (el blockout pone 2), para
## que el resto del juego siga como estaba.
static var max_sigils_per_page: int = 0:
	set(v):
		max_sigils_per_page = v
		if not _desde_mejoras:
			base_sigils_per_page = v          # 10/11: lo fija el nivel o el libro: esa es la BASE (los engarces de `Mejoras` no la cambian)
## 10/11: los huecos que fijó el nivel o el libro, SIN engarces. `Mejoras` calcula el total desde aquí (máx(base, 1 + engarces)) en vez de adivinarlo.
static var base_sigils_per_page: int = 0
## 17/12/2026 (Pablo, kit del Bosque 01): en la ruta de la demo cada engarce SUMA un hueco a la base (2 → 3 con el del elemental). Lo pone `Lanzador3D.aplicar_progresion`.
static var engarce_suma: bool = false
static var _desde_mejoras: bool = false      ## true mientras escribe `Mejoras` (no es una base nueva)


## 22/12/2026: ¿el nivel que está montado es de la ruta de la demo? (`aplicar_progresion` pone `engarce_suma` solo en ellos.) Lo lee la regla «una sola forma por hechizo» (`Sigils.formas_chocan`).
static func en_ruta() -> bool:
	return engarce_suma


## CUÁNTAS PÁGINAS (libros) TIENES. 0 = todas las del Spellcaster. Lo fija cada nivel como `max_sigils_per_page`: el primero
## da una sola página, y las demás aparecen cuando la progresión las abre. Lo que no se tiene no se pinta en el libro ni se
## puede elegir o lanzar (Spellcaster.PAGES es el máximo posible, no lo que tienes).
static var max_pages: int = 0


## QUÉ LÁMINA DE LIBRO SE USA. "" = la de siempre (grimorio.png, doce casillas). «nivel1» = la del primer nivel, con el sello en el
## centro y tres huecos de glifo arriba (ver Spellbook.LIBROS). Lo fija la progresión; si la lámina no existe en disco, el libro
## cae a la de siempre sin romper nada.
static var libro: String = ""


## CAPACIDAD DEL LIBRO (27/10, Pablo): cuántos ELEMENTOS y cuántos GLIFOS distintos caben en la página derecha del libro que llevas.
## El primer libro de la historia admite 4 elementos y 6 glifos: se empieza con menos y se ganan jugando hasta llenarlo; más adelante
## llega un libro nuevo con más sitio. 0 = sin límite (los bancos de pruebas). Lo fija la progresión ANTES de `set_active`. Es un tope
## de lo que se CONOCE, no de lo que cabe en una página al lanzar (eso es `max_sigils_per_page`, los huecos del círculo).
static var max_elementos: int = 0
static var max_glifos: int = 0
static var _avisado_lleno: Dictionary = {}       ## "elementos" / "glifos" -> ya se avisó una vez de que el libro está lleno


## 29/12/2026 (Pablo: «aumentar las páginas a 4 en la demo cerca del final; posiblemente necesitemos escalarlo a al menos 16»): `Grimorio.PAGES` deja de ser «las tres
## páginas» y pasa a ser el TOPE del libro (16). Dos cosas cambian aquí para que subir ese tope no cambie nada de lo que ya se jugaba:
##   · `max_pages` 0 («sin progresión»: labs y pruebas que no aplican kit) ya no significa «todas las del libro» sino las de siempre, `PAGINAS_SIN_PROGRESION`
##     (con 16 de tope, «todas» llenaba el HUD de dieciséis pestañas vacías).
##   · `tope_paginas`: lo más que el libro enseña AHORA, sume lo que sume `Mejoras` (las hojas de grimorio). 0 = sin tope propio (solo `Grimorio.PAGES`). Lo fija la
##     ruta de la demo (`Lanzador3D.aplicar_progresion`): ahí las páginas las decide la ruta (`Niveles.HECHIZOS_RUTA`, clave `paginas`), y una hoja de grimorio no
##     adelanta la cuarta (antes de este cambio tampoco hacía nada: el libro se quedaba en 3).
const PAGINAS_SIN_PROGRESION: int = 3
static var tope_paginas: int = 0


static func pages_available(total: int) -> int:
	var n: int = mini(total, PAGINAS_SIN_PROGRESION) if max_pages <= 0 else clampi(max_pages, 1, total)
	return n if tope_paginas <= 0 else clampi(n, 1, tope_paginas)


## HACIA DÓNDE SALE UN HECHIZO: ¿hacia el sector donde se dibujó, o hacia el
## ratón? Con true, todo hechizo que vaya en alguna dirección la toma del
## ratón en el momento de lanzarlo (desde el jugador hacia el cursor). El
## sector del libro deja de decir hacia dónde y pasa a ser solo un hueco
## donde poner el sello.
##
## Es contraintuitivo lo contrario: dibujas "flecha" en el sector de la
## izquierda y apuntas con el ratón a la derecha, y sale a la izquierda.
## Empieza en false y lo fija cada nivel, como el tope de sellos.
static var aim_with_mouse: bool = false


## --- Preguntas ---

static func element_active(gesture_name: String) -> bool:
	return _elements.has(gesture_name)


static func sigil_active(sigil_name: String) -> bool:
	if sigil_name == "linea":
		return linea_activa()        # alias antiguo: vale si se tiene alguna de las dos mitades
	return _sigils.has(sigil_name)


## 10/12/2026 (Pablo: «Haz y Muro, dos glifos que se ganan por separado»): ᛁ `linea` se partió en `haz` (trazo horizontal, = linea_x) y `muro` (vertical, = linea_z).
## `linea` queda como ALIAS de compatibilidad (partidas viejas, flags `global.glifo.linea`, mapas con `glifo=linea`, kits): desbloquearla da los DOS (`unlock_sigil`, `conseguir_sigil`),
## bloquearla quita los dos, y preguntar si está activa responde por cualquiera de los dos. Nunca llega a estar en la lista de glifos: lo que se guarda es `haz` y `muro`.
const LINEA_PARTES: PackedStringArray = ["haz", "muro"]


## ¿Se tiene al menos una de las dos lecturas de ᛁ?
static func linea_activa() -> bool:
	return _sigils.has("haz") or _sigils.has("muro")


## Los glifos del repertorio que se esconden tras un nombre: los dos de ᛁ para el alias `linea`, el propio nombre en el resto.
static func glifos_de(sigil_name: String) -> PackedStringArray:
	return LINEA_PARTES if sigil_name == "linea" else PackedStringArray([sigil_name])


static func active_elements() -> PackedStringArray:
	return _elements.duplicate()


static func active_sigils() -> PackedStringArray:
	return _sigils.duplicate()


## Los glifos activos con los NOMBRES DE GESTO que entiende el reconocedor: como `active_sigils`, y `linea` (el gesto de la raya) si se tiene el haz o el muro.
static func active_sigils_gestos() -> PackedStringArray:
	var lista: PackedStringArray = _sigils.duplicate()
	if linea_activa() and not lista.has("linea"):
		lista.append("linea")
	return lista


## --- Cambios ---

## Sustituye las dos listas de golpe. Es lo que llama un nivel al empezar.
static func set_active(elements: PackedStringArray, sigils: PackedStringArray) -> void:
	_elements = PackedStringArray()
	_sigils = PackedStringArray()
	for e in elements:
		unlock_element(e)
	for s in sigils:
		unlock_sigil(s)


## Devuelve true si ERA NUEVA, para que quien desbloquea pueda avisar al
## jugador solo la primera vez.
static func unlock_element(gesture_name: String) -> bool:
	if not GestureLibrary.ELEMENTS.has(gesture_name):
		push_warning("Repertoire: '%s' no es un elemento conocido." % gesture_name)
		return false
	if _elements.has(gesture_name):
		return false
	if max_elementos > 0 and _elements.size() >= max_elementos:
		_avisar_lleno("elementos", gesture_name, max_elementos)
		return false
	_elements.append(gesture_name)
	return true


static func unlock_sigil(sigil_name: String) -> bool:
	if sigil_name == "linea":
		var alguno: bool = false
		for parte in LINEA_PARTES:
			if unlock_sigil(parte):
				alguno = true
		return alguno
	if not GestureLibrary.SIGILS.has(sigil_name):
		push_warning("Repertoire: '%s' no es un sello conocido." % sigil_name)
		return false
	if _sigils.has(sigil_name):
		return false
	if fuera_de_demo(sigil_name):
		return false                       # 28/11: barrera y altura no se entregan en la demo (ver `DEMO_SIN_BARRERA_NI_ALTURA`)
	if max_glifos > 0 and _sigils.size() >= max_glifos:
		_avisar_lleno("glifos", sigil_name, max_glifos)
		return false
	_sigils.append(sigil_name)
	return true


## ¿Cabe uno más? (para quien quiera avisar al jugador antes de dar algo).
static func cabe_elemento() -> bool:
	return max_elementos <= 0 or _elements.size() < max_elementos


static func cabe_glifo() -> bool:
	return max_glifos <= 0 or _sigils.size() < max_glifos


## Un nivel que da más de lo que cabe está mal diseñado para este libro: se dice UNA vez por consola (no se calla, como una errata).
static func _avisar_lleno(que: String, nombre: String, tope: int) -> void:
	if _avisado_lleno.has(que):
		return
	_avisado_lleno[que] = true
	push_warning("Repertoire: el libro está lleno (%d %s); '%s' no entra." % [tope, que, nombre])


## Fija la capacidad del libro (0 = sin límite) y olvida los avisos de libro lleno. Lo llama la progresión antes de `set_active`.
static func fijar_capacidad(elementos: int, glifos: int) -> void:
	max_elementos = maxi(elementos, 0)
	max_glifos = maxi(glifos, 0)
	_avisado_lleno.clear()


## GLIFOS POR ESCRIBIR EN EL LIBRO (24/10, Pablo): un glifo que se CONSIGUE jugando (cofre, tienda, NPC) se anota aquí, y la próxima vez que
## el libro está abierto se ESCRIBE en su casilla de la página derecha (Spellbook), que así recuerda lo que has ido consiguiendo. Lo que
## activa un nivel al empezar o una partida cargada (`set_active`, `unlock_sigil` a secas) no se anota: ya estaba ahí.
static var _por_escribir: PackedStringArray = PackedStringArray()
const PREFIJO_DERIVADO: String = "derivado:"


## Desbloquea y, si era nuevo, lo deja pendiente de escribirse en el libro. Devuelve true si ERA NUEVO (como `unlock_sigil`).
static func conseguir_sigil(sigil_name: String) -> bool:
	if sigil_name == "linea":
		var alguno: bool = false
		for parte in LINEA_PARTES:
			if conseguir_sigil(parte):
				alguno = true
		return alguno
	var nuevo: bool = unlock_sigil(sigil_name)
	if nuevo and not _por_escribir.has(sigil_name):
		_por_escribir.append(sigil_name)
	return nuevo


## Lo que el libro tiene por escribir, y lo vacía (lo llama Spellbook al abrirse). Lo que ya no está activo (un nivel nuevo lo quitó) se descarta.
static func tomar_por_escribir() -> PackedStringArray:
	var lista := PackedStringArray()
	for s in _por_escribir:
		# Una runa derivada recién descubierta va en la misma cola con el prefijo `derivado:` (no es un glifo: no está en `_sigils`).
		if _sigils.has(s) or (s.begins_with(PREFIJO_DERIVADO) and derivados_descubiertos.has(s.substr(PREFIJO_DERIVADO.length()))):
			lista.append(s)
	_por_escribir = PackedStringArray()
	return lista



static func lock_sigil(sigil_name: String) -> void:
	if sigil_name == "linea":
		for parte in LINEA_PARTES:
			lock_sigil(parte)
		return
	var i: int = _sigils.find(sigil_name)
	if i >= 0:
		_sigils.remove_at(i)


## Todo lo que existe, incluidas las runas retiradas del test. Solo para
## probar: no es el juego del micronivel. Quita la capacidad del libro (si no, la paleta de pruebas se quedaría en 4 y 6).
static func activate_all() -> void:
	fijar_capacidad(0, 0)
	kit_de_demo = false                  # 28/11: «todo lo que existe» incluye la barrera y la altura (banco de pruebas, no es un kit de demo)
	set_active(GestureLibrary.ELEMENTS, GestureLibrary.SIGILS)


static func reset_to_p0() -> void:
	set_active(P0_ELEMENTS, P0_SIGILS)


## --- Guardado (F2 de PLAN_BASE_DATOS, 29/10) ---
## `paginas`: las páginas del libro preparadas, como lista de `{"elemento": "fuego", "glifos": ["flecha"]}` (elemento vacío = página sin preparar).
## El que sabe de verdad qué hay en las páginas es el `Grimorio` (magia/, otro contexto): hasta que ofrezca algo como `a_paginas()` / `desde_paginas()`,
## `Partida.guardar` toma las páginas de `extra["paginas"]` si el nivel las da, y si no, de aquí. Al cargar se dejan aquí para que el libro las lea.
static var paginas: Array = []

## 22/12/2026 (Pablo: «sí a reforzar la identidad»): LO QUE EL LIBRO RECUERDA. Las recetas que la jugadora ha lanzado, la última primero, con su nombre y su letra: páginas con el mismo formato que
## `paginas` y siempre `nombre`. Se guardan con la partida. El libro las enseña («Tus hechizos») para volver a dibujarlas; no se escriben solas en una página.
static var recordados: Array = []
const MAX_RECORDADOS: int = 12


static func clave_receta(p: Dictionary) -> String:
	return "%s|%s|%s" % [String(p.get("elemento", "")), String(p.get("elemento2", "")), "+".join(PackedStringArray(p.get("glifos", [])))]


static func recordar(p: Dictionary, nombre: String) -> void:
	if String(p.get("elemento", "")) == "":
		return
	var e: Dictionary = {"elemento": String(p["elemento"]), "glifos": (p.get("glifos", []) as Array).duplicate(), "nombre": nombre}
	if String(p.get("elemento2", "")) != "":
		e["elemento2"] = String(p["elemento2"])
	if p.get("letras") is Dictionary:
		e["letras"] = (p["letras"] as Dictionary).duplicate(true)
	var clave: String = clave_receta(e)
	recordados = recordados.filter(func(o: Dictionary) -> bool: return clave_receta(o) != clave)
	recordados.push_front(e)
	if recordados.size() > MAX_RECORDADOS:
		recordados.resize(MAX_RECORDADOS)


## --- EL LIBRO COMO OBJETO (libro avanzado, fase 2, 6/11/2026; docs/LIBRO_AVANZADO_2026-11-06.md §4) ---
## `libro_conseguido`: el libro lo ha dado la aventura (cofre), no la progresión del nivel. Persiste. Mientras sea true, `Lanzador3D.aplicar_progresion` NO debe
## pisar `libro` (hoy lo hace: ver el informe de la fase 2); sin este bit, cargar una partida con el libro avanzado lo devolvería a «bosque» al montar el nivel.
static var libro_conseguido: bool = false

## Huecos de glifo que ABRE cada libro de base (el resto se gana con `Mejoras.huecos_glifo`, que se suma encima). Un libro que no está aquí no toca los huecos.
const HUECOS_BASE_LIBRO: Dictionary = {"bosque": 1, "avanzado": 4}

## Runas derivadas ya descubiertas ("hielo", "rayo", "magma", "naturaleza"): la página derecha del libro avanzado las pinta en color y el resto en gris. Persiste.
static var derivados_descubiertos: Array[String] = []

## Avisos del libro hacia quien lo escucha. Repertoire es estático y no puede tener señales: la señal vive en este objeto suelto (`Repertoire.avisos`).
class Avisos extends RefCounted:
	## Se cambió de libro (`cambiar_libro`): el Grimorio rehace sus páginas desde `Repertoire.paginas`.
	signal libro_cambiado

static var avisos: Avisos = Avisos.new()


## Cambia el libro que se lleva CONSERVANDO las páginas: `paginas` no se toca (elemento → sello 1, glifos → huecos por orden) y el Grimorio las recarga al oír `libro_cambiado`.
## Abre los huecos base del libro nuevo y le suma lo ganado con `Mejoras.huecos_glifo`. Sin esto, cambiar a mano `libro` dejaba los huecos del anterior (el avanzado nacía con 1).
## Marca `libro_conseguido`: a partir de aquí la progresión del nivel no debe volver a pisarlo.
static func cambiar_libro(id: String) -> void:
	libro = id
	libro_conseguido = true
	if HUECOS_BASE_LIBRO.has(id):
		max_sigils_per_page = int(HUECOS_BASE_LIBRO[id])
		# Mejoras recuerda lo último que puso: si el valor nuevo coincidiera con ese (bosque 1 + 3 ganados = 4 = base del avanzado) restaría lo «sumado» a una base que ya es limpia.
		Mejoras._libro_puesto["max_sigils_per_page"] = -1
		Mejoras._libro_sumado["max_sigils_per_page"] = 0
		Mejoras.aplicar_todas(null, false)    # la base recién puesta ya no coincide con lo que Mejoras recuerda haber sumado: vuelve a sumar encima sin pisar
	avisos.libro_cambiado.emit()


## Anota una runa derivada como descubierta. Devuelve true si ERA NUEVA; entonces queda pendiente de escribirse en la página derecha (como un glifo de cofre).
static func descubrir_derivado(id: String) -> bool:
	if id == "" or derivados_descubiertos.has(id):
		return false
	derivados_descubiertos.append(id)
	var clave: String = PREFIJO_DERIVADO + id
	if not _por_escribir.has(clave):
		_por_escribir.append(clave)
	return true


static func derivado_descubierto(id: String) -> bool:
	return derivados_descubiertos.has(id)


static func a_dic() -> Dictionary:
	return {"sellos": Array(_elements), "glifos": Array(_sigils), "paginas": paginas.duplicate(true),
		"libro": libro, "libro_conseguido": libro_conseguido, "derivados": Array(derivados_descubiertos), "recordados": recordados.duplicate(true)}


## Sustituye sellos (elementos) y glifos conocidos y las páginas. Una clave que falte deja ESO como está (el repertorio de partida lo pone el nivel).
## Respeta la capacidad del libro (`max_elementos`, `max_glifos`) igual que `set_active`.
static func desde_dic(d: Dictionary) -> void:
	if d.has("sellos") or d.has("glifos"):
		var el := PackedStringArray()
		var gl := PackedStringArray()
		for e in d.get("sellos", Array(_elements)):
			el.append(String(e))
		for g in d.get("glifos", Array(_sigils)):
			gl.append(String(g))
		set_active(el, gl)
	if d.has("recordados") or d.has("paginas"):            # una partida anterior al 22/12 no trae la clave: empieza sin recuerdos, no con los de otra
		recordados = []
		for r in d.get("recordados", []):
			if r is Dictionary and String((r as Dictionary).get("elemento", "")) != "" and (r as Dictionary).get("glifos") is Array and recordados.size() < MAX_RECORDADOS:
				recordados.append((r as Dictionary).duplicate(true))
	if d.has("paginas"):
		paginas = []
		for p in d["paginas"]:
			if p is Dictionary:
				var gs: Array = []
				for g in (p as Dictionary).get("glifos", []):
					gs.append(String(g))
				var pag: Dictionary = {"elemento": String((p as Dictionary).get("elemento", "")), "glifos": gs}
				var e2: String = String((p as Dictionary).get("elemento2", ""))
				if e2 != "":
					pag["elemento2"] = e2          # solo el libro avanzado lo trae: una partida vieja (o del libro de siempre) no gana la clave
				# H16 (22/11): el nombre que puso la jugadora (sin él, el Grimorio pone el automático).
				if bool((p as Dictionary).get("nombre_propio", false)) and String((p as Dictionary).get("nombre", "")) != "":
					pag["nombre"] = String((p as Dictionary)["nombre"])
					pag["nombre_propio"] = true
				# Libro rojo de prueba (22/11): la anidación editable (hijo y condición).
				if (p as Dictionary).get("hijo") is Dictionary:
					pag["hijo"] = ((p as Dictionary)["hijo"] as Dictionary).duplicate(true)
					pag["condicion"] = String((p as Dictionary).get("condicion", "al_impactar"))
				# 21/12/2026: la letra de la jugadora en cada hueco (`Grimorio.poner_letra`). Una partida sin ella no gana la clave: sale la runa de imprenta.
				if (p as Dictionary).get("letras") is Dictionary:
					pag["letras"] = ((p as Dictionary)["letras"] as Dictionary).duplicate(true)
				paginas.append(pag)
	# El libro y lo descubierto. Una partida anterior a la fase 2 no trae estas claves: se queda lo que hubiera (el libro lo fija entonces la progresión del nivel).
	if d.has("libro"):
		libro = String(d["libro"])
	if d.has("libro_conseguido"):
		libro_conseguido = bool(d["libro_conseguido"])
	if d.has("derivados"):
		derivados_descubiertos = []
		for x in d["derivados"]:
			derivados_descubiertos.append(String(x))

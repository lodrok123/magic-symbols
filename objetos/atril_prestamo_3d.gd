class_name AtrilPrestamo3D
extends Node3D

## ATRIL DE PRÉSTAMO (5/12/2026, decisión de Pablo: «salas de combate donde controlemos los elementos que se pueden usar»). Hasta hoy el kit (qué sellos y glifos hay) se fija por
## ESCENA (`kit=` y `Lanzador3D.PROGRESIONES`); el atril lo fija por SALA. Hace dos cosas, las dos opcionales:
##   (a) PRESTA una página ya escrita (`pagina=`): la jugadora la recibe en una de sus páginas y, MIENTRAS DURE EL PRÉSTAMO, el sello y los glifos de esa página quedan también DISPONIBLES
##       EN EL LIBRO (se puede abrir en combate y componer con ellos, para adaptar la receta). Al acabar se retiran y TODO vuelve a como estaba (páginas, kit, página elegida): lo que
##       se compuso con algo prestado se descarta.
##   (b) RESTRINGE los sellos de la sala (`permite=`): lanzar un sello que no está en la lista da el «no puedes» con un rótulo («Aquí solo valen: fuego»), ANTES de gastar tinta.
##       Es el único control en negativo. El libro NUNCA se bloquea (decisión de Pablo, 5/12): componer y lanzar las demás páginas es siempre posible.
## La GUARDIA, la voltereta, el golpe F y los objetos no los toca el atril.
##
## SINTAXIS (escenas/puzle.gd): ; pieza <id> atril x y [pagina=<sello>+<glifo>[+<glifo>…]] [permite=<sello>,<sello>] [auto=si] [sala=x0,y0..x1,y1] [hasta=<flag>]
##   `pagina`  la receta: un sello y sus glifos, p. ej. `fuego+linea_x`, `agua+flecha+raido`, `tierra+linea_z`. Sin ella el atril solo restringe (y presta solo, como `auto=si`).
##   `permite` los únicos sellos que se pueden LANZAR mientras dura el préstamo (vacío = todos). La página prestada también tiene que cumplirlo si lo dice.
##   `auto=si` el préstamo empieza al entrar en `sala` (sin E). Sin `auto`, con la tecla E (`interactuar`) junto al atril.
##   `sala`    el rectángulo donde vale el préstamo: al SALIR de él se acaba. Sin `sala`, no acaba por salir.
##   `hasta`   la flag que lo acaba (normalmente la de sala limpia del vigía: `hasta=$NIVEL.$ID.limpio`). Con la flag ya puesta el atril no presta.
## FIN: `hasta`, salir de `sala`, morir/reaparecer (reintento), cambio de nivel (el atril sale del árbol) u otro atril (solo hay UN préstamo a la vez: el nuevo restaura antes el anterior).
##
## DÓNDE SE ALOJA LA PÁGINA PRESTADA: SUSTITUYE una de las páginas (la primera vacía; si no hay, la última disponible): el lanzamiento rápido (1/2/3), el HUD, el coste de tinta y la
## recarga la ven como una más, sin tocar nada de ellos. Se hace una FOTO de las páginas, la elegida, el repertorio activo y lo guardado (`Repertoire.paginas`) y se restaura tal cual
## al acabar; mientras dura, `Grimorio.volcar_paginas` no guarda (un guardado a medias no se llevaría la página prestada). Las llaves de lanzamiento (`Repertoire.element_active`,
## `sigil_active`) son las de siempre: el sello y los glifos prestados se ACTIVAN en el repertorio mientras dura, así el libro y el lanzamiento no necesitan ningún caso especial.

signal presto(receta: String)
signal recogido(motivo: String)

## Interruptor: false = la pieza no hace nada (no presta, no restringe).
static var ACTIVO: bool = true
## Cuánto de cerca hay que estar para pulsar E (la casilla mide 2,3).
static var ALCANCE_USAR: float = 2.7
## Cada cuánto mira la sala y la flag (s).
const CADA: float = 0.1
const T_SIN_SONIDO: float = 0.5        ## 6/12: s tras montarse en los que prestar no suena (cargar / cambiar de nivel)
static var DB_DEVUELVE: float = -6.0   ## 6/12 revisión SFX H19: dB de la devolución respecto al préstamo
const TXT_RECOGE: String = "El atril recoge su página"
const TXT_NADA: String = "El atril ya no tiene nada que prestar"
const COLOR_AVISO: Color = Color(1.0, 0.86, 0.45)
const COLORES_SELLO: Dictionary = {
	"fuego": Color(1.0, 0.42, 0.14), "agua": Color(0.3, 0.6, 1.0), "tierra": Color(0.72, 0.52, 0.26), "viento": Color(0.7, 0.95, 0.85),
	"rayo": Color(0.95, 0.9, 0.3), "hielo": Color(0.7, 0.92, 1.0)}
## Cómo se escriben en el rótulo los glifos que tienen dos lecturas.
const NOMBRE_GLIFO: Dictionary = {"linea_x": "haz", "linea_z": "muro", "linea": "haz"}      # 10/12/2026: ᛁ partida en Haz (horizontal) y Muro (vertical)

## El atril que está prestando AHORA (solo uno) y la foto de lo que había antes.
static var _vigente: AtrilPrestamo3D = null
static var _foto: Dictionary = {}
static var _lz_vigente: Lanzador3D = null

var celda: Vector2i = Vector2i.ZERO
var sello: String = ""                                ## el sello de la página prestada ("" = el atril solo restringe)
var glifos: Array = []                                ## los glifos de la página prestada, en orden
var permite: PackedStringArray = PackedStringArray()
var auto: bool = false
var sala: Array = []                                  ## [Vector2i]
var hasta: String = ""
var veces: int = 0                                    ## cuántos préstamos ha hecho (las pruebas)
var ultimo_motivo: String = ""                        ## por qué acabó el último (las pruebas)
var _mundo: Variant = null
var _t: float = 0.0
var _jugador_enganchado: Object = null
var _luz: OmniLight3D = null
var _orbe: MeshInstance3D = null
var _reloj: float = 0.0


func preparar(p_celda: Vector2i, p_pagina: String, p_permite: Array, p_auto: bool, p_sala: Array, p_hasta: String, p_mundo: Variant) -> void:
	celda = p_celda
	var partes: PackedStringArray = p_pagina.split("+", false)
	if partes.size() > 0:
		sello = partes[0]
		for i in range(1, partes.size()):
			glifos.append(partes[i])
	for s in p_permite:
		permite.append(String(s))
	auto = p_auto or sello == ""
	sala = p_sala
	hasta = p_hasta
	_mundo = p_mundo
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


## El problema de la receta (sello o glifo que el juego no conoce), o "" si vale. Lo usa Puzle3D al montar.
static func problema_de(p_pagina: String) -> String:
	var partes: PackedStringArray = p_pagina.split("+", false)
	if partes.is_empty():
		return ""
	if not GestureLibrary.ELEMENTS.has(partes[0]) or not Grimorio.GESTURE_TO_RUNE.has(partes[0]):
		return "«%s» no es un sello (la receta empieza por el sello: fuego+linea_x)" % partes[0]
	for i in range(1, partes.size()):
		if not Sigils.is_known(partes[i]) or not GestureLibrary.SIGILS.has(Sigils.repertorio_de(partes[i])):
			return "«%s» no es un glifo que el libro conozca" % partes[i]
	return ""


func texto_receta() -> String:
	var t: Array = [sello]
	for g in glifos:
		t.append(String(NOMBRE_GLIFO.get(String(g), Sigils.nombre_visible(String(g)))))
	return " + ".join(PackedStringArray(t))


func prestando() -> bool:
	return _vigente == self


static func vigente() -> AtrilPrestamo3D:
	return _vigente


func _ready() -> void:
	add_to_group("atril_prestamo")
	_montar_modelo()


func _exit_tree() -> void:
	if _vigente == self:
		recoger("nivel")


# ---------------------------------------------------------------------------------------------------------------------
#  Lo que ve la jugadora (placeholder de primitivas: no hay atril importado en el repo)
# ---------------------------------------------------------------------------------------------------------------------

func _caja(tam: Vector3, pos: Vector3, col: Color, giro: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.85
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = giro
	add_child(m)
	return m


func _montar_modelo() -> void:
	var col: Color = COLORES_SELLO.get(sello, Color(1.0, 0.85, 0.5))
	var piedra: Color = Color(0.42, 0.4, 0.38)
	_caja(Vector3(0.7, 0.14, 0.7), Vector3(0, 0.07, 0), piedra.darkened(0.15))
	_caja(Vector3(0.38, 0.8, 0.38), Vector3(0, 0.5, 0), piedra)
	_caja(Vector3(0.72, 0.1, 0.52), Vector3(0, 0.95, 0), piedra.lightened(0.08), Vector3(14, 0, 0))
	# el libro abierto: dos hojas inclinadas hacia el lomo
	var papel: Color = Color(0.92, 0.86, 0.7)
	_caja(Vector3(0.3, 0.03, 0.4), Vector3(-0.16, 1.04, 0.0), papel, Vector3(14, 0, 10))
	_caja(Vector3(0.3, 0.03, 0.4), Vector3(0.16, 1.04, 0.0), papel, Vector3(14, 0, -10))
	_orbe = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.09
	s.height = 0.18
	_orbe.mesh = s
	var mo := StandardMaterial3D.new()
	mo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mo.albedo_color = col
	_orbe.material_override = mo
	_orbe.position = Vector3(0, 1.45, 0)
	add_child(_orbe)
	_luz = OmniLight3D.new()
	_luz.light_color = col
	_luz.light_energy = 0.8
	_luz.omni_range = 3.0
	_luz.position = Vector3(0, 1.4, 0)
	add_child(_luz)
	var rotulo := Label3D.new()
	rotulo.text = "Atril" if sello == "" else "Atril · %s" % texto_receta()
	rotulo.font_size = 28
	rotulo.pixel_size = 0.007
	rotulo.position = Vector3(0, 1.95, 0)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.outline_size = 10
	add_child(rotulo)


# ---------------------------------------------------------------------------------------------------------------------
#  El bucle: sala, flag, E
# ---------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_reloj += delta
	if _orbe != null:
		_orbe.position.y = 1.45 + sin(_reloj * 2.2) * 0.06
		if _luz != null:
			_luz.light_energy = (1.1 if prestando() else 0.6) + sin(_reloj * 3.0) * 0.12
	_t -= delta
	if _t > 0.0:
		return
	_t = CADA
	_vigilar_jugadora()
	if not ACTIVO:
		return
	var agotado: bool = hasta != "" and Flags.i().tiene(hasta)
	if prestando():
		if agotado:
			recoger("flag")
		elif not sala.is_empty() and not sala.has(_celda_jugadora()):
			recoger("sala")
	elif auto and not agotado and not sala.is_empty() and sala.has(_celda_jugadora()):
		prestar()


func _celda_jugadora() -> Vector2i:
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), _mundo)
	return Terreno3D.celda_de(j.global_position) if j != null else Vector2i(-9999, -9999)


func _lanzador() -> Lanzador3D:
	return get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null


## Se engancha a `murio` y `reaparecio` de la jugadora (la maqueta la monta antes o después que esta pieza).
func _vigilar_jugadora() -> void:
	var lz: Lanzador3D = _lanzador()
	var j: Object = lz.jugador if lz != null else null
	if j == null or j == _jugador_enganchado or not is_instance_valid(j) or not (j is Jugador3D):
		return
	_jugador_enganchado = j
	if not (j as Jugador3D).murio.is_connected(_al_morir):
		(j as Jugador3D).murio.connect(_al_morir)
	if not (j as Jugador3D).reaparecio.is_connected(_al_morir):
		(j as Jugador3D).reaparecio.connect(_al_morir)


func _al_morir() -> void:
	if prestando():
		recoger("muerte")


func _unhandled_input(ev: InputEvent) -> void:
	if not ACTIVO or not (ev is InputEventKey):
		return
	var k: InputEventKey = ev as InputEventKey
	if not k.pressed or k.echo or not k.is_action("interactuar"):
		return
	if cerca() and usar():
		get_viewport().set_input_as_handled()


## ¿Está la jugadora a tiro de E del atril?
func cerca() -> bool:
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), _mundo)
	if j == null:
		return false
	var d: Vector3 = j.global_position - global_position
	d.y = 0.0
	return d.length() <= ALCANCE_USAR


## E junto al atril (o una prueba). Devuelve true si hizo algo (prestó o avisó).
func usar() -> bool:
	if not ACTIVO:
		return false
	if prestando():
		return false                                    # ya la tiene: E no hace nada (y no se come la tecla)
	if hasta != "" and Flags.i().tiene(hasta):
		var lz: Lanzador3D = _lanzador()
		if lz != null:
			lz.avisar(TXT_NADA, COLOR_AVISO)
		return true
	return prestar()


# ---------------------------------------------------------------------------------------------------------------------
#  El préstamo
# ---------------------------------------------------------------------------------------------------------------------

## La página que sustituirá: la primera disponible y vacía; si no hay, la última disponible.
static func indice_para(lz: Lanzador3D) -> int:
	var n: int = mini(Repertoire.pages_available(Grimorio.PAGES), lz.pages.size())
	for i in range(n):
		var p: Dictionary = lz.pages[i]
		if int(p["element"]) == int(Runes.Type.NONE) and (p["components"] as Array).is_empty() and int(p.get("element2", Runes.Type.NONE)) == int(Runes.Type.NONE):
			return i
	return maxi(n - 1, 0)


## La ficha de la página prestada (el mismo formato que las demás, con los glifos en los huecos de la corona).
func ficha() -> Dictionary:
	var lz: Lanzador3D = _lanzador()
	var p: Dictionary = {"element": Grimorio.GESTURE_TO_RUNE[sello], "element_q": 1.0, "element2": Runes.Type.NONE, "element2_q": 1.0, "element_viejo": 1,
		"components": [], "undo": [], "nombre": "Página del atril", "nombre_propio": true}
	var n: int = 0
	for g in glifos:
		var comp: Dictionary = lz._component_en(p, lz._sector_de_orden(n))
		(comp["sigils"] as Array).append(String(g))
		(comp["quality"] as Array).append(1.0)
		n += 1
	return p


func prestar() -> bool:
	if not ACTIVO or not is_inside_tree():
		return false
	var lz: Lanzador3D = _lanzador()
	if lz == null:
		return false
	if sello != "" and (problema_de("+".join(PackedStringArray([sello] + glifos))) != ""):
		return false
	if _vigente != null and _vigente != self:
		_vigente.recoger("otro_atril")
	elif _vigente == self:
		return false
	# 1) LA FOTO de todo lo que se va a tocar.
	var paginas: Array = []
	for p in lz.pages:
		paginas.append((p as Dictionary).duplicate(true))
	_foto = {"paginas": paginas, "pagina": lz.page, "elementos": Repertoire._elements.duplicate(), "glifos": Repertoire._sigils.duplicate(),
		"guardadas": Repertoire.paginas.duplicate(true), "permite": lz.prestamo_permite.duplicate(), "indice": -1}
	_vigente = self
	_lz_vigente = lz
	lz.prestamo_en_curso = true
	lz.prestamo_permite = permite.duplicate()
	var receta: String = ""
	if sello != "":
		# 2) El repertorio: el sello y los glifos prestados se activan (sin pasar por el tope de capacidad: es solo mientras dure).
		if not Repertoire._elements.has(sello):
			Repertoire._elements.append(sello)
		for g in glifos:
			var r: String = Sigils.repertorio_de(String(g))
			if not Repertoire._sigils.has(r):
				Repertoire._sigils.append(r)
		# 3) La página: sustituye a una; se elige y sale rótulo.
		var idx: int = indice_para(lz)
		_foto["indice"] = idx
		var p: Dictionary = lz.pages[idx]
		p.clear()
		var f: Dictionary = ficha()
		for k in f:
			p[k] = f[k]
		lz._resumenes = [{}, {}, {}]
		lz.cooldown_left[idx] = 0.0
		lz.cooldown_total[idx] = 0.0
		lz.prestamo_indice = idx
		lz.page = idx
		receta = texto_receta()
		lz.avisar("Página prestada: %s" % receta, COLOR_AVISO)
	if not permite.is_empty():
		lz.avisar(texto_permite(lz), COLOR_AVISO)
	veces += 1
	# 6/12 revisión SFX H19: una hoja al recibir la página. No al cargar ni al entrar en un nivel: un atril `auto` con la jugadora ya dentro de su
	# sala presta en su primer vistazo, y eso no suena (`_reloj` = s que lleva montado). Al devolver suena el mismo más suave (`recoger`).
	if _reloj >= T_SIN_SONIDO:
		Sfx.play(self, "atril_presta")
	PlayLog.event("atril_presta", {"pagina": "+".join(PackedStringArray([sello] + glifos)) if sello != "" else "", "permite": Array(permite)})
	presto.emit(receta)
	return true


## Acaba el préstamo y lo deja TODO como estaba. Seguro de llamar sin préstamo.
func recoger(motivo: String) -> void:
	if _vigente != self:
		return
	var lz: Lanzador3D = _lz_vigente
	var foto: Dictionary = _foto
	_vigente = null
	_foto = {}
	_lz_vigente = null
	ultimo_motivo = motivo
	# El repertorio es estático: se devuelve aunque la jugadora ya no exista (cambio de nivel).
	Repertoire._elements = foto["elementos"]
	Repertoire._sigils = foto["glifos"]
	if lz != null and is_instance_valid(lz):
		var paginas: Array = foto["paginas"]
		for i in range(mini(paginas.size(), lz.pages.size())):
			var p: Dictionary = lz.pages[i]
			p.clear()
			var copia: Dictionary = (paginas[i] as Dictionary).duplicate(true)
			for k in copia:
				p[k] = copia[k]
		lz.page = int(foto["pagina"])
		lz.prestamo_indice = -1
		lz.prestamo_permite = foto["permite"]
		lz.prestamo_en_curso = false
		lz._resumenes = [{}, {}, {}]
		if lz.libro != null and lz.libro.has_method("queue_redraw"):
			lz.libro.queue_redraw()
		if motivo != "nivel" and is_inside_tree() and (foto["indice"] as int) >= 0:
			lz.avisar(TXT_RECOGE, COLOR_AVISO)
	# 6/12 revisión SFX H19: al devolver, la misma hoja más suave. Solo al salir de la sala o por la flag: al cambiar de nivel o morir no,
	# y con «otro_atril» ya suena el préstamo nuevo.
	if (motivo == "sala" or motivo == "flag") and is_inside_tree():
		Sfx.play(self, "atril_presta", 0.0, DB_DEVUELVE)
	Repertoire.paginas = foto["guardadas"]
	PlayLog.event("atril_recoge", {"motivo": motivo})
	recogido.emit(motivo)


# ---------------------------------------------------------------------------------------------------------------------
#  El control en negativo (`permite=`): lo lee Lanzador3D._preparar_pagina ANTES de gastar nada
# ---------------------------------------------------------------------------------------------------------------------

## «Aquí solo valen: fuego, agua».
static func texto_permite(lz: Lanzador3D) -> String:
	return "Aquí solo valen: %s" % ", ".join(lz.prestamo_permite)


## El primer sello de la ficha que NO está permitido ("" si todos valen o no hay restricción). Con dos sellos (pareja) se miran los dos.
static func sello_no_permitido(lz: Lanzador3D, ficha_pagina: Dictionary) -> String:
	if not ACTIVO or lz.prestamo_permite.is_empty():
		return ""
	for clave in ["element", "element2"]:
		var tipo: Variant = ficha_pagina.get(clave, Runes.Type.NONE)
		if int(tipo) == int(Runes.Type.NONE):
			continue
		var nombre: String = lz._gesture_name_of(tipo)
		if nombre != "" and not lz.prestamo_permite.has(nombre):
			return nombre
	return ""

extends CanvasLayer
## 24/12/2026 · Nivel PtPosicion (tools\probar_posicion_pies.cmd): tres hechizos ya puestos en las teclas 1, 2 y 3, porque el glifo Posición aún no tiene dibujo,
## y la tecla O, que apaga y enciende la regla «también bajo los pies» (`Lanzador3D.POSICION_BAJO_PIES`) para comparar.
## 26/12: la U apaga y enciende las casillas marcadas al alcance (`Lanzador3D.CASILLAS_POSICION`).
## 26/12: la X cambia las teclas 1-3 a las trampas (fuego, agua y tierra + Suelo); la Y apaga y enciende la casilla viva (`GlifoSueloVfx.CASILLA_VIVA`).
## 26/12/2026: la X da ya cuatro tandas en ciclo (Posición → trampas → regueros → suelo real → Posición) y la L apaga y enciende el reguero (`GlifoSuelo.REGUERO`; L porque G, H y J ya son del juego).
## 26/12/2026: la V apaga y enciende el SUELO DE VERDAD (`GlifoSuelo.SUELO_REAL`). V porque casi todas las letras son ya del juego o de la maqueta, y la V sola no hace nada en la partida (la maqueta solo usa Alt+V).
## 27/12/2026 (MS-1038): la X da una quinta tanda, «escalera» (tierra + suelo + flecha + altura), y la tecla 5 apaga y enciende `GlifoSuelo.ESCALERA`. 5 porque no queda ninguna letra libre y del 1 al 4 ya son del juego.
## 27/12/2026 (MS-1044): la X da una sexta tanda, «cornisa» (bloque de tierra y muros de agua y de tierra con Posición), y la tecla 6 apaga y enciende `Lanzador3D.POSICION_SOBRE_CORNISA`.

const RECETAS: Array = [
	{"elemento": "tierra", "glifos": ["suelo"], "texto": "Tierra + Suelo"},
	{"elemento": "tierra", "glifos": ["suelo", "posicion"], "texto": "Tierra + Suelo + Posición"},
	{"elemento": "agua", "glifos": ["posicion"], "texto": "Agua + Posición"}]

const TRAMPAS: Array = [
	{"elemento": "fuego", "glifos": ["suelo"], "texto": "Fuego + Suelo"},
	{"elemento": "agua", "glifos": ["suelo"], "texto": "Agua + Suelo"},
	{"elemento": "tierra", "glifos": ["suelo"], "texto": "Tierra + Suelo"}]

## 26/12/2026: la flecha con Suelo. Las dos primeras dejan un reguero de trampas; la tierra es el tramo de losas de siempre, para comparar.
const REGUEROS: Array = [
	{"elemento": "fuego", "glifos": ["suelo", "flecha"], "texto": "Fuego + Suelo + Flecha"},
	{"elemento": "agua", "glifos": ["suelo", "flecha"], "texto": "Agua + Suelo + Flecha"},
	{"elemento": "tierra", "glifos": ["suelo", "flecha"], "texto": "Tierra + Suelo + Flecha"}]

## 26/12/2026: el suelo de verdad. 1 y luego 2: el pulso corre por el reguero de agua; 3 cruzándolo lo seca; 1 sobre el de fuego lo apaga.
const SUELO_DE_VERDAD: Array = [
	{"elemento": "agua", "glifos": ["suelo", "flecha"], "texto": "Agua + Suelo + Flecha"},
	{"elemento": "agua", "glifos": ["raido"], "texto": "Agua + Pulso"},
	{"elemento": "fuego", "glifos": ["suelo", "flecha"], "texto": "Fuego + Suelo + Flecha"}]

## 27/12/2026: la escalera. Cada Altura es un peldaño de 0,52 (se sube andando); la raya añade un rellano. Las cornisas del nivel están a +1: con 1 Altura, lanzada desde dos casillas, ya se llega.
const ESCALERAS: Array = [
	{"elemento": "tierra", "glifos": ["suelo", "flecha", "altura"], "texto": "Tierra + Suelo + Flecha + Altura"},
	{"elemento": "tierra", "glifos": ["suelo", "flecha", "altura", "altura"], "texto": "Tierra + Suelo + Flecha + Altura ×2"},
	{"elemento": "tierra", "glifos": ["suelo", "flecha", "altura", "altura", "linea_x"], "texto": "Tierra + Suelo + Flecha + Altura ×2 + raya (rellano)"}]

## 27/12/2026 (MS-1044): las cornisas con Posición. Se prueba colocándose a dos casillas de una cornisa del nivel y apuntando a una casilla de arriba.
const CORNISAS: Array = [
	{"elemento": "tierra", "glifos": ["posicion"], "texto": "Tierra + Posición (bloque)"},
	{"elemento": "agua", "glifos": ["linea_z", "posicion"], "texto": "Agua + Muro + Posición"},
	{"elemento": "tierra", "glifos": ["linea_z", "posicion"], "texto": "Tierra + Muro + Posición"}]

const TANDAS: Array = [RECETAS, TRAMPAS, REGUEROS, SUELO_DE_VERDAD, ESCALERAS, CORNISAS]      ## en el orden en que las pasa la X
const NOMBRES_TANDA: PackedStringArray = ["Posición", "trampas", "regueros", "suelo real", "escalera", "cornisa"]

var _texto: Label = null
var _tanda: int = 0             ## índice de `TANDAS`: qué llevan las teclas 1-3


func _ready() -> void:
	layer = 6
	var panel := PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.04, 0.04, 0.72)
	fondo.set_corner_radius_all(6)
	fondo.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", fondo)
	panel.position = Vector2(16.0, 180.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_texto = Label.new()
	_texto.add_theme_font_size_override("font_size", 15)
	_texto.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	panel.add_child(_texto)
	_pintar()


func _exit_tree() -> void:
	Lanzador3D.POSICION_BAJO_PIES = true
	Lanzador3D.CASILLAS_POSICION = true
	GlifoSueloVfx.CASILLA_VIVA = true
	GlifoSuelo.REGUERO = true
	GlifoSuelo.SUELO_REAL = true
	GlifoSuelo.ESCALERA = true
	Lanzador3D.POSICION_SOBRE_CORNISA = true


## El lanzador se monta unos fotogramas después que la escena.
func _process(_delta: float) -> void:
	var l: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if l == null or not l.fichas_combate.is_empty():
		return
	var fichas: Array[Dictionary] = []
	for r in TANDAS[_tanda]:
		for k in l.rune_database:
			if Objetos.elemento_de(l.rune_database[k] as RuneData) == String(r["elemento"]):
				fichas.append({"element": k, "components": [{"sigils": (r["glifos"] as Array).duplicate()}], "origen_explicito": true})
				break
	l.fichas_combate = fichas


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_O:
		Lanzador3D.POSICION_BAJO_PIES = not Lanzador3D.POSICION_BAJO_PIES
		PlayLog.event("posicion_bajo_pies", {"activa": Lanzador3D.POSICION_BAJO_PIES})
		_pintar()
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_U:
		Lanzador3D.CASILLAS_POSICION = not Lanzador3D.CASILLAS_POSICION
		PlayLog.event("casillas_posicion", {"activas": Lanzador3D.CASILLAS_POSICION})
		_pintar()
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_X:
		_tanda = (_tanda + 1) % TANDAS.size()
		var l: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
		if l != null:
			var ninguna: Array[Dictionary] = []
			l.fichas_combate = ninguna           # `_process` las vuelve a poner con la otra tanda
		_pintar()
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_Y:
		GlifoSueloVfx.CASILLA_VIVA = not GlifoSueloVfx.CASILLA_VIVA
		PlayLog.event("casilla_viva", {"activa": GlifoSueloVfx.CASILLA_VIVA})
		_pintar()
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_L:
		GlifoSuelo.REGUERO = not GlifoSuelo.REGUERO
		PlayLog.event("reguero", {"activo": GlifoSuelo.REGUERO})
		_pintar()
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_V and not ev.alt_pressed:      # Alt+V es de la maqueta (acabado del agua)
		GlifoSuelo.SUELO_REAL = not GlifoSuelo.SUELO_REAL
		PlayLog.event("suelo_real", {"activo": GlifoSuelo.SUELO_REAL})
		_pintar()
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_5 and not ev.alt_pressed:      # Alt+número es de los atajos de sala
		GlifoSuelo.ESCALERA = not GlifoSuelo.ESCALERA
		PlayLog.event("escalera", {"activa": GlifoSuelo.ESCALERA})
		_pintar()
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_6 and not ev.alt_pressed:      # Alt+número es de los atajos de sala
		Lanzador3D.POSICION_SOBRE_CORNISA = not Lanzador3D.POSICION_SOBRE_CORNISA
		PlayLog.event("posicion_sobre_cornisa", {"activa": Lanzador3D.POSICION_SOBRE_CORNISA})
		_pintar()
		get_viewport().set_input_as_handled()


func _pintar() -> void:
	var t: String = "Mantén la tecla, apunta con el ratón y suelta\n"
	var tanda: Array = TANDAS[_tanda]
	for i in tanda.size():
		t += "%d · %s\n" % [i + 1, tanda[i]["texto"]]
	_texto.text = t + "O · Bajo los pies: %s\nU · Casillas al alcance: %s" % ["SÍ" if Lanzador3D.POSICION_BAJO_PIES else "NO", "SÍ" if Lanzador3D.CASILLAS_POSICION else "NO"]
	_texto.text += "\nX · Teclas 1-3: %s\nY · Casilla viva: %s (vale para las que plantes después)" % [NOMBRES_TANDA[_tanda], "SÍ" if GlifoSueloVfx.CASILLA_VIVA else "NO"]
	_texto.text += "\nL · Reguero: %s" % ("SÍ" if GlifoSuelo.REGUERO else "NO")
	_texto.text += "\nV · Suelo de verdad: %s (vale para lo que plantes después)" % ("SÍ" if GlifoSuelo.SUELO_REAL else "NO")
	_texto.text += "\n5 · Escalera: %s" % ("SÍ" if GlifoSuelo.ESCALERA else "NO")
	_texto.text += "\n6 · Posición sobre cornisa: %s" % ("SÍ" if Lanzador3D.POSICION_SOBRE_CORNISA else "NO")

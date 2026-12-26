extends CanvasLayer
## 24/12/2026 · Nivel PtPosicion (tools\probar_posicion_pies.cmd): tres hechizos ya puestos en las teclas 1, 2 y 3, porque el glifo Posición aún no tiene dibujo,
## y la tecla O, que apaga y enciende la regla «también bajo los pies» (`Lanzador3D.POSICION_BAJO_PIES`) para comparar.
## 26/12: la U apaga y enciende las casillas marcadas al alcance (`Lanzador3D.CASILLAS_POSICION`).
## 26/12: la X cambia las teclas 1-3 a las trampas (fuego, agua y tierra + Suelo) y vuelve; la Y apaga y enciende la casilla viva (`GlifoSueloVfx.CASILLA_VIVA`).

const RECETAS: Array = [
	{"elemento": "tierra", "glifos": ["suelo"], "texto": "Tierra + Suelo"},
	{"elemento": "tierra", "glifos": ["suelo", "posicion"], "texto": "Tierra + Suelo + Posición"},
	{"elemento": "agua", "glifos": ["posicion"], "texto": "Agua + Posición"}]

const TRAMPAS: Array = [
	{"elemento": "fuego", "glifos": ["suelo"], "texto": "Fuego + Suelo"},
	{"elemento": "agua", "glifos": ["suelo"], "texto": "Agua + Suelo"},
	{"elemento": "tierra", "glifos": ["suelo"], "texto": "Tierra + Suelo"}]

var _texto: Label = null
var _trampas: bool = false      ## las teclas 1-3 llevan `TRAMPAS` en vez de `RECETAS`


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


## El lanzador se monta unos fotogramas después que la escena.
func _process(_delta: float) -> void:
	var l: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if l == null or not l.fichas_combate.is_empty():
		return
	var fichas: Array[Dictionary] = []
	for r in (TRAMPAS if _trampas else RECETAS):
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
		_trampas = not _trampas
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


func _pintar() -> void:
	var t: String = "Mantén la tecla, apunta con el ratón y suelta\n"
	var tanda: Array = TRAMPAS if _trampas else RECETAS
	for i in tanda.size():
		t += "%d · %s\n" % [i + 1, tanda[i]["texto"]]
	_texto.text = t + "O · Bajo los pies: %s\nU · Casillas al alcance: %s" % ["SÍ" if Lanzador3D.POSICION_BAJO_PIES else "NO", "SÍ" if Lanzador3D.CASILLAS_POSICION else "NO"]
	_texto.text += "\nX · Teclas 1-3: %s\nY · Casilla viva: %s (vale para las que plantes después)" % ["trampas" if _trampas else "Posición", "SÍ" if GlifoSueloVfx.CASILLA_VIVA else "NO"]
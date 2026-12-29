extends "res://escenas/atajos_playtest.gd"
## 22/12/2026: para probar los tres puzles de física del Bosque 02 sin cruzar el nivel. Alt+1, Alt+2 y Alt+3 llevan a cada sala (escena PruebaPuzlesFisica,
## tools\\probar_puzles_fisica.cmd). El nivel es el de la ruta (BosqueProto02): no hay copia del mapa. Sin panel de revisión: el veredicto va en el tablero.
## Alt+4 a Alt+6, las tres salas de cuestas. Con el Bosque 03 (escena PruebaCuestasBosque03) o el Bosque 01 (PruebaCuestasBosque01), las suyas: tools\\probar_cuestas_bosques.cmd.

const SALAS: Array = [
	[1, "La corredoira de la pólvora", Rect2i(58, 9, 5, 7)],
	[2, "El claro de los tocones", Rect2i(32, 71, 9, 7)],
	[3, "La poza", Rect2i(14, 74, 9, 5)],
	[4, "La cornisa", Rect2i(13, 45, 11, 4)],
	[5, "Desde arriba", Rect2i(83, 65, 8, 4)],
	[6, "El contrapeso", Rect2i(60, 37, 11, 3)]]
const SALAS_BOSQUE03: Array = [
	[1, "El calzo", Rect2i(59, 29, 7, 4)],
	[2, "Lo que pesa no sube", Rect2i(41, 28, 10, 3)],
	[3, "La hondonada", Rect2i(25, 32, 11, 3)]]
const SALAS_BOSQUE01: Array = [
	[1, "El vallecito", Rect2i(25, 38, 11, 3)],
	[2, "Las cuatro antorchas del tronco", Rect2i(25, 62, 11, 4)],
	[3, "Las antorchas de la esquina", Rect2i(30, 11, 3, 4)]]      ## 2 y 3: 29/12, haz de 2 casillas (tools\\probar_haz_bosque01.cmd)


func _leer() -> void:
	var otras: Dictionary = {"PuestoLeonardo": SALAS_BOSQUE03, "Bosque01Prototipo01": SALAS_BOSQUE01}
	for k in otras.get(String(get_parent().get("nivel")), SALAS):
		salas.append({"n": k[0], "titulo": k[1], "nombre": "fisica_%d" % int(k[0]), "rect": k[2]})
	var capa := CanvasLayer.new()
	capa.layer = 6
	add_child(capa)
	_panel = PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.04, 0.04, 0.72)
	fondo.set_corner_radius_all(6)
	fondo.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", fondo)
	capa.add_child(_panel)
	_hud = Label.new()
	_hud.add_theme_font_size_override("font_size", 15)
	_hud.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	_panel.add_child(_hud)
	_pintar()


## La esquina del Bosque 01 se resuelve con el Rebote, que en la ruta se gana antes, dentro del nivel: al saltar a ella se da.
func ir_a(n: int) -> bool:
	if n == 3 and String(get_parent().get("nivel")) == "Bosque01Prototipo01":
		Repertoire.unlock_sigil("rebote")
	return super.ir_a(n)


func _pintar() -> void:
	var aqui: Dictionary = sala_actual()
	var t: String = "FÍSICA Y CUESTAS · F golpea\n"
	for s in salas:
		t += "%s Alt+%d · %s\n" % ["▶" if not aqui.is_empty() and int(aqui["n"]) == int(s["n"]) else "  ", int(s["n"]), String(s["titulo"])]
	_hud.text = t.strip_edges(false, true)
	_panel.reset_size()
	_panel.position = Vector2(get_viewport().get_visible_rect().size.x - _panel.size.x - 16.0, 48.0)

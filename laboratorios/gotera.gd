extends "res://escenas/atajos_playtest.gd"

# Tres copias con banderas distintas. Se conserva la página al saltar de una a otra.
var listo := false
var puzles: Puzle3D

func _enter_tree() -> void:
	get_parent().set("kit", Lanzador3D.PREFIJO_RUTA + "BosqueProto02")

func _process(delta: float) -> void:
	super(delta)
	if listo or salas.size() != 3 or _jugador() == null:
		return
	puzles = get_parent().get_node("Puzles")
	if puzles.nodo("cats3_gotera") == null:
		return
	if ir_a(1):
		Repertoire.max_sigils_per_page = 3
		listo = true
		_pintar()

# El borde sur queda oculto por los árboles. Entrar dentro del claro.
func ir_a(n: int) -> bool:
	if not is_instance_valid(puzles) or n < 1 or n > salas.size():
		return false
	var j := _jugador()
	var cabo := puzles.nodo("cats%d_cuerda" % n) as Cuerda3D
	if j == null or cabo == null:
		return false
	var c := cabo.celda + Vector2i.DOWN
	var p := Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	j.position = p
	if j.pj != null:
		j.pj.position = p
	return true

func _pintar() -> void:
	if not listo or _hud == null:
		return
	var actual := int(sala_actual().get("n",1))
	var prefijo := "cats%d_" % actual
	var boca := puzles.nodo(prefijo+"gotera") as TrampaDragon3D
	var luz := puzles.nodo(prefijo+"brasero") as Reactivo3D
	var agua := "Chorro activo" if boca.fase == TrampaDragon3D.Fase.FUEGO else "Pausa del chorro"
	if not boca.activa:
		agua = "Agua cortada"
	elif boca.fase == TrampaDragon3D.Fase.AVISO:
		agua = "¡Vuelve el agua!"
	var objetivo := "Enciende el brasero para abrir el cofre"
	if luz.is_lit:
		objetivo = "E junto al cofre para abrirlo"
	if puzles._cumple(prefijo+"cofre","abierto"):
		objetivo = "Cofre abierto  ·  Prueba otra página"
	_hud.text = "La gotera   %d / 3    ·    %s\n%s\nAlt + 1 / 2 / 3   ·   Intro para valorar" % [actual,agua,objetivo]
	_panel.reset_size()
	_panel.position = Vector2(get_viewport().get_visible_rect().size.x - _panel.size.x - 16,56)

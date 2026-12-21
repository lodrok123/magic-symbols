extends "res://escenas/atajos_playtest.gd"

const OBJETIVOS := [
 "Agua en las dos pilas y fuego en el centro",
 "Riega la pila del rincón",
 "Sube el agua de los dos aljibes",
 "Llega al archivo al otro lado de la grieta",
 "Pisa la placa al desbordar el canal",
 "Cruza hasta el embarcadero del fondo"
]
var listo := false
var ultima := 0

func _process(delta: float) -> void:
	super(delta)
	if not listo and salas.size() == OBJETIVOS.size() and _jugador() != null:
		Repertoire.fijar_capacidad(3,8)
		Repertoire.max_sigils_per_page = 4
		listo = ir_a(1)
	if listo:
		var n := int(sala_actual().get("n", 1))
		if n != ultima:
			ultima = n
			var elementos := PackedStringArray(["fuego","agua"])
			if n >= 4:
				elementos.append("tierra")
			Repertoire.set_active(elementos, PackedStringArray(["flecha","haz","muro","raido","suelo","rebote","buscar","retardo"]))
			_pintar()

func ir_a(n: int) -> bool:
	if n < 1 or n > salas.size() or _jugador() == null:
		return false
	var r: Rect2i = salas[n-1].rect
	var c := Vector2i(r.get_center().x,r.end.y-4)
	if n == 2:
		c.x -= 2
	var j := _jugador()
	j.position = Terreno3D.centro_de(c,Terreno3D.y_pies(c))
	if j.pj != null:
		j.pj.position = j.position
	return true

func _pintar() -> void:
	if not listo or _hud == null or ultima == 0:
		return
	var sala: Dictionary = salas[ultima-1]
	var objetivo: String = OBJETIVOS[ultima-1]
	var c = get_parent().get_node("Puzles").nodo("cats%d_cofre" % ultima)
	if c != null:
		if get_parent().get_node("Puzles")._cumple("cats%d_cofre" % ultima,"abierto"):
			objetivo = "Cofre abierto"
		elif ultima in [1,2,3,5] and c.sellado_cumplido():
			objetivo = "Sello abierto · E junto al cofre"
	_hud.text = "%s %s  ·  %s\n%s\nAlt + 1–6   ·   Alt + 0 siguiente   ·   Intro para valorar" % [MARCAS[estado_de(sala)],sala.titulo,"Subida" if ultima < 4 else "Regreso", objetivo]
	_panel.reset_size()
	_panel.position = Vector2(get_viewport().get_visible_rect().size.x - _panel.size.x - 16,56)

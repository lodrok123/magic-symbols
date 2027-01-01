extends "res://laboratorios/fisicas/reglas_fisica.gd"

var rueda: Molino3D
var movil: Combate3D
var puesto: Combate3D
var pausa := 0.0
var escuchar := true
var avisos := 0
var cabecera := ""


func _montar() -> void:
	super._montar()
	rueda = puzles.pieza("rueda").nodo
	movil = puzles.pieza("movil").nodo
	puesto = puzles.pieza("puesto").nodo
	cabecera = "Agua a las palas para distraer · Fuego al hielo para abrir la reja"
	if not puzles.avisos.is_empty():
		cabecera = " · ".join(puzles.avisos)
	rueda.impulso_pala.connect(_golpe)
	rueda.girando.connect(_embrague)


func _golpe() -> void:
	# Los impactos continuos cuentan como un solo golpe hasta que cesan.
	if pausa <= 0.0:
		Sfx3D.play(rueda, Molino3D.SFX_EMBRAGUE, -3.0, 0.88)
		_avisar()
	pausa = 0.65


func _embrague(si: bool) -> void:
	if si and pausa <= 0.0:
		_avisar()
		pausa = 0.65


func _avisar() -> void:
	if escuchar:
		avisos += 1
		Combate3D.ruido(get_tree(), rueda.global_position, 4.5 * Terreno3D.casilla)


func _unhandled_key_input(e: InputEvent) -> void:
	super._unhandled_key_input(e)
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_O:
		escuchar = not escuchar


func _lectura(g: Combate3D) -> String:
	if not is_instance_valid(g) or g.muerto:
		return "derrotado"
	if g.objetivo != null:
		return "en combate"
	if g.estado == "oye":
		return "investiga"
	return ("ha oído %d" % g.ruidos_oidos if g.ruidos_oidos > 0 else "en su puesto") if g.quieto else "vigila"


func _process(delta: float) -> void:
	pausa = maxf(0.0, pausa - delta)
	if not is_instance_valid(rueda):
		return
	var giro := "engranada" if rueda.activo else ("gira libre" if absf(rueda.velocidad) > 0.05 else "parada")
	estado.text = "%s\nRueda %s   ·   Móvil %s   ·   Fijo %s\nO  Reacción al ruido %s   ·   Avisos %d   ·   R  Reiniciar" % [
		cabecera, giro, _lectura(movil), _lectura(puesto), "activo" if escuchar else "inactivo", avisos]

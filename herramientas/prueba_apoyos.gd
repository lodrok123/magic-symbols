extends SceneTree

const Apoyos = preload("res://jugador/apoyos_pie.gd")
var fallos := 0

func _check(condicion: bool, nombre: String) -> void:
	if not condicion:
		print("FALLO ", nombre)
		fallos += 1

func _initialize() -> void:
	var p := Apoyos.new()
	p.perfil = Apoyos.ANDAR
	_check(p.avanzar(0.94, true) == 0, "anclaje")
	_check(p.avanzar(0.06, true) == 0 and p.vuelta == 1, "costura sin pisada")
	_check(p.avanzar(p.perfil[0].x, true) == 1, "extremo inclusivo")
	_check(p.avanzar(p.perfil[0].x, true) == 0, "pausa")
	_check(p.avanzar(0.8, true) == 2, "derecha")
	_check(p.avanzar(0.31, true) == 1, "vuelta con pisada")
	for i in 120:
		_check(p.avanzar(fmod(0.31 + i / 30.0, 1.0), false) == 0, "pared")
	_check(p.avanzar(-1.0, false) == 0 and p.avanzar(0.9, true) == 0, "sin lectura y retorno")
	_check(p.avanzar(0.2, true) == 0 and p.avanzar(0.8, true) == 3 and p.ultimo == 2, "dos cruces")
	p.reiniciar()
	p.perfil = Apoyos.CORRER
	_check(p.avanzar(0.55, true) == 0, "reinicio sin pasado")
	_check(p.avanzar(0.58, false) == 0 and p.avanzar(0.8, true) == 2, "reanudar")
	print("FALLOS: ", fallos)
	quit(fallos)

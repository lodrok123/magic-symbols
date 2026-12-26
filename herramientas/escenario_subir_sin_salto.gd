extends "res://herramientas/escenario_base.gd"
## 11/12/2026 · A +1 SIN SALTO (MS-360, Pablo: «Con rampa y hechizos. Saltar tenemos que ver cómo integrarlo»). En Bosque 02, con la jugadora andando con las
## teclas y saltando sin parar (Espacio cada 0,4 s):
##   1  saltando NO se sube a una casilla +1
##   2  con el escalón de suelo + tierra delante (medio nivel) se sube andando: 0 → escalón → +1
##   3  bajar de +1 sigue siendo libre
##   4  `Jugador3D.sube_saltando_nivel` (Terra Fina, Monte Sumicio) devuelve lo de antes: saltando se sube
##   godot --headless --path . --script res://herramientas/escenario_subir_sin_salto.gd

const ABAJO := Vector2i(25, 5)
const ESCALON := Vector2i(27, 5)
const ALTA := Vector2i(28, 5)


## Pulsa y suelta «saltar» cada 0,4 s mientras `activo`.
class Saltador extends Node:
	var activo: bool = false
	var t: float = 0.0
	func _process(delta: float) -> void:
		if not activo:
			if Input.is_action_pressed("saltar"):
				Input.action_release("saltar")
			return
		t += delta
		if fmod(t, 0.4) < 0.2:
			Input.action_press("saltar")
		else:
			Input.action_release("saltar")


var saltador: Saltador = null


func _escenario() -> void:
	kit_de_pruebas = true
	await cargar("res://escenas/PruebaBosque02.tscn", true)
	if jugador == null:
		return
	saltador = Saltador.new()
	root.add_child(saltador)
	Jugador3D.sube_saltando_nivel = false
	Terreno3D.fijar_altura(ALTA, 1)
	var y0: float = Terreno3D.y_pies(ABAJO)
	var y1: float = Terreno3D.y_pies(ALTA)
	_ok("0 la casilla alta está un nivel por encima", y1 - y0 > 0.9, "%.2f u" % (y1 - y0))

	# 1 · saltando contra el +1
	colocar_jugador(ABAJO)
	await avanzar(10)
	# 20/12: los topes de los cuatro trayectos (5 y 6 s) se pensaron para el andar de 1,6 u/s; `s_andando` los pasa a la velocidad real de la jugadora
	# (1,12 u/s desde el 15/12) con el mismo margen. En el caso 1 más tiempo es más exigente (más saltos contra el +1).
	saltador.activo = true
	await mover_hacia(ALTA, s_andando(5.0), 0.3)
	saltador.activo = false
	await avanzar_s(1.0)
	_ok("1 saltando no se sube a +1", celda_jugador() != ALTA and jugador.position.y < y0 + 0.3, "celda %s, y %.2f" % [celda_jugador(), jugador.position.y - y0])
	_ok("1 sí saltó", int(jugador.get("saltos")) > 0, "%d saltos" % int(jugador.get("saltos")))

	# 2 · el escalón de suelo + tierra
	Terreno3D.plataformas_tierra[ESCALON] = Terreno3D.y_pies(ESCALON) + Lanzador3D.ALTO_PLATAFORMA_TIERRA
	colocar_jugador(ABAJO)
	await avanzar(10)
	var llego: bool = await mover_hacia(ALTA, s_andando(6.0), 0.3)
	await avanzar_s(0.8)
	_ok("2 con el escalón se sube andando a +1", llego and celda_jugador() == ALTA and absf(jugador.position.y - y1) < 0.1, "celda %s, y %.2f (alta %.2f)" % [celda_jugador(), jugador.position.y - y0, y1 - y0])
	Terreno3D.plataformas_tierra.erase(ESCALON)

	# 3 · bajar
	llego = await mover_hacia(ABAJO, s_andando(5.0), 0.3)
	await avanzar_s(0.8)
	_ok("3 de +1 se baja sin más", llego and absf(jugador.position.y - y0) < 0.1, "y %.2f" % (jugador.position.y - y0))

	# 4 · interruptor
	Jugador3D.sube_saltando_nivel = true
	colocar_jugador(ABAJO)
	await avanzar(10)
	saltador.activo = true
	llego = await mover_hacia(ALTA, s_andando(5.0), 0.3)
	saltador.activo = false
	await avanzar_s(1.0)
	_ok("4 con sube_saltando_nivel se sube saltando, como antes", celda_jugador() == ALTA and absf(jugador.position.y - y1) < 0.1, "celda %s, y %.2f" % [celda_jugador(), jugador.position.y - y0])
	Jugador3D.sube_saltando_nivel = false
	Terreno3D.fijar_altura(ALTA, 0)

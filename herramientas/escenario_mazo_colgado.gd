extends "res://herramientas/escenario_base.gd"
## 15/12/2026 · Mazo colgado: la tierra lo balancea y golpea la casilla vecina; el fuego lo suelta y pisa la placa.
##   godot --headless --path . --script res://herramientas/escenario_mazo_colgado.gd

const TIERRA := preload("res://nucleo/earth_rune.tres")
const FUEGO := preload("res://nucleo/fire_rune.tres")
const AGUA := preload("res://nucleo/water_rune.tres")


func _escenario() -> void:
	await cargar("res://laboratorios/MazoColgado.tscn", true, 3000)
	if _fallos: return
	await avanzar(5)
	var lab = maqueta.get_node("Reglas")
	var sala: Puzle3D = lab.puzles
	_ok("Montaje sin avisos", sala != null and sala.avisos.is_empty(), str(sala.avisos) if sala != null else "")
	var mazo := sala.nodo("mazo") as MazoColgado3D
	var tinaja = sala.nodo("tinaja")
	var placa := sala.nodo("placa") as Pulsador3D
	var cofre = sala.nodo("cofre")
	_ok("Piezas", mazo != null and tinaja != null and placa != null and cofre != null)
	if _fallos: return
	_ok("Empieza colgado y quieto, placa libre y cofre sellado", not mazo.caido and mazo.angulo == 0.0 and not placa.activo and not cofre.call("sellado_cumplido"))
	_ok("Su casilla está bloqueada", Terreno3D.bloqueada(mazo.celda))
	_ok("El agua no le hace nada", not mazo.spell_reacts(AGUA))
	_ok("Tierra y fuego sí", mazo.spell_reacts(TIERRA) and mazo.spell_reacts(FUEGO))
	# Empujón hacia el oeste: no hay nada en esa casilla.
	mazo.on_spell_hit(TIERRA, Vector3.LEFT)
	var t := reloj.t
	while mazo.golpes == 0 and reloj.t - t < 3.0:
		await avanzar(1)
	_ok("Llega al tope por el oeste", mazo.golpes == 1 and reloj.t - t < 1.5, "%.2f s" % (reloj.t - t))
	_ok("En vacío no rompe la tinaja del otro lado", not tinaja.rota)
	await avanzar_s(8.0)
	_ok("La vuelta no golpea y acaba parado", mazo.golpes == 1 and mazo.angulo == 0.0 and mazo.vel == 0.0, "golpes %d ángulo %.3f" % [mazo.golpes, mazo.angulo])
	# Empujón hacia el este: la tinaja del hueco.
	mazo.on_spell_hit(TIERRA, Vector3.RIGHT)
	t = reloj.t
	var tope := 0.0
	while mazo.golpes == 1 and reloj.t - t < 3.0:
		await avanzar(1)
		tope = maxf(tope, absf(mazo.angulo))
	_ok("Rompe la tinaja del este al llegar al tope", mazo.golpes == 2 and tinaja.rota)
	_ok("No pasa de 45 grados", tope <= PI / 4.0 + 0.0001, "%.1f°" % rad_to_deg(tope))
	_ok("Colgado no pisa la placa", not placa.activo)
	# Fuego: quema el amarre.
	mazo.on_spell_hit(FUEGO, Vector3.RIGHT)
	_ok("No cae al instante", not mazo.caido)
	await avanzar_s(1.5)
	_ok("Cae", mazo.caido and mazo.is_in_group("peso"))
	await avanzar_s(0.5)
	_ok("Pisa la placa de peso 2", placa.activo, "peso %d" % placa.peso_en_casilla())
	_ok("El cofre queda libre", cofre.call("sellado_cumplido"))
	_ok("Caído ya no reacciona", not mazo.spell_reacts(TIERRA) and not mazo.spell_reacts(FUEGO))
	mazo.on_spell_hit(TIERRA, Vector3.LEFT)
	await avanzar_s(1.0)
	_ok("Caído no vuelve a golpear", mazo.golpes == 2)
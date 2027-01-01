extends SceneTree
## PRUEBA del sigilo del goblin asesino (AsesinoSigilo, 1/12): casi invisible a oscuras, la luz del bulbo y el fuego lo revelan.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_asesino_sigilo.gd

const S: float = 2.3
const LADO: int = 14
const DT: float = 1.0 / 30.0

var _fallos: int = 0


class JugadorFalso extends Jugador3D:
	func recibir_dano(_cantidad: float, _desde: Vector3 = Vector3.ZERO, _atraviesa_guardia: bool = false) -> void:
		pass


func _ok(c: bool, m: String) -> void:
	if c:
		print("OK    ", m)
	else:
		_fallos += 1
		print("FALLO ", m)


func _transparencias(pj: Pj3D) -> Array:
	var r: Array = []
	for m in pj.find_children("*", "GeometryInstance3D", true, false):
		if (m as Node).name != "sombra_contacto":
			r.append((m as GeometryInstance3D).transparency)
	return r


func _ticks(g: Combate3D, segundos: float) -> void:
	for _i in range(int(segundos / DT)):
		g._sigilo.tick(DT)
		Mundo3D.avanzar_iluminadas(DT)


func _initialize() -> void:
	preload("res://herramientas/modelo_asesino_prueba.gd").poner()
	Estado.nuevo()
	await process_frame
	var filas: PackedStringArray = []
	var bloq: Dictionary = {}
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			if x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1:
				f += "#"
				bloq[Vector2i(x, y)] = true
			else:
				f += "."
		filas.append(f)
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.cargar_datos(filas, bloq)
	Terreno3D.activar_fuente_casillas()
	Mundo3D.apagar_luces()
	var mundo := Mundo3D.new()
	root.add_child(mundo)
	var jug := JugadorFalso.new()
	var base := Vector3(6.5 * S, Terreno3D.alto_suelo, 6.5 * S)
	jug.position = base + Vector3(0.0, 0.0, 3.0 * S)
	jug.pj = Pj3D.new()
	mundo.add_child(jug.pj)
	var modelo := Pj3D.new()
	mundo.add_child(modelo)
	modelo.cargar("goblin_asesino")
	modelo.set_alto(0.85)
	modelo.position = base
	var g: Combate3D = Combate3D.equipar(modelo, mundo, jug, null)
	g.set_physics_process(false)
	g.altura = 0.85
	g.position = base
	g.casa = base
	await process_frame
	_ok(g._sigilo != null, "el goblin asesino lleva sigilo")
	var guerrero := Pj3D.new()
	mundo.add_child(guerrero)
	guerrero.cargar("goblin_warrior_chibi")
	var gw: Combate3D = Combate3D.equipar(guerrero, mundo, jug, null)
	gw.set_physics_process(false)
	await process_frame
	_ok(gw._sigilo == null, "el goblin guerrero no lleva sigilo")
	Combate3D.olvidar_fuego()

	# 1 · a oscuras: casi invisible
	_ticks(g, 1.0)
	var tr: Array = _transparencias(modelo)
	var minima: float = 1.0
	for t in tr:
		minima = minf(minima, float(t))
	_ok(g._sigilo.oculto() and minima >= 1.0 - AsesinoSigilo.ALFA_OCULTO - 0.001, "a oscuras está oculto: todas sus mallas (%d, dagas incluidas) a transparencia ≥ %.2f (mín %.2f)" % [tr.size(), 1.0 - AsesinoSigilo.ALFA_OCULTO, minima])
	_ok(tr.size() >= 3, "el sigilo alcanza también las dos dagas (%d mallas)" % tr.size())
	_ok(not g.apuntable(), "oculto, la asistencia de apuntado lo ignora")
	_ok(modelo._sombra == null or not modelo._sombra.visible, "oculto, sin sombra de contacto")
	_ok(g.vel_mult() * g._sigilo.vel_acecho() < g.vel_mult(), "oculto acecha andando (velocidad ×%.2f)" % g._sigilo.vel_acecho())
	g.health = g.vida_max * 0.5
	g._barra_destello = 0.5
	g._dibujar_estado(DT)
	_ok(not g._barra_vida.visible, "oculto no enseña la barra de vida aunque esté herido")

	# 2 · el bulbo de luz lo revela
	Mundo3D.iluminar(Terreno3D.celda_de(base) + Vector2i(2, 0), 5.0)
	_ticks(g, 0.5)
	_ok(g._sigilo.a_la_luz and not g._sigilo.oculto() and g._sigilo.alfa >= 0.999, "a 2 casillas de un bulbo de luz se revela entero (opacidad %.2f)" % g._sigilo.alfa)
	_ok(g.apuntable(), "revelado vuelve a ser apuntable")
	g._dibujar_estado(DT)
	_ok(g._barra_vida.visible, "revelado y herido, la barra de vida vuelve")
	Mundo3D.apagar_luces()
	_ticks(g, AsesinoSigilo.T_REVELADO * 0.5)
	_ok(not g._sigilo.oculto(), "al apagarse la luz sigue visible un rato (%.1f s)" % AsesinoSigilo.T_REVELADO)
	_ticks(g, AsesinoSigilo.T_REVELADO * 0.5 + 0.6)
	_ok(g._sigilo.oculto(), "y luego se desvanece otra vez")

	# 3 · el fuego lo revela (suelo quemado a 2 casillas: fuente de fuego de Combate3D.celdas_de_fuego)
	var c_fuego: Vector2i = Terreno3D.celda_de(base) + Vector2i(0, 2)
	if Terreno3D.estados != null and Combate3D.RODEA_SUELO_QUEMADO:
		Terreno3D.estados.poner(c_fuego, EstadosSuelo3D.QUEMADA, true)
		Combate3D.olvidar_fuego()
		_ticks(g, 0.5)
		_ok(g._sigilo.a_la_luz and not g._sigilo.oculto(), "con fuego a 2 casillas se revela")
		Terreno3D.estados.poner(c_fuego, EstadosSuelo3D.QUEMADA, false)
		Combate3D.olvidar_fuego()
		_ticks(g, AsesinoSigilo.T_REVELADO + 0.6)
	else:
		print("(sin EstadosSuelo3D en esta prueba: el fuego se prueba ardiendo)")
	# ardiendo él mismo
	g.quemando = 2.0
	_ticks(g, 0.5)
	_ok(not g._sigilo.oculto(), "ardiendo él mismo se revela")
	g.quemando = 0.0
	_ticks(g, AsesinoSigilo.T_REVELADO + 0.6)
	_ok(g._sigilo.oculto(), "apagado, vuelve a ocultarse")
	# fuego lejos (6 casillas) no lo revela
	if Terreno3D.estados != null and Combate3D.RODEA_SUELO_QUEMADO:
		var lejos: Vector2i = Terreno3D.celda_de(base) + Vector2i(0, -5) + Vector2i(5, 0)
		Terreno3D.estados.poner(lejos, EstadosSuelo3D.QUEMADA, true)
		Combate3D.olvidar_fuego()
		_ticks(g, 0.5)
		_ok(g._sigilo.oculto(), "un fuego lejano (a %.1f casillas) no lo revela" % Vector2(lejos - Terreno3D.celda_de(base)).length())
		Terreno3D.estados.poner(lejos, EstadosSuelo3D.QUEMADA, false)
		Combate3D.olvidar_fuego()

	# 4 · al atacar se deja ver un poco
	g._carga = 0.3
	_ticks(g, 0.5)
	_ok(absf(g._sigilo.alfa - AsesinoSigilo.ALFA_ATACANDO) < 0.01, "preparando el golpe se deja ver un poco (opacidad %.2f)" % g._sigilo.alfa)
	g._carga = 0.0
	_ticks(g, 0.5)

	# 5 · golpes
	var h_fuego := Hechizo.new()
	h_fuego.elemento = "fuego"
	g._sigilo.al_golpe(h_fuego)
	_ticks(g, 0.4)
	_ok(not g._sigilo.oculto() and g._sigilo.revelado_t > 1.0, "un golpe de fuego lo revela")
	_ticks(g, AsesinoSigilo.T_REVELADO + 0.6)
	var h_agua := Hechizo.new()
	h_agua.elemento = "agua"
	g._sigilo.al_golpe(h_agua)
	_ticks(g, 0.4)
	_ok(not g._sigilo.oculto(), "otro golpe lo deja ver un momento")
	_ticks(g, AsesinoSigilo.T_GOLPE_VISIBLE + 0.6)
	_ok(g._sigilo.oculto(), "y vuelve a ocultarse antes que con la luz")

	# 6 · muerto se ve
	g.muerto = true
	g._sigilo.tick(DT)
	_ok(_transparencias(modelo).max() <= 0.001, "muerto se ve entero")
	print("RESULTADO asesino_sigilo · FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

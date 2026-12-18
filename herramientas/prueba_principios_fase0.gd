extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · Fase 0 de docs/PRINCIPIOS_PUZLES_2026-12-16.md (docs/FASE0_REVISION_PUZLES_R1_R5_2026-12-16.md, arreglos 1–3):
##   · la pila de agua (embudo, `pulsador modo=agua`) se llena con el agua del MUNDO, no solo con el golpe de un hechizo: una fuente del
##     simulador en su casilla, el chorro de una tinaja que cae en ella o la casilla inundada; mientras entra sigue llena y al dejar de entrar
##     se vacía en `rearme` s;
##   · la palanca (`pulsador modo=palanca`) no es blanco de hechizos: solo E (la E de verdad la prueban las plantillas vagoneta_* en
##     comprobar_puzles_agua con `usa palanca`);
##   · una puerta SIN llave con `abierto=<flag>` pone la flag al abrirla y nace abierta si ya estaba puesta.
##   godot --headless --path . --script res://herramientas/prueba_principios_fase0.gd

const PILA := Vector2i(11, 33)


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE, false)
	await avanzar(20)
	colocar_jugador(Vector2i(2, 21))
	await _pila()
	await _palanca()
	await _puerta()
	await _niveles_pt()


## Los niveles de validación que llevan copiadas las plantillas cambiadas (PtVagonetas: vagoneta_boton y vagoneta_aguja; PtFuego: contrafuego).
func _niveles_pt() -> void:
	for nivel in ["PtVagonetas", "PtFuego"]:
		Flags.nuevo()
		Estado.nuevo()
		await cargar("res://escenas/Prueba%s.tscn" % nivel, false)
		await avanzar(20)
		var avisos: Array = []
		var piezas: Array = []
		for pz in root.find_children("*", "Puzle3D", true, false):
			avisos.append_array((pz as Puzle3D).avisos)
		for n in root.find_children("cat*_lanzador", "", true, false):
			piezas.append(n)
		_ok("%s monta sus salas sin avisos" % nivel, avisos.is_empty(), str(avisos))
		if nivel == "PtVagonetas":
			_ok("PtVagonetas: dos palancas", piezas.size() == 2 and piezas.all(func(p) -> bool: return p is Pulsador3D and p.modo == "palanca"), str(piezas.size()))
		else:
			var puerta: Node = root.find_child("cat6_puerta", true, false)
			_ok("PtFuego: la puerta de contrafuego recuerda con su flag", puerta != null and String(puerta.get("flag_abierto")) == "ptfuego.cat6.hecho")


func _pila() -> void:
	var sala := Puzle3D.new()
	maqueta.add_child(sala)
	sala.iniciar(maqueta, "Pila", "; pieza pila pulsador %d %d modo=agua rearme=2" % [PILA.x, PILA.y])
	_ok("la pila se monta sin avisos", sala.avisos.is_empty(), str(sala.avisos))
	var pila := sala.nodo("pila") as Pulsador3D
	if pila == null:
		return
	await avanzar_s(1.0)
	_ok("en seco no se llena", not pila.activo and not pila.entra_agua)
	var sim: AguaSim3D = Terreno3D.agua_sim
	_ok("hay simulación de agua", sim != null)
	if sim == null:
		return
	# 1 · Una fuente del simulador en su casilla (un caño, el cauce de una tinaja, un manantial).
	sim.fuente_en(PILA, 0.4)
	await avanzar_s(0.6)
	_ok("una fuente en su casilla la llena", pila.activo and pila.fuente_agua == "fuente", pila.fuente_agua)
	await avanzar_s(3.0)
	_ok("mientras entra agua sigue llena (el rearme de 2 s no corre)", pila.activo)
	var soltada: Array = [false]
	pila.soltado.connect(func() -> void: soltada[0] = true)
	sim.apagar_fuente(PILA)
	await avanzar_s(1.0)
	_ok("al cortar el agua aún no se ha vaciado (1 s de 2)", pila.activo)
	await avanzar_s(2.0)
	_ok("pasado el rearme se vacía y suelta", not pila.activo and soltada[0])
	# 2 · El chorro de una tinaja que cae en su casilla (`Reactivo3D.vierte_en`). Una tinaja de mentira: solo el contrato.
	var gs := GDScript.new()
	gs.source_code = "extends Node3D\nvar donde: Vector3 = Vector3.INF\nfunc vierte_en() -> Vector3:\n\treturn donde\n"
	gs.reload()
	var tinaja := Node3D.new()
	tinaja.set_script(gs)
	tinaja.add_to_group(Reactivo3D.GRUPO_REACTIVO)
	maqueta.add_child(tinaja)
	tinaja.set("donde", Terreno3D.centro_de(PILA + Vector2i(2, 0), 0.0))
	await avanzar_s(0.6)
	_ok("una tinaja que vierte en OTRA casilla no la llena", not pila.activo)
	tinaja.set("donde", Terreno3D.centro_de(PILA, 0.0))
	await avanzar_s(0.6)
	_ok("una tinaja que vierte en su casilla la llena", pila.activo and pila.fuente_agua == "tinaja", pila.fuente_agua)
	tinaja.set("donde", Vector3.INF)
	await avanzar_s(2.8)
	_ok("al dejar de verter se vacía", not pila.activo)
	tinaja.queue_free()
	# 3 · La casilla inundada hasta la boca.
	sim.llenar_casilla(PILA, Terreno3D.y_pies(PILA) + Pulsador3D.PROFUNDIDAD_BOCA + 0.2)
	await avanzar_s(0.6)
	var hondo: float = sim.profundidad_casilla(PILA)
	_ok("la casilla inundada la llena (profundidad %.2f u)" % hondo, pila.activo and pila.fuente_agua == "inundada", pila.fuente_agua)
	sala.queue_free()
	await avanzar(2)


func _palanca() -> void:
	var sala := Puzle3D.new()
	maqueta.add_child(sala)
	sala.iniciar(maqueta, "Palanca", "; pieza palanca pulsador %d %d modo=palanca rearme=1" % [PILA.x, PILA.y])
	_ok("la palanca se monta sin avisos", sala.avisos.is_empty(), str(sala.avisos))
	var pa := sala.nodo("palanca") as Pulsador3D
	if pa == null:
		return
	_ok("modo palanca", pa.modo == "palanca")
	_ok("no es blanco de hechizos (sin capa)", pa.collision_layer == 0)
	_ok("un hechizo no la acciona", not pa.spell_reacts(RuneData.new()))
	pa.on_spell_hit(RuneData.new())
	_ok("tras el golpe sigue sin accionar", not pa.activo)
	pa.pulsar()
	_ok("accionada (lo que hace E) se activa", pa.activo)
	await avanzar_s(1.4)
	_ok("se rearma sola", not pa.activo)
	sala.queue_free()
	await avanzar(2)


func _puerta() -> void:
	var texto := """; pieza p puerta 12 31 abierto=prueba.fase0.puerta
; pieza b pulsador 10 31 modo=presencia
; puzle abre cuando=b.pulsado hace=p.abrir"""
	var sala := Puzle3D.new()
	maqueta.add_child(sala)
	sala.iniciar(maqueta, "PuertaRecuerda", texto)
	_ok("puerta sin llave con abierto= se monta sin avisos", sala.avisos.is_empty(), str(sala.avisos))
	var p: Node = sala.nodo("p")
	_ok("empieza cerrada y sin flag", not bool(p.get("abierta")) and not Flags.i().tiene("prueba.fase0.puerta"))
	(sala.nodo("b") as Pulsador3D).pulsar()
	await avanzar(2)
	_ok("la regla la abre y la puerta pone la flag", bool(p.get("abierta")) and Flags.i().tiene("prueba.fase0.puerta"))
	sala.queue_free()
	await avanzar(2)
	var otra := Puzle3D.new()
	maqueta.add_child(otra)
	otra.iniciar(maqueta, "PuertaRecuerda2", texto)
	await avanzar(2)
	_ok("con la flag puesta nace abierta (partida cargada)", bool(otra.nodo("p").get("abierta")))
	otra.queue_free()

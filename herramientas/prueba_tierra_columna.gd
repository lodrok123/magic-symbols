extends "res://herramientas/escenario_base.gd"
## 19/12/2026 · F3 DE LA TIERRA: LA COLUMNA QUE CAE DE PUENTE (tanda tierra_identidad, lámina 4, aceptada por Pablo). Columna agrietada con `sima=si` (MuroAgrietado3D.como_puente_sima),
## puesta a mano en la sala `tierra_regla_agua` del nivel PtTierra (sima y poza):
##   1 · una flecha de tierra la tumba hacia la sima y queda de puente PARA SIEMPRE (la casilla se pisa a la cota de su lomo); el modelo no se estira (escala uniforme).
##   2 · sobre el agua no hace puente: se hunde (y cuenta como tierra hundida).
##   3 · el pulso también la tumba.
##   4 · con la flag puesta (se vuelve al nivel) nace ya tendida.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_tierra_columna.gd

const RUTA: String = "res://escenas/PruebaPtTierra.tscn"
const NORTE := Vector3(0, 0, -1)

var _orillas: Array[Vector2i] = []
var _agua_orilla: Vector2i = Vector2i(-1, -1)


func _firme(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and not Terreno3D.es_vacio(c) and not Terreno3D.es_agua(c) and not Terreno3D.bloqueada(c)


func _buscar() -> void:
	for y in range(Terreno3D.mapa.size()):
		for x in range(Terreno3D.mapa[y].length()):
			var c := Vector2i(x, y)
			if not _firme(c):
				continue
			if Terreno3D.es_vacio(c + Vector2i(0, -1)) and Terreno3D.es_vacio(c + Vector2i(0, -2)) and Terreno3D.en_mapa(c + Vector2i(0, -1)):
				_orillas.append(c)
			if _agua_orilla.x < 0 and Terreno3D.es_agua(c + Vector2i(0, -1)) and Terreno3D.es_agua(c + Vector2i(0, -2)):
				_agua_orilla = c


func _columna(c: Vector2i, flag: String = "") -> MuroAgrietado3D:
	var co := MuroAgrietado3D.new()
	co.como_columna("n")
	co.como_puente_sima(flag)
	co.preparar(c, 1, maqueta)
	maqueta.add_child(co)
	return co


func _flecha_tierra(desde: Vector2i) -> bool:
	colocar_jugador(desde)
	await avanzar(3)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.place_sigil("flecha")
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = 100.0
	var salio: bool = lanzador.lanzar_pagina_ya(0, jugador.position, NORTE)
	await avanzar(3)
	return salio


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA)
	Repertoire.unlock_element("tierra")
	Repertoire.activate_all()
	if lanzador == null or jugador == null:
		_ok("escena preparada", false)
		return
	lanzador.lanzamiento_inteligente = false
	(jugador as Jugador3D).vida = 100000.0
	await avanzar_s(3.0)
	_buscar()
	_ok("0 hay sima (3 orillas) y poza", _orillas.size() >= 3 and _agua_orilla.x >= 0, "%s · agua %s" % [str(_orillas), str(_agua_orilla)])
	if _orillas.size() < 3 or _agua_orilla.x < 0:
		return

	# --- 1 · flecha de tierra: cae de puente sobre la sima ---
	var o: Vector2i = _orillas[0]
	var co: MuroAgrietado3D = _columna(o, "pttierra.prueba.columna_a")
	await avanzar(3)
	var esc_ok: bool = co._cuerpo != null and co._cuerpo.scale.is_equal_approx(Vector3.ONE * MuroAgrietado3D.ESCALA_SIMA)
	_ok("1.0 la columna de la sima va a escala uniforme (no se estira)", esc_ok, str(co._cuerpo.scale if co._cuerpo != null else "sin modelo"))
	var salio: bool = await _flecha_tierra(o + Vector2i(0, 1))
	await avanzar_s(2.0)
	var s1: Vector2i = o + Vector2i(0, -1)
	_ok("1.1 una flecha de tierra la tumba", salio and co.roto_ya, "roto %s" % str(co.roto_ya))
	_ok("1.2 queda de puente: la casilla de sima se pisa a la cota del lomo", Terreno3D.plataformas_tierra.has(s1) and absf(float(Terreno3D.plataformas_tierra.get(s1, -9.0)) - (Terreno3D.y_pies(o) + MuroAgrietado3D.LOMO_SIMA)) < 0.05 and co.cubiertas == [s1], str(Terreno3D.plataformas_tierra.get(s1, "nada")))
	_ok("1.3 su casilla queda libre y la columna sigue a la vista (no se deshace)", not Terreno3D.bloqueada(o) and co._cuerpo.visible)
	await avanzar_s(10.0)
	_ok("1.4 es para siempre", Terreno3D.plataformas_tierra.has(s1) and Flags.i().tiene("pttierra.prueba.columna_a"))

	# --- 2 · sobre el agua se hunde ---
	var h0: int = TierraHundida.hundidas
	var cw: MuroAgrietado3D = _columna(_agua_orilla)
	await avanzar(3)
	cw.romper()
	await avanzar_s(2.5)
	_ok("2.1 sobre el agua no hace puente: se hunde y desaparece", cw.hundida and not Terreno3D.plataformas_tierra.has(_agua_orilla + Vector2i(0, -1)) and not cw._cuerpo.visible and TierraHundida.hundidas == h0 + 1, "hundida %s · +%d" % [str(cw.hundida), TierraHundida.hundidas - h0])

	# --- 3 · el pulso también la tumba ---
	var o2: Vector2i = _orillas[2]
	var cp: MuroAgrietado3D = _columna(o2)
	await avanzar(3)
	var pulso := Pulso3D.new()
	var cayo: bool = cp.on_pulso(pulso)
	pulso.free()
	await avanzar_s(2.0)
	_ok("3.1 el pulso (raído) la tumba y hace puente", cayo and Terreno3D.plataformas_tierra.has(o2 + Vector2i(0, -1)))

	# --- 4 · con la flag puesta, nace tendida ---
	var o1: Vector2i = _orillas[1]
	Flags.i().poner("pttierra.prueba.columna_b")
	var cf: MuroAgrietado3D = _columna(o1, "pttierra.prueba.columna_b")
	await avanzar(5)
	_ok("4.1 al volver al nivel nace ya tendida y la sima se pisa", cf.roto_ya and Terreno3D.plataformas_tierra.has(o1 + Vector2i(0, -1)) and not Terreno3D.bloqueada(o1))

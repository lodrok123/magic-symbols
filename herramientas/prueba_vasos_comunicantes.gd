extends "res://herramientas/escenario_base.gd"
## SALA DE VASOS COMUNICANTES (3/12/2026; Pablo: «deja una pequeña sala con vasos comunicantes como puzzle»). escenas/PruebaPtVasosComunicantes.tscn,
## mapa mundo/datos_nivel/mapas/PtVasosComunicantes.txt. Sin ventana hace las comprobaciones y no saca fotos.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_vasos_comunicantes.gd
## Para las fotos, con ventana:
##   godot --path . --script res://herramientas/prueba_vasos_comunicantes.gd -- <carpeta>
## Juega la sala como la jugaría alguien y mide el agua en cada paso:
##   1. nace bien: reserva a 0,85 u, vaso y foso vacíos, reja cerrada, agua con el acabado C;
##   2. pisar la placa del vaso → la reserva y el vaso quedan a la MISMA altura (4 × 0,85 / 7 = 0,49 u: la casilla de la compuerta también se llena), quietos,
##      y la reja (marca 0,40 u) se abre;
##   3. pisar la placa del foso → los tres a la misma altura (4 × 0,85 / 12 = 0,28 u) y la reja se cierra;
##   4. cerrar el foso y echar la fuente (8 u³) → reserva y vaso suben juntos, vuelven a pasar la marca y la reja se abre;
##   en todo momento el balance cuadra (lo que hay = lo de antes + la fuente − lo que se bebe el suelo al mojar un fondo seco, < 2 %) y no sale agua de los vasos.
const RUTA: String = "res://escenas/PruebaPtVasosComunicantes.tscn"
const RESERVA: Array = [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)]
const VASO: Array = [Vector2i(6, 4), Vector2i(7, 4)]
const FOSO: Array = [Vector2i(9, 3), Vector2i(10, 3), Vector2i(9, 4), Vector2i(10, 4)]
const FUERA: Array = [Vector2i(5, 3), Vector2i(8, 3), Vector2i(5, 5), Vector2i(8, 5), Vector2i(2, 4), Vector2i(11, 4), Vector2i(4, 2), Vector2i(9, 2)]
const APARTE: Vector2i = Vector2i(7, 6)          # entre las dos placas, sin pisarlas, y con los vasos en el encuadre
const LLENA: float = 0.85
const NIVEL_2: float = 4.0 * LLENA / 7.0
const NIVEL_3: float = 4.0 * LLENA / 12.0

var _dir: String = ""
var _pz: Puzle3D


func _foto(nombre: String) -> void:
	if DisplayServer.get_name() == "headless":
		return                  # sin ventana no hay imagen que guardar
	await avanzar(4)
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))


func _prof(celdas: Array) -> Array:
	var r: Array = []
	for c in celdas:
		r.append(snappedf(Terreno3D.agua_sim.profundidad_casilla(c), 0.01))
	return r


func _media(a: Array) -> float:
	var s: float = 0.0
	for x in a:
		s += float(x)
	return s / maxf(1.0, float(a.size()))


## Altura de la superficie (u) media de unas casillas.
func _sup(celdas: Array) -> float:
	var s: float = 0.0
	for c in celdas:
		s += Terreno3D.agua_sim.superficie_en(Terreno3D.centro_de(c))
	return s / float(celdas.size())


func _pisar(c: Vector2i) -> void:
	colocar_jugador(c)
	await avanzar_s(0.6)
	colocar_jugador(APARTE)
	await avanzar_s(0.4)


## Espera hasta que el agua deje de moverse (la superficie de CADA vaso cambia < 2 mm en 1 s; la suma no vale: el agua que pasa de uno a otro
## apenas la cambia) o `tope` s. Devuelve los segundos.
func _asentar(tope: float) -> float:
	var t: float = 0.0
	var antes: Array = [_sup(RESERVA), _sup(VASO), _sup(FOSO)]
	var quietos: int = 0
	while t < tope:
		await avanzar_s(1.0)
		t += 1.0
		var ahora: Array = [_sup(RESERVA), _sup(VASO), _sup(FOSO)]
		var mueve: float = 0.0
		for i in 3:
			mueve = maxf(mueve, absf(float(ahora[i]) - float(antes[i])))
		quietos = quietos + 1 if mueve < 0.002 else 0
		if quietos >= 3:            # tres segundos seguidos quieta: con uno solo cortaba a mitad del último trasvase, que es lento
			return t
		antes = ahora
	return t


## El balance de la simulación cuadra (descuadre < 0,01 u³: no se crea ni se pierde agua sin contar) y lo que se ha bebido el suelo es < 2 % de `total`
## (el frente de agua que moja un fondo seco deja láminas que el suelo absorbe: así está hecho el suelo).
func _cuadra(total: float) -> bool:
	var b: Dictionary = Terreno3D.agua_sim.balance()
	return absf(float(b.get("descuadre", 0.0))) < 0.01 and float(b.get("bal_absorbido", 0.0)) < total * 0.02


func _balance() -> String:
	var b: Dictionary = Terreno3D.agua_sim.balance()
	var r: String = ""
	for k in b:
		if String(k).begins_with("bal_") and absf(float(b[k])) > 0.001:
			r += " %s %.3f" % [k, float(b[k])]
	return r + " · descuadre %.4f" % float(b.get("descuadre", 0.0))


func _abierta(id: String) -> bool:
	return bool(_pz.nodo(id).get("abierta"))


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ProjectSettings.globalize_path("user://prueba_vasos_comunicantes")
	DirAccess.make_dir_recursive_absolute(_dir)
	if DisplayServer.get_name() != "headless":
		root.get_window().size = Vector2i(1600, 1000)
	await cargar(RUTA, false)
	await avanzar_s(2.0)
	_pz = maqueta.get_node("Puzles") as Puzle3D
	_ok("1 el mapa carga sin avisos", _pz != null and _pz.avisos.is_empty(), str(_pz.avisos.slice(0, 4)) if _pz != null else "")
	var r: AguaRender3D = maqueta.get("_agua_render") as AguaRender3D
	_ok("1 el agua lleva el acabado C", r != null and r.acabado_c)
	var sim: AguaSim3D = Terreno3D.agua_sim
	sim.reiniciar_balance()
	var v0: float = sim.volumen_total()
	_ok("1 reserva a 0,85 u, vaso y foso vacíos", absf(_media(_prof(RESERVA)) - LLENA) < 0.03 and _media(_prof(VASO)) < 0.01 and _media(_prof(FOSO)) < 0.01,
			"reserva %s · vaso %s · foso %s" % [_prof(RESERVA), _prof(VASO), _prof(FOSO)])
	_ok("1 la reja está cerrada y las compuertas también", not _abierta("reja") and not _abierta("paso_vaso") and not _abierta("paso_foso"))
	colocar_jugador(APARTE)
	await avanzar_s(0.5)
	await _foto("vasos_1_inicio")
	# 2. reserva + vaso
	await _pisar(Vector2i(5, 6))
	_ok("2 la placa abre la compuerta del vaso", _abierta("paso_vaso"))
	var t2: float = await _asentar(40.0)
	var r2: Array = _prof(RESERVA)
	var c2: Array = _prof(VASO)
	var dif2: float = absf(_sup(RESERVA) - _sup(VASO))
	_ok("2 reserva y vaso a la misma altura (%.2f u ± 0,03; superficies a menos de 2 cm)" % NIVEL_2, absf(_media(r2) - NIVEL_2) < 0.03 and absf(_media(c2) - NIVEL_2) < 0.03 and dif2 < 0.02,
			"reserva %s · vaso %s · diferencia %.3f u · asentada en %.0f s" % [r2, c2, dif2, t2])
	_ok("2 el foso sigue vacío", _media(_prof(FOSO)) < 0.01, str(_prof(FOSO)))
	await avanzar_s(1.0)
	_ok("2 la marca abre la reja", _abierta("reja"))
	_ok("2 el agua cuadra: nada sin contar y el suelo se bebe < 2 %", _cuadra(v0), "%.2f → %.2f u³ ·%s" % [v0, sim.volumen_total(), _balance()])
	await _foto("vasos_2_reserva_y_vaso")
	# 3. + foso
	await _pisar(Vector2i(8, 6))
	_ok("3 la placa abre la compuerta del foso", _abierta("paso_foso"))
	var t3: float = await _asentar(60.0)
	var todos: Array = _prof(RESERVA) + _prof(VASO) + _prof(FOSO)
	var dif3: float = maxf(absf(_sup(RESERVA) - _sup(FOSO)), absf(_sup(VASO) - _sup(FOSO)))
	_ok("3 los tres a la misma altura (%.2f u ± 0,03; superficies a menos de 2 cm)" % NIVEL_3, absf(_media(todos) - NIVEL_3) < 0.03 and dif3 < 0.02,
			"%s · diferencia %.3f u · asentada en %.0f s" % [todos, dif3, t3])
	await avanzar_s(1.0)
	_ok("3 la reja se cierra (el vaso ya no llega a la marca)", not _abierta("reja"))
	_ok("3 el agua cuadra: nada sin contar y el suelo se bebe < 2 %", _cuadra(v0), "%.2f → %.2f u³ ·%s" % [v0, sim.volumen_total(), _balance()])
	await _foto("vasos_3_los_tres")
	# 4. cerrar el foso y echar la fuente
	await _pisar(Vector2i(8, 6))
	_ok("4 la placa cierra la compuerta del foso", not _abierta("paso_foso"))
	var v4: float = sim.volumen_total()
	(_pz.nodo("boton_fuente") as Pulsador3D).pulsado.emit("magia")
	var t4: float = await _asentar(40.0)
	var r4: Array = _prof(RESERVA)
	var c4: Array = _prof(VASO)
	# reserva + compuerta + vaso (7 casillas) a NIVEL_3 más 8 u³ de la fuente
	var esperado: float = NIVEL_3 + 8.0 / (Terreno3D.casilla * Terreno3D.casilla) / 7.0
	_ok("4 la fuente sube reserva y vaso juntos (%.2f u ± 0,04; superficies a menos de 2 cm)" % esperado, absf(_media(r4) - esperado) < 0.04 and absf(_media(c4) - esperado) < 0.04 and absf(_sup(RESERVA) - _sup(VASO)) < 0.02,
			"reserva %s · vaso %s · foso %s · asentada en %.0f s" % [r4, c4, _prof(FOSO), t4])
	await avanzar_s(1.0)
	_ok("4 la reja se vuelve a abrir", _abierta("reja"))
	_ok("4 entran los 8 u³ de la fuente y el agua cuadra", absf(float(sim.balance().get("bal_fuentes", 0.0)) - 8.0) < 0.15 and _cuadra(v0 + 8.0), "%.2f → %.2f u³ ·%s" % [v4, sim.volumen_total(), _balance()])
	_ok("en ningún momento sale agua de los vasos", _media(_prof(FUERA)) < 0.005 and float(_prof(FUERA).max()) < 0.02, str(_prof(FUERA)))
	await _foto("vasos_4_fuente")

extends SceneTree
## R9 (15/12/2026, docs/PLAN_REACTIVIDAD_2026-12-14.md): mecanismos y retorno. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_r9_carga_retorno.gd
## Condición del plan: «llegar con repertorio mínimo y resolver de dos maneras con repertorio ampliado. Carga parcial, vuelta y restauración mantienen acceso y
## premio único». Se prueba sobre el cubo de PesoColgante3D (`tipo=cubo`), que ya sumaba agua y peso, con lo nuevo: `dosis=`, `vaciar` y `flag=`.

const AGUA := preload("res://nucleo/water_rune.tres")
const F: String = "r9.sala.cubo"

var _fallos: int = 0
var _mundo: Node3D = null
var _x: int = 2


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _cubo(celda: Vector2i, extra: Dictionary = {}) -> PesoColgante3D:
	var p: Dictionary = {"tipo": "cubo", "pide": 2.0, "agua": 3.0, "lado": "n"}
	p.merge(extra, true)
	var c := PesoColgante3D.new()
	c.name = "cubo_%d_%d" % [celda.x, celda.y]
	c.preparar(celda, p)
	_mundo.add_child(c)
	return c


func _celda() -> Vector2i:
	_x += 4
	return Vector2i(_x, 6)


## Pesos sueltos de 1 en la casilla (el grupo `peso` que lee la pieza; sin `peso_valor` cada uno pesa 1).
func _pesos(celda: Vector2i, n: int) -> Array:
	var res: Array = []
	for i in range(n):
		var r := Node3D.new()
		r.add_to_group("peso")
		_mundo.add_child(r)
		r.global_position = Terreno3D.centro_de(celda, 0.5)
		res.append(r)
	return res


func _s(seg: float) -> void:
	for i in range(int(seg * 30.0)):
		await process_frame


func _initialize() -> void:
	await process_frame
	var filas: PackedStringArray = []
	for y in range(60):
		filas.append("............................................................")
	Terreno3D.mapa = filas
	Terreno3D.datos_propios = true
	Terreno3D.fuente = Terreno3D.FuenteCasillas.new()
	Flags.nuevo()
	_mundo = Node3D.new()
	root.add_child(_mundo)

	# 0) Control: sin `dosis` ni `flag`, el agua no llena el cubo y no se escribe ninguna bandera (lo de siempre).
	var viejo := _cubo(_celda())
	await _s(0.3)
	viejo.on_spell_hit(AGUA)
	await _s(1.5)
	_ok("0 sin dosis el agua no llena el cubo (contrato anterior)", viejo.nivel_agua == 0.0 and not viejo.tirando and not viejo.spell_reacts(AGUA))
	viejo.llenar()
	await _s(5.0)
	_ok("0 `llenar` sigue abriendo como siempre, sin bandera ni `primera_vez`", viejo.tirando and viejo.primeras == 0 and Flags.i().nombres("r9").is_empty(), "bajada %.2f" % viejo.bajada)
	viejo.queue_free()

	# 1) Repertorio mínimo: solo PESO (dos rocas de 1).
	var c1 := _cubo(_celda(), {"dosis": 3, "flag": "r9.sala.uno"})
	await _s(0.3)
	_ok("1 vacío y sin peso no tira", not c1.tirando and c1.carga < 0.01)
	_pesos(c1.celda, 3)                  # el cubo aguanta pide menos un margen pequeño (está pensado para agua): con peso suelto hace falta pasarse
	await _s(4.0)
	_ok("1 con peso 3 (pide 2) tira, sin agua", c1.tirando and c1.nivel_agua == 0.0, "carga %.2f · bajada %.2f" % [c1.carga, c1.bajada])
	_ok("1 y avisa `primera_vez` una vez", c1.primeras == 1 and c1.hecho and String(Flags.i().valor("r9.sala.uno", "")) == "hecho")

	# 2) Repertorio ampliado, manera A: solo AGUA, por dosis.
	var c2 := _cubo(_celda(), {"dosis": 3, "flag": "r9.sala.dos"})
	await _s(0.3)
	c2.on_spell_hit(AGUA)
	await _s(3.0)
	_ok("2 una dosis (1/3 de cubo, peso 1) no basta", not c2.tirando and is_equal_approx(c2.nivel_agua, 1.0 / 3.0) and String(Flags.i().valor("r9.sala.dos", "")).begins_with("agua:"), "nivel %.2f · %s" % [c2.nivel_agua, Flags.i().valor("r9.sala.dos", "")])
	c2.on_spell_hit(AGUA)
	c2.on_spell_hit(AGUA)
	await _s(4.0)
	_ok("2 con las tres dosis tira", c2.tirando and c2.nivel_agua > 0.99 and c2.primeras == 1, "nivel %.2f" % c2.nivel_agua)
	var sobra: float = c2.verter()
	_ok("2 una dosis de más no cabe (y no se pierde: devuelve 0 aceptado)", sobra == 0.0 and not c2.spell_reacts(AGUA))

	# 3) Manera B: MEZCLA: una dosis de agua (peso 1) y dos rocas de 1.
	var c3 := _cubo(_celda(), {"dosis": 3, "flag": "r9.sala.tres"})
	await _s(0.3)
	c3.on_spell_hit(AGUA)
	await _s(2.0)
	var antes_mezcla: bool = c3.tirando
	_pesos(c3.celda, 2)
	await _s(4.0)
	_ok("3 agua parcial + dos rocas tira (dos maneras de llegar a la misma carga)", not antes_mezcla and c3.tirando, "carga %.2f" % c3.carga)

	# 4) Balance de volumen: lo vertido menos lo devuelto es lo que hay.
	var c4 := _cubo(_celda(), {"dosis": 4})
	await _s(0.3)
	var a1: float = c4.verter()
	var a2: float = c4.verter(0.5)
	var a3: float = c4.verter(0.9)                  # solo cabe 0,25
	_ok("4 verter devuelve lo que cabe", is_equal_approx(a1, 0.25) and is_equal_approx(a2, 0.5) and is_equal_approx(a3, 0.25), "%.2f %.2f %.2f" % [a1, a2, a3])
	var devuelto: float = c4.vaciar()
	_ok("4 vaciar devuelve toda el agua (salida de recuperación)", is_equal_approx(devuelto, 1.0) and c4.nivel_agua == 0.0)
	_ok("4 balance: recibida − devuelta − goteada = nivel", is_equal_approx(c4.agua_recibida - c4.agua_devuelta - c4.agua_goteada, c4.nivel_agua), "%.3f − %.3f − %.3f = %.3f" % [c4.agua_recibida, c4.agua_devuelta, c4.agua_goteada, c4.nivel_agua])

	# 5) Carga parcial, vuelta y restauración.
	var celda5: Vector2i = _celda()
	var c5 := _cubo(celda5, {"dosis": 3, "flag": F})
	await _s(0.3)
	c5.on_spell_hit(AGUA)
	await _s(1.0)
	var guardado: Dictionary = Flags.i().a_dic()
	c5.free()
	Flags.nuevo()
	Flags.i().desde_dic(guardado)
	c5 = _cubo(celda5, {"dosis": 3, "flag": F})
	await _s(2.0)
	_ok("5 al volver, el cubo conserva su carga parcial y sigue sin tirar", absf(c5.nivel_agua - 1.0 / 3.0) < 0.01 and not c5.tirando and not c5.hecho and c5.primeras == 0, "nivel %.2f" % c5.nivel_agua)
	c5.on_spell_hit(AGUA)
	c5.on_spell_hit(AGUA)
	await _s(4.0)
	_ok("5 completado tras la vuelta: tira y es la primera vez", c5.tirando and c5.primeras == 1 and String(Flags.i().valor(F, "")) == "hecho")
	c5.vaciar()
	await _s(3.0)
	_ok("5 hecho y vaciado: sigue tirando (calzado; el acceso no se pierde)", c5.tirando and c5.nivel_agua == 0.0, "bajada %.2f" % c5.bajada)
	guardado = Flags.i().a_dic()
	c5.free()
	Flags.nuevo()
	Flags.i().desde_dic(guardado)
	c5 = _cubo(celda5, {"dosis": 3, "flag": F})
	await _s(4.0)
	_ok("5 restaurado ya hecho: sin agua ni peso, la reja sigue arriba", c5.hecho and c5.tirando and c5.nivel_agua == 0.0 and c5.reja_sube > PesoColgante3D.SUBE_REJA * 0.95, "reja %.2f" % c5.reja_sube)
	_ok("5 y `primera_vez` NO se repite (premio único)", c5.primeras == 0)

	Flags.nuevo()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

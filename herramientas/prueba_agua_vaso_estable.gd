extends SceneTree
## Pruebas del VASO ESTABLE de AguaSim3D (2/12), sin ventana. Patrón de prueba_agua_sim.gd.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_agua_vaso_estable.gd
## Vaso rectangular cerrado de 1 casilla de fondo y W casillas de ancho, manantial de caudal fijo en un extremo y un «sensor» (profundidad de la casilla del extremo opuesto ≥ OBJETIVO).
## Se imprime la tabla de tiempos (teórico = volumen necesario / caudal; sin y con `vaso_estable`) y se comprueban los apartados (a)-(g) del encargo. Una prueba que falla NO se afloja: se informa.

const S: float = 2.3
const Q: float = 2.0                  ## u³/s del manantial
const OBJETIVO: float = 0.5           ## u de profundidad que debe tener el sensor
const MARGEN: float = 0.15            ## ±15 % del tiempo teórico
var _fallos: int = 0


func _init() -> void:
	_tabla()
	_sin_registrar_es_igual()
	_escalon()
	_rebose()
	_hielo_parcial()
	_compuerta_a_ras()
	_compuerta_vertedero()
	_coste()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _correr(a: AguaSim3D, segundos: float) -> void:
	for _i in range(int(segundos * 30.0)):
		a.paso(1.0 / 30.0)


func _centro(c: Vector2i) -> Vector3:
	return Vector3((float(c.x) + 0.5) * S, 0.0, (float(c.y) + 0.5) * S)


## Fila de `n` casillas abiertas (fila 1 de un mapa (n+2+extra)×3); lo demás es pared (cerrado). `suelo(x)` da la Y del suelo de la columna x (las `extra` de la derecha también son abiertas).
func _vaso(n: int, suelo: Callable = Callable(), extra: int = 0) -> AguaSim3D:
	var a := AguaSim3D.new()
	var f: Callable = func(c: Vector2i) -> float: return float(suelo.call(c.x)) if suelo.is_valid() else 0.0
	a.configurar(n + 2 + extra, 3, 3, S, f, func(c: Vector2i) -> bool: return not (c.y == 1 and c.x >= 1 and c.x <= n + extra))
	return a


func _balance_ok(nombre: String, a: AguaSim3D) -> Dictionary:
	var b: Dictionary = a.balance()
	var movido: float = float(b["entradas"]) + float(b["salidas"]) + float(b["referencia"])
	var tol: float = maxf(1.0e-3, 1.0e-4 * movido)
	_ok("%s: descuadre del balance ≈ 0" % nombre, absf(float(b["descuadre"])) <= tol and absf(float(b["bal_estable"])) <= tol,
		"descuadre %+.3f micro-u³ (tol %.0f), bal_estable %+.3f micro-u³, presente %.3f" % [float(b["descuadre"]) * 1.0e6, tol * 1.0e6, float(b["bal_estable"]) * 1.0e6, b["presente"]])
	return b


## Llena un vaso de ancho `w_c` con el manantial en la casilla 1 hasta que el sensor (casilla w_c) llega a OBJETIVO. Devuelve {t (−1 si no llega en `max_s`), bal}.
func _llenar(w_c: int, estable: bool, max_s: float = 600.0) -> Dictionary:
	var a: AguaSim3D = _vaso(w_c)
	if estable:
		a.vaso_estable(Vector2i(1, 1), true)
	a.fuente_en(Vector2i(1, 1), Q)
	var t: float = -1.0
	for paso in range(int(max_s * 30.0)):
		a.paso(1.0 / 30.0)
		if a.profundidad_casilla(Vector2i(w_c, 1)) >= OBJETIVO:
			t = float(paso + 1) / 30.0
			break
	return {"t": t, "bal": a.balance(), "a": a}


func _tabla() -> void:
	print("W (casillas) | teórico (s) | sin estable (s) | con estable (s) | error con estable")
	for w_c in [4, 8, 16]:
		var teorico: float = OBJETIVO * float(w_c) * S * S / Q
		var sin: Dictionary = _llenar(w_c, false)
		var con: Dictionary = _llenar(w_c, true)
		var err: float = (float(con["t"]) - teorico) / teorico
		print("%2d | %6.2f | %7.2f | %7.2f | %+5.1f %%" % [w_c, teorico, sin["t"], con["t"], err * 100.0])
		_ok("a) W=%d con estable: el sensor llega en ±15 %% del teórico" % w_c, float(con["t"]) > 0.0 and absf(err) <= MARGEN,
			"teórico %.2f s, con estable %.2f s (%+.1f %%), sin estable %.2f s" % [teorico, con["t"], err * 100.0, sin["t"]])
		_balance_ok("c) W=%d con estable" % w_c, con["a"])
		_balance_ok("c) W=%d sin estable" % w_c, sin["a"])
		_ok("c) W=%d el contador bal_estable solo existe con vaso estable (sin él es exactamente 0)" % w_c, (sin["a"] as AguaSim3D).bal_estable == 0.0)


## b) Registrar y QUITAR el vaso estable antes de empezar deja la simulación idéntica (prof, caudal) a no haberlo registrado nunca; y sin registrar nada `bal_estable` es 0.
func _sin_registrar_es_igual() -> void:
	var a: AguaSim3D = _vaso(6)
	var b: AguaSim3D = _vaso(6)
	b.vaso_estable(Vector2i(1, 1), true)
	b.vaso_estable(Vector2i(1, 1), false)
	for s in [a, b]:
		(s as AguaSim3D).fuente_en(Vector2i(1, 1), Q)
	_correr(a, 15.0)
	_correr(b, 15.0)
	_ok("b) vaso_estable registrado y quitado = nunca registrado (prof y caudal idénticos)", a.prof == b.prof and a.caudal == b.caudal and b._vasos.is_empty())
	_ok("b) y la máscara de absorción está limpia", _cuenta_unos(b._vaso_masc) == 0)


func _cuenta_unos(m: PackedByteArray) -> int:
	var n: int = 0
	for v in m:
		n += v
	return n


## d) Escalón: columnas 1-3 a 0, columnas 4-6 a 0,6. El manantial está en la parte ALTA (casilla 6): con estable el agua llena primero la parte honda.
func _escalon() -> void:
	var suelo: Callable = func(x: int) -> float: return 0.0 if x <= 3 else 0.6
	var res: Dictionary = {}
	for estable in [false, true]:
		var a: AguaSim3D = _vaso(6, suelo)
		if estable:
			a.vaso_estable(Vector2i(2, 1), true)
		a.fuente_en(Vector2i(6, 1), Q)
		_correr(a, 3.0)                                 # V = 6 u³ < capacidad de la parte honda a 0,6 (3·S²·0,6 = 9,5 u³)
		var honda: float = (a.profundidad_casilla(Vector2i(1, 1)) + a.profundidad_casilla(Vector2i(2, 1)) + a.profundidad_casilla(Vector2i(3, 1))) / 3.0
		var alta: float = (a.profundidad_casilla(Vector2i(4, 1)) + a.profundidad_casilla(Vector2i(5, 1)) + a.profundidad_casilla(Vector2i(6, 1))) / 3.0
		res[estable] = {"honda": honda, "alta": alta, "a": a}
	var e: Dictionary = res[true]
	var c: Dictionary = res[false]
	var v3: float = Q * 3.0
	# La mezcla es un retardo de primer orden (tau): con caudal constante Q hay siempre Q·tau u³ «en tránsito» en el trocito del manantial (en la parte alta), el resto ya está nivelado en la honda.
	var en_transito: float = Q * AguaSim3D.VASO_TAU
	var nivel_esp: float = (v3 - en_transito) / (3.0 * S * S)   # lo que sube el agua que ya se ha repartido, que solo ocupa la parte honda
	_ok("d) con estable la parte honda se llena primero (nivel ≈ (V − Q·tau) / área honda) y en la alta solo queda lo que está en tránsito (Q·tau)", absf(float(e["honda"]) - nivel_esp) < 0.015 and absf(float(e["alta"]) - en_transito / (3.0 * S * S)) < 0.015,
		"honda %.3f (esperado %.3f), alta %.4f (en tránsito %.4f)" % [e["honda"], nivel_esp, e["alta"], en_transito / (3.0 * S * S)])
	print("      (control sin estable a los 3 s: honda %.3f, alta %.3f)" % [c["honda"], c["alta"]])
	_ok("d) el control sin estable NO lo hace (el agua se queda junto al manantial, en la parte alta)", float(c["alta"]) > 0.05, "alta %.3f" % c["alta"])
	var a: AguaSim3D = e["a"]
	_correr(a, 4.0)                                          # V = 14 u³: ya cabe más que la parte honda (9,5): el plano sube por encima del escalón
	var l_esp: float = 0.6 + (Q * 7.0 - 3.0 * S * S * 0.6) / (6.0 * S * S)
	var honda2: float = a.profundidad_casilla(Vector2i(2, 1))
	var alta2: float = a.profundidad_casilla(Vector2i(5, 1))
	_ok("d) pasado el escalón el plano es único: honda = L, alta = L − 0,6", absf(honda2 - l_esp) < 0.05 and absf(alta2 - (l_esp - 0.6)) < 0.05,
		"L esperado %.3f; honda %.3f, alta %.3f; nivel_vaso %.3f" % [l_esp, honda2, alta2, a.nivel_vaso(Vector2i(2, 1))])
	_ok("d) nivel_vaso ≈ L", absf(a.nivel_vaso(Vector2i(2, 1)) - l_esp) < 0.05)
	_balance_ok("d) escalón", a)


## e) REBOSE: columnas 1-3 a 0 (vaso), la 4 a 0,5 (labio) y 5-6 a 0 (balsa de fuera, cerrada). El manantial echa más de lo que cabe: el exceso sale por el labio y no se pierde.
func _rebose() -> void:
	var suelo: Callable = func(x: int) -> float: return 0.5 if x == 4 else 0.0
	var a: AguaSim3D = _vaso(3, suelo, 3)
	a.vaso_estable(Vector2i(1, 1), true)
	var cap: float = 3.0 * S * S * 0.5
	a.fuente_en(Vector2i(1, 1), Q)
	_correr(a, 12.0)                                         # 24 u³ echados frente a una capacidad de 7,9
	var dentro: float = 0.0
	var fuera: float = 0.0
	for cx in range(1, 4):
		dentro += a.profundidad_casilla(Vector2i(cx, 1)) * S * S
	for cx in range(5, 7):
		fuera += a.profundidad_casilla(Vector2i(cx, 1)) * S * S
	var b: Dictionary = _balance_ok("e) rebose", a)
	_ok("e) el vaso queda a su rebose (0,5 u)", absf(a.nivel_vaso(Vector2i(1, 1)) - 0.5) < 0.03, "nivel_vaso %.4f, fracción %.3f, dentro %.2f u³ de %.2f" % [a.nivel_vaso(Vector2i(1, 1)), a.fraccion_vaso(Vector2i(1, 1)), dentro, cap])
	_ok("e) el exceso salió por el labio a la balsa de fuera y no se perdió", fuera > 5.0 and absf(float(b["presente"]) + float(b["bal_absorbido"]) - float(b["bal_restos"]) - float(b["bal_fuentes"])) < 2.0e-3,
		"fuera %.2f u³, presente %.2f de %.2f echados (el resto lo bebió el suelo en la balsa: absorbido %.3f)" % [fuera, b["presente"], b["bal_fuentes"], b["bal_absorbido"]])


## f) Helar parte del vaso: el agua helada no se mueve ni se toca; el resto sigue nivelándose; el balance cuadra; al soltar el hielo vuelve a participar.
func _hielo_parcial() -> void:
	var a: AguaSim3D = _vaso(8)
	a.vaso_estable(Vector2i(1, 1), true)
	for cx in range(1, 9):
		a.llenar_casilla(Vector2i(cx, 1), 0.4)
	a.reiniciar_balance()
	a.helar_casilla(Vector2i(4, 1), true)
	var antes := PackedFloat32Array()
	for i in a._trozos(Vector2i(4, 1)):
		antes.append(a.prof[i])
	a.fuente_en(Vector2i(1, 1), Q)
	_correr(a, 6.0)                                          # el hielo de un hechizo dura DURA_HIELO s: aún está
	a.fuente_en(Vector2i(1, 1), 0.0)                         # se corta el manantial y se deja un rato (> 5·tau) para que lo «en tránsito» se nivele
	_correr(a, 3.0)
	var quieto: bool = true
	var k: int = 0
	for i in a._trozos(Vector2i(4, 1)):
		quieto = quieto and a.prof[i] == antes[k] and a.helado[i] == 1
		k += 1
	_ok("f) el agua helada no se mueve (ni un bit)", quieto)
	var d2: float = a.profundidad_casilla(Vector2i(2, 1))
	var d7: float = a.profundidad_casilla(Vector2i(7, 1))
	_ok("f) el resto del vaso sigue a un mismo nivel y subió con el manantial", absf(d2 - d7) < 0.01 and d2 > 0.5, "casilla 2: %.3f, casilla 7: %.3f" % [d2, d7])
	_balance_ok("f) con hielo", a)
	a.derretir(_centro(Vector2i(4, 1)), 2.0)
	_correr(a, 8.0)
	var d4: float = a.profundidad_casilla(Vector2i(4, 1))
	_ok("f) al soltar el hielo la casilla vuelve a nivelarse con las demás", absf(d4 - a.profundidad_casilla(Vector2i(2, 1))) < 0.03, "casilla 4: %.3f, casilla 2: %.3f" % [d4, a.profundidad_casilla(Vector2i(2, 1))])
	_balance_ok("f) tras soltar", a)


## g1) Compuerta A RAS con `limitar_paso`: un vaso cerrado (compuerta = casilla cerrada) con el nivel a 0,6 u; se abre la compuerta (casilla 5, límite 0,8 u³/s) hacia una balsa más baja (cerrada). Al abrirse a ras de suelo
## el recipiente deja de ser un vaso (su borde está a la altura del fondo, desagüe a ras): el vaso estable se desactiva solo y manda la física con su tope. Se vacía y el volumen se conserva.
func _compuerta_a_ras() -> void:
	var suelo: Callable = func(x: int) -> float: return 0.0 if x <= 5 else -1.0
	var a: AguaSim3D = _vaso(4, suelo, 3)                    # columnas 1-4 vaso, 5 = compuerta, 6-8 balsa baja
	a.solidificar_casilla(Vector2i(5, 1), true)
	a.vaso_estable(Vector2i(1, 1), true)
	for cx in range(1, 5):
		a.llenar_casilla(Vector2i(cx, 1), 0.6)
	a.reiniciar_balance()
	var v0: float = a.volumen_total()
	_correr(a, 3.0)
	_ok("g) cerrada, el vaso retiene su agua", absf(a.volumen_total() - v0) < 1.0e-3 and a.profundidad_casilla(Vector2i(6, 1)) == 0.0)
	a.limitar_paso(Vector2i(5, 1), 0.8)
	a.solidificar_casilla(Vector2i(5, 1), false)
	var t_vacio: float = -1.0
	for paso in range(90 * 30):
		a.paso(1.0 / 30.0)
		var dentro: float = 0.0
		for cx in range(1, 5):
			dentro = maxf(dentro, a.profundidad_casilla(Vector2i(cx, 1)))
		if t_vacio < 0.0 and dentro < 0.05:
			t_vacio = float(paso + 1) / 30.0
	_ok("g) con la compuerta abierta el vaso se vacía en la balsa de abajo", t_vacio > 0.0, "vacío (<0,05 u) a los %.1f s; cota V/q = %.1f s" % [t_vacio, v0 / 0.8])
	_ok("g) el vaso estable se desactivó solo (desagüe a ras: sin capacidad)", _cuenta_unos(a._vaso_masc) == 0, "casillas en máscara: %d" % _cuenta_unos(a._vaso_masc))
	var b: Dictionary = _balance_ok("g) compuerta a ras", a)
	_ok("g) el volumen total se conserva (salvo lo que bebe el suelo de las láminas finas)", absf(float(b["presente"]) + float(b["bal_absorbido"]) - float(b["bal_restos"]) - v0) < 2.0e-3, "presente %.4f + absorbido %.4f vs %.4f" % [b["presente"], b["bal_absorbido"], v0])


## g2) Compuerta con VERTEDERO: la salida está a 0,4 u sobre el fondo (la casilla de la compuerta tiene el suelo a 0,4) con `limitar_paso` 0,5 u³/s y la balsa de fuera es baja. El vaso sigue siendo estable (su rebose es el
## vertedero): lo que pasa de 0,4 u sale al ritmo del tope, el vaso queda a 0,4 y el volumen se conserva.
func _compuerta_vertedero() -> void:
	var suelo: Callable = func(x: int) -> float: return 0.0 if x <= 4 else (0.4 if x == 5 else -1.0)
	var a: AguaSim3D = _vaso(4, suelo, 3)
	a.vaso_estable(Vector2i(1, 1), true)
	for cx in range(1, 5):
		a.llenar_casilla(Vector2i(cx, 1), 0.9)
	a.reiniciar_balance()
	var v0: float = a.volumen_total()
	a.limitar_paso(Vector2i(5, 1), 0.5)
	_correr(a, 60.0)
	var b: Dictionary = _balance_ok("g2) vertedero con límite", a)
	var fuera: float = 0.0
	for cx in range(6, 9):
		fuera += a.profundidad_casilla(Vector2i(cx, 1)) * S * S
	_ok("g2) el vaso baja hasta el vertedero (0,4 u) y se queda ahí", absf(a.nivel_vaso(Vector2i(1, 1)) - 0.4) < 0.03, "nivel_vaso %.4f, profundidad casilla 3: %.4f" % [a.nivel_vaso(Vector2i(1, 1)), a.profundidad_casilla(Vector2i(3, 1))])
	var en_compuerta: float = a.profundidad_casilla(Vector2i(5, 1)) * S * S          # lo que se queda sobre el vertedero (la casilla de la compuerta)
	var exceso: float = v0 - 4.0 * S * S * 0.4
	_ok("g2) el exceso (V0 − capacidad a 0,4 = %.2f u³) = balsa + lo que queda en la compuerta + lo que bebió el suelo; y se conserva el volumen" % exceso,
		absf(fuera + en_compuerta + float(b["bal_absorbido"]) - float(b["bal_restos"]) - exceso) < 0.02 and absf(float(b["presente"]) + float(b["bal_absorbido"]) - float(b["bal_restos"]) - v0) < 2.0e-3,
		"balsa %.3f + compuerta %.3f + absorbido %.3f vs %.3f; presente %.4f" % [fuera, en_compuerta, b["bal_absorbido"], exceso, b["presente"]])


## Coste por paso: vaso grande (16 casillas) con y sin vaso estable, informativo.
func _coste() -> void:
	var res: Array = []
	for estable in [false, true]:
		var a: AguaSim3D = _vaso(16)
		if estable:
			a.vaso_estable(Vector2i(1, 1), true)
		for cx in range(1, 17):
			a.llenar_casilla(Vector2i(cx, 1), 0.5)
		a.fuente_en(Vector2i(1, 1), 0.2)
		_correr(a, 1.0)
		var t0: int = Time.get_ticks_usec()
		for _i in range(300):
			a.paso(1.0 / 30.0)
		res.append(float(Time.get_ticks_usec() - t0) / 300.0 / 1000.0)
	print("OK    coste (informativo) vaso de 16 casillas: %.3f ms/paso sin estable, %.3f ms/paso con estable (+%.3f ms)" % [res[0], res[1], res[1] - res[0]])

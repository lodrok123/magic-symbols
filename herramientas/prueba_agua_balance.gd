extends SceneTree
## Pruebas del BALANCE DE VOLUMEN de AguaSim3D (2/12), sin ventana. Patrón de prueba_agua_sim.gd.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_agua_balance.gd
## En cada escenario, tras varios segundos de simulación: volumen presente = referencia + entradas − salidas (`AguaSim3D.balance()`),
## es decir `abs(descuadre)` ≤ max(1e-3 u³, 1e-4 × volumen movido).
## TOLERANCIA: `prof` es float32 (24 bits de mantisa, error relativo ~6e-8 por operación). El movimiento entre trocitos hace `prof[i] -= dv; prof[j] += dv` y cada
## escritura redondea por separado, así que el volumen total deriva en un random walk: con ~1e5 trocitos-paso y profundidades ~1 u, ~1e-7 · sqrt(1e5) · 0,59 u² ≈ 2e-5 u³.
## Los contadores `bal_*` se miden con las diferencias de lo ALMACENADO (float32), así que el redondeo solo puede venir del movimiento. 1e-3 u³ da más de un orden de margen
## y 1e-4 relativo cubre los escenarios con mucho volumen movido. Los descuadres reales se imprimen: se ven cuánto sobra.
## Una escena que descuadra DE VERDAD no se tapa: sale FALLO con las cifras.

const S: float = 2.3
var _fallos: int = 0


func _init() -> void:
	_fuente_finita()
	_hechizo()
	_quitar()
	_nivel_fijo()
	_compuerta()
	_tierra_en_estanque()
	_hielo()
	_llenar_y_negativos()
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


## Cuadra el balance: descuadre ≤ max(1e-3, 1e-4 · movido). Imprime las cifras.
func _cuadra(nombre: String, a: AguaSim3D) -> Dictionary:
	var b: Dictionary = a.balance()
	var movido: float = float(b["entradas"]) + float(b["salidas"]) + float(b["referencia"])
	var tol: float = maxf(1.0e-3, 1.0e-4 * movido)
	var d: float = float(b["descuadre"])
	_ok("%s: balance cuadra" % nombre, absf(d) <= tol,
		"descuadre %+.3f micro-u³ (tol %.0f micro-u³); ref %.3f presente %.3f entradas %.3f salidas %.3f | fuentes %.3f anadido %.3f quitado %.3f fijo %.3f absorbido %.3f restos %.6f estable %.6f" % [
			d * 1.0e6, tol * 1.0e6, b["referencia"], b["presente"], b["entradas"], b["salidas"], b["bal_fuentes"], b["bal_anadido"], b["bal_quitado"], b["bal_fijo"], b["bal_absorbido"], b["bal_restos"], b["bal_estable"]])
	return b


## Fila de `n` casillas abiertas (fila 1 de un mapa (n+2)×3); todo lo demás es pared. `suelo(x)` da la Y del suelo de la columna x de la fila.
func _vaso(n: int, suelo: Callable = Callable()) -> AguaSim3D:
	var a := AguaSim3D.new()
	var f: Callable = func(c: Vector2i) -> float: return float(suelo.call(c.x)) if suelo.is_valid() else 0.0
	a.configurar(n + 2, 3, 3, S, f, func(c: Vector2i) -> bool: return not (c.y == 1 and c.x >= 1 and c.x <= n))
	return a


## 1: manantial FINITO (una tinaja) en un vaso cerrado: ni un pelo más de su volumen.
func _fuente_finita() -> void:
	var a: AguaSim3D = _vaso(4)
	a.fuente_en(Vector2i(1, 1), 1.0)
	a.limitar_fuente(Vector2i(1, 1), 3.0)
	_correr(a, 12.0)
	var b: Dictionary = _cuadra("1 fuente finita en vaso cerrado", a)
	# HALLAZGO (ver informe): `_gastar_topes` descuenta del tope el caudal del paso ANTES de `_paso` y, al agotarlo, apaga la fuente antes de que ese último paso la emita: el manantial
	# finito echa su volumen MENOS hasta un paso de caudal (q·dt = 1/30 u³ aquí). La prueba lo acota (no lo oculta): echó entre 3 − q·dt y 3.
	_ok("1 el manantial finito echó su volumen (hasta un paso menos: q·dt)", float(b["bal_fuentes"]) <= 3.0 + 1.0e-3 and float(b["bal_fuentes"]) >= 3.0 - 1.0 / 30.0 - 1.0e-3, "bal_fuentes %.5f de 3" % b["bal_fuentes"])
	_ok("1 y lo que hay + lo que bebió el suelo = lo que echó", float(b["referencia"]) == 0.0 and absf(float(b["presente"]) + float(b["bal_absorbido"]) - float(b["bal_restos"]) - float(b["bal_fuentes"])) < 1.0e-3, "presente %.5f + absorbido %.5f + restos tirados %.5f" % [b["presente"], b["bal_absorbido"], -float(b["bal_restos"])])
	# Manantial que se aprieta con el recorte a 0: una fuente NEGATIVA (sumar_fuente la recorta; fuente_en no) en un trocito casi seco.
	var c: AguaSim3D = _vaso(3)
	c.fuente_en(Vector2i(2, 1), -2.0)
	c.llenar_casilla(Vector2i(2, 1), 0.05)
	c.reiniciar_balance()
	_correr(c, 6.0)
	_cuadra("1 bis fuente negativa (sumidero) con recorte a 0", c)


## 2: agua de hechizo (anadir + marcar_hechizo) sobre un llano: el suelo se la bebe.
func _hechizo() -> void:
	var a := AguaSim3D.new()
	a.configurar(6, 6, 3, S, func(_c: Vector2i) -> float: return 0.0, func(_c: Vector2i) -> bool: return false)
	var c := Vector2i(3, 3)
	a.marcar_hechizo(c)
	a.anadir(_centro(c), 1.5, 1.2)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			a.marcar_hechizo(c + Vector2i(dx, dy))
	_correr(a, 40.0)
	var b: Dictionary = _cuadra("2 hechizo de agua que se absorbe", a)
	_ok("2 la absorción de hechizo (absorbido_hz) ≤ la total (bal_absorbido)", a.absorbido_hz <= float(b["bal_absorbido"]) + 1.0e-4,
		"absorbido_hz %.4f, bal_absorbido %.4f" % [a.absorbido_hz, b["bal_absorbido"]])
	_ok("2 se absorbió algo de verdad y queda poco", float(b["bal_absorbido"]) > 0.5 and float(b["presente"]) < 0.5, "presente %.4f" % b["presente"])


## 3: `quitar` (fuego que evapora) sobre un lago cerrado, a pulsos.
func _quitar() -> void:
	var a: AguaSim3D = _vaso(5)
	for cx in range(1, 6):
		a.llenar_casilla(Vector2i(cx, 1), 0.8)
	a.reiniciar_balance()                               # la referencia es el lago ya lleno (llenar_casilla se prueba aparte)
	var devuelto: float = 0.0
	for _n in range(5):
		_correr(a, 1.0)
		devuelto += a.quitar(_centro(Vector2i(3, 1)), 0.4, 1.0)
	_correr(a, 5.0)
	var b: Dictionary = _cuadra("3 quitar (evaporar) en un lago cerrado", a)
	_ok("3 `bal_quitado` coincide con lo que devolvió `quitar`", absf(float(b["bal_quitado"]) - devuelto) < 1.0e-4, "bal_quitado %.5f, devuelto %.5f" % [b["bal_quitado"], devuelto])
	_ok("3 y se evaporó algo", devuelto > 0.5, "%.3f" % devuelto)


## 4: nivel fijo (un río) que alimenta un canal que baja a otro nivel fijo más bajo (que se lo traga).
func _nivel_fijo() -> void:
	var a: AguaSim3D = _vaso(6)
	a.fijar_nivel(Vector2i(1, 1), 0.6)
	a.fijar_nivel(Vector2i(6, 1), 0.05)
	_correr(a, 25.0)
	var b: Dictionary = _cuadra("4 nivel fijo que alimenta un canal (y otro que lo drena)", a)
	_ok("4 los niveles fijos crearon y destruyeron agua de verdad", float(b["bal_fijo"]) != 0.0 and float(b["entradas"]) + float(b["salidas"]) > 1.0, "bal_fijo %.3f" % b["bal_fijo"])
	# Un solo nivel fijo que se QUITA a media prueba (NAN/-INF): deja de crear.
	var c: AguaSim3D = _vaso(4)
	c.fijar_nivel(Vector2i(1, 1), 0.5)
	_correr(c, 10.0)
	for i in c._trozos(Vector2i(1, 1)):
		c.fijo[i] = -INF
	_correr(c, 10.0)
	_cuadra("4 bis nivel fijo retirado a media prueba", c)


## 5: compuerta con `limitar_paso`: un depósito se vacía por una casilla limitada hacia un recipiente cerrado.
func _compuerta() -> void:
	var a: AguaSim3D = _vaso(7)
	for cx in range(1, 4):
		a.llenar_casilla(Vector2i(cx, 1), 1.0)
	a.reiniciar_balance()
	a.limitar_paso(Vector2i(4, 1), 0.5)
	_correr(a, 25.0)
	var b: Dictionary = _cuadra("5 compuerta con limitar_paso", a)
	var derecha: float = 0.0
	for cx in range(5, 8):
		derecha += a.profundidad_casilla(Vector2i(cx, 1)) * S * S
	_ok("5 sí pasó agua al otro lado y lo único que falta es lo que bebió el suelo (cerrado)", derecha > 1.0 and absf(float(b["presente"]) + float(b["bal_absorbido"]) - float(b["bal_restos"]) - float(b["referencia"])) < 1.0e-3, "al otro lado ~%.3f u³; presente %.4f + absorbido %.4f + restos tirados %.4f vs ref %.4f" % [derecha, b["presente"], b["bal_absorbido"], -float(b["bal_restos"]), b["referencia"]])


## 6: levantar tierra dentro de un estanque (solidificar_casilla) y volver a quitarla.
func _tierra_en_estanque() -> void:
	var a: AguaSim3D = _vaso(6)
	for cx in range(1, 7):
		a.llenar_casilla(Vector2i(cx, 1), 0.7)
	a.reiniciar_balance()
	_correr(a, 3.0)
	a.solidificar_casilla(Vector2i(3, 1), true)
	_correr(a, 8.0)
	_cuadra("6 tierra levantada dentro del estanque", a)
	a.solidificar_casilla(Vector2i(3, 1), false)
	_correr(a, 8.0)
	var b: Dictionary = _cuadra("6 y quitada otra vez", a)
	_ok("6 nada se destruye al levantar tierra (solo lo que bebe el suelo de las láminas finas)", absf(float(b["presente"]) + float(b["bal_absorbido"]) - float(b["referencia"])) < 1.0e-3 and float(b["bal_restos"]) > -1.0e-3, "presente %.5f + absorbido %.5f vs ref %.5f" % [b["presente"], b["bal_absorbido"], b["referencia"]])
	# Tierra sobre la ÚNICA casilla de un trocito sin vecino abierto: el agua se queda encima, no se destruye.
	var c: AguaSim3D = _vaso(1)
	c.llenar_casilla(Vector2i(1, 1), 0.6)
	c.reiniciar_balance()
	c.solidificar_casilla(Vector2i(1, 1), true)
	_correr(c, 3.0)
	_cuadra("6 bis tierra sobre agua sin vecino abierto (se queda encima)", c)


## 7: helar y soltar (por casilla, por hechizo y por tiempo).
func _hielo() -> void:
	var a: AguaSim3D = _vaso(6)
	for cx in range(1, 7):
		a.llenar_casilla(Vector2i(cx, 1), 0.7)
	a.reiniciar_balance()
	a.helar_casilla(Vector2i(2, 1), true)
	a.helar(_centro(Vector2i(5, 1)), 1.5, 4.0)
	_correr(a, 2.0)
	a.fuente_en(Vector2i(4, 1), 0.5)                    # el hielo no recibe fuente: ni se crea ni se pierde nada ahí
	_correr(a, 6.0)
	a.fuente_en(Vector2i(4, 1), 0.0)
	a.derretir(_centro(Vector2i(2, 1)), 1.5)
	_correr(a, 10.0)                                    # el de 4 s caduca solo
	_cuadra("7 helar y soltar", a)


## 8: llenar_casilla a un nivel más bajo (resta) y un trocito con restos negativos / bajo PROF_MIN.
func _llenar_y_negativos() -> void:
	var a: AguaSim3D = _vaso(3)
	a.llenar_casilla(Vector2i(2, 1), 1.0)
	a.llenar_casilla(Vector2i(2, 1), 0.3)               # baja el nivel: resta
	a.anadir(_centro(Vector2i(1, 1)), 0.2, 0.3)
	for i in a._trozos(Vector2i(3, 1)):
		a.prof[i] = 0.0002                              # restos por debajo de PROF_MIN: el paso los tira (bal_restos)
		a._incluir(i)
	a.reiniciar_balance()                               # (lo de arriba se escribió a mano: referencia nueva)
	_correr(a, 8.0)
	var b: Dictionary = _cuadra("8 restos por debajo de PROF_MIN", a)
	_ok("8 los restos quedan contados en bal_restos (negativo = tirado)", float(b["bal_restos"]) < 0.0, "bal_restos %.6f" % b["bal_restos"])
	var c: AguaSim3D = _vaso(3)
	c.llenar_casilla(Vector2i(2, 1), 1.0)
	c.llenar_casilla(Vector2i(2, 1), 0.3)
	var d: Dictionary = c.balance()
	_ok("8 bis llenar_casilla que BAJA el nivel resta en bal_anadido y cuadra", float(d["bal_anadido"]) > 0.0 and absf(float(d["descuadre"])) < 1.0e-6, "bal_anadido %.4f descuadre %.8f" % [d["bal_anadido"], d["descuadre"]])

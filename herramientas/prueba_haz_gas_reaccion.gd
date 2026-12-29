extends "res://herramientas/escenario_base.gd"
## PRUEBA DE LA REACTIVIDAD ACOTADA DEL HAZ DE GAS (26/12/2026; Pablo: «me gusta la reacción del haz de gas y cómo se adapta a la forma, pero es muy exagerado.
## Salvo choques grandes me parece una reacción muy grande. Lo que haría sería preparar una reactividad más acotada en función del objeto e intensidad»).
## Módulos: presentacion/vfx/toy/haz_gas_juego.gd (objeto_de, intensidad_de, reaccion_de) y presentacion/vfx/haz_gas/ (HazGas.reaccion → REAC en gas_comun.glslinc).
##   godot --headless --path . --script res://herramientas/prueba_haz_gas_reaccion.gd
##       → sin GPU: el ajuste, la tabla (qué objeto para el haz y cuánto pesa, la intensidad del hechizo, la reacción que sale) y que llega al UBO del gas.
##   godot --path . --resolution 1280x720 --script res://herramientas/prueba_haz_gas_reaccion.gd
##       → además, con GPU: el gas real contra un muro con varias reacciones. Mide en METROS la masa que deja el choque (lo que se abre fuera de la columna del
##         chorro, cerca de la cara: ancho, alto, volumen) y el chorro (lo que lleva junto a su eje en el tramo medio):
##         con reacción 1 es la de siempre; al bajar la reacción la masa encoge; el chorro no cambia. Fuego, agua y rayo (el viento no deja masa: se avisa su medida).
## Solo dibujo: nada de esto lo lee la lógica (daño, alcance, choques).

const CAS: float = 2.3
const PASOS: int = 54                 ## pasos de simulación antes de medir (0,9 s = Hechizo.HAZ_DURA_S: lo que se ve el haz)
const UMBRAL: float = 0.45            ## lo que cuenta como masa visible (T + 0,5 · combustible en el fuego; el canal x en los demás)
const R_CHORRO: float = 0.4          ## m: lo que está a menos de esto del eje, en el tramo medio, es el chorro
const R_MASA: float = 0.6            ## m: la masa del choque es lo que se abre a más de esto del eje, cerca de la cara
const GUION_ENEMIGO: String = "extends Node3D\nvar masa: float = 1.0\n"

var _raiz: Node3D = null


func _escenario() -> void:
	await _tabla()
	_ubo()
	if RenderingServer.get_rendering_device() == null:
		_aviso("sin RenderingDevice (--headless): se salta lo de GPU. Con ventana: godot --path . --resolution 1280x720 --script res://herramientas/prueba_haz_gas_reaccion.gd")
		return
	await _gpu()


# ---------------------------------------------------------------------------------------------------------------------
#  Sin GPU: la tabla
# ---------------------------------------------------------------------------------------------------------------------

func _tope(celda: Vector2i, corte: bool = false) -> Dictionary:
	## Un haz hacia +X que se para en la cara oeste de `celda`.
	var p: Vector3 = Vector3(float(celda.x) * Terreno3D.casilla, 0.9, (float(celda.y) + 0.5) * Terreno3D.casilla)
	return {"d": 3.0 * Terreno3D.casilla, "punto": p, "normal": Vector3.LEFT, "corte": corte}


func _hechizo(nivel: int, potencia: float = 1.0) -> Hechizo:
	var h := Hechizo.new()
	h.nivel_potencia = nivel
	h.potencia = potencia
	return h


func _tabla() -> void:
	_ok("1 el ajuste %s existe en project.godot y está encendido" % HazGasJuego.AJUSTE_REACCION,
		ProjectSettings.has_setting(HazGasJuego.AJUSTE_REACCION) and HazGasJuego.reaccion_acotada())
	# un mapa de 12 × 12: un muro de 3 casillas, una casilla bloqueada suelta, un escalón de 1 nivel y una cornisa de 3
	var filas: PackedStringArray = []
	for _y in range(12):
		filas.append("............")
	var bloq: Dictionary = {Vector2i(8, 2): true, Vector2i(8, 3): true, Vector2i(8, 4): true, Vector2i(8, 8): true, Vector2i(5, 10): true}
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.cargar_datos(filas, bloq)
	Terreno3D.activar_fuente_casillas()
	Terreno3D.fijar_altura(Vector2i(4, 6), 1)
	Terreno3D.fijar_altura(Vector2i(6, 6), 3)
	var suelo: float = Terreno3D.y_pies(Vector2i(1, 1))
	var dir: Vector3 = Vector3.RIGHT
	var o_aire: Dictionary = HazGasJuego.objeto_de({}, dir, suelo, root)
	var o_muro: Dictionary = HazGasJuego.objeto_de(_tope(Vector2i(8, 3)), dir, suelo, root)
	var o_punta: Dictionary = HazGasJuego.objeto_de(_tope(Vector2i(8, 4)), dir, suelo, root)
	var o_pilar: Dictionary = HazGasJuego.objeto_de(_tope(Vector2i(8, 8)), dir, suelo, root)
	var o_borde: Dictionary = HazGasJuego.objeto_de(_tope(Vector2i(12, 5)), dir, suelo, root)
	var o_esc: Dictionary = HazGasJuego.objeto_de(_tope(Vector2i(4, 6)), dir, suelo, root)
	var o_corn: Dictionary = HazGasJuego.objeto_de(_tope(Vector2i(6, 6)), dir, suelo, root)
	var o_barr: Dictionary = HazGasJuego.objeto_de(_tope(Vector2i(2, 2)), dir, suelo, root)
	var o_enem: Dictionary = HazGasJuego.objeto_de(_tope(Vector2i(2, 2), true), dir, suelo, null)
	_ok("2 objeto: al aire, muro (pared corrida, también su punta y el borde del mapa) y pilar (casilla bloqueada suelta)",
		o_aire["tipo"] == "aire" and o_muro["tipo"] == "muro" and o_punta["tipo"] == "muro" and o_borde["tipo"] == "muro" and o_pilar["tipo"] == "pilar",
		"%s %s %s %s %s" % [o_aire["tipo"], o_muro["tipo"], o_punta["tipo"], o_borde["tipo"], o_pilar["tipo"]])
	_ok("3 objeto: escalón (pesa más cuanto más alto, sin pasar del muro), barrera (tope fuera de casilla) y enemigo (el corte)",
		o_esc["tipo"] == "escalon" and o_corn["tipo"] == "escalon" and float(o_esc["peso"]) < float(o_corn["peso"]) and float(o_corn["peso"]) <= float(o_muro["peso"]) + 1e-6
		and o_barr["tipo"] == "barrera" and o_enem["tipo"] == "enemigo",
		"escalón %.2f · cornisa %.2f · %s · %s" % [o_esc["peso"], o_corn["peso"], o_barr["tipo"], o_enem["tipo"]])
	# un bloque empujable: en una casilla libre y en una que él mismo bloquea
	var bloque := Node3D.new()
	root.add_child(bloque)
	bloque.add_to_group("empujable")
	bloque.global_position = Terreno3D.centro_de(Vector2i(3, 2), suelo)
	var o_bl: Dictionary = HazGasJuego.objeto_de(_tope(Vector2i(3, 2)), dir, suelo, root)
	bloque.global_position = Terreno3D.centro_de(Vector2i(5, 10), suelo)
	var o_bl2: Dictionary = HazGasJuego.objeto_de(_tope(Vector2i(5, 10)), dir, suelo, root)
	_ok("4 objeto: un bloque empujable es un bloque, también cuando bloquea su casilla (no un pilar)", o_bl["tipo"] == "bloque" and o_bl2["tipo"] == "bloque",
		"%s %s" % [o_bl["tipo"], o_bl2["tipo"]])
	bloque.free()
	# el enemigo del corte pesa según su masa
	var guion := GDScript.new()
	guion.source_code = GUION_ENEMIGO
	guion.reload()
	var pesos: Array = []
	for masa in [0.6, 1.0, 2.0, 3.3, 6.0]:
		var en := Node3D.new()
		en.set_script(guion)
		en.set("masa", masa)
		root.add_child(en)
		en.add_to_group("combate3d")
		en.global_position = Terreno3D.centro_de(Vector2i(2, 2), suelo) + Vector3(-0.8, 0, 0)
		pesos.append(float(HazGasJuego.objeto_de(_tope(Vector2i(2, 2), true), dir, suelo, root)["peso"]))
		en.free()
	_ok("5 enemigo: hasta masa 1 pesa lo mínimo, sube con la masa y de %.0f en adelante pesa como un muro" % HazGasJuego.REACCION_MASA_GRANDE,
		is_equal_approx(pesos[0], pesos[1]) and is_equal_approx(pesos[1], float(HazGasJuego.REACCION_OBJETO["enemigo"])) and pesos[2] > pesos[1] + 0.05
		and is_equal_approx(pesos[3], 1.0) and is_equal_approx(pesos[4], 1.0), str(pesos))
	# intensidad
	var i_l: float = HazGasJuego.intensidad_de(_hechizo(Dano.LIGERA))
	var i_m: float = HazGasJuego.intensidad_de(_hechizo(Dano.MEDIA))
	var i_a: float = HazGasJuego.intensidad_de(_hechizo(Dano.ALTA))
	var i_ls: float = HazGasJuego.intensidad_de(_hechizo(Dano.LIGERA, 1.5))
	_ok("6 intensidad: ligera < media < alta = 1; la sobrecarga suma; sin hechizo, 1", i_l < i_m and i_m < i_a and is_equal_approx(i_a, 1.0) and i_ls > i_l + 0.05
		and is_equal_approx(HazGasJuego.intensidad_de(null), 1.0), "%.2f %.2f %.2f · sobrecargada %.2f" % [i_l, i_m, i_a, i_ls])
	# la reacción
	var objetos: Array = [o_muro, o_pilar, o_barr, o_esc, o_enem]
	var orden: bool = true
	var linea: String = ""
	for o in objetos:
		var r_l: float = HazGasJuego.reaccion_de(_hechizo(Dano.LIGERA), o)
		var r_m: float = HazGasJuego.reaccion_de(_hechizo(Dano.MEDIA), o)
		var r_a: float = HazGasJuego.reaccion_de(_hechizo(Dano.ALTA), o)
		orden = orden and r_l < r_m and r_m < r_a and r_l >= HazGasJuego.REACCION_MIN - 1e-6 and r_a <= 1.0
		linea += "%s %.2f/%.2f/%.2f · " % [o["tipo"], r_l, r_m, r_a]
	_ok("7 reacción: con cada objeto crece con la potencia (ligera/media/alta) y no baja del mínimo", orden, linea)
	var r_grande: float = HazGasJuego.reaccion_de(_hechizo(Dano.ALTA), o_muro)
	var solo_grande: bool = true
	for o in [o_pilar, o_barr, o_esc, o_enem, o_bl]:
		solo_grande = solo_grande and HazGasJuego.reaccion_de(_hechizo(Dano.ALTA), o) < 0.9
	_ok("8 el choque de siempre (reacción 1) queda para lo grande: potencia alta contra un muro; lo demás reacciona menos",
		is_equal_approx(r_grande, 1.0) and solo_grande and HazGasJuego.reaccion_de(_hechizo(Dano.LIGERA), o_muro) < 0.6)
	_ok("9 al aire la reacción es 1 (la punta del haz no cambia)", is_equal_approx(HazGasJuego.reaccion_de(_hechizo(Dano.LIGERA), o_aire), 1.0))
	ProjectSettings.set_setting(HazGasJuego.AJUSTE_REACCION, false)
	var apagado: bool = true
	for o in objetos:
		apagado = apagado and is_equal_approx(HazGasJuego.reaccion_de(_hechizo(Dano.LIGERA), o), 1.0)
	_ok("10 con el ajuste apagado todo vuelve a la reacción de siempre (1)", apagado)
	ProjectSettings.set_setting(HazGasJuego.AJUSTE_REACCION, true)
	# tope_de conserva el corte de la lógica
	var hz: Dictionary = {"choques": [{"punto": Vector3(4.6, 0.9, 5.75), "normal": Vector3.LEFT, "tipo": "muro", "corte": true}]}
	var t_c: Dictionary = HazGasJuego.tope_de(hz, Vector3(0, 0.9, 5.75), dir)
	hz["choques"][0].erase("corte")
	var t_s: Dictionary = HazGasJuego.tope_de(hz, Vector3(0, 0.9, 5.75), dir)
	_ok("11 tope_de conserva el corte en un enemigo (y sin él, no lo inventa)", bool(t_c.get("corte", false)) and not bool(t_s.get("corte", true)))
	await _tamano_real(suelo, dir)
	Terreno3D.fijar_altura(Vector2i(4, 6), 0)
	Terreno3D.fijar_altura(Vector2i(6, 6), 0)
	Terreno3D.olvidar_datos()


## Una pieza con colisión real (capa Terreno3D.CAPA_SOLIDO) centrada en la casilla `c`, de este tamaño. Espera a que la física la vea.
func _pieza(c: Vector2i, suelo: float, tam: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = Terreno3D.CAPA_SOLIDO
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	cs.shape = caja
	b.add_child(cs)
	root.add_child(b)
	b.global_position = Terreno3D.centro_de(c, suelo + tam.y * 0.5)
	await physics_frame
	await physics_frame
	HazGasJuego.olvidar_medidas()
	return b


## 26/12 (el tamaño real del objeto): lo que bloquea la casilla se mide, pesa según su tamaño y acota el alcance de la masa.
func _tamano_real(suelo: float, dir: Vector3) -> void:
	var cas: float = Terreno3D.casilla
	var c: Vector2i = Vector2i(8, 8)                  # la casilla bloqueada suelta
	var o_sin: Dictionary = HazGasJuego.objeto_de(_tope(c), dir, suelo, root)
	_ok("T1 sin nada que medir, el pilar es la casilla entera: radio media casilla, alcance = radio + margen; un muro no tiene alcance",
		o_sin["tipo"] == "pilar" and not o_sin.has("caja") and is_equal_approx(float(o_sin["radio"]), cas * 0.5)
		and is_equal_approx(HazGasJuego.alcance_de(o_sin), cas * 0.5 + HazGasJuego.ALCANCE_MARGEN_M)
		and is_zero_approx(HazGasJuego.alcance_de(HazGasJuego.objeto_de(_tope(Vector2i(8, 3)), dir, suelo, root))))
	# una roca de 1,4 m de ancho y 1 m de alto
	var roca: StaticBody3D = await _pieza(c, suelo, Vector3(1.4, 1.0, 1.4))
	var r: Dictionary = HazGasJuego.solido_real(c, suelo, root)
	var tam: Vector3 = ((r["hi"] as Vector3) - (r["lo"] as Vector3)) if not r.is_empty() else Vector3.ZERO
	_ok("T2 solido_real mide la roca (1,4 × 1,0 × 1,4 m), no la casilla", not r.is_empty() and absf(tam.x - 1.4) < 0.05 and absf(tam.z - 1.4) < 0.05 and absf(tam.y - 1.0) < 0.05, str(tam))
	var o_r: Dictionary = HazGasJuego.objeto_de(_tope(c), dir, suelo, root)
	var peso_r: float = float(o_r["peso"])
	_ok("T3 la roca es un pilar de SU tamaño: pesa menos que la casilla entera y más que lo mínimo; su alcance es su radio + el margen",
		o_r["tipo"] == "pilar" and o_r.has("caja") and absf(float(o_r["radio"]) - 0.7) < 0.03 and peso_r < float(o_sin["peso"]) - 0.02 and peso_r > HazGasJuego.REACCION_PEQUENO
		and absf(HazGasJuego.alcance_de(o_r) - (0.7 + HazGasJuego.ALCANCE_MARGEN_M)) < 0.03, "peso %.2f (casilla %.2f) · alcance %.2f m" % [peso_r, o_sin["peso"], HazGasJuego.alcance_de(o_r)])
	_ok("T4 ni con potencia alta una roca da el choque grande (reacción < 0,6)", HazGasJuego.reaccion_de(_hechizo(Dano.ALTA), o_r) < 0.6,
		"%.2f / %.2f / %.2f" % [HazGasJuego.reaccion_de(_hechizo(Dano.LIGERA), o_r), HazGasJuego.reaccion_de(_hechizo(Dano.MEDIA), o_r), HazGasJuego.reaccion_de(_hechizo(Dano.ALTA), o_r)])
	var hueco: float = HazGasJuego.hueco_de(_tope(c), dir, o_r)
	_ok("T5 el chorro se alarga el hueco entre la cara de la casilla y la roca (0,45 m)", absf(hueco - (cas - 1.4) * 0.5) < 0.03, "%.2f m" % hueco)
	var p_lado: Vector3 = (_tope(c)["punto"] as Vector3) + Vector3(0, 0, 1.0)      # un haz que entra en la casilla pero pasa a 30 cm de la roca
	_ok("T6 si el haz no corta la caja, no se alarga", is_zero_approx(HazGasJuego.hueco_de({"punto": p_lado, "d": 1.0}, dir, o_r)))
	ProjectSettings.set_setting(HazGasJuego.AJUSTE_REACCION, false)
	var o_off: Dictionary = HazGasJuego.objeto_de(_tope(c), dir, suelo, root)
	_ok("T7 con el ajuste apagado no se mide nada: sin caja, sin alcance, sin alargar", not o_off.has("caja") and is_zero_approx(HazGasJuego.alcance_de(o_r))
		and is_zero_approx(HazGasJuego.hueco_de(_tope(c), dir, o_r)))
	ProjectSettings.set_setting(HazGasJuego.AJUSTE_REACCION, true)
	roca.free()
	# un tronco: estrecho y hasta el tope de la banda de colisión → su planta, con el alto de la columna
	var tronco: StaticBody3D = await _pieza(c, suelo, Vector3(0.8, 1.6, 0.8))
	var r_t: Dictionary = HazGasJuego.solido_real(c, suelo, root)
	_ok("T8 lo que llega al tope de la banda de colisión (un tronco) guarda su planta y sube como la columna",
		not r_t.is_empty() and absf(((r_t["hi"] as Vector3) - (r_t["lo"] as Vector3)).x - 0.8) < 0.05
		and absf((r_t["hi"] as Vector3).y - suelo - HazGasJuego.ALTO_BLOQUEADA_CAS * cas) < 0.05, str(r_t))
	tronco.free()
	# una pieza que llena la casilla es un muro: la columna de siempre
	var llena: StaticBody3D = await _pieza(c, suelo, Vector3(2.3, 3.6, 2.3))
	_ok("T9 lo que llena la casilla no se afina (la columna de siempre)", HazGasJuego.solido_real(c, suelo, root).is_empty())
	llena.free()
	await physics_frame
	HazGasJuego.olvidar_medidas()


func _ubo() -> void:
	var g := HazGas.new()
	var p1: PackedFloat32Array = g.parametros_gpu(0.0)
	g.reaccion = 0.4
	var p2: PackedFloat32Array = g.parametros_gpu(0.0)
	g.reaccion = 7.0
	var p3: PackedFloat32Array = g.parametros_gpu(0.0)
	_ok("12 la reacción va al gas en k5.y (1 de serie = el lab y la demo como siempre; acotada a 0..1)",
		p1.size() == 68 and is_equal_approx(p1[65], 1.0) and is_equal_approx(p2[65], 0.4) and is_equal_approx(p3[65], 1.0) and is_equal_approx(p1[64], p2[64]),
		"%d floats · %.2f %.2f %.2f" % [p1.size(), p1[65], p2[65], p3[65]])
	g.alcance_objeto = 1.5
	var p4: PackedFloat32Array = g.parametros_gpu(0.0)
	# 29/12/2026 (unión de ramas): el alcance iba en k5.z, el mismo sitio que la tapa del 28/12. Ahora cada uno tiene el suyo y no se pisan.
	_ok("12b el alcance del objeto va en k5.w, en unidades del dominio (0 de serie = sin límite)",
		is_zero_approx(p1[67]) and is_equal_approx(p4[67], 1.5 / g.metros_por_unidad), "%.3f → %.3f" % [p1[67], p4[67]])
	g.tapa = 1.0
	var p5: PackedFloat32Array = g.parametros_gpu(0.0)
	_ok("12c la tapa (escudo) va en k5.z y el alcance no la mueve (0 de serie = sin escudo)",
		is_zero_approx(p1[66]) and is_zero_approx(p4[66]) and is_equal_approx(p5[66], 1.0) and is_equal_approx(p5[67], p4[67]),
		"tapa %.1f → %.1f → %.1f · alcance con tapa %.3f" % [p1[66], p4[66], p5[66], p5[67]])
	g.free()


# ---------------------------------------------------------------------------------------------------------------------
#  Con GPU: la masa del choque contra un muro
# ---------------------------------------------------------------------------------------------------------------------

func _gpu() -> void:
	_raiz = Node3D.new()
	root.add_child(_raiz)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 8, 8)
	_raiz.add_child(cam)
	cam.look_at(Vector3.ZERO)
	var f: Dictionary = {}
	for r in [1.0, 0.7, 0.4, 0.15]:
		f[r] = await _medir("fuego", r)
		if f[r].is_empty():
			_ok("13 el gas arranca (shaders compilados con REAC)", false)
			return
	_ok("13 el gas arranca (shaders compilados con REAC)", true)
	_ok("14 fuego: la masa del choque encoge al bajar la reacción (1 > 0,7 > 0,4 > 0,15)",
		f[1.0]["vol"] > f[0.7]["vol"] and f[0.7]["vol"] > f[0.4]["vol"] and f[0.4]["vol"] > f[0.15]["vol"],
		"%.2f > %.2f > %.2f > %.2f m³" % [f[1.0]["vol"], f[0.7]["vol"], f[0.4]["vol"], f[0.15]["vol"]])
	_ok("15 fuego: con reacción 0,4 la masa es menos de 3/4 de la de siempre y más estrecha", f[0.4]["vol"] < f[1.0]["vol"] * 0.75 and f[0.4]["ancho"] < f[1.0]["ancho"] * 0.85,
		"volumen %.0f %% · ancho %.2f → %.2f m" % [100.0 * f[0.4]["vol"] / f[1.0]["vol"], f[1.0]["ancho"], f[0.4]["ancho"]])
	_ok("16 fuego: el chorro no cambia (lo que lleva en su tramo medio, ±15 %)", absf(f[0.15]["chorro"] / maxf(f[1.0]["chorro"], 1e-6) - 1.0) < 0.15,
		"%.0f %%" % (100.0 * f[0.15]["chorro"] / maxf(f[1.0]["chorro"], 1e-6)))
	_ok("17 fuego: con la reacción mínima sigue habiendo choque (la masa se abre más que el chorro)", f[0.15]["ancho"] > f[0.15]["grosor"] * 1.5,
		"masa %.2f m · chorro %.2f m" % [f[0.15]["ancho"], f[0.15]["grosor"]])
	for e in ["agua", "rayo"]:
		var a1: Dictionary = await _medir(e, 1.0)
		var a2: Dictionary = await _medir(e, 0.4)
		if a1.is_empty() or a2.is_empty():
			_ok("18 %s: el gas arranca" % e, false)
			continue
		_ok("18 %s: la masa del choque encoge con reacción 0,4 y el chorro no cambia" % e,
			a2["vol"] < a1["vol"] * 0.8 and a2["ancho"] < a1["ancho"] * 0.9 and absf(a2["chorro"] / maxf(a1["chorro"], 1e-6) - 1.0) < 0.15,
			"volumen %.2f → %.2f m³ · ancho %.2f → %.2f m · chorro %.0f %%" % [a1["vol"], a2["vol"], a1["ancho"], a2["ancho"], 100.0 * a2["chorro"] / maxf(a1["chorro"], 1e-6)])
	var v1: Dictionary = await _medir("viento", 1.0)
	var v2: Dictionary = await _medir("viento", 0.4)
	if not v1.is_empty() and not v2.is_empty():
		_aviso("viento (no deja masa: el abanico es de velocidad)", "volumen %.2f → %.2f m³ · ancho %.2f → %.2f m" % [v1["vol"], v2["vol"], v1["ancho"], v2["ancho"]])
	# 26/12 (el tamaño real): una roca de 1,4 × 1,3 m en vez de la columna de la casilla entera, y el alcance de la masa
	var col: Dictionary = await _medir("fuego", 0.55, "columna")
	var roc: Dictionary = await _medir("fuego", 0.55, "roca", 0.95)
	var roc_1: Dictionary = await _medir("fuego", 1.0, "roca")
	var roc_1a: Dictionary = await _medir("fuego", 1.0, "roca", 0.95)
	if col.is_empty() or roc.is_empty() or roc_1.is_empty() or roc_1a.is_empty():
		_ok("19 roca: el gas arranca", false)
	else:
		_ok("19 roca: contra la roca medida (con su alcance) la masa es más estrecha que contra la columna de la casilla, y no más alta",
			roc["ancho"] < col["ancho"] * 0.85 and roc["alto"] <= col["alto"] + 0.02, "ancho %.2f → %.2f m · alto %.2f → %.2f m" % [col["ancho"], roc["ancho"], col["alto"], roc["alto"]])
		_ok("20 roca: el alcance acota la masa aunque la reacción sea 1", roc_1a["vol"] < roc_1["vol"] * 0.8 and roc_1a["ancho"] < roc_1["ancho"],
			"volumen %.2f → %.2f m³ · ancho %.2f → %.2f m" % [roc_1["vol"], roc_1a["vol"], roc_1["ancho"], roc_1a["ancho"]])
	await _estaticas()
	_raiz.queue_free()


## Con el gas montado: primitivas_estaticas pone la caja real de la roca en vez de la columna (y la columna si no se le da el mundo).
func _estaticas() -> void:
	var filas: PackedStringArray = []
	for _y in range(12):
		filas.append("............")
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.cargar_datos(filas, {Vector2i(8, 8): true})
	Terreno3D.activar_fuente_casillas()
	var cas: float = Terreno3D.casilla
	var suelo: float = Terreno3D.y_pies(Vector2i(1, 1))
	var c: Vector2i = Vector2i(8, 8)
	var roca: StaticBody3D = await _pieza(c, suelo, Vector3(1.4, 1.0, 1.4))
	var mano: Vector3 = Terreno3D.centro_de(Vector2i(5, 8), suelo + 0.9)
	var tope: Dictionary = _tope(c)
	var g := HazGas.new()
	g.modo_juego = true
	g.toon = true
	g.haz_cfg = {"largo": 4.0 * cas, "ancho": 0.3, "alto": 0.9, "juego": true, "tam": cas * 0.5, "escala": 0.7, "obstaculo": "campo", "dist": 2.5 * cas, "alto_solido": 1.2}
	_raiz.add_child(g)
	if not g.listo():
		_ok("21 primitivas_estaticas: el gas arranca", false)
	else:
		g.colocar(mano, Vector3.RIGHT, suelo)
		var mu: float = g.metros_por_unidad
		var antes: PackedFloat32Array = HazGasJuego.primitivas_estaticas(g, tope, Vector3.RIGHT, suelo)
		var ahora: PackedFloat32Array = HazGasJuego.primitivas_estaticas(g, tope, Vector3.RIGHT, suelo, -INF, root, mano.y)
		var bien: bool = antes.size() == 12 and ahora.size() == 12
		if bien:
			# semiejes (x, y, z) en metros: la columna mide media casilla de lado; la roca, 0,7 m, y sube al menos hasta la mano + ALTO_SOBRE_MANO_M
			var techo: float = (g.global_transform * Vector3(ahora[0], ahora[1] + ahora[5], ahora[2])).y
			bien = absf(antes[4] * mu - cas * 0.5) < 0.03 and absf(ahora[4] * mu - 0.7) < 0.04 and absf(ahora[6] * mu - 0.7) < 0.04 \
					and absf(techo - (mano.y + HazGasJuego.ALTO_SOBRE_MANO_M)) < 0.05
		_ok("21 primitivas_estaticas: con el mundo, la casilla de la roca es SU caja (y llega a la altura del chorro); sin él, la columna", bien,
			"%d → %d floats · semieje %.2f → %.2f m" % [antes.size(), ahora.size(), (antes[4] * mu) if antes.size() > 4 else -1.0, (ahora[4] * mu) if ahora.size() > 4 else -1.0])
	g.queue_free()
	# el camino entero del juego: HazGasJuego.haz() contra la roca (potencia media) y contra la misma casilla sin nada que medir
	var gj: HazGasJuego = HazGasJuego.conectar(_raiz)
	var cara: Vector3 = tope["punto"]
	var hz: Dictionary = {"desde": mano, "hasta": Vector3(cara.x + cas, mano.y, mano.z), "largo": 4.0 * cas,
		"choques": [{"punto": Vector3(cara.x, mano.y, mano.z), "normal": Vector3.LEFT, "tipo": "muro"}]}
	var g1: HazGas = gj.haz(_hechizo(Dano.MEDIA), hz, suelo, 1.0)
	var bien1: bool = g1 != null
	var d_roca: float = 0.0
	if bien1:
		d_roca = float(g1.haz_cfg["dist"])
		bien1 = absf(g1.alcance_objeto - (0.7 + HazGasJuego.ALCANCE_MARGEN_M)) < 0.03 and g1.reaccion < 0.45 and absf(d_roca - (cara.x - mano.x) - (cas - 1.4) * 0.5) < 0.03 \
				and absf(float(g1.haz_cfg["alto_solido"]) - (mano.y - suelo + HazGasJuego.ALTO_SOBRE_MANO_M)) < 0.03
	_ok("22 HazGasJuego.haz() contra la roca: alcance 0,95 m, reacción de pilar pequeño, el chorro alargado hasta la roca y el dominio a su alto", bien1,
		("alcance %.2f m · reacción %.2f · dist %.2f m (cara a %.2f) · alto %.2f m" % [g1.alcance_objeto, g1.reaccion, d_roca, cara.x - mano.x, float(g1.haz_cfg["alto_solido"])]) if g1 != null else "sin gas")
	for _i in range(3):
		await process_frame
	gj.queue_free()
	roca.free()
	await process_frame
	await physics_frame
	HazGasJuego.olvidar_medidas()
	var gj2: HazGasJuego = HazGasJuego.conectar(_raiz)
	var g2: HazGas = gj2.haz(_hechizo(Dano.MEDIA), hz, suelo, 1.0)
	_ok("23 HazGasJuego.haz() contra la casilla sin nada que medir: pilar de casilla entera, el chorro hasta la cara y la columna de siempre",
		g2 != null and absf(g2.alcance_objeto - (cas * 0.5 + HazGasJuego.ALCANCE_MARGEN_M)) < 0.03 and absf(float(g2.haz_cfg["dist"]) - (cara.x - mano.x)) < 0.03
		and absf(float(g2.haz_cfg["alto_solido"]) - HazGasJuego.ALTO_BLOQUEADA_CAS * cas) < 0.03,
		("alcance %.2f m · reacción %.2f · dist %.2f m · alto %.2f m" % [g2.alcance_objeto, g2.reaccion, float(g2.haz_cfg["dist"]), float(g2.haz_cfg["alto_solido"])]) if g2 != null else "sin gas")
	for _i in range(3):
		await process_frame
	gj2.queue_free()
	await process_frame
	HazGasJuego.olvidar_medidas()
	Terreno3D.olvidar_datos()


## Un haz de 3 ᛁ (k = 0,7) hacia +X contra un muro de 3 casillas a 3 casillas de la mano, con esta reacción. Devuelve en metros {vol, ancho, alto, grosor, chorro}.
## `obst`: «muro» (3 casillas), «columna» (una casilla entera de 1,5 de alto: lo que veía el gas en una roca) o «roca» (su caja real: 1,4 × 1,3 × 1,4 m centrada en
## la casilla, con el chorro alargado hasta tocarla, como hace HazGasJuego). `alcance` (m): el de la masa por el tamaño del objeto (0 = sin límite).
func _medir(elemento: String, reaccion: float, obst: String = "muro", alcance: float = 0.0) -> Dictionary:
	var k: float = lerpf(HazGas.ESCALA_BASE, HazGas.ESCALA_MAX, 2.0 / float(Hechizo.MAX_GLIFOS - 1))
	var largo: float = 6.0 * CAS
	var cara: float = 3.0 * CAS                    # donde la lógica para el haz: la cara de la casilla
	var dist: float = cara + ((CAS - 1.4) * 0.5 if obst == "roca" else 0.0)
	var mano: Vector3 = Vector3(-4.0, 0.9, 0.0)
	var g := HazGas.new()
	g.modo_juego = true
	g.toon = true
	g.elemento = elemento
	g.haz_cfg = {"largo": largo, "ancho": 0.35 * CAS * 0.5 * k, "alto": mano.y, "juego": true, "tam": CAS * 0.5, "escala": k, "obstaculo": "campo", "dist": dist,
		"alto_solido": 1.3 if obst == "roca" else 1.5 * CAS, "reaccion": reaccion, "alcance": alcance}
	_raiz.add_child(g)
	if not g.listo():
		g.queue_free()
		return {}
	g.colocar(mano, Vector3.RIGHT, 0.0)
	var prims := PackedFloat32Array()
	var inv: Transform3D = g.global_transform.affine_inverse()
	if obst == "roca":
		HazGasJuego._caja(prims, inv, Vector3(mano.x + cara + CAS * 0.5, 0.65 - CAS * 0.5, 0.0), Vector3(0.7, 0.65 + CAS * 0.5, 0.7), Vector3.RIGHT, Vector3.BACK)
	else:
		for j in (range(-1, 2) if obst == "muro" else [0]):
			HazGasJuego._caja(prims, inv, Vector3(mano.x + cara + CAS * 0.5, 0.75 * CAS - CAS * 0.5, float(j) * CAS), Vector3(CAS * 0.5, 0.75 * CAS + CAS * 0.5, CAS * 0.5), Vector3.RIGHT, Vector3.BACK)
	g.prims_dom = prims
	g.rehacer_solido()
	g.chorro(true)
	var tope: int = 0
	while g.frame < PASOS and tope < 6000:
		await process_frame
		tope += 1
	g.pausa = true
	await process_frame
	await process_frame
	var s: HazGasSolver = g.solver
	var datos: PackedByteArray = s.leer(s.gas[0])
	var res: Vector3i = s.res
	var lo: Vector3 = g.mundo_lo
	var mu: float = g.metros_por_unidad
	var h: float = g.mundo_tam.x / float(res.x)
	var noz: Vector3 = g.params["nozzle"]
	var x_tope: float = noz.x - dist / mu          # en el dominio el chorro va hacia -x
	var fuego: bool = elemento == "fuego"
	var zmin: float = INF
	var zmax: float = -INF
	var zmin_c: float = INF
	var zmax_c: float = -INF
	var ymax: float = 0.0
	var celdas: int = 0
	var chorro: float = 0.0
	for iz in res.z:
		for iy in res.y:
			var base: int = (iz * res.y + iy) * res.x * 8
			for ix in res.x:
				var o: int = base + ix * 8
				var t: float = datos.decode_half(o)
				var x: float = lo.x + (float(ix) + 0.5) * h
				var z: float = lo.z + (float(iz) + 0.5) * h
				var av: float = (noz.x - x) * mu / dist      # 0 en la mano, 1 en la cara del muro
				var al_eje: float = Vector2(lo.y + (float(iy) + 0.5) * h - noz.y, z - noz.z).length() * mu
				if av > 0.2 and av < 0.5 and al_eje < R_CHORRO:
					chorro += t
					if t > UMBRAL:
						zmin_c = minf(zmin_c, z)
						zmax_c = maxf(zmax_c, z)
				var v: float = t + (0.5 * datos.decode_half(o + 6) if fuego else 0.0)
				if v <= UMBRAL or absf(x - x_tope) * mu > 2.0 * CAS or al_eje < R_MASA:
					continue                          # la masa del choque: lo que está a menos de 2 casillas de la cara y fuera de la columna del chorro
				celdas += 1
				zmin = minf(zmin, z)
				zmax = maxf(zmax, z)
				ymax = maxf(ymax, lo.y + (float(iy) + 0.5) * h)
	g.queue_free()
	await process_frame
	await process_frame
	var m: Dictionary = {"vol": float(celdas) * pow(h * mu, 3.0), "ancho": maxf(zmax - zmin, 0.0) * mu if celdas > 0 else 0.0, "alto": ymax * mu,
		"grosor": maxf(zmax_c - zmin_c, 0.0) * mu if zmax_c > zmin_c else h * mu, "chorro": chorro}
	print("      %s · %s%s · reacción %.2f: masa %.2f m³, ancho %.2f m, alto %.2f m · chorro: grosor %.2f m" % [elemento, obst, (" · alcance %.2f m" % alcance) if alcance > 0.0 else "", reaccion, m["vol"], m["ancho"], m["alto"], m["grosor"]])
	return m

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
	_tabla()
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
	Terreno3D.fijar_altura(Vector2i(4, 6), 0)
	Terreno3D.fijar_altura(Vector2i(6, 6), 0)
	Terreno3D.olvidar_datos()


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
	_raiz.queue_free()


## Un haz de 3 ᛁ (k = 0,7) hacia +X contra un muro de 3 casillas a 3 casillas de la mano, con esta reacción. Devuelve en metros {vol, ancho, alto, grosor, chorro}.
func _medir(elemento: String, reaccion: float) -> Dictionary:
	var k: float = lerpf(HazGas.ESCALA_BASE, HazGas.ESCALA_MAX, 2.0 / float(Hechizo.MAX_GLIFOS - 1))
	var largo: float = 6.0 * CAS
	var dist: float = 3.0 * CAS
	var mano: Vector3 = Vector3(-4.0, 0.9, 0.0)
	var g := HazGas.new()
	g.modo_juego = true
	g.toon = true
	g.elemento = elemento
	g.haz_cfg = {"largo": largo, "ancho": 0.35 * CAS * 0.5 * k, "alto": mano.y, "juego": true, "tam": CAS * 0.5, "escala": k, "obstaculo": "campo", "dist": dist,
		"alto_solido": 1.5 * CAS, "reaccion": reaccion}
	_raiz.add_child(g)
	if not g.listo():
		g.queue_free()
		return {}
	g.colocar(mano, Vector3.RIGHT, 0.0)
	var prims := PackedFloat32Array()
	var inv: Transform3D = g.global_transform.affine_inverse()
	for j in range(-1, 2):
		HazGasJuego._caja(prims, inv, Vector3(mano.x + dist + CAS * 0.5, 0.75 * CAS - CAS * 0.5, float(j) * CAS), Vector3(CAS * 0.5, 0.75 * CAS + CAS * 0.5, CAS * 0.5), Vector3.RIGHT, Vector3.BACK)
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
	print("      %s · reacción %.2f: masa %.2f m³, ancho %.2f m, alto %.2f m · chorro: grosor %.2f m" % [elemento, reaccion, m["vol"], m["ancho"], m["alto"], m["grosor"]])
	return m

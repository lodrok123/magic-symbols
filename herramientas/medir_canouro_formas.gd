extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · QUÉ FORMA VALE EN LA CUEVA DEL CANOURO. Pablo no quiere formas dominantes ni soluciones forzadas: antes de tocar el combate se MIDE, con cada forma por separado
## (toque, flecha, haz, muro, pulso y las combinaciones de glifos que se tienen), en el motor y con el libro real:
##   A · ¿alcanza la antorcha de la orilla de fuera desde la orilla de dentro? (fase 2: ahí se abre la ventana). Desde la casilla de dentro más cercana a cada antorcha; y, para
##       la antorcha norte, hasta qué distancia sigue llegando.
##   B · ¿cuánto daño hace sobre el Canouro caído, y a qué distancia? (con el daño por lanzamiento se saca cuántos hacen falta por fase).
##   C · ¿rompe el velo en la embestida de la fase 3 (muro de fuego en su carrera)?
## No opina: imprime «MEDIDA …» y un resumen. Se corre así (de una en una, con el turno):
##   python turno.py medir_a 1500 -- --fixed-fps 30 --script res://herramientas/medir_canouro_formas.gd -- A
## Argumento: A, B o C (por defecto A). Con `R` (cuarto) mide la fase 2 con el cuerpo del jefe delante de la antorcha, si el guion tiene `tapa`.

const ESCENA: String = "res://escenas/CuevaCanouro.tscn"
const Guion = preload("res://escenas/canouro_encuentro.gd")
const VaporRio = preload("res://mundo/vapor_material_3d.gd")
const P = Guion.Paso
## Los glifos que se tienen en el Canouro (la ruta: flecha, haz, muro, pulso de Terra Fina; rebote del Bosque 01; buscar del Bosque 02). `suelo` y `carga` no entran: se pueden haber dejado atrás.
const GLIFOS_RUTA: PackedStringArray = ["flecha", "haz", "muro", "raido", "rebote", "buscar"]
## nombre → [glifos del hechizo, sostenido]. Un glifo repetido son dos huecos con el mismo (haz más largo, muro más ancho).
const FORMAS: Array = [
	["toque", [], false],
	["flecha", ["flecha"], false],
	["flecha+rebote", ["flecha", "rebote"], false],
	["flecha+buscar", ["flecha", "buscar"], false],
	["haz", ["linea_x"], false],
	["haz x2", ["linea_x", "linea_x"], false],
	["haz sostenido", ["linea_x"], true],
	["haz+flecha", ["linea_x", "flecha"], false],
	["muro", ["linea_z"], false],
	["muro x3", ["linea_z", "linea_z", "linea_z"], false],
	["muro+flecha", ["linea_z", "flecha"], false],
	["pulso", ["raido"], false],
	["pulso+flecha", ["raido", "flecha"], false],
]
## En B y C solo las formas distintas (las combinaciones con flecha ya se midieron en A).
const REDUCIDAS: PackedStringArray = ["toque", "flecha", "haz", "haz sostenido", "muro", "muro x3", "pulso", "muro+flecha"]
const T_OBSERVA_S: float = 3.0
const T_VAPOR_MAX_S: float = 14.0

var g: Node = null
var c: Combate3D = null
var _fila: Array = []        ## líneas de la tabla (se repiten al final)


func _escenario() -> void:
	kit_de_pruebas = false
	seed(11)
	var modo: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "A"
	load("res://escenas/canouro_ruta.gd").ESPECIALES = false      # 01/01/2027: se mide el daño de cada forma; los ataques especiales y su suelo de vida lo falsearían
	await cargar(ESCENA, false)
	g = maqueta.get_node("CanouroJefe")
	Repertoire.activate_all()                    # todos los glifos: la medida es de la mecánica; la ruta real tiene flecha, haz, muro, pulso, rebote y buscar (GLIFOS_RUTA)
	Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 6)
	jugador.set("vida", 9999.0)
	g.guarida.omitir = true
	var n: int = 0
	while (g.jefe == null or g.guarida.entrada) and n < 1500:
		await avanzar(1)
		n += 1
	c = g.jefe
	_ok("0 el jefe sale y acaba la entrada", c != null and not g.guarida.entrada, "%d fotogramas" % n)
	if c == null:
		return
	await _a_fase_2()
	match modo:
		"A": await _tabla_a()
		"B": await _tabla_b()
		"C": await _tabla_c()
	print("---- RESUMEN %s ----" % modo)
	for l in _fila:
		print(l)


func _linea(s: String) -> void:
	_fila.append(s)
	print("MEDIDA " + s)


## Fase 1 → fase 2 como en prueba_canouro_completo: el jefe junto a una antorcha de dentro pierde el velo y se le baja la vida hasta el umbral.
func _a_fase_2() -> void:
	c.position = g._pos(Vector2i(7, 6))
	await avanzar_s(0.3)
	c.receive_damage(999)
	await avanzar_s(0.5)
	_ok("0 fase 2 (vida %.0f)" % c.health, g.fase == 2, str([g.fase, c.health]))
	_aparcar_jefe(Vector2i(9, 12))


## El jefe quieto en `celda`, cegado (sin ataques) hasta nueva orden: ya no salta ni embiste mientras se mide.
func _aparcar_jefe(celda: Vector2i) -> void:
	g._cancelar()
	g._estado(P.CEGADO, 99999.0)
	c.position = g._pos(celda)
	c.quieto = true


func _libre_de_estado() -> void:
	for z in lanzador._zonas_v2.duplicate() + lanzador.zonas_cruce.duplicate():
		if is_instance_valid(z):
			(z as Node).free()
	lanzador._haz_sost = {}
	for r in g.exteriores:
		r.apagar_llama()
	g._encendidas.clear()


## Espera a que no quede vapor de rio vivo (una nube de la tirada anterior cambiaría la siguiente).
func _esperar_sin_vapor() -> float:
	var t0: float = reloj.t
	while reloj.t - t0 < T_VAPOR_MAX_S:
		var vivo: bool = false
		for v in VaporRio.vivas:
			if is_instance_valid(v) and not v.is_queued_for_deletion():
				vivo = true
		if not vivo:
			break
		await process_frame
	return reloj.t - t0


## Compone el hechizo en la página 0 y lo lanza desde el jugador hacia `dir`. Devuelve si salió.
func _lanzar(glifos: Array, sostenido: bool, dir: Vector3) -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for s in glifos:
		lanzador.place_sigil(String(s))
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = lanzador.tinta.maxima
	var d := Vector3(dir.x, 0.0, dir.z).normalized()
	var previos: Dictionary = lanzador.cambios_hechizo.duplicate()
	if not previos.has("gravedad"):
		lanzador.cambios_hechizo = previos.duplicate()
		lanzador.cambios_hechizo["gravedad"] = 0.0
	var salio: bool = false
	if sostenido:
		lanzador.cast_page(0)
		if lanzador.modo_lanzar:
			var datos: Dictionary = lanzador._preparado
			datos["haz_sostenible"] = true
			lanzador._salir_modo(true)
			lanzador._preparado = {}
			salio = lanzador.lanzar_ahora(datos, jugador.position, d)
			if salio:
				var k: int = 0
				while lanzador._haz_sost.is_empty() and k < 30:
					await process_frame
					k += 1
				salio = not lanzador._haz_sost.is_empty() and lanzador._empezar_haz_sostenido()
	else:
		salio = lanzador.lanzar_pagina_ya(0, jugador.position, d)
	lanzador.cambios_hechizo = previos
	return salio


# ---------------------------------------------------------------------------------------------------------------- A · antorchas
## La casilla de dentro (en la elipse, sin agua ni antorcha de dentro) más cercana a la antorcha de fuera.
func _orilla_de_dentro(i: int) -> Vector2i:
	var meta: Vector3 = g.exteriores[i].global_position
	var mejor: Vector2i = Vector2i(-1, -1)
	var mejor_d: float = INF
	for x in 19:
		for y in 17:
			var cel: Vector2i = Vector2i(x, y)
			if Terreno3D.es_agua(cel) or Terreno3D.letra_de(cel) == "#" or Guion.INTERIOR.has(cel) or Guion.ORILLA.has(cel):
				continue
			if not g._dentro(Terreno3D.centro_de(cel, Terreno3D.y_pies(cel))):
				continue
			var d: float = Vector2(Terreno3D.centro_de(cel).x - meta.x, Terreno3D.centro_de(cel).z - meta.z).length()
			if d < mejor_d:
				mejor_d = d
				mejor = cel
	return mejor


## ¿Enciende la antorcha `i` esta forma lanzada desde `desde`? Devuelve {salio, enciende, t (s hasta encender), vapor}.
func _a_antorcha(i: int, forma: Array, desde: Vector2i) -> Dictionary:
	_libre_de_estado()
	var vapor_t: float = await _esperar_sin_vapor()
	var r: Reactivo3D = g.exteriores[i]
	var opuesto: Vector3 = g._pos(Guion.CENTRO) + (g._pos(Guion.CENTRO) - r.global_position) * 0.45
	c.position = opuesto
	colocar_jugador(desde)
	await avanzar(4)
	var dir: Vector3 = r.global_position - jugador.position
	var salio: bool = await _lanzar(forma[1], bool(forma[2]), dir)
	var t0: float = reloj.t
	var t_enciende: float = -1.0
	while reloj.t - t0 < T_OBSERVA_S + (3.0 if bool(forma[2]) else 0.0):
		await process_frame
		if t_enciende < 0.0 and g._encendidas.has(r):
			t_enciende = reloj.t - t0
	return {"salio": salio, "enciende": t_enciende >= 0.0, "t": snappedf(t_enciende, 0.01), "vapor": snappedf(vapor_t, 0.1)}


func _tabla_a() -> void:
	for f in FORMAS:
		var texto: String = ""
		var total: int = 0
		for i in g.exteriores.size():
			var orilla: Vector2i = _orilla_de_dentro(i)
			var res: Dictionary = await _a_antorcha(i, f, orilla)
			if bool(res["enciende"]):
				total += 1
			var d_cas: float = Vector2(Terreno3D.centro_de(orilla).x - g.exteriores[i].global_position.x, Terreno3D.centro_de(orilla).z - g.exteriores[i].global_position.z).length() / Terreno3D.casilla
			texto += " | #%d %s→%s %.1fc %s" % [i, orilla, "SI" if bool(res["enciende"]) else ("no" if bool(res["salio"]) else "NOSALE"), d_cas, ("%.2fs" % float(res["t"])) if bool(res["enciende"]) else "-"]
		_linea("A %-14s enciende %d/7%s" % [String(f[0]), total, texto])
	# Hasta qué distancia llega cada forma a la antorcha norte (índice 3, casilla (9,1)): se retrocede de casilla en casilla hacia el centro.
	var norte: int = 3
	var origen: Vector2i = Guion.ORILLA[norte]
	for f in FORMAS:
		var alcance: String = ""
		var ultimo_ok: int = -1
		for paso in 7:
			var cel: Vector2i = Vector2i(origen.x, origen.y + 3 + paso)       # (9,4) es la orilla de dentro; luego (9,5)…(9,10)
			if Terreno3D.es_agua(cel) or not g._dentro(Terreno3D.centro_de(cel, Terreno3D.y_pies(cel))):
				continue
			var res: Dictionary = await _a_antorcha(norte, f, cel)
			alcance += " %d:%s" % [cel.y, "SI" if bool(res["enciende"]) else "no"]
			if bool(res["enciende"]):
				ultimo_ok = cel.y
		_linea("A-alcance %-14s antorcha (9,1) desde y=4..10:%s  (la más lejana que enciende: y=%d)" % [String(f[0]), alcance, ultimo_ok])


# ---------------------------------------------------------------------------------------------------------------- B · daño
## Daño del lanzamiento sobre el jefe caído (expuesto) a `d` casillas, en 3 s de observación (el haz sostenido, 5).
func _dano(forma: Array, d_cas: int) -> Dictionary:
	_libre_de_estado()
	await _esperar_sin_vapor()
	var centro: Vector2i = Guion.CENTRO
	c.position = g._pos(centro)
	c.health = 112.0
	g._exponer(99999.0)
	g._estado(P.CAIDO, 99999.0)
	colocar_jugador(Vector2i(centro.x + d_cas, centro.y))
	await avanzar(3)
	var antes: float = c.health
	var dir: Vector3 = c.position - jugador.position
	var salio: bool = await _lanzar(forma[1], bool(forma[2]), dir)
	var t0: float = reloj.t
	var maxima: float = 5.0 if bool(forma[2]) else 3.0
	while reloj.t - t0 < maxima:
		await process_frame
	return {"salio": salio, "dano": snappedf(antes - c.health, 0.1)}


func _tabla_b() -> void:
	for f in FORMAS:
		if not REDUCIDAS.has(String(f[0])):
			continue
		var texto: String = ""
		for d in [1, 3, 5]:
			var res: Dictionary = await _dano(f, d)
			texto += " | %dc: %s" % [d, ("%.1f" % float(res["dano"])) if bool(res["salio"]) else "NOSALE"]
		_linea("B %-14s daño al jefe caído (vida 112, umbral 56)%s" % [String(f[0]), texto])


# ---------------------------------------------------------------------------------------------------------------- C · fase 3
## Fase 3: la embestida, con la jugadora en el centro y el hechizo lanzado al jefe en cuanto fija el rumbo. ¿Rompe el velo (impacto_muro) o la jugadora recibe el golpe?
func _a_fase_3() -> void:
	g._cancelar()
	g.fase = 3
	g._panorama.clear()
	(c as Guion.Bestia).dirigido = true
	(c as Guion.Bestia).minimo = 0.0
	c.quieto = false
	c.health = 56.0
	c.position = g._pos(Vector2i(9, 3))
	g._alejar()


func _tabla_c() -> void:
	await _a_fase_3()
	for f in FORMAS:
		if not REDUCIDAS.has(String(f[0])):
			continue
		_libre_de_estado()
		await _esperar_sin_vapor()
		c.health = 56.0
		g.cuenta.erase("impacto_muro")
		g._alejar()
		colocar_jugador(Guion.CENTRO)
		jugador.set("vida", 9999.0)
		var vida0: float = float(jugador.get("vida"))
		var limite: float = reloj.t + 14.0
		while reloj.t < limite and g.paso != P.FIJA_CARGA:
			colocar_jugador(Guion.CENTRO)
			await process_frame
		if g.paso != P.FIJA_CARGA:
			_linea("C %-14s no llegó la embestida (paso %s)" % [String(f[0]), P.keys()[g.paso]])
			continue
		await avanzar_s(0.2)
		var dir: Vector3 = c.position - jugador.position
		var salio: bool = await _lanzar(f[1], bool(f[2]), dir)
		var vida_antes: float = float(jugador.get("vida"))
		var vida_boss: float = c.health
		var t0: float = reloj.t
		while reloj.t - t0 < 4.0 and int(g.cuenta.get("impacto_muro", 0)) == 0:
			await process_frame
		var rompe: bool = int(g.cuenta.get("impacto_muro", 0)) > 0
		_linea("C %-14s %s · rompe el velo: %s · daño recibido por ella: %.0f · vida jefe %.1f→%.1f" % [String(f[0]), "salió" if salio else "NOSALE", "SI" if rompe else "no", vida_antes - float(jugador.get("vida")), vida_boss, c.health])
		await avanzar_s(1.0)

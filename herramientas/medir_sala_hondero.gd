extends "res://herramientas/escenario_base.gd"
## MEDIDA de una sala de enemigos con un goblin hondero (29/12/2026): de cuántas maneras cae y si alguna domina. Exporta la plantilla a un nivel temporal (cámara A), la juega y lo borra.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_sala_hondero.gd -- sala=base forma=rebote
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 medir_sala_hondero -Extra "sala=base forma=rebote"
## `sala=<id>` = herramientas/generador_mapas/catalogo/<id>.txt · `sala=base` = la de serie del editor (`Paleta.base_hondero`), sin guardarla.
## `forma=` (una por proceso):
##   recta           Flecha sola y Haz solo a cada puesto, desde todas las casillas a las que ella llega andando. Lo sano: no le dan tras la cobertura.
##   rebote          Flecha+Rebote y Haz+Rebote a cada puesto: casillas con ángulo y la ventana más ancha, confirmada grado a grado. Admite `puesto=N` (0, 1…).
##   buscar          Flecha+Buscar con él parado y corriendo entre cada par de puestos, contra la flecha recta apuntada donde está.
##   quemar          Quemar un seto: cuántos caen, qué puestos dejan de valer, si ella entra andando a su pasillo y le da una flecha recta.
##   partida_rebote · partida_buscar · partida_quemar    Partida automática hasta matarlo, con la tinta del juego.
##   presion         Desde qué casillas él no llega a tirar, y cuántas piedras le dan quieta en la entrada en 20 s.
## «mira» = `HechizoVivo.prever` (la previsión del juego); «de verdad» = lanzamiento que sale y quita vida. Ángulos: 0 = +X (derecha), 270 = hacia el fondo.
## Solo se mide al hondero: los demás enemigos (de la sala y del mapa de prueba) se quitan. La jugadora se mide en el CENTRO de cada casilla.
## Las líneas OK/FALLO son de la herramienta; las medidas van en líneas `MEDIDA`. Tarda de 1,5 a 7 min por forma: en segundo plano y con `-Segundos 600`.
## Los segundos de las partidas dependen de cómo anda el autómata: valen para ordenar las soluciones, no como lo que tardará una persona.

const Paleta = preload("res://herramientas/generador_mapas/paleta_salas.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Hondero = preload("res://enemigos/hondero_ia.gd")

const FPS: float = 30.0
const ALTO_FLECHA: float = 0.405          ## a lo que sale de la mano la flecha recta
const ALTO_REBOTE: float = 0.9            ## `ALTURA_MANO`: la de rebote y la de buscar
const ESPERAS: Array = [0.0, 0.4, 0.8, 1.2]
const TOPE_PARTIDA: float = 150.0
const FORMAS: Array[String] = ["recta", "rebote", "buscar", "quemar", "partida_rebote", "partida_buscar", "partida_quemar", "presion"]

var NIVEL: String = "TmpMedirHondero%d" % OS.get_process_id()
var g: Combate3D = null
var ia: Node = null
var _sala: String = ""
var _forma: String = ""
var _solo_puesto: int = -1
var _desfase: Vector2i = Vector2i.ZERO      ## casilla de la plantilla -> casilla del mapa
var _tam: Vector2i = Vector2i.ZERO
var _sitio: Vector2i = Vector2i.ZERO        ## la casilla del hondero medido
var _puestos: Array[Vector2i] = []
var _setos: Array[Vector2i] = []
var _cerradas: Array[Vector2i] = []         ## las casillas cerradas al cargar (para saber si un tiro ha estropeado la sala)
var _celdas: Array[Vector2i] = []           ## a las que ella llega andando
var _entrada: Vector2i = Vector2i.ZERO
var _lanzado_bien: bool = false
var _vuelo: float = 0.0                    ## s que tardó en darle el último tiro de verdad que le dio
var _recargas: int = 0


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		var s: String = String(a)
		if s.begins_with("sala="):
			_sala = s.get_slice("=", 1)
		elif s.begins_with("forma="):
			_forma = s.get_slice("=", 1)
		elif s.begins_with("puesto="):
			_solo_puesto = int(s.get_slice("=", 1))
	if _sala == "" or not FORMAS.has(_forma):
		_ok("argumentos", false, "faltan `sala=<id>|base` y `forma=%s`" % "|".join(PackedStringArray(FORMAS)))
		return
	Partida.carpeta = "user://medir_hondero_%d" % OS.get_process_id()     # que no pise el autoguardado de Pablo
	root.size = Vector2i(1600, 900)                                        # sin ventana el lienzo sale cuadrado y la cámara encuadraría otra cosa
	var t0: int = Time.get_ticks_msec()
	if _exportar():
		await _medir()
	_borrar_nivel()
	print("MEDIDA tiempo de pared: %.0f s · recargas de la sala por tiros que la estropearon: %d" % [(Time.get_ticks_msec() - t0) / 1000.0, _recargas])


func _medir() -> void:
	if not await _cargar_sala(true):
		return
	match _forma:
		"recta": await _forma_recta()
		"rebote": await _forma_rebote()
		"buscar": await _forma_buscar()
		"quemar": await _forma_quemar()
		"partida_rebote": await _partida_rebote()
		"partida_buscar": await _partida_buscar()
		"partida_quemar": await _partida_quemar()
		"presion": await _forma_presion()


# --- La sala ------------------------------------------------------------------------------------------------------------

func _exportar() -> bool:
	var texto: String = ""
	if _sala == "base":
		texto = Paleta.base_hondero("sala_hondero_1")
	else:
		var ruta: String = Catalogo.CARPETA + _sala + ".txt"
		if not FileAccess.file_exists(ruta):
			_ok("la sala existe", false, "no hay %s (¿sin guardar en el editor? `sala=base` mide la de serie)" % ruta)
			return false
		texto = FileAccess.get_file_as_string(ruta)
	var hs: Array = Paleta.honderos(texto)
	if hs.is_empty():
		_ok("la sala tiene un hondero", false, "ninguna pieza `hondero` en «%s»" % _sala)
		return false
	_tam = Paleta.tam(texto)
	var m: Dictionary = Generador.new().mapa_de_plantilla("sala_hondero_1" if _sala == "base" else _sala, {"texto": texto, "estilo": Paleta.estilo_de(texto)})
	var error: String = String((m.get("plantilla", {}) as Dictionary).get("error", ""))
	if error != "":
		_ok("la sala se exporta", false, error)
		return false
	var c0: Vector2i = hs[0]["c"]
	var hallado: bool = false
	for o in m["objetos"]:
		if String(o["tipo"]) == "hondero" and not hallado:
			_sitio = o["c"]
			hallado = true
	if not hallado:
		_ok("la sala se exporta", false, "el mapa generado no tiene hondero")
		return false
	_desfase = _sitio - c0
	for y in range(_tam.y):
		for x in range(_tam.x):
			if Paleta.letra_en(texto, Vector2i(x, y)) == "z":
				_setos.append(Vector2i(x, y) + _desfase)
	var par: Dictionary = (m["parametros"] as Dictionary).duplicate(true)
	par["nombre"] = NIVEL
	par["camara_a"] = true
	m["parametros"] = par
	var res: Dictionary = Exportador.exportar(m)
	_ok("la sala se exporta", bool(res["ok"]), str(res.get("error", "")))
	var otros: Array = []
	for p in Paleta.piezas(texto):
		var tipo: String = String(p["tipo"])
		if (Paleta.CUENTA_EL_VIGIA.has(tipo) or tipo == "verraco") and not (tipo == "hondero" and p["c"] == c0):
			otros.append("%s en %s" % [tipo, p["c"]])
	for y in range(_tam.y):
		for x in range(_tam.x):
			var ch: String = Paleta.letra_en(texto, Vector2i(x, y))
			if ch == "W" or ch == "A":
				otros.append("%s en (%d, %d)" % ["guerrero" if ch == "W" else "arquero", x, y])
	print("MEDIDA sala %s · %d×%d · setos %d · casilla de plantilla + %s = casilla del mapa · otros enemigos de la sala que se quitan: %d %s" % [_sala, _tam.x, _tam.y, _setos.size(), _desfase, otros.size(), str(otros)])
	return bool(res["ok"])


func _borrar_nivel() -> void:
	for carpeta in [[Exportador.DIR_MAPAS, NIVEL], [Exportador.DIR_ESCENAS, "Prueba" + NIVEL]]:
		var d: DirAccess = DirAccess.open(String(carpeta[0]))
		if d == null:
			continue
		for f in d.get_files():
			if f.begins_with(String(carpeta[1]) + "."):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(String(carpeta[0]) + f))


## Carga (o vuelve a cargar de cero) el nivel temporal y deja solo al hondero, quieto.
func _cargar_sala(primera: bool = false) -> bool:
	if maqueta != null:
		root.remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
		await avanzar(3)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(Exportador.ruta_escena(NIVEL), true)
	if lanzador == null:
		return false
	g = null
	var quitados: int = 0
	for n in get_nodes_in_group("combate3d"):
		var c := n as Combate3D
		if c.muerto or c.is_queued_for_deletion():
			continue
		if c.has_node("HonderoIA") and Terreno3D.celda_de(c.position) == _sitio:
			g = c
		else:
			c.queue_free()
			quitados += 1
	if primera:
		_ok("nace el hondero", g != null)
	if g == null:
		return false
	ia = g.get_node("HonderoIA")
	g.quieto = true
	_puestos.clear()
	for p in ia.puestos:
		_puestos.append(p)
	await avanzar(10)
	_cerradas.clear()
	for y in range(_tam.y):
		for x in range(_tam.x):
			var c: Vector2i = Vector2i(x, y) + _desfase
			if Terreno3D.bloqueada(c):
				_cerradas.append(c)
	_buscar_celdas()
	if primera:
		print("MEDIDA puestos (mapa) %s, con cobertura %s · ella llega a %d casillas desde la entrada %s · enemigos quitados del mapa: %d" % [str(_puestos), str(_puestos.map(func(p: Vector2i) -> bool: return ia.cubierto(p))), _celdas.size(), _entrada, quitados])
	return true


func _libre(c: Vector2i, desde: Vector2i) -> bool:
	var r := Rect2i(_desfase, _tam)
	return r.has_point(c) and Terreno3D.en_mapa(c) and not Terreno3D.bloqueada(c) and not Terreno3D.bajas.has(c) and Terreno3D.pisable(c, Terreno3D.altura_en(desde), true, 3, false, false)


## Búsqueda por casillas desde `desde`: casilla -> la anterior en el camino.
func _arbol(desde: Array) -> Dictionary:
	var vistos: Dictionary = {}
	var cola: Array = []
	for c in desde:
		vistos[c] = c
		cola.append(c)
	var i: int = 0
	while i < cola.size():
		var c: Vector2i = cola[i]
		i += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var v: Vector2i = c + d
			if not vistos.has(v) and _libre(v, c):
				vistos[v] = c
				cola.append(v)
	return vistos


## Las casillas a las que llega andando desde la entrada (la fila de abajo de la plantilla).
func _buscar_celdas() -> void:
	var fila: int = _desfase.y + _tam.y - 1
	var puertas: Array = []
	for x in range(_desfase.x, _desfase.x + _tam.x):
		var c := Vector2i(x, fila)
		if _libre(c, c):
			puertas.append(c)
	_celdas.clear()
	for c in _arbol(puertas).keys():
		_celdas.append(c)
	_celdas.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var medio: float = _desfase.x + (_tam.x - 1) / 2.0
	for c in puertas:
		if c == puertas[0] or absf(c.x - medio) < absf(_entrada.x - medio):
			_entrada = c


func _sala_intacta() -> bool:
	for c in _cerradas:
		if not Terreno3D.bloqueada(c):
			return false
	for n in get_nodes_in_group("reactivo3d"):
		if n.has_method("esta_ardiendo") and n.esta_ardiendo():
			return false
	return true


func _quitar_fuegos() -> void:
	for z in lanzador._zonas_v2 + lanzador.zonas_cruce:
		if is_instance_valid(z):
			z.queue_free()
	lanzador._zonas_v2.clear()
	lanzador.zonas_cruce.clear()


## Él entero, parado y quieto en `p`; ella en `c`. Si un tiro anterior quemó algo de la sala, se carga de nuevo.
func _poner(p: Vector2i, c: Vector2i, s: float = 0.2, conservar: bool = false) -> void:
	if not conservar and (not _sala_intacta() or g == null or not is_instance_valid(g) or g.muerto):
		_recargas += 1
		var tinta_antes: bool = lanzador.tinta != null
		await _cargar_sala()
		if not tinta_antes:
			lanzador.tinta = null
	ia._quitar_aviso()
	ia.fase = Hondero.Fase.ESPERA
	ia._t = 0.3
	ia.tiros = 0
	ia._golpeado = false
	ia.puesto = p
	ia.anterior = Vector2i(-99, -99)
	ia.destino = p
	g.quieto = true
	_entero(p)
	_quitar_fuegos()
	colocar_jugador(c)
	await avanzar(maxi(2, int(s * FPS)))
	_quitar_fuegos()
	_entero(p)
	colocar_jugador(c)
	jugador.vida = 1000.0


func _entero(p: Vector2i) -> void:
	g.position = _centro(p)
	g.health = Hondero.VIDA
	ia._vida_antes = Hondero.VIDA
	g.quemando = 0.0
	g.congelado = 0.0
	g.interrupcion = 0.0
	g.stun_timer = 0.0
	g._empuje = Vector3.ZERO
	g._t_anim = 0.0


func _centro(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


# --- La mira y los tiros ------------------------------------------------------------------------------------------------

func _datos(sellos: Array) -> Dictionary:
	var runa: RuneData = load("res://nucleo/fire_rune.tres") as RuneData
	var calidades: Array = []
	for i in range(sellos.size()):
		calidades.append(1.0)
	var d: Dictionary = Lanzador3D.receta_de_ficha({"element": Runes.Type.NONE, "element_q": 1.0, "components": [{"direction": Vector2.RIGHT, "sigils": sellos, "quality": calidades}]}, runa)
	d["indice"] = 0
	return d


func _dir(a: float) -> Vector3:
	return Vector3(cos(deg_to_rad(a)), 0.0, sin(deg_to_rad(a)))


func _angulo_a(c: Vector2i, punto: Vector3) -> int:
	var o: Vector3 = _centro(c)
	return posmod(roundi(rad_to_deg(atan2(punto.z - o.z, punto.x - o.x))), 360)


## ¿La mira dice que desde `c` a `a` grados le toca?
func _mira(h: Hechizo, c: Vector2i, a: int, alto: float) -> bool:
	var res: Dictionary = HechizoVivo.prever(h, lanzador, _centro(c) + Vector3(0, alto, 0), _dir(a))
	return (res["golpes"] as Array).any(func(z: Dictionary) -> bool: return z["obj"] == g)


## Los muros lisos en los que puede rebotar hacia él: el de detrás y los de los lados de su puesto. Devuelve dónde apuntar (él y sus reflejos).
func _metas(p: Vector2i) -> Array:
	var s: float = Terreno3D.casilla
	var m: Vector3 = _centro(p)
	var sale: Array = [m]
	for d in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		var c: Vector2i = p
		while Terreno3D.en_mapa(c + d) and not Terreno3D.bloqueada(c + d):
			c += d
		if d == Vector2i.UP:
			sale.append(Vector3(m.x, m.y, 2.0 * c.y * s - m.z))
		else:
			var linea: float = (c.x if d == Vector2i.LEFT else c.x + 1) * s
			sale.append(Vector3(2.0 * linea - m.x, m.y, m.z))
	return sale


## Barre desde `celdas` contra él, parado en `p` (hay que haberlo puesto antes). `paso` > 0 añade una vuelta entera cada `paso` grados; cada acierto se estira grado a grado.
## Devuelve, solo de las casillas con algún acierto: {casilla, angulos, seguidos, desde, hasta}.
func _barrer(p: Vector2i, glifos: Array, alto: float, celdas: Array, reflejos: bool, paso: int, abanico: int = 14) -> Array:
	var h: Hechizo = lanzador.hechizo_de(_datos(glifos))
	var metas: Array = _metas(p) if reflejos else [_centro(p)]
	var sale: Array = []
	for c in celdas:
		colocar_jugador(c)
		var cola: Array = []
		for meta in metas:
			var centro: int = _angulo_a(c, meta)
			for a in range(centro - abanico, centro + abanico + 1):
				cola.append(posmod(a, 360))
		if paso > 0:
			for a in range(0, 360, paso):
				cola.append(a)
		var probados: Dictionary = {}
		var aciertos: Array = []
		var i: int = 0
		while i < cola.size():
			var a: int = cola[i]
			i += 1
			if probados.has(a):
				continue
			probados[a] = true
			if _mira(h, c, a, alto):
				aciertos.append(a)
				cola.append(posmod(a - 1, 360))
				cola.append(posmod(a + 1, 360))
		if aciertos.is_empty():
			continue
		aciertos.sort()
		var r: Dictionary = _racha(aciertos)
		r["casilla"] = c
		r["angulos"] = aciertos
		sale.append(r)
	sale.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["seguidos"] > b["seguidos"])
	return sale


## El tramo más largo de grados seguidos (contando el paso de 359 a 0).
func _racha(angulos: Array) -> Dictionary:
	var hay: Dictionary = {}
	for a in angulos:
		hay[a] = true
	var mejor: Dictionary = {"seguidos": 0, "desde": 0, "hasta": 0}
	for a in angulos:
		if hay.has(posmod(a - 1, 360)) and hay.size() < 360:
			continue
		var n: int = 1
		while n < 360 and hay.has(posmod(a + n, 360)):
			n += 1
		if n > mejor["seguidos"]:
			mejor = {"seguidos": n, "desde": a, "hasta": posmod(a + n - 1, 360)}
	return mejor


func _medio(r: Dictionary) -> int:
	return posmod(int(r["desde"]) + int(r["seguidos"]) / 2, 360)


## Lanza hacia `a` grados y espera: true si le hace daño.
func _disparar(a: float, glifos: Array) -> bool:
	lanzador.cooldown_left[0] = 0.0
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for s in glifos:
		lanzador.place_sigil(s)
	var antes: float = g.health
	if not lanzador.lanzar_pagina_ya(0, jugador.position, _dir(a)):
		_ok("el lanzamiento sale (%s)" % str(glifos), false)
		return false
	if not _lanzado_bien:
		_lanzado_bien = true
		_ok("el lanzamiento sale", true, str(glifos))
	var v: Variant = lanzador._vivo_reciente
	var t0: float = reloj.t
	for k in int(8.0 * FPS):
		if g.health < antes - 0.001:
			_vuelo = reloj.t - t0
			return true
		await process_frame
		if v == null or not is_instance_valid(v) or not v.activo:
			break
	await avanzar(4)
	if g.health < antes - 0.001:
		_vuelo = reloj.t - t0
		return true
	return false


func _tiro(p: Vector2i, c: Vector2i, a: float, glifos: Array, conservar: bool = false) -> bool:
	await _poner(p, c, 0.2, conservar)
	return await _disparar(a, glifos)


## `n` elementos repartidos por la lista.
func _repartidos(lista: Array, n: int) -> Array:
	if lista.size() <= n:
		return lista.duplicate()
	var sale: Array = []
	for i in n:
		sale.append(lista[i * lista.size() / n])
	return sale


func _cuales() -> Array:
	return [_puestos[_solo_puesto]] if _solo_puesto >= 0 and _solo_puesto < _puestos.size() else _puestos.duplicate()


# --- recta --------------------------------------------------------------------------------------------------------------

func _forma_recta() -> void:
	lanzador.tinta = null
	for glifos in [["flecha"], ["haz"]]:
		for p in _cuales():
			await _poner(p, _entrada)
			var alto: float = ALTO_FLECHA if glifos == ["flecha"] else ALTO_REBOTE
			var sale: Array = _barrer(p, glifos, alto, _celdas, false, 0)
			var dadas: Array = []
			var probadas: int = 0
			for r in _repartidos(sale, 8):
				probadas += 1
				if await _tiro(p, r["casilla"], _medio(r), glifos):
					dadas.append("%s a %d°" % [r["casilla"], _medio(r)])
			# Y aunque la mira diga que no, unos tiros apuntándole a él desde casillas repartidas.
			var control: int = 0
			var control_dan: Array = []
			for c in _repartidos(_celdas, 6):
				control += 1
				await _poner(p, c)
				if await _disparar(_angulo_a(c, _centro(p)), glifos):
					control_dan.append("%s" % c)
			print("MEDIDA recta %s puesto %s: mira: %d de %d casillas con ángulo (la mayor ventana %d°) · de verdad: %d de %d de esas le dan %s · control apuntándole: %d de %d le dan %s" % [
				glifos[0], p, sale.size(), _celdas.size(), sale[0]["seguidos"] if not sale.is_empty() else 0, dadas.size(), probadas, str(dadas), control_dan.size(), control, str(control_dan)])


# --- rebote -------------------------------------------------------------------------------------------------------------

func _forma_rebote() -> void:
	lanzador.tinta = null
	for glifos in [["flecha", "rebote"], ["haz", "rebote"]]:
		for p in _cuales():
			var nombre: String = "+".join(PackedStringArray(glifos))
			await _poner(p, _entrada)
			var sale: Array = _barrer(p, glifos, ALTO_REBOTE, _celdas, true, 6)
			var total: int = 0
			var anchas: int = 0
			for r in sale:
				total += (r["angulos"] as Array).size()
				anchas += 1 if int(r["seguidos"]) >= 5 else 0
			print("MEDIDA rebote %s puesto %s: mira: %d de %d casillas con algún ángulo, %d con ventana >= 5°, %d grados en total" % [nombre, p, sale.size(), _celdas.size(), anchas, total])
			if sale.is_empty():
				# La mira no ve nada: unos tiros de verdad a los reflejos, por si es ella la que falla.
				var n: int = 0
				var dan: int = 0
				for c in _repartidos(_celdas, 5):
					for meta in _metas(p).slice(1):
						n += 1
						await _poner(p, c)
						dan += 1 if await _disparar(_angulo_a(c, meta), glifos) else 0
				print("MEDIDA rebote %s puesto %s: de verdad, apuntando a los reflejos: %d de %d le dan" % [nombre, p, dan, n])
				continue
			# La mejor ventana, grado a grado de verdad.
			var mejor: Dictionary = sale[0]
			var aciertos: Array = []
			var tirados: int = 0
			for k in range(-2, int(mejor["seguidos"]) + 2):
				var a: int = posmod(int(mejor["desde"]) + k, 360)
				tirados += 1
				if await _tiro(p, mejor["casilla"], a, glifos):
					aciertos.append(a)
			aciertos.sort()
			var racha: Dictionary = _racha(aciertos) if not aciertos.is_empty() else {"seguidos": 0, "desde": 0, "hasta": 0}
			# Y otras casillas al azar fijo, al centro de su ventana: ¿la mira dice la verdad?
			var muestra: Array = _repartidos(sale.slice(1), 8)
			var bien: int = 0
			for r in muestra:
				bien += 1 if await _tiro(p, r["casilla"], _medio(r), glifos) else 0
			print("MEDIDA rebote %s puesto %s: mejor ventana desde %s: mira %d° (%d..%d) · de verdad %d° seguidos (%d..%d), %d de %d tiros · otras casillas al centro de su ventana: %d de %d le dan" % [
				nombre, p, mejor["casilla"], mejor["seguidos"], mejor["desde"], mejor["hasta"], racha["seguidos"], racha["desde"], racha["hasta"], aciertos.size(), tirados, bien, muestra.size()])


# --- buscar -------------------------------------------------------------------------------------------------------------

## Desde dónde se tira cuando corre de `a` a `b`: la casilla alcanzable más cercana a tres filas bajo el medio.
func _casilla_de_hueco(a: Vector2i, b: Vector2i) -> Vector2i:
	var meta := Vector2((a.x + b.x) / 2.0, maxi(a.y, b.y) + 3.0)
	var mejor: Vector2i = _entrada
	for c in _celdas:
		if Vector2(c).distance_squared_to(meta) < Vector2(mejor).distance_squared_to(meta):
			mejor = c
	return mejor


var _dano_corriendo: Array = []

## Él echa a correr de `a` a `b`; ella, desde `c`, lanza `espera` s después: Buscar apuntando entre los dos puestos, o la flecha recta a donde él está.
func _corriendo(a: Vector2i, b: Vector2i, c: Vector2i, espera: float, glifos: Array) -> bool:
	await _poner(a, c, 1.6)
	g.quieto = false
	ia.destino = b
	ia.fase = Hondero.Fase.AVISA
	ia._t = 0.0
	await avanzar(int((Hondero.T_AVISO_CAMBIO + espera) * FPS))
	var meta: Vector3 = (_centro(a) + _centro(b)) * 0.5 if glifos.size() > 1 else g.position
	var da: bool = await _disparar(rad_to_deg(atan2(meta.z - jugador.position.z, meta.x - jugador.position.x)), glifos)
	if da and glifos.size() > 1:
		await avanzar(int(2.0 * FPS))          # toda la llama, y él sigue corriendo (parado se quemaría más)
		_dano_corriendo.append(roundi(Hondero.VIDA - (g.health if is_instance_valid(g) else 0.0)))
	g.quieto = true
	return da


## Corriendo, todos los pares: {"a>b|casilla": [esperas con las que Buscar le da]}.
func _tabla_corriendo(con_recta: bool) -> Dictionary:
	var tabla: Dictionary = {}
	var casillas: Array = []          # por puesto de salida, las de sus huecos
	for a in _puestos:
		var suyas: Array = []
		for b in _puestos:
			if a != b and not suyas.has(_casilla_de_hueco(a, b)):
				suyas.append(_casilla_de_hueco(a, b))
		casillas.append(suyas)
	var buscar: int = 0
	var recta: int = 0
	var n: int = 0
	for i in _puestos.size():
		for j in _puestos.size():
			if i == j:
				continue
			var cs: Array = casillas[i] if not con_recta else [_casilla_de_hueco(_puestos[i], _puestos[j])]
			for c in cs:
				var dan: Array = []
				var dan_recta: int = 0
				for espera in ESPERAS:
					n += 1
					if await _corriendo(_puestos[i], _puestos[j], c, float(espera), ["flecha", "buscar"]):
						dan.append(espera)
						buscar += 1
					if con_recta and await _corriendo(_puestos[i], _puestos[j], c, float(espera), ["flecha"]):
						dan_recta += 1
						recta += 1
				tabla["%d>%d|%s" % [i, j, c]] = dan
				print("MEDIDA buscar corriendo %s → %s desde %s: Buscar %d de %d (esperas %s)%s" % [_puestos[i], _puestos[j], c, dan.size(), ESPERAS.size(), str(dan), " · recta donde está %d de %d" % [dan_recta, ESPERAS.size()] if con_recta else ""])
	if con_recta:
		print("MEDIDA buscar corriendo TOTAL (de verdad): Flecha+Buscar %d de %d · flecha recta %d de %d" % [buscar, n, recta, n])
		if not _dano_corriendo.is_empty():
			print("MEDIDA buscar corriendo: cada Buscar que da le quita de %d a %d (vida %.0f)" % [_dano_corriendo.min(), _dano_corriendo.max(), Hondero.VIDA])
	return tabla


func _forma_buscar() -> void:
	lanzador.tinta = null
	for p in _puestos:
		await _poner(p, _entrada)
		var h: Hechizo = lanzador.hechizo_de(_datos(["flecha", "buscar"]))
		var sale: Array = []
		for c in _celdas:
			colocar_jugador(c)
			var centro: int = _angulo_a(c, _centro(p))
			for d in [0, -20, 20, -45, 45]:
				if _mira(h, c, posmod(centro + d, 360), ALTO_REBOTE):
					sale.append([c, posmod(centro + d, 360)])
					break
		var muestra: Array = _repartidos(sale, 8)
		var bien: int = 0
		for r in muestra:
			bien += 1 if await _tiro(p, r[0], r[1], ["flecha", "buscar"]) else 0
		var control: int = 0
		for c in _repartidos(_celdas, 8):
			await _poner(p, c)
			control += 1 if await _disparar(_angulo_a(c, _centro(p)), ["flecha", "buscar"]) else 0
		print("MEDIDA buscar parado puesto %s: mira: %d de %d casillas (a él o ±20/45°) · de verdad: %d de %d de esas · apuntándole desde 8 repartidas: %d de 8" % [p, sale.size(), _celdas.size(), bien, muestra.size(), control])
	await _tabla_corriendo(true)


# --- quemar -------------------------------------------------------------------------------------------------------------

## Busca de verdad una casilla desde la que una flecha recta prenda un seto (el de delante del puesto del medio). {casilla, angulo, seto} o {}.
func _prender() -> Dictionary:
	if _setos.is_empty():
		return {}
	var medio := Vector2.ZERO
	for p in _puestos:
		medio += Vector2(p) / _puestos.size()
	var setos: Array = _setos.duplicate()
	setos.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_to(medio) < Vector2(b).distance_to(medio))
	for seto in setos:
		var cands: Array = _celdas.duplicate()
		var ideal := Vector2(seto) + Vector2(0, 2)
		cands.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_squared_to(ideal) < Vector2(b).distance_squared_to(ideal))
		for c in cands.slice(0, 5):
			var p: Vector2i = _puestos[_puestos.size() / 2]
			await _poner(p, c)
			var a: int = _angulo_a(c, _centro(seto))
			await _disparar(a, ["flecha"])
			for k in int(2.0 * FPS):
				if not _sala_intacta():
					return {"casilla": c, "angulo": a, "seto": seto}
				await process_frame
	return {}


## Espera a que se consuma lo que arde. Devuelve [s hasta el último seto caído, setos caídos].
func _arder() -> Array:
	var ultimo: float = 0.0
	var caidos: int = 0
	for k in int(30.0 * FPS):
		await process_frame
		jugador.vida = 1000.0
		var n: int = _setos.filter(func(c: Vector2i) -> bool: return not Terreno3D.celda_solida(c, 0)).size()      # no `bloqueada`: quemada una aspillera, la casilla sigue sin dejar pasar a pie
		if n > caidos:
			caidos = n
			ultimo = k / FPS
		var arde: bool = get_nodes_in_group("reactivo3d").any(func(o: Node) -> bool: return o.has_method("esta_ardiendo") and o.esta_ardiendo())
		if k > int(4.0 * FPS) and not arde and k / FPS > ultimo + 4.0:
			break
	return [ultimo, caidos]


## Con los setos ya quemados: desde dónde le da la flecha recta en cada puesto. Devuelve {puesto: {casilla, angulo}} (la mejor a 2,5 casillas o más).
func _rematar(informar: bool) -> Dictionary:
	_buscar_celdas()
	var sale: Dictionary = {}
	for p in _puestos:
		await _poner(p, _entrada, 0.2, true)
		var todas: Array = _barrer(p, ["flecha"], ALTO_FLECHA, _celdas, false, 0)
		var lejos: Array = todas.filter(func(r: Dictionary) -> bool: return Vector2(r["casilla"] - p).length() >= Hondero.CERCA_CAS + 0.5)
		var de_verdad: String = "sin tiro que probar"
		for r in lejos.slice(0, 4):
			if await _tiro(p, r["casilla"], _medio(r), ["flecha"], true):
				sale[p] = {"casilla": r["casilla"], "angulo": _medio(r)}
				de_verdad = "desde %s a %d° (ventana %d°) LE DA" % [r["casilla"], _medio(r), r["seguidos"]]
				break
			de_verdad = "%d probadas sin darle" % mini(4, lejos.size())
		if informar:
			print("MEDIDA quemar puesto %s: cobertura %s · flecha recta (mira): %d casillas, %d a 2,5 casillas o más · de verdad: %s" % [p, ia.cubierto(p), todas.size(), lejos.size(), de_verdad])
	return sale


func _forma_quemar() -> void:
	lanzador.tinta = null
	if _setos.is_empty():
		print("MEDIDA quemar: la sala no tiene setos; esta forma no existe aquí")
		return
	var antes: Array = _celdas.duplicate()
	var tiro: Dictionary = await _prender()
	if tiro.is_empty():
		print("MEDIDA quemar: ninguna flecha recta prende un seto desde las casillas probadas (5 por seto)")
		return
	g.quieto = false
	var p0: Vector2i = ia.puesto
	var arde: Array = await _arder()
	await avanzar_s(3.0)
	print("MEDIDA quemar: flecha desde %s a %d° al seto %s: caen %d de %d setos, el último a los %.1f s · él estaba en %s y acaba en %s (último motivo «%s»)" % [
		tiro["casilla"], tiro["angulo"], tiro["seto"], arde[1], _setos.size(), arde[0], p0, ia.destino, ia.ultimo_motivo])
	print("MEDIDA quemar: puestos que dejan de tener cobertura: %s" % str(_puestos.filter(func(p: Vector2i) -> bool: return not ia.cubierto(p))))
	g.quieto = true
	_buscar_celdas()
	var filas: Array = _puestos.filter(func(p: Vector2i) -> bool: return _celdas.has(p))
	print("MEDIDA quemar: ella llega ahora a %d casillas (antes %d) · por casillas llega a los puestos %s" % [_celdas.size(), antes.size(), str(filas)])
	if not filas.is_empty():
		await _calibrar()
		colocar_jugador(_entrada)
		await avanzar(5)
		var meta: Vector2i = filas[filas.size() / 2]
		var llega: bool = await _andar_a(meta)
		print("MEDIDA quemar: andando con las teclas de %s a %s: %s (acaba en %s)" % [_entrada, meta, "llega" if llega else "NO llega", celda_jugador()])
	await _rematar(true)


# --- Las partidas -------------------------------------------------------------------------------------------------------

var _frames: int = 0
var _hechizos: int = 0
var _tinta_gastada: float = 0.0
var _recibido: float = 0.0
var _saltos: int = 0
var _quitas: Array = []                     ## lo que le ha quitado cada golpe (los pulsos de una misma llama cuentan juntos)
var _vida_vista: float = 0.0
var _ultimo_golpe: int = -1000
var _w: Vector2 = Vector2.ZERO
var _d: Vector2 = Vector2.ZERO


## Un fotograma de partida: cuenta el tiempo y lo que le dan a ella (y la repone).
func _paso() -> void:
	await process_frame
	_frames += 1
	var vida: float = maxf(g.health, 0.0) if is_instance_valid(g) else 0.0
	if vida < _vida_vista - 0.5:
		if _frames - _ultimo_golpe > int(1.5 * FPS):
			_quitas.append(0)
			_ultimo_golpe = _frames
		_quitas[-1] += roundi(_vida_vista - vida)
	_vida_vista = vida
	if jugador.vida < 100.0:
		_recibido += 100.0 - jugador.vida
		jugador.vida = 100.0


func _pasos(s: float) -> void:
	for i in int(s * FPS):
		await _paso()


func _calibrar() -> void:
	colocar_jugador(_entrada)
	await avanzar(20)
	_w = await _empuje(KEY_W)
	_d = await _empuje(KEY_D)


## Corre (y llega andando) con las teclas por el camino de casillas. Si se atasca, la pone allí y lo cuenta.
func _andar_a(meta: Vector2i) -> bool:
	var arbol: Dictionary = _arbol([celda_jugador()])
	if not arbol.has(meta):
		return false
	var camino: Array = [meta]
	while arbol[camino[0]] != camino[0]:
		camino.push_front(arbol[camino[0]])
	var llego: bool = true
	for i in range(mini(1, camino.size() - 1), camino.size()):
		if i > 0 and i < camino.size() - 1 and camino[i] - camino[i - 1] == camino[i + 1] - camino[i]:
			continue                      # en línea recta: solo las esquinas
		var p: Vector3 = _centro(camino[i])
		var k: int = 0
		var tope: int = int((4.0 + Vector2(p.x - jugador.position.x, p.z - jugador.position.z).length() / 0.7) * FPS)
		while k < tope:
			var a := Vector2(p.x - jugador.position.x, p.z - jugador.position.z)
			if a.length() <= 0.12 * Terreno3D.casilla:
				break
			if a.length() > 0.8 * Terreno3D.casilla:
				Input.action_press("correr")
			else:
				Input.action_release("correr")
			_tecla(KEY_W, a.dot(_w) > 0.15 * a.length())
			_tecla(KEY_S, a.dot(_w) < -0.15 * a.length())
			_tecla(KEY_D, a.dot(_d) > 0.15 * a.length())
			_tecla(KEY_A, a.dot(_d) < -0.15 * a.length())
			await _paso()
			k += 1
		if k >= tope:
			colocar_jugador(camino[i])
			_saltos += 1
			llego = false
	for tecla in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(tecla, false)
	Input.action_release("correr")
	return llego


func _lanzar_partida(a: float, glifos: Array) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for s in glifos:
		lanzador.place_sigil(s)
	var t: Tinta = lanzador.tinta
	for i in int(3.0 * FPS):          # la recarga del lanzador, con sus reglas
		var antes: float = t.actual
		var frascos: int = t.frascos
		if lanzador.lanzar_pagina_ya(0, jugador.position, _dir(a)):
			_hechizos += 1
			_tinta_gastada += antes - t.actual + (frascos - t.frascos) * t.maxima
			print("    %.1f s · %s desde %s a %d° · él %s (%s) vida %.0f · tinta %.0f fr %d" % [_frames / FPS, glifos, celda_jugador(), roundi(a), Terreno3D.celda_de(g.position), Hondero.Fase.keys()[ia.fase], g.health, t.actual, t.frascos])
			# Se mira hasta que el tiro acaba (una flecha lenta tarda varios segundos): no se encima otro.
			var v: Variant = lanzador._vivo_reciente
			var k: int = 0
			while v != null and is_instance_valid(v) and v.activo and k < int(10.0 * FPS):
				await _paso()
				k += 1
			await _pasos(0.3)
			print("      vuela %.1f s · vida de él después %.0f" % [k / FPS, maxf(g.health, 0.0) if is_instance_valid(g) else 0.0])
			return
		await _paso()


func _vivo() -> bool:
	return is_instance_valid(g) and not g.muerto


func _en_tiempo() -> bool:
	return _frames < int(TOPE_PARTIDA * FPS)


func _quieto_en_puesto() -> bool:
	return _vivo() and (ia.fase == Hondero.Fase.ESPERA or ia.fase == Hondero.Fase.TIRA) and g.stun_timer <= 0.0 and g.interrupcion <= 0.0


## Sala de cero, ella en la entrada, él suelto en su casilla y la tinta del juego.
func _empezar_partida() -> bool:
	await _cargar_sala()
	if lanzador.tinta == null:
		_ok("la tinta es la del juego", false, "el lanzador no trae tinta")
		return false
	await _calibrar()
	colocar_jugador(_entrada)
	await avanzar(10)
	jugador.vida = 100.0
	_vida_vista = g.health
	g.quieto = false
	return true


func _fin_partida(cual: String) -> void:
	print("MEDIDA partida_%s: %s a los %.1f s · %d hechizos · %d golpes a él (le quitan %s) · %.0f de tinta · ella pierde %.0f de vida · tinta al final %.0f, frascos %d · vida de él %.0f%s" % [
		cual, "MUERE" if not _vivo() else "NO muere", _frames / FPS, _hechizos, _quitas.size(), str(_quitas), _tinta_gastada, _recibido, lanzador.tinta.actual, lanzador.tinta.frascos,
		0.0 if not _vivo() else g.health, " · atascos andando %d" % _saltos if _saltos > 0 else ""])


func _partida_rebote() -> void:
	lanzador.tinta = null
	var buenos: Dictionary = {}
	for p in _puestos:
		await _poner(p, _entrada)
		var sale: Array = _barrer(p, ["flecha", "rebote"], ALTO_REBOTE, _celdas, true, 0)
		for r in sale.slice(0, 6):
			if await _tiro(p, r["casilla"], _medio(r), ["flecha", "rebote"]):
				buenos[p] = [r["casilla"], _medio(r), _vuelo]
				break
		print("MEDIDA partida_rebote: tiro para %s: %s" % [p, "desde %s a %d°, tarda %.1f s en darle" % buenos[p] if buenos.has(p) else "ninguno"])
	if buenos.is_empty() or not await _empezar_partida():
		return
	# Como jugaría alguien que ya lo sabe: se planta en la casilla buena de un puesto y le espera. Si en 30 s no vuelve, va a la del puesto donde esté.
	var objetivo: Vector2i = buenos.keys()[buenos.size() / 2]
	var sin_venir: int = 0
	while _vivo() and _en_tiempo():
		if celda_jugador() != buenos[objetivo][0]:
			await _andar_a(buenos[objetivo][0])
		if _quieto_en_puesto() and ia.puesto == objetivo and ia.tiros < Hondero.TIROS_POR_PUESTO:
			await _lanzar_partida(float(buenos[objetivo][1]), ["flecha", "rebote"])
			sin_venir = 0
		else:
			await _paso()
			sin_venir += 1
			if sin_venir > int(30.0 * FPS) and buenos.has(ia.puesto) and ia.puesto != objetivo:
				objetivo = ia.puesto
				sin_venir = 0
	_fin_partida("rebote")

func _partida_buscar() -> void:
	lanzador.tinta = null
	var tabla: Dictionary = await _tabla_corriendo(false)
	# Para cada puesto de salida, la casilla en la que más veces le da DE ENTRE las que él ve desde allí: si no la ve no tira, y solo cambia de puesto una vez (`T_SIN_VERLA`).
	var sitios: Dictionary = {}
	for i in _puestos.size():
		var cuenta: Dictionary = {}
		var cands: Array = []
		for j in _puestos.size():
			if i != j and not cands.has(_casilla_de_hueco(_puestos[i], _puestos[j])):
				cands.append(_casilla_de_hueco(_puestos[i], _puestos[j]))
		for clave in tabla:
			if String(clave).begins_with("%d>" % i):
				var casilla: String = String(clave).get_slice("|", 1)
				cuenta[casilla] = int(cuenta.get(casilla, 0)) + (tabla[clave] as Array).size()
		cands.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return int(cuenta.get(str(a), 0)) > int(cuenta.get(str(b), 0)))
		var ciegas: Array = []
		for c in cands:
			await _poner(_puestos[i], c)
			await _asentar_camara()
			if g._en_pantalla():
				sitios[i] = c
				break
			ciegas.append(c)
		print("MEDIDA partida_buscar: esperando a que corra desde %s: %s%s" % [_puestos[i], str(sitios.get(i, "sin casilla en la que la vea")), " · desde %s no la ve" % str(ciegas) if not ciegas.is_empty() else ""])
	if not await _empezar_partida():
		return
	var intentos: int = 0
	while _vivo() and _en_tiempo():
		var i: int = _puestos.find(ia.puesto)
		if i < 0 or not sitios.has(i) or not _quieto_en_puesto():
			await _paso()
			continue
		await _andar_a(sitios[i])
		while _vivo() and ia.fase != Hondero.Fase.AVISA and _puestos.find(ia.puesto) == i and _en_tiempo():
			await _paso()
		if not _vivo() or ia.fase != Hondero.Fase.AVISA:
			continue          # ya está en otro puesto, o se acabó
		var j: int = _puestos.find(ia.destino)
		if j < 0:
			continue
		var buenas: Array = tabla.get("%d>%d|%s" % [i, j, sitios[i]], [])
		var espera: float = float(buenas[intentos % buenas.size()]) if not buenas.is_empty() else float(ESPERAS[intentos % ESPERAS.size()])
		intentos += 1
		await _pasos(Hondero.T_AVISO_CAMBIO + espera)
		var meta: Vector3 = (_centro(_puestos[i]) + _centro(_puestos[j])) * 0.5
		await _lanzar_partida(rad_to_deg(atan2(meta.z - jugador.position.z, meta.x - jugador.position.x)), ["flecha", "buscar"])
		while _vivo() and ia.fase != Hondero.Fase.ESPERA and _en_tiempo():
			await _paso()
	_fin_partida("buscar")


func _partida_quemar() -> void:
	lanzador.tinta = null
	if _setos.is_empty():
		print("MEDIDA partida_quemar: la sala no tiene setos; esta forma no existe aquí")
		return
	var tiro: Dictionary = await _prender()
	if tiro.is_empty():
		print("MEDIDA partida_quemar: ninguna flecha recta prende un seto desde las casillas probadas")
		return
	await _arder()
	var buenos: Dictionary = await _rematar(false)
	print("MEDIDA partida_quemar: prende desde %s a %d°; remate por puesto %s" % [tiro["casilla"], tiro["angulo"], str(buenos)])
	if not await _empezar_partida():
		return
	await _andar_a(tiro["casilla"])
	await _lanzar_partida(float(tiro["angulo"]), ["flecha"])
	var k: int = 0
	while _vivo() and _en_tiempo() and (k < int(4.0 * FPS) or get_nodes_in_group("reactivo3d").any(func(o: Node) -> bool: return o.has_method("esta_ardiendo") and o.esta_ardiendo())):
		await _paso()
		k += 1
	_buscar_celdas()
	while _vivo() and _en_tiempo():
		if not _quieto_en_puesto():
			await _paso()
			continue
		if not buenos.has(ia.puesto):
			# Se ha quedado fuera de sus puestos (ella le corta el pasillo): desde donde haya tiro.
			var h: Hechizo = lanzador.hechizo_de(_datos(["flecha"]))
			var aqui: Vector2i = celda_jugador()
			if _mira(h, aqui, _angulo_a(aqui, g.position), ALTO_FLECHA):
				await _lanzar_partida(rad_to_deg(atan2(g.position.z - jugador.position.z, g.position.x - jugador.position.x)), ["flecha"])
			else:
				await _andar_a(tiro["casilla"])
				await _paso()
			continue
		var p: Vector2i = ia.puesto
		if celda_jugador() != buenos[p]["casilla"]:
			if not await _andar_a(buenos[p]["casilla"]):
				await _paso()
			continue
		await _lanzar_partida(rad_to_deg(atan2(g.position.z - jugador.position.z, g.position.x - jugador.position.x)), ["flecha"])
	_fin_partida("quemar")


# --- presión ------------------------------------------------------------------------------------------------------------

## Espera a que la cámara deje de moverse.
func _asentar_camara() -> void:
	var antes := Vector3.INF
	for k in int(5.0 * FPS):
		await process_frame
		var cam: Camera3D = root.get_camera_3d()
		if cam == null:
			return
		if k > 5 and cam.global_position.distance_to(antes) < 0.02:
			return
		antes = cam.global_position


func _forma_presion() -> void:
	lanzador.tinta = null
	var llegan: Dictionary = {}       # casilla -> nº de puestos desde los que le tira
	for c in _celdas:
		llegan[c] = 0
	for p in _puestos:
		await _poner(p, _entrada)
		var fuera: Array = []
		for c in _celdas:
			g.position = _centro(p)
			colocar_jugador(c)
			await _asentar_camara()
			jugador.vida = 1000.0
			if g.position.distance_to(jugador.position) < Hondero.ALCANCE and g._en_pantalla():
				llegan[c] += 1
			else:
				fuera.append(c)
		print("MEDIDA presion puesto %s: no puede tirar a %d de %d casillas (%.0f %%) %s%s" % [p, fuera.size(), _celdas.size(), 100.0 * fuera.size() / maxi(_celdas.size(), 1), str(fuera.slice(0, 12)), "…" if fuera.size() > 12 else ""])
	var nunca: Array = _celdas.filter(func(c: Vector2i) -> bool: return llegan[c] == 0)
	var siempre: int = _celdas.filter(func(c: Vector2i) -> bool: return llegan[c] == _puestos.size()).size()
	print("MEDIDA presion: casillas donde no le llega desde NINGÚN puesto: %d de %d (%.0f %%) %s · donde le llega desde todos: %d" % [nunca.size(), _celdas.size(), 100.0 * nunca.size() / maxi(_celdas.size(), 1), str(nunca), siempre])
	# Quieta en la entrada.
	await _cargar_sala()
	lanzador.tinta = null
	colocar_jugador(_entrada)
	await avanzar_s(2.0)
	jugador.vida = 100.0
	g.quieto = false
	_frames = 0
	_recibido = 0.0
	var golpes: int = 0
	var cambios: int = 0
	var antes_p: Vector2i = ia.puesto
	var lanzadas0: int = ia.lanzadas
	for k in int(20.0 * FPS):
		var suma: float = _recibido
		await _paso()
		golpes += 1 if _recibido > suma + 0.001 else 0
		if ia.puesto != antes_p:
			cambios += 1
			antes_p = ia.puesto
	var tiradas: int = ia.lanzadas - lanzadas0
	g.quieto = true
	for k in int(2.0 * FPS):
		var suma: float = _recibido
		await _paso()
		golpes += 1 if _recibido > suma + 0.001 else 0
	print("MEDIDA presion quieta en la entrada %s, 20 s: lanza %d piedras, le dan %d, pierde %.0f de vida · cambia de puesto %d veces" % [_entrada, tiradas, golpes, _recibido, cambios])

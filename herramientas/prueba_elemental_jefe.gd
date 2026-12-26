extends SceneTree
## 1/12/2026 (Pablo aprobó docs/PROPUESTA_JEFES_ELEMENTAL_GOLEM_2026-12-01.md, sección 1): EL ELEMENTAL DEL BOSQUE COMO JEFE (enemigos/elemental_jefe.gd). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_elemental_jefe.gd
## Una sección por regla (los números son los de ElementalJefe; el elemental NORMAL no debe hacer nada de esto):
##   1. Presentación: el rótulo sale UNA vez al ver a la jugadora; la barra de PresentacionJefe sustituye a la grande (una sola).
##   2. Fases por vida: F1 ≥ 60 %, F2 < 60 %, F3 < 25 %; solo avanzan.
##   3. Charcas: en F2 va a la casilla de agua más cercana, bebe y se cura; sin agua no hace nada; lo aturden o lo golpean fuerte y lo deja; el normal no va.
##   4. El muro de fuego lo aturde (y lo prende), con recarga; se detecta con un muro REAL (fuego + linea_z); una zona que no es muro de la jugadora no lo aturde.
##   5. F3: las raíces con la mitad de recarga y tres enredaderas EN FILA en la recta él-jugadora.
##   6. Las enredaderas son una defensa: quemarlas no le quita vida (al normal sí: 90); la flecha se para contra ellas; el haz las cruza todas y llega a él; el muro de fuego sobre una la quema.
##   7. Muro de fuego = no se cura: entre él y la charca (o sobre ella) no bebe; entre él y una enredadera, esa no lo cura y su tirante se corta.
##   8. Receta / recrear conservan que es jefe.

const DT: float = 1.0 / 60.0
const S: float = 2.3
const LADO: int = 24
const Y: int = 12                                ## fila de las pruebas en línea

class MundoFalso extends Node3D:
	var _lado: int = 24
	var _helada: Dictionary = {}
	var _bloqueadas: Dictionary = {}
	var _mapa: PackedStringArray = []
	func _letra(c: Vector2i) -> String:
		return String(_mapa[c.y][c.x])
	func _al_impactar(_elemento: String, _punto: Vector3) -> void:
		pass
	## Lo que pide `Combate3D.invocar_elemental*`: un modelo sin malla con el id pedido.
	func _personaje(ids: Array, pos: Vector3) -> Pj3D:
		var m := Pj3D.new()
		m.id = String(ids[0])
		m.position = pos
		add_child(m)
		return m

class JugadorFalso extends Jugador3D:
	pass

var _fallos: int = 0
var _m: MundoFalso = null
var _l: Lanzador3D = null
var _jug: JugadorFalso = null
var _runas: Dictionary = {}
var _nodos: Array = []


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	await process_frame
	_runas["fuego"] = load("res://nucleo/fire_rune.tres") as RuneData
	_runas["agua"] = load("res://nucleo/water_rune.tres") as RuneData
	await _presentacion()
	_fases()
	await _charcas()
	await _muro_aturde()
	await _fase3()
	await _defensa()
	_barrido()
	await _aliento()
	await _semillas()
	_leer_raices()
	_probar_corteza()
	_desprendimiento()
	await _nucleo()
	await _muro_no_cura()
	await _receta()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


# ---------------------------------------------------------------------------------------------------------------------
#  Montaje
# ---------------------------------------------------------------------------------------------------------------------

## Un claro de LADO × LADO con paredes en el borde y `agua` casillas de charca (`~`).
func _montar(agua: Array = []) -> void:
	for n in _nodos:
		if is_instance_valid(n):
			n.free()
	_nodos.clear()
	for n in [_l, _m, _jug]:
		if n != null and is_instance_valid(n):
			n.free()
	Terreno3D.alturas.clear()
	Terreno3D.conductores.clear()
	Terreno3D.plataformas_tierra.clear()
	var filas: PackedStringArray = []
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			if x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1:
				f += "#"
			elif agua.has(Vector2i(x, y)):
				f += "~"
			else:
				f += "."
		filas.append(f)
	_m = MundoFalso.new()
	_m._mapa = filas
	root.add_child(_m)
	Lanzador3D.configurar(_m)
	for y in range(LADO):
		for x in range(LADO):
			if filas[y][x] == "#":
				_m._bloqueadas[Vector2i(x, y)] = true
	_jug = JugadorFalso.new()
	root.add_child(_jug)
	_poner_jugadora(Vector2i(2, 2))
	_l = Lanzador3D.new()
	_l.mundo = _m
	_l.jugador = _jug
	root.add_child(_l)
	_jug.lanz = _l


func _pos(c: Vector2i) -> Vector3:
	return Lanzador3D.centro_de(c, Terreno3D.y_pies(c))


func _poner_jugadora(c: Vector2i) -> void:
	_jug.position = _pos(c)
	_jug.vida = 100.0


## Un elemental (jefe o normal) en `c`, sin física propia (se avanza a mano con `_pasos`), mirando al este y sin raíces ni conjuro (cada sección pone lo que prueba).
func _nuevo(c: Vector2i, jefe: bool = true) -> Combate3D:
	var g: Combate3D
	if jefe:
		g = Combate3D.invocar_elemental_jefe(_m, _jug, _l, _pos(c))
	else:
		g = Combate3D.invocar_elemental(_m, _jug, _l, _pos(c))
	g.set_physics_process(false)
	g.altura = 1.7
	g.casa = g.position
	g.mirada = Vector3(1, 0, 0)
	g._cd_conjuro = 9999.0
	g._cd_raices = 9999.0
	_nodos.append(g)
	return g


func _pasos(g: Combate3D, n: int) -> void:
	for _i in range(n):
		if is_instance_valid(g):
			g._physics_process(DT)


func _persigue(g: Combate3D) -> void:
	g.objetivo = _jug
	g.estado = "persigue"
	g.vista_perdida = 0.0


func _hz(el: String, glifos: Dictionary) -> Hechizo:
	return Hechizo.construir(_runas[el], glifos)


func _origen(c: Vector2i) -> Vector3:
	return Lanzador3D.centro_de(c, Terreno3D.y_pies(c) + 0.8)


## Un muro de fuego «de la jugadora» sin lanzar nada: la zona con el mismo marcador que pone un `muro_geo` (`sin_dano_propio`).
func _zona_muro(celdas: Array, propio: bool = true) -> Lanzador3D.ZonaV2:
	var z := Lanzador3D.ZonaV2.new()
	z.elemento = "fuego"
	z.vida = 999.0
	z.sin_dano_propio = propio
	for c in celdas:
		z.celdas[c] = true
	_l._zonas_v2.append(z)
	_nodos.append(z)
	return z


func _quitar_zonas() -> void:
	for z in _l._zonas_v2:
		if is_instance_valid(z):
			z.free()
	_l._zonas_v2.clear()


func _columna(x: int, y0: int, y1: int) -> Array:
	var r: Array = []
	for y in range(y0, y1 + 1):
		r.append(Vector2i(x, y))
	return r


func _vid(p: Vector3) -> Enredadera3D:
	var e := Enredadera3D.new()
	_m.add_child(e)
	e.position = p
	e.fase = Enredadera3D.Fase.VIVA
	_nodos.append(e)
	return e


# ---------------------------------------------------------------------------------------------------------------------
#  1 · Presentación
# ---------------------------------------------------------------------------------------------------------------------

func _presentacion() -> void:
	_montar()
	PresentacionJefe.ENTRA_S = 0.05
	PresentacionJefe.DURA_S = 0.1
	PresentacionJefe.SALE_S = 0.05
	var g := _nuevo(Vector2i(4, Y))
	var j: ElementalJefe = g._jefe_elem
	_ok("1 invocar_elemental_jefe da un elemental con ElementalJefe", g.elemental and j != null)
	_ok("1 epíteto y nombre de serie", j.epiteto == "Defensor de la frontera" and j.nombre_jefe == "Xigantón" and g.nombre == "Xigantón")      # 19/12 (Pablo): vuelve a llamarse Xigantón
	var capas: int = 0
	for n in g.get_children():
		if n is PresentacionJefe:
			capas += 1
	_ok("1 una sola barra: lleva la de PresentacionJefe y no la grande de Combate3D", capas == 1 and g._jefe_capa == null)
	var normal := _nuevo(Vector2i(4, 6), false)
	_ok("1 el elemental normal conserva su barra grande y no lleva presentación", normal._jefe_capa != null and normal._jefe_elem == null)
	# 7/12 (Pablo, opción A de ESCALA_MAPAS_Y_ARENAS): el puñetazo del jefe es más corto que su cuerpo; el del normal no cambia
	var k_p: float = g._k_puno()
	print("AVISO jefe: altura %.2f, k_ref %.2f, k_puno %.2f → alcance %.2f, a cada lado %.2f, empieza a %.2f" % [g.altura, g._k_ref(), k_p, Combate3D.ELEM_ALCANCE_GOLPE * k_p, Combate3D.ELEM_ANCHO_GOLPE * k_p, Combate3D.ELEM_RANGO * k_p])
	_ok("1 puñetazo del jefe: alcance 4,4-4,8 u, 2,0-2,2 a cada lado, empieza a pegar a 3,3-3,5 u", Combate3D.ELEM_ALCANCE_GOLPE * k_p >= 4.4 and Combate3D.ELEM_ALCANCE_GOLPE * k_p <= 4.8 and Combate3D.ELEM_ANCHO_GOLPE * k_p >= 2.0 and Combate3D.ELEM_ANCHO_GOLPE * k_p <= 2.2 and Combate3D.ELEM_RANGO * k_p >= 3.3 and Combate3D.ELEM_RANGO * k_p <= 3.5 and g._rango_ataque() == Combate3D.ELEM_RANGO * k_p)
	_ok("1 el elemental normal pega con la escala de su altura (no cambia)", is_equal_approx(normal._k_puno(), normal._k_ref()) and normal._k_puno() == 1.0)
	for _i in range(3):
		j.tick(DT)
	_ok("1 sin haber visto a la jugadora no sale el rótulo", j.titulos_mostrados == 0 and not j.presentacion.titulo_visible)
	_persigue(g)
	for _i in range(5):
		j.tick(DT)
	_ok("1 al verla sale el rótulo, una vez", j.titulos_mostrados == 1 and j.presentacion.titulo_visible)
	_ok("1 y la barra espera a que acabe el rótulo", not j.presentacion.barra_visible)
	await create_timer(0.5).timeout
	for _i in range(3):
		j.tick(DT)
	_ok("1 acabado el rótulo no vuelve a salir (sigue en 1) y aparece la barra", j.titulos_mostrados == 1 and j.presentacion.barra_visible)
	g.health = g.vida_max * 0.5
	j.tick(DT)
	_ok("1 la barra sigue su vida (0,50)", absf(j.presentacion.vida_fr - 0.5) < 0.001, "%.3f" % j.presentacion.vida_fr)
	PresentacionJefe.ENTRA_S = 0.6
	PresentacionJefe.DURA_S = 3.2
	PresentacionJefe.SALE_S = 0.8


# ---------------------------------------------------------------------------------------------------------------------
#  2 · Fases
# ---------------------------------------------------------------------------------------------------------------------

func _fases() -> void:
	_montar()
	var g := _nuevo(Vector2i(4, Y))
	var j: ElementalJefe = g._jefe_elem
	var vistas: Array = []
	j.fase_cambiada.connect(func(f: int) -> void: vistas.append(f))
	j.tick(DT)
	_ok("2 con la vida llena: F1", j.fase == 1)
	g.health = g.vida_max * 0.61
	j.tick(DT)
	_ok("2 al 61 %: sigue en F1", j.fase == 1)
	g.health = g.vida_max * 0.59
	j.tick(DT)
	_ok("2 al 59 %: F2", j.fase == 2)
	g.health = g.vida_max * 0.26
	j.tick(DT)
	_ok("2 al 26 %: sigue en F2", j.fase == 2)
	g.health = g.vida_max * 0.24
	j.tick(DT)
	_ok("2 al 24 %: F3", j.fase == 3)
	g.health = g.vida_max * 0.9
	j.tick(DT)
	_ok("2 las fases solo avanzan: curado al 90 % sigue en F3", j.fase == 3)
	_ok("2 cada cambio avisa una vez (F2, F3)", vistas == [2, 3], str(vistas))
	var normal := _nuevo(Vector2i(4, 6), false)
	normal.health = normal.vida_max * 0.2
	_pasos(normal, 3)
	_ok("2 el normal no tiene fases", normal._jefe_elem == null)


# ---------------------------------------------------------------------------------------------------------------------
#  3 · Charcas
# ---------------------------------------------------------------------------------------------------------------------

const CHARCA: Array = [Vector2i(14, 12), Vector2i(15, 12)]

## El jefe en F2 en (8, 12), la jugadora cerca (8, 9) y una charca al este.
func _escena_charca(con_agua: bool = true, jefe: bool = true) -> Combate3D:
	_montar(CHARCA if con_agua else [])
	_poner_jugadora(Vector2i(8, 9))
	var g := _nuevo(Vector2i(8, Y), jefe)
	g.health = g.vida_max * 0.5
	_persigue(g)
	return g


func _charcas() -> void:
	var g := _escena_charca()
	var j: ElementalJefe = g._jefe_elem
	var vida0: float = g.health
	_pasos(g, 3)
	_ok("3 en F2 sale hacia la charca (estado a_charca) y la elige: la más cercana", j.fase == 2 and j.estado == ElementalJefe.Modo.A_CHARCA and j.celda_charca == Vector2i(14, 12), "%s %s" % [str(j.estado), str(j.celda_charca)])
	var x0: float = g.position.x
	_pasos(g, 60)
	_ok("3 y anda hacia ella (al este)", g.position.x > x0 + 0.5, "%.2f u" % (g.position.x - x0))
	var bebio: bool = false
	for _i in range(1800):
		g._physics_process(DT)
		if j.estado == ElementalJefe.Modo.BEBIENDO:
			bebio = true
			break
	_ok("3 llega y se pone a beber", bebio, "x %.2f, charca desde x %.2f" % [g.position.x, 14.0 * S])
	_ok("3 su cuerpo no entra en el agua: se para a ≤ radio + margen del borde", bebio and j._distancia_a_celda(g.position, j.celda_charca) <= j._radio() + ElementalJefe.MARGEN_BEBER + 0.05 and Terreno3D.celda_de(g.position).x < 14)
	var parado: float = g.position.x
	_pasos(g, 30)
	_ok("3 bebiendo no anda y no cura todavía", absf(g.position.x - parado) < 0.01 and j.charcas_bebidas == 0 and absf(g.health - vida0) < 30.0, "vida %.1f → %.1f" % [vida0, g.health])
	var vida_antes: float = g.health
	_pasos(g, int((ElementalJefe.T_BEBER + 0.3) / DT))
	_ok("3 al terminar de beber se cura +%d" % int(Combate3D.ELEM_CURA_AGUA), j.charcas_bebidas == 1 and g.health >= vida_antes + Combate3D.ELEM_CURA_AGUA - 1.0, "vida %.1f → %.1f" % [vida_antes, g.health])
	_ok("3 y crece (el agua lo agranda la primera vez)", g._ya_crecio and g._potenciado)
	print("AVISO jefe tras beber: altura %.2f, k_ref %.2f, k_puno %.2f → alcance %.2f, a cada lado %.2f, empieza a %.2f" % [g.altura, g._k_ref(), g._k_puno(), Combate3D.ELEM_ALCANCE_GOLPE * g._k_puno(), Combate3D.ELEM_ANCHO_GOLPE * g._k_puno(), Combate3D.ELEM_RANGO * g._k_puno()])
	_ok("3 crecido con el agua, el puñetazo no pasa de 5 u de alcance", Combate3D.ELEM_ALCANCE_GOLPE * g._k_puno() <= 5.0)
	_ok("3 vuelve a su IA (libre) y no repite hasta pasado el intervalo", j.estado == ElementalJefe.Modo.LIBRE)
	_pasos(g, 120)
	_ok("3 pasados 2 s sigue sin volver (faltan %.0f s)" % ElementalJefe.T_IR_A_CHARCA, j.estado == ElementalJefe.Modo.LIBRE and j.charcas_bebidas == 1)
	# cada T_IR_A_CHARCA s vuelve a querer beber (aunque no haya cruzado ningún umbral nuevo)
	j._t_charca = ElementalJefe.T_IR_A_CHARCA - 0.05
	g.health = g.vida_max * 0.5
	_poner_jugadora(Vector2i(12, 10))            # (con la jugadora lejos ya se había rendido y volvía a casa)
	_persigue(g)
	_pasos(g, 8)
	_ok("3 cada %.0f s vuelve a ir (ya está junto al agua: vuelve a beber)" % ElementalJefe.T_IR_A_CHARCA, j.estado != ElementalJefe.Modo.LIBRE, "estado %s quiere %s fase %d sin_agua %s t_charca %.2f g.estado %s obj %s ataque %.2f" % [str(j.estado), str(j._quiere), j.fase, str(j.sin_agua), j._t_charca, g.estado, str(g.objetivo != null), g._ataque])

	# a) lo aturden por el camino: lo deja
	g = _escena_charca()
	j = g._jefe_elem
	_pasos(g, 90)
	_ok("3a (preparación) va hacia la charca", j.estado == ElementalJefe.Modo.A_CHARCA)
	g._aturdir_barrera()
	_pasos(g, 20)
	_ok("3a aturdido en el camino: abandona (y no bebe)", j.estado == ElementalJefe.Modo.LIBRE and j.abandonos == 1 and j.charcas_bebidas == 0, "estado %s, abandonos %d, stun %.2f, hitstop %.2f" % [str(j.estado), j.abandonos, g.stun_timer, g._hitstop])

	# b) un golpe grande
	g = _escena_charca()
	j = g._jefe_elem
	_pasos(g, 90)
	g.receive_damage(ElementalJefe.DANO_ABANDONA + 5.0)
	_pasos(g, 2)
	_ok("3b un golpe de %.0f o más en el camino: abandona" % ElementalJefe.DANO_ABANDONA, j.estado == ElementalJefe.Modo.LIBRE and j.abandonos == 1)
	# un golpe pequeño no
	g = _escena_charca()
	j = g._jefe_elem
	_pasos(g, 90)
	g.receive_damage(ElementalJefe.DANO_ABANDONA - 10.0)
	_pasos(g, 2)
	_ok("3b uno pequeño (%.0f) no lo para" % (ElementalJefe.DANO_ABANDONA - 10.0), j.estado == ElementalJefe.Modo.A_CHARCA and j.abandonos == 0)

	# c) lo aturden BEBIENDO: no se cura
	g = _escena_charca()
	j = g._jefe_elem
	for _i in range(1800):
		g._physics_process(DT)
		if j.estado == ElementalJefe.Modo.BEBIENDO:
			break
	var v1: float = g.health
	g._aturdir_barrera()
	_pasos(g, int((ElementalJefe.T_BEBER + 0.5) / DT))
	_ok("3c aturdido mientras bebe: lo deja y no se cura", j.charcas_bebidas == 0 and j.abandonos >= 1 and g.health < v1 + 50.0, "vida %.1f → %.1f" % [v1, g.health])

	# d) sin agua no hace nada raro
	g = _escena_charca(false)
	j = g._jefe_elem
	var p0: Vector3 = g.position
	_pasos(g, 60)
	_ok("3d sin agua en el mapa: lo intenta, no encuentra y sigue con lo suyo", j.sin_agua and j.estado == ElementalJefe.Modo.LIBRE and j.charcas_bebidas == 0 and j.abandonos == 0)
	_ok("3d y no bebe ni se cura", g.health <= g.vida_max * 0.5 + 0.5, "vida %.1f" % g.health)
	_ok("3d (sigue persiguiendo a la jugadora: se acerca a ella)", g.position.distance_to(_jug.position) < p0.distance_to(_jug.position) + 0.01)

	# e) el elemental NORMAL no va a la charca
	g = _escena_charca(true, false)
	var x_ini: float = g.position.x
	_pasos(g, 600)
	_ok("3e el elemental normal con la vida a la mitad no va a beber ni cura", g._jefe_elem == null and g.position.x < x_ini + 2.0 and g.health <= g.vida_max * 0.5 + 0.5 and not g._ya_crecio, "x %.2f → %.2f" % [x_ini, g.position.x])


# ---------------------------------------------------------------------------------------------------------------------
#  4 · El muro de fuego lo aturde
# ---------------------------------------------------------------------------------------------------------------------

func _muro_aturde() -> void:
	_montar()
	_poner_jugadora(Vector2i(5, Y))
	# el muro REAL: fuego + línea vertical (muro_geo), hacia el este
	var h: Hechizo = _hz("fuego", {"linea_z": 3})
	_ok("4 (el hechizo) fuego + linea_z es un muro por geometría y no un haz", h.muro_geo and not h.haz)
	HechizoVivo.crear(h, _origen(Vector2i(5, Y)), Vector3.RIGHT, _l, null, {}, true)
	var j0: ElementalJefe = null
	var g := _nuevo(Vector2i(12, 4))
	j0 = g._jefe_elem
	var zona: Lanzador3D.ZonaV2 = _l._zonas_v2.back()
	_ok("4 aviso: aún no hay fuego activo", j0.celdas_de_muro_de_fuego().is_empty())
	zona.avanzar(0.45)
	_ok("4 brote: solo arde el centro", zona.tramo > 0.0 and zona.tramo < zona.muro.largo)
	zona.avanzar(0.30)
	_ok("4 la franja quema pero el resto de la misma casilla no", zona.toca_muro(zona.muro.centro) and not zona.toca_muro(zona.muro.centro + zona.muro.normal * 0.95))
	var centro := zona.muro.centro
	var extremo := centro + zona.muro.normal.cross(Vector3.UP) * zona.muro.largo
	_ok("4 el borde alcanza el cuerpo y respeta el exterior", zona.toca_muro(extremo, 0.32) and not zona.toca_muro(extremo + zona.muro.normal.cross(Vector3.UP) * 0.40, 0.32))
	_ok("4 el humo final no quema y los extremos se apagan primero", zona.muro.alcance(2.0, 0.40) < zona.tramo and zona.muro.alcance(2.0, 0.08) == 0.0)
	var celdas: Dictionary = j0.celdas_de_muro_de_fuego()
	_ok("4 el muro de fuego de la jugadora se detecta (zona `muro_geo` de fuego): %d casillas" % celdas.size(), celdas.size() >= 1, str(celdas.keys()))
	if celdas.is_empty():
		return
	var cm: Vector2i = celdas.keys()[0]
	g.position = _pos(cm)
	g.quemando = 0.0
	g.stun_timer = 0.0
	var vida0: float = g.health
	j0.tick(DT)
	_ok("4 su cuerpo dentro del muro: queda aturdido %.1f s por el camino de la barrera" % Combate3D.ELEM_BARRERA_ATURDE, is_equal_approx(g.stun_timer, Combate3D.ELEM_BARRERA_ATURDE) and g._aturdido_v2 and j0.aturdidos_por_muro == 1, "stun %.2f" % g.stun_timer)
	_ok("4 y se prende (quemando)", g.quemando > 0.0)
	_ok("4 el aturdimiento no lo daña por sí mismo", absf(g.health - vida0) < 0.01)
	g._physics_process(DT)
	_ok("4 aturdido no actúa", g.moviendo == 0 and g.stun_timer > 0.0)
	g.stun_timer = 0.0
	g._aturdido_v2 = false
	for _i in range(int(2.0 / DT)):
		j0.tick(DT)
	_ok("4 recarga: a los 2 s dentro del muro aún no se vuelve a aturdir (recarga %.0f s)" % ElementalJefe.T_RECARGA_MURO, j0.aturdidos_por_muro == 1 and g.stun_timer <= 0.0)
	for _i in range(int(2.1 / DT)):
		j0.tick(DT)
	_ok("4 pasada la recarga, si sigue en el muro, se aturde otra vez", j0.aturdidos_por_muro == 2 and g.stun_timer > 0.0)
	# fuera del muro, nada
	g.stun_timer = 0.0
	g._aturdido_v2 = false
	g.position = _pos(Vector2i(20, 4))
	j0._cd_muro = 0.0
	j0.tick(DT)
	_ok("4 fuera del muro no se aturde", j0.aturdidos_por_muro == 2 and g.stun_timer <= 0.0)
	# lo que no es un muro de la jugadora (explosión, zona ajena) no cuenta
	_quitar_zonas()
	_zona_muro([cm], false)
	g.position = _pos(cm)
	j0._cd_muro = 0.0
	j0.tick(DT)
	_ok("4 una zona de fuego que no es muro de la jugadora (sin `sin_dano_propio`) no lo aturde", j0.aturdidos_por_muro == 2 and g.stun_timer <= 0.0)
	# el normal
	_quitar_zonas()
	_zona_muro([cm])
	var normal := _nuevo(Vector2i(12, 8), false)
	normal.position = _pos(cm)
	_pasos(normal, 10)
	_ok("4 el elemental normal dentro del mismo muro no se aturde", normal.stun_timer <= 0.0 and not normal._aturdido_v2)
	# cancela lo de la charca
	_quitar_zonas()
	_montar(CHARCA)
	_poner_jugadora(Vector2i(8, 9))
	var g2 := _nuevo(Vector2i(8, Y))
	g2.health = g2.vida_max * 0.5
	_persigue(g2)
	_pasos(g2, 90)
	var j2: ElementalJefe = g2._jefe_elem
	_ok("4 (preparación) va a la charca", j2.estado == ElementalJefe.Modo.A_CHARCA)
	_zona_muro([_cel(g2)])
	_pasos(g2, 2)
	_ok("4 el muro de fuego sobre él cancela lo de la charca", j2.estado == ElementalJefe.Modo.LIBRE and j2.aturdidos_por_muro == 1)


func _cel(g: Combate3D) -> Vector2i:
	return Terreno3D.celda_de(g.position)


# ---------------------------------------------------------------------------------------------------------------------
#  5 · F3: raíces y enredaderas en fila
# ---------------------------------------------------------------------------------------------------------------------

func _fase3() -> void:
	_montar()
	_poner_jugadora(Vector2i(10, Y))
	var g := _nuevo(Vector2i(3, Y))
	var j: ElementalJefe = g._jefe_elem
	_persigue(g)
	g._lanzar_raices()
	_ok("5 F1: la recarga de las raíces es la de siempre (%.1f s)" % Combate3D.ELEM_RAICES_CD, is_equal_approx(g._cd_raices, Combate3D.ELEM_RAICES_CD))
	g._cancelar_raices()
	g._brotar_enredaderas()
	var lat: Array = []
	for v in g._vides:
		lat.append(snappedf((v as Node3D).position.z, 0.01))
	_ok("5 F1: tres raíces, separadas lateralmente", g._vides.size() == 3 and lat[0] != lat[1], str(lat))
	for v in g._vides:
		(v as Node).free()
	g._vides.clear()
	g.health = g.vida_max * 0.2
	g._cd_raices = 9999.0
	j.tick(DT)
	_ok("5 F3: tras cruzar el umbral, la recarga que quedaba se recorta a la mitad", j.fase == 3 and is_equal_approx(g._cd_raices, Combate3D.ELEM_RAICES_CD * 0.5))
	g._lanzar_raices()
	_ok("5 F3: las raíces tienen la mitad de recarga (%.1f s)" % (Combate3D.ELEM_RAICES_CD * 0.5), is_equal_approx(g._cd_raices, Combate3D.ELEM_RAICES_CD * 0.5), "%.2f" % g._cd_raices)
	g._cancelar_raices()
	g.mirada = (_jug.position - g.position).normalized()
	g._brotar_enredaderas()
	_ok("5 F3: el conjuro saca 3 enredaderas", g._vides.size() == 3, str(g._vides.size()))
	var f: Vector3 = g.mirada
	var en_fila: bool = true
	var distintas: Dictionary = {}
	var lejos: bool = true
	var ult: float = 0.0
	var crece: bool = true
	for v in g._vides:
		var rel: Vector3 = (v as Node3D).position - g.position
		rel.y = 0.0
		var lado: float = absf(rel.dot(Vector3(-f.z, 0.0, f.x)))
		var delante: float = rel.dot(f)
		en_fila = en_fila and lado < 0.01
		crece = crece and delante > ult
		ult = delante
		distintas[Terreno3D.celda_de((v as Node3D).position)] = true
		lejos = lejos and Vector2((v as Node3D).position.x - _jug.position.x, (v as Node3D).position.z - _jug.position.z).length() > 1.0
	_ok("5 F3: están EN FILA, en la recta él-jugadora (ninguna a un lado), cada vez más lejos de él", en_fila and crece)
	_ok("5 F3: cada una en su casilla y ninguna encima de la jugadora", distintas.size() == 3 and lejos)
	for v in g._vides:
		(v as Node).free()
	g._vides.clear()
	# con la jugadora pegada solo caben las que no la pisan
	_poner_jugadora(Vector2i(6, Y))
	g.mirada = (_jug.position - g.position).normalized()
	g._brotar_enredaderas()
	var cerca_ok: bool = true
	for v in g._vides:
		cerca_ok = cerca_ok and Vector2((v as Node3D).position.x - _jug.position.x, (v as Node3D).position.z - _jug.position.z).length() >= ElementalJefe.FILA_HUECO_JUGADORA - 0.05
	_ok("5 F3 con la jugadora cerca: las que no caben delante se saltan, ninguna encima de ella", cerca_ok and g._vides.size() <= 3, "%d" % g._vides.size())
	for v in g._vides:
		(v as Node).free()
	g._vides.clear()
	# el normal
	var normal := _nuevo(Vector2i(3, 6), false)
	normal.health = normal.vida_max * 0.2
	_poner_jugadora(Vector2i(10, 6))
	normal._lanzar_raices()
	_ok("5 el normal con la vida al 20 %: raíces con la recarga de siempre", is_equal_approx(normal._cd_raices, Combate3D.ELEM_RAICES_CD))
	normal._cancelar_raices()
	normal.mirada = Vector3(1, 0, 0)
	normal._brotar_enredaderas()
	_ok("5 y 2 enredaderas, no 3", normal._vides.size() == 2, str(normal._vides.size()))
	for v in normal._vides:
		(v as Node).free()
	normal._vides.clear()


# ---------------------------------------------------------------------------------------------------------------------
#  6 · Las enredaderas, una defensa
# ---------------------------------------------------------------------------------------------------------------------

## El jefe (o el normal) en (3, 12) con tres enredaderas reales en fila hacia la jugadora (JUG_FILA, 12), ya con su zona de golpe registrada en la física.
## La jugadora está a 4 casillas: la flecha tiene un alcance corto (2 casillas) y tiene que llegar a la enredadera más cercana.
const JUG_FILA: Vector2i = Vector2i(7, 12)

func _fila(jefe: bool, fase3: bool = true) -> Combate3D:
	_montar()
	_poner_jugadora(JUG_FILA)
	var g := _nuevo(Vector2i(3, Y), jefe)
	if jefe and fase3:
		g.health = g.vida_max * 0.2
		g._jefe_elem.tick(DT)
	_persigue(g)
	g.mirada = (_jug.position - g.position).normalized()
	g._brotar_enredaderas()
	for v in g._vides:
		(v as Enredadera3D).fase = Enredadera3D.Fase.VIVA
	await physics_frame
	await physics_frame
	return g


func _semillas() -> void:
	_montar()
	_poner_jugadora(JUG_FILA)
	var g := _nuevo(Vector2i(3,Y))
	var j := g._jefe_elem
	j.fase = 2
	g.health = 245.0
	for x in [4,5,6]:
		j.anticipar_brote(_pos(Vector2i(x,Y)),Vector3.RIGHT,3,1.0)
	var primera: Area3D = j._siembra[0].semilla
	_ok("El aviso de caída aún no bloquea la flecha", primera.collision_layer == 0)
	j.tick(0.27)
	_ok("La bellota se reúne antes del lanzamiento", primera._fruto.visible and not primera._lanzada and primera.collision_layer == 0)
	j.tick(0.48)
	_ok("Vuelo con trayectoria y destino señalados", primera._lanzada and primera._arco.multimesh.visible_instance_count > 0 and primera._marca.visible)
	j.tick(0.27)
	_ok("La primera aterriza antes que las otras", j._plantadas.size() == 1 and j._siembra.size() == 2)
	j.tick(0.5)
	g._efectos_elemental(0.1)
	_ok("Las semillas no curan ni bloquean antes de germinar", j._plantadas.size() == 3 and g._vides.is_empty() and g.health == 245.0 and not Terreno3D.bloqueada(Vector2i(5,Y)))
	g._ataque_id += 1
	j.tick(0.1)
	_ok("La siembra persiste al cambiar de ataque", j._plantadas.size() == 3)
	await physics_frame
	await physics_frame
	var flecha := _hz("fuego", {"flecha": 1})
	var cerca := j._plantadas[0]
	for s in j._plantadas:
		if s.position.x > cerca.position.x:
			cerca = s
	_ok("Agua y fuego sin forma no queman la semilla", not cerca.spell_reacts(_runas.agua, Vector3.LEFT, _hz("agua", {"flecha":1})) and not cerca.spell_reacts(_runas.fuego, Vector3.LEFT, _hz("fuego", {})))
	var tiro := HechizoVivo.crear(flecha, _origen(JUG_FILA), Vector3.LEFT, _l, null, {}, true)
	for i in range(120):
		if not tiro.activo:
			break
		tiro.paso(DT)
	_ok("Flecha real quema la primera y se detiene", cerca.resuelta and j._plantadas.size() == 2 and j._brasas.size() == 1 and not tiro.activo)
	cerca.on_spell_hit(_runas.fuego, Vector3.LEFT, flecha)
	_ok("El mismo fruto solo cuenta una vez", j._brasas.size() == 1)
	HechizoVivo.crear(_hz("fuego", {"linea_x":1}), _origen(JUG_FILA), Vector3.LEFT, _l, null, {}, true)
	_ok("Una línea real quema las dos alineadas", j._plantadas.is_empty() and j._brasas.size() == 3, str(j._plantadas.size()))
	j.tick(0.9)
	_ok("Tres semillas quemadas derriban al jefe sin brotes", j.de_rodillas() and g._vides.is_empty())
	j.tick(4.0)
	_ok("No hay brotes tardíos", g._vides.is_empty())
	_montar()
	g = _nuevo(Vector2i(3,Y))
	j = g._jefe_elem
	j.fase = 2
	j.anticipar_brote(_pos(Vector2i(4,Y)),Vector3.RIGHT,2,1.0)
	j.anticipar_brote(_pos(Vector2i(5,Y)),Vector3.RIGHT,2,1.0)
	j.tick(1.01)
	j.tick(0.22)
	var segunda := j._plantadas[1]
	segunda.on_spell_hit(_runas.fuego,Vector3.LEFT,flecha)
	j.tick(ElementalJefe.Semilla.GERMINACION - 0.26)
	_ok("Respeta el último instante de aviso", g._vides.is_empty() and j._plantadas.size() == 1)
	j.tick(0.06)
	_ok("Solo germina la superviviente en la posición anunciada", g._vides.size() == 1 and Terreno3D.celda_de(g._vides[0].position) == Vector2i(4,Y) and j.raices_quemadas == 1)
	j.anticipar_brote(_pos(Vector2i(6,Y)),Vector3.RIGHT,1,1.0)
	j.tick(1.1)
	var ultima := j._plantadas[0]
	g.receive_damage(9999.0)
	_ok("Morir retira los objetivos de las semillas", ultima.collision_layer == 0 and j._plantadas.is_empty())


func _aliento() -> void:
	_montar()
	_poner_jugadora(Vector2i(5,Y))
	var g := _nuevo(Vector2i(3,Y))
	var j := g._jefe_elem
	_persigue(g)
	var flecha := _hz("fuego", {"flecha": 1})
	_ok("F1 reserva el aliento", not j.puede_aspirar(4.6))
	j.fase = 2
	g.health = 245.0
	j.raices_quemadas = 1
	_ok("F2 exige una línea de tiro a distancia de flecha", j.puede_aspirar(4.6) and not j.puede_aspirar(8.0))
	g._ia(DT)
	j.tick(0.55)
	_ok("La IA abre el núcleo mientras aspira", j.aspirando() and is_instance_valid(j._nucleo))
	var pre := g.prever_golpe(flecha, Vector3.LEFT)
	_ok("La previsión no interrumpe ni consume la ventana", pre.get("corta_aliento",false) and not pre.has("nucleo") and j.aspirando())
	_ok("Haz, agua y tiro trasero no cortan", not j.acierta_nucleo(_hz("fuego", {"haz":1}), Vector3.LEFT) and not j.acierta_nucleo(_hz("agua", {"flecha":1}), Vector3.LEFT) and not j.acierta_nucleo(flecha,Vector3.RIGHT))
	await physics_frame
	await physics_frame
	var tiro := HechizoVivo.crear(flecha, _origen(Vector2i(5,Y)), Vector3.LEFT, _l, null, {}, true)
	for i in 120:
		if not tiro.activo:
			break
		tiro.paso(DT)
	_ok("Flecha real interrumpe y aturde sin herida ni pérdida de raíces", not j.en_aliento() and j.heridas == 0 and j.raices_quemadas == 1 and g.stun_timer > 0.0 and g.health >= 240.0 and not is_instance_valid(j._nucleo))
	j.tick(3.0)
	_ok("No hay ráfaga tardía", _jug.vida == 100.0 and j._viento == null)
	for caso in ["frente", "lado", "pared", "caida", "muerte"]:
		_montar()
		_poner_jugadora(Vector2i(5,Y))
		g = _nuevo(Vector2i(3,Y))
		j = g._jefe_elem
		j.fase = 3
		j.iniciar_aliento()
		if caso == "caida":
			j.raices_quemadas = 3
			j.tick(DT)
			j.tick(0.5)
			_ok("Caer corta el viento y conserva el núcleo de las raíces", not j.en_aliento() and j.de_rodillas() and j.acierta_nucleo(flecha, Vector3.LEFT))
			continue
		if caso == "muerte":
			g.receive_damage(9999.0)
			_ok("Morir limpia hojas, aviso y núcleo", not j.en_aliento() and j._viento == null and j._nucleo == null)
			continue
		if caso == "lado":
			_poner_jugadora(Vector2i(3,Y+2))
		if caso == "pared":
			Terreno3D.bloquear_celda(Vector2i(4,Y))
		j.tick(ElementalJefe.T_ASPIRAR + 0.01)
		_ok("Ráfaga visible al exhalar", j._viento._cintas.visible and j._viento._cintas.mesh.get_surface_count() == 1)
		_ok("Al exhalar se cierra la ventana", not j.aspirando() and not j.acierta_nucleo(flecha,Vector3.LEFT))
		j.tick(0.6)
		j.tick(0.7)
		var acierto := _jug.vida == 72.0 and _jug._empuje.x > 0.0
		_ok("Aliento %s" % caso, not j.en_aliento() and (acierto if caso == "frente" else _jug.vida == 100.0), str(_jug.vida))


func _barrido() -> void:
	_montar()
	_poner_jugadora(Vector2i(7,Y))
	var g := _nuevo(Vector2i(5,Y))
	var j := g._jefe_elem
	_persigue(g)
	_ok("El barrido requiere raíces", not j.puede_barrer(2.3))
	# Dos en el arco, otra detrás. El giro no debe perseguir a la jugadora.
	for p in [Vector3(3,0,0), Vector3(3,0,1.8), Vector3(-3,0,0)]:
		g._crear_enredadera(g.position + p, Vector3.RIGHT, 3)
		var v: Enredadera3D = g._vides.back()
		v.fase = Enredadera3D.Fase.VIVA
		v.brotada.emit()
	_ok("Puede fijar el barrido tras su raíz sin cambiar la visión normal", not Terreno3D.linea_libre(g.position, _jug.position) and g._ve(6.0))
	Terreno3D.bloquear_celda(Vector2i(7,Y))
	_ok("Una pared ajena sigue cortando la vista", not g._ve(6.0))
	Terreno3D.liberar_celda(Vector2i(7,Y))
	_ok("La IA puede barrer a corta distancia", j.puede_barrer(4.6))
	g._ia(DT)
	_ok("La IA fija el arco antes de barrer", j._id_barrido >= 0 and is_instance_valid(j._abanico))
	j.tick(1.0)
	_ok("El aviso no golpea", j.rotas_barrido == 0 and _jug.vida == 100.0)
	_poner_jugadora(Vector2i(5,Y+1))
	j.tick(0.7)
	_ok("Esquivar deja dos raíces rotas y la de atrás intacta", j.rotas_barrido == 2 and j.raices_quemadas == 2 and _jug.vida == 100.0 and g._vides[2].fase == Enredadera3D.Fase.VIVA)
	_ok("La raíz rota libera la casilla inmediatamente", not Terreno3D.bloqueada(Terreno3D.celda_de(g._vides[0].position)))
	g._vides[2].quemar()
	j.tick(0.9)
	_ok("Dos rotas y una quemada exponen el núcleo", j.de_rodillas() and j._rama == null)
	_montar()
	_poner_jugadora(Vector2i(6,Y))
	g = _nuevo(Vector2i(5,Y))
	j = g._jefe_elem
	j.iniciar_barrido()
	j.tick(1.4)
	_ok("El filo sigue la pasada", j._estela.visible and j._estela.mesh.get_surface_count() == 1)
	j.tick(0.1)
	_ok("Un golpe por pasada aunque se quede dentro", _jug.vida == 70.0 and j._toco_jugadora, str(_jug.vida))
	g._cancelar_ataque()
	_ok("Cancelar limpia rama, aviso y estela", j._rama == null and j._abanico == null and j._estela == null)
	j.iniciar_barrido()
	g._cancelar_ataque()
	j.tick(2.0)
	_ok("Interrumpir durante el aviso evita el impacto", not j._toco_jugadora)


func _leer_raices() -> void:
	_montar()
	_poner_jugadora(Vector2i(7, Y))
	var g := _nuevo(Vector2i(3, Y))
	var j := g._jefe_elem
	g.health = 400.0
	g._conjurar()
	_ok("Tres destinos anunciados antes de bloquear el paso", j._siembra.size() == 3 and g._vides.is_empty())
	var tiempo := g._t_conjuro * Combate3D.ELEM_MOMENTO_CONJURO
	j.tick(tiempo + 0.01)
	_ok("Primer brote y dos avisos pendientes", g._vides.size() == 1 and j._siembra.size() == 2)
	j.tick(ElementalJefe.PASO_BROTES)
	_ok("Segundo brote", g._vides.size() == 2)
	j.tick(ElementalJefe.PASO_BROTES)
	_ok("Tres raíces anclan al guardián", g._vides.size() == 3 and j.anclado())
	g._efectos_elemental(0.1)
	_ok("El gesto no cura antes de brotar", g.health == 400.0)
	var vid: Enredadera3D = g._vides[0]
	vid.fase = Enredadera3D.Fase.VIVA
	g._efectos_elemental(0.1)
	var raiz: TiranteEnredadera3D = g._tirantes[vid.get_instance_id()]
	raiz.actualizar(0.2)
	_ok("Pulso de savia solo con curación", raiz.cura and g.health > 400.0)
	g.health = g.vida_max
	raiz.actualizar(0.2)
	_ok("Sin pulso al completar la vida", not raiz.cura)
	g.health = 250.0
	j.tick(DT)
	_ok("Se desancla al entrar en fase dos", not j.anclado())
	j.celda_charca = Vector2i(4, Y)
	j._empezar_a_beber()
	g.golpe(_hz("fuego", {"flecha": 1}), Vector3.LEFT)
	_ok("Flecha interrumpe el trago", j.estado == ElementalJefe.Modo.LIBRE and g.stun_timer > 0.0)
	g.stun_timer = 0.0
	g._lanzar_raices()
	_poner_jugadora(Vector2i(6, Y))
	g._raices_elemental(Combate3D.ELEM_RAICES_AVISO + 0.01)
	_ok("Segundo aviso sigue a la jugadora tras esquivar", g.raices_lanzadas == 2 and Terreno3D.celda_de(g._centro_raices) == Vector2i(6, Y))
	g._cancelar_raices()
	g.health = 100.0
	j.tick(DT)
	g._efectos_elemental(0.1)
	raiz.actualizar(0.2)
	_ok("Última brasa sin regeneración ni pulso", j.fase == 3 and not raiz.cura and g.health == 100.0 and not j._quiere)
	g.quemando = 0.0
	_ok("Furia permanente en la fase final", g.enfurecido())
	g = _escena_charca()
	j = g._jefe_elem
	j.tick(DT)
	g._conjurar()
	j.tick(0.5)
	_ok("Semillas en vuelo", not j._siembra.is_empty() and is_instance_valid(j._siembra[0].semilla))
	g._cancelar_ataque()
	j.tick(1.0)
	_ok("Cancelar el gesto retira las semillas", j._siembra.is_empty() and g._vides.is_empty())


func _desprendimiento() -> void:
	_montar()
	var g := _nuevo(Vector2i(5,Y))
	var normal := _nuevo(Vector2i(12,Y),false)
	var j := g._jefe_elem
	if not g.pj.cargar(Combate3D.ID_ELEMENTAL) or not normal.pj.cargar(Combate3D.ID_ELEMENTAL):
		_ok("Cargar los dos modelos de bosque",false)
		return
	var modelo: MeshInstance3D = normal.pj._modelo.find_children("*","MeshInstance3D",true,false)[0]
	var original := modelo.mesh
	var base := modelo.get_active_material(0) as ShaderMaterial
	j._preparar_corteza()
	var piel := j.corteza
	_ok("El jefe tiene corteza propia", is_instance_valid(piel))
	if not is_instance_valid(piel):
		return
	_ok("No cambia la malla ni el material del elemental normal", modelo.mesh == original and piel._malla.mesh != original and base.shader != piel._piel.shader and base.get_shader_parameter("albedo_tex") == piel._piel.get_shader_parameter("albedo_tex"))
	j.tick(DT)
	_ok("F1 conserva la silueta y la textura originales", piel._edad == 0 and piel._desprendidas == 0 and piel._restos.is_empty())
	j.animar_siembra(2.7)
	_ok("El jefe prepara el golpe de raíces", g.pj.animacion_actual == "Elem_Enraizar")
	var vida := g.health
	j.heridas = 1
	j.tick(0.65)
	var parcial := piel._desprendidas
	_ok("La primera herida despega placas gradualmente", j.fase == 2 and parcial > 0 and not piel._restos.is_empty(),str(parcial))
	j.tick(0.65)
	j.animar_siembra(2.7)
	_ok("La fase dos recoge bellotas con un gesto distinto", g.pj.animacion_actual == "Elem_Bellotas")
	var mitad := piel._desprendidas
	_ok("F2 deja placas para la fase final", mitad > parcial and mitad < piel.PLACAS and g.health == vida, str(mitad))
	var antes := piel._edad
	j.tick(0.4)
	_ok("El daño no retrocede ni repite desprendimientos", piel._edad == antes and piel._desprendidas == mitad)
	g.health = 100.0
	j.tick(1.3)
	_ok("F3 completa las fracturas por umbral de vida", j.fase == 3 and piel._desprendidas == piel.PLACAS and piel._edad == 2.0)
	g.health = g.vida_max
	j.tick(0.25)
	_ok("Curar no repara la corteza", piel._edad == 2.0)
	for i in 100:
		piel._process(DT)
	_ok("Los fragmentos se retiran sin colisiones", piel._restos.is_empty() and not piel.is_processing())
	g.receive_damage(9999.0)
	_ok("Morir apaga las grietas", piel._apagando)
	_ok("La muerte empieza de rodillas sin colisión", g.muerto and g.collision_layer == 0 and g.pj.animacion_actual == "rodillas" and is_instance_valid(j._nucleo))
	var tw := j._derrumbe
	tw.pause()
	tw.custom_step(0.47)
	var luz := j._nucleo.get_child(0) as OmniLight3D
	_ok("Último latido antes de romperse", luz.light_energy > 1.0 and piel._caidos == 0)
	tw.custom_step(0.79)
	_ok("Se apagan primero el pecho y las grietas", luz.light_energy < 0.1 and piel._piel.get_shader_parameter("rescoldo_x") == 0.0 and piel._caidos == 0)
	tw.custom_step(0.46)
	_ok("El cuerpo se rompe por partes", not is_instance_valid(j._nucleo) and piel._caidos > 0 and piel._caidos < piel._bloques.size() and not piel._restos.is_empty())
	tw.custom_step(0.65)
	_ok("Desaparece la piel tras soltar la última pieza", not g.pj.visible and piel._caidos == piel._bloques.size())
	for i in 150:
		piel._process(DT)
	_ok("Se retiran todos los leños", piel._restos.is_empty())


func _probar_corteza() -> void:
	_montar()
	var g := _nuevo(Vector2i(3, Y))
	var flecha := _hz("fuego", {"flecha": 1})
	for i in range(8):
		g.golpe(flecha, Vector3.LEFT if i % 2 == 0 else Vector3.RIGHT)
		for paso in range(60):
			g._efectos(DT)
	_ok("Ocho flechas y quemadura no saltan la primera fase", g.health > g.vida_max * 0.85, str(g.health))
	_ok("El campo de fuego también encuentra la corteza", g.multiplicador("fuego") <= 0.1)


func _nucleo() -> void:
	var g := await _fila(true, false)
	_ok("Carga del modelo del Xigantón", g.pj.cargar(Combate3D.ID_ELEMENTAL))
	var j := g._jefe_elem
	var flecha := _hz("fuego", {"flecha": 1})
	var normal := g.prever_golpe(flecha, Vector3.LEFT)
	g._tirantes_elemental()
	g._vides[0].quemar()
	g._vides[0].quemar()
	j.tick(0.45)
	_ok("El fuego viaja antes de contar", j.raices_quemadas == 0 and j._brasas.size() == 1)
	j.tick(0.45)
	_ok("Una raíz solo cuenta una vez", j.raices_quemadas == 1 and not j.de_rodillas())
	g._vides[1].quemar()
	g._vides[2].quemar()
	j.tick(0.9)
	_ok("La tercera llegada lo derriba", j.de_rodillas() and g.stun_timer > 0 and not j.acierta_nucleo(flecha, Vector3.LEFT))
	_pasos(g, 35)
	_ok("Pose de rodillas y núcleo visible", g.pj.animacion_actual == "rodillas" and is_instance_valid(j._nucleo), g.pj.animacion_actual)
	_ok("Solo flecha de fuego frontal", j.acierta_nucleo(flecha, Vector3.LEFT) and not j.acierta_nucleo(flecha, Vector3.RIGHT) and not j.acierta_nucleo(_hz("agua", {"flecha": 1}), Vector3.LEFT) and not j.acierta_nucleo(_hz("fuego", {"haz": 1}), Vector3.LEFT))
	_poner_jugadora(Vector2i(5, Y))
	await physics_frame
	await physics_frame
	var vida := g.health
	var tiro := HechizoVivo.crear(flecha, _origen(Vector2i(5, Y)), Vector3.LEFT, _l, null, {}, true)
	for i in range(120):
		if not tiro.activo:
			break
		tiro.paso(DT)
	_ok("Daño del núcleo", vida - g.health >= g.vida_max * ElementalJefe.DANO_NUCLEO and vida - g.health > float(normal.dano), str(vida - g.health))
	_ok("Un solo impacto fuerte por caída", j.heridas == 1 and not j.acierta_nucleo(flecha, Vector3.LEFT) and float(g.prever_golpe(flecha, Vector3.LEFT).dano) <= ElementalJefe.TOPE_CORTEZA)
	_pasos(g, 80)
	_ok("La primera herida abre la segunda fase", j.fase == 2)
	g._agua_elemental()
	_ok("El agua no repara el núcleo", g.health <= g.vida_max * (1.0 - ElementalJefe.DANO_NUCLEO))
	_ok("Recupera la guardia y reinicia el ciclo", not j.de_rodillas() and j.raices_quemadas == 0 and not is_instance_valid(j._nucleo) and g.pj.animacion_actual != "rodillas")
	for ciclo in [2, 3]:
		g._brotar_enredaderas()
		for vid in g._vides:
			if is_instance_valid(vid):
				vid.quemar()
		j.tick(0.9)
		j.tick(0.5)
		_ok("Ciclo %d vuelve a exponer el núcleo con tres raíces" % ciclo, j.acierta_nucleo(flecha, Vector3.LEFT))
		g.golpe(flecha, Vector3.LEFT)
		if ciclo == 2:
			j.tick(1.0)
			_ok("La segunda herida abre la tercera fase", j.fase == 3 and not g.muerto)
	_ok("La tercera herida acaba el combate", g.muerto and j.heridas == 3)


func _defensa() -> void:
	# quemar una enredadera suya
	var g: Combate3D = await _fila(true, false)
	var vida0: float = g.health
	(g._vides[0] as Enredadera3D).quemar()
	_ok("6 jefe: quemar una enredadera suya NO le quita vida", g.health >= vida0 - 0.01, "vida %.1f → %.1f" % [vida0, g.health])
	g = await _fila(false)
	vida0 = g.health
	g._vides.clear()
	g.mirada = Vector3(1, 0, 0)
	g._brotar_enredaderas()
	(g._vides[0] as Enredadera3D).quemar()
	_ok("6 normal: quemar una enredadera sigue costándole %d" % int(Combate3D.ELEM_DANO_ENREDADERA_ARDE), absf((vida0 - g.health) - Combate3D.ELEM_DANO_ENREDADERA_ARDE) < 0.5, "vida %.1f → %.1f" % [vida0, g.health])

	# la flecha de fuego se para contra la enredadera
	g = await _fila(true)
	var vid_a: Enredadera3D = g._vides[g._vides.size() - 1]            # la más cercana a la jugadora
	var vida1: float = g.health
	_ok("6 (preparación) tres enredaderas vivas en fila", g._vides.size() == 3)
	var flecha: HechizoVivo = HechizoVivo.crear(_hz("fuego", {"flecha": 1}), _origen(JUG_FILA), Vector3.LEFT, _l, null, {}, true)
	for _i in range(900):
		if not flecha.activo:
			break
		flecha.paso(DT)
	_ok("6 la flecha de fuego se detiene contra la enredadera (no llega a él: x %.2f > x de la enredadera %.2f)" % [flecha.p.x, vid_a.position.x - 0.8], not flecha.activo and flecha.p.x > vid_a.position.x - 0.8)
	_ok("6 …y el elemental no pierde vida", g.health >= vida1 - 0.01, "vida %.1f → %.1f" % [vida1, g.health])
	_ok("6 …y la enredadera golpeada arde (una flecha de fuego la puede prender)", vid_a.fase != Enredadera3D.Fase.VIVA)
	_ok("6 la parada se ha anotado (para el texto «¡Enredadera!»)", g._jefe_elem.paradas_enredadera >= 1, str(g._jefe_elem.paradas_enredadera))
	# una flecha de agua también se para (lo que no es línea) y no la quema
	g = await _fila(true)
	vid_a = g._vides[g._vides.size() - 1]
	var vida2: float = g.health
	var fl2: HechizoVivo = HechizoVivo.crear(_hz("agua", {"flecha": 1}), _origen(JUG_FILA), Vector3.LEFT, _l, null, {}, true)
	for _i in range(900):
		if not fl2.activo:
			break
		fl2.paso(DT)
	_ok("6 una flecha de agua también se para contra ella, sin quemarla ni dañarlo", not fl2.activo and fl2.p.x > vid_a.position.x - 0.8 and vid_a.fase == Enredadera3D.Fase.VIVA and g.health >= vida2 - 0.01, "x %.2f" % fl2.p.x)

	# el haz las atraviesa: las quema todas y llega a él
	g = await _fila(true)
	var todas: Array = g._vides.duplicate()
	var vida3: float = g.health
	HechizoVivo.crear(_hz("fuego", {"linea_x": 5}), _origen(JUG_FILA), Vector3.LEFT, _l, null, {}, true)
	var ardidas: int = 0
	for v in todas:
		if (v as Enredadera3D).fase != Enredadera3D.Fase.VIVA:
			ardidas += 1
	_ok("6 el haz de fuego cruza las 3 enredaderas de la fila y las quema todas de una pasada", ardidas == 3, "%d de 3" % ardidas)
	_ok("6 …y llega hasta él (le hace daño)", g.health < vida3, "vida %.1f → %.1f" % [vida3, g.health])

	# el muro de fuego levantado sobre una la quema
	g = await _fila(true)
	var una: Enredadera3D = g._vides[1]
	var cm: Vector2i = Terreno3D.celda_de(una.position)
	_zona_muro(_columna(cm.x, cm.y - 1, cm.y + 1))
	g._jefe_elem.tick(DT)
	_ok("6 un muro de fuego sobre una enredadera la quema", una.fase != Enredadera3D.Fase.VIVA)
	# un muro REAL (fuego + linea_z) tendido sobre otra
	g = await _fila(true)
	HechizoVivo.crear(_hz("fuego", {"linea_z": 3}), _origen(JUG_FILA), Vector3.LEFT, _l, null, {}, true)
	g._jefe_elem.tick(DT)
	_ok("6 el aviso no quema las enredaderas", g._vides.all(func(vid: Enredadera3D) -> bool: return vid.fase == Enredadera3D.Fase.VIVA))
	(_l._zonas_v2.back() as Lanzador3D.ZonaV2).avanzar(0.75)
	var muro: Dictionary = g._jefe_elem.celdas_de_muro_de_fuego()
	var sobre: int = 0
	for v in g._vides:
		if muro.has(Terreno3D.celda_de((v as Node3D).position)):
			sobre += 1
	g._jefe_elem.tick(DT)
	var quemadas: int = 0
	for v in g._vides:
		if muro.has(Terreno3D.celda_de((v as Node3D).position)) and (v as Enredadera3D).fase != Enredadera3D.Fase.VIVA:
			quemadas += 1
	_ok("6 un muro real de fuego (linea_z) quema las enredaderas que cubre (%d cubiertas, %d quemadas)" % [sobre, quemadas], sobre >= 1 and quemadas == sobre)


# ---------------------------------------------------------------------------------------------------------------------
#  7 · Con un muro de fuego delante no se cura
# ---------------------------------------------------------------------------------------------------------------------

func _muro_no_cura() -> void:
	# a) muro entre él y la charca: frena y no bebe; sin muro, sí
	var g := _escena_charca()
	var j: ElementalJefe = g._jefe_elem
	var muro: Lanzador3D.ZonaV2 = _zona_muro(_columna(11, 9, 15))
	_pasos(g, 400)
	var vida0: float = g.health
	_ok("7 con un muro de fuego entre él y la charca se queda frenado delante (x %.2f < %.2f)" % [g.position.x, 11.0 * S], g.position.x < 11.0 * S and j.estado == ElementalJefe.Modo.A_CHARCA and j.aturdidos_por_muro == 0)
	_pasos(g, 300)
	_ok("7 y no bebe ni se cura mientras dure el muro", j.charcas_bebidas == 0 and g.health <= vida0 + 0.5 and not g._ya_crecio, "vida %.1f" % g.health)
	_quitar_zonas()
	_nodos.erase(muro)
	var bebio: bool = false
	for _i in range(1800):
		g._physics_process(DT)
		if j.charcas_bebidas >= 1:
			bebio = true
			break
	_ok("7 al apagarse el muro todo vuelve a la normalidad: llega, bebe y se cura", bebio and g.health >= vida0 + Combate3D.ELEM_CURA_AGUA - 5.0, "vida %.1f → %.1f" % [vida0, g.health])

	# b) muro sobre la charca / el sitio donde bebe: llega pero no bebe («¡No puede beber!»)
	g = _escena_charca()
	j = g._jefe_elem
	var cubre: Array = []
	for c in CHARCA:
		cubre.append(c)
		cubre.append(c + Vector2i(-1, 0))
		cubre.append(c + Vector2i(-1, -1))
		cubre.append(c + Vector2i(-1, 1))
	_zona_muro(cubre)
	_pasos(g, 1500)
	_ok("7 con un muro sobre la charca no bebe y lo dice (no_pudo_beber = %d)" % j.no_pudo_beber, j.charcas_bebidas == 0 and j.no_pudo_beber >= 1 and g.health <= g.vida_max * 0.5 + 0.5, "vida %.1f, estado %s" % [g.health, str(j.estado)])
	# c) le ponen el muro mientras bebe
	_quitar_zonas()
	g = _escena_charca()
	j = g._jefe_elem
	for _i in range(1800):
		g._physics_process(DT)
		if j.estado == ElementalJefe.Modo.BEBIENDO:
			break
	var v1: float = g.health
	_zona_muro([j.celda_charca])
	_pasos(g, int((ElementalJefe.T_BEBER + 0.4) / DT))
	_ok("7 si le ponen el muro mientras bebe, no se cura", j.charcas_bebidas == 0 and g.health <= v1 + 1.0, "vida %.1f → %.1f" % [v1, g.health])

	# d) el muro entre él y una enredadera: esa no cura y su tirante se corta
	_montar()
	_poner_jugadora(Vector2i(8, 6))
	g = _nuevo(Vector2i(4, Y))
	j = g._jefe_elem
	var e1: Enredadera3D = _vid(_pos(Vector2i(9, Y)))
	var e2: Enredadera3D = _vid(_pos(Vector2i(4, 17)))
	g._vides = [e1, e2]
	g.health = g.vida_max * 0.5
	var h0: float = g.health
	g._efectos_elemental(1.0)
	_ok("7 sin muro, dos enredaderas vivas curan %d/s y tienen su tirante" % int(2.0 * Combate3D.ELEM_CURA_ENREDADERA), absf((g.health - h0) - 2.0 * Combate3D.ELEM_CURA_ENREDADERA) < 0.01 and g.n_tirantes() == 2, "+%.2f, tirantes %d" % [g.health - h0, g.n_tirantes()])
	_zona_muro(_columna(6, 9, 15))                                            # entre él (4, 12) y la de (9, 12); no corta la de (4, 17)
	h0 = g.health
	g._efectos_elemental(1.0)
	_ok("7 con un muro entre él y UNA enredadera, solo cura la otra (%d/s)" % int(Combate3D.ELEM_CURA_ENREDADERA), absf((g.health - h0) - Combate3D.ELEM_CURA_ENREDADERA) < 0.01, "+%.2f" % (g.health - h0))
	_ok("7 y el tirante de la cortada se va (queda 1)", g.n_tirantes() == 1 and not g._tirantes.has(e1.get_instance_id()) and g._tirantes.has(e2.get_instance_id()), "tirantes %d" % g.n_tirantes())
	_quitar_zonas()
	h0 = g.health
	g._efectos_elemental(1.0)
	_ok("7 al irse el muro vuelven la cura (+%d) y el tirante (2)" % int(2.0 * Combate3D.ELEM_CURA_ENREDADERA), absf((g.health - h0) - 2.0 * Combate3D.ELEM_CURA_ENREDADERA) < 0.01 and g.n_tirantes() == 2)
	# el normal no corta nada
	var normal := _nuevo(Vector2i(4, 6), false)
	var e3: Enredadera3D = _vid(_pos(Vector2i(9, 6)))
	normal._vides = [e3]
	normal.health = normal.vida_max * 0.5
	_zona_muro(_columna(6, 3, 9))
	var h1: float = normal.health
	normal._efectos_elemental(1.0)
	_ok("7 el normal con un muro de fuego en medio sigue curándose por su enredadera (+%d)" % int(Combate3D.ELEM_CURA_ENREDADERA), absf((normal.health - h1) - Combate3D.ELEM_CURA_ENREDADERA) < 0.01 and normal.n_tirantes() == 1)


# ---------------------------------------------------------------------------------------------------------------------
#  8 · Receta
# ---------------------------------------------------------------------------------------------------------------------

func _receta() -> void:
	_montar()
	var g: Combate3D = Combate3D.invocar_elemental_jefe(_m, _jug, _l, _pos(Vector2i(6, 6)), "El_epiteto_nuevo", "Otro_nombre")
	g.set_physics_process(false)
	var r: Dictionary = g.receta()
	_ok("8 la receta del jefe dice «elemental_jefe» y guarda epíteto y nombre", String(r.get("clase", "")) == "elemental_jefe" and String(r.get("epiteto", "")) == "El_epiteto_nuevo" and String(r.get("nombre_jefe", "")) == "Otro_nombre", str(r.get("clase", "")))
	var c2: Combate3D = Combate3D.recrear(r, _m, _jug, _l)
	_ok("8 recrear lo devuelve como jefe, con lo mismo", c2 != null and c2._jefe_elem != null and c2._jefe_elem.epiteto == "El_epiteto_nuevo" and c2._jefe_elem.nombre_jefe == "Otro_nombre")
	if c2 != null:
		c2.set_physics_process(false)
	var n: Combate3D = Combate3D.invocar_elemental(_m, _jug, _l, _pos(Vector2i(8, 8)))
	n.set_physics_process(false)
	var rn: Dictionary = n.receta()
	var n2: Combate3D = Combate3D.recrear(rn, _m, _jug, _l)
	_ok("8 el normal sigue siendo «elemental» y se recrea normal", String(rn.get("clase", "")) == "elemental" and n2 != null and n2._jefe_elem == null)
	ElementalJefe.JEFE_ELEMENTAL = false
	var off: Combate3D = Combate3D.invocar_elemental_jefe(_m, _jug, _l, _pos(Vector2i(10, 10)))
	off.set_physics_process(false)
	ElementalJefe.JEFE_ELEMENTAL = true
	_ok("8 con JEFE_ELEMENTAL = false sale un elemental normal", off._jefe_elem == null and off._jefe_capa != null)

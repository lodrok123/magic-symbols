extends SceneTree
## 2/12/2026 (Pablo: «haz que el elemental tenga un movimiento pesado»): EL MOVIMIENTO PESADO DEL ELEMENTAL JEFE (ElementalJefe, sección 9). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_elemental_pesado.gd
## Mide (y escribe el perfil velocidad-tiempo al arrancar y al frenar, para verlo en texto):
##   1. ARRANQUE: de 0 a su velocidad de marcha en ~T_ARRANQUE s (no en un fotograma) y el primer paso es corto.
##   2. FRENADO: si la IA deja de andar, no se para en seco: remata el paso en ~T_FRENADO s.
##   3. GIRO: el rumbo no gira más de GIRO_MAX_GRADOS_S (ni en un fotograma ni en total); una media vuelta tarda lo que toca.
##   4. PISADAS: temblor de cámara y polvo solo si la jugadora está cerca (más fuerte cuanto más cerca); la pisada con peso solo si anda de verdad.
##   5. ANIMACIÓN: la velocidad del clip de andar sigue a la velocidad real (acelera con él).
##   6. NADA de esto sentado, aturdido, en la presentación o bebiendo; y el elemental NORMAL no cambia (arranca a su velocidad en el primer fotograma, sin temblor ni polvo).

const DT: float = 1.0 / 60.0
const S: float = 2.3
const LADO: int = 24
const Y: int = 12

class MundoFalso extends Node3D:
	var _lado: int = 24
	var _helada: Dictionary = {}
	var _bloqueadas: Dictionary = {}
	var _mapa: PackedStringArray = []
	func _letra(c: Vector2i) -> String:
		return String(_mapa[c.y][c.x])
	func _al_impactar(_elemento: String, _punto: Vector3) -> void:
		pass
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
	_arranque_y_frenado()
	_giro()
	_pisadas()
	_animacion()
	_no_pesa()
	_normal()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _montar() -> void:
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
			f += "#" if (x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1) else "."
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


## La jugadora huye al este manteniéndose a 8 u de él (dentro de RADIO_SOLTAR = 10 u, fuera del rango de golpe): así anda sin parar.
func _persigue(g: Combate3D) -> void:
	_jug.position = g.position + Vector3(8.0, 0.0, 0.0)
	g.objetivo = _jug
	g.estado = "persigue"
	g.vista_perdida = 0.0


## Un jefe que persigue a una jugadora lejana al este (a ~16 u: no llega a pegarle en el tiempo de la prueba).
func _escena_marcha() -> Combate3D:
	_montar()
	_poner_jugadora(Vector2i(10, Y))
	var g := _nuevo(Vector2i(3, Y))
	_persigue(g)
	return g


## Avanza n fotogramas y devuelve la velocidad real (u/s) de cada uno (desplazamiento / DT).
func _vels(g: Combate3D, n: int) -> Array:
	var r: Array = []
	for _i in range(n):
		var antes: Vector3 = g.position
		_persigue(g)
		g._physics_process(DT)
		r.append(Vector2(g.position.x - antes.x, g.position.z - antes.z).length() / DT)
	return r


func _arranque_y_frenado() -> void:
	var g := _escena_marcha()
	var j: ElementalJefe = g._jefe_elem
	var vmax: float = ElementalJefe.velocidad_marcha()
	var v: Array = _vels(g, 150)
	print("   perfil de arranque (u/s cada 0,1 s): ", _perfil(v, 6))
	_ok("1 velocidad de marcha del jefe = %.2f u/s (la del normal es %.2f)" % [vmax, Combate3D.VEL_PERSEGUIR * Combate3D.ELEM_VEL], vmax <= Combate3D.VEL_PERSEGUIR * Combate3D.ELEM_VEL + 0.001 and vmax > 1.0)
	_ok("1 el primer fotograma no da la velocidad de golpe (< 10 % de la de marcha)", float(v[0]) < vmax * 0.10, "%.3f" % float(v[0]))
	var t_alcanza: float = -1.0
	for i in range(v.size()):
		if float(v[i]) >= vmax * 0.97:
			t_alcanza = float(i + 1) * DT
			break
	_ok("1 llega a su velocidad en ≈ T_ARRANQUE (%.2f s)" % ElementalJefe.T_ARRANQUE, t_alcanza > ElementalJefe.T_ARRANQUE * 0.85 and t_alcanza < ElementalJefe.T_ARRANQUE * 1.25, "%.2f s" % t_alcanza)
	var monotona: bool = true
	for i in range(1, int(ElementalJefe.T_ARRANQUE / DT)):
		if float(v[i]) < float(v[i - 1]) - 0.001:
			monotona = false
	_ok("1 y acelera sin saltos (creciente y sin pasos de más de a·DT·2)", monotona and absf(float(v[30]) - float(v[29])) < vmax / ElementalJefe.T_ARRANQUE * DT * 2.0)
	_ok("1 ya a su velocidad no pasa de la de marcha", float(v[149]) <= vmax * 1.01 and float(v[149]) >= vmax * 0.97, "%.3f" % float(v[149]))
	# 2. frenado: la IA deja de andar (bloqueo de ataque), el cuerpo remata el paso
	var x_ant: float = g.position.x
	var f: Array = []
	g._ataque = 5.0
	g._t_anim = 5.0
	for _i in range(60):
		var antes: Vector3 = g.position
		g._physics_process(DT)
		f.append(Vector2(g.position.x - antes.x, g.position.z - antes.z).length() / DT)
	print("   perfil de frenado (u/s cada 0,1 s): ", _perfil(f, 6))
	var rec: float = g.position.x - x_ant
	var t_para: float = -1.0
	for i in range(f.size()):
		if float(f[i]) < 0.02:
			t_para = float(i) * DT
			break
	_ok("2 no se para en seco: el primer fotograma sin andar aún lleva > 80 % de la velocidad", float(f[0]) > vmax * 0.8, "%.3f" % float(f[0]))
	_ok("2 se para en ≈ T_FRENADO (%.2f s)" % ElementalJefe.T_FRENADO, t_para > ElementalJefe.T_FRENADO * 0.8 and t_para < ElementalJefe.T_FRENADO * 1.2, "%.2f s" % t_para)
	_ok("2 el remate es corto (≈ v·T/2 = %.2f u)" % (vmax * ElementalJefe.T_FRENADO * 0.5), absf(rec - vmax * ElementalJefe.T_FRENADO * 0.5) < 0.12, "%.2f u" % rec)
	_ok("2 parado del todo: velocidad y rumbo a cero", j.velocidad == 0.0 and j.rumbo == Vector3.ZERO)


func _perfil(v: Array, cada: int) -> String:
	var s: PackedStringArray = []
	var i: int = cada - 1
	while i < v.size():
		s.append("%.2f" % float(v[i]))
		i += cada
	return " ".join(s)


func _giro() -> void:
	_montar()
	var g := _nuevo(Vector2i(10, Y))
	var j: ElementalJefe = g._jefe_elem
	var vmax: float = ElementalJefe.velocidad_marcha()
	var tope_f: float = ElementalJefe.GIRO_MAX_GRADOS_S * DT
	# Va al este a su velocidad y de pronto lo mandan al oeste (media vuelta): el rumbo gira a lo sumo GIRO_MAX_GRADOS_S.
	for _i in range(90):
		j.tick(DT)
		j.paso_pesado(Vector3(1, 0, 0) * vmax / ElementalJefe.K_VEL * DT, DT)
	var max_f: float = 0.0
	var antes: Vector3 = j.rumbo
	var t: float = 0.0
	var v_min: float = 99.0
	while j.rumbo.angle_to(Vector3(-1, 0, 0)) > 0.01 and t < 5.0:
		j.tick(DT)
		j.paso_pesado(Vector3(-1, 0, 0) * vmax / ElementalJefe.K_VEL * DT, DT)
		max_f = maxf(max_f, rad_to_deg(antes.angle_to(j.rumbo)))
		antes = j.rumbo
		t += DT
		v_min = minf(v_min, j.velocidad)
	var t_ideal: float = 180.0 / ElementalJefe.GIRO_MAX_GRADOS_S
	print("   media vuelta: %.2f s (ideal %.2f s), máximo %.2f °/fotograma (tope %.2f), velocidad mínima %.2f" % [t, t_ideal, max_f, tope_f, v_min])
	_ok("3 el giro por fotograma no pasa de GIRO_MAX_GRADOS_S (%.0f °/s = %.2f °/fotograma)" % [ElementalJefe.GIRO_MAX_GRADOS_S, tope_f], max_f <= tope_f + 0.01, "%.3f °" % max_f)
	_ok("3 la media vuelta no es instantánea: tarda ≈ 180° / GIRO_MAX", t >= t_ideal * 0.95 and t <= t_ideal * 1.15, "%.2f s" % t)
	_ok("3 y el cuerpo mira por el rumbo limitado (no por el pedido)", is_equal_approx(g.mirada.angle_to(j.rumbo), 0.0))
	# un giro pequeño (menos que el tope) se hace en un fotograma
	var j2_rumbo: Vector3 = j.rumbo
	j.tick(DT)
	j.paso_pesado(j2_rumbo.rotated(Vector3.UP, deg_to_rad(0.5)) * 0.03, DT)
	_ok("3 un cambio de rumbo menor que el tope se sigue sin retraso", j.rumbo.angle_to(j2_rumbo.rotated(Vector3.UP, deg_to_rad(0.5))) < 0.001)


func _pisadas() -> void:
	_montar()
	var g := _nuevo(Vector2i(10, Y))
	var j: ElementalJefe = g._jefe_elem
	_ok("4 la zancada del sonido del jefe es la del normal × ZANCADA_K", is_equal_approx(g.zancada_sonido, 1.8 * ElementalJefe.ZANCADA_K), "%.2f" % g.zancada_sonido)
	# parado no hay pisada con peso
	_ok("4 parado no pisa con peso (suena el paso de siempre)", not j.al_pisada() and j.pisadas == 0)
	# andando a su velocidad: cerca, medio y lejos
	j.velocidad = ElementalJefe.velocidad_marcha()
	j.rumbo = Vector3(1, 0, 0)
	var polvo0: int = int(Sensacion3D.cuenta.get("polvo", 0))
	_poner_jugadora(Vector2i(11, Y))
	var d_cerca: float = g._dist(_jug.position)
	_ok("4 pisada con la jugadora pegada: da el sonido grave, temblor fuerte y polvo", j.al_pisada() and j.pisadas == 1 and j.ultimo_temblor_paso > ElementalJefe.TEMBLOR_PASO * 0.6 and j.polvos_paso == 1, "d=%.1f temblor %.3f" % [d_cerca, j.ultimo_temblor_paso])
	var t_cerca: float = j.ultimo_temblor_paso
	_poner_jugadora(Vector2i(15, Y))
	var d_media: float = g._dist(_jug.position)
	j.al_pisada()
	var t_media: float = j.ultimo_temblor_paso
	_ok("4 más lejos, más flojo (d=%.1f: %.3f < d=%.1f: %.3f) pero aún se nota" % [d_media, t_media, d_cerca, t_cerca], t_media > 0.0 and t_media < t_cerca and d_media < ElementalJefe.RADIO_TEMBLOR_PASO)
	var temb0: int = j.temblores_paso
	var polvos0: int = j.polvos_paso
	_poner_jugadora(Vector2i(22, Y))
	var d_lejos: float = g._dist(_jug.position)
	j.al_pisada()
	_ok("4 lejos (d=%.1f ≥ %.0f u) la pisada no sacude la cámara ni levanta polvo, pero sigue sonando" % [d_lejos, ElementalJefe.RADIO_TEMBLOR_PASO], d_lejos >= ElementalJefe.RADIO_POLVO_PASO and j.ultimo_temblor_paso == 0.0 and j.temblores_paso == temb0 and j.polvos_paso == polvos0 and j.pisadas == 3)
	_ok("4 el polvo pasó por Sensacion3D (cuenta +%d)" % (j.polvos_paso), int(Sensacion3D.cuenta.get("polvo", 0)) - polvo0 == j.polvos_paso, "%d" % (int(Sensacion3D.cuenta.get("polvo", 0)) - polvo0))
	# de punta a punta: caminando hacia una jugadora cercana, el número de pisadas sale de la distancia / zancada
	_montar()
	_poner_jugadora(Vector2i(10, Y))
	g = _nuevo(Vector2i(3, Y))
	j = g._jefe_elem
	var x0: float = g.position.x
	for _i in range(240):
		_persigue(g)
		g._physics_process(DT)
	var recorrido: float = g.position.x - x0
	var esperadas: int = int(recorrido / g.zancada_sonido)
	_ok("4 andando 4 s hace una pisada con peso cada zancada (%.1f u / %.2f u → %d)" % [recorrido, g.zancada_sonido, esperadas], absi(j.pisadas - esperadas) <= 1 and j.pisadas >= 1, "%d pisadas" % j.pisadas)
	_ok("4 a unas 16 u de ella al empezar: el temblor sube al acercarse (la última pisada tiene temblor)", j.temblores_paso >= 1 and j.ultimo_temblor_paso > 0.0, "%d temblores, último %.3f, d=%.1f" % [j.temblores_paso, j.ultimo_temblor_paso, g._dist(_jug.position)])


func _animacion() -> void:
	var j := ElementalJefe.new()
	var dur: float = 5.5
	j.velocidad = 0.1
	var a0: float = j.vel_anim(dur)
	j.velocidad = ElementalJefe.velocidad_marcha() * 0.5
	var a1: float = j.vel_anim(dur)
	j.velocidad = ElementalJefe.velocidad_marcha()
	var a2: float = j.vel_anim(dur)
	print("   animación (clip de %.1f s): parado %.2f · a mitad %.2f · a su velocidad %.2f" % [dur, a0, a1, a2])
	_ok("5 la animación de andar acelera con él (parado ≤ mitad < marcha)", a0 <= ElementalJefe.ANIM_MIN + 0.001 and a1 > a0 and a2 > a1 * 1.5)
	# sin patinar: u recorridas por ciclo = velocidad · duración / velocidad de animación = zancada del modelo grande
	_ok("5 sin patinar: a su velocidad un ciclo del clip recorre ELEM_ZANCADA_WALK × ZANCADA_K", absf(ElementalJefe.velocidad_marcha() * dur / a2 - Combate3D.ELEM_ZANCADA_WALK * ElementalJefe.ZANCADA_K) < 0.01)


func _no_pesa() -> void:
	_montar()
	var g := _nuevo(Vector2i(10, Y))
	var j: ElementalJefe = g._jefe_elem
	var paso := Vector3(1, 0, 0) * 0.03
	j._sentado = true
	_ok("6 sentado: el paso pasa tal cual y no hay pisada con peso", j.paso_pesado(paso, DT) == paso and not j.al_pisada())
	j._sentado = false
	g.stun_timer = 1.0
	_ok("6 aturdido: igual", j.paso_pesado(paso, DT) == paso and not j.al_pisada() and j.velocidad == 0.0)
	g.stun_timer = 0.0
	g.congelado = 1.0
	_ok("6 congelado: igual", j.paso_pesado(paso, DT) == paso and not j.al_pisada())
	g.congelado = 0.0
	j.estado = ElementalJefe.Modo.BEBIENDO
	_ok("6 bebiendo: igual", j.paso_pesado(paso, DT) == paso and not j.al_pisada())
	j.estado = ElementalJefe.Modo.LIBRE
	j._durmiendo = true
	_ok("6 dormido (presentación): igual", j.paso_pesado(paso, DT) == paso and not j.al_pisada())
	j._durmiendo = false
	var sec := SecuenciaJefe.new()
	j.secuencia = sec
	j._abierta = false
	_ok("6 en la secuencia de presentación (combate sin abrir): igual", j.paso_pesado(paso, DT) == paso and not j.al_pisada())
	j._abierta = true
	j._inercia_tick(DT)
	_ok("6 con el combate abierto sí pesa", j.paso_pesado(paso, DT).length() < paso.length() * 0.2)
	j.secuencia = null
	# parado: tick sin movimiento no desliza ni se mueve
	_parar_nada(g, j)


func _parar_nada(g: Combate3D, j: ElementalJefe) -> void:
	j._parar_pesado()
	var p: Vector3 = g.position
	for _i in range(30):
		j.tick(DT)
	_ok("6 quieto sin que lo muevan: no se desliza solo", g.position == p and j.velocidad == 0.0)


func _normal() -> void:
	_montar()
	_poner_jugadora(Vector2i(10, Y))
	var g := _nuevo(Vector2i(3, Y), false)
	_ok("7 el normal no lleva ElementalJefe ni cambia su zancada de sonido", g._jefe_elem == null and is_equal_approx(g.zancada_sonido, 1.8))
	var v: Array = _vels(g, 5)
	var esperada: float = Combate3D.VEL_PERSEGUIR * Combate3D.ELEM_VEL
	_ok("7 el normal arranca a su velocidad en el primer fotograma (%.2f u/s)" % esperada, absf(float(v[0]) - esperada) < 0.02 and absf(float(v[4]) - esperada) < 0.02, "%.3f %.3f" % [float(v[0]), float(v[4])])
	var temb: int = int(Sensacion3D.cuenta.get("cuerpo_grande", 0))
	for _i in range(240):
		_persigue(g)
		g._physics_process(DT)
	_ok("7 el normal no da temblor de cuerpo grande al andar", int(Sensacion3D.cuenta.get("cuerpo_grande", 0)) == temb)
	# y para en seco (sin remate)
	g._ataque = 5.0
	g._t_anim = 5.0
	var p: Vector3 = g.position
	g._physics_process(DT)
	_ok("7 el normal se para en seco al dejar de andar", g.position.distance_to(p) < 0.0001)

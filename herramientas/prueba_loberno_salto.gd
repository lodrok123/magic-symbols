extends "res://herramientas/escenario_base.gd"
## 5/12/2026 · EL LOBERNO SALTA (enemigos/loberno_salto.gd, decisión de Pablo). Sobre la ArenaCombate real, con un loberno de verdad (emberheart.glb + MarchaCuadrupedo3D) y la jugadora de verdad:
##   1 a 4,6 u y con línea libre se agazapa LOBERNO_SALTO_AVISO s quieto; el aviso es ROJO (no morado), rectangular, con la franja hasta la posición de la jugadora + 1 u, y dura hasta el aterrizaje;
##   2 salta en LOBERNO_SALTO_VUELO s, alcanza a una jugadora quieta (16 de daño y empuje) y queda vendido LOBERNO_SALTO_DESCANSO s; el enfriamiento corre desde el aterrizaje (LOBERNO_SALTO_CD);
##   3 una jugadora que se aparta de lado durante el aviso no recibe daño (el salto no corrige en el aire);
##   4 la voltereta en los últimos 0,25 s del aviso da tiempo bruja y no recibe daño; demasiado pronto no da premio;
##   5 la guardia lo para (sin daño, gasta 16 de aguante) y la guardia perfecta lo aturde;
##   6 contra un muro se para ahí: no lo atraviesa;
##   7 a 1,5 u no salta: muerde (20); a 7 u (fuera de MAX) tampoco;
##   8 el coordinador de encuentros: con tres lobernos, como mucho 2 a la vez agazapados o en el aire;
##   9 un impacto durante el aviso lo corta (sin salto, sin daño, aviso fuera, enfriamiento corto); la receta del reintento (G1) lo recrea con su salto.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_loberno_salto.gd

const CASILLA_L := Vector2i(14, 11)             ## el loberno: el sur de la arena, lejos de la caja (8,10) y del Mouro (6,7) (como el guerrero de prueba_guardia)
const Fase = LobernoSalto.Fase
var _j: Jugador3D = null
var _gd: Guardia = null
var _medidas: Dictionary = {}


func _loberno(c: Vector2i = CASILLA_L) -> Combate3D:
	var r: Dictionary = {"clase": "combate", "id": "loberno", "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "P_loberno", "nombre": "loberno",
		"debil": "", "resiste": "", "fijo": false, "quieto": false, "premia_tinta": true, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	var g: Combate3D = Combate3D.recrear(r, maqueta as Node3D, jugador as Jugador3D, lanzador)
	if g != null:
		g.health = 1.0e6
		g.vida_max = 1.0e6
	return g


func _quitar(g: Combate3D) -> void:
	if g != null and is_instance_valid(g):
		g._quitar_aviso()
		g.retirar()


func _poner(p: Vector3) -> void:
	_j.global_position = Vector3(p.x, _j.global_position.y, p.z)
	_j._empuje = Vector3.ZERO


func _reset() -> void:
	for k in [KEY_C, KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_F, KEY_SPACE, KEY_CTRL]:
		_tecla(k as Key, false)
	Guardia.ACTIVA = true
	Engine.time_scale = 1.0
	CoordinadorEncuentro.reiniciar()
	_j.bloqueado = false
	_j.vida = 1.0e6
	_j._t_inv = 0.0
	_j._t_golpe = 0.0
	_j._t_roll = 0.0
	_j._roll_cd = 0.0
	_j._empuje = Vector3.ZERO
	_gd.reiniciar()
	_gd.paradas = 0
	_gd.perfectas = 0
	_gd.rotas = 0
	await avanzar(3)


func _alzar() -> void:
	_tecla(KEY_C, true)
	for _i in range(4):
		await avanzar(1)
		if _gd.levantada:
			break


func _bajar() -> void:
	_tecla(KEY_C, false)
	await avanzar(2)


## Un loberno nuevo con la jugadora quieta `dist` u al oeste de él. Sin que el loberno haya tenido ni un fotograma (la IA arranca al avanzar).
func _montar(dist: float) -> Combate3D:
	await _reset()
	var g: Combate3D = _loberno()
	if g == null or g._salto == null:
		_ok("0 hay un loberno con salto (modelo emberheart.glb)", false)
		return null
	_poner(g.position + Vector3(-dist, 0.0, 0.0))
	return g


## Avanza fotograma a fotograma hasta que su fase sea `f` (máx `max_s` s). Devuelve los s que tardó o -1.
func _hasta(g: Combate3D, f: int, max_s: float) -> float:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		if g._salto.fase == f:
			return reloj.t - t0
		await avanzar(1)
	return -1.0


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	for id in ["escudo_a", "escudo_b", "coraza_arena", "limo_brasa_arena"]:
		var n: Node = z.nodo(id) if z != null else null
		if n is Combate3D:
			(n as Combate3D).retirar()
	for id in ["tumba_arena", "mouro_arena", "compana_arena"]:
		var m: Node = z.nodo(id) if z != null else null
		if m is Combate3D:
			(m as Combate3D).retirar()
		elif m != null:
			m.queue_free()
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and is_instance_valid(n):
			(n as Combate3D).retirar()
	_j = jugador as Jugador3D
	_j.vida = 1.0e6
	await avanzar(5)
	_gd = _j.guardia
	_ok("0 la jugadora tiene guardia", _gd != null)
	if _gd == null:
		return
	await _caso_ciclo_completo()
	await _caso_de_lado()
	await _caso_voltereta()
	await _caso_guardia()
	await _caso_guardia_perfecta()
	await _caso_muro()
	await _caso_rangos()
	await _caso_coordinador()
	await _caso_interrupcion_y_receta()
	print("VALORES: MIN %.1f · MAX %.1f · AVISO %.2f · VUELO %.2f · DANO %.0f · DESCANSO %.2f · CD %.1f · CD_CORTADO %.1f · PASADO %.1f · ANCHO %.2f · ALTO %.2f" % [
		LobernoSalto.LOBERNO_SALTO_MIN, LobernoSalto.LOBERNO_SALTO_MAX, LobernoSalto.LOBERNO_SALTO_AVISO, LobernoSalto.LOBERNO_SALTO_VUELO, LobernoSalto.LOBERNO_SALTO_DANO,
		LobernoSalto.LOBERNO_SALTO_DESCANSO, LobernoSalto.LOBERNO_SALTO_CD, LobernoSalto.LOBERNO_SALTO_CD_CORTADO, LobernoSalto.LOBERNO_SALTO_PASADO, LobernoSalto.LOBERNO_SALTO_ANCHO, LobernoSalto.LOBERNO_SALTO_ALTO])
	for k in _medidas:
		print("MEDIDA %s: %s" % [k, str(_medidas[k])])


# ---------------------------------------------------------------------------------------------------------------------
#  1 y 2 · aviso, franja, vuelo, daño, vendido y enfriamiento
# ---------------------------------------------------------------------------------------------------------------------

func _caso_ciclo_completo() -> void:
	var g: Combate3D = await _montar(4.6)
	if g == null:
		return
	var s: LobernoSalto = g._salto
	var t_agaz: float = await _hasta(g, Fase.AGAZAPADO, 3.0)
	_ok("1 a 4,6 u y con línea libre se agazapa (tardó %.2f s)" % t_agaz, t_agaz >= 0.0)
	if t_agaz < 0.0:
		_quitar(g)
		return
	var av: AvisoAtaque3D = g._aviso
	_ok("1 hay aviso en el suelo", av != null and is_instance_valid(av))
	if av != null and is_instance_valid(av):
		var al_j: Vector3 = _j.position - g.position
		al_j.y = 0.0
		var d0: float = al_j.length()
		var u: Vector3 = al_j.normalized()
		var lado: Vector3 = Vector3(-u.z, 0.0, u.x)
		_ok("1 el aviso es ROJO (no imparable: la guardia lo para y la voltereta lo esquiva)", not av.imparable and av.forma == "rect")
		_ok("1 la franja sale de los pies del loberno (%.2f u) hacia la jugadora (cos %.4f)" % [Vector2(av.centro.x - g.position.x, av.centro.z - g.position.z).length(), av.dir.dot(u)],
			Vector2(av.centro.x - g.position.x, av.centro.z - g.position.z).length() < 0.05 and av.dir.dot(u) > 0.999)
		_ok("1 llega hasta la posición de la jugadora + %.1f u (largo %.2f, esperado %.2f)" % [LobernoSalto.LOBERNO_SALTO_PASADO, av.largo, d0 + LobernoSalto.LOBERNO_SALTO_PASADO],
			absf(av.largo - (d0 + LobernoSalto.LOBERNO_SALTO_PASADO)) < 0.05 and s.largo == av.largo)
		_ok("1 mitad del ancho %.2f u y sin zona por detrás" % av.ancho, absf(av.ancho - LobernoSalto.LOBERNO_SALTO_ANCHO) < 0.001 and av.atras == 0.0)
		var cae: Vector3 = _j.position + u * LobernoSalto.LOBERNO_SALTO_PASADO
		_ok("1 cubre a la jugadora y el punto de caída; no cubre 0,25 u más allá ni de lado a 0,9 u", av.contiene(_j.position) and av.contiene(cae - u * 0.05) and not av.contiene(cae + u * 0.25) and not av.contiene(_j.position + lado * 0.9) and av.contiene(_j.position + lado * 0.6))
		_ok("1 dura hasta el aterrizaje: AVISO + VUELO = %.2f s (t_impacto %.2f)" % [LobernoSalto.LOBERNO_SALTO_AVISO + LobernoSalto.LOBERNO_SALTO_VUELO, av.t_impacto], absf(av.t_impacto - (LobernoSalto.LOBERNO_SALTO_AVISO + LobernoSalto.LOBERNO_SALTO_VUELO)) < 0.02)
		_ok("1 y la esquiva perfecta son los últimos %.2f s (VENTANA_CUERPO)" % AvisoAtaque3D.VENTANA_CUERPO, absf(av.ventana - AvisoAtaque3D.VENTANA_CUERPO) < 0.001)
	_ok("1 mientras se agazapa no se mueve y mantiene el golpe en camino (ficha del coordinador)", g.moviendo == 0 and g._golpe_pendiente and CoordinadorEncuentro.tiene(g))
	var pos0: Vector3 = g.position
	var vida0: float = _j.vida
	var t_ini: float = reloj.t
	var t_vuelo: float = await _hasta(g, Fase.VUELO, 2.0)
	var t_agazapado: float = reloj.t - t_ini
	_ok("1 se queda agazapado LOBERNO_SALTO_AVISO = %.2f s (medido %.2f s, un fotograma de margen)" % [LobernoSalto.LOBERNO_SALTO_AVISO, t_agazapado], absf(t_agazapado - LobernoSalto.LOBERNO_SALTO_AVISO) < 0.07)
	_ok("1 y quieto: no se ha movido (%.3f u)" % Vector2(g.position.x - pos0.x, g.position.z - pos0.z).length(), Vector2(g.position.x - pos0.x, g.position.z - pos0.z).length() < 0.02)
	_medidas["agazapado (s)"] = snappedf(t_agazapado, 0.01)
	var y_max: float = 0.0
	var t_v0: float = reloj.t
	var empuje_max: float = 0.0
	var vida_antes: float = _j.vida
	while s.fase == Fase.VUELO and reloj.t - t_v0 < 1.0:
		y_max = maxf(y_max, g._salto_y)
		await avanzar(1)
	var t_aire: float = reloj.t - t_v0
	_ok("2 está en el aire LOBERNO_SALTO_VUELO = %.2f s (medido %.2f s)" % [LobernoSalto.LOBERNO_SALTO_VUELO, t_aire], absf(t_aire - LobernoSalto.LOBERNO_SALTO_VUELO) < 0.07)
	_ok("2 con un arco vertical del modelo de %.2f u (tope %.2f)" % [y_max, LobernoSalto.LOBERNO_SALTO_ALTO], y_max > LobernoSalto.LOBERNO_SALTO_ALTO * 0.6 and y_max <= LobernoSalto.LOBERNO_SALTO_ALTO + 0.001)
	_ok("2 y al aterrizar el arco vuelve a 0 (%.3f)" % g._salto_y, g._salto_y == 0.0)
	var recorrido: float = Vector2(g.position.x - pos0.x, g.position.z - pos0.z).length()
	_ok("2 aterriza donde decía la franja: recorrió %.2f u de %.2f" % [recorrido, s.largo], absf(recorrido - s.largo) < 0.2 and absf(s.recorrido - s.largo) < 0.2)
	_medidas["vuelo (s)"] = snappedf(t_aire, 0.01)
	_medidas["recorrido / franja (u)"] = "%.2f / %.2f" % [recorrido, s.largo]
	_ok("2 alcanza a la jugadora quieta: %.0f de daño (vida %.0f → %.0f)" % [LobernoSalto.LOBERNO_SALTO_DANO, vida0, _j.vida], absf((vida0 - _j.vida) - LobernoSalto.LOBERNO_SALTO_DANO) < 0.01 and s.aciertos == 1)
	_ok("2 y la empuja (_empuje %.2f)" % _j._empuje.length(), _j._empuje.length() > 0.1)
	await avanzar(1)
	_ok("2 la ficha del coordinador se suelta al aterrizar (el golpe en camino pasa a false)", not g._golpe_pendiente and not CoordinadorEncuentro.tiene(g))
	# vendido
	var t_ater: float = reloj.t
	_ok("2 tras caer está en DESCANSO y enfriándose (cd %.2f ≈ %.1f)" % [s.cd, LobernoSalto.LOBERNO_SALTO_CD], s.fase == Fase.DESCANSO and absf(s.cd - LobernoSalto.LOBERNO_SALTO_CD) < 0.1)
	var pos_d: Vector3 = g.position
	var ataco: bool = false
	var t_d: float = 0.0
	var vida_d: float = _j.vida
	# la jugadora se queda a 0,8 u de él: a su alcance de mordisco (RANGO_ATAQUE 1,2), y aun así no ataca ni se aparta
	_poner(g.position + Vector3(-0.8, 0.0, 0.0))
	while s.fase == Fase.DESCANSO and t_d < 3.0:
		_j._t_inv = 0.0
		await avanzar(1)
		t_d = reloj.t - t_ater
		if s.fase == Fase.DESCANSO:                                  # (el fotograma en que acaba el vendido ya es la IA de siempre)
			ataco = ataco or g._golpe_pendiente or g._carga > 0.0 or _j.vida < vida_d
	_ok("2 vendido LOBERNO_SALTO_DESCANSO = %.2f s (medido %.2f s)" % [LobernoSalto.LOBERNO_SALTO_DESCANSO, t_d], absf(t_d - LobernoSalto.LOBERNO_SALTO_DESCANSO) < 0.07)
	_ok("2 y en ese rato no ataca ni se aparta (se movió %.3f u, golpe %s)" % [Vector2(g.position.x - pos_d.x, g.position.z - pos_d.z).length(), str(ataco)], not ataco and Vector2(g.position.x - pos_d.x, g.position.z - pos_d.z).length() < 0.02)
	_medidas["vendido (s)"] = snappedf(t_d, 0.01)
	# enfriamiento: la jugadora se queda a 4,6 u (dentro del rango de salto) y el loberno no vuelve a agazaparse hasta cumplirse LOBERNO_SALTO_CD desde que aterrizó
	var t_nuevo: float = -1.0
	var intentos: int = 0
	while reloj.t - t_ater < LobernoSalto.LOBERNO_SALTO_CD + 3.0:
		_poner(g.position + Vector3(-4.6, 0.0, 0.0))
		_j._t_inv = 0.0
		await avanzar(1)
		if s.fase == Fase.AGAZAPADO:
			t_nuevo = reloj.t - t_ater
			break
		intentos += 1
	_ok("2 no salta de nuevo antes de LOBERNO_SALTO_CD (%.1f s desde que aterrizó): lo hizo a los %.2f s" % [LobernoSalto.LOBERNO_SALTO_CD, t_nuevo], t_nuevo >= LobernoSalto.LOBERNO_SALTO_CD - 0.07 and t_nuevo <= LobernoSalto.LOBERNO_SALTO_CD + 0.5)
	_medidas["enfriamiento medido desde el aterrizaje (s)"] = snappedf(t_nuevo, 0.01)
	_quitar(g)
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  3 · se aparta de lado
# ---------------------------------------------------------------------------------------------------------------------

func _caso_de_lado() -> void:
	var g: Combate3D = await _montar(4.6)
	if g == null:
		return
	var s: LobernoSalto = g._salto
	if await _hasta(g, Fase.AGAZAPADO, 3.0) < 0.0:
		_ok("3 se agazapa", false)
		_quitar(g)
		return
	var vida0: float = _j.vida
	_poner(_j.position + Vector3(0.0, 0.0, 2.0))                    # 2 u de lado, bien fuera de la franja (0,7 de mitad)
	var av: AvisoAtaque3D = g._aviso
	_ok("3 de lado queda fuera de la franja", av != null and not av.contiene(_j.position))
	await _hasta(g, Fase.DESCANSO, 3.0)
	_ok("3 el salto no corrige en el aire: aterrizó (saltos %d) y la que se apartó no recibe daño (vida %.0f → %.0f)" % [s.saltos, vida0, _j.vida], s.saltos == 1 and s.aciertos == 0 and _j.vida == vida0)
	_ok("3 aterrizó donde decía la franja, no donde estaba ella ahora: a %.2f u de la franja" % absf(Vector3(g.position.x - _j.position.x, 0.0, g.position.z - _j.position.z).length()), absf(g.position.z - g.casa.z) < 0.3)
	_quitar(g)
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  4 · voltereta
# ---------------------------------------------------------------------------------------------------------------------

func _caso_voltereta() -> void:
	# demasiado pronto (en pleno agazapado): rueda pero no hay premio
	var g: Combate3D = await _montar(4.6)
	if g == null:
		return
	if await _hasta(g, Fase.AGAZAPADO, 3.0) < 0.0:
		_ok("4 se agazapa", false)
		_quitar(g)
		return
	var veces0: int = TiempoBruja.veces
	await avanzar(3)
	var av: AvisoAtaque3D = g._aviso
	_ok("4 con el salto aún lejos (quedan %.2f s > %.2f) rodar no da premio" % [av.queda() if av != null else -1.0, AvisoAtaque3D.VENTANA_CUERPO], av != null and av.queda() > AvisoAtaque3D.VENTANA_CUERPO)
	_j._iniciar_voltereta(Vector3(0, 0, 1))
	_ok("4 y no abre el tiempo bruja", TiempoBruja.veces == veces0 and not TiempoBruja.activa())
	_quitar(g)
	await avanzar(10)
	# a tiempo: ya con él en el aire y a ≤ 0,25 s del aterrizaje
	g = await _montar(4.6)
	if g == null:
		return
	var s: LobernoSalto = g._salto
	if await _hasta(g, Fase.VUELO, 4.0) < 0.0:
		_ok("4 salta", false)
		_quitar(g)
		return
	var vida0: float = _j.vida
	var veces1: int = TiempoBruja.veces
	var perf0: int = _j.esquivas_perfectas
	var av2: AvisoAtaque3D = g._aviso
	var n: int = 0
	while s.fase == Fase.VUELO and av2 != null and is_instance_valid(av2) and av2.queda() > AvisoAtaque3D.VENTANA_CUERPO - 0.05 and n < 30:
		await avanzar(1)
		n += 1
	var queda: float = av2.queda() if av2 != null and is_instance_valid(av2) else -1.0
	_ok("4 en el aire con %.2f s para el aterrizaje (dentro de la ventana de %.2f s)" % [queda, AvisoAtaque3D.VENTANA_CUERPO], s.fase == Fase.VUELO and queda <= AvisoAtaque3D.VENTANA_CUERPO)
	_j._iniciar_voltereta(Vector3(0, 0, 1))
	_ok("4 rodar en la ventana abre el tiempo bruja (esquiva perfecta)", TiempoBruja.activa() and TiempoBruja.veces == veces1 + 1 and _j.esquivas_perfectas == perf0 + 1)
	await _hasta(g, Fase.DESCANSO, 3.0)
	_ok("4 y el aterrizaje no le hace daño (vida %.0f → %.0f)" % [vida0, _j.vida], _j.vida == vida0)
	_quitar(g)
	var t_b: float = 0.0
	while TiempoBruja.activa() and t_b < 6.0:
		await avanzar(1)
		t_b += 1.0 / 30.0
	Engine.time_scale = 1.0
	await avanzar(10)


# ---------------------------------------------------------------------------------------------------------------------
#  5 · guardia
# ---------------------------------------------------------------------------------------------------------------------

func _caso_guardia() -> void:
	var g: Combate3D = await _montar(4.6)
	if g == null:
		return
	var s: LobernoSalto = g._salto
	if await _hasta(g, Fase.AGAZAPADO, 3.0) < 0.0:
		_ok("5 se agazapa", false)
		_quitar(g)
		return
	await _alzar()                                                   # 0,9 s antes del golpe: fuera de la ventana perfecta (0,2 s)
	await avanzar_s(0.3)
	var vida0: float = _j.vida
	var antes: float = _gd.aguante
	var par0: int = _gd.paradas
	var t_ant: float = antes
	var t_g: float = reloj.t
	while s.fase != Fase.DESCANSO and s.fase != Fase.LIBRE and reloj.t - t_g < 3.0:
		t_ant = _gd.aguante
		await avanzar(1)
	var gasto: float = t_ant - _gd.aguante
	_ok("5 la guardia lo para: sin daño (vida %.0f → %.0f) y cuenta como parada (%d)" % [vida0, _j.vida, _gd.paradas - par0], _j.vida == vida0 and _gd.paradas == par0 + 1 and s.aciertos == 1)
	_ok("5 gasta %.0f de aguante (el daño bruto): −%.2f, más %.2f del sostener de un fotograma" % [LobernoSalto.LOBERNO_SALTO_DANO, gasto, Guardia.GASTO_SOSTENER / 30.0], absf(gasto - LobernoSalto.LOBERNO_SALTO_DANO - Guardia.GASTO_SOSTENER / 30.0) < 0.35)
	_ok("5 y no hay guardia perfecta (llevaba levantada más de %.2f s)" % Guardia.VENTANA_PERFECTA, _gd.perfectas == 0 and g.stun_timer <= 0.0)
	_medidas["aguante gastado al parar el salto"] = snappedf(gasto - Guardia.GASTO_SOSTENER / 30.0, 0.1)
	await _bajar()
	_quitar(g)
	await avanzar(3)


func _caso_guardia_perfecta() -> void:
	var g: Combate3D = await _montar(4.6)
	if g == null:
		return
	var s: LobernoSalto = g._salto
	if await _hasta(g, Fase.VUELO, 4.0) < 0.0:
		_ok("5b salta", false)
		_quitar(g)
		return
	var av: AvisoAtaque3D = g._aviso
	var n: int = 0
	while s.fase == Fase.VUELO and av != null and is_instance_valid(av) and av.queda() > 0.15 and n < 30:
		await avanzar(1)
		n += 1
	var vida0: float = _j.vida
	var a0: float = _gd.aguante
	await _alzar()
	_ok("5b levanta la guardia con %.2f s para el aterrizaje (ventana perfecta %.2f s)" % [av.queda() if av != null and is_instance_valid(av) else -1.0, Guardia.VENTANA_PERFECTA], _gd.levantada and _gd.perfecta_lista)
	var t_p: float = reloj.t
	while s.saltos < 1 and reloj.t - t_p < 2.0:                      # (el aturdimiento de la perfecta corta el vendido en el mismo fotograma: no se espera a DESCANSO)
		await avanzar(1)
	_ok("5b guardia perfecta: perfectas %d, sin daño (vida %.0f → %.0f)" % [_gd.perfectas, vida0, _j.vida], _gd.perfectas == 1 and _j.vida == vida0 and s.aciertos == 1)
	_ok("5b no gasta aguante (%.2f → %.2f)" % [a0, _gd.aguante], absf(_gd.aguante - a0) < 0.6)
	_ok("5b aturde al loberno %.1f s (stun_timer %.2f)" % [Guardia.ATURDE_PERFECTA, g.stun_timer], absf(g.stun_timer - Guardia.ATURDE_PERFECTA) < 0.2 and g.stun_timer > 0.0)
	await avanzar(3)
	_ok("5b y el aturdimiento corta el vendido sin dejar el salto colgado (fase %d)" % int(s.fase), s.fase == Fase.LIBRE or s.fase == Fase.DESCANSO)
	await _bajar()
	_quitar(g)
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  6 · muro
# ---------------------------------------------------------------------------------------------------------------------

func _caso_muro() -> void:
	# Un muro con 5 casillas libres delante, en la misma fila: la jugadora a 0,8 u de su cara y el loberno 5 u detrás de ella. La franja (jugadora + 1 u) se mete 0,2 u en el muro.
	var muro: Vector2i = Vector2i(-1, -1)
	for fy in range(3, 26):
		for fx in range(8, 36):
			var c := Vector2i(fx, fy)
			if not Terreno3D.en_mapa(c) or not Terreno3D.celda_solida(c, 0):
				continue
			var libre: bool = true
			for k in range(1, 6):
				var q := Vector2i(fx - k, fy)
				if not Terreno3D.en_mapa(q) or Terreno3D.celda_solida(q, 0) or Terreno3D.altura_en(q) != 0:
					libre = false
			if libre:
				muro = c
				break
		if muro.x >= 0:
			break
	_ok("6 hay un muro con 5 casillas libres delante en la arena", muro.x >= 0)
	if muro.x < 0:
		return
	await _reset()
	var cara_x: float = Terreno3D.centro_de(muro).x - Terreno3D.casilla * 0.5
	var fila_z: float = Terreno3D.centro_de(muro).z
	var cel_l := Vector2i(muro.x - 4, muro.y)
	var g: Combate3D = _loberno(cel_l)
	if g == null:
		_ok("6 hay loberno", false)
		return
	g.position.z = fila_z
	g.casa = g.position
	var s: LobernoSalto = g._salto
	var j_x: float = cara_x - 0.8
	g.position.x = j_x - 5.0
	_poner(Vector3(j_x, 0.0, fila_z))
	var salto_ok: float = await _hasta(g, Fase.AGAZAPADO, 3.0)
	_ok("6 se agazapa mirando al muro (la jugadora está entre él y la pared)", salto_ok >= 0.0)
	if salto_ok < 0.0:
		_quitar(g)
		return
	var largo: float = s.largo
	var x_max: float = g.position.x
	while s.fase != Fase.DESCANSO and s.fase != Fase.LIBRE:
		x_max = maxf(x_max, g.position.x)
		await avanzar(1)
	x_max = maxf(x_max, g.position.x)
	_ok("6 la franja se metía %.2f u en el muro (largo %.2f, jugadora + 1 u)" % [(j_x + 1.0) - cara_x, largo], j_x + LobernoSalto.LOBERNO_SALTO_PASADO > cara_x)
	_ok("6 se paró en el muro: x máx %.2f ≤ cara del muro %.2f (no lo atraviesa)" % [x_max, cara_x], x_max <= cara_x + 0.001)
	_ok("6 y el vuelo quedó corto: recorrió %.2f de %.2f u (paradas por muro %d)" % [s.recorrido, largo, s.parados_por_muro], s.recorrido < largo - 0.1 and s.parados_por_muro == 1)
	_ok("6 aterrizó (vendido) en vez de quedarse en el aire (y_salto %.2f)" % g._salto_y, s.saltos == 1 and g._salto_y == 0.0)
	_quitar(g)
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  7 · rangos
# ---------------------------------------------------------------------------------------------------------------------

func _caso_rangos() -> void:
	var g: Combate3D = await _montar(1.5)
	if g == null:
		return
	var s: LobernoSalto = g._salto
	var vida0: float = _j.vida
	var salto: bool = false
	var t0: float = reloj.t
	while reloj.t - t0 < 4.0 and _j.vida == vida0:
		_j._t_inv = 0.0
		await avanzar(1)                                            # ella se queda quieta a 1,5 u: él se acerca y muerde
		salto = salto or s.activo()
	_ok("7 a 1,5 u no salta: muerde (daño %.0f en %.2f s, saltos %d)" % [vida0 - _j.vida, reloj.t - t0, s.saltos], not salto and s.saltos == 0 and absf((vida0 - _j.vida) - Combate3D.DANO_GOLPE) < 0.01)
	_quitar(g)
	await avanzar(3)
	# más allá de LOBERNO_SALTO_MAX: no salta; con él acercándose, salta a la distancia de agazaparse
	var g2: Combate3D = await _montar(7.0)
	if g2 == null:
		return
	g2.estado = "persigue"
	g2.objetivo = _j
	await avanzar(3)
	_ok("7 a 7 u (más de LOBERNO_SALTO_MAX %.0f) no se agazapa" % LobernoSalto.LOBERNO_SALTO_MAX, not g2._salto.activo())
	var dist_agaz: float = -1.0
	var t1: float = reloj.t
	while reloj.t - t1 < 6.0:
		_poner(g2.position + Vector3(-7.0, 0.0, 0.0))                # la jugadora se queda a 7 u del loberno: no se agazapa nunca
		await avanzar(1)
		if g2._salto.activo():
			dist_agaz = Vector2(_j.position.x - g2.position.x, _j.position.z - g2.position.z).length()
			break
	_ok("7 fuera de rango no salta jamás (6 s con ella a 7 u)", dist_agaz < 0.0)
	_quitar(g2)
	await avanzar(3)
	# a 3,0 u (entre MIN y MAX) sí
	var g3: Combate3D = await _montar(3.0)
	if g3 != null:
		var t_a: float = await _hasta(g3, Fase.AGAZAPADO, 2.0)
		_ok("7 a 3 u (entre MIN %.1f y MAX %.0f) se agazapa" % [LobernoSalto.LOBERNO_SALTO_MIN, LobernoSalto.LOBERNO_SALTO_MAX], t_a >= 0.0)
		_quitar(g3)
		await avanzar(3)
	# a 2,3 u (menos de MIN) no
	var g4: Combate3D = await _montar(2.3)
	if g4 != null:
		var vivo: bool = false
		var t2: float = reloj.t
		while reloj.t - t2 < 1.0:
			_poner(g4.position + Vector3(-2.3, 0.0, 0.0))
			await avanzar(1)
			vivo = vivo or g4._salto.activo()
		_ok("7 a 2,3 u (menos de MIN) no se agazapa", not vivo)
		_quitar(g4)
		await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  8 · coordinador de encuentros
# ---------------------------------------------------------------------------------------------------------------------

func _caso_coordinador() -> void:
	await _reset()
	var gs: Array = []
	for c in [Vector2i(14, 11), Vector2i(14, 12), Vector2i(14, 10)]:
		var g: Combate3D = _loberno(c)
		if g != null:
			gs.append(g)
	_ok("8 hay tres lobernos", gs.size() == 3)
	if gs.size() < 3:
		for g in gs:
			_quitar(g)
		return
	_poner((gs[0] as Combate3D).position + Vector3(-4.6, 0.0, 0.0))
	CoordinadorEncuentro.reiniciar()
	var max_a: int = 0
	var vistos: int = 0
	var t0: float = reloj.t
	while reloj.t - t0 < 2.5:
		_j._t_inv = 0.0
		await avanzar(1)
		var ahora: int = 0
		for g in gs:
			if (g as Combate3D)._salto.fase == Fase.AGAZAPADO or (g as Combate3D)._salto.fase == Fase.VUELO:
				ahora += 1
		max_a = maxi(max_a, ahora)
		vistos += 1 if ahora > 0 else 0
	_ok("8 como mucho %d agazapados o en el aire a la vez (MAX_ATACANTES): máx visto %d, fichas negadas %d" % [CoordinadorEncuentro.MAX_ATACANTES, max_a, CoordinadorEncuentro.negadas], max_a >= 1 and max_a <= CoordinadorEncuentro.MAX_ATACANTES)
	_ok("8 el pico de fichas fue %d (≤ %d) y alguna se negó (el tercero espera)" % [CoordinadorEncuentro.pico, CoordinadorEncuentro.MAX_ATACANTES], CoordinadorEncuentro.pico <= CoordinadorEncuentro.MAX_ATACANTES and CoordinadorEncuentro.negadas >= 1)
	for g in gs:
		_quitar(g)
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  9 · interrupción por impacto y reintento (G1)
# ---------------------------------------------------------------------------------------------------------------------

func _caso_interrupcion_y_receta() -> void:
	var g: Combate3D = await _montar(4.6)
	if g == null:
		return
	var s: LobernoSalto = g._salto
	if await _hasta(g, Fase.AGAZAPADO, 3.0) < 0.0:
		_ok("9 se agazapa", false)
		_quitar(g)
		return
	await avanzar(4)
	var av: AvisoAtaque3D = g._aviso
	var vida0: float = _j.vida
	var pos0: Vector3 = g.position
	g.receive_damage(1.0)                                            # un impacto de verdad (no un tic continuo): interrumpe
	await avanzar(2)
	_ok("9 un impacto durante el aviso corta el salto (fase %d, cortados %d)" % [int(s.fase), s.cortados], s.fase == Fase.LIBRE and s.cortados == 1)
	_ok("9 el aviso del suelo se quita y no queda golpe en camino", (av == null or not is_instance_valid(av) or av.cancelado) and not g._golpe_pendiente and not CoordinadorEncuentro.tiene(g))
	await avanzar_s(1.5)
	_ok("9 y no salta ni hace daño (saltos %d, vida %.0f → %.0f, se movió %.2f u)" % [s.saltos, vida0, _j.vida, Vector2(g.position.x - pos0.x, g.position.z - pos0.z).length()], s.saltos == 0 and _j.vida == vida0 and s.cd <= LobernoSalto.LOBERNO_SALTO_CD_CORTADO + 0.001)
	# receta del reintento
	var r: Dictionary = g.receta()
	_ok("9 la receta del reintento es la de un enemigo de combate con id loberno (%s)" % str(r.get("clase", "")), String(r.get("clase", "")) == "combate" and String(r.get("id", "")) == "loberno")
	var nuevo: Combate3D = Combate3D.recrear(r, maqueta as Node3D, _j, lanzador)
	_ok("9 y al reponerlo vuelve a saltar (recreado con su LobernoSalto)", nuevo != null and nuevo._salto != null)
	_quitar(nuevo)
	_quitar(g)
	# interruptor
	await _reset()
	LobernoSalto.ACTIVO = false
	var off: Combate3D = _loberno()
	var sin_salto: bool = off != null and off._salto == null
	LobernoSalto.ACTIVO = true
	_ok("9 con LobernoSalto.ACTIVO = false el loberno no tiene salto (solo muerde)", sin_salto)
	_quitar(off)
	await avanzar(3)

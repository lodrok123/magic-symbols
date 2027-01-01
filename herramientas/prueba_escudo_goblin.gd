extends "res://herramientas/base_prueba.gd"
## Escudo del goblin con el NODO REAL (modelo GLB con esqueleto), mano quemada y burbujas del hundimiento (22/10).
## Sin ventana: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_escudo_goblin.gd
##   1. El escudo va colgado del antebrazo (`en_brazo`), a poca distancia del hueso, lo sigue al cambiar de clip y oculta el de adorno de Equipo3D.
##   2. Los efectos de EXCEPCIONES["escudo"] (prendido, consumido, bloqueado) se resuelven y suenan con el nodo real del escudo.
##   3. Escudo mojado: capa visible al recibir agua, se aclara al final y desaparece al secarse; fuego sobre mojado lo seca.
##   4. Mano quemada: el clip existe (por código), está en el grafo reducido y en SINONIMOS, el goblin lo reproduce al consumirse el escudo y salen las chispas.
##   5. El escudo quemado se disuelve por celdas (uniform `disolver` de 0 a 1 en T_DESINTEGRA).
##   6. Burbujas: duran lo que el hundimiento real y la constante compartida es la de Combate3D.

const DT: float = 1.0 / 30.0
const S: float = 2.3
var _mundo: Mundo3D = null
var _jugador: Jugador3D = null
var _emitidas: Array = []


func _initialize() -> void:
	await process_frame
	var filas: PackedStringArray = []
	for _y in range(10):
		filas.append("..........")
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.cargar_datos(filas, {})
	Terreno3D.activar_fuente_casillas()
	_mundo = Mundo3D.new()
	root.add_child(_mundo)
	_mundo.reaccion.connect(func(n: String, p: Vector3, nd: Node) -> void: _emitidas.append([n, p, nd]))
	_jugador = Jugador3D.new()
	_jugador.position = Vector3(1.5 * S, Terreno3D.alto_suelo, 8.5 * S)
	_jugador.pj = Pj3D.new()
	_mundo.add_child(_jugador.pj)
	# 30/12: AVANZA_CUBIERTO viene de serie; aquí se mide el goblin plantado con el brazo ardiendo (lo nuevo: `prueba_escudo_avanza`).
	var avanza_antes: bool = Escudo3D.AVANZA_CUBIERTO
	Escudo3D.AVANZA_CUBIERTO = false
	await _brazo()
	await _excepciones()
	await _mojado()
	await _mano()
	await _burbujas()
	_botin()
	await _clips_21_11()
	await _metal_27_12()
	Escudo3D.AVANZA_CUBIERTO = avanza_antes
	_cerrar_prueba()


## 21/11 (Pablo): con el modelo real, el clip del BRAZO ARDIENDO (hecho por código, en bucle) mientras arde y el clip de BLOQUEO (SwordParryBackward001) cuando lo que llega no es fuego.
func _clips_21_11() -> void:
	var g := _goblin(3, 3)
	var e: Escudo3D = Escudo3D.equipar(g)
	await _pasos(g, 0.2)
	var ap: AnimationPlayer = g.pj._ap
	var a: Animation = ap.get_animation(Escudo3D.ANIM_BRAZO_ARDIENDO) if ap != null and ap.has_animation(Escudo3D.ANIM_BRAZO_ARDIENDO) else null
	_ok("10.1 el guerrero trae el clip del brazo ardiendo, en bucle y de un ciclo", a != null and a.loop_mode == Animation.LOOP_LINEAR and is_equal_approx(a.length, Escudo3D.CICLO_BRAZO_ARDIENDO))
	var hay_parry: bool = false
	if ap != null:
		for n in ap.get_animation_list():
			hay_parry = hay_parry or String(n).to_lower().contains(Escudo3D.CLIP_BLOQUEO)
	_ok("10.2 y su clip de bloqueo (parry) está en el GLB", hay_parry)
	g.on_spell_hit(_rune("earth"), Vector3(0, 0, -1), _h("earth"))
	await _pasos(g, 0.1)
	_ok("10.3 tierra de frente: hace el bloqueo, sin daño", g.pj.animacion_actual == Escudo3D.ESTADO_BLOQUEO and g.health == g.vida_max, g.pj.animacion_actual)
	await _pasos(g, 1.2)
	g.on_spell_hit(_rune("fire"), Vector3(0, 0, -1), _h("fire"))
	await _pasos(g, 0.1)
	_ok("10.4a fuego de frente (11/12): primero el gesto del bloqueo, ya ardiendo", e.esta_ardiendo() and g.pj.animacion_actual == Escudo3D.ESTADO_BLOQUEO, g.pj.animacion_actual)
	await _pasos(g, 0.7)
	_ok("10.4 fuego de frente: después se pone a sacudir el brazo (el bucle pedido)", e.esta_ardiendo() and g.pj.animacion_actual == Escudo3D.ESTADO_BRAZO_ARDIENDO, g.pj.animacion_actual)
	await _pasos(g, Escudo3D.CICLO_BRAZO_ARDIENDO * 1.5)
	_ok("10.5 pasado más de un ciclo sigue en el bucle (no vuelve al reposo)", e.esta_ardiendo() and g.pj.animacion_actual == Escudo3D.ESTADO_BRAZO_ARDIENDO, g.pj.animacion_actual)
	await _pasos(g, Escudo3D.T_CONSUMO)
	_ok("10.6 consumido: deja el bucle", e.estado == "quemado" and g.pj.animacion_actual != Escudo3D.ESTADO_BRAZO_ARDIENDO, "%s · %s" % [e.estado, g.pj.animacion_actual])


## 27/12 (Pablo: «el chorro lo para el escudo»): la tapadera de metal no prende y la guardia del chorro. Lo demás del bloqueo, en prueba_bloqueo_escudos.gd.
func _metal_27_12() -> void:
	var g := _goblin(5, 3)
	var e: Escudo3D = Escudo3D.equipar(g, true, Escudo3D.MATERIAL_METAL)
	await _pasos(g, 0.2)
	g.on_spell_hit(_rune("fire"), Vector3(0, 0, -1), _h("fire"))
	await _pasos(g, 0.1)
	_ok("11.1 metal: el fuego de frente se para con su golpe, sin prenderlo ni dañar", e.estado == "entero" and not e.tiene_papel("inflamable") and g.pj.animacion_actual == Escudo3D.ESTADO_BLOQUEO and g.health == g.vida_max, "%s · %s" % [e.estado, g.pj.animacion_actual])
	for _i in range(20):
		g.calentar(1.0 / 30.0, "fuego")
		await process_frame
	_ok("11.2 metal: con el chorro de frente aguanta tras el escudo", e.esta_aguantando() and e.ocupa_al_goblin() and g.pj.animacion_actual == Escudo3D.ESTADO_AGUANTA, g.pj.animacion_actual)
	await _pasos(g, 0.5)
	_ok("11.3 metal: cortado el chorro, suelta la guardia", not e.esta_aguantando() and g.pj.animacion_actual != Escudo3D.ESTADO_AGUANTA, g.pj.animacion_actual)

## F1 (29/10, PLAN_BASE_DATOS): el escudo que ARDE hasta quemarse marca `escudo_quemado` en su goblin y, al morir, además de su tabla suelta los jirones (`goblin_escudo`); uno roto a golpes no.
func _botin() -> void:
	var g := _goblin(8, 5)
	var e: Escudo3D = Escudo3D.equipar(g)
	g.set_physics_process(false)
	_ok("9.1 sin quemarse el escudo, el goblin no lleva jirones", not g.escudo_quemado)
	var g2 := _goblin(8, 7)
	var e2: Escudo3D = Escudo3D.equipar(g2)
	g2.set_physics_process(false)
	e2._consumir("roto")
	_ok("9.2 un escudo roto a golpes no deja jirones", not g2.escudo_quemado)
	e._consumir("quemado")
	_ok("9.3 un escudo quemado marca `escudo_quemado` en su goblin", g.escudo_quemado)
	Botin.tirada_forzada = 0.99
	g._soltar_botin()
	g2._soltar_botin()
	Botin.tirada_forzada = -1.0
	var jirones: int = 0
	var jirones2: int = 0
	for it in g.botin_soltado:
		if String((it as Dictionary)["que"]) == "jiron_escudo":
			jirones += int((it as Dictionary)["n"])
	for it in g2.botin_soltado:
		if String((it as Dictionary)["que"]) == "jiron_escudo":
			jirones2 += int((it as Dictionary)["n"])
	_ok("9.4 al morir suelta su tabla (oro 10) más un jirón de escudo; el del escudo roto, solo el oro", jirones == 1 and jirones2 == 0 and g.botin_soltado.size() == 2 and g2.botin_soltado.size() == 1, str(g.botin_soltado) + " " + str(g2.botin_soltado))
	g.oro = 20
	g2.oro = 0
	Botin.tirada_forzada = 0.99
	g._soltar_botin()
	g2._soltar_botin()
	Botin.tirada_forzada = -1.0
	_ok("9.5 `oro` de la pieza sustituye al de la tabla (20) y con `oro = 0` no cae oro", int(g.botin_soltado[0]["n"]) == 20 and g2.botin_soltado.is_empty(), str(g.botin_soltado) + " " + str(g2.botin_soltado))


func _goblin(cx: int, cz: int) -> Combate3D:
	var p := Vector3((cx + 0.5) * S, Terreno3D.y_pies(Vector2i(cx, cz)), (cz + 0.5) * S)
	var modelo := Pj3D.new()
	_mundo.add_child(modelo)
	modelo.cargar("goblin_warrior_chibi")
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	modelo.set_alto(0.85)
	modelo.position = p
	var g: Combate3D = Combate3D.equipar(modelo, _mundo, _jugador, null)
	g.altura = 0.85
	g.quieto = true
	g.position = p
	g.casa = p
	g.mirada = Vector3(0, 0, 1)
	g.health = 100000.0
	g.vida_max = 100000.0
	return g


func _pasos(g: Combate3D, segundos: float) -> void:
	for _i in range(int(ceil(segundos / DT))):
		await process_frame                  # el escudo corre su propia física: un fotograma = DT


func _n(nombre: String, nodo: Node) -> int:
	var c: int = 0
	for e in _emitidas:
		if e[0] == nombre and e[2] == nodo:
			c += 1
	return c


func _rune(a: String) -> RuneData:
	return load("res://nucleo/%s_rune.tres" % a)


func _h(a: String) -> Hechizo:
	return Hechizo.construir(_rune(a), {})


func _brazo() -> void:
	var g := _goblin(2, 2)
	var e: Escudo3D = Escudo3D.equipar(g)
	g.set_physics_process(false)
	await process_frame
	await process_frame
	_ok("1.1 con un modelo con esqueleto el escudo va EN EL BRAZO", e.en_brazo)
	var hueso: Variant = g.pj.hueso_ahora(Escudo3D.HUESO_ESCUDO)
	_ok("1.2 existe el hueso del antebrazo", hueso != null)
	var d: float = e.global_position.distance_to((hueso as Transform3D).origin)
	# 21/11: el disco se separa del antebrazo a propósito (ADELANTE_EN_BRAZO 0,16 hacia delante y BAJADA 0,07) para que la mano no lo atraviese: cerca, pero no flotando lejos.
	_ok("1.3 el centro del disco está junto al antebrazo (< 0,32 u; no flota)", d < 0.32, "d=%.3f" % d)
	var cara: Vector3 = e.global_transform.basis.z.normalized()
	var fwd_g: Vector3 = g.pj.global_transform.basis.z
	fwd_g.y = 0.0
	_ok("1.3b la cara del escudo mira hacia delante del goblin (no va de canto)", cara.dot(fwd_g.normalized()) > 0.8, "dot=%.2f" % cara.dot(fwd_g.normalized()))
	var adorno: int = g.pj.poner_equipo_visible("escudo", false)
	_ok("1.4 el escudo de adorno del brazo existe y se oculta (no se ve doble)", adorno == 1)
	var antes: Vector3 = e.global_position
	g.pj.animacion_actual = ""
	g.pj.jugar("walk")
	for _i in 20:
		await process_frame
	_ok("1.5 al cambiar de clip el escudo sigue a la mano (se mueve)", e.global_position.distance_to(antes) > 0.02, "mov=%.3f" % e.global_position.distance_to(antes))
	var d2: float = e.global_position.distance_to((g.pj.hueso_ahora(Escudo3D.HUESO_ESCUDO) as Transform3D).origin)
	_ok("1.6 y sigue junto al hueso", d2 < 0.32, "d=%.3f" % d2)
	var sin_esq := Combate3D.equipar(_sin_modelo(), _mundo, _jugador, null)
	var e2: Escudo3D = Escudo3D.equipar(sin_esq)
	_ok("1.7 sin esqueleto vuelve a ir delante del cuerpo", not e2.en_brazo)


func _sin_modelo() -> Pj3D:
	var m := Pj3D.new()
	m.id = "goblin_warrior"
	m.position = Vector3(5.5 * S, Terreno3D.alto_suelo, 5.5 * S)
	_mundo.add_child(m)
	return m


func _excepciones() -> void:
	var g := _goblin(4, 2)
	var e: Escudo3D = Escudo3D.equipar(g)
	g.set_physics_process(false)
	_emitidas.clear()
	g.on_spell_hit(_rune("fire"), Vector3(0, 0, -1), _h("fire"))
	_ok("2.1 un disparo de fuego de frente: `bloqueado` y `prendido` con el nodo del escudo", _n("bloqueado", e) == 1 and _n("prendido", e) == 1, str(_emitidas.size()))
	for tipo in ["bloqueado", "prendido", "consumido"]:
		var fila: Dictionary = ReaccionesVfx3D.resolver(tipo, ReaccionesVfx3D.tipo_de(e))
		_ok("2.2 `%s` del escudo resuelve su EXCEPCIÓN" % tipo, ReaccionesVfx3D.tipo_de(e) == "escudo" and ReaccionesVfx3D.EXCEPCIONES["escudo"].has(tipo) and not fila.is_empty(), str(fila))
	var r: Dictionary = ReaccionesVfx3D.reproducir("prendido", e.global_position, e, _mundo)
	_ok("2.3 reproducir `prendido` con el nodo real: llamas pequeñas (esc 0,5) y bucle", r.get("vfx") == "llamas_cuerpo" and is_equal_approx(float(r.get("esc")), 0.5) and bool(r.get("bucle")), str(r))
	_ok("2.4 y deja un sonido en bucle sonando", ReaccionesVfx3D.suena_bucle(e))
	var c: Dictionary = ReaccionesVfx3D.reproducir("consumido", e.global_position, e, _mundo)
	_ok("2.5 `consumido` = escudo_roto y corta el bucle", c.get("vfx") == "escudo_roto" and not ReaccionesVfx3D.suena_bucle(e), str(c))
	var b: Dictionary = ReaccionesVfx3D.reproducir("bloqueado", e.global_position, e, _mundo)
	_ok("2.6 `bloqueado` = escudo_golpe", b.get("vfx") == "escudo_golpe", str(b))


func _mojado() -> void:
	var g := _goblin(6, 2)
	var e: Escudo3D = Escudo3D.equipar(g)
	g.set_physics_process(false)
	_ok("3.1 seco al principio", not e.se_ve_mojado())
	g.on_spell_hit(_rune("water"), Vector3(0, 0, -1), _h("water"))
	var tiene_capa: bool = false
	for m in e._entero.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).material_overlay != null:
			tiene_capa = true
	_ok("3.2 con agua se ve mojado (capa sobre las mallas del escudo entero)", e.se_ve_mojado() and tiene_capa)
	var a0: float = e._capa_mojada.albedo_color.a
	await _pasos(g, Escudo3D.T_MOJADO - Escudo3D.T_SECADO * 0.5)
	var a1: float = e._capa_mojada.albedo_color.a if e._capa_mojada != null else 0.0
	_ok("3.3 al acercarse el final se aclara (más suave que al principio)", a1 < a0 and a1 > 0.0, "%.2f -> %.2f" % [a0, a1])
	await _pasos(g, Escudo3D.T_SECADO)
	var queda: bool = false
	for m in e._entero.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).material_overlay != null:
			queda = true
	_ok("3.4 se seca: sin capa", not e.se_ve_mojado() and not queda)
	g.on_spell_hit(_rune("water"), Vector3(0, 0, -1), _h("water"))
	g.on_spell_hit(_rune("fire"), Vector3(0, 0, -1), _h("fire"))
	_ok("3.5 fuego sobre mojado lo seca de golpe (vapor)", not e.se_ve_mojado() and e.estado == "entero")


func _mano() -> void:
	var g := _goblin(2, 4)
	var e: Escudo3D = Escudo3D.equipar(g)
	var p: Pj3D = g.pj
	# 16/12: el rol es ahora la sacudida de Kimodo (kim_quemarse, 1,5 s; Pj3D.CLIPS_DE) y la de código queda de reserva; el escudo añade `interrupcion` por lo que dure de más.
	_ok("4.1 el goblin tiene el clip `mano_quemada` (sacudirse el fuego de Kimodo, o el de código)", p.tiene_mano_quemada() and p.clip_de("mano_quemada") in ["kim_quemarse", Pj3D.ANIM_MANO_QUEMADA], p.clip_de("mano_quemada"))
	_ok("4.2 dura al menos T_MANO_QUEMADA", p.duracion("mano_quemada") >= Escudo3D.T_MANO_QUEMADA - 0.01, "%.2f" % p.duracion("mano_quemada"))
	_ok("4.3 `mano_quemada` está en ESTADOS_REDUCIDO y en SINONIMOS", ArbolAnimPj.ESTADOS_REDUCIDO.has("mano_quemada") and Pj3D.SINONIMOS.has("mano_quemada"))
	var mueve: bool = false
	for h in Pj3D.MANO_QUEMADA_HUESOS.keys():
		if absf(Pj3D.giro_mano_quemada(h, 0.4).w) < 0.999:
			mueve = true
	_ok("4.4 el clip mueve el brazo (giros distintos del Idle) y vuelve al Idle al final", mueve and Pj3D.giro_mano_quemada("mixamorig_LeftHand", 1.0).is_equal_approx(Quaternion.IDENTITY))
	var emitidas: Array = []
	e.mano_quemada.connect(func(gg: Combate3D) -> void: emitidas.append(gg))
	e.prender()
	e.arde_t = 0.01
	g.set_physics_process(true)
	await process_frame
	await process_frame
	await process_frame
	_ok("4.5 al consumirse ardiendo: señal `mano_quemada`, goblin aturdido y clip pedido", emitidas.size() == 1 and g.stun_timer > 0.5 and p.animacion_actual == "mano_quemada", "%s stun=%.2f anim=%s" % [emitidas.size(), g.stun_timer, p.animacion_actual])
	var chispas: Node = p._esqueleto().find_child("ChispasManoQuemada", true, false)
	_ok("4.6 salen las chispas en la mano (attachment con 3 emisores)", chispas != null and chispas.get_child_count() == 3, str(chispas))
	for _i in int(Escudo3D.T_MANO_QUEMADA / DT) + 5:
		await process_frame
	_ok("4.7 el goblin sale del aturdimiento y las chispas dejan de emitir", g.stun_timer <= 0.0 and chispas != null and not (chispas.get_child(0) as GPUParticles3D).emitting)
	for _i in int(VfxReaccion3D.VIDA_RESTO_MANO_QUEMADA / DT) + 5:
		await process_frame
	_ok("4.8 y el attachment se libera solo", not is_instance_valid(chispas))
	# Disolver por celdas
	_ok("5.1 la malla quemada usa el material común con `disolver`", not e._mats_quemado.is_empty())
	_ok("5.2 el disolver llegó (casi) a 1 al desintegrarse", e.disolver > 0.9 or e.desintegra_t <= 0.0, "disolver=%.2f desint=%.2f" % [e.disolver, e.desintegra_t])
	_ok("5.3 ya no se ve la malla quemada", not e._quemado.visible)


func _burbujas() -> void:
	_ok("6.1 la duración por defecto del efecto es la constante de Combate3D", is_equal_approx(VfxReaccion3D.DURA_HUNDIMIENTO, Combate3D.TIEMPO_HUNDIMIENTO))
	_ok("6.2 sin anunciar nada, `dura_hundimiento` = esa constante", is_equal_approx(ReaccionesVfx3D.dura_hundimiento(Node3D.new()), Combate3D.TIEMPO_HUNDIMIENTO))
	var g := _goblin(4, 4)
	g.set_physics_process(false)
	g._punto_hundido = Vector3(g.global_position.x, Terreno3D.alto_agua, g.global_position.z)
	g._morir(true)
	var dur: float = g.duracion_hundimiento
	_ok("6.3 el goblin anuncia lo que dura de verdad su hundimiento (el clip)", dur > 0.5 and is_equal_approx(dur, g.pj.duracion("drown")), "%.2f" % dur)
	var hundidos: int = _n("hundido", g)
	_ok("6.4 y `ReaccionesVfx3D` lo lee", is_equal_approx(ReaccionesVfx3D.dura_hundimiento(g), dur))
	var r: Node3D = VfxReaccion3D.hundimiento(_mundo, Vector3(1, 0, 1), 1.0, ReaccionesVfx3D.dura_hundimiento(g))
	_ok("6.5 el efecto se monta con esa duración", is_equal_approx(float(r.get_meta("dura")), dur))
	var vistas: Dictionary = {}                 # id de cada tanda de burbujas (amount 5) -> su vida
	var t_ultima: float = 0.0
	for i in int(dur / DT) + 3:
		await process_frame
		for ch in r.get_children():
			if ch is GPUParticles3D and (ch as GPUParticles3D).amount == 5 and not vistas.has(ch.get_instance_id()):
				vistas[ch.get_instance_id()] = (ch as GPUParticles3D).lifetime
				t_ultima = float(i) * DT
	var tandas: int = vistas.size()
	_ok("6.6 las 7 tandas de burbujas salen TODAS dentro del hundimiento (la última a %.2f de %.2f s)" % [t_ultima, dur], tandas == VfxReaccion3D.TANDAS_BURBUJAS and t_ultima <= dur, "tandas=%d" % tandas)
	var ultima_vida: float = 0.0
	for v in vistas.values():
		ultima_vida = float(v)
	_ok("6.7 la última tanda vive poco (no pasa de lo que queda de hundimiento)", ultima_vida <= maxf(dur / float(VfxReaccion3D.TANDAS_BURBUJAS), VfxReaccion3D.VIDA_BURBUJA_MIN) + 0.01, "vida=%.2f" % ultima_vida)
	_ok("6.8 se emitió la reacción `hundido` con el goblin (una vez)", hundidos == 1)

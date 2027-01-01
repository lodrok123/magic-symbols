extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · MS-1043 / MS-1024 · ¿CUÁNTO DAÑO HACE CADA RECETA CONTRA ENEMIGOS QUE SE MUEVEN? Solo MIDE: no cambia ninguna regla del juego. Sobre PruebaArenaCombate (vaciada), con los goblins
## de serie (ningún interruptor de IA encendido, salvo `guerrero_corre`, que enciende `Combate3D.GUERRERO_CORRE` solo en ese proceso) y el lanzamiento de la partida (`lanzar_pagina_ya` con conjuro).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_dano_vivos.gd -- --out=<json> --elemento=fuego|agua|tierra --enemigo=guerrero|arquero|tres|guerrero_corre
##        [--recetas=toque,flecha,haz,muro,suelo,flecha_carga,haz_carga,suelo_flecha,flecha_flecha,muro_flecha] [--reps=10] [--ventana=6]
## Cada ensayo: la jugadora fija, el enemigo se acerca, se lanza cuando entra en el alcance de la receta y se cuentan `ventana` s. Modos:
## El daño de fuego depende de en qué punto de la casilla esté el enemigo cuando le dan (el empujón lo saca o no de la llama): por eso cada repetición lanza a una distancia algo distinta
## (hasta 1 casilla menos que el alcance). La ventana empieza al soltar el hechizo e incluye el conjuro (≈ 2 s en una flecha).
##   vivo    la IA sigue;
##   quieto  la misma aproximación, y al lanzar el enemigo se queda clavado (`quieto`) donde esté;
##   dentro  solo lo que se queda en el suelo (muro, suelo): clavado en la casilla que la receta cubre.

const RECETAS: Dictionary = {"toque": [], "flecha": ["flecha"], "haz": ["linea_x"], "muro": ["linea_z"], "suelo": ["suelo"], "flecha_carga": ["flecha", "retardo"], "haz_carga": ["linea_x", "retardo"],
	"suelo_flecha": ["suelo", "flecha"], "flecha_flecha": ["flecha", "flecha"], "muro_flecha": ["linea_z", "flecha"]}
const RUNAS_M: Dictionary = {"fuego": "fire", "agua": "water", "tierra": "earth"}
## Cinco posiciones: casilla de la jugadora y eje hacia el enemigo (sala abierta, x 1..24, y 1..12).
const SITIOS: Array = [[Vector2i(9, 6), Vector2i(1, 0)], [Vector2i(15, 7), Vector2i(-1, 0)], [Vector2i(10, 8), Vector2i(1, 0)], [Vector2i(14, 5), Vector2i(-1, 0)], [Vector2i(11, 7), Vector2i(1, 0)],
	[Vector2i(8, 5), Vector2i(1, 0)], [Vector2i(16, 6), Vector2i(-1, 0)], [Vector2i(12, 8), Vector2i(-1, 0)], [Vector2i(8, 7), Vector2i(1, 0)], [Vector2i(15, 5), Vector2i(-1, 0)]]
const VIDA_MEDIR: float = 100000.0

var _j: Jugador3D = null
var _vida_real: float = -1.0


func _arg(nombre: String, defecto: String) -> String:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--" + nombre + "="):
			return String(a).substr(nombre.length() + 3)
	return defecto


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var elemento: String = _arg("elemento", "fuego")
	var enemigo: String = _arg("enemigo", "guerrero")
	var recetas: Array = Array(_arg("recetas", ",".join(PackedStringArray(RECETAS.keys()))).split(","))
	var reps: int = int(_arg("reps", "10"))
	var ventana: float = float(_arg("ventana", "6"))
	var salida: String = _arg("out", "user://medir_dano_vivos.json")
	var t_pared: int = Time.get_ticks_msec()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	_j = jugador as Jugador3D
	var z: Node = maqueta.get_node_or_null("Puzles")
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and is_instance_valid(n):
			(n as Combate3D).retirar()
	if z != null:
		z.process_mode = Node.PROCESS_MODE_DISABLED
		for id in ["bloque_arena", "roca_arena", "caja_arena", "jarron_arena", "tumba_arena", "mouro_arena", "compana_arena"]:
			var m: Node = (z as Puzle3D).nodo(id)
			if m is Combate3D:
				(m as Combate3D).retirar()
			elif m != null:
				m.queue_free()
	await avanzar(10)
	# Sin ventana la vista es un cuadrado y el arquero «no sale en pantalla» a media distancia (en una pantalla apaisada sí cabe): se apaga, como en su prueba.
	Combate3D.ARQUERO_SOLO_EN_PANTALLA = false
	if enemigo == "guerrero_corre":
		Combate3D.GUERRERO_CORRE = true
	var rune: RuneData = load("res://nucleo/%s_rune.tres" % RUNAS_M[elemento])
	var filas: Array = []
	for receta in recetas:
		var combo: Array = RECETAS[receta]
		var modos: Array = ["vivo", "quieto"]
		if receta == "muro" or receta == "suelo":
			modos.append("dentro")
		for rep in range(reps):
			for modo in modos:
				var f: Dictionary = await _ensayo(elemento, rune, String(receta), combo, enemigo, String(modo), rep, ventana)
				f.merge({"elemento": elemento, "enemigo": enemigo, "receta": receta, "modo": modo, "rep": rep})
				filas.append(f)
		print("HECHA %s %s %s (%.0f s de pared)" % [elemento, enemigo, receta, (Time.get_ticks_msec() - t_pared) * 0.001])
	var fa := FileAccess.open(salida, FileAccess.WRITE)
	fa.store_string(JSON.stringify({"vida_real": _vida_real, "casilla": Terreno3D.casilla, "ventana": ventana, "filas": filas}, "\t"))
	fa.close()
	_ok("escrito %s (%d ensayos)" % [salida, filas.size()], not filas.is_empty())


func _goblin(c: Vector2i, id: String) -> Combate3D:
	var r: Dictionary = {"clase": "combate", "id": id, "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "P_%s_%d_%d_%d" % [id, c.x, c.y, Engine.get_process_frames()], "nombre": id,
		"debil": "", "resiste": "", "fijo": false, "quieto": false, "premia_tinta": false, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	var g: Combate3D = Combate3D.recrear(r, maqueta as Node3D, _j, lanzador)
	if g != null:
		if _vida_real < 0.0 and id == "goblin_warrior_chibi":
			_vida_real = g.vida_max
		g.vida_max = VIDA_MEDIR
		g.health = VIDA_MEDIR
		g.objetivo = _j
		g.estado = "persigue"
	return g


## Deja la sala como recién montada.
func _limpiar() -> void:
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and is_instance_valid(n):
			(n as Combate3D).retirar()
	for n in maqueta.get_children():
		if n.has_meta("flecha_goblin"):
			n.queue_free()
	lanzador.cancelar_conjuro()
	for l in [lanzador._zonas_v2, lanzador._solideces_v2, lanzador.suelos_vivos()]:
		for n in (l as Array):
			if is_instance_valid(n):
				(n as Node).queue_free()
	for n in lanzador.get_children():
		if n is HechizoVivo:
			n.queue_free()
	var piedra: PiedraTierra = lanzador.piedra_tierra()
	if piedra != null:
		piedra.queue_free()
	lanzador._tramos.clear()
	lanzador.barreras_vivas.clear()
	Terreno3D.estados.limpiar()
	CoordinadorEncuentro.reiniciar()
	Engine.time_scale = 1.0
	await avanzar(3)
	var t0: float = reloj.t
	while (not Terreno3D.plataformas_tierra.is_empty() or not Terreno3D.alturas_temporales.is_empty()) and reloj.t - t0 < 40.0:
		await avanzar(1)
	Terreno3D.estados.limpiar()
	Combate3D.olvidar_fuego()


func _fijar_jugadora(p: Vector3) -> void:
	_j.global_position = Vector3(p.x, _j.global_position.y, p.z)
	_j._empuje = Vector3.ZERO
	_j.vida = 1.0e6
	_j._t_inv = 1.0e9


func _dist_cas(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length() / Terreno3D.casilla


func _ensayo(elemento: String, rune: RuneData, receta: String, combo: Array, enemigo: String, modo: String, rep: int, ventana: float) -> Dictionary:
	await _limpiar()
	seed(1000 + rep)
	var sitio: Array = SITIOS[rep % SITIOS.size()]
	var pc: Vector2i = sitio[0]
	var eje: Vector2i = sitio[1]
	colocar_jugador(pc)
	var p: Vector3 = _j.position
	_fijar_jugadora(p)
	_j.pj.position = _j.position
	# Página 1 con la receta, como la compondría ella
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in combo:
		lanzador.place_sigil(String(g))
	var h: Hechizo = Hechizo.construir(rune, _contadores(combo), 1.0, false, combo)
	h.haz_de_jugadora = true                                    # 01/01/2027: el haz que ella lanza es el corto (`HAZ_CORTO`); sin esto se la ponía a 3,6 casillas y no llegaba nunca
	var alcance: float = 2.0                                     # muro y suelo: «entre los dos», con él a dos casillas
	if receta == "toque":
		alcance = 1.3
	elif receta.begins_with("flecha") or receta == "muro_flecha":
		alcance = h.distancia_max * 0.9
	elif receta.begins_with("haz"):
		alcance = h.alcance_haz * 0.9
	var arquero: bool = enemigo == "arquero"
	var frac: float = fmod(float(rep) * 0.37 + 0.05, 1.0)
	var disparo: float = alcance - frac * clampf(alcance - 0.7, 0.0, 1.0)
	var salida_cas: float = maxf(disparo + 0.2, 1.0)                # nace casi a la distancia de disparo: la aproximación dura poco
	var plantado_ya: bool = arquero and disparo < 2.9           # el arquero se queda a ~2,8 casillas: no entra en un alcance corto; se le pone en su franja
	if plantado_ya:
		salida_cas = 2.2 + frac * 0.8
	var gs: Array = []
	var n: int = 3 if enemigo == "tres" else 1
	for i in range(n):
		var g: Combate3D = _goblin(pc, "goblin_archer_chibi" if arquero else "goblin_warrior_chibi")
		var ang: float = [0.0, 35.0, -35.0][i]
		var d := Vector3(eje.x, 0.0, eje.y).rotated(Vector3.UP, deg_to_rad(ang))
		# 5 posiciones: además de la casilla, un poco de desvío lateral
		var desvio: float = [0.0, 0.25, -0.25, 0.4, -0.4][rep % 5]
		var lado: Vector3 = Vector3(-d.z, 0.0, d.x) * desvio * (1.0 if n == 1 else 0.3)
		g.position = p + (d * salida_cas + lado) * Terreno3D.casilla
		g.casa = g.position
		gs.append(g)
	# aproximación
	var t0: float = reloj.t
	var tope: float = 1.5 if plantado_ya else (6.0 if arquero else 12.0)
	var cerca: float = 99.0
	while reloj.t - t0 < tope:
		_fijar_jugadora(p)
		await avanzar(1)
		cerca = 99.0
		for g in gs:
			cerca = minf(cerca, _dist_cas(p, (g as Combate3D).position))
		if cerca <= disparo and reloj.t - t0 >= 0.5:
			break
	var entro: bool = cerca <= alcance + 0.001
	t0 = reloj.t
	while not _j.puede_lanzar() and reloj.t - t0 < 3.0:
		_fijar_jugadora(p)
		await avanzar(1)
	var objetivo: Combate3D = gs[0]
	for g in gs:
		if _dist_cas(p, (g as Combate3D).position) < _dist_cas(p, objetivo.position):
			objetivo = g
	var dir: Vector3 = objetivo.position - p
	dir.y = 0.0
	dir = dir.normalized()
	var casilla_suelo: Vector2i = GlifoSuelo.celda_base(lanzador, h, p, dir) if h.suelo else Vector2i.ZERO
	if modo == "dentro":
		var cd: Vector2i = casilla_suelo if h.suelo else Terreno3D.celda_de(p) + GlifoSuelo.paso_de(dir)
		objetivo.position = Terreno3D.centro_de(cd, Terreno3D.y_pies(cd))
		dir = Vector3(eje.x, 0.0, eje.y)
	if modo != "vivo":
		for g in gs:
			(g as Combate3D).quieto = true
	# el lanzamiento
	_j.tinta.actual = _j.tinta.maxima
	lanzador.cooldown_left[0] = 0.0
	var tinta0: float = _j.tinta.actual
	var origen: Vector3 = objetivo.position if h.en_punto else _j.position
	var salio: bool = lanzador.lanzar_pagina_ya(0, origen, dir, true)
	var gastada: float = tinta0 - _j.tinta.actual
	var vida: Array = []
	var golpes: int = 0
	var dano: float = 0.0
	for g in gs:
		vida.append((g as Combate3D).health)
	var s_zona: float = 0.0
	var s_arde: float = 0.0
	var s_huye: float = 0.0
	var huidas: int = 0
	var huia: Array = []
	huia.resize(gs.size())
	huia.fill(false)
	var t_golpe: float = -1.0
	var larga: float = ventana + (6.0 if h.es_piedra_tierra() else 0.0)          # la piedra escudo solo golpea al caer (~8 s): se sigue mirando aparte
	var dano_largo: float = 0.0
	var dist0: float = _dist_cas(p, objetivo.position)
	var dist_min: float = dist0
	t0 = reloj.t
	var t_antes: float = reloj.t
	while reloj.t - t0 < larga - 1.0e-6:
		_fijar_jugadora(p)
		await avanzar(1)
		var dt: float = reloj.t - t_antes
		t_antes = reloj.t
		var dentro_v: bool = reloj.t - t0 <= ventana + 0.01
		var en_zona: bool = false
		for i in range(gs.size()):
			var g: Combate3D = gs[i]
			if not is_instance_valid(g):
				continue
			if g.health < float(vida[i]) - 0.001:
				var q: float = float(vida[i]) - g.health
				dano_largo += q
				if dentro_v:
					if t_golpe < 0.0:
						t_golpe = reloj.t - t0
					dano += q
					golpes += 1
			vida[i] = g.health
			if not dentro_v:
				continue
			for zn in lanzador._zonas_v2:
				if is_instance_valid(zn) and zn.toca_muro(g.position, g._radio_cuerpo(), g.altura):
					en_zona = true
			for so in lanzador._solideces_v2:
				if is_instance_valid(so) and so.contiene(g.position):
					en_zona = true
			if g.quemando > 0.0:
				s_arde += dt
			if g._huida > 0.0:
				s_huye += dt
				if not huia[i]:
					huidas += 1
			huia[i] = g._huida > 0.0
		if dentro_v:
			dist_min = minf(dist_min, _dist_cas(p, objetivo.position))
			if en_zona:
				s_zona += dt
	return {"salio": salio, "entro_en_alcance": entro, "alcance": snappedf(alcance, 0.01), "dist_al_lanzar": snappedf(dist0, 0.01), "dist_min": snappedf(dist_min, 0.01),
		"dano": snappedf(dano, 0.01), "t_primer_golpe": snappedf(t_golpe, 0.01), "dano_largo": snappedf(dano_largo, 0.01), "golpes": golpes, "tinta": snappedf(gastada, 0.01), "coste_libro": snappedf(h.coste_tinta, 0.01),
		"s_zona": snappedf(s_zona, 0.01), "s_arde": snappedf(s_arde, 0.01), "s_huye": snappedf(s_huye, 0.01), "huidas": huidas,
		"distancia_max": h.distancia_max, "alcance_haz": h.alcance_haz, "enemigos": gs.size()}


func _contadores(combo: Array) -> Dictionary:
	var c: Dictionary = {}
	for n in combo:
		c[n] = int(c.get(n, 0)) + 1
	return c

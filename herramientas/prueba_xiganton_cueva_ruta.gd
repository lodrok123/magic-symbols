extends "res://herramientas/prueba_niveles_cueva_ruinas.gd"
## 19/12/2026 (Pablo: «Integra dentro de terrafina el xiganton. Con el tercer hueco igual»). La sala de la salida de Cueva_Terrafina (la de la ruta) es ahora
## la arena del Xigantón (71,3..80,12, retocada a mano en el .txt). Sin ventana, con la escena de verdad:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_xiganton_cueva_ruta.gd
## 1. la arena es suelo en el juego y el nicho de la salida queda tras la puerta; 2. el Xigantón está montado como jefe; 3. se llega andando a la arena;
## 4. al caer el jefe la puerta se abre y aparece el cofre, que da la savia; el tercer hueco (engarce_glifo) lo da el propio jefe, directo a la bolsa, una sola vez (28/12). Acaba con «FALLOS: n».
const NIVEL: String = "Cueva_Terrafina"
const ARENA := Rect2i(71, 3, 10, 10)
const OCUPADAS: Array = [Vector2i(77, 4), Vector2i(73, 7), Vector2i(78, 7), Vector2i(78, 9), Vector2i(77, 12), Vector2i(76, 8), Vector2i(74, 3)]   ## jefe, columnas, jarron, cofre, vigia


## El elemental jefe vivo de la arena (el repuesto tras morir ella; los retirados están muertos o en cola de borrado).
func _jefe_vivo() -> Combate3D:
	var r: Combate3D = null
	for e in get_nodes_in_group("combate3d"):
		if e is Combate3D and is_instance_valid(e) and not (e as Combate3D).muerto and not (e as Node).is_queued_for_deletion() and (e as Combate3D)._jefe_elem != null:
			r = e
	return r


## 28/12/2026: la boca de la arena la tapan las dos raíces de la sala del muro; se queman con lo que da esa sala (fuego + muro de dos rayas), como en la partida.
func _quemar_raices() -> void:
	_ok("la sala del muro tapa la boca con sus dos raíces", Terreno3D.bloqueada(Vector2i(69, 7)) and Terreno3D.bloqueada(Vector2i(69, 8)))
	Repertoire.set_active(PackedStringArray(["fuego"]), PackedStringArray(["flecha", "haz", "muro"]))      # con lo que se llega aquí: la prueba no pasa por el tintero ni por el cofre
	colocar_jugador(Vector2i(68, 8))
	await avanzar(5)
	lanzar("fuego", ["linea_z", "linea_z"], Vector3.RIGHT)
	await avanzar_s(6.0)
	_ok("y el muro de dos rayas las quema", not Terreno3D.bloqueada(Vector2i(69, 7)) and not Terreno3D.bloqueada(Vector2i(69, 8)))


func _escenario() -> void:
	Partida.carpeta = CARPETA
	kit_de_pruebas = false
	Flags.nuevo()
	Estado.nuevo()
	maqueta = await cargar(Exportador.ruta_escena(NIVEL))
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador if lanzador != null else null
	_ok("0 la cueva carga con jugadora y lanzador", maqueta != null and jugador != null)
	await avanzar(10)
	var muro := maqueta.find_child("ParedContinuaXiganton", true, false) as MeshInstance3D
	_ok("Una sola superficie indexada para la pared de la arena", muro != null and muro.mesh is ArrayMesh and muro.mesh.get_surface_count() == 1 and muro.mesh.surface_get_array_index_len(0) > muro.mesh.surface_get_array_len(0))
	var txt: String = FileAccess.get_file_as_string(Exportador.ruta_mapa(NIVEL))
	var filas: PackedStringArray = txt.split("\n")
	# 1 · Terreno: la arena redonda de PtJefeElemental (suelo y charcas donde el plano lo dice; las T son braseros).
	var solidas: Array = []
	var agua: int = 0
	for y in range(ARENA.position.y, ARENA.end.y):
		for x in range(ARENA.position.x, ARENA.end.x):
			var ch: String = filas[y][x]
			if ch == "~":
				agua += 1
			if ch == "." and not Vector2i(x, y) in OCUPADAS and Terreno3D.celda_solida(Vector2i(x, y), 0):
				solidas.append(Vector2i(x, y))
	_ok("1 la arena es suelo en el juego", solidas.is_empty(), str(solidas.slice(0, 6)))
	_ok("1 tiene las dos charcas a las que va a beber (4 casillas de agua)", agua == 4, str(agua))
	var muro_norte: Array = []
	for x in range(71, 81):
		if x != 76 and not Terreno3D.celda_solida(Vector2i(x, 2), 0):
			muro_norte.append(x)
	_ok("1 el borde norte es pared salvo el nicho de la salida", muro_norte.is_empty(), str(muro_norte))
	# 2 · Piezas y jefe.
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("2 Puzle3D monta sin avisos", pz != null and pz.avisos.is_empty(), str(pz.avisos) if pz != null else "sin Puzle3D")
	for id in ["jefe1", "jefe1_vigia", "jefe1_cofre", "jefe1_puerta", "a_salida_2", "jefe1_columna_oeste", "jefe1_columna_este", "jefe1_columna_sur", "jefe1_brasero_1", "jefe1_brasero_8"]:
		_ok("2 existe la pieza %s" % id, pz != null and pz.nodo(id) != null)
	_ok("2 el plano ya no lleva la G (elemental normal)", not txt.substr(0, txt.find(";")).contains("G"))
	var jefe: Combate3D = null
	for e in get_nodes_in_group("combate3d"):
		if e is Combate3D and ARENA.has_point(Terreno3D.celda_de((e as Node3D).global_position)):
			jefe = e
	_ok("2 el Xigantón está montado en la arena", jefe != null, str(jefe))
	var je: ElementalJefe = jefe.get("_jefe_elem") as ElementalJefe if jefe != null else null
	_ok("2 y es el JEFE (fases, charcas, muro de fuego), no el elemental normal", je != null)
	_ok("2 con la presentación sentado (el despertar de MS-207)", je != null and je.secuencia != null and je.modo_aparicion == "sentado", je.modo_aparicion if je != null else "")
	_ok("2 se llama Xigantón", ElementalJefe.NOMBRE == "Xigantón", ElementalJefe.NOMBRE)
	var puerta: Node = pz.nodo("jefe1_puerta") if pz != null else null
	_ok("2 la puerta de la salida empieza cerrada", puerta != null and not bool(puerta.get("abierta")))
	var cofre: Node = pz.nodo("jefe1_cofre") if pz != null else null
	_ok("2 el cofre del jefe da solo la savia (el tercer hueco lo suelta el jefe)", txt.contains("jefe1_cofre cofre") and txt.contains("abierto=cueva_terrafina.jefe1.cofre da=fragmento_savia:1\n"))
	# 3 · Se llega andando y, dos casillas dentro, salta la presentación: la boca se cierra.
	var disparos: Array = []
	var camara_juego := root.get_camera_3d()
	var apertura := {}
	if je != null and je.secuencia != null:
		# mover_hacia puede seguir esperando mientras el control está bloqueado.
		# Muestrear desde el disparo, no desde el retorno de ese movimiento.
		je.secuencia.disparada.connect(func() -> void:
			disparos.append(true)
			create_timer(2.0,false).timeout.connect(func() -> void:
				apertura["plano"] = je.secuencia.frontera.plano if is_instance_valid(je.secuencia.frontera) else 0
				apertura["bloqueo"] = root.get_camera_3d()!=camara_juego and (jugador as Jugador3D).bloqueado))
		je.secuencia.combate_abierto.connect(func() -> void:
			apertura["control"] = not (jugador as Jugador3D).bloqueado
			apertura["camara"] = root.get_camera_3d() == camara_juego
			apertura["margen"] = je._margen_entrada > 0.9 and je._siembra.is_empty()
			apertura["rotulos"] = je.titulos_mostrados)
	(jugador as Jugador3D).vida = 1.0e9          # que el jefe no la tumbe mientras se prueba
	await _quemar_raices()
	colocar_jugador(Vector2i(64, 9))
	await avanzar(5)
	var llego: bool = true
	for paso in [Vector2i(66, 8), Vector2i(70, 8), Vector2i(72, 8)]:     # por la boca de la arena (69..70, 8); al pisar la arena salta la presentación y quita el control
		llego = llego and await mover_hacia(paso, 10.0)
	_ok("3 se llega andando a la arena desde la sala de antes", llego or celda_jugador().x >= 71, "estoy en %s" % str(celda_jugador()))
	await avanzar_s(3.0)
	_ok("3 al entrar salta la presentación", not disparos.is_empty())
	_ok("3 y la boca queda cerrada (enredaderas), en sus dos casillas", Terreno3D.bloqueada(Vector2i(70, 8)) and Terreno3D.bloqueada(Vector2i(70, 7)))
	_ok("3 en la frontera la cámara y el control son del guion", apertura.get("plano",0)==2 and apertura.get("bloqueo",false),str(apertura))
	_ok("3 el epíteto identifica al defensor", je.epiteto == "Defensor de la frontera")
	await avanzar_s(12.0)
	_ok("3 devuelve cámara y control una vez presentado el jefe", apertura.get("camara",false) and apertura.get("control",false) and apertura.get("rotulos",0)==1,str(apertura))
	_ok("3 deja un segundo de guardia antes de plantar", apertura.get("margen",false))
	_ok("3 acabada la presentación, el jefe pelea (ya no está quieto)", jefe != null and not bool(jefe.get("quieto")))
	# 3b · 22/12/2026: morir ante el Xigantón, volver, pelear y vencer. Dos intentos más (el 2.º y el 3.º): cada uno exige que la cámara vuelva a verla, que reaparezca a las puertas
	# de la arena (casilla (68,8)) y no a ~90 u, que el jefe recreado traiga su secuencia (quieto hasta que ella llegue), que la boca se cierre otra vez y que él pelee.
	const COLUMNAS: Array = ["jefe1_columna_oeste", "jefe1_columna_este", "jefe1_columna_sur"]
	for intento in [2, 3]:
		# Antes de morir se gastan dos columnas: una ya deshecha y otra a medio caer. Y él deja conjurada una enredadera.
		var col_vieja: ColumnaJefe3D = pz.nodo("jefe1_columna_este") as ColumnaJefe3D
		var col_cayendo: ColumnaJefe3D = pz.nodo("jefe1_columna_sur") as ColumnaJefe3D
		_ok("3b intento %d antes de morir: el jefe tumba una columna" % intento, col_vieja != null and col_vieja.golpeada_por_jefe(jefe) and not Terreno3D.bloqueada(Vector2i(78, 7)))
		await avanzar_s(3.0)
		_ok("3b intento %d antes de morir: y se ha deshecho" % intento, not col_vieja._cuerpo.visible)
		var cel_vid := Vector2i(75, 9)
		jefe._crear_enredadera(Terreno3D.centro_de(cel_vid, Terreno3D.y_pies(cel_vid)), Vector3(0, 0, 1), 1)
		var vid: Enredadera3D = jefe._vides.back()
		await avanzar_s(1.5)
		col_cayendo.golpeada_por_jefe(jefe)
		var jg: Jugador3D = jugador as Jugador3D
		jg.set("_t_inv", 0.0)
		jg.vida = 1.0
		jg.recibir_dano(100000)
		var esperado: float = 0.0
		while jg.muerto and esperado < 12.0:
			await avanzar_s(0.5)
			esperado += 0.5
		_ok("3b intento %d: reaparece tras morir" % intento, not jg.muerto, "esperó %.1f s" % esperado)
		jg.vida = 1.0e9                               # que el jefe no la tumbe mientras se prueba
		await avanzar_s(3.0)
		var col_mal: Array = []
		for id in COLUMNAS:
			var col: ColumnaJefe3D = pz.nodo(id) as ColumnaJefe3D
			if col == null or col.roto_ya or col.cayendo or not col._cuerpo.visible or not col._cuerpo.basis.y.normalized().is_equal_approx(Vector3.UP) \
					or col.collision_layer != Lanzador3D.CAPA_REACTIVO or not Terreno3D.bloqueada(col.celda) or Ocluso3D.disolver_de(col._mats_modelo[0] if not col._mats_modelo.is_empty() else null) > 0.0:
				col_mal.append(id)
		_ok("3b intento %d: las tres columnas vuelven a estar en pie, enteras y tapando su casilla" % intento, col_mal.is_empty(), str(col_mal))
		var bra_mal: Array = []
		for k in range(1, 9):
			var bra: Node = pz.nodo("jefe1_brasero_%d" % k)
			if bra == null or not bool(bra.get("is_lit")):
				bra_mal.append(k)
		_ok("3b intento %d: los ocho braseros siguen encendidos" % intento, bra_mal.is_empty(), str(bra_mal))
		_ok("3b intento %d: la enredadera del jefe anterior ya no está ni bloquea" % intento, not is_instance_valid(vid) and not Terreno3D.bloqueada(cel_vid))
		var cel_r: Vector2i = celda_jugador()
		_ok("3b intento %d: reaparece a las puertas de la arena (68,8), fuera de ella" % intento, cel_r == Vector2i(68, 8) and not ARENA.has_point(cel_r), str(cel_r))
		var jefe_n: Combate3D = _jefe_vivo()
		var je_n: ElementalJefe = jefe_n.get("_jefe_elem") as ElementalJefe if jefe_n != null else null
		_ok("3b intento %d: hay un jefe nuevo, distinto del anterior" % intento, jefe_n != null and jefe_n != jefe and je_n != null)
		if jefe_n == null or je_n == null:
			break
		var lejos: float = Vector2(jugador.global_position.x - jefe_n.global_position.x, jugador.global_position.z - jefe_n.global_position.z).length()
		_ok("3b intento %d: fuera del radio que lo despierta (16 u)" % intento, lejos > 16.0, "%.1f u" % lejos)
		_ok("3b intento %d: el jefe nuevo trae su secuencia, en versión corta, y espera quieto" % intento, je_n.secuencia != null and je_n.secuencia.corta and bool(jefe_n.get("quieto")), "quieto=%s" % str(jefe_n.get("quieto")))
		var en_cam: Array = maqueta.get("_camara_tambien") as Array
		_ok("3b intento %d: la cámara no está pegada al jefe" % intento, not en_cam.has(jefe_n.pj) and not en_cam.has(jefe_n))
		var cam: Camera3D = root.get_camera_3d()
		_ok("3b intento %d: la jugadora está en el plano de la cámara" % intento, cam != null and cam.is_position_in_frustum(jugador.global_position))
		_ok("3b intento %d: la boca de la arena está abierta (la secuencia vieja la soltó)" % intento, not Terreno3D.bloqueada(Vector2i(70, 8)))
		_ok("3b intento %d: el jefe viejo se ha retirado" % intento, not is_instance_valid(jefe) or bool(jefe.muerto) or jefe.is_queued_for_deletion())
		var disparo_n: Array = []
		je_n.secuencia.disparada.connect(func() -> void: disparo_n.append(true))
		for paso in [Vector2i(69, 8), Vector2i(72, 8)]:
			await mover_hacia(paso, 10.0)
		await avanzar_s(5.0)
		_ok("3b intento %d: al volver a entrar salta la secuencia corta" % intento, not disparo_n.is_empty())
		_ok("3b intento %d: la boca queda cerrada otra vez" % intento, Terreno3D.bloqueada(Vector2i(70, 8)) and Terreno3D.bloqueada(Vector2i(70, 7)))
		_ok("3b intento %d: ella recupera el control" % intento, not (jugador as Jugador3D).bloqueado)
		_ok("3b intento %d: el jefe pelea (ya no está quieto)" % intento, not bool(jefe_n.get("quieto")) and jefe_n.objetivo != null)
		en_cam = maqueta.get("_camara_tambien") as Array
		_ok("3b intento %d: la cámara vuelve a encuadrarlos a los dos" % intento, en_cam.has(jefe_n.pj) or en_cam.has(jefe_n))
		var vida_antes: float = jefe_n.health
		jefe_n.receive_damage(10.0)
		_ok("3b intento %d: recibe daño" % intento, jefe_n.health < vida_antes, "%.1f → %.1f" % [vida_antes, jefe_n.health])
		jefe = jefe_n
		je = je_n
	# 4 · Cae el jefe.
	var engarces: int = 0
	if jefe != null:
		jefe.receive_damage(1.0e9)
		await avanzar(2)                                  # el botín se mira ya: a los pocos segundos el cuerpo se borra
		for it in jefe.botin_soltado:
			if String((it as Dictionary)["que"]) == "engarce_glifo":
				engarces += int((it as Dictionary)["n"])
	await avanzar_s(5.0)
	_ok("4 y la boca se vuelve a abrir", not Terreno3D.bloqueada(Vector2i(70, 8)) and not Terreno3D.bloqueada(Vector2i(70, 7)))
	_ok("4 al caer el jefe se pone la flag de la arena limpia", Flags.i().tiene("cueva_terrafina.jefe1.limpio"))
	_ok("4 y la puerta de la salida se abre", puerta != null and bool(puerta.get("abierta")))
	_ok("4 y aparece el cofre", cofre != null and (cofre as Node3D).visible if cofre is Node3D else cofre != null, str(cofre))
	# 28/12/2026 (Pablo: «deja el hueco de glifo como recompensa por derrotar al xiganton»): lo da el jefe, uno, directo a la bolsa (el suelo no se guarda y él no reaparece): la página pasa de 2 a 3 huecos.
	_ok("4 el jefe da UN engarce al caer", engarces == 1, "engarces %d" % engarces)
	_ok("4 sin moverse ella, la página ya tiene 3 huecos", Repertoire.max_sigils_per_page == 3 and Mejoras.nivel("huecos_glifo") == 1, "huecos %d · nivel %d" % [Repertoire.max_sigils_per_page, Mejoras.nivel("huecos_glifo")])
	var sueltos: int = 0
	for b in root.find_children("*", "", true, false):
		if b is BotinObjeto3D and (b as BotinObjeto3D).objeto == "engarce_glifo":
			sueltos += 1
	_ok("4 y no queda ningún engarce en el suelo", sueltos == 0, "sueltos %d" % sueltos)
	await _descargar()
	await _caso_ahogado()
	_borrar_carpeta()


## 5 · 28/12/2026: por peso (masa 8) no se le empuja: el golpe F, una flecha y el muro que viaja le hacen lo suyo sin moverlo. Red de seguridad: si aun así acaba en
## una charca (aquí se le coloca a mano), da el engarce (y solo eso: ni oro ni savia) y la salida se abre.
func _caso_ahogado() -> void:
	_borrar_carpeta()
	Flags.nuevo()
	Estado.nuevo()
	maqueta = await cargar(Exportador.ruta_escena(NIVEL))
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador if lanzador != null else null
	await avanzar(10)
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var jefe: Combate3D = _jefe_vivo()
	_ok("5 partida nueva: jefe vivo, 2 huecos y sin la flag", jefe != null and Repertoire.max_sigils_per_page == 2 and Mejoras.nivel("huecos_glifo") == 0 and not Flags.i().tiene("cueva_terrafina.jefe1.limpio"), "huecos %d" % Repertoire.max_sigils_per_page)
	if jefe == null or pz == null:
		return
	var jg: Jugador3D = jugador as Jugador3D
	jg.vida = 1.0e9
	await _quemar_raices()
	colocar_jugador(Vector2i(64, 9))
	await avanzar(5)
	for paso in [Vector2i(66, 8), Vector2i(70, 8), Vector2i(72, 8)]:
		await mover_hacia(paso, 10.0)
	await avanzar_s(15.0)                                # la presentación entera: el jefe ya pelea
	_ok("5 el jefe pesa 8", is_equal_approx(jefe.masa, 8.0), "masa %.1f" % jefe.masa)
	# Él al norte de la charca (75,10) y ella detrás de él. Quieto mientras se mide, para que sus pasos no cuenten: un empujón lo movería igual.
	var cel := Vector2i(75, 9)
	colocar_jugador(Vector2i(75, 8))
	jefe.quieto = true
	var sur := Vector3(0, 0, 1)
	var flecha: Hechizo = Hechizo.construir(load("res://nucleo/earth_rune.tres") as RuneData, {"flecha": 1})
	var golpes: Dictionary = {
		"golpe F": func() -> void: GolpeCuerpo.impactar(jg, sur),
		"flecha de tierra": func() -> void: jefe.golpe(flecha, sur),
		"muro que viaja": func() -> void: jefe.push(sur, Lanzador3D.FUERZA_EMPUJE * HechizoVivo.EMPUJE_MURO_K),
	}
	for nombre in golpes:
		jefe.position = Terreno3D.centro_de(cel, Terreno3D.y_pies(cel))
		await avanzar(3)
		var p0: Vector3 = jefe.position
		var vida0: float = jefe.health
		(golpes[nombre] as Callable).call()
		var dano: float = vida0 - jefe.health
		await avanzar_s(2.0)
		var movido: float = Vector2(jefe.position.x - p0.x, jefe.position.z - p0.z).length()
		_ok("5 %s: no lo mueve ni muere" % nombre, movido < 0.05 and not jefe.muerto, "movido %.3f u · daño %.1f" % [movido, dano])
		if nombre != "muro que viaja":
			_ok("5 %s: y le hace daño" % nombre, dano > 0.0, "daño %.1f" % dano)
	jefe.quieto = false
	var charca := Vector2i(75, 10)
	jefe.position = Terreno3D.centro_de(charca, Terreno3D.y_pies(charca))
	await avanzar_s(0.5)
	_ok("5 colocado a mano en la charca, se ahoga", jefe.muerto and jefe.se_hundio, "celda %s" % str(Terreno3D.celda_de(jefe.position)))
	var dado: Array = jefe.botin_soltado
	_ok("5 da SOLO el engarce (ni oro ni savia)", dado.size() == 1 and String((dado[0] as Dictionary)["que"]) == "engarce_glifo" and int((dado[0] as Dictionary)["n"]) == 1, str(dado))
	_ok("5 la página tiene 3 huecos", Repertoire.max_sigils_per_page == 3 and Mejoras.nivel("huecos_glifo") == 1, "huecos %d · nivel %d" % [Repertoire.max_sigils_per_page, Mejoras.nivel("huecos_glifo")])
	await avanzar_s(4.0)
	var sueltos: int = 0
	for b in root.find_children("*", "", true, false):
		if b is BotinObjeto3D and (b as BotinObjeto3D).objeto in ["engarce_glifo", "savia_elemental"]:
			sueltos += 1
	_ok("5 ni engarce ni savia en el suelo", sueltos == 0, "sueltos %d" % sueltos)
	_ok("5 flag de la arena limpia", Flags.i().tiene("cueva_terrafina.jefe1.limpio"))
	var puerta: Node = pz.nodo("jefe1_puerta")
	var cofre: Node3D = pz.nodo("jefe1_cofre") as Node3D
	_ok("5 la puerta de la salida se abre", puerta != null and bool(puerta.get("abierta")))
	_ok("5 aparece el cofre", cofre != null and cofre.visible)
	await _descargar()

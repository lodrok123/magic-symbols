extends "res://herramientas/prueba_niveles_cueva_ruinas.gd"
## 19/12/2026 (Pablo: «Integra dentro de terrafina el xiganton. Con el tercer hueco igual»). La sala de la salida de Cueva_Terrafina (la de la ruta) es ahora
## la arena del Xigantón (71,3..80,12, retocada a mano en el .txt). Sin ventana, con la escena de verdad:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_xiganton_cueva_ruta.gd
## 1. la arena es suelo en el juego y el nicho de la salida queda tras la puerta; 2. el Xigantón está montado como jefe; 3. se llega andando a la arena;
## 4. al caer el jefe la puerta se abre y aparece el cofre, que da la savia y el tercer hueco (engarce_glifo). Acaba con «FALLOS: n».
const NIVEL: String = "Cueva_Terrafina"
const ARENA := Rect2i(71, 3, 10, 10)
const OCUPADAS: Array = [Vector2i(77, 4), Vector2i(73, 7), Vector2i(78, 7), Vector2i(78, 9), Vector2i(77, 12), Vector2i(76, 8), Vector2i(74, 3)]   ## jefe, columnas, jarron, cofre, vigia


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
	_ok("2 el cofre del jefe da la savia y el tercer hueco", txt.contains("jefe1_cofre cofre") and txt.contains("da=fragmento_savia:1+engarce_glifo:1"))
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
	colocar_jugador(Vector2i(64, 9))
	await avanzar(5)
	var llego: bool = true
	for paso in [Vector2i(66, 8), Vector2i(70, 8), Vector2i(72, 8)]:     # por la boca de la arena (69..70, 8); al pisar la arena salta la presentación y quita el control
		llego = llego and await mover_hacia(paso, 10.0)
	_ok("3 se llega andando a la arena desde la sala de antes", llego or celda_jugador().x >= 71, "estoy en %s" % str(celda_jugador()))
	await avanzar_s(3.0)
	_ok("3 al entrar salta la presentación", not disparos.is_empty())
	_ok("3 y la boca queda cerrada (enredaderas)", Terreno3D.bloqueada(Vector2i(70, 8)))
	_ok("3 en la frontera la cámara y el control son del guion", apertura.get("plano",0)==2 and apertura.get("bloqueo",false),str(apertura))
	_ok("3 el epíteto identifica al defensor", je.epiteto == "Defensor de la frontera")
	await avanzar_s(12.0)
	_ok("3 devuelve cámara y control una vez presentado el jefe", apertura.get("camara",false) and apertura.get("control",false) and apertura.get("rotulos",0)==1,str(apertura))
	_ok("3 deja un segundo de guardia antes de plantar", apertura.get("margen",false))
	_ok("3 acabada la presentación, el jefe pelea (ya no está quieto)", jefe != null and not bool(jefe.get("quieto")))
	# 4 · Cae el jefe.
	if jefe != null:
		jefe.receive_damage(1.0e9)
	await avanzar_s(5.0)
	_ok("4 y la boca se vuelve a abrir", not Terreno3D.bloqueada(Vector2i(70, 8)))
	_ok("4 al caer el jefe se pone la flag de la arena limpia", Flags.i().tiene("cueva_terrafina.jefe1.limpio"))
	_ok("4 y la puerta de la salida se abre", puerta != null and bool(puerta.get("abierta")))
	_ok("4 y aparece el cofre", cofre != null and (cofre as Node3D).visible if cofre is Node3D else cofre != null, str(cofre))
	await _descargar()
	_borrar_carpeta()

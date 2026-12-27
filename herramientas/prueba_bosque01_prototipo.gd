extends "res://herramientas/prueba_nivel_ruta.gd"
## 17/12/2026 · EL PROTOTIPO DEL BOSQUE 01 (lote bosque01_prototipo, nivel Bosque01Prototipo01), con la escena de verdad y sin ventana:
##   1 · carga, Puzle3D / Zonas3D no dan avisos, cada `; pieza` existe y hay un enemigo por cada W/A (lo de `prueba_niveles_bosque`), sobre el .txt tal cual (retocado a mano);
##   2 · se entra con el kit de la ruta (22/12: lo ganado en la cueva, el muro ya viene de allí), sin rebote y con 3 huecos por página;
##   3 · los cuatro enemigos añadidos (limos de agua y tierra y el asesino) están montados;
##   4 · sin quemar la vereda de zarzas no se pasa de ella (ni a la piedra ni a la salida al Bosque 02) y es ella la que cierra; con las piezas resueltas se llega a cada claro y a la salida;
##   5 · el cofre de la laxe da el REBOTE y el de la sala de la piedra da oro, raíces y poción (el muro ya no está en el nivel).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bosque01_prototipo.gd
## Con `-- --horneado` prueba el Nivel_Bosque01Prototipo01.tscn, que es el que abre el juego; sin él, las letras. Tiene que dar 0 fallos en los dos.
## 22/12/2026: el recorrido se anda con las colisiones de verdad (`prueba_nivel_ruta._andar_fino`), no por casillas: en el horneado la rejilla cierra pasillos por los que se pasa.
## Acaba con «FALLOS: n».

const NIVEL: String = "Bosque01Prototipo01"
const MOTIVO_A_MANO: String = "retocado a mano (cabecera «GENERADO» pero con añadidos, cofres y mapa cambiados desde el 20/12): no se regenera"
const ENEMIGOS_ANADIDOS: int = 4          ## limo de agua x2, limo de tierra y asesino (`enemigo_m1..m4`, 22/12/2026)
const VEREDA_ANTES := Vector2i(29, 79)     ## la vereda es un pasillo de una casilla con dos setos (29,77 y 29,78): la casilla de antes, viniendo de la entrada…
const VEREDA_DESPUES := Vector2i(29, 76)   ## …y la de después
const BOTIN_PIEDRA: Dictionary = {"oro": 20, "raiz": 2, "pocion": 1}      ## `da=` de cats5_cofre


func _escenario() -> void:
	suelo_bajo_modelo = [Vector2i(30, 51), Vector2i(30, 53), Vector2i(28, 42), Vector2i(30, 42)]      # la tienda (30,52) y el leño (29,42): colisión con la forma del modelo
	suelo_por_casillas = not OS.get_cmdline_user_args().has("--horneado")      # en el horneado lo dice el andar fino del punto 4
	mapa_a_mano = MOTIVO_A_MANO          # 22/12/2026: el nivel ya no es lo que saca el generador
	Partida.carpeta = CARPETA
	Flags.nuevo()
	Estado.nuevo()
	await _cargar_nivel(NIVEL)
	if maqueta == null or jugador == null:
		return
	_comprobar_estatico()
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("1 hay Puzle3D", pz != null)
	if pz == null:
		return
	# 2 · el kit
	# 22/12/2026 (DECISIONES_VIGENTES, glifos de la ruta): el nivel usa el kit de ruta; el muro llega ya en el libro (27/12: cofre de la cueva, y kit de este nivel por si se salta); el rebote, en el cofre de la laxe.
	_ok("2 el nivel usa el kit de la ruta", Lanzador3D.progresion_de(maqueta) == Lanzador3D.PREFIJO_RUTA + NIVEL, Lanzador3D.progresion_de(maqueta))
	_ok("2 se entra con fuego, flecha, haz y muro", Repertoire.element_active("fuego") and Repertoire.sigil_active("flecha") and Repertoire.sigil_active("haz") and Repertoire.sigil_active("muro"),
		"%s %s" % [str(Repertoire.active_elements()), str(Repertoire.active_sigils())])
	_ok("2 sin rebote al entrar", not Repertoire.sigil_active("rebote"))
	_ok("2 tres huecos por página", Repertoire.max_sigils_per_page == 3, str(Repertoire.max_sigils_per_page))      # sigue vigente (22/12: `Mejoras.minimo_huecos_ruta`)
	# 3 · los añadidos
	var tipos: Dictionary = {}
	for k in range(1, ENEMIGOS_ANADIDOS + 1):
		var n: Node = pz.nodo("enemigo_m%d" % k)
		if n != null:
			tipos[k] = n.get_class() + ":" + String(n.name)
	_ok("3 los cuatro enemigos añadidos (3 limos del claro y el asesino) están montados", tipos.size() == ENEMIGOS_ANADIDOS, str(tipos))
	# 4 · el recorrido
	for y in range(int(_m["alto"])):
		for x in range(int(_m["ancho"])):
			Terreno3D.es_parcial(Vector2i(x, y), true)      # las formas de los objetos se buscan al preguntar: se piden todas y se espera
	await avanzar(FOTOGRAMAS_FORMAS)
	var cerrado: Dictionary = _andar_fino({})
	var abierto: Dictionary = _andar_fino(_casillas_que_abre_un_puzle())
	var p_inicio: Vector3 = jugador.position
	jugador.position = Terreno3D.centro_de(VEREDA_DESPUES, Terreno3D.y_pies(VEREDA_DESPUES))
	var tras_vereda: Dictionary = _andar_fino({})
	jugador.position = p_inicio
	var piedra: Vector2i = _celda_pieza("cofre", "cats5_cofre")
	var laxe: Vector2i = _celda_pieza("cofre", "glifo=rebote")
	var fin: Vector2i = _celda_pieza("salida", "a=BosqueProto02")
	_ok("4 están el cofre de la piedra, el de la laxe y la salida al Bosque 02", piedra.x >= 0 and laxe.x >= 0 and fin.x >= 0, "%s %s %s" % [str(piedra), str(laxe), str(fin)])
	# «Sin quemar la vereda no se avanza». La salida sola no bastaría: detrás hay más pasos cerrados. Se exige que ella sea la que cierra: se llega a su boca, no a la otra punta,
	# y desde la otra punta se sigue hasta los limos.
	_ok("4 se llega a la boca de la vereda y, sin quemarla, no se pasa", cerrado.has(VEREDA_ANTES) and not cerrado.has(VEREDA_DESPUES))
	_ok("4 pasada la vereda se sigue hasta el claro de los limos", _junto(tras_vereda, _celda_pieza("limo", "enemigo_m3")) and not tras_vereda.has(VEREDA_ANTES))
	_ok("4 sin quemar la vereda no se llega a la piedra ni a la salida al Bosque 02", not _junto(cerrado, piedra) and not _junto(cerrado, fin))
	_ok("4 con los puzles resueltos se llega a la piedra, a la laxe y a la salida", _junto(abierto, piedra) and _junto(abierto, laxe) and _junto(abierto, fin))
	var sin_llegar: Array = []
	for z in _m["lineas"]:
		var t: PackedStringArray = String(z).substr(1).strip_edges().split(" ", false)
		if t.size() >= 2 and t[0] == "zona" and String(z).contains("nombre="):
			var r: PackedStringArray = t[1].split("..")
			var a: PackedStringArray = r[0].split(",")
			var b: PackedStringArray = r[1].split(",")
			var hay: bool = false
			for y in range(a[1].to_int(), b[1].to_int() + 1):
				for x in range(a[0].to_int(), b[0].to_int() + 1):
					hay = hay or abierto.has(Vector2i(x, y))
			if not hay:
				sin_llegar.append(String(z).get_slice("nombre=", 1).get_slice(" ", 0))
	_ok("4 se llega a todos los claros", sin_llegar.is_empty(), str(sin_llegar))
	# 6 · la emboscada (playtest 17/12: «no he podido pasar la sala de los goblins»): salen al pasillo a su encuentro, ella entra y la puerta
	#     no debe cerrarse dejando a uno fuera; caídos todos, la sala se abre.
	await _emboscada(pz)
	# 5 · los cofres: la laxe da el rebote; el de la piedra da oro, raíces y poción (22/12: ya no da el muro; 27/12: la gema de fuego se va a la prisión).
	var c_pie: Node = pz.nodo(_id_pieza("cofre", "cats5_cofre"))
	var c_reb: Node = pz.nodo(_id_pieza("cofre", "glifo=rebote"))
	if c_pie != null:
		c_pie.call("abrir")
		for k in range(30):                       # la tapa tarda: hasta 15 s
			if bool(c_pie.get("es_abierto")):
				break
			await avanzar_s(0.5)
		await avanzar_s(3.0)                      # el botín llega a la mochila un poco después
	_ok("5 el cofre de la piedra se abre y pone su flag", c_pie != null and bool(c_pie.get("es_abierto")) and Flags.i().tiene(String(c_pie.get("flag_abierto"))))
	var dado: Dictionary = {}
	for b in (c_pie.get("botin_dado") as Array) if c_pie != null else []:
		dado[String(b["que"])] = int(b["n"])
	_ok("5 el cofre de la piedra da oro, raíces y poción", dado == BOTIN_PIEDRA, str(dado))
	_ok("5 el cofre de la piedra no da el muro (ya viene en el libro) ni el rebote", Repertoire.sigil_active("muro") and not Repertoire.sigil_active("rebote"))
	var abre_reb: Variant = c_reb.call("abrir") if c_reb != null else null
	print("      cofre de la laxe: ", c_reb.name if c_reb != null else "(no está)", " abrir → ", abre_reb, " cerrado ", c_reb.get("es_cerrado") if c_reb != null else "", " oculto ", c_reb.get("es_oculto") if c_reb != null else "")
	await _esperar_glifo("rebote")
	_ok("5 el cofre de la laxe da el rebote", Repertoire.sigil_active("rebote"), str(Repertoire.active_sigils()))
	_borrar_carpeta()


## El plano del .txt tal cual (el de `prueba_nivel_ruta`), con lo que pide además `_comprobar_estatico`. 22/12/2026.
func _mapa_de(nombre: String) -> Dictionary:
	var m: Dictionary = super._mapa_de(nombre)
	m.merge({"salas": [], "stats": {"enemigos": 0}, "cabana": {}, "leido_del_txt": true})
	return m


func _emboscada(pz: Puzle3D) -> void:
	var cj: Node = pz.nodo("cerrojo_7")
	var vg: Node = pz.nodo("vigia_7")
	_ok("6 están el vigía y el cerrojo de la emboscada", cj != null and vg != null)
	if cj == null or vg == null:
		return
	var sala: Array = cj.get("sala")
	colocar_jugador(Vector2i(18, 50))                 # donde estaba Pablo al salirle (pasillo al sur de la puerta 18,44)
	await avanzar_s(1.0)
	# Sin ventana los goblins no andan (no hay modelo): el guerrero se pone a mano donde lo dejó la salida al encuentro, en el pasillo.
	var guerrero: Node3D = null
	for e in vg.get("vistos"):
		if is_instance_valid(e) and String(e.name).contains("warrior"):
			guerrero = e
	_ok("6 está el guerrero de la emboscada", guerrero != null)
	if guerrero == null:
		return
	var casa: Vector3 = guerrero.global_position
	guerrero.global_position = Terreno3D.centro_de(Vector2i(18, 47), casa.y)
	colocar_jugador(Vector2i(18, 41))               # ella entra en la sala con él aún en el pasillo
	var mal: bool = false
	for i in range(8):
		await avanzar_s(0.25)
		mal = mal or bool(cj.get("cerrado"))
	_ok("6 con el guerrero en el pasillo la puerta no se cierra (antes se cerraba y lo dejaba fuera para siempre)", not mal)
	guerrero.global_position = casa                 # vuelve (o la sigue) a la sala
	await avanzar_s(1.0)
	_ok("6 con todos dentro la sala se cierra", bool(cj.get("cerrado")))
	for e in vg.get("vistos"):
		if is_instance_valid(e) and not bool(e.get("muerto")):
			e.call("recibir_golpe_cuerpo", Vector3.FORWARD, 999.0, 0.0)
	await avanzar_s(2.0)
	_ok("6 caídos todos, la sala se abre", not bool(cj.get("cerrado")) and bool(cj.get("vencido")), "cerrado %s" % str(cj.get("cerrado")))


func _junto(b: Dictionary, c: Vector2i) -> bool:
	for d in [Vector2i.ZERO, Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		if b.has(c + d):
			return true
	return false


func _linea_pieza(tipo: String, con: String) -> PackedStringArray:
	for l in _m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] == tipo and (con == "" or String(l).contains(con)):
			return t
	return PackedStringArray()


func _celda_pieza(tipo: String, con: String) -> Vector2i:
	var t: PackedStringArray = _linea_pieza(tipo, con)
	return Vector2i(t[3].to_int(), t[4].to_int()) if t.size() >= 5 else Vector2i(-1, -1)


func _id_pieza(tipo: String, con: String) -> String:
	var t: PackedStringArray = _linea_pieza(tipo, con)
	return t[1] if t.size() >= 5 else ""


## La ceremonia del cofre tarda: espera hasta 15 s a que el glifo esté activo.
func _esperar_glifo(g: String) -> void:
	for i in range(30):
		if Repertoire.sigil_active(g):
			return
		await avanzar_s(0.5)

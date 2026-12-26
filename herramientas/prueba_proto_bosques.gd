extends "res://herramientas/prueba_niveles_bosque.gd"
## LOS DOS BOSQUES EN PROTO (28/11/2026, ronda 6; herramientas/generar_niveles_bosque.gd: BosqueProto01 → BosqueProto02). Hermana corta de `prueba_niveles_bosque.gd` (usa sus comprobaciones: el .txt es lo que saca el
## generador, la escena carga sin avisos de piezas, cada `; pieza` existe, se anda de la entrada a cada claro y a cada salida) y le suma lo propio de los proto:
##   · el kit `proto_bosques` (se resuelve todo desde que se entra: fuego y agua + flecha, línea, rebote y buscar; sin barrera ni altura);
##   · están los puzles de la propuesta (con su cofre o premio) y ningún cofre de glifo. 26/12 (Pablo): el 02 ya no tiene campamento, jefe ni farol de buscar;
##   · el enlace Proto01 → Proto02 funciona; la vuelta va al Bosque 01 de la ruta (26/12, Bosque01Prototipo01), y la otra salida del 02 apunta a Monte Sumicio;
##   · mide el TIEMPO DE CARGA y la MEMORIA (estática) al cargar cada escena.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_proto_bosques.gd [-- rapido | medir]      (rapido: sin andar por todos los claros · medir: solo carga y mide)
## Acaba con «FALLOS: n».

const P01: Array = ["braseros_premio", "piedra_premio", "braseros_puerta", "contrafuego", "rele_braseros", "piedra_pista", "dragon_brasero", "puente_cuerda", "setas_veneno", "rebote_brasero_pared"]
const P02: Array = ["gotera_brasero", "vagoneta_curva", "puente_aliviadero", "cofre_balsa", "rocas_dos_placas", "roca_tras_seto", "peso_y_brasero", "riega_pulsador", "dos_riegos", "lugar_apostadero_biosbardo", "lugar_porton_leno"]
const Catalogo_t = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
var _mediciones: Array = []


func _escenario() -> void:
	Partida.carpeta = CARPETA
	kit_de_pruebas = false                  # el kit de verdad de cada escena (aquí, proto_bosques)
	Flags.nuevo()
	Estado.nuevo()
	var rapido: bool = OS.get_cmdline_user_args().has("rapido")
	if OS.get_cmdline_user_args().has("medir"):            # `-- medir`: solo carga cada escena y anota tiempo y memoria (con la máquina en reposo)
		for n in ["BosqueProto01", "BosqueProto02"]:
			await _medir_carga(n)
			maqueta.get_parent().remove_child(maqueta)
			maqueta.queue_free()
			maqueta = null
			await avanzar(10)
		_borrar_carpeta()
		return
	_ok("0 los dos proto están en Niveles.ESCENAS con su escena", Niveles.existe("BosqueProto01") and Niveles.existe("BosqueProto02"))
	_ok("0 el kit proto_bosques es de demo (filtra barrera y altura) y trae lo que piden los 22 puzles", Repertoire.KITS_DE_DEMO.has("proto_bosques") and Lanzador3D.PROGRESIONES.has("proto_bosques"))
	var kit: Dictionary = Lanzador3D.PROGRESIONES["proto_bosques"]
	var glifos: Array = Lanzador3D.glifos_del_kit("proto_bosques")
	_ok("0 kit: fuego y agua; flecha, línea, rebote y buscar; sin barrera ni altura", (kit["sellos"] as Array).has("fuego") and (kit["sellos"] as Array).has("agua") and glifos.has("flecha") and glifos.has("haz") and glifos.has("muro") and glifos.has("rebote") and glifos.has("buscar") and not glifos.has("barrera") and not glifos.has("altura"), str(glifos))
	# 01
	await _medir_carga("BosqueProto01")
	_comprobar_proto(P01, false)
	_comprobar_kit_activo()
	await _comprobar_estatico()
	await _recorrer(not rapido)
	_ok("1 Proto01: la entrada del nivel anterior (a_salida_1) apunta a Cueva_Terrafina (su llegada del este)", _destino_de("a_salida_1") == "Cueva_Terrafina:llegada_m1", _destino_de("a_salida_1"))
	# 01 → 02
	var ent_02: Vector2i = _entrada_de("BosqueProto02", "desde_proto01")
	var vieja: Node = maqueta
	var t0: int = Time.get_ticks_msec()
	await _cruzar_salida("a_salida_2")
	_ok("5 de Proto01 se viaja a Proto02 (escena nueva)", maqueta != vieja and _nivel_de(maqueta) == "BosqueProto02", _nivel_de(maqueta))
	_ok("5 y se llega a la entrada «desde_proto01» de Proto02", celda_jugador() == ent_02, "%s / %s" % [str(celda_jugador()), str(ent_02)])
	print("      [MEDIDA] viaje Proto01 → Proto02 (con su carga): %.1f s de pared" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _preparar_nivel("BosqueProto02")
	_comprobar_a_mano()
	_ok("5 Proto02: la otra salida (a_salida_2) apunta a Monte Sumicio y ese nivel existe", _destino_de("a_salida_2") == "MonteSumicio:desde_fraga" and Niveles.existe("MonteSumicio"), _destino_de("a_salida_2"))
	# la vuelta
	var ent_01: Vector2i = _entrada_de("Bosque01Prototipo01", "llegada_b2")
	vieja = maqueta
	await _cruzar_salida("a_salida_1")
	_ok("5 la vuelta: de Proto02 se va al Bosque 01 de la ruta", maqueta != vieja and _nivel_de(maqueta) == "Bosque01Prototipo01", _nivel_de(maqueta))
	_ok("5 y se llega a su entrada «llegada_b2»", celda_jugador() == ent_01, "%s / %s" % [str(celda_jugador()), str(ent_01)])
	print("")
	print("== CARGA Y MEMORIA (headless: la memoria es la estática de Godot, sin GPU) ==")
	for m in _mediciones:
		print("  %s" % m)
	_borrar_carpeta()


## Los proto sacan una salida por el lado ESTE/OESTE (el padre solo las tenía al norte/sur): para llegar «junto a» ella se prefiere la casilla hacia dentro del mapa (a dos pasos
## en la perpendicular al borde), porque la ruta más corta a la de al lado (0, 2) pasaba por encima de la propia salida y viajaba antes de tiempo.
func _vecina_distinta(c: Vector2i) -> Vector2i:
	var dir: Vector2i = Vector2i.ZERO
	var w: int = int(_m.get("ancho", 0))
	var h: int = int(_m.get("alto", 0))
	if w > 0 and h > 0:
		var d_e: int = c.x
		var d_o: int = w - 1 - c.x
		var d_n: int = c.y
		var d_s: int = h - 1 - c.y
		var m: int = mini(mini(d_e, d_o), mini(d_n, d_s))
		if m == d_o:
			dir = Vector2i(-2, 0)
		elif m == d_e:
			dir = Vector2i(2, 0)
		elif m == d_s:
			dir = Vector2i(0, -2)
		else:
			dir = Vector2i(0, 2)
	if dir != Vector2i.ZERO and _pisable(c + dir):
		return c + dir
	return super._vecina_distinta(c)


func _destino_de(id: String) -> String:
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var n: Node = pz.nodo(id) if pz != null else null
	return String(n.get("destino")) if n != null else ""


## Carga el nivel y anota cuánto tarda (pared) y la memoria estática antes y después.
func _medir_carga(nombre: String) -> void:
	var m0: int = OS.get_static_memory_usage()
	var t0: int = Time.get_ticks_msec()
	await _cargar_nivel(nombre)
	var dt: float = (Time.get_ticks_msec() - t0) / 1000.0
	var m1: int = OS.get_static_memory_usage()
	var linea: String = "%s: carga %.1f s · memoria estática %.0f MB → %.0f MB (+%.0f MB) · pico %.0f MB" % [nombre, dt, m0 / 1048576.0, m1 / 1048576.0, (m1 - m0) / 1048576.0, OS.get_static_memory_peak_usage() / 1048576.0]
	_mediciones.append(linea)
	print("      [MEDIDA] " + linea)


## Los puzles de la propuesta, sus cofres y premios, el campamento y el jefe.
func _comprobar_proto(lista: Array, con_jefe: bool) -> void:
	var puestos: Dictionary = _m["puzles"] as Dictionary
	var ids: Array = []
	for k in puestos:
		ids.append(String(puestos[k]))
	var faltan: Array = lista.filter(func(c) -> bool: return not ids.has(c))
	_ok("6 %s: están los %d puzles de la propuesta (faltan: %s)" % [_nivel_actual, lista.size(), str(faltan)], faltan.is_empty(), str(ids))
	var cat: Dictionary = Catalogo_t.todos()
	var premio_o_salida: int = 0
	for c in lista:
		var tipo: String = String((cat[c] as Dictionary)["tipo"])
		if tipo == "premio" or tipo == "salida":
			premio_o_salida += 1
	var cofres: int = 0
	var cofres_glifo: int = 0
	for l in _m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 3 and t[0] == "pieza" and t[2] == "cofre":
			cofres += 1
			if String(l).contains(" glifo="):
				cofres_glifo += 1
	for o in _m["objetos"]:
		if String(o["tipo"]) == "cofre":
			cofres += 1
	_ok("6 %s: hay cofre o premio para cada puzle de premio o de salida (%d puzles, %d cofres)" % [_nivel_actual, premio_o_salida, cofres], cofres >= premio_o_salida)
	_ok("6 %s: ningún cofre da un glifo (las recompensas van después): %d" % [_nivel_actual, cofres_glifo], cofres_glifo == 0)
	var roles: Dictionary = {}
	for s in _m["salas"]:
		roles[String(s["rol"])] = int(roles.get(String(s["rol"]), 0)) + 1
	_ok("6 %s: %s campamento goblin y %s sala de jefe (roles %s)" % [_nivel_actual, "hay" if con_jefe else "no hay", "hay" if con_jefe else "no hay", str(roles)], (int(roles.get("campamento", 0)) == 1) == con_jefe and (int(roles.get("jefe", 0)) == 1) == con_jefe)


## 26/12: el Bosque 02 está hecho a mano, así que no se compara con lo que sacaría el generador: se mira el archivo y lo que monta el juego. Que se ande de punta a
## punta lo comprueba `prueba_camino_transitable -- BosqueProto02`.
func _comprobar_a_mano() -> void:
	var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa("BosqueProto02"))
	_ok("6 BosqueProto02: el mapa está hecho a mano y la herramienta no lo pisa", not texto.contains(Exportador.MARCA))
	_ok("6 BosqueProto02: sin Elemental ni campamento (Pablo, 26/12)", not texto.contains("; pieza jefe1_") and not texto.contains("; pieza camp1_"))
	var faltan: Array = P02.filter(func(c) -> bool: return not texto.contains(">" + String(c)))
	_ok("6 BosqueProto02: están sus puzles", faltan.is_empty(), "faltan " + str(faltan) if not faltan.is_empty() else "")
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("2 BosqueProto02: Puzle3D monta todas las piezas sin avisos", pz != null and pz.avisos.is_empty(), str(pz.avisos) if pz != null else "sin Puzle3D")
	_ok("6 BosqueProto02: usa el kit de la ruta", Lanzador3D.progresion_de(maqueta) == Lanzador3D.PREFIJO_RUTA + "BosqueProto02" and Repertoire.sigil_active("muro") and Repertoire.sigil_active("rebote")
		and not Repertoire.sigil_active("barrera") and not Repertoire.sigil_active("altura"), str(Repertoire.active_sigils()))


	# Andando sin resolver nada: con el lazo del Elemental tapado se cortó el ÚNICO paso a Sumicio, y las pruebas que viajan por las salidas no lo veían.
	var vistas: Dictionary = {_entrada_de_escena("desde_proto01"): true}
	var cola: Array = vistas.keys()
	while not cola.is_empty():
		var c: Vector2i = cola.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not vistas.has(c + d) and not Terreno3D.bloqueada(c + d) and not Terreno3D.es_vacio(c + d) and not Terreno3D.es_agua(c + d):
				vistas[c + d] = true
				cola.append(c + d)
	for sitio in [["la salida a Sumicio (delante del portón)", Vector2i(82, 4)], ["el apostadero del biosbardo", Vector2i(38, 51)], ["el helecho", Vector2i(16, 47)], ["el nido", Vector2i(50, 73)],
			["el foxo", Vector2i(65, 48)], ["el molino por el sur", Vector2i(56, 76)]]:
		_ok("7 BosqueProto02: andando sin resolver nada se llega a %s" % sitio[0], vistas.has(sitio[1]), str(sitio[1]))


func _entrada_de_escena(nombre: String) -> Vector2i:
	for n in get_nodes_in_group("entrada_nivel"):
		if String(n.get("nombre")) == nombre:
			return Terreno3D.celda_de((n as Node3D).global_position)
	return Vector2i(-1, -1)


## Con la escena montada, el repertorio de la jugadora es el del proto: todo lo que piden los puzles y nada de barrera ni altura.
func _comprobar_kit_activo() -> void:
	_ok("6 %s: el repertorio es el del proto (fuego, agua, flecha, línea, rebote, buscar) y sin barrera ni altura" % _nivel_actual,
		Repertoire.element_active("fuego") and Repertoire.element_active("agua") and Repertoire.sigil_active("flecha") and Repertoire.sigil_active("linea") and Repertoire.sigil_active("rebote") and Repertoire.sigil_active("buscar")
		and not Repertoire.sigil_active("barrera") and not Repertoire.sigil_active("altura"), str(Repertoire.active_sigils()))

@abstract
# Maqueta (prueba_test2), capa 8 de 12: lo que pide cada letra del plano (_colocar_letras), puentes, hilos, colisiones, horneado y nivel editable (.tscn).
extends "res://presentacion/maqueta/maqueta_cueva_ruinas.gd"

func _colocar_letras() -> void:
	# "matas" y "flores" de Meshy salieron mal (rocas de cristal y bolas): retiradas, las pone Hierba3D.
	# "caja_cristal" también: los empujables son cubos (_colocar_empujables).
	# 12/11: sin "tocon" en la siembra al azar. Un tocón ya es un objeto sólido que arde (TOCONES): sembrado por hash cerraba casillas de paso que el mapa no pedía
	# (en el lab de playtest tapaba (27,6) y desviaba la ruta del goblin). Los tocones los pone el nivel a mano; su hueco en la siembra lo ocupan las setas.
	# 26/11: el decorado suelto de los claros (antes la lista `decor` de aquí: arbusto, arbusto con flores, piedras y setas) sale de la tabla, papel `decor_claro`.
	# Con `decorado_bioma`, además, ni una pieza suelta sobre la casilla de una pieza de puzle (cofre, jarrón, brasero…): las del pack son más grandes que las piedrecitas de siempre.
	var casillas_puzle: Dictionary = {}
	var reglas := get_node_or_null("Reglas")
	if reglas != null and reglas.has_method("celdas_reservadas_decorado"):
		for reservada: Vector2i in reglas.call("celdas_reservadas_decorado"):
			casillas_puzle[reservada] = true
			_sin_hierba[reservada] = true
	if decorado_bioma:
		for q in _celdas_puzle_del_mapa():
			casillas_puzle[q] = true
	for y in range(_lado):
		for x in range(_mapa[y].length()):
			var c := Vector2i(x, y)
			var l: String = _letra(c)
			var h: int = _hash(x, y, 3)
			if String(LETRAS_DEL_NIVEL.get(nivel, "")).contains(l):
				continue            # 11/12: letra propia del nivel (la coloca su script de reglas), no la de la maqueta
			_en_marcador = not "#~.,cUtxV".contains(l)      # pared, agua, suelos, arcos `U`, tienda, empalizada y estandarte son decorado; el resto (también los canales `-` `L`) sale de un marcador
			if l in [".", "g", "R"] and _ruinas_ss():
				_adornos_ss(c, l)            # 25/11: escombros, piedras y cajas del pack Stylescape (estilo «ruinas»)
			match l:
				" ":
					_bloqueadas[c] = true          # fuera de lo pintado: no se pisa
				"#":
					if not (_modo_escena or _modo_nivel) or x == 0 or y == 0 or x == _mapa[y].length() - 1 or y == _lado - 1:
						_bloqueadas[c] = true      # en modo escena el borde sigue cerrado; el resto lo deciden las piezas del .tscn
					if estilo == "cueva" and _lostcave():
						_paredes_lostcave(c)
					elif (_ruinas_ss() or (PAREDES_SS.disponible() and _en_muros_ruina(c))) and _paredes_ss(c):
						pass                       # 25/11: muro fino del pack Stylescape (los `#` sin suelo al lado siguen abajo: árbol). 12/12: también los de un `; muros_ruina` en cualquier estilo
					elif _interior():
						pass                       # 2/12: ruinas de interior: la masa de muro es oscuridad (`_suelo_oscuro_interior`), no bosque
					elif estilo == "cueva":
						_pared_cueva(c)
					elif estilo == "pantano":
						_muro_pantano(c, h)
					elif h % 6 == 0:
						# (de siempre: arbusto o roca grande a partes iguales, por `h % 2`; con `decorado_bioma`, también arbustos y rocas con musgo del pack)
						var menor: String = _del_papel_en("masa_menor", h, c)
						_poner(menor if menor != "" else ("arbusto" if h % 2 == 0 else "roca_grande"), c, ALTO, true)
						_cierre_borde(c)          # 20/12: borde natural legible (la cinta de rocas y raíces en las caras que dan a suelo)
					else:
						# Toda casilla de pared lleva un árbol: antes 1 de cada 4 quedaba sin modelo y era un hueco que parecía
						# paso pero bloqueaba (pared invisible). Juego, 2026-10-06.
						_poner(_arbol_de_muro(h, c), c, ALTO, true)
						_cierre_borde(c)
				"~":
					_bloqueadas[c] = true
					if h % 9 == 0:
						_poner("juncos", c, ALTO_AGUA, false)
				"b":
					# 11/10 (Pablo): el puente de piedra rúnica, FIJO: siempre se cruza (antes, con objetos_reactivos, era el plegable
					# que levantado bloqueaba la casilla hasta que lo tendía el tótem de rayo; `_poner_puente` se queda por si se vuelve a él).
					_poner_puente_fijo(c)
				"z":
					if objetos_reactivos:
						_reactivo_pieza("seto", "seto_seco", c, ALTO, true)
					else:
						_poner("seto_seco", c, ALTO, true)
				"l":
					if objetos_reactivos:
						_reactivo_pieza("tronco", "tronco", c, ALTO, true)
					else:
						_poner("tronco", c, ALTO, true)
				"h":
					_planta_recogible("seta", "setas", c)
				"r":
					_bloqueadas[c] = true
					if objetos_reactivos:
						_poner_telarana(c)
					else:
						_cartel_plano(VFX + "telarana.png", _centro_celda(c, ALTO + 1.0), 2.0, false, Color.WHITE)
				"j", "k", "i":
					var el: String = {"j": "fuego", "k": "agua", "i": "rayo"}[l]
					if objetos_reactivos:
						_reactivo_pieza("totem", "totem_runico", c, ALTO, true, false, 0.0, el)
					else:
						_poner("totem_runico", c, ALTO, true, false, 0.0)
						var col: Color = COLOR_ELEMENTO[el]
						_disco(VFX + "circulo_runico.png", _centro_celda(c, Y_DECAL), S * 1.1, col)
						_luz(_centro_celda(c, ALTO + 1.4), col, 1.0, 3.5)
				"B":
					# Barrera de fuego: la casilla bloquea (el Lanzador pone una BarreraFuego por casilla) y su fuego se dibuja luego
					# como UNA pared por tramo recto (_colocar_barreras_fuego), no una llama por casilla (7.11).
					_bloqueadas[c] = true
					_cel_barrera.append(c)
				"F":
					if objetos_reactivos:
						_reactivo_pieza("fogata", "fogata", c, ALTO, true, false, -1.0, "", true)
					else:
						_poner("fogata", c, ALTO, true, false)
						_fuego(_centro_celda(c, ALTO + 0.1))
				"T":
					if objetos_reactivos:
						var br_t: Reactivo3D = _reactivo_pieza("brasero", "brasero", c, ALTO, true, false)
						if estilo == "ruinas":
							BraseroPack.vestir(br_t, "pie", self, c)      # 3/12: en las ruinas, el brasero de piedra del pack (si está; si no, el de siempre)
					else:
						_poner("brasero", c, ALTO, true, false)
						_fuego(_centro_celda(c, ALTO + 1.25), 0.6)
				"n", "Q":
					var tendero: Pj3D = poner_puesto(c, PJ_LIBRERA if l == "n" else PJ_ALQUIMISTA)
					if _reglas != null:
						_reglas.registrar_npc("librera" if l == "n" else "alquimista", tendero)
				"M":
					var librera: Pj3D = _npc(PJ_LIBRERA, _pos_marca(c, ALTO))
					_bloqueadas[c] = true
					if _reglas != null and _reglas.has_method("registrar_npc"):
						_reglas.registrar_npc("librera", librera)      # 9.8: sin esto la librera del Bosque no habla
				"m":
					# Guardabosques (el que habla en el Test de jugabilidad): la regla le pone nombre y diálogo.
					var gb: Pj3D = _npc(PJ_GUARDABOSQUES, _pos_marca(c, ALTO))
					_bloqueadas[c] = true
					if _reglas != null:
						_reglas.registrar_npc("guardabosques", gb)
					_mascota_guardabosques.call_deferred(gb)      # cuando el nivel ya está montado (para saber qué casillas se pisan)
				"p", "a", "w":
					# Losas del suelo (contacto, desbloqueo de agua y de viento): las pinta y vigila la regla.
					_sin_hierba[c] = true
					if _reglas != null:
						_reglas.registrar_losa(l, c)
				"D":
					_poner("dummy", c, ALTO, true, false, 0.0)
				"Z":
					if cofres_de_letra and ResourceLoader.exists("res://arte/piezas/cofre.tscn"):      # 13/12: ver `cofres_de_letra`
						var cofre_z: Node3D = (load("res://arte/piezas/cofre.tscn") as PackedScene).instantiate() as Node3D
						cofre_z.name = "cofre_letra_%d_%d" % [c.x, c.y]
						cofre_z.position = _centro_celda(c, ALTO)
						_props.add_child(cofre_z)
						_sin_hierba[c] = true
						_bloqueadas[c] = true
				"s", "f":
					_planta_recogible("seta" if l == "s" else "flor", "seta_reactiva" if l == "s" else "flor_reactiva", c)
					_esporas(_centro_celda(c, ALTO + 0.5))
				"q":
					# 13/12 (Pablo: «mejoraría el asset… identidad tipo raíz de Giamonios (con savia carmesí)»): la raíz retorcida grande (`raiz_mundo`) en vez de la
					# pequeña con cristales azules, de cara a la cámara, y vestida con las vetas y las gotas de savia (presentacion/raiz_giamonios.gd).
					# Va como nodo propio (no por lotes: el lote no admite el overlay ni las gotas). Montando desde un .tscn de nivel, o sin la pieza, la raíz de siempre.
					var raiz_q: Node3D = null if (_modo_escena or _modo_nivel) else _pieza("raiz_mundo", false)
					if raiz_q != null:
						raiz_q.name = "raiz_giamonios_%d_%d" % [c.x, c.y]
						raiz_q.position = _centro_celda(c, ALTO - HUNDIR)
						raiz_q.scale *= 1.45
						_props.add_child(raiz_q)
						_bloqueadas[c] = true
						_sin_hierba[c] = true
						preload("res://presentacion/raiz_giamonios.gd").vestir(raiz_q, 1.3)
					else:
						_poner("raiz_reactiva", c, ALTO, true)
					_esporas(_centro_celda(c, ALTO + 0.5))
				"A", "W":
					var quien: Array = PJ_GOBLIN
					if l == "A":
						quien = PJ_ARQUERO if (_reglas != null or arqueros) else PJ_ESPADACHIN
					var g: Pj3D = _personaje(quien, _pos_marca(c, ALTO))
					if g != null:
						_goblins.append(g)
				"G":
					# Elemental de bosque (marcador G, tipo "elemental"): entra en `_goblins` como los demás; el Jugador3D le cuelga
					# su Combate3D al arrancar (equipar reconoce el id y le da el comportamiento propio). La altura sale de ALTO_PJ.
					var el: Pj3D = _personaje(PJ_ELEMENTAL, _pos_marca(c, ALTO))
					if el != null:
						_goblins.append(el)
				"X":
					# El arco nuevo (arco_ruina, mercado.glb) ya tiene la abertura hacia la cámara; el viejo
					# (arco_puerta, objetos.glb) la tiene a +-X y hay que girarlo. Se cruza de norte a sur.
					var arco: String = _id_real("arco_puerta")
					var giro_arco: float = 0.0 if arco == "arco_ruina" else 90.0
					if _reglas is Jugabilidad3D:
						giro_arco += 90.0       # la puerta del test de jugabilidad se cruza de oeste a este
					if _giros.has(c):
						giro_arco = float(_giros[c])     # el mapa en archivo lo dice (`; giro x y grados`)
					_poner(arco, c, ALTO, false, false, giro_arco)
					if _de_archivo or nivel == "Bosque":
						_poner_runas_puerta(c, giro_arco)    # 9.7: la puerta de las tres runas
				"E":
					_poner("portal_salida", c, ALTO, false, false, 0.0)
					_destellos(_centro_celda(c, ALTO + 1.5), Color(0.75, 0.9, 1.0))
				"K":
					if objetos_reactivos:
						_reactivo_pieza("placa", "placa_peso", c, ALTO, false, false)
					else:
						_poner("placa_peso", c, ALTO, false, false)
				"S":
					_jugador = _personaje(PJ_JUGADOR, _pos_marca(c, ALTO))
				",", "c":
					pass        # 9.6: hierba corta (la siembra Hierba3D, baja) y cauce seco (_construir_cauce): sin decorado
				"U":
					# 9.6: arco de piedra por el que se pasa (decorado, no marcador): no bloquea. Giro: `; giro` del mapa o 0.
					_poner("arco_ruina", c, ALTO, false, false, 0.0)
				"t":
					# 10/10: tienda goblin (decorado, bloquea). Letra libre: el nivel solo la pinta donde quiere campamento.
					_sin_hierba[c] = true
					_poner("tienda_goblin", c, ALTO, true, false)
				"x":
					_sin_hierba[c] = true
					# 5/11 (Pablo, playtest: «muros no lógicos»): el modelo corre a lo largo de X a 0°; en un tramo que va de norte a sur (el campamento: x = 28)
					# salía de través, a rayas perpendiculares al muro y con huecos. `_giro_de_tramo` la pone a 90° cuando el muro sigue por Z (`; giro` manda).
					_poner("empalizada_goblin", c, ALTO, true, false, _giro_de_tramo(c))
				"V":
					_sin_hierba[c] = true
					_poner("estandarte_goblin", c, ALTO, true, false)
				"y":
					# 10/10: puerta del campamento. ARDE (Reactivo3D `puerta_goblin`): al consumirse libera la casilla.
					_sin_hierba[c] = true
					if objetos_reactivos:
						_reactivo_pieza("puerta_goblin", "puerta_goblin", c, ALTO, true, false, _giro_de_tramo(c))
					else:
						_poner("puerta_goblin", c, ALTO, true, false, _giro_de_tramo(c))
				"o":
					# 10/10: torre del campamento. ARDE (Reactivo3D `torre_goblin`).
					_sin_hierba[c] = true
					if objetos_reactivos:
						_reactivo_pieza("torre_goblin", "torre_goblin", c, ALTO, true, false)
					else:
						_poner("torre_goblin", c, ALTO, true, false)
				"-", "L":
					# 10/10: canal de ruinas, recto (`-`) o codo (`L`): decorado que no bloquea (se camina por encima). El giro de
					# la pieza (`; giro x y grados`) es solo visual: por dónde corre el agua lo decide la vecindad de casillas.
					_sin_hierba[c] = true
					var pieza_canal: Node3D = _poner("canal_recto" if l == "-" else "canal_codo", c, ALTO, false, false, 0.0)
					if pieza_canal != null:
						_piedra_canal(pieza_canal, c)
				"e":
					# 9.7: fuente eléctrica: el cristal con chispas permanentes (Reactivo3D tipo emisor_rayo, objetos_3d.gd).
					_sin_hierba[c] = true
					if objetos_reactivos:
						_reactivo_pieza("emisor_rayo", "cristal_sanctuario", c, ALTO, true, false, 0.0, "rayo")
					else:
						_poner("cristal_sanctuario", c, ALTO, true, false, 0.0)
				"u":
					# 9.7: surtidor: tinaja de ruinas (antes: pilar en su pila); con agua echa el chorro y avisa (activado "surtidor").
					_sin_hierba[c] = true
					if objetos_reactivos:
						_reactivo_pieza("surtidor", "tinaja_ruina", c, ALTO, true, false, 0.0, "agua")
					else:
						_poner("tinaja_ruina", c, ALTO, true, false, 0.0)
				"C":
					# 7/11: cuenco de piedra con agua (Reactivo3D `cuenco`, objetos_3d.gd): se ve el agua; el calor la revienta en una nube de vapor. El visual lo pone el propio Reactivo3D (`_montar_cuenco`:
					# la pila del puzle; `cuenco_piedra.glb` es una laja plana y no sirve de cuenco), así que la pieza que se pide aquí solo hace de relleno.
					_sin_hierba[c] = true
					if objetos_reactivos:
						_reactivo_pieza("cuenco", "cuenco_piedra", c, ALTO, true, false, 0.0, "agua")
					else:
						_poner("cuenco_piedra", c, ALTO, true, false, 0.0)
				".":
					if estilo == "cueva":
						if h % 11 == 0 and _junto_a_pared(c):        # cueva: estalagmitas y rocas pegadas a la pared, no en medio del paso
							if _lostcave():
								_decor_lostcave(c)
							else:
								_poner(String(DECOR_CUEVA[_hash(x, y, 5) % DECOR_CUEVA.size()]), c, ALTO, false)
					elif h % 9 == 0 and _tipo_suelo(c) == 0 and nivel != "pruebas" and not casillas_puzle.has(c):      # el banco de pruebas va limpio
						var suelto: String = _del_papel_en("decor_claro", _hash(x, y, 5), c)
						if suelto != "":
							_poner(suelto, c, ALTO, false)

	_en_marcador = false
	_colocar_barreras_fuego()
	_enlazar_reactivos()
	_colocar_puentes_reactivos()

## Puentes reactivos (marcador `P`): una fila de losas bajo el agua que sube cuando se activa el marcador enlazado. El color de
## las runas es el del elemento del activador (cian si no tiene). Por qué la casilla pasa a letra `b`: el resto del juego (altura
## del jugador y goblins, hielo, agua) decide por la letra; así la casilla ya es puente y no agua.
func _colocar_puentes_reactivos() -> void:
	for d in _puentes_def:
		var celdas: Array = (d as Dictionary)["celdas"]
		var centros: Array = []
		for c in celdas:
			centros.append(_centro_celda(c, ALTO_AGUA))
		var act: Reactivo3D = null
		for r in _reactivos:
			if is_instance_valid(r) and r.celda == ((d as Dictionary)["activador"] as Vector2i):
				act = r
		var color: Color = Color(0.2, 0.9, 1.0)
		if act != null and Vfx3D.COLOR.has(act.elemento):
			color = Vfx3D.COLOR[act.elemento]
		var pr := PuenteReactivo3D.new()
		pr.name = "puente_reactivo"
		_props.add_child(pr)
		pr.preparar(celdas, centros, ALTO_AGUA + 0.12, ALTO_AGUA, _fx, color)
		pr.losa_lista.connect(_al_tender_losa)
		if act != null:
			# Hilo de luz del activador a la primera losa (por casillas andables, con pocos giros). La hierba no lo tapa.
			var ruta: Array = _ruta_hilo(act.celda, celdas)
			if ruta.size() >= 2:
				var puntos: Array = []
				for q in ruta:
					puntos.append((q as Dictionary)["p"])
					_sin_hierba[(q as Dictionary)["c"]] = true
				var hilo := HiloLuz3D.new()
				hilo.name = "hilo_luz"
				_props.add_child(hilo)
				hilo.preparar(puntos, color)
				pr.poner_hilo(hilo, 0.6)
		if act != null:
			act.activado.connect(func(_t: String, _e: String) -> void: pr.tender(act.global_position))
		elif (d as Dictionary)["activador"] != Vector2i(-1, -1):
			_avisos.append("puente reactivo: no hay objeto reactivo en la casilla %s" % str((d as Dictionary)["activador"]))

## Ruta del hilo de luz: de la casilla del activador a la orilla junto a la losa más cercana, por casillas sin agua ni objetos,
## con un pequeño castigo por cada giro (rutas rectas y limpias). Devuelve [{c: casilla, p: punto del mundo}]; el último punto
## entra un poco en la losa. Vacío si no hay camino.
func _ruta_hilo(origen: Vector2i, celdas_puente: Array) -> Array:
	var primera: Vector2i = celdas_puente[0]
	var dmin: int = 1 << 30
	for c in celdas_puente:
		var d: int = absi((c as Vector2i).x - origen.x) + absi((c as Vector2i).y - origen.y)
		if d < dmin:
			dmin = d
			primera = c
	var dirs: Array = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	var dist: Dictionary = {}
	var previo: Dictionary = {}
	var cubos: Dictionary = {0: [Vector3i(origen.x, origen.y, 4)]}
	dist[Vector3i(origen.x, origen.y, 4)] = 0
	var final: Vector3i = Vector3i(-1, -1, -1)
	var coste: int = 0
	while coste <= 3000 and final.x < 0:
		if cubos.has(coste):
			var i: int = 0
			while i < (cubos[coste] as Array).size() and final.x < 0:
				var s: Vector3i = (cubos[coste] as Array)[i]
				i += 1
				if int(dist.get(s, 1 << 30)) != coste:
					continue
				var cs := Vector2i(s.x, s.y)
				if absi(cs.x - primera.x) + absi(cs.y - primera.y) == 1:
					final = s
					break
				for k in range(4):
					var n: Vector2i = cs + (dirs[k] as Vector2i)
					if not _en_mapa(n) or _es_agua(_letra(n)) or _letra(n) == "#" or _bloqueadas.has(n):
						continue
					var nuevo: int = coste + 10 + (0 if (s.z == 4 or s.z == k) else 6)
					var ns := Vector3i(n.x, n.y, k)
					if nuevo < int(dist.get(ns, 1 << 30)):
						dist[ns] = nuevo
						previo[ns] = s
						if not cubos.has(nuevo):
							cubos[nuevo] = []
						(cubos[nuevo] as Array).append(ns)
		coste += 1
	if final.x < 0:
		return []
	var celdas: Array = []
	var cur: Vector3i = final
	while true:
		celdas.push_front(Vector2i(cur.x, cur.y))
		if not previo.has(cur):
			break
		cur = previo[cur]
	var res: Array = []
	for c in celdas:
		res.append({"c": c, "p": _centro_celda(c, ALTO + 0.14)})
	# el último tramo entra en la losa hasta un cuarto de casilla de su borde
	var ult: Vector2i = celdas[celdas.size() - 1]
	var haz: Vector2 = Vector2(primera - ult)
	var centro: Vector3 = _centro_celda(primera, ALTO_AGUA + 0.26)
	res.append({"c": primera, "p": centro - Vector3(haz.x, 0.0, haz.y) * (S * 0.25)})
	return res

func _al_tender_losa(c: Vector2i) -> void:
	Terreno3D.poner_letra(c, "b")      # 13/10 (M5): la letra es del terreno; `_mapa` es solo la copia de carga (dibujo)
	_liberar(c)

## 7.11: una pared de fuego continua por cada tramo recto de barrera (letras `B` contiguas, o un marcador `B` con `largo`).
## La luz y las brasas van dentro de la pared (Vfx3D.fuego_pared); `apagar_tramo` la parte cuando el agua apaga una casilla.
func _colocar_barreras_fuego() -> void:
	var tramos: Array = _muros_def if _modo_nivel else HorneadorNivel.tramos_barrera(_cel_barrera)
	for t in tramos:
		var td: Dictionary = t
		var celdas: Array = td["celdas"]
		var centros: Array = []
		for ce in celdas:
			centros.append(_centro_celda(ce as Vector2i, ALTO))
		_fx.fuego_pared(celdas, centros, Vector3.BACK if bool(td["vertical"]) else Vector3.RIGHT, S)


## --- 6.10 camino A: nivel editable (.tscn con nodos Pieza3D) ---

## Transform de `n` respecto a `raiz` (el .tscn instanciado no está en el árbol: no hay global_transform).
func _transform_en(n: Node3D, raiz: Node) -> Transform3D:
	var t: Transform3D = n.transform
	var padre: Node = n.get_parent()
	while padre != null and padre != raiz and padre is Node3D:
		t = (padre as Node3D).transform * t
		padre = padre.get_parent()
	return t

## Lee las Pieza3D del .tscn del nivel y hace con ellas lo mismo que _poner: lotes de decorado, sombra de contacto y casilla
## bloqueada (la que contiene su posición). Lo que el Lanzador llama «huellas» sale de aquí sin cambios (calcular_huellas lee _lotes).
func _instanciar_escena() -> void:
	var ps: PackedScene = load(_ruta_escena()) as PackedScene
	if ps == null:
		_avisos.append("no se pudo cargar " + _ruta_escena())
		_modo_escena = false
		return
	var raiz: Node = ps.instantiate()
	var colocadas: int = 0
	for n in raiz.find_children("*", "Pieza3D", true, false):
		var pz: Pieza3D = n as Pieza3D
		var id_pedido: String = pz.id
		var id: String = _id_real(id_pedido)
		var t: Transform3D = _transform_en(pz, raiz)
		var p: Vector3 = t.origin
		var escala: float = t.basis.get_scale().x
		if objetos_reactivos and TOCONES.has(id) and _tocon_reactivo(id_pedido, t):
			colocadas += 1
			continue
		if pz.bloquea:
			var cp: Vector2i = _celda_de(p)
			_bloqueadas[cp] = true
			_celdas_pieza[cp] = true
			_poner_colision(id_pedido, t)
			if MUROS_COLISION.has(id):
				_celdas_muro[cp] = true
		if decorado_por_lotes:
			if not _tiene_plantilla(id):
				continue
			if not _lotes.has(id):
				_lotes[id] = []
			(_lotes[id] as Array).append(t)
			if SOMBRA_CONTACTO.has(id):
				var r: float = float(SOMBRA_CONTACTO[id]) * escala
				_sombras.append(Transform3D(Basis.IDENTITY.scaled(Vector3(r * 2.0, 1.0, r * 1.7)), Vector3(p.x, Y_DECAL - 0.005, p.z)))
		else:
			var nodo: Node3D = _pieza(id)
			if nodo == null:
				continue
			nodo.transform = t
			_props.add_child(nodo)
		colocadas += 1
	raiz.free()
	print("Nivel desde ", _ruta_escena(), ": ", colocadas, " piezas")

## El cuerpo sólido de una pieza que bloquea, en la capa CAPA_SOLIDO del Lanzador. Es lo que lee la fuente de solidez por
## nodos: «lo que se ve es lo que choca». La escala del nodo se aplica a mano a la forma (un StaticBody con escala no uniforme
## deforma la colisión), y solo se respeta el giro en Y.
func _poner_colision(id_pedido: String, t: Transform3D) -> void:
	if _solidos == null:
		_solidos = Node3D.new()
		_solidos.name = "Solidos"
		add_child(_solidos)
	var f: Dictionary = Pieza3D.forma_colision(id_pedido)
	var k: float = t.basis.get_scale().x
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = Lanzador3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	cuerpo.add_to_group("bloquea")
	cuerpo.position = t.origin
	cuerpo.rotation.y = t.basis.orthonormalized().get_euler().y
	# 21/10 (diario 227): los cascos medidos sobre el contorno del modelo, uno por trozo (un arco = dos pilares y el paso libre). Una caja que envolvía los dos pilares tapaba el paso.
	for cs in Pieza3D.formas_colision(id_pedido, k):
		cuerpo.add_child(cs)
	if cuerpo.get_child_count() == 0:
		# Sin cascos (pieza más baja que `ColisionPieza.ALTO_MIN_SOLIDO` pero marcada como que bloquea): la caja/cilindro de siempre.
		var forma := CollisionShape3D.new()
		if bool(f["cilindro"]):
			var cil := CylinderShape3D.new()
			cil.radius = float(f["radio"]) * k
			cil.height = float(f["alto"]) * k
			forma.shape = cil
		else:
			var caja := BoxShape3D.new()
			caja.size = (f["tam"] as Vector3) * k
			forma.shape = caja
		forma.position = (f["centro"] as Vector3) * k
		cuerpo.add_child(forma)
	_ajustar_muro(cuerpo, _id_real(id_pedido))
	_solidos.add_child(cuerpo)

## Cuerpo de contorno: un cilindro de `radio` en los pies de algo (NPC, objeto), en la capa de lo sólido.
func _poner_contorno(pies: Vector3, radio: float) -> void:
	if _solidos == null:
		_solidos = Node3D.new()
		_solidos.name = "Solidos"
		add_child(_solidos)
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = Lanzador3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	cuerpo.add_to_group("bloquea")
	cuerpo.position = Vector3(pies.x, ALTO, pies.z)
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = radio
	cil.height = 1.6
	forma.shape = cil
	forma.position = Vector3(0.0, 0.8, 0.0)
	cuerpo.add_child(forma)
	_solidos.add_child(cuerpo)

## Con el nivel en .tscn la solidez pasa a ser la de la colisión real (Lanzador3D.activar_fuente_nodos). El motor de física
## no ve los cuerpos recién creados hasta un par de fotogramas de física, por eso se espera. Hasta entonces manda el diccionario.
## Lo que NO es una pieza del .tscn (agua, borde, NPC, objetos reactivos, la puerta…) sigue en `_bloqueadas` y se traspasa
## a la fuente como bloqueo «extra», para que la fuente por nodos lo vea igual que antes.
func _activar_solidez_por_nodos() -> void:
	# 12/10 (Pablo): contorno (círculo en los pies) de los NPC quietos y de los objetos reactivos: cuerpos en CAPA_SOLIDO ANTES de
	# esperar a la física, para que la fuente por nodos los vea como el resto de piezas (casilla «parcial»: se rodean, no se atraviesan).
	var contorno: Dictionary = {}
	for n in _npcs_contorno:
		if is_instance_valid(n):
			var cn: Vector2i = _celda_de((n as Node3D).global_position)
			_poner_contorno((n as Node3D).global_position, RADIO_CONTORNO_NPC)
			contorno[cn] = true
	# 12/11: los objetos reactivos ya NO llevan un círculo fijo de 0,4 u (igual para una seta que para una tinaja): su casilla pasa a la fuente como bloqueo de juego
	# y la jugadora choca con el contorno de SU modelo (Terreno3D.FuenteNodos._formas_de); hechizos y enemigos siguen viendo la casilla.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree() or Terreno3D.mundo_s != self:
		return
	var n: int = Lanzador3D.activar_fuente_nodos(self)
	if n == 0 and not _celdas_pieza.is_empty():
		push_warning("PruebaTest2: la física no ve las piezas del nivel; vuelvo a la solidez por casillas.")
		Lanzador3D.activar_fuente_casillas()
		return
	for c in _bloqueadas.keys():
		if not _celdas_pieza.has(c) and not contorno.has(c):
			Lanzador3D.bloquear_celda(c)
	# 12/11: los muros ya no bloquean su casilla entera: chocan con su cuerpo macizo (`_ajustar_muro`). `_celdas_muro` se sigue apuntando (herramientas de medida).
	print("Solidez por colisión: ", n, " casillas de piezas, ", _bloqueadas.size() - _celdas_pieza.size(), " extra")

## 13/10 (P4): F9 SÍ hornea (medido: tres F9 seguidos dejaron tres horneados idénticos y sus copias), pero es síncrono: empaquetar ~370
## piezas deja el juego quieto varios segundos y la única señal era un `print` en la consola, así que parecía una pausa y se volvía
## a pulsar (cada pulsación aparta el anterior como `_copia_<hora>`). Ahora: aviso visible en el HUD ANTES de bloquear (se esperan dos
## fotogramas para que se dibuje), resultado visible después, y las F9 que llegaron durante el bloqueo se ignoran (3 s de margen).
var _horneando: bool = false

var _ms_hornear: int = -100000

func _hornear_con_aviso() -> void:
	if _horneando or Time.get_ticks_msec() - _ms_hornear < 3000:
		return
	_horneando = true
	var espera: String = "HORNEANDO… el juego se queda quieto unos segundos"
	_avisos.append(espera)
	_actualizar_hud()
	await get_tree().process_frame
	await get_tree().process_frame
	var ruta: String = hornear()
	_avisos.erase(espera)
	var res: String = ("Horneado: " + ruta.get_file()) if ruta != "" else "F9: no se ha horneado nada (mira la consola)"
	_avisos.append(res)
	_actualizar_hud()
	_ms_hornear = Time.get_ticks_msec()
	_horneando = false
	await get_tree().create_timer(8.0).timeout
	_avisos.erase(res)

## F9: hornea lo que las letras han colocado como `niveles/Nivel_<Nombre>.tscn` (ver HorneadorNivel). Con el nivel ya cargado
## desde su .tscn no hace nada: ese archivo manda y tiene tus ediciones. Para volver a generarlo desde las letras (PISA las
## ediciones; la versión anterior se aparta como `..._copia_<hora>.tscn`): poner `usar_escena = false` y pulsar F9.
func hornear() -> String:
	if _modo_nivel or _modo_escena:
		print("Hornear: este nivel ya se ha cargado de su .tscn, que manda sobre las letras. Para regenerarlo desde las letras (pisa las ",
			"ediciones) desmarca `usar_escena` en PruebaTest2 y vuelve a pulsar F9.")
		return ""
	var extras: Array = []
	if _reglas is Jugabilidad3D:
		for r in Jugabilidad3D.RECOGIBLES:
			extras.append({"grupo": "recogible", "tipo": String(r[0]), "c": Vector2i(int(r[1]), int(r[2]))})
		extras.append({"letra": "n", "c": Jugabilidad3D.PUESTO_CELDA})
		extras.append({"letra": "Q", "c": Jugabilidad3D.PUESTO_CELDA + Vector2i(0, 3)})
		# Los setos sueltos de las reglas (no son letras del mapa): los que de verdad se pusieron, que ya constan en el registro.
		for r in _registro:
			var rd: Array = r
			var c_seto: Vector2i = rd[1]
			if String(rd[0]) == "seto_seco" and String(rd[4]) == "marcador" and _letra(c_seto) == ".":
				extras.append({"letra": "z", "c": c_seto})
	for e in _empuj_def:
		extras.append({"grupo": "empujable", "tipo": String(e[0]), "c": e[1] as Vector2i})
	if nivel == "pruebas":
		for e in NivelPruebas.piezas():
			extras.append({"rotulo": String(e[0]), "c": e[1] as Vector2i})
	var datos: Dictionary = {"nivel": nivel, "mapa": Terreno3D.mapa if Terreno3D.datos_propios else _mapa, "registro": _registro, "extras": extras}
	return HorneadorNivel.hornear(datos)


## --- 7.2: el nivel editable (Nivel_<Nombre>.tscn) ---

## Contrato con el Juego (7.5): el rectángulo del nivel en casillas DEL MUNDO de la maqueta. En un nivel editable es el
## rectángulo pintado del GridMap (puede no ser cuadrado), ya desplazado para que empiece en (0, 0): la maqueta mueve el .tscn
## entero -`origen_nivel()` casillas al cargarlo, así `_lado`, `_celda_de` y `centro_de` del Lanzador siguen valiendo.
## Con las letras, el cuadrado de siempre.
func limites() -> Rect2i:
	if (_modo_nivel or _de_archivo) and _ancho > 0 and _alto > 0:
		return Rect2i(0, 0, _ancho, _alto)
	return Rect2i(0, 0, _lado, _lado)

## Transform de un nodo del .tscn en el mundo de la maqueta: respecto a la raíz del nivel y desplazado -_origen casillas.
func _t_nivel(n: Node3D) -> Transform3D:
	var t: Transform3D = _transform_en(n, _nivel_raiz)
	t.origin += _desplaza
	return t

## ¿Esta pieza (id y cuerpo) está bajo un nodo con ese nombre? (Piezas / Borde)
func _bajo(n: Node, nombre: String, raiz: Node) -> bool:
	var p: Node = n.get_parent()
	while p != null and p != raiz:
		if String(p.name) == nombre:
			return true
		p = p.get_parent()
	return false

## La letra de `c` en unas filas de texto (las del nivel que se está leyendo); fuera, " ".
static func _letra_en(filas: Array, c: Vector2i) -> String:
	if c.y < 0 or c.y >= filas.size() or c.x < 0 or c.x >= (filas[c.y] as String).length():
		return " "
	return (filas[c.y] as String)[c.x]

## Recorre el .tscn y da todas las piezas (nodos con metadato `id`; no se baja dentro de ellas).
func _piezas_de(n: Node, fuera: Array) -> void:
	for h in n.get_children():
		if h.has_meta("id"):
			fuera.append(h)
		else:
			_piezas_de(h, fuera)

## Lee el nivel y deja listo lo que `_ready` esperaba de las letras: el mapa (`_mapa`), los giros de los marcadores, los
## guardados y los empujables. El resto de la maqueta (agua, hierba, personajes, objetos reactivos…) no se entera.
func _leer_nivel() -> void:
	var ps: PackedScene = load(HorneadorNivel.ruta(nivel)) as PackedScene
	if ps == null:
		_avisos.append("no se pudo cargar " + HorneadorNivel.ruta(nivel))
		_modo_nivel = false
		return
	_leer_nivel_de(ps.instantiate())

## 13/10: lee un nivel ya instanciado. El juego le pasa el .tscn recién cargado (fuera del árbol); la vista del suelo del
## editor (vista_suelo_editor.gd) le pasa la escena ABIERTA, para construir el suelo con este mismo código. Solo lee.
func _leer_nivel_de(raiz: Node) -> void:
	_nivel_raiz = raiz
	var suelo: GridMap = null
	for g in _nivel_raiz.find_children("*", "GridMap", true, false):
		suelo = g as GridMap
		break
	if suelo == null or suelo.mesh_library == null:
		_avisos.append("el nivel no tiene GridMap de suelo")
		_modo_nivel = false
		return
	# El rectángulo del nivel = la caja de las casillas pintadas (cualquier origen, también negativo). Antes salía del
	# metadato `lado` de la raíz, que se copia al duplicar un nivel (Nivel_Bosque heredó 16 de Nivel_Pruebas).
	var usadas: Array[Vector3i] = suelo.get_used_cells()
	if usadas.is_empty():
		_avisos.append("el GridMap del nivel está vacío")
		_modo_nivel = false
		return
	var mn := Vector2i(usadas[0].x, usadas[0].z)
	var mx := mn
	var por_celda: Dictionary = {}      ## Vector2i -> [planta, item]: si hay varias plantas, manda la más alta
	var otras_plantas: int = 0
	for u in usadas:
		var c2 := Vector2i(u.x, u.z)
		mn = Vector2i(mini(mn.x, c2.x), mini(mn.y, c2.y))
		mx = Vector2i(maxi(mx.x, c2.x), maxi(mx.y, c2.y))
		if u.y != 0 and not bool(suelo.get_meta("plantas_jugables", false)):
			otras_plantas += 1
		if not por_celda.has(c2) or int((por_celda[c2] as Array)[0]) < u.y:
			por_celda[c2] = [u.y, suelo.get_cell_item(u)]
	if otras_plantas > 0:
		_avisos.append("%d casillas del suelo en otra planta (no la 0): cuentan como suelo de la 0 (Q/E del GridMap cambian de planta)" % otras_plantas)
	if not suelo.position.is_zero_approx():
		_avisos.append("el nodo Suelo está desplazado %s: el cargador lo ignora (déjalo en 0, 0, 0)" % str(suelo.position))
	_origen = mn
	_ancho = mx.x - mn.x + 1
	_alto = mx.y - mn.y + 1
	_desplaza = Vector3(-float(mn.x) * S, 0.0, -float(mn.y) * S)
	var lado: int = maxi(_ancho, _alto)
	var filas: Array = []
	for y in range(lado):
		filas.append(" ".repeat(lado))       # " " = sin pintar: sin suelo y bloqueada
	for c2 in por_celda:
		var cc: Vector2i = (c2 as Vector2i) - mn
		var l: String = HorneadorNivel.letra_de_item(suelo.mesh_library, int((por_celda[c2] as Array)[1]))
		filas[cc.y] = (filas[cc.y] as String).substr(0, cc.x) + l + (filas[cc.y] as String).substr(cc.x + 1)
	var giros: Dictionary = {}
	_escalas = {}
	_marcas.clear()
	_muros_def.clear()
	_puentes_def.clear()
	_desvios.clear()
	_canal_llenos.clear()
	_canal_tf.clear()
	_marca_tf.clear()
	for n in _nivel_raiz.find_children("*", "Marcador3D", true, false):
		var mk: Marcador3D = n as Marcador3D
		var t: Transform3D = _t_nivel(mk)
		var c: Vector2i = _celda_de(t.origin)
		if c.x < 0 or c.y < 0 or c.x >= lado or c.y >= lado or _letra_en(filas, c) == " ":
			_avisos.append("marcador fuera del suelo pintado: %s en la casilla %s del editor" % [mk.name, str(c + mn)])
			continue
		var giro: float = fposmod(rad_to_deg(t.basis.orthonormalized().get_euler().y), 360.0)
		giros[c] = snappedf(giro, 0.01)
		if mk.letra == "u":
			# La tinaja respeta dónde la pusiste DENTRO de su casilla (el resto de marcadores se centran).
			var centro: Vector3 = _centro_celda(c, 0.0)
			_desvios[c] = Vector2(t.origin.x - centro.x, t.origin.z - centro.z)
		_marca_tf[c] = t
		if mk.letra == "-" or mk.letra == "L":
			_canal_tf[c] = t          # 13/10: la piedra y el agua van donde el marcador está en el editor, no al centro de la casilla
		if (mk.letra == "-" or mk.letra == "L") and mk.lleno:
			_canal_llenos[c] = true
		var esc: Vector3 = t.basis.get_scale()
		if not esc.is_equal_approx(Vector3.ONE):
			_escalas[c] = esc
		if mk.letra == "B":
			# Barrera de fuego (7.11): un marcador cubre `largo` casillas a lo largo de su eje X (el más cercano: horizontal o vertical).
			var vertical: bool = absf(t.basis.x.z) > absf(t.basis.x.x)
			var dir := Vector2(0.0, 1.0) if vertical else Vector2(1.0, 0.0)
			var cubiertas: Array = []
			for k in range(maxi(mk.largo, 1)):
				var off: float = (float(k) - float(maxi(mk.largo, 1) - 1) * 0.5) * S
				var pos := Vector2(t.origin.x, t.origin.z) + dir * off
				var cb := Vector2i(int(floor(pos.x / S)), int(floor(pos.y / S)))
				if cb.x < 0 or cb.y < 0 or cb.x >= lado or cb.y >= lado or cubiertas.has(cb):
					continue
				cubiertas.append(cb)
				filas[cb.y] = (filas[cb.y] as String).substr(0, cb.x) + "B" + (filas[cb.y] as String).substr(cb.x + 1)
			if not cubiertas.is_empty():
				_muros_def.append({"celdas": cubiertas, "vertical": vertical})
			continue
		if mk.letra == "P":
			# Puente reactivo: las casillas que cubre (a lo largo de su eje X) deben ser AGUA; se quedan como agua y bloqueadas
			# hasta que lo activa el marcador enlazado (PuenteReactivo3D las convierte en puente una a una).
			var vert: bool = absf(t.basis.x.z) > absf(t.basis.x.x)
			var d2 := Vector2(0.0, 1.0) if vert else Vector2(1.0, 0.0)
			var cubre: Array = []
			for k in range(maxi(mk.largo, 1)):
				var of2: float = (float(k) - float(maxi(mk.largo, 1) - 1) * 0.5) * S
				var p2 := Vector2(t.origin.x, t.origin.z) + d2 * of2
				var cp2 := Vector2i(int(floor(p2.x / S)), int(floor(p2.y / S)))
				if cp2.x < 0 or cp2.y < 0 or cp2.x >= lado or cp2.y >= lado or cubre.has(cp2):
					continue
				if _letra_en(filas, cp2) != "~":
					_avisos.append("puente reactivo %s: la casilla %s del editor no es agua" % [mk.name, str(cp2 + mn)])
					continue
				cubre.append(cp2)
			var ca: Vector2i = Vector2i(-1, -1)
			var an: Marcador3D = mk.get_node_or_null(mk.activador) as Marcador3D if not mk.activador.is_empty() else null
			if an != null:
				ca = _celda_de(_t_nivel(an).origin)
			else:
				_avisos.append("puente reactivo %s sin activador: no se tenderá nunca" % mk.name)
			if not cubre.is_empty():
				_puentes_def.append({"celdas": cubre, "activador": ca})
			continue
		if mk.letra != "":
			filas[c.y] = (filas[c.y] as String).substr(0, c.x) + mk.letra + (filas[c.y] as String).substr(c.x + 1)
		else:
			_marcas.append({"grupo": mk.grupo, "tipo": mk.tipo, "c": c, "giro": giro})
	# Paredes (#): las casillas donde hay una pieza del Borde. Las del Borde y nada más: un árbol suelto de Piezas no es pared.
	var piezas: Array = []
	_piezas_de(_nivel_raiz, piezas)
	var guardados: Array = []
	_celdas_canal.clear()
	for pn in piezas:
		var pz: Node3D = pn as Node3D
		var cp: Vector2i = _celda_de(_t_nivel(pz).origin)
		if cp.x < 0 or cp.y < 0 or cp.x >= lado or cp.y >= lado:
			continue
		# Los canales del nivel horneado son piezas (no letras): sus casillas son las que llena el agua (_montar_canal).
		var id_canal: String = String(pz.get_meta("id"))
		if id_canal == "canal_recto" or id_canal == "canal_codo":
			_celdas_canal[cp] = true
		if _bajo(pz, "Borde", _nivel_raiz) and _letra_en(filas, cp) != " ":      # sin suelo debajo sigue vacía
			filas[cp.y] = (filas[cp.y] as String).substr(0, cp.x) + "#" + (filas[cp.y] as String).substr(cp.x + 1)
		if String(pz.get_meta("id")) == "baldosa_guardado":
			guardados.append(cp)
	var m := PackedStringArray()
	for f in filas:
		m.append(String(f))
	_mapa = m
	_giros = giros
	_guardados = guardados
	var emp: Array = []
	for mc in _marcas:
		if String((mc as Dictionary)["grupo"]) == "empujable":
			emp.append([String((mc as Dictionary)["tipo"]), (mc as Dictionary)["c"]])
	_empuj_def = emp
	print("Nivel leído de ", HorneadorNivel.ruta(nivel), ": ", _ancho, "×", _alto, " casillas desde ", _origen, " del editor, ",
		_marcas.size(), " marcadores de datos, ", guardados.size(), " guardados")

## Lo que el .tscn aporta: el decorado (a los lotes de siempre, para que se dibuje igual y barato) y la colisión REAL de cada
## pieza (su StaticBody3D, capa MUNDO). Una pieza con `bloquea` falso no lleva cuerpo. Las celdas que ocupan esos cuerpos
## son las que la fuente de solidez por nodos (Lanzador3D) ve como bloqueadas.
func _instanciar_nivel() -> void:
	var piezas: Array = []
	_piezas_de(_nivel_raiz, piezas)
	var colocadas: int = 0
	var hundidas: int = 0
	for pn in piezas:
		var pz: Node3D = pn as Node3D
		var id_pedido: String = String(pz.get_meta("id"))
		var id: String = _id_real(id_pedido)
		var t: Transform3D = _t_nivel(pz)
		# Una pieza por debajo del suelo se sube a él: al soltarla arrastrando en el editor, Godot la deja en y = 0 (las casillas
		# del GridMap no tenían colisión) y en el juego quedaba enterrada bajo la tapa del bloque (a ALTO). Lo que está por
		# encima del suelo no se toca.
		var y_suelo: float = ALTO_AGUA if _es_agua(_letra(_celda_de(t.origin))) else ALTO
		if t.origin.y < y_suelo - 0.15:
			t.origin.y = y_suelo
			hundidas += 1
		var p: Vector3 = t.origin
		var escala: float = t.basis.get_scale().x
		if objetos_reactivos and TOCONES.has(id) and _tocon_reactivo(id_pedido, t):
			colocadas += 1
			continue
		var es_muro: bool = MUROS_COLISION.has(id)      # 12/10 (Pablo): un muro bloquea siempre, aunque la pieza no lo marque
		if bool(pz.get_meta("bloquea", false)) or es_muro:
			var cuerpo: StaticBody3D = pz.get_node_or_null("cuerpo") as StaticBody3D
			if cuerpo != null:
				_poner_cuerpo(cuerpo, t, p, id)
				if es_muro:
					_marcar_muro(cuerpo, t, p)
			elif es_muro:
				# Sin cuerpo propio: el de la biblioteca de piezas (su caja), para que el muro exista de verdad.
				var cp_m: Vector2i = _celda_de(p)
				_bloqueadas[cp_m] = true
				_celdas_pieza[cp_m] = true
				_poner_colision(id_pedido, t)
				var f_m: Dictionary = Pieza3D.forma_colision(id_pedido)
				var k_m: float = t.basis.get_scale().x
				var mitad_m: Vector3 = (t.basis.orthonormalized() * (((f_m["tam"] as Vector3) if not bool(f_m["cilindro"]) else Vector3(float(f_m["radio"]) * 2.0, 1.0, float(f_m["radio"]) * 2.0)) * 0.5 * k_m)).abs()
				_marcar_muro_caja(t * ((f_m["centro"] as Vector3) * k_m), mitad_m)
			elif PAREDES_CUEVA.has(id):
				# 17/11 (Pablo, generador de mapas: «arregla las paredes de cueva para que bloqueen al hornear»): el kit de paredes de la Cueva no trae
				# `cuerpo`, así que un nivel de cueva HORNEADO se quedaba sin paredes (la jugadora se metía una o dos casillas en la roca). Una pared de
				# cueva llena su casilla: se bloquea ENTERA, igual que hace la letra `#` cuando el nivel sale de las letras. Sin `_celdas_pieza`: pasa a
				# la fuente de solidez como bloqueo de casilla (`_activar_solidez_por_nodos`). Si se mueve la pieza en el editor, bloquea donde quede.
				_bloqueadas[_celda_de(p)] = true
			else:
				# 17/12/2026 (Bosque 01 horneado para el ajuste fino): los árboles y rocas de Pure Nature (`pn_*`) bloquean pero su escena no trae `cuerpo`.
				# Antes solo se avisaba y en el horneado se atravesaban; ahora bloquean su casilla, IGUAL que con las letras (`_poner`: `_bloqueadas[c]`),
				# que es lo que se jugó. Si se mueven en el editor, bloquean donde queden.
				# 20/12/2026 (Pablo: «todas las colisiones deben ser visibles, relativas al modelo; nada por grid»): con cuerpo medido sobre su modelo (`_poner_colision`,
				# el tronco del árbol, el contorno de la roca), como las piezas de los marcadores; la casilla sigue contando para hechizos y enemigos (grupo «bloquea»).
				# Solo si la pieza no tiene casco que medir (más baja que ColisionPieza.ALTO_MIN_SOLIDO) se queda la casilla entera de antes.
				var cp_n: Vector2i = _celda_de(p)
				_bloqueadas[cp_n] = true
				if not Pieza3D.cascos_colision(id_pedido).is_empty():
					_celdas_pieza[cp_n] = true
					_poner_colision(id_pedido, t)
		if (id.begins_with("ss_") or id.begins_with("lost_")) and _instanciar_escena_pack(id, t) != null:
			colocadas += 1      # 17/12: las piezas de pack (`; ss`, vestido de ruinas) se montan como con las letras (`_poner_escena`): mismo material, musgo y transparencia
			continue
		if decorado_por_lotes:
			if not _tiene_plantilla(id):
				continue
			if not _lotes.has(id):
				_lotes[id] = []
			(_lotes[id] as Array).append(t)
			if SOMBRA_CONTACTO.has(id):
				var r: float = float(SOMBRA_CONTACTO[id]) * escala
				_sombras.append(Transform3D(Basis.IDENTITY.scaled(Vector3(r * 2.0, 1.0, r * 1.7)), Vector3(p.x, Y_DECAL - 0.005, p.z)))
		else:
			var nodo: Node3D = _pieza(id)
			if nodo == null:
				continue
			nodo.transform = t
			_props.add_child(nodo)
		colocadas += 1
	# Los rótulos del nivel (Label3D bajo `Rotulos`, p. ej. los del banco de pruebas) se copian tal cual al decorado.
	for l in _nivel_raiz.find_children("*", "Label3D", true, false):
		var et: Label3D = (l as Label3D).duplicate() as Label3D
		et.position = _t_nivel(l as Node3D).origin
		_props.add_child(et)
	if hundidas > 0:
		_avisos.append("%d piezas estaban bajo el suelo (y < %.2f): subidas a él" % [hundidas, ALTO])
	print("Nivel desde ", HorneadorNivel.ruta(nivel), ": ", colocadas, " piezas")

## Copia el StaticBody3D de la pieza del .tscn a la maqueta, en su sitio. Las casillas que toca se apuntan en `_bloqueadas`
## (lo siguen leyendo la hierba y el reparto de objetos), y como «de pieza» para no traspasarlas luego a `extras`.
func _poner_cuerpo(modelo: StaticBody3D, t: Transform3D, p: Vector3, id: String = "") -> void:
	if _solidos == null:
		_solidos = Node3D.new()
		_solidos.name = "Solidos"
		add_child(_solidos)
	var cuerpo: StaticBody3D = modelo.duplicate() as StaticBody3D
	cuerpo.transform = t
	cuerpo.add_to_group("bloquea")
	_ajustar_muro(cuerpo, id)
	_solidos.add_child(cuerpo)
	var cp: Vector2i = _celda_de(p)
	_bloqueadas[cp] = true
	_celdas_pieza[cp] = true

## 12/11: el cuerpo de un MURO. Macizo (empalizada, puerta): se le añade el casco convexo de TODOS sus cascos juntos, así no queda ningún hueco entre trozos por el que
## colarse y choca pegado a la pieza, no en la casilla entera. Arco: se marca `paso_libre` (su casilla no cuenta como bloqueada entera: se cruza entre los pilares).
func _ajustar_muro(cuerpo: StaticBody3D, id: String) -> void:
	if not MUROS_COLISION.has(id):
		return
	if not MUROS_MACIZOS.has(id):
		cuerpo.set_meta("paso_libre", true)
		return
	var pts := PackedVector3Array()
	for h in cuerpo.get_children():
		var cs: CollisionShape3D = h as CollisionShape3D
		if cs != null and cs.shape is ConvexPolygonShape3D:
			for v in (cs.shape as ConvexPolygonShape3D).points:
				pts.append(cs.transform * v)
	if pts.size() < 4:
		return
	var lleno := CollisionShape3D.new()
	lleno.name = "macizo"
	var sh := ConvexPolygonShape3D.new()
	sh.points = ColisionPieza.compactar(pts)
	lleno.shape = sh
	cuerpo.add_child(lleno)

## Un muro del .tscn: bloquea las casillas que cubre su cuerpo (la de su posición y las que caen dentro de la caja), enteras.
func _marcar_muro(cuerpo: StaticBody3D, t: Transform3D, p: Vector3) -> void:
	_celdas_muro[_celda_de(p)] = true
	for forma in cuerpo.find_children("*", "CollisionShape3D", true, false):
		var caja := (forma as CollisionShape3D).shape as BoxShape3D
		if caja == null:
			continue
		_marcar_muro_caja(t * (forma as CollisionShape3D).position, (t.basis * (caja.size * 0.5)).abs())

## Marca como muro las casillas cuyo centro cae dentro de la caja (centro, semiancho) del mundo.
func _marcar_muro_caja(centro: Vector3, mitad: Vector3) -> void:
	var c0: Vector2i = _celda_de(centro - mitad)
	var c1: Vector2i = _celda_de(centro + mitad)
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			var q := Vector2i(x, y)
			var cc: Vector3 = _centro_celda(q, ALTO)
			if absf(cc.x - centro.x) <= mitad.x + 0.01 and absf(cc.z - centro.z) <= mitad.z + 0.01:
				_celdas_muro[q] = true

## Lo que test_2.gd coloca fuera del plano: guardados, objetos del suelo y carteles de cada cámara.
func _colocar_extras() -> void:
	if _reglas != null:
		_reglas.colocar(self)
	if nivel == "pruebas":
		for e in NivelPruebas.piezas():     # una pieza de cada (se hornean como decorado; los rótulos van aparte, ver hornear)
			_poner(String(e[0]), e[1] as Vector2i, ALTO, bool(e[2]), false, 0.0)
	for g in _guardados:
		var c: Vector2i = g
		_poner("baldosa_guardado", c, ALTO, false, false, 0.0)
		_disco(VFX + "circulo_runico.png", _centro_celda(c, Y_SOBRE_PLANA), S * 0.8, Color(0.6, 0.85, 1.0))
	for o in _suelo_obj:
		var datos: Array = o
		var c2 := Vector2i(int(datos[1]), int(datos[2]))
		if String(datos[0]) == "pocion":
			_poner("pocion", c2, ALTO, false)
		else:
			_oro(_centro_celda(c2, ALTO))
	for k in _rotulos:
		var c3: Vector2i = _rotulos[k]
		# El tablero del cartel de Meshy mira a 41° del eje: girado así queda de cara a la cámara (+Z).
		_poner("cartel", c3, ALTO, true, false, 0.0 if GIRO_CARDINAL else GIRO_CARTEL)
		_runa_cartel(String(k), _centro_celda(c3, ALTO))
		_runa_suelo(String(k), _centro_celda(c3 + Vector2i(0, 1), Y_DECAL))
		_sin_hierba[c3 + Vector2i(0, 1)] = true
		var l3 := Label3D.new()
		l3.text = String(k).to_upper()
		l3.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l3.font_size = 64
		l3.outline_size = 12
		l3.modulate = _color_prueba[k]
		l3.position = _centro_celda(c3, ALTO + 1.9)
		l3.pixel_size = 0.006
		_props.add_child(l3)

## Símbolo del elemento pintado en el tablero del cartel (brilla un poco: sin sombreado).
func _runa_cartel(elem: String, base: Vector3) -> void:
	var t: Texture2D = _tex(RUNAS + "runa_%s.png" % elem)
	if t == null:
		return
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = t
	m.albedo_color = Color(1.15, 1.15, 1.15)
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = base + RUNA_EN_TABLERO
	_props.add_child(mi)

## Baldosa rúnica del elemento delante de cada cartel: luz en el suelo que late despacio.
func _runa_suelo(elem: String, p: Vector3) -> void:
	var t: Texture2D = _tex(RUNAS + "runa_suelo_%s.png" % elem)
	if t == null:
		return
	var q := QuadMesh.new()
	q.size = Vector2(S * 0.95, S * 0.95)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = t
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_efectos.add_child(mi)
	var tw := mi.create_tween().set_loops()
	tw.tween_property(m, "albedo_color", Color(1.0, 1.0, 1.0, 0.6), 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(m, "albedo_color", Color(1.3, 1.3, 1.3, 1.0), 1.4).set_trans(Tween.TRANS_SINE)

## Montoncito de monedas (no hay modelo de oro todavía).
func _oro(p: Vector3) -> Node3D:
	var moneda := CylinderMesh.new()
	moneda.top_radius = 0.09
	moneda.bottom_radius = 0.09
	moneda.height = 0.03
	moneda.radial_segments = 12
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.82, 0.35)
	m.roughness = 0.4
	moneda.material = m
	var monton := Node3D.new()
	monton.position = p
	_props.add_child(monton)
	for i in range(6):
		var mi := MeshInstance3D.new()
		mi.mesh = moneda
		mi.position = Vector3(float(i % 3 - 1) * 0.07, 0.015 + floorf(float(i) / 3.0) * 0.032, float((i * 7) % 3 - 1) * 0.05)
		monton.add_child(mi)
	return monton


## --- Personajes ---

func _personaje(opciones: Array, p: Vector3) -> Pj3D:
	for o in opciones:
		var id: String = String(o)
		if ResourceLoader.exists(RAIZ + Pj3D.glb_de(id) + ".glb"):
			var pj := Pj3D.new()
			pj.position = p
			add_child(pj)
			pj.cargar(id)
			pj.set_alto(float(ALTO_PJ.get(id, 1.0)))
			return pj
	_avisos.append("sin personaje " + String(opciones[0]))
	return null

func _npc(opciones: Array, p: Vector3) -> Pj3D:
	var n: Pj3D = _personaje(opciones, p)
	if n != null:
		n.rotation.y = 0.0
		_npcs_contorno.append(n)
	return n

## 11/10 (Pablo: «ponlo de mascota del guardabosques patrullando»): el gato (Meshy «gatipedro», clips idle y walk) da vueltas
## alrededor de su dueño. Sin navegación: 8 puntos en corro a RADIO_GATO del guardabosques; se quitan los que caen en una casilla que
## no se pisa (agua, árbol, pared…) y, si el corro queda cortado, patrulla de ida y vuelta por el tramo seguido más largo (así nunca
## cruza lo que no se pisa ni atraviesa al guardabosques). En cada punto impar se para un rato. Si falta el GLB, no sale y punto.
const PJ_GATO: Array = ["lince"]   # 14/10: el lince cornudo sustituye al gato (gato_guardabosques.glb y sus ajustes quedan sin uso)

const RADIO_GATO: float = 1.4          ## distancia (u) del corro al guardabosques

const VEL_GATO: float = 0.23         ## 14/10: ESTIMADO para el lince (clip walk a 0,5; pie apoyado ~0,46 u/s a velocidad normal): ajustar mirando que no patine. Lo de abajo es del gato anterior: 11/10: +50 % (antes 0,05) junto con VEL_CLIP_PJ 0,27 -> 0,405. u/s andando. 11/10: medido en LabGato3D con lo que Pablo dejó «lockeado» (PASO_CORTO 0,23 / 0,53 / 0,50, vaivenes, animación a 0,27): las patas apoyadas retroceden a ~0,04-0,06 u/s a escala del juego; más rápido, patina. Para un paseo más ágil: sube a la vez VEL_CLIP_PJ (pj_3d.gd) y esto en la misma proporción

const PAUSA_GATO: Vector2 = Vector2(0.8, 2.5)   ## s parado en un punto (al azar entre los dos)

func _mascota_guardabosques(dueno: Pj3D) -> void:
	if dueno == null or not is_instance_valid(dueno):
		return
	var centro: Vector3 = dueno.position
	var c0: Vector2i = Lanzador3D.celda_de(centro)
	var libres: Array = []            # por cada una de las 8 direcciones: el punto, o null si no se pisa
	for k in range(8):
		var ang: float = TAU * float(k) / 8.0
		var p: Vector3 = centro + Vector3(cos(ang), 0.0, sin(ang)) * RADIO_GATO
		var c: Vector2i = Lanzador3D.celda_de(p)
		var vale: bool = c == c0 or (_en_mapa(c) and not _es_agua(_letra(c)) and not _bloqueadas.has(c) and not Lanzador3D.bloqueada(c))
		libres.append(p if vale else null)
	# Tramo seguido más largo del corro (dando la vuelta).
	var mejor: Array = []
	if not libres.has(null):
		mejor = libres.duplicate()
		mejor.append(libres[0])          # corro completo: vuelve al primero
	else:
		for ini in range(8):
			if libres[ini] == null or libres[(ini + 7) % 8] != null:
				continue                 # solo empiezan tramos justo después de un hueco
			var tramo: Array = []
			var k2: int = ini
			while libres[k2 % 8] != null and tramo.size() < 8:
				tramo.append(libres[k2 % 8])
				k2 += 1
			if tramo.size() > mejor.size():
				mejor = tramo
		if mejor.size() >= 2:
			var vuelta: Array = mejor.duplicate()
			vuelta.reverse()
			mejor.append_array(vuelta.slice(1))      # ida y vuelta
	if mejor.size() < 2:
		_avisos.append("gato del guardabosques: no hay sitio libre a su alrededor")
		return
	var gato: Pj3D = _personaje(PJ_GATO, mejor[0])
	if gato == null:
		return
	var tw: Tween = gato.create_tween().set_loops()
	for i in range(mejor.size() - 1):
		var a: Vector3 = mejor[i]
		var b: Vector3 = mejor[i + 1]
		tw.tween_callback(_gato_anda.bind(gato, b - a))
		tw.tween_property(gato, "position", b, maxf(a.distance_to(b) / VEL_GATO, 0.1))
		if i % 2 == 1:
			tw.tween_callback(gato.jugar.bind("idle"))
			tw.tween_callback(_gato_maulla.bind(gato))
			tw.tween_interval(randf_range(PAUSA_GATO.x, PAUSA_GATO.y))

## 14/10: el lince maúlla a veces al pararse (una de cada tres pausas, aprox.). Suena en su sitio: solo se oye si estás cerca.
func _gato_maulla(gato: Pj3D) -> void:
	if is_instance_valid(gato) and randf() < 0.35:
		Sfx3D.play(gato, "gato_maullido")

func _gato_anda(gato: Pj3D, d: Vector3) -> void:
	if d.length() > 0.001:
		gato.rotation.y = atan2(d.x, d.z)      # el modelo mira a +Z, como los demás personajes
	gato.jugar("walk")

## El puesto de venta en `c` (ocupa c y c+x) con su tendero dentro, de cara a la cámara. Lo usan las letras n/Q y el
## Test de jugabilidad (PUESTO_CELDA).
func poner_puesto(c: Vector2i, tendero: Array) -> Pj3D:
	var antes: bool = _en_marcador
	_en_marcador = true            # el puesto sale de su marcador (n / Q), no del decorado del nivel
	_poner("puesto", c, ALTO, true, false, 0.0)
	_bloqueadas[c + Vector2i(1, 0)] = true
	_en_marcador = antes
	return _npc(tendero, _centro_celda(c, ALTO) + Vector3(0.0, 0.0, -S * 0.35))


## --- Efectos ---

## Hoguera o brasero decorativo en mapas sin objetos reactivos.
func _fuego(p: Vector3, escala: float = 1.0) -> void:
	VfxReaccion3D.llama_vertical(_fx, p, 0.24 * escala, 1.15 * escala)
	LuzTitila3D.aplicar(_luz(p + Vector3(0, 0.8 * escala, 0), Color(1.0, 0.6, 0.3), 1.1, 3.0))

func _esporas(p: Vector3) -> void:
	_fx.esporas(p)

func _destellos(p: Vector3, color: Color) -> void:
	_fx.destellos(p, color)
	_luz(p, color, 1.0, 4.0)

func _luz(p: Vector3, color: Color, energia: float, rango: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = color
	l.light_energy = energia
	l.omni_range = rango
	l.shadow_enabled = false
	_efectos.add_child(l)
	return l

## Un círculo rúnico plano (pieza 3D de Formas3D) tumbado en el suelo, que gira despacio. `_ruta` ya no se usa (era el sprite).
func _disco(_ruta: String, p: Vector3, tam: float, color: Color) -> void:
	var mi: MeshInstance3D = Formas3D.instancia("runa", color)
	mi.scale = Vector3(tam, 1.0, tam)
	var pivote := Node3D.new()
	pivote.add_child(mi)
	_efectos.add_child(pivote)
	pivote.position = p
	_girar.append(pivote)

## Un sprite de pie que mira a la cámara (telaraña).
func _cartel_plano(ruta: String, p: Vector3, tam: float, aditivo: bool, color: Color) -> void:
	var s3 := Sprite3D.new()
	s3.texture = _tex(ruta)
	s3.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s3.pixel_size = tam / float(maxi(s3.texture.get_width(), 1)) if s3.texture != null else 0.01
	s3.modulate = color
	s3.shaded = false
	s3.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	if aditivo:
		s3.modulate = color
	s3.position = p
	_props.add_child(s3)


## --- Estado del suelo -------------------------------------------------------------------------------------
## Las reglas son las de docs/ESTADOS_SUELO.md (sacadas del 2D); si difieren de IMPLEMENTAR_TECNICAS.md Paso 1,
## manda aquel. B2: el estado (R quemado · G mojado · B helado) es `Terreno3D.estados`, el oficial; aquí solo se escribe el AVANCE visual del quemado
## (`_poner_quemado`) y lo PISADO (solo aspecto, `_img_pisado`).

## Las casillas que nombran las líneas `; pieza …` del .txt del nivel (x y, y las listas `celdas=a,b+c,d` / `a,b..c,d`, `en=`, `de=`, `canal=`).
func _celdas_puzle_del_mapa() -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	var ruta: String = HorneadorNivel.ruta_mapa(nivel)
	if ruta == "" or not FileAccess.file_exists(ruta):
		return res
	var f: FileAccess = FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		return res
	var rx_par := RegEx.new()
	rx_par.compile("(\\d+),(\\d+)\\.\\.(\\d+),(\\d+)|(\\d+),(\\d+)")
	while not f.eof_reached():
		var linea: String = f.get_line()
		if not linea.begins_with("; pieza "):
			continue
		var tokens: PackedStringArray = linea.split(" ", false)
		if tokens.size() >= 6 and tokens[4].is_valid_int() and tokens[5].is_valid_int():
			res.append(Vector2i(int(tokens[4]), int(tokens[5])))
		for tk in tokens:
			if not tk.contains("="):
				continue
			for m in rx_par.search_all(tk):
				if m.get_string(1) != "":
					for yy in range(int(m.get_string(2)), int(m.get_string(4)) + 1):
						for xx in range(int(m.get_string(1)), int(m.get_string(3)) + 1):
							res.append(Vector2i(xx, yy))
				else:
					res.append(Vector2i(int(m.get_string(5)), int(m.get_string(6))))
	f.close()
	return res

func _actualizar_hud() -> void:
	# Los avisos (`_avisos`) ya no se pintan en pantalla: cada uno sale UNA vez por la consola.
	for a in _avisos:
		if not _avisos_emitidos.has(a):
			_avisos_emitidos[a] = true
			print("[aviso maqueta] " + a)      # print y no push_warning: las pruebas cuentan los warnings como errores de ejecución
	# El texto de depuración (FPS, sombras, hierba, atajos…) ya no sale en los niveles. Solo queda, mínimo, en los laboratorios de hechizos
	# (LabRecetas3D / LabHechizos3D), donde hace falta para mover al jugador (18/10, Pablo: «solo lo imprescindible para pruebas»).
	if _reglas != null and _reglas.get_script() != null and String((_reglas.get_script() as Script).get_global_name()) in ["LabRecetas3D", "LabHechizos3D"]:
		if not _hud_lab_visible:
			_hud_lab_visible = true
			_hud.visible = true
		_hud.text = "%d FPS · WASD mover · Shift correr · +/- zoom" % int(Engine.get_frames_per_second())


## --- 9.7 · API del Bosque (la usa el Juego: Bosque3D, 9.8–9.11) ---

## Las tres runas de la puerta final, encima del arco de `c` y repartidas a lo ancho de su abertura (`giro` = el del arco).
## Son sprites que miran a la cámara (los iconos de vfx/runas): apagadas = piedra oscura; encender_runa las prende.
func _poner_runas_puerta(c: Vector2i, giro: float) -> void:
	var eje: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(giro))     # a lo ancho del arco
	var elems: Array = ["fuego", "agua", "rayo"]
	for i in range(elems.size()):
		var el: String = elems[i]
		var t: Texture2D = _tex(RUNAS + "runa_%s.png" % el)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = t
		m.albedo_color = Color(0.22, 0.21, 0.24, 0.9)      # apagada: grabada en piedra
		var q := QuadMesh.new()
		q.size = Vector2(0.62, 0.62)
		q.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = _centro_celda(c, ALTO + ALTO_RUNAS) + eje * (float(i) - 1.0) * 0.72
		_efectos.add_child(mi)
		_runas_puerta[el] = [m, mi.position]

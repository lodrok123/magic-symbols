@abstract
# HechizoVivo · haz: su recorrido (lava, matas, perforación), el corte en enemigos, los puntos de choque y su materialización.
extends "res://magia/hechizo_vivo/hechizo_vivo_materia.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _rumbo_buscado(desde: Vector3, dir: Vector3, vistas: Dictionary = {}, alcance_cas: float = BUSCA_ALCANCE_CAS) -> Vector3
@abstract func camino(origen: Vector2, d: Vector2, viaja: float, rebotes: int, atraviesa: bool = false) -> Array

func _materializar_haz(origen: Vector3, dir: Vector3) -> int:
	var paso_sostenido: bool = not _haz_estado.is_empty()
	var tocados: Dictionary = (_haz_estado["tocados"] as Dictionary) if paso_sostenido else {}
	var marcadas: Dictionary = (_haz_estado["celdas"] as Dictionary) if paso_sostenido else {}
	var rumbos: Dictionary = _haz_estado.get("rumbos", {})
	var n_copias: int = maxi(h.copias, 1) if HAZ_HEREDA_GLIFOS and h.profundidad == 0 else 1
	var saltos: int = maxi(h.rebotes, 0) if HAZ_HEREDA_GLIFOS else 0
	var antes: Dictionary = tocados.duplicate() if paso_sostenido and h.es_haz_corto() else {}      # 27/12 (`HAZ_CORTO`): quién había cobrado ya el golpe al empezar este paso
	var tapados: Dictionary = {}                            # 27/12 (`HAZ_CORTA_EN_ESCUDO`)
	var alcanzados: Dictionary = {}
	var recorridas: Array = []
	var lineas: Array = []
	var largo: float = 0.0
	var hundidas: Array = []                                # 28/12: el pozo que cruza el haz (todos sus tramos y copias) recibe el agua UNA vez
	var ahora: Dictionary = {}                              # 30/12 (`HAZ_GIRA`): a quién toca ESTE trazo y con qué dirección (id → rumbo)
	for i in range(n_copias):
		var salida: Dictionary = salida_de_copia(h, i, n_copias, Vector3(dir.x, 0.0, dir.z))
		var o: Vector3 = origen + (salida["desvio"] as Vector3)
		if n_copias > 1 and Lanzador3D.celda_solida(Terreno3D.celda_de(o), 0):
			o = origen                                      # la copia del borde no nace dentro de una pared
		var d: Vector3 = salida["dir"]
		# Como las flechas de un abanico, cada copia golpea por su cuenta; los tramos de una misma copia, una sola vez a cada uno.
		_haz_cadena = {"tocados": tocados if paso_sostenido or n_copias == 1 else {}, "celdas": marcadas, "rumbos": rumbos, "lanzador": Terreno3D.celda_de(origen), "vistas": {}, "tramo": 0,
			"principal": i == 0, "linea": PackedVector3Array(), "largo": 0.0, "antes": antes, "tapados": tapados, "alcanzados": alcanzados, "varios": saltos > 0 or n_copias > 1,
			"hundidas": hundidas, "ahora": ahora, "copia": i}
		for salto in range(saltos + 1):
			_haz_cadena["tramo"] = salto
			_haz_cadena["quedan"] = saltos - salto
			if HAZ_HEREDA_GLIFOS and h.busca > 0.0:
				var rumbo: Vector3 = _rumbo_buscado(o + Vector3(0.0, CENTRO_ENEMIGO_U - (o.y - (Terreno3D.y_pies(Terreno3D.celda_de(o)) if Terreno3D.en_mapa(Terreno3D.celda_de(o)) else o.y)), 0.0), d, _haz_cadena["vistas"], h.alcance_haz)
				if rumbo != Vector3.ZERO and Vector2(rumbo.x, rumbo.z).length() > 0.001:
					d = Vector3(rumbo.x, 0.0, rumbo.z).normalized()
			_tramo_haz(o, d)
			for c in _celdas_volumen:
				_haz_cadena["vistas"][c] = true
				if not recorridas.has(c):
					recorridas.append(c)
			if _haz_choque.is_empty() or salto >= saltos:
				break
			d = d.bounce((_haz_choque["n"] as Vector3).normalized())
			d = Vector3(d.x, 0.0, d.z).normalized()
			var q: Vector2 = _haz_choque["p"]
			o = Vector3(q.x, origen.y, q.y) + d * 0.05
			rebotes_vistos.append([o, "haz"])
			if seco:
				prevision["rebotes"] = int(prevision.get("rebotes", 0)) + 1
			elif not paso_sostenido:
				disparar_evento("al_rebotar", o, d)
		for id in (_haz_cadena["tocados"] as Dictionary):
			tocados[id] = true
		lineas.append(_haz_cadena["linea"])
		if i == 0:
			largo = float(_haz_cadena["largo"])
	_celdas_volumen = recorridas
	if not hundidas.is_empty():
		echar_en_pozo(hundidas, _agua_por_tinta())       # 23/12: el haz suelto también deja agua en el pozo que cruza (sostenido, sigue echando `HAZ_AGUA_U3_S`: `Lanzador3D._llenar_con_haz`)
	if seco:
		prevision["haz"] = lineas[0]
		prevision["hazes"] = lineas
	for id in alcanzados:
		tapados.erase(id)
	haz_resultado = {"tocados": tocados, "celdas": marcadas, "rumbos": rumbos, "largo_cas": largo, "tapados": tapados}
	if Hechizo.HAZ_GIRA:                                    # 30/12: girando, «lo tocado desde el principio» ya no vale: lo de ahora va aparte y los rumbos se renuevan
		var celdas_ahora: Dictionary = {}
		for c in recorridas:
			celdas_ahora[c] = true
		rumbos.merge(ahora, true)
		haz_resultado["celdas_ahora"] = celdas_ahora
		haz_resultado["enemigos_ahora"] = ahora
	return maxi(recorridas.size(), 1)

## Un tramo recto del haz, de `origen` hacia `dir`: golpea, marca y se dibuja. Deja en `_haz_choque` dónde chocó, para el siguiente.
func _tramo_haz(origen: Vector3, dir: Vector3) -> int:
	var primero: bool = int(_haz_cadena["tramo"]) == 0
	_haz_choque = {}
	var d2 := Vector2(dir.x, dir.z)
	if d2.length() < 0.001:
		d2 = Vector2.RIGHT
	d2 = d2.normalized()
	var o2 := Vector2(origen.x, origen.z)
	var cas: float = Terreno3D.casilla
	var paso_sostenido: bool = not _haz_estado.is_empty()        # 10/12: un paso del haz sostenido (ver `crear`)
	var barrido: bool = bool(_haz_estado.get("barrido", false))  # 30/12: trazo entre dos pasos de un chorro que gira (`Lanzador3D._emitir_barrido_haz`)
	# 30/10 (playtest de Pablo: ᚦ «tiene que tener efecto en el punto de impacto»): sin flecha, `perfora` deja ATRAVESAR hasta `perfora` casillas sólidas o barreras: el haz sigue detrás de ellas
	# con el alcance que le queda en vez de pararse en la primera. Cada tramo libre es un segmento; las casillas atravesadas no entran en el recorrido (siguen sin quemarse).
	var segmentos: Array = []
	var golpes_total: Array = []
	var topes: Array = []                          # 9/11 (solo VFX): dónde se paró el haz contra algo (muro, bloque, barrera) en cada tramo; el final del alcance contra el suelo no cuenta
	var inicio_s: Vector2 = o2
	var restante_cas: float = h.alcance_haz
	if not seco and Engine.has_meta("can_lab") and Engine.get_meta("can_lab").level >= 2:
		restante_cas = Engine.get_meta("can_lab").shield_limit(origen, dir, restante_cas * cas) / cas
	var atravesadas: int = 0
	var fin2: Vector2 = o2
	var cruza_lava: bool = lanz != null and lanz.is_inside_tree() and (Materia.enfria(Materia.de(h)) or Materia.moja(Materia.de(h)))
	var lavas_cruzadas: int = 0
	var matas_cruzadas: int = 0
	var celdas_matas: Array = []                   # 10/12: las casillas de seto que el haz de fuego cruza (para que reciban el golpe)
	var cruza_matas: bool = HAZ_FUEGO_ATRAVIESA_MATAS and HAZ_MATAS_ELEMENTOS.has(elemento) and lanz != null and lanz.is_inside_tree()
	while true:
		var pedido_m: float = restante_cas * cas
		var tramo: Array = camino(inicio_s, d2, restante_cas, 0, true)
		fin2 = (tramo.back()["p"] as Vector2) if not tramo.is_empty() else inicio_s
		if inicio_s.distance_to(fin2) < pedido_m - cas * HAZ_TOPE_MARGEN_U:
			topes.append(fin2)
		segmentos.append([inicio_s, fin2])
		golpes_total.append_array(golpes_camino)
		restante_cas -= inicio_s.distance_to(fin2) / cas
		# 8/12/2026 (lámina «El camino de basalto»): el haz de AGUA (o hielo) no se para ante la lava: la enfría a su paso y sigue por encima (ver `_haz_cruza_lava`). No gasta `perfora`.
		if cruza_lava and restante_cas >= 0.05 and lavas_cruzadas < HAZ_LAVA_PASOS_MAX:
			var sal_lava: Variant = _haz_cruza_lava(fin2, d2, restante_cas * cas)
			if sal_lava != null:
				lavas_cruzadas += 1
				segmentos.append([fin2, sal_lava as Vector2])
				restante_cas -= fin2.distance_to(sal_lava as Vector2) / cas
				inicio_s = sal_lava as Vector2
				fin2 = inicio_s
				_normal_tope = Vector3.ZERO
				continue
		if cruza_matas and restante_cas >= 0.05 and matas_cruzadas < HAZ_MATAS_PASOS_MAX:
			var por_matas: Dictionary = _haz_cruza_matas(fin2, d2, restante_cas * cas)
			if not por_matas.is_empty():
				matas_cruzadas += 1
				celdas_matas.append_array(por_matas["celdas"] as Array)
				segmentos.append([fin2, por_matas["salida"] as Vector2])
				restante_cas -= fin2.distance_to(por_matas["salida"] as Vector2) / cas
				inicio_s = por_matas["salida"]
				fin2 = inicio_s
				_normal_tope = Vector3.ZERO
				if restante_cas < 0.05:
					break                                   # sin alcance para otro tramo (`camino` no traza menos de ~0,05 casillas)
				continue
		if atravesadas >= h.perfora or restante_cas < 0.05:
			break
		var salto: Dictionary = _haz_salto_obstaculo(fin2, d2, restante_cas * cas)
		if salto.is_empty() or atravesadas + int(salto["n"]) > h.perfora:
			break                                       # no hay obstáculo delante (acabó el alcance) o es más grueso de lo que perfora: se para como siempre
		atravesadas += int(salto["n"])
		restante_cas -= fin2.distance_to(salto["salida"] as Vector2) / cas
		inicio_s = salto["salida"]
		fin2 = inicio_s
		_normal_tope = Vector3.ZERO
	var normal_fin: Vector3 = _normal_tope
	if cruza_lava:
		# La lava ya se ha enfriado casilla a casilla al cruzarla: su Area (dentro de la casilla bloqueada) NO recibe además el golpe del recorrido, que enfriaría de más (la lava más cercana a la 1ª casilla).
		golpes_total = golpes_total.filter(func(gp: Dictionary) -> bool: return not (is_instance_valid(gp["obj"]) and gp["obj"] is Lava3D))
	# Las casillas del recorrido: la recta de la mano al final muestreada a un cuarto de casilla (una diagonal no se salta ninguna), sin la del lanzador ni las sólidas.
	var c0: Vector2i = Terreno3D.celda_de(origen)
	var c_lanz: Vector2i = _haz_cadena["lanzador"]           # la casilla de quien lo lanza no se marca, tampoco si el haz vuelve por ella
	var celdas: Array = _haz_celdas(segmentos, c_lanz)
	for cm in celdas_matas:
		if not celdas.has(cm):
			celdas.append(cm)                           # 10/12: el seto cruzado recibe el golpe de fuego por el camino de siempre (`_contacto`)
	# 21/11: los haces que no atraviesan enemigos se cortan en el primero (ver HAZ_CORTA_EN_ENEMIGO): se recorta el trazo, las casillas, los golpes y los topes a su cara, y el resto de enemigos se da por tocado.
	var ya_tocados: Dictionary = _haz_cadena["tocados"]       # 10/12: en un paso sostenido, lo ya golpeado no se vuelve a golpear
	var marcados_corte: Array = []                 # 10/12: los que el corte da por «tocados» sin haberlos golpeado: no cuentan como golpeados para el paso siguiente
	# 27/12 (`HAZ_CORTO`): solo en un paso sostenido se apunta quién sigue dentro. La foto es de ANTES de este paso: el que entra ahora cobra el golpe entero y los pulsos desde el siguiente.
	var apuntar_dentro: bool = paso_sostenido and not seco and h.es_haz_corto() and lanz != null and lanz.is_inside_tree()
	var golpeados_antes: Dictionary = _haz_cadena["antes"]      # la de antes de TODA la cadena: lo que estrena un tramo no cobra ya el pulso en el siguiente
	var unico: Node3D = null                       # el único enemigo que alcanza un haz que se corta
	var cortes: Array = []
	var objetivo_corte: Node3D
	var suelo: float = Terreno3D.y_pies(c0) if Terreno3D.en_mapa(c0) else origen.y
	var d3 := Vector3(d2.x, 0.0, d2.y)
	var en_bosque: bool = is_instance_valid(Terreno3D.mundo_s) and Terreno3D.mundo_s.get("estilo") == "bosque"
	# Las casillas y el barrido dan candidatos. Resolver una sola vez por
	# paso antes del corte, del daño por casilla y de los efectos.
	var impactos := {}
	var omitidos := {}
	if en_bosque and lanz != null and lanz.is_inside_tree():
		var inicio := Vector3(o2.x, suelo + (h.altura_salida + h.elevacion) * cas, o2.y)
		var radio := Hechizo.HAZ_ANCHO * cas * 0.5 * HazGas.escala_de(h)
		var longitud := o2.distance_to(fin2)
		if elemento == "tierra":
			# Las púas nacen del suelo y ocupan su altura, no la de la mano.
			radio = TierraToy.REF_HAZ.y * 0.5
			inicio.y = suelo + radio
		var zona_haz := {}
		for cel in celdas:
			zona_haz[cel] = true
		var candidatos := nodos_en(lanz, "combate3d", zona_haz)
		for gp in golpes_total:
			if is_instance_valid(gp.obj) and gp.obj is Combate3D and not candidatos.has(gp.obj):
				candidatos.append(gp.obj)
		for ob in candidatos:
			if not ob is Combate3D or not is_instance_valid(ob.pj) or ob.pj.id == "":
				continue
			var id: int = ob.get_instance_id()
			var choque := _interseccion_haz(ob, inicio, d3, longitud, radio)
			if choque.is_empty():
				omitidos[id] = true
			else:
				impactos[id] = choque
		if not omitidos.is_empty():
			golpes_total = golpes_total.filter(func(gp: Dictionary) -> bool: return is_instance_valid(gp.obj) and not omitidos.has(gp.obj.get_instance_id()))
	if HAZ_CORTA_EN_ENEMIGO and not HAZ_ATRAVIESA_ENEMIGOS.has(elemento) and lanz != null and lanz.is_inside_tree():
		var pe: Dictionary = _haz_primer_enemigo(celdas, golpes_total, o2, d2, impactos, omitidos)
		if not pe.is_empty():
			unico = pe["obj"]
			var corte_m: float = maxf(float(pe["d"]), HAZ_CORTE_MIN_U)
			if corte_m < o2.distance_to(fin2):
				segmentos = _haz_recortar(segmentos, o2, d2, corte_m)
				fin2 = o2 + d2 * corte_m
				topes = topes.filter(func(t: Vector2) -> bool: return (t - o2).dot(d2) < corte_m)
				golpes_total = golpes_total.filter(func(gp: Dictionary) -> bool:
					var ob: Node = gp["obj"] as Node
					if ob == null or not is_instance_valid(ob):
						return false
					if ob.is_in_group("combate3d"):
						return ob == pe["obj"]
					return ((gp["punto"] as Vector3) - Vector3(o2.x, (gp["punto"] as Vector3).y, o2.y)).dot(Vector3(d2.x, 0.0, d2.y)) <= corte_m + HAZ_CORTE_COLA_U)
				celdas = _haz_celdas(segmentos, c_lanz)
				for cm in celdas_matas:
					if not celdas.has(cm):
						celdas.append(cm)
				var ce: Vector2i = Terreno3D.celda_de((pe["obj"] as Node3D).global_position)
				if ce != c_lanz and not celdas.has(ce) and Lanzador3D.en_mapa(ce) and not Lanzador3D.celda_solida(ce, 0):
					celdas.append(ce)                       # el suelo bajo el enemigo golpeado también recibe el estado
				for n in lanz.get_tree().get_nodes_in_group("combate3d"):       # 28/11: `lanz`, no `self`: en la previsión (seco) este HechizoVivo no está en el árbol y `get_tree()` era null (error y sin cinta al apuntar un haz con un enemigo delante)
					if n != pe["obj"] and not ya_tocados.has(n.get_instance_id()):
						ya_tocados[n.get_instance_id()] = true
						marcados_corte.append(n.get_instance_id())
				objetivo_corte = pe.obj
				cortes.append(Vector2(fin2.x, fin2.y))
	# 27/12 (`HAZ_CORTA_EN_ESCUDO`): lo que queda detrás del escudo va a `omitidos` (ni golpe, ni pulsos, ni calor), sin marcarlo como tocado: si el escudo cae, lo puede recibir.
	var escudado: Node3D = null
	var tapados: Dictionary = {}                   # id → true: los enemigos que este trazo tiene detrás de un escudo
	var corte_escudo_m: float = INF
	if HAZ_CORTA_EN_ESCUDO and HAZ_ATRAVIESA_ENEMIGOS.has(elemento) and lanz != null and lanz.is_inside_tree():
		var con_escudo: Dictionary = _haz_primer_enemigo(celdas, golpes_total, o2, d2, impactos, omitidos, d3)
		if not con_escudo.is_empty():
			escudado = con_escudo["obj"]
			var fondo: float = (Vector2(escudado.global_position.x, escudado.global_position.z) - o2).dot(d2)
			for n in lanz.get_tree().get_nodes_in_group("combate3d"):
				if n != escudado and (Vector2((n as Node3D).global_position.x, (n as Node3D).global_position.z) - o2).dot(d2) > fondo + 0.01:
					omitidos[n.get_instance_id()] = true
					tapados[n.get_instance_id()] = true
			var corte_m: float = maxf(float(con_escudo["d"]), HAZ_CORTE_MIN_U)
			var acorta: bool = corte_m < o2.distance_to(fin2)     # false: el trazo ya acababa antes de la cara del escudo
			golpes_total = golpes_total.filter(func(gp: Dictionary) -> bool:
				if not is_instance_valid(gp["obj"]):
					return false
				var ob: Node = gp["obj"] as Node
				if ob is Escudo3D.ChoqueEscudo:
					ob = (ob as Escudo3D.ChoqueEscudo).escudo.combate
				if ob.is_in_group("combate3d"):
					return not tapados.has(ob.get_instance_id())
				return not acorta or (Vector2((gp["punto"] as Vector3).x, (gp["punto"] as Vector3).z) - o2).dot(d2) <= corte_m + HAZ_CORTE_COLA_U)
			if acorta:
				corte_escudo_m = corte_m
				segmentos = _haz_recortar(segmentos, o2, d2, corte_m)
				fin2 = o2 + d2 * corte_m
				topes = topes.filter(func(t: Vector2) -> bool: return (t - o2).dot(d2) < corte_m)
				celdas_matas = celdas_matas.filter(func(c: Vector2i) -> bool:
					var centro: Vector3 = Lanzador3D.centro_de(c, 0.0)
					return (Vector2(centro.x, centro.z) - o2).dot(d2) <= corte_m)
				celdas = _haz_celdas(segmentos, c_lanz)
				for cm in celdas_matas:
					if not celdas.has(cm):
						celdas.append(cm)
				var bajo: Vector2i = Terreno3D.celda_de(escudado.global_position)
				if bajo != c_lanz and not celdas.has(bajo) and Lanzador3D.en_mapa(bajo) and not Lanzador3D.celda_solida(bajo, 0):
					celdas.append(bajo)                     # como en el corte de siempre: el que para el haz recibe el golpe en su casilla
				cortes.append(fin2)
	if not seco and elemento == "fuego" and Engine.has_meta("can_lab") and Engine.get_meta("can_lab").level >= 1:
		Engine.get_meta("can_lab").trace(origen, Vector3(fin2.x, origen.y, fin2.y), true)
	golpes_camino = golpes_total
	var largo: float = o2.distance_to(fin2)
	if normal_fin != Vector3.ZERO and cortes.is_empty() and unico == null:      # 28/12: el que se para en un enemigo no rebota, aunque el enemigo esté pegado a la pared
		_haz_choque = {"p": fin2, "n": normal_fin}
	var sigue: bool = not _haz_choque.is_empty() and int(_haz_cadena["quedan"]) > 0
	_celdas_volumen = celdas
	if apuntar_dentro:
		_apuntar_enemigos_en_haz(celdas, golpes_total, omitidos, unico, golpeados_antes)
	if not seco and lanz != null and lanz.is_inside_tree():
		# 27/12: un enemigo tapado en un tramo puede alcanzarlo otro (el que vuelve de un rebote, otra copia): solo queda tapado el que no alcanza ninguno (`_materializar_haz`).
		(_haz_cadena["tapados"] as Dictionary).merge(tapados)
		if bool(_haz_cadena["varios"]):
			for ob in _enemigos_del_trazo(celdas, golpes_total, unico):
				if not omitidos.has(ob.get_instance_id()):
					_haz_cadena["alcanzados"][ob.get_instance_id()] = true
	if Hechizo.HAZ_GIRA and paso_sostenido and not seco and lanz != null and lanz.is_inside_tree():
		for ob in _enemigos_del_trazo(celdas, golpes_total, unico):
			if not omitidos.has(ob.get_instance_id()) and not fuera_de_juego(ob) and not (_haz_cadena["ahora"] as Dictionary).has(ob.get_instance_id()):
				_haz_cadena["ahora"][ob.get_instance_id()] = d3          # cada tramo conserva su rumbo (uno rebotado, el suyo)
	var mano := Vector3(o2.x, suelo + (h.altura_salida + h.elevacion) * cas, o2.y) + d3 * (minf(HAZ_BOCA_U, maxf(0.0, largo - HAZ_CORTE_MIN_U)) if primero else 0.0)                # de donde sale: la altura de la mano de una flecha, un poco por delante
	# 13/12/2026 (solo el dibujo): si el haz se paró contra la casilla de un objeto de forma conocida, se VE llegar hasta su modelo (el recorrido, las casillas y los golpes no cambian).
	var bosque: Dictionary = {}
	var fin_vis: Vector2 = fin2
	# El ajuste de la última casilla de suelo puede acortar un trazo que
	# agotó su alcance sin tocar nada. No lanzar un impacto sobre el río.
	if en_bosque and _trazo_completo and _celda_tope == SIN_TRAMO and cortes.is_empty() and not topes.is_empty() and (topes.back() as Vector2).is_equal_approx(fin2):
		topes.pop_back()
		fin_vis = o2 + d2 * h.alcance_haz * cas
	# El fuego atraviesa el seto. Sus entradas intermedias no son paredes
	# para el gas cuando hay una pieza sólida inmediatamente detrás.
	if en_bosque and AFINAR_IMPACTO and CHOQUE_POR_FORMA and cortes.is_empty() and not celdas_matas.is_empty() and h.perfora == 0 and _celda_tope != SIN_TRAMO and not celdas_matas.has(_celda_tope):
		topes = [fin2]
	if AFINAR_IMPACTO and cortes.is_empty() and not topes.is_empty() and (topes.back() as Vector2).distance_to(fin2) < 0.01:
		if CHOQUE_POR_FORMA and _celda_tope != SIN_TRAMO and not celda_cierra_paso(_celda_tope):
			bosque = FormasHechizo.contacto_bosque(_celda_tope, Vector3(fin2.x, mano.y, fin2.y), d3, h.alcance_haz * cas - largo)
		if bosque.is_empty() and CHOQUE_POR_FORMA and _celda_tope != SIN_TRAMO:
			var borde := Vector3(fin2.x, mano.y, fin2.y)
			bosque = FormasHechizo.contacto_objeto(_celda_tope, mano, d3, borde, h.alcance_haz * cas - (mano - Vector3(o2.x, mano.y, o2.y)).length(), golpes_total)
		if bosque.is_empty():
			fin_vis = _haz_fin_visual(fin2, d2)
		else:
			# La chispa toca la malla, el eje no gira ni cambia los golpes.
			fin_vis = o2 + d2 * (Vector2(bosque.punto.x, bosque.punto.z) - o2).dot(d2)
		if not bosque.is_empty() and bosque.normal == Vector3.ZERO:
			topes.pop_back()
		else:
			topes[topes.size() - 1] = fin_vis
	var punta := Vector3(fin_vis.x, mano.y if sigue else suelo + HAZ_PUNTA_Y_U, fin_vis.y)                                                    # y acaba a ras del suelo, como el lanzallamas de siempre
	var vida_vfx: float = float(_haz_estado["vida"]) if paso_sostenido else Hechizo.HAZ_DURA_S + h.permanencia       # 10/12: un paso intermedio del haz sostenido se ve poco (el siguiente lo sustituye)
	if seco:
		# 28/10 (apuntado): por dónde va el haz, para dibujarlo; no cambia lo que hace
		var linea: PackedVector3Array = _haz_cadena["linea"]
		if linea.is_empty():
			linea.append(mano)
		linea.append(punta)
		_haz_cadena["linea"] = linea
	_haz_cadena["largo"] = float(_haz_cadena["largo"]) + largo / cas
	var volumen: Dictionary = {"x": g["x"], "y": g["y"], "z": g["z"], "celdas": celdas, "niveles": 1, "persiste": 0.0, "suelo": suelo,
		"eventos": [{"t": 0.0, "pos": o2, "dir": d2}], "t_caida": 0.0, "viaja": false, "velocidad": 0.0, "permanencia": h.permanencia, "vida_total": vida_vfx,
		"elevacion": h.elevacion, "separacion": h.separacion, "dispersion": h.dispersion, "gravedad": h.gravedad,
		"haz": {"desde": mano, "hasta": punta, "ancho": Hechizo.HAZ_ANCHO * cas, "alcance": h.alcance_haz, "largo": o2.distance_to(fin_vis),
			"choques": _haz_choques(topes, golpes_total, o2, d2, mano.y, cortes, escudado)}}
	if h.rebotes > 0 and HAZ_HEREDA_GLIFOS:
		volumen["haz"]["tramo"] = int(_haz_cadena["tramo"])      # 28/12: el dibujo no repite en la pared lo que es de la mano (boquilla y carga)
	if h.has_meta(HazGasJuego.META_HAZ_VIVO):
		volumen["haz"]["copia"] = int(_haz_cadena["copia"])      # 30/12: el chorro que gira se sigue por lanzamiento, tramo y copia
	if not bosque.is_empty():
		var hz: Dictionary = volumen.haz
		for cm in celdas_matas:
			bosque.celdas[cm] = true
		hz["bosque"] = bosque
		for ch in hz.choques:
			if ch.tipo == "muro" and ch.punto.is_equal_approx(Vector3(fin_vis.x, mano.y, fin_vis.y)):
				ch.punto = bosque.punto
				ch.normal = bosque.normal
	# Los impactos visuales usan el cuerpo elegido por la lógica. Las casillas,
	# los eventos y los puntos de daño permanecen intactos.
	var contactos: Dictionary = {}
	if en_bosque and lanz != null and lanz.is_inside_tree():
		var hz: Dictionary = volumen.haz
		if not omitidos.is_empty():
			hz["omitidos"] = omitidos
		if objetivo_corte != null:
			for ch in hz.choques:
				if ch.get("corte", false):
					if impactos.has(objetivo_corte.get_instance_id()):
						ch.merge(impactos[objetivo_corte.get_instance_id()], true)
					else:
						_ajustar_contacto_haz(ch, objetivo_corte, mano, d3)
					contactos[objetivo_corte.get_instance_id()] = ch.punto
		else:
			var zona := {}
			for cel in celdas:
				zona[cel] = true
			var cuerpos := nodos_en(lanz, "combate3d", zona)
			for gp in golpes_total:
				var ob: Node = gp.obj
				if is_instance_valid(ob) and ob.is_in_group("combate3d") and not fuera_de_juego(ob) and not cuerpos.has(ob):
					cuerpos.append(ob)
			var lista: Array = []
			for ob in cuerpos:
				if omitidos.has(ob.get_instance_id()):
					continue
				var ch := {"tipo": "enemigo"}
				if ob == escudado and not cortes.is_empty():
					# 27/12: su contacto es la cara del escudo, no la cápsula (que queda detrás)
					ch.merge({"punto": Vector3(fin2.x, mano.y, fin2.y), "normal": -d3, "cuerpo_id": ob.get_instance_id()})
				elif impactos.has(ob.get_instance_id()):
					ch.merge(impactos[ob.get_instance_id()], true)
				else:
					_ajustar_contacto_haz(ch, ob, mano, d3)
				if ch.has("punto"):
					contactos[ob.get_instance_id()] = ch.punto
					lista.append(ch)
			if not lista.is_empty():
				lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.punto - mano).dot(d3) < (b.punto - mano).dot(d3))
				if elemento == "agua" and not ya_tocados.has(lista.front().cuerpo_id):
					hz["roce"] = lista.front()
				elif elemento == "fuego":
					hz["brasas"] = lista.filter(func(ch: Dictionary) -> bool: return not ya_tocados.has(ch.cuerpo_id)).slice(0, HAZ_MAX_CHOQUES_VFX)
				hz.choques = hz.choques.filter(func(ch: Dictionary) -> bool: return ch.tipo != "enemigo")
				for ch in lista:
					if escudado != null and not cortes.is_empty() and ch.cuerpo_id == escudado.get_instance_id():
						continue                          # ya lo es el choque del corte
					if hz.choques.size() < HAZ_MAX_CHOQUES_VFX:
						hz.choques.append(ch)
	if seco and primero and bool(_haz_cadena["principal"]):
		prevision["haz_vfx"] = volumen.haz
	if not seco:
		if not paso_sostenido and primero and bool(_haz_cadena["principal"]):
			lanz._sonar_fase_v2("impacto", elemento, String(g.get("nombre", "")), origen)
		if not barrido:                                          # 30/12: un barrido no se dibuja
			lanz.hechizo_v2.emit(estado, elemento, volumen, origen, dir, g["props"])
	var celdas_hechas: Dictionary = _haz_cadena["celdas"]
	var celdas_nuevas: Array = celdas.filter(func(c: Variant) -> bool: return not celdas_hechas.has(c))      # 10/12: la marca de suelo (quemado, mojado…) solo en las casillas que el paso gana
	var ctx: Dictionary = {"data": data, "elemento": elemento, "g": g, "celdas": celdas, "celdas_nuevas": celdas_nuevas, "niveles": 1, "vida": vida_vfx, "origen": origen, "dir": d3, "estado": estado,
		"fraccion": 1.0, "tocados": ya_tocados, "contactos_haz": contactos, "omitidos_haz": omitidos, "golpes": golpes_camino.duplicate()}
	_golpes_del_camino(ctx)
	if not seco and lanz != null and lanz.is_inside_tree():
		_haz_antorchas_pared(ctx)
	_materia_haz(ctx)
	if not seco and not paso_sostenido and estado == "liquido":
		for c in celdas:                                     # lo hundido que cruza cada tramo se echa de una vez al final (`_materializar_haz`)
			if Terreno3D.es_hueco_cauce(c as Vector2i) and not (_haz_cadena["hundidas"] as Array).has(c):
				(_haz_cadena["hundidas"] as Array).append(c)
	if not seco and not barrido and elemento == "tierra" and lanz != null:      # 30/12: un barrido no saca púas: ni pesan ni empujan rocas
		lanz.anotar_puas_tierra(celdas, vida_vfx)       # 6/12 (Pablo: «sí, que pese»): mientras las púas están fuera, pesan en las casillas que recorren (placa de peso)
		_haz_empuja_rocas(c0, d2, o2, corte_escudo_m)
	for id_marcado in marcados_corte:
		ya_tocados.erase(id_marcado)                    # 10/12: lo que el corte solo dio por tocado sigue pudiendo recibir el golpe si el haz llega a él más adelante
	for c in celdas:
		celdas_hechas[c] = true
	var rumbos: Dictionary = _haz_cadena["rumbos"]
	for id in ya_tocados:
		if not rumbos.has(id):
			rumbos[id] = d3                             # con qué dirección lo tocó: las púas sostenidas siguen empujando hacia ahí (`Lanzador3D._empujar_con_puas`)
	if is_inside_tree() and not seco:
		if not paso_sostenido and primero and bool(_haz_cadena["principal"]):
			SonidoPersistencia3D.temporal(self, elemento, origen, vida_vfx, linaje)
		_despues(vida_vfx, func() -> void: pass)         # el HechizoVivo vive lo que se ve el haz: el dibujo cuelga de él y, si se va antes, se apaga a los 0,5 s (VfxElemento3D._soltar)
	return maxi(celdas.size(), 1)


## =====================================================================================================
##  3/11/2026 · R3, R4 y R5 (decisión de Pablo): lo que hace un volumen que NO es un proyectil mientras vive
## =====================================================================================================
## Un solo ticker, `avanzar_volumen(dt)`: lo llama `_physics_process` (y las pruebas, a mano, con `a_mano`). Hace avanzar los orbes (R3) y alza lo que haya dentro del pilar que crece (R4).

## SOLO PARA EL VFX (13/12/2026): hasta dónde se VE el haz que se paró en `fin` (el borde de una casilla sólida) yendo hacia `d`. Si esa casilla es la de un objeto de forma conocida, el punto
## donde la recta toca su modelo; si no lo toca, el más cercano al centro de la casilla; en cualquier otro caso, `fin`.
func _haz_fin_visual(fin: Vector2, d: Vector2) -> Vector2:
	var cas: float = Terreno3D.casilla
	var aqui: Vector2i = Terreno3D.celda_de(Vector3(fin.x, 0.0, fin.y))
	var c: Vector2i = aqui
	var s0: float = 0.0
	while c == aqui and s0 < cas * 0.4:
		s0 += 0.05
		c = Terreno3D.celda_de(Vector3(fin.x + d.x * s0, 0.0, fin.y + d.y * s0))
	if c == aqui or not Terreno3D.en_mapa(c) or not Terreno3D.bloqueada(c) or Terreno3D.altura_magia(c) >= 1 or Terreno3D.cubre_hielo(c) or not forma_conocida(c):
		return fin
	var centro: Vector3 = Terreno3D.centro_de(c, 0.0)
	var mejor: Vector2 = fin
	var mejor_d: float = INF
	var s: float = s0
	while s < cas * 1.6:
		var q: Vector2 = fin + d * s
		if Terreno3D.celda_de(Vector3(q.x, 0.0, q.y)) != c:
			break
		if toca_forma(c, Vector3(q.x, 0.0, q.y)):
			# Avanzar solo sobre el eje del haz, sin girarlo al rozar una esquina.
			var cara := FormasHechizo.superficie(c, q, MARGEN_FORMA_U)
			return q + d * maxf(0.0, (cara - q).dot(d))
		var dc: float = q.distance_to(Vector2(centro.x, centro.z))
		if dc < mejor_d:
			mejor_d = dc
			mejor = q
		s += 0.05
	return mejor

## SOLO PARA EL VFX (9/11, haz de fuego: «el fuego envuelve lo que golpea»): los puntos donde el haz CHOCA, a la altura de la mano. `topes` = donde se paró contra una casilla sólida o una barrera
## (la normal es la de la cara golpeada, hacia el lanzador); `golpes` = lo que cruza (enemigos, objetos que reaccionan: la normal mira contra el haz). El final del alcance sin obstáculo NO es un choque.
## Devuelve [{punto: Vector3, normal: Vector3, tipo: «muro» | «enemigo» | «objeto»}], el tope primero y luego lo cruzado por orden de distancia, como mucho `HAZ_MAX_CHOQUES_VFX`. No toca la lógica.
func _haz_choques(topes: Array, golpes: Array, o2: Vector2, d2: Vector2, y: float, cortes: Array = [], escudado: Node = null) -> Array:
	var res: Array = []
	var cas: float = Terreno3D.casilla
	for t in topes:
		var fin: Vector2 = t
		var sx: bool = absf(d2.x) > 0.05 and Lanzador3D.celda_solida(Lanzador3D.celda_de(Vector3(fin.x + signf(d2.x) * cas * 0.3, 0.0, fin.y)), 0)
		var sz: bool = absf(d2.y) > 0.05 and Lanzador3D.celda_solida(Lanzador3D.celda_de(Vector3(fin.x, 0.0, fin.y + signf(d2.y) * cas * 0.3)), 0)
		var en_x: bool = (sx and not sz) or (sx == sz and absf(d2.x) >= absf(d2.y))          # la cara golpeada es la perpendicular a X o a Z (las casillas son rectas)
		var n: Vector3 = Vector3(-signf(d2.x), 0.0, 0.0) if en_x else Vector3(0.0, 0.0, -signf(d2.y))
		res.append({"punto": Vector3(fin.x, y, fin.y), "normal": n, "tipo": "muro"})
	for ct in cortes:
		# 21/11: el haz cortado en un enemigo dibuja su impacto como contra un tope («muro»: corta el dibujo), de cara al lanzador, y la marca `corte` lo distingue de un muro de verdad (el hielo pone ahí su corona)
		res.append({"punto": Vector3((ct as Vector2).x, y, (ct as Vector2).y), "normal": Vector3(-d2.x, 0.0, -d2.y), "tipo": "muro", "corte": true, "escudo": escudado != null})      # 28/12: `escudo` = la llama no pasa de su cara (solo dibujo)
	var cruzados: Array = []
	var vistos: Dictionary = {}
	for gp in golpes:
		var obj: Node = gp["obj"] as Node
		if obj == null or not is_instance_valid(obj) or vistos.has(obj.get_instance_id()):
			continue
		if not cortes.is_empty() and obj.is_in_group("combate3d") and (escudado == null or obj == escudado):
			continue                                          # el enemigo del corte ya es el choque «muro» de arriba (27/12: en el corte por escudo, los de delante sí se marcan)
		if not cortes.is_empty() and escudado != null and obj is Escudo3D.ChoqueEscudo and (obj as Escudo3D.ChoqueEscudo).escudo.combate == escudado:
			continue
		vistos[obj.get_instance_id()] = true
		var pt: Variant = gp.get("punto", null)
		if not (pt is Vector3):
			continue
		var p2 := Vector2((pt as Vector3).x, (pt as Vector3).z)
		cruzados.append({"d": (p2 - o2).dot(d2), "punto": Vector3(p2.x, y, p2.y), "normal": Vector3(-d2.x, 0.0, -d2.y),
			"tipo": "enemigo" if obj.is_in_group("combate3d") else "objeto"})
	cruzados.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	for cz in cruzados:
		if res.size() >= HAZ_MAX_CHOQUES_VFX:
			break
		res.append({"punto": cz["punto"], "normal": cz["normal"], "tipo": cz["tipo"]})
	return res.slice(0, HAZ_MAX_CHOQUES_VFX)

## Las casillas de los segmentos del haz (la recta de cada tramo muestreada a un cuarto de casilla), sin la del lanzador (`c0`), sin las que están fuera del mapa ni las sólidas.
func _haz_celdas(segmentos: Array, c0: Vector2i) -> Array:
	var cas: float = Terreno3D.casilla
	var celdas: Array = []
	var vistas: Dictionary = {}
	for seg in segmentos:
		var a_s: Vector2 = seg[0]
		var b_s: Vector2 = seg[1]
		var pasos: int = maxi(int(ceilf(a_s.distance_to(b_s) / (cas * 0.25))), 1)
		for i in range(pasos + 1):
			var q: Vector2 = a_s.lerp(b_s, float(i) / float(pasos))
			var c: Vector2i = Terreno3D.celda_de(Vector3(q.x, 0.0, q.y))
			if c == c0 or vistas.has(c) or not Lanzador3D.en_mapa(c) or Lanzador3D.celda_solida(c, 0):
				continue
			vistas[c] = true
			celdas.append(c)
	return celdas

const RADIO_TRONCO_HAZ := 0.18  # fracción de la altura del elemental de bosque

## Tres centros en la pose actual. El modelo incluye salto y respingo,
## ausentes en la cápsula de navegación. Sin esqueleto se usa la cápsula.
static func postura_loberno(ob: Combate3D) -> PackedVector3Array:
	var postura := PackedVector3Array()
	if not is_instance_valid(ob.pj) or ob.pj.id != "loberno" or not ob.pj.is_inside_tree():
		return postura
	for hueso in ["Back", "Torso2", "Head"]:
		var tr: Variant = ob.pj.hueso_ahora(hueso)
		if not tr is Transform3D or not tr.origin.is_finite():
			return PackedVector3Array()
		postura.append(tr.origin)
	return postura

## Barrido de un segmento con grosor contra la postura actual.
## El punto devuelto está sobre la piel, no en el centro del haz.
static func _interseccion_haz(ob: Combate3D, inicio: Vector3, dir: Vector3, largo: float, grosor: float) -> Dictionary:
	var pose := postura_loberno(ob)
	var radio := ob.altura * 0.24
	if pose.is_empty():
		var centro := ob.global_position + Vector3.UP * ob.altura * 0.5
		radio = Combate3D.RADIO_CUERPO_ENEMIGO
		var alto := ob.altura
		if is_instance_valid(ob._col) and ob._col.shape is CapsuleShape3D:
			var forma := ob._col.shape as CapsuleShape3D
			radio = forma.radius * ob._col.global_basis.x.length()
			alto = forma.height * ob._col.global_basis.y.length()
			centro = ob._col.global_position
		if ob.pj.id == "elemental_bosque":
			radio = minf(radio, ob.altura * RADIO_TRONCO_HAZ)
		centro += ob.pj.global_position - ob.global_position
		var mitad := maxf(0.0, alto * 0.5 - radio)
		pose = PackedVector3Array([centro - Vector3.UP * mitad, centro + Vector3.UP * mitad])
	var mejor := {}
	var fin := inicio + dir * largo
	var limite := (radio + grosor) * (radio + grosor)
	for i in range(1, pose.size()):
		var a := pose[i - 1]
		var b := pose[i]
		var par := Geometry3D.get_closest_points_between_segments(inicio, fin, a, b)
		if par[0].distance_squared_to(par[1]) > limite:
			continue
		# La distancia a una cápsula es convexa. Acotar la primera entrada
		# hasta el mínimo evita saltarse una cabeza en tiros oblicuos.
		var izq := 0.0
		var der := (par[0] - inicio).dot(dir)
		for _paso in range(12):
			var medio := (izq + der) * 0.5
			var q := inicio + dir * medio
			if q.distance_squared_to(Geometry3D.get_closest_point_to_segment(q, a, b)) <= limite:
				der = medio
			else:
				izq = medio
		var eje := inicio + dir * der
		var cuerpo := Geometry3D.get_closest_point_to_segment(eje, a, b)
		var normal := (eje - cuerpo).normalized()
		if normal.is_zero_approx():
			normal = -dir
		var punto := cuerpo + normal * radio
		var d := clampf((punto - inicio).dot(dir), 0.0, largo)
		if mejor.is_empty() or d < float(mejor.d):
			mejor = {"punto": punto, "normal": normal, "d": d, "cuerpo_id": ob.get_instance_id()}
	return mejor

## Punto de entrada sobre la cápsula vertical. Si solo roza la casilla,
## tomar el costado más cercano y mantener la dirección de juego.
static func _ajustar_contacto_haz(ch: Dictionary, ob: Node3D, mano: Vector3, dir: Vector3) -> void:
	if not ob is Combate3D or not is_instance_valid(ob._col) or not ob._col.shape is CapsuleShape3D:
		return
	var col: CollisionShape3D = ob._col
	var forma := col.shape as CapsuleShape3D
	var radio := forma.radius * col.global_basis.x.length()
	# La cápsula del elemental incluye los brazos y las ramas. En el
	# tronco la sección visible es más estrecha a la altura de la mano.
	if is_instance_valid(ob.pj) and ob.pj.id == "elemental_bosque":
		radio = minf(radio, ob.altura * RADIO_TRONCO_HAZ)
	var mitad := maxf(0.0, forma.height * col.global_basis.y.length() * 0.5 - radio)
	var centro := col.global_position
	var lado := dir.cross(Vector3.UP)
	var pose := postura_loberno(ob)
	if not pose.is_empty():
		# Aproximación por secciones del lomo, pecho y cabeza. Priorizar la
		# primera superficie alcanzable desde la mano, incluso de costado.
		var mejor := INF
		for i in range(5):
			var p := pose[i >> 1].lerp(pose[mini(2, (i >> 1) + 1)], (i % 2) * 0.5)
			var r: float = ob.altura * (0.20 if i == 4 else 0.24)
			var avance := (p - mano).dot(dir)
			if avance < 0.0:
				continue
			var fuera := maxf(0.0, absf((p - mano).dot(lado)) - r)
			var coste := avance + 4.0 * fuera + absf(p.y - mano.y)
			if coste < mejor:
				mejor = coste
				centro = p
				radio = r
				mitad = 0.0
	var lateral := clampf((mano - centro).dot(lado), -radio, radio)
	var frente := sqrt(maxf(0.0, radio * radio - lateral * lateral))
	centro.y = clampf(mano.y, centro.y - mitad, centro.y + mitad)
	var offset := lado * lateral - dir * frente
	ch.punto = centro + offset
	ch.normal = offset.normalized()
	ch.cuerpo_id = ob.get_instance_id()

## 27/12 (`HAZ_CORTO`): los enemigos vivos que toca el trazo de este paso, con la misma regla que decide a quién golpea al nacer (las casillas del recorrido y lo que cruzó el barrido, sin los
## `omitidos`; si el elemento se corta en el primero, solo ese). De ellos se apuntan los que ya habían cobrado el golpe (`antes`).
func _apuntar_enemigos_en_haz(celdas: Array, golpes: Array, omitidos: Dictionary, unico: Node3D, antes: Dictionary) -> void:
	for ob in _enemigos_del_trazo(celdas, golpes, unico):
		var id: int = ob.get_instance_id()
		if antes.has(id) and not omitidos.has(id) and not fuera_de_juego(ob):
			enemigos_en_haz[id] = true

## Los enemigos en las casillas de un tramo o que cruzó su barrido; si el haz se corta en uno (`unico`), solo ese.
func _enemigos_del_trazo(celdas: Array, golpes: Array, unico: Node3D) -> Array:
	if unico != null:
		return [unico]
	var zona: Dictionary = {}
	for cel in celdas:
		zona[cel] = true
	var dentro: Array = nodos_en(lanz, "combate3d", zona)
	for gp in golpes:
		if is_instance_valid(gp["obj"]) and (gp["obj"] as Node).is_in_group("combate3d"):
			dentro.append(gp["obj"])
	return dentro

## 21/11: el primer enemigo vivo (grupo combate3d) tocado por el haz: el que está en una de sus casillas o lo cruzó el barrido (`golpes`), el de menor distancia a lo largo de la recta.
## Devuelve {obj, d} (d en m desde `o2` en la dirección `d2`) o vacío. Los que quedan detrás de la mano no cuentan.
## 27/12: con `frente_escudo` (la dirección del haz) solo cuentan los que lo paran con su escudo, y `d` es la de su escudo, no la de su cuerpo.
func _haz_primer_enemigo(celdas: Array, golpes: Array, o2: Vector2, d2: Vector2, impactos: Dictionary = {}, omitidos: Dictionary = {}, frente_escudo: Vector3 = Vector3.ZERO) -> Dictionary:
	var cand: Dictionary = {}
	var en_celdas: Dictionary = {}
	for c in celdas:
		en_celdas[c] = true
	for n in lanz.get_tree().get_nodes_in_group("combate3d"):
		if is_instance_valid(n) and not fuera_de_juego(n) and en_celdas.has(Lanzador3D.celda_de((n as Node3D).global_position)):
			cand[n.get_instance_id()] = n
	for gp in golpes:
		var ob: Node = gp["obj"] as Node
		if ob != null and is_instance_valid(ob) and ob.is_in_group("combate3d") and not fuera_de_juego(ob):
			cand[ob.get_instance_id()] = ob
	var mejor: Dictionary = {}
	for id in cand:
		if omitidos.has(id):
			continue
		var n3: Node3D = cand[id] as Node3D
		if frente_escudo != Vector3.ZERO:
			var cb := n3 as Combate3D
			if cb == null or cb.escudo == null or not is_instance_valid(cb.escudo) or not cb.escudo.cubre(frente_escudo, h):
				continue
			if (Vector2(n3.global_position.x, n3.global_position.z) - o2).dot(d2) < -0.3:
				continue
			var de: float = (Vector2(cb.escudo.global_position.x, cb.escudo.global_position.z) - o2).dot(d2)
			if mejor.is_empty() or de < float(mejor["d"]):
				mejor = {"obj": n3, "d": de}
			continue
		if impactos.has(id):
			var distancia: float = impactos[id].d
			if mejor.is_empty() or distancia < float(mejor.d):
				mejor = {"obj": n3, "d": distancia}
			continue
		var d: float = (Vector2(n3.global_position.x, n3.global_position.z) - o2).dot(d2)
		if d < -0.3:
			continue
		# La casilla decide a quién alcanza. La cara depende del radio real y del desplazamiento lateral.
		var radio := Combate3D.RADIO_CUERPO_ENEMIGO
		if n3 is Combate3D and is_instance_valid(n3._col) and n3._col.shape is CapsuleShape3D:
			radio = (n3._col.shape as CapsuleShape3D).radius * n3._col.global_basis.x.length()
		var lateral := (Vector2(n3.global_position.x, n3.global_position.z) - o2).cross(d2)
		d -= sqrt(maxf(0.0, radio * radio - lateral * lateral))
		if mejor.is_empty() or d < float(mejor["d"]):
			mejor = {"obj": n3, "d": d}
	return mejor

## Los segmentos [a, b] del haz recortados a `corte_m` metros de `o2` a lo largo de `d2`: los que empiezan después desaparecen y el que lo contiene acaba en el corte.
func _haz_recortar(segmentos: Array, o2: Vector2, d2: Vector2, corte_m: float) -> Array:
	var res: Array = []
	for seg in segmentos:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var ta: float = (a - o2).dot(d2)
		var tb: float = (b - o2).dot(d2)
		if ta >= corte_m:
			continue
		res.append([a, b if tb <= corte_m else o2 + d2 * corte_m])
	if res.is_empty():
		res.append([o2, o2 + d2 * corte_m])
	return res

## `perfora` del haz: si justo delante de `desde` (a menos de media casilla) hay una casilla sólida o una barrera, sigue en línea recta hasta salir de ella (como mucho `max_m` metros) y devuelve
## {salida: Vector2 (un poco más allá), n: casillas sólidas distintas y barreras atravesadas}. Vacío si no hay obstáculo delante o no se sale de él dentro del alcance.
const HAZ_LAVA_PASOS_MAX: int = 8             ## cuántas veces como mucho puede reanudar el haz tras enfriar lava (tope de seguridad del bucle)

const HAZ_LAVA_SONDA_K: float = 0.35          ## en casillas: a cuánto del final del tramo se busca la lava que lo ha parado (el trazo acaba unos cm antes de su casilla)

## 8/12/2026 (lámina «El camino de basalto», agua 10): la lava bloquea sus casillas (`Lava3D`), así que el haz se paraba en su borde como ante una pared y no la enfriaba.
## Si justo delante de `desde` hay lava y el elemento enfría o moja, cruza las casillas de lava seguidas que el alcance (`max_m`) permita: cada una se enfría (ella y sus
## vecinas, la regla de siempre; en la previsión `seco` no se toca nada) y devuelve el punto de salida. null si delante no hay lava. NO es un obstáculo que se perfore: no gasta `perfora`.
func _haz_cruza_lava(desde: Vector2, d: Vector2, max_m: float) -> Variant:
	var cas: float = Terreno3D.casilla
	var lavas: Array = []
	for n in lanz.get_tree().get_nodes_in_group("lava3d"):
		if n is Lava3D:
			lavas.append(n)
	if lavas.is_empty():
		return null
	var paso: float = cas * 0.1
	var via: String = Lava3D.VIA_HIELO if Materia.enfria(Materia.de(h)) else Lava3D.VIA_AGUA
	var dentro: bool = false
	var rec: float = paso
	while rec <= max_m:
		var q: Vector2 = desde + d * rec
		var cq: Vector2i = Terreno3D.celda_de(Vector3(q.x, 0.0, q.y))
		var lv: Lava3D = null
		for l in lavas:
			if (l as Lava3D).es_lava(cq):
				lv = l
				break
		if lv != null:
			dentro = true
			if not seco:
				lv.enfriar_en(cq, via)
		elif dentro:
			return q
		elif rec > cas * HAZ_LAVA_SONDA_K:
			return null                                     # no había lava pegada al final del tramo
		rec += paso
	return (desde + d * max_m) if dentro else null

func _haz_salto_obstaculo(desde: Vector2, d: Vector2, max_m: float) -> Dictionary:
	if lanz == null or lanz.mundo == null:
		return {}
	var cas: float = Terreno3D.casilla
	var paso: float = cas * 0.1
	var y: float = Terreno3D.y_pies(Terreno3D.celda_de(Vector3(desde.x, 0.0, desde.y))) + Terreno3D.ALTO_NIVEL * 0.5
	var dentro: bool = false
	var cuenta: Dictionary = {}
	var libres_seguidos: int = 0
	var rec: float = paso
	while rec <= max_m:
		var q: Vector2 = desde + d * rec
		var cq: Vector2i = Terreno3D.celda_de(Vector3(q.x, 0.0, q.y))
		var sol: bool = Lanzador3D.celda_solida(cq, 0)
		var bar: bool = lanz._barrera_en(Vector3(q.x, y, q.y), 0)
		if sol or bar:
			dentro = true
			cuenta[cq if sol else Vector2i(-1000, int(floorf(rec / cas)))] = true         # una barrera cuenta una vez por casilla de recorrido que ocupa
			libres_seguidos = 0
		elif dentro:
			return {"salida": q + d * paso, "n": cuenta.size()}
		elif rec > cas * 0.5:
			return {}                                       # no hay obstáculo pegado al final del tramo
		rec += paso
	return {}

## 10/12 (HAZ_FUEGO_ATRAVIESA_MATAS): si justo delante de `desde` (a menos de media casilla) hay una casilla con un seto sin consumir, el haz de fuego la cruza: sigue en línea recta por todas las casillas de seto
## seguidas hasta la primera libre (o hasta `max_m`). Devuelve {salida: dónde reanuda, celdas: las de seto cruzadas}; {} si lo de delante no es un seto. Si tras las matas hay otra cosa sólida (una pared),
## el haz se queda en el borde de la última mata y esa cosa lo para como siempre.
func _haz_cruza_matas(desde: Vector2, d: Vector2, max_m: float) -> Dictionary:
	var cas: float = Terreno3D.casilla
	var paso: float = cas * 0.1
	var matas: Array = []
	var previa: Vector2i = Terreno3D.celda_de(Vector3(desde.x, 0.0, desde.y))
	var ultima: Vector2 = desde
	var rec: float = paso
	var y: float = Terreno3D.y_pies(previa) + Terreno3D.ALTO_NIVEL * 0.5
	while rec <= max_m:
		var q: Vector2 = desde + d * rec
		if lanz._barrera_en(Vector3(q.x, y, q.y), 0):
			break                                           # 31/12 (MS-1070): un muro levantado para el haz también delante de una mata (el dragón con la boca dentro de la casilla del muro)
		var cq: Vector2i = Terreno3D.celda_de(Vector3(q.x, 0.0, q.y))
		if cq != previa:
			if Lanzador3D.celda_solida(cq, 0):
				if not _hay_mata_en(cq):
					break                                   # una pared, una roca, un brasero de pie…: para como siempre
				matas.append(cq)
			elif not matas.is_empty():
				return {"salida": q, "celdas": matas}       # primera casilla libre tras las matas
			previa = cq
		elif rec > cas * 0.6 and matas.is_empty():
			return {}                                       # no hay mata pegada al final del tramo
		if not matas.is_empty() and Lanzador3D.celda_solida(cq, 0):
			ultima = q
		rec += paso
	if matas.is_empty():
		return {}
	return {"salida": ultima, "celdas": matas}

## ¿Hay en esa casilla un seto sin consumir? (el que `HAZ_FUEGO_ATRAVIESA_MATAS` deja cruzar al fuego.)
func _hay_mata_en(c: Vector2i) -> bool:
	for obj in lanz.get_tree().get_nodes_in_group("reactivo3d"):
		if is_instance_valid(obj) and str(obj.get("tipo")) == "seto" and obj.get("celda") == c and obj.get("estado") != Reactivo3D.EstadoObj.CONSUMIDO:
			return true
	return false

## 18/12/2026 · LAS PÚAS EMPUJAN LA FILA (Pablo acepta la lámina «Las dos rocas en fila»): el haz de tierra empuja una casilla, A LA VEZ, todas las rocas empujables
## (`BloqueEmpujable3D`) que haya en su línea dentro de su alcance, en la dirección cardinal del haz. Las rocas no paran a las púas (van por el suelo); una pared, sí.
## Cada paso del haz sostenido vuelve a empujar las que ya se han parado. Una flecha de tierra no empuja rocas (golpea lo primero; las rocas solo las mueve el viento).
func _haz_empuja_rocas(c0: Vector2i, d2: Vector2, o2: Vector2 = Vector2.ZERO, hasta_m: float = INF) -> int:
	var dir: Vector2i = BloqueEmpujable3D.dir_cardinal(Vector3(d2.x, 0.0, d2.y))
	if dir == Vector2i.ZERO:
		return 0
	var fila: Array = []
	for k in range(1, int(round(h.alcance_haz)) + 1):
		var c: Vector2i = c0 + dir * k
		if not Terreno3D.en_mapa(c):
			break
		var centro: Vector3 = Lanzador3D.centro_de(c, 0.0)
		if (Vector2(centro.x, centro.z) - o2).dot(d2) > hasta_m:
			break                                       # 27/12: las púas no pasan del escudo
		var b: BloqueEmpujable3D = BloqueEmpujable3D.en(c)
		if b != null:
			fila.append(b)
		elif Terreno3D.bloqueada(c):
			break
	return BloqueEmpujable3D.empujar_fila(fila, dir, lanz)        # 19/12: con el lanzador, la roca que tiene agua delante se hunde (tierra_identidad, lámina 0)

## Lo que el haz hace en sus casillas (RAYO): la ENERGÍA es la descarga de siempre (recorre el agua y los conductores y golpea a todo lo que haya); el resto marca el estado de suelo que deja el
## elemento (`deja`) y golpea UNA vez a cada enemigo y reactivo de las casillas, como un impacto de ese elemento (`_contacto` → `Lanzador3D._golpear`: daño, estados, empuje del viento…).
func _materia_haz(ctx: Dictionary) -> int:
	var celdas: Array = ctx["celdas"]
	if celdas.is_empty():
		return 0
	if String(ctx["estado"]) == "energia":
		return _descarga(ctx, {})
	var rune: RuneData = ctx["data"]
	if rune != null and rune.deja != "":
		for c in (ctx["celdas_nuevas"] as Array if ctx.has("celdas_nuevas") else celdas):       # 10/12: un paso del haz sostenido solo marca las casillas que gana
			_marcar(String(ctx["elemento"]), c as Vector2i)
	_contacto(ctx)
	return celdas.size()

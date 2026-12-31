@abstract
# Lanzador3D, capa 6 de 10: construcción: tierra, piedra, losas, plataformas, suelos, columnas, puede_construir_en, rechazos y caducidades.
extends "res://magia/lanzador/lanzador_interfaz.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func solidez_en(p: Vector3) -> SolidezV2
@abstract func hechizo_de(datos: Dictionary) -> Hechizo
@abstract func en_su_casilla(p: Vector3) -> bool

func registrar_poza(c: Vector2i) -> void:
	pozas_tapables[c] = true

func olvidar_poza(c: Vector2i) -> void:
	pozas_tapables.erase(c)

## ¿Un enemigo con `ocupa(c)` (la Coca, emergida) está en la casilla `c`? Sobre ella no se levanta tierra.
func _la_coca_ocupa(c: Vector2i) -> bool:
	for n in get_tree().get_nodes_in_group("coca"):
		if is_instance_valid(n) and n.has_method("ocupa") and bool(n.call("ocupa", c)):
			return true
	return false

## ¿Lo ÚNICO que bloquea la casilla `c` es su agua? Solo se pregunta de una poza registrada: sin barrera viva encima, el bloqueo de la letra «~» no cuenta.
func _solo_agua_bloquea(c: Vector2i) -> bool:
	if not POZAS_CON_MURO or not pozas_tapables.has(c) or letra_de(c) != "~":
		return false
	return solidez_en(centro_de(c, Terreno3D.alto_suelo + 0.8)) == null

## ¿Se puede construir un bloque (tierra, hielo) de `niveles` de alto en la casilla `c`? "" = sí; si no, el MOTIVO en una frase corta para el aviso. Es la regla que usa `construir_tierra`
## (fuera del mapa, agua o puente, bloqueada, cornisa permanente, encima de la jugadora o de un enemigo) más el tope de altura que se sube (`Jugador3D.MAX_NIVELES_SUBIBLES`), sacada aquí
## para poder preguntarla EN SECO antes de cobrar (`rechazo_de_construccion`): sin esto, un sólido que no cabía se rechazaba en silencio con la tinta y la recarga ya gastadas.
## `sobre_agua`: el hielo hiela el agua que cubre (marcar_celda) y por eso sí cabe sobre ella; la tierra no.
## 27/12/2026 (MS-1044): `sobre_cornisa` (lo pide el glifo Posición, `POSICION_SOBRE_CORNISA`): la cornisa permanente deja de ser motivo de rechazo; el bloque se apoya encima. El resto, igual.
func puede_construir_en(c: Vector2i, niveles: int = 1, sobre_agua: bool = false, sobre_cornisa: bool = false) -> String:
	if not en_mapa(c):
		return "fuera del mapa"
	if Terreno3D.es_vacio(c):
		return "no hay suelo"
	if Terreno3D.plataformas_tierra.has(c):
		return "ya hay una plataforma"
	# 27/11 (la Coca): una POZA registrada (`registrar_poza`) admite la tierra aunque sea agua: ni «es agua», ni la letra «~», ni el bloqueo que es solo del agua. El agua que no es poza, igual que siempre.
	var poza: bool = POZAS_CON_MURO and pozas_tapables.has(c)
	if poza and _la_coca_ocupa(c):
		return "está la Coca"
	# El agua de un río está «bloqueada» por sí misma: el hielo que la hiela no se rechaza por eso (hielo quieto sobre agua = helarla, como antes), la tierra sí.
	var hiela_agua: bool = sobre_agua and es_agua(c)
	if not sobre_agua:
		if es_agua(c) and not poza:
			return "es agua"
		var l: String = letra_de(c)
		if (l == "~" and not poza) or l == "b":
			return "es agua o puente"
	if bloqueada(c) and not hiela_agua and not _solo_agua_bloquea(c):
		return "la casilla está ocupada"
	if not sobre_cornisa and Terreno3D.permanentes.has(c):
		return "hay una cornisa"
	if jugador != null and bool(jugador.call("ocupa", c)):
		return "estás encima"
	for g in get_tree().get_nodes_in_group("combate3d"):
		if is_instance_valid(g) and celda_de((g as Node3D).position) == c:
			return "hay un enemigo"
	# 3/11: la altura ya no es motivo de rechazo (ver `GeometriaV2.aviso_materia`): un bloque alto se construye y no se puede pisar.
	return ""

## ¿El sólido quieto que se va a lanzar (`datos` de `cast_page`) puede construirse donde nace (`origen`)? "" = sí (o no es un sólido quieto: no hay nada que mirar); si no, el motivo.
## Se pregunta ANTES de cobrar tinta y recarga. Mira la casilla apuntada (la que el rasterizado incluye siempre) y que no esté más lejos del anillo de alcance (`ALCANCE_ORIGEN`).
func rechazo_de_construccion(datos: Dictionary, origen: Vector3, dir: Vector3 = Vector3.ZERO) -> String:
	var receta: Receta3D = datos.get("receta")
	var rune: RuneData = datos.get("rune")
	if receta == null or rune == null or jugador == null:
		return ""
	var h: Hechizo = hechizo_de(datos)      # H1: el de `_preparar_pagina` (copiado); sin él (laboratorios, pruebas), se construye
	if h == null:
		return ""
	if h.es_piedra_tierra():
		return ""           # 7/12/2026 (Pablo): la piedra escudo levita junto a la jugadora: no se construye en ninguna casilla, así que no hay nada que rechazar
	if h.suelo:
		if h.glifos.has("posicion"):
			# 28/11: con posición el suelo se planta en la casilla apuntada, con los mismos rechazos de alcance y línea libre que la posición de siempre (lo del vacío o el agua lo dice `GlifoSuelo.rechazo`)
			var motivo_s: String = _rechazo_de_posicion(h, origen)
			if motivo_s != "":
				return motivo_s
		return GlifoSuelo.rechazo(self, h, origen, dir)       # ᛒ suelo: lo que no se puede plantar ahí (agua con tierra, vacío, casilla ocupada…) se dice ANTES de cobrar
	if h.glifos.has("posicion"):
		var motivo_p: String = _rechazo_de_posicion(h, origen)
		if motivo_p != "":
			return motivo_p
		# 27/12/2026 (MS-1044): con `POSICION_SOBRE_CORNISA`, el muro que NO levanta terreno (agua: `rune.pisable` false) no pasa por las reglas del bloque (no construye nada: valía igual sin Posición),
		# y al que sí lo levanta (tierra) la cornisa deja de rechazarlo. Lo demás sigue: «estás encima» (24/12, `prueba_posicion_pies` 1c), «hay un enemigo», el agua.
		if h.solidez > 0.0 and not h.viaja and dir != Vector3.ZERO and (rune.pisable or not POSICION_SOBRE_CORNISA):
			for c in GeometriaV2.celdas(h.geo(), Vector2(origen.x, origen.z), Vector2(dir.x, dir.z), Terreno3D.casilla):
				var motivo: String = puede_construir_en(c, h.niveles, false, POSICION_SOBRE_CORNISA)
				if motivo != "":
					return motivo
	if not h.solido_quieto:
		return ""
	# Una barrera (solidez > 0) protege con su SolidezV2 aunque el bloque de tierra de debajo no quepa (el muro que nace en tu propia casilla y te cubre: escenario_bosque_01_v01 4.6): se lanza como siempre.
	# 12/11: salvo sobre una PLATAFORMA de tierra (escalón o puente): `construir_tierra` no levanta nada encima (`puede_construir_en`), así que la barrera se
	# lanzaba, cobraba tinta y recarga y no aparecía nada. Ahora se rechaza aquí, antes del cobro, si alguna casilla de su huella es una plataforma.
	if h.solidez > 0.0 and not h.es_plataforma_tierra():
		if rune.pisable and not h.viaja:
			var d2 := Vector2(dir.x, dir.z)
			if d2.length() < 0.001:
				d2 = Vector2.RIGHT
			var casillas_muro: int = 0
			var en_agua: int = 0
			for c in GeometriaV2.celdas(h.geo(), Vector2(origen.x, origen.z), d2.normalized(), Terreno3D.casilla):
				if Terreno3D.plataformas_tierra.has(c):
					return "ya hay una plataforma"
				if pozas_tapables.has(c) and _la_coca_ocupa(c):
					return "está la Coca"        # 27/11: la barrera de tierra no se levanta (ni su bloque ni su muro) sobre la poza de la que sale la Coca
				casillas_muro += 1
				if en_mapa(c) and es_agua(c):
					en_agua += 1
			# 28/11 (playtest de Pablo en el Lago de la Coca: «¿por qué aparece esto?»): un muro de tierra lanzado ENTERO sobre agua salía, cobraba y dibujaba una cúpula marrón con rocas
			# flotando, sin ningún bloque debajo (la tierra no cuaja en el agua) y con su solidez puesta. Si no tiene ni una casilla donde apoyarse, se rechaza antes de cobrar.
			if casillas_muro > 0 and en_agua == casillas_muro and h.elemento == "tierra" and not POZAS_CON_MURO:
				return TierraHundida.AVISO            # 19/12 (tierra_identidad): el mismo texto que cuando se hunde a la vista
		return ""
	if h.en_punto:
		var lejos: Vector3 = origen - (jugador as Node3D).position
		lejos.y = 0.0
		if lejos.length() > ALCANCE_ORIGEN * Terreno3D.casilla + TOLERANCIA_ALCANCE_U:
			return "queda fuera de tu alcance"
	var c: Vector2i = celda_de(origen)
	if h.es_plataforma_tierra():
		return _rechazo_anclaje_tierra(c)
	# 27/12/2026 (MS-1044): el bloque quieto con Posición se puede poner encima de una cornisa.
	return puede_construir_en(c, h.niveles, rune.deja == "helado", POSICION_SOBRE_CORNISA and h.glifos.has("posicion"))

## ¿Vale el punto señalado con el glifo Posición? "" = sí. La única copia de la regla: distancia, alcance, suelo libre y línea de visión.
## El suelo (ᛒ) no mira aquí el vacío ni lo ocupado: lo dice `GlifoSuelo.rechazo`, que sabe tender sobre una sima.
func _rechazo_de_posicion(h: Hechizo, origen: Vector3) -> String:
	var yo: Vector3 = (jugador as Node3D).position
	var destino: Vector2i = celda_de(origen)
	var distancia: float = Vector2(origen.x - yo.x, origen.z - yo.z).length()
	if not POSICION_BAJO_PIES and (distancia < RADIO_MIN_POSICION * Terreno3D.casilla or destino == celda_de(yo)):
		return "Posición: apunta al menos a una casilla de ti"
	if distancia > ALCANCE_ORIGEN * Terreno3D.casilla + TOLERANCIA_ALCANCE_U:
		return "queda fuera de tu alcance"
	if not h.suelo and (not en_mapa(destino) or Terreno3D.es_vacio(destino) or (bloqueada(destino) and not _solo_agua_bloquea(destino))):
		return "el punto necesita suelo libre"
	if not en_su_casilla(origen) and not linea_libre_posicion(yo, origen):       # 8/12: un muro bajo (grosor 1) no la tapa: la posición lanza por encima
		return "algo tapa el punto"
	return ""

## 7/12/2026 (Pablo, D02) · TOQUE BÁSICO: la casilla donde actúa. La de DELANTE de la jugadora según el eje dominante de lo apuntado (el mismo criterio que `GlifoSuelo.celda_base` y el tramo de tierra:
## `GlifoSuelo.paso_de`); si delante se sale del mapa, es vacío o hay una pared (una casilla bloqueada en la que no hay nada que reaccione), se queda en la de la jugadora (`origen`).
## Un objeto que reacciona (seto, brasero, cuerda, enemigo, hielo, agua) NO cuenta como pared aunque bloquee la casilla: el toque está hecho justo para eso.
func celda_de_toque(origen: Vector3, dir: Vector3) -> Vector2i:
	var pies: Vector2i = celda_de(origen)
	if Vector2(dir.x, dir.z).length() < 0.001:
		return pies
	var c: Vector2i = pies + GlifoSuelo.paso_de(dir)
	if not en_mapa(c) or Terreno3D.es_vacio(c):
		return pies
	if bloqueada(c) and not _hay_algo_que_reacciona_en(c):
		return pies
	return c

## ¿Hay en la casilla `c` algo con lo que el fuego o el agua hagan algo (reactivos, lo que arde, enemigos, lo que toca agua, hielo o agua)? Solo se pregunta para no tomar por pared el sitio de un objeto.
func _hay_algo_que_reacciona_en(c: Vector2i) -> bool:
	if es_agua(c) or Terreno3D.hielo_fisico(c):
		return true
	if not is_inside_tree():
		return false
	for grupo in ["reactivo3d", Reactivo3D.GRUPO_ARDE, "combate3d", HechizoVivo.GRUPO_TOCA_AGUA, HechizoVivo.GRUPO_TOCABLE]:
		for n in get_tree().get_nodes_in_group(grupo):
			if is_instance_valid(n) and n is Node3D and celda_de((n as Node3D).global_position) == c:
				return true
	return false

## 7/12/2026 (Pablo, D02) · TOQUE BÁSICO: de dónde y hacia dónde sale un hechizo `toque`. Devuelve {origen, dir, celda, centro}: `celda` es la de `celda_de_toque`, `centro` el centro de esa casilla,
## `dir` el eje de la casilla (cuatro direcciones, sin diagonales) y `origen` el punto del que hay que partir para que el volumen del toque (que se adelanta `GeometriaV2.adelanto` casillas, como todo
## volumen quieto) quede CENTRADO en la casilla: así cubre la casilla entera y no toca la de al lado. Un hechizo que no es toque sale tal cual (`celda` = la del origen). Lo llaman `HechizoVivo.crear`
## y `HechizoVivo.prever` (una sola vez cada uno: el resultado NO se vuelve a ajustar) y la previsión del indicador.
## 30/12/2026: con BUSCAR nace en la casilla del blanco más cercano del cono de lo apuntado (`blanco_de_toque`); sin blanco, la de delante, como siempre.
func ajustar_toque(h: Hechizo, origen: Vector3, dir: Vector3) -> Dictionary:
	if h == null or not h.toque:
		return {"origen": origen, "dir": dir, "celda": celda_de(origen), "centro": origen}
	if h.busca > 0.0 and Vector2(dir.x, dir.z).length() >= 0.001:
		var pies: Vector2i = celda_de(origen)
		var blanco: Node3D = blanco_de_toque(h, pies, dir, HechizoVivo.cos_de_busca(h.busca))
		if blanco != null:
			return _colocar_toque_hacia(h, pies, celda_de(blanco.global_position), origen.y)
	return _colocar_toque(h, celda_de_toque(origen, dir), GlifoSuelo.paso_de(dir), origen.y)

## La colocación de un toque en la casilla `c`, mirando según `eje` (ver `ajustar_toque`).
func _colocar_toque(h: Hechizo, c: Vector2i, eje: Vector2i, y: float) -> Dictionary:
	var d3 := Vector3(float(eje.x), 0.0, float(eje.y))
	var centro: Vector3 = centro_de(c, y)
	var adelanto_u: float = GeometriaV2.adelanto(h.geo()) * Terreno3D.casilla
	return {"origen": centro - d3 * adelanto_u, "dir": d3, "celda": c, "centro": centro}

func _colocar_toque_hacia(h: Hechizo, desde: Vector2i, c: Vector2i, y: float) -> Dictionary:
	return _colocar_toque(h, c, GlifoSuelo.paso_de(Vector3(float(c.x - desde.x), 0.0, float(c.y - desde.y))), y)

## 30/12/2026: el BLANCO de un toque desde la casilla `desde`: lo mismo que persigue Buscar en vuelo (`HechizoVivo._rumbo_buscado`: enemigo vivo y apuntable, o brasero que este hechizo encienda), a
## `Hechizo.TOQUE_ALCANCE_CAS` casillas como mucho, a la misma altura y con la línea libre (el toque no atraviesa paredes ni rejas ni pasa por encima de muros bajos). `frente` y `cos_min` = el cono
## (-1 = en cualquier dirección). `vistos`: ids que no cuentan. El más cercano; a igual distancia, el más de frente. null si no hay ninguno.
func blanco_de_toque(h: Hechizo, desde: Vector2i, frente: Vector3, cos_min: float, vistos: Dictionary = {}) -> Node3D:
	if not is_inside_tree():
		return null
	var candidatos: Array = []
	for e in get_tree().get_nodes_in_group("combate3d"):
		if is_instance_valid(e) and e.get("muerto") != true and not (e.has_method("apuntable") and not e.apuntable()):
			candidatos.append(e)
	for b in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_BRASERO):
		if is_instance_valid(b) and b.has_method("reaccion_a") and b.reaccion_a(h.fuente, h) == "enciende":
			candidatos.append(b)
	var f2: Vector2 = Vector2(frente.x, frente.z).normalized()
	var mejor: Node3D = null
	var mejor_d: float = INF
	var mejor_frente: float = -INF
	for n in candidatos:
		if vistos.has((n as Object).get_instance_id()):
			continue
		var c: Vector2i = celda_de((n as Node3D).global_position)
		if c == desde or not en_mapa(c) or Terreno3D.es_vacio(c) or Terreno3D.letra_de(c) == "#":
			continue
		var v := Vector2(c - desde)
		var d: float = v.length()
		var de_frente: float = f2.dot(v / d)
		if d > Hechizo.TOQUE_ALCANCE_CAS or de_frente < cos_min - 0.0001 or Terreno3D.altura_en(c) != Terreno3D.altura_en(desde):
			continue
		# La casilla del blanco puede estar bloqueada por él mismo (un brasero ocupa la suya): no cuenta como pared.
		if not Terreno3D.linea_libre(centro_de(desde), centro_de(c), {c: true}):
			continue
		# En diagonal a la casilla de al lado la línea pasa justo por el vértice: con las dos esquinas tapadas no se cuela.
		if absi(c.x - desde.x) == 1 and absi(c.y - desde.y) == 1 and Terreno3D.bloqueada(Vector2i(c.x, desde.y)) and Terreno3D.bloqueada(Vector2i(desde.x, c.y)):
			continue
		if d < mejor_d - 0.001 or (d < mejor_d + 0.001 and de_frente > mejor_frente):
			mejor = n as Node3D
			mejor_d = d
			mejor_frente = de_frente
	return mejor

## 30/12/2026 (Rebote): lo que hay en la casilla `c` a lo que un toque de `elemento` puede dar: enemigos vivos y reactivos (el agua o el hielo a secas no). Sus ids.
func tocables_en(c: Vector2i, elemento: String) -> Array[int]:
	var res: Array[int] = []
	if not is_inside_tree():
		return res
	var grupos: Array = ["combate3d", "reactivo3d", Reactivo3D.GRUPO_ARDE, HechizoVivo.GRUPO_TOCABLE]
	if elemento == "agua":
		grupos.append(HechizoVivo.GRUPO_TOCA_AGUA)
	for grupo in grupos:
		for n in get_tree().get_nodes_in_group(grupo):
			if n is Node3D and not HechizoVivo.fuera_de_juego(n) and celda_de((n as Node3D).global_position) == c:
				res.append((n as Object).get_instance_id())
	return res

## 30/12/2026 (Rebote): el toque que sigue al de la casilla `c` (colocación como la de `ajustar_toque`), o {} si no hay a quién saltar. Apunta en `vistos` lo que hay en `c`, que ya está tocado.
## La usan el salto de verdad (`HechizoVivo._saltar`) y la previsión (`cadena_de_toque`).
func siguiente_toque(h: Hechizo, c: Vector2i, eje: Vector2i, vistos: Dictionary, y: float) -> Dictionary:
	for id in tocables_en(c, h.elemento):
		vistos[id] = true
	var blanco: Node3D = blanco_de_toque(h, c, Vector3(float(eje.x), 0.0, float(eje.y)), -1.0, vistos)
	if blanco == null:
		return {}
	return _colocar_toque_hacia(h, c, celda_de(blanco.global_position), y)

## 30/12/2026: los toques que daría `h` lanzado desde `origen` hacia `dir`, con lo que hay AHORA en el mundo: el primero (`ajustar_toque`) y los saltos del Rebote. Para la guía y la previsión.
func cadena_de_toque(h: Hechizo, origen: Vector3, dir: Vector3) -> Array[Dictionary]:
	var res: Array[Dictionary] = [ajustar_toque(h, origen, dir)]
	if h == null or not h.toque:
		return res
	var vistos: Dictionary = {}
	for i in h.rebotes:
		var t: Dictionary = res.back()
		if tocables_en(t["celda"], h.elemento).is_empty():
			break
		var sig: Dictionary = siguiente_toque(h, t["celda"], GlifoSuelo.paso_de(t["dir"]), vistos, origen.y)
		if sig.is_empty():
			break
		res.append(sig)
	return res

func _rechazo_anclaje_tierra(c: Vector2i) -> String:
	if pozas_tapables.has(c):
		return "es agua"                    # la poza admite un BLOQUE, no una losa o puente: la losa quedaría flotando sobre el agua
	var motivo: String = puede_construir_en(c)
	if motivo != "":
		return motivo
	return "la plataforma necesita suelo firme" if Terreno3D.hielo_fisico(c) or Terreno3D.altura_en(c) != 0 else ""

## Se extiende por casillas contiguas de suelo firme en el eje dominante del apuntado.
## 24/11 (Pablo: «el puente se crea DESDE la tierra que existe, no de la nada»): la primera casilla tiene que ser suelo firme, y desde ahí
## el tramo SÍ se tiende sobre el VACÍO (precipicio, letra « ») a la altura de ese suelo, y sigue por suelo firme al otro lado. Sobre el agua
## no: el río es un muro natural (la losa se para en la orilla).
func celdas_plataforma_tierra(h: Hechizo, origen: Vector3, dir: Vector3) -> Array[Vector2i]:
	var c: Vector2i = celda_de(origen)
	var celdas: Array[Vector2i] = []
	var largo: int = h.longitud_plataforma_tierra()
	if largo == 0 or _rechazo_anclaje_tierra(c) != "":
		return celdas
	celdas.append(c)
	var paso := Vector2i(0, -1)
	if absf(dir.x) > absf(dir.z):
		paso = Vector2i(1 if dir.x > 0.0 else -1, 0)
	elif dir.z > 0.0:
		paso.y = 1
	var base: float = y_pies(c)
	for i in range(1, largo):
		c += paso
		if en_mapa(c) and Terreno3D.es_vacio(c) and not Terreno3D.plataformas_tierra.has(c):
			celdas.append(c)             # sobre el precipicio: la losa sigue a la altura del borde del que nace
			continue
		if _rechazo_anclaje_tierra(c) != "" or not is_equal_approx(y_pies(c), base):
			break
		celdas.append(c)
	return celdas

## `base_y` (18/11, ᛒ suelo): la cota del suelo en que se apoya la losa; sin ella (INF), la de pies de la primera casilla. Sobre el FONDO de un foso hay que pasarla (el nivel del borde), o la losa quedaría a ras del fondo.
## `emerge_s` (ronda 4, el tramo de tierra + suelo + flecha y las losas sueltas del suelo): ≥ 0 = la losa EMERGE desde abajo en `emerge_s` s y NO se pisa (no está en `Terreno3D.plataformas_tierra`) hasta que se asienta; entonces
## suelta su impacto de tierra (`GlifoSuelo.efecto_asentar`) y dura `vida` s CONTADOS DESDE QUE SE ASIENTA. Con el valor de siempre (< 0) se pisa desde el primer instante, como antes.
func levantar_plataforma_tierra(celdas: Array[Vector2i], vida: float, base_y: float = INF, emerge_s: float = -1.0) -> void:
	var base: float = y_pies(celdas[0]) if base_y == INF else base_y
	var alto: float = ALTO_LOSA_SUELO if emerge_s >= 0.0 else ALTO_PLATAFORMA_TIERRA       # ronda 5: las losas del suelo son más bajas que el escalón de tierra
	var centro: Vector3 = (centro_de(celdas[0], base) + centro_de(celdas.back(), base)) * 0.5
	var ext: Vector2i = (celdas.back() - celdas[0]).abs() + Vector2i.ONE
	var tamano := Vector3(float(ext.x) * Terreno3D.casilla, alto, float(ext.y) * Terreno3D.casilla)
	var pieza := Area3D.new()
	pieza.name = "PlataformaTierra"
	pieza.collision_layer = 1
	pieza.collision_mask = 0
	pieza.monitoring = false
	pieza.add_to_group("peso")
	var forma := BoxShape3D.new()
	forma.size = tamano
	var colision := CollisionShape3D.new()
	colision.shape = forma
	pieza.add_child(colision)
	# 18/11 (Pablo: «8 facetada»): la losa de RockForm (`TierraToy.MALLA_PLATAFORMA`), UNA POR CASILLA y cada una girada un cuarto de vuelta más que la
	# anterior, en vez de una sola losa estirada a todo el tramo (un puente de 4 casillas la deformaba ×4). No trae UV: textura de tierra en triplanar.
	var malla: Mesh = TierraToy.malla_roca(TierraToy.MALLA_PLATAFORMA)
	var material: ShaderMaterial = TierraToy.material_plataforma()
	for i in celdas.size():
		var visual := MeshInstance3D.new()
		visual.mesh = malla
		visual.material_override = material
		var en_pieza: Vector3 = centro_de(celdas[i], base) - centro
		visual.transform = TierraToy.asentar(malla, Basis(Vector3.UP, PI * 0.5 * float(i)), Terreno3D.casilla, tamano.y, Terreno3D.casilla,
			Vector3(en_pieza.x, -tamano.y * 0.5, en_pieza.z))
		pieza.add_child(visual)
	mundo.add_child(pieza)
	pieza.global_position = centro - Vector3.UP * alto * 0.5
	var emergiendo: bool = emerge_s >= 0.0
	pieza.create_tween().tween_property(pieza, "global_position:y", centro.y + alto * 0.5, emerge_s if emerge_s > 0.0 else 0.25)
	if not emergiendo:
		for c in celdas:
			Terreno3D.plataformas_tierra[c] = base + alto
	var entrada: Dictionary = {"celdas": celdas, "nodo": pieza, "alto": alto, "resta": maxf(vida, 1.0) + (maxf(emerge_s, 0.0) if emergiendo else 0.0)}
	if emergiendo:
		entrada["asienta"] = maxf(emerge_s, 0.0)
		entrada["cota"] = base + alto
		entrada["base"] = base
	_plataformas_tierra.append(entrada)

## 7/12/2026 (Pablo): tierra SOLA = PIEDRA ESCUDO que levita y sigue a la jugadora (ver `PiedraTierra`). Una sola viva: si ya había una, esa cae (y golpea en su casilla) y nace la nueva.
## `dir` = hacia donde se apunta (de ahí sale el lado en que flota al nacer); `vida_s` = `persiste` + `permanencia`.
func levantar_piedra_tierra(h: Hechizo, dir: Vector3, vida_s: float) -> PiedraTierra:
	if _piedra_tierra != null and is_instance_valid(_piedra_tierra):
		_piedra_tierra.soltar()
		_piedras_cayendo.append(_piedra_tierra)
	_piedra_tierra = PiedraTierra.crear(self, h, dir, vida_s)
	return _piedra_tierra

## Quita todas las piedras de tierra de golpe, sin que caigan ni golpeen (limpiar una sala de pruebas o un laboratorio). Devuelve cuántas quitó.
func retirar_piedras_tierra() -> int:
	var n: int = 0
	for p in [_piedra_tierra] + _piedras_cayendo:
		if p != null and is_instance_valid(p):
			(p as Node).queue_free()
			n += 1
	_piedra_tierra = null
	_piedras_cayendo.clear()
	return n

## La piedra viva (null si no hay ninguna).
func piedra_tierra() -> PiedraTierra:
	return _piedra_tierra if (_piedra_tierra != null and is_instance_valid(_piedra_tierra)) else null

## La piedra se rompió al caer: ya no es «la» piedra (la que la sustituyó, si la hay, sigue viva).
func piedra_rota(p: PiedraTierra) -> void:
	if _piedra_tierra == p:
		_piedra_tierra = null
	_piedras_cayendo.erase(p)

## ¿Hay una piedra de tierra que contenga este punto? Lo preguntan lo ajeno que vuela (flechas, bolas) igual que `burbuja_contiene` y `guardia_contiene`.
func piedra_contiene(p: Vector3) -> bool:
	var pt: PiedraTierra = piedra_tierra()
	return pt != null and pt.contiene(p)

## ¿Hay una losa levantándose (emergiendo, aún sin pisar) en `c`?
func losa_en_camino(c: Vector2i) -> bool:
	for pl in _plataformas_tierra:
		if (pl as Dictionary).has("asienta") and ((pl as Dictionary)["celdas"] as Array).has(c):
			return true
	return false

func _abrir_ventana_losa(indice: int, h: Hechizo, dir: Vector3) -> void:
	_losa_ventana = {"pagina": indice, "t": VENTANA_LOSA_S, "h": h.copiar(), "dir": dir}

## Monta la losa ya (la llama `pulsar_pagina` con la ventana abierta; también las pruebas). Devuelve false si no se puede (ya hay una, la jugadora no está en suelo…).
func montar_losa() -> bool:
	if _losa_ventana.is_empty() or (losa_montada != null and is_instance_valid(losa_montada)) or jugador == null:
		return false
	var h: Hechizo = _losa_ventana["h"]
	var dir: Vector3 = _losa_ventana["dir"]
	_losa_ventana = {}
	if _tramos.size() > 0:
		var tr: Dictionary = _tramos.back()
		tr["i"] = (tr["pasos"] as Array).size()     # el resto del tramo no sale: lo sustituye la losa
	losa_montada = LosaMontada.crear(self, h, dir)
	return losa_montada != null

func losa_montada_acabada(l: LosaMontada) -> void:
	if losa_montada == l:
		losa_montada = null

func _avanzar_losa_montada(delta: float) -> void:
	if not _losa_ventana.is_empty():
		_losa_ventana["t"] = float(_losa_ventana["t"]) - delta
		if float(_losa_ventana["t"]) <= 0.0:
			_losa_ventana = {}
	if losa_montada != null and is_instance_valid(losa_montada):
		losa_montada.avanzar(delta)

func iniciar_tramo(tramo: Dictionary) -> void:
	_tramos.append(tramo)
	_avanzar_tramos(0.0)                                  # la casilla 0 sale en el mismo instante del lanzamiento

## Hace crecer los tramos con el reloj del juego (el mismo de las caducidades: determinista, lo miden las pruebas). Si una casilla ya no cabe, el resto del tramo se corta.
func _avanzar_tramos(delta: float) -> void:
	for tr in _tramos.duplicate():
		tr["t"] = float(tr["t"]) + delta
		var n: int = (tr["pasos"] as Array).size()
		while int(tr["i"]) < n and float(tr["t"]) + 0.000001 >= float(int(tr["i"])) * GlifoSuelo.TRAMO_PASO_S:
			if GlifoSuelo.paso_tramo(self, tr):
				tr["i"] = int(tr["i"]) + 1
			else:
				PlayLog.event("suelo_tramo_cortado", {"en": int(tr["i"]), "de": n})
				tr["i"] = n
		if int(tr["i"]) >= n:
			GlifoSuelo.fin_tramo(tr)
			_tramos.erase(tr)

## 31/12 · EL SUELO QUE AVANZA (`SueloAvanza`, `GlifoSuelo.SUELO_AVANZA`): los lanzamientos en marcha, con el reloj de las caducidades.
func iniciar_avance(a: SueloAvanza) -> void:
	_avances.append(a)

func avance_acabado(a: SueloAvanza) -> void:
	_avances.erase(a)

## Quita de golpe lo que está en marcha (limpiar una sala de pruebas).
func retirar_avances() -> void:
	for a in _avances.duplicate():
		if is_instance_valid(a):
			(a as SueloAvanza)._acabar()
	_avances.clear()

func _avanzar_avances(delta: float) -> void:
	for a in _avances.duplicate():
		if is_instance_valid(a):
			(a as SueloAvanza).avanzar(delta)
		else:
			_avances.erase(a)

func _avanzar_plataformas_tierra(delta: float) -> void:
	for plataforma in _plataformas_tierra.duplicate():
		if plataforma.has("asienta"):
			plataforma["asienta"] = float(plataforma["asienta"]) - delta
			if float(plataforma["asienta"]) <= 0.0:
				plataforma.erase("asienta")                     # ya subió: se pisa desde ahora y suelta su anillo y sus cascotes
				for c_a in (plataforma["celdas"] as Array):
					Terreno3D.plataformas_tierra[c_a] = float(plataforma["cota"])
					GlifoSuelo.efecto_asentar(self, c_a, float(plataforma["cota"]))
		plataforma["resta"] = float(plataforma["resta"]) - delta
		var resta: float = plataforma["resta"]
		var pieza: Area3D = plataforma["nodo"]
		pieza.visible = resta > AVISO_CADUCA or int(resta * 6.0) % 2 == 0
		if resta <= 0.0:
			_deshacer_plataforma_tierra(plataforma)

func _deshacer_plataforma_tierra(plataforma: Dictionary) -> void:
	var celdas: Array[Vector2i] = plataforma["celdas"]
	for c in celdas:
		Terreno3D.plataformas_tierra.erase(c)
	_plataformas_tierra.erase(plataforma)
	var pj: Jugador3D = jugador as Jugador3D
	if is_instance_valid(pj):
		var c: Vector2i = celda_de(pj.position)
		if celdas.has(c) and (Terreno3D.es_vacio(c) or es_agua(c) or Terreno3D.es_hueco_cauce(c)):
			pj.caer_de_plataforma(c, celdas[0])
	var pieza: Area3D = plataforma["nodo"]
	pieza.visible = true
	pieza.remove_from_group("peso")
	pieza.set_deferred("monitorable", false)
	var tw: Tween = pieza.create_tween()
	tw.tween_property(pieza, "position:y", pieza.position.y - float(plataforma.get("alto", ALTO_PLATAFORMA_TIERRA)), 0.2)       # baja lo que subió
	tw.tween_callback(pieza.queue_free)

func anotar_puas_tierra(celdas: Array, dura_s: float) -> void:
	var hasta: int = Engine.get_physics_frames() + int(ceil(maxf(dura_s, PUAS_PESAN_MIN_S) * float(Engine.physics_ticks_per_second)))
	for c in celdas:
		_puas_tierra[c as Vector2i] = hasta

func hay_tierra_en(c: Vector2i) -> bool:
	if Terreno3D.plataformas_tierra.has(c):
		return true
	if _puas_tierra.has(c):
		if int(_puas_tierra[c]) >= Engine.get_physics_frames():
			return true
		_puas_tierra.erase(c)
	for b in _bloques:
		if (b["celda"] as Vector2i) == c and int(b["niveles"]) > 0 and String(b.get("elemento", "tierra")) == "tierra":
			return true
	for s in suelos_vivos():
		if (s as GlifoSuelo).celda == c and (s as GlifoSuelo).elemento == "tierra":
			return true
	for s in _solideces_v2:
		if is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and (s as SolidezV2).elemento == "tierra" and (s as SolidezV2).celdas.has(c):
			return true
	return false

## Un bloque de tierra en la casilla. Se apila hasta MAX_TIERRA_APILADA, caduca a los 25 s y hay un tope de
## MAX_NIVELES_TIERRA vivos a la vez (el más viejo se deshace antes). No se construye sobre agua, sobre algo
## sólido ni encima de alguien.
## `opc` (R2, solo lo pasa la materia V2; vacío = como siempre): resta (s que dura), color, apilar (bloques máx. en la casilla), v2 (no cuenta para
## el tope FIFO de MAX_NIVELES_TIERRA: un volumen entero no debe borrar la tierra que ya había).
## 27/12/2026 (MS-1044): sobre_cornisa (bool, lo pone la materia V2 con Posición) deja construir encima de una cornisa; la entrada guarda en `base` los niveles permanentes sobre los que se apoya.
func construir_tierra(c: Vector2i, dibujar: bool = true, opc: Dictionary = {}) -> bool:
	var sobre_cornisa: bool = bool(opc.get("sobre_cornisa", false))
	if puede_construir_en(c, 1, false, sobre_cornisa) != "":
		return false
	var base: int = int(Terreno3D.permanentes.get(c, 0)) if sobre_cornisa else 0      # 27/12/2026 (MS-1044)
	var entrada: Dictionary = {}
	for b in _bloques:
		if (b["celda"] as Vector2i) == c:
			entrada = b
	if entrada.is_empty():
		entrada = {"celda": c, "niveles": 0, "nodos": [], "resta": float(opc.get("resta", DURACION_TIERRA)), "v2": bool(opc.get("v2", false)), "elemento": String(opc.get("elemento", "tierra")), "base": base}      # 27/12/2026 (MS-1044): `base`
		_bloques.append(entrada)
	elif int(entrada["niveles"]) >= int(opc.get("apilar", MAX_TIERRA_APILADA)):
		entrada["resta"] = float(opc.get("resta", DURACION_TIERRA))
		return false
	entrada["niveles"] = int(entrada["niveles"]) + 1
	entrada["resta"] = float(opc.get("resta", DURACION_TIERRA))
	var n: int = int(entrada["niveles"])
	# 31/10 (REV 01 del checklist, Pablo: «el hielo está mezclado con tierra»): el hielo sólido usaba este mismo bloque y se vestía con las facetas de VfxTierra. Con `opc.elemento` = «hielo»
	# se llama BloqueHielo, no se viste de tierra y la caja lleva un material de hielo (translúcido, liso y brillante). La colisión, la altura y la duración no cambian.
	var es_hielo: bool = String(opc.get("elemento", "")) == "hielo"
	var bloque := Area3D.new()              # Area3D: así la placa de peso (grupo "peso") lo nota
	bloque.name = "BloqueHielo" if es_hielo else "BloqueTierra"
	bloque.collision_layer = 1
	bloque.collision_mask = 0
	bloque.monitoring = false
	bloque.add_to_group("peso")
	if es_hielo:
		bloque.add_to_group("bloque_hielo")       # su malla ya remata la arista; no lleva falda ni labio de tierra
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(Terreno3D.casilla * 0.8, Terreno3D.ALTO_NIVEL * 0.9, Terreno3D.casilla * 0.8)
	cs.shape = forma
	bloque.add_child(cs)
	var caja := BoxMesh.new()
	caja.size = Vector3(Terreno3D.casilla * 0.94, Terreno3D.ALTO_NIVEL, Terreno3D.casilla * 0.94) * (opc.get("escala", Vector3.ONE) as Vector3)   # 29/10: el perfil del volumen (HechizoVivo.perfil_solido); solo el dibujo
	var desplaza: Vector3 = opc.get("desplaza", Vector3.ZERO)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = opc.get("color", Color(0.5, 0.37, 0.24))
	mat.roughness = 1.0
	if es_hielo:
		mat.albedo_color = Color(0.72, 0.9, 1.0, 0.72)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.08
		mat.metallic_specular = 0.9
		mat.rim_enabled = true
		mat.rim = 0.6
	caja.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = caja
	mi.position = desplaza
	# 6/11 (entrada 422, Pablo): con el TierraToy encendido (`VfxToyJuego.usa_toy("tierra")`) el toy es la ÚNICA representación de la tierra: ni caja ni vestido (el bloque queda solo colisión). El hielo no cambia.
	var toy_tierra: bool = not es_hielo and VfxToyJuego.usa_toy("tierra")
	var facetado: bool = dibujar and VfxTierra.vestir_bloques and not es_hielo and not toy_tierra       # 21/10: GANCHO de dibujo (VFX de tierra): 4 trozos facetados que emergen en vez de la caja (no al hielo)
	mi.visible = dibujar and not facetado and not toy_tierra   # con el anillo de tierra dibujado encima, el bloque es solo colisión
	bloque.add_child(mi)
	# 27/12/2026 (MS-1044): la altura del nodo cuenta la cornisa sobre la que se apoya (`base`).
	var centro: Vector3 = centro_de(c, Terreno3D.alto_suelo + Terreno3D.ALTO_NIVEL * (float(int(entrada.get("base", 0)) + n) - 0.5))
	bloque.position = centro - Vector3(0, Terreno3D.ALTO_NIVEL * 0.6, 0)
	mundo.add_child(bloque)
	if bool(opc.get("sfx_persistencia", false)):
		SonidoPersistencia3D.registrar(bloque, String(opc.get("elemento", "tierra")), opc.get("sfx_linaje") as Object)
	if facetado:
		VfxTierra.vestir_bloque(bloque, caja.size, Vector3(centro.x, centro.y - Terreno3D.ALTO_NIVEL * 0.5, centro.z), desplaza)      # solo dibujo: la colisión de arriba no cambia
	(entrada["nodos"] as Array).append(bloque)
	var tw: Tween = bloque.create_tween()
	tw.tween_property(bloque, "position", centro, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_recalcular(c)
	_aplicar_tope_tierra()
	return true

## ᛒ suelo (18/11): apunta lo recién plantado (GlifoSuelo) y retira el más antiguo si ya hay `GlifoSuelo.MAX_VIVOS` (el suelo se mantiene legible: nunca una alfombra de trampas).
func registrar_suelo(s: GlifoSuelo) -> void:
	_suelos.append(s)
	# 28/11: las capas de un mismo TRAMO (tierra + suelo + flecha, `grupo` ≠ 0) cuentan como UN solo suelo para el tope
	while _suelos_contados() > GlifoSuelo.MAX_VIVOS:
		var viejo: GlifoSuelo = _suelos.pop_front()
		if is_instance_valid(viejo):
			var g: int = viejo.grupo
			viejo.retirar("desalojado")
			if g != 0:
				for otro in _suelos.duplicate():
					if is_instance_valid(otro) and (otro as GlifoSuelo).grupo == g:
						(otro as GlifoSuelo).retirar("desalojado")
						_suelos.erase(otro)

## Cuántos suelos cuentan para `GlifoSuelo.MAX_VIVOS`: cada suelo suelto, y cada tramo como uno.
func _suelos_contados() -> int:
	var grupos: Dictionary = {}
	var sueltos: int = 0
	for s in _suelos:
		if not is_instance_valid(s):
			continue
		var g: int = (s as GlifoSuelo).grupo
		if g == 0:
			sueltos += 1
		else:
			grupos[g] = true
	return sueltos + grupos.size()

## Lo plantado que sigue en pie (ni gastado, ni caducado, ni retirado).
func suelos_vivos() -> Array:
	var vivos: Array = []
	for s in _suelos:
		if is_instance_valid(s) and (s as GlifoSuelo).activo:
			vivos.append(s)
	return vivos

func _avanzar_suelos(delta: float) -> void:
	if _suelos.is_empty():
		return
	for s in _suelos.duplicate():
		if is_instance_valid(s) and (s as GlifoSuelo).activo:
			(s as GlifoSuelo).avanzar(delta)
	_suelos = _suelos.filter(func(s: Variant) -> bool: return is_instance_valid(s) and (s as GlifoSuelo).activo)

## ᛒ suelo, hielo sobre agua: el hielo de agua de esta casilla pasa a la lista de lo helado por un hechizo, para que al soltarse use el camino de siempre (`_derretir`: vapor, placa, agua que vuelve a bloquear).
func registrar_hielo_agua(c: Vector2i) -> void:
	if not _hielo.has(c):
		_hielo[c] = {"agua": true}

func _niveles_de_tierra() -> int:
	var n: int = 0
	for b in _bloques:
		if not bool(b.get("v2", false)):
			n += int(b["niveles"])
	return n

## El tope: si hay más de MAX_NIVELES_TIERRA bloques vivos, se deshace la entrada más antigua entera.
func _aplicar_tope_tierra() -> void:
	while _niveles_de_tierra() > MAX_NIVELES_TIERRA and _bloques.size() > 1:
		var peor: Dictionary = {}
		for b in _bloques:
			if bool(b.get("v2", false)):
				continue                            # los volúmenes V2 no entran en el FIFO (ver construir_tierra)
			if peor.is_empty() or float(b["resta"]) < float(peor["resta"]):
				peor = b
		if peor.is_empty():
			break
		_deshacer_bloque(peor)

func _deshacer_bloque(b: Dictionary) -> void:
	for n in (b["nodos"] as Array):
		if is_instance_valid(n):
			SonidoPersistencia3D.retirar(n as Node3D, true)
			var mi: Node3D = n as Node3D
			var tw: Tween = mi.create_tween()
			tw.tween_property(mi, "scale", Vector3(1.0, 0.02, 1.0), 0.2)
			tw.tween_callback(mi.queue_free)
	_bloques.erase(b)
	_recalcular(b["celda"] as Vector2i)
	tierra_deshecha.emit(b["celda"] as Vector2i)

## alturas[c] = lo más alto entre lo permanente, la tierra y las columnas de esa casilla.
## 27/12/2026 (MS-1044): cada bloque cuenta su `base` (la cornisa en la que se apoya). `alturas_temporales` guarda los niveles PROPIOS de la tierra, sin la base (así el dibujo saca la cota del suelo real).
func _recalcular(c: Vector2i) -> void:
	var n: int = int(Terreno3D.permanentes.get(c, 0))
	var n_tierra: int = 0                   # 6/11 (422): lo que debe a la tierra temporal (bloques de tierra, no de hielo, y columnas): solo lo lee el dibujo
	var tope_tierra: int = 0                # 27/12/2026 (MS-1044): la cota más alta de la tierra (con su base)
	for b in _bloques:
		if (b["celda"] as Vector2i) == c:
			var cota: int = int(b.get("base", 0)) + int(b["niveles"])
			n = maxi(n, cota)
			if String(b.get("elemento", "tierra")) != "hielo":
				n_tierra = maxi(n_tierra, int(b["niveles"]))
				tope_tierra = maxi(tope_tierra, cota)
	for k in _columnas:
		if (k["celda"] as Vector2i) == c:
			n = maxi(n, int(k["niveles"]))
			n_tierra = maxi(n_tierra, int(k["niveles"]))
			tope_tierra = maxi(tope_tierra, int(k["niveles"]))
	if n <= 0:
		Terreno3D.alturas.erase(c)
	else:
		Terreno3D.alturas[c] = n
	if n_tierra > 0 and tope_tierra >= n:
		Terreno3D.alturas_temporales[c] = n_tierra
	else:
		Terreno3D.alturas_temporales.erase(c)
	if Terreno3D.agua_sim != null:
		Terreno3D.agua_sim.refrescar_casilla(c)        # 11.4: la tierra levantada hace de presa; al caducar, el agua pasa


## =====================================================================================================
##  Lo que caduca: tierra (25 s), columnas e hielo (20 s) (4.1c)
## =====================================================================================================

func _avanzar_caducidades(delta: float) -> void:
	_avanzar_tramos(delta)
	_avanzar_losa_montada(delta)
	_avanzar_avances(delta)             # antes que las plataformas: la losa que se queda se asienta en este mismo paso
	_avanzar_plataformas_tierra(delta)
	if _piedra_tierra != null and is_instance_valid(_piedra_tierra):
		_piedra_tierra.avanzar(delta)
		if _piedra_tierra != null and is_instance_valid(_piedra_tierra) and _piedra_tierra.estado != PiedraTierra.Estado.SIGUE:
			_piedras_cayendo.append(_piedra_tierra)             # se le acabó el tiempo: sigue cayendo, pero ya no es «la» piedra
			_piedra_tierra = null
	else:
		_piedra_tierra = null
	for p in _piedras_cayendo.duplicate():
		if is_instance_valid(p):
			(p as PiedraTierra).avanzar(delta)
		else:
			_piedras_cayendo.erase(p)
	_avanzar_suelos(delta)
	for b in _bloques.duplicate():
		b["resta"] = float(b["resta"]) - delta
		var aviso: bool = float(b["resta"]) < AVISO_CADUCA
		for n in (b["nodos"] as Array):
			if is_instance_valid(n):
				(n as Node3D).visible = not aviso or int(float(b["resta"]) * 6.0) % 2 == 0
		if float(b["resta"]) <= 0.0:
			_deshacer_bloque(b)
	for k in _columnas.duplicate():
		k["resta"] = float(k["resta"]) - delta
		if float(k["resta"]) <= 0.0:
			if is_instance_valid(k["nodo"]):
				(k["nodo"] as Node).queue_free()
			_columnas.erase(k)
			_recalcular(k["celda"] as Vector2i)
	# C2 (3/11): el Lanzador YA NO CUENTA el tiempo del hielo. El de suelo caduca en `EstadosSuelo3D` (`caducado` → `_al_caducar_estado`); el de agua, en `AguaSim3D` (`tomar_caducado`).
	_t_hielo += delta
	if _t_hielo >= 0.25:
		_t_hielo = 0.0
		for c in _hielo.keys():
			var e: Dictionary = _hielo[c]
			if not _casilla_helada(c as Vector2i):
				_hielo.erase(c)               # ya no está helada: o la fundió el fuego, o (hielo de agua) se le acabó el tiempo a la simulación
				if bool(e["agua"]) and Terreno3D.agua_sim != null and Terreno3D.agua_sim.tomar_caducado(c as Vector2i):
					_derretir(c as Vector2i, true)
				continue
			if hielo_permanente.has(c):
				# no caduca: se le quita la caducidad al estado (idempotente). El hielo de agua no la lleva (lo cuenta la simulación, que tampoco lo respeta: como siempre).
				Terreno3D.estados.poner(c as Vector2i, EstadosSuelo3D.HELADA, true, Terreno3D.estados.intensidad(c as Vector2i, EstadosSuelo3D.HELADA), 0.0)

func _casilla_helada(c: Vector2i) -> bool:
	return en_mapa(c) and Terreno3D.helada(c)      # B2: el estado oficial; la maqueta ya no tiene imagen propia

## Cada impacto de hielo o de agua puede haber helado una casilla: si es así, se apunta cuándo se deshace.
## Va DESPUÉS del manejador de PruebaTest2 (se conecta más tarde), así que el estado ya está escrito.
func al_impactar(elemento: String, punto: Vector3, factor := 1.0) -> void:
	# 11.4: el agua de la simulación Y (21/10) el estado del suelo (mojada, helada, quemada), con la misma regla que la maqueta acaba de pintar.
	# `aplicar_accion` es el único punto: ningún hechizo escribe estados por su cuenta.
	var accion := AccionElemental.nueva(elemento, punto)
	accion.factor_sintesis = factor
	if elemento=="viento" and is_instance_valid(jugador):
		accion.direccion = punto-jugador.position
	Mundo3D.aplicar_accion(accion)
	if elemento != "hielo" and elemento != "agua":
		return
	var c: Vector2i = celda_de(punto)
	if not en_mapa(c) or not _casilla_helada(c):
		return
	if _hielo.has(c):
		return                              # el hielo se aplica una vez: otro hielo encima NO renueva los 20 s (Pablo, 12/10)
	_hielo[c] = {"agua": letra_de(c) == "~"}
	if not Terreno3D.estados.caducado.is_connected(_al_caducar_estado):
		Terreno3D.estados.caducado.connect(_al_caducar_estado)
	PlayLog.event("hielo", {"celda": [c.x, c.y], "agua": letra_de(c) == "~"})

## C2 (3/11): al caducar la `helada` de una casilla de SUELO (el reloj oficial, `EstadosSuelo3D`), se sueltan el vapor y lo demás. La casilla ya quedó mojada (`AL_CADUCAR`).
## El fuego que funde el hielo NO pasa por aquí (quita la helada sin caducarla). El hielo de agua tampoco: lo cuenta la simulación (ver el bucle de `_process`).
func _al_caducar_estado(c: Vector2i, estado: String) -> void:
	if estado != EstadosSuelo3D.HELADA or not _hielo.has(c):
		return
	var e: Dictionary = _hielo[c]
	_hielo.erase(c)
	_derretir(c, bool(e["agua"]))

## El hielo se deshace: el agua vuelve a ser agua (y se vuelve a bloquear para quien camina) y el suelo
## neutro se queda mojado. Quien estuviera encima cae al agua (Jugador3D lo ve solo).
func _derretir(c: Vector2i, era_agua: bool) -> void:
	if Terreno3D.agua_sim != null:
		Terreno3D.agua_sim.helar_casilla(c, false)     # 11.4: el agua vuelve a correr
	if era_agua:
		Terreno3D.poner_helada(c, false)
		bloquear_celda(c)
	else:
		ReaccionesSuelo3D.derretir(c)      # el estado del suelo: sin escarcha y mojada (el suelo lo dibuja leyendo ese estado)
	if mundo != null and mundo.has_method("quitar_placa_hielo"):
		mundo.call("quitar_placa_hielo", c)      # 11.16: sin hielo no hay placa (antes lo hacía el canal B de la imagen de la maqueta)
	if fx != null:
		fx.vapor(centro_de(c, Terreno3D.alto_agua if era_agua else Terreno3D.alto_suelo))
	PlayLog.event("hielo_deshecho", {"celda": [c.x, c.y]})

func marcas_de_hielo() -> int:
	return _hielo.size()

func bloques_de_tierra() -> int:
	return _niveles_de_tierra()


## =====================================================================================================
##  Deshacer y vaciar: los huecos se liberan con el libro
## =====================================================================================================

func clear_sequence() -> void:
	super.clear_sequence()

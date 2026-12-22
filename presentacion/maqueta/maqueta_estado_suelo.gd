# Maqueta (prueba_test2), capa 10 de 12: estado del suelo (pisado, quemado, mojado), impactos de hechizos, hierba que arde y se apaga, avance del estado.
extends "res://presentacion/maqueta/maqueta_personajes_hierba.gd"

## Lo que se VE de «quemado» en una casilla (0..1): el círculo que crece mientras la hierba arde, y 1 en la ceniza y en la hierba segada (el suelo
## queda oscurecido). Es el AVANCE visual del estado oficial (`EstadosSuelo3D.poner_avance`): no es un hecho, la casilla solo pasa a `quemada` para
## los puzles pasada la mitad (`ReaccionesSuelo3D.sincronizar_hierba`). Mojado y helado no pasan por aquí: son hechos y los escribe el estado.
func _poner_quemado(c: Vector2i, valor: float) -> void:
	if not _en_mapa(c):
		return
	Terreno3D.estados.poner_avance(c, EstadosSuelo3D.QUEMADA, valor)

## Suma `cantidad` a lo pisado de la casilla y las de alrededor (radio en casillas), saturando a 1.
## Las esquinas del cuadrado reciben la mitad: la marca queda redondeada.
func marcar_pisado(c: Vector2i, cantidad: float, radio: int = 0) -> void:
	for y in range(c.y - radio, c.y + radio + 1):
		for x in range(c.x - radio, c.x + radio + 1):
			var q := Vector2i(x, y)
			if not _en_mapa(q) or x < 0 or y < 0 or x >= _img_pisado.get_width() or y >= _img_pisado.get_height():
				continue
			var k: float = cantidad * (0.5 if absi(x - c.x) + absi(y - c.y) > radio else 1.0)
			var v: float = clampf(_img_pisado.get_pixel(x, y).r + k, 0.0, 1.0)
			_img_pisado.set_pixel(x, y, Color(v, 0.0, 0.0, 1.0))
			if v > 0.0:
				_pisadas[q] = true
	_pisado_sucio = true

## 16/12: todo hechizo que llega al suelo (proyectil, flecha, toque o forma), antes de aplicarlo. Lo escucha el acabado de bosque (V15).
signal impacto_suelo(elemento: String, punto: Vector3)

## Qué deja cada hechizo en el suelo, según el tipo de casilla. Un impacto toca UNA casilla (radio 0 como en el 2D).
func _al_impactar(elemento: String, punto: Vector3) -> void:
	if _precalentando:
		return
	impacto_suelo.emit(elemento, punto)
	_golpear_objetos(elemento, punto)
	var c: Vector2i = _celda_de(punto)
	if not _en_mapa(c):
		return
	if elemento == "agua" or elemento == "hielo":
		_apagar_area(c, punto, elemento == "hielo")
	if _es_agua(_letra(c)):
		_impacto_en_agua(elemento, c)
	elif _es_hierba(c):
		_impacto_en_hierba(elemento, c)
	elif not _bloqueadas.has(c):
		_impacto_en_suelo(elemento, c)
	if elemento == "viento":
		marcar_pisado(c, 1.0, 2)      # tumba la hierba en un radio grande: solo aspecto (§5)

## Suelo neutro (§1.1, §4.1): SECO → MOJADO → HELADO. El fuego deshace un escalón y no quema.
## B2: la regla es `EstadosSuelo3D.TRANSICIONES` y quien la aplica es `Mundo3D.aplicar_accion` desde `Lanzador3D.al_impactar` (el juego). La maqueta
## suelta (sin Lanzador: Test 2, capturas) la aplica ella misma aquí, UNA vez, para que el suelo se moje igualmente. En los dos casos el suelo solo
## se DIBUJA leyendo el estado; aquí lo único propio es el vapor del charco que se seca (se decide con el estado de ANTES del impacto).
func _impacto_en_suelo(elemento: String, c: Vector2i) -> void:
	var accion: String = String(ReaccionesSuelo3D.ACCION_DE.get(elemento, ""))
	if accion == "":
		return                    # rayo (descarga: lo hace el VFX), tierra y viento: no cambian canales del suelo.
	var e: EstadosSuelo3D = Terreno3D.estados
	if elemento == "fuego" and e.tiene(c, EstadosSuelo3D.MOJADA) and not e.tiene(c, EstadosSuelo3D.HELADA):
		VfxReaccion3D.vapor(_fx, _centro_celda(c, ALTO))      # el charco se seca con vapor (el hielo, en cambio, pasa a charco sin vapor)
	if not _juego_aplica_estado():
		e.aplicar(c, accion)

## ¿Hay un Lanzador que aplica los estados del suelo (`Mundo3D.aplicar_accion`) en cada impacto? Si no, la maqueta lo hace ella (ver `_impacto_en_suelo`).
func _juego_aplica_estado() -> bool:
	return Lanzador3D.mundo_s == self or get_node_or_null("Lanzador3D") != null

## Agua (§1.5): el agua helada se puede pisar. El hielo dura (20 s con la simulación) y el fuego lo funde; la placa se quita al soltarse.
func _impacto_en_agua(elemento: String, c: Vector2i) -> void:
	match elemento:
		"hielo":
			if not Terreno3D.helada(c):
				Terreno3D.poner_helada(c, true)      # el hecho vive en Mundo3D.estados; el agua y el suelo lo dibujan leyéndolo
				_liberar(c)
				if not agua_fisica:
					_poner_placa_hielo(c)      # con agua física el hielo lo dibuja AguaRender3D desde la simulación (11.14)
		"fuego":
			VfxReaccion3D.vapor(_fx, _centro_celda(c, ALTO_AGUA))      # hierve; el hielo no se derrite

## El Mundo3D avisa de que algo cambió en una casilla. Aquí solo se redibuja: el dato ya lo tiene el mundo.
## «hielo»: el suelo y el agua ya dibujan el hielo leyendo el estado; aquí solo se quita la placa cuando la casilla deja de estar helada (11.16: sin
## hielo no hay placa; antes se quedaba para siempre aunque el agua volviera), lo deshiele quien sea (esta maqueta o el Juego). Idempotente.
## 14.2 · P3 (rastrojo). El Juego emite `EstadosSuelo3D.cambio(c, "segada", si)`; la maqueta dibuja el rastrojo y deja la hierba de la casilla
## encogida (avance de «quemado» a 1, el mismo canal R). `quemada` = que antes de segarse ardió (mata carbonizada en vez de cortada); si no se dice, se
## mira el quemado de la casilla. Pública para que el Juego la pueda llamar directamente si prefiere no pasar por el estado.
func marcar_segada(c: Vector2i, si: bool, quemada: bool = false) -> void:
	if _rastrojo == null or not _en_mapa(c):
		return
	if si:
		var e: EstadosSuelo3D = Terreno3D.estados
		var ardio: bool = quemada or e.avance(c, EstadosSuelo3D.QUEMADA) >= 0.5 or e.tiene(c, EstadosSuelo3D.QUEMADA)
		var y: float = ALTO
		if Terreno3D.datos_propios:
			y = Terreno3D.alto_suelo + float(Terreno3D.altura_en(c)) * Terreno3D.ALTO_NIVEL
		_rastrojo.poner(c, y, Rastrojo3D.TIPO_QUEMADO if ardio else Rastrojo3D.TIPO_CORTADO)
		_poner_quemado(c, 1.0)
		if _hierba != null:
			_hierba.set_crecida(c, 0.0)
	else:
		_rastrojo.quitar(c)
		if not _hf.has(c):
			_poner_quemado(c, 0.0)

func _al_cambiar_estado_suelo(c: Vector2i, estado: String, si: bool) -> void:
	if estado == "segada":
		marcar_segada(c, si)

func _al_cambiar_material(c: Vector2i, material: String) -> void:
	if material == "hierba":
		germinar_hierba(c)

## 6/11 (arte del entorno, pendiente de R1): la naturaleza germinó la casilla (`EstadosSuelo3D.poner_material(c, "hierba")`). La maqueta la da por hierba (`_germinadas`: `_tipo_suelo` y `_es_hierba`, o sea
## el autómata del fuego, `prever_hierba` y `_hf`, la ven), repinta su pixel del mapa de tipos (el suelo pasa a verde), y pide a la hierba 3D que rehaga el bloque para que salgan las briznas.
## No añade entrada a `_hf`: sin entrada es hierba FINA, que es lo que debe ser (brota alta solo si la naturaleza cae luego sobre ella). En agua no hace nada.
func germinar_hierba(c: Vector2i) -> void:
	if not _en_mapa(c) or _es_agua(_letra(c)) or _letra(c) == "#":
		return                  # ni agua ni pared (los muros de árboles `#` no son suelo que germine)
	_germinadas[c] = true
	var tipo: Color = Color(0.0, 1.0, 0.0, 0.0) if (ORILLA_SIEMPRE and _junto_a_agua(c)) else Color(1.0, 0.0, 0.0, 0.0)
	if _img_mapa != null and c.x < _img_mapa.get_width() and c.y < _img_mapa.get_height():
		_img_mapa.set_pixelv(c, tipo)
		if _tex_mapa != null:
			_tex_mapa.update(_img_mapa)
		if _contacto_img != null:
			_pintar_contacto(c)
			_contacto_tex.update(_contacto_img)
	if _img_zona_v != null and c.x < _img_zona_v.get_width() and c.y < _img_zona_v.get_height():
		_img_zona_v.set_pixelv(c, Color(1.0, 0.0, 0.0, 0.0))
	if _hierba != null and is_instance_valid(_hierba):
		_hierba.rehacer_bloque_en(Vector3((float(c.x) + 0.5) * S, 0.0, (float(c.y) + 0.5) * S))

func _al_cambiar_casilla(c: Vector2i, que: String) -> void:
	if que == "hielo" and _en_mapa(c) and not Terreno3D.helada(c):
		quitar_placa_hielo(c)

## M3 (13/10): el mundo avisa de DÓNDE y de QUÉ pasó con `impacto`; aquí se decide cómo se pinta. Hoy el Lanzador pinta el vapor y
## el hielo que crece llamando a `get("_fx")` / `get("_agua_render")` sobre esta maqueta (campos privados, ARQUITECTURA_MODULAR §5).
## Para que pueda dejar de hacerlo, escucho dos avisos: «vapor» (se evaporó agua o se fundió hielo) y «hielo_desde» (va a helarse
## desde ese punto: el render hace crecer el hielo). Los demás elementos los sigue pintando el hechizo; no se duplica nada.
func _al_impacto_mundo(punto: Vector3, elemento: String, _radio: float) -> void:
	match elemento:
		"vapor":
			if _fx != null:
				VfxReaccion3D.vapor(_fx, punto)
		"hielo_desde":
			if _agua_render != null and _agua_render.has_method("hielo_desde"):
				_agua_render.hielo_desde(punto)

const CAPACIDAD_EVAPORAR := 0.62

const SECADO_POR_SEGUNDO := 0.34

var _calor_pendiente: Dictionary = {}

func humedad_hierba(c: Vector2i) -> float:
	if float(_mojada.get(c, 0.0)) <= _reloj_hierba:
		return 0.0
	return _hierba.humedad_actual(c) if is_instance_valid(_hierba) else 1.0

func hierba_empapada(p: Vector3) -> bool:
	return humedad_hierba(_celda_de(p)) >= CAPACIDAD_EVAPORAR

func _calentar_hierba(c: Vector2i, punto: Vector3, grado: float) -> void:
	if _calor_pendiente.has(c) or not is_instance_valid(_hierba) or _hierba.con_escarcha(c):
		return
	var pie := punto + Vector3.UP * 0.15
	var prende := grado < CAPACIDAD_EVAPORAR
	_calor_pendiente[c] = {"grado": grado, "t": 0.0, "pie": pie, "prende": prende}
	if CalidadPresentacion.permite("vapor"):
		var nube := ARTE_ENTORNO.vapor_emisor(_fx, pie, 0.38 + grado * 0.65, false, 0.22 + grado * 0.11)
		nube.speed_scale = 1.5
	if prende:
		FrenteFuego.brasas(_fx, pie)
	else:
		VfxPuzle3D._emisor(_fx, pie, "gota", 12, 0.52, 0.049, 1.9, {"color": Color(0.74,0.87,0.91,0.77), "gravedad": -5.8, "abanico": 67.0, "radio_emision": 0.16})

func _evaporar_hierba(dt: float) -> void:
	for c: Vector2i in _calor_pendiente.keys():
		var d: Dictionary = _calor_pendiente[c]
		if not is_instance_valid(_hierba) or not _es_hierba(c) or _hierba.con_escarcha(c):
			_calor_pendiente.erase(c)
			continue
		var previo: float = d.t
		var t := previo + dt
		d.t = t
		if d.prende:
			for pulso: float in [0.4, 0.83, 1.2]:
				if previo < pulso and t >= pulso:
					FrenteFuego.brasas(_fx, d.pie)
		elif previo < 0.33 and t >= 0.33 and CalidadPresentacion.permite("vapor"):
			var nube := ARTE_ENTORNO.vapor_emisor(_fx, d.pie + Vector3(0.16,0.02,-0.1), 0.7, false, 0.31)
			nube.speed_scale = 1.34
		var evaporada := minf(t * SECADO_POR_SEGUNDO, CAPACIDAD_EVAPORAR)
		_hierba.limitar_humedad(c, maxf(0.0, float(d.grado) - evaporada))
		if evaporada < minf(float(d.grado), CAPACIDAD_EVAPORAR):
			continue
		_calor_pendiente.erase(c)
		if d.prende:
			_mojada.erase(c)
			Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, false)
			if prever_hierba("fuego", c) == "prende":
				_poner_fase(c, Fase.PRENDIENDO)
				if is_instance_valid(_frente_fuego):
					_frente_fuego.inicio_bola(c)

## Hierba (§1.2, §4.2). Sin entrada en _hf = FINA.
## El proyectil ya ha aplicado su materia. El agua simulada no marca la hierba por sí sola.
func contacto_arbusto(punto: Vector3, celdas: Array) -> Dictionary:
	if _precalentando or celdas.is_empty():
		return {}
	return ArbustoAgua.contacto(self, punto, celdas)

func impacto_arbusto_agua(punto: Vector3, blanco: Dictionary = {}) -> void:
	if not _precalentando:
		ArbustoAgua.impacto(self, punto, blanco)

func impacto_bola_hierba(h: Hechizo, punto: Vector3) -> void:
	var c := _celda_de(punto)
	if _precalentando or not _en_mapa(c) or not _es_hierba(c):
		return
	if h.elemento == "agua":
		_al_impactar("agua", punto)
	elif h.elemento == "fuego" and h.glifos == {"flecha": 1} and h.semiejes.is_equal_approx(Vector3.ONE * Sigils.RADIO_BASE_V2):
		var grado := humedad_hierba(c)
		if grado > 0.0:
			_calentar_hierba(c, punto, grado)
			return
		# El plasma ya ha prendido la casilla. No reiniciar un fuego anterior.
		var d: Dictionary = _hf.get(c, {})
		if d.get("fase") == Fase.PRENDIENDO and d["t"] == 0.0 and is_instance_valid(d.get("fx")):
			_frente_fuego.inicio_bola(c)

func _impacto_en_hierba(elemento: String, c: Vector2i) -> void:
	match prever_hierba(elemento, c):
		"prende":
			_poner_fase(c, Fase.PRENDIENDO)
		"arde":
			_poner_fase(c, Fase.ARDIENDO)
		"brota":
			_hf[c] = {"fase": Fase.CRECIDA, "t": 0.0, "v": 0.0, "fx": null}     # brota (y pasa a bloquear)
		"apaga":
			_apagar(c)                                                          # FINA, R = 0 (rebrota)
		"abanica":
			_abanicar(c)

## 28/10 · A2 (previsión): qué le haría este elemento a la hierba de la casilla `c`, sin tocarla: «prende» (fuego sobre hierba que no está mojada ni ardiendo, con hueco para otra
## llama), «arde» (rayo), «brota» (agua o hielo sobre hierba corta), «apaga» (agua o hielo sobre la que arde), «abanica» (el viento aviva la que arde) o «» (nada). Es la regla de
## `_impacto_en_hierba`, que la ejecuta; la previsión del indicador (`ReaccionesSuelo3D.prever`) la consulta por aquí.
func prever_hierba(elemento: String, c: Vector2i) -> String:
	var f: int = int((_hf[c] as Dictionary)["fase"]) if _hf.has(c) else 0
	match elemento:
		"fuego", "magma":
			# R1 (6/11): la magma prende la hierba como el fuego (misma regla; `Terreno3D.estados.puede_prender` ya lo permite por material).
			if (f == 0 or f == Fase.CRECIDA) and _puede_prender(c):
				return "prende"
		"naturaleza":
			if f == 0:
				return "brota"          # R1: lo mismo que el agua sobre hierba corta; si ya arde o está crecida, nada
		"rayo":
			if f == 0 or f == Fase.CRECIDA or f == Fase.PRENDIENDO:
				return "arde"
		"agua", "hielo":
			if f == 0:
				return "brota"
			if f == Fase.PRENDIENDO or f == Fase.ARDIENDO or f == Fase.CENIZAS:
				return "apaga"
		"viento":
			if f == Fase.ARDIENDO:
				return "abanica"
	return ""

## ¿Puede empezar a prender la hierba de `c`? No si ya hay MAX_ARDIENDO casillas encendidas (una GPU integrada no lo aguanta) ni si está mojada (si no, el fuego vecino la reenciende al instante).
func _puede_prender(c: Vector2i) -> bool:
	if not Terreno3D.estados.puede_prender(c):
		return false                            # B4: la tabla elemento × material (`REACCION_MATERIAL`): la hierba y la madera prenden; roca, tierra, arena y agua no
	var ardiendo: int = 0
	for k in _hf:
		var fk: int = int((_hf[k] as Dictionary)["fase"])
		if fk == Fase.PRENDIENDO or fk == Fase.ARDIENDO:
			ardiendo += 1
	if ardiendo >= MAX_ARDIENDO:
		return false
	return float(_mojada.get(c, 0.0)) <= _reloj_hierba

func _quitar_fx(c: Vector2i, vapor_agua: float = 0.0) -> void:
	if _hf.has(c):
		var fx: Variant = (_hf[c] as Dictionary).get("fx")
		if fx != null and is_instance_valid(fx):
			if vapor_agua > 0.0:
				_fx.apagar_hierba_con_agua(fx as Node3D, vapor_agua)
			else:
				_fx.apagar(fx as Node3D)
		(_hf[c] as Dictionary)["fx"] = null

func _poner_fase(c: Vector2i, fase: int) -> void:
	_calor_pendiente.erase(c)
	var viejo: Dictionary = _hf.get(c, {})
	# Tope: una GPU integrada no aguanta medio mapa en llamas (el 6/10 se congeló). Más allá de MAX_ARDIENDO casillas encendidas a la
	# vez no se propaga más; más allá de MAX_FX_HIERBA siguen ardiendo (quemado en el suelo) pero sin partículas.
	var con_fx: int = 0
	for k in _hf:
		var dk: Dictionary = _hf[k]
		var fk: int = int(dk["fase"])
		if fk == Fase.PRENDIENDO or fk == Fase.ARDIENDO:
			if dk.get("fx") != null:
				con_fx += 1
	if fase == Fase.PRENDIENDO and not _puede_prender(c):
		return                                  # ya hay MAX_ARDIENDO encendidas, o está mojada (si no, el fuego vecino la reenciende al instante)
	_quitar_fx(c)
	var d: Dictionary = {"fase": fase, "t": 0.0, "v": 0.0, "frente": float(viejo.get("frente", 0.0)),
		"contagia": bool(viejo.get("contagia", true)), "fx": null}
	if fase == Fase.ARDIENDO and viejo.get("fase") == Fase.PRENDIENDO:
		d["edad_fuego"] = float(viejo.get("edad_fuego", 0.0))
	if con_fx < MAX_FX_HIERBA:
		d["fx"] = _fx.llamas_hierba(_centro_celda(c, ALTO), 0.5 if fase == Fase.PRENDIENDO else 1.0, S * 0.32)
		if not is_instance_valid(_frente_fuego):
			_frente_fuego = FrenteFuego.new()
			_fx.add_child(_frente_fuego)
		_frente_fuego.encender(c, d["fx"])
	_hf[c] = d
	if _hierba != null:
		_hierba.set_crecida(c, 0.0)       # deja de ser alta: se achicharra

## Apagada o regada tras arder: FINA otra vez, sin rastro.
## El agua (y el hielo) apagan todo lo que arde alrededor del impacto y dejan la hierba mojada unos segundos.
## Bloque 1 EoW: además se VE: el agua la moja y el hielo le pone escarcha (`Hierba3D`, solo aspecto), con menos fuerza hacia el borde.
func _apagar_area(c: Vector2i, punto: Vector3, con_hielo: bool = false) -> void:
	var hasta: float = _reloj_hierba + T_MOJADA_S
	for y in range(c.y - RADIO_APAGAR, c.y + RADIO_APAGAR + 1):
		for x in range(c.x - RADIO_APAGAR, c.x + RADIO_APAGAR + 1):
			var q := Vector2i(x, y)
			if not _en_mapa(q) or not _es_hierba(q):
				continue
			_calor_pendiente.erase(q)
			_mojada[q] = hasta
			if _hierba != null:
				var k: float = 1.0 - 0.6 * float(maxi(absi(x - c.x), absi(y - c.y))) / float(maxi(RADIO_APAGAR, 1))
				if con_hielo:
					_hierba.escarchar(q, k)
				else:
					_hierba.mojar(q, k)
			if _hf.has(q):
				var f: int = int((_hf[q] as Dictionary)["fase"])
				if f == Fase.PRENDIENDO or f == Fase.ARDIENDO or f == Fase.CENIZAS:
					var vapor := 0.0
					if not con_hielo and f != Fase.CENIZAS:
						vapor = 0.95 if f == Fase.ARDIENDO else 0.56
					_apagar(q, vapor)
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_ARDE):
		var o: Reactivo3D = n as Reactivo3D
		if o == null or o.estado != Reactivo3D.EstadoObj.ARDIENDO:
			continue
		var d: Vector3 = o.global_position - punto
		d.y = 0.0
		if d.length() <= (RADIO_APAGAR + 0.5) * S:
			o._apagar()

func _apagar(c: Vector2i, vapor_agua: float = 0.0) -> void:
	if vapor_agua > 0.0 and is_instance_valid(_frente_fuego):
		_frente_fuego.enfriar(c)
	_quitar_fx(c, vapor_agua)
	_hf.erase(c)
	_poner_quemado(c, 1.0 if _rastrojo != null and _rastrojo.hay(c) else 0.0)       # una casilla segada no vuelve a crecer
	if _hierba != null:
		_hierba.set_crecida(c, 0.0)

## Viento con dirección sobre hierba ARDIENDO: prende la hierba del cono de delante (≤ 230 px, producto escalar ≥ 0,3).
func _abanicar(c: Vector2i) -> void:
	var r: int = ceili(CONO_VIENTO)
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var q := Vector2i(x, y)
			if q == c or not _en_mapa(q) or not _es_hierba(q):
				continue
			var d := Vector2(float(x - c.x), float(y - c.y))
			if d.length() > CONO_VIENTO or d.normalized().dot(Vector2(_dir_hechizo.x, _dir_hechizo.z)) < 0.3:
				continue
			var f: int = int((_hf[q] as Dictionary)["fase"]) if _hf.has(q) else 0
			if f == 0 or f == Fase.CRECIDA:
				_poner_fase(q, Fase.PRENDIENDO)

## Cada fotograma mientras haya algo vivo: fases de la hierba, contagio por frente y pisadas.
func _avanzar_estado(dt: float) -> void:
	var prender: Array[Vector2i] = []
	var promover: Array[Vector2i] = []
	var ceniza: Array[Vector2i] = []
	var objetos_a_prender: Array[Reactivo3D] = []
	for c in _hf:
		var d: Dictionary = _hf[c]
		var f: int = int(d["fase"])
		if f == Fase.CRECIDA:
			if float(d["v"]) < 1.0:
				d["v"] = minf(float(d["v"]) + dt / T_CRECER, 1.0)
				if _hierba != null:
					_hierba.set_crecida(c, float(d["v"]))
			continue
		if f != Fase.PRENDIENDO and f != Fase.ARDIENDO:
			continue
		d["t"] = float(d["t"]) + dt
		if f == Fase.PRENDIENDO and float(d["t"]) >= T_PRENDIENDO:
			promover.append(c)
		elif f == Fase.ARDIENDO:
			_poner_quemado(c, float(d["t"]) / T_ARDIENDO)        # el círculo quemado crece mientras arde
			if float(d["t"]) >= T_ARDIENDO:
				ceniza.append(c)
		# Contagio por frente: un círculo que crece desde la casilla; prende la primera hierba que toque y se acaba.
		# 6.9a: el fuego salta solo a las 4 vecinas (sin diagonales) y espera T_SALTO s tras prender antes de contagiar.
		# R1: antes de contagiar se pregunta al material (`propaga_fuego`): la hierba propaga; la madera arde sola y no pasa el fuego a la vecina.
		# El reloj de contagio sigue corriendo al pasar de PRENDIENDO a ARDIENDO.
		d["edad_fuego"] = float(d.get("edad_fuego", 0.0)) + dt
		if bool(d["contagia"]) and float(d["edad_fuego"]) >= T_SALTO and Terreno3D.estados.propaga_fuego(c):
			d["frente"] = maxf(float(d["frente"]) + dt * FRENTE_VEL, 1.0)   # las vecinas están a 1: alcanzable ya
			var fr: float = float(d["frente"])
			if fr > FRENTE_MAX:
				d["contagia"] = false
			elif fr >= FRENTE_MIN:
				var objeto: Reactivo3D = _objeto_al_alcance(c, fr) if objetos_reactivos else null
				if objeto != null:
					# El frente toca primero un objeto que arde (seto, tronco, telaraña): prende y el frente se acaba.
					objetos_a_prender.append(objeto)
					d["contagia"] = false
					continue
				var mejor := Vector2i(-1, -1)
				var dm: float = 1.0e9
				if prender.size() >= EstadosSuelo3D.PROPAGA_POR_TICK:
					continue         # R1: tope de propagación por tick; `contagia` sigue true y esta casilla reintenta en el siguiente (el frente no se pierde)
				for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = c + v
					var dist: float = Vector2(v).length()
					if dist > fr or not _en_mapa(q) or not _es_hierba(q):
						continue
					if not Terreno3D.estados.puede_prender(q) or float(_mojada.get(q, 0.0)) > _reloj_hierba:
						continue
					var fq: int = int((_hf[q] as Dictionary)["fase"]) if _hf.has(q) else 0
					if fq != 0 and fq != Fase.CRECIDA:
						continue
					var desempate: float = dist + float(_hash(q.x, q.y, 21) % 100) * 0.0001
					if desempate < dm:
						dm = desempate
						mejor = q
				if mejor.x >= 0:
					prender.append(mejor)
					d["contagia"] = false
	for c in promover:
		_poner_fase(c, Fase.ARDIENDO)
		(_hf[c] as Dictionary)["t"] = 0.0
	for c in ceniza:
		_quitar_fx(c)
		_poner_quemado(c, 1.0)
		var d2: Dictionary = _hf[c]
		d2["fase"] = Fase.CENIZAS
	for o in objetos_a_prender:
		if is_instance_valid(o):
			if o.enciende_por_hierba:
				o.encender_llama()
			else:
				o.ignite()
	for q in prender:
		var fq2: int = int((_hf[q] as Dictionary)["fase"]) if _hf.has(q) else 0
		if fq2 == 0 or fq2 == Fase.CRECIDA:
			_poner_fase(q, Fase.PRENDIENDO)
			if is_instance_valid(_frente_fuego):
				_frente_fuego.inicio_bola(q)
	# Lo pisado se levanta solo (baja en T_PISADO s). Mojado y helado no caducan (§4.4.5).
	var libres: Array[Vector2i] = []
	for c in _pisadas:
		var v: float = maxf(_img_pisado.get_pixel(c.x, c.y).r - dt / T_PISADO, 0.0)
		_img_pisado.set_pixel(c.x, c.y, Color(v, 0.0, 0.0, 1.0))
		_pisado_sucio = true
		if v <= 0.0:
			libres.append(c)
	for c in libres:
		_pisadas.erase(c)

## Tapa la pantalla un momento y lanza los seis elementos: compila shaders y carga texturas antes de jugar.
## Mientras dura, los impactos no marcan el suelo.
func _precalentar(capa: CanvasLayer) -> void:
	if _jugador == null or not precalentar_al_inicio:
		return
	var velo := ColorRect.new()
	velo.color = Color(0.81, 0.91, 0.94)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var aviso := Label.new()
	aviso.text = "Preparando efectos..."
	aviso.position = Vector2(24.0, 24.0)
	aviso.add_theme_color_override("font_color", Color(0.25, 0.35, 0.4))
	velo.add_child(aviso)
	capa.add_child(velo)
	_precalentando = true
	_velo = velo
	_t_velo = 0.0
	_f_velo = 0
	_ms_velo = Time.get_ticks_msec()
	# 7/12: si ya se precalentó en esta sesión, el velo se levanta a los 10 fotogramas, antes de que aterricen los hechizos de prueba: no se lanzan
	# (los shaders ya están compilados) y así no aparece hielo junto a la jugadora al viajar de nivel.
	if not _ya_precalentado:
		_fx.precalentar(_jugador.position, _jugador.position + Vector3(1.5, 0.0, 1.5))


## --- Bucle ---

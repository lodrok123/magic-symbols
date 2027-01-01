@abstract
# Lanzador3D, capa 9 de 10: haz sostenido y sobrecarga.
extends "res://magia/lanzador/lanzador_disparo.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _actualizar_raton_rapido() -> void
@abstract func _cancelar_modo() -> void
@abstract func _direccion_actual() -> Vector3
@abstract func _salir_modo(lanzando: bool = false) -> void

## C1: ¿se puede pagar el doble de tinta de la página preparada `datos`? Sin tinta (laboratorios y pruebas sin barra) siempre.
func puede_sobrecargar(datos: Dictionary) -> bool:
	if datos.is_empty():
		return false
	if tinta == null:
		return true
	var elemento: String = Objetos.elemento_de(datos["rune"] as RuneData)
	return tinta.puede_pagar((datos["receta"] as Receta3D).forma(), _coste_de(datos) * TINTA_SOBRECARGA, elemento)

## C1: cada fotograma del lanzamiento rápido. Cuenta el tiempo REAL que lleva la tecla (el reloj del juego va a `TIEMPO_PAGINA`), pinta el anillo y el arco de la página y, al cruzar `T_SOBRECARGA`,
## marca la página como sobrecargada (`_preparado["sobrecarga"]`, que la previsión y `lanzar_ahora` leen) con su pulso y su temblor; sin tinta para el doble avisa UNA vez y no marca nada.
func _avanzar_sobrecarga(delta: float) -> void:
	if _preparado.is_empty():
		return
	var antes: float = t_mantener
	t_mantener += delta / maxf(Engine.time_scale, 0.05)
	if _tecla_sujeta >= 0 and _tecla_sujeta == _pagina_rapida:
		# 28/12 · HAZ MANTENIDO: el chorro no se sobrecarga ni pinta anillo; sale solo al cruzar el umbral (una vez: si `_soltar` se niega, no se reintenta).
		if antes < Hechizo.HAZ_MANTENIDO_SALE_S and t_mantener >= Hechizo.HAZ_MANTENIDO_SALE_S:
			_soltar()
		return
	var cruza: bool = antes < T_SOBRECARGA and t_mantener >= T_SOBRECARGA
	if cruza:
		if puede_sobrecargar(_preparado):
			_preparado["sobrecarga"] = true
			if fx != null and is_instance_valid(fx):
				fx.temblor(TEMBLOR_SOBRECARGA)
			Sfx.play(self, "logro_pista")
			PlayLog.event("sobrecarga_lista", {"pagina": int(_preparado["indice"]) + 1})
		else:
			_preparado["sobrecarga"] = false
			avisar(AVISO_SIN_TINTA_SOBRECARGA)
			_feedback(AVISO_SIN_TINTA_SOBRECARGA)
	var lista: bool = bool(_preparado.get("sobrecarga", false))
	var fraccion: float = clampf(t_mantener / T_SOBRECARGA, 0.0, 1.0)
	if _apuntado != null and is_instance_valid(_apuntado) and jugador != null and jugador.is_inside_tree():
		_apuntado.carga(fraccion, lista, jugador.global_position, lista or t_mantener < T_SOBRECARGA)
	if _page_hud != null and is_instance_valid(_page_hud) and _page_hud.has_method("sobrecarga"):
		_page_hud.call("sobrecarga", _pagina_rapida, fraccion, lista)

## 10/12 · HAZ SOSTENIDO: el haz recién lanzado en rápido abre su ventana (lo que se ve: `HAZ_DURA_S` + permanencia) durante la que volver a pulsar su tecla lo sostiene.
func _abrir_ventana_haz(datos: Dictionary, hechizo: Hechizo, origen: Vector3, dir: Vector3, vivo: HechizoVivo) -> void:
	if vivo.haz_resultado.is_empty():
		return
	var rune: RuneData = datos["rune"]
	var coste: float = tinta.coste_efectivo(_coste_de(datos), Objetos.elemento_de(rune)) if tinta != null else _coste_de(datos)      # sin sobrecarga: `_coste_de` es el de la página
	var res: Dictionary = vivo.haz_resultado
	_haz_sost = {"pagina": int(datos["indice"]), "hechizo": hechizo.copiar(), "datos": datos, "origen": origen, "dir": dir, "vivo": vivo, "ventana": Hechizo.HAZ_DURA_S + hechizo.permanencia,
		"receptores_calor": vivo.receptores_calor, "calor_s": Hechizo.HAZ_CALIENTA_S if Hechizo.HAZ_MANTENIDO else 0.0,      # 28/12: lo que se ve, calienta
		"activo": false, "estado": {"tocados": res["tocados"], "celdas": res["celdas"], "rumbos": res["rumbos"], "vida": Hechizo.HAZ_SOSTENIDO_PASO_S + MARGEN_PASO_HAZ_S}, "pedido": hechizo.alcance_haz,
		"largo": float(res.get("largo_cas", 0.0)), "t": 0.0, "t_paso": 0.0, "coste_s": coste * Hechizo.HAZ_SOSTENIDO_TINTA_S, "linaje": vivo.linaje}
	if Hechizo.HAZ_GIRA:                          # 30/12: hacia dónde fue el último trazo y el número con el que se sigue su dibujo
		_haz_sost["dir_trazo"] = dir
		if hechizo.has_meta(HazGasJuego.META_HAZ_VIVO):
			_haz_sost["id_vivo"] = int((hechizo.get_meta(HazGasJuego.META_HAZ_VIVO) as Dictionary)["id"])

## 30/12/2026 (`Hechizo.HAZ_GIRA`): marca el hechizo de un chorro de la jugadora para que su dibujo de gas sea UNO que gira (`HazGasJuego`). `copiar()` no lleva la marca: se pone en cada paso.
func _marcar_haz_vivo(hz: Hechizo, id: int) -> void:
	hz.set_meta(HazGasJuego.META_HAZ_VIVO, {"id": id, "dir": Callable(self, "_haz_vivo").bind(id)})

## De dónde sale y hacia dónde apunta AHORA el chorro `id`; {} si ese lanzamiento ya no se sostiene. Lo pregunta el dibujo en cada fotograma.
func _haz_vivo(id: int) -> Dictionary:
	if _haz_sost.is_empty() or not bool(_haz_sost["activo"]) or int(_haz_sost.get("id_vivo", -1)) != id:
		return {}
	return {"origen": _haz_sost["origen"], "dir": _haz_sost["dir"]}

## 30/12/2026 (`Hechizo.HAZ_GIRA`): la dirección del chorro gira hacia el ratón, como mucho `HAZ_GIRO_GRADOS_S` y por el lado corto. El origen la acompaña: queda delante de ella,
## hacia donde va el chorro, a la distancia a la que la jugadora está del sitio del lanzamiento (su retroceso); sin giro no se mueve. Sin cámara no hay ratón que seguir.
func _girar_haz(dt: float) -> void:
	if camara == null or jugador == null:
		return
	_actualizar_raton_rapido()
	# Hacia el punto del ratón DESDE DONDE SALE el chorro, no desde la jugadora: al empezar a sostenerlo retrocede un poco y, con la suya, el chorro pasaría de lado.
	var pedida: Vector3 = _punto_vivo - (_haz_sost["origen"] as Vector3)
	pedida.y = 0.0
	if pedida.length() <= 0.2:
		pedida = _haz_sost["dir"]
	var actual: Vector3 = _haz_sost["dir"]
	var a := Vector2(actual.x, actual.z)
	var b := Vector2(pedida.x, pedida.z)
	if a.length() > 0.001 and b.length() > 0.001:
		var falta: float = a.angle_to(b)
		var tope: float = deg_to_rad(Hechizo.HAZ_GIRO_GRADOS_S * dt)
		var n: Vector2 = b.normalized() if absf(falta) <= tope else a.normalized().rotated(signf(falta) * tope)
		_haz_sost["dir"] = Vector3(n.x, 0.0, n.y)
		_haz_sost["giro"] = float(_haz_sost.get("giro", 0.0)) + absf(a.normalized().angle_to(n))     # para el registro: cuánto ha girado en total
		if not _haz_sost.has("origen_0"):
			_haz_sost["origen_0"] = _haz_sost["origen"]
		var origen: Vector3 = _haz_sost["origen_0"]
		var yo: Vector3 = (jugador as Node3D).position
		# No basta con girar el brazo: el retroceso sigue unos fotogramas hacia atrás de la PRIMERA dirección y el origen se quedaría de lado.
		var brazo: float = Vector2(origen.x - yo.x, origen.z - yo.z).length()
		_haz_sost["origen"] = Vector3(yo.x + n.x * brazo, origen.y, yo.z + n.y * brazo)
	jugador.call("mirar_hacia", _haz_sost["dir"])

## Pulsar otra vez la tecla del haz que se ve: empieza a sostenerlo. Devuelve false si no se puede (la jugadora está ocupada o herida): entonces la pulsación sigue su camino de siempre.
func _empezar_haz_sostenido() -> bool:
	if jugador != null and (String(jugador.call("motivo_corte_haz")) != "" or libro_abierto()):
		return false
	if tinta != null and tinta.actual <= 0.0 and float(_haz_sost["coste_s"]) > 0.0:
		return false
	_haz_sost["activo"] = true
	PlayLog.event("haz_sostenido_empieza", {"pagina": int(_haz_sost["pagina"]) + 1})
	return true

## Cada fotograma: la ventana de un haz que aún se ve (se cierra sola) y, si se sostiene, el cobro de tinta, el largo, el golpe de las casillas nuevas y el dibujo. Ver el bloque `AVISO_HAZ_SIN_TINTA`.
func _avanzar_haz_sostenido(delta: float) -> void:
	if _haz_sost.is_empty():
		return
	if not bool(_haz_sost["activo"]):
		# 28/12 · HAZ MANTENIDO: el chorro recién lanzado calienta sus primeros `HAZ_CALIENTA_S` s (al sostenerlo, calientan los pasos y esto ya no suma).
		var calor_s: float = float(_haz_sost.get("calor_s", 0.0))
		if calor_s > 0.0 and not (jugador != null and bool(jugador.get("muerto"))):
			var trozo: float = minf(delta, calor_s)
			_haz_sost["calor_s"] = calor_s - trozo
			_calentar_tocados(trozo)
			if _haz_sost.is_empty():
				return
		_haz_sost["ventana"] = float(_haz_sost["ventana"]) - delta
		if float(_haz_sost["ventana"]) <= 0.0 or (jugador != null and bool(jugador.get("muerto"))):
			_haz_sost = {}
		return
	var motivo: String = String(jugador.call("motivo_corte_haz")) if jugador != null else ""
	if motivo == "" and libro_abierto():
		motivo = "bloqueo"
	if motivo != "":
		_terminar_haz_sostenido(motivo)
		return
	# El coste, el gesto y la dosis comparten el intervalo efectivamente sostenido.
	var dt := minf(delta, maxf(0.0, Hechizo.HAZ_SOSTENIDO_MAX_S - float(_haz_sost["t"])))
	var coste := float(_haz_sost["coste_s"])
	var sin_tinta := tinta != null and coste > 0.0 and tinta.actual <= coste * dt
	if sin_tinta:
		dt = maxf(0.0, tinta.actual / coste)
	if tinta != null and dt > 0.0:
		tinta.actual = maxf(0.0, tinta.actual - coste * dt)
		tinta._espera = Tinta.ESPERA_TRAS_GASTAR
		tinta.cambiada.emit()
	if jugador != null and dt > 0.0:
		jugador.call("mantener_haz_sostenido", dt)
	_haz_sost["t"] = float(_haz_sost["t"]) + dt
	_haz_sost["pedido"] = minf(float(_haz_sost["pedido"]) + Hechizo.HAZ_SOSTENIDO_CRECE * dt, Hechizo.HAZ_SOSTENIDO_MAX * (_haz_sost["hechizo"] as Hechizo).factor_haz())
	# 30/12 (`HAZ_GIRA`): primero gira. Si en este fotograma no toca paso y ya lleva `HAZ_GIRO_TRAZO_GRADOS` desde el último trazo, se barre: a 90°/s un paso cada 0,25 s saltaría por encima de un enemigo.
	# La tierra no gira: sus púas brotan del suelo y tardan casi un segundo, el golpe iría por delante de lo que se ve.
	if Hechizo.HAZ_GIRA and dt > 0.0 and not Hechizo.SOLIDOS_CON_HAZ.has((_haz_sost["hechizo"] as Hechizo).elemento):
		_girar_haz(dt)
		var antes: Vector3 = _haz_sost.get("dir_trazo", _haz_sost["dir"])
		var ahora: Vector3 = _haz_sost["dir"]
		if float(_haz_sost["t_paso"]) > dt - 0.0000001 and absf(Vector2(antes.x, antes.z).angle_to(Vector2(ahora.x, ahora.z))) >= deg_to_rad(Hechizo.HAZ_GIRO_TRAZO_GRADOS) - 0.0001:
			_emitir_barrido_haz()
	# El trazo se renueva cada cuarto de segundo. Repartir el fotograma que
	# cruza un límite conserva el sobrante y evita regalar calor al pulsar.
	var pendiente := dt
	while pendiente > 0.0000001:
		if float(_haz_sost["t_paso"]) <= 0.0000001:
			_haz_sost["t_paso"] = maxf(0.001, Hechizo.HAZ_SOSTENIDO_PASO_S)
			_emitir_paso_haz(false)
			_llenar_con_haz(Hechizo.HAZ_SOSTENIDO_PASO_S)
			_empujar_con_puas()
		var tramo := minf(pendiente, float(_haz_sost["t_paso"]))
		_haz_sost["t_paso"] = float(_haz_sost["t_paso"]) - tramo
		pendiente -= tramo
		_calentar_tocados(tramo)
		if _haz_sost.is_empty():
			return
	if sin_tinta:
		_terminar_haz_sostenido("tinta")
	elif float(_haz_sost["t"]) >= Hechizo.HAZ_SOSTENIDO_MAX_S - 0.0000001:
		_terminar_haz_sostenido("tope")

## Un paso del haz: otro HechizoVivo con el largo pedido que materializa el haz desde el mismo origen y la misma dirección (golpea y marca solo lo nuevo; ver `HechizoVivo.crear`). `final`: el último, que se ve lo de siempre.
func _emitir_paso_haz(final: bool) -> void:
	var hz: Hechizo = _con_cambios((_haz_sost["hechizo"] as Hechizo).copiar())
	hz.haz_alcance_fijo = float(_haz_sost["pedido"])
	var estado: Dictionary = _haz_sost["estado"]
	var vida_final: float = DIBUJO_FINAL_MANTENIDO_S if Hechizo.HAZ_MANTENIDO else Hechizo.HAZ_DURA_S + hz.permanencia      # 28/12: el último dibujo no calienta: que no se vea mucho
	estado["vida"] = vida_final if final else (Hechizo.HAZ_SOSTENIDO_PASO_S + MARGEN_PASO_HAZ_S)
	if final and Hechizo.HAZ_MANTENIDO:
		hz.set_meta(VfxToyJuego.META_VIDA_EXACTA, true)      # si no, el dibujo lo alarga a lo que tarda en nacer
	if Hechizo.HAZ_GIRA and _haz_sost.has("id_vivo"):
		_marcar_haz_vivo(hz, int(_haz_sost["id_vivo"]))
	var paso: HechizoVivo = HechizoVivo.crear(hz, _haz_sost["origen"] as Vector3, _haz_sost["dir"] as Vector3, self, _haz_sost["linaje"] as HechizoVivo.Linaje, {}, false, 0, estado)
	_recoger_trazo(paso)
	if not final and hz.es_haz_corto():             # el último dibujo, al soltar, no es un paso pagado
		_pulsar_haz_corto(hz, paso)

## Lo que vale del último trazo del sostén (paso o barrido): a quién calienta, a quién tapa un escudo y lo que mide. Con `HAZ_GIRA`, además, lo que toca AHORA (llenar y empujar con eso).
func _recoger_trazo(paso: HechizoVivo) -> void:
	_haz_sost["receptores_calor"] = paso.receptores_calor
	_haz_sost["tapados"] = paso.haz_resultado.get("tapados", {})          # 27/12: detrás de un escudo (`HechizoVivo.HAZ_CORTA_EN_ESCUDO`)
	if not paso.haz_resultado.is_empty():
		_haz_sost["largo"] = float(paso.haz_resultado.get("largo_cas", _haz_sost["largo"]))
	if Hechizo.HAZ_GIRA:
		_haz_sost["dir_trazo"] = _haz_sost["dir"]
		_haz_sost["receptores_chorro"] = paso.receptores_chorro
		_haz_sost["celdas_ahora"] = paso.haz_resultado.get("celdas_ahora", {})
		_haz_sost["enemigos_ahora"] = paso.haz_resultado.get("enemigos_ahora", {})

## 30/12/2026 (`Hechizo.HAZ_GIRA`): trazo de BARRIDO, entre dos pasos. Golpea a los que estrena, marca las casillas nuevas y pone al día lo que toca, pero no da pulsos, no llena, no empuja ni dibuja.
func _emitir_barrido_haz() -> void:
	var hz: Hechizo = _con_cambios((_haz_sost["hechizo"] as Hechizo).copiar())
	hz.haz_alcance_fijo = float(_haz_sost["pedido"])
	var estado: Dictionary = (_haz_sost["estado"] as Dictionary).duplicate()      # copia superficial: lo golpeado y lo marcado siguen siendo los mismos
	estado["vida"] = Hechizo.HAZ_SOSTENIDO_PASO_S + MARGEN_PASO_HAZ_S
	estado["barrido"] = true
	_recoger_trazo(HechizoVivo.crear(hz, _haz_sost["origen"] as Vector3, _haz_sost["dir"] as Vector3, self, _haz_sost["linaje"] as HechizoVivo.Linaje, {}, false, 0, estado))

## 27/12/2026 (Pablo: el haz corto hace daño sostenido; `Hechizo.HAZ_CORTO`): un pulso a cada enemigo que este paso del sostén toca y que ya había cobrado el golpe inicial
## (`HechizoVivo.enemigos_en_haz`). Es daño continuo, como los pulsos de una zona: pasa por R y no por la defensa, el escudo de frente y la absorción del limo lo paran, y no corta el ataque del enemigo.
func _pulsar_haz_corto(hz: Hechizo, paso: HechizoVivo) -> void:
	var d: Vector3 = _haz_sost["dir"] as Vector3
	d = Vector3(d.x, 0.0, d.z).normalized()
	var puntos: float = Hechizo.HAZ_DANO_SOSTENIDO_S * Hechizo.HAZ_SOSTENIDO_PASO_S * hz.mult_efecto_haz()
	var elemento: String = String(hz.elemento)
	var rumbos: Dictionary = paso.haz_resultado.get("rumbos", {})
	for id in paso.enemigos_en_haz:
		var e := instance_from_id(int(id)) as Node
		if not is_instance_valid(e) or e.is_queued_for_deletion() or bool(e.get("muerto")):
			continue
		if e.has_method("escudo_cubre") and bool(e.call("escudo_cubre", rumbos.get(id, d))):      # de cara al tramo que lo tocó (el haz puede venir de un rebote)
			continue
		if e.has_method("absorbe_pulso") and bool(e.call("absorbe_pulso", elemento, puntos)):
			continue
		var r: float = float(e.call("multiplicador", elemento)) if e.has_method("multiplicador") else 1.0
		var antes: float = float(e.get("health")) if e.get("health") != null else 0.0
		e.set("_num_elemento", elemento)
		e.set("_dano_continuo", true)               # como los tics de quemadura y veneno: `INTERRUPCION_CONTINUO`
		e.call("receive_damage", Dano.continuo(puntos, r))
		e.set("_dano_continuo", false)
		var quitado: float = maxf(0.0, antes - float(e.get("health"))) if e.get("health") != null else 0.0
		if quitado > 0.0:
			_haz_sost["dano_total"] = float(_haz_sost.get("dano_total", 0.0)) + quitado
			var dados: Dictionary = _haz_sost.get("dados", {})
			dados[id] = true
			_haz_sost["dados"] = dados

## Solo el contacto vigente aporta calor. El historial de daño sigue intacto.
func _calentar_tocados(segundos: float) -> void:
	var receptores: Dictionary = _haz_sost.get("receptores_calor", {})
	if receptores.is_empty():
		return
	var hz: Hechizo = _haz_sost["hechizo"] as Hechizo
	var calor := segundos * hz.mult_efecto_haz()
	for id in receptores:
		var obj := instance_from_id(int(id)) as Node3D
		if not is_instance_valid(obj) or not obj.is_inside_tree() or obj.is_queued_for_deletion() or HechizoVivo.fuera_de_juego(obj):
			continue
		if Terreno3D.celda_de(obj.global_position) == receptores[id]:
			obj.call("calentar", calor, hz.elemento)

## 18/12/2026 · EL HAZ DE AGUA LLENA (Pablo: «con agua, llenar de agua un sitio»; láminas «El cubo del contrapeso» y «El cofre en el foso»). En cada paso del sostén:
##   · lo que el haz ya tocó y tenga `llenar_chorro(segundos, elemento)` (el cubo con `chorro=`) recibe los segundos del paso;
##   · y echa `Hechizo.HAZ_AGUA_U3_S` u³/s en la simulación del agua, repartidos entre las casillas MÁS HONDAS de su recorrido, solo si son más bajas que el suelo de la
##     jugadora (un foso, una cuenca, un hoyo): sobre suelo llano no echa nada (moja, como siempre). Cada ᛁ de más multiplica, como el calor.
func _llenar_con_haz(segundos: float) -> void:
	var hz: Hechizo = _haz_sost["hechizo"] as Hechizo
	var elemento: String = String(hz.elemento)
	if elemento != "agua":
		return
	var mult: float = hz.mult_efecto_haz()
	var estado: Dictionary = _haz_sost.get("estado", {})
	var llenables: Dictionary = estado.get("tocados", {})
	var mojadas: Dictionary = estado.get("celdas", {})
	if Hechizo.HAZ_GIRA:                          # 30/12: girando, solo llena lo que toca el trazo de ahora, no todo lo que ha barrido
		llenables = _haz_sost.get("receptores_chorro", {})
		mojadas = _haz_sost.get("celdas_ahora", {})
	for id in llenables.keys():
		var obj: Object = instance_from_id(int(id))
		if obj != null and is_instance_valid(obj) and obj.has_method("llenar_chorro"):
			obj.call("llenar_chorro", segundos * mult, elemento)
	if Terreno3D.agua_sim == null:
		return
	var c0: Vector2i = Terreno3D.celda_de(_haz_sost["origen"] as Vector3)
	var y0: float = Terreno3D.y_pies(c0) if Terreno3D.en_mapa(c0) else (_haz_sost["origen"] as Vector3).y
	var hondas: Array = []
	var y_min: float = y0 - HAZ_AGUA_HONDO_U
	for c in mojadas.keys():
		var cc: Vector2i = c
		if cc == c0 or not Terreno3D.en_mapa(cc):
			continue
		var y: float = Terreno3D.y_pies(cc)
		if y < y_min - 0.05:
			y_min = y
			hondas = [cc]
		elif absf(y - y_min) <= 0.05:
			hondas.append(cc)
	if hondas.is_empty():
		return
	var vol: float = Hechizo.HAZ_AGUA_U3_S * segundos * mult / float(hondas.size())
	HechizoVivo.echar_en_pozo(hondas, 0.0)      # 23/12: el pozo retiene lo que le echa el haz
	for c in hondas:
		Terreno3D.agua_sim.anadir(Terreno3D.centro_de(c as Vector2i, Terreno3D.y_pies(c as Vector2i)), vol)
	vertido_haz += vol * float(hondas.size())

## 18/12/2026 · LAS PÚAS SOSTENIDAS SIGUEN EMPUJANDO (Pablo acepta la regla del haz sostenido: «tierra: cada paso vuelve a empujar lo de la línea»). En cada paso del sostén
## de un haz de tierra, los enemigos que ya tocó y siguen vivos reciben otro empujón en la dirección del haz, SIN daño (`HAZ_PUAS_EMPUJE_PASO` de su `fuerza_golpe`). Las rocas de la
## línea las vuelve a empujar el propio paso (`HechizoVivo._haz_empuja_rocas`).
func _empujar_con_puas() -> void:
	var hz: Hechizo = _haz_sost["hechizo"] as Hechizo
	if String(hz.elemento) != "tierra":
		return
	var d: Vector3 = _haz_sost["dir"] as Vector3
	d = Vector3(d.x, 0.0, d.z)
	if d.length() < 0.001:
		return
	d = d.normalized()
	var rumbos: Dictionary = (_haz_sost.get("estado", {}) as Dictionary).get("rumbos", {})
	var empujables: Dictionary = (_haz_sost.get("estado", {}) as Dictionary).get("tocados", {})
	if Hechizo.HAZ_GIRA:                          # 30/12: girando, solo a quien tiene dentro ahora, y hacia donde va ahora
		empujables = _haz_sost.get("enemigos_ahora", {})
		rumbos = empujables
	for id in empujables.keys():
		if (_haz_sost.get("tapados", {}) as Dictionary).has(id):
			continue                                   # 27/12: las púas no le llegan: un escudo las para
		var obj: Object = instance_from_id(int(id))
		if obj != null and is_instance_valid(obj) and obj is Node and (obj as Node).is_in_group("combate3d") and not bool(obj.get("muerto")) and obj.has_method("push"):
			obj.set("_empuje_ligero", Combate3D.golpe_ligero(hz))      # 27/12 R2/R5
			obj.call("push", rumbos.get(id, d), hz.fuerza_golpe * HAZ_PUAS_EMPUJE_PASO, true)      # 26/12: hacia donde iba el tramo que lo tocó
			obj.set("_empuje_ligero", false)

## Acaba el sostén (`motivo`: suelta | tinta | tope | golpe | bloqueo): un último dibujo con el largo final, que se ve lo de siempre, y la jugadora acaba el gesto.
func _terminar_haz_sostenido(motivo: String) -> void:
	if _haz_sost.is_empty():
		return
	var hs: Dictionary = _haz_sost
	if not (jugador != null and bool(jugador.get("muerto"))):
		_emitir_paso_haz(true)
	_haz_sost = {}
	if motivo == "tinta":
		_negar(int(hs["pagina"]), AVISO_HAZ_SIN_TINTA, COLOR_AVISO_TINTA, COLOR_BORDE_TINTA)
	if jugador != null:
		jugador.call("soltar_haz_sostenido", Hechizo.HAZ_DURA_S)
	var datos_fin: Dictionary = {"pagina": int(hs["pagina"]) + 1, "largo_cas": snappedf(float(hs["largo"]), 0.01), "s": snappedf(float(hs["t"]), 0.01), "motivo": motivo,
		"giro_g": snappedf(rad_to_deg(float(hs.get("giro", 0.0))), 0.1)}
	if hs.has("dados"):                             # 27/12 (`HAZ_CORTO`): lo que repartieron los pulsos
		datos_fin["elemento"] = String((hs["hechizo"] as Hechizo).elemento)
		datos_fin["dano_sostenido"] = snappedf(float(hs["dano_total"]), 0.1)
		datos_fin["enemigos"] = (hs["dados"] as Dictionary).size()
	if Engine.has_meta("can_lab"): Engine.get_meta("can_lab").log_haz(hs["t"],hs["largo"],motivo)
	PlayLog.event("haz_sostenido_fin", datos_fin)

func _soltar() -> void:
	var origen: Vector3 = _origen_fijo if _fijado else _origen_vivo
	var dir: Vector3 = _direccion_actual()
	var datos: Dictionary = _preparado
	# Un sólido quieto que no cabe donde apuntas se avisa y se SIGUE apuntando (sin salir del modo, sin cobrar): el jugador reapunta o cancela.
	if not datos.is_empty():
		var motivo: String = rechazo_de_construccion(datos, origen, dir)
		if motivo != "":
			_avisar_sin_construir(motivo)
			if _rapido:
				_cancelar_modo()          # A1: la tecla sigue pulsada, pero no se sigue apuntando: se cancela (no cobra) y soltarla luego no hace nada
			else:
				_fijado = false
			return
	if _rapido and not datos.is_empty():
		datos["haz_sostenible"] = true            # 10/12 · HAZ SOSTENIDO: solo el lanzamiento rápido (como la sobrecarga); `_disparar` abre la ventana si lo que sale es un haz
	_salir_modo(not datos.is_empty())
	_preparado = {}
	if datos.is_empty():
		return
	if not lanzar_ahora(datos, origen, dir, true):
		_sujetar_tecla(-1)

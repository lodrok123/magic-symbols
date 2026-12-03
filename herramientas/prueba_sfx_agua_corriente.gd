extends "res://herramientas/escenario_base.gd"
## SONIDO DEL AGUA QUE CORRE (30/11, Pablo: «hay un sfx nuevo para el agua corriendo; intégralo para este caso y en el generador»). Regla general en
## mundo/agua_corriente_3d.gd (río por su forma + flujo por la corriente de la simulación) y en el río de Jugador3D (`_actualizar_sonido`).
##     godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_sfx_agua_corriente.gd
## Carga CUATRO niveles de verdad (uno detrás de otro, ~3 min en total) y pone a la jugadora junto al agua.
##
## QUÉ NO PRUEBA: el OÍDO. Headless no suena nada: se comprueba el estado (reproductor encendido, qué audio tiene, volumen en dB, tono, bus), no lo que se oye.

const AguaCorriente3D = preload("res://mundo/agua_corriente_3d.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
## 3/12: las ruinas generadas del §5 eran PruebaRuinasGen.tscn, que se borró (desfasado, el juego no lo usaba). Se generan en memoria con sus mismos parámetros
## (salas, semilla 3, 40 × 34, ruinas, con charcas) y se exportan con este nombre temporal, que se borra al acabar el §5.
const RUINAS_TMP: Dictionary = {"nombre": "ZzSfxRuinasGen", "algoritmo": "salas", "semilla": 3, "ancho": 40, "alto": 34, "estilo": "ruinas", "luz": "ruinas"}
const ARCHIVO_NUEVO: String = "agua_flujo_referencia_loop.wav"


func _escenario() -> void:
	_catalogo()
	_forma()
	await _rio_generado()
	await _cuenca_en_calma_cueva()
	await _estanque_bosque_01()
	await _ruinas_generadas()


# ---------------------------------------------------------------------------------------------------------------------
#  Ayudas
# ---------------------------------------------------------------------------------------------------------------------

func _rio_de_jugador() -> AudioStreamPlayer:
	return jugador.get("_rio") as AudioStreamPlayer


## Descarga el nivel anterior (los estáticos de Terreno3D los reinicia el siguiente `cargar`).
func _descargar() -> void:
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.queue_free()
	maqueta = null
	lanzador = null
	jugador = null
	AguaCorriente3D.olvidar()
	await avanzar(10)


## Una casilla andable (no agua, no pared, sin bloqueo) pegada a la casilla `agua` (y, si no la hay, a dos casillas). (-1, -1) si no hay.
func _orilla(agua: Vector2i) -> Vector2i:
	for k in [1, 2]:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var o: Vector2i = agua + d * k
			if Terreno3D.en_mapa(o) and not Terreno3D.es_agua(o) and not Terreno3D.bloqueada(o) and Terreno3D.letra_de(o) != "#" and Terreno3D.letra_de(o) != "b" and Terreno3D.letra_de(o) != "~":
				return o
	return Vector2i(-1, -1)


## Distancia (en casillas) de `c` a la casilla de agua (es_agua) más cercana en un radio de `radio`; 999 si no hay.
func _dist_agua(c: Vector2i, radio: int) -> float:
	var m: float = 999.0
	for dy in range(-radio, radio + 1):
		for dx in range(-radio, radio + 1):
			var o := Vector2i(c.x + dx, c.y + dy)
			if Terreno3D.en_mapa(o) and (Terreno3D.es_agua(o) or Terreno3D.letra_de(o) == "~" or Terreno3D.letra_de(o) == "b"):
				m = minf(m, Vector2(dx, dy).length())
	return m


## Cuántas casillas del radio de `c` corren ahora (intensidad > 0).
func _cuantas_corren(c: Vector2i) -> int:
	var n: int = 0
	for dy in range(-AguaCorriente3D.RADIO_CASILLAS, AguaCorriente3D.RADIO_CASILLAS + 1):
		for dx in range(-AguaCorriente3D.RADIO_CASILLAS, AguaCorriente3D.RADIO_CASILLAS + 1):
			if AguaCorriente3D.intensidad_en(c + Vector2i(dx, dy)) > 0.0:
				n += 1
	return n


func _estado(r: AudioStreamPlayer) -> String:
	return "playing=%s db=%.1f pitch=%.3f bus=%s vol=%.2f" % [str(r.playing), r.volume_db, r.pitch_scale, str(r.bus), float(jugador.get("_vol_rio"))]


# ---------------------------------------------------------------------------------------------------------------------
#  1 · Sin escena: el catálogo y la forma
# ---------------------------------------------------------------------------------------------------------------------

func _catalogo() -> void:
	_ok("1.1 el ambiente de agua es el sfx nuevo", String(Sfx3D.AMBIENTES["agua"]["f"]) == ARCHIVO_NUEVO)
	_ok("1.2 y el bucle de Sfx3D lo carga con el bucle activado", Sfx3D.bucle("agua") is AudioStreamWAV and (Sfx3D.bucle("agua") as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD)


func _forma() -> void:
	var f: Callable = AguaCorriente3D.es_forma_de_rio
	_ok("1.3 un arroyo de 2 de ancho y 15 de largo es río", f.call(30, Vector2i(2, 15)))
	_ok("1.4 un arroyo diagonal fino (14 casillas en una caja de 8 × 8) es río", f.call(14, Vector2i(8, 8)))
	_ok("1.5 un lago de 9 × 4 (36 casillas) NO es río", not f.call(36, Vector2i(9, 4)))
	_ok("1.6 una charca de 3 × 3 NO es río", not f.call(9, Vector2i(3, 3)))
	_ok("1.7 un estanque de 5 × 2 (10 casillas) NO es río: es corto", not f.call(10, Vector2i(5, 2)))
	_ok("1.8 un charco enorme y compacto de 20 × 20 NO es río", not f.call(400, Vector2i(20, 20)))


# ---------------------------------------------------------------------------------------------------------------------
#  2 · NIVEL GENERADO con río (algoritmo bosque): suena junto al río, no lejos, no sube con el número de casillas
# ---------------------------------------------------------------------------------------------------------------------

func _rio_generado() -> void:
	await cargar("res://escenas/PruebaBosqueProto01.tscn", false)
	await avanzar_s(2.0)
	var lado: int = Terreno3D.lado_del_mapa()
	var rios: Array = []
	for y in range(lado):
		for x in range(lado):
			var c := Vector2i(x, y)
			if Terreno3D.letra_de(c) == "~" and AguaCorriente3D.es_rio(c):
				rios.append(c)
	_ok("2.1 el nivel generado trae río (casillas `~` de forma de río)", rios.size() > 30, "%d casillas" % rios.size())
	_ok("2.1b el nivel generado marca agua_corre = false: la regla NO depende de esa marca (lo escribe el exportador en todos los mapas)", maqueta.get("agua_corre") == false)
	var elegida: Vector2i = Vector2i(-1, -1)
	var orilla: Vector2i = Vector2i(-1, -1)
	var mas: int = -1
	var menos_n: int = 9999
	var orilla_menos: Vector2i = Vector2i(-1, -1)
	for r in rios:
		var o: Vector2i = _orilla(r)
		if o.x < 0 or Terreno3D.celda_de(Terreno3D.centro_de(o)) != o:
			continue
		if _dist_agua(o, 2) < 0.99 or _dist_agua(o, 2) > 1.01:
			continue                                         # solo orillas con el agua a UNA casilla exacta: así la cercanía vale lo mismo en todas
		var n: int = _cuantas_corren(o)
		if n > mas:
			mas = n
			elegida = r
			orilla = o
		if n < menos_n:
			menos_n = n
			orilla_menos = o
	_ok("2.2 hay orilla con agua a una casilla", orilla.x >= 0 and orilla_menos.x >= 0)
	if orilla.x < 0:
		await _descargar()
		return
	var esperado: float = AguaCorriente3D.INTENSIDAD_RIO * (1.0 - 1.0 / (float(AguaCorriente3D.RADIO_CASILLAS) + 1.0))
	var db_esperado: float = float(jugador.DB_AGUA) + linear_to_db(esperado)
	# Junto al río, con MUCHAS casillas de río alrededor
	colocar_jugador(orilla)
	await avanzar_s(3.0)
	var r: AudioStreamPlayer = _rio_de_jugador()
	_ok("2.3 junto al río generado suena", r != null and r.playing, _estado(r))
	var nuevo: AudioStreamWAV = load(Sfx3D.CARPETA + ARCHIVO_NUEVO) as AudioStreamWAV
	_ok("2.4 y suena el sfx NUEVO (mismos datos y duración que agua_flujo_referencia_loop.wav, con el bucle activado)", r.stream is AudioStreamWAV and (r.stream as AudioStreamWAV).data.size() == nuevo.data.size() and is_equal_approx(r.stream.get_length(), nuevo.get_length()) and (r.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "%d bytes, %.2f s" % [(r.stream as AudioStreamWAV).data.size(), r.stream.get_length()])
	_ok("2.5 a volumen de orilla (DB_AGUA + cercanía a 1 casilla) y por el bus «Mundo»", absf(r.volume_db - db_esperado) < 0.3 and String(r.bus) == "Mundo", "%.2f dB (esperado %.2f), %s" % [r.volume_db, db_esperado, str(r.bus)])
	_ok("2.6 con tono de caudal pleno (río = intensidad 1)", is_equal_approx(r.pitch_scale, AguaCorriente3D.tono(1.0)), "%.3f" % r.pitch_scale)
	var n_mucho: int = _cuantas_corren(orilla)
	var v_mucho: float = AguaCorriente3D.oido(orilla).x
	# Junto al río, con POCAS casillas de río alrededor: el mismo volumen
	colocar_jugador(orilla_menos)
	await avanzar_s(3.0)
	var n_poco: int = _cuantas_corren(orilla_menos)
	var v_poco: float = AguaCorriente3D.oido(orilla_menos).x
	_ok("2.7 el volumen NO crece con el número de casillas: %d casillas de río en el radio suenan igual que %d" % [n_mucho, n_poco], n_mucho > n_poco and is_equal_approx(v_mucho, v_poco) and is_equal_approx(v_mucho, esperado), "volumen lineal %.3f con %d casillas, %.3f con %d (esperado %.3f)" % [v_mucho, n_mucho, v_poco, n_poco, esperado])
	_ok("2.7b y ninguno pasa de 1", v_mucho <= 1.0 and AguaCorriente3D.oido(elegida).x <= 1.0)
	# Lejos
	var lejos: Vector2i = Vector2i(-1, -1)
	for y in range(lado):
		for x in range(lado):
			var c2 := Vector2i(x, y)
			if lejos.x < 0 and Terreno3D.letra_de(c2) == "." and not Terreno3D.bloqueada(c2) and _dist_agua(c2, AguaCorriente3D.RADIO_CASILLAS + 3) > 900.0:
				lejos = c2
	_ok("2.8 hay un sitio andable a más de %d casillas de cualquier agua" % (AguaCorriente3D.RADIO_CASILLAS + 3), lejos.x >= 0)
	colocar_jugador(lejos)
	await avanzar_s(4.0)
	_ok("2.9 lejos del agua NO suena", not r.playing, _estado(r))
	# Nadar en el río: volumen pleno
	# (la casilla propia está a distancia 0: cercanía 1, intensidad 1)
	_ok("2.10 con el agua pegada (distancia 0) el volumen es el pleno", is_equal_approx(AguaCorriente3D.oido(elegida).x, 1.0))
	await _descargar()


# ---------------------------------------------------------------------------------------------------------------------
#  3 · Cueva con cuencas: agua quieta, no suena a río
# ---------------------------------------------------------------------------------------------------------------------

func _cuenca_en_calma_cueva() -> void:
	await cargar("res://escenas/PruebaPtAgua2.tscn", false)
	await avanzar_s(3.0)
	var agua: Array = []
	for y in range(Terreno3D.lado_del_mapa()):
		for x in range(Terreno3D.lado_del_mapa()):
			var c := Vector2i(x, y)
			if Terreno3D.letra_de(c) == "~" and Terreno3D.es_agua(c):
				agua.append(c)
	_ok("3.1 la cueva con cuencas trae agua en calma (`~`)", agua.size() >= 5, "%d casillas" % agua.size())
	var orilla: Vector2i = _orilla(agua[0]) if agua.size() > 0 else Vector2i(-1, -1)
	_ok("3.2 el agua de la cueva no se toma por río", agua.size() > 0 and not AguaCorriente3D.es_rio(agua[0]))
	if orilla.x >= 0:
		colocar_jugador(orilla)
		await avanzar_s(4.0)
		var r: AudioStreamPlayer = _rio_de_jugador()
		_ok("3.3 junto al agua quieta de la cueva NO suena a río", not r.playing and AguaCorriente3D.oido(orilla).x == 0.0, _estado(r))
		_ok("3.3b y el bucle no está encendido ni con el volumen a cero", float(jugador.get("_vol_rio")) <= 0.01)
	await _descargar()


# ---------------------------------------------------------------------------------------------------------------------
#  4 · Bosque_01: el estanque se llena (suena) y se calma (se apaga); el río de a mano suena siempre
# ---------------------------------------------------------------------------------------------------------------------

func _estanque_bosque_01() -> void:
	await cargar("res://escenas/PruebaBosque01.tscn", true)
	await avanzar_s(2.0)
	var sim: AguaSim3D = Terreno3D.agua_sim
	# 4.1 el río del nivel hecho a mano suena (y por el mismo camino que el generado)
	var rio: Vector2i = Vector2i(6, 8)
	var o_rio: Vector2i = _orilla(rio)
	_ok("4.0 hay orilla andable junto al río de Bosque_01", o_rio.x >= 0, str(o_rio))
	colocar_jugador(o_rio)
	await avanzar_s(3.0)
	var r: AudioStreamPlayer = _rio_de_jugador()
	_ok("4.1 junto al río de Bosque_01 (hecho a mano) suena el sfx nuevo", r.playing and AguaCorriente3D.es_rio(rio) and (r.stream as AudioStreamWAV).data.size() == (load(Sfx3D.CARPETA + ARCHIVO_NUEVO) as AudioStreamWAV).data.size(), _estado(r))
	# 4.2 el estanque seco, junto a él, no suena
	var junto_estanque: Vector2i = Vector2i(15, 14)
	colocar_jugador(junto_estanque)
	await avanzar_s(4.0)
	_ok("4.2 junto al estanque SECO no suena", not r.playing and sim.profundidad_casilla(Vector2i(16, 14)) == 0.0, _estado(r))
	# 4.3 se pisa la losa (como escenario_bosque_01) y el estanque se llena: suena mientras corre
	colocar_jugador(Vector2i(16, 9))
	await avanzar_s(1.0)
	colocar_jugador(junto_estanque)
	var sono_max: float = 0.0
	var db_max: float = -80.0
	var t_arranque: float = -1.0
	var t0: float = reloj.t
	var ultimo_corre: float = 0.0
	while reloj.t - t0 < 90.0:
		await avanzar_s(1.0)
		var o: Vector2 = AguaCorriente3D.oido(junto_estanque)
		sono_max = maxf(sono_max, o.x)
		if r.playing:
			db_max = maxf(db_max, r.volume_db)
			if t_arranque < 0.0:
				t_arranque = reloj.t - t0
		if o.x > 0.0:
			ultimo_corre = reloj.t - t0
	_ok("4.3 al llenarse el estanque suena el sfx nuevo (a los %.0f s de pisar la losa, hasta -%.1f dB)" % [t_arranque, absf(db_max)], t_arranque > 0.0 and db_max > -20.0, "máx volumen lineal %.2f" % sono_max)
	_ok("4.4 sube con el caudal: no empieza a pleno (la intensidad del flujo va de %.1f a 1)" % AguaCorriente3D.INTENSIDAD_FLUJO_MIN, sono_max > 0.3 and sono_max < 1.0, "máx %.2f" % sono_max)
	_ok("4.5 mientras fluye NO es un río por forma: es flujo de la simulación (el estanque se llenó y su casilla central ya no es `c`)", not AguaCorriente3D.es_rio(Vector2i(16, 12)))
	await avanzar_s(4.0)
	_ok("4.6 al calmarse el agua (pasados unos %.0f s del último flujo) se apaga: no suena el bucle" % ultimo_corre, not r.playing and AguaCorriente3D.oido(junto_estanque).x == 0.0, _estado(r) + " | profundidad %.2f" % sim.profundidad_casilla(Vector2i(16, 14)))
	_ok("4.6b y el estanque sigue lleno (calma de verdad, no vacío)", sim.profundidad_casilla(Vector2i(16, 14)) > 0.3, "%.2f" % sim.profundidad_casilla(Vector2i(16, 14)))
	await _descargar()


# ---------------------------------------------------------------------------------------------------------------------
#  5 · Ruinas generadas: el canal/pozo de agua quieta no suena
# ---------------------------------------------------------------------------------------------------------------------

func _ruinas_generadas() -> void:
	var par: Dictionary = Generador.parametros_defecto()
	par.merge(RUINAS_TMP, true)
	var nombre: String = String(RUINAS_TMP["nombre"])
	_ok("5.0 se exportan unas ruinas generadas temporales (%s)" % nombre, bool(Exportador.exportar(Generador.new().generar(par), true)["ok"]))
	await cargar(Exportador.ruta_escena(nombre), false)
	await avanzar_s(3.0)
	var agua: Array = []
	for y in range(Terreno3D.lado_del_mapa()):
		for x in range(Terreno3D.lado_del_mapa()):
			if Terreno3D.es_agua(Vector2i(x, y)):
				agua.append(Vector2i(x, y))
	_ok("5.1 las ruinas generadas traen agua", agua.size() > 0, "%d casillas" % agua.size())
	var o: Vector2i = _orilla(agua[0]) if agua.size() > 0 else Vector2i(-1, -1)
	if o.x >= 0:
		colocar_jugador(o)
		await avanzar_s(4.0)
		var r: AudioStreamPlayer = _rio_de_jugador()
		_ok("5.2 junto al agua quieta de las ruinas generadas NO suena a río", not r.playing, _estado(r))
	await _descargar()
	for ruta in [Exportador.ruta_mapa(nombre), Exportador.ruta_escena(nombre)]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))

extends "res://herramientas/escenario_base.gd"
## 28/11/2026 · PRUEBA DEL SALTO DE CÁMARA AL CRUZAR UNA PUERTA (la cámara por sala, CamaraSalas, en prueba_test2.gd).
## Contexto: al pisar la casilla de una puerta (que no es de ninguna sala de cámara) el límite se soltaba y la cámara, que estaba retenida a ~4 u de la jugadora, se ponía al día de un
## tirón (1,36 u en UN fotograma con el paso normal de 0,053 u). Se arregló dejando el foco con una velocidad máxima mientras se suelta un límite (`CamaraSalas.VELOCIDAD_SOLTAR_FOCO`).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_camara_puertas.gd
## Anda de verdad (teclas) de una sala a la vecina por una puerta N-S y por otra E-O de PruebaPtTabiques y por una puerta de PruebaPtNuevos1 (un nivel «pagina» normal) y comprueba:
##   · el desplazamiento de la cámara por fotograma, desde que la jugadora llega a 3 casillas de la puerta hasta 4 casillas dentro de la sala nueva, no pasa de `TOPE_VECES` × el paso normal de
##     la jugadora (el que mide la propia prueba andando por la sala: ~0,053 u/fotograma con el andar de 1,6 u/s; ~0,037 desde el 15/12, con 1,12 u/s);
##   · el zoom no cambia a trompicones (no pasa de `TOPE_ZOOM` por fotograma);
##   · pasados 3 s de la llegada, la cámara está en la sala nueva (`sala_camara_actual`), su límite es el de esa sala y el encuadre cabe en él.
## Los niveles se leen de mundo/datos_nivel/mapas (PtTabiques y PtNuevos1, que ya existen); no escribe nada.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const CamaraSalas = preload("res://presentacion/camara_salas.gd")
const TOPE_VECES: float = 3.0         ## el tope: 3 × el paso normal de andar
const TOPE_ZOOM: float = 0.05         ## cambio máximo del tamaño de la cámara por fotograma
const DESCARTE: int = 70              ## los primeros fotogramas de `mover_hacia` miden hacia dónde empuja cada tecla y recolocan a la jugadora: no cuentan

var _reg: Array = []
var _grab: bool = false


func _escenario() -> void:
	for par in [["PtTabiques", true], ["PtTabiques", false], ["PtNuevos1", true], ["PtNuevos1", false]]:
		await _cruzar(String(par[0]), bool(par[1]))


func _cruzar(nombre: String, vertical: bool) -> void:
	var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre))
	var m: Dictionary = Exportador.generar_desde_texto(texto)       # 3/12: con TODO lo que guarda el .txt, también el plano fijado (`; plano`)
	var filas: PackedStringArray = m["filas"]
	# una puerta con suelo libre en línea recta 5 casillas a cada lado
	var puerta: Vector2i = Vector2i(-1, -1)
	for pu in m["puertas"]:
		var c: Vector2i = pu["c"]
		var v: bool = filas[c.y][c.x - 1] == "#" and filas[c.y][c.x + 1] == "#"
		if v != vertical:
			continue
		var d: Vector2i = Vector2i(0, 1) if v else Vector2i(1, 0)
		var libre: bool = true
		for k in range(-5, 6):
			var q: Vector2i = c + d * k
			if q.y < 0 or q.x < 0 or q.y >= filas.size() or q.x >= filas[q.y].length() or not ".,g".contains(filas[q.y][q.x]):
				libre = false
		if libre:
			puerta = c
			break
	var etiqueta: String = "%s, puerta %s" % [nombre, "N-S" if vertical else "E-O"]
	if puerta.x < 0:
		print("(sin puerta %s con línea libre en %s: no se prueba)" % ["N-S" if vertical else "E-O", nombre])
		return
	Flags.nuevo()
	Estado.nuevo()
	await cargar(Exportador.ruta_escena(nombre), true)
	await avanzar(40)
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	var d2: Vector2i = Vector2i(0, 1) if vertical else Vector2i(1, 0)
	var desde: Vector2i = puerta + d2 * 5
	var hasta: Vector2i = puerta - d2 * 5
	var enganche: Callable = func() -> void:
		if _grab:
			_reg.append([cam.global_position, cam.size, jugador.position])
	process_frame.connect(enganche)
	colocar_jugador(desde)
	await avanzar(90)
	_reg = []
	_grab = true
	# 20/12: el tope de 14 s para las 10 casillas se pensó para el andar de 1,6 u/s y no dejaba margen: 9,6 casillas en línea recta son 13,8 s,
	# más los 0,6 s en que `mover_hacia` mide hacia dónde empuja cada tecla. Ahora sale de la distancia y de la velocidad real del jugador
	# (1,12 u/s desde el 15/12) con un 25 % para las correcciones de rumbo, que no se acortan con la velocidad. Lo que mide la prueba es la cámara, no el paso.
	var tol: float = 0.4
	var vel: float = float(jugador.get("_vel_andar")) if jugador.get("_vel_andar") != null and float(jugador.get("_vel_andar")) > 0.0 else 1.12
	var tope_s: float = (float((hasta - desde).length()) - tol) * Terreno3D.casilla / vel * 1.25 + 0.6
	var llego: bool = await mover_hacia(hasta, tope_s, tol)
	_grab = false
	process_frame.disconnect(enganche)
	# tramo que cuenta: de 3 casillas antes de la puerta a 4 dentro de la sala nueva
	var paso_normal: Array = []
	var primero: int = -1
	var ultimo: int = _reg.size() - 1
	for i in range(1, _reg.size()):
		var dj: float = Vector2((_reg[i][2] as Vector3).x - (_reg[i - 1][2] as Vector3).x, (_reg[i][2] as Vector3).z - (_reg[i - 1][2] as Vector3).z).length()
		var cj: Vector2i = Terreno3D.celda_de(_reg[i][2])
		var dist_puerta: float = Vector2(cj - puerta).length()
		if i > DESCARTE and dj > 0.0 and dist_puerta > 4.5 and primero < 0:
			paso_normal.append(dj)
		if primero < 0 and i > DESCARTE and dist_puerta <= 3.0:
			primero = i
		if primero >= 0 and cj == hasta - d2:
			ultimo = i
			break
	paso_normal.sort()
	# 20/12: si no hay muestras, el paso de reserva ya no es el 0,053 fijo (1,6 u/s ÷ 30 fps, el andar antiguo): sale de la velocidad real de la jugadora
	# (`_vel_andar`, 1,12 u/s desde el 15/12) por la duración media de un fotograma medida por el reloj de la prueba.
	var paso_reserva: float = float(jugador.get("_vel_andar")) * reloj.t / maxf(float(reloj.fotogramas), 1.0)
	var normal: float = float(paso_normal[paso_normal.size() / 2]) if not paso_normal.is_empty() else paso_reserva
	var mx: float = 0.0
	var mx_zoom: float = 0.0
	for i in range(maxi(primero, 1), ultimo + 1):
		mx = maxf(mx, (_reg[i][0] as Vector3).distance_to(_reg[i - 1][0]))
		mx_zoom = maxf(mx_zoom, absf(float(_reg[i][1]) - float(_reg[i - 1][1])))
	_ok("%s: llega al otro lado andando" % etiqueta, llego and primero >= 0, "llego=%s primero=%d, acaba en %s (meta %s) con %d fotogramas grabados" % [str(llego), primero, str(celda_jugador()), str(hasta), _reg.size()])
	print("MEDIDA %s: paso normal de la jugadora %.3f u/fotograma (%s); máximo de la cámara %.3f u/fotograma (%.1f veces); máximo cambio de zoom %.4f; %d fotogramas" % [etiqueta, normal,
		("mediana de %d muestras" % paso_normal.size()) if not paso_normal.is_empty() else "sin muestras: de _vel_andar", mx, mx / normal, mx_zoom, ultimo - primero + 1])
	_ok("%s: la cámara no pasa de %.0f × el paso normal por fotograma (tope %.3f u, máximo %.3f)" % [etiqueta, TOPE_VECES, TOPE_VECES * normal, mx], mx <= TOPE_VECES * normal)
	_ok("%s: el zoom no da saltos (máximo %.4f por fotograma)" % [etiqueta, mx_zoom], mx_zoom <= TOPE_ZOOM)
	# al final, encuadrando la sala nueva
	await avanzar_s(3.0)
	var salas: Array = maqueta.get("_salas_camara")
	var esperada: int = -1
	var celda: Vector2i = celda_jugador()
	for i in range(salas.size() - 1, -1, -1):
		if (salas[i] as Rect2i).has_point(celda):
			esperada = i
			break
	var actual: int = int(maqueta.call("sala_camara_actual"))
	_ok("%s: pasados 3 s la cámara está en la sala nueva (la de %s: %d, la cámara tiene %d)" % [etiqueta, str(celda), esperada, actual], esperada >= 0 and actual == esperada)
	if esperada >= 0:
		var consts: Dictionary = (maqueta.get_script() as Script).get_script_constant_map()
		var lado: float = float(consts["S"])
		var alto: float = float(consts["ALTO"])
		var mapa: Rect2 = maqueta.get("_limites_mapa_cam")
		var destino: Rect2 = CamaraSalas.rect_sala(salas[esperada], lado, mapa)
		var lim: Rect2 = maqueta.get("_limites_vista_cam")
		var iguales: bool = lim.position.distance_to(destino.position) < 0.15 and lim.size.distance_to(destino.size) < 0.15
		_ok("%s: su límite de vista es el de la sala nueva" % etiqueta, iguales, "límite %s, sala %s" % [str(lim), str(destino)])
		var foco: Vector3 = maqueta.get("_foco")
		var vista: Rect2 = CamaraSalas.huella_desde_foco(cam, foco, alto)
		var dentro: Vector3 = CamaraSalas.limitar(foco, lim, vista)
		_ok("%s: el encuadre cabe en esa sala (la cámara no está retenida fuera de su sitio)" % etiqueta, Vector2(dentro.x - foco.x, dentro.z - foco.z).length() < 0.1, "foco %s, dentro %s" % [str(foco), str(dentro)])
	maqueta.get_parent().remove_child(maqueta)
	maqueta.queue_free()
	maqueta = null
	await avanzar(5)

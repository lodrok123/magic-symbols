extends "res://laboratorios/piloto_v7/piloto_arte_v7.gd"
## PILOTO DE ARTE V8 (5/12/2026). Plan: docs/PLAN_PILOTO_ARTE_V8_2026-12-05.md. Objetivo de Pablo: «un mundo que apetezca explorar y descubrir».
## La V7 se queda como está. Aquí cambia el MAPA (PilotoArteV8, 40 × 40, escrito por herramientas/piloto_v8/plano_v8.py a partir del plano
## aprobado): seis salas separadas por masa de bosque que tapa la vista, hitos que se ven de lejos, rincones fuera del camino y nueve puzles
## aceptados del catálogo del generador repartidos por el escenario.
## El vestido es el de la V7 (misma luz, materiales, suelo, hierba y agua): solo se le dan otras ANCLAS (ver piloto_arte_v4.gd) y tres reglas nuevas:
##   1) dentro de la huella de un puzle no se viste nada y sus paredes son matorral bajo, no árboles (el puzle ha de leerse entero);
##   2) nada alto justo al sur de un suelo que se pisa (la cámara mira al norte): ahí la masa es matorral, y el muro de árboles queda al fondo;
##   3) el relieve se aplana en los puzles (las piezas del juego van a ras de suelo);
##   4) ningún árbol tan alto que su sombra de tarde llegue a un claro: la masa sube en escalón al alejarse del claro por el lado del sol.
## El agua no se toca (decisión de Pablo): solo cambia por dónde corre el río, que lo dicen las letras del mapa.

## Huellas de los puzles en casillas (las mismas de plano_v8.py).
const HUELLAS: Array[Rect2i] = [Rect2i(1, 24, 11, 7), Rect2i(23, 24, 3, 2), Rect2i(26, 22, 7, 6), Rect2i(29, 30, 5, 3), Rect2i(26, 9, 5, 6),
	Rect2i(20, 14, 7, 2), Rect2i(1, 3, 11, 8), Rect2i(26, 2, 7, 6), Rect2i(21, 27, 5, 6)]
## Ramales además de los dos de la V4: [puntos (casillas), ancho relativo].
var RAMALES_V8: Array = [
	[[Vector2(18.5, 15.5), Vector2(25.0, 15.6), Vector2(31.0, 14.9), Vector2(34.2, 14.7)], 0.55],       # al mirador del recodo
	[[Vector2(34.5, 15.6), Vector2(34.5, 20.0), Vector2(34.5, 26.4), Vector2(33.0, 28.2)], 0.45],       # vado y atajo al castro
	[[Vector2(14.5, 34.5), Vector2(19.0, 34.5), Vector2(22.6, 34.6)], 0.40],                            # senda tapada a la bocamina
]
var _matorrales_v8 := 0
var _aclarados_v8 := 0
var _rebajados_v8 := 0
var _cierres_v8 := 0
var _riberas_masa_v8 := 0


func _ready() -> void:
	_anclas_v8()
	super._ready()
	print("V8: mapa %d × %d, %d puzles, %d casillas de masa en matorral, %d árboles aclarados en el interior de la masa, %d rebajados para no sombrear un claro, %d árboles de borde con matas de cierre" % [_lado, _lado, HUELLAS.size(), _matorrales_v8, _aclarados_v8, _rebajados_v8, _cierres_v8])


## Las anclas de la composición para el mapa PilotoArteV8 (casillas, norte arriba). Mismo significado que en piloto_arte_v4.gd / v5 / v7.
func _anclas_v8() -> void:
	RUTA = [Vector2(12.5, 35.6), Vector2(12.5, 33.5), Vector2(12.5, 31.5), Vector2(12.6, 30.5), Vector2(13.2, 29.5), Vector2(13.5, 28.5), Vector2(13.5, 27.5),
		Vector2(14.5, 26.2), Vector2(15.5, 24.5), Vector2(16.9, 22.8), Vector2(17.5, 22.0), Vector2(17.5, 19.0), Vector2(17.6, 17.2), Vector2(18.0, 15.2),
		Vector2(18.0, 13.0), Vector2(18.0, 10.9), Vector2(18.0, 9.0), Vector2(18.0, 7.6)]
	RAMAL_CASTRO = [Vector2(15.5, 24.5), Vector2(20.0, 25.4), Vector2(24.5, 25.5), Vector2(27.5, 27.6), Vector2(30.0, 28.8)]
	RAMAL_BRASERO = [Vector2(17.6, 16.2), Vector2(13.0, 15.6), Vector2(9.5, 15.2), Vector2(6.5, 13.4)]      # a la hondonada del roble
	MONTICULOS = []
	VISTAS = [[Vector2i(12, 35), 0.0], [Vector2i(15, 24), 0.0], [Vector2i(17, 16), 0.0], [Vector2i(18, 8), 0.0], [Vector2i(30, 29), 0.0], [Vector2i(6, 13), 0.0], [Vector2i(34, 14), 0.0]]
	TZ0 = Vector2(13, 4)
	TZ1 = Vector2(25, 11)
	ALTAR = Vector2(18.0, 7.4)
	ESC = Vector2(17, 11)
	PUENTE = Vector3(17.5, 19.0, 22.0)
	CASA = Vector2(32.4, 28.9)
	BRASERO = Vector2(28.4, 28.6)              # la hoguera del castro: el punto cálido que se ve desde la pradera (hito C)
	BANCO = Vector2(27.3, 29.8)
	COFRE = Vector2(5.6, 16.4)                 # a la vista al otro lado de la poza (rincón a)
	PETROGLIFO_ENTRADA = Vector2(10.4, 34.4)
	MENHIR_CRUCE = Vector2(14.2, 23.6)         # el menhir alto de la pradera (hito D)
	ARBOLES_TERRAZA = [Vector2(22.6, 5.6), Vector2(14.6, 7.6)]
	RIBERA_Z = Vector2(14.5, 24.0)
	RIBERA_N = 2600
	# Árboles con nombre: enmarcan cada sala por el fondo y los lados. [x, z, variante, alto]
	ARBOLES_NOMBRE = [
		[8.4, 33.6, 3, 13.0], [16.2, 33.4, 2, 10.5], [9.4, 36.3, 8, 7.0],
		[20.6, 23.2, 4, 10.0], [11.2, 26.4, 8, 7.0], [19.4, 26.5, 8, 6.5],
		[12.4, 17.3, 2, 12.0], [24.6, 17.2, 1, 11.0], [22.3, 16.6, 8, 7.0],
		[27.3, 30.6, 3, 12.5], [35.3, 29.4, 2, 11.0], [34.4, 26.6, 8, 7.0],
		[3.2, 12.6, 4, 11.0], [8.6, 13.4, 2, 10.5], [3.6, 15.4, 8, 7.0],
		[36.4, 14.4, 4, 10.0], [21.4, 35.6, 2, 10.0],
	]
	# Roquedos. [x, z, variante, alto, sólido]
	ROQUEDOS = [
		[9.4, 33.0, 4, 1.1, true], [15.6, 35.6, 2, 0.9, false], [10.4, 23.4, 3, 1.2, true], [19.6, 23.6, 1, 0.8, false],
		[13.4, 15.6, 4, 1.2, true], [23.4, 16.6, 2, 1.0, false], [26.6, 16.4, 4, 1.4, true], [33.4, 27.4, 3, 1.2, true],
		[27.6, 31.6, 3, 1.1, true], [7.6, 11.6, 2, 1.0, false], [3.6, 13.8, 4, 1.5, true], [35.6, 15.8, 2, 0.9, false],
		[24.4, 34.4, 3, 1.1, true], [31.4, 3.6, 1, 0.8, false],
	]
	MADERA_CAIDA = [[11.4, 25.6, 3.0, 2.1], [7.4, 14.6, 2.4, 1.0], [32.6, 26.6, 2.8, 2.6], [16.4, 36.2, 2.6, 0.5]]
	DERIVA = [[10.6, 22.6, 0.5, 0], [21.4, 22.4, 2.3, 1], [13.6, 17.6, 1.1, 0], [24.4, 17.6, 2.9, 1], [32.4, 15.6, 0.3, 0], [6.4, 16.4, 1.9, 1]]
	BOLOS = [[19.6, 22.4, 5, 1.3], [14.6, 17.4, 2, 0.8], [26.4, 16.6, 4, 1.1], [31.6, 15.8, 1, 0.7], [36.4, 15.8, 3, 0.9], [4.6, 16.6, 2, 0.6]]
	# Relieve: colinas (x, z, radio mayor u, alto u). Altas en la masa, suaves en las salas.
	COLINAS = [
		Vector4(5.0, 35.0, 6.6, 1.65), Vector4(18.5, 29.5, 5.7, 1.40), Vector4(31.0, 35.5, 7.0, 2.0), Vector4(37.0, 24.0, 6.5, 1.8),
		Vector4(10.5, 24.6, 4.5, 0.80), Vector4(36.0, 10.0, 7.0, 2.0), Vector4(8.0, 2.0, 7.0, 2.0), Vector4(22.0, 1.5, 7.0, 2.1),
		Vector4(1.5, 13.0, 5.0, 1.4), Vector4(11.0, 12.0, 4.6, 1.15), Vector4(37.5, 33.0, 7.0, 2.0), Vector4(25.5, 12.0, 4.5, 1.2), Vector4(16.0, 30.5, 4.0, 1.1)]
	LOMAS_TERRAZA = [Vector4(14.0, 6.8, 4.3, 0.75), Vector4(22.2, 6.7, 4.0, 1.05), Vector4(21.8, 9.0, 2.6, 0.45)]
	AFLORA_TERRAZA = [Vector4(14.5, 5.4, 4, 0.95), Vector4(22.2, 6.6, 3, 1.0), Vector4(22.0, 9.4, 2, 0.65)]
	LOMOS_V7 = [Vector4(9.4, 33.6, 4.5, 0.90), Vector4(20.2, 23.6, 5.5, 0.90), Vector4(9.0, 14.0, 4.0, 0.65), Vector4(33.6, 30.2, 4.0, 0.60)]
	VAGUADA_V7 = Vector2(12.8, 32.6)
	HOMBRO_V7 = Vector2(22.0, 8.8)
	ROBLE_HITO = Vector2(5.0, 11.7)            # el roble gigante de la hondonada (hito B)
	ESQUINA_POZA = Rect2(0.5, 21.8, 7.5, 2.4)
	HOJAS_CENTRO = Vector2(16.0, 24.0)
	# Claros de luz: [x, z, radio x, radio z]. Fuera de ellos manda la sombra del dosel: el paso del roble y las sendas tapadas quedan oscuros.
	CLAROS = [
		[12.2, 34.6, 3.2, 2.4],       # claro de entrada
		[15.0, 24.5, 4.6, 2.4],       # pradera de la ribera
		[17.4, 22.4, 1.8, 1.3],       # acceso sur del puente
		[18.0, 16.2, 4.6, 2.0],       # orilla norte
		[18.0, 13.2, 2.2, 1.5],       # pie de la escalera
		[18.0, 7.2, 3.4, 3.0],        # santuario
		[30.6, 28.8, 3.8, 3.0],       # castro
		[6.0, 13.0, 2.6, 2.4],        # hondonada del roble
		[34.0, 14.6, 2.2, 1.6],       # mirador del recodo
		[23.2, 34.8, 1.8, 1.4],       # bocamina
		[5.6, 16.6, 1.6, 1.2],        # el cofre de la poza
		[29.0, 4.2, 2.4, 1.6],        # arboleda del cristal
		[6.0, 7.0, 2.6, 2.0],         # sala del farol
		[29.0, 26.0, 3.0, 1.4],       # contrafuego
	]
	CALZADAS = [Vector3(12.5, 33.0, 0.1), Vector3(13.5, 28.2, -0.3), Vector3(15.6, 24.4, 0.6), Vector3(17.5, 22.6, 0.0), Vector3(17.6, 16.6, 0.1), Vector3(18.0, 13.6, 0.0)]
	AFLORAMIENTOS = [Vector4(20.2, 24.0, 3, 1.25), Vector4(9.2, 14.2, 2, 0.85), Vector4(34.6, 31.2, 5, 1.20)]
	GRUPOS = [Vector2(9.6, 34.2), Vector2(15.4, 33.4), Vector2(10.6, 24.6), Vector2(20.4, 25.8), Vector2(13.2, 16.4), Vector2(23.8, 16.6), Vector2(7.4, 12.6),
		Vector2(4.4, 14.6), Vector2(28.2, 30.6), Vector2(34.6, 30.4), Vector2(35.4, 14.4), Vector2(22.4, 35.6), Vector2(30.2, 4.2), Vector2(14.4, 28.4)]
	SITIOS_PARADA = [Vector2(5.6, 16.4), Vector2(34.0, 14.6), Vector2(30.0, 28.6), Vector2(23.2, 34.8), Vector2(5.6, 13.0), Vector2(6.0, 30.5), Vector2(29.0, 26.0)]
	CEBOS_GLIFO = [[14.4, 26.6, 0.4, 0.48], [17.0, 14.4, 1.9, 0.52], [26.4, 25.4, 1.1, 0.50], [20.4, 16.6, 2.6, 0.62], [33.4, 14.6, 0.7, 0.50]]
	HOJAS_GRANDES = [[9.6, 22.8], [19.4, 22.5], [15.2, 17.6], [20.6, 17.5], [7.6, 16.5]]
	SETAS_BRILLO = [[15.4, 28.5], [14.4, 28.4], [13.4, 29.6], [12.5, 30.6], [10.4, 31.4], [19.4, 34.5], [21.4, 34.4], [9.4, 15.4], [4.4, 12.4], [27.4, 15.6],
		[34.5, 22.5], [34.5, 25.0], [31.5, 8.4], [33.5, 10.5], [28.5, 13.4], [16.4, 26.4]]
	# Flores en masa, una especie por sala: lavanda en la entrada y la bocamina, margaritas en la ribera, lupinos en la subida, la terraza y el castro.
	FLORES = [
		[9.6, 34.6, 0.9, 2.2, 54, "lavanda"], [15.0, 35.0, 2.4, 1.8, 40, "lavanda"], [11.0, 33.0, 0.4, 1.6, 26, "lavanda"], [22.4, 35.6, 0.2, 1.2, 18, "lavanda"],
		[11.4, 24.6, 0.1, 2.8, 44, "margarita"], [18.6, 25.4, 2.9, 2.6, 40, "margarita"], [13.4, 23.2, 0.3, 2.0, 30, "margarita"],
		[14.4, 16.0, 0.1, 2.6, 34, "margarita"], [22.2, 16.4, 2.9, 2.4, 30, "margarita"], [7.6, 14.6, 0.6, 1.6, 30, "margarita"],
		[15.6, 14.4, 0.2, 1.6, 28, "lupino"], [15.0, 9.4, 0.3, 1.8, 30, "lupino"], [21.4, 9.6, 2.8, 1.8, 30, "lupino"], [18.0, 4.6, 0.0, 2.2, 26, "lupino"],
		[33.8, 29.6, 0.5, 1.8, 30, "lupino"], [28.4, 27.2, 0.2, 1.6, 22, "lupino"], [35.2, 14.6, 0.4, 1.4, 22, "lupino"],
	]


func _preparar_tramos() -> void:
	super._preparar_tramos()
	for r in RAMALES_V8:
		var puntos: Array = r[0]
		for i in puntos.size() - 1:
			_tramos.append([(puntos[i] as Vector2) * S, (puntos[i + 1] as Vector2) * S, float(r[1])])


# ---------------------------------------------------------------------------------------------------------------------
#  Reglas nuevas
# ---------------------------------------------------------------------------------------------------------------------

func _en_puzle(c: Vector2i, margen: int = 0) -> bool:
	for h in HUELLAS:
		if h.grow(margen).has_point(c):
			return true
	return false


## Distancia (u) a la huella de puzle más cercana (0 dentro).
func _dist_puzle(p: Vector2) -> float:
	var d := 10000.0
	for h in HUELLAS:
		d = minf(d, _dist_rect(p, Vector2(h.position) * S, Vector2(h.end) * S))
	return d


## Regla 1: dentro de un puzle no se viste nada.
func _libre(p: Vector2, margen: float = 1.3) -> bool:
	if _en_puzle(Vector2i(floori(p.x / S), floori(p.y / S))):
		return false
	return super._libre(p, margen)


## Playtest del 5/12 (Pablo: «la junta de la orilla es antinatural, conviven dos texturas»): la orilla natural (playa de cantos y talud) solo se montaba en las casillas
## de suelo; donde el río toca la MASA de bosque (`#`) quedaba el costado naranja del bloque, recto, pegado a la playa de la casilla de al lado. En la V8 el río pasa
## entre masas, así que esas aristas también llevan orilla natural: una sola textura a lo largo de toda la ribera.
func _montar_orilla_natural(bordes: Array, mat_lado: Material, y_bajo: float) -> void:
	var todas: Array = bordes.duplicate()
	for z in _lado:
		for x in _lado:
			var c := Vector2i(x, z)
			if _letra(c) != "#":
				continue
			for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _en_mapa(c + v) and _letra(c + v) == "~":
					todas.append({"c": c, "v": v, "y_alto": ALTO, "y_bajo": y_bajo, "perfil": "natural"})
					_riberas_masa_v8 += 1
	super._montar_orilla_natural(todas, mat_lado, y_bajo)


## Regla 3: el relieve se aplana en los puzles y a su alrededor.
func _componer_relieve_v7() -> void:
	super._componer_relieve_v7()
	for iz in _rejilla:
		for ix in _rejilla:
			var k := smoothstep(0.35, 2.6, _dist_puzle(Vector2(ix, iz) * _paso_v5))
			if k < 1.0:
				_alturas_bajas_v5[iz * _rejilla + ix] *= k


## Regla 4: el alto máximo de un árbol en `p` (u de mundo) para que su sombra no entre en un claro. El sol de la tarde es bajo (31°): la sombra
## mide 1,7 veces el alto. Se camina desde el árbol en la dirección de la sombra hasta dar con un claro.
func _alto_sin_sombrear(p: Vector2) -> float:
	var hacia_sol: Vector3 = Basis.from_euler(SOL_GIRO * PI / 180.0).z.normalized()
	var h := Vector2(hacia_sol.x, hacia_sol.z)
	var pendiente := hacia_sol.y / maxf(h.length(), 0.001)
	var dir := -h.normalized()
	var t := 1.0
	while t < 26.0:
		if _claro(p + dir * t) > 0.30:
			return maxf(t - 1.2, 0.0) * pendiente      # la copa es ancha: se le quita su radio
		t += 0.8
	return 1000.0


## Reglas 1, 2 y 4 sobre la masa del bosque (las casillas `#`, que llegan aquí con `solido` a false desde `_bosque`).
func _arbol(q: Vector2, variante: int, alto: float, solido: bool = true) -> void:
	var tope := _alto_sin_sombrear(q * S)
	if solido:
		if tope < alto:
			_rebajados_v8 += 1
		super._arbol(q, variante, clampf(tope, 5.5, alto), solido)
		return
	var c := Vector2i(floori(q.x), floori(q.y))
	var p := q * S
	var en_puzle := _en_puzle(c)
	var suelo_al_norte := false
	for d in [1, 2]:
		var v := c + Vector2i(0, -d)
		if _en_mapa(v) and _letra(v) != "#":
			suelo_al_norte = true
	if tope < alto:
		_rebajados_v8 += 1
		alto = tope
	if en_puzle or suelo_al_norte or alto < 5.0:
		_matorrales_v8 += 1
		var y := ALTO
		# Matorral cerrado: una mata por casilla (a la altura de la cintura en los puzles, para que se lean enteros desde el sur) y, de vez en
		# cuando, una roca musgosa pequeña o un helecho que rompe la fila.
		_v4_pieza(PN + "pn_fantasyforest_bush%d.tscn" % _rng.randi_range(1, 3), Vector3(p.x, y - 0.08, p.y), _rng.randf_range(0.85, 1.2) if en_puzle else _rng.randf_range(1.1, 1.7), "arbusto")
		var azar := _rng.randf()
		if azar < 0.16:
			super._v4_pieza(PN + "pn_fantasyforest_mossyrock_%d.tscn" % _rng.randi_range(1, 5), Vector3(p.x + _rng.randf_range(-0.5, 0.5), y - 0.22, p.y + _rng.randf_range(-0.4, 0.4)), _rng.randf_range(0.30, 0.60), "roca")
		elif azar < 0.70:
			_v4_pieza(SH + "shd_fern_01.tscn", Vector3(p.x + _rng.randf_range(-0.7, 0.7), y - 0.03, p.y + _rng.randf_range(0.2, 0.8)), _rng.randf_range(0.5, 0.9), "helecho")
		return
	# En el interior de la masa (ningún suelo a 3 casillas) sobra un tercio de los árboles: no se ven los pies y las copas ya cierran.
	var hondo := true
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var v := c + Vector2i(dx, dy)
			if _en_mapa(v) and _letra(v) != "#":
				hondo = false
	if hondo and (c.x * 7 + c.y * 13) % 3 == 0:
		_aclarados_v8 += 1
		return
	super._arbol(q, variante, alto, solido)
	# Playtest del 5/12 (Pablo: «hay que hacer un bloqueo más estrecho, parecería que puedo pasar»): entre dos troncos del borde de la masa se veía
	# suelo limpio y se leía como un paso. Todo árbol de muro que toca suelo pisable lleva una mata a sus pies y otra hacia la casilla de muro vecina.
	var toca_suelo := false
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var v := c + Vector2i(dx, dy)
			if _en_mapa(v) and not ["#", "~", " "].has(_letra(v)):
				toca_suelo = true
	if toca_suelo:
		_cierres_v8 += 1
		var y := ALTO
		_v4_pieza(PN + "pn_fantasyforest_bush%d.tscn" % _rng.randi_range(1, 3), Vector3(p.x + _rng.randf_range(-0.2, 0.2), y - 0.08, p.y + _rng.randf_range(-0.2, 0.2)), _rng.randf_range(1.25, 1.7), "arbusto")
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			if _en_mapa(c + d) and _letra(c + d) == "#":
				_v4_pieza(PN + "pn_fantasyforest_bush%d.tscn" % _rng.randi_range(1, 3), Vector3(p.x + d.x * S * 0.5 + _rng.randf_range(-0.15, 0.15), y - 0.10, p.y + d.y * S * 0.5 + _rng.randf_range(-0.15, 0.15)), _rng.randf_range(1.0, 1.4), "arbusto")


# ---------------------------------------------------------------------------------------------------------------------
#  Hitos y rincones que no tenía el mapa de la V7
# ---------------------------------------------------------------------------------------------------------------------

func _componer() -> void:
	super._componer()
	_hitos_v8()


## Los hitos propios del mapa PilotoArteV8 (aparte para que el aspecto de los bosques generados, laboratorios/piloto_gen, no los ponga).
func _hitos_v8() -> void:
	var estado := _rng.state
	_rng.seed = 812205
	# Hito E · mirador del recodo: una piedra fita alta junto al vado, que asoma sobre la orilla norte.
	var qm := Vector2(35.7, 13.6) * S
	_modelo("menhir_a", Vector3(qm.x, _y_suelo(qm) - 0.3, qm.y), 2.2, 1.55)
	_modelo("bloque_d", Vector3(qm.x - 0.9, _y_suelo(qm) - 0.1, qm.y + 0.5), 1.0, 1.0)
	_modelo("bloque_b", Vector3(qm.x + 0.8, _y_suelo(qm) - 0.12, qm.y + 0.6), 2.0, 0.9)
	_roca(Vector2(36.6, 14.4), 3, 0.9, false)
	# Rincón c · repisa tras el mirador y rincón d · hueco del roble: una piedra grabada pequeña que brilla, medio escondida.
	for d in [[36.4, 15.4, 0.9], [3.6, 13.9, 2.2]]:
		var q := Vector2(d[0], d[1]) * S
		_modelo("petroglifo_b", Vector3(q.x, _y_suelo(q) - 0.10, q.y), float(d[2]), 0.45, "petroglifo_brilla")
		_brillos.append(Vector3(q.x, _y_suelo(q) + 0.45, q.y))
	# Bocamina: dos piedras fitas por jambas y sillares caídos en la boca de la vía de la vagoneta.
	for lado in [-1.0, 1.0]:
		var q := Vector2(23.5 + lado * 0.95, 33.15) * S
		_modelo("menhir_b", Vector3(q.x, _y_suelo(q) - 0.2, q.y), _rng.randf() * TAU, 0.78)
		_modelo("bloque_%s" % "bd"[_rng.randi() % 2], Vector3(q.x + lado * 0.7, _y_suelo(q) - 0.12, q.y + 0.5), _rng.randf() * TAU, 0.8)
	_rng.state = estado


func _atmosfera() -> void:
	super._atmosfera()
	_farol_v8()


func _farol_v8() -> void:
	# El farol de la bocamina: la única luz cálida de la senda tapada, que se ve desde el claro de entrada.
	var q := Vector2(23.5, 33.3) * S
	var farol := OmniLight3D.new()
	farol.name = "FarolDeLaBocaminaV8"
	farol.light_color = Color(1.0, 0.62, 0.26)
	farol.light_energy = 1.6
	farol.omni_range = 4.2
	farol.omni_attenuation = 1.4
	farol.position = Vector3(q.x, _y_suelo(q) + 1.5, q.y)
	_atm.add_child(farol)


func poner_piloto(si: bool) -> void:
	super.poner_piloto(si)
	if si and luz_blanca:
		_aplicar_luz_blanca(true)
	_cerca_camara_decorado(CERCA_CAMARA if si else 0.0)
	_rotulo_v8()


## 10/12 (Pablo: «¿por qué aparece una banda amarilla abajo?»): los árboles grandes del decorado base (SM_BigTree3, Kapokier, árbol viejo…)
## llevan el material de Ocluso3D, que solo aclara el círculo de la jugadora. Con la cámara A girada, su copa queda pegada a la cámara y
## tapa la franja de abajo de la pantalla. Aquí se desvanecen con trama a menos de CERCA_CAMARA de la cámara (uniform nuevo, apagado en el juego).
const CERCA_CAMARA: float = 5.0

func _cerca_camara_decorado(valor: float) -> void:
	var hechos: Dictionary = {}
	for nombre in ["Decorado", "ArteFondoBosque", "ArteEntorno"]:
		var raiz := get_node_or_null(nombre)
		if raiz == null:
			continue
		for obj in raiz.find_children("*", "GeometryInstance3D", true, false):
			var gi := obj as GeometryInstance3D
			var mats: Array = [gi.material_override]
			var malla: Mesh = (gi as MeshInstance3D).mesh if gi is MeshInstance3D else ((gi as MultiMeshInstance3D).multimesh.mesh if gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null else null)
			if malla != null:
				for i in malla.get_surface_count():
					mats.append(malla.surface_get_material(i))
					if gi is MeshInstance3D:
						mats.append((gi as MeshInstance3D).get_surface_override_material(i))
			for m in mats:
				if m is ShaderMaterial and not hechos.has(m) and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader.code.contains("cerca_camara"):
					hechos[m] = true
					(m as ShaderMaterial).set_shader_parameter("cerca_camara", valor)
	print("V8: %d materiales del decorado se desvanecen cerca de la cámara (%.1f u)" % [hechos.size(), valor])


func _rotulo_v8() -> void:
	if _rotulo_v4 != null:
		_rotulo_v4.text = (("PILOTO DE ARTE V8 · un mundo que apetezca explorar · luz " + ("BLANCA" if luz_blanca else "de tarde")) if piloto_activo else "BASE · laboratorio sin vestir") + "\nCtrl+F1 comparar · Ctrl+F3 luz blanca / de tarde · Ctrl+1..7 visitar · Ins cámara · Esc cursor"


# ---------------------------------------------------------------------------------------------------------------------
#  LUZ BLANCA (10/12/2026, Pablo: «esta sombra no es muy natural. Prueba con una iluminación más blanca»)
# ---------------------------------------------------------------------------------------------------------------------
## Lo que hacía la sombra azul turquesa: el ambiente salía entero del cielo azul (top 0,32/0,52/0,85), la sombra del suelo restaba
## rojo a propósito (SOMBRA_SUELO_V7 con rojo negativo, «que vire a azul violeta») y follaje y piedra llevan una luz de cielo azul.
## Con la luz blanca: sol de tierra casi blanco, sombra del suelo neutra con algo de rebote, ambiente gris claro, bruma gris y sin
## saturación extra. El sol y los materiales del AGUA no se tocan (contrato del agua); el ambiente del entorno sí le llega.
## Ctrl+F3 alterna con la luz de tarde de la V7, en caliente.
@export var luz_blanca: bool = true
const SOL_BLANCO: Color = Color(1.0, 0.96, 0.90)
const SOL_BLANCO_ENERGIA: float = 2.0
const SOL_BLANCO_MAT: Vector3 = Vector3(1.0, 0.96, 0.90)
const SOMBRA_SUELO_BLANCA: Vector3 = Vector3(0.07, 0.07, 0.075)     ## rebote neutro en la sombra del suelo (× el sol); con 0,16 la sombra casi no se leía
const CIELO_BLANCO: Vector3 = Vector3(0.66, 0.70, 0.74)             ## luz de cielo de follaje y corteza en la sombra: gris apenas frío
const CIELO_PIEDRA_BLANCO: Vector3 = Vector3(0.70, 0.71, 0.73)
const BRUMA_BLANCA: Vector3 = Vector3(0.72, 0.76, 0.79)
const AMBIENTE_BLANCO: Color = Color(0.80, 0.82, 0.86)
const AMBIENTE_BLANCO_ENERGIA: float = 0.36
var _mats_luz: Array[ShaderMaterial] = []
var _luz_tarde_guardada: Dictionary = {}


func _poner_luz_material(mat: ShaderMaterial) -> void:
	super._poner_luz_material(mat)
	if not _mats_luz.has(mat):
		_mats_luz.append(mat)
	if luz_blanca and piloto_activo:
		_luz_blanca_en(mat)


func _luz_blanca_en(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("color_sol", SOL_BLANCO_MAT)
	# La piedra lleva su propio cielo (CIELO_PIEDRA_V7, un poco violeta).
	var era_piedra := _v3(mat.get_shader_parameter("color_cielo")).is_equal_approx(CIELO_PIEDRA_V7)
	mat.set_shader_parameter("color_cielo", CIELO_PIEDRA_BLANCO if era_piedra else CIELO_BLANCO)
	mat.set_shader_parameter("color_bruma", BRUMA_BLANCA)


## Un parámetro de color de shader puede llegar como Color o como Vector3 (o null si nunca se puso).
func _v3(x: Variant) -> Vector3:
	if x is Vector3:
		return x
	if x is Color:
		return Vector3((x as Color).r, (x as Color).g, (x as Color).b)
	return Vector3.ZERO


func _aplicar_luz_blanca(si: bool) -> void:
	if _sol_tarde == null:
		return
	if _luz_tarde_guardada.is_empty():
		_luz_tarde_guardada = {"sol": _sol_tarde.light_color, "energia": _sol_tarde.light_energy, "amb_fuente": _env.ambient_light_source,
			"amb_color": _env.ambient_light_color, "amb_energia": _env.ambient_light_energy, "amb_cielo": _env.ambient_light_sky_contribution,
			"saturacion": _env.adjustment_saturation, "bruma": _env.fog_light_color}
	var g := _luz_tarde_guardada
	_sol_tarde.light_color = SOL_BLANCO if si else g["sol"]
	_sol_tarde.light_energy = SOL_BLANCO_ENERGIA if si else g["energia"]
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if si else g["amb_fuente"]
	_env.ambient_light_color = AMBIENTE_BLANCO if si else g["amb_color"]
	_env.ambient_light_energy = AMBIENTE_BLANCO_ENERGIA if si else g["amb_energia"]
	_env.ambient_light_sky_contribution = 0.0 if si else g["amb_cielo"]
	_env.adjustment_saturation = 1.0 if si else g["saturacion"]
	_env.fog_light_color = Color(BRUMA_BLANCA.x, BRUMA_BLANCA.y, BRUMA_BLANCA.z) if si else g["bruma"]
	_mat_suelo.set_shader_parameter("v4_sombra", SOMBRA_SUELO_BLANCA if si else SOMBRA_SUELO_V7)
	for mat in _mats_luz:
		if si:
			_luz_blanca_en(mat)
		else:
			var piedra := _v3(mat.get_shader_parameter("color_cielo")).is_equal_approx(CIELO_PIEDRA_BLANCO)
			mat.set_shader_parameter("color_sol", COLOR_SOL_MAT)
			mat.set_shader_parameter("color_cielo", CIELO_PIEDRA_V7 if piedra else CIELO_V7)
			mat.set_shader_parameter("color_bruma", BRUMA_V7)
	# Las copas propias de la V7 (v7_copa) tienen su luz de cielo aparte.
	for obj in find_children("*", "GeometryInstance3D", true, false):
		var gi := obj as GeometryInstance3D
		var m: Material = _material_de(gi)
		if m is ShaderMaterial and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader.resource_path.ends_with("v7_copa.gdshader") and not _mats_luz.has(m):
			_mats_luz.append(m)
			if si:
				_luz_blanca_en(m)
	print("V8: luz %s (%d materiales)" % ["BLANCA" if si else "de tarde", _mats_luz.size()])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed and event.keycode == KEY_F3 and piloto_activo:
		luz_blanca = not luz_blanca
		_aplicar_luz_blanca(luz_blanca)
		_rotulo_v8()
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)

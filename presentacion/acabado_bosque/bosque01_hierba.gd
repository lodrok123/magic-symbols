extends "res://presentacion/camara_perspectiva_3d.gd"
## 31/12/2026 · LA HIERBA EN FOCOS DE LOS BOSQUES (Pablo: «vestir la de ahora con las bondades del rehecho»; 1/1/2027: «en ambos bosques, distribuir la hierba por secciones»). Cuelga de
## `escenas/PruebaBosque01Prototipo01.tscn` y `escenas/PruebaBosqueProto02.tscn`: los demás bosques no cambian, y un mapa sin la línea sigue como siempre. Las líneas `; focos_hierba x,y,radio …` del mapa (en casillas) dicen dónde hay hierba; fuera de ellas, suelo despejado.
## Los focos mandan sobre las briznas, el tinte del suelo y las flores de `Hierba3D` (todo sale del campo de matas) y también sobre las matas cortas y las flores de la
## capa de riqueza, sobre las matas y flores del pintado V9 (`presentacion/acabado_bosque/pintado/hierbas.gd` y `flora.gd`, que preguntan `foco_en` y es lo que más se ve)
## y sobre las flores y helechos del sotobosque (`presentacion/acabado_bosque/sotobosque.gd`).
## Rocas, troncos y restos de ruina siguen como siempre. Qué arde o esconde (`v`) no cambia.

const ORILLA: Vector2 = Vector2(0.7, 1.55)       ## el foco va de lleno a nada entre estas fracciones de su radio
const FOCO_EN_SENDA: float = 0.12
const RUIDO: float = 0.55                        ## y el ruido fino mueve el contorno, para que no sea un círculo

var _focos: Array[Vector3] = []
var _focos_leidos: bool = false
var _focos_por_casilla: Dictionary = {}          ## casilla → los focos que llegan a algún punto de ella (foco_en se pide por cada muestra: sin esto recorría todos)


class RiquezaEnFocos extends "res://presentacion/riqueza_suelo_3d.gd":
	const HIERBA_EN_FOCO: float = 1.0
	const FLOR_EN_FOCO: float = 0.9
	const FLOR_MINIMA: float = 0.2               ## un foco sin corro de flores aún lleva alguna

	func _mancha(m: Node, c: Vector2i, sal: int, ajustes: Dictionary) -> float:
		var f: float = m.foco_en(Vector2(c) + Vector2(0.5, 0.5))
		if f <= 0.0:
			return 0.0
		var corro: float = super._mancha(m, c, sal, ajustes)
		if ajustes.has("tam_corro"):             # las flores
			return f * maxf(corro * FLOR_EN_FOCO, FLOR_MINIMA)
		return f * lerpf(0.55, 1.0, corro) * HIERBA_EN_FOCO


## Los focos del mapa: x, y y radio en casillas.
func focos() -> Array[Vector3]:
	if not _focos_leidos:
		_focos_leidos = true
		for linea in FileAccess.get_file_as_string(HorneadorNivel.ruta_mapa(nivel)).split("\n"):
			if linea.begins_with("; focos_hierba"):
				for t in linea.strip_edges().split(" ", false).slice(2):
					var v: PackedFloat64Array = t.split_floats(",")
					if v.size() == 3:
						_focos.append(Vector3(v[0], v[1], v[2]))
		_indexar_focos()
	return _focos


## Más allá de `radio × (ORILLA.y + RUIDO / 2)` un foco vale 0 sea cual sea el ruido: solo se apunta en las casillas que toca.
func _indexar_focos() -> void:
	for f in _focos:
		var centro := Vector2(f.x, f.y)
		var alcance: float = f.z * (ORILLA.y + RUIDO * 0.5)
		for y in range(floori(centro.y - alcance), floori(centro.y + alcance) + 1):
			for x in range(floori(centro.x - alcance), floori(centro.x + alcance) + 1):
				if centro.distance_to(centro.clamp(Vector2(x, y), Vector2(x + 1, y + 1))) > alcance:
					continue
				var k := Vector2i(x, y)
				if not _focos_por_casilla.has(k):
					_focos_por_casilla[k] = []
				_focos_por_casilla[k].append(f)


## Cuánto foco hay en un punto (en casillas): 0 = despejado, 1 = corazón de un foco.
## 2/1/2027: `letra` es la de la casilla de `c`; la pasa la siembra en hilo, que no puede leerla en vivo.
func foco_en(c: Vector2, letra: String = "") -> float:
	focos()
	var cerca: Array = _focos_por_casilla.get(Vector2i(floori(c.x), floori(c.y)), [])
	if cerca.is_empty():
		return 0.0
	var fino: float = (_vruido(c / TAM_MATA_FINA, 12) - 0.5) * RUIDO
	var mejor: float = 0.0
	for f: Vector3 in cerca:
		mejor = maxf(mejor, 1.0 - smoothstep(ORILLA.x, ORILLA.y, c.distance_to(Vector2(f.x, f.y)) / f.z + fino))
	if (letra if letra != "" else _letra(Vector2i(floori(c.x), floori(c.y)))) == "g":
		mejor *= FOCO_EN_SENDA               # el centro de la senda queda limpio: los corros le hacen de borde
	return mejor


func _preparar_rejilla_mata() -> void:
	super._preparar_rejilla_mata()
	if focos().is_empty():
		return
	for j in range(_lado_mata):
		for i in range(_lado_mata):
			var c := Vector2(float(i), float(j)) / float(RES_MATA)
			_rejilla_mata[j * _lado_mata + i] = lerpf(UMBRAL_MATA - SUAVE_MATA_ABAJO, UMBRAL_MATA + SUAVE_MATA_ARRIBA, foco_en(c))


func _sembrar_riqueza_suelo() -> void:
	riqueza_cuentas = {}
	if not riqueza_suelo or not decorado_por_lotes or estilo == "cueva" or _interior():
		return
	var capa: RefCounted = RiquezaEnFocos.new() if not focos().is_empty() else RiquezaSuelo.new()
	riqueza_cuentas = capa.sembrar(self, S, ALTO - HUNDIR, estilo, semilla_decorado, decorado_bioma)

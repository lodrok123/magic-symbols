extends "res://presentacion/camara_perspectiva_3d.gd"
## 31/12/2026 · LA HIERBA EN FOCOS DEL BOSQUE 01 (Pablo: «vestir la de ahora con las bondades del rehecho»). Solo cuelga de `escenas/PruebaBosque01Prototipo01.tscn`:
## los demás bosques no cambian. Las líneas `; focos_hierba x,y,radio …` del mapa (en casillas) dicen dónde hay hierba; fuera de ellas, suelo despejado.
## Los focos mandan sobre las briznas, el tinte del suelo y las flores de `Hierba3D` (todo sale del campo de matas) y también sobre las matas cortas y las flores de la
## capa de riqueza, y sobre las matas y flores del pintado V9 (`presentacion/acabado_bosque/pintado/hierbas.gd` y `flora.gd`, que preguntan `foco_en` y es lo que más se ve).
## Rocas, troncos y restos de ruina siguen como siempre. Qué arde o esconde (`v`) no cambia.

const ORILLA: Vector2 = Vector2(0.7, 1.55)       ## el foco va de lleno a nada entre estas fracciones de su radio
const RUIDO: float = 0.55                        ## y el ruido fino mueve el contorno, para que no sea un círculo

var _focos: Array[Vector3] = []
var _focos_leidos: bool = false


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
	return _focos


## Cuánto foco hay en un punto (en casillas): 0 = despejado, 1 = corazón de un foco.
func foco_en(c: Vector2) -> float:
	var fino: float = (_vruido(c / TAM_MATA_FINA, 12) - 0.5) * RUIDO
	var mejor: float = 0.0
	for f in focos():
		mejor = maxf(mejor, 1.0 - smoothstep(ORILLA.x, ORILLA.y, c.distance_to(Vector2(f.x, f.y)) / f.z + fino))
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

extends Node
## EL TRÁNSITO AL PANTANO (21/12/2026): el paseo corto de las ruinas a la ciénaga, final de la demo. Solo para el nivel `TransitoPantano`
## (mapa mundo/datos_nivel/mapas/TransitoPantano.txt, que escribe herramientas/generar_transito_pantano.py). Hace dos cosas:
##   1. LA BRUMA VA A MÁS. La niebla de la escena sube con la fila de la jugadora, de nada en las ruinas (NIEBLA_Y0) al máximo en el borde (NIEBLA_Y1). La del agua es de la escena.
##   2. EL BORDE DE LA CIÉNAGA. Al pisar la jugadora una casilla de `CELDAS_FINAL` se llama a `FinDemo.terminar` (una sola vez; sin ventana no vuelve al menú).
## Una luz clara en el borde marca el punto de llegada. Todo lo ajustable está en las constantes.

const CELDAS_FINAL: Rect2i = Rect2i(7, 4, 5, 3)       ## x, y, ancho, alto: las casillas de la península del final
const CELDA_LUZ: Vector2i = Vector2i(9, 5)
const NIEBLA_Y0: int = 30                              ## fila desde la que sube la niebla (más al sur no hay)
const NIEBLA_Y1: int = 6                               ## fila en la que llega al máximo
const NIEBLA_MAX: float = 0.03                       ## densidad exponencial del Environment en el borde
const NIEBLA_COLOR: Color = Color(0.62, 0.74, 0.70)
const NIEBLA_SUAVE: float = 1.5                        ## 1/s: lo deprisa que sigue la niebla a la jugadora
const LUZ_COLOR: Color = Color(0.86, 1.0, 0.92)
const LUZ_ENERGIA: float = 1.6
const LUZ_RADIO: float = 6.0
const LUZ_ALTO: float = 1.6
const CADA: float = 0.1                                ## s entre mirada y mirada a la casilla de la jugadora

var llegada: bool = false                              ## ya ha llegado al borde (lo leen las pruebas)
var niebla: float = 0.0                                ## densidad puesta ahora mismo (lo leen las pruebas)
var _m: Node3D = null
var _t: float = 0.0


func _ready() -> void:
	_m = get_parent() as Node3D
	_poner_luz.call_deferred()


func _poner_luz() -> void:
	for _i in range(20):                               # a que el terreno esté montado
		await get_tree().process_frame
	if not is_instance_valid(_m):
		return
	var luz := OmniLight3D.new()
	luz.name = "LuzBorde"
	luz.light_color = LUZ_COLOR
	luz.light_energy = LUZ_ENERGIA
	luz.omni_range = LUZ_RADIO
	luz.shadow_enabled = false
	_m.add_child(luz)
	luz.global_position = Terreno3D.centro_de(CELDA_LUZ, Terreno3D.y_pies(CELDA_LUZ)) + Vector3(0.0, LUZ_ALTO, 0.0)


func _process(delta: float) -> void:
	if _m == null:
		return
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), _m)
	if j == null:
		return
	var c: Vector2i = Terreno3D.celda_de(j.global_position)
	_niebla(c, delta)
	_t -= delta
	if _t > 0.0 or llegada:
		return
	_t = CADA
	if CELDAS_FINAL.has_point(c):
		llegada = true
		FinDemo.terminar(self, j.global_position + Vector3.UP)


## La niebla sigue a la fila de la jugadora: 0 hasta NIEBLA_Y0, NIEBLA_MAX desde NIEBLA_Y1.
func _niebla(c: Vector2i, delta: float) -> void:
	var env: Environment = _m.get("_env") as Environment
	if env == null:
		return
	var k: float = clampf(float(NIEBLA_Y0 - c.y) / float(NIEBLA_Y0 - NIEBLA_Y1), 0.0, 1.0)
	niebla = lerpf(niebla, NIEBLA_MAX * k, clampf(NIEBLA_SUAVE * delta, 0.0, 1.0))
	env.fog_enabled = niebla > 0.0001
	if env.fog_enabled:
		env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		env.fog_density = niebla
		env.fog_light_color = NIEBLA_COLOR
		env.fog_light_energy = 1.0
		env.fog_sky_affect = 0.0

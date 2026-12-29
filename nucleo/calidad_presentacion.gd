class_name CalidadPresentacion
extends RefCounted
## PRESUPUESTO DE PRESENTACIÓN (15/12/2026, RF10 de docs/PLAN_REACTIVIDAD_2026-12-14.md). Una sola puerta por la que pasan los avisos audiovisuales sueltos
## (chispazos, vapor, salpicaduras, ceniza, ráfagas de feedback y sonidos de un golpe). Limita CUÁNTOS se enseñan por fotograma; nunca decide lo que PASA.
##
## El contrato del plan (§R−1.1, punto 4): «la presentación recibe avisos agrupables. Una solicitud de sonido perdida no cancela un efecto. Los límites de una
## categoría gráfica no determinan el número de casillas afectadas». Por eso:
##   · Solo la llama código de PRESENTACIÓN (Vfx3D, FeedbackObjeto3D, Sfx). La lógica (reactivos, estados del suelo, agua, IA) no la consulta jamás.
##   · Lo que no cabe se DESCARTA, no se guarda para luego: no hay cola, así que el trabajo pendiente no puede crecer (`descartadas` lo cuenta).
##   · `silencio` apaga los sonidos de golpe sin tocar nada más. El oído de los enemigos (`Combate3D.ruido`) no es sonido y no pasa por aquí.
##   · En ALTA los topes son holgados: una partida normal no los toca. BAJA es para máquinas lentas y para la prueba (herramientas/prueba_rf10_presentacion.gd),
##     que compara la traza lógica de una escena cargada en alta, en baja y en silencio.
## No hay todavía una opción de «calidad» en el menú: esto es la estructura. Para probar: `CalidadPresentacion.nivel = CalidadPresentacion.BAJA`.

const BAJA: int = 0
const ALTA: int = 1
## Avisos por fotograma y categoría: [baja, alta].
const TOPES: Dictionary = {
	"chispa": [2, 24], "vapor": [1, 12], "salpicadura": [2, 16], "ceniza": [1, 12], "rafaga": [2, 24], "sonido": [3, 16],
}

static var nivel: int = ALTA
static var silencio: bool = false
## 28/12 (estornudo del Gatipedro): no se enseñan bocanadas de vapor ni ceniza (allí sale un hilo de humo). Apagado de serie: quien lo
## enciende lo restaura en la misma llamada. Sin nube tampoco hay cobertura de vapor (`humear` en `mundo/quimica_agua_3d.gd`): lo que no se ve no tapa.
static var sin_vapor: bool = false
static var pedidas: Dictionary = {}        ## categoría -> avisos pedidos
static var emitidas: Dictionary = {}       ## categoría -> avisos que se han enseñado
static var descartadas: Dictionary = {}    ## categoría -> avisos que no (tope o silencio)
static var _fotograma: int = -1
static var _usadas: Dictionary = {}


## ¿Se enseña este aviso? Cuenta la petición. Una categoría sin tope pasa siempre.
static func permite(categoria: String) -> bool:
	var f: int = Engine.get_process_frames()
	if f != _fotograma:
		_fotograma = f
		_usadas.clear()
	pedidas[categoria] = int(pedidas.get(categoria, 0)) + 1
	var tope: int = int((TOPES[categoria] as Array)[nivel]) if TOPES.has(categoria) else 1 << 30
	var n: int = int(_usadas.get(categoria, 0))
	if n >= tope or (silencio and categoria == "sonido") or (sin_vapor and (categoria == "vapor" or categoria == "ceniza")):
		descartadas[categoria] = int(descartadas.get(categoria, 0)) + 1
		return false
	_usadas[categoria] = n + 1
	emitidas[categoria] = int(emitidas.get(categoria, 0)) + 1
	return true


## Avisos guardados para más tarde: siempre 0 (no hay cola). Está para que la prueba lo afirme y para que nadie añada una sin pensarlo.
static func pendientes() -> int:
	return 0


static func total(d: Dictionary) -> int:
	var n: int = 0
	for k in d:
		n += int(d[k])
	return n


static func vaciar() -> void:
	pedidas.clear()
	emitidas.clear()
	descartadas.clear()
	_usadas.clear()
	_fotograma = -1


static func restaurar() -> void:
	nivel = ALTA
	silencio = false
	sin_vapor = false
	vaciar()

extends Node
## 22/12/2026 · Sincroniza el hilo de la demo (`HiloDemo`) con la partida: cada T_SONDEO_S pone las misiones al día con las flags y fija
## la flecha del borde de pantalla. Se cuelga de la maqueta del nivel (como `EncargoMarimanta`) y solo actúa en los niveles del hilo.
## POR QUÉ SONDEA Y NO LEE EN _ready: al continuar una partida las flags se cargan DESPUÉS del _ready de los hijos
## (lo advierte `pt_canouro_jefe.gd`), así que en _ready aún no está nada puesto.
## De momento no está montado en la maqueta: PuestoLeonardo y CuevaCanouro lo montan ellos.

@export var nivel: String = ""          ## vacío: se toma el `nivel` del padre (la maqueta)

const T_SONDEO_S: float = 0.5

var _t: float = 0.0


func _ready() -> void:
	if nivel == "":
		var padre: Node = get_parent()
		if padre != null and padre.get("nivel") != null:
			nivel = String(padre.get("nivel"))
	if not HiloDemo.NIVELES.has(nivel) and not Niveles.en_ruta(nivel):
		set_process(false)


func _process(delta: float) -> void:
	_t += delta
	if _t < T_SONDEO_S:
		return
	_t = 0.0
	HiloDemo.sincronizar(nivel)
	HiloDemo.puntos(nivel)

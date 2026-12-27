extends "res://escenas/pt_vibora_surco.gd"
## 27/12/2026 · LAS VÍBORAS DE UN BANCAL, dentro de un nivel de verdad (nació para GondTerrazas; docs/conceptos/vibora/FICHA_VIBORA.md). Hereda la caza y el turno de la prueba
## del surco; sin sus teclas ni su rótulo. Lo crea `viboras_nivel.gd` desde las líneas `; viboras …` del mapa. Lo que añade:
##   · Su bancal es suyo: solo excavan en la tierra de `zona`, solo cazan a la jugadora mientras la pisa y, si se va, vuelven a su piedra.
##   · Tierra mojada (hechizo de agua o riego): no excavan. A la que pilla dentro la echa fuera y se retira reptando a su piedra, que está seca.
##   · Zarzas (letra «z»): pasan por debajo, pero no asoman entre ellas. Quemadas, la tierra queda cocida y pierden ese trozo.
##   · Un golpe al sol las despierta: no se dejan matar desde el bancal de abajo.
##   · Bancal regado: se quedan en su piedra, a la vista y sin poder esconderse, pero muerden si te acercas.
##   · Vencido = todas muertas (27/12, Pablo: «sala de enemigos con su botin al derrotarlos»). Cada una suelta lo suyo; el bancal pone `flag` y ya no salen más.

signal vencido

const CADA_AGUA: float = 0.15
const PAUSA_PIEDRA: float = 0.7            ## s que descansa en su piedra antes de volver a morder desde ella

var zona := Rect2i()
var piedras: Array = []                    ## Vector2i, una víbora por piedra
var flag: String = ""
var resuelto: bool = false
var regadas: Dictionary = {}               ## Vector2i -> true: mojadas para siempre (`regar`)

var _mojadas: Dictionary = {}
var _zarzas: Dictionary = {}
var _cocidas: Dictionary = {}              ## donde ardió una zarza: tierra cocida, no se excava
var _t_agua: float = 0.0


func _ready() -> void:
	mundo = get_parent().get_parent() as Node3D


func _unhandled_key_input(_ev: InputEvent) -> void:
	pass


func _pintar() -> void:
	pass


func _process(delta: float) -> void:
	if montado:
		_t_agua -= delta
		if _t_agua <= 0.0:
			_t_agua = CADA_AGUA
			_mirar_suelo()
	super(delta)
	if montado and not resuelto and _todas_fuera():
		_resolver()


func _montar() -> void:
	var l: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if l == null or l.jugador == null or not Terreno3D.datos_propios or mundo.get("_tex_mapa") == null:
		return
	lanz = l
	jugador = l.jugador as Jugador3D
	mundo.child_entered_tree.connect(_al_entrar_en_mundo)
	jugador.murio.connect(reiniciar)
	for y in range(Terreno3D.mapa.size()):
		for x in range(Terreno3D.mapa[y].length()):
			var c := Vector2i(x, y)
			var zarza: bool = Terreno3D.letra_de(c) == "z"
			if zona.has_point(c) and (zarza or (Terreno3D.letra_de(c) == "g" and not Terreno3D.bloqueada(c))):
				_excavables[c] = true
				if zarza:
					_zarzas[c] = true
			else:
				_obstaculos[c] = true
	_repintar_tierra()
	resuelto = flag != "" and Flags.i().tiene(flag)
	montado = true
	if not resuelto:
		_sacar_al_sol()


func _sacar_al_sol() -> void:
	numero = piedras.size()
	for i in piedras.size():
		var v: Node3D = Vibora.new()
		v.name = "%s_v%d" % [name, i + 1]
		mundo.add_child(v)
		v.montar(self, piedras[i])
		viboras.append(v)


func poner_numero(_n: int) -> void:
	pass


## La jugadora ha muerto: el bancal que no estaba vencido vuelve a empezar.
func reiniciar() -> void:
	if not resuelto:
		super()


func _todas_fuera() -> bool:
	for v in viboras:
		if not v.muerta:
			return false
	return not viboras.is_empty()


func _resolver() -> void:
	resuelto = true
	PlayLog.event("viboras_bancal", {"bancal": String(name), "muertas": viboras.size(), "regado": regado()})
	Puzle3D._logro("sala_limpia", viboras.back() as Node)
	if flag != "":
		Flags.i().poner(flag)
	vencido.emit()


# ---- Dónde caza ----

func presa_dentro() -> bool:
	return not resuelto and not jugador.muerto and zona.has_point(Terreno3D.celda_de(jugador.position))


func da_botin() -> bool:
	return true


func despierta_al_darle() -> bool:
	return true


## Desde su piedra tiene que haber al menos una casilla seca al lado.
func puede_salir(v: Node3D) -> bool:
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
		var c: Vector2i = v.casa_celda + d
		if _excavables.has(c) and not _mojadas.has(c):
			return true
	return false


func _intentar_asomar() -> void:
	if turno == null and presa_dentro():
		for v in viboras:
			if not v.muerta and v.estado == Vibora.Estado.AL_SOL and v.t >= PAUSA_PIEDRA and not puede_salir(v) \
					and _dist_plana(v.position, jugador.position) <= Vibora.ALCANCE_ASOMA * Terreno3D.casilla:
				turno = v
				cazadora = v
				_turnos += 1
				v.ultimo_turno = _turnos
				v.morder_desde_la_piedra(jugador.position)
				return
	if cazadora != null and _zarzas.has(Terreno3D.celda_de(cazadora.position)):
		return
	super()


# ---- El suelo manda ----

func mojada(c: Vector2i) -> bool:
	return _mojadas.has(c)


func celdas_mojadas() -> Dictionary:
	return _mojadas


## Moja una casilla para siempre (el agua de la acequia).
func regar(c: Vector2i) -> void:
	if _excavables.has(c):
		regadas[c] = true


func regado() -> bool:
	return regadas.size() >= _excavables.size() - piedras.size()


func cocida(c: Vector2i) -> bool:
	return _cocidas.has(c)


func casillas_de_tierra() -> Array:
	return _excavables.keys()


func _mirar_suelo() -> void:
	_mojadas.clear()
	for c in _excavables:
		if piedras.has(c):
			continue                       # la piedra caliente está siempre seca
		if regadas.has(c) or (Terreno3D.estados != null and Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA)) \
				or (Terreno3D.agua_sim != null and Terreno3D.agua_sim.casilla_mojada(c)):
			_mojadas[c] = true
	for c in _zarzas.keys():
		if not Terreno3D.bloqueada(c):
			_zarzas.erase(c)
			_excavables.erase(c)
			_obstaculos[c] = true
			_cocidas[c] = true

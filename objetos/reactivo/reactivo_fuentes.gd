@abstract
# Reactivo3D · fogatas y braseros: encender y apagar la llama, el calor del haz sostenido, el relé y el brasero que va y viene.
extends "res://objetos/reactivo/reactivo_arder.gd"

## FASE 3 DEL PULSO (PLAN_PULSO_RESONANTE §4: «un brasero ya es un receptor de fuego»): el frente de un pulso de FUEGO que toca una fuente de fuego (brasero, fogata) la enciende, como si
## le hubiera dado un hechizo de fuego. Con otro elemento (o sin él) no hace nada. Devuelve true si la encendió.
func on_pulso(pulso: Pulso3D) -> bool:
	if pulso == null or pulso.elemento != "fuego" or not tiene_papel(P_FUENTE_FUEGO) or is_lit or solo_mecha:
		return false
	_encender(true)
	return true

## --- 21/12 · EL HAZ SOSTENIDO CALIENTA (docs/PLAN_INTERACCIONES_POR_FORMA_2026-12-21.md) ---
## Lo llama `Lanzador3D._calentar_tocados` mientras se SOSTIENE el haz de fuego sobre la pieza. No abre nada que una flecha no abra: acelera o aviva lo que el fuego ya hacía.
##  · brasero o fogata encendidos: T_AVIVA s de calor los AVIVAN (más llama y más luz durante AVIVADO_S). Solo alumbra: no enciende a los vecinos.
##  · leña mojada: cada T_SECA s la seca y luego la prende. Con una flecha hay que volver a lanzar.
##  · leña ardiendo: se consume antes, como mucho en la mitad de tiempo. La que rebrota en familia no se acelera (su puzle va por tiempos).
const T_AVIVA: float = 0.8

const AVIVADO_S: float = 20.0

const AVIVADO_LUZ: float = 1.7

const AVIVADO_LLAMA: float = 1.35

const T_SECA: float = 0.5

const CALOR_LENA: float = 1.5

var avivado: bool = false

var _calor_haz: float = 0.0

var _tw_aviva: Tween = null

var _rango_luz: float = 0.0

func calentar(segundos: float, elemento_haz: String) -> void:
	if elemento_haz != "fuego":
		return
	if tiene_papel(P_FUENTE_FUEGO):
		if not is_lit or avivado:
			return
		_calor_haz += segundos
		if _calor_haz >= T_AVIVA:
			_calor_haz = 0.0
			_avivar()
	elif tiene_papel(P_INFLAMABLE):
		if estado == EstadoObj.ARDIENDO and rebrote_familia.is_empty():
			var extra: float = minf(segundos * CALOR_LENA, t_arder() * 0.5 - _calor_extra)
			if extra > 0.0:
				_calor_extra += extra
				_t += extra
		elif estado == EstadoObj.SANO:
			_calor_haz += segundos
			if _calor_haz < T_SECA:
				return
			_calor_haz = 0.0
			if esta_mojado():
				_secar_lena()
			elif can_burn():
				ignite()

func _avivar() -> void:
	if avivado or not is_lit or _luz == null or not is_instance_valid(_luz):
		return
	avivado = true
	_rango_luz = _luz.omni_range
	_luz.light_energy = 1.1 * mult_luz * AVIVADO_LUZ       # LuzTitila3D la toma como base nueva
	_luz.omni_range = _rango_luz * AVIVADO_LUZ
	if _llama != null and is_instance_valid(_llama):
		create_tween().tween_property(_llama, "scale", Vector3.ONE * AVIVADO_LLAMA, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play(self, "fuego")
	PlayLog.event("variante_forma", {"objeto": tipo, "gesto": "haz", "efecto": "aviva"})
	_tw_aviva = create_tween()
	_tw_aviva.tween_interval(AVIVADO_S)
	_tw_aviva.tween_callback(_fin_avivado)

func _fin_avivado() -> void:
	if _tw_aviva != null and _tw_aviva.is_valid():
		_tw_aviva.kill()
	_tw_aviva = null
	if not avivado:
		return
	avivado = false
	if _luz != null and is_instance_valid(_luz):
		_luz.light_energy = 1.1 * mult_luz
		_luz.omni_range = _rango_luz
	if _llama != null and is_instance_valid(_llama):
		create_tween().tween_property(_llama, "scale", Vector3.ONE, 0.6)


## --- Objetos que arden ---

func _boca_brasero() -> int:
	if tipo != "brasero":
		return -1
	match get_meta("modelo_pack", ""):
		"pared": return 0
		"pie": return 1
	return 2 if datos_fuente.is_empty() else -1

func _montar_fuente() -> void:
	if start_lit:
		_encender(false)
	else:
		_pintar_tinte(1.0)

func _encender(con_efectos: bool) -> void:
	is_lit = true
	if con_efectos:
		_reaccionar(Mundo3D.R_PRENDIDO)             # encenderse al montar el nivel (start_lit) no es un cambio: no avisa
	var d: Array = _num_fuente()
	_llama = VfxReaccion3D.llama_vertical(self, Vector3.UP * float(d[0]), float(d[2]), 1.15 * float(d[1]), 0.0, -1.0, _boca_brasero())
	_luz = _crear_luz(Color(1.0, 0.6, 0.3), 1.1 * mult_luz, 3.0 * (1.0 + (mult_luz - 1.0) * 0.5), Vector3(0.0, float(d[0]) + 0.7, 0.0))
	LuzTitila3D.aplicar(_luz)
	_snd_fuego = Sfx3D.ambiente(self, "fuego")
	_pintar_tinte(0.0)
	_pintar_emision(Color(1.0, 0.55, 0.25), 0.25)
	if con_efectos:
		activado.emit(tipo, "fuego")
	llama.emit(true)
	if rele_activo:
		_t_rele = 0.0
		_rele_contagiado = false
		set_process(true)

## `motivo` = nombre de reacción con que se avisa: por defecto la apaga el agua o el frío; el relé y las reglas de Puzle3D la apagan sin elemento (consumido).
func _apagar_fuente(motivo: String = Mundo3D.R_APAGADO_AGUA) -> void:
	is_lit = false
	_reaccionar(motivo)
	_t_rele = 0.0
	_quitar_fuego()
	_pintar_tinte(1.0)
	_pintar_emision(Color.BLACK, 0.0)
	fx.ceniza(global_position + Vector3(0.0, float(_num_fuente()[0]), 0.0))
	activado.emit(tipo, "")
	llama.emit(false)

## --- 28/11 · BRASERO QUE VA Y VIENE (`; pieza … brasero ruta=<casillas> vel=<u/s>`) ---
## «El farol que no para»: un brasero colgado de algo que no deja de moverse. Va de su casilla (la de la maqueta, la primera) por la `ruta` casilla a casilla a `vel` u/s y, al llegar a la última, vuelve
## por donde vino, sin parar nunca (también encendido: la llama y la luz son hijas suyas y lo siguen). Sin `ruta` no se llama a nada de esto y el brasero es el de siempre. La flecha de fuego a 4 u/s
## tarda en llegar: lo que se mueve más rápido que ella se le escapa en línea recta, y `busca` (ᚨ) sí lo alcanza (`HechizoVivo._buscar` mira el grupo de braseros apagados).
const VAIVEN_VEL_DEFECTO: float = 2.5

const VAIVEN_COTA_U: float = 0.02          ## u a las que se da por llegado a una casilla de la ruta

var _vaiven: Array[Vector3] = []           ## puntos del recorrido (en el espacio del padre); el 0 es donde nace

var _vaiven_vel: float = VAIVEN_VEL_DEFECTO

var _vaiven_i: int = 0                     ## punto al que se dirige

var _vaiven_sentido: int = 1               ## +1 ida, -1 vuelta

var _vaiven_bloqueo_propio: bool = false    ## 20/12: la casilla bloqueada en la que está es suya (el bloqueo viaja con él)

var _vaiven_bloqueo_decidido: bool = false

var _vaiven_mueve_bloqueo: bool = false

## `celdas`: la casilla de nacimiento y las de la ruta, en orden. Se llama una vez, al montar el nivel (Puzle3D). Conserva la altura que ya tiene.
func configurar_vaiven(celdas: Array, vel: float = VAIVEN_VEL_DEFECTO) -> void:
	_vaiven.clear()
	if celdas.size() < 2:
		return
	var base: Vector3 = Terreno3D.centro_de(celdas[0] as Vector2i, 0.0)
	for c in celdas:
		var q: Vector3 = Terreno3D.centro_de(c as Vector2i, 0.0) - base
		q.y = 0.0
		_vaiven.append(position + q)
	_vaiven_vel = maxf(vel, 0.1)
	_vaiven_bloqueo_decidido = false      # si la casilla de salida es suya se mira al salir de ella (Puzle3D la bloquea después de montarlo)
	_vaiven_i = 1
	_vaiven_sentido = 1
	set_physics_process(true)

## Lo devuelve a su casilla de salida, yendo hacia la ruta (las pruebas del comprobador: el instante del tiro tiene que ser el mismo en cada pasada; en el juego no se llama).
func reiniciar_vaiven() -> void:
	if _vaiven.size() < 2:
		return
	position = _vaiven[0]
	_vaiven_i = 1
	_vaiven_sentido = 1
	_vaiven_a_celda(Terreno3D.celda_de(position))

## La guía copia la posición y el destino. Leer la vía nunca desplaza el nodo ni sus bloqueos.
func siguiente_vaiven(i: int, sentido: int) -> Vector2i:
	if i + sentido < 0 or i + sentido >= _vaiven.size():
		sentido = -sentido
	return Vector2i(i + sentido, sentido)

class PrevisionVaiven:
	var farol: Reactivo3D
	var local: Vector3
	var meta: Vector2i
	var mundo: Vector3
	var base: Transform3D
	var bloquea: bool

	func _init(b: Reactivo3D) -> void:
		farol = b
		local = b.position
		meta = Vector2i(b._vaiven_i,b._vaiven_sentido)
		base = b.global_transform * b.transform.affine_inverse()
		mundo = b.global_position
		bloquea = b._vaiven_bloqueo_propio if b._vaiven_bloqueo_decidido else (Terreno3D.bloqueada(b.celda) and Terreno3D.letra_de(b.celda) != "#")

	func avanzar(dt: float) -> void:
		var destino := farol._vaiven[meta.x]
		local = local.move_toward(destino, farol._vaiven_vel * dt)
		if local.distance_to(destino) <= VAIVEN_COTA_U:
			meta = farol.siguiente_vaiven(meta.x,meta.y)
		mundo = base * local

func _mover_vaiven(delta: float) -> void:
	var meta: Vector3 = _vaiven[_vaiven_i]
	position = position.move_toward(meta, _vaiven_vel * delta)
	if position.distance_to(meta) <= VAIVEN_COTA_U:
		var siguiente := siguiente_vaiven(_vaiven_i, _vaiven_sentido)
		_vaiven_i = siguiente.x
		_vaiven_sentido = siguiente.y
	_vaiven_a_celda(Terreno3D.celda_de(position))      # `celda` sigue al brasero (lo que lo busque por casilla lo encuentra donde está)

## 20/12/2026 (Pablo: «evitar colisiones fantasma»): el bloqueo de su casilla viaja con él. Antes la casilla de salida seguía bloqueada ENTERA al irse (su
## forma ya no estaba ahí): un muro invisible en el sitio de partida (BosqueProto02, (66,62)). Solo si la casilla de salida la bloqueaba él (se mira al salir
## de ella: Puzle3D la bloquea después de montarlo), y nunca encima de otro bloqueo.
func _vaiven_a_celda(nueva: Vector2i) -> void:
	if nueva == celda:
		return
	if not _vaiven_bloqueo_decidido:
		_vaiven_bloqueo_decidido = true
		_vaiven_mueve_bloqueo = Terreno3D.bloqueada(celda) and Terreno3D.letra_de(celda) != "#"
		_vaiven_bloqueo_propio = _vaiven_mueve_bloqueo
	if _vaiven_mueve_bloqueo:
		if _vaiven_bloqueo_propio and Terreno3D.bloqueada(celda):
			Terreno3D.liberar_celda(celda)
		_vaiven_bloqueo_propio = false
		if Terreno3D.en_mapa(nueva) and not Terreno3D.bloqueada(nueva):
			Terreno3D.bloquear_celda(nueva)
			_vaiven_bloqueo_propio = true
	celda = nueva


## --- Brasero con relé (Fase 14.6) ---

## Convierte este brasero en uno con relé: `siguiente` (puede ser null: un brasero que solo se apaga solo) se enciende `espera` s después
## de este y este se apaga a los `dura` s. Se llama una vez, al montar la fila (Puzle3D, `pieza … brasero rele=<id>`).
func configurar_rele(siguiente: Reactivo3D, espera: float = T_RELE_ESPERA, dura: float = T_RELE_DURA) -> void:
	rele_activo = true
	rele_siguiente = siguiente
	rele_espera = espera
	rele_dura = dura
	if is_lit:                       # ya estaba encendido al configurarlo: la cuenta empieza ahora
		_t_rele = 0.0
		_rele_contagiado = false
		set_process(true)

func _avanzar_rele(delta: float) -> void:
	_t_rele += delta
	if not _rele_contagiado and rele_siguiente != null and _t_rele >= rele_espera:
		_rele_contagiado = true
		if is_instance_valid(rele_siguiente) and not rele_siguiente.is_lit:
			rele_siguiente.encender_llama()
	if _t_rele >= rele_dura:
		_apagar_fuente(Mundo3D.R_CONSUMIDO)

## Enciende la llama de una fogata o un brasero sin hechizo (lo usan el relé y las reglas de Puzle3D). No hace nada si ya arde.
func encender_llama() -> void:
	if tiene_papel(P_FUENTE_FUEGO) and not is_lit:
		_encender(true)

## Apaga la llama de una fogata o un brasero sin hechizo. No hace nada si ya está apagada.
func apagar_llama() -> void:
	if tiene_papel(P_FUENTE_FUEGO) and is_lit:
		_apagar_fuente(Mundo3D.R_CONSUMIDO)


## --- 9.7 · Fuente eléctrica y surtidor (Bosque 1) ---

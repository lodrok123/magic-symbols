extends Node
## 28/12/2026 · EL GOBLIN HONDERO: tira piedras por encima de su cobertura desde unos PUESTOS y cambia de uno a otro corriendo.
## Cuelga del Combate3D y se engancha por `ia_propia` (`poner`). No usa `_ataque` / `_golpe_pendiente` (el combate lo cancelaría por distancia): lleva su propio reloj
## y pide el clip con `anim_orden` / `_t_anim` / `_ataque_vel`. No necesita verla en línea recta.
##   TIRO     la mira, clip `attack` (suelta a 2,35 s); el círculo del suelo la sigue y se queda FIJO `T_FIJA` s antes de soltar; la piedra cae allí cuando el círculo acaba.
##   CAMBIO   tras `TIROS_POR_PUESTO` tiros, al salir del tambaleo de un golpe, si arde o desaparece su cobertura o si ella se le echa encima. Aviso corto y a correr.
##            También si lleva `T_SIN_VERLA` s sin tenerla en pantalla (29/12, Pablo): se va al puesto más cercano a ella. Una carrera libre por cada vez que la pierde; después, solo a uno que esté más cerca de ella que el suyo (el del centro, cuando su seto acaba de arder): si no, con los dos extremos fuera de pantalla corría de uno a otro sin tirar nunca.
## Cobertura de un puesto = la casilla de debajo (pretil, seto…). Sin class_name: se usa con preload.

const Piedras = preload("res://jugador/piedras_hondero_3d.gd")
const NOMBRE: String = "HonderoIA"

## ---- Valores de diseño (Pablo los ajusta aquí) ----
static var VIDA: float = 75.0                   ## 29/12 medido: una flecha quita 34-37 hasta que se apaga. Dos no lo matan; tres sí
static var T_LLAMA: float = 0.75               ## s ardiendo y se apaga solo (manotazos): fuera las llamas del cuerpo y las del suelo que pisa
static var DANO: float = 12.0
static var ALCANCE: float = 20.0                ## u: más lejos no empieza a tirar
static var RADIO_AVISO: float = 0.75            ## u: el círculo, y lo que hiere
static var T_FIJA: float = 0.35                 ## s antes de soltar en que el círculo deja de seguirla
static var VUELO_MIN: float = 0.7               ## s de vuelo a `VUELO_CERCA` u o menos
static var VUELO_MAX: float = 1.1               ## s de vuelo a `VUELO_LEJOS` u o más
static var VUELO_CERCA: float = 4.0
static var VUELO_LEJOS: float = 18.0
static var ARCO_BASE: float = 1.3               ## u de flecha del arco: ARCO_BASE + ARCO_POR_U · distancia (libra su parapeto y su seto)
static var ARCO_POR_U: float = 0.24
static var DESCANSO: float = 1.2                ## s entre tiro y tiro
static var DESCANSO_LLEGADA: float = 0.3        ## s al llegar a un puesto antes del primer tiro
static var TIROS_POR_PUESTO: int = 2
static var CERCA_CAS: float = 2.0               ## casillas: con ella más cerca, se va al puesto más lejano
static var T_AVISO_CAMBIO: float = 0.35         ## s mirando hacia donde va antes de echar a correr
static var T_SIN_VERLA: float = 3.0             ## s esperando fuera de pantalla (y ella a menos de `ALCANCE`) antes de irse a otro puesto
const T_ATASCO: float = 1.0                     ## s sin avanzar y deja la carrera

enum Fase { ESPERA, TIRA, AVISA, CORRE }

var puestos: Array[Vector2i] = []
var puesto: Vector2i = Vector2i.ZERO            ## en el que está (o del que ha salido)
var anterior: Vector2i = Vector2i(-99, -99)     ## del que vino
var destino: Vector2i = Vector2i.ZERO
var fase: int = Fase.ESPERA
var tiros: int = 0                              ## desde que llegó a este puesto
var aviso: AvisoAtaque3D = null
var piedra: Node3D = null                       ## la última soltada (pruebas)
var lanzadas: int = 0                           ## piedras soltadas (pruebas)
var ultimo_motivo: String = ""
var apagadas: int = 0                           ## veces que se ha apagado (pruebas)

var _c: Combate3D = null
var _t: float = 0.0                             ## TIRA: s de clip · AVISA y CORRE: s en la fase · ESPERA: s que faltan
var _suelta: float = 2.35                       ## s de clip a los que suelta
var _dura_clip: float = 3.3
var _hasta: Vector3 = Vector3.INF               ## adonde va la piedra (INF = el círculo aún la sigue)
var _vuelo: float = 0.9
var _soltada: bool = false
var _golpeado: bool = false                     ## le han dado: cambia al salir del tambaleo
var _vida_antes: float = 0.0
var _atasco: float = 0.0
var _arde: float = 0.0                          ## s que lleva ardiendo
var _visto: bool = false                        ## la ha tenido a tiro desde la última carrera por no verla
var _conocida: bool = false                     ## la ha tenido a tiro alguna vez
var _sin_verla: float = 0.0


## Engancha la IA a `c` con sus puestos.
static func poner(c: Combate3D, sus_puestos: Array) -> Node:
	var s: Node = (load("res://enemigos/hondero_ia.gd") as GDScript).new()
	s.name = NOMBRE
	for p in sus_puestos:
		s.puestos.append(p as Vector2i)
	s._c = c
	s.puesto = Terreno3D.celda_de(c.position)
	s.nombrar()
	c.add_child(s)
	c.ia_propia = s.ia
	return s


func nombrar() -> void:
	_c.nombre = "Goblin hondero"
	_c.vida_max = VIDA
	_c.health = VIDA
	_vida_antes = VIDA


## Vigila lo que le pasa mientras la IA no corre: golpes, tambaleo, hielo, muerte. Va después del Combate3D (es su hijo).
func _physics_process(delta: float) -> void:
	if _c == null or not is_instance_valid(_c):
		return
	_arde = _arde + delta if _c.quemando > 0.0 and not _c.muerto else 0.0
	if _arde >= T_LLAMA - 0.04:          # justo antes del pulso del suelo que cae a la vez (van cada 0,25 s)
		_apagarse()
	var tambaleo: bool = _c.muerto or _c.stun_timer > 0.0 or _c.interrupcion > 0.0 or _c.congelado > 0.0 or _c._fase_empuje != Combate3D.FASE_NINGUNA or _c.patina > 0.0
	if _c.health < _vida_antes - 0.001:
		# Un tic de quemadura o veneno no interrumpe: solo cuenta lo que lo tambalea.
		if _c.stun_timer > 0.0 or _c.interrupcion > 0.0:
			if not _golpeado:      # la llama da muchos pulsos: se apunta el primero
				PlayLog.event("hondero_tocado", {"vida": snappedf(_c.health, 0.1), "dano": snappedf(_vida_antes - _c.health, 0.1)})
			_golpeado = true
	_vida_antes = _c.health
	if tambaleo and fase == Fase.TIRA:
		_cortar_tiro()


## Se apaga como se acaba cualquier fuego (quemando a cero y el aviso de consumido, que corta las llamas del cuerpo) y pisa las del suelo donde está: si no, sus pulsos le seguirían quemando.
func _apagarse() -> void:
	_arde = 0.0
	apagadas += 1
	_c.quemando = 0.0
	_c._reaccionar(Mundo3D.R_CONSUMIDO)
	var aqui: Vector2i = Terreno3D.celda_de(_c.position)
	if _c.lanz != null and is_instance_valid(_c.lanz):
		for z in _c.lanz._zonas_v2.duplicate():
			if is_instance_valid(z) and (z.elemento == "fuego" or z.elemento == "magma") and z.celdas.has(aqui):
				SonidoPersistencia3D.retirar(z, true)
				z.queue_free()
	PlayLog.event("hondero_se_apaga", {"vida": snappedf(_c.health, 0.1)})


func _exit_tree() -> void:
	_quitar_aviso()


## La IA (`Combate3D.ia_propia`): no la llaman aturdido, interrumpido, congelado ni volando. true = el fotograma es suyo.
func ia(delta: float, vel: float) -> bool:
	_c.moviendo = 0
	_c.estado = "persigue"
	var j: Jugador3D = _c.jugador
	if j == null or not is_instance_valid(j) or j.muerto:
		if fase == Fase.TIRA:
			_cortar_tiro()
		return true
	match fase:
		Fase.AVISA:
			_mirar(_centro(destino), delta)
			_t += delta
			if _t >= T_AVISO_CAMBIO:
				fase = Fase.CORRE
				_t = 0.0
				_atasco = 0.0
		Fase.CORRE:
			_correr(delta, vel)
		_:
			_contar_sin_verla(delta)
			var motivo: String = _motivo_de_cambio()
			_golpeado = false
			if motivo != "" and _cambiar(motivo):
				return true
			if fase == Fase.TIRA:
				_tirar(delta)
			else:
				_mirar(j.position, delta)
				_t -= delta
				if _t <= 0.0 and _puede_tirar():
					_empezar_tiro()
	return true


# --- El tiro --------------------------------------------------------------------------------------------------------

func _puede_tirar() -> bool:
	return _c.position.distance_to(_c.jugador.position) < ALCANCE and _c._en_pantalla()


func _empezar_tiro() -> void:
	var j: Jugador3D = _c.jugador
	var dur: float = _c.pj.duracion("attack")
	if dur > 0.0:
		_dura_clip = dur
		_suelta = dur * _c.pj.momento_golpe("attack")
	fase = Fase.TIRA
	_t = 0.0
	_soltada = false
	_hasta = Vector3.INF
	_vuelo = vuelo_a(_plano(_c.position, j.position))
	_c.anim_orden = "attack"
	_c._ataque_vel = 1.0 / maxf(_c.ritmo(), 0.01)      # el clip, a su paso: suelta a los 2,35 s y no con el ritmo del goblin
	_c._ataque_desde = 0.0
	_c._t_anim = _dura_clip
	_quitar_aviso()
	aviso = AvisoAtaque3D.circulo(_c.mundo, j.position, RADIO_AVISO, _suelta + _vuelo, _c)
	aviso.seguir(j)
	PlayLog.event("hondero_tira", {"puesto": "%d,%d" % [puesto.x, puesto.y], "distancia": snappedf(_plano(_c.position, j.position), 0.1)})


func _tirar(delta: float) -> void:
	var j: Jugador3D = _c.jugador
	_t += delta * _c.ritmo() * _c._ataque_vel            # el mismo reloj que el clip (si lo frenan, va más despacio)
	if not _soltada:
		_mirar(j.position if _hasta == Vector3.INF else _hasta, delta)
		if _hasta == Vector3.INF and _t >= _suelta - T_FIJA - 0.001:
			_hasta = j.position
			_vuelo = vuelo_a(_plano(_c.position, _hasta))
			if aviso != null and is_instance_valid(aviso):
				aviso.fijar(_hasta, maxf(_suelta - _t, 0.0) + _vuelo)
		if _t >= _suelta - 0.001:
			_soltar()
	if _t >= _dura_clip:
		fase = Fase.ESPERA
		_t = DESCANSO


func _soltar() -> void:
	_soltada = true
	var piedras: Node = Piedras.de(_c.pj)
	if piedras == null or _hasta == Vector3.INF:
		_quitar_aviso()
		return
	var j: Jugador3D = _c.jugador
	var d: float = _plano(_c.position, _hasta)
	piedra = piedras.soltar(_c.mundo, _hasta, _vuelo, arco_a(d))
	lanzadas += 1
	tiros += 1
	if aviso != null and is_instance_valid(aviso):
		aviso.dueno = null                               # la piedra ya vuela: el círculo dura hasta que cae, aunque él muera
	aviso = null
	Sfx3D.play(_c, "arco")
	piedra.toca.connect(_al_tocar.bind(piedra, j, _hasta), CONNECT_ONE_SHOT)


## La piedra llega: hiere si no ha chocado antes con un muro y ella sigue en el círculo y a su altura.
static func _al_tocar(_pos: Vector3, p: Node3D, j: Jugador3D, hasta: Vector3) -> void:
	if j == null or not is_instance_valid(j):
		return
	var d: float = Vector2(j.position.x - hasta.x, j.position.z - hasta.z).length()
	var dano: float = 0.0
	if (p.choca_en as Dictionary).is_empty() and d <= RADIO_AVISO and absf(j.position.y - hasta.y) < Terreno3D.ALTO_NIVEL * 0.9 and not j.muerto:
		var rumbo := Vector3(hasta.x - p.desde.x, 0.0, hasta.z - p.desde.z).normalized()
		var antes: float = j.vida
		# Viene de su lado, pero de cerca: así la guardia no lo toma por un golpe cuerpo a cuerpo suyo (una parada perfecta lo aturdiría desde lejos).
		Combate3D.golpe_sumicio(j, DANO, j.position - rumbo * 1.5, "flecha")
		dano = antes - j.vida
	PlayLog.event("hondero_piedra", {"distancia": snappedf(d, 0.01), "dano": snappedf(dano, 0.1), "muro": not (p.choca_en as Dictionary).is_empty()})


static func vuelo_a(d: float) -> float:
	return lerpf(VUELO_MIN, VUELO_MAX, clampf((d - VUELO_CERCA) / maxf(VUELO_LEJOS - VUELO_CERCA, 0.1), 0.0, 1.0))


static func arco_a(d: float) -> float:
	return ARCO_BASE + ARCO_POR_U * d


func _cortar_tiro() -> void:
	if not _soltada:
		_quitar_aviso()
	fase = Fase.ESPERA
	_t = DESCANSO
	_c._t_anim = 0.0
	_c._ataque_vel = 1.0


func _quitar_aviso() -> void:
	if aviso != null and is_instance_valid(aviso):
		aviso.cancelar()
	aviso = null


# --- Los puestos ----------------------------------------------------------------------------------------------------

## ¿Le queda cobertura a este puesto? La casilla de debajo cierra el paso y no arde nada en ella.
func cubierto(p: Vector2i) -> bool:
	var c: Vector2i = p + Vector2i(0, 1)
	if not Terreno3D.bloqueada(c):
		return false
	for n in get_tree().get_nodes_in_group("reactivo3d"):
		var o := n as Node3D
		if o != null and o.has_method("esta_ardiendo") and Terreno3D.celda_de(o.global_position) == c and o.esta_ardiendo():
			return false
	return true


func _motivo_de_cambio() -> String:
	if _golpeado:
		return "golpe"
	if not cubierto(puesto):
		return "cobertura"
	if _plano(_c.position, _c.jugador.position) < CERCA_CAS * Terreno3D.casilla:
		return "cerca"
	if fase == Fase.ESPERA and tiros >= TIROS_POR_PUESTO:
		return "tiros"
	if _sin_verla >= T_SIN_VERLA:
		return "sin_verla"
	return ""


## Fuera de pantalla no tira, y sin tirar no cambiaba nunca de puesto: ella tenía casillas desde las que no hacía nada.
func _contar_sin_verla(delta: float) -> void:
	if _puede_tirar():
		_visto = true
		_conocida = true
		_sin_verla = 0.0
	elif _conocida and fase == Fase.ESPERA and _c.position.distance_to(_c.jugador.position) < ALCANCE:
		_sin_verla += delta
	else:
		_sin_verla = 0.0


## Elige puesto y avisa de que se va. false = no hay a dónde ir (se queda).
func _cambiar(motivo: String) -> bool:
	var validos: Array[Vector2i] = []
	for p in puestos:
		if p != puesto and cubierto(p):
			validos.append(p)
	var ella: Vector3 = _c.jugador.position
	if motivo == "cerca":
		# Solo si hay uno más lejos de ella que este: si no, iría y volvería.
		validos = validos.filter(func(p: Vector2i) -> bool: return _plano(_centro(p), ella) > _plano(_centro(puesto), ella) + 0.1)
		validos.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _plano(_centro(a), ella) > _plano(_centro(b), ella))
	elif motivo == "sin_verla":
		# Ni a uno del que tendría que irse por tenerla encima ni, gastada la carrera libre, a uno que no esté más cerca de ella.
		var tope: float = INF if _visto else _plano(_centro(puesto), ella) - 0.1
		validos = validos.filter(func(p: Vector2i) -> bool: return _plano(_centro(p), ella) >= CERCA_CAS * Terreno3D.casilla and _plano(_centro(p), ella) < tope)
		validos.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _plano(_centro(a), ella) < _plano(_centro(b), ella))
	else:
		if validos.size() > 1:
			validos.erase(anterior)
		validos.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da: float = _plano(_centro(a), _c.position)
			var db: float = _plano(_centro(b), _c.position)
			return da < db if absf(da - db) > 0.1 else _plano(_centro(a), ella) > _plano(_centro(b), ella))
	if validos.is_empty():
		if motivo == "tiros":
			tiros = 0
		return false
	if fase == Fase.TIRA:
		_cortar_tiro()
	destino = validos[0]
	fase = Fase.AVISA
	_t = 0.0
	_sin_verla = 0.0
	if motivo == "sin_verla":
		_visto = false
	ultimo_motivo = motivo
	_c._t_anim = 0.0
	PlayLog.event("hondero_cambia", {"motivo": motivo, "de": "%d,%d" % [puesto.x, puesto.y], "a": "%d,%d" % [destino.x, destino.y]})
	return true


func _correr(delta: float, vel: float) -> void:
	var meta: Vector3 = _centro(destino)
	var v := Vector3(meta.x - _c.position.x, 0.0, meta.z - _c.position.z)
	var falta: float = v.length()
	_t += delta
	if falta < 0.08 or _atasco >= T_ATASCO:
		anterior = puesto
		puesto = destino if falta < 0.6 else Terreno3D.celda_de(_c.position)
		fase = Fase.ESPERA
		_t = DESCANSO_LLEGADA
		tiros = 0
		return
	_c.mirada = v / falta
	_c.moviendo = 2
	_c._v_avance = _c.v_base("run") * vel
	if _c._mover_paso(v / falta * minf(_c._v_avance * delta, falta)):
		_atasco = 0.0
	else:
		_c.moviendo = 0
		_atasco += delta


func _mirar(punto: Vector3, delta: float) -> void:
	var d := Vector3(punto.x - _c.position.x, 0.0, punto.z - _c.position.z)
	if d.length() > 0.05:
		_c.mirada = d.normalized()
		_c.pj.mirar(_c.mirada, delta)


func _centro(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


static func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

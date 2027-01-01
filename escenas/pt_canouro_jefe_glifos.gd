extends Node
## USOS DE CADA GLIFO CONTRA EL CANOURO JEFE (13/12/2026, diseño de Pablo pegado en el chat). Solo en la sala `PtCanouroJefe`.
## Nodo «GlifosJefe», hermano de «CanouroJefe» (`pt_canouro_jefe.gd`: jefe, luz, clips) y «FasesJefe» (`pt_canouro_jefe_fases.gd`: fases y rastro).
## Manda sobre la IA del jefe con `Combate3D.ia_propia` solo mientras `modo != ""`; el resto del tiempo sigue el canouro de siempre (CanouroV2).
##   1. MURO · el animal teme al fuego. Acechando, ante un fuego (zona de hechizo, objeto ardiendo) RETROCEDE, gruñe y lo rodea; con un fuego entre él y la
##      jugadora no arranca la embestida. Ya embistiendo, lo cruza y se quema (`Combate3D.sin_miedo_fuego`).
##   2. HAZ · el ladrón de luz (desde la fase FASE_LADRON). Va a una antorcha encendida, se pone DELANTE (entre ella y la jugadora) y escarba T_ESCARBA s
##      quieto; al acabar la apaga y aún tarda T_TRAS_LADRON s en irse. Un haz lo atraviesa y enciende la antorcha de detrás. Si recibe daño, lo deja.
##   3. REBOTE · el refugio. Herido (ha perdido HERIDO_FRAC de la vida desde el último refugio) y sin velo, corre detrás de un saliente de roca
##      (CELDAS_REFUGIO) y allí, a oscuras, recupera el velo en T_REFUGIO s. Con la antorcha del refugio encendida no lo recupera: aguanta
##      T_ACORRALADO s sin velo y sale. Si te acercas a D_DEFIENDE u, te embiste.
##   4. BUSCAR · la huida desesperada. Al perder el velo sale corriendo en ZIGZAG para dejar la luz; fuera de ella sigue sin velo `Guion.COLA_S` s
##      (y sin velo la asistencia de Buscar ya lo sigue: `CanouroV2.apuntable`).
##   5. FLECHA · la embestida comprometida. Fija T_FIJAR s con la cabeza gacha y corre RECTO sin rectificar (`CanouroV2.embestida_recta`): una antorcha
##      encendida en su trayectoria le quita el velo al pasar.
## Todo lo ajustable está en las constantes. Lo leen las pruebas: `modo`, `cuenta`, `activo`.

const Guion: GDScript = preload("res://escenas/pt_canouro_jefe.gd")

# --- 1 · muro ---
const D_TEME_MURO: float = 3.2              ## u del centro de una casilla con fuego a las que retrocede (el miedo general de Combate3D huye a 1,9)
const T_RETROCEDE: float = 0.9              ## s andando hacia atrás, de cara al fuego
const V_RETROCEDE: float = 1.6
const T_GRUNE_CADA: float = 2.5             ## s entre dos retrocesos
# --- 5 · flecha ---
const T_FIJAR: float = 0.8                  ## s parado fijándote antes de correr
const D_SOBREPASA: float = 2.5              ## u que se pasa de largo si no te alcanza
const CLIP_FIJAR: String = "Idle_2_HeadLow"
# --- 4 · buscar ---
const V_ZIGZAG: float = 3.3
const T_ZIG: float = 0.35                   ## s entre dos cambios de lado
const ANGULO_ZIG: float = 50.0              ## grados a cada lado de la dirección de huida
const T_ZIGZAG_MAX: float = 6.0             ## s: si no consigue salir de la luz, deja de huir y pelea sin velo
# --- 2 · haz ---
const FASE_LADRON: int = 2
const T_LADRON_CADA: float = 9.0            ## s de acecho con velo entre dos robos
const D_LADRON: float = 1.6                 ## u de la antorcha a las que se planta
const V_LADRON: float = 3.0
const T_LADRON_IR_MAX: float = 5.0
const T_ESCARBA: float = 2.0                ## s quieto escarbando
const T_TRAS_LADRON: float = 0.8            ## s que sigue allí con la antorcha ya apagada
const CLIP_ESCARBA: String = "Eating"       ## el modelo no trae «escarbar»: de momento el de comer (cabeza al suelo)
# --- 3 · rebote ---
const CELDAS_REFUGIO: Array[Vector2i] = [Vector2i(1, 4), Vector2i(11, 4)]     ## el fondo de cada rincón, pegado a la pared; su antorcha está en la casilla de al lado, tapada por dos rocas (ver el mapa)
const HERIDO_FRAC: float = 0.15             ## fracción de la vida perdida desde el último refugio para buscar otro
const V_REFUGIO: float = 3.3
const T_REFUGIO_IR_MAX: float = 7.0
const T_REFUGIO: float = 3.0                ## s a oscuras en el refugio para recuperar el velo
const T_ACORRALADO: float = 4.0             ## s que aguanta en el refugio iluminado antes de salir
const D_DEFIENDE: float = 3.2               ## u: si te acercas tanto al refugio, te embiste
const CLIP_REFUGIO: String = "Idle_2_HeadLow"

var activo: bool = true                     ## false = el jefe de antes (pruebas)
var modo: String = ""                       ## "", retrocede, zigzag, ladron_ir, ladron, refugio_ir, refugio
var cuenta: Dictionary = {}                 ## teme_muro, muro_protege, cruza_fuego, fija, esquivada, zigzag, ladron_va, ladron, ladron_cortado, refugio, velo_recuperado, sin_refugio, defiende
var forzar_ladron: bool = false             ## solo pruebas: roba la luz ya, en cualquier fase
var _g: Node = null
var _f: Node = null
var _m: Node3D = null
var _puesto: bool = false
var _t_modo: float = 0.0
var _t_grune: float = 0.0
var _fuego_p := Vector3.ZERO
var _huyo: bool = false                     ## ya ha huido (o no le toca) en esta pérdida de velo
var _signo: float = 1.0
var _t_zig: float = 0.0
var _t_bloq: float = 0.0
var dominio := false
var version_completa := false
var _t_ladron: float = T_LADRON_CADA * 0.5
var _brasero: Reactivo3D = null
var _meta := Vector3.ZERO
var _vida_modo: float = 0.0
var _apagada: bool = false
var _luz_robo: OmniLight3D
var _energia: float
var _vida_ref: float = -1.0                 ## vida al salir del último refugio
var _t_luz_ref: float = 0.0
var _fijando: bool = false
var _corria: bool = false
var carreras: int = 0
var _salida := Vector3.ZERO
var _en_fuego: bool = false
var _protegida: bool = false


func _ready() -> void:
	_m = get_parent() as Node3D
	_g = _m.get_node_or_null("CanouroJefe")
	_f = _m.get_node_or_null("FasesJefe")


func ocupado() -> bool:
	return modo != ""


func _sumar(que: String) -> void:
	cuenta[que] = int(cuenta.get(que, 0)) + 1
	if Engine.has_meta("can_lab"): Engine.get_meta("can_lab").native_event(que)
	PlayLog.event("canouro_jefe_glifo", {"que": que})


func _physics_process(_delta: float) -> void:
	if is_instance_valid(_luz_robo) and (not is_instance_valid(_g.jefe) or _g.jefe.muerto):
		_restaurar_luz()
	if _g == null or _puesto:
		return
	var jefe: Combate3D = _g.get("jefe") as Combate3D
	if jefe == null or not is_instance_valid(jefe) or jefe._cv2 == null:
		return
	_puesto = true
	_vida_ref = jefe.health
	jefe.ia_propia = _ia
	jefe._cv2.embestida_recta = activo
	jefe._cv2.t_fijar = T_FIJAR
	jefe._cv2.d_sobrepasa = D_SOBREPASA


## 22/12/2026: ella murió y reaparece (lo llama `pt_canouro_jefe_fases.gd`, `_al_reaparecer`). Deja lo de este guion como al empezar la pelea. Lo que más se notaba: `_vida_ref` se quedaba en
## la vida baja del intento anterior y, con el jefe curado, no volvía a buscar refugio hasta estar otra vez casi muerto.
func reiniciar() -> void:
	_restaurar_luz()
	_entrar("")
	_brasero = null
	_apagada = false
	_t_ladron = 6.0 if dominio else T_LADRON_CADA * 0.5
	carreras = 0
	_t_grune = 0.0
	_t_zig = 0.0
	_t_luz_ref = 0.0
	_huyo = false
	_fijando = false
	_corria = false
	_en_fuego = false
	_protegida = false
	if _g == null:
		return
	_g.set("sin_deslumbrar", false)
	var jefe: Combate3D = _g.get("jefe") as Combate3D
	if jefe == null or not is_instance_valid(jefe) or jefe.muerto or jefe._cv2 == null:
		return
	_vida_ref = jefe.vida_max
	jefe.stun_timer = 0.0                         # el exhausto o el aullido que tuviera a medias
	jefe._cv2._volver_a_orbitar()
	if jefe._cv2.expuesto():
		jefe._cv2._t_niebla = 0.0                # el velo le rebrota ya


## La IA de encargo (`Combate3D.ia_propia`): true = este fotograma mando yo.
func _ia(delta: float, vel: float) -> bool:
	if Engine.has_meta("can_lab") and Engine.get_meta("can_lab").level >= 1 and Engine.get_meta("can_lab").control(delta, vel): return true
	var jefe: Combate3D = _g.get("jefe") as Combate3D
	var cv2: CanouroV2 = jefe._cv2
	var jug: Jugador3D = jefe.jugador
	cv2.embestida_recta = activo
	if not activo or jug == null or not is_instance_valid(jug):
		jefe.sin_miedo_fuego = false
		return false
	_t_grune -= delta
	var corre: bool = modo == "" and cv2.fase == CanouroV2.Fase.EMBESTIDA and cv2.corriendo_recto
	jefe.sin_miedo_fuego = corre                 # 1: ya embistiendo no se para ante el fuego
	_embestida_comprometida(jefe, cv2, corre)
	if _f != null and _f._t_cadena > 0.0 and not cv2.expuesto() and modo == "":
		var eje := jefe.position - jug.position
		var lado := Vector3(eje.z, 0.0, -eje.x).normalized() * cv2._sentido
		if not jefe._puede_estar(jefe.position + lado * CanouroV2.MIRAR_ADELANTE):
			lado = -lado
		jefe.mirada = -eje.normalized()
		cv2._andar(lado, V_ZIGZAG * vel, delta)
		return true
	match modo:
		"retrocede":
			return _retroceder(delta, vel, jefe, cv2)
		"zigzag":
			return _zigzag(delta, vel, jefe, cv2, jug)
		"ladron_ir", "ladron":
			return _ladron(delta, vel, jefe, cv2, jug)
		"refugio_ir", "refugio":
			return _refugio(delta, vel, jefe, cv2, jug)
	# --- sin modo: ¿empieza alguno? ---
	if cv2.expuesto():
		if not _huyo:
			_huyo = true
			cv2._volver_a_orbitar()
			if not dominio and _vida_ref - jefe.health >= Guion.VIDA * HERIDO_FRAC and not corre:
				_empezar_refugio(jefe, jug)
			else:
				_entrar("zigzag")
				_sumar("zigzag")
			return true
	else:
		_huyo = false
	if not jug.muerto and not jefe._ve(Combate3D.RADIO_SOLTAR):
		if cv2.fase == CanouroV2.Fase.EMBESTIDA:
			cv2.ia(delta, vel)                    # la embestida está comprometida: la acaba aunque te pierda de vista
			return true
		# Lejos o tapado por una roca (a oscuras solo ve a 3 casillas): vuelve hacia ella en vez de rendirse.
		if cv2.fase != CanouroV2.Fase.ORBITA:
			cv2._volver_a_orbitar()
		jefe.objetivo = jug
		jefe.vista_perdida = 0.0
		_ir(jefe, cv2, jug.position, CanouroV2.V_ACERCARSE * vel, delta)
		return true
	if cv2.fase == CanouroV2.Fase.ORBITA or cv2.fase == CanouroV2.Fase.HUIDA:
		var fuego: Dictionary = _fuego_peligroso(jefe)
		if not fuego.is_empty():
			# Con un fuego entre los dos no arranca la embestida: te protege mientras preparas otro hechizo.
			if cv2.fase == CanouroV2.Fase.ORBITA and jefe._celdas_entre(jefe.position, jug.position, fuego):
				cv2._t_espera = maxf(cv2._t_espera, 0.5)
				if not _protegida:
					_protegida = true
					_sumar("muro_protege")
			else:
				_protegida = false
			if _t_grune <= 0.0:
				var cerca := Vector3.INF
				for c in fuego:
					var p: Vector3 = Terreno3D.centro_de(c, jefe.position.y)
					if Guion._plano(p, jefe.position) <= D_TEME_MURO and (cerca == Vector3.INF or Guion._plano(p, jefe.position) < Guion._plano(cerca, jefe.position)):
						cerca = p
				if cerca != Vector3.INF:
					_fuego_p = cerca
					_salida = _lateral_libre(jefe, jefe.position - cerca, fuego)
					_entrar("retrocede")
					cv2._sentido = -cv2._sentido         # y busca cómo rodearlo por el otro lado
					cv2._t_sentido = CanouroV2.T_SENTIDO_MAX
					jefe.texto("Grrr…", Color(1.0, 0.6, 0.3), 0.32)
					_sumar("teme_muro")
					return true
		else:
			_protegida = false
	if cv2.fase == CanouroV2.Fase.ORBITA and not cv2.expuesto() and (forzar_ladron or (_f != null and int(_f.get("fase")) >= FASE_LADRON)):
		_t_ladron -= delta
		if (_t_ladron <= 0.0 and carreras >= 2 and (not version_completa or int(_f.get("fase")) < 3)) or forzar_ladron:
			if _empezar_ladron(jefe, jug):
				return true
			_t_ladron = 1.0
	return false


func _entrar(m: String) -> void:
	modo = m
	_t_modo = 0.0
	_t_bloq = 0.0


func _soltar(jefe: Combate3D, cv2: CanouroV2) -> void:
	modo = ""
	_g.set("sin_deslumbrar", false)
	cv2._volver_a_orbitar()
	jefe.objetivo = jefe.jugador
	jefe.vista_perdida = 0.0


func _ir(jefe: Combate3D, cv2: CanouroV2, meta: Vector3, v: float, delta: float) -> bool:
	var d: Vector3 = meta - jefe.position
	d.y = 0.0
	if d.length() > 0.05:
		jefe.mirada = d.normalized()
	return cv2._andar(jefe._dir_hacia(meta, delta), v, delta, true)


func _parado(jefe: Combate3D, mira: Vector3) -> void:
	jefe.moviendo = 0
	var d: Vector3 = mira - jefe.position
	d.y = 0.0
	if d.length() > 0.05:
		jefe.mirada = d.normalized()


## Las casillas con fuego que asusta (zona de hechizo, objeto ardiendo). Los braseros y el suelo quemado no.
func _fuego_peligroso(jefe: Combate3D) -> Dictionary:
	var r: Dictionary = {}
	var todo: Dictionary = Combate3D.celdas_de_fuego(get_tree(), jefe.lanz)
	for c in todo:
		if int(todo[c]) >= Combate3D.FUEGO_PELIGRO:
			r[c] = true
	return r


# ---------------------------------------------------------------------------------------------------------------- 1 · muro
func _lateral_libre(jefe: Combate3D, eje: Vector3, fuego: Dictionary) -> Vector3:
	var lateral := Vector3(-eje.z, 0.0, eje.x).normalized()
	var mejor := Vector3.ZERO
	var distancia := INF
	for dir: Vector3 in [lateral, -lateral]:
		for i in range(1, 13):
			var p := jefe.position + dir * (0.5 * i)
			if not jefe._puede_estar(p):
				break
			if not fuego.has(Terreno3D.celda_de(p)) and not fuego.has(Terreno3D.celda_de(p - eje.normalized() * 2.0)):
				if i < distancia:
					mejor = dir
					distancia = i
				break
	return mejor


func _retroceder(delta: float, vel: float, jefe: Combate3D, cv2: CanouroV2) -> bool:
	_t_modo += delta
	var lejos: Vector3 = jefe.position - _fuego_p
	lejos.y = 0.0
	lejos = lejos.normalized() if lejos.length() > 0.05 else -jefe.mirada
	var lateral := _t_modo >= T_RETROCEDE * 0.55 and _salida != Vector3.ZERO
	var dir := (lejos + _salida * 1.8).normalized() if lateral else lejos
	cv2._andar(dir, V_RETROCEDE * vel * (1.7 if lateral else 1.0), delta)
	jefe.mirada = _salida if _salida != Vector3.ZERO else -lejos
	if _t_modo >= T_RETROCEDE:
		modo = ""
		_t_grune = T_GRUNE_CADA
		cv2._t_espera = maxf(cv2._t_espera, 1.0)
	return true


# ---------------------------------------------------------------------------------------------------------------- 5 · flecha
func _embestida_comprometida(jefe: Combate3D, cv2: CanouroV2, corre: bool) -> void:
	var emb: bool = modo == "" and cv2.fase == CanouroV2.Fase.EMBESTIDA
	if emb and not cv2.corriendo_recto and not _fijando:
		_fijando = true
		_sumar("fija")
		if bool(_g.call("_clip", CLIP_FIJAR, T_FIJAR)):
			_g.call("_como_idle")
	if not emb:
		_fijando = false
	if corre and not _corria:
		carreras += 1
	_corria = corre
	if corre:
		var dentro: bool = _fuego_peligroso(jefe).has(Terreno3D.celda_de(jefe.position))
		if dentro and not _en_fuego:
			_sumar("cruza_fuego")
		_en_fuego = dentro
	else:
		_en_fuego = false


# ---------------------------------------------------------------------------------------------------------------- 4 · buscar
func _luces() -> Array:
	var res: Array = []
	for mt in (_g.get("motes") as Array):
		res.append([mt["p"], float(mt.get("r", Guion.RADIO_MOTE))])
	for r in (_m.get("_reactivos") as Array):
		if is_instance_valid(r) and r.tipo == "brasero" and bool(r.is_lit):
			res.append([(r as Node3D).global_position, Guion.RADIO_ANTORCHA])
	return res


func _zigzag(delta: float, vel: float, jefe: Combate3D, cv2: CanouroV2, jug: Jugador3D) -> bool:
	_t_modo += delta
	if not cv2.expuesto() or _t_modo > T_ZIGZAG_MAX:
		_soltar(jefe, cv2)                        # ya tiene velo otra vez (o no hay por dónde salir de la luz: pelea sin velo)
		return false
	var lejos := Vector3.ZERO
	for l in _luces():
		var d: Vector3 = jefe.position - (l[0] as Vector3)
		d.y = 0.0
		var alcance: float = float(l[1]) + 1.5
		if d.length() < alcance:
			lejos += (d.normalized() if d.length() > 0.05 else -jefe.mirada) * (alcance - d.length())
	var del_j: Vector3 = jefe.position - jug.position
	del_j.y = 0.0
	lejos += del_j.normalized() * (0.6 if lejos.length() > 0.01 else 1.0)
	lejos = lejos.normalized() if lejos.length() > 0.01 else Vector3.RIGHT
	_t_zig -= delta
	if _t_zig <= 0.0:
		_t_zig = T_ZIG
		_signo = -_signo
	var dir: Vector3 = lejos.rotated(Vector3.UP, deg_to_rad(ANGULO_ZIG) * _signo)
	if not jefe._puede_estar(jefe.position + dir * CanouroV2.MIRAR_ADELANTE):
		dir = lejos.rotated(Vector3.UP, -deg_to_rad(ANGULO_ZIG) * _signo)
		if not jefe._puede_estar(jefe.position + dir * CanouroV2.MIRAR_ADELANTE):
			dir = Vector3(-lejos.z, 0.0, lejos.x) * _signo          # acorralado contra la pared: de lado
	jefe.mirada = dir
	cv2._andar(dir, V_ZIGZAG * vel, delta)
	return true


# ---------------------------------------------------------------------------------------------------------------- 2 · haz
func _da_tiempo(b: Reactivo3D, viaje: float) -> bool:
	return not b.rele_activo or b.rele_dura - b._t_rele > viaje + T_ESCARBA + 0.1


func _empezar_ladron(jefe: Combate3D, jug: Jugador3D) -> bool:
	var mejor: Reactivo3D = null
	for r in (_m.get("_reactivos") as Array):
		if is_instance_valid(r) and r.tipo == "brasero" and bool(r.is_lit):
			if not _da_tiempo(r, Guion._plano(jefe.position, r.global_position) / V_LADRON):
				continue
			if mejor == null or Guion._plano(jefe.position, (r as Node3D).global_position) < Guion._plano(jefe.position, mejor.global_position):
				mejor = r
	if mejor == null:
		return false
	_brasero = mejor
	carreras = 0
	var a_j: Vector3 = jug.position - mejor.global_position
	a_j.y = 0.0
	a_j = a_j.normalized() if a_j.length() > 0.05 else Vector3.BACK
	_meta = mejor.global_position + a_j * D_LADRON          # delante: entre la antorcha y la jugadora
	_meta.y = jefe.position.y
	_apagada = false
	_huyo = true                                  # la luz de la antorcha le quita el velo, pero esta vez no huye: va a por ella
	_g.set("sin_deslumbrar", true)
	_entrar("ladron_ir")
	_sumar("ladron_va")
	return true


func _ladron(delta: float, vel: float, jefe: Combate3D, cv2: CanouroV2, jug: Jugador3D) -> bool:
	_t_modo += delta
	if _brasero == null or not is_instance_valid(_brasero):
		_soltar(jefe, cv2)
		return false
	var pb: Vector3 = _brasero.global_position
	if modo == "ladron_ir":
		if not bool(_brasero.is_lit) or not _da_tiempo(_brasero, 0.0):
			_fin_ladron(jefe, cv2)                # se apagó sola por el camino
			return false
		var movido: bool = _ir(jefe, cv2, _meta, V_LADRON * vel, delta)
		_t_bloq = 0.0 if movido else _t_bloq + delta
		var llega: bool = Guion._plano(jefe.position, _meta) <= 0.45 or (_t_bloq > 0.3 and Guion._plano(jefe.position, pb) <= D_LADRON + 1.2)
		if llega:
			_entrar("ladron")
			_luz_robo = _brasero._luz
			if is_instance_valid(_luz_robo):
				_energia = _luz_robo.light_energy
			_vida_modo = jefe.health
			jefe.texto("Escarba…", Color(0.85, 0.7, 0.5), 0.32)
			Combate3D.flotante(_m, pb + Vector3(0.0, 2.0, 0.0), "¡Te roba la luz!", Color(1.0, 0.75, 0.4))
			if bool(_g.call("_clip", CLIP_ESCARBA, 0.0, 1.0, true)):
				_g.call("_como_idle")
		elif _t_modo > T_LADRON_IR_MAX or _t_bloq > 1.0:
			_fin_ladron(jefe, cv2)
			return false
		return true
	# Escarbando: quieto, de cara a la antorcha.
	_parado(jefe, pb)
	if not _apagada:
		if is_instance_valid(_luz_robo):
			_luz_robo.light_energy = _energia * lerpf(1.0, 0.15, minf(_t_modo / T_ESCARBA, 1.0))
		if int(_t_modo * 4.0) > int((_t_modo - delta) * 4.0):
			Sensacion3D.polvo(_m, jefe.position.lerp(pb, 0.55), 0.45)
	if not _apagada and jefe.health < _vida_modo - 0.5:
		# Le han dado (un haz lo atraviesa y además deja la antorcha encendida): suelta la antorcha y huye.
		_sumar("ladron_cortado")
		jefe.texto("¡Interrumpido!", Color(1.0, 0.85, 0.4), 0.32)
		_fin_ladron(jefe, cv2)
		if cv2.expuesto():
			_entrar("zigzag")
			_sumar("zigzag")
			return true
		return false
	if not _apagada and _t_modo >= T_ESCARBA:
		_apagada = true
		if bool(_brasero.is_lit):
			_brasero.apagar_llama()
			_sumar("ladron")
	if _t_modo >= T_ESCARBA + T_TRAS_LADRON:
		_fin_ladron(jefe, cv2)
		return false
	return true


func _fin_ladron(jefe: Combate3D, cv2: CanouroV2) -> void:
	_restaurar_luz()
	_t_ladron = 12.0 if dominio else T_LADRON_CADA
	_brasero = null
	_soltar(jefe, cv2)


func _restaurar_luz() -> void:
	if is_instance_valid(_luz_robo):
		_luz_robo.light_energy = _energia
	_luz_robo = null


# ---------------------------------------------------------------------------------------------------------------- 3 · rebote
func _empezar_refugio(jefe: Combate3D, jug: Jugador3D) -> void:
	var mejor := Vector3.INF
	for c in CELDAS_REFUGIO:
		var p: Vector3 = Terreno3D.centro_de(c, jefe.position.y)
		if mejor == Vector3.INF or Guion._plano(p, jug.position) > Guion._plano(mejor, jug.position):
			mejor = p                             # el más lejano a la jugadora
	_meta = mejor
	_t_luz_ref = 0.0
	_entrar("refugio_ir")
	jefe.texto("¡Se refugia!", Color(0.8, 0.7, 1.0), 0.32)
	_sumar("refugio")


func _refugio(delta: float, vel: float, jefe: Combate3D, cv2: CanouroV2, jug: Jugador3D) -> bool:
	_t_modo += delta
	if modo == "refugio_ir":
		if cv2.expuesto():
			cv2._t_niebla = maxf(cv2._t_niebla, 1.0)     # herido, el velo no le vuelve por el camino
		var movido: bool = _ir(jefe, cv2, _meta, V_REFUGIO * vel, delta)
		_t_bloq = 0.0 if movido else _t_bloq + delta
		if Guion._plano(jefe.position, _meta) <= 0.5:
			_entrar("refugio")
			if bool(_g.call("_clip", CLIP_REFUGIO, 0.0, 1.0, true)):
				_g.call("_como_idle")
		elif _t_modo > T_REFUGIO_IR_MAX or _t_bloq > 1.0:
			_sumar("refugio_fallido")             # no ha podido llegar: huye como siempre (sigue herido: lo intentará otra vez)
			_entrar("zigzag")
		return true
	_parado(jefe, jug.position)
	if Guion._plano(jefe.position, jug.position) <= D_DEFIENDE:
		# Has rodeado la roca: sale a por ti.
		_sumar("defiende")
		_vida_ref = jefe.health
		_soltar(jefe, cv2)
		cv2._empezar_embestida()
		return false
	if bool(_g.call("hay_luz_en", jefe.position)):
		# La antorcha del refugio está encendida (una flecha con rebote llega): no recupera el velo.
		_t_luz_ref += delta
		_t_modo = 0.0
		if _t_luz_ref >= T_ACORRALADO:
			_sumar("sin_refugio")
			_vida_ref = jefe.health
			_entrar("zigzag")
		return true
	if cv2.expuesto():
		cv2._t_niebla = maxf(cv2._t_niebla, 0.3)
	if _t_modo >= T_REFUGIO:
		cv2._t_niebla = 0.0                       # a oscuras y a cubierto: el velo le rebrota
		_vida_ref = jefe.health
		_sumar("velo_recuperado")
		_soltar(jefe, cv2)
		return false
	return true

extends SkeletonModifier3D
## 26/12/2026 · CAPA DE PULIDO de la animación de combate del Canouro: cola, orejas, mirada, boca, gestos de cabeza y empuje del cuerpo, encima del clip y sin tocarlo.
## Los muelles avanzan en `avanzar(dt)` (lo llama canouro_actuacion.mover); `_process_modification` solo pinta los valores actuales sobre la pose que deja el clip
## (Skeleton3D la restaura después de dibujar: nada se acumula). Alt+F7 en el combate compara antes y después.
## Ejes del ANIMAL: x = su izquierda, y = arriba, z = delante. Giro + sobre x = morro abajo (cola arriba); + sobre y = hacia su izquierda (la cola, a su derecha).

# --- interruptores (static: se cambian en vivo y en las pruebas) ---
static var ACTIVO := true       ## todo. false = exactamente como antes
static var RITMO := true        ## deformación del tiempo del zarpazo y del golpe de suelo (la aplica canouro_actuacion)
static var COLA := true
static var OREJAS := true
static var MIRADA := true
static var BOCA := true
static var GESTOS := true       ## cabeza baja, ladeo, negar, sacudir, cabeceo del jadeo
static var EMPUJE := true       ## el cuerpo entero se echa atrás y adelante en el zarpazo
static var TEMBLOR := true      ## temblor de cámara en tres momentos (lo aplica canouro_actuacion)
static var MORDISCO := true     ## el mordisco (C34) como tercer ataque de cerca y remate de la carga (lo aplica canouro_actuacion)
static var COJERA := true       ## en la fase 3 galopa y apunta cojeando (C35 y C36; lo aplica canouro_actuacion)

# --- 27/12/2026 · VER EL TAMAÑO DE ANTES (Alt+F9, no depende de ACTIVO) ---
## Solo cambia el cuerpo que se ve. La colisión, las áreas de daño, los avisos y los tiempos siguen en el tamaño de combate (canouro_tamano.JEFE).
const Tamano = preload("res://presentacion/canouro_tamano.gd")
static var TAMANO_VISTO := 1.0                  ## × el tamaño de combate (1 = como es)

# --- mirada ---
const MIRADA_GUINADA := 60.0                    ## ° máximos a cada lado
const MIRADA_CABECEO := 20.0
const MIRADA_OMEGA := 9.0                       ## muelle: rapidez
const MIRADA_AMORTIGUA := 0.6                   ## muelle: <1 rebota un poco
const CADENA_CABEZA := [["Neck1", 0.20], ["Neck2", 0.25], ["Neck3", 0.25], ["Head", 0.30]]
# --- boca ---
const CLIP_RUGIDO := "C12_Rugido"
const FRAC_BOCA_MAX := 0.56                     ## instante del rugido con la boca más abierta
const BOCA_DEL_CLIP := [5, 8, 12, 24, 25, 26, 27, 29, 30, 31, 32, 33, 34]   ## clips con buena pista de mandíbula: no se tocan
const JADEO_HZ := 1.6
const JADEO_HZ_FASE3 := 2.4
const JADEO_CABECEO := 2.5                      ## °
const GRUNIDO_BOCA := 0.2
const GRUNIDO_DURA := 0.5
const GRUNIDO_CADA := Vector2(3.0, 5.0)         ## s
const GRUNIDO_DISTANCIA := 4.5                  ## u
# --- orejas ---
const OREJA_ATRAS := [20.0, 2.0, 0.0, 0.0]      ## ° de cada tramo (Ear1…4) con las orejas pegadas; se suman de base a punta. Con más, el lomo de la oreja se curva como un cuerno
const OREJA_SACUDIDA := 14.0                    ## ° de la sacudida suelta
const OREJA_CADA := Vector2(2.0, 5.0)
const OREJA_RETRASO := 0.035                    ## ° por cada °/s de giro de la cabeza
const OREJA_TOPE := 48.0
# --- cola ---
const COLA_ALZADA := 55.0                       ## ° de toda la cadena con cola_alto = ±1
const COLA_REPARTO := [0.30, 0.20, 0.15, 0.10, 0.08, 0.07, 0.05, 0.05]
const COLA_VAIVEN_TRAMO := 0.22                 ## parte del vaivén que pone cada tramo
const COLA_DESFASE := 0.5                       ## rad de onda entre un tramo y el siguiente
const COLA_RETRASO := 0.035                     ## s de retraso de la inercia por tramo
const COLA_OMEGA := 8.0
const COLA_AMORTIGUA := 0.35
const COLA_POR_GIRO := 0.22                     ## ° de cola por cada °/s que gira el cuerpo
const COLA_POR_ACEL := 1.4                      ## ° de cola por cada u/s² de aceleración
const COLA_TOPE_TOTAL := 70.0                   ## ° máximos de la inercia
const COLA_TOPE_TRAMO := 14.0                   ## ° máximos por hueso (para que no se parta)
const HISTORIA_S := 0.5
# --- gestos ---
const SACUDIDA_HZ := 22.0
const SACUDIDA_CABEZA := 3.0                    ## °
const SACUDIDA_CUELLO := 1.5
const NIEGA_HZ := 1.6
const NIEGA_GRADOS := 16.0                      ## con 9 no se veía desde la cámara del juego
const LADEO_ZARPAZO := 12.0
# --- tiempos del acecho y la carga (s que faltan) ---
const IMPULSO_FINAL := 0.75
const LEVANTA_MORRO := 0.15
const AVISO_CARGA := 0.55

## Velocidad (unidades por segundo) con la que cada parámetro va hacia su objetivo.
const VEL := {"mirada": 4.0, "boca": 7.0, "jadeo": 3.0, "orejas": 7.0, "cola_alto": 2.5, "cola_vaiven": 80.0, "cola_ritmo": 12.0,
	"sacudida": 8.0, "niega": 4.0, "cabeza_baja": 140.0, "ladeo": 70.0, "empuje": 5.0}
const NEUTRO := {"mirada": 0.0, "boca": 0.0, "jadeo": 0.0, "orejas": 0.0, "cola_alto": 0.0, "cola_vaiven": 0.0, "cola_ritmo": 0.5,
	"sacudida": 0.0, "niega": 0.0, "cabeza_baja": 0.0, "ladeo": 0.0, "empuje": 0.0}
## Objetivos fijos por estado; lo que no se nombra vale NEUTRO. Las variaciones dentro del estado (zarpazo, acecho, carga…) están en `_objetivos`.
const ESTADOS := {
	"GUARDIA": {"mirada": 1.0, "cola_vaiven": 14.0, "cola_ritmo": 0.35},
	"AVANCE": {"mirada": 0.9, "boca": 0.12, "orejas": 0.3, "cola_vaiven": 8.0, "cola_ritmo": 0.9},
	"ZARPAZO": {"orejas": 1.0},
	"MORDISCO": {"orejas": 1.0, "cola_alto": 0.3, "cola_vaiven": 10.0, "cola_ritmo": 1.0},   # cuerpo, cabeza y boca van en el clip
	"ABSORBER": {"orejas": 1.0},
	"DESLUMBRADO": {"orejas": 1.0},
	"HERIDA": {"orejas": 1.0},
	"MOTA": {"orejas": 1.0},
	"EXPUESTO": {"jadeo": 1.0, "orejas": 0.7, "cola_alto": -0.8, "mirada": 0.35},
	"PATRULLA": {"mirada": 0.8, "orejas": 0.3, "boca": 0.15},
	"AMAGO": {"orejas": 1.0, "boca": 0.35, "cola_vaiven": 30.0, "cola_ritmo": 3.0},
	"RUGIDO": {"orejas": 1.0, "cola_alto": 0.8},
	"FIJA": {"orejas": 0.6, "cola_vaiven": 18.0, "cola_ritmo": 0.5, "mirada": 0.6},
	"SALTO": {"orejas": 1.0},
	"GARRA": {"orejas": 1.0},
	"BARRIDO": {"orejas": 1.0, "boca": 0.4},
	"APUNTA": {"mirada": 1.0, "orejas": 0.5, "boca": 0.15},
	"FIJA_CARGA": {"cabeza_baja": 10.0, "niega": 1.0, "orejas": 0.8, "cola_alto": 0.7},
	"CORRE": {"boca": 0.5, "orejas": 1.0, "cabeza_baja": 6.0},
	"FRENA": {"boca": 0.2, "orejas": 0.6, "mirada": 0.5},
	"DERRAPE": {},
	"PASOS": {},
	"TAMBALEO": {"jadeo": 0.6, "mirada": 0.2},
	"FINAL": {},
	"NEUTRO": {},
}

var estado := "NEUTRO"
var clip := 0
var p: Dictionary = NEUTRO.duplicate()          ## valores actuales
var objetivo: Dictionary = NEUTRO.duplicate()
var dbg := {}                                   ## últimos valores aplicados (para las pruebas)

var _sk: Skeleton3D
var _cuerpo: Node3D                             ## el Pj3D: su +z es el delante del animal
var _ejes := Basis.IDENTITY                     ## del animal al esqueleto
var _h := {}
var _raices: Array[int] = []
var _q_boca_reposo := Quaternion.IDENTITY
var _q_boca_abierta := Quaternion.IDENTITY
var _datos := {}
var _punto := Vector3.ZERO
var _t := 0.0
var _fase_jadeo := 0.0
var _fase_vaiven := 0.0
var _mirada_ang := Vector2.ZERO                 ## x = guiñada, y = cabeceo (°)
var _mirada_vel := Vector2.ZERO
var _peso_boca := 0.0                           ## 0 = manda el clip, 1 = manda esta capa
var _grunido_en := 2.0
var _grunido := 0.0
var _oreja_en := 2.0
var _oreja_t := 9.0
var _oreja_lado := 0
var _oreja_ang := 0.0                           ## retraso y golpes (°)
var _oreja_vel := 0.0
var _cola := Vector2.ZERO                       ## inercia: x = guiñada, y = cabeceo (°)
var _cola_vel := Vector2.ZERO
var _cuello_golpe := 0.0
var _cuello_golpe_vel := 0.0
var _historia: Array = []                       ## [t, Vector2]
var _hay_previo := false
var _pos_previa := Vector3.ZERO
var _vel_previa := Vector3.ZERO
var _yaw_previo := 0.0
var _rotulo: Label = null
var _rotulo_t := 0.0
var _tamano_puesto := 1.0                       ## el TAMANO_VISTO que lleva ya este cuerpo


## `cuerpo` es el Pj3D; `biblioteca` la de los gestos (de C12 sale la pose de boca abierta). El hueso «Jaw» ya tiene que existir.
func montar(sk: Skeleton3D, cuerpo: Node3D, biblioteca: AnimationLibrary) -> void:
	_sk = sk
	_cuerpo = cuerpo
	sk.add_child(self)
	_ejes = (cuerpo.global_transform.affine_inverse() * sk.global_transform).basis.orthonormalized().inverse()
	for n: String in ["Neck1", "Neck2", "Neck3", "Head", "Jaw"]:
		_h[n] = sk.find_bone(n)
	for lado: String in ["L", "R"]:
		for i in range(1, 5):
			_h["Ear%d.%s" % [i, lado]] = sk.find_bone("Ear%d.%s" % [i, lado])
	for i in range(1, 9):
		_h["Tail%d" % i] = sk.find_bone("Tail%d" % i)
	for i in sk.get_bone_count():
		if sk.get_bone_parent(i) < 0:
			_raices.append(i)
	_q_boca_reposo = sk.get_bone_rest(_h["Jaw"]).basis.get_rotation_quaternion()
	_q_boca_abierta = _q_boca_reposo
	var rugido := biblioteca.get_animation(CLIP_RUGIDO)
	for pista in rugido.get_track_count():
		if rugido.track_get_type(pista) == Animation.TYPE_ROTATION_3D and String(rugido.track_get_path(pista).get_concatenated_subnames()) == "Jaw":
			_q_boca_abierta = rugido.rotation_track_interpolate(pista, rugido.length * FRAC_BOCA_MAX)
	poner_tamano()


## Lleva el cuerpo a TAMANO_VISTO. Multiplica la escala que tenga (no la pisa) para no deshacer un aplastamiento en curso.
func poner_tamano() -> void:
	if not is_instance_valid(_cuerpo) or is_equal_approx(_tamano_puesto, TAMANO_VISTO):
		return
	_cuerpo.scale *= TAMANO_VISTO / _tamano_puesto
	_tamano_puesto = TAMANO_VISTO
	if _cuerpo.has_method("_actualizar_silueta"):
		_cuerpo.call("_actualizar_silueta")


## `d`: clip (id), k (progreso 0…1), resta (s que quedan), destino, fase, punto (Vector3 global al que mirar), distancia (a la jugadora).
func fijar(nuevo: String, d: Dictionary) -> void:
	var entra := nuevo != estado
	estado = nuevo if ESTADOS.has(nuevo) else "NEUTRO"
	_datos = d
	clip = int(d.get("clip", 0))
	_punto = d.get("punto", _punto)
	if entra:
		if estado in ["ABSORBER", "DESLUMBRADO", "HERIDA", "MOTA", "DERRAPE"]:
			golpe(-_delante(), 1.0 if estado != "ABSORBER" else 0.6)
		elif estado == "GARRA":
			golpe(Vector3.DOWN, 1.2)


func neutro() -> void:
	estado = "NEUTRO"
	_datos = {}
	clip = 0


## Impulso a los muelles (cola, orejas, cuello): un golpe recibido o un choque. `dir_global` = hacia dónde empuja.
func golpe(dir_global: Vector3, fuerza: float) -> void:
	if not is_instance_valid(_cuerpo):
		return
	var l := _cuerpo.global_basis.orthonormalized().inverse() * dir_global.normalized()
	var lado := l.x if absf(l.x) > 0.2 else (0.5 if randf() > 0.5 else -0.5)
	_cola_vel += Vector2(lado * 260.0, 220.0 * (-1.0 if l.y > 0.5 else 1.0)) * fuerza
	_oreja_vel += 220.0 * fuerza
	_cuello_golpe_vel += 70.0 * fuerza


func _delante() -> Vector3:
	return _cuerpo.global_basis.z.normalized()


func _objetivos() -> void:
	objetivo = NEUTRO.duplicate()
	objetivo.merge(ESTADOS[estado], true)
	var k := float(_datos.get("k", 0.0))
	var resta := float(_datos.get("resta", 9.0))
	match estado:
		"GUARDIA":
			if _grunido > 0.0:
				objetivo.boca = GRUNIDO_BOCA
		"ZARPAZO":
			objetivo.boca = 0.45 if k < 0.45 else (0.2 if k >= 0.56 and k < 0.75 else 0.0)
			# 3 (Zarpazo_I) barre con la mano izquierda y 4 (Zarpazo_D) con la derecha: la cabeza se ladea hacia ella mientras la levanta. (Ladeo + = a su derecha.)
			objetivo.ladeo = (-LADEO_ZARPAZO if clip == 3 else LADEO_ZARPAZO) if k < 0.46 else 0.0
			objetivo.empuje = _curva(k, [Vector2(0.0, 0.0), Vector2(0.35, -0.10), Vector2(0.53, 0.38), Vector2(0.72, 0.38), Vector2(1.0, 0.0)])
		"RUGIDO":
			objetivo.sacudida = 1.0 if k >= 0.25 and k <= 0.8 else 0.0
		"FIJA":
			if resta <= IMPULSO_FINAL:
				objetivo.merge({"cola_vaiven": 55.0, "cola_ritmo": 3.5, "orejas": 1.0, "boca": 0.3, "cabeza_baja": 8.0}, true)
			if resta <= LEVANTA_MORRO:
				objetivo.cabeza_baja = -6.0
		"FIJA_CARGA":
			if resta <= AVISO_CARGA:
				objetivo.merge({"niega": 0.0, "boca": 1.0, "sacudida": 0.6, "orejas": 1.0, "cola_alto": 1.0}, true)
		"SALTO":
			objetivo.boca = 0.6 if String(_datos.get("destino", "")) == "GARRA" else 0.0
		"GARRA":
			objetivo.boca = 0.6 * (1.0 - clampf(float(_datos.get("t_estado", 0.0)) / 0.3, 0.0, 1.0))


static func _curva(x: float, puntos: Array) -> float:
	for i in range(1, puntos.size()):
		var b: Vector2 = puntos[i]
		if x <= b.x:
			var a: Vector2 = puntos[i - 1]
			return lerpf(a.y, b.y, smoothstep(0.0, 1.0, (x - a.x) / (b.x - a.x)))
	return (puntos.back() as Vector2).y


## Avanza objetivos, muelles y relojes.
func avanzar(dt: float) -> void:
	_rotulo_avanzar(dt)
	if dt <= 0.0 or not is_instance_valid(_sk) or not is_instance_valid(_cuerpo):
		return
	_t += dt
	_relojes(dt)
	_objetivos()
	for clave: String in p:
		var vel := float(VEL[clave])
		if clave == "boca" and estado == "ZARPAZO":
			vel = 18.0                                 # el bocado se cierra de golpe
		p[clave] = move_toward(float(p[clave]), float(objetivo[clave]), vel * dt)
	_peso_boca = move_toward(_peso_boca, 0.0 if BOCA_DEL_CLIP.has(clip) else 1.0, dt * 9.0)
	_fase_jadeo = fposmod(_fase_jadeo + TAU * (JADEO_HZ_FASE3 if int(_datos.get("fase", 1)) == 3 else JADEO_HZ) * dt, TAU)
	_fase_vaiven = fposmod(_fase_vaiven + TAU * float(p.cola_ritmo) * dt, TAU * 100.0)
	var cabeza_antes := _mirada_ang.x
	_mirar_hacia(dt)
	_fisica(dt, (_mirada_ang.x - cabeza_antes) / dt)


func _relojes(dt: float) -> void:
	_grunido = maxf(0.0, _grunido - dt)
	if estado == "GUARDIA" and float(_datos.get("distancia", 99.0)) < GRUNIDO_DISTANCIA:
		_grunido_en -= dt
		if _grunido_en <= 0.0:
			_grunido = GRUNIDO_DURA
			_grunido_en = randf_range(GRUNIDO_CADA.x, GRUNIDO_CADA.y)
	_oreja_t += dt
	_oreja_en -= dt
	if _oreja_en <= 0.0:
		_oreja_en = randf_range(OREJA_CADA.x, OREJA_CADA.y)
		if float(p.orejas) < 0.3:
			_oreja_t = 0.0
			_oreja_lado = randi() % 2


## La mirada: a qué ángulo (respecto al frente del animal) queda el punto, con un muelle que rebota un poco.
func _mirar_hacia(dt: float) -> void:
	var meta := Vector2.ZERO
	if float(p.mirada) > 0.0 and _h["Head"] >= 0:
		var cabeza := _sk.global_transform * _sk.get_bone_global_pose(_h["Head"]).origin
		var l := _cuerpo.global_basis.orthonormalized().inverse() * (_punto - cabeza)
		var plano := Vector2(l.x, l.z).length()
		if plano > 0.05:
			var guinada := rad_to_deg(atan2(l.x, l.z))
			var atras := 1.0 - smoothstep(130.0, 165.0, absf(guinada))    # a su espalda no se descoyunta
			meta.x = clampf(guinada, -MIRADA_GUINADA, MIRADA_GUINADA) * atras
			meta.y = clampf(rad_to_deg(atan2(-l.y, plano)), -MIRADA_CABECEO, MIRADA_CABECEO) * atras
			meta *= float(p.mirada)
	var queda := dt
	while queda > 0.0:
		var h := minf(queda, 1.0 / 60.0)
		_mirada_vel += ((meta - _mirada_ang) * MIRADA_OMEGA * MIRADA_OMEGA - _mirada_vel * 2.0 * MIRADA_AMORTIGUA * MIRADA_OMEGA) * h
		_mirada_ang += _mirada_vel * h
		queda -= h


## Inercia de cola, orejas y cuello a partir de cómo se mueve el cuerpo.
func _fisica(dt: float, giro_cabeza: float) -> void:
	var base := _cuerpo.global_basis.orthonormalized()
	var pos := _cuerpo.global_position
	var yaw := atan2(base.z.x, base.z.z)
	if not _hay_previo or pos.distance_to(_pos_previa) > 2.0:        # recién puesto o teletransportado
		_hay_previo = true
		_pos_previa = pos
		_yaw_previo = yaw
		_vel_previa = Vector3.ZERO
	var w := clampf(rad_to_deg(angle_difference(_yaw_previo, yaw)) / dt, -360.0, 360.0)
	var vel := (pos - _pos_previa) / dt
	var acel := base.inverse() * ((vel - _vel_previa) / dt).limit_length(30.0)
	_pos_previa = pos
	_yaw_previo = yaw
	_vel_previa = vel
	var meta := Vector2(-w * COLA_POR_GIRO + acel.x * COLA_POR_ACEL, -(acel.y + acel.z * 0.5) * COLA_POR_ACEL).limit_length(COLA_TOPE_TOTAL)
	var queda := dt
	while queda > 0.0:
		var h := minf(queda, 1.0 / 60.0)
		_cola_vel += ((meta - _cola) * COLA_OMEGA * COLA_OMEGA - _cola_vel * 2.0 * COLA_AMORTIGUA * COLA_OMEGA) * h
		_cola += _cola_vel * h
		var oreja_meta := clampf(absf(giro_cabeza) * OREJA_RETRASO, 0.0, 14.0)
		_oreja_vel += ((oreja_meta - _oreja_ang) * 196.0 - _oreja_vel * 12.0) * h
		_oreja_ang += _oreja_vel * h
		_cuello_golpe_vel += (-_cuello_golpe * 144.0 - _cuello_golpe_vel * 11.0) * h
		_cuello_golpe += _cuello_golpe_vel * h
		queda -= h
	_cola = _cola.limit_length(COLA_TOPE_TOTAL)
	_historia.append([_t, _cola])
	while _historia.size() > 2 and float(_historia[0][0]) < _t - HISTORIA_S:
		_historia.pop_front()


func _cola_hace(s: float) -> Vector2:
	var cuando := _t - s
	for i in range(_historia.size() - 1, -1, -1):
		if float(_historia[i][0]) <= cuando + 0.0001:
			return _historia[i][1]
	return Vector2.ZERO


# --- pintar sobre la pose del clip ---

func _process_modification() -> void:
	if not ACTIVO or _sk == null:
		dbg = {}
		return
	var punta_clip := _sk.get_bone_global_pose(_h["Tail8"]).origin
	if EMPUJE:
		_empujar()
	_pintar_cabeza()
	if BOCA:
		_pintar_boca()
	if COLA:
		_pintar_cola()
	dbg["cola_desvio"] = (_sk.global_basis * (_sk.get_bone_global_pose(_h["Tail8"]).origin - punta_clip)).length()
	dbg["cola_punta"] = _cuerpo.to_local(_sk.global_transform * _sk.get_bone_global_pose(_h["Tail8"]).origin)
	dbg["estado"] = estado


func _empujar() -> void:
	var d := _sk.global_basis.inverse() * (_delante() * float(p.empuje))
	dbg["empuje"] = float(p.empuje)
	if absf(float(p.empuje)) < 0.001:
		return
	for i in _raices:                                  # TODOS los huesos raíz por igual: los pies cuelgan de raíces IK aparte
		_sk.set_bone_pose_position(i, _sk.get_bone_pose_position(i) + d)


## Giro en ejes del animal: guiñada, cabeceo (sobre el eje lateral ya girado) y ladeo, en grados.
func _giro(guinada: float, cabeceo: float, ladeo: float = 0.0, guinada_base: float = 0.0) -> Quaternion:
	var arriba := (_ejes * Vector3.UP).normalized()
	var lateral := (_ejes * Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(guinada_base + guinada))).normalized()
	var frente := (_ejes * Vector3.BACK.rotated(Vector3.UP, deg_to_rad(guinada_base + guinada))).normalized()
	return Quaternion(frente, deg_to_rad(ladeo)) * Quaternion(lateral, deg_to_rad(cabeceo)) * Quaternion(arriba, deg_to_rad(guinada))


func _girar(i: int, q: Quaternion) -> void:
	var g := q * _sk.get_bone_global_pose(i).basis.get_rotation_quaternion()
	var padre := _sk.get_bone_parent(i)
	if padre >= 0:
		g = _sk.get_bone_global_pose(padre).basis.get_rotation_quaternion().inverse() * g
	_sk.set_bone_pose_rotation(i, g.normalized())


func _pintar_cabeza() -> void:
	var guinada := _mirada_ang.x if MIRADA else 0.0
	var cabeceo := _mirada_ang.y if MIRADA else 0.0
	var ladeo := 0.0
	var extra_cabeza := Vector2.ZERO                  # sacudida: x = guiñada, y = cabeceo
	var extra_cuello := 0.0
	if GESTOS:
		cabeceo += float(p.cabeza_baja) + sin(_fase_jadeo) * JADEO_CABECEO * float(p.jadeo)
		guinada += sin(_t * TAU * NIEGA_HZ) * NIEGA_GRADOS * float(p.niega)
		ladeo += float(p.ladeo)
		var s := sin(_t * TAU * SACUDIDA_HZ) * float(p.sacudida)
		extra_cabeza = Vector2(s * SACUDIDA_CABEZA, sin(_t * TAU * SACUDIDA_HZ * 1.31) * float(p.sacudida) * SACUDIDA_CABEZA * 0.5)
		extra_cuello = s * SACUDIDA_CUELLO
	cabeceo += _cuello_golpe * -1.0
	var llevado := 0.0
	var q_cabeza := Quaternion.IDENTITY
	for par in CADENA_CABEZA:
		var i: int = _h[par[0]]
		var parte := float(par[1])
		var gi := guinada * parte
		var ci := cabeceo * parte
		if par[0] == "Neck3":
			gi += extra_cuello
		if par[0] == "Head":
			gi += extra_cabeza.x
			ci += extra_cabeza.y
		var q := _giro(gi, ci, ladeo if par[0] == "Head" else 0.0, llevado)
		llevado += gi
		_girar(i, q)
		if par[0] == "Head":
			q_cabeza = q
	_pintar_orejas(q_cabeza, llevado)
	dbg["mirada_guinada"] = _mirada_ang.x if MIRADA else 0.0
	dbg["guinada"] = llevado
	dbg["cabeceo"] = cabeceo


## Las orejas cuelgan de Neck3, no de Head: tienen que acompañar el giro de la cabeza girando alrededor de ella.
func _pintar_orejas(q_cabeza: Quaternion, guinada: float) -> void:
	var pivote := _sk.get_bone_global_pose(_h["Head"]).origin
	var lado_n := 0
	for lado: String in ["L", "R"]:
		var raiz: int = _h["Ear1." + lado]
		var g := _sk.get_bone_global_pose(raiz)
		var nuevo := Transform3D(Basis(q_cabeza) * g.basis, pivote + q_cabeza * (g.origin - pivote))
		var local := _sk.get_bone_global_pose(_sk.get_bone_parent(raiz)).affine_inverse() * nuevo
		_sk.set_bone_pose_position(raiz, local.origin)
		_sk.set_bone_pose_rotation(raiz, local.basis.get_rotation_quaternion())
		if OREJAS:
			var atras := float(p.orejas)
			var tic := 0.0
			if lado_n == _oreja_lado and _oreja_t < 0.35:
				tic = sin(_oreja_t / 0.35 * TAU * 2.0) * OREJA_SACUDIDA * (1.0 - _oreja_t / 0.35)
			for i in 4:
				var a: float = OREJA_ATRAS[i] * atras + (tic + _oreja_ang) * (1.0 if i == 0 else 0.3)
				a = clampf(a, -OREJA_TOPE * 0.4, OREJA_TOPE)
				_girar(_h["Ear%d.%s" % [i + 1, lado]], _giro(0.0, -a, 0.0, guinada))      # negativo = hacia atrás
		lado_n += 1
	dbg["orejas"] = float(p.orejas)


func _pintar_boca() -> void:
	var b := float(p.boca)
	b = maxf(b, float(p.jadeo) * (0.18 + 0.22 * (0.5 + 0.5 * sin(_fase_jadeo))))
	var i: int = _h["Jaw"]
	var del_clip := _sk.get_bone_pose_rotation(i).normalized()
	var mia := _q_boca_reposo.slerp(_q_boca_abierta, clampf(b, 0.0, 1.0))
	var q := del_clip.slerp(mia, _peso_boca)
	_sk.set_bone_pose_rotation(i, q)
	dbg["boca_grados"] = rad_to_deg(_q_boca_reposo.angle_to(q))


func _pintar_cola() -> void:
	var total_yaw := 0.0
	for i in 8:
		var inercia := _cola_hace(i * COLA_RETRASO) / 8.0
		var vaiven := float(p.cola_vaiven) * COLA_VAIVEN_TRAMO * sin(_fase_vaiven - i * COLA_DESFASE)
		var guinada := clampf(vaiven + inercia.x, -COLA_TOPE_TRAMO, COLA_TOPE_TRAMO)
		var cabeceo := clampf(float(p.cola_alto) * COLA_ALZADA * float(COLA_REPARTO[i]) + inercia.y, -COLA_TOPE_TRAMO - 3.0, COLA_TOPE_TRAMO + 3.0)
		_girar(_h["Tail%d" % (i + 1)], _giro(guinada, cabeceo, 0.0, total_yaw))
		total_yaw += guinada
	dbg["cola_guinada"] = total_yaw
	dbg["cola_inercia"] = _cola.length()


# --- antes / después ---

func _input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or k.echo or not k.alt_pressed or k.ctrl_pressed:
		return
	if k.keycode == KEY_F7:
		ACTIVO = not ACTIVO
		_rotular("Pulido de animación: %s  (Alt+F7)" % ("SÍ" if ACTIVO else "NO"))
	elif k.keycode == KEY_F9:
		TAMANO_VISTO = Tamano.ANTES / Tamano.JEFE if is_equal_approx(TAMANO_VISTO, 1.0) else 1.0
		poner_tamano()
		_rotular("Tamaño del Canouro: ×%s  (Alt+F9; solo el cuerpo, las áreas no cambian)" % ("%.1f" % (Tamano.JEFE * TAMANO_VISTO)).replace(".", ","))
	else:
		return
	get_viewport().set_input_as_handled()


func _rotular(texto: String) -> void:
	if _rotulo == null:
		var capa := CanvasLayer.new()
		capa.layer = 40
		add_child(capa)
		_rotulo = Label.new()
		_rotulo.add_theme_font_size_override("font_size", 26)
		_rotulo.add_theme_constant_override("outline_size", 8)
		_rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		_rotulo.position = Vector2(40, 190)
		capa.add_child(_rotulo)
	_rotulo.text = texto
	_rotulo.visible = true
	_rotulo_t = 1.5


func _rotulo_avanzar(dt: float) -> void:
	if _rotulo_t > 0.0:
		_rotulo_t -= dt
		if _rotulo_t <= 0.0:
			_rotulo.visible = false

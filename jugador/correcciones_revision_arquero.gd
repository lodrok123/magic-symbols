extends RefCounted
## REVISIÓN DE ANIMACIONES · GOBLIN ARQUERO (6/12, noche). Lo que pidió Pablo en el lab (REVISION_ANIMACIONES.cmd), clip a clip:
##   · ArcheryShot «mueve el arco hacia el centro de la mano» y Mixamo_TensarArco «el arco está mal cosido»: la empuñadura caía en la muñeca. Se arregla en
##     Equipo3D (posición del arco en LeftHand), no en las curvas; aquí solo cuentan para que el lab las vuelva a pedir.
##   · Mixamo_Disparar «muñeca girada» (y la misma muñeca en Mixamo_TensarArco): la mano del arco (izquierda) iba doblada ~50° y torcida hasta 68° todo
##     el clip; en ArcheryShot, que está bien, no pasa de 18°/39°. El giro de la muñeca respecto a su reposo se escala para que su máximo sea MUNECA_MAX.
##   · Levantarse «parece acelerada»: el clip se estira ×LEVANTARSE_LENTO (Combate3D cronometra la fase con su duración, así que se alarga con él).
##   · ManoQuemada «no uses el grito como idle; parece un temblor de mano»: el «Idle» del arquero es un grito con los brazos arriba. Ahora se hace desde
##     Idle002 (su reposo en guardia), con la mano DERECHA (la libre: el arco va en la izquierda), a 3 sacudidas por segundo
##     (CorreccionesRevisionNpc.mano_quemada, giros en ejes del modelo).
## Pj3D.cargar lo llega a llamar por correcciones_revision_npc.gd. Hace clips nuevos en una biblioteca duplicada: los demás goblins no cambian.

const VERSION = 1
const CLIPS = ["ArcheryShot", "Levantarse", "ManoQuemada", "Mixamo_Disparar", "Mixamo_TensarArco"]
static var activo: bool = true

const MUNECA_MAX: float = 26.0          ## grados: máximo giro de la muñeca del arco respecto a su reposo en Disparar y TensarArco
const LEVANTARSE_LENTO: float = 1.5     ## Levantarse dura 1,18 s; así, 1,77 s
const NPC = preload("res://jugador/correcciones_revision_npc.gd")


static func version_de(_nombre: String) -> int:
	return VERSION


static func aplicar(ap: AnimationPlayer, sk: Skeleton3D) -> void:
	if not activo or ap == null or sk == null:
		return
	var prefijo: String = String(ap.get_node(ap.root_node).get_path_to(sk)) + ":"
	for c in ["Mixamo_Disparar", "Mixamo_TensarArco"]:
		if ap.has_animation(c):
			_poner(ap, c, limitar_muneca(ap.get_animation(c), sk, prefijo + "mixamorig_LeftHand", MUNECA_MAX))
	if ap.has_animation("Levantarse"):
		_poner(ap, "Levantarse", estirar(ap.get_animation("Levantarse"), LEVANTARSE_LENTO))
	if ap.has_animation("ManoQuemada") and ap.has_animation("Idle002"):
		_poner(ap, "ManoQuemada", mano_quemada(ap.get_animation("Idle002"), sk, prefijo))
	if ap.has_animation("Mixamo_TensarArco"):
		_anadir(ap, CLIP_DISPARO, tensar_sostenido(ap.get_animation("Mixamo_TensarArco")))


## 7/12 (Pablo: ArcheryShot DESCARTADA, «vamos a usar la validada»; Mixamo_TensarArco VALIDADA, «usa esta animación sosteniendo cuando apunta en 0,910»):
## el disparo del arquero es TensarArco (ya con la muñeca suavizada) hasta APUNTA_EN, mantiene esa pose SOSTENER s apuntando, suelta y aguanta TRAS_SOLTAR.
## Pj3D.CLIPS_DE le da el rol attack y Pj3D.MOMENTO_GOLPE suelta la flecha en MOMENTO_SOLTAR (fracción del clip).
const CLIP_DISPARO: String = "TensarSostenido"
const APUNTA_EN: float = 0.91
const SOSTENER: float = 0.5
const TRAS_SOLTAR: float = 0.15
const MOMENTO_SOLTAR: float = (APUNTA_EN + SOSTENER) / (APUNTA_EN + SOSTENER + TRAS_SOLTAR)

static func tensar_sostenido(base: Animation) -> Animation:
	var an := Animation.new()
	an.length = APUNTA_EN + SOSTENER + TRAS_SOLTAR
	an.loop_mode = Animation.LOOP_NONE
	var n_ida: int = int(ceil(APUNTA_EN * NPC.FPS))
	for t in base.get_track_count():
		var tipo: int = base.track_get_type(t)
		if tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_POSITION_3D:
			continue
		var d: int = an.add_track(tipo)
		an.track_set_path(d, base.track_get_path(t))
		for i in range(n_ida + 1):
			var tiempo: float = APUNTA_EN * float(i) / float(n_ida)
			if tipo == Animation.TYPE_ROTATION_3D:
				an.rotation_track_insert_key(d, tiempo, base.rotation_track_interpolate(t, tiempo))
			else:
				an.position_track_insert_key(d, tiempo, base.position_track_interpolate(t, tiempo))
		# Sostiene la pose de apuntar hasta el final (una clave al final con el mismo valor).
		if tipo == Animation.TYPE_ROTATION_3D:
			an.rotation_track_insert_key(d, an.length, base.rotation_track_interpolate(t, APUNTA_EN))
		else:
			an.position_track_insert_key(d, an.length, base.position_track_interpolate(t, APUNTA_EN))
	return an


static func _anadir(ap: AnimationPlayer, nombre: String, nueva: Animation) -> void:
	nueva.set_meta("revision_arquero", VERSION)
	var b: StringName = ap.get_animation_library_list()[0]
	for bb in ap.get_animation_library_list():
		if ap.get_animation_library(bb).has_animation("Mixamo_TensarArco"):
			b = bb
	var lib: AnimationLibrary = ap.get_animation_library(b)
	if not lib.has_meta("revision_arquero"):
		lib = lib.duplicate()
		lib.set_meta("revision_arquero", VERSION)
		ap.remove_animation_library(b)
		ap.add_animation_library(b, lib)
	if lib.has_animation(nombre):
		lib.remove_animation(nombre)
	lib.add_animation(nombre, nueva)


static func _poner(ap: AnimationPlayer, nombre: String, nueva: Animation) -> void:
	nueva.set_meta("revision_arquero", VERSION)
	for b in ap.get_animation_library_list():
		var lib: AnimationLibrary = ap.get_animation_library(b)
		if not lib.has_animation(nombre):
			continue
		if not lib.has_meta("revision_arquero"):
			lib = lib.duplicate()
			lib.set_meta("revision_arquero", VERSION)
			ap.remove_animation_library(b)
			ap.add_animation_library(b, lib)
		lib.remove_animation(nombre)
		lib.add_animation(nombre, nueva)
		return


## El giro de `ruta` respecto a su reposo, escalado por igual en todo el clip para que el mayor sea `max_grados` (conserva el gesto, solo lo suaviza).
static func limitar_muneca(base: Animation, sk: Skeleton3D, ruta: String, max_grados: float) -> Animation:
	var an: Animation = base.duplicate(true)
	var t: int = an.find_track(NodePath(ruta), Animation.TYPE_ROTATION_3D)
	var b: int = sk.find_bone(ruta.get_slice(":", 1))
	if t < 0 or b < 0:
		return an
	var reposo: Quaternion = sk.get_bone_rest(b).basis.get_rotation_quaternion()
	var mayor: float = 0.0
	for i in an.track_get_key_count(t):
		mayor = maxf(mayor, (reposo.inverse() * (an.track_get_key_value(t, i) as Quaternion)).get_angle())
	if mayor <= deg_to_rad(max_grados):
		return an
	var f: float = deg_to_rad(max_grados) / mayor
	for i in an.track_get_key_count(t):
		var d: Quaternion = reposo.inverse() * (an.track_get_key_value(t, i) as Quaternion)
		an.track_set_key_value(t, i, reposo * Quaternion.IDENTITY.slerp(d, f))
	return an


## Mano quemada por DIRECCIONES (en Idle002 el brazo va abierto hacia el lado y un giro fijo lo mandaba por detrás de la cabeza): en cada fotograma el brazo
## derecho se orienta hacia QUEMADA_BRAZO y el antebrazo hacia QUEMADA_ANTEBRAZO (ejes del modelo: +X su izquierda, +Y arriba, +Z delante), con la
## envolvente de subida y bajada; la mano sacude de lado a 3 por segundo; el pecho se encoge y la cabeza mira la mano.
const QUEMADA_BRAZO: Vector3 = Vector3(-0.30, -0.62, 0.72)       ## hacia delante y abajo, un poco hacia su derecha
const QUEMADA_ANTEBRAZO: Vector3 = Vector3(0.55, 0.18, 0.82)    ## hacia el centro del pecho y arriba: la mano queda delante del pecho
const QUEMADA_SACUDIDA: float = 30.0
const QUEMADA_HZ: float = 3.0

static func mano_quemada(idle: Animation, sk: Skeleton3D, prefijo: String) -> Animation:
	var dur: float = NPC.MANO_QUEMADA_DUR
	var an := Animation.new()
	an.length = dur
	an.loop_mode = Animation.LOOP_NONE
	var pistas: Dictionary = {}
	for t in idle.get_track_count():
		if idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			pistas[sk.find_bone(String(idle.track_get_path(t)).get_slice(":", 1))] = t
	var brazo: int = sk.find_bone("mixamorig_RightArm")
	var ante: int = sk.find_bone("mixamorig_RightForeArm")
	var mano: int = sk.find_bone("mixamorig_RightHand")
	var n: int = int(ceil(dur * NPC.FPS))
	var claves: Dictionary = {}   # hueso -> [quats]
	for i in range(n + 1):
		var u: float = float(i) / float(n)
		var tiempo: float = dur * u
		var ts: float = fposmod(tiempo, maxf(idle.length, 0.001))
		var e: float = smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.78, 1.0, u))
		var g_padre: Basis = NPC._global(idle, pistas, sk, sk.get_bone_parent(brazo), ts)
		var l_brazo := Basis(idle.rotation_track_interpolate(pistas[brazo], ts))
		var g_brazo: Basis = g_padre * l_brazo
		g_brazo = Basis(Quaternion.IDENTITY.slerp(Quaternion(g_brazo.y.normalized(), QUEMADA_BRAZO.normalized()), e)) * g_brazo
		var l_ante := Basis(idle.rotation_track_interpolate(pistas[ante], ts))
		var g_ante: Basis = g_brazo * l_ante
		g_ante = Basis(Quaternion.IDENTITY.slerp(Quaternion(g_ante.y.normalized(), QUEMADA_ANTEBRAZO.normalized()), e)) * g_ante
		var l_mano: Quaternion = idle.rotation_track_interpolate(pistas[mano], ts) * Quaternion(Vector3.RIGHT, deg_to_rad(QUEMADA_SACUDIDA * e * sin(TAU * QUEMADA_HZ * tiempo)))
		claves.get_or_add(brazo, []).append((g_padre.inverse() * g_brazo).get_rotation_quaternion())
		claves.get_or_add(ante, []).append((g_brazo.inverse() * g_ante).get_rotation_quaternion())
		claves.get_or_add(mano, []).append(l_mano)
		for par in [["mixamorig_Spine1", 8.0], ["mixamorig_Head", 12.0]]:
			var b: int = sk.find_bone(par[0])
			if b >= 0 and pistas.has(b):
				var q: Quaternion = idle.rotation_track_interpolate(pistas[b], ts)
				var marco: Basis = sk.get_bone_global_rest(b).basis.orthonormalized()
				claves.get_or_add(b, []).append(q * (marco.inverse() * Basis(Vector3.RIGHT, deg_to_rad(float(par[1]) * e)) * marco).get_rotation_quaternion())
	for t in idle.get_track_count():
		var tipo: int = idle.track_get_type(t)
		if tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_POSITION_3D:
			continue
		var b: int = sk.find_bone(String(idle.track_get_path(t)).get_slice(":", 1))
		if b < 0:
			continue
		var d: int = an.add_track(tipo)
		an.track_set_path(d, NodePath(prefijo + sk.get_bone_name(b)))
		for i in range(n + 1):
			var tiempo: float = dur * float(i) / float(n)
			var ts: float = fposmod(tiempo, maxf(idle.length, 0.001))
			if tipo == Animation.TYPE_POSITION_3D:
				an.position_track_insert_key(d, tiempo, idle.position_track_interpolate(t, ts))
			elif claves.has(b):
				an.rotation_track_insert_key(d, tiempo, claves[b][i])
			else:
				an.rotation_track_insert_key(d, tiempo, idle.rotation_track_interpolate(t, ts))
	return an


## El clip `factor` veces más largo (todas las claves se mueven en el tiempo; mismo gesto, más lento).
static func estirar(base: Animation, factor: float) -> Animation:
	var an := Animation.new()
	an.length = base.length * factor
	an.loop_mode = base.loop_mode
	for t in base.get_track_count():
		var d: int = an.add_track(base.track_get_type(t))
		an.track_set_path(d, base.track_get_path(t))
		an.track_set_interpolation_type(d, base.track_get_interpolation_type(t))
		for i in base.track_get_key_count(t):
			an.track_insert_key(d, base.track_get_key_time(t, i) * factor, base.track_get_key_value(t, i), base.track_get_key_transition(t, i))
	return an

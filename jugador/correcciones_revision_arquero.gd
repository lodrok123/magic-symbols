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

const VERSION = 4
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
		_anadir(ap, CLIP_DISPARO, tensar_sostenido(ap.get_animation("Mixamo_TensarArco"), sk))
	if (propuestas or QUEMANDOSE_CLIP != "") and ap.has_animation("Idle002"):
		var hechas: Dictionary = {}
		var idle: Animation = ap.get_animation("Idle002")
		if (propuestas or QUEMANDOSE_CLIP == PROPUESTA_SACUDIDA) and ap.has_animation("ElectrocutionReaction"):
			hechas[PROPUESTA_SACUDIDA] = quemandose(ap.get_animation("ElectrocutionReaction"), idle, sk, prefijo, 1.0, SACUDIDA_TIRONES, true)
		if (propuestas or QUEMANDOSE_CLIP == PROPUESTA_FUEGO) and _cargar_hit_fire():
			hechas[PROPUESTA_FUEGO] = quemandose(_fuego, idle, sk, prefijo, _fuego_altura, 1.0, false)
		if propuestas:
			for nombre in hechas:
				_anadir(ap, nombre, hechas[nombre])
		if hechas.has(QUEMANDOSE_CLIP) and ap.has_animation("ManoQuemada"):
			_poner(ap, "ManoQuemada", (hechas[QUEMANDOSE_CLIP] as Animation).duplicate(true))


## 7/12 (Pablo: ArcheryShot DESCARTADA, «vamos a usar la validada»; Mixamo_TensarArco VALIDADA, «usa esta animación sosteniendo cuando apunta en 0,910»):
## el disparo del arquero es TensarArco (ya con la muñeca suavizada) hasta APUNTA_EN, mantiene esa pose SOSTENER s apuntando, suelta y aguanta TRAS_SOLTAR.
## Pj3D.CLIPS_DE le da el rol attack y Pj3D.MOMENTO_GOLPE suelta la flecha en MOMENTO_SOLTAR (fracción del clip).
const CLIP_DISPARO: String = "TensarSostenido"
const APUNTA_EN: float = 0.91
const SOSTENER: float = 0.5
const TRAS_SOLTAR: float = 0.15
const MOMENTO_SOLTAR: float = (APUNTA_EN + SOSTENER) / (APUNTA_EN + SOSTENER + TRAS_SOLTAR)

# Primero acerca la mano a la empuñadura. Después abre el codo hacia
# atrás y arriba, sin desplazar los pies ni alargar el tiempo de apuntado.
static func _tensar(bone: String, pose: Quaternion, tiempo: float) -> Quaternion:
	var juntar := smoothstep(0.31, 0.56, tiempo) * (1.0 - smoothstep(0.56, 0.83, tiempo))
	var tirar := smoothstep(0.56, APUNTA_EN, tiempo)
	match bone:
		"mixamorig_RightArm":
			return pose * Quaternion.from_euler(Vector3(-0.16, 0.0, -0.06) * juntar + Vector3(-0.76, 0.0, -0.55) * tirar)
		"mixamorig_RightForeArm":
			return pose * Quaternion.from_euler(Vector3(0.15, 0.0, 0.0) * tirar)
		"mixamorig_LeftArm":
			return pose * Quaternion.from_euler(Vector3(0.06, 0.0, -0.06) * juntar + Vector3(0.08, 0.0, -0.04) * tirar)
	return pose


static func tensar_sostenido(base: Animation, sk: Skeleton3D) -> Animation:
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
		var hueso := String(base.track_get_path(t).get_subname(0))
		for i in range(n_ida + 1):
			var tiempo: float = APUNTA_EN * float(i) / float(n_ida)
			if tipo == Animation.TYPE_ROTATION_3D:
				an.rotation_track_insert_key(d, tiempo, _tensar(hueso, base.rotation_track_interpolate(t, tiempo), tiempo))
			else:
				an.position_track_insert_key(d, tiempo, base.position_track_interpolate(t, tiempo))
		# La mano de cuerda se recoge tras la suelta y el brazo del arco baja un poco.
		var suelta := APUNTA_EN + SOSTENER
		if tipo == Animation.TYPE_ROTATION_3D:
			var pose := _tensar(hueso, base.rotation_track_interpolate(t, APUNTA_EN), APUNTA_EN)
			var giro := Vector3.ZERO
			match hueso:
				"mixamorig_RightArm": giro = Vector3(-0.32, 0, 0.18)
				"mixamorig_RightForeArm": giro = Vector3(-0.25, 0, 0)
				"mixamorig_LeftArm": giro = Vector3(-0.13, 0, 0.09)
			an.rotation_track_insert_key(d, suelta, pose)
			if not giro.is_zero_approx():
				an.rotation_track_insert_key(d, suelta + TRAS_SOLTAR * 0.48, pose * Quaternion.from_euler(giro))
			an.rotation_track_insert_key(d, an.length, pose * Quaternion.from_euler(giro * 0.78))
		else:
			an.position_track_insert_key(d, an.length, base.position_track_interpolate(t, APUNTA_EN))
	_orientar_pecho(an, base, sk)
	return an


# El clip original encara +Z con la flecha pero gira el pecho hacia -X.
# Repartir el giro al crear el clip. Compensarlo en cuello y clavículas
# preserva la dirección del arco y evita volver a girar las manos con el torso.
static func _orientar_pecho(an: Animation, base: Animation, sk: Skeleton3D) -> void:
	var pistas := {}
	var originales := _pistas(base, Animation.TYPE_ROTATION_3D)
	for nombre in originales:
		var b := sk.find_bone(nombre)
		if b >= 0:
			pistas[b] = originales[nombre]
	var pecho := sk.find_bone("mixamorig_Spine2")
	var cabeza := sk.find_bone("mixamorig_Head")
	var giros := _pistas(an, Animation.TYPE_ROTATION_3D)
	var huesos := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm"]
	for nombre in huesos:
		var id := "mixamorig_" + String(nombre)
		if not giros.has(id):
			continue
		var pista: int = giros[id]
		var padre := sk.get_bone_parent(sk.find_bone(id))
		for k in an.track_get_key_count(pista):
			var t := minf(an.track_get_key_time(pista, k), APUNTA_EN)
			var frente := NPC._global(base, pistas, sk, pecho, t).z
			var giro := -atan2(frente.x, frente.z)
			var cadera := deg_to_rad(52.0)
			var angulo := (giro - cadera) / 3.0
			match nombre:
				"Hips": angulo = cadera
				"Neck":
					var cara := NPC._global(base, pistas, sk, cabeza, t).z
					angulo = -giro - atan2(cara.x, cara.z)
				"LeftShoulder", "RightShoulder": angulo = -giro
				"LeftArm", "RightArm":
					angulo = (-0.10 if nombre == "LeftArm" else 0.11) * smoothstep(0.55, APUNTA_EN, t)
			var eje := NPC._global(base, pistas, sk, padre, t).transposed() * Vector3.UP
			var pose: Quaternion = an.track_get_key_value(pista, k)
			an.track_set_key_value(pista, k, Quaternion(eje.normalized(), angulo) * pose)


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


## QUEMÁNDOSE (7/12, Pablo en el lab, sobre ManoQuemada: «no parece que se queme. Faltaría una animación de quemándose»). Dos propuestas para que elija
## en el lab de revisión (salen allí como Pendiente); el juego NO las usa hasta que QUEMANDOSE_CLIP diga cuál:
##   A · QuemandoseSacudida: un tramo de ElectrocutionReaction (Meshy, ya dentro del GLB del arquero) con los tirones eléctricos a SACUDIDA_TIRONES y la
##       mano derecha (la libre) dando manotazos al pecho y al hombro izquierdo, como quien apaga llamas.
##   B · QuemandoseFuego: el mismo tramo de hit_fire (Meshy «Hit_Fire_Reaction», del elemental del bosque). Mismo rig de 28 huesos y mismos nombres: los
##       giros locales se copian tal cual (ElectrocutionReaction en el arquero y hit_fire en el elemental traen casi los mismos valores) y el
##       desplazamiento de la cadera se escala por la altura de cadera de cada uno.
## Las dos: el cuerpo al QUEMANDOSE_AMPLITUD del original; el brazo del arco (izquierdo) solo al QUEMANDOSE_BRAZO_ARCO, para que el arco no barra el aire;
## todo el cuerpo se gira en Y para que pecho y cabeza miren a donde miran en Idle002 (`_rumbo_arriba`; Idle002 está en guardia, con la cadera girada
## −43°, y el clip de Meshy mira de frente: sin esto se volvería ~50°); entra desde Idle002 y vuelve
## a Idle002 con la envolvente QUEMANDOSE_SUBE / QUEMANDOSE_BAJA, así no hay salto al empezar ni al acabar.
## Para engancharla al juego: QUEMANDOSE_CLIP = PROPUESTA_SACUDIDA o PROPUESTA_FUEGO. Entonces sustituye a ManoQuemada (mismo rol `mano_quemada`):
## Combate3D._animar la pide igual (rama `Escudo3D.ROL_MANO_QUEMADA`) y alarga el aturdimiento a su duración (pj.duracion).
const QUEMANDOSE_CLIP: String = ""                  ## "" = ManoQuemada de antes; PROPUESTA_SACUDIDA (A) o PROPUESTA_FUEGO (B)
const PROPUESTA_SACUDIDA: String = "QuemandoseSacudida"
const PROPUESTA_FUEGO: String = "QuemandoseFuego"
static var propuestas: bool = false                 ## el lab de revisión las pide (las dos); en el juego no se construyen
const QUEMANDOSE_DESDE: float = 2.0                 ## s del clip de Meshy donde empieza el tramo (2,0–3,5: tres tirones en Electrocution, sin la caída del final)
const QUEMANDOSE_DUR: float = 1.5
const QUEMANDOSE_SUBE: float = 0.2                ## fracción del clip en llegar desde Idle002
const QUEMANDOSE_BAJA: float = 0.75                 ## fracción desde la que vuelve a Idle002
const QUEMANDOSE_AMPLITUD: float = 0.85             ## cuánto del gesto del clip de Meshy (respecto a Idle002) se toma
const QUEMANDOSE_BRAZO_ARCO: float = 0.3            ## lo mismo para el brazo izquierdo (el del arco)
const SACUDIDA_TIRONES: float = 0.55                ## A: cuánto de cada tirón eléctrico queda (0 = el gesto suavizado, 1 = el original)
const SACUDIDA_SUAVE_S: float = 0.08                ## A: media del suavizado (± s alrededor de cada instante)
const MANOTAZO_HZ: float = 2.5                      ## A: manotazos por segundo
## A, direcciones en ejes del pecho en reposo (+X su izquierda, +Y arriba, +Z delante): brazo derecho abajo y algo adelante (codo junto al costado); el
## antebrazo va de «mano fuera» (delante) a «mano en el pecho», y un manotazo de cada dos al hombro izquierdo. Con el brazo más alzado la mano quedaba
## delante de la cara (la cabeza chibi empieza justo encima del pecho).
const MANOTAZO_BRAZO: Vector3 = Vector3(0.05, -0.95, 0.30)
const MANOTAZO_FUERA: Vector3 = Vector3(0.15, 0.10, 0.98)
const MANOTAZO_PECHO: Vector3 = Vector3(0.90, 0.05, 0.40)
const MANOTAZO_HOMBRO: Vector3 = Vector3(0.85, 0.30, 0.30)
const ELEMENTAL_GLB: String = "res://arte/modelos/elemental_bosque.glb"
const BRAZO_ARCO: PackedStringArray = ["mixamorig_LeftShoulder", "mixamorig_LeftArm", "mixamorig_LeftForeArm", "mixamorig_LeftHand", "mixamorig_LeftHandMiddle4"]
static var _fuego: Animation = null                 ## hit_fire del elemental (se carga una vez)
static var _fuego_altura: float = 1.0               ## cadera del arquero / cadera del elemental (en reposo)


static func _cargar_hit_fire() -> bool:
	if _fuego != null:
		return true
	var escena: PackedScene = load(ELEMENTAL_GLB) as PackedScene
	if escena == null:
		return false
	var n: Node = escena.instantiate()
	var aps: Array = n.find_children("*", "AnimationPlayer", true, false)
	var sks: Array = n.find_children("*", "Skeleton3D", true, false)
	if not aps.is_empty() and not sks.is_empty() and (aps[0] as AnimationPlayer).has_animation("hit_fire"):
		_fuego = (aps[0] as AnimationPlayer).get_animation("hit_fire")
		var ske: Skeleton3D = sks[0]
		_fuego_altura = ske.get_bone_rest(ske.find_bone("mixamorig_Hips")).origin.y
	n.free()
	return _fuego != null


## Pistas de `an` del `tipo` dado, por nombre de hueso (las rutas cambian de un GLB a otro; los nombres de hueso no).
static func _pistas(an: Animation, tipo: int) -> Dictionary:
	var r: Dictionary = {}
	for t in an.get_track_count():
		if an.track_get_type(t) == tipo:
			r[String(an.track_get_path(t)).get_slice(":", 1)] = t
	return r


## Giro de la pista `t` en `tiempo`; con `tirones` < 1 se mezcla con su media en ±SACUDIDA_SUAVE_S (rebaja los tirones bruscos sin quitar el gesto).
static func _muestra(an: Animation, t: int, tiempo: float, tirones: float) -> Quaternion:
	var q: Quaternion = an.rotation_track_interpolate(t, tiempo)
	if tirones >= 1.0:
		return q
	var suma := Vector4.ZERO
	for k in range(-2, 3):
		var m: Quaternion = an.rotation_track_interpolate(t, clampf(tiempo + SACUDIDA_SUAVE_S * float(k) / 2.0, 0.0, an.length))
		if m.dot(q) < 0.0:
			m = -m
		suma += Vector4(m.x, m.y, m.z, m.w)
	suma = suma.normalized()
	return Quaternion(suma.x, suma.y, suma.z, suma.w).slerp(q, tirones)


## Hacia dónde mira (giro en Y, radianes) la parte de arriba en el instante `t`: media de pecho (Spine2) y cabeza. En Idle002 la cadera va girada −43°,
## el pecho −32° y la cabeza 0°; en el tramo de Meshy la cadera va a +13° y la cabeza a +32° de media. Alinear la cadera dejaba la cabeza mirando 35° de
## lado; alinear esta media deja la cabeza a ~10° y el pecho y la cadera a ~10–15° de su guardia.
static func _rumbo_arriba(an: Animation, pistas_nombre: Dictionary, sk: Skeleton3D, t: float) -> float:
	var pistas: Dictionary = {}
	for nombre in pistas_nombre:
		var b: int = sk.find_bone(nombre)
		if b >= 0:
			pistas[b] = pistas_nombre[nombre]
	var suma := 0.0
	for n in ["mixamorig_Spine2", "mixamorig_Head"]:
		var b: int = sk.find_bone(n)
		var f: Vector3 = (NPC._global(an, pistas, sk, b, t) * sk.get_bone_global_rest(b).basis.inverse()) * Vector3.BACK
		suma += atan2(f.x, f.z) * 0.5
	return suma


static func _global_de(locales: Dictionary, sk: Skeleton3D, b: int) -> Basis:
	var bs := Basis()
	while b >= 0:
		bs = (Basis(locales[b]) if locales.has(b) else sk.get_bone_rest(b).basis) * bs
		b = sk.get_bone_parent(b)
	return bs


## El tramo QUEMANDOSE_DESDE + QUEMANDOSE_DUR de `fuente` sobre Idle002 del arquero (ver arriba). `altura` = cadera del arquero / cadera de la fuente
## (para escalar el desplazamiento de la cadera), `tirones` como en `_muestra`, `manotazos` = la mano derecha apaga llamas en el pecho.
static func quemandose(fuente: Animation, idle: Animation, sk: Skeleton3D, prefijo: String, altura_fuente: float, tirones: float, manotazos: bool) -> Animation:
	var dur: float = QUEMANDOSE_DUR
	var desde: float = minf(QUEMANDOSE_DESDE, maxf(fuente.length - dur, 0.0))
	var an := Animation.new()
	an.length = dur
	an.loop_mode = Animation.LOOP_NONE
	var rot_f: Dictionary = _pistas(fuente, Animation.TYPE_ROTATION_3D)
	var pos_f: Dictionary = _pistas(fuente, Animation.TYPE_POSITION_3D)
	var rot_i: Dictionary = _pistas(idle, Animation.TYPE_ROTATION_3D)
	var pos_i: Dictionary = _pistas(idle, Animation.TYPE_POSITION_3D)
	var cadera: String = "mixamorig_Hips"
	var escala: float = 1.0
	if altura_fuente != 1.0:
		escala = sk.get_bone_rest(sk.find_bone(cadera)).origin.y / maxf(altura_fuente, 0.001)
	var rumbo := Quaternion.IDENTITY
	if rot_f.has(cadera) and rot_i.has(cadera):
		var y_idle: float = _rumbo_arriba(idle, rot_i, sk, 0.0)
		var y_fuente: float = 0.0
		for k in 7:
			y_fuente += _rumbo_arriba(fuente, rot_f, sk, desde + dur * float(k) / 6.0) / 7.0
		rumbo = Quaternion(Vector3.UP, y_idle - y_fuente)
	var brazo: int = sk.find_bone("mixamorig_RightArm")
	var ante: int = sk.find_bone("mixamorig_RightForeArm")
	var pecho: int = sk.find_bone("mixamorig_Spine2")
	var n: int = int(ceil(dur * NPC.FPS))
	var claves: Dictionary = {}       # hueso -> [quats]
	var cadera_pos: Array = []
	for i in range(n + 1):
		var u: float = float(i) / float(n)
		var tiempo: float = dur * u
		var ts: float = fposmod(tiempo, maxf(idle.length, 0.001))
		var tf: float = desde + tiempo
		var e: float = smoothstep(0.0, QUEMANDOSE_SUBE, u) * (1.0 - smoothstep(QUEMANDOSE_BAJA, 1.0, u))
		var locales: Dictionary = {}
		for nombre in rot_i:
			var b: int = sk.find_bone(nombre)
			if b < 0:
				continue
			var qi: Quaternion = idle.rotation_track_interpolate(rot_i[nombre], ts)
			if not rot_f.has(nombre):
				locales[b] = qi
				continue
			var qf: Quaternion = _muestra(fuente, rot_f[nombre], tf, tirones)
			if nombre == cadera:
				qf = rumbo * qf
			var peso: float = QUEMANDOSE_AMPLITUD * e * (QUEMANDOSE_BRAZO_ARCO if BRAZO_ARCO.has(nombre) else 1.0)
			locales[b] = qi.slerp(qf, peso)
		if manotazos and brazo >= 0 and ante >= 0 and pecho >= 0 and locales.has(brazo) and locales.has(ante):
			# Marco del pecho: lleva las direcciones de reposo (ejes del modelo) a donde mira ahora el pecho.
			var marco: Basis = _global_de(locales, sk, pecho).orthonormalized() * sk.get_bone_global_rest(pecho).basis.orthonormalized().inverse()
			var golpe: float = pow(0.5 - 0.5 * cos(TAU * MANOTAZO_HZ * tiempo), 0.7)     # 0 = mano fuera, 1 = en el pecho (llega deprisa, se queda poco)
			var g_padre: Basis = _global_de(locales, sk, sk.get_bone_parent(brazo)).orthonormalized()
			var g_brazo: Basis = g_padre * Basis(locales[brazo])
			g_brazo = Basis(Quaternion.IDENTITY.slerp(Quaternion(g_brazo.y.normalized(), (marco * MANOTAZO_BRAZO).normalized()), e)) * g_brazo
			var g_ante: Basis = g_brazo * Basis(locales[ante])
			var dentro: Vector3 = MANOTAZO_PECHO if int(floor(MANOTAZO_HZ * tiempo)) % 2 == 0 else MANOTAZO_HOMBRO   # cambia con la mano fuera: sin saltos
			var dir: Vector3 = MANOTAZO_FUERA.normalized().slerp(dentro.normalized(), golpe)
			g_ante = Basis(Quaternion.IDENTITY.slerp(Quaternion(g_ante.y.normalized(), (marco * dir).normalized()), e)) * g_ante
			locales[brazo] = (g_padre.inverse() * g_brazo).get_rotation_quaternion()
			locales[ante] = (g_brazo.orthonormalized().inverse() * g_ante).get_rotation_quaternion()
		for b in locales:
			claves.get_or_add(b, []).append(locales[b])
		if pos_i.has(cadera):
			var p: Vector3 = idle.position_track_interpolate(pos_i[cadera], ts)
			if pos_f.has(cadera):
				var d: Vector3 = fuente.position_track_interpolate(pos_f[cadera], tf) - fuente.position_track_interpolate(pos_f[cadera], desde)
				p += rumbo * (d * escala) * QUEMANDOSE_AMPLITUD * e
			cadera_pos.append(p)
	for b in claves:
		var d: int = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(d, NodePath(prefijo + sk.get_bone_name(b)))
		for i in range(n + 1):
			an.rotation_track_insert_key(d, dur * float(i) / float(n), claves[b][i])
	if not cadera_pos.is_empty():
		var d: int = an.add_track(Animation.TYPE_POSITION_3D)
		an.track_set_path(d, NodePath(prefijo + cadera))
		for i in range(n + 1):
			an.position_track_insert_key(d, dur * float(i) / float(n), cadera_pos[i])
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

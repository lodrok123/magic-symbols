extends RefCounted
## CORRECCIONES DE LA REVISIÓN DE ANIMACIONES (6/12, noche; docs/revision_animaciones_2026-12-06/CATALOGO.md) para NPC y enemigos que no son
## la jugadora ni el goblin guerrero (esos dos tienen sus módulos: correcciones_revision_jugadora.gd y correcciones_revision_goblin.gd).
## Pj3D.cargar lo llama con el id. Cada corrección hace su clip NUEVO en una biblioteca duplicada: no toca los recursos que comparten otros personajes.
##   · «hablar» (goblin_base, benvito, elfo_base y los NPC de Sumicio): el bucle saltaba al repetirse (acaba con los brazos caídos y empieza con las
##     manos juntas). Los últimos CIERRE_S segundos se funden con el principio.
##   · ManoQuemada del chamán: se construía con giros en ejes locales pensados para otro esqueleto (la mano iba a la cara y el brazo saltaba).
##     Ahora se hace con giros en el ESPACIO DEL MODELO: brazo izquierdo al frente, codo doblado, sacude la mano a 3 por segundo, mira la mano.
##   · Grandmaster, conjuros: la túnica (huesos Bone_*) iba pegada a brazos y tronco: al alzar los brazos las mangas subían como láminas y al
##     agacharse el faldón se doblaba contra el suelo. Ahora el primer hueso de cada cadena de ropa cuelga como en el idle (tunica_colgando).
## `activo = false` lo apaga entero (para comparar).

const VERSION = 1
static var activo: bool = true

const IDS_HABLAR: PackedStringArray = ["goblin_base", "benvito", "elfo_base", "tendera_sumicio", "dona_comba", "anciano_sumicio", "iria_sumicio", "mosscap_sumicio"]
const CIERRE_S: float = 0.8                 ## s del final del bucle que se funden con el principio
const FPS: float = 30.0

const MANO_QUEMADA_DUR: float = 1.2         ## igual que Pj3D.MANO_QUEMADA_DUR (lo espera Escudo3D)
const QUEMADA_HZ: float = 3.0               ## sacudidas por segundo (con 9, la de antes, era un temblor)
const QUEMADA_SUBE: float = 0.22            ## fracción del clip en llegar a la pose
const QUEMADA_BAJA: float = 0.78            ## fracción desde la que vuelve al reposo
## Hueso -> [eje del MODELO, grados de la postura, grados de la sacudida]. Modelo: +Y arriba, +Z delante, +X su izquierda.
const QUEMADA_HUESOS: Dictionary = {
	"LeftArm": [Vector3(1, 0, 0), -38.0, 4.0],       # el brazo se adelanta
	"LeftForeArm": [Vector3(1, 0, 0), -70.0, 8.0],   # el codo se dobla: la mano queda delante del pecho, lejos de la cara
	"LeftHand": [Vector3(0, 1, 0), 0.0, 28.0],       # sacude la mano de lado a lado
	"Spine1": [Vector3(1, 0, 0), 8.0, 0.0],          # se encoge un poco
	"Head": [Vector3(1, 0, 0), 14.0, 0.0],           # mira la mano
}

const CLIPS_GRANDMASTER: PackedStringArray = ["charged_spell_cast_001", "charged_spell_cast_002"]


static func version_de(_nombre: String) -> int:
	return VERSION


static func aplicar(id: String, ap: AnimationPlayer, sk: Skeleton3D) -> void:
	if not activo or ap == null or sk == null:
		return
	if IDS_HABLAR.has(id) and ap.has_animation("hablar"):
		_sustituir(ap, "hablar", cerrar_bucle(ap.get_animation("hablar"), CIERRE_S))
	if id == "goblin_chaman" and ap.has_animation("ManoQuemada"):
		var idle: String = ""
		for c in ap.get_animation_list():
			if idle == "" and String(c).to_lower().begins_with("idle"):
				idle = c
		if idle != "":
			_sustituir(ap, "ManoQuemada", mano_quemada(ap.get_animation(idle), sk, _prefijo(ap, sk)))
	if id == "goblin_archer_chibi":
		preload("res://jugador/correcciones_revision_arquero.gd").aplicar(ap, sk)
	if id == "grandmaster" and ap.has_animation("idle"):
		for c in CLIPS_GRANDMASTER:
			if ap.has_animation(c):
				_sustituir(ap, c, brazos_bajo_techo(tunica_colgando(ap.get_animation(c), ap.get_animation("idle"), sk), sk))


## Cambia el clip `nombre` por `nueva` en una copia de su biblioteca (la original puede estar compartida con otros personajes).
static func _sustituir(ap: AnimationPlayer, nombre: String, nueva: Animation) -> void:
	for b in ap.get_animation_library_list():
		var lib: AnimationLibrary = ap.get_animation_library(b)
		if not lib.has_animation(nombre):
			continue
		if not lib.has_meta("revision_npc"):
			lib = lib.duplicate()
			lib.set_meta("revision_npc", VERSION)
			ap.remove_animation_library(b)
			ap.add_animation_library(b, lib)
		nueva.set_meta("revision_npc", VERSION)
		lib.remove_animation(nombre)
		lib.add_animation(nombre, nueva)
		return


static func _prefijo(ap: AnimationPlayer, sk: Skeleton3D) -> String:
	return String(ap.get_node(ap.root_node).get_path_to(sk)) + ":"


## El clip con su final fundido con el principio: de `largo − s` a `largo` cada pista va de su valor a su valor en 0 (curva suave). Remuestrea a FPS.
static func cerrar_bucle(base: Animation, s: float) -> Animation:
	var an: Animation = base.duplicate(true)
	var largo: float = an.length
	s = minf(s, largo * 0.4)
	var n: int = maxi(int(ceil(largo * FPS)), 2)
	for t in an.get_track_count():
		var tipo: int = an.track_get_type(t)
		if tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_POSITION_3D:
			continue
		var vals: Array = []
		for i in range(n + 1):
			var tiempo: float = largo * float(i) / float(n)
			var u: float = clampf((tiempo - (largo - s)) / s, 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
			if tipo == Animation.TYPE_ROTATION_3D:
				vals.append(base.rotation_track_interpolate(t, tiempo).slerp(base.rotation_track_interpolate(t, 0.0), u))
			else:
				vals.append(base.position_track_interpolate(t, tiempo).lerp(base.position_track_interpolate(t, 0.0), u))
		while an.track_get_key_count(t) > 0:
			an.track_remove_key(t, an.track_get_key_count(t) - 1)
		for i in range(n + 1):
			var tiempo2: float = largo * float(i) / float(n)
			if tipo == Animation.TYPE_ROTATION_3D:
				an.rotation_track_insert_key(t, tiempo2, vals[i])
			else:
				an.position_track_insert_key(t, tiempo2, vals[i])
	return an


## Mano quemada desde el idle: los giros de QUEMADA_HUESOS en ejes del modelo, pasados al marco de cada hueso con su base global de REPOSO.
## `lado` = "Left" o "Right": qué mano se ha quemado (QUEMADA_HUESOS está escrito para la izquierda; con "Right" se usan los mismos giros en la derecha).
static func mano_quemada(idle: Animation, sk: Skeleton3D, prefijo: String, lado: String = "Left") -> Animation:
	var an := Animation.new()
	an.length = MANO_QUEMADA_DUR
	an.loop_mode = Animation.LOOP_NONE
	var n: int = int(ceil(MANO_QUEMADA_DUR * FPS))
	for t in idle.get_track_count():
		var tipo: int = idle.track_get_type(t)
		if tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_POSITION_3D:
			continue
		var hueso: String = String(idle.track_get_path(t)).get_slice(":", 1)
		var b: int = sk.find_bone(hueso)
		if b < 0:
			continue
		var corto: String = hueso.trim_prefix("mixamorig_").trim_prefix("mixamorig:")
		if lado == "Right":
			corto = "" if corto.begins_with("Left") else corto.replace("Right", "Left")
		var d: int = an.add_track(tipo)
		an.track_set_path(d, NodePath(prefijo + hueso))
		var marco: Basis = sk.get_bone_global_rest(b).basis.orthonormalized()
		for i in range(n + 1):
			var u: float = float(i) / float(n)
			var tiempo: float = MANO_QUEMADA_DUR * u
			var ts: float = fposmod(tiempo, maxf(idle.length, 0.001))
			if tipo == Animation.TYPE_POSITION_3D:
				an.position_track_insert_key(d, tiempo, idle.position_track_interpolate(t, ts))
				continue
			var q: Quaternion = idle.rotation_track_interpolate(t, ts)
			if QUEMADA_HUESOS.has(corto):
				var c: Array = QUEMADA_HUESOS[corto]
				var e: float = smoothstep(0.0, QUEMADA_SUBE, u) * (1.0 - smoothstep(QUEMADA_BAJA, 1.0, u))
				var sacudida: float = float(c[2]) * e * sin(TAU * QUEMADA_HZ * tiempo)
				var giro_modelo := Quaternion((c[0] as Vector3).normalized(), deg_to_rad(float(c[1]) * e + sacudida))
				# Giro del modelo expresado en el marco local del hueso (aproximado con su reposo: vale para giros moderados).
				var local: Quaternion = (marco.inverse() * Basis(giro_modelo) * marco).get_rotation_quaternion()
				q = q * local
			an.rotation_track_insert_key(d, tiempo, q)
	return an


## La túnica cuelga: cada hueso de ropa que nace de un hueso del cuerpo (el primero de cada cadena de Bone_*) recupera, con peso TUNICA_CUELGA,
## la orientación GLOBAL que tiene en el idle en vez de seguir al brazo o al tronco; los siguientes de la cadena llevan sus giros del idle.
## Así, al alzar los brazos las mangas no suben con ellos como láminas y al agacharse el faldón no se dobla contra el suelo.
const TUNICA_CUELGA: float = 0.85

static func tunica_colgando(base: Animation, idle: Animation, sk: Skeleton3D) -> Animation:
	var an: Animation = tunica_como_idle(base, idle)
	var pista_de: Dictionary = {}   # hueso -> pista de rotación en `an`
	var pista_idle: Dictionary = {}
	for t in an.get_track_count():
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			pista_de[sk.find_bone(String(an.track_get_path(t)).get_slice(":", 1))] = t
	for t in idle.get_track_count():
		if idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			pista_idle[sk.find_bone(String(idle.track_get_path(t)).get_slice(":", 1))] = t
	var raices: Array = []
	for b in sk.get_bone_count():
		var p: int = sk.get_bone_parent(b)
		if _es_ropa(sk, b) and p >= 0 and not _es_ropa(sk, p) and pista_de.has(b):
			raices.append(b)
	var n: int = maxi(int(ceil(an.length * FPS)), 2)
	for b in raices:
		var t: int = pista_de[b]
		var p: int = sk.get_bone_parent(b)
		var claves: Array = []
		for i in range(n + 1):
			var tiempo: float = an.length * float(i) / float(n)
			var ti: float = fposmod(tiempo, maxf(idle.length, 0.001))
			var padre_clip: Basis = _global(an, pista_de, sk, p, tiempo)
			var padre_idle: Basis = _global(idle, pista_idle, sk, p, ti)
			var local_idle: Quaternion = an.rotation_track_interpolate(t, tiempo)
			var colgando: Quaternion = (padre_clip.inverse() * padre_idle * Basis(local_idle)).get_rotation_quaternion()
			claves.append([tiempo, local_idle.slerp(colgando, TUNICA_CUELGA)])
		while an.track_get_key_count(t) > 0:
			an.track_remove_key(t, an.track_get_key_count(t) - 1)
		for c in claves:
			an.rotation_track_insert_key(t, c[0], c[1])
	return an


## Las mangas anchas del grandmaster están pesadas al brazo (no a huesos de ropa): con el brazo por encima de la cabeza suben como dos láminas.
## Aquí el brazo (LeftArm/RightArm) no se eleva más de BRAZO_TECHO grados sobre la horizontal: lo que sobra se recorta en un 85 % (suave, sin tope seco).
const BRAZO_TECHO: float = 40.0
const ANTEBRAZO_TECHO: float = 15.0
const BRAZO_RECORTE: float = 0.85

static func brazos_bajo_techo(an: Animation, sk: Skeleton3D) -> Animation:
	var pistas: Dictionary = {}
	for t in an.get_track_count():
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			pistas[sk.find_bone(String(an.track_get_path(t)).get_slice(":", 1))] = t
	var n: int = maxi(int(ceil(an.length * FPS)), 2)
	for par in [["mixamorig_LeftArm", BRAZO_TECHO], ["mixamorig_RightArm", BRAZO_TECHO], ["mixamorig_LeftForeArm", ANTEBRAZO_TECHO], ["mixamorig_RightForeArm", ANTEBRAZO_TECHO]]:
		var techo: float = par[1]
		var b: int = sk.find_bone(par[0])
		if b < 0 or not pistas.has(b):
			continue
		var t: int = pistas[b]
		var p: int = sk.get_bone_parent(b)
		var claves: Array = []
		for i in range(n + 1):
			var tiempo: float = an.length * float(i) / float(n)
			var local := Basis(an.rotation_track_interpolate(t, tiempo))
			var padre: Basis = _global(an, pistas, sk, p, tiempo)
			var dir: Vector3 = (padre * local).y.normalized()
			var elev: float = rad_to_deg(asin(clampf(dir.y, -1.0, 1.0)))
			if elev > techo:
				var eje: Vector3 = dir.cross(Vector3.UP)
				if eje.length() > 0.0001:
					var baja := Basis(eje.normalized(), -deg_to_rad((elev - techo) * BRAZO_RECORTE))
					local = padre.inverse() * baja * padre * local
			claves.append([tiempo, local.get_rotation_quaternion()])
		while an.track_get_key_count(t) > 0:
			an.track_remove_key(t, an.track_get_key_count(t) - 1)
		for c in claves:
			an.rotation_track_insert_key(t, c[0], c[1])
	return an


static func _es_ropa(sk: Skeleton3D, b: int) -> bool:
	return not sk.get_bone_name(b).begins_with("mixamorig")


## Base global (en el esqueleto) del hueso `b` en el instante `t` del clip: giros de sus pistas o, si no tiene, su reposo.
static func _global(an: Animation, pistas: Dictionary, sk: Skeleton3D, b: int, t: float) -> Basis:
	var bs := Basis()
	while b >= 0:
		var local: Basis = Basis(an.rotation_track_interpolate(pistas[b], t)) if pistas.has(b) else sk.get_bone_rest(b).basis
		bs = local * bs
		b = sk.get_bone_parent(b)
	return bs


## Los huesos de la túnica (los que no son mixamorig) del clip siguen al idle en bucle; el resto del clip no cambia.
static func tunica_como_idle(base: Animation, idle: Animation) -> Animation:
	var an: Animation = base.duplicate(true)
	var pistas_idle: Dictionary = {}
	for t in idle.get_track_count():
		pistas_idle[String(idle.track_get_path(t))] = t
	var n: int = maxi(int(ceil(an.length * FPS)), 2)
	for t in an.get_track_count():
		var ruta: String = String(an.track_get_path(t))
		if ruta.get_slice(":", 1).begins_with("mixamorig") or an.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		while an.track_get_key_count(t) > 0:
			an.track_remove_key(t, an.track_get_key_count(t) - 1)
		var ti: int = int(pistas_idle.get(ruta, -1))
		for i in range(n + 1):
			var tiempo: float = an.length * float(i) / float(n)
			var q: Quaternion = idle.rotation_track_interpolate(ti, fposmod(tiempo, maxf(idle.length, 0.001))) if ti >= 0 else base.rotation_track_interpolate(t, 0.0)
			an.rotation_track_insert_key(t, tiempo, q)
	return an

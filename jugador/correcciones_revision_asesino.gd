extends RefCounted

## REVISIÓN DE ANIMACIONES, GOBLIN ASESINO (7/12, Pablo en el lab de revisión). Lo llama correcciones_revision_npc.gd al cargar el modelo.
##   · walk: «Separar un poco los pies y separar las piernas». El andar agazapado (Crouch_Walk_with_Torch) pisa con los dos pies casi en la misma línea (1–3 cm
##     de separación de lado) y la pierna derecha se cruza por delante de la izquierda. Cada muslo se abre hacia fuera ABRE grados (giro en la cadera sobre el
##     eje delante-atrás del cuerpo); la rodilla sigue al muslo y el pie conserva su orientación de antes (plano en el suelo). Quedan a 6–8 cm.
##   · kim_morir (26/12, modelo rehecho: los dedos acababan 5 cm bajo el suelo, -0,057): en cada instante en que un hueso de la mano baja de SUELO_MANO, el
##     antebrazo gira en el codo lo justo para subirla. No mueve el cuerpo y no hace nada donde las manos ya están por encima.
##     Además, al caer, la hoja izquierda atravesaba el gorro (de 0,70 al final): la muñeca izquierda gira MUNECA_GORRO.
## La puñalada (PunaladaDoble) y las dagas al ahogarse (Pj3D.EQUIPO_OCULTO_EN) se arreglan donde se construyen.

const VERSION = 1
const CLIPS: PackedStringArray = ["walk"]
const ABRE: float = 9.0                 ## ° que se abre cada muslo
const SUELO_MANO: float = 0.012         ## altura mínima de los huesos de la mano (u del esqueleto): van por dentro de la carne del dedo

const MUNECA_GORRO: Vector3 = Vector3(30.0, 10.0, 10.0)     ## ° (locales) de la muñeca izquierda al morir
const MUNECA_DESDE: float = 0.45        ## fracciones de kim_morir: el giro entra poco a poco entre estas dos y se queda
const MUNECA_LLENO: float = 0.65

static var activo: bool = true


static func aplicar(ap: AnimationPlayer, sk: Skeleton3D) -> void:
	if not activo or ap == null or sk == null:
		return
	var npc = preload("res://jugador/correcciones_revision_npc.gd")
	if ap.has_animation("kim_morir"):
		npc._sustituir(ap, "kim_morir", manos_sobre_suelo(girar_muneca(ap.get_animation("kim_morir"), sk), sk))
	if not ap.has_animation("walk"):
		return
	var an: Animation = npc.abrir_hacia_fuera(ap.get_animation("walk"), sk, "UpLeg", "Leg", "Foot", ABRE, ABRE)
	an.set_meta("revision_asesino", VERSION)
	npc._sustituir(ap, "walk", an)


## Copia de `base` con la muñeca izquierda girada MUNECA_GORRO al final del clip (la hoja deja de cruzar el gorro).
static func girar_muneca(base: Animation, sk: Skeleton3D) -> Animation:
	var npc = preload("res://jugador/correcciones_revision_npc.gd")
	var an: Animation = base.duplicate(true)
	var mano: int = sk.find_bone("mixamorig_LeftHand")
	var n: int = maxi(int(ceil(an.length * npc.FPS)), 2)
	for t in an.get_track_count():
		if an.track_get_type(t) != Animation.TYPE_ROTATION_3D or sk.find_bone(String(an.track_get_path(t)).get_slice(":", 1)) != mano:
			continue
		var claves: Array = []
		for i in range(n + 1):
			var u: float = float(i) / float(n)
			var giro: Vector3 = MUNECA_GORRO * smoothstep(MUNECA_DESDE, MUNECA_LLENO, u) * (PI / 180.0)
			claves.append([an.length * u, an.rotation_track_interpolate(t, an.length * u) * Quaternion.from_euler(giro)])
		npc._reescribir_pista(an, t, claves)
	return an


## Copia de `base` en la que ningún hueso de las manos baja de SUELO_MANO: donde bajaría, el antebrazo gira en el codo (en el plano vertical) hasta dejarlo ahí.
static func manos_sobre_suelo(base: Animation, sk: Skeleton3D) -> Animation:
	var npc = preload("res://jugador/correcciones_revision_npc.gd")
	var an: Animation = base.duplicate(true)
	var pistas: Dictionary = {}
	var t_cadera: int = -1
	for t in an.get_track_count():
		var b: int = sk.find_bone(String(an.track_get_path(t)).get_slice(":", 1))
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			pistas[b] = t
		elif an.track_get_type(t) == Animation.TYPE_POSITION_3D:
			t_cadera = t
	var n: int = maxi(int(ceil(an.length * npc.FPS)), 2)
	for lado in ["Left", "Right"]:
		var codo: int = sk.find_bone("mixamorig_%sForeArm" % lado)
		if codo < 0 or not pistas.has(codo):
			continue
		var mano: Array = []
		for b in sk.get_bone_count():
			if sk.get_bone_name(b).begins_with("mixamorig_%sHand" % lado):
				mano.append(b)
		var claves: Array = []
		for i in range(n + 1):
			var tiempo: float = an.length * float(i) / float(n)
			var padre: Basis = npc._global(an, pistas, sk, sk.get_bone_parent(codo), tiempo)
			var local := Basis(an.rotation_track_interpolate(pistas[codo], tiempo))
			for _vuelta in 3:      # al girar cambia cuál es el hueso más bajo
				var origen: Vector3 = _punto(an, pistas, t_cadera, sk, codo, tiempo)
				var bajo := Vector3(0.0, INF, 0.0)
				for b in mano:
					# el hueso respecto al codo, con el antebrazo ya girado
					var rel: Vector3 = _punto(an, pistas, t_cadera, sk, b, tiempo) - origen
					var q: Vector3 = origen + (padre * local) * (npc._global(an, pistas, sk, codo, tiempo).inverse() * rel)
					if q.y < bajo.y:
						bajo = q
				if bajo.y >= SUELO_MANO:
					break
				var v: Vector3 = bajo - origen
				var eje: Vector3 = v.cross(Vector3.UP)
				if eje.length() < 0.0001:
					break
				var sube: float = asin(clampf((SUELO_MANO - origen.y) / v.length(), -1.0, 1.0)) - asin(clampf(v.y / v.length(), -1.0, 1.0))
				local = padre.inverse() * Basis(eje.normalized(), sube) * padre * local
			claves.append([tiempo, local.get_rotation_quaternion()])
		npc._reescribir_pista(an, pistas[codo], claves)
	return an


## Posición (en el esqueleto) del hueso `b` en el instante `t` del clip.
static func _punto(an: Animation, pistas: Dictionary, t_cadera: int, sk: Skeleton3D, b: int, t: float) -> Vector3:
	var p: int = sk.get_bone_parent(b)
	if p < 0 or (t_cadera >= 0 and sk.get_bone_name(b) == "mixamorig_Hips"):
		return an.position_track_interpolate(t_cadera, t) if t_cadera >= 0 else sk.get_bone_rest(b).origin
	var npc = preload("res://jugador/correcciones_revision_npc.gd")
	return _punto(an, pistas, t_cadera, sk, p, t) + npc._global(an, pistas, sk, p, t) * sk.get_bone_rest(b).origin

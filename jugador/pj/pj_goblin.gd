# Pj3D · goblins: clips hechos al cargar (empujado y levantarse, mano quemada, ataque doble) y huesos en el mundo para el escudo.
extends "res://jugador/pj/pj_retoques.gd"

## Las manos que se cierran sobre lo que llevan (CON_PUNO). Va detrás de ProporcionChibi y antes del agarre del escudo, que le dice cuándo cerrar la izquierda.
func _poner_punos() -> void:
	var sk: Skeleton3D = _esqueleto()
	if sk == null:
		return
	var m: SkeletonModifier3D = PunoGoblin.new()
	m.name = "PunoGoblin"
	sk.add_child(m)
	m.preparar(sk, Equipo3D.espada_de(self))

## ===================================================================================================================================
##  SER EMPUJADO Y LEVANTARSE (22/10): dos clips de otros GLB (Mixamo, los mismos 28 huesos con los mismos nombres que los goblins).
##    · goblin_behit_flyup.glb · «BeHit_FlyUp», 1,5 s: sale despedido hacia atrás y acaba tumbado. Rol `empujado`.
##    · goblin_stand_up.glb · «Stand_Up1», 8,27 s: se levanta del suelo. Se recorta al tramo útil y se acelera. Rol `levantarse`.
##  No se duplica ningún archivo: al cargar un goblin se LEEN esos GLB (una vez por sesión, en `_fuentes`) y se vuelcan a la librería del AnimationPlayer
##  del goblin como dos animaciones nuevas, «Empujado» y «Levantarse», ya remuestreadas a 30 fps. Qué se trae:
##    · TODAS las pistas de ROTACIÓN (los clips solo traen rotación en los huesos + traslación en la cadera: ninguna otra traslación que descartar).
##    · La traslación de la CADERA, reescrita: x/z fijas (en la posición de reposo de su Idle: el empuje horizontal lo pone el juego) y la y
##      reescalada (ver `_construir_clip`).
## ===================================================================================================================================
const FUENTE_EMPUJADO: String = "res://arte/modelos/goblin_behit_flyup.glb"

const FUENTE_LEVANTARSE: String = "res://arte/modelos/goblin_stand_up.glb"

const CLIP_FUENTE_EMPUJADO: String = "BeHit_FlyUp"

const CLIP_FUENTE_LEVANTARSE: String = "Stand_Up1"

const ANIM_EMPUJADO: String = "Empujado"

const ANIM_LEVANTARSE: String = "Levantarse"

## Modelos (GLB) de goblin que admiten los dos clips (comparten esqueleto Mixamo de 28 huesos).
## goblin_asesino (22/10): su esqueleto Mixamo tiene 65 huesos y otra pose de reposo; los dos clips se le traducen con ClipsFamilia (`_fuente_empuje`).
const MODELOS_EMPUJABLES: Array = ["goblin_warrior_chibi", "goblin_tapadero", "goblin_archer_chibi", "goblin_asesino", "goblin_chaman_rig"]

## Cuánto de alto vuela la cadera respecto al clip original (1 = como en el clip: sube ~0,75 alturas del modelo, o sea lo mismo en proporción
## al goblin del juego, que es el modelo escalado). Se aplica a la subida medida desde la cadera de pie.
const EMPUJADO_ESCALA_VUELO: float = 1.0

## Tramo útil de Stand_Up1 (s del clip original): de 0 a ~1,7 s está tumbado sin moverse y de ~6,4 s a 8,27 s ya está de pie quieto.
## Se reproduce a LEVANTARSE_VEL × (4,7 s / 4 = ~1,2 s).
const LEVANTARSE_DESDE: float = 1.7

const LEVANTARSE_HASTA: float = 6.4

const LEVANTARSE_VEL: float = 4.0

const EMPUJADO_FPS: float = 30.0

## Alto (u, tal como viene) de los modelos de goblin de Meshy de los que salen los clips de empujado y levantarse.
const ALTO_MODELO_GOBLIN_FUENTE: float = 1.7

## Suelo mínimo (altura del hueso más bajo, en unidades del modelo) del cuerpo tumbado: el de su pose de muerte, pero nunca por debajo de esto. El del arquero (Dead) queda ~0,08 más abajo
## que el del guerrero (Die) y al tumbarse el torso se hundía en el suelo (medido en capturas).
const EMPUJADO_SUELO_MIN: float = -0.10

static var _fuentes: Dictionary = {}              ## ruta+clip -> Animation leída del GLB origen (una vez por sesión)

var _cadera_de_pie: Transform3D = Transform3D.IDENTITY   ## pose de la cadera en espacio de esqueleto con el Idle (referencia del escudo)

var _poses_de_pie: Array = []                     ## pose de TODOS los huesos con el Idle (espacio de esqueleto)

var _hueso_cadera: int = -1

var _sk_empuje: Skeleton3D = null

static func admite_empujado(p_id: String) -> bool:
	return MODELOS_EMPUJABLES.has(glb_de(p_id))

## ¿Trae este personaje los clips de empujado y levantarse (y su árbol los admite)?
func tiene_empujado() -> bool:
	return duracion("empujado") > 0.0 and duracion("levantarse") > 0.0

static func _animacion_fuente(ruta: String, nombre: String) -> Animation:
	var k: String = ruta + "|" + nombre
	if _fuentes.has(k):
		return _fuentes[k] as Animation
	var an: Animation = null
	if ResourceLoader.exists(ruta):
		var sc: PackedScene = load(ruta) as PackedScene
		if sc != null:
			var n: Node = sc.instantiate()
			var aps: Array[Node] = n.find_children("*", "AnimationPlayer", true, false)
			if not aps.is_empty() and (aps[0] as AnimationPlayer).has_animation(nombre):
				an = (aps[0] as AnimationPlayer).get_animation(nombre).duplicate() as Animation
			n.free()
	_fuentes[k] = an
	return an

## El clip de empujado/levantarse para ESTE personaje: tal cual si comparte rig con los GLB de origen (los goblins de 28 huesos) o traducido a su esqueleto
## con ClipsFamilia si es de otra familia de reposo (goblin_asesino). Null si no se puede.
func _fuente_empuje(ruta: String, nombre: String) -> Animation:
	if ClipsFamilia.tiene_fuente(glb_de(id)):
		var sk: Skeleton3D = _esqueleto()
		# El vuelo se escala con la relación de ALTURAS DE MODELO (no la de cadera: las piernas del asesino son más largas en proporción), para que suba lo mismo en proporción.
		ClipsFamilia.variante = _variante_clips()
		return ClipsFamilia.traducir_clip(glb_de(id), ruta, nombre, _modelo, sk, alto_modelo() / ALTO_MODELO_GOBLIN_FUENTE) if sk != null else null
	return _animacion_fuente(ruta, nombre)

## Rotaciones por hueso de `an` en `t` (nombre de hueso -> Quaternion).
static func _rots_en(an: Animation, t: float) -> Dictionary:
	var r: Dictionary = {}
	for i in range(an.get_track_count()):
		if an.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			r[String(an.track_get_path(i)).get_slice(":", 1)] = an.rotation_track_interpolate(i, t)
	return r

static func _pista_cadera(an: Animation) -> int:
	for i in range(an.get_track_count()):
		if an.track_get_type(i) == Animation.TYPE_POSITION_3D and String(an.track_get_path(i)).to_lower().ends_with("hips"):
			return i
	return -1

## Cinemática directa: pose de cada hueso en espacio de esqueleto con las rotaciones `rots` (los huesos sin pista se quedan en reposo) y la cadera en `pos_cadera`.
func _fk(rots: Dictionary, pos_cadera: Vector3) -> Array:
	var n: int = _sk_empuje.get_bone_count()
	var g: Array = []
	g.resize(n)
	for i in range(n):
		var r: Transform3D = _sk_empuje.get_bone_rest(i)
		var nom: String = _sk_empuje.get_bone_name(i)
		var b: Basis = Basis(rots[nom] as Quaternion) if rots.has(nom) else r.basis
		var o: Vector3 = pos_cadera if i == _hueso_cadera else r.origin
		var loc := Transform3D(b, o)
		var p: int = _sk_empuje.get_bone_parent(i)
		g[i] = loc if p < 0 else (g[p] as Transform3D) * loc
	return g

## Lo más bajo que queda ningún hueso respecto a la cadera (<= 0 cuando está de pie; ~ −0,05 tumbado).
func _bajo_cadera(rots: Dictionary) -> float:
	var g: Array = _fk(rots, Vector3.ZERO)
	var mn: float = 0.0
	var h: float = (g[_hueso_cadera] as Transform3D).origin.y
	for t in g:
		mn = minf(mn, (t as Transform3D).origin.y - h)
	return mn

func _preparar_empujado() -> void:
	if _ap == null or not admite_empujado(id):
		return
	if _ap.has_animation(ANIM_EMPUJADO) and _ap.has_animation(ANIM_LEVANTARSE):
		_enganchar_sk_empuje()
		return
	var idle_n: String = _buscar_clip("idle")
	var muerte_n: String = _buscar_clip("death")
	var fly: Animation = _fuente_empuje(FUENTE_EMPUJADO, CLIP_FUENTE_EMPUJADO)
	var up: Animation = _fuente_empuje(FUENTE_LEVANTARSE, CLIP_FUENTE_LEVANTARSE)
	if idle_n == "" or muerte_n == "" or fly == null or up == null or not _enganchar_sk_empuje():
		push_warning("Pj3D[%s]: no se pudieron traer los clips de empujado y levantarse" % id)
		return
	var idle: Animation = _ap.get_animation(idle_n)
	var muerte: Animation = _ap.get_animation(muerte_n)
	var t_i: int = _pista_cadera(idle)
	var t_m: int = _pista_cadera(muerte)
	var t_f: int = _pista_cadera(fly)
	var t_u: int = _pista_cadera(up)
	if t_i < 0 or t_m < 0 or t_f < 0 or t_u < 0:
		return
	# De pie: la cadera del Idle (su altura y su x/z). El suelo del cuerpo TUMBADO: lo más bajo que llega ningún hueso en la pose final de SU clip de
	# muerte (la que ya se da por buena sobre el suelo): ningún hueso del empujado ni del levantarse baja de ahí.
	var p_idle: Vector3 = idle.track_get_key_value(t_i, 0)
	var rots_idle: Dictionary = _rots_en(idle, 0.0)
	_poses_de_pie = _fk(rots_idle, p_idle)
	_cadera_de_pie = _poses_de_pie[_hueso_cadera]
	var rots_m: Dictionary = _rots_en(muerte, muerte.length)
	var p_m: Vector3 = muerte.track_get_key_value(t_m, muerte.track_get_key_count(t_m) - 1)
	var suelo: float = maxf(p_m.y + _bajo_cadera(rots_m), EMPUJADO_SUELO_MIN)
	var xz := Vector2(p_idle.x, p_idle.z)
	# Empujado: la cadera sale con el pie más bajo a la misma altura que el del Idle y sube EMPUJADO_ESCALA_VUELO × lo que sube en el clip.
	var y_ini: float = p_idle.y + _bajo_cadera(rots_idle) - _bajo_cadera(_rots_en(fly, 0.0))
	var r1: Array = _construir_clip(fly, t_f, 0.0, fly.length, 1.0, y_ini, EMPUJADO_ESCALA_VUELO, suelo, xz)
	# Levantarse: empieza donde acabó el empujado y acaba con la cadera a la altura del Idle (la subida del clip, escalada para que case).
	var y_u0: float = (up.position_track_interpolate(t_u, LEVANTARSE_DESDE)).y
	var y_u1: float = (up.position_track_interpolate(t_u, LEVANTARSE_HASTA)).y
	var k: float = (p_idle.y - float(r1[1])) / maxf(y_u1 - y_u0, 0.001)
	var r2: Array = _construir_clip(up, t_u, LEVANTARSE_DESDE, LEVANTARSE_HASTA, LEVANTARSE_VEL, float(r1[1]), k, suelo, xz)
	var lib: AnimationLibrary = _ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		_ap.add_animation_library("", lib)
	lib.add_animation(ANIM_EMPUJADO, r1[0] as Animation)
	lib.add_animation(ANIM_LEVANTARSE, r2[0] as Animation)

func _enganchar_sk_empuje() -> bool:
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return false
	_sk_empuje = sks[0] as Skeleton3D
	_hueso_cadera = _sk_empuje.find_bone("mixamorig_Hips")
	if _hueso_cadera < 0:
		return false
	if _cadera_de_pie == Transform3D.IDENTITY and _ap != null:
		var idle_n: String = _buscar_clip("idle")
		if idle_n != "":
			var idle: Animation = _ap.get_animation(idle_n)
			var t_i: int = _pista_cadera(idle)
			if t_i >= 0:
				_poses_de_pie = _fk(_rots_en(idle, 0.0), idle.track_get_key_value(t_i, 0))
				_cadera_de_pie = _poses_de_pie[_hueso_cadera]
	return true

## Remuestrea `src` (tramo `desde`..`hasta`, `vel` veces más deprisa) a EMPUJADO_FPS con las pistas de rotación y la cadera reescrita:
## x/z = `xz`; y = `y_ini + (y_clip(t) − y_clip(desde)) × k`, y nunca más baja de lo que deja un hueso por debajo de `suelo` (ni el cuerpo tumbado ni la cabeza
## de camino al suelo se hunden). Devuelve [Animation, y de la cadera en el último fotograma].
func _construir_clip(src: Animation, t_cad: int, desde: float, hasta: float, vel: float, y_ini: float, k: float, suelo: float, xz: Vector2) -> Array:
	var dur: float = (hasta - desde) / vel
	var n: int = maxi(int(ceil(dur * EMPUJADO_FPS)), 2)
	var dest := Animation.new()
	dest.length = dur
	dest.loop_mode = Animation.LOOP_NONE
	var prefijo: String = String(_ap.get_node(_ap.root_node).get_path_to(_sk_empuje)) + ":"
	var pistas: Dictionary = {}                          # hueso -> índice de pista destino
	var origen: Dictionary = {}                          # hueso -> índice de pista origen
	for i in range(src.get_track_count()):
		if src.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var nom: String = String(src.track_get_path(i)).get_slice(":", 1)
		if _sk_empuje.find_bone(nom) < 0:
			continue
		var d: int = dest.add_track(Animation.TYPE_ROTATION_3D)
		dest.track_set_path(d, NodePath(prefijo + nom))
		pistas[nom] = d
		origen[nom] = i
	var t_pos: int = dest.add_track(Animation.TYPE_POSITION_3D)
	dest.track_set_path(t_pos, NodePath(prefijo + _sk_empuje.get_bone_name(_hueso_cadera)))
	var y0: float = src.position_track_interpolate(t_cad, desde).y
	var y_fin: float = y_ini
	for f in range(n + 1):
		var u: float = dur * float(f) / float(n)
		var ts: float = desde + (hasta - desde) * float(f) / float(n)
		var rots: Dictionary = {}
		for nom in pistas.keys():
			var q: Quaternion = src.rotation_track_interpolate(int(origen[nom]), ts)
			rots[nom] = q
			dest.rotation_track_insert_key(int(pistas[nom]), u, q)
		var y: float = y_ini + (src.position_track_interpolate(t_cad, ts).y - y0) * k
		y = maxf(y, suelo - _bajo_cadera(rots))
		dest.position_track_insert_key(t_pos, u, Vector3(xz.x, y, xz.y))
		y_fin = y
	return [dest, y_fin]

## Transformadas MUNDIALES de la cadera: [actual, de pie]. Su cociente es cómo se ha movido el cuerpo (lo usa el escudo para ir con él mientras vuela).
## Vacío si el personaje no tiene esqueleto.
func cadera_mundo() -> Array:
	if _sk_empuje == null or _hueso_cadera < 0 or not _sk_empuje.is_inside_tree():
		return []
	var w: Transform3D = _sk_empuje.global_transform
	return [w * _sk_empuje.get_bone_global_pose(_hueso_cadera), w * _cadera_de_pie]

## Lo mismo para cualquier hueso (p. ej. el antebrazo que lleva el escudo): [transformada mundial ahora, transformada mundial de pie]. Vacío si no existe.
func hueso_mundo(hueso: String) -> Array:
	if _sk_empuje == null or not _sk_empuje.is_inside_tree() or _poses_de_pie.is_empty():
		return []
	var h: int = _sk_empuje.find_bone(hueso)
	if h < 0:
		return []
	var w: Transform3D = _sk_empuje.global_transform
	return [w * _sk_empuje.get_bone_global_pose(h), w * (_poses_de_pie[h] as Transform3D)]

## ===================================================================================================================================
##  MANO QUEMADA (22/10): el clip del goblin que se sacude la mano del escudo cuando se le consume ardiendo (`Escudo3D._quemar_mano`, diario 239).
##  NO hay ningún clip así en los GLB de goblins (ni en arte/meshy/: se miraron los nombres) y no se trae ninguno de fuera: se CONSTRUYE POR CÓDIGO sobre el
##  Idle del propio goblin, como Empujado/Levantarse (misma librería, remuestreado a 30 fps): todas las pistas del Idle tal cual y, encima, la pose del brazo
##  que lleva el escudo (se alza, se dobla el codo, la mano se agita) y un encogimiento del torso. Dura MANO_QUEMADA_DUR = `Escudo3D.T_MANO_QUEMADA`.
## ===================================================================================================================================
const ANIM_MANO_QUEMADA: String = "ManoQuemada"

const MANO_QUEMADA_DUR: float = 1.2

const MANO_QUEMADA_HZ: float = 9.0              ## sacudidas por segundo de la mano

const MANO_QUEMADA_SUBE: float = 0.12           ## fracción del clip que tarda en llegar a la pose (el pinchazo de dolor es rápido)

const MANO_QUEMADA_BAJA: float = 0.8            ## fracción del clip desde la que vuelve a la pose del Idle (el aturdimiento acaba en reposo)

const MANO_QUEMADA_APAGA: float = 0.35          ## cuánto se apaga la sacudida a lo largo del clip (0 = igual, 1 = acaba quieta)

## Hueso -> [eje local, grados de la POSTURA (se llega a ella y se mantiene), grados de la SACUDIDA (oscila con MANO_QUEMADA_HZ)].
const MANO_QUEMADA_HUESOS: Dictionary = {
	"mixamorig_LeftArm": [Vector3(0.0, 0.0, 1.0), 40.0, 8.0],
	"mixamorig_LeftForeArm": [Vector3(1.0, 0.0, 0.0), -70.0, 10.0],
	"mixamorig_LeftHand": [Vector3(0.0, 0.0, 1.0), 0.0, 50.0],
	"mixamorig_Spine1": [Vector3(1.0, 0.0, 0.0), 18.0, 0.0],
}

## Cuánto de la pose (0..1) hay en el instante normalizado `u` (0..1): sube rápido, se mantiene y vuelve al final.
static func envolvente_mano_quemada(u: float) -> float:
	return smoothstep(0.0, MANO_QUEMADA_SUBE, u) * (1.0 - smoothstep(MANO_QUEMADA_BAJA, 1.0, u))

## El giro (local, se multiplica por la derecha) que se le añade a `hueso` en el instante normalizado `u` del clip.
static func giro_mano_quemada(hueso: String, u: float) -> Quaternion:
	var d: Array = MANO_QUEMADA_HUESOS[hueso]
	var e: float = envolvente_mano_quemada(u)
	var sacudida: float = float(d[2]) * e * (1.0 - MANO_QUEMADA_APAGA * u) * sin(TAU * MANO_QUEMADA_HZ * MANO_QUEMADA_DUR * u)
	return Quaternion((d[0] as Vector3).normalized(), deg_to_rad(float(d[1]) * e + sacudida))

## ¿Trae este personaje el clip (construido o heredado de su GLB)?
func tiene_mano_quemada() -> bool:
	return duracion("mano_quemada") > 0.0

func _preparar_mano_quemada() -> void:
	if _ap == null or not admite_empujado(id) or _ap.has_animation(ANIM_MANO_QUEMADA):
		return
	var idle_n: String = _buscar_clip("idle")
	var sk: Skeleton3D = _esqueleto()
	if idle_n == "" or sk == null:
		return
	var idle: Animation = _ap.get_animation(idle_n)
	var prefijo: String = String(_ap.get_node(_ap.root_node).get_path_to(sk)) + ":"
	var dest := Animation.new()
	dest.length = MANO_QUEMADA_DUR
	dest.loop_mode = Animation.LOOP_NONE
	var n: int = maxi(int(ceil(MANO_QUEMADA_DUR * EMPUJADO_FPS)), 2)
	for i in range(idle.get_track_count()):
		var tipo: int = idle.track_get_type(i)
		if tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_POSITION_3D:
			continue
		var nom: String = String(idle.track_get_path(i)).get_slice(":", 1)
		if sk.find_bone(nom) < 0:
			continue
		var d: int = dest.add_track(tipo)
		dest.track_set_path(d, NodePath(prefijo + nom))
		for f in range(n + 1):
			var u: float = float(f) / float(n)
			var ts: float = fposmod(MANO_QUEMADA_DUR * u, maxf(idle.length, 0.001))
			if tipo == Animation.TYPE_ROTATION_3D:
				var q: Quaternion = idle.rotation_track_interpolate(i, ts)
				if MANO_QUEMADA_HUESOS.has(nom):
					q = q * giro_mano_quemada(nom, u)
				dest.rotation_track_insert_key(d, MANO_QUEMADA_DUR * u, q)
			else:
				dest.position_track_insert_key(d, MANO_QUEMADA_DUR * u, idle.position_track_interpolate(i, ts))
	var lib: AnimationLibrary = _ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		_ap.add_animation_library("", lib)
	lib.add_animation(ANIM_MANO_QUEMADA, dest)

## ===================================================================================================================================
##  ATAQUE DOBLE (22/10): el goblin asesino corta con una daga en cada mano. El clip se construye por código (AtaqueDoble) sobre la guardia de su Idle y se llama
##  «AtaqueDoble»; el rol `attack` lo encuentra por CLIPS_DE. Sus dos instantes de corte (fracción del clip) son AtaqueDoble.CORTES.
## ===================================================================================================================================
## Modelos con ataque doble construido por código.
const MODELOS_ATAQUE_DOBLE: Array = ["goblin_asesino"]

## Instantes (fracción de la duración con que se reproduce) en que sale cada golpe de un rol, para los personajes con VARIOS (Combate3D programa uno por corte).
## Los demás usan `momento_golpe` (uno solo).
## 1/12: el asesino ataca con la puñalada doble (un solo golpe, con las dos dagas a la vez); los cortes cruzados siguen en `ataque_cruzado`.
const MOMENTOS_CORTE: Dictionary = {"goblin_asesino": {"attack": PunaladaDoble.CORTES, "ataque_cruzado": AtaqueDoble.CORTES}}

func _preparar_ataque_doble() -> void:
	if _ap == null or not MODELOS_ATAQUE_DOBLE.has(glb_de(id)) or _ap.has_animation(AtaqueDoble.NOMBRE_CLIP):
		return
	var idle_n: String = _buscar_clip("idle")
	var sk: Skeleton3D = _esqueleto()
	if idle_n == "" or sk == null:
		return
	var prefijo: String = String(_ap.get_node(_ap.root_node).get_path_to(sk)) + ":"
	var lib: AnimationLibrary = _ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		_ap.add_animation_library("", lib)
	lib.add_animation(AtaqueDoble.NOMBRE_CLIP, AtaqueDoble.construir(sk, _ap.get_animation(idle_n), prefijo))
	lib.add_animation(PunaladaDoble.NOMBRE_CLIP, PunaladaDoble.construir(sk, _ap.get_animation(idle_n), prefijo))

## Fracciones de la duración del clip del rol `nombre` en que sale cada golpe (una por corte). Vacío = un solo golpe (`momento_golpe`).
func momentos_corte(nombre: String) -> Array:
	return (MOMENTOS_CORTE.get(id, {}) as Dictionary).get(nombre, []) as Array

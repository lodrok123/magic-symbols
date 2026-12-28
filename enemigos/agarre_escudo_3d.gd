class_name AgarreEscudo3D
extends SkeletonModifier3D

## 27/12/2026 · EL ESCUDO AGARRADO DE VERDAD (Pablo: «depura el cómo va con el brazo e integra la espada con el modelo con el escudo de metal»; lámina «La tapadera del sumiciu», panel 03
## «Agarre interior»: correa para el ANTEBRAZO, mango vertical para el PUÑO). Antes el disco iba a 0,16 u por delante del brazo, siempre de cara al frente: de lado flotaba.
## Lo cuelga `Escudo3D.equipar` del esqueleto (solo con Escudo3D.AGARRE_NUEVO; un goblin sin escudo no lo tiene). Va DESPUÉS de la animación y de ProporcionChibi y hace dos cosas, en este orden:
##   1. POSTURA DE PORTAR: mezcla el brazo izquierdo hacia la guardia (antebrazo cruzado ante el pecho) y, si lleva espada, el derecho hacia «espada baja» (reposo, andar, correr) o
##      «espada atrás asomando» (bloqueos). Son direcciones fijas en el espacio del goblin, como GuardiaBrazo3D: un clip de UAL traería también su torso y sus piernas, y así no
##      depende de la pose de reposo ni toca los clips (que comparten el guerrero y el espadachín). En el resto de clips el peso es 0: manda el clip.
##   2. Coloca el escudo con la pose FINAL de este mismo fotograma: el eje codo→puño cruza el disco por dentro, a `SEPARACION` de su plano, con la normal perpendicular al antebrazo y
##      lo más al frente posible. Guarda la transformación respecto al esqueleto para que `Escudo3D._colocar` (física y dibujo) dé la misma: fuera del modificador, las poses son
##      las de ANTES de modificar.

## Segundos en entrar o salir de una postura.
const T_MEZCLA: float = 0.15
## Centro del puño en el espacio del hueso de la mano IZQUIERDA (el GARROTE_POS de Equipo3D, medido en la malla, en espejo).
const PUNO_IZQ: Vector3 = Vector3(0.023, 0.110, -0.020)
## u entre el eje codo→puño y el plano del disco. Antebrazo ≈ 0,03 u de radio. La de madera es un plato más gordo (por dentro baja 0,037 u de su plano, la tapadera es cóncava).
const SEPARACION: Dictionary = {"metal": 0.045, "madera": 0.062}
## Grados que la cara del escudo busca hacia fuera (el lado del brazo) respecto al frente.
const ABRE_CARA: float = 8.0
## u que el disco baja respecto al antebrazo (el brazo cruza su mitad alta): centrado, en guardia le tapaba los ojos.
const BAJA: float = 0.028
## rad/s que puede girar la cara sobre el eje del brazo (sin saltos cuando el antebrazo apunta justo al frente).
const VEL_CARA: float = 14.0

## Direcciones en el espacio del goblin: +X su izquierda, +Y arriba, +Z delante. [brazo, antebrazo].
static var GUARDIA_IZQ: Array = [Vector3(0.40, -0.74, 0.55), Vector3(-0.84, -0.30, 0.45)]
## 28/12 · AVANZA CUBIERTO (`Escudo3D.avanza_cubierto`): el brazo del escudo más alto y adelantado que en la guardia: cubre boca y pecho, con los ojos asomando por encima. En el golpe no.
static var GUARDIA_CUBRE: Array = [Vector3(0.30, -0.12, 0.95), Vector3(-0.80, 0.34, 0.50)]
static var GUARDIA_DER: Array = [Vector3(-0.66, -0.74, 0.04), Vector3(-0.35, -0.42, 0.84)]
static var HOJA_GUARDIA: Vector3 = Vector3(-0.30, 0.62, 0.72)
static var BLOQUEO_DER: Array = [Vector3(-0.94, -0.32, -0.10), Vector3(-0.70, 0.28, 0.36)]
static var HOJA_BLOQUEO: Vector3 = Vector3(-0.34, 0.92, -0.20)
## Cuánto del giro (guiñada) del pecho siguen las direcciones de la guardia: 0 = fijas al frente del goblin.
static var SIGUE_PECHO: float = 0.35
## u que la hoja guarda con el eje de la cabeza (`_hoja_fuera_de_la_cabeza`).
const HOJA_LEJOS: float = 0.12
## APARTARSE DEL CUERPO (27/12/2026, coordinación: al echar la cabeza atrás la falda atravesaba el disco, y bloqueando el borde se metía en la boca). Si el cuerpo pasa de la cara del
## disco, se lleva el HOMBRO (y con él el brazo entero y el disco, sin separarlos) hacia la normal lo que falte: sube deprisa, vuelve despacio.
const ROCE: float = 0.004          ## u de margen
const EMPUJE_MAX: float = 0.09     ## u
const EMPUJE_SUBE: float = 0.9     ## u/s
const EMPUJE_BAJA: float = 0.25    ## u/s
const CELDA_CUERPO: float = 0.035  ## u: una muestra de la malla del cuerpo por celda
## En los bloqueos de metal (agazapado, con la cara encima) el brazo baja y se adelanta: el borde queda por delante de la barbilla. u en el espacio del goblin.
static var BAJA_BLOQUEO: Vector3 = Vector3(0.0, -0.032, 0.022)
## Vaivén al andar y correr (grados, dos por ciclo del clip): que no parezca de palo.
const VAIVEN_IZQ: float = 4.0
const VAIVEN_DER: float = 7.0

## Gestos en los que la hoja se cruzaba con la cabeza o el cuerpo (soltar la tapadera, sacudirse, agacharse a por ella): solo se gira la MUÑECA hacia `HOJA_APARTADA`.
static var HOJA_APARTADA: Vector3 = Vector3(-0.90, -0.15, 0.40)

## 28/12 · AJUSTES POR PERSONAJE: solo lo que cambia respecto a las constantes de arriba, que son las de serie (guerrero y espadachín NO están aquí: quedan como se aprobaron).
## `goblin_tapadero`: brazos más gruesos, manos más grandes (dedos) y orejas enormes. Claves: puno, separacion, baja, abre, guardia_izq, guardia_der, hoja_guardia,
## bloqueo_der, hoja_bloqueo, baja_bloqueo, hoja_apartada, porta_quemandose (quemándose sin haberla soltado, el brazo sigue en guardia y el disco se aparta del cuerpo), hoja_tronco (u que la hoja guarda además con cuello y tronco), sondas_atras (u del modelo por detrás de z = 0 que aún cuentan como cabeza: las orejas).
const POR_ID: Dictionary = {
	"goblin_tapadero": {
		"puno": Vector3(-0.0047, 0.0449, -0.0470),
		"separacion": {"metal": 0.066, "madera": 0.075},
		"sondas_atras": 0.10, "hoja_tronco": 0.11,
		"porta_quemandose": true,
	},
}

var _aj: Dictionary = {}          ## la fila de POR_ID de este goblin (vacía = todo de serie)


func _v(clave: String, serie: Variant) -> Variant:
	return _aj.get(clave, serie)


## El centro del puño izquierdo de ESTE goblin, en el espacio de su mano.
func puno_izq() -> Vector3:
	return _v("puno", PUNO_IZQ)


enum { NADA, REPOSO, ANDAR, ATAQUE, GOLPE, BLOQUEO, APARTA, RECOGE }

## RECOGERLA (27/12, pulido: con el brazo del clip, el disco acababa detrás y cruzándole la pierna): el brazo del escudo va hacia la tapadera del suelo y la sube ya a la guardia.
const RECOGE_VUELVE: Vector2 = Vector2(0.45, 0.95)   ## parte del gesto en que el brazo pasa de ir a por ella a la guardia

var escudo: Escudo3D = null
var pj: Pj3D = null
var peso_izq: float = 0.0
var peso_guardia: float = 0.0      ## brazo derecho, espada baja
var peso_bloqueo: float = 0.0      ## brazo derecho, espada atrás
var peso_aparta: float = 0.0       ## muñeca derecha, hoja apartada
var peso_recoge: float = 0.0       ## brazo izquierdo, a por la tapadera
var peso_cubre: float = 0.0        ## brazo izquierdo, de la guardia a GUARDIA_CUBRE (avanza cubierto)
var _alcanza: Vector3 = Vector3(0.45, -0.65, 0.6)   ## hacia dónde va la mano (espacio del goblin)
var listo: bool = false            ## true cuando `relativa` vale
var relativa: Transform3D          ## la del escudo respecto a `sk.global_transform`
var coste_us: float = 0.0          ## µs del último paso (pruebas)

var _cara: Vector3 = Vector3.ZERO  ## la última normal, en el espacio del goblin
var _b: int = -1                   ## huesos: brazo, antebrazo y mano de cada lado, y pecho
var _ab: int = -1
var _m: int = -1
var _bd: int = -1
var _abd: int = -1
var _md: int = -1
var _pecho: int = -1
var _cabeza: int = -1
var _coronilla: int = -1
var _espada: Node3D = null
var _punos: Node = null            ## las manos con dedos (puno_goblin_3d.gd), o null
var _clases: Dictionary = {}       ## clip -> clase (se vacía si cambia la lista de clips)
var _n_clips: int = -1
var empuje: float = 0.0            ## u que el hombro está adelantado ahora por el cuerpo
var peso_bajo: float = 0.0         ## cuánto de BAJA_BLOQUEO
var _hombro: int = -1
var _sondas: Array = []            ## [es_cabeza, hueso, PackedVector3Array en su espacio]: cada vértice va rígido con su hueso de más peso
var _nace: bool = true             ## el primer paso de verdad entra ya en su postura (el goblin nace portando el escudo, no lo sube)


func preparar(p_escudo: Escudo3D, p_pj: Pj3D) -> bool:
	var sk: Skeleton3D = get_skeleton()
	escudo = p_escudo
	pj = p_pj
	if sk == null or pj == null:
		return false
	_aj = POR_ID.get(pj.id, {})
	_b = Equipo3D._hueso(sk, "LeftArm")
	_ab = Equipo3D._hueso(sk, "LeftForeArm")
	_m = Equipo3D._hueso(sk, "LeftHand")
	_bd = Equipo3D._hueso(sk, "RightArm")
	_abd = Equipo3D._hueso(sk, "RightForeArm")
	_md = Equipo3D._hueso(sk, "RightHand")
	_pecho = Equipo3D._hueso(sk, "Spine2")
	_cabeza = Equipo3D._hueso(sk, "Head")
	_coronilla = Equipo3D._hueso(sk, "HeadTop_End")
	_espada = Equipo3D.espada_de(pj)
	_punos = sk.get_node_or_null("PunoGoblin")
	_hombro = Equipo3D._hueso(sk, "LeftShoulder")
	_muestrear(sk)
	return _b >= 0 and _ab >= 0 and _m >= 0


func _process_modification_with_delta(delta: float) -> void:
	aplicar(delta)


## Qué clase de clip está puesto (con el árbol apagado, el del AnimationPlayer: laboratorios, capturas y pruebas).
func clase() -> int:
	var arbol: ArbolAnimPj = pj.arbol()
	var clip: String = arbol.clip_actual() if arbol != null and arbol.active else String(pj._ap.assigned_animation)
	var guardada: Variant = _clases.get(clip)
	if guardada != null and _n_clips == _clases.size():
		return guardada
	var c: int = NADA
	for rol in ["idle", "walk", "walk02", "walk_back", "run", "attack", "hit"]:
		if clip != "" and pj.clip_de(rol) == clip:
			c = REPOSO if rol == "idle" else (ATAQUE if rol == "attack" else (GOLPE if rol == "hit" else ANDAR))
			break
	if clip == String(Escudo3D.ANIM_GOLPE[escudo.material]) or clip == String(Escudo3D.ANIM_AGUANTA[escudo.material]):
		c = BLOQUEO
	if clip == Escudo3D.CLIP_RECOGE:
		c = RECOGE
	elif clip == Escudo3D.CLIP_QUEMA or (clip != "" and (pj.clip_de(Escudo3D.ROL_MANO_QUEMADA) == clip or pj.clip_de("quemarse") == clip)):
		c = APARTA
	_clases[clip] = c
	_n_clips = _clases.size()
	return c


## Un paso: posturas (con `delta` de mezcla) y el escudo en su sitio. `delta` = 0 coloca sin mover pesos (al equipar).
func aplicar(delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if escudo == null or not is_instance_valid(escudo) or escudo.combate == null or not is_instance_valid(escudo.combate):
		if _punos != null and is_instance_valid(_punos):
			_punos.set("cierra_izq", false)
		queue_free()
		return
	if sk == null or pj == null or not is_instance_valid(pj) or pj._ap == null:
		return
	var t0: int = Time.get_ticks_usec()
	var c: int = clase()
	var lleva: bool = escudo.esta_activo()
	if _punos != null:
		_punos.set("cierra_izq", lleva or (c == RECOGE and escudo.progreso_recoger() > RECOGE_VUELVE.x))
	var paso: float = delta / T_MEZCLA
	if delta > 0.0 and _nace:
		_nace = false
		paso = 1.0
		_cara = Vector3.ZERO
	peso_izq = move_toward(peso_izq, 1.0 if lleva and (c in [REPOSO, ANDAR, ATAQUE, GOLPE] or (c == APARTA and bool(_v("porta_quemandose", false)))) else 0.0, paso)
	peso_guardia = move_toward(peso_guardia, 1.0 if lleva and _espada != null and c in [REPOSO, ANDAR, GOLPE] else 0.0, paso)
	peso_bloqueo = move_toward(peso_bloqueo, 1.0 if lleva and _espada != null and c == BLOQUEO else 0.0, paso)

	peso_cubre = move_toward(peso_cubre, 1.0 if lleva and c != ATAQUE and escudo.avanza_cubierto() else 0.0, paso)
	peso_aparta = move_toward(peso_aparta, 1.0 if _espada != null and c in [APARTA, RECOGE] else 0.0, paso)
	peso_recoge = move_toward(peso_recoge, 1.0 if c == RECOGE else 0.0, paso)
	if peso_aparta > 0.001 and _md >= 0:
		var P: Basis = sk.get_bone_global_pose(sk.get_bone_parent(_md)).basis.orthonormalized()
		var mano: Basis = sk.get_bone_global_pose(_md).basis.orthonormalized()
		var goblin_sk: Basis = sk.global_transform.basis.orthonormalized().inverse() * pj.global_transform.basis.orthonormalized()
		var meta: Basis = Basis(BrazosCarga3D._arco((mano * _espada.transform.basis.y).normalized(), (goblin_sk * (_v("hoja_apartada", HOJA_APARTADA) as Vector3)).normalized())) * mano
		var q: Quaternion = sk.get_bone_pose_rotation(_md).normalized().slerp((P.inverse() * meta).get_rotation_quaternion(), smoothstep(0.0, 1.0, peso_aparta))
		sk.set_bone_pose_rotation(_md, q)

	# El giro del goblin en el espacio del esqueleto, y la guiñada del pecho respecto a su reposo.
	var modelo: Basis = sk.global_transform.basis.orthonormalized().inverse() * pj.global_transform.basis.orthonormalized()
	if peso_izq > 0.001 or peso_guardia > 0.001 or peso_bloqueo > 0.001:
		var pecho := Basis.IDENTITY
		if _pecho >= 0:
			var d: Basis = sk.get_bone_global_pose(_pecho).basis.orthonormalized() * sk.get_bone_global_rest(_pecho).basis.orthonormalized().inverse()
			var f: Vector3 = modelo.inverse() * d * (modelo * Vector3.BACK)
			pecho = Basis(Vector3.UP, atan2(f.x, f.z) * SIGUE_PECHO)
		var vaiven: float = 0.0
		if c == ANDAR:
			var arbol: ArbolAnimPj = pj.arbol()
			var t: float = arbol.posicion() / maxf(arbol.largo(), 0.01) if arbol != null and arbol.active else float(pj._ap.current_animation_position) / maxf(float(pj._ap.current_animation_length), 0.01)
			vaiven = sin(TAU * 2.0 * t)
		if peso_izq > 0.001:
			var giro_i: Basis = modelo * pecho * Basis(Vector3.RIGHT, deg_to_rad(VAIVEN_IZQ) * vaiven)
			var dirs_i: Array = _v("guardia_izq", GUARDIA_IZQ)
			if peso_cubre > 0.001:
				var k: float = smoothstep(0.0, 1.0, peso_cubre)
				dirs_i = [(dirs_i[0] as Vector3).normalized().slerp((GUARDIA_CUBRE[0] as Vector3).normalized(), k),
					(dirs_i[1] as Vector3).normalized().slerp((GUARDIA_CUBRE[1] as Vector3).normalized(), k)]
			_brazo(sk, [_b, _ab, _m], giro_i, dirs_i, modelo, Vector3.ZERO, smoothstep(0.0, 1.0, peso_izq))
		if _bd >= 0 and _abd >= 0 and _md >= 0:
			if peso_guardia > 0.001:
				var giro_d: Basis = modelo * pecho * Basis(Vector3.RIGHT, -deg_to_rad(VAIVEN_DER) * vaiven)
				_brazo(sk, [_bd, _abd, _md], giro_d, _v("guardia_der", GUARDIA_DER), modelo, giro_d * (_v("hoja_guardia", HOJA_GUARDIA) as Vector3), smoothstep(0.0, 1.0, peso_guardia))
			if peso_bloqueo > 0.001:
				_brazo(sk, [_bd, _abd, _md], modelo, _v("bloqueo_der", BLOQUEO_DER), modelo, modelo * (_v("hoja_bloqueo", HOJA_BLOQUEO) as Vector3), smoothstep(0.0, 1.0, peso_bloqueo))

	if peso_recoge > 0.001:
		_brazo_a_por_ella(sk, modelo)
	if lleva or c == APARTA or c == RECOGE:
		_hoja_fuera_de_la_cabeza(sk)
	_apartar_del_cuerpo(sk, c, lleva, delta, paso)
	_colocar_escudo(sk, delta)
	coste_us = float(Time.get_ticks_usec() - t0)


## El brazo del escudo mientras la recoge: primero estirado hacia donde está tumbada, y según avanza el gesto, de vuelta a la guardia (que es donde se queda al acabar).
func _brazo_a_por_ella(sk: Skeleton3D, modelo: Basis) -> void:
	var h: float = escudo.progreso_recoger()
	var t: TapaderaSuelo3D = escudo.quieto_en_suelo()
	var goblin: Basis = pj.global_transform.basis.orthonormalized()
	if t != null and h >= 0.0:
		var hombro: Vector3 = sk.global_transform * sk.get_bone_global_pose(_b).origin
		var d: Vector3 = goblin.inverse() * (t.sitio_reposo() - hombro)
		d.x = maxf(d.x, 0.0)             # no cruza al otro lado del cuerpo
		d.z = maxf(d.z, 0.08)
		_alcanza = d.normalized()
	var vuelve: float = smoothstep(RECOGE_VUELVE.x, RECOGE_VUELVE.y, h) if h >= 0.0 else 0.0
	var dirs: Array = [
		(_alcanza + Vector3(0.55, 0.0, 0.1)).normalized().slerp(((_v("guardia_izq", GUARDIA_IZQ) as Array)[0] as Vector3).normalized(), vuelve),
		(_alcanza + Vector3(-0.1, 0.1, 0.55)).normalized().slerp(((_v("guardia_izq", GUARDIA_IZQ) as Array)[1] as Vector3).normalized(), vuelve)]
	_brazo(sk, [_b, _ab, _m], modelo, dirs, modelo, Vector3.ZERO, smoothstep(0.0, 1.0, peso_recoge))


## La acaba de coger: la guardia ya está puesta (el brazo llegó a ella con el gesto).
func recogida_hecha() -> void:
	peso_izq = 1.0
	peso_recoge = 0.0


## Muestra de la malla: cabeza y tronco (con la falda), un vértice por celda, el que más sobresale hacia delante en el reposo. Lo de la espalda no puede tocar el escudo.
func _muestrear(sk: Skeleton3D) -> void:
	_sondas.clear()
	var escala: float = sk.global_transform.basis.get_scale().x
	var celdas: Dictionary = {}
	for nodo in sk.find_children("*", "MeshInstance3D", false, false):
		var mi: MeshInstance3D = nodo as MeshInstance3D
		if mi.skin == null or mi.mesh == null:
			continue
		for sup in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(sup)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var pe: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var por: int = bo.size() / v.size()
			for k in range(0, v.size(), 3):
				var mayor: int = 0
				for j in por:
					if pe[k * por + j] > pe[k * por + mayor]:
						mayor = j
				var bi: int = bo[k * por + mayor]
				var nom: String = String(mi.skin.get_bind_name(bi))
				var h: int = sk.find_bone(nom) if nom != "" else mi.skin.get_bind_bone(bi)
				var dom: String = sk.get_bone_name(h).trim_prefix("mixamorig_")
				if not dom in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftUpLeg", "RightUpLeg"]:
					continue
				var en_reposo: Vector3 = (sk.get_bone_global_rest(h) * (mi.skin.get_bind_pose(bi) * v[k])) * escala
				if en_reposo.z < (-float(_v("sondas_atras", 0.0)) * escala if dom == "Head" else 0.0):
					continue
				var clave := Vector4i(floori(en_reposo.x / CELDA_CUERPO), floori(en_reposo.y / CELDA_CUERPO), int(dom == "Head"), 0)
				if not celdas.has(clave) or float(celdas[clave][0]) < en_reposo.z:
					celdas[clave] = [en_reposo.z, dom == "Head", h, mi.skin.get_bind_pose(bi) * v[k]]
	var grupos: Dictionary = {}
	for c in celdas.values():
		var g := Vector2i(int(c[1]), c[2])
		if not grupos.has(g):
			grupos[g] = PackedVector3Array()
		var puntos: PackedVector3Array = grupos[g]
		puntos.append(c[3])
		grupos[g] = puntos
	for g in grupos:
		_sondas.append([(g as Vector2i).x == 1, (g as Vector2i).y, grupos[g]])


## Cuánto habría que adelantar el disco (u, por su normal) para que el cuerpo quede detrás de su cara.
func _falta(sk: Skeleton3D, mundo: Transform3D) -> float:
	var t: Transform3D = mundo.affine_inverse() * sk.global_transform
	var metal: bool = escudo.material == "metal"
	var peor: float = -ROCE
	for s in _sondas:
		var cabeza: bool = s[0]
		var tope: float = 0.30 if cabeza else 0.275
		var fuera: float = (tope + 0.05) * (tope + 0.05)
		for l in (t * sk.get_bone_global_pose(s[1])) * (s[2] as PackedVector3Array):      # en bloque: barato
			if l.z <= -ROCE:
				continue
			var r2: float = l.x * l.x + l.y * l.y
			if r2 >= fuera:
				continue
			var radio: float = sqrt(r2)
			var cara_z: float = 0.0
			if not cabeza and metal:
				cara_z = maxf(0.0, -0.01 + 0.044 * sqrt(maxf(0.0, 1.0 - r2 / 0.0676)))
			var pesa: float = 1.0 - smoothstep(tope, tope + 0.05, radio)      # al entrar por el borde, poco a poco
			peor = maxf(peor, (l.z - cara_z) * Escudo3D.ESCALA_EN_BRAZO * pesa)
	return peor + ROCE


func _apartar_del_cuerpo(sk: Skeleton3D, c: int, lleva: bool, delta: float, paso: float) -> void:
	peso_bajo = move_toward(peso_bajo, 1.0 if lleva and c == BLOQUEO and escudo.material == "metal" else 0.0, paso)
	if _hombro < 0:
		return
	var goblin: Basis = pj.global_transform.basis.orthonormalized()
	var bajo: Vector3 = goblin * (_v("baja_bloqueo", BAJA_BLOQUEO) as Vector3) * smoothstep(0.0, 1.0, peso_bajo)
	var falta: float = 0.0
	var n := Vector3.ZERO
	if (lleva and (c in [REPOSO, ANDAR, ATAQUE, GOLPE, BLOQUEO] or (c == APARTA and bool(_v("porta_quemandose", false))))) or (c == RECOGE and escudo.progreso_recoger() > RECOGE_VUELVE.x):
		var d: Dictionary = _sitio(sk, goblin, 0.0)
		var mundo: Transform3D = d.mundo
		mundo.origin += bajo
		n = d.n
		falta = clampf(_falta(sk, mundo), 0.0, EMPUJE_MAX)
	if delta > 0.0:
		empuje = falta if paso >= 1.0 else move_toward(empuje, falta, (EMPUJE_SUBE if falta > empuje else EMPUJE_BAJA) * delta)
	if n == Vector3.ZERO:
		n = goblin.z
	var mover: Vector3 = bajo + n * empuje
	if mover.length() > 0.0005:
		_mover_brazo(sk, sk.global_transform.basis.inverse() * mover)


## Lleva la articulación del brazo `mover` (espacio del esqueleto): la clavícula gira hacia allí (el brazo conserva su orientación) y lo que falte, desplazando la articulación.
func _mover_brazo(sk: Skeleton3D, mover: Vector3) -> void:
	var S: Vector3 = sk.get_bone_global_pose(_hombro).origin
	var J: Vector3 = sk.get_bone_global_pose(_b).origin
	var brazo: Basis = sk.get_bone_global_pose(_b).basis.orthonormalized()
	var meta: Vector3 = J + mover
	var arco: Quaternion = BrazosCarga3D._arco((J - S).normalized(), (meta - S).normalized())
	arco = Quaternion.IDENTITY.slerp(arco, minf(1.0, deg_to_rad(35.0) / maxf(arco.get_angle(), 0.0001)))
	var P: Basis = sk.get_bone_global_pose(sk.get_bone_parent(_hombro)).basis.orthonormalized()
	var G: Basis = Basis(arco) * sk.get_bone_global_pose(_hombro).basis.orthonormalized()
	sk.set_bone_pose_rotation(_hombro, (P.inverse() * G).get_rotation_quaternion())
	sk.set_bone_pose_rotation(_b, (G.inverse() * brazo).get_rotation_quaternion())
	var resto: Vector3 = meta - sk.get_bone_global_pose(_b).origin
	sk.set_bone_pose_position(_b, sk.get_bone_pose_position(_b) + sk.get_bone_global_pose(_hombro).basis.inverse() * resto)


## Si la hoja pasa a menos de `HOJA_LEJOS` del eje de la cabeza (el tajo del ataque se la cruzaba), gira la muñeca lo justo para sacarla. Proporcional: sin saltos.
func _hoja_fuera_de_la_cabeza(sk: Skeleton3D) -> void:
	if _espada == null or _md < 0 or _cabeza < 0 or _coronilla < 0:
		return
	for vuelta in 3:
		var mano: Transform3D = sk.get_bone_global_pose(_md)
		var hoja: Transform3D = mano * _espada.transform
		var a: Vector3 = sk.get_bone_global_pose(_cabeza).origin
		var b: Vector3 = sk.get_bone_global_pose(_coronilla).origin
		var u: float = 1.0 / maxf(sk.global_transform.basis.get_scale().x, 0.001)
		# [desde, hasta, distancia]: el eje de la cabeza y, si el personaje lo pide (`hoja_tronco`), el de cuello y tronco.
		var ejes: Array = [[a.lerp(b, 0.2), a.lerp(b, 0.8), HOJA_LEJOS * u]]
		var tronco: float = _v("hoja_tronco", 0.0)
		if tronco > 0.0:
			ejes.append([sk.get_bone_global_pose(Equipo3D._hueso(sk, "Hips")).origin, a, tronco * u])
		var falta: float = 0.0
		var punto := Vector3.ZERO
		var fuera := Vector3.ZERO
		for i in 6:
			var q: Vector3 = hoja * Vector3(0.0, 0.10 + 0.40 * i / 5.0, 0.0)
			for eje in ejes:
				var cerca: Vector3 = Geometry3D.get_closest_point_to_segment(q, eje[0], eje[1])
				var d: float = q.distance_to(cerca)
				if float(eje[2]) - d > falta and d > 0.001:
					falta = float(eje[2]) - d
					punto = q
					fuera = (q - cerca) / d
		if fuera == Vector3.ZERO:
			return
		var de: Vector3 = (punto - mano.origin).normalized()
		var hacia: Vector3 = (punto + fuera * falta - mano.origin).normalized()
		var G: Basis = Basis(BrazosCarga3D._arco(de, hacia)) * mano.basis.orthonormalized()
		var P: Basis = sk.get_bone_global_pose(sk.get_bone_parent(_md)).basis.orthonormalized()
		sk.set_bone_pose_rotation(_md, (P.inverse() * G).get_rotation_quaternion())


## Mezcla la cadena brazo-antebrazo-mano hacia `dirs` (giradas por `giro`) con peso `w`. El pulgar arriba (en el reposo mira delante), que es como se coge un mango vertical.
## Con `hoja` != 0 la mano se gira además para que la hoja de la espada apunte ahí.
func _brazo(sk: Skeleton3D, huesos: Array, giro: Basis, dirs: Array, modelo: Basis, hoja: Vector3, w: float) -> void:
	for i in 3:
		var h: int = huesos[i]
		var P: Basis = sk.get_bone_global_pose(sk.get_bone_parent(h)).basis.orthonormalized()
		var meta: Basis
		if i < 2:
			var eje_r: Vector3 = (sk.get_bone_global_rest(huesos[i + 1]).origin - sk.get_bone_global_rest(h).origin).normalized()
			var eje: Vector3 = (giro * (dirs[i] as Vector3)).normalized()
			meta = _marco(eje, giro * Vector3.UP) * _marco(eje_r, modelo * Vector3.BACK).inverse() * sk.get_bone_global_rest(h).basis.orthonormalized()
		else:
			meta = P * sk.get_bone_rest(h).basis.orthonormalized()      # la mano, en línea con el antebrazo
			if hoja != Vector3.ZERO and _espada != null:
				var ahora: Vector3 = (meta * _espada.transform.basis.y).normalized()
				meta = Basis(BrazosCarga3D._arco(ahora, hoja.normalized())) * meta
		var q: Quaternion = sk.get_bone_pose_rotation(h).normalized().slerp((P.inverse() * meta).get_rotation_quaternion(), w)
		sk.set_bone_pose_rotation(h, q)


static func _marco(eje: Vector3, arriba: Vector3) -> Basis:
	var z: Vector3 = arriba - eje * arriba.dot(eje)
	if z.length() < 0.05:
		z = eje.cross(Vector3.RIGHT)
	z = z.normalized()
	return Basis(eje.cross(z), eje, z)


## El disco sobre el antebrazo. Local del escudo: +Z la cara, −X hacia el puño (el mango), +X hacia el codo (la correa), como en el panel 03 de la lámina visto por detrás.
func _colocar_escudo(sk: Skeleton3D, delta: float) -> void:
	var goblin: Basis = pj.global_transform.basis.orthonormalized()
	var d: Dictionary = _sitio(sk, goblin, delta)
	_cara = goblin.inverse() * (d.n as Vector3)
	relativa = sk.global_transform.affine_inverse() * (d.mundo as Transform3D)
	listo = true
	escudo._colocar()


## Dónde va el disco con la pose actual del brazo: {mundo, n}.
func _sitio(sk: Skeleton3D, goblin: Basis, delta: float) -> Dictionary:
	var W: Transform3D = sk.global_transform
	var codo: Vector3 = W * sk.get_bone_global_pose(_ab).origin
	var puno: Vector3 = W * (sk.get_bone_global_pose(_m) * puno_izq())
	var eje: Vector3 = (puno - codo).normalized()
	var fuera: Vector3 = goblin.x
	var frente: Vector3 = goblin.z.rotated(Vector3.UP, deg_to_rad(float(_v("abre", ABRE_CARA))))
	var de_antes: Vector3 = goblin * _cara if _cara != Vector3.ZERO else fuera
	var n: Vector3 = cara(eje, frente, fuera, de_antes, delta if _cara != Vector3.ZERO else 0.0)
	var base := Basis(-eje, n.cross(-eje), n)
	var centro: Vector3 = codo.lerp(puno, 0.5) + n * float((_v("separacion", SEPARACION) as Dictionary)[escudo.material]) - n.cross(-eje) * float(_v("baja", BAJA))
	return {"mundo": Transform3D(base * Basis.from_scale(Vector3.ONE * Escudo3D.ESCALA_EN_BRAZO), centro), "n": n}


## La normal del disco: perpendicular a `eje` (el antebrazo), lo más hacia `frente` que se pueda. Con el antebrazo apuntando al frente manda la que ya tenía (`de_antes`, o
## `fuera` si no la había), y no gira más de VEL_CARA·delta (delta 0 = sin límite).
static func cara(eje: Vector3, frente: Vector3, fuera: Vector3, de_antes: Vector3, delta: float) -> Vector3:
	var antes: Vector3 = de_antes - eje * de_antes.dot(eje)
	if antes.length() < 0.05:
		antes = fuera - eje * fuera.dot(eje)
	if antes.length() < 0.05:
		antes = Vector3.UP - eje * eje.y
	antes = antes.normalized()
	var p: Vector3 = frente - eje * frente.dot(eje)
	var n: Vector3 = p + antes * maxf(0.0, 1.0 - p.length())
	n = n.normalized() if n.length() > 0.05 else antes
	if delta > 0.0:
		n = antes.rotated(eje, clampf(antes.signed_angle_to(n, eje), -VEL_CARA * delta, VEL_CARA * delta))
	return n


## La transformación mundial que le toca al escudo ahora (sigue al goblin aunque se mueva entre dibujo y física).
func del_escudo() -> Transform3D:
	return get_skeleton().global_transform * relativa

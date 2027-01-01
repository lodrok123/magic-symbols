class_name PoseBestia3D
extends SkeletonModifier3D
## 26/12/2026 · FASE 4 de docs/PLAN_PULIDO_ANIMACIONES_2026-12-26.md: LAS BESTIAS CON IDENTIDAD.
## El jabalí y el loberno comparten esqueleto («Wolf», 51 huesos) y clips con el canouro y el lince, y por eso se movían igual. Esta capa va encima del clip y pone lo que el clip no trae:
## el peso del cuerpo, la testuz, la pata que escarba y la cabeza que cuelga. No toca los clips ni decide nada: cada bestia escribe la postura de su fase (`jabali`, `loberno`) y aquí se aplica.
##
## Los pies son huesos aparte (IK...) que no cuelgan del tronco: se quedan clavados donde los deja el clip y las patas se doblan para alcanzarlos.
## Medidas en fracciones de la altura del lomo (así valen para los dos modelos) y ángulos en grados. «Delante» es +Z del modelo.

## Interruptor: false = solo los clips, como hasta el 26/12.
static var ACTIVA: bool = true

const CUELLO: Array[String] = ["Neck1", "Neck2", "Neck3", "Head"]
const PATAS: Array = [                      ## [hueso alto, hueso bajo, pie, delantera, lado (+ = su izquierda)]
	["FrontUpperLeg.L", "FrontLowerLeg.L", "IKFrontLeg.L", true, 1.0],
	["FrontUpperLeg.R", "FrontLowerLeg.R", "IKFrontLeg.R", true, -1.0],
	["BackUpperLeg.L", "BackLowerLeg.L", "IKBackLeg.L", false, 1.0],
	["BackUpperLeg.R", "BackLowerLeg.R", "IKBackLeg.R", false, -1.0],
]
const SALIDA_S: float = 0.18                ## s en deshacerse cuando la fase ya no pide postura

## La postura: lo que no se nombra vale 0.
##   sube, avanza   el tronco, arriba y adelante (fracción de la altura del lomo)
##   cabeceo        el tronco entero, + = el pecho abajo y la grupa arriba
##   balanceo       el tronco hacia un lado
##   cabeza         cuello y cabeza, + = el hocico abajo
##   giro, ladeo    la cabeza a un lado, y torcida
##   orejas         echadas atrás
##   manos          las dos delanteras adelante; abre: separadas
##   pata           una sola delantera, Vector2(adelante, arriba): la derecha, o la izquierda con `zurda`
var postura: Dictionary = {}
var _hay: Dictionary = {}                   ## la última que se pidió, para deshacerla poco a poco
var _peso: float = 0.0
var _sk: Skeleton3D = null
var _h: Dictionary = {}
var _alto: float = 1.0
var _centro: Vector3 = Vector3.ZERO
var ult: Dictionary = {}                    ## la pose final del fotograma, para las pruebas: hocico, pecho y pies


## La pone (o devuelve la que hay) en el modelo `raiz`. null si no tiene el esqueleto «Wolf».
static func para(raiz: Node) -> PoseBestia3D:
	if raiz == null:
		return null
	var sk: Skeleton3D = raiz.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return null
	var hay: PoseBestia3D = sk.get_node_or_null("PoseBestia") as PoseBestia3D
	if hay != null:
		return hay
	var p := PoseBestia3D.new()
	p.name = "PoseBestia"
	sk.add_child(p)
	if not p._preparar(sk):
		p.queue_free()
		return null
	return p


func _preparar(sk: Skeleton3D) -> bool:
	_sk = sk
	var nombres: Array = ["Body", "Torso2", "Ear1.L", "Ear1.R"]
	nombres.append_array(CUELLO)
	for p in PATAS:
		nombres.append_array([p[0], p[1], p[2]])
	for n in nombres:
		var i: int = sk.find_bone(String(n))
		if i < 0:
			return false
		_h[n] = i
	var pecho: Vector3 = sk.get_bone_global_rest(_h["Neck1"]).origin
	var grupa: Vector3 = (sk.get_bone_global_rest(_h["BackUpperLeg.L"]).origin + sk.get_bone_global_rest(_h["BackUpperLeg.R"]).origin) * 0.5
	_alto = sk.get_bone_global_rest(_h["Torso2"]).origin.y
	_centro = Vector3(0.0, _alto * 0.6, (pecho.z + grupa.z) * 0.5)
	return true


## La postura de este fotograma. {} = ninguna: la última se deshace en SALIDA_S.
func poner(p: Dictionary) -> void:
	postura = p


func _process_modification_with_delta(delta: float) -> void:
	if _sk == null:
		return
	if ACTIVA and not postura.is_empty():
		_hay = postura
		_peso = 1.0                             # las curvas ya entran suaves; aquí no se retrasa nada
	else:
		_peso = move_toward(_peso, 0.0, delta / SALIDA_S) if ACTIVA else 0.0
	if _peso > 0.0:
		_aplicar(_hay, smoothstep(0.0, 1.0, _peso))
	var hocico: Transform3D = _sk.get_bone_global_pose(_h["Head"])
	ult = {"cabeza": hocico.origin, "pecho": _sk.get_bone_global_pose(_h["Torso2"]).origin, "pie_d": _sk.get_bone_global_pose(_h["IKFrontLeg.R"]).origin,
		"pie_i": _sk.get_bone_global_pose(_h["IKFrontLeg.L"]).origin}


func _aplicar(p: Dictionary, w: float) -> void:
	# Dónde tienen el pie las patas en el clip, y cuánto mide cada una, antes de mover el tronco.
	var pies: Array[Vector3] = []
	var bajos: Array[float] = []
	for pata in PATAS:
		var pie: Vector3 = _pos(pata[2])
		pies.append(pie)
		bajos.append(_pos(pata[1]).distance_to(pie))
	# 1) El tronco: gira sobre su centro y se desplaza.
	var giro := Basis(Vector3.RIGHT, _rad(p, "cabeceo") * w) * Basis(Vector3.BACK, _rad(p, "balanceo") * w)
	var paso := Vector3(0.0, _n(p, "sube"), _n(p, "avanza")) * _alto * w
	var cuerpo: Transform3D = _sk.get_bone_global_pose(_h["Body"])
	cuerpo.origin = _centro + giro * (cuerpo.origin - _centro) + paso
	cuerpo.basis = giro * cuerpo.basis
	_sk.set_bone_global_pose(_h["Body"], cuerpo)
	# 2) Los pies: clavados, salvo lo que pida la postura.
	var raspa: Vector2 = p.get("pata", Vector2.ZERO)
	var lado_raspa: float = 1.0 if bool(p.get("zurda", false)) else -1.0
	for i in PATAS.size():
		var pata: Array = PATAS[i]
		var destino: Vector3 = pies[i]
		if bool(pata[3]):
			destino += Vector3(_n(p, "abre") * float(pata[4]), 0.0, _n(p, "manos")) * _alto * w
			var esta: bool = float(pata[4]) == lado_raspa
			if esta:
				destino += Vector3(0.0, raspa.y, raspa.x) * _alto * w
			var pie: Transform3D = _sk.get_bone_global_pose(_h[pata[2]])
			pie.origin = destino
			if esta and raspa.y > 0.0:
				pie.basis = Basis(Vector3.RIGHT, minf(raspa.y * 4.0, 1.0) * w) * pie.basis      # al levantarla, la pezuña cuelga
			_sk.set_bone_global_pose(_h[pata[2]], pie)
		_pata(_h[pata[0]], _h[pata[1]], destino, bajos[i])
	# 3) Cuello y cabeza, repartido.
	for n in CUELLO:
		_girar(_h[n], Basis(Vector3.UP, _rad(p, "giro") * w * 0.25) * Basis(Vector3.RIGHT, _rad(p, "cabeza") * w * 0.25))
	if p.has("ladeo"):
		_girar(_h["Head"], Basis(Vector3.BACK, _rad(p, "ladeo") * w))
	if p.has("orejas"):
		for n in ["Ear1.L", "Ear1.R"]:
			_girar(_h[n], Basis(Vector3.RIGHT, -_rad(p, "orejas") * w))
	# Lo que cuelga de un hueso (la barda del jabalí) toma la pose del clip, sin esta capa: se le pone la final.
	for c in _sk.get_children():
		var at: BoneAttachment3D = c as BoneAttachment3D
		if at != null and at.bone_idx >= 0:
			at.transform = _sk.get_bone_global_pose(at.bone_idx)


## Dobla una pata para que el pie llegue a `pie`, con la rodilla hacia donde ya la tenía. `bajo`: de la rodilla al pie. Si no alcanza, la estira cuanto da.
func _pata(alto: int, rodilla: int, pie: Vector3, bajo: float) -> void:
	var t: Transform3D = _sk.get_bone_global_pose(alto)
	var r: Vector3 = _sk.get_bone_global_pose(rodilla).origin
	var a: float = t.origin.distance_to(r)
	var hacia: Vector3 = pie - t.origin
	if a < 0.0001 or bajo < 0.0001 or hacia.length() < 0.0001:
		return
	var eje: Vector3 = hacia.normalized()
	var largo: float = clampf(hacia.length(), absf(a - bajo) + 0.0001, (a + bajo) * 0.999)
	var avance: float = (a * a - bajo * bajo + largo * largo) / (2.0 * largo)
	var fuera: Vector3 = (r - t.origin).slide(eje)
	if fuera.length() < 0.0001:
		fuera = Vector3.BACK.slide(eje)
	var nueva: Vector3 = t.origin + eje * avance + fuera.normalized() * sqrt(maxf(0.0, a * a - avance * avance))
	# La orientación del hueso bajo se mide con el pie del clip: gira lo mismo que gira la línea rodilla-pie.
	t.basis = Basis(Quaternion((r - t.origin).normalized(), (nueva - t.origin).normalized())) * t.basis
	_sk.set_bone_global_pose(alto, t)
	var b: Transform3D = _sk.get_bone_global_pose(rodilla)
	var antes: Vector3 = b.basis.orthonormalized() * _eje_bajo(rodilla)
	b.basis = Basis(Quaternion(antes, (pie - b.origin).normalized())) * b.basis
	_sk.set_bone_global_pose(rodilla, b)


## Hacia dónde queda el pie visto desde la rodilla, en el marco del hueso y en reposo.
func _eje_bajo(rodilla: int) -> Vector3:
	if not _h.has(rodilla):
		for pata in PATAS:
			var rep: Transform3D = _sk.get_bone_global_rest(_h[pata[1]])
			_h[_h[pata[1]]] = (rep.basis.orthonormalized().inverse() * (_sk.get_bone_global_rest(_h[pata[2]]).origin - rep.origin)).normalized()
	return _h[rodilla]


func _pos(hueso: String) -> Vector3:
	return _sk.get_bone_global_pose(_h[hueso]).origin


func _girar(i: int, b: Basis) -> void:
	var t: Transform3D = _sk.get_bone_global_pose(i)
	t.basis = b * t.basis
	_sk.set_bone_global_pose(i, t)


static func _n(p: Dictionary, clave: String) -> float:
	return float(p.get(clave, 0.0))


static func _rad(p: Dictionary, clave: String) -> float:
	return deg_to_rad(float(p.get(clave, 0.0)))


## Valor en `t` de una curva [[segundo, valor], ...]: cada tramo entra y sale suave, y se queda en el último.
static func curva(t: float, puntos: Array) -> float:
	if t <= float(puntos[0][0]):
		return float(puntos[0][1])
	for i in range(1, puntos.size()):
		var b: float = float(puntos[i][0])
		if t < b:
			var a: float = float(puntos[i - 1][0])
			return lerpf(float(puntos[i - 1][1]), float(puntos[i][1]), smoothstep(a, b, t))
	return float(puntos[-1][1])


# ---------------------------------------------------------------------------------------------------------------------
#  EL JABALÍ (Verraco3D)
# ---------------------------------------------------------------------------------------------------------------------

const ESCARBA_S: float = 0.26               ## s de cada pasada de la pezuña; en los 0,6 s de la pose caben dos
const ESCARBA_DESDE: float = 0.03
const FRENADA_S: float = 0.55               ## s de la frenada tras una embestida sin choque (dentro del reposo)

## La pezuña en `t` s de la pose: se levanta adelante y raspa hacia atrás. Vector2(adelante, arriba).
static func pezuna(t: float) -> Vector2:
	var k: float = (t - ESCARBA_DESDE) / ESCARBA_S
	if k < 0.0 or k >= 2.0:
		return Vector2.ZERO
	k = fposmod(k, 1.0)
	return Vector2(curva(k, [[0.0, 0.0], [0.4, 0.26], [0.85, -0.28], [1.0, 0.0]]), curva(k, [[0.0, 0.0], [0.28, 0.27], [0.5, 0.0], [0.86, 0.0], [0.93, 0.05], [1.0, 0.0]]))


## ESCARBA: el peso atrás, la testuz baja y dos pasadas de pezuña; al final se encoge para salir. `dura`: lo que dura el aviso; `zurda`: con la izquierda.
static func jabali_pose(t: float, dura: float, zurda: bool = false) -> Dictionary:
	var fin: float = maxf(dura - 0.10, 0.2)
	return {"avanza": curva(t, [[0.0, 0.0], [0.16, -0.10], [fin - 0.02, -0.08], [dura, -0.20]]),
		"sube": curva(t, [[0.0, 0.0], [0.16, -0.05], [fin, -0.05], [dura, -0.13]]),
		"cabeceo": curva(t, [[0.0, 0.0], [0.18, 9.0], [dura, 11.0]]),
		"cabeza": curva(t, [[0.0, 0.0], [0.18, 34.0], [dura, 30.0]]) + 5.0 * sin(TAU * (t - ESCARBA_DESDE) / ESCARBA_S) * curva(t, [[0.0, 0.0], [0.1, 1.0], [fin, 1.0], [dura, 0.0]]),
		"balanceo": (4.0 if zurda else -4.0) * curva(t, [[0.0, 0.0], [0.12, 1.0], [fin, 1.0], [dura, 0.0]]),
		"orejas": curva(t, [[0.0, 0.0], [0.2, 45.0]]), "pata": pezuna(t), "zurda": zurda}


## EMBISTE con la testuz por delante. `cornada`: s desde que alcanzó a la jugadora (< 0 = no la ha tocado): un tirón de cabeza hacia arriba.
static func jabali_embiste(t: float, cornada: float = -1.0) -> Dictionary:
	var tira: float = curva(cornada, [[0.0, 0.0], [0.07, 1.0], [0.16, 1.0], [0.34, 0.0]]) if cornada >= 0.0 else 0.0
	return {"avanza": curva(t, [[0.0, -0.20], [0.10, 0.06]]), "sube": curva(t, [[0.0, -0.13], [0.12, -0.05]]),
		"cabeceo": curva(t, [[0.0, 11.0], [0.10, 6.0]]) - 9.0 * tira, "cabeza": curva(t, [[0.0, 30.0], [0.12, 38.0]]) - 66.0 * tira, "ladeo": 14.0 * tira, "orejas": 50.0}


## FRENA tras pasarse: el cuerpo sigue adelante, las manos clavadas y la grupa alta; luego se asienta. {} al acabar.
static func jabali_frena(t: float) -> Dictionary:
	if t >= FRENADA_S:
		return {}
	return {"avanza": curva(t, [[0.0, 0.05], [0.10, 0.02], [0.30, -0.10], [FRENADA_S, 0.0]]), "manos": curva(t, [[0.0, 0.0], [0.08, 0.20], [0.30, 0.16], [FRENADA_S, 0.0]]),
		"sube": curva(t, [[0.0, -0.05], [0.12, -0.13], [FRENADA_S, 0.0]]), "cabeceo": curva(t, [[0.0, 6.0], [0.12, 13.0], [0.32, -5.0], [FRENADA_S, 0.0]]),
		"cabeza": curva(t, [[0.0, 38.0], [0.14, 14.0], [0.32, -8.0], [FRENADA_S, 0.0]]), "orejas": curva(t, [[0.0, 50.0], [FRENADA_S, 0.0]])}


## CHOCA: la testuz se hunde contra lo que haya, el golpe lo levanta de manos, cae de rodillas y se queda con la cabeza colgando; al final se la sacude. `dura`: lo que dura aturdido.
static func jabali_choca(t: float, dura: float) -> Dictionary:
	var s: float = maxf(dura - 0.5, 0.7)        # empieza a recuperarse
	var mece: float = curva(t, [[0.5, 0.0], [0.7, 1.0], [s, 1.0], [s + 0.15, 0.0]])
	var sacude: float = sin(TAU * 4.5 * (t - s)) * curva(t, [[s, 0.0], [s + 0.08, 1.0], [dura - 0.18, 1.0], [dura, 0.0]])
	return {"avanza": curva(t, [[0.0, 0.06], [0.05, 0.12], [0.20, -0.16], [0.42, -0.05], [s, -0.05], [dura, 0.0]]),
		"sube": curva(t, [[0.0, -0.05], [0.05, -0.08], [0.18, 0.06], [0.38, -0.22], [0.48, -0.16], [s, -0.17], [dura, 0.0]]),
		"cabeceo": curva(t, [[0.0, 6.0], [0.05, 12.0], [0.20, -17.0], [0.38, 15.0], [0.50, 9.0], [s, 10.0], [dura, 0.0]]),
		"cabeza": curva(t, [[0.0, 38.0], [0.05, 52.0], [0.20, -30.0], [0.40, 26.0], [0.55, 14.0], [s, 16.0], [dura, 0.0]]),
		"balanceo": 5.0 * sin(TAU * 0.8 * t) * mece, "giro": 9.0 * sin(TAU * 0.8 * t + 0.9) * mece + 20.0 * sacude, "ladeo": 10.0 * sin(TAU * 0.8 * t) * mece + 16.0 * sacude,
		"abre": curva(t, [[0.2, 0.0], [0.38, 0.07], [s, 0.07], [dura, 0.0]]), "orejas": curva(t, [[0.0, 50.0], [0.4, 25.0], [s, 25.0], [dura, 0.0]])}


# ---------------------------------------------------------------------------------------------------------------------
#  EL LOBERNO (LobernoSalto)
# ---------------------------------------------------------------------------------------------------------------------

const JADEOS_S: float = 2.6                 ## jadeos por segundo

## VENDIDO tras el salto: las manos se comen el golpe, el cuerpo sigue adelante, y se queda jadeando con la cabeza colgando; al final se sacude y se levanta. `dura`: lo que dura vendido.
static func loberno_cae(t: float, dura: float) -> Dictionary:
	var s: float = maxf(dura - 0.32, 0.5)       # empieza a levantarse
	var jadeo: float = sin(TAU * JADEOS_S * t) * curva(t, [[0.30, 0.0], [0.45, 1.0], [s, 1.0], [s + 0.12, 0.0]])
	var sacude: float = sin(TAU * 6.0 * (t - s)) * curva(t, [[s - 0.02, 0.0], [s + 0.05, 1.0], [dura - 0.10, 1.0], [dura, 0.0]])
	return {"avanza": curva(t, [[0.0, 0.0], [0.09, 0.16], [0.30, 0.02], [s, 0.0], [dura, 0.0]]),
		"sube": curva(t, [[0.0, 0.0], [0.09, -0.30], [0.30, -0.16], [s, -0.18], [dura, 0.0]]) + 0.025 * jadeo,
		"cabeceo": curva(t, [[0.0, 0.0], [0.08, 17.0], [0.28, 3.0], [0.42, 7.0], [s, 7.0], [dura, 0.0]]) + 1.5 * jadeo,
		"cabeza": curva(t, [[0.0, 0.0], [0.09, 26.0], [0.28, 14.0], [0.45, 34.0], [s, 32.0], [dura, 0.0]]) - 8.0 * jadeo,      # 29/12: 6 → 8, por el cuello del loberno nuevo (loberno_fraga)
		"manos": curva(t, [[0.0, 0.0], [0.07, 0.16], [s, 0.12], [dura, 0.0]]), "abre": curva(t, [[0.0, 0.0], [0.08, 0.09], [s, 0.08], [dura, 0.0]]),
		"giro": 14.0 * sacude, "ladeo": 22.0 * sacude, "balanceo": 2.5 * sin(TAU * 0.9 * t) * curva(t, [[0.3, 0.0], [0.5, 1.0], [s, 1.0], [dura, 0.0]]) + 5.0 * sacude,
		"orejas": curva(t, [[0.0, 0.0], [0.1, 40.0], [s, 30.0], [dura, 0.0]])}

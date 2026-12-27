class_name AnimacionesChamanDruida
extends RefCounted

## ANIMACIONES CLAVE DEL CHAMÁN (apoyo) Y DEL DRUIDA (veneno), que comparten modelo y esqueleto (27/12/2026). Hermano de AnimacionesChaman: usa su rig
## (cinemática directa + IK de dos huesos) y se genera igual, a 30 fps. Referencias: docs/conceptos/chaman_druida/lamina_*.png (una viñeta por clip).
## Ejes del modelo: Y arriba, +Z delante, +X la IZQUIERDA del goblin. El bastón va SIEMPRE en la derecha.
##
## CHAMÁN: acechar (bucle) · ritual_roto · huir (bucle, sobre Running) · trazar_bajo (alternativa de `trazar`) · clavar_dos_manos (alternativa de `clavar`).
## DRUIDA: asomar (bucle) · lanzar_alto · disparar · retirada (bucle, sobre Walking) · correr_agachado (bucle, sobre Running).
##
## Una POSE es un Dictionary de números y Vector3 (se mezclan entre claves):
##   "rel"    palma derecha respecto al HOMBRO derecho ya colocado ·  o "palma" (absoluta, el bastón plantado no se mueve con el cuerpo)
##   "el"/"dx" elevación del bastón en el plano de delante (90 vertical, >90 el orbe hacia atrás) y su ladeo (dx < 0: orbe hacia fuera, su derecha)
##   "incl" (tronco delante, °) · "lado" (ladeo, + hacia SU izquierda) · "giro" (torsión, + hacia su izquierda) · "cadera"
##   "cab" Vector3(cabeceo + abajo, giro + izquierda, ladeo + izquierda) · "hombros" · "clav_d"/"clav_i" (clavícula adelantada, °)
##   mano izquierda: "izq" (≥ 0: agarra el bastón a esa distancia de la punta) | "brazo"/"antebrazo" (libre, °) | "mano" (su muñeca a un punto)
##   "pie_d"/"pie_i" (desplazamiento del pie) · "polo_d"/"polo_i" (hacia dónde va el codo)

## --- Duraciones e instantes clave (s) ---
const DUR_ACECHAR: float = 2.4              ## 27/12/2026
const INSTANTE_ACECHAR: float = 0.6         ## 27/12/2026: asomado a su izquierda
const DUR_RITUAL_ROTO: float = 0.8          ## 27/12/2026
const INSTANTE_RITUAL_ROTO: float = 0.3     ## 27/12/2026: máximo del retroceso (viñeta 5)
const T_RITUAL_PASO: float = 0.13            ## 27/12/2026: el bastón pasa por delante y por fuera
const DUR_HUIR: float = 0.6                 ## 27/12/2026: el ciclo del «Running» (la prueba lo compara con el clip base)
const INSTANTE_HUIR: float = 0.3            ## 27/12/2026: mirando atrás
const DUR_ASOMAR: float = 2.6               ## 27/12/2026
const INSTANTE_ASOMAR: float = 1.1          ## 27/12/2026: asomado y quieto
const DUR_LANZAR_ALTO: float = 1.2          ## 27/12/2026
const INSTANTE_LANZAR_ALTO: float = 0.6     ## 27/12/2026: suelta
const DUR_DISPARAR: float = 0.9             ## 27/12/2026
const INSTANTE_DISPARAR: float = 0.4        ## 27/12/2026: suelta
const DUR_RETIRADA: float = 1.0             ## 27/12/2026: el ciclo del «Walking»
const INSTANTE_RETIRADA: float = 0.5        ## 27/12/2026
const DUR_CORRER_AGACHADO: float = 0.6      ## 27/12/2026: el ciclo del «Running»
const INSTANTE_CORRER_AGACHADO: float = 0.3 ## 27/12/2026
const INSTANTE_TRAZAR_BAJO: float = 1.25    ## 27/12/2026
const ROLES: Array = ["acechar", "ritual_roto", "huir", "asomar", "lanzar_alto", "disparar", "retirada", "correr_agachado", "trazar_bajo", "clavar_dos_manos"]
const EN_BUCLE: Array = ["acechar", "huir", "asomar", "retirada", "correr_agachado", "trazar_bajo"]

## 27/12/2026: AGARRE POR CLIP: distancia desde la punta a la que va la mano derecha (lo que no está aquí, Equipo3D.BASTON_CHAMAN_AGARRE = 0,60). Las viñetas cogen el palo más abajo.
const AGARRE_CLIP: Dictionary = {"trazar_bajo": 0.44, "huir": 0.30, "asomar": 0.45, "retirada": 0.42, "correr_agachado": 0.34,
	"ritual_roto": 0.48, "lanzar_alto": 0.45, "clavar_dos_manos": 0.48}


static func agarre_de(rol: String) -> float:
	return float(AGARRE_CLIP.get(rol, Equipo3D.BASTON_CHAMAN_AGARRE))


## 27/12/2026: el coordinador pedía el orbe HACIA ATRÁS en `huir` y `retirada`; las láminas (viñetas 6) lo dibujan DELANTE, en el sentido de la marcha. Manda el dibujo;
## con true se cambia a la otra versión.
const ORBE_ATRAS_EN_HUIDA: bool = false

const PALMA_HOMBRO_MIN: float = 0.105         ## 27/12/2026
const PALMA_HOMBRO_MAX: float = 0.172         ## 27/12/2026: a brazo recto el codo da tirones
const SUAVE_MAX: float = 21.0                  ## ° por fotograma a partir de los cuales se suaviza el brazo
const BRAZOS: Array = ["RightShoulder", "RightArm", "RightForeArm", "RightHand", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand"]
const SUELO_PUNTA: float = 0.004              ## 27/12/2026: altura mínima de la punta del bastón
const CODO_ATRAS: Vector3 = Vector3(-0.55, -0.35, -0.75)   ## 27/12/2026: codo derecho atrás y afuera (lanzar, disparar): hacia fuera quedaba en la línea del brazo y saltaba
const REPARTO: Array = [0.1, 0.3, 0.3, 0.3]     ## ladeo y torsión entre Hips, Spine, Spine1, Spine2
const CADENA_IZQ: Array = ["LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand"]
const DE_ARRIBA: Array = ["Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]


## Los clips generados ({rol: Animation}). `base` = los clips ya traducidos (ClipsFamilia) de los que salen huir, retirada y correr_agachado.
static func construir(sk: Skeleton3D, prefijo: String, base: Dictionary) -> Dictionary:
	var rig := AnimacionesChaman._Rig.new(sk)
	var r: Dictionary = {}
	for rol in ["acechar", "ritual_roto", "asomar", "lanzar_alto", "disparar", "trazar_bajo", "clavar_dos_manos"]:
		r[rol] = _animar(rig, prefijo, rol)
	if base.has("Running"):
		r["huir"] = _capa(rig, prefijo, "huir", base["Running"])
		r["correr_agachado"] = _capa(rig, prefijo, "correr_agachado", base["Running"])
	if base.has("Walking"):
		r["retirada"] = _capa(rig, prefijo, "retirada", base["Walking"])
	return r


static func duracion_de(rol: String) -> float:
	match rol:
		"acechar": return DUR_ACECHAR
		"ritual_roto": return DUR_RITUAL_ROTO
		"huir": return DUR_HUIR
		"asomar": return DUR_ASOMAR
		"lanzar_alto": return DUR_LANZAR_ALTO
		"disparar": return DUR_DISPARAR
		"retirada": return DUR_RETIRADA
		"correr_agachado": return DUR_CORRER_AGACHADO
		"trazar_bajo": return AnimacionesChaman.DUR_TRAZAR
		"clavar_dos_manos": return AnimacionesChaman.DUR_CLAVAR
	return 0.0


static func instante_de(rol: String) -> float:
	match rol:
		"acechar": return INSTANTE_ACECHAR
		"ritual_roto": return INSTANTE_RITUAL_ROTO
		"huir": return INSTANTE_HUIR
		"asomar": return INSTANTE_ASOMAR
		"lanzar_alto": return INSTANTE_LANZAR_ALTO
		"disparar": return INSTANTE_DISPARAR
		"retirada": return INSTANTE_RETIRADA
		"correr_agachado": return INSTANTE_CORRER_AGACHADO
		"trazar_bajo": return INSTANTE_TRAZAR_BAJO
		"clavar_dos_manos": return AnimacionesChaman.INSTANTE_CLAVAR
	return 0.0


## ---------------------------------------------------------------------------------------------------------------------------------------
##  Claves: [t, pose, curva] (curva de llegada a esa clave: "s" suave, "l" lineal, "a" acelera, "f" frena)
## ---------------------------------------------------------------------------------------------------------------------------------------

static func _con(a: Dictionary, b: Dictionary) -> Dictionary:
	var r: Dictionary = a.duplicate()
	r.merge(b, true)
	return r


static func _entre(claves: Array, t: float) -> Dictionary:
	if t <= float(claves[0][0]):
		return claves[0][1]
	for i in range(1, claves.size()):
		if t <= float(claves[i][0]):
			var u: float = clampf((t - float(claves[i - 1][0])) / (float(claves[i][0]) - float(claves[i - 1][0])), 0.0, 1.0)
			match String(claves[i][2]):
				"s": u = u * u * (3.0 - 2.0 * u)
				"a": u = u * u * (2.0 - u)
				"f": u = 1.0 - (1.0 - u) * (1.0 - u)
			var a: Dictionary = claves[i - 1][1]
			var b: Dictionary = claves[i][1]
			var r: Dictionary = {}
			for k in a:
				var x: Variant = a[k]
				var y: Variant = b.get(k, x)
				if x is Vector3:
					r[k] = (x as Vector3).lerp(y as Vector3, u)
				else:
					r[k] = lerpf(float(x), float(y), u)
			return r
	return claves[claves.size() - 1][1]


## Pose neutra con todas las claves (lo que una pose no dice, se queda así).
static func _neutra() -> Dictionary:
	return {"el": 98.0, "dx": -0.1, "incl": 4.0, "lado": 0.0, "giro": 0.0, "cadera": Vector3(0, -0.01, -0.01), "cab": Vector3.ZERO, "hombros": 0.0, "clav_d": 0.0, "clav_i": 0.0,
		"pie_d": Vector3.ZERO, "pie_i": Vector3.ZERO, "polo_d": Vector3(-0.9, -0.4, -0.1), "polo_i": Vector3(0.8, -0.5, -0.3)}


static func _libre(x: float, z: float, fx: float = -25.0, fz: float = 0.0) -> Dictionary:
	return {"brazo": Vector3(x, 0.0, z), "antebrazo": Vector3(fx, 0.0, fz)}


## 1 · ACECHAR (viñeta 1 del chamán): detrás de los guerreros, ERGUIDO, el bastón plantado vertical a su derecha con el orbe alto; se asoma a un lado y a otro.
static func _claves_acechar() -> Array:
	var n: Dictionary = _con(_neutra(), _libre(-4.0, -17.0, -12.0, -6.0))
	n = _con(n, {"palma": Vector3(-0.18, 0.615, 0.07), "el": 102.0, "dx": -0.07, "incl": 3.0, "cadera": Vector3(0, -0.012, -0.01)})
	var izq: Dictionary = _con(n, {"lado": 15.0, "giro": 8.0, "incl": 7.0, "cab": Vector3(3, 14, 8), "cadera": Vector3(0.022, -0.025, -0.01)})
	var der: Dictionary = _con(n, {"lado": -9.0, "giro": -8.0, "incl": 7.0, "cab": Vector3(3, -14, -8), "cadera": Vector3(-0.012, -0.025, -0.01)})
	return [[0.0, n, "s"], [0.5, izq, "s"], [0.95, izq, "s"], [1.45, n, "s"], [1.8, der, "s"], [2.05, der, "s"], [DUR_ACECHAR, n, "s"]]


## 4 · ASOMAR (viñeta 1 del druida): el pilar a su IZQUIERDA; la mano izquierda apoyada en él (brazo adelantado), el cuerpo se inclina hacia el pilar y asoma la cabeza.
static func _claves_asomar() -> Array:
	var n: Dictionary = _con(_neutra(), {"palma": Vector3(-0.185, 0.45, 0.05), "el": 90.0, "dx": -0.04, "mano": Vector3(0.215, 0.5, 0.11), "polo_i": Vector3(0.3, -1.0, -0.3), "pie_i": Vector3(0.008, 0, 0.05)})
	var rec: Dictionary = _con(n, {"incl": 9.0, "lado": 6.0, "giro": -4.0, "cadera": Vector3(0.008, -0.045, -0.015), "cab": Vector3(4, -4, 10), "mano": Vector3(0.205, 0.49, 0.11)})
	var fuera: Dictionary = _con(n, {"incl": 13.0, "lado": 16.0, "giro": 6.0, "cadera": Vector3(0.022, -0.055, 0.0), "cab": Vector3(-4, 6, 20), "mano": Vector3(0.23, 0.51, 0.12)})
	return [[0.0, rec, "s"], [0.35, rec, "s"], [0.95, fuera, "s"], [1.75, fuera, "s"], [DUR_ASOMAR, rec, "s"]]


## 2 · LANZAR ALTO (viñeta 2 del druida): se encoge con el bastón atrás y abajo y lo barre arriba y adelante; al soltar, piernas abiertas (izquierda delante), tronco algo atrás,
## el brazo estirado y el bastón a 60°. Las dos manos en el bastón (la izquierda por debajo).
static func _claves_lanzar_alto() -> Array:
	var rep: Dictionary = _con(_neutra(), {"rel": Vector3(-0.085, 0.05, 0.075), "el": 114.0, "dx": -0.12, "agarra": 0.0, "brazo": Vector3(-20, 0, 8), "antebrazo": Vector3(-30, 0, 0), "polo_d": CODO_ATRAS, "giro": -10.0, "cab": Vector3(0, 10, 0),
		"rodilla_d": Vector3(-0.2, 0.0, 1.0), "rodilla_i": Vector3(0.2, 0.0, 1.0),
		"pie_d": Vector3(-0.025, 0.0, -0.08)})
	var atras: Dictionary = _con(rep, {"rel": Vector3(-0.07, -0.035, 0.0), "el": 150.0, "dx": -0.25, "agarra": 0.6, "incl": 20.0, "giro": -38.0, "cadera": Vector3(0, -0.05, -0.02),
		"cab": Vector3(-4, 34, 0), "pie_i": Vector3(0.015, 0.0, 0.11)})
	var suelta: Dictionary = _con(rep, {"rel": Vector3(-0.03, 0.115, 0.115), "el": 60.0, "dx": -0.1, "agarra": 1.0, "incl": -9.0, "giro": 24.0, "cadera": Vector3(0, -0.075, 0.06),
		"cab": Vector3(6, -14, 0), "hombros": 24.0, "lado": 10.0, "clav_d": 28.0, "clav_i": 8.0, "pie_i": Vector3(0.025, 0.0, 0.2),
		"rodilla_d": Vector3(-0.4, 0.0, 1.0), "rodilla_i": Vector3(0.3, 0.0, 1.0)})
	var sigue: Dictionary = _con(suelta, {"rel": Vector3(-0.045, 0.07, 0.135), "el": 44.0, "incl": 2.0})
	return [[0.0, rep, "s"], [0.32, atras, "s"], [INSTANTE_LANZAR_ALTO, suelta, "s"], [0.74, sigue, "f"], [0.82, sigue, "s"], [DUR_LANZAR_ALTO, rep, "s"]]


## 3 · DISPARAR (viñeta 4 del druida): zancada honda (izquierda delante y flexionada, derecha estirada atrás), bastón horizontal al frente empujado con las DOS manos.
static func _claves_disparar() -> Array:
	var rep: Dictionary = _con(_neutra(), {"rel": Vector3(-0.08, 0.0, 0.09), "el": 46.0, "dx": -0.08, "agarra": 0.0, "brazo": Vector3(-20, 0, 8), "antebrazo": Vector3(-30, 0, 0), "polo_d": CODO_ATRAS, "giro": -12.0, "cab": Vector3(0, 12, 0)})
	var carga: Dictionary = _con(rep, {"rel": Vector3(-0.075, -0.035, 0.055), "el": 22.0, "dx": -0.05, "agarra": 1.0, "incl": 12.0, "giro": -34.0, "cadera": Vector3(0, -0.055, 0.02),
		"cab": Vector3(0, 30, 0), "pie_i": Vector3(0.02, 0.035, 0.09), "pie_d": Vector3(-0.015, 0.03, -0.08), "clav_i": 14.0})
	var tira: Dictionary = _con(rep, {"rel": Vector3(-0.004, 0.012, 0.17), "el": 21.0, "dx": 0.0, "agarra": 1.0, "incl": 40.0, "giro": 30.0, "cadera": Vector3(0, -0.122, 0.07),
		"cab": Vector3(-14, -28, 0), "pie_i": Vector3(0.025, 0.0, 0.185), "pie_d": Vector3(-0.03, 0.0, -0.165), "clav_d": 30.0, "clav_i": 10.0})
	var culata: Dictionary = _con(tira, {"rel": Vector3(-0.02, -0.01, 0.14), "el": 20.0, "incl": 26.0, "cadera": Vector3(0, -0.115, 0.045)})
	return [[0.0, rep, "s"], [0.2, carga, "s"], [INSTANTE_DISPARAR, tira, "l"], [0.5, culata, "f"], [0.6, culata, "s"], [DUR_DISPARAR, rep, "s"]]


## 2 bis · RITUAL ROTO (viñeta 5 del chamán): arranca de `trazar`; el golpe le echa el tronco atrás y ladeado, los DOS brazos abiertos de par en par, el bastón fuera y arriba,
## la cabeza ladeada y encogida; paso corto atrás y acaba plantado.
static func _claves_ritual_roto() -> Array:
	var golpe: Dictionary = _con(_neutra(), {"rel": Vector3(-0.145, -0.03, 0.05), "el": 108.0, "dx": -0.5, "incl": -23.0, "lado": -22.0, "giro": 8.0,
		"cadera": Vector3(-0.02, -0.14, -0.045), "cab": Vector3(22, -6, -26), "hombros": 22.0, "brazo": Vector3(-8, 0, 20), "antebrazo": Vector3(0, 0, 8),
		"pie_d": Vector3(-0.055, 0.0, -0.075), "pie_i": Vector3(0.105, 0.0, 0.0), "polo_d": Vector3(-0.3, -1.0, -0.2)})
	var sostiene: Dictionary = _con(golpe, {"incl": -20.0, "cab": Vector3(24, -4, -30)})
	var fin: Dictionary = _con(_neutra(), {"rel": Vector3(-0.1, -0.03, 0.06), "el": 96.0, "dx": -0.04, "incl": 6.0, "cadera": Vector3(0, -0.012, -0.012),
		"brazo": Vector3(-18, 0, 6), "antebrazo": Vector3(-25, 0, 0), "pie_d": Vector3(-0.012, 0.0, -0.045), "pie_i": Vector3.ZERO})
	# A medio camino el bastón sale por delante y por fuera: en línea recta desde `trazar` el orbe atravesaba la cabeza.
	var paso: Dictionary = _con(golpe, {"rel": Vector3(-0.115, -0.015, 0.11), "el": 66.0, "dx": -0.5, "incl": 10.0, "lado": -6.0, "cadera": Vector3(0, -0.07, -0.02), "cab": Vector3(8, -4, -8),
		"pie_d": Vector3(-0.03, 0.0, -0.04), "pie_i": Vector3(0.055, 0.0, 0.0)})
	return [[0.0, paso, "s"], [T_RITUAL_PASO, paso, "s"], [INSTANTE_RITUAL_ROTO, golpe, "f"], [0.46, sostiene, "s"], [DUR_RITUAL_ROTO, fin, "s"]]


## CLAVAR A DOS MANOS (viñeta 3 del chamán): piernas abiertas y rodillas dobladas, el bastón DELANTE del centro inclinado hacia él, las dos manos una sobre otra ante el pecho.
## La punta se clava en PUNTA_CLAVAR2 (más lejos que en `clavar`: con el agarre a 0,60 de la punta, más cerca las manos quedaban a la altura de la cara). Mismo instante que `clavar`.
## `hacia` = dónde va la palma derecha (la de arriba); la izquierda se desliza por debajo.
const PUNTA_CLAVAR2: Vector3 = Vector3(0.015, 0.012, 0.185)   ## 27/12/2026: justo delante del cuerpo; el palo casi vertical (≈14°) con la cabeza fuera, a su derecha, junto al gorro


static func _claves_clavar2() -> Array:
	var base: Dictionary = _con(_neutra(), {"izq_cerca": 0.39, "clav_i": 32.0, "clav_d": 18.0, "giro": -30.0, "lado": 9.0, "cab": Vector3(6, 20, -14),
		"pie_d": Vector3(-0.075, 0.0, -0.015), "pie_i": Vector3(0.085, 0.0, 0.02), "rodilla_d": Vector3(-0.7, 0.0, 1.0), "rodilla_i": Vector3(0.7, 0.0, 1.0),
		"polo_d": Vector3(-0.9, -0.5, -0.1), "polo_i": Vector3(0.7, -0.7, 0.0)})
	var plantado: Dictionary = _con(base, {"punta": Vector3(-0.005, 0.0, 0.185), "hacia": Vector3(-0.117, 0.465, 0.175), "incl": 10.0, "cadera": Vector3(0, -0.05, 0.0)})
	var encoge: Dictionary = _con(base, {"punta": Vector3(0.005, 0.02, 0.185), "hacia": Vector3(-0.108, 0.485, 0.17), "incl": 22.0, "cadera": Vector3(0, -0.09, 0.0)})
	var alzado: Dictionary = _con(base, {"punta": Vector3(0.01, 0.06, 0.195), "hacia": Vector3(-0.103, 0.525, 0.17), "incl": 4.0, "cadera": Vector3(0, -0.04, 0.0), "cab": Vector3(-4, 6, -4)})
	var clavado: Dictionary = _con(base, {"punta": PUNTA_CLAVAR2, "hacia": Vector3(-0.1, 0.478, 0.175), "incl": 18.0, "cadera": Vector3(0, -0.095, 0.02), "cab": Vector3(12, 20, -14)})
	return [[0.0, plantado, "s"], [AnimacionesChaman.T_CLAVAR_ATRAS, encoge, "s"], [AnimacionesChaman.T_CLAVAR_ALZADO, alzado, "s"], [AnimacionesChaman.T_CLAVAR_BAJA, alzado, "s"],
		[AnimacionesChaman.INSTANTE_CLAVAR, clavado, "l"], [AnimacionesChaman.DUR_CLAVAR, clavado, "s"]]


## TRAZAR BAJO (viñeta 2 del chamán): casi a cuatro patas, con la cadera levantada y atrás, rodillas abiertas y pies atrás; la mano izquierda en el suelo, la derecha dibuja.
## La punta es la MISMA de `trazar` (misma tabla y `yaw_en`).
const BAJO_INCL: float = 190.0                  ## el lomo queda horizontal, algo más alto atrás que delante
const BAJO_CADERA: Vector3 = Vector3(0.0, -0.164, 0.05)   ## la cadera a ≈0,22 del suelo (más alta, la mano izquierda ya no llega)
const BAJO_PREF: Vector3 = Vector3(-1.0, 1.4, -0.6)   ## hacia dónde sale la mano del hombro: fuera y arriba; el palo queda a 38–50° de la vertical, subiendo atrás y a su derecha
const BAJO_RADIO: float = 0.154                  ## del hombro a la palma, como mucho
const BAJO_POLO: Vector3 = Vector3(-0.8, 0.5, -0.3)


## La palma para un bastón con la punta en `punta`: está a `largo` (el agarre) de la punta y a `radio` del hombro (el corte de las dos esferas, un círculo); de él, el punto más
## hacia `pref`. Continuo y siempre al alcance del brazo, sin buscar.
static func _en_circulo(hombro: Vector3, punta: Vector3, radio: float, pref: Vector3, largo: float) -> Vector3:
	var eje: Vector3 = punta - hombro
	var l: float = eje.length()
	eje /= l
	var a: float = clampf((radio * radio - largo * largo + l * l) / (2.0 * l), -radio, radio)
	var lado: Vector3 = pref - eje * pref.dot(eje)
	return hombro + eje * a + lado.normalized() * sqrt(radio * radio - a * a)


static func _pose_trazar_bajo(rig: AnimacionesChaman._Rig, t: float) -> Dictionary:
	var punta: Vector3 = AnimacionesChaman.punta_pedida(t / AnimacionesChaman.DUR_TRAZAR)
	var p: Dictionary = _con(_neutra(), {"incl": BAJO_INCL, "cadera": BAJO_CADERA, "cab": Vector3(-60, 8, -4), "giro": -20.0, "lado": 20.0, "mano": Vector3(0.096, 0.055, 0.205),
		"pie_d": Vector3(-0.07, 0.0, -0.12), "pie_i": Vector3(0.08, 0.0, -0.1), "rodilla_d": Vector3(-1.0, 0.0, 0.3), "rodilla_i": Vector3(1.0, 0.0, 0.3),
		"polo_d": BAJO_POLO, "polo_i": Vector3(0.9, 0.3, -0.2), "clav_d": 20.0, "clav_i": 20.0})
	p["punta"] = punta
	var hombro: Vector3 = _hombro(rig, p)
	var largo: float = agarre_de("trazar_bajo")
	var pref: Vector3 = BAJO_PREF
	var radio: float = BAJO_RADIO
	for vuelta in 4:
		p["hacia"] = _en_circulo(hombro, punta, radio, pref, largo)
		p["agarre"] = largo
		var corta: float = float((rig.resolver(estado(rig, p))[3] as Dictionary)["res_d"])
		radio -= maxf(corta - 0.009, 0.0)       # si el brazo no llega, la mano se arrima al hombro (la punta sigue en el dibujo de la runa)
	return p


static func _estado_pose(rig: AnimacionesChaman._Rig, rol: String, t: float) -> Dictionary:
	var p: Dictionary = _pose_de(rig, rol, t).duplicate()
	p["agarre"] = agarre_de(rol)
	return p


static func _pose_de(rig: AnimacionesChaman._Rig, rol: String, t: float) -> Dictionary:
	match rol:
		"acechar": return _entre(_claves_acechar(), t)
		"asomar": return _entre(_claves_asomar(), t)
		"lanzar_alto": return _entre(_claves_lanzar_alto(), t)
		"disparar": return _entre(_claves_disparar(), t)
		"ritual_roto": return _entre(_claves_ritual_roto(), t)
		"clavar_dos_manos":
			var p: Dictionary = _entre(_claves_clavar2(), t).duplicate()
			if t > AnimacionesChaman.INSTANTE_CLAVAR:
				var dt: float = t - AnimacionesChaman.INSTANTE_CLAVAR
				var env: float = exp(-dt * 10.0)
				p["incl"] = float(p["incl"]) + 3.0 * sin(TAU * 8.0 * dt) * env
			return p
		"trazar_bajo": return _pose_trazar_bajo(rig, t)
	return _neutra()


## ---------------------------------------------------------------------------------------------------------------------------------------
##  De la pose al esqueleto
## ---------------------------------------------------------------------------------------------------------------------------------------

## Lo que el rig necesita del cuerpo (sin el bastón).
static func _cuerpo(p: Dictionary) -> Dictionary:
	var extra: Dictionary = {}
	var lado: float = float(p.get("lado", 0.0))
	var giro: float = float(p.get("giro", 0.0))
	var huesos: Array = ["Hips", "Spine", "Spine1", "Spine2"]
	for i in 4:
		extra[huesos[i]] = Vector3(0.0, giro * float(REPARTO[i]), -lado * float(REPARTO[i]))
	extra["Spine2"] = (extra["Spine2"] as Vector3) + Vector3(0.0, float(p.get("giro_alto", 0.0)), 0.0)
	var cab: Vector3 = p.get("cab", Vector3.ZERO)
	extra["Neck"] = Vector3(cab.x * 0.4, cab.y * 0.4, -cab.z * 0.4)
	extra["Head"] = Vector3(cab.x * 0.6, cab.y * 0.6, -cab.z * 0.6)
	if p.has("base"):      # en las capas la cadera es la del clip base: su parte de la inclinación va a la columna
		extra["Spine"] = (extra["Spine"] as Vector3) + Vector3(float(p.get("incl", 0.0)) * float(AnimacionesChaman.REPARTO_INCL[0]), 0, 0)
	var puno: float = float(p.get("puno", 0.0))
	if puno > 0.0:
		for dedo in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
			for falange in ["1", "2", "3"]:
				extra["LeftHand" + String(dedo) + falange] = Vector3(0.0, 0.0, -55.0 * puno)
	var h: float = float(p.get("hombros", 0.0))
	extra["RightShoulder"] = Vector3(0.0, float(p.get("clav_d", 0.0)), -h * 0.0)
	extra["LeftShoulder"] = Vector3(0.0, -float(p.get("clav_i", 0.0)), 0.0)
	var est: Dictionary = {"cadera": p.get("cadera", Vector3.ZERO), "incl": float(p.get("incl", 0.0)), "hombros": h, "extra": extra,
		"pie_d": p.get("pie_d", Vector3.ZERO), "pie_i": p.get("pie_i", Vector3.ZERO), "sin_torsion": true}
	for k in ["rodilla_d", "rodilla_i", "polo_d", "polo_i", "base", "pie_giro_d", "pie_giro_i"]:
		if p.has(k):
			est[k] = p[k]
	if p.has("mano"):
		est["mano_i"] = p["mano"]
		est["izq"] = -1.0
	elif p.has("brazo"):
		est["izq"] = -1.0
		est["izq_brazo"] = p["brazo"]
		est["izq_antebrazo"] = p["antebrazo"]
	else:
		est["izq"] = float(p.get("izq", -1.0))
	return est


static func _hombro(rig: AnimacionesChaman._Rig, p: Dictionary) -> Vector3:
	var est: Dictionary = _cuerpo(p)
	est["punta"] = Vector3(-0.15, 0.0, 0.15)
	est["d"] = Vector3.UP
	return (rig.resolver(est)[1] as Array)[rig.ix["RightArm"]]


## El estado completo de una pose (cuerpo y bastón).
static func estado(rig: AnimacionesChaman._Rig, p: Dictionary) -> Dictionary:
	var est: Dictionary = _cuerpo(p)
	var d: Vector3
	var palma: Vector3
	var agarre: float = float(p.get("agarre", Equipo3D.BASTON_CHAMAN_AGARRE))
	est["agarre"] = agarre
	if p.has("hacia"):
		d = ((p["hacia"] as Vector3) - (p["punta"] as Vector3)).normalized()
		palma = (p["punta"] as Vector3) + d * agarre
	else:
		var el: float = deg_to_rad(float(p["el"]))
		var dx: float = float(p["dx"])
		var k: float = sqrt(maxf(1.0 - dx * dx, 0.0))
		d = Vector3(dx, sin(el) * k, cos(el) * k).normalized()
		var hombro: Vector3 = _hombro(rig, p)
		palma = p["palma"] if p.has("palma") else hombro + (p["rel"] as Vector3)
		# Ni pegada al hombro: con el brazo plegado del todo (mide 0,157) el codo da la vuelta de un fotograma a otro.
		var lejos: float = palma.distance_to(hombro)
		var cerca: float = float(p.get("palma_min", PALMA_HOMBRO_MIN))      # 27/12/2026: `correr_agachado` lleva el palo pegado al cuerpo
		if lejos < cerca or lejos > PALMA_HOMBRO_MAX:
			palma = hombro + (palma - hombro).normalized() * clampf(lejos, cerca, PALMA_HOMBRO_MAX)
	# La punta nunca bajo el suelo: si el palo pide la mano más alta de lo que dice la pose (está casi vertical), la mano sube. Continuo, sin vuelcos.
	if not p.has("hacia"):
		palma.y = maxf(palma.y, d.y * agarre + SUELO_PUNTA)
	est["punta"] = palma - d * agarre
	est["d"] = d
	# La izquierda sobre el palo, en el punto que le queda más cerca del hombro (se desliza; por debajo de la derecha).
	if p.has("izq_cerca"):
		var hombro_i: Vector3 = (rig.resolver(est)[1] as Array)[rig.ix["LeftArm"]]
		est["izq"] = clampf((hombro_i - (est["punta"] as Vector3)).dot(d), 0.22, float(p["izq_cerca"]))
	return est


## `ritual_roto` se interpola entre POSES YA RESUELTAS (rotaciones): el primer fotograma de `trazar` tal cual, el golpe, lo que aguanta y el final. Así no hay vuelcos de codo por el camino.
static func _fotograma_ritual(rig: AnimacionesChaman._Rig, t: float) -> Array:
	var est0: Dictionary = AnimacionesChaman._estado_trazar(0.0)
	var claves: Array = [[0.0, [rig.resolver(est0), est0]]]
	for c in [T_RITUAL_PASO, INSTANTE_RITUAL_ROTO, 0.46, DUR_RITUAL_ROTO]:
		claves.append([c, fotograma(rig, "ritual_roto", c)])
	var i: int = 1
	while i < claves.size() - 1 and t > float(claves[i][0]):
		i += 1
	var u: float = clampf((t - float(claves[i - 1][0])) / (float(claves[i][0]) - float(claves[i - 1][0])), 0.0, 1.0)
	u = u if i == 1 else (1.0 - (1.0 - u) * (1.0 - u) if i == 2 else u * u * (3.0 - 2.0 * u))
	var a: Array = claves[i - 1][1]
	var b: Array = claves[i][1]
	var lq: Array = (a[0][2] as Array).duplicate()
	for h in rig.n:
		lq[h] = (a[0][2][h] as Quaternion).slerp(b[0][2][h], u)
	var cadera: Vector3 = (a[1]["cadera"] as Vector3).lerp(b[1]["cadera"], u)
	cadera.y += 0.018 * sin(PI * t / INSTANTE_RITUAL_ROTO) if t < INSTANTE_RITUAL_ROTO else 0.0        # el saltito del paso atrás
	return [[null, null, lq], {"cadera": cadera}]


## Rotaciones locales de un fotograma. `ritual_roto` mezcla el brazo izquierdo desde el de `trazar` (agarrado) hasta suelto, que son dos maneras de resolverlo.
static func fotograma(rig: AnimacionesChaman._Rig, rol: String, t: float) -> Array:
	var p: Dictionary = _estado_pose(rig, rol, t)
	var est: Dictionary = estado(rig, p)
	var r: Array = rig.resolver(est)
	var w: float = -1.0
	if rol == "ritual_roto":
		w = 1.0 - clampf(t / INSTANTE_RITUAL_ROTO, 0.0, 1.0)     # empieza agarrando, como `trazar`, y se abre
	elif p.has("agarra"):
		w = clampf(float(p["agarra"]), 0.0, 1.0)
	if w >= 0.0:
		# La muñeca izquierda va de donde la deja el brazo suelto a su sitio en el palo; siempre por la misma cinemática, para que no dé la vuelta.
		var mi: int = rig.ix["LeftHand"]
		var suelta: Vector3 = (r[1] as Array)[mi]
		var en_palo: Dictionary = est.duplicate()
		if rol == "ritual_roto":
			en_palo["izq"] = AnimacionesChaman.AGARRE_IZQ
		else:
			var hombro_i: Vector3 = (r[1] as Array)[rig.ix["LeftArm"]]
			en_palo["izq"] = clampf((hombro_i - (est["punta"] as Vector3)).dot(est["d"]), 0.22, 0.5)
		en_palo["polo_i"] = AnimacionesChaman.POLO_CODO_I
		var agarrada: Vector3 = (rig.resolver(en_palo)[1] as Array)[mi]
		var final: Dictionary = est.duplicate()
		# Alrededor del hombro (dirección y distancia por separado): en línea recta la muñeca pasaba pegada al hombro y el codo daba la vuelta.
		var h_i: Vector3 = (r[1] as Array)[rig.ix["LeftArm"]]
		var va: Vector3 = suelta - h_i
		var vb: Vector3 = agarrada - h_i
		var na: Vector3 = va.normalized()
		var nb: Vector3 = vb.normalized()
		var dir: Vector3 = na.slerp(nb, w)
		if na.angle_to(nb) > PI * 0.6:
			# de un lado al otro, por delante del pecho (en línea recta pasaba por encima de la cabeza)
			var delante := Vector3(0.0, -0.25, 1.0).normalized()
			dir = na.slerp(delante, w * 2.0) if w < 0.5 else delante.slerp(nb, w * 2.0 - 1.0)
		final["mano_i"] = h_i + dir * maxf(lerpf(va.length(), vb.length(), w), 0.085)
		final["polo_i"] = Vector3(0.5, -0.8, 0.0).lerp(AnimacionesChaman.POLO_CODO_I, w)
		final["izq"] = -1.0
		r = rig.resolver(final)
	return [r, est]


static func _animar(rig: AnimacionesChaman._Rig, prefijo: String, rol: String) -> Animation:
	var dur: float = duracion_de(rol)
	var bucle: bool = EN_BUCLE.has(rol)
	var an := Animation.new()
	an.length = dur
	an.loop_mode = Animation.LOOP_LINEAR if bucle else Animation.LOOP_NONE
	var pistas: Array[int] = []
	for i in rig.n:
		var pi: int = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(pi, NodePath(prefijo + rig.sk.get_bone_name(i)))
		pistas.append(pi)
	var raiz: int = rig.ix["Hips"]
	var pc: int = an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(pc, NodePath(prefijo + rig.sk.get_bone_name(raiz)))
	var nf: int = int(round(dur * AnimacionesChaman.FPS))
	var todos: Array = []
	var caderas: Array = []
	for k in range(nf + 1):
		var t: float = 0.0 if (bucle and k == nf) else dur * float(k) / float(nf)
		var f: Array = _fotograma_ritual(rig, t) if rol == "ritual_roto" else fotograma(rig, rol, t)
		todos.append((f[0][2] as Array).duplicate())
		caderas.append((f[1] as Dictionary)["cadera"])
	for vuelta in (0 if rol == "trazar_bajo" else 3):   # en trazar_bajo suavizar sacaría la punta del dibujo de la runa
		_suavizar(rig, todos, bucle, int(round(instante_de(rol) / dur * float(nf))), BRAZOS, SUAVE_MAX)
		_sobre_el_suelo(rig, todos, caderas, agarre_de(rol))
	var previo: Array = []
	previo.resize(rig.n)
	for k in range(nf + 1):
		var t: float = dur * float(k) / float(nf)
		for i in rig.n:
			var q: Quaternion = todos[k][i]
			if previo[i] != null and (previo[i] as Quaternion).dot(q) < 0.0:
				q = -q
			previo[i] = q
			an.rotation_track_insert_key(pistas[i], t, q)
		an.position_track_insert_key(pc, t, rig.rest_l[raiz].origin + (caderas[k] as Vector3))
	return an


## Sin tirones: donde un hueso de los brazos gira más de SUAVE_MAX de un fotograma al siguiente (el codo pasando cerca del hombro), ese fotograma se reparte entre sus
## vecinos. No toca los extremos del clip ni el instante clave.
static func _suavizar(rig: AnimacionesChaman._Rig, todos: Array, bucle: bool, fijo: int, huesos: Array, tope: float) -> void:
	var n: int = todos.size() - 1
	for nombre in huesos:
		if not rig.ix.has(nombre):
			continue
		var i: int = rig.ix[nombre]
		for vuelta in 200:
			var cambios: int = 0
			for k in range(0 if bucle else 1, n):
				if k == fijo:
					continue
				var a: Quaternion = todos[(k - 1 + n) % n][i]
				var b: Quaternion = todos[k + 1][i]
				var q: Quaternion = todos[k][i]
				if rad_to_deg(maxf(a.angle_to(q), q.angle_to(b))) > tope:
					todos[k][i] = q.slerp(a.slerp(b, 0.5), 0.6)
					cambios += 1
			if bucle:
				todos[n][i] = todos[0][i]
			if cambios == 0:
				break


## Tras suavizar, la punta puede haber quedado por debajo del suelo: se levanta girando SOLO la muñeca derecha alrededor de la mano.
static func _sobre_el_suelo(rig: AnimacionesChaman._Rig, todos: Array, caderas: Array, agarre: float) -> void:
	var pos_b := Vector3(Equipo3D.BASTON_CHAMAN_POS.x, Equipo3D.BASTON_CHAMAN_POS.y, -agarre)
	var h: int = rig.ix["RightHand"]
	for k in todos.size():
		var gb: Array[Basis] = []
		var go: Array[Vector3] = []
		gb.resize(rig.n)
		go.resize(rig.n)
		for i in rig.orden:
			var padre: int = rig.padre[i]
			var pg: Basis = Basis.IDENTITY if padre < 0 else gb[padre]
			var po: Vector3 = Vector3.ZERO if padre < 0 else go[padre]
			go[i] = po + pg * (rig.rest_l[i].origin + ((caderas[k] as Vector3) if padre < 0 else Vector3.ZERO))
			gb[i] = pg * Basis(todos[k][i] as Quaternion)
		var b: Basis = gb[h]
		for vuelta in 40:
			if (go[h] + b * pos_b).y >= SUELO_PUNTA:
				break
			var eje: Vector3 = (b * Vector3(0, 0, 1)).cross(Vector3.UP)
			if eje.length() < 0.001:
				break
			# tumbar el palo sube la punta: la dirección del palo gira hacia la horizontal
			b = Basis(eje.normalized(), deg_to_rad(-2.0)) * b
		todos[k][h] = (gb[rig.padre[h]].inverse() * b).get_rotation_quaternion()


## ---------------------------------------------------------------------------------------------------------------------------------------
##  Capas sobre Running / Walking: cadera y piernas las del clip base; columna, cabeza y brazos, de aquí.
## ---------------------------------------------------------------------------------------------------------------------------------------

## La pose de la capa a la fracción `u` del ciclo (0..1).
static func _pose_capa(rol: String, u: float) -> Dictionary:
	var s: float = sin(TAU * u)
	var s2: float = sin(TAU * 2.0 * u)
	var mira: float = 0.5 - 0.5 * cos(TAU * u)        # 0 → 1 → 0 en el ciclo
	match rol:
		"huir":      # viñeta 6 del chamán: tronco volcado ~30°, bastón casi vertical por delante a la derecha con el orbe sobre la cabeza, brazo libre atrás con el puño cerrado
			var p: Dictionary = _con(_neutra(), {"incl": 34.0, "rel": Vector3(-0.09, 0.0 + 0.008 * s2, 0.135), "el": 64.0, "dx": -0.12, "lado": 3.0 * s, "giro": 6.0 * s,
				"cab": Vector3(-16, -52.0 - 16.0 * mira, -6), "brazo": Vector3(38.0 + 22.0 * s, 0, 8.0), "antebrazo": Vector3(-45.0, 0, 0), "puno": 1.0})
			if ORBE_ATRAS_EN_HUIDA:
				p = _con(p, {"el": 150.0, "rel": Vector3(-0.085, 0.03, 0.08)})
			return p
		"correr_agachado":   # viñeta 5 del druida: corre con el tronco vuelto a su derecha y la cabeza más: mira por encima del hombro a quien le sigue; el palo vertical, pegado, a su espalda
			return _con(_neutra(), {"incl": 15.0, "rel": Vector3(0.012, -0.02 + 0.006 * s2, -0.045), "palma_min": 0.07, "el": 90.0, "dx": -0.06, "giro": -44.0 + 4.0 * s,
				"polo_d": Vector3(-0.8, -0.6, 0.1), "clav_i": 16.0, "cab": Vector3(-4, -36.0 - 6.0 * mira, -4), "mano": Vector3(0.1 + 0.01 * s, 0.35 + 0.015 * s, 0.17 + 0.045 * s), "puno": 0.7})
		"retirada":          # viñeta 6 del druida: muy encorvado, bastón bajo y horizontal a dos manos con el orbe a la altura de las rodillas, cabeza girada mirando atrás
			# las DOS manos en el palo, la izquierda MÁS cerca del orbe (izq > agarre de la derecha)
			var q: Dictionary = _con(_neutra(), {"incl": 88.0, "rel": Vector3(0.03, -0.155 + 0.006 * s2, 0.09), "el": -8.0, "dx": 0.5, "izq": 0.49, "giro": -26.0 + 3.0 * s, "giro_alto": 16.0,
				"clav_i": 40.0, "clav_d": 6.0, "lado": 2.0 * s, "cab": Vector3(-46, 82.0 + 8.0 * mira, 12), "polo_i": Vector3(0.8, -0.3, -0.2)})
			if ORBE_ATRAS_EN_HUIDA:
				q = _con(q, {"el": 196.0, "dx": -0.35})
			return q
	return _neutra()


const PIERNAS: Array = ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
## 27/12/2026: Running y Walking no repiten el primer fotograma al final: el ciclo tiene UN fotograma más que lo que dura el clip (por eso al dar la vuelta saltan 31,7° y 15,2°).
## En las copias ese ciclo completo se reparte en la misma duración (van un 6 % y un 3 % más deprisa) y cierra exacto.
const SUAVE_PIERNAS: float = 24.0             ## 27/12/2026: ° por fotograma (Running trae un salto de 39° en el pie derecho)
const AGACHE_RETIRADA: float = 0.12           ## 27/12/2026: la cadera baja esta fracción de su altura y las piernas se vuelven a resolver sobre los pies del Walking


## La mitad de abajo del clip base para las copias: cadera, dedos del pie y los PIES (posición y orientación) de cada fotograma, con el ciclo completo (los nf+1 fotogramas del base)
## remuestreado en nf pasos, de modo que el último es el primero. Las piernas se vuelven a resolver por IK sobre esos pies.
static func abajo_arreglado(rig: AnimacionesChaman._Rig, base: Animation) -> Array:
	var nf: int = int(round(base.length * AnimacionesChaman.FPS))
	var huesos: Array = [rig.ix["Hips"], rig.ix["LeftToeBase"], rig.ix["RightToeBase"]]
	var pies: Array = [rig.ix["LeftFoot"], rig.ix["RightFoot"]]
	var pos: int = -1
	var rot: Dictionary = {}
	for k in base.get_track_count():
		var b: int = rig.sk.find_bone(String(base.track_get_path(k)).get_slice(":", 1))
		if b < 0:
			continue
		if base.track_get_type(k) == Animation.TYPE_ROTATION_3D:
			rot[b] = k
		elif base.track_get_type(k) == Animation.TYPE_POSITION_3D and b == rig.ix["Hips"]:
			pos = k
	var crudo: Array = []
	for k in range(nf + 1):
		var t: float = base.length * float(k) / float(nf)
		var fk: Array = rig.fk_clip(base, t)
		var d: Dictionary = {"cadera": (base.position_track_interpolate(pos, t) as Vector3) if pos >= 0 else rig.rest_l[rig.ix["Hips"]].origin, "q": {}, "pie": {}, "giro": {}}
		for i in huesos:
			d["q"][i] = base.rotation_track_interpolate(rot[i], t) if rot.has(i) else rig.rest_l[i].basis.get_rotation_quaternion()
		for i in pies:
			d["pie"][i] = fk[1][i]
			d["giro"][i] = (fk[0][i] as Basis).get_rotation_quaternion()
		crudo.append(d)
	var f: Array = []
	for k in range(nf + 1):
		var s: float = float(k) * float(nf + 1) / float(nf)
		var u: float = s - floorf(s)
		var a: Dictionary = crudo[int(floorf(s)) % (nf + 1)]
		var b2: Dictionary = crudo[(int(floorf(s)) + 1) % (nf + 1)]
		var d2: Dictionary = {"cadera": (a["cadera"] as Vector3).lerp(b2["cadera"], u), "q": {}, "pie": {}, "giro": {}}
		for i in huesos:
			d2["q"][i] = (a["q"][i] as Quaternion).slerp(b2["q"][i], u)
		for i in pies:
			d2["pie"][i] = (a["pie"][i] as Vector3).lerp(b2["pie"][i], u)
			d2["giro"][i] = (a["giro"][i] as Quaternion).slerp(b2["giro"][i], u)
		f.append(d2)
	return f


static func _capa(rig: AnimacionesChaman._Rig, prefijo: String, rol: String, base: Animation) -> Animation:
	var an: Animation = base.duplicate(true) as Animation
	an.loop_mode = Animation.LOOP_LINEAR
	var dur: float = base.length
	for k in range(an.get_track_count() - 1, -1, -1):
		var b2: int = rig.sk.find_bone(String(an.track_get_path(k)).get_slice(":", 1))
		if b2 < 0:
			continue
		if an.track_get_type(k) == Animation.TYPE_ROTATION_3D or (an.track_get_type(k) == Animation.TYPE_POSITION_3D and b2 == rig.ix["Hips"]):
			an.remove_track(k)
	var pistas: Array = []
	for i in rig.n:
		var pi: int = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(pi, NodePath(prefijo + rig.sk.get_bone_name(i)))
		pistas.append(pi)
	var pc: int = an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(pc, NodePath(prefijo + rig.sk.get_bone_name(rig.ix["Hips"])))
	var abajo: Array = abajo_arreglado(rig, base)
	var nf: int = int(round(dur * AnimacionesChaman.FPS))
	var todos: Array = []
	var caderas: Array = []
	for k in range(nf + 1):
		var f: Array = _fotograma_capa(rig, rol, k % nf, nf, abajo)
		todos.append((f[0][2] as Array).duplicate())
		caderas.append((f[1] as Dictionary)["cadera"])
	_suavizar(rig, todos, true, -1, BRAZOS, SUAVE_MAX)
	_suavizar(rig, todos, true, -1, PIERNAS, SUAVE_PIERNAS)
	var previo: Array = []
	previo.resize(rig.n)
	for k in range(nf + 1):
		var t: float = dur * float(k) / float(nf)
		for i in rig.n:
			var q: Quaternion = todos[k][i]
			if previo[i] != null and (previo[i] as Quaternion).dot(q) < 0.0:
				q = -q
			previo[i] = q
			an.rotation_track_insert_key(pistas[i], t, q)
		an.position_track_insert_key(pc, t, rig.rest_l[rig.ix["Hips"]].origin + (caderas[k] as Vector3))
	return an


static func _fotograma_capa(rig: AnimacionesChaman._Rig, rol: String, k: int, nf: int, abajo: Array) -> Array:
	var p: Dictionary = _pose_capa(rol, float(k) / float(nf))
	p["agarre"] = agarre_de(rol)
	var d: Dictionary = abajo[k]
	var cadera: Vector3 = (d["cadera"] as Vector3) - rig.rest_l[rig.ix["Hips"]].origin
	if rol == "retirada":
		cadera.y -= AGACHE_RETIRADA * rig.rest_go[rig.ix["Hips"]].y
		p["rodilla_d"] = Vector3(-0.35, 0.0, 1.0)
		p["rodilla_i"] = Vector3(0.35, 0.0, 1.0)
	for lado in [["Left", "i"], ["Right", "d"]]:
		var pie: int = rig.ix[String(lado[0]) + "Foot"]
		p["pie_" + String(lado[1])] = (d["pie"][pie] as Vector3) - rig.rest_go[pie]
		p["pie_giro_" + String(lado[1])] = Basis(d["giro"][pie] as Quaternion)
	p["base"] = (d["q"] as Dictionary).duplicate()
	p["cadera"] = cadera
	var est: Dictionary = estado(rig, p)
	return [rig.resolver(est), est]

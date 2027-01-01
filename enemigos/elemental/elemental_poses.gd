# ElementalJefe, capa 2 de 10: poses: calibración (static vars) y constructores estáticos de las poses y clips del despertar.
extends "res://enemigos/elemental/elemental_cuerpo.gd"

## Los instantes (s del guion) de las poses clave del clip único «Elem_Despertar». Entre paréntesis, el s del vídeo.
static var DESPERTAR_T: Dictionary = {
	"apoya": 0.74,        # (2,74) el puño de lado TOCA el suelo
	"vuelca": 1.32,       # (3,3) volcado hacia delante sobre ese puño, el otro brazo arriba, cabeza baja
	"reverencia": 1.82,   # (3,82) el otro puño TOCA: los dos puños en el suelo, cabeza metida, lomo arriba
	"cuatro": 2.2,        # (4,2) sube la cadera y recoge las piernas, a cuatro patas
	"agachado": 2.55,     # (4,55) pies asentados, cabeza arriba
	"respira": 3.2,       # (5,2) quieto: solo respira
	"quieto": 3.7,        # (5,7) fin de la pausa
	"encoge": 4.02,       # (6,02) anticipación: se hunde un poco
	"sube": 4.4,          # (6,4) ya derecho, brazos colgando abiertos
	"alto": 4.62,         # (6,62) lo más alto, puños arriba y abiertos, pies casi en el aire
	"hundido": 4.84,      # (6,84) pisotón (el golpe suena en GUION_T_GOLPE) y lo más hundido
	"guardia": 5.3,       # (7,3) asentado en guardia
}

## 6/12 (Pablo: «el erguirse es muy brusco… retocar el ajuste y los between»; lo mismo al incorporarse): los dos movimientos ya NO son trozos de clips de librería
## empalmados con mezclas, sino clips PROPIOS hechos de poses clave con los intermedios horneados y suavizados (PosesElemental.clip_de_claves): empiezan y acaban EXACTAMENTE en la pose
## del tramo vecino, así que no hay salto. Cada clave: [s, …]. Los intermedios del incorporarse salen de fotogramas de Stand_Up_2 (`INCORPORA_CLIP`).
static var INCORPORA_CLIP: String = "Mixamo_ElemIncorpora"

## 6/12 (Pablo, lista de cinco cambios; MS-207): los CONTACTOS se fijan con IK (PosesElemental.ik): el puño se queda clavado en el suelo mientras el cuerpo se carga encima.
## Medidas en unidades del esqueleto (1 u = 1,47 m con el jefe a 2,5 de alto; suelo en y = 0; +X su izquierda, +Z delante). Los valores son los del lado IZQUIERDO.
static var PUNO_SUELO_Y: float = 0.28             ## altura de la MUÑECA con los nudillos apoyados (el puño mide ~0,35 u)

static var INCORPORA_LADO: float = 1.0            ## 1 = apoya el puño izquierdo, -1 = el derecho

## 7/12 (revisión: «el codo sube mucho… parece que coloca el brazo detrás de la pierna»): el puño va DELANTE de la cadera, junto a la rodilla y por fuera (a la vista), y el
## codo apunta atrás y abajo (brazo que empuja), no arriba.
static var INCORPORA_PUNO: Vector2 = Vector2(0.68, 0.37)   ## (x, z) del suelo donde planta el puño

static var INCORPORA_PUNO_DIR: Vector3 = Vector3(0.1, -1.0, 0.2)    ## hacia dónde miran los nudillos

static var INCORPORA_CODO: Vector3 = Vector3(0.4, -0.3, -1.0)       ## hacia dónde apunta el codo

static var INCORPORA_LADEO: float = 12.0          ## ° que se ladea el tronco hacia el puño

static var INCORPORA_APOYA_TORSO: float = 18.0    ## ° que se vuelca hacia delante a la vez (sale del respaldo y pone el hombro sobre el puño)

static var INCORPORA_APOYA_CADERA: float = 0.05  ## u que la cadera se va hacia el puño al plantarlo

## Intermedios sacados de Stand_Up_2: [s del clip propio, s de Stand_Up_2, u que la cadera se desplaza hacia el puño, ° de ladeo]. La transferencia de peso es continua:
## asiento → puño de apoyo → los dos puños → pies. El puño de apoyo sigue clavado hasta INCORPORA_SUELTA_T; el otro puño se planta en INCORPORA_OTRO_T y ya no se mueve.
static var INCORPORA_CADERA_RECTA: bool = true   ## (sin uso desde el 7/12: la cadera la pone DESPERTAR_CADERA)

static var SUAVIZADO: float = 0.12                ## s de suavizado del paso por las poses clave (PosesElemental.clip_de_claves)

## Erguirse (vídeo 5,6-7,1; aquí 2,05 s porque en 1,5 «pasaba de agachado a casi erguido en un tramo corto»): se encoge, se ESTIRA hacia arriba con los puños por delante y
## AGUANTA arriba un instante, cae hundiéndose de más y se asienta en guardia.
static var ERGUIDO_TORSO: float = -5.0            ## ° (negativo = pecho fuera, estirado)

static var ERGUIDO_CLIP: String = "Mixamo_ElemErguirse"

static var ERGUIDO_T: float = 1.9

static var ERGUIDO_PUNO: Vector3 = Vector3(0.3, -0.04, 0.26)     ## muñeca respecto al hombro: puños arriba y delante

static var ERGUIDO_CODO: Vector3 = Vector3(1.0, -0.3, -0.4)

static var ERGUIDO_PUNO_DIR: Vector3 = Vector3(-0.2, 0.5, 0.85)

## 6/12 (Pablo, punto 5): la cámara más abierta y más baja mientras se levanta, para no esconder los contactos ni cortar el cuerpo en el primer plano.
## 7/12, octava pasada (Pablo: «muy de sopetón y no se parece a la referencia»): poses nuevas del vídeo que faltaban. Giros en ° (positivo = hacia delante/abajo).
static var VUELCA_CLIP_T: float = 2.25             ## fotograma de `INCORPORA_CLIP` del que salen las piernas de esta pose

static var VUELCA_LADEO: float = 16.0

static var VUELCA_TORSO: float = 72.0

static var VUELCA_CADERA: float = 0.2            ## (sin uso desde el 7/12: la cadera la pone DESPERTAR_CADERA)

static var VUELCA_CABEZA: float = 35.0

static var VUELCA_PUNO: Vector3 = Vector3(0.31, -0.02, 0.43)  ## el segundo puño pasa por delante del hombro sin rebasar la cabeza

static var VUELCA_CODO: Vector3 = Vector3(1.0, 0.14, -0.52)

static var VUELCA_PUNO_DIR: Vector3 = Vector3(-0.08, -0.94, 0.34)

static var REVERENCIA_CLIP_T: float = 2.5

static var REVERENCIA_LADEO: float = 6.0

static var REVERENCIA_TORSO: float = 55.0

static var REVERENCIA_CADERA: float = 0.08

static var REVERENCIA_CABEZA: float = 45.0        ## cabeza metida: se le ve la coronilla

static var CUATRO_CLIP_T: float = 2.7

static var CUATRO_TORSO: float = 25.0

static var CUATRO_CABEZA: float = 20.0

static var INCORPORA_SUELTA_T: float = 1.95       ## s: el puño de apoyo se levanta para ir a su sitio del agachado…

static var INCORPORA_VUELVE_T: float = 2.3        ## …y a estos s vuelve a estar apoyado

static var RESPIRA_CADERA: float = 0.015          ## u que sube la cadera al inspirar durante la pausa agachado

static var RESPIRA_TORSO: float = -2.5

static var ENCOGE_CADERA: float = -0.07

static var ENCOGE_TORSO: float = 5.0

static var SUBE_CADERA: float = 0.05

static var SUBE_TORSO: float = 4.0

static var SUBE_PUNO: Vector3 = Vector3(0.26, -0.42, 0.14)       ## muñeca respecto al hombro: brazos colgando abiertos

static var SUBE_CODO: Vector3 = Vector3(1.0, -0.1, -0.5)

static var SUBE_PUNO_DIR: Vector3 = Vector3(0.0, -0.7, 0.7)

static var ALTO_SALTO: float = 0.035              ## u que sube el cuerpo entero en lo más alto (los pies dejan el suelo un instante antes del pisotón)

static var HUNDIDO_CADERA: float = -0.1

static var HUNDIDO_TORSO: float = 6.0

static var CURVA_GOLPE: float = 1.6               ## >1 = el tramo ACELERA hacia la clave (cae con peso); se usa al plantar los puños y en el pisotón

## 7/12, décima pasada (revisión de Pablo en seis causas; MS-207). Punto 2: la cadera ya no va en línea recta del sentado al agachado sin avanzar (z se quedaba en 0,08
## de principio a fin y eran los pies los que venían hacia atrás). Ahora se SIENTA MÁS ATRÁS (`SENTADO_ATRAS`: se aplica al bucle sentado y al despierto) y al incorporarse
## la cadera PRIMERO avanza baja sobre los pies y el puño de apoyo y DESPUÉS sube. Cada clave: [avance en planta 0-1 de la cadera del sentado a la del agachado,
## u hacia el puño de apoyo, u que sube sobre la del sentado]. «reverencia» pasa de 1: el pecho va por delante, encima de los puños, y en «cuatro» se recoge.
static var SENTADO_ATRAS: float = 0.3

static var DESPERTAR_CADERA: Dictionary = {
	"apoya": Vector3(0.15, 0.05, 0.0),
	"vuelca": Vector3(0.65, 0.17, 0.03),
	"reverencia": Vector3(1.0, 0.06, 0.08),
	"cuatro": Vector3(1.0, 0.0, 0.2),
}

## Punto 1: las piernas se RECOGEN a la vez que el cuerpo vuelca (antes seguían estiradas delante hasta los 3,8 s). Fracción del camino de cada pie entre donde está sentado
## y donde queda agachado, y cuánto se levanta del suelo al recogerse (u).
static var DESPERTAR_PIES: Dictionary = {"apoya": Vector2(0.05, 0.0), "vuelca": Vector2(0.5, 0.05), "reverencia": Vector2(0.9, 0.02), "cuatro": Vector2(1.0, 0.0)}

static var PIES_RODILLA: Vector3 = Vector3(0.35, 0.75, 0.6)     ## hacia dónde apuntan las rodillas al recoger las piernas (izquierda; la derecha, en espejo)

static var VUELCA_GIRO: float = 22.0               ## ° que el tronco gira hacia el puño de apoyo al volcarse (el vídeo se vuelve hacia ese lado)

static var VUELCA_CABEZA_LADO: float = 10.0

## Punto 3: un apoyo nunca puede quedar fuera del alcance del brazo. Si el puño previsto queda más lejos que `ALCANCE_MAX` × el largo del brazo, se acerca el cuerpo (la cadera)
## en vez de dejar que el IK se quede corto. En 3,82 s el puño derecho estaba a 1,22 × su alcance.
static var ALCANCE_MAX: float = 0.9

## Punto 5: los pies también se FIJAN en el clip (antes solo las manos): sentados hasta que empiezan a recogerse, plantados todo el agachado hasta que despega y plantados
## de nuevo desde el pisotón. [desde, hasta] en s del guion.
static var PIES_SENTADO_HASTA: float = 0.95

static var PIES_AGACHADO: Vector2 = Vector2(2.2, 4.5)

static var PIES_GUARDIA_DESDE: float = 4.8

## Punto 6: guardia asimétrica como en el vídeo: los puños proyectados hacia delante (no abiertos a los lados), el puño adelantado algo más alto y metido, el otro más fuera y
## más bajo; el pie del lado adelantado un poco delante, el peso cargado sobre la pierna de atrás y el tronco algo girado y echado hacia delante.
static var GUARDIA_ADELANTA: float = 1.0          ## 1 = adelanta el lado izquierdo, -1 = el derecho

static var GUARDIA_PUNO_DELANTE: Vector3 = Vector3(0.06, -0.1, 0.48)    ## muñeca del puño adelantado respecto a su hombro (x hacia fuera)

static var GUARDIA_PUNO_ATRAS: Vector3 = Vector3(0.16, -0.18, 0.4)    ## la del otro

static var GUARDIA_PIE_DELANTE: float = 0.09      ## u que se adelanta el pie del lado adelantado…

static var GUARDIA_PIE_ATRAS: float = -0.05       ## …y que se retrasa el otro

static var GUARDIA_PESO: float = 0.035            ## u que la cadera se va hacia la pierna de atrás

static var GUARDIA_GIRO: float = -8.0             ## ° que gira el tronco (negativo = el hombro adelantado va delante)

static var GUION_ZOOM_PRIMER_PLANO: float = 6.4   ## `_camara.size` del primer plano con guion (SecuenciaJefe.ZOOM_PRIMER_PLANO = 5,0 cortaba pies y manos)

static var GUION_FOCO_ALTO: float = 0.42          ## a qué fracción de su altura mira la cámara (sin guion, 0,55)

static var TEMBLOR_GUARDIA: float = 0.35        ## temblor de cámara al caer en guardia (0 = sin él)

## Despertar SENTADO (durante el cierre de las bocas): levanta la cabeza. s desde el disparo, mezcla y grados que suben pecho, cuello y cabeza respecto al sentado dormido.
static var DESPIERTA_T: float = 0.25

static var DESPIERTA_MEZCLA: float = 0.75

static var DESPIERTO_PECHO: float = 8.0

static var DESPIERTO_CUELLO: float = 16.0

static var DESPIERTO_CABEZA: float = 26.0

## Las poses de pie salen del mismo fotograma (`POSE_BASE_CLIP` en `POSE_BASE_T`: de frente, piernas abiertas y rodillas dobladas). Al bajar la cadera los PIES no se mueven
## (IK de piernas) y las MUÑECAS van a un punto concreto (IK de brazos). Giros en °: positivo = hacia delante.
static var POSE_BASE_CLIP: String = "Mixamo_ElemAgachado"

static var POSE_BASE_T: float = 0.5

## AGACHADO (vídeo 4,75-5,6): pecho bajo, hombros adelantados, la cabeza mirando al frente y los DOS puños apoyados en el suelo.
static var AGACHADO_CADERA: float = -0.17

static var AGACHADO_TORSO: float = 36.0

static var AGACHADO_CABEZA: float = -52.0

static var AGACHADO_PUNO: Vector2 = Vector2(0.36, 0.64)        ## (x, z) del suelo donde apoya cada puño

static var AGACHADO_CODO: Vector3 = Vector3(1.0, 0.2, -0.4)

static var AGACHADO_PUNO_DIR: Vector3 = Vector3(-0.08, -1.0, 0.12)

static var AGACHADO_RESPIRA_CADERA: float = 0.012   ## u que sube y baja la cadera al respirar agachado (los puños y los pies NO se mueven: cargan el peso)

## GUARDIA (vídeo 7,1 en adelante): tronco erguido, codos fuera y abajo, puños adelantados y cerca del pecho con los nudillos al frente.
static var GUARDIA_CADERA: float = 0.0

static var GUARDIA_TORSO: float = 9.0

static var GUARDIA_CABEZA: float = -9.0

static var GUARDIA_PUNO: Vector3 = Vector3(0.22, -0.02, 0.36)   ## muñeca respecto al hombro

static var GUARDIA_CODO: Vector3 = Vector3(1.0, -0.8, -0.2)

static var GUARDIA_PIES: float = 0.07               ## u que se abre cada pie respecto a la pose base (el vídeo cae con las piernas bien abiertas)

static var GUARDIA_PUNO_DIR: Vector3 = Vector3(-0.1, 0.15, 1.0)

## 7/12 (revisión: «muñecas y antebrazos todavía rígidos»): en la guardia los puños no están clavados al pecho: suben y bajan un poco, cada uno a su ritmo, y el cuerpo
## respira sobre las piernas con los pies quietos.
static var GUARDIA_VAIVEN: Vector3 = Vector3(0.004, 0.02, 0.012)

static var GUARDIA_DESFASE: float = 1.3           ## rad entre un puño y el otro

static var GUARDIA_RESPIRA_CADERA: float = 0.014

## Lo mismo para cualquier AnimationPlayer del elemental (`modelo`: la raíz de su malla; `clip_sentado`: el clip del que sale la cabeza levantada). Lo usan también las herramientas de captura.
static func crear_poses(ap: AnimationPlayer, modelo: Node3D, clip_sentado: String) -> void:
	if ap == null or modelo == null or ap.has_animation("Elem_Guardia"):
		return
	var sks: Array[Node] = modelo.find_children("*", "Skeleton3D", true, false)
	var lib: AnimationLibrary = ap.get_animation_library("")
	if sks.is_empty() or lib == null or not ap.has_animation(clip_sentado) or not ap.has_animation(POSE_BASE_CLIP):
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	_sentar_atras(ap.get_animation(clip_sentado), sk)
	# Poses clave
	var despierto: Dictionary = PosesElemental.muestrear(sk, ap.get_animation(clip_sentado), 0.0)
	PosesElemental.girar(sk, despierto, "mixamorig_Spine2", Vector3.RIGHT, -DESPIERTO_PECHO)
	PosesElemental.girar(sk, despierto, "mixamorig_Neck", Vector3.RIGHT, -DESPIERTO_CUELLO)
	PosesElemental.girar(sk, despierto, "mixamorig_Head", Vector3.RIGHT, -DESPIERTO_CABEZA)
	var base: Animation = ap.get_animation(POSE_BASE_CLIP)
	var suelo: Vector3 = Vector3(AGACHADO_PUNO.x, PUNO_SUELO_Y, AGACHADO_PUNO.y)
	var agachado: Dictionary = _pose_de_pie(sk, base, POSE_BASE_T, AGACHADO_CADERA, AGACHADO_TORSO, AGACHADO_CABEZA, suelo, false, AGACHADO_CODO, AGACHADO_PUNO_DIR)
	var guardia: Dictionary = _pose_guardia(sk, base, 0.0, 0.0, 0.0)
	lib.add_animation("Elem_SentadoDespierto", PosesElemental.animacion(sk, despierto, 3.0, 1.2))
	# Bucles con los contactos fijos: agachado, puños y pies clavados mientras respira; guardia, pies clavados y puños con un vaivén leve.
	var fijas_ag: Array = _pies_fijos(sk, agachado)
	var fijas_gu: Array = _pies_fijos(sk, guardia)
	var k: int = 0
	for l in [["Left", 1.0], ["Right", -1.0]]:
		var e: Vector3 = Vector3(float(l[1]), 1.0, 1.0)
		fijas_ag.append(_fija_mano(String(l[0]), suelo * e, AGACHADO_CODO * e, AGACHADO_PUNO_DIR * e))
		var fg: Dictionary = _fija_mano(String(l[0]), PosesElemental.posicion(sk, guardia, "mixamorig_%sHand" % l[0]), GUARDIA_CODO * e, GUARDIA_PUNO_DIR * e)
		fg["vaiven"] = GUARDIA_VAIVEN * e
		fg["fase"] = GUARDIA_DESFASE * float(k)
		fijas_gu.append(fg)
		k += 1
	lib.add_animation("Elem_Agachado", PosesElemental.animacion(sk, agachado, 2.8, 1.3, {"cadera": AGACHADO_RESPIRA_CADERA, "fijas": fijas_ag}))
	lib.add_animation("Elem_Guardia", PosesElemental.animacion(sk, guardia, 2.6, 1.6, {"cadera": GUARDIA_RESPIRA_CADERA, "fijas": fijas_gu}))
	# TODO el despertar en UN clip (7/12): antes eran tres clips empalmados y casi todo el movimiento caía en 0,4 s. Ahora cada pose clave cae en su golpe del audio del vídeo.
	if ap.has_animation(INCORPORA_CLIP) and ap.has_animation(ERGUIDO_CLIP):
		var tt: Dictionary = DESPERTAR_T
		var s: float = 1.0 if INCORPORA_LADO >= 0.0 else -1.0
		var lado: String = "Left" if s > 0.0 else "Right"
		var otro: String = "Right" if s > 0.0 else "Left"
		var e_lado: Vector3 = Vector3(s, 1.0, 1.0)
		var e_otro: Vector3 = Vector3(-s, 1.0, 1.0)
		var punto: Vector3 = Vector3(INCORPORA_PUNO.x * s, PUNO_SUELO_Y, INCORPORA_PUNO.y)
		var fin_lado: Vector3 = suelo * e_lado                       # donde queda ese puño en el agachado
		var fin_otro: Vector3 = suelo * e_otro
		var inc: Animation = ap.get_animation(INCORPORA_CLIP)
		var t_ag: float = float(tt["agachado"])
		# 7/12, décima pasada: cada pose del incorporarse se monta en este orden: cadera en su sitio de la trayectoria (DESPERTAR_CADERA) → giros del tronco → si algún
		# puño previsto no se alcanza, se acerca la cadera (ALCANCE_MAX) → pies a medio recoger (IK, DESPERTAR_PIES) → puños plantados (IK).
		var cad_s: Vector3 = despierto["cadera"] as Vector3
		var cad_a: Vector3 = agachado["cadera"] as Vector3
		var pies_s: Array = [PosesElemental.posicion(sk, despierto, "mixamorig_LeftFoot"), PosesElemental.posicion(sk, despierto, "mixamorig_RightFoot")]
		var pies_a: Array = [PosesElemental.posicion(sk, agachado, "mixamorig_LeftFoot"), PosesElemental.posicion(sk, agachado, "mixamorig_RightFoot")]
		var sitio := func(clave: String) -> Vector3:
			var c: Vector3 = DESPERTAR_CADERA[clave] as Vector3
			return Vector3(lerpf(cad_s.x, cad_a.x, c.x) + c.y * s, cad_s.y + c.z, lerpf(cad_s.z, cad_a.z, c.x))
		# planta el puño de lado
		var apoya: Dictionary = PosesElemental.copia(despierto)
		apoya["cadera"] = sitio.call("apoya")
		_ladear(sk, apoya, INCORPORA_LADEO * s, INCORPORA_APOYA_TORSO, 0.0)
		_colocar(sk, apoya, pies_s, pies_a, DESPERTAR_PIES["apoya"] as Vector2, [[lado, punto, INCORPORA_CODO * e_lado, INCORPORA_PUNO_DIR * e_lado]])
		# se vuelca sobre él: el pecho va por encima del puño, la cabeza baja por delante de la cadera, el otro brazo arriba y las piernas empiezan a recogerse
		var vuelca: Dictionary = _intermedio(sk, inc, VUELCA_CLIP_T, sitio.call("vuelca"))
		_ladear(sk, vuelca, VUELCA_LADEO * s, VUELCA_TORSO, 0.0)
		PosesElemental.girar(sk, vuelca, "mixamorig_Spine1", Vector3.UP, VUELCA_GIRO * s)
		PosesElemental.girar(sk, vuelca, "mixamorig_Head", Vector3.RIGHT, VUELCA_CABEZA)
		PosesElemental.girar(sk, vuelca, "mixamorig_Head", Vector3.BACK, VUELCA_CABEZA_LADO * s)
		_colocar(sk, vuelca, pies_s, pies_a, DESPERTAR_PIES["vuelca"] as Vector2, [[lado, punto, INCORPORA_CODO * e_lado, INCORPORA_PUNO_DIR * e_lado]])
		_plantar(sk, vuelca, otro, PosesElemental.posicion(sk, vuelca, "mixamorig_%sArm" % otro) + VUELCA_PUNO * e_otro, VUELCA_CODO * e_otro, VUELCA_PUNO_DIR * e_otro)
		# los dos puños en el suelo, cabeza metida
		var reverencia: Dictionary = _intermedio(sk, inc, REVERENCIA_CLIP_T, sitio.call("reverencia"))
		_ladear(sk, reverencia, REVERENCIA_LADEO * s, REVERENCIA_TORSO, 0.0)
		PosesElemental.girar(sk, reverencia, "mixamorig_Spine1", Vector3.UP, VUELCA_GIRO * 0.4 * s)
		PosesElemental.girar(sk, reverencia, "mixamorig_Head", Vector3.RIGHT, REVERENCIA_CABEZA)
		_colocar(sk, reverencia, pies_s, pies_a, DESPERTAR_PIES["reverencia"] as Vector2, [[lado, punto, INCORPORA_CODO * e_lado, INCORPORA_PUNO_DIR * e_lado],
			[otro, fin_otro, AGACHADO_CODO * e_otro, AGACHADO_PUNO_DIR * e_otro]])
		# a cuatro patas: las piernas ya debajo, la cadera empieza a subir
		var cuatro: Dictionary = _intermedio(sk, inc, CUATRO_CLIP_T, sitio.call("cuatro"))
		_ladear(sk, cuatro, 0.0, CUATRO_TORSO, 0.0)
		PosesElemental.girar(sk, cuatro, "mixamorig_Head", Vector3.RIGHT, CUATRO_CABEZA)
		_colocar(sk, cuatro, pies_s, pies_a, DESPERTAR_PIES["cuatro"] as Vector2, [[lado, fin_lado, AGACHADO_CODO * e_lado, AGACHADO_PUNO_DIR * e_lado],
			[otro, fin_otro, AGACHADO_CODO * e_otro, AGACHADO_PUNO_DIR * e_otro]])
		# pausa agachado (respira), anticipación, subida, pisotón y guardia
		var respira: Dictionary = _pose_de_pie(sk, base, POSE_BASE_T, AGACHADO_CADERA + RESPIRA_CADERA, AGACHADO_TORSO + RESPIRA_TORSO, AGACHADO_CABEZA, suelo, false, AGACHADO_CODO, AGACHADO_PUNO_DIR)
		var encoge: Dictionary = _pose_de_pie(sk, base, POSE_BASE_T, AGACHADO_CADERA + ENCOGE_CADERA, AGACHADO_TORSO + ENCOGE_TORSO, AGACHADO_CABEZA, suelo, false, AGACHADO_CODO, AGACHADO_PUNO_DIR)
		var sube: Dictionary = _pose_de_pie(sk, base, POSE_BASE_T, SUBE_CADERA, SUBE_TORSO, 0.0, SUBE_PUNO, true, SUBE_CODO, SUBE_PUNO_DIR)
		var alto: Dictionary = PosesElemental.muestrear(sk, ap.get_animation(ERGUIDO_CLIP), ERGUIDO_T)
		PosesElemental.girar(sk, alto, "mixamorig_Spine", Vector3.RIGHT, ERGUIDO_TORSO)
		PosesElemental.copiar_brazos(sk, alto, guardia)
		_brazos(sk, alto, ERGUIDO_PUNO, true, ERGUIDO_CODO, ERGUIDO_PUNO_DIR)
		PosesElemental.subir_cadera(alto, ALTO_SALTO)
		var hundido: Dictionary = _pose_guardia(sk, base, HUNDIDO_CADERA, HUNDIDO_TORSO, -0.05)
		# Las claves marcadas (true) conservan su amplitud al suavizar (punto 4): los dos puños que se plantan, el hundirse antes de subir, lo más alto y el pisotón.
		var claves: Array = [[0.0, despierto], [float(tt["apoya"]), apoya, CURVA_GOLPE, true], [float(tt["vuelca"]), vuelca], [float(tt["reverencia"]), reverencia, CURVA_GOLPE, true],
			[float(tt["cuatro"]), cuatro], [t_ag, agachado], [float(tt["respira"]), respira], [float(tt["quieto"]), agachado], [float(tt["encoge"]), encoge, 1.0, true],
			[float(tt["sube"]), sube], [float(tt["alto"]), alto, 1.0, true], [float(tt["hundido"]), hundido, CURVA_GOLPE, true], [float(tt["guardia"]), guardia]]
		# Contactos fijos (IK fotograma a fotograma). Cada puño llega a pesar 1 justo en su golpe.
		var f1: Dictionary = _fija_mano(lado, punto, INCORPORA_CODO * e_lado, INCORPORA_PUNO_DIR * e_lado)
		f1.merge({"t0": float(tt["apoya"]) - 0.3, "t1": INCORPORA_SUELTA_T + 0.15, "entra": 0.3, "sale": 0.3})
		var f2: Dictionary = _fija_mano(otro, fin_otro, AGACHADO_CODO * e_otro, AGACHADO_PUNO_DIR * e_otro)
		f2.merge({"t0": float(tt["reverencia"]) - 0.22, "t1": float(tt["encoge"]) + 0.3, "entra": 0.22, "sale": 0.3})
		var f3: Dictionary = _fija_mano(lado, fin_lado, AGACHADO_CODO * e_lado, AGACHADO_PUNO_DIR * e_lado)
		f3.merge({"t0": INCORPORA_VUELVE_T - 0.3, "t1": float(tt["encoge"]) + 0.3, "entra": 0.3, "sale": 0.3})
		var fijas: Array = [f1, f2, f3]
		# Pies (punto 5): sentados, plantados agachado y plantados en guardia.
		var dur: float = float(tt["guardia"])
		for par_ in [[despierto, -1.0, PIES_SENTADO_HASTA, 0.01, 0.35], [agachado, PIES_AGACHADO.x, PIES_AGACHADO.y, 0.25, 0.12], [guardia, PIES_GUARDIA_DESDE, dur + 1.0, 0.04, 0.01]]:
			for fp in _pies_fijos(sk, par_[0] as Dictionary):
				(fp as Dictionary).merge({"t0": float(par_[1]), "t1": float(par_[2]), "entra": float(par_[3]), "sale": float(par_[4])})
				fijas.append(fp)
		lib.add_animation("Elem_Despertar", PosesElemental.clip_de_claves(sk, claves, SUAVIZADO, fijas))

## El fotograma `t_clip` de `clip` (solo los giros de sus huesos) con la cadera en `cadera` (7/12: la pone la trayectoria DESPERTAR_CADERA, ya no una línea recta).
static func _intermedio(sk: Skeleton3D, clip: Animation, t_clip: float, cadera: Vector3) -> Dictionary:
	var p: Dictionary = PosesElemental.muestrear(sk, clip, t_clip)
	p["cadera"] = cadera
	return p

## Retrasa `SENTADO_ATRAS` u la cadera del clip sentado (una sola vez por recurso: se marca con metadatos). Así, al incorporarse, el cuerpo AVANZA sobre los pies y acaba donde siempre.
static func _sentar_atras(an: Animation, sk: Skeleton3D) -> void:
	if an == null or absf(SENTADO_ATRAS) < 0.0005 or an.has_meta("ms_sentado_atras"):
		return
	an.set_meta("ms_sentado_atras", SENTADO_ATRAS)
	for i in an.get_track_count():
		if an.track_get_type(i) == Animation.TYPE_POSITION_3D and String(an.track_get_path(i)).get_slice(":", 1) == PosesElemental.CADERA:
			for k in an.track_get_key_count(i):
				an.track_set_key_value(i, k, (an.track_get_key_value(i, k) as Vector3) + Vector3(0.0, 0.0, -SENTADO_ATRAS))

## Largo del brazo `lado` (hombro → muñeca).
static func _largo_brazo(sk: Skeleton3D, lado: String) -> float:
	return sk.get_bone_rest(sk.find_bone("mixamorig_%sForeArm" % lado)).origin.length() + sk.get_bone_rest(sk.find_bone("mixamorig_%sHand" % lado)).origin.length()

## Monta una pose del incorporarse: acerca la cadera si algún puño de `manos` ([[lado, punto, codo, dir], …]) no se alcanza, lleva los pies a la fracción `pie.x` del camino
## entre `pies_s` y `pies_a` levantados `pie.y`, y planta los puños.
static func _colocar(sk: Skeleton3D, p: Dictionary, pies_s: Array, pies_a: Array, pie: Vector2, manos: Array) -> void:
	for _i in 4:
		var mueve: Vector3 = Vector3.ZERO
		for m in manos:
			var hombro: Vector3 = PosesElemental.posicion(sk, p, "mixamorig_%sArm" % m[0])
			var hacia: Vector3 = (m[1] as Vector3) - hombro
			var sobra: float = hacia.length() - ALCANCE_MAX * _largo_brazo(sk, String(m[0]))
			if sobra > 0.0:
				var d: Vector3 = hacia.normalized() * sobra
				d.y *= 0.5
				if d.length() > mueve.length():
					mueve = d
		if mueve.length() < 0.002:
			break
		p["cadera"] = (p["cadera"] as Vector3) + mueve
	var i: int = 0
	for l in [["Left", 1.0], ["Right", -1.0]]:
		var obj: Vector3 = (pies_s[i] as Vector3).lerp(pies_a[i] as Vector3, pie.x) + Vector3(0.0, pie.y, 0.0)
		PosesElemental.ik(sk, p, "mixamorig_%sUpLeg" % l[0], "mixamorig_%sLeg" % l[0], "mixamorig_%sFoot" % l[0], obj, PIES_RODILLA * Vector3(float(l[1]), 1.0, 1.0), true)
		i += 1
	for m in manos:
		_plantar(sk, p, String(m[0]), m[1] as Vector3, m[2] as Vector3, m[3] as Vector3)

## La guardia del vídeo (punto 6 de la revisión del 7/12): asimétrica, puños proyectados hacia delante, un pie adelantado y el peso en la pierna de atrás.
## `cadera`, `torso` y `puno_dy` se suman a los de la guardia (para el hundido del pisotón).
static func _pose_guardia(sk: Skeleton3D, base: Animation, cadera: float, torso: float, puno_dy: float) -> Dictionary:
	var p: Dictionary = _pose_de_pie(sk, base, POSE_BASE_T, GUARDIA_CADERA + cadera, GUARDIA_TORSO + torso, GUARDIA_CABEZA, Vector3(0.22, -0.02, 0.36), true, GUARDIA_CODO, GUARDIA_PUNO_DIR)
	var sd: float = 1.0 if GUARDIA_ADELANTA >= 0.0 else -1.0
	var delante: String = "Left" if sd > 0.0 else "Right"
	var atras: String = "Right" if sd > 0.0 else "Left"
	# pies: abiertos, uno delante y otro detrás, sin mover la cadera; después la cadera se carga sobre la pierna de atrás con los pies quietos
	var pies: Dictionary = {}
	for l in [["Left", 1.0], ["Right", -1.0]]:
		var z: float = GUARDIA_PIE_DELANTE if String(l[0]) == delante else GUARDIA_PIE_ATRAS
		pies[l[0]] = PosesElemental.posicion(sk, p, "mixamorig_%sFoot" % l[0]) + Vector3(GUARDIA_PIES * float(l[1]), 0.0, z)
	p["cadera"] = (p["cadera"] as Vector3) + Vector3(-GUARDIA_PESO * sd, 0.0, 0.0)
	for l in [["Left", 1.0], ["Right", -1.0]]:
		var polo: Vector3 = PosesElemental.posicion(sk, p, "mixamorig_%sLeg" % l[0]) - PosesElemental.posicion(sk, p, "mixamorig_%sUpLeg" % l[0]) + Vector3(GUARDIA_PIES * float(l[1]), 0.0, 0.0)
		PosesElemental.ik(sk, p, "mixamorig_%sUpLeg" % l[0], "mixamorig_%sLeg" % l[0], "mixamorig_%sFoot" % l[0], pies[l[0]] as Vector3, polo, true)
	PosesElemental.girar(sk, p, "mixamorig_Spine1", Vector3.UP, GUARDIA_GIRO * sd)
	# puños: el adelantado más delante y metido, el otro más fuera y más bajo
	for l in [[delante, GUARDIA_PUNO_DELANTE], [atras, GUARDIA_PUNO_ATRAS]]:
		var e: Vector3 = Vector3(1.0 if String(l[0]) == "Left" else -1.0, 1.0, 1.0)
		var punto: Vector3 = PosesElemental.posicion(sk, p, "mixamorig_%sArm" % l[0]) + (l[1] as Vector3) * e + Vector3(0.0, puno_dy, 0.0)
		_plantar(sk, p, String(l[0]), punto, GUARDIA_CODO * e, GUARDIA_PUNO_DIR * e)
	return p

## La fijación (para PosesElemental) de la muñeca `lado` en `punto`, con el codo hacia `codo` y los nudillos hacia `dir`.
static func _fija_mano(lado: String, punto: Vector3, codo: Vector3, dir: Vector3) -> Dictionary:
	return {"raiz": "mixamorig_%sArm" % lado, "medio": "mixamorig_%sForeArm" % lado, "punta": "mixamorig_%sHand" % lado, "objetivo": punto, "polo": codo,
		"hijo": "mixamorig_%sHandMiddle4" % lado, "dir": dir}

## Las fijaciones de los dos pies donde están en la pose `p` (para que no resbalen cuando la cadera sube y baja).
static func _pies_fijos(sk: Skeleton3D, p: Dictionary) -> Array:
	var res: Array = []
	for l in ["Left", "Right"]:
		res.append({"raiz": "mixamorig_%sUpLeg" % l, "medio": "mixamorig_%sLeg" % l, "punta": "mixamorig_%sFoot" % l, "objetivo": PosesElemental.posicion(sk, p, "mixamorig_%sFoot" % l),
			"polo": PosesElemental.posicion(sk, p, "mixamorig_%sLeg" % l) - PosesElemental.posicion(sk, p, "mixamorig_%sUpLeg" % l), "conservar": true})
	return res

## Ladea la pose `p` `ladeo`° (positivo = hacia su izquierda), la vuelca `torso`° hacia delante y desplaza la cadera `dx` u hacia ese lado. La cabeza se queda más derecha.
static func _ladear(sk: Skeleton3D, p: Dictionary, ladeo: float, torso: float, dx: float) -> void:
	p["cadera"] = (p["cadera"] as Vector3) + Vector3(dx, 0.0, 0.0)
	PosesElemental.girar(sk, p, "mixamorig_Spine", Vector3.RIGHT, torso)
	PosesElemental.girar(sk, p, "mixamorig_Spine", Vector3.BACK, -ladeo)
	PosesElemental.girar(sk, p, "mixamorig_Head", Vector3.BACK, ladeo * 0.6)

## Lleva la muñeca del lado `lado` («Left»/«Right») al punto `punto` (IK) con el codo hacia `codo` y los nudillos hacia `dir`.
static func _plantar(sk: Skeleton3D, p: Dictionary, lado: String, punto: Vector3, codo: Vector3, dir: Vector3) -> void:
	PosesElemental.ik(sk, p, "mixamorig_%sArm" % lado, "mixamorig_%sForeArm" % lado, "mixamorig_%sHand" % lado, punto, codo)
	PosesElemental.apuntar(sk, p, "mixamorig_%sHand" % lado, "mixamorig_%sHandMiddle4" % lado, dir)

## Los dos brazos a la vez: muñecas en `puno` (del izquierdo; el derecho, en espejo). `relativo`: el punto se mide desde el hombro; si no, es un punto del espacio del esqueleto.
static func _brazos(sk: Skeleton3D, p: Dictionary, puno: Vector3, relativo: bool, codo: Vector3, dir: Vector3) -> void:
	for l in [["Left", 1.0], ["Right", -1.0]]:
		var e: Vector3 = Vector3(float(l[1]), 1.0, 1.0)
		var punto: Vector3 = puno * e
		if relativo:
			punto += PosesElemental.posicion(sk, p, "mixamorig_%sArm" % l[0])
		_plantar(sk, p, String(l[0]), punto, codo * e, dir * e)

## El fotograma `t` de `base` con la cadera `cadera` u más abajo (−) SIN mover los pies (IK de piernas), el tronco girado `torso`°, la cabeza `cabeza`° y los brazos de `_brazos`.
static func _pose_de_pie(sk: Skeleton3D, base: Animation, t: float, cadera: float, torso: float, cabeza: float, puno: Vector3, relativo: bool, codo: Vector3, dir: Vector3) -> Dictionary:
	var p: Dictionary = PosesElemental.muestrear(sk, base, t)
	if absf(cadera) > 0.0005:
		var pies: Array = []
		for l in ["Left", "Right"]:
			pies.append([PosesElemental.posicion(sk, p, "mixamorig_%sFoot" % l), PosesElemental.posicion(sk, p, "mixamorig_%sLeg" % l) - PosesElemental.posicion(sk, p, "mixamorig_%sUpLeg" % l)])
		PosesElemental.subir_cadera(p, cadera)
		var i: int = 0
		for l in ["Left", "Right"]:
			PosesElemental.ik(sk, p, "mixamorig_%sUpLeg" % l, "mixamorig_%sLeg" % l, "mixamorig_%sFoot" % l, (pies[i] as Array)[0] as Vector3, (pies[i] as Array)[1] as Vector3, true)
			i += 1
	PosesElemental.girar(sk, p, "mixamorig_Spine", Vector3.RIGHT, torso)
	PosesElemental.girar(sk, p, "mixamorig_Head", Vector3.RIGHT, cabeza)
	_brazos(sk, p, puno, relativo, codo, dir)
	return p

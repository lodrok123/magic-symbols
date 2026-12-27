@abstract
# Pj3D · cuerpo: proporciones, postura y manos relajadas; giro del cuerpo y la cabeza, inclinación en curvas y posición de manos y huesos.
extends "res://jugador/pj/pj_aspecto.gd"

## Proporciones por personaje: [cabeza, piernas, torso] y, opcionales, 4.º hombros y 5.º pecho (ver proporcion_chibi.gd). 1 = como viene.
## chibi_test es la elfa ANTIGUA (cabeza muy grande y piernas cortas): así se parece a bookseller_chibi.
## La elfa nueva (chibi_elf desde el 5 de octubre, hecha a partir de la librera) ya viene bien: sin corrección.
const PROPORCIONES: Dictionary = {
	"chibi_test": [0.76, 1.4, 1.1],
	# 24/10 (Pablo: «veo la cabeza excesivamente desproporcionada… no me gustan las proporciones, busca las de los otros personajes»): la cabeza de jugadora_base a 0,80. Sin tocar piernas ni torso.
	# Medido con herramientas/medidas_cabezas.gd (mismo método para todos): a 1,0 la cabeza (sin capucha) era 2,65 alturas y 2,87 veces el ancho de los hombros; a 0,80 es 3,12 alturas y 2,30
	# veces los hombros (bookseller_chibi 2,32, alchemist_elf 2,12; chibi_elf 2,90 con sus trenzas). Con la capucha, que va entera al hueso Head y encoge con ella, 2,70 alturas (antes 2,29).
	# El personaje sigue midiendo 1,0 (set_alto): el cuerpo crece ~6 %. Se mira y se cambia en laboratorios/LabJugadora3D.tscn (-/+).
	"jugadora_base": [0.80, 1.0, 1.0],
	# 20/11 (Pablo: «más corpulento de hombros»): elegido de la comparativa docs/capturas/inquisidor/corpulencia_*.png. Pecho 1,15 (Spine2) + hombros 1,4 (clavícula); la cabeza se compensa y no crece. Sin tocar cabeza, piernas ni torso.
	"inquisidor": [1.0, 1.0, 1.0, 1.4, 1.15, 1.15],   # 6.º = cadera (20/11, Pablo: «muy delgado, proporciones más anchas»)
}

## Postura por personaje: [cabeza, cuello, columna, brazos, rodillas, pies, pelvis] en grados (ver ProporcionChibi). Los clips de Meshy
## dejan a la elfa cabizbaja y con los hombros encogidos (se ve de lado); esto la yergue sin volver a renderizar.
## Se afina en vivo en PruebaTest2 con , . (cabeza; Shift: brazos) y U I (rodillas; Shift: pies) y Y O (pelvis); el valor bueno se apunta aquí.
const POSTURA_JB_CABEZA: float = -3.0      ## jugadora_base (ver su fila): grados de cabeza hacia atrás (negativo en este eje). Vale para TODOS los clips: más de −3 la hace mirar arriba al andar y al correr

## jugadora_base: grados que se estiran las rodillas. 25/10 (Pablo: «los pies están muy adelantados»): con 22 el tobillo quedaba 4 cm (de 1 de alto) por
## delante del de chibi_elf y la rodilla a 174–177° (la fuente, 164–168°): estirar la rodilla gira la espinilla y adelanta el pie. Medido con el pie ya alineado
## (ClipsFamilia.ALINEAR_REPOSO «Foot»): 0 → tobillo 4 cm por DETRÁS y rodilla 152–156°; 11 → tobillo +0,059/−0,012 y rodilla 163/167°, clavado sobre la fuente.
const POSTURA_JB_RODILLAS: float = 11.0

const POSTURA_JB_BRAZOS: float = 14.0      ## 12/11: grados que se abren los brazos (ver POSTURAS); con 14 cuelgan por fuera del costado de la túnica del loberno

const POSTURAS: Dictionary = {
	# Afinado por Pablo el 5/10 mirando de lado y de frente (la cabeza va en negativo: el eje X local del hueso
	# apunta al revés de lo que se supuso; en cuello y columna no).
	"chibi_elf": [-4.0, 8.0, 6.0, 24.0, 12.0, 0.0, -14.0],
	"chibi_elf_v2": [-4.0, 8.0, 6.0, 24.0, 12.0, 0.0, -14.0],
	# 24/10 (Pipeline, diario 255; Pablo: «aparece encorvada»): sus clips son los de chibi_elf, que en idle doblan la rodilla 27–31° y cabecean hacia
	# abajo (la elfa lo arreglaba con su fila de arriba). Medido con herramientas/prueba_rigging_postura.gd tras alinear piernas y brazos al reposo de la
	# fuente (ClipsFamilia.ALINEAR_REPOSO): rodillas 22 → idle 3–9° de flexión (antes 63–69°) (los pies bajan ~0,9 cm: ProporcionChibi no recoloca la cadera);
	# cabeza −3 (aquí también va en negativo) → la cabeza a +0,5…+7,4° (media +2,8°) en idle, en vez de +3,5…+10,4°; andando −6,6…−8,6° y corriendo −14…−16°
	# (la cabeza de su reposo ya va 10° más atrás que la de chibi_elf: por eso no se corrige más). La columna ya queda a ≤5° de la de chibi_elf: 0.
	# 12/11 (Pablo, con el atuendo del loberno: «separaría algo los brazos»): brazos 8° más abiertos en reposo, en todos los clips; la manga corta ya no se cose al brazo.
	"jugadora_base": [POSTURA_JB_CABEZA, 0.0, 0.0, POSTURA_JB_BRAZOS, POSTURA_JB_RODILLAS, 0.0, 0.0],
	# 3/12 (Pablo: «intégrala como la nueva jugadora base»): la jugadora de proporción intermedia lleva los mismos clips; solo las rodillas (los clips de la elfa
	# chibi las doblan en reposo), el valor probado en laboratorios/LabProporcionesRazas.tscn. Sin abrir los brazos: sus mangas no rozan el costado.
	"jugadora_intermedia": [0.0, 0.0, 0.0, 0.0, POSTURA_JB_RODILLAS, 0.0, 0.0],
}

## MANO RELAJADA (24/10, Pablo: «tampoco está bien la postura de las manos al andar»). jugadora_base tiene 66 huesos con dedos (Mixamo), pero sus clips vienen de
## chibi_elf (28 huesos, una sola pista de dedo), así que en TODOS los clips los dedos se quedan en el reposo de Mixamo: la mano abierta y plana con los dedos
## separados. Al cargar se cierra cada falange unos grados sobre su eje local +X (medido con cinemática directa: 40° sobre +X acercan la punta del índice al pulgar
## y a la muñeca; −X la alejan), girando el REPOSO del hueso, que es lo que un clip sin pista para ese hueso deja puesto. id -> [grados por falange de índice,
## corazón, anular y meñique (falanges 1–3), grados por falange del pulgar (2–3)]. El pulgar se cierra menos: si no, cruza la palma. Las puntas (4) no se tocan.
## 10/11 (Pablo, cruz de la Santa Compaña: «sí, ciérralos»): dos datos más, opcionales, para la mano DERECHA sola: [.., .., dedos derecha, pulgar derecha].
## El portador de la cruz la EMPUÑA con la derecha (el mango va delante de la palma, Equipo3D.CRUZ_APOYO) y lleva la izquierda suelta; con los
## dedos en el reposo de Mixamo quedaban estirados detrás del mango, como apoyando la mano en él. Grados medidos con herramientas/medidas_palma_pieza.gd.
const MANO_RELAJADA: Dictionary = {
	"jugadora_base": [22.0, 8.0],
	"jugadora_intermedia": [22.0, 8.0],      # 2/12: mismos dedos de Mixamo en reposo abierto
	# 11/11: con el mango afinado (radio 0,019) cada falange, de 0,017, gira lo que abarca de su contorno: 0,017 / 0,023 rad ≈ 40°.
	"santa_compana_cruz": [14.0, 6.0, 40.0, 18.0],
	# 1/12 (Pablo, goblin asesino nuevo: «¿puedes cerrar el puño? en ambas manos»): las dos manos empuñan una daga; puño cerrado sobre el mango.
	"goblin_asesino": [55.0, 30.0],
	# 15/12 (Pablo, revisión de animaciones, «lanzar» del chamán: «haz que quede con el puño cerrado»): la derecha empuña el bastón; la izquierda se queda como estaba.
	"goblin_chaman": [0.0, 0.0, 55.0, 30.0],
}

const DEDOS: PackedStringArray = ["Index", "Middle", "Ring", "Pinky"]

const EJE_CIERRE_DEDO: Vector3 = Vector3.RIGHT

var _yaw: float = 0.0

var _sk_ahora: Skeleton3D = null              ## caché de `hueso_ahora` (se pide cada fotograma)

var _huesos_ahora: Dictionary = {}            ## nombre pedido -> índice de hueso

## Si el personaje tiene proporciones propias, cuelga del esqueleto un ProporcionChibi.
func _crear_proporcion() -> void:
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	proporcion = ProporcionChibi.new()
	proporcion.name = "ProporcionChibi"
	sk.add_child(proporcion)
	proporcion.preparar()
	var p: Array = PROPORCIONES.get(id, [1.0, 1.0, 1.0])
	set_proporcion(float(p[0]), float(p[1]), float(p[2]), float(p[3]) if p.size() > 3 else 1.0, float(p[4]) if p.size() > 4 else 1.0, float(p[5]) if p.size() > 5 else 1.0)
	var q: Array = POSTURAS.get(id, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	set_postura(float(q[0]), float(q[1]), float(q[2]), float(q[3]), float(q[4]), float(q[5]), float(q[6]))

## Cierra los dedos del reposo según MANO_RELAJADA (ver ahí). Devuelve cuántas falanges ha girado (0 si el personaje no está en la tabla o no tiene dedos).
func _relajar_manos() -> int:
	if not MANO_RELAJADA.has(id) or _modelo == null:
		return 0
	var grados: Array = MANO_RELAJADA[id]
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return 0
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var n: int = 0
	for lado in ["Left", "Right"]:
		# la derecha puede llevar su propio cierre (empuñar algo): ver MANO_RELAJADA
		var propia: bool = lado == "Right" and grados.size() >= 4
		var g_dedo: float = float(grados[2 if propia else 0])
		var g_pulgar: float = float(grados[3 if propia else 1])
		for dedo in DEDOS:
			for f in [1, 2, 3]:
				n += _cerrar_falange(sk, "mixamorig_%sHand%s%d" % [lado, dedo, f], g_dedo)
		for f in [2, 3]:
			n += _cerrar_falange(sk, "mixamorig_%sHandThumb%d" % [lado, f], g_pulgar)
	return n

static func _cerrar_falange(sk: Skeleton3D, nombre: String, grados: float) -> int:
	var i: int = sk.find_bone(nombre)
	if i < 0 or absf(grados) < 0.01:
		return 0
	var t: Transform3D = sk.get_bone_rest(i)
	t.basis = t.basis * Basis(Quaternion(EJE_CIERRE_DEDO, deg_to_rad(grados)))
	sk.set_bone_rest(i, t)
	sk.reset_bone_pose(i)
	return 1

## Cambia las proporciones en vivo; la altura (set_alto) se recalcula con ellas.
## `hombros` y `pecho` < 0 dejan el valor que ya tenía (los llamadores antiguos no lo pasan).
func set_proporcion(cabeza: float, piernas: float, torso: float, hombros: float = -1.0, pecho: float = -1.0, cadera: float = -1.0) -> void:
	if proporcion == null:
		return
	var alto_antes: float = alto_modelo() * scale.y
	proporcion.cabeza = cabeza
	proporcion.piernas = piernas
	proporcion.torso = torso
	if hombros >= 0.0:
		proporcion.hombros = hombros
	if pecho >= 0.0:
		proporcion.pecho = pecho
	if cadera >= 0.0:
		proporcion.cadera = cadera
	if alto_antes > 0.0:
		set_alto(alto_antes)

## Cambia la postura en vivo (grados; ver ProporcionChibi). No afecta a la altura medida.
func set_postura(cabeza: float, cuello: float, columna: float, brazos: float, rodillas: float = 0.0, pies: float = 0.0, pelvis: float = 0.0) -> void:
	if proporcion == null:
		return
	proporcion.cabeza_atras = cabeza
	proporcion.cuello_atras = cuello
	proporcion.columna_atras = columna
	proporcion.brazos_abrir = brazos
	proporcion.rodillas_estirar = rodillas
	proporcion.pies_abrir = pies
	proporcion.pelvis_atras = pelvis

func postura() -> Array:
	if proporcion == null:
		return [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	return [proporcion.cabeza_atras, proporcion.cuello_atras, proporcion.columna_atras, proporcion.brazos_abrir,
		proporcion.rodillas_estirar, proporcion.pies_abrir, proporcion.pelvis_atras]

## Gira suavemente hacia `d` (vector en el plano del suelo).
func mirar(d: Vector3, delta: float) -> void:
	if d.length() < 0.001:
		return
	var objetivo: float = atan2(d.x, d.z)
	_yaw = lerp_angle(_yaw, objetivo, clampf(delta * 12.0, 0.0, 1.0))
	rotation.y = _yaw

## 4/11 (Pablo, Bosque 02): GIRO DEL CUERPO CON LA CABEZA POR DELANTE. `mirar` (arriba) sigue siendo el giro exponencial de siempre, que usan enemigos, NPC y capturas (con delta ≥ 0,08 es un
## giro de golpe). Esto es solo para la jugadora andando (`Jugador3D._process`): el cuerpo gira hacia `d` a `GIRO_SUAVIZADO` · (lo que falta) pero nunca a más de `vel_max` °/s (un giro de 180°
## se ve como un giro, no como un salto; uno de 45° se nota), y la cabeza se adelanta: apunta a la dirección nueva (lo que le falta por girar al cuerpo, con tope ±CABEZA_MAX) antes que el cuerpo y
## vuelve al centro al llegar. A ~180° no cambia de sentido de repente: sigue por el lado por el que ya giraba (pulsar W-S-W deprisa no hace bailar al personaje de izquierda a derecha).
const GIRO_SUAVIZADO: float = 14.0         ## 1/s: la parte del ángulo que falta que se gira por segundo (con 12 era el de siempre)

const GIRO_MANTENER_LADO: float = 150.0    ## ° a partir de los cuales (casi de espaldas) se mantiene el sentido del giro que ya llevaba

const CABEZA_MAX: float = 60.0             ## ° máximos que la cabeza se separa del cuerpo

const CABEZA_SIGUE: float = 26.0           ## 1/s: lo deprisa que la cabeza va a su objetivo (se adelanta al cuerpo, que va a GIRO_SUAVIZADO)

const CABEZA_VUELVE: float = 9.0           ## 1/s: lo deprisa que vuelve al centro cuando el cuerpo ya ha llegado

const CABEZA_PAUSA: float = 0.08           ## s sin girar tras los que la cabeza vuelve al centro

var _cabeza_giro: float = 0.0              ## ° actuales de la cabeza respecto al cuerpo (+ = hacia +X con la cara en +Z)

var _cabeza_obj: float = 0.0

var _t_sin_girar: float = 99.0

var _lado_giro: float = 0.0                ## signo del último giro largo (para no cambiar de lado a 180°)

func girar_hacia(d: Vector3, delta: float, vel_max: float) -> void:
	if d.length() < 0.001 or delta <= 0.0:
		return
	var objetivo: float = atan2(d.x, d.z)
	var dif: float = angle_difference(_yaw, objetivo)
	if absf(dif) > deg_to_rad(GIRO_MANTENER_LADO) and _lado_giro != 0.0 and signf(dif) != _lado_giro and _t_sin_girar < 0.5:
		dif -= TAU * signf(dif)                        # el otro lado de la vuelta: el mismo en que ya giraba
	var tasa: float = minf(absf(dif) * GIRO_SUAVIZADO, deg_to_rad(vel_max))
	var paso: float = minf(tasa * delta, absf(dif)) * signf(dif)
	_yaw = wrapf(_yaw + paso, -PI, PI)
	rotation.y = _yaw
	var falta: float = dif - paso
	if absf(falta) > deg_to_rad(8.0):
		_lado_giro = signf(falta)
	_cabeza_obj = clampf(rad_to_deg(falta), -CABEZA_MAX, CABEZA_MAX)
	_t_sin_girar = 0.0

## Mueve la cabeza hacia su objetivo (o al centro si hace rato que no se gira) y se lo pasa a ProporcionChibi.
func _actualizar_cabeza(delta: float) -> void:
	_t_sin_girar += delta
	if _t_sin_girar > CABEZA_PAUSA:
		_cabeza_obj = 0.0
		if _t_sin_girar > 0.5:
			_lado_giro = 0.0
	if proporcion == null:
		return
	var v: float = CABEZA_SIGUE if absf(_cabeza_obj) > absf(_cabeza_giro) else CABEZA_VUELVE
	_cabeza_giro = lerpf(_cabeza_giro, _cabeza_obj, 1.0 - exp(-delta * v))
	if absf(_cabeza_giro) < 0.05 and _cabeza_obj == 0.0:
		_cabeza_giro = 0.0
	proporcion.cabeza_giro = _cabeza_giro

func cabeza_giro_actual() -> float:
	return _cabeza_giro

## Posición en el mundo de una mano ("izquierda" | "derecha"); si no hay esqueleto, un punto a la altura del pecho.
func posicion_mano(lado: String) -> Vector3:
	var sk: Skeleton3D = _esqueleto()
	if sk != null:
		var h: int = Equipo3D._hueso(sk, "LeftHand" if lado == "izquierda" else "RightHand")
		if h >= 0:
			return sk.global_transform * sk.get_bone_global_pose(h).origin
	return global_transform * Vector3(0.28 if lado == "derecha" else -0.28, 0.85, 0.30)

## Transformada MUNDIAL de `hueso` AHORA MISMO (la escala del modelo va dentro de su base), o null si no hay esqueleto o hueso. A diferencia de `hueso_mundo` no necesita
## la pose de pie: sirve para colgarle algo a mano cada fotograma (el escudo del goblin). `hueso` = nombre completo o el final (`LeftForeArm`).
func hueso_ahora(hueso: String) -> Variant:
	if _sk_ahora == null or not is_instance_valid(_sk_ahora):
		_sk_ahora = _esqueleto()
		_huesos_ahora.clear()
	var sk: Skeleton3D = _sk_ahora
	if sk == null or not sk.is_inside_tree():
		return null
	if not _huesos_ahora.has(hueso):
		var h0: int = sk.find_bone(hueso)
		_huesos_ahora[hueso] = h0 if h0 >= 0 else Equipo3D._hueso(sk, hueso)
	var h: int = int(_huesos_ahora[hueso])
	if h < 0:
		return null
	return sk.global_transform * sk.get_bone_global_pose(h)

## 15/12 (Pablo: «ok 1, 2 y 4»): INCLINACIÓN EN LAS CURVAS. El cuerpo se ladea hacia dentro del giro, más cuanto más deprisa gira y más deprisa va
## (`grados`: + = hacia su izquierda, +X con la cara en +Z). Lo pide Jugador3D cada fotograma; aquí se suaviza y se aplica al modelo, que pivota en los pies.
const INCLINA_SIGUE: float = 9.0             ## 1/s

static var inclinacion_curvas: bool = true

var _inclina: float = 0.0

var _inclina_obj: float = 0.0

func inclinar(grados: float) -> void:
	_inclina_obj = grados if inclinacion_curvas else 0.0

func _actualizar_inclinacion(delta: float) -> void:
	if _modelo == null or (_inclina == 0.0 and _inclina_obj == 0.0):
		return
	_inclina = lerpf(_inclina, _inclina_obj, 1.0 - exp(-delta * INCLINA_SIGUE))
	if absf(_inclina) < 0.05 and _inclina_obj == 0.0:
		_inclina = 0.0
	_modelo.rotation.z = deg_to_rad(-_inclina)

## Pone el rumbo del cuerpo de golpe (rad; el que gira suave es `girar_hacia`). Lo usa la media vuelta, que lleva el giro del clip.
func poner_rumbo(yaw: float) -> void:
	_yaw = wrapf(yaw, -PI, PI)
	rotation.y = _yaw
	_t_sin_girar = 0.0

func rumbo() -> float:
	return _yaw

# Pj3D · acciones: giro al andar, voltereta, beber, golpe cuerpo a cuerpo y reacciones, golpe grande y clips de marcha.
extends "res://jugador/pj/pj_libro.gd"

## --- 6.12 Clips nuevos del héroe ---
## (a) GIRO AL ANDAR: `giro_al_andar(grados)` con el cambio de rumbo (grados, + = izquierda). Si pasa de 35º mezcla ~0,4 s con
## el arranque de `Walk002` (el tronco gira hacia el lado) y vuelve a `walk`. Solo actúa si va andando; no cambia `animacion_actual`.
## Walk002 gira hacia un solo lado: para el otro, el mismo clip se ve igual de suave (es una torsión corta, no una vuelta).
var _giro_activo: bool = false

func giro_al_andar(grados: float) -> void:
	if _arbol == null or _giro_activo or absf(grados) < 35.0:
		return
	if animacion_actual != "walk" and animacion_actual != "run":
		return
	var clip: String = _buscar_clip("walk02")
	if clip == "":
		return
	if not _arbol.pedir("giro", clip, {"bucle": Animation.LOOP_NONE, "mezcla": 0.12}):
		return
	_giro_activo = true
	var rol: String = animacion_actual
	var tw := create_tween()
	tw.tween_interval(0.4)
	tw.tween_callback(func() -> void:
		_giro_activo = false
		if animacion_actual == rol:
			_reproducir(rol, false, 1.0, 0.2, true))

## (b) VOLTERETA: `rodar()` reproduce `roll_dodge` UNA vez, sin desplazamiento de la cadera (lo mueve el Juego: ≤ 1 casilla, 4 s de
## espera). Devuelve lo que dura. Termina en `idle` con `soltar_rodar()` (o `jugar("idle")`).
func rodar() -> float:
	if _ap == null:
		return 0.0
	animacion_actual = ""
	jugar("roll", true)
	return duracion("roll")

func soltar_rodar() -> void:
	animacion_actual = ""
	jugar("idle")

## (c) BEBER: `beber(dur = 1.5)` pone la poción (50 % de su tamaño en el suelo) en la mano derecha, reproduce `stand_drink` recortado
## a la parte en que bebe (de ~2,0 s a ~6,0 s del clip, acelerado para durar `dur`) y al terminar la quita y vuelve a `idle`. El Juego
## bloquea el movimiento ese tiempo. Devuelve `dur`. Emite `bebida_terminada` al acabar.
signal bebida_terminada

const BEBER_DESDE: float = 2.0

const BEBER_HASTA: float = 6.0

var _bebiendo: bool = false

## 28/10 · C1 (golpe cuerpo a cuerpo, tecla F): la jugadora NO tiene clip de golpe propio (su rol `attack` se resuelve a «FacePunchReaction», que es un golpe RECIBIDO). Se usa el empuje a dos manos que ya
## tiene (`cast_empuje` = MageSoellCast001, el de la variación x_empuje de los cast points): el tramo en que echa las manos hacia delante, acelerado para durar `dur`. Segundos del clip a velocidad 1
## (medidos con docs/capturas/golpe/): arranca con las manos recogidas, las extiende en `GOLPE_INSTANTE` y vuelve a recogerlas. Pedir un clip propio: docs/PENDIENTES.md, sección «Pablo».
const GOLPE_ROL: String = "cast_empuje"

const GOLPE_DESDE: float = 0.7

const GOLPE_HASTA: float = 1.8

const GOLPE_INSTANTE: float = 1.3

## 26/12: con GOLPE_GRIMORIO, la jugadora empuja con el grimorio (el clip de Mid y su libro: `golpe_grimorio_3d.gd`). El impacto del clip es el fotograma 17 de 60 por
## segundo; GOLPE_MID_HASTA está puesto para que caiga en el MISMO instante del golpe que antes (`golpe_retardo` no cambia, ni la duración).
static var GOLPE_GRIMORIO: bool = true

## 26/12: las otras acciones de Mid que usa el juego (`reacciones_mid.gd`): bloqueo, guardia perfecta, encajar un golpe con el libro abierto y el aterrizaje en carrera.
static var REACCIONES_MID: bool = true

const ReaccionesMid = preload("res://jugador/reacciones_mid.gd")

var _reacciones_mid: bool = false

## Reproduce la reacción `cual` (ReaccionesMid.TABLA) en `dur` s (0 = lo suyo). Devuelve lo que dura, o 0 si está apagada o no la tiene (quien llama sigue como antes).
func reaccion_mid(cual: String, dur: float = 0.0) -> float:
	if not REACCIONES_MID or not _reacciones_mid or _arbol == null:
		return 0.0
	var r: Dictionary = ReaccionesMid.TABLA[cual]
	var largo: float = ReaccionesMid.duracion(cual)
	if dur <= 0.0:
		dur = largo
	_arbol.vel_global = 1.0
	if not _arbol.pedir(String(r["estado"]), ReaccionesMid.clip(cual), {"desde": r["desde"], "hasta": r["hasta"], "vel": largo / dur, "mezcla": r["mezcla"],
			"bucle": Animation.LOOP_NONE, "ya": true}):
		return 0.0
	animacion_actual = "mid_" + cual
	return dur

const GolpeGrimorio = preload("res://jugador/golpe_grimorio_3d.gd")

const GOLPE_MID_INSTANTE: float = 17.0 / 60.0

const GOLPE_MID_HASTA: float = GOLPE_MID_INSTANTE * (GOLPE_HASTA - GOLPE_DESDE) / (GOLPE_INSTANTE - GOLPE_DESDE)

var _golpe_grimorio: GolpeGrimorio = null

func _montar_golpe_grimorio() -> void:
	if _golpe_grimorio != null and is_instance_valid(_golpe_grimorio):
		_golpe_grimorio.queue_free()
	_golpe_grimorio = GolpeGrimorio.new()
	_golpe_grimorio.name = "GolpeGrimorio"
	add_child(_golpe_grimorio)
	if not _golpe_grimorio.preparar(self, _ap):
		_golpe_grimorio.queue_free()
		_golpe_grimorio = null

## Cuánto tarda en llegar al instante del impacto un golpe de duración total `dur` (s).
static func golpe_retardo(dur: float) -> float:
	return (GOLPE_INSTANTE - GOLPE_DESDE) / ((GOLPE_HASTA - GOLPE_DESDE) / maxf(dur, 0.05))

## Pone el clip del golpe (una vez, en `dur` s). Devuelve false si el personaje no tiene el clip o el árbol lo prohíbe.
func golpear_cuerpo(dur: float) -> bool:
	if _arbol == null:
		return false
	if GOLPE_GRIMORIO and _golpe_grimorio != null:
		_arbol.vel_global = 1.0
		if not _arbol.pedir("golpe_cuerpo", GolpeGrimorio.CLIP, {"hasta": GOLPE_MID_HASTA, "bucle": Animation.LOOP_NONE, "vel": GOLPE_MID_HASTA / maxf(dur, 0.05), "mezcla": 0.06, "ya": true}):
			return false
		animacion_actual = "golpe_cuerpo"
		_golpe_grimorio.empezar()
		return true
	var clip: String = _buscar_clip(GOLPE_ROL)
	if clip == "":
		return false
	var largo: float = _ap.get_animation(clip).length
	var vel: float = (GOLPE_HASTA - GOLPE_DESDE) / maxf(dur, 0.05)
	_arbol.vel_global = 1.0
	if not _arbol.pedir("golpe_cuerpo", clip, {"desde": GOLPE_DESDE, "hasta": minf(GOLPE_HASTA, largo), "bucle": Animation.LOOP_NONE, "vel": vel, "mezcla": 0.06, "reiniciar": true}):
		return false
	animacion_actual = "golpe_cuerpo"
	return true

func beber(dur: float = 1.5) -> float:
	if _arbol == null or _bebiendo:
		return 0.0
	var clip: String = _buscar_clip("drink")
	if clip == "":
		return 0.0
	# El tramo que bebe (2…6 s del clip) es el estado «beber», acelerado para durar `dur`. Sin bucle: al llegar a 6 s se queda ahí hasta el idle.
	if not _arbol.pedir("beber", clip, {"desde": BEBER_DESDE, "hasta": BEBER_HASTA, "bucle": Animation.LOOP_NONE,
			"vel": (BEBER_HASTA - BEBER_DESDE) / maxf(dur, 0.2), "mezcla": 0.0}):
		return 0.0
	_bebiendo = true
	equipar("pocion")
	animacion_actual = "drink"
	_arbol.vel_global = 1.0
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_interval(dur)
	tw.tween_callback(func() -> void:
		_bebiendo = false
		desequipar("pocion")
		animacion_actual = ""
		jugar("idle")
		bebida_terminada.emit())
	return dur

## 15/12/2026 · CLIPS DE MARCHA (Pablo: «revisados los clips, aprobados»): frenadas, medias vueltas, arranques, paso lateral y retroceso de Mixamo
## (ClipsFamilia.FUENTE_CLIPS_MARCHA). Cada tipo: el clip, el tramo que se usa (s del clip; medido con herramientas/medir_clips_candidatos.gd), a cuántas veces
## su velocidad va, qué se hace con el giro que trae en la cadera (ClipsMarcha.en_sitio: 0 se deja · 1 se quita y lo hace el nodo · 2 se quita en rampa) y,
## en los bucles, a cuántas u/s anda el clip (para llevar la cadencia con la velocidad real). `clips_marcha = false` = como antes (ningún tipo existe).
const ClipsMarcha := preload("res://jugador/clips_marcha.gd")

const MARCHA: Dictionary = {
	"frenar_correr": {"clip": "mx_frena_c", "desde": 0.10, "hasta": 0.90, "vel": 1.6, "giro": 2, "brazos": "idle", "tronco": true},
	"frenar_andar": {"clip": "mx_frena_p", "desde": 0.85, "hasta": 1.53, "vel": 1.3, "giro": 2, "brazos": "idle", "tronco": true},
	# 15/12 (Pablo: «al cambiar de dirección la pierna izquierda se abre demasiado hacia la izquierda»): la vuelta corriendo usaba Running_Turn_180 (mx_vuelta_c),
	# que planta la pierna muy abierta; ahora es la de andar más deprisa (los pies van juntos). Para volver: "clip": "mx_vuelta_c", "hasta": 0.67, "vel": 1.4.
	"vuelta_correr": {"clip": "mx_vuelta_p", "desde": 0.0, "hasta": 1.0, "vel": 2.0, "giro": 1},
	"vuelta_andar": {"clip": "mx_vuelta_p", "desde": 0.0, "hasta": 1.0, "vel": 1.8, "giro": 1},
	# 15/12 (Pablo: «ok 1, 2 y 4»): GIRO EN PARADO. Quieta, al pulsar hacia atrás, pivota sobre el sitio con Quick_180_Turn (el tramo del giro, 0,27–0,87 s) y
	# luego echa a andar. El clip solo gira hacia un lado: «espejo» da el otro (ClipsMarcha.espejar).
	"vuelta_parada_a": {"clip": "mx_alt_vuelta_quieta", "desde": 0.27, "hasta": 0.87, "vel": 1.8, "giro": 1, "brazos": "idle", "tronco": true},
	"vuelta_parada_b": {"clip": "mx_alt_vuelta_quieta", "desde": 0.27, "hasta": 0.87, "vel": 1.8, "giro": 1, "brazos": "idle", "tronco": true, "espejo": true},
	# «brazos»: el rol del que se toman los brazos (ClipsMarcha.poner_brazos): los arranques de Mixamo llevan los puños delante del pecho.
	"arrancar_correr": {"clip": "mx_arranca_c", "desde": 0.30, "hasta": 0.90, "vel": 1.5, "giro": 0, "brazos": "run", "tronco": true},
	"arrancar_andar": {"clip": "mx_arranca_p", "desde": 0.95, "hasta": 1.47, "vel": 1.3, "giro": 0, "brazos": "walk", "tronco": true},
	"lado_izq": {"clip": "mx_lado_i", "bucle": true, "u_s": 1.29, "giro": 0},
	"lado_der": {"clip": "mx_lado_d", "bucle": true, "u_s": 1.19, "giro": 0},
	"atras": {"clip": "mx_atras", "bucle": true, "u_s": 1.21, "giro": 0},
}

static var clips_marcha: bool = true

var _marcha: Dictionary = {}                 ## tipo → {"clip": nombre de la copia en el sitio, "giro": curva (rad)} o {} si no se pudo

func _preparar_marcha(tipo: String) -> Dictionary:
	if _marcha.has(tipo):
		return _marcha[tipo]
	var res: Dictionary = {}
	var d: Dictionary = MARCHA.get(tipo, {})
	if clips_marcha and not d.is_empty() and _ap != null and _modelo != null:
		var clip: String = _buscar_clip(String(d["clip"]))
		var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
		if clip != "" and not sks.is_empty():
			var hecho: Dictionary = ClipsMarcha.en_sitio(_ap.get_animation(clip), sks[0] as Skeleton3D, int(d.get("giro", 0)))
			if bool(d.get("espejo", false)):
				hecho["anim"] = ClipsMarcha.espejar(hecho["anim"])
				var curva_e: PackedFloat32Array = hecho["giro"]
				for ie in curva_e.size():
					curva_e[ie] = -curva_e[ie]
				hecho["giro"] = curva_e
			var nombre: String = clip.replace("/", "_") + "__sitio_" + tipo
			var rol_brazos: String = String(d.get("brazos", ""))
			if rol_brazos != "" and _buscar_clip(rol_brazos) != "":
				var v_bucle: float = float(VEL_CLIP.get(rol_brazos, 1.0)) * float(VEL_CLIP_PJ.get(id, {}).get(rol_brazos, 1.0))
				ClipsMarcha.poner_brazos(hecho["anim"], _ap.get_animation(_buscar_clip(rol_brazos)), float(d.get("desde", 0.0)), v_bucle / float(d.get("vel", 1.0)), bool(d.get("tronco", false)))
			var lib: AnimationLibrary = _ap.get_animation_library("") if _ap.has_animation_library("") else null
			if lib == null:
				lib = AnimationLibrary.new()
				_ap.add_animation_library("", lib)
			if not lib.has_animation(nombre):
				lib.add_animation(nombre, hecho["anim"])
			res = {"clip": nombre, "giro": hecho["giro"]}
	_marcha[tipo] = res
	return res

## GOLPE GRANDE (15/12/2026, Pablo: «sí, primero A + B»): el golpe grande (Sensacion3D.tamano_golpe = 2) usa Mixamo_GolpeGrande, que Pablo validó el 6/12 y no usaba
## nadie; hasta ahora todo golpe era el mismo FacePunchReaction. El clip trae a la jugadora echada atrás en la cadera y en el juego ya la empuja `Jugador3D.push`, así
## que se reproduce una copia EN EL SITIO (ClipsMarcha.en_sitio). Mismo estado del árbol que el golpe normal («golpeado»). El nombre de la copia no contiene ninguna
## clave de SINONIMOS. Devuelve false si el personaje no tiene el clip (quien llama usa el golpe normal). `golpe_grande_clip = false` lo apaga (para comparar).
const CLIP_GOLPE_GRANDE: String = "Mixamo_GolpeGrande"

const CLIP_GOLPE_GRANDE_SITIO: String = "GolpeGrandeSitio"

static var golpe_grande_clip: bool = true

func jugar_golpe_grande() -> bool:
	if not golpe_grande_clip or _arbol == null or _ap == null or _modelo == null or not _ap.has_animation(CLIP_GOLPE_GRANDE):
		return false
	if not _ap.has_animation(CLIP_GOLPE_GRANDE_SITIO):
		var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
		if sks.is_empty():
			return false
		var hecho: Dictionary = ClipsMarcha.en_sitio(_ap.get_animation(CLIP_GOLPE_GRANDE), sks[0] as Skeleton3D, 0)
		var lib: AnimationLibrary = _ap.get_animation_library("") if _ap.has_animation_library("") else null
		if lib == null:
			lib = AnimationLibrary.new()
			_ap.add_animation_library("", lib)
		lib.add_animation(CLIP_GOLPE_GRANDE_SITIO, hecho["anim"])
	if not _arbol.pedir(estado_de("hit"), CLIP_GOLPE_GRANDE_SITIO, {"bucle": Animation.LOOP_NONE, "vel": 1.0, "mezcla": MEZCLA_CLIPS}):
		return false
	animacion_actual = "hit_grande"
	return true

func tiene_marcha(tipo: String) -> bool:
	return not _preparar_marcha(tipo).is_empty()

## Reproduce el clip de marcha `tipo`. Los de una vez (frenar, vuelta, arrancar) devuelven lo que duran en segundos reales (0 si no hay clip: quien llama
## sigue como antes). Los bucles (lado, atrás) devuelven 1 y llevan la cadencia con `v_suelo` (u/s a las que se mueve el cuerpo); se puede llamar cada fotograma.
func jugar_marcha(tipo: String, v_suelo: float = -1.0) -> float:
	var p: Dictionary = _preparar_marcha(tipo)
	if p.is_empty() or _arbol == null:
		return 0.0
	var d: Dictionary = MARCHA[tipo]
	var bucle: bool = bool(d.get("bucle", false))
	var vel: float = float(d.get("vel", 1.0))
	if bucle and v_suelo >= 0.0:
		vel = clampf(v_suelo / float(d["u_s"]), 0.6, 1.5)
	var rol: String = "marcha_" + tipo
	if animacion_actual == rol:
		if bucle:
			_arbol.poner_vel_estado(vel)
		return 1.0 if bucle else (float(d["hasta"]) - float(d["desde"])) / vel
	var o: Dictionary = {"bucle": Animation.LOOP_LINEAR if bucle else Animation.LOOP_NONE, "vel": vel, "mezcla": MEZCLA_CLIPS}
	if not bucle:
		o["desde"] = float(d["desde"])
		o["hasta"] = float(d["hasta"])
	# Los laterales se llaman «andar_*» para que el árbol no les quite la máscara del libro (solo la conserva en estados de andar).
	if not _arbol.pedir(("andar_" if bucle else "marcha_") + tipo, String(p["clip"]), o):
		return 0.0
	animacion_actual = rol
	return 1.0 if bucle else (float(d["hasta"]) - float(d["desde"])) / vel

## Lo que ha girado (rad, sobre la vertical) el clip de media vuelta `tipo` cuando lleva la fracción `frac` (0..1) de su tramo. El signo es el del clip.
func giro_marcha(tipo: String, frac: float) -> float:
	var p: Dictionary = _preparar_marcha(tipo)
	if p.is_empty():
		return 0.0
	var d: Dictionary = MARCHA[tipo]
	var curva: PackedFloat32Array = p["giro"]
	var t0: float = float(d.get("desde", 0.0))
	return ClipsMarcha.muestra(curva, lerpf(t0, float(d.get("hasta", t0)), clampf(frac, 0.0, 1.0))) - ClipsMarcha.muestra(curva, t0)

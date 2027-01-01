@abstract
# Pj3D · clips: buscar el clip de cada rol, reproducirlo en el árbol (jugar, al revés), su duración, ritmo y consultas de la animación.
extends "res://jugador/pj/pj_datos.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _baston_segun_clip(nombre: String) -> void

func _esqueleto() -> Skeleton3D:
	if _modelo == null:
		return null
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	return sks[0] as Skeleton3D if not sks.is_empty() else null

var _desde_frac: float = 0.0                 ## 5/12: fracción del clip por la que empezó el que suena (`jugar(..., desde)`); 0 en casi todos

## Velocidad del clip por personaje (se multiplica por la de VEL_CLIP): id -> {clip: factor}. El gato anda a 0,27: con los pasos tan
## cortos de PASO_CORTO, a velocidad normal movía las patas demasiado deprisa para lo poco que avanzan.
## goblin_asesino: (28/10) ya no lleva factor aquí: el clip de andar de los goblins va a la velocidad que pide el suelo (Combate3D.ZANCADA_GOBLIN), sin patinar.
## jugadora_base roll 1.3 (5/11): la voltereta de Mixamo (Stand_To_Roll, 2,37 s) dura 0,91 s a ×2,6, lo mismo que la de la elfa (RollDodge 1,83 s a ×2); Jugador3D la recorta a 1,0 s como mucho.
const VEL_CLIP_PJ: Dictionary = {"gato_guardabosques": {"walk": 0.405}, "lince": {"walk": 0.5}, "gatipedro": {"walk": 0.5}, "golem_piedra": {"walk": 1.4}, "jugadora_base": {"walk": 1.6, "run": 1.2, "roll": 1.3}, "jugadora_intermedia": {"walk": 1.6 / ZANCADA_ANDAR_INT * RITMO_ANDAR_INT, "run": 1.2, "roll": 1.3}}   # 11/10: 0,27 en el laboratorio; Pablo pidió +50 % (con VEL_GATO igual, para que no patine)

## Medido con herramientas/sonda_zancada_intermedia.gd: con 0,82 el muslo abría 51,8° en el ciclo y entre los pies había un 7 % menos que antes (poco).
const ZANCADA_ANDAR_INT: float = 0.78

## 15/12/2026 (Pablo: «haría la animación de andar algo más lenta en general, los movimientos son muy acelerados»): con la zancada corta el clip iba a ×2,05
## (un paso cada 0,25 s). Este factor lo frena sin tocar la velocidad a la que avanza ni el largo del paso; los pies patinan lo que el clip ya no cubre.
## 1 = sin patinar, como antes. Primero 0,83; tras jugarlo, Pablo: «lo bajaba un 15 %» → 0,70: ×1,44, un paso cada 0,36 s, patina un 30 %.
const RITMO_ANDAR_INT: float = 0.70

## Segundos de mezcla al cambiar de clip en `jugar` (0 = salto seco).
const MEZCLA_CLIPS: float = 0.15

## Velocidad propia de algunos roles (1 = original), además de la que pida quien llama. 10/10 (Pablo): la voltereta al DOBLE de velocidad.
## El clip se reproduce entero, solo que en la mitad de tiempo; `duracion(rol)` ya devuelve lo que dura de verdad (el Juego la usa para
## el tiempo y la distancia de la voltereta).
const VEL_CLIP: Dictionary = {"roll": 2.0, "salto_inicio": 1.5, "salto_caer": 1.6}   # 18/12: el salto dura ~0,76 s en el aire (VEL_SALTO 8,4, GRAVEDAD 22): despegue y aterrizaje más vivos

## 5/12: `desde` = fracción (0..1) del clip por la que EMPIEZA a reproducirse (0 = desde el principio). Lo usa el arquero (`Combate3D.ARQUERO_CLIP_INICIO`) para saltarse el alzar el arco.
func jugar(nombre: String, una_vez: bool = false, vel: float = 1.0, desde: float = 0.0) -> void:
	if _arbol == null:
		return
	# Un personaje sin el clip pedido usa su sustituto (elfo_base no trae `run`: corre con `walk`).
	var sustituto: String = String((ROL_SUSTITUTO.get(id, {}) as Dictionary).get(nombre, ""))
	if sustituto != "" and _buscar_clip(nombre) == "":
		nombre = sustituto
	if nombre == animacion_actual:
		return
	_reproducir(nombre, una_vez, vel, _mezcla_entrada(nombre), false, desde)

func _mezcla_entrada(destino: String) -> float:
	if rol_visual != "jugadora":
		return MEZCLA_CLIPS
	match destino:
		"salto_inicio", "roll":
			return 0.06
		"salto_caer":
			return 0.08
		"walk", "walk02", "walk_back", "run":
			if animacion_actual in ["idle", "roll", "salto_caer", "mid_cae_corre"]:
				return 0.09
			if animacion_actual in ["walk", "walk02", "walk_back", "run"]:
				return 0.12
		"idle":
			if animacion_actual in ["walk", "walk02", "walk_back", "run"]:
				return 0.18
	return MEZCLA_CLIPS

## 1/12 (Pablo, aparición «b» del elemental jefe): reproduce el clip del rol `nombre` AL REVÉS (de su última pose a la primera: la muerte vista del revés es levantarse del suelo).
## El árbol no admite tiempo negativo en sus estados (recorte `start_offset`/`timeline_length`), así que se construye una copia INVERTIDA del clip (`<clip>__inverso`: cada pista con sus
## claves en orden contrario; las curvas de transición de cada clave se pierden, queda interpolación lineal/la de la pista) y se pide como estado «<estado>_inverso» (pasa el grafo reducido,
## que admite «muerto_*»). Sin bucle: se queda en la última pose (la de pie). `dur` > 0 = lo que debe durar (s, con la velocidad global del árbol ya puesta). Devuelve lo que durará, o 0 si no se pudo.
## Cuando acabe, quien llame debe poner `animacion_actual = ""` para que el clip normal (idle) vuelva a pedirse.
func jugar_invertido(nombre: String, dur: float = 0.0) -> float:
	if _arbol == null or _ap == null:
		return 0.0
	var clip: String = _buscar_clip(nombre)
	if clip == "" or not _ap.has_animation(clip):
		return 0.0
	var inv: String = clip.replace("/", "_") + "__inverso"
	if not _ap.has_animation(inv):
		var lib: AnimationLibrary = _ap.get_animation_library("") if _ap.has_animation_library("") else null
		if lib == null:
			lib = AnimationLibrary.new()
			_ap.add_animation_library("", lib)
		lib.add_animation(inv, _invertir_animacion(_ap.get_animation(clip)))
	var largo: float = _ap.get_animation(inv).length
	var vel: float = 1.0 if dur <= 0.0 else largo / dur / maxf(_arbol.vel_global, 0.05)
	if _arbol.pedir(estado_de(nombre) + "_inverso", inv, {"bucle": Animation.LOOP_NONE, "vel": vel, "reiniciar": true}):
		animacion_actual = nombre + "_inverso"
		return largo / (vel * maxf(_arbol.vel_global, 0.05))
	return 0.0

## Copia de `src` con el tiempo al revés (solo las pistas de posición, rotación y escala 3D, de valor y de forma de mezcla; el resto no se copia).
func _invertir_animacion(src: Animation) -> Animation:
	var r := Animation.new()
	r.length = src.length
	r.step = src.step
	r.loop_mode = Animation.LOOP_NONE
	for i in range(src.get_track_count()):
		var tipo: int = src.track_get_type(i)
		if tipo != Animation.TYPE_POSITION_3D and tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_SCALE_3D \
				and tipo != Animation.TYPE_VALUE and tipo != Animation.TYPE_BLEND_SHAPE:
			continue
		var t: int = r.add_track(tipo)
		r.track_set_path(t, src.track_get_path(i))
		r.track_set_interpolation_type(t, src.track_get_interpolation_type(i))
		r.track_set_enabled(t, src.track_is_enabled(i))
		for k in range(src.track_get_key_count(i) - 1, -1, -1):
			r.track_insert_key(t, src.length - src.track_get_key_time(i, k), src.track_get_key_value(i, k))
	return r

## El nombre del ESTADO del árbol para un rol de clip: los del héroe en español (andar, correr, nadar, apuntar, golpeado, rodar, beber, muerto, atacar),
## los de lanzar como «lanzar» / «lanzar_<forma>», y el resto con el nombre del rol (talk, walk_back...).
const ESTADO_DE: Dictionary = {"walk": "andar", "walk02": "andar", "run": "correr", "swim": "nadar", "leer": "apuntar", "hit": "golpeado", "roll": "rodar",
	"drink": "beber", "death": "muerto", "attack": "atacar", "cast": "lanzar"}

static func estado_de(rol: String) -> String:
	if ESTADO_DE.has(rol):
		return String(ESTADO_DE[rol])
	if rol.begins_with("cast_"):
		return "lanzar_" + rol.substr(5)
	return rol

## Pide al árbol el clip del rol `nombre`. `una_vez`: el clip se reproduce entero y se queda en su último fotograma (muerte, golpe, disparo); para repetirlo hay
## que pasar antes por otro clip (jugar("idle")) o poner animacion_actual = "". Sin `una_vez` va en bucle (`leer`, en ida y vuelta). `forzar` salta la
## comprobación de que ya esté puesto. Si la regla del árbol lo prohíbe no cambia nada (ni animacion_actual).
func _reproducir(nombre: String, una_vez: bool, vel: float, mezcla: float, _forzar: bool = false, desde: float = 0.0) -> void:
	var clip: String = _buscar_clip(nombre)
	if clip == "":
		return
	var bucle: int = Animation.LOOP_NONE if una_vez else (Animation.LOOP_PINGPONG if PINGPONG.has(nombre) else Animation.LOOP_LINEAR)
	# Mezcla corta con el clip anterior. Sin ella el cambio es un salto seco: en el elemental la cadera pasa de 0,81 (idle) a 0,65
	# (walk) de golpe, y si la IA alterna quieto/andando en el borde del rango se ve como tirones. Medido en los GLB.
	var v: float = vel * float(VEL_CLIP.get(nombre, 1.0)) * float(VEL_CLIP_PJ.get(id, {}).get(nombre, 1.0))
	var opciones: Dictionary = {"bucle": bucle, "vel": v, "mezcla": mezcla, "ya": nombre == "empujado"}   # 26/12: el vuelo no espera a otra mezcla (seguía andando hasta 0,2 s)
	if id == "jugadora_intermedia" and nombre in ["walk", "run"]:
		opciones.fase_pie = -1.0
		if enlazar_zancada and desde == 0.0 and not una_vez:
			opciones.fase_pie = preload("res://jugador/apoyos_pie.gd").entrada(_arbol, nombre, clip, _ap.get_animation(clip).length)
	var f: float = clampf(desde, 0.0, 0.95)
	if f > 0.0 and _ap != null and _ap.has_animation(clip):
		opciones["desde"] = f * _ap.get_animation(clip).length         # 5/12: empieza por esa fracción del clip (el recorte del árbol)
	elif _recorte(nombre, clip) != Vector2.ZERO:
		opciones["desde"] = _recorte(nombre, clip).x
		opciones["hasta"] = _recorte(nombre, clip).y
	if _arbol.pedir(estado_de(nombre), clip, opciones):
		animacion_actual = nombre
		_desde_frac = f
		if id == "goblin_chaman":
			_baston_segun_clip(nombre)

## Lo que dura el clip de `nombre` (s) a su velocidad normal (la de VEL_CLIP si la tiene: la voltereta va al doble; y la de VEL_CLIP_PJ del personaje, 5/11: antes no contaba y
## la voltereta de Mixamo de la jugadora decía 1,18 s cuando `jugar` la reproduce en 0,91), o 0 si no existe.
## La IA lo usa para no cortar una animación a medias (p. ej. el disparo del arquero dura 5 s, no 0,8).
func duracion(nombre: String) -> float:
	if _ap == null:
		return 0.0
	var clip: String = _buscar_clip(nombre)
	if clip == "":
		return 0.0
	var r: Vector2 = _recorte(nombre, clip)
	var largo: float = (r.y - r.x) if r != Vector2.ZERO else _ap.get_animation(clip).length
	return largo / (float(VEL_CLIP.get(nombre, 1.0)) * float(VEL_CLIP_PJ.get(id, {}).get(nombre, 1.0)))

## 15/12/2026 (Pablo: «la voltereta es muy rápida, parece a cámara rápida»): el clip de Mixamo (Stand_To_Roll, 2,37 s) trae 0,5 s de pie antes de
## agacharse y otros 0,5 s ya levantada; meterlo entero en los 0,5 s de la voltereta (DUR_VOLTERETA, decisión del 6/12) lo ponía a ×4,7. Se reproduce
## solo el tramo que rueda (de agacharse a levantarse, 1,25 s): la voltereta dura lo mismo y el gesto va a ×2,5. Segundos del clip: (desde, hasta).
const RECORTE_CLIP: Dictionary = {"mixamo_voltereta": Vector2(0.55, 1.80),
	"ual_saltocae": Vector2(0.0, 0.8)}      # 18/12: el aterrizaje de UAL ya está de pie a los 0,8 s (cadera 0,9); el resto es quieta

## El tramo del clip que se reproduce para ese rol (Vector2.ZERO = entero).
func _recorte(nombre: String, clip: String) -> Vector2:
	if (nombre != "roll" and nombre != "salto_caer") or _ap == null or not RECORTE_CLIP.has(clip.to_lower()):
		return Vector2.ZERO
	var r: Vector2 = RECORTE_CLIP[clip.to_lower()]
	return Vector2(r.x, minf(r.y, _ap.get_animation(clip).length))

## En qué momento del clip `nombre` sale el golpe/la flecha, como fracción de su duración (0..1). Medido a ojo en el clip:
## ArcheryShot alza el arco hacia 1,5 s, apunta de 2,3 a 4,1 s y suelta a ~4,2 s (0,84).
## 6.13 FOTOGRAMA DE APUNTADO del arquero: segundo del clip (a velocidad 1) con los brazos extendidos y el arco en alto; el clip
## se bloquea ahí mientras apunta y se suelta desde ahí. En ArcheryShot los brazos están extendidos de ~2,8 s a ~3,7 s; se bloquea en 3,0 s.
## `momento_golpe` sigue siendo la fracción (de la duración con que se reproduce) en la que sale la flecha.
## 7/12: el arquero dispara con «TensarSostenido» y suelta al acabar de sostener (CorreccionesRevisionArquero.MOMENTO_SOLTAR ≈ 0,90).
## 28/12: el hondero suelta la piedra a los 2,35 s de 3,30 (SUELTA y FIN de herramientas/blender/honda/hondero.py); en ese instante la piedra del clip desaparece de la honda.
const MOMENTO_GOLPE: Dictionary = {"goblin_hondero": {"attack": 0.712}, "goblin_archer_chibi": {"attack": 0.904}}   # = correcciones_revision_arquero.MOMENTO_SOLTAR: (0,91 + 0,5) / 1,56

func momento_golpe(nombre: String) -> float:
	return float((MOMENTO_GOLPE.get(id, {}) as Dictionary).get(nombre, 0.5))

## 28/10 · RITMO del personaje (Combate3D lo pone: 0,8 a los goblins, pedido de Pablo): multiplica TODAS sus animaciones, menos las que piden `con_ritmo = false`.
## Es el único punto donde el ritmo entra en las animaciones: lo que se cronometra contra un clip (el golpe, la flecha, el ritual) divide su duración entre `ritmo`.
var ritmo: float = 1.0

## Velocidad de las animaciones (1 = normal). Sirve para que la elfa siga animada a velocidad normal
## cuando el mundo va a cámara lenta (grimorio abierto): se le pasa 1 / Engine.time_scale.
## `con_ritmo = false` para lo que va con la física o el mundo (empujado, ahogo) o ya trae la velocidad exacta que pide el suelo (andar sin patinar): ahí NO se multiplica por `ritmo`.
func set_velocidad_animacion(v: float, con_ritmo: bool = true) -> void:
	if _arbol != null:
		_arbol.vel_global = v * (ritmo if con_ritmo else 1.0)

## C4: factor del tiempo bruja (ver `ArbolAnimPj.vel_tiempo`).
func set_vel_tiempo(v: float) -> void:
	if _arbol != null:
		_arbol.vel_tiempo = v

## La velocidad de animación puesta con `set_velocidad_animacion` (1 si no hay árbol).
func velocidad_animacion() -> float:
	return _arbol.vel_global if _arbol != null else 1.0

## El estado de animación al que ha ido el personaje (idle, andar, lanzar_x_mano…) y el clip que reproduce; «» si no hay árbol.
func estado_anim() -> String:
	return _arbol.estado if _arbol != null else ""

func clip_actual() -> String:
	return _arbol.clip_actual() if _arbol != null else ""

## El árbol de animación (para el laboratorio F5 y las pruebas; no para reproducir clips).
func arbol() -> ArbolAnimPj:
	return _arbol

## Deja el personaje en el instante `t` (s) del clip del rol, quieto. Solo para pruebas y laboratorios (poner una pose conocida).
func pose_fija(rol: String, t: float) -> bool:
	var clip: String = _buscar_clip(rol)
	if _arbol == null or clip == "":
		return false
	animacion_actual = rol
	return _arbol.pedir("pose_" + rol, clip, {"desde": t, "bucle": Animation.LOOP_NONE, "mezcla": 0.0, "retenido": true})

func lista_clips() -> PackedStringArray:
	if _ap == null:
		return PackedStringArray()
	return _ap.get_animation_list()

## El nombre del clip del GLB que usa el rol `rol` ("" si no hay). Para pruebas y laboratorios.
func clip_de(rol: String) -> String:
	return _buscar_clip(rol) if _ap != null else ""

## 7/12 (perfil de CPU, herramientas/perfil_cpu_scripts.gd): `_buscar_clip` recorría la lista de clips (que el AnimationPlayer ordena en cada llamada) pasando cada nombre a
## minúsculas, y `duracion` la llama varias veces por enemigo y fotograma (`Combate3D._animar`, `v_base`, `umbral_correr`): unos 7 µs cada vez. El resultado solo depende del
## personaje (`id`) y de los NOMBRES de los clips, así que se guarda por rol. Se vacía en cuanto cambia la lista (señal `animation_list_changed`, que el AnimationPlayer emite en el acto
## al añadir, quitar o renombrar un clip o una biblioteca: comprobado en Godot 4.7), el AnimationPlayer o el `id`. Solo guarda el nombre: la duración se sigue leyendo del clip.
var _clips_cache: Dictionary = {}

var _clips_cache_ap: AnimationPlayer = null

var _clips_cache_id: String = ""

func _vaciar_cache_clips() -> void:
	_clips_cache.clear()

func _buscar_clip(nombre: String) -> String:
	if _ap == null:
		return _buscar_clip_en_lista(nombre)            # como antes (falla igual que antes si no hay AnimationPlayer)
	if _ap != _clips_cache_ap or id != _clips_cache_id:
		if _clips_cache_ap != _ap:
			if is_instance_valid(_clips_cache_ap) and _clips_cache_ap.animation_list_changed.is_connected(_vaciar_cache_clips):
				_clips_cache_ap.animation_list_changed.disconnect(_vaciar_cache_clips)
			if not _ap.animation_list_changed.is_connected(_vaciar_cache_clips):
				_ap.animation_list_changed.connect(_vaciar_cache_clips)
		_clips_cache_ap = _ap
		_clips_cache_id = id
		_clips_cache.clear()
	var guardado: Variant = _clips_cache.get(nombre)
	if guardado != null:
		return guardado
	var clip: String = _buscar_clip_en_lista(nombre)
	_clips_cache[nombre] = clip
	return clip

func _buscar_clip_en_lista(nombre: String) -> String:
	var lista: PackedStringArray = _ap.get_animation_list()
	var propios: Dictionary = CLIPS_DE.get(id, {})
	if propios.has(nombre):
		var k0: String = String(propios[nombre]).to_lower()
		for n in lista:
			if n.to_lower() == k0:
				return n
	var claves: Array = SINONIMOS.get(nombre, [nombre])
	for c in claves:
		var k: String = String(c).to_lower()
		for n in lista:
			if n.to_lower() == k:
				return n
	for c in claves:
		var k2: String = String(c).to_lower()
		for n in lista:
			if n.to_lower().contains(k2):
				return n
	return ""

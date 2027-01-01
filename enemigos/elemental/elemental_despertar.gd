@abstract
# ElementalJefe, capa 5 de 10: despertar: el guion sentado hasta la guardia, su sonido y las luces de ojos y gema.
extends "res://enemigos/elemental/elemental_charcas.gd"

## 1/12 (Pablo, «que esté sentado»): modo `aparicion=sentado`. Está a la vista SENTADO (clip de Mixamo en bucle: ya trae su respiración) junto a la salida; sin «Z» ni escala. Un golpe: lo mismo
## que dormido (sin daño, despierta a la secuencia). Cuando toca, se INCORPORA con el clip de levantarse de su pareja (se acelera si pasa de T_LEVANTARSE_MAX), pasa a idle con una mezcla larga
## y sigue la secuencia (primer plano, rótulo, combate). Clips: arte/meshy/elemental_mixamo_clips.glb (ClipsFamilia.FUENTE_ELEMENTAL_SENTADO), sin tocar Pj3D (se piden al árbol de animación).
## SENTADO_PAREJAS: [sentado, levantarse, ¿con roca?]. La 0 (ELEGIDA) es Sitting_Dazed + Stand_Up_2: sentado en el SUELO con las piernas abiertas y la cabeza caída, adormilado: se lee clarísimo como «sentado reposando»;
## su levantarse (8,3 s) se acelera hasta T_LEVANTARSE_MAX y empalma menos limpio (empieza encogido, con polvo que lo tapa). La 1 (alternativa) es Sitting_Idle_3 + Sit_To_Stand: empalman al milímetro (0,5° de media)
## y el levantarse dura 2,3 s, pero el sentado es un chair-sit (en cuclillas, sin silla): se lee como «agachado», y la roca baja que se le pone detrás casi no se ve desde la cámara.
## Cada pareja: [clip sentado, clip levantarse, ¿roca?, desde, hasta (s del clip de levantarse a usar; hasta 0 = entero), mezcla cruzada del sentado al levantarse (s)].
## 1/12 (Pablo, «arréglalo»): Stand_Up_2 parte TUMBADO y sus primeros ~4 s son un arrastrarse (cadera a 0,09 con el sentado a 0,17: el cuerpo se hundía a la mitad de la altura de la cadera sentado). Se usa solo el tramo 4,0-6,2 s
## (cadera 0,24 → 0,97: ya nunca por debajo del sentado) con una mezcla cruzada de 0,5 s desde el sentado. Medido en `docs/capturas/jefe_elemental/sentado_cand_par_*`.
const SENTADO_PAREJAS: Array = [["Mixamo_ElemSentado", "Mixamo_ElemIncorpora", false, 4.0, 6.2, 0.5], ["Mixamo_ElemSentado2", "Mixamo_ElemIncorpora2", true, 0.0, 0.0, 0.15]]

static var SENTADO_PAREJA: int = 0              ## cuál de SENTADO_PAREJAS se usa (0 = sentado en el suelo, elegida; 1 = cuclillas sobre una roca, alternativa)

const SENTADO_GIRO: float = 0.0                 ## ° de giro del modelo sentado (0 = mira al sur, hacia la entrada de la arena)

const T_LEVANTARSE_MAX: float = 3.0             ## s: tope de lo que dura el levantarse (más largo se acelera)

const POLVO_SENTADO: float = 0.6                ## radio del golpe de polvo al empezar a levantarse sentado (0 = sin polvo; el grande de los otros modos lo tapaba entero)

const SENTADO_MEZCLA_IDLE: float = 0.35         ## s de mezcla del final del levantarse al idle de pie

const ROCA_PIEZA: String = "roca_musgo_g"       ## PiezaBosque3D de la roca baja (1,2 × 0,8 × 0,94)

const ROCA_ESCALA: float = 1.9                  ## × su tamaño (a 1,9 queda con ~1,5 u de alto y 2,3 de ancho: asoma por los lados del cuerpo en cuclillas)

const ROCA_DETRAS: float = 0.45                 ## u detrás de él (en dirección contraria a su mirada)

## 6/12 (Pablo; DIARIO 6/12, MS-207): el DESPERTAR sigue TRAMO A TRAMO el vídeo de referencia (Downloads\kling_20261206_VIDEO_A_large_fo_5072_0.mp4; hojas en
## Documents\magic-symbols\referencia_elemental\): dormido → levanta la cabeza → se incorpora apoyando los puños → pausa AGACHADO con las manos abajo → se YERGUE del todo →
## cae EN GUARDIA (de frente, piernas abiertas, puños arriba con los codos doblados) y el rótulo entra con el golpe de la guardia. Siempre de frente: sin rugidos ni giros.
## Los clips son de Mixamo (ClipsFamilia.FUENTE_ELEMENTAL_SENTADO); la cabeza levantada y la guardia no existen en ninguna librería: son poses propias (PosesElemental).
## GUARDIA = false: lo de antes (levantarse, idle y rótulo tras T_PRIMER_PLANO).
static var GUARDIA: bool = true

## El guion desde que EMPIEZA A LEVANTARSE (acabado el cierre de las bocas). Cada tramo: [s de entrada, estado del árbol, clip, desde, hasta (s del clip; 0 = entero),
## velocidad, mezcla de entrada (s), bucle (Animation.LoopMode)]. Entre paréntesis, el instante del vídeo al que corresponde (el vídeo empieza 2,0 s antes: dormido y despertar).
static var GUION: Array = [
	[0.00, "idle_incorpora", "Elem_Despertar", 0.0, 0.0, 1.0, 0.3, Animation.LOOP_NONE],            # (2,0-7,3) TODO el despertar en un solo clip continuo (sin empalmes)
	[5.30, "idle_guardia", "Elem_Guardia", 0.0, 0.0, 1.0, 0.35, Animation.LOOP_LINEAR],             # (7,3…) aguanta la guardia
]

static var GUION_T_PRIMER_PLANO: float = 2.55   ## s del guion en que la cámara cierra el zoom (ya agachado): acaba la fase APARICIÓN de la secuencia

static var GUION_T_GOLPE: float = 4.78          ## s del guion del pisotón de la guardia (temblor y polvo): el golpe más fuerte del audio del vídeo (6,78 s)

static var GUION_T_ROTULO: float = 5.3          ## s del guion en que entra el rótulo (ya asentado en guardia)

## 7/12 (Pablo: «usa el sonido del vídeo para tener un punto de partida»): los TIEMPOS salen de los golpes del audio del vídeo de referencia (medidos con un detector de
## ataques; s del vídeo): 2,74 planta el puño de lado · 3,50 carga el peso · 3,82 planta el otro puño · 4,55 asienta los pies agachado · 6,78 pisotón al caer en guardia.
## Entre 4,55 y 5,8 hay silencio (aguanta agachado) y de 5,8 a 6,6 un sonido que crece (se encoge y sube). El guion empieza en el 2,0 del vídeo (`VIDEO_T_GUION`).
## Apoyos que se MARCAN con polvo y un golpe sordo: [s del guion, radio del polvo, cuál ("lado" = el puño del apoyo lateral, "otro" = el otro puño, "dos", "pies"), dB].
static var GUION_APOYOS: Array = [[0.74, 0.35, "lado", -8.0], [1.50, 0.22, "lado", -14.0], [1.82, 0.35, "otro", -8.0], [2.55, 0.45, "pies", -5.0]]

static var VIDEO_T_GUION: float = 2.0           ## s del vídeo en que empieza a moverse el cuerpo (= el 0 del guion)

## El audio del vídeo de referencia, tal cual, como pista PROVISIONAL del despertar (para oír que cada golpe cae con su gesto). Con él sonando no suenan los golpes propios.
## false (o sin el archivo) = suenan los golpes propios de `GUION_APOYOS` y `GUION_T_GOLPE`.
static var SONIDO_REFERENCIA: bool = true

static var SONIDO_REFERENCIA_RUTA: String = "res://audio/referencia/elemental_despertar_ref.wav"

static var SONIDO_REFERENCIA_DB: float = -3.0

## 6/12 (Pablo: «los ojos, estoy de acuerdo»; vídeo 0,5-2,0): al despertar se le ENCIENDEN los ojos y la gema del pecho. Son destellos aditivos pegados a los huesos
## (la textura del modelo no se toca): suben, aguantan y bajan hasta un resto. Posiciones en el espacio del hueso (ojo IZQUIERDO; el derecho, en espejo de X).
static var LUCES: bool = true

static var LUZ_COLOR: Color = Color(0.5, 1.0, 0.3)

static var LUZ_OJO: Vector3 = Vector3(0.047, 0.097, 0.215)     ## en mixamorig_Head

static var LUZ_OJO_TAM: float = 0.15

## 7/12 (Pablo: «revisa la posición del brillo verde de los ojos»): medido con cámaras ortográficas sobre la malla (antes estaba 0,08 u por DETRÁS de la cara: con la cámara alta
## del juego caía sobre la boca, y de lado flotaba fuera de la cabeza) y más pequeño (antes ~5 veces el ojo). Cada destello mira hacia `LUZ_*_NORMAL` (en el espacio del hueso)
## y se apaga cuando esa cara no mira a la cámara (`LUZ_CARA_*`, coseno): sin esto el ojo del otro lado se veía a través de la cabeza.
static var LUZ_OJO_NORMAL: Vector3 = Vector3(0.5, 0.3, 0.8)    ## del ojo izquierdo; el derecho, en espejo

static var LUZ_GEMA_NORMAL: Vector3 = Vector3(0.0, 0.0, 1.0)

static var LUZ_CARA_DESDE: float = 0.2

static var LUZ_CARA_HASTA: float = 0.45

static var LUZ_GEMA: Vector3 = Vector3(0.0, -0.03, 0.27)      ## en mixamorig_Spine2

static var LUZ_GEMA_TAM: float = 0.36

static var LUZ_T: float = 0.3                   ## s desde el disparo en que empiezan a encenderse (con la cabeza)

static var LUZ_SUBE: float = 0.45

static var LUZ_AGUANTA: float = 0.9

static var LUZ_BAJA: float = 1.4

static var LUZ_PICO: float = 1.0                ## intensidad en lo más alto (0-1 o más)

static var LUZ_RESTO: float = 0.0               ## intensidad con la que se quedan (0 = se apagan del todo; ojo: el destello se ve a través del cuerpo, de espaldas se notaría)

var _luces: Array = []

var _audio_ref: AudioStreamPlayer = null

var _ref_sonando: bool = false

## ¿Esta vez sigue el guion? (modo sentado, interruptor puesto y todos sus clips en el modelo, con las dos poses propias ya creadas).
func _con_guardia() -> bool:
	if not GUARDIA or modo_aparicion != "sentado":
		return false
	var ap: AnimationPlayer = _ap_pj()
	if ap == null:
		return false
	_crear_poses()
	for tramo in GUION:
		if not ap.has_animation(String(tramo[2])):
			return false
	return true

## Crea (una vez por modelo) las dos poses propias y las añade a su AnimationPlayer: «Elem_SentadoDespierto» (el sentado con la cabeza levantada) y «Elem_Guardia».
func _crear_poses() -> void:
	var ap: AnimationPlayer = _ap_pj()
	if ap != null:
		crear_poses(ap, _c.pj.get("_modelo") as Node3D, String(_clips_sentado()[0]))

## (anfitrión) Lo que dura el primer plano hasta el rótulo. -1 = que mande SecuenciaJefe.T_PRIMER_PLANO.
func seq_duracion_primer_plano() -> float:
	return maxf(GUION_T_ROTULO - GUION_T_PRIMER_PLANO, 0.1) if _con_guardia() else -1.0

## Pide el tramo `tramo` de GUION al árbol de animación.
func _pedir_tramo(tramo: Array) -> void:
	var c: Combate3D = _c
	if c == null or not is_instance_valid(c) or c.pj == null or c.pj.arbol() == null:
		return
	c._t_anim = 1.0e9                            # `_animar` no le pide nada hasta que se abre el combate (`seq_abrir` lo pone a cero)
	c.pj.set_velocidad_animacion(1.0, false)
	c.pj.arbol().pedir(String(tramo[1]), String(tramo[2]), {"desde": float(tramo[3]), "hasta": float(tramo[4]), "vel": float(tramo[5]), "mezcla": float(tramo[6]), "bucle": int(tramo[7])})   # SIN «reiniciar»: con él `ArbolAnimPj._viajar` corta en seco y la mezcla no se aplica (7/12)
	c.pj.animacion_actual = String(tramo[1]).trim_prefix("idle_")

## Lanza el guion entero (cada tramo a su hora) y el golpe de la guardia.
func _tocar_guion() -> void:
	var c: Combate3D = _c
	if _tw_guardia != null and _tw_guardia.is_valid():
		_tw_guardia.kill()
	_tw_guardia = c.create_tween().set_parallel(true)
	for tramo in GUION:
		if float(tramo[0]) <= 0.0:
			_pedir_tramo(tramo)
		else:
			_tw_guardia.tween_callback(_pedir_tramo.bind(tramo)).set_delay(float(tramo[0]))
	_tw_guardia.tween_callback(func() -> void:
		if TEMBLOR_GUARDIA > 0.0:
			Sensacion3D.temblor_cuerpo_grande(c, TEMBLOR_GUARDIA)
		_marcar_apoyo(POLVO_SENTADO, "pies", -2.0)).set_delay(GUION_T_GOLPE)
	for ap_ in GUION_APOYOS:
		_tw_guardia.tween_callback(_marcar_apoyo.bind(float(ap_[1]), String(ap_[2]), float(ap_[3]))).set_delay(float(ap_[0]))

## Polvo y golpe sordo donde apoya (`cual`: "lado" = el puño del apoyo lateral; "otro" = el otro puño; "dos" = los dos; "pies"). El sitio se lee del hueso en ese instante.
func _marcar_apoyo(radio: float, cual: String, db: float = -9.0) -> void:
	var c: Combate3D = _c
	if c == null or not is_instance_valid(c) or c.pj == null:
		return
	var sks: Array[Node] = (c.pj.get("_modelo") as Node3D).find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var izq: bool = INCORPORA_LADO >= 0.0
	var huesos: Array = []
	match cual:
		"lado": huesos = ["mixamorig_%sHand" % ("Left" if izq else "Right")]
		"otro": huesos = ["mixamorig_%sHand" % ("Right" if izq else "Left")]
		"dos": huesos = ["mixamorig_LeftHand", "mixamorig_RightHand"]
		_: huesos = ["mixamorig_LeftFoot", "mixamorig_RightFoot"]
	for h in huesos:
		var b: int = sk.find_bone(String(h))
		if b < 0:
			continue
		var m: Vector3 = sk.global_transform * sk.get_bone_global_pose(b).origin
		Sensacion3D.polvo(c.mundo, Vector3(m.x, c.position.y, m.z), radio)
	if not _ref_sonando:
		Sfx3D.play(c, "elemental_presentacion_peso", db)

## Pone a sonar el audio del vídeo de referencia desde el instante que corresponde al disparo de la secuencia. Devuelve si suena.
func _tocar_referencia() -> bool:
	var c: Combate3D = _c
	if not SONIDO_REFERENCIA or c == null:
		return false
	var s: AudioStream = null
	if ResourceLoader.exists(SONIDO_REFERENCIA_RUTA):
		s = load(SONIDO_REFERENCIA_RUTA) as AudioStream
	elif FileAccess.file_exists(SONIDO_REFERENCIA_RUTA):
		s = AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(SONIDO_REFERENCIA_RUTA))
	if s == null:
		return false
	if _audio_ref == null or not is_instance_valid(_audio_ref):
		_audio_ref = AudioStreamPlayer.new()
		_audio_ref.bus = &"Mundo"     # 7/12 (mezcla A): antes iba a Master y el menú no la bajaba
		c.add_child(_audio_ref)
	_audio_ref.stream = s
	_audio_ref.volume_db = SONIDO_REFERENCIA_DB
	var desde: float = VIDEO_T_GUION - SecuenciaJefe.T_CIERRE      # el guion empieza al acabar el cierre de las bocas
	if desde >= 0.0:
		_audio_ref.play(desde)
	else:
		c.create_tween().tween_callback(_audio_ref.play).set_delay(-desde)
	return true

## Los nudillos quedan plantados al final del despertar. Ambos brazos
## comparten tiempos y objetivos en espejo hasta el contacto con el suelo.
func _crear_golpe_frontera(ap: AnimationPlayer) -> void:
	if ap.has_animation("Elem_GolpeFrontera"):
		return
	var sk := _c.pj._esqueleto()
	var base := ap.get_animation(POSE_BASE_CLIP)
	var apoyo := PosesElemental.muestrear(sk,ap.get_animation("Elem_Despertar"),2.55)
	var carga := _pose_de_pie(sk,base,POSE_BASE_T,-0.09,19,-9,
		Vector3(0.54,0.69,0.82),false,Vector3(0.8,-0.32,-0.41),Vector3(-0.09,-0.56,0.82))
	var sube := _pose_de_pie(sk,base,POSE_BASE_T,0.01,-2,-6,
		Vector3(0.67,1.19,0.68),false,Vector3(0.74,-0.48,-0.42),Vector3(-0.13,0.17,0.92))
	var alza := _pose_de_pie(sk,base,POSE_BASE_T,0.03,-12,-4,
		Vector3(0.52,1.61,0.49),false,Vector3(0.82,0.10,-0.31),Vector3(-0.18,0.53,0.67))
	var golpe := _pose_de_pie(sk,base,POSE_BASE_T,-0.24,61,-36,
		Vector3(0.51,PUNO_SUELO_Y,0.72),false,AGACHADO_CODO,AGACHADO_PUNO_DIR)
	var guardia := _pose_guardia(sk,base,0,0,0)
	var claves := [[0.0,apoyo],[0.40,apoyo],[0.63,carga],[0.86,sube],[1.16,alza],
		[1.30,alza],[1.64,golpe,CURVA_GOLPE,true],[1.84,golpe],[2.25,guardia]]
	ap.get_animation_library("").add_animation("Elem_GolpeFrontera",PosesElemental.clip_de_claves(sk,claves,0.065))

## Al dispararse la secuencia (aún sentado, mientras se cierran las bocas): levanta la cabeza.
func _al_disparar_secuencia() -> void:
	if not _sentado or not _con_guardia():
		return
	var c: Combate3D = _c
	var ap: AnimationPlayer = _ap_pj()
	if ap == null or not ap.has_animation("Elem_SentadoDespierto"):
		return
	# La puerta identifica la arena de la ruta. Los demás mapas conservan su guion.
	var puerta := c.mundo.find_child("jefe1_puerta",true,false) as Node3D
	if not secuencia.corta and puerta != null and c.get_viewport().get_camera_3d() != null:
		_crear_golpe_frontera(ap)
		secuencia.frontera = preload("res://enemigos/intro_frontera.gd").new()
		secuencia.add_child(secuencia.frontera)
		secuencia.frontera.preparar(c, puerta)
		return
	_ref_sonando = _tocar_referencia()
	var tw: Tween = c.create_tween()
	tw.tween_interval(DESPIERTA_T)
	tw.tween_callback(func() -> void:
		if _sentado and c.pj != null and c.pj.arbol() != null:
			c.pj.arbol().pedir("idle_despierto", "Elem_SentadoDespierto", {"bucle": Animation.LOOP_LINEAR, "vel": 1.0, "mezcla": DESPIERTA_MEZCLA}))   # sin «reiniciar»: la cabeza sube con la mezcla, no de golpe
	if LUCES:
		if _luces.is_empty():
			_luces = crear_luces(c.pj.get("_modelo") as Node3D)
		var tl: Tween = c.create_tween()
		tl.tween_interval(LUZ_T)
		tl.tween_method(func(v: float) -> void: poner_luces(_luces, v), 0.0, LUZ_PICO, LUZ_SUBE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tl.tween_interval(LUZ_AGUANTA)
		tl.tween_method(func(v: float) -> void: poner_luces(_luces, v), LUZ_PICO, LUZ_RESTO, LUZ_BAJA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Los destellos de ojos y gema del `modelo` (apagados): [MeshInstance3D, …]. Estática para que la usen también las herramientas de captura.
static func crear_luces(modelo: Node3D) -> Array:
	var res: Array = []
	if modelo == null:
		return res
	var sks: Array[Node] = modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return res
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var esp: Vector3 = Vector3(-1.0, 1.0, 1.0)
	for d in [["mixamorig_Head", LUZ_OJO, LUZ_OJO_TAM, LUZ_OJO_NORMAL], ["mixamorig_Head", LUZ_OJO * esp, LUZ_OJO_TAM, LUZ_OJO_NORMAL * esp], ["mixamorig_Spine2", LUZ_GEMA, LUZ_GEMA_TAM, LUZ_GEMA_NORMAL]]:
		if sk.find_bone(String(d[0])) < 0:
			continue
		var ba := BoneAttachment3D.new()
		ba.bone_name = String(d[0])
		sk.add_child(ba)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(d[2])
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = _shader_luz()
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("color", Color(LUZ_COLOR.r, LUZ_COLOR.g, LUZ_COLOR.b, 0.0))
		m.set_shader_parameter("normal_local", (d[3] as Vector3).normalized())
		m.set_shader_parameter("cara", Vector2(LUZ_CARA_DESDE, LUZ_CARA_HASTA))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = d[1] as Vector3
		mi.visible = false
		ba.add_child(mi)
		res.append(mi)
	return res

## Intensidad `v` (0 = apagados) de los destellos de `crear_luces`.
static func poner_luces(luces: Array, v: float) -> void:
	for l in luces:
		if not is_instance_valid(l):
			continue
		var mi: MeshInstance3D = l as MeshInstance3D
		mi.visible = v > 0.005
		(mi.material_override as ShaderMaterial).set_shader_parameter("color", Color(LUZ_COLOR.r * v, LUZ_COLOR.g * v, LUZ_COLOR.b * v, clampf(v, 0.0, 1.0)))

static var _shader_luz_cache: Shader = null

## El destello: billboard aditivo SIN prueba de profundidad (los ojos están hundidos en la cara y la propia cabeza se lo comería) que se apaga cuando su cara
## (`normal_local`, en el espacio del hueso) deja de mirar a la cámara.
static func _shader_luz() -> Shader:
	if _shader_luz_cache == null:
		_shader_luz_cache = Shader.new()
		_shader_luz_cache.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear;
uniform vec4 color : source_color = vec4(0.5, 1.0, 0.3, 0.0);
uniform vec3 normal_local = vec3(0.0, 0.0, 1.0);
uniform vec2 cara = vec2(0.2, 0.45);
varying float mira;
void vertex() {
	vec3 n = normalize((MODEL_MATRIX * vec4(normal_local, 0.0)).xyz);
	vec3 a_cam = normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	mira = smoothstep(cara.x, cara.y, dot(n, a_cam));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = color.rgb * t.rgb;
	ALPHA = color.a * t.a * mira;
}
"""
	return _shader_luz_cache

func _clips_sentado() -> Array:
	return SENTADO_PAREJAS[clampi(SENTADO_PAREJA, 0, SENTADO_PAREJAS.size() - 1)]

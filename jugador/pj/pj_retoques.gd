# Pj3D · retoques de clips al cargar: clips de familia y extra, cadera en su sitio, nado, pasos más cortos y correcciones de postura.
extends "res://jugador/pj/pj_equipo.gd"

## Modelos sin animaciones propias (elfo_base, de Tripo): se les monta un AnimationPlayer con los clips de su familia, traducidos a su esqueleto
## (ClipsFamilia, PLAN_RIGGING §3.6). Devuelve null si el GLB no tiene familia o no se pudo.
func _poner_clips_de_familia(glb_id: String) -> AnimationPlayer:
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	ClipsFamilia.variante = _variante_clips()
	var clips: Dictionary = {}
	if glb_id == AnimacionesChaman.GLB:
		# Chamán goblin: los clips de Marimanta y del goblin guerrero traducidos a su esqueleto (ClipsFamilia) y los dos del ritual, generados por código.
		var sk_c: Skeleton3D = sks[0] as Skeleton3D
		clips = ClipsFamilia.clips_para(glb_id, _modelo, sk_c).duplicate()
		var propios: Dictionary = AnimacionesChaman.construir(sk_c, String(_modelo.get_path_to(sk_c)) + ":")
		for nombre in propios:
			clips[nombre] = propios[nombre]
		# 27/12/2026: los del chamán y el druida (algunos son capas sobre el Running / Walking ya traducidos).
		var otros: Dictionary = AnimacionesChamanDruida.construir(sk_c, String(_modelo.get_path_to(sk_c)) + ":", clips)
		for nombre in otros:
			clips[nombre] = otros[nombre]
	elif glb_id == AnimacionesGolem.GLB:
		# Gólem de piedra: todos sus clips (golpe con los dos puños incluido) se generan por código; no hay familia de la que traerlos.
		var sk_g: Skeleton3D = sks[0] as Skeleton3D
		clips = AnimacionesGolem.construir(sk_g, String(_modelo.get_path_to(sk_g)) + ":")
	else:
		# Dos variantes pueden compartir GLB y querer clips DISTINTOS (la Santa Compaña: el de la cruz anda como quien lleva una
		# lanza y el de la vela no), así que primero se mira si hay fuentes para el id del personaje y si no, para su modelo.
		var clave: String = id if ClipsFamilia.tiene_fuente(id) else glb_id
		if not ClipsFamilia.tiene_fuente(clave):
			return null
		clips = ClipsFamilia.clips_para(clave, _modelo, sks[0] as Skeleton3D)
	if clips.is_empty():
		push_warning("Pj3D[%s]: no se pudieron traer los clips de la familia" % id)
		return null
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	_modelo.add_child(ap)
	ap.root_node = NodePath("..")
	var lib := AnimationLibrary.new()
	for nombre in clips.keys():
		lib.add_animation(nombre, clips[nombre] as Animation)
	ap.add_animation_library("", lib)
	return ap

## Modelos que traen sus propios clips y reciben otros de más (la elfa jugadora: abrir_cofre, agacharse, ofrecer, saludo, empujar; ClipsFamilia.EXTRAS), traducidos a su esqueleto.
func _poner_clips_extra(ap: AnimationPlayer) -> void:
	if not ClipsFamilia.tiene_extras(glb_de(id)):
		return
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	ClipsFamilia.variante = _variante_clips()
	var clips: Dictionary = ClipsFamilia.extras_para(glb_de(id), _modelo, sks[0] as Skeleton3D, ap)
	var lib: AnimationLibrary = ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		ap.add_animation_library("", lib)
	for nombre in clips.keys():
		if not lib.has_animation(nombre):
			lib.add_animation(nombre, clips[nombre] as Animation)
	if (sks[0] as Skeleton3D).find_bone("honda_mano") >= 0:      # 28/12: los clips prestados no traen la honda del hondero y salía tiesa; se le hornea colgando
		preload("res://jugador/honda_colgante_3d.gd").colgar(ap, sks[0] as Skeleton3D)
		preload("res://jugador/piedras_hondero_3d.gd").poner(sks[0] as Skeleton3D)     # 28/12: las piedras del zurrón, la mano y la honda

## 11/10 (Pablo, con un vídeo de un gato real de referencia: «no adelantaría tanto las patas»): personajes cuyas patas se estiran
## demasiado al andar. id -> [rol del clip, factor, huesos de las patas]. Cada hueso de la lista gira solo `factor` de lo que giraba
## respecto a su postura MEDIA del ciclo: mismo ritmo y misma postura de fondo, pero pasos más cortos y patas más debajo del cuerpo.
## Los huesos del gato (Meshy los llama Bone_0xx) se sacaron midiendo el esqueleto: delanteras 030-027 y 035-032, traseras 009-006 y
## 014-011 (las que más giran en `walk`: 26°, 34°, 46° y 22° de la cadera a la pata).
const PASO_CORTO: Dictionary = {
	# 11/10 (ajustado con Pablo en el laboratorio LabGato3D): [rol, factor delanteras, factor traseras, factor resto, huesos delanteros,
	# huesos traseros, factor propio por hueso (opcional), extras (opcional)]. «Resto» = columna, cola, cabeza... (todo hueso con rotación que no sea de pata).
	"gato_guardabosques": ["walk", 0.23, 0.53, 0.50,
		["Bone_030", "Bone_029", "Bone_028", "Bone_027", "Bone_035", "Bone_034", "Bone_033", "Bone_032"],
		["Bone_009", "Bone_008", "Bone_007", "Bone_006", "Bone_014", "Bone_013", "Bone_012", "Bone_011"],
		# Factor propio por hueso: pisa al del grupo. Articulaciones de las patas a 0,35 (con factores bajos quedaban rígidas como palos);
		# cuello (025) y cabeza (024) a 0,25 para que la cabeza vaya estable (tutorial de Rusty Animator, «cat walk cycle»).
		{"Bone_029": 0.35, "Bone_034": 0.35, "Bone_028": 0.35, "Bone_033": 0.35,
		"Bone_008": 0.35, "Bone_013": 0.35, "Bone_007": 0.35, "Bone_012": 0.35, "Bone_025": 0.25, "Bone_024": 0.25},
		# Extras (11/10, «lockeado» por Pablo en LabGato3D; los números salen de allí, ver lab_gato_3d.gd):
		# · vaiven: grados que la articulación se DOBLA de más y vuelve, una vez por ciclo, con el máximo cuando su pie va por el aire
		#   (como en el vídeo de referencia: la muñeca se pliega al levantar la mano). Codo 028/033, muñeca 027/032, corvejón 007/012.
		# · eje: eje (espacio del padre) en que ese hueso dobla, medido; las dos patas de cada par van en espejo. Sin entrada = X.
		# · fase: momento del ciclo en que el pie de esa pata está más alto (medido en el clip walk).
		# · cola / retraso_cola: cada hueso de la cola, de la base a la punta, va retraso_cola (fracción del ciclo) más tarde que el anterior.
		{"vaiven": {"Bone_027": 35.0, "Bone_032": 35.0, "Bone_028": 15.0, "Bone_033": 15.0, "Bone_007": 25.0, "Bone_012": 25.0},
		"eje": {"Bone_028": Vector3(-29.1, 0.0, 9.1), "Bone_033": Vector3(-17.5, 0.0, 21.1), "Bone_032": Vector3(-2.4, 0.0, 28.4),
			"Bone_027": Vector3(-24.2, 0.0, 17.1), "Bone_007": Vector3(-28.9, 0.0, 9.0), "Bone_012": Vector3(-29.6, 0.0, 3.1)},
		"fase": {"Bone_028": 0.25, "Bone_027": 0.25, "Bone_012": 0.25, "Bone_033": 0.72, "Bone_032": 0.72, "Bone_007": 0.72},
		"cola": ["Bone_023", "Bone_022", "Bone_021", "Bone_020", "Bone_019", "Bone_018", "Bone_017", "Bone_016", "Bone_015"],
		"retraso_cola": 0.03}],
}

## Factor de zancada por personaje y clip (12/10, Pablo con LabHumanoide3D): id -> {clip: {grupo: factor}}. Cada hueso del grupo gira solo
## `factor` de lo que se aleja de su postura media del ciclo (media.slerp(original, factor)): 1 = el clip tal cual, 0 = quieto. Los grupos se
## deducen del esqueleto: lo que cuelga de un UpLeg es «piernas», de un Shoulder «brazos», lo demás «resto». Es la misma cuenta del
## laboratorio, y se aplica ANTES de CORRECCION_POSTURA (el giro fijo va encima, como allí). El nombre del clip es el del GLB (exacto).
const FACTOR_ZANCADA: Dictionary = {
	"woodland_wanderer": {"Walking": {"brazos": 0.44}},
	# 10/11 (Pablo, LabHumanoide3D): el portador de la cruz mueve algo más los brazos al andar (su «Walking» es el Spear_Walk).
	"santa_compana_cruz": {"Walking": {"brazos": 1.26}},
	# 3/12 (Pablo, jugadora nueva: «revisa el paso, quizás es muy amplio; haz que las piernas lleguen un poco menos lejos; cuando corre la distancia de paso
	# está bien»): solo al andar. Con pasos más cortos el clip va más deprisa en VEL_CLIP_PJ (1,6 / ZANCADA_ANDAR_INT) para que los pies no patinen.
	"jugadora_intermedia": {"walk": {"piernas": ZANCADA_ANDAR_INT}},
}

func _aplicar_factor_zancada() -> void:
	if _ap == null or not FACTOR_ZANCADA.has(id):
		return
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var por_clip: Dictionary = FACTOR_ZANCADA[id]
	for clave in por_clip.keys():
		# El nombre exacto del clip o (3/12) su rol («walk»): los clips traducidos por ClipsFamilia llevan el nombre de la fuente.
		var nombre: String = String(clave) if _ap.has_animation(String(clave)) else _buscar_clip(String(clave))
		if nombre == "" or not _ap.has_animation(nombre):
			continue
		var an: Animation = _ap.get_animation(nombre)
		if an.has_meta("factor_zancada"):
			continue          # el clip es del recurso importado (compartido): una sola vez aunque haya dos instancias
		an.set_meta("factor_zancada", true)
		var factores: Dictionary = por_clip[clave]
		for t in range(an.get_track_count()):
			if an.track_get_type(t) != Animation.TYPE_ROTATION_3D or an.track_get_key_count(t) < 2:
				continue
			var hueso: String = str(an.track_get_path(t)).get_slice(":", 1)
			var grupo: String = "resto"
			var b: int = sk.find_bone(hueso)
			while b >= 0:
				var n: String = sk.get_bone_name(b)
				if n.ends_with("UpLeg"):
					grupo = "piernas"
					break
				if n.ends_with("Shoulder"):
					grupo = "brazos"
					break
				b = sk.get_bone_parent(b)
			if not factores.has(grupo):
				continue
			var k: float = float(factores[grupo])
			var qs: Array = []
			for i in range(an.track_get_key_count(t)):
				qs.append(an.track_get_key_value(t, i))
			var q0: Quaternion = qs[0]
			var suma := Vector4.ZERO
			for q in qs:
				var qq: Quaternion = q
				if qq.dot(q0) < 0.0:
					qq = Quaternion(-qq.x, -qq.y, -qq.z, -qq.w)      # mismo giro en el otro hemisferio: para promediar bien
				suma += Vector4(qq.x, qq.y, qq.z, qq.w)
			var media: Quaternion = Quaternion(suma.x, suma.y, suma.z, suma.w).normalized()
			for i in range(qs.size()):
				an.track_set_key_value(t, i, media.slerp(qs[i] as Quaternion, k))

## Corrección de postura por personaje (11/10, Pablo con LabGrandmaster3D): id -> {hueso: giro fijo en grados X, Y, Z}. Se aplica a
## TODOS los clips del personaje: q_nueva = giro · q_clip (giro en el espacio del hueso padre, mismo orden de ejes que Quaternion.from_euler,
## igual que el laboratorio). Arregla la postura del modelo de Meshy sin tocar el GLB, así que sobrevive a re-exportarlo.
const CORRECCION_POSTURA: Dictionary = {
	# 3/12 (Pablo, panel del LabHumanoide3D en modo «como el juego», todos los clips): la jugadora nueva endereza levemente la cabeza.
	"jugadora_intermedia": {
		"mixamorig_Head": Vector3(-6.5, 0.0, 0.0),
	},
	# Santa Compaña (9/11, Pablo: «los brazos están muy pegados al cuerpo, tienen que estar más separados»). Medido con
	# herramientas/medidas_giro_brazo.gd sobre este esqueleto: con los brazos colgando, CUALQUIER giro del hueso Arm los levanta,
	# y el eje X es el que más los separa por grado (a 25° abre 0,111 y sube 0,119; el eje Y abre más, 0,149, pero sube 0,271).
	# 9/11: el brazo DERECHO sale del panel del LabHumanoide3D (Pablo), que es como se resolvió Marimanta. Sustituye al ajuste
	# anterior de 14° en el hombro: el giro de RightShoulder ya abre el brazo, y el del antebrazo (80,5° en Y) es el que lo dobla
	# para sostener el bastón, que es lo que no conseguí midiendo.
	"santa_compana_cruz": {
		# 10/11 (Pablo: «he tocado un poco el hombro derecho»): +38 en el panel. OJO al leer el panel: en modo «como el juego» parte
		# de CERO y va ENCIMA de esta tabla (lab_humanoide_3d.gd lo dice), así que sus números se SUMAN a los de aquí cuando son del
		# mismo eje, no los sustituyen: −70 + 38 = −32.
		"mixamorig_RightShoulder": Vector3(-32.0, 0.0, 0.0),
		"mixamorig_RightArm": Vector3(2.0, -3.0, -1.5),
		"mixamorig_RightForeArm": Vector3(18.5, 80.5, -12.0),
		"mixamorig_RightHand": Vector3(12.0, 0.0, -0.5),
		"mixamorig_LeftArm": Vector3(14.0, 0.0, 0.0),
	},
	# 9/11: el de la vela también sale del panel del LabHumanoide3D (Pablo), con la postura de «sostener una bandera». El brazo
	# derecho se abre desde el HOMBRO (RightShoulder −37,5) y el codo solo lo acompaña (−5): medido con medidas_giro_brazo.gd,
	# en este esqueleto NINGÚN eje del antebrazo sube la mano más de 0,015 a 25°, así que el codo no es donde hay que tocar y
	# mis intentos de doblarlo (RightArm −30, codo +22 en X) no valían.
	"santa_compana_vela": {
		"mixamorig_LeftShoulder": Vector3(17.0, 0.0, -2.0),
		"mixamorig_RightShoulder": Vector3(-37.5, 0.0, 0.0),
		"mixamorig_RightForeArm": Vector3(-5.0, 0.0, 0.0),
	},
	"woodland_wanderer": {
		"mixamorig_LeftShoulder": Vector3(0.0, 19.0, 0.0),
		"mixamorig_LeftHand": Vector3(0.0, 0.0, 31.5),
		"mixamorig_RightArm": Vector3(4.5, 12.0, -3.5),
		"mixamorig_RightHand": Vector3(0.0, -25.0, -35.0),
		"mixamorig_RightShoulder": Vector3(0.0, -12.5, -0.5),
	},
	"grandmaster": {
		"mixamorig_LeftUpLeg": Vector3(7.0, 0.0, 0.0),
		"mixamorig_LeftLeg": Vector3(4.0, 8.5, 0.0),
		"mixamorig_LeftToeBase": Vector3(22.5, 0.0, -18.5),
		"mixamorig_RightFoot": Vector3(28.0, 0.0, 35.0),
		"mixamorig_RightToeBase": Vector3(13.5, 1.0, 32.0),
		"mixamorig_RightToe_End": Vector3(0.0, 0.0, 14.5),
	},
	# Marimanta (5/11, Pablo con LabHumanoide3D en modo juego, Idle_02): la mano derecha girada para que el puño agarre el bastón de frente.
	"marimanta": {
		"mixamorig_RightHand": Vector3(-3.5, -11.5, -40.5),
		"mixamorig_RightHandThumb2": Vector3(1.5, 4.0, 0.0),
		"mixamorig_RightHandIndex2": Vector3(0.0, 0.5, 0.0),
	},
}

func _corregir_postura() -> void:
	if _ap == null or not CORRECCION_POSTURA.has(id):
		return
	var giros: Dictionary = CORRECCION_POSTURA[id]
	for nombre in _ap.get_animation_list():
		var an: Animation = _ap.get_animation(nombre)
		if an.has_meta("postura_corregida"):
			continue          # el clip es del recurso importado (compartido): una sola vez aunque haya dos instancias
		an.set_meta("postura_corregida", true)
		for t in range(an.get_track_count()):
			if an.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var hueso: String = str(an.track_get_path(t)).get_slice(":", 1)
			if not giros.has(hueso):
				continue
			var g: Vector3 = giros[hueso]
			var extra: Quaternion = Quaternion.from_euler(Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z)))
			for i in range(an.track_get_key_count(t)):
				an.track_set_key_value(t, i, extra * (an.track_get_key_value(t, i) as Quaternion))

## 15/12 (Pablo: «hay cabeceos poco naturales» → «sí, suavízalos»): CABEZA MÁS QUIETA AL ANDAR Y AL CORRER. Medido con herramientas/medir_cabeza_marcha.gd: andando
## la cabeza cabeceaba 5,6° en cada paso y corriendo iba a 17–22° de como va quieta (y al arrancar o parar recorría esos 20° en pocos fotogramas); con la capucha
## grande se nota mucho. Aquí la cabeza de los clips `walk` y `run` se acerca a como va en `idle`, medida RESPECTO AL CUERPO (no respecto al cuello: amortiguar
## el giro local quita la compensación del vaivén del tronco y la cabeza oscila más de lado; probado): en cada clave, el giro de la cabeza visto desde la raíz
## del esqueleto queda a CALMA_CABEZA del camino entre el de quieta (0) y el del clip (1), y de ahí se despeja el giro local. Solo los personajes de la tabla.
const CALMA_CABEZA: Dictionary = {"jugadora_intermedia": 0.4}

func _calmar_cabeza() -> void:
	if _ap == null or _modelo == null or not CALMA_CABEZA.has(id):
		return
	var k: float = float(CALMA_CABEZA[id])
	var quieta: String = _buscar_clip("idle")
	var sks: Array = _modelo.find_children("*", "Skeleton3D", true, false)
	if quieta == "" or sks.is_empty():
		return
	var sk: Skeleton3D = sks[0]
	var cabeza: int = -1
	for b in sk.get_bone_count():
		if sk.get_bone_name(b).ends_with("Head"):
			cabeza = b
	if cabeza < 0 or sk.get_bone_parent(cabeza) < 0:
		return
	var cadena: Array = []                       # de la raíz al padre de la cabeza
	var h: int = sk.get_bone_parent(cabeza)
	while h >= 0:
		cadena.push_front(h)
		h = sk.get_bone_parent(h)
	# El giro de la cabeza en idle visto desde la raíz (medio).
	var an_q: Animation = _ap.get_animation(quieta)
	var pistas_q: Dictionary = _pistas_giro(an_q, sk)
	var q0: Quaternion = _giro_cadena(an_q, pistas_q, sk, cadena, 0.0) * _giro_hueso(an_q, pistas_q, sk, cabeza, 0.0)
	var suma := Vector4(q0.x, q0.y, q0.z, q0.w)
	for i in range(1, 16):
		var t: float = an_q.length * float(i) / 16.0
		var q: Quaternion = _giro_cadena(an_q, pistas_q, sk, cadena, t) * _giro_hueso(an_q, pistas_q, sk, cabeza, t)
		if q.dot(q0) < 0.0:
			q = -q
		suma += Vector4(q.x, q.y, q.z, q.w)
	var ref: Quaternion = Quaternion(suma.x, suma.y, suma.z, suma.w).normalized()
	for rol in ["walk", "run"]:
		var clip: String = _buscar_clip(rol)
		if clip == "" or clip == quieta:
			continue
		var an: Animation = _ap.get_animation(clip)
		if an.has_meta("cabeza_calmada"):
			continue          # el clip es un recurso compartido: una sola vez
		an.set_meta("cabeza_calmada", true)
		var pistas: Dictionary = _pistas_giro(an, sk)
		if not pistas.has(cabeza):
			continue
		var pt: int = pistas[cabeza]
		var nuevas: Array = []
		for i in range(an.track_get_key_count(pt)):
			var t: float = an.track_get_key_time(pt, i)
			var padre: Quaternion = _giro_cadena(an, pistas, sk, cadena, t)
			var mundo: Quaternion = padre * (an.track_get_key_value(pt, i) as Quaternion)
			nuevas.append((padre.inverse() * ref.slerp(mundo, k)).normalized())
		for i in range(nuevas.size()):
			an.track_set_key_value(pt, i, nuevas[i])

## {hueso: pista} de las pistas de giro de `an` que mueven huesos de `sk`.
func _pistas_giro(an: Animation, sk: Skeleton3D) -> Dictionary:
	var r: Dictionary = {}
	for t in an.get_track_count():
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D and an.track_get_key_count(t) > 0:
			var b: int = sk.find_bone(str(an.track_get_path(t)).get_slice(":", 1))
			if b >= 0:
				r[b] = t
	return r

func _giro_hueso(an: Animation, pistas: Dictionary, sk: Skeleton3D, hueso: int, t: float) -> Quaternion:
	if pistas.has(hueso):
		return an.rotation_track_interpolate(pistas[hueso], t)
	return sk.get_bone_rest(hueso).basis.get_rotation_quaternion()

func _giro_cadena(an: Animation, pistas: Dictionary, sk: Skeleton3D, cadena: Array, t: float) -> Quaternion:
	var q := Quaternion.IDENTITY
	for b in cadena:
		q = q * _giro_hueso(an, pistas, sk, b, t)
	return q

func _acortar_paso() -> void:
	if _ap == null or not PASO_CORTO.has(id):
		return
	var d: Array = PASO_CORTO[id]
	var clip: String = _buscar_clip(String(d[0]))
	if clip == "":
		return
	var an: Animation = _ap.get_animation(clip)
	if an.has_meta("paso_acortado"):
		return          # el clip es del recurso importado (compartido): una sola vez aunque haya dos gatos
	an.set_meta("paso_acortado", true)
	var k_del: float = float(d[1])
	var k_tras: float = float(d[2])
	var k_resto: float = float(d[3])
	var huesos_del: Array = d[4]
	var huesos_tras: Array = d[5]
	var k_hueso: Dictionary = d[6] if d.size() > 6 else {}
	var extra: Dictionary = d[7] if d.size() > 7 else {}
	var vaiven: Dictionary = extra.get("vaiven", {})
	var cola: Array = extra.get("cola", [])
	var L: float = an.length
	for t in range(an.get_track_count()):
		if an.track_get_type(t) != Animation.TYPE_ROTATION_3D or an.track_get_key_count(t) < 2:
			continue
		var hueso: String = str(an.track_get_path(t)).get_slice(":", 1)
		var k: float = k_resto
		if huesos_del.has(hueso):
			k = k_del
		elif huesos_tras.has(hueso):
			k = k_tras
		k = float(k_hueso.get(hueso, k))
		var n: int = an.track_get_key_count(t)
		var q0: Quaternion = an.track_get_key_value(t, 0)
		var suma := Vector4.ZERO
		for i in range(n):
			var q: Quaternion = an.track_get_key_value(t, i)
			if q.dot(q0) < 0.0:
				q = Quaternion(-q.x, -q.y, -q.z, -q.w)      # el mismo giro en el otro hemisferio: para promediar bien
			suma += Vector4(q.x, q.y, q.z, q.w)
		var media: Quaternion = Quaternion(suma.x, suma.y, suma.z, suma.w).normalized()
		var vals: Array = []
		for i in range(n):
			var q2: Quaternion = an.track_get_key_value(t, i)
			vals.append(media.slerp(q2, k))
		if vaiven.has(hueso):
			var amp: float = deg_to_rad(float(vaiven[hueso]))
			var eje: Vector3 = (extra.get("eje", {}) as Dictionary).get(hueso, Vector3.RIGHT)
			var fase: float = float((extra.get("fase", {}) as Dictionary).get(hueso, 0.0))
			for i in range(n):
				var ph: float = TAU * (an.track_get_key_time(t, i) / L - fase)
				vals[i] = Quaternion(eje.normalized(), amp * cos(ph)) * (vals[i] as Quaternion)
		var ic: int = cola.find(hueso)
		var retraso: float = float(extra.get("retraso_cola", 0.0)) * float(ic + 1) * L if ic >= 0 else 0.0
		for i in range(n):
			var nuevo: Quaternion = vals[i]
			if retraso > 0.0:
				nuevo = _muestrear_bucle(an, t, vals, an.track_get_key_time(t, i) - retraso)
			an.track_set_key_value(t, i, nuevo)

## Valor de la pista `t` (con valores `vals` en sus claves) en `tiempo`, dando la vuelta al ciclo (para retrasar la cola sin cortes).
func _muestrear_bucle(an: Animation, t: int, vals: Array, tiempo: float) -> Quaternion:
	var L: float = an.length
	tiempo = fposmod(tiempo, L)
	var n: int = vals.size()
	for i in range(n):
		var t0: float = an.track_get_key_time(t, i)
		var j: int = (i + 1) % n
		var t1: float = an.track_get_key_time(t, j) if j > 0 else an.track_get_key_time(t, 0) + L
		var tt: float = tiempo if tiempo >= t0 else tiempo + L
		if tt >= t0 and tt <= t1:
			return (vals[i] as Quaternion).slerp(vals[j], (tt - t0) / maxf(t1 - t0, 0.00001))
	return vals[0]

## Quita al clip `rol` el desplazamiento horizontal de la cadera (el personaje rueda en el sitio y lo mueve el Juego). Idempotente.
func _anular_raiz(rol: String) -> void:
	if _ap == null:
		return
	var clip: String = _buscar_clip(rol)
	if clip == "":
		return
	var an: Animation = _ap.get_animation(clip)
	for t in range(an.get_track_count()):
		if an.track_get_type(t) != Animation.TYPE_POSITION_3D or an.track_get_key_count(t) < 2:
			continue
		if not str(an.track_get_path(t)).to_lower().contains("hips"):
			continue
		var p0: Vector3 = an.track_get_key_value(t, 0)
		for k in range(an.track_get_key_count(t)):
			var v: Vector3 = an.track_get_key_value(t, k)
			an.track_set_key_value(t, k, Vector3(p0.x, v.y, p0.z))

## 15/10 (DIARIO 94) · NADO: el clip `swim` (SwimForward de Meshy) viene con la cadera MUY por debajo del origen (y ≈ −0,75 en unidades del modelo,
## frente a 0,74 de pie: el cuerpo tumbado quedaba 0,5 u BAJO los pies del personaje, o sea bajo el fondo del pozo o bajo un agua casi opaca) y con la
## cadera avanzando ~4,6 unidades del modelo (≈ 2,7 u en el juego) en cada vuelta de 4,5 s: el modelo se alejaba del jugador y volvía de golpe.
## Se arregla en el propio clip, como `_anular_raiz` con la voltereta: la cadera se queda sobre el origen (el Juego mueve al personaje) y se sube hasta
## `NADO_CADERA` × la altura de su cadera de pie (0,93: tumbado, con la espalda a ras de agua cuando los pies van a `superficie − HUNDIDO`, 0,35 u).
## Idempotente (las animaciones se comparten entre instancias del mismo GLB): fija la MEDIA de y y la x/z al valor pedido, no suma.
const NADO_CADERA: float = 0.93

func _colocar_nado() -> void:
	if _ap == null:
		return
	var swim: String = _buscar_clip("swim")
	var idle: String = _buscar_clip("idle")
	if swim == "" or idle == "":
		return
	var y_pie: float = NAN
	var an_i: Animation = _ap.get_animation(idle)
	for t in range(an_i.get_track_count()):
		if an_i.track_get_type(t) == Animation.TYPE_POSITION_3D and str(an_i.track_get_path(t)).to_lower().contains("hips") \
				and an_i.track_get_key_count(t) > 0:
			y_pie = (an_i.track_get_key_value(t, 0) as Vector3).y
	if is_nan(y_pie):
		return
	var an: Animation = _ap.get_animation(swim)
	for t in range(an.get_track_count()):
		if an.track_get_type(t) != Animation.TYPE_POSITION_3D or an.track_get_key_count(t) < 2:
			continue
		if not str(an.track_get_path(t)).to_lower().contains("hips"):
			continue
		var n: int = an.track_get_key_count(t)
		var media: float = 0.0
		for k in range(n):
			media += (an.track_get_key_value(t, k) as Vector3).y
		media /= float(n)
		var dy: float = y_pie * NADO_CADERA - media
		for k in range(n):
			var v: Vector3 = an.track_get_key_value(t, k)
			an.track_set_key_value(t, k, Vector3(0.0, v.y + dy, 0.0))

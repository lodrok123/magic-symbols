# Pj3D · libro: el grimorio en las manos (máquina de estados cinto/mano/volando), el brazo que lo sostiene y la cesión para la ceremonia.
extends "res://jugador/pj/pj_goblin.gd"

var _brazo: BrazoLibro3D = null

var _libro_lado: String = "izquierda"          ## la mano en la que está ahora el libro

## El modificador del brazo del libro, creado la primera vez que se pide (con la pose de `Readandwrite`). Null si el modelo no puede (sin esqueleto o sin ese clip).
func _brazo_libro() -> BrazoLibro3D:
	if _brazo != null and is_instance_valid(_brazo):
		return _brazo
	var sk: Skeleton3D = _esqueleto()
	if sk == null or _ap == null:
		return null
	# La pose «libro recogido con la palma arriba» sale de CastOneHandFront (el Pipeline la hizo con la mano izquierda sujetando el libro, diario 150);
	# si el GLB no la trae, de Readandwrite (la lectura, con el libro más vertical).
	if POSE_LIBRO_BRAZO.has(id):
		# Pose a mano (ver POSE_LIBRO_BRAZO): el reposo de este esqueleto no casa con los clips traducidos, así que no se saca de ninguno.
		var mg := BrazoLibro3D.new()
		mg.name = "BrazoLibro"
		mg.influence = 0.0
		sk.add_child(mg)
		if not mg.preparar_giros(POSE_LIBRO_BRAZO[id] as Dictionary):
			mg.queue_free()
			return null
		_brazo = mg
		return _brazo
	var clip: String = _buscar_clip("cast_mano_frente")
	var t_ref: float = BrazoLibro3D.T_REF_UNA_MANO
	if clip == "":
		clip = _buscar_clip("leer")
		t_ref = BrazoLibro3D.T_REF_POR_DEFECTO
	if clip == "":
		return null
	var m := BrazoLibro3D.new()
	m.name = "BrazoLibro"
	m.influence = 0.0
	sk.add_child(m)
	if not m.preparar(_ap.get_animation(clip), t_ref):
		m.queue_free()
		return null
	_brazo = m
	return _brazo

func _brazo_libro_peso(w: float) -> void:
	if w <= 0.0 and (_brazo == null or not is_instance_valid(_brazo)):
		return
	var b: BrazoLibro3D = _brazo_libro()
	if b != null:
		b.influence = clampf(w, 0.0, 1.0)

func _brazo_libro_lado(lado: String) -> void:
	var b: BrazoLibro3D = _brazo_libro()
	if b != null:
		b.lado = lado

## --- 5.9 Transición del libro: el grimorio APARECE EN LAS MANOS al abrir el libro y se deshace al cerrarlo ---
## Es una copia aparte del grimorio (el de la cadera/espalda no se toca ni se "coge"): una pieza nueva en la mano izquierda que
## crece desde 0 en `dur` s con unas motas del elemento (o blancas) y, al cerrar, se encoge y se borra. El tween ignora el
## `Engine.time_scale` (el libro abierto va al 30 %): dura `dur` segundos REALES.
## T-CP1 (18/10, diario 150): el libro descansa en la PALMA de la mano, que va hacia arriba (en los clips CastOneHand* y en la pose del brazo del libro).
## Medido en el esqueleto: en la mano izquierda la normal de la palma es el eje +X del hueso (en reposo, con la palma hacia abajo, X apunta al suelo; en
## CastOneHand* apunta arriba, 0,87), los dedos van por +Y y la palma ocupa X ≈ 0,04…0,07, Y ≈ 0,04…0,11. Así que el libro (su espesor 0,068 es su eje Z) se
## gira 90° en Y (su normal pasa a ser la de la palma), y su centro queda sobre la palma: x = 0,066 + media espesor (0,034) ≈ 0,10, y = centro de la palma,
## z = ancho medio. Antes: (0, 0,10, 0,05) y giro (90, 0, 0): el libro de canto, con la normal a lo largo de los dedos (lo ajustó la pose de Readandwrite, que lo
## sostiene casi vertical, leyendo). En la derecha el rig es el espejo: x → −x y los giros en Y y Z cambian de signo (`_libro_pose`).
var libro_mano: Array = [Vector3(0.10, 0.08, -0.01), Vector3(0.0, 90.0, 0.0)]    ## posición y giro respecto a la mano izquierda

## Pose del brazo del libro hecha a mano para los esqueletos cuyo reposo no casa con los clips traducidos (BrazoLibro3D.preparar_giros): id -> {Shoulder|Arm|ForeArm|Hand: grados (x, y, z)}.
## Jugadora nueva (24/10): reposo en A (el brazo cuelga a 31° de la vertical, palma hacia el muslo). Brazo vertical y algo adelantado, antebrazo al frente a ~95° del brazo, y la palma arriba
## (giro sobre el eje delante del antebrazo y de la mano); CastOneHandFront traducido a su esqueleto deja los dedos hacia arriba, con el libro junto a la cara.
const POSE_LIBRO_BRAZO: Dictionary = {
	"jugadora_base": {
		"Shoulder": Vector3(0.0, 0.0, 0.0),
		"Arm": Vector3(-10.0, 0.0, -31.0),
		"ForeArm": Vector3(-90.0, 0.0, -60.0),
		"Hand": Vector3(0.0, 0.0, -30.0),
	},
	# 3/12: la jugadora nueva. Su brazo en reposo cuelga a 38° de la vertical (el de jugadora_base, a 31°): el giro del brazo lo compensa. Sin afinar a ojo todavía.
	"jugadora_intermedia": {
		"Shoulder": Vector3(0.0, 0.0, 0.0),
		"Arm": Vector3(-10.0, 0.0, -38.0),
		"ForeArm": Vector3(-90.0, 0.0, -60.0),
		"Hand": Vector3(0.0, 0.0, -30.0),
	},
}

var _libro: Node3D = null

## A2 · EL LIBRO ES UNA MÁQUINA DE ESTADOS, no tres tweens sueltos (ya se mataron entre sí una vez: el libro «cosido» a la mano). Cuatro estados:
##   `cinto`            el libro del cinto a la vista; no hay libro en la mano.
##   `en_mano_abierto`  el libro en la mano mientras se apunta/lee (`apuntar()`, el laboratorio).
##   `en_mano_cerrado`  el libro en la mano durante el lanzamiento por cast point (`libro_en_manos(..., cerrado = true)`).
##   `volando`          el libro de la mano vuela de vuelta al cinto.
## UNA función de transición (`libro_en_manos`) y UN tween (`_libro_tween`: el de aparecer o el de volar; nunca los dos). Reglas: cerrar mientras VUELA no hace
## nada (el vuelo sigue; antes un segundo `false` seguido lo mataba y dejaba el libro a medio tamaño); abrir mientras vuela remata el vuelo (el libro llega
## al cinto) y saca otro; cerrar mientras APARECE lo recoge desde donde esté. `libro_asentar()` termina al instante lo que esté en marcha.
const LIBRO_ESTADOS: PackedStringArray = ["cinto", "en_mano_abierto", "en_mano_cerrado", "volando"]

signal libro_estado_cambiado(de: String, a: String)

var _libro_estado: String = "cinto"

var _libro_tween: Tween = null

var _libro_viejo: Node3D = null              ## el libro que está volando al cinto

var _libro_lleno: Vector3 = Vector3.ONE      ## la escala a la que se queda el libro en la mano

func libro_estado() -> String:
	return _libro_estado

func _libro_poner(e: String) -> void:
	if e == _libro_estado:
		return
	var de: String = _libro_estado
	_libro_estado = e
	libro_estado_cambiado.emit(de, e)

## El libro del cinto (la pieza "grimorio" de Equipo3D.EQUIPO): se esconde mientras el personaje lo sostiene y vuelve a verse
## cuando el de la mano llega a él. Null si el personaje no lleva grimorio.
func _libro_cinto() -> Node3D:
	for p in _equipo:
		if is_instance_valid(p) and p.name == "grimorio":
			return p
	return null

## Remata una vuelta al cinto que siga en marcha: borra el libro de la mano y muestra el del cinto. Termina en `cinto`.
func _acabar_vuelta_libro() -> void:
	if _libro_tween != null and _libro_tween.is_valid():
		_libro_tween.kill()
	_libro_tween = null
	if _libro_viejo != null and is_instance_valid(_libro_viejo) and _libro_viejo.get_parent() != null:
		_libro_viejo.get_parent().queue_free()
	_libro_viejo = null
	var c: Node3D = _libro_cinto()
	if c != null:
		c.visible = true
	_libro_poner("cinto")

## Hace avanzar `delta` s el tween del libro (aparecer o volar). Solo para las pruebas y el laboratorio: en juego lo mueve el motor.
func libro_avanzar(delta: float) -> void:
	if _libro_tween != null and _libro_tween.is_valid():
		_libro_tween.custom_step(delta)

## Termina YA lo que el libro tenga en marcha (aparecer: llega a su tamaño; volar: llega al cinto). Lo usan las pruebas y el cierre del laboratorio.
func libro_asentar() -> void:
	if _libro_estado == "volando":
		_acabar_vuelta_libro()
		return
	if _libro_tween != null and _libro_tween.is_valid():
		_libro_tween.kill()
	_libro_tween = null
	if _libro != null and is_instance_valid(_libro):
		_libro.scale = _libro_lleno

## ¿El libro está en un estado coherente? (un solo sitio: o en la mano o en el cinto, y el estado dice cuál.) Lo comprueba la prueba de las 1 000 secuencias.
func libro_valido() -> bool:
	if not LIBRO_ESTADOS.has(_libro_estado):
		return false
	var en_mano: bool = _libro != null and is_instance_valid(_libro) and _libro.is_inside_tree()
	match _libro_estado:
		"cinto":
			return not en_mano and _libro_viejo == null
		"volando":
			return not en_mano and _libro_viejo != null and is_instance_valid(_libro_viejo) and _libro_tween != null and _libro_tween.is_valid()
		_:
			return en_mano and _libro_viejo == null
	return false

## Un paso (k de 0 a 1) del vuelo del libro de la mano al cinto. El destino se vuelve a leer en cada paso: el cinto se mueve con la cadera.
func _volar_libro(k: float, viejo: Node3D, cinto: Node3D, t0: Transform3D, q0: Quaternion, s0: Vector3) -> void:
	if not is_instance_valid(viejo) or not is_instance_valid(cinto):
		return
	var d: Transform3D = cinto.global_transform
	var q: Quaternion = q0.slerp(d.basis.get_rotation_quaternion(), k)
	var s: Vector3 = s0.lerp(d.basis.get_scale(), k)
	viejo.global_transform = Transform3D(Basis(q).scaled(s), t0.origin.lerp(d.origin, k))

## Posición y giro del libro respecto a la mano `mano`: los de `libro_mano` en la izquierda y su espejo en la derecha.
func _libro_pose(mano: String) -> Array:
	var p: Vector3 = libro_mano[0] as Vector3
	var r: Vector3 = libro_mano[1] as Vector3
	if mano == "derecha":
		return [Vector3(-p.x, p.y, p.z), Vector3(r.x, -r.y, -r.z)]
	return [p, r]

## Cambia el libro de mano sin cerrarlo (el mismo nodo, otro BoneAttachment3D), con la pose espejada de esa mano.
func _pasar_libro(mano: String) -> void:
	var sk: Skeleton3D = _esqueleto()
	if sk == null or _libro == null or not is_instance_valid(_libro):
		return
	var h: int = Equipo3D._hueso(sk, "LeftHand" if mano == "izquierda" else "RightHand")
	if h < 0:
		return
	var at := BoneAttachment3D.new()
	at.name = "LibroMano"
	at.bone_name = sk.get_bone_name(h)
	sk.add_child(at)
	var viejo_at: Node = _libro.get_parent()
	if viejo_at != null:
		viejo_at.remove_child(_libro)
		viejo_at.queue_free()
	at.add_child(_libro)
	var escala: float = 1.0
	var n: Node = sk
	while n != null and n != _modelo:
		if n is Node3D:
			escala *= (n as Node3D).scale.y
		n = n.get_parent()
	var pose_libro: Array = _libro_pose(mano)
	_libro.position = (pose_libro[0] as Vector3) / maxf(escala, 0.0001)
	_libro.rotation_degrees = pose_libro[1] as Vector3
	_libro_lado = mano

## `mano`: en cuál se sostiene (izquierda por defecto; T-CP1: con clips que lanzan con la izquierda, el libro va a la derecha). Si el libro ya está
## en la otra mano, pasa a esta. `cerrado`: el estado en mano es `en_mano_cerrado` (lanzando) en vez de `en_mano_abierto` (apuntando).
## Es LA transición del libro (ver arriba): `abrir` true saca el libro a la mano; false lo manda al cinto volando.
func libro_en_manos(abrir: bool, dur: float = 0.3, mano: String = "izquierda", cerrado: bool = false) -> void:
	if _ceremonia_libro_activa:
		return
	if _modelo == null:
		return
	if not abrir:
		if _libro == null or not is_instance_valid(_libro):
			_libro = null
			# Sin libro en la mano: el del cinto tiene que estar a la vista (salvo que ya venga volando de vuelta: entonces el vuelo sigue).
			if _libro_estado != "volando":
				var c0: Node3D = _libro_cinto()
				if c0 != null:
					c0.visible = true
				_libro_poner("cinto")
			return
		if _libro_tween != null and _libro_tween.is_valid():
			_libro_tween.kill()                       # (el de aparecer, si seguía: el libro se recoge desde el tamaño que tenga)
		var viejo: Node3D = _libro
		_libro = null
		var cinto: Node3D = _libro_cinto()
		_libro_viejo = viejo
		_libro_tween = viejo.create_tween().set_ignore_time_scale(true)
		if cinto == null:
			# Sin libro de cinto (otro personaje): se encoge y se borra, como antes.
			_libro_tween.tween_property(viejo, "scale", viejo.scale * 0.02, dur).set_ease(Tween.EASE_IN)
		else:
			# El libro de la mano VUELA al cinto (posición, giro y tamaño) y al llegar se esconde y se muestra el del cinto.
			var t0: Transform3D = viejo.global_transform
			var q0: Quaternion = t0.basis.get_rotation_quaternion()
			var s0: Vector3 = t0.basis.get_scale()
			_libro_tween.tween_method(_volar_libro.bind(viejo, cinto, t0, q0, s0), 0.0, 1.0, maxf(dur, 0.3)) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_libro_tween.tween_callback(_acabar_vuelta_libro)
		_libro_poner("volando")
		return
	var destino: String = "en_mano_cerrado" if cerrado else "en_mano_abierto"
	if _libro != null and is_instance_valid(_libro):
		if mano != _libro_lado:
			_pasar_libro(mano)
		_libro_poner(destino)
		return
	_libro_lado = mano
	# Si aún estaba volviendo al cinto, se remata antes de sacar otro.
	if _libro_estado == "volando":
		_acabar_vuelta_libro()
	if _libro_tween != null and _libro_tween.is_valid():
		_libro_tween.kill()
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var h: int = Equipo3D._hueso(sk, "LeftHand" if mano == "izquierda" else "RightHand")
	if h < 0:
		h = Equipo3D._hueso(sk, "RightHand" if mano == "izquierda" else "LeftHand")
	if h < 0:
		return
	var escala: float = 1.0
	var n: Node = sk
	while n != null and n != _modelo:
		if n is Node3D:
			escala *= (n as Node3D).scale.y
		n = n.get_parent()
	var at := BoneAttachment3D.new()
	at.name = "LibroMano"
	at.bone_name = sk.get_bone_name(h)
	sk.add_child(at)
	var g: Node3D = Equipo3D.pieza("grimorio")
	var pose_libro: Array = _libro_pose(mano)
	g.position = (pose_libro[0] as Vector3) / maxf(escala, 0.0001)
	g.rotation_degrees = pose_libro[1] as Vector3
	var lleno: Vector3 = Vector3.ONE / maxf(escala, 0.0001)
	g.scale = lleno * 0.02
	at.add_child(g)
	_libro = g
	_libro_lleno = lleno
	_libro_poner(destino)
	# El libro del cinto desaparece mientras el personaje lo sostiene (vuelve en _acabar_vuelta_libro).
	var cinto_oculto: Node3D = _libro_cinto()
	if cinto_oculto != null:
		cinto_oculto.visible = false
	_libro_tween = g.create_tween().set_ignore_time_scale(true)
	_libro_tween.tween_property(g, "scale", lleno, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Unas motas que suben al aparecer (las de la mano que lanza, en blanco).
	var mundo: float = alto_modelo() * scale.y
	var local: float = maxf(at.global_transform.basis.get_scale().y, 0.0001)
	var v := Vfx3D.new()
	var gp: GPUParticles3D = v.chispas_mano("viento", mundo / local)
	v.free()
	gp.one_shot = true
	gp.lifetime = maxf(dur * 2.5, 0.6)
	gp.explosiveness = 0.8
	at.add_child(gp)
	gp.emitting = true
	get_tree().create_timer(gp.lifetime + 0.4, true, false, true).timeout.connect(gp.queue_free)

## Cesión visual reversible. No cambia los estados cinto/mano ni duplica sus tweens.
var _ceremonia_libro_activa: bool = false

var _ceremonia_visibilidad: Dictionary = {}

var _ceremonia_brazo_peso: float = 0.0

func iniciar_ceremonia_libro() -> bool:
	if _ceremonia_libro_activa:
		return false
	libro_asentar()
	_ceremonia_brazo_peso = _brazo.influence if is_instance_valid(_brazo) else 0.0
	_ceremonia_libro_activa = true
	for libro: Node3D in [_libro_cinto(), _libro]:
		if is_instance_valid(libro):
			_ceremonia_visibilidad[libro] = libro.visible
			libro.visible = false
	_brazo_libro_peso(0.0)
	return true

func terminar_ceremonia_libro() -> void:
	if not _ceremonia_libro_activa:
		return
	for libro in _ceremonia_visibilidad:
		if is_instance_valid(libro):
			libro.visible = bool(_ceremonia_visibilidad[libro])
	_ceremonia_visibilidad.clear()
	_ceremonia_libro_activa = false
	_brazo_libro_peso(_ceremonia_brazo_peso)

func punto_ceremonia_libro() -> Vector3:
	var cinto: Node3D = _libro_cinto()
	return cinto.global_position if is_instance_valid(cinto) else global_position + Vector3.UP * 0.45

extends PanelLectura
## Mid se acerca primero. El tiempo de recogida empieza al plantar los pies.
const CONTACTO := 0.43
var desde: Vector3
var hasta: Vector3
var direccion: Vector3
var paso := 0.0
var andando := false
var cam_inicio: Vector3
var giro_inicio := 0.0
var brazo: Array[int] = []

static func apoyo(j: Jugador3D, punto: Vector3) -> Vector3:
	var d := (punto-j.global_position).slide(Vector3.UP)
	if d.length() < 0.01:
		d = j.mirada()
		if d.is_zero_approx():
			d = Vector3.FORWARD
	return Vector3(punto.x,j.global_position.y,punto.z) - d.normalized()*0.30
const ABRIR := 1.90
const CERRAR := 0.85
var ap: AnimationPlayer
var arbol: AnimationTree
var activo_antes := false
var ap_antes := false
var sk: Skeleton3D
var modo_sk: Node.ProcessMode
var clip := ""
var leyendo_libro := false
var largo := 1.0
var mano := Vector3.ZERO
var camara: Camera3D
var fov_inicial := 0.0
var tam_inicial := 0.0
var papel: Node3D
var origen: Transform3D
var pj: Pj3D
var jug: Node3D
var gesto := false
var foto := TextureRect.new()
var fondo := ColorRect.new()
var ayuda := Label.new()
var t := 0.0
var cierre := false
var releer := false
var motas: Array[MeshInstance3D] = []
var listo := false

func iniciar(h: Node3D, indice: int, repetida: bool) -> void:
	releer = repetida
	papel = h.get_node("papel")
	origen = papel.global_transform
	jug = Niveles._jugador(get_tree()) as Node3D
	if jug and "pj" in jug:
		pj = jug.get("pj") as Pj3D
	_raiz.hide()
	fondo.color = Color("06141b")
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	foto.texture = load("res://diario3d/%d.png" % indice)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(foto)
	ayuda.text = "T   Texto completo     ·     E   Guardar" if not releer else "T   Texto completo     ·     E   Cerrar"
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	ayuda.offset_top = -32
	ayuda.add_theme_font_size_override("font_size", 17)
	ayuda.add_theme_color_override("font_outline_color", Color("071818"))
	ayuda.add_theme_constant_override("outline_size", 6)
	add_child(ayuda)
	if pj and not releer and pj.libro_estado() == "volando":
		pj.libro_asentar()
	if pj and not releer and pj.libro_estado() == "cinto" and not pj.casteo_libro_activo():
		desde = jug.global_position
		hasta = apoyo(jug,origen.origin)
		direccion = (origen.origin-hasta).slide(Vector3.UP).normalized()
		giro_inicio = pj.rotation.y
		paso = maxf(desde.distance_to(hasta)/2.65,absf(angle_difference(giro_inicio,atan2(direccion.x,direccion.z)))/9.0)
		t = -paso
		clip = pj.clip_de("pick_up")
		if clip.is_empty():
			clip = pj.clip_de("levantar")
		ap = pj.get("_ap") as AnimationPlayer
		arbol = pj.arbol()
		if ap and not clip.is_empty() and ap.has_animation(clip):
			activo_antes = arbol != null and arbol.active
			if activo_antes:
				arbol.active = false
			ap_antes = ap.active
			ap.active = true
			sk = pj._esqueleto()
			if sk:
				modo_sk = sk.process_mode
				sk.process_mode = Node.PROCESS_MODE_ALWAYS
			largo = ap.get_animation(clip).length
			if sk:
				for nombre in ["RightForeArm","RightArm","RightShoulder","Spine2","Spine1"]:
					var idx := Equipo3D._hueso(sk,nombre)
					if idx >= 0:
						brazo.append(idx)
			var marcha := pj.clip_de("walk_back" if (hasta-desde).dot(direccion)<0 else "walk")
			if marcha.is_empty():
				marcha = pj.clip_de("walk")
			andando = true
			ap.play(marcha if not marcha.is_empty() else clip,0.0)
			ap.advance(0.0)
			camara = get_viewport().get_camera_3d()
			if camara:
				cam_inicio = camara.global_position
				fov_inicial = camara.fov
				tam_inicial = camara.size
		else:
			clip = ""
			pj.apuntar_conjuro()
		gesto = true
	var esfera := SphereMesh.new()
	esfera.radius = 0.022
	esfera.height = 0.044
	esfera.radial_segments = 8
	esfera.rings = 4
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = Color(0.58,1.0,0.44)
	esfera.material = luz
	for i in 9:
		var chispa := MeshInstance3D.new()
		chispa.mesh = esfera
		chispa.layers = (papel.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D).layers
		papel.add_child(chispa)
		motas.append(chispa)
	listo = true
	_animar()

func _destino() -> Vector3:
	if is_instance_valid(pj):
		var libro := pj.get("_libro") as Node3D
		if is_instance_valid(libro) and libro.is_visible_in_tree():
			return libro.global_position
		return pj.punto_ceremonia_libro()
	if is_instance_valid(jug):
		return jug.global_position + Vector3.UP
	return origen.origin + Vector3.UP

# Ajuste de la cadena del brazo por rotaciones. La muñeca queda encima del borde.
func _alcanzar(fase: float) -> void:
	var peso := smoothstep(0.13,CONTACTO,fase)*(1.0-smoothstep(0.55,0.89,fase))
	if not sk or peso <= 0.0:
		return
	var objetivo := origen.origin - direccion*0.066 + Vector3.UP*0.044
	var meta := sk.to_local(pj.posicion_mano("derecha").lerp(objetivo,peso))
	for vuelta in 8:
		for idx in brazo:
			var pose := sk.get_bone_global_pose(idx)
			var actual := sk.to_local(pj.posicion_mano("derecha"))
			if actual.distance_to(meta) < 0.002:
				return
			var q := Quaternion((actual-pose.origin).normalized(),(meta-pose.origin).normalized())
			var limite := 0.17 if idx == brazo[0] or idx == brazo[1] else 0.075
			pose.basis = Basis(Quaternion.IDENTITY.slerp(q,minf(1.0,limite/maxf(q.get_angle(),0.001)))) * pose.basis
			sk.set_bone_global_pose(idx,pose)

	# Repartir el pequeño ajuste final entre la clavícula y el brazo.
	if brazo.size() >= 3:
		var resto := meta - sk.to_local(pj.posicion_mano("derecha"))
		for i in [2,1,0]:
			var ajuste := sk.get_bone_global_pose(brazo[i])
			ajuste.origin += resto / 3.0
			sk.set_bone_global_pose(brazo[i],ajuste)

func _recoger() -> void:
	if not gesto or not is_instance_valid(pj) or clip.is_empty():
		return
	if andando:
		var u := clampf(1.0+t/maxf(paso,0.001),0.0,1.0)
		var avance := lerpf(u,smoothstep(0.0,1.0,u),0.48)
		jug.global_position = desde.lerp(hasta,avance)
		jug.call("_sincronizar")
		var ang := lerp_angle(giro_inicio,atan2(direccion.x,direccion.z),smoothstep(0.0,0.7,u))
		pj.mirar(Vector3(sin(ang),0,cos(ang)),1.0)
		if camara:
			camara.global_position = cam_inicio + (jug.global_position-desde)
		if t < 0.0:
			ap.seek(fmod((t+paso)*1.6,maxf(0.01,ap.current_animation_length)),true)
			mano = pj.posicion_mano("derecha")
			return
		andando = false
		jug.call("mirar_hacia",direccion)
		ap.play(clip,0.0)
		ap.advance(0)
	if is_instance_valid(camara):
		var zoom := 1.0 - smoothstep(0.36, CERRAR, t) if cierre else smoothstep(0.0,0.48,t)
		camara.fov = lerpf(fov_inicial,fov_inicial*0.68,zoom)
		camara.size = lerpf(tam_inicial,tam_inicial*0.68,zoom)
	if not leyendo_libro:
		# En collectobject el tramo central permanece agachado. Conservar
		# un breve apoyo y acelerar sólo el intervalo sin desplazamiento.
		var fase := 1.16 if cierre else t
		var s := remap(clampf(fase,0.0,0.53),0.0,0.53,0.36,1.55)
		if fase > 0.53:
			s = lerpf(1.55,3.45,smoothstep(0.53,0.73,fase))
		if fase > 0.73:
			s = lerpf(3.45,4.60,smoothstep(0.73,1.17,fase))
		ap.seek(s if largo >= 4.6 else largo*clampf(fase/1.17,0.0,0.99),true)
		_alcanzar(fase)
		mano = pj.posicion_mano("derecha")
		if fase >= 1.10:
			leyendo_libro = true
			pj.libro_en_manos(true,0.22,"izquierda")
			var leer := pj.clip_de("leer")
			if not leer.is_empty():
				ap.play(leer,0.22)
	if leyendo_libro:
		mano = pj.posicion_mano("derecha")

func _process(delta: float) -> void:
	if not listo or not esta_abierto:
		return
	if gesto and is_instance_valid(pj) and (t < ABRIR or cierre):
		if (leyendo_libro or clip.is_empty()) and ap and not ap.can_process() and ap.is_playing():
			ap.advance(delta)
		pj.libro_avanzar(delta)
	t += delta
	if cierre and t >= CERRAR:
		_finalizar()
		return
	_animar()

func _animar() -> void:
	_recoger()
	var cam := get_viewport().get_camera_3d()
	var area := get_viewport().get_visible_rect().size
	var alto := minf(area.y - 44.0, area.x * 1.21)
	foto.size = Vector2(alto * 0.8, alto)
	foto.position = (area - foto.size) * 0.5 - Vector2(0,12)
	var a := smoothstep(1.36, ABRIR, t)
	if cierre:
		a = 1.0 - smoothstep(0.0, 0.32, t)
	elif releer:
		a = smoothstep(0.0, 0.2, t)
	var mezcla := smoothstep(0.0,0.22,a)
	fondo.color.a = 0.9 * a
	foto.modulate.a = mezcla
	ayuda.visible = a >= 1.0 and not cierre and not _raiz.visible
	papel.visible = not releer and (not cierre or t < 0.77)
	foto.pivot_offset = foto.size * 0.5
	foto.scale = Vector2.ONE
	foto.rotation = 0.0
	if releer or cam == null:
		return
	if not cierre and (t <= CONTACTO or clip.is_empty()):
		papel.global_transform = origen
		for m in motas:
			m.hide()
		return
	var fin := _destino()
	var tam := origen.basis.get_scale().x
	var elevar := 1.0 if cierre else smoothstep(CONTACTO,1.10,t)
	var vuelo := mano + direccion*0.066 + Vector3.UP*lerpf(-0.044,0.048,elevar)
	vuelo.y = maxf(origen.origin.y,vuelo.y)
	var k := elevar
	if cierre:
		var b := smoothstep(0.32,0.76,t)
		if clip.is_empty():
			vuelo = fin + Vector3.UP * 0.09
		vuelo = vuelo.lerp(fin + Vector3.UP * 0.015,b) + Vector3.UP * sin(PI*b)*0.085
		k = 1.0 - b
	# El objeto queda en la mano. Únicamente se amplía la lámina del panel.
	if a < 1.0 and not cam.is_position_behind(vuelo):
		var punto := cam.unproject_position(vuelo)
		var borde := cam.unproject_position(vuelo + cam.global_basis.y*0.64*tam)
		var factor := clampf(punto.distance_to(borde)/alto,0.015,0.4)
		foto.position = (punto - foto.pivot_offset).lerp(foto.position,a)
		foto.scale = Vector2.ONE * lerpf(factor,1.0,a)
		foto.rotation = -0.17*(1.0-a)
	var plano := cam.global_basis * Basis(Vector3.RIGHT,PI/2)
	var rot := origen.basis.orthonormalized().slerp(plano,k * 0.74)
	rot = rot * Basis(Vector3.UP, sin(k*4.4)*0.20*(1.0-a))
	papel.global_transform = Transform3D(rot.scaled(Vector3.ONE*tam),vuelo)
	for i in motas.size():
		var ang := i*2.4 + t*3.0
		motas[i].show()
		motas[i].position = Vector3(cos(ang)*0.33,sin(ang*3.0)*0.1,sin(ang)*0.4)
		motas[i].scale = Vector3.ONE * maxf(0.001,(1.0-a)*k*(0.62+0.38*sin(ang*2.0)))

func _input(ev: InputEvent) -> void:
	if not esta_abierto:
		return
	if not releer and not cierre and t < 1.10:
		if ev is InputEventKey or ev is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	if ev is InputEventKey and ev.keycode == KEY_T:
		get_viewport().set_input_as_handled()
		if ev.pressed and not ev.echo and not cierre:
			t = ABRIR
			_raiz.visible = not _raiz.visible
			foto.visible = not _raiz.visible
			fondo.visible = foto.visible
			_animar()
		return
	if ev is InputEventMouseButton and not _raiz.visible and ev.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if ev.pressed:
			siguiente()
		return
	super._input(ev)

func siguiente() -> void:
	if cierre:
		_finalizar()
		return
	if _raiz.visible:
		super.siguiente()
	elif t < (0.2 if releer else ABRIR):
		t = ABRIR
		_animar()
	else:
		cerrar()

func cerrar() -> void:
	if cierre or not esta_abierto:
		return
	if releer or t < ABRIR:
		_finalizar()
		return
	_raiz.hide()
	fondo.show()
	foto.show()
	cierre = true
	t = 0.0

func _restaurar() -> void:
	if not listo:
		return
	listo = false
	if is_instance_valid(camara):
		camara.fov = fov_inicial
		camara.size = tam_inicial
	if not clip.is_empty() and is_instance_valid(ap):
		ap.stop(true)
		ap.active = ap_antes
		if is_instance_valid(sk):
			sk.process_mode = modo_sk
		if activo_antes and is_instance_valid(arbol):
			arbol.active = true
	if gesto and is_instance_valid(pj) and pj.is_inside_tree():
		pj.cancelar_apuntar()
	for m in motas:
		if is_instance_valid(m):
			m.queue_free()
	if is_instance_valid(papel) and papel.is_inside_tree():
		papel.global_transform = origen
		papel.hide()

func _finalizar() -> void:
	_restaurar()
	super.cerrar()

func _exit_tree() -> void:
	_restaurar()
	super._exit_tree()

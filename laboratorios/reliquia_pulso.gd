extends Control
## Variante exclusiva de los laboratorios. El director original conserva
## la entrega, la confirmación y la restauración de cámara y controles.
const PLUMA = preload("res://arte/iconos/pluma.png")
const LIBRO = preload("res://art/ui/grimorio_verde.png")
const PIEDRA = "res://laboratorios/reliquia_pulso.png"
const LUZ := Color("71ffeb")
const TINTA := Color("40261b")
const ORO := Color("ffe4a3")
const Losa = preload("res://laboratorios/piedra_pulso_3d.gd")
const FIN_ELEVACION := 2.42
const FIN_GIRO := 3.18
const FIN_SORPRESA := 3.76
var losa: Losa
const TIEMPO_ENTRADA := 1.48
var plano_inicial: Transform3D
var tam_inicial: float
var fondo: MeshInstance3D
var velo: StandardMaterial3D
const CONTACTO := 1.12
const ALEJAR := 1.78
const TIEMPO_SELLO := ALEJAR + 1.84
const FIN_RITUAL := ALEJAR + 2.21
const TOLERANCIA := 0.235
var origen_luz := PackedVector2Array()
static var textura: Texture2D
var director: CeremoniaCofre3D
var guia: PackedVector2Array
var tinta := PackedVector2Array()
var dibuja := false
var paso := 0
var fallo := 0.0
var entrada := 0.0
var pendiente := false
var reaccion := false
var mano_preparada := false
var sello := -1.0
var reloj := 0.0
var salida := -1.0
var pagina := Vector2.ZERO
var lado := 0.0
var fuente := SystemFont.new()
var pluma := AudioStreamPlayer.new()

static func montar(s: CeremoniaCofre3D) -> void:
	if not is_instance_valid(s) or not s.activa or s.glifo != "raido" or not s._pausa_fin or s._libro == null:
		return
	if textura == null:
		if ResourceLoader.exists(PIEDRA):
			textura = load(PIEDRA)
		else:
			# Primera ejecución directa del proyecto, antes de importar en el editor.
			var img := Image.load_from_file(PIEDRA)
			if img == null or img.is_empty():
				return
			textura = ImageTexture.create_from_image(img)
	var capa := CanvasLayer.new()
	capa.name = "ReliquiaPulso"
	capa.layer = 118
	s.add_child(capa)
	var vista = new()
	vista.director = s
	capa.add_child(vista)
	s.terminada.connect(capa.queue_free, CONNECT_ONE_SHOT)

func _ready() -> void:
	name = "Transcripcion"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_priority = 1100
	guia = TrazosRectos.guia_polilineas(TrazosRectos.texto_guia("raido", false))[0]
	fuente.font_names = PackedStringArray(["Georgia", "Cambria", "Noto Serif"])
	pluma.stream = Sfx.flujo_en_bucle("pluma_bucle")
	pluma.volume_db = Sfx.db_de("pluma_bucle")
	pluma.bus = Sfx3D.BUS_MUNDO
	add_child(pluma)
	losa = Losa.new()
	director._visuales.add_child(losa)
	losa.preparar(director,textura,guia)
	losa.hide()
	fondo = MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(32,16)
	fondo.mesh = panel
	velo = StandardMaterial3D.new()
	velo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	velo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fondo.material_override = velo
	fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fondo.hide()
	losa.add_child(fondo)
	fondo.top_level = true
	resized.connect(_encajar)
	_encajar()
	hide()

func _escala() -> float:
	return minf(size.x / 1280.0, size.y / 720.0)

func _centro_libro() -> Vector2:
	return size * 0.5 + Vector2(-189, 0) * _escala()

func _encajar() -> void:
	if dibuja:
		_borrar()
	var anterior := pagina
	var escala_anterior := lado
	pagina = _centro_libro() + Vector2(157, 0) * _escala()
	lado = 196.0 * _escala()
	if escala_anterior > 0 and (pendiente or sello >= 0):
		for i in tinta.size():
			tinta[i] = pagina + (tinta[i] - anterior) * (lado / escala_anterior)

func _process(delta: float) -> void:
	var s := director
	if not s.activa or not s._eventos.has("sale"):
		return
	reloj += delta
	if salida < 0:
		# Tomamos el reloj local de la secuencia únicamente entre la salida y el vuelo.
		# El resto de la cueva sigue animado. No se pausa SceneTree.
		s.set_process(false)
		# El primer fotograma tras «sale» lleva un exceso variable. Usar el
		# instante del evento para no adelantar el vuelo ni la recompensa.
		salida = s.T_ESTALLIDO + s.T_RUNA_TRAS_TAPA if s._anticipa else 1.75
		if s.usar_mixamo:
			salida = maxf(salida,s.contacto_mixamo+0.55)
		show()
		if not s.usar_mixamo and is_instance_valid(s._pj):
			var duracion := s._pj.duracion("kim_asustarse")
			if duracion > 0.0:
				s._pj.jugar("kim_asustarse", true, duracion / 2.75)
				reaccion = true
		# Ampliar la banda nítida para incluir el rostro y el grabado.
		if is_instance_valid(s.mundo) and "_tilt" in s.mundo:
			var tilt := s.mundo.get("_tilt") as TiltShift3D
			if is_instance_valid(tilt):
				var ancho := tilt.ancho
				tilt.ancho = maxf(ancho, 0.36)
				tree_exiting.connect(func():
					if is_instance_valid(tilt):
						tilt.ancho = ancho
				, CONNECT_ONE_SHOT)
	if reaccion and reloj >= 2.55:
		if is_instance_valid(s._pj):
			s._pj.jugar("idle")
		reaccion = false
	# La cámara sigue a Mid durante la elevación. El libro espera al final del gesto.
	if reloj < FIN_SORPRESA:
		var avance := (s._trav() - 0.045) * reloj / FIN_SORPRESA
		s._process(maxf(0.0, salida + avance - s.t))
		if not s.activa:
			return
		if not s.efectos_reducidos and is_instance_valid(s._pj) and is_instance_valid(s._cam_juego):
			# La interpolación de la órbita dejaba a Mid en la banda borrosa inferior.
			# Centrar la pareja en el plano de cámara sin tocar la cámara de juego.
			var peso := smoothstep(0.0, 0.65, reloj)
			var foco := (s._pj.global_position + Vector3.UP * 0.75).lerp(s._alto, 0.5)
			var local := s._cam.to_local(foco)
			s._cam.h_offset = lerpf(s._cam.h_offset, local.x, peso)
			s._cam.v_offset = lerpf(s._cam.v_offset, local.y, peso)
		s.fase = "elevación" if reloj < 1.45 else ("giro" if reloj < FIN_GIRO else "frente a Mid")
		_posar_losa()
		s._runa.hide()
		s._aro.hide()
		s._abanico.hide()
		queue_redraw()
		return
	if entrada < 1.0:
		if entrada == 0.0:
			var cam := s._cam
			plano_inicial = cam.global_transform
			plano_inicial.origin += plano_inicial.basis * Vector3(cam.h_offset,cam.v_offset,0)
			tam_inicial = cam.size
		entrada = minf(1.0, entrada + delta / TIEMPO_ENTRADA)
		# Abrir el libro en paralelo, sin cruzar el evento de vuelo hasta aceptar.
		var abre := salida + s._trav()
		var objetivo := abre + s.T_LIBRO_ABRE * minf(0.99, entrada * 1.34)
		s._process(maxf(0.0, objetivo - s.t))
		if not s.activa:
			return
		s.fase = "acercamiento" if entrada < 1.0 else "transcripción"
	else:
		s.fase = "aceptación" if pendiente else ("transcripción" if sello < 0 else "vinculación")
		fallo = maxf(0.0, fallo - delta)
		if sello >= 0:
			var anterior := sello
			sello += delta
			if anterior < CONTACTO and sello >= CONTACTO:
				Sfx.play(s.cofre, "pulso_resonante")
			if anterior < ALEJAR + 0.28 and sello >= ALEJAR + 0.28:
				# El viaje y el sonido ya ocurrieron en primer plano. Recuperar el libro
				# con la caligrafía completa justo antes de entregar la recompensa.
				s._eventos["inscribir"] = true
				var fin := salida + s._trav() + s.T_LIBRO_ABRE + s.T_VUELO_RUNA + s.T_ESCRITURA
				s._process(maxf(0.0,fin - 0.001 - s.t))
				if not s.activa:
					return
			if sello >= ALEJAR:
				s.fase = "despedida"
			if anterior < ALEJAR + 1.42 and sello >= ALEJAR + 1.42:
				Sfx.play(s.cofre,"libro_cierra")
	_posar_losa()
	_encuadrar()
	s._runa.hide()
	s._aro.hide()
	if sello >= ALEJAR:
		_cerrar(sello-ALEJAR)
	if sello >= FIN_RITUAL:
		# La ceremonia normal aún abriría y cerraría el duplicado al presentar la ficha.
		s._libro.hide()
		s._libro.queue_free()
		s._libro = null
		if is_instance_valid(s._pj):
			s._pj.terminar_ceremonia_libro()
		losa.hide()
		s.set_process(true)
		get_parent().queue_free()
		return
	queue_redraw()

func _cerrar(t: float) -> void:
	var libro := director._libro
	var cierre := smoothstep(0.65,1.49,t)
	var recoger := smoothstep(1.53,1.96,t)
	var acercar := smoothstep(0.69,1.46,t)
	var cinto := director._pj.punto_ceremonia_libro() if is_instance_valid(director._pj) else director._libro_pos-Vector3.UP*0.6
	libro.poner_apertura(1.0-cierre)
	if _plano_fijo():
		libro.global_position = director._libro_pos
		libro.scale = Vector3.ONE*director.ESCALA_LIBRO
	var mano := cinto + Vector3.UP*0.32
	var pj := director._pj
	if is_instance_valid(pj) and pj._ceremonia_libro_activa and t < 1.96:
		if not mano_preparada:
			mano_preparada = true
			var brazo := pj._brazo_libro()
			if is_instance_valid(brazo):
				var lado_anterior := brazo.lado
				brazo.lado = "derecha"
				tree_exiting.connect(func():
					if is_instance_valid(brazo):
						brazo.lado = lado_anterior
				, CONNECT_ONE_SHOT)
		pj._brazo_libro_peso(smoothstep(0.58,1.15,t)*(1.0-recoger))
		mano = pj.posicion_mano("derecha") + Vector3.UP*0.16 + plano_inicial.basis.x*0.09
	libro.global_position = libro.global_position.lerp(mano,acercar).lerp(cinto,recoger)
	libro.scale = Vector3.ONE*lerpf(lerpf(libro.scale.x,0.43,acercar),0.25,recoger)
	if t >= 1.96:
		libro.hide()
		if is_instance_valid(director._pj):
			director._pj.terminar_ceremonia_libro()

func _enfoque() -> float:
	return smoothstep(0.0,1.0,entrada) * (1.0-smoothstep(ALEJAR,TIEMPO_SELLO,sello))

func _plano_fijo() -> bool:
	return director.efectos_reducidos or not is_instance_valid(director._cam_juego)

func _encuadrar() -> void:
	var cam := director._cam
	if _plano_fijo():
		return
	var k := _enfoque()
	var frente := losa.global_basis.orthonormalized()
	var ejes := plano_inicial.basis.slerp(frente,k)
	var eje := size.y if cam.keep_aspect == Camera3D.KEEP_HEIGHT else size.x
	var escala := losa.largo / (460.0 * _escala())
	# Interpolar en torno a la piedra para que no se desplace al enderezar el plano.
	var origen := plano_inicial.affine_inverse() * losa.global_position
	var destino := Vector3(404.0 * _escala() * escala, 0, -1.12)
	var centro := origen.lerp(destino,k)
	cam.h_offset = 0
	cam.v_offset = 0
	cam.size = lerpf(tam_inicial, eje * escala, k)
	cam.global_transform = Transform3D(ejes, losa.global_position - ejes * centro)
	# Mantener el libro a la izquierda de la tabla durante toda la toma.
	var libro := director._libro
	var inicio := plano_inicial.affine_inverse() * director._libro_pos
	var fin := Vector3(-189.0 * _escala() * escala, 0, -0.85)
	libro.global_position = cam.global_transform * inicio.lerp(fin,k)
	var ancho := 788.0 * _escala() * escala / GrimorioArticulado3D.ANCHO_ABIERTO
	var tam := lerpf(director.ESCALA_LIBRO,ancho,k)
	libro.global_basis = (ejes * Basis(Vector3.RIGHT,PI*lerpf(0.33,0.5,k))).scaled(Vector3.ONE*tam)
	var opacidad := smoothstep(0.32,0.94,k)
	fondo.visible = opacidad > 0.0
	if fondo.visible:
		fondo.global_transform = Transform3D(ejes, losa.global_position - ejes.z * 0.135)
		velo.albedo_color = Color(0.012,0.023,0.026,opacidad)

func _posar_losa() -> void:
	# La losa mantiene su tamaño. Primero despeja la boca, luego gira sobre su centro.
	var tiempo := reloj
	var altura := smoothstep(0.10,FIN_ELEVACION,tiempo)
	var giro := smoothstep(1.40,FIN_GIRO,tiempo)
	var brillo := (1.0-smoothstep(0.0,0.32,sello)) if sello >= 0 else 0.0
	losa.posar(altura,giro,brillo)
	if sello >= ALEJAR:
		losa.deshacer(sello-ALEJAR)
	# Solo durante la escritura sustituimos la vista en perspectiva por el calco frontal.
	losa.transparency = smoothstep(0.0,0.42,_enfoque()) if _plano_fijo() else 0.0
	losa.visible = tiempo > 0.0 and losa.transparency < 1.0

func punto(i: int) -> Vector2:
	return pagina + (guia[i] - Vector2.ONE * 0.5) * lado

func boton_aceptar() -> Rect2:
	var tam := Vector2(322, 55) * _escala()
	return Rect2(size * 0.5 + Vector2(0, 285) * _escala() - tam/2, tam)

func _confirmar_trazo() -> void:
	pendiente = false
	sello = 0.0
	var a_mano := PackedVector2Array()
	for p in tinta:
		a_mano.append((p - pagina) / lado + Vector2.ONE * 0.5)
	director._guia = [a_mano]
	# Proyectar cada muestra de tinta sobre el grabado según la distancia recorrida.
	# Incluir sus esquinas incluso si el ratón solo dejó unas pocas muestras.
	var largo := _distancias(guia)
	var mano := _distancias(a_mano)
	origen_luz.clear()
	var destino := PackedVector2Array()
	var i := 1
	var j := 1
	origen_luz.append(guia[0])
	destino.append(tinta[0])
	while i < largo.size() and j < mano.size():
		var t := minf(largo[i], mano[j])
		origen_luz.append(guia[i-1].lerp(guia[i],inverse_lerp(largo[i-1],largo[i],t)))
		destino.append(tinta[j-1].lerp(tinta[j],inverse_lerp(mano[j-1],mano[j],t)))
		if t >= largo[i]:
			i += 1
		if t >= mano[j]:
			j += 1
	tinta = destino
	Sfx.play(director.cofre, "logro_brillo")

func _input(e: InputEvent) -> void:
	if not visible or entrada < 1 or sello >= 0 or not director.activa:
		return
	if pendiente:
		var aceptar: bool = e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
		if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A:
			aceptar = true
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_RIGHT:
				_borrar()
			elif e.button_index == MOUSE_BUTTON_LEFT and boton_aceptar().has_point(e.position):
				aceptar = true
			get_viewport().set_input_as_handled()
		if aceptar:
			get_viewport().set_input_as_handled()
			_confirmar_trazo()
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and e.position.distance_to(pagina) <= lado * 0.89:
				_borrar()
				fallo = 0
				dibuja = true
				_anotar(e.position)
				if pluma.stream:
					pluma.play()
			elif not e.pressed and dibuja:
				_anotar(e.position)
				_soltar()
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			_borrar()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and dibuja:
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_anotar(e.position)
		else:
			_borrar()
		get_viewport().set_input_as_handled()

func _borrar() -> void:
	pendiente = false
	pluma.stop()
	dibuja = false
	tinta.clear()
	paso = 0

func _anotar(p: Vector2) -> void:
	if p.distance_to(pagina) > lado * 0.91:
		_borrar()
		fallo = 1.4
		return
	if not tinta.is_empty() and tinta[-1].distance_to(p) < lado * 0.006:
		return
	var previo := p if tinta.is_empty() else tinta[-1]
	tinta.append(p)
	if paso < guia.size():
		var meta := punto(paso)
		var cerca := Geometry2D.get_closest_point_to_segment(meta,previo,p) if previo != p else p
		if meta.distance_to(cerca) <= lado * TOLERANCIA:
			paso += 1

func _distancias(pts: PackedVector2Array) -> PackedFloat64Array:
	var d := PackedFloat64Array([0.0])
	for i in range(1,pts.size()):
		d.append(d[-1]+pts[i-1].distance_to(pts[i]))
	for i in range(1,d.size()):
		d[i] /= d[-1]
	return d

func _recorrido_valido() -> bool:
	# La jugadora ya conoce el modelo. Basta con seguir los hitos en orden.
	if paso != guia.size() or tinta[0].distance_to(punto(0)) > lado*0.30 or tinta[-1].distance_to(punto(paso-1)) > lado*0.30:
		return false
	var recorrido := 0.0
	for i in range(1,tinta.size()):
		recorrido += tinta[i-1].distance_to(tinta[i])
	return recorrido < lado * 5.5

func _soltar() -> void:
	dibuja = false
	pluma.stop()
	if _recorrido_valido():
		pendiente = true
		Sfx.play(director.cofre, "trazo")
	else:
		fallo = 1.6
		paso = 0

func _texto(t: String, centro: Vector2, alto: int, color: Color) -> void:
	var px := maxi(11, roundi(alto * _escala()))
	var ancho := fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(fuente, centro + Vector2(-ancho/2, px * 0.32), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _draw() -> void:
	var s := director
	if not visible or not s.activa or not is_instance_valid(s._cam):
		return
	var u := _escala()
	var enfocar := _enfoque()
	if enfocar <= 0.0:
		return
	var piedra := size * 0.5 + Vector2(404,0)*u
	if _plano_fijo():
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.012,0.023,0.026,0.84*enfocar))
		_piedra(piedra,460.0*u,smoothstep(0.0,0.42,enfocar))
	elif entrada >= 1.0 and sello < 0:
		_piedra(piedra,460.0*u,1.0)
	var libro := smoothstep(0.86,1.0,enfocar)
	modulate.a = libro if not _plano_fijo() else 1.0
	if libro > 0.0:
		if not _plano_fijo():
			# La tinta se mueve con el papel hasta el último fotograma del acercamiento.
			var l := s._libro
			var pos := s._cam.unproject_position(l.global_position)
			var borde := s._cam.unproject_position(l.to_global(Vector3(0.48,0,0)))
			var factor := pos.distance_to(borde) / (394.0*u)
			draw_set_transform(pos-_centro_libro()*factor,0,Vector2.ONE*factor)
		_libro(libro if _plano_fijo() else 1.0,u)
		draw_set_transform(Vector2.ZERO)

	if sello >= 0.0 and sello < ALEJAR:
		_fusion(piedra,u)

func _fusion(piedra: Vector2,u: float) -> void:
	var viaje := smoothstep(0.13,CONTACTO,sello)
	var arco := sin(PI*clampf(sello/CONTACTO,0.0,1.0))
	var encaje := smoothstep(0.54,CONTACTO,sello)
	var pulso := smoothstep(CONTACTO,CONTACTO+0.52,sello)
	var alfa := 1.0-pulso
	var luz := PackedVector2Array()
	if director.efectos_reducidos:
		luz = tinta
		alfa *= smoothstep(0.14,CONTACTO,sello)
	else:
		var centro := piedra.lerp(pagina,viaje) + Vector2.UP * (64.0*u*arco)
		for i in origen_luz.size():
			var forma := (origen_luz[i]-Vector2.ONE*0.5)*u*239.2*(1.0+0.14*arco)
			luz.append(centro+forma.lerp(tinta[i]-pagina,encaje))
		if sello >= CONTACTO:
			draw_arc(pagina,lado*(0.48+0.29*pulso),0,TAU,96,Color(ORO,alfa),3*u,true)
		for i in range(0,luz.size(),maxi(1,floori(luz.size()/16.0))):
			var cola := Vector2(26+12*sin(i),12*cos(i*3.0))*u*arco
			draw_circle(luz[i]+cola,2.4*u*arco,Color(ORO,arco))
	var ancho := lerpf(12.0,6.0,encaje)*u
	for j in range(5,0,-1):
		draw_polyline(luz,Color(LUZ,0.065*alfa),ancho*(1+j*0.68),true)
	draw_polyline(luz,Color(LUZ,alfa),ancho,true)
	draw_polyline(luz,Color("f7ffeb",alfa),ancho*0.37,true)

func _piedra(c: Vector2,h: float,alfa: float) -> void:
	var tam := Vector2(h * textura.get_width() / textura.get_height(),h)
	draw_set_transform(c)
	if _plano_fijo():
		draw_texture_rect(textura,Rect2(-tam/2,tam),false,Color(Color.WHITE,alfa))
	if alfa < 0.5:
		draw_set_transform(Vector2.ZERO)
		return
	var pts := PackedVector2Array()
	for p in guia:
		pts.append((p - Vector2.ONE * 0.5)*h*0.52)
	var ancho := h*0.032
	for i in range(1,pts.size()):
		var a := pts[i-1]
		var b := pts[i]
		var bisel := Vector2(0,h*0.006)
		if _plano_fijo():
			draw_line(a+bisel,b+bisel,Color("d8c8a9"),ancho*1.1,true)
			draw_line(a,b,Color("211d1a"),ancho,true)
		var luz := 1.0 if i < paso else 0.0
		if i == paso and dibuja and not tinta.is_empty():
			var v := punto(i)-punto(i-1)
			luz = clampf((tinta[-1]-punto(i-1)).dot(v)/v.length_squared(),0,1)
			if tinta[-1].distance_to(punto(i-1)+v*luz)>lado*TOLERANCIA:
				luz = 0
		if sello >= 0:
			luz = 0.0
		if luz > 0:
			var extremo := a.lerp(b,luz)
			if not director.efectos_reducidos:
				for j in range(10,1,-1):
					draw_line(a,extremo,Color(LUZ,0.045),ancho*(1.0+j*0.27),true)
			draw_line(a,extremo,LUZ,ancho*0.84,true)
			draw_line(a,extremo,Color("e7fffb"),ancho*0.29,true)
	draw_set_transform(Vector2.ZERO)

func _libro(k: float,u: float) -> void:
	var tam := Vector2(800,490)*u
	var c := _centro_libro()
	if _plano_fijo():
		draw_texture_rect(LIBRO,Rect2(c-tam/2,tam),false,Color(Color.WHITE,k))
	if k < 0.8:
		return
	var izq := c - Vector2(157,0)*u
	var tinta_papel := Color(TINTA,k)
	_texto("Pulso", izq - Vector2(0,115)*u, 39, tinta_papel)
	_texto("Suelta una onda", izq + Vector2(0,102)*u, 21, tinta_papel)
	_texto("de su elemento.", izq + Vector2(0,130)*u, 21, tinta_papel)
	for i in range(3):
		draw_arc(izq, (36+24*i)*u,0,TAU,90,Color(TINTA,0.55-i*0.12),2*u,true)
	draw_circle(izq,6*u,tinta_papel)
	var titulo := "Glifo reconocido" if pendiente else ("Transcribe el glifo" if sello < 0 else ("Glifo aceptado" if sello >= CONTACTO else "Vinculando glifo"))
	_texto(titulo, pagina - Vector2(0,148)*u,22,tinta_papel)
	draw_arc(pagina,lado*0.674,0,TAU,96,Color(TINTA,0.28),1.6*u,true)
	if not pendiente and sello < 0:
		for i in range(1,guia.size()):
			draw_dashed_line(punto(i-1),punto(i),Color(TINTA,0.31),2.0*u,6*u)
	if tinta.size() > 1:
		var alfa := 1.0 if fallo<=0 else smoothstep(1.08,1.6,fallo)
		if pendiente or sello>=0:
			var radio := lado * 0.674
			draw_arc(pagina,radio,0,TAU,100,Color("247265"),3*u,true)
			for i in 4:
				var p := pagina + Vector2.RIGHT.rotated(i*PI*0.5)*radio
				draw_circle(p,6*u,Color("946426"))
				draw_circle(p,3*u,Color("ffe5a0"))
			draw_polyline(tinta, Color("71ffeb66"),11*u,true)
		if pendiente or dibuja or fallo>0 or sello>=0:
			draw_polyline(tinta, Color(TINTA if sello<0 and not pendiente else Color("105d55"),alfa),6*u,true)
	if dibuja and not tinta.is_empty():
		draw_texture_rect(PLUMA,Rect2(tinta[-1]-Vector2(11,125)*u,Vector2(136,136)*u),false)
	if paso<guia.size():
		var p := punto(paso)
		draw_circle(p,10*u,Color("fff0b5"))
		draw_circle(p,7*u,Color("167666"))
		draw_arc(p,14*u,0,TAU,36,Color("167666"),1.4*u,true)
	if pendiente:
		var boton := boton_aceptar()
		var sobre := boton.has_point(get_local_mouse_position())
		draw_rect(boton, Color("206151") if sobre else Color("123e35"))
		draw_rect(boton, ORO, false, 1.6*u)
		_texto("Aceptar glifo   ·   E", boton.get_center(), 24, ORO)
		_texto("Clic derecho para repetir el trazo", boton.get_center()+Vector2(0,49)*u,17,Color("e4dbc4"))
		return
	var pista := "Empieza en el punto verde y sigue la guía sin soltar."
	if fallo > 0:
		pista = "Prueba de nuevo desde abajo. Traza la figura de una vez."
	elif sello >= 0:
		return
	elif dibuja:
		pista = "Sigue el punto verde." if paso < guia.size() else "Suelta para comprobar el trazo."
	_texto(pista, size*0.5+Vector2(0,293)*u,23,ORO)


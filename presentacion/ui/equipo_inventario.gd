extends Control

const ATLAS = preload("res://art/ui/morral.png")
const CUERO := Rect2(1,1,624,623)
const FICHA := Rect2(628,1,625,622)
const BOLSILLO := Rect2(1,626,624,627)
const BOSQUE := Rect2(628,626,625,627)
const TINTA := Color("47270f")

func pestana_rect(i: int) -> Rect2:
	return Rect2(398 + 180*i, 12, 176, 44)

func cabecera() -> void:
	for y in [56, 593]:
		draw_line(Vector2(70,y),Vector2(1082,y),ORO,1,true)
	for i in PAGINAS.size():
		var r := pestana_rect(i)
		var activa_tab := i == pag_activa
		var fondo := Color("eeb34c") if activa_tab else Color("123924")
		var tinta := TINTA if activa_tab else LUZ
		BolsaUI._caja(fondo,ORO,2,9).draw(get_canvas_item(),r)
		BolsaUI.discontinuo(self,BolsaUI.camino(r.grow(-4),6),Color(tinta,0.5),1,4,3)
		var p := r.get_center()
		if i == 0:
			MenuPestanas.icono(self,"inventario",p-Vector2(48,0),12,tinta,fondo)
		else:
			var a := p-Vector2(54,0)
			draw_colored_polygon(PackedVector2Array([a+Vector2(-13,-5),a+Vector2(-5,-11),a+Vector2(0,-7),a+Vector2(5,-11),a+Vector2(13,-5),a+Vector2(10,1),a+Vector2(7,0),a+Vector2(7,11),a+Vector2(-7,11),a+Vector2(-7,0),a+Vector2(-10,1)]),tinta)
		texto("Bolsa" if i==0 else "Equipo",p.x+14,42,24,tinta)
		var lado := -1 if i==0 else 1
		texto("Q" if i==0 else "E",p.x+lado*111,41,18)
		rama(Vector2(p.x+lado*135,36),Vector2(lado*56,-5))

const Joyas = preload("res://jugador/engarces.gd")
const BR = preload("res://arte/iconos/brazal_resguardo.png")
const ORO := Color("d9a64e")
const LUZ := Color("ffe6ac")
const NOMBRES = ["Resina","Baba","Humo","Rocío"]
const EFECTOS = ["Las flechas rebotan en llamas.","Atrapa flechas y ralentiza al atacante.","Disuelve flechas y oculta al bloquear.","Apaga flechas y moja al atacante."]
## 20/12 (Pablo: el libro solo para anotaciones; «lo otro, como el traje», aparte): esta pantalla es LO QUE LLEVAS, con dos pestañas, Bolsa | Equipo.
const PAGINAS = [0,4]
var menu
## 20/12: con `solo_marco` solo se pinta el fondo oscuro y las pestañas (sin retrato ni brazal); `MenuPestanas` lo pone debajo de la bolsa.
var solo_marco := false
var pag_activa := 1                                ## la pestaña resaltada (índice en PAGINAS): 0 = Bolsa, 1 = Equipo
var fuente := SystemFont.new()
var prendas: Array = []
var sel := 0
var consulta := -1
var elegida := -1
var activa := -1
var retrato: Pj3D
var pose: Inspeccion
var brazal: Node3D
var grandes
var chicas
var t := 0.0
var giro := -0.39
var angulo := -0.39
var entrada := 0.0
var vuelta := 0.0
var impulso := 0.0
var vistas: Array[SubViewport] = []
var halo := GradientTexture2D.new()

var detalle := false
var avance := 0.0
var enfoque := 0.0
var acento := 0.0
var lente: Camera3D
var visor: TextureRect
var orientacion := 0.0
var seguimiento := 0.0

func enfocar(valor: bool) -> void:
	if not is_instance_valid(chicas):
		return
	detalle = valor
	if detalle:
		orientacion = 0.0
	Sfx.play_ui("ui_tick")

func _restablecer() -> void:
	if detalle and is_instance_valid(visor):
		visor.modulate.a = 0.0
	detalle = false
	avance = 0.0
	enfoque = 0.0
	if is_instance_valid(lente):
		lente.transform = Transform3D(Basis.IDENTITY,Vector3(0,0.49,2))
		lente.size = 1.115

func _camara_muneca() -> void:
	if not visible or not is_instance_valid(chicas) or enfoque <= 0.0:
		return
	# El anclaje ya contiene la pose y el ajuste propio de cada manga.
	var marco: Transform3D = chicas.global_transform
	var base := marco.basis.orthonormalized()
	var normal := base.z.rotated(base.y,clampf(orientacion+seguimiento,-0.32,0.32))
	var arriba := (base.x*0.69-base.y*0.724).normalized()
	var destino := Basis.looking_at(-normal,arriba)
	var rotacion := Basis.IDENTITY.slerp(destino,enfoque)
	var centro := Vector3(0,0.49,0).lerp(marco.origin+marco.basis.y*0.005,enfoque)
	var alto := maxf(marco.basis.y.length()*0.25,marco.basis.x.length()*0.19)
	lente.size = exp(lerpf(log(1.115),log(alto),enfoque))
	# Acercamiento óptico. La cámara queda siempre fuera de la malla.
	lente.transform = Transform3D(rotacion,centro+rotacion.z*2.0)

func _avanzar_zoom(dt: float) -> void:
	if visor != null:
		visor.modulate.a = move_toward(visor.modulate.a,1.0,dt*8.0)
	var objetivo_gema := (1.5-elegida)*0.115 if elegida>=0 else 0.0
	seguimiento = lerpf(seguimiento,objetivo_gema,1.0-exp(-9.0*dt))
	var giro_manual := float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))
	if detalle:
		orientacion = clampf(orientacion+giro_manual*dt,-0.28,0.28)
	else:
		giro += giro_manual*dt*2.0
	var objetivo := -0.39 if detalle else giro
	angulo = lerp_angle(angulo,objetivo,1.0-exp(-10.0*dt))
	var listo := detalle and entrada>0.57 and absf(angle_difference(angulo,objetivo))<0.24
	avance = move_toward(avance,1.0 if listo else 0.0,dt/0.75)
	enfoque = smoothstep(0.0,1.0,avance)
	if avance<=0.0 and lente != null:
		lente.transform = Transform3D(Basis.IDENTITY,Vector3(0,0.49,2))
		lente.size = 1.115
	acento = maxf(0.0,acento-dt*2.7)


func _ready() -> void:
	size = Vector2(1152,648)
	fuente.font_names = PackedStringArray(["Georgia","Noto Serif","DejaVu Serif"])
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5,0.5)
	halo.fill_to = Vector2(1,0.5)
	halo.gradient = Gradient.new()
	halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0)])
	visibility_changed.connect(_pausa)

func _pausa() -> void:
	if not visible:
		_restablecer()
	for sv in vistas:
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
		sv.process_mode = Node.PROCESS_MODE_ALWAYS if visible else Node.PROCESS_MODE_DISABLED

func _visor(rect: Rect2, alto: float, y: float) -> SubViewport:
	var sv := SubViewport.new()
	sv.gui_disable_input = true
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.size = Vector2i(rect.size*1.6)
	add_child(sv)
	vistas.append(sv)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = alto
	cam.position = Vector3(0,y,2)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.TRANSPARENT
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe6d4")
	env.ambient_light_energy = 0.62
	cam.environment = env
	sv.add_child(cam)
	for i in 2:
		var luz := DirectionalLight3D.new()
		luz.rotation_degrees = Vector3(-38, -35 if i==0 else 145,0)
		luz.light_color = Color("fff3de") if i==0 else Color("ffcb86")
		luz.light_energy = 0.94 if i==0 else 1.25
		sv.add_child(luz)
	var tex := TextureRect.new()
	tex.texture = sv.get_texture()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.position = rect.position
	tex.size = rect.size
	tex.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(tex)
	if vistas.size()==2:
		lente = cam
		visor = tex
		_borde()
	return sv

func abrir() -> void:
	_restablecer()
	var real := Atuendos.pj_de(get_tree())
	var cuerpo := Atuendos.cuerpo_de(real)
	prendas.clear()
	for id in Atuendos.ids():
		if cuerpo.is_empty() or not Atuendos.prendas(id,cuerpo).is_empty():
			prendas.append(id)
	sel = maxi(0,prendas.find(Atuendos.puesto(real)))
	activa = -1
	elegida = -1
	var lanz := get_tree().get_first_node_in_group("spellcaster")
	if lanz != null and lanz.jugador is Jugador3D and lanz.jugador.guardia != null:
		activa = Joyas.EFECTOS.find(lanz.jugador.guardia.infusion)
	consulta = -1
	elegida = activa
	if cuerpo.is_empty():
		return
	if brazal == null:
		brazal = Equipo3D.pieza(Equipo3D.BRAZAL_ID)
		_visor(Rect2(700,90,436,264),0.128,0).add_child(brazal)
		grandes = Joyas.montar(brazal)
		_visor(Rect2(347,47,357,515),1.115,0.49)
	if retrato == null or retrato.id != cuerpo:
		if retrato != null:
			retrato.queue_free()
		chicas = null
		pose = null
		retrato = Pj3D.new()
		vistas[1].add_child(retrato)
		if not retrato.cargar(cuerpo):
			retrato.visible = false
			return
		retrato.set_alto(1.0)
		retrato.jugar("idle")
		var pieza := retrato.pieza_equipo(Equipo3D.BRAZAL_ID)
		if pieza != null:
			pieza.visible = true
			chicas = Joyas.montar(pieza)
			var n: Node = pieza
			while n != null and not n is Skeleton3D:
				n = n.get_parent()
			if n != null:
				n.set_meta("inspeccion_equipo",true)
				pose = Inspeccion.new()
				pose.pieza = pieza
				n.add_child(pose)
				pose.preparar()
				n.skeleton_updated.connect(_camara_muneca)
	grandes.enviar(-1,t)
	if is_instance_valid(chicas):
		chicas.enviar(-1,t)
	_pausa()
	_vestir()
	_process(0)

func id_elegido() -> String:
	return prendas[sel] if sel < prendas.size() else ""

func _vestir() -> void:
	if retrato == null:
		return
	var ropa := Atuendos.prendas(id_elegido(),retrato.id)
	if ropa.is_empty():
		return
	for p in retrato.ropa_puesta().duplicate():
		retrato.quitar_ropa(p)
	var bien := true
	for p in ropa:
		bien = retrato.poner_ropa(p) and bien
	_ajustar_mangas()
	retrato.visible = bien
	entrada = 0.0
	impulso = 1.0

func mover(d: int) -> void:
	var otro := clampi(sel+d,0,prendas.size()-1)
	if otro != sel:
		_restablecer()
		sel = otro
		_vestir()
		Sfx.play_ui("ui_tick")

func ponerse() -> bool:
	return menu.ponerse_atuendo(id_elegido())

func mostrar(i: int) -> void:
	if i>=0 and not Estado.i().engarzada(i):
		consulta = i
		Sfx.play_ui("ui_tick")
		return
	consulta = -1
	if i == elegida or grandes == null:
		return
	grandes.enviar(i,t)
	if is_instance_valid(chicas):
		chicas.enviar(i,t)
	elegida = i
	acento = 1.0
	impulso = 1
	vuelta = 0
	if i>=0:
		Joyas.sonar(i)
	else:
		Sfx.play_ui("ui_tick")

func tecla(k: Key) -> bool:
	if k == KEY_Z or (k == KEY_ESCAPE and detalle):
		enfocar(not detalle)
	elif k >= KEY_1 and k <= KEY_4:
		mostrar(k-KEY_1)
	elif k == KEY_F:
		ponerse()
	elif k == KEY_R:
		mostrar(activa)
	else:
		return false
	return true

func _process(dt: float) -> void:
	if solo_marco and visible:
		var vista := get_viewport_rect().size
		scale = Vector2.ONE * minf(vista.x/size.x,vista.y/size.y)
		position = (vista-size*scale)*0.5
		return
	if not visible or brazal == null or retrato == null:
		return
	var pantalla := get_viewport_rect().size
	scale = Vector2.ONE * minf(pantalla.x/size.x,pantalla.y/size.y)
	position = (pantalla-size*scale)*0.5
	t += dt
	impulso = maxf(0,impulso-dt*1.35)
	_avanzar_zoom(dt)
	visor.material.set_shader_parameter("detalle",smoothstep(0.0,0.45,enfoque))
	entrada = minf(entrada+dt,1.0)
	retrato.rotation.y = angulo+0.045*sin(t*1.25)+0.09*sin(impulso*PI)
	if is_instance_valid(pose):
		pose.fase = t*1.45
		pose.detalle = enfoque
		pose.atuendo = id_elegido()
		pose.influence = smoothstep(0.0,0.68,entrada)*(0.965+0.035*cos(t*1.12))
	brazal.basis = Basis(Vector3.BACK,-0.38+0.05*sin(t))*Basis(Vector3.RIGHT,-0.23)*Basis(Vector3.UP,PI-0.09+vuelta+0.155*sin(t*1.55)-0.12*sin(impulso*PI))*Basis(Vector3.RIGHT,PI)*Joyas.tubo().transposed()
	brazal.position.y = sin(t*2)*0.0016
	if consulta>=0 and Estado.i().engarzada(consulta):
		mostrar(consulta)
	grandes.iluminar(elegida,t)
	if is_instance_valid(chicas):
		chicas.iluminar(elegida,t)
		if elegida>=0:
			chicas.luz.light_energy *= 1.0+acento*0.7
			chicas.piedras[elegida].emission_energy_multiplier += acento
	queue_redraw()

func carta(i: int) -> Rect2:
	return Rect2(31+161*(i%2),106+151*floori(i/2.0),149,141)

func gema(i: int) -> Rect2:
	return Rect2(735+i*94,390,84,86)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if ev.position.x > 690:
			vuelta += ev.relative.x*0.015
		else:
			if detalle:
				orientacion = clampf(orientacion+ev.relative.x*0.003,-0.28,0.28)
			else:
				giro += ev.relative.x*0.014
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = ev.position
		for i in PAGINAS.size():
			if pestana_rect(i).has_point(p):
				menu.cambiar_pestana(PAGINAS[i])
				return
		if solo_marco:
			return
		for i in prendas.size():
			if carta(i).has_point(p):
				if sel == i:
					ponerse()
				else:
					mover(i-sel)
				return
		for i in 4:
			if gema(i).has_point(p):
				mostrar(i)
				return
		if Rect2(30,460,145,116).has_point(p):
			menu.ir_a_glifos()
		elif Rect2(190,460,150,116).has_point(p) or Rect2(700,90,436,264).has_point(p):
			enfocar(not detalle)
		elif Rect2(360,550,324,44).has_point(p):
			ponerse()

func texto(s: String, x: float,y: float, px: int,c := LUZ) -> void:
	var papel := x > 690 and y > 56 and y < 593
	if papel:
		c = TINTA if c == LUZ else Color("764013")
		var ancho := 306 if y < 90 or y > 542 else 390
		while px > 11 and fuente.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > ancho:
			px -= 1
	var p := Vector2(x-fuente.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/2,y)
	if not papel and c != TINTA:
		draw_string(fuente,p+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color.BLACK)
	draw_string(fuente,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func brillo(r: Rect2,c: Color) -> void:
	draw_texture_rect(halo,r,false,c)

func marco(r: Rect2, seleccionado: bool) -> void:
	var a := r.position
	var b := r.end
	var pts := PackedVector2Array([a+Vector2(12,0),Vector2(b.x-12,a.y),Vector2(b.x,a.y+12),b-Vector2(0,12),b-Vector2(12,0),Vector2(a.x+12,b.y),Vector2(a.x,b.y-12),a+Vector2(0,12),a+Vector2(12,0)])
	draw_texture_rect_region(r,ATLAS,BOLSILLO)
	brillo(r,Color("986125a0") if seleccionado else Color("66492666"))
	if seleccionado:
		draw_polyline(pts,Color("ffa62931"),7,true)
	draw_polyline(pts,Color("ffdb70") if seleccionado else Color("776135"),1.7,true)

func rama(origen: Vector2, d: Vector2) -> void:
	var perpendicular := d.orthogonal()
	draw_line(origen,origen+d,ORO,1,true)
	for j in 5:
		var a := origen+d*(j*0.17)
		var lado := perpendicular*(1 if j%2==0 else -1)
		draw_colored_polygon(PackedVector2Array([a,a+d*0.10+lado*0.13,a+d*0.25+lado*0.16,a+d*0.15+lado*0.04]),ORO)

func _draw() -> void:
	if brazal == null and not solo_marco:
		return
	draw_rect(Rect2(-3000,-3000,7200,7200),Color("0a130f"))
	draw_texture_rect_region(Rect2(Vector2.ZERO,size),ATLAS,CUERO)
	cabecera()
	if solo_marco:
		texto(menu.pista(),576,623,16)
		return
	draw_texture_rect_region(Rect2(352,59,335,531),ATLAS,BOSQUE)
	draw_texture_rect_region(Rect2(690,58,443,534),ATLAS,FICHA)
	brillo(Rect2(372,500,310,64),Color("08080399"))
	draw_rect(Rect2(352,550,335,40),Color("091e16cf"))
draw_circle(Vector2(1020,34),11,ORO)
	draw_circle(Vector2(1020,34),8,Color("855010"),false,2,true)
	texto(str(Estado.i().oro),1063,41,22)
	texto("Vestuario",186,85,27)
	texto("Accesorios",186,443,25)
	texto("Brazal del Resguardo",916,83,27)
	var total_gemas := 0
	for i in 4:
		if Estado.i().engarzada(i):
			total_gemas += 1
	texto("Gemas   %d/4"%total_gemas,916,373,23)
	for d in [-1,1]:
		for fila in [78,436]:
			rama(Vector2(186+d*78,fila),Vector2(d*50,-7))
		
		rama(Vector2(916+d*63,365),Vector2(d*54,-6))
	var puesto := Atuendos.puesto(Atuendos.pj_de(get_tree()))
	for i in prendas.size():
		var r := carta(i)
		marco(r,i==sel)
		var id: String = prendas[i]
		var icono: Texture2D = Objetos.icono(id,160.0)
		if icono:
			draw_texture_rect(icono,Rect2(r.get_center()-Vector2(68,73),Vector2(136,136)),false,Color.WHITE if Atuendos.tiene(id) else Color("797974"))
		if id == puesto:
			draw_polyline(PackedVector2Array([r.end-Vector2(31,25),r.end-Vector2(24,18),r.end-Vector2(11,34)]),Color("ffdb62"),4,true)
		if not Atuendos.tiene(id):
			texto("Por conseguir",r.get_center().x,r.end.y-10,15)
	for i in 2:
		var r := Rect2(31+161*i,459,149,115)
		marco(r,i==1 and detalle)
		if i==1:
			draw_texture_rect(BR,Rect2(r.get_center()-Vector2(75,88),Vector2(150,150)),false)
		else:
			draw_texture_rect(preload("res://art/ui/grimorio.png"),Rect2(r.get_center()-Vector2(54,50),Vector2(108,75)),false)
		texto(("Alejar  [Z]" if detalle else "Brazal  [Z]") if i==1 else "Grimorio",r.get_center().x,564,17)
	texto(Objetos.nombre(id_elegido()),524,578,20)
	for i in 4:
		var r := gema(i)
		var p := r.get_center()-Vector2(0,16)
		var color: Color = Joyas.COLORES[i]
		if not Estado.i().engarzada(i):
			if consulta==i:
				BolsaUI._caja(Color("efb44147"),ORO,2,12).draw(get_canvas_item(),r)
			draw_circle(p,19,ORO.darkened(0.35),true,-1,true)
			draw_circle(p,16,Color("110e12"),true,-1,true)
			draw_arc(p,17,0.2,PI-0.2,32,ORO,2,true)
			texto(str(i+1),p.x,p.y+5,15,ORO)
			texto(NOMBRES[i],p.x,452,17,ORO)
			texto("Vacío",p.x,470,14,ORO)
			continue
		if elegida==i:
			BolsaUI._caja(Color("efb44147"),ORO,2,12).draw(get_canvas_item(),r)
			brillo(Rect2(p-Vector2(42,40),Vector2(84,80)),Color(color,0.55))
		draw_circle(p,19,ORO,true,-1,true)
		for j in 8:
			var a := Vector2.from_angle(PI*j/4)*16
			var b := a.rotated(PI/4)
			draw_colored_polygon(PackedVector2Array([p,p+a,p+b]),color.darkened(0.13*(j%4)))
		draw_circle(p,10,color)
		draw_circle(p-Vector2(5,6),3,Color.WHITE)
		texto(NOMBRES[i],p.x,452,17)
		texto("× "+str(Estado.i().cuenta(Guardia.ESENCIAS[i])),p.x,470,14,ORO)
	draw_line(Vector2(722,489),Vector2(1110,489),ORO)
	if consulta>=0:
		texto("Engarce de "+NOMBRES[consulta].to_lower(),916,522,23,LUZ)
		texto("Recompensa legendaria",916,551,17,ORO)
	elif elegida>=0:
		texto(NOMBRES[elegida]+(" activa" if elegida==activa else " · Vista previa"),916,522,23,Joyas.COLORES[elegida])
		texto(EFECTOS[elegida],916,551,17)
	else:
		texto("Resguardo",916,522,23,LUZ)
		texto("Elige un hueco para ver dónde conseguir la gema." if total_gemas==0 else "Elige una esencia para ver su efecto.",916,551,17)
	texto(Estado.PISTAS_GEMAS[consulta] if consulta>=0 else ("Busca cofres legendarios" if total_gemas==0 else "Recarga por síntesis en la hoguera o con el alquimista"),916,577,15,ORO)
	texto("Z   Alejar       A / D   Inclinar       1–4   Esencias       R   Restablecer       Esc   Volver" if detalle else "Flechas   Vestuario      F   Equipar      Z   Brazal      A / D   Girar      1–4   Esencias      %s   Bolsa      Esc   Volver"%Controles.texto_teclas("mochila"),576,623,17)


## El codo queda bajo y la mano cruza el pecho. Conserva los dedos del idle.
class Inspeccion extends GuardiaBrazo3D:
	var pieza: Node3D
	var detalle := 0.0
	var fase := 0.0
	var atuendo := ""
	var cabeza := -1

	func _aplicar() -> void:
		if not preparado or not is_instance_valid(pieza):
			return
		var sk := get_parent() as Skeleton3D
		var padre := sk.get_bone_global_pose(sk.get_bone_parent(_brazo)).basis.orthonormalized()
		var mirar := 0.5+0.5*sin(fase*0.83)
		var brazo := Vector3(0.27,-0.81+0.055*mirar,0.77)
		var antebrazo := Vector3(-0.88,0.325+0.14*mirar,0.51+0.055*cos(fase))
		match atuendo:
			"atuendo_sumicio":
				brazo = Vector3(0.41,-0.86,1.05)
				antebrazo.y -= 0.07
				antebrazo.z += 0.08
			"atuendo_verde":
				brazo.z += 0.18
				antebrazo.z += 0.11
				antebrazo.y -= 0.06
			"atuendo_teja":
				brazo.x = 0.42
				antebrazo.y += 0.13
		brazo = brazo.lerp(Vector3(0.38,-0.52,1.25),detalle)
		antebrazo = antebrazo.lerp(Vector3(-0.88,0.42,0.63),detalle)
		for par in [[_brazo,_antebrazo,brazo],[_antebrazo,_mano,antebrazo]]:
			var h: int = par[0]
			var dir: Vector3 = par[2].normalized()
			var b := padre*sk.get_bone_rest(h).basis.orthonormalized()
			var eje := (b*sk.get_bone_rest(par[1]).origin).normalized()
			b = Basis(Quaternion(eje,dir))*b
			if h == _antebrazo:
				var piedra := (b*pieza.basis*Joyas.tubo().z).slide(dir).normalized()
				var frente := Vector3(0.30,0.10+0.32*mirar,1).slide(dir).normalized()
				b = Basis(dir,piedra.signed_angle_to(frente,dir))*b
			sk.set_bone_pose_rotation(h,(padre.inverse()*b).get_rotation_quaternion())
			padre = b
		sk.set_bone_pose_rotation(_mano,sk.get_bone_rest(_mano).basis.orthonormalized().get_rotation_quaternion())


		if cabeza < 0:
			cabeza = Equipo3D._hueso(sk,"Head")
		if cabeza >= 0:
			var q := sk.get_bone_pose_rotation(cabeza)
			var ejes := sk.get_bone_global_pose(cabeza).basis.orthonormalized().inverse()
			var inclinar := Quaternion(ejes*Vector3.RIGHT,0.055+0.17*mirar)
			var seguir := Quaternion(ejes*Vector3.UP,0.045+0.105*mirar)
			sk.set_bone_pose_rotation(cabeza,q*seguir*inclinar)

# Ajuste local del puño de la copia del visor. Las prendas y las superficies
# ocultas siguen completas al cambiar la cámara, sin recortes por transparencia.
func _ajustar_mangas() -> void:
	if not is_instance_valid(chicas):
		return
	for nodo in retrato.find_children("*","MeshInstance3D",true,false):
		var mi := nodo as MeshInstance3D
		var id := String(mi.get_meta("ropa_id",""))
		if id not in ["tunica_campana_int","conjunto_int"] or mi.skin == null:
			continue
		if not mi.has_meta("patron_manga"):
			mi.set_meta("patron_manga",mi.mesh)
		var original := mi.get_meta("patron_manga") as ArrayMesh
		if id_elegido() not in ["atuendo_sumicio","atuendo_verde"]:
			mi.mesh = original
			continue
		var enlace := -1
		for i in mi.skin.get_bind_count():
			if String(mi.skin.get_bind_name(i)).ends_with("LeftForeArm"):
				enlace = i
				break
		if enlace<0:
			continue
		var tubo: Transform3D = pose.pieza.transform*chicas.transform
		var a_local := tubo.affine_inverse()*mi.skin.get_bind_pose(enlace)
		var a_modelo := a_local.affine_inverse()
		var nueva := ArrayMesh.new()
		for s in original.get_surface_count():
			var a := original.surface_get_arrays(s)
			var zona := original.surface_get_name(s)
			var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var paso := int(pesos.size()/vertices.size())
			if id=="tunica_campana_int" or zona in ["camisa_brazo","Conjunto2"]:
				for j in vertices.size():
					var p := a_local*vertices[j]
					var radio := Vector2(p.x,p.z).length()
					if absf(p.y)>0.084 or radio>0.10 or vertices[j].x<0.15:
						continue
					var k := 1.0-smoothstep(0.046,0.084,absf(p.y))
					var factor := lerpf(1.0,minf(1.0,(0.021 if id=="conjunto_int" else 0.024)/maxf(radio,0.0001)),k)
					vertices[j] = a_modelo*Vector3(p.x*factor,p.y,p.z*factor)
					# El puño ceñido acompaña el giro del antebrazo.
					var menor := j*paso
					for b in range(menor,menor+paso):
						if indices[b]==enlace:
							menor = b
							break
						if pesos[b]<pesos[menor]:
							menor = b
					var suma := 1.0-pesos[menor] if indices[menor]!=enlace else 1.0
					if indices[menor]!=enlace:
						pesos[menor] = 0.0
						indices[menor] = enlace
					for b in range(j*paso,(j+1)*paso):
						pesos[b] *= (1.0-k)/maxf(0.001,suma)
					pesos[menor] += k
				a[Mesh.ARRAY_VERTEX] = vertices
				a[Mesh.ARRAY_BONES] = indices
				a[Mesh.ARRAY_WEIGHTS] = pesos
			nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if paso==8 else 0)
			nueva.surface_set_name(s,zona)
			nueva.surface_set_material(s,original.surface_get_material(s))
		mi.mesh = nueva

func _borde() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type canvas_item;
uniform float detalle = 0.0;
void fragment() {
	vec2 dist = min(UV,vec2(1.0)-UV);
	float borde = smoothstep(0.0,0.095,dist.x)*smoothstep(0.0,0.095,dist.y);
	COLOR.a *= mix(1.0,borde,detalle);
}
"""
	visor.material = mat
	visor.modulate.a = 0.0


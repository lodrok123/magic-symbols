extends Control

const ATLAS = preload("res://art/ui/morral.png")
const CUERO := Rect2(1,1,624,623)
const FICHA := Rect2(628,1,625,622)
const BOLSILLO := Rect2(1,628,624,625)
const BOSQUE := Rect2(628,628,625,625)
const TINTA := Color("44362c")

func pestana_rect(i: int) -> Rect2:
	return Rect2(398 + 180*i, 12, 176, 44)

# Mantener las cantoneras a escala aunque el centro se ensanche.
func cuero_exterior() -> void:
	var borde := Vector2(106,110)
	var escala := Vector2(0.54,0.54)
	draw_set_transform(Vector2.ZERO,0,escala)
	RenderingServer.canvas_item_add_nine_patch(get_canvas_item(),Rect2(Vector2.ZERO,size / escala),CUERO,ATLAS.get_rid(),borde,borde,RenderingServer.NINE_PATCH_STRETCH,RenderingServer.NINE_PATCH_STRETCH,true,Color.WHITE)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func cabecera() -> void:
	for y in [56, 593]:
		draw_line(Vector2(70,y),Vector2(1082,y),ORO,1,true)
	# La cocina es modal: E prepara el plato y no cambia a Equipo.
	if solo_marco and menu != null and menu.cocina.activa:
		texto("Bolsa   ·   Cocina",576,41,24,LUZ)
		return
	for i in PAGINAS.size():
		var r := pestana_rect(i)
		var activa_tab := i == pag_activa
		var fondo := Color("dbc39b") if activa_tab else Color("324d43")
		var tinta := TINTA if activa_tab else LUZ
		BolsaUI._caja(fondo,ORO,2,9).draw(get_canvas_item(),r)
		BolsaUI.discontinuo(self,BolsaUI.camino(r.grow(-4),6),Color(tinta,0.5),1,4,3)
		var p := r.get_center()
		BolsaUI.ArteMorral.dibujar(self,"inventario" if i == 0 else "vestuario",p-Vector2(52,0),33)
		texto("Bolsa" if i==0 else "Equipo",p.x+14,42,24,tinta)
		var lado := -1 if i==0 else 1
		texto("Q" if i==0 else "E",p.x+lado*111,41,18)
		rama(Vector2(p.x+lado*135,36),Vector2(lado*56,-5))

const Joyas = preload("res://jugador/engarces.gd")
const BR = preload("res://arte/iconos/brazal_resguardo.png")
const ORO := Color("c6ad82")
const LUZ := Color("f5ebd6")
const NOMBRES = ["Fuego","Tierra","Humo","Agua"]
const EFECTOS = ["Las flechas rebotan en llamas.","Bloquea sin retroceder.","Disuelve flechas y oculta al bloquear.","Amortigua golpes y apaga flechas."]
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

var resumen := false
var visor_brazal: TextureRect

func _resumen(ver: bool) -> void:
	if resumen == ver:
		return
	Sfx.clic_menu("ui_cambiar" if ver else "ui_volver")
	resumen = ver
	if ver:
		desplegar(false)
		_restablecer()
	queue_redraw()


func enfocar(valor: bool) -> void:
	resumen = false
	if not is_instance_valid(chicas):
		return
	detalle = valor
	if detalle:
		desplegar(false)
		orientacion = 0.0
	Sfx.clic_menu("ui_cambiar" if valor else "ui_volver")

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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
	if vistas.size()==1:
		visor_brazal = tex
	if vistas.size()==2:
		lente = cam
		visor = tex
		_borde()
	return sv

func abrir() -> void:
	resumen = false
	desplegado = false
	apertura = 0.0
	primera = 0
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
	retrato.visible = bien
	entrada = 0.0
	impulso = 1.0

func mover(d: int) -> void:
	if not desplegado:
		desplegar(true)
	var otro := clampi(sel+d,0,prendas.size()-1)
	if otro != sel:
		_restablecer()
		sel = otro
		primera = clampi(primera,maxi(0,sel-MAX_FILAS+1),sel)
		_vestir()
		Sfx.clic_menu("ui_tick", -23.0)

func ponerse() -> bool:
	var ok: bool = menu.ponerse_atuendo(id_elegido())
	if ok:
		desplegar(false)
	return ok

func mostrar(i: int) -> void:
	resumen = false
	if desplegado:
		desplegar(false)
	if i>=0 and not Estado.i().engarzada(i):
		if consulta != i:
			Sfx.clic_menu("ui_tick")
		consulta = i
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
		Sfx.clic_menu("ui_tick")

func tecla(k: Key) -> bool:
	if k == KEY_G or (k == KEY_ESCAPE and resumen):
		_resumen(not resumen)
	elif k == KEY_V or (k == KEY_ESCAPE and desplegado and not detalle):
		alternar_vestuario()
	elif k == KEY_Z or (k == KEY_ESCAPE and detalle):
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
	if visible and not solo_marco and apertura != float(desplegado):
		apertura = move_toward(apertura,float(desplegado),dt/0.18)
		queue_redraw()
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

const CABECERA_ROPA := Rect2(31,74,304,46)
const MAX_FILAS := 5
var desplegado := false
var apertura := 0.0
var primera := 0

# Solo suena la acción directa. Al equipar ya suena la hebilla.
func alternar_vestuario() -> void:
	desplegar(not desplegado)
	Sfx.clic_menu("ui_cambiar" if desplegado else "ui_volver")


func desplegar(valor: bool) -> void:
	if valor:
		resumen = false
		_restablecer()
	desplegado = valor
	primera = clampi(sel-2,0,maxi(0,prendas.size()-MAX_FILAS))
	if not Sensacion3D.ACTIVA:
		apertura = float(valor)
	queue_redraw()

const ICONOS_PASIVAS := preload("res://art/ui/pasivas.png")
const FICHAS := {
	"atuendo_verde": ["Túnica verde y capa corta con", "capucha de viaje."],
	"atuendo_aventurera": ["Túnica de manga corta con ribetes", "dorados y broche de jade."],
	"atuendo_teja": ["Túnica cruzada de color teja,", "mangas de lino y pañuelo rojo."],
	"atuendo_sumicio": ["El uniforme de la Torre Verde lleva", "capa roja, capucha y zurrón."],
	"atuendo_lobo": ["Túnica azul cruzada, pañuelo rojo", "y mallas de montar."]
}

func carta(i: int) -> Rect2:
	var n := mini(MAX_FILAS,prendas.size())
	var separacion := 62.0
	var centro := CABECERA_ROPA.get_center().x
	return Rect2(centro+(i-primera-(n-1)*0.5)*separacion-27,128,54,52)

func alto_lista() -> float:
	return 206.0 + 62.0*smoothstep(0,1,apertura)

func ficha_rect() -> Rect2:
	return Rect2(31,126+alto_lista()-206,304,202)

func icono_ropa(id: String, p: Vector2, lado: float) -> void:
	if not BolsaUI.ArteMorral.dibujar(self,id,p,lado):
		var tex := Objetos.icono(id,lado)
		if tex:
			draw_texture_rect(tex,Rect2(p-Vector2.ONE*lado/2,Vector2.ONE*lado),false)

func selector(puesto: String) -> void:
	var id := id_elegido()
	if id.is_empty():
		return
	if apertura > 0.0:
		for i in range(primera,mini(primera+MAX_FILAS,prendas.size())):
			var r := carta(i)
			var prenda: String = prendas[i]
			var activo := i == sel
			var fondo := Color("506454") if activo else Color("1b322e")
			BolsaUI._caja(fondo,ORO if activo else Color("587062"),2 if activo else 1,7).draw(get_canvas_item(),r)
			icono_ropa(prenda,r.get_center(),41)
			if not Atuendos.tiene(prenda):
				BolsaUI._caja(Color("14251e80"),Color.TRANSPARENT,0,6).draw(get_canvas_item(),r.grow(-2))
			if prenda == puesto:
				var p := r.end-Vector2(9,9)
				draw_circle(p,8,Color("263a30"),true,-1,true)
				draw_polyline(PackedVector2Array([p+Vector2(-4,0),p+Vector2(-1,3),p+Vector2(5,-4)]),LUZ,2,true)
	var ficha := ficha_rect()
	BolsaUI._caja(Color("203831"),Color("617666"),1,8).draw(get_canvas_item(),ficha)
	var y := ficha.position.y
	var tiene := Atuendos.tiene(id)
	var estado := "Equipado" if id == puesto else ("F · Equipar" if tiene else "Por conseguir")
	if apertura == 0.0:
		icono_ropa(id,Vector2(60,y+30),40)
	var x := 87 if apertura == 0.0 else 45
	linea(Objetos.nombre(id),Vector2(x,y+24),20,320-x,LUZ)
	linea(estado,Vector2(x,y+44),15,320-x,Color("e2c797"))
	draw_line(Vector2(45,y+55),Vector2(320,y+55),Color("657962"))
	var datos: Array = FICHAS.get(id,[])
	if datos.is_empty():
		linea(Objetos.descripcion(id),Vector2(45,y+84),16,275,LUZ)
		return
	for j in 2:
		linea(datos[j],Vector2(45,y+78+20*j),16,275,LUZ)

	if desplegado and id != puesto:
		linea("Vista previa",Vector2(45,y+149),18,260,ORO)
		linea("Compara las pasivas en la ficha.",Vector2(45,y+175),16,272,LUZ)
		return
	var pasiva: Dictionary = Atuendos.PASIVAS[id]
	var indice: int = pasiva.icono
	var origen := Vector2(indice%3,floori(indice/3.0))*512
	var activa := id == puesto
	var zona := Rect2(40,y+110,286,83)
	BolsaUI._caja(Color("324d41") if activa else Color("192f2c"),Color.TRANSPARENT,0,6).draw(get_canvas_item(),zona)
	draw_texture_rect_region(ICONOS_PASIVAS,Rect2(44,y+126,49,49),Rect2(origen,Vector2(512,512)))
	linea(pasiva.nombre,Vector2(99,y+133),18,216,Color("efd4a0"))
	var f := TemaInterfaz.fuente()
	draw_multiline_string(f,Vector2(99,y+156),Atuendos.beneficio(id),HORIZONTAL_ALIGNMENT_LEFT,219,15,2,LUZ)


func accesorio(i: int) -> Rect2:
	var y := 174.0 + alto_lista()
	var h := (578.0-y-8.0)*0.5
	return Rect2(31,y+i*(h+8),304,h)

func linea(s: String, p: Vector2, px: int, ancho: float, color: Color) -> void:
	var f := TemaInterfaz.fuente()
	while px > 12 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > ancho:
		px -= 1
	draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,ancho,px,color)

func vestuario() -> void:
	var puesto := Atuendos.puesto(Atuendos.pj_de(get_tree()))
	var h := CABECERA_ROPA
	BolsaUI._caja(Color("162e29"),Color("738475"),1,7).draw(get_canvas_item(),h)
	BolsaUI.ArteMorral.dibujar(self,"vestuario",Vector2(57,97),32)
	linea("Vestuario",Vector2(84,105),23,160,LUZ)
	linea("[V]",Vector2(259,104),17,35,ORO)
	var d := 5.0-10.0*smoothstep(0,1,apertura)
	draw_polyline(PackedVector2Array([Vector2(297,97-d/2),Vector2(305,97+d/2),Vector2(313,97-d/2)]),LUZ,2,true)
	selector(puesto)
	var titulo := accesorio(0).position.y - 14
	texto("Accesorios",183,titulo,21)
	for signo in [-1,1]:
		rama(Vector2(183+signo*65,titulo-7),Vector2(signo*40,-4))
	for i in 2:
		var r := accesorio(i)
		var y := r.get_center().y
		var compacto := smoothstep(0.0,1.0,apertura)
		var activo := not desplegado and resumen == (i==0)
		BolsaUI._caja(Color("405949") if activo else Color("1d332ed9"),ORO if activo else Color("607669"),1,8).draw(get_canvas_item(),r)
		var lado := minf(114,r.size.y*1.08)
		var tam := Vector2(lado,lado) if i==1 else Vector2(lado*0.76,lado*0.465)
		var x := lerpf(88.0,74.0,compacto)
		var tex: Texture2D = BR if i==1 else preload("res://art/ui/grimorio_verde.png")
		var destino := Rect2(Vector2(x,y)-tam/2,tam)
		if i==1:
			Joyas.dibujar_icono(self,tex,destino,elegida)
		else:
			draw_texture_rect(tex,destino,false)
		var inicio := lerpf(156.0,121.0,compacto)
		linea("Grimorio" if i==0 else "Brazal",Vector2(inicio,y-2),20,160,LUZ)
		linea("T · Abrir glifos" if i==0 else ("Z · Alejar" if detalle else "Z · Inspeccionar"),Vector2(inicio,y+19),15,166,Color("d4c3a6"))


func gema(i: int) -> Rect2:
	return Rect2(735+i*94,390,84,86)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and desplegado and Rect2(31,126,310,alto_lista()).has_point(ev.position):
		if ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			mover(1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			return
	if ev is InputEventMouseMotion and not solo_marco and not detalle and not desplegado:
		if accesorio(0).has_point(ev.position):
			_resumen(true)
		elif accesorio(1).has_point(ev.position):
			_resumen(false)
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT and ev.position.x >= 347:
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
		if CABECERA_ROPA.has_point(p) or (not desplegado and ficha_rect().has_point(p)):
			alternar_vestuario()
			return
		for i in range(primera,mini(primera+MAX_FILAS,prendas.size())):
			if desplegado and carta(i).end.y <= ficha_rect().position.y and carta(i).has_point(p):
				if sel == i:
					ponerse()
				else:
					mover(i-sel)
				return
		if desplegado and ficha_rect().has_point(p):
			ponerse()
			return
		for i in 4:
			if not desplegado and gema(i).has_point(p):
				mostrar(i)
				return
		if resumen and Rect2(706,82,410,486).has_point(p):
			menu.ir_a_glifos()
			return
		if accesorio(0).has_point(p):
			menu.ir_a_glifos()
		elif accesorio(1).has_point(p) or not desplegado and Rect2(700,90,436,264).has_point(p):
			enfocar(not detalle)
		elif Rect2(360,550,324,44).has_point(p):
			ponerse()

func texto(s: String, x: float,y: float, px: int,c := LUZ) -> void:
	var papel := x > 690 and y > 56 and y < 593
	if papel and not (y > 390 and y < 440):
		c = TINTA if c == LUZ else Color("745236")
		var ancho := 293 if y < 100 or y > 532 else 390
		while px > 11 and fuente.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > ancho:
			px -= 1
	var p := Vector2(x-fuente.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/2,y)
	if not papel and c != TINTA:
		draw_string(fuente,p+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color.BLACK)
	draw_string(fuente,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func brillo(r: Rect2,c: Color) -> void:
	draw_texture_rect(halo,r,false,c)

func rama(origen: Vector2, d: Vector2) -> void:
	var perpendicular := d.orthogonal()
	draw_line(origen,origen+d,ORO,1,true)
	for j in 5:
		var a := origen+d*(j*0.17)
		var lado := perpendicular*(1 if j%2==0 else -1)
		draw_colored_polygon(PackedVector2Array([a,a+d*0.10+lado*0.13,a+d*0.25+lado*0.16,a+d*0.15+lado*0.04]),ORO)

func _comparar() -> void:
	var actual := Atuendos.puesto(Atuendos.pj_de(get_tree()))
	var proximo := id_elegido()
	texto("Vestuario",916,127,28)
	for i in 2:
		var id := actual if i == 0 else proximo
		var y := 184 + 171*i
		texto("AHORA" if i == 0 else ("AL EQUIPAR" if actual!=proximo else "EQUIPADO"),916,y,15,ORO)
		if not Atuendos.PASIVAS.has(id):
			texto("Sin pasiva",916,y+48,22)
			continue
		var pasiva: Dictionary = Atuendos.PASIVAS[id]
		var indice: int = pasiva.icono
		var origen := Vector2(indice%3,floori(indice/3.0))*512
		draw_texture_rect_region(ICONOS_PASIVAS,Rect2(748,y+24,69,69),Rect2(origen,Vector2(512,512)))
		linea(pasiva.nombre,Vector2(827,y+44),22,253,TINTA)
		draw_multiline_string(TemaInterfaz.fuente(),Vector2(827,y+72),Atuendos.beneficio(id),0,241,17,3,TINTA)
	draw_line(Vector2(763,315),Vector2(1068,315),ORO)
	texto("Ya lo llevas puesto" if actual==proximo else ("Sustituirá a tu pasiva actual" if Atuendos.tiene(proximo) else "Aún no tienes este atuendo"),916,515,17,ORO)
	texto("← →   Elegir      A / D   Girar      "+("F   Equipar      " if actual!=proximo and Atuendos.tiene(proximo) else "")+"Esc   Plegar",576,620,17)


func _paginas() -> void:
	texto("Grimorio",916,120,28)
	draw_texture_rect(preload("res://art/ui/grimorio_verde.png"),Rect2(808,144,216,133),false)
	texto("Páginas preparadas",916,315,23)
	var lanz := get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	var total := Repertoire.pages_available(lanz.PAGES) if lanz != null else 0
	if total == 0:
		texto("Sin páginas preparadas",916,399,18)
	for i in total:
		var nombre := lanz.nombre_pagina(i)
		var y := 341 + (i+0.5)*155.0/total
		linea("%d     %s" % [i+1, nombre if nombre!="" else "Sin asignar"], Vector2(769,y),18,300,TINTA)
	texto("T   Abrir glifos",916,536,19,ORO)
	texto("T   Abrir glifos       G   Brazal       A / D   Girar       Esc   Volver",576,620,17)



func _draw() -> void:
	if brazal == null and not solo_marco:
		return
	draw_rect(Rect2(-3000,-3000,7200,7200),Color("0a130f"))
	cuero_exterior()
	cabecera()
	if solo_marco:
		var partes := String(menu.pista()).split("   ")
		var f := TemaInterfaz.fuente()
		var ancho := 0.0
		for parte in partes:
			ancho += f.get_string_size(parte.replace("[","").replace("]",""),0,-1,15).x+35
		var x := 576-ancho/2
		for parte in partes:
			var tecla := parte.get_slice("]",0).trim_prefix("[")
			var nombre := parte.get_slice("]",1)
			var w := f.get_string_size(tecla,0,-1,15).x+14
			BolsaUI._caja(Color("ead5ae"),ORO,1,5).draw(get_canvas_item(),Rect2(x,603,w,24))
			draw_string(f,Vector2(x,620),tecla,1,w,15,TINTA)
			draw_string(f,Vector2(x+w+3,620),nombre,0,-1,15,LUZ)
			x += w+21+f.get_string_size(nombre,0,-1,15).x
		return
	draw_texture_rect_region(ATLAS,Rect2(352,59,335,531),BOSQUE)
	draw_texture_rect_region(ATLAS,Rect2(690,58,443,534),FICHA)
	brillo(Rect2(372,500,310,64),Color("08080399"))
	draw_rect(Rect2(352,550,335,40),Color("091e16cf"))
	BolsaUI.ArteMorral.dibujar(self,"oro",Vector2(980,32),36)
	texto(str(Estado.i().oro),1023,41,22)
	vestuario()
	visor_brazal.visible = not desplegado and not resumen
	texto("A / D   ·   Girar" if not detalle else "A / D   ·   Inclinar",524,577,17)
	if desplegado:
		_comparar()
		return
	if resumen:
		_paginas()
		return
	texto("Brazal del Resguardo",916,94,24)
	var total_gemas := 0
	for i in 4:
		if Estado.i().engarzada(i):
			total_gemas += 1
	texto("Gemas   %d/4"%total_gemas,916,373,23)
	for d in [-1,1]:
		rama(Vector2(916+d*63,365),Vector2(d*54,-6))
	for i in 4:
		var r := gema(i)
		var p := r.get_center()-Vector2(0,16)
		var color: Color = Joyas.COLORES[i]
		if not Estado.i().engarzada(i):
			if consulta==i:
				BolsaUI._caja(Color("b3956740"),ORO,2,12).draw(get_canvas_item(),r)
			draw_circle(p,19,ORO.darkened(0.35),true,-1,true)
			draw_circle(p,16,Color("110e12"),true,-1,true)
			draw_arc(p,17,0.2,PI-0.2,32,ORO,2,true)
			texto(str(i+1),p.x,p.y+5,15,ORO)
			texto(NOMBRES[i],p.x,452,17,ORO)
			texto("Vacío",p.x,470,14,ORO)
			continue
		if elegida==i:
			BolsaUI._caja(Color("b3956740"),ORO,2,12).draw(get_canvas_item(),r)
			brillo(Rect2(p-Vector2(42,40),Vector2(84,80)),Color(color,0.55))
		draw_circle(p,19,ORO,true,-1,true)
		draw_circle(p,17,Color("3a2415"),true,-1,true)
		BolsaUI.ArteMorral.dibujar(self,Guardia.ESENCIAS[i],p,34)
		texto(NOMBRES[i],p.x,452,17)
		texto("× "+str(Estado.i().cuenta(Guardia.ESENCIAS[i])),p.x,470,14,ORO)
	draw_line(Vector2(722,489),Vector2(1110,489),ORO)
	if consulta>=0:
		texto("Engarce de "+NOMBRES[consulta].to_lower(),916,515,23,LUZ)
		texto("Recompensa legendaria",916,539,17,ORO)
	elif elegida>=0:
		texto("%s%s   ·   %s s" % [NOMBRES[elegida]," activa" if elegida==activa else " · Vista previa",Guardia.INFUSION_S],916,515,21,ORO)
		texto(EFECTOS[elegida],916,539,17)
	else:
		texto("Resguardo",916,515,23,LUZ)
		texto("Elige un hueco para ver dónde conseguir la gema." if total_gemas==0 else "Elige una esencia para ver su efecto.",916,539,17)
	texto(Estado.PISTAS_GEMAS[consulta] if consulta>=0 else ("Busca cofres legendarios" if total_gemas==0 else "Recarga por síntesis en la hoguera o con el alquimista"),916,562,15,ORO)
	texto("Z   Alejar       A / D   Inclinar       1–4   Esencias       R   Restablecer       Esc   Volver" if detalle else "V   Vestuario      G   Grimorio      Z   Brazal      A / D   Girar      1–4   Esencias      R   Restablecer      Esc   Volver",576,620,16)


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
			"atuendo_teja", "atuendo_lobo":
				brazo.x = 0.42
				antebrazo.y += 0.13
		# La manga corta debe verse de perfil al inspeccionar la muñeca.
		var corta := atuendo == "atuendo_aventurera"
		var destino := Vector3(0.13,-1.0,1.14) if corta else Vector3(0.38,-0.52,1.25)
		brazo = brazo.lerp(destino,detalle)
		antebrazo = antebrazo.lerp(Vector3(-0.88,-0.39,0.90) if corta else Vector3(-0.88,0.42,0.63),detalle)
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

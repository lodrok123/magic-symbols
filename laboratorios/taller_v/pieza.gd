extends Area3D
const Quemadura=preload("res://laboratorios/taller_v/quemadura.gd")
var fuego
var contacto:=Vector3.UP*.9
const Modelo=preload("res://laboratorios/taller_v/materia_i.gd")
const RECURSOS={"madera":"caja","madera húmeda":"caja","vegetal":"arbusto_bayas","tela":"estandarte_trisquel","piedra":"roca_est_1","metal":"brasero","cristal":"cristal_resonante","agua":"pila_ofrenda","hielo":"cubo_hielo","arena":"tinaja_barro","barro":"tinaja_barro","aceite":"brasero_cueva","gas":"brasero_cueva"}
const COLORES={"agua":"58c9ee","fuego":"ff962e","tierra":"c59865","viento":"b1efd8"}
var estado
var celda:Vector2i
var origen:Vector3
var dibujo:=Node3D.new()
var tapa:=StandardMaterial3D.new()
var texto:=Label3D.new()
var chorro:=CPUParticles3D.new()
var lamina:MeshInstance3D
var golpes:=0
var ultimo_ms:=-500
var enlace:=false
var nombre_local:=""
var info:=false
var vibracion:=0.0
var tiempo:=0.0
signal impacto(pieza,resultado,elemento)

func iniciar(tipo:String,c:Vector2i,movil:bool):
	estado=Modelo.new(tipo,movil)
	celda=c
	origen=Terreno3D.centro_de(c,Terreno3D.y_pies(c))
	position=origen
	name="Muestra_"+str(c.x)+"_"+str(c.y)

func bloque(padre:Node,p:Vector3,tam:Vector3,color:String)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	var b:=BoxMesh.new()
	b.size=tam
	n.mesh=b
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	n.material_override=mat
	n.position=p
	padre.add_child(n)
	return n

func _ready():
	add_to_group(Reactivo3D.GRUPO_REACTIVO)
	collision_layer=Lanzador3D.CAPA_REACTIVO
	collision_mask=0
	monitoring=false
	var forma:=CollisionShape3D.new()
	forma.shape=BoxShape3D.new()
	forma.shape.size=Vector3(1.46,2.1,1.46)
	forma.position.y=1.05
	add_child(forma)
	add_child(dibujo)
	tapa.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tapa.albedo_color=Color.TRANSPARENT
	if rol=="libro":
		bloque(dibujo,Vector3(0,.41,0),Vector3(1,.82,.8),"724429")
		bloque(dibujo,Vector3(0,.88,0),Vector3(1.49,.12,1.05),"883236")
		for lado in [-1,1]:bloque(dibujo,Vector3(lado*.34,1,0),Vector3(.65,.15,.93),"f5d298").rotation.z=lado*.14
	elif estado.tipo in ["cuerda","tela"]:
		Quemadura.tejer(self)
	else:
		var recurso:String=RECURSOS[estado.tipo]
		
		if rol in ["aceite","fuga","fuga2"]:recurso="barril"
		if rol=="jarra":recurso="jarron"
		if rol=="molde":recurso="cuenco_piedra"
		var obj=load("res://arte/piezas/"+recurso+".tscn").instantiate()
		dibujo.add_child(obj)
		var caja:=AABB()
		for n in obj.find_children("*","MeshInstance3D",true,false):
			var a:AABB=(dibujo.global_transform.affine_inverse()*n.global_transform)*n.get_aabb()
			caja=a if not caja.has_volume() else caja.merge(a)
		var escala:=minf(1.65/maxf(.1,caja.size.y),1.52/maxf(.1,maxf(caja.size.x,caja.size.z)))
		dibujo.scale=Vector3.ONE*escala
		obj.position-=Vector3(caja.get_center().x,caja.position.y,caja.get_center().z)
		for n in obj.find_children("*","CollisionObject3D",true,false):
			n.collision_layer=0
			n.collision_mask=0
	for n in dibujo.find_children("*","MeshInstance3D",true,false):n.material_overlay=tapa
	if estado.tipo in ["vegetal","tela","cuerda","madera","madera húmeda","aceite","gas"]:
		fuego=Quemadura.new()
		add_child(fuego)
		fuego.montar(self)
	if estado.tipo=="agua":
		lamina=bloque(self,Vector3(0,.52,0),Vector3(.88,.07,.88),"41bad7")
	add_child(texto)
	texto.position.y=2.06
	texto.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	texto.font_size=32
	texto.outline_size=9
	texto.pixel_size=.008
	texto.modulate=Color("fff1cb")
	texto.no_depth_test=true
	chorro.emitting=false
	chorro.amount=23
	chorro.lifetime=.74
	chorro.mesh=SphereMesh.new()
	chorro.mesh.radius=.09
	chorro.mesh.height=.24
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	chorro.mesh.material=mat
	chorro.direction=Vector3.UP
	chorro.spread=23
	chorro.gravity=Vector3.UP*.9
	chorro.initial_velocity_min=.6
	chorro.initial_velocity_max=1.8
	chorro.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	chorro.emission_sphere_radius=.34
	chorro.position.y=.94
	add_child(chorro)
	actualizar()

func nivel_altura()->int:return 1

func carried_element()->RuneData:return null
func spell_reacts(_r:RuneData,_d:=Vector3.ZERO,_h:Hechizo=null)->bool:return estado.integridad>0 or estado.movil

var rol:=""
var alzado:=false
var vapor_hasta:=0.
var ultimo_id:=-1
var siguiente:=0.
func on_spell_hit(r:RuneData,d:=Vector3.ZERO,h:Hechizo=null):
	if estado.integridad<=0:return
	var fuente=h if h!=null else r
	var m:=Materia.de(fuente)
	var el:="agua" if Materia.riega(m) else ("fuego" if Materia.calienta(m) else "")
	if h and h.elemento not in ["agua","fuego"]:el=""
	if h:
		if h.get_instance_id()==ultimo_id and siguiente>get_parent().tiempo:return
		ultimo_id=h.get_instance_id()
		siguiente=get_parent().tiempo+.85
	contacto=Vector3.UP*.94-d.normalized()*.58
	get_parent().recibir(self,el,h)

func material(fuente,el:String):
	var resultado=estado.golpe(fuente)
	if fuego:fuego.reaccion(resultado,to_global(contacto))
	responder(resultado,el)
	return resultado

func responder(r:String,el:String):
	vibracion=.21
	if Time.get_ticks_msec()-ultimo_ms>95 or estado.integridad<=0:
		ultimo_ms=Time.get_ticks_msec()
		var s:String={"metal":"escudo_golpe","cristal":"hielo_rompe","piedra":"golpe_piedra","madera":"escudo_madera_golpe_0"}.get(estado.tipo,"golpe_sordo")
		if el in ["agua","viento","fuego"]:s=el+"_fin"
		if r in ["rotura","funde"]:s={"cuerda":"rev_cuerda_rompe","cristal":"hielo_rompe","hielo":"hielo_rompe","piedra":"derrumbe_piedra_muerte"}.get(estado.tipo,"madera_rotura")
		var audio:=AudioStreamPlayer3D.new()
		audio.stream=load("res://audio/"+s+".wav")
		audio.volume_db=-8
		audio.unit_size=14
		add_child(audio)
		audio.finished.connect(audio.queue_free)
		audio.play()
		var color:=Color(COLORES.get(el,"d3bf99"))
		if r=="vapor":color=Color("d4f7ff")
		for i in range(12 if estado.integridad<=0 else 6):
			var b:=bloque(self,contacto,Vector3.ONE*(.16 if estado.integridad<=0 else .085),color.to_html())
			var v:=Vector3(cos(i*2.4),0,sin(i*2.4))
			var tw:=b.create_tween()
			tw.tween_property(b,"position",contacto+v*.45+Vector3.UP*(.33+.13*(i%3)),.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(b,"position",Vector3(contacto.x,0,contacto.z)+v*.69+Vector3.UP*(2.15 if r=="vapor" else .11),.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(b,"scale",Vector3.ZERO,.21)
			tw.tween_callback(b.queue_free)
	actualizar()
	impacto.emit(self,r,el)

func actualizar():
	var e=estado
	var base=e.base
	if not fuego:dibujo.visible=e.integridad>0
	if e.integridad<=0:
		if not e.movil:set_deferred("collision_layer",0)
		if lamina:lamina.hide()
	var tono:=Color.TRANSPARENT
	if base.humedad>0:tono=Color(.08,.33,.51,.47*base.humedad)
	if e.hollin:tono=Color(.12,.07,.04,.48)
	if e.tipo=="barro":tono=Color(.32,.15,.06,.7)
	if base.helado:tono=Color(.56,.91,1,.6)
	if (base.ardiendo and not fuego) or (base.temperatura>=90 and e.tipo=="metal"):tono=Color(1,.27,.03,.62)
	if e.integridad<75:tono=tono.blend(Color(.1,.05,.035,.16*floor((100-e.integridad)/25)))
	tapa.albedo_color=Color.TRANSPARENT if fuego and (base.ardiendo or e.integridad<=0) else tono
	chorro.emitting=e.integridad>0 and (e.fluido.vapor>0 or (e.tipo=="gas" and not base.ardiendo))
	chorro.color=Color("ff7820") if base.ardiendo else Color("bce0e7" if e.tipo!="gas" else "aac37a")
	if lamina:
		lamina.visible=e.fluido.agua>0
		lamina.position.y=.47+.047*e.fluido.agua
	texto.text={"tela":"Tejido","cuerda":"Soga","vegetal":"Arbusto","madera húmeda":"Madera"}.get(e.tipo,e.tipo.capitalize())
	if nombre_local!="":texto.text=nombre_local
	if e.firme:texto.text="Presa firme"
	if e.integridad<=0:texto.text="Rescoldos" if fuego and fuego.fogon else e.ultimo.capitalize()
	elif base.ardiendo:texto.text+=" · arde"
	elif base.humedad>0:texto.text+=" · "+("empapado" if base.humedad>=1 else "húmedo")
	elif e.ultimo=="seca":texto.text+=" · seco"
	if e.tipo=="hielo" and e.integridad>0:texto.text=nombre_local+(" · mojado" if base.humedad>0 else " · %d %%"%e.integridad)
	if e.movil and e.integridad<=0:texto.text="Carro · piedra" if has_node("Lastre") else "Carro · Tierra o Viento"
	
	
	if info:texto.text+="\n%d kg   %d °   %d %%\nH %d   P %d   I %d"%[e.masa(),base.temperatura,ceil(e.integridad),base.humedad*100,e.presion*100,golpes]

func _physics_process(dt):
	if estado.activa:
		var r=estado.avanzar(dt)
		
		if fuego:fuego.avanzar()
		if r!="":responder(r,"combustión")
		tiempo+=dt
		if tiempo>.12 or not estado.activa:
			actualizar()
			tiempo=0
	if estado.tipo=="metal" and estado.integridad>0:
		var ratio:=clampf((float(estado.base.temperatura)-40.)/100.,0.,1.)
		tapa.albedo_color=Color(1.,.21,.025,ratio*.82)
		chorro.emitting=get_parent().tiempo<vapor_hasta
	if vibracion>0:
		vibracion=maxf(0,vibracion-dt)
		dibujo.rotation.z=sin(vibracion*41)*vibracion*.52


extends Node3D
const Roble:=preload("res://escenas/roble_sumicio.gd")
## Arte exclusivo del exterior de Monte Sumicio. Las colisiones siguen siendo las del nivel.
const KIT := preload("res://arte/cumbre_sumicio/oficios.glb")
const PALLOZAS := preload("res://arte/cumbre_sumicio/pallozas_roble.glb")
const BASE := "res://arte/meshy/piezas/"
var piezas := {}
var lotes := {}
var biblioteca := {}
var rng := RandomNumberGenerator.new()
var mundo:Node3D
var maq:Node3D
var esfera:MeshInstance3D
var nucleo:MeshInstance3D
var reloj := 0.0
var focos:Array[OmniLight3D] = []
var pendones:Array[MeshInstance3D] = []
var sombra:ShaderMaterial
var piedra:StandardMaterial3D
var origen_torre:Vector3
var sellos:Array[MeshInstance3D] = []

func montar(escena:Node3D) -> void:
	mundo=escena
	maq=mundo.get_node("Maqueta")
	origen_torre=maq.torre.global_position
	rng.seed=1772
	var kit:Node=KIT.instantiate()
	for m:MeshInstance3D in kit.find_children("*","MeshInstance3D",true,false):
		piezas[String(m.name)]=m.mesh
		for si in m.mesh.get_surface_count():
			var pigmento:=m.mesh.surface_get_material(si) as StandardMaterial3D
			if pigmento!=null:
				pigmento.vertex_color_use_as_albedo=true
				pigmento.vertex_color_is_srgb=false
		if m.name in ["Caixon","Froita","Cuba","Varal"]:
			var forma:=m.mesh.duplicate() as ArrayMesh
			var acabado:=forma.surface_get_material(0).duplicate() as StandardMaterial3D
			Roble.pulir(acabado)
			forma.surface_set_material(0,acabado)
			piezas[String(m.name)]=forma
	kit.free()
	print("Cumbre piezas ",piezas.keys())
	piedra=StandardMaterial3D.new()
	piedra.vertex_color_use_as_albedo=true
	piedra.albedo_texture=load("res://arte/suelo_meshy/empedrado_sumicio_granito.png")
	piedra.uv1_triplanar=true
	piedra.uv1_world_triplanar=true
	piedra.uv1_scale=Vector3.ONE*.26
	piedra.roughness=.96
	piedra.albedo_color=Color(1.31,1.32,1.34)
	_cielo()
	_bosque()
	_escalera()
	_colegio()
	_cargar_pallozas()
	_mercado()
	_henares()
	_sendero()
	_terminar_lotes()
	print("Cumbre completa ",get_child_count()," nodos, ",lotes.size()," grupos")

func _suelo(x:float,z:float) -> Vector3:
	var p:=Vector3(x,0,z)
	p.y=Terreno3D.y_superficie(p)
	return p

func _pieza(id:String,pos:Vector3,k:=1.,giro:=0.,padre:Node3D=null) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=piezas[id]
	m.name=id
	if padre==null:padre=self
	padre.add_child(m)
	m.position=pos
	m.rotation.y=giro
	m.scale=Vector3.ONE*k
	if id in ["Flamula","Granza","Centeno"]:
		pendones.append(m)
	return m

func _lote(id:String,pos:Vector3,k:Vector3,giro:float) -> void:
	if not lotes.has(id):lotes[id]=[]
	lotes[id].append(Transform3D(Basis(Vector3.UP,giro).scaled_local(k),pos))

func _terminar_lotes() -> void:
	for id:String in lotes:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=piezas[id]
		mm.instance_count=lotes[id].size()
		for i in mm.instance_count:mm.set_instance_transform(i,lotes[id][i])
		var mi:=MultiMeshInstance3D.new()
		mi.name=id
		mi.multimesh=mm
		add_child(mi)
		if id.begins_with("Lousa"):mi.material_override=piedra
		if id in ["Queiroga","Hedra"]:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _brezo(p:Vector3,tam:float) -> void:
	_lote("Queiroga",p-Vector3.UP*.042,Vector3.ONE*tam,rng.randf()*TAU)

func _losa(p:Vector3,ancho:float,largo:float,alto:float,giro:=0.) -> void:
	_lote("Lousa"+str(rng.randi_range(0,2)),p,Vector3(ancho,alto,largo),giro)

func _luz(p:Vector3,c:Color,radio:float,intensidad:float) -> void:
	var l:=OmniLight3D.new()
	add_child(l)
	l.position=p;l.light_color=c;l.omni_range=radio;l.light_energy=intensidad
	l.light_bake_mode=Light3D.BAKE_DISABLED
	l.set_meta("potencia",intensidad)
	focos.append(l)

func _brillo(p:Vector3,tam:float,c:Color) -> void:
	var m:=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=Vector2.ONE*tam
	if sombra==null:
		sombra=ShaderMaterial.new()
		sombra.shader=Shader.new()
		sombra.shader.code="""
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tono : source_color;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float r=length(UV-.5)*2.;
	ALBEDO=tono;
	ALPHA=.38*pow(max(1.-r,0.),2.7)*(.92+.08*sin(TIME*3.+NODE_POSITION_WORLD.x));
}
"""
	var mat:=sombra.duplicate() as ShaderMaterial
	mat.set_shader_parameter("tono",c)
	m.material_override=mat
	m.mesh=q;m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m);m.position=p

func _cielo() -> void:
	var ambiente:Environment=mundo.get("_env")
	if ambiente==null:return
	for id in ["Ambiente1","Ambiente2"]:
		var motas:=mundo.find_child(id,true,false) as GPUParticles3D
		if motas and motas.process_material is ParticleProcessMaterial:
			var aire:=motas.process_material.duplicate() as ParticleProcessMaterial
			aire.emission_box_extents=Vector3(7.,.42,3.2)
			aire.scale_min*=.38
			if motas.draw_pass_1 is QuadMesh:
				var hoja:=motas.draw_pass_1.duplicate() as QuadMesh
				hoja.size*=.54
				motas.draw_pass_1=hoja
			aire.scale_max*=.49
			motas.process_material=aire
	var cielo:=Sky.new()
	var fondo:=ProceduralSkyMaterial.new()
	fondo.sky_top_color=Color("508ac3")
	fondo.sky_horizon_color=Color("deeff9")
	fondo.sky_curve=.16
	fondo.ground_horizon_color=Color("d9e3ed")
	fondo.ground_bottom_color=Color("879593")
	cielo.sky_material=fondo
	ambiente.background_mode=Environment.BG_SKY
	ambiente.sky=cielo
	ambiente.fog_enabled=true
	ambiente.fog_mode=Environment.FOG_MODE_DEPTH
	ambiente.fog_light_color=Color("bed6d8")
	ambiente.fog_density=.56
	ambiente.fog_depth_begin=39.
	ambiente.fog_depth_end=142.
	ambiente.fog_depth_curve=1.48
	ambiente.fog_sky_affect=.08

func _vegetal(id:String,p:Vector3,alto:float,ancho:=0.,individual:=false) -> void:
	if not biblioteca.has(id):
		var esc:PackedScene=load(BASE+id+".glb")
		var raiz:Node3D=esc.instantiate()
		var datos:=[]
		var bb:=AABB()
		for m:MeshInstance3D in raiz.find_children("*","MeshInstance3D",true,false):
			var t:=m.transform
			var nodo:=m.get_parent()
			while nodo!=raiz:
				t=nodo.transform*t
				nodo=nodo.get_parent()
			var n:=id+str(datos.size())
			piezas[n]=m.mesh
			bb=bb.merge(t*m.get_aabb()) if not datos.is_empty() else t*m.get_aabb()
			datos.append([n,t])
		biblioteca[id]=[bb,datos]
		raiz.free()
	var caja:AABB=biblioteca[id][0]
	var y:=alto/maxf(.001,caja.size.y)
	var x:=ancho/maxf(.001,maxf(caja.size.x,caja.size.z)) if ancho>0 else y
	var base:=caja.get_center()
	base.y=caja.position.y
	var rot:=Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(x,y,x))
	for parte in biblioteca[id][1]:
		var clave:String=parte[0]
		# Las peñas con choque se inspeccionan como mallas individuales, igual que
		# los demás sólidos. Reservar MultiMesh para la decoración sin colisión.
		if individual:
			var roca:=MeshInstance3D.new()
			roca.name="GranitoMusgoso"
			roca.mesh=piezas[clave]
			add_child(roca)
			roca.transform=Transform3D(rot,p-rot*base)*parte[1]
			continue
		if not lotes.has(clave):lotes[clave]=[]
		lotes[clave].append(Transform3D(rot,p-rot*base)*parte[1])

func _bosque() -> void:
	# La línea de árboles queda fuera de la empalizada y oculta el corte del terreno.
	for i in 88:
		var a:float=TAU*(float(i)+rng.randf_range(-.4,.4))/88.
		if cos(a)>.69:continue
		var r:=rng.randf_range(26.4,30.5)
		var p:=Vector3(26.45+r*sin(a),-.8,26.45+r*cos(a))
		var alto:=rng.randf_range(6.,12.)+3.*sin(a*6.)
		_vegetal("pino" if i%4!=0 else "arbol_redondo",p,alto)
		if i%2==0:_vegetal("roca_est_musgo_0",p-Vector3.UP*2.,rng.randf_range(4.5,7.8),8.)
	for i in 37:
		var p:=Vector3(rng.randf_range(-35.,81.),-4.,rng.randf_range(-25.,-8.))
		_vegetal("pino",p,rng.randf_range(9.,19.))
	# Copas y arbustos junto a caminos. En el pueblo se apoyan en macizos ya bloqueados.
	for a in [[16.1,14.4,6.6],[30.4,13.4,7.3],[13.2,21.5,4.7],[33.5,28.8,5.6],[19.9,19.65,4.55],[27.87,19.28,4.8],[36.3,15.2,5.2]]:
		var p:=_suelo(a[0],a[1])
		if Terreno3D.bloqueada(Terreno3D.celda_de(p)):
			_vegetal("arbol_redondo" if a[0]<30 else "abedul_amarillo",p-Vector3.UP*.45,a[2])
	for i in 17:
		for d in [-1,1]:
			var z:=51.8+float(i)*1.31
			var x:float=lerpf(26.45,21.85,smoothstep(52.,67.,z))+d*rng.randf_range(3.9,5.25)
			var p:=_suelo(x,z)
			_vegetal("arbusto_flores" if i%5==1 else "roca_est_musgo_"+str(i%5),p-Vector3.UP*.13,rng.randf_range(.43,.88),rng.randf_range(.9,1.55))
			if i%2==0:_brezo(p+Vector3(-d*.52,.015,.1),rng.randf_range(.62,1.12))

func _escalera() -> void:
	var esc:=mundo.get_node("Escalinata")
	# Cuatro tramos de media planta. La rampa anterior también recibía las cuñas
	# de las laderas laterales. El ancho se limita a la huella de la escalera.
	for fila in range(8,12):
		var sur:=fila*2.3
		var h:=Terreno3D.y_pies(Vector2i(10,fila-1))-Terreno3D.y_pies(Vector2i(10,fila))
		# Asociar cada plano a la propia celda, también en la junta exacta de dos filas.
		Terreno3D.rampas[Vector2i(10,fila)]=[[Vector2.DOWN,sur-.0005,2.301,h]]
	var i:=0
	# El guardia recorre el mismo plano que Mid y se aparta en el rellano.
	var ruta:Node3D=maq.escolta
	ruta.get_node("Paso4").global_position=_suelo(24.15,27.6)
	var borde:=Marker3D.new()
	borde.name="Cima"
	ruta.add_child(borde)
	borde.global_position=Vector3(24.15,origen_torre.y,18.4)
	ruta.move_child(borde,ruta.get_node("Paso5").get_index())
	ruta.get_node("Paso5").global_position=Vector3(25.15,origen_torre.y,17.22)
	var ultima:=3.10
	var paso:=9.2/13.
	# Conservar el contorno físico de las peñas y darles variedad de granito y musgo.
	for h in esc.get_children():
		if not h is Node3D or h is StaticBody3D or h is MeshInstance3D:continue
		var v:Vector3=h.global_position
		if v.z<14. or v.z>26. or absf(v.x-24.15)>6.1:continue
		var meshes:=h.find_children("*","MeshInstance3D",true,false)
		if meshes.is_empty():continue
		var bb:AABB=meshes[0].global_transform*meshes[0].get_aabb()
		var base:=bb.get_center()
		base.y=bb.position.y
		var tam:=maxf(bb.size.x,bb.size.z)
		h.hide()
		_vegetal("roca_est_musgo_"+str([0,3,0][rng.randi_range(0,2)]),base,bb.size.y*rng.randf_range(.77,.96),tam*1.1,true)
		_brezo(base+Vector3(.1,.48,tam*.4),1.02)
	for m in esc.get_children():
		if not (m is MeshInstance3D and m.mesh is BoxMesh):continue
		var z:=27.6-(i+.5)*paso
		var p:=_suelo(24.15,z)
		var y:=p.y+.071
		if y<=ultima:push_warning("Revisar el escalón %d" % i)
		ultima=y
		# Alma de piedra y capa de sillares casados sobre la rampa.
		m.mesh.size=Vector3(2.19,y-2.49-.076,paso+.024)
		m.rotation.y=0.
		m.global_position=Vector3(24.15,2.49+m.mesh.size.y*.5,z)
		var corte:=rng.randf_range(.59,.96) if i%2==0 else rng.randf_range(1.25,1.7)
		_losa(Vector3(23.01+corte*.5,y,z),corte,paso+.046,.32)
		_losa(Vector3(24.15+corte*.5,y,z),2.28-corte,paso+.046,.32)
		for d in [-1,1]:
			_losa(Vector3(24.15+d*1.214,y+.15,z),.265,paso+.038,.63)
			if i%3==0:
				_brezo(Vector3(24.15+d*1.51,y-.135,z),rng.randf_range(.7,1.1))
		i+=1
	for d in [-1,1]:
		for i3 in 8:
			var p:=_suelo(24.15+d*(2.08+rng.randf_range(.0,.54)),17.5+i3*1.02)
			_vegetal("arbusto" if i3%3 else "arbusto_flores",p-Vector3.UP*.11,rng.randf_range(.69,1.25),1.63)
			_brezo(p+Vector3(-.32*d,.04,.48),1.05)
	for j in 6:
		for d in [-1,1]:
			var x:float=24.15+d*rng.randf_range(1.59,2.14)
			var z:=18.38+j*1.32
			var p:=_suelo(x,z)
			_vegetal("roca_est_musgo_"+str((j+2)%5),p-Vector3.UP*.25,.67,1.45)
			_vegetal("helecho_ancho",p+Vector3(-d*.15,0,.2),.48,.87)
	for j in 6:
		for i2 in 3:
			var p:=_suelo(23.32+.83*i2,14.53+.647*j)
			_losa(p+Vector3.UP*.041,.84,.667,.215,rng.randf_range(-.016,.016))
	for d in [-1,1]:
		for z in [27.18,18.75]:
			var p:=_suelo(24.15,z)
			p.x+=d*1.29
			_losa(p+Vector3.UP*.54,.47,.51,.85)
			_losa(p+Vector3.UP*.665,.55,.57,.17)
			_pieza("Farol",p+Vector3.UP*1.,1.21)
			_luz(p+Vector3.UP*1.07,Color("ffad47"),2.3,1.12)
			_brillo(p+Vector3.UP*1.03,1.44,Color("ffb849"))


func _colegio() -> void:
	var t:=origen_torre
	esfera=_pieza("Armilar",t+Vector3.UP*11.47,1.08)
	nucleo=_pieza("Lume",esfera.position,1.12)
	_brillo(nucleo.position,4.8,Color("3ddacf"))
	_luz(nucleo.position,Color("61e6d9"),4.8,2.7)
	for d in [-1,1]:
		_pieza("Flamula",t+Vector3(d*1.52,3.54,3.90),1.14,.36*d)
		var luz:=t+Vector3(d*.97,1.96,3.63)
		_pieza("Farol",luz,1.05)
		_luz(luz+Vector3(0,0,.24),Color("ffb55a"),2.45,1.65)
		_brillo(luz,1.64,Color("fcb748"))
	for a in [[3.31,4.05,19],[5.9,3.46,15],[8.29,2.40,13]]:
		for i in int(a[2]):
			var ang:float=TAU*(i+.48)/a[2]
			var p:=t+Vector3(sin(ang)*a[1],a[0],cos(ang)*a[1])
			if a[0]<4 and absf(p.x-24.15)<2. and p.z>10.:continue
			if i%4==0 or i%5==1:
				_lote("Hedra",p,Vector3.ONE*rng.randf_range(.73,1.28),ang)
			elif i%3==0:
				_pieza("Farol",p+Vector3(0,.35,0),.81)
				_brillo(p+Vector3(0,.37,0),1.7,Color("ffcd76"))
	_pieza("Armilar",t+Vector3(0,2.85,3.96),.285)
	_pieza("Lume",t+Vector3(0,2.85,3.97),.33)
	_brillo(t+Vector3(0,2.85,3.98),1.49,Color("5ce3d6"))
	for d in [-1,1]:
		for i in 6:
			var p:=_suelo(24.15+d*(1.56+i*.58),15.3+.44*sin(1.7*i+d))
			_brezo(p,rng.randf_range(.66,1.13))
			if i%2==1:_vegetal("arbusto",p-Vector3.UP*.13,.65,1.14)

func _mercado() -> void:
	var oficios:=mundo.get_node("Oficios")
	var i:=0
	for n in oficios.get_children():
		if n.name.begins_with("Lumbre"):
			for m in n.get_children():
				if m is MeshInstance3D and not m.mesh is PlaneMesh:m.hide()
			_pieza("Varal",Vector3.ZERO,1.,0.,n)
			_pieza("Farol",Vector3(0,1.36,.51),1.,0.,n)
			_brillo(n.to_global(Vector3(0,1.36,.51)),1.68,Color("ffbc50"))
		elif n.name.begins_with("Puesto"):
			_pieza(["Granza","Flamula","Centeno"][i%3],Vector3(.84,1.48,.9),.43,0.,n)
			for m in n.get_children():
				if m is MeshInstance3D and m.mesh is BoxMesh and m.position.x<-.8 and m.position.z>.33 and m.position.y>1. and m.position.y<1.46:m.hide()
			_pieza("Farol",Vector3(-1.,1.24,.57),.88,0.,n)
			i+=1
	var modelos:={"barril":"Cuba","barril_bajo":"Cuba","caja_cerrada":"Caixon","caja_abierta":"Froita","cajon_abierto":"Froita"}
	for cont in [oficios,maq.find_child("AtrezoSH",true,false)]:
		if cont==null:continue
		for n in cont.find_children("*","Node3D",true,false):
			if n.scene_file_path.is_empty():continue
			var id:String=n.scene_file_path.get_file().get_basename().trim_prefix("sh_")
			if not modelos.has(id):continue
			var bb:AABB=preload("res://escenas/monte_sumicio_corrales.gd")._caja(n)
			if bb.size.y<.001:continue
			for mm in n.find_children("*","MeshInstance3D",true,false):mm.hide()
			var nuevo:=_pieza(modelos[id],Vector3.ZERO,1.,0.,n)
			var b:=nuevo.get_aabb()
			nuevo.scale=bb.size/b.size
			nuevo.position=bb.get_center()-nuevo.scale*b.get_center()
	for casa:Node3D in maq.casas():
		var p:=casa.global_position
		var granza:=String(casa.name) in ["Gremio","Sabela"]
		var flor:="FloresCarmesi" if granza else ("FloresOro" if casa.name=="TiendaEste" else "FloresCrema")
		_vestir_palloza(casa,casa.get_node("Modelo"),maq.bisagra(casa),granza,flor)
		# La luz sale de las dos ventanas. El alero deja libre la hoja al girar.
		_luz(p+Vector3(.04,1.08,1.97),Color("ffc073"),2.02,.58)
		for j in 9:
			var ang:float=.62+j*.61
			_brezo(p+Vector3(2.*sin(ang),0,2.*cos(ang)),rng.randf_range(.49,.85))
	for d in [-1,1]:
		for z in [51.23,43.9,26.5]:
			var p:=_suelo((26.45 if z>35 else 24.15)+d*(1.74 if z>50 else (3.68 if z>36 else 2.92)),z)
			_pieza("Varal",p,1.36,-d*.47)
			_pieza("Flamula",p+Vector3(-d*.36,2.27,.72),.94,-d*.47)

func _sendero() -> void:
	# Losas enrasadas que pasan del barro a la plaza. No crean colisiones.
	for i in 39:
		var z:=68.7-i*.46
		var x:=lerpf(26.45,21.85,smoothstep(52.,67.,z))+.32*sin(z*.56)
		for d in range(-2,3):
			if rng.randf()<.48+abs(d)*.15:continue
			var p:=_suelo(x+d*.57+rng.randf_range(-.075,.075),z+rng.randf_range(-.1,.1))
			_losa(p+Vector3.UP*.049,rng.randf_range(.4,.61),rng.randf_range(.31,.52),.19,rng.randf_range(-.39,.39))
	# Cruz de los cuatro vientos incrustada en la rueda de la plaza.
	var centro:=_suelo(24.4,29.1)
	for i in 32:
		var a:=i*TAU/32.
		var v:=Vector3(sin(a),0,cos(a))
		var p:=_suelo(centro.x+v.x*1.88,centro.z+v.z*1.88)
		_losa(p+Vector3.UP*.059,.355,.235,.118,a)
	for i in 8:
		var a:=i*TAU/8.
		var p:=_suelo(centro.x+.85*sin(a),centro.z+.85*cos(a))
		var losa:=_pieza("Lousa1",p+Vector3.UP*.072)
		losa.scale=Vector3(.27,.12,1.13 if i%2==0 else .66)
		losa.rotation.y=a
		losa.material_override=piedra
	for i in range(11):
		var z:=26.53-i*.7077
		for d in [-1,1]:
			var p:=_suelo(24.15,z)
			p.x+=d*1.195
			var gema:=_pieza("Lume",p+Vector3.UP*.245,.128)
			gema.rotation.z=PI*.5
			sellos.append(gema)
	for d in [-1,1]:
		for i in range(25):
			var z:=31.9+i*.72
			var x:float=lerpf(24.54,26.45,smoothstep(31.,40.,z))+d*(2.94+.28*sin(z*1.42))
			if rng.randf()>.4:_brezo(_suelo(x,z),rng.randf_range(.36,.77))

func _process(dt:float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(esfera):return
	reloj+=dt
	esfera.rotation.y=.48*sin(.59*reloj)
	esfera.rotation.z=.115*reloj
	nucleo.rotation.y=reloj*.72
	nucleo.position.y=esfera.position.y+.09*sin(reloj*1.28)
	for i in pendones.size():pendones[i].rotation.x=.057+.045*sin(reloj*1.53+i*1.86)
	for i in focos.size():focos[i].light_energy=float(focos[i].get_meta("potencia"))*(1.+.054*sin(4.1*reloj+i)+.022*cos(7.7*reloj))
	for i in sellos.size():sellos[i].scale=Vector3.ONE*(.105+.065*pow(maxf(0.,cos(reloj*2.35-floori(i*.5)*.59)),3.))


# Pallozas de almacenamiento en los claros laterales, con el grano y los fardos
# bajo el alero. No se incluyen entre las cinco casas con interior jugable.
func _henares() -> void:
	for punto in [[16.9,38.65,1.18,.85],[34.6,41.28,.97,-1.23],[14.4,34.4,.84,.68]]:
		var base:=_suelo(punto[0],punto[1])
		var cobertizo:=Node3D.new()
		add_child(cobertizo)
		cobertizo.name="Henar"
		cobertizo.position=base-Vector3.UP*.09
		cobertizo.rotation.y=punto[3]
		var modelo:Node3D=preload("res://arte/meshy/piezas/palloza_brais_meshy.glb").instantiate()
		cobertizo.add_child(modelo)
		modelo.scale=Vector3.ONE*punto[2]
		maq._cuerpo_de_modelo(cobertizo,modelo,"contorno",1.)
		_vestir_palloza(cobertizo,modelo,null,false,"FloresCrema",punto[2])
		for j in 12:
			var a:=.66+.44*j
			var p:=cobertizo.to_global(Vector3(2.*sin(a),.04,2.*cos(a))*punto[2])
			_brezo(p,rng.randf_range(.54,.91))
			if j%3==0:_vegetal("arbusto",p-Vector3.UP*.12,.72,1.21)


# La geometría original ya ha servido para medir los sólidos, el humo y las bisagras.
# Se comparte cada malla con sus materiales y sus niveles de detalle entre las ocho cubiertas.
func _cargar_pallozas() -> void:
	var kit:=PALLOZAS.instantiate()
	var tintes:={}
	for m:MeshInstance3D in kit.find_children("*","MeshInstance3D",true,false):
		var forma:=m.mesh.duplicate() as ArrayMesh
		for i in forma.get_surface_count():
			var base:=forma.surface_get_material(i) as StandardMaterial3D
			if base==null:continue
			var labrado:=m.name in ["Casa","PuertaMiel","PuertaGranza"]
			var clave:=[base,labrado]
			if not tintes.has(clave):
				var tinta:=base.duplicate() as StandardMaterial3D
				tinta.vertex_color_use_as_albedo=true
				tinta.vertex_color_is_srgb=false
				if labrado:Roble.pulir(tinta)
				tintes[clave]=Ocluso3D.convertir(tinta)
			forma.surface_set_material(i,tintes[clave])
		piezas[String(m.name)]=forma
	kit.free()

func _vestir_palloza(casa:Node3D,modelo:Node3D,bisagra:Node3D,granza:bool,flor:String,k:=1.) -> void:
	for m:MeshInstance3D in modelo.find_children("*","MeshInstance3D",true,false):
		m.hide()
	var raiz:=Node3D.new()
	raiz.name="PallozaRoble"
	casa.add_child(raiz)
	raiz.scale=Vector3.ONE*k
	for id:String in ["Casa","CentenoCurvo",flor]:
		_pieza(id,Vector3.ZERO,1.,0.,raiz)
	if bisagra!=null:
		_pieza("PuertaGranza" if granza else "PuertaMiel",Vector3.ZERO,1.,0.,bisagra)
	else:
		_pieza("PuertaMiel",Vector3(-.366,.005,1.55),1.,0.,raiz)
	var angulo:=-1.159 if granza else 1.167
	var asta:=Vector3(1.73*sin(angulo),1.182,1.73*cos(angulo))
	pendones.append(_pieza("BordonVino" if granza else "BordonMar",asta,1.,angulo,raiz))

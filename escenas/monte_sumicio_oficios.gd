extends Node3D
const Roble:=preload("res://escenas/roble_sumicio.gd")
## Oficios de la aldea. Los actores de misión siguen bajo el control de Visita.
const Persona = preload("res://arte/piezas/sumicio/sumiciu.tscn")
const Corrales = preload("res://escenas/monte_sumicio_corrales.gd")
const Atrezo = preload("res://escenas/monte_sumicio_atrezo.gd")
## El mismo interruptor que los oficios de interior.
var bucles: bool = preload("res://escenas/rutinas_pallozas.gd").BUCLES
var turnos: Array[Dictionary] = []
var mid: Node3D
var materiales := {}
var madera := Color("ad6636")
var ceras:Dictionary={}
var hierro := Color("3b3330")
var rng := RandomNumberGenerator.new()
var atrezo = Atrezo.new()
var piezas := 0
var entregas := 0
var encuentro := 0.0
var aprendices: Array[Dictionary] = []

# Ventana de espera limitada. Si Mid detiene a uno, el otro sigue con su ronda.
func _relevo(dt:float) -> void:
	if aprendices.size()!=2:
		return
	for t in aprendices:
		if not t.get("en_plaza",false) or t.espera<=0:
			encuentro=0.
			return
	if encuentro==0.:
		for t in aprendices:
			_gesto(t.actor,"hablar")
			t.espera=2.6
	var antes:=encuentro
	encuentro+=dt
	if antes<1.15 and encuentro>=1.15:
		for t in aprendices:
			if is_instance_valid(t.fardo):
				t.fardo.visible=t.actor.name=="MozoDelGremio"
		entregas+=1

func sitio(x:float,z:float) -> Vector3:
	var p := Vector3(x,0,z)
	p.y = Corrales.suelo(p)
	return p

func _ronda(id:String, oficio:int, alto:float, rapidez:float, puntos:Array, tinte:=Color.WHITE) -> void:
	var actor = Persona.instantiate()
	actor.name = id
	actor.oficio = oficio
	actor.estatura = alto
	actor.ropa = tinte
	add_child(actor)
	_apoyo(actor,0,0,.92,.72)
	actor.position = sitio(puntos[0][0],puntos[0][1])
	# Cada parada fija duración, orientación y gesto. Los puntos sin pausa doblan esquinas.
	var turno := {"actor":actor,"puntos":puntos,"indice":0,"vel":rapidez,"ciclos":0,"espera":0.0,"mirada":false}
	if oficio==9:
		turno["fardo"]=_fardo(actor)
		aprendices.append(turno)
		if is_instance_valid(turno.fardo):
			turno.fardo.visible=false
	if id=="Lenador":
		preload("res://presentacion/hacha_sumicio.gd").poner(actor)
	if id=="GuardaDeLosCorrales" and bucles:
		turno["mazo"]=preload("res://escenas/mazo_sumicio.gd").new()
		turno.mazo.montar(actor)
	turnos.append(turno)
	_parada(turno)

func _gesto(actor,accion:String) -> void:
	var anim:AnimationPlayer = actor._animador
	if anim != null and anim.has_animation(accion):
		if anim.current_animation!=accion or not anim.is_playing():
			anim.play(accion,0.17)
	else:
		actor.andar(accion=="walk")

func _parada(t:Dictionary) -> void:
	var p:Array = t.puntos[t.indice]
	if is_instance_valid(t.get("fardo")):
		var tarea:String=p[5] if p.size()>5 else ""
		t.en_plaza=tarea=="plaza"
		if tarea in ["recoger","dejar"]:
			t.fardo.visible=tarea=="recoger"
	t.espera = p[2] if p.size()>2 else 0.0
	if t.espera>0:
		_gesto(t.actor,p[4] if p.size()>4 else t.actor._reposo)

func _physics_process(dt:float) -> void:
	if not is_instance_valid(mid) or get_parent().get_node("Visita")._interior!=null:
		return
	_relevo(dt)
	for t in turnos:
		var actor = t.actor
		var p:Array = t.puntos[t.indice]
		if t.has("mazo"):
			t.mazo.avanzar(dt,p[2]-t.espera if t.espera>0 and not t.mirada and p.size()>4 else -1.)
		var sig:int = (t.indice+1)%t.puntos.size()
		var prox:Array = t.puntos[sig]
		var v:Vector3 = Vector3(prox[0],0,prox[1])-actor.position
		v.y = 0
		var hacia:Vector3 = mid.position-actor.position
		hacia.y = 0
		var frenar:bool = not (t.get("en_plaza",false) and encuentro>0.) and hacia.length()<1.25 and (t.espera>0 or hacia.dot(v)>0)
		if frenar:
			if not t.mirada:
				actor.andar(false)
				t.mirada=true
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(hacia.x,hacia.z),dt*6.)
			continue
		if t.mirada:
			t.mirada=false
			if t.espera>0:
				_gesto(actor,p[4] if p.size()>4 else actor._reposo)
		if t.espera>0:
			actor.rotation.y=lerp_angle(actor.rotation.y,deg_to_rad(p[3]),dt*6.)
			t.espera-=dt
			continue
		_gesto(actor,"walk" if actor.oficio in [2,9] else "Walking")
		actor.rotation.y=lerp_angle(actor.rotation.y,atan2(v.x,v.z),dt*9.)
		var d:float = t.vel*dt
		# La escolta tiene preferencia en los cruces de la calle principal.
		var visita=get_parent().get_node("Visita")
		if visita._fase==visita.Fase.ESCOLTA:
			var cruce:Vector3=visita._guardia.position-actor.position
			if cruce.length()<.95 and cruce.dot(v)>0.:
				actor.andar(false)
				continue
		actor.position+=v.limit_length(d)
		actor.position.y=Corrales.suelo(actor.position)
		if v.length()<=d:
			t.indice=sig
			if sig==0:
				t.ciclos+=1
			_parada(t)

func _malla(padre:Node3D, forma:Mesh, pos:Vector3, color:Color, brillo:=false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh=forma
	m.position=pos
	padre.add_child(m)
	var clave := [color,brillo]
	if not materiales.has(clave):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=color
		mat.roughness=.91
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		if brillo:
			mat.emission_enabled=true
			mat.emission=color
			mat.emission_energy_multiplier=1.65
		materiales[clave]=mat
	m.material_override=materiales[clave]
	return m

func _tabla(p:Node3D, centro:Vector3, tam:Vector3, color:Color) -> MeshInstance3D:
	var b:=BoxMesh.new()
	b.size=tam
	var pieza:=_malla(p,b,centro,color)
	if color in [hierro,Color("766f61"),Color("dbbe82"),Color("d4ae71")]:
		return pieza
	pieza.mesh=Roble.tabla(b,centro.dot(Vector3(81.4,11.3,25.9)))
	if not ceras.has(color):
		var barniz:=pieza.material_override.duplicate() as StandardMaterial3D
		Roble.pulir(barniz)
		ceras[color]=barniz
	pieza.material_override=ceras[color]
	return pieza

func _macizo(p:Node3D,centro:Vector3,tam:Vector3) -> void:
	var cuerpo:=StaticBody3D.new()
	cuerpo.collision_layer=Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask=0
	cuerpo.add_to_group("bloquea")
	var col:=CollisionShape3D.new()
	var caja:=BoxShape3D.new()
	caja.size=tam
	col.shape=caja
	col.position=centro
	cuerpo.add_child(col)
	p.add_child(cuerpo)

func _base(id:String,x:float,z:float,giro:float) -> Node3D:
	var r:=Node3D.new()
	r.name=id
	add_child(r,true)
	r.position=sitio(x,z)
	r.rotation.y=deg_to_rad(giro)
	return r

func _obj(p:Node3D,id:String,x:float,z:float,ancho:float,altura:=0.,giro:=0.) -> void:
	var ruta := "res://arte/sh_assets/atrezo/sh_"+id+".glb"
	if not ResourceLoader.exists(ruta):
		return
	var modelo:Node3D=load(ruta).instantiate()
	p.add_child(modelo)
	var caja:=Corrales._caja(modelo)
	var escala:=ancho/maxf(.01,maxf(caja.size.x,caja.size.z))
	if altura>0.:
		escala=minf(escala,.49/maxf(.01,caja.size.y))
	else:
		_apoyo(p,x,z,ancho*1.72,ancho*1.48)
	modelo.scale=Vector3.ONE*escala
	modelo.rotation.y=giro
	var centro:=caja.get_center()
	centro.y=caja.position.y
	modelo.position=Vector3(x,altura,z)-modelo.basis*centro
	atrezo._convertir(modelo,atrezo._categoria(id))
	if id in Atrezo.SOLIDOS and altura<.1:
		_macizo(modelo,caja.get_center(),caja.size)
	piezas+=1

func _farol(p:Node3D,x:float,z:float,h:float) -> void:
	var eje:=Vector3(x,h,z)
	_tabla(p,eje+Vector3.UP*.21,Vector3(.32,.08,.32),hierro)
	_tabla(p,eje-Vector3.UP*.21,Vector3(.29,.06,.29),hierro)
	var luz:=BoxMesh.new()
	luz.size=Vector3(.21,.36,.21)
	_malla(p,luz,eje,Color("ffa54c"),true)
	for i in [-1,1]:
		for j in [-1,1]:
			_tabla(p,eje+Vector3(i*.115,0,j*.115),Vector3(.027,.37,.027),hierro)
	var foco:=OmniLight3D.new()
	p.add_child(foco)
	foco.position=eje+Vector3(0,0,.24)
	foco.light_color=Color("ffb665")
	foco.light_energy=1.25
	foco.omni_range=2.32

func _baliza(x:float,z:float,giro:float) -> void:
	var p:=_base("Lumbre",x,z,giro)
	_apoyo(p,0,0,.94,.9)
	_tabla(p,Vector3(0,.84,0),Vector3(.15,1.86,.15),madera)
	_tabla(p,Vector3(0,1.64,.18),Vector3(.13,.14,.72),madera)
	_tabla(p,Vector3(0,1.45,.16),Vector3(.08,.09,.46),madera).rotation.x=-.8
	_tabla(p,Vector3(0,.22,0),Vector3(.31,.43,.31),Color("766f61"))
	_macizo(p,Vector3(0,.72,0),Vector3(.23,1.44,.23))
	_farol(p,0,.43,1.29)

func _toldo(p:Node3D,tono:Color) -> void:
	# La lona cede entre los largueros. El borde ondulado y el dobladillo se ven desde arriba.
	var bandas := [tono,tono.lightened(.09),tono,tono.darkened(.07),tono,tono.lightened(.06),tono]
	for i in 7:
		var s:=SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		var u:float=(i-3)*.33
		for j in 9:
			var pts: Array[Vector3]=[]
			for k in [0,1]:
				var f:float=(j+k)/8.
				for lado in [-1,1]:
					var x:float=u+lado*.165
					pts.append(Vector3(x,1.97-.43*f-.13*sin(PI*f)+.072*x*x,-.75+1.6*minf(f,1.)) if f<=1. else Vector3(x,1.4+.072*x*x,.86))
			for idx in [0,1,2,2,1,3]:
				s.set_uv(Vector2(pts[idx].x,pts[idx].z))
				s.add_vertex(pts[idx])
		s.generate_normals()
		var lona:=_malla(p,s.commit(),Vector3.ZERO,bandas[i])
		var tela:=lona.material_override as StandardMaterial3D
		tela.albedo_texture=load("res://arte/modelos/ropa_int_teja_lino_marfil_tejido.png")
		tela.uv1_scale=Vector3(.4,.4,1.)
		var orla:=_tabla(p,Vector3(u,1.486+.072*u*u,.862),Vector3(.33,.034,.012),Color("dbbe82"))
		orla.rotation.z=u*.144
	for x in [-1.,1.]:
		_tabla(p,Vector3(x,.99,-.61),Vector3(.087,2.1,.087),madera)
		_tabla(p,Vector3(x,1.72,.02),Vector3(.072,.08,1.78),madera).rotation.x=.26
		_tabla(p,Vector3(x,1.34,-.22),Vector3(.075,.08,1.1),madera).rotation.x=-.73
		_macizo(p,Vector3(x,.82,-.61),Vector3(.1,1.7,.1))
	_tabla(p,Vector3(0,2.,-.68),Vector3(2.46,.08,.095),madera)
	_farol(p,-1.,.57,1.24)

func _puesto(x:float,z:float,giro:float,tono:Color,tipo:int) -> void:
	var p:=_base("Puesto",x,z,giro)
	_apoyo(p,0,.04,4.0,2.72)
	_toldo(p,tono)
	for i in 5:
		_tabla(p,Vector3(0,.59,.12+i*.155),Vector3(2.02,.08,.148),madera.lightened(.025*i))
	for i in [-.84,.84]:
		for j in [.15,.65]:
			_tabla(p,Vector3(i,.29,j),Vector3(.12,.6,.12),madera)
	_tabla(p,Vector3(0,.29,.69),Vector3(1.86,.41,.07),madera.darkened(.25))
	_macizo(p,Vector3(0,.32,.42),Vector3(1.96,.64,.74))
	_obj(p,"barril",-1.36,.1,.61)
	_obj(p,"caja_abierta",1.33,.33,.62,0.,.21)
	_obj(p,"tinaja_b",1.47,-.38,.49)
	var mercancia := [["cuenco_d2","cantaro_03","flor_amarilla","cantaro_07"],["cantaro_12","cantaro_08","cuenco_d3","cantaro_04"],["planta_1","flor_blanca","planta_c3","flor_amarilla"]]
	for i in 4:
		_obj(p,mercancia[tipo][i],-.72+i*.47,.52,.39,.63,i*.4)

func _grupo(x:float,z:float,giro:float,modo:int) -> void:
	var p:=_base("Faena",x,z,giro)
	var lista:Array = [["troncos","cajon_abierto","barril_bajo"],["barril","caja_cerrada","tinaja_d"],["rosal","flor_blanca","tinaja_e"],["tinaja_a","tinaja_c","flor_amarilla"]][modo]
	_obj(p,lista[0],-.39,-.07,.82,0.,-.13)
	_obj(p,lista[1],.38,.02,.57,0.,.24)
	_obj(p,lista[2],.05,.53,.44,0.,-.52)

func _brezo(x:float,z:float,n:int) -> void:
	var p:=_base("Brezo",x,z,rng.randf_range(-PI,PI))
	_apoyo(p,0,0,1.7,1.27)
	for i in n:
		var f:Node3D=load("res://arte/piezas/sumicio/flor_lila.tscn").instantiate()
		p.add_child(f)
		f.position=Vector3(rng.randf_range(-.72,.72),-.04,rng.randf_range(-.47,.47))
		f.rotation.y=rng.randf_range(0,TAU)
		f.scale=Vector3.ONE*rng.randf_range(.53,.98)
	_obj(p,["planta_c1","planta_c4","planta_2","planta_c3","planta_3"][rng.randi_range(0,4)],0.,0.,rng.randf_range(.65,1.05))

# Sombras de contacto suaves y manchas de tierra junto a los apoyos.
var sombra:ShaderMaterial
func _apoyo(p:Node3D,x:float,z:float,ancho:float,fondo:float) -> void:
	if sombra==null:
		sombra=ShaderMaterial.new()
		sombra.shader=Shader.new()
		sombra.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
	vec2 q=(UV-.5)*2.;
	float huella=1.-smoothstep(.2,1.,dot(q,q));
	ALBEDO=vec3(.024,.012,.008);
	ALPHA=.49*huella;
}
"""
	var forma:=PlaneMesh.new()
	forma.size=Vector2(ancho,fondo)
	var m:=MeshInstance3D.new()
	p.add_child(m)
	m.mesh=forma
	m.material_override=sombra
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position=Vector3(x,.026,z)

func _rueda() -> void:
	# Despiece del granito en el ensanche de la vía, sin brillo ni relieve que detenga a Mid.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fila in 3:
		var radio:float=[1.54,1.79,2.13][fila]
		var ancho:float=[.17,.30,.15][fila]
		var n:int=[25,30,36][fila]
		for i in n:
			if rng.randf()<.12:
				continue
			var a:=TAU*(float(i)/n+fila*.14)
			var b:=a+TAU/n-.012
			var tinte:=Color("8e8f80").lightened(rng.randf_range(0,.35)) if fila==1 else Color("697373").lightened(rng.randf_range(.0,.24))
			var pts:=PackedVector3Array()
			for r in [radio,radio+ancho]:
				for ang in [a,b]:
					var v:=Vector3(24.4+cos(ang)*r,3.126+rng.randf_range(0,.009),29.1+sin(ang)*r)
					pts.append(v)
			for idx in [0,2,1,1,2,3]:
				st.set_color(tinte)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(pts[idx].x,pts[idx].z)*.34)
				st.add_vertex(pts[idx])
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=load("res://arte/suelo_meshy/empedrado_sumicio_granito.png")
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.normal_enabled=true
	mat.normal_texture=load("res://arte/suelo_meshy/empedrado_sumicio_granito_normal.png")
	st.generate_tangents()
	st.set_material(mat)
	var piedras:=MeshInstance3D.new()
	piedras.mesh=st.commit()
	piedras.name="GranitoDeLaPlaza"
	add_child(piedras)

func _leños(x:float,z:float) -> void:
	var p:=_base("Tajo",x,z,0.)
	var tronco:=CylinderMesh.new()
	tronco.radial_segments=11
	tronco.bottom_radius=.31
	tronco.top_radius=.26
	tronco.height=.41
	_malla(p,tronco,Vector3.UP*.205,Color("503824"))
	_macizo(p,Vector3.UP*.21,Vector3(.46,.42,.46))
	_apoyo(p,0,0,1.1,1.)
	for i in 12:
		var a:=rng.randf_range(0,TAU)
		var viruta:=_tabla(p,Vector3(cos(a),0,sin(a))*rng.randf_range(.37,.84)+Vector3.UP*.03,Vector3(.035,.025,rng.randf_range(.09,.27)),Color("aa7853"))
		viruta.rotation.y=a
	for i in 3:
		var taco:=_tabla(p,Vector3(0,.456+i*.08,0),Vector3(.39,.085,.12),Color("c19461"))
		taco.rotation.y=.52*i

# Fardo atado al torso. Al entregar el encargo vuelve de vacío.
func _fardo(actor) -> Node3D:
	var huesos:=actor.find_children("*","Skeleton3D",true,false) as Array
	if huesos.is_empty():
		return null
	var sk:Skeleton3D=huesos[0]
	var espalda:=sk.find_bone("mixamorig_Spine1")
	if espalda<0:
		espalda=sk.find_bone("mixamorig:Spine1")
	if espalda<0:
		return null
	sk.force_update_all_bone_transforms()
	var ancla:=BoneAttachment3D.new()
	ancla.bone_idx=espalda
	sk.add_child(ancla)
	var bulto:=Node3D.new()
	ancla.add_child(bulto)
	var pose:=sk.global_transform*sk.get_bone_global_pose(espalda)
	var lugar:Transform3D=actor.global_transform*Transform3D(Basis.IDENTITY,Vector3(0,.52,-.217))
	bulto.transform=pose.affine_inverse()*lugar
	_tabla(bulto,Vector3.ZERO,Vector3(.32,.28,.19),Color("8d532e"))
	for x in [-.11,.11]:
		_tabla(bulto,Vector3(x,0,0),Vector3(.025,.298,.205),Color("d4ae71"))
	var rollo:=CylinderMesh.new()
	rollo.top_radius=.069
	rollo.bottom_radius=.069
	rollo.height=.4
	rollo.radial_segments=10
	_malla(bulto,rollo,Vector3.UP*.19,Color("6b8053")).rotation.z=PI*.5
	return bulto

func _carro() -> void:
	var r := _base("CargaDeLaFraga",30.62,43.04,-18.)
	var carro:=preload("res://arte/piezas/carro_fardos.tscn").instantiate()
	r.add_child(carro)
	carro.get_node("cuerpo").add_to_group("bloquea")
	_apoyo(r,0,0,2.38,1.8)
	_obj(r,"caja_cerrada",1.14,.36,.63,0.,.26)
	_obj(r,"barril_bajo",.88,-.43,.58)

func montar(jugador:Node3D) -> void:
	mid=jugador
	rng.seed=341
	_rueda()
	_carro()
	_leños(31.91,30.07)
	_leños(31.35,27.62)
	_puesto(22.15,37.4,64,Color("974531"),0)
	_puesto(29.9,32.1,-58,Color("36695c"),1)
	_puesto(33.55,24.4,-150,Color("a47539"),2)
	for a in [[23.,41.9,32],[29.9,41.7,1],[29.65,38.5,-28],[20.7,26.8,24],[28.7,26.3,-24],[13.7,30.5,35],[35.,34.5,-17],[16.,33.,36],[30.4,20.,45],[10.5,18.3,17],[23.25,51.25,36],[29.6,51.25,-36]]:
		_baliza(a[0],a[1],a[2])
	for a in [[21.75,40.5,-.1,1],[30.9,40.1,20,0],[30.6,36.65,10,1],[21.,35.65,15,0],[16.4,31.9,24,1],[15.4,27.,0,3],[11.3,29.9,0,2],[13.8,20.,25,0],[20.1,23.9,18,3],[32.15,30.86,12,0],[31.7,26.55,15,0],[37.25,32.2,0,1],[38.4,37.7,17,0],[33.,19.4,0,3],[38.45,19.1,22,2],[36.7,23.6,25,3],[29.8,23.8,-18,2],[11.3,34.8,14,0],[23.,46.,5,0],[30.,46.,-7,1]]:
		_grupo(a[0],a[1],a[2],a[3])
	for a in [[23.,44.4],[29.6,44.4],[21.5,39.4],[30.4,39.3],[21.9,34.4],[29.7,34.7],[28.8,30.85],[31.25,32.9],[14.65,31.2],[11.5,28.7],[15.,24.6],[18.9,25.9],[21.4,25.1],[27.6,25.6],[30.9,25.2],[36.7,24.6],[37.65,20.15],[32.9,20.1],[32.55,31.6],[34.6,33.3],[38.2,35.6],[22.75,48.],[29.9,48.],[22.6,51.7],[30.4,51.6],[23.,38.96],[30.9,41.65],[32.12,35.65],[20.7,37.4],[34.6,37.4],[15.3,34.4]]:
		_brezo(a[0],a[1],6)
	_ronda("RondaDelPorton",0,1.08,1.14,[[28.5,42.6,3.,0],[28.6,38.5,2.,90],[27.35,35.1,2.4,180],[27.8,39.],[28.5,41.]],Color("88764d"))
	_ronda("MozoDelGremio",9,.99,1.14,[
		[23.55,38.,1.6,-102,"hablar"],[24.1,36.],[22.75,34.25],[20.,34.,1.5,180],
		[22.7,34.],[22.95,31.7],[23.36,29.24,6.,90,"idle","plaza"],
		[22.65,31.1],[22.7,34.],[20.,34.,2.2,180,"hablar","dejar"],[22.75,34.25],[24.,36.]])
	_ronda("Lenador",2,1.14,.91,[[31.91,29.41,3.8,0,"chop"],[30.8,29.],[30.2,28.5,1.6,-95],[31.35,28.27,3.,180,"chop"],[30.9,28.8]],Color("ae7545"))
	_ronda("Recadera",9,.92,1.26,[
		[33.1,22.95,1.5,16,"hablar"],[34.9,21.8],[35.8,20.45,1.6,180,"idle","recoger"],
		[34.25,21.7],[31.25,21.85],[29.1,22.9],[28.4,24.9],[27.,26.7],
		[24.76,29.24,6.,-90,"idle","plaza"],[26.35,28.2],[28.4,24.9],
		[29.1,22.9],[31.25,21.85],[32.5,22.2]],Color("698d73"))
	# 26/12: escarbaba con las manos delante de la cerca; ahora clava una estaca con el mazo.
	if bucles: preload("res://escenas/mazo_sumicio.gd").estaca(self,sitio(39.03,34.6))
	_ronda("GuardaDeLosCorrales",2,1.04,1.08,[[38.6,34.6,5. if bucles else 3.,90,"idle" if bucles else "dig"],[37.1,35.3],[37.3,38.65],[38.6,39.7,2.,85],[36.35,38.],[36.4,35.]])
	_ronda("VigiaDeLaTorre",1,1.08,1.21,[
		[26.65,28.8,1.6,-95],[27.7,29.65],[27.8,31.9,2.1,95],[26.85,32.45],
		[25.3,31.4],[23.9,31.25],[21.4,29.1,1.6,-95],[22.25,27.35],[24.8,26.8,2.1,180],[26.1,27.2]],Color("905643"))
	for rojo in [false,true]:
		preload("res://escenas/guarnicion_sumicio.gd").new().montar(self,rojo)
	print("OFICIOS ",turnos.size()," puestos y enseres ",piezas)

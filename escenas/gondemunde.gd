extends "res://presentacion/ruinas_rebote.gd"
## Estudio transitable de Ruinas. Gondemunde, láminas 1, 18–28, 39–50 y 68–70.
## Conserva el desgaste y la talla de los santuarios C. Norte hacia -Z.
const PIEDRA=Color(.33,.31,.251)
const CAL=Color(.55,.475,.342)
const SOMBRA=Color(.108,.13,.115)
const ROBLE=Color(.165,.079,.031)
const HIERRO=Color(.042,.046,.048)
const LATON=Color(.45,.235,.059)
const Molino=preload("res://escenas/gondemunde_molino.gd")
const Hedra=preload("res://escenas/gondemunde_hedra.gd")
const Torre=preload("res://escenas/gondemunde_torre.gd")
var cam:=Camera3D.new()
var mid:=CharacterBody3D.new()
var elfa:=Pj3D.new()
var masa:=StaticBody3D.new()
const Sello=preload("res://escenas/gondemunde_sello.gd")
var puerta:Array[Node3D]=[]
var mecanismos:Array[Node3D]=[]
var secciones:Dictionary={}
var materiales:Dictionary={}
var abierto:=0.
var audio_sello:=preload("res://escenas/gondemunde_sonido.gd").new()
var plano:=false
var manual:=true
var vista:=false
var andar:=false
var ambiente:=Environment.new()
var sol:=DirectionalLight3D.new()
var luz_recorrido:=preload("res://escenas/gondemunde_luz.gd").new()

## 20/12/2026 (Pablo: «primero Gondemunde como Ruinas 01»): `incrustado` = montado dentro de un nivel del juego (escenas/ruinas01_mundo.gd). Entonces
## no pone cámara, luz ni jugadora propias: la jugadora, el libro y la cámara son los del juego, y la luz la da la zona del nivel. Sus topes pasan a
## la capa de lo sólido (Terreno3D.CAPA_SOLIDO), que es lo que leen la jugadora, los hechizos y los enemigos. La rampa de la Torre da Hedra queda
## cerrada abajo: el juego no tiene alturas de 10 m y la torre es la zona final, que se monta después.
var incrustado:=false
var jugador:Node3D

## 22/12/2026: incrustado no mete en el árbol la cámara, la luz ni la jugadora del estudio; al irse el nivel hay que soltarlas (quedaban 5 nodos vivos por visita).
func _exit_tree():
	for n in [cam,mid,elfa,sol,luz_recorrido]:
		if is_instance_valid(n) and n.get_parent()==null:
			n.queue_free()

func _ready():
	Ocluso3D.preparar()
	rng.seed=581
	add_child(masa)
	if incrustado:
		masa.collision_layer=1|Terreno3D.CAPA_SOLIDO
	else:
		_iluminar()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_via()
	_entrada()
	# Estado de la semilla 581 al salir del umbral en la versión de cantería.
	# La talla de la puerta no debe recolocar las piedras ni los árboles del barrio.
	rng.state=-3824344690463022675
	_barrio()
	_ladera()
	_hedra()
	_penal()
	_patio()
	_acabado()
	_fin("Patio")
	if incrustado:
		Torre.new().montar(self)        # 21/12/2026: la puerta de la Torre da Hedra y sus plantas (después de todo lo demás: no baraja la semilla del decorado)
		_montar_en_juego()
		return
	add_child(luz_recorrido)
	luz_recorrido.preparar(ambiente,sol)
	add_child(mid)
	var cs:=CollisionShape3D.new()
	var forma:=CylinderShape3D.new()
	forma.radius=.245
	forma.height=1.
	cs.shape=forma
	cs.position.y=.53
	mid.add_child(cs)
	mid.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
	mid.position=Vector3(0,.045,30)
	mid.add_child(elfa)
	elfa.cargar("jugadora_intermedia")
	elfa.set_alto(1.13)
	elfa.mirar(Vector3.FORWARD,1.)
	if elfa._arbol: elfa._arbol.active=false
	_animar(false)
	add_child(cam)
	cam.make_current()
	_manantial()
	var entorno:=preload("res://escenas/gondemunde_ambiente.gd").new()
	add_child(entorno)
	entorno.preparar(mid)
	_seguir()

## Lo que hace el estudio cuando va dentro del juego (`incrustado`): el surtidor, el sonido y la puerta del sello siguen a la jugadora del juego.
func _montar_en_juego():
	manual=false
	cierre.disabled=true          # la solidez del juego se mide una vez: el portón no puede cerrar el paso a medias
	# La rampa de la torre, cerrada abajo (la torre se monta más adelante).
	var pie:=Hedra.RAMPA*Vector3(0,0,Hedra.INICIO-.2)
	var tope_rampa:=_tope(pie.x,pie.z,3.4,.5)
	tope_rampa.rotation.y=Hedra.GIRO
	_manantial()
	# El sonido del sitio mide desde `mid.position`, en el espacio del estudio: un nodo que copia ahí a la jugadora del juego.
	sombra_jugador.name="PosicionJugadora"
	add_child(sombra_jugador)
	sombra_jugador.position=_pos_jugador()
	var entorno:=preload("res://escenas/gondemunde_ambiente.gd").new()
	add_child(entorno)
	entorno.preparar(sombra_jugador)

var sombra_jugador:=Node3D.new()

## 21/12/2026 (obras de Gondemunde, escenas/gondemunde_obras.gd): el molino. Parado, la pila, la acequia, el surtidor y la rueda están secos y quietos; arreglado, todo corre.
func poner_molino(vivo:bool):
	for n in ["Pila","LechoPila","Acequia","LechoAcequia","Surtidor"]:
		var o:=get_node_or_null(n) as Node3D
		if o!=null:
			o.visible=vivo
	var rueda:=get_node_or_null("MolinoAcequia")
	if rueda!=null:
		rueda.set("gira",vivo)

## El pozo del claustro: 0 seco (un fondo de barro), 1 lleno hasta el brocal. El agua sube con su posición.
func poner_pozo(nivel:float):
	var agua:=get_node_or_null("Pozo") as Node3D
	if agua!=null:
		agua.visible=nivel>.02
		agua.position.y=-.4*(1.-clampf(nivel,0.,1.))

## La posición de la jugadora del juego en el espacio del estudio.
func _pos_jugador()->Vector3:
	return to_local(jugador.global_position) if is_instance_valid(jugador) else Vector3(0,.045,30)

func _process(dt:float):
	if not incrustado or mecanismos.size()<2:
		return
	var p:=_pos_jugador()
	sombra_jugador.position=p
	abierto=move_toward(abierto,1. if p.z<28.36 else 0.,dt*.53)
	for i in 2:
		mecanismos[i].mover(abierto)
		puerta[i].rotation.y=(1. if i==0 else -1.)*smoothstep(.508,1.,abierto)*1.49
	audio_sello.seguir(self,abierto,cierre.position*Vector3(1,0,1))
	var camara:=get_viewport().get_camera_3d()
	if camara==null:
		return
	var z:=to_local(camara.global_position).z
	var frontal:=z>22.08 or p.z>23.75
	secciones.Portada.visible=frontal
	for hoja in puerta: hoja.visible=frontal
	_corte(secciones.Carcel,p.z> -4.18)
	for i in 5: _corte(secciones["Boveda"+str(i)],z> -5.43-i*3.13+4.57)
	_corte(secciones.ArcoPatio,p.z> -20.1)
	if secciones.has("CeldaFrente"):
		_corte(secciones.CeldaFrente,not (p.x>CELDA_X0-.3 and absf(p.z-CELDA_Z)<2.2))     # dentro de la quinta celda, su muro del sur no tapa

func _animar(marcha:bool):
	andar=marcha
	if elfa._ap:
		elfa._ap.active=true
		var clip:=elfa.clip_de("walk" if marcha else "idle")
		if clip!="": elfa._ap.play(clip,.16,1.66 if marcha else 1.)

const Talla=preload("res://escenas/gondemunde_canteria.gd")
var sillares:=Talla.new()
const Taller=preload("res://escenas/gondemunde_materiales.gd")
var taller:=Taller.new()
var hay_base:=false

func _cara(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	hay_base=true
	super._cara(a,b,c,d,col)

func _bloque(pos:Vector3,tam:Vector3,col:Color,giro:=0.,inclina:=0.) -> void:
	if col.r<.086 or col.r>col.g*1.41 or tam[tam.min_axis_index()]<.097 or tam[tam.max_axis_index()]>30.:
		super._bloque(pos,tam,col,giro,inclina)
		return
	var marco:=tr*Transform3D(Basis(Vector3.UP,giro)*Basis(Vector3.BACK,inclina),pos)
	sillares.labrar(marco,tam,col,rng)

# La humedad persiste en el arranque de los muros y los biseles de las juntas.
const MUSGO:="""
	float pozo=length(q.xz-vec2(0.,-28.));
	float orilla=1.-smoothstep(.24,.89,abs(q.x-2.95));
	float agua=orilla*smoothstep(5.,7.,q.z)*(1.-smoothstep(16.8,18.,q.z));
	float brocal=1.-smoothstep(1.09,1.71,pozo);
	float patio=(1.-smoothstep(-22.,-20.,q.z))*smoothstep(3.46,5.63,abs(q.x));
	float calle=smoothstep(1.52,2.38,abs(q.x))*smoothstep(-4.,.1,q.z);
	float base=1.-smoothstep(.02,.74,q.y);
	float borde=1.-max(max(abs(n.x),abs(n.y)),abs(n.z));
	float sitio=max(max(agua,brocal),max(patio,calle));
	float humedo=max(base,.59*brocal+.43*agua);
	float colonia=mancha_roca(q*2.9+brocha*.29)*.46+mancha_roca(q*11.7)*.29+.17*poros+.08*estrato;
	float espesor=smoothstep(.57,.74,colonia+.67*borde+.14*base+.09*brocal);
	float musgo=espesor*sitio*humedo*(1.-smoothstep(1.1,1.58,q.y));
	vec3 liquen=mix(vec3(.021,.049,.012),vec3(.108,.151,.033),smoothstep(.35,.77,colonia+.11*n.y));
	ALBEDO=mix(ALBEDO,liquen*(.56+.64*poros),musgo*.93);
	ROUGHNESS=mix(ROUGHNESS,.93,musgo);
"""

func _fin(id:String)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.name=id
	var malla:=st.commit() if hay_base else ArrayMesh.new()
	hay_base=false
	if not materiales.has("canteria"):
		var mat:=ShaderMaterial.new()
		mat.shader=Shader.new()
		mat.shader.code=MATERIAL.replace("ROUGHNESS = .96;", """
		vec3 p=piedra_p;
		float brocha=mancha_roca(p*vec3(3.,7.,3.)+mancha_roca(p*1.7))*.6+mancha_roca(p*15.)*.4;
		ALBEDO=mix(ALBEDO,COLOR.rgb,.38)*(.72+.5*brocha);
		if(COLOR.r > COLOR.g*1.4 || COLOR.r < .065) ALBEDO=COLOR.rgb*(.55+.58*brocha);
		ROUGHNESS=.86;
		if(p.z < -5. && p.y<.14 && piedra_n.y>.68){
			float humedad=mancha_roca(p*1.29)*.65+brocha*.35;
			float mojado=smoothstep(.43,.69,humedad)*.95;
			ALBEDO*=1.-.24*mojado;
			ROUGHNESS=mix(.78,.32,mojado);
		}
		if(p.z > -5. && p.y<.14 && piedra_n.y>.68){
			float huella=abs(abs(p.x+.052*sin(2.*p.z))-.87);
			float paso=1.-smoothstep(.055,.36,huella+.11*(brocha-.5));
			float musgo=smoothstep(.43,.75,brocha*.52+mancha_roca(p*1.42)*.48+.11*smoothstep(1.1,2.1,abs(p.x))-.19*paso);
			ALBEDO=mix(ALBEDO,vec3(.076,.097,.022),musgo*.68);
			ALBEDO*=.91+.24*paso;
			ROUGHNESS-=.23*paso;
			float grava=mancha_roca(p*55.)*.38+mancha_roca(p*12.)*.62;
			ALBEDO*=.71+.52*grava;
			ALBEDO*=mix(.53,1.,smoothstep(-.024,.029,p.y));
			ALBEDO=mix(ALBEDO,vec3(.11,.076,.044),smoothstep(.59,.82,grava+.08*musgo)*.38);
		}
		if(p.z>0.0 && p.z<14. && p.y>.13 && COLOR.r>.09){
			float frente=mancha_roca(p*vec3(3.4,1.3,3.4))*.58+brocha*.42;
			float verde=smoothstep(.57,.84,frente+.18*(1.-smoothstep(.0,1.6,p.y))+.09*max(0.,piedra_n.y));
			ALBEDO=mix(ALBEDO,vec3(.068,.086,.023),verde*.81);
			ALBEDO*=.74+.37*frente;
		}
		""")
		materiales.canteria=mat
		var piedra:=ShaderMaterial.new()
		piedra.shader=Shader.new()
		var codigo:=mat.shader.code.replace("void fragment()",Talla.UNIFORMES+"\nvoid fragment()")
		piedra.shader.code=codigo.insert(codigo.rfind("}"),Talla.ACABADO+MUSGO)
		piedra.set_shader_parameter("roca_fina",Talla.ROCA)
		materiales.granito=piedra
	if malla.get_surface_count()>0: malla.surface_set_material(0,materiales.canteria)
	sillares.volcar(malla,materiales.granito)
	taller.volcar(malla)
	m.mesh=malla
	add_child(m)
	secciones[id]=m
	st.clear()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return m

func _iluminar():
	var cielo:=WorldEnvironment.new()
	add_child(cielo)
	cielo.environment=ambiente
	ambiente.background_mode=Environment.BG_SKY
	ambiente.sky=Sky.new()
	var cielo_pintado:=ProceduralSkyMaterial.new()
	cielo_pintado.sky_top_color=Color("78a2a4")
	cielo_pintado.sky_horizon_color=Color("ffebbf")
	cielo_pintado.ground_horizon_color=Color("ffebbf")
	cielo_pintado.sky_curve=.29
	cielo_pintado.sun_angle_max=8.
	ambiente.sky.sky_material=cielo_pintado
	ambiente.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color=Color("bccdd3")
	ambiente.ambient_light_energy=.44
	ambiente.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_exposure=.98
	ambiente.ssao_enabled=true
	ambiente.ssao_radius=.73
	ambiente.ssao_intensity=3.
	ambiente.glow_enabled=true
	ambiente.glow_intensity=.45
	ambiente.fog_enabled=true
	ambiente.fog_light_color=Color("c4bd9f")
	ambiente.fog_density=.0065
	ambiente.fog_sky_affect=.6
	ambiente.fog_sun_scatter=.02
	add_child(sol)
	sol.rotation_degrees=Vector3(-52,-56,0)
	sol.light_color=Color("ffdaa0")
	sol.light_energy=1.87
	sol.shadow_enabled=true
	sol.shadow_blur=1.65
	sol.directional_shadow_max_distance=58.

func _luz(p:Vector3,c:String,energia:float,radio:float):
	var l:=OmniLight3D.new()
	l.position=p
	l.light_color=Color(c)
	l.light_energy=energia
	l.omni_range=radio
	add_child(l)

func _tope(x:float,z:float,w:float,d:float)->CollisionShape3D:
	var caja:=BoxShape3D.new()
	caja.size=Vector3(w,3,d)
	var c:=CollisionShape3D.new()
	c.shape=caja
	c.position=Vector3(x,1,z)
	masa.add_child(c)
	return c

## La casilla de ese punto cuenta como cerrada para la rejilla (enemigos, hechizos y caminos). Sin forma propia: el choque lo pone el tope que la toca.
func _cierra_casilla(x:float,z:float):
	var marca:=StaticBody3D.new()
	marca.collision_layer=Terreno3D.CAPA_SOLIDO
	marca.collision_mask=0
	marca.position=Vector3(x,1.,z)
	marca.add_to_group("bloquea")
	masa.add_child(marca)

func _s(x:float,y:float,z:float,w:float,h:float,d:float,col:=PIEDRA,a:=0.,b:=0.):
	if col==HIERRO or col==LATON or col==ROBLE:
		var tipo:=Taller.FORJA if col==HIERRO else (Taller.BRONCE if col==LATON else Taller.ROBLE)
		taller.pieza(tr*Transform3D(Basis(Vector3.UP,a)*Basis(Vector3.BACK,b),Vector3(x,y,z)),Vector3(w,h,d),col,tipo,rng)
		return
	_bloque(Vector3(x,y,z),Vector3(w,h,d),col,a,b)

## 22/12/2026 (Pablo: «añade al resto de casas vacías salas con puzles de temática agua»): las cuatro casas de los lados también se abren. Se llega por dos pasos en
## el murete de cada lado. PASOS = lo que queda libre, en (|x|, z). `_cortes` = tramos abiertos del `_muro` que se está levantando, a lo largo de él: sus piedras se
## labran en `_descarte`, para gastar la misma semilla y no mover el resto del decorado.
const PASOS:Array[Rect2]=[Rect2(9.7,5.9,6.2,2.5),Rect2(9.7,11.7,6.2,4.4)]
## 23/12/2026: la subida a La ladera (nivel GondLadera), por un portillo de roble en el murete del este, junto a la casa del barquero: lo que queda libre delante y detrás, en (x, z).
const PASO_LADERA:=Rect2(12.95,14.9,1.7,3.6)
## 27/12/2026: su gemelo del oeste, junto a la carbonera: la subida a Las terrazas secas (nivel GondTerrazas). Es el mismo paso con la x cambiada de signo.
var _cortes:Array[Vector2]=[]
var _descarte=null
var _de_obra:=false      ## lo que se pone aposta en un paso (la casa, sus losas) no se quita

func _en_paso(p:Vector3,margen:float)->bool:
	for paso in PASOS:
		if p.y<1.2 and paso.grow(margen).has_point(Vector2(absf(p.x),p.z)): return true
	return p.y<1.2 and PASO_LADERA.grow(margen).has_point(Vector2(absf(p.x),p.z))

func _muro(x:float,z:float,w:float,h:float,d:=.75,giro:=0.,tinte:=PIEDRA,y:=0.):
	var prev:=tr
	tr=tr*Transform3D(Basis(Vector3.UP,giro),Vector3(x,y,z))
	var vivienda:=prev!=Transform3D.IDENTITY and prev.origin.z> -2.
	var filas:=maxi(1,roundi(h/(.319 if vivienda else .54)))
	var dh:=h/filas
	# Mortero retranqueado en las juntas profundas.
	if w>.32 and d>.22 and h>.2:
		var estado:=rng.state
		var a:=-w*.5+.047
		for c in _cortes+[Vector2(w*.5+.9,0.)]:
			var b:=minf(c.x-.9,w*.5-.048)
			if b-a>.1: super._bloque(Vector3((a+b)*.5,h*.5,0),Vector3(b-a,h-.058,d-.096),Color(.071,.064,.048))
			a=c.y+.9
		rng.state=estado
	for j in filas:
		var t:=-w*.5
		while t<w*.5-.01:
			var largo:=rng.randf_range(.356,.79) if vivienda else rng.randf_range(.67,1.48)
			if t+largo+.42>w*.5: largo=w*.5-t
			var buenos=sillares
			if _cortes.any(func(c:Vector2): return t+largo>c.x and t<c.y): sillares=_descarte
			_s(t+largo*.5,(j+.5)*dh,0,largo+.002,dh+.002,d+rng.randf_range(-.036,.041) if vivienda else d+rng.randf_range(-.026,.03),tinte*rng.randf_range(.72,1.16),rng.randf_range(-.014,.014))
			sillares=buenos
			t+=largo
	tr=prev

func _arco(x:float,y:float,z:float,r:float,grosor:float,fondo:float,c:=CAL,punta:=.36):
	for lado in [-1,1]:
		var alpha:=acos(punta/(1.+punta))
		for j in 10:
			var a:=alpha*j/10.
			var b:=alpha*(j+1)/10.
			var radio:=r*(1.+punta)+grosor*.5
			_s(x+lado*(cos((a+b)*.5)*radio-r*punta),y+sin((a+b)*.5)*radio,z,grosor,(radio+grosor*.47)*(b-a)*1.022,fondo,c*rng.randf_range(.79,1.08),0,lado*(a+b)*.5)

func _poste(x:float,z:float,h:float,w:float):
	_muro(x,z,w,h,w,0,PIEDRA)
	for y in [.17,.46,h-.27,h-.054]:
		_s(x,y,z,w+.21,.175,w+.21,CAL)
	_s(x,h+.13,z,w+.34,.23,w+.34,PIEDRA)

func _folio(p:Vector3,e:Vector3,d:Vector3,pliegue:Vector3,c:Color):
	var nervio:=p+pliegue
	for lado in [-1,1]:
		var borde:Vector3=d*lado
		var cara:=c*(.82 if lado<0 else 1.04)
		_cara(p-e,p-e*.31+borde*.94,p+e*.29+borde*.81,nervio,cara)
		_cara(nervio,p+e*.29+borde*.81,p+e,p+e*.65+pliegue*.37,cara*.94)

func _verde(x:float,y:float,z:float,giro:=0.):
	if z< -3. and (z> -6. or z< -22.):
		# La hiedra de la cárcel se pliega sobre el sillar y termina en punta.
		var frente:=Vector3(sin(giro),0,cos(giro))
		var der:=Vector3(cos(giro),0,-sin(giro))
		for i in 12:
			var dx:=(i-5.5)*.136+rng.randf_range(-.06,.06)
			var largo:=rng.randi_range(2,13)
			for j in largo:
				var p:=Vector3(x,y-j*.102,z)+der*(dx+.068*sin(i+j*.82))+frente*(.31+rng.randf_range(.015,.115))
				var r:=rng.randf_range(.069,.15)
				var sesgo:=rng.randf_range(-1.,1.)
				var c:=Color(.018,.056,.031).lerp(Color(.155,.236,.044),rng.randf()*.76+.22*(1.-float(j)/largo))
				_folio(p,(Vector3.DOWN+.42*der*sesgo)*r,der*r*.74,frente*.039,c)
		return
	_hiedra(x/u-.5,z/u-.5,giro,y)

func _flora(id:String,x:float,z:float,h:float,y:=0.,giro:=0.):
	var ruta:="res://arte/meshy/piezas/"+id+".glb"
	var o:Node3D=load(ruta).instantiate()
	add_child(o)
	var caja:=AABB()
	for m in o.find_children("*","MeshInstance3D",true,false):
		var b:AABB=(o.global_transform.affine_inverse()*m.global_transform)*m.get_aabb()
		caja=b if caja.size==Vector3.ZERO else caja.merge(b)
	var factor:=h/maxf(.01,caja.size.y)
	if id.begins_with("piedra"): factor=minf(factor,h*1.65/maxf(caja.size.x,caja.size.z))
	o.scale=Vector3.ONE*factor
	o.rotation.y=giro
	o.position=Vector3(x,y,z)-o.basis*Vector3(caja.get_center().x,caja.position.y,caja.get_center().z)
	Hedra.apartar(o,caja)

func _margen(x:float,z:float,tam:=1.):
	var n:=rng.randi_range(0,4)
	var origen:=Vector3(x,0,z)
	_pieza("pn_fantasyforest_mossyrock_"+str(n+1),origen-Vector3.UP*.18*tam,.78*tam,rng.randf()*TAU)
	# Agrupar en el pie del muro. Dejar los huecos entre masas de helecho.
	for j in 3:
		var sitio:=origen+Vector3(rng.randf_range(-.56,.56),0.,rng.randf_range(-.57,.57))*.74
		var escala:=tam*rng.randf_range(.25,.68)
		var giro:=rng.randf()*TAU
		var id:String=["pn_mountains_fern1" if n%2 else "shd_fern_01","pn_mountains_bush2" if n==3 else "shd_grassforest_03","shd_mossy_grass_02"][j]
		_pieza(id,sitio-Vector3.UP*.027,escala*(1.51 if j==0 else 1.16),giro)
		if j==2 and n in [0,3]:
			_pieza("shd_flower_white_02" if n==0 else "shd_flower_pink_02",sitio,escala*.79,giro)
	_pieza("shd_mossy_grass_02",origen+Vector3(.1,-.03,.15),tam*.69,n)

func _losa(x:float,z:float,w:float,d:float,c:=PIEDRA):
	_s(x,-.084+rng.randf_range(-.019,.019),z,w-.02,.218,d-.019,c*rng.randf_range(.78,1.14),rng.randf_range(-.024,.024),rng.randf_range(-.018,.018))

func _via():
	_s(0,-.61,0,84,1.1,100,Color(.097,.117,.048))
	_calzada()
	for j in range(-36,34):
		var calle:=j>=-5
		var ancho:=2.65 if j> -21 else 6.4
		var x:=-ancho
		while not calle and x<ancho-.05:
			var t:=rng.randf_range(.7,1.55)
			if x+t+.47>ancho: t=ancho-x
			if j>=-21 or Vector2(x+t*.5,j+.5+28).length()>2.24:
				_losa(x+t*.5,j+.5,t,1.,Color(.41,.36,.262) if calle else PIEDRA)
			x+=t
		if not calle: continue
		for signo in [-1,1]:
			if j not in [2,3,4,5,10,11,12,13,22,23,24]:
				_s(signo*2.18+.051*sin(j),.014,j+.5,.31,rng.randf_range(.19,.36),.986,PIEDRA,.088*sin(j),.112*cos(j))
			if j%2==0 and (j>13 or j<2) and not (signo>0 and j in [16,18]):
				_margen(signo*rng.randf_range(2.6,3.8),j,rng.randf_range(.63,1.57))
	for lado in [-1,1]:
		for j in [32,28,21,19,18,1,-4,-10,-20,-29]:
			_flora("arbol_viejo" if j%2==0 else "arbol_redondo",lado*(rng.randf_range(5.2,6.8) if j>=14 else 14.8)+(3.1 if lado>0 and j in [18,19] else 0.),j,rng.randf_range(6.,10.),-.32,rng.randf()*TAU)
		_tope(lado*4.6,24,1.3,21)
		# El murete del lado, con sus dos pasos, y el cierre de los dos rellanos (los muretes de `_rellanos`).
		_tope(lado*10.65,2.9,1.,5.8)
		_tope(lado*10.65,10.,.9,2.8)
		_tope(lado*10.65,15.45,.8,2.)
		_tope(lado*11.55,16.4,2.8,.6)
		_tope(lado*15.65,16.4,2.,.6)
		var portillo:=_tope(lado*13.8,16.62,1.7,.24)       # cerrado: se cruza con E (piezas `a_ladera` y `a_terrazas` del mapa). Bajo, para que la cámara no choque con él
		(portillo.shape as BoxShape3D).size.y=1.2
		portillo.position.y=.1
		_tope(lado*16.3,15.,.6,3.2)
		_tope(lado*16.3,8.5,.6,3.4)
		_tope(lado*11.5,4.3,1.2,.7)
		if lado>0: _tope(10.65,-2.25,.8,4.5)      # el rincón del nordeste: hasta el 22/12 lo cerraba el borde de la rejilla
		_tope(lado*7.2,14.38,7,.62)
		# Este murete cae casi en la raya entre las filas 21 y 22: no cubre el centro de ninguna y la rejilla las daba por abiertas (se intentaba cruzarlo). La jugadora sigue rozando el murete de verdad.
		for cx in [6.9,9.2]: _cierra_casilla(lado*cx,13.45)
		if lado>0: _tope(lado*7.2,1.4,7,.6)
		else: _tope(-5.4,1.4,4.91,.6)
		for j in range(18):
			_flora("arbol_redondo",lado*rng.randf_range(18.,23.),33-j*4.2,rng.randf_range(9.,17.),-1.,rng.randf()*TAU)
	_tope(0,33.6,10,1)
	_fin("Camino")

var cierre:CollisionShape3D

func _entrada():
	for lado in [-1,1]:
		_muro(lado*8.15,23,11.4,5.6,1.58)
		_tope(lado*8.15,23,11.4,1.58)
		_poste(lado*2.83,23,7.74,.94)
		_poste(lado*4.44,23,6.11,.81)
		for j in 3:
			_s(lado*(2.08+j*.19),1.81,23.72,.24,3.62,.31,CAL)
			_s(lado*(2.08+j*.19),3.57,23.72,.35,.17,.46,CAL)
			if lado==1: _arco(0,3.62,23.71,1.96+j*.19,.195,.44,CAL,.61)
			_verde(lado*(3.25+j*1.34),5.66,23.46)
		_verde(lado*2.84,7.98,23.34)
		_margen(lado*3.23,24.58,1.72)
		_flora("arbol_viejo",lado*5.42,25.39,10.,-.45,lado*1.3)
	_arco(0,3.6,23,2.,.57,1.32,PIEDRA,.61)
	_muro(0,23,5.54,1.,1.24,0,PIEDRA,6.57)
	_s(0,7.55,23,6.9,.26,1.57,CAL)
	_verde(-1.35,7.62,23.42)
	_verde(1.84,7.62,23.42)
	_fin("Portada")
	for lado in [-1,1]:
		var hoja:=Node3D.new()
		hoja.name="HojaOeste" if lado<0 else "HojaEste"
		hoja.position=Vector3(lado*Sello.EJE,0,23)
		add_child(hoja)
		var mecanismo:=Sello.new()
		mecanismo.montar(hoja,lado)
		mecanismos.append(mecanismo)
		puerta.append(hoja)
	cierre=_tope(0,23,4,.34)
	_luz(Vector3(0,2.35,24.41),"ffbc57",1.24,3.6)

func _casa(x:float,z:float,h:float,ancho:float,rota:float):
	var old:=tr
	_de_obra=true
	tr=Transform3D(Basis(Vector3.UP,rota),Vector3(x,0,z))
	var medio:=ancho*.5
	# Núcleo de mampostería en sombra detrás del relieve.
	_s(0,h*.5,-.544,ancho-.08,h,.47,Color(.071,.064,.043))
	var piedra:=Color(.282,.247,.184) if x<0 else Color(.276,.268,.221)
	# Huecos profundos con jambas, sillares de carga y dintel de una pieza.
	for lado in [-1,1]:
		var ala:=medio-.62
		_muro(lado*(.62+ala*.5),0,ala,h,.64,0,piedra)
		_costado(lado,medio,h,piedra)
		for j in 4:
			_s(lado*.708,.239+j*.484,.076,.25,.486,.72,PIEDRA)
		_s(lado*.598,1.,-.099,.071,2.,.41,GRIS)
		# Las esquinas siguen la misma junta horizontal que el resto del paño.
		var alto_hilada:=h/maxi(1,roundi(h/.319))
		for j in 6:
			var largo:=.421 if j%2 else .584
			_s(lado*(medio-largo*.5+.026),alto_hilada*(j+.5),.012,largo,alto_hilada,.69,piedra)
		var p:=tr*Vector3(lado*(medio-.4),0,.46)
		_pieza("ss_rubble_01",p-Vector3.UP*.148,.79,rota+lado*.42)
		_pieza("shd_fern_01",p+Vector3(.18,.04,.16),.86,rota)
		_pieza("pn_mountains_bush2",p+Vector3(-.26,.04,.14),.92,rota)
		_pieza("ss_hangingivy_05",tr*Vector3(lado*(medio-.46),h+.17,.414),1.58,rota,true)
		_mata(p.x,p.z,1.02)
		for j in 3:
			var r:=tr*Vector3(lado*(medio-.31-j*.41),h+j*.344,.43)
			_pieza(["ss_hangingivy_02","ss_hangingivy_01","ss_hangingivy_03"][j],r,1.44+.55*cos(j+x),rota,true)
	_muro(0,0,1.24,h-1.94,.56,0,piedra,1.94)
	_s(0,2.035,.04,1.87,.318,.8,PIEDRA)
	_s(0,.99,-.29,1.43,2,.1,Color(.012,.012,.008))
	for j in 7:
		taller.pieza(tr*Transform3D(Basis(Vector3.BACK,.008*sin(j)),Vector3(j*.166-.499,.957,.043)),Vector3(.161,1.91+.052*cos(x+j),.127),Color(.132,.073,.035),Taller.ROBLE,rng)
	_s(0,.834,.137,1.19,.108,.071,HIERRO)
	_s(.31,.914,.173,.155,.224,.071,HIERRO)
	taller.anilla(tr,Vector3(.31,.882,.266))
	for j in [-1,1]:
		taller.perno(tr,Vector3(.31+j*.052,.846,.211),.016)
		taller.perno(tr,Vector3(j*.47,.834,.177),.03)
		taller.barra(tr,Vector3(-.515,.956+j*.53,.163),Vector3(.34,.063,.041),HIERRO,Taller.FORJA)
	for k in [-1,1]:
		taller.barra(tr,Vector3(0,1.03+k*.577,.118),Vector3(1.12,.132,.065),Color(.121,.063,.029),Taller.ROBLE)
		for j in [-1,1]: taller.perno(tr,Vector3(j*.441,1.03+k*.577,.152))
	_s(0,.098,.346,1.63,.244,.69,GRIS)
	_s(0,.051,.741,1.85,.126,.32,piedra,.035)
	for i in 6:
		var w:=ancho-(i+.55)*ancho*.149
		if i<3:
			for lado in [-1,1]:
				_muro(lado*(w*.25+.16),0,w*.5-.32,.346,.56,0,piedra,h+i*.346)
		else: _muro(.04,0,w,.346,.57,0,piedra,h+i*.346)
	_s(0,h+.5,-.27,.68,1.04,.08,Color(.018,.014,.011))
	_s(0,h+1.04,0,1.13,.205,.79,PIEDRA)
	_s(0,h+.01,.095,.85,.138,.72,PIEDRA)
	for lado in [-1,1]:
		for j in 5:
			var a:float=lado*(.5+j)*medio*.2
			var y:=h+2.09-absf(a)*1.95/medio
			_s(a,y,.02,medio*.318,.219,.712,GRIS,0,-lado*atan2(2.02,medio))
			if j%2==0:
				_pieza("shd_mossy_grass_02",tr*Vector3(a,y-.04,.03),.65,.32*j)
		if h>3.9:
			_s(lado*1.63,2.64,.35,.64,1.06,.08,HIERRO)
			for k in [-1,1]:
				_s(lado*1.63+k*.35,2.64,.374,.125,1.17,.23,PIEDRA)
				_s(lado*1.63,2.64+k*.57,.38,.99,.157,.32,CAL)
	_pieza("ss_hangingivy_02",tr*Vector3(-.69,h+1.48,.327),1.6,rota,true)
	_pieza("pn_mountains_fern2",tr*Vector3(.96,.069,.636),.83,x)
	if absf(x)>10.:      # la pared de atrás: desde el rellano de la casa vecina se ve y se llega
		var estado:=rng.state
		_muro(0,-3.76,ancho-.1,h*.8,.6,0,piedra)
		rng.state=estado
	_de_obra=false
	tr=old
	if absf(x)<10.: _tope(x,z-1.9,ancho,4.25)
	else:
		# Las de los lados están muy giradas y se anda junto a su fachada: el tope gira con ellas y son cuatro muros, no un bloque, porque la casa está hueca.
		var giro_casa:=Basis(Vector3.UP,rota)
		for t in [[Vector3(0,0,-.16),ancho,.7],[Vector3(medio-.27,0,-1.9),.62,4.25],[Vector3(.27-medio,0,-1.9),.62,4.25],[Vector3(0,0,-3.76),ancho,.62]]:
			var c:Vector3=giro_casa*t[0]
			_tope(x+c.x,z+c.z,t[1],t[2]).rotation.y=rota

func _costado(lado:int,medio:float,h:float,col:Color):
	var prev:=tr
	tr=tr*Transform3D(Basis(Vector3.UP,lado*PI*.5),Vector3(lado*(medio-.27),0,-2))
	_s(0,h*.4,-.17,4.08,h*.81,.38,SOMBRA)
	var dintel:=minf(h*.76,2.25)
	for signo in [-1,1]:
		_muro(signo*1.225,0,1.65,dintel,.54,0,col)
		_s(signo*.395,dintel-.47,.242,.112,.95,.24,GRIS)
	_muro(0,0,.8,dintel-1.08,.54,0,col)
	_s(0,dintel-.523,.025,.79,1.04,.065,Color(.02,.022,.021))
	_s(0,dintel-1.01,.167,1.04,.178,.59,PIEDRA)
	_s(0,dintel,.091,1.22,.19,.56,PIEDRA)
	_muro(0,0,4.08,.31,.54,0,col,dintel+.09)
	for k in 6:
		var dx:float=-1.75+k*.66
		var altura:=dintel+.39
		if (lado+k)%3!=0:
			_s(dx,altura+.131,.0,.661,.26,.56,col,0,.046*cos(k))
			altura+=.24
		_pieza("shd_mossy_grass_02",tr*Vector3(dx,altura-.035,.13),.71,k)
		if k!=3:
			_pieza("ss_hangingivy_02" if k%2 else "ss_hangingivy_05",tr*Vector3(dx,altura,.363),.97+.52*sin(k),tr.basis.get_euler().y,true)
	tr=prev

func _barrio():
	borde.seed=318
	for lado in [-1,1]:
		_casa(lado*5.25,10.15,3.35 if lado<0 else 2.47,4.53,-lado*.11)
		_casa(-4.9 if lado<0 else 6.66,1.51,4.29,5.4,-lado*.14)
		_casa(lado*13.76,12.85,3.41,4.56,-lado*.53)
		_casa(lado*13.8,5.54,2.91,5.33,-lado*.73)
		var medio:=8.35 if lado<0 else 7.64
		_descarte=sillares.get_script().new()
		_cortes=[Vector2(medio-14.6,medio-11.7),Vector2(medio-8.4,medio-5.9)]      # la z del mundo baja a lo largo del muro
		_muro(lado*10.63,medio,12.13 if lado<0 else 13.55,1.08,.87,PI*.5)
		_cortes=[]
		for j in 8:
			_margen(lado*rng.randf_range(10.65,11.71),j*1.59,1.7)
		for j in 4:
			_margen(lado*3.32,6+j*1.18,1.02)
		for j in 6:
			_flora("piedra_est_musgo_"+str(j%5),lado*(17.+rng.randf_range(1.,4.)+[0.,0.,2.,6.,6.,3.][j]),j*4.-10.,rng.randf_range(5.,10.),-1.4,j)
		_muro(lado*6.9,14.4,6.8,.72,.68)
	_rellanos()
	# Manantial y acequia
	_muro(3.85,16.9,2.89,1.48,.65,PI*.5)
	_s(3.51,.93,16.9,.19,1.54,1.66,GRIS)
	var t:=tr
	tr=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(3.54,0,16.9))
	_arco(0,1.11,0,.72,.24,.46,CAL,0.)
	tr=t
	
	_s(2.84,.17,16.9,.23,.49,1.92,CAL)
	for p in [Vector3(3.116,1.108,16.91),Vector3(2.605,.207,16.43)]:
		var r:=.121 if p.y>1. else .077
		var largo:=.47 if p.y>1. else .203
		taller.tubo(p,p+Vector3.RIGHT*largo,r,r*1.14,Taller.METAL,Taller.FORJA,false)
		taller.tubo(p-Vector3.RIGHT*.02,p+Vector3.RIGHT*.038,r*1.19,r*1.19,Taller.COBRE,Taller.BRONCE,false)
		taller.tubo(p+Vector3.RIGHT*.022,p+Vector3.RIGHT*.029,r,r,Taller.SOMBRA,Taller.FORJA)
		taller.tubo(p+Vector3.RIGHT*largo*.53,p+Vector3.RIGHT*largo*.77,r*1.39,r*1.53,Taller.COBRE,Taller.BRONCE)
	for s in [-1,1]:
		_s(3.24,.17,16.9+s*.91,1,.49,.21,PIEDRA)
	_agua("Pila",Vector3(3.26,.347,16.9),Vector2i(5,11),.167,.279)
	_agua("Acequia",Vector3(3.084,Molino.NIVEL,11.43),Vector2i(7,44),.247,.106)
	_tope(3.51,16.9,1.41,2.2)
	_fin("Viviendas")

## 23/12/2026: el portillo de La ladera: cinco tablas entre los dos postes, con sus travesaños y sus herrajes por las dos caras (la cámara lo ve por detrás).
func _portillo(x:float,z:float):
	for i in 5:
		_s(x+(i-2)*.25,.58+.03*sin(i*2.1),z,.235,1.04,.07,ROBLE)
	for y in [.28,.86]:
		for s in [-1,1]:
			_s(x,y,z+s*.055,1.24,.13,.05,ROBLE)
			_s(x-.4,y,z+s*.086,.42,.06,.02,HIERRO)
	_s(x+.47,.6,z,.07,.2,.22,HIERRO)

## 27/12/2026 (Pablo: el atajo de Las terrazas secas sale a la «fachada de la carcel»): un portillo cierra, a la izquierda de la puerta de la cárcel, el callejón que va al oeste entre la
## fachada y las casas. Se abre desde arriba (gondemunde_obras.gd). No gasta semilla.
const PASO_CARCEL:=Vector3(-3.05,0,-3.45)      ## en diagonal: de frente a la calle, que si no se veía de canto
func _paso_carcel():
	if not incrustado: return
	var estado:=rng.state
	var prev:=tr
	_de_obra=true
	for s in [-1,1]: _poste(PASO_CARCEL.x+s*.62,PASO_CARCEL.z-s*.62,1.85,.42)
	tr=tr*Transform3D(Basis(Vector3.UP,PI*.25),PASO_CARCEL)
	_portillo(0,0)
	tr=prev
	_franja(-4.4,-2.2,-4.1,-2.75,true,false)
	_de_obra=false
	rng.state=estado
	var tope:=_tope(PASO_CARCEL.x,PASO_CARCEL.z,2.6,.3)      # bajo, como los otros portillos: que la cámara no choque con él
	(tope.shape as BoxShape3D).size.y=1.2
	tope.position.y=.1
	tope.rotation.y=PI*.25

## 22/12/2026: el rellano de cada casa de los lados: el murete que lo cierra por fuera y las losas desde la senda hasta la puerta. No gasta semilla.
func _rellanos():
	var estado:=rng.state
	var estado_borde:=borde.state
	_de_obra=true
	for lado in [-1,1]:
		_muro(lado*11.55,16.4,2.8,.86,.68)
		_muro(lado*15.65,16.4,2.,.86,.68)
		for x in [12.95,14.65]: _poste(lado*x,16.4,1.55,.42)
		if lado>0: _franja(13.15,14.45,15.,18.4,false,false)
		else: _franja(-14.45,-13.15,15.,18.4,false,false)
		_portillo(lado*13.8,16.6)
		_muro(lado*16.3,14.9,2.6,.86,.68,PI*.5)
		_muro(lado*16.3,8.5,3.3,.86,.68,PI*.5)
		_muro(lado*10.65,15.4,1.9,.86,.8,PI*.5)
		for f in [Rect2(10.,6.1,3.3,1.9),Rect2(10.,11.7,2.4,1.9),Rect2(12.4,12.9,2.1,1.9)]:
			_franja(lado*f.position.x if lado>0 else -f.end.x,lado*f.end.x if lado>0 else -f.position.x,f.position.y,f.end.y,true,false)
	_muro(10.65,-2.25,4.5,.86,.8,PI*.5)
	_de_obra=false
	rng.state=estado
	borde.state=estado_borde

const Elementos = preload("res://presentacion/elementos/base_elementos.gd")

# El estudio no tiene mapa de Terreno3D. Cada vaso conserva su cota y su
# rejilla local, con el mismo render y el mismo lecho que el río del juego.
func _agua(nombre:String,centro:Vector3,celdas:Vector2i,paso_m:float,profundidad:float):
	var circular:=nombre=="Pozo"
	var canal:=nombre=="Acequia"
	var sim:=AguaSim3D.new()
	var fondo:=centro.y-profundidad
	var tam:=Vector2(celdas)*paso_m
	sim.configurar(celdas.x,celdas.y,1,paso_m,func(_c):return fondo,func(_c):return false)
	var flujo:Dictionary={}
	for y in celdas.y:
		for x in celdas.x:
			var c:=Vector2i(x,y)
			if circular and (Vector2(c)+Vector2(.5,.5)).distance_to(Vector2(celdas)*.5)*paso_m>.92: continue
			# La acequia se ensancha entre las bancadas, manteniendo su orilla oeste.
			if canal and x>=3 and absf(centro.z+(y+.5)*paso_m-tam.y*.5-Molino.EJE.z)>1.11: continue
			sim.llenar_casilla(c,centro.y)
			if canal: flujo[c]=Vector2(0,-Molino.CORRIENTE)
	var agua:=Elementos.crear_agua()
	agua.name=nombre
	# Los bordes son los sillares del recipiente, sin ribera redondeada.
	if "redondear" in agua: agua.redondear=false
	agua.position=Vector3(centro.x-tam.x*.5,0,centro.z-tam.y*.5)
	agua.bajada_lamina=0.
	agua.orilla_mov=.006
	agua.acabado_c=AguaRender3D.ACABADO_C
	if canal: agua.proveedor_flujo=func():return flujo
	var lecho:=MeshInstance3D.new()
	lecho.name="Lecho"+nombre
	if circular:
		var disco:=CylinderMesh.new()
		disco.top_radius=.95
		disco.bottom_radius=.95
		disco.height=.012
		lecho.mesh=disco
	else:
		var plano_fondo:=PlaneMesh.new()
		plano_fondo.size=tam-Vector2.ONE*paso_m
		lecho.mesh=plano_fondo
	lecho.position=Vector3(centro.x,fondo+.002,centro.z)
	var material:=LechoRio3D.crear_material()
	lecho.material_override=material
	add_child(lecho)
	add_child(agua)
	agua.enlazar_lecho(material)
	agua.enlazar(sim)
	agua.ajustar("c_hay_sol",1.)

func _manantial():
	var gotas:=Elementos.crear_gotas()
	gotas.name="Surtidor"
	gotas.camara=get_viewport().get_camera_3d() if incrustado else cam
	add_child(gotas)
	gotas.chorro_fisico(Vector3(3.116,1.108,16.91),Vector3.LEFT,.15,.76,.072,-1.,1.28,false)
	gotas.chorro_fisico(Vector3(2.605,.207,16.43),Vector3.LEFT,.094,.155,.05,-1.,.51,false)

func _hedra():
	# La montaña utiliza su propia semilla. Conservar la distribución aprobada
	# del resto de recintos aunque cambie la cantidad de hiedra.
	var torre:=Hedra.new()
	var anterior:=tr
	tr=torre.SITIO
	torre.montar(self)
	tr=anterior
	rng.state=-6221070409821085755

func _penal():
	for lado in [-1,1]:
		if lado<0: tr=Transform3D(Basis.IDENTITY.scaled(Vector3(.81,1,1)),Vector3(-.29,0,0))
		_muro(lado*6.05,-5,9.,7.53,1.08,0,GRIS)
		_tope(-5.15 if lado<0 else 6.,-5,7.6 if lado<0 else 9.3,1.14)
		_poste(lado*1.72,-4.55,4.,.54)
		_poste(lado*9.74,-4.55,7.56,.64)
		_s(lado*6.,7.55,-5,9.39,.33,1.47,CAL)
		for j in 4:
			var x:float=lado*(3.14+j*1.82)
			for y in [2.,5.46]:
				_s(x,y,-4.429,.86,1.68,.09,HIERRO)
				for s in [-1,1]:
					_s(x+s*.49,y,-4.36,.15,1.85,.29,PIEDRA)
					_s(x,y+s*.907,-4.28,1.23,.19,.44,CAL)
					_s(x+s*.145,y,-4.32,.05,1.67,.065,HIERRO)
			_verde(x,7.74,-4.56)
		tr=Transform3D.IDENTITY
		_margen(3.*lado,-3.96,1.86)
		_pieza("pn_meadows_oak4",Vector3(-6.73 if lado<0 else 8.,-.18,-3.21),7.65,lado)
	_paso_carcel()
	_fin("Alas")
	_arco(0,3.54,-4.79,1.42,.39,1.79,CAL)
	_arco(0,3.54,-4.47,1.81,.16,1.35,PIEDRA)
	_muro(0,-5,3.19,2.1,1.1,0,GRIS,5.48)
	_s(0,7.56,-5,3.87,.38,1.75,CAL)
	_verde(.7,7.65,-4.46)
	_fin("Carcel")
	for lado in [-1,1]:
		if incrustado and lado==1:
			# 21/12/2026: el tope del lado este se parte en la puerta de la quinta celda (la única que se puede entrar): z = -17,13 y -15,51.
			_tope(2.88,-19.045,.69,3.83)
			_tope(2.88,-10.275,.69,10.47)
		else:
			_tope(lado*2.88,-13,.69,15.92)
		for j in 5:
			var z:float=-6.93-j*3.13
			var prev:=tr
			tr=Transform3D(Basis(Vector3.UP,-lado*PI*.5),Vector3(lado*2.94,0,z))
			if incrustado and lado==1 and j==CELDA_QUINTA:
				_puerta_celda_abierta()
			else:
				_muro(0,0,3.13,4.24,.42,0,SOMBRA)
				_puerta_celda(j==2 and lado<0)
			_muro(-1.178,0,.77,6.6,.59)
			_muro(1.178,0,.77,6.6,.59)
			_s(0,4.07,0,3.2,.23,.95,CAL)
			_muro(0,0,1.64,.73,.47,0,PIEDRA,6.)
			_muro(0,0,3.11,.47,.47,0,GRIS,6.62)
			for k in 6:
				_s(k*.24-.6,5.07,0,.046,1.95,.067,HIERRO)
			tr=prev
			_poste(lado*2.43,z+1.51,3.54,.46)
			if j in [1,3]:

				_s(lado*2.31,1.76,z+1.27,.14,.81,.145,ROBLE,0,lado*.37)
				taller.farol(Vector3(lado*2.15,2.21,z+1.27))
		for j in 6:
			_s(lado*rng.randf_range(1.86,2.31),.08,-7.3-j*2.24,.44,.28,.32,GRIS,j,.11)
	_fin("Celdas")
	if incrustado:
		var estado_celda:=rng.state
		_celda_quinta()
		rng.state=estado_celda
	for j in 5:
		var z:float=-5.43-j*3.13
		_arco(0,3.48,z,2.21,.36,.48,PIEDRA)
		_arco(0,3.48,z-1.56,2.53,.36,3.18,GRIS)
		_s(0,6.94,z-1.6,1.39,.31,3.31,GRIS)
		_fin("Boveda"+str(j))


func _puerta_celda(sello:bool):
	_arco(0,2.12,.39,.75,.22,.46)
	for lado in [-1,1]:
		_s(lado*.82,1.,.38,.21,2.11,.45,PIEDRA)
	for i in 8:
		var x:float=(i-3.5)*.177
		var h:=2.17+sqrt(.76*.76-x*x)
		taller.pieza(tr*Transform3D(Basis.IDENTITY,Vector3(x,h*.5,.249)),Vector3(.174,h,.115),ROBLE*rng.randf_range(.69,1.19),Taller.ROBLE,rng)
	for y in [.27,1.05,2.07]:
		_s(0,y,.334,1.47,.117,.086,HIERRO)
		for i in 6: taller.perno(tr,Vector3(i*.244-.62,y,.376),.036)
		taller.tubo(tr*Vector3(-.687,y-.096,.395),tr*Vector3(-.687,y+.096,.395),.039,.039,Taller.METAL,Taller.FORJA)
	taller.mirilla(tr)
	_s(.47,.99,.406,.33,.22,.095,HIERRO)
	if not sello: taller.cerrojo(tr)
	if sello:
		for s in [-1,1]:
			_s(0,1.27,.48,2.42,.163,.078,HIERRO,0,s*.81)
		_s(0,1.27,.562,.47,.47,.107,LATON,0,.785)
		taller.barra(tr,Vector3(0,1.27,.628),Vector3(.315,.315,.044),HIERRO,Taller.FORJA,.785)
		taller.marca(tr,Vector3(0,1.27,.652),.47)

## 21/12/2026 (ruta hasta el pantano, bloque 2): la quinta celda se puede entrar. Es la 4.ª puerta del lado este (z = -16,32), la que cae en el centro de una casilla del
## mapa (fila 8). Dentro, la trampilla que baja a la prisión (22/12: el agua ya no se gana aquí, sino en Monte Sumicio); la reja de la puerta la pone el mapa (pieza `rj_celda`). Solo en modo `incrustado`: el estudio suelto no cambia.
const CELDA_QUINTA:=3
const CELDA_Z:=-16.32        ## z de la puerta de la quinta celda
const CELDA_X0:=3.3          ## cara interior del muro de la cárcel, hacia el este
const CELDA_X1:=10.05        ## cara interior del muro del fondo (22/12: una casilla más al este: la trampilla de la prisión va delante del cofre)

## La puerta abierta: arco, jambas y dintel, sin barrotes ni panel. Lo que dibujaría la puerta cerrada se dibuja igualmente, 40 m bajo el suelo, para que el
## estado de la semilla al acabar sea el mismo que con la puerta de siempre (el resto de la cárcel y el patio no se barajan).
func _puerta_celda_abierta():
	var estado:=rng.state
	var marco:=tr
	tr=Transform3D(Basis.IDENTITY,Vector3(0,-40,0))*marco
	_muro(0,0,3.13,4.24,.42,0,SOMBRA)
	_puerta_celda(false)
	tr=marco
	var final:=rng.state
	rng.state=estado
	_arco(0,2.12,.39,.75,.22,.46,PIEDRA)
	for lado in [-1,1]:
		_s(lado*.82,1.,.38,.21,2.11,.45,PIEDRA)
	_muro(0,0,3.13,1.69,.42,0,SOMBRA,2.55)
	rng.state=final

## El cuarto de la quinta celda: suelo de losa, tres muros (el sur, aparte, para poder esconderlo) y poco más. Los topes son la colisión.
func _celda_quinta():
	var zc:=CELDA_Z
	var largo:=CELDA_X1-CELDA_X0
	var xc:=(CELDA_X0+CELDA_X1)*.5
	_s(xc,-.07,zc,largo+.6,.2,2.9,PIEDRA*.82,0,.004)
	_muro(xc,zc-1.55,largo+.6,3.4,.5,0,GRIS)
	_muro(CELDA_X1+.25,zc+1.5,3.6+.9+3.,7.,.5,PI*.5,GRIS)     # 21/12: tan alto como el muro del patio y alargado hacia la cámara, para que ni por encima ni por el extremo se vea el césped ni el árbol de fuera
	_s(CELDA_X0+.55,.07,zc+.5,.9,.14,.7,Color(.4,.31,.12),.3)           # paja del jergón
	_s(CELDA_X0+1.15,.05,zc+.2,.6,.1,.5,Color(.36,.28,.11),-.5)
	# 22/12/2026: la trampilla abierta que baja a la Prisión Moura (casilla 11,8 del mapa): hueco negro con marco, escala de mano y la tapa de roble apoyada en el muro del norte.
	var xt:=4.75
	_s(xt,.04,zc,1.06,.02,1.06,Color(.008,.008,.007))
	for lado in [-1,1]:
		_s(xt+lado*.62,.07,zc,.2,.16,1.44,CAL*.8)
		_s(xt,.07,zc+lado*.62,1.44,.16,.2,CAL*.8)
		_s(xt+lado*.24,.2,zc-.42,.07,.62,.07,ROBLE)
	for k in 2:
		_s(xt,.12+k*.26,zc-.42,.5,.05,.05,ROBLE)
	_s(xt,.62,zc-1.17,1.12,1.16,.09,ROBLE)
	_s(xt,.36,zc-1.11,1.0,.09,.05,HIERRO)
	_s(xt,.9,zc-1.11,1.0,.09,.05,HIERRO)
	for k in 2:
		_s(CELDA_X1-.12,1.15+k*.55,zc-.45+k*.9,.14,.14,.14,HIERRO)       # argollas de los grilletes
		_s(CELDA_X1-.26,.75+k*.5,zc-.45+k*.9,.1,.8,.08,HIERRO,0,.2)
	_fin("CeldaQuinta")
	_muro(xc,zc+1.55,largo+.6,3.4,.5,0,GRIS)
	_fin("CeldaFrente")
	_tope(xc,zc-1.55,largo+.6,.5)
	_tope(CELDA_X1+.25,zc,.5,3.6)
	# El muro del sur (el de la cámara) solo choca hasta la rodilla: el rayo anti-pared de la cámara sale de la cabeza hacia arriba y atrás, y un tope alto la pegaría a la jugadora.
	var tope_sur:=_tope(xc,zc+1.55,largo+.6,.5)
	(tope_sur.shape as BoxShape3D).size.y=1.2
	tope_sur.position.y=.1
	_luz(Vector3(xc-.6,1.9,zc),"ff9a4a",1.0,5.)

func _anillo(a:float,r:float,h:float,alto:float,fondo:float,c:Color):
	var marco:=Transform3D(Basis(Vector3.UP,a),Vector3(sin(a)*r,h,-28+cos(a)*r))
	sillares.labrar(marco,Vector3(TAU*r/22.+.002,alto,fondo),c,rng,r)

func _patio():
	for lado in [-1,1]:
		_muro(lado*4.48,-21,5.,6.9,.86)
		_tope(lado*4.48,-21,5.2,.9)
		for j in 4:
			var z:float=-22.9-j*3.49
			_poste(lado*6.27,z+1.63,3.18,.71)
			var old:=tr
			tr=Transform3D(Basis(Vector3.UP,-lado*PI*.5),Vector3(lado*6.32,0,z))
			_arco(0,3.,0,1.51,.34,.85)
			_muro(0,0,3.5,2.24,.92,0,GRIS,5.05)
			tr=old
			_verde(lado*6.16,6.86,z,-lado*PI*.5)
			_margen(lado*5.73,z,1.65)
		_muro(lado*7.26,-28,14.,7.,.71,PI*.5,SOMBRA)
		_tope(lado*6.41,-28,.91,14.)
		_muro(lado*4.48,-35,5.63,7.35,1.12)
		_poste(lado*1.8,-34.64,4.,.7)
		_verde(lado*2.57,7.4,-34.64)
		_margen(lado*2.5,-33.5,1.74)
		_pieza("pn_meadows_birch3" if lado<0 else "pn_meadows_oak4",Vector3(lado*5.19,-.21,-32.91),5.41 if lado<0 else 4.77,lado)
		for j in 4:
			var pie:=Vector3(lado*(5.14+.37*cos(j*2.)),.015,-33.06+.58*sin(j*1.7))
			_pieza("pn_mountains_fern2",pie,.93+.19*cos(j),j)
			_pieza("shd_mossy_grass_02",pie,.86,j)
	_arco(0,3.65,-35,1.48,.46,1.98)
	_muro(0,-35,3.47,1.84,.93,0,PIEDRA,5.55)
	# Umbral clausurado de la Mourindade
	# 21/12/2026 (incrustado): la clausura va en dos secciones aparte (la plancha de hierro del fondo y el portón de roble de delante) para que la reja de la ruta se vea: el roble se oculta siempre y el hierro al abrirse el umbral (escenas/gondemunde_obras.gd). El dibujo y el azar son los mismos.
	if incrustado: _fin("Claustro0")
	_s(0,2.95,-35.59,3.74,5.94,.39,HIERRO)
	if incrustado: _fin("UmbralHierro")
	for i in 11:
		taller.pieza(Transform3D(Basis.IDENTITY,Vector3((i-5)*.287,2.22,-34.464)),Vector3(.281,4.51,.16),Color(.067,.043,.027),Taller.ROBLE,rng)
	for y in [.42,3.83]:
		taller.barra(tr,Vector3(0,y,-34.35),Vector3(3.14,.132,.084),HIERRO,Taller.FORJA)
		for i in 9: taller.perno(tr,Vector3((i-4)*.337,y,-34.301),.041)
	for s in [-1,1]:
		_s(0,2.06,-34.23,4.59,.195,.16,HIERRO,0,s*.78)
		for h in [-1,1]:
			_s(s*1.52,2.06+h*1.52,-34.14,.24,.24,.158,LATON,0,.785)
	_s(0,2.06,-34.11,.87,.87,.19,LATON,0,.785)
	_s(0,2.06,-33.99,.53,.53,.094,HIERRO,0,.785)
	taller.marca(tr,Vector3(0,2.06,-33.936),.87)
	if incrustado:
		_fin("UmbralRoble")
		# 21/12/2026: el umbral de la Mourindade se abre (reja de tres casillas en el mapa, cols 8-10): el tope deja libre ese hueco de 6,9 m.
		_tope(-5.225,-34.53,3.55,1.29)
		_tope(5.225,-34.53,3.55,1.29)
	else:
		_tope(0,-34.53,14,1.29)
	for i in 22:
		var a:=TAU*i/22.
		for j in 3:
			var b:=a+float(j%2)*.14
			_anillo(b,1.01,.165+j*.31,.312,.33,PIEDRA)
		_anillo(a,1.01,.993,.147,.45,CAL)
		_anillo(a,1.82,-.047,.193,1.06,PIEDRA)
		for k in 12:
			var t:=k*.81
			var p:=Basis(Vector3.UP,a)*Vector3(.013*k*cos(t),.054,1.88+.013*k*sin(t))
			_s(p.x,p.y,-28+p.z,.036,.012,.02,GRIS,a-t)
	for j in 22:
		var ang:=TAU*j/22.
		if cos(ang*3.+.84)<-.16: continue
		var d:=Vector3(sin(ang),0,cos(ang))
		_pieza("shd_mossy_grass_02",Vector3(0,.037,-28)+d*1.25,.39+.098*sin(j*4.),ang)
		if j%4==0:_pieza("shd_fern_01",Vector3(0,.038,-28)+d*1.21,.43,ang)
	_agua("Pozo",Vector3(0,.42,-28),Vector2i(15,15),.13,.45)
	# 21/12: el brocal solo choca hasta 1,1 u (su altura): con el tope entero (hasta 2,5) el rayo anti-pared de la cámara, que sale de la cabeza de la jugadora
	# hacia arriba y atrás, daba contra él al estar al norte del pozo y la pegaba a la jugadora.
	var tope_pozo:=_tope(0,-28,2.29,2.29)
	(tope_pozo.shape as BoxShape3D).size.y=1.6
	tope_pozo.position.y=.3
	_pieza("pn_meadows_oak3",Vector3(3.12,-.14,-29.47),2.22,1.)
	_tope(3.12,-29.47,.59,.56)
	for j in 6:
		var sitio:=Vector3(3.12+.48*cos(j*2.4),.041,-29.47+.48*sin(j*2.4))
		_pieza("shd_fern_01" if j%2 else "pn_mountains_fern2",sitio,.61+.22*cos(j),j*1.3)
		if j%2: _pieza("shd_flower_white_02",sitio,.38,j)
	for j in 5:
		_margen(3.06+sin(j)*.67,-29.42+cos(j)*.53,.65)

	_fin("Claustro")
	_arco(0,3.64,-21,1.92,.47,1.14)
	for lado in [-1,1]:
		_s(lado*1.63,5.63,-21,1.71,1.99,.78,GRIS)
	_s(0,6.11,-21,2.41,.63,.94,PIEDRA)
	# Trasdós de la salida al patio y tragaluz enrejado.
	_s(0,4.81,-21,2.02,.41,.83,GRIS)
	_s(0,5.04,-21,1.91,.16,1.05,CAL)
	for i in 7:
		_s((i-3)*.233,5.46,-21,.064,.85,.063,HIERRO)
	_s(0,5.49,-21,1.72,.067,.07,HIERRO)
	_muro(0,-21,4.4,1.04,.81,0,GRIS,6.02)
	_fin("ArcoPatio")

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_TAB:
		plano=not plano
		vista=false
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_V:
		vista=not vista

func _physics_process(dt:float):
	if not manual:return
	var x:=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var z:=int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var direccion:=Vector3(x,0,z)
	paso(direccion.rotated(Vector3.UP,Hedra.GIRO*Hedra.peso(mid.position)),dt)

func paso(d:Vector3,dt:float):
	if andar!=(d.length()>.01): _animar(not andar)
	mid.velocity=d.normalized()*3.43
	mid.move_and_slide()
	mid.position.y=Hedra.cota(mid.position)
	elfa.mirar(d,dt)
	var p:=mid.position
	abierto=move_toward(abierto,1. if p.z<28.36 else 0.,dt*.53)
	for i in 2:
		mecanismos[i].mover(abierto)
		puerta[i].rotation.y=(1. if i==0 else -1.)*smoothstep(.508,1.,abierto)*1.49
	cierre.disabled=abierto>.69
	audio_sello.seguir(self,abierto,cierre.position*Vector3(1,0,1))
	_seguir()

func _seguir():
	var p:=mid.position
	var interior:=smoothstep(4.,8.,-p.z)*(1.-smoothstep(19.,23.,-p.z))
	var subida:=Hedra.peso(p)
	luz_recorrido.seguir(p,interior*(1.-subida))
	if subida>0.:
		var alto:=7.36 if plano else (1.84 if vista else 3.26)
		var fondo:=.82 if plano else (2.79 if vista else 4.12)
		var eje:=Hedra.RAMPA.basis.z
		cam.position=p+Vector3.UP*lerpf(7.36,alto,subida)+eje*lerpf(.82,fondo,subida)
		cam.fov=60.+subida*6.
		cam.look_at(p+Vector3.UP*lerpf(.72,2.38 if vista else 1.48,subida)-eje*lerpf(.52,1.93,subida))
		_visibilidad()
		return
	var h:=lerpf(3.25,4.52,interior)
	var d:=lerpf(5.36,4.01,interior)
	cam.fov=58
	if vista:
		# La cámara baja sigue a Mid. En el cruce oriental desplaza el punto
		# de vista hacia la calzada para mirar entre los dos hastiales.
		var calle:=smoothstep(-1.,4.,p.z)*(1.-smoothstep(20.,23.,p.z))
		var este:=smoothstep(1.8,8.7,p.x)*calle
		var esquina:=smoothstep(2.4,6.4,absf(p.x))*calle
		var alzado:=calle*(1.-smoothstep(8.,16.,p.z))
		var altura:=1.66-.08*calle+.26*esquina
		cam.position=p+Vector3(este*.76,altura,3.34+calle*.39)
		cam.fov=58.+calle*10.+alzado*6.
		var giro:=smoothstep(1.7,3.4,absf(p.x))*(1.-smoothstep(6.6,8.8,p.z))*smoothstep(1.,2.8,p.z)
		cam.position=cam.position.lerp(p+Vector3(0,7.36,.82),giro)
		cam.look_at(p+Vector3(-.84*calle-este*2.67,2.33+.18*calle+.27*alzado,-3.15).lerp(Vector3(0,.72,-.52),giro))
		_visibilidad()
		return
	var lateral:=smoothstep(1.58,3.44,absf(p.x))*smoothstep(1.,3.,p.z)*(1.-smoothstep(13.,16.,p.z))
	cam.position=p+Vector3(0,8.35 if plano else lerpf(h,7.36,lateral),lerpf(5.3 if plano else d,.82,lateral))
	var patio:=smoothstep(25.5,28.,-p.z)
	cam.position.y+=4.5*patio
	cam.position.z-=3.52*patio
	var umbral:=smoothstep(24.4,28.,p.z) if not plano else 0.
	cam.look_at(p+Vector3(0,.72+1.23*umbral,lerpf(-1.47 if plano else -2.35,-.52,lateral)))
	if not plano:
		# La cámara baja al salir al tramo recto. Recupera altura antes del cruce.
		var llegada:=smoothstep(11.6,15.2,p.z)*(1.-smoothstep(19.2,22.2,p.z))*(1.-smoothstep(1.22,2.68,absf(p.x)))
		if llegada>0.:
			cam.fov+=10.*llegada
			cam.position=cam.position.lerp(p+Vector3(0,1.85,4.7),llegada)
			cam.look_at(p+Vector3(0,.72,-2.35).lerp(Vector3(-.92,2.55,-3.25),llegada))
	_visibilidad()

func _visibilidad():
	var z:=cam.position.z
	# Mantener el arco en pantalla hasta que la cámara cruce el umbral.
	var frontal:=z>22.08 and (absf(cam.position.x)<1.64 or mid.position.z>23.75) and (cam.position.y<4.2 or mid.position.z>23.75)
	secciones.Portada.visible=frontal
	for hoja in puerta: hoja.visible=frontal
	_corte(secciones.Carcel,mid.position.z> -4.18)
	for i in 5: _corte(secciones["Boveda"+str(i)],vista or z> -5.43-i*3.13+4.57)
	_corte(secciones.ArcoPatio,mid.position.z> -20.1)

func _corte(m:MeshInstance3D,mostrar:bool):
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mostrar else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func _hierba(x:float,z:float,y:float,h:float):
	for j in 9:
		var col:=Color(.048,.094,.018).lerp(Color(.31,.398,.082),rng.randf())
		var a:=rng.randf()*TAU
		var b:=Vector3(cos(a),0,sin(a))
		var p:=Vector3(x,y,z)+b*rng.randf_range(.01,.19)
		var lado:=b.cross(Vector3.UP)*rng.randf_range(.016,.039)
		var alto:=rng.randf_range(.44,1.15)*h
		var arriba:=Vector3.UP*alto
		var punta:=p+arriba+b*.48*alto
		var mitad:=p+arriba*.69+b*.19*alto
		_cara(p-lado,p+lado,mitad+lado*.62,mitad-lado*.62,col)
		_cara(mitad-lado*.62,mitad+lado*.62,punta,punta,col*1.21)

func _acabado():
	rng.seed=121
	for n in 880:
		var x:=rng.randf_range(2.31,5.51)*(-1 if n%2 else 1)
		var z:=rng.randf_range(-4.,33.)
		if z>2.66 and z<5.13 or z>10.9 and z<13.07: continue
		if x>2.33 and x<3.86 and z<18 and z>6:continue
		_hierba(x,z,-.064,rng.randf_range(.21,.62))
	for i in 300:
		var a:=rng.randf()*TAU
		var x:=cos(a)*rng.randf_range(4.44,6.6)
		var z:=-28.+sin(a)*rng.randf_range(4.75,7.)
		if absf(x)>2.02: _hierba(x,z,.016,rng.randf_range(.15,.55))
	for i in 590:
		var x:=rng.randf_range(1.11,2.41)*(-1 if i%2 else 1)
		var z:=rng.randf_range(-4.,31.)
		var p:=Vector3(x,.049,z)
		var color:=Color(.355,.188,.034).lerp(Color(.209,.267,.045),rng.randf())
		var a:=x*18.+z*3.
		var e:=Vector3(cos(a),0,sin(a))*(.046+.027*cos(x*9.))
		_folio(p,e,e.cross(Vector3.UP)*.49,Vector3.UP*.012,color)
	# El rotor comparte cauce con la fuente. Las chumaceras quedan en el barrio.
	var rueda:=Molino.new()
	add_child(rueda)
	rueda.montar(rng)
	taller.bancada(Molino.EJE)
	for x in [2.977,3.823]:
		_s(x,-.018,14.9,.235,.259,.94,GRIS)
	for j in 6:
		_s(3.967,.003,13.96+.38*j,.226,.34,.378,GRIS)
	for z in [13.79,16.01]:
		_s(3.44,.0,z,.97,.22,.21,GRIS)
	for j in range(2,5):
		_pieza("pn_mountains_fern1",Vector3(3.24+.15*sin(j),.02,15.78+.22*j),.65+.24*cos(j),j)
	_tope(3.42,14.9,.77,1.97)
	# Raíces de Giamonios y derrumbes.
	taller.raices(Vector3(3.12,.044,-29.47),.92,Color(.14,.075,.034))
	taller.raices(Vector3(5.19,.042,-32.91),1.18,Color(.131,.074,.032))
	taller.raices(Vector3(-5.19,.042,-32.91),.86,Color(.227,.178,.113))
	for lado in [-1,1]:
		for j in 22:
			var z:=rng.randf_range(5.1,10.51)
			_s(lado*rng.randf_range(2.92,3.49),.04,z,rng.randf_range(.22,.55),rng.randf_range(.21,.58),.41,PIEDRA,j,j*.14)
		for j in 15:
			_verde(lado*rng.randf_range(2.2,9.12),rng.randf_range(4.,7.53),-4.74)
			_verde(lado*rng.randf_range(1.72,6.4),rng.randf_range(3.,7.49),-34.69)
		for j in 6:
			_verde(lado*6.19,rng.randf_range(2.74,5.3),-21.-j*2.,-lado*PI*.5)



# El tamaño de referencia es la dimensión mayor. La escala uniforme conserva la
# talla de cada pieza. Solo se instancian adornos sin colisión de las bibliotecas.
var muestras:Dictionary={}
var tintes:Dictionary={}
var borde:=RandomNumberGenerator.new()

func _pieza(id:String,p:Vector3,tam:float,a:=0.,colgar:=false,reservar_paso:=true):
	if not _de_obra and not colgar and _en_paso(p,minf(tam*.5,1.9) if "cliff" in id else minf(tam*.3,1.)): return
	if not muestras.has(id):
		var pack:String={"pn":"pure_nature","ss":"stylescape","shd":"stylescape_hd"}[id.get_slice("_",0)]
		muestras[id]=load("res://arte/"+pack+"/piezas/"+id+".tscn")
	var modelo:Node3D=muestras[id].instantiate()
	var caja:AABB=modelo.get_meta("caja")
	# Tintes locales, sin editar los materiales compartidos con el resto de biomas.
	if "deadleaves" in id or "mountains_cliff" in id or "mossyrock" in id:
		for m in modelo.find_children("*","MeshInstance3D",true,false):
			var base=m.get_active_material(0)
			if not base is ShaderMaterial: continue
			if not tintes.has(base):
				var copia:=base.duplicate() as ShaderMaterial
				if "deadleaves" in id:
					copia.set_shader_parameter("tinte",Vector3(.34,.54,.32))
				elif "mossyrock" in id:
					copia.set_shader_parameter("tinte",Vector3(.83,.78,.62))
					copia.set_shader_parameter("capa_tinte",Vector3(.83,.56,.45))
					copia.set_shader_parameter("capa_dureza",7.)
					copia.set_shader_parameter("capa_sesgo",-4.1)
				else:
					copia.set_shader_parameter("tinte",Vector3(.68,.62,.47))
					copia.set_shader_parameter("capa_tinte",Vector3(.79,.73,.47))
				tintes[base]=copia
			m.set_surface_override_material(0,tintes[base])
	if id.begins_with("pn_meadows_oak") and p.z< -26. and p.y<1.:
		# Paleta de sotobosque solo para los robles del patio.
		for parte in modelo.find_children("*","MeshInstance3D",true,false):
			for i in parte.mesh.get_surface_count():
				var base=parte.get_active_material(i)
				if base is ShaderMaterial and base.get_shader_parameter("es_hoja")==true:
					var hojas:=base.duplicate() as ShaderMaterial
					hojas.set_shader_parameter("color_abajo",Vector3(.037,.081,.034))
					hojas.set_shader_parameter("color_arriba",Vector3(.16,.174,.046))
					hojas.set_shader_parameter("brillo_hojas",.77)
					parte.set_surface_override_material(i,hojas)
	if (id.begins_with("pn_meadows_oak") or id.begins_with("pn_meadows_birch")) and p.y<1.:
		for parte in modelo.find_children("*","MeshInstance3D",true,false):
			for i in parte.mesh.get_surface_count():
				var base=parte.get_active_material(i)
				if base is ShaderMaterial and base.shader.resource_path.ends_with("bk_capas.gdshader"):
					var tronco:=base.duplicate() as ShaderMaterial
					tronco.set_shader_parameter("tinte",Vector3(.77,.71,.62) if "oak" in id else Vector3(.71,.63,.48))
					tronco.set_shader_parameter("capa_tinte",Vector3(.52,.38,.28))
					tronco.set_shader_parameter("capa_alto",.028)
					tronco.set_shader_parameter("capa_transicion",.54)
					tronco.set_shader_parameter("fuerza_normal",.54)
					parte.set_surface_override_material(i,tronco)
	var centro:=caja.get_center()
	centro.y=caja.end.y if colgar else caja.position.y
	modelo.basis=Basis(Vector3.UP,a).scaled(Vector3.ONE*tam/caja.size[caja.size.max_axis_index()])
	modelo.position=p-modelo.basis*centro
	if reservar_paso: Hedra.apartar(modelo,caja)
	# Las rocas de la subida deben quedar detrás de las arcadas del patio.
	if ("cliff" in id or "mossyrock" in id) and tam>3. and p.x<0.:
		var limites:=modelo.transform*caja
		if limites.position.z< -21. and limites.end.z> -35. and limites.position.y<7.:
			modelo.position.x-=maxf(0.,limites.end.x+6.85)
	add_child(modelo)

func _mata(x:float,z:float,tam:float,y:=-.045):
	var p:=Vector3(x,y,z)
	var a:=borde.randf()*TAU
	_pieza("pn_fantasyforest_mossyrock_"+str(borde.randi_range(1,5)),p-Vector3.UP*.1*tam,tam,a)
	for i in 4:
		var sitio:=p+Vector3(cos(a+i*1.6),0,sin(a+i*1.6))*tam*.41
		var id:String=["pn_mountains_fern1","pn_mountains_fern2","shd_mossy_grass_02","shd_grassforest_03"][i]
		_pieza(id,sitio,borde.randf_range(.41,.84)*tam,a+i)
	if borde.randf()<.33:
		_pieza("shd_flower_pink_02",p+Vector3(.28,.04,.22),tam*.44,a)

func _ladera():
	borde.seed=6713
	for lado in [-1,1]:
		# La cresta próxima queda detrás del hastial y entre las dos calles.
		var x:float=lado*5.31
		_pieza("pn_meadows_oak3",Vector3(x+.09*lado,.82,8.05),5.87 if lado<0 else 5.64,1.49*lado)
		for j in 5:
			var lejano:float=lado*(13.+j*4.37)
			_pieza("pn_mountains_cliff3",Vector3(lejano,-2.4,-41.+j*1.15),19.+5.*cos(j*4.+lado),j*.64)
			_pieza("pn_meadows_oak2",Vector3(lejano,4.62,-26.),12.1,j*1.53)
		for j in 9:
			var dx:float=x+lado*(1.59*sin(j*1.94))
			var z:=7.37+.97*cos(j*2.7)
			_pieza("pn_mountains_bush"+str(j%3+1),Vector3(dx,2.4+.62*sin(j*1.63),z),2.29,j)
			_pieza("pn_mountains_bush1",Vector3(lado*(4.41+j*.54),3.7,-.29),2.56,j)
		for j in 6:
			var z:=6.03+j*.703
			var base:=Vector3(3.26*lado,.01,z)
			_pieza("pn_fantasyforest_mossyrock_5",base-Vector3.UP*.13,1.62,j)
			_pieza("pn_mountains_bush1",base+Vector3.UP*.18,1.17,j*1.53)
			_pieza("shd_flower_white_02",base+Vector3(0,.27,.11),.68,j*.72)
			_pieza("pn_mountains_bush2",Vector3(7.21*lado,.08,z),1.26,j)
			_pieza("shd_mossy_grass_02",Vector3(7.72*lado,0,z),.87,j)

		_pieza("pn_mountains_cliff4" if lado<0 else "pn_mountains_cliff7",Vector3(x,-.75,7.44),7.21 if lado<0 else 5.34,.1*lado)
		_pieza("shd_cliff_03",Vector3(x,-.58,7.12),4.79,.16)
		_pieza("pn_mountains_cliff5",Vector3(lado*6.37,-1.,-.66),6.34,-.13)
		# 23/12: a la altura de las casas de los lados el peñasco se aparta, que tapaba la fachada de la forja y media puerta del aljibero.
		for j in 5:
			var z:=j*5.76-6.
			_pieza("pn_mountains_cliff"+str([3,5,6,3,7][j]),Vector3(lado*(18.7+sin(j*3.1)+[0.,1.5,5.4,2.,0.][j]), -1.35,z),borde.randf_range(10.2,14.4),lado*.09)
			_pieza("pn_meadows_oak"+str(j+1),Vector3(lado*14.09,-.36,z),borde.randf_range(6.4,8.2),j)
		for j in 13:
			var z:=.4+j*1.12
			_pieza("shd_cliff_01",Vector3(12.1*lado,-.37,z),borde.randf_range(2.4,3.8),j*.74)
			_mata(lado*10.36,z,borde.randf_range(.73,1.42))
		for j in 22:
			var z:=borde.randf_range(5.62,10.43)
			var dx:float=lado*(3.28 if j%2 else 7.3)
			_mata(dx,z,borde.randf_range(.58,1.13),.04)
		for j in 16:
			var z:=borde.randf_range(14.03,32.4)
			if lado>0 and z<18.8:continue
			_mata(lado*borde.randf_range(2.98,4.14),z,borde.randf_range(.84,1.67))
		for j in 8:
			var z:=borde.randf_range(5.61,10.52)
			_pieza("ss_hangingivy_02",Vector3(lado*3.07,borde.randf_range(1.46,2.77),z),borde.randf_range(1.19,2.16),-lado*PI*.5,true)
		for i in 3:
			_pieza("pn_meadows_birch"+str(i+1),Vector3(lado*5.71,-.34,19.46+i*5.94),7.42+i,.53*i)
	# El agua corta la tierra y forma una orilla baja.
	for j in 24:
		var z:=6.38+j*.39
		if absf(z-Molino.EJE.z)<1.02: continue
		var tam:=.47+.13*sin(j*3.6)
		_pieza("pn_fantasyforest_mossyrock_"+str(3+j%3),Vector3(2.97+.052*cos(j),-.14*tam,z),tam,j*1.83)
		if j%2==0 and absf(z-14.9)>.75: _pieza("pn_mountains_grass2",Vector3(2.89,0,z),.64,j)
	for j in 7:
		_mata(3.94+absf(sin(j))*.42,18.42+j*.36,borde.randf_range(.76,1.16))
	_pieza("ss_hangingivy_01",Vector3(3.33,2.04,17.16),1.01,-PI*.5,true)
	for j in 4:
		_pieza("pn_fantasyforest_mossyrock_"+str(1+j%4),Vector3(3.62,-.143,13.43+j*.34),.62,j)

func _calzada():
	# Hiladas variables de losas y juntas de tierra. Las dos sendas laterales
	# comparten el mismo perfil que el camino de carros, con piezas menores.
	borde.seed=112
	var antes:=rng.state
	_franja(-2.04,2.04,-5.,34.,false,true)
	for lado in [-1,1]:
		var a:=2.04 if lado==1 else -10.
		for z in [3.,11.]:
			_franja(a,a+7.96,z,z+2.,true,false)
		_franja(8. if lado==1 else -10.,10. if lado==1 else -8.,5.,11.,false,false)
		for i in 33:
			var z:=i*.96-1.56
			if (z>2.65 and z<5.4) or (z>10.62 and z<13.42) or absf(z-23.)<1.6: continue
			if lado<0 or z>17.:
				_pieza("shd_mossy_grass_02",Vector3(lado*2.27,.05,z),.67+.29*sin(i*1.96),i)
		for i in 124:
			var z:=borde.randf_range(-4.4,32.)
			if (z>2.65 and z<5.4) or (z>10.62 and z<13.42) or absf(z-23.)<1.6: continue
			var x:float=lado*(1.97+.16*sin(z*1.6)+borde.randf_range(-.17,.23))
			_pieza(["pn_fantasyforest_deadleaves1","pn_fantasyforest_deadleaves2","shd_mossy_grass_01","pn_mountains_grass1"][i%4],Vector3(x,.026,z),borde.randf_range(.14,.49),i)
	rng.state=antes

func _franja(x0:float,x1:float,z0:float,z1:float,girar:bool,principal:bool):
	var inicio:=x0 if girar else z0
	var fin:=x1 if girar else z1
	var izq:=z0 if girar else x0
	var der:=z1 if girar else x1
	var v:=inicio
	while v<fin-.01:
		var d:=borde.randf_range(.39,.91) if principal else borde.randf_range(.32,.68)
		if v+d+.24>fin: d=fin-v
		var t:=izq
		while t<der-.01:
			var w:=borde.randf_range(.47,1.25) if principal else borde.randf_range(.37,.84)
			if t+w+.31>der: w=der-t
			var orilla:=t==izq or t+w>der-.01
			var cortar:=orilla and borde.randf()<.48
			var ancho:=w-borde.randf_range(.009,.058)
			var m:=t+w*.5
			if cortar:
				var recorte:=borde.randf_range(.05,.29)*w
				ancho-=recorte
				m+=recorte*(.5 if t==izq else -.5)
			var p:=Vector3(m,-.079+borde.randf_range(-.027,.017),v+d*.5)
			if girar: p=Vector3(p.z,p.y,p.x)
			var tono:=Color(.391,.34,.248) if principal else Color(.321,.297,.226)
			_bloque(p,Vector3(ancho,.21,d-.019),tono*borde.randf_range(.63 if orilla else .81,1.19),borde.randf_range(-.062,.062)+(PI*.5 if girar else 0.),borde.randf_range(-.035,.035))
			if cortar:
				var esquina:=p+Vector3.UP*.116+(Vector3.BACK if girar else Vector3.RIGHT)*ancho*(.38 if t>izq else -.38)
				_pieza("shd_mossy_grass_01" if sin(t+v)>.24 else "pn_fantasyforest_deadleaves2",esquina,.36,t)
			t+=w
		v+=d

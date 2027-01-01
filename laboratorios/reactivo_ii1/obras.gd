extends Node
## Siete escenas independientes. El lanzador, colisiones y piezas pertenecen a la demo.
@export var campana:=false
@export var resultado:=""
@export var numero:=1
const BASE="res://laboratorios/reactivo_ii1/Sala"
const TITULOS=["","La cantera abandonada","El santuario ciego","El claro del trampero","El montacargas","El molino","El horno de los carceleros","El umbral de la Mourindade"]
const META=["","Derriba el desprendimiento al final de la vía.","Enciende la copa y haz vibrar la veta.","Haz caer los dos amarres del puente.","Carga el contrapeso y libera el freno desde el andén.","Despeja el cauce y mantén la rueda en marcha.","Eleva la presión hasta que ceda la reja.","Libera el eje y el freno. Reúne dos unidades de fuerza."]
const PISTAS=["","Fuego + Muro en la penúltima traviesa. Quema la cuerda con Fuego + Flecha.\nTambién puedes prender el barril al llegar.","Desde la izquierda, rebota en la pared del fondo con Fuego + Flecha + Rebote + Pulso.\nO rodea el tabique, enciende la copa y golpea el cristal.","Empuja la roca a la placa. Fuego + Flecha + Rebote + Buscar al farol.\nO quema las dos cuerdas por separado.","Roca al plato. Fuego + Suelo en la marca y E junto a la palanca.\nO quema directamente el freno y sube al andén.","Fuego a ambas zarzas. Sella las fugas con rocas, agua a la pila y E en la válvula.\nO impulsa las palas directamente con Agua + Haz.","Agua al depósito y fuego al horno. Cierra la fuga con E.\nO crea vapor junto a la rueda con Agua + Suelo y Fuego + Suelo en la misma marca.","Quema la raíz. Fuego + Flecha + Pulso a la veta.\nDos cargas de tierra en la cesta o una y agua en la rueda."]
const PAR=[0,2,1,1,1,3,2,4]
var lanzados:=0
var via:=""
var cremallera:Array=[]
var seguro:Node3D
var avance_real:=0.0
const SEGUNDO=["","Haz que la carga se encienda durante el trayecto.","Activa copa y veta en un intento.","Usa el desvío y el farol sin apuntar a las sogas.","Mueve el freno sobre una brasa preparada.","Haz circular agua sin dirigir magia a las palas.","Mueve el pistón sin accionar la válvula.","Alterna entre dos cargas y la ayuda de la rueda."]
func instalar_cierre():
	seguro=Node3D.new()
	geometria.add_child(seguro)
	seguro.position=centro(6,2)+Vector3(0,1.66,.86)
	caja(seguro,Vector3.ZERO,Vector3(2.6,.47,.29),"47342b")
	for j in 5:
		var bloque=caja(seguro,Vector3((j-2)*.49,0,.2),Vector3(.32,.23,.16),"aa8352")
		cremallera.append(bloque)
	for j in [-1,1]:
		caja(seguro,Vector3(1.22*j,0,0),Vector3(.09,.54,.39),"dcad62")

func actualizar_cierre(dt:float):
	if not seguro:return
	var carga:=0.
	if resuelto:carga=1.
	else:
		match numero:
			1:carga=.15*float(n("amarre").rota_ya)+.65*clampf((n("carro").celda.x-3.)/6.,0.,1.)
			2:carga=.5*float(n("copa").is_lit)+.5*float(n("eco").activo)
			3:carga=.5*(int(n("izq").rota_ya)+int(n("der").rota_ya))
			4:carga=.36*float(n("bandeja").activo)+.36*float(n("freno").rota_ya)+.27*float(moviendo)
			5:carga=progreso/4.
			6:carga=energia
			7:carga=.25*float(n("raices")==null)+.25*float(n("freno").activo)+.25*mini(2,n("cesta").piedras+int(n("rueda").activo))
	avance_real=move_toward(avance_real,carga,dt*1.8)
	for i in 5:
		var valor:=clampf(avance_real*5.-i,0.,1.)
		var m=cremallera[i].material_override
		m.albedo_color=Color("957049").lerp(Color("71edba"),valor)
		m.emission_enabled=true
		m.emission=Color("3fa784")
		m.emission_energy_multiplier=valor*.85
		cremallera[i].position.y=.06*valor
	if resuelto:seguro.position.x=move_toward(seguro.position.x,centro(6,2).x-2.85,dt*3.)

func contar(glifos:Array):
	if resuelto:return
	lanzados+=1
	if numero==1 and ("linea_z" in glifos or "muro" in glifos):estado["muro"]=true
	if numero==2 and "rebote" in glifos:estado["rebote"]=true

func metodo()->String:
	match numero:
		1:return "Intercepción en la vía" if estado.has("intercepta") or estado.has("muro") else "Detonación directa"
		2:return "Rebote resonante" if estado.has("rebote") else "Dos receptores"
		3:return "Farol móvil" if estado.has("cambio") and n("farol").is_lit else "Amarres"
		4:return "Palanca y suelo" if estado.has("mecha") else "Liberación del freno"
		5:
			if estado.has("directo") and estado.has("descarga"):return "Mixta · descarga y chorro"
			if estado.has("descarga"):return "Caudal canalizado"
			if estado.has("directo") and estado.has("pila"):return "Chorro · reserva sin usar"
			return "Impulso directo" if estado.has("directo") else "Corriente"
		6:return "Vapor exterior" if not n("horno").llena else "Caldera"
		7:return "Lastre doble" if n("cesta").piedras>=2 else "Rueda y cesta"
	return ""

func suavizar(nodo:Node):
	if nodo is CombustionObjeto3D and not nodo.has_meta("escala_ii"):
		nodo.set_meta("escala_ii",true)
		nodo.escala_llamas*=.45

var pz:Puzle3D
var lz:Lanzador3D
var mid:Node3D
var info:=Label.new()
var ayuda:=false
var aperturas:=0
var listo:=false
var resuelto:=false
var indicador:=""
var marcas:={}
var estado:={}
var tiempo:=0.0
var energia:=0.0
var progreso:=0.0
var moviendo:=false
const Geo=preload("res://objetos/mecanismos/geometria_mecanismos.gd")
var tirantes:Array[Node3D]=[]
var vapor:CPUParticles3D
var piston:Node3D
var cable:Node3D
var tronco:Node3D
var geometria:=Node3D.new()
var plataforma:Node3D
var fondo:Node3D
var nivel_pila:MeshInstance3D
var t_ui:=0.0

func _enter_tree():
	if campana:return
	Partida.carpeta="user://reactivo_ii1/"
	Partida.ruta_flags_v1=Partida.carpeta+"flags.json"
	Partida.ruta_misiones_v1=Partida.carpeta+"misiones.json"
	Flags.nuevo()
	Estado.nuevo()
	for g in ["rebote","buscar","suelo","retardo"].slice(0,[0,0,1,2,4,4,4,4][numero]):
		Flags.i().poner("global.glifo."+g)
	if numero==7:
		Flags.i().poner("global.sello.tierra")

func _ready():
	call_deferred("montar")

func n(id:String)->Variant:
	return pz.nodo(id)

func montar():
	lz=get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	mid=lz.jugador
	get_parent()._hud_oculto=true
	get_parent().cp_dist=14.2
	get_parent().cp_elev=44.
	lz.glifos_lanzados.connect(contar)
	get_tree().node_added.connect(suavizar)
	pz=Puzle3D.new()
	pz.name="Puzles"
	get_parent().add_child(pz)
	pz.iniciar(get_parent(),get_parent().nivel)
	if not campana:
		var sellos:=PackedStringArray(["fuego"])
		if numero>=5:sellos.append("agua")
		if numero==7:sellos.append("tierra")
		var glifos:=PackedStringArray(["flecha","haz","muro","raido"])
		for g in ["rebote","buscar","suelo","retardo"].slice(0,[0,0,1,2,4,4,4,4][numero]):glifos.append(g)
		Repertoire.set_active(sellos,glifos)
		Repertoire.max_sigils_per_page=3
	add_child(geometria)
	dibujar()
	senales()
	instalar_cierre()
	var capa:=CanvasLayer.new()
	capa.layer=8
	add_child(capa)
	capa.add_child(info)
	info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	info.grow_horizontal=Control.GROW_DIRECTION_BOTH
	info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	info.position.y=8
	var panel:=StyleBoxFlat.new()
	panel.bg_color=Color(.04,.08,.105,.87)
	panel.set_corner_radius_all(7)
	panel.set_content_margin_all(6)
	info.add_theme_stylebox_override("normal",panel)
	info.mouse_filter=Control.MOUSE_FILTER_IGNORE
	info.add_theme_constant_override("outline_size",6)
	info.add_theme_font_size_override("font_size",14)
	info.add_theme_color_override("font_color",Color("fff0c6"))
	listo=true
	if campana and Flags.i().tiene("global.obra."+str(numero)):
		resuelto=true
		n("reja").abrir()
		if numero==3:n("paso").tender_ya()
		if numero==1:fondo.hide()
		geometria.hide()
	PlayLog.event("obra_entrada",{"sala":numero+3,"campana":campana,"resuelta":resuelto})
	print("RUTA_V2 ",numero," ",Repertoire.active_elements()," ",Repertoire.active_sigils()," ",pz.avisos)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if campana and e.keycode!=KEY_END:return
		match e.keycode:
			KEY_PAGEUP: cambiar(numero-1)
			KEY_PAGEDOWN: cambiar(numero+1)
			KEY_HOME: cambiar(numero)
			KEY_END:
				ayuda=not ayuda
				if ayuda:aperturas+=1
				PlayLog.event("obra_pista",{"sala":numero+3,"abierta":ayuda,"estado":indicador,"resuelta":resuelto})

			_: return
		get_viewport().set_input_as_handled()

func cambiar(k:int):
	PlayLog.event("ii_cambio",{"sala":numero+3,"motivo":"reinicio" if k==numero else "cambio"})
	if not listo:return
	listo=false
	get_tree().paused=false
	get_tree().call_deferred("change_scene_to_file",BASE+str(wrapi(k+3,1,14))+".tscn")

func centro(x:int,y:int)->Vector3:
	var c:=Vector2i(x,y)
	return Terreno3D.centro_de(c,Terreno3D.y_pies(c))

func caja(padre:Node3D,p:Vector3,tam:Vector3,color:String)->MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=tam
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.roughness=.76
	var a:=MeshInstance3D.new()
	a.mesh=mesh
	a.material_override=mat
	padre.add_child(a)
	a.position=p
	return a

func rotulo(id:String,p:Vector3,s:String):
	var a:=Label3D.new()
	geometria.add_child(a)
	a.position=p
	a.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	a.no_depth_test=true
	a.font_size=32
	a.outline_size=8
	a.pixel_size=.007
	a.text=s
	a.modulate=Color("ffdc8c")
	marcas[id]=a

func dibujar():
	match numero:
		1:
			n("carro").atascado=true
			cable=Geo.tubo(geometria,centro(2,6)+Vector3.UP*.8,centro(3,4)+Vector3.UP*.8,.055,Geo.comun("madera"))
			var b:Barril3D=n("carga")
			b.al_coger()
			b.collision_layer=Lanzador3D.CAPA_REACTIVO
			b.explota.connect(explosion)
			fondo=Node3D.new()
			geometria.add_child(fondo)
			fondo.position=centro(10,4)
			for i in 6:
				caja(fondo,Vector3((i%3-1)*.66,.35+floori(i/3.)*.63,0),Vector3(.68,.69,1.3),"827365").rotation.y=.19*i
			rotulo("roca",centro(10,4)+Vector3.UP*2,"Derrumbe")
			rotulo("freno",centro(2,6)+Vector3.UP*2,"Amarre")
		2:
			rotulo("veta",centro(8,3)+Vector3.UP*1.6,"Resonador")
		3:
			rotulo("cambio",centro(4,8)+Vector3.UP*.5,"Desvío")
			var f:Reactivo3D=n("farol")
			# El desvío cambia el ramal, sin teletransportar el farol.
			f.configurar_vaiven([Vector2i(3,6), Vector2i(4,6)],3.)
			var a:=centro(6,6)+Vector3.UP*3.1
			caja(geometria,a,Vector3(6*Terreno3D.casilla,.06,.06),"755432")
		4:
			plataforma=Node3D.new()
			geometria.add_child(plataforma)
			fondo=Node3D.new()
			geometria.add_child(fondo)
			plataforma.position=centro(8,6)
			fondo.position=centro(3,4)+Vector3.UP*1.8
			for i in range(-2,3):
				caja(plataforma,Vector3(i*.36,.055,0),Vector3(.34,.11,1.8),"976037")
				caja(fondo,Vector3(i*.36,0,0),Vector3(.34,.11,1.7),"754222")
			for x in [3,8]:
				caja(geometria,centro(x,5)+Vector3.UP*2,Vector3(.21,4,.21),"65412e")
			caja(geometria,centro(5,5)+Vector3(Terreno3D.casilla*.5,4,0),Vector3(5.3*Terreno3D.casilla,.23,.26),"694530")
			caja(geometria,centro(6,5)+Vector3.UP*.05,Vector3(1.45,.08,1.45),"dc7436")
			var bronce:=Geo.comun("bronce")
			for x in [3,8]:
				var arriba:=centro(x,5)+Vector3.UP*3.9
				Geo.polea(geometria,arriba,.36,bronce)
				tirantes.append(Geo.tubo(geometria,arriba,centro(x,5),.05,bronce))
			Geo.tubo(geometria,centro(3,5)+Vector3.UP*4.28,centro(8,5)+Vector3.UP*4.28,.05,bronce)
			tronco=Geo.tubo(fondo,Vector3(-.84,.22,0),Vector3(.84,.22,0),.21,Geo.comun("madera"))
			ajustar_cables()
			rotulo("m",centro(6,5)+Vector3.UP*.6,"Guía")
			rotulo("p",centro(8,6)+Vector3.UP*.4,"Andén · E")
		5:
			maneta=caja(geometria,centro(3,7)+Vector3.UP*.94,Vector3(.17,.95,.18),"d7a24a")
			for j in 31:
				var gota=caja(geometria,Vector3.ZERO,Vector3(.38 if j<16 else .13,.09,.13),"66e2f5")
				gota.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				gota.hide()
				gotas.append(gota)
			nivel_pila=caja(geometria,centro(2,5)+Vector3.UP*.1,Vector3(1.8,.12,1.8),"38bbdb")
			nivel_pila.visible=false
			rotulo("v",centro(3,7)+Vector3.UP*1.6,"E · Válvula")
			rotulo("p",centro(2,5)+Vector3.UP*1.6,"Depósito")
			for x in [5,7]:rotulo(str(x),centro(x,6)+Vector3.UP*.45,"Fuga")
		6:
			rotulo("v",centro(9,6)+Vector3.UP*1.6,"E · Fuga")
			rotulo("nube",centro(7,6)+Vector3.UP*.5,"Vapor")
			rotulo("h",centro(5,5)+Vector3.UP*2.7,"Caldera")
			var tubo:=centro(8,5)+Vector3.UP*1.3
			Geo.tuberia(geometria,tubo,tubo+Vector3.RIGHT*2.,.13,Geo.comun("bronce"))
			vapor=CPUParticles3D.new()
			geometria.add_child(vapor)
			vapor.position=tubo+Vector3.UP*.2
			vapor.amount=20
			vapor.lifetime=.8
			vapor.direction=Vector3.UP
			vapor.gravity=Vector3.UP*1.5
			vapor.initial_velocity_min=.7
			vapor.initial_velocity_max=1.3
			vapor.mesh=SphereMesh.new()
			vapor.scale_amount_min=.05
			vapor.scale_amount_max=.16
			vapor.emitting=false
			piston=Geo.tubo(geometria,tubo+Vector3.RIGHT*2.,tubo+Vector3.RIGHT*3.,.1,Geo.comun("hierro"))
		7:
			rotulo("n",centro(10,6)+Vector3.UP*2.35,"Freno")
			rotulo("peso",centro(7,5)+Vector3.UP*3.48,"Lastre")
			caja(geometria,centro(5,5)+Vector3.UP*.35,Vector3(3.2*Terreno3D.casilla,.14,.14),"90673e")

func explosion(p:Vector3,radio:float):
	if Vector2(p.x,p.z).distance_to(Vector2(fondo.position.x,fondo.position.z))<=radio:
		for bloque in fondo.get_children():
			var t=bloque.create_tween()
			var direccion=signf(bloque.position.x+.15)
			t.tween_property(bloque,"position",Vector3(direccion*(1.4+absf(bloque.position.x)),.16,bloque.position.y*1.55),.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(bloque,"rotation:z",direccion*1.4,.4)
			t.parallel().tween_property(bloque,"scale",Vector3.ONE*.53,.5)
		marcas.roca.hide()
		ganar()
	else:
		estado.fallo=true

func fuego(c:Vector2i)->bool:
	for a in lz.suelos_vivos():
		if a.activo and a.celda==c and a.elemento=="fuego":return true
	for barrera in lz.barreras_vivas:
		var vivo:Variant=barrera.vivo.get_ref()
		if is_instance_valid(vivo) and vivo.activo and vivo.h.elemento=="fuego" and Terreno3D.celda_de(vivo.p)==c:return true
	for a in lz._solideces_v2:
		if is_instance_valid(a) and a.elemento=="fuego" and a.celdas.has(c):return true
	return false

func ganar():
	if resuelto:return
	resuelto=true
	via=metodo()
	PlayLog.event("ii_solucion",{"sala":numero+3,"via":via,"lanzamientos":lanzados,"pistas":aperturas})
	if foco:foco.hide()
	n("reja").abrir()
	if campana:
		if numero==5:
			Flags.i().poner("ruinas01.molino.agua")
			Flags.i().poner("ruinas01.molino.zarzas")
		Flags.i().poner(resultado)
		Flags.i().poner("global.obra."+str(numero))
	PlayLog.event("obra_resuelta",{"sala":numero+3,"pistas":aperturas,"pista_visible":ayuda,"estado":indicador})
	print("RESUELTA ",numero)

func _process(dt:float):
	if not listo:return
	tiempo+=dt
	actualizar_cierre(dt)
	if numero==5:corriente()
	if not resuelto:
		match numero:
			1: cantera()
			2:
				indicador="Copa %s   ·   Veta %s"%[marca(n("copa").is_lit),marca(n("eco").activo)]
				if n("copa").is_lit and n("eco").activo:ganar()
			3: trampero()
			4: elevador(dt)
			5: molino(dt)
			6: caldera(dt)
			7: umbral(dt)
	if not resuelto: actualizar_senales()
	t_ui-=dt
	if t_ui<=0:
		t_ui=.12
		var fin:="✓ "+via+"   ·   "+("★ Reto conseguido" if lanzados<=PAR[numero] and aperturas==0 else "Reja abierta")
		info.text="  %02d / 13   ·   %s    ·    Reto %d / %d    ·    Fin  pista  \n%s\n%s"%[numero+3,TITULOS[numero],lanzados,PAR[numero],fin if resuelto else META[numero],indicador]
		if campana:
			info.text=TITULOS[numero]+"   ·   Fin muestra la pista\n"+("Paso abierto · Vuelve por la reja" if resuelto else META[numero]+"\n"+indicador)
		if campana and numero==7 and not resuelto and not Repertoire.active_elements().has("tierra"):info.text+="\nBusca el sello de Tierra en la cima de la Torre de Hedra."
		if ayuda: info.text+="\n"+PISTAS[numero]+"\nReto alternativo · "+SEGUNDO[numero]
		if resuelto:info.text+="\nInicio · Prueba otra vía     Av Pág · Continuar"
		info.reset_size()
		info.position.y=get_viewport().get_visible_rect().size.y-146-info.size.y
		info.position.x=maxf((get_viewport().get_visible_rect().size.x-info.size.x)*.5,minf(322.,get_viewport().get_visible_rect().size.x-info.size.x-5))

func marca(ok:bool)->String:
	return "✓" if ok else "—"

func cantera():
	var b:Barril3D=n("carga")
	var v:Vagoneta3D=n("carro")
	if estado.has("fallo"):
		indicador="Fuera de alcance. Sal y vuelve para reponer la carga." if campana else "Fuera de alcance. Pulsa Inicio para reponer la carga."
		return
	if not b.explotado:
		b.global_position=v.global_position+Vector3.UP*.65
		if v.rodando:v._vel_lento=4.5
		if fuego(Terreno3D.celda_de(v.global_position)):
			estado.intercepta=true
			b.encender()
	if n("amarre").rota_ya and not estado.has("salio"):
		estado.salio=true
		cable.hide()
		v.atascado=false
		marcas.freno.hide()
		v.rodar("e")
	indicador="Amarre %s   ·   Mecha %s"%[marca(n("amarre").rota_ya),marca(b.encendido)]

func trampero():
	var f:Node3D=n("farol")
	var a:Cuerda3D=n("izq")
	var b:Cuerda3D=n("der")
	if n("placa").activo and not estado.has("cambio"):
		estado.cambio=true
		var ruta:Array=[Terreno3D.celda_de(f.global_position)]
		for x in range(5,10):ruta.append(Vector2i(x,6))
		f.configurar_vaiven(ruta,3.)
		marcas.cambio.text="Vía larga"
	if estado.has("cambio") and f.is_lit:
		for c in [a,b]:
			if absf(f.global_position.x-c.global_position.x)<1.1:c.arder()
	indicador="Desvío %s   ·   Farol %s   ·   Cuerdas %d / 2"%[marca(estado.has("cambio")),marca(f.is_lit),int(a.rota_ya)+int(b.rota_ya)]
	if a.rota_ya and b.rota_ya:
		n("paso").tender()
		ganar()

func elevador(dt:float):
	var c:Cuerda3D=n("freno")
	tronco.visible=n("bandeja").activo
	var en:=Terreno3D.celda_de(mid.global_position)==Vector2i(8,6)
	if n("palanca").veces>estado.get("veces",0):
		estado.veces=n("palanca").veces
		if en and not c.rota_ya:progreso=1.
	if progreso>0:
		progreso=maxf(0.,progreso-dt)
		c.global_position=centro(5,5).lerp(centro(6,5),sin(progreso*PI))
		if fuego(Terreno3D.celda_de(c.global_position)):
			estado.mecha=true
			c.arder()
	indicador="Peso %s   ·   Freno libre %s   ·   A bordo %s"%[marca(n("bandeja").activo),marca(c.rota_ya),marca(en)]
	if n("bandeja").activo and c.rota_ya and en and not moviendo:
		moviendo=true
		mid.bloquear(true)
		mid.set_process(false)
		var tw:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_method(elevar,0.,1.,1.4)
		tw.tween_method(desembarcar,0.,1.,.75)
		tw.tween_callback(fin_viaje)

func ajustar_cables():
	for j in 2:
		var alto:=centro(3 if j==0 else 8,5)+Vector3.UP*3.9
		var bajo:=fondo.position if j==0 else plataforma.position
		Geo.colocar_tubo(tirantes[j],alto,bajo+Vector3.UP*.16)

func colocar_mid(p:Vector3):
	mid.global_position=p
	mid.pj.global_position=p

func elevar(t:float):
	plataforma.position=centro(8,6)+Vector3.UP*1.7*t
	fondo.position=centro(3,4)+Vector3.UP*(1.8-1.7*t)
	ajustar_cables()
	colocar_mid(plataforma.position+Vector3.UP*.1)

func desembarcar(t:float):
	colocar_mid((plataforma.position+Vector3.UP*.1).lerp(centro(8,4),t)+Vector3.UP*sin(PI*t)*.4)

func fin_viaje():
	mid.set_process(true)
	mid.bloquear(false)
	ganar()

var gotas:=[]
var pasadores:=[]
var maneta:MeshInstance3D
func corriente():
	var t:float=tiempo-estado.get("descarga",-100.)
	var activa:bool=t<estado.get("duracion",0.)
	maneta.rotation.z=lerpf(maneta.rotation.z,1.35 if activa else .0,.14)
	for j in gotas.size():
		var g=gotas[j]
		var f:=fposmod(t*1.6+j*.137,1.)
		if j<16:
			var avance:=fposmod(t*.28+j/16.,1.)
			g.visible=activa and avance<t*.28
			g.position=centro(3,5).lerp(centro(8,5),avance)+Vector3(0,.27,.25*sin(j*6.7))
		else:
			var x:=2 if j<21 else (5 if j<26 else 7)
			g.visible=tiempo<estado.get("rebosa",0.) if x==2 else (activa and t>(x-3)*.7 and not n("fuga_a" if x==5 else "fuga_b").activo)
			g.position=centro(x,5)+Vector3(.32*sin(j*2.7),.21+.53*sin(f*PI),.45+f*Terreno3D.casilla*(.59 if x==2 else 1.))
func molino(dt:float):
	var libre:=n("zarza_a")==null and n("zarza_b")==null
	var sellos:=int(n("fuga_a").activo)+int(n("fuga_b").activo)
	for x in [5,7]:marcas[str(x)].visible=not n("fuga_a" if x==5 else "fuga_b").activo
	if n("pila").veces>estado.get("pila",0):
		if energia>0:estado.rebosa=tiempo+1.4
		estado.pila=n("pila").veces
		energia=1.
	nivel_pila.visible=energia>0.
	if n("valvula").veces>estado.get("veces",0):
		estado.veces=n("valvula").veces
		if energia>0 and libre:
			energia=0
			estado.descarga=tiempo
			estado.duracion=(8.+12.*sellos)/(1.+2.*sellos)
			pz._abrir_cauce(pz.pieza("caudal"),[1.+2.*sellos,8.+12.*sellos])
	if n("rueda")._t_impulso>0:estado.directo=true
	if libre and n("rueda").activo:progreso+=dt
	else:progreso=maxf(0.,progreso-dt*.3)
	indicador="Cauce libre %s   ·   Fugas cerradas %d / 2   ·   Reserva %d%%   ·   Giro %d%%"%[marca(libre),sellos,int(energia*100),mini(100,int(progreso*25))]
	if progreso>=4.:ganar()

func caldera(dt:float):
	var h:Variant=n("horno")
	if not h.activo:
		for a in lz.suelos_vivos():
			if a.activo and a.elemento=="agua" and h._junto_a_la_rueda().has(a.celda):
				estado[a.celda]=tiempo+10.
		for celda in h._junto_a_la_rueda():
			if estado.get(celda,0.)>tiempo and fuego(celda):
				h._mover_con_nube()
				break
	var cerrada:bool=n("llave").veces>0
	var nube:bool=h.activo and not (h.llena and h.encendido)
	var reforzado:=fuego(Vector2i(5,6)) or fuego(Vector2i(5,5))
	vapor.emitting=h.activo and not cerrada
	if h.activo:
		energia=clampf(energia+dt*(.52 if cerrada or nube else (.42 if reforzado else -.05)),0.,1.)
	var inicio:=centro(8,5)+Vector3(2.,1.3,0)
	Geo.colocar_tubo(piston,inicio,inicio+Vector3.RIGHT*(.5+energia*1.4))
	if energia>=1.:vapor.emitting=false
	indicador=("Vapor   " if nube else "")+"Agua %s   ·   Horno %s   ·   Fuga cerrada %s   ·   Presión %d%%"%[marca(h.llena),marca(h.encendido),marca(cerrada),mini(100,int(energia*100))]
	if energia>=1.:ganar()

func umbral(dt:float):
	var libre:=n("raices")==null
	var peso:int=n("cesta").piedras
	var giro:bool=n("rueda").activo
	var freno:bool=n("freno").activo
	var fuerza:=mini(2,peso+int(giro))
	var pasos:=[float(libre),fuerza*.5,float(freno)]
	for j in 3:
		var b=pasadores[j]
		b.position.y=move_toward(b.position.y,centro(6,2).y+1.08-.67*pasos[j],dt*2.)
		b.material_override.albedo_color=Color("da8135").lerp(Color("58e4b7"),pasos[j])
	if libre and freno and (peso+int(giro)>=2):progreso+=dt
	else:progreso=0
	indicador="Raíz libre %s   ·   Freno libre %s   ·   Lastre %d   ·   Rueda %d"%[marca(libre),marca(freno),peso,int(giro)]
	if progreso>.6:ganar()


var foco:Node3D
var ultima_etapa:=""
func destacar(x:int,y:int,texto:String):
	if foco==null:
		foco=Node3D.new()
		geometria.add_child(foco)
		for j in 12:
			var a:=TAU*j/12.
			var m:=caja(foco,Vector3(sin(a),0,cos(a))*.88,Vector3(.32,.055,.10),"ffcd68")
			m.rotation.y=a
			var mat:StandardMaterial3D=m.material_override
			mat.emission_enabled=true
			mat.emission=Color("ffba41")
			mat.emission_energy_multiplier=1.65
	foco.visible=not texto.is_empty()
	if foco.visible:
		foco.position=centro(x,y)+Vector3.UP*.13
		foco.scale=Vector3.ONE*(1.+.085*sin(tiempo*4.))
		indicador+="\n"+texto
	if texto!=ultima_etapa:
		ultima_etapa=texto
		PlayLog.event("obra_etapa",{"sala":numero+3,"objetivo":texto})

var trazas:Dictionary={}
func trazar(id:String,desde:Vector2i,hasta:Vector2i):
	var a:=centro(desde.x,desde.y)
	var b:=centro(hasta.x,hasta.y)
	var puntos:Array=[]
	var pasos:=maxi(3,roundi(a.distance_to(b)/.65))
	for k in range(1,pasos):
		var p:=a.lerp(b,float(k)/pasos)+Vector3.UP*.1
		var m:=caja(geometria,p,Vector3(.12,.06,.27),"d69e50")
		m.look_at(p+b-a)
		puntos.append(m)
	trazas[id]=puntos

func pulso(id:String,hecho:bool):
	var puntos:Array=trazas[id]
	for j in puntos.size():
		var mat:StandardMaterial3D=puntos[j].material_override
		mat.emission_enabled=true
		mat.emission=Color("50e2bf") if hecho else Color("ffb747")
		mat.emission_energy_multiplier=1.1 if hecho else (2.6 if int(tiempo*6)%puntos.size()==j else .18)
		mat.albedo_color=mat.emission

func senales():
	match numero:
		1:
			trazar("via",Vector2i(3,4),Vector2i(10,4))
			rotulo("carga",centro(3,4)+Vector3.UP*2,"Pólvora")
		2:
			trazar("eco",Vector2i(10,5),Vector2i(8,3))
			rotulo("copa",centro(8,5)+Vector3.UP*1.7,"Copa")
			rotulo("cristal",centro(10,5)+Vector3.UP*1.7,"Cristal")
		3:
			trazar("desvio",Vector2i(2,8),Vector2i(4,8))
			for id in ["izq","der"]:rotulo(id,n(id).global_position+Vector3.UP*1.5,"Amarre")
		4:
			trazar("plato",Vector2i(3,6),Vector2i(3,4))
			trazar("via",Vector2i(5,5),Vector2i(8,6))
			rotulo("plato",centro(3,4)+Vector3.UP*2.7,"Contrapeso")
		5:trazar("llave",Vector2i(2,5),Vector2i(3,7))
		6:trazar("fuga",Vector2i(7,5),Vector2i(9,6))
		7:
			trazar("raiz",Vector2i(4,5),Vector2i(6,2))
			trazar("freno",Vector2i(9,3),Vector2i(6,2))
			for j in 3:
				var pos:=centro(6,2)+Vector3((j-1)*.83,1.08,1.05)
				caja(geometria,pos,Vector3(.65,.23,.23),"524332")
				pasadores.append(caja(geometria,pos+Vector3.BACK*.14,Vector3(.22,.72,.18),"d7843c"))
			trazar("peso",Vector2i(7,5),Vector2i(6,2))
			trazar("giro",Vector2i(3,5),Vector2i(6,2))

func actualizar_senales():
	match numero:
		1:
			pulso("via",n("amarre").rota_ya)
			marcas.carga.position=n("carro").global_position+Vector3.UP*2.
			marcas.carga.text="¡Mecha encendida!" if n("carga").encendido else "Pólvora"
		2:
			if n("eco").activo and not n("copa").is_lit:
				destacar(8,5,"La veta vibra. Falta la llama de la copa.")
			elif n("copa").is_lit:
				destacar(10,5,"La copa arde. El cristal sigue en silencio.")
			pulso("eco",n("eco").activo)
			marcas.copa.text="Copa encendida" if n("copa").is_lit else "Copa apagada"
			marcas.veta.text="Veta activa" if n("eco").activo else "Veta en reposo"
		3:
			pulso("desvio",estado.has("cambio"))
			for id in ["izq","der"]:marcas[id].visible=not n(id).rota_ya
		4:
			if not n("bandeja").activo:
				destacar(3,4,"El plato sigue vacío. La piedra debe quedar dentro del aro.")
			elif moviendo:destacar(0,0,"")
			elif n("freno").rota_ya:destacar(8,6,"Freno libre. Ponte encima del andén.")
			else:destacar(5,5,"El contrapeso está listo. El freno sigue sujeto.")
			pulso("plato",n("bandeja").activo)
			pulso("via",n("freno").rota_ya)
			marcas.plato.text="Peso listo" if n("bandeja").activo else "Falta peso"
			marcas.p.text="Sube al andén" if n("freno").rota_ya else "Andén · E"
		5:
			pulso("llave",energia>0)
			marcas.p.text=("Rebosa" if tiempo<estado.get("rebosa",0.) else "Lleno") if energia>0 else "Depósito vacío"
			if energia>0 and n("zarza_a")==null and n("zarza_b")==null:destacar(3,7,"Reserva llena · Pulsa E junto a la válvula")
			elif energia>0:destacar(5 if n("zarza_a")!=null else 7,4,"La zarza bloquea la descarga")
			elif foco:destacar(0,0,"")
			marcas.v.text="E · Descargar" if energia>0 else "Válvula"
		6:
			if vapor.emitting and n("horno").llena and n("horno").encendido:
				destacar(9,6,"El vapor escapa. Pulsa E junto a la válvula de la derecha.")
			elif foco:destacar(0,0,"")
			pulso("fuga",n("llave").veces>0)
			marcas.v.text="Sellada" if n("llave").veces>0 else ("E · Cerrar fuga" if vapor.emitting else "Válvula")
			marcas.h.text="En ebullición" if n("horno").llena and n("horno").encendido else "Caldera"
			marcas.nube.text="Suelo mojado" if estado.get(Vector2i(7,6),0.)>tiempo else "Vapor"
		7:
			var fuerza:int=n("cesta").piedras+int(n("rueda").activo)
			pulso("raiz",n("raices")==null)
			pulso("freno",n("freno").activo)
			marcas.peso.text="Fuerza %d/2"%mini(2,fuerza)
			if fuerza>=2 and n("raices")==null and not n("freno").activo:destacar(10,6,"Solo queda el freno · Haz resonar la veta")
			elif fuerza<2 and n("raices")==null and n("freno").activo:destacar(7,5,"Falta fuerza en el contrapeso")
			elif fuerza>=2 and n("freno").activo and n("raices")!=null:destacar(4,5,"La raíz aún retiene el cierre")
			elif foco:destacar(0,0,"")
			pulso("peso",n("cesta").piedras>0)
			pulso("giro",n("rueda").activo)
			marcas.n.text="Freno libre" if n("freno").activo else "Freno · Pulso"

func _exit_tree():
	if listo or tiempo>0:
		PlayLog.event("obra_salida",{"sala":numero+3,"pistas":aperturas,"resuelta":resuelto,"estado":indicador})

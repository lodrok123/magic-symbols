extends Node
const Pieza=preload("res://laboratorios/reactivo_ii1/pieza.gd")
const RUTA="res://laboratorios/reactivo_ii1/Sala"
const TIT={12:"El telar suspendido",13:"Las dos calderas",1:"La pasarela suspendida",2:"La mata cautiva",3:"La fragua de la esclusa",11:"Fibras del bosque"}
const OBJ={12:"Suelta la soga central y salva los dos paños hasta que se extingan las brasas.",13:"Carga ambas calderas y conserva la madera del puente hasta que cese el fuego.",1:"Suelta las tres sogas y baja la pasarela.",2:"Rompe ambos amarres y conserva la mata central hasta que se apague el fuego.",3:"Baja el peso, suelta el freno y da media vuelta al eje.",11:"Apaga una llama antes de que se consuma la pieza."}
const AYUDA={12:"Moja cada paño antes de quemar la soga. También puedes romperla con tres golpes de Tierra.",13:"Empapa dos veces la madera y enciende los dos barriles.\nO calienta los extremos de metal dos veces por lado. Puedes combinar las dos rutas.",1:"Prueba Fuego + Haz de lado, o Flecha + Pulso en el nudo central.\nTambién puedes crear un muro delante de las tres sogas o quemarlas una a una.",2:"Empapa dos veces la mata y prende los dos barriles. Cada mecha consume una dosis de humedad.\nOtra ruta es romper ambas sogas con Tierra sin prender el aceite.",3:"Viento al carro (si se quema, Tierra lo recarga) y Fuego en la soga. Calienta el metal unido a la pila o hierve su agua.\nCuando el freno esté libre también sirve un Haz de Viento en la pila.",11:"Sobre el tejido seco prueba Fuego, después Agua. Si está mojado, la primera llama lo seca."}
const TIPOS={12:["tela","cuerda","tela"],13:["metal","aceite","madera","aceite","metal"],1:["cuerda","cuerda","cuerda"],2:["cuerda","aceite","vegetal","aceite","cuerda"],3:["madera","cuerda","agua","metal"],11:["madera","madera húmeda","cuerda","tela","vegetal"]}
const PAR={12:3,13:4,1:1,2:4,3:3,11:2}
var red=preload("res://laboratorios/reactivo_ii1/red.gd").new()
var lz:Lanzador3D
var lanzamientos:=0
@export var numero:=1
var piezas:Array=[]
var datos:={}
var lista:=false
var resuelta:=false
var ayuda:=false
var detalle:=false
var pistas:=0
var cuenta:=0
var tiempo:=0.0
var quieto:=0.0
var ultima:Vector3
var mid:Node3D
var ui:=Label.new()
var estado:=Label.new()
var ultimo:=""
var cerrar:=false
var rueda:Node3D
var peso:MeshInstance3D
var transmision
var directos:=0
var vivos:Array[WeakRef]=[]
func contar(_gs:Array):
	if not resuelta:lanzamientos+=1

func anotar(vivo:HechizoVivo):
	
	if vivo.h and vivo.h.es_muro:red.geometria="Muro"
	for i in range(vivos.size()-1,-1,-1):
		if not vivos[i].get_ref():vivos.remove_at(i)
	vivos.append(weakref(vivo))

func localizar(h:Hechizo,pieza:Node3D,d:Vector3)->Vector3:
	var contacto:=Lanzador3D.ultimo_impacto
	if not contacto.is_finite():return pieza.global_position+Vector3.UP*.94-d.normalized()*.65
	var mejor:=INF
	var resultado:=Vector3.INF
	if h:
		for ref in vivos:
			var v=ref.get_ref()
			if v==null or v.h!=h:continue
			var dist:float=v.p.distance_squared_to(pieza.global_position)
			if dist<mejor:
				mejor=dist
				resultado=v._p_impacto if v._p_impacto.is_finite() else v.p
	if resultado.is_finite() and resultado.distance_to(pieza.global_position)<3:return resultado
	if contacto.distance_to(pieza.global_position)>.08:return contacto
	var centro:=pieza.global_position+Vector3.UP*.96
	var dir:=d.normalized()
	var origen:=mid.global_position+Vector3.UP*.96
	var lado:=origen+dir*(centro-origen).dot(dir)-centro
	lado.y=0
	return centro+lado.limit_length(.62)-dir*.68

var eje:=0.0
var marca_ui:=0.0

var kit:=0


func _enter_tree():
	Partida.carpeta="user://reactivo_ii1/"
	Partida.ruta_flags_v1=Partida.carpeta+"flags.json"
	Partida.ruta_misiones_v1=Partida.carpeta+"misiones.json"
	Flags.nuevo()
	Estado.nuevo()
	kit=int(Engine.get_meta("mi_kit",0))

func _ready():call_deferred("montar")

func repertorio():
	var sellos=["fuego","agua","tierra","viento"]
	var glifos=["flecha","haz","muro","raido","suelo","rebote","buscar"]
	if kit==1:
		sellos=["fuego"]
		glifos=["flecha","haz","muro","raido"]
	elif kit==2:sellos=["fuego","agua"]
	Repertoire.max_elementos=0
	Repertoire.max_glifos=0
	Repertoire.set_active(PackedStringArray(sellos),PackedStringArray(glifos))
	Repertoire.max_sigils_per_page=2 if kit==1 else 3

func montar():
	lz=get_tree().get_first_node_in_group("spellcaster")
	if not lz:
		push_error("No se encontró el lanzador de la demo")
		return
	mid=lz.jugador
	lz.hechizo_vivo_creado.connect(anotar)
	lz.glifos_lanzados.connect(contar)
	get_parent()._hud_oculto=true
	get_parent().cp_dist=14.0 if numero==3 else 11.6
	get_parent().cp_elev=44.0
	ultima=mid.position
	repertorio()
	for i in range(TIPOS[numero].size()):
		var c:=Vector2i(2+i*2,5)
		match numero:
			1:c=Vector2i(5+i,5)
			2,13:c=Vector2i(4+i,5)
			12:c=Vector2i(5+i,5)
			3:c=[Vector2i(3,5),Vector2i(6,5),Vector2i(9,5),Vector2i(10,4)][i]
		var p=Pieza.new()
		p.iniciar(TIPOS[numero][i],c,numero==3 and i==0)
		add_child(p)
		p.impacto.connect(reaccion)
		piezas.append(p)
	if numero==3:
		rueda=Node3D.new()
		var ancla:=Vector2i(7,4)
		rueda.position=Terreno3D.centro_de(ancla,Terreno3D.y_pies(ancla))+Vector3.UP*1.6
		add_child(rueda)
		for j in range(6):
			var barra=piezas[0].bloque(rueda,Vector3.ZERO,Vector3(.14,2.1,.18),"945c32")
			barra.rotation.z=j*PI/6
			var pala=piezas[0].bloque(rueda,Vector3(cos(j*PI/3),sin(j*PI/3),0),Vector3(.42,.36,.33),"ca9253")
			pala.rotation.z=j*PI/3
		peso=piezas[0].bloque(self,rueda.position+Vector3(1.38,.8,0),Vector3(.64,.74,.6),"56556a")
		piezas[0].bloque(self,rueda.position+Vector3(1.38,0,0),Vector3(.065,2.4,.065),"9d703c")
	if numero==3:
		transmision=preload("res://laboratorios/reactivo_ii1/transmision.gd").new()
		add_child(transmision)
		transmision.montar(self)
	add_child(red)
	red.montar(self)
	var capa:=CanvasLayer.new()
	capa.layer=8
	add_child(capa)
	for l in [ui,estado]:
		capa.add_child(l)
		l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		l.grow_horizontal=Control.GROW_DIRECTION_BOTH
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size",15 if l==ui else 14)
		l.add_theme_color_override("font_color",Color("ffedc5" if l==ui else "cbf5e6"))
		var fondo:=StyleBoxFlat.new()
		fondo.bg_color=Color(.04,.08,.105,.87)
		fondo.set_corner_radius_all(7)
		fondo.set_content_margin_all(6)
		l.add_theme_stylebox_override("normal",fondo)
	ui.position.y=8
	estado.position.y=108
	get_viewport().size_changed.connect(refrescar)
	lista=true
	PlayLog.event("mi_sala",{"sala":numero,"kit":kit,"elementos":Repertoire.active_elements(),"glifos":Repertoire.active_sigils()})
	refrescar()
	print("REACTIVO_LISTO ",numero," ",Repertoire.active_elements())

func refrescar():
	ui.text="  %02d / 13    ·    %s    ·    %s  \n%s\nRePág / AvPág · Sala    Inicio · Repetir    Fin · Pista    F7 · Datos    F8 · Kit"%[numero,TIT[numero],["Cuatro sellos","Cueva","Agua y fuego"][kit],OBJ[numero]]
	estado.text=("✓  Conseguido     " if resuelta else "")+ultimo
	if ayuda:estado.text+="\n"+AYUDA[numero]
	if kit!=0:estado.text+="\nRepertorio limitado para experimentar. F8 recupera los cuatro sellos."
	estado.text+="\n"+red.estado+"    ·    Reto %d / %d"%[lanzamientos,PAR[numero]]
	if resuelta and lanzamientos<=PAR[numero] and pistas==0:estado.text+="   ★"
	estado.text=estado.text.strip_edges()
	estado.visible=estado.text!=""
	for l in [ui,estado]:
		l.reset_size()
		if l==estado:l.position.y=get_viewport().get_visible_rect().size.y-146-l.size.y
		l.position.x=(get_viewport().get_visible_rect().size.x-l.size.x)*.5
		if l==ui:l.position.x=maxf(l.position.x,minf(323.0,get_viewport().get_visible_rect().size.x-l.size.x-4))

func reaccion(p,r,el):
	cuenta+=1
	if el!="combustión" and Lanzador3D.ultimo_impacto.is_finite():directos+=1
	quieto=0
	ultimo={"tela":"Tejido","vegetal":"Arbusto","cuerda":"Soga"}.get(p.estado.tipo,p.estado.tipo.capitalize())+"   ·   "+{"seca":"Se evapora el agua · aún no arde","prende":"Se enciende","apaga":"Llama extinguida","aviva":"Se aviva el fuego","resiste":"Sin cambio","rotura":"Quedan brasas" if el=="combustión" else "Rotura"}.get(r,r.capitalize())
	datos[r]=true
	
	
	
	PlayLog.event("mi_reaccion",{"sala":numero,"pieza":p.name,"resultado":r,"elemento":el})
	refrescar()

func _physics_process(dt):
	if not lista or cerrar:return
	tiempo+=dt
	quieto+=dt
	if mid.position.distance_to(ultima)>.25:
		quieto=0
		ultima=mid.position
	if quieto>=15 and quieto-dt<15:PlayLog.event("mi_inactividad",{"sala":numero})
	if not resuelta:
		resuelta=red.paso(dt)
		if resuelta:
			PlayLog.event("mi_resuelta",resumen())
			PlayLog.event("ii_solucion",{"sala":numero,"via":red.via if red.via!="" else red.geometria,"lanzamientos":lanzamientos,"pistas":pistas})
			refrescar()
	marca_ui-=dt
	if marca_ui<=0:
		refrescar()
		marca_ui=.15

func resumen():
	var muestras:=[]
	for p in piezas:
		if is_instance_valid(p):muestras.append(p.estado.datos())
	return {"sala":numero,"segundos":tiempo,"pistas":pistas,"resuelta":resuelta,"impactos_directos":directos,"reacciones":cuenta,"pasos":datos.keys(),"estado":muestras}

func salir(motivo):
	if cerrar or not lista:return
	cerrar=true
	var d=resumen()
	d["motivo"]=motivo
	PlayLog.event("mi_salida",d)

func _exit_tree():salir("cerrar")
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:salir("cerrar")

func _input(e):
	if not lista or cerrar or not e is InputEventKey or not e.pressed or e.echo:return
	match e.keycode:
		KEY_HOME,KEY_PAGEUP,KEY_PAGEDOWN,KEY_F8:
			var proximo=numero
			if e.keycode==KEY_PAGEUP:proximo=wrapi(numero-1,1,14)
			if e.keycode==KEY_PAGEDOWN:proximo=wrapi(numero+1,1,14)
			if e.keycode==KEY_F8:Engine.set_meta("mi_kit",(kit+1)%3)
			salir("cambio" if proximo!=numero else ("kit" if e.keycode==KEY_F8 else "reinicio"))
			get_tree().paused=false
			get_tree().call_deferred("change_scene_to_file",RUTA+str(proximo)+".tscn")
		KEY_END:
			ayuda=not ayuda
			if ayuda:pistas+=1
			PlayLog.event("mi_pista",{"sala":numero,"abre":ayuda,"total":pistas})
			refrescar()
		KEY_F7:
			detalle=not detalle
			for p in piezas:
				p.info=detalle
				p.actualizar()
		KEY_F6:
			for p in piezas:p.texto.visible=not p.texto.visible
		_:return
	get_viewport().set_input_as_handled()

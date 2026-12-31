extends Node
const Pieza=preload("res://laboratorios/reactivo_r2/pieza.gd")
const RUTA="res://laboratorios/reactivo_r2/Sala"
const TIT=["","Fibras del bosque","La cantera","El aljibe","El contrapeso","La mecha","El claro del molino"]
const OBJ=["","Moja una muestra y apaga un incendio.","Fractura la roca o el cristal. Enfría el metal caliente.","Genera vapor y convierte arena en barro.","Desplaza un lastre hasta la marca dorada.","Haz que el fuego alcance la cuerda por contagio.","Baja el contrapeso y libera el amarre. Haz girar el eje con vapor."]
const AYUDA=["","Prueba agua sobre una caja seca. Enciende la tela y usa agua antes de que se consuma.","Usa Tierra dos veces en el cristal. Prueba Fuego y después Agua sobre el brasero.","Aplica Fuego a la pila con agua y Agua a la arena. El viento disipa el vapor.","Impulsa la caja con Viento o Tierra. Si está mojada pesa más. Puedes repetir.","Enciende el barril. Las llamas avanzan hacia la derecha. Si mojas la madera, tendrás que secarla.","Empuja la caja del carril hasta el tope, quema la cuerda y calienta la pila. Si se vacía, añade agua."]
const TIPOS=[[],["madera","madera húmeda","cuerda","tela","vegetal"],["piedra","metal","cristal"],["agua","arena","hielo","barro"],["madera","piedra","metal"],["aceite","madera","vegetal","gas","cuerda"],["madera","cuerda","agua","vegetal","piedra"]]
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
func anotar(vivo:HechizoVivo):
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
	Partida.carpeta="user://reactivo_r2/"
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
	var lz=get_tree().get_first_node_in_group("spellcaster")
	if not lz:
		push_error("No se encontró el lanzador de la demo")
		return
	mid=lz.jugador
	lz.hechizo_vivo_creado.connect(anotar)
	get_parent()._hud_oculto=true
	get_parent().cp_dist=14.0 if numero in [4,6] else 11.6
	get_parent().cp_elev=44.0
	ultima=mid.position
	repertorio()
	for i in range(TIPOS[numero].size()):
		var c:=Vector2i(2+i*2,5)
		match numero:
			2,4:c=Vector2i(3+3*i,5)
			3:c=Vector2i(3+2*i,5)
			5:c=Vector2i(4+i,5)
			6:c=[Vector2i(3,5),Vector2i(6,5),Vector2i(9,5),Vector2i(10,3),Vector2i(2,8)][i]
		var p=Pieza.new()
		p.iniciar(TIPOS[numero][i],c,numero==4 or (numero==6 and i==0))
		add_child(p)
		p.impacto.connect(reaccion)
		piezas.append(p)
	if numero in [4,6]:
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
	if numero in [4,6]:
		transmision=preload("res://laboratorios/reactivo_r2/transmision.gd").new()
		add_child(transmision)
		transmision.montar(self)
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
	ui.text="  %02d / 06    ·    %s    ·    %s  \n%s\nRePág / AvPág · Sala    Inicio · Repetir    Fin · Pista    F7 · Datos    F8 · Kit"%[numero,TIT[numero],["Cuatro sellos","Cueva","Agua y fuego"][kit],OBJ[numero]]
	estado.text=("✓  Conseguido     " if resuelta else "")+ultimo
	if ayuda:estado.text+="\n"+AYUDA[numero]
	if kit!=0:estado.text+="\nRepertorio limitado para experimentar. F8 recupera los cuatro sellos."
	if numero==6:
		estado.text+="\nTope %s   ·   Freno %s   ·   Presión %d %%   ·   Reto ≤3 impactos sin pista   %d/3"%["✓" if datos.has("tope") else "pendiente","libre" if piezas[1].estado.integridad<=0 else "atado",roundi(piezas[2].estado.presion*100),directos]
		if resuelta and directos<=3 and pistas==0:estado.text+="   ★"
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
	if numero==2 and p.estado.tipo=="metal" and r=="vapor":datos["temple"]=true
	if numero==2 and p.estado.tipo in ["cristal","piedra"] and r=="rotura":datos["fracturada"]=true
	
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
	if numero==5:
		for i in range(4):
			var p=piezas[i]
			var q=piezas[i+1]
			if p.estado.base.ardiendo and p.estado.quemado>.42 and not p.enlace and q.estado.integridad>0:
				p.enlace=true
				q.on_spell_hit(preload("res://nucleo/fire_rune.tres"),Vector3.RIGHT)
				if i==3 and q.estado.base.ardiendo:datos["fin"]=true
				PlayLog.event("mi_contagio",{"desde":p.name,"hasta":q.name})
	if numero in [4,6]:
		transmision.mover(dt)
		marca_ui-=dt
		if numero==6 and marca_ui<=0:
			refrescar()
			marca_ui=.2
		var avance:float=piezas[0].estado.recorrido
		if numero==4:
			for p in piezas:avance=maxf(avance,p.estado.recorrido)
		peso.position.y=rueda.position.y+.8-avance*.52
		if numero==4:rueda.rotation.z=-avance
		elif avance>=3.55 and piezas[1].estado.integridad<=0 and piezas[2].estado.presion>0:
			eje+=dt*piezas[2].estado.presion*6
			rueda.rotation.z=eje
		if avance>=3.55:datos["tope"]=true
	if not resuelta:
		match numero:
			1:resuelta=datos.has("moja") and datos.has("apaga")
			2:resuelta=datos.has("temple") and datos.has("fracturada")
			3:resuelta=datos.has("vapor") and datos.has("forma barro")
			4:resuelta=datos.has("tope")
			5:resuelta=datos.has("fin")
			6:resuelta=eje>=PI
		if resuelta:
			PlayLog.event("mi_resuelta",resumen())
			refrescar()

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
			if e.keycode==KEY_PAGEUP:proximo=wrapi(numero-1,1,7)
			if e.keycode==KEY_PAGEDOWN:proximo=wrapi(numero+1,1,7)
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

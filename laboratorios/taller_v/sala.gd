extends Node3D
const P=preload("res://laboratorios/taller_v/pieza.gd")

const V=preload("res://laboratorios/taller_v/obra.gd")
const F=preload("res://nucleo/fire_rune.tres")
const A=preload("res://nucleo/water_rune.tres")
const RUTA="res://laboratorios/taller_v/Sala"
const J=preload("res://laboratorios/taller_v/alambique.gd")
const TIT=["","El almacén","La fundición","El secadero","La destilería","El accidente","El patio de pruebas"]
const OBJ=["","Suelta la reliquia, recógela y salva la caja y el paño.","Libera la pieza de bronce atrapada en el molde.","Lleva calor al farol cubierto sin perder los paños.","Separa el aceite o recoge el destilado.","Detén el incendio y salva el libro y las dos cajas.","Experimentación libre · Combina, mueve o quema los materiales."]
const AYUDA=["","El fuego salta entre vecinos. Humedece la carga o apártala antes de soltar la soga.","Calienta el molde y enfríalo con agua. También puedes extraer la pieza con E mientras dilata.","La cubierta bloquea el disparo. Desplaza el cobre junto al farol y caliéntalo, o acerca aceite ardiendo.","Enfría el serpentín y calienta la mezcla. O deja la jarra en la casilla contigua a la cuba.","Al primer movimiento o lanzamiento prenden los barriles. Protege las cajas o separa la carga del fuego.","Acerca el cobre caliente a las fibras, repite con tela húmeda o destila la mezcla. Inicio repone todo."]
const DATOS=[{},
	{"aceite":[4,5],"caja":[5,5],"soga":[6,5],"tela":[7,5],"reliquia":[6,4]},
	{"aceite":[4,5],"cobre":[5,4],"molde":[6,5],"pila":[8,5]},
	{"aceite":[3,5],"cobre":[4,5],"tela":[5,5],"lino":[7,5],"farol":[9,5]},
	{"mezcla":[4,5],"serpentin":[6,4],"jarra":[8,5]},
	{"fuga":[4,5],"caja":[5,5],"libro":[6,5],"cajon":[7,5],"fuga2":[8,5]},
	{"mezcla":[3,3],"serpentin":[5,3],"jarra":[7,3],"molde":[9,3],"aceite":[3,6],"cobre":[4,6],"caja":[5,6],"tela":[6,6],"soga":[7,6],"mata":[8,6],"farol":[9,6]}]
const TIPO={"aceite":"aceite","fuga":"aceite","fuga2":"aceite","caja":"madera","cajon":"madera","libro":"tela","soga":"cuerda","tela":"tela","lino":"tela","mata":"vegetal","reliquia":"cristal","pila":"agua","mezcla":"agua"}
const NOMBRE={"aceite":"Aceite","fuga":"Aceite","fuga2":"Aceite","cobre":"Cobre","caja":"Caja","cajon":"Caja","libro":"Códice","tela":"Paño","lino":"Lino","soga":"Soga","mata":"Arbusto","reliquia":"Reliquia","pila":"Baño","molde":"Molde","mezcla":"Mezcla","serpentin":"Serpentín","jarra":"Jarra","farol":"Farol"}
const CARGA=["caja","cajon","cobre","jarra","aceite","mata","tela","lino"]
const SALVAR=[[],["tela","caja"],[],["tela","lino"],[],["caja","libro","cajon"],[]]
var destilador=J.new()
var lleva=null
var libre:=false
var farol:=false
var recogida:=false
var via:=""
var movidas:=0
var accidente:=false
var calor:={}
var enviado:={}
var aviso:=""
var ultima_vez:=0.

var calor_vivo:=false

@export var numero:=1

var obra
var piezas:={}
var lista:=false
var resuelta:=false
var cerrar:=false
var ayuda:=false
var detalle:=false
var tiempo:=0.
var pistas:=0
var lanzamientos:=0
var logro:=-1
var ultimo:=""
var ui:=Label.new()
var estado:=Label.new()
var reloj:=0.
var jugador
var meta:=0.

var ultimo_pulso:=-1
func _enter_tree():
	Partida.carpeta="user://taller_v/"
	Partida.ruta_flags_v1=Partida.carpeta+"flags.json"
	Partida.ruta_misiones_v1=Partida.carpeta+"misiones.json"
	Flags.nuevo()
	Estado.nuevo()
func _ready():call_deferred("montar")
func montar():
	var lz:Lanzador3D=get_tree().get_first_node_in_group("spellcaster")
	jugador=lz.jugador
	lz.glifos_lanzados.connect(contar)
	get_parent()._hud_oculto=true
	get_parent().cp_dist=15.3
	get_parent().cp_elev=44.
	Repertoire.max_elementos=2
	Repertoire.max_glifos=0
	Repertoire.set_active(PackedStringArray(["fuego","agua"]),PackedStringArray(["flecha","haz","muro","raido","suelo","rebote","buscar"]))
	Repertoire.max_sigils_per_page=3
	for id in DATOS[numero]:
		var xy=DATOS[numero][id]
		var p=P.new()
		p.rol=id
		p.nombre_local=NOMBRE[id]
		p.iniciar(TIPO.get(id,"metal"),Vector2i(xy[0],xy[1]),false)
		if id in ["fuga","fuga2"]:p.estado.consumo=12.5
		add_child(p)
		piezas[id]=p
		p.impacto.connect(reaccion)
	obra=V.new()
	add_child(obra)
	obra.montar(self)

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
	PlayLog.event("mi_sala",{"sala":numero,"elementos":Repertoire.active_elements(),"glifos":Repertoire.active_sigils()})
	refrescar()
	print("V_LISTO ",numero)
func contar(_gs:Array):
	if not resuelta:lanzamientos+=1
	iniciar_fuga()
func iniciar_fuga():
	if numero!=5 or accidente:return
	accidente=true
	for id in ["fuga","fuga2"]:
		piezas[id].material(F,"fuego")
	anunciar("¡El fuego avanza desde los dos extremos!")
func anunciar(t:String):
	ultimo=t
	ultima_vez=tiempo
func reaccion(p,r,el):
	var palabra:String={"prende":"arde","apaga":"llama extinguida","seca":"se evapora el agua","moja":"absorbe agua","rotura":"se consume","aviva":"la llama crece","flota":"el aceite flota","resiste":"sin cambio"}.get(r,r)
	anunciar(p.nombre_local+" · "+palabra)
	PlayLog.event("mi_reaccion",{"sala":numero,"pieza":p.rol,"resultado":r,"elemento":el})
func salud()->int:
	if SALVAR[numero].is_empty():return -1
	var valor:=100.
	for id in SALVAR[numero]:valor=minf(valor,piezas[id].estado.integridad)
	return maxi(1,floori(valor)) if valor>0 else 0
func metal(p,agua:bool):
	var caliente:bool=p.estado.base.temperatura>=85
	var r:="al rojo"
	if agua:
		p.estado.base.temperatura=20
		r="enfriado"
		if caliente:
			p.vapor_hasta=tiempo+1.25
			r="choque térmico"
			if p.rol=="molde" and not libre:
				libre=true
				via="Choque térmico"
	else:
		p.estado.base.temperatura=175
		p.estado.activa=true
		if p.rol=="molde":r="el aro se dilata"
	p.responder(r,"agua" if agua else "fuego")
func recibir(p,el:String,h):
	if el not in ["agua","fuego"]:return
	iniciar_fuga()
	aplicar(p,el)
	if h and h.resuena>0 and ultimo_pulso!=h.get_instance_id():
		ultimo_pulso=h.get_instance_id()
		for q in piezas.values():
			if q!=p and q.estado.integridad>0 and q.position.distance_to(p.position)<2.57:
				aplicar(q,el)
	PlayLog.event("v_contacto",{"sala":numero,"pieza":p.rol,"elemento":el,"casilla":str(p.celda)})
func aplicar(p,el:String):
	var agua:=el=="agua"
	match p.rol:
		"cobre","molde":metal(p,agua)
		"serpentin","mezcla":
			p.responder(destilador.golpe(p.rol,agua),el)
		"jarra":p.responder("acércala a la mezcla",el)
		"reliquia":p.responder("atada" if piezas.soga.estado.integridad>0 else "liberada",el)
		"farol":
			if agua and farol:farol=false
			p.responder("apagado" if agua else "la cubierta desvía el tiro",el)
		_:
			p.material(A if agua else F,el)
			if p.estado.tipo=="aceite" and agua and p.estado.base.ardiendo:
				for q in piezas.values():
					if q!=p and q.fuego and q.estado.integridad>0 and vecinos(p,q):
						transferir(p,q)
func vecinos(a,b)->bool:
	return a.global_position.distance_to(b.global_position)<=Terreno3D.casilla*1.11
func caliente(p)->bool:
	return p.estado.integridad>0 and (p.estado.base.ardiendo or (p.rol in ["cobre","molde"] and p.estado.base.temperatura>=85))
func transferir(p,q):
	var k:String=p.rol+":"+q.rol
	if enviado.has(k):return
	enviado[k]=true
	var r:=""
	if q.rol=="farol":
		farol=true
		via="Transporte de "+p.rol
		r="farol encendido"
		q.responder(r,"fuego")
	elif q.rol in ["molde","cobre"]:
		metal(q,false)
		r="conducción"
	elif q.rol=="pila":
		metal(p,true)
		r="baño frío"
	else:
		q.contacto=Vector3.UP*.94+(p.position-q.position).normalized()*.56
		r=q.material(F,"fuego")
	PlayLog.event("ii_transferencia",{"sala":numero,"causa":k,"resultado":r})
func transmitir(dt:float):
	calor_vivo=false
	for p in piezas.values():
		for q in piezas.values():
			if p==q:continue
			var k:String=p.rol+":"+q.rol
			var apto:bool=q.fuego!=null or q.rol in ["farol","molde","cobre"] or (q.rol=="pila" and p.rol=="cobre")
			if not apto:continue
			if not caliente(p) or not vecinos(p,q):
				calor.erase(k)
				enviado.erase(k)
				obra.rastro(k,p,q,-1.)
				continue
			if enviado.has(k) or q.estado.integridad<=0 or caliente(q) or (q.rol=="farol" and farol):
				obra.rastro(k,p,q,-1.)
				continue
			var t:float=calor.get(k,0.)+dt/(6.0 if p.rol in ["fuga","fuga2"] else 1.65)
			calor[k]=t
			calor_vivo=true
			obra.rastro(k,p,q,t)
			if t>=1.:transferir(p,q)
func cercano():
	var mejor=null
	var dist:float=Terreno3D.casilla*1.39
	for p in piezas.values():
		if p.estado.integridad<=0 or (p.rol=="reliquia" and recogida):continue
		if p.rol not in CARGA and p.rol not in ["reliquia","molde"]:continue
		var d:float=p.global_position.distance_to(jugador.global_position)
		if d<dist:
			dist=d
			mejor=p
	return mejor
func sugerencia()->String:
	if lleva:return "E · Dejar "+lleva.nombre_local.to_lower()+" a tus pies"
	var p=cercano()
	if not p:return ""
	if p.rol=="reliquia":return "E · Recoger la reliquia" if piezas.soga.estado.integridad<=0 and not recogida else ""
	if p.rol=="molde":return "E · Extraer la pieza" if caliente(p) and not libre else ""
	return "E · Llevar "+p.nombre_local.to_lower()
func se_puede_dejar(celda:Vector2i)->bool:
	if celda.x<2 or celda.x>10 or celda.y<3 or celda.y>8:return false
	for p in piezas.values():
		if p!=lleva and p.visible and p.celda==celda and p.estado.integridad>0:return false
	return true
func usar():
	if lleva:
		var celda:=Terreno3D.celda_de(jugador.global_position)
		if not se_puede_dejar(celda):
			anunciar("Busca una casilla libre dentro del taller")
			return
		lleva.celda=celda
		lleva.origen=obra.pos(celda.x,celda.y)
		lleva.position=lleva.origen
		lleva.alzado=false
		movidas+=1
		PlayLog.event("v_mover",{"sala":numero,"pieza":lleva.rol,"destino":str(celda)})
		anunciar(lleva.nombre_local+" · colocado")
		if lleva.rol=="jarra" and vecinos(lleva,piezas.mezcla) and destilador.decantar():
			anunciar("El aceite de la superficie pasa a la jarra")
		lleva=null
		return
	var p=cercano()
	if not p:
		anunciar("Acércate al objeto que quieras mover")
		return
	if p.rol=="reliquia":
		if piezas.soga.estado.integridad<=0:
			recogida=true
			p.hide()
			p.set_deferred("collision_layer",0)
			via="Carga apartada" if movidas else "Protección del almacén"
			anunciar("Reliquia recuperada")
		else:anunciar("La soga sujeta la reliquia")
		return
	if p.rol=="molde":
		if caliente(p) and not libre:
			libre=true
			via="Dilatación"
			anunciar("Pieza extraída")
		else:anunciar("El aro está cerrado" if not libre else "Pieza liberada")
		return
	lleva=p
	p.alzado=true
	iniciar_fuga()
	anunciar("Camina hasta un espacio libre y pulsa E")
func correcto()->bool:
	if salud()==0 or numero==6:return false
	for id in SALVAR[numero]:
		if piezas[id].estado.base.ardiendo:return false
	match numero:
		1:return recogida and not calor_vivo
		2:return libre
		3:return farol and not calor_vivo
		4:
			via=destilador.via
			return via!=""
		5:
			if not accidente:return false
			for p in piezas.values():
				if p.estado.base.ardiendo:return false
			via="Cortafuegos" if movidas else "Extinción y humedad"
			return true
	return false
func _physics_process(dt):
	if not lista or cerrar:return
	tiempo+=dt
	if lleva:
		if lleva.estado.integridad<=0:lleva=null
		else:lleva.global_position=jugador.global_position+Vector3(.0,.48,-.69)
	transmitir(dt)
	if piezas.has("mezcla"):destilador.paso(dt)
	meta=move_toward(meta,1. if correcto() else 0.,dt*1.5)
	if meta>=1. and not resuelta:
		resuelta=true
		logro=salud()
		PlayLog.event("ii_solucion",{"sala":numero,"lanzamientos":lanzamientos,"via":via,"salud":logro,"pistas":pistas})
	obra.mover(dt)
	reloj-=dt
	if reloj<=0:
		reloj=.12
		refrescar()
func refrescar():
	if not lista:return
	ui.text=TIT[numero]+"   ·   Taller del Alquimista\n"+OBJ[numero]+"\nE   Usar    Inicio   Repetir    Fin   Pista    Re/Av Pág   Sala    F7   Datos"
	var linea:=sugerencia()
	if tiempo-ultima_vez<3.8 and ultimo!="":linea=ultimo+"     "+linea
	if salud()==0:linea="Se ha perdido una pieza protegida · Inicio para repetir"
	elif resuelta:linea="✓ "+via+"     "+linea
	elif numero==5 and not accidente:linea="La fuga comienza al lanzar o mover un objeto.    "+linea
	estado.text=linea.strip_edges()
	if ayuda:estado.text+="\n"+AYUDA[numero]
	if detalle:
		estado.text+="\nTiros %d   ·   Traslados %d   ·   Tiempo %d s"%[lanzamientos,movidas,tiempo]
		if salud()>=0:estado.text+="   ·   Integridad %d %%"%salud()
		if piezas.has("mezcla"):estado.text+="\nAgua %.1f   ·   Aceite %.1f   ·   Vapor %.1f   ·   Recogido %.1f"%[destilador.mezcla.cantidades.agua,destilador.mezcla.cantidades.aceite,destilador.circuito.vapor,destilador.circuito.condensada]
	estado.visible=estado.text.strip_edges()!=""

	for l in [ui,estado]:
		l.reset_size()
		if l==estado:l.position.y=get_viewport().get_visible_rect().size.y-146-l.size.y
		l.position.x=maxf(0,(get_viewport().get_visible_rect().size.x-l.size.x)*.5)
func salir(motivo):
	if cerrar or not lista:return
	cerrar=true
	PlayLog.event("mi_salida",{"sala":numero,"motivo":motivo,"segundos":tiempo,"resuelta":resuelta,"conservacion":salud(),"movimientos":movidas})
func _exit_tree():salir("cerrar")
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:salir("cerrar")
func _input(e):
	if not lista or cerrar or not e is InputEventKey or not e.pressed or e.echo:return
	match e.keycode:
		KEY_HOME,KEY_PAGEUP,KEY_PAGEDOWN:
			var n:=wrapi(numero+int(e.keycode==KEY_PAGEDOWN)-int(e.keycode==KEY_PAGEUP),1,7)
			salir("reinicio" if n==numero else "cambio")
			get_tree().paused=false
			get_tree().call_deferred("change_scene_to_file",RUTA+str(n)+".tscn")
		KEY_E:usar()
		KEY_END:
			ayuda=not ayuda
			if ayuda:pistas+=1
			PlayLog.event("mi_pista",{"sala":numero,"total":pistas,"abre":ayuda})
		KEY_F7:
			detalle=not detalle
			for p in piezas.values():p.info=detalle;p.actualizar()
		KEY_F6:
			for p in piezas.values():p.texto.visible=not p.texto.visible
		_:return
	get_viewport().set_input_as_handled()

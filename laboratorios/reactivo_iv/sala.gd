extends Node3D
const P=preload("res://laboratorios/reactivo_iv/pieza.gd")
const C=preload("res://laboratorios/reactivo_iv/circuito.gd")
const V=preload("res://laboratorios/reactivo_iv/obra.gd")
const F=preload("res://nucleo/fire_rune.tres")
const A=preload("res://nucleo/water_rune.tres")
const RUTA="res://laboratorios/reactivo_iv/Sala"
const TIT=["","Las pilas de la guardia","La lámpara del archivo","El pistón de los presos","El alambique de Hedra","La esclusa de la torre"]
const OBJ=["","Deja dos medidas en cada pila.","Enciende la lámpara con aceite y salva el tapiz.","Eleva el pistón con la presión de la caldera.","Recoge dos medidas de agua destilada.","Eleva el pistón y destila dos medidas sin perder el tejido."]
const AYUDA=["","Abre la válvula con E al lado o con un impacto. También puedes evaporar y rellenar por separado.","Sube el nivel de la cuba. Moja el tapiz antes de prender la lámpara. El aceite flota.","Con la válvula cerrada, añade agua y calienta la caldera en cualquier orden.","Moja el serpentín, llena la cuba y calienta el cobre. Abre la válvula para condensar.","Moja la tela antes de subir la presión. Con el pistón arriba, enfría el serpentín y abre la válvula."]
const PIEZAS=[[],["izq","llave","der"],["cuba","mecha","tela"],["cuba","horno","llave"],["cuba","horno","llave","frio"],["cuba","horno","llave","frio","tela"]]
const X=[[],[4,6,8],[4,6,8],[4,6,8],[3,5,7,9],[3,5,6,7,9]]
const NOMBRE={"izq":"Pila oeste","der":"Pila este","llave":"Válvula","mecha":"Lámpara","tela":"Tejido","horno":"Caldera","cuba":"Cuba","frio":"Serpentín"}
@export var numero:=1
var maquina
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
var ultimo:="Agua y Fuego   ·   E junto a una válvula para girarla"
var ui:=Label.new()
var estado:=Label.new()
var reloj:=0.
var jugador
var meta:=0.
var demora:=0.
var ultimo_pulso:=-1
func _enter_tree():
	Partida.carpeta="user://reactivo_iv/"
	Partida.ruta_flags_v1=Partida.carpeta+"flags.json"
	Partida.ruta_misiones_v1=Partida.carpeta+"misiones.json"
	Flags.nuevo()
	Estado.nuevo()
func _ready():call_deferred("montar")
func contar(_gs:Array):
	if not resuelta:lanzamientos+=1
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
	maquina=C.new(numero)
	for i in PIEZAS[numero].size():
		var id:String=PIEZAS[numero][i]
		var p=P.new()
		p.rol=id
		p.nombre_local=NOMBRE[id]
		p.iniciar({"tela":"tela","mecha":"aceite","cuba":"agua","izq":"agua","der":"agua"}.get(id,"metal"),Vector2i(X[numero][i],5),false)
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
	print("IV_LISTO ",numero)
func reaccion(p,r,el):
	ultimo=NOMBRE[p.rol]+" · "+r.substr(0,1).to_upper()+r.substr(1)
	PlayLog.event("mi_reaccion",{"sala":numero,"pieza":p.rol,"resultado":r,"elemento":el})
func recibir(p,el:String,h):
	var id:String=p.rol
	if el not in ["agua","fuego"]:
		ultimo="Prueba con un solo elemento"
		return
	if id=="tela":
		p.material(A if el=="agua" else F,el)
	else:
		var r:String=maquina.tocar(id,el)
		if id=="mecha" and maquina.arde and not p.estado.base.ardiendo:p.material(F,"fuego")
		else:p.responder(r,el)
		if numero==2 and maquina.arde and not piezas.mecha.estado.base.ardiendo:piezas.mecha.material(F,"fuego")
		if maquina.escape>0:obra.nube(p)
	if h and h.resuena>0 and h.get_instance_id()!=ultimo_pulso:
		ultimo_pulso=h.get_instance_id()
		for q in piezas.values():
			if q!=p and q.position.distance_to(p.position)<2.6 and q.rol!="llave" and q.estado.integridad>0:recibir(q,el,null)
	PlayLog.event("iv_contacto",{"sala":numero,"pieza":id,"elemento":el,"circuito":maquina.datos()})
func salud()->int:
	return ceili(piezas.tela.estado.integridad) if piezas.has("tela") else -1
func usar():
	if not piezas.has("llave"):return
	if jugador.global_position.distance_to(piezas.llave.global_position)>3.45:
		ultimo="Acércate a la válvula o golpéala con un hechizo"
		return
	maquina.llave()
	ultimo=maquina.ultima
	PlayLog.event("iv_valvula",{"sala":numero,"abierta":maquina.paso})
func _physics_process(dt):
	if not lista or cerrar:return
	tiempo+=dt
	maquina.tick(dt)
	if maquina.pulso:
		demora=1.35
		ultimo="El calor avanza hacia el tejido"
	if demora>0:
		demora=maxf(0.,demora-dt)
		if demora==0 and salud()>0:
			var r=piezas.tela.material(F,"fuego")
			PlayLog.event("ii_transferencia",{"causa":"Radiación del cobre","resultado":r})
	var bien:bool=maquina.listo() and demora==0 and (salud()==-1 or (salud()>0 and not piezas.tela.estado.base.ardiendo))
	meta=move_toward(meta,1. if bien else 0.,dt*1.25)
	if meta>=1. and not resuelta:
		resuelta=true
		logro=salud()
		PlayLog.event("ii_solucion",{"sala":numero,"lanzamientos":lanzamientos,"via":maquina.ruta,"salud":logro,"pistas":pistas,"circuito":maquina.datos()})
	obra.mover(dt)
	reloj-=dt
	if reloj<=0:
		reloj=.12
		refrescar()
func refrescar():
	if not lista:return
	var m=maquina
	ui.text="GONDEMUNDE     ·     %02d / 05     ·     %s\n%s\nRe Pág / Av Pág   Salas      Inicio   Repetir      Fin   Pista      F7   Datos"%[numero,TIT[numero],OBJ[numero]]
	var barra:=""
	match numero:
		1:barra="Oeste %.1f / 2     ·     Este %.1f / 2"%[m.tanque.agua,m.b]
		2:barra="Agua %.1f    ·    %s"%[m.tanque.agua,"Lámpara consumida" if m.listo() else ("Arde" if m.arde else ("Lámpara lista" if m.aceite>0 else "Aceite en la cuba"))]
		_:
			barra="Agua %.1f     ·     Calor %d %%     ·     Presión %d %%"%[m.tanque.agua,roundi(m.energia*100/4.5),roundi(m.presion*100)]
			if numero!=4:barra+="     ·     Pistón "+("arriba" if m.piston else "abajo")
			if numero>=4:barra+="     ·     Destilado %.1f / 2"%m.tanque.condensada
	if salud()>=0:barra+="     ·     Tejido %d %%"%salud()
	var aviso:String="Tejido perdido · Inicio para repetir" if salud()==0 else ultimo
	if demora>0:aviso="¡El calor se acerca al tejido!"
	elif m.escape>0 and m.paso and numero>=3:aviso="Escapa vapor · falta refrigeración"
	estado.text=("✓ Resuelta   ·   " if resuelta else "")+barra+"\n"+aviso
	if detalle:estado.text+="\nEntradas %.2f   ·   Vapor %.2f   ·   Salidas %.2f   ·   Balance %.3f   ·   Tiros %d"%[m.entrada,m.tanque.vapor,m.salida,m.balance(),lanzamientos]
	if ayuda:estado.text+="\n"+AYUDA[numero]
	for l in [ui,estado]:
		l.reset_size()
		if l==estado:l.position.y=get_viewport().get_visible_rect().size.y-146-l.size.y
		l.position.x=maxf(0,(get_viewport().get_visible_rect().size.x-l.size.x)*.5)
func salir(motivo):
	if cerrar or not lista:return
	cerrar=true
	PlayLog.event("mi_salida",{"sala":numero,"motivo":motivo,"segundos":tiempo,"resuelta":resuelta,"conservacion":salud(),"circuito":maquina.datos()})
func _exit_tree():salir("cerrar")
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:salir("cerrar")
func _input(e):
	if not lista or cerrar or not e is InputEventKey or not e.pressed or e.echo:return
	match e.keycode:
		KEY_HOME,KEY_PAGEUP,KEY_PAGEDOWN:
			var n:=wrapi(numero+int(e.keycode==KEY_PAGEDOWN)-int(e.keycode==KEY_PAGEUP),1,6)
			salir("reinicio" if n==numero else "cambio")
			get_tree().paused=false
			get_tree().call_deferred("change_scene_to_file",RUTA+str(n)+".tscn")
		KEY_E:usar()
		KEY_END:
			ayuda=not ayuda
			if ayuda:pistas+=1
			PlayLog.event("mi_pista",{"sala":numero,"total":pistas,"abre":ayuda})
		KEY_F7:detalle=not detalle
		KEY_F6:
			for p in piezas.values():p.texto.visible=not p.texto.visible
		_:return
	get_viewport().set_input_as_handled()

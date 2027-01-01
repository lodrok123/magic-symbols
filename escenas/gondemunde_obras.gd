extends Node3D
## LAS OBRAS DE GONDEMUNDE Y LA PUERTA DE LA TORRE DE HEDRA (21/12/2026, ruta hasta el pantano, bloque 2). Hijo de Ruinas 01 (escenas/ruinas01_mundo.gd), junto al estudio.
## Las piezas de puzle están en el mapa (mundo/datos_nivel/mapas/Ruinas_01.txt); este guion hace lo que el mapa no sabe decir:
##   · las TRES OBRAS son flags que se guardan (ruinas01.obras.molino | pozo | antorchas). Cada una cambia el sitio en cuanto se completa y ya está así al volver:
##       molino      fuego a las zarzas de la acequia + agua a la pila → la acequia corre, la pila y el surtidor manan, la rueda gira;
##       pozo        22/12: el aljibe de la Prisión Moura (nivel GondPrision) lleno → el agua del pozo del claustro sube hasta el brocal al llegar;
##       antorchas   los cuatro braseros del corredor de la cárcel encendidos (los dos primeros abren además la reja de la quinta celda).
##   · la PUERTA DE LA TORRE (pie de la rampa) enseña un cerrojo por obra y se abre con las tres; cruzarla lleva al nivel GondTorre (22/12; antes, a salas de este mapa).

const Torre=preload("res://escenas/gondemunde_torre.gd")
const Hedra=preload("res://escenas/gondemunde_hedra.gd")

const F_MOLINO:="ruinas01.obras.molino"
const F_POZO:="ruinas01.obras.pozo"
const F_ANTORCHAS:="ruinas01.obras.antorchas"
const F_ZARZAS:="ruinas01.molino.zarzas"
const F_UMBRAL:="ruinas01.umbral.abierto"
## 23/12/2026 (playtest de Pablo en el umbral: «no sé el propósito de esta sala»): pisar la losa del peso sin que ceda dice qué le falta y dónde está. Con la tierra ya ganada, solo qué hacer.
const F_TIERRA:="gondtorre.gs_cima.tierra"
const AVISO_LOSA_SIN:="La losa no cede: pide el peso de la tierra.\nSu sello está en lo alto de la Torre de Hedra."
const AVISO_LOSA_CON:="La losa pide más peso que el tuyo:\nponle encima un suelo o un muro de tierra."
const T_AVISO_LOSA:=5.0
const REPITE_AVISO_LOSA:=14.0
const F_ATAJO:="gondterrazas.b3.atajo"      ## 27/12: el portillo de la fachada de la cárcel se abre al cruzarlo desde Las terrazas secas
const AVISO_ATAJO:="Atrancado por el otro lado.\nDa a las terrazas, detrás de las casas."
const OBRAS:Array[String]=[F_MOLINO,F_POZO,F_ANTORCHAS]
const F_POZO_VISTO:="ruinas01.obras.pozo_visto"      ## 22/12: el agua sube la primera vez que se ve el pozo después de llenar el aljibe (la obra se hace en otro nivel)
const NIVEL_TORRE:="GondTorre:inicio"
const T_VER_POZO:=1.2                   ## s desde que se llega al claustro hasta que el agua empieza a subir
const T_POZO:=3.0                       ## s que tarda en subir el agua del pozo
const T_PUERTA:=1.6                     ## s que tarda en girar la hoja de la puerta
const RADIO_PUERTA:=1.9               ## u: a cuánto de la puerta abierta se entra a la torre
const REARME_PUERTA:=0.9               ## u más allá del radio que hay que alejarse para que la puerta vuelva a tragar
const ARCO_PUERTA:=-1.75                ## rad que gira la hoja al abrirse (hacia la calle)
const COLOR_ABIERTO:=Color(.35,1.0,.78)
const BRASEROS:Array[String]=["ant_a","ant_b","ant_c","ant_d"]
const F_BRASERO:="ruinas01.brasero."      ## 22/12: + id. Cada brasero que se enciende se recuerda: al volver de la prisión, de la torre o de una casa siguen ardiendo los que estaban
const DESPLAZAR:={"ant_a":-1.75,"ant_b":-1.75,"ant_c":-1.75,"ant_d":1.75}      ## x a la que se acercan al muro del corredor (las casillas son más anchas que el pasillo)
const ZARZAS:Array[String]=["za","zb"]
const X_ACEQUIA:=3.08                   ## x del estudio por donde corre la acequia

var estudio:Node3D
var mundo:Node
var pz:Node
var jugador:Node3D
var listo:=false
var viajando:=false                      ## ya se ha cruzado la puerta de la torre
var pozo_nivel:=0.
var _t:=0.
var _puerta_armada:=true
var _hoja:Node3D
var _pestillos:Array[Node3D]=[]
var _pestillo_cerrado:Array[Vector3]=[]
var _luces_cerrojo:Array[OmniLight3D]=[]
var _recorrido:=.3
var _abierta_puerta:=false
var _t_losa:=0.                         ## s hasta que la losa pueda volver a avisar
var avisos_losa:=0                      ## (las pruebas)


func preparar(p_estudio:Node3D,p_mundo:Node):
	estudio=p_estudio
	mundo=p_mundo
	name="ObrasGondemunde"
	_construir_puerta()
	_luces_de_casas()


func _ready():
	set_process(true)


## Las piezas del mapa las monta Puzle3D un fotograma después: se espera a que estén.
func _process(dt:float):
	if not listo:
		pz=mundo.get_node_or_null("Puzles")
		jugador=Puzle3D.jugador_nodo(get_tree(),mundo) if pz!=null else null
		if pz!=null and jugador!=null and pz.nodo("rj_celda")!=null and pz.nodo("rj_u1")!=null:
			_iniciar()
		return
	_t-=dt
	if _t>0.:
		return
	_t=.1
	_vigilar()


func _iniciar():
	listo=true
	for id in BRASEROS:
		var b:=pz.nodo(id) as Node3D
		if b!=null:
			b.global_position.x=estudio.global_position.x+float(DESPLAZAR[id])
	for id in ZARZAS:
		var z:=pz.nodo(id) as Node3D
		if z!=null:
			z.global_position.x=estudio.global_position.x+X_ACEQUIA
	# Lo que ya dice su aspecto (el estudio pinta pila, acequia y rueda) no necesita la pieza de la maqueta.
	for id in ["luces_celda","luces_todas","pila_agua"]:
		var n:=pz.nodo(id) as Node3D
		if n!=null:
			n.visible=false
	_poner_atajo()
	Flags.i().flag_cambio.connect(_al_cambiar_flag)
	_aplicar_todo(true)


## El atajo atrancado: la E junto al portillo lo dice en vez de viajar.
var _atajo:SalidaNivel3D
func _poner_atajo():
	_atajo=pz.nodo("a_terrazas_arriba") as SalidaNivel3D
	if _atajo!=null:
		_atajo.modo=SalidaNivel3D.MODO_USAR if tiene(F_ATAJO) else "atrancada"


func _unhandled_input(ev:InputEvent):
	if _atajo==null or _atajo.modo!="atrancada" or not ev.is_action_pressed("interactuar",false) or not _atajo.cerca():
		return
	var lz:=get_tree().get_first_node_in_group("spellcaster")
	if lz!=null and lz.has_method("avisar"):
		lz.call("avisar",AVISO_ATAJO,Color(1,.9,.6),Color(0,0,0,.9),T_AVISO_LOSA)
	get_viewport().set_input_as_handled()


func _al_cambiar_flag(nombre:String,_v:Variant):
	if nombre==F_MOLINO or nombre==F_POZO or nombre==F_ANTORCHAS or nombre==F_ZARZAS:
		_aplicar_todo(false)
	if nombre==F_UMBRAL:
		_poner_umbral()


func tiene(f:String)->bool:
	return Flags.i().tiene(f)


func obras_hechas()->int:
	var n:=0
	for f in OBRAS:
		if tiene(f):
			n+=1
	return n


## El portón de roble del umbral no se dibuja (la reja de la ruta ocupa su sitio y se ve); la plancha de hierro del fondo se quita al abrirse el umbral.
func _poner_umbral():
	var sec:Dictionary=estudio.get("secciones")
	if sec.has("UmbralRoble"):
		(sec["UmbralRoble"] as Node3D).visible=false
	if sec.has("UmbralHierro"):
		(sec["UmbralHierro"] as Node3D).visible=not tiene(F_UMBRAL)


func _aplicar_todo(al_montar:bool):
	_poner_umbral()
	# molino
	estudio.call("poner_molino",tiene(F_MOLINO))
	if tiene(F_ZARZAS) or tiene(F_MOLINO):
		for id in ZARZAS:
			var z:=pz.nodo(id) as Node3D
			if z!=null and is_instance_valid(z) and al_montar:
				Terreno3D.liberar_celda(Terreno3D.celda_de(z.global_position))
				z.queue_free()
	# pozo
	var meta:=1. if tiene(F_POZO) else 0.
	if al_montar and meta>0. and not tiene(F_POZO_VISTO):
		estudio.call("poner_pozo",0.)
		var tv:=create_tween()
		tv.tween_interval(T_VER_POZO)
		tv.tween_method(_subir_pozo,0.,meta,T_POZO)
		tv.tween_callback(func():Flags.i().poner(F_POZO_VISTO))
	elif al_montar:
		pozo_nivel=meta
		estudio.call("poner_pozo",meta)
	elif meta>pozo_nivel:
		var tw:=create_tween()
		tw.tween_method(_subir_pozo,pozo_nivel,meta,T_POZO)
	# antorchas
	for id in BRASEROS:
		if tiene(F_ANTORCHAS) or (al_montar and tiene(F_BRASERO+id)):
			var b:Node=pz.nodo(id)
			if b!=null and is_instance_valid(b) and not bool(b.get("is_lit")):
				b.call_deferred("encender_llama")
	# puerta de la torre
	for k in 3:
		_poner_cerrojo(k,tiene(OBRAS[k]))
	var todas:=obras_hechas()==3
	if todas and not _abierta_puerta:
		_abierta_puerta=true
		if al_montar:
			_hoja.rotation.y=ARCO_PUERTA
		else:
			var tw2:=create_tween()
			tw2.tween_property(_hoja,"rotation:y",ARCO_PUERTA,T_PUERTA).set_trans(Tween.TRANS_SINE)
	elif not todas:
		_abierta_puerta=false
		_hoja.rotation.y=0.


func _subir_pozo(v:float):
	pozo_nivel=v
	estudio.call("poner_pozo",v)


## 22/12/2026: las ocho casas del barrio se abren (GondCasas) y tienen luz encendida sobre la puerta. (x, z, giro) = las de `_barrio`.
const CASAS:Array[Vector3]=[Vector3(-5.25,10.15,.11),Vector3(5.25,10.15,-.11),Vector3(-4.9,1.51,.14),Vector3(6.66,1.51,-.14),
	Vector3(-13.76,12.85,.53),Vector3(13.76,12.85,-.53),Vector3(-13.8,5.54,.73),Vector3(13.8,5.54,-.73)]

func _luces_de_casas():
	for c in CASAS:
		var l:=OmniLight3D.new()
		l.name="LuzCasa"
		l.light_color=Color(1.,.72,.36)
		l.light_energy=1.3
		l.omni_range=3.4
		l.position=Vector3(c.x,1.75,c.y)+Basis(Vector3.UP,c.z)*Vector3(0,0,.95)
		estudio.add_child(l)


# ---------------------------------------------------------------------------------------------------------------------
#  La puerta de la torre
# ---------------------------------------------------------------------------------------------------------------------

func _poner_cerrojo(k:int,hecho:bool):
	var p:Node3D=_pestillos[k]
	if p!=null:
		p.position=_pestillo_cerrado[k]-(Vector3(_recorrido,0.,0.) if hecho else Vector3.ZERO)
	_luces_cerrojo[k].light_energy=1.4 if hecho else 0.


func _construir_puerta():
	var raiz:=Node3D.new()
	raiz.name="PuertaTorre"
	raiz.transform=Hedra.RAMPA
	estudio.add_child(raiz)
	var madera:=StandardMaterial3D.new()
	madera.albedo_color=Color(.165,.079,.031)
	madera.roughness=.9
	var hierro:=StandardMaterial3D.new()
	hierro.albedo_color=Color(.06,.06,.065)
	hierro.metallic=.6
	hierro.roughness=.5
	# La hoja gira sobre su bisagra (la jamba izquierda).
	_hoja=Node3D.new()
	_hoja.name="Hoja"
	_hoja.position=Vector3(-Torre.PUERTA_ANCHO,0.,Torre.PUERTA_Z)
	raiz.add_child(_hoja)
	var ancho:=Torre.PUERTA_ANCHO*2.
	var panel:=MeshInstance3D.new()
	var caja:=BoxMesh.new()
	caja.size=Vector3(ancho,3.3,.2)
	panel.mesh=caja
	panel.material_override=madera
	panel.position=Vector3(ancho*.5,1.65,0.)
	_hoja.add_child(panel)
	for y in [.55,1.65,2.75]:
		var barra:=MeshInstance3D.new()
		var b:=BoxMesh.new()
		b.size=Vector3(ancho*.96,.14,.26)
		barra.mesh=b
		barra.material_override=hierro
		barra.position=Vector3(ancho*.5,y,0.)
		_hoja.add_child(barra)
	# Los tres cerrojos en la hoja, a la altura de la vista: molino, pozo y antorchas, de izquierda a derecha. Son los del juego (el cerrojo de las lógicas, `AcueductoMeshy`):
	# con la obra por hacer, el pestillo echado y sin luz; hecha, el pestillo recogido y una luz verde azulada.
	for k in 3:
		var base:=Node3D.new()
		base.name="Cerrojo%d"%k
		base.position=Vector3(ancho*.5+(k-1)*.78,2.25,.12)
		base.rotation.y=PI                       # el -Z del modelo mira a la calle (+Z de la rampa)
		_hoja.add_child(base)
		var pestillo:Node3D=null
		var recorrido:=.3
		if AcueductoMeshy.hay("cerrojo"):
			var mc:Dictionary=AcueductoMeshy.m("cerrojo")
			var kk:float=.55/float(mc["alto"])
			var modelo:Node3D=AcueductoMeshy.pieza("cerrojo")
			base.add_child(modelo)
			modelo.transform=Transform3D(Basis(Vector3.UP,PI)*Basis.from_scale(Vector3(kk,kk,kk)),Vector3.ZERO)
			pestillo=modelo.find_child("pestillo",true,false) as Node3D
			recorrido=float(mc["pestillo_recorrido"])
		else:
			var caja_c:=MeshInstance3D.new()
			var bm:=BoxMesh.new()
			bm.size=Vector3(.34,.42,.2)
			caja_c.mesh=bm
			caja_c.material_override=hierro
			base.add_child(caja_c)
			pestillo=MeshInstance3D.new()
			var pm:=BoxMesh.new()
			pm.size=Vector3(.42,.1,.1)
			(pestillo as MeshInstance3D).mesh=pm
			(pestillo as MeshInstance3D).material_override=hierro
			pestillo.position=Vector3(0,.08,-.06)
			base.add_child(pestillo)
		_pestillos.append(pestillo)
		_pestillo_cerrado.append(pestillo.position if pestillo!=null else Vector3.ZERO)
		_recorrido=recorrido
		var lampara:=OmniLight3D.new()
		lampara.light_color=COLOR_ABIERTO
		lampara.light_energy=0.
		lampara.omni_range=1.6
		lampara.position=Vector3(0,.1,-.35)
		base.add_child(lampara)
		_luces_cerrojo.append(lampara)
	var luz:=OmniLight3D.new()
	luz.position=Vector3(0,3.2,Torre.PUERTA_Z+1.2)
	luz.light_color=Color(1.,.75,.5)
	luz.light_energy=.8
	luz.omni_range=4.
	raiz.add_child(luz)


## Da por hechas las tres obras (las pruebas de camino suponen resueltos los puzles: aquí se juegan en prueba_ruinas01_recorrido.gd).
func completar_obras():
	for f in OBRAS:
		Flags.i().poner(f)


func puerta_abierta()->bool:
	return _abierta_puerta


## La jugadora sobre la losa del umbral con la reja cerrada: su peso no basta.
func _vigilar_losa():
	_t_losa-=.1
	if _t_losa>0. or tiene(F_UMBRAL) or not is_instance_valid(jugador):
		return
	var losa:=pz.nodo("peso") as Node3D
	if losa==null or Terreno3D.celda_de(jugador.global_position)!=Terreno3D.celda_de(losa.global_position):
		return
	_t_losa=REPITE_AVISO_LOSA
	avisos_losa+=1
	var lz:=get_tree().get_first_node_in_group("spellcaster")
	if lz!=null and lz.has_method("avisar"):
		lz.call("avisar",AVISO_LOSA_CON if tiene(F_TIERRA) else AVISO_LOSA_SIN,Color(1,.9,.6),Color(0,0,0,.9),T_AVISO_LOSA)


func _vigilar():
	_vigilar_losa()
	for id in BRASEROS:
		var b:Node=pz.nodo(id)
		if b!=null and is_instance_valid(b) and bool(b.get("is_lit")) and not tiene(F_BRASERO+id):
			Flags.i().poner(F_BRASERO+id)
	if viajando or not is_instance_valid(jugador) or not _abierta_puerta:
		return
	# La puerta de la torre, abierta, se cruza andando: lleva al nivel de la torre. No traga a quien aparece ya dentro del radio hasta que se aleja.
	var d:Vector3=jugador.global_position-estudio.to_global(Torre.puerta_pos())
	d.y=0.
	if d.length()>RADIO_PUERTA+REARME_PUERTA:
		_puerta_armada=true
	elif _puerta_armada and d.length()<=RADIO_PUERTA:
		_puerta_armada=false
		viajando=Niveles.ir_a(mundo,NIVEL_TORRE)

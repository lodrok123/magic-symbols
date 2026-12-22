extends Node3D
## LAS OBRAS DE GONDEMUNDE Y LA TORRE DA HEDRA (21/12/2026, ruta hasta el pantano, bloque 2). Hijo de Ruinas 01 (escenas/ruinas01_mundo.gd), junto al estudio.
## Las piezas de puzle están en el mapa (mundo/datos_nivel/mapas/Ruinas_01.txt); este guion hace lo que el mapa no sabe decir:
##   · las TRES OBRAS son flags que se guardan (ruinas01.obras.molino | pozo | antorchas). Cada una cambia el sitio en cuanto se completa y ya está así al volver:
##       molino      fuego a las zarzas de la acequia + agua a la pila → la acequia corre, la pila y el surtidor manan, la rueda gira;
##       pozo        el haz de agua llena el cubo del claustro → el agua del pozo sube hasta el brocal;
##       antorchas   los cuatro braseros del corredor de la cárcel encendidos (los dos primeros abren además la reja de la quinta celda).
##   · la PUERTA DE LA TORRE (pie de la rampa) enseña un cerrojo por obra y se abre con las tres;
##   · la TORRE POR DENTRO: planta baja, dos plantas y la cima, cada una una sala en casillas reales del mapa (escenas/gondemunde_torre.gd). La escalera es un fundido:
##     la jugadora pisa el tramo de escalera (más allá de la reja, que abre la cuba) y aparece en la planta de arriba; la escalera de bajada está al sur de cada sala.
## Todo se calcula desde la casilla donde está la jugadora (no hay estado de «planta» que se pueda quedar viejo al morir o recargar).

const Torre=preload("res://escenas/gondemunde_torre.gd")
const Hedra=preload("res://escenas/gondemunde_hedra.gd")

const F_MOLINO:="ruinas01.obras.molino"
const F_POZO:="ruinas01.obras.pozo"
const F_ANTORCHAS:="ruinas01.obras.antorchas"
const F_ZARZAS:="ruinas01.molino.zarzas"
const F_UMBRAL:="ruinas01.umbral.abierto"
const OBRAS:Array[String]=[F_MOLINO,F_POZO,F_ANTORCHAS]
const FILA_TORRE:=33                    ## desde esta fila del mapa son las salas de la torre
const T_FUNDIDO:=0.22                   ## s de cada medio fundido
const T_POZO:=3.0                       ## s que tarda en subir el agua del pozo
const T_PUERTA:=1.6                     ## s que tarda en girar la hoja de la puerta
const RADIO_PUERTA:=1.9               ## u: a cuánto de la puerta abierta se entra a la torre
const SALIDA_PUERTA:=1.9               ## u: dónde aparece la jugadora al salir de la torre, delante de la puerta
const REARME_PUERTA:=0.9               ## u más allá del radio que hay que alejarse para que la puerta vuelva a tragar
const ARCO_PUERTA:=-1.75                ## rad que gira la hoja al abrirse (hacia la calle)
const COLOR_ABIERTO:=Color(.35,1.0,.78)
const BRASEROS:Array[String]=["ant_a","ant_b","ant_c","ant_d"]
const DESPLAZAR:={"ant_a":-1.75,"ant_b":-1.75,"ant_c":-1.75,"ant_d":1.75}      ## x a la que se acercan al muro del corredor (las casillas son más anchas que el pasillo)
const ZARZAS:Array[String]=["za","zb"]
const PIEZAS_SALA:={"baja":["rj_baja","cb_baja"],"p1":["rj_p1","br_p1","pila_p1","cierre_p1"],"p2":["rj_p2","ba_p2","bb_p2","bc_p2","luces_p2"],"cima":["cofre_tierra"]}      ## piezas del mapa de cada sala (solo se ven con la jugadora dentro)
const X_ACEQUIA:=3.08                   ## x del estudio por donde corre la acequia

var estudio:Node3D
var mundo:Node
var pz:Node
var jugador:Node3D
var listo:=false
var en_transicion:=false
var pozo_nivel:=0.
var _t:=0.
var _armada:=true
var _puerta_armada:=true
var _velo:ColorRect
var _hoja:Node3D
var _pestillos:Array[Node3D]=[]
var _pestillo_cerrado:Array[Vector3]=[]
var _luces_cerrojo:Array[OmniLight3D]=[]
var _recorrido:=.3
var _abierta_puerta:=false
var _disparos:Dictionary={}              ## casilla → [planta de llegada, casilla de llegada] (escaleras)
var _rotulos:Dictionary={}               ## casilla → rótulo «Subir/Bajar/Salir» de la escalera
var veces_planta:int=0                   ## cuántos cambios de planta se han hecho (las pruebas)


func preparar(p_estudio:Node3D,p_mundo:Node):
	estudio=p_estudio
	mundo=p_mundo
	name="ObrasGondemunde"
	_construir_puerta()
	_construir_escaleras()
	_construir_velo()


func _ready():
	set_process(true)


## Las piezas del mapa las monta Puzle3D un fotograma después: se espera a que estén.
func _process(dt:float):
	if not listo:
		pz=mundo.get_node_or_null("Puzles")
		jugador=Puzle3D.jugador_nodo(get_tree(),mundo) if pz!=null else null
		if pz!=null and jugador!=null and pz.nodo("rj_celda")!=null and pz.nodo("rj_u1")!=null and pz.nodo("cb_baja")!=null:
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
	Flags.i().flag_cambio.connect(_al_cambiar_flag)
	_aplicar_todo(true)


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
	if al_montar:
		pozo_nivel=meta
		estudio.call("poner_pozo",meta)
	elif meta>pozo_nivel:
		var tw:=create_tween()
		tw.tween_method(_subir_pozo,pozo_nivel,meta,T_POZO)
	# antorchas
	if tiene(F_ANTORCHAS):
		for id in BRASEROS:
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


# ---------------------------------------------------------------------------------------------------------------------
#  Las escaleras de la torre
# ---------------------------------------------------------------------------------------------------------------------

func _construir_escaleras():
	_disparos.clear()
	var pares:=[["baja","p1"],["p1","p2"],["p2","cima"]]
	for par in pares:
		_disparos[Torre.casilla(par[0],Torre.COL_C,0)]={"a":par[1],"llega":Torre.casilla(par[1],Torre.COL_C,6),"texto":"Subir"}
		_disparos[Torre.casilla(par[1],Torre.COL_C,7)]={"a":par[0],"llega":Torre.casilla(par[0],Torre.COL_C,2),"texto":"Bajar"}
	_disparos[Torre.casilla("baja",Torre.COL_C,7)]={"a":"fuera","llega":Vector2i(-1,-1),"texto":"Salir"}
	for c in _disparos:
		var d:Dictionary=_disparos[c]
		var rotulo:=Label3D.new()
		rotulo.text=("↑ " if d.texto=="Subir" else "↓ ")+String(d.texto)
		rotulo.font_size=40
		rotulo.pixel_size=.008
		rotulo.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		rotulo.modulate=Color(.95,.85,.6)
		rotulo.position=Torre.centro(c.x,c.y)+Vector3(0,.5,0)
		rotulo.name="Escalera_%d_%d"%[c.x,c.y]
		estudio.add_child(rotulo)
		_rotulos[c]=rotulo


func _construir_velo():
	var capa:=CanvasLayer.new()
	capa.layer=90
	add_child(capa)
	_velo=ColorRect.new()
	_velo.color=Color(0,0,0,0)
	_velo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_velo)


func _celda_jugador()->Vector2i:
	return Terreno3D.celda_de(jugador.global_position) if is_instance_valid(jugador) else Vector2i(-9999,-9999)


## ¿Está la jugadora dentro de la torre (en alguna de sus salas)?
func dentro_de_la_torre()->bool:
	return _celda_jugador().y>=FILA_TORRE


## Solo se VE la planta donde está la jugadora (y ninguna en la calle, donde no se ven): desde la cima no puede asomar otra sala. Es solo la vista: choques y lógica siguen donde estaban.
## Se pone en cada pasada de _vigilar y justo al llegar (con el negro del fundido), así que vale también al cargar y al morir, que solo cambian la casilla.
func _ver_planta():
	var salas:Dictionary=estudio.get_meta("torre_salas",{})
	var ids:Array[String]=["baja","p1","p2","cima"]
	var aqui:=planta()
	for c in _rotulos:
		var rot:=_rotulos[c] as Node3D
		if is_instance_valid(rot):
			rot.visible=(_planta_de(c)==aqui)
	for i in ids.size():
		var ver:bool=(i==aqui)
		for n in (salas.get(ids[i],[]) as Array):
			if is_instance_valid(n) and (n as Node3D).visible!=ver:
				(n as Node3D).visible=ver
		for id in (PIEZAS_SALA[ids[i]] as Array):
			var p:=pz.nodo(id) as Node3D if pz!=null else null
			if p!=null and is_instance_valid(p) and p.visible!=ver:
				p.visible=ver


## La planta donde está: -1 fuera, 0 baja, 1, 2 y 3 la cima.
func planta()->int:
	return _planta_de(_celda_jugador())


func _planta_de(c:Vector2i)->int:
	if c.y<FILA_TORRE:
		return -1
	var ids:Array[String]=["baja","p1","p2","cima"]
	for i in ids.size():
		var o:Vector2i=Torre.SALAS[ids[i]]
		if Rect2i(o,Vector2i(Torre.ANCHO_S,Torre.ALTO_S)).has_point(c):
			return i
	return -1


## Los enlaces REALES entre zonas del mapa que no se andan: las escaleras (_disparos) y la puerta de la torre (solo con las tres obras hechas). Los usa herramientas/prueba_nivel_ruta.gd para saber qué se alcanza a pie.
## [{desde: casilla que se pisa, a: casilla a la que lleva, abierto: ¿vale ahora?}]
func enlaces()->Array:
	var r:Array=[]
	for c in _disparos:
		var d:Dictionary=_disparos[c]
		if String(d.a)=="fuera":
			var p:=Torre.puerta_pos()+Hedra.RAMPA.basis*Vector3(0,0,SALIDA_PUERTA)
			r.append({"desde":c,"a":Terreno3D.celda_de(estudio.to_global(Vector3(p.x,0.,p.z))),"abierto":true})
		else:
			r.append({"desde":c,"a":d.llega,"abierto":true})
	r.append({"desde":Terreno3D.celda_de(estudio.to_global(Torre.puerta_pos())+Vector3(0,0,.9)),"a":Torre.casilla("baja",Torre.COL_C,6),"abierto":_abierta_puerta})
	return r


## Da por hechas las tres obras (las pruebas de camino suponen resueltos los puzles: aquí se juegan en prueba_ruinas01_recorrido.gd).
func completar_obras():
	for f in OBRAS:
		Flags.i().poner(f)


func puerta_abierta()->bool:
	return _abierta_puerta


func _vigilar():
	if is_instance_valid(jugador):
		_ver_planta()
	if en_transicion or not is_instance_valid(jugador):
		return
	var c:=_celda_jugador()
	if _disparos.has(c):
		if _armada:
			_armada=false
			_usar_escalera(_disparos[c])
		return
	_armada=true
	# La puerta de la torre, abierta, se cruza andando.
	if _abierta_puerta and c.y<FILA_TORRE:
		var d:Vector3=jugador.global_position-estudio.to_global(Torre.puerta_pos())
		d.y=0.
		# Al salir de la torre se aparece a SALIDA_PUERTA de la puerta, dentro del radio: no se vuelve a entrar hasta alejarse REARME_PUERTA más.
		if d.length()>RADIO_PUERTA+REARME_PUERTA:
			_puerta_armada=true
		elif _puerta_armada and d.length()<=RADIO_PUERTA:
			_puerta_armada=false
			ir_a_casilla(Torre.casilla("baja",Torre.COL_C,6),Vector3(0,0,-1))


func _usar_escalera(d:Dictionary):
	if String(d.a)=="fuera":
		_puerta_armada=false
		var p:=Torre.puerta_pos()+Hedra.RAMPA.basis*Vector3(0,0,SALIDA_PUERTA)
		_ir_a(estudio.to_global(Vector3(p.x,0.,p.z)),estudio.global_transform.basis*(Hedra.RAMPA.basis*Vector3(0,0,1)))
		return
	var c:Vector2i=d.llega
	var mira:=Vector3(0,0,-1) if d.texto=="Subir" else Vector3(0,0,1)
	ir_a_casilla(c,mira)


## Lleva a la jugadora a una casilla del mapa con un fundido.
func ir_a_casilla(c:Vector2i,mira:Vector3=Vector3(0,0,-1)):
	_ir_a(Terreno3D.centro_de(c,Terreno3D.y_pies(c)),mira)


func _ir_a(p:Vector3,mira:Vector3):
	if en_transicion:
		return
	en_transicion=true
	veces_planta+=1
	var tw:=create_tween()
	tw.tween_property(_velo,"color:a",1.,T_FUNDIDO)
	await tw.finished
	if is_instance_valid(jugador):
		var c:=Terreno3D.celda_de(p)
		p.y=Terreno3D.y_pies(c)
		if mundo.has_method("ir_a"):
			mundo.call("ir_a",c)
		var pj:Node3D=jugador.get("pj") as Node3D
		if pj!=null:
			pj.position=p
		jugador.position=p
		_ver_planta()
		if jugador.has_method("mirar_hacia"):
			jugador.call("mirar_hacia",mira)
		if pj!=null and pj.has_method("mirar"):
			pj.call("mirar",mira,1.)
	_armada=false
	var tw2:=create_tween()
	tw2.tween_property(_velo,"color:a",0.,T_FUNDIDO)
	await tw2.finished
	en_transicion=false

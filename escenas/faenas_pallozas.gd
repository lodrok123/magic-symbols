extends RefCounted
## 26/12/2026 · LOS OFICIOS DE LAS PALLOZAS, CON BUCLES QUE SE ENTIENDEN (docs/PLAN_PULIDO_ANIMACIONES_2026-12-26.md, fase 3).
## Cada faena es una historia corta con principio, acción y remate, y trabaja todo el cuerpo: espalda, cadera y manos en la herramienta. Quien estaba de espaldas a la
## cámara ahora se ve de frente o de lado. Todo sale de `t` (0-1): lo que se repite da vueltas ENTERAS dentro del periodo, así que el bucle cierra sin salto.
## Solo es imagen: ni cuerpos físicos, ni conversación, ni tienda cambian. Interruptor: `BUCLES` en rutinas_pallozas.gd.
const PAN_CRUDO := "f3e3c2"
const HARINA := "fffaf0"
const ESTIRA := 1.32
var c: Node3D                      ## la RutinasCasa: pone las piezas y las manos

static func s(a: float, b: float, t: float) -> float:
	return smoothstep(a,b,t)

## Sube entre a y b, se queda, y baja entre d y e.
static func v(a: float, b: float, d: float, e: float, t: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(d,e,t))

## Arco 0-1-0 entre a y b.
static func arco(a: float, b: float, t: float) -> float:
	return sin(PI*clampf((t-a)/(b-a),0.,1.))

func preparar(casa: Node3D) -> void:
	c=casa
	for i in c.vecinos.size():
		var r: Dictionary=c.vecinos[i]
		r.pose.estira=ESTIRA
		if has_method("_monta_"+r.oficio): call("_monta_"+r.oficio,r)
		# Cada uno empieza por un punto distinto de su faena.
		r.tiempo=r.periodo*fmod(.13+i*.37+c.indice*.21,1.)

func _sitio(r: Dictionary, p: Vector3, yaw: float, periodo: float) -> void:
	r.base=p
	r.actor.position=p
	r.yaw=deg_to_rad(yaw)
	r.actor.rotation.y=r.yaw
	r.periodo=periodo

func _tarima(p: Vector3, ancho: float, fondo: float) -> void:
	c._caja(Vector3(p.x,(.32+p.y-.045)*.5,p.z),Vector3(ancho*.88,p.y-.045-.32,fondo*.88),"8f562e")
	c._caja(Vector3(p.x,p.y-.0225,p.z),Vector3(ancho,.045,fondo),"b27545")

## De coordenadas del vecino (metros, mirando a +Z) a la habitación.
func _de(r: Dictionary, x: float, y: float, z: float) -> Vector3:
	return r.actor.position+r.actor.basis*Vector3(x,y,z)

func _cuerpo(r: Dictionary, torso: Vector3, cadera:=Vector3.ZERO, mirar:=0., giro:=0.) -> void:
	# El reposo del vecino corriente ya va encorvado y la melena lo tapaba todo: se endereza y levanta la cara.
	if r.actor.oficio==0:
		torso.x-=.26
		mirar-=.42
	elif r.actor.oficio in [4,5]: mirar-=.28
	r.pose.torso=torso
	r.pose.cadera=cadera
	# La cara no se hunde con la espalda: se ve desde la cámara.
	r.pose.inclinar=mirar-.5*maxf(0.,torso.x)
	r.pose.giro=giro

func avanzar(r: Dictionary, dt: float) -> void:
	r.tiempo+=dt
	if r.tiempo>=r.periodo:
		r.tiempo-=r.periodo
		r.vueltas+=1
	var p=r.pose
	p.influence=minf(1.,p.influence+dt*4.)
	p.derecha=Vector3.ZERO
	p.izquierda=Vector3.ZERO
	_cuerpo(r,Vector3.ZERO)
	var yaw: float=call("_"+r.oficio,r,r.tiempo/r.periodo,dt)
	r.actor.rotation.y=lerp_angle(r.actor.rotation.y,yaw,minf(1.,dt*9.))

# ── Casa de Iria ────────────────────────────────────────────────────────────────

func _monta_amasar(r: Dictionary) -> void:
	# Detrás de la mesa y de frente; la artesa se acerca a su lado.
	_sitio(r,Vector3(.31,.56,-3.66),0,8.4)
	_tarima(Vector3(.27,.56,-3.7),.5,.4)
	for id in ["amasado","amasado_movil"]: c.enseres.get_node(id).position.z-=.17
	r.polvo=[]
	for i in 7: r.polvo.append(c._bola(Vector3.ZERO,Vector3.ONE*.03,HARINA))

func _amasar(r: Dictionary, t: float, _dt: float) -> float:
	var masa: Node3D=c.mecanismos.amasado.get_node("Masa")
	var u:=clampf(t/.56,0.,1.)*4.
	var n:=minf(floorf(u),3.)
	var k:=u-n
	var empuja:=v(.05,.42,.52,.78,k)                       # cuatro empujones con el peso del cuerpo
	var cuarto:=n+s(.6,.97,k)                              # y un cuarto de vuelta tras cada uno
	var alza:=v(.58,.655,.675,.70,t)                       # la levanta y ¡plaf!
	var plaf:=v(.69,.705,.72,.78,t)
	var harina:=v(.765,.83,.95,.995,t)
	var espolvorea:=v(.84,.865,.93,.955,t)
	var centro:=Vector3(.056,.037,0)
	var forma:=Vector3(1.22-.12*empuja+.2*plaf,1.45-.62*empuja-.5*plaf+.25*alza,1.22+.5*empuja+.2*plaf-.15*alza)
	c._girar(masa,centro,Basis.from_scale(forma)*Basis(Vector3.UP,cuarto*PI*.5))
	masa.position+=c.mecanismos.amasado.global_basis.inverse()*(c.global_basis*Vector3(0,.27*alza,.05*empuja))
	var p: Vector3=c._punto(masa,Vector3(.056,.06,0))
	var der: Vector3=p+Vector3(-.085,.045-.02*empuja,-.13+.16*empuja)
	var izq: Vector3=p+Vector3(.085,.045-.02*empuja,-.13+.16*empuja)
	# Al girar la masa, una mano tira y la otra empuja.
	var gira:=arco(.6,.97,k)*float(t<.56)
	der+=Vector3(-.03,.01,.10)*gira
	izq+=Vector3(.03,.01,-.03)*gira
	der=der.lerp(p+Vector3(-.12,-.01,0),alza)
	izq=izq.lerp(p+Vector3(.12,-.01,0),alza)
	var agita:=sin(t*TAU*34.)
	var cuenco:=Vector3(.05,1.02,-3.26)
	der=der.lerp(cuenco.lerp(p+Vector3(-.03+.05*agita,.25,.02),s(.82,.85,t)),harina)
	c._mano(r,der)
	c._mano(r,izq,true)
	for i in r.polvo.size():
		var cae:=fmod(t*28.+i*.43,1.)
		var lado:=Vector3(cos(i*2.4),0,sin(i*2.4))
		if plaf>.01:
			r.polvo[i].position=p+lado*(.12+.2*s(.69,.78,t))+Vector3.UP*(.02+.1*arco(.69,.78,t))
			r.polvo[i].scale=Vector3.ONE*.05*plaf
		else:
			r.polvo[i].position=der.lerp(p,cae)+lado*.06*cae
			r.polvo[i].scale=Vector3.ONE*.028*espolvorea
	_cuerpo(r,Vector3(.20+.26*empuja-.26*alza+.22*plaf-.06*harina,.16*sin(cuarto*PI*2.)*float(t<.56)-.12*harina,0),
		Vector3(0,-.03*empuja-.03*plaf+.02*alza,.03*empuja-.02),-.16)
	return r.yaw

func _monta_remover(r: Dictionary) -> void:
	# Al lado del caldero, subida a un escabel: con las dos manos en un cucharón largo.
	_sitio(r,Vector3(-.94,.6,-2.66),-60,8.)
	_tarima(Vector3(-.92,.6,-2.68),.42,.46)
	r.cuello.hide()
	r.mango.hide()
	r.cazo.scale=Vector3(.15,.08,.15)

func _remover(r: Dictionary, t: float, _dt: float) -> float:
	var prueba:=v(.64,.75,.86,.97,t)
	var a:=clampf(t/.64,0.,1.)*TAU*4.                      # cuatro vueltas enteras
	var giro:=Vector3(cos(a),0,sin(a))
	var punta:=Vector3(-1.69,1.05,-2.726)+giro*.2
	var mano: Vector3=Vector3(-1.19,1.36,-2.55)+giro*Vector3(.085,0,.1)
	var boca:=_de(r,.02,.60,.27)
	punta=punta.lerp(boca,prueba)+Vector3.UP*.12*arco(.64,.8,t)+Vector3.UP*.12*arco(.82,.97,t)
	mano=mano.lerp(_de(r,-.16,.50,.40),prueba)
	r.cazo.position=punta
	c._entre(r.cucharon,punta,mano+(mano-punta).normalized()*.13,.036)
	c._mano(r,mano+(punta-mano).normalized()*.03)
	c._mano(r,mano.lerp(punta,.2).lerp(_de(r,.17,.42,.14),s(.64,.72,t)*(1.-s(.90,.98,t))),true)
	var gusto:=v(.77,.8,.86,.92,t)
	_cuerpo(r,Vector3(.24-.09*giro.x*(1.-prueba)-.2*gusto,.12*giro.z*(1.-prueba),(.16*giro.z)*(1.-prueba)+.1*gusto*sin(t*TAU*14.)),
		Vector3(.03*giro.z,-.02+.015*giro.x,0)*(1.-prueba),.12-.25*gusto)
	return r.yaw

func _monta_hornear(r: Dictionary) -> void:
	# A un lado de la boca del horno: la pala entra y sale por delante, a la vista.
	_sitio(r,Vector3(1.84,.32,-2.24),140,9.6)
	r.crudo=c._bola(Vector3.ZERO,Vector3(.27,.13,.27),PAN_CRUDO)
	r.vaho=[]
	for i in 3: r.vaho.append(c._bola(Vector3.ZERO,Vector3.ZERO,"fff4e0"))

func _hornear(r: Dictionary, t: float, _dt: float) -> float:
	var dentro:=v(.07,.2,.47,.58,t)
	var cesta:=v(.62,.72,.80,.88,t)
	var vuelca:=v(.72,.76,.79,.83,t)
	var espera:=v(.2,.25,.42,.47,t)
	var pala:=Vector3(2.27,.80,-2.68).lerp(Vector3(2.28,.66,-3.26),dentro).lerp(Vector3(2.98,1.02,-2.28),cesta)
	pala+=Vector3(0,0,.03)*sin(t*TAU*10.)*espera            # la arrima un poco mientras se hace
	var mano: Vector3=Vector3(2.03,.86,-2.05).lerp(Vector3(2.13,.84,-2.50),dentro).lerp(Vector3(2.16,.9,-2.16),cesta)
	var eje:=(mano-pala).normalized()
	var lado:=eje.cross(Vector3.UP).normalized()
	r.pala.transform=Transform3D(Basis(eje,-1.1*vuelca)*Basis(lado,lado.cross(eje),-eje)*Basis.from_scale(Vector3(.34,.035,.36)),pala)
	c._entre(r.palo,pala,mano+eje*.2,.044)
	var hecho:=s(.26,.42,t)*(1.-s(.86,.9,t))
	var cae:=s(.75,.81,t)
	var pan:=pala+Vector3.UP*.085
	pan=pan.lerp(Vector3(3.1,.74,-2.25),cae)
	r.pan.position=pan
	r.pan.scale=Vector3(.3,.18,.3)*(hecho*(1.-s(.81,.86,t))+.0001)
	r.crudo.position=pala+Vector3.UP*.075
	r.crudo.scale=Vector3(.27,.12,.27)*((1.-s(.26,.38,t)) if t<.5 else s(.92,.965,t))+Vector3.ONE*.0001
	for i in r.vaho.size():
		var sube:=fmod(t*14.+i/3.,1.)
		r.vaho[i].position=pan+Vector3(.05*sin(i*2.+t*TAU*4.),.09+.24*sube,0)
		r.vaho[i].scale=Vector3.ONE*.055*sin(PI*sube)*v(.52,.56,.73,.77,t)
	# La mano libre pone la masa nueva en la pala.
	var pone:=v(.87,.93,.96,1.,t)
	c._mano(r,mano)
	c._mano(r,(mano+(pala-mano)*.24).lerp(pala+Vector3(-.12,.16,.1),pone),true)
	var tiron:=arco(.47,.6,t)
	_cuerpo(r,Vector3(.16+.34*dentro-.32*tiron,.2*cesta-.18*pone,0),Vector3(0,-.05*dentro,.06*dentro-.05*tiron),.05+.1*espera)
	return r.yaw-.62*cesta

# ── Los pequeños: levantan, llevan y dejan ──────────────────────────────────────

func _llevar(r: Dictionary, t: float, dt: float) -> float:
	var a=r.actor
	var ida:=s(.14,.42,t)
	var vuelta:=s(.64,.92,t)
	var antes: Vector3=a.position
	a.position=r.base.lerp(r.fin,ida-vuelta)
	var dir: Vector3=a.position-antes
	var andando:=dir.length()>.037*dt and dir.length()<1.5*dt+.02
	c._andar(r,andando)
	var yaw: float=atan2(dir.x,dir.z) if andando else .35
	# En cada punta la posa en el suelo, resopla y la vuelve a coger.
	var fin:=v(.42,.47,.58,.64,t)
	var ini:=v(.92,.965,1.1,1.2,t)+(1.-s(.06,.14,t))
	var suelo:=maxf(fin,ini)
	var suspira:=v(.47,.5,.53,.57,t)
	var h: float=a.estatura
	var paso:=sin(t*TAU*16.)*(1.-suelo)
	r.carga.position=a.position+a.basis*Vector3(.02*paso,lerpf(.47+.025*absf(paso),.13,suelo),lerpf(.24,.33,suelo))*h
	r.carga.rotation=Vector3(0,a.rotation.y,.1*paso)
	var der: Vector3=_a_mano(r,r.carga.position,-.15)
	var izq: Vector3=_a_mano(r,r.carga.position,.15)
	r.pose.derecha=der.lerp(Vector3(-.15,.40,.02),suspira)
	r.pose.izquierda=izq.lerp(Vector3(.05,.74,.12),suspira)          # se seca la frente
	_cuerpo(r,Vector3(.75*suelo-.72*suspira-.13*(1.-suelo),0,.07*paso),Vector3(0,-.11*suelo*(1.-suspira),-.04*suelo),.05)
	return yaw

func _a_mano(r: Dictionary, p: Vector3, x: float) -> Vector3:
	return r.actor.to_local(c.to_global(p))/r.actor.estatura+Vector3(x,-.02,-.02)

# ── Casa de Brais ───────────────────────────────────────────────────────────────

func _monta_atar(r: Dictionary) -> void:
	_sitio(r,Vector3(-2.98,.32,-2.42),14,8.4)
	r.cuerda=[c._vara(r,"7a4a26"),c._vara(r,"7a4a26")]
	r.cinto=r.haz.get_child(r.haz.get_child_count()-1)
	# Los que ya lleva atados.
	for q in [[Vector3(-3.72,.42,-1.88),.3],[Vector3(-3.66,.42,-1.66),-.1],[Vector3(-3.7,.55,-1.78),.12]]:
		var hecho:={}
		c._haz(hecho)
		hecho.haz.position=q[0]
		hecho.haz.rotation.y=q[1]

func _atar(r: Dictionary, t: float, _dt: float) -> float:
	var nueva:=s(.93,.995,t)
	var alza:=v(.76,.82,.93,.931,t)
	var vuela:=s(.82,.93,t)
	var pie:=_de(r,0,.34,.33)
	var k:=clampf((t-.42)/.33,0.,1.)*3.
	var tiron:=v(.05,.3,.5,.9,fmod(k,1.))*float(t>.42 and t<.75)    # tres tirones
	var apretado:=clampf(floorf(k)/3.+s(.05,.3,fmod(k,1.))/3.,0.,1.) if t>.42 else 0.
	if t>.75: apretado=1.
	if t>.931: apretado=0.
	var mata: float=1.3*(nueva if t>.931 else 1.)
	var pos: Vector3=pie+Vector3.UP*.22*alza
	pos=pos.lerp(Vector3(-3.7,.56,-1.78),vuela)+Vector3.UP*.42*arco(.82,.93,t)
	if t>.931: pos=pie
	r.haz.position=pos
	r.haz.scale=Vector3(1.,1.45-.42*apretado,1.45-.42*apretado)*mata+Vector3.ONE*.0001
	if t>.82 and t<.931: r.haz.scale*=lerpf(1.,.78,vuela)
	r.haz.rotation=Vector3(0,r.actor.rotation.y,lerpf(PI*.5,0.,vuela if t<.931 else 0.)+.12*tiron*sin(floorf(k)*PI))
	# Primero pasa la cuerda alrededor: tres vueltas.
	var ata:=1.-s(.36,.42,t)
	var ang:=s(.03,.36,t)*TAU*3.
	var ronda:=_de(r,.22*sin(ang),.40,.33-.2*cos(ang))
	var der: Vector3=ronda.lerp(_de(r,-.15-.2*tiron,.40+.16*tiron,.24-.1*tiron),1.-ata)
	var izq: Vector3=_de(r,.10,.56,.27).lerp(_de(r,.15+.2*tiron,.40+.16*tiron,.24-.1*tiron),1.-ata)
	var coge:=v(.75,.78,.83,.88,t)
	der=der.lerp(pos+r.actor.basis*Vector3(-.13,-.04,-.05),coge)
	izq=izq.lerp(pos+r.actor.basis*Vector3(.13,-.04,-.05),coge)
	r.cinto.scale=Vector3(.12,.2+.03*apretado,.2+.03*apretado)*(s(.05,.36,t) if t<.931 else 0.)+Vector3.ONE*.0001
	var visible:=t>.02 and t<.76
	for i in 2:
		r.cuerda[i].visible=visible and (i==0 or ata<.4)
		c._entre(r.cuerda[i],pos+r.actor.basis*Vector3(-.05 if i==0 else .05,0,-.12),der if i==0 else izq,.03)
	c._mano(r,der)
	c._mano(r,izq,true)
	var lanza:=v(.8,.84,.87,.93,t)
	_cuerpo(r,Vector3(.62*(1.-.75*tiron)*(1.-coge*.8)+.08,.18*sin(ang)*ata-.55*lanza,-.12*lanza),
		Vector3(.03*sin(ang)*ata,-.05*ata-.04*tiron,-.09*tiron),.02)
	return r.yaw

func _monta_forraje(r: Dictionary) -> void:
	# Con horca: pincha del montón, se gira y lo echa al pesebre.
	_sitio(r,Vector3(-3.42,.016,.34),45,5.6)
	var horca:=Node3D.new()
	c.add_child(horca)
	r.horca=horca
	var palo: MeshInstance3D=c._vara(r,"9a6536")
	palo.reparent(horca,false)
	c._entre(palo,Vector3(0,.17,0),Vector3(0,1.05,0),.04)
	for i in 3:
		var diente: MeshInstance3D=c._vara(r,"6d6f73")
		diente.reparent(horca,false)
		c._entre(diente,Vector3(.075*(i-1),0,0),Vector3(.05*(i-1),.19,0),.022)
	c._caja(Vector3(0,.18,0),Vector3(.17,.03,.035),"6d6f73",horca)
	r.haz.get_child(r.haz.get_child_count()-1).hide()
	for i in 9:
		var m: MeshInstance3D=c._bola(Vector3(-2.72+.17*cos(i*2.4)*(i%3)*.6,.07+.035*(i%4),.22+.15*sin(i*2.4)*(i%3)*.6),Vector3(.44,.13,.2),["d5a047","edc36a","b8903d"][i%3])
		m.rotation=Vector3(0,i*1.1,.2*sin(i))

func _forraje(r: Dictionary, t: float, _dt: float) -> float:
	var pincha:=v(.0,.11,.18,.32,t)
	var gira:=v(.26,.42,.68,.9,t)
	var echa:=v(.42,.5,.54,.7,t)
	var arma:=arco(.32,.44,t)
	# Punta y mango en coordenadas del vecino, que se gira con todo.
	var punta:=_de(r,-.02,lerpf(.45,.12,pincha)+.42*echa+.08*arma,lerpf(.62,.72,pincha)-.08*arma)
	var cabo: Vector3=_de(r,-.1,lerpf(.62,.86,pincha)-.14*echa,-.30+.1*pincha)
	var eje:=(cabo-punta).normalized()
	var lado:=eje.cross(Vector3.UP).normalized()
	r.horca.transform=Transform3D(Basis(lado,eje,lado.cross(eje)),punta)
	c._mano(r,punta+eje*.80)
	c._mano(r,punta+eje*.44,true)
	var vuelo:=clampf((t-.49)/.14,0.,1.)
	var pos: Vector3=punta+eje*.08+Vector3.UP*.05
	if vuelo>0.: pos=r.get("suelta",pos).lerp(Vector3(-3.76,.93,1.2),vuelo)+Vector3.UP*.3*sin(PI*vuelo)
	else: r.suelta=pos
	r.haz.position=pos
	r.haz.rotation=Vector3(vuelo*2.4,r.actor.rotation.y,.1)
	r.haz.scale=Vector3.ONE*.85*(s(.1,.15,t)*(1.-s(.63,.72,t)))+Vector3.ONE*.0001
	c.mecanismos.henil.get_node("Heno").position.y=.03*v(.61,.65,.66,.8,t)
	_cuerpo(r,Vector3(.12+.5*pincha-.2*echa,-.2*arma,.0),Vector3(0,-.09*pincha,.05*pincha+.05*echa),.05)
	return lerpf(1.72,-.36,gira)

func _monta_ordeno(r: Dictionary) -> void:
	# El ordeño quedaba detrás de la vaca y no se veía nunca. Ahora la cepilla por encima del lomo, de cara a la cámara, y moja el cepillo en el cubo.
	r.oficio="cepillar"
	_sitio(r,Vector3(-1.95,.34,.96),-37,7.8)
	r.asa.hide()
	_escabel(Vector3(-1.95,.34,.93),.36)
	_escabel(Vector3(-1.60,.30,1.02),.34)
	r.cubo.position=Vector3(-1.60,.30,1.02)
	r.cubo.scale*=.8
	c._bola(Vector3(-1.60,.605,1.02),Vector3(.27,.03,.27),"7fc4dc")      # agua: el del ordeño traía leche
	r.cepillo=c._caja(Vector3.ZERO,Vector3(.2,.05,.11),"8a5527")
	r.cerdas=c._caja(Vector3.ZERO,Vector3(.18,.05,.09),"f0dfae")
	r.gotas=[]
	for i in 5: r.gotas.append(c._bola(Vector3.ZERO,Vector3.ZERO,"9fd8ee"))

func _escabel(p: Vector3, ancho: float) -> void:
	c._caja(Vector3(p.x,p.y-.02,p.z),Vector3(ancho,.04,ancho),"b27545")
	for i in 4:
		var x:=ancho*.36*(1. if i%2==0 else -1.)
		var z:=ancho*.36*(1. if i<2 else -1.)
		c._caja(Vector3(p.x+x,(p.y-.04)*.5+.008,p.z+z),Vector3(.05,p.y-.05,.05),"8f562e")

func _cepillar(r: Dictionary, t: float, _dt: float) -> float:
	# Cinco pasadas largas por el lomo, apretando a la ida y levantando a la vuelta; moja, sacude y sigue.
	var u:=clampf(t/.62,0.,1.)*5.
	var k:=u-minf(floorf(u),4.)
	var x:=lerpf(.28,-.26,s(.04,.56,k)-s(.62,.98,k))
	var sube:=arco(.56,1.,k)
	var lomo:=Vector3(-2.25+.8*x,.985-.55*x*x+.12*sube,1.37+.6*x)
	var moja:=v(.64,.71,.76,.82,t)
	var sacude:=v(.79,.82,.90,.95,t)
	var cubo: Vector3=r.cubo.position+Vector3(0,.35-.10*arco(.70,.78,t),0)
	var p:=lomo.lerp(cubo,moja)+Vector3.UP*.16*(arco(.63,.72,t)+arco(.75,.84,t))
	p=p.lerp(_de(r,.24,.62+.05*sin(t*TAU*40.),.30),sacude)
	r.cepillo.position=p+Vector3.UP*.035
	r.cerdas.position=p
	r.cepillo.rotation=Vector3(0,r.actor.rotation.y,.5*sacude*sin(t*TAU*40.))
	r.cerdas.rotation=r.cepillo.rotation
	for i in r.gotas.size():
		var cae:=fmod(t*30.+i*.21,1.)
		r.gotas[i].position=p+Vector3(.12*sin(i*2.4)*cae,.05-.35*cae*cae,.12*cos(i*2.4)*cae)
		r.gotas[i].scale=Vector3.ONE*.03*sacude
	c._mano(r,p+Vector3.UP*.06,true)
	c._mano(r,Vector3(-2.33,.97,1.20).lerp(_de(r,-.16,.42,.12),maxf(moja,sacude)))      # la otra, apoyada en el lomo
	var cepilla:=1.-maxf(moja,sacude)
	_cuerpo(r,Vector3((.50-.12*sube)*cepilla+.35*moja+.05,(.9*x)*cepilla+.35*moja,-.35*x*cepilla-.22*moja),
		Vector3(.12*x*cepilla,-.02,.05*cepilla),.05,.6*x*cepilla+.3*moja)
	return r.yaw

# ── Casa de Sabela ──────────────────────────────────────────────────────────────

func _monta_devanar(r: Dictionary) -> void:
	_sitio(r,Vector3(-2.55,.32,-2.3),-8,8.4)
	r.huso.hide()
	r.hebra=c._vara(r,"d98aa3")
	r.vuelta=[]
	for i in 3: r.vuelta.append(c._pieza(_aro(.47,.53),"d98aa3",r.lana))
	for i in 3: r.vuelta[i].rotation=Vector3(.5+i*1.1,0,i*.9)

func _aro(dentro: float, fuera: float) -> TorusMesh:
	var m:=TorusMesh.new()
	m.inner_radius=dentro
	m.outer_radius=fuera
	m.rings=18
	m.ring_segments=6
	return m

func _devanar(r: Dictionary, t: float, _dt: float) -> float:
	# Una mano sujeta, la otra da vueltas; el ovillo crece, lo lanza al cesto y empieza otro.
	var enrolla:=1.-s(.70,.74,t)
	var crece:=.11+.17*s(.02,.7,t)
	var ang:=clampf(t/.70,0.,1.)*TAU*10.
	var centro:=_de(r,.05,.60,.33)
	var impulso:=v(.74,.79,.80,.86,t)
	var vuelo:=clampf((t-.80)/.12,0.,1.)
	var cesto:=Vector3(-3.27,.86,-2.72)
	var pos: Vector3=centro-Vector3.UP*.12*arco(.74,.80,t)
	if vuelo>0.: pos=centro.lerp(cesto,vuelo)+Vector3.UP*.42*sin(PI*vuelo)
	var tam:=crece
	if t>.92:
		pos=centro
		tam=.11*s(.93,.99,t)
	r.lana.position=pos
	r.lana.scale=Vector3.ONE*(tam+.0001)
	r.lana.rotation=Vector3(0,.35*sin(ang*.5),ang*.25+vuelo*7.)
	var radio: float=.09+crece*.42
	var der: Vector3=centro+r.actor.basis*Vector3(-radio*cos(ang),radio*sin(ang),.03)
	der=der.lerp(centro+r.actor.basis*Vector3(-.09,-.13+.4*s(.79,.83,t),.0),1.-enrolla if t<.95 else 1.-s(.95,1.,t))
	var izq: Vector3=centro+r.actor.basis*Vector3(.05,-crece*.5-.01,-.02)
	izq=izq.lerp(centro+r.actor.basis*Vector3(.09,-.13+.4*s(.79,.83,t),.0),v(.74,.76,.87,.95,t))
	r.hilo.visible=t<.74 or t>.95
	r.hebra.visible=r.hilo.visible
	c._entre(r.hilo,der,cesto,.02)
	c._entre(r.hebra,der,pos,.022)
	c._mano(r,der)
	c._mano(r,izq,true)
	_cuerpo(r,Vector3(.14-.2*impulso+.12*arco(.74,.80,t),-.1*cos(ang)*enrolla-.3*v(.79,.83,.9,.96,t),.06*sin(ang)*enrolla),
		Vector3(0,-.07*arco(.74,.80,t)+.02*impulso,0),.10,-.35*v(.8,.84,.9,.96,t))
	return r.yaw

func _monta_hilar(r: Dictionary) -> void:
	_sitio(r,Vector3(1.66,.50,-2.52),0,9.)
	_tarima(Vector3(1.66,.50,-2.56),.5,.4)
	r.pomo=c._bola(Vector3.ZERO,Vector3.ONE*.075,"6b3c1e")

func _hilar(r: Dictionary, t: float, _dt: float) -> float:
	# Una mano da a la rueda por el pomo y la otra estira la hebra: larga, y la deja entrar. Tres veces.
	var rueca: Node3D=c.mecanismos.rueca
	r.angulo=t*TAU*9.
	c._girar(rueca.get_node("Rueda"),Vector3(-.0434,.1775,-.027),Basis(Vector3.BACK,r.angulo))
	c._girar(rueca.get_node("Bobina"),Vector3(.08,.143,-.027),Basis(Vector3.RIGHT,-r.angulo*3.))
	var eje: Vector3=c._punto(rueca,Vector3(-.0434,.1775,-.027))
	var plano: Basis=(c.global_basis.inverse()*rueca.global_basis).orthonormalized()
	var pomo:=eje+plano*Vector3(.15*cos(r.angulo),.15*sin(r.angulo),-.06)
	r.pomo.position=pomo
	var k:=fmod(t*3.,1.)
	var largo:=v(.05,.58,.66,.95,k)
	var bobina: Vector3=c._punto(rueca,Vector3(.08,.153,-.026))
	var mano: Vector3=bobina.lerp(Vector3(1.92,1.33,-2.48),.2+.8*largo)
	c._entre(r.hilo,mano,bobina,.02)
	c._mano(r,pomo-Vector3(0,0,.02))
	c._mano(r,mano,true)
	_cuerpo(r,Vector3(.36-.3*largo+.04*sin(r.angulo),-.22+.5*largo,.12*largo),Vector3(.03*largo,-.02+.02*cos(r.angulo),.02-.05*largo),.08,.25-.2*largo)
	return r.yaw

# El telar está girado: `HILO` va a lo largo de la trama y `FRENTE` mira al tejedor. El paño sube casi vertical.
const PASADA := Vector3(3.215,1.06,-2.09)
const HILO := Vector3(.447,0,.894)
const FRENTE := Vector3(-.894,0,.447)

func _monta_tejer(r: Dictionary) -> void:
	# Corrido hacia el fondo y en alto: así la cabeza no tapa la lanzadera.
	_sitio(r,Vector3(2.80,.50,-2.13),110,7.6)
	_tarima(Vector3(2.76,.50,-2.13),.42,.5)
	r.lanzadera.scale=Vector3(.09,.08,.26)
	r.lanzadera.rotation.y=atan2(HILO.x,HILO.z)
	r.peine=c._caja(Vector3.ZERO,Vector3(.055,.08,.80),"8a5527")
	r.peine.rotation.y=atan2(HILO.x,HILO.z)
	r.trama=c._vara(r,"f7e7c0")

func _tejer(r: Dictionary, t: float, _dt: float) -> float:
	# Cuatro pasadas: lanza la lanzadera de una mano a la otra y aprieta con el peine, dos golpes.
	var u:=t*4.
	var n:=int(u)
	var k:=u-n
	var sale:=1. if n%2==0 else -1.
	var cruza:=s(.12,.38,k)
	var sitio:=PASADA+FRENTE*.075
	var lanza:=sitio+HILO*lerpf(sale,-sale,cruza)*.31+(FRENTE*.05+Vector3.UP*.04)*sin(PI*cruza)
	r.lanzadera.position=lanza
	c._entre(r.trama,sitio+HILO*sale*.33-FRENTE*.03,lanza,.024)
	r.trama.visible=k<.62 and k>.1
	var golpe:=v(.50,.60,.62,.68,k)+v(.70,.78,.80,.88,k)
	var coge:=v(.42,.50,.88,.99,k)
	r.peine.position=PASADA+FRENTE*(.03+.09*golpe)+Vector3.UP*(.22-.15*golpe)
	# La mano que lanza acompaña; la otra espera abierta al otro lado.
	var der:=sitio+HILO*.33+FRENTE*.03
	var izq:=sitio-HILO*.33+FRENTE*.03
	var empuje:=arco(.08,.3,k)
	if sale>0.: der-=HILO*.17*empuje
	else: izq+=HILO*.17*empuje
	der=der.lerp(r.peine.position+HILO*.19+FRENTE*.03,coge)
	izq=izq.lerp(r.peine.position-HILO*.19+FRENTE*.03,coge)
	c._mano(r,der)
	c._mano(r,izq,true)
	var ladeo:=lerpf(sale,-sale,cruza)*(1.-coge)
	# Al cerrar la pasada el lado ya es el de la siguiente.
	_cuerpo(r,Vector3(.22-.26*golpe+.12*coge,.1-.18*ladeo,-.16*ladeo),Vector3(-.035*ladeo,-.02,.03-.07*golpe),.10,-.35*ladeo)
	return r.yaw

# ── Tienda ──────────────────────────────────────────────────────────────────────

func _botica(r: Dictionary, t: float, dt: float) -> float:
	var a=r.actor
	var ida:=s(.44,.56,t)
	var vuelta:=s(.75,.87,t)
	var fin:=Vector3(-1.897,.32,-3.034)
	var antes: Vector3=a.position
	a.position=r.base.lerp(fin,ida-vuelta)
	a.position.y=lerpf(r.base.y,fin.y,s(.425,.612,ida-vuelta))
	var dir: Vector3=a.position-antes
	var andando:=dir.length()>.037*dt and dir.length()<1.5*dt+.02
	c._andar(r,andando)
	var puerta:=v(.575,.62,.70,.745,t)
	r.cajon.position.z=.13*puerta
	# Machaca (seis golpes) y luego muele en redondo (cuatro vueltas).
	var golpes:=v(.01,.03,.17,.19,t)
	var muele:=v(.19,.22,.36,.39,t)
	var g:=clampf((t-.02)/.16,0.,1.)*6.
	var alto:=pow(absf(sin(g*PI)),.8)*golpes
	var ang:=clampf((t-.2)/.18,0.,1.)*TAU*4.
	var pivote:=Vector3(.012,.205,-.015)
	c._girar(r.mano,pivote,Basis(Vector3.RIGHT,.34*sin(ang)*muele)*Basis(Vector3.BACK,.34*cos(ang)*muele))
	r.mano.position.y+=.13*alto
	var recoger:=v(.635,.70,.925,.97,t)
	var p: Vector3=_de(r,-.12,.70,.24)
	r.ingrediente.visible=recoger>.015
	r.ingrediente.scale=Vector3(.15,.1,.19)*maxf(.01,recoger)
	r.ingrediente.position=p.lerp(Vector3(-2.04,1.40,-1.815),s(.90,.95,t))+Vector3.UP*.12*arco(.89,.95,t)
	var baja_d:=_de(r,-.17,.40,.06)
	var baja_i:=_de(r,.17,.40,.06)
	if andando:
		# Al echar a andar los brazos pasan al clip poco a poco, no de golpe.
		r.pose.influence=maxf(maxf(recoger,.001),r.pose.influence-dt*10.)
		c._mano(r,p if recoger>0. else baja_d)
		c._mano(r,baja_i,true)
		return atan2(dir.x,dir.z)
	if t>.5 and t<.76:
		var tirador: Vector3=c._punto(r.cajon,Vector3(.05,.225,.102))
		c._mano(r,baja_d.lerp(tirador,s(.55,.59,t)).lerp(p,s(.65,.71,t)))
		c._mano(r,baja_i.lerp(tirador+Vector3(-.1,.05,.02),v(.55,.59,.68,.74,t)),true)
		_cuerpo(r,Vector3(.32*puerta,0,0),Vector3(0,0,-.03*puerta),.2)
		return -2.59
	var extremo: Vector3=c._punto(r.mano,Vector3(.15,.428,-.158))
	var suelta:=float(t>.7)*(1.-s(.95,.99,t))
	var puesto:=1.-v(.39,.435,.875,.92,t)          # se aparta del mortero para irse y vuelve
	c._mano(r,baja_d.lerp(extremo,puesto) if t<.5 else extremo.lerp(r.ingrediente.position+Vector3.UP*.06*s(.88,.9,t),suelta))
	c._mano(r,baja_i.lerp(extremo.lerp(Vector3(-1.90,1.25,-1.9),1.-golpes),puesto),true)
	_cuerpo(r,Vector3(.20-.2*alto+.1*sin(ang)*muele,.0,.13*cos(ang)*muele)*puesto,Vector3(.02*cos(ang)*muele,.02*alto-.03*golpes,.02)*puesto,.08)
	return 0.

# ── Gremio de los gorros verdes ─────────────────────────────────────────────────

func _monta_pesar(r: Dictionary) -> void:
	r.periodo=9.6
	r.ficha.scale=Vector3(.17,.17,.17)
	c._bola(Vector3(0,.55,0),Vector3(.5,.32,.5),"7a4a26",r.ficha)      # el nudo del saquito

func _pesar(r: Dictionary, t: float, _dt: float) -> float:
	# Coge el saquito, lo pone en el plato, la balanza se vence, mira de cerca y cuenta; lo devuelve.
	var balanza: Node3D=c.mecanismos.balanza
	var lleva:=v(.10,.26,.76,.92,t)
	# Se corre de un lado a otro del mostrador: la balanza no le quedaba a mano.
	r.actor.position.x=-2.42+.50*v(.07,.24,.77,.94,t)
	var peso:=s(.25,.30,t)*(1.-s(.75,.79,t))
	var osc:=maxf(0.,t-.27)
	var angulo:=peso*(-.24+.2*cos(osc*92.)*exp(-osc*11.))
	var eje:=Vector3(-.005,.322,.004)
	var rot:=Basis(Vector3.BACK,angulo)
	c._girar(balanza.get_node("Brazo"),eje,rot)
	for lado in [-1,1]:
		var punto:=Vector3(.148*lado,0,0)
		balanza.get_node("Izq" if lado<0 else "Der").position=rot*punto-punto
	var plato: Vector3=c._punto(balanza.get_node("Der"),Vector3(.145,.118,.004))+Vector3.UP*.05
	var inicio:=Vector3(-2.45,1.30,-1.78)
	var ficha: Vector3=inicio.lerp(plato,lleva)+Vector3(0,.26,-.2)*sin(PI*lleva)
	r.ficha.position=ficha
	var coge:=v(.05,.10,.27,.33,t)+v(.70,.76,.92,.97,t)
	var mira:=v(.34,.42,.62,.69,t)
	c._mano(r,_de(r,-.15,.52,.24))
	# Mientras mira, cuenta con el dedo sobre la balanza.
	var reposo:=_de(r,.12,.52,.24).lerp(_de(r,.24+.05*sin(t*TAU*15.),.78+.03*cos(t*TAU*15.),.30),mira)
	c._mano(r,reposo.lerp(ficha+Vector3(0,.05,-.06),coge),true)
	var lado:=lerpf(-.42,.42,lleva)*coge
	_cuerpo(r,Vector3(.12+.22*coge+.34*mira,lado+.4*mira,-.18*lado-.12*mira),Vector3(.10*lado+.05*mira,-.02*mira,.03*mira),.05,.3*lado+.2*mira)
	return r.yaw

func _monta_pulir(r: Dictionary) -> void:
	_sitio(r,Vector3(1.60,.32,-2.50),-24,8.)
	r.trapo.scale=Vector3(.13,.11,.12)
	r.guarda=c._caja(Vector3.ZERO,Vector3(.05,.17,.05),"c79643")
	r.brillo=c._bola(Vector3.ZERO,Vector3.ZERO,"ffffff")
	(r.brillo.material_override as StandardMaterial3D).shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED

func _pulir(r: Dictionary, t: float, _dt: float) -> float:
	# Seis pasadas de punta a punta con el trapo; luego levanta la espada y mira cómo brilla.
	var alza:=v(.66,.76,.90,.99,t)
	var ida:=.5-.5*cos(clampf(t/.66,0.,1.)*TAU*6.)
	var p:=_de(r,-.20,.46,.24).lerp(_de(r,-.17,.66,.24),alza)
	var q:=_de(r,.36,.60,.34).lerp(_de(r,-.10,1.28,.34),alza)
	var eje:=(q-p).normalized()
	c._entre(r.puno,p-eje*.06,p+eje*.07,.05)
	c._entre(r.hoja,p+eje*.07,q,.062)
	r.guarda.transform=Transform3D(Basis(Quaternion(Vector3.UP,eje.cross(Vector3.BACK).normalized()))*Basis.from_scale(Vector3(.05,.2,.05)),p+eje*.08)
	var pano:=p.lerp(q,.30+.62*ida).lerp(_de(r,.17,.42,.2),alza)
	r.trapo.position=pano
	var destello:=arco(.79,.88,t)
	r.brillo.position=p.lerp(q,.3+.7*s(.78,.88,t))+Vector3(0,.01,.05)
	r.brillo.scale=Vector3(.03,.17,.03)*destello+Vector3.ONE*.0001
	c._mano(r,p)
	c._mano(r,pano-Vector3.UP*.01,true)
	_cuerpo(r,Vector3(.24+.12*ida*(1.-alza)-.3*alza,(.30*ida-.12)*(1.-alza),-.10*ida*(1.-alza)),Vector3(.03*ida*(1.-alza),-.02,0),.08*(1.-alza)-.12*alza)
	return r.yaw

func _monta_tasar(r: Dictionary) -> void:
	r.periodo=8.
	r.yaw=deg_to_rad(-14)
	r.pieza.scale=Vector3(.2,.05,.2)
	r.gema.scale=Vector3(.115,.13,.115)
	r.lupa.scale=Vector3.ONE*1.35
	r.cristal=c._bola(Vector3.ZERO,Vector3(.17,.17,.02),"bfe6ee",r.lupa.get_parent())

func _tasar(r: Dictionary, t: float, _dt: float) -> float:
	# Acerca la lupa al ojo y la gema a la lupa, la gira, y sopesa: sí, sí; la lanza y la recoge.
	var mira:=v(.06,.18,.58,.68,t)
	var tira: float=arco(.76,.90,t)
	var mano: Vector3=_de(r,.15,.40,.24).lerp(_de(r,.0,.60,.40),mira)
	r.pieza.hide()
	r.gema.position=mano+Vector3.UP*(.09+.42*tira)
	r.gema.rotation=Vector3(0,t*TAU*4.,.4*sin(t*TAU*3.)*mira)
	var lupa: Vector3=_de(r,-.19,.44,.22).lerp(_de(r,-.05,.74,.31),mira)
	r.lupa.position=lupa
	r.lupa.rotation=Vector3(PI*.5-.25,r.actor.rotation.y,0)
	r.cristal.position=lupa
	r.cristal.rotation=Vector3(-.25,r.actor.rotation.y,0)
	var cabo: Vector3=lupa-Vector3.UP*.25+r.actor.basis*Vector3(-.05,0,-.02)
	c._entre(r.mango,lupa-Vector3.UP*.1,cabo,.034)
	c._mano(r,mano,true)
	c._mano(r,cabo+Vector3.UP*.04)
	var si:=v(.68,.70,.76,.78,t)*sin((t-.68)*TAU*25.)
	_cuerpo(r,Vector3(.05-.05*mira-.1*tira,.12*sin(t*TAU*2.)*mira,.10*mira),Vector3(0,-.03*arco(.72,.79,t),0),.06*mira+.22*si-.3*tira)
	return r.yaw

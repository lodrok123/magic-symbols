extends RefCounted
## Torre da Hedra. Estudio exterior según Ciudadela de Gondemunde, láminas 27 y 28.
## La fachada mira ligeramente al camino de carros. +Z sale hacia la ciudad.
const SITIO:=Transform3D(Basis(Vector3.UP,.23),Vector3(-16.55,2.35,-31.74))
const CALIZA:=Color(.50,.428,.30)
const GRANITO:=Color(.285,.266,.207)
const VIEJA:=Color(.116,.141,.097)
const FONDO:=Color(.042,.065,.037)
const EJE:=5.03
var rng:=RandomNumberGenerator.new()
var m:Node3D

func montar(barrio:Node3D):
	m=barrio
	rng.seed=21048
	m.rng.seed=912
	_montana()
	_cuerpo()
	for lado in [-1,1]:
		_columna(lado)
	_hendidura()
	_linde()
	for lado in [-1,1]:
		_estribo(lado)
		_roquedo(lado)
	_umbria()
	_subida()

func _planta(id:String,x:float,y:float,z:float,tam:float,angulo:=0.,cuelga:=false):
	m._pieza(id,SITIO*Vector3(x,y,z),tam,.23+angulo,cuelga)

func _montana():
	# Escarpes escalonados. La ladera oriental queda detrás del muro del claustro.
	for j in 9:
		var x:float=-14.+j*2.35
		var h:=12.5+3.1*cos(j*.94)
		_planta("pn_mountains_cliff"+str([3,5,4,6,7][j%5]),x,-2.,rng.randf_range(-4.,2.),h,rng.randf_range(-.25,.25))
	for j in 10:
		var x:float=-10.+j*1.67
		var y:=7.8-.22*absf(x)+.64*sin(j*1.78)
		_planta("pn_mountains_cliff4" if j%2 else "pn_mountains_cliff7",x,-2.,5.6,y+4.4,.4*sin(j))
		_planta("pn_fantasyforest_mossyrock_"+str(3+j%3),x,y,5.64,4.56,j*.74)
		_planta("pn_meadows_oak"+str(1+j%5),x,y-1.09,6.51,2.84+1.77*sin(j*1.62),j*.85)
	for j in 36:
		var x:=rng.randf_range(-12.,5.52)
		var y:=8.33-absf(x)*.16+1.37*cos(x*.87)
		var z:=rng.randf_range(3.21,6.22)
		_planta("pn_mountains_bush"+str(j%3+1),x,y,z,rng.randf_range(1.06,2.71),j*.71)
	for j in 6:
		_planta("pn_mountains_cliff3",-19.-j*4.,-4.,-1.-j*2.,16.+5.*cos(j*1.13),.71*j)
		_planta("pn_meadows_oak3",-13.-j*1.8,6.,1.-j,8.4,j*.49)
	# Espolón bajo, restos del muro de subida y la boca tapiada de la antigua senda.
	m._muro(-1.6,4.92,12.6,2.1,1.48,0.,VIEJA,8.05)
	for lado in [-1,1]:
		m._muro(lado*1.66,5.83,1.28,3.51,1.24,0.,GRANITO,8.34)
		m._muro(lado*3.14,5.41,1.77,2.68,.74,0.,GRANITO,8.34)
	m._arco(0.,11.38,5.92,1.03,.47,1.17,CALIZA,.5)
	m._muro(0,5.7,2.22,3.94,.49,0.,GRANITO,8.36)
	for j in 12:
		var x:=rng.randf_range(-6.,4.2)
		if absf(x)>1.05: _planta("ss_hangingivy_02",x,10.48+.38*cos(x),6.12,2.13,0.,true)

func _cuerpo():
	m._s(0.,16.22,-.69,14.53,19.37,7.53,VIEJA)
	m._muro(0.,3.12,8.54,16.23,.84,0.,VIEJA,9.52)
	# Nervios verticales que se pierden bajo las plantas.
	for lado in [-1,1]:
		for i in 3:
			m._s(lado*(1.93+.49*i),17.22,3.6,.39,16.89,.59,GRANITO)
		m._muro(lado*7.52,-.96,6.79,16.36,.71,PI*.5,VIEJA,9.27)
		for j in 3:
			var z:float=-3.74+2.35*j
			m._s(lado*7.68,16.66,z,.95,18.42,.91,GRANITO)
			for k in 6:
				_cascada(Vector3(lado*8.15,25.89,z-.47+k*.22),rng.randf_range(4.,15.),lado*PI*.5,.34)
	for j in 21:
		var x:=rng.randf_range(-6.61,6.61)
		_planta("pn_mountains_bush"+str(j%3+1),x,25.34,rng.randf_range(-3.65,2.66),rng.randf_range(1.24,3.66),j)
	for j in 5:
		_planta("pn_meadows_oak"+str(j+1),-5.62+j*2.83,25.1,-1.69,2.27+.54*sin(j*1.32),j)

func _columna(lado:int):
	var x:=EJE*lado
	var alto:=29.82 if lado<0 else 30.54
	var base:=8.21
	# El frente conserva la lectura de dos grandes monolitos, con juntas
	# finas, caras largas y molduras estrechas en el canto interior.
	m._s(x,(alto+base)*.5,1.56,3.98,alto-base,7.45,GRANITO)
	var paso:=(alto-base)/29.
	for j in 29:
		var y:=base+(j+.5)*paso
		var corte:=.53*sin(j*2.9)+rng.randf_range(-.27,.27)
		var piedra:=CALIZA.lerp(GRANITO,.32 if j<7 else .04)
		for s in [-1,1]:
			var w:float=1.58-s*corte
			m._s(x+corte+s*w*.5,y,5.29,w,paso,.297+rng.randf_range(-.06,.049),piedra*rng.randf_range(.8,1.08))
			# Las cadenas de esquina traban hiladas alternas.
			var salida:=.09 if j%2==0 else .0
			m._s(x+s*1.854,y,5.16,.54,paso,.92+salida,piedra*rng.randf_range(.87,1.06))
			m._s(x+s*1.51,y,5.47,.132,paso,.17,GRANITO)
		for k in 4:
			m._s(x+lado*1.98,y,3.83-k*1.7,.32,paso,1.7,GRANITO*rng.randf_range(.86,1.08))
	# Remate quebrado, con parte de la cornisa aún en pie.
	for i in 8:
		var dx:=(i-3.5)*.527
		var h:=.11+.53*_desgaste(i,lado)
		m._s(x+dx,alto+h*.5-.025,1.56,.53,h,7.44,CALIZA)
		if (i+lado*2+8)%7>1:
			m._s(x+dx,alto-.43,5.55,.52,.21,.52,GRANITO)
			m._s(x+dx,alto-.22,5.57,.54,.24,.68,CALIZA)
			m._s(x+dx,alto-.75,5.51,.21,.46,.39,CALIZA)
		if i%2==0: _planta("shd_mossy_grass_02",x+dx,alto+h-.11,4.91,.84,i)
	for j in 3:
		m._s(x,base+.43+j*.86,1.65,5.-.33*j,.89,8.47-j*.32,GRANITO)
	for s in [-1,1]:
		var borde:float=x+s*1.92
		_cascada(Vector3(borde,alto+.11,5.82),rng.randf_range(3.21,8.48),0.,.39)
		_cascada(Vector3(borde,16.37+1.98*s*lado,5.67),9.,0.,.62)
		for j in 5:
			_planta("pn_mountains_bush"+str(j%3+1),borde+rng.randf_range(-.9,.9),9.47+j*.33,5.42,2.54-j*.16,j)
	# Vid de la ladera. No ocultar la cara iluminada de las dos columnas.
	for j in 6:
		var z:=rng.randf_range(2.,5.39)
		_cascada(Vector3(x+lado*2.14,alto+.17,z),rng.randf_range(4.5,18.5),lado*PI*.5,.65)

func _desgaste(i:int,lado:int)->float:
	return .5+.5*sin(i*1.17+lado*.91)

func _hendidura():
	# Galería ciega de los escribas. La misma ojiva del recinto, a escala monumental.
	for lado in [-1,1]:
		m._s(lado*1.23,16.28,3.63,.37,10.,.57,GRANITO)
		m._s(lado*.94,16.28,3.62,.16,10.,.38,CALIZA)
	m._arco(0.,21.14,3.66,1.04,.384,.59,GRANITO,.64)
	m._arco(0.,21.14,3.68,.84,.159,.39,CALIZA,.64)
	m._s(0.,16.47,3.55,1.74,11.24,.146,FONDO)
	for j in 21:
		var x:float=-3.06+j*.301
		var largo:=rng.randf_range(5.25,15.86) if absf(x)>1. else rng.randf_range(3.21,6.18)
		_cascada(Vector3(x,25.93+rng.randf_range(-.29,.38),3.97),largo,0.,.51)
		if j%2==0: _planta("pn_mountains_bush1",x,25.16,3.34,rng.randf_range(1.65,3.04),j)
	for lado in [-1,1]:
		for k in 6:
			_cascada(Vector3(lado*(2.92+.04*k),26.,4.+.237*k),rng.randf_range(11.,17.21),-lado*PI*.5,.45)
		for j in 4:
			_planta("pn_mountains_bush2",lado*(1.58+j*.55),11.14,4.53,1.84,j)

func _cascada(p:Vector3,largo:float,giro:float,radio:float):
	var frente:=Vector3(sin(giro),0,cos(giro))
	var der:=Vector3(cos(giro),0,-sin(giro))
	var fase:=rng.randf_range(0.,TAU)
	var n:=ceili(largo/.127)
	var anterior:=p
	for j in n:
		var f:=float(j)/float(n)
		var centro:=p+Vector3.DOWN*largo*f+der*(.135*sin(fase+f*7.)+.071*sin(fase+f*15.))+frente*.053*cos(f*18.)
		if j>0:
			m._cara(anterior-der*.018,anterior+der*.018,centro+der*.013,centro-der*.013,Color(.06,.046,.017))
		anterior=centro
		var r:=radio*(1.-f*f*.87)*(.78+.18*sin(f*24.+fase))
		for s in [-1,1]:
			var h:=rng.randf_range(.106,.212)*(1.-f*.45)
			var punto:Vector3=centro+der*r*rng.randf_range(.0,.94)*s+frente*rng.randf_range(.045,.17)
			var color:=Color(.026,.066,.023).lerp(Color(.232,.309,.051),rng.randf_range(.06,.68)+.17*cos(f*7.+fase))
			m._folio(punto,(Vector3.DOWN+der*s*.63)*h,der*h*.78,frente*.069,color)
		if j%19==0:
			_planta("ss_hangingivy_02" if j%38 else "ss_hangingivy_01",centro.x,centro.y,centro.z,2.92*r,giro,true)

func _linde():
	# Perfil quebrado por detrás del collado, sin tapar la cara de los monolitos.
	for j in 17:
		var x:float=-37.+4.8*j
		var h:=17.94+5.25*sin(.86*j)+2.26*cos(.61*j)
		_planta("pn_mountains_cliff"+str(3+j%4),x,-6.,-17.-4.*cos(j*1.33),h+4.,.28*j)
		_planta("pn_meadows_oak"+str(j%5+1),x,h-5.,-16.,6.3+2.*sin(j),.13*j)
	for j in 12:
		var x:float=-9.2+1.36*j
		var h:=9.57+sin(j*2.35)*1.46
		_planta("pn_mountains_cliff7",x,-4.,7.14,h+3.22,.44*sin(j))
		_planta("pn_fantasyforest_mossyrock_5",x,h-2.12,7.77,3.4,.51*j)
		_planta("pn_mountains_bush2",x,h-1.2,8.1,2.58,j)
	for lado in [-1,1]:
		var x:float=lado*EJE
		for i in 4:
			# Hiedra y raíces que nacen en las fracturas del remate.
			var dx:float=lado*(1.97-i*.31)
			var largo:float=(8.86 if lado<0 else 5.11)-i*1.02
			_cascada(Vector3(x+dx,30.23+lado*.34,5.78),largo,0.,.48)
			_planta("pn_mountains_bush3",x+dx,29.3+lado*.34,5.11,1.38,i*.49)
		for j in 6:
			var dx:float=lado*1.46*sin(j*1.61)
			var h:float=13.2+2.49*sin(j*.92)+.37*j
			_cascada(Vector3(x+dx,h,5.52),h-9.,0.,.41)
			_planta("pn_mountains_bush1",x+dx,h-1.5,5.39,1.62+.38*sin(j),j)
		_planta("pn_meadows_birch3" if lado<0 else "pn_meadows_oak4",x+lado*1.53,9.34,5.67,5.41 if lado<0 else 8.86,.34)
		_planta("pn_mountains_cliff4",x+lado*1.42,4.41,4.97,9.79,.24)
		for j in 7:
			var y:float=24.6-j*1.63
			_planta("pn_mountains_bush3",lado*(2.87+.34*sin(j)),y,3.97,2.13+.47*cos(j),j*.83)
			_planta("ss_hangingivy_02",lado*(2.81+.34*sin(j)),y+.8,4.81,2.22,j*.071,true)
	# Tras la vieja portada se conserva una terraza de la muralla.
	for j in 7:
		var x:float=-9.6+j*2.65
		if absf(x)<2.78: continue
		var y:float=8.86+.84*sin(.91*j)
		m._muro(x,8.04,2.64,1.41,.63,0.,GRANITO,y)
		m._s(x,y+1.44,8.04,2.64,.21,.89,CALIZA)
		_planta("ss_hangingivy_01",x,y+1.57,8.53,1.42,0.,true)
		if j%2==0:
			m._muro(x,8.11,1.22,2.07,1.09,0.,GRANITO,y)
			_planta("shd_mossy_grass_02",x,y+2.,8.17,1.21,j)

	# Parteluz de la galería cegada.
	for lado in [-1,1]:
		m._arco(lado*.419,20.32,3.83,.347,.115,.23,GRANITO,.64)
	m._s(0.,16.41,3.824,.14,7.89,.26,GRANITO)

func _estribo(lado:int):
	# Aletas retrasadas en los costados. La junta profunda separa sus perfiles.
	var x:=lado*8.46
	var cima:=27.91 if lado<0 else 26.88
	m._muro(x,1.64,1.75,cima-8.,5.42,0.,GRANITO,8.)
	for j in 22:
		var paso:=(cima-8.)/22.
		var y:=8.+paso*(j+.5)
		m._s(x,y,4.41,1.76,paso,.56,CALIZA*rng.randf_range(.69,.94))
		m._s(x+lado*.78,y,4.54,.36,paso,.66,CALIZA)
	for i in 4:
		var h:=rng.randf_range(.19,.89)
		m._s(x+(i-1.5)*.44,cima+h*.5,1.72,.45,h,5.69,CALIZA)
		_cascada(Vector3(x+lado*(.61-.39*i),cima+h*.64,4.88),rng.randf_range(3.,11.),0.,.39)
	for i in 5:
		_cascada(Vector3(lado*(7.16+.118*i),25.7,4.64),rng.randf_range(8.,16.),0.,.55)
	# Hueco en sombra entre el machón y la pared del fondo.
	m._s(lado*7.37,17.,3.45,.81,16.,1.61,VIEJA)
	for s in [-1,1]:
		var borde:float=EJE*lado+1.28*s
		for i in 4:
			var ancho:=1.29-.18*i
			var y:=10.4+1.54*i
			m._s(borde,y,5.53,ancho,1.54,2.4-.43*i,GRANITO)
			m._s(borde,y+.72,5.56,ancho+.1,.22,2.52-.43*i,CALIZA)
		m._s(borde,21.,5.47,.27,9.78,.44,CALIZA)
		m._s(borde,25.9,5.47,.44,.28,.59,GRANITO)
	m._arco(EJE*lado,26.,5.48,1.15,.28,.45,CALIZA,.29)
	m._arco(EJE*lado,26.,5.46,.98,.14,.21,GRANITO,.29)

func _roquedo(lado:int):
	# El mismo espolón sube alrededor del cimiento y se rompe hacia la ciudad.
	for i in 6:
		var x:=lado*(6.97+i*1.12)
		var y:=15.7-.81*i+1.24*sin(i*1.37+lado)
		var z:=3.83-.51*i
		_planta("pn_mountains_cliff"+str(4+i%4),x,-.73,z-1.24,y-1.74,.37*i)
		_planta("pn_fantasyforest_mossyrock_"+str(3+i%3),x,y-4.68,z+1.36,4.12,.79*i)
		_planta("pn_mountains_bush2",x,y-3.58,z+1.9,3.27,i)
		if i%3==1:
			_planta("pn_meadows_oak3",x,y-4.31,z+.64,7.23-lado*.87,i)
	for j in 11:
		var x:=lado*(5.67+.68*j)
		var y:=11.61+1.15*sin(.71*j+lado)-.32*j
		var z:=7.24-.37*j
		_planta("pn_fantasyforest_mossyrock_"+str(3+j%3),x,y-2.18,z,3.52,j*.71)
		_planta("pn_mountains_bush"+str(j%3+1),x,y-.65,z+.59,2.76,j)
		_cascada(Vector3(x,y+.14,z+1.29),rng.randf_range(1.72,4.6),0.,.59)
	for j in 9:
		var x:=lado*(1.73+.64*j)
		var y:=10.66+.6*sin(1.34*j)+.31*j
		_planta("pn_fantasyforest_mossyrock_"+str(3+j%3),x,y-2.,6.82,2.61,j)
		_planta("shd_mossy_grass_02",x,y-.45,7.12,1.62,j)
		_planta("ss_hangingivy_01",x,y+.16,7.65,1.95,j*.23,true)

func _umbria():
	for i in 8:
		var x:=(i-3.5)*.76
		_planta("pn_meadows_oak"+str(1+i%5),x,25.03,1.2,3.28+.87*sin(i*1.61),.81*i)
		_cascada(Vector3(x,25.97,4.27),rng.randf_range(5.2,10.7),0.,.76)
	# Tallos que trepan en diagonal por los despieces de la fachada.
	for lado in [-1,1]:
		for i in 6:
			var x:float=EJE*lado+lado*(1.69-.61*i)
			var largo:=3.6+6.78*_desgaste(i,lado)
			var previo:=Vector3(x,11.67,6.86)
			for j in 53:
				var t:=j/52.
				var px:float=x+.33*sin(t*8.+i)+.29*t*lado
				var y:=11.67+largo*t
				var relieve:=smoothstep(.76,1.18,absf(px-EJE*lado))
				var p:=Vector3(px,y,5.53+relieve*(.23+1.09*(1.-smoothstep(11.67,16.,y))))
				var r:=Vector3.RIGHT*(.064-.054*t)
				m._cara(previo-r,previo+r,p+r,p-r,Color(.11,.079,.034))
				previo=p
				var s:=1. if j%2 else -1.
				var tono:=Color(.047,.094,.018).lerp(Color(.39,.42,.09),rng.randf_range(.06,.68))
				var hoja:=Vector3(s,.58,.21)*(.21-.12*t)
				m._folio(p+hoja,hoja,Vector3(-hoja.y,hoja.x,0)*.74,Vector3.BACK*.09,tono)

# Coordenadas de la subida desde el umbral hacia la calle oeste.
const GIRO:=.208
const RAMPA:=Transform3D(Basis(Vector3.UP,GIRO),Vector3(-15.11,0.,-25.59))
const PELDANO:=.42
const INICIO:=28.86
const ALTO:=10.71
const NIVEL:=.045
const RADIO:=1.26

static func peso(p:Vector3)->float:
	var q:=RAMPA.affine_inverse()*p
	return (1.-smoothstep(1.48,2.01,absf(q.x)))*(1.-smoothstep(INICIO-2.8,INICIO+1.,q.z))*smoothstep(-.4,.15,q.z)

static func _altura(i:float)->float:
	var fila:=clampf(i,0.,66.)
	return NIVEL+(ALTO-NIVEL)*(floor(fila/11.)*9.+minf(fmod(fila,11.),9.))/54.

static func cota(p:Vector3)->float:
	var q:=RAMPA.affine_inverse()*p
	if q.z<0. or absf(q.x)>RADIO+.2: return NIVEL
	return _altura((INICIO-q.z)/PELDANO+.39)

# Mantener libre el gálibo de la senda entre los antiguos riscos decorativos.
static func apartar(planta:Node3D,caja:AABB):
	var local:=RAMPA.affine_inverse()*planta.transform
	var limites:AABB=local*caja
	var centro:=limites.get_center()
	if limites.end.z<.25 or limites.position.z>INICIO or absf(centro.x)>10.: return
	var y:=_altura((INICIO-clampf(centro.z,0.,INICIO))/PELDANO)
	if limites.end.y<y-.34 or limites.position.y>y+4.4: return
	var lado:=1. if centro.x>0. else -1.
	var retiro:=1.24+limites.size.x*.47-absf(centro.x)
	if retiro>0.: planta.position+=RAMPA.basis.x*lado*retiro

func _subida():
	m.set("tr",RAMPA)
	var estado:=rng.state
	rng.seed=38271
	# Dos pretiles continuos comparten el eje físico de los descansillos.
	for lado in [-1,1]:
		var borde:=RAMPA*Vector3(lado*(RADIO+.17),0.,14.63)
		var pared:CollisionShape3D=m._tope(borde.x,borde.z,.34,29.24)
		pared.rotation.y=GIRO
		pared.shape.size.y=15.
		pared.position.y=6.
	var tope:=RAMPA*Vector3(0,ALTO,.016)
	var sello:CollisionShape3D=m._tope(tope.x,tope.z,3.24,.39)
	sello.position.y=ALTO+1.
	sello.rotation.y=GIRO
	for i in range(-2,69):
		var z:=INICIO-(i+.5)*PELDANO
		var y:=_altura(i+1.)
		var descanso:=i<0 or i>=66 or i%11>=9
		var junta:=rng.randf_range(-.61,.61)
		# La huella baja en el centro por el desgaste. Los bordes retienen musgo.
		for lado in [-1,1]:
			var w:float=1.48-lado*junta
			var x:float=junta+lado*w*.5
			var tono:=CALIZA.lerp(GRANITO,rng.randf_range(.15,.55))
			m._s(x,y-.154,z,w-.009,.312,PELDANO+.006,tono,rng.randf_range(-.016,.016),lado*.017)
			if i<0: continue
			var x0:float=lado*(1.51+.067*sin(i*.81))
			var h:=.28+.17*sin(i*.48+lado)+(.56 if descanso else 0.)
			m._s(x0,y+h*.5-.31,z,.55,h+.62,.44,GRANITO*rng.randf_range(.7,1.05),.06*cos(i),.07*sin(i))
			if i%2==0:
				_brote("shd_mossy_grass_02",x0*.79,y-.016,z,rng.randf_range(.34,.83))
			if i%3==1:
				_brote("shd_fern_01",x0*.91,y+.009,z,.54+.39*sin(i))
			if i%4==0:
				_brote("pn_fantasyforest_mossyrock_5",lado*2.18,y-.81,z,1.78)
				_brote("pn_mountains_bush2",lado*2.37,y-.15,z,1.67)
			if i%11==8:
				var alto:float=1.13+.84*sin(i*.27+lado)
				m._muro(lado*1.79,z,.92,alto,.94,0.,GRANITO,y-.26)
				m._s(lado*1.79,y+alto-.21,z,1.03,.22,1.05,CALIZA)
				_brote("ss_hangingivy_01",lado*1.47,y+alto-.11,z+.61,alto+.31,true)
			if i%2==1:
				var p:=Vector3(lado*rng.randf_range(.38,1.24),y+.029,z)
				m._folio(p,Vector3(.048,.012,.057),Vector3(-.031,0,.03),Vector3.UP*.009,Color(.42,.24,.046))
		if i>=0:
			m._s(0.,y*.5-.24,z,3.37,y+.08,.43,VIEJA)
	for i in [15,39,58]:
		var z:float=INICIO-i*PELDANO
		var y:=_altura(i)
		for lado in [-1,1]:
			var x:float=lado*2.22
			var h:float=3.73 if lado==1 or i==39 else 1.94
			m._muro(x,z,1.21,h,1.49,0.,GRANITO,y-.47)
			if lado==1 or i==39:
				m._s(x,y+h-.38,z,1.4,.26,1.62,CALIZA)
				# Arranques desiguales de las bóvedas perdidas.
				for k in (5 if i==39 and lado<0 else 3):
					var a:float=.15+k*.235
					m._s(lado*(1.93*cos(a)-.11),y+h-.31+1.93*sin(a),z,.54,.48,1.1,CALIZA*rng.randf_range(.66,.93),0,lado*a)
				_brote("ss_hangingivy_02",lado*1.39,y+h+.51,z+.61,2.4,true)
			else:
				m._s(x+.16,y+h-.29,z,.64,.42,.99,GRANITO,.21,.17)
			_brote("shd_fern_01",x*.81,y+h-.19,z+.34,1.21)
			_brote("ss_hangingivy_02",x,y+h-.23,z+.79,2.11,true)
			_brote("pn_mountains_bush1",x,y+h-.39,z,1.52)
	# El acceso sigue tapiado. La doble rosca recoge los arcos de los monolitos.
	m._arco(0.,ALTO+2.99,.24,1.42,.29,.68,GRANITO,.5)
	for lado in [-1,1]:
		m._muro(lado*1.57,.24,.33,3.,.69,0.,GRANITO,ALTO)
		_brote("ss_hangingivy_02",lado*1.58,ALTO+3.46,.72,1.93,true)
	# Cascotes y frondas en las orillas, con el eje central despejado.
	for i in 58:
		var lado:=1. if i%2 else -1.
		var z:=rng.randf_range(1.34,28.5)
		var y:=_altura(ceilf((INICIO-z)/PELDANO))
		var x:=lado*rng.randf_range(.94,1.25)
		_brote("ss_rubble_01" if i%3==0 else "shd_mossy_grass_02",x,y-.041,z,rng.randf_range(.31,.59))
		if i%6==1:
			_brote("shd_flower_white_02",x,y+.01,z,.56)
	for j in 9:
		var x:float=-1.24+j*.31
		_brote("ss_hangingivy_02",x,ALTO+4.83-absf(x)*.92,.47,.61+.69*absf(x)+.35*cos(j*2.7),true)
	m._fin("TorreDaHedra")
	preload("res://escenas/hedra_portada.gd").new().montar(m,RAMPA.translated_local(Vector3.UP*ALTO))
	rng.state=estado
	m.set("tr",SITIO)

func _brote(id:String,x:float,y:float,z:float,tam:float,cuelga:=false):
	m._pieza(id,RAMPA*Vector3(x,y,z),tam,GIRO if cuelga else rng.randf_range(0.,TAU),cuelga,false)


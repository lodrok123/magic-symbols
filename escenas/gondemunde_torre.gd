extends RefCounted
## TORRE DA HEDRA POR DENTRO Y SU PUERTA (21/12/2026, ruta hasta el pantano, bloque 2). Solo en el estudio `incrustado` (escenas/gondemunde.gd).
## El juego no tiene alturas de 10 m: la rampa de la torre sigue cerrada abajo y se entra por la puerta del pie de la rampa (tres cerrojos, uno por obra) a la
## PLANTA BAJA; de ahí se sube de planta en planta, como en la Torre Verde: cada planta es una sala propia, en casillas reales del mapa (Ruinas_01.txt, filas 33-48,
## detrás de la cámara del camino) y la escalera es un fundido. Tres plantas con su cuba (el agua sube contigo: el haz de agua llena la cuba y se abre la reja
## de la escalera) y la cima con el sello de tierra. El mapa pone las piezas (rejas, cubas, cofre); aquí va la piedra, los topes y las luces.
##
## Cada sala mide 7 columnas × 8 filas de casillas (21/12: eran 5 de ancho; las plantillas aceptadas de las plantas piden sitio). Columnas locales 1-5 = suelo; 0 y 6, macizo. Filas locales:
##   0 el tramo de escalera hacia arriba (columna 3)   1 la reja (columna 3) y el muro   2-6 el suelo (llegada en la 6)   7 la escalera hacia abajo (columna 3)
## La cima no tiene escalera de subida: abierta al cielo, de la fila 2 a la 6, con un parapeto bajo con almenas.
const Hedra=preload("res://escenas/gondemunde_hedra.gd")
const CASILLA:=2.3
const PIEDRA=Color(.33,.31,.251)
const CAL=Color(.55,.475,.342)
const GRIS=Color(.285,.266,.207)
const NEGRO=Color(.02,.02,.018)
## id → [columna del mapa de la esquina, fila]. Dos salas de 7 columnas por fila de salas, y la cima en la esquina del fondo (22/12: lo más lejos del estudio que cabe en el mapa, para que desde allí arriba no se vea su borde de césped; el mapa llega a la fila 54).
const SALAS:={
	"baja":Vector2i(0,33),
	"p1":Vector2i(7,33),
	"p2":Vector2i(0,41),
	"cima":Vector2i(7,47),
}
## Puerta de la torre, en el sistema de la rampa (z local hacia la calle, la torre al norte).
const PUERTA_Z:=29.45
const PUERTA_ANCHO:=1.26
const ALTO_SALA:=3.6
const COL_C:=3                            ## columna local de la escalera y la reja
const ANCHO_S:=7
const ALTO_S:=8
const ALTO_PARAPETO:=1.15               ## u: parapeto de la cima

var m:Node3D
var salas:Dictionary={}                 ## id de sala → nodos que la dibujan (solo la vista: los choques y la lógica no se tocan)

## El centro de la casilla (c, r) del mapa en el espacio del estudio.
static func centro(c:int,r:int)->Vector3:
	return Vector3((c-9)*CASILLA,0.,r*CASILLA-34.85)

## La casilla local (lx, ly) de una sala, en el mapa.
static func casilla(sala:String,lx:int,ly:int)->Vector2i:
	var o:Vector2i=SALAS[sala]
	return Vector2i(o.x+lx,o.y+ly)

## El punto donde está la puerta, en el espacio del estudio.
static func puerta_pos()->Vector3:
	return Hedra.RAMPA*Vector3(0,0,PUERTA_Z)

func montar(estudio:Node3D):
	m=estudio
	var estado:int=m.rng.state
	var antes:Transform3D=m.get("tr")
	m.set("tr",Hedra.RAMPA)
	_marco_puerta()
	m._fin("TorrePuerta")
	m.set("tr",Transform3D.IDENTITY)
	for id in SALAS:
		var n0:int=m.get_child_count()
		_sala(id)
		m._fin("TorreInterior_"+id)
		var nodos:Array=[]
		for k in range(n0,m.get_child_count()):
			nodos.append(m.get_child(k))
		salas[id]=nodos          # lo que dibuja esta sala (la sección y sus luces y piezas): escenas/gondemunde_obras.gd enseña solo la de la planta donde está la jugadora
	m.set("tr",antes)
	m.rng.state=estado
	m.set_meta("torre_salas",salas)

## Jambas, dintel y cornisa de la puerta, con tres huecos para los cerrojos (los pone la obra, encendidos o apagados).
func _marco_puerta():
	for lado in [-1,1]:
		m._s(lado*(PUERTA_ANCHO+.27),1.75,PUERTA_Z,.54,3.5,.8,GRIS)
		m._s(lado*(PUERTA_ANCHO+.27),3.55,PUERTA_Z,.7,.2,.95,CAL)
	m._s(0,3.72,PUERTA_Z,PUERTA_ANCHO*2+1.3,.46,.86,PIEDRA)
	m._s(0,4.07,PUERTA_Z,PUERTA_ANCHO*2+1.5,.26,1.0,CAL)
	m._s(0,.04,PUERTA_Z+.1,PUERTA_ANCHO*2+.5,.12,1.2,CAL*.9)    # umbral

func _sala(id:String):
	var o:Vector2i=SALAS[id]
	var xc:=centro(o.x+COL_C,0).x
	var z0:=centro(0,o.y).z                 # fila 0
	var z7:=centro(0,o.y+7).z               # fila 7
	var cima:=id=="cima"
	var zn:=centro(0,o.y+2).z-CASILLA*.5 if cima else z0-CASILLA*.5   # borde norte del suelo
	var zm:=(zn+z7+CASILLA*.5)*.5
	var largo:=z7+CASILLA*.5-zn
	var medio:=CASILLA*2.5                   # media anchura del suelo (cinco columnas)
	var suelo:Color=(PIEDRA*.9) if not cima else (CAL*.78)
	var alto:float=ALTO_PARAPETO if cima else ALTO_SALA
	m._s(xc,-.07,zm,medio*2+.6,.2,largo+.6,suelo,0,.003)
	for lado in [-1,1]:
		m._muro(xc+lado*(medio+.25),zm,largo,alto,.5,PI*.5,GRIS)
		if not cima:
			# Marcas del nivel del agua en las paredes: el depósito estuvo lleno hasta aquí.
			m._s(xc+lado*(medio-.02),1.25,zm,.05,.3,largo-.4,CAL*.62)
		m._tope(xc+lado*(medio+.25),zm,.5,largo)
	if cima:
		# Norte: el parapeto bajo cierra la sala. Almenas en los tres lados (sillares sueltos sobre el parapeto, sin tocar el borde sur).
		m._muro(xc,zn-.25,medio*2+1.,alto,.5,0,GRIS)
		m._tope(xc,zn-.25,medio*2+1.,.5)
		var n:int=int(largo/1.4)
		for k in range(n):
			var z:float=zn+.7+k*(largo-1.4)/maxf(1.,n-1.)
			for lado in [-1,1]:
				m._s(xc+lado*(medio+.25),alto+.28,z,.5,.56,.62,CAL,0,.02)
		for k in 9:
			m._s(xc-medio+.3+k*(medio*2-.6)/8.,alto+.28,zn-.25,.62,.56,.5,CAL,0,.02)
	else:
		# Norte: macizo en filas 0 y 1 salvo la columna central, más el muro de cierre.
		for lado in [-1,1]:
			var x:float=xc+lado*CASILLA*1.5
			m._muro(x,(z0+centro(0,o.y+1).z)*.5,CASILLA*2,alto,CASILLA*2,0,GRIS)
			m._tope(x,(z0+centro(0,o.y+1).z)*.5,CASILLA*2,CASILLA*2)
		m._muro(xc,z0-CASILLA*.5-.25,medio*2+1.,alto,.5,0,GRIS)
		m._tope(xc,z0-CASILLA*.5-.25,medio*2+1.,.5)
		# La escalera de subida detrás de la reja: cinco peldaños y la boca a oscuras.
		for i in 5:
			m._s(xc,.1*(i+1)+.03,z0+.9-i*.45,CASILLA*.86,.2*(i+1),.44,PIEDRA*(1.05+.04*i))
		m._s(xc,1.7,z0-CASILLA*.5+.04,CASILLA,ALTO_SALA-.4,.08,NEGRO)
	# Sur: un parapeto bajo para que la cámara vea la sala, y la escalera de bajada (el hueco de la columna central).
	for lado in [-1,1]:
		var x:float=xc+lado*CASILLA*1.5
		m._muro(x,z7,CASILLA*2,.9,CASILLA,0,GRIS)
		m._tope(x,z7,CASILLA*2,CASILLA)
	m._muro(xc,z7+CASILLA*.5+.25,medio*2+1.,.9,.5,0,GRIS)
	m._tope(xc,z7+CASILLA*.5+.25,medio*2+1.,.5)
	m._s(xc,.02,z7,CASILLA*.9,.1,CASILLA*.9,CAL*.7)           # la losa de la escalera de bajada
	# Escombro en los bordes para que no sea una caja vacía (sin matas: la sala es de piedra).
	for k in 4:
		var x:float=xc+(-1. if k%2==0 else 1.)*medio*.85
		var z:=lerpf(centro(0,o.y+2).z,centro(0,o.y+6).z,k/3.)
		m._pieza("ss_rubble_01",Vector3(x,.03,z),.7+.1*k,k*1.3)
	if cima:
		m._luz(Vector3(xc,5.5,zm),"fff4dc",2.6,20.)         # luz de día
	else:
		m._luz(Vector3(xc,2.8,zm),"ffbc57",1.3,11.)
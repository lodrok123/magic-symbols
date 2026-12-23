extends RefCounted
## LA PUERTA DE LA TORRE DE HEDRA (21/12/2026). Solo en el estudio `incrustado` (escenas/gondemunde.gd).
## El juego no tiene alturas de 10 m: la rampa de la torre sigue cerrada abajo y se entra por la puerta del pie de la rampa (tres cerrojos, uno por obra).
## 22/12/2026: las plantas, que eran cuatro salas de este mismo mapa, son ahora un nivel propio (GondTorre, herramientas/montar_gondemunde.py). Aquí queda el marco de la puerta.
const Hedra=preload("res://escenas/gondemunde_hedra.gd")
const CASILLA:=2.3
const PIEDRA=Color(.33,.31,.251)
const CAL=Color(.55,.475,.342)
const GRIS=Color(.285,.266,.207)
## Puerta de la torre, en el sistema de la rampa (z local hacia la calle, la torre al norte).
const PUERTA_Z:=29.45
const PUERTA_ANCHO:=1.26

var m:Node3D

## El centro de la casilla (c, r) del mapa en el espacio del estudio.
static func centro(c:int,r:int)->Vector3:
	return Vector3((c-9)*CASILLA,0.,r*CASILLA-34.85)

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
	m.set("tr",antes)
	m.rng.state=estado

## Jambas, dintel y cornisa de la puerta, con tres huecos para los cerrojos (los pone la obra, encendidos o apagados).
func _marco_puerta():
	for lado in [-1,1]:
		m._s(lado*(PUERTA_ANCHO+.27),1.75,PUERTA_Z,.54,3.5,.8,GRIS)
		m._s(lado*(PUERTA_ANCHO+.27),3.55,PUERTA_Z,.7,.2,.95,CAL)
	m._s(0,3.72,PUERTA_Z,PUERTA_ANCHO*2+1.3,.46,.86,PIEDRA)
	m._s(0,4.07,PUERTA_Z,PUERTA_ANCHO*2+1.5,.26,1.0,CAL)
	m._s(0,.04,PUERTA_Z+.1,PUERTA_ANCHO*2+.5,.12,1.2,CAL*.9)    # umbral

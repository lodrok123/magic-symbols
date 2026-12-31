extends "res://objetos/salida_nivel_3d.gd"
## 22/12/2026 · UNA SALIDA QUE ES EL FINAL DE LA BUILD (`HiloDemo.FIN_DE_LA_BUILD`). Es una `SalidaNivel3D` (mismas casillas, mismo modo, la misma regla de «no se dispara al aparecer» y de «una reja
## cerrada no cuenta»), pero al usarla NO viaja: enseña el final (`FinDemo.terminar`). La crea `FinDemo.sustituir_salida` en lugar de la salida que montó el mapa, y solo cuando la build acaba aquí;
## con otro valor la salida del mapa sigue viajando como siempre. Conserva `destino` (las pruebas y el mapa lo leen) pero no lo precarga: no se va a ir allí.
## Se desarma al disparar: hay que salir de sus casillas y volver a entrar para repetir el final (Continuar deja a la jugadora en el patio, fuera de ellas).

const PREFIJO_SENAL: String = "fin:"

var fin: String = ""                     ## qué final enseña (`HiloDemo.FIN_…`)


func _ready() -> void:
	var real: String = destino
	destino = ""                         # sin destino no hay nada que precargar
	super._ready()
	destino = real


## Devuelve true si ha salido el final. La señal `usada` lleva «fin:<final>» en vez de un destino, para que lo oigan las pruebas igual que oyen un viaje.
func usar() -> bool:
	veces += 1
	armada = false
	if fin == HiloDemo.FIN_FRAGA and FinDemo.terminada(fin):
		return false
	var salio: bool = FinDemo.terminar(self, global_position + Vector3.UP, fin)
	if salio:
		usada.emit(PREFIJO_SENAL + fin)
	return salio

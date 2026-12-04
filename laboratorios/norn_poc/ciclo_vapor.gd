extends RefCounted
## Prototipo: unidades enteras de material, no litros ni una simulación térmica.
## Cada operación mueve inventario; un recipiente lleno nunca consume la nube.

const INICIAL: int = 8
var agua_origen: int = INICIAL
var vapor_origen: int = 0
var vapor_destino: int = 0
var agua_destino: int = 0
var capacidad_destino: int = 6
var conducto_abierto: bool = true


func evaporar(cantidad: int = 2) -> int:
	var n: int = mini(maxi(cantidad, 0), agua_origen)
	agua_origen -= n
	vapor_origen += n
	return n


func soplar(cantidad: int = 2) -> int:
	if not conducto_abierto:
		return 0
	var n: int = mini(maxi(cantidad, 0), vapor_origen)
	vapor_origen -= n
	vapor_destino += n
	return n


func condensar(cantidad: int = 2) -> int:
	var libre: int = maxi(0, capacidad_destino - agua_destino)
	var n: int = mini(mini(maxi(cantidad, 0), vapor_destino), libre)
	# Se calcula primero lo que cabe. El resto sigue siendo vapor recuperable.
	vapor_destino -= n
	agua_destino += n
	return n


func total() -> int:
	return agua_origen + vapor_origen + vapor_destino + agua_destino


func resuelto() -> bool:
	return agua_destino >= 6

extends RefCounted
## Receta provisional 4 -> 3 de residuo + 1 de vapor. La rotura conserva
## el residuo como escombro; repetir calor no vuelve a fabricar productos.

const INICIAL: int = 4
var humeda: int = INICIAL
var residuo: int = 0
var vapor: int = 0
var escombro: int = 0


func secar(ocupada: bool = false) -> bool:
	# No materializar una colisión alrededor de un personaje que ocupa el hueco.
	if ocupada or humeda < 4:
		return false
	humeda -= 4
	residuo += 3
	vapor += 1
	return true


func romper() -> bool:
	if residuo == 0:
		return false
	escombro += residuo
	residuo = 0
	return true


func bloquea() -> bool:
	return residuo > 0


func total() -> int:
	return humeda + residuo + vapor + escombro

extends RefCounted
## Cantidades en u³ equivalentes. Las conversiones mueven inventario y los
## receptores llenos dejan el sobrante recuperable. No depende del render.
var agua: float = 8.0
var vapor: float = 0.0
var condensada: float = 0.0
var capacidad: float = 6.0
var baba: float = 4.0
var solido: float = 0.0
var escombro: float = 0.0

func evaporar(n: float) -> float:
	if not is_finite(n): return 0
	var q: float = minf(maxf(n,0),agua)
	agua -= q
	vapor += q
	return q

func condensar(n: float) -> float:
	if not is_finite(n): return 0
	var q: float = minf(minf(maxf(n,0),vapor),maxf(0,capacidad-condensada))
	vapor -= q
	condensada += q
	return q

func secar(ocupada: bool = false) -> bool:
	if ocupada or baba < 4: return false
	baba -= 4
	solido += 3
	vapor += 1
	return true

func romper() -> float:
	var q: float = solido
	escombro += solido
	solido = 0
	return q

func total() -> float:
	return agua+vapor+condensada+baba+solido+escombro

func guardar() -> Dictionary:
	return {"agua":agua,"vapor":vapor,"condensada":condensada,"capacidad":capacidad,"baba":baba,"solido":solido,"escombro":escombro}

func cargar(datos: Dictionary) -> bool:
	for k in guardar():
		var n: float = float(datos.get(k, -1))
		if not is_finite(n) or n < 0: return false
	if float(datos.condensada) > float(datos.capacidad): return false
	for k in guardar(): set(k,float(datos[k]))
	return true

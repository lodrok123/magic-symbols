extends RefCounted
## La densidad ordena el dibujo y la extracción. Cada líquido conserva
## identidad y volumen: un tono mezclado no convierte todo en agua.
const TIPOS: Dictionary = {
	"agua": {"densidad":1.0,"color":Color(0.18,0.65,0.88,0.88)},
	"aceite": {"densidad":0.8,"color":Color(0.86,0.65,0.12,0.88)},
	"salmuera": {"densidad":1.2,"color":Color(0.45,0.25,0.72,0.9)}}
var cantidades: Dictionary = {}

func anadir(id: String, n: float) -> bool:
	if not TIPOS.has(id) or not is_finite(n) or n <= 0: return false
	cantidades[id] = float(cantidades.get(id,0)) + n
	return true

func capas() -> Array[Dictionary]:
	var filas: Array[Dictionary] = []
	for id in cantidades:
		if float(cantidades[id]) > 0:
			filas.append({"id":id,"volumen":cantidades[id],"densidad":TIPOS[id].densidad,"color":TIPOS[id].color})
	filas.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a.densidad)>float(b.densidad))
	return filas

func extraer_superficie(n: float) -> Dictionary:
	var retirado: Dictionary = {}
	if not is_finite(n) or n <= 0: return retirado
	var orden: Array[Dictionary] = capas()
	orden.reverse()
	for capa in orden:
		var q: float = minf(n,float(capa.volumen))
		cantidades[capa.id] -= q
		retirado[capa.id] = q
		n -= q
		if n <= 0: break
	return retirado

func total() -> float:
	var n: float = 0
	for q in cantidades.values(): n += float(q)
	return n

func guardar() -> Dictionary:
	return cantidades.duplicate()

func cargar(datos: Dictionary) -> bool:
	for id in datos:
		if not TIPOS.has(id) or not is_finite(float(datos[id])) or float(datos[id]) < 0: return false
	cantidades = datos.duplicate()
	return true

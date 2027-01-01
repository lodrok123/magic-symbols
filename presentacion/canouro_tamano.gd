extends RefCounted
## 27/12/2026 · EL TAMAÑO DEL CANOURO JEFE, en un solo sitio: lo leen el combate (escenas/canouro_encuentro.gd), el actor de escenas
## (canouro_actor.gd) y Alt+F9 (canouro_pulido.gd). Archivo aparte y sin precargas para que nadie cierre un círculo al leerlo.

static var JEFE := 1.90                 ## × el modelo (1,07 u de alto). Variable para poder medir otro tamaño (ponerlo antes de cargar)
const ANTES := 1.70                     ## el de antes del 27/12: lo enseña Alt+F9 y con él se hicieron los gestos C34…C36


## Lleva al tamaño de hoy una medida tomada sobre el cuerpo cuando medía ×1,7: dónde cae un efecto, dónde toca el morro, hasta dónde llega el
## mordisco. Los 36 gestos escalan exactos con el cuerpo (docs/conceptos/canouro_combate/tamano/medidas.txt), así que con esto cada cosa queda
## respecto al cuerpo igual que estaba. NO es para lo que es del escenario o de la jugadora (radio de la carga, distancia a la que ataca).
static func de_antes(v: float) -> float:
	return v * JEFE / ANTES

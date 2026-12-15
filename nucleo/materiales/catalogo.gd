extends RefCounted

## Parámetros de diseño. Densidad relativa al agua, absorción máxima como
## fracción de masa seca. Los coeficientes de contacto combinan dos caras.
const IDS: PackedStringArray = ["madera","vegetal","piedra","metal","cristal","tela","hielo"]
# Capacidad específica relativa y velocidad de intercambio por segundo.
const TERMICA := {
	"madera":Vector2(1.7,0.42), "vegetal":Vector2(2.0,0.5),
	"piedra":Vector2(0.9,0.85), "metal":Vector2(0.5,2.4),
	"cristal":Vector2(0.8,0.7), "tela":Vector2(1.3,0.55),
	"hielo":Vector2(2.1,1.0)
}
const POR_TIPO := {
	"seto":"vegetal","tronco":"madera","puerta_goblin":"madera","torre_goblin":"madera",
	"puente":"madera","telarana":"tela","cuerda":"tela","barril":"madera",
	"placa":"piedra","pulsador":"piedra","nexo_rayo":"metal","cuenco":"piedra",
	"totem":"piedra","arbol":"vegetal","emisor_rayo":"metal"
}
const DATOS := {
	"madera":{"densidad":0.70,"estatica":0.57,"dinamica":0.39,"rodadura":0.045,"restitucion":0.32,"absorcion":0.35,"arde":true,"conduce":false,"magnetico":false,"color":"c07b43"},
	"vegetal":{"densidad":0.55,"estatica":0.72,"dinamica":0.55,"rodadura":0.09,"restitucion":0.12,"absorcion":0.55,"arde":true,"conduce":false,"magnetico":false,"color":"83b054"},
	"piedra":{"densidad":2.60,"estatica":0.70,"dinamica":0.52,"rodadura":0.035,"restitucion":0.18,"absorcion":0.04,"arde":false,"conduce":false,"magnetico":false,"color":"9c9eac"},
	"metal":{"densidad":7.80,"estatica":0.44,"dinamica":0.31,"rodadura":0.012,"restitucion":0.48,"absorcion":0.0,"arde":false,"conduce":true,"magnetico":true,"color":"86aabe"},
	"cristal":{"densidad":2.40,"estatica":0.46,"dinamica":0.30,"rodadura":0.025,"restitucion":0.25,"absorcion":0.0,"arde":false,"conduce":false,"magnetico":false,"color":"c49cef"},
	"tela":{"densidad":0.40,"estatica":0.81,"dinamica":0.65,"rodadura":0.14,"restitucion":0.06,"absorcion":1.20,"arde":true,"conduce":false,"magnetico":false,"color":"dc6448"},
	"hielo":{"densidad":0.90,"estatica":0.055,"dinamica":0.026,"rodadura":0.008,"restitucion":0.14,"absorcion":0.0,"arde":false,"conduce":false,"magnetico":false,"color":"9eeaff"}
}

static func ficha(id: String) -> Dictionary:
	if not DATOS.has(id):
		return {}
	var datos: Dictionary = DATOS[id].duplicate(true)
	datos["id"] = id
	return datos

static func masa(id: String, volumen: float, humedad: float = 0.0) -> float:
	if not DATOS.has(id) or not is_finite(volumen) or not is_finite(humedad):
		return 0.0
	var perfil: Dictionary = DATOS[id]
	return 1000.0*maxf(0,volumen)*float(perfil.densidad)*(1.0+float(perfil.absorcion)*clampf(humedad,0,1))

static func contacto(a: String, b: String, humedad: float = 0.0, helado: bool = false) -> Dictionary:
	if not DATOS.has(a) or not DATOS.has(b):
		return {}
	var uno: Dictionary = DATOS[a]
	var dos: Dictionary = DATOS[b]
	var factor := 1.0-0.45*clampf(humedad,0,1)
	var resultado := {}
	for k in ["estatica","dinamica","rodadura","restitucion"]:
		var valor := sqrt(float(uno[k])*float(dos[k]))
		if k != "restitucion":
			valor = minf(valor,float(DATOS.hielo[k])) if helado else valor*factor
		resultado[k] = valor
	return resultado

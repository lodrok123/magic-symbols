extends RefCounted

## Estado por instancia. El perfil compartido no se modifica al aplicar una runa.
const Catalogo = preload("res://nucleo/materiales/catalogo.gd")
var id: String
var humedad := 0.0
var helado := false
var ardiendo := false
var fundido := false
var volumen: float

func _init(nombre: String, metros_cubicos: float = 0.064) -> void:
	id = nombre if Catalogo.DATOS.has(nombre) else ""
	volumen = maxf(0.0,metros_cubicos) if is_finite(metros_cubicos) else 0.0

func masa() -> float:
	return Catalogo.masa(id,volumen,humedad)

func contacto(suelo: String) -> Dictionary:
	return Catalogo.contacto(id,suelo,humedad,helado)

func prever(fuente: Variant) -> String:
	if id.is_empty() or fundido:
		return ""
	var m := Materia.de(fuente)
	if Materia.calienta(m) and helado:
		return "deshiela"
	if Materia.calienta(m) and humedad>0 and m.get("elemento")!="magma":
		return "seca"
	if ardiendo and (Materia.riega(m) or Materia.enfria(m)):
		return "apaga"
	if Materia.enfria(m) and humedad>0:
		return "congela" if not helado else ""
	if Materia.riega(m):
		return "moja" if humedad<1 and not helado else ""
	return Materia.reaccion(m,id,{"mojado":humedad>0,"helado":helado,"ardiendo":ardiendo})

func aplicar(fuente: Variant) -> String:
	var cambio := prever(fuente)
	match cambio:
		"moja": humedad = minf(1,humedad+0.5)
		"seca": humedad = maxf(0,humedad-0.5)
		"apaga":
			ardiendo = false
			humedad = 0.5
		"prende","prende_fuerte":
			ardiendo = true
			humedad = 0
			helado = false
		"congela","escarcha","rigida": helado = true
		"deshiela": helado = false
		"funde": fundido = true
	return cambio

extends RefCounted

## Estado por instancia. El perfil compartido no se modifica al aplicar una runa.
const Catalogo = preload("res://nucleo/materiales/catalogo.gd")
var id: String
var humedad := 0.0
var helado := false
var ardiendo := false
var fundido := false
var volumen: float
var temperatura := 20.0
var electrificada := false
var cubierta := false
var posicion_ambiente := Vector3.ZERO

func _init(nombre: String, metros_cubicos: float = 0.064) -> void:
	id = nombre if Catalogo.DATOS.has(nombre) else ""
	if id == "hielo":
		temperatura = -8.0
	volumen = maxf(0.0,metros_cubicos) if is_finite(metros_cubicos) else 0.0

func masa() -> float:
	return Catalogo.masa(id,volumen,humedad)

func capacidad() -> float:
	var perfil: Vector2 = Catalogo.TERMICA.get(id,Vector2.ZERO)
	return maxf(0.001,masa()*perfil.x)

func transferencia() -> float:
	var perfil: Vector2 = Catalogo.TERMICA.get(id,Vector2.ZERO)
	return perfil.y

func conductor() -> bool:
	return not fundido and not id.is_empty() and (bool(Catalogo.DATOS[id].conduce) or (humedad>=0.35 and not helado))

func fuerza_magnetica(distancia: float, intensidad: float) -> float:
	if fundido or id.is_empty() or not Catalogo.DATOS[id].magnetico or not is_finite(distancia) or not is_finite(intensidad):
		return 0.0
	return signf(distancia)*clampf(intensidad,-1,1)*90.0/(1.0+distancia*distancia)

func contacto(suelo: String) -> Dictionary:
	return Catalogo.contacto(id,suelo,humedad,helado)

## Para mecanismos que solo intercambian agua, sin consumir la pieza.
func ajustar_humedad(fuente: Variant) -> bool:
	var cambio := prever(fuente)
	if cambio not in ["moja","seca"]:
		return false
	aplicar(fuente)
	return true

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

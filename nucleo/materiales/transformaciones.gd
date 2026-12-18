extends RefCounted

## Consulta sin efectos. Cada combinación crea una pieza independiente.
const Pieza = preload("res://nucleo/materiales/estado_material.gd")
const Suelo = preload("res://mundo/estados_suelo_3d.gd")
const FUENTES := {
	"agua": preload("res://nucleo/water_rune.tres"),
	"hielo": preload("res://nucleo/ice_rune.tres"),
	"fuego": preload("res://nucleo/fire_rune.tres"),
	"viento": preload("res://nucleo/wind_rune.tres"),
	"tierra": preload("res://nucleo/earth_rune.tres"),
	"rayo": preload("res://nucleo/lightning_rune.tres"),
	"magma": preload("res://nucleo/magma_rune.tres"),
	"naturaleza": preload("res://nucleo/naturaleza_rune.tres")
}

static func consultar(id: String, fuente: Variant, humedad := 0.0, helado := false, ardiendo := false) -> Dictionary:
	if not Pieza.Catalogo.DATOS.has(id) or not is_finite(humedad):
		return {}
	var p := Pieza.new(id)
	p.humedad = clampf(humedad, 0, 1)
	p.helado = helado
	p.ardiendo = ardiendo
	var antes := _estado(p)
	var base := Materia.reaccion(Materia.de(fuente), id, {
		"mojado": p.humedad > 0, "helado": helado, "ardiendo": ardiendo})
	var cambio := p.aplicar(fuente)
	return {"base": base, "pieza": cambio, "antes": antes, "despues": _estado(p)}

static func prever_mezcla(eleccion: Dictionary, id: String, humedad := 0.0, helado := false, ardiendo := false) -> Dictionary:
	var mezcla := Sintesis.afinidad(eleccion)
	var elemento := String(mezcla.elemento)
	mezcla["material"] = consultar(id, FUENTES.get(elemento), humedad, helado, ardiendo)
	mezcla["suelo"] = suelo(elemento) if elemento != "" else []
	return mezcla

static func _estado(p: Pieza) -> Dictionary:
	return {"humedad": p.humedad, "helado": p.helado, "ardiendo": p.ardiendo,
		"fundido": p.fundido, "conductor": p.conductor()}

## Conserva el orden de prioridad del autómata.
static func suelo(elemento := "") -> Array:
	var filas := []
	for fila in Suelo.TRANSICIONES:
		if elemento == "" or Suelo.ELEMENTO_DE_ACCION[fila.accion] == elemento:
			filas.append(fila.duplicate(true))
	return filas

extends StaticBody3D
## Adaptador del laboratorio al contrato de objetos del juego. Botones y
## clics llaman la misma entrada; ninguna regla vive en el dibujo del objeto.
var laboratorio: Node = null
var tipo: String = ""


func spell_reacts(runa: RuneData) -> bool:
	if runa == null:
		return false
	return runa.tags.has("calor") or runa.tags.has("frio") or runa.tags.has("viento") or runa.tags.has("tierra")


func on_spell_hit(runa: RuneData, _direccion: Vector3 = Vector3.ZERO) -> void:
	if laboratorio != null and spell_reacts(runa):
		laboratorio.golpear(tipo, runa)

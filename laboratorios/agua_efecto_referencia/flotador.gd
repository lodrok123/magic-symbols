extends "res://objetos/flotador_3d.gd"
var modelo: RefCounted

func _superficie_sonda(a: AguaSim3D, p: Vector3, _t: float) -> float:
	var h: float = a.superficie_en(p)
	if modelo != null: h += modelo.altura_gradiente(Vector2(p.x,p.z)).x
	return h + reacciona_ondas * AguaOndas3D.altura_eco(p)

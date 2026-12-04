extends "res://presentacion/agua_render_3d.gd"
## Instrumentación local. No altera el comportamiento de AguaRender3D.
var subidas: int = 0
var bytes_subidos: int = 0
var reconstrucciones: int = 0
var lecturas_banco: int = 0
var cpu_acumulada_us: int = 0


func _leer(primera: bool) -> void:
	var t: int = Time.get_ticks_usec()
	super._leer(primera)
	lecturas_banco += 1
	subidas += 2
	bytes_subidos += sim.w * sim.h * 16 * 2
	cpu_acumulada_us += Time.get_ticks_usec() - t


func _reconstruir_paredes() -> void:
	super._reconstruir_paredes()
	reconstrucciones += 1

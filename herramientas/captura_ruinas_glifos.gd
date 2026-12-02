extends "res://herramientas/captura_niveles_cueva_ruinas.gd"
## Captura real del nivel y las nueve salas, con el mismo lector de reservas
## secas que su generador. Requiere renderer; no usar --headless.
const RG = preload("res://herramientas/generar_ruinas_glifos.gd")

func _escenario() -> void:
	_dir = ProjectSettings.globalize_path("res://output/ruinas_rehechas_2026-12-02/capturas")
	DirAccess.make_dir_recursive_absolute(_dir)
	_solo = ["arriba", "puzles"]
	root.get_window().size = Vector2i(1600, 900)
	await _nivel("RuinasGlifos")

func _mapa_de(nombre: String) -> Dictionary:
	var mapa: Dictionary = super._mapa_de(nombre)
	RG.adaptar_huecos(mapa)
	return mapa

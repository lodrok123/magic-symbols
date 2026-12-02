extends "res://herramientas/escenario_base.gd"
const CONTROL = preload("res://escenas/ruinas_alternativas_control.gd")

func _escenario() -> void:
	Flags.nuevo()
	Flags.i().poner("ruinasalternativasa.cat1.cofre")
	Flags.i().poner("ruinasalternativasa.cat2.premio")
	Flags.i().poner("ruinasalternativasb.cat1.cofre")
	Flags.i().poner("bosque01.sala1.hecho")
	Partida.mundo["RuinasAlternativasA"] = {"prueba": true}
	Partida.mundo["RuinasAlternativasB"] = {"prueba": true}
	CONTROL.limpiar_flags_ala("RuinasAlternativasA")
	_ok("reinicio quita los cofres del ala actual", not Flags.i().tiene("ruinasalternativasa.cat1.cofre"))
	_ok("reinicio quita las condiciones resueltas", not Flags.i().tiene("ruinasalternativasa.cat2.premio"))
	_ok("conserva las otras alas", Flags.i().tiene("ruinasalternativasb.cat1.cofre"))
	_ok("conserva niveles ajenos", Flags.i().tiene("bosque01.sala1.hecho"))
	_ok("quita solo la instantanea del ala", not Partida.mundo.has("RuinasAlternativasA") and Partida.mundo.has("RuinasAlternativasB"))

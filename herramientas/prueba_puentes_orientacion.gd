extends "res://herramientas/escenario_base.gd"
## Prueba sin ventana (5/12/2026): los puentes «b» cruzan el río y no van a lo largo de él. Antes, en un puente de DOS filas, la casilla `b` vecina contaba
## como agua y el modelo salía girado. Terra Fina: el río corre de este a oeste (filas 20-21) y el puente (9,20)-(9,21) se cruza de norte a sur: sin girar.
##   Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/prueba_puentes_orientacion.gd


func _escenario() -> void:
	await cargar("res://escenas/PruebaTerraFina.tscn", false)
	var props: Node = maqueta.get("_props")
	var puentes: Array = props.get_children().filter(func(n): return String(n.name).begins_with("puente_"))
	_ok("1 Terra Fina tiene sus dos puentes (%d)" % puentes.size(), puentes.size() == 2, str(puentes.map(func(n): return String(n.name))))
	_ok("2 sin girar: el paso va de norte a sur, cruzando el río", puentes.all(func(n): return absf((n as Node3D).rotation.y) < 0.01),
		str(puentes.map(func(n): return rad_to_deg((n as Node3D).rotation.y))))

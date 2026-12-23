extends "res://herramientas/escenario_base.gd"
## HUD DEL BRAZAL (22/12/2026, playtest «primeros minutos»): el círculo con el icono del Brazal y la «C» no sale hasta tener el Brazal en la ruta. Sin ventana:
##   python turno.py brazal_hud 600 -- --headless --fixed-fps 30 --script res://herramientas/prueba_brazal_hud.gd
## En la Cueva de Terra Fina (nivel de la ruta, mochila vacía): `EsenciasBrazal` oculto y `Guardia._activa()` falso. Con `brazal_resguardo` en la mochila: visible. Al quitarlo, otra vez oculto.
## Fuera de la ruta (`PruebaArenaCombate`, un laboratorio) sale como siempre, sin el objeto.

const ID_BRAZAL: String = "brazal_resguardo"


func _hud_brazal() -> Control:
	return root.find_child("EsenciasBrazal", true, false) as Control


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/TerrafinaC.tscn", true)
	if maqueta == null or jugador == null:
		_ok("0 la Cueva de Terra Fina carga", false)
		return
	var j: Jugador3D = jugador as Jugador3D
	var hud: Control = _hud_brazal()
	_ok("0 el HUD del Brazal existe en la cueva", hud != null)
	if hud == null or j.guardia == null:
		return
	_ok("0 la cueva es un nivel de la ruta y la mochila no lleva el Brazal", Niveles.en_ruta(String(maqueta.get("nivel"))) and Estado.i().cuenta(ID_BRAZAL) == 0, str(maqueta.get("nivel")))
	await avanzar(10)
	_ok("1 sin el Brazal no hay guardia (`Guardia._activa`)", not j.guardia._activa())
	_ok("1 y el círculo del Brazal y su tecla no se ven", not hud.visible)
	Estado.i().agregar(ID_BRAZAL, 1)
	await avanzar(10)
	_ok("2 con el Brazal en la mochila hay guardia", j.guardia._activa())
	_ok("2 y el círculo del Brazal se ve", hud.visible)
	Estado.i().quitar(ID_BRAZAL, 1)
	await avanzar(10)
	_ok("3 al quitarlo, vuelve a esconderse", not hud.visible)
	# Fuera de la ruta, como hasta ahora: sin el objeto, la guardia vale `ACTIVA`.
	maqueta.queue_free()
	await avanzar(3)
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	var hud2: Control = _hud_brazal()
	var j2: Jugador3D = jugador as Jugador3D
	if hud2 != null and j2 != null and j2.guardia != null:
		await avanzar(10)
		_ok("4 en un laboratorio (fuera de la ruta) el círculo sale sin el objeto, como siempre", j2.guardia._activa() and hud2.visible)
	else:
		_ok("4 el laboratorio carga con su HUD", false)

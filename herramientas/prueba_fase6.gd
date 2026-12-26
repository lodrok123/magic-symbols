extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · FASE 6 (robustez): una partida rota no se come la copia buena, la de una versión nueva no se pisa, el autoguardado en espera no salta de partida, la casilla que
## bloqueó un hechizo no se libera en otro nivel y una compuerta que se abre y se cierra seguido acaba donde debe. Guarda en una carpeta suya que borra al acabar.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_fase6.gd

const ESCENA: String = "res://escenas/PruebaPtRevisionPeso.tscn"
const CARPETA: String = "user://prueba_fase6"


func _escribe(p: String, txt: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(txt)
	f.close()


func _mapa_de(p: String) -> String:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	return String(d["jugadora"]["mapa_actual"]) if d is Dictionary else ""


func _limpia() -> void:
	for f in DirAccess.get_files_at(CARPETA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA.path_join(f)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA))


func _guardado() -> void:
	Partida.guardar(3, {"mapa_actual": "A"})
	Partida.guardar(3, {"mapa_actual": "B"})
	_ok("la anterior es A", _mapa_de(Partida.ruta_anterior(3)) == "A")
	_escribe(Partida.ruta(3), "{roto")
	_ok("con B rota se carga A", String(Partida.leer(3).get("jugadora", {}).get("mapa_actual", "")) == "A")
	_ok("se guarda C", Partida.guardar(3, {"mapa_actual": "C"}) and _mapa_de(Partida.ruta(3)) == "C")
	_ok("y la copia sigue siendo A, no la rota", _mapa_de(Partida.ruta_anterior(3)) == "A", _mapa_de(Partida.ruta_anterior(3)))
	var futura: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Partida.ruta(3)))
	futura["version"] = 99
	_escribe(Partida.ruta(4), JSON.stringify(futura))
	_ok("una partida de una versión nueva no se pisa", not Partida.guardar(4, {"mapa_actual": "D"}) and int(JSON.parse_string(FileAccess.get_file_as_string(Partida.ruta(4)))["version"]) == 99)
	futura["version"] = Partida.VERSION
	futura["jugadora"]["vida"] = "mucha"
	_escribe(Partida.ruta(5), JSON.stringify(futura))
	_ok("una vida que no es un número no se carga", Partida.leer(5).is_empty())


func _escenario() -> void:
	Partida.carpeta = CARPETA
	_guardado()
	await cargar(ESCENA)
	if maqueta == null:
		_limpia()
		return
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	Partida._al_cambiar_flag("pt.sala.cofre", true)
	Partida._invalidar_autoguardado()
	await avanzar_s(2.6)
	_ok("el autoguardado en espera no salta a otra partida", not FileAccess.file_exists(Partida.ruta(Partida.RANURA_AUTO)))
	Partida._al_cambiar_flag("pt.sala.cofre", true)
	await avanzar_s(2.6)
	_ok("y en la misma partida sí guarda", FileAccess.file_exists(Partida.ruta(Partida.RANURA_AUTO)))
	Partida.AUTOGUARDADO_EN_HEADLESS = false

	var c: Vector2i = celda_jugador() + Vector2i(1, 0)
	Terreno3D.bloquear_celda(c)
	HechizoVivo._liberar_si_es(HechizoVivo._id_mundo() + 1, c)
	_ok("la casilla de otro nivel sigue cerrada", Terreno3D.bloqueada(c))
	HechizoVivo._liberar_si_es(HechizoVivo._id_mundo(), c)
	_ok("la del mismo nivel se libera", not Terreno3D.bloqueada(c))

	var k := Compuerta3D.new()
	maqueta.add_child(k)
	await avanzar(2)
	var losa := k.get("_losa") as Node3D
	if losa == null:
		losa = MeshInstance3D.new()
		k.add_child(losa)
		k.set("_losa", losa)
	var estados: Array = [true, false, true, false]
	for e in estados:
		k.abierta = e
		k._aplicar(true)
		await avanzar(3)
	await avanzar_s(2.0)
	_ok("abierta y cerrada seguido, acaba cerrada en su sitio", absf(losa.position.y - float(k.get("_y_cerrada"))) < 0.001, "%.3f" % losa.position.y)
	k.queue_free()
	await avanzar(2)
	_limpia()
	Partida.carpeta = Partida.CARPETA_DEFECTO

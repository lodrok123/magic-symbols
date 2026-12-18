extends SceneTree

var fallos := 0
var hz := 60

func _initialize() -> void:
	hz = OS.get_environment("MS_HZ").to_int()
	if hz not in [30, 60, 120]:
		hz = 60
	Engine.physics_ticks_per_second = hz
	await process_frame
	await ejecutar()
	await process_frame
	print("FALLOS: ", fallos)
	quit(1 if fallos else 0)

func ejecutar() -> void:
	push_error("Falta el ensayo")
	fallos += 1

func medir(nombre: String, valor: float, unidad: String, valido: bool) -> void:
	var bien := valido and is_finite(valor)
	if not bien:
		fallos += 1
	print(("OK " if bien else "FALLO ") + nombre)
	print("MEDIDA ", JSON.stringify({"caso":nombre, "valor":valor if is_finite(valor) else null,
		"unidad":unidad, "hz":hz, "ok":bien}))

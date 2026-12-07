extends SceneTree
## 7/12/2026: al cargar un nivel salía hielo en el punto de aparición. Eran los cristales del precalentado de efectos (Vfx3D.precalentar lanza
## un hechizo de cada elemento junto a la jugadora): duran ~8 s y el velo de «Preparando efectos…» solo 1,6 s.
## Esta prueba carga un nivel dos veces (la segunda como un viaje, con `_ya_precalentado`) y cuenta los cristales al levantarse el velo.
##   godot --fixed-fps 30 --path . --script res://herramientas/prueba_hielo_aparicion.gd

const NIVEL: String = "res://escenas/PruebaBosque02.tscn"

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	await process_frame
	for vuelta in ["primera carga", "segunda carga (viaje)"]:
		var m: Node = (load(NIVEL) as PackedScene).instantiate()
		root.add_child(m)
		var f: int = 0
		while m.get("_velo") == null and f < 30:      # el velo se pone en _ready
			await process_frame
			f += 1
		f = 0
		while m.get("_velo") != null and f < 3000:
			await process_frame
			f += 1
		_ok(vuelta + ": el velo se levanta", m.get("_velo") == null, "%d fotogramas" % f)
		for i in range(45):                           # 1,5 s de juego tras el velo: lo que aterrice tarde también cuenta
			await process_frame
		var n: int = _cristales(m)
		_ok(vuelta + ": sin cristales de hielo ni marcas tras el velo", n == 0, "%d restos" % n)
		m.queue_free()
		await process_frame
		await process_frame
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## Restos de Vfx3D (cristales de hielo, marcas del suelo) vivos en la maqueta.
func _cristales(m: Node) -> int:
	var fx: Object = m.get("_fx")
	if fx == null:
		return -1
	var c: int = 0
	for n in fx.get("_restos"):
		if is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
			c += 1
	return c

extends SceneTree
## RF07 del plan de reactividad (docs/PLAN_REACTIVIDAD_2026-12-14.md): el molino separa «gira» de «trabaja» y se ve en el piñón del embrague.
## Controles del plan: rotación sin potencia, fuerza con potencia y rueda girando sin trabajar.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_rf07_molino_embrague.gd

const AGUA := preload("res://nucleo/water_rune.tres")

var _fallos: int = 0
var _senales: Array = []


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _molino(z: int, con_hechizo: bool) -> Molino3D:
	var m := Molino3D.new()
	m.hechizo = con_hechizo
	m.preparar(Vector2i(2, z), 0.3, true)
	root.add_child(m)
	return m


func _segundos(s: float) -> void:
	for i in range(int(s * 30.0)):
		await physics_frame


func _angulo(n: Node3D) -> float:
	return n.basis.get_euler().x


func _initialize() -> void:
	await process_frame
	var filas: Array[String] = []
	for y in range(40):
		filas.append("......")
	Terreno3D.mapa = filas
	Terreno3D.datos_propios = true

	# A · rotación sin potencia: un empujón (hechizo=no) hace girar la rueda y no engrana.
	var a := _molino(4, false)
	await process_frame
	_ok("A en reposo el piñón está separado de la rueda", absf(a.pinon().position.x) > Molino3D.X_PINON + 0.1 and not a.engranado(), "x %.2f" % a.pinon().position.x)
	var ang_a: float = _angulo(a.pinon())
	var giro_a: Basis = a.rueda().basis
	a.on_spell_hit(AGUA, Vector3(0, 0, -1))
	await _segundos(0.5)
	_ok("A el empujón hace girar la rueda", absf(a.velocidad) > 0.5 and not a.rueda().basis.is_equal_approx(giro_a), "ω %.2f" % a.velocidad)
	_ok("A pero no engrana: ni señal ni golpe", not a.activo and a.enganches == 0)
	_ok("A y el piñón no se ha movido", is_equal_approx(_angulo(a.pinon()), ang_a) and absf(a.pinon().position.x) > Molino3D.X_PINON + 0.1)

	# B · fuerza con potencia: el chorro sostenido (hechizo=si) engrana una vez.
	var b := _molino(12, true)
	b.girando.connect(func(si: bool): _senales.append(si))
	await process_frame
	b.on_spell_hit(AGUA, Vector3(0, 0, -1))
	await _segundos(2.5)
	_ok("B el chorro engrana: señal y UN golpe", b.activo and b.enganches == 1 and _senales == [true], "enganches %d · señales %s" % [b.enganches, str(_senales)])
	_ok("B el piñón se ha metido en la rueda", absf(absf(b.pinon().position.x) - Molino3D.X_PINON) < 0.02, "x %.2f" % b.pinon().position.x)
	var ang_b: float = _angulo(b.pinon())
	await _segundos(0.3)
	_ok("B y gira con ella", not is_equal_approx(_angulo(b.pinon()), ang_b))

	# C · rueda girando sin trabajar: se acaba el chorro, suelta, y la rueda sigue por inercia con el piñón parado.
	var n := 0
	while b.activo and n < 30 * 20:
		await physics_frame
		n += 1
	await _segundos(0.4)
	_ok("C al acabarse el agua suelta UNA vez", not b.activo and b.sueltas == 1 and _senales == [true, false], "sueltas %d · señales %s" % [b.sueltas, str(_senales)])
	_ok("C la rueda sigue girando por inercia", absf(b.velocidad) > 0.05, "ω %.2f" % b.velocidad)
	var ang_c: float = _angulo(b.pinon())
	var rueda_c: Basis = b.rueda().basis
	await _segundos(0.3)
	_ok("C con el piñón separado y quieto", is_equal_approx(_angulo(b.pinon()), ang_c) and absf(b.pinon().position.x) > Molino3D.X_PINON + 0.1 and not b.rueda().basis.is_equal_approx(rueda_c),
		"x %.2f" % b.pinon().position.x)

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

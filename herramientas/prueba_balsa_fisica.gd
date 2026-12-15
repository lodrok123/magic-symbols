extends SceneTree

var fallos := 0

func comprobar(nombre: String, valor: bool) -> void:
	print(("OK " if valor else "FALLO ") + nombre)
	if not valor:
		fallos += 1

func _initialize() -> void:
	var b := Balsa3D.new()
	var fuerza := Lanzador3D.FUERZA_EMPUJE
	b.soplar(Vector3.RIGHT, fuerza)
	comprobar("En seco no se acumula viento", b.impulso.is_zero_approx())
	b.flota = true
	for estado in ["varada", "bloqueada_por_hielo", "atracada"]:
		b.set(estado, true)
		b.soplar(Vector3.RIGHT, fuerza)
		comprobar("Sin impulso cuando está " + estado, b.impulso.is_zero_approx())
		b.set(estado, false)
	b.soplar(Vector3.UP, fuerza)
	comprobar("La componente vertical no propulsa", b.impulso.is_zero_approx())
	for rumbo in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(1,1).normalized()]:
		b.impulso = Vector2.ZERO
		b.arrastre = 0.0
		comprobar("Ruta clásica " + str(rumbo), b.velocidad_tramo(rumbo, rumbo * 30) == b.vel)
		b.arrastre = 1.0
		var dir := Vector3(rumbo.x, 0, rumbo.y)
		for i in range(10):
			b.soplar(dir, fuerza)
		comprobar("Ráfagas limitadas " + str(rumbo), b.impulso.length() <= b.vel + 0.001 and is_equal_approx(b.velocidad_tramo(rumbo * 4, Vector2.ZERO), b.vel * 1.5))
		comprobar("Fuerzas opuestas " + str(rumbo), is_equal_approx(b.velocidad_tramo(rumbo, -b.impulso), b.vel))
		comprobar("Curva a 90 grados " + str(rumbo), is_equal_approx(b.velocidad_tramo(rumbo.orthogonal(), Vector2.ZERO), b.vel))
		comprobar("Sin marcha atrás " + str(rumbo), is_equal_approx(b.velocidad_tramo(rumbo, -rumbo * 100), b.vel * 0.5))
	b.free()
	print("FALLOS: ", fallos)
	quit(1 if fallos else 0)

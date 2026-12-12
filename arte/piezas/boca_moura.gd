extends Node3D
## Portal de los Mouros. La cara visible mira al sur del mapa.

func _ready() -> void:
	var ladrillos := [Color("783e32"), Color("ab7556"), Color("905139")]
	for lado in [-1, 1]:
		for fila in range(5):
			_bloque(Vector3(lado * 1.46, 0.2 + fila * 0.4, 0), Vector3(0.61, 0.39, 1.25), ladrillos[fila % 3])
	for i in range(15):
		var angulo := (i + 0.5) * PI / 15.0
		var centro := Vector3(cos(angulo), sin(angulo), 0) * 1.46
		centro.y += 2.0
		_bloque(centro, Vector3(0.64, 0.31, 1.3), ladrillos[i % 3], angulo)
	# El fondo y el piso ocultan la hierba desde la cámara elevada.
	_bloque(Vector3(0, 1.16, -0.48), Vector3(2.6, 2.35, 0.14), Color("101922"))
	_bloque(Vector3(0, 0.035, 0.03), Vector3(2.36, 0.09, 1.0), Color("292328"))
	for i in range(5):
		var umbral := Vector3((i - 2) * 0.48, 0.055, 0.65 + 0.04 * sin(i * 3.8))
		_bloque(umbral, Vector3(0.47, 0.13, 0.42), Color("766458").lightened(0.04 * (i % 3)))
	_bloque(Vector3(-1.48, 1.96, 0.79), Vector3(0.11, 0.12, 0.65), Color("392825"))


func _bloque(pos: Vector3, medidas: Vector3, color: Color, angulo := 0.0) -> void:
	var pieza := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = medidas
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	caja.material = material
	pieza.mesh = caja
	pieza.position = pos
	pieza.rotation.z = angulo
	add_child(pieza)

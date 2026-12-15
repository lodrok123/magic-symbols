extends "res://herramientas/fisica_pc2/ensayo.gd"

## Bisagras reales en el plano XY. Los cuerpos vecinos comparten el pivote.
func ejecutar() -> void:
	for n in [1,3,18]:
		await cadena(n)

func cadena(n: int) -> void:
	var soporte := Node3D.new()
	root.add_child(soporte)
	var fijo := StaticBody3D.new()
	soporte.add_child(fijo)
	var anterior: PhysicsBody3D = fijo
	var cuerpos: Array[RigidBody3D] = []
	for i in range(n):
		var pieza := RigidBody3D.new()
		pieza.position = Vector3(0,-i-0.5,0)
		pieza.angular_damp = 0.6
		var col := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(0.15,0.98,0.15)
		col.shape = caja
		pieza.add_child(col)
		soporte.add_child(pieza)
		var eje := HingeJoint3D.new()
		eje.position = Vector3(0,-i,0)
		eje.exclude_nodes_from_collision = true
		soporte.add_child(eje)
		eje.set_param(HingeJoint3D.PARAM_LIMIT_LOWER,-PI/4)
		eje.set_param(HingeJoint3D.PARAM_LIMIT_UPPER,PI/4)
		eje.set_flag(HingeJoint3D.FLAG_USE_LIMIT,true)
		eje.node_a = eje.get_path_to(anterior)
		eje.node_b = eje.get_path_to(pieza)
		anterior = pieza
		cuerpos.append(pieza)
	await physics_frame
	var extremo: RigidBody3D = cuerpos.back()
	extremo.apply_central_impulse(Vector3(2.5,0,0))
	var error := 0.0
	var giro := 0.0
	var recorrido := 0.0
	for paso in range(6 * hz):
		await physics_frame
		var pivote := Vector3.ZERO
		var vertical := Vector3.UP
		for pieza in cuerpos:
			error = maxf(error,pivote.distance_to(pieza.to_global(Vector3.UP*0.5)))
			giro = maxf(giro,vertical.angle_to(pieza.global_transform.basis.y))
			pivote = pieza.to_global(Vector3.DOWN*0.5)
			vertical = pieza.global_transform.basis.y
		recorrido = maxf(recorrido,absf(extremo.position.x))
	var prefijo := "%d tramos · " % n
	medir(prefijo+"separación máxima",error,"m",error<0.08)
	medir(prefijo+"límite angular",rad_to_deg(giro),"grados",giro<deg_to_rad(50))
	medir(prefijo+"respuesta lateral",recorrido,"m",recorrido>0.02 and recorrido<=n+0.1)
	soporte.queue_free()
	await physics_frame

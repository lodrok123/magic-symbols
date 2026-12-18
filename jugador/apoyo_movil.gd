extends RefCounted

## Superficies horizontales con origen en la cara superior. Las posiciones
## de los personajes y los soportes comparten las coordenadas del mundo.
var soporte: Node3D
var ancla := Vector3.ZERO
var anterior := Transform3D.IDENTITY
var velocidad_punto := Vector3.ZERO
var inercia := Vector3.ZERO
var pulsado := false

func soltar() -> void:
	soporte = null
	velocidad_punto = Vector3.ZERO
	inercia = Vector3.ZERO

func apoyar(j: Jugador3D, base: Node3D) -> void:
	soporte = base
	anterior = base.global_transform
	ancla = base.to_local(j.position)
	ancla.y = 0.0
	j.position = anterior * ancla
	j.en_suelo = true
	j.vy = 0.0
	inercia = Vector3.ZERO

func paso(j: Jugador3D, dt: float, andar: Vector3, salto: bool, superficies: Array, suelo: Callable) -> void:
	if dt <= 0.0:
		return
	var despegar := salto and not pulsado
	pulsado = salto
	velocidad_punto = Vector3.ZERO
	if is_instance_valid(soporte) and j.en_suelo and superficies.has(soporte) and not soporte.is_queued_for_deletion():
		var actual := soporte.global_transform
		var recorrido := actual * ancla - anterior * ancla
		velocidad_punto = recorrido / dt
		j.position += recorrido
		anterior = actual
	else:
		soporte = null
	var inicio_y := j.position.y
	var aire_antes := not j.en_suelo
	j.position += (andar + inercia) * dt
	var altura: float = suelo.call(j.position)
	var elegida: Node3D
	for base: Node3D in superficies:
		if not is_instance_valid(base) or base.is_queued_for_deletion():
			continue
		var local := base.to_local(j.position)
		var semi: Vector2 = base.get_meta("semiejes")
		if absf(local.x)>semi.x or absf(local.z)>semi.y:
			continue
		var cima := base.global_position.y
		var margen := Jugador3D.TOLERANCIA_SUELO if j.en_suelo else 0.04
		if cima >= altura and cima <= inicio_y + margen:
			altura = cima
			elegida = base
	if j.en_suelo and (despegar or inicio_y > altura + Jugador3D.TOLERANCIA_SUELO):
		# El traslado del soporte ya se aplicó en este paso. La inercia
		# horizontal empieza en el siguiente y desaparece al tocar suelo.
		inercia = Vector3(velocidad_punto.x,0,velocidad_punto.z)
		j.vy = velocidad_punto.y
		if despegar:
			j.vy += Jugador3D.VEL_SALTO
			j.saltos += 1
		j.en_suelo = false
		soporte = null
	if not j.en_suelo:
		var subida_ya_aplicada := 0.0 if aire_antes else velocidad_punto.y
		j.position.y += (j.vy-subida_ya_aplicada)*dt - 0.5*Jugador3D.GRAVEDAD*dt*dt
		j.vy -= Jugador3D.GRAVEDAD*dt
		if j.vy>0 or j.position.y>altura or (aire_antes and inicio_y<altura-0.04):
			return
	if elegida != null:
		apoyar(j,elegida)
	else:
		soltar()
		j.en_suelo = true
		j.position.y = altura
		j.vy = 0

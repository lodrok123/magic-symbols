extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · La capa de pulido de la animación del Canouro (presentacion/canouro_pulido.gd) y el ritmo del zarpazo, sobre la arena de Canouro.tscn. Sin ventana:
##   tools\Godot_v4.7.2-stable_win64.exe --headless --fixed-fps 30 --path . --log-file <ruta absoluta>.log --script res://herramientas/prueba_canouro_pulido.gd
## Se para la IA del encuentro y se conduce la actuación a mano; lo que pinta el pulido se lee en `skeleton_updated` (con la pose ya modificada).

const Guion = preload("res://escenas/canouro_encuentro.gd")
const Pulido = preload("res://presentacion/canouro_pulido.gd")
var g: Guion
var c: Combate3D
var sk: Skeleton3D
var pintada := {}                 ## hueso → pose global con el pulido puesto


func _capturar() -> void:
	for n: String in ["Tail8", "Tail1", "Head", "Jaw", "Neck1", "Body", "Ear1.L"]:
		pintada[n] = sk.get_bone_global_pose(sk.find_bone(n))


## Un fotograma de combate conducido a mano. `resta` = g.t.
func paso(estado: String, resta: float = 1.0, duracion: float = 2.0, dt: float = 1.0 / 30.0) -> void:
	g.t = resta
	g.duracion = duracion
	g.actuacion.combatir(g, estado, "", dt)
	await process_frame
	await process_frame


func pasos(estado: String, n: int) -> void:
	for i in n:
		await paso(estado)


## Lo que se aparta la pose pintada de la del clip (la que queda fuera del modificador).
func desvio() -> float:
	var total := 0.0
	for n: String in pintada:
		var a: Transform3D = pintada[n]
		var b := sk.get_bone_global_pose(sk.find_bone(n))
		total += a.origin.distance_to(b.origin) + a.basis.get_rotation_quaternion().angle_to(b.basis.get_rotation_quaternion())
	return total


## Guiñada real de la cabeza pintada respecto a la del clip, en ejes del animal (+ = su izquierda).
func morro_x() -> float:
	var cab := sk.find_bone("Head")
	var quij := sk.find_bone("Jaw")
	var a := c.pj.to_local(sk.to_global((pintada["Jaw"] as Transform3D).origin)) - c.pj.to_local(sk.to_global((pintada["Head"] as Transform3D).origin))
	var b := c.pj.to_local(sk.to_global(sk.get_bone_global_pose(quij).origin)) - c.pj.to_local(sk.to_global(sk.get_bone_global_pose(cab).origin))
	return rad_to_deg(angle_difference(atan2(b.x, b.z), atan2(a.x, a.z)))


func _escenario() -> void:
	kit_de_pruebas = false
	seed(26)
	Pulido.ACTIVO = true
	await cargar("res://escenas/Canouro.tscn", false)
	g = maqueta.get_node("CanouroJefe")
	c = g.jefe
	g.guarida.omitir = true
	for i in 300:
		if not g.guarida.entrada:
			break
		await avanzar(1)
	_ok("0 la presentación termina", not g.guarida.entrada)
	g.set_physics_process(false)
	c.set_physics_process(false)
	c.set_process(false)
	sk = c.pj._esqueleto()
	sk.skeleton_updated.connect(_capturar)
	var pulido = g.actuacion.pulido
	var jug: Node3D = g._jug
	var frente := c.pj.global_basis.z.normalized()
	var izq := c.pj.global_basis.x.normalized()

	# (a) apagado no escribe nada
	jug.global_position = c.global_position + izq * 3.0 + frente
	Pulido.ACTIVO = false
	c.moviendo = 0
	await pasos("INICIO", 45)
	_ok("a apagado: el pulido no escribe nada", pulido.dbg.is_empty() and desvio() < 0.001, "desvío %.4f" % desvio())
	Pulido.ACTIVO = true
	await pasos("INICIO", 45)
	_ok("a encendido: sí escribe", not pulido.dbg.is_empty() and desvio() > 0.05, "desvío %.3f" % desvio())

	# (c) la mirada sigue a la jugadora
	_ok("c estado GUARDIA", pulido.estado == "GUARDIA", pulido.estado)
	var y_izq: float = pulido.dbg.mirada_guinada
	var real_izq := morro_x()
	jug.global_position = c.global_position - izq * 3.0 + frente
	await pasos("INICIO", 60)
	var y_der: float = pulido.dbg.mirada_guinada
	var real_der := morro_x()
	_ok("c mira a la izquierda (>15°)", y_izq > 15.0 and real_izq > 15.0, "mirada %.1f°, morro %.1f°" % [y_izq, real_izq])
	_ok("c mira a la derecha (<-15°)", y_der < -15.0 and real_der < -15.0, "mirada %.1f°, morro %.1f°" % [y_der, real_der])

	# (d) la cola se mueve en guardia con el pulido, y sin él no la toca
	var minimo := INF
	var maximo := -INF
	for i in 90:
		await paso("INICIO")
		var p: Vector3 = pulido.dbg.cola_punta
		minimo = minf(minimo, p.x)
		maximo = maxf(maximo, p.x)
	_ok("d con pulido la punta de la cola barre", maximo - minimo > 0.1, "%.3f u (del modelo)" % (maximo - minimo))
	Pulido.ACTIVO = false
	var suelta := 0.0
	for i in 60:
		await paso("INICIO")
		suelta = maxf(suelta, (pintada["Tail8"] as Transform3D).origin.distance_to(sk.get_bone_global_pose(sk.find_bone("Tail8")).origin))
	_ok("d sin pulido la cola es la del clip", suelta < 0.001 and pulido.dbg.is_empty(), "%.5f" % suelta)
	Pulido.ACTIVO = true

	# (b) el impacto del zarpazo no se mueve
	for con_ritmo: bool in [true, false]:
		Pulido.RITMO = con_ritmo
		for clip: int in [3, 4]:
			g.actuacion.gesto(clip, Guion.AVISO / 0.53)
			for i in 33:                                  # 33/60 = AVISO
				g.t = 1.0
				g.duracion = 2.0
				g.actuacion.combatir(g, "INICIO", "", 1.0 / 60.0)
			var frac: float = g.actuacion.current_animation_position / g.actuacion.current_animation_length
			_ok("b zarpazo %d, ritmo %s: impacto en 0,53" % [clip, "sí" if con_ritmo else "no"], absf(frac - 0.53) <= 0.02, "%.3f" % frac)
			await pasos("INICIO", 40)
	Pulido.RITMO = true
	# la mano que barre (arriba todavía en el impacto) es la del nombre del clip: 3 izquierda, 4 derecha. De ella salen el ladeo y el polvo
	for clip: int in [3, 4]:
		g.actuacion.gesto(clip, Guion.AVISO / 0.53)
		await pasos("INICIO", 16)                     # 16/30 s ≈ el impacto
		var d: float = g.actuacion.punta_garra(sk, true).y - c.global_position.y
		var i_alto: float = g.actuacion.punta_garra(sk, false).y - c.global_position.y
		var k: float = Guion.TAMANO_JEFE / Guion.Tamano.ANTES      # los umbrales en u del mundo se fijaron a ×1,7: crecen con el jefe
		_ok("b zarpazo %d barre con la mano %s" % [clip, "izquierda" if clip == 3 else "derecha"], (i_alto > d + 0.1 * k) if clip == 3 else (d > i_alto + 0.1 * k), "derecha %.3f u · izquierda %.3f u" % [d, i_alto])
		var cuerpo_z: float = (sk.global_basis * ((pintada["Body"] as Transform3D).origin - sk.get_bone_global_pose(sk.find_bone("Body")).origin)).dot(frente)
		_ok("b zarpazo %d: el cuerpo entero avanza tras el golpe" % clip, cuerpo_z > 0.2 * k,"%.3f u" % cuerpo_z)
		await pasos("INICIO", 40)

	# (f) la boca queda cerrada en PATRULLA aunque venga de un RUGIDO
	var boca_rugido := 0.0
	for i in 26:
		await paso("RUGIDO", 0.85 - i / 30.0, 0.85)
		boca_rugido = maxf(boca_rugido, pulido.dbg.boca_grados)
	await pasos("PATRULLA", 30)
	_ok("f abre en el rugido", boca_rugido > 15.0, "%.1f°" % boca_rugido)
	_ok("f cerrada en patrulla después", pulido.dbg.boca_grados < 6.0, "%.1f°" % pulido.dbg.boca_grados)

	# (e) 20 s de combate: nada se acumula
	var giro0 := c.pj.rotation.y
	var sitio := c.global_position
	var estados := ["PATRULLA", "AMAGO", "RUGIDO", "FIJA", "SALTO", "GARRA", "CAIDO", "APUNTA", "FIJA_CARGA", "CORRE", "FRENA", "DERRAPE", "ATURDIDO", "TAMBALEO", "INICIO"]
	var peor_cola := 0.0
	var peor_boca := 0.0
	var peor_cabeza := 0.0
	var finitos := true
	for i in 600:
		var e: String = estados[int(i / 40.0) % estados.size()]
		c.pj.rotation.y = giro0 + sin(i * 0.11) * 2.5               # giros y sacudidas bruscas para la inercia
		c.global_position = sitio + Vector3(sin(i * 0.2), 0.0, cos(i * 0.17)) * 1.2
		await paso(e, 2.0 - (i % 40) / 20.0, 2.0)
		if pulido.dbg.has("cola_desvio"):
			peor_cola = maxf(peor_cola, absf(pulido.dbg.cola_guinada))
			peor_cabeza = maxf(peor_cabeza, absf(pulido.dbg.guinada))
			peor_boca = maxf(peor_boca, pulido.dbg.boca_grados)
			finitos = finitos and (pulido.dbg.cola_punta as Vector3).is_finite() and (pulido.dbg.cola_punta as Vector3).length() < 6.0
	_ok("e cola acotada", finitos and peor_cola <= 8.0 * Pulido.COLA_TOPE_TRAMO, "guiñada máxima de la punta %.1f°" % peor_cola)
	_ok("e cabeza acotada", peor_cabeza <= Pulido.MIRADA_GUINADA + 25.0, "%.1f°" % peor_cabeza)
	_ok("e boca acotada", peor_boca <= 45.0, "%.1f°" % peor_boca)
	c.pj.rotation.y = giro0
	c.global_position = sitio
	jug.global_position = c.global_position + izq * 3.0 + frente
	await pasos("INICIO", 120)
	_ok("e de vuelta en guardia mira igual que antes", absf(pulido.dbg.mirada_guinada - y_izq) < 6.0, "%.1f° (antes %.1f°)" % [pulido.dbg.mirada_guinada, y_izq])
	Pulido.ACTIVO = false
	await pasos("INICIO", 5)
	_ok("e al apagar, la pose es la del clip", desvio() < 0.001, "%.5f" % desvio())
	Pulido.ACTIVO = true

	# Alt+F7 conmuta y enseña el rótulo
	for esperado: bool in [false, true]:
		var tecla := InputEventKey.new()
		tecla.keycode = KEY_F7
		tecla.alt_pressed = true
		tecla.pressed = true
		Input.parse_input_event(tecla)
		await process_frame
		await process_frame
		_ok("Alt+F7 deja el pulido en %s" % ("sí" if esperado else "no"), Pulido.ACTIVO == esperado)
	Pulido.ACTIVO = true

	# Alt+F9 enseña el tamaño de antes (1,9 → 1,7, solo el cuerpo que se ve) y vuelve; la cápsula no se entera
	var cuerpo: Node3D = pulido._cuerpo
	var escala_0 := cuerpo.scale.y
	var capsula_0: Vector2 = Vector2(c._col.shape.radius, c._col.shape.height)
	for antes: bool in [true, false]:
		var tecla := InputEventKey.new()
		tecla.keycode = KEY_F9
		tecla.alt_pressed = true
		tecla.pressed = true
		Input.parse_input_event(tecla)
		await process_frame
		await process_frame
		var esperada: float = escala_0 * (1.7 / 1.9 if antes else 1.0)
		_ok("Alt+F9 deja el cuerpo a ×%s" % ("1,7" if antes else "1,9"),is_equal_approx(cuerpo.scale.y, esperada) and is_equal_approx(cuerpo.scale.x, esperada),
			"%.4f (esperada %.4f)" % [cuerpo.scale.y, esperada])
		_ok("  y la cápsula no cambia", Vector2(c._col.shape.radius, c._col.shape.height).is_equal_approx(capsula_0))
	Pulido.TAMANO_VISTO = 1.0

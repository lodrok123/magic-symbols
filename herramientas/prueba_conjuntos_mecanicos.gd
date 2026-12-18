extends SceneTree

const Sistema = preload("res://objetos/mecanismos/sistema_poleas.gd")
const Circuito = preload("res://objetos/mecanismos/circuito_tuberia.gd")
const Conjunto = preload("res://objetos/mecanismos/conjunto_mecanico_3d.gd")
var fallos: int = 0
var comprobaciones: int = 0


func _initialize() -> void:
	_correr.call_deferred()


func ok(condicion: bool, texto: String) -> void:
	comprobaciones += 1
	print(("OK    " if condicion else "FALLO ") + texto)
	if not condicion:
		fallos += 1


func _correr() -> void:
	var s = Sistema.new()
	s.masa_a = 4.0
	s.retenido = true
	s.avanzar(2.0)
	ok(s.posicion == 0.0, "la retención aguanta la carga")
	s.retenido = false
	s.avanzar(0.1)
	ok(s.posicion > 0.0 and s.posicion < 0.1, "la carga acelera sin teletransportarse")
	s.avanzar(4.0)
	ok(s.posicion == s.recorrido and s.velocidad == 0.0, "el tope para las dos cargas")
	s.masa_a = 0.8
	s.avanzar(4.0)
	ok(s.posicion == 0.0, "al quitar peso, la reja vuelve a bajar")
	s.masa_a = s.masa_b
	s.posicion = 0.75
	s.avanzar(5.0)
	ok(is_equal_approx(s.posicion, 0.75), "dos masas iguales en reposo conservan su posición")
	var posiciones: Array = []
	for fps in [30, 60, 120]:
		var otro = Sistema.new()
		otro.masa_a = 3.4
		for i in range(int(fps * 0.6)):
			otro.avanzar(1.0 / fps)
		posiciones.append(otro.posicion)
	ok(absf(posiciones[0] - posiciones[2]) < 0.001, "mismo recorrido a 30, 60 y 120 Hz")
	var h = Circuito.new()
	var ruta := PackedVector3Array([Vector3(0, 3.8, 0), Vector3(2, 3.8, 0), Vector3(2, 3.3, 0)])
	ok(h.configurar(ruta), "el conducto descendente tiene montaje válido")
	h.valvula = true
	h.avanzar(0.1)
	ok(h.en_tuberia() > 0.0 and h.receptor == 0.0, "el agua entra y aún no ha llegado al receptor")
	h.valvula = false
	var antes: float = h.deposito
	h.avanzar(3.0)
	ok(is_equal_approx(antes, h.deposito) and h.receptor > 0.0 and h.en_tuberia() < 0.000001, "al cerrar, sale el agua en tránsito sin sacar más del depósito")
	ok(absf(h.volumen_total() - h.volumen_inicial) < 0.000001, "conservación de agua tras cerrar")
	h.valvula = true
	for i in range(3600):
		h.avanzar(1.0 / 60.0)
	ok(h.deposito < 0.000001 and h.receptor <= h.capacidad_receptor and h.drenado > 0.0, "depósito finito y rebose contabilizado")
	ok(absf(h.volumen_total() - h.volumen_inicial) < 0.000001, "conservación de agua con rebose")
	h.desague = true
	h.avanzar(30.0)
	ok(h.receptor < 0.000001 and absf(h.drenado - h.volumen_inicial) < 0.000001, "el desagüe vacía el recipiente sin perder volumen")
	ok(not h.configurar(PackedVector3Array([Vector3.ZERO, Vector3.UP])), "se rechaza una subida sin bomba")
	ok(not h.configurar(PackedVector3Array([Vector3.ZERO, Vector3.ZERO])), "se rechazan juntas sin longitud")
	for tipo in ["contrapeso", "agua", "balanza"]:
		var c = Conjunto.new()
		c.tipo = tipo
		root.add_child(c)
		c.set_physics_process(false)
		var soportes: Array = []
		for hijo in c.get_children():
			if hijo.get_meta("soporte_polea", false):
				soportes.append(hijo)
		var posiciones_soportes: Array = []
		for soporte in soportes:
			posiciones_soportes.append(soporte.transform)
		ok(soportes.size() == 2, tipo + ": dos poleas Meshy con soportes completos")
		if tipo != "balanza":
			var col: CollisionShape3D = c._b.find_child("*", false, false) as CollisionShape3D
			for hijo in c._b.get_children():
				if hijo is CollisionShape3D:
					col = hijo
			var hoja: Node3D = c._b.get_node("hoja")
			var caja_hoja: AABB = hoja.transform * Pulsador3D.aabb_de(hoja)
			ok(col != null and col.shape.size.is_equal_approx(caja_hoja.size) and col.position.is_equal_approx(caja_hoja.get_center()), tipo + ": colisión ajustada a la hoja real")
			ok(is_equal_approx(hoja.scale.x, hoja.scale.y) and is_equal_approx(hoja.scale.y, hoja.scale.z), tipo + ": hoja sin deformación de proporciones")
		if tipo == "agua":
			ok(c._recipiente_deposito.capacidad >= c.circuito.deposito and is_equal_approx(c._recipiente_cubo.capacidad, c.circuito.capacidad_receptor), "capacidades del circuito obtenidas del interior de los assets")
			ok(c._recipiente_deposito.salida().distance_to(c.circuito.puntos[0]) < 0.00001, "el canal empieza en la salida medida del depósito")
			ok(c._aguas_surco.size() > 0, "el agua usa la lámina del interior del surco Meshy")
		var longitud: float = c.longitud_cuerda()
		if tipo == "contrapeso":
			c.soltar()
		elif tipo == "agua":
			c.poner_valvula(true)
		else:
			c.cargar_izquierda(2)
		var error: float = 0.0
		var premature: bool = false
		for i in range(1500):
			c.actualizar(1.0 / 60.0)
			error = maxf(error, absf(c.longitud_cuerda() - longitud))
			premature = premature or (c.abierto and c.sistema.posicion <= 1.3)
		ok(error < 0.00001, tipo + ": longitud constante durante TODO el recorrido (%.8f m)" % error)
		ok(c.sistema.posicion > 1.49 and c.abierto and not premature, tipo + ": la salida depende del desplazamiento físico")
		ok(absf(c._poleas[0].rotation.z - c.sistema.posicion / c.RADIO) < 0.00001, tipo + ": giro de polea sin deslizamiento")
		var inmoviles: bool = true
		for i in range(soportes.size()):
			inmoviles = inmoviles and soportes[i].transform.is_equal_approx(posiciones_soportes[i])
		ok(inmoviles, tipo + ": giran las ruedas y sus soportes permanecen fijos")
		if tipo == "agua":
			ok(absf(c.circuito.volumen_total() - c.circuito.volumen_inicial) < 0.000001, "conjunto de agua conserva el volumen al mover el cubo")
			var recipiente = c._recipiente_cubo
			var nivel_anterior: float = recipiente.minimo
			var niveles_validos: bool = true
			for i in range(1, 21):
				var nivel: float = recipiente.nivel_para(recipiente.capacidad * float(i) / 20.0)
				niveles_validos = niveles_validos and nivel >= nivel_anterior and nivel <= recipiente.maximo + 0.000001
				nivel_anterior = nivel
			ok(niveles_validos, "el nivel sigue los perfiles sin superar el rebose del asset")
			c.poner_valvula(false)
			c.poner_desague(true)
			for i in range(1800): c.actualizar(1.0 / 60.0)
			ok(not c.abierto and c.sistema.posicion < 0.01, "vaciar el cubo cierra físicamente la reja")
		if tipo == "balanza":
			c.cargar_derecha(3)
			for i in range(300): c.actualizar(1.0 / 60.0)
			ok(c.sistema.posicion < 0.01, "la balanza invierte el sentido al pasar la carga al otro lado")
			c.reiniciar()
			c.cargar_izquierda(1)
			c.cargar_derecha(1)
			c.actualizar(0.2)
			ok(c.alineada, "dos cargas iguales sobre las marcas resuelven la balanza")
			c.sistema.posicion = 0.0
			c.actualizar(0.2)
			ok(not c.alineada and c.sistema.posicion == 0.0, "igualar pesos fuera de las marcas no recentra ni resuelve por magia")
			c.reiniciar()
			c.sistema.retenido = true
			c.cargar_izquierda(1)
			c.cargar_derecha(1)
			c.cambiar_carga(0)
			c.actualizar(0.2)
			ok(is_equal_approx(c.masa_carga(0), 3.0) and is_equal_approx(c.masa_carga(1), 1.0) and is_equal_approx(c.sistema.posicion, 0.75), "B01 el freno mantiene las cargas desiguales")
			c.cargar_derecha(3)
			c.actualizar(0.2)
			ok(not c.alineada, "B02 el freno no resuelve el puzle")
			c.sistema.retenido = false
			c.actualizar(0.2)
			ok(c.alineada, "B03 un metal equilibra tres piedras")
			c.humedecer_carga(0, true)
			c.actualizar(0.2)
			ok(c.alineada and c.lotes[0].humedad > 0, "B04 película superficial sobre metal")
			c.humedecer_carga(1, true)
			c.actualizar(0.2)
			ok(not c.alineada and is_equal_approx(c.masa_carga(1), 3.06), "B05 la fricción no cuenta como equilibrio")
			c.humedecer_carga(1, true)
			c.actualizar(0.3)
			ok(c.sistema.posicion < 0.75, "B06 las piedras saturadas vencen la fricción")
			c.humedecer_carga(1, false)
			c.humedecer_carga(1, false)
			ok(is_equal_approx(c.masa_carga(1), 3.0), "B07 el secado recupera la masa original")
			c.reiniciar()
			ok(c.lotes[0].id == "piedra" and c.lotes[0].humedad == 0 and c.masa_carga(1) == 0, "B08 reinicio sin humedad ni carga")
		c.reiniciar()
		ok(c.circuito.paquetes.is_empty() and not c.abierto and c.sistema.velocidad == 0.0, tipo + ": rearme sin residuos ni señales pendientes")
		c.free()
	# Las tres escenas públicas deben poder instanciarse directamente.
	for nombre in ["ContrapesoReja", "DepositoCuboReja", "Balanza"]:
		var escena: PackedScene = load("res://objetos/mecanismos/%s.tscn" % nombre)
		var instancia: Node = escena.instantiate()
		root.add_child(instancia)
		ok(instancia.get_child_count() > 0, nombre + ": escena reutilizable montada")
		instancia.free()
	print("COMPROBACIONES: ", comprobaciones)
	print("TOTAL DE FALLOS: ", fallos)
	quit(1 if fallos > 0 else 0)

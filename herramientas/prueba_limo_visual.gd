extends SceneTree
## LimoVisual3D (E1, 27/10): instancia, carga de elementos, salto, división y congelación, sin ventana. Lo escribe el Juego.
##   Godot --headless --path . --script res://herramientas/prueba_limo_visual.gd

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	await process_frame
	var base := Node3D.new()
	root.add_child(base)
	var l := LimoVisual3D.new()
	base.add_child(l)
	await _s(0.2)
	_ok("1 se instancia con cuerpo, núcleo y cara", l.material_cuerpo != null and l.get_node_or_null("Escala/Aplaste/Cuerpo/Nucleo") != null and l.get_node_or_null("Escala/Aplaste/Cuerpo/Cara") != null)
	_ok("1 tamaño normal 1,0", is_equal_approx(l.tamano, 1.0))

	# Elementos: el uniform cambia al color del elemento de las runas.
	var vistos: Array = []
	for e in ["fuego", "agua", "rayo", "hielo", "tierra", "viento", "tiempo"]:
		l.cargar(e)
		var c: Color = l.material_cuerpo.get_shader_parameter("color_elemento")
		_ok("2 cargar(%s) tiñe con el color de Pulso3D" % e, c.is_equal_approx(Pulso3D.color_de(e)) and not vistos.has(c))
		vistos.append(c)
	await _s(0.6)
	_ok("2 la carga sube a 1", is_equal_approx(l.carga_actual(), 1.0) and is_equal_approx(l.material_cuerpo.get_shader_parameter("carga"), 1.0))
	l.cargar("")
	await _s(0.6)
	_ok("2 cargar(\"\") vuelve a neutro", l.carga_actual() < 0.01 and l.elemento == "")
	l.cargar("nada")
	_ok("2 un elemento desconocido = neutro", l.elemento == "")

	# Salto: vuelve a la altura del suelo y avanza una casilla.
	l.position = Vector3(1.0, 0.0, 2.0)
	l.saltar(Vector3.RIGHT)
	var alto: float = 0.0
	var t0: int = Time.get_ticks_msec()
	while l.en_salto and Time.get_ticks_msec() - t0 < 4000:
		await process_frame
		alto = maxf(alto, l.position.y)
	await _s(0.1)
	_ok("3 el salto sube", alto > 0.5, "alto máx %.2f" % alto)
	_ok("3 aterriza a la altura del suelo", absf(l.position.y) < 0.001, "y=%.4f" % l.position.y)
	_ok("3 avanza ~1 casilla", absf(l.position.x - (1.0 + LimoVisual3D.CASILLA)) < 0.05 and absf(l.position.z - 2.0) < 0.05, "pos %s" % str(l.position))

	# Golpe: no rompe y vuelve a reposo.
	l.golpe()
	await _s(1.0)
	_ok("4 el golpe termina en reposo", l._estado == "reposo")

	# Congelar y descongelar.
	l.congelar(true)
	await _s(0.8)
	_ok("5 congelado llega a 1", is_equal_approx(l.congelado, 1.0) and l.esta_congelado() and is_equal_approx(l.material_cuerpo.get_shader_parameter("congelado"), 1.0))
	l.congelar(false)
	await _s(0.8)
	_ok("5 descongelado vuelve a 0", is_equal_approx(l.congelado, 0.0) and not l.esta_congelado())

	# Dividir: dos hermanos LimoVisual3D de tamaño 0,6 que salen a los lados.
	l.cargar("fuego")
	var h: Array = l.dividir()
	_ok("6 dividir devuelve 2 hijos", h.size() == 2)
	var hermanos: int = 0
	for n in base.get_children():
		if n is LimoVisual3D and n != l:
			hermanos += 1
	_ok("6 hay 2 limos hermanos nuevos", hermanos == 2)
	_ok("6 de tamaño 0,6", h.size() == 2 and is_equal_approx((h[0] as LimoVisual3D).tamano, 0.6) and is_equal_approx((h[1] as LimoVisual3D).tamano, 0.6))
	await _s(1.2)
	var a: LimoVisual3D = h[0]
	var b: LimoVisual3D = h[1]
	_ok("6 salen a lados opuestos", a.visible and b.visible and absf(a.position.x - b.position.x) > 1.2, "separación %.2f" % absf(a.position.x - b.position.x))
	_ok("6 los hijos heredan el elemento", a.elemento == "fuego" and b.elemento == "fuego")
	_ok("6 el original se deshace", not l.get_node("Escala/Aplaste").visible)
	l.reunir()
	await process_frame
	_ok("6 reunir limpia los hijos", l.hijos.is_empty() and l.get_node("Escala/Aplaste").visible)

	# Crecer: el mismo elemento otra vez absorbe y crece (pequeño 0,6 → normal 1,0 → grande 1,6).
	var c := LimoVisual3D.new()
	base.add_child(c)
	var avisos: Array = []
	c.crecio.connect(func(t: float) -> void: avisos.append(t))
	c.cargar("fuego")
	await _s(0.6)
	_ok("7 cargar por primera vez no crece", is_equal_approx(c.tamano, 1.0) and avisos.is_empty())
	c.cargar("agua")
	await _s(0.1)
	_ok("7 otro elemento no crece y cambia el color", is_equal_approx(c.tamano, 1.0) and avisos.is_empty() and c.material_cuerpo.get_shader_parameter("color_elemento").is_equal_approx(Pulso3D.color_de("agua")))
	c.cargar("agua")
	_ok("7 mismo elemento: crece a 1,6 y emite crecio", is_equal_approx(c.tamano, LimoVisual3D.TAMANO_GRANDE) and avisos == [LimoVisual3D.TAMANO_GRANDE])
	await _s(1.2)
	_ok("7 el tamaño visible llega a 1,6", is_equal_approx(c._escala.scale.x, 1.6), "escala %.3f" % c._escala.scale.x)
	c.cargar("agua")
	await _s(0.7)
	_ok("7 grande + mismo sigue en 1,6 y no emite", is_equal_approx(c.tamano, 1.6) and avisos.size() == 1 and is_equal_approx(c._escala.scale.x, 1.6))
	var hg: Array = c.dividir()
	_ok("7 el grande se divide en dos de 1,0", hg.size() == 2 and is_equal_approx((hg[0] as LimoVisual3D).tamano, 1.0) and is_equal_approx((hg[1] as LimoVisual3D).tamano, 1.0))
	await _s(1.0)
	var pq := LimoVisual3D.new()
	pq.tamano = 0.6
	base.add_child(pq)
	pq.cargar("rayo")
	await _s(0.5)
	pq.cargar("rayo")
	_ok("7 pequeño + mismo pasa a 1,0", is_equal_approx(pq.tamano, 1.0))
	pq.tamano = 0.6
	_ok("7 un pequeño no se divide", pq.dividir().is_empty())

	# Limo de tinta viva (8/12): el trazo de pincel cambia de dibujo y de color con el elemento, espesa en el grande y sobrevive a dividir y congelar.
	var tz := LimoVisual3D.new()
	base.add_child(tz)
	await _s(0.3)
	var trazo: MeshInstance3D = tz.get_node_or_null("Escala/Aplaste/Cuerpo/Trazo")
	_ok("8 existe el nodo Trazo con malla y shader", trazo != null and trazo.mesh != null and trazo.mesh.get_surface_count() == 1 and tz.material_trazo != null and trazo.material_override == tz.material_trazo)
	_ok("8 el núcleo está en el centro del remolino", absf(tz.get_node("Escala/Aplaste/Cuerpo/Nucleo").position.y - LimoVisual3D.TRAZO_CENTRO.y) < 0.001)
	var mt: ShaderMaterial = tz.material_trazo
	_ok("8 neutro: patrón 0 y tinta añil/azulada", int(mt.get_shader_parameter("patron_nue")) == 0 and (mt.get_shader_parameter("color_nue") as Color).b > (mt.get_shader_parameter("color_nue") as Color).r)
	var patrones: Array = []
	var colores: Array = []
	var colores2: Array = []
	for e in ["fuego", "agua", "tierra"]:
		tz.cargar(e)
		await _s(0.05)
		var fund_ini: float = mt.get_shader_parameter("fundido")
		await _s(0.5)
		var pat: int = int(mt.get_shader_parameter("patron_nue"))
		var col: Color = mt.get_shader_parameter("color_nue")
		_ok("8 %s: el trazo cambia de dibujo (patrón %d) y de color %s" % [e, pat, col.to_html(false)], pat > 0 and not patrones.has(pat) and not colores.has(col))
		_ok("8 %s: el fundido va de 0 a 1 (~0,35 s)" % e, fund_ini < 1.0 and is_equal_approx(mt.get_shader_parameter("fundido"), 1.0), "ini %.2f" % fund_ini)
		patrones.append(pat)
		colores.append(col)
		colores2.append(mt.get_shader_parameter("color2_nue"))
	var cf: Color = colores[0]
	var cf2: Color = colores2[0]
	_ok("8 el fuego del trazo es rojo/naranja, nunca amarillo", cf.r > 0.6 and cf.g < 0.5 and cf.g < cf.r * 0.6 and cf2.r > 0.5 and cf2.g < 0.2)
	_ok("8 el agua del trazo usa la paleta del agua del mundo", (colores[1] as Color).is_equal_approx(LimoVisual3D.PALETA_AGUA.HONDO))
	_ok("8 la gelatina toma solo un poco del color", tz.material_cuerpo.get_shader_parameter("tinte_cuerpo") < 0.5)
	tz.cargar("")
	await _s(0.5)
	_ok("8 cargar(\"\") devuelve el trazo a la tinta neutra", int(mt.get_shader_parameter("patron_nue")) == 0)
	# Grande: el trazo se ensancha.
	var ancho0: float = mt.get_shader_parameter("grande")
	tz.cargar("fuego")
	await _s(0.5)
	tz.cargar("fuego")
	await _s(1.2)
	_ok("8 grande: el trazo se ensancha", tz.esta_grande() and ancho0 < 0.01 and float(mt.get_shader_parameter("grande")) > 0.95 and float(mt.get_shader_parameter("espesor_grande")) > 0.0, "grande %.2f" % float(mt.get_shader_parameter("grande")))
	# Congelar: el trazo se apaga y deja de fluir.
	tz.congelar(true)
	await _s(0.8)
	var f1: float = mt.get_shader_parameter("fase")
	await _s(0.3)
	var f2: float = mt.get_shader_parameter("fase")
	_ok("8 congelado: el trazo sigue ahí, apagado y sin fluir", tz.get_node_or_null("Escala/Aplaste/Cuerpo/Trazo") != null and is_equal_approx(float(mt.get_shader_parameter("congelado")), 1.0) and is_equal_approx(f1, f2))
	tz.congelar(false)
	await _s(0.8)
	var f3: float = mt.get_shader_parameter("fase")
	await _s(0.2)
	_ok("8 descongelado: la tinta vuelve a fluir", float(mt.get_shader_parameter("fase")) > f3)
	# Dividir: los hijos también llevan trazo, con el dibujo del padre.
	var hz: Array = tz.dividir()
	await _s(1.2)
	var todos: bool = hz.size() == 2
	for hh in hz:
		var tr: Node = (hh as Node).get_node_or_null("Escala/Aplaste/Cuerpo/Trazo")
		todos = todos and tr != null and int((hh as LimoVisual3D).material_trazo.get_shader_parameter("patron_nue")) == 1 and is_equal_approx(float((hh as LimoVisual3D).material_trazo.get_shader_parameter("fundido")), 1.0)
	_ok("8 dividir: los dos hijos llevan su Trazo con el dibujo de fuego", todos)
	# Muerte: la gelatina sí toma el color entero.
	var mz := LimoVisual3D.new()
	base.add_child(mz)
	await _s(0.2)
	mz.tenir_muerte(Color(0.2, 0.2, 0.2))
	await _s(0.5)
	_ok("8 tenir_muerte tiñe el cuerpo con fuerza", mz.material_cuerpo.get_shader_parameter("tinte_cuerpo") > 0.6 and (mz.material_trazo.get_shader_parameter("color_nue") as Color).v < 0.4)

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _s(seg: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < seg * 1000.0:
		await process_frame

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
	_ok("8 el núcleo es el ojo del remolino (el final de la pincelada)", absf(tz.get_node("Escala/Aplaste/Cuerpo/Nucleo").position.y - tz._punto_trazo(1.0).y) < 0.001)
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
	_ok("8 la gelatina entera toma el color del elemento (tinte alto con el centro claro: ≥ 0,55 y contorno saturado)", tz.material_cuerpo.get_shader_parameter("tinte_cuerpo") >= 0.55)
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

	# Tercera pasada (8/12): silueta con punta posterior, pincelada 3D en dos capas, tinta con retraso y silueta que cambia con el elemento.
	var fz := LimoVisual3D.new()
	base.add_child(fz)
	await _s(0.3)
	var mc: ShaderMaterial = fz.material_cuerpo
	_ok("9 silueta: lóbulos en la base y punta posterior (uniforms del vertex)", float(mc.get_shader_parameter("fo_lobulos")) > 0.05 and float(mc.get_shader_parameter("fo_punta")) > 0.2 and float(mc.get_shader_parameter("fo_curl")) > 0.1 and fz._cuerpo.get_aabb().size.z >= 0.99)
	_ok("9 la punta no se recorta por culling (margen extra)", fz._trazo.extra_cull_margin > 0.0)
	var delante: bool = true
	for k9 in 11:
		delante = delante and fz._punto_trazo(float(k9) / 10.0).z > 0.1
	_ok("9 la pincelada se pinta en la cara delantera (z>0 en todo el recorrido: se ve de frente)", delante, "ini %.2f · fin %.2f" % [fz._punto_trazo(0.0).z, fz._punto_trazo(1.0).z])
	var a_ini: Vector3 = fz._punto_trazo(0.0)
	var a_fin: Vector3 = fz._punto_trazo(1.0)
	var c9: Vector2 = LimoVisual3D.TRAZO_CENTRO
	var r_ini9: float = (Vector2(a_ini.x, a_ini.dot(LimoVisual3D.TRAZO_VISTA_ARRIBA)) - c9).length()
	var r_fin9: float = (Vector2(a_fin.x, a_fin.dot(LimoVisual3D.TRAZO_VISTA_ARRIBA)) - c9).length()
	_ok("9 la pincelada es un remolino que se cierra hacia dentro (el final, más cerca del centro; no vuelve al inicio)", r_fin9 < r_ini9 * 0.6 and a_ini.distance_to(a_fin) > 0.15, "r ini %.2f · fin %.2f · dist %.2f" % [r_ini9, r_fin9, a_ini.distance_to(a_fin)])
	_ok("9 la pincelada es una capa pintada: cáscara esférica más pequeña que el cuerpo y espiral en los uniforms", (fz._trazo.mesh is SphereMesh) and (fz._trazo.mesh as SphereMesh).radius < 0.5 and float(fz.material_trazo.get_shader_parameter("giro")) > 4.0 and float(fz.material_trazo.get_shader_parameter("r_fin")) < float(fz.material_trazo.get_shader_parameter("r_ini")))
	# Retraso de la tinta al saltar: se queda atrás (opuesto al avance), y al aterrizar se asienta.
	fz.position = Vector3(0.0, 0.0, 6.0)
	await _s(0.2)
	fz.saltar(Vector3.RIGHT)
	var max_rez: float = 0.0
	var min_x: float = 0.0
	var t1: int = Time.get_ticks_msec()
	while fz.en_salto and Time.get_ticks_msec() - t1 < 4000:
		await process_frame
		max_rez = maxf(max_rez, fz._rez.length())
		min_x = minf(min_x, fz._rez.x)
	_ok("9 al saltar la tinta se queda rezagada (hacia atrás del avance)", max_rez > 0.02 and min_x < -0.01, "máx %.3f · x mín %.3f" % [max_rez, min_x])
	await _s(1.8)
	_ok("9 tras aterrizar la tinta se asienta", fz._rez.length() < 0.01, "%.4f" % fz._rez.length())
	# La silueta cambia con cada teñido y vuelve al neutro.
	var claves: Dictionary = {"fuego": "llama", "agua": "ola", "tierra": "roca", "hielo": "faceta", "rayo": "zig", "viento": "remolino"}
	var firmas: Array = []
	for e2 in claves.keys():
		fz.cargar(e2)
		await _s(0.7)
		var k: String = claves[e2]
		var firma: String = str(snappedf(float(mc.get_shader_parameter("fo_punta")), 0.01)) + "|" + str(snappedf(float(mc.get_shader_parameter("fo_bajo")), 0.01)) + "|" + str(snappedf(float(mc.get_shader_parameter("fo_curl")), 0.01)) + "|" + k
		_ok("9 %s: la silueta toma su forma (%s = 1) y es distinta de las demás" % [e2, k], is_equal_approx(float(mc.get_shader_parameter("fo_" + k)), 1.0) and not firmas.has(firma), firma)
		firmas.append(firma)
	fz.cargar("fuego")
	await _s(0.7)
	_ok("9 fuego: el trazo levanta los extremos (f_llama = 1)", is_equal_approx(float(fz.material_trazo.get_shader_parameter("f_llama")), 1.0))
	fz.cargar("tierra")
	await _s(0.7)
	_ok("9 tierra: el pigmento se acumula abajo (f_roca = 1, f_llama = 0)", is_equal_approx(float(fz.material_trazo.get_shader_parameter("f_roca")), 1.0) and float(fz.material_trazo.get_shader_parameter("f_llama")) < 0.01)
	fz.cargar("")
	await _s(0.7)
	var neutra: bool = true
	for k2 in LimoVisual3D.FORMA_NEUTRA:
		neutra = neutra and is_equal_approx(float(mc.get_shader_parameter("fo_" + String(k2))), float(LimoVisual3D.FORMA_NEUTRA[k2]))
	_ok("9 cargar(\"\") devuelve la silueta al neutro", neutra)
	# Congelado: la silueta pasa a cubo (el shader mezcla con el cubo) y la punta desaparece; descongelado vuelve.
	fz.congelar(true)
	await _s(0.8)
	_ok("9 congelado: la punta queda dentro del cubo (congelado = 1)", is_equal_approx(float(mc.get_shader_parameter("congelado")), 1.0))
	fz.congelar(false)
	await _s(0.8)
	var hz2: Array = fz.dividir()
	await _s(1.0)
	_ok("9 dividir: los hijos heredan la silueta y llevan punta", hz2.size() == 2 and float((hz2[0] as LimoVisual3D).material_cuerpo.get_shader_parameter("fo_punta")) > 0.2)
	# Cuarta pasada (8/12): el contorno (rim) toma el tono claro del elemento y vuelve a blanco nacarado.
	var rz := LimoVisual3D.new()
	base.add_child(rz)
	await _s(0.3)
	var rc: ShaderMaterial = rz.material_cuerpo
	var r0: Color = rc.get_shader_parameter("rim_color")
	_ok("10 neutro: el contorno es blanco nacarado", r0.r > 0.9 and r0.g > 0.9 and r0.b > 0.9)
	rz.cargar("fuego")
	await _s(0.6)
	var rf: Color = rc.get_shader_parameter("rim_color")
	_ok("10 fuego: contorno naranja cálido (r alto, b bajo, sin amarillo)", rf.r > 0.9 and rf.b < 0.4 and rf.g < rf.r * 0.8, rf.to_html(false))
	rz.cargar("agua")
	await _s(0.6)
	var ra: Color = rc.get_shader_parameter("rim_color")
	_ok("10 agua: contorno celeste", ra.b > 0.9 and ra.r < 0.8 and ra.b > ra.r, ra.to_html(false))
	rz.cargar("tierra")
	await _s(0.6)
	var rt: Color = rc.get_shader_parameter("rim_color")
	_ok("10 tierra: contorno arena", rt.r > rt.g and rt.g > rt.b and rt.r > 0.8, rt.to_html(false))
	_ok("10 el contorno tiene fuerza y emisión", float(rc.get_shader_parameter("rim_fuerza")) > 0.5 and float(rc.get_shader_parameter("rim_emision")) > 0.1)
	_ok("10 la pincelada es más oscura que el cuerpo del mismo tono (tierra)", (rz.material_trazo.get_shader_parameter("color_nue") as Color).v < Pulso3D.color_de("tierra").v * 0.6)
	rz.cargar("")
	await _s(0.7)
	var rn: Color = rc.get_shader_parameter("rim_color")
	_ok("10 cargar(\"\") devuelve el contorno a blanco", rn.r > 0.9 and rn.g > 0.9 and rn.b > 0.9, rn.to_html(false))
	rz.golpe(Color(1, 0.4, 0.1), 1.0)
	_ok("10 el destello de golpe sigue funcionando", float(rc.get_shader_parameter("flash_fuerza")) > 0.5)
	# Quinta pasada (8/12): punta con volumen (tubo propio) y VFX vivo alrededor de cada elemento.
	var vz := LimoVisual3D.new()
	base.add_child(vz)
	await _s(0.4)
	_ok("11 neutro: no hay VFX ni nodos de VFX", not vz.vfx_activo() and vz.get_node_or_null("Escala/Vfx") == null)
	_ok("11 la punta es una malla propia con volumen (tubo de varios anillos)", vz.get_node_or_null("Escala/Aplaste/Punta") != null and (vz.get_node("Escala/Aplaste/Punta") as MeshInstance3D).mesh.get_faces().size() > 300)
	for e11 in ["fuego", "agua", "tierra", "hielo", "rayo", "viento"]:
		vz.cargar(e11)
		await _s(0.7)
		var coste: Array = vz.vfx_coste()
		_ok("11 %s: hay VFX vivo (nodos %d, partículas %d)" % [e11, coste[0], coste[1]], vz.vfx_activo() and int(coste[0]) <= 4 and int(coste[1]) <= 40)
		_ok("11 %s: la punta sigue la silueta del cuerpo (mismos uniforms)" % e11, is_equal_approx(float(vz.material_punta.get_shader_parameter("fo_punta")), float(vz.material_cuerpo.get_shader_parameter("fo_punta"))))
		vz.congelar(true)
		await _s(0.8)
		_ok("11 %s: el VFX se apaga al congelar" % e11, not vz.vfx_activo() and is_equal_approx(float(vz.material_punta.get_shader_parameter("corte")), 0.0))
		vz.congelar(false)
		await _s(0.8)
		_ok("11 %s: el VFX vuelve al descongelar" % e11, vz.vfx_activo())
	vz.cargar("fuego")
	await _s(0.5)
	vz.crecer()
	await _s(1.0)
	_ok("11 el VFX cuelga de Escala: crece con el limo grande", vz.esta_grande() and vz.get_node("Escala/Vfx").get_parent() == vz.get_node("Escala"))
	var hv: Array = vz.dividir()
	await _s(1.0)
	_ok("11 dividir: los hijos llevan su propio VFX", hv.size() == 2 and (hv[0] as LimoVisual3D).vfx_activo() and (hv[1] as LimoVisual3D).vfx_activo())
	vz.reunir()
	vz.cargar("")
	await _s(0.7)
	_ok("11 cargar(\"\") apaga el VFX", not vz.vfx_activo())
	vz.tenir_muerte(Color(0.2, 0.2, 0.2))
	vz.cargar("fuego")
	await _s(0.3)
	vz.tenir_muerte(Color(0.2, 0.2, 0.2))
	await _s(0.5)
	_ok("11 tras tenir_muerte no queda VFX (carbón apagado)", not vz.vfx_activo())
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _s(seg: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < seg * 1000.0:
		await process_frame

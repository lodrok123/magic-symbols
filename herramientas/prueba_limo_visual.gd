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
	_ok("1 cuerpo y cara sin núcleo ni espiral", l.material_cuerpo != null and l.get_node_or_null("Escala/Aplaste/Cuerpo/Nucleo") == null and l.get_node_or_null("Escala/Aplaste/Cuerpo/Trazo") == null and l.get_node_or_null("Escala/Aplaste/Cuerpo/Cara") != null)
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

	var tz := LimoVisual3D.new()
	base.add_child(tz)
	await _s(0.3)
	# El tinte y la punta identifican a cada elemento, incluso al dividirse.
	var tonos: Array[Color] = []
	for variante in ["fuego","agua","tierra","hielo","rayo","viento","sonido","naturaleza"]:
		tz.cargar(variante)
		await _s(0.55)
		var piel: Color = tz.material_cuerpo.get_shader_parameter("tono_cuerpo")
		_ok("8 %s tiene su propio tono" % variante, piel.a > 0.99 and not tonos.has(piel) and piel.is_equal_approx(LimoVisual3D.TONOS_CUERPO[variante]))
		_ok("8 %s comparte el tono con la punta" % variante, piel.is_equal_approx(tz.material_punta.get_shader_parameter("tono_cuerpo")))
		_ok("8 %s sin trazo ni núcleo" % variante, not tz._cuerpo.has_node("Trazo") and not tz._cuerpo.has_node("Nucleo"))
		tonos.append(piel)
	tz.cargar("naturaleza")
	await _s(1.0)
	_ok("8 el grande intensifica la piel", float(tz.material_cuerpo.get_shader_parameter("intensidad")) > 0.95)
	tz.congelar(true)
	await _s(0.8)
	_ok("8 el hielo apaga los brotes", not tz.vfx_activo())
	tz.congelar(false)
	await _s(0.8)
	var brotes := tz.dividir()
	await _s(1.0)
	var heredan := brotes.size() == 2
	for hijo in brotes:
		heredan = heredan and hijo.elemento == "naturaleza" and tonos.back().is_equal_approx(hijo.material_cuerpo.get_shader_parameter("tono_cuerpo"))
	_ok("8 las hijas heredan la piel", heredan)
	# Muerte: la gelatina sí toma el color entero.
	var mz := LimoVisual3D.new()
	base.add_child(mz)
	await _s(0.2)
	mz.tenir_muerte(Color(0.2, 0.2, 0.2))
	await _s(0.5)
	_ok("8 tenir_muerte tiñe el cuerpo con fuerza", mz.material_cuerpo.get_shader_parameter("tinte_cuerpo") > 0.6 and float(mz.material_cuerpo.get_shader_parameter("apagada")) > 0.99 and (mz.material_cuerpo.get_shader_parameter("color_elemento") as Color).v < 0.4)

	var fz := LimoVisual3D.new()
	base.add_child(fz)
	await _s(0.3)
	var mc: ShaderMaterial = fz.material_cuerpo
	_ok("9 silueta: lóbulos en la base y punta posterior (uniforms del vertex)", float(mc.get_shader_parameter("fo_lobulos")) > 0.05 and float(mc.get_shader_parameter("fo_punta")) > 0.2 and float(mc.get_shader_parameter("fo_curl")) > 0.1 and fz._cuerpo.get_aabb().size.z >= 0.99)
	_ok("9 la punta no se recorta por culling (margen extra)", fz._punta.extra_cull_margin > 0.0)
	# La silueta cambia con cada teñido y vuelve al neutro.
	var claves: Dictionary = {"fuego": "llama", "agua": "ola", "tierra": "roca", "hielo": "faceta", "rayo": "zig", "viento": "remolino", "sonido": "onda", "naturaleza": "hoja"}
	var firmas: Array = []
	for e2 in claves.keys():
		fz.cargar(e2)
		await _s(0.7)
		var k: String = claves[e2]
		var firma: String = str(snappedf(float(mc.get_shader_parameter("fo_punta")), 0.01)) + "|" + str(snappedf(float(mc.get_shader_parameter("fo_bajo")), 0.01)) + "|" + str(snappedf(float(mc.get_shader_parameter("fo_curl")), 0.01)) + "|" + k
		_ok("9 %s: la silueta toma su forma (%s = 1) y es distinta de las demás" % [e2, k], is_equal_approx(float(mc.get_shader_parameter("fo_" + k)), 1.0) and not firmas.has(firma), firma)
		firmas.append(firma)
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
	for e11 in ["fuego", "agua", "tierra", "hielo", "rayo", "viento", "sonido", "naturaleza"]:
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


## Las transiciones avanzan con delta. Esperar tiempo de simulación también con --fixed-fps.
func _s(seg: float) -> void:
	await create_timer(seg).timeout

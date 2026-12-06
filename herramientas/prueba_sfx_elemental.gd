extends "res://herramientas/prueba_elemental_jefe.gd"
## Audio EB: rutas reales del normal y jefe, sin depender de VFX ni de la escena completa.
func limpiar_audio() -> void:
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	Sfx3D._ultima.clear()

func _initialize() -> void:
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	await process_frame
	_runas["fuego"] = load("res://nucleo/fire_rune.tres")
	_runas["agua"] = load("res://nucleo/water_rune.tres")
	_montar([Vector2i(5, Y)])
	Sfx.REGISTRAR = true
	var c: Combate3D = _nuevo(Vector2i(4, Y))
	var normal: Combate3D = _nuevo(Vector2i(8, Y), false)
	_ok("jefe y normal sin alerta ni golpes de carne", c.snd_alerta == "" and c.snd_golpe == "" and normal.snd_golpe == "")
	limpiar_audio()
	var aviso: AvisoAtaque3D = AvisoAtaque3D.circulo(_m, c.global_position, 1.0, 0.4, c)
	_ok("EB05: aviso C del elemental, sin aviso sintético genérico", Sfx.veces("elemental_aviso") == 1 and Sfx.veces("aviso_ataque") == 0)
	aviso.queue_free()
	limpiar_audio()
	var aturdido: Dictionary = ReaccionesVfx3D.reproducir("aturdido", c.global_position, c, _m)
	_ok("EB15: choque B para el elemental", aturdido.get("sfx") == "elemental_aturdido" and Sfx.veces("elemental_aturdido") == 1 and Sfx.veces("aturdido") == 0)
	_ok("otros enemigos conservan su reacción de aturdimiento", ReaccionesVfx3D.resolver("aturdido", "goblin").get("sfx") == "aturdido")
	limpiar_audio()
	var seq := SecuenciaJefe.new()
	seq.jefe = c
	seq.anfitrion = c._jefe_elem
	seq._maqueta = _m
	_m.add_child(seq)
	seq.set_process(false)
	seq._crujido_y_cierre(false)
	_ok("EB18: cierre B sin arco ni impactos antiguos", seq._sonido_cierre_propio and Sfx.veces("elemental_presentacion_raices") == 1 and Sfx.veces("arco_carga") == 0 and Sfx.veces("impacto_suelo") == 0)
	c._jefe_elem.seq_aparecer(0.1)
	_ok("EB18: peso B al aparecer, sin impacto antiguo", Sfx.veces("elemental_presentacion_peso") == 1 and Sfx.veces("impacto_suelo") == 0)
	seq.queue_free()
	limpiar_audio()
	# 1,2 zancadas en cuatro tramos: suena UNA pisada. La zancada del jefe crece con el modelo (ElementalJefe.ZANCADA_K, 2/12): con 2 × 0,95 u no llegaba a pisar.
	# Cada tramo, por debajo de Combate3D.ZANCADA_TELEPORTE (más que eso por fotograma no cuenta como andar).
	var tramo: float = c.zancada_sonido * 0.3
	c._sonar_pasos()
	for i in 4:
		c.position.x += tramo
		c._sonar_pasos()
	_ok("paso aprobado al desplazarse", Sfx.veces("elemental_paso") == 1)
	limpiar_audio()
	c._golpe_elemental()
	_ok("puñetazo: solo la variante propia aprobada", Sfx.veces("elemental_golpe_suelo") == 1 and Sfx.veces("impacto_suelo") == 0)
	limpiar_audio()
	c._centro_raices = _jug.global_position + Vector3(3.0, 0.0, 0.0)
	c._brotar_raices()
	_ok("raíces aprobadas solicitadas", Sfx.veces("elemental_raices") == 1)
	var espacial: bool = false
	for n in root.get_children():
		if n is AudioStreamPlayer3D and n.stream.resource_path.get_file() == "lc_raices_brotan_1.ogg":
			espacial = n.global_position.is_equal_approx(c._centro_raices)
	_ok("raíces en el centro del brote", espacial)
	var s: Node = c.get_node("SonidoElemental")
	limpiar_audio()
	c.quemando = 2.0
	s.call("actualizar")
	var voz: Node = s.get("fuego")
	s.call("actualizar")
	_ok("un crepitar mientras arde, sin duplicados", is_instance_valid(voz) and s.get("fuego") == voz and Sfx.veces("elemental_arde") == 1)
	var reaccion: Dictionary = ReaccionesVfx3D.reproducir("prendido", c.global_position, c, _m)
	_ok("la reacción visual no añade un segundo bucle genérico", reaccion.get("sfx", "") == "" and Sfx.veces("arde_bucle") == 0)
	var v := Enredadera3D.new()
	v.sfx_elemental = true
	_m.add_child(v)
	v.preparar(null, 1.6)
	limpiar_audio()
	v.brotar()
	_ok("enredadera brota con la propuesta B", Sfx.veces("elemental_enredadera_brote") == 1)
	v.fase = Enredadera3D.Fase.ARDIENDO
	c._vides.append(v)
	c.quemando = 0.0
	s.call("actualizar")
	_ok("las enredaderas comparten el crepitar existente", s.get("fuego") == voz)
	limpiar_audio()
	v.deshacer()
	s.call("actualizar")
	_ok("retirada de madera y parada de fuego", Sfx.veces("elemental_enredadera_fin") == 1 and s.get("fuego") == null)
	limpiar_audio()
	c._agua_elemental()
	c._agua_elemental()
	_ok("crecimiento solo la primera vez", Sfx.veces("elemental_crecer") == 1)
	c._jefe_elem.celda_charca = Vector2i(5, Y)
	c._jefe_elem._empezar_a_beber()
	var beber: Node = s.get("bebida")
	_ok("bucle suave al beber", is_instance_valid(beber) and beber.get("playing") == true)
	c._jefe_elem._abandonar("prueba")
	_ok("interrumpir bebida retira la voz", s.get("bebida") == null)
	c._jefe_elem._empezar_a_beber()
	c._jefe_elem._t_beber = 0.0
	c._jefe_elem._vigilar_charca(0.0, 0.0)
	_ok("completar bebida también retira la voz", s.get("bebida") == null)
	limpiar_audio()
	var h: Hechizo = Hechizo.construir(_runas["agua"], {"linea_x": 1}, 1.0)
	c._jefe_elem.al_golpe_enredadera(v, h)
	_ok("el haz usa impacto de su elemento, sin impacto de suelo", Sfx.veces("agua_impacto") == 1 and Sfx.veces("impacto_suelo") == 0)
	limpiar_audio()
	c.quemando = 2.0
	c._furia_vista = false
	c._efectos_elemental(0.0)
	c._efectos_elemental(0.0)
	_ok("furia una sola vez al entrar", Sfx.veces("elemental_furia") == 1)
	limpiar_audio()
	c.muerto = true
	c._morir_elemental()
	_ok("muerte mantiene la voz grave propia", Sfx.veces("elemental_muere") == 1 and Sfx.veces("jefe_rugido") == 0)
	s.call("actualizar")
	_ok("morir no deja bucles activos", s.get("fuego") == null and s.get("bebida") == null)
	# Recoger nodos del montaje antes de salir.
	for n in [_l, _jug, _m]:
		if is_instance_valid(n):
			n.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.3).timeout
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)

extends "res://herramientas/escenario_base.gd"
const Guion = preload("res://escenas/canouro_encuentro.gd")
const P = Guion.Paso
var g: Guion
var c: Combate3D
var j: Jugador3D
var salida := ""

func esperar(estado: int, tiempo: float) -> bool:
	var fin := reloj.t + tiempo
	while reloj.t < fin and not g.terminada and g.paso != estado:
		await avanzar(1)
	return g.paso == estado

func foto(nombre: String) -> void:
	_ok("Cámara A en " + nombre, maqueta.get("cp_modo") == Guion.Camara.Modo.A and is_equal_approx(maqueta.get("cp_elev"),36.0) and is_equal_approx(maqueta.get("cp_dist"),7.0))
	_ok("Cueva en " + nombre, maqueta.get("estilo") == "cueva" and not maqueta.get("cp_cielo"))
	if salida != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(salida.path_join(nombre + ".png"))

func _escenario() -> void:
	kit_de_pruebas = false
	seed(24)
	if OS.get_cmdline_user_args().size() > 0:
		salida = OS.get_cmdline_user_args()[0]
	await cargar("res://escenas/Canouro.tscn",false)
	g = maqueta.get_node("CanouroJefe")
	c = g.jefe
	j = jugador as Jugador3D
	j.vida = 100
	_ok("El jefe mide un 70 % más que el modelo anterior", is_equal_approx(c.pj.alto_modelo()*c.pj.scale.y,Guion.ALTO_JEFE*1.7) and is_equal_approx(c.altura,c._col.shape.height),str([c.altura,c._col.shape.height,c._col.shape.radius]))
	await avanzar_s(0.7)
	var tiro := lanzador.lanzar_pagina_ya(0,j.position,(c.position-j.position).normalized())
	await avanzar_s(1.3)
	_ok("El velo se traga la flecha sin daño ni campo persistente",tiro and c.health==g.VIDA and g.cuenta.has("absorcion") and lanzador._zonas_v2.is_empty(),str([g.cuenta,lanzador._zonas_v2.size()]))
	_ok("Piel de jefe y postura activas",not g.aspecto.pieles.is_empty() and g.aspecto.pose!=null)
	await foto("entrada")
	if salida != "":
		await avanzar_s(1.75)
		await foto("garra")
	_ok("Tres hechizos preparados",lanzador.pages.all(func(p):return not p.components.is_empty()))
	_ok("4 interiores encendidas y 7 exteriores apagadas",g.antorchas.size()==4 and g.exteriores.size()==7 and g.antorchas.all(func(a):return a.is_lit) and g.exteriores.all(func(a):return not a.is_lit))
	c.receive_damage(999)
	_ok("Fase 1 protegida",c.health==160)
	c.position = g._pos(Vector2i(7,6))
	await avanzar_s(0.25)
	c.receive_damage(999)
	await avanzar_s(0.5)
	_ok("Umbral 70 y retirada",g.fase==2 and c.health==112 and not c._cv2.expuesto(),str([g.fase,c.health]))
	_ok("Salta a la orilla",await esperar(P.PATRULLA,4))
	_ok("Emboscada autónoma",await esperar(P.FIJA,8),str(g.cuenta))
	var antes := j.vida
	await avanzar_s(0.25)
	await foto("acecho")
	_ok("Aún quedan más de tres segundos para apuntar",g.t>3.0 and g._cuenta_salto.visible)
	await avanzar_s(Guion.PREPARAR_SALTO-0.7)
	_ok("Último aviso antes del salto",g.cuenta.has("impulso") and g.paso==P.FIJA and g.t>0.0)
	await avanzar_s(1.60)
	_ok("Emboscada fallida daña y vuelve", j.vida < antes and g.cuenta.has("emboscada"),str([antes,j.vida,g.cuenta]))
	_ok("Regresa al exterior",await esperar(P.PATRULLA,4))
	_ok("Prepara segunda emboscada",await esperar(P.FIJA,9))
	var r := g.exteriores[g._indice]
	var cerca := g._seguro(r.global_position.lerp(g._pos(g.CENTRO),0.38))
	colocar_jugador(Terreno3D.celda_de(cerca))
	await avanzar_s(1.25)
	var disparo := lanzador.lanzar_pagina_ya(0,j.position,(r.global_position-j.position).normalized())
	await avanzar_s(0.55)
	await foto("trampa")
	var acierto := await esperar(P.CAIDO,3.8)
	_ok("Flecha real ciega antes del salto",disparo and acierto,str([r.celda,celda_jugador(),g.cuenta,g.paso]))
	if not acierto:
		await esperar(P.FIJA,12)
		r = g.exteriores[g._indice]
		colocar_jugador(Terreno3D.celda_de(g._seguro(r.global_position.lerp(g._pos(g.CENTRO),0.5))))
		r.encender_llama()
		await esperar(P.CAIDO,3)
	_ok("Cae en tierra y abre 5 segundos",g._dentro(c.position) and c._cv2.expuesto() and c._cv2._t_niebla>4.8,str(c._cv2._t_niebla))
	_ok("Desaparece el aviso al cegar",not g._cuenta_salto.visible and not g._aro_objetivo.visible)
	await avanzar_s(0.65)
	await foto("caida")
	_ok("El velo deja ver los ojos reales",c._niebla.ojos.all(func(o): return not o.visible))
	var vida_antes := c.health
	lanzador.lanzar_pagina_ya(0,j.position,(c.position-j.position).normalized())
	await avanzar_s(0.9)
	_ok("El fuego real hiere al caer sin saltarse la fase", c.health < vida_antes and c.health > 56.0,str(c.health))
	if salida.is_empty():
		await _orilla()
	if g.fase == 2:
		c.receive_damage(999)
	await avanzar_s(0.2)
	_ok("Umbral 35",g.fase==3 and c.health==56,str([g.fase,c.health]))
	_ok("Destruye 11 y suelta cuatro motas",await esperar(P.DISTANCIA,15) and g.rotas.size()==11 and g.sueltos.size()==4,str(g.cuenta))
	if g.sueltos.size()!=4:
		return
	_ok("Los once restos no se reencienden",g.rotas.keys().all(func(b):return not b.tiene_papel("fuente_fuego")))
	colocar_jugador(Vector2i(9,8))
	_ok("Primera carga",await esperar(P.FIJA_CARGA,6))
	await avanzar_s(0.25)
	var salio := lanzador.lanzar_pagina_ya(1,j.position,(c.position-j.position).normalized())
	await avanzar_s(0.35)
	print("MURO ",g._muros()," rumbo ",c.position," ",j.position," ",g._hasta)
	await foto("muro")
	var choca := await esperar(P.DERRAPE,2.5)
	_ok("Muro real detiene la carga",salio and choca,str(g.cuenta))
	if choca:
		_ok("Aún protegido durante el derrape",not c._cv2.expuesto())
		await esperar(P.ATURDIDO,1.0)
		_ok("3,5 s desde fin del derrape, quemadura",c.health<56 and c._cv2._t_niebla>3.38,str([c.health,c._cv2._t_niebla]))
		await avanzar_s(0.4)
		await foto("quemado")
	if c.muerto:
		_ok("El muro no lo mata de un golpe",false)
		return
	await esperar(P.DISTANCIA,7)
	_ok("El muro se consume y no mata por pulsos",not c.muerto and c.health >= 43.9,str(c.health))
	var s: Dictionary = g.sueltos[0]
	if is_instance_valid(s.nodo):
		s.nodo.recoger()
	await avanzar_s(0.25)
	_ok("Recoge una mota",Estado.i().cuenta(g.OBJETO_MOTE)>0)
	_ok("Prepara otra carga",await esperar(P.FIJA_CARGA,6))
	var l := j.lanzar_objeto(c.position)
	var enviada := is_instance_valid(l)
	var activa := await esperar(P.ATURDIDO,2.0)
	_ok("Lanzamiento de G disipa y cancela la carga",enviada and activa and g.cuenta.has("mota"),str([Estado.i().lanzable_elegido(),g.cuenta]))
	if activa:
		_ok("Ventana breve por mota",c._cv2.expuesto() and c._cv2._t_niebla<=2.0)
		await foto("mota")
		if salida.is_empty():
			await _variantes()
		c.receive_damage(999)
		await avanzar_s(1.0)
		_ok("Muerte sin segunda carga",g.terminada and g.paso==P.FINAL and not g._segunda)
	print("EVENTOS ",g.cuenta)

func _orilla() -> void:
	_ok("El Canouro se levanta tras la caída",await esperar(P.PATRULLA,6))
	var objetivo := g.exteriores[g._indice]
	var cerca := g._seguro(objetivo.global_position.lerp(g._pos(g.CENTRO),0.38))
	colocar_jugador(Terreno3D.celda_de(cerca))
	objetivo.encender_llama()
	await avanzar_s(1.25)
	_ok("La luz residual invierte el recorrido",g.cuenta.has("desvio"),str(g.cuenta))
	# Destello a corta distancia durante la patrulla.
	for i in 145:
		var r := g.exteriores[g._cercana(c.position)]
		if g.paso==P.PATRULLA and not r.is_lit and c.position.distance_to(r.global_position)<3.8:
			colocar_jugador(Terreno3D.celda_de(g._seguro(r.global_position.lerp(g._pos(g.CENTRO),0.4))))
			r.encender_llama()
			break
		await avanzar(1)
	await avanzar_s(0.1)
	_ok("Destello exterior sin salto",g.paso==P.CEGADO and c._cv2.expuesto(),str(g.cuenta))

func _variantes() -> void:
	# La muestra larga usa vida adicional y provoca una esquiva al fijarse la dirección.
	j.vida = 300
	g._carga = 1
	await esperar(P.FIJA_CARGA,7)
	var lado := g._frente.cross(Vector3.UP)
	colocar_jugador(Terreno3D.celda_de(g._pos(g.CENTRO) + lado*6.9))
	var antes := j.vida
	_ok("La carga doble vuelve a apuntar si falla",await esperar(P.APUNTA,5.0) and g._segunda and j.vida==antes,str([g.cuenta,g._frente,celda_jugador()]))
	await esperar(P.DISTANCIA,7)
	colocar_jugador(Guion.CENTRO)
	await esperar(P.FRENA,8)
	_ok("Carga y garra",g.cuenta.has("garra_final"),str(g.cuenta))
	_ok("Reaparecen las motas",g.sueltos.all(func(s):return is_instance_valid(s.nodo)))
	c.health = 16.0
	await esperar(P.DISTANCIA,5)
	await esperar(P.CORRE,7)
	await avanzar_s(0.38)
	_ok("La última carga deja estela",not g._rastro.is_empty() and g.cuenta.has("carga_3"))
	await esperar(P.FRENA,2.0)
	await avanzar_s(2.5)
	_ok("El rastro desaparece",g._rastro.is_empty())
	g._exponer(2.0)

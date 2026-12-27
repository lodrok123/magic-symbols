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
	var sk := c.pj._esqueleto()
	var jaw := sk.find_bone("Jaw")
	var roer := 0.0
	var gesto := 0.0
	for i in 700:
		if not g.guarida.entrada: break
		await avanzar(1)
		if jaw>=0:
			var apertura := rad_to_deg(sk.get_bone_rest(jaw).basis.get_rotation_quaternion().angle_to(sk.get_bone_pose_rotation(jaw)))
			if g.actuacion.actual==30: roer=maxf(roer,apertura)
			if g.actuacion.actual==32: gesto=maxf(gesto,apertura)
	_ok("Mandíbula y dentición",jaw>=0 and roer>10 and gesto>20 and c.pj.find_child("Denticion",true,false)!=null,str([jaw,roer,gesto]))
	_ok("El Canouro termina su presentación",not g.guarida.entrada and g.despierto and not c.quieto,str(g.actuacion.usados))
	_ok("Los cuatro gestos de la guarida", [30,31,32,33].all(func(n):return g.actuacion.usados.has(n)))
	_ok("La cámara A vuelve a la jugadora",root.get_camera_3d()==maqueta.get("_camara") and not j.bloqueado)
	_ok("El jefe mide un 90 % más que el modelo anterior", is_equal_approx(c.pj.alto_modelo()*c.pj.scale.y,Guion.ALTO_JEFE*1.9) and is_equal_approx(c.altura,c._col.shape.height),str([c.altura,c._col.shape.height,c._col.shape.radius]))
	_ok("Biblioteca de Blender",g.actuacion.nombres.size()==36 and not c._marcha.active and not c.pj.arbol().active)   # 33 + C34–C36 (mordisco y cojera)
	await avanzar_s(0.7)
	var tiro := lanzador.lanzar_pagina_ya(0,j.position,(c.position-j.position).normalized())
	await avanzar_s(1.72)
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
	_ok("Emboscada fallida daña y vuelve", j.vida == antes-14 and g.cuenta.get("golpe_suelo",0)==1 and g.cuenta.has("emboscada"),str([antes,j.vida,g.cuenta]))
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
	_ok("El destello evita un segundo impacto",g.cuenta.get("golpe_suelo",0)==1 and not g.remolino.visible)
	_ok("El velo deja ver los ojos reales",c._niebla.ojos.all(func(o): return not o.visible))
	# Desde la orilla el brasero interior intercepta la flecha. Probar daño con tiro despejado.
	colocar_jugador(Guion.CENTRO)
	await avanzar_s(.12)
	var vida_antes := c.health
	var fuego := lanzador.lanzar_pagina_ya(0,j.position,(c.position-j.position).normalized())
	# Medir el impacto real, incluida la duración del vuelo desde el centro.
	var limite := reloj.t + 2.45
	while reloj.t < limite and c.health==vida_antes and g.paso==P.CAIDO:
		await avanzar(1)
	_ok("El fuego real hiere al caer sin saltarse la fase",fuego and c.health < vida_antes and c.health > 56.0 and c._cv2.expuesto(),str(c.health))
	if salida.is_empty():
		await _orilla()
		_ok("Sin reinicios continuos de herida",g.actuacion.usados.get(8,0)<=5,str(g.actuacion.usados.get(8,0)))
	if g.fase == 2:
		c.receive_damage(999)
	await avanzar_s(0.2)
	_ok("Umbral 35",g.fase==3 and c.health==56,str([g.fase,c.health]))
	_ok("El rugido anticipa la rotura",g.paso==P.FURIA and g.actuacion.actual==12 and not maqueta.get("encuadre_salto").is_empty())
	var en_plano:=true
	var muestras:=0
	var limite_rotura:=reloj.t+17.
	while reloj.t<limite_rotura and g.paso!=P.DISTANCIA:
		if g.paso in [P.BARRIDO,P.ROTURA]:
			muestras+=1
			var cam:=root.get_camera_3d()
			var p:=c.global_position+Vector3.UP
			if cam!=null and DisplayServer.get_name()!="headless":
				en_plano=en_plano and not cam.is_position_behind(p) and root.get_visible_rect().has_point(cam.unproject_position(p))
			en_plano=en_plano and maqueta.get("encuadre_salto").size()>4
		await avanzar(1)
	_ok("Canouro en cuadro durante la rotura",en_plano and muestras>30,str(muestras))
	_ok("Destruye 11 y suelta cuatro motas",g.paso==P.DISTANCIA and g.rotas.size()==11 and g.sueltos.size()==4,str(g.cuenta))
	if g.sueltos.size()!=4:
		return
	_ok("Los once restos no se reencienden",g.rotas.keys().all(func(b):return not b.tiene_papel("fuente_fuego")))
	colocar_jugador(Vector2i(9,8))
	_ok("Seguimiento de la carga",await esperar(P.APUNTA,5) and g.trazado.guia.visible)
	_ok("Primera carga",await esperar(P.FIJA_CARGA,6))
	_ok("Rumbo marcado antes del muro",g.t>1.65 and g.trazado.guia.visible)
	var rumbo_inicial := g._frente
	var vida_inicio := j.vida
	await avanzar_s(0.25)
	var salio := lanzador.lanzar_pagina_ya(1,j.position,(c.position-j.position).normalized())
	await avanzar_s(0.35)
	print("MURO ",g._muros()," rumbo ",c.position," ",j.position," ",g._hasta)
	await foto("muro")
	_ok("Aviso de salida con rumbo bloqueado",await esperar(P.CORRE,2.5) and g.cuenta.get("aviso_carga",0)==1 and g._frente.is_equal_approx(rumbo_inicial))
	var choca := await esperar(P.DERRAPE,2.5)
	_ok("Muro real detiene la carga",salio and choca,str(g.cuenta))
	if choca:
		_ok("Impacto único sin guía ni daño a la jugadora",not g.trazado.guia.visible and g.cuenta.get("impacto_muro",0)==1 and (g._hasta-g._desde).dot(rumbo_inicial)<0.0 and j.vida==vida_inicio)
		_ok("Aún protegido durante la frenada",not c._cv2.expuesto())
		await avanzar_s(0.17)
		_ok("El pecho cede antes del retroceso",g.actuacion.actual==25 and g.actuacion.current_animation_position>0.12)
		await avanzar_s(0.31)
		_ok("El muro lo lanza hacia atrás hasta el primer apoyo",g.actuacion.actual==25 and g.actuacion.current_animation_position>0.36 and (c.position-g._desde).dot(rumbo_inicial)<-0.8)
		# Muestrear al contacto, sin acumular redondeos de varios avances.
		for fotograma in 45:
			if g.paso!=P.DERRAPE or g._toco_suelo:
				break
			await avanzar(1)
		_ok("Frena con las patas delanteras",g.actuacion.actual==25 and g.actuacion.current_animation_position<0.95,str([g.t,g.actuacion.current_animation_position]))
		var altura_min := 1.0
		var lateral := sk.global_basis.x.normalized()
		var inicio_pasos := c.global_position
		var derecha := sk.find_bone("FrontLowerLeg.R")
		var izquierda := sk.find_bone("FrontLowerLeg.L")
		var pie_d := Vector3.ZERO
		var deriva_d := 0.0
		for fotograma in 50:
			if g.paso!=P.DERRAPE: break
			var cruz := sk.get_bone_global_pose(sk.find_bone("Torso3")).origin
			var patas := maxf(sk.get_bone_global_pose(sk.find_bone("FrontLowerLeg.L")).origin.y,sk.get_bone_global_pose(sk.find_bone("FrontLowerLeg.R")).origin.y)
			altura_min=minf(altura_min,cruz.y-patas)
			var frame := g.actuacion.current_animation_position*30.
			if frame>=20. and frame<=26.:
				var p := sk.to_global(sk.get_bone_global_pose(derecha).origin)
				if pie_d==Vector3.ZERO: pie_d=p
				deriva_d=maxf(deriva_d,p.distance_to(pie_d))
			await avanzar(1)
		_ok("El pecho queda por encima de ambas patas durante el apoyo",altura_min>0.04 and altura_min<1.,str(altura_min))
		await esperar(P.ATURDIDO,1.0)
		_ok("Marca el primer apoyo una vez y queda en la arena",g.cuenta.get("apoyo_delantero",0)==1 and g._dentro(c.position))
		_ok("3,5 s desde la frenada, quemadura",c.health<56 and c._cv2._t_niebla>3.38,str([c.health,c._cv2._t_niebla]))
		var avance := (c.global_position-inicio_pasos).dot(lateral)
		_ok("El primer paso continúa la frenada",avance>.19 and g.cuenta.get("paso_lateral",0)==1 and pie_d!=Vector3.ZERO,str([avance,deriva_d]))
		var pie_i := sk.to_global(sk.get_bone_global_pose(izquierda).origin)
		await avanzar_s(.43)
		await foto("quemado")
		_ok("Jadea de pie y arde mientras es vulnerable",g.actuacion.actual==26 and g.trazado.llamas[0].visible and c._cv2.expuesto())
		await avanzar_s(.75)
		var deriva_i := pie_i.distance_to(sk.to_global(sk.get_bone_global_pose(izquierda).origin))
		var viaje := inicio_pasos.distance_to(c.global_position)
		_ok("Dos pasos con apoyos fijos",g.cuenta.get("paso_lateral",0)==2 and deriva_i<.045 and deriva_d<.045 and viaje>.42,str([deriva_i,deriva_d,viaje]))
	if c.muerto:
		_ok("El muro no lo mata de un golpe",false)
		return
	await avanzar_s(.93)
	var intento := g.actuacion.current_animation_position
	await avanzar_s(0.31)
	_ok("Se recompone sin perder la vulnerabilidad",g.actuacion.actual==27 and intento<0.8 and g.actuacion.current_animation_position>intento+0.13 and c._cv2.expuesto())
	_ok("Recupera el velo antes de tambalearse",await esperar(P.TAMBALEO,2.0) and not c._cv2.expuesto())
	await avanzar_s(0.33)
	_ok("Balanceo sin aviso de carga",g.actuacion.actual==28 and not g.trazado.guia.visible)
	await esperar(P.DISTANCIA,7)
	_ok("Reanuda la marcha sin llamas",g.actuacion.actual==35 and not g.trazado.llamas[0].visible)   # fase 3: galope cojo (C35) en vez de C10
	_ok("El muro se consume y no mata por pulsos",not c.muerto and c.health >= 43.9,str(c.health))
	_ok("Choque, jadeo, guardia y tambaleo en Blender",[25,26,27,28].all(func(n):return g.actuacion.usados.has(n)))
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
		_ok("La mota cancela el aviso",not g.trazado.guia.visible and g.cuenta.get("tambaleo",0)==1)
		_ok("Ventana breve por mota",c._cv2.expuesto() and c._cv2._t_niebla<=2.0)
		await foto("mota")
		if salida.is_empty():
			await _variantes()
		c.receive_damage(999)
		await avanzar_s(1.0)
		_ok("Muerte sin segunda carga",g.terminada and g.paso==P.FINAL and not g._segunda)
		await avanzar_s(2.15)
		_ok("Derrota en cámara",is_instance_valid(g.actuacion) and g.actuacion.actual==29 and not maqueta.get("encuadre_salto").is_empty())
		await avanzar_s(1.45)
		_ok("La cámara vuelve tras la caída",g.cuenta.get("fin_derrota",0)==1 and maqueta.get("encuadre_salto").is_empty())
	print("ANIMACIONES ",g.actuacion.usados if is_instance_valid(g.actuacion) else {})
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
	_ok("Carga y garra con aviso propio",g.cuenta.has("garra_final") and g._mensaje.contains("Mordisco"),str(g.cuenta))   # el remate de la carga es ahora un mordisco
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

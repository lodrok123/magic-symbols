extends "res://herramientas/fisica_pc2/ensayo.gd"

const Sala = preload("res://laboratorios/pasos_del_rio.gd")
const Escena = preload("res://laboratorios/PasosDelRio.tscn")
var s: Sala
var dt: float

func ejecutar() -> void:
	dt = 1.0/hz
	s = Escena.instantiate()
	root.add_child(s)
	s.set_physics_process(false)
	s.set_process(false)
	_transporte()
	_rutas()
	s.free()

func _transporte() -> void:
	var j := s.jugadora
	var p := s.plataforma
	var a := s.apoyo
	s.elevacion = true
	var error := 0.0
	for i in range(4*hz):
		s.paso(dt,Vector3.ZERO,false)
		error = maxf(error,j.position.distance_to(p.position))
	medir("P01 Centro sin deriva",error,"m",error<0.002 and s.caidas==0)
	s.reiniciar()
	var local := Vector3(1.0,0,0.2)
	j.position = p.to_global(local)
	a.apoyar(j,p)
	error = 0.0
	for i in range(hz):
		s.paso(dt,Vector3.ZERO,false)
		error = maxf(error,j.position.distance_to(p.to_global(local)))
	medir("P02 Giro en el borde",error,"m",error<0.002 and a.soporte==p)
	var antes := j.position
	p.position.x += 1.5*dt
	p.position.y += dt
	a.paso(j,dt,Vector3.RIGHT,true,[p],s.piso)
	var doble := absf(j.position.x-antes.x-2.5*dt)
	medir("P03 Impulso sin duplicación",doble,"m",doble<0.001 and absf(a.inercia.x-1.5)<0.002)
	medir("P04 Salto ascendente",j.vy,"m/s",absf(j.vy-(Jugador3D.VEL_SALTO+1-Jugador3D.GRAVEDAD*dt))<0.002)
	antes = j.position
	p.position.x -= 2
	a.paso(j,dt,Vector3.ZERO,true,[p],s.piso)
	error = absf(j.position.x-antes.x-1.5*dt)
	medir("P05 Independencia en vuelo",error,"m",error<0.001 and a.soporte==null)
	j.position = Terreno3D.centro_de(s.DESTINO,s.nivel+0.12)
	j.vy = -2
	for i in range(hz):
		a.paso(j,dt,Vector3.ZERO,false,[p],s.piso)
	var aterrizo := j.en_suelo and a.inercia.is_zero_approx() and is_equal_approx(j.position.y,s.nivel)
	medir("P06 Aterrizaje sin arrastre",a.inercia.length(),"m/s",aterrizo and j.saltos==1)
	s.reiniciar()
	var temporal := Node3D.new()
	s.add_child(temporal)
	temporal.position = p.position
	temporal.set_meta("semiejes",Vector2.ONE)
	a.apoyar(j,temporal)
	temporal.free()
	a.paso(j,dt,Vector3.ZERO,false,[],s.piso)
	medir("P07 Desaparición del apoyo",j.vy,"m/s",not is_instance_valid(a.soporte) and not j.en_suelo and j.vy<0)
	s.reiniciar()
	j.position = p.to_global(Vector3.RIGHT)
	a.apoyar(j,p)
	antes = j.position
	p.rotation.y += dt
	var esperada := (p.to_global(Vector3.RIGHT)-antes)/dt
	a.paso(j,dt,Vector3.ZERO,true,[p],s.piso)
	error = a.inercia.distance_to(esperada)
	medir("P08 Salto tangencial",error,"m/s",error<0.002 and absf(a.inercia.z)>0.9)

func _rutas() -> void:
	s.reiniciar()
	var g := s.enemigo
	var origen := g.position
	var n := s.norte
	var sur := s.sur
	var red := s.red
	var reconstrucciones := red.reconstrucciones
	for i in range(hz):
		s.avanzar_enemigo(dt)
	var deriva := g.position.distance_to(origen)
	medir("P09 Espera ante el río",deriva,"m",deriva<0.001 and g._ruta.is_empty())
	n.solicitado = true
	n.avanzar(0.6,[])
	var ruta := Caminos3D.camino(s.INICIO,s.DESTINO)
	var a_medio := n.angulo
	var cerrado := not n.transitable and ruta.is_empty()
	for paso in range(hz*2):
		n.avanzar(dt,[])
		if n.angulo==0:
			break
	medir("P10 Puente a medio bajar",a_medio,"rad",a_medio>0 and cerrado and n.angulo==0 and not n.transitable)
	var previos := red.refrescos
	n.avanzar(2.0,[])
	ruta = Caminos3D.camino(s.INICIO,s.DESTINO)
	var avisos := red.refrescos-previos
	medir("P11 Actualización localizada",avisos,"casillas",avisos==3 and ruta.has(Vector2i(5,3)) and red.reconstrucciones==reconstrucciones)
	s.avanzar_enemigo(dt)
	sur.solicitado = true
	sur.avanzar(2.0,[])
	s.avanzar_enemigo(dt)
	g._t_ruta = 10.0
	var calculos := g.rutas_calculadas
	n.solicitado = false
	n.avanzar(dt,[])
	s.avanzar_enemigo(dt)
	medir("P12 Desvío inmediato",g.rutas_calculadas-calculos,"rutas",g.rutas_calculadas==calculos+1 and g._ruta.has(Vector2i(5,7)) and not g._ruta.has(Vector2i(5,3)))
	var piso_agua := false
	var ocupado := false
	var pasos := 0
	for i in range(20*hz):
		if sur.sobre(g.position) and not ocupado:
			sur.solicitado = false
			sur.avanzar(dt,[g.position])
			ocupado = sur.esperando and sur.transitable
		s.paso(dt,Vector3.ZERO,false)
		piso_agua = piso_agua or Terreno3D.es_agua(Terreno3D.celda_de(g.position))
		pasos += 1
		if s.llego:
			break
	medir("P13 Retención con ocupante",1.0 if ocupado else 0.0,"estado",ocupado)
	medir("P14 Cruce por el sur",pasos*dt,"s",s.llego and not piso_agua and not sur.transitable)
	s.reiniciar()
	n.solicitado = true
	n.avanzar(2,[])
	n.solicitado = false
	n.avanzar(dt,[Terreno3D.centro_de(Vector2i(5,3),s.nivel)])
	var espera_jugadora := n.esperando and n.transitable
	n.avanzar(2,[])
	medir("P15 Cierre al quedar libre",n.angulo,"rad",espera_jugadora and not n.transitable and Caminos3D.camino(s.INICIO,s.DESTINO).is_empty())
	previos = red.refrescos
	for ciclo in range(20):
		n.solicitado = true
		n.avanzar(2,[])
		n.solicitado = false
		n.avanzar(2,[])
	avisos = red.refrescos-previos
	medir("P16 Veinte ciclos",avisos,"avisos",avisos==120 and red.reconstrucciones==reconstrucciones and Caminos3D.camino(s.INICIO,s.DESTINO).is_empty())

extends "res://herramientas/fisica_pc2/ensayo.gd"

const Sala = preload("res://laboratorios/taller_vinculos.gd")
const Escena = preload("res://laboratorios/TallerDeVinculos.tscn")
const Banco = preload("res://objetos/mecanismos/ensamblaje_magico.gd")
var sala: Sala
var b: Banco

func reiniciar() -> void:
	sala.reiniciar()
	b = sala.banco

func esperar(s: float) -> void:
	for paso in range(ceili(s*hz)):
		await physics_frame
		sala._limites()
		b.avanzar(1.0/hz)
		sala._mecanismos(1.0/hz)

func conectar(a: int,otro: int,tipo: String) -> bool:
	b.seleccionar(a)
	b.marcar()
	b.seleccionar(otro)
	return b.unir(tipo)

func trasladar(i: int,d: Vector3) -> bool:
	if not b.seleccionar(i) or not b.agarrar():
		return false
	var hecho := b.mover(Vector3.UP) and b.mover(d)
	b.soltar()
	return hecho

func ejecutar() -> void:
	sala = Escena.instantiate()
	root.add_child(sala)
	sala.set_physics_process(false)
	b = sala.banco
	medir("A01 Inventario",b.cuerpos.size(),"piezas",b.cuerpos.size()==7 and b.red.piezas.size()==7)
	medir("A02 Masa de piedra",b.cuerpos[2].mass,"kg",is_equal_approx(b.cuerpos[2].mass,65))
	var tomada := b.agarrar()
	medir("A03 Agarre",b.mano.size(),"piezas",tomada and b.cuerpos[0].freeze and not b.seleccionar(1))
	var original := b.cuerpos[0].position
	var antes := b.energia
	var sube := b.mover(Vector3.UP*2)
	medir("A04 Ascenso",b.cuerpos[0].position.y,"m",sube and b.energia<antes and is_equal_approx(b.cuerpos[0].position.y,2.25))
	var giro := b.mover(Vector3.ZERO,Vector3.UP,PI/2)
	medir("A05 Giro Y",b.cuerpos[0].basis.x.z,"eje",giro and absf(b.cuerpos[0].basis.x.z)>0.99)
	giro = b.mover(Vector3.ZERO,Vector3.RIGHT,PI/2)
	medir("A06 Giro X",b.cuerpos[0].basis.x.y,"eje",giro and absf(b.cuerpos[0].basis.x.y)>0.99)
	giro = b.mover(Vector3.ZERO,Vector3.BACK,PI/2)
	medir("A07 Giro Z",b.cuerpos[0].basis.x.x,"eje",giro and absf(b.cuerpos[0].basis.x.x)>0.99)
	var invalido := b.mover(Vector3.DOWN*4)
	medir("A08 Suelo",b.cuerpos[0].position.y,"m",not invalido and is_equal_approx(b.cuerpos[0].position.y,2.25))
	var limite := b.mover(Vector3.LEFT*8)
	medir("A09 Limite lateral",b.cuerpos[0].position.x,"m",not limite and b.cuerpos[0].position.x==original.x)
	b.foco = b.cuerpos[0].position
	var cerca := b.coste(b.mano)
	b.foco += Vector3.RIGHT*5
	medir("A10 Coste por distancia",b.coste(b.mano),"u/s",b.coste(b.mano)>cerca)
	b.energia = 0.01
	b.avanzar(0.1)
	medir("A11 Agotamiento",b.energia,"u",b.energia==0 and b.mano.is_empty() and not b.cuerpos[0].freeze)
	b.avanzar(1.0)
	medir("A12 Recuperacion",b.energia,"u",is_equal_approx(b.energia,9))
	reiniciar()
	b.agarrar()
	var bloqueado := not b.mover(Vector3.RIGHT*4)
	medir("A13 Barrido",b.cuerpos[0].position.x,"m",bloqueado and b.cuerpos[0].position==original)
	b.mover(Vector3.UP)
	b.mover(Vector3.FORWARD)
	var vuelve := b.retornar()
	medir("A14 Retorno",b.cuerpos[0].position.distance_to(original),"m",vuelve and b.cuerpos[0].position.is_equal_approx(original))
	b.soltar()
	b.seleccionar(3)
	b.elemento(Banco.AGUA)
	b.agarrar()
	b.mover(Vector3.UP)
	medir("A15 Madera humeda",b.masa(b.mano),"kg",is_equal_approx(b.masa(b.mano),32.9) and b.red.piezas[3].humedad==0.5)
	b.elemento(Banco.HIELO)
	medir("A16 Transporte helado",b.red.piezas[3].temperatura,"C",b.red.piezas[3].helado and b.cuerpos[3].freeze)
	b.soltar()
	medir("A17 Magnetismo selectivo",b.energia,"u",not b.iman(false))
	b.seleccionar(0)
	var iman := b.iman(false)
	await esperar(0.1)
	medir("A18 Atraccion real",b.cuerpos[0].position.z,"m",iman and b.cuerpos[0].position.z>2.005)
	reiniciar()
	var unido := conectar(0,1,Banco.RIGIDA)
	medir("A19 Union",b.uniones.size(),"enlaces",unido and b.grupo(0).size()==2 and b.uniones[Vector2i(0,1)].nodo is Generic6DOFJoint3D)
	medir("A20 Centro de masa",b.centro(b.grupo(1)).x,"m",absf(b.centro(b.grupo(1)).x)<0.001)
	b.agarrar()
	medir("A21 Carga conjunta",b.masa(b.mano),"kg",is_equal_approx(b.masa(b.mano),62.4) and b.cuerpos[0].freeze)
	b.mover(Vector3.UP*2)
	b.mover(Vector3.ZERO,Vector3.UP,PI/2)
	var separacion := b.cuerpos[0].position.distance_to(b.cuerpos[1].position)
	medir("A22 Giro conjunto",separacion,"m",absf(separacion-2)<0.001 and absf(b.cuerpos[0].position.z-b.cuerpos[1].position.z)>1.99)
	# Dejar libre la posición inicial del personaje bajo la barra girada.
	b.mover(Vector3.FORWARD*2)
	b.soltar()
	await esperar(1.5)
	var error := absf(b.cuerpos[0].position.distance_to(b.cuerpos[1].position)-2)
	medir("A23 Caida solidaria",error,"m",error<0.08 and b.cuerpos[0].position.y<0.4)
	b.separar()
	medir("A24 Separacion",b.grupo(1).size(),"piezas",b.uniones.is_empty() and b.grupo(1).size()==1)
	reiniciar()
	var lejos := conectar(0,2,Banco.RIGIDA)
	medir("A25 Sin union remota",b.uniones.size(),"enlaces",not lejos and b.uniones.is_empty())
	reiniciar()
	conectar(0,1,Banco.BISAGRA)
	b.agarrar()
	b.mover(Vector3.UP*2)
	b.anclar()
	var fijo := b.cuerpos[1].position
	medir("A26 Anclaje",b.anclas.size(),"anclas",not b.agarrar() and b.cuerpos[1].freeze and b.uniones[Vector2i(0,1)].nodo is HingeJoint3D)
	await esperar(1)
	var angulo := absf(b.cuerpos[0].rotation.z)
	medir("A27 Bisagra limitada",angulo,"rad",angulo>0.08 and angulo<1.24 and b.cuerpos[1].position.distance_to(fijo)<0.01)
	reiniciar()
	conectar(0,1,Banco.RESONANCIA)
	b.seleccionar(0)
	b.elemento(Banco.RAYO)
	medir("A28 Resonancia",b.red.enlaces.size(),"enlaces",b.red.piezas[1].electrificada and b.grupo(0).size()==1)
	b.elemento(Banco.FUEGO)
	b.avanzar(0.1)
	medir("A29 Calor compartido",b.red.piezas[1].temperatura,"C",b.red.piezas[1].temperatura>20)
	b.separar()
	medir("A30 Corte electrico",b.red.enlaces.size(),"enlaces",not b.red.piezas[1].electrificada)
	for tipo in [Banco.VINCULO,Banco.INVERSION,Banco.EQUILIBRIO]:
		reiniciar()
		conectar(0,1,tipo)
		b.seleccionar(0)
		b.agarrar()
		b.mover(Vector3.UP*2 if tipo==Banco.EQUILIBRIO else Vector3.LEFT)
		await esperar(0.4)
		var pos := b.cuerpos[1].position
		if tipo==Banco.VINCULO:
			medir("A31 Vinculo",pos.x,"m",pos.x<0.95)
		elif tipo==Banco.INVERSION:
			medir("A32 Inversion",pos.x,"m",pos.x>1.05)
		else:
			medir("A33 Equilibrio",pos.y,"m",pos.y>0.3)
	reiniciar()
	trasladar(3,Vector3.RIGHT)
	await esperar(1)
	medir("A34 Apilado",b.cuerpos[3].position.y,"m",absf(b.cuerpos[3].position.y-1.5)<0.1)
	reiniciar()
	sala.tecla(KEY_B)
	sala.tecla(KEY_TAB)
	sala.tecla(KEY_J)
	sala.tecla(KEY_F)
	sala.tecla(KEY_Q)
	for i in range(8):
		sala.tecla(KEY_W)
	sala.tecla(KEY_F)
	await esperar(1)
	medir("A35 Bornes sin carga",b.cuerpos[0].position.z,"m",not sala.circuito and sala._pisa(0,Sala.ENTRADA) and sala._pisa(1,Sala.SALIDA))
	b.seleccionar(0)
	sala.tecla(KEY_4)
	await esperar(0.2)
	medir("A36 Alimentacion",sala.estable,"s",sala.circuito and not sala.abierta)
	trasladar(2,Vector3.FORWARD*4)
	await esperar(0.85)
	medir("A37 Placa",sala.carga,"kg",absf(sala.carga-65)<0.01 and not sala.abierta)
	await esperar(1.5)
	medir("A38 Apertura",sala.puerta.position.y,"m",sala.abierta and sala.puerta.position.y>2.4)
	sala.tecla(KEY_R)
	b = sala.banco
	medir("A39 Reinicio",b.energia,"u",b.uniones.is_empty() and b.anclas.is_empty() and not sala.abierta and b.energia==100)
	var pesada := b.agregar("metal",0.03,Vector3.ONE,Vector3(3,1,0))
	b.seleccionar(pesada)
	medir("A40 Sobrecarga",b.cuerpos[pesada].mass,"kg",not b.agarrar() and b.mano.is_empty() and b.cuerpos[pesada].mass>Banco.LIMITE)
	sala.free()

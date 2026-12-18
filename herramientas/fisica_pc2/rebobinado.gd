extends "res://herramientas/fisica_pc2/ensayo.gd"

const Sala = preload("res://laboratorios/taller_vinculos.gd")
const Escena = preload("res://laboratorios/TallerDeVinculos.tscn")
const Banco = preload("res://objetos/mecanismos/ensamblaje_magico.gd")
const Historia = preload("res://magia/cronica_taller.gd")
const PAR := Vector2i(0,1)
var sala: Sala
var b: Banco
var h: Historia

func inicio() -> void:
	sala.reiniciar()
	b = sala.banco
	h = sala.historia

func unir(a: int,c: int,tipo: String) -> void:
	b.seleccionar(a)
	b.marcar()
	b.seleccionar(c)
	b.unir(tipo)

func recuperar(i: int) -> void:
	h.iniciar(sala)
	h.mostrar(sala,i)
	h.finalizar(sala,true)

func juntas() -> int:
	var total := 0
	for n in b.get_children():
		if n is Joint3D:
			total += 1
	return total

func ejecutar() -> void:
	sala = Escena.instantiate()
	root.add_child(sala)
	sala.set_physics_process(false)
	inicio()
	medir("R01 Inicio",h.cuadros.size(),"muestras",h.cuadros.size()==1 and not h.activa)
	for i in range(10*hz):
		h.registrar(sala,1.0/hz)
	medir("R02 Capacidad",h.cuadros.size(),"muestras",h.cuadros.size()==8*mini(hz,60)+1)
	medir("R03 Ventana",h.cuadros[0].t,"s",is_equal_approx(h.cuadros[0].t,2.0))
	sala.tecla(KEY_BACKSPACE)
	sala._physics_process(0.5)
	medir("R04 Velocidad",h.origen-h.cursor,"s",h.activa and is_equal_approx(h.origen-h.cursor,1))
	sala.tecla(KEY_P)
	var pos := h.indice
	sala.tecla(KEY_3)
	sala._physics_process(0.1)
	medir("R05 Pausa",h.indice,"indice",h.pausa and h.indice==pos and b.red.piezas[0].temperatura<50)
	sala.tecla(KEY_COMMA)
	medir("R06 Atras",h.indice,"indice",h.indice==pos-1)
	sala.tecla(KEY_PERIOD)
	medir("R07 Adelante",h.indice,"indice",h.indice==pos)
	sala.tecla(KEY_P)
	h.avanzar(sala,10)
	medir("R08 Tope",h.indice,"indice",h.indice==0 and h.pausa)
	sala.tecla(KEY_ESCAPE)
	medir("R09 Cancelar",h.tiempo,"s",not h.activa and is_equal_approx(h.tiempo,10))
	inicio()
	unir(0,1,Banco.RIGIDA)
	h.registrar(sala,0.1)
	b.separar()
	h.registrar(sala,0.1)
	h.iniciar(sala)
	h.mostrar(sala,1)
	medir("R10 Inspeccion",juntas(),"nodos",juntas()==0 and b.grupo(0).size()==2 and b.cuerpos[1].freeze)
	sala.tecla(KEY_ENTER)
	medir("R11 Montaje",juntas(),"nodos",juntas()==1 and b.uniones[PAR].nodo is Generic6DOFJoint3D)
	medir("R12 Rama",h.cuadros.size(),"muestras",h.cuadros.size()==2 and is_equal_approx(h.tiempo,0.1))
	b.cuerpos[0].apply_central_impulse(Vector3.UP*18)
	for i in range(hz/2):
		await physics_frame
	var distancia := b.cuerpos[0].position.distance_to(b.cuerpos[1].position)
	medir("R13 Cohesion",distancia,"m",absf(distancia-2)<0.08)
	for i in range(5):
		h.iniciar(sala)
		h.mostrar(sala,0)
		h.finalizar(sala,false)
	medir("R14 Sin duplicados",juntas(),"nodos",juntas()==1 and b.red.enlaces.size()==1)
	inicio()
	unir(0,1,Banco.BISAGRA)
	b.cuerpos[1].rotation.z = PI/6
	h.registrar(sala,0.1)
	b.separar()
	recuperar(1)
	var eje: HingeJoint3D = b.uniones.get(PAR,{}).get("nodo")
	medir("R15 Bisagra",juntas(),"nodos",is_instance_valid(eje) and juntas()==1)
	var limite := eje.get_param(HingeJoint3D.PARAM_LIMIT_UPPER) if is_instance_valid(eje) else -1.0
	medir("R16 Recorrido restante",limite,"rad",is_equal_approx(limite,PI/6))
	inicio()
	unir(0,1,Banco.RIGIDA)
	b.agarrar()
	b.mover(Vector3.UP)
	b.avanzar(0.1)
	var energia := b.energia
	h.registrar(sala,0.1)
	b.soltar()
	recuperar(1)
	medir("R17 Agarre",b.mano.size(),"piezas",b.mano.size()==2 and juntas()==0 and b.cuerpos[0].position.y>1)
	medir("R18 Energia",b.energia,"u",energia<100 and is_equal_approx(energia,b.energia))
	b.soltar()
	medir("R19 Soltar",juntas(),"nodos",juntas()==1 and not b.cuerpos[0].freeze)
	b.anclar()
	h.registrar(sala,0.1)
	b.anclar()
	recuperar(2)
	medir("R20 Ancla",b.anclas.size(),"piezas",b.anclas.has(1) and b.cuerpos[1].freeze and not b.cuerpos[0].freeze)
	inicio()
	unir(0,2,Banco.VINCULO)
	unir(2,3,Banco.INVERSION)
	unir(3,4,Banco.EQUILIBRIO)
	h.registrar(sala,0.1)
	b.seleccionar(2)
	b.separar()
	recuperar(1)
	medir("R21 Mecanismos",b.uniones.size(),"enlaces",b.uniones.size()==3 and juntas()==0 and b.red.enlaces.is_empty())
	var ref: Dictionary = b.uniones.get(Vector2i(2,3),{})
	medir("R22 Referencias",b.cuerpos[2].position.x,"m",ref.get("tipo")==Banco.INVERSION and ref.get("a0")==b.cuerpos[2].position and ref.get("b0")==b.cuerpos[3].position)
	inicio()
	unir(0,3,Banco.RESONANCIA)
	unir(3,1,Banco.RESONANCIA)
	b.seleccionar(3)
	b.elemento(Banco.AGUA)
	var masa := b.cuerpos[3].mass
	b.seleccionar(0)
	b.elemento(Banco.RAYO)
	h.registrar(sala,0.1)
	b.seleccionar(3)
	b.elemento(Banco.HIELO)
	medir("R23 Corte por hielo",b.red.piezas[3].temperatura,"C",b.red.piezas[3].helado and not b.red.piezas[1].electrificada)
	h.iniciar(sala)
	h.mostrar(sala,1)
	medir("R24 Cadena",b.red.enlaces.size(),"enlaces",b.red.fuentes.has(0) and b.red.piezas[1].electrificada and not b.red.piezas[3].helado)
	h.finalizar(sala,false)
	medir("R25 Cancelar deshielo",b.red.piezas[3].temperatura,"C",b.red.piezas[3].helado and not b.red.piezas[1].electrificada)
	b.separar()
	recuperar(1)
	medir("R26 Masa mojada",b.cuerpos[3].mass,"kg",masa>28 and is_equal_approx(masa,b.cuerpos[3].mass) and b.red.enlaces.size()==2)
	b.elemento(Banco.FUEGO)
	b.avanzar(0.2)
	var calor := b.red.piezas[3].temperatura
	h.registrar(sala,0.2)
	b.avanzar(1)
	recuperar(2)
	medir("R27 Transferencia",calor,"C",calor>18 and is_equal_approx(calor,b.red.piezas[3].temperatura))
	recuperar(0)
	medir("R28 Estado inicial",b.red.fuentes.size(),"fuentes",b.red.fuentes.is_empty() and b.uniones.is_empty() and b.red.piezas[3].humedad==0 and not b.red.piezas[1].electrificada)
	inicio()
	unir(0,1,Banco.RIGIDA)
	for i in range(3):
		b.cuerpos[i].position.z = -2
	b.seleccionar(0)
	b.elemento(Banco.RAYO)
	sala._mecanismos(0.4)
	h.registrar(sala,0.4)
	sala.actor.position.z = -4.8
	sala._mecanismos(1)
	medir("R29 Salida",sala.puerta.position.y,"m",sala.victoria and sala.abierta)
	recuperar(1)
	medir("R30 Cierre",sala.puerta.position.y,"m",not sala.victoria and not sala.abierta and sala.puerta.position.y==0 and sala.actor.position.z>0)
	medir("R31 Temporizador",sala.estable,"s",sala.circuito and sala.carga>=60 and is_equal_approx(sala.estable,0.4))
	sala._mecanismos(0.61)
	medir("R32 Reactivacion",sala.puerta.position.y,"m",sala.abierta and not sala.victoria and sala.puerta.position.y>0)
	sala.free()


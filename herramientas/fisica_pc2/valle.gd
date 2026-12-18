extends "res://herramientas/fisica_pc2/ensayo.gd"

const Juego = preload("res://laboratorios/valle/partida.gd")
const Sala = preload("res://laboratorios/valle/valle.gd")
const Escena = preload("res://laboratorios/ValleDeLosElementos.tscn")
const PASOS := [0,1,2,3,4,5,3]
const RUTAS := ["Vado de hielo","Raíces","Pilar caído","Sigilo","Compuerta","Contrapeso","Combate"]
const SOLUCIONES := [[4],[1,7],[3],[1,3],[1,6],[2,5,2,5],[1,6,5]]
var b: Juego

func esperar(segundos: float) -> void:
	for i in range(ceili(segundos*hz)):
		b.avanzar(1.0/hz,Vector2.ZERO)

func secuencia(teclas: Array) -> void:
	for tecla in teclas:
		b.lanzar(tecla-1)

func ir(p: Vector2) -> bool:
	# Los trayectos usan el mismo límite de velocidad y las mismas colisiones que WASD.
	for i in range(6*hz):
		var d := p-b.pos
		if d.length()<0.005:
			return true
		var antes := b.pos
		b.avanzar(1.0/hz,(d*hz/5.2).limit_length(1))
		if b.pos.is_equal_approx(antes):
			return false
	return false

func acercarse(i: int) -> bool:
	var x := float(Juego.X[i])
	return ir(Vector2(x,b.pos.y)) and ir(Vector2(x,2.7*b.lado))

func cruzar(ruta: int) -> bool:
	var i: int = PASOS[ruta]
	var origen := b.lado
	if not acercarse(i):
		return false
	secuencia(SOLUCIONES[ruta])
	for k in range(7*hz):
		if b.abierto(i):
			break
		b.avanzar(1.0/hz,Vector2.ZERO)
	if not b.abierto(i):
		return false
	var x := float(Juego.X[i])
	return ir(Vector2(x,-5.6*origen)) and ir(Vector2(0,-5.6*origen)) and b.lado==-origen

func ejecutar() -> void:
	for i in range(7):
		b = Juego.new()
		var ida := cruzar(i)
		b.interactuar()
		medir("L%02d Ida %s" % [i+1,RUTAS[i]],b.tiempo,"s",ida and b.ruta_entrada==RUTAS[i] and b.cristal and not b.victoria)
		var otra := (i+1)%7
		var vuelta := cruzar(otra)
		b.interactuar()
		medir("L%02d Salida %s" % [i+8,RUTAS[otra]],b.tiempo,"s",vuelta and b.victoria and b.ruta_salida==RUTAS[otra] and b.rescates==0)
	b = Juego.new()
	b.interactuar()
	b.lanzar(3)
	medir("L15 Distancia",b.suelo.cuantas("helada"),"celdas",not b.cristal and not b.victoria and not b.abierto(0))
	acercarse(0)
	var cruza := ir(Vector2(b.pos.x,-3))
	medir("L16 Rio sin hielo",b.pos.y,"m",not cruza and b.lado==1 and b.pos.y>1.8)
	secuencia([4])
	ir(Vector2(b.pos.x,0))
	esperar(13)
	medir("L17 Deshielo bajo los pies",b.rescates,"rescates",b.rescates==1 and b.lado==1 and b.pos.y>2 and b.cruce==-1)
	b = Juego.new()
	acercarse(1)
	secuencia([7])
	esperar(1.2)
	medir("L18 Semilla seca",b.crecimiento,"fraccion",not b.abierto(1) and b.crecimiento==0)
	b = Juego.new()
	acercarse(2)
	secuencia([3])
	esperar(0.5)
	secuencia([1])
	esperar(5)
	medir("L19 Apagar soporte",b.soporte.quemado,"fraccion",not b.soporte.roto and b.soporte.quemado>0 and not b.abierto(2))
	secuencia([2,2])
	esperar(1)
	medir("L20 Impactos",b.caida,"fraccion",b.abierto(2) and b.soporte.causa=="impacto")
	b = Juego.new()
	acercarse(3)
	for i in range(ceili(0.65*hz)):
		b.avanzar(1.0/hz,Vector2.UP)
	medir("L21 Deteccion",b.rescates,"rescates",b.rescates==1 and b.lado==1)
	b = Juego.new()
	acercarse(3)
	secuencia([1,3])
	esperar(4.5)
	medir("L22 Vapor disipado",b.suelo.cuantas("vapor"),"celdas",not b.abierto(3))
	secuencia([5])
	medir("L23 Vigia alerta",b.retirada,"fraccion",not b.apartada)
	secuencia([1,6])
	var aturdido := b.vigia.stun_timer
	esperar(1)
	secuencia([5])
	medir("L24 Ventana de combate",aturdido,"s",aturdido>0 and not b.apartada and b.vigia.stun_timer==0)
	b = Juego.new()
	acercarse(4)
	secuencia([6])
	esperar(3)
	medir("L25 Aislante seco",b.circuito.puerta,"fraccion",not b.abierto(4))
	secuencia([1])
	esperar(4)
	var abierta := b.abierto(4)
	secuencia([6])
	esperar(4)
	medir("L26 Corte de corriente",b.circuito.puerta,"fraccion",abierta and not b.abierto(4))
	b = Juego.new()
	acercarse(5)
	secuencia([5,2,2,5,5])
	esperar(3)
	medir("L27 Una sola roca",b.cargas,"rocas",b.cargas==1 and not b.abierto(5))
	b = Juego.new()
	cruzar(0)
	b.interactuar()
	esperar(13)
	acercarse(0)
	secuencia([4])
	ir(Vector2(b.pos.x,0))
	secuencia([3])
	esperar(0.1)
	medir("L28 Rescate en retorno",b.pos.y,"m",b.cristal and b.rescates==1 and b.lado==-1 and b.pos.y< -2 and not b.victoria)
	b = Juego.new()
	var ida_sin := cruzar(0)
	var vuelta_sin := cruzar(1)
	b.interactuar()
	medir("L29 Salir sin cristal",b.tiempo,"s",ida_sin and vuelta_sin and not b.victoria and not b.cristal)
	var sala: Sala = Escena.instantiate()
	root.add_child(sala)
	sala.set_physics_process(false)
	b = sala.partida
	sala.usar(9)
	esperar(1)
	medir("L30 Pausa",b.tiempo,"s",b.pausa and b.tiempo==0)
	sala.usar(9)
	acercarse(0)
	sala.usar(3)
	medir("L31 Hielo visible",b.suelo.queda(Vector2i(0,1),"helada"),"s",b.abierto(0) and sala.mundo.puentes[0].visible)
	sala.usar(10)
	medir("L32 Reinicio",sala.partida.tiempo,"s",sala.partida.pos==Juego.SALIDA and not sala.partida.cristal and not sala.partida.abierto(0) and not sala.mundo.puentes[0].visible)
	sala.free()
	b = null

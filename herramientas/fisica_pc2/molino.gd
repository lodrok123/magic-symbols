extends "res://herramientas/fisica_pc2/ensayo.gd"

const Modelo = preload("res://objetos/mecanismos/molino_nubes.gd")
const Escena = preload("res://laboratorios/MolinoDeLasNubes.tscn")
const Sala = preload("res://laboratorios/molino_nubes.gd")
var m: Modelo

func correr(segundos: int) -> void:
	for i in range(hz*segundos):
		m.avanzar(1.0/hz)

func ejecutar() -> void:
	m = Modelo.new()
	correr(1)
	medir("N01 Sin fuente",m.carga,"u",m.carga==0)
	m.viento = true
	correr(1)
	medir("N02 Eolica",m.carga,"u",is_equal_approx(m.carga,9))
	correr(12)
	medir("N03 Capacidad",m.carga,"u",m.carga==100 and is_equal_approx(m.generado,100))
	m.puerto = 1
	m.bomba = true
	correr(1)
	medir("N04 Transporte",m.carga,"u",m.carga==100 and m.gastado==0)
	m.puerto = 2
	correr(1)
	medir("N05 Bomba",m.carga,"u",is_equal_approx(m.carga,94) and m.cuerda.pieza.humedad>0.6)
	var reparto := m.distribuir(1,0,Vector2(12,6))
	medir("N06 Ramas",reparto.x,"u",reparto.is_equal_approx(Vector2(12,6)))
	m.distribuir(1,0,Vector2(21,6))
	medir("N07 Proteccion",m.carga,"u",m.corte and is_equal_approx(m.carga,76))
	correr(1)
	medir("N08 Corte persistente",m.carga,"u",is_equal_approx(m.carga,76))
	m.corte = false
	reparto = m.distribuir(10,0,Vector2(12,6))
	medir("N09 Agotamiento",m.carga,"u",m.carga==0 and is_equal_approx(reparto.x+reparto.y,76))
	medir("N10 Balance",m.gastado,"u",is_equal_approx(m.gastado,m.generado))
	m = Modelo.new()
	m.agua = true
	correr(3)
	medir("N11 Hidraulica",m.carga,"u",m.carga>0 and m.omega>0)
	var antes := m.omega
	m.agua = false
	correr(1)
	medir("N12 Inercia",m.omega,"rad/s",m.omega>0 and m.omega<antes)
	m.freno = true
	correr(1)
	medir("N13 Freno",m.omega,"rad/s",m.omega==0)
	m = Modelo.new()
	m.agua = true
	m.embrague = true
	m.reduccion = true
	correr(1)
	medir("N14 Cerrojo",m.altura,"m",m.atasco and m.altura==0)
	m.mecha.combustible = 0
	m.reduccion = false
	correr(1)
	medir("N15 Falta de par",m.omega,"rad/s",m.atasco and m.omega==0)
	m.reduccion = true
	correr(2)
	medir("N16 Reduccion",m.salida,"rad",m.altura>0 and is_equal_approx(m.giro,-3*m.salida))
	medir("N17 Sin doble generacion",m.generado,"u",m.generado==0)
	m.bloqueo = true
	antes = m.altura
	correr(1)
	medir("N18 Bloqueo",m.altura,"m",m.atasco and m.altura==antes)
	m.bloqueo = false
	m.transmision = 1
	antes = m.salida
	correr(1)
	var correa := m.salida
	m.transmision = 2
	correr(1)
	medir("N19 Correa y cadena",m.salida,"rad",correa>antes and m.salida>correa)
	m.embrague = false
	antes = m.altura
	correr(1)
	medir("N20 Desacoplar",m.altura,"m",m.altura==antes and m.generado>0)
	antes = m.peso()
	m.lastre = true
	medir("N21 Lastre",m.peso(),"kg",is_equal_approx(m.peso()-antes,12))
	m = Modelo.new()
	m.horno = true
	correr(1)
	medir("N22 Retardo",m.mecha.exposicion,"s",not m.mecha.pieza.ardiendo and m.mecha.combustible==1)
	correr(1)
	medir("N23 Ignicion",m.mecha.combustible,"fraccion",m.mecha.pieza.ardiendo and m.mecha.combustible<1)
	m.horno = false
	correr(2)
	medir("N24 Combustible finito",m.mecha.combustible,"fraccion",m.mecha.combustible==0 and not m.mecha.pieza.ardiendo)
	medir("N25 Calor residual",m.mecha.pieza.temperatura,"C",m.mecha.pieza.temperatura>20)
	m = Modelo.new()
	var resistencia := m.resistencia_cuerda()
	m.horno = true
	correr(5)
	medir("N26 Propagacion",m.cuerda.combustible,"fraccion",m.cuerda.pieza.ardiendo and m.cuerda.combustible<1 and m.resistencia_cuerda()<resistencia)
	m.cuerda.mojar(0.55)
	medir("N27 Extincion",m.cuerda.pieza.humedad,"fraccion",not m.cuerda.pieza.ardiendo and m.cuerda.exposicion==0)
	m.cuerda.mojar(1)
	correr(1)
	var suma := m.cuerda.pieza.humedad+m.cuerda.evaporado+m.cuerda.drenado
	medir("N28 Agua",suma,"dosis",is_equal_approx(suma,1.55) and m.cuerda.evaporado>0)
	m = Modelo.new()
	m.lluvia = true
	m.horno = true
	correr(8)
	medir("N29 Lluvia",m.cuerda.combustible,"fraccion",m.cuerda.combustible==1)
	m = Modelo.new()
	m.horno = true
	correr(10)
	medir("N30 Rotura",m.cuerda.combustible,"fraccion",m.rota and m.cuerda.combustible==0 and m.altura==0)
	medir("N31 Historial",m.historial.size(),"muestras",m.historial.size()==241)
	var sala: Sala = Escena.instantiate()
	root.add_child(sala)
	sala.set_physics_process(false)
	m = sala.m
	for tecla in [KEY_H,KEY_4,KEY_A,KEY_G,KEY_E]:
		sala.tecla(tecla)
	correr(4)
	sala.tecla(KEY_H)
	correr(12)
	medir("N32 Ruta mecanica",m.altura,"m",m.victoria and m.gastado==0)
	sala.tecla(KEY_R)
	m = sala.m
	for tecla in [KEY_H,KEY_2,KEY_V]:
		sala.tecla(tecla)
	correr(4)
	sala.tecla(KEY_H)
	correr(6)
	for tecla in [KEY_T,KEY_T,KEY_M]:
		sala.tecla(tecla)
	correr(2)
	var foto := m.guardar()
	sala.tecla(KEY_BACKSPACE)
	sala.tecla(KEY_B)
	correr(1)
	medir("N33 Revision",m.altura,"m",m.altura<foto.altura and not m.bomba and m.carga>foto.carga)
	sala.tecla(KEY_ESCAPE)
	medir("N34 Cancelacion",m.carga,"u",m.guardar()==foto)
	m.revisar(-91)
	sala.tecla(KEY_ENTER)
	medir("N35 Rama",m.carga,"u",m.puerto==0 and m.gastado==0 and is_equal_approx(m.carga,m.generado) and m.historial.size()==151)
	for tecla in [KEY_T,KEY_T,KEY_M]:
		sala.tecla(tecla)
	correr(7)
	medir("N36 Ruta electrica",m.altura,"m",m.victoria and m.giro==0 and is_equal_approx(m.carga+m.gastado,m.generado))
	sala.free()


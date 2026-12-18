extends RefCounted

const Fuego = preload("res://nucleo/materiales/combustion_gradual.gd")
const PASO := 1.0/120.0
const META := 5.0
const CAPACIDAD := 100.0
const CAMPOS := ["agua","viento","freno","embrague","reduccion","transmision","bloqueo",
	"omega","giro","salida","atasco","carga","generado","gastado","puerto","motor",
	"bomba","corte","altura","lastre","horno","lluvia","victoria","rota","tic","resto"]
var agua := false
var viento := false
var freno := false
var embrague := false
var reduccion := false
var transmision := 0 # engranajes, correa, cadena
var bloqueo := false
var omega := 0.0
var giro := 0.0
var salida := 0.0
var atasco := false
var carga := 0.0
var generado := 0.0
var gastado := 0.0
var puerto := 0 # generador, en mano, receptores
var motor := false
var bomba := false
var corte := false
var altura := 0.0
var lastre := false
var horno := false
var lluvia := false
var victoria := false
var rota := false
var mecha := Fuego.new(0.45,0.65)
var cuerda := Fuego.new(1.2,0.32,"tela")
var tic := 0
var resto := 0.0
var historial: Array[Dictionary] = []
var indice := -1
var presente := {}

func _init() -> void:
	historial.append(guardar())

func guardar() -> Dictionary:
	var datos := {"mecha":mecha.guardar(),"cuerda":cuerda.guardar()}
	for campo in CAMPOS:
		datos[campo] = get(campo)
	return datos

func restaurar(datos: Dictionary) -> void:
	for campo in CAMPOS:
		set(campo,datos[campo])
	mecha.restaurar(datos.mecha)
	cuerda.restaurar(datos.cuerda)

func revisar(delta: int) -> void:
	if indice<0:
		presente = guardar()
		indice = historial.size()
	indice = clampi(indice+delta,0,historial.size())
	restaurar(presente if indice==historial.size() else historial[indice])

func terminar(aceptar: bool) -> void:
	if indice<0:
		return
	if not aceptar:
		restaurar(presente)
	elif indice<historial.size():
		historial.resize(indice+1)
	presente = {}
	indice = -1

func relacion() -> float:
	return 3.0 if reduccion else 1.0

func peso() -> float:
	return (34.0 if lastre else 22.0)+cuerda.pieza.masa()*cuerda.combustible

func resistencia_cuerda() -> float:
	var calor := maxf(0,cuerda.pieza.temperatura-80)
	return maxf(0,65.0*cuerda.combustible-calor*0.12-cuerda.pieza.humedad*4)

func distribuir(dt: float,entrada: float,demanda: Vector2) -> Vector2:
	# Un único balance por cristal. Las dos ramas reciben la misma fracción.
	if dt<=0 or not is_finite(dt) or not is_finite(entrada) or not demanda.is_finite() or demanda.x<0 or demanda.y<0:
		return Vector2.ZERO
	if puerto==0:
		var aporte := minf(CAPACIDAD-carga,minf(18,maxf(0,entrada))*dt)
		carga += aporte
		generado += aporte
	if puerto!=2 or corte:
		return Vector2.ZERO
	var total := demanda.x+demanda.y
	if total>24:
		corte = true
		return Vector2.ZERO
	if total<=0:
		return Vector2.ZERO
	var gasto := minf(carga,total*dt)
	carga -= gasto
	gastado += gasto
	return demanda*(gasto/total)

func _paso() -> void:
	var libre := mecha.combustible<=0 and cuerda.combustible>0 and not victoria and not rota
	var par := 14.0 if agua else 0.0
	if transmision==1 and embrague:
		par *= 0.8
	elif transmision==2 and embrague:
		par *= 0.95
	var resistencia := peso()/relacion() if embrague and libre else 0.0
	atasco = embrague and not victoria and (bloqueo or not libre or (agua and resistencia>=par))
	if freno or atasco or (victoria and embrague):
		omega = 0
	else:
		# Volante con rozamiento y carga reflejada al eje de entrada.
		omega = maxf(0,omega+PASO*(par-resistencia-1.6*omega)/2.0)
	giro += omega*PASO
	var avance := 0.0
	if embrague and libre:
		avance = omega*PASO/relacion()
		salida += avance*(1 if transmision!=0 else -1)
	var potencia := peso()*0.55 if motor and libre and not embrague and not bloqueo and not freno else 0.0
	var energia := distribuir(PASO,(0.0 if embrague else omega*2.4)+(9.0 if viento else 0.0),Vector2(potencia,6 if bomba else 0))
	if lluvia:
		cuerda.mojar(PASO*0.20)
	cuerda.mojar(energia.y*0.12)
	mecha.paso(PASO,155.0 if horno else 0.0)
	cuerda.paso(PASO,(80.0 if horno else 0.0)+(34.0 if mecha.pieza.ardiendo else 0.0))
	if cuerda.combustible<=0 or (altura>0 and resistencia_cuerda()<peso()):
		rota = true
	if rota:
		altura = 0
		victoria = false
	elif libre:
		altura = minf(META,altura+avance*0.65+energia.x*1.6/peso())
		victoria = altura>=META
	tic += 1

func avanzar(dt: float) -> void:
	if indice>=0 or not is_finite(dt) or dt<=0:
		return
	resto += dt
	while resto>=PASO-0.00000001:
		resto = maxf(0,resto-PASO)
		_paso()
		if tic%4==0:
			var foto := guardar()
			foto.resto = 0.0
			historial.append(foto)
			if historial.size()>241:
				historial.pop_front()


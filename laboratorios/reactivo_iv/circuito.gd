extends RefCounted
# Cantidades expresadas en medidas de la cisterna. Se conserva el agua
# incluyendo las salidas por rebose, ventilación y el circuito frío.
const Agua=preload("res://nucleo/materiales/inventario_elemental.gd")
const Capas=preload("res://nucleo/materiales/liquidos_estratificados.gd")
var tanque=Agua.new()
var mezcla=Capas.new()
var numero:int
var b:=0.
var entrada:=0.
var salida:=0.
var frio:=0.
var energia:=0.
var caudal:=0.
var cambio:=0.
var escape:=0.
var paso:=false
var piston:=false
var presion:=0.
var aceite:=0.
var llama_cuba:=false
var origen_fuego:=false
var arde:=false
var consumido:=0.
var pulso:=false
var espera:=0.
var ruta:=""
var precalentado:=false
var usado:=false
var ultima:=""
func _init(n:int):
	numero=n
	tanque.agua=4. if n==1 else 0.
	tanque.baba=0
	entrada=tanque.agua
	paso=n==4
	if n==2:mezcla.anadir("aceite",1.)
func balance()->float:
	return entrada-tanque.total()-b-frio-salida
func llenar(q:float,actual:float,limite:float)->float:
	entrada+=q
	var acepta:=minf(q,limite-actual)
	salida+=q-acepta
	return acepta
func llave():
	paso=not paso
	usado=true
	ultima="Válvula abierta" if paso else "Válvula cerrada"
func tocar(id:String,el:String)->String:
	var agua:=el=="agua"
	if not agua and el!="fuego":return "Usa un único sello de Agua o Fuego"
	match id:
		"llave":
			llave()
			return ultima
		"izq","der":
			var valor:float=tanque.agua if id=="izq" else b
			var q:=llenar(2.,valor,5.) if agua else -minf(2.,valor)
			if not agua:
				salida-=q
				escape=-q
			if id=="izq":tanque.agua+=q
			else:b+=q
			return ("Rebosa" if q<2 else "Sube el nivel") if agua else ("Evaporación" if q<0 else "Pila vacía")
		"cuba":
			if agua:
				var q:=llenar(2.,tanque.agua,4.)
				tanque.agua+=q
				if numero==2:
					mezcla.anadir("agua",q)
					if tanque.agua>=2 and aceite==0 and consumido==0:
						aceite=mezcla.extraer_superficie(1.).get("aceite",0.)
						if llama_cuba:
							origen_fuego=true
							llama_cuba=false
							encender()
							return "El aceite encendido llega a la lámpara"
						return "El aceite flota y pasa al quemador"
				if energia>0:precalentado=true
				return "Rebose" if q==0 else ("Agua sobre metal caliente" if energia>0 else "Entra agua")
			if numero==2:
				if aceite==0 and consumido==0:
					llama_cuba=true
					return "Aceite encendido · añade agua para desplazarlo"
				return "El aceite ya está en la lámpara"
			return calentar()
		"horno":
			if agua:
				var q:=llenar(2.,tanque.agua,4.)
				tanque.agua+=q
				if energia>0:precalentado=true
				return "Agua sobre cobre caliente" if energia>0 else "Agua en la camisa"
			return calentar()
		"frio":
			if agua:
				frio+=llenar(2.,frio,4.)
				return "Serpentín frío"
			var q:=minf(frio,2.)
			frio-=q
			salida+=q
			return "Se evapora el refrigerante" if q>0 else "Serpentín seco"
		"mecha":
			if agua:
				entrada+=2.
				salida+=2.
				if arde:
					escape=.65
					return "El aceite flota · el agua pasa por debajo"
				return "El agua escurre"
			return encender()
	return "Sin reacción"
func encender()->String:
	if aceite<=0:return "Falta combustible"
	arde=true
	return "Arde el aceite"
func calentar()->String:
	energia=minf(4.5,energia+2.55)
	return "Metal al rojo" if tanque.agua<=0 else "Calentando agua"
func tick(dt:float):
	pulso=false
	escape=maxf(0.,escape-dt)
	caudal=0.
	cambio=0.
	if numero==1:
		if paso:
			caudal=clampf((tanque.agua-b)*.5,-dt*1.35,dt*1.35)
			tanque.agua-=caudal
			b+=caudal
		ruta="Vasos comunicantes" if usado else "Ajuste de niveles"
		return
	if numero==2:
		if arde:
			var q:=minf(aceite,dt*.26)
			aceite-=q
			var previo:=consumido
			consumido+=q
			if previo<.45 and consumido>=.45:pulso=true
			if aceite<=0:arde=false
		ruta="Aceite encendido a flote" if origen_fuego else "Trasvase por flotación"
		return
	if energia>0:
		cambio=tanque.evaporar(minf(energia,dt*1.5))
		energia=maxf(0.,energia-cambio-dt*.032)
	presion=minf(1.,tanque.vapor/1.85)
	if not paso and presion>=1. and not piston:
		piston=true
		if numero==5:pulso=true
	if paso:
		var q:=minf(tanque.vapor,dt*1.25)
		caudal=tanque.condensar(minf(q,frio))
		frio-=caudal
		salida+=caudal
		var perdido:=q-caudal
		tanque.vapor-=perdido
		salida+=perdido
		if perdido>0:escape=.45
	elif tanque.vapor>3.5:
		salida+=tanque.vapor-3.5
		tanque.vapor=3.5
		escape=.5
	ruta="Cobre precalentado" if precalentado else "Ebullición"
func listo()->bool:
	match numero:
		1:return absf(tanque.agua-2.)<.08 and absf(b-2.)<.08
		2:return consumido>=.999
		3:return piston
		4:return tanque.condensada>=1.99
		5:return piston and tanque.condensada>=1.99
	return false
func datos()->Dictionary:
	return {"liquido":tanque.agua,"derecha":b,"vapor":tanque.vapor,"condensado":tanque.condensada,"frio":frio,"presion":presion,"valvula":paso,"piston":piston,"combustible":aceite,"salidas":salida,"balance":balance()}

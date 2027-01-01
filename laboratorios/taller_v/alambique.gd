extends RefCounted
const Capas=preload("res://nucleo/materiales/liquidos_estratificados.gd")
const Agua=preload("res://nucleo/materiales/inventario_elemental.gd")
var mezcla=Capas.new()
var circuito=Agua.new()
var frio:=0.
var calor:=0.
var recogido:=0.
var salida:=0.
var entrada:=2.
var via:=""
var goteo:=0.
var escape:=0.
func _init():
	mezcla.anadir("agua",2.)
	mezcla.anadir("aceite",1.)
	circuito.baba=0
	circuito.agua=0
func golpe(id:String,agua:bool)->String:
	if id=="serpentin":
		if agua:
			entrada+=2
			salida+=maxf(0.,frio+2.-4.)
			frio=minf(4.,frio+2.)
			return "serpentín frío"
		salida+=frio
		frio=0
		return "serpentín caliente"
	if agua:
		entrada+=2
		if mezcla.total()<4.:mezcla.anadir("agua",2.)
		else:salida+=2.
		return "el aceite flota"
	calor=3.1
	return "calor en el fondo"
func decantar()->bool:
	if recogido>0 or mezcla.cantidades.get("aceite",0.)<=0:return false
	recogido=mezcla.extraer_superficie(1.).get("aceite",0.)
	via="Decantación"
	return true
func paso(dt:float):
	goteo=0.
	escape=maxf(0.,escape-dt)
	if calor>0:
		var q:=minf(float(mezcla.cantidades.get("agua",0.)),minf(dt*.85,calor))
		mezcla.cantidades.agua-=q
		circuito.agua+=q
		circuito.evaporar(q)
		calor=maxf(0.,calor-q-dt*.17)
	if circuito.vapor>0:
		var n:=minf(dt*.76,circuito.vapor)
		goteo=circuito.condensar(minf(n,frio))
		frio-=goteo
		salida+=goteo
		var fuga:=n-goteo
		circuito.vapor-=fuga
		salida+=fuga
		if fuga>.00001:escape=.4
	if circuito.condensada>=1.99 and via=="":via="Destilación"
func balance()->float:
	return entrada-salida-frio-circuito.total()-float(mezcla.cantidades.agua)
func aceite()->float:
	return recogido+float(mezcla.cantidades.aceite)

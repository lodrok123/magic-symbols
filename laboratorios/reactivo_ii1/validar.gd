extends SceneTree
const M=preload("res://laboratorios/reactivo_ii1/materia_i.gd")
const F=preload("res://nucleo/fire_rune.tres")
const A=preload("res://nucleo/water_rune.tres")
const V=preload("res://nucleo/wind_rune.tres")
const T=preload("res://nucleo/earth_rune.tres")
var fallos:=0
func comprobar(nombre:String,bien:bool):
	print(("OK " if bien else "FALLO ")+nombre)
	if not bien:fallos+=1
func _initialize():
	for tipo in ["madera","madera húmeda","vegetal","tela","cuerda","metal","piedra","cristal","agua","hielo","barro","arena","aceite","gas"]:
		var bien=true
		for golpe in [F,A,V,T]:
			var p=M.new(tipo)
			var q=M.new(tipo)
			var antes=q.datos()
			var r=p.golpe(golpe)
			p.avanzar(.5)
			bien=bien and q.datos()==antes and r!="" and p.integridad>=0 and p.masa()>0
		comprobar(tipo+" · 4 contactos y aislamiento",bien)
	var p=M.new("madera húmeda")
	comprobar("protección por humedad",p.golpe(F)=="seca" and p.golpe(F)=="seca" and not p.base.ardiendo)
	comprobar("ignición y extinción",p.golpe(F)=="prende" and p.golpe(A)=="apaga" and not p.base.ardiendo)
	p=M.new("agua")
	p.golpe(F)
	comprobar("conversión sin crear agua",p.fluido.total()==2 and p.presion>0)
	p.golpe(V)
	comprobar("ventilación",p.presion==0)
	p=M.new("cuerda")
	p.golpe(F)
	p.avanzar(4)
	comprobar("rotura irreversible",p.golpe(A)=="agotado" and p.tension==0)
	p=M.new("hielo")
	comprobar("fusión",p.golpe(F)=="funde" and p.integridad==0)
	var a=M.new("madera",true)
	var b=M.new("metal",true)
	a.golpe(V)
	b.golpe(V)
	for i in 180:
		a.avanzar(1.0/60)
		b.avanzar(1.0/60)
	comprobar("inercia y tope",a.recorrido>=3.55 and b.recorrido<a.recorrido)
	print("FALLOS: ",fallos)
	quit(1 if fallos else 0)

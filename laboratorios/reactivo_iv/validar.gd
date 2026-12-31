extends SceneTree
const C=preload("res://laboratorios/reactivo_iv/circuito.gd")
var fallos:=0
func comprobar(si:bool,t:String):
	print(("OK " if si else "FALLO ")+t)
	if not si:fallos+=1
func pasar(m,seg:float):
	for j in roundi(seg*60):m.tick(1./60)
func _initialize():
	for n in range(1,6):
		var m=C.new(n)
		comprobar(not m.listo(),"Inicio %d"%n)
		match n:
			1:m.llave()
			2:
				m.tocar("mecha","fuego")
				comprobar(not m.arde,"Sin combustible")
				m.tocar("cuba","agua")
				m.tocar("mecha","fuego")
				m.tocar("mecha","agua")
				comprobar(m.arde,"El aceite sigue ardiendo")
			3,4,5:
				m.tocar("horno","fuego")
				pasar(m,1.)
				comprobar(m.tanque.vapor==0,"Calor seco")
				if n==4:m.tocar("frio","agua")
				m.tocar("cuba","agua")
				pasar(m,2.)
				if n==5:
					m.tocar("frio","agua")
					m.llave()
		pasar(m,6.)
		comprobar(m.listo(),"Final %d"%n)
		var bien:=true
		for j in 160:
			var ids:Array=[[],["izq","der","llave"],["cuba","mecha"],["cuba","horno","llave"],["cuba","frio","horno","llave"],["cuba","frio","llave"]][n]
			m.tocar(ids[j%ids.size()],"agua" if j%2==0 else "fuego")
			pasar(m,.35)
			bien=bien and absf(m.balance())<.001 and m.tanque.agua>=0 and m.tanque.vapor>=-.00001
		comprobar(bien,"Balance de agua %d"%n)
	var final=C.new(5)
	final.llave()
	final.tocar("cuba","agua")
	final.tocar("horno","fuego")
	pasar(final,4.)
	comprobar(not final.listo() and not final.piston and final.salida>1.99,"Purga sin enfriar")
	final.llave()
	final.tocar("cuba","agua")
	final.tocar("horno","fuego")
	pasar(final,3.)
	final.tocar("frio","agua")
	final.llave()
	pasar(final,4.)
	comprobar(final.listo() and absf(final.balance())<.001,"Recuperación sin reiniciar")
	var solo=C.new(3)
	solo.tocar("cuba","agua")
	solo.tocar("horno","vapor")
	pasar(solo,3.)
	comprobar(solo.tanque.vapor==0 and not solo.listo(),"No existe un sello de vapor")
	print("FALLOS: ",fallos)
	quit(1 if fallos else 0)

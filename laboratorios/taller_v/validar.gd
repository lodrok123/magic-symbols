extends SceneTree
const J=preload("res://laboratorios/taller_v/alambique.gd")
func _initialize():
	for fps in [30,60,120]:
		for caso in [0,1,2,3]:
			var j=J.new()
			if caso==0 and (not j.decantar() or j.decantar()):
				quit(1)
				return
			if caso>1:j.golpe("serpentin",true)
			if caso==3:
				for k in 5:
					j.golpe("serpentin",true)
					j.golpe("mezcla",true)
			j.golpe("mezcla",false)
			for i in 6*fps:
				j.paso(1./fps)
				if absf(j.balance())>.001 or absf(j.aceite()-1.)>.001:
					print("Error de balance ",j.balance()," ",caso)
					quit(1)
					return
			if (caso==1 and j.via!="") or (caso>=2 and j.via!="Destilación") or (caso==0 and j.via!="Decantación"):
				print("Ruta inesperada ",caso,j.via)
				quit(1)
				return
	print("OK 12 casos de conservación, decantación y condensación")
	quit(0)

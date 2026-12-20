extends "res://laboratorios/vestido_santuario.gd"
# El borde sur representa las dos caras de la misma boca.
const RELIEVE_BOCA := preload("res://laboratorios/relieve_pasaje.gd")
func crear(exterior:bool) -> void:
	var x := 30 if exterior else 76
	var z := 89 if exterior else 8
	_grupo()
	for lado in [-1,1]:
		var px:float=x+lado*1.04
		var viejo := 1 if lado<0 else 0
		_pieza("columna_agrietada",px,z+.02,1.28,2.52+viejo*.59,1.14,9*lado)
		_pieza("musgo_colgante",px,z-.18,1.38,.96,.78,180.,1.43+viejo*.58)
		_pieza("muro_ruina",px+.69*lado,z+.17,2.16,1.27,1.07,8*lado)
		_pieza("raices_musgo",px+.32*lado,z-.31,2.03,.61,1.42,lado*36.)
		_pieza("roca_est_musgo_2",px+lado*1.22,z+.07,2.76,1.78,2.42,33*lado)
		_pieza("helechos_cueva",px-.17*lado,z-.35,1.36,.68,1.21,28*lado)
		_pieza("helecho_ancho",px+.72*lado,z-.48,1.64,.92,1.46,37*lado)
		_pieza("planta_hojas",px+.54*lado,z-.69,.84,.48,.81,62*lado)
		# Sólo derrubios bajos en los márgenes de las casillas abiertas.
		for j in 3:
			var trozo := RELIEVE_BOCA.new()
			actual.add_child(trozo)
			var c := Vector2i(x+lado,z-1-j)
			trozo.position=Terreno3D.centro_de(c,Terreno3D.alto_suelo)
			trozo.position.x += lado*(.31+j*.49)
			trozo.rotation.y=deg_to_rad(-lado*68.+j*13.)
			trozo.ribera(316+j+lado*7,.83)
	if exterior:
		var piso := RELIEVE_BOCA.new()
		actual.add_child(piso)
		var camino := {}
		for centro in [[30,89],[30,88],[30,87],[30,86],[30,85],[30,84],[31,84],[31,83],[31,82]]:
			camino[Vector2i(centro[0],centro[1])]=true
		piso.calzada(camino)
		_foco(30,89,2.7,"83bfce",5.45,1.74)
		_foco(31,83,3.8,"ffe4ac",6.13,1.18)
	else:
		_pieza("helechos_cueva",73.14,6.35,1.64,.81,1.72,-43.)
		_pieza("raices_musgo",73.22,5.83,2.4,.4,1.26,26.)
		_pieza("helecho_ancho",75.32,5.38,1.51,.71,1.24,9.)
		_foco(73,8,2.85,"9bd9dd",6.4,1.8)
		_foco(76,6,3.65,"caefd4",8.6,3.4)
		_foco(76,8,3.26,"fff1bb",7.4,5.1)


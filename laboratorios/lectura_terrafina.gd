extends Node3D
# Realce exclusivamente visual. Los únicos eventos de entrada son el estado
# de los objetos de la sala y los bloqueos publicados por el nivel.
var pz
var focos := []
var vanos := []
var marcas := []
# 21/12: sin el relé (cats5) ni el cristal (cats12), quitados del mapa por Pablo. Los BRASEROS primeros de la lista son braseros; el último, la placa.
const OBJ := ["cats9_luz_a","cats9_luz_b","cats2_placa"]
const BRASEROS := 2
const PUERTAS := [Vector2i(19,41),Vector2i(49,25)]
const RASTROS := [
	[Vector2i(10,39),Vector2i(10,41),Vector2i(13,41),Vector2i(19,41)],
	[Vector2i(47,25),Vector2i(49,25)]
]
func foco(c:Vector2i,h:float,radio:float,color:String,energia:float) -> OmniLight3D:
	var l := OmniLight3D.new()
	add_child(l)
	l.position = Terreno3D.centro_de(c,Terreno3D.alto_suelo+h)
	l.light_color = Color(color)
	l.light_specular = .1
	l.omni_range = radio
	l.light_energy = energia
	l.shadow_enabled = false
	return l

func montar(p) -> void:
	pz=p
	for i in OBJ.size():
		var objeto = pz.nodo(OBJ[i])
		var c:Vector2i = pz.pieza(OBJ[i]).celda
		var l := foco(c,1.77,3.0,"ffda9d",1.25)
		focos.append([objeto,l])
		if i<BRASEROS:
			# Cercos de bronce mate incrustadas en la base. Cada uno recoge el rojo de la llama de este brasero.
			var anillo := MeshInstance3D.new()
			var aro := TorusMesh.new()
			aro.inner_radius = .79
			aro.outer_radius = .885
			aro.rings=18
			aro.ring_segments=6
			anillo.mesh=aro
			add_child(anillo)
			anillo.position=Terreno3D.centro_de(c,Terreno3D.alto_suelo+.051)
			var mat := StandardMaterial3D.new()
			mat.albedo_color=Color("957853")
			mat.roughness=.76
			mat.emission_enabled=true
			mat.emission=Color("ff7824")
			mat.emission_energy_multiplier=0.
			anillo.material_override=mat
			marcas.append(mat)
	for c in [Vector2i(10,41),Vector2i(10,43)]:
		foco(c,1.85,3.38,"ffda9d",1.26)
	for i in PUERTAS.size():
		var luz := foco(PUERTAS[i],1.6,4.7,"ffdf99",0.)
		var puntos:Array=RASTROS[i]
		var ruta := Curve3D.new()
		for c in puntos:
			ruta.add_point(Terreno3D.centro_de(c,Terreno3D.alto_suelo+1.03))
		var guia := foco(PUERTAS[i],1.,2.83,"ffbb58",0.)
		vanos.append([luz,guia,ruta,not Terreno3D.bloqueada(PUERTAS[i]),-1.])

func actualizar(dt:float) -> void:
	for i in focos.size():
		var obj = focos[i][0]
		var luz:OmniLight3D=focos[i][1]
		var encendido:bool = obj.is_lit if i<BRASEROS else obj.activo
		luz.light_color = Color("ff9c45" if i<BRASEROS else "ffda7d") if encendido else Color("ffe1b4")
		var brillo := 3.25 if encendido else (1.15 if i<BRASEROS else 1.95)
		luz.light_energy=move_toward(luz.light_energy,brillo,dt*11.)
		if i<BRASEROS:
			marcas[i].emission_energy_multiplier = 1.62 if encendido else .0
	for i in PUERTAS.size():
		var v:Array=vanos[i]
		var libre := not Terreno3D.bloqueada(PUERTAS[i])
		if libre!=v[3]:
			v[3]=libre
			v[4]=0. if libre else -1.
		if v[4]>=0.:
			var ruta:Curve3D=v[2]
			var t:float=v[4]
			var duracion:=clampf(ruta.get_baked_length()/7.,1.2,5.6)
			var f:=clampf(t/duracion,0.,1.)
			v[1].position=ruta.sample_baked(ruta.get_baked_length()*f)
			v[1].light_energy=3.1*(1.-smoothstep(.88,1.,f))
			v[0].light_energy=2.1*(1.-smoothstep(.55,2.0,t))+2.7*smoothstep(.84,1.,f)
			v[4]+=dt
			if t>duracion+1.6:
				v[4]=-1.
				v[0].light_energy=0.
				v[1].light_energy=0.
		else:
			v[0].light_energy=0.
			v[1].light_energy=0.


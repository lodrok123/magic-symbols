extends Node3D
## Enseres sin física ni lógica de recogida. Coordenadas locales de cada estancia.
const BASTIDOR = preload("res://arte/lostcave/piezas/lost_toolshelf.tscn")
const CAJA = preload("res://arte/lostcave/piezas/lost_toolbox.tscn")
const SACO = preload("res://arte/lostcave/piezas/lost_bag_d.tscn")
const BOLSA = preload("res://arte/lostcave/piezas/lost_bag_f.tscn")
const TOMO = preload("res://arte/lostcave/piezas/lost_book_d.tscn")
const LIBRO = preload("res://arte/lostcave/piezas/lost_book_g.tscn")
const TARRO = preload("res://arte/lostcave/piezas/lost_bottle_b.tscn")
const VERDE = preload("res://arte/lostcave/piezas/lost_bottle_d.tscn")
const AMBAR = preload("res://arte/lostcave/piezas/lost_bottle_f.tscn")
const TABURETE = preload("res://arte/piezas/prov_stool.tscn")
const BANCO = preload("res://arte/piezas/prov_bench.tscn")
const ANFORA = preload("res://arte/piezas/prov_jar_01.tscn")
const TRIGO = preload("res://arte/pure_nature/piezas/pn_meadows_wheat.tscn")
const CALDERA = preload("res://arte/meshy/blender_interacciones/caldera_abollada.glb")

# Los paquetes combinan mallas, luces y cuerpos. Conservamos solo las superficies visibles.
func _poner(escena: PackedScene, pie: Vector3, ancho: float, giro := 0.0) -> float:
	var origen := escena.instantiate() as Node3D
	var grupo := Node3D.new()
	grupo.name = escena.resource_path.get_file().get_basename()
	add_child(grupo, true)
	var caja := AABB()
	var partes := origen.find_children("*", "MeshInstance3D", true, false)
	if origen is MeshInstance3D:
		partes.push_front(origen)
	for nodo in partes:
		var fuente := nodo as MeshInstance3D
		if not fuente.mesh or not fuente.visible:
			continue
		var m := MeshInstance3D.new()
		m.mesh = fuente.mesh
		m.material_override = fuente.material_override
		for i in fuente.get_surface_override_material_count():
			m.set_surface_override_material(i, fuente.get_surface_override_material(i))
		var t := fuente.transform
		var padre := fuente.get_parent()
		while padre is Node3D:
			t = padre.transform * t
			padre = padre.get_parent()
		grupo.add_child(m)
		m.transform = t
		var limites := t * m.get_aabb()
		caja = limites if grupo.get_child_count() == 1 else caja.merge(limites)
	origen.free()
	var factor := ancho / maxf(caja.size.x, caja.size.z)
	grupo.rotation.y = giro
	grupo.scale = Vector3.ONE * factor
	var centro := caja.get_center()
	grupo.position = pie - grupo.basis * Vector3(centro.x, caja.position.y, centro.z)
	return caja.size.y * factor

func _libros(p: Vector3, cuantos: int, giro: float) -> void:
	for i in cuantos:
		p.y += _poner(TOMO if i % 2 else LIBRO, p, .39 - .025*i, giro + .19*i)

func _grano(p: Vector3, lado: float) -> void:
	_poner(SACO, p, .53, .42)
	_poner(SACO, p + Vector3(.43*lado,0,.15), .39, -.54)
	_poner(TRIGO, p + Vector3(-.25*lado,0,.05), .58, .34)

static func montar(arte: Node3D, id: int) -> void:
	var enseres := new()
	enseres.name = "Enseres"
	arte.add_child(enseres)
	enseres._vestir(arte, id)

func _vestir(arte, id: int) -> void:
	match id:
		0: # Iria. Hogar y molienda
			_poner(CALDERA, Vector3(-1.68,.706,-2.75), .72, -.12)
			_grano(Vector3(1.09,.333,-4.04), -.99)
			_poner(ANFORA, Vector3(-3.55,.333,-2.14), .34, .6)
			var mesa: Vector3 = arte._altura("Muebles/MesaPan")
			arte.sala.get_node("Muebles/Cesto").hide()
			_oficio(HOGAZAS,mesa+Vector3(.281,-.018,.038),.542,-.07)
			_oficio(AMASADO,mesa+Vector3(-.275,-.02,.024),.525,.04)
			arte._luz(mesa+Vector3(.35,1.03,.22),"ffe2b3",.34,1.84)
		1: # Brais. Forraje en la cerca y la reserva del fondo
			_grano(Vector3(-1.26,.333,-4.03), -1)
			for i in 3:
				_poner(TRIGO, Vector3(-3.11+i*.37,.019,.58), .42-.05*(i%2), i*.9)
			_oficio(HENIL,Vector3(-3.976,.197,1.48),1.34,1.21)
			_oficio(ORDENO,Vector3(-1.765,.023,.765),.477,-.36)
			arte._luz(Vector3(-3.35,1.77,1.75),"ffe3b2",.89,2.77)
			_poner(TRIGO, Vector3(3.21,.37,-1.77), .63, -.8)
			_poner(SACO, Vector3(3.83,.333,-1.73), .47, .6)
		2: # Sabela. Tintes junto al telar
			_oficio(RUECA,Vector3(1.705,.333,-2.015),.944,-.16)
			_oficio(LANAS,Vector3(.819,.333,-2.786),.681,.27)
			arte._luz(Vector3(1.38,1.77,-2.49),"ffdfbe",.61,2.34)
			var banco := Vector3(1.31,.333,-3.73)
			banco.y += _poner(BANCO, banco, 1.53, -.34)
			for i in 3:
				_poner([VERDE, AMBAR, TARRO][i], banco+Vector3.RIGHT.rotated(Vector3.UP,-.34)*(.29*i-.5), [.17,.19,.24][i])
			_poner(TABURETE, Vector3(3.71,.333,-1.37), .53, -.42)
			_poner(ANFORA, Vector3(2.42,.333,-3.34), .32)
			_poner(TARRO, Vector3(2.11,.333,-3.17), .26)
		3: # Tienda. El remolino de síntesis queda despejado
			var mesa: Vector3 = arte._altura("Sintesis/MesaSintesis")
			_poner(VERDE, mesa+Vector3(.44,0,-.17), .17)
			_poner(TARRO, mesa+Vector3(-.41,0,.12), .22)
			var caja: Vector3 = arte._altura("Mostrador/Mostrador")
			_poner(TARRO, caja+Vector3(-.63,0,.06), .26)
			_poner(VERDE, caja+Vector3(-.33,0,-.04), .19)
			_poner(AMBAR, caja+Vector3(-.1,0,.04), .16)
			_botica(arte)
			_grano(Vector3(-3.95,.016,-.71), 1)
			_poner(ANFORA, Vector3(3.91,.016,-.63), .37, -.5)
			_poner(ANFORA, Vector3(3.5,.016,-.64), .26, .8)
		4: # Gremio. Zona de reparación detrás del armero
			_gremio(arte)
			_poner(BASTIDOR, Vector3(.91,.333,-3.79), 1.72, -.14)
			_poner(CAJA, Vector3(2.52,.333,-2.94), .8, -.49)
			_poner(SACO, Vector3(2.07,.333,-3.43), .52)
			_poner(BOLSA, Vector3(2.11,.333,-2.58), .31)
		5:
			_aula(arte)
			_libros(arte._altura("Muebles/MesaLectura")+Vector3(.65,0,-.08), 3, -.35)
			_libros(arte._altura("Muebles/MesaLectura3")+Vector3(-.62,0,.05), 2, .22)
			_poner(TABURETE, Vector3(-3.48,.03,-4.42), .53, .27)
		6:
			_herbario(arte)
			for i in [1,3,4]:
				var suf := "" if i == 1 else str(i)
				var pupitre: Vector3 = arte._altura("Muebles/Puesto%d/Pupitre%s" % [i,suf])
				_libros(pupitre+Vector3(.19,0,-.09), 1+i%3, -.4)
		7:
			_libros(arte._altura("Muebles/MesaLectura")+Vector3(-.51,0,-.12), 4, -.28)
			_archivo(arte)
		8: # Celdas. Ajuar junto a las cabeceras, lejos de la cama de descanso
			_ajuar(arte)
			_poner(SACO, Vector3(3.64,.03,-4.71), .56, .34)
			_poner(TABURETE, Vector3(4.21,.03,-4.62), .48)
		9:
			_maestre(arte)

const LILA = preload("res://arte/piezas/sumicio/flor_lila.tscn")
const CREMA = preload("res://arte/piezas/sumicio/flor_crema.tscn")
const BRONCE = "c48c42"
const ROBLE = "9c6036"
const OSCURO = "593825"

# Mallas de las láminas de Meshy, con origen en la base y frente hacia +Z.
const HOGAZAS = preload("res://arte/meshy/piezas/sumicio_oficios_hogazas.res")
const AMASADO = preload("res://arte/meshy/piezas/sumicio_oficios_amasado.res")
const ORDENO = preload("res://arte/meshy/piezas/sumicio_oficios_ordeno.res")
const HENIL = preload("res://arte/meshy/piezas/sumicio_oficios_henil.res")
const RUECA = preload("res://arte/meshy/piezas/sumicio_oficios_rueca.res")
const LANAS = preload("res://arte/meshy/piezas/sumicio_oficios_lanas.res")
const BOTICA = preload("res://arte/meshy/piezas/sumicio_oficios_botica.res")
const MORTERO = preload("res://arte/meshy/piezas/sumicio_oficios_mortero.res")
const BALANZA = preload("res://arte/meshy/piezas/sumicio_oficios_balanza.res")
const MUESTRARIO = preload("res://arte/meshy/piezas/sumicio_oficios_muestrario.res")

func _oficio(malla: Mesh, pie: Vector3, ancho: float, giro := 0.0) -> MeshInstance3D:
	var pieza := MeshInstance3D.new()
	pieza.mesh = malla
	pieza.name = malla.resource_path.get_file().get_basename().trim_prefix("sumicio_oficios_")
	add_child(pieza,true)
	pieza.position = pie
	pieza.rotation.y = giro
	pieza.scale = Vector3.ONE * ancho / malla.get_aabb().size.x
	return pieza

func _botica(a) -> void:
	# Los laterales siguen el muro. Las cotas de los dos estantes son locales al GLB.
	for i in 3:
		var angulo := .555 - .22*i
		var mueble := _oficio(BOTICA,Vector3(-4.28*sin(angulo),.333,-4.28*cos(angulo)),.85,angulo)
		mueble.scale = Vector3(mueble.scale.x,3.54,2.52)
		for j in 2:
			for k in 3:
				var tipo := (k+i+2*j)%3
				var p := mueble.transform * Vector3((k-1)*.067,[.279,.402][j],.037)
				_poner([TARRO,VERDE,AMBAR][tipo],p,[.18,.124,.114][tipo],angulo)
		if i != 1:
			_poner(TARRO,mueble.transform*Vector3(0,.549,0),.32,angulo)
	a._luz(Vector3(-1.23,1.71,-2.61),"ffe0a2",1.24,2.68)

	var mesa: Vector3 = a._altura("Mostrador/Mostrador")
	# Paño de lino con orillo que cae por la cara de atención.
	var malla := a.sala.get_node("Mostrador/Mostrador") as MeshInstance3D
	var limites: AABB = (a.sala.global_transform.affine_inverse()*malla.global_transform)*malla.get_aabb()
	var fondo := limites.size.z
	for x in [0.,-.232,.232]:
		var color := "6c9c72" if x == 0 else "efc780"
		var w := .53 if x == 0 else .024
		var borde := .012 if x == 0 else .02
		a._caja(mesa+Vector3(-.395+x,borde,0),Vector3(w,.014,fondo+.04),color,a.LINO)
		a._caja(mesa+Vector3(-.395+x,-.244,fondo*.5+borde),Vector3(w,.519,.012),color,a.LINO)
	_oficio(MORTERO,mesa+Vector3(.252,0,-.139),.401,.12)
	for lado in [-1,1]:
		var maceta: Vector3 = Vector3(lado*3.42,.025,2.38)
		a._barro(maceta,.61,"638064" if lado<0 else "ac7347")
		_poner(CREMA if lado<0 else LILA,maceta+Vector3.UP*.47,.88)
		a._luz(maceta+Vector3(-lado*.48,1.22,-.12),"ffd999",.66,1.62)
	a._luz(mesa+Vector3(0,1.14,.36),"ffe6ae",.86,2.3)

func _gremio(a) -> void:
	# La caja y el tablero originales determinan tanto el contacto como la interacción.
	var mesa: Vector3 = a._altura("Obrador/Pieza3")
	var base := a.sala.get_node("Obrador/Pieza") as MeshInstance3D
	base.material_override = a._mat("885131",a.VETA)
	for j in 6:
		a._caja(mesa+Vector3((j-2.5)*.216,-.44,.311),Vector3(.208,.661,.037),"aa6135" if j%2 else "92532f",a.VETA)
	a._luz(mesa+Vector3(.23,-.27,.99),"ffd293",.78,1.64)
	a.sala.get_node("Obrador/Pieza3").material_override = a._mat(ROBLE,a.VETA)
	for i in range(4,8):
		a.sala.get_node("Obrador/Pieza"+str(i)).hide()
	a._caja(mesa+Vector3.UP*.012,Vector3(1.37,.019,.69),"295842",a.LINO)
	for lado in [-1,1]:
		a._caja(mesa+Vector3(.66*lado,.025,0),Vector3(.022,.008,.68),BRONCE)
		a._caja(mesa+Vector3(.74*lado,-.44,.307),Vector3(.119,.72,.069),ROBLE,a.VETA)
		a._bola(mesa+Vector3(.74*lado,-.22,.348),Vector3.ONE*.064,BRONCE)
	_oficio(BALANZA,mesa+Vector3(.444,.024,.116),.847,.085)
	# El paño llegó inclinado en ambos ejes. Apoyar la cara inferior, sin aplanar las joyas.
	var paño := _oficio(MUESTRARIO,mesa+Vector3(-.351,.024,-.063),.659)
	paño.rotation = Vector3(-.473,.115,.126)
	var bajo := INF
	for v in MUESTRARIO.get_faces():
		bajo = minf(bajo,(paño.basis*v).y)
	paño.position.y -= bajo+.009

	# Anaquel de mercancía, con fardos atados y rollos de paño.
	var pie := Vector3(-1.56,.333,-4.02)
	for lado in [-1,1]:
		a._caja(pie+Vector3(1.02*lado,1,0),Vector3(.136,2,.58),OSCURO,a.VETA)
	for i in 3:
		var tabla := pie+Vector3.UP*(.235+.78*i)
		a._caja(tabla,Vector3(2.24,.104,.64),ROBLE,a.VETA)
		for j in 2:
			var bulto := tabla+Vector3((j-.5)*.93,.294,0)
			if i==2 and j==1:
				_poner(SACO,tabla+Vector3(.29,.052,0),.48)
				_poner(BOLSA,tabla+Vector3(.73,.052,.11),.33)
				continue
			a._caja(bulto,Vector3(.849,.48,.544),["82492e","61513e","92493a","466054","99643b"][2*i+j],a.LINO)
			for k in [-1,1]:
				a._caja(bulto+Vector3(k*.234,0,0),Vector3(.061,.5,.56), "c79151" if i==1 else OSCURO,a.VETA)
			a._caja(bulto,Vector3(.858,.032,.563),"cda064")
	a._luz(pie+Vector3(.43,1.94,1.01),"ffbd7e",1.18,2.5)
	var panel := a.sala.get_node("Armero/Pieza") as MeshInstance3D
	panel.material_override = a._mat(OSCURO,a.VETA)
	for lado in [-1,1]:
		a._caja(Vector3(.85+.7*lado,1.27,-2.92),Vector3(.115,1.25,.17),ROBLE,a.VETA)
	for y in [.85,1.7]:
		a._caja(Vector3(.85,y,-2.91),Vector3(1.64,.095,.17),ROBLE,a.VETA)
	a._luz(Vector3(.91,2.09,-2.31),"ffd89e",.94,1.82)

# Escuela de la Torre Verde. Atrezo sin colisiones ni emisión de objetos de misión.
const PIZARRA = preload("res://arte/meshy/piezas/sumicio_oficios_pizarra.res")
const GLOBO = preload("res://arte/meshy/piezas/sumicio_oficios_globo.res")
const TABLILLAS = preload("res://arte/meshy/piezas/sumicio_oficios_tablillas.res")
const TINTEROS = preload("res://arte/meshy/piezas/sumicio_oficios_tinteros.res")
const PRENSA = preload("res://arte/meshy/piezas/sumicio_oficios_prensa.res")
const CUADERNO = preload("res://arte/meshy/piezas/sumicio_oficios_cuaderno.res")
const PERCHERO = preload("res://arte/meshy/piezas/sumicio_oficios_perchero.res")
const MORRAL = preload("res://arte/meshy/piezas/sumicio_oficios_morral.res")
const MESILLA = preload("res://arte/meshy/piezas/sumicio_oficios_mesilla.res")

func _aula(a) -> void:
	var pizarra := _oficio(PIZARRA,Vector3(3.64,.032,-4.73),1.78,-.31)
	_leccion(a,pizarra)
	var lateral: Vector3 = a._altura("Muebles/MesaLectura2")
	_oficio(GLOBO,lateral+Vector3(.05,-.065,-.54),.68,.55)
	var mesa: Vector3 = a._altura("Muebles/MesaLectura3")
	_oficio(TABLILLAS,mesa+Vector3(.19,-.069,-.09),.94,-.08)
	a._luz(Vector3(3.31,2.13,-3.15),"ffe2b7",1.24,2.95)
	a._luz(lateral+Vector3(.52,1.19,-.32),"ffdea6",.41,2.18)

func _herbario(a) -> void:
	# Banco suspendido al fondo, bajo los ramos. El atril central sigue siendo accesible.
	var p := Vector3(-3.88,.925,-4.99)
	for lado in [-1,1]:
		var ancla := p+Vector3(lado*.87,-.08,-.41)
		a._palo(ancla+Vector3.DOWN*.61,ancla+Vector3.BACK*.69,.065,ROBLE,a.VETA)
		a._caja(ancla+Vector3(0,-.22,.01),Vector3(.135,.74,.15),OSCURO,a.VETA)
	a._caja(p+Vector3(-1.04,-.48,.29),Vector3(.118,.91,.118),ROBLE,a.VETA)
	a._caja(p+Vector3(1.04,-.48,.29),Vector3(.118,.91,.118),ROBLE,a.VETA)
	a._caja(p-Vector3.UP*.075,Vector3(2.36,.15,.93),ROBLE,a.VETA)
	a._caja(p+Vector3(0,-.135,.454),Vector3(2.37,.057,.056),OSCURO,a.VETA)
	_oficio(PRENSA,p+Vector3(-.72,0,.02),.71,.05)
	_oficio(CUADERNO,p+Vector3(.084,.003,.052),.692,-.08)
	_oficio(TINTEROS,p+Vector3(.812,0,-.092),.554,-.095)
	a._luz(p+Vector3(.22,1.27,.91),"ffe2b3",1.32,2.74)

func _ajuar(a) -> void:
	# La cara sur del tabique mira hacia el hueco de la torre.
	var pared := a.sala.get_node("Tabiques/Tabique") as MeshInstance3D
	var caja: AABB = (a.sala.global_transform.affine_inverse()*pared.global_transform)*pared.get_aabb()
	var perchero := _oficio(PERCHERO,Vector3(caja.get_center().x+.26,.33,caja.end.z+.135),1.31)
	perchero.scale.z *= .49
	_oficio(MORRAL,Vector3(caja.get_center().x-.593,.034,caja.end.z+.234),.564,.25)
	_oficio(MESILLA,Vector3(-.51,.031,-4.72),.79,-.08)
	_oficio(MESILLA,Vector3(-3.68,.031,4.59),.68,.23)
	a._luz(Vector3(-2.87,1.92,-.27),"ffdda7",1.41,2.37)
	a._luz(Vector3(-.62,1.63,-4.14),"ffcf89",.92,1.89)

# Los trazos de nucleo/trazos_rectos.gd se leen de frente, sin emisión.
func _leccion(a,soporte: MeshInstance3D) -> void:
	var marco := Transform3D(Basis(Vector3.RIGHT,-.323),Vector3(.001,.172,.0005))
	var fondo := BoxMesh.new()
	fondo.size = Vector3(.211,.13,.004)
	var panel := MeshInstance3D.new()
	panel.mesh = fondo
	panel.material_override = a._mat("263e3a")
	soporte.add_child(panel)
	panel.transform = marco
	var trazos := [
		[Vector2(15,23),Vector2(-15,0),Vector2(15,-23)],
		[Vector2(-12,-23),Vector2(-12,23),Vector2(15,0)],
		[Vector2(-19,-23),Vector2(-19,23),Vector2(0,2),Vector2(19,23),Vector2(19,-23)]]
	for i in 3:
		var tiza: Material = a._mat(["f3af7e","87cee5","f3d996"][i])
		var trazo: Array = trazos[i]
		for k in range(1,trazo.size()):
			var inicio: Vector2 = trazo[k-1]
			var fin: Vector2 = trazo[k]
			var centro := (inicio+fin)*.0005
			var linea := BoxMesh.new()
			linea.size = Vector3(inicio.distance_to(fin)*.001+.004,.006,.001)
			var m := MeshInstance3D.new()
			m.mesh = linea
			m.material_override = tiza
			panel.add_child(m)
			m.position = Vector3(centro.x+.065*(i-1),centro.y,.0026)
			m.rotation.z = (fin-inicio).angle()

# Modelos de las láminas 02 y 04 de Torre Verde.
const ESCALERILLA = preload("res://arte/meshy/piezas/sumicio_oficios_escalerilla.res")
const CARTOGRAFIA = preload("res://arte/meshy/piezas/sumicio_oficios_cartografia.res")
const VESTIGIOS = preload("res://arte/meshy/piezas/sumicio_oficios_vestigios.res")
const ESCRITORIO_CURVO = preload("res://arte/meshy/piezas/sumicio_oficios_escritorio_curvo.res")
const ARMILAR = preload("res://arte/meshy/piezas/sumicio_oficios_armilar.res")
const CORRECCIONES = preload("res://arte/meshy/piezas/sumicio_oficios_correcciones.res")

func _mate(pieza: MeshInstance3D, tono: Color) -> void:
	var material := pieza.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	material.albedo_color = tono
	material.roughness = .96
	pieza.material_override = material

func _mueble(malla: Mesh, pie: Vector3, ancho: float, giro: float) -> void:
	var pieza := _oficio(malla,pie,ancho,giro)
	if malla == CARTOGRAFIA:
		_mate(pieza,Color("c4cbd2"))
	# Medir los tres muebles de suelo con el mismo sistema que los anaqueles.
	var planta := get_parent().get_parent()
	var torre := planta.get_parent().get_parent()
	torre._solido_de(pieza,planta)

func _archivo(a) -> void:
	_mueble(ESCALERILLA,Vector3(-3.76,.031,-4.925),.701,.12)
	_mueble(VESTIGIOS,Vector3(-4.83,.031,-4.42),1.04,.36)
	_mueble(CARTOGRAFIA,Vector3(4.05,.031,-4.32),1.46,-.39)
	a._luz(Vector3(3.75,2.1,-3.18),"ffe6ba",.54,2.79)
	a._luz(Vector3(-4.26,2.07,-3.38),"ffcf97",.78,2.67)
	# El archivo interactivo está al sur. Repetir el verde del aula junto a su puerta.
	var armario := a.sala.get_node("Estanteria/ArmarioMapas") as Node3D
	var frente: Vector3 = a.sala.to_local(armario.global_position)+Vector3(-.84,-.81,0)
	a._alfombra(frente,1.04,1.74,"365e50")
	a._luz(frente+Vector3.UP*1.63,"ffe2a3",.89,2.43)

func _maestre(a) -> void:
	# La visita resuelve la interacción por ruta. Mantener el ancla y el cuerpo originales.
	var original := a.sala.get_node("Muebles/Escritorio") as MeshInstance3D
	original.mesh = null # Conserva el ancla, sus hijos y el cuerpo de interacción.
	for hijo in original.get_children():
		if hijo is MeshInstance3D and absf(a.sala.to_local(hijo.global_position).x)<1.32:
			hijo.hide()
	for ruta in ["Vestido/libro_castano","Vestido/pergamino","Atrezo/book_a"]:
		if a.sala.has_node(ruta):
			a.sala.get_node(ruta).hide()
	var pie: Vector3 = a.sala.to_local(original.global_position)
	var mesa := _oficio(ESCRITORIO_CURVO,pie,2.446)
	_mate(mesa,Color("c0bec3"))
	var superficie := pie+Vector3.UP*(mesa.mesh.get_aabb().size.y*mesa.scale.y)
	_mate(_oficio(ARMILAR,superficie+Vector3(-.81,0,.033),.655,-.14),Color("c3cddb"))
	_mate(_oficio(CORRECCIONES,superficie+Vector3(.485,0,.217),.77,.13),Color("939da4"))
	_libros(superficie+Vector3(.95,0,-.164),3,-.24)
	_poner(VERDE,superficie+Vector3(-.41,0,.095),.16)
	a._luz(superficie+Vector3(-.73,.88,.58),"bde1f3",.45,1.62)


extends RefCounted
const Roble:=preload("res://escenas/roble_sumicio.gd")
## Modelos del taller de Monte Sumicio, con el origen en el pie y frente +Z.
## Se montan tras medir el mobiliario. Los nodos de juego siguen en sus escenas.
const AJUAR := preload("res://arte/interiores_monte/ajuar.glb")
const OFICIOS := preload("res://arte/interiores_monte/oficios_monte.glb")
static var catalogo: Dictionary = {}

static func pieza(padre: Node3D, tipo: String, pie: Vector3, medidas: Vector3, giro := 0.0) -> MeshInstance3D:
	if catalogo.is_empty():
		for coleccion in [AJUAR, OFICIOS]:
			var grupo: Node = coleccion.instantiate()
			for parte: MeshInstance3D in grupo.find_children("*","MeshInstance3D",true,false):
				var labrado:=parte.name in ["Banco","Taburete","Telar","Atril","Pupitre","Silla","Librero","Cama","Sillon","Armilar","Farol","Armero","Biombo","Mostrador","Baston","Velador"]
				var forma:=parte.mesh.duplicate() as ArrayMesh if labrado else parte.mesh as ArrayMesh
				catalogo[String(parte.name)] = forma
				for i in parte.mesh.get_surface_count():
					var material := parte.mesh.surface_get_material(i) as StandardMaterial3D
					if material:
						if labrado and i==0:
							material=material.duplicate() as StandardMaterial3D
							Roble.pulir(material)
							forma.surface_set_material(i,material)
						material.vertex_color_use_as_albedo = true
						material.vertex_color_is_srgb = false
						material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			grupo.free()
	var m := MeshInstance3D.new()
	m.name = tipo
	m.mesh = catalogo[tipo]
	var caja := m.get_aabb()
	# La altura útil es la superficie de apoyo. Respaldos y volutas la sobrepasan.
	if tipo == "Banco":
		medidas.y *= caja.size.y / .501
	elif tipo == "Mostrador":
		medidas.y *= caja.size.y / .793
	elif tipo == "Pupitre":
		medidas.y = caja.size.y * .501 / .504
	elif tipo == "Cuaderno":
		medidas.y = .056
	var factor := medidas / caja.size
	var escala := factor.x if medidas.x > 0 else factor.y
	m.rotation.y = giro
	m.scale = Vector3(escala, factor.y if medidas.y > 0 else escala, factor.z if medidas.z > 0 else escala)
	# Respetar el centro del diseño, aunque sobresalgan el asa o la pluma.
	m.position = pie - Vector3.UP*(0.0 if tipo=="Horno" else caja.position.y)*m.scale.y
	padre.add_child(m,true)
	return m

static func _centro(sala: Node3D, m: MeshInstance3D) -> Vector3:
	return ((sala.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()).get_center()

static func montar(a, id: int) -> void:
	var sala: Node3D = a.sala
	var arte := Node3D.new()
	arte.name = "Taller"
	a.add_child(arte)
	if sala.has_node("Flores"):
		sala.get_node("Flores").hide()
	if id < 5:
		_casas(a, arte, id)
	else:
		_torre(a, arte, id)

static func _casas(a, arte: Node3D, id: int) -> void:
	var sala: Node3D = a.sala
	if id < 3:
		sala.get_node("Muebles/Banco").hide()
		var banco: Vector3 = [Vector3(-2.37,.333,-2.70),Vector3(-2.35,.333,-1.65),Vector3(2.44,.333,-2.42)][id]
		pieza(arte,"Banco",banco,Vector3(.992,.484,.359),[PI*.5,PI*.5,1.244][id])
		var horno := sala.get_node("Muebles/HornoPan") as MeshInstance3D
		var p := _centro(sala,horno)
		p.y = .331
		horno.hide()
		pieza(arte,"Horno",p,Vector3([1.45,1.47,1.26][id],1.21,1.39),[0.,-.56,.27][id])
		a._sombra(p + Vector3.UP*.012,1.89,1.84)
		var flor: Vector3 = [Vector3(-2.75,.194,-.27),Vector3(1.13,.333,-4.21),Vector3(1.89,.333,-4.12)][id]
		pieza(arte,"Lavanda",flor,Vector3(.722,0,0),-.22)
		if id == 0:
			# La pala de la panadera recorre la boca central.
			pieza(arte,"Cesta",Vector3(3.12,.333,-2.306),Vector3(.615,.502,.59),.12)
		elif id == 1:
			for j in 3:
				pieza(arte,"Fardo",Vector3(-.72+j*.63,.333,-4.25),Vector3(.648,.61,.695),.036*(j-1))
			sala.get_node("Muebles/Cesto").hide()
			pieza(arte,"Cesta",Vector3(1.97,.332,-1.75),Vector3(.69,0,0),-.44)
		else:
			sala.get_node("Muebles/Telar").hide()
			pieza(arte,"Telar",Vector3(3.41,.333,-2.14),Vector3(1.09,1.155,.76),-1.19)
	elif id == 3:
		var mostrador: Vector3 = a._altura("Mostrador/Mostrador")
		pieza(arte,"Elixir",mostrador+Vector3(.574,0,-.202),Vector3(0,.412,0),.32)
		pieza(arte,"Lavanda",Vector3(-3.48,.333,-2.62),Vector3(.66,0,0))
	else:
		sala.get_node("Armero").hide()
		sala.get_node("Biombo").hide()
		pieza(arte,"Armero",Vector3(.85,.333,-2.92),Vector3(1.527,1.374,.456))
		pieza(arte,"Biombo",Vector3(1.55,.024,1.95),Vector3(1.25,1.19,.259),-1.49)
		a._sombra(Vector3(1.55,.029,1.95),.71,1.55)
		a._luz(Vector3(1.9,1.65,2.52),"ffd188",.65,2.6)
		pieza(arte,"Lavanda",Vector3(-3.29,.333,-2.54),Vector3(.807,0,0))
		pieza(arte,"Cesta",Vector3(2.8,.333,-2.218),Vector3(.576,0,0))
		a._luz(Vector3(-2.5,2.1,1.61),"ffc998",1.58,3.8)

static func _puestos(a, arte: Node3D, aula: bool) -> void:
	var sala: Node3D = a.sala
	var muebles := sala.get_node("Muebles")
	# Las hojas, las luces y los utensilios no comparten pivote con el tablero.
	for m: MeshInstance3D in muebles.find_children("*","MeshInstance3D",true,false):
		if not m.get_parent().name.begins_with("Puesto") and not m.get_parent().name.begins_with("Pupitre"):
			continue
		var p := _centro(sala,m)
		var giro := 0.0 if aula else (PI*.5 if p.x < -2.29 and p.z > -2. else (PI if p.x > 1. and p.z > -2. else 0.))
		p.y = .026
		if m.name.begins_with("Silla"):
			m.hide()
			# El asiento de Mira deja espacio para el giro al escribir.
			if not aula and p.x < -2.4 and p.z > -2.:
				pieza(arte,"Taburete",p,Vector3(.367,.343,.357))
			else:
				pieza(arte,"Silla",p,Vector3(.434,.718,.391),giro+PI)
		elif m.name=="Tablero" or m.name.begins_with("Pupitre"):
			m.hide()
			pieza(arte,"Pupitre",p,Vector3(.935,.501,.631),giro)
			if aula or p.z > 0. or (p.x > 1. and p.z > -2.):
				var utensilios := pieza(arte,"Plumilla",p+Vector3.UP*.501,Vector3(.586,.358,.395),giro)
				if not aula and p.x>1. and p.x<3.:
					utensilios.position.z -= .085
		elif m.name.begins_with("Vela") or m.name.begins_with("HojaRunica") or (aula and (m.name.begins_with("Libro") or m.name=="Pergamino")):
			m.hide()

static func _torre(a, arte: Node3D, id: int) -> void:
	var sala: Node3D = a.sala
	# Los cuatro remates dan continuidad al ojo de luz entre niveles.
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var p := Vector3(x,.534,z)
			a._palo(p,p+Vector3.UP*.087,.099,"cb9045")
			a._bola(p+Vector3.UP*.139,Vector3(.126,.147,.126),"459581",false)
	for nombre in ["Subida/TramoContinuo","Bajada/Peldanos"]:
		var tramo := sala.get_node_or_null(nombre) as MeshInstance3D
		if tramo:
			_escalera(a,tramo)
	if id in [5,6]:
		_puestos(a,arte,id==5)
	if sala.has_node("Vestido/prov_bench"):
		sala.get_node("Vestido/prov_bench").hide()
		var aula := id==5
		pieza(arte,"Banco",Vector3(5.2,.03,3.3) if aula else Vector3(0,.03,5.),Vector3(1.47,.426,.397),0. if aula else PI*.5)
	match id:
		5:
			pieza(arte,"Lavanda",Vector3(4.99,.028,-4.85),Vector3(.83,0,0))
			pieza(arte,"Armilar",Vector3(-1.22,.84,-4.75),Vector3(.566,0,0))
		6:
			sala.get_node("Muebles/Atril").hide()
			pieza(arte,"Atril",Vector3(0,.032,-4.25),Vector3(.962,1.184,.78))
			pieza(arte,"Lavanda",Vector3(1.25,.03,-5.24),Vector3(.776,0,0))
			pieza(arte,"Elixir",Vector3(-4.02,.925,-5.22),Vector3(0,.496,0))
			var mesa: Vector3 = a._altura("Vestido/sumicio_mesa_sintesis")
			pieza(arte,"Elixir",mesa+Vector3(-.12,-.036,0),Vector3(0,.559,0))
			a._luz(mesa+Vector3(-.18,.41,.16),"6cdcb2",1.13,1.89)
			a._alfombra(Vector3(0,.058,3.26),1.68,2.88,"3a6556")
		7:
			# El archivo cerrado y los rollos de mapas conservan sus propios muebles.
			pieza(arte,"Lavanda",Vector3(-4.96,.032,-3.14),Vector3(.686,0,0))
			a._alfombra(Vector3(0,.058,3.26),1.68,2.88,"315245")
			pieza(arte,"Armilar",Vector3(.284,.84,-3.436),Vector3(.48,0,0))
		8:
			for cama: MeshInstance3D in sala.get_node("Muebles").find_children("Cama*","MeshInstance3D",false,false):
				var p := _centro(sala,cama)
				p.y = .026
				cama.hide()
				pieza(arte,"Cama",p,Vector3(1.117,.962,1.784),-signf(p.x)*PI*.5)
				a._sombra(p+Vector3.UP*.016,2.34,1.52)
			sala.get_node("Muebles/Vela").hide()
			for j in ["jarron","jarron2","jarron3"]:
				var jarro := sala.get_node("Vestido/"+j) as Node3D
				var m := jarro.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
				var centro := _centro(sala,m)
				jarro.hide()
				centro.y = .349
				pieza(arte,"Lavanda",centro,Vector3(.41,0,0))
			for muro: MeshInstance3D in sala.get_node("Tabiques").get_children():
				var centro := _centro(sala,muro)
				var giro := 0. if muro.name=="Tabique" else PI*.5
				muro.material_override = a._mat("996143")
				for lado in [-1.,1.]:
					a._caja(centro+Vector3.UP*.683*lado,Vector3(2.094,.12,.199),"af673a",null,giro)
					a._caja(centro+Vector3.RIGHT.rotated(Vector3.UP,giro)*lado*.951,Vector3(.13,1.564,.207),"99543a",null,giro)
				a._caja(centro+Vector3.UP*.59,Vector3(2.074,.039,.216),"c68a42",null,giro)
			sala.get_node("Vestido/prov_stool").hide()
			pieza(arte,"Taburete",Vector3(-1.15,.027,3.25),Vector3(.44,.401,.413))
			a._luz(Vector3(-2.1,1.55,3.88),"ffde92",.76,2.27)
			a._alfombra(Vector3(1.45,.056,3.34),1.4,.84,"235655")
		9:
			sala.get_node("Muebles/Sillon").hide()
			sala.get_node("Baston").hide()
			sala.get_node("Velador").hide()
			pieza(arte,"Baston",Vector3(-5.238,.03,-3.33),Vector3(.48,1.875,.438),.46)
			pieza(arte,"Velador",Vector3(3.45,.026,-5.15),Vector3(.62,.572,.617))
			a._luz(Vector3(-5.02,1.335,-3.15),"5ae8ed",.73,1.78)
			# Libros del escritorio original que quedaban suspendidos detrás del cofre.
			for libro in sala.get_node("Muebles/Escritorio").get_children():
				if libro is MeshInstance3D:
					libro.hide()
			# Tallos sueltos del paquete de cueva. La nueva maceta incluye su raíz.
			for rama in ["glowingplant_a","glowingplant_b","spiral_plant"]:
				var n := sala.get_node_or_null("Magia/"+rama)
				if n: n.hide()
			pieza(arte,"Lavanda",Vector3(5.061,.026,-2.69),Vector3(.696,0,0))
			pieza(arte,"Lavanda",Vector3(-5.047,.026,1.027),Vector3(.671,0,0))
			pieza(arte,"Sillon",Vector3(.15,.024,-4.59),Vector3(1.025,1.52,.779))
			for x in [1.25,2.44]:
				pieza(arte,"Lavanda",Vector3(x,.034,-5.278),Vector3(.69,0,0),x)
			var estante := sala.get_node("Estanteria/EstanteriaDespacho") as MeshInstance3D
			var p := _centro(sala,estante)
			estante.hide()
			pieza(arte,"Librero",Vector3(p.x,.032,p.z),Vector3(1.67,1.754,.618),PI*.5)


# Una sola pasada sobre la geometría original. La cenefa sigue incluso
# los peldaños alabeados y no añade polígonos ni rellena huecos de la escalera.
const CENEFA := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
uniform vec3 centro;
uniform vec3 lana : source_color;
varying vec3 local;
void vertex() {
	local = (MODEL_MATRIX * vec4(VERTEX-centro,0.0)).xyz;
}
void fragment() {
	float x = abs(local.x);
	float y = abs(fract(local.z * 5.0) - 0.5);
	float borde = max(1.0-smoothstep(0.008,0.017,abs(x-0.448)),
		1.0-smoothstep(0.006,0.014,abs(x-0.335)));
	float rombo = 1.0-smoothstep(0.008,0.019,abs(abs(x-0.39)+y*0.105-0.047));
	float hilo = 0.93+0.07*cos(local.z*263.0)*cos(local.x*188.0);
	ALBEDO = mix(lana*hilo, vec3(0.61,0.353,0.146), max(borde,rombo));
	ROUGHNESS = 0.92;
	ALPHA = 0.78*(1.0-smoothstep(0.46,0.472,x));
}
"""
static var tejido: Shader
static func _escalera(a, tramo: MeshInstance3D) -> void:
	if not tejido:
		tejido = Shader.new()
		tejido.code = CENEFA
	var alfombra := ShaderMaterial.new()
	alfombra.shader = tejido
	alfombra.set_shader_parameter("centro",tramo.get_aabb().get_center())
	alfombra.set_shader_parameter("lana",Color(a.tono))
	tramo.material_overlay = alfombra

extends Node3D
## Solo en PruebaCarcelRuna. Las incrustaciones no intervienen en colisiones.
var cobre := Color("b88754")
var luz := Color("65d3bf")
var oro := Color("d5a565")
var enlace := StandardMaterial3D.new()
var llave := StandardMaterial3D.new()
var halo: OmniLight3D
var aviso: Node3D
var intervalo := 0.0

var lotes: Dictionary = {}
var surco := StandardMaterial3D.new()

func _ready() -> void:
	set_process(false)
	await get_tree().process_frame
	surco.albedo_color = Color("302822")
	var relleno := DirectionalLight3D.new()
	relleno.rotation_degrees = Vector3(-65, -32, 0)
	relleno.light_color = Color("e1e5ff")
	relleno.light_energy = 0.135
	relleno.light_specular = 0.0
	relleno.shadow_enabled = false
	add_child(relleno)
	var a := _suelo(14,13)
	var b := _suelo(17,12)
	_arco(self,a,0.93,0.35,TAU-0.35,enlace)
	_arco(self,b,0.77,1.95,TAU+1.18,enlace)
	# Marcas sobre el canal de piedra existente, sin una segunda linea continua.
	for i in range(6):
		var q := a + Vector3.BACK*0.24 + Vector3.RIGHT*(1.23+i*0.96)
		for lado in [-1,1]:
			_trazo(self,q+Vector3(-0.15,0,lado*0.17),q+Vector3(0.14,0,0),enlace)
	_rombo(self,Vector3(b.x,a.y,a.z),0.28,enlace)
	_trazo(self,b+Vector3.BACK*0.8,b+Vector3.BACK*1.9,enlace)
	_sello(self,_suelo(35,7)+Vector3.RIGHT*0.42)
	aviso = Node3D.new()
	add_child(aviso)
	aviso.position = _suelo(30,14)
	_sello(aviso,Vector3.BACK*1.42)
	halo = _foco(aviso,Vector3.UP*2.1,oro,5.0,1.4)
	_foco(self,_suelo(24,14)+Vector3.UP*3.3,Color("ffdfad"),7.5,0.62)
	_foco(self,_suelo(28,13)+Vector3.UP*3.3,Color("ffdfad"),7.5,0.7)
	var mosaico := StandardMaterial3D.new()
	_tinte(mosaico,cobre,0.46)
	var centro := _suelo(40,10)
	_rombo(self,centro,2.45,mosaico)
	_rombo(self,centro,2.17,mosaico)
	for dir in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		_rombo(self,centro+Vector3(dir)*1.54,0.35,mosaico)
	var pista := StandardMaterial3D.new()
	_tinte(pista,Color("d1a374"),0.29)
	for sitio in [_suelo(32,7)+Vector3(-0.57,0,-0.75),_suelo(19,10)+Vector3.LEFT*0.62]:
		var previa: Vector3 = sitio
		for j in range(1,43):
			var t := j*0.244
			var siguiente: Vector3 = sitio+Vector3(cos(t),0,sin(t))*j*0.013
			_trazo(self,previa,siguiente,pista)
			previa = siguiente
	_montar()
	Flags.i().flag_cambio.connect(_al_cambiar_estado)
	_actualizar()
	set_process(true)

func _al_cambiar_estado(nombre: String, _valor: Variant) -> void:
	if nombre == "carcelruna.sala_3.limpia" or nombre == "carcelruna.tesoro.llave":
		_actualizar()

func _process(delta: float) -> void:
	intervalo -= delta
	if intervalo <= 0.0:
		intervalo = 0.15
		_actualizar()

func _actualizar() -> void:
	var p := get_node_or_null("../Puzles") as Puzle3D
	if p == null:
		aviso.visible = false
		return
	var abierta := p._cumple("cats2_reja_celda2", "abierta")
	_tinte(enlace, luz if abierta else cobre, 1.08 if abierta else 0.46)
	var obtenida := Flags.i().tiene("carcelruna.tesoro.llave")
	aviso.visible = Flags.i().tiene("carcelruna.sala_3.limpia") and not obtenida
	_tinte(llave, luz if obtenida else oro, 0.42)
	if aviso.visible:
		halo.light_energy = 1.5 + 0.35 * sin(Time.get_ticks_msec() * 0.003)

func _suelo(x: int, z: int) -> Vector3:
	return Terreno3D.centro_de(Vector2i(x,z), Terreno3D.alto_suelo + 0.052)

func _tinte(m: StandardMaterial3D, color: Color, intensidad: float) -> void:
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = intensidad

func _foco(p: Node3D, pos: Vector3, color: Color, radio: float, energia: float) -> OmniLight3D:
	var f := OmniLight3D.new()
	f.position = pos
	f.light_color = color
	f.omni_range = radio
	f.light_energy = energia
	f.shadow_enabled = false
	p.add_child(f)
	return f

func _sello(p: Node3D, pos: Vector3) -> void:
	_arco(p,pos,0.69,0.23,PI-0.23,llave)
	_arco(p,pos,0.69,PI+0.23,TAU-0.23,llave)
	_arco(p,pos+Vector3.LEFT*0.23,0.21,0,TAU,llave)
	_trazo(p,pos,pos+Vector3.RIGHT*0.48,llave)
	for x in [0.22,0.44]:
		_trazo(p,pos+Vector3(x,0,0),pos+Vector3(x,0,0.18),llave)

func _arco(p: Node3D,pos: Vector3,r: float,desde: float,hasta: float,m: Material) -> void:
	var anterior := pos+Vector3(cos(desde),0,sin(desde))*r
	for i in range(1,33):
		var t := lerpf(desde,hasta,i/32.0)
		var fin := pos+Vector3(cos(t),0,sin(t))*r
		_trazo(p,anterior,fin,m)
		anterior = fin

func _rombo(p: Node3D,pos: Vector3,r: float,m: Material) -> void:
	var v := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for i in 4:
		_trazo(p,pos+v[i]*r,pos+v[(i+1)%4]*r,m)

# Agrupar por nodo y material. Dos capas para borde oscuro e incrustacion.
func _trazo(p: Node3D,a: Vector3,b: Vector3,m: Material) -> void:
	if not lotes.has(p):
		lotes[p] = {}
	for mat in [surco,m]:
		if not lotes[p].has(mat):
			lotes[p][mat] = []
		var eje := (b-a).normalized()
		var borde: bool = mat == surco
		var lateral := eje.cross(Vector3.UP)*(0.066 if borde else 0.034)
		var altura := Vector3.UP*(-0.009 if borde else 0.0)
		var u := a+altura-eje*0.012
		var v := b+altura+eje*0.012
		lotes[p][mat].append_array([u-lateral,u+lateral,v+lateral,u-lateral,v+lateral,v-lateral])

func _montar() -> void:
	for cont in lotes:
		var mesh := ArrayMesh.new()
		for mat in lotes[cont]:
			var data := []
			data.resize(Mesh.ARRAY_MAX)
			data[Mesh.ARRAY_VERTEX] = PackedVector3Array(lotes[cont][mat])
			var normales := PackedVector3Array()
			normales.resize(lotes[cont][mat].size())
			normales.fill(Vector3.UP)
			data[Mesh.ARRAY_NORMAL] = normales
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			mesh.surface_set_material(mesh.get_surface_count()-1,mat)
		var pieza := MeshInstance3D.new()
		pieza.mesh = mesh
		pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cont.add_child(pieza)
	lotes.clear()




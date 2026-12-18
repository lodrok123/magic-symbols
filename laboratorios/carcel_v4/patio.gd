extends Node3D
## Solo en PruebaCarcelV4. Las incrustaciones no intervienen en colisiones.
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
	_patio()
	surco.albedo_color = Color("302822")
	var relleno := DirectionalLight3D.new()
	relleno.rotation_degrees = Vector3(-65, -32, 0)
	relleno.light_color = Color("e1e5ff")
	relleno.light_energy = 0.13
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
	if nombre == "carcelv4.sala_3.limpia" or nombre == "carcelv4.tesoro.llave":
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
	var obtenida := Flags.i().tiene("carcelv4.tesoro.llave")
	aviso.visible = Flags.i().tiene("carcelv4.sala_3.limpia") and not obtenida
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




# Decorado V4. Piezas del mismo catalogo que el piloto artistico de la ciudadela.
const CARPETAS := ["res://arte/stylescape/piezas/%s.tscn","res://arte/stylescape_hd/piezas/%s.tscn"]
var _pr_cache := {}
var _pr_faltan := {}
var _pr_puestas := 0
var rng_patio := RandomNumberGenerator.new()

func _piedra(id: String,x: float,z: float,k: float,giro: float=0.0,y: float=0.0) -> void:
	_pr_pieza(self,"ss_"+id,_pos(x,z)+Vector3.UP*y,giro,k)

func _pos(x: float,z: float) -> Vector3:
	return Vector3((x+0.5)*Terreno3D.casilla,Terreno3D.alto_suelo,(z+0.5)*Terreno3D.casilla)

func _brote(x: float,z: float,k: float) -> void:
	var c := _pos(x,z)
	for i in range(7):
		var ang := rng_patio.randf_range(0.0,TAU)
		var d := Vector3(cos(ang),0,sin(ang))*rng_patio.randf_range(0.16,0.96)*k
		var id: String = ["shd_fern_02","shd_fern_01","shd_clover_02","shd_clover_01","shd_mossy_grass_01","shd_mossy_grass_02","shd_clover_01"][i]
		var tam: float = [1.03,0.76,1.22,1.33,1.68,1.54,1.05][i]
		_pr_pieza(self,id,c+d,rad_to_deg(ang),tam*k,false,0.012)

func _patio() -> void:
	rng_patio.seed = 414
	# Pares de pilastras y arranques de arco en muros y rincones exteriores.
	for q in [[2,11.37],[6,11.37],[13,12.22],[15.77,12.19],[18.25,12.2],[21.16,12.22],[25.2,12.2],[26.25,12],[26.3,14.7],[30,10.24],[32,10.24],[35.76,6.02],[35.78,7.98],[31,6.46],[33,6.46],[37.3,6.19],[42.6,6.19],[5.02,16.27],[9.84,16.28]]:
		var id := "pillar_01_dmg" if rng_patio.randf()<0.52 else "pillar_02"
		_piedra(id,q[0],q[1],0.9)
	# Flancos del relicario, remates bajos fuera del paso frente a los braseros.
	for q in [[38.5,9.1],[41.5,9.1],[38.5,11.45],[41.5,11.45],[2.04,14.96],[5.91,14.96],[28.24,10.28],[33.6,10.27]]:
		_piedra("pillar_01_dmg",q[0],q[1],0.79,90)
	# Derrumbes en el fondo de las dos cavidades que antes mostraban hierba plana.
	for x in [30.5,33.5]:
		_piedra("floor_4x4_03_dmg",x,6.48,1.09,0,0.19)
		_piedra("floor_ceiling_02_dmg_04",x-0.26,6.62,0.81,28,0.22)
		_piedra("stone_03",x+0.33,6.48,0.72,23,0.21)
		_pr_pieza(self,"shd_fern_01",_pos(x-0.23,6.24)+Vector3.UP*0.22,66,1.24)
		for z in [3.52,5.51,7.28]:
			_piedra("floor_4x4_03_dmg",x,z,1.08,90,0.08)
			_piedra("rubble_01",x,z,0.9,rng_patio.randf_range(0,360))
			_brote(x,z,1.35)
	# Vegetacion en juntas y a los pies de los muros. El centro queda despejado.
	for q in [[2.2,12.5,1.04],[5.98,12.34,0.92],[2.32,15.02,0.93],[5.95,15.05,0.67],[12.42,12.68,0.92],[14.86,12.49,0.85],[15.55,14.52,0.94],[18.28,12.52,0.95],[20.89,12.52,0.81],[21.57,14.57,0.95],[24.78,12.53,1.22],[25.22,14.5,0.77],[27.14,11.16,1.3],[28.37,11.13,0.93],[32.4,11.08,1.13],[34.13,14.16,1.12],[30.53,7.64,1.12],[33.54,7.78,0.84],[34.72,6.22,0.9],[35.65,8.24,0.78],[38.27,9.14,1.07],[41.65,9.13,1.2],[38.29,11.49,0.92],[41.78,11.46,0.68],[5.3,17.17,1.14],[9.85,17.2,1.2],[5.08,21.16,1.14]]:
		_brote(q[0],q[1],q[2])
		_piedra("stone_02",q[0]-0.18,q[1]+0.09,0.54,rng_patio.randf_range(0,360))
	for q in [[2,11],[5,11],[13,12],[15,12],[18.5,12],[21,12],[24.8,12],[28,10],[32.5,10],[30.5,7],[33.5,7],[34.8,6],[38,6],[42,6],[5,16],[9,16]]:
		_pr_pieza(self,"ss_hangingivy_0"+str(rng_patio.randi_range(1,3)),_pos(q[0],q[1])+Vector3(0,1.76,0.56),0,1.05,true)
	for q in [[2.53,14.85],[15.18,14.55],[23.54,14.68],[27.35,11.44],[33.26,11.12],[35.64,8.72],[38.35,11.66],[42.12,9.32],[5.5,17.46]]:
		_piedra("floor_ceiling_02_dmg_04",q[0],q[1],0.69,rng_patio.randf_range(-22,22),0.01)
	# Cuatro bandas rotas de teselas. Marfil, pizarra y cobre apagado.
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = Color("c4b189")
	var jade := StandardMaterial3D.new()
	jade.albedo_color = Color("44756c")
	var metal := StandardMaterial3D.new()
	_tinte(metal,Color("b28350"),0.14)
	for f in [[2.25,14.96,5.75,14.96],[2.25,12.21,2.25,14.96],[5.75,12.21,5.75,14.96],[13.7,14.24,18.86,14.24],[21.24,14.24,25.28,14.24],[38.5,9.1,38.5,11.45],[41.5,9.1,41.5,11.45],[38.5,11.45,39.48,11.45],[40.52,11.45,41.5,11.45],[28.34,13.08,28.34,15.05],[28.34,15.05,29.75,15.05]]:
		var a := _pos(f[0],f[1])+Vector3.UP*0.044
		var b := _pos(f[2],f[3])+Vector3.UP*0.044
		var eje := (b-a).normalized()
		var lat := eje.cross(Vector3.UP)
		var cantidad := maxi(1,roundi(a.distance_to(b)/0.46))
		for j in range(cantidad):
			if rng_patio.randf() < 0.09:
				continue
			var punto := a.lerp(b,(j+0.5)/cantidad)
			for lado in [-1,1]:
				var borde: Vector3 = punto+lat*0.19*lado
				_trazo(self,borde-eje*0.202,borde+eje*0.202,piedra)
			if j%3==0:
				_rombo(self,punto,0.134,metal)
			else:
				_trazo(self,punto-eje*0.08-lat*0.09,punto+eje*0.08+lat*0.09,jade)
	for q in [[21.76,13.94],[23.75,14.32],[15.22,14.59],[18.19,12.71],[28.16,13.85],[38.45,11.38],[41.5,11.54],[30.56,7.56],[33.55,7.46],[2.31,14.7],[5.67,14.88]]:
		_brote(q[0],q[1],1.04)
	for q in [[38.5,11.45],[41.5,11.45],[38.5,9.1],[41.5,9.1]]:
		_pr_pieza(self,"ss_hangingivy_02",_pos(q[0],q[1])+Vector3(0,0.81,0.26),0,0.61,true)
	print("V4 piezas ",_pr_puestas," ausentes ",_pr_faltan)
func _pr_caja(n: Node, xf: Transform3D, caja: Array) -> void:
	var t: Transform3D = xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var b: AABB = t * (n as MeshInstance3D).mesh.get_aabb()
		caja[0] = b if not bool(caja[1]) else (caja[0] as AABB).merge(b)
		caja[1] = true
	for h in n.get_children():
		_pr_caja(h, t, caja)


## Pone una pieza a `alto` veces su tamaño del pack (ESCALA UNIFORME: nada se deforma), centrada en `pos`. `colgada`: su borde de arriba queda en pos.y;
## si no, su base. Devuelve null (y lo apunta) si la pieza no está en esta máquina.
func _pr_pieza(grupo: Node3D, id: String, pos: Vector3, giro: float, alto: float, colgada: bool = false, hundir: float = 0.0) -> Node3D:
	if not _pr_cache.has(id):
		var escena: PackedScene = null
		for plantilla in CARPETAS:
			var ruta: String = String(plantilla) % id
			if ResourceLoader.exists(ruta):
				escena = load(ruta) as PackedScene
				break
		_pr_cache[id] = escena
	if _pr_cache[id] == null:
		_pr_faltan[id] = true
		return null
	var n: Node3D = (_pr_cache[id] as PackedScene).instantiate() as Node3D
	n.transform = Transform3D.IDENTITY
	var caja: Array = [AABB(), false]
	_pr_caja(n, Transform3D.IDENTITY, caja)
	# El transform propio de la raíz ya va dentro de la caja: se quita para no aplicarlo dos veces.
	var b: AABB = caja[0]
	if not bool(caja[1]) or b.size.y < 0.001:
		n.free()
		_pr_faltan[id] = true
		return null
	var k: float = alto
	var base := Basis(Vector3.UP, deg_to_rad(giro)) * Basis.from_scale(Vector3.ONE * k)
	var centro := Vector3(b.position.x + b.size.x * 0.5, (b.end.y if colgada else b.position.y), b.position.z + b.size.z * 0.5)
	n.transform = Transform3D(base, pos - base * centro - Vector3(0.0, hundir, 0.0))
	for mi in n.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if b.size.y * k < 0.2 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for co in n.find_children("*", "CollisionObject3D", true, false):
		co.queue_free()                       # es decorado: no bloquea
	grupo.add_child(n)
	_pr_puestas += 1
	return n





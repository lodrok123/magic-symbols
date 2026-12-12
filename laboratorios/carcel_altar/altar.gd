extends Node3D
const LOSA = preload("res://arte/stylescape/piezas/ss_floor_4x4_01.tscn")
var tramos: Array[Dictionary] = []

func _ready() -> void:
	await get_tree().process_frame
	_patio()
	var centro := _pos(40,10)
	# Tres escalones de losas y una plataforma de coronacion. Sur hacia +Z.
	for i in 4:
		var alto := 0.21*(i+1)
		var frente := 3.2-i*0.52
		var fondo := -1.32
		var ancho := 3.70-i*0.17
		for lado in [-1,1]:
			var losa := LOSA.instantiate() as Node3D
			add_child(losa)
			var caja: AABB = losa.get_meta("caja")
			losa.scale = Vector3(ancho*0.5/caja.size.x,0.213/caja.size.y,(frente-fondo)/caja.size.z)
			losa.position = centro+Vector3(lado*ancho*0.25,alto-0.213,(frente+fondo)*0.5)
	var inicio := Vector3(centro.x,0,centro.z+3.26)
	var cima := Vector3(centro.x,0.84,centro.z+1.64)
	_tramo(inicio,cima,1.66)
	_tramo(cima,Vector3(centro.x,0.84,centro.z-1.32),1.58)
	var puzle := get_node("../Puzles") as Puzle3D
	var pieza = puzle.pieza("tesoro")
	if pieza != null and is_instance_valid(pieza.nodo):
		pieza.nodo.position.y += 0.84
	for lado in [-1,1]:
		var velas = preload("res://arte/lostcave/piezas/lost_candle_c.tscn").instantiate()
		add_child(velas)
		velas.position = centro+Vector3(lado*1.14,0.84,-0.65)
	var relleno := DirectionalLight3D.new()
	relleno.rotation_degrees = Vector3(-65,-32,0)
	relleno.light_energy = 0.13
	relleno.light_color = Color("e1e5ff")
	relleno.shadow_enabled = false
	add_child(relleno)

func _tramo(inicio: Vector3,fin: Vector3,ancho: float) -> void:
	var tramo := {"inicio":inicio,"fin":fin,"semiancho":ancho}
	tramos.append(tramo)
	Terreno3D.rampas_acotadas.append(tramo)

func _exit_tree() -> void:
	for tramo in tramos:
		Terreno3D.rampas_acotadas.erase(tramo)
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
	for q in [[21.76,13.94],[23.75,14.32],[15.22,14.59],[18.19,12.71],[28.16,13.85],[38.45,11.38],[41.5,11.54],[30.56,7.56],[33.55,7.46],[2.31,14.7],[5.67,14.88]]:
		_brote(q[0],q[1],1.04)
	for q in [[38.5,11.45],[41.5,11.45],[38.5,9.1],[41.5,9.1]]:
		_pr_pieza(self,"ss_hangingivy_02",_pos(q[0],q[1])+Vector3(0,0.81,0.26),0,0.61,true)
	print("C piezas ",_pr_puestas," ausentes ",_pr_faltan)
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
	var vegetal := id.begins_with("shd") or id.contains("ivy")
	if vegetal and not (id.contains("fern_02") or id.contains("ivy")):
		return null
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
	if id.contains("pillar") and n.position.z >= 25.0 and n.position.z <= 36.0:
		n.free()
		return null
	if vegetal:
		n.scale *= 0.56
	elif id.contains("pillar"):
		n.scale *= 0.59
	grupo.add_child(n)
	_pr_puestas += 1
	return n








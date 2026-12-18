extends "res://laboratorios/ribera.gd"
## B compara con la primera pasada. Sólo se modifica la representación visual.
var originales: Array[Node3D] = []
var extra: Node3D
var borde: MeshInstance3D
var inicial: Mesh
var curva: Mesh
var sol: DirectionalLight3D
var giro: Vector3
var sesgo: float
var mat: ShaderMaterial
var arena: Variant
var activa := false

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
		comparar(not activa)

func _montar() -> void:
	super._montar()
	var m := get_parent()
	sol = m.get("_sol")
	giro = sol.rotation
	sesgo = sol.shadow_bias
	mat = m.get("_mat_suelo")
	arena = mat.get_shader_parameter("tinte_arena")
	borde = m.get("_orilla_natural")
	if borde == null:
		borde = m.get("_ribera_curva")
	inicial = borde.mesh
	curva = _curvar(inicial)
	extra = Node3D.new()
	add_child(extra)
	var i := 0
	for n in get_children():
		if n == extra or i >= 99:
			break
		if i % 11 == 0:
			originales.append(n)
		i += 1
	# Variación de siluetas y guijarros en las puntas de los bancos.
	for p in [[5.3,9.5,0.9,0],[7.7,9.5,1.08,4],[8.3,9.5,0.56,1],[10.7,9.5,0.65,3],[13.5,9.5,0.95,0],[6.7,11.5,0.9,4],[7.3,11.5,0.52,3],[10.45,11.5,0.78,0],[13.8,11.5,0.85,1]]:
		var lado := signf(float(p[1])-10.5)
		_nueva("roca_est_musgo_%d" % p[3],p[0],p[1]-lado*0.09,p[2],-0.16)
		for j in 3:
			_nueva("rocas_pequenas",p[0]+rng.randf_range(-0.42,0.48),p[1]-lado*rng.randf_range(0.08,0.26),rng.randf_range(0.48,0.85),-0.06)
	for p in [[7.5,8.45,1.12],[10.45,7.95,0.94],[13.55,13.6,1.15],[6.35,14.3,1.1]]:
		_nueva("arbol_redondo",p[0],p[1],p[2],-0.08)
		_nueva("arbusto_flores",p[0]+0.36,p[1]+0.28,0.82,0)
	for p in [[7.6,12.1],[10.6,12.18],[8.15,8.98],[10.95,8.92],[13.42,12.1],[6.1,9.0]]:
		for j in 6:
			_nueva("hierba_espesa",p[0]+rng.randf_range(-0.55,0.55),p[1]+rng.randf_range(-0.22,0.22),rng.randf_range(0.43,0.95),-0.04)
	comparar(true)

func _nueva(id: String,x: float,z: float,k: float,dy: float) -> void:
	_poner(id,x,z,k,dy)
	get_child(-1).reparent(extra,false)

func _curvar(malla: Mesh) -> ArrayMesh:
	var nueva := ArrayMesh.new()
	var origen := Terreno3D.centro_de(Vector2i.ZERO,0)
	for i in malla.get_surface_count():
		var a := malla.surface_get_arrays(i)
		var puntos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for j in puntos.size():
			var p := (puntos[j]-origen)/Terreno3D.casilla
			var lado := signf(p.z-10.5)
			var d := absf(p.z-10.5)
			var peso := (1.0-smoothstep(0.84,1.0,d))*smoothstep(0.5,0.95,absf(p.x-12.0))
			peso *= smoothstep(3.5,5.0,p.x)*(1.0-smoothstep(14.0,16.0,p.x))
			var onda := 0.33+0.25*cos(p.x*2.24+lado*1.28)+0.10*sin(p.x*5.8)
			puntos[j].z -= lado*peso*onda
		a[Mesh.ARRAY_VERTEX] = puntos
		nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		nueva.surface_set_material(i,malla.surface_get_material(i))
	return nueva

func comparar(v2: bool) -> void:
	activa = v2
	for n in originales:
		n.visible = not v2
	extra.visible = v2
	borde.mesh = curva if v2 else inicial
	sol.shadow_bias = 0.16 if v2 else sesgo
	sol.rotation = Vector3(deg_to_rad(-47),deg_to_rad(-145),0) if v2 else giro
	mat.set_shader_parameter("tinte_arena",Vector3(0.84,0.88,0.77) if v2 else arena)
	mat.set_shader_parameter("humedad_rio",1.32 if v2 else 1.0)
	var h: Node = get_parent().get("_hierba")
	var mm: ShaderMaterial = h.get("_mat_matojo")
	var mt: ShaderMaterial = h.get("_mat_tarjeta")
	mm.set_shader_parameter("punta",Vector3(0.31,0.69,0.39) if v2 else Vector3(0.64,0.80,0.50))
	mt.set_shader_parameter("brillo",0.68 if v2 else 0.86)



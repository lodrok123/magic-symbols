extends "res://laboratorios/ribera_02.gd"
## La base es V2. Todos los cambios se pueden desactivar con B.
var ajustes: Array = []
var picos: Array[Node3D] = []
var cantos := Node3D.new()
var v3 := false

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
		tercera(not v3)

func _montar() -> void:
	super._montar()
	add_child(cantos)
	# Las dos agrupaciones de roca 4 de V2, a ambos lados del río.
	for n in extra.get_children():
		var celda: Vector3 = ((n as Node3D).position - Terreno3D.centro_de(Vector2i.ZERO,0))/Terreno3D.casilla
		var p := Vector2(celda.x,celda.z)
		if minf(p.distance_to(Vector2(7.7,9.59)),p.distance_to(Vector2(6.7,11.41))) < 0.005:
			picos.append(n)
			_poner("roca_est_musgo_0",p.x,p.y,1.0,-0.21)
			var roca := get_child(-1) as Node3D
			roca.scale = Vector3(1.1,0.66,0.89) if p.y < 10 else Vector3(0.91,0.56,0.78)
			roca.reparent(cantos,false)
	# Esperar a que el laboratorio termine de configurar sus materiales.
	await get_tree().process_frame
	_ajustar(mat, "rug_mojado", 0.82)
	_ajustar(mat, "espec_mojado", 0.075)
	_ajustar(mat, "orilla_banda_desde", 0.97)
	_ajustar(mat, "relieve_arena_k", 0.24)
	var h: Node = get_parent().get("_hierba")
	for nombre in ["_mat_matojo","_mat_tarjeta"]:
		var hojas: ShaderMaterial = h.get(nombre)
		# Tinte sólo en hojas vivas. Conservar los colores de escarcha y quemado.
		var local := hojas.shader.duplicate() as Shader
		local.code = local.code.replace("void fragment() {","uniform float verdor = 0.0;\nvoid fragment() {").replace("ALBEDO = ","ALBEDO = mix(vec3(1.0), vec3(0.49,0.90,0.78), verdor*(1.0-max(quemado,escarcha))) * ")
		hojas.shader = local
		hojas.set_shader_parameter("verdor",0.0)
		_ajustar(hojas,"verdor",1.0)
	var agua: ShaderMaterial = get_parent().get("_agua_render").material_agua()
	_ajustar(agua,"c_chispa_fuerza",1.05)
	_ajustar(agua,"c_chispa_nitidez",1150.0)
	_ajustar(agua,"c_somero_prof",0.64)
	_ajustar(agua,"c_somero_luz",0.135)
	print("Ribera V3 sincronizada: rocas ",picos.size()," agua C ",agua.get_shader_parameter("c_activo"))
	tercera(true)

func _ajustar(m: ShaderMaterial, clave: String, valor: float) -> void:
	ajustes.append([m,clave,m.get_shader_parameter(clave),valor])

func tercera(si: bool) -> void:
	v3 = si
	cantos.visible = si
	for n in picos:
		n.visible = not si
	for a in ajustes:
		var valor: Variant = a[3] if si else a[2]
		if String(a[1]).begins_with("c_"):
			get_parent().get("_agua_render").ajustar(a[1],valor)
		else:
			a[0].set_shader_parameter(a[1],valor)



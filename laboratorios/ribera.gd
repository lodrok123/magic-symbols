extends Node3D
## Capa visual exclusiva de LabCamaraA. B alterna las dos versiones.
var rng := RandomNumberGenerator.new()
var piezas := {}

func _ready() -> void:
	call_deferred("_montar")

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
		visible = not visible

func _poner(id: String, x: float, z: float, tam: float, dy := 0.0) -> void:
	if not piezas.has(id):
		piezas[id] = load("res://arte/piezas/" + id + ".tscn")
	var pieza := (piezas[id] as PackedScene).instantiate()
	var modelo := pieza.get_node("modelo") as Node3D
	pieza.remove_child(modelo)
	pieza.free()
	add_child(modelo)
	var base := Terreno3D.y_pies(Vector2i(9,12))
	if z > 9.5 and z < 11.5:
		base = Terreno3D.superficie_agua(Vector2i(9,10))
	modelo.position = Terreno3D.centro_de(Vector2i(0,0), base + dy) + Vector3(x,0,z) * Terreno3D.casilla
	modelo.rotation.y = rng.randf() * TAU
	modelo.scale *= tam

func _montar() -> void:
	rng.seed = 1247
	# Pequeños salientes alternos. El centro del puente está en x=12.
	for grupo in [[5.3,9.5,0.95],[7.7,9.5,1.2],[8.3,9.5,0.55],[10.7,9.5,0.6],[13.5,9.5,1.1],[6.7,11.5,1.0],[7.3,11.5,0.5],[10.45,11.5,0.78],[13.8,11.5,0.8]]:
		var x: float = grupo[0]
		var z: float = grupo[1]
		var k: float = grupo[2]
		var lado := signf(z - 10.5)
		_poner("roca_est_musgo_3",x,z-lado*0.05,k,-0.19)
		_poner("roca_est_musgo_1",x+0.24,z+lado*0.08,k*0.58,-0.14)
		for i in 4:
			_poner("rocas_pequenas",x+rng.randf_range(-0.52,0.52),z+lado*rng.randf_range(-0.16,0.22),rng.randf_range(0.35,0.78),-0.04)
		for i in 3:
			_poner("juncos",x-0.32+rng.randf_range(-0.17,0.17),z-lado*rng.randf_range(0.02,0.18),rng.randf_range(0.38,0.8),-0.08)
		_poner("hierba_espesa",x,z+lado*0.26,0.8)
		_poner("flores_blancas",x+0.31,z+lado*0.33,0.75)
	for p in [[6.2,8.5,1.2],[7.15,8.1,0.8],[13.75,8.45,1.05],[14.7,8.1,0.82],[6.1,12.45,0.85]]:
		_poner("arbol_redondo",p[0],p[1],p[2])
		_poner("arbusto_flores",p[0]+0.35,p[1]+0.35,0.84)
		_poner("raices_secas",p[0],p[1],0.95)
	for p in [[7.8,12.6],[10.8,12.65],[9.8,8.9],[13.25,12.5],[8.2,14.1],[10.6,14.6]]:
		_poner("arbusto_flores",p[0],p[1],0.65)
		for i in 5:
			_poner("flores_amarillas" if i == 0 else "flores_blancas",p[0]+rng.randf_range(-0.5,0.5),p[1]+rng.randf_range(-0.35,0.35),rng.randf_range(0.45,0.92))

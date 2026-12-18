extends RefCounted
## 12/12/2026 (Pablo: «unas escaleras para acceder a la torre como en el concept»; referencia docs/capturas/monte_sumicio/referencia_estilizada_v2.png:
## la Torre sobre un cerro de granito, con una escalinata de piedra entre peñas).
## El cerro y las casillas de la escalinata están en el GridMap (herramientas/ampliar_pueblo_sumicio.gd): torre a planta 8 y escalinata en la
## columna 10, casillas (10,10) a 5, (10,9) a 6 y (10,8) a 7, hasta el rellano de la fila 7. Aquí se viste:
##   · PELDAÑOS de granito, cada uno a la altura a la que pisan los pies en su centro (la casilla más la rampa de PendientesSuelo3D que la
##     sube medio escalón en cada borde): así los pies van por encima de la piedra, no flotan ni se hunden.
##   · PEÑAS: rocas grandes a lo largo de las paredes del cerro (tapan el talud liso) y a los costados de la escalinata (el camino es la
##     escalinata, no los costados). Todas sólidas: no se atraviesan.
## `-- sumicio-sin-escalinata`: sin peldaños ni peñas (el cerro sigue estando).

static var activo: bool = not OS.get_cmdline_user_args().has("sumicio-sin-escalinata")

const S := 2.3
const X_ESCALINATA := 10
const FILA_RELLANO := 7
const FILA_PIE := 11                ## primera casilla del pueblo, a planta 4
const PELDANOS := 13
const ANCHO := 2.05                 ## m de cada peldaño (la casilla mide 2,3)
const GRANITO := "res://arte/suelo_meshy/empedrado_sumicio_granito.png"
const TINTE_PIEDRA := Color(0.62, 0.62, 0.60)    ## más oscura que el empedrado: que se lean los peldaños
const ASOMA := 0.07                 ## m que el peldaño queda por encima de los pies (la rampa del suelo lo tapaba)
## Bolo redondo, piedra baja y, menos, las de cara plana (de pie parecían menhires).
const ROCAS := ["res://arte/meshy/piezas/roca_est_0.glb", "res://arte/meshy/piezas/roca_est_3.glb", "res://arte/meshy/piezas/roca_est_1.glb",
	"res://arte/meshy/piezas/roca_est_2.glb"]
const REPARTO := [0, 0, 1, 1, 1, 2, 3]       ## índices de ROCAS para las peñas de las paredes
const TINTE_ROCA := Color(0.66, 0.80, 0.88)      ## las rocas de Meshy son pardo-rosadas: a granito gris (con 0,74 · 0,80 · 0,86 salían lila)
const ALTO_PARED := 1.5             ## desnivel (m) a partir del cual un borde del cerro lleva peñas (las lomas a 5 quedan a 1,55 del cerro)
const COSTADOS := [Vector2i(9, 8), Vector2i(11, 8), Vector2i(9, 9), Vector2i(11, 9)]
const SEMILLA := 1212

static var recuento := {}


static func montar(mundo: Node3D) -> void:
	if not activo:
		return
	var raiz := Node3D.new()
	raiz.name = "Escalinata"
	mundo.add_child(raiz)
	recuento = {"peldanos": 0, "penas": 0, "solidas": 0}
	_peldanos(raiz)
	_penas(raiz)
	print("Escalinata de la Torre: ", recuento)


static func _y(p: Vector3) -> float:
	return Terreno3D.y_pies(Terreno3D.celda_de(p)) + Terreno3D.realce_en(p)


## De la fila del pie (sur) a la del rellano (norte), en tramos iguales. La altura de cada uno, la de los pies en su centro;
## nunca más baja que la del anterior (la escalinata no baja nunca).
static func _peldanos(raiz: Node3D) -> void:
	var x := (X_ESCALINATA + 0.5) * S
	var z0 := float(FILA_PIE) * S + 0.4          # arranca un poco dentro de la casilla del pie
	var z1 := float(FILA_RELLANO + 1) * S        # borde sur del rellano
	var paso := (z0 - z1) / float(PELDANOS)
	var mat := StandardMaterial3D.new()
	if ResourceLoader.exists(GRANITO):
		mat.albedo_texture = load(GRANITO)
	mat.albedo_color = TINTE_PIEDRA
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.45
	mat.roughness = 0.95
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMILLA
	var y_antes := _y(Vector3(x, 0, z0 + 0.3))
	var fondo := y_antes - 0.6
	for i in PELDANOS:
		var za := z0 - paso * float(i)
		var zb := za - paso
		var y := maxf(_y(Vector3(x, 0, (za + zb) * 0.5)), y_antes)
		if i == PELDANOS - 1:
			y = maxf(y, _y(Vector3(x, 0, z1 - 0.3)))      # el último, a ras del rellano
		y_antes = y
		var caja := BoxMesh.new()
		var ancho := ANCHO + rng.randf_range(-0.12, 0.08)
		caja.size = Vector3(ancho, y - fondo + ASOMA, paso + 0.06)
		var mi := MeshInstance3D.new()
		mi.mesh = caja
		mi.material_override = mat
		raiz.add_child(mi)
		mi.global_position = Vector3(x + rng.randf_range(-0.05, 0.05), (y + ASOMA + fondo) * 0.5, (za + zb) * 0.5)
		mi.rotation.y = deg_to_rad(rng.randf_range(-1.5, 1.5))      # labrados a mano: ninguno del todo recto
		recuento["peldanos"] += 1


## Peñas en los bordes del cerro con desnivel de pared (cara a cara) y en los costados de la escalinata.
static func _penas(raiz: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMILLA + 1
	var escenas: Array[PackedScene] = []
	for r in ROCAS:
		if ResourceLoader.exists(r):
			escenas.append(load(r) as PackedScene)
	if escenas.is_empty():
		return
	var mats := {}
	var vistos := {}
	for z in range(0, FILA_PIE):
		for x in range(5, 17):
			var c := Vector2i(x, z)
			var alto := Terreno3D.y_pies(c)
			for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var o: Vector2i = c + v
				if not Terreno3D.en_mapa(o) or Terreno3D.es_vacio(o) or o.x == X_ESCALINATA and o.y >= FILA_RELLANO:
					continue
				var bajo := Terreno3D.y_pies(o)
				if alto - bajo < ALTO_PARED:
					continue
				# Al pie de la pared, en la casilla baja, pegada a ella: tapa el talud y asoma por encima del borde.
				var borde := Vector3((c.x + 0.5) * S + v.x * S * 0.5, bajo, (c.y + 0.5) * S + v.y * S * 0.5)
				for k in 2:
					var lado := Vector3(-v.y, 0, v.x) * rng.randf_range(-0.75, 0.75)
					var p := borde + Vector3(v.x, 0, v.y) * rng.randf_range(0.15, 0.55) + lado
					var tam := rng.randf_range(1.4, 2.2) * (alto - bajo) / 2.07
					_pena(raiz, escenas[mini(int(REPARTO[rng.randi() % REPARTO.size()]), escenas.size() - 1)], p, tam, rng, mats, true)
	for c in COSTADOS:
		var centro := Vector3((c.x + 0.5) * S, Terreno3D.y_pies(c), (c.y + 0.5) * S)
		_pena(raiz, escenas[0], centro + Vector3(rng.randf_range(-0.2, 0.2), -0.35, rng.randf_range(-0.3, 0.3)), rng.randf_range(1.7, 2.1), rng, mats, true)


static func _pena(raiz: Node3D, escena: PackedScene, p: Vector3, tam: float, rng: RandomNumberGenerator, mats: Dictionary, solida: bool) -> void:
	var roca := escena.instantiate() as Node3D
	raiz.add_child(roca)
	var mi := roca.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var bb := mi.get_aabb()
	var k := tam / maxf(bb.size.y, 0.01)
	roca.scale = Vector3.ONE * k
	roca.rotation.y = rng.randf() * TAU
	roca.global_position = p - Vector3(0, bb.position.y * k + 0.15, 0)
	for s in mi.mesh.get_surface_count():
		var orig := mi.mesh.surface_get_material(s)
		if orig == null:
			continue
		if not mats.has(orig):
			var conv: Material = Ocluso3D.convertir(orig)
			if conv is ShaderMaterial and (conv as ShaderMaterial).get_shader_parameter("color") is Color:
				(conv as ShaderMaterial).set_shader_parameter("color", ((conv as ShaderMaterial).get_shader_parameter("color") as Color) * TINTE_ROCA)
			elif conv is StandardMaterial3D:
				conv = conv.duplicate()
				(conv as StandardMaterial3D).albedo_color *= TINTE_ROCA
			mats[orig] = conv
		mi.set_surface_override_material(s, mats[orig])
	recuento["penas"] += 1
	if not solida:
		return
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Solido"
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	cuerpo.add_to_group("bloquea")
	var cs := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = maxf(bb.size.x, bb.size.z) * k * 0.42
	forma.height = 2.0
	cs.shape = forma
	cuerpo.add_child(cs)
	raiz.add_child(cuerpo)
	cuerpo.global_position = Vector3(p.x, p.y + 1.0, p.z)
	recuento["solidas"] += 1

extends Area3D
## Piezas provisionales de esta colección. No se registran en el catálogo global.
## Reciben impactos y pulsos reales; el controlador solo resuelve la reacción nueva.
var celda: Vector2i
var datos: Dictionary = {}
var control: Node
var material: StandardMaterial3D
var rotulo: Label3D
var revelada: bool = false
var quemada: bool = false
var mojada: bool = false
var cuerpo: MeshInstance3D
var revision_agua: float = 0.0


func preparar(p_datos: Dictionary, p_control: Node) -> void:
	datos = p_datos
	control = p_control
	celda = Vector2i(int(datos["celda"][0]), int(datos["celda"][1]))
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))
	name = String(datos["id"])


func _ready() -> void:
	collision_layer = Lanzador3D.CAPA_REACTIVO
	collision_mask = 0
	monitoring = false
	add_to_group(Pulso3D.GRUPO_PULSABLE)
	add_to_group(HechizoVivo.GRUPO_TOCA_AGUA)
	var tipo: String = String(datos["tipo"])
	var plano: bool = tipo in ["barro", "placa"]
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.7 if plano else 1.0, 0.3 if plano else 1.3, 1.7 if plano else 1.0)
	forma.shape = caja
	forma.position.y = caja.size.y * 0.5
	add_child(forma)
	cuerpo = MeshInstance3D.new()
	if plano:
		var m := BoxMesh.new()
		m.size = Vector3(1.9 if tipo == "barro" else 1.3, 0.12, 1.9 if tipo == "barro" else 1.3)
		cuerpo.mesh = m
		cuerpo.position.y = 0.08
	else:
		var m := CylinderMesh.new()
		m.height = 0.8
		m.top_radius = 0.50
		m.bottom_radius = 0.65
		cuerpo.mesh = m
		cuerpo.position.y = 0.4
	material = StandardMaterial3D.new()
	material.roughness = 0.85
	cuerpo.material_override = material
	add_child(cuerpo)
	rotulo = Label3D.new()
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.font_size = 30
	rotulo.outline_size = 8
	rotulo.pixel_size = 0.005
	rotulo.position.y = 0.23 if plano else 1.25
	rotulo.text = "" if tipo == "barro" else String(datos.get("texto", ""))
	add_child(rotulo)
	var color := Color(0.30, 0.57, 0.62)
	match tipo:
		"barro": color = Color(0.29, 0.22, 0.16)
		"mecha": color = Color(0.72, 0.58, 0.27)
		"planta": color = Color(0.32, 0.55, 0.20)
		"reliquia", "placa": color = Color(0.75, 0.57, 0.25)
		"eco": color = Color(0.41, 0.45, 0.49)
	if String(datos.get("color", "")) == "rojo": color = Color(0.68, 0.25, 0.21)
	cambiar_color(color)


func _process(delta: float) -> void:
	# Las losas reciben también el agua que llega por el suelo, no solo impactos
	# contra su diminuta caja de colisión (una flecha puede pasar por encima).
	if String(datos["tipo"]) != "barro" or revelada: return
	revision_agua += delta
	if revision_agua < 0.1 or Terreno3D.agua_sim == null: return
	revision_agua = 0.0
	if Terreno3D.agua_sim.profundidad_casilla(celda) > 0.005:
		control.recibir(String(datos["id"]), "agua")


func cambiar_color(color: Color, texto: String = "") -> void:
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.16
	if texto != "": rotulo.text = texto


func on_spell_hit(runa: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if control != null:
		control.recibir(String(datos["id"]), Objetos.elemento_de(runa), direccion, hechizo)


func spell_reacts(_runa: RuneData, _direccion: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> bool:
	return true


func on_pulso(pulso: Pulso3D) -> void:
	if control != null: control.recibir_pulso(String(datos["id"]), pulso)


func nivel_altura() -> int:
	return 0 if String(datos["tipo"]) in ["barro", "placa"] else 1


func punto_activacion() -> Vector3:
	return global_position + Vector3.UP * 0.4

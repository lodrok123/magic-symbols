class_name ObstaculoBalsa3D
extends Node3D
## 15/12/2026 · Obstáculos de la ruta de una balsa (concepto `carga_calado`, tanda `fisica_totk`). Van en una casilla del cauce:
##   · `viga_baja`: una viga apoyada en las dos orillas. Solo pasa por debajo la balsa que cala `limite` o más (la cargada).
##   · `vado`: un banco de piedras bajo el agua. Solo pasa por encima la balsa que cala `limite` o menos (la vacía).
## No tocan el agua ni bloquean la casilla: la balsa les pregunta antes de entrar (`deja_pasar`).

const VIGA: String = "res://arte/lostcave/piezas/lost_woodbeam_1.tscn"
const POSTE: String = "res://arte/meshy/trampas/piezas/poste_muescas.glb"
const PIEDRAS: Array[String] = ["res://arte/meshy/piezas/roca_rio_0.glb", "res://arte/meshy/piezas/roca_rio_1.glb", "res://arte/meshy/piezas/roca_rio_2.glb"]
const LIMITE_VIGA: float = 0.26
const LIMITE_VADO: float = 0.24

var tipo: String = "viga"           ## "viga" | "vado"
var celda: Vector2i
var limite: float = LIMITE_VIGA
var eje_x: bool = true              ## la viga va de oeste a este (cruza un cauce norte–sur); false: de norte a sur


func preparar(c: Vector2i, p_tipo: String, p_limite: float = 0.0, p_eje_x: bool = true) -> void:
	celda = c
	tipo = p_tipo
	eje_x = p_eje_x
	limite = p_limite if p_limite > 0.0 else (LIMITE_VIGA if tipo == "viga" else LIMITE_VADO)
	position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func deja_pasar(balsa: Balsa3D) -> bool:
	var cala: float = balsa.calado_efectivo()
	return cala >= limite if tipo == "viga" else cala <= limite


func _ready() -> void:
	add_to_group("obstaculos_balsa")
	if tipo == "viga":
		_montar_viga()
	else:
		_montar_vado()


func _modelo(ruta: String, medida: float, eje: int) -> Node3D:
	if not ResourceLoader.exists(ruta):
		return null
	var m: Node3D = (load(ruta) as PackedScene).instantiate()
	var caja: AABB = Pulsador3D.aabb_de(m)
	var k: float = medida / maxf(caja.size[eje], 0.001)      # escala uniforme
	m.scale = Vector3.ONE * k
	m.position = -caja.get_center() * k
	var apoyo := Node3D.new()
	apoyo.add_child(m)
	add_child(apoyo)
	return apoyo


func _montar_viga() -> void:
	var lado := Vector2i(1, 0) if eje_x else Vector2i(0, 1)
	var s: float = Terreno3D.casilla
	# Altura de las orillas sobre el fondo del cauce: la viga descansa en ellas.
	var y_orilla: float = maxf(Terreno3D.y_pies(celda + lado), Terreno3D.y_pies(celda - lado)) - Terreno3D.y_pies(celda)
	var y_viga: float = maxf(y_orilla, 0.3) + 0.2
	var viga: Node3D = _modelo(VIGA, s * 1.25, 1)             # el modelo es un madero de pie: se tumba
	if viga != null:
		viga.rotation = Vector3(0.0, 0.0, PI * 0.5) if eje_x else Vector3(PI * 0.5, 0.0, 0.0)
		viga.position.y = y_viga
	else:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(s * 1.25, 0.25, 0.25) if eje_x else Vector3(0.25, 0.25, s * 1.25)
		mi.mesh = b
		mi.position.y = y_viga
		add_child(mi)
	# La franja de calado, la misma de la balsa, como un collar en la viga.
	var marca := MeshInstance3D.new()
	marca.name = "MarcaCalado"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.38, 0.38) if eje_x else Vector3(0.38, 0.38, 0.5)      # un collar en el centro: se ve desde arriba
	marca.mesh = bm
	var rojo := StandardMaterial3D.new()
	rojo.albedo_color = Balsa3D.MARCA
	rojo.roughness = 0.8
	marca.material_override = rojo
	marca.position.y = y_viga
	add_child(marca)
	for signo in [-1.0, 1.0]:
		var poste: Node3D = _modelo(POSTE, 0.55, 1)
		if poste != null:
			poste.position = Vector3(lado.x, 0.0, lado.y) * s * 0.56 * signo + Vector3(0.0, y_viga - 0.3, 0.0)


func _montar_vado() -> void:
	var sitios: Array = [Vector3(-0.45, 0.0, -0.3), Vector3(0.4, 0.0, -0.1), Vector3(-0.05, 0.0, 0.45)]
	for i in range(sitios.size()):
		var r: Node3D = _modelo(PIEDRAS[i % PIEDRAS.size()], 0.7, 0)
		if r != null:
			r.position = sitios[i] + Vector3(0.0, 0.08, 0.0)
			r.rotation.y = 1.3 * float(i)

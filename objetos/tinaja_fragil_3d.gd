extends Area3D
## Apoyo consumible: cualquier hechizo o explosión rompe el recipiente.
## El derrame usa agua de verdad y los contratos del mundo; no reconoce glifos.
## Se distingue de la tinaja-fuente `u`: esta se vacía una vez, sin canal ni llave.
signal derramada

const AGUA: RuneData = preload("res://nucleo/water_rune.tres")
const RADIO_CAS: float = 1.5
const VOLUMEN: float = 0.24
const GRUPO: String = "tinajas_fragiles"
var celda: Vector2i
var rota: bool = false
var alcanzadas: Array = []
var _preparada: bool = false
var _visual: Node3D


func preparar(c: Vector2i) -> void:
	celda = c
	position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	Terreno3D.bloquear_celda(c)
	_preparada = true


func _ready() -> void:
	add_to_group(GRUPO)
	add_to_group("explosionable")
	monitoring = false
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.7, 0.85, 0.7)
	forma.shape = caja
	forma.position.y = 0.425
	add_child(forma)
	# Provisional: cerámica azul, boca abierta y agua visible; no se confunde con pólvora.
	_visual = Node3D.new()
	add_child(_visual)
	var cuerpo := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.26
	cilindro.bottom_radius = 0.35
	cilindro.height = 0.8
	cuerpo.mesh = cilindro
	cuerpo.position.y = 0.4
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.48, 0.65)
	material.roughness = 0.45
	cuerpo.material_override = material
	_visual.add_child(cuerpo)
	var boca := MeshInstance3D.new()
	var aro := TorusMesh.new()
	aro.inner_radius = 0.23
	aro.outer_radius = 0.3
	boca.mesh = aro
	boca.position.y = 0.81
	boca.material_override = material
	_visual.add_child(boca)
	var agua := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.23
	disco.bottom_radius = 0.23
	disco.height = 0.015
	agua.mesh = disco
	agua.position.y = 0.805
	var azul := StandardMaterial3D.new()
	azul.albedo_color = Color(0.3, 0.85, 0.95)
	azul.roughness = 0.12
	agua.material_override = azul
	_visual.add_child(agua)


func on_spell_hit(runa: RuneData, _direccion: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> void:
	if runa != null:
		romper()


func spell_reacts(runa: RuneData, _direccion: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> bool:
	return runa != null and not rota


func recibir_explosion(_punto: Vector3) -> void:
	romper()


func push(_fuerza: Vector3) -> void:
	romper()


## Un bloqueo alcanzado recibe el agua pero la detiene. No salpica tras muros
## ni a otro piso: el agua sigue el suelo, no un círculo que atraviesa paredes.
static func celdas_del_derrame(desde: Vector2i) -> Array:
	var vistas: Dictionary = {desde: true}
	var cola: Array = [desde]
	var salida: Array = []
	var i: int = 0
	var nivel: int = Terreno3D.altura_en(desde)
	while i < cola.size():
		var c: Vector2i = cola[i]
		i += 1
		if not Terreno3D.en_mapa(c) or Terreno3D.letra_de(c) == "#" or Terreno3D.altura_en(c) != nivel:
			continue
		salida.append(c)
		if c != desde and Terreno3D.bloqueada(c):
			continue
		for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var n: Vector2i = c + d
			if not vistas.has(n) and Vector2(n - desde).length() <= RADIO_CAS:
				vistas[n] = true
				cola.append(n)
	return salida


static func agua_sin_dano() -> Hechizo:
	var h: Hechizo = Hechizo.construir(AGUA, {})
	h.dano = 0.0
	h.dano_periodico = 0.0
	h.fuerza_golpe = 0.0
	h.empuje = 0.0
	return h


func romper() -> void:
	if rota or not is_inside_tree():
		return
	rota = true                              # antes de avisar: una cadena no la vacía dos veces
	Sfx.play(self, "tinaja_rompe")          # 6/12 revisión SFX H06: una rotura por tinaja (el guardia de `rota` impide la segunda)
	collision_layer = 0
	Terreno3D.liberar_celda(celda)
	preload("res://enemigos/audicion_sala.gd").emitir(self, "tinaja", global_position, 4.0)
	if _visual != null:
		_visual.hide()
	alcanzadas = celdas_del_derrame(celda)
	for c in alcanzadas:
		var punto: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		Mundo3D.aplicar_accion(AccionElemental.nueva("agua", punto, 0.0, VOLUMEN / maxf(1, alcanzadas.size())))
	var vistos: Dictionary = {}
	var agua: Hechizo = agua_sin_dano()
	for grupo in ["combate3d", "reactivo3d", "barriles_polvora", MuroAgrietado3D.GRUPO_MURO]:
		for n in get_tree().get_nodes_in_group(grupo):
			if not (n is Node3D) or n == self or vistos.has(n) or not n.has_method("on_spell_hit"):
				continue
			vistos[n] = true
			if not alcanzadas.has(Terreno3D.celda_de(n.global_position)) or absf(n.global_position.y - global_position.y) > Terreno3D.ALTO_NIVEL * 0.5:
				continue
			# Cada receptor conserva su regla: barro se ablanda, brasa se rompe,
			# madera mojada no prende y un limo de agua absorbe el agua.
			n.on_spell_hit(AGUA, n.global_position - global_position, agua)
	derramada.emit()


func _exit_tree() -> void:
	if _preparada and not rota:
		Terreno3D.liberar_celda(celda)

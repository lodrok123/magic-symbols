extends "res://objetos/pieza_reactiva_3d.gd"
## Componente colocable para puzles. La escena decide su dibujo; este nodo
## expone el mismo contrato de runas y un inventario guardable.
signal cambio
const Inventario = preload("res://nucleo/materiales/inventario_elemental.gd")
const Capas = preload("res://nucleo/materiales/liquidos_estratificados.gd")
@export_enum("condensacion","baba","capas") var modo: String = "condensacion"
var inventario = Inventario.new()
var liquidos = Capas.new()
var ocupacion: Callable
var solido: CollisionShape3D

func _ready() -> void:
	if modo=="condensacion": inventario.baba=0
	elif modo=="baba": inventario.agua=0
	else:
		inventario.agua=0
		inventario.baba=0
	collision_layer = 1 << 8
	collision_mask = 0
	monitoring=false
	monitorable=true
	var receptor := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size=Vector3(2,1.2,2)
	receptor.shape=caja
	receptor.position.y=0.65
	add_child(receptor)
	# La colisión del tapón se separa de la superficie receptora de hechizos.
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer=1
	add_child(cuerpo)
	solido=CollisionShape3D.new()
	solido.shape=caja
	solido.position.y=0.65
	cuerpo.add_child(solido)
	solido.disabled=inventario.solido<=0

func ocupada() -> bool:
	if ocupacion.is_valid(): return bool(ocupacion.call())
	if not is_inside_tree(): return false
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape=solido.shape
	q.transform=solido.global_transform
	q.exclude=[get_rid(),solido.get_parent().get_rid()]
	q.collision_mask=0xFF # cuerpos, excluyendo la capa de reactivos.
	return not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func spell_reacts(runa: RuneData, _dir: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> bool:
	return runa!=null and (runa.tags.has("calor") or runa.tags.has("frio") or runa.tags.has("tierra"))

func on_spell_hit(runa: RuneData, _dir: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> void:
	if not spell_reacts(runa): return
	if modo=="condensacion":
		if runa.tags.has("calor"): inventario.evaporar(2)
		if runa.tags.has("frio"): inventario.condensar(2)
	elif modo=="baba":
		if runa.tags.has("calor"): inventario.secar(ocupada())
		if runa.tags.has("tierra"): inventario.romper()
	if is_instance_valid(solido): solido.set_deferred("disabled",inventario.solido<=0)
	cambio.emit()

func a_dic() -> Dictionary:
	return {"modo":modo,"inventario":inventario.guardar(),"liquidos":liquidos.guardar()}

func desde_dic(d: Dictionary) -> bool:
	if d.get("modo","") not in ["condensacion","baba","capas"]: return false
	var inv := Inventario.new()
	var capas := Capas.new()
	if not (d.get("inventario") is Dictionary) or not inv.cargar(d.inventario): return false
	if not (d.get("liquidos") is Dictionary) or not capas.cargar(d.liquidos): return false
	modo=d.modo
	inventario=inv
	liquidos=capas
	if is_instance_valid(solido): solido.set_deferred("disabled",inventario.solido<=0)
	cambio.emit()
	return true

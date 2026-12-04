extends Node3D
## Un crepitar compartido para el cuerpo y sus enredaderas; un bucle de bebida interrumpible.
var fuego: Node = null
var bebida: Node = null

func _process(_delta: float) -> void:
	actualizar()

func actualizar() -> void:
	var c: Node3D = get_parent() as Node3D
	if c == null or bool(c.get("muerto")):
		parar_bebida()
		_apagar_fuego()
		return
	var arde: bool = float(c.get("quemando")) > 0.0
	var puntos: Array[Vector3] = []
	if arde:
		puntos.append(c.global_position)
	else:
		for v in c.get("_vides"):
			if is_instance_valid(v) and v.fase in [Enredadera3D.Fase.ARDIENDO, Enredadera3D.Fase.QUEMADA]:
				puntos.append(v.global_position)
	if puntos.is_empty():
		_apagar_fuego()
	else:
		if not is_instance_valid(fuego):
			fuego = Sfx.bucle(self, "elemental_arde")
		if is_instance_valid(fuego):
			var centro: Vector3 = Vector3.ZERO
			for p in puntos:
				centro += p
			fuego.set("global_position", centro / float(puntos.size()))
			fuego.set("volume_db", Sfx.db_de("arde_bucle") if arde else Sfx.db_de("elemental_arde"))
	if is_instance_valid(bebida):
		bebida.set("global_position", c.global_position)

func empezar_bebida() -> void:
	if not is_instance_valid(bebida):
		bebida = Sfx.bucle(self, "elemental_beber")

func parar_bebida() -> void:
	if is_instance_valid(bebida):
		Sfx.parar(bebida)
	bebida = null

func _apagar_fuego() -> void:
	if is_instance_valid(fuego):
		Sfx.parar(fuego)
	fuego = null

func _exit_tree() -> void:
	# Retirar la escena no debe dejar reproductores en la raíz ni producir un final.
	for p in [fuego, bebida]:
		if is_instance_valid(p):
			p.call("stop")
			p.queue_free()

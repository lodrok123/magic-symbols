extends Node3D
## Campo visual acotado: usa nuestro transporte, no reimplementa el solver Norn.
const Campo = preload("res://mundo/campo_gas_3d.gd")
const Visual = preload("res://presentacion/elementos/gas_visual_3d.gd")
const Materiales = preload("res://presentacion/elementos/norn/materiales.gd")
var campo: RefCounted
var visual: MeshInstance3D
var edad: float = 0.0
var duracion: float = 3.0
var permanente: bool = false

func preparar(escala: float = 1.0, toxico: bool = false, norn: bool = true) -> void:
	campo=Campo.new()
	campo.configurar(Vector3i(12,12,12),0.12*escala,Vector3(-0.72,0,-0.72)*escala)
	campo.viento=Vector3(0.08,0.35,0)*escala
	campo.disipacion=0.25
	for z in range(12):
		for y in range(12):
			for x in range(12):
				var p: Vector3 = (Vector3(x,y,z)+Vector3.ONE*.5)/12.0
				var distancia: float = ((p-Vector3(.5,.32,.5))/Vector3(.32,.23,.32)).length_squared()
				if distancia<1.0: campo.anadir(campo.origen+(Vector3(x,y,z)+Vector3.ONE*.5)*campo.lado,3.0*pow(1.0-distancia,2))
	visual=Visual.new()
	add_child(visual)
	visual.enlazar(campo)
	if norn:
		visual.material=Materiales.gas(toxico)
		visual.material_override=visual.material
	else:
		visual.material=ShaderMaterial.new()
		visual.material.shader=Visual.SH
		visual.material_override=visual.material
		if toxico: visual.material.set_shader_parameter("color_gas",Color(.34,.75,.12))
	visual.actualizar(0)

func _process(dt: float) -> void:
	if campo==null: return
	edad+=dt
	if not permanente:
		campo.paso(dt)
		if visual.material.shader==Materiales.GAS: visual.material.set_shader_parameter("visibilidad",clampf((duracion-edad)/0.6,0,1))
	visual.actualizar(dt)
	if not permanente and edad>=duracion: queue_free()

extends "res://presentacion/agua_metaballs_3d.gd"
## Usa el compositor y shader de gotas existentes con posiciones CPU
## compartidas. Así ambos lados dibujan exactamente las mismas partículas.
var manchas: MultiMeshInstance3D


func _ready() -> void:
	super._ready()
	RenderingServer.viewport_set_measure_render_time(_vp.get_viewport_rid(),true)
	manchas=MultiMeshInstance3D.new()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=_malla_gota
	mm.instance_count=64
	mm.visible_instance_count=0
	manchas.multimesh=mm
	manchas.layers=1 << (capa_gotas-1)
	add_child(manchas)


func viewport_densidad() -> SubViewport:
	return _vp


func actualizar_banco() -> void:
	_process(0.0)


func poner(posiciones:Array[Vector3],radio:float)->void:
	manchas.multimesh.visible_instance_count=posiciones.size()
	for i in range(posiciones.size()):
		manchas.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*radio*2.0),posiciones[i]))


func _process(_delta:float)->void:
	if _vp==null: return
	_ajustar_camara()
	_vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	_capa.visible=true


func _marcar(nodo)->void:
	# Cada comparador tiene un World3D distinto. No crear gemelas de los
	# objetos del otro lado ni alterar sus máscaras de visibilidad.
	if not is_instance_valid(nodo) or not (nodo is Node3D): return
	if camara==null or nodo.get_world_3d()!=camara.get_world_3d(): return
	super._marcar(nodo)

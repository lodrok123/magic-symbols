extends Node3D
## Lotes visuales alternativos. Las piezas físicas siguen siendo las de Bosque 01.
const ARBOLES := [
	preload("res://arte/cabana_guardabosques/godot/arbol_viejo_frondoso.glb"),
	preload("res://arte/cabana_guardabosques/godot/arbol_hoja_alto.glb"),
	preload("res://arte/cabana_guardabosques/godot/arbol_hoja_ancho.glb")]
const MATAS := [
	preload("res://arte/meshy/piezas/helecho_ancho.glb"),
	preload("res://arte/meshy/piezas/planta_hojas.glb")]
const TONOS := [Color("60823e"),Color("426f41"),Color("739445"),Color("548139"),Color("688a42")]
const Detalle := preload("res://presentacion/acabado_bosque/pintado/cabana_detalle.gd")
var detalle := Detalle.new()
var cantidades := [0,0,0,0,0]

func preparar(lugar, verdes: String) -> void:
	visible = false
	detalle.textura = lugar._acabado_bosque.luz.ruido
	var modelos := []
	for escena in ARBOLES+MATAS:
		var nodo: Node3D = escena.instantiate()
		var partes := []
		lugar._mallas_de(nodo,Transform3D.IDENTITY,partes)
		nodo.free()
		var caja := _limites(partes)
		var indice := modelos.size()
		for parte in partes:
			var mesh := Ocluso3D.malla_con_hueco(parte[0])
			parte[0] = mesh
			for i in mesh.get_surface_count():
				var mat := mesh.surface_get_material(i) as ShaderMaterial
				if not mat:
					continue
				Ocluso3D.poner_viento(mat,.23 if indice<3 else .48,mesh)
				mat.set_shader_parameter("paleta_copa",TONOS[indice])
				mat.set_shader_parameter("fuerza_paleta_copa",.72)
				detalle._registrar(mat,mat.shader,Detalle.BOSQUE+verdes,"hojas")
		modelos.append([partes,caja])
	detalle.aplicar(true)
	var grupos := {}
	for id in ["arbol_redondo","arbol_redondo_2","arbusto"]:
		if not lugar._lotes.has(id):
			continue
		var anterior := _limites(lugar._plantilla(id))
		var arbol: bool = id!="arbusto"
		for t: Transform3D in lugar._lotes[id]:
			var celda := Terreno3D.celda_de(t.origin)
			var semilla := absi(hash(celda))
			var k := semilla%3 if arbol else 3+semilla%2
			var caja: AABB = modelos[k][1]
			var ancho := maxf(anterior.size.x,anterior.size.z)
			var radio := maxf(caja.size.x,caja.size.z)
			var escala := minf(anterior.size.y/caja.size.y,ancho*1.12/radio) if arbol else ancho*1.09/radio
			var pie := Vector3(caja.get_center().x,caja.position.y,caja.get_center().z)
			var base := Basis.from_scale(Vector3.ONE*escala)
			if not arbol:
				base.y *= clampf(anterior.size.y*.91/(caja.size.y*escala),.72,1.34)
			var lote := Vector3i(celda.x/7,celda.y/7,k)
			if not grupos.has(lote):
				grupos[lote] = []
			grupos[lote].append(t*Transform3D(base,-(base*pie)))
			cantidades[k] += 1
		print("HOJAS base ",id," ",anterior.size)
	for lote in grupos:
		var lista: Array = grupos[lote]
		for parte in modelos[lote.z][0]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = parte[0]
			mm.instance_count = lista.size()
			for i in lista.size():
				mm.set_instance_transform(i,lista[i]*parte[1])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			if lote.z>=3:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
	print("HOJAS copias ",cantidades," lotes ",get_child_count()," materiales ",detalle.nuevos.size())

func _limites(partes: Array) -> AABB:
	var caja := AABB()
	for parte in partes:
		var limite: AABB = parte[1]*parte[0].get_aabb()
		caja = limite if caja.size==Vector3.ZERO else caja.merge(limite)
	return caja

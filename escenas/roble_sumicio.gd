extends RefCounted
## Atlas común de Monte Sumicio. Se conserva el tinte pintado en cada vértice.
## La madera ocupa el cuadrante inferior izquierdo. El resto son tejidos, barro y metal.
const ROBLE:=preload("res://arte/cumbre_sumicio/roble_miel.png")

static func pulir(m:StandardMaterial3D)->void:
	m.albedo_texture=ROBLE
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness=.81
	m.metallic_specular=.28

static func barda(malla:MeshInstance3D)->void:
	# La armadura conserva su dibujo, sus cuerdas y el acolchado de paja originales.
	# La copia local evita cambiar al verraco de combate.
	for i in malla.mesh.get_surface_count():
		var base:=malla.mesh.surface_get_material(i) as StandardMaterial3D
		if base==null:continue
		var m:=base.duplicate() as StandardMaterial3D
		m.albedo_color*=Color("efd3bc")
		m.roughness=.85
		m.metallic_specular=.26
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		malla.set_surface_override_material(i,m)

static func tabla(tabla_base:BoxMesh,semilla:float)->ArrayMesh:
	# Seguir la longitud del tablón en todas las caras. Las testas reciben un corte corto.
	var datos:=tabla_base.get_mesh_arrays()
	var puntos:PackedVector3Array=datos[Mesh.ARRAY_VERTEX]
	var normales:PackedVector3Array=datos[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=datos[Mesh.ARRAY_TEX_UV]
	var tam:=tabla_base.size
	var largo:=tam.max_axis_index()
	var escala:=.418/maxf(tam[largo],.94)
	for j in puntos.size():
		var p:=puntos[j]
		var normal:=normales[j].abs().max_axis_index()
		var u:=largo if normal!=largo else (normal+1)%3
		var v:=3-u-normal
		var margen:=maxf(.0,.211-.55*tam[v]*escala)
		var corte:=margen*sin(semilla+float(normal)*2.12)
		uv[j]=Vector2(.25+p[u]*escala,.75+corte+p[v]*escala*1.1)
	datos[Mesh.ARRAY_TEX_UV]=uv
	var forma:=ArrayMesh.new()
	forma.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos)
	return forma

extends MultiMeshInstance3D

# Una mata compartida por todos los grupos. El nervio separa las dos caras de cada hoja.
func crear(raiz: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var eje := Vector3.FORWARD.rotated(Vector3.UP,i*2.4)
		var lado := eje.cross(Vector3.UP)
		var largo := .79+.28*sin(i*1.7)
		var alto := 1.08-largo*.48
		for j in 10:
			var t := .16+j*.084
			var origen := eje*largo*t+Vector3.UP*alto*sin(t*2.4)
			var punta := eje*largo*(t+.09)+Vector3.UP*alto*sin((t+.09)*2.4)
			var tono := Color("20604a").lerp(Color("8eb550"),t*.68)
			_triangulo(st,origen-lado*.014,origen+lado*.014,punta+lado*.01,tono)
			_triangulo(st,origen-lado*.014,punta+lado*.01,punta-lado*.01,tono)
			for signo in [-1,1]:
				var fin: Vector3 = origen+(lado*signo*.255+eje*.12-Vector3.UP*.055)*sin(t*PI)
				var centro := origen.lerp(fin,.5)+Vector3.UP*.043
				var ancho := (punta-origen)*.64
				for k in [-1,1]:
					var borde: Vector3 = centro+ancho*k-Vector3.UP*.028
					var color := tono*(.77 if k<0 else 1.)
					_triangulo(st,origen,centro,borde,color)
					_triangulo(st,centro,fin,borde,color)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = Color(.54,.78,.74)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .96
	mat.emission_enabled = true
	mat.emission = Color("09271f")
	st.set_material(mat)
	st.generate_normals()
	var puntos := [Vector3(-4.3,1.4,.62),Vector3(-2.87,.88,.84),Vector3(2.55,1.15,.48),
		Vector3(5.83,.91,.85),Vector3(-6.95,1.38,3.8),Vector3(7.5,1.48,4.6),
		Vector3(-3.58,1.65,11.18),Vector3(3.54,1.55,11.16),Vector3(3.47,.54,7.85)]
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = st.commit()
	multimesh.instance_count = puntos.size()
	for i in puntos.size():
		var p: Vector3 = puntos[i]
		var pos := Vector3(raiz.x+p.x,Terreno3D.alto_suelo-.04,raiz.y+p.z)
		multimesh.set_instance_transform(i,Transform3D(Basis(Vector3.UP,i*1.7).scaled(Vector3.ONE*p.y),pos))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _triangulo(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
	color.a = 1.
	st.set_color(color)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

extends SceneTree
# Uso: --headless --script res://herramientas/separar_oficios_sumicio.gd -- botica.glb gremio.glb
# Para las láminas triples: -- pan.glb cosecha.glb pallozas
# Para la Torre Verde: -- aula.glb herbario_corregido.glb celdas.glb torre
# Biblioteca y despacho: -- biblioteca.glb marimanta.glb archivo
const ARCHIVO = [["escalerilla","cartografia","vestigios"],["escritorio_curvo","armilar","correcciones"]]
const TORRE = [["pizarra","globo","tablillas"],["tinteros","prensa","cuaderno"],["perchero","morral","mesilla"]]
const TRIOS = [["hogazas","amasado","ordeno"],["henil","rueca","lanas"]]
const DIR = "res://arte/meshy/piezas/sumicio_oficios_"
const PARES = [["botica", "mortero"], ["balanza", "muestrario"]]

func _initialize():
	var args := OS.get_cmdline_user_args()
	var grupos := PARES
	if args.size() == 3 and args[2] == "pallozas":
		grupos = TRIOS
	elif args.size() == 4 and args[3] == "torre":
		grupos = TORRE
	elif args.size() == 3 and args[2] == "archivo":
		grupos = ARCHIVO
	elif args.size() != 2:
		quit(1)
		return
	for i in grupos.size():
		var gltf := GLTFDocument.new()
		var state := GLTFState.new()
		state.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
		if gltf.append_from_file(args[i],state) != OK:
			quit(1)
			return
		var escena := gltf.generate_scene(state)
		var modelo: MeshInstance3D = escena.find_children("*","MeshInstance3D",true,false)[0]
		var material: StandardMaterial3D = modelo.mesh.surface_get_material(0)
		var ruta: String = DIR + grupos[i][0] + "_material.res"
		var texturas := {}
		for prop in ["albedo_texture","normal_texture","metallic_texture","roughness_texture"]:
			if material.get(prop) == null:
				continue
			var original = material.get(prop)
			if texturas.has(original):
				material.set(prop,texturas[original])
				continue
			var img: Image = material.get(prop).get_image()
			if img.is_compressed():
				img.decompress()
			img.generate_mipmaps()
			var tex := PortableCompressedTexture2D.new()
			tex.keep_compressed_buffer = true
			tex.create_from_image(img,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
			texturas[original] = tex
			material.set(prop,tex)
		if ResourceSaver.save(material,ruta) != OK:
			quit(1)
			return
		var arrays := modelo.mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var total := 0
		for lado in grupos[i].size():
			total += extraer(arrays,grupos[i].size(),lado,grupos[i][lado],load(ruta))
		escena.free()
		if total != indices.size():
			quit(1)
			return
	quit()

func columna(x: float, cantidad: int) -> int:
	# Bandas vacías entre piezas en las coordenadas originales de Meshy.
	if cantidad == 2:
		return int(x>0)
	return int(x > -.18) + int(x > .19)

func extraer(a: Array,cantidad: int,lado: int,nombre: String,mat: Material) -> int:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var destino: Array = []
	destino.resize(Mesh.ARRAY_MAX)
	var mapa := {}
	var idx := PackedInt32Array()
	var caja := AABB()
	for k in range(0,ix.size(),3):
		if columna(v[ix[k]].x,cantidad) != lado:
			continue
		for j in 3:
			var id := ix[k+j]
			if columna(v[id].x,cantidad) != lado:
				push_error("Triángulo partido en "+nombre)
				return -1
			if not mapa.has(id):
				caja = AABB(v[id],Vector3.ZERO) if mapa.is_empty() else caja.expand(v[id])
				mapa[id] = mapa.size()
			idx.append(mapa[id])
	var pie := caja.get_center()
	pie.y = caja.position.y
	for canal in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV]:
		if a[canal] == null:
			continue
		var datos = a[canal].slice(0,0)
		for id in mapa:
			if canal == Mesh.ARRAY_TANGENT:
				for j in 4:
					datos.append(a[canal][4*id+j])
			elif canal == Mesh.ARRAY_VERTEX:
				datos.append(v[id]-pie)
			else:
				datos.append(a[canal][id])
		destino[canal] = datos
	destino[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,destino)
	mesh.surface_set_material(0,mat)
	print(nombre," ",mesh.get_aabb()," tris ",idx.size()/3)
	if ResourceSaver.save(mesh,DIR+nombre+".res",ResourceSaver.FLAG_COMPRESS) != OK:
		return -1
	return idx.size()


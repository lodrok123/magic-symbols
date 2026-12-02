extends SceneTree
## ESTANDARTES PROPIOS (3/12/2026, Pablo: «Sí, el estandarte»): el pendón de Gondemunde con el trisquel, que no viene en ningún pack.
## La tela es una malla generada aquí (una rejilla con pliegues suaves) con la textura que dibuja tools/dibujar_estandarte.py; cuelga de una vara de
## madera con dos soportes. Sin escalas: la pieza sale ya con su tamaño (regla de Pablo: los assets no se deforman).
##
## Deja arte/piezas/estandarte_trisquel.tscn. Se cuelga en la casilla del MURO, pegado a su cara sur, igual que los faroles:
##   ; atrezo estandarte_trisquel x y dz=0.42
##
## Uso:  Godot --headless --path . -s res://herramientas/generar_estandartes.gd
const FUENTE: String = "res://arte/estandartes/fuente/"
const DESTINO_TEX: String = "res://arte/estandartes/"
const DESTINO_PIEZAS: String = "res://arte/piezas/"
const ANCHO: float = 0.62         ## u de ancho de la tela (el muro mide 2,3 de ancho y 1,72 de alto)
const LARGO: float = 1.15         ## u de caída
const ALTO_VARA: float = 1.56     ## altura de la vara sobre el suelo
const SEPARA: float = 0.07        ## u que la tela se separa del muro
const MADERA: Color = Color(0.30, 0.21, 0.14)
const HIERRO: Color = Color(0.13, 0.13, 0.14)


func _init() -> void:
	var ruta: String = ProjectSettings.globalize_path(FUENTE + "estandarte_trisquel_D.png")
	if not FileAccess.file_exists(ruta):
		print("FALLO  falta la tela (pasa antes tools/dibujar_estandarte.py)")
		quit()
		return
	var img := Image.load_from_file(ruta)
	img.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(img), DESTINO_TEX + "estandarte_trisquel_D.res")
	var tex: Texture2D = load(DESTINO_TEX + "estandarte_trisquel_D.res") as Texture2D

	var raiz := Node3D.new()
	raiz.name = "estandarte_trisquel"
	raiz.set_meta("id", "estandarte_trisquel")
	raiz.set_meta("bloquea", false)
	raiz.set_meta("reactivo", false)
	raiz.set_meta("inflamable", true)
	raiz.set_meta("categoria", "atrezo")

	var tela := MeshInstance3D.new()
	tela.name = "tela"
	tela.mesh = _malla_tela()
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = tex
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mt.alpha_scissor_threshold = 0.5
	mt.roughness = 0.95
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tela.material_override = mt
	tela.position = Vector3(0, ALTO_VARA, SEPARA)
	raiz.add_child(tela)

	# la vara, con un pomo en cada punta, y dos soportes de hierro que la sujetan al muro
	var vara := CylinderMesh.new()
	vara.top_radius = 0.026
	vara.bottom_radius = 0.026
	vara.height = ANCHO + 0.22
	vara.radial_segments = 8
	_pieza(raiz, "vara", vara, MADERA, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, ALTO_VARA, SEPARA)))
	for lado in [-1.0, 1.0]:
		var pomo := SphereMesh.new()
		pomo.radius = 0.045
		pomo.height = 0.09
		pomo.radial_segments = 8
		pomo.rings = 4
		_pieza(raiz, "pomo", pomo, MADERA, Transform3D(Basis.IDENTITY, Vector3(lado * (ANCHO * 0.5 + 0.11), ALTO_VARA, SEPARA)))
		var soporte := BoxMesh.new()
		soporte.size = Vector3(0.035, 0.035, SEPARA + 0.05)
		_pieza(raiz, "soporte", soporte, HIERRO, Transform3D(Basis.IDENTITY, Vector3(lado * (ANCHO * 0.5 + 0.04), ALTO_VARA - 0.02, SEPARA * 0.5)))

	for h in raiz.get_children():
		h.owner = raiz
	var ps := PackedScene.new()
	ps.pack(raiz)
	var err: int = ResourceSaver.save(ps, DESTINO_PIEZAS + "estandarte_trisquel.tscn")
	raiz.free()
	print("%s  estandarte_trisquel  %.2f x %.2f u" % ["OK    " if err == OK else "FALLO ", ANCHO, LARGO])
	quit()


func _pieza(raiz: Node3D, nombre: String, malla: Mesh, color: Color, xf: Transform3D) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = malla
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	mi.material_override = m
	mi.transform = xf
	raiz.add_child(mi, true)


## La tela: rejilla que cuelga desde y = 0 hacia abajo, con pliegues verticales que crecen según baja (arriba la sujeta la vara).
func _malla_tela() -> ArrayMesh:
	const NX: int = 10
	const NY: int = 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(NY + 1):
		var v: float = float(j) / NY
		for i in range(NX + 1):
			var u: float = float(i) / NX
			var pliegue: float = sin(u * TAU * 1.5 + 0.6) * 0.035 * v + sin(u * TAU * 3.0 + v * 2.0) * 0.008 * v
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3((u - 0.5) * ANCHO, -v * LARGO, pliegue + 0.02 * v))
	for j in range(NY):
		for i in range(NX):
			var a: int = j * (NX + 1) + i
			var b: int = a + 1
			var c: int = a + NX + 1
			var d: int = c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(d); st.add_index(c)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

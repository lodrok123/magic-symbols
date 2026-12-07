extends SceneTree
## ICONOS DE INVENTARIO DE LAS PLANTAS DEL PACK (7/12 (MS-303)): nenúfar y espadaña, objetos nuevos del 3/12 que la bolsa dibujaba con la forma «hoja».
## Mismo estilo que los iconos de setas aprobados el 1/12 («render 3D brillante, saturación bajada para casar con los 3D del juego»): aquí el render es
## el propio modelo del mundo (`Recolectable3D.MODELO_PACK`, Stylescape HD) con luz clara y algo de brillo, fondo transparente, y después se le baja la
## saturación y se aclara un poco el valor con la misma cuenta que `ajustar.py` de las setas (s × objetivo/actual, v ^ gamma). Escribe `arte/iconos/<id>.png`
## de 256×256 con margen, que `Objetos.icono` / `BolsaUI.dibujar_objeto` usan solos. NECESITA VENTANA y el pack en esta máquina (arte/stylescape_hd, fuera de git):
##   godot --path . --script res://herramientas/captura_iconos_pack.gd
## Después hay que reimportar (`godot --headless --path . --import`) para que `ResourceLoader.exists` los vea.

const LADO: int = 256
const RENDER: int = 768                 ## se pinta a 3× y se reduce: bordes de las hojas finas sin dientes
const MARGEN: float = 0.07              ## hueco a cada lado (la prueba exige que nada toque los 6 px del borde)
## Por icono: `pieza` del pack, `dir` de la cámara (hacia el modelo), `sat` objetivo y `gamma` del valor (la cuenta de las setas; las setas ajustadas
## el 1/12 quedaron entre 0,38 y 0,58: las plantas van a la parte baja, verde de pantano), y opcionales:
##   `corte`: fracción de la altura, desde arriba, que se conserva (el nenúfar trae los tallos que van bajo el agua: en el icono solo flotan las hojas).
##   `foco`: [centro XZ, radio]: solo se dejan las piezas de la malla dentro (un icono es UN objeto grande, como las setas, no la mata entera).
##   `giro`: grados que se gira la foto (la espadaña es alta y fina: en diagonal llena el hueco, como la resina o la corteza).
const ICONOS: Dictionary = {
	# 7/12 (MS-303): UNA hoja de las ocho de la mata (la más plana, con su muesca), vista bastante desde arriba: las tres solapadas en tres cuartos
	# se leían como hojas sueltas de árbol.
	"nenufar": {"pieza": "shd_waterlily_patch_01", "dir": Vector3(-0.3, -1.6, -1.0), "sat": 0.46, "gamma": 0.85, "corte": 0.22,
		"foco": [Vector2(0.284, 0.158), 0.16]},
	# 7/12 (MS-303): la mata entera mirada de lado (las dos matas se juntan: más masa) y girada; sin aclarar (gamma > 1): los tallos finos claros se
	# perdían en el hueco de la bolsa. Probado y descartado: quedarse con dos mazorcas (`foco`) deja trozos de hoja sueltos.
	"espadana": {"pieza": "shd_bulrush_02", "dir": Vector3(-1.0, -0.35, 0.25), "sat": 0.44, "gamma": 1.05, "giro": -20.0},
}

var _sv: SubViewport
var _cam: Camera3D


func _initialize() -> void:
	call_deferred("_correr")


func _correr() -> void:
	root.size = Vector2i(RENDER, RENDER)
	_sv = SubViewport.new()
	_sv.size = Vector2i(RENDER, RENDER)
	_sv.transparent_bg = true
	_sv.own_world_3d = true
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sv.msaa_3d = Viewport.MSAA_4X
	root.add_child(_sv)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	_sv.add_child(we)
	# Luz principal arriba a la izquierda (como el brillo de los iconos de setas) y un relleno suave por detrás a la derecha.
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sol.light_energy = 1.8
	_sv.add_child(sol)
	var relleno := DirectionalLight3D.new()
	relleno.rotation_degrees = Vector3(-20.0, 150.0, 0.0)
	relleno.light_energy = 0.45
	_sv.add_child(relleno)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_sv.add_child(_cam)
	_cam.current = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://arte/iconos"))
	var hechos: int = 0
	for id in ICONOS:
		var d: Dictionary = ICONOS[id]
		var ruta: String = Recolectable3D.RUTA_PACK % String(d["pieza"])
		if not ResourceLoader.exists(ruta):
			push_error("falta el modelo del pack (arte/stylescape_hd fuera de git): " + ruta)
			continue
		var modelo := (load(ruta) as PackedScene).instantiate() as Node3D
		_brillo(modelo)
		_sv.add_child(modelo)
		if d.has("corte") or d.has("foco"):
			var foco: Array = d.get("foco", [Vector2.ZERO, 0.0])
			_cortar(modelo, float(d.get("corte", 1.0)), foco[0], float(foco[1]))
		var img: Image = await _foto(modelo, (d["dir"] as Vector3).normalized(), float(d.get("giro", 0.0)))
		modelo.free()
		var antes: float = _saturacion_media(img)
		_ajustar(img, float(d["sat"]), float(d["gamma"]))
		var final: Image = _encuadrar(img)
		var destino: String = "res://arte/iconos/%s.png" % id
		final.save_png(ProjectSettings.globalize_path(destino))
		print("icono %s: saturación %.2f -> %.2f" % [destino, antes, _saturacion_media(final)])
		hechos += 1
	print("ICONOS: ", hechos, " de ", ICONOS.size())
	quit(0 if hechos == ICONOS.size() else 1)


## Copia los materiales con menos rugosidad: el brillo «3D brillante» de los iconos de setas. El modelo del mundo no cambia (son copias).
func _brillo(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for s in mi.get_surface_override_material_count():
			var m: Material = mi.get_active_material(s)
			if m is StandardMaterial3D:
				var c := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				c.roughness = 0.5
				mi.set_surface_override_material(s, c)
	for h in n.get_children():
		_brillo(h)


## Quita los triángulos que tengan algún vértice por debajo de la franja de arriba (`fraccion` de la altura total) o, si `radio` > 0, fuera del círculo
## XZ de `centro` y `radio`. Trabaja sobre copias de las mallas.
func _cortar(modelo: Node3D, fraccion: float, centro: Vector2, radio: float) -> void:
	var mallas: Array[MeshInstance3D] = _mallas(modelo)
	var arriba: float = -INF
	var abajo: float = INF
	for mi in mallas:
		var c: AABB = mi.global_transform * mi.get_aabb()
		arriba = maxf(arriba, c.end.y)
		abajo = minf(abajo, c.position.y)
	var limite: float = arriba - (arriba - abajo) * fraccion
	for mi in mallas:
		var t: Transform3D = mi.global_transform
		var nueva := ArrayMesh.new()
		for s in mi.mesh.get_surface_count():
			var mdt := MeshDataTool.new()
			mdt.create_from_surface(mi.mesh as ArrayMesh, s)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for f in mdt.get_face_count():
				var dentro: bool = true
				for k in 3:
					var w: Vector3 = t * mdt.get_vertex(mdt.get_face_vertex(f, k))
					if w.y < limite or (radio > 0.0 and Vector2(w.x, w.z).distance_to(centro) > radio):
						dentro = false
				if not dentro:
					continue
				for k in 3:
					var v: int = mdt.get_face_vertex(f, k)
					st.set_normal(mdt.get_vertex_normal(v))
					st.set_tangent(mdt.get_vertex_tangent(v))
					st.set_uv(mdt.get_vertex_uv(v))
					st.set_color(mdt.get_vertex_color(v))
					st.add_vertex(mdt.get_vertex(v))
			st.commit(nueva)
			nueva.surface_set_material(nueva.get_surface_count() - 1, mi.get_active_material(s))
		var mats: Array = []
		for s in mi.get_surface_override_material_count():
			mats.append(mi.get_active_material(s))
		mi.mesh = nueva
		for s in mini(mats.size(), mi.get_surface_override_material_count()):
			mi.set_surface_override_material(s, mats[s])


## Pinta el modelo mirado en la dirección `dir` (girado `giro` grados en la foto), con la cámara ajustada a su caja proyectada.
func _foto(modelo: Node3D, dir: Vector3, giro: float) -> Image:
	var caja := AABB()
	var primera: bool = true
	for mi in _mallas(modelo):
		var c: AABB = mi.global_transform * mi.get_aabb()
		caja = c if primera else caja.merge(c)
		primera = false
	var centro: Vector3 = caja.get_center()
	var base: Basis = Basis.looking_at(dir, Vector3.UP)
	base = Basis(dir.normalized(), deg_to_rad(giro)) * base
	_cam.transform = Transform3D(base, centro - dir * 20.0)
	# Lado de la caja vista desde la cámara: se proyectan las 8 esquinas sobre los ejes de la cámara.
	var x: Vector3 = _cam.transform.basis.x
	var y: Vector3 = _cam.transform.basis.y
	var mx: float = 0.0
	for i in 8:
		var p: Vector3 = caja.get_endpoint(i) - centro
		mx = maxf(mx, maxf(absf(p.dot(x)), absf(p.dot(y))))
	_cam.size = mx * 2.2
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = _sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _mallas(n: Node) -> Array[MeshInstance3D]:
	var l: Array[MeshInstance3D] = []
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		l.append(n as MeshInstance3D)
	for h in n.get_children():
		l.append_array(_mallas(h))
	return l


## Saturación media de los píxeles opacos.
func _saturacion_media(img: Image) -> float:
	var suma: float = 0.0
	var n: int = 0
	for yy in range(0, img.get_height(), 2):
		for xx in range(0, img.get_width(), 2):
			var c: Color = img.get_pixel(xx, yy)
			if c.a > 0.5:
				suma += c.s
				n += 1
	return suma / float(maxi(n, 1))


## La cuenta de las setas (1/12): saturación × objetivo/actual (solo baja, nunca sube) y valor ^ gamma (gamma < 1 aclara). El alfa no cambia.
func _ajustar(img: Image, objetivo: float, gamma: float) -> void:
	var actual: float = _saturacion_media(img)
	var k: float = minf(1.0, objetivo / maxf(actual, 0.001))
	for yy in img.get_height():
		for xx in img.get_width():
			var c: Color = img.get_pixel(xx, yy)
			if c.a <= 0.0:
				continue
			var h: float = c.h
			var s: float = clampf(c.s * k, 0.0, 1.0)
			var v: float = clampf(pow(c.v, gamma), 0.0, 1.0)
			var n := Color.from_hsv(h, s, v, c.a)
			img.set_pixel(xx, yy, n)


## Recorta a la caja del alfa, centra en un cuadrado con MARGEN a cada lado y reduce a LADO × LADO.
func _encuadrar(img: Image) -> Image:
	var r: Rect2i = img.get_used_rect()
	var lado: int = maxi(r.size.x, r.size.y)
	var total: int = int(ceil(float(lado) / (1.0 - 2.0 * MARGEN)))
	var lienzo := Image.create(total, total, false, Image.FORMAT_RGBA8)
	lienzo.fill(Color(0, 0, 0, 0))
	lienzo.blit_rect(img, r, Vector2i((total - r.size.x) / 2, (total - r.size.y) / 2))
	lienzo.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
	return lienzo

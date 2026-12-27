extends SceneTree

## CAPTURAS DE LOS VFX DEL CHAMÁN, EL DRUIDA Y LA SETA (27/12/2026). Con ventana (sin --headless):
##   Godot --fixed-fps 30 --path . --script res://herramientas/captura_vfx_chaman_druida.gd [-- caso1,caso2]
## Salida en docs/capturas/chaman_druida/:
##   comparadas/<caso>.png   arriba: recorte de la viñeta | captura de cerca (cámara como en el dibujo); abajo: el mismo instante desde la cámara del juego
##   vfx/<caso>_juego.png y vfx/<caso>_cerca.png   tiras de 6 instantes
##   vfx/seta_hoja.png y vfx/seta_hoja_juego.png   los seis estados de la seta, ordenados como la lámina

const DIR: String = "res://docs/capturas/chaman_druida/"
const LAM: String = "res://docs/conceptos/chaman_druida/"
const ELEVACION_JUEGO: float = 30.0         ## cámara del juego: ortográfica, 30° sobre el suelo (inclinación 60° desde la vertical), la misma que el laboratorio
const TAM_JUEGO: float = 6.0

## lámina, recorte [x, y, ancho, alto]
const VINETAS: Dictionary = {
	"seta_1": ["lamina_seta", Rect2i(28, 132, 488, 326)], "seta_2": ["lamina_seta", Rect2i(532, 132, 470, 326)], "seta_3": ["lamina_seta", Rect2i(1019, 132, 490, 326)],
	"seta_4": ["lamina_seta", Rect2i(28, 518, 488, 362)], "seta_5": ["lamina_seta", Rect2i(532, 518, 470, 362)], "seta_6": ["lamina_seta", Rect2i(1019, 518, 490, 362)],
	"druida_2": ["lamina_druida", Rect2i(415, 108, 562, 312)], "druida_3": ["lamina_druida", Rect2i(980, 108, 462, 312)], "druida_4": ["lamina_druida", Rect2i(10, 466, 464, 336)],
	"druida_5": ["lamina_druida", Rect2i(479, 466, 476, 336)], "druida_1": ["lamina_druida", Rect2i(10, 108, 400, 312)],
	"chaman_1": ["lamina_chaman", Rect2i(32, 118, 487, 338)], "chaman_2": ["lamina_chaman", Rect2i(533, 118, 478, 338)], "chaman_3": ["lamina_chaman", Rect2i(1027, 118, 478, 338)],
	"chaman_4a": ["lamina_chaman", Rect2i(34, 520, 250, 336)], "chaman_4b": ["lamina_chaman", Rect2i(283, 520, 244, 336)], "chaman_5": ["lamina_chaman", Rect2i(543, 518, 480, 338)],
	"chaman_6": ["lamina_chaman", Rect2i(1027, 518, 478, 338)],
}

var _vp: SubViewport = null
var _vpj: SubViewport = null
var _cam: Camera3D = null
var _camj: Camera3D = null
var _esc: Node3D = null
var _ctx: Dictionary = {}
var _hoja: Dictionary = {}


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	DirAccess.make_dir_recursive_absolute(DIR + "comparadas")
	DirAccess.make_dir_recursive_absolute(DIR + "vfx")
	var pedidos: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		pedidos.append_array(a.split(","))
	_montar_vistas()
	for c in _casos():
		var nombre: String = c["n"]
		if not pedidos.is_empty():
			var vale := false
			for p in pedidos:
				vale = vale or nombre.begins_with(p)
			if not vale:
				continue
		await _caso(c)
		print("captura ", nombre)
	if _hoja.size() == 6:
		for suf in ["cerca", "juego"]:
			var hoja: Image = null
			for i in 6:
				var im: Image = _hoja[i][suf]
				if hoja == null:
					hoja = Image.create_empty(im.get_width() * 3, im.get_height() * 2, false, Image.FORMAT_RGBA8)
				var t: Image = im.duplicate()
				t.resize(hoja.get_width() / 3, hoja.get_height() / 2, Image.INTERPOLATE_LANCZOS)
				hoja.blit_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i((i % 3) * t.get_width(), (i / 3) * t.get_height()))
			hoja.save_png(DIR + "vfx/seta_hoja" + ("" if suf == "cerca" else "_juego") + ".png")
	quit()


# ------------------------------------------------------------------ escenario ------------------------------------------------------------------

func _montar_vistas() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(720, 480)
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.msaa_3d = Viewport.MSAA_4X
	root.add_child(_vp)
	_vpj = SubViewport.new()
	_vpj.size = Vector2i(720, 480)
	_vpj.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vpj.msaa_3d = Viewport.MSAA_4X
	root.add_child(_vpj)
	_vpj.world_3d = _vp.find_world_3d()
	_cam = Camera3D.new()
	_vp.add_child(_cam)
	_cam.make_current()
	_camj = Camera3D.new()
	_vpj.add_child(_camj)
	_camj.make_current()
	_camj.projection = Camera3D.PROJECTION_ORTHOGONAL


func _losas() -> MeshInstance3D:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
varying vec3 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w.xz * 1.9;
	p += 0.18 * vec2(sin(p.y * 2.3), sin(p.x * 1.7));
	vec2 i = floor(p); vec2 f = fract(p);
	float d1 = 9.0; float d2 = 9.0; vec2 cel = vec2(0.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(h(i + g), h(i + g + 17.0)) * 0.8 + 0.1;
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; cel = i + g; } else if (d < d2) { d2 = d; }
	}
	float junta = smoothstep(0.02, 0.09, d2 - d1);
	vec3 losa = mix(vec3(0.010, 0.010, 0.015), vec3(0.024, 0.021, 0.026), h(cel + 3.0));
	ALBEDO = mix(vec3(0.002, 0.002, 0.003), losa, junta);
	ROUGHNESS = 0.95;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = m
	return mi


func _escena_nueva() -> void:
	_esc = Node3D.new()
	_vp.add_child(_esc)
	_esc.add_child(_losas())
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, -30, 0)
	sol.light_energy = 1.1
	sol.light_color = Color(1.0, 0.95, 0.88)
	sol.shadow_enabled = true
	_esc.add_child(sol)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.027, 0.040)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.48, 0.62)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.1
	we.environment = env
	_esc.add_child(we)


func _muneco(id: String, alto: float, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var p := Pj3D.new()
	_esc.add_child(p)
	p.position = pos
	p.rotation.y = yaw
	if not p.cargar(id):
		return p
	p.set_alto(alto)
	p.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	if p._arbol != null:
		p._arbol.active = false
	if p._ap != null:
		p._ap.active = true
		var c: String = p.clip_de("idle")
		if c != "":
			p._ap.play(c)
	return p


func _chaman(pos: Vector3, yaw: float = 0.0) -> Node3D:
	var p: Node3D = _muneco("goblin_chaman", 0.95, pos, yaw)
	p.call("agarrar_baston", true, 0.0)
	return p


# ------------------------------------------------------------------ un caso ------------------------------------------------------------------

func _caso(c: Dictionary) -> void:
	_escena_nueva()
	_ctx = {}
	var v: Array = VINETAS[c["v"]]
	var rect: Rect2i = v[1]
	var w: int = 720
	var h: int = int(round(float(w) * rect.size.y / rect.size.x))
	_vp.size = Vector2i(w, h)
	_vpj.size = Vector2i(w, h)
	var mira: Vector3 = c["mira"]
	var el: float = deg_to_rad(float(c.get("elev", 8.0)))
	var yaw: float = deg_to_rad(float(c.get("yaw", 0.0)))
	var dist: float = c["dist"]
	_cam.fov = float(c.get("fov", 30.0))
	_cam.global_position = mira + Vector3(sin(yaw) * cos(el), sin(el), cos(yaw) * cos(el)) * dist
	_cam.look_at(mira, Vector3.UP)
	var ej: float = deg_to_rad(ELEVACION_JUEGO)
	var mj: Vector3 = Vector3(mira.x, 0.35, mira.z)
	_camj.size = TAM_JUEGO * float(c.get("zoom_j", 0.6))
	_camj.global_position = mj + Vector3(0, sin(ej), cos(ej)) * 20.0
	_camj.look_at(mj, Vector3.UP)
	await process_frame
	(c["montar"] as Callable).call()
	var tira: Array = c["tira"]
	var inst: float = c["t"]
	var tiempos: Array = tira.duplicate()
	if not tiempos.has(inst):
		tiempos.append(inst)
	tiempos.sort()
	var t: float = 0.0
	var cerca: Dictionary = {}
	var juego: Dictionary = {}
	for objetivo in tiempos:
		while t < float(objetivo) - 0.001:
			await process_frame
			t += 1.0 / 30.0
			if c.has("paso"):
				(c["paso"] as Callable).call(t)
		await RenderingServer.frame_post_draw
		var a: Image = _vp.get_texture().get_image()
		var b: Image = _vpj.get_texture().get_image()
		a.convert(Image.FORMAT_RGBA8)
		b.convert(Image.FORMAT_RGBA8)
		cerca[objetivo] = a
		juego[objetivo] = b
	# comparada
	var lam := Image.load_from_file(LAM + String(v[0]) + ".png")
	lam.convert(Image.FORMAT_RGBA8)
	var recorte: Image = lam.get_region(rect)
	recorte.resize(w, h, Image.INTERPOLATE_LANCZOS)
	var comp := Image.create_empty(w * 2 + 8, h * 2 + 8, false, Image.FORMAT_RGBA8)
	comp.fill(Color(0.5, 0.4, 0.2))
	comp.blit_rect(recorte, Rect2i(0, 0, w, h), Vector2i(0, 0))
	comp.blit_rect(cerca[inst], Rect2i(0, 0, w, h), Vector2i(w + 8, 0))
	comp.blit_rect(juego[inst], Rect2i(0, 0, w, h), Vector2i(w + 8, h + 8))
	# abajo a la izquierda, la cámara del juego recortada al doble (para mirar el detalle)
	var z: Image = (juego[inst] as Image).get_region(Rect2i(w / 4, h / 4, w / 2, h / 2))
	z.resize(w, h, Image.INTERPOLATE_LANCZOS)
	comp.blit_rect(z, Rect2i(0, 0, w, h), Vector2i(0, h + 8))
	comp.save_png(DIR + "comparadas/" + String(c["n"]) + ".png")
	for par in [["cerca", cerca], ["juego", juego]]:
		var tw: int = 360
		var th: int = int(round(float(h) * tw / w))
		var fila := Image.create_empty(tw * tira.size() + 4 * (tira.size() - 1), th, false, Image.FORMAT_RGBA8)
		fila.fill(Color(0.5, 0.4, 0.2))
		for i in tira.size():
			var im: Image = ((par[1] as Dictionary)[tira[i]] as Image).duplicate()
			im.resize(tw, th, Image.INTERPOLATE_LANCZOS)
			fila.blit_rect(im, Rect2i(0, 0, tw, th), Vector2i(i * (tw + 4), 0))
		fila.save_png(DIR + "vfx/" + String(c["n"]) + "_" + String(par[0]) + ".png")
	if c.has("hoja"):
		_hoja[int(c["hoja"])] = {"cerca": cerca[inst], "juego": juego[inst]}
	_esc.queue_free()
	for i in 3:
		await process_frame


# ------------------------------------------------------------------ los casos ------------------------------------------------------------------

func _seta(pos: Vector3 = Vector3.ZERO, alto: float = 0.9) -> SetaVenenoVfx:
	var s := SetaVenenoVfx.new()
	_esc.add_child(s)
	s.position = pos
	s.montar(alto)
	return s


func _casos() -> Array:
	var base: Dictionary = {"mira": Vector3(0, 0.46, 0), "dist": 3.5, "elev": 9.0, "zoom_j": 0.6}
	var r: Array = []
	var c: Dictionary
	c = base.duplicate()
	c.merge({"n": "seta_1_brote", "v": "seta_1", "hoja": 0, "elev": 19.0, "mira": Vector3(0, 0.22, 0), "dist": 2.6, "t": 0.2, "tira": [0.07, 0.2, 0.37, 0.57, 0.9, 1.6],
		"montar": func() -> void: _ctx["s"] = _seta(); (_ctx["s"] as SetaVenenoVfx).brotar()}, true)
	r.append(c)
	c = base.duplicate()
	c.merge({"n": "seta_2_hinchazon", "v": "seta_2", "hoja": 1, "elev": 4.0, "mira": Vector3(0, 0.50, 0), "dist": 3.4, "t": 1.0, "tira": [0.07, 0.17, 0.27, 0.4, 0.7, 1.0],
		"montar": func() -> void: _ctx["s"] = _seta(), "paso": func(t: float) -> void: (_ctx["s"] as SetaVenenoVfx).hinchar(minf(t / 0.6, 1.0))}, true)
	r.append(c)
	c = base.duplicate()
	c.merge({"n": "seta_3_exhalacion", "v": "seta_3", "hoja": 2, "mira": Vector3(0, 0.42, 0), "dist": 3.6, "elev": 13.0, "t": 0.33, "tira": [0.07, 0.17, 0.33, 0.5, 0.73, 1.0],
		"montar": func() -> void: _ctx["s"] = _seta(); (_ctx["s"] as SetaVenenoVfx).exhalar()}, true)
	r.append(c)
	c = base.duplicate()
	c.merge({"n": "seta_4_fuego", "v": "seta_4", "hoja": 3, "mira": Vector3(0, 0.62, 0), "dist": 4.2, "elev": 9.0, "t": 2.3, "tira": [0.3, 1.0, 2.3, 3.3, 3.8, 4.6],
		"montar": func() -> void: _ctx["s"] = _seta(); (_ctx["s"] as SetaVenenoVfx).arder(3.0)}, true)
	c["montar"] = func() -> void: _ctx["s"] = _seta(); (_ctx["s"] as SetaVenenoVfx).arder(3.0)
	r.append(c)
	c = base.duplicate()
	c.merge({"n": "seta_5_agua", "v": "seta_5", "hoja": 4, "mira": Vector3(0, 0.46, 0), "dist": 3.7, "elev": 11.0, "t": 1.4, "tira": [0.1, 0.4, 0.8, 1.4, 1.9, 2.4],
		"montar": func() -> void: _ctx["s"] = _seta(); (_ctx["s"] as SetaVenenoVfx).mojar(8.0)}, true)
	r.append(c)
	c = base.duplicate()
	c.merge({"n": "seta_6_marchita", "v": "seta_6", "hoja": 5, "mira": Vector3(0.05, 0.36, 0), "dist": 4.6, "elev": 11.0, "zoom_j": 0.7, "t": 1.6, "tira": [0.1, 0.35, 0.7, 1.6, 3.1, 3.4],
		"montar": func() -> void:
			for d in [[Vector3(-0.85, 0, -0.55), 0.62, 0.4], [Vector3(0.05, 0, 0.35), 0.85, -0.3], [Vector3(0.95, 0, -0.25), 0.55, 0.9]]:
				var s: SetaVenenoVfx = _seta(d[0], d[1])
				s.rotation.y = d[2]
				s.marchitar()}, true)
	r.append(c)
	# ---- druida
	r.append({"n": "druida_2_aviso_actual", "v": "druida_2", "mira": Vector3(0, 0.5, 0), "dist": 7.5, "elev": 16.0, "zoom_j": 0.8, "t": 0.6, "tira": [0.1, 0.3, 0.6, 0.9, 1.1, 1.4],
		"montar": func() -> void:
			_bola_en_arco()
			AvisoAtaque3D.circulo(_esc, Vector3(1.6, 0, 0), 0.9, 1.2, null), "paso": func(t: float) -> void: _mover_bola(t)})
	r.append({"n": "druida_2_aviso_anillos", "v": "druida_2", "mira": Vector3(0, 0.5, 0), "dist": 7.5, "elev": 16.0, "zoom_j": 0.8, "t": 0.6, "tira": [0.1, 0.3, 0.6, 0.9, 1.15, 1.35],
		"montar": func() -> void:
			_bola_en_arco()
			AvisoAnillosVeneno.crear(_esc, Vector3(1.6, 0, 0), 0.9, 1.2), "paso": func(t: float) -> void: _mover_bola(t)})
	r.append({"n": "druida_3_impacto", "v": "druida_3", "mira": Vector3(0, 0.55, 0), "dist": 5.4, "elev": 10.0, "t": 0.27, "tira": [0.07, 0.17, 0.27, 0.6, 1.0, 1.8],
		"montar": func() -> void:
			_seta(Vector3.ZERO, 0.7)
			ImpactoVeneno.crear(_esc, Vector3.ZERO, 1.0)})
	r.append({"n": "druida_3_nube_actual", "v": "druida_3", "mira": Vector3(0, 0.55, 0), "dist": 5.4, "elev": 10.0, "t": 1.2, "tira": [0.2, 0.5, 0.8, 1.2, 2.0, 3.0],
		"montar": func() -> void:
			_seta(Vector3.ZERO, 0.7)
			var n := NubeVenenoVfx.new()
			_esc.add_child(n)
			n.montar(1.3)
			_ctx["n"] = n, "paso": func(t: float) -> void: (_ctx["n"] as NubeVenenoVfx).avanzar(1.0 / 30.0, Vector3.ZERO, t, 6.0 - t, 6.0, false, false)})
	r.append({"n": "druida_4_dardo", "v": "druida_4", "mira": Vector3(0.25, 0.62, 0), "dist": 5.2, "elev": 5.0, "t": 0.4, "tira": [0.1, 0.2, 0.3, 0.4, 0.55, 0.85],
		"montar": func() -> void:
			var m: Node3D = _chaman(Vector3(-1.15, 0, 0), PI * 0.5)
			var llama: LlamaOrbeDruida = LlamaOrbeDruida.crear(_esc)
			var cima: Vector3 = Vector3(-0.72, 0.68, 0.05)
			if m.call("baston") != null:
				cima = (m.call("baston") as Node3D).call("cima_global")
			llama.global_position = cima
			var d: DardoVeneno = DardoVeneno.crear(_esc)
			d.position = Vector3(-0.3, 0.66, cima.z)
			d.apuntar(Vector3.RIGHT)
			_ctx["d"] = d
			_ctx["m"] = m
			_ctx["l"] = llama, "paso": func(t: float) -> void:
			var mb = _ctx["m"]
			if mb.call("baston") != null:                # la llama va en la cima del bastón en la pose de este fotograma
				(_ctx["l"] as Node3D).global_position = (mb.call("baston") as Node3D).call("cima_global")
			var d = _ctx["d"]
			if not is_instance_valid(d) or not d.viva:
				return
			var x: float = -0.3 + minf(t, 0.4) * 2.5 + maxf(t - 0.4, 0.0) * 5.0
			d.position.x = x
			if x > 2.0:
				d.impactar(Vector3(2.1, 0.66, 0.05))})
	r.append({"n": "druida_5_polvo", "v": "druida_5", "mira": Vector3(0.0, 0.45, 0), "dist": 3.8, "elev": 8.0, "t": 0.6, "tira": [0.1, 0.25, 0.4, 0.6, 0.9, 1.4],
		"montar": func() -> void:
			_ctx["m"] = _chaman(Vector3(-0.6, 0, 0), PI * 0.5)
			_ctx["z"] = 0.0, "paso": func(t: float) -> void:
			var m: Node3D = _ctx["m"]
			if t > 0.65:
				return
			m.position.x = -0.6 + t * 1.3
			if t - float(_ctx["z"]) >= 0.25 or float(_ctx["z"]) == 0.0:
				_ctx["z"] = t
				PolvoPasos.soltar(_esc, m.position, Vector3.RIGHT)})
	# ---- chamán
	r.append({"n": "chaman_1_baston", "v": "chaman_1", "mira": Vector3(0, 0.55, 0), "dist": 4.2, "elev": 14.0, "t": 0.5, "tira": [0.1, 0.2, 0.3, 0.5, 0.8, 1.2],
		"montar": func() -> void: _chaman(Vector3.ZERO, -0.2)})
	r.append({"n": "chaman_2_sello", "v": "chaman_2", "mira": Vector3(0, 0.3, 0.1), "dist": 3.8, "elev": 26.0, "t": 0.5, "tira": [0.07, 0.13, 0.2, 0.3, 0.5, 0.8],
		"montar": func() -> void:
			_chaman(Vector3(0.0, 0, -0.55), 0.0)
			_ctx["r"] = _sello(), "paso": func(t: float) -> void: _trazar(_ctx["r"], minf(t / 0.45, 1.0))})
	r.append({"n": "chaman_3_clava", "v": "chaman_3", "mira": Vector3(0, 0.3, 0), "dist": 5.6, "elev": 24.0, "zoom_j": 0.8, "t": 0.62, "tira": [0.1, 0.27, 0.43, 0.62, 0.9, 1.1],
		"montar": func() -> void:
			_chaman(Vector3(0.0, 0, -0.1), 0.0)
			_ctx["r"] = _sello()
			_trazar(_ctx["r"], 1.0)
			(_ctx["r"] as RunaSuelo3D).activar()})
	r.append({"n": "chaman_4_cura", "v": "chaman_4a", "mira": Vector3(0, 0.66, 0), "dist": 3.9, "elev": 11.0, "t": 0.5, "tira": [0.1, 0.27, 0.5, 0.7, 0.9, 1.15],
		"montar": func() -> void:
			var g: Node3D = _muneco("goblin_warrior_chibi", 0.95, Vector3.ZERO, 0.0)
			CuraVfx.crear(_esc, g, 0.95)})
	r.append({"n": "chaman_4_escudo_actual", "v": "chaman_4b", "mira": Vector3(0, 0.58, 0), "dist": 3.5, "elev": 11.0, "t": 1.0, "tira": [0.1, 0.25, 0.45, 0.7, 1.0, 1.6],
		"montar": func() -> void:
			_muneco("goblin_warrior_chibi", 0.95, Vector3.ZERO, 0.0)
			var b := NaturalezaBarreraToy.new()
			_esc.add_child(b)
			b.montar(0.95)})
	r.append({"n": "chaman_4_escudo_burbuja", "v": "chaman_4b", "mira": Vector3(0, 0.58, 0), "dist": 3.5, "elev": 11.0, "t": 1.0, "tira": [0.07, 0.25, 1.0, 1.4, 1.6, 2.1],
		"montar": func() -> void:
			_muneco("goblin_warrior_chibi", 0.95, Vector3.ZERO, 0.0)
			var b := EscudoBurbujaVfx.new()
			_esc.add_child(b)
			b.montar(0.95)
			_ctx["b"] = b, "paso": func(t: float) -> void:
			var b: EscudoBurbujaVfx = _ctx["b"]
			if absf(t - 1.2) < 0.02:
				b.golpe()
				b.poner_vida(0.5)
			if absf(t - 1.5) < 0.02:
				b.romper("golpes")})
	r.append({"n": "chaman_5_roto", "v": "chaman_5", "mira": Vector3(0, 0.42, -0.1), "dist": 3.3, "elev": 24.0, "t": 0.67, "tira": [0.47, 0.54, 0.67, 0.8, 0.95, 1.1],
		"montar": func() -> void:
			_chaman(Vector3(0.0, 0, -0.55), 0.0)
			_ctx["r"] = _sello()
			_trazar(_ctx["r"], 1.0), "paso": func(t: float) -> void:
			if absf(t - 0.5) < 0.02:
				(_ctx["r"] as RunaSuelo3D).cancelar(Vector3(0.22, 0.72, -0.42))})
	r.append({"n": "chaman_6_huye", "v": "chaman_6", "mira": Vector3(0.0, 0.45, 0), "dist": 3.8, "elev": 10.0, "t": 0.6, "tira": [0.1, 0.25, 0.4, 0.6, 0.9, 1.4],
		"montar": func() -> void:
			_ctx["m"] = _chaman(Vector3(-0.6, 0, 0), PI * 0.5)
			_ctx["z"] = 0.0, "paso": func(t: float) -> void:
			var m: Node3D = _ctx["m"]
			if t > 0.65:
				return
			m.position.x = -0.6 + t * 1.3
			if t - float(_ctx["z"]) >= 0.25 or float(_ctx["z"]) == 0.0:
				_ctx["z"] = t
				PolvoPasos.soltar(_esc, m.position, Vector3.RIGHT)})
	return r


## La bola de veneno del juego (NaturalezaProyectilToy, con el color del chamán) en arco hacia (1.6, 0, 0), y un murete como en el dibujo.
func _bola_en_arco() -> void:
	var bloque := BoxMesh.new()
	bloque.size = Vector3(0.4, 0.28, 0.4)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.20, 0.19, 0.22)
	for fila in 3:
		for k in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = bloque
			mi.material_override = m
			mi.position = Vector3(-0.1, 0.14 + 0.3 * fila, -0.7 + 0.43 * k)
			_esc.add_child(mi)
	_chaman(Vector3(-2.1, 0, 0), PI * 0.5)
	var p := NaturalezaProyectilToy.new()
	_esc.add_child(p)
	p.montar(Color(0.6, 0.95, 0.35), 0.0)
	p.position = Vector3(-1.7, 0.9, 0)
	_ctx["p"] = p


func _mover_bola(t: float) -> void:
	var u: float = minf(t / 1.2, 1.0)
	var p: NaturalezaProyectilToy = _ctx["p"]
	if u >= 1.0:
		if p.en_vuelo:
			p.estallar(Vector3(1.6, 0, 0), 0.9)
			ImpactoVeneno.crear(_esc, Vector3(1.6, 0, 0), 0.9)
		return
	p.position = Vector3(lerpf(-1.7, 1.6, u), lerpf(0.9, 0.1, u) + 1.4 * sin(PI * u), 0)


func _sello() -> RunaSuelo3D:
	return RunaSuelo3D.crear(_esc, Vector3(0, 0, 0.05), 0.0, 0.95, 0.55)


## Dibuja con la «punta» el círculo y luego el rombo, hasta la fracción `u`.
func _trazar(r: RunaSuelo3D, u: float) -> void:
	if r == null or not is_instance_valid(r) or r.estado != "dibujando":
		return
	var hecho: float = float(_ctx.get("hecho", 0.0))
	var paso: float = 0.004
	while hecho < u:
		hecho = minf(hecho + paso, 1.0)
		if hecho <= 0.6:
			var a: float = hecho / 0.6 * TAU
			r.punta_mundo(r.global_position + Vector3(cos(a), 0, sin(a)) * 0.55, true)
		elif hecho < 0.62:
			r.punta_mundo(r.global_position, false)
		else:
			var k: float = (hecho - 0.62) / 0.38 * 4.0
			var v: Array = [Vector3(0, 0, 0.40), Vector3(0.40, 0, 0), Vector3(0, 0, -0.40), Vector3(-0.40, 0, 0), Vector3(0, 0, 0.40)]
			var i: int = mini(int(k), 3)
			r.punta_mundo(r.global_position + (v[i] as Vector3).lerp(v[i + 1], k - float(i)), true)
	_ctx["hecho"] = hecho
	r.progreso(u)

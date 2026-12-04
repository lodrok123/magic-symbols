extends SceneTree
## Capturas y medidas de la orilla por shader frente a la orilla triangulada en CPU. Con ventana (Forward+), NO --headless: en headless los shaders no se compilan.
## Misma simulación, mismo reloj fijo (1/30 s) y mismos pasos en los dos modos. Uso:
##   Godot.exe --fixed-fps 30 --path . --script res://herramientas/captura_orilla_gpu.gd -- destino=res://docs/capturas/orilla_gpu_2026-12-03 [modo=cpu|gpu|ambos]
const Base = preload("res://presentacion/elementos/base_elementos.gd")
const DT: float = 1.0 / 30.0
const ANCHO: int = 1280
const ALTO: int = 720
const CASILLAS_X: int = 8
const CASILLAS_Y: int = 6
const CERRADAS: Array[Vector2i] = [Vector2i(4, 2), Vector2i(4, 3)]
const ORIGEN_AGUA := Vector3(6.2, 0.0, 6.9)
const CERCA_OBJETIVO := Vector3(4.0, 0.0, 9.3)   ## donde apunta la cámara de los primeros planos del borde
const CAUDAL: float = 1.6            ## u³/s de la fuente que mantiene el charco (el suelo bebe 0,02 u/s de lámina fina)
var destino: String = "res://docs/capturas/orilla_gpu_2026-12-03"
var modos: Array = ["cpu", "gpu"]
var escena: Node3D
var sim: AguaSim3D
var agua
var camara: Camera3D
var medidas: Dictionary = {}
var cpu_proceso_us: int = 0
var gpu_lista: Array[float] = []
var gpu_n: int = 0
var cpu_render_ms_suma: float = 0.0
var fotogramas: int = 0
var solo_medida: bool = false
var variante: String = "v2"
var centro_cam := Vector3(8.0, 0.0, 6.9)
var desplaz_cam := Vector3.ZERO
var guardar_png: bool = true   ## solo la primera pasada de cada modo guarda imágenes (en las siguientes el TIME del motor ya es grande y el sombreado del agua cambia: son pasadas de medida)


func _initialize() -> void:
	call_deferred("ejecutar")


func ejecutar() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("destino="): destino = a.trim_prefix("destino=")
		if a.begins_with("modo="):
			var m: String = a.trim_prefix("modo=")
			modos = ["cpu", "gpu", "cpu", "gpu"] if m == "ambos" else [m]   # dos pasadas por modo: la primera calienta la GPU y no cuenta
	root.size = Vector2i(ANCHO, ALTO)
	var pasada: Dictionary = {}
	var abba: bool = OS.get_cmdline_user_args().has("abba")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destino))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	print("Renderer: ", RenderingServer.get_current_rendering_method(), " · ", RenderingServer.get_video_adapter_name())
	if abba:
		# Medida de coste del modo GPU antes (v1: campo solo en vértices) y después (v2) de la segunda tanda, alternadas ABBA ABBA para compensar el ruido de la máquina.
		solo_medida = true
		for v in ["v1", "v2", "v2", "v1", "v1", "v2", "v2", "v1"]:
			variante = v
			pasada[v] = int(pasada.get(v, 0)) + 1
			await escenario("gpu", "abba_%s_%d" % [v, pasada[v]])
		modos = []
	for modo in modos:
		pasada[modo] = int(pasada.get(modo, 0)) + 1
		await escenario(modo, "%s_pasada%d" % [modo, pasada[modo]])
	var f := FileAccess.open(ProjectSettings.globalize_path(destino) + "/medidas.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"renderer": RenderingServer.get_current_rendering_method(), "adaptador": RenderingServer.get_video_adapter_name(), "resolucion": root.size, "medidas": medidas}, "\t"))
	f.close()
	print("Captura orilla GPU terminada")
	quit(0)


func montar(modo: String) -> void:
	escena = Node3D.new()
	root.add_child(escena)
	var env := WorldEnvironment.new()
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color("263741")
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color("b9c9d2")
	amb.ambient_light_energy = 0.45
	env.environment = amb
	escena.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -35, 0)
	sol.shadow_enabled = true
	escena.add_child(sol)
	var ancho: float = CASILLAS_X * 2.3
	var alto: float = CASILLAS_Y * 2.3
	_caja(Vector3(ancho * 0.5, -0.15, alto * 0.5), Vector3(ancho + 3.0, 0.3, alto + 3.0), Color("a0a18b"))
	for c in CERRADAS: _caja(Vector3((c.x + 0.5) * 2.3, 0.65, (c.y + 0.5) * 2.3), Vector3(2.3, 1.3, 2.3), Color("707975"))
	sim = AguaSim3D.new()
	sim.configurar(CASILLAS_X, CASILLAS_Y, 3, 2.3, func(_c: Vector2i) -> float: return 0.0, func(c: Vector2i) -> bool: return CERRADAS.has(c))
	agua = Base.crear_agua()
	agua.orilla_gpu = modo == "gpu"
	escena.add_child(agua)
	agua.enlazar(sim)
	agua.set_process(false)
	camara = Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 7.0
	escena.add_child(camara)
	var radio: float = 11.0
	desplaz_cam = Vector3(sin(0.55) * radio, radio * 0.95, cos(0.55) * radio)
	camara.look_at_from_position(centro_cam + desplaz_cam, centro_cam)
	camara.current = true
	if variante == "v1" and modo == "gpu":
		agua._material_redondo.shader = load("res://herramientas/orilla_gpu_v1_referencia.gdshader")


func _caja(pos: Vector3, tam: Vector3, color: Color) -> void:
	var n := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = tam
	n.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	n.material_override = mat
	n.position = pos
	escena.add_child(n)


## Un fotograma: paso de simulación + dibujo del agua con reloj fijo. Devuelve cuando el fotograma ya está dibujado.
func fotograma(medir: bool = false) -> void:
	sim.paso(DT)
	var t0: int = Time.get_ticks_usec()
	agua._process(DT)
	var dt_us: int = Time.get_ticks_usec() - t0
	await RenderingServer.frame_post_draw
	fotogramas += 1
	if medir:
		cpu_proceso_us += dt_us
		gpu_lista.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		cpu_render_ms_suma += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		gpu_n += 1


func guardar(nombre: String) -> Image:
	var img: Image = root.get_texture().get_image()
	if guardar_png: img.save_png(ProjectSettings.globalize_path(destino) + "/" + nombre + ".png")
	return img


func mojados() -> int:
	var n: int = 0
	for i in range(sim.w * sim.h):
		if sim.prof[i] >= 0.05: n += 1
	return n


func escenario(modo: String, clave: String) -> void:
	guardar_png = clave.ends_with("pasada1") and not solo_medida
	montar(modo)
	for i in range(4): await fotograma()
	var m: Dictionary = {}
	# Charco que avanza: se echa agua de golpe y se deja correr.
	sim.anadir(ORIGEN_AGUA, 1.5, 0.9)
	sim.fuente_en(Vector2i(int(ORIGEN_AGUA.x / 2.3), int(ORIGEN_AGUA.z / 2.3)), CAUDAL)
	var secuencia: Array[Image] = []
	for i in range(3): await fotograma()
	guardar("%s_recien_echado" % modo)
	# 12 fotogramas consecutivos (1/30 s) durante el avance. Medidas de esos y de los siguientes.
	var a0: int = agua.cpu_acumulada_us
	var g0: int = agua.coste_geometria_us
	var lect0: int = agua.lecturas_banco
	var pars0: int = agua.mallas_superficie
	var r0: int = agua.reconstrucciones
	var q0: int = agua.coste_pared_calculo_us
	var o0: int = agua.coste_orilla_gpu_us
	var c0: int = agua.coste_contorno_us
	var p0: int = agua.coste_paredes_us
	cpu_proceso_us = 0
	gpu_lista.clear()
	cpu_render_ms_suma = 0.0
	gpu_n = 0
	var serie: PackedStringArray = []
	for i in range(12):
		await fotograma(true)
		secuencia.append(guardar("%s_sec_%02d" % [modo, i]))
		serie.append(str(mojados()))
	m["mojados_en_la_secuencia"] = ", ".join(serie)
	for i in range(48):
		await fotograma(true)
		if i == 27:
			guardar("%s_medio_extendido" % modo)
			await cerca("%s_cerca_avance" % modo, CERCA_OBJETIVO)
	var n: int = 60
	m["fotogramas_medidos"] = n
	m["cpu_proceso_agua_ms_por_fotograma"] = float(cpu_proceso_us) / n / 1000.0
	m["cpu_lectura_ms_por_fotograma"] = float(agua.cpu_acumulada_us - a0) / n / 1000.0
	m["cpu_cola_geometria_ms_por_fotograma"] = float(agua.coste_geometria_us - g0) / n / 1000.0
	m["cpu_mallas_fijas_ms_por_fotograma"] = float(agua.coste_orilla_gpu_us - o0) / n / 1000.0
	m["lecturas"] = agua.lecturas_banco - lect0
	m["regiones_procesadas_por_la_cola"] = agua.reconstrucciones - r0
	m["mallas_superficie_nuevas"] = agua.mallas_superficie - pars0
	var ordenada: Array[float] = gpu_lista.duplicate()
	ordenada.sort()
	var suma_g: float = 0.0
	for g in gpu_lista: suma_g += g
	m["gpu_ms_viewport_media"] = suma_g / maxi(gpu_lista.size(), 1)
	m["gpu_ms_viewport_mediana"] = ordenada[ordenada.size() / 2] if not ordenada.is_empty() else 0.0
	m["gpu_ms_viewport_p90"] = ordenada[int(ordenada.size() * 0.9)] if not ordenada.is_empty() else 0.0
	m["gpu_ms_viewport_min"] = ordenada[0] if not ordenada.is_empty() else 0.0
	m["cpu_contorno_cpu_ms_por_fotograma"] = float(agua.coste_contorno_us - c0) / n / 1000.0
	m["cpu_faldon_lateral_ms_por_fotograma"] = float(agua.coste_paredes_us - p0) / n / 1000.0
	m["cpu_faldon_calculo_ms_por_fotograma"] = float(agua.coste_pared_calculo_us - q0) / n / 1000.0
	m["cpu_render_ms_por_fotograma_viewport"] = cpu_render_ms_suma / maxi(gpu_n, 1)
	m["regiones_con_malla_gpu"] = agua.tops_gpu.size()
	m["parches_laterales"] = agua.parches.size()
	montaje(secuencia, "tira_%s" % modo)
	if solo_medida:
		medidas[clave] = m
		print("[", clave, "] ", JSON.stringify(m))
		escena.queue_free()
		await process_frame
		await process_frame
		return
	escena.queue_free()
	await process_frame
	await process_frame
	# Estados fijos sobre una escena nueva: charco con orilla somera (anillos de 0,03 u de profundidad, de fuera adentro) y la simulación congelada
	# (solo se vuelve a leer el agua), para comparar el contorno sin que la dinámica del agua distraiga.
	montar(modo)
	for i in range(3): await fotograma_sin_sim()
	for anillo in [[3.4, 0.03], [2.8, 0.03], [2.2, 0.03], [1.6, 0.03], [1.0, 0.03]]:
		var radio: float = anillo[0]
		sim.anadir(ORIGEN_AGUA, PI * radio * radio * float(anillo[1]), radio)
	for i in range(90): await fotograma_sin_sim()      # la cola de CPU reparte 3 regiones por fotograma: se le deja tiempo para que alcance el estado estable
	guardar("%s_estable" % modo)
	await cerca("%s_cerca_estable" % modo, CERCA_OBJETIVO)
	m["mojados_estable"] = mojados()
	m["volumen_estable"] = sim.volumen_total()
	# Hielo en parte del charco.
	sim.helar(Vector3(ORIGEN_AGUA.x + 1.0, 0, ORIGEN_AGUA.z), 1.3, 120.0)
	for i in range(40): await fotograma_sin_sim()
	guardar("%s_hielo" % modo)
	sim.derretir(Vector3(ORIGEN_AGUA.x + 1.0, 0, ORIGEN_AGUA.z), 3.0)
	for i in range(60): await fotograma_sin_sim()
	# Huecos secos rodeados de agua: uno de un trocito y otro de dos contiguos (la simulación no avanza, no los rellena).
	var c1: int = int(ORIGEN_AGUA.z / sim.l) * sim.w + int((ORIGEN_AGUA.x - 1.0) / sim.l)
	var c2: int = int(ORIGEN_AGUA.z / sim.l) * sim.w + int((ORIGEN_AGUA.x + 0.9) / sim.l)
	sim.prof[c1] = 0.0
	sim.prof[c2] = 0.0
	sim.prof[c2 + 1] = 0.0
	for i in range(90): await fotograma_sin_sim()
	guardar("%s_hueco_seco" % modo)
	if modo == "gpu": await circulo_comparado(modo)
	medidas[clave] = m
	print("[", clave, "] ", JSON.stringify(m))
	escena.queue_free()
	await process_frame
	await process_frame

## Primer plano del borde: la misma cámara más cerca, sin avanzar la simulación.
func cerca(nombre: String, objetivo: Vector3) -> void:
	var s: float = camara.size
	camara.size = 2.2
	camara.look_at_from_position(objetivo + desplaz_cam, objetivo)
	for i in range(3): await fotograma_sin_sim()
	guardar(nombre)
	camara.size = s
	camara.look_at_from_position(centro_cam + desplaz_cam, centro_cam)
	for i in range(2): await fotograma_sin_sim()


## Charco circular de ~3 casillas (radio 3,45 u) con el núcleo antiguo (el del modo CPU) y el nuevo, lado a lado, en la misma escena congelada.
func circulo_comparado(modo: String) -> void:
	escena.queue_free()
	await process_frame
	await process_frame
	montar(modo)
	camara.size = 11.0
	for i in range(3): await fotograma_sin_sim()
	# Disco exacto de 4,5 trocitos de radio (anadir elige los trocitos en un círculo algo cuadrado): se escribe prof y se avisa a la simulación.
	var cen := Vector2(int(ORIGEN_AGUA.x / sim.l) + 0.5, int(ORIGEN_AGUA.z / sim.l) + 0.5)
	for yy in range(sim.h):
		for xx in range(sim.w):
			if Vector2(xx + 0.5, yy + 0.5).distance_to(cen) <= 4.5 and sim.cerrado[yy * sim.w + xx] == 0:
				sim.prof[yy * sim.w + xx] = 0.12
				sim._incluir(yy * sim.w + xx)
	for i in range(60): await fotograma_sin_sim()
	var mat: ShaderMaterial = agua._material_redondo
	mat.set_shader_parameter("orilla_radio2", 1.21)
	mat.set_shader_parameter("orilla_umbral", 0.45)
	mat.set_shader_parameter("orilla_peso_suave", 1.0)
	for i in range(4): await fotograma_sin_sim()
	var a: Image = montar_recorte(guardar("gpu_circulo_nucleo_antiguo"))
	mat.set_shader_parameter("orilla_radio2", 2.4)
	mat.set_shader_parameter("orilla_umbral", 0.9392)
	mat.set_shader_parameter("orilla_peso_suave", 0.0)
	for i in range(4): await fotograma_sin_sim()
	var b: Image = montar_recorte(guardar("gpu_circulo_nucleo_nuevo"))
	camara.size = 11.0
	await cerca("gpu_cerca_circulo", ORIGEN_AGUA + Vector3(-1.6, 0.0, -2.9))
	camara.size = 11.0
	var junto := Image.create(1280, 400, false, Image.FORMAT_RGBA8)
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	junto.blit_rect(a, Rect2i(0, 0, 640, 400), Vector2i(0, 0))
	junto.blit_rect(b, Rect2i(0, 0, 640, 400), Vector2i(640, 0))
	if guardar_png: junto.save_png(ProjectSettings.globalize_path(destino) + "/gpu_circulo_lado_a_lado.png")


func fotograma_sin_sim() -> void:
	agua._process(DT)
	await RenderingServer.frame_post_draw


## Rejilla de 4 columnas con el recorte central de cada fotograma (sin escalar, para ver los dientes).
func montar_recorte(img: Image) -> Image:
	var c: Vector2 = camara.unproject_position(ORIGEN_AGUA + Vector3(0.8, 0, 0))
	var x0: int = clampi(int(c.x) - 320, 0, ANCHO - 640)
	var y0: int = clampi(int(c.y) - 200, 0, ALTO - 400)
	return img.get_region(Rect2i(x0, y0, 640, 400))


func montaje(frames: Array[Image], nombre: String) -> void:
	var cols: int = 4
	var filas: int = int(ceil(frames.size() / float(cols)))
	var tira := Image.create(cols * 640, filas * 400, false, Image.FORMAT_RGBA8)
	for i in range(frames.size()):
		var r: Image = montar_recorte(frames[i])
		r.convert(Image.FORMAT_RGBA8)
		tira.blit_rect(r, Rect2i(0, 0, 640, 400), Vector2i((i % cols) * 640, (i / cols) * 400))
	if guardar_png: tira.save_png(ProjectSettings.globalize_path(destino) + "/" + nombre + ".png")

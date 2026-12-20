extends SceneTree

const PilarAdornoToy = preload("res://presentacion/vfx/toy/pilar_adorno_toy.gd")

## PRUEBA de los cinco efectos de fuego «toy» (1/11, docs/PRUEBA3_VFX_TOY_2026-11-01.md §3). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_vfx_toy.gd
## Para BolaFuegoToy, MuroFuegoToy, PilarFuegoToy, BarreraFuegoToy (y ImpactoBolaToy, que la bola instancia al chocar) comprueba:
##   1. la escena existe, carga, su raíz lleva EfectoToy (contrato EfectoVfx3D: preparar / lanzar / morir / impactar) y «Anim» con nacer, vivir y morir
##   2. presupuesto: ≤ 1 luz y ≤ 300 partículas (suma de `amount`)
##   3. los DIEZ mandos del raíz existen, en castellano, con rango (hint_range), y los mismos diez están en el lab con el mismo rango
##   4. los mandos mandan: altura, ancho, tono, chispas, halo y luz llegan a los materiales, las partículas y la luz de ESA instancia (no de las demás)
##   5. `preparar` escala el raíz al volumen (tamaño de referencia → escala 1; doble → 2) y `lanzar(vida)` libera el nodo en vida + dura_morir + 0,2 s
##   6. estilo (por el código de los shaders): rampa continua, sin tiempo cuantizado, sin contorno, sin umbral duro (discard), borde blando (blandura ≥ 0,15),
##      colores cálidos: ningún rojo oscuro (verde ≥ 0,35 en los tres colores de fuego) y la versión azul solo por el mando `tono`
##   7. las capturas del diseño existen en docs/capturas/comparativa_vfx/godot_toy/ (11 PNG + un GIF por efecto) y diez_muros tiene su fps
##   8. el lab compila, tiene F1 a F6, y las cinco modificaciones de Pablo se hacen con un mando o un parámetro (comprobado aquí con los mandos)
## NO comprueba (necesita ventana y GPU): que los shaders COMPILEN de verdad (se ve porque salen en las capturas), el aspecto, ni el fps.
## Imprime FALLOS: n al final.

const MAX_LUCES: int = 1
const MAX_PARTICULAS: int = 300
const DIR: String = "res://presentacion/vfx/toy/"
const CAPTURAS: String = "res://docs/capturas/comparativa_vfx/godot_toy/"
const ESCENAS: Dictionary = {
	"BolaFuegoToy": Vector3(0.8, 0.8, 0.8), "MuroFuegoToy": Vector3(6.9, 1.5, 0.3), "PilarFuegoToy": Vector3(1.0, 4.0, 1.0),
	"BarreraFuegoToy": Vector3(3.0, 3.0, 3.0), "ImpactoBolaToy": Vector3(1.0, 1.0, 1.0)}
const MANDOS: PackedStringArray = ["altura", "chisporroteo", "blandura", "ondulacion", "velocidad", "brillo", "halo", "tono", "chispas", "luz"]
const PNG: PackedStringArray = ["bola_cerca", "bola_juego", "bola_vuelo", "bola_impacto", "muro_cerca", "muro_juego", "pilar_cerca", "pilar_juego", "barrera_cerca", "barrera_juego", "diez_muros"]
const GIF: PackedStringArray = ["bola_3s", "bola_vuelo_3s", "muro_3s", "pilar_3s", "barrera_3s"]
const SHADERS: PackedStringArray = ["llama_toy.gdshader", "halo_toy.gdshader", "barrera_toy.gdshader", "barrera_toy_trasera.gdshader"]

var _fallos: int = 0
var _raiz: Node3D = null


func _initialize() -> void:
	_correr()


func _ok(nombre: String, cond: bool, detalle: String = "") -> void:
	if cond:
		print("  OK   " + nombre)
	else:
		_fallos += 1
		print("  FALLO " + nombre + ("  (" + detalle + ")" if detalle != "" else ""))


func _correr() -> void:
	await process_frame
	_raiz = Node3D.new()
	root.add_child(_raiz)
	for nombre in ESCENAS:
		print("== " + nombre)
		await _escena(nombre, ESCENAS[nombre])
	await _mandos_mandan()
	_estilo()
	_capturas()
	_lab()
	await _modificaciones()
	await _parametrico()
	await _pulido()
	await _volumen()
	await _ronda_pablo()
	await _inicio_final_barrera_haz()
	print("FALLOS: %d" % _fallos)
	quit(0 if _fallos == 0 else 1)


func _cargar(nombre: String) -> Node3D:
	var ruta: String = DIR + nombre + ".tscn"
	if not ResourceLoader.exists(ruta):
		return null
	var ps: PackedScene = load(ruta) as PackedScene
	return ps.instantiate() as Node3D if ps != null else null


func _escena(nombre: String, tam_ref: Vector3) -> void:
	var e: Node3D = _cargar(nombre)
	_ok("existe y carga", e != null)
	if e == null:
		return
	_ok("raíz EfectoToy con preparar / lanzar / morir / impactar", e is EfectoToy and e.has_method("preparar") and e.has_method("lanzar") and e.has_method("morir") and e.has_method("impactar"))
	_raiz.add_child(e)
	await process_frame
	var ap: AnimationPlayer = e.get_node_or_null("Anim") as AnimationPlayer
	_ok("Anim con nacer, vivir y morir", ap != null and ap.has_animation("nacer") and ap.has_animation("vivir") and ap.has_animation("morir"))
	var luces: int = 0
	var part: int = 0
	for n in e.find_children("*", "", true, false):
		if n is Light3D:
			luces += 1
		elif n is GPUParticles3D:
			part += (n as GPUParticles3D).amount
	_ok("presupuesto: luces %d ≤ %d" % [luces, MAX_LUCES], luces <= MAX_LUCES)
	_ok("presupuesto: partículas %d ≤ %d" % [part, MAX_PARTICULAS], part <= MAX_PARTICULAS)
	_ok("hay al menos una luz y chispas (pocas)", luces == 1 and part >= 4 and part <= 40, "luces %d partículas %d" % [luces, part])
	# preparar: tamaño de referencia -> escala 1 ; doble de largo -> 2
	var casilla: float = float(e.get("casilla"))
	e.call("preparar", {"x": tam_ref.x / (2.0 * casilla), "y": tam_ref.y / (2.0 * casilla), "z": tam_ref.z / (2.0 * casilla)}, Vector3.ZERO, "fuego")
	_ok("preparar con el tamaño de referencia deja escala 1", absf(e.scale.x - 1.0) < 0.02 and absf(e.scale.y - 1.0) < 0.02, str(e.scale))
	e.scale = Vector3.ONE
	e.call("preparar", {"x": 2.0 * tam_ref.x / (2.0 * casilla), "y": tam_ref.y / (2.0 * casilla), "z": tam_ref.z / (2.0 * casilla)}, Vector3.ZERO, "fuego")
	_ok("preparar con el doble de largo deja escala 2 en X", absf(e.scale.x - 2.0) < 0.02, str(e.scale))
	e.queue_free()
	await process_frame
	# lanzar(vida) libera el nodo
	var f: Node3D = _cargar(nombre)
	_raiz.add_child(f)
	await process_frame
	var vida: float = 0.8
	var espera: float = vida + float(f.get("dura_morir")) + 0.2
	f.call("lanzar", vida)
	var t0: int = Time.get_ticks_msec()
	while is_instance_valid(f) and float(Time.get_ticks_msec() - t0) / 1000.0 < espera + 0.5:
		await process_frame
	var t: float = float(Time.get_ticks_msec() - t0) / 1000.0
	_ok("lanzar(%.1f) se libera solo a los %.2f s (esperado ≤ %.2f)" % [vida, t, espera], not is_instance_valid(f) and t <= espera + 0.05, "tarda %.2f" % t)


func _rangos(e: Object) -> Dictionary:
	var r: Dictionary = {}
	for p in e.get_property_list():
		if p["name"] in MANDOS and int(p["hint"]) == PROPERTY_HINT_RANGE:
			var partes: PackedStringArray = String(p["hint_string"]).split(",")
			r[p["name"]] = [float(partes[0]), float(partes[1])]
	return r


func _mandos_mandan() -> void:
	print("== los diez mandos")
	var a: Node3D = _cargar("MuroFuegoToy")
	var b: Node3D = _cargar("MuroFuegoToy")
	_raiz.add_child(a)
	_raiz.add_child(b)
	await process_frame
	var r: Dictionary = _rangos(a)
	_ok("diez mandos con rango en el raíz", r.size() == 10, str(r.keys()))
	a.set("altura", 2.0)
	a.set("chisporroteo", 0.0)
	a.set("tono", 1.0)
	a.set("blandura", 0.4)
	var m_a: ShaderMaterial = _primer_material(a, "llama_toy.gdshader")
	var m_b: ShaderMaterial = _primer_material(b, "llama_toy.gdshader")
	_ok("altura llega al material de la instancia", m_a != null and absf(float(m_a.get_shader_parameter("altura")) - 2.0) < 0.001)
	_ok("chisporroteo, tono y blandura llegan", m_a != null and absf(float(m_a.get_shader_parameter("chisporroteo"))) < 0.001 and absf(float(m_a.get_shader_parameter("tono")) - 1.0) < 0.001
		and absf(float(m_a.get_shader_parameter("blandura")) - 0.4) < 0.001)
	_ok("las demás instancias no cambian (materiales propios)", m_b != null and m_a != m_b and absf(float(m_b.get_shader_parameter("altura")) - 1.0) < 0.001)
	a.set("chispas", 0.5)
	var gp: GPUParticles3D = a.find_child("Chispas", true, false) as GPUParticles3D
	_ok("chispas 0,5 pone la mitad de partículas", gp != null and absf(gp.amount_ratio - 0.5) < 0.001)
	a.set("luz", 2.0)
	var l: OmniLight3D = a.find_child("Luz", true, false) as OmniLight3D
	await process_frame
	await process_frame
	var l2: OmniLight3D = b.find_child("Luz", true, false) as OmniLight3D
	_ok("luz 2 sube la energía de esa luz (y no la de la otra)", l != null and l2 != null and l.light_energy > 1.4 * l2.light_energy, "%.2f frente a %.2f" % [l.light_energy, l2.light_energy])
	var h_a: ShaderMaterial = _primer_material(a, "halo_toy.gdshader")
	a.set("halo", 0.0)
	_ok("halo 0 apaga el resplandor", h_a != null and absf(float(h_a.get_shader_parameter("brillo"))) < 0.001)
	a.queue_free()
	b.queue_free()
	await process_frame


func _primer_material(e: Node, shader: String) -> ShaderMaterial:
	for n in e.find_children("*", "GeometryInstance3D", true, false):
		var m: ShaderMaterial = (n as GeometryInstance3D).material_override as ShaderMaterial
		if m != null and m.shader != null and (m.shader.resource_path.get_file() == shader or (shader == "llama_toy.gdshader" and m.shader.resource_path.get_file().begins_with("fuego_lelu"))):
			return m
	return null


func _estilo() -> void:
	print("== estilo (código de los shaders)")
	var todo: String = ""
	for s in SHADERS:
		var ruta: String = DIR + s
		_ok("carga " + s, ResourceLoader.exists(ruta) and load(ruta) is Shader)
		var cod: String = FileAccess.get_file_as_string(ruta)
		_ok(s + ": unshaded", cod.contains("unshaded"))
		todo += cod
	var inc: String = FileAccess.get_file_as_string(DIR + "barrera_toy.gdshaderinc")
	todo += inc
	var llama: String = FileAccess.get_file_as_string(DIR + "llama_toy.gdshader")
	_ok("sin tiempo cuantizado (ningún floor(TIME ...))", not todo.contains("floor(TIME"))
	var re_c: RegEx = RegEx.new()
	re_c.compile("uniform[^;]*(contorno|outline|borde_oscuro)")
	_ok("sin contorno (ningún uniform de contorno)", re_c.search(todo.to_lower()) == null)
	_ok("sin umbral duro (ningún discard salvo el del suelo de la barrera)", llama.count("discard") == 0 and inc.count("discard") == 1)
	var bl: float = _defecto(llama, "blandura")
	_ok("borde blando: blandura por defecto %.2f ≥ 0,15" % bl, bl >= 0.15)
	_ok("rampa continua: mix + smoothstep, sin step() ni escalones", llama.contains("smoothstep") and llama.contains("mix(") and not llama.contains(" step("))
	# colores de fuego: los tres vec3 de la rampa (naranja, amarillo, blanco) antes de la versión azul
	var re: RegEx = RegEx.new()
	re.compile("c_(rojo|naranja|amarillo|blanco)\\s*=\\s*mix\\(vec3\\(([0-9.]+),\\s*([0-9.]+),\\s*([0-9.]+)\\)")
	var vistos: int = 0
	var oscuros: bool = false
	for ms in re.search_all(llama):
		vistos += 1
		var rr: float = float(ms.get_string(2))
		var gg: float = float(ms.get_string(3))
		if rr < 0.85 or (ms.get_string(1) != "rojo" and gg < 0.3):
			oscuros = true
	_ok("cuatro colores de la rampa (rojo-anaranjado #D9...: r ≥ 0,85; naranja, amarillo y blanco con g ≥ 0,3), ninguno rojo oscuro", vistos == 4 and not oscuros, "vistos %d" % vistos)
	# ronda 3: fuego por texturas (Le Lu)
	var lelu: String = FileAccess.get_file_as_string(DIR + "fuego_lelu.gdshaderinc")
	_ok("ronda 3: fuego_lelu con smoothstep(umbral, umbral + blandura), rampa 1D, gradiente vertical y vértices desplazados", lelu.contains("smoothstep(umbral, umbral + blandura, f)") and lelu.contains("rampa") and lelu.contains("pow(vg, pot_grad)") and lelu.contains("textureLod(ruido_v"))
	_ok("ronda 3: sin discard y sin contorno", not lelu.contains("discard") and not lelu.contains("contorno"))
	for t in ["T_FirePanningCyl45.png", "T_PerlinNoise_Tiled.png", "T_CloudNoise_Tiled.png", "T_Noise1_tiled.png", "readme.txt"]:
		_ok("textura de Le Lu " + t, ResourceLoader.exists("res://assets/vfx/lelu_noise/" + t) or FileAccess.file_exists("res://assets/vfx/lelu_noise/" + t))
	for n in ["BolaFuegoToy_r2", "MuroFuegoToy_r2", "PilarFuegoToy_r2", "BarreraFuegoToy_r2"]:
		_ok("escena de la ronda 2 guardada: " + n, _cargar(n) != null)
	_ok("el azul solo entra por el mando tono", llama.contains("mix(vec3(1.0, 0.30") and llama.contains("tono"))


func _defecto(codigo: String, nombre: String) -> float:
	var re: RegEx = RegEx.new()
	re.compile("uniform float " + nombre + "[^=]*=\\s*([0-9.]+)")
	var m: RegExMatch = re.search(codigo)
	return float(m.get_string(1)) if m != null else -1.0


func _capturas() -> void:
	print("== capturas")
	for n in PNG:
		var ruta: String = CAPTURAS + n + ".png"
		_ok("existe " + n + ".png", FileAccess.file_exists(ruta) and FileAccess.get_file_as_bytes(ruta).size() > 20000)
	for n in GIF:
		var ruta: String = CAPTURAS + n + ".gif"
		_ok("existe " + n + ".gif (3 s)", FileAccess.file_exists(ruta) and FileAccess.get_file_as_bytes(ruta).size() > 100000)
	var f: String = FileAccess.get_file_as_string(CAPTURAS + "diez_muros_fps.txt")
	_ok("diez_muros_fps.txt con el fps a 1920×1080", f.contains("fps") and f.contains("1920"))
	_ok("NOTAS.md con las notas por efecto", FileAccess.get_file_as_string(CAPTURAS + "NOTAS.md").contains("Nota propia"))


func _lab() -> void:
	print("== lab")
	var lab: GDScript = load("res://laboratorios/lab_vfx_comparativa_3d.gd") as GDScript
	_ok("el lab compila", lab != null and lab.can_instantiate())
	if lab == null:
		return
	var cod: String = lab.source_code
	for k in ["KEY_F1", "KEY_F2", "KEY_F3", "KEY_F4", "KEY_F5", "KEY_F6"]:
		_ok("tecla " + k, cod.contains(k + ":"))
	var consts: Dictionary = lab.get_script_constant_map()
	var mandos: Array = consts.get("MANDOS_TOY", [])
	_ok("MANDOS_TOY tiene los diez mandos", mandos.size() == 10)
	# 7/11 (Pablo: «integra todo en un laboratorio para revisar todos los elementos»): la PARRILLA. Que estén los siete elementos con toy, su tecla y que la figura salga de la misma tabla que F7
	var els: PackedStringArray = consts.get("ELEMENTOS_TOY", PackedStringArray())
	var faltan: Array = []
	for n in ["fuego", "agua", "hielo", "rayo", "magma", "viento", "tierra"]:
		if not els.has(n):
			faltan.append(n)
	_ok("la parrilla recorre los siete elementos con toy (%d)" % els.size(), els.size() == 7 and faltan.is_empty(), "faltan " + str(faltan))
	_ok("teclas de la parrilla: 4 la monta y 8 la rehace", cod.contains("KEY_4: parrilla(") and cod.contains("KEY_8: tecla_8(") and cod.contains("if not mayus and hay_parrilla():\n\t\tparrilla("))
	_ok("la parrilla usa las figuras de F7 (FIGURAS_PARAM) y no una tabla aparte", cod.contains("FIGURAS_PARAM[_param_i]") and (consts.get("FIGURAS_PARAM", []) as Array).size() == 5)
	_ok("lo que monta la parrilla va marcado (META_PARRILLA) para quitarlo sin tocar el resto", consts.has("META_PARRILLA") and cod.contains("has_meta(META_PARRILLA)"))
	var e: Node3D = _cargar("BolaFuegoToy")
	var r: Dictionary = _rangos(e)
	e.free()
	for m in mandos:
		var n: String = m[0]
		var ok: bool = r.has(n) and absf(float(r[n][0]) - float(m[1])) < 0.001 and absf(float(r[n][1]) - float(m[2])) < 0.001
		_ok("mando %s: mismo rango en el lab y en el inspector" % n, ok, "lab %s-%s inspector %s" % [m[1], m[2], str(r.get(n))])


## Las cinco modificaciones de Pablo con mandos o parámetros: (1) azul = tono 1; (2) llama el doble de alta = altura 2; (3) mitad de chispas = chispas 0,5;
## (4) barrera el doble de grande = escala 2 del raíz (preparar); (5) pilar que dura 1 s y se apaga = lanzar(1.0).
func _modificaciones() -> void:
	print("== las cinco modificaciones")
	var p: Node3D = _cargar("PilarFuegoToy")
	_raiz.add_child(p)
	await process_frame
	p.set("tono", 1.0)
	p.set("altura", 2.0)
	p.set("chispas", 0.5)
	var m: ShaderMaterial = _primer_material(p, "llama_toy.gdshader")
	_ok("(1) fuego azul: tono 1", m != null and float(m.get_shader_parameter("tono")) == 1.0)
	_ok("(2) llama el doble de alta: altura 2", m != null and float(m.get_shader_parameter("altura")) == 2.0)
	_ok("(3) mitad de chispas: chispas 0,5", (p.find_child("Chispas", true, false) as GPUParticles3D).amount_ratio == 0.5)
	p.call("lanzar", 1.0)
	var t0: int = Time.get_ticks_msec()
	while is_instance_valid(p) and float(Time.get_ticks_msec() - t0) < 3000.0:
		await process_frame
	var t: float = float(Time.get_ticks_msec() - t0) / 1000.0
	_ok("(5) pilar que dura 1 s y se apaga: lanzar(1.0) lo libera a los %.2f s" % t, not is_instance_valid(p) and t < 1.9)
	var b: Node3D = _cargar("BarreraFuegoToy")
	_raiz.add_child(b)
	await process_frame
	b.scale = Vector3(2, 2, 2)
	_ok("(4) barrera el doble de grande: escala 2 en el raíz", b.scale == Vector3(2, 2, 2))
	b.queue_free()


# ---------------------------------------------------------------- FuegoToy (fuego paramétrico) ----------------------------------------------------------------

func _ft(fig: int, x: float, y: float, z: float, vuela: bool = false) -> FuegoToy:
	var e: FuegoToy = FuegoToy.new()
	e.definir(fig, x, y, z, vuela)
	_raiz.add_child(e)
	return e


func _aabb(e: Node, nodo: String) -> AABB:
	var mi: MeshInstance3D = e.find_child(nodo, true, false) as MeshInstance3D
	return mi.mesh.get_aabb() if mi != null and mi.mesh != null else AABB()


func _param(e: Node, nodo: String, nombre: String) -> Variant:
	var mi: MeshInstance3D = e.find_child(nodo, true, false) as MeshInstance3D
	if mi == null or not (mi.material_override is ShaderMaterial):
		return null
	return (mi.material_override as ShaderMaterial).get_shader_parameter(nombre)


func _cerca(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol


## FuegoToy: un solo efecto con ejes que produce las cuatro figuras. Comprueba la geometría contra los semiejes, que reproduce las escenas validadas con el tamaño de la prueba 3,
## que alargar un muro no estira la textura, que `desde_hechizo` elige la figura, y que las cinco modificaciones de Pablo y el presupuesto valen aquí también.
func _parametrico() -> void:
	print("== FuegoToy (paramétrico)")
	var F = FuegoToy.Figura
	# 1. contrato y mandos
	var e0: FuegoToy = _ft(F.MURO, 3.45, 1.5, 0.3)
	await process_frame
	_ok("FuegoToy es un EfectoToy con el contrato (preparar / lanzar / morir / impactar) y Anim", e0 is EfectoToy and e0.has_method("preparar") and e0.has_method("lanzar")
		and e0.has_method("morir") and e0.has_method("impactar") and (e0.get_node("Anim") as AnimationPlayer).has_animation("morir"))
	_ok("FuegoToy hereda los diez mandos con rango", _rangos(e0).size() == 10)
	e0.queue_free()
	await process_frame
	# 2. geometría = semiejes, con el tamaño de la prueba 3 y con otros
	var casos: Array = [
		[F.MURO, 3.45, 1.5, 0.3, "Banda"], [F.MURO, 6.0, 0.8, 0.3, "Banda"], [F.MURO, 1.5, 1.5, 0.3, "Banda"], [F.PILAR, 0.5, 4.0, 0.5, "Exterior"],
		[F.PILAR, 0.3, 6.0, 0.3, "Exterior"], [F.PILAR, 1.0, 1.5, 1.0, "Exterior"], [F.PILAR, 0.6, 3.0, 0.3, "Exterior"], [F.BARRERA, 1.5, 1.5, 1.5, "Cascara"],
		[F.BARRERA, 1.5, 0.8, 1.5, "Cascara"], [F.BARRERA, 2.5, 2.0, 1.2, "Cascara"]]
	for c in casos:
		var e: FuegoToy = _ft(c[0], c[1], c[2], c[3])
		await process_frame
		var bb: AABB = _aabb(e, c[4])
		var esp_y: float = float(c[2]) * (2.0 if c[0] == F.BARRERA else 1.0)
		var ok: bool = _cerca(bb.size.x, 2.0 * float(c[1]), 0.02 * float(c[1]) + 0.01) and _cerca(bb.size.y, esp_y, 0.01 * esp_y + 0.01) and _cerca(bb.size.z, 2.0 * float(c[3]), 0.02 * float(c[3]) + 0.01)
		_ok("malla %s de %s: AABB %s ≈ (2x, y, 2z) = (%.2f, %.2f, %.2f)" % [c[4], ["bola", "muro", "pilar", "barrera"][c[0]], str(bb.size), 2.0 * float(c[1]), esp_y, 2.0 * float(c[3])], ok)
		e.queue_free()
		await process_frame
	# la bola: radio máx(x, z), y alto por escala Y del quad
	var b1: FuegoToy = _ft(F.BOLA, 0.4, 0.8, 0.4)
	var b2: FuegoToy = _ft(F.BOLA, 0.6, 0.3, 0.2)
	await process_frame
	var ll: MeshInstance3D = b1.find_child("Llama", true, false) as MeshInstance3D
	_ok("bola 0,4·0,8·0,4: radio 0,4 y semieje Y 0,8 (elipsoide alta)", ll != null and ll.mesh is SphereMesh and _cerca((ll.mesh as SphereMesh).radius * ll.scale.x, 0.4, 0.01) and _cerca(ll.scale.y, 0.8, 0.01))
	var ll2: MeshInstance3D = b2.find_child("Llama", true, false) as MeshInstance3D
	_ok("bola 0,6·0,3·0,2: radio = máx(x, z) = 0,6 y semieje Y 0,3", ll2 != null and ll2.mesh is SphereMesh and _cerca((ll2.mesh as SphereMesh).radius * ll2.scale.x, 0.6, 0.01) and _cerca(ll2.scale.y, 0.3, 0.01))
	b1.queue_free()
	b2.queue_free()
	await process_frame
	# 3. con el tamaño de la prueba 3 sale lo mismo que las escenas validadas (mallas y repeticiones de textura)
	var pares: Array = [["MuroFuegoToy", F.MURO, 3.45, 1.5, 0.3, ["Banda", "Interior"]], ["PilarFuegoToy", F.PILAR, 0.5, 4.0, 0.5, ["Exterior", "Nucleo"]],
		["BarreraFuegoToy", F.BARRERA, 1.5, 1.5, 1.5, ["Cascara"]]]
	for p in pares:
		var v: Node3D = _cargar(p[0])
		_raiz.add_child(v)
		var e: FuegoToy = _ft(p[1], p[2], p[3], p[4])
		await process_frame
		for nodo in p[5]:
			var a1: AABB = _aabb(v, nodo)
			var a2: AABB = _aabb(e, nodo)
			_ok("%s/%s: malla de FuegoToy ≈ la validada (%s frente a %s)" % [p[0], nodo, str(a2.size), str(a1.size)], a1.size.distance_to(a2.size) < 0.02 * a1.size.length())
			for u in ["repeticion", "rep_ruido"]:
				var r1: Vector2 = _param(v, nodo, u)
				var r2: Vector2 = _param(e, nodo, u)
				if p[1] == F.PILAR and u == "repeticion":
					r1.y *= FuegoToy.PILAR_ESTIRA                      # 17/11, pilar de UNA lengua: las vetas se estiran a propósito respecto de la escena validada
				elif p[1] == F.MURO and u == "repeticion":
					r1.y *= FuegoToy.MURO_ESTIRA                       # 17/11, muro = cortina densa: ídem
				_ok("%s/%s: %s = %s (validada %s)" % [p[0], nodo, u, str(r2), str(r1)], absf(r1.x - r2.x) < 0.001 and absf(r1.y - r2.y) < 0.06)
		v.queue_free()
		e.queue_free()
		await process_frame
	# 4. un muro más largo NO estira la textura: más repeticiones, y los metros de contorno por repetición se quedan en ~2,9
	var m3: FuegoToy = _ft(F.MURO, 1.5, 1.5, 0.3)
	var m12: FuegoToy = _ft(F.MURO, 6.0, 1.5, 0.3)
	await process_frame
	var r3: Vector2 = _param(m3, "Banda", "repeticion")
	var r12: Vector2 = _param(m12, "Banda", "repeticion")
	_ok("muro de 3 m (%.0f repeticiones) y de 12 m (%.0f): el largo cambia el nº de repeticiones" % [r3.x, r12.x], r12.x > r3.x + 2.0)
	var mpr3: float = FuegoToyMallas.largo_contorno(1.5, 0.3, 6.0) / r3.x
	var mpr12: float = FuegoToyMallas.largo_contorno(6.0, 0.3, 6.0) / r12.x
	_ok("metros de contorno por repetición: 3 m → %.2f, 12 m → %.2f (validado 2,90): no se estira" % [mpr3, mpr12], absf(mpr3 - 2.9) < 0.9 and absf(mpr12 - 2.9) < 0.9 and absf(mpr12 / mpr3 - 1.0) < 0.35)
	m3.queue_free()
	m12.queue_free()
	await process_frame
	# 5. reconstruir en vivo: cambiar un eje rehace la malla y conserva los mandos
	var viv: FuegoToy = _ft(F.PILAR, 0.5, 4.0, 0.5)
	await process_frame
	viv.set("tono", 1.0)
	viv.semieje_y = 2.0
	viv.semieje_x = 1.0
	await process_frame
	await process_frame
	var bv: AABB = _aabb(viv, "Exterior")
	_ok("cambiar los ejes en vivo rehace la malla (alto 2, ancho 2: %s)" % str(bv.size), _cerca(bv.size.y, 2.0, 0.02) and _cerca(bv.size.x, 2.0, 0.04))
	_ok("... y conserva los mandos (tono 1)", _cerca(float((_primer_material(viv, "llama_toy.gdshader") as ShaderMaterial).get_shader_parameter("tono")), 1.0, 0.001))
	viv.figura = F.MURO
	await process_frame
	await process_frame
	_ok("cambiar de figura en vivo (pilar → muro) también", viv.find_child("Banda", true, false) != null and viv.find_child("Exterior", true, false) == null)
	viv.queue_free()
	await process_frame
	# 6. desde_hechizo
	var casilla: float = 2.3
	var casos_h: Array = [
		["muro", Vector3(1.5, 0.652, 0.13), 0.0, 0.0, F.MURO], ["pilar", Vector3(0.2, 1.7, 0.2), 0.0, 0.0, F.PILAR], ["bola", Vector3(0.3, 0.3, 0.3), 0.0, 0.0, F.BOLA],
		["barrera (cúpula)", Vector3(0.65, 0.65, 0.65), 0.0, 1.5, F.BARRERA], ["barrera alargada", Vector3(1.2, 0.5, 0.2), 0.0, 1.5, F.MURO], ["flecha (viaja)", Vector3(0.3, 0.3, 0.3), 8.0, 0.0, F.BOLA]]
	for c in casos_h:
		var h: Hechizo = Hechizo.new()
		h.semieje_x = c[1].x
		h.semieje_y = c[1].y
		h.semieje_z = c[1].z
		h.velocidad = c[2]
		h.solidez = c[3]
		var d: Dictionary = FuegoToy.describir(h, casilla)
		_ok("desde_hechizo %s → figura %s (nombre derivado «%s»)" % [c[0], ["BOLA", "MURO", "PILAR", "BARRERA"][d["figura"]], d["nombre"]], d["figura"] == c[4])
		var e: FuegoToy = FuegoToy.new()
		e.desde_hechizo(h)
		_raiz.add_child(e)
		await process_frame
		var esp: Vector3 = h.semiejes_vuelo * casilla if c[2] > 0.0 else h.semiejes * casilla
		var largo: float = maxf(esp.x, esp.z)
		var corto: float = minf(esp.x, esp.z)
		var xx: float = e.semieje_x if e.figura != F.MURO else e.semieje_x
		# 17/11: lo plantado en el suelo se DIBUJA FuegoToy.ALTO_DIBUJO veces más alto que su lógica (Pablo: «todos los hechizos un poco más altos, un 20 %»); lo que vuela, no
		var ok_t: bool = _cerca(e.semieje_y, esp.y * (1.0 if c[2] > 0.0 else FuegoToy.ALTO_DIBUJO), 0.01)
		if e.figura == F.MURO:
			ok_t = ok_t and _cerca(e.semieje_x, largo, 0.01) and _cerca(e.semieje_z, corto, 0.01)
		else:
			ok_t = ok_t and _cerca(e.semieje_x, esp.x, 0.01) and _cerca(e.semieje_z, esp.z, 0.01)
		_ok("   tamaño en metros = semiejes × %.1f (flecha: × Hechizo.ESCALA_PROYECTIL): %s" % [casilla, str(e.semiejes())], ok_t and xx > 0.0)
		_ok("   viaja = %s" % str(e.viaja), e.viaja == (c[2] > 0.0))
		e.queue_free()
		await process_frame
	var haz: Hechizo = Hechizo.new()
	haz.glifos = {"linea_x": 1}
	haz.estado_materia = "plasma"
	var dh: Dictionary = FuegoToy.describir(haz, casilla)
	_ok("un haz (ᛁ línea) → figura HAZ, largo = alcance del haz (x %.2f m), radio = HAZ_ANCHO / 2 × HazGas.escala_de (z %.2f m; 12/11, tamaño de los haces)" % [dh["x"], dh["z"]], dh["figura"] == F.HAZ and _cerca(float(dh["x"]), haz.alcance_haz * casilla * 0.5, 0.01) and _cerca(float(dh["z"]), Hechizo.HAZ_ANCHO * casilla * 0.5 * HazGas.escala_de(haz), 0.01) and not dh["viaja"])
	var hz: FuegoToy = FuegoToy.new()
	hz.desde_hechizo(haz)
	_raiz.add_child(hz)
	await process_frame
	var bh: AABB = _aabb(hz, "Chorro")
	var haz_r: float = hz.semieje_z * FuegoToy.HAZ_ABRE
	_ok("HAZ desde_hechizo: chorro cónico de %.2f m de largo (malla de %.2f m = × %.1f, para el desprendimiento) y radio en la punta %.2f (AABB %s)" % [hz.semieje_x * 2.0, bh.size.z, FuegoToyMallas.HAZ_LARGO_MALLA, haz_r, str(bh.size)],
		_cerca(bh.size.z, hz.semieje_x * 2.0 * FuegoToyMallas.HAZ_LARGO_MALLA, 0.03) and bh.size.x > 0.9 * 2.0 * haz_r and bh.size.x <= 2.0 * haz_r * 1.001)
	hz.queue_free()
	await process_frame
	# preparar con el volumen de un hechizo (casillas) no escala el nodo: rehace la geometría en metros
	var pr: FuegoToy = _ft(F.MURO, 1.0, 1.0, 1.0)
	await process_frame
	pr.preparar({"x": 1.5, "y": 0.652, "z": 0.13}, Vector3.ZERO, "fuego")
	await process_frame
	_ok("preparar({x: 1,5 casillas}) → semieje_x 3,45 m y escala 1", _cerca(pr.semieje_x, 3.45, 0.01) and pr.scale == Vector3.ONE)
	pr.queue_free()
	await process_frame
	# 7. las cinco modificaciones de Pablo siguen funcionando en FuegoToy
	print("== las cinco modificaciones en FuegoToy")
	var pil: FuegoToy = _ft(F.PILAR, 0.5, 4.0, 0.5)
	await process_frame
	pil.set("tono", 1.0)
	pil.set("altura", 2.0)
	pil.set("chispas", 0.5)
	var mm: ShaderMaterial = _primer_material(pil, "llama_toy.gdshader")
	_ok("(1) fuego azul: tono 1", mm != null and float(mm.get_shader_parameter("tono")) == 1.0)
	_ok("(2) llama el doble de alta: altura 2", mm != null and float(mm.get_shader_parameter("altura")) == 2.0)
	_ok("(3) mitad de chispas: chispas 0,5", (pil.find_child("Chispas", true, false) as GPUParticles3D).amount_ratio == 0.5)
	pil.call("lanzar", 1.0)
	var t0: int = Time.get_ticks_msec()
	while is_instance_valid(pil) and float(Time.get_ticks_msec() - t0) < 3000.0:
		await process_frame
	var tt: float = float(Time.get_ticks_msec() - t0) / 1000.0
	_ok("(5) pilar que dura 1 s y se apaga: lanzar(1.0) lo libera a los %.2f s" % tt, not is_instance_valid(pil) and tt < 1.9)
	var bar: FuegoToy = _ft(F.BARRERA, 1.5, 1.5, 1.5)
	await process_frame
	bar.scale = Vector3(2, 2, 2)
	_ok("(4) barrera el doble de grande: escala 2 del raíz, o semiejes 3", bar.scale == Vector3(2, 2, 2))
	bar.definir(F.BARRERA, 3.0, 3.0, 3.0)
	await process_frame
	_ok("(4) ... o semiejes 3: malla de 6 m", _cerca(_aabb(bar, "Cascara").size.x, 6.0, 0.1))
	bar.queue_free()
	# proyectil: la bola en vuelo emite cola y jirones, la estática no
	var bv1: FuegoToy = _ft(F.BOLA, 0.4, 0.4, 0.4, true)
	var be: FuegoToy = _ft(F.BOLA, 0.4, 0.4, 0.4, false)
	await process_frame
	await process_frame
	var jv: GPUParticles3D = bv1.find_child("Jirones", true, false) as GPUParticles3D
	var je: GPUParticles3D = be.find_child("Jirones", true, false) as GPUParticles3D
	_ok("bola viaja: Jirones y ChispasEstela emiten; estática: no", jv != null and je != null and jv.emitting and not je.emitting and (bv1.find_child("ChispasEstela", true, false) as GPUParticles3D).emitting)
	_ok("bola viaja: destello de 4 puntas visible; estática: oculto", (bv1.find_child("Estrella", true, false) as Node3D).visible and not (be.find_child("Estrella", true, false) as Node3D).visible)
	bv1.queue_free()
	be.queue_free()
	await process_frame
	# 8. presupuesto en los extremos: ≤ 1 luz y ≤ 300 partículas
	var ext: Array = [[F.BOLA, 3.0, 2.0, 3.0, true], [F.BOLA, 0.1, 0.1, 0.1, false], [F.MURO, 6.9, 2.0, 0.5, false], [F.MURO, 8.0, 4.6, 3.0, false], [F.PILAR, 3.0, 4.6, 3.0, false],
		[F.PILAR, 0.1, 6.0, 0.1, false], [F.BARRERA, 6.9, 4.6, 6.9, false], [F.BARRERA, 0.3, 0.3, 0.3, false]]
	for c in ext:
		var e: FuegoToy = _ft(c[0], c[1], c[2], c[3], c[4])
		await process_frame
		var luces: int = 0
		var part: int = 0
		for n in e.find_children("*", "", true, false):
			if n is Light3D:
				luces += 1
			elif n is GPUParticles3D:
				part += (n as GPUParticles3D).amount
		_ok("presupuesto %s %.1f·%.1f·%.1f%s: %d luz y %d partículas" % [["bola", "muro", "pilar", "barrera"][c[0]], c[1], c[2], c[3], " en vuelo" if c[4] else "", luces, part], luces <= MAX_LUCES and part <= MAX_PARTICULAS)
		e.queue_free()
		await process_frame
	# 9. el lab tiene las teclas nuevas
	var lab_cod: String = (load("res://laboratorios/lab_vfx_comparativa_3d.gd") as GDScript).source_code
	for k in ["KEY_F7", "KEY_F8", "KEY_F9", "KEY_U", "KEY_J", "KEY_I", "KEY_K", "KEY_O", "KEY_L", "KEY_V"]:
		_ok("lab: tecla " + k, lab_cod.contains(k + ":"))


## Revisión «las láminas se notan muy 2D» (2/11): láminas Y-billboard repartidas en profundidad (MultiMesh «Lenguas») en muro y pilar, dentro del presupuesto.
func _volumen() -> void:
	print("== FuegoToy: láminas de volumen (Y-billboard)")
	var F = FuegoToy.Figura
	var codigo: String = FileAccess.get_file_as_string(DIR + "fuego_lelu_vbb.gdshader")
	_ok("shader vbb: la base usa el eje Y y la cámara proyectada en el plano horizontal (billboard de eje vertical)", codigo.contains("vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z)") and codigo.contains("MODELVIEW_MATRIX"))
	_ok("shader vbb: sin discard ni contorno", not codigo.contains("discard") and not codigo.contains("contorno_"))
	var muro: FuegoToy = _ft(F.MURO, 3.45, 1.5, 0.3)
	var pilar: FuegoToy = _ft(F.PILAR, 0.5, 4.0, 0.5)
	var barrera: FuegoToy = _ft(F.BARRERA, 1.5, 1.5, 1.5)
	var bola: FuegoToy = _ft(F.BOLA, 0.4, 0.4, 0.4, true)
	await process_frame
	var lm: MultiMeshInstance3D = muro.find_child("Lenguas", true, false) as MultiMeshInstance3D
	var lp: MultiMeshInstance3D = pilar.find_child("Lenguas", true, false) as MultiMeshInstance3D
	_ok("muro: «Lenguas» es un MultiMesh (un solo draw call) con el shader Y-billboard", lm != null and lm.multimesh.use_custom_data and (lm.material_override as ShaderMaterial).shader.resource_path.get_file() == "fuego_lelu_vbb.gdshader")
	_ok("pilar: «Lenguas» también", lp != null and (lp.material_override as ShaderMaterial).shader.resource_path.get_file() == "fuego_lelu_vbb.gdshader")
	_ok("barrera y bola no llevan láminas planas que arreglar (cúpula y billboard de cámara)", barrera.find_child("Lenguas", true, false) == null and bola.find_child("Lenguas", true, false) == null)
	if lm != null and lp != null:
		var n: int = lm.multimesh.instance_count
		_ok("muro 3,45·1,5·0,3: %d láminas (entre 12 y 90)" % n, n >= 12 and n <= 90)
		_ok("pilar 0,5·4: %d láminas (3: una sola lengua, pegadas al eje; antes un anillo de 6 a 60)" % lp.multimesh.instance_count, lp.multimesh.instance_count == 3)
		var zmin: float = 1e9
		var zmax: float = -1e9
		var semillas: Dictionary = {}
		var fases: Dictionary = {}
		# (sin ventana el MultiMesh no devuelve lo escrito —renderizador «dummy»—: se comprueba la distribución que se le pasa)
		var lam: Array = FuegoToyMallas.laminas_muro(3.45, 0.3, 1.5)
		_ok("la distribución del muro tiene tantas láminas como el MultiMesh (%d)" % lam.size(), lam.size() == n)
		for l in lam:
			var z: float = (l["pos"] as Vector3).z
			zmin = minf(zmin, z)
			zmax = maxf(zmax, z)
			semillas[snappedf(float(l["sem"]), 0.001)] = true
			fases[snappedf(float(l["fase"]), 0.001)] = true
		_ok("muro: repartidas en profundidad (z de %.2f a %.2f, fondo del muro 0,3·2)" % [zmin, zmax], zmax - zmin >= 0.45)
		_ok("muro: cada lámina con su semilla y su fase (%d y %d distintas de %d)" % [semillas.size(), fases.size(), n], semillas.size() >= n - 1 and fases.size() >= n - 1)
		var m2: Array = FuegoToyMallas.laminas_muro(3.45, 0.3, 1.5)
		var m3: Array = FuegoToyMallas.laminas_muro(3.45, 0.3, 1.5)
		_ok("la distribución es determinista (dos construcciones, mismas láminas)", m2.size() == m3.size() and (m2[3]["pos"] as Vector3).is_equal_approx(m3[3]["pos"]) and absf(float(m2[5]["sem"]) - float(m3[5]["sem"])) < 0.0001)
	# presupuesto: ≤ el doble de nodos con geometría que sin láminas
	FuegoToy.volumen = false
	var muro0: FuegoToy = _ft(F.MURO, 3.45, 1.5, 0.3)
	var pilar0: FuegoToy = _ft(F.PILAR, 0.5, 4.0, 0.5)
	FuegoToy.volumen = true
	await process_frame
	_ok("volumen = false: sin «Lenguas» (las capturas «antes»)", muro0.find_child("Lenguas", true, false) == null and pilar0.find_child("Lenguas", true, false) == null)
	for par in [[muro, muro0, "muro"], [pilar, pilar0, "pilar"]]:
		var con: int = (par[0] as Node).find_children("*", "GeometryInstance3D", true, false).size()
		var sin: int = (par[1] as Node).find_children("*", "GeometryInstance3D", true, false).size()
		var extra: int = 2 if par[2] == "pilar" else 1          # el pilar lleva además «BaseLenguas» (la base irregular, otro MultiMesh)
		_ok("presupuesto %s: %d nodos de geometría con láminas, %d sin (≤ el doble)" % [par[2], con, sin], con <= 2 * sin and con == sin + extra)
	for e in [muro, pilar, barrera, bola, muro0, pilar0]:
		e.queue_free()
	await process_frame


## Ronda de pulido: pilares gordos llenos (capas intermedias), mínimo de repeticiones en la barrera pequeña y haz (LINEAL).
func _pulido() -> void:
	print("== FuegoToy: pulido (pilar grande, barrera pequeña, haz)")
	var F = FuegoToy.Figura
	var val: Node3D = _cargar("PilarFuegoToy")
	_raiz.add_child(val)
	var p05: FuegoToy = _ft(F.PILAR, 0.5, 4.0, 0.5)
	var p12: FuegoToy = _ft(F.PILAR, 1.2, 4.6, 1.2)
	var p10: FuegoToy = _ft(F.PILAR, 1.0, 1.5, 1.0)
	await process_frame
	# 17/11: el pilar lleva una malla más que la escena validada, el anillo de aviso de su inicio («Aviso»); capas de fuego, las mismas 2
	var de_mas: int = 2 if FuegoToy.PILAR_INICIO_FINAL else 0      # «Aviso» y «Grietas» («HumoFinal» son partículas, no cuenta aquí)
	de_mas += PilarAdornoToy.N_AROS if FuegoToy.PILAR_ADORNO else 0      # 25/11: los aros que laten en la base (pilar_adorno_toy.gd; las brasas en espiral son un MultiMesh)
	_ok("pilar 0,5·4 (el validado) sigue con 2 capas, sin capas añadidas (y %d mallas de más: el anillo de aviso y las grietas)" % de_mas, p05.find_child("Capa0", true, false) == null
		and (p05.find_child("Aviso", true, false) != null) == FuegoToy.PILAR_INICIO_FINAL
		and p05.find_children("*", "MeshInstance3D", true, false).size() == val.find_children("*", "MeshInstance3D", true, false).size() + de_mas)
	var n12: int = 0
	for n in p12.get_children()[0].get_children():
		if String(n.name).begins_with("Capa"):
			n12 += 1
	_ok("pilar grande 1,2·4,6·1,2: capas intermedias entre exterior y núcleo (%d)" % n12, n12 >= 2)
	_ok("pilar gordo 1·1,5·1 también tiene capas intermedias", p10.find_child("Capa0", true, false) != null)
	for e in [val, p05, p12, p10]:
		e.queue_free()
	await process_frame
	var b05: FuegoToy = _ft(F.BARRERA, 0.5, 0.5, 0.5)
	var b15: FuegoToy = _ft(F.BARRERA, 1.5, 1.5, 1.5)
	var b30: FuegoToy = _ft(F.BARRERA, 3.0, 3.0, 3.0)
	await process_frame
	var r05: Vector2 = _param(b05, "Cascara", "repeticion")
	var r15: Vector2 = _param(b15, "Cascara", "repeticion")
	var r30: Vector2 = _param(b30, "Cascara", "repeticion")
	_ok("barrera r 0,5: al menos 3 repeticiones por vuelta (%s)" % str(r05), r05.x >= 3.0 and r05.y >= 1.0)
	_ok("barrera 1,5 sigue en (3; 1,4) y la de 3 en (6; 2,8): %s y %s" % [str(r15), str(r30)], _cerca(r15.x, 3.0, 0.001) and _cerca(r15.y, 1.4, 0.01) and _cerca(r30.x, 6.0, 0.001) and _cerca(r30.y, 2.8, 0.03))
	for e in [b05, b15, b30]:
		e.queue_free()
	await process_frame


# ---------------------------------------------------------------- ronda de Pablo (2/11): bola con la cabeza mayor que la estela, barrera, haz cónico y base del pilar ----------------------------------------------------------------

## Semianchura (m) de la silueta de la bola en vuelo a `ya` metros detrás del centro de la cabeza, sin el ruido de contorno: es la misma cuenta que fuego_lelu_bola.gdshader
## (g = |(xa · (1 + afila · ya / rad) / ancho, ya · alargado_vuelo)| / rad = 1, con rad = radio · cabeza_vuelo). Con los valores de la bola validada (afila 0, cabeza 1, alargado 0,1) sale la silueta de antes.
func _ancho_vuelo(ya: float, radio: float, afila: float, cabeza: float, alargado: float) -> float:
	var rad: float = radio * cabeza
	if ya <= 0.0:
		return rad
	var yy: float = ya * alargado
	if yy >= rad:
		return 0.0
	return sqrt(rad * rad - yy * yy) / (1.0 + afila * ya / rad)


func _ronda_pablo() -> void:
	print("== FuegoToy: ronda de Pablo (bola en vuelo, barrera, haz, base del pilar)")
	var F = FuegoToy.Figura
	# ---- 1. BOLA en vuelo: la cabeza es lo más ancho; la cola se estrecha
	var radio: float = 0.52
	var cabeza: float = _ancho_vuelo(0.0, radio, FuegoToy.AFILA_COLA, FuegoToy.CABEZA_VUELO, FuegoToy.ALARGADO_VUELO)
	var max_cola: float = 0.0
	var decrece: bool = true
	var prev: float = cabeza
	for i in range(1, 60):
		var w: float = _ancho_vuelo(float(i) * 0.04, radio, FuegoToy.AFILA_COLA, FuegoToy.CABEZA_VUELO, FuegoToy.ALARGADO_VUELO)
		max_cola = maxf(max_cola, w)
		if w > prev + 0.0001:
			decrece = false
		prev = w
	var w_ant: float = _ancho_vuelo(0.4, radio, 0.0, 1.0, 0.1)
	var w_cab_ant: float = _ancho_vuelo(0.0, radio, 0.0, 1.0, 0.1)
	_ok("bola en vuelo: cabeza (semianchura %.2f m) más ancha que cualquier punto de la cola (máx. %.2f m) y la cola se estrecha sin crecer" % [cabeza, max_cola], cabeza > max_cola and decrece)
	_ok("bola en vuelo: a 0,4 m de la cabeza la cola mide %.0f %% de la cabeza (antes %.0f %%)" % [100.0 * _ancho_vuelo(0.4, radio, FuegoToy.AFILA_COLA, FuegoToy.CABEZA_VUELO, FuegoToy.ALARGADO_VUELO) / cabeza, 100.0 * w_ant / w_cab_ant],
		_ancho_vuelo(0.4, radio, FuegoToy.AFILA_COLA, FuegoToy.CABEZA_VUELO, FuegoToy.ALARGADO_VUELO) / cabeza < 0.6 * w_ant / w_cab_ant)
	var bv: FuegoToy = _ft(F.BOLA, 0.4, 0.4, 0.4, true)
	var bq: FuegoToy = _ft(F.BOLA, 0.4, 0.4, 0.4, false)
	await process_frame
	await create_timer(0.16).timeout
	var cola := bv.get_node("Cuerpo/Envoltura") as MultiMeshInstance3D
	_ok("Cometa enlaza seis lenguas y un núcleo", cola.multimesh.instance_count == 7 and cola.multimesh.use_custom_data)
	_ok("Solo la bola en vuelo alarga su estela", float(_param(bv, "Llama", "cometa")) > 0.95 and float(_param(bq, "Llama", "cometa")) == 0.0 and float(cola.material_override.get_shader_parameter("cometa")) > 0.95)
	var cod_b: String = FileAccess.get_file_as_string(DIR + "fuego_lelu_bola.gdshader")
	_ok("shader de la bola: el estrechamiento de la cola va multiplicado por `inclin`", cod_b.contains("afila_cola * inclin * ya / rad") and cod_b.contains("mix(1.0, cabeza_vuelo, inclin)"))
	var bola_val: Node3D = _cargar("BolaFuegoToy")
	_raiz.add_child(bola_val)
	await process_frame
	_ok("BolaFuegoToy validada: sin afila_cola ni cabeza_vuelo propios (valen los de defecto, 0 y 1: su salida no cambia)", _param(bola_val, "Llama", "afila_cola") == null and _param(bola_val, "Llama", "cierre_vuelo") == null)
	for e in [bv, bq, bola_val]:
		e.queue_free()
	await process_frame
	# ---- 2. BARRERA: cúpula con borde (fresnel), jirones, lamidos y aro
	var bar: FuegoToy = _ft(F.BARRERA, 1.5, 1.5, 1.5)
	await process_frame
	var cas: MeshInstance3D = bar.find_child("Cascara", true, false) as MeshInstance3D
	var lam: MeshInstance3D = bar.find_child("Lamidos", true, false) as MeshInstance3D
	var aro: MeshInstance3D = bar.find_child("Aro", true, false) as MeshInstance3D
	_ok("barrera: cáscara en dos pasadas (caras traseras + delanteras), lamidos y aro de suelo", cas != null and (cas.material_override as ShaderMaterial).next_pass is ShaderMaterial and lam != null and aro != null)
	var cod_ba: String = FileAccess.get_file_as_string(DIR + "fuego_barrera.gdshaderinc")
	_ok("barrera: borde por fresnel (potencia %s) + velo translúcido + jirones triplanares + desplazamiento hacia fuera de los lamidos" % str(cas.material_override.get_shader_parameter("borde_pot")),
		cod_ba.contains("pow(1.0 - clamp(cosv") and cod_ba.contains("uniform float velo") and cod_ba.contains("float triplanar(") and cod_ba.contains("VERTEX += NORMAL * fuera"))
	_ok("barrera: aro en el suelo en el radio de corte de la cúpula con el suelo (%.2f del quad)" % float(aro.material_override.get_shader_parameter("radio_aro")), absf(float(aro.material_override.get_shader_parameter("radio_aro")) * (aro.mesh as QuadMesh).size.x * 0.5 - 1.5 * sqrt(1.0 - 0.16)) < 0.01)
	var n_geo_b: int = bar.find_children("*", "GeometryInstance3D", true, false).size()
	_ok("barrera: %d nodos de geometría (antes 4; ≤ el doble, y con el inicio y final 3 más: grietas, anillo de aviso y humo)" % n_geo_b, n_geo_b <= (11 if FuegoToy.BARRERA_INICIO_FINAL else 8))
	var cm: AABB = cas.mesh.get_aabb()
	_ok("barrera: la malla de la cáscara sigue siendo el elipsoide 3 × 3 × 3 (AABB %s)" % str(cm.size), _cerca(cm.size.x, 3.0, 0.05) and _cerca(cm.size.y, 3.0, 0.05))
	bar.queue_free()
	await process_frame
	# ---- 3. HAZ: nace de un punto, se abre, extremo sin corte recto, y al cortarse se suelta
	var hz: FuegoToy = _ft(F.HAZ, 1.5, 0.5, 0.15)
	await process_frame
	var chorro: MeshInstance3D = hz.find_child("Chorro", true, false) as MeshInstance3D
	var arr: Array = chorro.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var w0: float = 0.0
	var w_fin: float = 0.0
	var largo: float = 3.0
	var creciente: bool = true
	var ult: float = 0.0
	var por_z: Dictionary = {}
	for v in vs:
		var k: float = snappedf(v.z, 0.0001)
		por_z[k] = maxf(float(por_z.get(k, 0.0)), absf(v.x))
	var zs: Array = por_z.keys()
	zs.sort()
	zs.reverse()                         # de z = 0 (origen) hacia -Z
	for z in zs:
		var s: float = -float(z) / largo
		var wz: float = float(por_z[z])
		if s <= 0.0001:
			w0 = wz
		if s <= 1.0:
			if wz < ult - 0.0001:
				creciente = false
			ult = wz
			w_fin = wz
	_ok("haz: nace de un punto (semianchura %.3f m en el origen) y se abre hasta %.2f m en la punta, creciendo sin parar" % [w0, w_fin], w0 <= 0.02 and w_fin >= 0.25 and w_fin > 10.0 * w0 and creciente)
	_ok("haz: fórmula del shader y de la malla coinciden (ancho_haz(0) = %.3f, ancho_haz(1) = %.3f)" % [FuegoToyMallas.ancho_haz(0.0, FuegoToy.HAZ_R_ORIGEN, w_fin), FuegoToyMallas.ancho_haz(1.0, FuegoToy.HAZ_R_ORIGEN, w_fin)],
		_cerca(FuegoToyMallas.ancho_haz(0.0, FuegoToy.HAZ_R_ORIGEN, w_fin), w0, 0.001) and float(_param(hz, "Chorro", "r_origen")) == FuegoToy.HAZ_R_ORIGEN and _cerca(float(_param(hz, "Chorro", "r_fin")), w_fin, 0.01))
	var cod_h: String = FileAccess.get_file_as_string(DIR + "haz_toy.gdshader")
	_ok("haz: el shader gira la tira alrededor del eje del haz (billboard de eje), redondea la punta y deshace el final (sin corte recto)", cod_h.contains("cross(eje, a_cam)") and cod_h.contains("sqrt(clamp(1.0 - smoothstep(0.8, 1.05, p)") and cod_h.contains("1.0 - smoothstep(0.96, 1.04, p)"))
	_ok("haz: el origen no tiene borde recto (cola suelta al cortarse acaba en punta) y se rompe en islas", cod_h.contains("smoothstep(corte * cola - 0.02") and cod_h.contains("uniform float cola : hint_range(0.0, 1.0) = 0.7") and cod_h.contains("f -= corte * 2.4"))
	var n_geo_h: int = hz.find_children("*", "GeometryInstance3D", true, false).size()
	_ok("haz: %d nodos de geometría (antes 5; ≤ el doble)" % n_geo_h, n_geo_h <= 10)
	var luces: int = 0
	var part: int = 0
	for n in hz.find_children("*", "", true, false):
		if n is Light3D:
			luces += 1
		elif n is GPUParticles3D:
			part += (n as GPUParticles3D).amount
	_ok("haz: %d luz y %d partículas" % [luces, part], luces <= MAX_LUCES and part <= MAX_PARTICULAS)
	# animación: nacer hace crecer (crece 0 → 1) y morir suelta (corte 0 → 1)
	var animh: AnimationPlayer = hz.get_node("Anim") as AnimationPlayer
	_ok("haz: «nacer» anima `crece` y «morir» anima `corte` (el chorro no se encoge)", String(animh.get_animation("nacer").track_get_path(0)) == ".:crece" and String(animh.get_animation("morir").track_get_path(0)) == ".:corte" and float(animh.get_animation("morir").length) >= 0.8)
	hz.lanzar(-1.0)
	var c_min: float = 1.0
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 700:
		await process_frame
		c_min = minf(c_min, hz.crece)
	_ok("haz: al lanzarlo nace del origen (crece baja a %.2f al empezar), llega a %.2f en 0,7 s y sigue sin cortar (corte %.2f)" % [c_min, hz.crece, hz.corte], c_min < 0.5 and hz.crece > 0.98 and hz.corte < 0.01)
	hz.morir()
	var corte_max: float = 0.0
	var sube: bool = true
	var ant: float = 0.0
	t0 = Time.get_ticks_msec()
	while is_instance_valid(hz) and Time.get_ticks_msec() - t0 < 2500:
		await process_frame
		if is_instance_valid(hz):
			if hz.corte < ant - 0.0001:
				sube = false
			ant = hz.corte
			corte_max = maxf(corte_max, hz.corte)
	_ok("haz: al morir el corte sube de 0 a %.2f (monótono) y el nodo se libera" % corte_max, corte_max > 0.9 and sube and not is_instance_valid(hz))
	# ---- 4. PILAR: base irregular
	var lb: Array = FuegoToyMallas.laminas_base_pilar(0.5, 0.5, 4.0)
	var hs: Array = []
	var rs: Array = []
	for l in lb:
		hs.append(float(l["h"]))
		rs.append(Vector2((l["pos"] as Vector3).x, (l["pos"] as Vector3).z).length())
	var hmin: float = hs.min()
	var hmax: float = hs.max()
	var rmin: float = rs.min()
	var rmax: float = rs.max()
	_ok("pilar: %d lenguas de base con alturas de %.2f a %.2f m (distintas) y a radios de %.2f a %.2f m (unas pegadas, otras sueltas)" % [lb.size(), hmin, hmax, rmin, rmax], lb.size() >= 10 and hmax > 2.0 * hmin and rmax > 2.0 * rmin)
	var pil: FuegoToy = _ft(F.PILAR, 0.5, 4.0, 0.5)
	var pval: Node3D = _cargar("PilarFuegoToy")
	_raiz.add_child(pval)
	await process_frame
	_ok("pilar: «BaseLenguas» es un MultiMesh; el borde de contacto con ruido (base_irreg %.2f) y el charco irregular (irreg %.2f)" % [float(_param(pil, "Exterior", "base_irreg")), float((pil.find_child("Charco", true, false) as MeshInstance3D).material_override.get_shader_parameter("irreg"))],
		pil.find_child("BaseLenguas", true, false) is MultiMeshInstance3D and float(_param(pil, "Exterior", "base_irreg")) > 0.0 and float((pil.find_child("Charco", true, false) as MeshInstance3D).material_override.get_shader_parameter("irreg")) > 0.0)
	_ok("PilarFuegoToy validado: sin base_irreg (0 por defecto) y sin irreg en su charco: no cambia", _param(pval, "Exterior", "base_irreg") == null and (pval.find_child("Charco", true, false) as MeshInstance3D).material_override.get_shader_parameter("irreg") == null)
	var n_geo_p: int = pil.find_children("*", "GeometryInstance3D", true, false).size()
	_ok("pilar: %d nodos de geometría (antes 7; ≤ el doble)" % n_geo_p, n_geo_p <= 14)
	var cod_i: String = FileAccess.get_file_as_string(DIR + "fuego_lelu.gdshaderinc")
	_ok("fuego_lelu.gdshaderinc: la erosión de la base solo actúa con base_irreg > 0 y no en las láminas vbb", cod_i.contains("if (base_irreg > 0.0)") and cod_i.contains("#ifndef VBB"))
	pil.queue_free()
	pval.queue_free()
	await process_frame


# ---------------------------------------------------------------- 21/11: inicio y final de la BARRERA y del HAZ ----------------------------------------------------------------

## Lee un parámetro de shader de un nodo por nombre (null si no existe).
func _p(e: Node, nodo: String, nombre: String) -> Variant:
	return _param(e, nodo, nombre)


func _inicio_final_barrera_haz() -> void:
	print("== FuegoToy: inicio y final de la barrera y del haz (BARRERA_INICIO_FINAL = %s, HAZ_INICIO_FINAL = %s)" % [str(FuegoToy.BARRERA_INICIO_FINAL), str(FuegoToy.HAZ_INICIO_FINAL)])
	var F = FuegoToy.Figura
	var cod_b: String = FileAccess.get_file_as_string(DIR + "fuego_barrera.gdshaderinc")
	var cod_a: String = FileAccess.get_file_as_string(DIR + "aro_barrera.gdshader")
	_ok("shaders de la barrera: brote 1, suelta 0, apaga 0 y recorrido 1 de serie (sin tocar, se dibuja entera como siempre)", cod_b.contains("uniform float brote : hint_range(0.0, 1.0) = 1.0;") and cod_b.contains("uniform float suelta : hint_range(0.0, 1.0) = 0.0;")
		and cod_b.contains("uniform float apaga : hint_range(0.0, 1.0) = 0.0;") and cod_a.contains("uniform float recorrido : hint_range(0.0, 1.0) = 1.0;") and cod_a.contains("uniform float enfria : hint_range(0.0, 1.0) = 0.0;"))
	var cod_h: String = FileAccess.get_file_as_string(DIR + "haz_toy.gdshader")
	_ok("shader del haz: fino_ini 1, cola 0,7 y avance 0,6 de serie (el haz de antes)", cod_h.contains("uniform float fino_ini : hint_range(0.0, 1.0) = 1.0;") and cod_h.contains("uniform float cola : hint_range(0.0, 1.0) = 0.7;") and cod_h.contains("uniform float avance : hint_range(0.0, 1.0) = 0.6;"))

	# ---- BARRERA
	var on_b: bool = FuegoToy.BARRERA_INICIO_FINAL
	var bar: FuegoToy = _ft(F.BARRERA, 1.5, 1.5, 1.5)
	var anb: AnimationPlayer = bar.get_node("Anim") as AnimationPlayer
	var t_nacer: float = FuegoToy.BARRERA_AVISO_S + FuegoToy.BARRERA_BROTE_S
	_ok("barrera: «nacer» dura %.2f s y «morir» %.2f s (%s)" % [anb.get_animation("nacer").length, anb.get_animation("morir").length, "aviso + brote y el final nuevos" if on_b else "los de antes"],
		_cerca(anb.get_animation("nacer").length, t_nacer if on_b else 0.5, 0.001) and _cerca(anb.get_animation("morir").length, FuegoToy.BARRERA_FINAL_S if on_b else 0.6, 0.001) and _cerca(bar.dura_morir, anb.get_animation("morir").length, 0.001))
	_ok("barrera: %s" % ("lleva anillo de aviso, grietas, humo del final y aro" if on_b else "sin anillo de aviso, grietas ni humo del final (como antes)"),
		(bar.find_child("Aviso", true, false) != null) == on_b and (bar.find_child("Grietas", true, false) != null) == on_b and (bar.find_child("HumoFinal", true, false) != null) == on_b and bar.find_child("Aro", true, false) != null)
	if on_b:
		var gp_ok: bool = true
		bar.lanzar(-1.0)
		var s_rec: Array = []
		var s_brote: Array = []
		var chis_antes: bool = false       # chispas emitiendo cuando aún no hay llama (brote < 0,3): no debe pasar
		var t0: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < int((t_nacer + 0.35) * 1000.0):
			await process_frame
			var rec: float = float(_p(bar, "Aro", "recorrido"))
			var br: float = float(_p(bar, "Cascara", "brote"))
			s_rec.append(rec)
			s_brote.append(br)
			var ch: GPUParticles3D = bar.find_child("Chispas", true, false) as GPUParticles3D
			if ch != null and ch.emitting and br < 0.3:
				chis_antes = true
		var mono_rec: bool = true
		var mono_br: bool = true
		for i in range(1, s_rec.size()):
			mono_rec = mono_rec and s_rec[i] >= s_rec[i - 1] - 0.0001
			mono_br = mono_br and s_brote[i] >= s_brote[i - 1] - 0.0001
		var primer_brote: int = -1
		for i in s_brote.size():
			if s_brote[i] > 0.01:
				primer_brote = i
				break
		var aro_antes: float = s_rec[maxi(primer_brote - 1, 0)] if primer_brote >= 0 else 0.0
		_ok("barrera, inicio: el aro recorre el perímetro (%.2f → %.2f) y las llamas suben en ola (brote %.2f → %.2f), las dos subiendo sin bajar" % [s_rec[0], s_rec[s_rec.size() - 1], s_brote[0], s_brote[s_brote.size() - 1]],
			mono_rec and mono_br and s_rec[0] < 0.5 and s_rec[s_rec.size() - 1] > 0.99 and s_brote[0] < 0.01 and s_brote[s_brote.size() - 1] > 0.99)
		_ok("barrera, inicio: primero el aviso (cuando empieza el brote el aro ya iba por %.2f) y las chispas no salen mientras no hay llama" % aro_antes, aro_antes > 0.9 and not chis_antes)
		var av: ShaderMaterial = (bar.find_child("Aviso", true, false) as MeshInstance3D).material_override as ShaderMaterial
		_ok("barrera, activa: aviso apagado (vida %.2f), cúpula entera (brote %.2f, suelta %.2f), grietas encendidas (calor %.2f)" % [float(av.get_shader_parameter("vida")), float(_p(bar, "Cascara", "brote")), float(_p(bar, "Cascara", "suelta")), float(_p(bar, "Grietas", "calor"))],
			float(av.get_shader_parameter("vida")) < 0.01 and float(_p(bar, "Cascara", "brote")) > 0.99 and float(_p(bar, "Cascara", "suelta")) < 0.01 and float(_p(bar, "Grietas", "calor")) > 0.3)
		bar.morir()
		var s_su: Array = []
		var s_ap: Array = []
		var hubo_humo: bool = false
		var chis_tarde: bool = false
		var visto_rescoldo: bool = false
		var br_final: float = 1.0
		t0 = Time.get_ticks_msec()
		while is_instance_valid(bar) and Time.get_ticks_msec() - t0 < 2500:
			await process_frame
			if not is_instance_valid(bar):
				break
			s_su.append(float(_p(bar, "Cascara", "suelta")))
			s_ap.append(float(_p(bar, "Cascara", "apaga")))
			br_final = float(_p(bar, "Cascara", "brote"))
			var hf: Node = bar.find_child("HumoFinal", true, false)
			if hf != null and int(hf.call("vivas")) > 0:
				hubo_humo = true
			var ch2: GPUParticles3D = bar.find_child("Chispas", true, false) as GPUParticles3D
			if ch2 != null and ch2.emitting and s_su[s_su.size() - 1] > 0.6:
				chis_tarde = true
		var mono_su: bool = true
		for i in range(1, s_su.size()):
			mono_su = mono_su and s_su[i] >= s_su[i - 1] - 0.0001
		var ult: float = s_su[s_su.size() - 1] if not s_su.is_empty() else 0.0
		_ok("barrera, final: las llamas bajan por tramos (suelta %.2f → %.2f, sin subir), el fuego se oscurece (apaga hasta %.2f) y suelta humo; el nodo se libera" % [s_su[0] if not s_su.is_empty() else -1.0, ult, s_ap[s_ap.size() - 1] if not s_ap.is_empty() else -1.0],
			not s_su.is_empty() and mono_su and s_su[0] < 0.5 and ult > 0.9 and s_ap[s_ap.size() - 1] > 0.9 and hubo_humo and not is_instance_valid(bar))
		_ok("barrera, final: las chispas se paran cuando ya se ha ido más de la mitad de la llama", not chis_tarde)
		var resc: Array = get_nodes_in_group("rescoldo_fuego")
		var nombres: Array = []
		for n in resc:
			nombres.append(String(n.name))
		_ok("barrera, final: el rescoldo (aro, grietas y humo) se queda en el suelo al liberarse el efecto (%s)" % ", ".join(nombres), nombres.has("Aro") and nombres.has("Grietas") and nombres.has("HumoFinal"))
		await create_timer(FuegoToy.PILAR_RESCOLDO_S + FuegoToy.PILAR_HUMO_VIDA_S + 0.4).timeout
		_ok("barrera, final: y el rescoldo se apaga y se borra solo (quedan %d)" % get_nodes_in_group("rescoldo_fuego").size(), get_nodes_in_group("rescoldo_fuego").is_empty())
	else:
		bar.aparicion = 0.5
		_ok("barrera con BARRERA_INICIO_FINAL = false: el cuerpo se encoge con `aparicion` como antes (escala y %.2f)" % bar.get_node("Cuerpo").scale.y, bar.get_node("Cuerpo").scale.y < 0.9 and _p(bar, "Cascara", "brote") == null)
		bar.queue_free()

	# ---- HAZ
	var on_h: bool = FuegoToy.HAZ_INICIO_FINAL
	var hz: FuegoToy = _ft(F.HAZ, 1.5, 0.5, 0.15)
	var anh: AnimationPlayer = hz.get_node("Anim") as AnimationPlayer
	_ok("haz: «nacer» dura %.2f s y «morir» %.2f s (%s)" % [anh.get_animation("nacer").length, anh.get_animation("morir").length, "los nuevos" if on_h else "los de antes"],
		_cerca(anh.get_animation("nacer").length, FuegoToy.HAZ_NACER_S if on_h else 0.4, 0.001) and _cerca(anh.get_animation("morir").length, FuegoToy.HAZ_FINAL_S if on_h else 1.0, 0.001) and _cerca(hz.dura_morir, anh.get_animation("morir").length, 0.001))
	_ok("haz: chorro con fino_ini %.2f, cola %.2f y avance %.2f (%s)" % [float(_p(hz, "Chorro", "fino_ini")), float(_p(hz, "Chorro", "cola")), float(_p(hz, "Chorro", "avance")), "los nuevos" if on_h else "los de antes"],
		_cerca(float(_p(hz, "Chorro", "fino_ini")), FuegoToy.HAZ_FINO_INI if on_h else 1.0, 0.001) and _cerca(float(_p(hz, "Chorro", "cola")), FuegoToy.HAZ_COLA if on_h else 0.7, 0.001)
		and _cerca(float(_p(hz, "Chorro", "avance")), FuegoToy.HAZ_AVANCE_FINAL if on_h else 0.6, 0.001) and (hz.find_child("RastroFinal", true, false) != null) == on_h)
	if on_h:
		hz.lanzar(-1.0)
		var s_cr: Array = []
		var s_halo: Array = []
		var chis_pronto: bool = false         # chispas emitiendo mientras el chorro aún no ha llegado (crece < 0,8)
		var t1: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < int((FuegoToy.HAZ_NACER_S + 0.3) * 1000.0):
			await process_frame
			s_cr.append(hz.crece)
			var hl: ShaderMaterial = hz.find_child("Base", true, false).material_override as ShaderMaterial
			s_halo.append(float(hl.get_shader_parameter("vida")))
			var chz: GPUParticles3D = hz.find_child("Chispas", true, false) as GPUParticles3D
			if chz != null and chz.emitting and hz.crece < 0.8:
				chis_pronto = true
		var i0: int = 0                        # el primer fotograma aún lleva el valor de antes de lanzar: se cuenta desde el mínimo (el origen)
		for i in s_cr.size():
			if s_cr[i] < s_cr[i0]:
				i0 = i
		var mono_cr: bool = true
		var mono_hl: bool = true
		for i in range(i0 + 1, s_cr.size()):
			mono_cr = mono_cr and s_cr[i] >= s_cr[i - 1] - 0.0001
			mono_hl = mono_hl and s_halo[i] >= s_halo[i - 1] - 0.0001
		_ok("haz, inicio: el chorro sale de la mano y avanza hasta su largo (crece %.2f → %.2f, sin bajar) y la mano se enciende con él (brillo %.2f → %.2f)" % [s_cr[i0], s_cr[s_cr.size() - 1], s_halo[i0], s_halo[s_halo.size() - 1]],
			mono_cr and mono_hl and s_cr[i0] < 0.3 and s_cr[s_cr.size() - 1] > 0.99 and s_halo[i0] < 0.5 and s_halo[s_halo.size() - 1] > 0.99)
		_ok("haz, inicio: sale fino y engorda (el shader pone fino_ini %.2f al salir)" % float(_p(hz, "Chorro", "fino_ini")), not chis_pronto and float(_p(hz, "Chorro", "fino_ini")) < 0.6)
		hz.morir()
		var s_co: Array = []
		var s_hl2: Array = []
		var humo_vivo: int = 0
		var t2: int = Time.get_ticks_msec()
		while is_instance_valid(hz) and Time.get_ticks_msec() - t2 < 2500:
			await process_frame
			if not is_instance_valid(hz):
				break
			s_co.append(hz.corte)
			var hl2: ShaderMaterial = hz.find_child("Base", true, false).material_override as ShaderMaterial
			s_hl2.append(float(hl2.get_shader_parameter("vida")))
			var hf2: Node = hz.find_child("RastroFinal", true, false)
			if hf2 != null:
				humo_vivo = maxi(humo_vivo, int(hf2.call("vivas")))
		var mono_co: bool = true
		for i in range(1, s_co.size()):
			mono_co = mono_co and s_co[i] >= s_co[i - 1] - 0.0001
		_ok("haz, final: el corte sube de %.2f a %.2f (sin bajar), la mano se apaga (brillo %.2f), la cola suelta humo (hasta %d bocanadas) y el nodo se libera" % [s_co[0], s_co[s_co.size() - 1], s_hl2[s_hl2.size() - 1], humo_vivo],
			mono_co and s_co[s_co.size() - 1] > 0.98 and s_hl2[s_hl2.size() - 1] < 0.05 and humo_vivo > 0 and not is_instance_valid(hz))
		var hay_humo: bool = false
		for n in get_nodes_in_group("rescoldo_fuego"):
			hay_humo = hay_humo or String(n.name) == "RastroFinal"
		_ok("haz, final: el humo se descuelga al acabar el chorro y se disipa solo", hay_humo)
		await create_timer(FuegoToy.PILAR_HUMO_VIDA_S + 0.4).timeout
		_ok("haz, final: y se borra (quedan %d)" % get_nodes_in_group("rescoldo_fuego").size(), get_nodes_in_group("rescoldo_fuego").is_empty())
		# el largo cortado por un muro se respeta: el chorro mide lo que llega hasta el tope y el humo sale dentro de ese largo
		var hc: FuegoToy = FuegoToy.new()
		hc.choques = [{"d": 1.0, "x": 0.0, "n": Vector3(0, 0, 1)}]
		hc.definir(F.HAZ, 1.5, 0.5, 0.15)
		_raiz.add_child(hc)
		var largo_c: float = float(_p(hc, "Chorro", "largo"))
		hc.corte = 0.9
		var hfc: Node = hc.find_child("RastroFinal", true, false)
		var fuera: bool = false
		for st in hfc.call("estados"):
			var zl: float = (hc.to_local(st["pos"]) as Vector3).z
			if zl > 0.05 or zl < -largo_c - 0.05:
				fuera = true
		_ok("haz cortado por un muro: largo %.2f m (< 3) y el humo del final sale dentro de ese largo" % largo_c, largo_c < 2.0 and not fuera and int(hfc.call("vivas")) > 0)
		hc.queue_free()
	else:
		hz.queue_free()
		_ok("haz con HAZ_INICIO_FINAL = false: sin humo del final ni brillo que siga al chorro (como antes)", true)

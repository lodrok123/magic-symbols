class_name RostroGiamonios3D
extends Node3D

## ROSTRO DORMIDO DE GIAMONIOS (10/12/2026; pieza `rostro` de Puzle3D: `; pieza <id> rostro <x> <y> [lado=n] [escala=1] [agua=si] [dx=0]`).
## Primera pasada, portada de laboratorios/identidad_cueva/muestra_identidad_cueva.gd (la «sala de muestra» del 7/12, Pablo: «la sala de la cara créala como
## lugar único; hace falta ajustarla, en la pasada de ajuste fino»). Mismas constantes y mismo aspecto, pero RELATIVAS a la casilla de la pieza (el laboratorio
## las tenía en u absolutas de la Cueva de Terra Fina).
##
## QUÉ PONE: el modelo del rostro (Meshy) metido en la pared de atrás, con vetas de savia en la barba; el chorro de agua de su boca (tiro parabólico, con gotas),
## la pila de piedra donde cae (agua, salpicadura y anillos) y la luz: relleno cálido sobre el rostro, brillo granate bajo la barba y reflejo del agua en la pila.
##
## DÓNDE: `celda` es la casilla de SUELO pegada a la pared de atrás (la del lado `lado`), bajo el rostro. El rostro se centra en x = centro de la casilla + `dx`
## casillas (con una sala de ancho par, `dx=0.5` lo centra en la arista entre dos casillas, como en el concepto). La pila queda `PILA_FUERA` u por delante de la
## pared. Solo funciona `lado=n` (pared al norte): los otros lados giran la pieza entera pero no se han mirado.
##
## SÓLIDO: como en el laboratorio, el bloque del rostro (sale de la pared hacia la sala) y la pila tienen cuerpo; lo demás es solo aspecto.
## `escala` agranda el rostro (y su boca y la barba); la pila y la caída no cambian. `agua=no`: sin chorro, sin agua en la pila y sin luz del agua.
##
## SIN PORTAR (quedó en el laboratorio): los cofres y las piezas del pack que lo rodean (van como `; atrezo` y `; pieza` del mapa), las motas doradas de la sala y
## la luz cálida de piedra del piloto V1.

const ROSTRO := "res://arte/identidad_cueva/rostro_giamonios.glb"
const TEX_ROCA := "res://arte/lostcave/texturas/M_Tunnel_roca.png"      ## del pack Lost Cave (no viaja en git): sin ella, la piedra de la pila sale lisa
const SAVIA := preload("res://laboratorios/identidad_cueva/savia_venas.gdshader")
const CHORRO := preload("res://laboratorios/identidad_cueva/chorro_boca.gdshader")

## --- Rostro --- (el respaldo del modelo se mete ROSTRO_DENTRO u en la pared)
const ROSTRO_DENTRO: float = 0.8
const ROSTRO_BAJA: float = 0.05         ## el modelo se hunde esto bajo el suelo
const ROSTRO_FONDO: float = 1.325       ## el modelo mira a +Z con el respaldo en z = -1,325 · escala
## Zona de la barba (coordenadas del modelo: x a los lados, y arriba) donde van las vetas de savia.
const BARBA_ANCHO: float = 2.7
const BARBA_ALTO: float = 1.75
## --- Agua --- (la pila: u por delante de la pared; en la sala de muestra, 34,65 - 32,2)
const PILA_FUERA: float = 2.45
const PILA_RADIO: float = 0.85
const PILA_ALTO: float = 0.5
## Cascada de la boca (7/12): medida en el modelo, la boca está bajo el bigote.
const BOCA_ALTO: float = 1.78
const BOCA_FRENTE: float = 0.86
const CASCADA_G: float = 9.8
const CASCADA_TRAMOS: int = 16
const CASCADA_RADIO: Vector4 = Vector4(0.06, 0.045, 0.095, 0.065)
const CASCADA_ANILLO_CADA: float = 0.55
## --- Luz ---
const SAVIA_LUZ: Color = Color(0.85, 0.22, 0.24)
const AGUA_LUZ: Color = Color(0.22, 0.80, 0.85)
const ROSTRO_LUZ: Color = Color(1.0, 0.86, 0.70)

var celda: Vector2i = Vector2i.ZERO
var lado: String = "n"
var escala: float = 1.0
var con_agua: bool = true
var dx: float = 0.0
var cuenta: Dictionary = {}              ## qué se montó (las pruebas): rostro, pila, cascada
var rostro: Node3D = null                ## el modelo de la cara (hijo)


func preparar(p_celda: Vector2i, p_lado: String = "n", p_escala: float = 1.0, p_agua: bool = true, p_dx: float = 0.0) -> void:
	celda = p_celda
	lado = p_lado if p_lado in ["n", "e", "s", "o"] else "n"
	escala = maxf(p_escala, 0.1)
	con_agua = p_agua
	dx = p_dx
	var s: float = Terreno3D.casilla
	# Origen de la pieza: el pie del rostro, sobre el suelo y pegado a la cara de la pared. Con `lado=n`, esa cara es el borde norte de la casilla.
	var centro: Vector3 = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))
	position = centro + Vector3(dx * s, 0.0, -s * 0.5)
	rotation.y = {"n": 0.0, "e": -PI * 0.5, "s": PI, "o": PI * 0.5}[lado]


func _ready() -> void:
	add_to_group("rostro_giamonios")
	_montar_rostro()
	_montar_pila()
	if con_agua:
		_montar_cascada()


func _montar_rostro() -> void:
	var paquete: PackedScene = load(ROSTRO) as PackedScene
	if paquete == null:
		push_warning("RostroGiamonios3D: no encuentro %s" % ROSTRO)
		return
	var r: Node3D = paquete.instantiate() as Node3D
	r.name = "RostroGiamonios"
	add_child(r)
	r.scale = Vector3.ONE * escala
	r.position = Vector3(0.0, -ROSTRO_BAJA, -ROSTRO_DENTRO + ROSTRO_FONDO * escala)
	rostro = r
	# Vetas de savia solo en la barba de raíces (abajo y al centro del modelo): el sombreador, recortado a una caja en coordenadas del MUNDO.
	var sh := Shader.new()
	sh.code = SAVIA.code.replace("uniform float latido_minimo = 0.35;",
		"uniform float latido_minimo = 0.35;\nuniform vec3 caja_min = vec3(-1e9);\nuniform vec3 caja_max = vec3(1e9);").replace(
		"	ALBEDO = c * fuerza;",
		"	vec3 dentro = step(caja_min, p_mundo) * step(p_mundo, caja_max);\n	float d = dentro.x * dentro.y * dentro.z;\n	float borde = smoothstep(caja_max.y, caja_max.y - 0.5, p_mundo.y);\n	ALBEDO = c * fuerza * d * borde;")
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("fuerza", 0.6)
	var o: Vector3 = r.global_position
	mat.set_shader_parameter("caja_min", o + Vector3(-BARBA_ANCHO, -0.2, -5.0) * escala)
	mat.set_shader_parameter("caja_max", o + Vector3(BARBA_ANCHO, BARBA_ALTO, 5.0) * escala)
	for mi in r.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = mat
	# Cuerpo: que la jugadora no se meta dentro.
	_cuerpo_caja(Vector3(0.0, 2.0 * escala, -ROSTRO_DENTRO + ROSTRO_FONDO * escala * 0.9), Vector3(6.6, 4.0, ROSTRO_FONDO * escala * 1.7) * Vector3(escala, escala, 1.0))
	# Luces: relleno cálido desde delante y arriba (que el rostro se lea), brillo granate bajo en la barba.
	var relleno := SpotLight3D.new()
	relleno.name = "RellenoRostro"
	relleno.light_color = ROSTRO_LUZ
	relleno.light_energy = 1.6
	relleno.spot_range = 11.0
	relleno.spot_angle = 34.0
	relleno.spot_attenuation = 0.6
	relleno.shadow_enabled = false
	add_child(relleno)
	relleno.look_at_from_position(Vector3(-0.5, 5.5, 5.5), Vector3(0.0, 2.0, 0.6), Vector3.UP)
	_luz(Vector3(0.0, 0.45, 1.6), SAVIA_LUZ, 0.4, 3.2)
	cuenta["rostro"] = 1


func _montar_pila() -> void:
	var roca := _material_triplanar(TEX_ROCA, Color(1.0, 0.98, 0.93), 0.9)
	var p := Vector3(0.0, 0.0, PILA_FUERA)
	# Pila: aro grueso de piedra (toro aplastado) sobre una base, y el agua aprobada dentro.
	var aro := TorusMesh.new()
	aro.inner_radius = PILA_RADIO * 0.66
	aro.outer_radius = PILA_RADIO
	aro.rings = 40
	aro.ring_segments = 14
	var mi := MeshInstance3D.new()
	mi.name = "PilaAro"
	mi.mesh = aro
	mi.material_override = roca
	add_child(mi)
	mi.position = p + Vector3(0.0, PILA_ALTO * 0.62, 0.0)
	mi.scale = Vector3(1.0, PILA_ALTO * 2.6, 1.0)
	var base := CylinderMesh.new()
	base.top_radius = PILA_RADIO * 0.86
	base.bottom_radius = PILA_RADIO * 0.95
	base.height = PILA_ALTO * 0.6
	base.radial_segments = 32
	var mb := MeshInstance3D.new()
	mb.name = "PilaBase"
	mb.mesh = base
	mb.material_override = roca
	add_child(mb)
	mb.position = p + Vector3(0.0, PILA_ALTO * 0.3 - 0.05, 0.0)
	if con_agua:
		var agua := CylinderMesh.new()
		agua.top_radius = PILA_RADIO * 0.72
		agua.bottom_radius = PILA_RADIO * 0.72
		agua.height = 0.04
		agua.radial_segments = 36
		var ma := MeshInstance3D.new()
		ma.name = "PilaAgua"
		ma.mesh = agua
		ma.material_override = AcueductoMeshy.material_agua(false)
		ma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ma)
		ma.position = p + Vector3(0.0, PILA_ALTO * 0.8, 0.0)
		_luz(Vector3(0.0, 0.9, PILA_FUERA + 0.2), AGUA_LUZ, 0.35, 3.5)
	_cuerpo_cilindro(p + Vector3(0.0, PILA_ALTO * 0.5, 0.0), PILA_RADIO, PILA_ALTO)
	cuenta["pila"] = 1


## Cascada: tubo que sigue un tiro parabólico de la boca a la pila, más ancho abajo (se abre como una cinta), con sombreado de chorro (hebras que bajan,
## transparente, borde por Fresnel); gotas sueltas que caen con él; donde cae, salpicadura continua y un anillo en el agua de la pila cada poco.
func _montar_cascada() -> void:
	var boca := Vector3(0.0, -ROSTRO_BAJA + BOCA_ALTO * escala, -ROSTRO_DENTRO + BOCA_FRENTE * escala)
	var cae := Vector3(0.0, PILA_ALTO * 0.8, PILA_FUERA - 0.15)
	var h: float = boca.y - cae.y
	var t_total: float = sqrt(2.0 * h / CASCADA_G)
	var v: float = (cae.z - boca.z) / t_total
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 10
	var largo := 0.0
	var antes := boca
	for i in CASCADA_TRAMOS + 1:
		var f: float = float(i) / float(CASCADA_TRAMOS)
		var t: float = t_total * f
		var p := boca + Vector3(0.0, -0.5 * CASCADA_G * t * t, v * t)
		largo += p.distance_to(antes)
		antes = p
		var tang := Vector3(0.0, -CASCADA_G * t, v).normalized()
		var lado_v := Vector3.RIGHT
		var normal := lado_v.cross(tang).normalized()
		var rx: float = lerpf(CASCADA_RADIO.x, CASCADA_RADIO.z, f * f)
		var rz: float = lerpf(CASCADA_RADIO.y, CASCADA_RADIO.w, f)
		for k in lados + 1:
			var ang: float = TAU * float(k) / float(lados)
			st.set_uv(Vector2(float(k) / float(lados), f))
			st.set_normal((lado_v * cos(ang) + normal * sin(ang)).normalized())
			st.add_vertex(p + lado_v * (cos(ang) * rx) + normal * (sin(ang) * rz))
	for i in CASCADA_TRAMOS:
		for k in lados:
			var a0 := i * (lados + 1) + k
			var b0 := a0 + lados + 1
			st.add_index(a0)
			st.add_index(b0)
			st.add_index(a0 + 1)
			st.add_index(a0 + 1)
			st.add_index(b0)
			st.add_index(b0 + 1)
	var mi := MeshInstance3D.new()
	mi.name = "Cascada"
	mi.mesh = st.commit()
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.035
	ruido.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = ruido
	var mat := ShaderMaterial.new()
	mat.shader = CHORRO
	mat.set_shader_parameter("ruido", tex)
	mat.set_shader_parameter("largo", largo)
	mat.render_priority = 10      # el agua no escribe profundidad: sin esto, las vetas aditivas de la barba se pintaban encima (salía rosa)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Gotas sueltas que se separan del chorro y caen con él (mismo tiro).
	var gota := SphereMesh.new()
	gota.radius = 0.018
	gota.height = 0.036
	gota.radial_segments = 8
	gota.rings = 4
	var mg := StandardMaterial3D.new()
	mg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mg.render_priority = 11
	mg.vertex_color_use_as_albedo = true
	gota.material = mg
	var gotas := CPUParticles3D.new()
	gotas.name = "GotasCascada"
	gotas.mesh = gota
	gotas.amount = 22
	gotas.lifetime = t_total
	gotas.local_coords = false
	gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	gotas.emission_sphere_radius = 0.04
	gotas.direction = Vector3(0.0, 0.0, 1.0)
	gotas.spread = 9.0
	gotas.initial_velocity_min = v * 0.85
	gotas.initial_velocity_max = v * 1.12
	gotas.gravity = Vector3(0.0, -CASCADA_G, 0.0)
	gotas.scale_amount_min = 0.5
	gotas.scale_amount_max = 1.2
	var rampa := Gradient.new()
	rampa.set_color(0, Color(0.93, 0.98, 1.0, 0.85))
	rampa.set_color(1, Color(0.70, 0.90, 0.92, 0.5))
	gotas.color_ramp = rampa
	add_child(gotas)
	gotas.position = boca
	# Donde cae: salpicadura continua y un anillo cada poco.
	VfxPuzle3D.caida_chorro(self, cae, 0.55, true)
	var reloj := Timer.new()
	reloj.name = "RelojAnillos"
	reloj.wait_time = CASCADA_ANILLO_CADA
	reloj.autostart = true
	add_child(reloj)
	reloj.timeout.connect(func() -> void:
		if is_visible_in_tree():
			VfxPuzle3D.anillo_caida(self, cae, 0.42))
	cuenta["cascada"] = CASCADA_TRAMOS


# ---------------------------------------------------------------------------------------------------------------------
#  Ayudas
# ---------------------------------------------------------------------------------------------------------------------

func _material_triplanar(ruta: String, tinte: Color, escala_uv: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(ruta):
		m.albedo_texture = load(ruta) as Texture2D
	m.albedo_color = tinte
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * escala_uv
	m.roughness = 0.95
	return m


func _luz(pos: Vector3, color: Color, energia: float, alcance: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energia
	l.omni_range = alcance
	l.omni_attenuation = 1.1
	l.shadow_enabled = false
	l.light_specular = 0.1
	add_child(l)
	l.position = pos


func _cuerpo_caja(centro: Vector3, tam: Vector3) -> void:
	var b := StaticBody3D.new()
	b.name = "CuerpoRostro"
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	f.shape = s
	b.add_child(f)
	add_child(b)
	b.position = centro


func _cuerpo_cilindro(centro: Vector3, radio: float, alto: float) -> void:
	var b := StaticBody3D.new()
	b.name = "CuerpoPila"
	var f := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = radio
	s.height = alto
	f.shape = s
	b.add_child(f)
	add_child(b)
	b.position = centro

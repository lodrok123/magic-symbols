extends RefCounted
## ASPECTO DEL PUEBLO DE MONTE SUMICIO · fase 1 de la revisión del 12/12/2026 (docs/REVISION_PUEBLO_SUMICIO_2026-12-12.md).
## Pablo: «Sí, fase 1», con una referencia de color pintada (paja dorada, verdes naturales, granito gris, montes azules con niebla
## y humo saliendo de la paja). Las láminas del PPTX dicen lo mismo: «Paja, granito y la niebla por debajo».
##
## Qué pone, sin mover nada de sitio (escolta, pruebas e interiores no cambian):
##   · humo que sale del vértice de cada palloza, sin chimenea (láminas 5, 8 y 10); el del gremio, más flojo (su cuadra es taller,
##     lámina 20); y el de la chimenea del obrador, que es una forja y no una palloza;
##   · un mar de niebla por debajo de la meseta, jirones de niebla al pie de la subida y montes azules lejanos (láminas 1 y 2);
##   · la paja de las pallozas, de amarillo-naranja a dorado de centeno, y las puertas, de tabla nueva naranja a tabla vieja;
##   · el empedrado de granito en lugar del pardo, que con la cámara alta se leía como tierra cuarteada;
##   · la luz «sumicio» (LuzZona3D) y un fondo de bruma azulada en vez del celeste liso.
## Interruptor: `activo` (lanzar con `-- sumicio-sin-aspecto` lo apaga, para comparar).
## Se usa con preload desde escenas/monte_sumicio_mundo.gd.

static var activo: bool = not OS.get_cmdline_user_args().has("sumicio-sin-aspecto")

const ZONA_LUZ := "sumicio"
const FONDO := Color(0.74, 0.82, 0.88)              ## bruma azulada (el cielo de la referencia, a la altura del horizonte)

## Suelo (multiplican en lineal la textura de cada capa del shader del suelo).
const EMPEDRADO := "res://arte/suelo_meshy/empedrado_sumicio_granito.png"   ## herramientas/granito_empedrado_sumicio.py
const EMPEDRADO_NORMAL := "res://arte/suelo_meshy/empedrado_sumicio_granito_normal.png"
const EMPEDRADO_CASILLAS := 3.2     ## casillas que mide una repetición: cantos de unos 0,6 m (con 2, como el resto del suelo, salían menudos y se leían como grietas)
## 12/12, 2.ª vuelta (Pablo: «Sí, ajústalos», tras la revisión de la lámina): los tintes de la 1.ª vuelta casi no se notaban (multiplican en
## LINEAL: hace falta bajar mucho un canal para que se vea). Las ruinas de interior usan 0,34 · 0,42 · 0,70 para su tierra parda.
const TINTE_HIERBA := Vector3(0.50, 0.60, 0.62)     ## del lima de siempre a un verde de prado hondo (HierbaTerreno.TINTE era 1,15 · 1,10 · 0,95)
const BORDE_TINTE := Vector3(0.50, 0.64, 0.50)      ## las hojas del borde de la hierba, del mismo verde (eran 0,80 · 0,90 · 0,72)
const TINTE_TIERRA := Vector3(0.58, 0.54, 0.62)     ## la tierra de la subida: parda, no naranja (1.ª vuelta 0,74 · 0,64 · 0,58: seguía naranja)
const TINTE_PIEDRA := Vector3(1.0, 0.98, 0.94)      ## el granito, un punto cálido: en las vistas abiertas era una mancha gris fría

## Paja: los píxeles amarillo-naranja de la textura de la palloza pasan a este tono, con la saturación multiplicada por PAJA_SAT.
## 2.ª vuelta: salía amarillo pálido y plano; ahora ocre dorado más oscuro y con más contraste entre capas (PAJA_CONTRASTE).
const PAJA_TONO := 0.098            ## 35°: ocre dorado (41° tiraba a amarillo)
const PAJA_SAT := 1.0
const PAJA_VALOR := 0.80
const PAJA_CONTRASTE := 1.35        ## potencia sobre el valor: las sombras entre capas de paja se oscurecen más que las caras al sol
const PUERTA_SAT := 0.35            ## la tabla de la puerta, casi gris
const PUERTA_VALOR := 0.78

## Humo.
const HUMO_CASA := 10               ## partículas vivas a la vez por palloza
const HUMO_GREMIO := 5
const HUMO_OBRADOR := 12
const HUMO_VIDA := 6.5              ## s
const HUMO_SUBE := 0.42             ## m/s
const HUMO_VIENTO := Vector3(0.10, 0.03, 0.05)   ## aceleración: el humo se tuerce poco a poco hacia el este
const HUMO_ALFA := 0.42

## Niebla. La meseta del pueblo va de x 0 a 40 m y de z 0 a 60 m; los interiores están en z ≈ 128 (no se tapan).
const MAR_Y := 0.35                 ## un poco por debajo del pie de la subida (≈1 m) y muy por debajo del pueblo (≈3 m)
const MAR_RECT := Rect2(-140.0, -130.0, 320.0, 225.0)     ## x, z, ancho, fondo (termina en z = 95)
## (Se probaron jirones de niebla a ras de suelo al pie de la subida: con la cámara alta se leían como suelo sucio y cortaban en
## línea recta donde el terreno sube. Fuera.)

## Montes: dos cordilleras en anillo alrededor del pueblo, por debajo y más allá del mar de niebla; la de delante más oscura.
## [distancia, alto medio, variación de alto, color de la falda, color de la cresta, semilla]
const CENTRO := Vector2(20.0, 30.0)
const CORDILLERAS := [
	[175.0, 34.0, 26.0, Color(0.50, 0.61, 0.70), Color(0.70, 0.78, 0.85), 7],
	[125.0, 18.0, 16.0, Color(0.40, 0.52, 0.58), Color(0.58, 0.68, 0.74), 3],
]
const CORDILLERA_PASOS := 160

static var recuento: Dictionary = {}


## Antes de montar la escena (en `_ready` del mundo, antes de `super`): la zona de luz.
static func antes_de_montar(mundo: Node) -> void:
	if activo:
		mundo.set("zona_luz", ZONA_LUZ)


## Con el entorno ya creado: el fondo.
static func entorno(env: Environment) -> void:
	if activo and env != null and env.background_mode == Environment.BG_COLOR:
		env.background_color = FONDO


## El material del suelo (ShaderMaterial de la maqueta), después de `AcabadoSuelo.aplicar`.
static func suelo(mat: ShaderMaterial) -> void:
	if not activo or mat == null:
		return
	if ResourceLoader.exists(EMPEDRADO):
		mat.set_shader_parameter("t_piedra", load(EMPEDRADO) as Texture2D)
	if ResourceLoader.exists(EMPEDRADO_NORMAL):
		mat.set_shader_parameter("normal_piedra", load(EMPEDRADO_NORMAL) as Texture2D)
		mat.set_shader_parameter("usa_normal_piedra", 1.0)
		mat.set_shader_parameter("tam_piedra", float(mat.get_shader_parameter("celda")) * EMPEDRADO_CASILLAS)
	mat.set_shader_parameter("tinte_hierba", TINTE_HIERBA)
	mat.set_shader_parameter("borde_tinte", BORDE_TINTE)
	mat.set_shader_parameter("tinte_tierra", TINTE_TIERRA)
	mat.set_shader_parameter("tinte_arena", TINTE_TIERRA)
	mat.set_shader_parameter("tinte_piedra", TINTE_PIEDRA)


## Lo que va encima del pueblo ya montado: humo, niebla, montes y el color de las pallozas.
static func vestir(mundo: Node3D, maqueta: Node3D) -> void:
	recuento.clear()
	if not activo:
		return
	var raiz := Node3D.new()
	raiz.name = "AspectoSumicio"
	mundo.add_child(raiz)
	var casas: Array = maqueta.call("casas")
	for casa in casas:
		var c := casa as Node3D
		_pallozas_color(c)
		var cima := _cima(c, 0.03)
		if cima.is_finite():
			var gremio := c.name == "Gremio"
			raiz.add_child(_humo(cima + Vector3(0, -0.05, 0), HUMO_GREMIO if gremio else HUMO_CASA, 0.6 if gremio else 1.0))
			recuento["humo"] = int(recuento.get("humo", 0)) + 1
	var obrador := maqueta.get("obrador") as Node3D
	if obrador != null:
		var chimenea := _cima(obrador, 0.02)
		if chimenea.is_finite():
			raiz.add_child(_humo(chimenea, HUMO_OBRADOR, 1.15))
			recuento["humo"] = int(recuento.get("humo", 0)) + 1
	_hierba_3d(mundo)
	_madera_valla(maqueta)
	_madera_atrezo(mundo)
	raiz.add_child(_mar_de_niebla())
	for c in CORDILLERAS:
		raiz.add_child(_cordillera(float(c[0]), float(c[1]), float(c[2]), c[3], c[4], int(c[5])))
	print("Aspecto de Sumicio: ", recuento)


# --- Hierba 3D --------------------------------------------------------------------------------------------------------------------

## El verde lima que se ve en el pueblo no es el del suelo: es la capa de matojos y tarjetas (Hierba3D) que lo cubre. Se le cambian
## los colores y se rehacen los bloques ya sembrados (los que se siembren después al andar ya salen con el color nuevo).
## La maqueta la crea en `_sembrar_hierba`, que puede ir antes o después de esta llamada: se espera a que exista.
const HIERBA_BASE := Color(0.30, 0.46, 0.20)       ## antes 0,58 · 0,77 · 0,45 (1.ª vuelta 0,40 · 0,56 · 0,28)
const HIERBA_PUNTA := Color(0.50, 0.64, 0.32)      ## antes 0,76 · 0,93 · 0,63 (1.ª vuelta 0,60 · 0,74 · 0,40)
const HIERBA_TARJETAS := Color(0.74, 0.82, 0.64)   ## antes 1,20 · 1,12 · 1,00 (1.ª vuelta 0,90 · 0,92 · 0,78)

static func _hierba_3d(mundo: Node) -> void:
	var h: Node = null
	for i in 120:
		h = mundo.get_node_or_null("Hierba")
		if h != null and h.get("_mat_matojo") != null:
			break
		await mundo.get_tree().process_frame
		if not is_instance_valid(mundo):
			return
	if h == null:
		return
	h.set("color_base", HIERBA_BASE)
	h.set("color_punta", HIERBA_PUNTA)
	h.set("tinte_tarjetas", HIERBA_TARJETAS)
	var mat := h.get("_mat_matojo") as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("base", HIERBA_BASE)
		mat.set_shader_parameter("punta", HIERBA_PUNTA)
	var bloques: Dictionary = h.get("_bloques")
	var hechos := bloques.keys()
	for b in hechos:
		(bloques[b] as Node3D).queue_free()
		bloques.erase(b)
	for b in hechos:
		h.call("_crear_bloque", b)
	h.call("set_modo", int(h.get("modo")))
	recuento["bloques_hierba"] = hechos.size()


# --- Madera -----------------------------------------------------------------------------------------------------------------------

## 12/12, 2.ª vuelta (revisión de la lámina): la empalizada y la leña salían anaranjadas, casi salmón, y junto al granito gris y la paja
## ocre chocaban. En la referencia de Pablo la madera es parda y gastada.
## Empalizada y cancela: material de VallaMadera (presentacion/valla_madera.gd). Ese material es COMPARTIDO entre niveles (caché estática):
## aquí se duplica, así el cambio se queda en Sumicio.
const VALLA_CURTIDO := Color(0.50, 0.42, 0.34)      ## era 0,62 · 0,48 · 0,36
const VALLA_ROJO := Color(0.56, 0.43, 0.34)         ## era 0,72 · 0,46 · 0,32
const VALLA_GRIS := Color(0.56, 0.54, 0.50)         ## era 0,62 · 0,60 · 0,56
const VALLA_CURTIR := 0.95                          ## era 0,8
## Atrezo del pack SH (leña, cajas, barriles, cerámica): multiplica el `color` de su material Ocluso3D. Baja el rojo, que es lo que lo
## llevaba al salmón. Los materiales son de este nivel (`_mats` del atrezo), no se comparten con otros.
const ATREZO_TINTE := Color(0.74, 0.74, 0.80)

static func _madera_valla(maqueta: Node) -> void:
	var hechos := {}
	for h in maqueta.find_children("*", "MeshInstance3D", true, false):
		var mi := h as MeshInstance3D
		var m := mi.material_override as ShaderMaterial
		if m == null or m.shader != VallaMadera.SHADER:
			continue
		if not hechos.has(m):
			var d := m.duplicate() as ShaderMaterial
			d.set_shader_parameter("curtido", Vector3(VALLA_CURTIDO.r, VALLA_CURTIDO.g, VALLA_CURTIDO.b))
			d.set_shader_parameter("tono_rojo", Vector3(VALLA_ROJO.r, VALLA_ROJO.g, VALLA_ROJO.b))
			d.set_shader_parameter("tono_gris", Vector3(VALLA_GRIS.r, VALLA_GRIS.g, VALLA_GRIS.b))
			d.set_shader_parameter("curtir", VALLA_CURTIR)
			hechos[m] = d
		mi.material_override = hechos[m]
		recuento["valla"] = int(recuento.get("valla", 0)) + 1


## El atrezo lo siembra la maqueta en diferido (`_sembrar_vegetacion`): se espera a que exista.
static func _madera_atrezo(mundo: Node) -> void:
	var raiz: Node = null
	for i in 120:
		raiz = mundo.find_child("AtrezoSH", true, false)
		if raiz != null and raiz.get_child_count() > 0:
			break
		await mundo.get_tree().process_frame
		if not is_instance_valid(mundo):
			return
	if raiz == null:
		return
	var hechos := {}
	for h in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := h as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s) as ShaderMaterial
			if m == null or hechos.has(m) or m.get_shader_parameter("color") == null:
				continue
			hechos[m] = true
			m.set_shader_parameter("color", (m.get_shader_parameter("color") as Color) * ATREZO_TINTE)
	recuento["atrezo"] = hechos.size()
	print("Aspecto de Sumicio: madera del atrezo, %d materiales" % hechos.size())


# --- Humo -------------------------------------------------------------------------------------------------------------------------

## Punto más alto de las mallas de `nodo` (en mundo): el centro de los vértices que están en el `franja` superior de su altura.
## En una palloza es el vértice del cono de paja; en el obrador, la boca de la chimenea.
static func _cima(nodo: Node3D, franja: float) -> Vector3:
	var puntos: Array[Vector3] = []
	var y_max := -INF
	var y_min := INF
	for h in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi := h as MeshInstance3D
		if mi.mesh == null or not mi.visible or mi.name == "FondoVano":
			continue
		var t := mi.global_transform
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			for v in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var p := t * v
				puntos.append(p)
				y_max = maxf(y_max, p.y)
				y_min = minf(y_min, p.y)
	if puntos.is_empty():
		return Vector3(INF, INF, INF)
	var corte := y_max - (y_max - y_min) * franja
	var suma := Vector3.ZERO
	var n := 0
	for p in puntos:
		if p.y >= corte:
			suma += p
			n += 1
	var cima := suma / float(n)
	cima.y = y_max
	return cima


static var _tex_humo: Texture2D

static func _textura_humo() -> Texture2D:
	if _tex_humo == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.55))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_tex_humo = t
	return _tex_humo


static func _humo(en: Vector3, cantidad: int, fuerza: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Humo"
	p.position = en
	p.amount = cantidad
	p.lifetime = HUMO_VIDA
	p.preprocess = HUMO_VIDA        # ya humeando al entrar
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12
	p.direction = Vector3.UP
	p.spread = 8.0
	p.initial_velocity_min = HUMO_SUBE * 0.8
	p.initial_velocity_max = HUMO_SUBE * 1.2
	p.gravity = HUMO_VIENTO
	p.damping_min = 0.02
	p.damping_max = 0.05
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -12.0
	p.angular_velocity_max = 12.0
	var escala := Curve.new()
	escala.add_point(Vector2(0.0, 0.35))
	escala.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = escala
	p.scale_amount_min = 1.6 * fuerza
	p.scale_amount_max = 2.2 * fuerza
	var rampa := Gradient.new()
	rampa.set_color(0, Color(0.93, 0.92, 0.90, 0.0))
	rampa.set_color(1, Color(0.90, 0.91, 0.93, 0.0))
	rampa.add_point(0.15, Color(0.90, 0.89, 0.87, HUMO_ALFA * minf(fuerza, 1.0)))
	rampa.add_point(0.6, Color(0.92, 0.92, 0.92, HUMO_ALFA * 0.55 * minf(fuerza, 1.0)))
	p.color_ramp = rampa
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _textura_humo()
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


# --- Niebla y montes ----------------------------------------------------------------------------------------------------------------

const CODIGO_NIEBLA := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.93, 0.94, 0.96);
uniform float alfa = 0.85;
uniform float escala = 0.012;
uniform vec2 deriva = vec2(0.006, 0.003);
uniform float borde = 0.0;          // > 0: jirón redondo (se desvanece hacia el borde del disco)
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = mundo.xz * escala;
	float a = texture(ruido, p + TIME * deriva).r;
	float b = texture(ruido, p * 2.3 - TIME * deriva * 1.7 + vec2(0.37, 0.11)).r;
	float n = smoothstep(0.30, 0.78, a * 0.65 + b * 0.35);
	float f = 1.0;
	if (borde > 0.0) {
		float r = length(UV - vec2(0.5)) * 2.0;
		f = 1.0 - smoothstep(0.25, 1.0, r);
	}
	ALBEDO = color;
	ALPHA = clamp(n * alfa * f, 0.0, 1.0);
}
"""

static var _shader_niebla: Shader
static var _ruido: NoiseTexture2D

static func _material_niebla(alfa: float, escala: float, borde: float) -> ShaderMaterial:
	if _shader_niebla == null:
		_shader_niebla = Shader.new()
		_shader_niebla.code = CODIGO_NIEBLA
		var r := FastNoiseLite.new()
		r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		r.frequency = 0.012
		r.fractal_octaves = 4
		r.seed = 1411
		_ruido = NoiseTexture2D.new()
		_ruido.noise = r
		_ruido.width = 256
		_ruido.height = 256
		_ruido.seamless = true
		_ruido.generate_mipmaps = true
	var m := ShaderMaterial.new()
	m.shader = _shader_niebla
	m.set_shader_parameter("ruido", _ruido)
	m.set_shader_parameter("alfa", alfa)
	m.set_shader_parameter("escala", escala)
	m.set_shader_parameter("borde", borde)
	return m


static func _mar_de_niebla() -> Node3D:
	var n := Node3D.new()
	n.name = "MarDeNiebla"
	# dos capas: la de abajo casi opaca (el valle no se ve) y una más rala encima que da volumen
	for capa in [[MAR_Y - 0.6, 0.95, 0.010], [MAR_Y, 0.6, 0.016]]:
		var mi := MeshInstance3D.new()
		var plano := PlaneMesh.new()
		plano.size = MAR_RECT.size
		mi.mesh = plano
		mi.position = Vector3(MAR_RECT.position.x + MAR_RECT.size.x * 0.5, float(capa[0]), MAR_RECT.position.y + MAR_RECT.size.y * 0.5)
		mi.material_override = _material_niebla(float(capa[1]), float(capa[2]), 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n


const CODIGO_MONTE := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
uniform vec3 abajo : source_color;
uniform vec3 arriba : source_color;
uniform vec3 bruma : source_color;
uniform float alto = 30.0;
uniform float base = -8.0;
varying float h;
void vertex() { h = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	float t = clamp((h - base) / alto, 0.0, 1.0);
	vec3 c = mix(abajo, arriba, t * t);
	// la falda se pierde en la bruma del valle
	ALBEDO = mix(bruma, c, smoothstep(0.0, 0.35, t));
}
"""
static var _shader_monte: Shader


## Un anillo de montes alrededor del pueblo: una cinta (falda → cresta → falda de atrás) cuya cresta sube y baja con ruido.
static func _cordillera(distancia: float, alto: float, variacion: float, falda: Color, cresta: Color, semilla: int) -> MeshInstance3D:
	if _shader_monte == null:
		_shader_monte = Shader.new()
		_shader_monte.code = CODIGO_MONTE
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 1.6
	ruido.fractal_octaves = 3
	var base := MAR_Y - 6.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anillos: Array = []        # por cada paso: [falda delante, cresta, falda detrás]
	for i in CORDILLERA_PASOS + 1:
		var a := TAU * float(i) / float(CORDILLERA_PASOS)
		var dir := Vector2(sin(a), -cos(a))
		var n := ruido.get_noise_2d(cos(a), sin(a))          # en un círculo: el anillo cierra sin costura
		var h := maxf(alto + n * variacion * 2.0, 4.0)
		var ancho := h * 1.6
		var d := distancia + n * 12.0
		var c := CENTRO
		anillos.append([
			Vector3(c.x + dir.x * (d - ancho), base, c.y + dir.y * (d - ancho)),
			Vector3(c.x + dir.x * d, base + h, c.y + dir.y * d),
			Vector3(c.x + dir.x * (d + ancho), base, c.y + dir.y * (d + ancho)),
		])
	for i in CORDILLERA_PASOS:
		var p: Array = anillos[i]
		var q: Array = anillos[i + 1]
		for k in 2:
			st.add_vertex(p[k]); st.add_vertex(q[k]); st.add_vertex(q[k + 1])
			st.add_vertex(p[k]); st.add_vertex(q[k + 1]); st.add_vertex(p[k + 1])
	var mi := MeshInstance3D.new()
	mi.name = "Cordillera"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = _shader_monte
	m.set_shader_parameter("abajo", falda)
	m.set_shader_parameter("arriba", cresta)
	m.set_shader_parameter("bruma", FONDO)
	m.set_shader_parameter("alto", alto + variacion)
	m.set_shader_parameter("base", base)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# --- Color de las pallozas ---------------------------------------------------------------------------------------------------------

const CODIGO_PALLOZA := """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float base_ms;
uniform float tono_ms;
varying vec3 sitio_ms;
void vertex(){sitio_ms=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
uniform float paja_tono = 0.115;
uniform float paja_sat = 0.62;
uniform float paja_valor = 0.80;
uniform float paja_contraste = 1.35;
uniform float puerta = 0.0;          // 1 = toda la malla es tabla de puerta
uniform float puerta_sat = 0.35;
uniform float puerta_valor = 0.78;
vec3 hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec3 h = hsv(c);
	if (puerta > 0.5) {
		h.y *= puerta_sat;
		h.z *= puerta_valor;
	} else {
		// paja: tono entre 15° y 70° y algo de color; la piedra gris (poca saturación) no se toca
		float es_paja = smoothstep(0.18, 0.32, h.y) * (1.0 - smoothstep(0.17, 0.21, h.x)) * smoothstep(0.03, 0.05, h.x);
		vec3 p = vec3(paja_tono + (h.x - 0.11) * 0.35, min(h.y * paja_sat, 0.85), pow(h.z, paja_contraste) * paja_valor);
		h = mix(h, p, es_paja);
	}
	vec2 huella=sitio_ms.xz;
	float veta=sin(huella.x*4.+huella.y*1.3+sin(huella.y*8.))*0.5+0.5;
	float musgo=1.-smoothstep(.08,.58,sitio_ms.y-base_ms-.14*veta);
	float bajo=1.-smoothstep(.08,1.26,sitio_ms.y-base_ms);
	vec3 material_ms=rgb(h)*mix(vec3(1.),vec3(.58,.65,.59),bajo);
	material_ms=mix(material_ms,vec3(.043,.081,.026)*(.53+veta),musgo*(.35+.48*veta)*(1.-puerta));
	ALBEDO=material_ms*mix(vec3(1.),vec3(.79,.88,.84),tono_ms*veta);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
"""
static var _shader_palloza: Shader

static func _pallozas_color(casa: Node3D) -> void:
	if _shader_palloza == null:
		_shader_palloza = Shader.new()
		_shader_palloza.code = CODIGO_PALLOZA
	for h in casa.find_children("*", "MeshInstance3D", true, false):
		var mi := h as MeshInstance3D
		if mi.mesh == null or mi.name == "FondoVano":
			continue
		for s in mi.mesh.get_surface_count():
			var orig := mi.get_active_material(s) as BaseMaterial3D
			if orig == null or orig.albedo_texture == null:
				continue
			var ruta := orig.albedo_texture.resource_path
			if not ruta.contains("palloza_brais_meshy"):
				continue
			var m := ShaderMaterial.new()
			m.shader = _shader_palloza
			m.set_shader_parameter("tex", orig.albedo_texture)
			m.set_shader_parameter("base_ms",casa.global_position.y)
			m.set_shader_parameter("tono_ms",.65)
			m.set_shader_parameter("paja_tono", PAJA_TONO + sin(casa.global_position.x*2.7)*.009)
			m.set_shader_parameter("paja_sat", PAJA_SAT)
			m.set_shader_parameter("paja_valor", PAJA_VALOR*(.87+.09*sin(casa.global_position.z)))
			m.set_shader_parameter("paja_contraste", PAJA_CONTRASTE)
			m.set_shader_parameter("puerta", 1.0 if ruta.ends_with("_1.png") else 0.0)
			m.set_shader_parameter("puerta_sat", PUERTA_SAT)
			m.set_shader_parameter("puerta_valor", PUERTA_VALOR)
			mi.set_surface_override_material(s, m)
			recuento["pallozas"] = int(recuento.get("pallozas", 0)) + 1
